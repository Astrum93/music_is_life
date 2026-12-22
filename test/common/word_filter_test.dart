import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_is_life/common/word_filter.dart';

void main() {
  final json = jsonDecode(
          File('assets/moderation/blocked_words.json').readAsStringSync())
      as Map<String, dynamic>;
  final filter = WordFilter.fromJson(json);

  group('막아야 하는 글', () {
    for (final text in [
      '시발', '아 시발 진짜', '아시발', '씨발놈아', '이 병신아', '지랄하네', '개새끼', '이 새끼가',
      // 숫자·기호·띄어쓰기를 끼운 변형
      '시1발', '시.발', '씨@발', '병1신', '병-신아', '시 발', '아 씨 발', '개 새 끼',
      // 초성, 영타, 전각, 보이지 않는 문자
      'ㅅㅂ', '아ㅅㅂ', 'ㅅㅂㅋㅋ', 'ㅅ.ㅂ', 'ㅂㅅ같은', 'tlqkf', 'ＣＵＮＴ', '시\u200B발',
      'c.u.n.t',
      // 혐오, 성적 표현
      '짱깨', '맘충', '틀딱들', '조건만남 구해요',
    ]) {
      test(text, () => expect(filter.find(text), isNotNull));
    }
  });

  group('통과해야 하는 글', () {
    for (final text in [
      // 금칙어가 우연히 들어 있는 말
      '다시 발매된 앨범', '다시발매', '역시.발라드가 최고', '또 다시, 발라드', '9시 발 기차', '오늘 7시-발매',
      '시발점이 된 노래', '시발역에서 들은 곡', '날씨발표', '아저씨발라드', '택시팔로우',
      '전염병이 돌던 해', '질병신고', '한남충전소', '맘충전', '창년도', '3조까지 모여',
      '너를 보지 못했다', '잠을 자지 않고 들었다', '가사를 곱씹다', '오징어를 씹으며',
      '새끼손가락 걸고 약속', '새끼 고양이와 들은 노래', '어미와 새끼들', '걸레질하며 듣는 노래',
      'badminton', 'Scunthorpe', '섹스 피스톨즈', '5개년 계획', '이년 전 겨울',
      // 초성 놀이와 웃음
      'ㅋㅋㅋㅋ', 'ㅎㅎ', 'ㅠㅠ', 'ㄱㅅㅂㄴ',
      // 힘든 마음과 감탄은 막지 않는다
      '죽고 싶다', '미친 듯이 들은 노래', '미쳤다 이 노래', 'Fuck You를 들었다', '존나 좋다', '너무 화가 났다',
      '',
    ]) {
      test(text.isEmpty ? '(빈 글)' : text,
          () => expect(filter.find(text), isNull));
    }
  });

  test('예외 단어가 있어도 다른 자리의 금칙어는 막는다', () {
    expect(filter.find('시발점에서 시발'), isNotNull);
  });

  test('찾은 단어의 종류를 알려 준다', () {
    expect(filter.find('조건만남')?.category, 'sexual');
    expect(filter.find('시1발'), (word: '시발', category: 'abuse'));
  });

  group('닉네임', () {
    test('운영자 사칭은 닉네임에서만 막는다', () {
      for (final name in ['운영자', '뮤직이즈라이프', 'Admin01', 'MusicIsLife']) {
        expect(filter.findInNickname(name)?.category, 'impersonation',
            reason: name);
        expect(filter.find(name), isNull, reason: name);
      }
    });

    test('욕설은 막고 평범한 이름은 통과시킨다', () {
      expect(filter.findInNickname('시1발'), isNotNull);
      for (final name in ['badminton', '노래하는고래', '보지못한별']) {
        expect(filter.findInNickname(name), isNull, reason: name);
      }
    });
  });

  test('목록에 겹치는 단어가 없다', () {
    final words = [
      for (final group in json['groups'] as List) ...group['words'] as List,
    ];
    expect(words.toSet().length, words.length);
  });
}
