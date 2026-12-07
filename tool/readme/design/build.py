# 실제 앱 화면 장면(JSON)을 디자인 시안(.dc.html)과 로컬 미리보기(.html)로 만든다.
import json, re, os, sys, html as H
import os as _os
ROOT = _os.path.abspath(_os.path.join(_os.path.dirname(__file__), '../../..')) + '/'

A = ROOT+'build/cmp/'
S = ROOT+'tool/readme/design/'
OUT = ROOT+'build/design_mock/'
MI = json.load(open(S + 'mi.json'))
SYM = json.load(open(S + 'sym.json'))

COVER = {'dawn_drive': 'ca907c0577fa10de6db86c5978faa333', 'forest_room': 'b522575125debd6519fa9f8c0818cc25',
         'morning': '049288db723bb7cd21e108d5057202e9', 'neon_night': '5d417d09fd9a781c5d24807371519127',
         'ocean': '78dae8fc08b47b7acad9c0620e91cc73', 'plum': 'fd8228cb41c01d5acc95de174b8954ea',
         'radio': '56fe84a718b7898ef7b90574166e4ad2', 'rose': '78776a2cc565ca00430752e2f4e8cc65',
         'sage': '602f0f051f2399551ddaa534ab463a65', 'terracotta': '7349715632008e7526bfbec2581f731e',
         'record_badge_1_black': '3c43f2f2c1978a1d27eff5b706e1c52c', 'record_badge_2_silver': '638aa37ce1f399cf0ab144952aab0ed6',
         'record_badge_3_navy_gold': 'aacf57aa8e824ababf774a8d6076d23c', 'record_badge_4_aurora': 'a0bb19909577ddd5bf59b59f31c9debc'}

IC = {'back': 'f570', 'close': 'f647', 'search': 'f013d', 'settings': 'f36e', 'add': 'f537', 'more': 'f8d9',
      'help': 'f7e4', 'check': 'f636', 'chevron': 'f63b'}


def f(v):
    v = round(v, 2)
    return str(int(v)) if v == int(v) else str(v)


def src(u):
    stem = re.sub(r'[?#].*', '', u).split('/')[-1].rsplit('.', 1)[0]
    if stem in COVER:
        return '/_blob/' + COVER[stem]
    raise SystemExit('unknown image ' + u)


def pos(r, ox, oy, size=True):
    l, t, w, h = r
    s = f'position:absolute;left:{f(l - ox)}px;top:{f(t - oy)}px;'
    if size:
        s += f'width:{f(w)}px;height:{f(h)}px;'
    return s


