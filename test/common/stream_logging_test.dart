import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_is_life/common/stream_logging.dart';

void main() {
  late List<String> logged;
  late void Function(String, Object, StackTrace) original;

  setUp(() {
    logged = [];
    original = logStreamError;
    logStreamError = (where, error, _) => logged.add('$where: $error');
  });

  tearDown(() => logStreamError = original);

  test('실패하면 어디서 났는지 기록하고, 오류는 그대로 흘려보낸다', () async {
    final source = StreamController<int>();
    final values = <int>[];
    final errors = <Object>[];
    source.stream
        .logErrors('stories 작성자별')
        .listen(values.add, onError: errors.add);

    source
      ..add(1)
      ..addError(StateError('색인을 만드는 중'))
      ..add(2);
    await source.close();

    expect(values, [1, 2]);
    expect(errors, hasLength(1));
    expect(logged, ['stories 작성자별: Bad state: 색인을 만드는 중']);
  });

  test('실패가 없으면 아무것도 기록하지 않는다', () async {
    await Stream.fromIterable([1, 2, 3]).logErrors('users 프로필').toList();
    expect(logged, isEmpty);
  });
}
