import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:music_is_life/common/stream_logging.dart';
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/data/models/chat_mapper.dart';
import 'package:music_is_life/domain/models/chat.dart';
import 'package:music_is_life/domain/repositories/messenger_repository.dart';

class FirebaseMessengerRepository implements MessengerRepository {
  FirebaseMessengerRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _rooms =>
      _firestore.collection('chatRooms');

  @override
  Stream<List<ChatRoom>> watchRooms(String uid) => _rooms
      // 보안 규칙: member에 내 uid가 있는 방만 읽을 수 있다.
      .where('member', arrayContains: uid)
      .snapshots()
      .logErrors('chatRooms 내 채팅방')
      .map((snap) =>
          [for (final d in snap.docs) chatRoomFromFirestore(d.id, d.data())]);

  @override
  Stream<List<ChatMessage>> watchMessages(String roomId) => _rooms
      .doc(roomId)
      .collection('messages')
      .orderBy('timestamp', descending: true)
      .snapshots()
      .logErrors('chatRooms 메시지')
      .map((snap) => [
            for (final d in snap.docs) chatMessageFromFirestore(d.id, d.data())
          ]);

  @override
  Future<Result<void>> sendMessage({
    required String roomId,
    required String senderUid,
    required String senderName,
    required String text,
    required List<String> memberUids,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return const Failed(InvalidRequestFailure('메시지를 입력해 주세요', code: 'empty'));
    }
    try {
      final room = _rooms.doc(roomId);
      // 메시지와 채팅방의 마지막 메시지·안 읽은 수를 한 batch로 써서, 목록과 채팅방이 어긋나지 않게 한다.
      // (예전에는 "분 + 마이크로초"로 만든 문자열을 문서 ID로 써서 ID가 겹칠 수 있었다. 지금은 자동 ID)
      final batch = _firestore.batch()
        ..set(room.collection('messages').doc(), {
          'sender': senderUid,
          'senderName': senderName,
          'text': trimmed,
          // 기기 시계가 아니라 서버 시간으로 저장한다. (보안 규칙이 request.time과 같은지 확인)
          'timestamp': FieldValue.serverTimestamp(),
        })
        ..update(room, {
          'lastMessage': {
            'text': trimmed,
            'senderUid': senderUid,
            'senderName': senderName,
            'sentAt': FieldValue.serverTimestamp(),
          },
          for (final uid in memberUids)
            if (uid != senderUid)
              FieldPath(['unread', uid]): FieldValue.increment(1),
        });
      await batch.commit();
      return const Success(null);
    } on FirebaseException catch (e) {
      return Failed(
          ServerFailure('메시지를 보내지 못했어요\n잠시 뒤 다시 시도해 주세요', code: e.code));
    } catch (e) {
      return Failed(UnknownFailure('메시지를 보내지 못했어요\n잠시 뒤 다시 시도해 주세요', e));
    }
  }

  @override
  Future<Result<void>> markRead(
      {required String roomId, required String uid}) async {
    try {
      await _rooms.doc(roomId).update({
        FieldPath(['unread', uid]): 0
      });
      return const Success(null);
    } on FirebaseException catch (e) {
      return Failed(
          ServerFailure('읽음 표시를 하지 못했어요\n잠시 뒤 다시 시도해 주세요', code: e.code));
    }
  }

  @override
  Future<Result<void>> hideRoom(
      {required String roomId, required String uid}) async {
    try {
      await _rooms.doc(roomId).update({
        FieldPath(['hiddenAt', uid]): FieldValue.serverTimestamp(),
        FieldPath(['unread', uid]): 0,
      });
      return const Success(null);
    } on FirebaseException catch (e) {
      return Failed(
          ServerFailure('채팅방을 삭제하지 못했어요\n잠시 뒤 다시 시도해 주세요', code: e.code));
    }
  }

  @override
  Future<Result<ChatRoom>> createRoom({
    required String name,
    required Map<String, String> members,
    required String managerUid,
  }) async {
    if (name.trim().isEmpty || members.isEmpty) {
      return const Failed(
          InvalidRequestFailure('필요한 정보를 입력해 주세요', code: 'invalid'));
    }
    try {
      // 채팅방 이름이 같아도 다른 방을 덮어쓰지 않도록 자동 ID를 쓴다.
      final doc = _rooms.doc();
      await doc.set({
        'chatName': name.trim(),
        // 개인 사진은 올리지 않는다. 예전 채팅방과 형식을 맞추려고 필드는 빈 문자열로 남긴다.
        'chatImage': '',
        // 예전에는 방장 메일(manager)을 저장했다. 공개되는 문서라 uid로 바꿨다.
        'managerUid': managerUid,
        'member': members.keys.toList(),
        'memberNames': members,
        'likedMember': <String>[],
        'createdAt': FieldValue.serverTimestamp(),
      });
      return Success(ChatRoom(
        id: doc.id,
        name: name.trim(),
        memberUids: members.keys.toList(),
        memberNames: members,
      ));
    } on FirebaseException catch (e) {
      return Failed(
          ServerFailure('채팅방을 만들지 못했어요\n잠시 뒤 다시 시도해 주세요', code: e.code));
    } catch (e) {
      return Failed(UnknownFailure('채팅방을 만들지 못했어요\n잠시 뒤 다시 시도해 주세요', e));
    }
  }

  @override
  Future<Result<void>> setRoomLiked({
    required String roomId,
    required String uid,
    required bool liked,
  }) async {
    try {
      await _rooms.doc(roomId).update({
        'likedMember': liked
            ? FieldValue.arrayUnion([uid])
            : FieldValue.arrayRemove([uid]),
      });
      return const Success(null);
    } on FirebaseException catch (e) {
      return Failed(
          ServerFailure('즐겨찾기를 바꾸지 못했어요\n잠시 뒤 다시 시도해 주세요', code: e.code));
    } catch (e) {
      return Failed(UnknownFailure('즐겨찾기를 바꾸지 못했어요\n잠시 뒤 다시 시도해 주세요', e));
    }
  }
}
