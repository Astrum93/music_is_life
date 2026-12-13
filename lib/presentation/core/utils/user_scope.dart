import 'package:get/get.dart';

/// 로그인한 사용자 한 명에게만 쓰는 컨트롤러를 홈 화면에 등록한다.
///
/// 홈 화면 Binding에서 부른다. 바로 만들어서(Get.put) 홈 화면에 묶어 두므로,
/// 로그아웃·탈퇴로 홈 화면이 닫힐 때 GetX가 함께 지우고 실시간 구독도 끊는다.
///
/// 예전에는 lazyPut으로 처음 쓸 때 만들었다. 그런데 Navigator.push로 연 화면(프로필 수정, 설정 등)에서
/// 처음 만들어지면 GetX가 그 화면에 묶어 두고, 그 화면은 닫혀도 GetX에 알리지 않아 컨트롤러가
/// 지워지지 않았다. 그래서 로그아웃한 뒤에도 이전 계정 데이터를 계속 구독했고,
/// 다른 계정으로 로그인하면 GetX가 새 등록을 무시해 레코드에 이전 계정 정보가 보였다.
///
/// 혹시 남아 있는 것이 있으면(홈은 로그인·가입 직후에만 새로 열리므로 이전 로그인의 것이다) 지우고 새로 만든다.
void putForUser<S>(S Function() builder) {
  if (Get.isRegistered<S>()) Get.delete<S>(force: true);
  Get.put<S>(builder());
}
