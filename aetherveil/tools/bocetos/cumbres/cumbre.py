"""Cumbres Escarchadas: escena de Morvath, criaturas y objetos.   cumbre.py hoja.png t… | cumbre.py v <0..3>"""
from morvath import *
import mapa as MP, subprocess, build_props as WP
from objetos import con_pie, bloque, tube, drive, spike, ring
S = WP.Scene; TAU = math.tau
W, H = 540, 675; CX, PIE = 270, 470; DUR = 17.; FPS = 30
hx, rampa, texto = MP.hx, MP.rampa, MP.texto; yy, xx = np.mgrid[0:H, 0:W].astype(np.float32); N1, N2 = MP.N1[:H], MP.N2[:H]; FB, FT = MP.FB, MP.FT
F.MAT.update({k: [F.hx(c) for c in v.split()] for k, v in dict(nieve='#6a7c98 #9cb0c8 #d2dfec #ffffff #42526e', tabla='#1e1a22 #352c34 #54434a #7c6664 #110e14', pino='#0e1a24 #182a36 #27424e #4a6c76 #080f16', lona='#3a3238 #5c5052 #86746c #b8a494 #221c22').items()}); F.NAMES[:] = list(F.MAT)
add = B.add


def soga(s, pts, part, n=26, cae=5, sobre=6):                                            # la cuerda roja, con jirones atados
    for (a, b) in zip(pts, pts[1:]):
        for i in range(n): u = i / (n - 1); s.ball(*[a[k] + (b[k] - a[k]) * u - (cae * sin(pi * u) if k == 1 else 0) for k in range(3)], 1.1, 'hilo', part, sobre)
def cabana(seed=1):
    s = S(230, foot=200, seed=seed); a = 50
    for i in range(7): bloque(s, -a, a, i * 8, i * 8 + 8, 3, 'tabla', 2 + i % 2, i + seed)
    for i in range(44):                                                         # tejado a dos aguas, hundido de nieve
        u = i / 43; w = (a + 12) * (1 - u); bloque(s, int(-w) - 2, int(w) + 2, 54 + i, 56 + i, 2, 'nieve' if i > 4 else 'tabla', 12 + (i > 4))
    bloque(s, -13, 13, 0, 36, 1, 'fauce', 20); 
    for x in (-9, -3, 3, 9): bloque(s, x - 2, x + 2, 0, 35, 1, 'tabla', 21 + (x > 0), 3)
    for y, d in ((10, 5), (22, -4)): soga(s, ((-18, y, 2), (18, y + d, 2)), 24, 24, 0, 200)       # atada por fuera
    for x in (-34, 34): bloque(s, x - 8, x + 8, 20, 34, 1, 'fauce', 26); bloque(s, x - 1, x + 1, 20, 34, 1, 'tabla', 27)
    for x in (-40, -22, 20, 31, 44): s.rod((x, 55, 2), (x, 46 - abs(x) % 7, 2), 1.9, .4, 'hielo', 28, 200, n=10)
    return s.image()
def poste(n=1):
    s = S(150); s.rod((0, 0, 0), (0, 62, 0), 3.4, 2.8, 'tabla', 1, n=40); s.ball(0, 63, 0, (4.6, 2.6, 4.4), 'nieve', 2, 2); soga(s, ((-56, 44, 3), (0, 52, 4), (56, 44, 3)), 3)
    for x, y in ((-34, 42), (-16, 45), (20, 45), (40, 42)): s.rod((x, y, 5), (x + 2, y - 11, 5), 2.4, .8, 'hilo', 4, 7, n=8)
    return s.image()
def pino(seed):
    s = S(200, foot=180, seed=seed); s.rod((0, 0, 0), (0, 130, 0), 5, 1.4, 'tabla', 1, n=90)
    for k in range(6):
        y = 22 + k * 19; w = 38 - k * 5.6
        for j in range(13): t = j / 13 * TAU + k; s.rod((0, y + 14, 0), (w * cos(t), y - 5, w * .8 * sin(t)), 6, 2, 'pino', 2 + k, n=12); s.rod((w * .35 * cos(t), y + 10, w * .3 * sin(t)), (w * .85 * cos(t), y - 1, w * .7 * sin(t)), 4, 1.4, 'nieve', 20 + k, 1.6, n=8) if j % 2 else None
    return s.image()
