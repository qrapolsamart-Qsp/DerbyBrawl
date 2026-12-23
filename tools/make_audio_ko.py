"""Knockout cries (OiL's pick, style B), synthesised: glottal pulses through moving vowel formants.

usage: python3 -I tools/make_audio_ko.py <godot/assets>
Writes sfx/ow_1-4 and ow_boss (short yelps when a punch lands), ko_1 (short "ak!"), ko_2 ("oy"), ko_3 (falling "aaa", for foes sent flying) and ko_boss.
"""
import sys, wave, numpy as np
from scipy.signal import resample_poly, butter, sosfilt
SR=44100; R=22050; OUT=sys.argv[1]+"/sfx/"
V=dict(a=(820,1250,2700,3600),o=(480,860,2600,3400),i=(330,2150,2900,3600),u=(360,780,2400,3300),e=(560,1750,2600,3500))
def wr(p,x):
    w=wave.open(p,"wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((np.clip(x,-1,1)*32767).astype(np.int16).tobytes()); w.close()
def voice(d,pitch,vowels,amp,rough=.25,breath=.12,tract=1.,seed=0,vib=0.,echo=.12):
    r=np.random.default_rng(seed); n=int(d*R); t=np.arange(n)/n
    f0=np.interp(t,*zip(*pitch)); f0=f0*(1+vib*np.sin(2*np.pi*6.5*t*d))
    jit=np.interp(np.arange(n),np.arange(0,n+200,200),r.normal(0,1,n//200+2)[:len(np.arange(0,n+200,200))])
    ph=np.cumsum(f0*(1+.018*jit))/R; p=ph%1
    op=.55; g=np.where(p<op,np.sin(np.pi*p/op)**2*(p/op),0); g=np.diff(g,prepend=0)*R/f0/8   # flow derivative
    g*=1+rough*np.sign(np.sin(np.pi*ph))+rough*.5*np.sin(2*np.pi*ph/3)                       # screamy roughness
    src=g+r.normal(0,breath,n)*(.4+.6*(p<op))
    F=np.array([[np.interp(x,[q for q,_ in vowels],[V[v][k]*tract for _,v in vowels]) for x in t] for k in range(4)])
    out=np.zeros(n)
    for k,(bw,ga) in enumerate(zip((110,130,190,260),(1,.8,.55,.35))):
        rr=np.exp(-np.pi*bw/R); a1=2*rr*np.cos(2*np.pi*F[k]/R); a2=-rr*rr; b=(1-rr)*np.sqrt(1-2*rr*np.cos(4*np.pi*F[k]/R)+rr*rr)
        y1=y2=0.; y=np.empty(n)
        for i in range(n):
            v=b[i]*src[i]+a1[i]*y1+a2*y2; y2=y1; y1=v; y[i]=v
        out+=y*ga*(1 if k%2==0 else -1)
    out/=np.abs(out).max(); out=np.tanh(out*2.4)*np.interp(t,*zip(*amp))
    x=resample_poly(out,2,1); x=np.concatenate([x,np.zeros(int(.25*SR))])
    for dl,g2 in ((.031,1),(.058,.7),(.097,.45),(.151,.3)):
        j=int(dl*SR); x[j:]+=x[:-j].copy()*echo*g2
    x=sosfilt(butter(2,90,"high",fs=SR,output="sos"),x); return x/np.abs(x).max()*.9
K={
 "ko_1":voice(.5,[(0,210),(.18,370),(.6,300),(1,190)],[(0,"a"),(1,"a")],[(0,0),(.04,1),(.75,.85),(.93,.5),(1,0)],.35,.14,1,1),            # อ๊าก!
 "ko_2":voice(.72,[(0,240),(.2,330),(.55,250),(1,140)],[(0,"o"),(.4,"o"),(.72,"i"),(1,"i")],[(0,0),(.05,1),(.6,.8),(1,0)],.2,.1,1.04,2),    # โอ๊ย
 "ko_3":voice(1.1,[(0,300),(.12,440),(.5,300),(1,105)],[(0,"a"),(.7,"a"),(1,"o")],[(0,0),(.04,1),(.5,.8),(1,0)],.15,.1,1.06,3,.03,.2),     # flying away
 "ko_boss":voice(1.7,[(0,120),(.12,185),(.45,150),(1,58)],[(0,"o"),(.15,"a"),(.7,"a"),(1,"u")],[(0,0),(.05,1),(.6,.85),(1,0)],.45,.18,.86,4,.02,.25),
 # yelps: light hits, then knockdowns, then the bosses
 "ow_1":voice(.17,[(0,230),(.3,300),(1,190)],[(0,"a"),(1,"a")],[(0,0),(.08,1),(.6,.7),(1,0)],.25,.14,1.02,11,0.,.06),   # ah!
 "ow_2":voice(.19,[(0,210),(.25,280),(1,160)],[(0,"o"),(1,"o")],[(0,0),(.08,1),(.6,.7),(1,0)],.2,.12,1.,12,0.,.06),     # oh!
 "ow_3":voice(.32,[(0,240),(.25,350),(1,180)],[(0,"a"),(.6,"a"),(1,"o")],[(0,0),(.06,1),(.6,.8),(1,0)],.35,.14,1.,13,0.,.08), # aow!
 "ow_4":voice(.34,[(0,220),(.25,310),(1,150)],[(0,"o"),(.45,"o"),(1,"i")],[(0,0),(.06,1),(.6,.8),(1,0)],.25,.12,1.04,14,0.,.08), # oi!
 "ow_boss":voice(.3,[(0,130),(.25,165),(1,95)],[(0,"o"),(1,"a")],[(0,0),(.07,1),(.6,.8),(1,0)],.4,.18,.87,15,0.,.08),    # ugh
}
for n,x in K.items(): wr(f"{OUT}{n}.wav",x)
