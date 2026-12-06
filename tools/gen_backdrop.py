#!/usr/bin/env python3
# HardwareUI · genera Media/Backgrounds/space.tga (fondo del modelo de CP-1)
# Arte propio: cielo nocturno con nebulosa, estrellas y un suelo de rejilla en
# perspectiva. 512×1024 (potencia de dos), pensado para estirarse a ~3:4.
import os, numpy as np
from PIL import Image, ImageFilter

W, H = 512, 1024
rng = np.random.default_rng(1981)
HORIZON = int(H * 0.74)

y = np.linspace(0, 1, H)[:, None]
x = np.linspace(0, 1, W)[None, :]
# Cielo: azul muy oscuro arriba → azul violáceo cerca del horizonte
top, mid = np.array([4, 6, 16]), np.array([26, 30, 66])
t = np.clip(y / (HORIZON / H), 0, 1) ** 1.6
sky = top * (1 - t)[..., None] + mid * t[..., None]
sky = np.broadcast_to(sky, (H, W, 3)).astype(np.float64).copy()

# Nebulosa: ruido suave en dos tonos
def blob_noise(scale, seed):
    r = np.random.default_rng(seed).random((H // scale + 2, W // scale + 2))
    img = Image.fromarray((r * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC)
    return np.asarray(img.filter(ImageFilter.GaussianBlur(scale / 2)), dtype=np.float64) / 255
n1, n2 = blob_noise(64, 7), blob_noise(32, 11)
neb = np.clip((n1 * 0.7 + n2 * 0.3) - 0.45, 0, 1) * 2.2
band = np.exp(-((x - 0.62) * 2.2 + (y - 0.35) * 1.4) ** 2 * 3)  # franja diagonal
neb = neb * band * (y < HORIZON / H)
sky += neb[..., None] * np.array([70, 45, 120]) + (neb ** 2)[..., None] * np.array([40, 60, 110])

# Estrellas (más arriba que abajo), algunas con halo
img = Image.fromarray(np.clip(sky, 0, 255).astype(np.uint8))
stars = Image.new("L", (W, H), 0)
px = stars.load()
for _ in range(1400):
    sx, sy = rng.integers(0, W), int(rng.beta(1.2, 2.2) * HORIZON)
    b = int(rng.choice([60, 90, 130, 180, 255], p=[0.35, 0.3, 0.2, 0.1, 0.05]))
    px[sx, sy] = max(px[sx, sy], b)
glow = stars.filter(ImageFilter.GaussianBlur(1.6))
s = np.asarray(stars, dtype=np.float64)[..., None] / 255
g = np.asarray(glow, dtype=np.float64)[..., None] / 255
tint = np.array([215, 225, 255])
arr = np.asarray(img, dtype=np.float64)
arr = arr + s * tint + g * tint * 1.8

# Suelo: oscuro, con rejilla en perspectiva y brillo en el horizonte
floor_y = np.arange(HORIZON, H)
d = (floor_y - HORIZON) / (H - HORIZON)  # 0 horizonte → 1 abajo
floor = np.array([10, 12, 24])[None, None, :] * (1 - d[:, None, None] * 0.4)
floor = np.broadcast_to(floor, (len(floor_y), W, 3)).copy()
# líneas horizontales (más juntas hacia el horizonte)
for k in range(1, 14):
    yy = HORIZON + int((H - HORIZON) * (k / 13) ** 2.2)
    if yy < H:
        floor[yy - HORIZON, :, :] += np.array([40, 55, 110]) * (0.35 + 0.4 * (k / 13))
# líneas que fugan hacia el centro del horizonte
cx = W / 2
for k in range(-12, 13):
    bx = cx + k * W * 0.16
    for i, yy in enumerate(floor_y):
        dd = (yy - HORIZON) / (H - HORIZON)
        xx = int(cx + (bx - cx) * dd)
        if 0 <= xx < W:
            floor[i, xx, :] += np.array([40, 55, 110]) * (0.25 + 0.5 * dd)
arr[HORIZON:] = floor
# resplandor del horizonte
hg = np.exp(-((np.arange(H) - HORIZON) / 18.0) ** 2)[:, None, None]
arr += hg * np.array([60, 70, 140]) * 0.6
# viñeta suave
vig = 1 - 0.45 * (((x - 0.5) * 1.6) ** 2 + ((y - 0.5) * 1.1) ** 2)
arr *= np.clip(vig, 0.35, 1)[..., None]

out = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.4))
here = os.path.dirname(os.path.abspath(__file__))
dst = os.path.join(here, "..", "Media", "Backgrounds")
os.makedirs(dst, exist_ok=True)
out.save(os.path.join(dst, "space.tga"))
print("ok", out.size)