def render(n, ox, oy):
    k = n['k']
    c = n.get('c') if isinstance(n.get('c'), list) else []
    if k == 'box':
        return f'<div style="{pos(n["r"], ox, oy)}{n["s"]}"></div>'
    if k == 'clip':
        l, t = n['r'][0], n['r'][1]
        ov = 'overflow-x:auto;overflow-y:hidden;scrollbar-width:none;' if n.get('scroll') else 'overflow:hidden;'
        return f'<div style="{pos(n["r"], ox, oy)}{ov}{n["s"]}">' + ''.join(render(x, l, t) for x in c) + '</div>'
    if k == 'fx':
        if n.get('r'):
            l, t = n['r'][0], n['r'][1]
            return f'<div style="{pos(n["r"], ox, oy)}{n["s"]}">' + ''.join(render(x, l, t) for x in c) + '</div>'
        return f'<div style="position:absolute;left:0;top:0;width:0;height:0;{n["s"]}">' + ''.join(render(x, ox, oy) for x in c) + '</div>'
    if k == 'xf':
        m = ','.join(f(v) if abs(v) > 1e-6 else '0' for v in n['m'])
        return (f'<div style="position:absolute;left:{f(-ox)}px;top:{f(-oy)}px;width:0;height:0;transform-origin:0 0;transform:matrix3d({m})">'
                + ''.join(render(x, 0, 0) for x in c) + '</div>')
    if k == 'bd':
        return f'<div style="position:absolute;inset:0;{n["s"]}"></div>'
    if k == 'text':
        l, t, w, h = n['r']
        s = f'position:absolute;left:{f(l - ox)}px;top:{f(t - oy)}px;' + (f'width:{f(w)}px;' if w else '')
        return f'<div style="{s}{n["s"]}">{n["h"]}</div>'
    if k == 'img':
        fit = n.get('fit', 'cover')
        op = f'opacity:{n["op"]};' if 'op' in n else ''
        return f'<img src="{src(n["src"])}" alt="" style="{pos(n["r"], ox, oy)}display:block;object-fit:{fit};{op}">'
    if k == 'icon':
        d = SYM.get(n['cp']) if n['fam'] == 'sym' else MI.get(n['cp'])
        if d is None:
            print('missing icon', n['cp'], file=sys.stderr)
            return ''
        return (f'<svg aria-hidden="true" viewBox="0 0 24 24" style="{pos(n["r"], ox, oy)}" fill="{n["c"]}">'
                f'<path d="{d}"></path></svg>')
    if k == 'spec':
        l, t, w, h = n['r']
        cols = n['colors']
        if not cols:
            return f'<div style="{pos(n["r"], ox, oy)}background:{n["empty"]}"></div>'
        st = w / len(cols)
        parts = []
        i = 0
        while i < len(cols):
            j = i
            while j + 1 < len(cols) and cols[j + 1] == cols[i]:
                j += 1
            x = i * st
            wd = (j - i + 1) * st + (0 if j == len(cols) - 1 else 0.5)
            parts.append(f'<rect x="{f(x)}" width="{f(wd)}" height="{f(h)}" fill="{cols[i]}"></rect>')
            i = j + 1
        return (f'<svg aria-hidden="true" viewBox="0 0 {f(w)} {f(h)}" preserveAspectRatio="none" shape-rendering="crispEdges" '
                f'style="{pos(n["r"], ox, oy)}">' + ''.join(parts) + '</svg>')
    if k == 'svg':
        l, t, w, h = n['r']
        a = f'fill="{n["fill"]}"' if n.get('fill') and n['fill'] != 'none' else 'fill="none"'
        if n.get('stroke'):
            a += f' stroke="{n["stroke"]}" stroke-width="{n["sw"]}" stroke-linecap="{n.get("cap", "butt")}"'
        return (f'<svg aria-hidden="true" viewBox="{f(l)} {f(t)} {f(w)} {f(h)}" style="{pos(n["r"], ox, oy)}overflow:visible">'
                f'<path d="{n["d"]}" {a}></path></svg>')
    if k == 'g':
        return ''.join(render(x, ox, oy) for x in c)
    raise SystemExit('unknown node ' + k)


def load(name):
    return json.load(open(A + name + '.json'))


def overlaps(r, q):
    return r[0] < q[0] + q[2] and r[0] + r[2] > q[0] and r[1] < q[1] + q[3] and r[1] + r[3] > q[1]


def cull(n, region):
    """region과 겹치는 것만 남긴다 (좌표가 같은 공간인 노드만 걸러 낸다)."""
    c = n.get('c') if isinstance(n.get('c'), list) else None
    if n['k'] in ('xf', 'bd'):
        return n
    if c is not None:
        kids = [x for x in (cull(y, region) for y in c) if x is not None]
        if n.get('r') and not overlaps(n['r'], region):
            return None
        if not kids and n['k'] != 'clip':
            return None
        return {**n, 'c': kids}
    if n.get('r') and not overlaps(n['r'], region):
        return None
    return n


def find_tap(scene, label, nth=0):
    """label이 들어 있는 눌리는 곳 중 가장 작은 것."""
    if label.startswith('rect:'):
        return [float(x) for x in label[5:].split(',')]
    hits = []
    for t in scene['taps']:
        if t.get('xf'):
            continue
        ls = t['l']
        if label.startswith('icon:'):
            ok = any(x == 'icon:' + IC.get(label[5:], label[5:]) for x in ls)
        else:
            ok = any(x == label for x in ls)
        if ok:
            hits.append(t)
    if not hits:
        raise SystemExit(f'tap not found: {label}')
    hits.sort(key=lambda t: t['r'][2] * t['r'][3])
    # 같은 크기면 위에서부터
    small = [h for h in hits if h['r'][2] * h['r'][3] == hits[0]['r'][2] * hits[0]['r'][3]]
    small.sort(key=lambda t: (t['r'][1], t['r'][0]))
    return small[min(nth, len(small) - 1)]['r'] if nth < len(small) else hits[min(nth, len(hits) - 1)]['r']


NAMES = {'back': '뒤로', 'close': '닫기', 'search': '검색', 'settings': '설정', 'add': '새 채팅방', 'more': '더보기 메뉴', 'check': '완료'}


def hit(r, attrs, label):
    if label.startswith('icon:'):
        label = NAMES.get(label[5:], label[5:])
    if label.startswith('rect:'):
        label = '완료'
    return (f'<{attrs[0]} {attrs[1]} aria-label="{H.escape(label)}" style="position:absolute;left:{f(r[0])}px;top:{f(r[1])}px;'
            f'width:{f(r[2])}px;height:{f(r[3])}px;display:block;padding:0;border:0;background:transparent;cursor:pointer;z-index:5"></{attrs[0]}>')


