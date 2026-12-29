import sys,zlib
from eng import *
from songs import SHUR,HOM,scale
class S(Track):
    def __init__(s,sec,seed): super().__init__(sec,seed,False)
    def raw(s,i,t,a=0,b=None,db=0,rate=1,lo=None,hi=None,fi=.003,fo=.06,p=0,rev=False,win=.05):
        x=load(f"src/fs/{i}.mp3"); x=x[int(a*SR):None if b is None else int(b*SR)].copy()
        if lo: x=filt(x,"high",lo)
        if hi: x=filt(x,"low",hi)
        x=norm(x,win)
        if rev: x=x[::-1].copy()
        if rate!=1: x=resamp(x,rate,10**9)
        n=len(x); q=min(n,int(fi*SR)); x[:q]*=np.linspace(0,1,q)[:,None]; q=min(n,int(fo*SR)); x[-q:]*=np.linspace(1,0,q)[:,None]
        s.add("fx",pan(x,p,.9),t,10**(db/20))
    def sub(s,t,f1=95,f2=38,d=.5,db=0,k=14):
        u=np.arange(int(d*SR))/SR; f=f2+(f1-f2)*np.exp(-k*u); y=np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-5*u/d)*np.minimum(1,u/.003)
        y=np.tanh(1.6*y)*.14; s.add("fx",np.stack([y,y],1),t,10**(db/20)) # کمی اشباع، تا روی بلندگوی کوچک گوشی هم حس شود
    def air(s,t,d,f0_,f1_,db=0,shape=1.5):
        n=int(d*SR); w=s.r.standard_normal((n,2)); u=np.linspace(0,1,n); o=np.zeros((n,2)); z=np.zeros(2); y=np.zeros(2); 
        F=np.fft.rfft(w,axis=0); fr=np.fft.rfftfreq(n,1/SR); K=8
        for k in range(K): # نوار نویز لغزان
            c=f0_*(f1_/f0_)**(k/(K-1)); g=np.exp(-.5*(np.log2(np.maximum(fr,1)/c)/.45)**2); e=np.exp(-.5*((u-(k+.5)/K)/(.75/K))**2); o+=np.fft.irfft(F*g[:,None],n,axis=0)*e[:,None]
        o*=(u**shape*np.minimum(1,(1-u)*6))[:,None]; s.add("fx",norm(o),t,10**(db/20))
    def gliss(s,ds,t,dt,vel=.5,db=-4,sc=SHUR,root=74,ring=1.0,acc=0):
        f=scale(root,sc)
        for i,d in enumerate(ds): s.santur(f(d),t,vel+.02*i,db=db,ring=ring); t+=dt*(1-acc*i/len(ds))
def bigdrum(T,t,db=0,rate=1): T.hit("fx","bd",t,.8,0,db,rate=rate); T.hit("fx","dum",t,.8,0,db-2); T.sub(t,100,40,.55,db-1)
def card_place(T,v):
    T.raw(692828,0,0,.12,-5,rate=[.62,.58,.66][v],fo=.04); T.hit("fx","mut",0,.8,0,-1,rate=[.72,.68,.76][v]); T.sub(.0,130,55,.22,1,20); T.raw(84322,0,.55,.68,-9,rate=1.15,fo=.05); T.hit("fx","jings",.012,.4,0,-23)
def card_reveal(T,v):
    T.raw(638697,0,.45,.75,-7,rate=1.15,fo=.08); T.air(0,.22,500,4500,-9); T.santur([74,77,81][v],.13,.7,db=0,ring=.9); T.santur([81,84,86][v],.15,.5,db=-5,ring=.9)
