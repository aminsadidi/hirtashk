# Season looks: one card back (200x280) and one seamless board tile (192x192) per month, drawn from Iranian craft patterns.
import numpy as np, sys, os
from PIL import Image
SS=3
def grid(w,h):
    y,x=np.mgrid[0:h*SS,0:w*SS].astype(np.float32); return (x+.5)/SS,(y+.5)/SS
def ss(a,b,x):
    t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def fill(d,w=.5): return 1-ss(-w,w,d)
def line(d,w): return fill(np.abs(d)-w)
def mix(a,b,t): return a+(np.asarray(b,np.float32)-a)*t[...,None]
def hexc(s): s=s.lstrip('#'); return np.array([int(s[i:i+2],16)/255 for i in(0,2,4)],np.float32)
def box(x,y,hx,hy,r=0):
    qx=np.abs(x)-hx+r; qy=np.abs(y)-hy+r
    return np.hypot(np.maximum(qx,0),np.maximum(qy,0))+np.minimum(np.maximum(qx,qy),0)-r
def star(x,y,n,r,k):
    # n-pointed star, k = inner/outer radius
    a=np.arctan2(y,x); s=np.pi/n; a=np.abs((a+s)%(2*s)-s); d=np.hypot(x,y)
    px,py=d*np.cos(a),d*np.sin(a); ax,ay=r,0.0; bx,by=r*k*np.cos(s),r*k*np.sin(s)
    ex,ey=bx-ax,by-ay; L=np.hypot(ex,ey); return ((px-ax)*ey-(py-ay)*ex)/L
def poly(x,y,n,r,rot=0):
    a=np.arctan2(y,x)+rot; s=np.pi/n; a=(a+s)%(2*s)-s; return np.hypot(x,y)*np.cos(a)-r*np.cos(s)
def petal(x,y,n,r0,r1,w,rot=0):
    # n almond petals between r0 and r1
    a=np.arctan2(y,x)+rot; s=np.pi/n; a=(a+s)%(2*s)-s; d=np.hypot(x,y)
    u=d*np.cos(a); v=np.abs(d*np.sin(a)); m=(r0+r1)/2; h=(r1-r0)/2
    t=np.clip((u-m)/h,-1,1); return np.maximum(v-w*np.sqrt(1-t*t)*(1-.25*t),np.abs(u-m)-h)
def boteh(x,y,s):
    x,y=x/s,y/s; t=np.clip((y+1.05)/2.1,0,1); cx=.55*np.exp(-((t)*4.2))*1.0-.05; w=.62*np.clip(np.sin(np.pi*np.clip(t,0,1)**.62),0,1)**.85
    return (np.maximum(np.abs(x-cx)-w,np.abs(y)-1.05))*s*.8
def heart_leaf(x,y,s):
    x,y=np.abs(x)/s,y/s; return (np.hypot(x-.28*(1-y),y*.9)-.62)*s
def fish(x,y,s):
    x,y=x/s,y/s; b=np.abs(y)-.34*np.sqrt(np.clip(1-x*x,0,1)); b=np.maximum(b,np.abs(x)-1); t=np.maximum(np.abs(y)-(x-.75)*.9,np.maximum(.75-x,x-1.35)); return np.minimum(b,t)*s
def cypress(x,y,s):
    x,y=x/s,y/s; t=np.clip((y+1)/2,0,1); w=.42*np.clip(np.sin(np.pi*t**.75),0,1)**.9; return np.maximum(np.abs(x-.12*np.exp(-t*6))-w,np.abs(y)-1)*s*.75
def snow(x,y,r):
    a=np.arctan2(y,x); s=np.pi/6; a=np.abs((a+s)%(2*s)-s); d=np.hypot(x,y); u,v=d*np.cos(a),d*np.sin(a)
    m=np.maximum(v-r*.045,u-r)
    for q in(.42,.66,.86):
        l=r*.26*(1.15-q*.5); e=u-r*q; m=np.minimum(m,np.maximum(np.abs(v-e*1.2)-r*.05,np.maximum(-e,e-l)))
    return m
