import sys,types,numpy as np
src=open('/home/user/derbybrawl/tools/make_audio.py').read()
sys.argv=['x','/tmp/promo/none','zzz']
src=src[:src.rindex('\nif __name__')] if '\nif __name__' in src else src[:src.rindex('    make_music()')]
m=types.ModuleType('ma');exec(compile(src,'ma','exec'),m.__dict__)
SR=m.SR;BPM=132;beat=60/BPM;bar=4*beat;N=int(17.5*bar*SR)
z=lambda:np.zeros(N,np.float32)
dr,bs,gt,ld,ar,fxb=z(),z(),z(),z(),z(),z()
K,S,H,HO=m.kick(),m.snare(),m.hat(),m.hat(True)
P=m.place
base=40  # E
prog={}
seq=[0,0, 0,3,5,7, 0,0,0, 0,3,5, 0,0, 0,0]
seq=[0,0,0,3,5,7,-4,-2,0,0,3,-2,0,0,0,0]
def crash(at,g=1):
    n=m.noise(1.6); P(fxb,m.hp_fast(n,4000)*m.env(len(n),.001,.45)*.5*g,at)
def boom(at,g=1): P(fxb,m.sweep(120,34,.9,7)*m.env(int(.9*SR),.001,.35)[:len(m.sweep(120,34,.9,7))]*1.1*g,at)
def riser(at,d,g=.5):
    n=m.noise(d);t=np.linspace(0,1,len(n)); P(fxb,m.hp_fast(n,1500)*t**2.2*g*.5,at)
    P(fxb,m.sweep(160,900,d,-1.7 if False else .01)[:len(n)]*0,at)
def groove(b,r,full=True,dbl=False):
    for q in range(8):
        at=(b*4+q/2)*beat
        if q in (0,3,4) or (dbl and q in (1,5,6)): P(dr,K,at)
        if q in (2,6): P(dr,S*1.15,at)
        P(dr,(HO if q==7 else H)*(1 if q%2==0 else .7),at)
        mm=base+r+(12 if q==7 else 0); nl=beat/2*.9
        P(bs,m.lp_fast(m.saw(m.hz(mm),nl),900)*m.env(int(nl*SR),.003,.25),at)
        if full:
            ch=sum(m.saw(m.hz(mm+12+iv),nl*.8,.006) for iv in (0,7,12))/3
            P(gt,m.lp_fast(m.sat(ch*2.5,3.),2600)*m.env(int(nl*.8*SR),.002,.09),at)
    if full:
        for s in range(16):
            P(ar,m.pulse(m.hz(base+24+r+[0,7,12,15 if r==0 else 16][s%4]),beat/4*.8,.125)*m.env(int(beat/4*.8*SR),.001,.05)*.35,(b*4+s/4)*beat)
def stab(at,r,d=1.6,g=1):
    ch=sum(m.saw(m.hz(base+12+r+iv),d,.006) for iv in (0,7,12,19))/4
    P(gt,m.lp_fast(m.sat(ch*2.5,3.),3000)*m.env(int(d*SR),.002,.6)*1.5*g,at); P(bs,m.lp_fast(m.saw(m.hz(base+r),d),700)*m.env(int(d*SR),.002,.6)*g,at)
def lead(b,bt,s,bts):
    nl=bts*beat*.95;f=m.hz(base+36+s)
    tone=(m.pulse(f,nl,.5)*.6+m.saw(f,nl,.004)*.4)*(1+.004*np.sin(2*np.pi*5.5*m.t_(nl)))
    P(ld,m.lp_fast(tone,3400)*m.env(int(nl*SR),.01,max(.3,nl)),(b*4+bt)*beat)
# 0-1 hook: hit + half groove
boom(0);crash(0);stab(0,0,1.7);groove(0,0,False);groove(1,0,True)
crash(2*bar)
for b in range(2,6): groove(b,seq[b],True)
for b,l in {2:[(0,0,1),(1,3,.5),(1.5,5,1),(2.5,7,1.5)],3:[(0,7,.5),(.5,10,1),(1.5,7,.5),(2,5,2)],4:[(0,8,1),(1,7,.5),(1.5,5,1),(2.5,8,1.5)],5:[(0,10,1),(1,12,.5),(1.5,10,1),(2.5,14,1.5)]}.items():
    for x in l: lead(b,*x)
# 6-8 transformation: 6 = tension, no drums but heartbeats, drop at 7.5 bars? drop on bar 7
for q in (0,1.5,2,3.5): P(dr,K*1.1,(6*4+q)*beat)
stab(6*bar,-4,1.8,.6);riser(6*bar,bar,1.0)
for i in range(8): P(dr,S*(.3+.09*i),(6*4+2+i/4)*beat)
crash(7*bar,1.2);boom(7*bar,1.1)
groove(7,0,True,True);groove(8,-2,True,True)
for x in [(0,12,1.5),(1.5,15,.5),(2,14,1),(3,10,1)]: lead(7,*x)
for x in [(0,10,1.5),(1.5,14,.5),(2,17,2)]: lead(8,*x)
# 9-11 supers
for b in (9,10,11): crash(b*bar);boom(b*bar,.7);groove(b,seq[b],True,True)
for x in [(0,12,1),(1,15,1),(2,19,2)]: lead(9,*x)
for x in [(0,15,1),(1,19,1),(2,22,2)]: lead(10,*x)
for x in [(0,22,1),(1,19,1),(2,17,1),(3,14,1)]: lead(11,*x)
# 12 VAR: stops dead, clock ticks; punch on bar 13
for i in range(6): P(fxb,m.pulse(m.hz(88 if i%2==0 else 83),.05,.25)*m.env(int(.05*SR),.001,.02)*.35,(12*4+1+i/2)*beat)
boom(13*bar,1.2);crash(13*bar,1.2)
stab(13*bar,0,1.0);P(dr,K,13*bar)
for i in range(4): P(dr,S*(.6+.12*i),(13*4+3+i/4)*beat)
# 13 (last beat fill) 14-15 title, final chord at 16
crash(14*bar,1.2);boom(14*bar);groove(14,0,True,True);groove(15,-2,True,True)
for x in [(0,12,1),(1,15,.5),(1.5,17,1),(2.5,19,1.5)]: lead(14,*x)
for x in [(0,17,1),(1,14,1),(2,10,1),(3,14,1)]: lead(15,*x)
stab(16*bar,0,2.4,1.3);crash(16*bar,1.3);boom(16*bar);lead(16,0,12,3)
out=dr*.95+bs*.75+gt*.42+ar*.28+ld*.42+fxb*.55
out=m.norm(m.sat(out*1.15,1.3),.89)
R=np.roll(out,int(.012*SR))*.5+out*.5
m.save('/tmp/promo/music.wav',np.stack([out,R],1)); print(bar,len(out)/SR)
