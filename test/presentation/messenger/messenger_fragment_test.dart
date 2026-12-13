import '../helpers/fake_safety.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/friend_relations.dart';
import 'package:music_is_life/domain/repositories/friends_repository.dart';
import 'package:music_is_life/presentation/core/controllers/friends_controller.dart';
import 'package:music_is_life/domain/models/chat.dart';
import 'package:music_is_life/domain/repositories/messenger_repository.dart';
import 'package:music_is_life/presentation/messenger/controllers/messenger_controller.dart';
import 'package:music_is_life/presentation/messenger/widgets/messenger_fragment.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';

class _FakeMessengerRepository implements MessengerRepository {
  _FakeMessengerRepository(this.rooms);

  final List<ChatRoom> rooms;
  final liked = <({String roomId, bool liked})>[];
  final hidden = <String>[];

  @override
  Stream<List<ChatRoom>> watchRooms(String uid) => Stream.value(rooms);

  @override
  Stream<List<ChatMessage>> watchMessages(String roomId) =>
      const Stream.empty();

  @override
  Future<Result<void>> hideRoom(
      {required String roomId, required String uid}) async {
    hidden.add(roomId);
    return const Success(null);
  }

  @override
  Future<Result<void>> markRead(
      {required String roomId, required String uid}) async {
    return const Success(null);
  }

  @override
  Future<Result<void>> setRoomLiked(
      {required String roomId,
      required String uid,
      required bool liked}) async {
    this.liked.add((roomId: roomId, liked: liked));
    return const Success(null);
  }

  @override
  Future<Result<void>> sendMessage(
          {required String roomId,
          required String senderUid,
          required String senderName,
          required String text,
          required List<String> memberUids}) =>
      throw UnimplementedError();

  @override
  Future<Result<ChatRoom>> createRoom(
          {required String name,
          required Map<String, String> members,
          required String managerUid}) =>
      throw UnimplementedError();
}

class _FakeProfileRepository implements ProfileRepository {
  _FakeProfileRepository(this.profiles);

  final Map<String, UserProfile> profiles;

  @override
  Stream<UserProfile?> watchProfile(String uid) => Stream.value(profiles[uid]);

  @override
  Future<Result<List<UserProfile>>> fetchProfiles(List<String> uids) async =>
      Success([
        for (final uid in uids)
          if (profiles[uid] != null) profiles[uid]!
      ]);

  @override
  Future<Result<List<UserProfile>>> fetchAllProfiles() async =>
      Success(profiles.values.toList());

  @override
  Future<Result<void>> updateIntroduction(String uid, String introduction) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> updateTrack(String uid, ProfileTrack track) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> updateAvatar(String uid, ProfileTrack? avatar) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> updateTaste(String uid, ProfileTaste taste) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> updateRecordVisibility(
          String uid, RecordVisibility visibility) async =>
      const Success(null);
}

class _FakeFriendsRepository implements FriendsRepository {
  _FakeFriendsRepository(this.following);

  final List<String> following;

  @override
  Stream<FriendRelations> watchRelations(String uid) =>
      Stream.value(FriendRelations(
          friends: const [], followers: const [], following: following));

  @override
  Future<Result<void>> follow(
          {required String me, required String target}) async =>
      const Success(null);

  @override
  Future<Result<void>> unfollow(
          {required String me, required String target}) async =>
      const Success(null);

  @override
  Future<Result<void>> addFriend(
          {required String me, required String friend}) async =>
      const Success(null);
}

UserProfile _profile(String uid, {ProfileTrack? track}) =>
    UserProfile(uid: uid, userName: uid, track: track);

