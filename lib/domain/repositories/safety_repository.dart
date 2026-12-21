import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/report.dart';

/// 차단 · 신고 Repository
abstract interface class SafetyRepository {
  /// [uid]가 차단한 사람 (uid → 차단한 때). 차단 목록은 본인만 읽을 수 있다.
  Stream<Map<String, DateTime>> watchBlocked(String uid);

  Future<Result<void>> block({required String me, required String target});

  Future<Result<void>> unblock({required String me, required String target});

  /// 신고를 남긴다. 같은 사람이 같은 대상을 다시 신고하면 한 건으로 덮어쓴다.
  Future<Result<void>> report({required String me, required Report report});
}
