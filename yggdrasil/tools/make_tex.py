#!/usr/bin/env python3
"""Texturas PBR ladrilhaveis (22 camadas): cor+altura e normal+rugosidade+oclusao. Tudo procedural."""
import numpy as np, os
from multiprocessing import Pool
from PIL import Image
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets','tex'); N=512; NL=22
V,U=np.mgrid[0:N,0:N]/N
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def lat(s,shape): return np.random.default_rng(int(s*97)+13).random(shape)
def pn(x,y,rx,ry,s):
    g=lat(s,(ry,rx)); i=np.floor(x).astype(int); j=np.floor(y).astype(int); f=x-i; h=y-j
    f=f**3*(f*(f*6-15)+10); h=h**3*(h*(h*6-15)+10)
    a=g[j%ry,i%rx]; b=g[j%ry,(i+1)%rx]; c=g[(j+1)%ry,i%rx]; d=g[(j+1)%ry,(i+1)%rx]
    return (a*(1-f)+b*f)*(1-h)+(c*(1-f)+d*f)*h
def fb(u,v,r,s,n):
    a=.5;o=0;w=0
    for i in range(n):
        o=o+a*pn(u*r,v*r,r,r,s+i); w+=a; a*=.55; r*=2
    return o/w
def vo(u,v,r,s):
    x=u*r;y=v*r;i=np.floor(x).astype(int);j=np.floor(y).astype(int); p=lat(s,(r,r,2)); q=lat(s+.5,(r,r))
    a=np.full(x.shape,9.);b=a.copy();d=a*0
    for dy in(-1,0,1):
        for dx in(-1,0,1):
            ci=(i+dx)%r;cj=(j+dy)%r; e=np.hypot(i+dx+.12+.76*p[cj,ci,0]-x,j+dy+.12+.76*p[cj,ci,1]-y); m=e<a
            b=np.where(m,a,np.minimum(b,e)); d=np.where(m,q[cj,ci],d); a=np.where(m,e,a)
    return a,b,d
def blades(u,v):
    o=np.maximum(np.maximum(pn(u*96+v*32,v*12,32,12,1),pn(u*96-v*32,v*14,32,14,2)*.97),pn(u*14,v*96+u*32,14,32,3)*.94)
    return o**2.2*.8+.3*fb(u,v,6,4,3)
def leafy(u,v,r):
    o=u*0;k=u*0
    for l in range(4):
        w=(fb(u,v,8,20+l,2)-.5)*.05; a,b,d=vo(u+w,v+w,r+l*2,30+l); e=ss(.62,.05,a)*(.55+.45*d) if 0 else (1-ss(.05,.62,a))*(.55+.45*d)
        m=e>o; k=np.where(m,d+l*.17,k); o=np.maximum(o,e)
    return o,k
def tiles(u,v,nx,ny,off,gap):
    y=v*ny; row=np.floor(y); x=u*nx+off*(row%2); g=lat(5,(ny,nx)); k=g[row.astype(int)%ny,np.floor(x).astype(int)%nx]
    fx=x%1;fy=y%1; e=np.minimum(np.minimum(fx,1-fx)/gap,np.minimum(fy,1-fy)/(gap*ny/nx)); return ss(.35,1.6,e+fb(u,v,24,6,3)*.9-.35),k
