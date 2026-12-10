#!/usr/bin/env python3
# HardwareUI · texturas de ALEGRE v2 (arte propio, 2026-12-10)
#   Alegre/tag.tga          etiqueta de cabecera: cápsula blanca con brillo
#                           arriba y labio abajo (se tiñe con el color de la
#                           familia del panel) · 64×32, corte 16
#   Alegre/bubble.tga       círculo blanco (fondo del icono de la etiqueta)
#   Alegre/g_<nombre>.tga   glifos blancos de trazo grueso (64×64, se tiñen)
#   Alegre/key_<nombre>.tga teclas de CX-1 ya pintadas («caramelos», 128×128)
# Los glifos se dibujan como SVG propio y se pasan a imagen con rsvg-convert.
import os
import subprocess
import tempfile
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Media", "Textures", "Alegre")
os.makedirs(ROOT, exist_ok=True)
SS = 8

G = {
 "mount":  '<path d="M6 4v7a6 6 0 0 0 12 0V4"/><path d="M6 8h2M16 8h2M6 12h2M16 12h2"/>',
 "hearth": '<path d="M4 11l8-7 8 7"/><path d="M6 10v10h12V10"/><path d="M10 20v-5h4v5"/>',
 "map":    '<path d="M3 6l6-2 6 2 6-2v14l-6 2-6-2-6 2z"/><path d="M9 4v14M15 6v14"/>',
 "bags":   '<path d="M5 10a7 7 0 0 1 14 0v8a3 3 0 0 1-3 3H8a3 3 0 0 1-3-3z"/><path d="M9 8V6a3 3 0 0 1 6 0v2"/><path d="M9 15h6"/>',
 "hub":    '<path d="M4 7h9M19 7h1M4 17h3M13 17h7"/><circle cx="16" cy="7" r="2.6"/><circle cx="10" cy="17" r="2.6"/>',
 "drawer": '<path d="M3 9h18v11H3z"/><path d="M3 9l2.5-5h13L21 9"/><path d="M9.5 13h5"/>',
 "move":   '<path d="M12 3v18M3 12h18"/><path d="M9 6l3-3 3 3M9 18l3 3 3-3M6 9l-3 3 3 3M18 9l3 3-3 3"/>',
 "cal":    '<rect x="4" y="5.5" width="16" height="15" rx="3"/><path d="M4 10.5h16M8.5 3v4.5M15.5 3v4.5"/><circle cx="12" cy="15.5" r="1.3" fill="#fff"/>',
 "apps":   '<rect x="4" y="4" width="6.5" height="6.5" rx="2"/><rect x="13.5" y="4" width="6.5" height="6.5" rx="2"/><rect x="4" y="13.5" width="6.5" height="6.5" rx="2"/><rect x="13.5" y="13.5" width="6.5" height="6.5" rx="2"/>',
 "click":  '<rect x="6" y="3" width="12" height="18" rx="6"/><path d="M12 3v6M6 10h12"/>',
 "star":   '<path d="M12 3l2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1L3.2 9.5l6.1-.9z"/>',
 "coin":   '<circle cx="12" cy="12" r="8"/><path d="M12 8v8M9.5 10.5h5"/>',
 "chat":   '<path d="M4 6a3 3 0 0 1 3-3h10a3 3 0 0 1 3 3v7a3 3 0 0 1-3 3h-6l-5 4v-4a3 3 0 0 1-2-3z"/>',
 "sword":  '<path d="M14 4h6v6L9 21l-3-3z"/><path d="M5 14l5 5M3 21l3-3"/>',
 "heart":  '<path d="M12 20s-8-4.6-8-10.2A4.4 4.4 0 0 1 12 7a4.4 4.4 0 0 1 8 2.8C20 15.4 12 20 12 20z"/>',
 "user":   '<circle cx="12" cy="8" r="4"/><path d="M4 21a8 8 0 0 1 16 0"/>',
 "users":  '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20a6.5 6.5 0 0 1 13 0"/><path d="M16 4.6a3.5 3.5 0 0 1 0 6.8M18 14a6.5 6.5 0 0 1 3.5 6"/>',
 "shield": '<path d="M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z"/>',
 "gem":    '<path d="M6 4h12l3 5-9 11L3 9z"/><path d="M3 9h18M9 4l3 16 3-16"/>',
 "trophy": '<path d="M7 4h10v5a5 5 0 0 1-10 0z"/><path d="M7 6H4a3 3 0 0 0 3 4M17 6h3a3 3 0 0 1-3 4M12 14v4M8 21h8"/>',
 "spark":  '<path d="M12 3c.8 4.6 2.4 6.2 7 7-4.6.8-6.2 2.4-7 7-.8-4.6-2.4-6.2-7-7 4.6-.8 6.2-2.4 7-7z"/>',
 "wing":   '<path d="M3 17c4-1 7-4 9-10 1 5 4 8 9 10-4 1-7 1-9 3-2-2-5-2-9-3z"/>',
 "flag":   '<path d="M5 21V4M5 4h11l-2 4 2 4H5"/>',
 "scroll": '<path d="M7 4h11a2 2 0 0 1 2 2v1h-4M7 4a2 2 0 0 0-2 2v12a2 2 0 0 0 2 2h10"/><path d="M16 7v11a2 2 0 0 0 4 0v-1M9 9h4M9 13h4"/>',
 "clock":  '<circle cx="12" cy="12" r="8.5"/><path d="M12 7.5V12l3 2"/>',
 "bolt":   '<path d="M13 3L5 14h6l-1 7 8-11h-6z"/>',
 "lock":   '<rect x="5" y="10" width="14" height="10" rx="3"/><path d="M8 10V7a4 4 0 0 1 8 0v3"/>',
 "hammer": '<path d="M14 4l6 6-3 3-6-6z"/><path d="M11 10L4 17a2 2 0 0 0 3 3l7-7"/>',
 "eye":    '<path d="M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12z"/><circle cx="12" cy="12" r="3"/>',
 "mail":   '<rect x="3" y="5" width="18" height="14" rx="3"/><path d="M4 7l8 6 8-6"/>',
 "bell":   '<path d="M6 16V11a6 6 0 0 1 12 0v5l2 2H4z"/><path d="M10 21h4"/>',
 "paw":    '<circle cx="7" cy="9" r="2"/><circle cx="17" cy="9" r="2"/><circle cx="10" cy="5.5" r="1.8"/><circle cx="14" cy="5.5" r="1.8"/><path d="M8 17a4 4 0 0 1 8 0 2.5 2.5 0 0 1-4 2 2.5 2.5 0 0 1-4-2z"/>',
 "target": '<circle cx="12" cy="12" r="8"/><circle cx="12" cy="12" r="3.5"/>',
 "copy":   '<rect x="8" y="8" width="12" height="12" rx="3"/><path d="M16 8V6a2 2 0 0 0-2-2H6a2 2 0 0 0-2 2v8a2 2 0 0 0 2 2h2"/>',
}

