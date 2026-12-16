import '../helpers/fake_safety.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/content.dart';
import 'package:music_is_life/domain/repositories/contents_repository.dart';
import 'package:music_is_life/presentation/core/controllers/contents_controller.dart';
import 'package:music_is_life/domain/models/friend_relations.dart';
import 'package:music_is_life/domain/repositories/friends_repository.dart';
import 'package:music_is_life/presentation/friends/widgets/add_friends_fragment.dart';
import 'package:music_is_life/presentation/friends/widgets/favorites_fragment.dart';
import 'package:music_is_life/presentation/core/controllers/friends_controller.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';

UserProfile _person(String uid, String name,
        {String? song, int storyCount = 0, DateTime? firstStoryAt}) =>
    UserProfile(
      uid: uid,
      userName: name,
      storyCount: storyCount,
      firstStoryAt: firstStoryAt,
      track: song == null
          ? null
          : ProfileTrack(id: uid, name: song, artistsName: '가수', imageUrl: ''),
    );

final _people = [
  _person('me', 'musicislife'),
  _person('a', '노을빛', song: '해 질 녘'),
  // 기록 수·D+는 프로필에 저장된 값으로 보여 준다. (이야기 3개, 열흘 전이 DAY 1)
  _person('b', '여름바다',
      song: '파도 소리',
      storyCount: 3,
      firstStoryAt: DateTime.now().subtract(const Duration(days: 10))),
  _person('c', '반짝'),
];

class _FakeProfiles implements ProfileRepository {
  @override
  Future<Result<List<UserProfile>>> fetchAllProfiles() async =>
      Success(_people);

  @override
  Future<Result<List<UserProfile>>> fetchProfiles(List<String> uids) async =>
      Success([
        for (final p in _people)
          if (uids.contains(p.uid)) p
      ]);

  @override
  Stream<UserProfile?> watchProfile(String uid) => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeFriends implements FriendsRepository {
  _FakeFriends(this._relations);

  FriendRelations _relations;
  final _changes = StreamController<FriendRelations>.broadcast();
  final followed = <String>[];

  @override
  Stream<FriendRelations> watchRelations(String uid) async* {
    yield _relations;
    yield* _changes.stream;
  }

  @override
  Future<Result<void>> follow(
      {required String me, required String target}) async {
    followed.add(target);
    _relations =
        _relations.copyWith(following: [..._relations.following, target]);
    _changes.add(_relations);
    return const Success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeContents implements ContentsRepository {
  @override
  Stream<List<Content>> watchRecent(
          {int limit = 20, List<String>? authorUids}) =>
      Stream.value([
        for (var i = 0; i < 3; i++)
          Content(
            id: 'b$i',
            authorUid: 'b',
            authorName: '여름바다',
            title: '',
            body: '',
            imageUrl: '',
            createdAt: DateTime.now().subtract(Duration(days: 10 - i)),
          ),
      ]);

  @override
  Stream<List<Content>> watchHot({int limit = 10}) => watchRecent();

  @override
  Future<Result<List<Content>>> fetchAll() async =>
      Success(await watchRecent().first);

  @override
  Stream<List<Content>> watchByAuthor(String authorUid, {int? limit}) =>
      const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<_FakeFriends> _pump(WidgetTester tester, Widget screen,
    {FriendRelations relations = FriendRelations.empty}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final friends = _FakeFriends(relations);
  final profiles = _FakeProfiles();
  putFakeSafety();
  Get.put(ContentsController(_FakeContents(), profiles,
      uid: 'me', userName: 'musicislife'));
  Get.put(FriendsController(friends, profiles, uid: 'me'));
  await tester.pumpWidget(MaterialApp(home: screen));
  await tester.pumpAndSettle();
  return friends;
}

void main() {
  tearDown(Get.reset);

  group('친구 찾기', () {
    testWidgets('추천에는 나를 빼고 보여주고, 기록이 있으면 D+와 이야기 수를 붙인다', (tester) async {
      await _pump(tester, const AddFriendsFragment());

      expect(tester.takeException(), isNull);
      expect(find.text('musicislife'), findsNothing);
      expect(find.text('노을빛'), findsOneWidget);
      expect(find.text('D+11 · 이야기 3개'), findsOneWidget);
      // 기록이 없으면 인생곡을 보여준다.
      expect(find.text('♪ 해 질 녘 · 가수'), findsOneWidget);
      expect(find.text('아직 남긴 이야기가 없어요'), findsOneWidget);
      expect(find.text('팔로우'), findsNWidgets(3));
    });

    testWidgets('나를 팔로우한 사람은 [맞팔로우]로 앞에 오고, 누르면 [친구]가 된다', (tester) async {
      final friends = await _pump(tester, const AddFriendsFragment(),
          relations: const FriendRelations(followers: ['c']));

      expect(find.text('맞팔로우'), findsOneWidget);
      expect(tester.getTopLeft(find.text('반짝')).dy,
          lessThan(tester.getTopLeft(find.text('노을빛')).dy));

      await tester.tap(find.text('맞팔로우'));
      await tester.pumpAndSettle();

      expect(friends.followed, ['c']);
      expect(find.text('친구'), findsOneWidget);
    });

    testWidgets('이름으로 찾으면 맞는 사람만 보이고, 없으면 안내한다', (tester) async {
      await _pump(tester, const AddFriendsFragment());

      await tester.tap(find.text('이름으로 찾기'));
      await tester.pumpAndSettle();
      expect(find.text('이름으로 찾아보세요.'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '바다');
      await tester.pumpAndSettle();
      expect(find.text('여름바다'), findsOneWidget);
      expect(find.text('노을빛'), findsNothing);

      await tester.enterText(find.byType(TextField), '없는이름');
      await tester.pumpAndSettle();
      expect(find.text('「없는이름」와 맞는 사람이 없어요.'), findsOneWidget);
    });
  });

  group('친구 목록', () {
    testWidgets('친구·팔로잉·팔로워 수를 탭에 붙이고, 탭을 바꾸면 목록이 바뀐다', (tester) async {
      await _pump(tester, const FavoritesFragment(),
          relations: const FriendRelations(
              following: ['a', 'b'], followers: ['b', 'c']));

      expect(tester.takeException(), isNull);
      expect(find.text('친구 1'), findsOneWidget);
      expect(find.text('팔로잉 2'), findsOneWidget);
      expect(find.text('팔로워 2'), findsOneWidget);
      // 처음에는 서로 팔로우하는 친구만 보인다.
      expect(find.text('여름바다'), findsOneWidget);
      expect(find.text('노을빛'), findsNothing);

      await tester.tap(find.text('팔로잉 2'));
      await tester.pumpAndSettle();
      expect(find.text('노을빛'), findsOneWidget);
      expect(find.text('♪ 파도 소리 · 가수'), findsOneWidget);

      await tester.tap(find.text('팔로워 2'));
      await tester.pumpAndSettle();

      expect(find.text('반짝'), findsOneWidget);
      expect(find.text('인생곡을 아직 정하지 않았어요'), findsOneWidget);
      expect(find.text('맞팔로우'), findsOneWidget);
      expect(find.text('노을빛'), findsNothing);
    });

    testWidgets('아무도 없으면 안내를 보여준다', (tester) async {
      await _pump(tester, const FavoritesFragment());

      expect(find.text('아직 서로 팔로우한 친구가 없어요.'), findsOneWidget);
      expect(find.text('나를 팔로우한 사람을 맞팔로우하면 친구가 돼요.'), findsOneWidget);
    });
  });
}