HEAD = '''<!doctype html>
<html lang="ko">
<head>
<meta charset="utf-8">
<title>{title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Bricolage+Grotesque:opsz,wght@12..96,200..800&amp;display=swap">
<style>
@font-face{{font-family:'Pretendard';font-weight:400;font-display:swap;src:url(/_blob/425a7324dda0f3a99f8b9a9baf08bb67) format('woff2')}}
@font-face{{font-family:'Pretendard';font-weight:500;font-display:swap;src:url(/_blob/2c9da0c870b00fceba893f8058f64bc4) format('woff2')}}
@font-face{{font-family:'Pretendard';font-weight:700;font-display:swap;src:url(/_blob/fdb3c208036017d73d8b1c360246876a) format('woff2')}}
@font-face{{font-family:'Pretendard';font-weight:800;font-display:swap;src:url(/_blob/bf8d34a1c1e75ecfd861055db4eac2bf) format('woff2')}}
body{{margin:0}}
</style>
</helmet>
<!-- 실제 앱 화면(tool/readme 렌더)에서 만든 시안. 위치·크기·색·글자는 앱과 같다. -->
<div style="width:{w}px;height:{h}px;position:relative;overflow:hidden;background:#F4F4F5;font-family:'Pretendard',sans-serif;-webkit-font-smoothing:antialiased">
'''

ACCENT_PROP = '"accent":{"editor":"color","default":"#6C47FF","options":["#6C47FF","#FF3366","#0A84FF","#00A383"]}'


