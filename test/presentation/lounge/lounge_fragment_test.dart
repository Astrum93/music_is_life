import '../helpers/fake_music.dart';
import '../helpers/fake_safety.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/content.dart';
import 'package:music_is_life/domain/repositories/contents_repository.dart';
import 'package:music_is_life/presentation/core/controllers/contents_controller.dart';
import 'package:music_is_life/presentation/core/widgets/components.dart';
import 'package:music_is_life/presentation/lounge/widgets/lounge_fragment.dart';
import 'package:music_is_life/presentation/music/widgets/track_player_sheet.dart';
import 'package:music_is_life/presentation/lounge/widgets/album_backdrop.dart';
import 'package:music_is_life/presentation/lounge/widgets/lounge_player.dart';
import 'package:music_is_life/presentation/lounge/widgets/lounge_story_page.dart';
import 'package:music_is_life/domain/models/friend_relations.dart';
import 'package:music_is_life/domain/repositories/friends_repository.dart';
import 'package:music_is_life/presentation/core/controllers/friends_controller.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';

class _FakeContentsRepository implements ContentsRepository {
  _FakeContentsRepository({required this.all, required this.mine});

  final List<Content> all;
  final List<Content> mine;

  @override
  Stream<List<Content>> watchRecent(
          {int limit = 20, List<String>? authorUids}) =>
      Stream.value(authorUids == null
          ? all
          : all.where((c) => authorUids.contains(c.authorUid)).toList());

  @override
  Future<Result<List<Content>>> fetchOlder(
          {required Content after,
          int limit = 20,
          List<String>? authorUids}) async =>
      const Success([]);

  @override
  Stream<List<Content>> watchHot({int limit = 10}) => Stream.value(all);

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
  @override
  Stream<UserProfile?> watchProfile(String uid) => Stream.value(
        UserProfile(
          uid: uid,
          userName: uid,
        ),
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
  _FakeFriendsRepository(this.relations);

  final FriendRelations relations;

  @override
  Stream<FriendRelations> watchRelations(String uid) => Stream.value(relations);

  @override
  Future<Result<void>> follow(
          {required String me, required String target}) async =>
      const Success(null);

  @override
  Future<Result<void>> unfollow(
          {required String me, required String target}) async =>
      const Success(null);
}

Content _story(String id, String author, {bool withTrack = true}) => Content(
      id: id,
      authorUid: author,
      authorName: author,
      title: '이야기 $id',
      body: '본문 $id',
      imageUrl: '',
      createdAt: DateTime(2026, 11, int.parse(id.substring(1))),
      track: withTrack
          ? ContentTrack(
              name: '곡 $id',
              artistsName: '가수 $id',
              imageUrl: 'https://example.com/$id.jpg')
          : null,
    );

Future<void> _pumpLounge(WidgetTester tester, Size size,
    {required List<Content> all,
    List<Content> mine = const [],
    FriendRelations relations = FriendRelations.empty,
    Map<String, DateTime> blocked = const {}}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  putFakeSafety(blocked: blocked);
  Get.put(ContentsController(
    _FakeContentsRepository(all: all, mine: mine),
    _FakeProfileRepository(),
    uid: 'me',
    userName: '나',
  ));
  Get.put(FriendsController(
      _FakeFriendsRepository(relations), _FakeProfileRepository(),
      uid: 'me'));

  await tester.pumpWidget(_app);
  await tester.pump();
}

const _statusBar = 37.0;
const _tabBar = 56.0;

/// 실제 홈 틀처럼 상태 표시줄과 탭 바가 화면 위아래를 덮는다.
final _app = MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
        padding: const EdgeInsets.only(top: _statusBar, bottom: _tabBar)),
    child: child!,
  ),
  home: const LoungeFragment(),
);

/// 앱바 아래 끝
const _headerBottom = _statusBar + 64;

/// 제목이 [title]인 곡의 플레이어
Finder _player(String title) =>
    find.byWidgetPredicate((w) => w is LoungePlayer && w.title == title);

/// 앱바에 합쳐지는 플레이어 (이야기 안의 것은 빼고)
Finder _merged() =>
    find.byWidgetPredicate((w) => w is LoungePlayer && w.record != null);

Future<void> _settle(WidgetTester tester) async {
  // 레코드판이 계속 돌아서 pumpAndSettle을 쓸 수 없다.
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
}

/// 위쪽 탭 버튼 (카드의 팔로잉 버튼과 구분한다)
Finder _segment(String label) => find.descendant(
    of: find.byType(PillSegmentedControl), matching: find.text(label));