Future<_FakeMessengerRepository> _pump(
  WidgetTester tester, {
  required List<ChatRoom> rooms,
  List<String> following = const [],
  Map<String, DateTime> blocked = const {},
}) async {
  tester.view.physicalSize = const Size(360, 760);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final profiles = _FakeProfileRepository({
    'me': _profile('me'),
    'neon': _profile('neon',
        track: const ProfileTrack(
            id: '1',
            name: '도시의 불빛',
            artistsName: '네온 라디오',
            imageUrl: 'https://example.com/1.jpg')),
    'sea': _profile('sea',
        track: const ProfileTrack(
            id: '2',
            name: '파도 소리',
            artistsName: '해변의 오후',
            imageUrl: 'https://example.com/2.jpg')),
    'noSong': _profile('noSong'),
  });
  final messenger = _FakeMessengerRepository(rooms);
  putFakeSafety(blocked: blocked);
  Get.put(MessengerController(messenger, profiles, uid: 'me', userName: 'me'));
  Get.put(FriendsController(_FakeFriendsRepository(following), profiles,
      uid: 'me'));

  await tester.pumpWidget(const MaterialApp(home: MessengerFragment()));
  await tester.pump();
  await tester.pump();
  return messenger;
}

void main() {
  tearDown(Get.reset);

  testWidgets('친구들의 인생곡과 채팅방 목록을 보여주고, 즐겨찾기를 누를 수 있다', (tester) async {
    final messenger = await _pump(
      tester,
      following: const ['neon', 'sea', 'noSong'],
      rooms: const [
        ChatRoom(
          id: 'r1',
          name: '새벽 감성 모임',
          memberUids: ['me', 'neon', 'sea'],
          memberNames: {'me': '나', 'neon': 'night_neon', 'sea': 'morae_al'},
        ),
        ChatRoom(
            id: 'r2', name: '', memberUids: ['me', 'sea'], likedBy: ['me']),
      ],
    );

    expect(tester.takeException(), isNull);
    expect(find.text('친구들의 인생곡'), findsOneWidget);
    expect(find.text('♪ 도시의 불빛'), findsOneWidget);
    expect(find.text('♪ 파도 소리'), findsOneWidget);
    // 인생곡이 없는 친구는 나오지 않는다.
    expect(find.text('noSong'), findsNothing);

    expect(find.text('새벽 감성 모임'), findsOneWidget);
    expect(find.text('나, night_neon 외 1명'), findsOneWidget);
    expect(find.text('이름 없는 채팅방'), findsOneWidget);

    // 왼쪽으로 밀면 즐겨찾기·삭제 버튼이 나온다.
    await tester.drag(find.text('새벽 감성 모임'), const Offset(-300, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('like-r1')).hitTestable());
    await tester.pumpAndSettle();
    expect(messenger.liked, [(roomId: 'r1', liked: true)]);
  });

  testWidgets('밀어서 삭제를 누르고 확인하면 내 목록에서 지운다', (tester) async {
    final messenger = await _pump(
      tester,
      rooms: const [
        ChatRoom(id: 'r1', name: '지울 방', memberUids: ['me', 'sea']),
      ],
    );

    await tester.drag(find.text('지울 방'), const Offset(-300, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('hide-r1')).hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('채팅방을 삭제할까요?'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, '삭제'));
    await tester.pumpAndSettle();
    expect(messenger.hidden, ['r1']);
    expect(find.text('지울 방'), findsNothing);
  });

  testWidgets('안 읽은 메시지가 있으면 이름 요약 대신 마지막 메시지와 안 읽은 수를 보여준다', (tester) async {
    final sent = DateTime.now().subtract(const Duration(minutes: 5));
    ChatLastMessage last(String text) => ChatLastMessage(
        text: text, senderUid: 'neon', senderName: 'night_neon', sentAt: sent);
    await _pump(
      tester,
      rooms: [
        ChatRoom(
          id: 'unread',
          name: '안 읽은 방',
          memberUids: const ['me', 'neon'],
          memberNames: const {'me': '나', 'neon': 'night_neon'},
          lastMessage: last('이 곡 들어 봐'),
          unreadCounts: const {'me': 3},
        ),
        ChatRoom(
          id: 'read',
          name: '다 읽은 방',
          memberUids: const ['me', 'sea'],
          memberNames: const {'me': '나', 'sea': 'morae_al'},
          lastMessage: last('읽은 메시지'),
        ),
      ],
    );

    expect(tester.takeException(), isNull);
    expect(find.text('이 곡 들어 봐'), findsOneWidget);
    expect(find.text('나, night_neon'), findsNothing);
    expect(find.text('3'), findsOneWidget);
    // 다 읽은 방은 마지막 메시지 대신 멤버 이름, 안 읽은 수 배지는 없다.
    expect(find.text('읽은 메시지'), findsNothing);
    expect(find.text('나, morae_al'), findsOneWidget);
    expect(find.text('5분'), findsNWidgets(2));
  });

  testWidgets('안 읽음 탭은 안 읽은 메시지가 있는 방만, 순서는 그대로 보여준다', (tester) async {
    final messenger = await _pump(
      tester,
      rooms: [
        ChatRoom(
          id: 'read',
          name: '다 읽은 방',
          memberUids: const ['me', 'sea'],
          lastMessage: ChatLastMessage(
              text: 'a',
              senderUid: 'sea',
              senderName: 'sea',
              sentAt: DateTime(2026, 12, 4, 12)),
        ),
        ChatRoom(
          id: 'unread',
          name: '안 읽은 방',
          memberUids: const ['me', 'neon'],
          unreadCounts: const {'me': 2},
          lastMessage: ChatLastMessage(
              text: '새 메시지',
              senderUid: 'neon',
              senderName: 'neon',
              sentAt: DateTime(2026, 12, 4, 10)),
        ),
      ],
    );
    expect(messenger.rooms.length, 2);
    expect(find.text('안 읽음 1'), findsOneWidget);
    expect(find.text('다 읽은 방'), findsOneWidget);

    await tester.tap(find.text('안 읽음 1'));
    await tester.pumpAndSettle();
    expect(find.text('다 읽은 방'), findsNothing);
    expect(find.text('안 읽은 방'), findsOneWidget);
  });

  testWidgets('안 읽은 방이 없으면 안 읽음 탭에 안내 문구를 보여준다', (tester) async {
    await _pump(tester, rooms: const [
      ChatRoom(id: 'r', name: '방', memberUids: ['me'])
    ]);

    await tester.tap(find.text('안 읽음'));
    await tester.pumpAndSettle();
    expect(find.text('안 읽은 메시지가 없어요.'), findsOneWidget);
  });

  testWidgets('목록을 내려도 제목과 새 채팅방 만들기 버튼은 위에 남는다', (tester) async {
    await _pump(
      tester,
      following: const ['neon', 'sea'],
      rooms: [
        for (var i = 0; i < 20; i++)
          ChatRoom(id: 'r$i', name: '방 $i', memberUids: const ['me', 'sea']),
      ],
    );
    final button = find.byTooltip('새 채팅방 만들기');
    final top = tester.getTopLeft(button).dy;

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('친구들의 인생곡').hitTestable(), findsNothing); // 내용은 올라갔고
    expect(tester.getTopLeft(button).dy, top); // 버튼은 그 자리
    expect(button.hitTestable(), findsOneWidget);
  });

  testWidgets('채팅방이 없으면 안내 문구, 인생곡 있는 친구가 없으면 그 줄을 숨긴다', (tester) async {
    await _pump(tester, rooms: const []);
    expect(find.text('아직 채팅방이 없어요.'), findsOneWidget);
    expect(find.text('친구들의 인생곡'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('차단한 사람과의 1:1 방과 그 사람의 인생곡은 보이지 않고, 단체방은 남는다', (tester) async {
    await _pump(
      tester,
      following: const ['neon', 'sea'],
      blocked: {'sea': DateTime(2026, 12, 11)},
      rooms: const [
        ChatRoom(id: 'r1', name: '단체방', memberUids: ['me', 'neon', 'sea']),
        ChatRoom(id: 'r2', name: '둘이서', memberUids: ['me', 'sea']),
      ],
    );

    expect(find.text('♪ 도시의 불빛'), findsOneWidget);
    expect(find.text('♪ 파도 소리'), findsNothing);
    expect(find.text('단체방'), findsOneWidget);
    expect(find.text('둘이서'), findsNothing);
  });
}
