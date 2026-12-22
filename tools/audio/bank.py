from dsp import *
from scipy.ndimage import map_coordinates
import pickle
V="src/vc/"
PC=dict(c=0,d=2,e=4,f=5,g=7,a=9,b=11)
SPEC={ # نام: (الگو، کف، سقف هرتز)
"horn":("x/FHornSus/*",40,900),"hornst":("x/FHornStac/*",40,900),"tbn":("x/TromboneSus/*",40,700),"tbnst":("x/TromboneStac/*",40,700),
"tpt":("x/TrumpetSus/*",100,1300),"tuba":("x/TubaSus/*",25,350),"vc":("x/CelloEnsSusVib/*",55,800),"vcsp":("x/CelloEnsSpic/*",55,800),
"va":("x/ViolaEnsSusVib/*",100,1300),"vasp":("x/ViolaEnsSpic/*",100,1300),"vn":("x/ViolinEnsSusVib/*",170,3000),"vnsp":("x/ViolinEnsSpic/*",170,3000),
"vntr":("x/ViolinEnsTrem/*",170,3000),"vctr":("x/CelloEnsTrem/*",55,800),"cb":("x/ContrabassSusVB/*",28,300),"cbsp":("x/ContrabassSpic/*",28,300),"cbpz":("x/ContrabassPizz/*",28,300),
"vcpz":("x/CelloEnsPizz/*",55,800),"solo":("x/SViolinVib/*",170,3000),"flute":("x/FluteSusVib/*",230,2500),"harp":("x/Harp/*",30,3500),"glock":("x/Glockenspiel/*",500,5000),
"timp":("x/Timpani/*",40,300),"troll":("x/TimpaniRolls/*",40,300),
"ney":(V+"Aerophones/*/Baroque_Tenor_Recorder/SusVib/*",200,1500),"neyb":(V+"Aerophones/*/Baroque_Bass_Recorder/SusVib/*",80,800),
"psal":(V+"Chordophones/Zithers/Psaltery*/Pluck/*",200,1500),"bow":(V+"Chordophones/Zithers/Psaltery*/LongBow/*",200,1500),
"tar":(V+"Chordophones/Composite*/Strumstick/Finger/*",60,900),"tranh":(V+"Chordophones/Zithers/Dan_Tranh/Normal/*",90,1800)}
def one(p,lo,hi):
    b=os.path.basename(p); x=trim(load(p)); 
    if len(x)<800: return None
    st=int(.06*SR); f,c=f0(x[st:] if len(x)>3*st else x,lo,hi)
    if f<=0: return None
    m=float(midi(f)); k=re.search(r"(?:^|[_ (])([a-gA-G])(#|sharp)?(-?\d)(?=[_). ])",b)
    if k:
        pc=PC[k.group(1).lower()]+(1 if k.group(2) else 0); d=(m-pc+6)%12-6
        if abs(d)>1.2: m=None; near=None
        name=pc+12*(int(k.group(3))+1)
    else: name=None
    v=re.search(r"_(?:v|vl)(\d)",b); dy=re.search(r"_(pp|mp|mf|ff|p|f)(?=[_).\d])",b)
    vel=int(v.group(1)) if v else {"pp":1,"p":2,"mp":3,"mf":4,"f":5,"ff":6}.get(dy.group(1),4) if dy else 1
    return dict(m=m,name=name,c=c,v=vel,x=x.astype(np.float32),f=b)
def build():
    B={}
    from concurrent.futures import ProcessPoolExecutor
    J=[(k,p,l,h) for k,(g,l,h) in SPEC.items() for p in sorted(glob.glob(g)) if re.search(r"\.(wav|flac)$",p)]
    with ProcessPoolExecutor(4) as ex:
        for (k,*_),r in zip(J,ex.map(one,[j[1] for j in J],[j[2] for j in J],[j[3] for j in J],chunksize=4)):
            if r: B.setdefault(k,[]).append(r)
    for k,L in B.items():
        off=[round((r["m"]-r["name"])/12) for r in L if r["m"] is not None and r["name"] is not None and r["c"]>.8]
        o=12*(max(set(off),key=off.count) if off else 0)
        for r in L: # برچسب نام مرجع است؛ تشخیص فقط کوک ریز و اکتاو را می‌دهد
            if r["name"] is not None:
                t=r["name"]+o; fine=0 if r["m"] is None else (r["m"]-t+6)%12-6; r["m"]=t+(fine if abs(fine)<.6 else 0)
        B[k]=[r for r in L if r["m"] is not None]
        ms=[r["m"] for r in B[k]]; d=[len(r["x"])/SR for r in B[k]]
        print(f"{k:7s} n{len(L):3d} oct{o:+d} midi {min(ms):.1f}-{max(ms):.1f} vel{sorted(set(r['v'] for r in L))} dur {min(d):.1f}-{max(d):.1f} detune {np.std([r['m']-round(r['m']) for r in B[k]]):.2f}")
    pickle.dump(B,open("bank.pkl","wb"))
if __name__=="__main__": build()
