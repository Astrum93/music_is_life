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
}

class _FakeFriendsRepository implements FriendsRepository {
  @override
  Stream<FriendRelations> watchRelations(String uid) => Stream.value(
        const FriendRelations(
            friends: [], followers: ['a', 'b', 'c'], following: ['d']),
      );

  @override
  Future<Result<void>> follow(
          {required String me, required String target}) async =>
      const Success(null);

  @override
  Future<Result<void>> unfollow(
          {required String me, required String target}) async =>
      const Success(null);

  @override
  Future<Result<void>> addFriend(
          {required String me, required String friend}) async =>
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
    String introduction = '새벽엔 조용한 노래'}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final profile = UserProfile(
    uid: 'me',
    userName: 'musicislife',
    introduction: introduction,
    track: track,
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
    expect(find.text('팔로워 3 · 팔로잉 1'), findsOneWidget);
    expect(find.text('10일'), findsWidgets);
    expect(find.text('나의 인생곡 · 빈 방 — 늦은 봄'), findsOneWidget);
    // 바로가기는 3개 (채팅은 하단 탭에 있어서 빼고, YouTube도 뺐다)
    for (final label in ['친구 찾기', '음악 컬렉션', '친구 목록']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('메시지'), findsNothing);
    expect(find.text('YouTube'), findsNothing);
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
    expect(tester.widget<LifeSpectrum>(find.byType(LifeSpectrum)).colors,
        hasLength(60));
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

  testWidgets('아래로 내리면 디스코그래피와 타임라인, 맨 끝에 DAY 1 카드가 있다', (tester) async {
    final mine = [
      _story(1, DateTime(2025, 10, 8)),
      _story(2, DateTime(2026, 11, 20)),
      _story(3, DateTime(2026, 11, 24)),
    ];
    await _pump(tester, mine: mine);

    // 해마다: 2025년이 1집, 2026년이 2집
    await tester.scrollUntilVisible(find.text('1집'), 300,
        scrollable: _vertical);
    expect(find.text('1집'), findsOneWidget);
    expect(find.text('2집'), findsOneWidget);
    expect(find.text('2025'), findsOneWidget);
    expect(find.text('2026'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('DAY 1 · 첫 트랙'), 300,
        scrollable: _vertical);
    expect(find.text('2026년 11월 · 2곡'), findsOneWidget);
    expect(find.text('#3'), findsOneWidget);
    expect(find.text('2025년 10월 8일'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('아래로 내려도 제목과 설정 버튼은 위에 남는다', (tester) async {
    final start = DateTime(DateTime.now().year - 1);
    final mine =
        List.generate(30, (i) => _story(i + 1, start.add(Duration(days: i))));
    await _pump(tester, mine: mine);
    final settings = find.byTooltip('설정');
    final top = tester.getTopLeft(settings).dy;

    await tester.scrollUntilVisible(find.text('타임라인'), 300,
        scrollable: _vertical);
    await tester.pumpAndSettle();
    expect(find.text('이야기 쓰기').hitTestable(), findsNothing); // 카드는 올라갔고
    expect(tester.getTopLeft(settings).dy, top); // 설정 버튼은 그 자리
    expect(find.text('내 레코드').hitTestable(), findsOneWidget);
  });

  testWidgets('기록이 없으면 첫 트랙 안내와 인생곡 정하기를 보여준다', (tester) async {
    await _pump(tester, mine: const []);
    expect(find.text('첫 이야기를 남기면 스펙트럼이 시작돼요'), findsOneWidget);
    expect(find.text('나의 인생곡 정하기'), findsOneWidget);
    expect(find.text('디스코그래피'), findsNothing);

    await tester.scrollUntilVisible(find.text('아직 남긴 이야기가 없어요.'), 300,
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
    // 디스코그래피 아래 '타임라인' 제목이 보일 때까지 내려 커버가 화면 안에 다 들어오게 한다.
    await tester.scrollUntilVisible(find.text('타임라인'), 300,
        scrollable: _vertical);
    await tester.pumpAndSettle();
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

/// 마이페이지의 세로 스크롤 (디스코그래피의 가로 목록과 구분)
final _vertical = find.byWidgetPredicate(
  (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
);
