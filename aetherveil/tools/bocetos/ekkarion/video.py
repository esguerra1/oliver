from escena import *
def rampa(t,a,b): u=min(max((t-a)/(b-a),0),1); return u*u*(3-2*u)
DUR=15.0; FPS=30
NAP={**REST,'lh':(30.,22.,30.),'rh':(30.,22.,30.),'ln':12.,'dy':-16.,'eye':0.,'core':.35,'cl':.2,'hd':-7.}
CURL={**REST,'lh':(18.,46.,30.),'rh':(18.,46.,30.),'ln':10.,'dy':-9.,'eye':.5,'core':1.4,'cl':.1,'hd':-5.}
LINEA=[(0,NAP),(1.5,NAP),(2.6,RAISE),(3.1,RAISE),(3.7,REST),(6.0,REST),(6.45,RAISE),(6.75,RAISE),(6.88,SLAM),(7.5,SLAM),(8.1,CURL),(8.7,CURL),(8.85,RAISE),(9.9,RAISE),(10.5,REST),(11.9,REST),(12.3,GRASP),(13.4,GRASP),(14.0,REST),(20,REST)]
def postura(t):
    for (a,p),(b,q) in zip(LINEA,LINEA[1:]):
        if a<=t<b: return mix(p,q,rampa(t,a,b))
