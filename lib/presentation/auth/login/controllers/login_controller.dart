import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/auth_user.dart';
import 'package:music_is_life/domain/repositories/auth_repository.dart';

class LoginController extends GetxController {
  LoginController(this._authRepository);

  final AuthRepository _authRepository;

  final isLoading = false.obs;

  String email = '';
  String password = '';

  String? validateEmail(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty || !v.contains('@')) return '올바른 메일을 입력해 주세요.';
    return null;
  }

  /// 새 비밀번호 규칙은 검사하지 않는다. 예전 짧은 비밀번호로 가입한 사람도 로그인해야 한다.
  String? validatePassword(String? value) {
    if (value == null || value.isEmpty) return '비밀번호를 입력해 주세요.';
    return null;
  }

  /// 로그인을 시도한다. 결과에 따른 화면 이동과 메시지는 화면에서 처리한다.
  Future<Result<AuthUser>> login() async {
    isLoading.value = true;
    try {
      return await _authRepository.signIn(email: email, password: password);
    } finally {
      isLoading.value = false;
    }
  }
}
