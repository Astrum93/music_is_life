import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/friend_relations.dart';
import 'package:music_is_life/domain/models/report.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/friends_repository.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';
import 'package:music_is_life/presentation/core/controllers/friends_controller.dart';
import 'package:music_is_life/presentation/safety/widgets/safety_sheets.dart';
import 'package:music_is_life/presentation/settings/widgets/blocked_users_screen.dart';

import '../helpers/fake_safety.dart';

const _story = SafetyTarget(
    kind: ReportTarget.story, id: 'post1', ownerUid: 'bob', ownerName: '밤산책');

class _Profiles implements ProfileRepository {
  @override
  Future<Result<List<UserProfile>>> fetchProfiles(List<String> uids) async =>
      Success([
        for (final u in uids)
          if (u == 'bob') const UserProfile(uid: 'bob', userName: '밤산책')
      ]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Friends implements FriendsRepository {
  @override
  Stream<FriendRelations> watchRelations(String uid) =>
      Stream.value(FriendRelations.empty);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late FakeSafetyRepository repository;
  late UnfollowRecorder friends;

  setUp(() {
    repository = FakeSafetyRepository();
    friends = UnfollowRecorder();
    putFakeSafety(repository: repository, friends: friends);
  });
  tearDown(Get.reset);

  /// 버튼 하나만 있는 화면에서 ⋯ 메뉴를 연다. 결과는 [outcomes]에 담긴다.
  Future<List<SafetyOutcome?>> openMenu(
      WidgetTester tester, SafetyTarget target) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final outcomes = <SafetyOutcome?>[];
    await tester.pumpWidget(GetMaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async =>
                outcomes.add(await showSafetyMenu(context, target)),
            child: const Text('⋯'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('⋯'));
    await tester.pumpAndSettle();
    return outcomes;
  }

  Finder submit() => find.widgetWithText(FilledButton, '신고하기');

  testWidgets('사유를 골라야 신고되고, 함께 차단하기는 처음에 꺼져 있다', (tester) async {
    final outcomes = await openMenu(tester, _story);
    expect(find.text('이야기 신고하기'), findsOneWidget);
    expect(find.text('밤산책님 차단하기'), findsOneWidget);

    await tester.tap(find.text('이야기 신고하기'));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(submit()).onPressed, isNull);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);

    await tester.tap(find.text('스팸 · 광고'));
    await tester.pump();
    await tester.tap(submit());
    await tester.pumpAndSettle();

    expect(repository.reports.single.reason, ReportReason.spam);
    expect(repository.reports.single.targetId, 'post1');
    expect(repository.reports.single.targetUid, 'bob');
    expect(repository.blocked, isEmpty);
    expect(outcomes, [SafetyOutcome.reported]);
    expect(find.text('신고했어요. 운영자가 확인할게요.'), findsOneWidget);
  });

  testWidgets('기타는 내용을 적어야 신고되고, 함께 차단하기를 켜면 차단까지 한다', (tester) async {
    final outcomes = await openMenu(tester, _story);
    await tester.tap(find.text('이야기 신고하기'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('기타'));
    await tester.pump();
    expect(tester.widget<FilledButton>(submit()).onPressed, isNull);
    await tester.enterText(find.byType(TextField), '  계속 같은 글을 올려요 ');
    await tester.tap(find.text('밤산책님도 함께 차단하기'));
    await tester.pump();
    await tester.tap(submit());
    await tester.pumpAndSettle();

    expect(repository.reports.single.detail, '  계속 같은 글을 올려요 ');
    expect(repository.blocked.keys, ['bob']);
    expect(friends.unfollowed, ['bob']);
    expect(outcomes, [SafetyOutcome.blocked]);
  });

  testWidgets('차단은 확인을 받고 하며, 팔로우도 끊는다', (tester) async {
    final outcomes = await openMenu(tester, _story);
    await tester.tap(find.text('밤산책님 차단하기'));
    await tester.pumpAndSettle();

    expect(find.text('밤산책님을 차단할까요?'), findsOneWidget);
    for (final line in BlockDialog.lines) {
      expect(find.text(line), findsOneWidget);
    }
    await tester.tap(find.widgetWithText(FilledButton, '차단하기'));
    await tester.pumpAndSettle();

    expect(repository.blocked.keys, ['bob']);
    expect(friends.unfollowed, ['bob']);
    expect(outcomes, [SafetyOutcome.blocked]);
    expect(find.text('밤산책님을 차단했어요.'), findsOneWidget);
  });

  testWidgets('차단 확인에서 취소하면 아무것도 하지 않는다', (tester) async {
    final outcomes = await openMenu(tester, _story);
    await tester.tap(find.text('밤산책님 차단하기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();

    expect(repository.blocked, isEmpty);
    expect(outcomes, [null]);
  });

  testWidgets('단체 대화처럼 한 사람을 가리킬 수 없으면 신고만 보여 준다', (tester) async {
    await openMenu(
        tester, const SafetyTarget(kind: ReportTarget.chat, id: 'room1'));

    expect(find.text('대화 신고하기'), findsOneWidget);
    expect(find.textContaining('차단하기'), findsNothing);
  });

  testWidgets('차단한 사용자 목록에서 차단을 풀 수 있다', (tester) async {
    Get.reset();
    repository = FakeSafetyRepository(
        {'bob': DateTime(2026, 12, 11), 'gone': DateTime(2026, 12, 3)});
    putFakeSafety(repository: repository);
    Get.put(FriendsController(_Friends(), _Profiles(), uid: 'me'));
    await tester.pumpWidget(const GetMaterialApp(home: BlockedUsersScreen()));
    await tester.pumpAndSettle();

    expect(find.text('밤산책'), findsOneWidget);
    expect(find.text('12월 11일 차단'), findsOneWidget);
    // 탈퇴해 프로필이 없는 사람도 목록에 남아 풀 수 있다.
    expect(find.text('알 수 없는 사용자'), findsOneWidget);

    await tester.tap(find.text('차단 해제').first);
    await tester.pumpAndSettle();

    expect(repository.blocked.keys, ['gone']);
    expect(find.text('밤산책'), findsNothing);
    expect(find.text('밤산책님 차단을 풀었어요.'), findsOneWidget);
  });

  testWidgets('차단한 사용자가 없으면 안내를 보여 준다', (tester) async {
    Get.put(FriendsController(_Friends(), _Profiles(), uid: 'me'));
    await tester.pumpWidget(const GetMaterialApp(home: BlockedUsersScreen()));
    await tester.pumpAndSettle();

    expect(find.text('차단한 사용자가 없어요'), findsOneWidget);
  });
}
