#!/usr/bin/env python3
"""Trilhas e efeitos sintetizados (sem material de terceiros)."""
import numpy as np, os, subprocess, sys
from multiprocessing import Pool
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets','snd'); SR=32000
def save(n,x,g=.9,st=True):
    x=x/np.abs(x).max()*g; x=x.T if x.ndim==2 else x; c=2 if x.ndim==2 else 1
    p=subprocess.run(['ffmpeg','-y','-loglevel','error','-f','s16le','-ar',str(SR),'-ac',str(c),'-i','-','-c:a','libvorbis','-q:a','3',f'{R}/{n}.ogg'],input=(x*32767).astype('<i2').tobytes()); assert p.returncode==0
f0=lambda m:440*2**((m-69)/12)
def filt(x,lo,hi,sl=1.):
    F=np.fft.rfft(x); f=np.fft.rfftfreq(x.shape[-1],1/SR)+1e-3; return np.fft.irfft(F/(1+(f/hi)**(4*sl))/(1+(lo/f)**(4*sl)),x.shape[-1])
def rev(x,sec=3.2,dark=3200,wet=.5,loop=True,seed=1):
    n=int(sec*SR);r=np.random.default_rng(seed);t=np.arange(n)/SR;L=x.shape[-1]; out=[]
    for c in range(2):
        ir=r.normal(size=n)*np.exp(-t*6.5/sec)*np.minimum(1,t/.02); ir=filt(ir,120,dark); ir/=np.sqrt((ir**2).sum())
        s=x[c] if x.ndim==2 else x
        if loop: k=np.zeros(L); 
        if loop:
            for i in range(0,n,L): seg=ir[i:i+L]; k[:len(seg)]+=seg
            w=np.fft.irfft(np.fft.rfft(s)*np.fft.rfft(k),L)
        else: w=np.fft.irfft(np.fft.rfft(s,L+n)*np.fft.rfft(ir,L+n),L+n)[:L]
        out.append(s*(1-wet*.4)+w*wet)
    return np.stack(out)
def add(b,t,s,pan=0):
    i=int(t*SR)%b.shape[1]; idx=(i+np.arange(len(s)))%b.shape[1]
    b[0,idx]+=s*np.cos((pan+1)*np.pi/4); b[1,idx]+=s*np.sin((pan+1)*np.pi/4)
def strings(m,d,r,br=1.,a=.9,rel=1.6):
    t=np.arange(int((d+rel)*SR))/SR; o=0*t
    for v in range(5):
        f=f0(m)*(1+r.normal(0,.0022)); vib=1+.0035*np.sin(2*np.pi*(5+r.random())*t+r.random()*6)*np.minimum(1,t/1.2); ph=2*np.pi*np.cumsum(f*vib)/SR+r.random()*6
        for h in range(1,9):
            if f*h<9000:o+=np.sin(ph*h+h)*h**(-1.5/br)
    e=np.minimum(1,t/a)**1.5*np.clip((d+rel-t)/rel,0,1)**1.5; return o*e*.05
def choir(m,d,r,a=1.2,rel=2.):
    t=np.arange(int((d+rel)*SR))/SR; o=0*t; F=[(500,90,1),(900,110,.6),(2600,160,.18)]
    for v in range(4):
        f=f0(m)*(1+r.normal(0,.003)); ph=2*np.pi*np.cumsum(f*(1+.006*np.sin(2*np.pi*(4.6+r.random())*t+r.random()*6)))/SR+r.random()*6
        for h in range(1,18):
            q=f*h; 
            if q<4500:o+=np.sin(ph*h+r.random()*6)*sum(g*np.exp(-((q-c)/w/1.6)**2) for c,w,g in F)+np.sin(ph*h)*.12/h
    e=np.minimum(1,t/a)**1.5*np.clip((d+rel-t)/rel,0,1)**1.5; return o*e*.12
def piano(m,vel=1.):
    d=4.5;t=np.arange(int(d*SR))/SR;o=0*t;f=f0(m)
    for h in range(1,12):
        q=f*h*np.sqrt(1+.0004*h*h)
        if q<9000:o+=np.sin(2*np.pi*q*t)*np.exp(-t*(.7+.38*h)*(f/260)**.4)*h**-1.25
    return filt(o*np.minimum(1,t/.004),40,2600)*vel*.35*np.clip((d-t)/.4,0,1)
