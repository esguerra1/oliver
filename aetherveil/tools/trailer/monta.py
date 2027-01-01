# monta.py <ancho|alto> : junta tomas, rótulos y sonido. Todo a 480x270 (o 270x480) y al final x4 exacto.
import sys,subprocess,numpy as np,os,json,math
from PIL import Image,ImageDraw,ImageFont
T=os.environ['TRAILER']+'/'; G=os.getcwd()+'/'
mode=sys.argv[1]; W,H=(480,270) if mode=='ancho' else (270,480); FPS=60; SR=44100
exec(open(T+'guion.py').read())
BODY=ImageFont.truetype(G+'assets/fonts/pixelify.ttf',11); TIT=ImageFont.truetype(G+'assets/fonts/silkscreen.ttf',16)
def mask(t,f):
    b=f.getbbox(t); im=Image.new('1',(b[2]+4,b[3]+6)); d=ImageDraw.Draw(im); d.fontmode='1'; d.text((1,1),t,font=f,fill=1); a=np.array(im); return a
def put(fr,m,x,y,col,al,edge=True,k=1,grad=None):
    if k>1: m=np.kron(m,np.ones((k,k),bool))
    if edge:
        p=np.pad(m,1); o=np.zeros_like(p)
        for dx in(-1,0,1):
            for dy in(-1,0,1): o|=np.roll(np.roll(p,dx,1),dy,0)
        blit(fr,o&~p,x-1,y-1,(11,13,20),al)
    blit(fr,m,x,y,col,al,grad)
def blit(fr,m,x,y,col,al,grad=None):
    x=int(round(x)); y=int(round(y)); h,w=m.shape; x0=max(0,x); y0=max(0,y); x1=min(W,x+w); y1=min(H,y+h)
    if x1<=x0 or y1<=y0: return
    mm=m[y0-y:y1-y,x0-x:x1-x]; r=fr[y0:y1,x0:x1]
    c=np.array(col,np.float32) if grad is None else grad[y0-y:y1-y,x0-x:x1-x][mm]
    r[mm]=r[mm]*(1-al)+c*al
def width(m): xs=np.where(m.any(0))[0]; return xs.max()+1 if len(xs) else 0
def center(fr,t,y,col,al,f=BODY,k=1,**kw): m=mask(t,f); put(fr,m,(W-width(m)*k)/2,y,col,al,k=k,**kw)
def wrap(t,room,f=BODY):
    rows=['']
    for w in t.split(' '):
        n=(rows[-1]+' '+w).strip()
        if f.getlength(n)>room and rows[-1]: rows.append(w)
        else: rows[-1]=n
    return rows
def shade(fr,y0,y1,a):
    y0=max(0,int(y0)); y1=min(H,int(y1)); n=y1-y0; v=np.sin(np.linspace(0,math.pi,n))[:,None,None]*a; fr[y0:y1]=fr[y0:y1]*(1-v)+np.array([7,5,14])*v
def ease(x): x=min(max(x,0),1); return x*x*(3-2*x)
cache={}
def frame(z,i,cx=0,cy=0,zoom=1.0):
    p=f'{T}{z}/f{i:08d}.png'
    while not os.path.exists(p): i-=1; p=f'{T}{z}/f{i:08d}.png'
    im=Image.open(p).convert('RGB'); w,h=W/zoom,H/zoom; x=240+cx-w/2; y=240+cy-h/2; x=min(max(x,0),480-w); y=min(max(y,0),480-h)
    if zoom==1.0: im=im.crop((round(x),round(y),round(x)+W,round(y)+H))
    else: im=im.resize((W,H),Image.NEAREST,(x,y,x+w,y+h))
    return np.asarray(im).astype(np.float32)
LUT=None
def grade(a,g=1.0):
    # Un punto más de contraste y color: las tomas del juego, sin inventar nada.
    a=a/255.0; l=a@np.array([.299,.587,.114],np.float32); a=l[...,None]+(a-l[...,None])*(1+.16*g); a=np.clip(a,0,1); a=a*(1-.35*g)+(a*a*(3-2*a))*.35*g; return a*255
yy,xx=np.mgrid[0:H,0:W]; VIG=(1-.34*np.clip(((xx/W-.5)**2+(yy/H-.5)**2)*2-.18,0,1))[...,None].astype(np.float32)
def title(fr,t,al):
    words=['VELO DE ÉTER'] if mode=='ancho' else ['VELO','DE ÉTER']; k=3 if mode=='ancho' else 3
    y=H*.36 if mode=='ancho' else H*.25
    for r,w in enumerate(words):
        m=mask(w,TIT); m=m[np.where(m.any(1))[0].min():np.where(m.any(1))[0].max()+1]; m=np.pad(m,((0,1),(0,1))); ww=width(m)*k; h=m.shape[0]*k
        g=np.zeros((h,m.shape[1]*k,3),np.float32); v=np.linspace(0,1,h)[:,None]; c0=np.array([250,246,255.]);c1=np.array([176,150,240.]); g[:]=(c0*(1-v)+c1*v)[:,None]
        gl=(t*190-40)-np.arange(g.shape[1])[None,:]-np.arange(h)[:,None]*.5; q=np.clip(1-np.abs(gl)/16,0,1)[...,None]; g=g*(1-q)+np.array([190,255,244.])*q
        x0=(W-ww)/2; cut=ease(t*1.5-r*.25)
        mm=np.kron(m,np.ones((k,k),bool)); half=mm.shape[1]/2; mm=mm&(np.abs(np.arange(mm.shape[1])-half)[None,:]<half*cut*1.05)
        put(fr,mm,x0,y+r*44,None or (255,255,255),al,grad=g) if False else None
        p=np.pad(mm,2); o=p.copy()
        for dx in(-2,-1,0,1,2):
            for dy in(-2,-1,0,1,2): o|=np.roll(np.roll(p,dx,1),dy,0)
        blit(fr,o,x0-2,y+r*44-2,(18,10,36),al); blit(fr,mm,x0,y+r*44,(0,0,0),al,g)
    return y+len(words)*44
