/// 금칙어 검사 (이야기·프로필·채팅·닉네임)
///
/// 단어 목록은 assets/moderation/blocked_words.json에 있다. 단어마다 검사 방법이 다르다.
/// - contains: 글 어디에 있든 막는다.
/// - wordStart: 낱말 첫머리일 때만 막는다. ("다시발매"의 "시발"은 통과)
/// - wholeWord: 따로 떨어진 낱말일 때만 막는다.
/// - initials: 초성. 다른 자음과 이어지지 않을 때만 막는다.
///
/// 글자 사이에 숫자·기호를 끼우거나("시1발") 한 글자씩 띄어 써도("시 발") 찾는다.
/// 이때는 우연히 겹치는 일이 많아("역시.발라드", "다시 발매") 앞뒤 조건을 더 엄격하게 본다.
library;

enum _Match { contains, wordStart, wholeWord, initials }

/// 찾은 금칙어
typedef BlockedWord = ({String word, String category});

class WordFilter {
  WordFilter._(this._rules, this._nicknameRules, this._allow);

  /// blocked_words.json을 읽은 값으로 만든다.
  factory WordFilter.fromJson(Map<String, dynamic> json) {
    final nickname = json['nicknameOnly'] as Map<String, dynamic>;
    return WordFilter._(
      [
        for (final group
            in (json['groups'] as List).cast<Map<String, dynamic>>())
          for (final word in (group['words'] as List).cast<String>())
            _Rule(word, group['category'] as String,
                _Match.values.byName(group['match'] as String)),
      ],
      [
        for (final word in (nickname['words'] as List).cast<String>())
          _Rule(word, nickname['category'] as String, _Match.contains),
      ],
      [
        for (final word in (json['allow'] as List).cast<String>())
          RegExp(RegExp.escape(word)),
      ],
    );
  }

  final List<_Rule> _rules;
  final List<_Rule> _nicknameRules;
  final List<RegExp> _allow;

  /// [text]에서 처음 찾은 금칙어. 없으면 null.
  BlockedWord? find(String text) => _find(text, _rules);

  /// 닉네임은 운영자 사칭도 함께 막는다.
  BlockedWord? findInNickname(String name) =>
      _find(name, _rules) ?? _find(name, _nicknameRules);

  BlockedWord? _find(String text, List<_Rule> rules) {
    final normalized = _normalize(text);
    final allowed = [
      for (final pattern in _allow) ...pattern.allMatches(normalized),
    ];
    for (final rule in rules) {
      for (final match in rule.pattern.allMatches(normalized)) {
        // 예외 단어 안에 통째로 들어 있으면 통과시킨다. ("시발점"의 "시발")
        if (allowed.any((a) => a.start <= match.start && match.end <= a.end)) {
          continue;
        }
        return (word: rule.word, category: rule.category);
      }
    }
    return null;
  }

  /// 소문자로 바꾸고, 전각 문자는 반각으로, 보이지 않는 문자는 없앤다.
  static String _normalize(String text) {
    final buffer = StringBuffer();
    for (final rune in text.toLowerCase().runes) {
      if (_invisible.contains(rune)) continue;
      buffer.writeCharCode(
          rune >= 0xFF01 && rune <= 0xFF5E ? rune - 0xFEE0 : rune);
    }
    return buffer.toString().toLowerCase();
  }

  static const _invisible = {0x00AD, 0x200B, 0x200C, 0x200D, 0x2060, 0xFEFF};
}

class _Rule {
  _Rule(this.word, this.category, _Match match)
      : pattern = _pattern(word, match);

  final String word;
  final String category;
  final RegExp pattern;

  static const _letter = '가-힣a-z0-9';

  /// 글자 사이에 끼운 숫자·기호 (1~2개)
  static const _filler = r'[^가-힣ㄱ-ㅎㅏ-ㅣa-z\s]{1,2}';

  static RegExp _pattern(String word, _Match match) {
    final plain = RegExp.escape(word);
    if (match == _Match.initials) {
      final chars = word.split('').join('[^가-힣ㄱ-ㅎㅏ-ㅣa-z0-9\\s]?');
      return RegExp('(?<![ㄱ-ㅊㅌㅍ])$chars(?![ㄱ-ㅊㅌㅍ])');
    }
    const start = '(?<![$_letter])';
    const end = '(?![$_letter])';
    final chars = word.replaceAll(' ', '').split('').map(RegExp.escape);
    final filled = chars.join('(?:$_filler)?');
    final spaced = chars.join(r'\s+');
    return RegExp(switch (match) {
      _Match.contains => '$plain|$start$filled|$start$spaced$end',
      _Match.wordStart => '$start$filled|$start$spaced$end',
      _ => '$start$filled$end|$start$spaced$end',
    });
  }
}
