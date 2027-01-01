"""Ejercicio fuera del juego: remate de la maza con pelo y tela que siguen al cuerpo y estela que se afina.

  python3 .claude/skills/pixel-art/ejercicio_golpe.py CARPETA     hoja.png y practica.mp4 (requiere pillow, numpy y ffmpeg)
"""
import math, os, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../aetherveil/tools/characters'))
import numpy as np
from PIL import Image, ImageDraw
import build_characters as B
F = B.F
OUT = sys.argv[1]
W, H, OX, OY = 150, 112, 24, 26
YAW = 90
FIRE = [(255,250,214),(255,214,92),(247,132,42),(196,52,38),(104,24,48)]
CLOTH = [(74,26,48),(122,40,58),(171,62,62)]
F.MAT['skin'] = [F.hx(c) for c in B.RACES['cinderforged'][1].split()]; F.MAT['teal'] = F.MAT[B.RACES['cinderforged'][2]]
cols = list(B.columns(YAW))
RUN, IDLE, ATK, REC = 0, [8,9], 25, 29

def sprite(J):
    R = B.Raster(); F.body(R, J, YAW); B.cinderforged(R, J, math.radians(YAW))
    a = R.draw()[0]
    R = B.Raster(); B.forge_maul(R, J, math.radians(YAW))
    return Image.fromarray(a), Image.fromarray(R.draw()[0])

def point(J, p):
    """articulación -> píxel del lienzo"""
    y = math.radians(YAW); q, w = math.sin(y), math.cos(y); x, yy, z = [v*B.SCALE for v in p]
    wx, wz = z*q + x*w, z*w - x*q
    return np.array([40 + wx + OX, F.FOOT - yy*F.COS + wz*F.SIN + OY])

class Chain:
    """Cadena con inercia: cada nudo persigue al anterior con retraso; nunca se estira."""
    def __init__(s, root, n, seg, rest, drag, lift):
        s.seg, s.rest, s.drag, s.lift = seg, np.array(rest, float), drag, lift
        s.p = [root + s.rest*seg*i for i in range(n)]; s.q = [v.copy() for v in s.p]
    def step(s, root, t, wind):
        s.p[0] = root
        for i in range(1, len(s.p)):
            v = (s.p[i]-s.q[i])*s.drag; s.q[i] = s.p[i].copy()
            s.p[i] = s.p[i] + v + np.array([wind + .10*math.sin(t*.22 - i*.9), s.lift])
        for _ in range(3):
            for i in range(1, len(s.p)):
                d = s.p[i]-s.p[i-1]; s.p[i] = s.p[i-1] + d/(np.linalg.norm(d)+1e-6)*s.seg
                s.p[i] += s.rest*.10
        s.p[0] = root

def blob(a, c, r, col):
    y, x = np.ogrid[:H, :W]; m = (x+.5-c[0])**2 + (y+.5-c[1])**2 <= r*r; a[m] = (*col, 255)

def along(ch, u):
    k = u*(len(ch.p)-1.01); i = int(k); return ch.p[i]*(1-k+i) + ch.p[i+1]*(k-i)

def mane(locks, t):
    """varios mechones en punta: primero todos los bordes, luego los cuerpos y al final los corazones"""
    a = np.zeros((H, W, 4), np.uint8)
    for extra, shift in ((1.15, 9), (0, 1), (-1.3, 0)):
        for j, ch in enumerate(locks):
            for u in np.linspace(1, 0, 16):
                r = (3.9 - .5*(j % 2))*(1-u)**.75 + .35 + .5*math.sin(u*9 - t*.3 + j*2)*(u > .25)*(u < .8) + extra
                if r > .45: blob(a, along(ch, u), r, FIRE[4] if shift == 9 else FIRE[min(3, int(u*3.2) + shift)])
    return Image.fromarray(a)

