import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_is_life/features/auth/presentation/widgets/phone_number_formatter.dart';

const _formatter = PhoneNumberFormatter();

/// 커서를 끝에 둔 채 [oldText]를 [newText]로 바꿨을 때의 결과
TextEditingValue _type(String oldText, String newText, {int? cursor}) =>
    _formatter.formatEditUpdate(
      TextEditingValue(
        text: oldText,
        selection: TextSelection.collapsed(offset: oldText.length),
      ),
      TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: cursor ?? newText.length),
      ),
    );

void main() {
  group('format', () {
    test('010은 입력하는 동안 3-4-4로 나눈다', () {
      expect(PhoneNumberFormatter.format('010'), '010');
      expect(PhoneNumberFormatter.format('0101'), '010-1');
      expect(PhoneNumberFormatter.format('0101234'), '010-1234');
      expect(PhoneNumberFormatter.format('01012345'), '010-1234-5');
      expect(PhoneNumberFormatter.format('01012345678'), '010-1234-5678');
    });

    test('02는 9자리면 2-3-4, 10자리면 2-4-4', () {
      expect(PhoneNumberFormatter.format('02123'), '02-123');
      expect(PhoneNumberFormatter.format('021234567'), '02-123-4567');
      expect(PhoneNumberFormatter.format('0212345678'), '02-1234-5678');
    });

    test('그 밖의 번호는 10자리면 3-3-4, 11자리면 3-4-4', () {
      expect(PhoneNumberFormatter.format('0311234567'), '031-123-4567');
      expect(PhoneNumberFormatter.format('01112345678'), '011-1234-5678');
    });
  });

  group('formatEditUpdate', () {
    test('숫자가 아닌 문자는 버리고 11자리까지만 받는다', () {
      expect(_type('', '010-12ab34').text, '010-1234');
      expect(_type('010-1234-5678', '010-1234-56789').text, '010-1234-5678');
    });

    test('하이픈 바로 뒤에서 지우면 그 앞 숫자를 지운다', () {
      // "010-1234-|5" 에서 지우기를 누르면 하이픈만 빠진 "010-1234|5"가 들어온다.
      final result = _type('010-1234-5', '010-12345', cursor: 8);
      expect(result.text, '010-1235');
      expect(result.selection.baseOffset, 7);
    });

    test('중간에 숫자를 넣어도 커서가 넣은 숫자 바로 뒤에 머문다', () {
      // "010-|1234" 위치(4)에 9를 넣음
      final result = _type('010-1234', '010-91234', cursor: 5);
      expect(result.text, '010-9123-4');
      expect(result.selection.baseOffset, 5);
    });
  });
}
