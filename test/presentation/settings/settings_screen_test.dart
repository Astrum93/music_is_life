import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:music_is_life/presentation/settings/widgets/settings_screen.dart';
import 'package:music_is_life/presentation/settings/legal/legal_documents.dart';

void main() {
  setUp(() => PackageInfo.setMockInitialValues(
        appName: 'Music is Life',
        packageName: 'com.example.music_is_life',
        version: '2.2.0',
        buildNumber: '5',
        buildSignature: '',
      ));

  testWidgets('설정 화면은 섹션별 항목을 보여 주고, 로그아웃·회원 탈퇴는 맨 아래에 따로 둔다', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));

    expect(tester.takeException(), isNull);
    expect(find.text('설정'), findsOneWidget);
    expect(find.text('계정'), findsOneWidget);
    expect(find.text('닉네임 변경'), findsOneWidget);
    // 기능이 없는 푸시 알림 자리는 출시 전까지 숨긴다.
    expect(find.text('푸시 알림'), findsNothing);
    expect(find.text('준비 중'), findsNothing);

    await tester.scrollUntilVisible(find.text('회원 탈퇴'), 200);
    expect(find.text('로그아웃'), findsOneWidget);
    // 로그아웃은 정보 섹션의 마지막 항목(앱 버전)보다 아래에 있다.
    expect(tester.getTopLeft(find.text('로그아웃')).dy,
        greaterThan(tester.getTopLeft(find.text('앱 버전')).dy));
  });

  testWidgets('Spotify 연결 관리는 없고, 오픈소스 라이선스를 누르면 라이선스 화면이 열린다', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));

    expect(find.text('Spotify 연결 관리'), findsNothing);
    expect(find.text('음악'), findsNothing);

    // 맨 아래까지 내려 라이선스 항목이 화면 가운데쯤 오게 한다.
    await tester.scrollUntilVisible(find.text('회원 탈퇴'), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('오픈소스 라이선스'));
    await tester.pumpAndSettle();
    expect(find.byType(LicensePage), findsOneWidget);
  });

  testWidgets('앱 버전은 버전과 빌드 번호를 보여 준다', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.scrollUntilVisible(find.text('회원 탈퇴'), 200);
    await tester.pumpAndSettle();

    expect(find.text('2.2.0 (5)'), findsOneWidget);
  });

  testWidgets('이용약관·개인정보처리방침을 누르면 본문 화면이 열린다', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.scrollUntilVisible(find.text('회원 탈퇴'), 200);
    await tester.pumpAndSettle();

    await tester.tap(find.text('개인정보처리방침'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('4. 처리 위탁과 국외 이전'), 300);
    expect(find.textContaining('이전되는 국가: 미국'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('9. 개인정보 보호책임자'), 300);
    expect(find.textContaining(legalContactEmail), findsWidgets);

    await tester.tap(find.byTooltip('뒤로 가기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('이용약관'));
    await tester.pumpAndSettle();
    expect(find.text('제1조 (목적)'), findsOneWidget);
  });

  testWidgets('회원 탈퇴를 누르면 탈퇴 화면이 열린다', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.scrollUntilVisible(find.text('회원 탈퇴'), 200);
    await tester.pumpAndSettle();

    await tester.tap(find.text('회원 탈퇴'));
    await tester.pumpAndSettle();
    expect(find.text('정말 떠나시나요?'), findsOneWidget);
  });
}
