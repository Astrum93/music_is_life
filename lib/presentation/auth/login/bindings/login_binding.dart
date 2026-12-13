import 'package:get/get.dart';
import 'package:music_is_life/domain/repositories/auth_repository.dart';
import 'package:music_is_life/presentation/auth/login/controllers/login_controller.dart';

class LoginBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => LoginController(Get.find<AuthRepository>()));
  }
}
