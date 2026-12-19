/// 화면 이동에 사용하는 라우트 이름.
///
/// 기능을 클린 아키텍처로 옮길 때마다 여기에 라우트를 추가하고
/// [AppPages]에 GetPage와 Binding을 등록한다.
abstract final class Routes {
  static const welcome = '/welcome';
  static const login = '/login';
  static const join = '/join';

  /// 비밀번호 찾기. arguments로 미리 채울 메일(String)을 받는다.
  static const passwordReset = '/password-reset';
  static const home = '/home';

  /// 메일 인증. 로그인했지만 메일 인증을 마치지 않은 계정은 여기서 멈춘다.
  static const verifyEmail = '/verify-email';
  static const createChat = '/create-chat';

  /// 로그인하지 않아도 있는 화면. 이 밖의 화면은 로그인이 필요하다.
  static const signedOut = {welcome, login, join, passwordReset};
}
