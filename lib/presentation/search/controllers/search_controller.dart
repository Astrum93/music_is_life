import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/content.dart';
import 'package:music_is_life/domain/repositories/contents_repository.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';

/// 상단 검색 (사용자 이름 / 게시물 제목)
///
/// 예전에는 글자를 하나 칠 때마다 모든 사용자·게시물 문서를 Firestore에서 다시 읽었다.
/// 지금은 화면을 열 때 한 번 불러오고, 입력할 때는 불러온 목록에서 거른다.
class AppSearchController extends GetxController {
  AppSearchController(this._profileRepository, this._contentsRepository);

  final ProfileRepository _profileRepository;
  final ContentsRepository _contentsRepository;

  final userResults = <UserProfile>[].obs;
  final contentResults = <Content>[].obs;

  List<UserProfile> _allUsers = const [];

  /// 화면을 열 때 한 번 읽은 모든 게시물. 사용자 카드의 기록·스펙트럼도 이것으로 계산한다.
  final allContents = <Content>[].obs;
  String _keyword = '';

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    final users = await _profileRepository.fetchAllProfiles();
    if (users case Success(:final value)) _allUsers = value;
    // Firestore는 '중간 글자 포함' 검색을 못 해서, 검색 화면을 열 때만 한 번 전체를 읽는다. (실시간 아님)
    final contents = await _contentsRepository.fetchAll();
    if (contents case Success(:final value)) allContents.assignAll(value);
    search(_keyword);
  }

  void search(String keyword) {
    _keyword = keyword;
    final k = keyword.trim().toLowerCase();
    if (k.isEmpty) {
      userResults.clear();
      contentResults.clear();
      return;
    }
    userResults.assignAll(
        _allUsers.where((u) => u.userName.toLowerCase().contains(k)));
    contentResults.assignAll(
        allContents.where((c) => c.title.toLowerCase().contains(k)));
  }
}
