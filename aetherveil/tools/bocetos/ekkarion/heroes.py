import os
RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "../../..")) + "/"
import re
from PIL import Image
G=RAIZ; T=open(G+'entities/player/character_frames.gd').read()
A=open(G+'entities/player/head_anchors.gd').read()
def tabla(r): 
    m=re.search(r'&?"%s"\s*:\s*(?:PackedInt32Array\()?\[?\(?\[([^\]]*)\]'%r,T); return [int(v) for v in m.group(1).split(',') if v.strip()]
def heroe(r,row,col,hc=0,dy=0):
    t=tabla(r); i=(row*72+col)*6; x,y,w,h,ox,oy=t[i:i+6]
    o=Image.new('RGBA',(96,96)); b=Image.open(G+f'assets/characters/{r}.png').convert('RGBA').crop((x,y,x+w,y+h)); o.paste(b,(48+ox,80+oy),b)
    at=[int(v) for v in re.search(r'AT: PackedByteArray = PackedByteArray\(\[([^\]]*)',A).group(1).split(',')]; q=row*72+col; cx=at[q*2]-60; cy=at[q*2+1]-96-6
    h=Image.open(f'{RAIZ}../revisar/cabezas/{r}.png').convert('RGBA').crop((hc*48,row*48,hc*48+48,row*48+48)); o.paste(h,(48+cx-24,80+cy-24),h); return o
if __name__=='__main__':
    o=Image.new('RGBA',(96*8,96),(60,50,70,255))
    for k,r in enumerate(('cinderforged','galid','mycelid','noctalid')):
        h=heroe(r,4,32); o.paste(h,(k*96,0),h); c=Image.open(f'{RAIZ}../revisar/cabezas/{r}.png').convert('RGBA'); print(c.size); o.paste(c.resize((96,96*c.height//c.width)),(384+k*96,0))
    o.resize((768*2,192),0).save('h.png')
