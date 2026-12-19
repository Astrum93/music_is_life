import 'dart:async';

import 'package:music_is_life/presentation/core/utils/keep_all.dart';

/// 모든 테스트에 앞서 실행된다.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  // 화면 글자를 원래 문장 그대로 find.text로 찾을 수 있게 줄 바꿈 처리를 끈다.
  // (처리 자체는 test/presentation/core/utils/keep_all_test.dart에서 확인한다)
  debugLineBreakingEnabled = false;
  await testMain();
}
