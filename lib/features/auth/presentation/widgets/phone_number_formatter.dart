import 'package:flutter/services.dart';

/// 전화번호를 입력하는 대로 하이픈을 넣는다. 숫자만 받고 최대 11자리.
///
/// - 010: 010-1234-5678
/// - 02(서울): 02-123-4567, 02-1234-5678
/// - 그 밖(011, 031 등): 031-123-4567, 011-1234-5678
///
/// 하이픈 바로 뒤에서 지우면 그 앞 숫자를 지우고,
/// 중간을 고쳐도 커서가 같은 숫자 뒤에 머물게 한다.
class PhoneNumberFormatter extends TextInputFormatter {
  const PhoneNumberFormatter();

  static const maxDigits = 11;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = _digits(newValue.text);
    // 커서 앞에 있는 숫자 개수. 포맷 후 커서를 같은 숫자 뒤에 둔다.
    var digitsBeforeCursor = _digits(
      newValue.text
          .substring(0, newValue.selection.end.clamp(0, newValue.text.length)),
    ).length;

    // 하이픈만 지운 경우: 숫자가 그대로라 다시 하이픈이 붙으므로 그 앞 숫자를 지운다.
    final deletedOnlyHyphen = newValue.text.length < oldValue.text.length &&
        digits == _digits(oldValue.text);
    if (deletedOnlyHyphen && digitsBeforeCursor > 0) {
      digits = digits.substring(0, digitsBeforeCursor - 1) +
          digits.substring(digitsBeforeCursor);
      digitsBeforeCursor--;
    }

    if (digits.length > maxDigits) {
      digits = digits.substring(0, maxDigits);
      if (digitsBeforeCursor > maxDigits) digitsBeforeCursor = maxDigits;
    }

    final formatted = format(digits);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(
        offset: _offsetAfterDigits(formatted, digitsBeforeCursor),
      ),
    );
  }

  /// 숫자 문자열에 하이픈을 넣는다.
  static String format(String digits) {
    final groups = _groupSizes(digits);
    final parts = <String>[];
    var start = 0;
    for (final size in groups) {
      if (start >= digits.length) break;
      final end = (start + size).clamp(0, digits.length);
      parts.add(digits.substring(start, end));
      start = end;
    }
    return parts.join('-');
  }

  /// 앞자리와 전체 길이에 따라 [앞, 가운데, 끝] 자릿수를 정한다.
  static List<int> _groupSizes(String digits) {
    final n = digits.length;
    if (digits.startsWith('02')) {
      // 02-123-4567 (9자리), 02-1234-5678 (10자리)
      return n <= 9 ? const [2, 3, 4] : const [2, 4, 4];
    }
    if (digits.startsWith('010')) {
      return const [3, 4, 4];
    }
    // 031-123-4567 (10자리), 011-1234-5678 (11자리)
    return n <= 10 ? const [3, 3, 4] : const [3, 4, 4];
  }

  static String _digits(String text) => text.replaceAll(RegExp(r'\D'), '');

  static int _offsetAfterDigits(String formatted, int digitCount) {
    if (digitCount <= 0) return 0;
    var seen = 0;
    for (var i = 0; i < formatted.length; i++) {
      if (formatted.codeUnitAt(i) != 0x2D) seen++; // '-'가 아닌 문자
      if (seen == digitCount) return i + 1;
    }
    return formatted.length;
  }
}
