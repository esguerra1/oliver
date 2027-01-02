"""Piedra de sello de la plaza (assets/world/seal_stone.png): a la izquierda la piedra; a la derecha su marca, en blanco, que SealRing tiñe.
   python3 tools/world/build_seal.py"""
from pathlib import Path
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "assets/world/seal_stone.png"
TONES = {"k": "#1b1524", "a": "#3d3850", "b": "#5b5570", "c": "#8a84a0", "d": "#bdb8cf", "m": "#3c7a56", "n": "#6fae6a"}
STONE = """
..................
......kkkkkk......
....kkccddcckk....
...kccdddddccbk...
..kccdcccccccbbk..
..kcdccccccccbbk..
..kcdccccccccbak..
..kccccccccccbak..
..kcdcccccccbbak..
..kcdccccccccbak..
..kcccccccccbbak..
..kcdcccccccbbak..
..kcdccccccccbak..
..kccccccccbcbak..
..kcdcccccccbbak..
..kcccccccccbbak..
..kccccccccbbbak..
..kcbcccccbbbaak..
.kkbccccccbbbaakk.
.kmbbcccbbbbaaamk.
kmnmbbbbbbbaaamnmk
kmmnmkbbbbaakmnmmk
.kmmkkkkkkkkkkmmk.
..kk..........kk..
..................
..................
""".split()
# Un ojo que se abre: el Velo visto de frente, y debajo la puntada que lo cose.
MARK = {6: "8 9", 7: "7 8 9 10", 8: "6 7 10 11", 9: "5 6 8 9 11 12", 10: "6 7 10 11", 11: "7 8 9 10", 12: "8 9", 14: "8 9", 15: "7 10", 16: "8 9"}

sheet = Image.new("RGBA", (36, 26))
for y, line in enumerate(STONE):
    for x, mark in enumerate(line):
        if mark in TONES:
            sheet.putpixel((x, y), tuple(int(TONES[mark][i:i + 2], 16) for i in (1, 3, 5)) + (255,))
for y, spots in MARK.items():
    for x in map(int, spots.split()):
        sheet.putpixel((18 + x, y), (255, 255, 255, 255))
sheet.save(OUT, optimize=True)
print(OUT.name, sheet.size)
