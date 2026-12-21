import sys
from PIL import Image
import os as _os
ROOT = _os.path.abspath(_os.path.join(_os.path.dirname(__file__), '../../..')) + '/'
S=ROOT+'build/design_mock'
A=ROOT+'build/cmp/'
out=sys.argv[1]; ims=[]
for a in sys.argv[2:]:
    r,_,m=a.partition(':'); m=m or r
    for p in ([A+r+'.png'] if r!='-' else [])+([S+'/out/'+m+'.png'] if m!='-' else []):
        i=Image.open(p).convert('RGB'); i=i.crop((0,0,780,min(i.height,2200))); ims.append(i.resize((468,i.height*468//780),Image.LANCZOS))
W=sum(i.width+12 for i in ims); H=max(i.height for i in ims)
o=Image.new('RGB',(W,H),(255,0,255)); x=0
for i in ims: o.paste(i,(x,0)); x+=i.width+12
o.save(S+'/'+out)