def bell(m,v=1.):
    t=np.arange(int(6*SR))/SR;f=f0(m); return sum(np.sin(2*np.pi*f*k*t)*np.exp(-t*g)*a for k,g,a in((.5,.5,.5),(1,.8,1),(1.19,1,.6),(1.5,1.3,.4),(2,1.7,.5),(2.74,2.6,.3),(3.76,3.5,.2)))*v*.2*np.clip((6-t),0,1)
def drum(v=1.,f=58,d=1.4,r=None):
    t=np.arange(int(d*SR))/SR; r=r or np.random.default_rng(3); return (np.sin(2*np.pi*(f*t+f*.09*(1-np.exp(-t*22))*1.6))*np.exp(-t*4.2)+filt(r.normal(size=len(t)),80,900)*np.exp(-t*26)*1.4)*v
def snare(v,r):
    t=np.arange(int(.35*SR))/SR; return (filt(r.normal(size=len(t)),700,6000)*np.exp(-t*20)+.4*np.sin(2*np.pi*190*t)*np.exp(-t*25))*v*.6
def brass(m,d,r):
    t=np.arange(int((d+.5)*SR))/SR;o=0*t; e=np.minimum(1,t/.12)*np.clip((d+.5-t)/.5,0,1)
    for v in range(3):
        ph=2*np.pi*f0(m)*(1+r.normal(0,.002))*t+r.random()*6
        for h in range(1,14):
            if f0(m)*h<6000:o+=np.sin(ph*h)*h**-1.1*e**(1+h*.12)
    return o*.07
