import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/content.dart';
import 'package:music_is_life/domain/repositories/contents_repository.dart';
import 'package:music_is_life/presentation/core/controllers/contents_controller.dart';
import 'package:music_is_life/domain/models/friend_relations.dart';
import 'package:music_is_life/domain/repositories/friends_repository.dart';
import 'package:music_is_life/presentation/core/controllers/friends_controller.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';
import 'package:music_is_life/presentation/my_page/widgets/my_page_screen.dart';
import 'package:music_is_life/presentation/my_page/controllers/profile_controller.dart';

class _FakeContentsRepository implements ContentsRepository {
  _FakeContentsRepository(this.mine);

  final List<Content> mine;

  @override
  Stream<List<Content>> watchRecent(
          {int limit = 20, List<String>? authorUids}) =>
      Stream.value(mine);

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
      Stream.value(mine);

  @override
  Future<Result<void>> setLiked(
          {required String contentId,
          required String uid,
          required bool liked}) async =>
      const Success(null);

  @override
  Future<Result<Content>> create(
          {required String authorUid,
          required String authorName,
          required NewContent content}) =>
      throw UnimplementedError();
}

class _FakeProfileRepository implements ProfileRepository {
  _FakeProfileRepository(this.profile);

  final UserProfile profile;

  @override
  Stream<UserProfile?> watchProfile(String uid) => Stream.value(profile);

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
  _FakeFriendsRepository({this.followers = const ['a', 'b', 'c']});

  final List<String> followers;

  @override
  Stream<FriendRelations> watchRelations(String uid) => Stream.value(
        FriendRelations(followers: followers, following: ['d']),
      );

  @override
  Future<Result<void>> follow(
          {required String me, required String target}) async =>
      const Success(null);

  @override
  Future<Result<void>> unfollow(
          {required String me, required String target}) async =>
      const Success(null);
}

Content _story(int i, DateTime at) => Content(
      id: 's$i',
      authorUid: 'me',
      authorName: 'musicislife',
      title: '이야기 $i',
      body: '',
      imageUrl: '',
      createdAt: at,
      track: ContentTrack(
          name: '곡 $i',
          artistsName: '가수',
          imageUrl: 'https://example.com/$i.jpg'),
    );