def H(i,u,v):
    n=fb(u,v,4,1,6);d=fb(u,v,32,2,4)
    if i in(0,11): return blades(u,v),n
    if i in(1,12): h,k=leafy(u,v,13); return h*.8+.2*d,k
    if i==2: a,b,k=vo(u,v,22,3); return n*.55+d*.25+(k>.8)*(1-ss(.1,.35,a))*.45,k
    if i==3: a,b,k=vo(u,v,9,4); return ss(.2,.8,n)*.7+.12*d+.12*ss(0,.5,a),n
    if i==4: a,b,k=vo(u+(fb(u,v,5,8,4)-.5)*.22,v+(fb(u,v,5,9,4)-.5)*.22,4,5); r=np.abs(fb(u,v,6,11,6)*2-1); return ss(0,.22,b-a)*(.45+.3*k)+.35*(1-r)+.12*d,k
    if i==5: a,b,k=vo(u+(n-.5)*.06,v+(fb(u,v,4,7,4)-.5)*.06,9,6); return ss(.02,.3,b-a)*(.62+.25*k)+.18*d-.1*a,k
    if i==6: return n*.7+.1*d+.2*fb(u,v,12,5,3),n
    if i==7: w=np.sin((v*9+u*2+(fb(u,v,4,4,4)-.5)*3.2)*2*np.pi)*.5+.5; return w**1.4*.4+.35*n+.1*d,n
    if i==8: a,b,k=vo(u+(n-.5)*.16,v+(fb(u,v,6,8,4)-.5)*.16,5,7); a2,b2,_=vo(u,v,14,8); return ss(0,.2,b-a)*.7+.14*ss(0,.15,b2-a2)+.2*d,k
    if i==9: a,b,k=vo(u,v,26,9); return .45*n+.4*(1-ss(.1,.6,a))*(.5+.5*k)+.15*d,k
    if i==10: a,b,k=vo(u,v,16,10); return .5*n+.2*d+(k>.72)*(1-ss(.15,.4,a))*.4,k
    if i==13: a,b,k=vo(u+(n-.5)*.3,v+(fb(u,v,5,3,4)-.5)*.3,6,12); return ss(0,.08,b-a)*(.5+.4*k)+.12*d,k
    if i==14: a,b,k=vo(u,v,18,13); return .4*n+.4*(1-a)*(k>.45)+.15*d,k
    if i==15: t,k=tiles(u,v,4,4,.5,.05); return t*(.62+.16*k)+.22*n*t+.12*d,k
    if i==16: w=pn(u*20+(fb(u,v,4,2,3)-.5)*5,v*4,20,4,3); return (1-np.abs(w*2-1))**1.3*.75+.25*d,n
    if i==17: a,b,k=vo(u,v,7,3); return .6+.08*pn(u*200,v*6,200,6,4)+.18*n-.12*(1-ss(0,.12,a))-.05*d,n
    if i==18: gx=u*64;gy=v*64; return np.where((np.floor(gx)+np.floor(gy))%2==0,abs(np.sin(gx*np.pi)),abs(np.sin(gy*np.pi)))*.45+.4*n+.1*d,n
    if i==19: t,k=tiles(u,v,4,8,.5,.07); return t*(.6+.2*k)+.2*d+.12*n,k
    if i==20: return .55+.25*n-.14*ss(.45,.5,1-abs(fb(u,v,7,5,5)*2-1))+.12*d,n
    t,k=tiles(u,v,2,8,.5,.03); return t*(.55+.12*k+.22*pn(u*6,v*90,6,90,5))+.1*n,k
def ramp(t,a,b,c):
    t=t[...,None];a,b,c=map(np.array,(a,b,c)); return np.where(t<.5,a+(b-a)*t*2,b+(c-b)*(t*2-1))
