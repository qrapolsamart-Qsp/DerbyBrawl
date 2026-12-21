from PIL import Image
import numpy as np, json, sys
from scipy import ndimage as nd
D='/mnt/project-files/derby-brawl/art/'
G8=['stance','walk1','walk2','atk','hurt','dive','lie','getup']
SHEETS={
 'g1':('S1-GRUNT',G8,126),'g2':('S2-GRUNT',G8,122),'g3':('S3-GRUNT',G8,124),'g4':('S4-GRUNT',G8,126),
 'b2':('S2-BOSS',['stance','walk','atk','taunt','back','hurt','dive','lie'],146),
 'm2':('S2-MINI',['stance','run','side','atk','taunt','hurt','dive','lie'],134),
 'b3':('S3-BOSS',['stance','walk','wind','atk','taunt','hurt','dive','lie'],146),
 'm3':('S3-MINI',['stance','run','side','atk','taunt','hurt','dive','lie'],138),
 'b4':('S4-BOSS',['stance','walk','taunt','atk','cross','hurt','dive','lie'],144),
}
meta={}
import os
for key,(f,names,TH) in SHEETS.items():
  a=np.asarray(Image.open(D+'raw/'+f+'.jpg').convert('RGB')).astype(int)
  H,W=a.shape[:2];r,g,b=a[...,0],a[...,1],a[...,2]
  bgm=(g-np.maximum(r,b)>70)&(g>150)
  fg=~bgm
  lab,n=nd.label(fg,np.ones((3,3)));sz=nd.sum(fg,lab,range(1,n+1));big=sz.max()
  com=nd.center_of_mass(fg,lab,range(1,n+1));cells=[]
  for i in range(8):
    cx,cy=i%4,i//4
    ids=[j+1 for j in range(n) if sz[j]>=max(big*.006,40) and int(com[j][1]*4//W)==cx and int(com[j][0]*2//H)==cy]
    keep=np.isin(lab,ids);keep=nd.binary_fill_holes(keep)&fg|keep
    ys,xs=np.where(keep);cells.append((0,0,keep,ys.min(),ys.max(),xs.min(),xs.max()))
  s=TH/(cells[0][4]-cells[0][3]+1)
  os.makedirs(D+'foes/'+key,exist_ok=True);meta[key]={'base':{},'anchor':{}}
  for nm,(x0,y0,keep,ya,yb,xa,xb) in zip(names,cells):
    sub=a[y0+ya:y0+yb+1,x0+xa:x0+xb+1].copy();k=keep[ya:yb+1,xa:xb+1]
    sub[...,1]=np.where(k,np.minimum(sub[...,1],np.maximum(sub[...,0],sub[...,2])+8),sub[...,1])
    rgba=np.dstack([np.clip(sub,0,255),k*255]).astype(np.uint8)
    pad=4;im=Image.fromarray(rgba,'RGBA')
    w2,h2=max(1,round(im.width*s)),max(1,round(im.height*s))
    sm=np.asarray(im.resize((w2,h2),Image.LANCZOS)).copy()
    al=sm[...,3]>110;sm[...,3]=al*255
    q=Image.fromarray(sm[...,:3]).quantize(colors=24,method=Image.MEDIANCUT).convert('RGB')
    sm[...,:3]=np.asarray(q);sm[~al]=0
    out=Image.fromarray(sm,'RGBA');out.save(D+f'foes/{key}/{nm}.png')
    ys,xs=np.where(al)
    upright=nm not in('dive','lie')
    if upright:
      top=ys.min();sel=(ys<top+(ys.max()-top)*.55);ax=int(np.median(xs[sel]))
    else: ax=int((xs.min()+xs.max())/2)
    meta[key]['base'][nm]=int(ys.max());meta[key]['anchor'][nm]=ax
  print(key,round(s,3),{n:Image.open(D+f'foes/{key}/{n}.png').size for n in names[:2]})
json.dump(meta,open(D+'foes/meta.json','w'))
