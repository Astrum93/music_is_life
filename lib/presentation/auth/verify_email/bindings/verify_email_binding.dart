import 'package:get/get.dart';
import 'package:music_is_life/presentation/auth/verify_email/controllers/verify_email_controller.dart';
import 'package:music_is_life/presentation/core/controllers/session_controller.dart';

class VerifyEmailBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => VerifyEmailController(Get.find<SessionController>()));
  }
}