def mx(a,b,t): return np.array(a)+(np.array(b)-np.array(a))*t[...,None]
def layer(i):
    h,k=H(i,U,V); h=np.clip(h,0,1); n=fb(U,V,5,77,5); d=fb(U,V,40,78,3); e=lambda x:x[...,None]
    c=np.repeat(e(.3+.6*h),3,2)
    if i==0: c=ramp(h,(.018,.024,.012),(.07,.10,.035),(.22,.25,.10))*mx((1.25,1,.7),(.8,1.05,.95),n)
    if i==11: c=ramp(h,(.03,.008,.012),(.20,.03,.035),(.48,.13,.08))*e(.6+.8*n)
    if i==1: c=(lambda t:np.array((.03,.018,.012))*(1-t)+mx((.30,.075,.025),(.36,.19,.05),(k*5)%1)*t)(e(ss(.1,.7,h)))*e(.7+.6*d)*mx((1,1,1),(.45,.5,.45),((k*9)%1>.75)*1.)
    if i==12: c=(lambda t:np.array((.05,.03,.012))*(1-t)+mx((.55,.30,.05),(.62,.46,.13),(k*5)%1)*t)(e(ss(.1,.7,h)))*e(.7+.6*d)
    if i==2: c=ramp(h,(.035,.033,.036),(.12,.112,.11),(.27,.25,.24))*mx((1.1,.95,.85),(.85,.95,1.1),n)
    if i==3: c=ramp(h,(.02,.018,.01),(.075,.062,.035),(.15,.135,.075))*mx((.8,1.15,.7),(1.1,.95,.9),n)
    if i==4: c=ramp(h,(.025,.026,.03),(.13,.125,.125),(.30,.285,.27))*mx((.8,.9,1.05),(1.15,1,.85),n)
    if i==5: c=ramp(h,(.022,.02,.018),(.12,.108,.10),(.27,.245,.225))*e(.7+.6*k)
    if i==6: c=mx((.40,.50,.66),(.82,.87,.95),ss(.2,.7,h))*e(.9+.15*d)
    if i==7: c=ramp(h,(.20,.105,.045),(.42,.255,.12),(.62,.43,.23))*e(.8+.35*d)
    if i==8: c=ramp(h,(.012,.01,.012),(.05,.045,.05),(.13,.115,.115))
    if i==9: c=ramp(h,(.008,.028,.034),(.03,.13,.13),(.16,.34,.30))*mx((1,1,1),(1.5,.7,1.5),ss(.55,.75,n))
    if i==10: c=ramp(h,(.026,.02,.032),(.095,.078,.105),(.24,.21,.24))
    if i==13: c=ramp(h,(.02,.005,.04),(.045,.032,.075),(.13,.10,.19))
    if i==14: c=ramp(h,(.05,.08,.09),(.26,.27,.23),(.52,.42,.36))*mx((.7,1.1,1.1),(1.2,.85,.8),k)
    if i==15: c=ramp(h,(.02,.02,.02),(.14,.13,.125),(.29,.27,.255))*e(.72+.5*k)*mx((.9,1,1.05),(1.1,1,.85),n)
    s={17:.5,18:.7,6:1.4,20:1.}.get(i,2.2); f=np.fft.fftfreq(N)*N; g=np.exp(-2*(np.pi*.7/N)**2*(f[:,None]**2+f[None]**2)); hb=np.real(np.fft.ifft2(np.fft.fft2(h)*g))
    dx=(np.roll(hb,-1,1)-np.roll(hb,1,1))*s*4; dy=(np.roll(hb,-1,0)-np.roll(hb,1,0))*s*4; l=np.sqrt(dx*dx+dy*dy+1)
    r=np.full_like(h,.88)
    if i==3: r=.35+.45*h
    if i in(4,5,15,19): r=.62+.25*fb(U,V,9,50,3)
    if i in(6,8): r[:]=.55
    if i==13: r=.3+.3*h
    if i==17: r=.25+.55*fb(U,V,8,51,5)
    if i==20: r[:]=.6
    if i==9: r[:]=.7
    return np.dstack([np.sqrt(np.clip(c,0,1)),h]),np.dstack([.5-.5*dx/l,.5-.5*dy/l,r,ss(-.05,.5,h)])
def tonoise():
    n=256; global U,V; v,u=np.mgrid[0:n,0:n]/n
    a=np.dstack([np.clip((fb(u,v,r,s,5)-.5)*1.5+.5,0,1) for r,s in((4,1),(8,11),(16,21),(6,31))]); return a
if __name__=='__main__':
    os.makedirs(R,exist_ok=True)
    with Pool() as p: o=p.map(layer,range(NL))
    sv=lambda n,a:Image.fromarray((np.clip(a,0,1)*255+.5).astype('uint8')).save(f'{R}/{n}.png')
    sv('cor',np.vstack([x[0] for x in o])); sv('rel',np.vstack([x[1] for x in o])); sv('ruido',tonoise())
    imp='''[remap]

importer="{t}"
type="{y}"

[params]

compress/mode={m}
compress/high_quality=false
compress/lossy_quality=0.9
compress/hdr_compression=1
compress/channel_pack=1
mipmaps/generate=true
mipmaps/limit=-1
{x}'''
    for n in('cor','rel'): open(f'{R}/{n}.png.import','w').write(imp.format(t='2d_array_texture',y='CompressedTexture2DArray',m=2,x=f'slices/horizontal=1\nslices/vertical={NL}\n'))
    open(f'{R}/ruido.png.import','w').write(imp.format(t='texture',y='CompressedTexture2D',m=0,x='detect_3d/compress_to=0\n'))
    prev=np.vstack([np.hstack([o[i][0][::2,::2,:3] if i<NL else np.zeros((256,256,3)) for i in range(r*8,r*8+8)]) for r in range(3)]); Image.fromarray((prev*255).astype('uint8')).save('/tmp/claude-0/s/995664607189/scratchpad/tex.png') if os.path.isdir('/tmp/claude-0') else None
