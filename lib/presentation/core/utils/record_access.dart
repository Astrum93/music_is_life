import 'package:get/get.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/presentation/core/controllers/friends_controller.dart';
import 'package:music_is_life/presentation/core/controllers/session_controller.dart';

/// 로그인한 내가 [owner]의 레코드(스펙트럼 등)를 볼 수 있는지. 레코드 공개 범위를 따른다.
///
/// 프로필을 아직 모르면 false: 공개 범위를 확인하기 전에 잠깐이라도 보이지 않게 한다.
/// Obx 안에서 부르면 내 팔로우 관계가 바뀔 때 다시 그려진다.
bool canSeeRecordOf(UserProfile? owner) {
  if (owner == null) return false;
  final me = Get.isRegistered<SessionController>()
      ? Get.find<SessionController>().currentUser?.uid ?? ''
      : '';
  if (!Get.isRegistered<FriendsController>()) {
    return owner.recordVisibleTo(me, following: false, followedBack: false);
  }
  final relations = Get.find<FriendsController>().relations.value;
  return owner.recordVisibleTo(me,
      following: relations.isFollowing(owner.uid),
      followedBack: relations.isFollowedBy(owner.uid));
}