def jaula():
    s = S(130); s.rod((-26, 0, 0), (-22, 84, 0), 4, 3.4, 'tabla', 1, n=50); s.rod((-24, 82, 0), (14, 88, 0), 3.4, 3, 'tabla', 1, n=34); s.rod((12, 86, 2), (12, 64, 2), 1.3, 1.3, 'filo', 2, n=14)
    for i in range(7): x = -11 + i * 3.7; s.rod((12 + x, 24, 9 - abs(x) * .5), (12 + x * .72, 62, 8 - abs(x) * .5), 1.3, 1.1, 'hierro', 3, 6, n=26)
    s.ball(12, 23, 0, (14, 2.6, 11), 'hierro', 4, 3); s.ball(12, 62, 0, (11, 3, 9), 'hierro', 4, 7)
    s.ball(13, 42, 0, (5.6, 6.4, 5), 'piel', 5, 1); s.ball(12, 31, 0, (8, 7, 6), 'trapo' if 'trapo' in F.MAT else 'lona', 6, 1); s.rod((8, 33, 6), (4, 15, 11), 1.9, 1.6, 'piel', 7, 9, n=14)
    return s.image()
def gancho():
    s = S(130)
    for x in (-30, 30): s.rod((x, 0, 0), (x * .95, 74, 0), 3.6, 3, 'tabla', 1, n=44)
    s.rod((-34, 73, 0), (34, 73, 0), 3.2, 3.2, 'tabla', 2, 2, n=44); s.ball(0, 76, 0, (30, 2.4, 4), 'nieve', 3, 3)
    for x, L, m_ in ((-17, 34, 'lona'), (2, 42, 'carne'), (19, 32, 'lona')):
        s.rod((x, 72, 2), (x, 62, 2), 1., 1., 'filo', 4, 3, n=8); s.ball(x, 62 - L * .45, 2, (7.4, L * .5, 5), m_, 5 + int(x) % 3, 2); m_ == 'carne' and [s.rod((x - 5, 56 - q * 7, 7), (x + 5, 54 - q * 7, 7), 1.5, 1.3, 'hueso2', 9, 6, n=8) for q in range(4)]
    s.ball(3, .5, 6, (13, 1.4, 7), 'carne', 10, 1); return s.image()
def monton():
    s = S(110)                                                                  # una mano que salió de la nieve
    s.ball(0, 5, 0, (34, 9, 18), 'nieve', 1); s.ball(-14, 8, 4, (16, 8, 10), 'nieve', 1, 1)
    for x, h, g in ((8, 30, .2), (-20, 20, -.3)):
        s.rod((x, 4, 8), (x + g * 10, h, 10), 3.6, 2.8, 'piel', 2 + int(x > 0) * 2, 3, n=22)
        for f in range(4): s.rod((x + g * 10 + (f - 1.5) * 2, h, 11), (x + g * 10 + (f - 1.5) * 4, h + 8, 13), 1.3, .9, 'piel', 3 + int(x > 0) * 2, 4, n=8)
    return s.image()
def hoguera():
    s = S(90)
    for i in range(6): t = i / 6 * TAU; s.rod((cos(t) * 13, 1, sin(t) * 10), (0, 10, 0), 2.6, 2., 'tabla', 1 + i % 2, n=14)
    for x, h, w in ((0, 30, 7), (-7, 19, 5), (7, 21, 5)): s.rod((x, 6, 4), (x * .6, h, 4), w, .6, 'brasa2', 3, 2, n=22)
    s.rod((0, 6, 8), (0, 19, 8), 4, .6, 'sol', 4, 6, n=12); return s.image()
def puertacelda():
    s = S(150); bloque(s, -34, 34, 0, 92, 12, 'hierro2', 1, 4); bloque(s, -24, 24, 0, 80, 1, 'fauce', 2)
    for i in range(7): x = -21 + i * 7; s.rod((x, 1, 2), (x, 80, 2), 1.8, 1.8, 'filo', 3, 200, n=60)
    for y in (26, 54): s.rod((-24, y, 2), (24, y, 2), 2, 2, 'hierro', 4, 204, n=40)
    for x in (-7, 1, 9): s.rod((x, 42, 2), (x + 1, 30 - abs(x), 4), 1.6, 1.2, 'piel', 5, 210, n=12)          # dedos
    return s.image()
