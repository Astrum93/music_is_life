import 'package:get/get.dart';
import 'package:music_is_life/domain/repositories/contents_repository.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';
import 'package:music_is_life/presentation/search/controllers/search_controller.dart';
import 'package:music_is_life/presentation/core/utils/user_scope.dart';

class SearchBinding extends Bindings {
  @override
  void dependencies() {
    putForUser(
      () => AppSearchController(
          Get.find<ProfileRepository>(), Get.find<ContentsRepository>()),
    );
  }
}
