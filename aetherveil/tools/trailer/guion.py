TD=19.6; B=.8; T2=42.8
DRK=(5,4,11); W_=(235,250,255)
SHOTS=[]; TEXT=[]; FLASH=[]; FX=[]; BOSSV=[]; NARR=[]; MUSIC=[]
def S(k,t,d,f,**o): SHOTS.append(dict(k=k,t=t,d=d,f=f,a=o.pop('a',-6),**o))
# --- Arranque: lo más fuerte primero
S('cinder',0,.8,1975,a=-4); S('quartz',.8,.8,2030,a=-4); S('cinder',1.6,.9,2292,a=-3)
MUSIC+= [(0,'boss_cinder',.302,2.5,-3,0,.1)]
FX+=[(0,'sfx/fx_slam',-3),(0,'sfx/vulcanor_roar',-4),(1.6,'sfx/fx_rupture',-2),(2.45,'sfx/thunder_2',-7,.7)]
# --- La historia
S('op',2.9,3.1,60,ca=(0,68),a=None,**{'in':.7,'out':.3},z=(1.0,1.12))
S('op',6.0,5.0,765,ca=(0,60),a=None,z=(1.0,1.18),**{'in':.25,'out':.2})
NARR+=[(3.1,0,2),(6.1,1,2.5),(8.7,2,2)]
TEXT+=[(3.1,2.7,'sub','Hubo un Velo que se llevaba a los muertos.'),(6.1,1.6,'sub','Alguien lo rasgó.'),(8.7,1.9,'sub','Y volvieron todos.')]
MUSIC+=[(2.9,'menu',3.0,16.6,-4,1.2,.15)]
FX+=[(2.9,'ambience/wind',-10),(7.05,'sfx/fx_rupture',-4,.6),(7.05,'sfx/thunder_1',-3,.8),(7.1,'sfx/rumble',-4,.6),(8.6,'sfx/echo',-5,.8)]
FLASH+=[(7.15,W_,.5,.9)]
# --- El mundo y su clima
S('grove',11.0,1.15,750,z=(1.0,1.06)); S('cinder',12.15,1.0,640,z=(1.0,1.06)); S('sunken',13.15,1.3,650,z=(1.0,1.06)); S('dunes',14.45,1.1,560,z=(1.0,1.06)); S('quartz',15.55,1.1,740,z=(1.0,1.06))
NARR+=[(11.1,3,3.5)]; TEXT+=[(11.1,3.4,'sub','Ni el bosque, ni el fuego, ni el mar descansan.')]
FX+=[(10.95,'ambience/rain',-12),(11.0,'sfx/thunderbolt',-6),(12.15,'sfx/fx_fire_1',-6),(13.15,'sfx/fx_splash_1',-6),(14.45,'sfx/fx_sand_burst',-5),(15.55,'sfx/fx_shard',-6)]
# --- Los cinco
S('i_cinder',16.65,2.75,316,z=(1.5,1.25),c=(0,-40),b=.8,**{'in':.4,'out':.08},a=-4)
NARR+=[(16.75,4,3)]; TEXT+=[(16.75,2.6,'sub','Cinco guardianes olvidaron quiénes eran.')]
FX+=[(16.7,'sfx/rumble',-3,.7),(18.2,'sfx/rumble',0,.5)]
J=[('grove','Coloso de Musgo','Guardián dormido del Santuario',(190,224,90),'moss_colossus',1365),('cinder','Vulcanor','Señor de la Fragua',(255,154,61),'vulcanor',1700),
   ('dunes','Shar-Khet','Devorador de Dunas',(255,217,138),'dune_devourer',1405),('sunken','Leviatán de Sal','La marea que recuerda',(143,245,228),'salt_leviathan',1500),('quartz','Oráculo de Cristal','El ojo que ya vio tu derrota',(201,160,255),'crystal_oracle',1500)]
for i,(z,n,e,c,s,f) in enumerate(J):
    t=TD+i*3*B; S('i_'+z,t,2*B,404,z=(1.12,1.3),c=(0,-36),a=-3); S(z,t+2*B,B,f,a=-4)
    TEXT.append((t+.04,2.28,'jefe',n,e,c)); FX+=[(t,'sfx/'+s+'_roar',-3),(t,'sfx/fx_slam',-6,.8)]; FLASH.append((t,W_,.22,.75))
