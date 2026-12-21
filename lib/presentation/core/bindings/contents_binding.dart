import 'package:get/get.dart';
import 'package:music_is_life/presentation/core/controllers/session_controller.dart';
import 'package:music_is_life/domain/repositories/contents_repository.dart';
import 'package:music_is_life/presentation/core/controllers/contents_controller.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';
import 'package:music_is_life/presentation/core/utils/user_scope.dart';

/// 홈(피드·라운지)과 마이페이지(내 게시물·작성)에서 쓰는 게시물 의존성
class ContentsBinding extends Bindings {
  @override
  void dependencies() {
    // 홈·마이페이지는 AuthMiddleware 뒤에 있으므로 로그인한 사용자가 항상 있다.
    final user = Get.find<SessionController>().requireUser;
    putForUser(
      () => ContentsController(
        Get.find<ContentsRepository>(),
        Get.find<ProfileRepository>(),
        uid: user.uid,
        userName: user.displayName ?? '',
      ),
    );
  }
}
