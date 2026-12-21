import 'package:freezed_annotation/freezed_annotation.dart';

part 'friend_relations.freezed.dart';

/// 한 사용자의 팔로우 관계 (friendLists/{uid}). 모두 uid 목록이다.
///
/// 친구는 따로 저장하지 않는다. 서로 팔로우하면 친구다. (채팅방에 초대할 수 있다)
@freezed
abstract class FriendRelations with _$FriendRelations {
  const FriendRelations._();

  const factory FriendRelations({
    /// 나를 팔로우하는 사용자
    @Default(<String>[]) List<String> followers,

    /// 내가 팔로우하는 사용자
    @Default(<String>[]) List<String> following,
  }) = _FriendRelations;

  static const empty = FriendRelations();

  /// 서로 팔로우하는 사용자 (내가 팔로우한 순서)
  List<String> get friends {
    final back = followers.toSet();
    return [
      for (final uid in following)
        if (back.contains(uid)) uid
    ];
  }

  bool isFollowing(String uid) => following.contains(uid);

  bool isFollowedBy(String uid) => followers.contains(uid);

  bool isFriend(String uid) => isFollowing(uid) && isFollowedBy(uid);
}
