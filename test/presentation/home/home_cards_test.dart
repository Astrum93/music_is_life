import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/presentation/core/themes/app_theme.dart';
import 'package:music_is_life/domain/models/content.dart';
import 'package:music_is_life/domain/repositories/contents_repository.dart';
import 'package:music_is_life/presentation/core/controllers/contents_controller.dart';
import 'package:music_is_life/domain/models/friend_relations.dart';
import 'package:music_is_life/domain/repositories/friends_repository.dart';
import 'package:music_is_life/presentation/core/controllers/friends_controller.dart';
import 'package:music_is_life/presentation/home/widgets/home_cards.dart';
import 'package:music_is_life/presentation/core/utils/story_stats.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';

class _FakeContentsRepository implements ContentsRepository {
  final likes = <({String id, bool liked})>[];

  @override
  Stream<List<Content>> watchRecent(
          {int limit = 20, List<String>? authorUids}) =>
      const Stream.empty();

  @override
  Future<Result<List<Content>>> fetchOlder(
          {required Content after,
          int limit = 20,
          List<String>? authorUids}) async =>
      const Success([]);

  @override
  Stream<List<Content>> watchHot({int limit = 10}) => watchRecent();

  @override
  Future<Result<List<Content>>> fetchAll() async =>
      Success(await watchRecent().first);

  @override
  Stream<List<Content>> watchByAuthor(String authorUid, {int? limit}) =>
      const Stream.empty();

  @override
  Future<Result<void>> setLiked(
      {required String contentId,
      required String uid,
      required bool liked}) async {
    likes.add((id: contentId, liked: liked));
    return const Success(null);
  }

  @override
  Future<Result<Content>> create(
          {required String authorUid,
          required String authorName,
          required NewContent content}) =>
      throw UnimplementedError();
}

class _FakeProfileRepository implements ProfileRepository {
  @override
  Stream<UserProfile?> watchProfile(String uid) => Stream.value(
        // 작성자 기록은 프로필에 저장된 값으로 보여 준다. (이야기 2개, 11월 1일이 DAY 1)
        UserProfile(
            uid: uid,
            userName: uid,
            storyCount: 2,
            firstStoryAt: DateTime(2026, 11, 1)),
      );

  @override
  Future<Result<List<UserProfile>>> fetchProfiles(List<String> uids) async =>
      const Success([]);

  @override
  Future<Result<List<UserProfile>>> fetchAllProfiles() async =>
      const Success([]);

  @override
  Future<Result<void>> updateIntroduction(String uid, String introduction) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> updateTrack(String uid, ProfileTrack track) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> updateAvatar(String uid, ProfileTrack? avatar) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> updateTaste(String uid, ProfileTaste taste) =>
      throw UnimplementedError();

  @override
  Future<Result<void>> updateRecordVisibility(
          String uid, RecordVisibility visibility) async =>
      const Success(null);
}

class _FakeFriendsRepository implements FriendsRepository {
  final followed = <String>[];

  @override
  Stream<FriendRelations> watchRelations(String uid) =>
      Stream.value(FriendRelations.empty);

  @override
  Future<Result<void>> follow(
      {required String me, required String target}) async {
    followed.add(target);
    return const Success(null);
  }

  @override
  Future<Result<void>> unfollow(
          {required String me, required String target}) async =>
      const Success(null);
}

Content _story(String id, String author, DateTime at,
        {int likes = 0, int storyNumber = 0}) =>
    Content(
      storyNumber: storyNumber,
      id: id,
      authorUid: author,
      authorName: author,
      title: '잠이 오지 않던 새벽, 무작정 강변을 달렸다',
      body: '창문을 조금 내리고 이 노래를 틀었을 때 그제야 숨이 쉬어졌어.',
      imageUrl: '',
      createdAt: at,
      likedBy: List.generate(likes, (i) => 'u$i'),
      track: const ContentTrack(
          name: '도시의 불빛',
          artistsName: '네온 라디오',
          imageUrl: 'https://example.com/a.jpg'),
    );

Widget _wrap(Widget child, {double width = 360}) => MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: SingleChildScrollView(
          child: Center(child: SizedBox(width: width, child: child)),
        ),
      ),
    );

