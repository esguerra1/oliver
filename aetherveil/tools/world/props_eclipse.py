"""Objetos de las Ruinas del Eclipse: escenario y botín. Mismo dibujante que build_props.py."""

import math, os, sys
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'characters'))
TAU,sin,cos=math.tau,math.sin,math.cos
import build_props as W, figure as F, creature as E, build_characters as B
F.MAT.update({k:[F.hx(c) for c in v.split()] for k,v in dict(ocaso='#4a1638 #842a44 #c8504a #f2a65a #2c0e28',flor='#8a5a1c #d99a30 #ffd45e #fff3b0 #573716',tallo='#3a2a34 #5c4440 #86684e #b89868 #241a24',cristal='#16173a #2c3270 #5a66b8 #c8d4ff #0b0b20',
    madera='#3e2030 #6a3a3c #9a6048 #d09a68 #28141f',pan='#8a5230 #c48448 #ecbc74 #fff0c0 #573020',plomo='#2a2438 #463e58 #6e6484 #aaa0bc #18142a').items()})
F.MAT.update({k: [F.hx(c) for c in v.split()] for k, v in dict(
    marmol='#6b5a72 #a08fa0 #d2c2c0 #fff4e2 #3e2f48', marmol2='#43364e #6a5870 #93808f #c6b4b4 #271d31', vino='#3a1230 #66203f #9c3450 #dd6a68 #220a1e',
    noche='#14101f #241c34 #3d3152 #6e5c86 #0b0812', oro='#6e3a1e #b06f2c #eab04a #fff0ae #3c1c1c', sol='#f0a63c #ffd76a #fff0b0 #fffdf0 #a8541e',
    cielo='#16173a #24285a #454a8c #b8c4ff #0b0b20').items()})
F.NAMES[:]=list(F.MAT)          # mármol, vino, noche, oro, sol, cielo
S=W.Scene; pi=math.pi
estria=lambda a,b: (a,lambda p,q,r: np.sin(p*13)>.55,b)
def eclipse(s,x,y,z,r,part,vivo=True):
    s.ball(x,y,z,(r*1.32,r*1.32,r*.5),'sol' if vivo else 'oro',part,2); s.ball(x,y,z+r*.5,(r,r,r*.5),'noche',part+1,3)
def aro(s,x,y,z,r,w,part,hueco=.9,giro=pi/2,mat='oro',n=60,bias=1.):
    for i in range(n): t=giro+hueco/2+i/(n-1)*(TAU-hueco); s.ball(x+r*cos(t),y+r*sin(t),z,(w,w,w),mat,part,bias)
def bloque(s,x0,x1,y0,y1,d,m,part,seed=0):                 # sillar por delante de lo redondo
    a=s.R.z.copy(); s.R.z[:]=-1e9; W.block(s,x0,x1,y0,y1,d,m,part,seed); n=s.R.z>-1e8; s.R.z[:]=np.where(n,s.R.z+80,a)