def card_slam(T,v): bigdrum(T,0,0,[1,1.07,.94][v]); T.raw(692828,0,0,.1,-6,rate=.5); T.raw(554367,0,[0,2.98,6.29][v],[.35,3.3,6.6][v],-13,rate=.8,lo=300,fo=.15)
def card_move(T,v): T.raw(638697,0,.07,.42,-2,rate=1.25,fo=.1); T.raw(692828,.2,0,.1,-9,rate=.8)
def card_return(T,v): T.raw(638697,0,.1,.45,-3,rate=1.35,rev=True,fi=.02); T.raw(66220,.24,0,.1,-14,rate=.9)
def card_hide(T,v): T.raw(638697,0,.1,.6,-2,rate=.8,hi=1500,fo=.15); T.raw(830856,.05,.05,.3,-2)
def power_up(T,v):
    b=[0,2,4][v]; T.gliss([1+b//2,3+b//2,5+b//2,8+b//2],0,.055,.6,-1,ring=.8); T.air(0,.3,700,5000,-13); T.hit("fx","jings",.17,.6,0,-16)
def power_down(T,v): T.gliss([6,5,3,1],0,.075,.55,-3,root=62,ring=.7); T.sub(.2,90,45,.35,-1); T.hit("fx","mut",.2,.6,0,-6,rate=.6)
def destroy(T,v): T.raw(554367,0,[2.98,4.52][v],[3.9,5.5][v],1,rate=.72,fo=.3); T.raw(465807,0,0,.8,-3,rate=1,fo=.3); T.sub(0,85,34,.6,1); T.hit("fx","bd",0,.9,0,0)
def rajaz(T,v):
    T.raw(714562,.0,.35,2.1,1,rate=1.12,fi=.02,fo=.7,win=.3); 
    for m,db in((50,-1),(57,-3),(38,-2)): T.note("fx","horn" if m>45 else "tbn",m,.03,1.35,.95,0,db,rel=.5,att=.02)
    bigdrum(T,0,3); bigdrum(T,.42,1); bigdrum(T,.63,4); T.hit("fx","gongs",.63,.6,0,-12)
def farman(T,v):
    T.hit("fx","gong",0,.8,0,-3); bigdrum(T,0,0); T.raw(465807,0,0,.35,-8); T.gliss([1,3,5,8,10,12,15],.18,.05,.5,-4,root=62,ring=1.3); T.hit("fx","bell",.35,.6,.2,-13)
    for m in(50,57,62,66): T.note("fx","horn",m,.12,1.0,.7,0,-8,rel=.6,att=.1)
def farman_fizzled(T,v): T.hit("fx","mut",0,.7,0,0,rate=.6); T.gliss([4,3,1],.03,.09,.45,-5,root=62,ring=.4)
def turn_start(T,v): T.hit("fx","dum",0,.9,0,3); T.hit("fx","jing",.0,.7,0,-10); T.hit("fx","tak",.16,.7,.1,-2); T.hit("fx","jing",.16,.5,.1,-14); T.santur(74,.16,.6,db=-3,ring=.9); T.santur(81,.17,.5,db=-6,ring=.9); T.sub(0,95,48,.35,-1)
def end_turn(T,v): T.raw(692828,0,0,.1,-2,rate=.7); T.hit("fx","dums",.0,.75,0,0); T.hit("fx","anvil",.03,.3,0,-19); T.santur(69,.02,.5,db=-7,ring=.6)
def match_found(T,v): # ضربه‌ی اصلی در ۰٫۶ ثانیه، هم‌زمان با کوبیدن ستاره‌ی «در برابر»
    t=.6; T.raw(107589,0,.15,.75,-3); T.raw(320521,.05,0,.6,-8,fo=.2,rate=1.06)
    for i in range(7): T.hit("fx","tak" if i%2 else "dum",.12+i*.066,.45+.06*i,(-.2,.2)[i%2],-3)
    T.raw(591155,t,.08,2.0,-3,fo=.8); T.raw(442769,t,0,.6,-6,fo=.3); bigdrum(T,t,5); T.hit("fx","cym",t,.7,0,-13)
    for m in(38,45,50,57): T.note("fx","tbn",m,t,.8,.95,0,-5,rel=.5,att=.01)
def retreat(T,v): T.raw(638697,0,.05,.7,-4,rate=.75); T.note("fx","horn",57,.1,.4,.5,0,-2,rel=.2,att=.04); T.note("fx","horn",53,.5,.7,.5,0,-3,rel=.4,att=.04); T.hit("fx","bds",.5,.6,0,0)
def timer_tick(T,v): T.raw(692828,0,0,.1,0,rate=1.05); T.hit("fx","mut",0,.4,0,-8)
def invalid(T,v): T.hit("fx","mut",0,.6,0,0,rate=.7); T.hit("fx","mut",.1,.55,0,-1,rate=.62); T.raw(692828,.1,0,.08,-9,rate=.45)
def error(T,v): invalid(T,v); T.santur(62,.0,.45,db=-6,ring=.35); T.santur(63.5,.1,.45,db=-6,ring=.4)
def button(T,v): T.raw(692828,0,0,.09,0,rate=[1.0,1.06][v],fo=.03); T.hit("fx","mut",0,.3,0,-9,rate=1.3); T.santur(86,.004,.25,db=-17,ring=.25)
def tab(T,v): T.raw(692828,0,0,.08,-2,rate=1.25,fo=.03); T.raw(828802,.01,.05,.2,-10,rate=1.4)
def select(T,v): T.raw(692828,0,0,.08,-4,rate=1.1,fo=.03); T.santur(81,.01,.5,db=-4,ring=.6); T.santur(86,.07,.45,db=-6,ring=.6)
def toggle(T,v): T.raw(692828,0,0,.06,-2,rate=1.4,fo=.02); T.raw(66220,.045,0,.08,-7,rate=1.2,fo=.04)
def back(T,v): T.raw(692828,0,0,.08,-2,rate=.85,fo=.03); T.raw(638697,.0,.1,.3,-11,rate=1.5,rev=True)
def zoom(T,v): T.raw(638697,0,.1,.5,-5,rate=1.1,fo=.12); T.air(0,.2,400,2500,-10); T.santur(74,.12,.35,db=-9,ring=.5)
def coins(T,v):
    T.raw([575584,519645][v],0,[4.9,6.0][v],[6.1,7.3][v],2,lo=250,fo=.45,rate=.92); T.raw(575584,.12,8.0,9.0,-3,lo=250,fo=.4,rate=.8,p=.3); T.raw(575584,.3,12.6,13.5,-5,lo=300,fo=.4,p=-.3); T.hit("fx","mut",0,.5,0,-9,rate=.7)
def purchase(T,v): coins(T,0); T.gliss([1,3,5,8],.25,.07,.5,-3,ring=1.2); T.hit("fx","jing",.46,.5,0,-15)
def reward(T,v): T.hit("fx","dum",0,.7,0,-2); T.gliss([1,5,8,10,12],0,.07,.55,-1,sc=[0,2,4,5,7,9,11],root=74,ring=1.4); T.hit("fx","bell",.3,.5,.2,-13); T.raw(575584,.25,5.0,5.8,-9,lo=300,fo=.4)
def mission(T,v): T.hit("fx","dum",0,.8,0,0); T.hit("fx","jing",0,.6,0,-13); T.gliss([1,3,5,8],0,.09,.6,0,sc=[0,2,4,5,7,9,11],root=74,ring=1.4)
def gem(T,v): T.raw(614832,.0,0,1.2,-3,rate=.84,fo=.5); T.raw(614832,.12,0,1.2,-6,rate=1.12,fo=.5,p=.3); T.raw(878614,.05,0,1.6,-6,fo=.5); T.sub(0,80,45,.4,-3); T.hit("fx","bell",.2,.5,-.2,-15)
def chest_shake(T,v): # لرزش بسته: خش‌خش فویل و ضربه‌ی خفه
    T.raw(337524,0,[1.6,2.6,3.9][v],[2.0,3.0,4.3][v],0,lo=500,fo=.12); T.hit("fx","mut",0,.7,0,-3,rate=.6); T.sub(0,85,50,.25,-3); T.air(0,.35,300+150*v,1500+700*v,-13)
def pack_tear(T,v): # یک بخش از بالای بسته پاره می‌شود (لمس اول و دوم)
    T.raw(590363,0,[.03,.16][v],[.3,.5][v],2,rate=[1.08,.98][v],fo=.08); T.raw(337524,.06,[1.6,2.6][v],[1.95,3.0][v],-6,lo=600,fo=.1); T.hit("fx","mut",0,.7,0,-3,rate=.6); T.sub(0,90,48,.28,-2); T.air(.05,.4,500+300*v,2200+1200*v,-10)
def chest_open(T,v): # پاره شدن بسته و بیرون زدن نور
    T.raw(590363,0,.03,.6,2,rate=.95,fo=.15); T.raw(431219,.05,7.2,7.8,-3,lo=400,fo=.2); T.raw(260555,.18,.1,1.8,-5,fo=.7); bigdrum(T,.24,1); T.hit("fx","bell",.26,.7,.2,-9); T.gliss([1,3,5,8,10,12,15],.26,.04,.5,-4,ring=1.4)
def tier_up(T,v):
    T.note("fx","troll",38,0,.75,.8,0,-6,att=.5,rel=.08); T.hit("fx","cres",-.75,.7,0,-10); t=.8; bigdrum(T,t,3); T.hit("fx","cym",t,.6,0,-14)
    for m in(50,57,62,66,69): T.note("fx","horn" if m<62 else "tpt",m,t,1.0,.8,0,-6 if m<62 else -11,rel=.6,att=.015)
    T.gliss([1,3,5,8,10,12,15],t,.045,.55,-3,sc=[0,2,4,5,7,9,11],ring=1.5); T.hit("fx","bell",t+.1,.6,.2,-12)
def legendary(T,v): # کارت افسانه‌ای از بسته: ضربه همان لحظه‌ی اول
    bigdrum(T,0,3); T.hit("fx","cym",0,.6,0,-13); T.hit("fx","gongs",0,.6,0,-12); T.gliss([1,3,5,8,10,12,15],0,.045,.55,-3,sc=[0,2,4,5,7,9,11],ring=1.6); T.hit("fx","bell",.08,.6,.2,-10)
    for m in(50,57,62,66,69): T.note("fx","horn" if m<62 else "tpt",m,0,1.0,.8,0,-6 if m<62 else -11,rel=.6,att=.015)
def opponent_away(T,v): T.note("fx","horn",57,0,.35,.4,0,-2,rel=.2,att=.04); T.note("fx","horn",50,.35,.7,.4,0,-2,rel=.5,att=.04)
def opponent_back(T,v): T.note("fx","horn",50,0,.25,.5,0,-2,rel=.15,att=.03); T.note("fx","horn",57,.25,.6,.55,0,-1,rel=.5,att=.03); T.hit("fx","dums",.25,.6,0,-2)
def climax(T,v): # نوبت آخر: هشدار حماسی
    bigdrum(T,0,3); bigdrum(T,.5,4); T.hit("fx","gongs",.5,.6,0,-9); T.hit("fx","cres",-.95,.6,0,-10)
    for m in(38,45,50): T.note("fx","tbn",m,.5,1.0,.95,0,-3,rel=.6,att=.02)
def verdict_win(T,v): bigdrum(T,0,2); T.santur([69,74,78][v],.0,.7,db=0,ring=1.0); T.santur([81,86,90][v],.02,.5,db=-6,ring=1.0); T.hit("fx","jing",0,.6,0,-13)
def verdict_lose(T,v): T.hit("fx","bds",0,.8,0,2,rate=.85); T.hit("fx","mut",0,.6,0,-4,rate=.5); T.sub(0,75,38,.45,0)
# --- ورود هشت کارت افسانه‌ای: ضربه‌ی اصلی در ثانیه‌ی ۰٫۴۵، هم‌زمان با کوبیدن کارت
H_=.45
def hero(T,db=0): bigdrum(T,H_,5+db); T.raw(512389,H_,.03,1.6,-1+db,fo=.8); T.hit("fx","cym",H_,.6,0,-15+db)
def hero_simorgh(T,v): T.raw(596541,0,.95,1.5,-1,rate=.85,fo=.1); T.raw(596541,.4,1.7,2.2,-3,rate=.85); T.raw(697363,.12,0,1.9,-2,rate=.72,fo=.7); T.raw(244926,H_,.3,2.2,-3,fo=1.0); hero(T,-2); T.gliss([1,3,5,8,10,12,15],H_,.045,.5,-5,ring=1.5); T.hit("fx","bell",H_+.1,.6,.2,-11)
def hero_rostam(T,v): # زور زدن کوتاه پهلوان، چرخش گرز، ضربه
    T.raw(268227,0,.3,.75,-3,rate=.7,hi=3000); T.raw(661242,.2,.05,.75,4,rate=.86,fo=.15,win=.1); hero(T,1); T.raw(465807,H_,0,.85,0,rate=.8,fo=.3); T.raw(554367,H_+.02,2.98,3.9,-5,rate=.6,fo=.4); T.raw(442769,H_,0,.6,-9,rate=.7,fo=.3)
def hero_arash(T,v): T.air(0,.42,250,900,-9); T.raw(179996,.18,.25,.36,-1,rate=.9); T.raw(393811,.27,0,.21,-2,rate=.9); T.raw(321129,H_,.23,1.6,2,fo=.6); hero(T,-4); T.raw(118934,H_,.9,2.6,-7,fo=.9)
def hero_kourosh(T,v):
    hero(T,0); T.raw(465807,0,0,.45,-9,rate=.7)
    for m in(50,57,62,66,69): T.note("fx","horn" if m<60 else "tpt",m,H_,1.3,.9,0,-3 if m<60 else -9,rel=.8,att=.012)
    T.hit("fx","gong",H_,.7,0,-7); T.gliss([1,3,5,8],H_+.1,.09,.5,-6,sc=[0,2,4,5,7,9,11],ring=1.4)
def hero_dariush(T,v): # مهر سلطنتی و کوبه‌ی سنگی
    T.raw(465807,.0,0,.4,-5,rate=.9); hero(T,1); T.raw(465807,H_,0,.85,0,rate=.65,fo=.3); T.hit("fx","anvil",H_,.7,0,-13); T.hit("fx","gong",H_,.8,0,-5)
    for m in(38,45,50,54): T.note("fx","tbn",m,H_+.02,1.2,.9,0,-5,rel=.8,att=.02)
def hero_nader_shah(T,v): T.raw(197212,-.05,.25,1.1,-5,rate=1.25); T.raw(448002,H_,.15,3.0,3,fo=1.2,rate=.85); hero(T,1); T.raw(320521,H_+.12,0,1.5,-9,fo=.6)
def hero_amir_kabir(T,v): # کوبیدن مهر فرمان، شکوه زهی و هورن، هارپ رو به بالا
    T.note("fx","troll",38,0,.42,.6,0,-13,att=.3,rel=.04); hero(T,-1); T.hit("fx","anvil",H_,.6,0,-16); T.hit("fx","gongs",H_,.6,0,-13)
    for m in(50,57,62,65): T.note("fx","horn",m,H_,1.2,.85,-.1,-5,rel=.8,att=.012)
    for m in(38,45): T.note("fx","tbn",m,H_,1.0,.85,.2,-6,rel=.7,att=.012)
    for i,m in enumerate((62,65,69,74,77,81,86)): T.note("fx","harp",m,H_+.1+i*.06,1.4,.7,.3,-5,rel=.6)
    T.santur(74,H_,.7,db=-3,ring=1.6); T.santur(81,H_+.02,.55,db=-6,ring=1.6)
def hero_mirza_kuchak_khan(T,v): # باد جنگل، ندای نی و طبل
    T.air(0,.45,300,1600,-5); hero(T,-1); T.hit("fx","dum",H_+.32,.7,-.2,-1); T.hit("fx","dum",H_+.48,.8,.2,0); T.hit("fx","bd",H_+.64,.8,0,-1)
    for m,t,d in((74,0,.28),(77,.3,.16),(76,.47,.16),(74,.64,1.0)): T.note("fx","ney",m,H_+.04+t,d,.85,.05,-1,rel=.12 if d<.5 else .7,att=.025)
    for m in(50,57,62): T.note("fx","horn",m,H_,1.5,.6,0,-9,rel=.7,att=.05)
# شناسه: (طول، تعداد حالت، بلندی لحظه‌ای بیشینه LUFS، سهم ریورب)
L={"button":(.4,2,-27,0),"tab":(.35,1,-27,0),"select":(.9,1,-23,.05),"toggle":(.35,1,-27,0),"back":(.45,1,-26,0),"zoom":(.8,1,-23,.06),"invalid":(.55,1,-22,.02),"error":(.8,1,-21,.05),"timer_tick":(.3,1,-24,.02),
"card_place":(.6,3,-17,.03),"card_move":(.55,1,-22,.02),"card_return":(.55,1,-23,.02),"card_hide":(.9,1,-21,.05),"card_reveal":(1.2,3,-18,.08),"card_slam":(1.1,3,-15,.06),"power_up":(1.2,3,-18.5,.09),"power_down":(1.1,1,-18.5,.08),"destroy":(1.5,2,-15,.08),
"rajaz":(2.8,1,-13.5,.12),"farman":(2.6,1,-14.5,.12),"farman_fizzled":(.9,1,-20,.06),"turn_start":(1.2,1,-17.5,.08),"end_turn":(.8,1,-19,.04),"match_found":(2.8,1,-13.5,.1),"retreat":(1.7,1,-19,.12),"opponent_away":(1.6,1,-21,.15),"opponent_back":(1.5,1,-20,.12),
"coins":(1.5,2,-18,.03),"purchase":(1.9,1,-17,.06),"reward":(2.0,1,-16.5,.1),"mission":(1.9,1,-16.5,.1),"gem":(2.0,1,-16.5,.12),"chest_shake":(.6,3,-20,.03),"pack_tear":(.75,2,-17,.05),"chest_open":(2.2,1,-14.5,.1),"tier_up":(2.9,1,-13.5,.12),"legendary":(2.6,1,-13.5,.12),"climax":(2.3,1,-14,.12),"verdict_win":(1.4,3,-16,.09),"verdict_lose":(1.0,1,-18,.07)}
for k in "simorgh rostam arash kourosh dariush nader_shah amir_kabir mirza_kuchak_khan".split(): L["hero_"+k]=(2.8,1,-12.5,.1)
L["hero_rostam"]=(2.6,1,-13.5,.12)
def mom(x):
    from scipy.signal import lfilter
    y=lfilter([1.53512485958697,-2.69169618940638,1.19839281085285],[1,-1.69065929318241,.73248077421585],np.vstack([x,np.zeros((SR//2,2))]),axis=0); y=lfilter([1,-2,1],[1,-1.99004745483398,.99007225036621],y,axis=0)
    c=np.cumsum((y**2).sum(1)); w=int(.4*SR); return -.691+10*np.log10(max((c[w:]-c[:-w]).max()/w,1e-12))
def lim1(x,c=.84): x=np.vstack([np.zeros((400,2)),x,np.zeros((400,2))]); return limit(x,c)[400:-400]
def make(k,v):
    sec,n,tgt,wet=L[k]; T=S(sec+.4,zlib.crc32(f"{k}{v}".encode())); globals()[k](T,v); x=T.st["fx"]
    if wet: x=x+wet*verb(filt(x,"high",200,1),IRB,False)+wet*.6*verb(x,IRS,False)
    x=filt(x,"high",32); x=comp(x,-16,2,.005,.09,False); m=np.abs(x).max(1); i=int(np.argmax(m>m.max()*10**(-40/20))); x=x[max(0,i-40):][:int(sec*SR)]
    for _ in range(3): x=lim1(x*10**((tgt-mom(x))/20)) # پس از محدودکننده دوباره سنجیده می‌شود
    e=np.abs(x).max(1); j=len(e)-int(np.argmax(e[::-1]>10**(-54/20))); x=x[:j]; q=min(len(x)//3,int(.12*SR)); x[-q:]*=np.linspace(1,0,q)[:,None]**1.5
    sf.write(f"s/{k}{'' if v==0 else '_%d'%(v+1)}.wav",x,SR); return f"{k}{v+1} {len(x)/SR:.2f}s M{mom(x):.1f}/{tgt} pk{20*np.log10(np.abs(x).max()):.1f}"
if __name__=="__main__":
    os.makedirs("s",exist_ok=True); w,n=int(sys.argv[1]),int(sys.argv[2]); J=[(k,v) for k in L for v in range(L[k][1])]
    only=sys.argv[3:]
    for i,(k,v) in enumerate(J):
        if only and k not in only: continue
        if i%n==w: print(make(k,v),flush=True)