/// 지금 보이는 탭에 있는 글자 (겹쳐 둔 숨은 탭은 누를 수 없으므로 빠진다)
Finder _shown(String text) => find.text(text).hitTestable();

void main() {
  tearDown(Get.reset);

  final all = [
    _story('d3', 'night_neon'),
    _story('d2', 'morae_al'),
    _story('d1', 'night_neon')
  ];

  testWidgets('전체: 곡이 있는 이야기를 한 장씩 보여주고, 위로 넘기면 다음 이야기로 간다', (tester) async {
    await _pumpLounge(tester, const Size(390, 760),
        all: [...all, _story('d4', 'x', withTrack: false)]);

    expect(tester.takeException(), isNull);
    expect(find.text('이야기 d3'), findsOneWidget);
    expect(find.text('곡 d3'), findsOneWidget);
    // 곡이 없는 이야기는 라운지에 나오지 않는다.
    expect(find.text('이야기 d4'), findsNothing);

    await tester.fling(find.text('이야기 d3'), const Offset(0, -500), 1500);
    await tester.pumpAndSettle();
    expect(find.text('곡 d2'), findsOneWidget);
  });

  testWidgets('이야기 하나가 여백 없이 화면 전체를 채운다', (tester) async {
    await _pumpLounge(tester, const Size(386, 779), all: all);
    expect(tester.getRect(find.byKey(const ValueKey('d3'))),
        const Rect.fromLTWH(0, 0, 386, 779));
  });

  final long = Content(
    id: 'd9',
    authorUid: 'night_neon',
    authorName: '아주아주긴닉네임을쓰는사람입니다정말로',
    title: '제목도 두 줄을 꽉 채울 만큼 길게 적은 이야기입니다 정말로 길어요 그렇죠',
    body: '본문이 아주 길어요. ' * 40,
    imageUrl: '',
    createdAt: DateTime(2026, 11, 9),
    track: const ContentTrack(
        name: '제목이 아주 길어서 한 줄에 다 들어가지 않는 노래 제목',
        artistsName: '이름이 긴 가수와 함께 부른 여러 사람들',
        imageUrl: 'https://example.com/a.jpg'),
  );

  for (final size in const [
    Size(320, 568), // 작은 폰
    Size(375, 667),
    Size(466, 678), // iPhone Duo 바깥 화면
    Size(386, 827),
    Size(669, 951), // iPhone Duo 펼친 화면
    Size(827, 386), // 가로
  ]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets(
          '${size.width.toInt()}x${size.height.toInt()} 글자 $scale배: 긴 글이어도 넘치지 않는다',
          (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        registerFakeMusic(previews: {long.track!.name: 'https://a/l.m4a'});
        await _pumpLounge(tester, size, all: [long, ...all]);
        expect(tester.takeException(), isNull);
        // 플레이어는 늘 탭 바 위에 온전히 보인다.
        expect(tester.getRect(_player(long.track!.name)).bottom,
            size.height - _tabBar - 12);
        await tester.tap(_player(long.track!.name));
        await _settle(tester);
        // 손가락을 대고 한 장을 끝까지 민다.
        final gesture =
            await tester.startGesture(Offset(8, size.height - _tabBar - 4));
        await gesture.moveBy(const Offset(0, -20));
        for (var i = 0; i < 10; i++) {
          await gesture.moveBy(Offset(0, -size.height / 10));
          await tester.pump(const Duration(milliseconds: 40));
          expect(tester.takeException(), isNull);
        }
        await gesture.up();
        await _settle(tester);
        expect(tester.takeException(), isNull);
        expect(tester.getSize(_merged()).height, LoungePlayer.mergedHeight);
      });
    }
  }

  testWidgets('보통 폰에서는 긴 글도 앱바에 합쳐진 플레이어에 가리지 않는다', (tester) async {
    await _pumpLounge(tester, const Size(386, 779), all: [long]);
    final top = tester.getRect(find.byType(AuthorHeader)).top;
    expect(top, greaterThan(_headerBottom + LoungePlayer.mergedHeight));
  });

  group('튼 채로 넘기기', () {
    const size = Size(386, 779);
    const previews = {
      '곡 d3': 'https://a/3.m4a',
      '곡 d2': 'https://a/2.m4a',
    };
    const inPage = 779 - _tabBar - 12 - LoungePlayer.height;

    Future<void> go(WidgetTester tester, double dy) async {
      await tester.fling(
          find.byType(PageView).hitTestable(), Offset(0, dy), 2500);
      await _settle(tester);
    }

    testWidgets('튼 이야기에서는 이야기 안에 있고 앱바에는 아무것도 없다', (tester) async {
      final (music, _) = registerFakeMusic(previews: previews);
      await _pumpLounge(tester, size, all: all);
      final before = tester.getRect(_player('곡 d3'));
      await tester.tap(_player('곡 d3'));
      await _settle(tester);
      expect(music.isPlayingTrack('곡 d3', '가수 d3'), isTrue);
      expect(tester.getRect(_player('곡 d3')), before);
      expect(before.top, inPage);
      expect(_merged(), findsNothing);
      expect(find.byType(LoungeTint), findsNothing);
    });

    testWidgets('다음 이야기로 넘기면 함께 올라가다가 앱바에 합쳐지고, 돌아오면 제자리로 간다', (tester) async {
      registerFakeMusic(previews: previews);
      await _pumpLounge(tester, size, all: all);
      await tester.tap(_player('곡 d3'));
      await _settle(tester);

      // 손으로 조금 올리는 중: 이야기와 같은 속도로 올라가고 모양은 그대로
      final gesture = await tester.startGesture(const Offset(150, 400));
      await gesture.moveBy(const Offset(0, -30));
      await gesture.moveBy(const Offset(0, -200));
      await tester.pump();
      final page = tester.getRect(find.byKey(const ValueKey('d3')));
      expect(page.top, lessThan(-100));
      expect(tester.getRect(_merged()).top, closeTo(inPage + page.top, 0.5));
      expect(tester.getSize(_merged()).height, LoungePlayer.height);
      await gesture.up();
      await _settle(tester);

      await go(tester, -500);
      expect(_shown('이야기 d2'), findsOneWidget);
      final merged = tester.getRect(_merged());
      expect(merged.height, LoungePlayer.mergedHeight);
      expect(merged.top, closeTo(_headerBottom, 5));
      expect(merged.width, size.width);
      expect(find.byType(LoungeTint), findsOneWidget);

      await go(tester, 500);
      expect(_shown('이야기 d3'), findsOneWidget);
      expect(_merged(), findsNothing);
    });

    testWidgets('앞 이야기로 넘겨도 아래가 아니라 앱바에 합쳐진다', (tester) async {
      registerFakeMusic(previews: previews);
      await _pumpLounge(tester, size, all: all);
      await go(tester, -500);
      await tester.tap(_player('곡 d2').hitTestable());
      await _settle(tester);
      await go(tester, 500);
      expect(_shown('이야기 d3'), findsOneWidget);
      expect(tester.getRect(_merged()).top, closeTo(_headerBottom, 5));
    });

    testWidgets('다른 이야기의 곡을 틀면 앱바의 것은 사라지고 그 이야기에서 나온다', (tester) async {
      final (music, _) = registerFakeMusic(previews: previews);
      await _pumpLounge(tester, size, all: all);
      await tester.tap(_player('곡 d3'));
      await _settle(tester);
      await go(tester, -500);
      await tester.tap(_player('곡 d2').hitTestable());
      await _settle(tester);
      expect(music.isPlayingTrack('곡 d2', '가수 d2'), isTrue);
      expect(_merged(), findsNothing);
    });

    testWidgets('합쳐진 줄을 옆으로 밀면 멈추고 앱바 색도 돌아온다', (tester) async {
      final (music, player) = registerFakeMusic(previews: previews);
      await _pumpLounge(tester, size, all: all);
      await tester.tap(_player('곡 d3'));
      await _settle(tester);
      await go(tester, -500);
      await tester.fling(_merged(), const Offset(300, 0), 2000);
      await _settle(tester);
      expect(music.nowPlaying.value, isNull);
      expect(player.calls.last, 'stop');
      expect(_merged(), findsNothing);
      expect(find.byType(LoungeTint), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('이 목록에 없는 곡을 듣고 있으면 처음부터 앱바에 합쳐져 있다', (tester) async {
      final (music, _) = registerFakeMusic();
      await music.playPreview((title: '밤양갱', artist: '비비', cover: null));
      await _pumpLounge(tester, size, all: all);
      await _settle(tester);
      expect(tester.getRect(_merged()).top, closeTo(_headerBottom, 5));
      expect(find.byType(LoungeTint), findsOneWidget);
    });

    testWidgets('이야기가 없는 탭에서도 듣던 곡은 앱바에 남는다', (tester) async {
      registerFakeMusic(previews: previews);
      await _pumpLounge(tester, size, all: all);
      await tester.tap(_player('곡 d3'));
      await _settle(tester);
      await tester.tap(_segment('팔로워'));
      await _settle(tester);
      expect(_shown('아직 나를 팔로우한 사람이 없어요.'), findsOneWidget);
      expect(tester.getRect(_merged().hitTestable()).top,
          closeTo(_headerBottom, 5));
    });

    testWidgets('미리 듣기가 없는 곡은 안내를 보여 준다', (tester) async {
      registerFakeMusic();
      await _pumpLounge(tester, size, all: all);
      await tester.tap(_player('곡 d3'));
      await _settle(tester);
      expect(find.text('미리 듣기가 없어요 · 눌러서 전곡 듣기'), findsOneWidget);
    });

    testWidgets('합쳐진 줄을 누르면 재생 시트가 열린다', (tester) async {
      registerFakeMusic(previews: previews);
      await _pumpLounge(tester, size, all: all);
      await tester.tap(_player('곡 d3'));
      await _settle(tester);
      await go(tester, -500);
      await tester
          .tapAt(tester.getRect(_merged()).centerLeft + const Offset(120, 0));
      await _settle(tester);
      expect(find.byType(NowPlayingSheet), findsOneWidget);
    });
  });

  test('큰 앨범 사진 주소: Apple Music 것만 크기를 바꾼다', () {
    expect(
        largeArtworkUrl('https://is1-ssl.mzstatic.com/image/a/600x600bb.jpg'),
        'https://is1-ssl.mzstatic.com/image/a/1200x1200bb.jpg');
    const deezer = 'https://cdn-images.dzcdn.net/images/cover/a/500x500.jpg';
    expect(largeArtworkUrl(deezer), deezer);
    expect(largeArtworkUrl(''), '');
  });

  testWidgets('이야기를 빠르게 넘겨도 오른쪽 눈금이 넘치지 않는다', (tester) async {
    // 눈금이 자리 전체를 채우는 개수(8개 이상)
    final many = [for (var i = 20; i > 0; i--) _story('s$i', 'night_neon')];
    await _pumpLounge(tester, const Size(390, 760), all: many);
    for (var i = 0; i < 4; i++) {
      await tester.fling(
          find.byType(PageView).hitTestable(), const Offset(0, -400), 3000);
      await tester.pump(const Duration(milliseconds: 120));
      expect(tester.takeException(), isNull);
    }
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('팔로잉·팔로워: 그 사람들이 쓴 이야기만 보여준다', (tester) async {
    await _pumpLounge(tester, const Size(390, 760),
        all: all,
        relations: const FriendRelations(
            following: ['morae_al'], followers: ['night_neon']));

    await tester.tap(_segment('팔로잉'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(_shown('이야기 d2'), findsOneWidget);
    expect(_shown('이야기 d3'), findsNothing);

    await tester.tap(_segment('팔로워'));
    await tester.pumpAndSettle();
    expect(_shown('이야기 d3'), findsOneWidget);
    expect(_shown('이야기 d2'), findsNothing);
  });

  testWidgets('이야기가 없으면 안내 문구를 보여준다', (tester) async {
    await _pumpLounge(tester, const Size(390, 760), all: const []);
    expect(_shown('아직 라운지에 이야기가 없어요.'), findsOneWidget);

    await tester.tap(_segment('팔로잉'));
    await tester.pump();
    expect(_shown('아직 팔로우한 사람이 없어요.'), findsOneWidget);

    await tester.tap(_segment('팔로워'));
    await tester.pump();
    expect(_shown('아직 나를 팔로우한 사람이 없어요.'), findsOneWidget);
  });

  testWidgets('앨범 옆 레코드판: 작성자 칭호가 있으면 그 칭호의 판, 없으면 기본 판', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Column(children: [
        AlbumWithRecord(cover: null, size: 120, title: RecordTitle.witness),
        AlbumWithRecord(cover: null, size: 120),
      ]),
    ));
    final badges = tester.widgetList<RecordBadge>(find.byType(RecordBadge));
    expect(badges.map((b) => b.title), [RecordTitle.witness]);
  });

  testWidgets('차단한 사람의 이야기는 라운지에 나오지 않는다', (tester) async {
    await _pumpLounge(tester, const Size(390, 760),
        all: all, blocked: {'night_neon': DateTime(2026, 12, 11)});

    expect(find.text('이야기 d2'), findsOneWidget);
    expect(find.text('이야기 d3'), findsNothing);
    expect(find.text('이야기 d1'), findsNothing);
  });
}
