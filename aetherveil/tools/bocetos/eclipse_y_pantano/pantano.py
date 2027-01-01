"""Naerun en los Pantanos de Éter Negro: agua negra que refleja, árboles ahogados y las tablillas con nombres.
  python3 pantano.py hoja.png t1 t2…   |   python3 pantano.py v <0..3>"""
from objetos import *
from naerun import *; EN_PIE=dict(PIE)
import mapa as MP, subprocess
W,H=540,675; CX,PIE=270,452; DUR=16.; FPS=30
hx=MP.hx; rampa=MP.rampa; texto=MP.texto; yy,xx=np.mgrid[0:H,0:W].astype(np.float32); N1=MP.N1[:H]; N2=MP.N2[:H]
def pega(im,o,x,y,pie,luz=None): MP.pega(im,o,x,y,pie,luz)
F.MAT.update({k:[F.hx(c) for c in v.split()] for k,v in dict(musgo='#14302e #1f4a42 #356a58 #7fae86 #0c201f',junco='#33505a #55808a #8fb8b4 #dcefe0 #1c303a',cera='#8a7a6a #c4b498 #eee0c0 #fffaf0 #4c4038',bronce='#3a3a34 #5c6050 #888c6c #c8c89a #22221e').items()}); F.NAMES[:]=list(F.MAT)
import build_props as WP; S=WP.Scene
def tabl(s,x,y,z,part,viva=True):
    s.rod((x,y,z),(x,y-7,z),3.,3.,'tablilla',part,3,n=7)
    for i,d in enumerate((-1,-3.6,-6)): s.rod((x-1.4,y+d,z+3),(x+(1.4,.4,1)[i],y+d,z+3),.75,.75,'rosa' if viva and i==0 else 'barro',part+1,6,n=3)
def sauce(seed,n=5):
    s=S(230,foot=206,seed=seed); r=s.rng; sg=1 if seed%2 else -1
    for a in range(7): t=a/7*TAU; s.rod((0,16,0),(cos(t)*24,-1,sin(t)*16),6,2,'rama',1,n=16)
    s.rod((0,4,0),(sg*8,60,0),10,7.5,'rama',1,n=50); s.rod((sg*8,60,0),(sg*-4,112,0),7.5,4.4,'rama',1,n=50)
    k=0
    for (x,y),(ex,ey) in (((sg*6,66),(sg*58,104)),((sg*2,84),(sg*-52,120)),((sg*-3,104),(sg*24,150)),((sg*-4,112),(sg*-24,160))):
        s.rod((x,y,0),((x+ex)/2,(y+ey)/2+5,2),5,3.2,'rama',2,n=30); s.rod(((x+ex)/2,(y+ey)/2+5,2),(ex,ey,0),3.2,1.,'rama',2,n=30)
        for u in (.45,.72,.97)[:n]:
            px,py=x+(ex-x)*u,y+(ey-y)*u+4*(1-abs(2*u-1)); L=18+r.random()*20; s.rod((px,py,2),(px,py-L,2),.8,.8,'junco',5,2,n=int(L)); tabl(s,px,py-L,2,6+k,k%3!=1); k+=2
    for i in range(5): s.ball(r.uniform(-9,9),10+i*13,8,(5,4,3),'musgo',40,4)
    return s.image()
def barca():
    s=S(130)
    for i in range(61):
        u=(i-30)/30; w=13*(1-u*u)**.5+1; y=5+8*u*u; s.ball(u*44,y-3,0,(1.8,5,w),'rama',1); s.ball(u*44,y+2,0,(1.8,1.4,w+.8),'tablilla',2,1); s.ball(u*40,y+2.4,0,(1.8,1,max(.5,w-2)),'barro',3,3)
    for x,h in ((-22,10),(-10,15),(2,8),(14,13),(24,9)): s.rod((x,6,2),(x,6+h,2),2.6,2.4,'cera',4,9,n=12); s.ball(x,10+h,2,(1.6,3,1.4),'rosa',5,12)
    return s.image()
