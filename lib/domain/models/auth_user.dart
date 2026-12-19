import 'package:freezed_annotation/freezed_annotation.dart';

part 'auth_user.freezed.dart';

/// 로그인한 사용자
@freezed
abstract class AuthUser with _$AuthUser {
  const factory AuthUser({
    required String uid,
    String? email,

    /// 회원가입 때 입력한 이름. 현재 Firestore 문서 ID로도 쓰인다.
    String? displayName,

    /// 메일 링크를 눌러 메일 주소를 인증했는지.
    /// 값을 모르면(테스트 등) 인증된 것으로 둔다. 인증 화면으로 잘못 보내지 않게.
    @Default(true) bool emailVerified,

    /// 계정을 만든 시각. 메일 인증 검사 대상인지 가릴 때 쓴다.
    DateTime? createdAt,
  }) = _AuthUser;
}

/// 메일 인증을 검사하기 시작한 시각 (2026-12-19 20:00 KST).
///
/// 이보다 먼저 만든 계정(운영자 본인·테스트·더미 계정)은 검사하지 않는다.
/// flavor를 나눠 개발용 Firebase로 테스트 계정을 옮기면 이 예외를 지운다.
final emailVerificationStartsAt = DateTime.utc(2026, 12, 19, 11);

extension EmailVerificationX on AuthUser {
  /// 메일 인증을 마쳐야 앱을 쓸 수 있는 계정인지.
  bool get needsEmailVerification {
    final created = createdAt;
    return !emailVerified &&
        created != null &&
        !created.isBefore(emailVerificationStartsAt);
  }
}
