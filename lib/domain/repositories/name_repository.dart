import 'package:music_is_life/common/result.dart';

/// 닉네임 Repository: 쓸 수 있는 이름인지 확인하고, 내 이름을 바꾼다.
///
/// 이름은 usernames/{이름} 문서로 한 사람만 쓰게 막는다. (가입은 [AuthRepository.signUp]이 맡는다)
abstract interface class NameRepository {
  /// 닉네임을 다시 바꿀 수 있기까지 걸리는 기간
  static const changeInterval = Duration(days: 30);

  /// 아무도 쓰지 않는 이름이면 true, 누가 쓰고 있으면 false.
  /// 확인하지 못하면(네트워크 등) Failed를 돌려준다.
  Future<Result<bool>> isAvailable(String name);

  /// 내 닉네임을 [newName]으로 바꾼다.
  ///
  /// 예전 이름은 비워서 다른 사람이 쓸 수 있게 하고, 내 이야기와 채팅방에 복사된 이름도 바꾼다.
  /// 실패 코드: `name-already-in-use`(누가 쓰는 이름), `name-change-too-soon`(30일이 안 지남),
  /// `same-name`(지금 이름과 같음)
  Future<Result<void>> changeName({
    required String uid,
    required String newName,
  });
}
