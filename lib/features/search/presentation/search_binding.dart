import 'package:get/get.dart';
import 'package:music_is_life/domain/repositories/contents_repository.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';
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
