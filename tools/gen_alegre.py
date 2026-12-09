#!/usr/bin/env python3
# HardwareUI · texturas del estilo ALEGRE (arte propio, 2026-12-09)
#   round_fill / round_edge      paneles: esquinas de radio 14 (64×64, corte 16)
#   round_s_fill / round_s_edge  controles: radio 7 (32×32, corte 8)
#   pill.tga                     máscara de cápsula para barras (256×32)
#   ring.tga                     aro del retrato (128×128)
#   Bars/gloss.tga               barra con brillo arriba (gris: se tiñe)
import os
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "Media", "Textures")
SS = 8  # supermuestreo para bordes suaves

def rrect_alpha(w, h, r, inset=0.0):
    W, H = w * SS, h * SS
    y, x = np.mgrid[0:H, 0:W].astype(np.float64)
    x = (x + 0.5) / SS
    y = (y + 0.5) / SS
    x0, y0, x1, y1 = inset, inset, w - inset, h - inset
    rr = max(0.0, r - inset)
    cx = np.clip(x, x0 + rr, x1 - rr)
    cy = np.clip(y, y0 + rr, y1 - rr)
    d = np.hypot(x - cx, y - cy)
    inside = (x >= x0) & (x <= x1) & (y >= y0) & (y <= y1) & (d <= rr + 1e-9)
    a = inside.astype(np.float64).reshape(h, SS, w, SS).mean(axis=(1, 3))
    return a

def save(a, name, rgb=(255, 255, 255)):
    h, w = a.shape
    img = np.zeros((h, w, 4), np.uint8)
    img[..., 0], img[..., 1], img[..., 2] = rgb
    img[..., 3] = np.clip(a * 255 + 0.5, 0, 255).astype(np.uint8)
    p = os.path.join(OUT, name)
    Image.fromarray(img, "RGBA").save(p)
    print("ok", p)

def fill_edge(size, r, prefix, line=1.4):
    outer = rrect_alpha(size, size, r)
    save(outer, prefix + "_fill.tga")
    inner = rrect_alpha(size, size, r, inset=line)
    save(np.clip(outer - inner, 0, 1), prefix + "_edge.tga")

fill_edge(64, 14, "round")
fill_edge(32, 7, "round_s")

# Cápsula: extremos semicirculares (radio = alto / 2)
save(rrect_alpha(256, 32, 16), "pill.tga")

# Aro (retrato en círculo con borde de color)
S = 128
y, x = np.mgrid[0:S * SS, 0:S * SS].astype(np.float64)
d = np.hypot((x + 0.5) / SS - S / 2, (y + 0.5) / SS - S / 2)
ring = ((d <= S / 2 - 0.5) & (d >= S / 2 - 11)).astype(np.float64).reshape(S, SS, S, SS).mean(axis=(1, 3))
save(ring, "ring.tga")

# Barra con brillo: gris claro arriba, más oscuro abajo y una franja de luz
H, W = 32, 64
t = np.linspace(0, 1, H)[:, None]
v = 0.98 - 0.30 * t                       # degradado vertical
v += 0.22 * np.exp(-((t - 0.16) / 0.10) ** 2)  # franja de luz arriba
v = np.clip(v, 0, 1)
g = np.broadcast_to((v * 255).astype(np.uint8), (H, W))
img = np.dstack([g, g, g, np.full((H, W), 255, np.uint8)])
p = os.path.join(OUT, "Bars", "gloss.tga")
Image.fromarray(img, "RGBA").save(p)
print("ok", p)
