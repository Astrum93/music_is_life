import http.server,sys,functools,os
import os as _os
ROOT = _os.path.abspath(_os.path.join(_os.path.dirname(__file__), '../../..')) + '/'
R=ROOT+''
M={'425a7324dda0f3a99f8b9a9baf08bb67':'assets/fonts/Pretendard-Regular.otf','2c9da0c870b00fceba893f8058f64bc4':'assets/fonts/Pretendard-Medium.otf','fdb3c208036017d73d8b1c360246876a':'assets/fonts/Pretendard-Bold.otf','bf8d34a1c1e75ecfd861055db4eac2bf':'assets/fonts/Pretendard-ExtraBold.otf',
'ca907c0577fa10de6db86c5978faa333':'tool/readme/covers/dawn_drive.jpg','b522575125debd6519fa9f8c0818cc25':'tool/readme/covers/forest_room.jpg','049288db723bb7cd21e108d5057202e9':'tool/readme/covers/morning.jpg','5d417d09fd9a781c5d24807371519127':'tool/readme/covers/neon_night.jpg','78dae8fc08b47b7acad9c0620e91cc73':'tool/readme/covers/ocean.jpg','fd8228cb41c01d5acc95de174b8954ea':'tool/readme/covers/plum.jpg','56fe84a718b7898ef7b90574166e4ad2':'tool/readme/covers/radio.jpg','78776a2cc565ca00430752e2f4e8cc65':'tool/readme/covers/rose.jpg','602f0f051f2399551ddaa534ab463a65':'tool/readme/covers/sage.jpg','7349715632008e7526bfbec2581f731e':'tool/readme/covers/terracotta.jpg',
'3c43f2f2c1978a1d27eff5b706e1c52c':'assets/badges/record_badge_1_black.svg','638aa37ce1f399cf0ab144952aab0ed6':'assets/badges/record_badge_2_silver.svg','aacf57aa8e824ababf774a8d6076d23c':'assets/badges/record_badge_3_navy_gold.svg','a0bb19909577ddd5bf59b59f31c9debc':'assets/badges/record_badge_4_aurora.svg'}
class H(http.server.SimpleHTTPRequestHandler):
    def do_GET(s):
        if s.path.startswith('/_blob/'):
            p=R+M[s.path[7:]]; b=open(p,'rb').read()
            s.send_response(200); s.send_header('Content-Type','image/svg+xml' if p.endswith('svg') else 'image/jpeg' if p.endswith('jpg') else 'font/otf'); s.end_headers(); s.wfile.write(b); return
        return super().do_GET()
    def log_message(s,*a): pass
http.server.ThreadingHTTPServer(('127.0.0.1',8931),functools.partial(H,directory=sys.argv[1])).serve_forever()
