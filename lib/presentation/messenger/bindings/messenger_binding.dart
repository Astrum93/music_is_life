import 'package:get/get.dart';
import 'package:music_is_life/presentation/core/controllers/session_controller.dart';
import 'package:music_is_life/domain/repositories/messenger_repository.dart';
import 'package:music_is_life/presentation/messenger/controllers/create_chat_controller.dart';
import 'package:music_is_life/presentation/messenger/controllers/messenger_controller.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';

/// 홈·마이페이지의 메신저 탭 (채팅방 목록, 채팅방)
class MessengerBinding extends Bindings {
  @override
  void dependencies() {
    final user = Get.find<SessionController>().currentUser.value!;
    Get.lazyPut(
      () => MessengerController(
        Get.find<MessengerRepository>(),
        Get.find<ProfileRepository>(),
        uid: user.uid,
        userName: user.displayName ?? '',
      ),
    );
  }
}

/// 새 채팅방 만들기 화면. 화면을 닫으면 입력 상태도 함께 사라진다.
class CreateChatBinding extends Bindings {
  @override
  void dependencies() {
    final user = Get.find<SessionController>().currentUser.value!;
    Get.lazyPut(
      () => CreateChatController(
        Get.find<MessengerRepository>(),
        uid: user.uid,
        userName: user.displayName ?? '',
        email: user.email ?? '',
      ),
    );
  }
}
