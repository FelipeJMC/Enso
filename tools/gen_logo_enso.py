"""Logo de Ensō (2026-12-23): ensō de una pincelada que se adelgaza, con un
hueco arriba a la derecha y un punto dentro del hueco (el «lanzamiento» del
círculo central). Arte propio.

Uso:
  python3 tools/gen_logo_enso.py svg   -> imprime los paths SVG (viewBox 0 0 100 100)
  python3 tools/gen_logo_enso.py tga   -> escribe Media/logo_base.tga, logo_acc.tga, logo_icon.tga
  python3 tools/gen_logo_enso.py banner -> escribe docs/logo.png (cabecera del README, 1000×300)

Capas del juego (HUI:CreateLogo):
  logo_acc  = el trazo, en blanco: se tiñe con el color de acento
  logo_base = el punto, en blanco (sin teñir)
  logo_icon = icono del TOC a todo color (disco oscuro, trazo cian, punto blanco)
"""
import math
import os
import sys

CX = CY = 50.0
R = 35.0          # radio del centro del trazo
W_MAX = 15.0      # grosor al empezar
W_MIN = 3.2       # grosor al terminar
A0 = 52.0         # ángulo de inicio (grados, matemático, y hacia arriba)
SWEEP = 312.0     # recorrido en sentido antihorario
DOT_A = 22.0      # el punto, en el centro del hueco
DOT_R = 5.6
N = 64


def width(t):
    # pincelada: se carga al principio y se seca hacia el final
    return W_MIN + (W_MAX - W_MIN) * (1 - t) ** 1.15


def pt(a_deg, r):
    a = math.radians(a_deg)
    return CX + r * math.cos(a), CY - r * math.sin(a)


def outline():
    outer, inner = [], []
    for i in range(N + 1):
        t = i / N
        a = A0 + SWEEP * t
        w = width(t)
        outer.append(pt(a, R + w / 2))
        inner.append(pt(a, R - w / 2))
    # remates redondos: el final avanza (de fuera hacia dentro por delante),
    # el principio cierra por detrás (de dentro hacia fuera)
    def cap(t, start):
        a = A0 + SWEEP * t
        w = width(t)
        cx, cy = R * math.cos(math.radians(a)), R * math.sin(math.radians(a))
        pts = []
        for k in range(1, 12):
            ang = math.radians(a + (180 if start else 0) + 180 * k / 12)
            pts.append((CX + cx + w / 2 * math.cos(ang), CY - (cy + w / 2 * math.sin(ang))))
        return pts
    end_cap = cap(1.0, False)
    start_cap = cap(0.0, True)
    return outer + end_cap + inner[::-1] + start_cap


def svg_path(pts):
    s = "M" + " L".join(f"{x:.1f} {y:.1f}" for x, y in pts) + " Z"
    return s


def dot():
    return pt(DOT_A, R), DOT_R


def render(size=128, ss=4, ring=(255, 255, 255, 255), dotc=None, bg=None):
    from PIL import Image, ImageDraw
    S = size * ss
    k = S / 100.0
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    if bg:
        d.ellipse([2 * k, 2 * k, 98 * k, 98 * k], fill=bg)
    if ring:
        d.polygon([(x * k, y * k) for x, y in outline()], fill=ring)
    if dotc:
        (x, y), r = dot()
        d.ellipse([(x - r) * k, (y - r) * k, (x + r) * k, (y + r) * k], fill=dotc)
    return im.resize((size, size), Image.LANCZOS)


def banner(path, fonts, W=1000, H=300):
    from PIL import Image, ImageDraw, ImageFont
    ss = 2
    im = Image.new("RGBA", (W * ss, H * ss), (15, 19, 23, 255))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, W * ss - 1, H * ss - 1], outline=(42, 50, 58, 255), width=2 * ss)
    d.rectangle([0, (H - 6) * ss, W * ss, H * ss], fill=(63, 208, 224, 255))
    logo = render(size=220 * ss, ss=2, ring=(63, 208, 224, 255), dotc=(255, 255, 255, 255))
    im.alpha_composite(logo, (40 * ss, 36 * ss))
    big = ImageFont.truetype(os.path.join(fonts, "BarlowCondensed-SemiBold.ttf"), 132 * ss)
    small = ImageFont.truetype(os.path.join(fonts, "BarlowCondensed-Medium.ttf"), 30 * ss)
    d.text((300 * ss, 50 * ss), "Ensō", font=big, fill=(232, 237, 242, 255))
    d.text((304 * ss, 200 * ss), "WORLD OF WARCRAFT  ·  RETAIL + FOREVER", font=small, fill=(143, 154, 165, 255))
    im.resize((W, H), Image.LANCZOS).convert("RGB").save(path)


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "svg"
    if mode == "svg":
        (x, y), r = dot()
        print(svg_path(outline()))
        print(f"dot cx={x:.1f} cy={y:.1f} r={r}")
        return
    here = os.path.dirname(os.path.abspath(__file__))
    if mode == "banner":
        banner(os.path.join(here, "..", "docs", "logo.png"), os.path.join(here, "..", "Media", "Fonts"))
        print("ok")
        return
    media = os.path.join(here, "..", "Media")
    render(ring=(255, 255, 255, 255)).save(os.path.join(media, "logo_acc.tga"))
    render(ring=None, dotc=(255, 255, 255, 255)).save(os.path.join(media, "logo_base.tga"))
    render(ring=(63, 208, 224, 255), dotc=(255, 255, 255, 255), bg=(15, 19, 23, 255)).save(
        os.path.join(media, "logo_icon.tga"))
    print("ok")


if __name__ == "__main__":
    main()
