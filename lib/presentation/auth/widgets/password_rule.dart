import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter/material.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';

/// 새 비밀번호 규칙: 8자리 이상, 영문 소문자와 숫자를 모두 포함. 대문자·특수문자는 써도 되고 안 써도 된다.
///
/// 재설정 메일의 웹 페이지는 Firebase 비밀번호 정책이 검사하므로, 바꿀 때 정책도 같이 바꾼다.
/// (정책에는 '영문 아무거나'가 없어서 소문자로 맞춘다)
///
/// 회원가입과 설정 > 비밀번호 변경에서 새로 정하는 비밀번호에만 쓴다.
/// 로그인·현재 비밀번호·회원 탈퇴 확인에는 쓰지 않는다. (예전 6자리 비밀번호 사용자가 막힌다)
enum PasswordRule {
  length('8자리 이상'),
  lowercaseAndDigit('영문 소문자·숫자 포함');

  const PasswordRule(this.label);

  final String label;

  static const minLength = 8;

  bool isMet(String password) => switch (this) {
        length => password.length >= minLength,
        lowercaseAndDigit => password.contains(RegExp('[a-z]')) &&
            password.contains(RegExp('[0-9]')),
      };
}

/// 새 비밀번호 검사 (가입·비밀번호 변경 공통)
String? validateNewPassword(String? value) {
  final v = value ?? '';
  if (v.isEmpty) return '비밀번호를 입력해 주세요';
  if (!PasswordRule.length.isMet(v)) {
    return '비밀번호를 ${PasswordRule.minLength}자리 이상 입력해 주세요';
  }
  if (!PasswordRule.lowercaseAndDigit.isMet(v)) return '영문 소문자와 숫자를 모두 넣어 주세요';
  return null;
}

/// 새 비밀번호 칸 아래에서, 입력하는 동안 지킨 규칙에 체크를 켜 준다.
class PasswordRuleHints extends StatelessWidget {
  const PasswordRuleHints({super.key, required this.controller});

  /// 새 비밀번호 입력칸의 컨트롤러
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.only(top: AppSpacing.s),
      child: ValueListenableBuilder(
        valueListenable: controller,
        builder: (context, value, _) => Wrap(
          spacing: AppSpacing.m,
          runSpacing: AppSpacing.xs,
          children: [
            for (final rule in PasswordRule.values)
              _hint(context, rule.label, rule.isMet(value.text), c),
          ],
        ),
      ),
    );
  }

  Widget _hint(BuildContext context, String label, bool met, AppColorTokens c) {
    final color = met ? c.accentText : c.textSecondary;
    return Semantics(
      label: '$label, ${met ? '충족' : '미충족'}',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(met ? Icons.check_circle : Icons.radio_button_unchecked,
              size: 16.w, color: color),
          SizedBox(width: 4.w),
          Flexible(
            child: Text(label,
                style: context.textStyles.bodySmall?.copyWith(
                    color: color,
                    fontWeight: met ? FontWeight.w700 : FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}
