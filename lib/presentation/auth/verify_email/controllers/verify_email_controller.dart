import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/auth_user.dart';
import 'package:music_is_life/presentation/core/controllers/session_controller.dart';

/// 메일 인증 화면의 상태.
///
/// 인증했는지는 세 번 확인한다: 화면이 열릴 때, 앱으로 돌아올 때(다른 앱에서 링크를 누르고 온 경우),
/// [인증했어요]를 누를 때. 앞의 둘은 조용히 확인하고, 버튼만 결과를 알려 준다.
/// 인증된 것을 알면 [verified]가 true가 되고, 화면이 홈으로 보낸다.
class VerifyEmailController extends GetxController {
  VerifyEmailController(this._session, {DateTime Function()? now})
      : _now = now ?? DateTime.now;

  final SessionController _session;
  final DateTime Function() _now;

  /// 다시 보낸 뒤 또 보내기까지 기다리는 시간(초).
  /// 처음 한 번은 바로 보낼 수 있다. (가입 때 메일이 안 갔거나 늦을 수 있어서)
  static const resendCooldown = 15;

  /// 조용히 확인할 때 이보다 짧은 간격이면 건너뛴다.
  /// (iPhone은 알림 센터를 내렸다 올리기만 해도 앱으로 돌아온 것으로 알린다)
  static const autoCheckGap = Duration(seconds: 3);

  /// 인증을 확인했다. 화면은 이 값을 보고 홈으로 간다.
  final verified = false.obs;

  /// [인증했어요]로 확인하는 중 (버튼 로딩 표시)
  final checking = false.obs;

  /// 메일을 보내는 중
  final sending = false.obs;

  /// 다시 보내기까지 남은 초. 0이면 보낼 수 있다.
  final cooldown = 0.obs;

  AppLifecycleListener? _lifecycle;
  Timer? _timer;
  DateTime? _lastCheck;
  bool _inFlight = false;

  String get email => _session.currentUser?.email ?? '';

  @override
  void onInit() {
    super.onInit();
    _lifecycle = AppLifecycleListener(onResume: () => check(silent: true));
  }

  @override
  void onReady() {
    super.onReady();
    // 앱 시작 때 확인이 늦어 저장된 값으로 들어왔을 수 있어서, 열리자마자 한 번 확인한다.
    check(silent: true);
  }

  /// 서버에 인증했는지 물어본다.
  ///
  /// 인증됐으면 Success(true), 아직이면 Success(false).
  /// [silent]이면 짧은 간격의 반복을 건너뛰고, 건너뛰거나 다른 확인과 겹치면 Success(false)를 돌려준다.
  Future<Result<bool>> check({required bool silent}) async {
    if (verified.value || _inFlight) return const Success(false);
    final last = _lastCheck;
    if (silent && last != null && _now().difference(last) < autoCheckGap) {
      return const Success(false);
    }
    final uid = _session.currentUser?.uid;
    if (uid == null) return const Success(false);

    _inFlight = true;
    _lastCheck = _now();
    if (!silent) checking.value = true;
    try {
      final result = await _session.reloadUser();
      // 기다리는 사이 화면을 떠났거나 다른 계정이 되었으면 결과를 버린다.
      if (isClosed || _session.currentUser?.uid != uid) {
        return const Success(false);
      }
      switch (result) {
        case Success(:final value):
          if (!value.needsEmailVerification) {
            verified.value = true;
            return const Success(true);
          }
          return const Success(false);
        case Failed(:final failure):
          return Failed(failure);
      }
    } finally {
      _inFlight = false;
      if (!isClosed) checking.value = false;
    }
  }

  /// 인증 메일을 다시 보낸다. 기다리는 중이거나 보내는 중이면 아무것도 하지 않는다.
  Future<Result<void>> resend() async {
    if (cooldown.value > 0 || sending.value) {
      return const Failed(AuthFailure('잠시 후 다시 보낼 수 있어요.'));
    }
    sending.value = true;
    try {
      final result = await _session.sendEmailVerification();
      if (result is Success && !isClosed) _startCooldown();
      return result;
    } finally {
      if (!isClosed) sending.value = false;
    }
  }

  /// 처음 화면으로 돌아간다. (로그아웃. 화면 이동은 부르는 쪽이 한다)
  Future<Result<void>> leave() => _session.logout();

  void _startCooldown() {
    _timer?.cancel();
    cooldown.value = resendCooldown;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      cooldown.value = cooldown.value - 1;
      if (cooldown.value <= 0) {
        cooldown.value = 0;
        t.cancel();
      }
    });
  }

  @override
  void onClose() {
    _lifecycle?.dispose();
    _lifecycle = null;
    _timer?.cancel();
    super.onClose();
  }
}