# --- criaturas
def atado(R, y, clip, u):
    """Los Atados: dos cuerpos cosidos espalda con espalda. Corren a cuatro brazos."""
    d = drive(clip, u); a = u * TAU; st, cr, hit, fall = d['step'], max(d['crouch'], d['roar']), d['hit'], d['fall']
    b = 22 + 1.6 * abs(sin(a)) * st + d['breath'] - 3 * cr - 12 * fall; z = 5 * hit - 4 * cr; c = (0, b + 4, z)
    for i, s in enumerate((1, -1)): ph = a + i * pi; f = (s * 9, 2.6 + 4 * max(0, sin(ph)) * st, -5 + 7 * cos(ph) * st); R.cap((s * 5, b - 4, -4), f, 4, 3, y, 7 + i, 'piel', .1)
    R.ell(c, (11, 10, 9), y, 3, 'piel', .1); R.ell(add(c, (0, 7, -5)), (10, 9, 8), y, 4, 'carne', 0)
    for q in range(4): R.cap(add(c, (-6 + q * 4, 9, 3)), add(c, (-4 + q * 4, 3, 7)), 1.1, 1.1, y, 30, 'hilo', 2.)
    for i in range(4):
        s = 1 if i % 2 else -1; al = i < 2; ph = a + i * 1.7; h_ = (s * (20 if al else 15), (b + 15 + 5 * sin(ph) + 9 * cr - 12 * hit) if al else 3 + 4 * max(0, sin(ph)) * st, (4 if al else 12) + z + (10 * hit if al else 6 * cos(ph) * st)); e, h_ = F.bend(add(c, (s * 9, 7 if al else 2, 2 if al else 4)), h_, 12, 12, (s, .6 if al else .2, -.4))
        R.cap(add(c, (s * 9, 7 if al else 2, 2)), e, 3.6, 2.8, y, 10 + i, 'piel', .4); R.cap(e, h_, 2.8, 2.4, y, 10 + i, 'piel', .5)
        for f in range(3): R.cap(h_, add(h_, ((f - 1) * 3, -4 if not al else 3, 5)), 1.5, .4, y, 20 + i, 'carne', .9)
    for s, r, dx in ((1, 7.6, 3), (-1, 7, -7)): hd = add(c, (dx, 15 if s > 0 else 17, 8 if s > 0 else 1)); cara(R, y, add(hd, (0, 0, 2)), r, 40 + s, 1.2 + .8 * max(cr, hit), a + s, 0)
def carcelero(R, y, clip, u):
    """Carcelero: una campana de hierro con patas. Dentro alguien golpea; cuando la levanta, atrapa."""
    d = drive(clip, u); a = u * TAU; st, cr, hit, fall = d['step'], max(d['crouch'], d['roar']), d['hit'], d['fall']; b = 12 + 1.4 * abs(sin(a)) * st + d['breath'] + 7 * cr - 5 * hit - 6 * fall
    for i, s in enumerate((1, -1)): ph = a + i * pi; f = (s * 9, 4 + 4 * max(0, sin(ph)) * st, 6 * cos(ph) * st); R.cap((s * 8, b + 8, 0), f, 5.4, 5, y, 7 + i, 'hierro2', .1); R.ell(add(f, (0, -.6, 3)), (6.4, 3.6, 7.6), y, 9 + i, 'hierro', .4)
    for j in range(24): v = j / 23; r = 20 - 11 * v ** 2.4 + 2.4 * max(0, .15 - v) * 8; R.ell((0, b + 4 + 40 * v, 2 * hit * v), (r, 2.4, r), y, 20, 'oxido' if .08 < v < .16 or .68 < v < .74 else 'hierro', .2)
    for i in range(5): x = (i - 2) * 4.4; R.cap((x, b + 15, 19 - abs(x) * .28), (x, b + 31, 16.6 - abs(x) * .24), 1.2, 1.2, y, 23, 'filo', 3.)
    R.ell((0, b + 23, 12), (10.4, 9.6, 6), y, 22, 'fauce', 1.4); R.ell((-3.4, b + 25, 18.4), (1.5, 1.5, 1), y, 24, 'brasa2', 3.4); R.ell((3.4, b + 25, 18.4), (1.5, 1.5, 1), y, 24, 'brasa2', 3.4)
    for s in (-1, 1): R.cap((s * 2.2, b + 18, 19), (s * 2.6, b + 9, 23), 1.5, 1.1, y, 25, 'piel', 4.)
    for i, s in enumerate((1, -1)):
        sh = (s * 17, b + 30, 0); h_ = (s * (27 - 8 * hit), b + 10 + 30 * cr * (s > 0), 9 + 14 * hit); e, h_ = F.bend(sh, h_, 12, 12, (s, .1, -.4)); R.ell(sh, (7.4, 7, 7.4), y, 30 + i, 'hierro2', .6); R.cap(sh, e, 4.4, 4.6, y, 32 + i, 'carne', .4); R.cap(e, h_, 5.6, 6.4, y, 34 + i, 'hierro', .6); R.ell(h_, (6, 5.6, 6), y, 36 + i, 'hierro2', .8)
        if s > 0: cadena(R, y, h_, (h_[0] + 7 + 4 * sin(a), max(4, h_[1] - 24 + 20 * hit), h_[2] + 6 + 20 * hit), 40, 9, 2, 1.7); R.ell((h_[0] + 7 + 4 * sin(a), max(6, h_[1] - 27 + 20 * hit), h_[2] + 8 + 22 * hit), (6, 6, 6), y, 44, 'filo', 1.)
    R.ell((0, b + 46, 2 * hit), (4, 3.4, 4), y, 26, 'filo', .6)
