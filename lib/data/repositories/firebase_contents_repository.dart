import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:music_is_life/common/stream_logging.dart';
import 'package:music_is_life/domain/models/record_progress.dart';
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
      _firestore.collection('stories');

  List<Content> _toContents(QuerySnapshot<Map<String, dynamic>> snap) => [
        for (final d in snap.docs) contentFromFirestore(d.id, d.data()),
      ];

  /// Firestore `whereIn`에 한 번에 넣을 수 있는 값 수
  static const _whereInLimit = 30;

  /// 최신순 정렬. 작성 시간이 같은 게시물이 묶음 경계에 걸려도 빠지거나 겹치지 않게
  /// 문서 id로 한 번 더 정렬한다. (작성자 조건은 authorUid + time 복합 인덱스를 쓴다)
  Query<Map<String, dynamic>> _newestFirst([List<String>? authors]) {
    Query<Map<String, dynamic>> q = _collection;
    if (authors != null) q = q.where(ContentFields.authorUid, whereIn: authors);
    return q
        .orderBy(ContentFields.createdAt, descending: true)
        .orderBy(FieldPath.documentId, descending: true);
  }

  /// 작성자 목록을 `whereIn` 한도로 나눈다. 작성자 조건이 없으면 나누지 않은 쿼리 하나.
  List<Query<Map<String, dynamic>>> _queries(List<String>? authorUids) =>
      authorUids == null
          ? [_newestFirst()]
          : [
              for (var i = 0; i < authorUids.length; i += _whereInLimit)
                _newestFirst(authorUids.sublist(
                    i, (i + _whereInLimit).clamp(0, authorUids.length))),
            ];

  /// 여러 쿼리 결과를 합쳐 최신순 [limit]개
  static List<Content> _newest(Iterable<Content> contents, int limit) =>
      (contents.toList()
            ..sort((a, b) {
              final byTime = b.createdAt.compareTo(a.createdAt);
              return byTime != 0 ? byTime : b.id.compareTo(a.id);
            }))
          .take(limit)
          .toList();

  @override
  Stream<List<Content>> watchRecent(
      {int limit = 20, List<String>? authorUids}) {
    final queries = _queries(authorUids);
    if (queries.isEmpty) return Stream.value(const []);
    if (queries.length == 1) {
      return queries.first
          .limit(limit)
          .snapshots()
          .logErrors('stories 최신 목록')
          .map(_toContents);
    }
    // 팔로우가 30명을 넘으면 쿼리를 나눠 지켜보고, 모두 한 번씩 온 뒤부터 합쳐서 내보낸다.
    final latest = List<List<Content>?>.filled(queries.length, null);
    final subscriptions = <StreamSubscription<List<Content>>>[];
    late final StreamController<List<Content>> controller;
    controller = StreamController<List<Content>>(
      onListen: () {
        for (var i = 0; i < queries.length; i++) {
          subscriptions.add(queries[i]
              .limit(limit)
              .snapshots()
              .logErrors('stories 최신 목록 (${i + 1}/${queries.length})')
              .map(_toContents)
              .listen((contents) {
            latest[i] = contents;
            if (latest.every((l) => l != null)) {
              controller.add(_newest(latest.expand((l) => l!), limit));
            }
          }, onError: controller.addError));
        }
      },
      onCancel: () => Future.wait(subscriptions.map((s) => s.cancel())),
    );
    return controller.stream;
  }

  @override
  Future<Result<List<Content>>> fetchOlder({
    required Content after,
    int limit = 20,
    List<String>? authorUids,
  }) async {
    try {
      final snaps = await Future.wait([
        for (final q in _queries(authorUids))
          q
              .startAfter([Timestamp.fromDate(after.createdAt), after.id])
              .limit(limit)
              .get(),
      ]);
      return Success(_newest(snaps.expand(_toContents), limit));
    } on FirebaseException catch (e) {
      return Failed(
          ServerFailure('이야기를 더 불러오지 못했어요\n잠시 뒤 다시 시도해 주세요', code: e.code));
    }
  }

  @override
  Stream<List<Content>> watchHot({int limit = 10}) => _collection
      .orderBy(ContentFields.likeCount, descending: true)
      .limit(limit)
      .snapshots()
      .logErrors('stories 울림 많은 순')
      .map(_toContents);

  @override
  Stream<List<Content>> watchByAuthor(String authorUid, {int? limit}) {
    // authorUid + time 정렬은 복합 인덱스(firebase/firestore.indexes.json)를 쓴다.
    Query<Map<String, dynamic>> query = _collection
        .where(ContentFields.authorUid, isEqualTo: authorUid)
        .orderBy(ContentFields.createdAt, descending: true);
    if (limit != null) query = query.limit(limit);
    return query.snapshots().logErrors('stories 작성자별').map(_toContents);
  }

  @override
  Future<Result<List<Content>>> fetchAll() async {
    try {
      final snap = await _collection
          .orderBy(ContentFields.createdAt, descending: true)
          .get();
      return Success(_toContents(snap));
    } on FirebaseException catch (e) {
      return Failed(
          ServerFailure('이야기를 불러오지 못했어요\n잠시 뒤 다시 시도해 주세요', code: e.code));
    } catch (e) {
      return Failed(UnknownFailure('이야기를 불러오지 못했어요\n잠시 뒤 다시 시도해 주세요', e));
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
      final authorRef = _firestore.collection('users').doc(authorUid);

      // 몇 번째 이야기인지와 작성자 기록을 게시물과 한 트랜잭션에서 정해서, 동시에 써도 번호가 겹치지 않는다.
      final created = await _firestore.runTransaction((tx) async {
        final author = (await tx.get(authorRef)).data() ?? const {};
        final count = author[UserInfoFields.storyCount] is int
            ? author[UserInfoFields.storyCount] as int
            : 0;
        final now = _now();
        DateTime? time(String key) => author[key] is Timestamp
            ? (author[key] as Timestamp).toDate()
            : null;
        // 레코드 칭호: 이번 Vol에 기록한 날 수 (같은 날 두 번째 기록이면 그대로)
        final (recordVolume, recordDays) = nextRecordProgress(
          first: time(UserInfoFields.firstStoryAt),
          lastRecordAt: time(UserInfoFields.lastRecordAt),
          volume: author[UserInfoFields.recordVolume] is int
              ? author[UserInfoFields.recordVolume] as int
              : 0,
          days: author[UserInfoFields.recordDays] is int
              ? author[UserInfoFields.recordDays] as int
              : 0,
          now: now,
        );
        final created = Content(
          id: doc.id,
          authorUid: authorUid,
          authorName: authorName,
          title: content.title.trim(),
          body: content.body.trim(),
          imageUrl: '',
          createdAt: now,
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
          UserInfoFields.recordVolume: recordVolume,
          UserInfoFields.recordDays: recordDays,
          UserInfoFields.lastRecordAt: FieldValue.serverTimestamp(),
          if (author[UserInfoFields.firstStoryAt] == null)
            UserInfoFields.firstStoryAt: FieldValue.serverTimestamp(),
        });
        return created;
      });
      return Success(created);
    } on FirebaseException catch (e) {
      return Failed(
          ServerFailure('이야기를 올리지 못했어요\n잠시 뒤 다시 시도해 주세요', code: e.code));
    } catch (e) {
      return Failed(UnknownFailure('이야기를 올리지 못했어요\n잠시 뒤 다시 시도해 주세요', e));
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
        '울림을 남기지 못했어요\n잠시 뒤 다시 시도해 주세요',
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
          ? const ServerFailure('이야기를 찾지 못했어요', code: 'not-found')
          : ServerFailure(errorMessage, code: e.code));
    } catch (e) {
      return Failed(UnknownFailure(errorMessage, e));
    }
  }
}
