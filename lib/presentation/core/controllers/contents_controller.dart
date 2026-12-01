import 'dart:async';

import 'package:get/get.dart';
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/content.dart';
import 'package:music_is_life/domain/repositories/contents_repository.dart';
import 'package:music_is_life/domain/models/user_profile.dart';
import 'package:music_is_life/domain/repositories/profile_repository.dart';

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

  /// 홈·라운지 피드: 최근 게시물 (최신순). [loadMoreFeed]로 [feedPageSize]개씩 늘린다.
  final recentContents = <Content>[].obs;

  /// 홈 "지금 공감받는 이야기": 공감이 많은 게시물
  final hotContents = <Content>[].obs;

  /// 내가 쓴 게시물 전부 (최신순). 내 기록·스펙트럼·N년 전 오늘에 쓴다.
  final myContents = <Content>[].obs;

  final isPosting = false.obs;

  /// 지금 피드로 읽는 게시물 수
  final feedLimit = feedPageSize.obs;

  /// 피드를 끝까지 다 읽었는지 (읽은 수가 요청한 수보다 적으면 더 없다)
  final feedHasMore = true.obs;

  final _subscriptions = <StreamSubscription<dynamic>>[];
  StreamSubscription<List<Content>>? _feedSubscription;

  @override
  void onInit() {
    super.onInit();
    _listenFeed();
    _subscriptions
      ..add(_contentsRepository.watchHot().listen(hotContents.assignAll))
      ..add(
          _contentsRepository.watchByAuthor(uid).listen(myContents.assignAll));
  }

  void _listenFeed() {
    _feedSubscription?.cancel();
    final limit = feedLimit.value;
    _feedSubscription =
        _contentsRepository.watchRecent(limit: limit).listen((contents) {
      recentContents.assignAll(contents);
      feedHasMore.value = contents.length >= limit;
    });
  }

  /// 피드를 [feedPageSize]개 더 불러온다. (라운지 끝에 가까워지면 부른다)
  void loadMoreFeed() {
    if (!feedHasMore.value) return;
    feedLimit.value += feedPageSize;
    _listenFeed();
  }

  /// 다른 사용자가 쓴 게시물 (최신순). 스펙트럼처럼 최근 것만 필요하면 [limit]을 준다.
  Stream<List<Content>> watchContentsOf(String authorUid, {int? limit}) =>
      _contentsRepository.watchByAuthor(authorUid, limit: limit);

  /// 게시물 작성자의 현재 프로필 (이름·사진)
  Stream<UserProfile?> watchAuthor(String authorUid) =>
      _profileRepository.watchProfile(authorUid);

  bool isLikedByMe(Content content) => content.isLikedBy(uid);

  Future<Result<void>> toggleLike(Content content) =>
      _contentsRepository.setLiked(
        contentId: content.id,
        uid: uid,
        liked: !content.isLikedBy(uid),
      );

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
    _feedSubscription?.cancel();
    for (final s in _subscriptions) {
      s.cancel();
    }
    super.onClose();
  }
}