def build(board, cfg):
    base = load(cfg['base'])
    w, h = base['size']
    title = cfg['title']
    accent = cfg.get('accent', False)
    states = cfg.get('states', [cfg['base']])
    scenes = [load(s) for s in states]
    body = []
    vals = []      # renderVals 안의 JS 줄
    state_init = {}
    props = {}
    # 전체 화면 상태
    multi = len(states) > 1
    if multi:
        state_init['s'] = 0
        prop = cfg.get('prop')
        for i, sc in enumerate(scenes):
            inner = render(sc['root'], 0, 0)
            for (frm, label, to, *nth) in cfg.get('trans', []):
                if frm == i:
                    inner += hit(find_tap(sc, label, nth[0] if nth else 0), ('button', f'type="button" onClick="{{{{go{to}}}}}"'), label)
            for label, href, *nth in cfg.get('links', []):
                try:
                    inner += hit(find_tap(sc, label, nth[0] if nth else 0), ('a', f'href="{href}.dc.html"'), label)
                except SystemExit:
                    pass
            body.append(f'<sc-if value="{{{{s{i}}}}}" hint-placeholder-val="{{{{ {"true" if i == 0 else "false"} }}}}">{inner}</sc-if>')
        if prop:
            name, kind, opts = prop['name'], prop['kind'], prop['options']
            if kind == 'enum':
                props[name] = '{"editor":"enum","default":%s,"options":%s}' % (json.dumps(opts[0], ensure_ascii=False), json.dumps(opts, ensure_ascii=False))
                vals.append(f"const cur = Math.max(0, {json.dumps(opts, ensure_ascii=False)}.indexOf(this.props.{name} ?? {json.dumps(opts[0], ensure_ascii=False)}));")
            else:
                props[name] = '{"editor":"boolean","default":%s}' % ('true' if prop['default'] else 'false')
                vals.append(f"const cur = (this.props.{name} ?? {'true' if prop['default'] else 'false'}) ? {opts[1]} : {opts[0]};")
        else:
            vals.append('const cur = this.state.s;')
        for i in range(len(states)):
            vals.append(f'v.s{i} = cur === {i}; v.go{i} = () => this.setState({{ s: {i} }});')
    else:
        inner = render(base['root'], 0, 0)
        body.append(inner)
    # 부분 토글 (같은 자리만 다른 상태로)
    for gi, tg in enumerate(cfg.get('toggles', [])):
        alt = load(tg['alt'])
        for ri, lab in enumerate(tg['labels']):
            label, nth = lab if isinstance(lab, tuple) else (lab, 0)
            r = find_tap(base, label, nth)
            if 'pad' in tg:
                r = [r[0] - tg['pad'], r[1] - tg['pad'], r[2] + 2 * tg['pad'], r[3] + 2 * tg['pad']]
            part = cull(alt['root'], r)
            key = f't{gi}_{ri}'
            state_init[key] = False
            inner = render(part, r[0], r[1]) if part else ''
            body.append(f'<sc-if value="{{{{{key}}}}}" hint-placeholder-val="{{{{ false }}}}"><div style="position:absolute;left:{f(r[0])}px;top:{f(r[1])}px;width:{f(r[2])}px;height:{f(r[3])}px;overflow:hidden">'
                        + inner + '</div></sc-if>')
            body.append(hit(r, ('button', f'type="button" onClick="{{{{flip{key}}}}}"'), label))
            vals.append(f'v.flip{key} = () => this.setState({{ {key}: !this.state.{key} }});')
        if 'count' in tg:
            txt, tmpl, base_on = tg['count']
            on = ' + '.join(f'((this.state.t{gi}_{i} ? 1 : 0) ^ {1 if b else 0})' for i, b in enumerate(base_on))
            vals.append(f'v.count{gi} = {json.dumps(tmpl, ensure_ascii=False)}.replace("N", String({on}));')
            body = [b.replace(f'>{H.escape(txt, quote=False)}<', f'>{{{{count{gi}}}}}<') for b in body]
    # 슬라이드 (한 자리에서 여러 상태를 차례로)
    if 'slides' in cfg:
        sl = cfg['slides']
        r = sl['region']
        state_init['slide'] = 0
        for i, nm in enumerate(sl['names']):
            if i == 0:
                continue
            part = cull(load(nm)['root'], r)
            body.append(f'<sc-if value="{{{{slide{i}}}}}" hint-placeholder-val="{{{{ false }}}}"><div style="position:absolute;left:{f(r[0])}px;top:{f(r[1])}px;width:{f(r[2])}px;height:{f(r[3])}px;overflow:hidden">'
                        + render(part, r[0], r[1]) + '</div></sc-if>')
            vals.append(f'v.slide{i} = this.state.slide === {i};')
        n = len(sl['names'])
        body.append(hit(r, ('button', 'type="button" onClick="{{nextSlide}}"'), '다음 미리보기'))
        vals.append(f'v.nextSlide = () => this.setState({{ slide: (this.state.slide + 1) % {n} }});')
    # 화면 이동
    if not multi:
        for label, href, *nth in cfg.get('links', []):
            try:
                body.append(hit(find_tap(base, label, nth[0] if nth else 0), ('a', f'href="{href}.dc.html"'), label))
            except SystemExit as e:
                print(board, e, file=sys.stderr)
    out = ''.join(body)
    if accent:
        out = out.replace('#6c47ff', '{{accent}}').replace('#5a35f0', '{{accentText}}')
        props['accent'] = None
        vals.insert(0, "v.accent = this.props.accent ?? '#6C47FF'; v.accentText = { '#6C47FF': '#5A35F0', '#FF3366': '#D6194A', '#0A84FF': '#0066CC', '#00A383': '#00785F' }[v.accent] || '#111111';")
    pj = ','.join((ACCENT_PROP if k == 'accent' else f'"{k}":{v}') for k, v in props.items())
    pj = (pj + ',' if pj else '') + f'"$preview":{{"width":{f(w)},"height":{f(h)}}}'
    ctor = ''
    if state_init:
        ctor = f'''  constructor(props) {{
    super(props);
    this.state = {json.dumps(state_init)};
  }}
'''
    script = f'''<script type="text/x-dc" data-dc-script data-props='{{{pj}}}'>
class Component extends DCLogic {{
{ctor}  renderVals() {{
    const v = {{}};
    {chr(10).join('    ' + x for x in vals).strip()}
    return v;
  }}
}}
</script>'''
    doc = HEAD.format(title=title, w=f(w), h=f(h)) + out + '\n</div>\n</x-dc>\n' + script + '\n</body>\n</html>\n'
    open(OUT + board + '.dc.html', 'w').write(doc)
    # 로컬 미리보기: 기본 상태만, 템플릿 값을 채워서
    prev = HEAD.format(title=title, w=f(w), h=f(h)).replace('<script src="./support.js"></script>', '').replace('<x-dc>', '').replace('<helmet>', '').replace('</helmet>', '')
    first = render(scenes[0]['root'], 0, 0) if multi else render(base['root'], 0, 0)
    open(OUT + 'prev/' + board + '.html', 'w').write(prev + first + '</div></body></html>')
    return len(doc)


exec(open(S + 'config.py').read())

if __name__ == '__main__':
    os.makedirs(OUT + 'prev', exist_ok=True)
    only = sys.argv[1:]
    for board, cfg in CONFIG.items():
        if only and board not in only:
            continue
        print(board, build(board, cfg) // 1024, 'KB')
