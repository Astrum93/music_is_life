import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/auth_user.dart';
import 'package:music_is_life/domain/models/sign_up_params.dart';

/// 인증 Repository.
///
/// 구현체는 예외를 던지지 않고 [Result]로 성공과 실패를 돌려준다.
abstract interface class AuthRepository {
  /// 로그인 상태가 바뀔 때마다 현재 사용자를 내보낸다. 로그아웃 상태면 null.
  Stream<AuthUser?> authStateChanges();

  /// 현재 로그인한 사용자. 로그아웃 상태면 null.
  AuthUser? get currentUser;

  Future<Result<AuthUser>> signIn({
    required String email,
    required String password,
  });

  /// 계정을 만들고 사용자 기본 문서(users, friendLists)를 저장한다.
  ///
  /// 사용자 문서는 uid를 ID로 저장한다. 이름이 이미 사용 중이면 `AuthFailure(code: 'name-already-in-use')`를 돌려준다.
  /// 중간에 실패하면 만들어진 계정을 지워서 반쯤 가입된 상태를 남기지 않는다.
  Future<Result<AuthUser>> signUp(SignUpParams params);

  Future<Result<void>> signOut();

  /// 지금 로그인한 계정의 메일로 인증 메일을 보낸다. (링크를 누르면 인증된다)
  Future<Result<void>> sendEmailVerification();

  /// 서버에서 지금 계정 정보를 다시 받아 돌려준다.
  ///
  /// 메일 링크를 눌러도 기기에 저장된 값은 바뀌지 않으므로, 인증했는지는 이걸로 확인한다.
  /// 인증된 것을 알게 되면 로그인 토큰도 새로 받아 둔다. (토큰 안의 인증 여부도 바뀌게)
  Future<Result<AuthUser>> reloadCurrentUser();

  /// 비밀번호 재설정 메일을 보낸다.
  ///
  /// 가입하지 않은 메일이어도 성공으로 돌려준다. (어떤 메일이 가입돼 있는지 알아낼 수 없게)
  Future<Result<void>> sendPasswordResetEmail({required String email});

  /// 현재 비밀번호로 본인을 다시 확인한 뒤 새 비밀번호로 바꾼다.
  /// 현재 비밀번호가 틀리면 `AuthFailure`를 돌려준다.
  Future<Result<void>> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  /// 회원 탈퇴: 비밀번호로 본인을 다시 확인한 뒤 내 데이터를 지우고 계정을 삭제한다.
  ///
  /// 지우는 것: 내 이야기, 플레이리스트, 프로필, 비공개 정보(차단 목록 포함), 친구 문서, 닉네임 선점 문서, 내가 남긴 신고.
  /// 다른 사람 문서에서는 내가 남긴 울림과 팔로우(상대 follower의 내 uid)를 걷어 낸다.
  /// 채팅방에 보낸 메시지는 상대의 대화 기록이라 남는다.
  /// 중간에 실패해도 다시 시도하면 남은 것부터 이어서 지운다.
  /// 비밀번호가 틀리면 `AuthFailure`를 돌려준다.
  Future<Result<void>> deleteAccount({required String password});
}
