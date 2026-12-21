"""Pre-render the 20 kit recolours of the hero frames for the Godot port.
Same maths as kitImg() in web/index.html. Output: godot/assets/kits/<ki>/<frame>.png"""
import os, sys
from PIL import Image
KITS=[None,('#d8121f',None,'#ffffff'),('#7a1438',None,'#ffffff'),('#d7261e','#151515','#151515'),('#e2231a','#ffffff','#151515'),
('#0a57b5','#ffffff','#0a57b5'),('#0b4a9e',None,'#0b4a9e'),('#6db6e6',None,'#ffffff'),('#1b458f','#c4122e','#1b458f'),('#1240a0',None,'#ffffff'),
('#f4f4f4',None,'#151515'),('#f2a01d','#151515','#151515'),('#1652b0',None,'#ffffff'),('#f4f4f4',None,'#f4f4f4'),('#c8102e',None,'#c8102e'),
('#73b4e2',None,'#ffffff'),('#da2a1c',None,'#ffffff'),('#161616','#f2f2f2','#161616'),('#d8121f',None,'#ffffff'),('#e0242b','#ffffff','#151515'),('#f4f4f4',None,'#132257')]
hx=lambda h:(int(h[1:3],16),int(h[3:5],16),int(h[5:7],16))
root=sys.argv[1]
src=os.path.join(root,'tum');msk=os.path.join(root,'tum_mask')
for ki in range(1,len(KITS)):
  sh,st,so=KITS[ki];c1=hx(sh);c2=hx(st) if st else c1;c3=hx(so)
  od=os.path.join(root,'kits',str(ki));os.makedirs(od,exist_ok=True)
  for fn in sorted(os.listdir(src)):
    im=Image.open(os.path.join(src,fn)).convert('RGBA');mk=Image.open(os.path.join(msk,fn)).convert('RGBA')
    w,h=im.size;a=im.load();m=mk.load()
    for y in range(h):
      for x in range(w):
        r,g,b,al=a[x,y]
        if not al: continue
        mr,mg=m[x,y][0],m[x,y][1]
        t=1 if mr>127 else 2 if mg>127 else 0
        if not t: continue
        L=.3*r+.59*g+.11*b
        if t==1: col=c2 if (x//6)&1 else c1; s=min(1.25,L/185)
        else: col=c3; s=min(1.2,.68+L/70*.5)
        lum=col[0]*.3+col[1]*.59+col[2]*.11; dk=.92 if lum>200 else 1
        f=lambda v:int(min(255,max(18,v*s*dk)))
        a[x,y]=(f(col[0]),f(col[1]),f(col[2]),al)
    im.save(os.path.join(od,fn))
print('ok')
