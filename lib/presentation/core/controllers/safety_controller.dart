import 'dart:async';

import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/report.dart';
import 'package:music_is_life/domain/repositories/friends_repository.dart';
import 'package:music_is_life/domain/repositories/safety_repository.dart';

/// 차단 · 신고
///
/// 차단은 내 쪽에서만 숨긴다: 차단한 사람의 이야기·레코드·채팅이 내게 보이지 않고,
/// 상대는 차단당한 것을 알 수 없다. 목록을 보여 주는 화면은 [hideBlocked]로 거른다.
class SafetyController extends GetxController {
  SafetyController(
    this._safetyRepository,
    this._friendsRepository, {
    required this.uid,
  });

  final SafetyRepository _safetyRepository;
  final FriendsRepository _friendsRepository;

  /// 로그인한 나
  final String uid;

  /// 내가 차단한 사람 (uid → 차단한 때)
  final blocked = <String, DateTime>{}.obs;

  StreamSubscription<Map<String, DateTime>>? _subscription;

  @override
  void onInit() {
    super.onInit();
    _subscription =
        _safetyRepository.watchBlocked(uid).listen(blocked.assignAll);
  }

  bool isBlocked(String? other) => other != null && blocked.containsKey(other);

  /// [items]에서 차단한 사람의 것을 뺀다. [ownerOf]로 각 항목의 주인 uid를 꺼낸다.
  List<T> hideBlocked<T>(Iterable<T> items, String? Function(T) ownerOf) {
    if (blocked.isEmpty) return items.toList();
    return [
      for (final item in items)
        if (!isBlocked(ownerOf(item))) item
    ];
  }

  /// 차단한다. 내가 그 사람을 팔로우하고 있었으면 팔로우도 끊는다.
  Future<Result<void>> block(String target) async {
    final result = await _safetyRepository.block(me: uid, target: target);
    if (result is Success) {
      // 팔로우하지 않았어도 arrayRemove라 문제없다. 끊지 못해도 차단은 된 것이라 결과는 그대로 둔다.
      await _friendsRepository.unfollow(me: uid, target: target);
    }
    return result;
  }

  Future<Result<void>> unblock(String target) =>
      _safetyRepository.unblock(me: uid, target: target);

  Future<Result<void>> report(Report report) =>
      _safetyRepository.report(me: uid, report: report);

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