void main() {
  late _FakeContentsRepository contents;
  late _FakeFriendsRepository friends;

  setUp(() {
    contents = _FakeContentsRepository();
    friends = _FakeFriendsRepository();
    Get.put(ContentsController(contents, _FakeProfileRepository(),
        uid: 'me', userName: '나'));
    Get.put(FriendsController(friends, _FakeProfileRepository(), uid: 'me'));
  });

  tearDown(Get.reset);

  testWidgets('HomeStoryCard: 넘치지 않고 순번·공감을 보여주며 팔로우·공감이 동작한다', (tester) async {
    final now = DateTime(2026, 11, 24);
    final stories = [
      _story('first', 'night_neon', DateTime(2026, 11, 1)),
      _story('second', 'night_neon', DateTime(2026, 11, 20),
          likes: 1284, storyNumber: 2),
    ];

    await tester.pumpWidget(_wrap(SizedBox(
      height: 470,
      child: HomeStoryCard(content: stories[1], now: now),
    )));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('night_neon'), findsOneWidget);
    expect(find.textContaining('2번째 이야기'), findsOneWidget);
    expect(find.textContaining('D+24'), findsOneWidget);
    expect(find.text('SIDE A · 이야기'), findsOneWidget);
    expect(find.byTooltip('울림'), findsOneWidget);
    expect(find.text('1.2k'), findsOneWidget);

    await tester.tap(find.text('팔로우'));
    await tester.pump();
    expect(friends.followed, ['night_neon']);

    await tester.tap(find.byTooltip('울림'));
    await tester.pump();
    expect(contents.likes, [(id: 'second', liked: true)]);
  });

  testWidgets('내 이야기에는 팔로우 버튼이 없다', (tester) async {
    final mine = _story('m', 'me', DateTime(2026, 11, 20));
    await tester.pumpWidget(_wrap(SizedBox(
      height: 470,
      child: HomeStoryCard(content: mine, now: DateTime(2026, 11, 24)),
    )));
    await tester.pump();
    expect(find.text('팔로우'), findsNothing);
  });

  testWidgets('MyDiaryCard: 첫 기록 전과 후의 문구', (tester) async {
    await tester.pumpWidget(
        _wrap(MyDiaryCard(storyCount: 0, dayCount: 0, onWrite: () {})));
    expect(find.text('DAY 1'), findsOneWidget);
    expect(find.text('첫 번째 이야기를 남겨 볼까요?'), findsOneWidget);

    await tester.pumpWidget(
        _wrap(MyDiaryCard(storyCount: 287, dayCount: 412, onWrite: () {})));
    expect(find.text('D+412'), findsOneWidget);
    expect(find.text('오늘은 288번째 이야기를 남겨 볼까요?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('MilestoneCard: 칭호 달성 표시가 넘치지 않는다', (tester) async {
    final now = DateTime(2026, 11, 24);
    final stories = List.generate(
        365,
        (i) => _story(
            's$i', 'haneul.forest', now.subtract(Duration(days: 364 - i))));
    final stats = StoryStats(stories);
    final milestone = pickRecentMilestone(stories, stats, now)!;

    await tester.pumpWidget(_wrap(
        MilestoneCard(milestone: milestone, stories: stories, author: null),
        width: 358));
    expect(tester.takeException(), isNull);
    expect(find.text('아카이비스트 달성'), findsOneWidget);
    expect(find.textContaining('365번째 이야기를 남겼어요'), findsOneWidget);
  });
  testWidgets('MilestoneCard: 좁은 폰에서 긴 닉네임은 줄이고 "님이"를 떼지 않는다', (tester) async {
    final now = DateTime(2026, 11, 24);
    final stories = List.generate(
        365,
        (i) => _story('s$i', 'haneul.forest.longname',
            now.subtract(Duration(days: 364 - i))));
    final stats = StoryStats(stories);
    final milestone = pickRecentMilestone(stories, stats, now)!;

    await tester.pumpWidget(_wrap(
        MilestoneCard(milestone: milestone, stories: stories, author: null),
        width: 288));
    expect(tester.takeException(), isNull);
    final first = tester.widget<Text>(find.byWidgetPredicate((w) =>
        w is Text && (w.textSpan?.toPlainText().endsWith('님이') ?? false)));
    expect(first.maxLines, 1);
    expect(first.overflow, TextOverflow.ellipsis);
  });
}
