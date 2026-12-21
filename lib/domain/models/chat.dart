import 'package:freezed_annotation/freezed_annotation.dart';

part 'chat.freezed.dart';

/// 채팅방 (chatRooms/{id})
@freezed
abstract class ChatRoom with _$ChatRoom {
  const ChatRoom._();

  const factory ChatRoom({
    required String id,
    required String name,
    @Default('') String imageUrl,

    /// 멤버 uid (Firestore 쿼리·보안 규칙용)
    @Default(<String>[]) List<String> memberUids,

    /// 멤버 uid -> 화면에 보여줄 이름
    @Default(<String, String>{}) Map<String, String> memberNames,

    /// 즐겨찾기(좋아요)한 멤버 uid
    @Default(<String>[]) List<String> likedBy,

    /// 마지막 메시지 (목록에 보여 준다). 이 기능 전에 만든 방에는 없다.
    ChatLastMessage? lastMessage,

    /// 멤버 uid -> 안 읽은 메시지 수. 메시지를 보내면 다른 멤버 수가 1씩 늘고, 방에 들어가면 내 수가 0이 된다.
    @Default(<String, int>{}) Map<String, int> unreadCounts,

    /// 방을 만든 시각. 메시지가 없는 방의 목록 정렬에 쓴다.
    DateTime? createdAt,

    /// 멤버 uid -> 그 멤버가 목록에서 방을 지운 시각.
    /// 지운 뒤 새 메시지가 오면 다시 목록에 나오고, 지우기 전 메시지는 그 멤버에게 보이지 않는다.
    @Default(<String, DateTime>{}) Map<String, DateTime> hiddenAt,
  }) = _ChatRoom;

  /// [uid]가 지운 뒤로 새 메시지가 없어서 목록에서 숨길 방인지
  bool isHiddenFor(String uid) {
    final hidden = hiddenAt[uid];
    if (hidden == null) return false;
    final last = lastActivityAt;
    return last == null || !last.isAfter(hidden);
  }

  /// [uid]가 안 읽은 메시지 수
  int unreadFor(String uid) => unreadCounts[uid] ?? 0;

  /// 목록 정렬 기준: 마지막 메시지 시각, 없으면 만든 시각
  DateTime? get lastActivityAt => lastMessage?.sentAt ?? createdAt;

  /// 화면에 보여줄 멤버 이름 목록 (이름이 없으면 uid)
  List<String> get memberDisplayNames =>
      [for (final uid in memberUids) memberNames[uid] ?? uid];

  /// 채팅방 목록에 보여 줄 멤버 이름 요약
  ///
  /// 두 명까지는 이름을 모두 쓰고, 세 명부터는 앞의 두 명만 쓰고 나머지는 "외 N명"으로 줄인다.
  /// 예) "여름바다, 모래알" / "여름바다, 모래알 외 3명"
  String get memberSummary {
    final names = memberDisplayNames;
    if (names.length <= 2) return names.join(', ');
    return '${names.take(2).join(', ')} 외 ${names.length - 2}명';
  }

  bool isLikedBy(String uid) => likedBy.contains(uid);

  /// 1:1 대화면 [uid]가 아닌 상대, 여럿이 하는 대화면 null
  String? peerOf(String uid) {
    final others = [
      for (final u in memberUids)
        if (u != uid) u
    ];
    return others.length == 1 ? others.single : null;
  }
}

/// 채팅방 목록에 보여 줄 마지막 메시지 (chatRooms/{id}.lastMessage)
@freezed
abstract class ChatLastMessage with _$ChatLastMessage {
  const factory ChatLastMessage({
    required String text,
    required String senderUid,
    required String senderName,
    required DateTime sentAt,
  }) = _ChatLastMessage;
}

/// 채팅 메시지 (chatRooms/{roomId}/messages/{id})
@freezed
abstract class ChatMessage with _$ChatMessage {
  const factory ChatMessage({
    required String id,
    required String senderUid,

    /// 보낸 당시 이름 (화면 표시용으로 함께 저장된 값)
    required String senderName,
    required String text,
    required DateTime sentAt,
  }) = _ChatMessage;
}