def flame(x,y,s):
    x,y=x/s,y/s; t=np.clip((1-y)/2,0,1); cx=.18*np.sin(t*4.4)*t; w=.95*np.clip(t,0,1)**.5*(1-t)**1.05
    return np.maximum(np.abs(x-cx)-w,np.abs(y)-1)*s*.6
def rep(v,p): return (v+p/2)%p-p/2
GOLD=hexc('#f2c869')
def enamel(img,d,c,hi=.35,w=.5,r=5.):
    # a glazed piece: darker edge, light from the upper left, thin gold wire round it
    m=fill(d,w); c=np.asarray(c,np.float32); depth=np.clip(-d/r,0,1)
    gy,gx=np.gradient(np.sqrt(np.clip(depth,0,1)+1e-4)); n=np.clip((-gx-gy)*r*SS*.55,-1,1)
    col=c*(.72+.28*depth)[...,None]; col=col+np.clip(n,0,1)[...,None]*hi*(1-col); col=col*(1+np.clip(n,-1,0)[...,None]*.45)
    return img+(col-img)*m[...,None]
def wire(img,d,w=.7,c=GOLD,a=1.):
    m=line(d,w)*a; t=np.clip((d/w+1)/2,0,1); col=np.asarray(c,np.float32)*(1.15-.5*t)[...,None]; return img+(np.clip(col,0,1)-img)*m[...,None]
def base(x,y,a,b,cx,cy,r):
    t=ss(0,r,np.hypot(x-cx,y-cy)); a,b=hexc(a),hexc(b); return a+(b-a)*t[...,None]
