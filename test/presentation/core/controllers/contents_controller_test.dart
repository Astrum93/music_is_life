import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/content.dart';
import 'package:music_is_life/domain/repositories/contents_repository.dart';
import 'package:music_is_life/presentation/core/controllers/contents_controller.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';

class _FakeContentsRepository implements ContentsRepository {
  final all = StreamController<List<Content>>.broadcast();
  final mine = StreamController<List<Content>>.broadcast();
  String? watchedAuthor;
  final likes = <({String id, String uid, bool liked})>[];
  final created = <({String uid, String name, NewContent content})>[];
  Completer<Result<Content>>? pendingCreate;

  final recentLimits = <int>[];

  /// fetchOlder가 돌려줄 묶음들 (차례로 꺼낸다)와 받은 기준 게시물 id
  final olderPages = <List<Content>>[];
  final olderAfter = <String>[];
  var failLike = false;

  @override
  Future<Result<List<Content>>> fetchOlder(
      {required Content after,
      int limit = 20,
      List<String>? authorUids}) async {
    olderAfter.add(after.id);
    return Success(olderPages.isEmpty ? [] : olderPages.removeAt(0));
  }

  @override
  Stream<List<Content>> watchRecent(
      {int limit = 20, List<String>? authorUids}) {
    recentLimits.add(limit);
    return all.stream;
  }

  @override
  Stream<List<Content>> watchHot({int limit = 10}) => all.stream;

  @override
  Future<Result<List<Content>>> fetchAll() async =>
      Success(await watchRecent().first);

  @override
  Stream<List<Content>> watchByAuthor(String authorUid, {int? limit}) {
    watchedAuthor = authorUid;
    return mine.stream;
  }

  @override
  Future<Result<void>> setLiked(
      {required String contentId,
      required String uid,
      required bool liked}) async {
    likes.add((id: contentId, uid: uid, liked: liked));
    if (failLike) return const Failed(ServerFailure('실패'));
    return const Success(null);
  }

  @override
  Future<Result<Content>> create(
      {required String authorUid,
      required String authorName,
      required NewContent content}) {
    created.add((uid: authorUid, name: authorName, content: content));
    pendingCreate = Completer();
    return pendingCreate!.future;
  }
}

class _FakeProfileRepository implements ProfileRepository {
  @override
  Stream<UserProfile?> watchProfile(String uid) => Stream.value(
        UserProfile(uid: uid, userName: 'author-$uid'),
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Content _content(String id,
        {List<String> likedBy = const [], DateTime? createdAt}) =>
    Content(
      id: id,
      authorUid: 'author',
      authorName: 'author',
      title: id,
      body: '',
      imageUrl: '',
      createdAt: createdAt ?? DateTime(2024),
      likedBy: likedBy,
    );

void main() {
  late _FakeContentsRepository repository;
  late ContentsController controller;

  setUp(() {
    repository = _FakeContentsRepository();
    controller = ContentsController(
      repository,
      _FakeProfileRepository(),
      uid: 'me',
      userName: '나',
    )..onInit();
  });

  tearDown(() => controller.onClose());

  test('최근 피드·공감 많은 게시물·내 게시물을 각각 구독한다', () async {
    repository.all.add([_content('a'), _content('b')]);
    repository.mine.add([_content('a')]);
    await Future<void>.delayed(Duration.zero);

    expect(repository.watchedAuthor, 'me');
    expect(controller.recentContents.map((c) => c.id), ['a', 'b']);
    expect(controller.hotContents.map((c) => c.id), ['a', 'b']);
    expect(controller.myContents.map((c) => c.id), ['a']);
  });

  /// [from]번째부터 [count]개, 번호가 클수록 오래된 게시물
  List<Content> stories(int from, int count) => [
        for (var i = from; i < from + count; i++)
          _content('c$i',
              createdAt: DateTime(2024).subtract(Duration(hours: i))),
      ];

  test('피드는 첫 20개만 실시간으로 보고, 더 내리면 마지막 게시물 다음 20개씩 이어 읽는다', () async {
    expect(repository.recentLimits, [20]);
    repository.all.add(stories(0, 20));
    await Future<void>.delayed(Duration.zero);

    repository.olderPages.addAll([stories(20, 20), stories(40, 5)]);
    await controller.loadMoreFeed();
    expect(repository.olderAfter, ['c19']);
    expect(controller.recentContents.length, 40);

    await controller.loadMoreFeed();
    expect(repository.olderAfter, ['c19', 'c39']);
    expect(controller.recentContents.length, 45);

    // 20개를 요청했는데 5개만 왔으면 더 없다. 실시간 구독은 처음 하나 그대로다.
    await controller.loadMoreFeed();
    expect(repository.olderAfter, ['c19', 'c39']);
    expect(repository.recentLimits, [20]);
  });

  test('새 글이 올라와 첫 묶음에서 밀려난 게시물도 피드에 남는다', () async {
    repository.all.add(stories(0, 20));
    await Future<void>.delayed(Duration.zero);
    repository.olderPages.add(stories(20, 20));
    await controller.loadMoreFeed();

    final fresh = _content('new', createdAt: DateTime(2025));
    repository.all.add([fresh, ...stories(0, 19)]);
    await Future<void>.delayed(Duration.zero);

    final ids = controller.recentContents.map((c) => c.id).toList();
    expect(ids.length, 41);
    expect(ids.first, 'new');
    expect(ids.sublist(19, 22), ['c18', 'c19', 'c20']);
  });

  test('이어 읽은 게시물의 울림은 바로 바뀌고, 저장에 실패하면 되돌린다', () async {
    repository.all.add(stories(0, 20));
    await Future<void>.delayed(Duration.zero);
    repository.olderPages.add(stories(20, 20));
    await controller.loadMoreFeed();

    await controller.toggleLike(controller.recentContents[25]);
    expect(controller.recentContents[25].isLikedBy('me'), isTrue);

    repository.failLike = true;
    await controller.toggleLike(controller.recentContents[25]);
    expect(controller.recentContents[25].isLikedBy('me'), isTrue);
  });

  test('좋아요를 누르지 않았으면 누르고, 눌렀으면 취소한다', () async {
    await controller.toggleLike(_content('a'));
    await controller.toggleLike(_content('b', likedBy: ['me']));

    expect(repository.likes, [
      (id: 'a', uid: 'me', liked: true),
      (id: 'b', uid: 'me', liked: false),
    ]);
  });

  test('post는 내 uid·이름으로 올리고, 올리는 중에는 중복 요청을 막는다', () async {
    const input = NewContent(
      title: '제목',
      body: '',
      track: ContentTrack(name: '곡', artistsName: '', imageUrl: ''),
    );

    final first = controller.post(input);
    expect(controller.isPosting.value, isTrue);
    final second = await controller.post(input);
    expect(second.isFailed, isTrue);

    repository.pendingCreate!.complete(Success(_content('new')));
    await first;

    expect(controller.isPosting.value, isFalse);
    expect(repository.created, hasLength(1));
    expect(repository.created.single.uid, 'me');
    expect(repository.created.single.name, '나');
  });

  test('watchAuthor는 작성자의 현재 프로필을 내보낸다', () async {
    final author = await controller.watchAuthor('u9').first;

    expect(author?.userName, 'author-u9');
  });
}
