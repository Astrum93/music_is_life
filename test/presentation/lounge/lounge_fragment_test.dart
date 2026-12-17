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

  await tester.pumpWidget(const MaterialApp(home: LoungeFragment()));
  await tester.pump();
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
    expect(find.text('곡 d3 — 가수 d3'), findsOneWidget);
    // 곡이 없는 이야기는 라운지에 나오지 않는다.
    expect(find.text('이야기 d4'), findsNothing);

    await tester.fling(find.text('이야기 d3'), const Offset(0, -500), 1500);
    await tester.pumpAndSettle();
    expect(find.text('곡 d2 — 가수 d2'), findsOneWidget);
  });

  testWidgets('세로가 짧은 화면에서도 카드가 넘치지 않는다', (tester) async {
    await _pumpLounge(tester, const Size(375, 560), all: all);
    expect(tester.takeException(), isNull);
  });

  /// 들어보기 줄의 아래 끝
  double listenBottom(WidgetTester tester, String id) =>
      tester.getRect(find.text('곡 $id — 가수 $id')).bottom;

  testWidgets('미니 플레이어가 떠도 카드·앨범은 그대로이고, 버튼 줄만 그 위로 올라간다', (tester) async {
    await _pumpLounge(tester, const Size(386, 700), all: all);
    await tester.pumpAndSettle();
    final card = tester.getRect(find.byKey(const ValueKey('d3')));
    final album = tester.getRect(find.byType(AlbumWithRecord).first);
    final before = listenBottom(tester, 'd3');

    await tester.pumpWidget(const MaterialApp(
        home: MiniPlayerInset(height: 74, child: LoungeFragment())));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byKey(const ValueKey('d3'))), card);
    expect(tester.getRect(find.byType(AlbumWithRecord).first), album);
    expect(listenBottom(tester, 'd3'), lessThan(before));
    expect(listenBottom(tester, 'd3'), lessThan(700 - 74));

    await tester.pumpWidget(const MaterialApp(
        home: MiniPlayerInset(height: 0, child: LoungeFragment())));
    await tester.pumpAndSettle();
    expect(listenBottom(tester, 'd3'), before);
  });

  for (final size in const [
    Size(320, 500), // 작은 폰
    Size(375, 560),
    Size(466, 590), // iPhone Duo 바깥 화면에서 탭 바를 뺀 크기
    Size(386, 740),
    Size(669, 860), // iPhone Duo 펼친 화면
  ]) {
    testWidgets(
        '미니 플레이어가 떠도 ${size.width.toInt()}x${size.height.toInt()}에서 카드가 넘치지 않는다',
        (tester) async {
      await _pumpLounge(tester, size, all: all);
      for (final height in [74.0, 0.0]) {
        await tester.pumpWidget(MaterialApp(
            home: MiniPlayerInset(
                height: height, child: const LoungeFragment())));
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 60));
          expect(tester.takeException(), isNull);
        }
        if (height > 0) {
          expect(listenBottom(tester, 'd3'), lessThan(size.height - height));
        }
      }
    });
  }

  testWidgets('미니 플레이어가 떴다 사라지거나 이야기를 빠르게 넘겨도 오른쪽 눈금이 넘치지 않는다', (tester) async {
    // 눈금이 자리 전체를 채우는 개수(8개 이상)
    final many = [for (var i = 20; i > 0; i--) _story('s$i', 'night_neon')];
    await _pumpLounge(tester, const Size(390, 760), all: many);
    for (final height in [74.0, 0.0, 74.0]) {
      await tester.pumpWidget(MaterialApp(
          home:
              MiniPlayerInset(height: height, child: const LoungeFragment())));
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
    }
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
