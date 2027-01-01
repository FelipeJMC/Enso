# Genera las imágenes del juego GRIFO (arte propio, ver art.py):
#   Media/Grifo/ground.tga    suelo 256×1024 que se repite en vertical
#   Media/Grifo/sprites.tga   hoja de dibujos 1024×512
#   Modules/GrifoArt.lua      dónde está cada dibujo en la hoja
# Uso: python3 tools/grifo/gen.py
import os
from art import *

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
OUT = os.path.join(ROOT, "Media", "Grifo")
SW, SH = 1024, 512
os.makedirs(OUT, exist_ok=True)

GW, GH = 256, 1024
ground(GH, GW, cells=((6, 23), (13, 50), (32, 128)), bends=(2, 5, 3), trees_n=3000,
       towns=((48, 130), (52, 500), (206, 790))).convert("RGBA").save(os.path.join(OUT, "ground.tga"))

sprites = {
    "griffin": [griffin(t) for t in range(4)],
    "griffinShadow": [shadow(griffin(t)) for t in range(4)],
    "cloud": [cloud(6, 96, 38), cloud(2, 70, 34), cloud(4, 120, 44)],
    "shot": [shot()],
    "bullet": [orb(0), orb(1)],
    "boom": [boom(t) for t in range(12)],
    "smallBoom": [small_boom(t) for t in range(8)],
    "feather": [feather()], "shield": [shield()], "bomb": [bomb_item()], "coin": [coin(t) for t in range(4)],
    "heart": [heart(True), heart(False)], "bombIcon": [bomb_icon(True), bomb_icon(False)],
    "bubble": [bubble(t) for t in range(4)],
}
for side, right in (("Left", False), ("Right", True)):
    sprites["griffin" + side] = [bank(im, right) for im in sprites["griffin"]]
sprites.update({
    "needle": [needle(0), needle(1)], "bigBullet": [big_orb(0), big_orb(1)], "blueBullet": [orb(t, ("1c2a7a", "4a8cff", "e0f4ff")) for t in (0, 1)],
    "muzzle": [muzzle(0), muzzle(1)], "spark": [spark(t) for t in range(4)], "ring": [ring(t) for t in range(8)],
    "plank": [plank(t) for t in range(4)], "plume": [plume(0), plume(1)],
    "flame": [flame(t) for t in range(4)], "smoke": [smoke(t) for t in range(4)],
    "hazard": [hazard()], "logoES": [logo("GRIFO")], "logoEN": [logo("GRIFFIN")],
    "airship": [airship(t) for t in range(4)], "airshipHit": [white(airship(0))], "airshipShadow": [shadow(airship(0))],
})
# cada enemigo: sus fotogramas, los mismos en blanco (al recibir un golpe) y su sombra
for name, draw in (("harpy", harpy), ("gyro", gyro), ("balloon", balloon)):
    frames = [draw(t) for t in range(4)]
    sprites[name] = frames
    sprites[name + "Hit"] = [white(im) for im in frames]
    sprites[name + "Shadow"] = [shadow(frames[0])]
LETTERS = sorted(list(FONT) + list(ACCENT))
sprites["font"] = [glyph(c) for c in LETTERS]

# Estantes de mayor a menor altura, con 1 píxel libre alrededor de cada dibujo
sheet = Image.new("RGBA", (SW, SH))
at, x, y, row = {}, 1, 1, 0
for im, key in sorted(((im, (n, i)) for n, l in sprites.items() for i, im in enumerate(l)),
                      key=lambda e: (-e[0].height, e[1])):
    if x + im.width + 1 > SW:
        x, y, row = 1, y + row + 2, 0
    assert y + im.height + 1 <= SH, "no cabe en la hoja"
    sheet.paste(im, (x, y))
    at[key] = (x, y, im.width, im.height)
    x, row = x + im.width + 2, max(row, im.height)
sheet.save(os.path.join(OUT, "sprites.tga"))

with open(os.path.join(ROOT, "Modules", "GrifoArt.lua"), "w", encoding="utf-8") as f:
    f.write("-- Generado por tools/grifo/gen.py: { x, y, ancho, alto } de cada dibujo en la hoja.\n")
    f.write("local _, ns = ...\nns.GrifoArt = {\n")
    f.write("\tsheetW = %d, sheetH = %d, groundW = %d, groundH = %d,\n" % (SW, SH, GW, GH))
    def box(key):
        return "{ %d, %d, %d, %d }" % at[key]
    for n, l in sprites.items():
        if n == "font":
            f.write("\tfont = {\n")
            for i, c in enumerate(LETTERS):
                f.write('\t\t["%s"] = %s,\n' % (c, box((n, i))))
            f.write("\t},\n")
            continue
        f.write("\t%s = { %s },\n" % (n, ", ".join(box((n, i)) for i in range(len(l)))))
    f.write("}\n")
