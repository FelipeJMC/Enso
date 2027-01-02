#!/usr/bin/env python3
"""Cursivas del chat: inclina las fuentes de Media/Fonts (OFL).

WoW no sabe inclinar una letra: hace falta un archivo aparte. Se quedan los
signos latinos y el ajuste entre letras (kern), sin instrucciones de ajuste a
píxel. Llevan otro nombre por dentro: la licencia reserva algunos.

    python3 tools/gen_cursiva.py
"""
import math, os
from fontTools.misc.transform import Transform
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.subset import Options, Subsetter
from fontTools.ttLib import TTFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Media", "Fonts")
OUT = os.path.join(ROOT, "Cursiva")
ANGLE = 11
FONTS = {  # clave de HUI.FONTS: normal, negrita
    "CHAKRA": ("ChakraPetch-Medium", "ChakraPetch-SemiBold"),
    "RAJDHANI": ("Rajdhani-SemiBold", "Rajdhani-Bold"),
    "FIRA": ("FiraSansCondensed-Medium", "FiraSansCondensed-SemiBold"),
    "ARCHIVO": ("ArchivoNarrow-Bold", None),
    "OPENSANS": ("OpenSans-CondensedRegular", "OpenSans-CondensedBold"),
    "FIRAMONO": ("FiraMono-Medium", None),
    "OSWALD": ("Oswald-Medium", "Oswald-SemiBold"),
    "BARLOW": ("BarlowCondensed-Medium", "BarlowCondensed-SemiBold"),
    "SAIRA": ("SairaCondensed-Medium", "SairaCondensed-SemiBold"),
    "SHARETECH": ("ShareTechMono-Regular", None),
    "NUNITO": ("Nunito-Bold", "Nunito-ExtraBold"),
}
LATIN = list(range(0x20, 0x250)) + list(range(0x1E00, 0x1F00)) + list(range(0x2010, 0x2070)) + \
    [0x20AC, 0x2122, 0x2190, 0x2191, 0x2192, 0x2193, 0x2212, 0x2026, 0x25CF, 0x2022]


def slant(src, dst, name):
    f = TTFont(src)
    o = Options()
    o.hinting, o.layout_features, o.notdef_outline, o.name_IDs = False, ["kern", "mark", "ccmp"], True, ["*"]
    s = Subsetter(o)
    s.populate(unicodes=[u for u in LATIN if u in f.getBestCmap()])
    s.subset(f)
    tan = math.tan(math.radians(ANGLE))
    mid = f["head"].unitsPerEm * 0.25  # se inclina desde media x: no se corre a la derecha
    t = Transform(1, 0, tan, 1, -tan * mid, 0)
    gs = f.getGlyphSet()
    new = {}
    for g in f.getGlyphOrder():
        rec, pen = DecomposingRecordingPen(gs), TTGlyphPen(None)
        gs[g].draw(rec)
        rec.replay(TransformPen(pen, t))
        new[g] = pen.glyph()
    for g, gl in new.items():
        f["glyf"][g] = gl
        gl.recalcBounds(f["glyf"])
        adv = f["hmtx"][g][0]
        f["hmtx"][g] = (adv, getattr(gl, "xMin", 0) if gl.numberOfContours else 0)
    f["post"].italicAngle = -ANGLE
    f["head"].macStyle |= 2
    f["OS/2"].fsSelection = (f["OS/2"].fsSelection & ~0x40) | 1
    for r in list(f["name"].names):
        if r.nameID in (1, 3, 4, 6, 16, 17, 21, 22, 7):
            f["name"].removeNames(nameID=r.nameID)
    for i, v in ((1, name), (2, "Italic"), (3, name), (4, name), (6, name.replace(" ", ""))):
        f["name"].setName(v, i, 3, 1, 0x409)
    f.save(dst)


os.makedirs(OUT, exist_ok=True)
n = 0
for key, pair in FONTS.items():
    for suffix, base in zip("rb", pair):
        if base:
            n += 1
            slant(os.path.join(ROOT, base + ".ttf"), os.path.join(OUT, f"{key.lower()}_{suffix}.ttf"), f"Enso Cursiva {n:02d}")
with open(os.path.join(OUT, "LICENCIA.txt"), "w", encoding="utf-8") as h:
    h.write("Cursivas generadas inclinando las fuentes de la carpeta de arriba (tools/gen_cursiva.py).\n"
            "Cada una conserva los derechos y la licencia SIL Open Font License 1.1 de su fuente original:\n"
            "los textos *OFL.txt de Media/Fonts.\n\n"
            "Slanted versions of the fonts in the parent folder. Each one keeps the copyright and the\n"
            "SIL Open Font License 1.1 of its original: see the *OFL.txt files in Media/Fonts.\n")
