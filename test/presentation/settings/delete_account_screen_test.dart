import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/auth_user.dart';
import 'package:music_is_life/domain/models/sign_up_params.dart';
import 'package:music_is_life/domain/repositories/auth_repository.dart';
import 'package:music_is_life/presentation/core/controllers/session_controller.dart';
import 'package:music_is_life/presentation/settings/widgets/delete_account_screen.dart';
import 'package:music_is_life/routing/app_routes.dart';

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<Result<void>> sendPasswordResetEmail({required String email}) async =>
      const Success(null);

  @override
  Future<Result<void>> changePassword(
          {required String currentPassword,
          required String newPassword}) async =>
      const Success(null);

  Result<void> deleteResult = const Success(null);
  String? deletedWith;

  @override
  Future<Result<void>> deleteAccount({required String password}) async {
    deletedWith = password;
    return deleteResult;
  }

  @override
  Stream<AuthUser?> authStateChanges() => const Stream.empty();

  @override
  AuthUser? get currentUser => const AuthUser(uid: 'me');

  @override
  Future<Result<AuthUser>> signIn(
          {required String email, required String password}) =>
      throw UnimplementedError();

  @override
  Future<Result<AuthUser>> signUp(SignUpParams params) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> sendEmailVerification() async => const Success(null);

  @override
  Future<Result<AuthUser>> reloadCurrentUser() async =>
      const Success(AuthUser(uid: 'me'));

  @override
  Future<Result<void>> signOut() async => const Success(null);
}

void main() {
  late _FakeAuthRepository repository;

  setUp(() {
    repository = _FakeAuthRepository();
    Get.put(SessionController(repository));
  });
  tearDown(Get.reset);

  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(GetMaterialApp(
      home: const DeleteAccountScreen(),
      getPages: [
        GetPage(
            name: Routes.welcome, page: () => const Scaffold(body: Text('웰컴'))),
      ],
    ));
  }

  Finder submitButton() => find.widgetWithText(FilledButton, '탈퇴하기');

  testWidgets('지워지는 것과 남는 것을 보여 주고, 확인 체크와 비밀번호가 있어야 탈퇴 버튼이 눌린다',
      (tester) async {
    await pumpScreen(tester);

    expect(find.text('지워지는 것'), findsOneWidget);
    for (final line in DeleteAccountScreen.deleted) {
      expect(find.text(line), findsOneWidget);
    }
    expect(find.text('채팅방에 보낸 메시지는 대화 상대의 기록이라 남아요.'), findsOneWidget);

    bool enabled() =>
        tester.widget<FilledButton>(submitButton()).onPressed != null;
    expect(enabled(), isFalse);

    await tester.enterText(find.byType(TextField), 'secret123');
    await tester.pump();
    expect(enabled(), isFalse, reason: '확인 체크 전');

    await tester.ensureVisible(find.text('위 내용을 확인했어요'));
    await tester.tap(find.text('위 내용을 확인했어요'));
    await tester.pump();
    expect(enabled(), isTrue);
  });

  testWidgets('탈퇴에 성공하면 입력한 비밀번호로 탈퇴하고 웰컴으로 간다', (tester) async {
    await pumpScreen(tester);

    await tester.enterText(find.byType(TextField), 'secret123');
    await tester.ensureVisible(find.text('위 내용을 확인했어요'));
    await tester.tap(find.text('위 내용을 확인했어요'));
    await tester.pump();
    await tester.ensureVisible(submitButton());
    await tester.tap(submitButton());
    await tester.pumpAndSettle();

    expect(repository.deletedWith, 'secret123');
    expect(find.text('웰컴'), findsOneWidget);
  });

  testWidgets('비밀번호가 틀리면 화면에 남아 안내를 띄운다', (tester) async {
    repository.deleteResult =
        const Failed(AuthFailure('메일 또는 비밀번호가 올바르지 않습니다.'));
    await pumpScreen(tester);

    await tester.enterText(find.byType(TextField), 'wrong1');
    await tester.ensureVisible(find.text('위 내용을 확인했어요'));
    await tester.tap(find.text('위 내용을 확인했어요'));
    await tester.pump();
    await tester.ensureVisible(submitButton());
    await tester.tap(submitButton());
    await tester.pumpAndSettle();

    expect(find.text('메일 또는 비밀번호가 올바르지 않습니다.'), findsOneWidget);
    expect(find.byType(DeleteAccountScreen), findsOneWidget);
  });
}
