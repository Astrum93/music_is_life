import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/auth_user.dart';
import 'package:music_is_life/domain/models/sign_up_params.dart';
import 'package:music_is_life/domain/repositories/auth_repository.dart';
import 'package:music_is_life/domain/repositories/name_repository.dart';
import 'package:music_is_life/presentation/auth/widgets/name_field.dart';
import 'package:music_is_life/presentation/auth/widgets/password_rule.dart';

class JoinController extends GetxController {
  JoinController(this._authRepository, this._nameRepository);

  final AuthRepository _authRepository;
  final NameRepository _nameRepository;

  final isLoading = false.obs;

  String name = '';
  String email = '';
  String password = '';
  String passwordConfirm = '';
  String phoneNumber = '';

  static final _phonePattern = RegExp(r'^\d{2,3}-\d{3,4}-\d{4}$');

  /// 닉네임 형식 검사 (규칙은 [validateNameFormat])
  String? validateName(String? value) => validateNameFormat(value);

  String? validateEmail(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty || !v.contains('@')) return '올바른 메일을 입력해 주세요.';
    return null;
  }

  /// 비밀번호 검사 (규칙은 [PasswordRule])
  String? validatePassword(String? value) => validateNewPassword(value);

  String? validatePasswordConfirm(String? value) {
    if (value == null || value.isEmpty) return '비밀번호를 한 번 더 입력해 주세요.';
    if (value != password) return '비밀번호가 일치하지 않습니다.';
    return null;
  }

  String? validatePhoneNumber(String? value) {
    if (!_phonePattern.hasMatch(value?.trim() ?? '')) {
      return '올바른 휴대전화 번호를 입력해 주세요. (000-0000-0000)';
    }
    return null;
  }

  /// 아무도 쓰지 않는 이름인지 확인한다. (입력칸에서 입력을 멈추면 부른다)
  Future<Result<bool>> checkName(String name) =>
      _nameRepository.isAvailable(name);

  /// 회원가입을 시도한다. 성공하면 바로 로그인된 상태가 되고, 인증 메일을 보낸다.
  Future<Result<AuthUser>> join() async {
    isLoading.value = true;
    try {
      final result = await _authRepository.signUp(
        SignUpParams(
          name: name,
          email: email,
          password: password,
          phoneNumber: phoneNumber,
        ),
      );
      if (result is Success) {
        // 메일을 못 보내도 가입은 된 것이다. 인증 화면에서 다시 보낼 수 있다.
        await _authRepository.sendEmailVerification();
      }
      return result;
    } finally {
      isLoading.value = false;
    }
  }
}
