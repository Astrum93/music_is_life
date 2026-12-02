import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/content.dart';

/// 게시물 Repository
abstract interface class ContentsRepository {
  /// 최근 게시물 [limit]개 (최신순). 피드·라운지는 이것을 늘려 가며 더 불러온다.
  Stream<List<Content>> watchRecent({int limit = 20});

  /// 공감이 많은 게시물 [limit]개 (공감 많은 순)
  Stream<List<Content>> watchHot({int limit = 10});

  /// 특정 사용자가 쓴 게시물 (최신순). [limit]이 없으면 전부.
  Stream<List<Content>> watchByAuthor(String authorUid, {int? limit});

  /// 모든 게시물을 한 번 읽는다. (검색 화면을 열 때만 쓴다)
  Future<Result<List<Content>>> fetchAll();

  /// 게시물을 저장한다. 작성자의 몇 번째 이야기인지(storyNumber)와
  /// 작성자 기록(storyCount·firstStoryAt)을 같은 트랜잭션에서 정한다.
  Future<Result<Content>> create({
    required String authorUid,
    required String authorName,
    required NewContent content,
  });

  /// 좋아요(울림)를 누르거나 취소한다. (likedMember와 likeCount를 함께 바꾼다)
  ///
  /// 호출하는 쪽이 지금 상태를 보고 정해서 넘긴다. 상태가 어긋나 있으면(다른 기기에서 먼저 바꾼 경우)
  /// 보안 규칙이 거절하므로 개수가 잘못 바뀌지 않는다.
  Future<Result<void>> setLiked({
    required String contentId,
    required String uid,
    required bool liked,
  });
}
