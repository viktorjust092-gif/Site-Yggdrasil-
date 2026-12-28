#!/usr/bin/env python3
"""Gera todas as texturas, sons, musicas e o icone do Shockwave (sem material de terceiros)."""
import numpy as np, os, subprocess, sys, wave
from multiprocessing import Pool
from PIL import Image, ImageDraw, ImageFilter
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets'); N=512; SR=22050
def noise(rng,n=N,octs=(4,8,16,32,64,128),fall=.6):
    out=np.zeros((n,n)); a=1;t=0
    for o in octs:
        g=rng.random((o,o)); g=np.pad(g,(0,1),mode='wrap')
        x=np.arange(n)*o/n; i=x.astype(int); f=x-i; f=f*f*(3-2*f)
        A=g[i][:,i]*(1-f)+g[i][:,i+1]*f; B=g[i+1][:,i]*(1-f)+g[i+1][:,i+1]*f
        out+=a*(A*(1-f)[:,None]+B*f[:,None]); t+=a; a*=fall
    return out/t
def shade(h,k=3.):
    return 1+k*((h-np.roll(h,1,1))+(h-np.roll(h,1,0)))
def packs(name,h,gloss,k=2.4):
    # RG normal, B brilho
    dx=(np.roll(h,-1,1)-np.roll(h,1,1))*k; dy=(np.roll(h,-1,0)-np.roll(h,1,0))*k; l=np.sqrt(dx*dx+dy*dy+1)
    save(name+'_n',np.stack([.5-.5*dx/l,.5-.5*dy/l,np.clip(gloss,0,1)],-1))
