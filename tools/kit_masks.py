from PIL import Image;import numpy as np,sys
from collections import deque
def hsv(a):
    r,g,b=[a[...,i].astype(float)/255 for i in range(3)];mx=np.maximum(np.maximum(r,g),b);mn=np.minimum(np.minimum(r,g),b);d=mx-mn
    with np.errstate(all='ignore'):
        h=np.where(d==0,0,np.where(mx==r,((g-b)/np.where(d==0,1,d))%6,np.where(mx==g,(b-r)/np.where(d==0,1,d)+2,(r-g)/np.where(d==0,1,d)+4)))*60
        s=np.where(mx>0,d/np.where(mx==0,1,mx),0)
    return h,s,mx
def dil(m,r):
    o=m.copy()
    for dy in range(-r,r+1):
        for dx in range(-r,r+1):
            if dx*dx+dy*dy<=r*r:o|=np.roll(np.roll(m,dy,0),dx,1)
    return o
def ero(m,r):return ~dil(~m,r)
def comps(m):
    H,W=m.shape;lab=np.zeros((H,W),int);n=0;sizes=[0]
    for y,x in zip(*np.where(m)):
        if lab[y,x]:continue
        n+=1;q=deque([(y,x)]);lab[y,x]=n;c=0
        while q:
            cy,cx=q.popleft();c+=1
            for dy,dx in((1,0),(-1,0),(0,1),(0,-1),(1,1),(1,-1),(-1,1),(-1,-1)):
                yy,xx=cy+dy,cx+dx
                if 0<=yy<H and 0<=xx<W and m[yy,xx] and not lab[yy,xx]:lab[yy,xx]=n;q.append((yy,xx))
        sizes.append(c)
    return lab,sizes
def seg(a,R,relax=False):
    h,s,v=hsv(a);al=a[...,3]>0
    seed=al&(h<70)&(((h>=36)&(s>.5)&(v>.5))|((h>=33)&(s>=.7)&(v>=.85)))
    if relax:seed|=al&(h>=30)&(h<70)&(s>=.68)&(v>=.62)
    lab,sz=comps(seed);big=max(sz);keep=[i for i,c in enumerate(sz) if i and c>=big*.25]
    core=np.isin(lab,keep)
    near=dil(core,2);keep2=set(np.unique(lab[near&seed]))-{0};core=np.isin(lab,list(keep2))
    cl=ero(dil(core,R),R)
    warm=al&(h>=12)&(h<70)&(s>.4)&(a[...,:3].astype(int).sum(2)>150)
    shade=warm&(v<.8)&dil(core,4)
    return core|(cl&warm)|shade

import json,base64,io
D='/mnt/project-files/derby-brawl/art/tum/small/'
names=sys.argv[1].split(',');res={};vis=[]
for n in names:
    a=np.asarray(Image.open(D+n+'.png').convert('RGBA'));m1=seg(a,3);frac=m1.sum()/max(1,(a[...,3]>0).sum())
    if frac<.15:
        r1=seg(a,3,True)
        if r1.sum()>m1.sum():m1=r1;print(n,'relaxed')
    r,g,b=[a[...,i].astype(int) for i in range(3)];al=a[...,3]>0
    nv=al&(b>=r+12)&(b>=g+4)&(b>30)&(r<95)&(r+g+b<340)&~m1
    if n=='super':m1[:]=False
    lab,sz=comps(nv);big=max(sz) if len(sz)>1 else 0
    keep=[i for i,c in enumerate(sz) if i and c>=max(6,big*.25)]
    m2=np.isin(lab,keep)
    if m2.sum()<.08*al.sum():
        nv2=al&(b>=r+4)&(b>=g)&(b>22)&(r<80)&(r+g+b<260)&~m1;lab,sz=comps(nv2);big=max(sz) if len(sz)>1 else 0;m2=np.isin(lab,[i for i,c in enumerate(sz) if i and c>=max(6,big*.25)]);print(n,'shorts relaxed')
    # number inside shirt
    m2|=nv&dil(m1,1)
    mk=np.zeros(a.shape,np.uint8);mk[m1,0]=255;mk[m2,1]=255;mk[...,3]=255
    buf=io.BytesIO();Image.fromarray(mk).save(buf,'PNG');res[n]='data:image/png;base64,'+base64.b64encode(buf.getvalue()).decode()
    v=a.copy();v[m1]=[255,0,255,255];v[m2]=[0,255,255,255];vis.append(Image.fromarray(v).resize((a.shape[1]*2,a.shape[0]*2),Image.NEAREST))
json.dump(res,open('/tmp/t/tum_masks.json','w'))
Wd=sum(o.width for o in vis);Hd=max(o.height for o in vis)
c=Image.new('RGBA',(Wd,Hd),(40,120,60,255));x=0
for o in vis:c.alpha_composite(o,(x,Hd-o.height));x+=o.width
c.save('/tmp/t/segall.png');print(c.size)