# Teclas de CX-1: color de arriba y de abajo
KEYS = {
 "mount": ("#7fd0ff", "#2f86e0"), "hearth": ("#ffd970", "#e8a21c"), "map": ("#86f0a8", "#25a24b"),
 "bags": ("#ffb877", "#e8701c"), "hub": ("#a48cff", "#6d54e0"), "drawer": ("#ff9ad6", "#e0479f"),
 "move": ("#7fe8e0", "#1fa89e"), "cal": ("#ff9a8a", "#e8473f"), "apps": ("#c6a8ff", "#8a4ae0"),
 "click": ("#ffe27a", "#d9a40f"),
}


def glyph(name, px, sw=2.8):
    svg = ('<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" '
           f'stroke="#fff" stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round">{G[name]}</svg>')
    with tempfile.TemporaryDirectory() as d:
        s, p = os.path.join(d, "g.svg"), os.path.join(d, "g.png")
        open(s, "w").write(svg)
        subprocess.run(["rsvg-convert", "-w", str(px), "-h", str(px), s, "-o", p], check=True)
        return Image.open(p).convert("RGBA")


def rrect_alpha(w, h, r):
    W, H = w * SS, h * SS
    y, x = np.mgrid[0:H, 0:W].astype(np.float64)
    x = (x + 0.5) / SS
    y = (y + 0.5) / SS
    cx = np.clip(x, r, w - r)
    cy = np.clip(y, r, h - r)
    inside = np.hypot(x - cx, y - cy) <= r
    return inside.astype(np.float64).reshape(h, SS, w, SS).mean(axis=(1, 3))


def hex2(c):
    return np.array([int(c[i:i + 2], 16) for i in (1, 3, 5)], np.float64)


def save(img, name):
    p = os.path.join(ROOT, name)
    img.save(p)
    print("ok", os.path.relpath(p))


def shaded(w, h, r, top, bottom, lip):
    """Cápsula/losa con degradado vertical, brillo arriba y labio oscuro abajo."""
    a = rrect_alpha(w, h, r)
    t = np.linspace(0, 1, h)[:, None]
    col = top[None, None, :] * (1 - t[..., None]) + bottom[None, None, :] * t[..., None]
    col = np.broadcast_to(col, (h, w, 3)).copy()
    # brillo arriba (franja interior) y labio abajo
    hi = np.exp(-((t - 0.10) / 0.06) ** 2)[..., None] * 0.30
    col = col + (255 - col) * hi
    lo = (t > 1 - lip)[..., None] * 0.22
    col = col * (1 - lo)
    img = np.dstack([np.clip(col, 0, 255), a * 255]).astype(np.uint8)
    return Image.fromarray(img, "RGBA")


if __name__ == "__main__":
    # Etiqueta (blanca: se tiñe). Gris claro arriba → algo más oscuro abajo
    save(shaded(64, 32, 16, np.array([255.0, 255, 255]), np.array([206.0, 206, 206]), 0.12), "tag.tga")

    # Burbuja del icono
    b = rrect_alpha(64, 64, 32)
    save(Image.fromarray(np.dstack([np.full((64, 64, 3), 255, np.uint8), (b * 255).astype(np.uint8)]), "RGBA"), "bubble.tga")

    # Glifos
    for n in G:
        save(glyph(n, 64), "g_" + n + ".tga")

    # Teclas «caramelo»
    for n, (c1, c2) in KEYS.items():
        tile = shaded(128, 128, 38, hex2(c1), hex2(c2), 0.09)
        g = glyph(n, 66, 3.0)
        tile.alpha_composite(g, (31, 29))
        save(tile, "key_" + n + ".tga")

    # Barra recta de ALEGRE v2 (máscara): esquinas apenas redondeadas · 256×32
    r = rrect_alpha(256, 32, 5)
    save(Image.fromarray(np.dstack([np.full((32, 256, 3), 255, np.uint8), (r * 255).astype(np.uint8)]), "RGBA"), "rbar.tga")
