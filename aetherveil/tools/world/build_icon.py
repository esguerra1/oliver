#!/usr/bin/env python3
"""Icono del juego: el cristal del Nexo con los nueve sellos alrededor. Se dibuja a 64x64 y se amplía sin suavizar."""
import math, pathlib
from PIL import Image, ImageDraw

ASSETS = pathlib.Path(__file__).resolve().parents[2] / "assets"
SIZE, SCALE = 64, 8
TONES = ["#7bf08c", "#ff9a3d", "#ffd45e", "#5ad8e8", "#c9a6ff", "#ff7a2e", "#8fb04a", "#bff6ff", "#ff5a6e"]


def rgb(code: str) -> tuple:
    return tuple(int(code[i:i + 2], 16) for i in (1, 3, 5))


image = Image.new("RGB", (SIZE, SIZE), rgb("#171025"))
draw = ImageDraw.Draw(image)
# Luz por escalones, como en el juego, no un degradado.
for radius, tone in ((30, "#1f1638"), (25, "#2a1d4d"), (19, "#3b2870"), (13, "#553a9c")):
    draw.ellipse((32 - radius, 32 - radius, 31 + radius, 31 + radius), fill=rgb(tone))
draw.ellipse((5, 5, 58, 58), outline=rgb("#8d7bd8"))
for i, tone in enumerate(TONES):
    angle = -math.pi / 2 + math.tau * i / 9
    x, y = round(31.5 + math.cos(angle) * 26), round(31.5 + math.sin(angle) * 26)
    draw.polygon([(x, y - 4), (x + 3, y), (x, y + 4), (x - 3, y)], fill=rgb("#171025"))
    draw.polygon([(x, y - 3), (x + 2, y), (x, y + 3), (x - 2, y)], fill=rgb(tone))
    draw.point((x - 1, y - 1), fill=(255, 255, 255))
# El cristal: tres caras con luz desde arriba a la izquierda.
OUT = rgb("#120b1f")
draw.polygon([(31, 9), (41, 24), (39, 47), (32, 54), (24, 47), (22, 24)], fill=OUT)
draw.polygon([(31, 11), (28, 25), (29, 46), (31, 51), (25, 46), (23, 25)], fill=rgb("#e9dcff"))
draw.polygon([(31, 11), (35, 25), (34, 46), (32, 52), (29, 46), (28, 25)], fill=rgb("#b48cff"))
draw.polygon([(32, 11), (40, 25), (38, 46), (33, 51), (34, 46), (35, 25)], fill=rgb("#6a45c8"))
draw.line([(23, 25), (28, 26), (35, 26), (40, 25)], fill=rgb("#fff6ff"))
# La grieta, remendada en oro.
draw.line([(33, 17), (30, 24), (33, 31), (30, 38), (32, 45)], fill=rgb("#ffd45e"), width=1)
draw.point([(33, 17), (33, 31), (32, 45)], fill=rgb("#fff6d8"))
image.resize((SIZE * SCALE, SIZE * SCALE), Image.NEAREST).save(ASSETS / "ui" / "icon.png")
