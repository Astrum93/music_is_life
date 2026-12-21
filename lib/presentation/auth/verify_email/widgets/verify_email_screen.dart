import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/presentation/auth/verify_email/controllers/verify_email_controller.dart';
import 'package:music_is_life/presentation/auth/widgets/auth_page.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/utils/keep_all.dart';
import 'package:music_is_life/presentation/core/widgets/app_snackbar.dart';
import 'package:music_is_life/routing/app_routes.dart';

/// 메일 인증: 가입 직후, 그리고 인증을 마치지 않은 계정으로 로그인하거나 앱을 켰을 때 나온다.
///
/// 메일의 링크를 누르고 앱으로 돌아오면 저절로 확인해서 홈으로 간다.
/// 뒤로 갈 화면이 없고, 나가는 길은 맨 아래 [처음 화면으로](로그아웃) 하나다.
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  static const guide = [
    '링크를 누르고 앱으로 돌아오면 자동으로 확인해요',
    '메일이 안 오면 스팸함을 확인하거나 메일을 다시 보내 주세요',
    '메일 인증을 마쳐야 Music is Life를 사용할 수 있어요',
  ];

  static const notYetMessage = '아직 인증 전이에요\n메일의 링크를 먼저 눌러 주세요';
  static const doneMessage = '인증이 끝났어요, 반가워요!';

  /// 인증을 확인한 뒤 완료 안내를 보여 주고 홈으로 가기까지 기다리는 시간
  static const homeDelay = Duration(seconds: 2);

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  VerifyEmailController get _controller => Get.find<VerifyEmailController>();
  late final Worker _onVerified;

  @override
  void initState() {
    super.initState();
    _onVerified = ever<bool>(_controller.verified, (done) async {
      if (!done || !mounted) return;
      // 완료 안내를 이 화면에서 보여 준 뒤 홈으로 간다. (바로 넘어가면 홈에서 안내가 떠서 어색하다)
      showDoneSnackBar(context, VerifyEmailScreen.doneMessage);
      await Future<void>.delayed(VerifyEmailScreen.homeDelay);
      if (!mounted) return;
      Get.offAllNamed(Routes.home);
    });
  }

  @override
  void dispose() {
    _onVerified.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    // 인증을 확인하고 홈으로 가기를 기다리는 중이면 다시 확인하지 않는다.
    if (_controller.verified.value) return;
    final result = await _controller.check(silent: false);
    if (!mounted || _controller.verified.value) return;
    switch (result) {
      case Success(value: false):
        showErrorSnackBar(context, VerifyEmailScreen.notYetMessage);
      case Success():
        break; // 홈 이동은 _onVerified가 한다.
      case Failed(:final failure):
        showErrorSnackBar(context, failure.message);
    }
  }

  Future<void> _resend() async {
    final result = await _controller.resend();
    if (!mounted) return;
    switch (result) {
      case Success():
        showDoneSnackBar(context, '인증 메일을 다시 보냈어요');
      case Failed(:final failure):
        showErrorSnackBar(context, failure.message);
    }
  }

  Future<void> _leave() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) =>
          Theme(data: AppTheme.light, child: const LeaveVerificationDialog()),
    );
    if (ok != true) return;
    await _controller.leave();
    Get.offAllNamed(Routes.welcome);
  }

  @override
  Widget build(BuildContext context) {
    return AuthPage(
      showBack: false,
      footer: AuthSwitchLink(
        question: '메일 주소를 잘못 입력했나요?',
        action: '처음 화면으로',
        onPressed: _leave,
      ),
      title: '메일을\n확인해 주세요',
      subtitle: '${_controller.email} 으로 인증 메일을 보냈어요',
      children: [
        const AuthGuideList(VerifyEmailScreen.guide),
        SizedBox(height: AppSpacing.xl),
        Obx(() => AuthSubmitButton(
              label: '인증했어요',
              loading: _controller.checking.value,
              onPressed: _check,
            )),
        SizedBox(height: AppSpacing.s),
        Obx(() {
          final wait = _controller.cooldown.value;
          final busy = _controller.sending.value;
          final c = context.colors;
          return OutlinedButton(
            onPressed: wait > 0 || busy ? null : _resend,
            style: OutlinedButton.styleFrom(
              minimumSize: Size.fromHeight(54.w),
              backgroundColor: c.surface,
              foregroundColor: c.textPrimary,
              side: BorderSide(color: c.border),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(14.w))),
            ),
            child: Text(
              wait > 0 ? '메일 다시 보내기 · $wait초' : '메일 다시 보내기',
              style: context.textStyles.labelLarge?.copyWith(
                  color: wait > 0 || busy ? c.textTertiary : c.textPrimary),
            ),
          );
        }),
      ],
    );
  }
}

/// [처음 화면으로]를 눌렀을 때: 돌아가면 어떻게 되는지 알려 주고 묻는다.
class LeaveVerificationDialog extends StatelessWidget {
  const LeaveVerificationDialog({super.key});

  static const message = '같은 메일로 로그인하면 인증을 이어서 할 수 있어요\n'
      '메일이 틀렸다면 다른 닉네임으로 새로 가입해 주세요';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    return Dialog(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: 24.w),
      shape: RoundedRectangleBorder(borderRadius: AppRadius.borderXxl),
      child: Padding(
        padding: EdgeInsets.fromLTRB(20.w, 24.w, 20.w, 20.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('처음 화면으로 돌아갈까요?',
                textAlign: TextAlign.center,
                style: t.headlineSmall?.copyWith(fontSize: 20.sp)),
            SizedBox(height: AppSpacing.s),
            Text(keepAll(message),
                textAlign: TextAlign.center,
                style: t.bodyMedium?.copyWith(
                    fontSize: 14.sp, height: 1.5, color: c.textSecondary)),
            SizedBox(height: 20.w),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    style: FilledButton.styleFrom(
                      minimumSize: Size.fromHeight(50.w),
                      backgroundColor: c.background,
                      foregroundColor: c.textPrimary,
                    ),
                    child: const Text('취소'),
                  ),
                ),
                SizedBox(width: AppSpacing.s),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: FilledButton.styleFrom(
                      minimumSize: Size.fromHeight(50.w),
                      backgroundColor: c.textPrimary,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('돌아가기'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
