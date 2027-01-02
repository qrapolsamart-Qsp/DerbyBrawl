import numpy as np,subprocess,sys
SR=48000;sys.argv=['edit.py','h']
BAR=240/132;B=lambda b:round(b*BAR*60);SEG=[]
def bars(b0,b1,parts):
    tot=B(b1)-B(b0);u=0
    for i,p in enumerate(parts):
        n=p[2] if i<len(parts)-1 else tot-u
        u+=n;SEG.append((p[0],p[1],n))
exec(open('/tmp/promo/cuts.py').read())
def rd(f):
    b=subprocess.run(['ffmpeg','-v','error','-i',f,'-ac','2','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout
    return np.frombuffer(b,np.float32).reshape(-1,2).copy()
T=16*BAR+1.6;N=int(T*SR);fx=np.zeros((N,2),np.float32);cache={}
def add(sc,f0,n,at,g=1.0,tail=.12):
    if sc not in cache: cache[sc]=rd('/tmp/promo/raw/%s.avi'%sc)
    a=int(f0/60*SR);L=int((n/60+tail)*SR);x=cache[sc][a:a+L].copy();L=len(x)
    e=np.ones(L,np.float32);k=int(.004*SR);e[:k]=np.linspace(0,1,k);k=min(L,int(tail*SR));e[-k:]=np.linspace(1,0,k);x*=e[:,None]
    i=int(at/60*SR);L=min(L,N-i);fx[i:i+L]+=x[:L]*g
g=0
for sc,f0,n in SEG:
    s,_,r=sc.partition('@')
    if r and s=='hook':
        if f0==227: add(s,227,34,g); 
        else:
            add(s,284,60,g,1.0)
    else: add(s,f0,n,g)
    g+=n
print('fx peak',abs(fx).max(),'rms',np.sqrt((fx**2).mean()))
mu=rd('/tmp/promo/music.wav')[:N];mu=np.pad(mu,((0,N-len(mu)),(0,0)))
# the music leans back when a hit lands
env=np.abs(fx).max(1);w=480;e=env[:N//w*w].reshape(-1,w).max(1);s=np.zeros_like(e);v=0
for i,x in enumerate(e): v=max(x,v*.93);s[i]=v
duck=1-.35*np.clip(np.interp(np.arange(N),np.arange(len(s))*w,s)/max(1e-6,np.percentile(e,97)),0,1)
f=.36/np.sqrt((fx**2).mean())*.55
out=mu*.55*duck[:,None]+fx*f
out[-int(.4*SR):]*=np.linspace(1,0,int(.4*SR))[:,None]
out=np.tanh(out*1.05)
subprocess.run(['ffmpeg','-y','-v','error','-f','f32le','-ar',str(SR),'-ac','2','-i','-','-af','loudnorm=I=-14:TP=-1.2:LRA=9,aresample=48000','/tmp/promo/mix.wav'],input=out.astype(np.float32).tobytes())
for i in range(0,17): 
    a=int(i*BAR*SR);b=int((i+1)*BAR*SR);print(i,'music %.3f fx %.3f'%(np.sqrt((mu[a:b]**2).mean())*.55,np.sqrt((fx[a:b]**2).mean())*f),end=' | ')
