import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/data/models/chat_mapper.dart';
import 'package:music_is_life/data/repositories/firebase_messenger_repository.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late FirebaseMessengerRepository repository;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    repository = FirebaseMessengerRepository(firestore);
  });

  group('mapper', () {
    test('memberNames가 없는 예전 채팅방은 uid를 이름 대신 보여준다', () {
      final room = chatRoomFromFirestore('r1', {
        'chatName': '방',
        'member': ['u1', 'u2'],
        'memberNames': {'u1': '나'},
      });

      expect(room.memberDisplayNames, ['나', 'u2']);
    });

    test('senderName이 없는 메시지는 sender를 이름으로 쓴다', () {
      final message = chatMessageFromFirestore('m1', {
        'sender': 'u1',
        'text': 'hi',
        'timestamp': Timestamp.fromDate(DateTime(2024)),
      });

      expect(message.senderName, 'u1');
      expect(message.sentAt, DateTime(2024));
    });
  });

  test('watchRooms는 내가 멤버인 방만 내보낸다', () async {
    await firestore.collection('UserChats').doc('a').set({'chatName': 'A', 'member': ['me', 'x']});
    await firestore.collection('UserChats').doc('b').set({'chatName': 'B', 'member': ['x']});

    final rooms = await repository.watchRooms('me').first;

    expect(rooms.map((r) => r.id), ['a']);
  });

  test('sendMessage는 자동 ID로 sender(uid)·senderName·timestamp를 저장한다', () async {
    await firestore.collection('UserChats').doc('r1').set({'chatName': '방', 'member': ['me', 'you']});
    final result = await repository.sendMessage(
      roomId: 'r1',
      senderUid: 'me',
      senderName: '나',
      text: '  안녕  ',
      memberUids: ['me', 'you'],
    );

    expect(result.isSuccess, isTrue);
    final messages = await repository.watchMessages('r1').first;
    expect(messages.single.senderUid, 'me');
    expect(messages.single.senderName, '나');
    expect(messages.single.text, '안녕');
    // 기기 시계가 아니라 서버 시간으로 저장한다.
    expect(DateTime.now().difference(messages.single.sentAt).inMinutes, lessThan(1));
  });

  test('빈 메시지는 보내지 않는다', () async {
    final result = await repository.sendMessage(roomId: 'r1', senderUid: 'me', senderName: '나', text: '   ', memberUids: ['me']);

    expect((result as Failed).failure, isA<InvalidRequestFailure>());
    expect(await repository.watchMessages('r1').first, isEmpty);
  });

  test('보내면 채팅방의 마지막 메시지가 바뀌고 다른 멤버의 안 읽은 수만 늘며, 읽으면 0이 된다', () async {
    await firestore.collection('UserChats').doc('r1').set({'chatName': '방', 'member': ['me', 'a', 'b']});

    await repository.sendMessage(roomId: 'r1', senderUid: 'me', senderName: '나', text: '첫 번째', memberUids: ['me', 'a', 'b']);
    await repository.sendMessage(roomId: 'r1', senderUid: 'me', senderName: '나', text: '두 번째', memberUids: ['me', 'a', 'b']);
    var room = (await repository.watchRooms('a').first).single;

    expect(room.lastMessage?.text, '두 번째');
    expect(room.lastMessage?.senderName, '나');
    expect(room.unreadFor('a'), 2);
    expect(room.unreadFor('b'), 2);
    expect(room.unreadFor('me'), 0);

    await repository.markRead(roomId: 'r1', uid: 'a');
    room = (await repository.watchRooms('a').first).single;
    expect(room.unreadFor('a'), 0);
    expect(room.unreadFor('b'), 2);
  });

  test('hideRoom은 지운 시각을 남기고 안 읽은 수를 0으로 한다', () async {
    await firestore.collection('UserChats').doc('r1').set({
      'chatName': '방',
      'member': ['me', 'a'],
      'unread': {'me': 4, 'a': 1},
    });

    await repository.hideRoom(roomId: 'r1', uid: 'me');
    final room = (await repository.watchRooms('me').first).single;

    expect(room.hiddenAt.containsKey('me'), isTrue);
    expect(room.unreadFor('me'), 0);
    expect(room.unreadFor('a'), 1);
    expect(room.isHiddenFor('me'), isTrue);
  });

  test('watchMessages는 최신순이다', () async {
    final messages = firestore.collection('UserChats').doc('r1').collection('messages');
    await messages.add({'sender': 'a', 'text': 'old', 'timestamp': Timestamp.fromDate(DateTime(2024))});
    await messages.add({'sender': 'a', 'text': 'new', 'timestamp': Timestamp.fromDate(DateTime(2025))});

    final result = await repository.watchMessages('r1').first;

    expect(result.map((m) => m.text), ['new', 'old']);
  });

  test('createRoom은 자동 ID로 만들고 멤버 uid와 이름을 함께 저장한다 (사진은 빈 문자열)', () async {
    final result = await repository.createRoom(
      name: ' 같은 이름 ',
      members: {'me': '나', 'you': '너'},
      managerUid: 'me',
    );

    final room = result.valueOrNull!;
    final doc = await firestore.collection('UserChats').doc(room.id).get();
    expect(doc.data()!['chatName'], '같은 이름');
    expect(doc.data()!['chatImage'], '');
    expect(doc.data()!['member'], ['me', 'you']);
    expect(doc.data()!['memberNames'], {'me': '나', 'you': '너'});
    expect(doc.data()!['likedMember'], isEmpty);
    expect(doc.data()!['managerUid'], 'me');
    expect(doc.data()!.containsKey('manager'), isFalse);
    expect(doc.data()!['createdAt'], isA<Timestamp>());
  });

  test('이름이 비어 있으면 채팅방을 만들지 않는다', () async {
    final result = await repository.createRoom(
      name: '  ',
      members: {'me': '나'},
      managerUid: 'me',
    );

    expect(result.isFailed, isTrue);
    expect((await firestore.collection('UserChats').get()).docs, isEmpty);
  });

  test('setRoomLiked는 내 uid를 넣고 뺀다', () async {
    await firestore.collection('UserChats').doc('r1').set({'member': ['me'], 'likedMember': <String>[]});

    await repository.setRoomLiked(roomId: 'r1', uid: 'me', liked: true);
    expect((await firestore.collection('UserChats').doc('r1').get()).data()!['likedMember'], ['me']);

    await repository.setRoomLiked(roomId: 'r1', uid: 'me', liked: false);
    expect((await firestore.collection('UserChats').doc('r1').get()).data()!['likedMember'], isEmpty);
  });
}
