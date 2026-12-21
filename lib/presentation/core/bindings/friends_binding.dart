import 'package:get/get.dart';
import 'package:music_is_life/presentation/core/controllers/session_controller.dart';
import 'package:music_is_life/domain/repositories/friends_repository.dart';
import 'package:music_is_life/presentation/core/controllers/friends_controller.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';
import 'package:music_is_life/presentation/core/utils/user_scope.dart';
import 'package:music_is_life/domain/repositories/safety_repository.dart';
import 'package:music_is_life/presentation/core/controllers/safety_controller.dart';

/// 홈(드로어·미니 프로필)과 마이페이지(팔로워 수·친구 찾기·팔로워 목록)에서 쓰는 친구 의존성과 차단·신고
class FriendsBinding extends Bindings {
  @override
  void dependencies() {
    // 홈·마이페이지는 AuthMiddleware 뒤에 있으므로 로그인한 사용자가 항상 있다.
    final uid = Get.find<SessionController>().requireUser.uid;
    putForUser(
      () => FriendsController(
        Get.find<FriendsRepository>(),
        Get.find<ProfileRepository>(),
        uid: uid,
      ),
    );
    putForUser(
      () => SafetyController(
        Get.find<SafetyRepository>(),
        Get.find<FriendsRepository>(),
        uid: uid,
      ),
    );
  }
}
