"""Lámina de los acertijos: cuatro escenas en miniatura, dos por mapa. python3 acertijos.py salida.png"""
from pantano import *
import mapa as M
A,B_=270,300; im=np.zeros((2*(B_+74),2*A+6,3),np.float32); im[:]=hx('#160e1e'); J=[]
SUE=M.suelo(); losa=SUE[470:470+B_,135:135+A].copy(); hierba=SUE[1010:1010+B_,0:A].copy()
def her(r,row=4,col=33): return M.her(r,row,col)
def pon(c,o,x,y,p,luz=1.,som=True):
    if som:
        yy_,xx_=np.mgrid[0:c.shape[0],0:c.shape[1]]; m=((xx_-x)/(p*.16+4))**2+((yy_-y)/4)**2<1; c[m]*=.66
    h,w=o.shape[:2]; x0,y0=int(x)-w//2,int(y)-p; a0,b0=max(0,x0),max(0,y0); a1,b1=min(c.shape[1],x0+w),min(c.shape[0],y0+h)
    if a1>a0 and b1>b0: q=o[b0-y0:b1-y0,a0-x0:a1-x0]; m=q[...,3]>0; c[b0:b1,a0:a1][m]=q[m][:,:3]*luz
gy,gx=np.mgrid[0:B_,0:A].astype(np.float32)
def banda(c,x0,y0,x1,y1,w0,w1,col='#1c1038',bor='#ffcf6a'):
    vx,vy=x1-x0,y1-y0; u=((gx-x0)*vx+(gy-y0)*vy)/(vx*vx+vy*vy); d=np.abs((gx-x0)*vy-(gy-y0)*vx)/math.hypot(vx,vy); w=w0+(w1-w0)*u; m=(u>0)&(u<1)&(d<w); c[m]=c[m]*.3+hx(col)*.55; c[m&(d>w-2)]=hx(bor)
def fin(c,i,t,l):
    x,y=(i%2)*(A+6),(i//2)*(B_+74); im[y:y+B_,x:x+A]=np.clip(c,0,255); J.append((t,l,x+A/2,y+B_+5))
# 1 · la sombra es la llave
c=losa.copy(); banda(c,135,206,54,128,12,17); pon(c,M.OBJ['casa1'][0],56,112,M.OBJ['casa1'][1]); pon(c,M.OBJ['casa2'][0],212,112,M.OBJ['casa2'][1])
c[72:112,40:73]=c[72:112,40:73]*.25+hx('#ffcf6a')*.75; pon(c,M.OBJ['reloj'][0],135,226,M.OBJ['reloj'][1],1,False)
pon(c,her('cinderforged'),196,282,80); pon(c,her('galid'),76,282,80); fin(c,0,'La sombra es la llave',('Gira el reloj entre todos. La casa','que toca la sombra abre la puerta.'))
# 2 · puente de sombras
c=losa.copy(); g=(gy>104+7*np.sin(gx*.07))&(gy<202+6*np.sin(gx*.05+2)); c[g]=hx('#0c0716'); b=g&~np.roll(g,7,0); c[b]=hx('#4a3048'); s=g&((gx*13+gy*7).astype(int)%211==0); c[s]=hx('#b8c4ff')
for x,r in ((96,'galid'),(128,'cinderforged'),(160,'mycelid')): banda(c,x+6,246,x+20,92,11,11)
pon(c,M.OBJ['cofre'][0],150,72,M.OBJ['cofre'][1]); pon(c,M.OBJ['c2'][0],40,92,M.OBJ['c2'][1]); pon(c,M.OBJ['estatua'][0],236,262,M.OBJ['estatua'][1]); pon(c,M.OBJ['farol'][0],30,284,M.OBJ['farol'][1])
pon(c,her('noctalid'),144,150,80,1,False)
for x,r in ((92,'galid'),(124,'cinderforged'),(156,'mycelid')): pon(c,her(r),x,266,80)
fin(c,1,'Puente de sombras',('Las sombras se pueden pisar. Unos se','colocan y otro cruza. A solas, estatuas.'))
# 3 · el camino del reflejo
c=np.zeros((B_,A,3),np.float32); c[:]=hx('#0b121e'); c[(np.sin(gy*.55+np.sin(gx*.03)*2)>.9)]=hx('#1c3042'); c[:54]=hx('#1c2a30'); c[:54][N1[:54,:A]>.5]=hx('#2b4644'); c[52:55]=hx('#5a7f86'); c[252:]=hx('#1c2a30'); c[252:][N1[252:B_,:A]>.5]=hx('#2b4644'); c[251:254]=hx('#5a7f86')
TAB=((120,236),(146,210),(182,188),(172,158),(132,138),(98,112),(116,82)); ESP=270
for k,(x,y) in enumerate(TAB):                       # solo se ven en el agua: pálidas, onduladas
    for q in range(-7,8):
        o=int(2*sin((y+q)*.7)); c[y+q,x-17+o:x+17+o]=c[y+q,x-17+o:x+17+o]*.35+hx('#ff8cc8' if q in(-7,7) else '#8a5a90')*.6
for k,x,y in (('s2',228,50),('j1',36,120),('j2',240,190),('nen',50,206),('nen',226,122)): pon(c,O[k][0],x,y,O[k][1],1,False)
pon(c,O['poste'][0],46,278,O['poste'][1]); pon(c,her('mycelid'),182,188,80,1,False); pon(c,her('noctalid'),112,286,80); pon(c,her('galid'),160,290,80)
fin(c,2,'El camino del reflejo',('El puente no está: solo se ve en el','agua. Mira el reflejo y pisa ahí.'))
# 4 · la campana que aparta el agua
c=np.zeros((B_,A,3),np.float32); c[:]=hx('#0b121e'); c[(np.sin(gy*.55+np.sin(gx*.03)*2)>.9)]=hx('#1c3042'); r=np.hypot(gx-135,(gy-150)/.72)+(N2[:B_,:A]-.5)*10; d=r<112; c[d]=hx('#2a2f34'); c[d&(N1[:B_,:A]>.5)]=hx('#39403e'); c[(r>=112)&(r<118)]=hx('#8fc4d0'); c[(r>=118)&(r<122)]=hx('#3c5668')
for w in (34,62,88): m=np.abs(r-w)<1.3; c[m]=c[m]*.5+hx('#ffb6dc')*.5
pon(c,O['barca'][0],72,212,O['barca'][1]); pon(c,M.OBJ['cofre'][0],204,128,M.OBJ['cofre'][1],np.array((.7,.85,.95))); pon(c,O['poste'][0],66,120,O['poste'][1]); pon(c,O['camp'][0],135,166,O['camp'][1])
pon(c,her('cinderforged'),136,196,80); pon(c,her('galid'),186,152,80); pon(c,her('noctalid'),158,238,80); pon(c,O['j1'][0],18,70,O['j1'][1],1,False); pon(c,O['j3'][0],250,262,O['j3'][1],1,False)
fin(c,3,'La campana aparta el agua',('Golpéala y el fondo queda seco unos','segundos. Uno toca y los demás corren.'))
im=np.kron(im,np.ones((2,2,1),np.float32))
for t,l,x,y in J:
    w=lambda s: FB.getbbox(s)[2]
    M.texto(im,t,FB,int(y*2),hx('#ffe2a0'),1,3,x*2-w(t)*1.5)
    for k,s in enumerate(l): M.texto(im,s,FB,int(y*2+46+k*30),hx('#e6c8d0'),1,2,x*2-w(s))
Image.fromarray(np.clip(im,0,255).astype(np.uint8)).save(sys.argv[1])
