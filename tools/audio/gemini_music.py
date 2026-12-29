# آهنگ منو و نبرد را از فایل‌های جمنای می‌برد: python gemini_music.py <پوشه‌ی menu_2.mp3 و battle_a_1.mp3>
# مقدمه یک بار می‌زند و تکرار از loop_offset چاپ‌شده است (Music.LOOP_FROM).
import numpy as np,subprocess,os,sys
G=os.path.dirname(os.path.abspath(__file__)); SR=44100
def load(n): return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f'{sys.argv[1]}/{n}','-ac','2','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout,np.float32).reshape(-1,2).copy()
def onset(x,t,r=.25):
    m=x.mean(1); a=int((t-r)*SR); s=m[a:int((t+r)*SR)]; h=220; e=np.log1p(100*np.sqrt((s[:len(s)//h*h].reshape(-1,h)**2).mean(1))); d=np.maximum(e[3:]-e[:-3],0); i=int(d.argmax()); return (a+(i+1)*h)/SR, float(d[i])
O=os.path.join(G,'../../assets/audio/music/'); ff=['ffmpeg','-hide_banner','-nostats','-y','-f','f32le','-ac','2','-ar',str(SR),'-i','-']
db=lambda v:round(float(20*np.log10(np.sqrt((v*v).mean())+1e-9)),1)
def lufs(y): return float(subprocess.run(ff+['-af','ebur128','-f','null','-'],input=y.astype(np.float32).tobytes(),capture_output=True).stderr.decode().split('I:')[-1].split('LUFS')[0])
def enc(y,n,br): print(n,'peak',round(float(abs(y).max()),2)); subprocess.run(ff+['-map_metadata','-1','-c:a','libvorbis','-b:a',br,O+n+'.ogg'],input=y.astype(np.float32).tobytes(),check=True,capture_output=True)
def body(x,s,l,e,f=.03): # از s تا e؛ پایان با محو شدن کوتاه به نقطه‌ی l می‌رسد
    a,q,b=(int(v*SR) for v in(s,l,e)); n=int(f*SR); y=x[a:b].copy(); k=np.linspace(0,1,n)[:,None]
    y[-n:]=y[-n:]*np.sqrt(1-k)+x[q-n:q]*np.sqrt(k); i=int(.02*SR); y[:i]*=np.linspace(0,1,i)[:,None]; return y,(q-a)/SR
m=load('menu_2.mp3'); s,_=onset(m,12.8,.4); s-=.01; h=m.mean(1); t0=max(0,int(np.argmax(abs(h)>.004))/SR-.02)
y,lo=body(m,t0,s,s+102.4); y*=10**((-19-lufs(y))/20); print('menu loop_offset',lo,len(y)/SR,'seam',db(y[-SR:]),db(y[int(lo*SR):int((lo+1)*SR)])); enc(y,'menu','96k')
b=load('battle_a_1.mp3'); bar=85.16109/66; q=2.524-.01
y,lo=body(b,q,q+16*bar,q+88*bar); y*=10**((-19.5-lufs(y))/20); print('battle loop_offset',lo,len(y)/SR,'seam',db(y[-2*SR:]),db(y[int(lo*SR):int((lo+2)*SR)]))
n=len(y); F=np.fft.rfft(y,axis=0); f=np.maximum(np.fft.rfftfreq(n,1/SR),1); k=np.clip(np.log2(f/1100)/np.log2(3500/1100),0,1); k=k*k*(3-2*k); g=10**(-7.5*k/20)
lowp=np.fft.irfft(F*g[:,None],n,axis=0); hi=y-lowp; print('base',lufs(lowp),'full',lufs(y))
enc(lowp,'battle','92k'); enc(hi,'battle_high','64k')