# month: craft, ground (centre, edge), three enamels
P={
0:dict(g=('#1f5e6e','#0b2733'),c=['#e9d9b0','#c65b3c','#3fa7a0']),   # Farvardin: lotus rosettes of Takht-e Jamshid
1:dict(g=('#8c1f33','#3a0a18'),c=['#f3e2c2','#d98a5a','#2d5f73']),   # Ordibehesht: carpet of roses (boteh)
2:dict(g=('#7a4a22','#2e1a0c'),c=['#e8c48a','#b5532c','#3c6b54']),   # Khordad: beaten copper, wheat
3:dict(g=('#1a3f7a','#081a3c'),c=['#7fd0e6','#f0e6cf','#d0563f']),   # Tir: rain and the Bakhtiari weave
4:dict(g=('#5a1626','#24060f'),c=['#e7b04e','#2f7f7a','#f1e4c9']),   # Mordad: khatam, burning
5:dict(g=('#0f5a5c','#05282c'),c=['#f0c56a','#d9ede2','#d86a45']),   # Shahrivar: sea, fish of the herati
6:dict(g=('#7a3a12','#321404'),c=['#f0b23f','#a8231e','#f4e5c4']),   # Mehr: fire of the forge, sun star
7:dict(g=('#23356f','#0c1433'),c=['#d6b25e','#5fb0bf','#e9dcc0']),   # Aban: wings and glazed brick of Shush
8:dict(g=('#1d4b33','#081f15'),c=['#c9d98a','#e8c26a','#7a2f24']),   # Azar: forest, leaf enamel
9:dict(g=('#3a2412','#160c05'),c=['#e2b368','#8c2f22','#f3e6cd']),   # Dey: khatam of the zurkhaneh
10:dict(g=('#274a7c','#0d1c3a'),c=['#e6f0f7','#8fbbe0','#d9b25a']),  # Bahman: snow on the pass
11:dict(g=('#4a1c5e','#1b0826'),c=['#f1c763','#2fa08f','#f0dfe6']),  # Esfand: peacock enamel of Nader's throne
}
def motif(img,x,y,m,R,small=False):
    """the main medallion of month m, radius about R, centred at 0,0"""
    a,b,c=[hexc(q) for q in P[m]['c']]; d=np.hypot(x,y)
    if m==0:
        for n,r0,r1,w,col,rot in((12,.42,1.,.16,a,0),(12,.36,.74,.13,b,np.pi/12)):
            q=petal(x,y,n,R*r0,R*r1,R*w,rot); img=enamel(img,q,col); img=wire(img,q,.6)
        q=d-R*.3; img=enamel(img,q,c); img=wire(img,q,.9); q=petal(x,y,8,R*.04,R*.25,R*.06); img=enamel(img,q,a)
    elif m==1:
        q=star(x,y,8,R,.86); img=enamel(img,q,c,r=12); img=wire(img,q,1.)
        for i in range(8):
            t=i*np.pi/4; u=x*np.cos(t)+y*np.sin(t); v=-x*np.sin(t)+y*np.cos(t); q=boteh(v,-(u-R*.62),R*.25); img=enamel(img,q,a if i%2 else b); img=wire(img,q,.5)
        for n,r,col in((8,.34,b),(8,.24,a),(5,.14,c)):
            q=d-R*r*(1+.12*np.cos(n*np.arctan2(y,x))); img=enamel(img,q,col); img=wire(img,q,.5)
    elif m==2:
        q=d-R; img=enamel(img,q,b,r=14); img=wire(img,q,1.2)
        for k in range(3): img=wire(img,d-R*(.9-.06*k),.35,a=.6)
        for i in range(8):
            t=i*np.pi/4; u=x*np.cos(t)+y*np.sin(t); v=-x*np.sin(t)+y*np.cos(t)
            q=np.maximum(np.abs(v)-R*.012,np.maximum(R*.2-u,u-R*.72)); img=enamel(img,q,a)
            for j in range(4):
                for s in(-1,1):
                    e=u-R*(.44+.1*j); w=v*s-R*.035; q=np.hypot((e-w*.8)/1.7,(w-R*.02+0*e))-R*.03; img=enamel(img,q,a,r=2)
        q=star(x,y,8,R*.24,.72); img=enamel(img,q,c); img=wire(img,q,.7)
    elif m==3:
        for k,(r,col) in enumerate(((1.,c),(.82,b),(.62,a),(.4,c),(.2,b))):
            st=np.maximum(np.abs(x)+np.abs(y)-R*r, -1e9); st=st+R*.05*(np.floor((np.abs(x)-np.abs(y))/(R*.1))%2); q=st*.7; img=enamel(img,q,col); img=wire(img,q,.6)
        for sx in(-1,1):
            for sy in(-1,1):
                q=np.hypot(x-sx*R*.72,(y-sy*R*.72)); w=np.maximum(q-R*.14,-1e9); img=enamel(img,w,a); img=wire(img,w,.6)
    elif m==4:
        q=star(x,y,10,R,.62); img=enamel(img,q,a,r=10); img=wire(img,q,1.)
        q=star(x,y,10,R*.7,.62); img=enamel(img,q,b,r=8); img=wire(img,q,.8)
        for i in range(10):
            t=i*np.pi/5+np.pi/10; q=star(x-np.cos(t)*R*.84,y-np.sin(t)*R*.84,6,R*.1,.58); img=enamel(img,q,c); img=wire(img,q,.4)
        q=star(x,y,5,R*.36,.5); img=enamel(img,q,c); img=wire(img,q,.7)
    elif m==5:
        q=(np.abs(x)/.86+np.abs(y))-R*1.04; q=q*.65; img=enamel(img,q,c,r=10); img=wire(img,q,1.)
        q2=(np.abs(x)/.86+np.abs(y)-R*.86)*.65; img=enamel(img,q2,hexc('#0a3f45'),r=8); img=wire(img,q2,.6)
        for s in(-1,1):
            q=fish(x*s,y*s-R*.34+R*.14*np.cos(x*2.6/R),R*.42); img=enamel(img,q,a,r=4); img=wire(img,q,.5)
        q=petal(x,y,8,R*.05,R*.2,R*.07); img=enamel(img,q,b); img=wire(img,q,.5)
    elif m==6:
        q=petal(x,y,16,R*.5,R,R*.085); img=enamel(img,q,a); img=wire(img,q,.6)
        q=star(x,y,16,R*.68,.8); img=enamel(img,q,b,r=8); img=wire(img,q,1.)
        for i in (0,4,1,3,2):
            q=flame(x-(i-2)*R*.15,y+R*(.05*abs(i-2)-.02),R*(.46-.09*abs(i-2))); img=enamel(img,q,a if i%2==0 else c,r=4); img=wire(img,q,.4)
    elif m==7:
        q=d-R*.42; 
        for k in range(3):
            for i in range(7):
                for s in(-1,1):
                    t=(i-3)*(.2-.035*k)-.1; u=(x*s)*np.cos(t)+y*np.sin(t); v=-(x*s)*np.sin(t)+y*np.cos(t); r0,r1=R*(.3+.3*(2-k)),R*(.72+.3*(2-k))
                    z=np.clip((u-(r0+r1)/2)/((r1-r0)/2),-1,1); w=np.maximum(np.abs(v)-R*.085*np.sqrt(1-z*z*.8),np.abs(u-(r0+r1)/2)-(r1-r0)/2)
                    img=enamel(img,w,[a,b,c][(k+i)%3],r=3)
        img=enamel(img,q,b,r=8); img=wire(img,q,1.); q=petal(x,y,12,R*.08,R*.36,R*.05); img=enamel(img,q,c); img=wire(img,q,.4)
    elif m==8:
        for k,(n,r0,r1,w,col) in enumerate(((8,.5,1.,.17,a),(8,.36,.8,.13,b),(8,.2,.55,.1,c))):
            q=petal(x,y,n,R*r0,R*r1,R*w,k%2*np.pi/8); img=enamel(img,q,col); img=wire(img,q,.6)
            t=np.arctan2(y,x)+k%2*np.pi/8; s=np.pi/n; v=np.hypot(x,y)*np.sin((t+s)%(2*s)-s); img=wire(img,np.maximum(np.abs(v)-.2,q+R*.03),.25,a=.7)
        q=d-R*.17; img=enamel(img,q,b); img=wire(img,q,.8)
    elif m==9:
        q=star(x,y,6,R,.6); img=enamel(img,q,a,r=9); img=wire(img,q,1.)
        for i in range(6):
            t=i*np.pi/3+np.pi/6; q=poly(x-np.cos(t)*R*.72,y-np.sin(t)*R*.72,6,R*.2,t); img=enamel(img,q,b); img=wire(img,q,.6)
            q=star(x-np.cos(t)*R*.72,y-np.sin(t)*R*.72,6,R*.13,.58); img=enamel(img,q,c); 
        q=poly(x,y,6,R*.5,0); img=enamel(img,q,b,r=7); img=wire(img,q,.9)
        q=star(x,y,12,R*.38,.7); img=enamel(img,q,c); img=wire(img,q,.6); q=star(x,y,6,R*.2,.58); img=enamel(img,q,a); img=wire(img,q,.5)
    elif m==10:
        q=star(x,y,12,R,.8); img=enamel(img,q,hexc('#17386b'),r=12); img=wire(img,q,1.)
        q=snow(x,y,R*.82); img=enamel(img,q,a,r=2); 
        q=star(x,y,6,R*.24,.58); img=enamel(img,q,b); img=wire(img,q,.7)
    elif m==11:
        for k in range(3):
            n=14; q=petal(x,y,n,R*(.3-.05*k),R*(1-.2*k),R*(.13-.02*k),k%2*np.pi/n); img=enamel(img,q,[b,hexc('#2b4fa0'),b][k]); img=wire(img,q,.55)
        t=np.arctan2(y,x); s=np.pi/14; aa=(t+s)%(2*s)-s; u=d*np.cos(aa)-R*.84; v=d*np.sin(aa); q=np.hypot(u,v)-R*.06; img=enamel(img,q,a); img=wire(img,q,.4)
        q=d-R*.28; img=enamel(img,q,c); img=wire(img,q,.9); q=star(x,y,8,R*.2,.6); img=enamel(img,q,hexc('#a52a4a')); img=wire(img,q,.5)
    return img
