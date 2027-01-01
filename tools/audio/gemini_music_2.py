# نبرد دوم، غول، داستان و یلدا را از فایل‌های جمنای می‌برد: python gemini_music_2.py <پوشه‌ی mp3ها>
# هر فایل یک دور کامل است و بی‌درز از ثانیه‌ی صفر تکرار می‌شود: شروع روی ضرب، پایان با محو کوتاه به همان ضرب.
import numpy as np,subprocess,os,sys
SR=44100; O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/audio/music/')
def load(n): return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f'{sys.argv[1]}/{n}.mp3','-ac','2','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout,np.float32).reshape(-1,2).copy()
ff=['ffmpeg','-hide_banner','-nostats','-y','-f','f32le','-ac','2','-ar',str(SR),'-i','-']
def lufs(y): return float(subprocess.run(ff+['-af','ebur128','-f','null','-'],input=y.astype(np.float32).tobytes(),capture_output=True).stderr.decode().split('I:')[-1].split('LUFS')[0])
def enc(y,n,br): subprocess.run(ff+['-map_metadata','-1','-c:a','libvorbis','-b:a',br,O+n+'.ogg'],input=y.astype(np.float32).tobytes(),check=True,capture_output=True); print(n,'peak',round(float(abs(y).max()),2),os.path.getsize(O+n+'.ogg')//1024,'KB')
db=lambda v:round(float(20*np.log10(np.sqrt((v*v).mean())+1e-9)),1)
def env(m): h=220; e=np.log1p(100*np.sqrt((m[:len(m)//h*h].reshape(-1,h)**2).mean(1))); return np.maximum(e[3:]-e[:-3],0),h
def cut(n,at,bar,length,target):
    x=load(n); m=x.mean(1); a=int((at-bar/2)*SR); d,h=env(m[a:a+int(bar*SR)]); i=a+(int(d.argmax())+1)*h-int(.01*SR) # قوی‌ترین ضرب همان میزان
    w=int(2*SR); r=int(.04*SR); s=int(length*SR); A=m[i:i+w]; c=[float(np.dot(m[i+s+k:i+s+k+w:4],A[::4])) for k in range(-r,r,8)]; s+=-r+8*int(np.argmax(c)) # طول دور، دقیق‌شده روی خود موج
    y=x[i:i+s].copy(); f=int(.03*SR); k=np.linspace(0,1,f)[:,None]; y[-f:]=y[-f:]*np.sqrt(1-k)+x[i-f:i]*np.sqrt(k)
    y*=10**((target-lufs(y))/20); j=y.mean(1); print(n,'from',round(i/SR,3),'len',round(s/SR,3),'seam',db(y[-SR:]),db(y[:SR]),'step',round(float(abs(j[0]-j[-1])),4)); return y
b=cut('battle_b_4',25.4,2.4,76.8,-19.5); n=len(b); F=np.fft.rfft(b,axis=0); q=np.maximum(np.fft.rfftfreq(n,1/SR),1); k=np.clip(np.log2(q/1100)/np.log2(3500/1100),0,1); k=k*k*(3-2*k)
low=np.fft.irfft(F*(10**(-7.5*k/20))[:,None],n,axis=0); enc(low,'battle_b','92k'); enc(b-low,'battle_b_high','64k')
enc(cut('boss_3',36.3,3.0,72.0,-19.5),'boss','96k'); enc(cut('story_1',22.2,4.0,64.0,-21.5),'story','72k'); enc(cut('yalda_1',40.8,3.0,60.0,-19.5),'yalda','80k')