def costurera(R, y, clip, u):
    """Costurera: alta y delgada, con seis agujas por dedos. Cose a los que caen y los vuelve a levantar."""
    d = drive(clip, u); a = u * TAU; cr, hit, fall = max(d['crouch'], d['roar']), d['hit'], d['fall']; b = 38 + 1.4 * sin(a) + 3 * cr - 3 * hit - 26 * fall; ln = 4 + 7 * hit - 4 * cr
    for i in range(11): t = i / 11 * TAU; w = 1.6 * sin(a + i); R.cap((5 * cos(t), b, 5 * sin(t)), (13 * cos(t) + w, 2 + 3 * (i % 2), 11 * sin(t)), 4.6, 3, y, 10 + i % 3, 'lona' if i % 3 else 'carne', .1)
    R.cap((0, b - 2, 0), (0, b + 15, ln), 6, 7.4, y, 3, 'lona', .4)
    for q in range(5): R.cap((-3.4, b + q * 3.2, 7 + q * .4), (3.4, b + 1.6 + q * 3.2, 7 + q * .4), 1, 1, y, 14, 'hilo', 2.)
    hd = (0, b + 28 - 2 * hit, ln + 5); R.cap((0, b + 15, ln), hd, 3, 2.6, y, 15, 'piel', .3); cara(R, y, add(hd, (0, 0, 2)), 7.6, 16, 1. + .8 * cr + .5 * hit, a, 0)
    for j in range(7): x = (j - 3) * 2.4; w = 2 * sin(a + j); R.cap(add(hd, (x, 7 - abs(x) * .3, -1)), add(hd, (x * 2.1 + w, -20 - 3 * (j % 2), -3)), 2.6, .5, y, 18 + j % 2, 'piel_lobo', .2)
    for i, s in enumerate((1, -1)):
        h_ = (s * (19 + 4 * cr - 7 * hit), b + 6 + 20 * cr - 2 * hit, 13 + 13 * hit); e, h_ = F.bend((s * 7, b + 13, ln), h_, 15, 15, (s, .5, -.5)); R.cap((s * 7, b + 13, ln), e, 3.4, 2.4, y, 20 + i, 'lona', .5); R.cap(e, h_, 2.4, 1.9, y, 20 + i, 'piel', .6)
        for f in range(3): R.cap(h_, add(h_, ((f - 1) * 4.4 + s * 2, -13 + 9 * cr, 9 + 5 * hit)), 1.2, .35, y, 24 + i, 'filo', 1.2)
        R.cap(add(h_, (s * 2, -13 + 9 * cr, 9)), (s * 5 + 3 * sin(a), max(2, b - 26), 15), .8, .8, y, 27, 'hilo', .8)
def cebo(R, y, clip, u):
    """Cebo: un farol que se balancea en la ventisca y pide ayuda con voz de niño. Debajo de la nieve está la boca."""
    d = drive(clip, u); a = u * TAU; cr, hit, fall = max(d['crouch'], d['roar']), d['hit'], d['fall']; op = max(.12, cr, 1.1 * hit) * (1 - fall * .7); b = 6
    for i in range(15): t = i / 15 * TAU; k = 21; o = (k * cos(t), b - 2, k * .8 * sin(t)); R.ell(o, (7.4, 5.4, 6.4), y, 3 + i % 2, 'nieve', .1); spike(R, y, add(o, (0, 2, 0)), (k * (1 - .74 * (1 - op)) * cos(t), b + 5 + 20 * op, k * (1 - .74 * (1 - op)) * .8 * sin(t)), 3.6, 6 + i % 2, 'hueso2' if i % 2 else 'hielo', .8)
    R.ell((0, b - 2, 0), (18, 3, 14), y, 10, 'fauce', 1.4); R.ell((0, b - 1, 1), (9 + 4 * op, 3, 7), y, 11, 'carne', 2.)
    p = [(0, b, -8), (-2, b + 24, -11), (4 + 3 * sin(a), b + 42, -4), (10 + 5 * sin(a), b + 40, 7)]; tube(R, y, p, (4.4, 3.2, 2.4, 1.6), 20, 'carne', .6); f = add(p[-1], (0, -9, 1))
    R.ell(f, (4.6, 5.6, 4.4), y, 22, 'sol', 1.6); R.ell(add(f, (0, 6, 0)), (5.6, 1.8, 5.2), y, 23, 'hierro', 2.); R.ell(add(f, (0, -6, 0)), (5, 1.6, 4.6), y, 23, 'hierro', 2.)
