import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/friend_relations.dart';

/// 팔로우 Repository (서로 팔로우하면 친구)
abstract interface class FriendsRepository {
  /// 관계가 바뀔 때마다 내보낸다. 문서가 없으면 [FriendRelations.empty].
  Stream<FriendRelations> watchRelations(String uid);

  /// [me]가 [target]을 팔로우한다. (내 following, 상대 follower를 함께 갱신)
  Future<Result<void>> follow({required String me, required String target});

  /// [me]가 [target]을 언팔로우한다.
  Future<Result<void>> unfollow({required String me, required String target});
}
