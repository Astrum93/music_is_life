import 'package:get/get.dart';
import 'package:music_is_life/presentation/core/controllers/session_controller.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';
import 'package:music_is_life/presentation/my_page/controllers/profile_controller.dart';
import 'package:music_is_life/presentation/core/utils/user_scope.dart';

class ProfileBinding extends Bindings {
  @override
  void dependencies() {
    // ProfileRepository는 InitialBinding에서 전역으로 등록한다.
    // 마이페이지는 AuthMiddleware 뒤에 있으므로 로그인한 사용자가 항상 있다.
    final uid = Get.find<SessionController>().requireUser.uid;
    putForUser(
        () => ProfileController(Get.find<ProfileRepository>(), uid: uid));
  }
}