FOES = dict(atado=(atado, 112, 88, 1.), carcelero=(carcelero, 136, 110, 1.), costurera=(costurera, 144, 120, 1.), cebo=(cebo, 120, 92, 1.))
def bicho(n, clip='idle', u=0., yaw=0.): f, cell, foot, k = FOES[n]; F.FOOT = float(foot); R = E.Raster(cell, k); f(R, math.radians(yaw), clip, u); return R.draw()[0], foot
O = {k: con_pie(f, *a) for k, f, a in (('cab1', cabana, (1,)), ('cab2', cabana, (4,)), ('poste', poste, ()), ('p1', pino, (1,)), ('p2', pino, (5,)), ('jaula', jaula, ()), ('gancho', gancho, ()), ('mano', monton, ()), ('fuego', hoguera, ()), ('celda', puertacelda, ()))}
PUESTO = [('cab1', 84, 262), ('cab2', 452, 258), ('celda', 270, 214), ('p1', 18, 330), ('p2', 530, 332), ('p2', 176, 212), ('p1', 368, 210), ('poste', 70, 352), ('poste', 470, 350), ('gancho', 58, 452), ('jaula', 484, 458), ('mano', 128, 540), ('mano', 430, 548), ('p1', 8, 560), ('p2', 536, 572), ('fuego', 98, 628), ('poste', 430, 650)]


def base():
    im = np.zeros((H, W, 3), np.float32); im[:] = hx('#8397b4'); g = N1 + .05 * np.sin(yy * .09 + N2 * 9); im[g < .44] = hx('#748aa8'); im[g > .56] = hx('#94a8c2'); im[g > .66] = hx('#aabdd2')
    im[((np.sin(yy * .24 + np.sin(xx * .021) * 2.4 + N2 * 7)) > .93) & (N1 > .4)] = hx('#b6c8da'); k = yy < 196; im[k] = hx('#26324a')
    for y0, c in ((150, '#1e283c'), (182, '#2e3c56')):                          # dientes de la sierra
        t = y0 - 70 * np.abs(((xx * .011 + y0) % 1) - .5) - 26 * np.abs(((xx * .031 + y0) % 1) - .5); im[(yy > t) & k] = hx(c)
    r = np.hypot((xx - CX) / 1.5, (yy - PIE) / .8) + (N2 - .5) * 60; im[r < 118] = im[r < 118] * .8 + hx('#3c2c44') * .2                     # ruedo pisado
    for j in range(22):                                                         # regueros helados
        g_ = j * 2.4; x, y = CX + (40 + j * 7) * cos(g_) * 1.3, PIE + 6 + (40 + j * 7) * sin(g_) * .55; m = (np.hypot((xx - x) / (7 + j % 5 * 4), (yy - y) / (3 + j % 3 * 2)) + (N1 - .5) * 1.6) < 1; im[m & (yy > 200)] = hx('#6a2436' if j % 3 else '#84283a')
    return im
BASE = base(); ROMPE = 9.4; GOL = 7.5
LINEA = [(0, DORMIDO), (2.7, DORMIDO), (4.0, EN_PIE), (6.3, EN_PIE), (6.95, TIRA), (7.35, TIRA), (7.5, GOLPE_), (8.1, GOLPE_), (8.7, ENCOGE), (9.3, ENCOGE), (10.3, ROTO), (12.9, ROTO), (13.5, CIERRA), (14.1, CIERRA), (14.7, ROTO), (20, ROTO)]
HER = (('galid', 196, 624), ('cinderforged', 246, 638), ('mycelid', 300, 636), ('noctalid', 350, 622)); _J = {}


def jef(tp):
    for (a, p), (b, q) in zip(LINEA, LINEA[1:]):
        if a <= tp < b: P = mix(p, q, rampa(tp, a, b)); break
    if ROMPE - .7 < tp < ROMPE + .9: P = {**P, 'tw': .05 * sin(tp * 60)}
    if tp not in _J: _J.clear(); _J[tp] = morvath(P, tp * TAU / 2.2, tp)
    return _J[tp]


