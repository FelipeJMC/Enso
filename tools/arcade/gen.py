# Genera las imágenes de Serpiente y Pila (arte propio, ver arcart.py):
#   Media/Arcade/sprites.tga   hoja de dibujos 1024×1024, fondos incluidos
#   Modules/ArcadeArt.lua      dónde está cada dibujo en la hoja
# Uso: python3 tools/arcade/gen.py
from arcart import *

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
OUT = os.path.join(ROOT, "Media", "Arcade")
SIZE = 1024
os.makedirs(OUT, exist_ok=True)
sheet, at = Image.new("RGBA", (SIZE, SIZE)), {}

# arriba, los fondos; debajo, el cuerpo de la serpiente en cuadrícula
floors = [temple(0), temple(1), temple(2), mine()]
for i, im in enumerate(floors):
    sheet.paste(im, (i * 226, 0)); at[("floor", i)] = (i * 226, 0, W, H)
BX0, BY0, PITCH, ROWS = 0, 290, 18, 20
for n in range(5 * len(TURNS)):
    for p in range(16):
        sheet.paste(body(n // len(TURNS), n % len(TURNS), p), (BX0 + (n // ROWS * 16 + p) * PITCH, BY0 + n % ROWS * PITCH))

sprites = {
    "floor": floors,
    "headUp": [snakehead(0, m) for m in range(4)], "headRight": [snakehead(1, m) for m in range(4)],
    "headDown": [snakehead(2, m) for m in range(4)], "headLeft": [snakehead(3, m) for m in range(4)],
    "rock": [rock()], "column": [column(False), column(True)], "jar": [shaded(jar())], "pond": [pond(0), pond(1), pond(2), pond(1)],
    "apple": [apple()], "pear": [golden()], "pepper": [pepper()], "mushroom": [mush()], "heart": [heart(True)],
    "gate": [gate(k) for k in range(4)], "lintel": [lintel()], "arrow": [arrow()], "spot": [spot()],
    "fruit": [icon(True), icon(False)], "shard": [shard(0), shard(1)], "scale": [scale(0), scale(1)], "star": [star(0), star(1)],
    "tnt": [tnt(0), tnt(1)], "tntMini": [mini(tnt(0))], "ghost": [ghost()], "dust": [dust(t) for t in range(3)],
    "goblin": [goblin(t, 0) for t in range(2)], "goblinJoy": [goblin(t, 1) for t in range(2)], "goblinFear": [goblin(t, 2) for t in range(2)],
    "cart": [cart(n and n + 3) for n in range(11)], "lantern": [lantern(0), lantern(1)],
    "serpienteES": [logo("SERPIENTE")], "serpienteEN": [logo("SNAKE")], "pilaES": [logo("PILA")], "pilaEN": [logo("STACK")],
}
for m in MAT:
    sprites["block_" + m], sprites["mini_" + m], sprites["bit_" + m] = [BL[m]], [mini(BL[m])], [bit(m)]

# el resto, en estantes de mayor a menor altura con 1 píxel libre alrededor
x, y, row = 1, BY0 + ROWS * PITCH + 1, 0
for im, key in sorted(((im, (n, i)) for n, l in sprites.items() if n != "floor" for i, im in enumerate(l)), key=lambda e: (-e[0].height, e[1])):
    if x + im.width + 1 > SIZE: x, y, row = 1, y + row + 2, 0
    assert y + im.height + 1 <= SIZE, "no cabe en la hoja"
    sheet.paste(im, (x, y)); at[key] = (x, y, im.width, im.height)
    x, row = x + im.width + 2, max(row, im.height)
sheet.save(os.path.join(OUT, "sprites.tga"))
print("libre:", SIZE - y - row, "píxeles de alto")

with open(os.path.join(ROOT, "Modules", "ArcadeArt.lua"), "w", encoding="utf-8") as f:
    f.write("-- Generado por tools/arcade/gen.py: { x, y, ancho, alto } de cada dibujo en la hoja.\n")
    f.write("-- snake: cuadrícula del cuerpo (ver Serpiente.lua).\n")
    f.write("local _, ns = ...\nns.ArcadeArt = {\n\tsheetW = %d, sheetH = %d,\n" % (SIZE, SIZE))
    f.write("\tsnake = { x = %d, y = %d, pitch = %d, rows = %d },\n" % (BX0, BY0, PITCH, ROWS))
    for n, l in sprites.items():
        f.write("\t%s = { %s },\n" % (n, ", ".join("{ %d, %d, %d, %d }" % at[(n, i)] for i in range(len(l)))))
    f.write("}\n")
