import 'package:get/get.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/domain/models/auth_user.dart';
import 'package:music_is_life/domain/models/sign_up_params.dart';
import 'package:music_is_life/domain/repositories/auth_repository.dart';

class JoinController extends GetxController {
  JoinController(this._authRepository);

  final AuthRepository _authRepository;

  final isLoading = false.obs;

  String name = '';
  String email = '';
  String password = '';
  String passwordConfirm = '';
  String phoneNumber = '';

  static final _phonePattern = RegExp(r'^\d{2,3}-\d{3,4}-\d{4}$');

  /// 닉네임 규칙: 한글(완성형)·영문 대소문자·숫자만, 2~15자. 보안 규칙(firestore.rules)도 같은 규칙을 검사한다.
  /// 닉네임은 usernames/{이름} 문서 ID가 되므로 공백·기호를 받지 않는다.
  static final namePattern = RegExp(r'^[가-힣a-zA-Z0-9]{2,15}$');
  static const nameMaxLength = 15;

  String? validateName(String? value) {
    final v = value?.trim() ?? '';
    if (v.length < 2) return '이름을 2자 이상 입력해 주세요.';
    if (v.length > nameMaxLength) return '이름은 $nameMaxLength자까지 쓸 수 있어요.';
    if (!namePattern.hasMatch(v)) return '이름은 한글, 영문, 숫자만 쓸 수 있어요.';
    return null;
  }

  String? validateEmail(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty || !v.contains('@')) return '올바른 메일을 입력해 주세요.';
    return null;
  }

  String? validatePassword(String? value) {
    if (value == null || value.length < 6) return '최소 6자리 이상을 입력해주세요.';
    return null;
  }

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

  /// 회원가입을 시도한다. 성공하면 바로 로그인된 상태가 된다.
  Future<Result<AuthUser>> join() async {
    isLoading.value = true;
    try {
      return await _authRepository.signUp(
        SignUpParams(
          name: name,
          email: email,
          password: password,
          phoneNumber: phoneNumber,
        ),
      );
    } finally {
      isLoading.value = false;
    }
  }
}
