import 'dart:async';

import 'package:get/get.dart';
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/content.dart';
import 'package:music_is_life/domain/repositories/contents_repository.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';
import 'package:music_is_life/presentation/core/controllers/paged_feed.dart';

/// 게시물 피드·내 게시물·작성·좋아요 상태
class ContentsController extends GetxController {
  ContentsController(
    this._contentsRepository,
    this._profileRepository, {
    required this.uid,
    required this.userName,
  });

  final ContentsRepository _contentsRepository;
  final ProfileRepository _profileRepository;

  /// 로그인한 나
  final String uid;
  final String userName;

  /// 한 번에 더 불러오는 피드 게시물 수
  static const feedPageSize = 20;

  /// 다른 사람의 인생 스펙트럼에 보여 주는 최근 이야기 수
  static const spectrumLimit = 30;

  /// 홈·라운지 [전체] 피드 (최신순). 실시간 첫 묶음 + 이어 읽기, [PagedFeed] 참고.
  late final PagedFeed feed;

  /// [feed]의 게시물
  RxList<Content> get recentContents => feed.items;

  /// [feed]에 더 읽을 게시물이 남았는지
  RxBool get feedHasMore => feed.hasMore;

  /// 라운지 [팔로잉]·[팔로워] 피드. 이름별로 하나씩, 작성자 목록이 바뀌면 새로 만든다.
  final _authorFeeds = <String, ({String key, PagedFeed feed})>{};

  /// 홈 "지금 공감받는 이야기": 공감이 많은 게시물
  final hotContents = <Content>[].obs;

  /// 내가 쓴 게시물 전부 (최신순). 내 기록·스펙트럼·N년 전 오늘에 쓴다.
  final myContents = <Content>[].obs;

  final isPosting = false.obs;

  final _subscriptions = <StreamSubscription<dynamic>>[];

  @override
  void onInit() {
    super.onInit();
    feed = PagedFeed(
      latest: _contentsRepository.watchRecent(limit: feedPageSize),
      fetchOlder: (after) =>
          _contentsRepository.fetchOlder(after: after, limit: feedPageSize),
      pageSize: feedPageSize,
    );
    _subscriptions
      ..add(_contentsRepository.watchHot().listen(hotContents.assignAll))
      ..add(
          _contentsRepository.watchByAuthor(uid).listen(myContents.assignAll));
  }

  /// [전체] 피드를 [feedPageSize]개 더 불러온다. (라운지 끝에 가까워지면 부른다)
  Future<void> loadMoreFeed() => feed.loadMore();

  /// [authorUids]가 쓴 게시물만 모은 피드. 라운지 [팔로잉]·[팔로워] 탭에 쓴다.
  ///
  /// [name]마다 하나를 두고 다시 부르면 같은 피드를 돌려준다. 작성자 목록이 바뀌었을 때만
  /// (팔로우·언팔로우) 이전 구독을 닫고 새로 만든다.
  PagedFeed authorsFeed(String name, List<String> authorUids) {
    final key = ([...authorUids]..sort()).join(',');
    final cached = _authorFeeds[name];
    if (cached != null && cached.key == key) return cached.feed;
    cached?.feed.dispose();
    final created = PagedFeed(
      latest: _contentsRepository.watchRecent(
          limit: feedPageSize, authorUids: authorUids),
      fetchOlder: (after) => _contentsRepository.fetchOlder(
          after: after, limit: feedPageSize, authorUids: authorUids),
      pageSize: feedPageSize,
    );
    _authorFeeds[name] = (key: key, feed: created);
    return created;
  }

  Iterable<PagedFeed> get _allFeeds =>
      [feed, ..._authorFeeds.values.map((e) => e.feed)];

  /// 다른 사용자가 쓴 게시물 (최신순). 스펙트럼처럼 최근 것만 필요하면 [limit]을 준다.
  Stream<List<Content>> watchContentsOf(String authorUid, {int? limit}) =>
      _contentsRepository.watchByAuthor(authorUid, limit: limit);

  /// 게시물 작성자의 현재 프로필 (이름·사진)
  Stream<UserProfile?> watchAuthor(String authorUid) =>
      _profileRepository.watchProfile(authorUid);

  bool isLikedByMe(Content content) => content.isLikedBy(uid);

  /// 울림을 누르거나 취소한다.
  ///
  /// 피드의 이어 읽은 게시물은 실시간 구독 밖이라, 모든 피드의 게시물을 먼저 바꿔 두고
  /// 저장에 실패하면 되돌린다. (실시간 첫 묶음은 Firestore가 알아서 다시 맞춘다)
  Future<Result<void>> toggleLike(Content content) async {
    final liked = !content.isLikedBy(uid);
    _replaceInFeed(content.copyWith(
      likedBy: liked
          ? [...content.likedBy, uid]
          : [...content.likedBy.where((u) => u != uid)],
    ));
    final result = await _contentsRepository.setLiked(
      contentId: content.id,
      uid: uid,
      liked: liked,
    );
    if (result is Failed) _replaceInFeed(content);
    return result;
  }

  void _replaceInFeed(Content content) {
    for (final f in _allFeeds) {
      f.replace(content);
    }
  }

  /// 게시물을 올린다. 올리는 중에 다시 누르면 무시해서 중복 게시를 막는다.
  Future<Result<Content>> post(NewContent content) async {
    if (isPosting.value) {
      return const Failed(UnknownFailure('이미 게시물을 올리는 중입니다.'));
    }
    isPosting.value = true;
    try {
      return await _contentsRepository.create(
        authorUid: uid,
        authorName: userName,
        content: content,
      );
    } finally {
      isPosting.value = false;
    }
  }

  @override
  void onClose() {
    for (final f in _allFeeds) {
      f.dispose();
    }
    for (final s in _subscriptions) {
      s.cancel();
    }
    super.onClose();
  }
}