DOS=8.8
HER=[(r,x,y) for r,x,y in (('galid',118,414),('cinderforged',160,426),('mycelid',204,424),('noctalid',246,412))]
def cuadro(t):
    tp=int(t*15)/15; a=tp*TAU/2.; d=rampa(t,DOS-.1,DOS+.5); dos=t>=DOS; pal=tinte(d); P=postura(tp)
    on=rampa(t,.9,2.4); golpe=max(0,1-(t-6.86)/.8) if t>=6.86 else 0; rot=max(0,1-(t-DOS)/.9) if t>=DOS else 0; carga=rampa(t,7.9,8.75)*(t<DOS)
    im=SUELO.copy(); sellos(im,t,pal,(.18+.5*on)+.9*golpe+.9*rot+.3*d); fondo(im)
    bx=CX; by=PIE
    halo(im,bx,by-10,210,pal[1],.35*on+.25*rot); halo(im,bx,by-60,150,pal[2],.14*on+.2*golpe)
    o,A=jefe(P,a,dos); ox,oy=bx-N/2,by-FOOT; sx,sy=A['sol'][0]+ox,A['sol'][1]+oy
    fuego(im,bx,by+6,104,118*on+30*rot,t,[c*.62 for c in pal],.92*on+.3*rot,1)
    halo(im,sx,sy,120,pal[2],(.30+.25*d)*on+.4*rot)
    if dos:
        up=min(1.,.25+.75*rampa(t,DOS+.15,DOS+1.3))
        for s in (-1,1):
            g=sierpe(s,a*.5+s*.6,up); pega(im,g,bx-M2,by-400)
    sombra(im,bx,by+6,84,24,.55); sol(im,sx,sy,13.5*max(.05,on)*(1+.12*golpe+.25*rot-.35*carga),t,pal,(.75+.35*d)*on+.1)
    al=(yy-(by-170))/170; luz=np.ones((H,W,3),np.float32)*(.38+.62*on)+np.clip(al-.45,0,1)[...,None]*(pal[2]/255)*.75*on; luz*=1+.5*golpe*(pal[3]/255)+.3*rot
    pega(im,o,ox,oy,luz)
    for k,p in enumerate(A['tazas']): fuego(im,p[0]+ox,p[1]+oy+3,15,(30+4*sin(t*5+k))*on+22*rot+14*golpe,t*1.2,pal,1.15*on,5+k,0,(.26,.36,.48,.62,.8))
    if P['cl']>.65 and t>2:
        for k,p in enumerate(A['manos']):
            f=rampa(P['cl'],.65,.95); fuego(im,p[0]+ox,p[1]+oy-4,13*f+.1,28*f+.1,t*1.2,pal,1.1,9+k,0,(.26,.36,.48,.62,.8))
    fuego(im,bx,by+22,96,48*on+18*golpe+14*rot,t,pal,.98*on,3,16)
    if t>=6.86 and t<7.9:                                         # el golpe: dos aros que corren por el suelo y columnas
        u=(t-6.86); r=u*330; m=(np.abs(rad-r)<9*(1-u)+1)&(yy>PIE-170); im[m]=pal[3]; m=(np.abs(rad-r+16)<4*(1-u)+.6)&(yy>PIE-170); im[m]=pal[2]
        for j in range(8):
            g=j/8*TAU+.35; q=min(r,150); fx,fy=CX+q*cos(g),PIE+8+q*sin(g)*SQ
            if fy>by+4 or abs(fx-bx)>80: fuego(im,fx,fy,11,62*max(0,1-u*1.1),t,pal,1.2,20+j)
    for j in range(70):                                           # brasas
        f=(t*(.16+.1*(j%5)/5)+j*.377)%1; x=(CX+(j*67%W-W/2)*(1-.25*f)+9*sin(t*1.7+j)); y=H*.96-f*H*(.55+.4*(j%3)/2); z=1+(j%4==0)
        if on*1.05>j/70 and 0<=x<W-2 and 0<=y<H-2: im[int(y):int(y)+z,int(x):int(x)+z]=pal[3 if f<.35 else 2 if f<.7 else 1]
    for r,x,y in HER:
        col=32+int(t*4+x)%4; h=np.array(heroe(r,4,col)); atras=18*rampa(t,6.9,7.1)
        sombra(im,x,y+atras*.5,12,5,.5); l=np.ones((H,W,3),np.float32)*(.62+.28*on)+(pal[2]/255)*.22*on; pega(im,h,x-48,y-80+atras*.5,l)
    if rot>.0: im+=(pal[4]-im)*max(0,1-(t-DOS)/.35)*.95
    if golpe>.9: im+=(pal[3]-im)*(golpe-.9)*4
    im*=VI
    if 3.3<t<6.2:
        al=min(1,(t-3.3)*4,(6.2-t)*4); y=28; 
        sh=np.exp(-((yy-58)/30)**2)[...,None]*.8*al; im=im*(1-sh)+np.array((7,5,14))*sh
        texto(im,'EKKARION',FT,y+6,(242,223,184),al,2); texto(im,'El sol que no quiso ponerse',FB,y+42,(255,178,110),al*min(1,max(0,(t-3.8)*3)),2)
    if 9.9<t<12.9:
        al=min(1,(t-9.9)*4,(12.9-t)*4); sh=np.exp(-((yy-430)/18)**2)[...,None]*.85*al; im=im*(1-sh)+np.array((7,5,14))*sh; texto(im,'Segunda fase: el Eclipse',FB,418,(190,255,244),al,2)
    im=np.clip(im,0,255); q=4*golpe**2+5*rot**2
    if q>.4: im=np.roll(im,(int(q*sin(t*70)),int(q*cos(t*57))),(0,1))
    return (im*min(1,t*3+.05)*min(1,(DUR-t)*3)).astype(np.uint8)
M2=240; VI=(1-.5*np.clip(((xx/W-.5)**2+(yy/H-.5)**2)*2-.25,0,1))[...,None]
if __name__=='__main__':
    if sys.argv[1]=='v':
        k=int(sys.argv[2]); T=int(DUR*FPS); ff=subprocess.Popen(f'ffmpeg -v error -y -f rawvideo -pix_fmt rgb24 -s {W}x{H} -r {FPS} -i - -vf scale=iw*3:ih*3:flags=neighbor -c:v libx264 -preset fast -crf 17 -pix_fmt yuv420p -threads 1 p{k}.mp4'.split(),stdin=subprocess.PIPE)
        for n in range(T*k//4,T*(k+1)//4): ff.stdin.write(cuadro(n/FPS).tobytes())
        ff.stdin.close(); ff.wait()
    else:
        L=[float(x) for x in sys.argv[2:]]; o=Image.new('RGB',(W*min(4,len(L)),H*(-(-len(L)//4))))
        for i,t in enumerate(L): o.paste(Image.fromarray(cuadro(t)),(i%4*W,i//4*H))
        o.save(sys.argv[1])
