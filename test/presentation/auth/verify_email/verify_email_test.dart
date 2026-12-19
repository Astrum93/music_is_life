import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/auth_user.dart';
import 'package:music_is_life/domain/repositories/auth_repository.dart';
import 'package:music_is_life/presentation/auth/verify_email/controllers/verify_email_controller.dart';
import 'package:music_is_life/presentation/auth/verify_email/widgets/verify_email_screen.dart';
import 'package:music_is_life/presentation/core/controllers/session_controller.dart';
import 'package:music_is_life/routing/app_routes.dart';
import 'package:music_is_life/routing/auth_middleware.dart';

/// 검사 대상인 새 계정 (인증 전)
final _newUser = AuthUser(
  uid: 'me',
  email: 'musicislife@gmail.com',
  emailVerified: false,
  createdAt: emailVerificationStartsAt.add(const Duration(hours: 1)),
);

class _FakeAuth implements AuthRepository {
  AuthUser? user = _newUser;

  /// 다음 reload가 돌려줄 결과. null이면 [reloads]가 끝날 때까지 기다린다.
  Result<AuthUser>? nextReload;
  Completer<Result<AuthUser>>? pendingReload;
  int reloadCalls = 0;
  int sends = 0;
  Result<void> sendResult = const Success(null);
  bool signedOut = false;

  @override
  AuthUser? get currentUser => user;

  @override
  Stream<AuthUser?> authStateChanges() => const Stream.empty();

  @override
  Future<Result<AuthUser>> reloadCurrentUser() async {
    reloadCalls++;
    final next = nextReload;
    if (next != null) {
      if (next case Success(:final value)) user = value;
      return next;
    }
    pendingReload = Completer();
    final result = await pendingReload!.future;
    // 기다리는 사이 로그아웃했으면 그대로 로그아웃 상태로 둔다.
    if (result case Success(:final value) when user != null) user = value;
    return result;
  }

  @override
  Future<Result<void>> sendEmailVerification() async {
    sends++;
    return sendResult;
  }

