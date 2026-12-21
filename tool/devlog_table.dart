// docs/DEVLOG.md 위 5개 항목으로 README.md의 개발 일지 표를 만든다.
//
// 사용법 (저장소 루트에서):
//   fvm dart run tool/devlog_table.dart
//
// README의 <!-- DEVLOG:START --> ~ <!-- DEVLOG:END --> 사이만 바꾼다.
// 항목 제목(`## 날짜 · 제목`)을 그대로 옮기므로 표를 손으로 고치지 않는다.
import 'dart:io';

const _devlogPath = 'docs/DEVLOG.md';
const _readmePath = 'README.md';
const _start = '<!-- DEVLOG:START -->';
const _end = '<!-- DEVLOG:END -->';
const _count = 5;

final _heading = RegExp(r'^## (\d{4}-\d{2}-\d{2}) · (.+)$');

void main() {
  final entries = File(_devlogPath)
      .readAsLinesSync()
      .map(_heading.firstMatch)
      .whereType<RegExpMatch>()
      .take(_count)
      .map((m) => '| ${m[1]} | ${m[2]!.trim()} |');

  final table = [
    _start,
    '| 날짜 | 작업 |',
    '|---|---|',
    ...entries,
    '',
    '→ [전체 개발 일지 보기](docs/DEVLOG.md)',
    _end,
  ].join('\n');

  final readme = File(_readmePath).readAsStringSync();
  final from = readme.indexOf(_start);
  final to = readme.indexOf(_end);
  if (from < 0 || to < from) {
    stderr.writeln('$_readmePath에 $_start ~ $_end 표시가 없습니다.');
    exit(1);
  }
  final updated = readme.replaceRange(from, to + _end.length, table);
  if (updated == readme) {
    stdout.writeln('README 개발 일지 표가 이미 최신입니다.');
    return;
  }
  File(_readmePath).writeAsStringSync(updated);
  stdout.writeln('README 개발 일지 표를 DEVLOG 위 $_count개 항목으로 바꿨습니다.');
}