def cuadro(t):
    tp = int(t * 15) / 15; on = rampa(t, 1.6, 4); gol = max(0, 1 - (t - GOL) / 1.) if t >= GOL else 0; rot = max(0, 1 - (t - ROMPE) / 1.2) if t >= ROMPE else 0; dos = rampa(t, ROMPE, ROMPE + 1); rojo = hx('#ff3a3c'); o, A = jef(tp); im = BASE.copy()
    d = np.hypot((xx - CX) / 1.5, (yy - PIE - 4) / .8); im *= (1 - .45 * np.clip(1 - d / 90, 0, 1) ** .6)[..., None]; osc = .80 - .22 * dos; im *= np.array((osc, osc, osc + .06))
    hl = np.floor(np.clip(1 - np.hypot(xx - CX, yy - PIE + 90) / 260, 0, 1) * 6) / 6; im += (hl ** 1.5 * (.10 * on + .34 * dos + .3 * rot))[..., None] * rojo
    if gol: u = t - GOL; r = u * 330; im[(np.abs(d - r) < 9 * gol) & (yy > 200)] = hx('#ffffff'); im[(np.abs(d - r + 16) < 4 * gol) & (yy > 200)] = hx('#d8404a')
    L = [(y, O[k], x, y, np.array((.86, .9, 1.)) * (1 - .14 * dos)) for k, x, y in PUESTO] + [(y, (MP.her(r, 4, 32 + int(t * 4 + x) % 4), 80), x, y + 10 * rampa(t, GOL + .1, GOL + .4), .96) for r, x, y in HER] + [(PIE, (o, PA), CX, PIE, .74 + .26 * on + .3 * rot)]
    for y, (s, p), x, y2, l in sorted(L, key=lambda q: q[0]):
        if y != PIE: m = ((xx - x) / (s.shape[1] * .2)) ** 2 + ((yy - y2) / 5) ** 2 < 1; im[m] *= .8
        MP.pega(im, s, x, y2, p, l)
    if t < 4:                                                                  # la nieve que lo tapaba
        k = 1 - rampa(t, 2.6, 3.9); e = np.sqrt(np.clip(1 - ((xx - CX) / 162) ** 2, 0, 1)); hh = PIE + 22 - 92 * k * e + (N1 - .5) * 18; pie_ = PIE + 22 + 26 * e * k ** .4 + (N2 - .5) * 9
        m = (yy > hh) & (yy < pie_) & (e > 0) & (k > .02); q = np.clip((yy - hh) / 70, 0, 1)[..., None]; im[m] = ((hx('#a9bcd4') * (1 - q) + hx('#6f84a4') * q) * .84)[m]; im[m & (yy < hh + 4)] = hx('#dce8f4') * .9; im[m & (N2 > .58)] *= .92
    if t >= ROMPE and t < ROMPE + 1.6:                                          # revienta: esquirlas de hierro y gotas
        u = t - ROMPE; px_, py_ = A['pecho']
        for j in range(90): g = j * 2.399; v = 90 + (j * 37 % 170); x = int(CX - NA / 2 + px_ + cos(g) * v * u); y = int(PIE - PA + py_ + sin(g) * v * u * .8 + 190 * u * u); z = 2 + j % 3; 3 < x < W - 5 and 3 < y < H - 5 and im.__setitem__((slice(y, y + z), slice(x, x + z)), hx('#7c1626' if j % 3 else '#b0b8c2'))
    for j in range(190):                                                       # ventisca en dos capas
        v = 150 + j % 7 * 46; x = int((j * 97 + t * v) % (W + 40) - 20); y = int((j * 53 + t * v * .42 + 8 * sin(t * 2 + j)) % H); z = 1 + (j % 5 == 0); 0 <= x < W - 6 and y < H - 3 and im.__setitem__((slice(y, y + z), slice(x, x + 2 + z * 2)), im[y:y + z, x:x + 2 + z * 2] * .3 + hx('#eef6ff') * .7)
    nb = np.floor(np.clip(np.sin(xx * .009 - t * 1.1 + np.sin(yy * .02) * 1.6) + np.sin(xx * .017 - t * 1.9 + yy * .013) - .5, 0, 1.2) * 3) / 3; im = im * (1 - .16 * nb[..., None]) + hx('#dce8f4') * .16 * nb[..., None]
    im += (hx('#ffe4e0') - im) * max(0, 1 - (t - ROMPE) / .3) * .9 * (t >= ROMPE); im *= (1 - .6 * np.clip(((xx / W - .5) ** 2 + (yy / H - .5) ** 2) * 2 - .2, 0, 1))[..., None]
    def faja(y, h, al): sh = np.exp(-((yy - y) / h) ** 2)[..., None] * .8 * al; return im * (1 - sh) + np.array((8, 7, 12)) * sh
    if 4.1 < t < 6.5: al = min(1, (t - 4.1) * 4, (6.5 - t) * 4); im = faja(74, 44, al); texto(im, 'MORVATH', FT, 30, (232, 230, 226), al, 3); texto(im, 'Nadie muere solo', FB, 84, (255, 120, 112), al * min(1, max(0, (t - 4.5) * 3)), 2)
    if 10.6 < t < 13.4: al = min(1, (t - 10.6) * 4, (13.4 - t) * 4); im = faja(654, 18, al); texto(im, 'Segunda fase: siguen despiertos', FB, 642, (255, 190, 184), al, 2)
    im = np.clip(im, 0, 255); q = 4 * gol ** 2 + 5 * rot ** 2 + 1.4 * (ROMPE - .8 < t < ROMPE)
    if q > .4: im = np.roll(im, (int(q * sin(t * 70)), int(q * cos(t * 57))), (0, 1))
    return (im * min(1, t * 2 + .05) * min(1, (DUR - t) * 3)).astype(np.uint8)


