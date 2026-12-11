import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/auth_user.dart';
import 'package:music_is_life/domain/repositories/auth_repository.dart';
import 'package:music_is_life/presentation/core/controllers/music_controller.dart';
import 'package:music_is_life/routing/app_routes.dart';

/// 앱 전역 로그인 상태.
///
/// InitialBinding에서 permanent로 등록되며, `AuthMiddleware`, 각 Binding, 로그아웃·탈퇴가 사용한다.
class SessionController extends GetxController {
  SessionController(this._authRepository);

  final AuthRepository _authRepository;

  StreamSubscription<AuthUser?>? _subscription;

  /// 우리 앱이 로그아웃·탈퇴하는 중. 이때는 부르는 쪽이 웰컴으로 보내므로 [_leaveSignedInScreens]가 끼어들지 않는다.
  var _endingSession = false;

  /// 지금 로그인한 사용자. 로그아웃 상태면 null.
  ///
  /// 저장소(FirebaseAuth)에서 그때그때 읽는다. 예전에는 authStateChanges로 받은 값을 들고 있어서
  /// 가입 직후에는 닉네임이 비어 있는 사용자가 남았고(닉네임은 계정을 만든 다음에 넣는다),
  /// 로그인 직후 스트림이 늦게 오면 이전 값을 읽을 수도 있었다.
  AuthUser? get currentUser => _authRepository.currentUser;

  /// 로그인이 필요한 화면(홈 등)의 Binding에서 쓴다. AuthMiddleware가 먼저 막으므로 보통 null이 아니다.
  AuthUser get requireUser =>
      currentUser ?? (throw StateError('로그인한 사용자가 없습니다.'));

  bool get isLoggedIn => currentUser != null;

  @override
  void onInit() {
    super.onInit();
    _subscription = _authRepository.authStateChanges().listen((user) {
      if (user == null) _leaveSignedInScreens();
    });
  }

  /// 로그아웃한다. 화면 이동(웰컴)은 부르는 쪽이 한다.
  Future<Result<void>> logout() => _endSession(() => _authRepository.signOut());

  /// 비밀번호 재설정 메일을 보낸다. (로그인 전 비밀번호 찾기, 설정의 비밀번호 변경에서 쓴다)
  Future<Result<void>> sendPasswordResetEmail(String email) =>
      _authRepository.sendPasswordResetEmail(email: email);

  /// 현재 비밀번호를 확인하고 새 비밀번호로 바꾼다. 로그인은 그대로 유지된다.
  Future<Result<void>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) =>
      _authRepository.changePassword(
          currentPassword: currentPassword, newPassword: newPassword);

  /// 회원 탈퇴: 비밀번호로 본인을 확인하고 내 데이터와 계정을 지운다. 화면 이동은 부르는 쪽이 한다.
  Future<Result<void>> deleteAccount({required String password}) =>
      _endSession(() => _authRepository.deleteAccount(password: password));

  Future<Result<void>> _endSession(
      Future<Result<void>> Function() action) async {
    _endingSession = true;
    try {
      final result = await action();
      if (result is Success) await _clearDeviceSession();
      return result;
    } finally {
      // 부르는 쪽은 이 Future가 끝난 바로 뒤(같은 마이크로태스크 흐름)에서 웰컴으로 보내므로,
      // 그 사이에 프레임이 끼어 [_leaveSignedInScreens]가 먼저 움직이는 일은 없다.
      _endingSession = false;
    }
  }

  /// 기기에 남아 다음 사람에게 넘어갈 수 있는 이 사용자의 정보를 지운다.
  ///
  /// - Spotify 연결(토큰): 기기에 저장돼서, 지우지 않으면 이 기기로 로그인하는 다음 계정이 그대로 쓴다.
  ///
  /// 홈 화면의 컨트롤러는 홈이 닫힐 때 GetX가 지우므로(putForUser) 여기서 건드리지 않는다.
  Future<void> _clearDeviceSession() async {
    if (Get.isRegistered<MusicController>()) {
      await Get.find<MusicController>().disconnectSpotify();
    }
  }

  /// 앱이 모르는 사이에 로그아웃된 경우(다른 기기에서 탈퇴, 비밀번호 변경으로 세션 만료 등)
  /// 로그인이 필요한 화면에 머물지 않도록 웰컴으로 보낸다.
  ///
  /// 우리 앱의 로그아웃·탈퇴는 스스로 웰컴으로 가므로, 화면 전환이 끝난 다음 프레임에
  /// 아직 로그인이 필요한 화면에 있을 때만 움직인다.
  void _leaveSignedInScreens() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (_endingSession ||
          isLoggedIn ||
          Routes.signedOut.contains(Get.currentRoute)) {
        return;
      }
      await _clearDeviceSession();
      Get.offAllNamed(Routes.welcome);
    });
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
