#!/usr/bin/env python3
"""Que las tildes quepan en todas las letras de Media/Fonts.

El juego corta lo que sube más que el tamaño de la letra: con Oswald, la É
parecía una F. Aquí se agranda la caja de la letra que se pase (unitsPerEm) sin
tocar sus dibujos. Al cambiarla, corregir su `fit` en Style.lua y volver a hacer
las cursivas (gen_cursiva.py).

    python3 tools/ajusta_tildes.py            solo comprueba (sale con error)
    python3 tools/ajusta_tildes.py --arreglar
"""
import glob, math, os, sys
from fontTools.pens.boundsPen import BoundsPen
from fontTools.ttLib import TTFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Media", "Fonts")
SIGNOS = "ÁÉÍÓÚÜÑáéíóúüñ¿¡"
TOPE, META = 0.96, 0.95  # parte del tamaño; las que se ven bien llegan a 0.95


def alto(f):
    m, gs, top = f.getBestCmap(), f.getGlyphSet(), 0
    for s in SIGNOS:
        if ord(s) not in m:
            sys.exit(f"falta {s} en {f.reader.file.name}")
        p = BoundsPen(gs)
        gs[m[ord(s)]].draw(p)
        top = max(top, p.bounds[3])
    return top


mal = 0
for ruta in sorted(glob.glob(os.path.join(ROOT, "**", "*.ttf"), recursive=True)):
    f = TTFont(ruta)
    top, em = alto(f), f["head"].unitsPerEm
    if top / em > TOPE:
        nuevo = math.ceil(top / META / 10) * 10
        print(f"{os.path.relpath(ruta, ROOT)}: {top / em:.2f}", end="")
        if "--arreglar" in sys.argv:
            f["head"].unitsPerEm = nuevo
            f.save(ruta)
            print(f" → {top / nuevo:.2f} (fit × {nuevo / em:.2f})")
        else:
            mal += 1
            print(" se corta")
if mal:
    sys.exit(1)
print("tildes ok")