def ground(x,y,m,p,k=.55):
    """small repeating pattern under the medallion"""
    a,b,c=[hexc(q) for q in P[m]['c']]
    u,v=rep(x,p),rep(y,p); u2,v2=rep(x+p/2,p),rep(y+p/2,p); out=[]
    g={0:lambda u,v:petal(u,v,12,p*.12,p*.42,p*.05),1:lambda u,v:boteh(u,v,p*.3),2:lambda u,v:star(u,v,4,p*.5,.5),3:lambda u,v:(np.abs(u)+np.abs(v)-p*.34)*.7,
       4:lambda u,v:star(u,v,8,p*.42,.62),5:lambda u,v:np.maximum(np.hypot(u,v)-p*.5,-(np.hypot(u,v+p*.5)-p*.5)),6:lambda u,v:star(u,v,8,p*.46,.5),7:lambda u,v:box(u,v,p*.4,p*.17,1),8:lambda u,v:petal(u,v,4,p*.04,p*.44,p*.1),
       9:lambda u,v:star(u,v,6,p*.4,.58),10:lambda u,v:snow(u,v,p*.42),11:lambda u,v:petal(u,v,8,p*.1,p*.42,p*.07)}[m]
    return g(u,v),g(u2,v2)
def back(m):
    W,H=200,280; x,y=grid(W,H); cx,cy=x-W/2,y-H/2
    img=base(cx,cy,*P[m]['g'],0,0,150); a,b,c=[hexc(q) for q in P[m]['c']]
    for i,q in enumerate(ground(cx,cy,m,25)):
        img=wire(img,q,.55,a=.55); img=mix(img,[a,b][i],fill(q+1.)*.22)
    inner=box(cx,cy,W/2-22,H/2-22,10)
    # corner quarters of the same medallion, like a lachak-toranj carpet
    clip=fill(inner)
    for sx in(-1,1):
        for sy in(-1,1):
            t=motif(img.copy(),cx-sx*(W/2-22),cy-sy*(H/2-22),m,40); img=img+(t-img)*clip[...,None]
    dark=ss(66,40,np.hypot(cx,cy*.86)); img=mix(img,hexc(P[m]['g'][1])*.7,dark*.75)
    img=motif(img,cx,cy,m,58)
    for s in(-1,1):
        q=star(cx,cy-s*78,8,9,.7); img=enamel(img,q,c); img=wire(img,q,.6)
        q=np.hypot(cx,cy-s*92)-3.2; img=enamel(img,q,b); img=wire(img,q,.5)
    # border band
    band=np.maximum(inner,-(1e9)); m1=1-fill(inner); img=mix(img,hexc(P[m]['g'][1])*.8,m1)
    per=np.where(np.abs(cx)-(W/2-22)>np.abs(cy)-(H/2-22),cy,cx); off=np.where(np.abs(cx)-(W/2-22)>np.abs(cy)-(H/2-22),np.abs(cx)-(W/2-12),np.abs(cy)-(H/2-12))
    u=rep(per,14); q=np.where(np.floor((per+7)/14)%2==0,star(u,off,8,5.2,.66),(np.abs(u)+np.abs(off)-3.6)*.7); q=np.maximum(q,-inner+1.5)
    img=enamel(img,q,b,r=3); img=wire(img,q,.45)
    img=wire(img,inner,1.2); img=wire(img,box(cx,cy,W/2-3,H/2-3,8),1.4)
    v=1-.35*ss(90,175,np.hypot(cx,cy)); img=img*v[...,None]
    return down(img,W,H)
