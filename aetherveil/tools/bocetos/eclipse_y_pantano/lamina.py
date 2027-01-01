"""Lámina del mapa: las criaturas junto a un jugador, los objetos del escenario y el botín."""
from mapa import *
W_,H_=540,760; im=np.zeros((H_,W_,3),np.float32); im[:]=hx('#2c1830'); im[48:262]=hx('#5a3450'); im[262:534]=hx('#4a2a46')
for y in (48,262,534): im[y-1:y+1]=hx('#c98f4a')
MP=globals()
def pon(o,x,y,p):
    a=o[...,3]>0
    for d in range(-3,4): w=int(p*.28*(1-(d/4)**2)**.5); s=im[int(y)+d,int(x)-w:int(x)+w]; s*=.72
    h,w=o.shape[:2]; x0,y0=int(x)-w//2,int(y)-p; a0,b0=max(0,x0),max(0,y0); a1,b1=min(W_,x0+w),min(H_,y0+h); q=o[b0-y0:b1-y0,a0-x0:a1-x0]; m=q[...,3]>0; im[b0:b1,a0:a1][m]=q[m][:,:3]
def rot(t,y,x,c='#ffe2a0',k=1):
    w=FB.getbbox(t)[2]*k; texto(im,t,FB,y,hx(c),1,k,x-w/2)
texto(im,'RUINAS DEL ECLIPSE',FT,4,hx('#ffe2a0'),1,2)
pon(np.array(heroes.heroe('galid',0,32)),48,178,80); rot('Jugador',190,48,'#b8c4d8')
for (n,c,u,yw),x,a,b in zip((('dusk_hound','windup',.5,30),('gnomon_guard','windup',.8,20),('dawnless_lamplighter','idle',.2,0),('blind_astronomer','windup',.7,0)),(140,244,358,468),('Can de Penumbra','Centinela','Farolero','Astrónomo'),(('Ataca en jauría,','huye de la luz'),('Para de frente,','pega en círculo'),('Lanza eclipses','desde lejos'),('Tira planetas','que dan la vuelta'))):
    o,p=dibuja(n,c,u,yw); pon(o,x,178,p); rot(a,190,x); rot(b[0],208,x,'#e6b8b0'); rot(b[1],221,x,'#e6b8b0')
for k,x,y in (('casa1',74,392),('a1',176,392),('m1',262,392),('estatua',338,392),('farol',392,392),('tel',446,392),('c2',508,392),('mesa',50,500),('cofre',112,500),('caida',186,500),('g4',274,500),('cab',334,500),('r1',382,500),('c1',424,500),('g2',462,500),('c3',508,500)): pon(OBJ[k][0],x,y,OBJ[k][1])
rot('Objetos del escenario',512,270,'#e6b8b0')
for i,(n,t,f) in enumerate(BOTIN):
    x=68+(i%4)*135; y=548+(i//4)*104; a=icono(f); im[y:y+52,x-26:x+26]=hx('#1c0e22'); im[y:y+52,x-26:x-25]=im[y:y+52,x+25:x+26]=im[y:y+1,x-26:x+26]=im[y+51:y+52,x-26:x+26]=hx('#c98f4a'); m=a[...,3]>0; im[y+4:y+48,x-22:x+22][m]=a[m][:,:3]; rot(n,y+56,x); rot(t,y+70,x,'#e6b8b0')
Image.fromarray(np.clip(im,0,255).astype(np.uint8)).resize((1620,2280),0).save('ruinas-enemigos-y-objetos.png')
