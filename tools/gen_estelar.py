#!/usr/bin/env python3
# HardwareUI · texturas del estilo ESTELAR (arte propio, 2026-12-10)
#   cham_fill / cham_edge        paneles: esquinas arriba-izq. y abajo-der.
#                                cortadas en diagonal (64×64, corte 16)
#   cham_s_fill / cham_s_edge    controles: corte pequeño (32×32, corte 8)
#   Estelar/arc_<rango>.tga      aro metálico del retrato de UF-2 según la
#                                clasificación (256×256, ya coloreado):
#                                elite = oro · rare = plata · rareelite =
#                                plata con filo y sello de oro (jefes = elite)
# Convención de los adornos (como blasones y dragones): 80 unidades = medio
# retrato; la textura mide 128 de semilado (en el juego: ORN_H = 128). El arco
# va en la mitad DERECHA (UF-2); UF-1 lo usa en espejo.
import math
import os
import numpy as np
from PIL import Image

BASE = os.path.join(os.path.dirname(__file__), "..", "Media", "Textures")
SS = 8

def grid(w, h, ss=SS):
    y, x = np.mgrid[0:h * ss, 0:w * ss].astype(np.float64)
    return (x + 0.5) / ss, (y + 0.5) / ss

def down(a, w, h, ss=SS):
    return a.astype(np.float64).reshape(h, ss, w, ss).mean(axis=(1, 3))

def cham_alpha(w, h, c, inset=0.0):
    x, y = grid(w, h)
    x0, y0, x1, y1 = inset, inset, w - inset, h - inset
    k = c + inset * math.sqrt(2) - inset * 2  # corte medido desde el borde exterior
    inside = (x >= x0) & (x <= x1) & (y >= y0) & (y <= y1)
    inside &= (x + y) >= c + inset * math.sqrt(2)                 # arriba-izquierda
    inside &= ((w - x) + (h - y)) >= c + inset * math.sqrt(2)     # abajo-derecha
    return down(inside, w, h)

def save_alpha(a, name):
    h, w = a.shape
    img = np.zeros((h, w, 4), np.uint8)
    img[..., :3] = 255
    img[..., 3] = np.clip(a * 255 + 0.5, 0, 255).astype(np.uint8)
    p = os.path.join(BASE, name)
    Image.fromarray(img, "RGBA").save(p)
    print("ok", p)

def fill_edge(size, c, prefix, line=1.4):
    outer = cham_alpha(size, size, c)
    save_alpha(outer, prefix + "_fill.tga")
    inner = cham_alpha(size, size, c, inset=line)
    save_alpha(np.clip(outer - inner, 0, 1), prefix + "_edge.tga")

fill_edge(64, 11, "cham")
fill_edge(32, 5, "cham_s")

# Máscaras de barra (no se cortan en 9: se estiran a lo largo, así que el
# corte va en proporción a la altura): _r = arriba-izq. y abajo-der. cortadas
# (UF-1) · _l = arriba-der. y abajo-izq. (UF-2, en espejo)
def bar_mask(name, mirror):
    w, h, c = 256, 32, 12
    x, y = grid(w, h)
    if mirror:
        x = w - x
    inside = ((x + y) >= c) & (((w - x) + (h - y)) >= c)
    save_alpha(down(inside, w, h), name)

bar_mask("cham_bar_r.tga", False)
bar_mask("cham_bar_l.tga", True)

# ---------------------------------------------------------------------------
# Aros por clasificación
# ---------------------------------------------------------------------------
GOLD = [(253, 233, 166), (224, 171, 62), (138, 92, 16)]
SILV = [(244, 247, 250), (180, 191, 204), (90, 100, 112)]
INK = (24, 16, 6)
S, SA = 256, 4
x, y = grid(S, S, SA)
cx = cy = S / 2
dx, dy = x - cx, y - cy
R = np.hypot(dx, dy)
TH = (np.degrees(np.arctan2(dx, -dy)) + 360) % 360  # 0 = arriba, sentido horario