def juncos(seed):
    s=S(80,seed=seed)
    for i in range(9): x=(i-4)*4+s.rng.uniform(-2,2); h=s.rng.uniform(18,38); s.rod((x,0,i%3*3),(x+s.rng.uniform(-5,5),h,i%3*3),1.5,.8,'junco',1+i%3,n=26); (i%3==0) and s.rod((x,h-5,i%3*3+1),(x,h+4,i%3*3+1),2.4,2.2,'rama',5,2,n=8)
    return s.image()
def poste(n=3):
    s=S(110); s.rod((0,0,0),(0,56,0),3.6,3.,'rama',1,n=40); s.rod((-19,50,0),(19,53,0),2.6,2.2,'rama',2,1,n=30)
    for i in range(n): x=-14+i*14; s.rod((x,50,3),(x,40-4*(i%2),3),.8,.8,'junco',3,3,n=8); tabl(s,x,39-4*(i%2),3,4+i*2,i!=1)
    return s.image()
def campana():
    s=S(130); s.rod((-26,0,0),(-20,70,0),4,3.4,'rama',1,n=40); s.rod((26,0,0),(20,70,0),4,3.4,'rama',1,n=40); s.rod((-27,68,0),(27,68,0),4,4,'rama',2,2,n=40)
    for i in range(30): u=i/29; r=4+10*u**.6+4*max(0,u-.8)*5*.6; s.ball(0,60-34*u,3,(r,1.8,r),'bronce',3+(1 if .74<u<.82 else 0),4)
    s.ball(0,23,6,(3.6,4,3.6),'barro',6,6); s.ball(-7,42,15,(5,7,2),'musgo',7,9); return s.image()
def nenufar():
    s=S(60)
    for x,z,r in ((-9,0,10),(8,5,8),(4,-7,6)): s.ball(x,0,z,(r,1.2,r),'musgo',1+int(x),0)
    for p in range(7): t=p/7*TAU; s.ball(-9+4*cos(t),4,4*sin(t),(3,3.4,3),'velo2',9,2)
    s.ball(-9,6,1,(2.2,2.4,2.2),'rosa',10,4); return s.image()
