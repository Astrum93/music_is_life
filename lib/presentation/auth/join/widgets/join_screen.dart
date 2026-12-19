import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/routing/app_routes.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/widgets/app_snackbar.dart';
import 'package:music_is_life/presentation/auth/join/controllers/join_controller.dart';
import 'package:music_is_life/presentation/auth/widgets/auth_page.dart';
import 'package:music_is_life/presentation/auth/widgets/name_field.dart';
import 'package:music_is_life/presentation/auth/widgets/password_rule.dart';
import 'package:music_is_life/presentation/auth/join/widgets/phone_number_formatter.dart';

/// 회원가입: 이름 · 이메일 · 비밀번호(+재확인) · 휴대전화 · [가입하기] · 로그인으로 가기
class JoinScreen extends StatefulWidget {
  const JoinScreen({super.key});

  @override
  State<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends State<JoinScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameKey = GlobalKey<NameFieldState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  var _obscure = true;

  // 가입하기를 눌렀을 때 이미 가입된 메일로 밝혀진 메일. 메일을 고치면 지운다.
  // (입력 중에는 확인하지 않는다. 누구나 어떤 메일이 가입됐는지 알아낼 수 있게 되므로)
  String? _takenEmail;

  // 처음에는 입력 중에 오류를 띄우지 않고, 한 번 제출한 뒤부터 바로바로 알려준다.
  var _autovalidate = AutovalidateMode.disabled;

  JoinController get _controller => Get.find<JoinController>();

  Future<void> _submit() async {
    if (_controller.isLoading.value) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidate = AutovalidateMode.onUserInteraction);
      return;
    }
    _formKey.currentState!.save();

    final result = await _controller.join();
    if (!mounted) return;
    switch (result) {
      case Success():
        // 가입하면 바로 로그인된 상태다. 메일 인증을 마쳐야 하므로 인증 화면으로 간다.
        Get.offAllNamed(Routes.verifyEmail);
      case Failed(failure: AuthFailure(code: 'name-already-in-use')):
        _nameKey.currentState?.markTaken(_controller.name);
      case Failed(failure: AuthFailure(code: 'email-already-in-use')):
        setState(() => _takenEmail = _controller.email);
      case Failed(:final failure):
        showErrorSnackBar(context, failure.message);
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visibility = PasswordVisibilityButton(
      obscured: _obscure,
      onPressed: () => setState(() => _obscure = !_obscure),
    );
    const gap = SizedBox(height: AppSpacing.l);

    return AuthPage(
      title: '나만의 음악 일기장을\n시작해요',
      subtitle: '한 곡씩 쌓일 당신의 스펙트럼이 여기서 시작돼요.',
      children: [
        Form(
          key: _formKey,
          autovalidateMode: _autovalidate,
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const AuthFieldLabel('이름'),
                NameField(
                  key: _nameKey,
                  check: _controller.checkName,
                  validator: _controller.validateName,
                  onSaved: (value) => _controller.name = value!.trim(),
                  helperText: '다른 사람에게 보이는 이름이에요.',
                ),
                gap,
                const AuthFieldLabel('이메일'),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  autocorrect: false,
                  validator: _controller.validateEmail,
                  onSaved: (value) => _controller.email = value!.trim(),
                  onChanged: (_) {
                    if (_takenEmail != null) setState(() => _takenEmail = null);
                  },
                  forceErrorText: _takenEmail == null ? null : '이미 가입된 메일이에요.',
                  decoration:
                      const InputDecoration(hintText: 'name@example.com'),
                ),
                if (_takenEmail != null)
                  Row(
                    children: [
                      TextButton(
                        onPressed: () => Get.offNamed(Routes.login),
                        child: Text('로그인하기',
                            style: TextStyle(color: context.colors.accentText)),
                      ),
                      TextButton(
                        onPressed: () => Get.toNamed(Routes.passwordReset,
                            arguments: _takenEmail),
                        child: Text('비밀번호 찾기',
                            style:
                                TextStyle(color: context.colors.textSecondary)),
                      ),
                    ],
                  ),
                gap,
                const AuthFieldLabel('비밀번호'),
                TextFormField(
                  controller: _password,
                  obscureText: _obscure,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  validator: _controller.validatePassword,
                  // 재확인 검사가 지금 입력한 비밀번호와 비교하도록 입력할 때마다 넘긴다.
                  onChanged: (value) => _controller.password = value,
                  decoration:
                      InputDecoration(hintText: '비밀번호', suffixIcon: visibility),
                ),
                PasswordRuleHints(controller: _password),
                const SizedBox(height: AppSpacing.s),
                TextFormField(
                  obscureText: _obscure,
                  textInputAction: TextInputAction.next,
                  validator: _controller.validatePasswordConfirm,
                  onSaved: (value) => _controller.passwordConfirm = value!,
                  decoration: const InputDecoration(hintText: '비밀번호 한 번 더'),
                ),
                gap,
                const AuthFieldLabel('휴대전화'),
                TextFormField(
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.telephoneNumber],
                  inputFormatters: const [PhoneNumberFormatter()],
                  validator: _controller.validatePhoneNumber,
                  onSaved: (value) => _controller.phoneNumber = value!.trim(),
                  onFieldSubmitted: (_) => _submit(),
                  decoration: const InputDecoration(hintText: '010-1234-5678'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Obx(() => AuthSubmitButton(
              label: '가입하기',
              loading: _controller.isLoading.value,
              onPressed: _submit,
            )),
        const SizedBox(height: AppSpacing.m),
        AuthSwitchLink(
          question: '이미 계정이 있나요?',
          action: '로그인',
          // 회원가입 화면을 로그인으로 바꾼다. 뒤로 가면 웰컴으로 돌아간다.
          onPressed: () => Get.offNamed(Routes.login),
        ),
      ],
    );
  }
}
