from dsp import *
from scipy.ndimage import map_coordinates,maximum_filter1d
import pickle
from scipy.signal import fftconvolve
from scipy.fft import rfft,irfft
B=pickle.load(open("bank.pkl","rb"))
V="src/vc/"
def norm(x,win=.12):
    m=(x**2).mean(1); n=max(1,int(win*SR)); c=np.convolve(m[:SR*3:8],np.ones(max(1,n//8))/max(1,n//8),"same"); return x/np.sqrt(c.max()+1e-12)*.1
for k in B:
    for r in B[k]: r["x"]=None if r["x"] is None else r["x"]
_nc={}
def pick(k,m,vel,rng):
    L=B[k]; vs=sorted(set(r["v"] for r in L)); v=vs[min(len(vs)-1,int(vel*len(vs)))]
    c=sorted(L,key=lambda r:(abs(r["m"]-m)+(0 if r["v"]==v else 1.6)+rng.random()*.35))[0]
    i=id(c)
    if i not in _nc: _nc[i]=norm(c["x"].astype(np.float64))
    return _nc[i],c["m"]
def resamp(x,r,n):
    n=min(n,int((len(x)-4)/r)); t=np.arange(n)*r
    return np.stack([map_coordinates(x[:int(n*r)+4,c],[t],order=3,mode="nearest") for c in(0,1)],1)
def pan(x,p,w=1.0):
    mid=x.mean(1,keepdims=True); s=(x-mid)*w; a=(p+1)*np.pi/4
    return (mid+s)*np.array([[np.cos(a),np.sin(a)]])*1.414
_ps={}
def perc(name,g):
    if name not in _ps:
        L=[]
        for p in sorted(glob.glob(g)): L.append(norm(trim(load(p),-38),.05))
        assert L,(name,g); _ps[name]=L
    return _ps[name]
M=V+"Membranophones/Struck_Membranophones/"; I=V+"Idiophones/Struck_Idiophones/"; G="x/GM-StylePerc/"
P={"dum":M+"Frame_Drum/HDrumL_Hit_v3*","dums":M+"Frame_Drum/HDrumL_Hit_v2*","tak":M+"Frame_Drum/HDrumS_Hit_v3*","taks":M+"Frame_Drum/HDrumS_Hit_v2*","mut":M+"Frame_Drum/HDrumS_HitMuted_v3*",
"jing":I+"Tambourine_1/Tamb1_Hit_v2*","jings":I+"Tambourine_*/Tamb*_Hit_v1*","shake":I+"Tambourine_*/Tamb*_Shake*","jroll":I+"Tambourine_1/Tamb1_Roll_v2*",
"d1":M+"Darbuka/Darbuka_1*vl2*","d2":M+"Darbuka/Darbuka_2*vl2*","d3":M+"Darbuka/Darbuka_3*vl2*","d4":M+"Darbuka/Darbuka_4*vl2*","d5":M+"Darbuka/Darbuka_5*vl2*",
"bd":M+"Bass_Drum_1/BDrumNew_hit_v7*","bds":M+"Bass_Drum_1/BDrumNew_hit_v3*","tom":M+"Legacy_Toms/tenor_lower/tenor_ff*","tomh":M+"Legacy_Toms/tenor_higher/tenorH_ff*",
"gong":G+"*gonghit_f)*","gongs":G+"*gonghit_mf)*","cym":G+"*cymbal-crash1_ff*","cres":G+"*cresc-median*","cresl":G+"*cresc-long*","anvil":G+"*anvil_hit1_v3*","bell":I+"Bell_Tree/Stroke/*","taiko":"src/fs/486140.mp3","rope":M+"Snare_Drum,_Rope_Tension/Low/*vl2*","fc":I+"Finger_Cymbals/*"}
class Track:
    def __init__(s,sec,seed=1,loop=True): s.n=int(round(sec*SR)); s.loop=loop; s.st={}; s.r=np.random.default_rng(seed)
    def add(s,stem,x,t,g):
        b=s.st.setdefault(stem,np.zeros((s.n,2)))
        i=int(t*SR)
        if not s.loop and i<0: x=x[-i:]; i=0 # شروع پیش از صفر: سر صدا بریده می‌شود تا اوجش سر جای خود بماند
        if s.loop:
            i%=s.n; x=x[:s.n]; k=min(len(x),s.n-i); b[i:i+k]+=x[:k]*g; 
            if k<len(x): b[:len(x)-k]+=x[k:]*g
        elif i<s.n: i=max(0,i); k=min(len(x),s.n-i); b[i:i+k]+=x[:k]*g
    def note(s,stem,k,m,t,d,vel=.7,p=0,db=0,rel=.25,att=.004,hum=.006,early=0,detune=0):
        x,sm=pick(k,m,vel,s.r); y=resamp(x,2**((m+detune-sm)/12),int((d+rel)*SR))
        n=len(y); e=np.ones(n); a=min(n,int(att*SR)); e[:a]=np.linspace(0,1,a)**.7
        q=min(n,int(rel*SR)); e[-q:]*=np.cos(np.linspace(0,np.pi/2,q))**2
        s.add(stem,pan(y*e[:,None],p,.7),t-early+s.r.normal(0,hum),10**((db+(vel-.7)*22+s.r.normal(0,.7))/20))
    def hit(s,stem,k,t,vel=.7,p=0,db=0,rate=1,hum=.004):
        L=perc(k,P[k]); x=L[s.r.integers(len(L))]
        r=rate*(1+s.r.normal(0,.008)); x=resamp(x,r,10**9)
        s.add(stem,pan(x,p,.8),t+s.r.normal(0,hum),10**((db+(vel-.7)*24+s.r.normal(0,.6))/20))
    # سنتور: ضربه‌ی سنتور واقعی روی یک کُر چهارسیمه‌ی سالتری با کوک ریز
    def santur(s,m,t,vel=.7,p=-.15,db=0,ring=2.6,stem="santur"):
        for dt,dl in((-.035,0),(.03,.0015)): s.note(stem,"psal",m,t+dl,ring,vel,p+(.12 if dt>0 else -.12),db-3.5,rel=.5,att=.0015,hum=.0015,detune=dt)
        x,sm=SAN[min(range(len(SAN)),key=lambda i:abs(SAN[i][1]-m))]
        y=resamp(x,2**((m-sm)/12),int(.8*SR)); q=len(y); y=y*np.exp(-np.arange(q)/(.28*SR))[:,None]
        s.add(stem,pan(y,p,.6),t,10**((db+1+(vel-.7)*24)/20))
    def riz(s,m,t,d,vel=.6,db=0,rate=13.5,p=-.15,stem="santur"):
        n=max(2,int(round(d*rate)))
        for i in range(n):
            u=i/n; s.santur(m,t+i*d/n+s.r.normal(0,.0035),vel*(1.12 if i==0 else (.62+.3*np.sin(np.pi*u))*(1 if i%2 else .9)),p,db-(0 if i==0 else 3),ring=1.0,stem=stem)
def _san():
    x=load("src/fs/258090.mp3"); L=[]
    for m,a,b in((59.99,1536,24576),(65.08,124928,180335),(66.83,86016,124928)):
        y=x[a:b].copy(); y=trim(y,-30); y[-2000:]*=np.linspace(1,0,2000)[:,None]; L.append((norm(filt(y,"high",180),.05),m))
    return L
SAN=_san()
def ir(sec=2.4,pre=.018,bright=7000,seed=5):
    r=np.random.default_rng(seed); n=int((sec*1.3+pre)*SR); o=np.zeros((n,2)); t=np.arange(n)/SR
    for c in(0,1):
        w=r.standard_normal(n)
        for lo,hi,k in((60,350,1.1),(350,1800,1.0),(1800,bright,.55)):
            o[:,c]+=sosfilt(butter(2,[lo/(SR/2),hi/(SR/2)],"band",output="sos"),w)*np.exp(-6.9*t/(sec*k))
        for _ in range(14): o[int(r.uniform(.006,.07)*SR),c]+=r.uniform(-1,1)*3
    o=np.roll(o,int(pre*SR),0); o[:int(pre*SR)]=0; return o/np.sqrt((o**2).sum(0).mean())
IRB,IRS=ir(2.8),ir(1.1,.008,8000,9)
def verb(x,h,loop):
    n=len(x) if loop else len(x)+len(h); k=np.zeros((n,2))
    if loop:
        for i in range(0,len(h),n): q=h[i:i+n]; k[:len(q)]+=q
    else: k[:len(h)]=h
    return irfft(rfft(x,n,axis=0,workers=4)*rfft(k,axis=0,workers=4),n,axis=0,workers=4)[:len(x)]
def comp(x,th=-18,ratio=2.5,att=.012,rel=.18,loop=True):
    m=np.abs(x).max(1); h=64; q=len(m)//h; e=m[:q*h].reshape(q,h).max(1); g=np.zeros(q); s=0.
    a,r=np.exp(-h/SR/att),np.exp(-h/SR/rel)
    for rnd in(0,1) if loop else (1,):
        for i in range(q): v=e[i]; s=(a if v>s else r)*s+(1-(a if v>s else r))*v; g[i]=s
    d=20*np.log10(g+1e-9); red=np.where(d>th,(th-d)*(1-1/ratio),0)
    return x*10**(np.interp(np.arange(len(x)),np.arange(q)*h,red)/20)[:,None]
def shelf(x,fc,db,high=True):
    y=filt(x,"high" if high else "low",fc,1); return x+y*(10**(db/20)-1)
def lufs(p):
    e=subprocess.run(["ffmpeg","-hide_banner","-i",p,"-af","ebur128=peak=true","-f","null","-"],capture_output=True,text=True).stderr
    t=e[e.rindex("Summary"):]; return float(re.search(r"I:\s*(-?[\d.]+)",t)[1]),float(re.search(r"Peak:\s*(-?[\d.]+)",t)[1])
def limit(x,c=.84):
    m=np.abs(x).max(1); w=int(.004*SR); from_=maximum_filter1d(m,2*w+1,mode="wrap")
    g=np.minimum(1,c/np.maximum(from_,1e-9)); g=fftconvolve(np.pad(g,(w,w),"wrap"),np.hanning(2*w+1)/np.hanning(2*w+1).sum(),"valid"); return x*g[:,None]
