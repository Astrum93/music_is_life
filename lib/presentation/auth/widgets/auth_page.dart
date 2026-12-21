import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/utils/keep_all.dart';

/// 로그인·회원가입 공통 틀: 뒤로 가기 · 로고 · 큰 제목 · 안내 문구 · [children]
class AuthPage extends StatelessWidget {
  const AuthPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    this.showBack = true,
    this.footer,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;

  /// 왼쪽 위 뒤로 가기. 돌아갈 화면이 없는 곳(메일 인증)에서는 숨긴다.
  final bool showBack;

  /// 화면 맨 아래에 붙여 두는 줄 (스크롤과 상관없이 아래에 있다)
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.light,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Builder(
          builder: (context) {
            final c = context.colors;
            final t = context.textStyles;
            return Scaffold(
              body: SafeArea(
                child: Column(children: [
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(20.w, 4.w, 20.w, 28.w),
                      children: [
                        // 뒤로 가기가 없어도 같은 높이를 비워 두어 화면마다 제목 위치가 같게 한다.
                        SizedBox(
                          height: kMinInteractiveDimension.w,
                          child: showBack
                              ? Align(
                                  alignment: Alignment.centerLeft,
                                  child: IconButton(
                                    tooltip: '뒤로 가기',
                                    onPressed: () =>
                                        Navigator.of(context).maybePop(),
                                    style: IconButton.styleFrom(
                                        padding: EdgeInsets.zero,
                                        alignment: Alignment.centerLeft),
                                    icon: Icon(Icons.arrow_back_ios_new_rounded,
                                        size: 20.w, color: c.textPrimary),
                                  ),
                                )
                              : null,
                        ),
                        SizedBox(height: AppSpacing.l),
                        Text.rich(
                          TextSpan(children: [
                            const TextSpan(text: 'music is life'),
                            TextSpan(
                                text: '.', style: TextStyle(color: c.accent)),
                          ]),
                          style: AppTypography.display(
                              size: 20.w, color: c.textPrimary),
                        ),
                        SizedBox(height: AppSpacing.l),
                        Text(title,
                            style: t.headlineMedium
                                ?.copyWith(fontSize: 28.sp, height: 1.32)),
                        SizedBox(height: AppSpacing.s),
                        Text(keepAll(subtitle),
                            style:
                                t.bodyMedium?.copyWith(color: c.textSecondary)),
                        SizedBox(height: AppSpacing.xxl),
                        ...children,
                      ],
                    ),
                  ),
                  if (footer case final footer?)
                    Padding(
                      padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 8.w),
                      child: footer,
                    ),
                ]),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// 흰 상자 안의 점 목록 안내 (비밀번호 찾기·메일 인증에서 쓴다)
class AuthGuideList extends StatelessWidget {
  const AuthGuideList(this.lines, {super.key});

  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration:
          BoxDecoration(color: c.surface, borderRadius: AppRadius.borderL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final line in lines)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 3.w),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('·  ',
                      style: t.bodyMedium?.copyWith(color: c.textSecondary)),
                  Expanded(
                    child: Text(keepAll(line),
                        style: t.bodyMedium
                            ?.copyWith(fontSize: 14.sp, height: 1.45)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// 입력칸 위의 이름표
class AuthFieldLabel extends StatelessWidget {
  const AuthFieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: 2.w, bottom: AppSpacing.s),
      child: Text(text,
          style: context.textStyles.labelLarge
              ?.copyWith(color: context.colors.textSecondary)),
    );
  }
}

/// 비밀번호 보기/숨기기 버튼 (입력칸의 suffixIcon)
class PasswordVisibilityButton extends StatelessWidget {
  const PasswordVisibilityButton(
      {super.key, required this.obscured, required this.onPressed});

  final bool obscured;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: obscured ? '비밀번호 보기' : '비밀번호 숨기기',
      onPressed: onPressed,
      icon: Icon(
        obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
        size: 20.w,
        color: context.colors.textTertiary,
      ),
    );
  }
}

/// 제출 버튼: 처리 중에는 같은 색을 유지한 채 로딩 표시로 바뀌고 눌리지 않는다.
class AuthSubmitButton extends StatelessWidget {
  const AuthSubmitButton({
    super.key,
    required this.label,
    required this.loading,
    required this.onPressed,
  });

  final String label;
  final bool loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return FilledButton(
      onPressed: loading ? null : onPressed,
      style: FilledButton.styleFrom(
        minimumSize: Size.fromHeight(54.w),
        disabledBackgroundColor: c.textPrimary,
        disabledForegroundColor: c.surface,
      ),
      child: loading
          ? SizedBox.square(
              dimension: 20.w,
              child: CircularProgressIndicator(
                  strokeWidth: 2.2.w, color: c.surface),
            )
          : Text(label),
    );
  }
}

/// 맨 아래 "아직 계정이 없나요? 시작하기" 같은 다른 화면으로 가는 줄
class AuthSwitchLink extends StatelessWidget {
  const AuthSwitchLink({
    super.key,
    required this.question,
    required this.action,
    required this.onPressed,
  });

  final String question;
  final String action;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = context.textStyles;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(question, style: t.bodySmall),
        TextButton(
          onPressed: onPressed,
          child: Text(action,
              style: t.labelLarge?.copyWith(color: context.colors.accentText)),
        ),
      ],
    );
  }
}
