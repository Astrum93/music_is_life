import 'package:flutter/foundation.dart';

/// 한국어 문장이 낱말 중간에서 줄 바뀌지 않게 한다. (CSS word-break: keep-all)
///
/// Flutter는 한글을 글자마다 줄을 바꿀 수 있는 곳으로 본다. 그래서 낱말 안의 글자 사이에
/// 보이지 않는 word joiner(U+2060)를 넣어, 띄어쓰기에서만 줄이 바뀌게 한다.
/// 화면에 그리는 글자에만 쓰고, 저장하거나 비교하는 값에는 쓰지 않는다.
String keepAll(String text) {
  if (!debugLineBreakingEnabled) return text;
  return text.splitMapJoin(
    RegExp(r'\s+'),
    onMatch: (m) => m[0]!,
    onNonMatch: (word) => word.split('').join('\u2060'),
  );
}

/// 위젯 테스트에서 화면 글자를 원래 문장 그대로 찾을 수 있게 끄는 스위치.
/// ([keepAll]과 [sentencePerLine] 둘 다)
/// (test/flutter_test_config.dart에서 끈다. 앱에서는 늘 켜져 있다)
@visibleForTesting
bool debugLineBreakingEnabled = true;

/// 문장마다 줄을 바꾼다. (". " "? " "! " 뒤의 띄어쓰기를 줄바꿈으로)
///
/// 토스트처럼 좁은 곳에 여러 문장을 보여 줄 때 쓴다. 한 문장이 너무 길면
/// 문구 안에 직접 줄바꿈(\n)을 넣어 핵심끼리 나눈다.
String sentencePerLine(String text) => !debugLineBreakingEnabled
    ? text
    : text.replaceAllMapped(RegExp(r'([.?!])[ \t]+'), (m) => '${m[1]}\n');
