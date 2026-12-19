import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:music_is_life/common/stream_logging.dart';
import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/report.dart';
import 'package:music_is_life/domain/repositories/safety_repository.dart';

/// 차단 목록은 본인만 읽는 `privateProfiles/{uid}.blockedUsers` (uid → 차단한 때)에,
/// 신고는 `reports/{신고자 uid}_{대상 종류}_{대상 ID}`에 둔다.
class FirebaseSafetyRepository implements SafetyRepository {
  FirebaseSafetyRepository(this._firestore);

  final FirebaseFirestore _firestore;

  static const blockedField = 'blockedUsers';
  static const reportsCollection = 'reports';

  DocumentReference<Map<String, dynamic>> _private(String uid) =>
      _firestore.collection('privateProfiles').doc(uid);

  @override
  Stream<Map<String, DateTime>> watchBlocked(String uid) =>
      _private(uid).snapshots().logErrors('차단 목록').map((snap) {
        final raw = snap.data()?[blockedField];
        if (raw is! Map) return const {};
        return {
          for (final e in raw.entries)
            if (e.key is String)
              e.key as String: switch (e.value) {
                Timestamp t => t.toDate(),
                // 서버 시각이 아직 안 들어온 순간에는 지금으로 본다.
                _ => DateTime.now(),
              },
        };
      });

  @override
  Future<Result<void>> block(
      {required String me, required String target}) async {
    if (me == target) {
      return const Failed(InvalidRequestFailure('나는 차단할 수 없어요', code: 'self'));
    }
    try {
      await _private(me).set({
        blockedField: {target: FieldValue.serverTimestamp()},
      }, SetOptions(merge: true));
      return const Success(null);
    } on FirebaseException catch (e) {
      return Failed(ServerFailure('차단하지 못했어요\n잠시 뒤 다시 시도해 주세요', code: e.code));
    }
  }

  @override
  Future<Result<void>> unblock(
      {required String me, required String target}) async {
    try {
      await _private(me).update({'$blockedField.$target': FieldValue.delete()});
      return const Success(null);
    } on FirebaseException catch (e) {
      return Failed(
          ServerFailure('차단을 풀지 못했어요\n잠시 뒤 다시 시도해 주세요', code: e.code));
    }
  }

  @override
  Future<Result<void>> report(
      {required String me, required Report report}) async {
    final id = '${me}_${report.target.name}_${report.targetId}';
    try {
      await _firestore.collection(reportsCollection).doc(id).set({
        'reporterUid': me,
        'target': report.target.name,
        'targetId': report.targetId,
        'targetUid': report.targetUid,
        'reason': report.reason.name,
        'detail': report.detail.trim(),
        'createdAt': FieldValue.serverTimestamp(),
        // 운영자가 처리하면 콘솔에서 바꾼다. (open → done)
        'status': 'open',
      });
      return const Success(null);
    } on FirebaseException catch (e) {
      return Failed(ServerFailure('신고하지 못했어요\n잠시 뒤 다시 시도해 주세요', code: e.code));
    }
  }
}
