import 'dart:async';

import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/chat.dart';
import 'package:music_is_life/domain/repositories/messenger_repository.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';

/// 내 채팅방 목록과 채팅방 화면 상태
class MessengerController extends GetxController {
  MessengerController(
    this._messengerRepository,
    this._profileRepository, {
    required this.uid,
    required this.userName,
  });

  final MessengerRepository _messengerRepository;
  final ProfileRepository _profileRepository;

  /// 로그인한 나
  final String uid;
  final String userName;

  /// 내 채팅방 (최근에 대화한 방이 위로)
  final rooms = <ChatRoom>[].obs;

  StreamSubscription<List<ChatRoom>>? _subscription;

  @override
  void onInit() {
    super.onInit();
    _subscription = _messengerRepository.watchRooms(uid).listen((list) {
      final epoch = DateTime.fromMillisecondsSinceEpoch(0);
      rooms.assignAll([...list]..sort((a, b) =>
          (b.lastActivityAt ?? epoch).compareTo(a.lastActivityAt ?? epoch)));
    });
  }

  Stream<List<ChatMessage>> watchMessages(String roomId) =>
      _messengerRepository.watchMessages(roomId);

  bool isMine(ChatMessage message) => message.senderUid == uid;

  /// 메시지 보낸 사람의 현재 프로필 (사진 표시용)
  Stream<UserProfile?> watchSender(String senderUid) =>
      _profileRepository.watchProfile(senderUid);

  /// 목록에서 받은 최신 방 정보 (안 읽은 수 등). 목록에 없으면 [room] 그대로.
  ChatRoom liveRoom(ChatRoom room) =>
      rooms.firstWhereOrNull((r) => r.id == room.id) ?? room;

  Future<Result<void>> send(ChatRoom room, String text) =>
      _messengerRepository.sendMessage(
        roomId: room.id,
        senderUid: uid,
        senderName: userName,
        text: text,
        memberUids: liveRoom(room).memberUids,
      );

  /// 채팅방을 보고 있을 때 부른다. 안 읽은 메시지가 있을 때만 0으로 쓴다. (쓰기 비용 절약)
  Future<void> markRead(ChatRoom room) async {
    if (liveRoom(room).unreadFor(uid) == 0) return;
    await _messengerRepository.markRead(roomId: room.id, uid: uid);
  }

  Future<Result<void>> toggleLike(ChatRoom room) =>
      _messengerRepository.setRoomLiked(
        roomId: room.id,
        uid: uid,
        liked: !room.isLikedBy(uid),
      );

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
