# Escena de muestra: la arena, el fuego, el sol negro, las sierpes y los cuatro jugadores para ver el tamaño.
import sys,os,subprocess; sys.path.insert(0,'.'); sys.dont_write_bytecode=True
from jefe import *; from sierpe import sierpe; from heroes import heroe
from PIL import ImageDraw, ImageFont
W,H=360,450; CX=180; PIE=318                      # dónde pisa el jefe
hx=lambda s: np.array([int(s[i:i+2],16) for i in (1,3,5)],np.float32)
rng=np.random.default_rng(4)
def ruido(w,h,s):                                  # ruido que se repite en vertical y horizontal
    g=rng.random((h//s,w//s)).astype(np.float32); y=np.arange(h)/s; x=np.arange(w)/s; yi=y.astype(int); xi=x.astype(int); fy=y-yi; fx=x-xi; fy=(fy*fy*(3-2*fy))[:,None]; fx=(fx*fx*(3-2*fx))[None]
    q=lambda a,b: g[(yi+a)%(h//s)][:,(xi+b)%(w//s)]
    return (q(0,0)*(1-fx)+q(0,1)*fx)*(1-fy)+(q(1,0)*(1-fx)+q(1,1)*fx)*fy
R1=ruido(512,512,16)*.6+ruido(512,512,8)*.4; R2=ruido(512,512,32)*.5+ruido(512,512,8)*.5
yy,xx=np.mgrid[0:H,0:W].astype(np.float32)
FUEGO=[hx(c) for c in ('#7d1a1c','#c8361c','#ff7a2a','#ffd060','#fff6c8')]; ETER=[hx(c) for c in ('#2b1b4a','#5a3aa0','#3fb8c8','#8ff5e4','#f4fffc')]
def tinte(d): return [a*(1-d)+b*d for a,b in zip(FUEGO,ETER)]
def capa(im,heat,pal,cuts=(.30,.42,.56,.72,.88)):
    for c,k in zip(pal,cuts): m=heat>k; im[m]=c
def fuego(im,cx,base,rx,alto,t,pal,fuerza=1.,semilla=0,arco=0,cuts=(.30,.42,.56,.72,.88)):
    """Llama de bordes limpios: una silueta que el ruido, que sube, va mordiendo."""
    x0,x1=max(0,int(cx-rx*1.3)),min(W,int(cx+rx*1.3)+1); y0,y1=max(0,int(base-alto*1.25)),min(H,int(base+4+arco))
    if x1<=x0 or y1<=y0: return
    X=xx[y0:y1,x0:x1]; Y=yy[y0:y1,x0:x1]; u=(X-cx)/rx; v=(base+arco*(np.sqrt(np.clip(1-u*u,0,1))-1)-Y)/alto
    a=(X*1.0+semilla*37).astype(int)%512; b=(Y*1.0+t*110+semilla*53).astype(int)%512; c=(Y*.7+t*64+semilla*19).astype(int)%512
    n=R1[b,a]*.6+R2[c,a]*.4
    f=(1-np.abs(u)**2.2)*(1-np.clip(v,0,1)**.8*.95)*fuerza+(n-.5)*1.5*np.clip(.35+v,0,1); f[v<-.02]=0
    sub=im[y0:y1,x0:x1]; capa(sub,f,pal,cuts)
# --- suelo: losa oscura, sellos concéntricos rotos y grietas
SQ=.58; ex=(xx-CX); ey=(yy-(PIE+8))/SQ; rad=np.hypot(ex,ey); ang=np.arctan2(ey,ex)
def suelo():
    im=np.zeros((H,W,3),np.float32); tono=[hx(c) for c in ('#120c1a','#1c1326','#261a30','#31223a')]
    anillo=(rad//26).astype(int); gajo=((ang+pi)/(TAU)*np.maximum(6,(anillo+1)*6)+anillo*.5).astype(int)
    k=(anillo*7+gajo*13)%11; idx=np.where(k<2,1,np.where(k>8,3,2)); im[:]=np.array(tono)[idx]
    junta=((rad%26)<1.6)|((((ang+pi)/TAU*np.maximum(6,(anillo+1)*6)+anillo*.5)%1)*rad*TAU/np.maximum(6,(anillo+1)*6)<1.5); im[junta]=tono[0]
    im[(R1[(yy.astype(int)*2)%512,(xx.astype(int)*2)%512]>.72)&~junta]-=5
    lejos=yy<PIE-150; im[:]*=np.clip(1.15-rad[...,None]/420,.35,1)
    return np.clip(im,0,255)
SUELO=suelo()
def sellos(im,t,pal,f):
    for j,(r,w,hueco) in enumerate(((74,2.2,.9),(128,3,.55),(192,2.4,.4))):
        g=(ang+t*(.25 if j%2 else -.18)+j)%(TAU/3); m=(np.abs(rad-r)<w*1.3)&(g>hueco*.6); im[m]=pal[2 if f>.6 else 1]*min(1,f+.25); m2=(np.abs(rad-r)<w*.5)&(g>hueco*.7); im[m2]=pal[3]*min(1,f+.2)
    for j in range(9):
        a0=j/9*TAU+.3; d=(ang-a0-.10*np.sin(rad*.09+j*2)-.05*np.sin(rad*.23+j)+pi)%TAU-pi; m=(np.abs(d)*rad<2.1*np.clip(1-rad/230,0,1)*f+.3*f)&(rad>50)&(rad<210); im[m]=pal[3 if f>1 else 2]
# --- columnas rotas del fondo y horizonte
def fondo(im):
    h=96; im[:h]=np.array([14,9,24]); 
    for j,(x,w,a) in enumerate(((6,30,92),(58,24,64),(104,20,104),(236,20,86),(280,24,112),(326,32,74))):
        y0=h+14-a; c=hx('#241a34'); im[max(0,y0):h+14,x:x+w]=c; im[max(0,y0):h+14,x:x+4]=hx('#3a2b4c'); im[max(0,y0):h+14,x+w-6:x+w]=hx('#170f22')
        for q in range(x+8,x+w-6,6): im[max(0,y0):h+14,q]=hx('#170f22')
        for q in range(w): 
            d=int(7*abs(sin(q*.9+j))+3*(q%3)); im[max(0,y0):max(0,y0)+d,x+q]=np.array([14,9,24])
        im[h+8:h+18,x-4:x+w+4]=hx('#31243f'); im[h+16:h+20,x-4:x+w+4]=hx('#120c1a')
    im[h+20:h+23]=hx('#3a2b4c'); im[h+23:h+36]=hx('#1a1226')
def halo(im,cx,cy,r,col,f):
    d=np.clip(1-np.hypot(xx-cx,yy-cy)/r,0,1); d=np.floor(d*6)/6; im+=(d**1.6*f)[...,None]*col
def sol(im,cx,cy,r,t,pal,f):
    """Sol negro: disco de noche y corona que no se está quieta."""
    d=np.hypot(xx-cx,yy-cy); a=np.arctan2(yy-cy,xx-cx); n=R1[(d*2.2-t*70).astype(int)%512,((a+pi)/TAU*256).astype(int)*2%512]
    c=np.clip(1.25-(d-r)/(r*1.05*f+.01),0,1.4)*.75+(n-.5)*1.1; m=d<r*2.6; h=np.where(m,c,0); capa(im,h,pal,(.45,.58,.70,.84,1.0))
    im[d<r+1.2]=pal[4]; im[d<r-.4]=(8,5,14); e=(d<r-1.6)&(np.hypot(xx-cx+r*.25,yy-cy+r*.25)>r*1.02); im[e]=(26,14,34)
def pega(im,o,x,y,luz=None,f=1.):
    x=int(round(x)); y=int(round(y)); h,w=o.shape[:2]; x0,y0=max(0,x),max(0,y); x1,y1=min(W,x+w),min(H,y+h)
    if x1<=x0 or y1<=y0: return
    p=o[y0-y:y1-y,x0-x:x1-x]; m=p[...,3]>0; c=p[...,:3].astype(np.float32)
    if luz is not None: c=c*luz[y0:y1,x0:x1]
    im[y0:y1,x0:x1][m]=c[m]
def sombra(im,cx,cy,rx,ry,f): m=((xx-cx)/rx)**2+((yy-cy)/ry)**2<1; im[m]*=f
FB=ImageFont.truetype(RAIZ + 'assets/fonts/pixelify.ttf',11); FT=ImageFont.truetype(RAIZ + 'assets/fonts/silkscreen.ttf',16)
def texto(im,t,f,y,col,al,k=1):
    b=f.getbbox(t); i=Image.new('1',(b[2]+2,b[3]+4)); d=ImageDraw.Draw(i); d.fontmode='1'; d.text((1,1),t,font=f,fill=1); m=np.kron(np.array(i),np.ones((k,k),bool)); h,w=m.shape; x=(W-w)//2; p=np.pad(m,1); o=p.copy()
    for a in(-1,0,1):
        for c in(-1,0,1): o|=np.roll(np.roll(p,a,0),c,1)
    s=im[y-1:y+h+1,x-1:x+w+1]; s[o]=s[o]*(1-al)+np.array((11,8,20))*al; s[p]=s[p]*(1-al)+np.array(col)*al
