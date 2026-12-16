// 앱 안의 이용약관·개인정보처리방침(legal_documents.dart)으로 공개 웹 페이지를 만든다.
//
// 사용법 (저장소 루트에서):
//   fvm dart run tool/legal/build_legal_pages.dart
//
// 결과는 firebase/hosting/에 생기고, Firebase Hosting으로 배포한다.
// firebase.json의 hosting predeploy가 배포 전에 이 스크립트를 먼저 돌리므로,
// 앱 문구를 고치면 배포만 해도 웹 페이지가 같은 내용으로 바뀐다.
import 'dart:io';

import 'package:music_is_life/presentation/settings/legal/legal_documents.dart';

const _outDir = 'firebase/hosting';

void main() {
  Directory(_outDir).createSync(recursive: true);
  _write('terms.html', _page(termsOfService, current: 'terms'));
  _write('privacy.html', _page(privacyPolicy, current: 'privacy'));
  _write('index.html', _index());
  stdout.writeln('$_outDir/ 에 terms.html · privacy.html · index.html을 만들었습니다.');
}

void _write(String name, String html) =>
    File('$_outDir/$name').writeAsStringSync(html);

String _esc(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

/// 본문의 연락처 메일을 누르면 메일 앱이 열리게 한다.
String _text(String s) => _esc(s).replaceAll(legalContactEmail,
    '<a href="mailto:$legalContactEmail">$legalContactEmail</a>');

String _page(LegalDocument doc, {required String current}) {
  final body = StringBuffer();
  for (final section in doc.sections) {
    body.writeln('<section>');
    body.writeln('  <h2>${_esc(section.heading)}</h2>');
    for (final p in section.paragraphs) {
      body.writeln('  <p>${_text(p)}</p>');
    }
    if (section.bullets.isNotEmpty) {
      body.writeln('  <ul>');
      for (final b in section.bullets) {
        body.writeln('    <li>${_text(b)}</li>');
      }
      body.writeln('  </ul>');
    }
    body.writeln('</section>');
  }
  return _layout(
    title: doc.title,
    current: current,
    main: '''
<h1>${_esc(doc.title)}</h1>
<p class="date">시행일 ${_esc(legalEffectiveDate)}</p>
$body''',
  );
}

String _index() => _layout(
      title: '약관 및 정책',
      current: '',
      main: '''
<h1>Music is Life</h1>
<p>인생곡과 짧은 이야기로 쌓아 가는 음악 일기장 SNS</p>
<ul class="links">
  <li><a href="/terms">이용약관</a></li>
  <li><a href="/privacy">개인정보처리방침</a></li>
</ul>
<p class="date">문의: <a href="mailto:$legalContactEmail">$legalContactEmail</a></p>
''',
    );

String _layout(
        {required String title,
        required String current,
        required String main}) =>
    '''<!DOCTYPE html>
<html lang="ko">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${_esc(title)} · Music is Life</title>
<!-- 이 파일은 tool/legal/build_legal_pages.dart가 만든다. 직접 고치지 말고 legal_documents.dart를 고친다. -->
<style>
  :root { color-scheme: light dark; --fg: #111111; --muted: #5C5C66; --bg: #F4F4F5; --card: #FFFFFF; --accent: #6C47FF; }
  @media (prefers-color-scheme: dark) {
    :root { --fg: #F4F4F5; --muted: #A1A1AA; --bg: #111111; --card: #1C1C1F; --accent: #A78BFA; }
  }
  * { box-sizing: border-box; }
  body { margin: 0; background: var(--bg); color: var(--fg);
    font-family: -apple-system, BlinkMacSystemFont, "Apple SD Gothic Neo", "Noto Sans KR", "Malgun Gothic", sans-serif;
    line-height: 1.7; letter-spacing: -0.2px; word-break: keep-all; }
  nav { max-width: 760px; margin: 0 auto; padding: 20px 20px 0; display: flex; gap: 16px; font-size: 14px; }
  nav a { color: var(--muted); text-decoration: none; }
  nav a[aria-current="page"] { color: var(--fg); font-weight: 700; }
  main { max-width: 760px; margin: 16px auto 48px; padding: 28px 24px; background: var(--card); border-radius: 20px; }
  h1 { margin: 0 0 4px; font-size: 26px; letter-spacing: -0.5px; }
  h2 { margin: 28px 0 6px; font-size: 17px; }
  p, li { font-size: 15px; }
  p { margin: 6px 0; }
  ul { margin: 6px 0; padding-left: 20px; }
  .date { color: var(--muted); font-size: 14px; }
  .links li { margin: 8px 0; font-size: 17px; }
  a { color: var(--accent); }
</style>
</head>
<body>
<nav aria-label="문서">
  <a href="/">Music is Life</a>
  <a href="/terms"${current == 'terms' ? ' aria-current="page"' : ''}>이용약관</a>
  <a href="/privacy"${current == 'privacy' ? ' aria-current="page"' : ''}>개인정보처리방침</a>
</nav>
<main>
$main</main>
</body>
</html>
''';
