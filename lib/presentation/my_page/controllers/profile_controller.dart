import 'dart:async';

import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';

/// 내 프로필 화면 상태
class ProfileController extends GetxController {
  ProfileController(this._profileRepository, {required this.uid});

  final ProfileRepository _profileRepository;

  /// 프로필 주인 (현재는 로그인한 나)
  final String uid;

  final profile = Rxn<UserProfile>();
  final isSaving = false.obs;

  StreamSubscription<UserProfile?>? _subscription;

  @override
  void onInit() {
    super.onInit();
    _subscription = _profileRepository.watchProfile(uid).listen(profile.call);
  }

  Future<Result<void>> updateIntroduction(String introduction) =>
      _saving(() => _profileRepository.updateIntroduction(uid, introduction));

  /// 프로필 수정 화면의 [완료]: 바뀐 것만 저장한다.
  /// (인생곡 → 프로필 사진 → 소개 → 나의 취향 순, 하나라도 실패하면 거기서 멈춘다)
  ///
  /// 프로필 사진은 null(인생곡 따라가기)로 되돌릴 수도 있어서 [avatarChanged]로 바뀌었는지 따로 받는다.
  Future<Result<void>> saveProfile({
    String? introduction,
    ProfileTrack? track,
    bool avatarChanged = false,
    ProfileTrack? avatar,
    ProfileTaste? taste,
  }) =>
      _saving(() async {
        if (track != null) {
          final result = await _profileRepository.updateTrack(uid, track);
          if (result is Failed) return result;
        }
        if (avatarChanged) {
          final result = await _profileRepository.updateAvatar(uid, avatar);
          if (result is Failed) return result;
        }
        if (introduction != null) {
          final result =
              await _profileRepository.updateIntroduction(uid, introduction);
          if (result is Failed) return result;
        }
        if (taste != null) {
          return _profileRepository.updateTaste(uid, taste);
        }
        return const Success(null);
      });

  Future<Result<void>> _saving(Future<Result<void>> Function() action) async {
    isSaving.value = true;
    try {
      return await action();
    } finally {
      isSaving.value = false;
    }
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
