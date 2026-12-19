import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/auth_user.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/auth_repository.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';
import 'package:music_is_life/presentation/core/controllers/session_controller.dart';
import 'package:music_is_life/presentation/settings/widgets/record_visibility_screen.dart';

class _FakeAuth implements AuthRepository {
  @override
  Stream<AuthUser?> authStateChanges() => const Stream.empty();

  @override
  AuthUser? get currentUser => const AuthUser(uid: 'me');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeProfiles implements ProfileRepository {
  final _me = StreamController<UserProfile?>.broadcast();
  var _current = const UserProfile(uid: 'me', userName: '하루한곡');
  final saved = <RecordVisibility>[];
  Result<void> result = const Success(null);

  @override
  Stream<UserProfile?> watchProfile(String uid) async* {
    yield _current;
    yield* _me.stream;
  }

  @override
  Future<Result<void>> updateRecordVisibility(
      String uid, RecordVisibility visibility) async {
    saved.add(visibility);
    if (result is Success) {
      _current = _current.copyWith(recordVisibility: visibility);
      _me.add(_current);
    }
    return result;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeProfiles profiles;

  setUp(() {
    profiles = _FakeProfiles();
    Get
      ..put(SessionController(_FakeAuth()))
      ..put<ProfileRepository>(profiles);
  });
  tearDown(Get.reset);

  Future<void> pump(WidgetTester tester) async {
    await tester
        .pumpWidget(const GetMaterialApp(home: RecordVisibilityScreen()));
    await tester.pump();
  }

  testWidgets('세 가지 범위와 가려지는 것·계속 보이는 것을 보여 준다', (tester) async {
    await pump(tester);

    for (final v in RecordVisibility.values) {
      expect(find.text(v.label), findsOneWidget);
      expect(find.text(v.description), findsOneWidget);
    }
    for (final line in [
      ...RecordVisibilityScreen.hidden,
      ...RecordVisibilityScreen.shown
    ]) {
      expect(find.text('·  $line'), findsOneWidget);
    }
  });

  testWidgets('고르면 바로 저장하고 선택이 바뀐다', (tester) async {
    await pump(tester);
    expect(find.byIcon(Icons.radio_button_checked_rounded), findsOneWidget);

    await tester.tap(find.text('팔로워만'));
    await tester.pump();
    await tester.pump();

    expect(profiles.saved, [RecordVisibility.followers]);
    final checked = find.byIcon(Icons.radio_button_checked_rounded);
    expect(
        find.descendant(
            of: find.ancestor(
                of: find.text('팔로워만'), matching: find.byType(InkWell)),
            matching: checked),
        findsOneWidget);
  });

  testWidgets('지금 범위를 다시 누르면 저장하지 않는다', (tester) async {
    await pump(tester);

    await tester.tap(find.text('전체 공개'));
    await tester.pump();

    expect(profiles.saved, isEmpty);
  });

  testWidgets('저장에 실패하면 알리고 선택을 되돌린다', (tester) async {
    profiles.result =
        const Failed(ServerFailure('공개 범위를 저장하지 못했어요\n잠시 뒤 다시 시도해 주세요'));
    await pump(tester);

    await tester.tap(find.text('나만 보기'));
    await tester.pump();
    await tester.pump();

    expect(find.text('공개 범위를 저장하지 못했어요\n잠시 뒤 다시 시도해 주세요'), findsOneWidget);
    expect(
        find.descendant(
            of: find.ancestor(
                of: find.text('전체 공개'), matching: find.byType(InkWell)),
            matching: find.byIcon(Icons.radio_button_checked_rounded)),
        findsOneWidget);
  });
}
