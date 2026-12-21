from PIL import Image
D='/mnt/project-files/derby-brawl/art/'
out=[]
for s in (2,3,4):
  for b in (1,2,3):
    im=Image.open(D+f'raw/S{s}-BG{b}.jpg').convert('RGB').resize((1672,717),Image.LANCZOS).crop((0,176,1672,716))
    im.save(D+f'stages/stage{s}_bg{b}.jpg',quality=80);out.append(im)
M=Image.new('RGB',(1672*3//4,540*3//4*3))
for i,im in enumerate(out):
  t=im.resize((1672//4,540//4));M.paste(t,((i%3)*418,(i//3)*135))
M=M.crop((0,0,418*3,135*3));M.save('bgs.png')
