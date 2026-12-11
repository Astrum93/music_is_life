import 'package:get/get.dart';
import 'package:music_is_life/presentation/core/controllers/session_controller.dart';
import 'package:music_is_life/presentation/home/controllers/home_controller.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';
import 'package:music_is_life/presentation/core/utils/user_scope.dart';

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    // 홈은 AuthMiddleware 뒤에 있으므로 로그인한 사용자가 항상 있다.
    final uid = Get.find<SessionController>().requireUser.uid;
    putForUser(() => HomeController(Get.find<ProfileRepository>(), uid: uid));
  }
}
