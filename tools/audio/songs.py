import sys
from eng import *
K=-.5 # کُرُن: ربع‌پرده بم
def scale(root,steps):
    return lambda d:root+12*((d-1)//7)+steps[(d-1)%7]
SHUR=[0,2+K,3,5,7,8,10]; HOM=[0,1.5,4,5,7,8,10]; ESF=[0,2,3,5,7,8,11]
def chord(T,stem,k,ns,t,d,vel,db,ps,**kw):
    for i,m in enumerate(ns): T.note(stem,k,m,t,d,vel,ps[i%len(ps)],db,**kw)
def strings(T,ch,t,d,vel,db=0,hi=True):
    r=ch[0]; T.note("str","cb",38+(r-2)%12 if (r-2)%12<8 else 26+(r-2)%12,t,d,vel,.25,db-2,rel=.5,att=.12,early=.06)
    b=[36+(r%12)]; b=[x+12 if x<41 else x for x in b]
    for x in(b[0],b[0]+7): T.note("str","vc",x,t,d,vel,.35,db-3,rel=.5,att=.12,early=.06)
    up=sorted(set(x%12 for x in ch)); 
    for x in up: T.note("str","va",55+(x-7)%12,t,d,vel,.12,db-4,rel=.5,att=.14,early=.06)
    if hi:
        for x in up[-2:]: T.note("str","vn",67+(x-7)%12,t,d,vel,-.35,db-5,rel=.5,att=.14,early=.06)
Dm,Bb,F,Gm,C5,D5,Am,A7=[2,5,9],[10,2,5],[5,9,0],[7,10,2],[0,7],[2,9],[9,0,4],[9,1,4]
D=[2,6,9]
THEME=[[(5,1.5),(6,.5),(5,1),(4,1)],[(3,1.5),(4,.5),(5,2)],[(6,1.5),(7,.5),(8,1),(7,1)],[(6,1),(5,3)],[(4,1.5),(5,.5),(6,1),(5,1)],[(4,.5),(3,.5),(4,.5),(2,.5),(1,1),(3,1)],[(4,1),(3,1),(2,1),(0,1)],[(1,4)]]
def menu():
    b=60/74; T=Track(24*4*b,11); s=scale(62,SHUR); H=[Dm,Dm,Bb,F,Gm,Dm,C5,D5]
    for bar in range(24):
        t=bar*4*b; h=H[bar%8]; sec=bar//8
        strings(T,h,t,4*b,[.32,.5,.66][sec],[-9,-4,-2][sec],hi=sec>0)
        # هارپ آرپژ
        ar=sorted([38+(x-2)%12 for x in h]+[50+(x-2)%12 for x in h]+[62+(x-2)%12 for x in h])[:8]
        pat=[0,2,3,4,5,4,3,2] if len(ar)>5 else [0,1,2,3,4,3,2,1]
        for i,q in enumerate(pat): T.note("harp","harp",ar[min(q,len(ar)-1)],t+i*b/2,1.6,.5+(.1 if i==0 else 0),.3,-7 if sec<2 else -5,rel=.6)
        # ملودی
        u=t
        for j,(d,l) in enumerate(THEME[bar%8]):
            m=s(d)
            if sec in(0,2):
                o=0 # اکتاو میانی سنتور؛ گرم‌تر از اکتاو زیر
                if l>=1.5 and not(sec==0 and bar%8==7): 
                    T.santur(m+o,u,.72,db=-1); T.riz(m+o,u+.16,l*b-.2,.44,-3)
                else:
                    if l>=1 and T.r.random()<.55: T.santur(s(d+1)+o,u-.07,.42,db=-4,ring=.25)
                    T.santur(m+o,u,.7,db=-1)
                if j==0: T.santur(m+12,u+.012,.45,db=-9)
                if sec==2: T.note("mel","vn",m+12,u,l*b,.6,-.3,-4,rel=.3,att=.07,early=.05); T.note("mel","horn",m-12,u,l*b,.45,.2,-6,rel=.3,att=.05,early=.04)
            else:
                g=l*b
                if j==0 and l>=1: T.note("ney","ney",s(d+1),u-.09,.09,.5,.05,-7,rel=.05,att=.02)
                T.note("ney","ney",m,u,g*.98,.62,.05,-2.5,rel=.12,att=.045,early=.03)
            u+=l*b
        if sec==1: # پاسخ سنتور در جای خالی جمله
            if bar%8 in(1,3,7):
                for i,d in enumerate([5,6,8,9,8,6,5,3] if bar%8!=3 else [3,5,6,8,10,8,6,5]): T.santur(s(d)+12,t+2*b+i*b/4,.42+.03*i,.0,-5,ring=1.4)
        # دف
        if sec>=1:
            v=.42 if sec==1 else .62
            for q,k,x in((0,"dums",1),(1.5,"taks",.8),(2,"dums",.75),(3,"taks",.9),(3.5,"taks",.65)):
                T.hit("perc",k,t+q*b,v*x+.08,-.1 if "d" in k else .2,-7)
                if k=="taks": T.hit("perc","jings",t+q*b,v*x,.2,-17)
        if sec==2 and bar%2==0: T.note("low","timp",38,t,2.5,.5,0,-6); T.hit("low","bds",t,.5,0,-9)
        if bar%8==7 and sec<2: T.hit("perc","cresl",t+4*b-3.0,.45,0,-19); T.note("low","troll",38,t+2*b,2*b,.5,0,-15,att=1.2,rel=.3)
        if bar in(8,16): T.hit("perc","gongs",t,.5,0,-17 if bar==8 else -13)
        if bar%8==0: T.hit("perc","bell",t,.4,.4,-22)
    return T
MIN=[0,2,3,5,7,8,10]; R=None
# نبرد: شش بخش هشت‌میزانی، هر کدام آکورد، ساز و نقش هارپ خودش را دارد تا تکرار حس نشود (درجه، ضرب)
CALM=[
 ([Dm,Bb,F,C5,Dm,Gm,Bb,C5],"ney",[[(5,3),(4,1)],[(3,2),(4,1),(3,1)],[(1,3),(3,1)],[(2,4)],[(5,2),(6,1),(5,1)],[(4,3),(3,1)],[(3,2),(2,1),(1,1)],[(2,4)]]),
 ([Gm,Dm,Bb,F,Gm,Dm,C5,C5],"santur",[[(4,1),(5,1),(6,2)],[(5,3),(3,1)],[(3,1),(4,1),(6,2)],[(5,4)],[(6,2),(8,1),(7,1)],[(8,3),(5,1)],[(7,2),(5,1),(4,1)],[(2,3),(R,1)]]),
 ([F,C5,Dm,Bb,F,C5,Bb,Am],"tar",[[(8,1),(7,1),(5,2)],[(7,3),(5,1)],[(8,2),(10,1),(9,1)],[(8,3),(6,1)],[(5,1),(7,1),(8,2)],[(9,3),(7,1)],[(8,2),(6,1),(5,1)],[(5,4)]]),
 ([Bb,C5,Dm,Dm,Bb,C5,F,C5],"harp",[[(R,2),(6,2)],[(5,2),(7,2)],[(8,4)],[(R,4)],[(6,2),(5,1),(3,1)],[(4,2),(2,2)],[(3,4)],[(2,4)]]),
 ([Dm,Am,Bb,F,Gm,Dm,Gm,Am],"solo",[[(8,3),(9,1)],[(7,2),(5,2)],[(6,1),(7,1),(8,2)],[(7,1),(5,3)],[(6,2),(4,1),(6,1)],[(5,3),(3,1)],[(4,1),(5,1),(4,1),(3,1)],[(2,4)]]),
 ([Dm,Bb,F,C5,Gm,Bb,C5,Dm],"duet",[[(5,2),(8,2)],[(6,3),(5,1)],[(5,2),(3,1),(4,1)],[(2,4)],[(4,2),(6,2)],[(5,1),(4,1),(3,2)],[(4,1),(3,1),(2,2)],[(1,4)]]),
]
ARP=[[0,2,3,4,5,4,3,2],[0,3,2,4,R,3,5,R],[0,R,2,3,R,4,3,R],[0,R,R,3,R,R,5,R],[0,2,4,3,5,R,4,2],[0,3,4,5,4,3,R,2]]
def battle():
    """نبرد آرام: ضرب آهسته، هارپ و زه نرم و هر بخش یک تک‌نواز. لایه‌ی دوم نبض دف و ویولن‌سل کشیده است، نه برنج و طبل."""
    b=6690816/SR/192; T=Track(48*4*b,21); s=scale(62,MIN) # نزدیک ۷۶ ضرب؛ طول قطعه برای تبدیل فوریه خوش‌دست است
    for bar in range(48):
        t=bar*4*b; sec,k=divmod(bar,8); H,lead,TH=CALM[sec]; h=H[k]
        strings(T,h,t,4*b,(.34,.4,.42,.3,.42,.46)[sec],-7,hi=sec in(1,2,5))
        ar=sorted({38+(x-2)%12 for x in h}|{50+(x-2)%12 for x in h}|{62+(x-2)%12 for x in h})
        for i,q in enumerate(ARP[sec]):
            if q is not None: T.note("harp","harp",ar[min(q,len(ar)-1)],t+i*b/2,2.0,.46+(.08 if i==0 else 0),.3,-6,rel=.8)
        u=t
        for j,(d,l) in enumerate(TH[k]):
            g=l*b
            if d is not None:
                m=s(d)
                if lead in("ney","duet"):
                    if j==0 and l>=2: T.note("ney","ney",s(d+1),u-.09,.09,.45,.05,-8,rel=.05,att=.02)
                    T.note("ney","ney",m,u,g*.98,.55,.05,-4,rel=.2,att=.07,early=.03)
                if lead in("santur","duet"):
                    T.santur(m+(12 if lead=="duet" else 0),u,.54,db=0 if lead=="santur" else -9)
                    if lead=="santur" and l>=2: T.santur(s(d-2),u+g/2,.36,db=-4)
                if lead=="tar":
                    T.note("tar","tar",m-12 if m-12>=50 else m,u,g+.4,.62,.2,-1,rel=.3,att=.002,hum=.008)
                    if l>=2: T.note("tar","tar",s(d-3)-(12 if s(d-3)>=62 else 0),u+g/2,1.0,.4,.2,-6,rel=.3,att=.002)
                if lead=="harp": T.note("harp","harp",m+12,u,2.6,.5,-.1,-4,rel=1.0); T.santur(m,u+.02,.3,db=-11)
                if lead=="solo": T.note("solo","solo",m,u,g,.52,-.1,-1,rel=.35,att=.09,early=.04)
            u+=g
        # نبض خیلی نرم، فقط در نیمی از بخش‌ها و هر بخش با الگوی خودش
        for q,n,x in {1:((0,"dums",.5),(2.5,"taks",.34)),2:((0,"dums",.46),(1.5,"taks",.3),(3,"taks",.34)),4:((0,"dums",.44),),5:((0,"dums",.5),(2,"dums",.36),(3.5,"taks",.32))}.get(sec,()):
            T.hit("perc",n,t+q*b,x,-.1 if n[0]=="d" else .2,-9)
        if k==0: T.hit("perc","bell",t,.32,.4,-24)
        # ---- لایه‌ی دوم: نوبت‌های پایانی؛ همان آرامش با کمی جلو رفتن
        for q,n,x in((0,"dums",.62),(1.5,"taks",.4),(2,"dums",.5),(3,"taks",.44),(3.5,"taks",.34)): T.hit("X_drum",n,t+q*b,x,-.1 if n[0]=="d" else .22,-8)
        r=36+h[0]%12
        for q in range(8): T.note("X_str","vcpz",r+(0 if q in(0,4) else 7 if q%2 else 12),t+q*b/2,.5,.42 if q%4 else .55,.3,-6,rel=.2)
        for i,x in enumerate(h[:2]): T.note("X_brass","horn",50+(x-2)%12,t,4*b,.35,(-.25,.2)[i],-9,rel=.6,att=.25,early=.08)
        if k==7: T.hit("X_drum","cresl",t+4*b-3.0,.4,0,-24)
    return T
BOSS=[[(1,3),(3,2),(5,2)],[(6,3),(5,2),(4,2)],[(4,3),(6,2),(8,2)],[(7,3),(9,2),(5,2)],[(6,3),(8,2),(10,2)],[(8,3),(6,2),(4,2)],[(5,3),(7,2),(9,2)],[(8,7)]]
def boss():
    e=60/272; N=32; T=Track(N*7*e,31); s=scale(62,ESF); H=[Dm,Bb,Gm,A7,Bb,Gm,A7,Dm]; lo={2:38,10:46,7:43,9:45}
    for bar in range(N):
        t=bar*7*e; h=H[bar%8]; sec=bar//8; r=lo[h[0]]-(12 if h[0] in(10,9) else 0); r=r if r>=36 else r+0
        r=max(r,33)
        for i in range(7):
            a={0:1,3:.9,5:.85}.get(i,.5)
            for q in(0,.5): T.note("ost","vcsp",max(36,r)+(0 if i in(0,3,5) else 12 if i%2 else 7),t+(i+q)*e,.2,.3+.4*a*(1 if q==0 else .6),.35,-4,rel=.09)
            if a>.6: T.note("ost","cbsp",r if r<44 else r-12,t+i*e,.4,.7*a,.25,-2,rel=.15)
        for q,k,x in((0,"bd",1),(2,"tom",.5),(3,"bd",.8),(4,"tomh",.5),(5,"bd",.75),(6,"tomh",.6)): T.hit("drum",k,t+q*e,x*.8,(-.2,.2)[int(q)%2],-4)
        for q,k,x in((0,"dum",.9),(1,"tak",.4),(2,"tak",.55),(3,"dums",.8),(4,"tak",.6),(5,"dums",.75),(6,"tak",.65)): T.hit("perc",k,t+q*e,x*.85,.15,-7)
        T.note("drum","timp",r if r>=38 else r+12,t,1.2,.8,.05,-4,rel=.3)
        if bar%8==7:
            for i in range(8): T.hit("drum","tom" if i%2 else "bd",t+(3+i/2)*e,.45+.06*i,0,-5)
            T.note("drum","troll",38,t,7*e,.7,0,-9,att=.9,rel=.12); T.hit("perc","cres",t+7*e-1.6,.6,0,-14)
        if bar%8==0: T.hit("perc","gong" if sec%2==0 else "cym",t,.75,0,-11)
        if sec!=0 or bar%2==0:
            for q in((0,3,5) if sec!=0 else (0,)):
                for i,x in enumerate(h): T.note("brass","tbnst",(50+(x-2)%12)-(12 if i==0 and 50+(x-2)%12>=50 else 0),t+q*e,.9*e*(2 if q==0 else 1),.85 if q==0 else .65,.3,-5,rel=.14)
        u=t
        for j,(d,l) in enumerate(BOSS[bar%8]):
            m=s(d); g=l*e
            if sec in(1,3): 
                for k,o,db in(("horn",0,-1),("tpt",0,-7),("vn",12,-4)): T.note("brass" if k!="vn" else "str",k,m+o,u,g*.95,.85,(-.25,.25,-.4)[("horn","tpt","vn").index(k)],db,rel=.18,att=.02,early=.03)
            if sec==2:
                T.note("solo","solo",m+12 if m<72 else m,u,g,.7,-.05,-1,rel=.2,att=.05,early=.04)
            if sec!=2:
                for i in range(l*2):
                    c=[m,s(d+2),m,s(d-1)][i%4]; T.santur(c,u+i*e/2,(.72 if i==0 else .46),db=-1 if sec==0 else -4,ring=.9)
            u+=g
        if sec==2: strings(T,h,t,7*e,.5,-6)
    return T
def win():
    b=60/126; T=Track(7.2,41,loop=False); s=scale(62,[0,2,4,5,7,9,11])
    for i,d in enumerate([1,3,5,8,10,12,15]): T.santur(s(d),.02+i*.055,.5+.05*i,ring=1.6)
    T.note("drum","troll",38,.0,.62,.8,0,-7,att=.3,rel=.06); t0=.62
    mel=[(5,.5),(8,.5),(9,.5),(10,1),(9,.5),(10,.5),(12,3)]; ch=[[2,6,9],[2,6,9],[7,11,2],[7,11,2],[9,1,4],[9,1,4],[2,6,9]]
    u=t0
    for (d,l),h in zip(mel,ch):
        L=l*b; m=s(d); last=d==12; L=2.6 if last else L
        for k,o,db,p in(("horn",0,0,-.25),("tpt",0,-4,.2),("vn",12,-3,-.4)): T.note("br",k,m+o if m+o<87 else m,u,L*.95,.9,p,db,rel=.5 if last else .12,att=.015,early=.03)
        for i,x in enumerate(h): T.note("br","tbn" if L>.4 else "tbnst",50+(x-2)%12-(12 if i==0 and (x-2)%12<8 else 0),u,L*.95,.8,.3,-5,rel=.5 if last else .12,att=.015,early=.02)
        T.hit("drum","bd",u,.85 if l>=.5 and (last or d in(5,10)) else .5,0,-3); T.note("drum","timp",38 if h[0]!=9 else 45,u,1.2,.8,.1,-4)
        for q in range(max(1,int(l*4)) if not last else 1): T.hit("perc","tak",u+q*b/4,.7 if q==0 else .45,.2,-9); T.hit("perc","jing",u+q*b/4,.5,.2,-17)
        T.santur(m+12 if m+12<90 else m,u,.75,db=-3)
        u+=l*b if not last else 0
    strings(T,[2,6,9],u,2.6,.8,-2); T.hit("perc","cym",u,.85,.1,-9); T.hit("drum","gong",u,.6,0,-13); T.hit("perc","bell",u+.1,.6,.4,-16)
    for i,d in enumerate([8,10,12,15,17,19,22]): T.note("harp","harp",s(d),u+.12+i*.07,2.2,.6,.3,-6,rel=.6)
    T.riz(s(12),u,1.8,.5,-6)
    return T
def lose():
    T=Track(7.0,51,loop=False); s=scale(62,SHUR); u=.05
    T.hit("drum","bds",.02,.8,0,0,rate=.9); T.note("drum","timp",38,.02,2.5,.45,0,-5); T.hit("drum","gongs",.05,.45,0,-14)
    for d,l in((8,.55),(7,.45),(6,.3),(5,.95),(4,.4),(3,.4),(2,.55),(1,2.3)): T.note("solo","solo",s(d),u,l,.55,0,1,rel=.22 if d>1 else 1.0,att=.06,early=.03); u+=l
    for h,t,l in((Gm,.05,1.5),(Bb,1.35,1.4),(D5,3.6,2.3)): strings(T,h,t,l,.35,-7,hi=False)
    T.hit("drum","bds",3.6,.6,0,-3,rate=.85)
    for i,d in enumerate((8,5,1)): T.santur(s(d),3.65+i*.28,.4,db=-6)
    return T
def prologue():
    """مقدمه‌ی داستان، هم‌زمان با نماها: کتاب ۰، پهلوانان ۶٫۵، دیو ۱۲٫۵، فراموشی ۱۹٫۵، سیمرغ ۲۵، زاده شدن ۳۱٫۵، نام بازی ۳۸."""
    T=Track(48,61,loop=False); s=scale(62,SHUR); sj=scale(62,[0,2,4,5,7,9,11])
    # ۰ کتاب: هارپ و نی تنها
    T.hit("perc","bell",.1,.4,.4,-18); strings(T,Dm,.3,3.2,.3,-9,hi=False); strings(T,Bb,3.4,3.2,.38,-7)
    for i,m in enumerate((50,57,62,65,69,65,62,57,46,53,58,62,65,70,74,77)): T.note("harp","harp",m,.3+i*.385,1.8,.45+.012*i,.3,-5,rel=.7)
    u=1.0
    for d,l in((5,1.1),(6,.4),(5,.9),(4,.7),(3,.7),(4,.4),(5,1.2)): T.note("ney","ney",s(d),u,l*.98,.58,.05,-1,rel=.2,att=.05,early=.03); u+=l
    T.hit("perc","cresl",3.6,.6,0,-13); T.note("low","troll",38,5.1,1.35,.7,0,-10,att=.9,rel=.06)
    # ۶٫۵ سه ضربه برای سه پهلوان
    for k,(t,h,m) in enumerate(((6.5,Dm,62),(8.5,F,65),(10.5,Gm,67))):
        T.hit("drum","bd",t,.95,0,-1); T.note("drum","timp",38 if k!=2 else 43,t,1.6,.85,.1,-3); T.hit("perc","cym",t,.6,.2,-12); T.hit("perc","gongs",t,.5,0,-15)
        for i,x in enumerate(h): T.note("br","tbn",(50+(x-2)%12)-(12 if i==0 and (x-2)%12<8 else 0),t,1.7,.85,.3,-5,rel=.3,att=.012)
        for o,k2,db in((0,"horn",0),(12,"vn",-5)): T.note("br",k2,m+o,t,.9,.9,-.25,db,rel=.15,att=.015); T.note("br",k2,m+o+(3 if k!=1 else 4),t+1.0,.95,.85,-.25,db,rel=.2,att=.015)
        strings(T,h,t,1.95,.7,-4); T.santur(m+12,t,.8,db=-3); T.riz(m,t+.2,1.6,.5,-5)
        for q in range(8): T.hit("perc",("dum","tak","dums","tak","dum","tak","tak","tak")[q],t+q*.25,.75 if q%4==0 else .5,.15,-7); T.note("ost","vcsp",38 if k!=2 else 43,t+q*.25,.2,.6,.35,-3,rel=.09)
    # ۱۲٫۵ دیو: سکوت، غرش، ضربه‌ی ۱۴
    T.note("low","troll",38,12.5,1.45,.75,0,-8,att=1.1,rel=.05); T.hit("perc","cres",12.4,.6,0,-12)
    for m in(26,33): T.note("str","cb",m if m>=28 else 38,12.6,6.6,.75,.2,-1,rel=.8,att=.6)
    T.hit("drum","gong",14,.85,0,-5); T.hit("drum","bd",14,1,0,1); T.hit("drum","bds",14.03,1,0,1,rate=.8)
    for m in(38,39,44,50): T.note("br","tbn",m,14,2.6,.95,.2,-3,rel=.9,att=.02)
    for i in range(14): 
        t=16+i*.25; T.hit("drum","tom" if i%4 else "bd",t,.4+.035*i,(-.3,.3)[i%2],-5); T.note("ost","vcsp",38+(1 if i%4==3 else 0),t,.2,.5+.03*i,.35,-3,rel=.09)
    for x,t in((62,16),(61.5,17.2),(60,18.2)): T.note("str","vn",x+12,t,1.25,.65,-.35,-6,rel=.4,att=.2)
    # ۱۹٫۵ فراموشی: ساز تنها
    strings(T,Gm,19.6,2.7,.3,-9,hi=False); strings(T,D5,22.3,2.6,.28,-10,hi=False); u=19.8
    for d,l in((8,.9),(7,.6),(6,.5),(5,1.3),(4,.6),(3,1.2)): T.note("solo","solo",s(d),u,l,.55,0,2,rel=.3,att=.06,early=.03); u+=l
    for i,m in enumerate((74,70,67,62)): T.santur(m,20.1+i*1.1,.35,db=-8)
    # ۲۵ سیمرغ: آرام آرام بالا می‌رود، شعله ۲۷٫۵
    strings(T,Bb,25,2.5,.45,-5); 
    for i,m in enumerate((58,62,65,70,74,77,82,86)): T.note("harp","harp",m,25.1+i*.28,2,.55,.3,-4,rel=.7)
    T.hit("perc","cres",25.9,.6,0,-11); T.hit("drum","bds",27.5,.85,0,-1); T.hit("perc","cym",27.5,.6,.2,-12)
    for h,t,l,v in((F,27.5,2,.62),(C5,29.5,2,.75)):
        strings(T,h,t,l,v,-3)
        for q in range(16): T.santur(sorted([62+(x-2)%12 for x in h])[q%len(h)]+12*(q//4%2),t+q*.125,.4+.012*q,db=-5,ring=.8)
    u=27.5
    for d,l in((5,1),(6,.5),(7,.5),(8,1),(9,1)): T.note("br","horn",s(d),u,l,.8,-.2,-1,rel=.2,att=.03,early=.02); T.note("str","vn",s(d)+12,u,l,.7,-.35,-4,rel=.25,att=.05,early=.03); u+=l
    # ۳۱٫۵ نفس نگه داشته، ۳۳٫۵ زاده شدن (ماژور)
    T.note("str","vn",81,31.5,2,.4,-.35,-8,rel=.1,att=.5); T.note("low","troll",45,31.6,1.85,.8,0,-8,att=1.4,rel=.04); T.hit("perc","cresl",30.9,.7,0,-11)
    for i,d in enumerate((1,3,5,8,10,12,15,17)): T.note("harp","harp",sj(d),33.0+i*.062,2.4,.65,.3,-3,rel=.7)
    T.hit("drum","bd",33.5,1,0,0); T.hit("perc","cym",33.5,.85,.1,-8); T.hit("drum","gong",33.5,.6,0,-11); T.hit("perc","bell",33.55,.6,.4,-14)
    for h,t,l in((D,33.5,1.5),([7,11,2],35,1.5),([9,1,4],36.5,1.5)):
        strings(T,h,t,l,.8,-2)
        for i,x in enumerate(h): T.note("br","tbn",(50+(x-2)%12)-(12 if i==0 and (x-2)%12<8 else 0),t,l,.75,.3,-6,rel=.25,att=.03)
        T.note("drum","timp",38 if h[0]!=9 else 45,t,1.4,.7,.1,-5)
        for q in range(6): T.hit("perc",("dum","tak","tak","dums","tak","tak")[q],t+q*.25,.7 if q%3==0 else .45,.15,-9)
    u=33.5
    for d,l in((5,1),(6,.25),(7,.25),(8,1),(9,.25),(8,.25),(7,.5),(9,1)): 
        for k,o,db in(("horn",0,0),("tpt",0,-7),("vn",12,-3)): T.note("br",k,sj(d)+o,u,l*.97,.88,(-.25,.2,-.4)[("horn","tpt","vn").index(k)],db,rel=.2,att=.02,early=.02)
        u+=l
    T.note("low","troll",45,37.2,.8,.9,0,-7,att=.5,rel=.04); T.hit("perc","cres",36.9,.7,0,-11)
    # ۳۸ نام بازی: کوبش و آکورد پایان
    t=38.0+.35; T.hit("drum","bd",t,1,0,2); T.hit("drum","bds",t+.02,1,0,0); T.hit("perc","cym",t,.9,.1,-7); T.hit("drum","gong",t,.8,0,-8)
    for m in(38,45,50,54,57): T.note("br","tbn" if m<55 else "horn",m,t,3.4,.95,.2,-3,rel=1.2,att=.015)
    for m in(62,69,74): T.note("br","tpt" if m<74 else "vn",m,t,3.2,.85,-.2,-5,rel=1.2,att=.015)
    strings(T,D,t,5.5,.8,-1); T.riz(74,t,2.6,.6,-4)
    for i,d in enumerate((8,10,12,15,17,19,22)): T.note("harp","harp",sj(d),t+.9+i*.1,2.6,.55,.3,-5,rel=.8)
    for i,(d,l) in enumerate(((5,1.0),(3,.5),(2,.5),(1,3.0))): T.note("ney","ney",sj(d)+0,t+3.2+(0,1.0,1.5,2.0)[i],l,.55,.05,-2,rel=.5,att=.05)
    return T
# میکس: (شدت، بیلدآپ ریورب بزرگ، ریورب کوچک، برش پایین)
MIX={"str":(0,.28,.05,45),"harp":(1.5,.26,.08,60),"santur":(-1.5,.17,.14,170),"mel":(3,.25,.05,120),"ney":(5,.30,.10,170),"perc":(6,.10,.12,55),"low":(6,.2,0,28),"ost":(0,.14,.10,45),"bass":(0,.06,.05,34),"tar":(2.5,.10,.14,110),
"X_drum":(6,.17,.08,30),"X_brass":(0,.24,.06,60),"X_str":(-1,.24,.06,150),"drum":(5,.17,.08,30),"brass":(0,.24,.06,60),"br":(0,.24,.06,60),"solo":(0,.28,.08,160)}
def mix(T,names=None):
    o=np.zeros((T.n,2))
    for k,x in T.st.items():
        if names is not None and not names(k): continue
        g,wb,ws,hp=MIX[k]
        if T.loop: x=filt(np.concatenate([x[-SR:],x]),"high",hp)[SR:]
        else: x=filt(x,"high",hp)
        if k in("perc","X_drum","drum","ost"): x=comp(x,-20,2.2,.02,.12,T.loop)
        if k=="santur": x=shelf(x,5200,-3.0) # تیزی گوش‌خراش فلز
        o+=10**(g/20)*(x+wb*verb(filt(x,"high",160,1),IRB,T.loop)+ws*verb(x,IRS,T.loop))
    return o
def master(x,tgt,loop,g=None,limp=True):
    x=shelf(shelf(x,90,1.0,False),7000,1.5); x=comp(x*(1 if g is None else 1),-14,1.8,.03,.25,loop)
    sf.write("t.wav",x*.3/np.abs(x).max(),SR,subtype="FLOAT"); l,_=lufs("t.wav"); G=.3/np.abs(x).max()*10**((tgt-l)/20)
    return limit(x*G)
if __name__=="__main__":
    os.makedirs("m",exist_ok=True); n=sys.argv[1]
    os.makedirs("w_"+n,exist_ok=True); src=globals()[n](); os.chdir("w_"+n)
    print(n,"sec",src.n/SR,{k:round(20*np.log10(np.sqrt((v**2).mean())+1e-9),1) for k,v in src.st.items()})
    if n=="battle":
        a=mix(src,lambda k:k[0]!="X"); b=mix(src,lambda k:k[0]=="X"); A=master(a,-20.5,True); B_=master(b,-24,True)
        S=limit(A+B_); sf.write("../m/battle.wav",A,SR); sf.write("../m/battle_high.wav",B_,SR); sf.write("../m/battle_sum.wav",S,SR); fs=["battle","battle_high","battle_sum"]
    else:
        x=master(mix(src),{"menu":-19,"boss":-19,"win":-15,"lose":-18,"prologue":-17}[n],src.loop)
        if not src.loop: x[-int(1.2*SR):]*=np.linspace(1,0,int(1.2*SR))[:,None]**1.5
        sf.write(f"../m/{n}.wav",x,SR); fs=[n]
    for f in fs: print(f,lufs(f"../m/{f}.wav"))