  @override
  Future<Result<void>> signOut() async {
    signedOut = true;
    user = null;
    return const Success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeAuth auth;
  late DateTime now;

  setUp(() {
    auth = _FakeAuth();
    now = DateTime(2026, 12, 20, 12);
    // 앱에서처럼 화면을 옮겨도 남게 permanent로 둔다.
    Get.put(SessionController(auth), permanent: true);
  });
  tearDown(Get.reset);

  group('검사 대상', () {
    test('검사 시작 뒤에 만들고 인증 안 한 계정만 인증이 필요하다', () {
      expect(_newUser.needsEmailVerification, isTrue);
      expect(_newUser.copyWith(emailVerified: true).needsEmailVerification,
          isFalse);
      expect(
          _newUser
              .copyWith(
                  createdAt: emailVerificationStartsAt
                      .subtract(const Duration(seconds: 1)))
              .needsEmailVerification,
          isFalse,
          reason: '시작 전에 만든 계정(운영자·테스트·더미)은 검사하지 않는다');
      expect(_newUser.copyWith(createdAt: null).needsEmailVerification, isFalse,
          reason: '가입 시각을 모르면 막지 않는다');
      expect(const AuthUser(uid: 'x').needsEmailVerification, isFalse);
    });
  });

  group('미들웨어', () {
    test('홈: 로그아웃이면 웰컴, 인증 전이면 메일 인증, 인증했으면 통과', () {
      final home = AuthMiddleware();
      expect(home.redirect(Routes.home)?.name, Routes.verifyEmail);
      auth.user = _newUser.copyWith(emailVerified: true);
      expect(home.redirect(Routes.home), isNull);
      auth.user = null;
      expect(home.redirect(Routes.home)?.name, Routes.welcome);
    });

    test('메일 인증 화면: 인증했으면 홈, 로그아웃이면 웰컴', () {
      final verify = VerifyEmailMiddleware();
      expect(verify.redirect(Routes.verifyEmail), isNull);
      auth.user = _newUser.copyWith(emailVerified: true);
      expect(verify.redirect(Routes.verifyEmail)?.name, Routes.home);
      auth.user = null;
      expect(verify.redirect(Routes.verifyEmail)?.name, Routes.welcome);
    });
  });

  group('VerifyEmailController', () {
    VerifyEmailController make() =>
        VerifyEmailController(Get.find<SessionController>(), now: () => now);

    test('서버에서 인증됐으면 verified가 된다. 아직이면 그대로', () async {
      final c = make();
      auth.nextReload = Success(_newUser);
      expect(await c.check(silent: false), const TypeMatcher<Success<bool>>());
      expect(c.verified.value, isFalse);

      auth.nextReload = Success(_newUser.copyWith(emailVerified: true));
      final result = await c.check(silent: false);
      expect((result as Success<bool>).value, isTrue);
      expect(c.verified.value, isTrue);
    });

    test('조용한 확인은 3초 안에 다시 오면 건너뛴다. 버튼은 항상 확인한다', () async {
      final c = make();
      auth.nextReload = Success(_newUser);
      await c.check(silent: true);
      now = now.add(const Duration(seconds: 1));
      await c.check(silent: true);
      expect(auth.reloadCalls, 1);

      await c.check(silent: false);
      expect(auth.reloadCalls, 2);

      now = now.add(const Duration(seconds: 4));
      await c.check(silent: true);
      expect(auth.reloadCalls, 3);
    });

    test('확인하는 중에 또 확인하면 서버에 한 번만 묻는다', () async {
      final c = make();
      final first = c.check(silent: false);
      await c.check(silent: false);
      expect(auth.reloadCalls, 1);
      auth.pendingReload!.complete(Success(_newUser));
      await first;
    });

    test('기다리는 사이 로그아웃했으면 결과를 버린다', () async {
      final c = make();
      final pending = c.check(silent: true);
      auth.user = null; // 처음 화면으로 돌아감
      auth.pendingReload!
          .complete(Success(_newUser.copyWith(emailVerified: true)));
      await pending;
      expect(c.verified.value, isFalse);
    });

    test('서버 오류는 Failed로 돌려준다', () async {
      final c = make();
      auth.nextReload = const Failed(NetworkFailure());
      expect(await c.check(silent: false), isA<Failed<bool>>());
      expect(c.verified.value, isFalse);
    });

    testWidgets('처음 한 번은 바로 보내고, 그 뒤로는 15초를 기다린다', (tester) async {
      final c = make()..onInit();
      expect(c.cooldown.value, 0);
      await c.resend();
      expect(auth.sends, 1);
      expect(c.cooldown.value, 15);
      await c.resend();
      expect(auth.sends, 1, reason: '기다리는 중에는 보내지 않는다');
      await tester.pump(const Duration(seconds: 15));
      expect(c.cooldown.value, 0);
      await c.resend();
      expect(auth.sends, 2);
      c.onClose();
    });

    test('보내기에 실패하면 기다리지 않고 바로 다시 보낼 수 있다', () async {
      final c = make();
      auth.sendResult = const Failed(AuthFailure('요청이 너무 많습니다.'));
      expect(await c.resend(), isA<Failed<void>>());
      expect(c.cooldown.value, 0);
    });
  });

  group('메일 인증 화면', () {
    Future<void> pump(WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      Get.lazyPut(() =>
          VerifyEmailController(Get.find<SessionController>(), now: () => now));
      await tester.pumpWidget(GetMaterialApp(
        initialRoute: Routes.verifyEmail,
        getPages: [
          GetPage(
              name: Routes.verifyEmail, page: () => const VerifyEmailScreen()),
          GetPage(
              name: Routes.home,
              page: () => const Scaffold(body: Text('HOME'))),
          GetPage(
              name: Routes.welcome,
              page: () => const Scaffold(body: Text('WELCOME'))),
        ],
      ));
      // 화면이 열리면 조용히 한 번 확인한다. (아직 인증 전)
      auth.pendingReload?.complete(Success(_newUser));
      await tester.pump();
    }

    testWidgets('보낸 주소와 안내, 뒤로 가기 없이 [처음 화면으로]를 보여 준다', (tester) async {
      await pump(tester);

      expect(find.textContaining('musicislife@gmail.com'), findsOneWidget);
      for (final line in VerifyEmailScreen.guide) {
        expect(find.text(line), findsOneWidget);
      }
      expect(find.byTooltip('뒤로 가기'), findsNothing);
      expect(find.text('처음 화면으로'), findsOneWidget);
      expect(find.text('메일 다시 보내기'), findsOneWidget, reason: '처음엔 바로 보낼 수 있다');
      expect(auth.reloadCalls, 1, reason: '열리자마자 한 번 확인');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('[인증했어요]: 아직이면 빨간 안내, 인증됐으면 홈으로', (tester) async {
      await pump(tester);

      auth.nextReload = Success(_newUser);
      await tester.tap(find.text('인증했어요'));
      await tester.pump();
      expect(find.text(VerifyEmailScreen.notYetMessage), findsOneWidget);

      auth.nextReload = Success(_newUser.copyWith(emailVerified: true));
      await tester.tap(find.text('인증했어요'));
      await tester.pumpAndSettle(const Duration(seconds: 3));
      expect(find.text('HOME'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 3));
    });

    testWidgets('앱으로 돌아오면 조용히 확인한다: 아직이면 안내 없이 그대로, 인증됐으면 홈으로', (tester) async {
      await pump(tester);

      now = now.add(const Duration(seconds: 4));
      auth.nextReload = Success(_newUser);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(auth.reloadCalls, 2);
      expect(find.text(VerifyEmailScreen.notYetMessage), findsNothing);

      now = now.add(const Duration(seconds: 4));
      auth.nextReload = Success(_newUser.copyWith(emailVerified: true));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      // 완료 안내는 인증 화면에서 보이고, 2초 뒤에 홈으로 간다.
      expect(find.text(VerifyEmailScreen.doneMessage), findsOneWidget);
      expect(find.text('인증했어요'), findsOneWidget);
      expect(find.text('HOME'), findsNothing);
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pumpAndSettle(const Duration(seconds: 3));
      expect(find.text('HOME'), findsOneWidget);

      // 화면을 떠난 뒤에는 앱으로 돌아와도 확인하지 않는다. (리스너 해제)
      final calls = auth.reloadCalls;
      now = now.add(const Duration(seconds: 4));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(auth.reloadCalls, calls);
      expect(Get.isRegistered<VerifyEmailController>(), isFalse);
    });

    testWidgets('[처음 화면으로]: 설명을 보여 주고, 돌아가면 로그아웃하고 웰컴으로', (tester) async {
      await pump(tester);

      await tester.tap(find.text('처음 화면으로'));
      await tester.pumpAndSettle();
      expect(find.text('처음 화면으로 돌아갈까요?'), findsOneWidget);
      expect(find.text(LeaveVerificationDialog.message), findsOneWidget);

      await tester.tap(find.text('취소'));
      await tester.pumpAndSettle();
      expect(auth.signedOut, isFalse);

      await tester.tap(find.text('처음 화면으로'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('돌아가기'));
      await tester.pumpAndSettle();
      expect(auth.signedOut, isTrue);
      expect(find.text('WELCOME'), findsOneWidget);
    });

    testWidgets('[메일 다시 보내기]: 바로 보내고 안내, 15초 동안 막힌다', (tester) async {
      await pump(tester);

      await tester.tap(find.text('메일 다시 보내기'));
      await tester.pump();
      expect(auth.sends, 1);
      expect(find.text('인증 메일을 다시 보냈어요.'), findsOneWidget);
      expect(find.text('메일 다시 보내기 · 15초'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      expect(find.text('메일 다시 보내기 · 14초'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  });
}
