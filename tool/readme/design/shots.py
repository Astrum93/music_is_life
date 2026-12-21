import subprocess, json, sys, time, shutil
import os as _os
ROOT = _os.path.abspath(_os.path.join(_os.path.dirname(__file__), '../../..')) + '/'
S=ROOT+'tool/readme/design'
exec(open(S+'/config.py').read())
for k in ['Main','CreateChat','GenreSheet','Search','EditProfile']: CONFIG[k+'_v']={'base':k}
names=sys.argv[1:] or list(CONFIG)
srv=subprocess.Popen(['python3','-I',S+'/srv.py',ROOT+'build/design_mock/prev']); time.sleep(0.7)
try:
  for n in names:
    c=CONFIG[n]; sc=c.get('states',[c['base']])[0]
    h=int(json.load(open(ROOT+'build/cmp/'+sc+'.json'))['size'][1])
    r=subprocess.run(['/Applications/Google Chrome.app/Contents/MacOS/Google Chrome','--headless','--disable-gpu','--hide-scrollbars','--force-device-scale-factor=2',f'--window-size=390,{h}','--virtual-time-budget=5000',f'--user-data-dir={ROOT}build/design_mock/chr-{n}',f'--screenshot={ROOT}build/design_mock/out/{n}.png',f'http://127.0.0.1:8931/{n}.html'],capture_output=True,text=True)
    shutil.rmtree(ROOT+f'build/design_mock/chr-{n}',ignore_errors=True)
    if 'bytes written' not in r.stdout+r.stderr: print('FAIL',n)
finally: srv.kill()
