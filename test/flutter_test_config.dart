import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:music_is_life/common/word_filter.dart';
import 'package:music_is_life/presentation/core/themes/app_scale.dart';
import 'package:music_is_life/presentation/core/utils/blocked_words.dart';
import 'package:music_is_life/presentation/core/utils/keep_all.dart';

/// 모든 테스트에 앞서 실행된다.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // 화면 글자를 원래 문장 그대로 find.text로 찾을 수 있게 줄 바꿈 처리를 끈다.
  // (처리 자체는 test/presentation/core/utils/keep_all_test.dart에서 확인한다)
  debugLineBreakingEnabled = false;
  // 화면 크기 비율은 1배로 둔다. (테스트는 아이폰 기준 크기 그대로 검사한다)
  AppScale.configureForTest();
  // 금칙어 목록은 앱과 같은 것을 쓴다. (앱은 main에서 읽는다)
  blockedWords = WordFilter.fromJson(jsonDecode(
          File('assets/moderation/blocked_words.json').readAsStringSync())
      as Map<String, dynamic>);
  await testMain();
}
