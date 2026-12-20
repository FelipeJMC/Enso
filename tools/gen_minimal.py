#!/usr/bin/env python3
# HardwareUI · texturas del estilo MINIMAL (arte propio, 2026-12-19)
#   Minimal/ring.tga    aro fino del círculo central (256×256, grosor 7 px)
#   Minimal/disc.tga    disco lleno con borde suave (128×128)
import os
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "Media", "Textures", "Minimal")
SS = 8

def save(a, name):
    h, w = a.shape
    img = np.zeros((h, w, 4), np.uint8)
    img[..., 0:3] = 255
    img[..., 3] = np.clip(a * 255 + 0.5, 0, 255).astype(np.uint8)
    p = os.path.join(OUT, name)
    Image.fromarray(img, "RGBA").save(p)
    print("ok", p)

def radial(S):
    y, x = np.mgrid[0:S * SS, 0:S * SS].astype(np.float64)
    return np.hypot((x + 0.5) / SS - S / 2, (y + 0.5) / SS - S / 2)

def down(m, S):
    return m.astype(np.float64).reshape(S, SS, S, SS).mean(axis=(1, 3))

S = 256
d = radial(S)
save(down((d <= S / 2 - 1) & (d >= S / 2 - 8), S), "ring.tga")
S = 128
d = radial(S)
save(down(d <= S / 2 - 1, S), "disc.tga")
