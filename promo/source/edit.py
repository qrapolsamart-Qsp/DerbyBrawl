import sys,subprocess,numpy as np,os
from PIL import Image,ImageDraw,ImageFont,ImageFilter,ImageEnhance
V=sys.argv[1]=='v'; STILL=[float(x) for x in sys.argv[2].split(',')] if len(sys.argv)>2 and sys.argv[2]!='all' else None
W,H=(1080,1920) if V else (1920,1080)
FPS=60;BAR=240/132;R='/tmp/promo/raw/'
F='/tmp/promo/gd/assets/fonts/Kanit-%s.ttf'
# scene, first raw frame, frames, crop centre x start->end (vertical, in 1920 space), letterboxed scene
B=lambda b:round(b*BAR*FPS)
SEG=[]
def bars(b0,b1,parts):
    tot=B(b1)-B(b0);used=0
    for i,p in enumerate(parts):
        n=p[2] if i<len(parts)-1 else tot-used
        used+=n;SEG.append((p[0],p[1],n,p[3],p[4],len(p)>5))
exec(open('/tmp/promo/cuts.py').read())
TOTAL=round((16*BAR+1.6)*FPS)
font=lambda s,w='ExtraBold':ImageFont.truetype(F%w,s,layout_engine=ImageFont.Layout.RAQM)
YEL=(255,210,63);WH=(255,255,255)
def text(lines,size,stroke=None,align='c',maxw=None,small=None):
    """lines: list of lists of (text,colour)"""
    stroke=stroke or max(6,size//10)
    while True:
        f=font(size);w=[sum(f.getlength(t) for t,_ in l) for l in lines]
        if not maxw or max(w)<=maxw: break
        size-=2
    lh=int(size*1.28);P=stroke*2+10
    im=Image.new('RGBA',(int(max(w))+P*2,lh*len(lines)+P*2+int(size*.25)),(0,0,0,0))
    sh=Image.new('RGBA',im.size,(0,0,0,0));d=ImageDraw.Draw(im);ds=ImageDraw.Draw(sh)
    for pas in (0,1):
        for i,l in enumerate(lines):
            x=P if align=='l' else (im.width-w[i])/2;y=P+i*lh
            for t,c in l:
                if pas==0:
                    ds.text((x,y+size*.07),t,font=f,fill=(0,0,0,170),stroke_width=stroke,stroke_fill=(0,0,0,170))
                    d.text((x,y),t,font=f,fill=(16,12,20,255),stroke_width=stroke,stroke_fill=(16,12,20,255))
                else: d.text((x,y),t,font=f,fill=c+(255,))
                x+=f.getlength(t)
    return Image.alpha_composite(sh.filter(ImageFilter.GaussianBlur(5)),im)
def mk(s):  # *word* is yellow, / is a new line
    out=[]
    for l in s.split('/'):
        r=[];y=False
        for p in l.split('*'):
            if p: r.append((p,YEL if y else WH))
            y=not y
        out.append(r)
    return out
CX,CY=(510,312) if V else (960,935)
CAP=[]
for b0,b1,sv,sh_ in CAPS:
    im=text(mk(sv if V else sh_),(98 if V else 92) if b0<2 else (88 if V else 78),maxw=860 if V else 1700)
    CAP.append((B(b0),B(b1),im))
def pop(im,k):
    q={0:.72,1:.9,2:1.06,3:1.1,4:1.06,5:1.02}.get(k,1.0)
    return im if q==1 else im.resize((int(im.width*q),int(im.height*q)),Image.BILINEAR)
def put(fr,im,cx,cy,k=99,a=1.0,left=False):
    im=pop(im,k)
    if a<1: im=im.copy();im.putalpha(im.getchannel('A').point(lambda v:int(v*a)))
    fr.paste(im,(int(cx if left else cx-im.width/2),int(cy-im.height/2)),im)
def reader(sc,f0,n):
    return subprocess.Popen(['ffmpeg','-v','error','-ss','%.5f'%(f0/60+.002 if f0 else 0),'-i',R+sc+'.avi','-frames:v',str(n),'-f','rawvideo','-pix_fmt','rgb24','-'],stdout=subprocess.PIPE,stderr=subprocess.DEVNULL,bufsize=1<<24)
PY,PH=448,1212
vg=None
def vertical(src,cx,box):
    y0,y1=(100,980) if box else (0,1080)
    w=(y1-y0)*1080/PH
    x=min(max(cx-w/2,0),1920-w)
    pic=src.resize((1080,PH),Image.BICUBIC,box=(x,y0,x+w,y1))
    bg=src.resize((54,96),Image.BOX,box=(x,y0,x+w,y1)).filter(ImageFilter.GaussianBlur(5)).resize((1080,1920),Image.BICUBIC).point(lambda v:int(v*.33))
    bg.paste(pic,(0,PY));d=ImageDraw.Draw(bg)
    d.rectangle((0,PY-6,1080,PY-1),fill=YEL);d.rectangle((0,PY+PH,1080,PY+PH+5),fill=YEL)
    return bg
# end card
E0=B(14)
logo=text(mk('*ดาร์บี้*บรอว์ล'),190 if V else 185,stroke=16,maxw=880 if V else 1010)
sub=text(mk('เกมต่อยระบายแค้นของแฟนบอล/*ฝีมือคนไทย* กำลังทำอยู่'),60 if V else 56,maxw=880 if V else 980,align='c' if V else 'l')
q=text(mk('ทีมคุณทำหัวร้อนสุด/*นัดไหน? เมนต์มา!*'),84 if V else 70,maxw=880 if V else 980,align='c' if V else 'l')
fol=text(mk('กดติดตามไว้ดูความคืบหน้า'),50 if V else 44,align='c' if V else 'l',maxw=880)
dis=text([[('เกมล้อเลียน ไม่เกี่ยวข้องกับสโมสรหรือลีกใด',(215,215,215))]],34 if V else 28,stroke=3)
def endcard(src,k):
    if V:
        g=src.resize((1080,1920),Image.BICUBIC,box=(1130+k*.05,0,1130+k*.05+607.5,1080)) if False else None
        art=src.crop((1080,0,1840,1080)).resize((1140,1620),Image.BICUBIC)
        fr=src.resize((54,96),Image.BOX,box=(200,0,800,1080)).filter(ImageFilter.GaussianBlur(4)).resize((1080,1920),Image.BICUBIC)
        fr.paste(art,(-30,330));sh=SHADE;fr.paste(Image.new('RGB',fr.size,(8,6,12)),(0,0),sh)
        put(fr,logo,510,330,k)
        if k>=B(.5): put(fr,sub,520,545,k-B(.5))
        if k>=B(1): put(fr,q,510,1290,k-B(1));
        if k>=B(1.5): put(fr,fol,510,1470,k-B(1.5))
        put(fr,dis,510,1535)
    else:
        fr=src.copy();fr.paste(Image.new('RGB',fr.size,(8,6,12)),(0,0),SHADE)
        put(fr,logo,60,230,k,left=True)
        if k>=B(.5): put(fr,sub,80,450,k-B(.5),left=True)
        if k>=B(1): put(fr,q,80,680,k-B(1),left=True)
        if k>=B(1.5): put(fr,fol,80,850,k-B(1.5),left=True)
        put(fr,dis,80,1010,left=True)
    return fr
if V:
    a=np.zeros((1920,1),np.float32);y=np.arange(1920)
    a[:,0]=np.clip((760-y)/500,0,1)*200+np.clip((y-1050)/250,0,1)*215
    SHADE=Image.fromarray(np.repeat(np.clip(a,0,235).astype(np.uint8),1080,1))
else:
    x=np.arange(1920);SHADE=Image.fromarray(np.repeat((np.clip((1250-x)/500,0,1)*130).astype(np.uint8)[None],1080,0))
def compose(src,g,seg,k):
    if g>=E0: fr=endcard(src,g-E0)
    else:
        sc,f0,n,c0,c1,box=seg
        t=k/max(1,n-1);t=t*t*(3-2*t)
        if V: fr=vertical(src,c0+(c1-c0)*t,box)
        else:
            fr=src.copy()
        for a,b,im in CAP:
            if a<=g<b: put(fr,im,CX,CY if V or not box else 1028,g-a if a else 99)
    if g>TOTAL-24: fr=ImageEnhance.Brightness(fr).enhance(max(0,(TOTAL-g)/24))
    return fr
rows=[];g=0
for s in SEG: rows.append((g,s));g+=s[2]
SEG.append(('title-4',40,TOTAL-g,960,960,False));rows.append((g,SEG[-1]))
if STILL is not None:
    for t in STILL:
        g=int(t*60)
        for a,s in rows:
            if a<=g<a+s[2]:
                sc,_,rt=s[0].partition('@');rt=float(rt or 1);p=reader(sc,s[1]+int((g-a)*rt),1);src=Image.frombuffer('RGB',(1920,1080),p.stdout.read(1920*1080*3))
                compose(src,g,s,g-a).save('/tmp/promo/still/%s_%05.2f.jpg'%(sys.argv[1],t),quality=88)
    sys.exit()
out=subprocess.Popen(['ffmpeg','-y','-v','error','-f','rawvideo','-pix_fmt','rgb24','-s','%dx%d'%(W,H),'-r','60','-i','-','-i','/tmp/promo/mix.wav','-c:v','libx264','-preset','veryfast','-crf','18','-pix_fmt','yuv420p','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709','-vf','scale=out_color_matrix=bt709','-c:a','aac','-b:a','256k','-movflags','+faststart','-t','%.3f'%(TOTAL/60),'/tmp/promo/out_%s.mp4'%sys.argv[1]],stdin=subprocess.PIPE)
for a,s in rows:
    sc,_,rt=s[0].partition('@');rt=float(rt or 1);p=reader(sc,s[1],int(s[2]*rt)+2);last=None;ri=-1
    for k in range(s[2]):
        while ri<int(k*rt):
            b=p.stdout.read(1920*1080*3);ri+=1
            if len(b)==1920*1080*3: last=Image.frombuffer('RGB',(1920,1080),b)
        out.stdin.write(compose(last,a+k,s,k).tobytes())
out.stdin.close();out.wait();print('ok',TOTAL/60)