def cracks(rng,n=26,w=1.2):
    pts=rng.random((n,2))*N; d1=np.full((N,N),1e9); d2=d1.copy()
    for x,y in pts:
        dx=(X-x+N//2)%N-N//2; dy=(Y-y+N//2)%N-N//2; d=np.hypot(dx,dy)+0; m=d<d1; d2=np.where(m,d1,np.minimum(d2,d)); d1=np.where(m,d,d1)
    return np.clip(1-(d2-d1)/w,0,1)
def scratches(rng,n=160,horiz=None):
    im=Image.new('L',(N,N)); d=ImageDraw.Draw(im)
    for _ in range(n):
        x,y=rng.random(2)*N; a=rng.normal(0,.12) if horiz else rng.random()*np.pi; L=rng.exponential(60)+10; d.line((x,y,x+np.cos(a)*L,y+np.sin(a)*L),fill=int(rng.integers(60,255)),width=1)
    return np.asarray(im)/255.
def layer(i):
    # camadas: 0 metal pintado lascado 1 tecido 2 madeira 3 couro 4 metal escovado 5 porcelana rachada 6 borracha/ferro fundido 7 latao gravado
    rng=np.random.default_rng(900+i); n=noise(rng); f=rng.random((N,N)); big=noise(rng,octs=(2,4,8,16)); a=np.ones((N,N))*.7; g=np.ones((N,N))*.2; h=np.zeros((N,N))
    if i==0:
        chip=np.clip((n+.35*noise(rng,octs=(32,64,128))-.78)*14,0,1); h=(1-chip)*.7+n*.3; a=.68+.12*big-.0*chip; a=a*(1-chip)+chip*(.42+.3*f); drip=np.clip((noise(rng,octs=(24,48))[:1].repeat(N,0)-.55)*3,0,1)*np.clip(big*1.6-.5,0,1); a*=1-.45*drip; g=.35+.4*chip-.2*drip; a*=1-.35*cracks(rng,9,2)
    elif i==1:
        p=8; u=np.sin(2*np.pi*X/p)*(((Y//(p//2))%2)*2-1); v=np.sin(2*np.pi*Y/p); h=.35*u*v+.5*n; a=.66+.10*u*v+.24*(big-.5)*2+.08*(f-.5); seam=(np.abs(X%256-128)<2); a=np.where(seam,.35,a); st=(np.abs(X%256-134)<2)&(Y%16<9); a=np.where(st,.95,a); h=np.where(seam,-.6,h); a*=1-.4*np.clip((n-.6)*6,0,1); g=.06+.05*f
    elif i==2:
        w=np.sin(X*2*np.pi/N*10+noise(rng,octs=(2,4,8))*16+noise(rng,octs=(3,)) ); fib=noise(rng,octs=(128,256),fall=.9)[:,:]; fib=np.repeat(fib[:4].mean(0)[None],N,0)*.5+.5*fib; a=.62+.13*w+.22*(fib-.5); h=.4*fib+.2*w; a*=1-.5*(scratches(rng,60,False)>.5)*.5; g=.28+.15*w
    elif i==3:
        c=cracks(rng,900 if 0 else 420,5); h=1-c*.8+.2*n; a=.70-.22*c+.22*(big-.5)*2; g=.28*(1-c)+.1; w=np.clip((n-.62)*6,0,1); a=a+.2*w
    elif i==4:
        br=np.repeat(rng.random((N,1)),N,1); br=.6*br+.4*np.roll(br,1,0); sc=scratches(rng,220,True); a=.74+.12*(br-.5)+.18*sc*(f>.3)-.22*np.clip((n-.58)*5,0,1); h=.25*br-.4*sc; g=.85-.5*np.clip((n-.55)*5,0,1)+.1*sc
    elif i==5:
        c=cracks(rng,22,2.2); f2=cracks(rng,120,1.2)*np.clip((big-.45)*5,0,1); h=1-c-.5*f2+.1*n; a=.86-.75*c-.3*f2-.22*np.clip((n-.55)*4,0,1); g=.6*(1-c)
    elif i==6: h=noise(rng,octs=(64,128,256),fall=.9); a=.6+.3*(h-.5)+.25*(big-.5); g=.3+.2*h; a+=.25*(scratches(rng,70)>.6)
    elif i==7:
        p=128; cx=(X%p)-p/2; cy=(Y%p)-p/2; rr=np.hypot(cx,cy); th=np.arctan2(cy,cx); m=np.clip(1-np.abs(np.sin(rr*.2+2*np.sin(th*4)))*4,0,1)*(rr<54)+np.clip(1-np.abs(rr-58)/2,0,1); h=-m*.8+.15*n; a=.78-.45*m-.25*np.clip((n-.55)*5,0,1)+.12*scratches(rng,160); g=.85-.6*m-.3*np.clip((n-.55)*5,0,1)
    h=blur(h,.6); dx=(np.roll(h,-1,1)-np.roll(h,1,1))*1.6; dy=(np.roll(h,-1,0)-np.roll(h,1,0))*1.6; l=np.sqrt(dx*dx+dy*dy+1)
    im=np.stack([.5-.5*dx/l,.5-.5*dy/l,np.clip(a,0,1),np.clip(g,0,1)],-1); Image.fromarray((np.clip(im,0,1)*255).astype('uint8')).resize((256,256),Image.LANCZOS).save(f'{R}/tex/mat{i}.png')
def save(name,rgb):
    Image.fromarray((np.clip(rgb,0,1)*255).astype('uint8')).save(f'{R}/tex/{name}.png')
def blur(h,r):
    k=np.fft.fftfreq(N)*N; g=np.exp(-2*(np.pi*r/N)**2*(k[:,None]**2+k[None]**2))
    return np.real(np.fft.ifft2(np.fft.fft2(h)*g))
Y,X=np.mgrid[0:N,0:N]
def rivets(h,pts,r=7,a=.5):
    for x,y in pts:
        dx=(X-x+N//2)%N-N//2; dy=(Y-y+N//2)%N-N//2; d=np.hypot(dx,dy)
        h=np.maximum(h,np.where(d<r,h+a*np.sqrt(np.maximum(0,1-(d/r)**2)),h))
    return h
def tex(kind):
    rng=np.random.default_rng(sum(map(ord,kind))); n=noise(rng); fine=rng.random((N,N))
    h=np.zeros((N,N)); tone=np.ones((N,N))*.55; hue=None
    if kind=='brick':
        bh,bw=N//12,N//6; row=Y//bh; xx=(X+(row%2)*bw//2)%N; col=xx//bw
        e=np.minimum(np.minimum(Y%bh,bh-Y%bh),np.minimum(xx%bw,bw-xx%bw)); h=np.clip(e/6,0,1)
        v=rng.random((13,7))[row%12,col%6]; tone=.32+.3*h*(0.6+.8*v)
    elif kind=='plate':
        p=N//2; e=np.minimum(np.minimum(X%p,p-X%p),np.minimum(Y%p,p-Y%p)); h=np.clip(e/5,0,1)
        h=rivets(h,[(i*p+o,j*p+q) for i in range(2) for j in range(2) for o in(20,p//2,p-20) for q in(20,p-20)]); tone=.5+.12*rng.random((2,2))[Y//p,X//p]
    elif kind=='wains':   # metade de baixo: lambri com caixilhos; faixa de latao
        y=N-1-Y; p=N//4; low=y<N*.36
        ex=np.minimum(X%p,p-X%p); ey=np.minimum(y,N*.36-y); e=np.minimum(ex,ey)
        h=np.where(low,np.clip((e-8)/8,0,1)-.6*np.clip((e-26)/8,0,1),.5); tone=np.where(low,.38,.6)
        st=(X//(N//16))%2; tone=np.where(low,tone,.52+.07*st)
        # motivo de raio original no papel de parede
        px=(X%p)/p-.5; py=((y-N*.36)%(p))/p-.5; bolt=np.abs(px+.35*np.where(py>0,.5-py,-.5-py))<.05
        tone=np.where((~low)&bolt&(np.abs(py)<.32),.72,tone)
        band=(np.abs(y-N*.37)<12)|(y<10)|(y>N-14); h=np.where(band,1.2,h); tone=np.where(band,.95,tone)
    elif kind=='tile':
        p=N//8; e=np.minimum(np.minimum(X%p,p-X%p),np.minimum(Y%p,p-Y%p)); h=np.clip(e/3,0,1); ch=((X//p+Y//p)%2); tone=.38+.3*ch
    elif kind=='deco':
        p=N//2; cx=(X%p)-p/2; cy=(Y%p)-p/2; d=np.maximum(abs(cx)+abs(cy),np.maximum(abs(cx),abs(cy))*1.3)/p
        k=(d*9).astype(int)%3; e=np.abs((d*9)%1-.5); h=np.clip((.5-e)*8,0,1); tone=np.array([.36,.58,.78])[k]
    elif kind=='wood':
        p=N//8; e=np.minimum(X%p,p-X%p); h=np.clip(e/3,0,1); g=np.sin((X%p)*.25+n*18+rng.random(8)[X//p]*9)*.5+.5; tone=.38+.16*g+.1*rng.random(8)[X//p]
    elif kind=='grate':
        p=N//16; a=np.minimum(X%p,p-X%p)<5; b=np.minimum((Y+X)%p,p-(Y+X)%p)<4; h=blur((a|b)*1.,1); tone=.14+.5*h
        f=np.minimum(np.minimum(X,N-X),np.minimum(Y,N-Y))<16; h=np.where(f,1.3,h); tone=np.where(f,.6,tone)
    elif kind=='stone':
        bh,bw=N//4,N//2; row=Y//bh; xx=(X+(row%2)*bw//2)%N; e=np.minimum(np.minimum(Y%bh,bh-Y%bh),np.minimum(xx%bw,bw-xx%bw)); h=np.clip(e/7,0,1)+n*.6; tone=.42+.25*n
    elif kind=='marble':
        v=np.abs(np.sin((X+Y)*2*np.pi/N+noise(rng,octs=(3,6,12,24))*14)); p=N//2; e=np.minimum(np.minimum(X%p,p-X%p),np.minimum(Y%p,p-Y%p)); h=np.clip(e/3,0,1); tone=.5+.35*v**.35
    elif kind=='circuit':
        h=np.zeros((N,N))
        for _ in range(70):
            x,y=rng.integers(0,32,2)*16
            for _ in range(5):
                L=int(rng.integers(1,6))*16
                if rng.random()<.5: h[y%N:y%N+5, np.arange(x,x+L)%N]=1; x+=L
                else: h[np.arange(y,y+L)%N, x%N:x%N+5]=1; y+=L
            h=rivets(h,[(x%N,y%N)],8,.6)
        tone=.3+.45*h
    # riqueza: rachaduras, arranhoes, escorridos, sujeira no rejunte, desgaste nas bordas
    crk=cracks(rng,34,1.6)*np.clip((noise(rng,octs=(3,6,12))-.5)*6,0,1) if kind in('stone','marble','tile','brick','deco') else np.zeros((N,N))
    scr=scratches(rng,150)*(kind in('plate','grate','wains','tile','marble','wood'))
    hb=blur(h,1.0); wide=blur(h,7); cav=np.clip((wide-hb)*1.3,0,1); edge=np.clip((hb-wide)*1.1,0,1)
    drip=np.clip((np.repeat(noise(rng,octs=(16,32,64))[:1],N,0)-.52)*3.5,0,1)*np.clip(noise(rng,octs=(2,4,8))*1.8-.55,0,1)*(kind in('brick','plate','wains','stone'))
    h2=hb-crk*.7+.22*n+.05*fine-scr*.08
    grime=np.clip(1-.62*cav-.45*np.clip((blur(n,2)-.5)*3,0,1)*.9,.25,1)
    t=tone*shade(h2,.30)*(.82+.36*n)*(.93+.14*fine)*grime*(1-.7*crk)*(1-.45*drip)*(1+.35*edge)+scr*.06
    rust=np.clip((n-.60)*5+drip*.5*(kind in('plate','grate')),0,1)[...,None]*(.75 if kind in('plate','grate','circuit') else .3)
    hue=noise(rng,octs=(3,5,9))-.5; warm=np.stack([t*(1.03+.12*hue),t,t*(.96-.14*hue)],-1); save(kind,warm*(1-rust)+np.stack([t*.95+.05,t*.56+.02,t*.34],-1)*rust)
    base={'marble':.85,'tile':.75,'deco':.62,'plate':.55,'wood':.5,'grate':.45,'stone':.38,'wains':.4,'brick':.2,'circuit':.7}[kind]
    gl=base*(1-.7*cav)*(1-.8*rust[...,0])*(.65+.6*np.clip(1.4-n*1.4,0,1))-.5*crk
    packs(kind,h2,gl,2.6 if kind in('brick','stone','plate','wains') else 1.7)
# ---------- audio
def env(n,a=.005,d=.2,c=1): t=np.arange(n)/SR; return np.minimum(t/a,1)*np.exp(-np.maximum(t-a,0)/d)*c
def T(s): return np.arange(int(SR*s))/SR
def nz(n,seed=1): return np.random.default_rng(seed).uniform(-1,1,n)
def lp(x,fc,o=2):
    F=np.fft.rfft(x); f=np.fft.rfftfreq(len(x),1/SR); return np.fft.irfft(F/(1+(f/fc)**(2*o)),len(x))
def hp(x,fc): return x-lp(x,fc)
def sw(f0,f1,t,k=6): f=f1+(f0-f1)*np.exp(-t*k); return np.sin(2*np.pi*np.cumsum(f)/SR)
def out(name,x,q=3,peak=.85):
    x=x/max(1e-6,np.abs(x).max())*peak; p=f'{R}/snd/{name}.wav'
    with wave.open(p,'wb') as w: w.setnchannels(1);w.setsampwidth(2);w.setframerate(SR);w.writeframes((x*32767).astype('<i2').tobytes())
    subprocess.run(['ffmpeg','-v','error','-y','-i',p,'-c:a','libvorbis','-q:a',str(q),p[:-3]+'ogg'],check=True); os.remove(p)
def gun(L,f,fc,dc,seed): t=T(L);n=len(t); return lp(nz(n,seed),fc)*env(n,.001,dc)*1.4+sw(f*4,f,t,30)*env(n,.001,dc*1.3)+hp(nz(n,seed+9),3000)*env(n,.001,.02)*.6
def sfx():
    S={}
    S['pistol']=gun(.45,70,3200,.06,1);S['smg']=gun(.22,90,4200,.035,2);S['shotgun']=gun(.8,45,2200,.13,3);S['rifle']=gun(.9,55,5000,.1,4)
    t=T(.5);n=len(t);S['launcher']=sw(320,60,t,9)*env(n,.004,.12)+lp(nz(n,5),700)*env(n,.01,.1)
    t=T(.35);n=len(t);S['flame']=lp(nz(n,6),1100)*np.hanning(n);S['tesla']=np.sign(np.sin(2*np.pi*97*t))*nz(n,7)*env(n,.002,.12)+hp(nz(n,8),4000)*env(n,.001,.05)
    t=T(1.1);n=len(t);S['rail']=sw(2400,60,t,7)*env(n,.002,.25)+gun(1.1,40,2500,.2,9)
    t=T(.4);n=len(t);S['harpoon']=sw(900,200,t,20)*env(n,.002,.05)+np.sin(2*np.pi*146*t)*env(n,.003,.13)
    t=T(.25);n=len(t);S['swing']=lp(nz(n,10),1500)*np.hanning(n)**2;S['hit']=lp(nz(n,11),900)*env(n,.001,.04)+sw(200,60,t,25)*env(n,.001,.06)
    t=T(.4);n=len(t);S['metal']=sum(np.sin(2*np.pi*f*t)*env(n,.001,.07+.02*i) for i,f in enumerate((523,1187,1871,2719)));S['shield']=sum(np.sin(2*np.pi*f*t)*env(n,.001,.12) for f in(880,1320,1767))
    t=T(1.3);n=len(t);S['boom']=lp(nz(n,12),500)*env(n,.004,.3)*2+sw(120,28,t,5)*env(n,.004,.4)
    t=T(.6);n=len(t);S['shock']=nz(n,13)*(np.sin(2*np.pi*61*t)>.2)*env(n,.002,.18)+sw(1800,300,t,8)*env(n,.002,.1)*.6
    S['fire']=lp(nz(n,14),900)*env(n,.06,.2)*1.5+sw(180,60,t,5)*env(n,.02,.2);S['ice']=sum(np.sin(2*np.pi*f*t)*env(n,.002+.02*i,.12) for i,f in enumerate((1568,2093,2637,3136)))+hp(nz(n,15),5000)*env(n,.01,.1)*.5
    S['pulse']=sw(60,260,t,6)*env(n,.03,.2)+lp(nz(n,16),400)*env(n,.02,.2);S['dash']=lp(nz(n,17),2500)*np.hanning(n)**3+sw(300,1400,t,5)*np.hanning(n)*.3
    S['swarm']=np.sign(np.sin(2*np.pi*(210+20*np.sin(40*t))*t))*np.hanning(n)*.5;S['charm']=sum(np.sin(2*np.pi*f*t+3*np.sin(2*np.pi*6*t))*np.hanning(n) for f in(330,415,622))
    t=T(.18);n=len(t);S['ui']=np.sin(2*np.pi*660*t)*env(n,.002,.03)+np.sin(2*np.pi*1320*t)*env(n,.002,.02)*.5;S['deny']=np.sign(np.sin(2*np.pi*140*t))*env(n,.002,.07);S['step']=lp(nz(n,18),420)*env(n,.002,.03);S['empty']=hp(nz(n,19),2500)*env(n,.001,.008)
    t=T(.5);n=len(t);S['coin']=np.sin(2*np.pi*1568*t)*env(n,.001,.05)+np.roll(np.sin(2*np.pi*2349*t)*env(n,.001,.12),900);S['reload']=hp(nz(n,20),1800)*(env(n,.001,.015)+np.roll(env(n,.001,.02),5200)*1.3);S['heal']=sum(np.roll(np.sin(2*np.pi*f*t)*env(n,.01,.13),i*1500) for i,f in enumerate((392,494,587,784)))
    t=T(1.6);n=len(t);S['done']=sum(np.roll(np.sin(2*np.pi*f*t)*env(n,.01,.45),i*2600) for i,f in enumerate((294,370,440,587,740)));S['door']=lp(nz(n,21),300)*np.hanning(n)*2+np.sin(2*np.pi*55*t)*np.hanning(n)*.5+np.roll(gun(1.6,60,900,.08,3),26000)*.6
    S['vend']=sum(np.roll(np.sin(2*np.pi*f*t)*env(n,.003,.12),i*2900) for i,f in enumerate((523,659,587,784,698,880)));S['roar']=lp(np.sign(np.sin(2*np.pi*np.cumsum(70+25*np.sin(9*t)))/1) if 0 else np.sign(np.sin(2*np.pi*(62*t+3*np.sin(7*t)))),650)*np.hanning(n)+lp(nz(n,22),500)*np.hanning(n)*.7
    S['die']=(lambda t:sw(240,50,t,5)*env(len(t),.01,.2)+lp(nz(len(t),23),900)*env(len(t),.01,.15))(T(.7));S['alarm']=(lambda t:np.sin(2*np.pi*np.where((t*4).astype(int)%2,620,880)*t)*.8)(T(1.));S['radio']=(lambda t:hp(nz(len(t),24),1500)*np.hanning(len(t))*.5+np.sin(2*np.pi*1040*t)*env(len(t),.01,.08))(T(.35))
    S['thunder']=(lambda t:lp(nz(len(t),25),160)*env(len(t),.05,1.)*2)(T(3.5));S['alert']=(lambda t:sw(300,620,t,8)*np.hanning(len(t)))(T(.3))
    return S
def one(a): out(*a)
def music(a):
    name,root,scale,bpm,mode,seed=a; rng=np.random.default_rng(seed); beat=60/bpm; bars=16; L=int(SR*beat*4*bars); buf=np.zeros(L)
    def add(x,at,g):
        i=int(at*SR)%L; idx=(np.arange(len(x))+i)%L; np.add.at(buf,idx,x*g)
    fr=lambda d:root*2**((scale[d%len(scale)]+12*(d//len(scale)))/12)
    prog=[0,5,3,4] if mode!='dark' else [0,1,0,3]
    for b in range(0,bars,2):
        d=prog[(b//2)%4]; t=T(beat*9); e=np.sin(np.pi*np.arange(len(t))/len(t))
        for k,det in((0,1),(2,1.003),(4,.997),(7,1.002)):
            f=fr(d+k)*det; add(sum(np.sin(2*np.pi*f*h*t+h)/h**1.6 for h in range(1,6))*e*(.7+.3*np.sin(2*np.pi*.4*t)),b*4*beat,.10)
        add(np.sin(2*np.pi*fr(d)/2*t)*e,b*4*beat,.35)
    step=beat/2 if mode in('neon','fight','boss') else beat
    for i in range(int(bars*4*beat/step)):
        bar=int(i*step/(4*beat)); d=prog[(bar//2)%4]
        if rng.random()<(.75 if mode in('neon','fight','boss') else .35):
            f=fr(d+int(rng.choice([0,2,4,7,9])))*(2 if mode!='boss' else 1); t=T(.8); add((np.sin(2*np.pi*f*t)+.4*np.sin(2*np.pi*f*2.01*t)+.2*np.sin(2*np.pi*f*5.4*t)*np.exp(-t*20))*env(len(t),.004,.22),i*step,.16)
        if mode in('neon','fight','boss') and i%2==0:
            t=T(.3); add(lp(np.sign(np.sin(2*np.pi*fr(d)/2*t)),380)*env(len(t),.004,.14),i*step,.42)
    for i in range(bars*4):
        at=i*beat; t=T(.25)
        if mode in('fight','boss'):
            add(sw(150,42,t,22)*env(len(t),.002,.12),at,.7)
            if i%2: add(lp(nz(len(t),i),3500)*env(len(t),.001,.06),at,.35)
            add(hp(nz(len(t),i+99),5000)*env(len(t),.001,.02),at+beat/2,.2)
            if mode=='boss': add(sw(150,42,t,22)*env(len(t),.002,.1),at+beat*.75,.45)
        elif i%4==0: add(sw(110,38,T(.6),14)*env(len(T(.6)),.004,.25),at,.35)
        add(hp(nz(len(T(.06)),i),4000)*env(len(T(.06)),.001,.006),at+beat/2,.10)   # tique de relogio
    out('mus_'+name,buf+lp(nz(L,seed),200)*.05,2,.8)
MIN=[0,2,3,5,7,8,10];PHR=[0,1,3,5,7,8,10];DOR=[0,2,3,5,7,9,10]
MUS=[('menu',110,MIN,66,'calm',1),('cobre',98,DOR,72,'calm',2),('neon',123.5,DOR,96,'neon',3),('tempestade',92.5,PHR,60,'dark',4),('hub',130.8,DOR,80,'calm',5),('luta',110,MIN,132,'fight',6),('chefe',87.3,PHR,144,'boss',7)]
def icon():
    n=512; yy,xx=np.mgrid[0:n,0:n]; r=np.hypot(xx-256,yy-256)/256
    c=np.zeros((n,n,3)); c[:]=np.array([.04,.09,.12]); c+=np.clip(1-r,0,1)[...,None]*np.array([.05,.35,.4]); im=Image.fromarray((np.clip(c,0,1)*255).astype('uint8')); d=ImageDraw.Draw(im)
    for i in range(12):
        a=i*np.pi/6; p=[(256+R_*np.cos(a+o),256+R_*np.sin(a+o)) for R_,o in((180,-.16),(226,-.1),(226,.1),(180,.16))]; d.polygon(p,fill=(176,112,52))
    d.ellipse((66,66,446,446),outline=(204,140,70),width=36); d.ellipse((104,104,408,408),outline=(92,54,28),width=8)
    for k,rr in enumerate((130,100)): d.arc((256-rr,256-rr,256+rr,256+rr),200-k*20,340+k*20,fill=(60,190,200),width=7); d.arc((256-rr,256-rr,256+rr,256+rr),20-k*20,160+k*20,fill=(60,190,200),width=7)
    b=[(292,96),(176,276),(246,276),(214,416),(340,228),(264,228)]; g=Image.new('RGB',(n,n)); ImageDraw.Draw(g).polygon(b,fill=(40,200,220)); g=g.filter(ImageFilter.GaussianBlur(22)); im=Image.fromarray(np.clip(np.asarray(im).astype(int)+np.asarray(g),0,255).astype('uint8')); ImageDraw.Draw(im).polygon(b,fill=(224,252,250)); im.save(f'{R}/icon.png')
    im.resize((192,192),Image.LANCZOS).save(f'{R}/icon192.png'); fg=Image.new('RGBA',(432,432)); s=im.resize((300,300),Image.LANCZOS); m=Image.new('L',(300,300)); ImageDraw.Draw(m).ellipse((8,8,292,292),fill=255); fg.paste(s,(66,66),m); fg.save(f'{R}/icon_fg.png'); Image.new('RGB',(432,432),(10,24,31)).save(f'{R}/icon_bg.png')
if __name__=='__main__':
    if 'tex' in sys.argv:
        with Pool(4) as p: p.map(tex,['brick','plate','wains','tile','deco','wood','grate','stone','marble','circuit']); p.map(layer,range(8))
        sys.exit()
    icon()
    with Pool(4) as p:
        a=p.map_async(tex,['brick','plate','wains','tile','deco','wood','grate','stone','marble','circuit']); b=p.map_async(music,MUS,1); c=p.map_async(one,list(sfx().items())); m=p.map_async(layer,range(8)); m.get(); a.get();b.get();c.get()
