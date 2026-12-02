import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/data/models/content_mapper.dart';
import 'package:music_is_life/data/models/user_profile_mapper.dart';
import 'package:music_is_life/domain/models/content.dart';
import 'package:music_is_life/domain/repositories/contents_repository.dart';

class FirebaseContentsRepository implements ContentsRepository {
  FirebaseContentsRepository(this._firestore, {DateTime Function()? now})
      : _now = now ?? DateTime.now;

  final FirebaseFirestore _firestore;
  final DateTime Function() _now;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('UserContents');

  List<Content> _toContents(QuerySnapshot<Map<String, dynamic>> snap) => [
        for (final d in snap.docs) contentFromFirestore(d.id, d.data()),
      ];

  @override
  Stream<List<Content>> watchRecent({int limit = 20}) => _collection
      .orderBy(ContentFields.createdAt, descending: true)
      .limit(limit)
      .snapshots()
      .map(_toContents);

  @override
  Stream<List<Content>> watchHot({int limit = 10}) => _collection
      .orderBy(ContentFields.likeCount, descending: true)
      .limit(limit)
      .snapshots()
      .map(_toContents);

  @override
  Stream<List<Content>> watchByAuthor(String authorUid, {int? limit}) {
    // authorUid + time 정렬은 복합 인덱스(firebase/firestore.indexes.json)를 쓴다.
    Query<Map<String, dynamic>> query = _collection
        .where(ContentFields.authorUid, isEqualTo: authorUid)
        .orderBy(ContentFields.createdAt, descending: true);
    if (limit != null) query = query.limit(limit);
    return query.snapshots().map(_toContents);
  }

  @override
  Future<Result<List<Content>>> fetchAll() async {
    try {
      final snap = await _collection
          .orderBy(ContentFields.createdAt, descending: true)
          .get();
      return Success(_toContents(snap));
    } on FirebaseException catch (e) {
      return Failed(ServerFailure('게시물을 불러오지 못했습니다.', code: e.code));
    } catch (e) {
      return Failed(UnknownFailure('게시물을 불러오지 못했습니다.', e));
    }
  }

  @override
  Future<Result<Content>> create({
    required String authorUid,
    required String authorName,
    required NewContent content,
  }) async {
    try {
      // 제목이 같아도 덮어쓰지 않도록 자동 ID를 쓴다.
      // 개인 사진은 올리지 않으므로 Storage 업로드 없이 문서만 저장한다.
      // 사진 주소 필드(contentsImage)는 예전 게시물과 형식을 맞추려고 빈 문자열로 남긴다.
      final doc = _collection.doc();
      final authorRef = _firestore.collection('UserInfo').doc(authorUid);

      // 몇 번째 이야기인지와 작성자 기록을 게시물과 한 트랜잭션에서 정해서, 동시에 써도 번호가 겹치지 않는다.
      final created = await _firestore.runTransaction((tx) async {
        final author = (await tx.get(authorRef)).data() ?? const {};
        final count = author[UserInfoFields.storyCount] is int
            ? author[UserInfoFields.storyCount] as int
            : 0;
        final created = Content(
          id: doc.id,
          authorUid: authorUid,
          authorName: authorName,
          title: content.title.trim(),
          body: content.body.trim(),
          imageUrl: '',
          createdAt: _now(),
          hashTags: content.hashTags.map((t) => t.trim()).toList(),
          storyNumber: count + 1,
          track: content.track,
        );
        // 작성 시간은 기기 시계가 아니라 서버 시간으로 저장한다. (보안 규칙이 request.time과 같은지 확인)
        tx.set(doc, {
          ...contentToFirestore(created),
          ContentFields.createdAt: FieldValue.serverTimestamp(),
        });
        tx.update(authorRef, {
          UserInfoFields.storyCount: count + 1,
          if (author[UserInfoFields.firstStoryAt] == null)
            UserInfoFields.firstStoryAt: FieldValue.serverTimestamp(),
        });
        return created;
      });
      return Success(created);
    } on FirebaseException catch (e) {
      return Failed(ServerFailure('게시물을 올리지 못했습니다.', code: e.code));
    } catch (e) {
      return Failed(UnknownFailure('게시물을 올리지 못했습니다.', e));
    }
  }

  @override
  Future<Result<void>> setLiked({
    required String contentId,
    required String uid,
    required bool liked,
  }) =>
      _react(
        contentId,
        _toggle(ContentFields.likedBy, ContentFields.likeCount, uid, liked),
        '울림을 반영하지 못했습니다.',
      );

  /// 반응 목록 [list]에 [uid]를 넣거나 빼고, 개수 [count]를 그만큼 바꾸는 필드들
  Map<String, Object> _toggle(String list, String count, String uid, bool on) =>
      {
        list: on ? FieldValue.arrayUnion([uid]) : FieldValue.arrayRemove([uid]),
        count: FieldValue.increment(on ? 1 : -1),
      };

  /// 반응을 한 번의 update로 쓴다.
  ///
  /// 예전에는 이미 눌렀는지 서버에서 읽어 오는 트랜잭션을 써서, 누를 때마다 서버를 왕복하느라 느렸다.
  /// update는 Firestore가 내 화면에 먼저 반영(지연 보상)하므로 바로 바뀐다.
  /// 이미 눌렀는데 또 +1을 보내는 것처럼 어긋난 쓰기는 보안 규칙(togglesMyLike)이 거절하고,
  /// 그러면 화면도 서버 값으로 돌아온다.
  Future<Result<void>> _react(
    String contentId,
    Map<String, Object> fields,
    String errorMessage,
  ) async {
    try {
      await _collection.doc(contentId).update(fields);
      return const Success(null);
    } on FirebaseException catch (e) {
      return Failed(e.code == 'not-found'
          ? const ServerFailure('게시물을 찾을 수 없습니다.', code: 'not-found')
          : ServerFailure(errorMessage, code: e.code));
    } catch (e) {
      return Failed(UnknownFailure(errorMessage, e));
    }
  }
}