def metal(m, t):
    # claro → medio → oscuro → medio → claro a lo largo del arco
    stops = [0, 0.3, 0.55, 0.8, 1.0]
    cols = [m[0], m[1], m[2], m[1], m[0]]
    out = np.zeros(t.shape + (3,))
    for i in range(3):
        out[..., i] = np.interp(t, stops, [c[i] for c in cols])
    return out

def band(r0, r1, a0, a1):
    return (R >= r0) & (R <= r1) & (TH >= a0) & (TH <= a1)

def arc_layer(m, r0, r1, a0, a1):
    t = np.clip((TH - a0) / (a1 - a0), 0, 1)
    rgb = metal(m, t)
    # bisel: filo exterior más claro, interior algo más oscuro
    rn = np.clip((R - r0) / max(r1 - r0, 1e-6), 0, 1)
    rgb = rgb * (0.86 + 0.24 * rn)[..., None]
    rim = band(r0 - 1.2, r1 + 1.2, a0 - 0.8, a1 + 0.8)
    body = band(r0, r1, a0, a1)
    return rgb, body, rim

def medal(m, mx, my, rad):
    d = np.hypot(x - mx, y - my)
    lx, ly = mx - rad * 0.3, my - rad * 0.35
    g = np.clip(np.hypot(x - lx, y - ly) / (rad * 1.5), 0, 1)
    rgb = np.zeros(x.shape + (3,))
    for i in range(3):
        rgb[..., i] = np.interp(g, [0, 0.55, 1], [m[0][i], m[1][i], m[2][i]])
    body = d <= rad
    rim = d <= rad + 1.4
    # tres chevrones apilados (oscuros)
    u, v = (x - mx) / rad, (y - my) / rad
    chev = np.zeros(x.shape, bool)
    for off in (-0.38, 0.02, 0.42):
        yy = v - off
        chev |= (np.abs(yy + np.abs(u) * 0.55) <= 0.085) & (np.abs(u) <= 0.55)
    return rgb, body, rim, chev & body

def compose(layers):
    rgb = np.zeros(x.shape + (3,))
    a = np.zeros(x.shape)
    for col, mask in layers:
        mk = mask.astype(np.float64)
        c = np.broadcast_to(np.asarray(col, np.float64), x.shape + (3,)) if not hasattr(col, "shape") else col
        rgb = rgb * (1 - mk[..., None]) + c * mk[..., None]
        a = np.maximum(a, mk)
    rgb_d = down_rgb(rgb * a[..., None])
    a_d = down(a, S, S, SA)
    out = np.zeros((S, S, 4), np.uint8)
    safe = np.where(a_d > 0, a_d, 1)
    out[..., :3] = np.clip(rgb_d / safe[..., None] + 0.5, 0, 255).astype(np.uint8)
    out[..., 3] = np.clip(a_d * 255 + 0.5, 0, 255).astype(np.uint8)
    return out

def down_rgb(rgb):
    return rgb.reshape(S, SA, S, SA, 3).mean(axis=(1, 3))

def arc_tex(name, thick, thin, med):
    layers = []
    # arco fino exterior (escalón), luego el grueso, luego el sello
    rgb2, body2, rim2 = arc_layer(thin, 99, 104, 55, 155)
    layers += [(INK, rim2), (rgb2, body2)]
    rgb1, body1, rim1 = arc_layer(thick, 83, 96, 20, 190)
    layers += [(INK, rim1), (rgb1, body1)]
    mx = cx + 94 * math.sin(math.radians(135))
    my = cy - 94 * math.cos(math.radians(135))
    rgbm, bodym, rimm, chev = medal(med, mx, my, 17)
    layers += [(INK, rimm), (rgbm, bodym), (INK, chev)]
    out = compose(layers)
    d = os.path.join(BASE, "Estelar")
    os.makedirs(d, exist_ok=True)
    p = os.path.join(d, name)
    Image.fromarray(out, "RGBA").save(p)
    print("ok", p)

arc_tex("arc_elite.tga", GOLD, GOLD, GOLD)
arc_tex("arc_rare.tga", SILV, SILV, SILV)
arc_tex("arc_rareelite.tga", SILV, GOLD, GOLD)