def music(k):
    r=np.random.default_rng(40+k)
    #      nome,bpm,progressao (raiz midi, tipo) 4 tempos cada
    N,bpm,pr=[('mus_titulo',58,[(38,0),(34,1),(41,1),(36,1),(38,0),(43,0),(34,1),(33,2)]),('mus_mundo',62,[(40,0),(36,1),(43,1),(38,1),(45,0),(36,1),(40,0),(35,2)]),('mus_sombra',54,[(36,0),(37,1),(36,0),(32,1),(41,0),(37,1),(36,0),(31,2)]),('mus_luta',132,[(38,0)]*2+[(34,1)]*2+[(41,1)]*2+[(33,2)]*2+[(38,0)]*2+[(43,0)]*2+[(34,1)]*2+[(33,2)]*2),('mus_chefe',146,[(36,0)]*2+[(32,1)]*2+[(41,0)]*2+[(37,1)]*2+[(36,0)]*2+[(39,1)]*2+[(32,1)]*2+[(31,2)]*2)][k]
    bt=60/bpm;L=bt*4*len(pr);b=np.zeros((2,int(L*SR)));T=[[0,3,7],[0,4,7],[0,4,7,10]]
    slow=k<3; mel={0:[(0,74,2),(2,77,1),(3,76,1),(4,74,3),(8,72,2),(10,69,2),(12,67,4),(16,69,2),(18,74,2),(20,70,3),(23,69,1),(24,70,2),(26,74,2),(28,73,4)],1:[(0,71,3),(3,67,1),(5,64,3),(9,67,2),(11,71,1),(12,69,4),(17,72,2),(19,71,1),(20,67,3),(24,64,2),(26,66,1),(27,67,1),(28,66,4)],2:[(2,60,2),(5,61,3),(11,55,3),(16,56,4),(22,53,2),(26,55,2),(28,50,4)]}.get(k,[])
    for i,(ro,ty) in enumerate(pr):
        t=i*bt*4;ch=T[ty];d=bt*4
        if slow:
            add(b,t,strings(ro-0,d,r,1.,1.4)*1.5,-.2); add(b,t,strings(ro+12,d,r,.9,1.4),.3)
            for j,c in enumerate(ch): add(b,t,strings(ro+24+c,d,r,1.,1.6)*(.8 if k<2 else .45),(-.6,.1,.6,0)[j]); (k!=1 or i%2==0) and add(b,t,choir(ro+24+c+(12 if k==0 and i>3 else 0),d,r)*(.8,.45,.9)[k],(.5,-.3,-.6,.2)[j])
            for q in range(8 if k==1 else 4):
                if r.random()<(.75,.8,.3)[k]: add(b,t+q*d/(8 if k==1 else 4)+r.normal(0,.012),piano(ro+36+ch[(q*2+q//3)%len(ch)]-(0 if q%3 else 12),.35+.3*r.random()),r.uniform(-.5,.5))
            if i%4==0: add(b,t,bell(ro+24,.7 if k!=1 else .3),.2)
            if k!=1 and i%2==0: add(b,t,drum(.8,44,2.4,r)); 
        else:
            for q in range(8):
                g=1 if q%2==0 else .6
                add(b,t+q*bt/2,strings(ro+12+(0,0,7,0,3 if ty==0 else 4,0,7,12)[q],bt*.18,r,1.3,.015,.12)*2.6*g,-.4); add(b,t+q*bt/2,strings(ro+24+ch[q%3],bt*.18,r,1.3,.015,.1)*1.6*g,.4)
            for q,v in((0,1.),(1.5,.7),(2,.5),(3,.8),(3.5,.55)): add(b,t+q*bt,drum(v*1.2,52,1.1,r))
            for q in(1,3): add(b,t+q*bt,snare(.8,r),.1)
            if k==4:
                for q in range(16): add(b,t+q*bt/4,snare(.16+.12*(q%4==0),r),.5)
            for j,c in enumerate(ch): add(b,t,strings(ro+24+c,d,r,1.1,.3,.6)*.8,(-.6,0,.6,.2)[j])
            if i%2==0:
                for c in(0,7,12): add(b,t,brass(ro+12+c,bt*3,r)*1.5,.2)
                for j,c in enumerate(ch): add(b,t,choir(ro+36+c,bt*8,r,.4)*1.1,(-.5,.5,0,.2)[j])
            if i%4==0: add(b,t,bell(ro+24,1.))
    for t,m,d in mel: add(b,t*bt,strings(m,d*bt*.95,r,1.15,.35,1.2)*1.5,.15); k==0 and add(b,t*bt,piano(m,.7),-.1)
    save(N,np.tanh(rev(b,4.5 if slow else 2.,3000 if slow else 4500,.55 if slow else .3)/np.abs(b).max()*1.5),.8)
def sfx():
    r=np.random.default_rng(5); T=lambda d:np.arange(int(d*SR))/SR; nz=lambda d:r.normal(size=int(d*SR)); S={}
    sw=lambda d,a,b,p=1.:2*np.pi*np.cumsum(a+(b-a)*(T(d)/d)**p)/SR
    def whoosh(d,c,g=1.):
        t=T(d);x=nz(d);y=sum(filt(x,f*.7,f*1.3)*np.exp(-((t/d-.2-.5*i/5)/.18)**2) for i,f in enumerate(np.linspace(c*.5,c*1.6,6)));return y*g*np.sin(np.pi*t/d)
    S['corte']=whoosh(.28,1500); S['corte2']=whoosh(.42,700)
    t=T(.3);S['hit']=filt(nz(.3),90,2400)*np.exp(-t*26)+.9*np.sin(sw(.3,150,50,.4))*np.exp(-t*15)
    t=T(.6);S['crit']=np.r_[S['hit'],np.zeros(len(t)-len(S['hit']))]*1.3+sum(np.sin(2*np.pi*f*t)*np.exp(-t*12) for f in(1310,2210,3170))*.18
    t=T(.35);S['tiro']=filt(nz(.35),60,5000)*np.exp(-t*30)+np.sin(sw(.35,190,40,.3))*np.exp(-t*16)*1.2
    t=T(.4);S['arco']=np.sin(sw(.4,340,120,.3))*np.exp(-t*20)*.6+np.r_[whoosh(.3,2600,.8),np.zeros(len(t)-int(.3*SR))]
    t=T(1.6);S['boom']=np.tanh((filt(nz(1.6),25,900)*np.exp(-t*4)*3+np.sin(sw(1.6,95,28,.3))*np.exp(-t*3.4)*1.6))
    t=T(.9);S['fogo']=filt(nz(.9),150,2200)*np.minimum(1,t/.06)*np.exp(-t*4.5)*(1+.5*np.sin(t*70))
    t=T(.8);S['gelo']=sum(np.sin(2*np.pi*f*t)*np.exp(-t*(6+i))*(t>i*.03) for i,f in enumerate(r.uniform(1500,5200,12)))*.2+filt(nz(.8),2500,9000)*np.exp(-t*14)*.6
    t=T(.7);S['raio']=np.tanh(filt(nz(.7),200,8000)*(r.random(len(t)//400+1).repeat(400)[:len(t)]>.45)*np.exp(-t*7)*3)
    t=T(.8);S['arcano']=sum(np.sin(sw(.8,f,f*2.02,.6)+2*np.sin(2*np.pi*7*t))*np.exp(-t*4.5) for f in(220,331,440))*np.minimum(1,t/.02)
    t=T(1.);S['vazio']=np.sin(sw(1.,210,38,.5)+3*np.sin(2*np.pi*33*t))*np.exp(-t*3)+.4*filt(nz(1.),40,300)*np.exp(-t*3)
    t=T(1.);S['sagrado']=sum(np.sin(2*np.pi*f*t)*np.exp(-t*3.2) for f in(523,659,784,1046))*np.minimum(1,t/.015)
    t=T(.55);S['sangue']=filt(nz(.55),70,900)*np.exp(-t*9)*(1+.8*np.sin(t*90+9*np.sin(t*30)))
    t=T(.3);S['dash']=whoosh(.3,900)
    t=T(.9);S['item']=sum(np.sin(2*np.pi*f*t)*np.exp(-t*5)*(t>i*.05) for i,f in enumerate((660,990,1320)))
    t=T(3.);S['lendario']=sum(np.sin(2*np.pi*f*t)*np.exp(-np.maximum(0,t-i*.12)*1.5)*(t>i*.12) for i,f in enumerate((293,440,587,740,880,1174)))+np.sin(sw(3.,70,50))*np.exp(-t*2)
    t=T(2.6);S['nivel']=sum(np.sin(2*np.pi*f*t)*np.exp(-np.maximum(0,t-i*.09)*2)*(t>i*.09) for i,f in enumerate((262,392,523,659,784,1046)))+.6*np.sin(sw(2.6,60,45))*np.exp(-t*2)
    t=T(.12);S['ui']=np.sin(sw(.12,520,390))*np.exp(-t*40)+filt(nz(.12),900,4000)*np.exp(-t*90)*.5
    t=T(.5);S['ouro']=sum(np.sin(2*np.pi*f*t)*np.exp(-np.maximum(0,t-d)*22)*(t>d) for f,d in((3100,0),(4100,.05),(3600,.11)))
    t=T(.8);S['dor']=np.sin(sw(.8,120,60,.4))*np.exp(-t*7)+filt(nz(.8),100,1200)*np.exp(-t*14)
    t=T(1.8);S['rugido']=np.tanh(filt((np.sign(np.sin(sw(1.8,92,48)+4*np.sin(t*31)))+nz(1.8)*.9),60,1100)*np.sin(np.pi*np.minimum(1,t/1.8)**.5)*2)
    t=T(4.);S['morte']=bell(38)[:len(t)]*2+np.sin(sw(4.,70,30))*np.exp(-t)*.6
    t=T(.6);S['invoca']=np.sin(sw(.6,80,320))*np.sin(np.pi*t/.6)+filt(nz(.6),200,1500)*np.sin(np.pi*t/.6)**2*.6
    t=T(.8);S['cura']=sum(np.sin(2*np.pi*f*t)*np.sin(np.pi*t/.8) for f in(523,784,1175))
    t=T(5.);S['sino']=bell(45)[:len(t)]
    t=T(12.);w=filt(nz(12.),90,700)*(.6+.4*np.sin(2*np.pi*t/6)*np.sin(2*np.pi*t/12*3)); 
    for k,x in S.items(): save(k,rev(x,1.2,4000,.25,False).mean(0),.75)
    f=int(1.*SR); e=w[:f]*np.linspace(0,1,f)+w[-f:]*np.linspace(1,0,f); save('vento',np.r_[e,w[f:-f]],.5)
def go(k): sfx() if k==5 else music(k)
if __name__=='__main__':
    os.makedirs(R,exist_ok=True)
    with Pool() as p:p.map(go,range(6),chunksize=1)