def rotulo(fr,c,t,d):
    # Rótulos propios del montaje
    k=c[0]; al=min(1,t*6,(d-t)*6); al=max(0,al)
    if k=='sub':
        kk=2 if mode=='alto' else 1; lh=13*kk-(kk-1)*2; rows=wrap(c[1],(W-20)/2 if mode=='alto' else 400); base=(H-20-len(rows)*lh if mode=='ancho' else H-148-len(rows)*lh/2); shade(fr,base-14,base+len(rows)*lh+14,.8*al)
        for i,r in enumerate(rows): center(fr,r,base+i*lh,(244,236,220),al,k=kk)
    if k=='jefe':
        name=c[1].upper(); rows=wrap(name,W-24,TIT); tone=c[3]; y=(H-58 if mode=='ancho' else H-128)-(len(rows)-1)*17; shade(fr,y-16,y+len(rows)*17+32,.86*al)
        for r,row in enumerate(rows):
            m=mask(row,TIT); w=width(m); x=(W-w)/2; rev=ease(t*3-r*.3); mm=m&(np.arange(m.shape[1])[None,:]<w*rev+1); put(fr,mm,x,y+r*17,(242,223,184),al)
        yl=int(y+len(rows)*17+3); half=int(min(120,W/2-16)*ease((t-.15)*2.5)); m=W//2
        if half>6:
            fr[yl,m-half:m-7]=fr[yl,m-half:m-7]*(1-al)+np.array(tone)*al; fr[yl,m+7:m+half]=fr[yl,m+7:m+half]*(1-al)+np.array(tone)*al
            for q in range(-4,5): fr[yl+q,m-(4-abs(q)):m+(5-abs(q))]=fr[yl+q,m-(4-abs(q)):m+(5-abs(q))]*(1-al)+np.array(tone)*al
        center(fr,c[2],yl+6,tuple(min(255,int(v*.75+64)) for v in tone),al*ease((t-.3)*4))
    if k=='grande':
        rows=c[1] if mode=='alto' else c[2]; y=(H-34-len(rows)*17 if mode=='ancho' else H-128-len(rows)*17/2); shade(fr,y-16,y+len(rows)*17+14,.85*al)
        for i,r in enumerate(rows): center(fr,r,y+i*17,(242,223,184),al*ease(t*5-i*.5),f=TIT)
    if k=='titulo':
        a=min(1,(d-t)*2); y=title(fr,t,a)
        for i,(r,col) in enumerate(c[1]): 
            center(fr,r,y+(14+i*18 if mode=='ancho' else 14+i*30),col,a*ease((t-.9-i*.35)*2.5),k=2 if mode=='alto' and BODY.getlength(r)*2<W-8 else 1)
# --- imagen
N=int(round(TOTAL*FPS)); only=None; PART=int(os.environ.get('PART','0'))
if len(sys.argv)>2: only=[int(float(x)*FPS) for x in sys.argv[2:]]
else:
    ff=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s',f'{W}x{H}','-r','60','-i','-','-vf','scale=iw*4:ih*4:flags=neighbor','-c:v','libx264','-preset','medium','-crf','19','-maxrate','14M','-bufsize','20M','-pix_fmt','yuv420p','-threads','2',T+f'v_{mode}{PART}.mp4'],stdin=subprocess.PIPE)
rng=np.random.default_rng(3); outs=[]
for n in (only or range(N*PART//3,N*(PART+1)//3)):
    t=n/FPS; fr=np.zeros((H,W,3),np.float32)+np.array([5,4,11])
    for s in SHOTS:
        if s['t']<=t<s['t']+s['d']:
            u=t-s['t']; i=int(round(s['f']+u*FPS*s.get('v',1))); q=u/s['d']
            zm=s.get('z',(1,1)); zm=tuple(v*1.45 for v in zm) if mode=='alto' and s['k']=='op' else zm; cx=s.get('c',(0,0)); cx=s.get('ca',cx) if mode=='alto' else cx
            fr=frame(s['k'],i,cx[0],cx[1],zm[0]+(zm[1]-zm[0])*q); fr=grade(fr,s.get('g',1))*VIG*np.array(s.get('tint',(1,1,1)),np.float32)*s.get('b',1)
            if 'sat' in s: v0,v1,w=s['sat']; v=v0+(v1-v0)*ease(u/w); l=(fr@np.array([.299,.587,.114],np.float32))[...,None]; fr=l+(fr-l)*v
            if 'in' in s: fr*=min(1,u/s['in'])
            if 'out' in s: fr*=min(1,(s['d']-u)/s['out'])
            break
    for a,col,dur,pw in FLASH:
        if 0<=t-a<dur: v=(1-(t-a)/dur)**2*pw; fr=fr*(1-v)+np.array(col,np.float32)*v
    for c in TEXT:
        if c[0]<=t<c[0]+c[1]: rotulo(fr,c[2:],t-c[0],c[1])
    o=np.clip(fr,0,255).astype(np.uint8)
    if only: outs.append(Image.fromarray(o))
    else: ff.stdin.write(o.tobytes())
if only:
    c=4 if mode=='ancho' else 7; h=Image.new('RGB',(c*(W+4),-(-len(outs)//c)*(H+4)))
    for i,o in enumerate(outs): h.paste(o,(i%c*(W+4),i//c*(H+4)))
    h.save(T+f'mira_{mode}.png'); print(h.size)
else: ff.stdin.close(); ff.wait(); print('video',mode)
