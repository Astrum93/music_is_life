# dc.html의 sc-if 중 고른 키만 켜서 로컬 미리보기 html로 만든다.
import re, sys
import os as _os
ROOT = _os.path.abspath(_os.path.join(_os.path.dirname(__file__), '../../..')) + '/'
S=ROOT+'build/design_mock/'
name, out, *on = sys.argv[1:]
d = open(S + name + '.dc.html').read()
body = d[d.index('<!-- 실제'):d.index('</x-dc>')]
def rep(m):
    return m.group(2) if m.group(1) in on else ''
# 중첩 없는 sc-if만 쓰므로 단순 치환
body = re.sub(r'<sc-if value="\{\{(\w+)\}\}"[^>]*>(.*?)</sc-if>', rep, body, flags=re.S)
body = body.replace('{{accent}}', '#6C47FF').replace('{{accentText}}', '#5A35F0')
body = re.sub(r'\{\{count\d+\}\}', 'N명 선택', body)
head = d[:d.index('<!-- 실제')].replace('<script src="./support.js"></script>', '').replace('<x-dc>', '').replace('<helmet>', '').replace('</helmet>', '')
open(S + 'prev/' + out + '.html', 'w').write(head + body + '</body></html>')
