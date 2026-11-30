import 'package:get/get.dart';
import 'package:music_is_life/features/contents/domain/repositories/contents_repository.dart';
import 'package:music_is_life/features/profile/domain/repositories/profile_repository.dart';
import 'package:music_is_life/features/search/presentation/search_controller.dart';

class SearchBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(
      () => AppSearchController(
          Get.find<ProfileRepository>(), Get.find<ContentsRepository>()),
    );
  }
}
