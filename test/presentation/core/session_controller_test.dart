import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/auth_user.dart';
import 'package:music_is_life/domain/models/sign_up_params.dart';
import 'package:music_is_life/domain/repositories/auth_repository.dart';
import 'package:music_is_life/presentation/core/controllers/session_controller.dart';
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

  final changes = StreamController<AuthUser?>.broadcast();
  AuthUser? user = const AuthUser(uid: 'me');

  /// 있으면 signOut이 이것을 기다린다. (로그아웃 처리 중에 프레임이 지나가는 상황)
  Completer<void>? signOutGate;

  @override
  Stream<AuthUser?> authStateChanges() => changes.stream;

  @override
  AuthUser? get currentUser => user;

  @override
  Future<Result<void>> sendEmailVerification() async => const Success(null);

  @override
  Future<Result<AuthUser>> reloadCurrentUser() async =>
      const Success(AuthUser(uid: 'me'));

  @override
  Future<Result<void>> signOut() async {
    user = null;
    changes.add(null);
    await signOutGate?.future;
    return const Success(null);
  }

  @override
  Future<Result<void>> deleteAccount({required String password}) async =>
      const Success(null);

  @override
  Future<Result<AuthUser>> signIn(
          {required String email, required String password}) =>
      throw UnimplementedError();

  @override
  Future<Result<AuthUser>> signUp(SignUpParams params) =>
      throw UnimplementedError();
}

void main() {
  late _FakeAuthRepository auth;
  late SessionController session;

  setUp(() {
    auth = _FakeAuthRepository();
    session = Get.put(SessionController(auth));
  });
  tearDown(Get.reset);

  test('현재 사용자는 저장소에서 바로 읽어, 가입 직후 닉네임이 들어간 값도 바로 보인다', () {
    // 스트림 이벤트 없이 저장소 값만 바뀐 상황 (가입 뒤 닉네임 저장)
    auth.user = const AuthUser(uid: 'me', displayName: '새닉네임');

    expect(session.requireUser.displayName, '새닉네임');
    auth.user = null;
    expect(session.isLoggedIn, isFalse);
    expect(() => session.requireUser, throwsStateError);
  });

  Future<void> pumpHome(WidgetTester tester) async {
    await tester.pumpWidget(GetMaterialApp(
      initialRoute: Routes.home,
      getPages: [
        GetPage(name: Routes.welcome, page: () => const Text('웰컴')),
        GetPage(name: Routes.home, page: () => const Text('홈')),
      ],
    ));
  }

  testWidgets('앱이 모르는 사이에 로그아웃되면 웰컴으로 보낸다', (tester) async {
    await pumpHome(tester);

    auth.user = null;
    auth.changes.add(null);
    await tester.pumpAndSettle();

    expect(find.text('웰컴'), findsOneWidget);
  });

  testWidgets('앱에서 로그아웃하는 중에는 끼어들지 않고, 끝난 뒤 부르는 쪽이 웰컴으로 보낸다', (tester) async {
    await pumpHome(tester);
    auth.signOutGate = Completer();

    final logout = session.logout();
    // 로그아웃 처리가 끝나기 전에 프레임이 여러 번 지나가도 홈에 그대로 있다.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(Get.currentRoute, Routes.home);

    auth.signOutGate!.complete();
    await logout;
    Get.offAllNamed(Routes.welcome);
    await tester.pumpAndSettle();

    expect(find.text('웰컴'), findsOneWidget);
  });
}
