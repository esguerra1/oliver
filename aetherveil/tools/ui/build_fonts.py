"""Prepara las letras del juego: solo los signos que se usan y cada cuadrito de la letra en un píxel justo.

    python3 tools/ui/build_fonts.py CARPETA   # con pixelify.ttf y silkscreen.ttf, tal como vienen de Google Fonts (OFL)

Hace falta fontTools. Pixelify Sans se usa a 11 y Silkscreen a 16: son los tamaños en los que no queda ningún borde a medias.
A 11, los números y unas pocas letras de Pixelify se confundían (el 5 con la S y el 9): esas se dibujan aquí, en REDRAWN.
"""
import sys
from pathlib import Path
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.subset import Options, Subsetter
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

OUT = Path(__file__).resolve().parents[2] / "assets/fonts"
CODES = [*range(0x20, 0x17F), 0x2013, 0x2014, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2026]
CELL = 90
# Filas de arriba abajo; la última se apoya en la línea. «_» añade filas por debajo de ella.
REDRAWN = {
    "0": " ## /#  #/#  #/#  #/#  #/#  #/ ## ", "1": " #/##/ #/ #/ #/ #/ #", "2": " ## /#  #/   #/  # / #  /#   /####",
    "3": " ## /#  #/   #/ ## /   #/#  #/ ## ", "4": "#  #/#  #/#  #/####/   #/   #/   #", "5": "####/#   /### /   #/   #/#  #/ ## ",
    "6": " ## /#   /### /#  #/#  #/#  #/ ## ", "7": "####/   #/   #/  # / #  / #  / #  ", "8": " ## /#  #/#  #/ ## /#  #/#  #/ ## ",
    "9": " ## /#  #/#  #/#  #/ ###/   #/ ## ",
    "B": "#### /#   #/#   #/#### /#   #/#   #/#### ", "C": " ### /#   #/#    /#    /#    /#   #/ ### ", "E": "####/#   /#   /### /#   /#   /####",
    "F": "####/#   /#   /### /#   /#   /#   ", "G": " ### /#   #/#    /# ###/#   #/#   #/ ### ", "L": "#   /#   /#   /#   /#   /#   /####",
    "T": "#####/  #  /  #  /  #  /  #  /  #  /  #  ", "Z": "#####/    #/   # /  #  / #   /#    /#####", "J": "   #/   #/   #/   #/#  #/#  #/ ## ",
    "Q": " ### /#   #/#   #/#   #/# # #/#  # / ## #", "K": "#   #/#  # /# #  /##   /# #  /#  # /#   #",
    "a": " ## /   #/ ###/#  #/ ###", "c": " ## /#  #/#   /#  #/ ## ", "e": " ## /#  #/####/#   / ###", "f": "  #/ # /###/ # / # / # / # ",
    "j": "  #/   /  #/  #/  #/  #/  #_# #/ # ", "s": " ###/#   / ## /   #/### ", "t": " # / # /###/ # / # / # / ##",
    "r": "# #/## /#  /#  /#  ", "k": "#   /#   /#  #/# # /##  /# # /#  #",
    "%": "#   #/   # /   # /  #  / #   / #   /#   #", "+": "  #  /  #  /#####/  #  /  #  /     ", "-": "###/   /   ", "/": "  #/  #/ # / # / # /#  /#  ",
    "(": " #/# /# /# /# /# / #", ")": "# / #/ #/ #/ #/ #/# ", ",": "#_#", ":": "#/ / /#", ";": "#/ / /#_#", "'": "#/#/ / / / / ", '"': "# #/# #/   /   /   /   /   ",
    "«": "  # #/ # # /# #  / # # /  # #/     ", "»": "# #  / # # /  # #/ # # /# #  /     ", "×": "# #/ # /# #/   ", "·": "#/ / ", "&": " ##  /#  # /#  # / ##  /# # #/#  # / ## #",
}
MARKS = {"á": "a", "é": "e", "í": "ı", "ó": "o", "ú": "u", "ü": "u", "ñ": "n"}
BASES = {"ı": "#/#/#/#/#", "o": " ## /#  #/#  #/#  #/ ## ", "u": "#  #/#  #/#  #/#  #/ ###", "n": "### /#  #/#  #/#  #/#  #"}
for letter, base in MARKS.items():
    rows = REDRAWN.get(base, BASES.get(base)).split("/")
    top = {"ü": ["# #", ""], "ñ": ["####", ""], "í": [" #", "# "]}.get(letter, ["  #", " # "])
    REDRAWN[letter] = "/".join(top + rows)
