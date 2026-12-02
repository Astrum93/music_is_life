import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_is_life/presentation/settings/widgets/settings_screen.dart';

void main() {
  testWidgets('설정 화면은 섹션별 항목을 보여 주고, 로그아웃·회원 탈퇴는 맨 아래에 따로 둔다',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));

    expect(tester.takeException(), isNull);
    expect(find.text('설정'), findsOneWidget);
    expect(find.text('계정'), findsOneWidget);
    // 아직 기능이 없는 자리는 "준비 중"으로 표시한다.
    expect(find.text('닉네임 변경'), findsOneWidget);
    expect(find.text('준비 중'), findsWidgets);

    await tester.scrollUntilVisible(find.text('회원 탈퇴'), 200);
    expect(find.text('로그아웃'), findsOneWidget);
    // 로그아웃은 정보 섹션의 마지막 항목(앱 버전)보다 아래에 있다.
    expect(tester.getTopLeft(find.text('로그아웃')).dy,
        greaterThan(tester.getTopLeft(find.text('앱 버전')).dy));
  });
}
