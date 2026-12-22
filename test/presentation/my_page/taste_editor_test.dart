import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/content.dart';
import 'package:music_is_life/domain/models/taste.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/contents_repository.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';
import 'package:music_is_life/presentation/core/controllers/contents_controller.dart';
import 'package:music_is_life/presentation/my_page/controllers/profile_controller.dart';
import 'package:music_is_life/presentation/my_page/widgets/edit_profile_screen.dart';
import 'package:music_is_life/presentation/my_page/widgets/taste_widgets.dart';

class _FakeProfiles implements ProfileRepository {
  _FakeProfiles(this.taste);

  final ProfileTaste taste;
  ProfileTaste? savedTaste;

  @override
  Stream<UserProfile?> watchProfile(String uid) => Stream.value(
      UserProfile(uid: uid, userName: 'musicislife', taste: taste));

  @override
  Future<Result<void>> updateTaste(String uid, ProfileTaste taste) async {
    savedTaste = taste;
    return const Success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeContents implements ContentsRepository {
  _FakeContents(this.mine);

  final List<Content> mine;

  @override
  Stream<List<Content>> watchRecent(
          {int limit = 20, List<String>? authorUids}) =>
      const Stream.empty();

  @override
  Stream<List<Content>> watchHot({int limit = 10}) => const Stream.empty();

  @override
  Stream<List<Content>> watchByAuthor(String authorUid, {int? limit}) =>
      Stream.value(mine);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Content _storyAt(String id, int hour) => Content(
      id: id,
      authorUid: 'me',
      authorName: 'musicislife',
      title: '',
      body: '이야기 $id',
      imageUrl: '',
      createdAt: DateTime(2026, 12, 1, hour),
    );

Future<_FakeProfiles> _open(WidgetTester tester,
    {ProfileTaste taste = const ProfileTaste(),
    List<Content> stories = const []}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final profiles = _FakeProfiles(taste);
  Get.put(ProfileController(profiles, uid: 'me'));
  Get.put(ContentsController(_FakeContents(stories), profiles,
      uid: 'me', userName: 'musicislife'));
  await tester.pumpWidget(const MaterialApp(home: SizedBox()));
  await tester.pump();
  await tester.pumpWidget(const MaterialApp(home: EditProfileScreen()));
  await tester.pumpAndSettle();
  return profiles;
}

/// 섹션의 [고르기]/[바꾸기]를 찾아 눌러 시트를 연다.
Future<void> _openSection(WidgetTester tester, String semanticLabel) async {
  final button = find.ancestor(
      of: find.bySemanticsLabel(semanticLabel),
      matching: find.byType(TextButton));
  // 가운데로 끌어와서 누른다. (위쪽 제목줄에 가리지 않게)
  Scrollable.ensureVisible(tester.element(button), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> _confirm(WidgetTester tester) async {
  await tester.tap(find.byTooltip('이대로 하기'));
  await tester.pumpAndSettle();
}

TextButton _doneButton(WidgetTester tester) =>
    tester.widget<TextButton>(find.widgetWithText(TextButton, '완료'));

void main() {
  tearDown(Get.reset);

  testWidgets('비어 있으면 섹션마다 안내와 [고르기]를 보여 준다', (tester) async {
    await _open(tester);

    expect(find.text('좋아하는 아티스트'), findsOneWidget);
    expect(find.bySemanticsLabel('좋아하는 장르 고르기'), findsOneWidget);
    expect(find.bySemanticsLabel('나의 분위기 고르기'), findsOneWidget);
    expect(find.bySemanticsLabel('음악 듣는 시간 고르기'), findsOneWidget);
  });

  testWidgets('장르를 고르면 고른 순서대로 섹션에 보이고, 완료하면 코드로 저장한다', (tester) async {
    final profiles = await _open(tester);

    await _openSection(tester, '좋아하는 장르 고르기');
    await tester.tap(find.text('인디'));
    await tester.tap(find.text('발라드'));
    await tester.pump();
    expect(find.text('10개까지 고를 수 있어요 · 2 / 10'), findsOneWidget);
    await _confirm(tester);

    expect(find.text('2 / 10'), findsOneWidget);
    expect(_doneButton(tester).onPressed, isNotNull);
    await tester.tap(find.text('완료'));
    await tester.pumpAndSettle();
    expect(profiles.savedTaste?.genres, ['indie', 'ballad']);
  });

  testWidgets('장르는 10개까지만 고를 수 있다', (tester) async {
    await _open(tester);

    await _openSection(tester, '좋아하는 장르 고르기');
    for (final genre in Genre.values.take(11)) {
      final chip = find.text(genre.label);
      await tester.ensureVisible(chip);
      await tester.tap(chip);
      await tester.pump();
    }
    expect(find.textContaining('10 / 10'), findsOneWidget);
    await _confirm(tester);

    expect(find.text('10 / 10'), findsOneWidget);
    expect(
        find.widgetWithText(TasteChip, Genre.values[9].label), findsOneWidget);
    expect(find.text(Genre.values[10].label), findsNothing);
  });

  testWidgets('분위기는 직접 쓴 것도 고를 수 있다', (tester) async {
    final profiles = await _open(tester);

    await _openSection(tester, '나의 분위기 고르기');
    await tester.tap(find.text('#새벽'));
    await tester.tap(find.text('직접 쓰기'));
    await tester.pump();
    await tester.enterText(find.byType(TextField).last, '퇴근길 노을');
    await tester.tap(find.text('추가'));
    await tester.pump();
    await _confirm(tester);

    expect(find.text('#퇴근길 노을'), findsOneWidget);
    await tester.tap(find.text('완료'));
    await tester.pumpAndSettle();
    expect(profiles.savedTaste?.moods, ['새벽', '퇴근길 노을']);
  });

  testWidgets('듣는 시간을 고른 적이 없으면 이야기를 주로 남긴 시각으로 먼저 골라 둔다', (tester) async {
    final profiles = await _open(tester, stories: [
      _storyAt('a', 23),
      _storyAt('b', 23),
      _storyAt('c', 8),
    ]);

    await _openSection(tester, '음악 듣는 시간 고르기');
    expect(find.textContaining('밤 11시쯤'), findsOneWidget);
    await _confirm(tester);

    await tester.tap(find.text('완료'));
    await tester.pumpAndSettle();
    expect(profiles.savedTaste?.listenTimes, ['night']);
  });

  testWidgets('저장된 취향은 섹션에 그대로 보이고, 바꾸지 않으면 완료가 꺼져 있다', (tester) async {
    await _open(tester,
        taste: const ProfileTaste(
          genres: ['rnb'],
          moods: ['위로'],
          listenTimes: ['dawn'],
          artists: [ProfileArtist(id: 'a', name: '바다의 오후')],
        ));

    expect(find.text('1명'), findsOneWidget);
    expect(find.text('바다의 오후'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('새벽'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('R&B'), findsOneWidget);
    expect(find.text('#위로'), findsOneWidget);
    expect(_doneButton(tester).onPressed, isNull);
  });

  testWidgets('직접 쓴 분위기에 금칙어가 있으면 추가하지 않는다', (tester) async {
    await _open(tester);

    await _openSection(tester, '나의 분위기 고르기');
    await tester.tap(find.text('직접 쓰기'));
    await tester.pump();
    await tester.enterText(find.byType(TextField).last, '병신');
    await tester.tap(find.text('추가'));
    await tester.pump();

    expect(find.text('분위기에 쓸 수 없는 표현이 있어요\n고칠 표현: 병신'), findsOneWidget);
    expect(find.text('#병신'), findsNothing);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });
}
