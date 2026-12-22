import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:music_is_life/common/result.dart';
import 'package:music_is_life/presentation/core/themes/tokens/tokens.dart';
import 'package:music_is_life/presentation/core/utils/blocked_words.dart';

/// 쓸 수 있는 이름인지 확인한다. true면 사용 가능, false면 누가 쓰는 중.
typedef NameAvailabilityCheck = Future<Result<bool>> Function(String name);

/// 닉네임 규칙: 한글(완성형)·영문 대소문자·숫자만, 2~15자. 보안 규칙(firestore.rules의 isValidName)도 같은 규칙을 검사한다.
/// 닉네임은 usernames/{이름} 문서 ID가 되므로 공백·기호를 받지 않는다.
final namePattern = RegExp(r'^[가-힣a-zA-Z0-9]{2,15}$');

/// 닉네임 형식 검사 (가입·닉네임 변경 공통)
String? validateNameFormat(String? value) {
  final v = value?.trim() ?? '';
  if (v.length < 2) return '닉네임을 2자 이상 입력해 주세요';
  if (v.length > NameField.maxLength) {
    return '닉네임은 ${NameField.maxLength}자까지 쓸 수 있어요';
  }
  if (!namePattern.hasMatch(v)) return '한글, 영문, 숫자만 쓸 수 있어요';
  return null;
}

/// 이름 확인 상태
enum NameCheck { none, checking, available, taken, blocked }

/// 닉네임 입력칸: 입력을 잠깐 멈추면 쓸 수 있는 이름인지 바로 확인해서 칸 아래에 알려 준다.
///
/// 회원가입과 설정 > 닉네임 변경에서 같이 쓴다. 확인하지 못하면(로그인 전 규칙, 네트워크 등) 아무것도
/// 표시하지 않고, 저장할 때 서버가 한 번 더 막는다. 저장하다 이미 쓰는 이름으로 밝혀지면
/// [NameFieldState.markTaken]으로 알려 준다.
class NameField extends StatefulWidget {
  const NameField({
    super.key,
    required this.check,
    required this.validator,
    this.onSaved,
    this.onFieldSubmitted,
    this.currentName,
    this.enabled = true,
    this.helperText,
    this.textInputAction = TextInputAction.next,
    this.debounce = const Duration(milliseconds: 400),
  });

  final NameAvailabilityCheck check;

  /// 형식 검사 (길이·글자). 통과해야 중복을 확인한다.
  final FormFieldValidator<String> validator;
  final FormFieldSetter<String>? onSaved;
  final ValueChanged<String>? onFieldSubmitted;

  /// 지금 쓰는 이름 (닉네임 변경). 같은 이름은 "지금 쓰는 이름이에요."로 막는다.
  final String? currentName;
  final bool enabled;

  /// 확인 결과가 없을 때 칸 아래에 보이는 안내
  final String? helperText;
  final TextInputAction textInputAction;
  final Duration debounce;

  static const maxLength = 15;
  static const takenMessage = '이미 사용 중인 닉네임이에요';
  static const blockedMessage = '쓸 수 없는 닉네임이에요';
  static const availableMessage = '사용할 수 있는 닉네임이에요';
  static const sameMessage = '지금 쓰는 닉네임이에요';

  @override
  State<NameField> createState() => NameFieldState();
}

class NameFieldState extends State<NameField> {
  final _controller = TextEditingController();
  final _taken = <String>{};
  Timer? _timer;
  var _status = NameCheck.none;

  NameCheck get status => _status;

  String get _name => _controller.text.trim();

  /// 저장하다 이미 쓰는 이름으로 밝혀졌을 때 부른다.
  void markTaken(String name) {
    _timer?.cancel();
    _taken.add(name.trim());
    if (name.trim() == _name) setState(() => _status = NameCheck.taken);
  }

  String? _validate(String? value) {
    final error = widget.validator(value);
    if (error != null) return error;
    final v = value?.trim() ?? '';
    if (v == widget.currentName) return NameField.sameMessage;
    if (isBlockedName(v)) return NameField.blockedMessage;
    if (_taken.contains(v)) return NameField.takenMessage;
    return null;
  }

  void _onChanged(String _) {
    _timer?.cancel();
    final name = _name;
    if (widget.validator(name) != null || name == widget.currentName) {
      if (_status != NameCheck.none) setState(() => _status = NameCheck.none);
      return;
    }
    if (isBlockedName(name)) {
      setState(() => _status = NameCheck.blocked);
      return;
    }
    if (_taken.contains(name)) {
      setState(() => _status = NameCheck.taken);
      return;
    }
    if (_status != NameCheck.none) setState(() => _status = NameCheck.none);
    _timer = Timer(widget.debounce, () => _check(name));
  }

  Future<void> _check(String name) async {
    setState(() => _status = NameCheck.checking);
    final result = await widget.check(name);
    // 확인하는 사이 다른 이름을 입력했으면 이 결과는 버린다.
    // 그사이 저장하다 이미 쓰는 이름으로 밝혀졌으면([markTaken]) 그 결과를 따른다.
    if (!mounted || name != _name || _taken.contains(name)) return;
    setState(() {
      _status = switch (result) {
        Success(:final value) => value ? NameCheck.available : NameCheck.taken,
        Failed() => NameCheck.none,
      };
      if (_status == NameCheck.taken) _taken.add(name);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.textStyles;
    final available = _status == NameCheck.available;
    final successBorder = OutlineInputBorder(
      borderRadius: AppRadius.borderM,
      borderSide: BorderSide(color: c.success, width: 1.2),
    );

    return TextFormField(
      controller: _controller,
      enabled: widget.enabled,
      keyboardType: TextInputType.name,
      textInputAction: widget.textInputAction,
      autofillHints: const [AutofillHints.nickname],
      maxLength: NameField.maxLength,
      inputFormatters: [
        // 한글·영문·숫자만 입력된다. 한글을 조합하는 중에는 자모(ㄱ, ㅏ 등)가 잠깐 들어오므로
        // 자모 범위도 허용하고, 완성형인지는 validator가 검사한다.
        FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9ᄀ-ᇿ㄰-㆏가-힣]')),
      ],
      validator: _validate,
      onSaved: widget.onSaved,
      onChanged: _onChanged,
      onFieldSubmitted: widget.onFieldSubmitted,
      // 누가 쓰는 이름이거나 쓸 수 없는 이름이면 입력 중에도 바로 오류로 보여 준다.
      forceErrorText: switch (_status) {
        NameCheck.taken => NameField.takenMessage,
        NameCheck.blocked => NameField.blockedMessage,
        _ => null,
      },
      decoration: InputDecoration(
        hintText: '한글·영문·숫자 2~15자',
        counterText: '',
        helperText: available ? NameField.availableMessage : widget.helperText,
        helperStyle: available ? t.bodySmall?.copyWith(color: c.success) : null,
        enabledBorder: available ? successBorder : null,
        focusedBorder: available ? successBorder : null,
        suffixIcon: switch (_status) {
          NameCheck.checking => Padding(
              padding: EdgeInsets.all(14.w),
              child: SizedBox.square(
                  dimension: 18.w,
                  child: const CircularProgressIndicator(strokeWidth: 2)),
            ),
          NameCheck.available =>
            Icon(Icons.check_circle_rounded, color: c.success, size: 20.w),
          NameCheck.taken ||
          NameCheck.blocked =>
            Icon(Icons.error_rounded, color: c.danger, size: 20.w),
          NameCheck.none => null,
        },
      ),
    );
  }
}
