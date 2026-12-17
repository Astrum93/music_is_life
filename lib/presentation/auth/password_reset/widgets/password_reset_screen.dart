import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/presentation/auth/widgets/auth_page.dart';
import 'package:music_is_life/presentation/core/controllers/session_controller.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/app_snackbar.dart';

/// 비밀번호 찾기: 메일을 받아 재설정 링크를 보내고, 보낸 뒤 안내를 보여 준다.
///
/// 로그인 화면의 "비밀번호를 잊으셨나요?"와 설정 > 비밀번호 변경의
/// "현재 비밀번호가 기억나지 않나요?"에서 연다. [initialEmail]이 있으면 미리 채운다.
class PasswordResetScreen extends StatefulWidget {
  const PasswordResetScreen({super.key, this.initialEmail});

  final String? initialEmail;

  /// 보낸 뒤 보여 주는 안내
  static const guide = [
    '메일의 링크를 눌러 새 비밀번호를 정해 주세요.',
    '메일이 안 오면 스팸함과 가입한 메일 주소가 맞는지 확인해 주세요.',
    '비밀번호를 바꾸면 다시 로그인해야 해요.',
  ];

  @override
  State<PasswordResetScreen> createState() => _PasswordResetScreenState();
}

class _PasswordResetScreenState extends State<PasswordResetScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail ?? '');
  var _autovalidate = AutovalidateMode.disabled;
  var _loading = false;

  /// 메일을 보낸 주소. null이면 아직 보내기 전이다.
  String? _sentTo;

  SessionController get _session => Get.find<SessionController>();

  String? _validateEmail(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty || !v.contains('@')) return '올바른 메일을 입력해 주세요.';
    return null;
  }

  Future<void> _send({bool again = false}) async {
    if (_loading) return;
    FocusScope.of(context).unfocus();
    if (!again && !_formKey.currentState!.validate()) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      return;
    }
    final email = again ? _sentTo! : _email.text.trim();
    setState(() => _loading = true);
    final result = await _session.sendPasswordResetEmail(email);
    if (!mounted) return;
    setState(() => _loading = false);
    switch (result) {
      case Success():
        if (again) showDoneSnackBar(context, '메일을 다시 보냈어요.');
        setState(() => _sentTo = email);
      case Failed(:final failure):
        showErrorSnackBar(context, failure.message);
    }
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sentTo = _sentTo;
    if (sentTo != null) return _buildSent(context, sentTo);
    return AuthPage(
      title: '비밀번호를\n잊으셨나요?',
      subtitle: '가입한 메일을 알려 주시면 새 비밀번호를 만들 수 있는 링크를 보내 드려요.',
      children: [
        Form(
          key: _formKey,
          autovalidateMode: _autovalidate,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AuthFieldLabel('이메일'),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.email],
                autocorrect: false,
                validator: _validateEmail,
                onFieldSubmitted: (_) => _send(),
                decoration: const InputDecoration(hintText: 'name@example.com'),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        AuthSubmitButton(
            label: '재설정 메일 보내기', loading: _loading, onPressed: _send),
      ],
    );
  }

  Widget _buildSent(BuildContext context, String sentTo) {
    // 설정에서 왔으면 비밀번호 변경으로, 로그인 전이면 로그인으로 돌아간다.
    final backLabel = _session.isLoggedIn ? '돌아가기' : '로그인으로 돌아가기';
    return AuthPage(
      title: '메일을\n보냈어요',
      subtitle: '$sentTo 으로 비밀번호 재설정 링크를 보냈어요.',
      children: [
        Builder(builder: (context) {
          final c = context.colors;
          final t = context.textStyles;
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                color: c.surface, borderRadius: AppRadius.borderL),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final line in PasswordResetScreen.guide)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('·  ',
                            style:
                                t.bodyMedium?.copyWith(color: c.textSecondary)),
                        Expanded(
                          child: Text(line,
                              style: t.bodyMedium
                                  ?.copyWith(fontSize: 14, height: 1.45)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        }),
        const SizedBox(height: AppSpacing.xl),
        AuthSubmitButton(
          label: backLabel,
          loading: false,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        const SizedBox(height: AppSpacing.s),
        Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: _loading ? null : () => _send(again: true),
              child: Text('메일 다시 보내기',
                  style: context.textStyles.labelLarge
                      ?.copyWith(color: context.colors.accentText)),
            ),
          ),
        ),
      ],
    );
  }
}