for letter, base in {"Á": "  #  / # # /#   #/#   #/#####/#   #/#   #", "É": REDRAWN["E"], "Í": "###/ # / # / # / # / # /###", "Ó": " ### /#   #/#   #/#   #/#   #/#   #/ ### ",
        "Ú": "#   #/#   #/#   #/#   #/#   #/#   #/ ### ", "Ñ": "#   #/##  #/##  #/# # #/#  ##/#  ##/#   #"}.items():
    REDRAWN[letter] = (" ###" if letter == "Ñ" else "   #") + "//" + base
REDRAWN |= {key: value for key, value in BASES.items() if key != "ı"}


def boxes(shape: str) -> list[tuple[int, int]]:
    above, _, below = shape.partition("_")
    rows, under = above.split("/"), below.split("/") if below else []
    cells = [(x, len(rows) - 1 - y) for y, row in enumerate(rows) for x, dot in enumerate(row) if dot == "#"]
    return cells + [(x, -1 - y) for y, row in enumerate(under) for x, dot in enumerate(row) if dot == "#"]


def redraw(font: TTFont) -> None:
    names, table = font.getBestCmap(), font["glyf"]
    for name in font.getGlyphOrder():
        # Las letras con tilde se copian enteras: cada una lleva su propio hueco.
        pen = DecomposingRecordingPen(font.getGlyphSet())
        font.getGlyphSet()[name].draw(pen)
        flat = TTGlyphPen(None)
        pen.replay(flat)
        table[name] = flat.glyph()
    for name in font.getGlyphOrder():
        glyph = table[name]
        if glyph.numberOfContours <= 0:
            font["hmtx"][name] = (max(0, round(font["hmtx"][name][0] / CELL)) * CELL, 0)
            continue
        spots = [(round(x / CELL) * CELL, round(y / CELL) * CELL) for x, y in glyph.coordinates]
        left = min(x for x, _ in spots)
        for i, (x, y) in enumerate(spots):
            glyph.coordinates[i] = (x - left, y)
        font["hmtx"][name] = (max(x for x, _ in spots) - left + CELL, 0)
    for letter, shape in REDRAWN.items():
        pen, cells = TTGlyphPen(None), boxes(shape)
        for x, y in cells:
            pen.moveTo((x * CELL, y * CELL)), pen.lineTo((x * CELL, (y + 1) * CELL))
            pen.lineTo(((x + 1) * CELL, (y + 1) * CELL)), pen.lineTo(((x + 1) * CELL, y * CELL)), pen.closePath()
        table[names[ord(letter)]] = pen.glyph()
        font["hmtx"][names[ord(letter)]] = ((max(x for x, _ in cells) + 2) * CELL, min(x for x, _ in cells) * CELL)
    for name in font.getGlyphOrder():
        table[name].recalcBounds(table)
        if table[name].numberOfContours:
            font["hmtx"][name] = (font["hmtx"][name][0], table[name].xMin)


def save(font: TTFont, name: str, kern: bool) -> None:
    options = Options()
    options.layout_features = ["kern"] if kern else []
    tool = Subsetter(options)
    tool.populate(unicodes=CODES)
    tool.subset(font)
    if not kern:
        redraw(font)
        # Alto de línea justo: dos cuadritos de tilde encima y dos de rabito debajo.
        font["hhea"].ascent = font["OS/2"].sTypoAscender = font["OS/2"].usWinAscent = CELL * 9
        font["hhea"].descent = font["OS/2"].sTypoDescender = -CELL * 2
        font["hhea"].lineGap = font["OS/2"].sTypoLineGap = 0
        font["OS/2"].usWinDescent = CELL * 2
    font.save(OUT / name)
    print(name, (OUT / name).stat().st_size)


source = Path(sys.argv[1])
body = instantiateVariableFont(TTFont(source / "pixelify.ttf"), {"wght": 400})
body["head"].unitsPerEm = CELL * 11
save(body, "pixelify.ttf", False)
save(TTFont(source / "silkscreen.ttf"), "silkscreen.ttf", True)
