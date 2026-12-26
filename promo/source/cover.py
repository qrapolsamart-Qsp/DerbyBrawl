import sys;sys.argv=['e',sys.argv[1],'0'];src=open('/tmp/promo/edit.py').read();src=src[:src.index('rows=[]')];exec(src)
p=reader('title-4',70,1);s=Image.frombuffer('RGB',(1920,1080),p.stdout.read(1920*1080*3))
if V:
    fr=s.resize((54,96),Image.BOX,box=(200,0,800,1080)).filter(ImageFilter.GaussianBlur(4)).resize((1080,1920),Image.BICUBIC)
    fr.paste(s.crop((1080,0,1840,1080)).resize((1140,1620),Image.BICUBIC),(-30,300))
    a=np.clip((620-np.arange(1920))/350,0,1)*210+np.clip((np.arange(1920)-1150)/250,0,1)*190
    fr.paste(Image.new('RGB',fr.size,(8,6,12)),(0,0),Image.fromarray(np.repeat(np.clip(a,0,235).astype(np.uint8)[:,None],1080,1)))
    put(fr,text(mk('ทีมแพ้?/*ต่อยในเกม!*'),170,maxw=960),540,500);put(fr,text(mk('*ดาร์บี้*บรอว์ล'),120),540,1380)
else:
    fr=s.copy();fr.paste(Image.new('RGB',fr.size,(8,6,12)),(0,0),SHADE)
    put(fr,text(mk('ทีมแพ้?/*ต่อยในเกม!*'),190,maxw=1120),50,430,left=True);put(fr,text(mk('*ดาร์บี้*บรอว์ล'),100),60,860,left=True)
fr.save('/tmp/promo/cover_%s.jpg'%sys.argv[1],quality=93)
