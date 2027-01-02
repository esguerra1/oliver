#!/usr/bin/env python3
"""Tarjetas del portal de Páginas Arrancadas (assets/ui/run_*.png): el ruedo de cada zona con su jefe delante.
   python3 tools/ui/build_run_cards.py      Después de dibujar mapas o jefes."""
import re
import sys
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/characters"))
import build_album as album
import ink

W, H = 98, 63
# zona: dibujo del suelo, jefe, cuánto se encoge y a qué altura queda su cabeza.
CARDS = dict(eclipse=("eclipse_ruins", "ekkarion", 2, 2), mire=("black_mire", "naerun", 2, 0), peaks=("frost_peaks", "morvath", 2, 26), court=("chaos_court", "maitehk", 2, 1))


def main() -> None:
    boxes = album.boss_boxes()
    for zone, (place, boss, shrink, top) in CARDS.items():
        ground = Image.open(next((ROOT / "assets/world").glob(f"*{place}*_ground.png"))).convert("RGB")
        scene = (ROOT / f"world/maps/{place}.tscn").read_text()
        x, y = map(float, re.search(r'name="Ground".*?position = Vector2\(([-\d.]+), ([-\d.]+)\)', scene, re.S).groups())
        cx, cy = int(-x), int(-690 - y)
        card = ground.crop((cx - W * 3 // 2, cy - H * 3 // 2 - 20, cx + W * 3 // 2 + 1, cy + H * 3 // 2 - 20)).resize((W, H), Image.LANCZOS)
        card = Image.fromarray((np.asarray(card) * .72).astype(np.uint8)).convert("RGBA")
        bx, by, bw, bh = boxes[boss]
        sheet = np.asarray(Image.open(ROOT / f"assets/enemies/{boss}.png"))[by:by + bh, bx:bx + bw]
        art = Image.fromarray(ink.join(sheet, album.INKS[boss]))
        art = art.crop(art.getbbox())
        art = art.resize((art.width // shrink, art.height // shrink), Image.BOX)
        art.putalpha(art.getchannel("A").point(lambda a: 255 if a > 110 else 0))
        if boss == "morvath":                         # la jaula le tapa la cara: se baja hasta ella
            art, top = art.crop((0, top, art.width, art.height)), 0
        card.alpha_composite(art, ((W - art.width) // 2, top)) if art.width <= W else card.alpha_composite(art.crop(((art.width - W) // 2, 0, (art.width + W) // 2, art.height)), (0, top))
        card.convert("RGB").quantize(96).save(ROOT / f"assets/ui/run_{zone}.png", optimize=True)


if __name__ == "__main__":
    main()