def columna(h,rota=True):
    s=S(170,seed=h); W.block(s,-15,15,0,8,12,'marmol2',1,h)
    s.ball(0,10,0,(13,4,12),'marmol',2); s.rod((0,10,0),(0,h,0),9.6,8.8,estria('marmol','marmol2'),3,n=h//3); s.rod((0,20,0),(0,22,0),10.6,10.6,'oro',4,n=3)
    if rota:
        for i,(x,t) in enumerate(((-5,9),(1,4),(5,13))): s.rod((x,h-3,0),(x,h+t,0),3.8,1.6,'marmol',5+i,n=6)
    else: bloque(s,-11,11,h-2,h+1,2,'oro',5); bloque(s,-15,15,h+1,h+9,11,'marmol',6,h+1)
    return s.image()
def caida():
    s=S(150,seed=3); s.rod((-42,9,-2),(4,9,2),9.6,9.4,'marmol',1,n=30)
    for x in (-34,-22,-10): s.rod((x,9,0),(x+1.4,9,0),10.2,10.2,'marmol2',2,n=2)
    s.ball(5,9,3,(3.4,9,9),'marmol2',3,1); s.rod((22,9,8),(44,8,-4),9.2,8.8,'marmol',4,n=16); s.ball(20,9,9,(3.4,8.6,8.6),'marmol2',5,2); return s.image()
def farol():
    s=S(150); W.block(s,-8,8,0,6,9,'marmol2',1,2); s.rod((0,5,0),(0,62,0),2.6,2.,'noche',2,n=40)
    for y in (14,40): s.ball(0,y,0,(4,1.8,4),'oro',3,1)
    aro(s,0,76,0,13,1.9,4,.8,pi/2); eclipse(s,0,76,1,6.2,5); s.rod((0,62,0),(0,64,0),3.4,3.4,'oro',7,n=3); return s.image()
def reloj(plato=True):
    s=S(260,foot=224)
    for k,(r,m,y) in enumerate(((84,'marmol2',0),(78,'marmol',5),(56,'oro',8),(53,'marmol',9)) if plato else ((20,'marmol2',0),)): s.ball(0,y,0,(r,5,r*.95),m,1+k,k*1.5)
    for i in range(12 if plato else 0):
        t=i/12*TAU; s.rod((62*cos(t),13,60*sin(t)),(70*cos(t),12.6,68*sin(t)),2.4,2.4,'sol' if sin(t)<.2 else 'noche',8,10,n=6)
    for i in range(70):                                            # la aguja: una vela de oro clavada en el centro
        u=i/69; s.ball(4*u,10+112*u,10-16*u,(13*(1-u)**.8+1.6,2.6,3.4),'oro',12,6,dark=.1 if i%9 else .8)
        s.ball(-(13*(1-u)**.8+1.6)*.55+4*u,10+112*u,12-16*u,(1.4,2.4,2),'sol',13,8)
    aro(s,2,70,-4,27,2.6,14,1.,pi/2,'noche',90,3); s.ball(0,13,8,(17,6,14),'noche',15,4); return s.image()
def casa(seed,ancho=58,cortina='vino'):
    s=S(260,foot=236,seed=seed); a=ancho
    for f in range(8):
        x=-a-(f%2)*7; k=0
        while x<a:
            w=18 if (k+f+seed)%3 else 13; x0,x1=max(-a,x),min(a,x+w); alto=f*14
            roto=f>=6 and ((x0+x1)/2*(1 if seed%2 else -1)>(-4 if f==6 else -24))
            if x1-x0>3 and not roto: W.block(s,int(x0),int(x1),alto,alto+14,9,'marmol' if (k*3+f+seed)%5 else 'marmol2',2+f*9+k,f*11+k+seed)
            x+=w; k+=1
    def rect(x0,x1,y0,y1,m,part,z=70,tone=.3,arco=False):
        R=s.R; cx=R.n//2; n=F.NAMES.index(m)
        for X in range(cx+x0,cx+x1):
            top=y1+(int(math.sqrt(max(0,1-((X-cx-(x0+x1)/2)/((x1-x0)/2))**2))*(x1-x0)/2) if arco else 0)
            ya,yb=int(s.foot-top),int(s.foot-y0); R.z[ya:yb,X]=z; R.part[ya:yb,X]=part; R.mat[ya:yb,X]=n; R.tone[ya:yb,X]=tone
    rect(-20,20,0,42,'oro',90,68,.3,True); rect(-17,17,0,41,'noche',91,70,-.4,True)
    for i in range(5): rect(-17+i*4,-14+i*4,6+(i*5)%11,48,cortina,92,72,(.5,.1,.5,.1,-.3)[i])
    W.block(s,-24,24,0,4,14,'marmol',93,9)
    for x in (-39,39): aro(s,x,52,18,10,1.8,94,.01,0,'oro',30,80); s.ball(x,52,18,(8.6,8.6,2),'cristal',95,78); s.ball(x,52,20,(4.6,4.6,1.5),'noche',96,82)
    for i,x in enumerate((-25,25)): s.rod((x,76,20),(x,60 if i else 52,20),5.4,1,cortina,97+i,75,n=10)
    return s.image()
def arbol(seed): return W.dressed(W.tree('ocaso',seed,80,32),trunk='tallo')()
def girasoles(n=3,seed=1):
    s=S(90,seed=seed)
    for i in range(n):
        x=(i-(n-1)/2)*15+s.rng.uniform(-2,2); z=(i%2)*9-3; h=27+s.rng.uniform(-5,9); s.rod((x,0,z),(x+1,h,z),1.7,1.5,'tallo',1+i*5,n=18); s.ball(x-5,h*.45,z,(5,1.8,3),'ocaso',2+i*5,1); s.ball(x+6,h*.6,z,(4.4,1.6,3),'ocaso',2+i*5,1)
        for p in range(10): t=p/10*TAU; s.ball(x+1+7*cos(t),h+6*sin(t),z+3,(3.1,2.9,1.8),'flor',3+i*5,1)
        s.ball(x+1,h,z+5,(4.8,4.4,2.4),'noche',4+i*5,4)
    return s.image()
def estatua():
    s=S(150); W.block(s,-17,17,0,9,13,'marmol2',1,3); W.block(s,-14,14,9,14,11,'marmol',2,4)
    for i in range(9): t=i/9*TAU; s.rod((5*cos(t),46,4*sin(t)),(12*cos(t),15,9*sin(t)),5,4.4,'marmol',3+i%2,n=16)
    s.ball(0,50,0,(11,9,8),'marmol',5,1); s.ball(0,64,0,(7.6,8.4,7.4),'marmol',6,2); s.ball(0,62,5,(5,5.6,3.4),'marmol2',7,3)
    for x in (-1,1): s.rod((x*10,50,2),(x*12,40,9),4,3.6,'marmol',8,2,n=8); s.rod((x*12,40,9),(x*3.4,61,11),3.6,2.8,'marmol',8,4,n=12); s.ball(x*2.8,62,12,(3.4,4.8,2.2),'marmol',9,6)
    aro(s,0,72,-5,15,1.9,10,.9,pi/2); return s.image()
def mesa():
    s=S(120)
    for x in (-24,24): s.rod((x,0,6),(x,15,6),2.6,2.6,'madera',1,n=8); s.rod((x,4,-8),(x,16,-8),2.6,2.6,'madera',1,n=8)
    for i in range(27): s.ball(-26+i*2,17,0,(2.6,2.4,13),'madera',2,1)
    for i in range(17): s.ball(-16+i*2,18.6,0,(2.4,1.8,13.4),'vino',3,2)
    for x,z in ((-18,6),(18,6),(0,7),(-8,-6),(9,-6)): s.ball(x,20.5,z,(5,1.2,4.2),'marmol',4,3); s.ball(x,21.2,z,(3,1,2.4),'pan' if x!=0 else 'noche',5,4)
    s.rod((0,20,-2),(0,30,-2),1.3,1.1,'hueso' if 'hueso' in F.MAT else 'marmol',6,4,n=8); s.ball(0,33,-2,(1.8,3,1.6),'sol',7,5)
    for x in (-36,36): s.ball(x,9,2,(6,2.4,6),'madera',8); s.rod((x,0,2),(x,8,2),2.2,2.2,'madera',9,n=5)
    return s.image()
def telescopio():
    s=S(130)
    for x,z in ((-15,7),(15,7),(0,-11)): s.rod((0,34,0),(x,0,z),2.4,1.8,'madera',1,n=22)
    a,b=(-15,31,8),(26,60,-10); s.rod(a,b,6.2,8.6,'plomo',2,2,n=36)
    for u in (.05,.45,.93): p=[a[i]+(b[i]-a[i])*u for i in range(3)]; q=[a[i]+(b[i]-a[i])*(u+.05) for i in range(3)]; s.rod(p,q,7.4+2.2*u,7.4+2.2*u,'oro',3,3,n=4)
    s.ball(29,62,-9,(6,7.4,6),'cristal',4,4); s.ball(0,35,2,5,'oro',5,6); return s.image()
def cofre():
    s=S(80); W.block(s,-17,17,0,13,12,'vino',1,5)
    for i in range(34): u=(i-16.5)/17; s.ball(i-16.5,13,2,(1.4,10*math.sqrt(max(.05,1-u*u))+2,9),'vino',2,1)
    for x in (-13,13): s.rod((x,1,10),(x,20,8),2,2,'oro',3,62,n=14)
    s.rod((-17,13,12),(17,13,12),1.8,1.8,'oro',4,62,n=34); eclipse(s,0,14,14,4.6,5); s.R.z+=0; return s.image()
def puerta():
    s=S(300,foot=262)
    for x in (-74,74): W.block(s,x-20,x+20,0,14,16,'marmol2',1,x+80); W.block(s,x-15,x+15,14,26,13,'marmol',2,x+90)
    for i in range(150):
        t=-.35+i/149*(pi+.7)
        if 1.72<t<2.0: continue
        k=int(i/8); s.ball(80*cos(t),60+88*sin(t),0,(13,13,11),'marmol' if k%3 else 'marmol2',10+k,1); s.ball(66*cos(t),60+74*sin(t),6,(3.2,3.2,3),'oro',60,8)
    for i in range(7): t=.25+i*.44; s.ball(80*cos(t),60+88*sin(t),12,(4.6,4.6,2),'noche' if 1.6<t<2.1 else 'sol',61,9)
    return s.image()
def muro(seed=1):
    s=S(150,seed=seed)
    for f,(a,b) in enumerate(((-50,50),(-50,34 if seed%2 else 50),(-50,-8) if seed%2 else (-4,50),(-46,-26) if seed%2 else (20,44))):
        x=a-(f%2)*7; k=0
        while x<b:
            w=17 if (k+f)%3 else 12
            if min(b,x+w)-max(a,x)>3: W.block(s,max(a,x),min(b,x+w),f*11,f*11+11,10,'marmol' if (k+f*2+seed)%4 else 'marmol2',2+f*9+k,f*9+k+seed)
            x+=w; k+=1
    for x,h in ((-38,20),(-30,26),(18,12),(26,16)): s.ball(x if seed%2 else -x,h,14,(7,5,4),'ocaso',80,70)
    return s.image()
def cascotes(seed=1):
    s=S(70,seed=seed)
    for i,(x,z,r) in enumerate(((-13,2,7),(3,-3,9),(14,5,6),(-2,9,5))): s.ball(x,r*.6,z,(r*1.2,r*.8,r),'marmol' if (i+seed)%3 else 'marmol2',1+i,i)
    s.ball(-10,9,4,(6,3,3),'ocaso',9,9); return s.image()
def caballete():
    s=S(90)
    for x in (-10,10): s.rod((x*1.4,0,5),(x*.3,46,-2),1.7,1.4,'madera',1,n=30)
    bloque(s,-16,16,14,40,2,'madera',2); bloque(s,-14,14,16,38,0,'cielo',3); R=s.R; Y,X=np.mgrid[0:R.n,0:R.n]; d=np.hypot(X-R.n/2+.5,Y-s.foot+27)
    for r,m_,p in ((9,'vino',4),(7,'sol',5),(5,'noche',6)): k=d<r; R.z[k]=400+p; R.part[k]=p; R.mat[k]=F.NAMES.index(m_); R.tone[k]=.4 if p==5 else 0
    return s.image()
# --- botín, a tamaño de icono
def icono(f):
    F.FOOT=34.; R=E.Raster(44,1.); f(R); return R.draw()[0]
def _ag(R): R.cap((-11,1,0),(-5,8,0),1.8,1.8,0,1,'noche'); R.cap((-9,11,0),(-1,4,0),2,2,0,2,'oro',1); R.cap((-4,9,0),(11,26,0),4.2,3,0,3,'oro',.5); R.cap((11,26,0),(15,31,0),3,.4,0,3,'oro',.5); R.cap((-3,11,3),(9,25,3),1,.9,0,4,'sol',2); R.ell((-5,8,3),(2.6,2.6,2),0,5,'noche',3)
def _fa(R): R.cap((-9,-1,0),(1,24,0),1.6,1.5,0,1,'oro'); E.tube(R,0,((1,24,0),(4,31,0),(10,31,0),(13,26,0)),(1.6,1.7,1.5,1.1),2,'oro',.4); R.ell((12,16,0),(6,7,4),0,3,'sol',1); R.ell((12,16,4),(3.6,3.8,2),0,4,'noche',2); R.ell((12,24,0),(6.6,2,4),0,5,'noche',2); R.ell((12,8.5,0),(6,1.8,4),0,5,'noche',2)
def _lu(R):
    for s in (-1,1): E.tube(R,0,[(s*x,h,0) for x,h in ((3,2),(11,5),(15,14),(12,23),(5,29))],(.5,3.4,4.2,3.2,.4),2+s,'marmol',.5); R.cap((s*9.5,11,3),(s*12,18,3),1.5,1.2,0,5+s,'vino',5); R.ell((s*12,7,4),(1.6,1.6,1),0,8,'sol',6)
def _ma(R):
    for s in (-1,1): R.cap((s*5,23,0),(s*6,12,1),6,5.4,0,2+s,'marmol',.5); R.cap((s*6,12,1),(s*2.4,0,1),5.4,1,0,2+s,'marmol',.5); R.cap((s*2.6,13,6),(s*9,16,4.5),1.9,1.2,0,5,'noche',3); R.cap((s*8,24,0),(s*13,33,0),3,.5,0,6,'noche',-1)
    R.cap((0,26,5),(.5,4,6),.7,.7,0,7,'sol',3)
def _se(R):
    for p in range(11): t=p/11*TAU; R.ell((10.5*cos(t),14+10.5*sin(t),0),(4.4,4.4,2),0,1+p%2,'flor',0)
    R.ell((0,14,3),(8,8,3),0,4,'noche',1)
    for x,h in ((-3,16),(3,15),(0,11),(-1,19)): R.ell((x,h,6),(1,1.5,.8),0,5,'sol',2)
def _co(R):
    for a,b,r in (((-4,2,0),(-8,27,0),4.4),((3,1,2),(7,31,0),5),((0,0,4),(0,17,4),3.8)): E.spike(R,0,a,b,r,int(r*3),'sol',.3)
    R.ell((0,2,0),(10,4,6),0,40,'noche',1)
def _re(R): R.ell((0,13,0),(13,13,4),0,1,'oro'); R.ell((0,13,3),(10.4,10.4,3),0,2,'marmol',1); R.cap((0,13,6),(0,20.5,6),1,.8,0,3,'noche',2); R.cap((0,13,6),(.1,18,6),1.3,1,0,3,'noche',2); R.ell((0,13,7),(1.8,1.8,1),0,4,'vino',3); R.ell((0,28,0),(3.4,3.4,2),0,5,'oro',-1); [R.ell((4+i*2.6,30+1.8*sin(i*1.3),0),(1.5,1.1,1),0,6+i%2,'oro',-2) for i in range(5)]
def _pa(R):
    R.ell((0,8,0),(15,8.6,9),0,1,'pan')
    for x in (-7,0,7): R.cap((x-2,13,6),(x+3,9,9),1.4,1.2,0,2,'marmol',2)
    R.ell((0,2,-2),(17,3,10),0,3,'vino',-1)
BOTIN=[('Aguja de Mediodía','Espada',_ag),('Farol del Último Turno','Báculo',_fa),('Medias Lunas','Colmillos',_lu),('Máscara Partida','Casco',_ma),('Girasol Ciego','Material',_se),('Esquirla de Corona','Material raro',_co),('Reloj Parado','Reliquia',_re),('Pan de la Última Cena','Comida',_pa)]

import contextlib
def con_pie(f,*a): im=f(*a); return im,int(F.FOOT)


# --- lo que usa el juego
def piedra_hora():
    """Monolito de la zona: una aguja de reloj partida, con su aro. Al purificarla suena su hora."""
    s = S(190, seed=9); W.block(s, -24, 24, 0, 8, 17, 'marmol2', 1, 1); W.block(s, -18, 18, 8, 15, 13, 'marmol', 2, 2)
    for i in range(11): w = 13 - i * .75; bloque(s, int(-w), int(w), 15 + i * 9, 24 + i * 9, 2, 'noche' if i % 4 == 3 else 'marmol', 3 + i, 20 + i)
    for i in range(5): s.ball(0, 24 + i * 13, 16, (2.2 - i * .2, 4, 1.6), 'sol', 30, 90)
    aro(s, 0, 108, 2, 25, 2.6, 31, .9, pi / 2, 'oro', 90, 60); eclipse(s, 0, 108, 6, 8, 32); return s.image()
def trofeo():
    s = S(64); W.block(s, -11, 11, 0, 7, 9, 'marmol2', 1, 1); W.block(s, -8, 8, 7, 14, 7, 'marmol', 2, 2); aro(s, 0, 30, 0, 11, 1.8, 3, .9, pi / 2, 'oro', 50); eclipse(s, 0, 30, 1, 5, 4); return s.image()
def brasero():
    s = S(110); W.block(s, -11, 11, 0, 8, 11, 'marmol2', 1, 2); s.rod((0, 7, 0), (0, 24, 0), 4, 6, 'marmol', 2, n=14); s.ball(0, 28, 0, (15, 5.5, 12), 'noche', 3); s.ball(0, 31, 0, (15.6, 2, 12.6), 'oro', 4, 1)
    for x, h, r in ((-6, 9, 4.4), (6, 11, 4.6), (0, 18, 6)): s.rod((x, 32, 1), (x * .5, 32 + h, 1), r, .6, 'sol', 5, 2, n=12)
    return s.image()
ECLIPSE = dict(
    marble_column=lambda: columna(74, False), marble_column_broken=lambda: columna(46), marble_stump=lambda: columna(24), fallen_column=caida, sun_lamp=farol, sundial=lambda: reloj(False), sun_brazier=brasero,
    ruin_house_a=lambda: casa(1), ruin_house_b=lambda: casa(2, 52), ruin_house_c=lambda: casa(3, 58, 'cielo'), tree_dusk_a=lambda: arbol(3), tree_dusk_b=lambda: arbol(8), tree_dusk_c=lambda: arbol(12),
    sunflowers=lambda: girasoles(3, 1), sunflowers_b=lambda: girasoles(4, 5), veiled_statue=estatua, feast_table=mesa, telescope=telescopio, ruin_wall_a=lambda: muro(1), ruin_wall_b=lambda: muro(2),
    marble_rubble=lambda: cascotes(1), marble_rubble_b=lambda: cascotes(2), easel=caballete, monolith_hour=piedra_hora, trophy_eclipse=trofeo,
    node_wood_eclipse=W.dressed(W.node_wood, trunk='tallo', glow='oro', leaf2='ocaso'), node_ore_eclipse=W.dressed(W.node_ore, basalt='marmol2', lava='sol'), node_fiber_eclipse=W.node_bloom('ocaso', 'flor', 28))
