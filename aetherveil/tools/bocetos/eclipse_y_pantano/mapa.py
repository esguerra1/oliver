"""Ruinas del Eclipse vistas como en el juego: la plaza del reloj de sol, la calle, el estanque y la última cena.
  python3 mapa.py hoja.png t1 t2…   |   python3 mapa.py v <0..3>"""
from objetos import *
import subprocess, heroes
from PIL import ImageFont, ImageDraw
W,HV,HM=540,675,1130; DUR=14.; FPS=30
hx=lambda s: np.array([int(s[i:i+2],16) for i in (1,3,5)],np.float32)
rng=np.random.default_rng(11)
def ruido(w,h,s):
    g=rng.random((h//s+2,w//s+2)).astype(np.float32); y=np.arange(h)/s; x=np.arange(w)/s; yi=y.astype(int); xi=x.astype(int); fy=y-yi; fx=x-xi; fy=(fy*fy*(3-2*fy))[:,None]; fx=(fx*fx*(3-2*fx))[None]
    q=lambda a,b: g[yi+a][:,xi+b]
    return (q(0,0)*(1-fx)+q(0,1)*fx)*(1-fy)+(q(1,0)*(1-fx)+q(1,1)*fx)*fy
yy,xx=np.mgrid[0:HM,0:W].astype(np.float32)
N1=ruido(W,HM,40)*.5+ruido(W,HM,18)*.3+ruido(W,HM,7)*.2; N2=ruido(W,HM,64)*.6+ruido(W,HM,12)*.4
PLAZA=(270,560); POZO=(108,842)
def seg(ax,ay,bx,by):
    vx,vy=bx-ax,(by-ay); u=np.clip(((xx-ax)*vx+(yy-ay)*vy)/(vx*vx+vy*vy),0,1); return np.hypot(xx-ax-u*vx,(yy-ay-u*vy))
def voronoi(paso):                                      # adoquines: celdas algo movidas y su junta
    gx=(xx/paso).astype(int); gy=(yy/(paso*.72)).astype(int); nx,ny=W//paso+3,int(HM/(paso*.72))+3
    px=rng.random((ny+2,nx+2))*.7+.15; py=rng.random((ny+2,nx+2))*.7+.15; d1=np.full_like(xx,9e9); d2=d1.copy(); who=np.zeros(xx.shape,int)
    for j in (-1,0,1):
        for i in (-1,0,1):
            a,b=gy+j+1,gx+i+1; cx=(gx+i+px[a,b])*paso; cy=(gy+j+py[a,b])*paso*.72; d=np.hypot(xx-cx,(yy-cy)/.72); k=d<d1
            d2=np.where(k,d1,np.minimum(d2,d)); who=np.where(k,a*97+b*31,who); d1=np.where(k,d,d1)
    return d2-d1,who
def suelo():
    hierba=[hx(c) for c in ('#4a2444','#5c2c4a','#713a4e','#8a4c52')]; im=np.zeros((HM,W,3),np.float32)
    g=N1+.06*np.sin(xx*.05+yy*.03); im[:]=hierba[1]; im[g<.42]=hierba[0]; im[g>.58]=hierba[2]
    r=rng.random((5200,3))                                                # matas de hierba: tres trazos
    for x,y,k in r:
        x,y=int(x*(W-6)+3),int(y*(HM-8)+6); c=hierba[3 if k>.72 else 2 if k>.3 else 0]; im[y-2:y+1,x]=c; im[y-1:y+1,x-1]=c; im[y-1,x+1]=c
    d=np.minimum.reduce([seg(270,0,270,420)-40,seg(270,650,250,760)-37,seg(250,760,300,920)-37,seg(300,920,270,1130)-40,seg(250,760,108,842)-24,seg(300,905,430,905)-26, np.hypot(xx-PLAZA[0],(yy-PLAZA[1])/.72)-178])+(N2-.5)*26
    borde,quien=voronoi(21); losa=[hx(c) for c in ('#8f7886','#a38c94','#b9a3a2','#cdb9ae')]; k=(quien*7919)%11
    cam=d<0; suelta=(d<11)&((quien*31)%7<3); m=(cam&((quien*13)%17>0))|suelta
    tono=np.where(k<3,0,np.where(k<8,1,np.where(k<10,2,3))); col=np.array(losa)[tono]; col=np.where((borde<4.6)[...,None]&(np.roll(borde,2,0)>borde)[...,None],col*.86,col); col=np.where(((borde>3)&(borde<5)&(np.roll(borde,-2,0)<borde))[...,None],col*1.07,col)
    piedra=m&(borde>2.0); im[cam]=hx('#5a4056'); im[m]=hx('#4a3048'); im[piedra]=col[piedra]
    sucio=piedra&(N1>.63); im[sucio]=im[sucio]*.9+hx('#713a4e')*.1
    return im
LUZDIR=(1.15,.30)                                        # el sol no se mueve: todas las sombras caen al mismo lado
def sombra(mascara,o,x,y,pie):
    a=o[...,3]>0; ys,xs=np.nonzero(a[:pie+1]); h=pie-ys
    for e in (0,1):
        X=(x+xs-o.shape[1]//2+h*LUZDIR[0]*.9+e).astype(int); Y=(y+h*LUZDIR[1]-(ys>pie)*1).astype(int); k=(X>=0)&(X<W)&(Y>=0)&(Y<HM); mascara[Y[k],X[k]]=True
def pega(im,o,x,y,pie,luz=None):
    h,w=o.shape[:2]; x=int(round(x))-w//2; y=int(round(y))-pie; x0,y0,x1,y1=max(0,x),max(0,y),min(W,x+w),min(im.shape[0],y+h)
    if x1<=x0 or y1<=y0: return
    p=o[y0-y:y1-y,x0-x:x1-x]; m=p[...,3]>0; c=p[...,:3].astype(np.float32); im[y0:y1,x0:x1][m]=c[m]*(1 if luz is None else luz)
OBJ={k:con_pie(f,*a) for k,f,a in (('c1',columna,(70,)),('c2',columna,(88,False)),('c3',columna,(40,)),('caida',caida,()),('farol',farol,()),('casa1',casa,(1,)),('casa2',casa,(2,)),('casa3',casa,(3,36)),('a1',arbol,(3,)),('a2',arbol,(7,)),('a3',arbol,(12,)),('g3',girasoles,(3,1)),('g4',girasoles,(4,5)),('g2',girasoles,(2,8)),('estatua',estatua,()),('mesa',mesa,()),('tel',telescopio,()),('cofre',cofre,()),('reloj',reloj,()),('m1',muro,(1,)),('m2',muro,(2,)),('r1',cascotes,(1,)),('r2',cascotes,(3,)),('cab',caballete,()),('puerta',puerta,()))}
# el reloj hace de suelo: el disco va pintado y la aguja aparte no hace falta (nadie pisa su centro)
PUESTO=[('puerta',270,262),('casa1',84,346),('casa2',458,340),('casa3',26,500),('casa3',520,512),('reloj',270,590),
 ('farol',204,352),('farol',338,352),('farol',196,742),('farol',338,792),('farol',206,960),('farol',348,1010),
 ('c2',176,236),('c2',364,236),('c1',118,458),('c1',424,458),('c3',96,660),('c2',446,668),('caida',424,742),('c1',186,842),('c3',30,862),('c1',150,1062),('c2',416,1062),
 ('a1',28,210),('a2',512,206),('a3',118,196),('a1',430,190),('a2',20,620),('a1',524,640),('a3',498,800),('a1',30,980),('a2',98,1020),('a3',505,1040),('a1',470,1100),('a2',50,1110),('a3',160,1130),
 ('g4',152,386),('g3',392,380),('g3',66,560),('g4',484,566),('g2',400,820),('g4',46,800),('g3',182,905),('g2',364,962),('g4',210,1050),('g3',346,1092),('g2',482,930),('g3',250,1120),
 ('m1',66,418),('m2',478,420),('m2',60,930),('m1',486,980),('m1',120,750),('r1',214,300),('r2',330,690),('r1',386,842),('r2',206,800),('r1',66,268),('r2',470,246),('r1',330,1060),('r2',80,620),('r1',470,700),('cab',54,764),('estatua',118,538),('estatua',428,540),('mesa',432,892),('tel',372,716),('cofre',494,866)]
def fijo():
    im=suelo(); m=np.zeros((HM,W),bool)
    for k,x,y in PUESTO: sombra(m,OBJ[k][0],x,y,OBJ[k][1])
    return im,m
BASE,SOM=fijo()
def estanque(im,t):
    """El agua guarda el eclipse que arriba no se ve: la cámara mira al suelo."""
    cx,cy=POZO; e=np.hypot((xx-cx)/70,(yy-cy)/42)+(N2-.5)*.05
    im[e<1.14]=hx('#6a5870'); im[e<1.10]=hx('#d2c2c0'); im[(e<1.10)&((np.arctan2(yy-cy,xx-cx)*5.1%1)<.07)]=hx('#8a7486'); im[e<1.0]=hx('#3e2f48'); a=e<.95
    im[a]=hx('#2a1a3c'); im[a&(e<.86)]=hx('#3a2148'); ox=2.2*np.sin(yy*.55+t*2.4); d=np.hypot((xx-cx+ox),(yy-cy-2)/.72); ang=np.arctan2(yy-cy,xx-cx)
    for r,c in ((36+2*np.sin(ang*9+t),'#7c2f46'),(28+2*np.sin(ang*7-t*1.3),'#c8603c'),(22,'#ffb650'),(18.5,'#fff2b8')): im[a&(d<r)]=hx(c)
    im[a&(d<15.5)]=hx('#0e0a18'); w=a&((np.sin(yy*.9+xx*.05+t*1.7)>.965)); im[w]=im[w]*.6+hx('#ffd88a')*.4
def aguja(t): return -.35+ (t%7)/7*TAU                   # barrido de la sombra del reloj
def barrido(im,t):
    cx,cy=PLAZA[0],PLAZA[1]+18; a=aguja(t); X=(xx-cx); Y=(yy-cy)/.72; r=np.hypot(X,Y); d=(np.arctan2(Y,X)-a+math.pi)%TAU-math.pi
    m=(np.abs(d)*r<15-r*.035)&(r>10)&(r<196)&(np.cos(d)>0); b=m&(np.abs(d)*r>12-r*.035); im[m]=im[m]*.34+hx('#1c1038')*.5; im[b]=hx('#ffcf6a'); return a
COL={'walk':8,'idle':4}
def rampa(t,a,b): u=min(max((t-a)/(b-a),0),1); return u*u*(3-2*u)
HER=(('galid',-34,26),('cinderforged',-10,44),('mycelid',16,40),('noctalid',38,22))
_c={}
def her(r,row,col):
    if (r,row,col) not in _c: _c[r,row,col]=np.array(heroes.heroe(r,row,col))
    return _c[r,row,col]
def bicho(n,clip,u,yaw):
    k=(n,clip,round(u*12),round(yaw/15))
    if k not in _c: _c[k]=dibuja(n,clip,k[2]/12,k[3]*15)
    return _c[k]
FB=ImageFont.truetype(RAIZ+'/assets/fonts/pixelify.ttf',11); FT=ImageFont.truetype(RAIZ+'/assets/fonts/silkscreen.ttf',16)
def texto(im,t,f,y,col,al=1.,k=1,x=None):
    b=f.getbbox(t); i=Image.new('1',(b[2]+2,b[3]+4)); d=ImageDraw.Draw(i); d.fontmode='1'; d.text((1,1),t,font=f,fill=1); m=np.pad(np.kron(np.array(i),np.ones((k,k),bool)),2); o=m.copy()
    for a in (-1,0,1):
        for c in (-1,0,1): o|=np.roll(np.roll(m,a,0),c,1)
    h,w=m.shape; x=(im.shape[1]-w)//2 if x is None else int(x); s=im[y:y+h,x:x+w]; o=o[:s.shape[0],:s.shape[1]]; m=m[:s.shape[0],:s.shape[1]]; s[o]=s[o]*(1-al)+np.array((20,8,20))*al; s[m]=s[m]*(1-al)+np.array(col)*al
ANDA=0
def camino(y): return 270+(20*math.sin((y-650)/80) if y>650 else 0)
def mundo(t):
    im=BASE.copy(); estanque(im,t); m=SOM.copy(); L=[]
    for k,x,y in PUESTO: o,p=OBJ[k]; L.append((y-(34 if k=='reloj' else 0),o,x,y,p,1.))
    py=1010-310*rampa(t,.3,6.2)-0*t; mueve=.4<t<6.0
    for i,(r,dx,dy) in enumerate(HER):
        col=(int(t*11+i*2)%8 if mueve else 32+int(t*4+i)%4); o=her(r,4,col); x,y=camino(py+dy)+dx,py+dy; L.append((y,o,x,y,80,1.)); sombra(m,o,x,y,80)
    a=aguja(t)
    for i in range(3):                                        # la jauría da vueltas a la plaza, siempre huyendo de la luz
        g=a+.42+i*.62; x,y=PLAZA[0]+(150-16*(i%2))*cos(g),PLAZA[1]+18+(150-16*(i%2))*.72*sin(g); o,p=bicho('dusk_hound','walk',(t*2.1+i*.3)%1,math.degrees(math.atan2(-sin(g),.72*cos(g))))
        L.append((y,o,x,y,p,1.)); sombra(m,o,x,y,p)
    for n,x,y,yaw,per,fase in (('gnomon_guard',222,440,0,3.2,.0),('gnomon_guard',322,436,0,3.2,1.6),('dawnless_lamplighter',146,772,40,4.,.5),('dawnless_lamplighter',384,640,-20,4.,2.2),('blind_astronomer',398,790,-30,3.6,1.),('blind_astronomer',150,620,40,3.6,2.4)):
        q=(t+fase)%per
        if q<per-1.3: c,u=('idle',(q/1.4)%1)
        elif q<per-.55: c,u=('windup',(q-per+1.3)/.75)
        else: c,u=('strike',min(.99,(q-per+.55)/.55))
        o,p=bicho(n,c,u,yaw); L.append((y,o,x,y,p,1.)); sombra(m,o,x,y,p)
    v=(xx+yy*.5+t*9)*.011; nube=(np.sin(v)+np.sin(v*2.3+yy*.02))>1.25                    # sombras de nubes muy lentas
    im[m]=im[m]*.52+hx('#241046')*.14; im[nube]*=.93
    barrido(im,t)
    for z,o,x,y,p,l in sorted(L,key=lambda q:q[0]): pega(im,o,x,y,p)
    for k,x,y in PUESTO:                                      # lámparas
        if k=='farol':
            d=np.clip(1-np.hypot(xx-x,(yy-y+40)/1.1)/62,0,1)[max(0,y-130):y+40]; im[max(0,y-130):y+40]+=(np.floor(d*5)/5*.34*(1+.06*sin(t*5+x)))[...,None]*hx('#ffb04a')
    for j in range(64):                                       # pétalos del ocaso: caen despacio hacia el lado de las sombras
        q=(j*.173+t*.045*(1+j%3*.3))%1; x=int((j*89%W+q*190+10*sin(t*1.3+j))%W); y=int((j*211%HM+q*260)%HM); c=hx(('#ffd45e','#f2a65a','#dd6a68')[j%3]); im[y:y+2,x:x+2+(int(t*5+j)%2)]=c
    return im
def cuadro(t,vista=True):
    im=mundo(t); im=im*np.array((1.06,.97,.93),np.float32)+np.array((9,0,4),np.float32)
    if vista:
        y0=int(HM-HV-(HM-HV-10)*rampa(t,1.2,11.2)); im=im[y0:y0+HV]
        yv,xv=np.mgrid[0:HV,0:W]; im=im*(1-.42*np.clip(((xv/W-.5)**2+(yv/HV-.5)**2)*2-.3,0,1))[...,None]
        al=min(1,max(0,(t-.6)*2),max(0,(4.6-t)*2)); al=max(0,al)
        if al>0: sh=np.exp(-((yv-74)/44)**2)[...,None]*.72*al; im=im*(1-sh)+np.array((20,6,22))*sh; texto(im,'RUINAS DEL ECLIPSE',FT,42,(255,226,160),al,2); texto(im,'Donde siempre son las seis y diez',FB,82,(246,170,140),al,2)
        im=im*min(1,t*3+.05)*min(1,(DUR-t)*3)
    return np.clip(im,0,255).astype(np.uint8)
if __name__=='__main__':
    if sys.argv[1]=='v':
        k=int(sys.argv[2]); T=int(DUR*FPS); ff=subprocess.Popen(f'ffmpeg -v error -y -f rawvideo -pix_fmt rgb24 -s {W}x{HV} -r {FPS} -i - -vf scale=iw*2:ih*2:flags=neighbor -c:v libx264 -preset fast -crf 17 -pix_fmt yuv420p -threads 1 m{k}.mp4',shell=True,stdin=subprocess.PIPE)
        for n in range(T*k//4,T*(k+1)//4): ff.stdin.write(cuadro(n/FPS).tobytes())
        ff.stdin.close(); ff.wait()
    elif sys.argv[1]=='todo': Image.fromarray(cuadro(6.4,False)).save(sys.argv[2])
    else:
        L=[float(x) for x in sys.argv[2:]]; o=Image.new('RGB',(W*len(L),HV)); [o.paste(Image.fromarray(cuadro(t)),(i*W,0)) for i,t in enumerate(L)]; o.save(sys.argv[1])
