import 'package:get/get.dart';
import 'package:music_is_life/domain/repositories/auth_repository.dart';
import 'package:music_is_life/domain/repositories/name_repository.dart';
import 'package:music_is_life/presentation/auth/join/controllers/join_controller.dart';

class JoinBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() =>
        JoinController(Get.find<AuthRepository>(), Get.find<NameRepository>()));
  }
}
