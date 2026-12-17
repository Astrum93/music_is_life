import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_is_life/presentation/auth/widgets/password_rule.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';

void main() {
  test('새 비밀번호: 8자리 이상이고 영문 소문자와 숫자가 모두 있어야 한다', () {
    expect(validateNewPassword(null), '비밀번호를 입력해 주세요.');
    expect(validateNewPassword(''), '비밀번호를 입력해 주세요.');
    expect(validateNewPassword('abc1234'), '비밀번호를 8자리 이상 입력해 주세요.');
    expect(validateNewPassword('12345678'), '영문 소문자와 숫자를 모두 넣어 주세요.');
    expect(validateNewPassword('abcdefgh'), '영문 소문자와 숫자를 모두 넣어 주세요.');
    expect(validateNewPassword('비밀번호1234'), '영문 소문자와 숫자를 모두 넣어 주세요.');
    expect(validateNewPassword('abcd1234'), isNull);
    expect(validateNewPassword('ABCD1234'), '영문 소문자와 숫자를 모두 넣어 주세요.');
    expect(validateNewPassword('Abcd 1234!@'), isNull);
  });

  testWidgets('입력하는 동안 지킨 규칙에만 체크가 켜진다', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: PasswordRuleHints(controller: controller)),
    ));
    int checked() => find.byIcon(Icons.check_circle).evaluate().length;
    expect(checked(), 0);

    controller.text = 'abc1';
    await tester.pump();
    expect(checked(), 1);
    expect(find.bySemanticsLabel('영문 소문자·숫자 포함, 충족'), findsOneWidget);
    expect(find.bySemanticsLabel('8자리 이상, 미충족'), findsOneWidget);

    controller.text = 'abcd1234';
    await tester.pump();
    expect(checked(), 2);
  });
}
