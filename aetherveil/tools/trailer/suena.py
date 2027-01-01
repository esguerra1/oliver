# Mezcla: música con sus cortes, narrador, voces de los jefes, golpes y el sonido real de cada toma.
import os,subprocess,numpy as np,wave
T=os.environ['TRAILER']+'/'; G=os.getcwd()+'/assets/'; SR=44100
exec(open(T+'guion.py').read())
N=int((TOTAL+.5)*SR); db=lambda x:10**(x/20)
def rd(p,s=0,d=None,af=None):
    c=['ffmpeg','-v','error']+(['-ss',f'{s:.4f}'] if s else [])+(['-t',f'{d:.4f}'] if d else [])+['-i',p]+(['-af',af] if af else [])+['-ac','2','-ar',str(SR),'-f','f32le','-']
    return np.frombuffer(subprocess.run(c,capture_output=True,check=True).stdout,np.float32).reshape(-1,2).copy()
def fade(a,i,o):
    i=int(i*SR);o=int(o*SR)
    if i: a[:i]*=np.linspace(0,1,i)[:,None]
    if o: a[-o:]*=np.linspace(1,0,o)[:,None]**1.5
    return a
def add(b,a,t,g=0):
    k=int(t*SR); a=a[:max(0,N-k)]; b[k:k+len(a)]+=a*db(g)
mus=np.zeros((N,2),np.float32); fx=mus.copy(); voz=mus.copy(); real=mus.copy()
for t,f,s,d,g,i,o in MUSIC: add(mus,fade(rd(G+'music/'+f+'.ogg',s,d),i,o),t,g)
for t,f,g,*r in FX: 
    p=r[0] if r else 1; add(fx,rd(G+f+'.ogg',af=f'asetrate={int(SR*p)},aresample={SR}' if p!=1 else f'aresample={SR}'),t,g)
for s in SHOTS:
    if s.get('a') is None: continue
    w=T+s['k']+'/f.wav'; add(real,fade(rd(w,s['f']/60,s['d']),.02,.05),s['t'],s['a'])
for t,i,g in NARR: x=np.load(T+f'voz/n{i}.npy'); add(voz,np.stack([x,x],1),t,g)
for t,f,g,s,d in BOSSV: add(voz,fade(rd(G+'voice/'+f+'.ogg',s,d),.02,.12),t,g)
# La voz manda: lo demás baja cuando alguien habla.
e=np.abs(voz).max(1); k=int(.12*SR); e=np.convolve(e,np.ones(k)/k,'same'); duck=1-.58*np.clip(e/.10,0,1); k=int(.15*SR); duck=np.convolve(duck,np.ones(k)/k,'same')[:,None]
m=mus*duck+(fx*.9+real)*(.35+.65*duck)+voz
m=np.tanh(m*1.15)/1.0; m[-int(.5*SR):]*=np.linspace(1,0,int(.5*SR))[:,None]
w=wave.open(T+'mezcla.wav','wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((np.clip(m*.9,-1,1)*32767).astype('<i2').tobytes()); w.close()
subprocess.run(['ffmpeg','-v','error','-y','-i',T+'mezcla.wav','-af','loudnorm=I=-14:TP=-1.2:LRA=12','-ar','44100',T+'final.wav'],check=True)
for n in range(0,int(TOTAL),4):
    q=lambda a:20*np.log10(np.sqrt((a[n*SR:(n+4)*SR]**2).mean())+1e-6); print(n,'mus %.0f voz %.0f fx %.0f real %.0f'%(q(mus*duck),q(voz),q(fx),q(real)))
