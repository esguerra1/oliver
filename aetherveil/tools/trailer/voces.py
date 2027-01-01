# El narrador: más grave, con pecho y eco de sala. Un archivo por frase, sin silencios a los lados.
import os,sys,json,numpy as np,subprocess
from pathlib import Path
R=Path(os.getcwd()+'/tools/audio'); sys.path.insert(0,str(R)); sys.dont_write_bytecode=True
import build_audio as b
V=Path(os.environ['TRAILER']+'/voz')
ends=[(0,2.5),(2.72,3.9),(4.15,5.6),(5.78,9.0),(9.28,11.75),(11.92,13.27),(13.45,14.72),(14.92,16.19)]
p=0.9
a=b.read(V/'toma.mp3',1,f"asetrate={44100*p},aresample=44100,atempo={1.0/p:.4f}")
u=b.read(V/'toma.mp3',1,f"asetrate={44100*p/2},aresample=44100,atempo=2.0,atempo={1.0/p:.4f},lowpass=f=300")
n=min(len(a),len(u)); a=a[:n]+u[:n]*0.32
for i,(s,e) in enumerate(ends):
    x=a[int(s*44100):int(e*44100)].copy(); k=int(.02*44100); x[:k]*=np.linspace(0,1,k)[:,None]; x[-k:]*=np.linspace(1,0,k)[:,None]
    size=1323; f=np.convolve(np.abs(x[:,0]),np.ones(size)/size,'same')+1e-4; x*=(np.maximum(f/f.max(),.06)**-.4)[:,None]
    x=b.hall(x,2.2,.30); x*=0.8/np.abs(x).max(); np.save(V/f'n{i}.npy',x[:,0].astype(np.float32)); print(i,round(len(x)/44100,2))
