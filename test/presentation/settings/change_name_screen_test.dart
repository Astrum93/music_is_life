import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/auth_user.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/auth_repository.dart';
import 'package:music_is_life/domain/repositories/name_repository.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';
import 'package:music_is_life/presentation/core/controllers/session_controller.dart';
import 'package:music_is_life/presentation/settings/widgets/change_name_screen.dart';

import '../helpers/fake_name.dart';

class _FakeAuth implements AuthRepository {
  @override
  Stream<AuthUser?> authStateChanges() => const Stream.empty();

  @override
  AuthUser? get currentUser => const AuthUser(uid: 'me');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeProfiles implements ProfileRepository {
  _FakeProfiles(this.me);

  final UserProfile me;

  @override
  Stream<UserProfile?> watchProfile(String uid) => Stream.value(me);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late FakeNameRepository names;
  final today = DateTime(2026, 12, 11);

  Future<void> pump(WidgetTester tester, {DateTime? changedAt}) async {
    names = FakeNameRepository(taken: {'남의이름'});
    Get
      ..put(SessionController(_FakeAuth()))
      ..put<NameRepository>(names)
      ..put<ProfileRepository>(_FakeProfiles(
          UserProfile(uid: 'me', userName: '하루한곡', nameChangedAt: changedAt)));
    await tester.pumpWidget(GetMaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => ChangeNameScreen(now: () => today))),
            child: const Text('설정'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('설정'));
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String name) async {
    await tester.enterText(find.byType(TextFormField), name);
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump();
  }

  tearDown(Get.reset);

  testWidgets('지금 이름과 안내를 보여 준다', (tester) async {
    await pump(tester);

    expect(find.text('지금 닉네임: 하루한곡'), findsOneWidget);
    for (final line in ChangeNameScreen.guide) {
      expect(find.text(line), findsOneWidget);
    }
  });

  testWidgets('쓸 수 있는 이름이면 알려 주고, 바꾸면 알림을 띄우고 닫는다', (tester) async {
    await pump(tester);

    await type(tester, '밤산책');
    expect(find.text('사용할 수 있는 닉네임이에요'), findsOneWidget);

    await tester.tap(find.text('닉네임 바꾸기'));
    await tester.pumpAndSettle();

    expect(names.lastChange, (uid: 'me', newName: '밤산책'));
    expect(find.text('닉네임을 바꿨어요'), findsOneWidget);
    expect(find.byType(ChangeNameScreen), findsNothing);
  });

  testWidgets('누가 쓰는 이름이면 바로 알려 주고 바꾸지 않는다', (tester) async {
    await pump(tester);

    await type(tester, '남의이름');
    expect(find.text('이미 사용 중인 닉네임이에요'), findsOneWidget);

    await tester.tap(find.text('닉네임 바꾸기'));
    await tester.pump();
    expect(names.lastChange, isNull);
  });

  testWidgets('지금 이름과 같으면 바꾸지 않는다', (tester) async {
    await pump(tester);

    await type(tester, '하루한곡');
    await tester.tap(find.text('닉네임 바꾸기'));
    await tester.pump();

    expect(find.text('지금 쓰는 닉네임이에요'), findsOneWidget);
    expect(names.lastChange, isNull);
  });

  testWidgets('바꾸다 누가 먼저 가져갔으면 이름 칸에 알려 준다', (tester) async {
    await pump(tester);
    names.changeResult = const Failed(
        AuthFailure('이미 사용 중인 닉네임이에요', code: 'name-already-in-use'));

    await type(tester, '밤산책');
    await tester.tap(find.text('닉네임 바꾸기'));
    await tester.pumpAndSettle();

    expect(find.text('이미 사용 중인 닉네임이에요'), findsOneWidget);
    expect(find.byType(ChangeNameScreen), findsOneWidget);
  });

  testWidgets('바꾼 지 30일이 안 됐으면 입력을 막고 다시 바꿀 수 있는 날을 알려 준다', (tester) async {
    await pump(tester, changedAt: DateTime(2026, 11, 20));

    expect(find.text('12월 20일부터 다시 바꿀 수 있어요'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);

    await tester.tap(find.text('닉네임 바꾸기'));
    await tester.pump();
    expect(names.lastChange, isNull);
  });

  testWidgets('욕설이나 운영자 사칭 이름은 바로 알려 주고 바꾸지 않는다', (tester) async {
    await pump(tester);

    for (final name in ['시1발', '운영자']) {
      await type(tester, name);
      expect(find.text('쓸 수 없는 닉네임이에요'), findsOneWidget, reason: name);
      await tester.tap(find.text('닉네임 바꾸기'));
      await tester.pump();
      expect(names.lastChange, isNull, reason: name);
    }

    await type(tester, '밤산책');
    await tester.pumpAndSettle(); // 오류 문구가 서서히 사라진다
    expect(find.text('쓸 수 없는 닉네임이에요'), findsNothing);
    expect(find.text('사용할 수 있는 닉네임이에요'), findsOneWidget);
  });
}
