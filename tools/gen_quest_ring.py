#!/usr/bin/env python3
"""Arte del seguimiento de misiones: el aro grueso de las filas de ZEN y la
cápsula corta de las barras de POP y el reflejo del círculo. Blancos, para teñir.
Uso: python3 -I tools/gen_quest_ring.py"""
import math
import os
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Media", "Textures")
SS = 8  # se dibuja más grande y se reduce: bordes suaves


def save(name, w, h, draw):
    a = Image.new("L", (w * SS, h * SS))
    draw(ImageDraw.Draw(a), SS)
    a = a.resize((w, h), Image.LANCZOS)
    im = Image.new("RGBA", (w, h), (255, 255, 255, 0))
    im.putalpha(a)
    im.save(os.path.join(OUT, name))


# trazo de 4 sobre 28, como la maqueta
save("quest_ring.tga", 64, 64, lambda d, s: d.ellipse((s, s, 63 * s, 63 * s), outline=255, width=int(9.5 * s)))
# barra de 215 x 5: extremos de medio círculo una vez estirada
save("quest_bar.tga", 256, 16, lambda d, s: [d.ellipse((0, 0, 6 * s, 16 * s), fill=255), d.ellipse((250 * s, 0, 256 * s, 16 * s), fill=255),
                                             d.rectangle((3 * s, 0, 253 * s, 16 * s), fill=255)])
save("quest_bar_s.tga", 64, 16, lambda d, s: [d.ellipse((0, 0, 8 * s, 16 * s), fill=255), d.ellipse((56 * s, 0, 64 * s, 16 * s), fill=255),
                                              d.rectangle((4 * s, 0, 60 * s, 16 * s), fill=255)])


# Reflejo que recorre el círculo de la destacada: un abanico de 130° que se apaga
# hacia atrás. Gira entero (sentido del reloj) y el trazo lo recorta en el juego.
def sweep(n=256, tail=130.0, head=10.0):
    im = Image.new("RGBA", (n, n), (255, 255, 255, 0))
    px, c = im.load(), (n - 1) / 2
    for y in range(n):
        for x in range(n):
            a = math.degrees(math.atan2(x - c, c - y)) % 360  # desde arriba, reloj
            if a <= tail:
                k = (a / tail) ** 1.6
            elif a <= tail + head:
                k = 1 - (a - tail) / head
            else:
                continue
            px[x, y] = (255, 255, 255, round(255 * k))
    im.save(os.path.join(OUT, "quest_sweep.tga"))


sweep()
