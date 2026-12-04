import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:music_is_life/domain/models/chat.dart';

List<String> _strList(Object? v) =>
    v is List ? v.whereType<String>().toList() : const <String>[];

String _str(Object? v) => v is String ? v : '';

/// 보낸 직후 서버 시간이 확정되기 전에는 null로 온다. 그동안은 지금 시각으로 본다.
DateTime _time(Object? v) => v is Timestamp ? v.toDate() : DateTime.now();

ChatLastMessage? _lastMessage(Object? v) {
  if (v is! Map) return null;
  final text = _str(v['text']);
  final sender = _str(v['senderUid']);
  if (text.isEmpty || sender.isEmpty) return null;
  final name = _str(v['senderName']);
  return ChatLastMessage(
    text: text,
    senderUid: sender,
    senderName: name.isEmpty ? sender : name,
    sentAt: _time(v['sentAt']),
  );
}

/// UserChats 문서 -> [ChatRoom]
/// (기존 필드 이름: chatName, chatImage, member, memberNames, likedMember / 추가: lastMessage, unread, createdAt, hiddenAt)
ChatRoom chatRoomFromFirestore(String id, Map<String, dynamic> data) {
  final names = data['memberNames'];
  final unread = data['unread'];
  final createdAt = data['createdAt'];
  final hidden = data['hiddenAt'];
  return ChatRoom(
    id: id,
    name: _str(data['chatName']),
    imageUrl: _str(data['chatImage']),
    memberUids: _strList(data['member']),
    memberNames: names is Map
        ? {
            for (final e in names.entries)
              if (e.key is String && e.value is String)
                e.key as String: e.value as String,
          }
        : const {},
    likedBy: _strList(data['likedMember']),
    lastMessage: _lastMessage(data['lastMessage']),
    unreadCounts: unread is Map
        ? {
            for (final e in unread.entries)
              if (e.key is String && e.value is num)
                e.key as String: (e.value as num).toInt(),
          }
        : const {},
    createdAt: createdAt is Timestamp ? createdAt.toDate() : null,
    hiddenAt: hidden is Map
        ? {
            for (final e in hidden.entries)
              if (e.key is String)
                // 지운 직후 서버 시간이 확정되기 전(null)에는 지금 시각으로 본다.
                e.key as String: _time(e.value),
          }
        : const {},
  );
}

/// messages 문서 -> [ChatMessage] (기존 필드 이름: sender, senderName, text, timestamp)
ChatMessage chatMessageFromFirestore(String id, Map<String, dynamic> data) {
  final ts = data['timestamp'];
  final sender = _str(data['sender']);
  final senderName = _str(data['senderName']);
  return ChatMessage(
    id: id,
    senderUid: sender,
    senderName: senderName.isEmpty ? sender : senderName,
    text: _str(data['text']),
    sentAt: _time(ts),
  );
}