def cloth(l, q):
    """paño plano entre dos cadenas: fondo oscuro, luz en el pliegue y ribete abajo"""
    im = Image.new('RGBA', (W, H)); d = ImageDraw.Draw(im); us = np.linspace(0, 1, 7)
    L, Q = [along(l, u) for u in us], [along(q, u) for u in us]
    poly = [tuple(p) for p in L + Q[::-1]]
    d.polygon(poly, fill=CLOTH[1]); M = [tuple((x*.35+y*.65)) for x, y in zip(L, Q)]
    d.line(M, fill=CLOTH[2], width=2); d.line([tuple(L[-2]), tuple(Q[-2])], fill=(239, 197, 90), width=1)
    d.line(poly + poly[:1], fill=(46, 20, 34), width=1)
    return im

def crescent(img, c, r, a0, a1, thick, colors):
    """media luna: gruesa en el centro y en punta; el corazón blanco se come por dentro"""
    y, x = np.mgrid[:H, :W]; dx, dy = x+.5-c[0], (y+.5-c[1]); d = np.hypot(dx, dy); an = np.arctan2(dy, dx)
    u = (an-a0)/(a1-a0); px = np.array(img); inside = (u > 0) & (u < 1)
    prof = np.where(inside, np.clip(u, 0, 1)**1.5*(1-np.clip(u, 0, 1))**.35*2.1, 0)
    for k, col in enumerate(colors):
        t = thick*prof*(1-.36*k) ; m = inside & (d < r - .25*k*thick*prof*.4) & (d > r - .25*k*thick*prof*.4 - np.maximum(t, 1.0*(k == 0)))
        px[m] = (*col, 255)
    return Image.fromarray(px)

def needles(d, c, age, col):
    for ang, ln in ((-168,26),(-150,17),(-128,23),(-52,24),(-31,16),(-12,28)):
        a = math.radians(ang); s = 5 + age*6; e = s + ln*(1, .62, .3)[age]; w = (3, 1, 1)[age]
        p, q = [np.array(c)+np.array([math.cos(a), math.sin(a)*.8])*v for v in (s, e)]
        n = np.array([-math.sin(a), math.cos(a)])*w/2
        d.polygon([tuple(p-n), tuple(p+n), tuple(q)], fill=col) if w > 1 else d.line([tuple(p), tuple(q)], fill=col)

def face(im, h):
    d = ImageDraw.Draw(im); x, y = int(h[0]), int(h[1])
    d.rectangle((x+3, y, x+4, y+1), fill=FIRE[1]); d.point((x+4, y), fill=FIRE[0]); d.line((x+2, y-2, x+5, y-1), fill=(46, 20, 34))

