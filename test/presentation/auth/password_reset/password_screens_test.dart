import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/auth_user.dart';
import 'package:music_is_life/domain/repositories/auth_repository.dart';
import 'package:music_is_life/presentation/auth/password_reset/widgets/password_reset_screen.dart';
import 'package:music_is_life/presentation/core/controllers/session_controller.dart';
import 'package:music_is_life/presentation/settings/widgets/change_password_screen.dart';
import 'package:music_is_life/routing/app_routes.dart';

class _FakeAuthRepository implements AuthRepository {
  AuthUser? user;
  final sentTo = <String>[];
  Result<void> changeResult = const Success(null);
  ({String current, String next})? changed;

  @override
  Future<Result<void>> sendPasswordResetEmail({required String email}) async {
    sentTo.add(email);
    return const Success(null);
  }

  @override
  Future<Result<void>> changePassword(
      {required String currentPassword, required String newPassword}) async {
    changed = (current: currentPassword, next: newPassword);
    return changeResult;
  }

  @override
  Stream<AuthUser?> authStateChanges() => const Stream.empty();

  @override
  AuthUser? get currentUser => user;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeAuthRepository repository;

  setUp(() {
    repository = _FakeAuthRepository();
    Get.put(SessionController(repository));
  });
  tearDown(Get.reset);

  Future<void> pump(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(GetMaterialApp(
      home: home,
      getPages: [
        GetPage(
          name: Routes.passwordReset,
          page: () =>
              PasswordResetScreen(initialEmail: Get.arguments as String?),
        ),
      ],
    ));
  }

  group('비밀번호 찾기', () {
    testWidgets('메일을 미리 채우고, 보내면 보낸 주소와 안내를 보여 준다', (tester) async {
      await pump(
          tester, const PasswordResetScreen(initialEmail: 'me@example.com'));

      expect(find.text('me@example.com'), findsOneWidget);
      await tester.tap(find.text('재설정 메일 보내기'));
      await tester.pumpAndSettle();

      expect(repository.sentTo, ['me@example.com']);
      expect(find.text('메일을\n보냈어요'), findsOneWidget);
      for (final line in PasswordResetScreen.guide) {
        expect(find.text(line), findsOneWidget);
      }
      // 로그인 전이면 로그인으로 돌아간다고 안내한다.
      expect(find.text('로그인으로 돌아가기'), findsOneWidget);

      await tester.tap(find.text('메일 다시 보내기'));
      await tester.pump();
      expect(repository.sentTo, ['me@example.com', 'me@example.com']);
    });

    testWidgets('메일 형식이 틀리면 보내지 않는다', (tester) async {
      await pump(tester, const PasswordResetScreen());

      await tester.enterText(find.byType(TextFormField), 'not-mail');
      await tester.tap(find.text('재설정 메일 보내기'));
      await tester.pump();

      expect(repository.sentTo, isEmpty);
      expect(find.text('올바른 메일을 입력해 주세요.'), findsOneWidget);
    });
  });

  group('비밀번호 변경', () {
    setUp(() =>
        repository.user = const AuthUser(uid: 'me', email: 'me@example.com'));

    Finder field(int i) => find.byType(TextFormField).at(i);

    testWidgets('새 비밀번호가 짧거나, 지금과 같거나, 확인과 다르면 바꾸지 않는다', (tester) async {
      await pump(tester, const ChangePasswordScreen());

      await tester.enterText(field(0), 'oldpass123');
      await tester.enterText(field(1), 'oldpass123');
      await tester.enterText(field(2), 'other1');
      await tester.tap(find.text('비밀번호 바꾸기'));
      await tester.pump();

      expect(repository.changed, isNull);
      expect(find.text('지금 쓰는 비밀번호와 다르게 정해 주세요.'), findsOneWidget);
      expect(find.text('새 비밀번호가 서로 달라요.'), findsOneWidget);

      await tester.enterText(field(1), '123');
      await tester.pump();
      expect(find.text('비밀번호를 8자리 이상 입력해 주세요.'), findsOneWidget);
    });

    testWidgets('맞게 입력하면 바꾸고 이전 화면으로 돌아간다', (tester) async {
      await pump(
        tester,
        Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const ChangePasswordScreen())),
              child: const Text('설정'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('설정'));
      await tester.pumpAndSettle();

      await tester.enterText(field(0), 'old123');
      await tester.enterText(field(1), 'newpass123');
      await tester.enterText(field(2), 'newpass123');
      await tester.tap(find.text('비밀번호 바꾸기'));
      await tester.pumpAndSettle();

      expect(repository.changed, (current: 'old123', next: 'newpass123'));
      expect(find.text('비밀번호를 바꿨어요.'), findsOneWidget);
      expect(find.byType(ChangePasswordScreen), findsNothing);
    });

    testWidgets('현재 비밀번호가 틀리면 알려 주고 화면에 남는다', (tester) async {
      repository.changeResult =
          const Failed(AuthFailure('현재 비밀번호가 올바르지 않습니다.'));
      await pump(tester, const ChangePasswordScreen());

      await tester.enterText(field(0), 'wrong1');
      await tester.enterText(field(1), 'newpass123');
      await tester.enterText(field(2), 'newpass123');
      await tester.tap(find.text('비밀번호 바꾸기'));
      await tester.pumpAndSettle();

      expect(find.text('현재 비밀번호가 올바르지 않습니다.'), findsOneWidget);
      expect(find.byType(ChangePasswordScreen), findsOneWidget);
    });

    testWidgets('현재 비밀번호가 기억나지 않으면 내 메일로 비밀번호 찾기를 연다', (tester) async {
      await pump(tester, const ChangePasswordScreen());

      await tester.tap(find.text('현재 비밀번호가 기억나지 않나요?'));
      await tester.pumpAndSettle();

      expect(find.byType(PasswordResetScreen), findsOneWidget);
      expect(find.text('me@example.com'), findsOneWidget);
    });
  });
}
