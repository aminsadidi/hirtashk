import numpy as np, soundfile as sf, subprocess, re, glob, os
from scipy.signal import resample_poly, fftconvolve, butter, sosfilt
SR=44100
def load(p):
    if p.endswith(".mp3"):
        r=subprocess.run(["ffmpeg","-v","error","-i",p,"-ac","2","-ar",str(SR),"-f","f32le","-"],capture_output=True).stdout
        return np.frombuffer(r,np.float32).reshape(-1,2).astype(np.float64)
    x,s=sf.read(p,always_2d=True)
    if x.shape[1]==1: x=np.repeat(x,2,1)
    x=x[:,:2]
    if s!=SR:
        from math import gcd; g=gcd(SR,s); x=resample_poly(x,SR//g,s//g,axis=0)
    return x
def trim(x,db=-45):
    m=np.abs(x).max(1); t=m.max()*10**(db/20); i=np.nonzero(m>t)[0]
    return x[max(0,i[0]-60):] if len(i) else x
def f0(x,lo=30,hi=2200):
    """زیر و بمی با خودهمبستگی نرمال‌شده؛ برگشت (هرتز، اطمینان)"""
    m=x.mean(1); n=min(len(m),SR//2); m=m[:n]*np.hanning(n)
    S=np.abs(np.fft.rfft(m,2*n))**2; a=np.fft.irfft(S); w=np.fft.irfft(np.abs(np.fft.rfft(np.hanning(n),2*n))**2)
    a=a[:n]/np.maximum(w[:n],w[0]*.02); a/=a[0]
    l0,l1=int(SR/hi),min(int(SR/lo),n-2); seg=a[l0:l1]
    pk=[i for i in range(1,len(seg)-1) if seg[i]>seg[i-1] and seg[i]>=seg[i+1]]
    if not pk: return 0,0
    best=max(seg[i] for i in pk); i=next(i for i in pk if seg[i]>.9*best)+l0
    d=(a[i-1]-a[i+1])/(2*(a[i-1]-2*a[i]+a[i+1])+1e-12); return SR/(i+d),best
midi=lambda f:69+12*np.log2(f/440)
def filt(x,kind,fc,o=2):
    return sosfilt(butter(o,np.array(fc)/(SR/2),kind,output="sos"),x,axis=0)