# (columna, cuadros a 60 por segundo, efecto)
SEQ = [(8,26,''),(9,26,''),(25,7,''),(26,16,'carga'),(27,2,'barrido'),(28,4,'golpe0'),(28,4,'golpe1'),(28,4,'golpe2'),(28,20,''),(29,8,''),(8,6,'rebote'),(8,34,'')]
cache = {c: sprite(cols[c]) for c in {s[0] for s in SEQ}}
J0 = cols[8]
root = lambda J: point(J, J['head']) + (-4, -5)
hipr = lambda J: point(J, J['hip']) + (-4, 0)
LOCKS = ((2, -3, 5, 2.9, -.45, -.9), (-1, -2, 6, 3.3, -.8, -.6), (-3, 1, 7, 3.4, -.95, -.2), (-3, 4, 5, 3.1, -.95, .25))     # raíz, nudos, largo, dirección
hair = [Chain(root(J0)+(x, y), n, g, (rx, ry), .87 - .02*i, -.05) for i, (x, y, n, g, rx, ry) in enumerate(LOCKS)]
tail = [Chain(hipr(J0)+(x, 0), 6, g, (rx, .95), .84, .16) for x, g, rx in ((-3, 2.9, -.42), (4, 2.7, -.1))]
frames, keys, t, parts = [], [], 0, []
rng = np.random.default_rng(3)
for loop in range(2):
    for idx, (c, n, fx) in enumerate(SEQ):
        J = cols[c]
        for k in range(n):
            t += 1; [h.step(root(J)+(l[0], l[1]), t, -.05) for h, l in zip(hair, LOCKS)]; [q.step(hipr(J)+(x, 0), t, -.03) for q, x in zip(tail, (-3, 4))]
            im = Image.new('RGBA', (W, H), (70, 62, 78, 255)); d = ImageDraw.Draw(im)
            d.rectangle((0, 94, W, H), fill=(58, 50, 66, 255))
            d.ellipse((OX+26, 89, OX+58, 96), fill=(44, 37, 52, 255))
            shake = (1 if k % 2 else -1) if fx == 'golpe0' else 0
            dx = -1 if fx == 'rebote' else 0
            body, wpn = cache[c]
            im.alpha_composite(cloth(*tail)); im.alpha_composite(mane(hair, t))
            im.alpha_composite(body, (OX+dx, OY)); face(im, point(J, J['head']) + (dx, 0)); im.alpha_composite(wpn, (OX+dx, OY))
            d = ImageDraw.Draw(im); hit = (OX+66, 91)
            C = (OX+38, 62)
            if fx == 'carga' and k < 6:
                p = point(J, J['weapon'][0]) + (-9, -16); L = (9, 9, 6, 6, 3, 3)[k]
                for a in (0, 90, 180, 270): d.line([tuple(p), (p[0]+L*math.cos(math.radians(a)), p[1]+L*math.sin(math.radians(a)))], fill=FIRE[0 if k < 4 else 1])
            if fx == 'barrido': im = crescent(im, C, 41, -2.5, .2, 15, (FIRE[2], FIRE[1], FIRE[0]))
            if fx.startswith('golpe'):
                g = int(fx[-1]); im = crescent(im, C, 42+g, -2.3+.25*g, .75, (15, 5, 1)[g], ((FIRE[2], FIRE[1], FIRE[0]), (FIRE[2], FIRE[1]), (FIRE[3],))[g])
                d = ImageDraw.Draw(im); needles(d, hit, g, FIRE[(0, 1, 2)[g]])
                w = 9 + g*8
                for s in (-1, 1):
                    for j in range(3): d.line([(hit[0]+s*(w-j*5), 94+j%2), (hit[0]+s*(w-j*5-(4, 3, 1)[g]), 94+j%2)], fill=FIRE[(1, 2, 3)[g]])
                if g == 0 and k == 0:
                    parts += [[*hit, rng.uniform(-1.6, 1.6), rng.uniform(-2.6, -.9), rng.integers(16, 32)] for _ in range(12)]
            if t % 9 == 0: parts.append([*hair[2].p[-1], -.15, -.35, 20])
            for p in parts:
                p[0] += p[2]; p[1] += p[3]; p[3] += .09 if abs(p[2]) > .2 else 0; p[4] -= 1
                if p[1] > 95: p[1], p[3], p[2] = 95, -p[3]*.4, p[2]*.6
                d.point((int(p[0]), int(p[1])), fill=FIRE[1 if p[4] > 18 else 2 if p[4] > 8 else 3])
            parts = [p for p in parts if p[4] > 0]
            if shake: im = Image.fromarray(np.roll(np.array(im), shake, 0))
            if loop:
                frames.append(im.convert('RGB'))
                if k == n//2 or fx == 'barrido' and k == 0: keys.append((im.convert('RGB'), f'{fx or c} {round(n*16.7)} ms'))
big = [f.resize((W*4, H*4), Image.NEAREST) for f in frames]
o = Image.new('RGB', (4*W*3, 3*(H*3+14))); d = ImageDraw.Draw(o)
for i, (f, s) in enumerate(keys[:12]):
    o.paste(f.resize((W*3, H*3), Image.NEAREST), (i%4*W*3, i//4*(H*3+14)+14)); d.text((i%4*W*3+4, i//4*(H*3+14)+1), s, fill=(255,255,255))
o.save(OUT+'/hoja.png')
import subprocess
p = subprocess.Popen(['ffmpeg','-v','quiet','-y','-f','rawvideo','-pix_fmt','rgb24','-s',f'{W*4}x{H*4}','-r','60','-i','-','-vf','loop=3:%d:0'%len(big),'-pix_fmt','yuv420p','-crf','16',OUT+'/practica.mp4'], stdin=subprocess.PIPE)
for f in big: p.stdin.write(f.tobytes())
p.stdin.close(); p.wait(); print(len(frames), 'cuadros')
