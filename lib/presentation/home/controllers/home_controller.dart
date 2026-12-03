import 'dart:async';

import 'package:get/get.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';

/// 홈 탭 틀의 상태: 내 프로필(일기장 탭 아이콘의 인생곡 앨범)과 지금 보이는 하단 탭
///
/// 예전 HomeData는 사진 하나를 보여주려고 모든 사용자·게시물·플레이리스트를 읽었고,
/// FutureBuilder 때문에 화면을 다시 그릴 때마다 또 읽었다.
class HomeController extends GetxController {
  HomeController(this._profileRepository, {required this.uid});

  final ProfileRepository _profileRepository;

  /// 로그인한 나
  final String uid;

  final me = Rxn<UserProfile>();

  /// 하단 탭 번호. 홈 0 · 라운지 1 · 메신저 2 · 일기장 3
  final tabIndex = 0.obs;

  static const diaryTab = 3;

  /// 하단 탭을 바꾼다. 다른 화면(미니 프로필 등)에서 일기장 탭으로 보낼 때도 쓴다.
  void selectTab(int index) => tabIndex.value = index;

  StreamSubscription<UserProfile?>? _subscription;

  @override
  void onInit() {
    super.onInit();
    _subscription = _profileRepository.watchProfile(uid).listen(me.call);
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
