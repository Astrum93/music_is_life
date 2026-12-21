import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/presentation/auth/widgets/auth_page.dart';
import 'package:music_is_life/presentation/auth/widgets/password_rule.dart';
import 'package:music_is_life/presentation/core/controllers/session_controller.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/app_snackbar.dart';
import 'package:music_is_life/presentation/core/widgets/screen_top_bar.dart';
import 'package:music_is_life/routing/app_routes.dart';

/// 설정 > 비밀번호 변경: 현재 비밀번호 · 새 비밀번호 · 새 비밀번호 확인
///
/// 현재 비밀번호가 기억나지 않으면 비밀번호 찾기(재설정 메일)로 보낸다.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  final _nextFocus = FocusNode();
  final _confirmFocus = FocusNode();
  var _autovalidate = AutovalidateMode.disabled;
  var _loading = false;
  var _obscureCurrent = true;
  var _obscureNext = true;
  var _obscureConfirm = true;

  SessionController get _session => Get.find<SessionController>();

  String? _validateCurrent(String? v) =>
      (v ?? '').isEmpty ? '현재 비밀번호를 입력해 주세요' : null;

  String? _validateNext(String? v) {
    final error = validateNewPassword(v);
    if (error != null) return error;
    if (v == _current.text) return '지금 쓰는 비밀번호와 다르게 정해 주세요';
    return null;
  }

  String? _validateConfirm(String? v) =>
      v != _next.text ? '새 비밀번호가 서로 달라요' : null;

  Future<void> _submit() async {
    if (_loading) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      return;
    }
    setState(() => _loading = true);
    final result = await _session.changePassword(
        currentPassword: _current.text, newPassword: _next.text);
    if (!mounted) return;
    setState(() => _loading = false);
    switch (result) {
      case Success():
        showDoneSnackBar(context, '비밀번호를 바꿨어요');
        Navigator.of(context).pop();
      case Failed(:final failure):
        showErrorSnackBar(context, failure.message);
    }
  }

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    _nextFocus.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  Widget _passwordField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required bool obscured,
    required VoidCallback onToggle,
    required FormFieldValidator<String> validator,
    required ValueChanged<String> onSubmitted,
    FocusNode? focusNode,
    TextInputAction action = TextInputAction.next,
    Iterable<String> autofill = const [AutofillHints.newPassword],
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AuthFieldLabel(label),
        TextFormField(
          controller: controller,
          focusNode: focusNode,
          enabled: !_loading,
          obscureText: obscured,
          textInputAction: action,
          autofillHints: autofill,
          validator: validator,
          onFieldSubmitted: onSubmitted,
          decoration: InputDecoration(
            hintText: hint,
            suffixIcon: PasswordVisibilityButton(
                obscured: obscured, onPressed: onToggle),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.light,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Builder(builder: (context) {
          final c = context.colors;
          final t = context.textStyles;
          return Scaffold(
            body: SafeArea(
              child: ListView(
                padding: EdgeInsets.only(bottom: AppSpacing.xxl),
                children: [
                  const ScreenTopBar(title: '비밀번호 변경'),
                  Padding(
                    padding: EdgeInsets.fromLTRB(20.w, 12.w, 20.w, 0),
                    child: Form(
                      key: _formKey,
                      autovalidateMode: _autovalidate,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('새 비밀번호로\n바꿀게요',
                              style: t.headlineMedium
                                  ?.copyWith(fontSize: 26.sp, height: 1.32)),
                          SizedBox(height: AppSpacing.s),
                          Text('지금 이 기기는 로그인이 그대로 유지돼요',
                              style: t.bodyMedium
                                  ?.copyWith(color: c.textSecondary)),
                          SizedBox(height: AppSpacing.xl),
                          _passwordField(
                            label: '현재 비밀번호',
                            hint: '지금 쓰는 비밀번호',
                            controller: _current,
                            obscured: _obscureCurrent,
                            onToggle: () => setState(
                                () => _obscureCurrent = !_obscureCurrent),
                            validator: _validateCurrent,
                            onSubmitted: (_) => _nextFocus.requestFocus(),
                            autofill: const [AutofillHints.password],
                          ),
                          SizedBox(height: AppSpacing.l),
                          _passwordField(
                            label: '새 비밀번호',
                            hint: '새로 쓸 비밀번호',
                            controller: _next,
                            focusNode: _nextFocus,
                            obscured: _obscureNext,
                            onToggle: () =>
                                setState(() => _obscureNext = !_obscureNext),
                            validator: _validateNext,
                            onSubmitted: (_) => _confirmFocus.requestFocus(),
                          ),
                          PasswordRuleHints(controller: _next),
                          SizedBox(height: AppSpacing.l),
                          _passwordField(
                            label: '새 비밀번호 확인',
                            hint: '한 번 더 입력',
                            controller: _confirm,
                            focusNode: _confirmFocus,
                            obscured: _obscureConfirm,
                            onToggle: () => setState(
                                () => _obscureConfirm = !_obscureConfirm),
                            validator: _validateConfirm,
                            onSubmitted: (_) => _submit(),
                            action: TextInputAction.done,
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _loading
                                  ? null
                                  : () => Get.toNamed(Routes.passwordReset,
                                      arguments: _session.currentUser?.email),
                              child: Text('현재 비밀번호가 기억나지 않나요?',
                                  style: t.labelLarge
                                      ?.copyWith(color: c.textSecondary)),
                            ),
                          ),
                          SizedBox(height: AppSpacing.m),
                          AuthSubmitButton(
                            label: '비밀번호 바꾸기',
                            loading: _loading,
                            onPressed: _submit,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