def tile(m):
    N=192; x,y=grid(N,N); img=np.zeros(x.shape+(3,),np.float32)+hexc(P[m]['g'][1])*.75+hexc(P[m]['g'][0])*.18; a,b,c=[hexc(q) for q in P[m]['c']]
    for i,q in enumerate(ground(x-N/2,y-N/2,m,32)): img=wire(img,q,.55,a=.32); img=mix(img,[a,b][i],fill(q+1.)*.09)
    for ox,oy,r in((N/2,N/2,44),(0,0,44)):
        u,v=rep(x-ox,N),rep(y-oy,N); t=motif(img.copy(),u,v,m,r); img=img+(t-img)*.5
    return down(img,N,N)
def down(img,W,H):
    img=np.clip(img,0,1).reshape(H,SS,W,SS,3).mean((1,3)); return Image.fromarray((img*255+.5).astype(np.uint8))
out=sys.argv[1]; os.makedirs(out,exist_ok=True)
def mark(k):
    """one of the eight signs of the witness code (128x128, transparent): star, boteh, lotus, cypress, sun, fish, pomegranate, flame"""
    N=128; x,y=grid(N,N); x,y=x-N/2,y-N/2; d=np.hypot(x,y); img=np.zeros(x.shape+(3,),np.float32)+hexc('#7a4d10'); al=np.zeros(x.shape,np.float32)
    A,B,C=hexc('#f6d98c'),hexc('#e8a93c'),hexc('#fff3cf')
    def put(q,col,r=9.):
        nonlocal img,al
        al=np.maximum(al,fill(q-2.2)); img=wire(enamel(img,q,col,r=r),q,1.1,c=hexc('#7a4d10'))
    def chain(pts):
        # a smooth tapering stroke through (x, y, radius) points
        q=np.full(x.shape,1e9,np.float32)
        for (ax,ay,ar),(bx,by,br) in zip(pts,pts[1:]):
            t=np.clip(((x-ax)*(bx-ax)+(y-ay)*(by-ay))/((bx-ax)**2+(by-ay)**2),0,1); q=np.minimum(q,np.hypot(x-ax-(bx-ax)*t,y-ay-(by-ay)*t)-(ar+(br-ar)*t))
        return q
    if k==0:
        put(star(x,y,8,52,.72),B); put(star(x,y,8,33,.72),C); put(d-9,B)
    elif k==1:
        T=hexc('#2fa7a0'); put(chain([(0,20,31),(3,8,29),(6,-6,24),(5,-20,18),(-2,-33,12),(-13,-40,8),(-23,-38,5),(-28,-30,3)]),T,14); put(chain([(0,22,17),(2,12,15),(5,2,11),(6,-8,7)]),C); put(np.hypot(x-1,y-21)-7,hexc('#b8322a'),6)
    elif k==2:
        yy=y-26
        for i in(-3,3,-2,2,-1,1,0):
            t=i*.42; u=x*np.cos(t)+yy*np.sin(t); v=-x*np.sin(t)+yy*np.cos(t); L=66-abs(i)*6; m=np.clip((-v)/L,0,1); w=17*np.clip(np.sin(np.pi*m**.8),0,1)**.8
            put(np.maximum(np.abs(u)-w,np.abs(v+L/2)-L/2)*.8,[hexc('#ffe3ec'),hexc('#e784a8'),hexc('#d6608c'),hexc('#b94474')][abs(i)])
        put(box(x,yy-6,30,5,4),B)
    elif k==3:
        put(box(x,y-48,5,8,2),A); put(cypress(x*.82,-(y+4),52),hexc('#2f8a4c'),14)
        for i in range(4):
            for q in(-1,1): u=(x*q)*.8+(y-26+i*15)*.6; v=-(x*q)*.6+(y-26+i*15)*.8; put(np.maximum(np.hypot(u/1.9,v)*1.-3.6+0*i,-x*q)*1.,hexc('#8fd07a'),4)
    elif k==4:
        for i in(0,1): put(petal(x,y,8,24,56-10*i,7,i*np.pi/8),B if i==0 else A)
        put(d-23,hexc('#ffd84a'),12)
    elif k==5:
        F=hexc('#3f86c9'); put(np.minimum(fish(x+8,y*.8,42),fish(x+8,y*.8,42)),F,12); put(np.hypot(x+34,y+4)-4,C)
        for i in range(3): put(np.maximum(np.abs(np.hypot(x-i*12+14,y)-13)-1.2,6-(x-i*12+14)),C)
    elif k==6:
        for i in(-1,0,1):
            t=i*.45; u=x*np.cos(t)+(y+34)*np.sin(t); v=-x*np.sin(t)+(y+34)*np.cos(t); put(np.maximum(np.abs(u)-6*np.clip((v+22)/22+.25,0,1)*np.clip(-v/10,0,1),np.abs(v+10)-14)*.8,A)
        put(np.hypot(x,y-10)-40,hexc('#c2362c'),18); put(np.hypot(x*1.55,y-12)-26,hexc('#6e1414'),12)
        for px,py in((-6,2),(6,2),(0,12),(-8,20),(8,20),(0,28),(0,-6)): put(np.hypot(x-px,y-py)-4.2,C,4)
    else:
        O=hexc('#f07a1c'); put(chain([(0,30,22),(-14,18,17),(-23,2,11),(-25,-12,6),(-22,-24,2)]),O); put(chain([(4,28,22),(17,16,15),(24,2,9),(23,-10,4),(20,-17,1.5)]),O); put(chain([(0,30,25),(1,14,21),(5,-4,16),(6,-20,11),(0,-36,6),(-7,-50,1.5)]),O,14); put(chain([(0,34,15),(1,22,12),(3,8,7),(1,-4,2)]),C)
    rgb=np.clip(img,0,1)*255; im=np.dstack([rgb,al*255]).reshape(N,SS,N,SS,4).mean((1,3)); return Image.fromarray((im+.5).astype(np.uint8),'RGBA')