if __name__ == '__main__':
    if sys.argv[1] == 'v':
        k = int(sys.argv[2]); T = int(DUR * FPS); ff = subprocess.Popen(f'ffmpeg -v error -y -f rawvideo -pix_fmt rgb24 -s {W}x{H} -r {FPS} -i - -vf scale=iw*2:ih*2:flags=neighbor -c:v libx264 -preset fast -crf 17 -pix_fmt yuv420p -threads 1 c{k}.mp4', shell=True, stdin=subprocess.PIPE)
        for n in range(T * k // 4, T * (k + 1) // 4): ff.stdin.write(cuadro(n / FPS).tobytes())
        ff.stdin.close(); ff.wait()
    elif sys.argv[1] == 'lamina':
        W_, H_ = 540, 790; im = np.zeros((H_, W_, 3), np.float32); im[:] = hx('#161a28'); im[48:272] = hx('#8397b4'); im[272:566] = hx('#6f84a2')
        for y in (48, 272, 566): im[y - 1:y + 1] = hx('#a41e30')
        def pon(o, x, y, p): m = ((MP.np.mgrid[0:H_, 0:W_][1] - x) / (p * .3)) ** 2 + ((np.mgrid[0:H_, 0:W_][0] - y) / 4) ** 2 < 1; im[m] *= .76; MP.pega(im, o, x, y, p)
        rot = lambda t, y, x, c='#ffffff': texto(im, t, FB, y, hx(c), 1, 1, x - FB.getbbox(t)[2] / 2); MP.W = W_
        texto(im, 'CUMBRES ESCARCHADAS', FT, 6, hx('#e8ecf4'), 1, 2); pon(np.array(MP.heroes.heroe('galid', 0, 32)), 44, 182, 80); rot('Jugador', 196, 44, '#d8e4f4')
        for (n, c, u, yw), x, a, b in zip((('atado', 'windup', .8, 20), ('carcelero', 'windup', .8, 20), ('costurera', 'windup', .6, 0), ('cebo', 'windup', .7, 0)), (144, 246, 358, 470), ('Atados', 'Carcelero', 'Costurera', 'Cebo'), (('Dos en un cuerpo:', 'se parten al morir'), ('Lleva a alguien', 'vivo dentro'), ('Cose a los caídos', 'y los levanta'), ('Pide ayuda con', 'voz de niño'))):
            o, p = bicho(n, c, u, yw); pon(o, x, 182, p); rot(a, 196, x, '#ffe2dc'); rot(b[0], 214, x, '#f0f4ff'); rot(b[1], 228, x, '#f0f4ff')
        for k, x, y in (('cab1', 78, 410), ('p1', 186, 410), ('celda', 262, 410), ('p2', 344, 410), ('gancho', 424, 410), ('jaula', 498, 410), ('poste', 74, 530), ('mano', 190, 530), ('fuego', 272, 530), ('poste', 386, 530), ('mano', 492, 530)): pon(O[k][0], x, y, O[k][1])
        rot('Objetos del escenario', 545, 270, '#f0f4ff'); cell = lambda f: (setattr(F, 'FOOT', 34.), R_ := E.Raster(44, 1.), f(R_), R_.draw()[0])[-1]; C = lambda R, *a, **k: R.cap(*a, **k)
        def i1(R):
            for s in (-1, 1):
                R.cap((s * 5, 10, s), (s * -8, 34, s), 2.6, .4, 0, 2 + (s > 0), 'filo', .5); R.cap((s * 2, 13, s + 2), (s * -6, 29, s + 2), 1.2, .5, 0, 2 + (s > 0), 'hierro2' if s > 0 else 'filo', .5)
                for g in range(16): R.ell((s * 8 + 4.6 * cos(g * .4), 4 + 4.6 * sin(g * .4), 0), (1.5, 1.5, 1.5), 0, 4 + (s > 0), 'hilo', 1)
            R.ell((0, 19, 4), (1.8, 1.8, 1.5), 0, 6, 'oxido', 3)
        def i2(R): R.cap((-9, 0, 0), (5, 20, 0), 2, 2, 0, 1, 'tabla'); R.cap((-3, 26, 0), (13, 17, 0), 7, 7, 0, 2, 'hierro', .5); [R.cap((-1 + i * 4, 27 - i * 2.4, 6), (1 + i * 4, 18 - i * 2.4, 7), .8, .8, 0, 3, 'filo', 3) for i in range(4)]; R.ell((5, 22, 6), (3, 3, 2), 0, 4, 'brasa2', 2)
        def i3(R): [R.cap((s * 9, 2, 0), (s * 9, 11, 0), 5.4, 6, 0, 1 + (s > 0), 'carne') or [R.cap((s * 9 + (f - 1.5) * 3.2, 12, 1), (s * 9 + (f - 1.5) * 4, 24 - abs(f - 1.5) * 2, 2), 1.7, .6, 0, 3 + (s > 0), 'filo', 1) for f in range(4)] or R.cap((s * 9 - 4, 6, 6), (s * 9 + 4, 9, 6), 1, 1, 0, 7, 'hilo', 3) for s in (-1, 1)]
        def i4(R): [R.ell((s * 4, 15, 0), (9.5, 13, 8), 0, 2 + (s > 0), 'hierro', .2, keep=(lambda s: lambda p, q, r: p * s > -.45)(s)) or R.cap((s * 2, 17, 8), (s * 8, 19, 6), 1.7, 1.2, 0, 5, 'brasa2', 3) or R.cap((s * 9, 24, 0), (s * 14, 33, 0), 3, .4, 0, 6, 'hueso2', .5) for s in (-1, 1)]; R.cap((0, 27, 6), (0, 4, 7), 1, 1, 0, 7, 'filo', 3)
        def i5(R): [R.ell((11 * cos(i * .33) * (1 - .1 * (i // 19)), 13 + 7.4 * sin(i * .33) + i * .08, 0), (2, 1.9, 1.6), 0, 1 + i // 19, 'hilo', i * .05) for i in range(57)]
        def i6(R): R.ell((0, 13, 0), (11, 11, 8), 0, 1, 'carne'); [R.cap((a_, b_, 6), (c_, d_, 7), 1.2, .6, 0, 2, 'brasa2', 2) for a_, b_, c_, d_ in ((-7, 18, 1, 13), (1, 13, 7, 17), (1, 13, -2, 4))]; R.cap((3, 22, 0), (6, 31, 0), 3.4, 2.4, 0, 3, 'carne', 1); R.cap((-4, 22, 0), (-8, 29, 0), 2.8, 2, 0, 3, 'carne', 1)
        def i7(R): [R.ell((0, 6 + j * 1.05, 0), (12 - 8 * (j / 17) ** 2, 1.5, 9), 0, 1, 'oxido' if j in (2, 3) else 'filo') for j in range(18)]; R.ell((0, 27, 0), (3, 3, 2), 0, 2, 'hierro', 1); R.ell((0, 3, 3), (3, 3, 3), 0, 3, 'hierro2', 1)
        def i8(R): R.ell((0, 8, 0), (14, 8, 9), 0, 1, 'hierro'); R.ell((0, 14, 1), (12.6, 2.4, 8), 0, 2, 'carne', 2); [R.ell((x, 15, 5), (2.4, 1.6, 1.6), 0, 3, 'hueso2', 3) for x in (-6, 1, 7)]
        for i, (n, tt, f) in enumerate((('Tijeras de Partir', 'Colmillos', i1), ('Brasero de Celda', 'Maza', i2), ('Manos Prestadas', 'Guantes', i3), ('Yelmo del Carcelero', 'Casco', i4), ('Cuerda Roja', 'Material', i5), ('Corazón que no Para', 'Material raro', i6), ('Campana del Recuento', 'Reliquia', i7), ('Caldo sin Nombre', 'Comida', i8))):
            x = 68 + (i % 4) * 135; y = 580 + (i // 4) * 104; im[y:y + 52, x - 26:x + 26] = hx('#a41e30'); im[y + 1:y + 51, x - 25:x + 25] = hx('#343c52'); a = cell(f); m = a[..., 3] > 0; im[y + 4:y + 48, x - 22:x + 22][m] = a[m][:, :3]; rot(n, y + 56, x, '#e8ecf4'); rot(tt, y + 70, x, '#d8a0a0')
        Image.fromarray(np.clip(im, 0, 255).astype(np.uint8)).resize((1620, 2370), 0).save(sys.argv[2])
    elif sys.argv[1] == 'bichos':
        o = Image.new('RGB', (900, 760), (120, 138, 164))
        for r, n in enumerate(FOES):
            for c, (cl, u, yw) in enumerate((('idle', 0, 0), ('walk', .3, 45), ('windup', .8, 30), ('strike', .3, 30), ('idle', 0, 180))): a, p = bicho(n, cl, u, yw); i = Image.fromarray(a); o.paste(i, (90 + c * 150 - i.width // 2, 160 + r * 180 - p), i)
        o.save(sys.argv[2])
    else: L = [float(x) for x in sys.argv[2:]]; o = Image.new('RGB', (W * len(L), H)); [o.paste(Image.fromarray(cuadro(t)), (i * W, 0)) for i, t in enumerate(L)]; o.save(sys.argv[1])
