import 'dart:async';

import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/report.dart';
import 'package:music_is_life/domain/repositories/friends_repository.dart';
import 'package:music_is_life/domain/repositories/safety_repository.dart';
import 'package:music_is_life/presentation/core/controllers/safety_controller.dart';

/// 메모리에서 차단·신고를 흉내 내는 저장소
class FakeSafetyRepository implements SafetyRepository {
  FakeSafetyRepository([Map<String, DateTime> blocked = const {}])
      : blocked = {...blocked};

  final Map<String, DateTime> blocked;
  final reports = <Report>[];
  final _changes = StreamController<Map<String, DateTime>>.broadcast();

  @override
  Stream<Map<String, DateTime>> watchBlocked(String uid) async* {
    yield {...blocked};
    yield* _changes.stream;
  }

  @override
  Future<Result<void>> block(
      {required String me, required String target}) async {
    blocked[target] = DateTime(2026, 12, 11);
    _changes.add({...blocked});
    return const Success(null);
  }

  @override
  Future<Result<void>> unblock(
      {required String me, required String target}) async {
    blocked.remove(target);
    _changes.add({...blocked});
    return const Success(null);
  }

  @override
  Future<Result<void>> report(
      {required String me, required Report report}) async {
    reports.add(report);
    return const Success(null);
  }
}

/// 차단할 때 부르는 언팔로우만 기록하는 친구 저장소
class UnfollowRecorder implements FriendsRepository {
  final unfollowed = <String>[];

  @override
  Future<Result<void>> unfollow(
      {required String me, required String target}) async {
    unfollowed.add(target);
    return const Success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// 화면 테스트용 [SafetyController]를 등록한다. 기본은 아무도 차단하지 않은 상태.
SafetyController putFakeSafety({
  Map<String, DateTime> blocked = const {},
  FakeSafetyRepository? repository,
  UnfollowRecorder? friends,
}) =>
    Get.put(SafetyController(
      repository ?? FakeSafetyRepository(blocked),
      friends ?? UnfollowRecorder(),
      uid: 'me',
    ));
