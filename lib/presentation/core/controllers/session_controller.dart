import 'dart:async';

import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/auth_user.dart';
import 'package:music_is_life/domain/repositories/auth_repository.dart';

/// 앱 전역 로그인 상태.
///
/// InitialBinding에서 permanent로 등록되며, `AuthMiddleware`와 로그아웃 버튼이 사용한다.
class SessionController extends GetxController {
  SessionController(this._authRepository);

  final AuthRepository _authRepository;

  final currentUser = Rxn<AuthUser>();

  StreamSubscription<AuthUser?>? _subscription;

  bool get isLoggedIn => currentUser.value != null;

  @override
  void onInit() {
    super.onInit();
    currentUser.value = _authRepository.currentUser;
    _subscription = _authRepository.authStateChanges().listen(currentUser.call);
  }

  Future<Result<void>> logout() => _authRepository.signOut();

  /// 회원 탈퇴: 비밀번호로 본인을 확인하고 내 데이터와 계정을 지운다.
  Future<Result<void>> deleteAccount({required String password}) =>
      _authRepository.deleteAccount(password: password);

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
