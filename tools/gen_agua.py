#!/usr/bin/env python3
# Enso · arte del tema «agua y tinta» (arte propio, 2026-12-24)
#   Agua/wave.tga     256×32  corriente repetible en horizontal (valle + cresta a 104°)
#   Agua/glint.tga    128×32  reflejo elíptico que deriva con la ola
#   Agua/enso.tga     256×256 ensō: aro de pincel con un hueco del 10 %
#   Agua/drop.tga     32×32   gota / cuenta (punta del arco de lanzamiento, recursos)
#   Agua/ripple.tga   128×128 onda: aro suave que se escala y se apaga
#   Agua/inkedge.tga  64×64   filo claro del barrido (solo la mitad de arriba)
# TGA RGBA de 32 bits sin comprimir, alfa directo (no premultiplicado). Todo es
# blanco para teñirlo, menos el valle de wave.tga, que es negro: así
# SetVertexColor(r, g, b, a) tiñe la cresta y el valle sigue oscureciendo.
import os
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "Media", "Textures", "Agua")
SS = 4

# Valle de wave.tga respecto a la cresta (alfa 1.0): 0.16/0.46 de la intensidad
# MEDIA. Con SetVertexColor(1, 1, 1, cresta) sale SUAVE 0.105, MEDIA 0.16,
# MARCADA 0.217 (maqueta: 0.08 / 0.16 / 0.24).
TROUGH = 0.16 / 0.46

def save(a, name, rgb=255):
    h, w = a.shape
    img = np.zeros((h, w, 4), np.uint8)
    img[..., 0:3] = np.asarray(rgb)[..., None]
    img[..., 3] = np.clip(a * 255 + 0.5, 0, 255).astype(np.uint8)
    p = os.path.join(OUT, name)
    Image.fromarray(img, "RGBA").save(p)
    print("ok", p)

def grid(w, h):
    """Coordenadas (x, y) en píxeles finales de cada submuestra."""
    y, x = np.mgrid[0:h * SS, 0:w * SS].astype(np.float64)
    return (x + 0.5) / SS, (y + 0.5) / SS

def down(m):
    h, w = m.shape
    return m.reshape(h // SS, SS, w // SS, SS).mean(axis=(1, 3))

def smooth(e0, e1, v):
    t = np.clip((v - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)

# ---- wave: un valle ancho y una cresta por periodo de 256 px -----------------
def wave():
    W, H = 256, 32
    x, y = grid(W, H)
    # bandas perpendiculares a un degradado de 104° (arriba más a la derecha)
    u = (x + (y - H / 2) * np.tan(np.radians(14))) % W

    def band(c, left, right):
        d = (u - c + W / 2) % W - W / 2
        half = np.where(d < 0, left, right)
        return np.where(np.abs(d) < half, 0.5 + 0.5 * np.cos(np.pi * d / half), 0.0)

    trough = band(68, 62, 58)
    crest = band(180, 54, 30)  # sube suave y rompe más rápido
    a = down(crest + trough * TROUGH)
    # el color (sin alfa) cambia donde el alfa es 0: sin halos grises al filtrar
    # (u en el centro del píxel: promediar u daría basura en la costura)
    py, px = np.mgrid[0:H, 0:W] + 0.5
    rgb = np.where((px + (py - H / 2) * np.tan(np.radians(14))) % W < 126, 0, 255)
    save(a, "wave.tga", rgb)

# ---- glint: mancha elíptica ----------------------------------------------------
def glint():
    W, H = 128, 32
    x, y = grid(W, H)
    r = np.hypot((x - W / 2) / (W / 2 - 2), (y - H / 2) / (H / 2 - 2))
    save(down(np.clip(1 - r * r, 0, 1) ** 2), "glint.tga")

# ---- ensō: trazo de pincel en círculo -----------------------------------------
def enso():
    S = 256
    x, y = grid(S, S)
    dx, dy = x - S / 2, y - S / 2
    r = np.hypot(dx, dy)
    ang = np.degrees(np.arctan2(dx, -dy)) % 360  # 0 = arriba, horario
    START, SWEEP = 48.0, 324.0  # hueco del 10 % hacia la una
    t = ((ang - START) % 360) / SWEEP  # 0 = donde entra el pincel, 1 = la cola
    inside = t <= 1
    t = np.clip(t, 0, 1)

    # anchura: entra en punta corta y llena (9 %), carga, y se afila en la cola
    width = 16.0 - 4.0 * t
    width *= 1 - (1 - np.clip(t / 0.09, 0, 1)) ** 2
    width *= 1 - 0.80 * smooth(0.70, 1.0, t)
    mid = 117.0 + 1.3 * np.sin(t * 5.1) - 3.0 * smooth(0.75, 1.0, t)
    v = (r - mid) / (width / 2)  # -1..1 a lo ancho del trazo

    body = np.clip((1 - np.abs(v)) * (width / 2) + 0.5, 0, 1) * inside
    # pincel seco: dos vetas que abren la cola
    split = np.exp(-(((v - 0.25) / 0.16) ** 2)) + np.exp(-(((v + 0.45) / 0.11) ** 2))
    dry = 0.8 * smooth(0.58, 0.85, t) * np.clip(split, 0, 1)
    ink = body * (1 - dry) * (1 - 0.3 * smooth(0.85, 1.0, t))
    save(down(ink), "enso.tga")

# ---- gota / cuenta --------------------------------------------------------------
def drop():
    S = 32
    x, y = grid(S, S)
    d = np.hypot(x - S / 2, y - S / 2)
    body = np.clip(12.5 - d + 0.5, 0, 1)
    shade = 0.82 + 0.18 * smooth(5.0, 12.5, d)  # borde denso, centro más claro
    spot = 1 - smooth(1.5, 4.5, np.hypot(x - 12.0, y - 12.0))  # reflejo
    save(down(body * np.maximum(shade, spot)), "drop.tga")

# ---- onda -----------------------------------------------------------------------
def ripple():
    S = 128
    x, y = grid(S, S)
    d = np.hypot(x - S / 2, y - S / 2)
    ring = np.exp(-(((d - 56) / np.where(d < 56, 5.5, 2.5)) ** 2))  # cola hacia dentro
    inner = 0.3 * np.exp(-(((d - 40) / 3.0) ** 2))
    save(down((ring + inner) * (d < 63)), "ripple.tga")

# ---- filo del barrido -------------------------------------------------------------
# Como el Interface\\Cooldown\\edge de Blizzard: cuadrada, el motor la gira sobre
# su centro; por eso la luz va solo del centro al borde de arriba (con la línea
# entera saldría también por el lado contrario al barrido).
def inkedge():
    S = 64
    x, y = grid(S, S)
    d = np.abs(x - S / 2)
    line = np.maximum(np.clip(2.0 - d, 0, 1), 0.45 * np.clip(1 - d / 6, 0, 1) ** 2)
    ends = smooth(1, 6, y) * (1 - smooth(S / 2 - 4, S / 2 + 1, y))
    save(down(line * ends), "inkedge.tga")

os.makedirs(OUT, exist_ok=True)
for fn in (wave, glint, enso, drop, ripple, inkedge):
    fn()