def witness_back():
    """the back given for all nine witnesses: an open eye whose iris is the eight-pointed star"""
    global motif
    P[6]=dict(g=('#0d5a5a','#04191f'),c=['#f3e6cd','#1d8f92','#f1c763']); motif=lambda img,x,y,m,R: eye(img,x,y,R*.82)
    return back(6)
def eye(img,x,y,R):
    a,b,c=hexc('#f3e6cd'),hexc('#1d8f92'),hexc('#f1c763'); d=np.hypot(x,y)
    q=petal(x,y,16,R*.92,R*1.22,R*.07); img=enamel(img,q,c); img=wire(img,q,.5)
    q=d-R*.9; img=enamel(img,q,hexc('#0a2f3a'),r=14); img=wire(img,q,1.1)
    k=R*1.05; q=np.maximum(np.hypot(x,y-k*.62),np.hypot(x,y+k*.62))-k*1.0; img=enamel(img,q,a,r=7); img=wire(img,q,1.2)
    q=d-R*.34; img=enamel(img,q,b,r=9); img=wire(img,q,.8)
    q=star(x,y,8,R*.27,.72); img=enamel(img,q,c); q=d-R*.1; img=enamel(img,q,hexc('#0a2f3a'))
    return img
if sys.argv[2]=='witness':
    for k in range(8): mark(k).save(f'{out}/mark_{k}.webp',quality=90,method=6)
    witness_back().save(f'{out}/back_witness.webp',quality=88,method=6); sys.exit()
for m in [int(q) for q in sys.argv[2].split(',')]:
    back(m).save(f'{out}/back_{m+1}.webp',quality=88,method=6); tile(m).save(f'{out}/board_{m+1}.webp',quality=80,method=6)
