#!/usr/bin/env python3
"""ALEGRE · burbujas de rol de grupo y banda (arte propio).

Escribe en Media/Textures/Alegre/ (64x64, ya con color, no se tiñen):
  role_tank.tga  escudo en burbuja azul
  role_heal.tga  cruz en burbuja verde (verde, no la cruz roja)
  role_dps.tga   dos espadas cruzadas en burbuja naranja
  tile.tga       rectángulo redondeado blanco (máscara y fondo de las fichas de banda)

Necesita rsvg-convert y Pillow:  python3 tools/gen_alegre_roles.py
"""
import os, subprocess, tempfile
from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "Media", "Textures", "Alegre")


def sword(bw=0.0):
    # bw > 0: versión engordada para recortar la espada de atrás donde se cruzan
    return ('<polygon points="7.08,15.08 16.28,5.88 19.8,4.2 18.12,7.72 8.92,16.92" stroke-width="%s" stroke-linejoin="round"/>'
            '<path d="M5.6 13.6 L10.4 18.4" stroke-width="%s" stroke-linecap="round"/>'
            '<path d="M8 16 L5.4 18.6" stroke-width="%s" stroke-linecap="round"/>'
            '<circle cx="4.7" cy="19.3" r="%s"/>') % (bw, 2.4 + bw, 1.9 + bw, 1.55 + bw / 2)


SWORDS = ('<defs><mask id="cut" maskUnits="userSpaceOnUse" x="0" y="0" width="24" height="24">'
          '<rect width="24" height="24" fill="#fff"/><g fill="#000" stroke="#000">%s</g></mask></defs>'
          '<g mask="url(#cut)"><g fill="#fff" stroke="#fff" transform="matrix(-1 0 0 1 24 0)">%s</g></g>'
          '<g fill="#fff" stroke="#fff">%s</g>') % (sword(1.8), sword(), sword())
SHIELD = ('<path d="M12 3 L19.5 5.8 V11.4 C19.5 15.8 16.4 19.2 12 20.8 C7.6 19.2 4.5 15.8 4.5 11.4 V5.8 Z" fill="#fff"/>'
          '<path d="M12 6.2 V17.6" stroke="%s" stroke-width="1.6" stroke-linecap="round"/>')
CROSS = ('<path d="M9.4 4 H14.6 Q15.4 4 15.4 4.8 V8.6 H19.2 Q20 8.6 20 9.4 V14.6 Q20 15.4 19.2 15.4 H15.4 V19.2 '
         'Q15.4 20 14.6 20 H9.4 Q8.6 20 8.6 19.2 V15.4 H4.8 Q4 15.4 4 14.6 V9.4 Q4 8.6 4.8 8.6 H8.6 V4.8 Q8.6 4 9.4 4 Z" fill="#fff"/>')

ROLES = {
    "role_tank": ("#3f7fe0", SHIELD % "#2a5bb0"),
    "role_heal": ("#2fa85a", CROSS),
    "role_dps": ("#e8622a", SWORDS),
}


def light(c, k=0.35):
    r, g, b = (int(c[i:i + 2], 16) for i in (1, 3, 5))
    return "#%02x%02x%02x" % tuple(int(v + (255 - v) * k) for v in (r, g, b))


def bubble_svg(col, glyph):
    return ('<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 24 24">'
            '<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="%s"/>'
            '<stop offset="1" stop-color="%s"/></linearGradient></defs>'
            '<circle cx="12" cy="12" r="11.1" fill="#0c0c12"/>'
            '<circle cx="12" cy="12" r="9.7" fill="url(#g)"/>'
            '<path d="M5.2 9.2 A7.6 7.6 0 0 1 18.8 9.2 A9 6 0 0 0 5.2 9.2 Z" fill="#fff" fill-opacity=".28"/>'
            '<g transform="translate(12 12.2) scale(0.66) translate(-12 -12)">%s</g></svg>' % (light(col), col, glyph))


def main():
    with tempfile.TemporaryDirectory() as tmp:
        for name, (col, glyph) in ROLES.items():
            svg, png = os.path.join(tmp, name + ".svg"), os.path.join(tmp, name + ".png")
            open(svg, "w").write(bubble_svg(col, glyph))
            subprocess.run(["rsvg-convert", "-w", "256", "-h", "256", "-o", png, svg], check=True)
            Image.open(png).convert("RGBA").resize((64, 64), Image.LANCZOS).save(os.path.join(OUT, name + ".tga"))
    # Ficha de banda: rectángulo redondeado (128x64, radio 18), blanco + alfa
    big = Image.new("L", (512, 256), 0)
    ImageDraw.Draw(big).rounded_rectangle((2, 2, 509, 253), radius=72, fill=255)
    a = big.resize((128, 64), Image.LANCZOS)
    im = Image.new("RGBA", (128, 64), (255, 255, 255, 0))
    im.putalpha(a)
    im.save(os.path.join(OUT, "tile.tga"))
    print("ok")


if __name__ == "__main__":
    main()