O={k:con_pie(f,*a) for k,f,a in (('s1',sauce,(1,)),('s2',sauce,(2,)),('s3',sauce,(5,)),('barca',barca,()),('j1',juncos,(1,)),('j2',juncos,(4,)),('j3',juncos,(9,)),('poste',poste,()),('camp',campana,()),('nen',nenufar,()))}
PUESTO=[('s1',66,262),('s2',470,258),('s3',20,402),('s2',528,416),('s1',186,206),('s3',356,200),('barca',92,540),('camp',470,566),('poste',64,640),('poste',392,658),('j1',160,300),('j2',394,296),('j3',34,500),('j1',520,496),('j2',26,668),('j3',500,668),('nen',150,470),('nen',412,480),('nen',118,372),('nen',440,370),('j2',230,250),('j1',300,246)]
ORILLA=584+10*np.sin(xx*.021+1)+(N2-.5)*40
def fondo0():
    im=np.zeros((H,W,3),np.float32); k=np.clip(yy/H,0,1)[...,None]; im[:]=hx('#0c1420')*(1-k)+hx('#101a28')*k
    for y0,c in ((150,'#16283a'),(196,'#122032')):                          # bosque ahogado, lejos
        for j in range(26):
            x=(j*61+y0)%W; w=4+j%5*2; im[:y0+j%7*3,x:x+w]=hx(c); 
            for b in range(3): y=int(24+b*40+j*13%30); d=1 if (j+b)%2 else -1; [im.__setitem__((slice(max(0,y-q//2),max(0,y-q//2)+2),min(W-1,max(0,x+w//2+d*q))),hx(c)) for q in range(22)]
    b=np.exp(-((yy-205)/46)**2)[...,None]; im=im*(1-.5*b)+hx('#3a5668')*.5*b
    return im
FONDO=fondo0()
def reflejo(im,o,x,y,pie,t,f=.42):
    """El agua negra devuelve la figura al revés, rota en tiras."""
    h,w=o.shape[:2]; x0=int(x)-w//2
    for d in range(0,min(pie,int(H-y)-1)):
        Y=int(y)+int(d*.62)+2
        if Y>=H: break
        q=int(2.2*sin(Y*.42+t*3)+1.5*sin(Y*.17-t*2)); r=o[pie-d]; m=r[:,3]>0; X=np.nonzero(m)[0]+x0+q; k=(X>=0)&(X<W); X=X[k]
        im[Y,X]=im[Y,X]*(1-f)+r[m][k][:,:3]*f*.8
def capa_orilla(im,t):
    m=yy>ORILLA; im[m]=hx('#1c2a30'); im[m&(N1>.5)]=hx('#223640'); im[m&(N1>.62)]=hx('#2b4644'); im[(yy>ORILLA)&(yy<ORILLA+3)]=hx('#5a7f86'); im[(yy<ORILLA)&(yy>ORILLA-2.2-1.5*sin(t*2))]=hx('#3c5668')
    for j in range(9):                                                      # pasarela hacia el agua
        y=560+j*13; im[y:y+10,226+(j*5)%7:318-(j*3)%8]=hx('#4a3a44'); im[y:y+2,226+(j*5)%7:318-(j*3)%8]=hx('#7c6464'); im[y+9:y+11,226+(j*5)%7:318-(j*3)%8]=hx('#181420'); im[y+5,(240+j*17)%50+230:(240+j*17)%50+252]=hx('#33272f')
DOS=9.6; GOLPE=7.7
ALZA={**EN_PIE,'dy':3.,'ln':-4.,'lh':(38.,46.,20.),'rh':(34.,122.,8.),'al':.95,'up':.9,'eye':1.5,'core':1.4,'mano':.3}
PUNO={**HINCADO,'lh':(30.,16.,38.),'rh':(16.,6.,40.),'rk':(20.,26.,20.),'al':.9,'up':.55,'eye':1.6,'core':1.5}
BAJA={**ABRE,'al':1.0,'up':.1,'lh':(50.,30.,26.),'rh':(50.,30.,26.)}
LINEA=[(0,HINCADO),(2.9,HINCADO),(4.1,EN_PIE),(4.5,EN_PIE),(5.0,ABRE),(6.5,ABRE),(7.1,ALZA),(7.55,ALZA),(7.7,PUNO),(8.9,PUNO),(9.55,CARGA),(9.8,ABRE),(12.0,ABRE),(12.4,BAJA),(12.9,ABRE),(13.3,BAJA),(13.9,ABRE),(20,ABRE)]
def postura(t):
    for (a,p),(b,q) in zip(LINEA,LINEA[1:]):
        if a<=t<b: return mix(p,q,rampa(t,a,b))
HER=(('galid',196,624),('cinderforged',246,636),('mycelid',300,634),('noctalid',350,622))
_J={}
def jef(tp,dos):
    if tp not in _J: _J.clear(); _J[tp]=naerun(postura(tp),tp*TAU/2.6,dos)
    return _J[tp]
def figura_ligera(im,x,y,f,g,t):                                             # un nombre suelto: tablilla con estela
    c=hx('#ff8cc8'); 
    for q in range(9): X,Y=int(x-q*2.2*cos(g)),int(y-q*1.5*sin(g)); w=max(1,4-q//2); s=im[max(0,Y):Y+w,max(0,X):X+w]; s[:]=s*(1-.55*f)+c*.55*f
    X,Y=int(x),int(y); im[max(0,Y-7):Y+5,max(0,X-3):X+4]=hx('#2a1820'); im[max(0,Y-6):Y+4,max(0,X-2):X+3]=hx('#ffd0e8'); im[max(0,Y-4):max(0,Y-3),max(0,X-1):X+2]=hx('#c83a8c'); im[max(0,Y-1):max(0,Y),max(0,X-1):X+1]=hx('#c83a8c')
def halo(im,cx,cy,r,col,f): d=np.clip(1-np.hypot(xx-cx,yy-cy)/r,0,1); im+=((np.floor(d*6)/6)**1.5*f)[...,None]*col
def cuadro(t):
    tp=int(t*15)/15; dos=t>=DOS; on=rampa(t,1.6,4.); rot=max(0,1-(t-DOS)/1.) if dos else 0; gol=max(0,1-(t-GOLPE)/1.1) if t>=GOLPE else 0; rosa=hx('#ff6fb4')
    o,A=jef(tp,dos); sube=rampa(t,DOS,DOS+.9)*(34+6*sin(tp*3.2)+14*sum(max(0,1-abs(t-q)/.45) for q in (12.9,13.9))); im=FONDO.copy(); L=[]
    agua=(yy>226)&(yy<ORILLA); im[agua]=hx('#0b121e'); im[agua&(np.sin(yy*.55+np.sin(xx*.03+t*.5)*2+t*.9)>.9)&(N1>.42)]=hx('#1c3042')
    halo(im,CX,PIE-70,250,hx('#7a3a90'),(.10+.30*on+.35*rot)); halo(im,CX,PIE-90,130,rosa,.10+.10*on+.25*gol+.3*rot)
    for k,x,y in PUESTO:
        if y<560 and k!='nen': reflejo(im,O[k][0],x,y,O[k][1],t,.3)
    reflejo(im,o,CX,PIE+sube*.62,PK,t,.5)
    rr=np.hypot(xx-CX,(yy-PIE-4)/.45)
    for j in range(3): r=(t*26+j*52)%156+34; m=(np.abs(rr-r)<1.6)&agua; im[m]=im[m]*.6+hx('#5a7f96')*.4*(1-r/200)
    if gol:
        u=t-GOLPE; r=u*340; m=(np.abs(rr-r)<10*gol)&(yy>226); im[m]=hx('#ffb6dc'); m=(np.abs(rr-r+20)<5*gol)&(yy>226); im[m]=hx('#c83a8c')
    capa_orilla(im,t); luz=np.ones((H,W,3),np.float32)*(.62+.38*on)+gol*.25*(rosa/255)+rot*.5
    for k,x,y in PUESTO: L.append((y,O[k],x,y,np.array((.82,.9,1.))*(.72+.28*on)))
    for r,x,y in HER: L.append((y,(MP.her(r,4,32+int(t*4+x)%4),80),x,y+10*rampa(t,GOLPE+.1,GOLPE+.4)+6*rampa(t,12.1,12.5),np.array((.9,.86,1.))))
    L.append((PIE,(o,PK),CX,PIE-sube,(.55+.45*on)+gol*.25+rot*.4))
    for y,(s,p),x,y2,l in sorted(L,key=lambda q:q[0]): pega(im,s,x,y2,p,l)
    if t>=GOLPE and t<GOLPE+1.5:                                           # raíces que brotan en tres líneas hacia los jugadores
        for g in (-.62,0,.62):
            for j in range(6):
                u=(t-GOLPE-.07*j)/.9
                if 0<u<1:
                    d=46+j*26; x=CX+d*sin(g)*1.1; y=PIE+10+d*cos(g)*.95; h=46*sin(math.pi*min(1,u*1.15))**.6 if u<.87 else 4
                    for q in range(int(h)):
                        w=max(1,int(6*(1-q/h)+.8)); X=int(x+5*sin(q*.16+j+g*3)); Y=int(y-q)
                        if 0<=Y<H and w<X<W-w-1: im[Y,X-w-1:X+w+2]=hx('#181018'); im[Y,X-w:X+w]=hx('#553f45'); im[Y,X-w:X-w+max(1,w//2)]=hx('#94786c'); q>h-7 and im.__setitem__((Y,slice(X-w,X+w)),rosa)
    for j in range(22 if not dos else 46):                                 # los nombres: suben despacio; en la segunda fase, lo rodean
        if dos:
            q=rampa(t,DOS,DOS+1.2); g=j*2.399+t*(.9+.25*(j%3)); R_=(60+ (j*37%150))*q; x=CX+R_*cos(g)*1.15; y=PIE-96-sube*.7+R_*sin(g)*.62; 
            if 4<x<W-5 and 8<y<H-8: figura_ligera(im,x,y,1,g+math.pi/2,t)
        else:
            f=(t*.07+j*.171)%1; x=(j*97)%W+8*sin(t+j); y=560-f*420; X,Y=int(x),int(y); 
            if 2<X<W-4: im[Y:Y+4,X:X+2]=im[Y:Y+4,X:X+2]*(1-.8*(1-f))+rosa*.8*(1-f)
    nb=(np.sin(xx*.012+t*.35+np.sin(yy*.03)*1.4)+np.sin(xx*.021-t*.22+yy*.01)); nb=np.floor(np.clip(nb-.2,0,1.4)*3)/3; f=(nb*np.exp(-((yy-262)/50)**2)*.20+nb*np.exp(-((yy-600)/60)**2)*.10)[...,None]; im=im*(1-f)+hx('#7fa0b0')*f     # bruma
    if 12.05<t<14.2:                                                       # aletazo: rayas de viento hacia abajo
        q=(t-12.05)%.9/.9
        for j in range(40): g=(j/40-.5)*2.3; d=70+q*330+(j*37%60); x=int(CX+d*sin(g)*.8); y=int(PIE-60+d*cos(g)*.62); 2<x<W-3 and 0<y<H-14 and im.__setitem__((slice(y,y+12),slice(x,x+2)),im[y:y+12,x:x+2]*.4+hx('#ffd0ea')*.6)
    im+=(hx('#ffe0f2')-im)*max(0,1-(t-DOS)/.4)*.9*dos; im+=(rosa-im)*max(0,gol-.88)*3
    im*=(1-.55*np.clip(((xx/W-.5)**2+(yy/H-.5)**2)*2-.22,0,1))[...,None]
    def rot_(y,h,al): 
        sh=np.exp(-((yy-y)/h)**2)[...,None]*.78*al; return im*(1-sh)+np.array((5,7,14))*sh
    if 4.9<t<7.2: al=min(1,(t-4.9)*4,(7.2-t)*4); im=rot_(74,44,al); texto(im,'NAERUN',FT,30,(232,236,226),al,3); texto(im,'El que carga con todos',FB,84,(255,160,208),al*min(1,max(0,(t-5.3)*3)),2)
    if 10.4<t<13.6: al=min(1,(t-10.4)*4,(13.6-t)*4); im=rot_(654,18,al); texto(im,'Segunda fase: suelta los nombres',FB,642,(255,208,234),al,2)
    im=np.clip(im,0,255); q=4*gol**2+4*rot**2
    if q>.4: im=np.roll(im,(int(q*sin(t*70)),int(q*cos(t*57))),(0,1))
    return (im*min(1,t*2+.05)*min(1,(DUR-t)*3)).astype(np.uint8)
FB,FT=MP.FB,MP.FT
if __name__=='__main__':
    if sys.argv[1]=='v':
        k=int(sys.argv[2]); T=int(DUR*FPS); ff=subprocess.Popen(f'ffmpeg -v error -y -f rawvideo -pix_fmt rgb24 -s {W}x{H} -r {FPS} -i - -vf scale=iw*2:ih*2:flags=neighbor -c:v libx264 -preset fast -crf 17 -pix_fmt yuv420p -threads 1 n{k}.mp4',shell=True,stdin=subprocess.PIPE)
        for n in range(T*k//4,T*(k+1)//4): ff.stdin.write(cuadro(n/FPS).tobytes())
        ff.stdin.close(); ff.wait()
    else:
        L=[float(x) for x in sys.argv[2:]]; o=Image.new('RGB',(W*min(4,len(L)),H*(-(-len(L)//4)))); [o.paste(Image.fromarray(cuadro(t)),(i%4*W,i//4*H)) for i,t in enumerate(L)]; o.save(sys.argv[1])
