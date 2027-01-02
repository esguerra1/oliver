"""La Última Celda: el ruedo de Morvath.   celda.py hoja.png t… | celda.py v <0..3> | celda.py mundo.png
Orden de valores: alrededor casi negro, el hielo claro, el jefe negro encima y un solo color caliente. Nada compite con él."""
import os, sys, math, subprocess
from morvath import *
import mapa as MP
from PIL import Image, ImageDraw
hx, rampa, texto, FB, FT = MP.hx, MP.rampa, MP.texto, MP.FB, MP.FT
W, H, ALTO = 540, 675, 1230; CX, CY, PIE = 270, 500, 505; DUR, FPS = 18.4, 30
yy, xx = np.mgrid[0:ALTO, 0:W].astype(np.float32); rng = np.random.default_rng(9)


def ruido(paso, seed):
    r = np.random.default_rng(seed).random((ALTO // paso + 3, W // paso + 3)).astype(np.float32)
    return np.asarray(Image.fromarray(r).resize((W + paso * 2, ALTO + paso * 2), Image.BICUBIC))[:ALTO, :W]


N4, N10, N30, N90 = (ruido(p, 20 + p) for p in (4, 10, 30, 90)); NN = (N30 * .55 + N10 * .3 + N4 * .15)
P_ = lambda s: np.array([hx(c) for c in s.split()], np.float32)
ROCA, HIELO, LOSA, VACIO, NIEVE = P_('#04050b #080b15 #0e1424 #182138 #26334f #3c4f70 #6784a4'), P_('#0e2034 #173450 #224c6c #33698a #4c8aa8 #7ab2c8 #b8dfea'), P_('#0a0e1a #131a2c #1e2940 #2e3d59 #465a7a #6a84a4'), P_('#03040a #060913 #0a0f1e #10182c #18233d'), P_('#4a6488 #6f8fb0 #9fbfd6 #d2e6f0 #ffffff')
tono = lambda v, pal: pal[np.clip((v * len(pal)).astype(int), 0, len(pal) - 1)]
EL = lambda rx, ry, cy=CY: np.hypot((xx - CX) / rx, (yy - cy) / ry)
Z_PLATO, Z_HIELO = EL(238, 168) + .012 * np.sin(np.arctan2(yy - CY, xx - CX) * 24), EL(186, 128)
ANG = np.arctan2((yy - CY) / .7, xx - CX)
OJOS = []                                                                       # los de los congelados: se abren en la segunda fase


def sillares(alto, ancho, seed):
    """Muro: tono de cada piedra y cuánto le falta al borde."""
    f = (yy // alto).astype(int); r = np.random.default_rng(seed).random((ALTO // alto + 2, W // ancho + 4)); x = xx + (f % 2) * ancho / 2; c = (x // ancho).astype(int)
    return r[f, c], np.minimum(yy % alto, x % ancho), (yy % alto) >= alto - 1


def mundo():
    im = tono(np.clip(.15 + .55 * NN * (1 - np.abs(yy - 760) / 900), 0, .99), VACIO)
    def pinta(m, v, pal): im[m] = tono(v, pal)[m]
    # --- cielo y luna detrás de la torre
    d = np.hypot(xx - CX, yy - 96); k = yy < 300; pinta(k, np.clip(.98 - d / 330 + .22 * (N90 - .5), 0, .99), P_('#05070f #0a0f1e #101a30 #1a2946 #263a5e #3a557c'))
    m = d < 124; im[m] = hx('#c4dbe6'); im[m & (d > 119)] = hx('#86a8c0'); im[m & (N30 + .5 * N10 > .95)] = hx('#a4c2d2')
    sierra = lambda s, a, b: a - b * np.abs(((xx * .006 + s) % 1) - .5) * 2 - b * .4 * np.abs(((xx * .021 + s) % 1) - .5) * 2
    for s, a, b, c in ((.1, 190, 90, '#16223c'), (.62, 232, 110, '#0e1629')): im[k & (yy > sierra(s, a, b))] = hx(c)
    # --- la prisión: una montaña con rejas
    u = np.abs(xx - CX); cima = np.select([u < 62, u < 78, u < 128, u < 150, u < 212, u < 236], [64 + 0 * u, 52, 142, 124, 196, 176], 226) + (((xx // 9) % 2) * 7)
    B_, borde, abajo = sillares(11, 24, 4); luz = .44 + .24 * B_ - .0012 * u + .25 * (N10 - .5) - .0007 * (yy - 60) + .22 * np.clip((yy - 250) / 90, 0, 1); muro = (yy > cima) & (yy < 352)
    luz = np.where(borde < 1, luz - .2, luz); pinta(muro, np.clip(luz, .02, .62), ROCA)
    for x0, an in ((70, 16), (139, 22), (224, 24)):                            # contrafuertes
        for s in (-1, 1):
            e = (xx - CX - s * x0); m = muro & (np.abs(e) < an / 2); pinta(m, np.clip(luz + .17 - .03 * np.abs(e + an * .2), .02, .8), ROCA); im[muro & (np.abs(e - an / 2 - 2) < 2.5)] = hx('#04050b')
    for y0 in (150, 206, 258):                                                 # cornisas con nieve y carámbanos
        m = muro & (yy > y0) & (yy < y0 + 5) & (yy > cima + 6); im[m] = hx('#3c4f70'); im[m & (yy < y0 + 3)] = hx('#b8dfea'); im[muro & (yy >= y0 + 5) & (yy < y0 + 8) & (yy > cima + 6)] = hx('#04050b')
        largo = 5 + 15 * np.clip(N4[y0][None] * 2 - .9, 0, 1) * (((xx // 1) % 5) < 3); m = muro & (yy >= y0 + 5) & (yy < y0 + 5 + largo * (1.2 - np.abs(xx % 5 - 1))) & (yy > cima + 8); im[m] = hx('#7ab2c8')
    im[(yy >= cima - 1) & (yy < cima + 2) & (yy < 300)] = hx('#d2e6f0')
    for f, y0 in enumerate((164, 219, 272)):                                    # celdas: cientos de ventanas iguales. En algunas hay luz; en otras, alguien
        for j in range(-9, 10):
            x0 = CX + j * 27 + (13 if f % 2 else 0); z = abs(x0 - CX)
            if z < (62 if f else 44) or any(abs(z - q) < 21 for q in (70, 139, 224)) or y0 < cima[0, int(np.clip(x0, 0, W - 1))] + 12: continue
            m = (np.abs(xx - x0) < 6) & (yy > y0) & (yy < y0 + 23) & (np.hypot(xx - x0, (yy - y0 - 6)) < 18); m &= ~((yy < y0 + 4) & (np.abs(xx - x0) > 3)); vivo = (j * 7 + f * 5) % 6 == 0; im[m] = hx('#5c0c12') if vivo else hx('#020308')
            if vivo: im[m & (yy > y0 + 12)] = hx('#b8201c')
            im[m & (((xx - x0) % 4) < 1)] = hx('#26334f'); im[(np.abs(xx - x0) < 8) & (yy >= y0 + 23) & (yy < y0 + 25)] = hx('#9fbfd6')
            if (j * 5 + f) % 7 == 2: im[y0 + 11:y0 + 13, x0 - 3:x0 - 1] = im[y0 + 11:y0 + 13, x0 + 2:x0 + 4] = hx('#ff4a2c')
    # rosetón: el aro roto
    d = np.hypot(xx - CX, yy - 118); im[d < 30] = hx('#04050b'); im[(d < 24)] = hx('#2a0810'); im[(d < 15) & (N4 > .3)] = hx('#5c0c12'); a_ = np.arctan2(yy - 118, xx - CX); im[(d < 24) & (np.abs(np.sin(a_ * 4)) * d < 1.3)] = hx('#0e1424'); m = (d > 23) & (d < 30) & (np.abs(a_ - .5) > .22); im[m] = hx('#3c4f70'); im[m & (d > 28)] = hx('#6784a4')
    # puerta
    u = np.abs(xx - CX); arco = lambda w, y0: (u < w) & (yy < 352) & (yy > y0 - np.sqrt(np.clip(1 - (u / w) ** 2, 0, 1)) * w * .9)
    m = arco(64, 232); pinta(m, np.clip(.50 + .25 * NN + .1 * (((ANG * 9) % 1) > .5), 0, .8), ROCA); im[m & ~arco(61, 232)] = hx('#6784a4'); im[arco(50, 236)] = hx('#04050b'); im[arco(46, 238)] = hx('#020207')
    m = arco(46, 238); im[m & (yy > 318 + 10 * N10)] = hx('#1a0812'); im[m & (yy > 336 + 8 * N10)] = hx('#320e1c')
    for i in range(-4, 5): x0 = CX + i * 10; c = 212 + 1.1 * abs(i) ** 2; m = (np.abs(xx - x0) < 2) & (yy < 262 - (abs(i) % 2) * 5) & arco(46, 238); im[m] = hx('#26334f'); im[m & (xx < x0)] = hx('#3c4f70')
    for y0 in (222, 244): im[(yy >= y0) & (yy < y0 + 3) & arco(46, 238)] = hx('#26334f')
    # --- plato: canto de piedra, cadenas y abismo
    grosor = 58 * (1 - .25 * np.abs(xx - CX) / 238); m = (np.hypot((xx - CX) / 238, (yy - CY - np.clip(yy - CY, 0, grosor)) / 168) < 1) & (yy > CY) & (Z_PLATO > 1)
    fy = yy - CY - 168 * np.sqrt(np.clip(1 - ((xx - CX) / 238) ** 2, 0, 1)); pinta(m, np.clip(.56 - .008 * fy + .25 * (N10 - .5) + .10 * np.sin(xx * .35 + N30 * 9), .02, .7), ROCA); m2 = m & (fy < 9 + 22 * np.clip(N4 * 2 - .9, 0, 1) * ((xx % 7) < 4)); im[m2] = hx('#7ab2c8'); im[m2 & (fy < 3)] = hx('#d2e6f0')
    return im


def figura(im, x, y, g, k, n):
    """Alguien bajo el hielo, boca arriba, con la cabeza hacia el centro. Cogidos de la mano."""
    c_, s_ = cos(g), sin(g); u = ((xx - x) * c_ + (yy - y) / .70 * s_) / k; v = (-(xx - x) * s_ + (yy - y) / .70 * c_) / k
    zona = (np.abs(u) < 26) & (np.abs(v) < 20); cu = ((v / (4.6 + .10 * u)) ** 2 < 1) & (u > -3) & (u < 21); br = np.abs(np.abs(v) * .52 - (u - 1.5)) < 1.7; br &= (np.abs(v) < 14) & (np.abs(v) > 3)
    t = P_('#12304a #16283c #1c2438 #10263e')[n % 4]; im[zona & (np.hypot(u + 7, v) < 5.4)] = t * .8; im[zona & (cu | br)] = t; im[zona & cu & (v * (1 if n % 2 else -1) > 1.6)] = t * .72; im[zona & cu & (u > 19 - (n % 3))] = hx('#0e2034')
    im[zona & (np.hypot((u + 7), v) < 3.9)] = hx('#86a6b4' if n % 3 else '#9cb4ba')
    for q in (-1.5, 1.5): ex, ey = x + (-7.4 * c_ - q * s_) * k, y + (-7.4 * s_ + q * c_) * .70 * k; im[int(ey), int(ex)] = hx('#1c3448'); OJOS.append((int(ex), int(ey)))
    bx, by = x + (-4.9 * c_) * k, y + (-4.9 * s_) * .70 * k; im[int(by), int(bx):int(bx) + 2] = hx('#2c4658')


def suelo(im):
    m = Z_PLATO < 1; rad = Z_PLATO * 238; anillo = ((rad - 186) // 18).astype(int); nseg = 30 + anillo * 4; seg = ((ANG / TAU + .5 + anillo * .013) * nseg); sid = seg.astype(int); q = np.random.default_rng(3).random((9, 80)); q = q[np.clip(anillo, 0, 8), sid % 80]
    v = .40 + .26 * q + .22 * (N10 - .5) - .12 * (xx - CX) / 238 - .1 * (yy - CY) / 168; junta = (((rad - 186) % 18) < 1.4) | ((seg % 1) * TAU * rad / nseg < 1.5); im[m] = tono(np.clip(np.where(junta, .05, v), 0, .9), LOSA)[m]; im[m & (rad > 234)] = hx('#6a84a4')
    for j in range(150):                                                       # el recuento: rayas de cinco en cinco, talladas en el borde
        g = j * TAU / 150 + .02; r = 205 + 13 * (j % 2); x, y = CX + r * cos(g), CY + r * sin(g) * 168 / 238
        if rng.random() < .25: continue
        for i in range(4): a, b = int(y - 3), int(x - 4 + i * 2.6); im[a:a + 6, b:b + 1] = hx('#0a0e1a'); im[a:a + 6, b + 1:b + 2] = hx('#465a7a')
        for i in range(10): im[int(y + 2 - i * .5), int(x - 5 + i)] = hx('#0a0e1a')
    m = Z_HIELO < 1; prof = np.clip(.60 - .20 * Z_HIELO ** 2 + .36 * (NN - .5) - .10 * (xx - CX) / 186 - .10 * (yy - CY) / 128, .05, .80); im[m] = tono(prof, HIELO)[m]
    for n in range(26): g = n / 26 * TAU; figura(im, CX + 143 * cos(g), CY + 98 * sin(g), g, 1.18, n)
    for n in range(15): g = (n + .5) / 15 * TAU; figura(im, CX + 84 * cos(g), CY + 57 * sin(g), g, 1.18, n + 3)
    velo = m & (((NN + .25 * N4) % .17) > .135); im[velo] = im[velo] * .62 + hx('#7ab2c8') * .38                  # bolsas de aire y vetas
    for n in range(17):                                                        # grietas blancas
        g = n * 2.4; x, y = CX + 170 * cos(g), CY + 117 * sin(g); w = g + 3.1
        for i in range(46):
            x += 2.4 * cos(w); y += 1.7 * sin(w); w += rng.normal(0, .33)
            if math.hypot((x - CX) / 183, (y - CY) / 125) < 1: im[int(y), int(x):int(x) + 2] = hx('#d8f0f6'); im[int(y) + 1, int(x):int(x) + 2] = hx('#22506e')
    b = (xx - yy * 1.25 + 30 * N30); brillo = m & ((np.abs(b + 300) < 20) | (np.abs(b + 262) < 6) | (np.abs(b + 462) < 12)); im[brillo] = im[brillo] * .78 + hx('#d8f0f6') * .22
    e = np.abs(Z_HIELO - 1) * 186; im[e < 3.4] = hx('#0a0e1a'); im[(e < 3.4) & (Z_HIELO < 1) & (yy > CY)] = hx('#b8dfea'); im[(e < 3.4) & (Z_HIELO > 1) & (yy < CY)] = hx('#6a84a4')
    # ventisqueros: gruesos, con cara en sombra, empujados por el viento a los bordes
    alto = np.clip((Z_PLATO - .80) * 3.2, 0, 1) * (.35 + .65 * np.clip(np.sin(ANG * 3 + .8) + .5 * np.sin(ANG * 7), 0, 1)) + .9 * (NN - .5); n_ = (alto > .50) & (Z_PLATO < 1) & (np.abs(xx - CX) > 44); sol = alto - np.roll(alto, (4, 4), (0, 1))
    im[np.roll(n_, 4, 0) & (Z_PLATO < 1)] *= .62; im[n_] = tono(np.clip(.52 + sol * 2.6 + .25 * (N10 - .5), .05, .99), NIEVE)[n_]
    # escalinata
    for i in range(6): y0 = 344 + i * 6; w = 62 + i * 5; m = (np.abs(xx - CX) < w) & (yy >= y0) & (yy < y0 + 6); im[m] = hx('#2e3d59'); im[m & (yy < y0 + 2)] = hx('#9fbfd6' if i % 2 else '#6a84a4'); im[m & (yy >= y0 + 5)] = hx('#0a0e1a')


def eslabones(im, a, b, cae, r, c=('#04050b', '#182138', '#3c4f70', '#9fbfd6')):
    """Cadena de barco: eslabones de canto y de frente, con nieve encima."""
    L = math.dist(a, b); n = int(L / (r * 1.45)); cv = [hx(q) for q in c]
    pt = lambda u: (a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u + cae * sin(pi * u))
    for i in range(n):
        x, y = pt((i + .5) / n); x2, y2 = pt((i + .6) / n); g = math.atan2(y2 - y, x2 - x); u = (xx - x) * cos(g) + (yy - y) * sin(g); v = -(xx - x) * sin(g) + (yy - y) * cos(g)
        if i % 2: d = np.abs(np.hypot(u / 1.3, v) - r * .60); w = r * .28
        else: d = np.hypot(np.maximum(np.abs(u) - r * .62, 0), v); w = r * .36
        im[d < w + 1.5] = cv[0]; m = d < w; im[m] = cv[1]; im[m & (v < 0)] = cv[2]; im[m & (v < -r * .45)] = cv[3]; im[(d < w * .5) & (i % 2 == 0) & (v < 0)] = cv[3]


def puente(im):
    m = (np.abs(xx - CX) < 46 + 4 * (N10 > .6)) & (yy > 655); z = m & (Z_PLATO > 1); f = ((yy + 6 * np.sin(xx * .05)) // 15).astype(int); q = np.random.default_rng(5).random((120, 9)); c = ((xx - CX + 60 + (f % 2) * 11) // 23).astype(int); v = .42 + .28 * q[f % 120, np.clip(c, 0, 8)] + .25 * (N10 - .5)
    v = np.where((((yy + 6 * np.sin(xx * .05)) % 15) < 1.5) | (((xx - CX + 60 + (f % 2) * 11) % 23) < 1.5), .06, v); im[z] = tono(np.clip(v, 0, .85), LOSA)[z]
    nv = z & (np.abs(xx - CX) + 26 * (NN - .5) * 2 > 33); im[nv] = tono(np.clip(.5 + .8 * (N10 - .5) + .2 * (np.abs(xx - CX) > 40), .1, .9), NIEVE)[nv]
    for s in (-1, 1): m = (np.abs(xx - CX - s * 49) < 4) & (yy > 690) & (((yy - 690) % 64) < 47); im[m] = hx('#182138'); im[m & ((xx - CX - s * 49) < -1)] = hx('#3c4f70'); im[m & (((yy - 690) % 64) < 4)] = hx('#d2e6f0')


def jaula(k=1., lleno=1):
    """Jaula colgada: barrotes y alguien sentado dentro."""
    s = Image.new('RGBA', (60, 92)); d = ImageDraw.Draw(s); c = lambda q: tuple(int(v) for v in hx(q)) + (255,)
    d.ellipse((12, 70, 47, 82), fill=c('#080b15'), outline=c('#3c4f70'))
    if lleno: d.ellipse((22, 50, 38, 76), fill=c('#131a2c')); d.ellipse((24, 40, 35, 53), fill=c('#627488')); d.rectangle((26, 46, 28, 47), fill=c('#080b15')); d.rectangle((31, 46, 33, 47), fill=c('#080b15')); d.line((23, 58, 16, 74), fill=c('#627488'), width=3); d.line((37, 58, 44, 66), fill=c('#627488'), width=3)
    for i in range(7): x = 13 + i * 5.5; e = abs(i - 3) * 4.4; d.line((x, 34 + e * .4, x, 75 - abs(i - 3) * .9), fill=c('#26334f'), width=2); d.line((x, 34 + e * .4, 29.5, 20), fill=c('#26334f'), width=2); d.line((x, 36, x, 60), fill=c('#3c4f70'))
    d.ellipse((12, 30, 47, 40), outline=c('#3c4f70')); d.ellipse((12, 54, 47, 63), outline=c('#26334f')); d.arc((12, 29, 47, 39), 180, 360, fill=c('#d2e6f0'), width=2); d.ellipse((25, 11, 34, 21), outline=c('#3c4f70'), width=2)
    for x, l in ((18, 7), (27, 11), (36, 6), (42, 9)): d.line((x, 81, x, 81 + l), fill=c('#7ab2c8'), width=2)
    return np.array(s)


def farol_poste():
    s = Image.new('RGBA', (40, 104)); d = ImageDraw.Draw(s); c = lambda q: tuple(int(v) for v in hx(q)) + (255,)
    d.rectangle((17, 14, 22, 98), fill=c('#0e1424')); d.line((18, 14, 18, 98), fill=c('#3c4f70')); d.polygon(((9, 103), (30, 103), (25, 92), (14, 92)), fill=c('#182138')); d.polygon(((16, 15), (23, 15), (20, 1)), fill=c('#3c4f70')); d.line((20, 20, 32, 20), fill=c('#26334f'), width=3)
    d.rectangle((26, 26, 37, 42), fill=c('#b8201c')); d.rectangle((29, 29, 34, 40), fill=c('#ff9a50')); d.rectangle((31, 33, 32, 39), fill=c('#fff0c0')); d.rectangle((25, 23, 38, 26), fill=c('#26334f')); d.rectangle((25, 42, 38, 44), fill=c('#26334f')); d.line((31, 23, 31, 20), fill=c('#26334f')); d.line((28, 26, 28, 42), fill=c('#0e1424')); d.line((35, 26, 35, 42), fill=c('#0e1424')); d.line((25, 22, 38, 22), fill=c('#d2e6f0')); d.line((10, 101, 29, 101), fill=c('#9fbfd6'))
    return np.array(s)


def pega(im, s, x, y, pie, luz=1., espejo=False, alfa=1.):
    s = s[:, ::-1] if espejo else s; x, y = int(x - s.shape[1] // 2), int(y - pie); a, b, c, d = max(0, -y), max(0, -x), min(s.shape[0], im.shape[0] - y), min(s.shape[1], im.shape[1] - x)
    if c <= a or d <= b: return
    q = s[a:c, b:d]; m = (q[..., 3] > 0)[..., None] * alfa; z = im[y + a:y + c, x + b:x + d]; l = luz[a:c, b:d] if isinstance(luz, np.ndarray) and luz.ndim > 1 else luz; z[:] = z * (1 - m) + np.clip(q[..., :3] * l, 0, 255) * m


FONDO = mundo(); suelo(FONDO); puente(FONDO)
for a, b, c, r in (((60, 400), (-20, 250), -8, 15), ((480, 400), (560, 250), -8, 15), ((66, 606), (-30, 800), 26, 17), ((474, 606), (570, 800), 26, 17)): eslabones(FONDO, a, b, c, r)
JAULA, VACIA, POSTE = jaula(), jaula(lleno=0), farol_poste()
COLGADAS = ((34, 322, 1), (88, 268, 0), (506, 322, 0), (452, 268, 1), (132, 880, 1), (404, 900, 1), (88, 1050, 0), (452, 1080, 1), (160, 1160, 0))
POSTES = ((206, 742), (334, 742), (206, 934), (334, 934), (206, 1126), (334, 1126))
Y0, Y1 = 555, 30                                                               # cámara: del puente al ruedo
TITULO, GOLPE, CLAVO, GIRO, ROMPE, CIERRE = 6.3, 9.55, 10.9, 11.7, 12.1, 16.1
LINEA = [(0, DORMIDO), (4.9, DORMIDO), (6.1, EN_PIE), (8.6, EN_PIE), (9.15, TIRA), (9.4, TIRA), (GOLPE, GOLPE_), (10.1, GOLPE_), (CLAVO, CLAVA), (ROMPE, CLAVA), (12.75, ROTO), (15.3, ROTO), (15.7, {**ROTO, 'rh': (78., 142., 0.), 'll': (.7, -.2), 'ln': -5.}), (15.95, {**ROTO, 'rh': (78., 142., 0.), 'll': (.7, -.2), 'ln': -5.}), (CIERRE, CIERRA), (16.7, CIERRA), (17.3, ROTO), (30, ROTO)]
HER = (('galid', -74, 0), ('cinderforged', -26, 10), ('mycelid', 24, 8), ('noctalid', 70, 0)); _J = {}
ROJO, FRIO = hx('#ff4a2c'), hx('#9fd0ea')


def jef(tp):
    for (a, p), (b, q) in zip(LINEA, LINEA[1:]):
        if a <= tp < b: P = mix(p, q, rampa(tp, a, b)); break
    if CLAVO < tp < ROMPE: P = {**P, 'tw': .035 * sin(tp * 70) * (tp - CLAVO)}
    if tp not in _J: _J.clear(); _J[tp] = morvath(P, tp * TAU / 2.6, tp)
    return _J[tp]


def luces(o, A, on, dos):
    """Repinta al jefe con la luz de la escena: luna fría por arriba, su propio fuego desde el pecho y el farol."""
    m = o[..., 3] > 0; y, x = np.mgrid[0:NA, 0:NA]; l = np.full((NA, NA, 3), .74, np.float32) * np.array((.92, .98, 1.12))
    canto_ = m & ~np.roll(m, 2, 0); l[canto_] += 1.1; lado = m & ~(np.roll(m, 1, 1) & np.roll(m, -1, 1)); l[lado] += .9; l += np.clip(.34 - y / NA * .5, 0, .3)[..., None]
    for p, r, f in ((A['pecho'], 62 + 50 * dos, .9 * on + 1.1 * dos), (A['farol'], 56, .9) if A['farol'] else (A['pecho'], 1, 0)): d = np.floor(np.clip(1 - np.hypot(x - p[0], y - p[1]) / r, 0, 1) * 5) / 5; l += (d * f)[..., None] * np.array((1.5, .30, .10))
    return l


def cuadro(t):
    tp = int(t * 15) / 15; on = rampa(t, 5., 6.); dos = rampa(t, ROMPE, ROMPE + 1); cam = int(Y0 + (Y1 - Y0) * rampa(t, .5, 4.3)); gol = max(0, 1 - (t - GOLPE) / .9) if t >= GOLPE else 0; gol2 = max(0, 1 - (t - CIERRE) / .9) if t >= CIERRE else 0; rot = max(0, 1 - (t - ROMPE) / 1.1) if t >= ROMPE else 0
    im = FONDO.copy(); o, A = jef(tp); viento = lambda y, x: 3 * sin(t * 1.1 + x * .03 + y)
    vac = (Z_PLATO > 1) & (yy > 352) & (np.abs(xx - CX) > 50)                     # bruma que sube del abismo
    nb = np.roll(N90, int(t * 16), 1) * .55 + np.roll(N30, -int(t * 24), 1) * .33 + N10 * .12; b = np.clip(nb * 2.6 - 1.05 + .25 * ((yy - 360) / 870), 0, 1); im += (np.floor(b * 7) / 7 * vac)[..., None] * hx('#2c4470') * .62
    nb2 = np.clip((1 - np.abs(yy - 318 + 26 * (nb - .5)) / 62) * 1.1 + nb - .5, 0, 1) * (Z_PLATO > .97) * (yy > 210); k = (np.floor(nb2 * 6) / 6 * (.50 - .2 * dos))[..., None]; im = im * (1 - k) + hx('#5b83a8') * k
    for x, y, r, f in [(px + 11, py - 70, 78, .5) for px, py in POSTES] + [(CX, 345, 120, .16 + .4 * dos)]: k = np.floor(np.clip(1 - np.hypot(xx - x, (yy - y) * 1.1) / (r * (1 + .05 * sin(t * 9 + x))), 0, 1) * 5) / 5; im += (k * f)[..., None] * (im * .9 + 26) * np.array((1.7, .5, .2))
    d = EL(1.5 * 100, 100, PIE) * 100; r = np.hypot((xx - CX) / 1.45, yy - PIE)
    im *= (1 - .55 * np.clip(1 - np.hypot((xx - CX) / 112, (yy - PIE) / 44), 0, 1) ** .5)[..., None]
    k = np.floor(np.clip(1 - r / (150 + 45 * dos), 0, 1) * 6) / 6; k = (k ** 1.2 * np.clip(.34 * on + .42 * dos + .3 * rot, 0, .86) * (Z_PLATO < 1))[..., None]; gris = im.mean(-1, keepdims=True); im = im * (1 - k) + (gris * np.array((1.45, .30, .20)) + hx('#3c0810')) * k
    if t > GOLPE:                                                               # el hielo se raja donde cae la llave, y debajo hay luz
        for j in range(13):
            g = j * .483 + .2; x, y = CX + 24, PIE + 30
            w_ = g
            for i in range(int(130 * min(1, (t - GOLPE) * 5))):
                g = w_ + .9 * sin(i * .19 + j * 5) + .8 * sin(i * .47 + j * 2); x += 1.3 * cos(g); y += .9 * sin(g)
                if Z_HIELO[min(ALTO - 1, int(y)), min(W - 1, max(0, int(x)))] < .97: im[int(y), int(x):int(x) + 2] = hx('#d8f0f6') * (1 - dos) + (hx('#ffd060') if (i // 6 + j) % 4 == 0 else ROJO) * dos; im[int(y) + 1, int(x):int(x) + 2] *= .5
    if t > CLAVO + .5:                                                          # abren los ojos, del centro hacia fuera
        for n, (x, y) in enumerate(OJOS):
            if t > CLAVO + .5 + math.hypot(x - CX, y - CY) / 260: im[y, x] = hx('#ffd060'); im[y, x - 1:x + 2] = im[y, x - 1:x + 2] * .2 + ROJO * .8; im[y - 1:y + 2, x] = im[y - 1:y + 2, x] * .3 + ROJO * .7; im[y, x] = hx('#fff0c0')
    for g_, t0 in ((gol, GOLPE), (gol2, CIERRE)):
        if g_: u = 46 + (t - t0) * 330; m = (Z_PLATO < 1); im[m & (np.abs(r - u) < 8 * g_)] = hx('#e8f6fa'); im[m & (np.abs(r - u + 15) < 4 * g_)] = ROJO if dos else FRIO
    L = []
    for x, y, lleno in COLGADAS:
        sx = x + viento(y, x); x0 = int(sx); im[max(0, y - 190):y - 72, x0 - 1:x0 + 1] = hx('#182138'); im[max(0, y - 190):y - 72:5, x0 - 2:x0 + 2] = hx('#3c4f70'); L.append((y - (900 if y < 400 else 0), JAULA if lleno else VACIA, sx, y, 90, 1. + .0 * y))
    for x, y in POSTES: L.append((y, POSTE, x, y, 103, 1.))
    L.append((PIE, o, CX, PIE, PA, luces(o, A, on, dos)))
    paso = rampa(t, .2, 4.1); hy = 1150 + (646 - 1150) * paso; anda = .2 < t < 4.1
    for n, x, dy in HER: z = hy + dy + 9 * rampa(t, GOLPE + .1, GOLPE + .35) + 7 * rampa(t, ROMPE, ROMPE + .4); ab_ = 1 if z < 660 else .42; L.append((z, MP.her(n, 4, int(t * 10 + x) % 8 if anda else 32 + int(t * 4 + x) % 4), CX + x * (ab_ if anda else .42 + .58 * rampa(t, 4.1, 4.5)), z, 80, .95))
    for z, s, x, y, p, l in sorted(L, key=lambda q: q[0]):
        if p == 80: m = np.hypot((xx - x) / 12, (yy - y) / 5) < 1; im[m] *= .5
        pega(im, s, x, y, p, l)
    ax, ay = CX - NA / 2, PIE - PA
    if t < 6.2:                                                                 # dormido es una montaña: nieve que se le cae al levantarse
        k = 1 - rampa(t, 4.9, 5.7); e = np.sqrt(np.clip(1 - ((xx - CX) / 128) ** 2, 0, 1)); h1 = PIE + 14 - 46 * k * e * (.75 + .5 * N30) - 5 * N10; h2 = PIE + 12 + 17 * e * k ** .4 + 5 * N10; m = (yy > h1) & (yy < h2) & (e > 0) & (k > .03); im[m] = tono(np.clip(.78 - (yy - h1) / 62 + .35 * (N10 - .5) - .0012 * (xx - CX), .03, .99), NIEVE)[m] * .78; im[m & (yy < h1 + 2)] = hx('#d2e6f0')
        if 4.9 < t:
            for j in range(70): u = t - 4.9 - (j % 7) * .05; x = CX - 130 + j * 53 % 260 + 20 * u * (1 if j % 2 else -1); y = PIE - 190 + j * 31 % 170 + 210 * u * u; 0 < u and y < PIE + 20 and im.__setitem__((slice(int(y), int(y) + 2 + j % 3), slice(int(x), int(x) + 2 + j % 3)), hx('#d2e6f0'))
    hp = (ax + A['pecho'][0], ay + A['pecho'][1])                                # el horno del pecho: llama y rayos por las rendijas
    if t > CLAVO:
        f = min(1, (t - CLAVO) * 1.3); n = 14
        if t < ROMPE + .5:
            dx, dy = xx - hp[0], yy - hp[1]; a_ = np.arctan2(dy, dx); dd = np.hypot(dx, dy); ray = (np.sin(a_ * 9 + 3 * sin(t * 5)) + .7 * np.sin(a_ * 5 - t * 6) > 1.25 - .5 * rot) & (dd < 60 + 230 * f * (t > GIRO) + 200 * rot) & (dd > 9); q_ = (np.floor(np.clip(1 - dd / (70 + 230 * f * (t > GIRO) + 200 * rot), 0, 1) * 5) / 5 * ray * (.34 + .3 * rot) * f)[..., None]; im = im * (1 - q_) + hx('#ff7a3c') * q_
        else:
            for j in range(26): u = (t * 1.1 + j * .37) % 1; x = hp[0] + 11 * sin(j * 2.1 + t * 3) * (1 - u); y = hp[1] + 8 - 52 * u; w = int(4 * (1 - u)) + 1; im[int(y):int(y) + w + 1, int(x):int(x) + w] = [hx('#fff0c0'), hx('#ff9a50'), hx('#ff4a2c'), hx('#8a1a1c')][min(3, int(u * 4.4))]
    if t >= ROMPE and t < ROMPE + 1.5:
        u = t - ROMPE
        for j in range(120): g = j * 2.399; v = 110 + (j * 37 % 240); x = int(hp[0] + cos(g) * v * u); y = int(hp[1] + sin(g) * v * u * .8 + 200 * u * u); z = 2 + j % 4; 3 < x < W - 6 and 3 < y < ALTO - 6 and im.__setitem__((slice(y, y + z), slice(x, x + z)), (hx('#0e1424'), hx('#6784a4'), hx('#ff9a50'))[j % 3])
    im = im[cam:cam + H]; X, Y = xx[:H], yy[:H]
    for j in range(210):                                                        # ventisca en tres capas
        c_ = j % 3; v = (90, 190, 380)[c_]; x = int((j * 97 + t * v) % (W + 40) - 20); y = int((j * 53 + t * v * .36 + 9 * sin(t * 2 + j) + cam * (.9, 1.1, 1.4)[c_] * -1) % H); z = 1 + (c_ == 2); q = (2, 3, 9)[c_]; 0 <= x < W - 10 and y < H - 3 and im.__setitem__((slice(y, y + z), slice(x, x + q)), im[y:y + z, x:x + q] * .35 + hx('#dcecf6') * .65)
    im += (hx('#ffe0c8') - im) * max(0, 1 - (t - ROMPE) / .28) * .92 * (t >= ROMPE); im *= (1 - .75 * np.clip(((X / W - .5) ** 2 + (Y / H - .5) ** 2) * 2 - .22, 0, 1))[..., None]
    def faja(y, h, al): sh = np.exp(-((Y - y) / h) ** 2)[..., None] * .82 * al; return im * (1 - sh) + np.array((4, 5, 10)) * sh
    if TITULO < t < 8.7: al = min(1, (t - TITULO) * 3, (8.7 - t) * 4); im = faja(612, 42, al); texto(im, 'MORVATH', FT, 586, (226, 234, 240), al, 3); texto(im, 'Nadie muere solo', FB, 638, (255, 128, 92), al * min(1, max(0, (t - TITULO - .5) * 3)), 2)
    if 13.3 < t < 15.5: al = min(1, (t - 13.3) * 4, (15.5 - t) * 4); im = faja(648, 18, al); texto(im, 'Siguen despiertos', FB, 636, (255, 176, 150), al, 2)
    if 2. < t < 4.6: al = min(1, (t - 2) * 2, (4.6 - t) * 3); im = faja(600, 18, al); texto(im, 'La Última Celda', FB, 588, (200, 222, 236), al, 2)
    im = np.clip(im, 0, 255); q = 5 * gol ** 2 + 5 * gol2 ** 2 + 6 * rot ** 2 + 1.5 * (CLAVO + .3 < t < ROMPE)
    if q > .4: im = np.roll(im, (int(q * sin(t * 70)), int(q * cos(t * 57))), (0, 1))
    return (im * min(1, t * 1.6 + .03) * min(1, (DUR - t) * 2.5)).astype(np.uint8)


if __name__ == '__main__':
    if sys.argv[1] == 'v':
        k = int(sys.argv[2]); T = int(DUR * FPS); ff = subprocess.Popen(f'ffmpeg -v error -y -f rawvideo -pix_fmt rgb24 -s {W}x{H} -r {FPS} -i - -vf scale=iw*2:ih*2:flags=neighbor -c:v libx264 -preset fast -crf 17 -pix_fmt yuv420p -threads 1 k{k}.mp4', shell=True, stdin=subprocess.PIPE)
        for n in range(T * k // 4, T * (k + 1) // 4): ff.stdin.write(cuadro(n / FPS).tobytes())
        ff.stdin.close(); ff.wait()
    elif len(sys.argv) == 2: Image.fromarray(np.clip(FONDO, 0, 255).astype(np.uint8)).save(sys.argv[1])
    else: L = [float(x) for x in sys.argv[2:]]; o = Image.new('RGB', (W * len(L), H)); [o.paste(Image.fromarray(cuadro(t)), (i * W, 0)) for i, t in enumerate(L)]; o.save(sys.argv[1])