MUSIC+=[(TD,'boss_cinder',.302,12.0,2.5,0,.06)]
TS=TD+12 # 31.6
# --- Solo no podrás
S('final',TS,1.5,1054,a=-3); S('final',TS+1.5,6.1,1144,v=.85,sat=(1,.12,1.2),a=-9,z=(1.0,1.45),c=(0,12),ca=(0,30),b=.92)
FX+=[(TS,'sfx/fx_zenith',-4),(TS+1.45,'sfx/downed',0),(TS+1.45,'sfx/fx_slam',-2,.6)]+[(TS+2.6+i*1.15,'sfx/rumble',-9,.45) for i in range(4)]
BOSSV+=[(TS+2.2,'boss_quartz_intro',-1,0,3.05)]; TEXT+=[(TS+2.2,2.9,'sub','«Te he visto morir aquí mil veces.»')]
NARR+=[(TS+5.7,5,1)]; TEXT+=[(TS+5.7,1.6,'sub','Solo no podrás.')]
MUSIC+=[(TS+1.6,'menu',40.0,9.5,-9,1.5,.3)]
S('final',39.2,T2-39.2,1488,v=1.1,sat=(.12,.6,3.6),a=-4,z=(1.3,1.0),c=(0,18),ca=(0,40))
NARR+=[(39.5,6,1)]; TEXT+=[(39.5,1.6,'sub','Trae a los tuyos.')]
FX+=[(T2-.1,'sfx/revive',0),(T2-1.1,'sfx/ult_ready',-3)]
# --- Juntos
M=[('final',1726),('grove',1335),('cinder',1290),('dunes',1985),('sunken',1700),('quartz',1290),('cinder',840),('sunken',830),('dunes',660),('grove',560),('quartz',1940),('cinder',2120)]
for i,(z,f) in enumerate(M): S(z,T2+i*B,B,f,a=-4)
FLASH+=[(T2,W_,.35,.9),(T2+4*B,W_,.15,.5),(T2+8*B,W_,.15,.5)]
TEXT+=[(T2+.05,3.0,'grande',['Hasta 4','jugadores','online'],['Hasta 4 jugadores online']),(T2+4*B,3.1,'grande',['5 mundos','clima vivo'],['5 mundos · Clima vivo']),(T2+8*B,3.1,'grande',['Jefes que','se defienden'],['Jefes que se defienden'])]
FX+=[(T2+i*4*B,'sfx/fx_slam',-3,.6) for i in range(3)]
MUSIC+=[(T2,'boss_cinder',.302+.8*76,12.9,2,0,.08)]
TE=T2+12*B # 52.4
S('final',TE,2.6,1852,a=-1)
BOSSV+=[(TE+.1,'ult_cinderforged',-2,0,1.8)]
FX+=[(TE,'sfx/ult_cast',-2),(TE,'sfx/fx_rupture',-3)]
S('final',TE+2.6,2.0,2008,a=-1,**{'out':.9})
FX+=[(TE+2.6,'sfx/crystal_oracle_death',0),(TE+2.6,'sfx/fx_slam',0,.6)]
TT=TE+4.7 # 57.1
S('op',TT,6.6,1075,v=.1,a=None,b=.5,tint=(.62,.55,1.0),z=(1.15,1.3),**{'in':.5,'out':.5})
NARR+=[(TT+.45,7,2)]
TEXT+=[(TT+.3,6.2,'titulo',[('Hasta 4 jugadores online',(190,255,244)),('Juega gratis en tu navegador',(242,223,184))])]
FX+=[(TT+.25,'sfx/fx_slam',-1,.55),(TT+.3,'sfx/logo',-2)]
MUSIC+=[(TT-.3,'victory',.38,7.0,-4,.3,1.2)]
BOSSV+=[(TT+4.0,'npc_training_2',0,0,2.15)]; TEXT+=[(TT+4.0,2.2,'sub','«¿Eso era un golpe o un saludo?»')]
TOTAL=TT+6.7

for s in SHOTS:
    if 'grove' in s['k']: s['b']=s.get('b',1)*1.4
