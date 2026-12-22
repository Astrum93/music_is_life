// 금칙어 목록이 얼마나 막는지 잰다. 한 줄에 "문장|1"(욕설) 또는 "문장|0"인 파일을 받는다.
// 평가 데이터(2runo/Curse-detection-data, MIT)는 욕설이 많아 저장소에 넣지 않는다.
//
//   fvm dart run tool/moderation/measure.dart <파일> [--show]
import 'dart:convert';
import 'dart:io';

import 'package:music_is_life/common/word_filter.dart';

void main(List<String> args) {
  final filter = WordFilter.fromJson(jsonDecode(
          File('assets/moderation/blocked_words.json').readAsStringSync())
      as Map<String, dynamic>);
  final show = args.contains('--show');
  final total = [0, 0], blocked = [0, 0];
  for (final line in File(args.first).readAsLinesSync()) {
    final label = int.parse(line.substring(line.length - 1));
    final text = line.substring(0, line.length - 2);
    final found = filter.find(text);
    total[label]++;
    if (found != null) blocked[label]++;
    if (show && (found != null) != (label == 1)) {
      stdout.writeln('${label == 1 ? '놓침' : '잘못 막음(${found!.word})'}\t$text');
    }
  }
  String rate(int i) =>
      '${blocked[i]}/${total[i]} (${(blocked[i] * 100 / total[i]).toStringAsFixed(1)}%)';
  stdout.writeln('욕설 문장 중 막음: ${rate(1)}');
  stdout.writeln('멀쩡한 문장 중 잘못 막음: ${rate(0)}');
}
