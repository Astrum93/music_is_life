import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/chat.dart';

/// 메신저 Repository
abstract interface class MessengerRepository {
  /// [uid]가 멤버인 채팅방
  Stream<List<ChatRoom>> watchRooms(String uid);

  /// 채팅방 메시지 (최신순)
  Stream<List<ChatMessage>> watchMessages(String roomId);

  /// 메시지를 보낸다. 같은 batch로 채팅방의 마지막 메시지를 바꾸고,
  /// [memberUids] 중 보낸 사람을 뺀 멤버의 안 읽은 수를 1씩 늘린다.
  Future<Result<void>> sendMessage({
    required String roomId,
    required String senderUid,
    required String senderName,
    required String text,
    required List<String> memberUids,
  });

  /// [uid]가 [roomId]의 메시지를 모두 읽었다고 표시한다. (안 읽은 수를 0으로)
  Future<Result<void>> markRead({required String roomId, required String uid});

  /// 채팅방을 만든다. [members]는 uid -> 이름이고, 만드는 사람([managerUid])도 포함해야 한다.
  ///
  /// 개인 사진은 올리지 않으므로 채팅방 사진은 없다. 목록에서는 상대 멤버의 인생곡 앨범을 보여준다.
  Future<Result<ChatRoom>> createRoom({
    required String name,
    required Map<String, String> members,
    required String managerUid,
  });

  /// [uid]의 목록에서 채팅방을 지운다. (방과 다른 멤버의 대화는 그대로)
  ///
  /// 지운 시각을 남기고 안 읽은 수를 0으로 한다. 새 메시지가 오면 다시 목록에 나온다.
  Future<Result<void>> hideRoom({required String roomId, required String uid});

  /// 채팅방 즐겨찾기를 켜거나 끈다.
  Future<Result<void>> setRoomLiked({
    required String roomId,
    required String uid,
    required bool liked,
  });
}