Future<void> _pump(WidgetTester tester,
    {required List<Content> mine,
    ProfileTrack? track,
    ProfileTaste taste = const ProfileTaste(),
    String introduction = '새벽엔 조용한 노래',
    Size size = const Size(390, 844)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final profile = UserProfile(
    uid: 'me',
    userName: 'musicislife',
    introduction: introduction,
    track: track,
    taste: taste,
  );
  Get.put(ProfileController(_FakeProfileRepository(profile), uid: 'me'));
  Get.put(ContentsController(
      _FakeContentsRepository(mine), _FakeProfileRepository(profile),
      uid: 'me', userName: 'musicislife'));
  Get.put(FriendsController(
      _FakeFriendsRepository(), _FakeProfileRepository(profile),
      uid: 'me'));

  await tester.pumpWidget(const MaterialApp(home: MyScreen()));
  await tester.pump();
}

void main() {
  tearDown(Get.reset);

  group('다른 사람의 레코드: 공개 범위', () {
    Future<void> pumpOther(WidgetTester tester,
        {required RecordVisibility visibility,
        List<String> followers = const ['a']}) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final start = DateTime(DateTime.now().year - 1);
      final stories =
          List.generate(30, (i) => _story(i + 1, start.add(Duration(days: i))));
      final other = UserProfile(
          uid: 'other', userName: '새벽산책', recordVisibility: visibility);
      final profiles = _FakeProfileRepository(other);
      Get.put(ProfileController(profiles, uid: 'me'));
      Get.put(ContentsController(_FakeContentsRepository(stories), profiles,
          uid: 'me', userName: 'musicislife'));
      Get.put(FriendsController(
          _FakeFriendsRepository(followers: followers), profiles,
          uid: 'me'));

      await tester.pumpWidget(
          const MaterialApp(home: MyScreen(uid: 'other', userName: '새벽산책')));
      await tester.pump();
      await tester.pump();
    }

    testWidgets('전체 공개면 레코드를 그대로 보여 준다', (tester) async {
      await pumpOther(tester, visibility: RecordVisibility.everyone);

      expect(find.textContaining('LIFE SPECTRUM'), findsOneWidget);
      expect(find.text('팔로워에게만 보이는 레코드예요'), findsNothing);
    });

    testWidgets('나만 보기면 스펙트럼·디스코그래피·타임라인을 가리고 안내만 보여 준다', (tester) async {
      await pumpOther(tester, visibility: RecordVisibility.onlyMe);

      expect(find.text('비공개 레코드예요'), findsOneWidget);
      expect(find.textContaining('LIFE SPECTRUM'), findsNothing);
      expect(find.text('디스코그래피'), findsNothing);
      expect(find.text('타임라인'), findsNothing);
      // 프로필은 그대로 보인다.
      expect(find.text('새벽산책'), findsWidgets);
    });

    testWidgets('팔로워만: 팔로우하지 않았으면 팔로우 버튼과 함께 가린다', (tester) async {
      await pumpOther(tester, visibility: RecordVisibility.followers);

      expect(find.text('팔로워에게만 보이는 레코드예요'), findsOneWidget);
      expect(find.text('팔로우'), findsOneWidget);
      expect(find.textContaining('LIFE SPECTRUM'), findsNothing);
      expect(find.text('타임라인'), findsNothing);
    });

    testWidgets('팔로워만: 내가 팔로워면 보여 준다', (tester) async {
      await pumpOther(tester,
          visibility: RecordVisibility.followers, followers: ['me']);

      expect(find.textContaining('LIFE SPECTRUM'), findsOneWidget);
      expect(find.text('팔로워에게만 보이는 레코드예요'), findsNothing);
    });
  });

  testWidgets('가장 좁은 폰(320)에서도 칭호 진행 줄이 넘치지 않는다', (tester) async {
    final start = DateTime(DateTime.now().year - 1);
    final mine =
        List.generate(120, (i) => _story(i + 1, start.add(Duration(days: i))));
    await _pump(tester, mine: mine, size: const Size(320, 568));

    expect(tester.takeException(), isNull);
    expect(find.text('Gatherer'), findsWidgets);
  });

  testWidgets('기록이 쌓인 내 레코드: 한 장의 카드에 프로필·N집 스펙트럼·칭호 진행', (tester) async {
    // 작년 1월 1일부터 하루 한 곡씩 120곡. 올해는 2집이고 아직 기록이 0일 → 칭호 없음, Gatherer까지 10일
    final thisYear = DateTime.now().year;
    final start = DateTime(thisYear - 1);
    final mine =
        List.generate(120, (i) => _story(i + 1, start.add(Duration(days: i))));
    await _pump(
      tester,
      mine: mine,
      track: const ProfileTrack(
          id: 't', name: '빈 방', artistsName: '늦은 봄', imageUrl: ''),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('2집 LIFE SPECTRUM'), findsOneWidget);
    expect(find.text('2집이 시작됐어요'), findsOneWidget);
    expect(find.text('$thisYear년 · 2집'), findsOneWidget);
    expect(find.text('Gatherer'), findsWidgets); // 다음 칭호 + 진행 선
    expect(find.text('이야기 쓰기'), findsOneWidget);
    expect(find.textContaining('기록한 날 120일'), findsOneWidget);
    expect(find.textContaining('팔로워 3 · 팔로잉 1'), findsOneWidget);
    expect(find.text('10일'), findsWidgets);
    expect(find.text('나의 인생곡'), findsOneWidget);
    expect(find.text('빈 방'), findsOneWidget);
    expect(find.text('늦은 봄'), findsOneWidget);
    // 바로가기는 3개 (채팅은 하단 탭에 있어서 빼고, YouTube도 뺐다)
    await tester.scrollUntilVisible(find.text('친구 찾기'), 200,
        scrollable: _vertical);
    for (final label in ['친구 찾기', '음악 컬렉션', '친구 목록']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('메시지'), findsNothing);
    expect(find.text('YouTube'), findsNothing);
  });

  testWidgets('취향 카드를 옆으로 넘기면 스펙트럼·칭호 카드가 나온다', (tester) async {
    await _pump(tester,
        mine: const [], taste: const ProfileTaste(moods: ['새벽', '위로']));

    expect(find.text('나의 취향'), findsOneWidget);
    expect(find.text('#새벽'), findsOneWidget);
    // 다음 카드는 오른쪽 끝에 살짝만 보인다.
    expect(find.text('첫 이야기를 남기면 스펙트럼이 시작돼요').hitTestable(), findsNothing);

    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('나의 기록'), findsOneWidget);
    expect(find.text('첫 이야기를 남기면 스펙트럼이 시작돼요').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('폭 390에서도 프로필 수정 버튼 글자가 한 줄에 들어간다', (tester) async {
    await _pump(tester, mine: const []);

    final edit = tester.getSize(find.text('프로필 수정'));
    final write = tester.getSize(find.text('이야기 쓰기'));
    expect(edit.height, write.height); // 두 줄로 꺾이면 더 높아진다
    final paragraph = tester.renderObject<RenderParagraph>(find.text('프로필 수정'));
    expect(paragraph.didExceedMaxLines, isFalse);
  });

  testWidgets('올해 60일 기록하면 Keeper 배지와 다음 칭호까지 남은 날', (tester) async {
    // 첫 기록은 작년(1집), 올해 1월 1일부터 60일은 하루 한 곡(2집) → Keeper, Witness까지 40일
    final thisYear = DateTime.now().year;
    final mine = [
      _story(1, DateTime(thisYear - 1, 6, 1)),
      for (var i = 0; i < 60; i++) _story(i + 2, DateTime(thisYear, 1, 1 + i)),
    ];
    await _pump(tester, mine: mine);

    expect(tester.takeException(), isNull);
    expect(find.text('올해 60일을 기록했어요'), findsOneWidget);
    expect(find.text('40일'), findsOneWidget);
    // 스펙트럼은 올해 기록한 날 수만큼 (작년 1집 기록은 빠진다)
    // 이름 아래 얇은 줄과 '나의 기록' 카드, 두 곳에 같은 스펙트럼이 있다.
    final spectrums =
        tester.widgetList<LifeSpectrum>(find.byType(LifeSpectrum));
    expect(spectrums, hasLength(2));
    for (final s in spectrums) {
      expect(s.colors, hasLength(60));
    }
    expect(spectrums.first.height, lessThan(spectrums.last.height));
    // 이름 옆 칭호와 4단계 목록
    expect(find.bySemanticsLabel('Keeper 배지'), findsOneWidget);
    expect(find.text('Keeper'), findsOneWidget);
    expect(find.text('Chronicler'), findsOneWidget);
    expect(find.text('간직하는 이'), findsOneWidget); // 진행 줄의 한글 뜻

    // 칭호 진행을 누르면 내 진행 상황이 담긴 설명 시트
    await tester.tap(find.text('간직하는 이'));
    await tester.pumpAndSettle();
    expect(find.text('레코드 칭호'), findsOneWidget);
    expect(find.text('올해 60일 기록 · Witness까지 40일'), findsOneWidget);
    expect(find.textContaining('· 지금'), findsOneWidget);
  });

  testWidgets('레코드 캐러셀 끝에 디스코그래피, 아래에 타임라인 달력(년·월 고르기, 밀어서 넘기기)',
      (tester) async {
    final mine = [
      _story(1, DateTime(2025, 10, 8)),
      _story(2, DateTime(2026, 11, 20)),
      _story(3, DateTime(2026, 11, 24)),
    ];
    await _pump(tester, mine: mine);

    // 해마다: 2025년이 1집, 2026년이 2집 (다음 해 빈자리는 미리 보여 주지 않는다)
    await _openDiscography(tester);
    expect(find.text('1집'), findsOneWidget);
    expect(find.text('2집'), findsOneWidget);
    expect(find.text('2025'), findsOneWidget);
    expect(find.text('2026'), findsOneWidget);
    expect(find.text('1월 1일에 시작돼요'), findsNothing);

    expect(find.text('DAY 1 · 첫 트랙'), findsNothing);

    // 타임라인 달력은 이번 달부터. 년·월을 눌러 2026년 11월을 고른다.
    final now = DateTime.now();
    final header = find.textContaining('${now.year}년 ${now.month}월 · ');
    await tester.drag(_vertical, const Offset(0, -3000)); // 맨 아래까지
    await tester.pumpAndSettle();
    await tester.tap(header);
    await tester.pumpAndSettle();
    expect(find.text('달 고르기'), findsOneWidget);
    await tester.tap(find.text('2026년'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('11월'));
    await tester.pumpAndSettle();
    expect(find.text('2026년 11월 · 2곡'), findsOneWidget);
    // 기록한 날은 앨범 칸, 아래 목록에 그 달 이야기
    expect(find.bySemanticsLabel('24일 이야기 3'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('#3'), 200,
        scrollable: _vertical);
    expect(find.text('#2'), findsOneWidget);

    // 달력을 오른쪽으로 밀면 이전 달 (10월은 이야기가 없다)
    await tester.ensureVisible(find.text('2026년 11월 · 2곡'));
    await tester.fling(find.byType(PageView).last, const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('2026년 10월 · 0곡'), findsOneWidget);
    expect(find.text('이 달에는 남긴 이야기가 없어요'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('아래로 내려도 설정 버튼은 위에 남고, 제목은 두지 않는다', (tester) async {
    final start = DateTime(DateTime.now().year - 1);
    final mine =
        List.generate(30, (i) => _story(i + 1, start.add(Duration(days: i))));
    await _pump(tester, mine: mine);
    final settings = find.byTooltip('설정');
    final top = tester.getTopLeft(settings).dy;
    final write = tester.getTopLeft(find.text('이야기 쓰기')).dy;

    await tester.drag(_vertical, const Offset(0, -3000)); // 맨 아래까지
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('이야기 쓰기')).dy,
        lessThan(write - 300)); // 레코드는 올라갔고
    expect(tester.getTopLeft(settings).dy, top); // 설정 버튼은 그 자리
    expect(find.text('내 레코드'), findsNothing);
  });

  testWidgets('기록이 없으면 첫 트랙 안내와 인생곡 정하기를 보여준다', (tester) async {
    await _pump(tester, mine: const []);
    expect(find.text('첫 이야기를 남기면 스펙트럼이 시작돼요'), findsOneWidget);
    expect(find.text('나의 인생곡 정하기'), findsOneWidget);
    expect(find.text('디스코그래피'), findsNothing);

    await tester.scrollUntilVisible(find.text('아직 남긴 이야기가 없어요'), 300,
        scrollable: _vertical);
    expect(tester.takeException(), isNull);
  });

  testWidgets('소개는 더보기 없이 최대 3줄로 보인다 (예전에 길게 저장된 소개도 3줄까지만)', (tester) async {
    await _pump(tester,
        mine: const [], introduction: '첫째 줄\n둘째 줄\n셋째 줄\n넷째 줄\n다섯째 줄');
    expect(tester.widget<Text>(find.textContaining('첫째 줄')).maxLines, 3);
    expect(find.text('더보기'), findsNothing);
  });

  testWidgets('디스코그래피 커버를 누르면 앨범 상세: 수록곡 정렬을 바꾸고, 누르면 이야기 상세로 간다',
      (tester) async {
    final mine = [
      _story(1, DateTime(2025, 10, 8)),
      _story(2, DateTime(2026, 11, 20)),
      _story(3, DateTime(2026, 11, 24)),
    ];
    await _pump(tester, mine: mine);
    await _openDiscography(tester);
    await tester.tap(find.text('2집'));
    await tester.pumpAndSettle();

    expect(find.text('musicislife · 정규 2집'), findsOneWidget);
    expect(find.text('수록곡'), findsOneWidget);
    // 2026년 이야기만, 기본은 최신순
    expect(find.text('이야기 1'), findsNothing);
    double y(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(y('이야기 3'), lessThan(y('이야기 2')));

    await tester.tap(find.text('최신순'));
    await tester.pump();
    expect(find.text('오래된 순'), findsOneWidget);
    expect(y('이야기 2'), lessThan(y('이야기 3')));

    await tester.tap(find.text('이야기 3'));
    await tester.pumpAndSettle();
    expect(find.text('SIDE A · 이야기'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

/// 레코드 캐러셀을 디스코그래피 카드까지 넘기고, 카드가 화면 안에 다 들어오게 내린다.
Future<void> _openDiscography(WidgetTester tester) async {
  for (var i = 0; i < 3 && find.text('디스코그래피').evaluate().isEmpty; i++) {
    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
  }
  // 커버가 화면 가운데쯤 오게 (위쪽 앱바에 가리지 않게)
  Scrollable.ensureVisible(tester.element(find.text('디스코그래피')), alignment: 0.3);
  await tester.pumpAndSettle();
}

/// 마이페이지의 세로 스크롤 (디스코그래피의 가로 목록과 구분)
final _vertical = find.byWidgetPredicate(
  (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
);
