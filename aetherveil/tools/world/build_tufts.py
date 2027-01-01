"""Hierba viva: dibuja las matas (assets/world/tufts.png) y decide dónde crece cada una mirando la imagen del suelo.

Ejecútalo después de rehacer cualquier suelo: python3 tools/world/build_tufts.py
"""
import os
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
C = 12

# Matas en gris claro: el color lo pone cada sitio. (x de la base, alto, caída hacia un lado, tono)
KINDS = [
    [(3, 6, -1, .78), (5, 9, 0, 1.), (7, 7, 1, .88), (8, 4, 2, .74)],
    [(4, 7, -2, .84), (6, 10, 1, 1.), (8, 5, 1, .76)],
    [(3, 4, -1, .76), (5, 6, 0, .95), (6, 8, 1, 1.), (9, 5, 1, .8)],
    [(5, 9, 0, .9), (7, 6, 1, .8), (3, 4, -1, .74)],
    [],                                                    # solo la flor: va encima del tallo de la mata 3
]
sheet = np.zeros((C, C * len(KINDS), 4), np.uint8)
for k, blades in enumerate(KINDS):
    for x, tall, fall, tone in blades:
        for j in range(tall):
            u = j / max(1, tall - 1)
            px = k * C + int(np.clip(round(x + fall * u * u * 1.6), 0, C - 1))
            v = int(255 * tone * (.66 + .34 * u))
            sheet[C - 1 - j, px] = (v, v, v, 255)
for dx, dy in ((0, 0), (1, 0), (0, -1), (1, -1)):
    sheet[3 + dy, 4 * C + 5 + dx] = (255, 255, 255, 255)
Image.fromarray(sheet).save(os.path.join(ROOT, 'assets', 'world', 'tufts.png'), optimize=True)


def green(a):
    return (a[..., 1] > a[..., 0] * 1.12) & (a[..., 1] >= a[..., 2] * .92)


def sea(a):
    return (a[..., 1] > a[..., 0] * 1.9) & (a[..., 2] < a[..., 1] * 1.35)


def sand(a):
    return (a[..., 0] > a[..., 1] * 1.08) & (a[..., 1] > a[..., 2] * 1.2) & (a.sum(-1) > 380)


def box(mask, r):
    """Fracción de `mask` en un cuadrado de radio r."""
    c = np.pad(mask.astype(np.float64), ((r + 1, r), (r + 1, r)), 'edge').cumsum(0).cumsum(1)
    n = 2 * r + 1
    return (c[n:, n:] - c[:-n, n:] - c[n:, :-n] + c[:-n, :-n]) / n ** 2


# mapa: esquina, qué suelo, densidad por 100x100 px, flores, aclarado
MAPS = {
    'whispering_grove': ((-720, -1180), green, 9, ('#e78aa8', '#f1d98a'), 1.52),
    'hub': ((-520, -410), green, 26, ('#c9a8ff', '#f0b98a'), 1.45),
    'island': ((-480, -360), green, 15, ('#ffffff', '#ffd3e6', '#ffe08a'), 1.32),
    'sunken_sanctuary': ((-720, -1180), sea, 4, (), (1.5, 1.42, 1.06)),
    'lost_dunes': ((-720, -1180), sand, 2.0, (), (.74, .78, .66)),
}
LAIR = (0, -710, 320, 265)     # donde se pelea con el jefe el suelo va limpio

for name, (corner, ground, many, flowers, light) in MAPS.items():
    a = np.array(Image.open(os.path.join(ROOT, 'assets', 'world', name + '_ground.png')).convert('RGB')).astype(np.float64)
    rng = np.random.default_rng(len(name) * 31)
    full = box(ground(a), 7)
    lum = a.mean(-1)
    bright = lum >= np.percentile(lum[full > .9], 12) if (full > .9).any() else lum > 0
    good = (full > .8) & bright
    hazard = os.path.join(ROOT, 'assets', 'world', name + '_hazard.png')
    if os.path.exists(hazard) and name != 'sunken_sanctuary':
        wet = np.array(Image.open(hazard).convert('RGBA').resize(a.shape[1::-1], Image.NEAREST))[..., 3] > 0
        good &= box(wet, 7) < .01
    h, w = good.shape
    # Crece a corros: una mancha de ruido decide dónde hay mucha.
    coarse = rng.random((h // 60 + 2, w // 60 + 2))
    lush = np.array(Image.fromarray((coarse * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)) / 255.
    spots, tones, kinds, taken = [], [], [], set()
    for _ in range(int(w * h / 1e4 * many * 9)):
        x, y = int(rng.integers(8, w - 8)), int(rng.integers(12, h - 4))
        if not good[y, x] or rng.random() > max(0., lush[y, x] - .28) * 1.5 or (x // 7, y // 6) in taken:
            continue
        wx, wy = x + corner[0], y + corner[1]
        if 'hub' != name != 'island' and ((wx - LAIR[0]) / LAIR[2]) ** 2 + ((wy - LAIR[1]) / LAIR[3]) ** 2 < 1:
            continue
        taken.add((x // 7, y // 6))
        flower = flowers and rng.random() < .09
        tone = np.median(a[y - 3:y + 4, x - 3:x + 4].reshape(-1, 3), 0) / 255 * light
        spots.append((wx, wy))
        tones.append(np.clip(tone, 0, 1))
        kinds.append(3 if flower else int(rng.integers(4)))
        if flower:
            c = flowers[int(rng.integers(len(flowers)))]
            spots.append((wx, wy))
            tones.append(np.array([int(c[i:i + 2], 16) for i in (1, 3, 5)]) / 255)
            kinds.append(4)
    order = sorted(range(len(spots)), key=lambda i: spots[i][1])
    with open(os.path.join(ROOT, 'world', 'maps', name + '_tufts.tres'), 'w') as f:
        f.write('[gd_resource type="Resource" script_class="TuftField" format=3]\n\n[ext_resource type="Script" path="res://world/tuft_field.gd" id="1"]\n\n[resource]\nscript = ExtResource("1")\n')
        f.write('spots = PackedVector2Array(%s)\n' % ', '.join('%d, %d' % spots[i] for i in order))
        f.write('tones = PackedColorArray(%s)\n' % ', '.join('%.2f, %.2f, %.2f, 1' % tuple(tones[i]) for i in order))
        f.write('kinds = PackedByteArray(%s)\n' % ', '.join(str(kinds[i]) for i in order))
    print(name, len(spots), 'matas', 'suelo útil %.2f' % good.mean())
