import 'package:flutter_test/flutter_test.dart';
import 'package:music_is_life/presentation/core/utils/keep_all.dart';

void main() {
  setUp(() => debugLineBreakingEnabled = true);
  tearDown(() => debugLineBreakingEnabled = false);

  test('낱말 안의 글자 사이에만 word joiner를 넣고 띄어쓰기는 그대로 둔다', () {
    expect(keepAll('다시 보내 주세요.'), '다\u2060시 보\u2060내 주\u2060세\u2060요\u2060.');
    expect(keepAll('한 줄\n다음 줄'), '한 줄\n다\u2060음 줄');
  });

  test('지우면 원래 문장이 된다', () {
    const s = '메일이 안 오면 스팸함을 확인해 주세요.';
    expect(keepAll(s).replaceAll('\u2060', ''), s);
  });

  test('문장마다 줄을 바꾼다', () {
    expect(sentencePerLine('아직 인증되지 않았어요. 메일의 링크를 먼저 눌러 주세요.'),
        '아직 인증되지 않았어요.\n메일의 링크를 먼저 눌러 주세요.');
    expect(sentencePerLine('정말요? 네! 좋아요.'), '정말요?\n네!\n좋아요.');
    expect(sentencePerLine('버전 2.4.0 이에요.'), '버전 2.4.0 이에요.',
        reason: '띄어쓰기가 없는 점에서는 바꾸지 않는다');
  });
}
