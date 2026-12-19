import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/routing/app_routes.dart';
import 'package:music_is_life/domain/models/auth_user.dart';
import 'package:music_is_life/domain/models/sign_up_params.dart';
import 'package:music_is_life/domain/repositories/auth_repository.dart';
import 'package:music_is_life/presentation/auth/join/controllers/join_controller.dart';
import 'package:music_is_life/presentation/auth/join/widgets/join_screen.dart';

import '../../helpers/fake_name.dart';

class _FakeAuthRepository implements AuthRepository {
  Completer<Result<AuthUser>>? pending;
  SignUpParams? lastSignUp;

  @override
  Future<Result<AuthUser>> signUp(SignUpParams params) {
    lastSignUp = params;
    pending = Completer();
    return pending!.future;
  }

  int verificationSends = 0;

  @override
  Future<Result<void>> sendEmailVerification() async {
    verificationSends++;
    return const Success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<_FakeAuthRepository> _pump(WidgetTester tester,
    {FakeNameRepository? names}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final repository = _FakeAuthRepository();
  Get.put(JoinController(repository, names ?? FakeNameRepository()));
  await tester.pumpWidget(GetMaterialApp(
    initialRoute: Routes.join,
    getPages: [
      GetPage(name: Routes.join, page: () => const JoinScreen()),
      GetPage(
          name: Routes.home, page: () => const Scaffold(body: Text('HOME'))),
      GetPage(
          name: Routes.verifyEmail,
          page: () => const Scaffold(body: Text('VERIFY'))),
      GetPage(
          name: Routes.login, page: () => const Scaffold(body: Text('LOGIN'))),
      GetPage(
          name: Routes.passwordReset,
          page: () => Scaffold(body: Text('RESET ${Get.arguments}'))),
    ],
  ));
  return repository;
}

Finder _field(int index) => find.byType(TextFormField).at(index);

Future<void> _fill(WidgetTester tester,
    {String name = '뮤직러버',
    String email = 'lover@example.com',
    String password = 'secret123',
    String confirm = 'secret123',
    String phone = '010-1234-5678'}) async {
  await tester.enterText(_field(0), name);
  await tester.enterText(_field(1), email);
  await tester.enterText(_field(2), password);
  await tester.enterText(_field(3), confirm);
  await tester.enterText(_field(4), phone);
}

Future<void> _tapJoin(WidgetTester tester) async {
  await tester.scrollUntilVisible(find.text('가입하기'), 200,
      scrollable: find.byType(Scrollable).first);
  await tester.tap(find.text('가입하기'));
  await tester.pump();
}

void main() {
  tearDown(Get.reset);

  testWidgets('비밀번호가 다르면 가입하지 않고 재확인 칸 아래에 알려준다', (tester) async {
    final repository = await _pump(tester);

    await _fill(tester, confirm: 'secret999');
    await _tapJoin(tester);

    expect(repository.lastSignUp, isNull);
    expect(find.text('비밀번호가 일치하지 않습니다.'), findsOneWidget);
  });

  testWidgets('비밀번호가 규칙에 안 맞으면 가입하지 않고 이유를 알려준다', (tester) async {
    final repository = await _pump(tester);

    await _fill(tester, password: '12345678', confirm: '12345678');
    await _tapJoin(tester);

    expect(repository.lastSignUp, isNull);
    expect(find.text('영문 소문자와 숫자를 모두 넣어 주세요.'), findsOneWidget);
  });

  testWidgets('제대로 입력하면 공백을 정리해서 가입하고, 성공하면 인증 메일을 보내고 메일 인증 화면으로 간다',
      (tester) async {
    final repository = await _pump(tester);

    await _fill(tester, name: ' 뮤직러버 ', email: ' lover@example.com ');
    await _tapJoin(tester);

    expect(
      repository.lastSignUp,
      const SignUpParams(
        name: '뮤직러버',
        email: 'lover@example.com',
        password: 'secret123',
        phoneNumber: '010-1234-5678',
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    repository.pending!.complete(const Success(AuthUser(uid: 'u1')));
    await tester.pumpAndSettle();

    expect(repository.verificationSends, 1);
    expect(find.text('VERIFY'), findsOneWidget);
    expect(find.text('HOME'), findsNothing);
  });

  testWidgets('이름 칸은 공백·기호·이모지를 걸러내고 15자까지만 받는다', (tester) async {
    await _pump(tester);

    await tester.enterText(_field(0), '뮤직 러버!😎');
    expect(find.text('뮤직러버'), findsOneWidget);

    await tester.enterText(_field(0), 'a' * 20);
    expect(find.text('a' * 15), findsOneWidget);
  });

  testWidgets('휴대전화를 숫자만 입력해도 하이픈을 넣어 보여주고 그대로 가입한다', (tester) async {
    final repository = await _pump(tester);

    await _fill(tester, phone: '01098765432');
    expect(find.text('010-9876-5432'), findsOneWidget);

    await _tapJoin(tester);
    expect(repository.lastSignUp?.phoneNumber, '010-9876-5432');
  });

  testWidgets('실패하면 그대로 머물고 메시지를 보여준다', (tester) async {
    final repository = await _pump(tester);

    await _fill(tester);
    await _tapJoin(tester);
    repository.pending!.complete(const Failed(AuthFailure('이미 가입된 이메일이에요.')));
    await tester.pumpAndSettle();

    expect(find.text('이미 가입된 이메일이에요.'), findsOneWidget);
    expect(find.text('가입하기'), findsOneWidget);
  });

  testWidgets('비밀번호 보기 버튼은 두 칸을 함께 보이게 한다', (tester) async {
    await _pump(tester);
    bool obscured(int i) => tester
        .widget<EditableText>(
            find.descendant(of: _field(i), matching: find.byType(EditableText)))
        .obscureText;

    await tester.tap(find.byTooltip('비밀번호 보기'));
    await tester.pump();

    expect(obscured(2), isFalse);
    expect(obscured(3), isFalse);
  });

  testWidgets('로그인을 누르면 로그인 화면으로 간다', (tester) async {
    await _pump(tester);

    await tester.scrollUntilVisible(find.text('로그인'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('로그인'));
    await tester.pumpAndSettle();

    expect(find.text('LOGIN'), findsOneWidget);
  });

  group('이름 중복 확인', () {
    testWidgets('입력을 멈추면 확인해서 쓸 수 있는 이름이면 알려 준다', (tester) async {
      final names = FakeNameRepository();
      await _pump(tester, names: names);

      await tester.enterText(_field(0), '뮤직');
      await tester.enterText(_field(0), '뮤직러버');
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump();

      // 입력 중간의 이름은 확인하지 않고, 멈춘 뒤의 이름만 확인한다.
      expect(names.checked, ['뮤직러버']);
      expect(find.text('사용할 수 있는 이름이에요.'), findsOneWidget);
    });

    testWidgets('누가 쓰는 이름이면 바로 칸 아래에 알려 주고 가입하지 않는다', (tester) async {
      final names = FakeNameRepository(taken: {'뮤직러버'});
      final repository = await _pump(tester, names: names);

      await _fill(tester);
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump();
      expect(find.text('이미 사용 중인 이름이에요.'), findsOneWidget);

      await _tapJoin(tester);
      expect(repository.lastSignUp, isNull);
    });

    testWidgets('확인하지 못하면 아무것도 표시하지 않고 가입은 할 수 있다', (tester) async {
      final repository =
          await _pump(tester, names: FakeNameRepository(failCheck: true));

      await _fill(tester);
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump();
      expect(find.text('사용할 수 있는 이름이에요.'), findsNothing);
      expect(find.text('이미 사용 중인 이름이에요.'), findsNothing);

      await _tapJoin(tester);
      expect(repository.lastSignUp?.name, '뮤직러버');
    });

    testWidgets('가입하다 이미 쓰는 이름으로 밝혀지면 이름 칸에 알려 준다', (tester) async {
      final repository = await _pump(tester);

      await _fill(tester);
      await _tapJoin(tester);
      repository.pending!.complete(const Failed(
          AuthFailure('이미 사용 중인 이름입니다.', code: 'name-already-in-use')));
      await tester.pumpAndSettle();

      expect(find.text('이미 사용 중인 이름이에요.'), findsOneWidget);
    });
  });

  group('메일 중복', () {
    Future<_FakeAuthRepository> joinWithTakenEmail(WidgetTester tester) async {
      final repository = await _pump(tester);
      await _fill(tester);
      await _tapJoin(tester);
      repository.pending!.complete(const Failed(
          AuthFailure('이미 가입된 메일입니다.', code: 'email-already-in-use')));
      await tester.pumpAndSettle();
      return repository;
    }

    testWidgets('이미 가입된 메일이면 메일 칸 아래에 알려 주고 로그인·비밀번호 찾기를 보여 준다',
        (tester) async {
      await joinWithTakenEmail(tester);

      expect(find.text('이미 가입된 메일이에요.'), findsOneWidget);
      expect(find.text('로그인하기'), findsOneWidget);

      await tester.tap(find.text('비밀번호 찾기'));
      await tester.pumpAndSettle();
      expect(find.text('RESET lover@example.com'), findsOneWidget);
    });

    testWidgets('메일을 고치면 알림을 지운다', (tester) async {
      await joinWithTakenEmail(tester);

      await tester.enterText(_field(1), 'new@example.com');
      await tester.pump();
      expect(find.text('이미 가입된 메일이에요.'), findsNothing);
      expect(find.text('로그인하기'), findsNothing);
    });

    testWidgets('로그인하기를 누르면 로그인 화면으로 간다', (tester) async {
      await joinWithTakenEmail(tester);

      await tester.tap(find.text('로그인하기'));
      await tester.pumpAndSettle();
      expect(find.text('LOGIN'), findsOneWidget);
    });
  });
}
