import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';
import 'package:music_is_life/presentation/my_page/controllers/profile_controller.dart';
import 'package:music_is_life/presentation/my_page/widgets/edit_introduction_dialog.dart';

class _FakeProfiles implements ProfileRepository {
  String? saved;

  @override
  Stream<UserProfile?> watchProfile(String uid) => Stream.value(UserProfile(
      uid: uid, userName: 'musicislife', introduction: '새벽엔 조용한 노래'));

  @override
  Future<Result<void>> updateIntroduction(
      String uid, String introduction) async {
    saved = introduction;
    return const Success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  tearDown(Get.reset);

  testWidgets('지금 소개를 채워서 열고, 저장하면 앞뒤 공백을 지워 저장한 뒤 닫는다', (tester) async {
    final profiles = _FakeProfiles();
    Get.put(ProfileController(profiles, uid: 'me'));
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => EditIntroductionDialog.show(context),
            child: const Text('OPEN'),
          ),
        ),
      ),
    ));
    await tester.pump();
    await tester.tap(find.text('OPEN'));
    await tester.pumpAndSettle();

    expect(find.text('소개 수정'), findsOneWidget);
    expect(find.text('새벽엔 조용한 노래'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '  낮에는 재즈  ');
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();

    expect(profiles.saved, '낮에는 재즈');
    expect(find.text('소개 수정'), findsNothing);
  });

  testWidgets('취소하면 저장하지 않고 닫는다', (tester) async {
    final profiles = _FakeProfiles();
    Get.put(ProfileController(profiles, uid: 'me'));
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => EditIntroductionDialog.show(context),
            child: const Text('OPEN'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('OPEN'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();

    expect(profiles.saved, isNull);
    expect(find.text('소개 수정'), findsNothing);
  });

  testWidgets('카드에서 3줄을 넘으면 입력은 그대로 두고 안내와 함께 저장을 막는다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final profiles = _FakeProfiles();
    Get.put(ProfileController(profiles, uid: 'me'));
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => EditIntroductionDialog.show(context),
            child: const Text('OPEN'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('OPEN'));
    await tester.pumpAndSettle();
    const warning = '내 소개 입력 가능 글자 수를 초과했어요';
    FilledButton save() => tester.widget<FilledButton>(find.ancestor(
        of: find.text('저장'), matching: find.byType(FilledButton)));

    await tester.enterText(find.byType(TextField), '1\n2\n3');
    await tester.pump();
    expect(find.text(warning), findsNothing);
    expect(save().onPressed, isNotNull);

    // 줄바꿈으로 4줄: 지우지 않고 그대로 두되 저장은 막는다
    await tester.enterText(find.byType(TextField), '1\n2\n3\n4');
    await tester.pump();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '1\n2\n3\n4');
    expect(find.text(warning), findsOneWidget);
    expect(save().onPressed, isNull);

    // 줄바꿈 없이 길게 써서 자동으로 4줄이 되는 글도 마찬가지
    await tester.enterText(find.byType(TextField), '가' * 100);
    await tester.pump();
    expect(find.text(warning), findsOneWidget);

    await tester.enterText(find.byType(TextField), '짧은 소개');
    await tester.pump();
    expect(find.text(warning), findsNothing);
    expect(save().onPressed, isNotNull);
  });
}
