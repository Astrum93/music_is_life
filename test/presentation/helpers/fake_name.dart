import 'package:music_is_life/common/failure.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/repositories/name_repository.dart';

/// 이름 확인·변경 가짜 저장소. [taken]에 있는 이름은 누가 쓰는 이름이다.
class FakeNameRepository implements NameRepository {
  FakeNameRepository({Set<String>? taken, this.failCheck = false})
      : taken = taken ?? {};

  final Set<String> taken;

  /// true면 확인하지 못한 것처럼 Failed를 돌려준다.
  bool failCheck;
  final checked = <String>[];
  ({String uid, String newName})? lastChange;
  Result<void> changeResult = const Success(null);

  @override
  Future<Result<bool>> isAvailable(String name) async {
    checked.add(name);
    if (failCheck) return const Failed(ServerFailure('확인 실패'));
    return Success(!taken.contains(name));
  }

  @override
  Future<Result<void>> changeName(
      {required String uid, required String newName}) async {
    lastChange = (uid: uid, newName: newName);
    return changeResult;
  }
}
