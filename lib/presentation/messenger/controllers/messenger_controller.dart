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

  /// 내 채팅방 (즐겨찾기 먼저, 그다음 최근에 대화한 방이 위로)
  final rooms = <ChatRoom>[].obs;

  /// 목록 탭: true면 안 읽은 메시지가 있는 방만 본다.
  final unreadOnly = false.obs;

  /// 안 읽은 메시지가 있는 방 수 (탭 이름에 붙인다)
  int get unreadRoomCount => rooms.where((r) => r.unreadFor(uid) > 0).length;

  /// 지금 탭에 보여 줄 방 (순서는 [rooms]와 같다)
  List<ChatRoom> get visibleRooms => unreadOnly.value
      ? [
          for (final r in rooms)
            if (r.unreadFor(uid) > 0) r
        ]
      : rooms.toList();

  StreamSubscription<List<ChatRoom>>? _subscription;

  @override
  void onInit() {
    super.onInit();
    _subscription = _messengerRepository.watchRooms(uid).listen((list) {
      final epoch = DateTime.fromMillisecondsSinceEpoch(0);
      // 내가 지운 방은 빼고, 즐겨찾기한 방을 맨 위에, 그 안에서는 최근에 대화한 방이 위로
      rooms.assignAll([
        for (final r in list)
          if (!r.isHiddenFor(uid)) r
      ]..sort((a, b) {
          final liked = (b.isLikedBy(uid) ? 1 : 0) - (a.isLikedBy(uid) ? 1 : 0);
          if (liked != 0) return liked;
          return (b.lastActivityAt ?? epoch)
              .compareTo(a.lastActivityAt ?? epoch);
        }));
    });
  }

  /// [room]의 메시지 (최신순). 내가 방을 지운 적이 있으면 그 전 메시지는 뺀다.
  Stream<List<ChatMessage>> watchMessages(ChatRoom room) {
    final hidden = room.hiddenAt[uid];
    final messages = _messengerRepository.watchMessages(room.id);
    if (hidden == null) return messages;
    return messages.map((list) => [
          for (final m in list)
            if (m.sentAt.isAfter(hidden)) m
        ]);
  }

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

  /// 내 목록에서 채팅방을 지운다. 목록에서 바로 빼서 기다리지 않게 보인다.
  Future<Result<void>> hide(ChatRoom room) {
    rooms.removeWhere((r) => r.id == room.id);
    return _messengerRepository.hideRoom(roomId: room.id, uid: uid);
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
