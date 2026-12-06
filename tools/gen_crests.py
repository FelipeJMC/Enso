#!/usr/bin/env python3
# Blasones de clase HardwareUI v2: arte propio en SVG (320x320, centro 160,160).
# Ventana del rombo (transparente) = semidiagonal 62; bisel hasta 80.
import math, os, sys

OUT = sys.argv[1] if len(sys.argv) > 1 else "out"
os.makedirs(OUT, exist_ok=True)
C = 160
INK = "#0b0d0f"

def hx(h):
    h = h.lstrip("#"); return [int(h[i:i + 2], 16) for i in (0, 2, 4)]
def mixc(h, t, k):
    a, b = hx(h), hx(t)
    return "#" + "".join("%02x" % round(a[i] + (b[i] - a[i]) * k) for i in range(3))
def lighten(h, k): return mixc(h, "#ffffff", k)
def darken(h, k): return mixc(h, "#000000", k)

MATS = {
    "steel":  ["#d4dade", "#8a949c", "#3a4148", "#1d2226"],
    "dsteel": ["#8d98a3", "#4d5862", "#252c33", "#12161a"],
    "sar":    ["#9fb4c4", "#4f6474", "#22303b", "#0f161c"],
    "gold":   ["#fff0b8", "#e8b23a", "#9a6416", "#4a2c08"],
    "silver": ["#ffffff", "#c3ccd3", "#7a858f", "#3a4249"],
    "bronze": ["#f1c08a", "#b5713a", "#6e3c17", "#33190a"],
    "bone":   ["#fbf4e2", "#d8c8a4", "#9a8664", "#4f4330"],
    "wood":   ["#c08a55", "#7b5029", "#4a2d14", "#24150a"],
    "leaf":   ["#d2f08c", "#79b53e", "#3d6e1f", "#1c3410"],
    "jade":   ["#c8f7de", "#4fc98f", "#1f7a52", "#0b3624"],
    "parch":  ["#fbf3dc", "#e3d3ab", "#b49f72", "#6e5e3e"],
    "leather":["#9a6a8e", "#5a3a5a", "#33203a", "#1a101e"],
    "cloth":  ["#6f86c4", "#3b4f8f", "#22305c", "#111a33"],
    "hood":   ["#5d636a", "#363b40", "#1f2327", "#101316"],
    "horn":   ["#8c7f86", "#4e4450", "#2a222d", "#141016"],
    "mem":    ["#7a4f86", "#4a2c57", "#2a1733", "#150b1a"],
    "teal":   ["#9be8d2", "#33937f", "#1b5246", "#0b2620"],
    "ivory":  ["#fffaf0", "#eadfc6", "#b8a785", "#6d6048"],
    "drag":   ["#e0a868", "#9a5a28", "#5a3010", "#2a1606"],
    "dsil":   ["#d8e0e8", "#8d99a6", "#4a5560", "#20262c"],
}

class Svg:
    def __init__(self):
        self.defs = {}
        self.body = []
    def mat(self, m, vertical=True):
        gid = "m_" + m + ("v" if vertical else "h")
        if gid not in self.defs:
            s = MATS[m]
            x2, y2 = ("0", "1") if vertical else ("1", "0")
            self.defs[gid] = ('<linearGradient id="%s" x1="0" y1="0" x2="%s" y2="%s">'
                              '<stop offset="0" stop-color="%s"/><stop offset=".35" stop-color="%s"/>'
                              '<stop offset=".75" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>'
                              % (gid, x2, y2, s[0], s[1], s[2], s[3]))
        return "url(#%s)" % gid
    def gemfill(self, col):
        gid = "g_" + col.lstrip("#")
        if gid not in self.defs:
            self.defs[gid] = ('<radialGradient id="%s" cx=".36" cy=".32" r=".75">'
                              '<stop offset="0" stop-color="%s"/><stop offset=".45" stop-color="%s"/>'
                              '<stop offset="1" stop-color="%s"/></radialGradient>'
                              % (gid, lighten(col, .65), col, darken(col, .6)))
        return "url(#%s)" % gid
    def add(self, s): self.body.append(s)
    def path(self, d, fill, sw=2.5, extra=""):
        self.add('<path d="%s" fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round" %s/>' % (d, fill, INK, sw, extra))
    def line(self, d, col, w, cap="round", op=1):
        self.add('<path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-linecap="%s" stroke-linejoin="round" opacity="%s"/>' % (d, col, w, cap, op))
    def beam(self, d, m, w):
        s = MATS[m]
        self.line(d, INK, w + 5)
        self.line(d, s[2], w)
        self.line(d, s[1], w * .55)
        self.line(d, s[0], max(1.2, w * .16), op=.8)
    def circle(self, x, y, r, fill, sw=2.5):
        self.add('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="%s" stroke="%s" stroke-width="%s"/>' % (x, y, r, fill, INK, sw))
    def gem(self, x, y, r, col, setting="steel"):
        self.circle(x, y, r + 3.5, self.mat(setting))
        self.circle(x, y, r, self.gemfill(col), 1.5)
        self.add('<ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" fill="#ffffff" opacity=".75"/>' % (x - r * .35, y - r * .4, r * .3, r * .2))
    def dgem(self, x, y, r, col, setting="steel"):
        s = r + 4
        self.path("M%.1f %.1f L%.1f %.1f L%.1f %.1f L%.1f %.1f Z" % (x, y - s, x + s, y, x, y + s, x - s, y), self.mat(setting))
        self.path("M%.1f %.1f L%.1f %.1f L%.1f %.1f L%.1f %.1f Z" % (x, y - r, x + r, y, x, y + r, x - r, y), self.gemfill(col), 1.5)
        self.add('<path d="M%.1f %.1f L%.1f %.1f L%.1f %.1f Z" fill="#ffffff" opacity=".55"/>' % (x, y - r + 2, x - r * .55, y - 1, x - r * .1, y - 1))
    def rivet(self, x, y, r=3.2, m="steel"):
        self.circle(x, y, r, self.mat(m), 1.5)
    def mirrored(self, fn):
        start = len(self.body)
        fn()
        part = "".join(self.body[start:])
        self.add('<g transform="translate(320 0) scale(-1 1)">%s</g>' % part)
    def save(self, name, w=320):
        clip = ('<clipPath id="win"><path clip-rule="evenodd" d="M-100 -40H%dV360H-100Z M160 98 L222 160 L160 222 L98 160 Z"/></clipPath>' % (w + 100))
        defs = clip + "".join(self.defs.values())
        svg = ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d 320" width="%d" height="320">'
               '<defs>%s</defs><g clip-path="url(#win)">%s</g></svg>' % (w, w, defs, "".join(self.body)))
        with open(os.path.join(OUT, name + ".svg"), "w") as f:
            f.write(svg)

def pol(a, r, cx=C, cy=C):
    t = math.radians(a); return (cx + math.cos(t) * r, cy + math.sin(t) * r)
def P(p): return "%.1f %.1f" % p
def polyd(pts): return "M" + " L".join(P(p) for p in pts) + " Z"

def bezel(s, m, trim=None, studs=True):
    o, i = 80, 62
    s.path("M160 %d L%d 160 L160 %d L%d 160 Z M160 %d L%d 160 L160 %d L%d 160 Z" % (C - o, C + o, C + o, C - o, C - i, C + i, C + i, C - i),
           s.mat(m), 2.5, 'fill-rule="evenodd"')
    # bisel interior (sombra) y filo de luz exterior
    s.line("M160 %d L%d 160 L160 %d L%d 160 Z" % (C - i - 4, C + i + 4, C + i + 4, C - i - 4), darken(MATS[m][2], .3), 3)
    s.line("M%d 160 L160 %d L%d 160" % (C - o + 4, C - o + 4, C + o - 4), MATS[m][0], 1.6, op=.7)
    if trim:
        s.line("M160 %d L%d 160 L160 %d L%d 160 Z" % (C - 71, C + 71, C + 71, C - 71), trim, 2)
    if studs:
        for a in (45, 135, 225, 315):
            x, y = pol(a, 50.2)
            s.rivet(x, y, 3.4)

def feather(s, base, ang, ln, w, m, rib=None, band=None):
    b = base; t = pol(ang, ln, *b); m1 = pol(ang, ln * .55, *b); n = pol(ang + 90, w, 0, 0)
    d = "M%s Q%s %s Q%s %s Z" % (P(b), P((m1[0] + n[0], m1[1] + n[1])), P(t), P((m1[0] - n[0], m1[1] - n[1])), P(b))
    s.path(d, s.mat(m), 2)
    if band:
        p0 = pol(ang, ln * .62, *b); p1 = pol(ang, ln * .74, *b)
        s.line("M%s L%s" % (P(p0), P(p1)), band, w * 1.3, cap="butt", op=.95)
    s.line("M%s L%s" % (P(b), P(pol(ang, ln * .92, *b))), rib or darken(MATS[m][2], .2), 1.4)
    for k in (.35, .55, .75):
        p = pol(ang, ln * k, *b); q = pol(ang - 25, w * .9, *p)
        s.line("M%s L%s" % (P(p), P(q)), darken(MATS[m][2], .1), .9, op=.6)

def leaf(s, base, ang, ln, w, m="leaf"):
    b = base; t = pol(ang, ln, *b); m1 = pol(ang, ln * .5, *b); n = pol(ang + 90, w, 0, 0)
    d = "M%s Q%s %s Q%s %s Z" % (P(b), P((m1[0] + n[0], m1[1] + n[1])), P(t), P((m1[0] - n[0], m1[1] - n[1])), P(b))
    s.path(d, s.mat(m), 1.8)
    s.line("M%s L%s" % (P(b), P(pol(ang, ln * .85, *b))), darken(MATS[m][2], .3), 1.2)

def tapered(s, pts_l, pts_r, m, sw=2.5):
    # contorno cerrado: borde izquierdo ida, derecho vuelta (curvas Catmull-Rom simplificadas)
    s.path(smooth(pts_l + pts_r[::-1]), s.mat(m), sw)

def smooth(pts, closed=True):
    n = len(pts); d = "M" + P(pts[0])
    rng = range(n) if closed else range(n - 1)
    for i in rng:
        p0 = pts[(i - 1) % n]; p1 = pts[i]; p2 = pts[(i + 1) % n]; p3 = pts[(i + 2) % n]
        if not closed:
            p0 = pts[max(i - 1, 0)]; p3 = pts[min(i + 2, n - 1)]
        c1 = (p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6)
        c2 = (p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6)
        d += " C%s %s %s" % (P(c1), P(c2), P(p2))
    return d + (" Z" if closed else "")

def horn(s, spine, w0, m, rings=6, w1=1.0):
    # cuerno que se afila a lo largo de una espina de puntos
    L, R = [], []
    n = len(spine)
    for i, p in enumerate(spine):
        q = spine[min(i + 1, n - 1)]; o = spine[max(i - 1, 0)]
        dx, dy = q[0] - o[0], q[1] - o[1]; l = math.hypot(dx, dy) or 1
        w = w0 * (1 - i / (n - 1)) + w1 * (i / (n - 1))
        nx, ny = -dy / l * w / 2, dx / l * w / 2
        L.append((p[0] + nx, p[1] + ny)); R.append((p[0] - nx, p[1] - ny))
    s.path(smooth(L + R[::-1]), s.mat(m), 2.5)
    for k in range(1, rings + 1):
        i = int(k * (n - 2) / (rings + 1))
        s.line("M%s L%s" % (P(L[i]), P(R[i])), darken(MATS[m][3], .2), 1.3, op=.8)
    s.line(smooth(L[:-1], closed=False), MATS[m][0], 1.3, op=.55)

def sword(s, hilt, tip, blade_m="steel", guard_m="bronze", gemc="#c8302a", bw=20):
    hx_, hy_ = hilt; dx, dy = tip[0] - hx_, tip[1] - hy_; l = math.hypot(dx, dy); ux, uy = dx / l, dy / l; nx, ny = -uy, ux
    g = (hx_ + ux * 34, hy_ + uy * 34)
    # hoja con acanaladura
    tip_b = (tip[0] - ux * bw * 1.6, tip[1] - uy * bw * 1.6)
    pts = [(g[0] + nx * bw / 2, g[1] + ny * bw / 2), (tip_b[0] + nx * bw * .42, tip_b[1] + ny * bw * .42), tip,
           (tip_b[0] - nx * bw * .42, tip_b[1] - ny * bw * .42), (g[0] - nx * bw / 2, g[1] - ny * bw / 2)]
    s.path(polyd(pts), s.mat(blade_m, False))
    s.line("M%s L%s" % (P(g), P(tip_b)), darken(MATS[blade_m][2], .2), 3)
    s.line("M%s L%s" % (P((g[0] + nx * bw * .3, g[1] + ny * bw * .3)), P((tip_b[0] + nx * bw * .25, tip_b[1] + ny * bw * .25))), MATS[blade_m][0], 1.4, op=.8)
    # empuñadura con vendas
    s.beam("M%s L%s" % (P(hilt), P(g)), "leather", 8)
    for k in (.25, .5, .75):
        p = (hx_ + ux * 34 * k, hy_ + uy * 34 * k)
        s.line("M%s L%s" % (P((p[0] + nx * 5, p[1] + ny * 5)), P((p[0] - nx * 5 + ux * 3, p[1] - ny * 5 + uy * 3))), INK, 1.2)
    # guarda curvada
    a = (g[0] + nx * 34 - ux * 8, g[1] + ny * 34 - uy * 8); b = (g[0] - nx * 34 - ux * 8, g[1] - ny * 34 - uy * 8)
    s.beam("M%s Q%s %s" % (P(a), P((g[0] + ux * 6, g[1] + uy * 6)), P(b)), guard_m, 9)
    s.circle(a[0], a[1], 5, s.mat(guard_m), 2); s.circle(b[0], b[1], 5, s.mat(guard_m), 2)
    s.gem(g[0], g[1], 4.5, gemc, guard_m)
    s.gem(hilt[0] - ux * 7, hilt[1] - uy * 7, 5, gemc, guard_m)

def chain(s, p0, p1, links, m="steel"):
    for k in range(links):
        t = (k + .5) / links
        x = p0[0] + (p1[0] - p0[0]) * t; y = p0[1] + (p1[1] - p0[1]) * t
        ang = math.degrees(math.atan2(p1[1] - p0[1], p1[0] - p0[0]))
        L = math.hypot(p1[0] - p0[0], p1[1] - p0[1]) / links
        if k % 2 == 0:
            s.add('<ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="5.5" transform="rotate(%.1f %.1f %.1f)" fill="none" stroke="%s" stroke-width="7"/>' % (x, y, L * .62, ang, x, y, INK))
            s.add('<ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="5.5" transform="rotate(%.1f %.1f %.1f)" fill="none" stroke="%s" stroke-width="3.5"/>' % (x, y, L * .62, ang, x, y, MATS[m][1]))
        else:
            s.add('<path d="M%s L%s" stroke="%s" stroke-width="7" stroke-linecap="round"/>' % (P(pol(ang, -L * .55, x, y)), P(pol(ang, L * .55, x, y)), INK))
            s.add('<path d="M%s L%s" stroke="%s" stroke-width="3" stroke-linecap="round"/>' % (P(pol(ang, -L * .55, x, y)), P(pol(ang, L * .55, x, y)), MATS[m][0]))

def rays(s, a0, a1, step, r0, r1, r1b, w, m):
    k = 0; a = a0
    while a <= a1 + .01:
        r = r1 if k % 2 == 0 else r1b; ww = w if k % 2 == 0 else w * .7
        b1 = pol(a + 90, ww / 2, *pol(a, r0)); b2 = pol(a - 90, ww / 2, *pol(a, r0))
        s.path(polyd([b1, pol(a, r), b2]), s.mat(m, False), 2)
        s.line("M%s L%s" % (P(pol(a, r0)), P(pol(a, r - 6))), MATS[m][0], 1.2, op=.7)
        a += step; k += 1

def rune(s, x, y, col, k=0, sc=1.0):
    g = [
        "M0 -9 L0 9 M0 -9 L6 -3 M0 0 L6 6",
        "M-5 -9 L-5 9 M-5 -2 L5 -9 M-5 -2 L5 9",
        "M0 -9 L0 9 M-6 -4 L6 4 M6 -4 L-6 4",
        "M-5 9 L-5 -9 L5 -2 L-5 4",
    ][k % 4]
    s.add('<path d="%s" transform="translate(%.1f %.1f) scale(%.2f)" fill="none" stroke="%s" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round"/>' % (g, x, y, sc, INK))
    s.add('<path d="%s" transform="translate(%.1f %.1f) scale(%.2f)" fill="none" stroke="%s" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/>' % (g, x, y, sc, col))

# ---------------------------------------------------------------- clases
def WARRIOR(s):
    sword(s, (64, 256), (282, 38))
    sword(s, (256, 256), (38, 38))
    def spaulder():
        for i, (y0, w, ins) in enumerate(((118, 66, 0), (142, 60, 6), (166, 52, 12))):
            d = "M%d %d Q%d %d %d %d Q%d %d %d %d Z" % (92 - ins, y0, 92 - w, y0 - 14, 92 - w - 8, y0 + 18, 92 - w + 2, y0 + 34, 96 - ins, y0 + 30)
            s.path(d, s.mat("bronze"))
            s.line("M%d %d Q%d %d %d %d" % (92 - ins - 4, y0 + 5, 92 - w + 6, y0 - 4, 92 - w - 2, y0 + 16), MATS["bronze"][0], 1.6, op=.8)
            s.rivet(92 - w + 8, y0 + 12)
    s.mirrored(spaulder)
    # cresta superior
    s.path("M134 94 L148 38 L160 18 L172 38 L186 94 Z", s.mat("bronze"))
    s.line("M160 26 L160 88", MATS["bronze"][3], 2)
    s.gem(160, 62, 6, "#c8302a", "bronze")
    # cadena y escudo colgante
    chain(s, (160, 236), (160, 282), 4)
    s.path("M134 280 L186 280 L186 298 Q186 316 160 322 Q134 316 134 298 Z", s.mat("steel"))
    s.path("M154 282 L166 282 L166 318 L160 320 L154 318 Z", "#a8322a", 1.5)
    bezel(s, "dsteel", trim=MATS["bronze"][1])

def HUNTER(s):
    # flecha vertical
    s.beam("M160 34 L160 300", "wood", 6)
    s.path("M160 0 L176 30 L168 30 L168 44 L152 44 L152 30 L144 30 Z", s.mat("steel", False))
    s.line("M160 6 L160 40", MATS["steel"][3], 1.6)
    for side in (-1, 1):
        for k in range(3):
            y = 262 + k * 16
            s.path("M%d %d L%d %d L%d %d L%d %d Z" % (160 + side * 3, y, 160 + side * 22, y + 10, 160 + side * 22, y + 26, 160 + side * 3, y + 16),
                   s.mat("parch" if k % 2 else "bronze"), 1.8)
    def antler():
        s.beam("M140 100 C 120 70, 96 50, 66 18", "bone", 11)
        s.beam("M118 70 C 100 64, 82 70, 64 86", "bone", 7)
        s.beam("M100 52 C 94 36, 98 22, 108 8", "bone", 7)
        s.beam("M84 36 C 70 30, 54 36, 40 50", "bone", 6)
        s.beam("M106 60 C 92 52, 80 52, 70 56", "bone", 4)
        # plumas colgando
        feather(s, (86, 176), 118, 62, 9, "parch", band="#7b5029")
        feather(s, (90, 188), 102, 54, 8, "bronze", band="#2a2f34")
        # garras colgando de una correa
        s.beam("M96 140 Q70 136 46 146", "wood", 5)
        for (x, y, a) in ((50, 150, 0), (64, 146, 1), (78, 144, 2)):
            s.path("M%d %d C %d %d, %d %d, %d %d C %d %d, %d %d, %d %d Z" % (x - 5, y, x - 8, y + 16, x - 2, y + 30, x + 8, y + 34, x + 2, y + 26, x, y + 14, x + 5, y), s.mat("bone"), 1.8)
    s.mirrored(antler)
    s.gem(160, 236, 6, "#aad372", "bronze")
    bezel(s, "wood", trim=MATS["bone"][1])

def PALADIN(s):
    rays(s, -180, 180, 15, 70, 150, 122, 16, "gold")
    def pauldron():
        s.path("M96 120 Q40 106 22 150 Q28 196 96 200 Z", s.mat("gold"))
        s.path("M92 132 Q54 124 40 152 Q46 182 92 186 Z", s.mat("silver"), 2)
        s.line("M86 136 Q58 134 50 152", "#ffffff", 1.6, op=.7)
        for y in (128, 160, 192):
            s.rivet(30 + (abs(y - 160) * .25), y, 3)
        s.gem(66, 158, 6, "#f48cba", "gold")
    s.mirrored(pauldron)
    # tabardo
    s.path("M128 226 L192 226 L190 296 L160 314 L130 296 Z", s.mat("cloth"))
    s.line("M132 230 L131 294 L160 310 L189 294 L188 230", MATS["gold"][1], 3)
    s.dgem(160, 268, 9, "#ffe27a", "gold")
    # corona
    s.path("M112 98 L120 52 L136 76 L148 34 L160 62 L172 34 L184 76 L200 52 L208 98 Z", s.mat("gold"))
    s.path("M114 84 L206 84 L208 100 L112 100 Z", s.mat("gold"), 2)
    for x in (120, 148, 172, 200):
        s.gem(x, 52 if x in (120, 200) else 34, 4, "#f48cba", "gold")
    s.gem(160, 92, 5, "#3a86f0", "gold")
    bezel(s, "gold", trim=MATS["silver"][1])

def PRIEST(s):
    def wing():
        base = (104, 150)
        for i, a in enumerate(range(196, 262, 11)):
            feather(s, base, a, 128 - i * 6, 11, "silver")
        for i, a in enumerate(range(186, 250, 14)):
            feather(s, (100, 162), a, 88 - i * 4, 10, "ivory")
        for i, a in enumerate(range(176, 236, 20)):
            feather(s, (98, 170), a, 56, 9, "silver")
    s.mirrored(wing)
    # manto
    s.path("M118 210 Q160 236 202 210 L196 280 Q160 300 124 280 Z", s.mat("hood"))
    s.line("M126 276 Q160 292 194 276", MATS["gold"][1], 2.5)
    chain(s, (160, 236), (160, 262), 2, "gold")
    s.path("M160 262 L174 284 L160 314 L146 284 Z", s.mat("gold"))
    s.dgem(160, 286, 8, "#f7f3e2", "gold")
    # halo
    s.add('<ellipse cx="160" cy="52" rx="52" ry="14" fill="none" stroke="%s" stroke-width="11"/>' % INK)
    s.add('<ellipse cx="160" cy="52" rx="52" ry="14" fill="none" stroke="%s" stroke-width="6"/>' % MATS["gold"][1])
    s.add('<ellipse cx="160" cy="50.5" rx="52" ry="13" fill="none" stroke="%s" stroke-width="1.6" opacity=".8"/>' % MATS["gold"][0])
    for a in range(200, 345, 24):
        p = pol(a, 1, 160, 52); x = 160 + math.cos(math.radians(a)) * 52; y = 52 + math.sin(math.radians(a)) * 14
        s.path(polyd([(x - 3, y - 4), (x, y - 16), (x + 3, y - 4)]), s.mat("gold"), 1.5)
    bezel(s, "silver", trim=MATS["gold"][1])

def ROGUE(s):
    # capucha
    s.path("M86 168 Q84 84 160 54 Q236 84 234 168 L216 168 Q208 104 160 84 Q112 104 104 168 Z", s.mat("hood"))
    s.line("M100 150 Q106 98 160 74", MATS["hood"][0], 1.6, op=.6)
    def blade():
        s.path("M98 182 C 58 166, 30 116, 34 44 C 44 76, 60 120, 104 158 Z", s.mat("steel", False))
        s.line("M94 172 C 62 154, 42 116, 38 62", MATS["steel"][3], 1.8)
        s.line("M84 164 C 56 144, 44 110, 40 70", MATS["steel"][0], 1.2, op=.8)
        s.path("M90 150 L112 176 L104 184 L82 158 Z", s.mat("dsteel"))
        s.gem(97, 167, 4.5, "#8b4fd0", "dsteel")
    s.mirrored(blade)
    # daga inferior
    s.path("M150 232 L170 232 L166 296 L160 318 L154 296 Z", s.mat("steel", False))
    s.line("M160 236 L160 304", MATS["steel"][3], 1.8)
    s.beam("M130 232 Q160 242 190 232", "dsteel", 8)
    # vial de veneno
    s.path("M152 6 L168 6 L168 16 L152 16 Z", s.mat("wood"), 2)
    s.path("M154 16 L166 16 L166 30 Q186 38 186 58 Q186 82 160 84 Q134 82 134 58 Q134 38 154 30 Z", "#1a2a22", 2.5)
    s.path("M136 60 Q160 52 184 60 Q184 80 160 82 Q136 80 136 60 Z", s.gemfill("#5fd15a"), 0)
    s.add('<path d="M143 42 Q140 52 142 62" fill="none" stroke="#ffffff" stroke-width="3" stroke-linecap="round" opacity=".5"/>')
    s.circle(170, 68, 3, "#c8f7a0", 0); s.circle(152, 72, 2, "#c8f7a0", 0)
    bezel(s, "dsteel", trim="#8b4fd0")

def DEATHKNIGHT(s):
    # corona de púas
    for x, top, w in ((160, 4, 26), (128, 26, 20), (192, 26, 20), (100, 52, 16), (220, 52, 16)):
        s.path("M%d 100 L%d %d L%d 100 Z" % (x - w / 2, x, top, x + w / 2), s.mat("sar", False))
        s.line("M%d 96 L%d %d" % (x, x, top + 10), MATS["sar"][0], 1.4, op=.7)
    s.path("M96 92 L224 92 L232 108 L88 108 Z", s.mat("sar"))
    for x in (110, 135, 160, 185, 210):
        s.rivet(x, 100, 3)
    def side():
        s.path("M90 132 L8 112 L40 146 L2 160 L40 174 L8 208 L90 188 Z", s.mat("sar", False))
        s.line("M86 146 L22 160 L86 174", MATS["sar"][3], 2)
        s.path("M88 138 L52 146 L52 174 L88 182 Z", s.mat("dsteel"), 2)
        rune(s, 68, 160, "#3ac8e8", 1, .9)
    s.mirrored(side)
    rune(s, 160, 36 + 40, "#3ac8e8", 0, .8)
    # colmillos inferiores
    for x, ln in ((136, 50), (160, 78), (184, 50)):
        s.path("M%d 228 L%d %d L%d 228 Z" % (x - 11, x, 228 + ln, x + 11), s.mat("bone", False), 2)
    s.path("M120 222 L200 222 L196 240 L124 240 Z", s.mat("sar"))
    s.dgem(160, 232, 7, "#3ac8e8", "sar")
    bezel(s, "sar", trim="#3ac8e8")

def SHAMAN(s):
    # tablón de tótem
    s.path("M40 134 L280 134 L292 160 L280 186 L40 186 L28 160 Z", s.mat("wood"))
    for x in (52, 72, 248, 268):
        s.line("M%d 140 L%d 180" % (x, x), MATS["wood"][3], 2)
    s.line("M44 160 L276 160", MATS["wood"][0], 1.2, op=.5)
    def tusk():
        s.path(smooth([(96, 196), (60, 214), (30, 200), (16, 168), (26, 176), (44, 196), (70, 200), (94, 186)]), s.mat("ivory"))
        s.line("M88 196 Q56 206 30 186", MATS["ivory"][2], 1.4)
        feather(s, (118, 96), 236, 84, 10, "ivory", band="#c8302a")
        feather(s, (128, 92), 252, 92, 10, "bronze", band="#3a86f0")
    s.mirrored(tusk)
    feather(s, (160, 92), 270, 92, 11, "ivory", band="#e8b23a")
    # cuatro elementos
    for (x, y), col in zip(((118, 246), (146, 266), (174, 266), (202, 246)), ("#e8542a", "#3a8be8", "#6fae3a", "#d6eef7")):
        s.gem(x, y, 9, col, "bronze")
    s.beam("M112 236 Q160 276 208 236", "bronze", 4)
    bezel(s, "bronze", trim="#0070dd")

def MAGE(s):
    def book():
        s.path("M98 112 Q56 92 6 106 L4 222 Q56 206 98 226 Z", s.mat("leather"))
        s.path("M96 120 Q58 104 16 114 L14 210 Q58 198 96 214 Z", s.mat("parch", False), 2)
        s.line("M96 122 Q58 106 18 116", MATS["parch"][3], 1)
        for i, y in enumerate((132, 154, 176)):
            rune(s, 36, y + 2, "#3a86f0", i, .7)
            rune(s, 62, y + 6, "#8b4fd0", i + 1, .7)
        s.rivet(10, 112, 3, "silver"); s.rivet(10, 216, 3, "silver")
    s.mirrored(book)
    # cristal arcano
    s.path("M160 0 L182 40 L160 96 L138 40 Z", s.gemfill("#7f6bff"), 2.5)
    s.path("M160 0 L160 96 M138 40 L182 40", "none", 1.2)
    s.add('<path d="M160 4 L146 40 L160 40 Z" fill="#ffffff" opacity=".45"/>')
    for x in (118, 202):
        s.path("M%d 46 L%d 60 L%d 76 L%d 60 Z" % (x, x + 7, x, x - 7), s.gemfill("#3fc7eb"), 1.8)
    s.path("M134 86 L186 86 L178 100 L142 100 Z", s.mat("silver"))
    # ojo
    s.path("M124 262 Q160 236 196 262 Q160 288 124 262 Z", s.mat("silver"))
    s.circle(160, 262, 10, s.gemfill("#3fc7eb"), 1.5)
    s.circle(160, 262, 3.5, INK, 0)
    s.beam("M160 226 L160 240", "silver", 5)
    bezel(s, "silver", trim="#8b4fd0")

def WARLOCK(s):
    # llamas viles
    for x, h, w in ((160, 10, 20), (138, 34, 14), (182, 34, 14)):
        s.path("M%d 98 Q%d 70 %d %d Q%d 70 %d 98 Z" % (x - w, x - w * 1.4, x, h, x + w * 1.4, x + w), s.gemfill("#5fd15a"), 2)
    def horn_l():
        horn(s, [(126, 108), (92, 98), (56, 82), (34, 56), (30, 26), (44, 6)], 30, "horn", rings=7)
        # ala membranosa
        s.path("M94 170 L30 150 L6 196 L30 190 L36 226 L60 206 L78 236 L96 196 Z", s.mat("mem"))
        for p in ((30, 150), (30, 190), (60, 206)):
            s.line("M94 172 L%d %d" % p, MATS["horn"][1], 2.5)
        s.gem(92, 176, 4.5, "#a330c9", "horn")
    s.mirrored(horn_l)
    # ojo vil
    s.path("M118 260 L132 234 L146 248 L160 226 L174 248 L188 234 L202 260 L188 286 L174 272 L160 294 L146 272 L132 286 Z", s.mat("dsteel"))
    s.path("M128 260 Q160 238 192 260 Q160 282 128 260 Z", "#1a0f1f", 2)
    s.circle(160, 260, 11, s.gemfill("#5fd15a"), 1.5)
    s.path("M157 249 Q154 260 157 271 L163 271 Q166 260 163 249 Z", INK, 0)
    bezel(s, "dsteel", trim="#a330c9")

def DRUID(s):
    def antler():
        s.beam("M138 100 C 118 66, 92 46, 58 26", "wood", 10)
        s.beam("M114 66 C 104 44, 108 28, 118 12", "wood", 7)
        s.beam("M90 48 C 74 40, 60 44, 44 58", "wood", 6)
        s.beam("M74 38 C 70 24, 74 14, 84 6", "wood", 5)
        for b, a in (((118, 14), 290), ((84, 8), 250), ((58, 26), 210), ((44, 58), 160), ((100, 38), 230)):
            leaf(s, b, a, 22, 6)
        for i, a in enumerate((150, 170, 190, 205, 135)):
            leaf(s, (94, 162 + (i - 2) * 8), a, 48 - i * 3, 10)
        s.beam("M94 200 C 80 226, 86 252, 76 280", "leaf", 3)
        leaf(s, (82, 244), 160, 18, 5); leaf(s, (78, 270), 30, 16, 5)
    s.mirrored(antler)
    # luna creciente
    s.path("M120 250 A46 46 0 0 0 200 250 A40 40 0 0 1 120 250 Z", s.mat("silver"))
    s.gem(160, 262, 6, "#ff7c0a", "wood")
    bezel(s, "wood", trim=MATS["leaf"][1])

def MONK(s):
    # tejado con aleros
    s.path("M96 98 Q120 92 132 66 L188 66 Q200 92 224 98 Q236 100 246 90 Q236 112 214 110 L106 110 Q84 112 74 90 Q84 100 96 98 Z", s.mat("jade"))
    s.path("M132 66 L188 66 L176 48 L144 48 Z", s.mat("gold"), 2)
    s.circle(160, 36, 8, s.mat("gold"), 2)
    s.gem(160, 88, 5, "#c8302a", "gold")
    def cloud():
        s.beam("M96 128 C 60 120, 30 134, 30 160 C 30 182, 56 188, 66 172 C 74 160, 62 148, 52 156", "jade", 9)
        s.beam("M96 196 C 70 204, 48 222, 52 244 C 56 262, 78 262, 82 248 C 86 236, 74 230, 68 238", "jade", 7)
        s.beam("M100 160 C 80 160, 72 168, 72 176", "gold", 4)
    s.mirrored(cloud)
    # medallón yin-yang + borla
    s.beam("M160 226 L160 250", "gold", 4)
    s.circle(160, 266, 18, s.mat("gold"), 2.5)
    s.add('<path d="M160 252 A14 14 0 0 1 160 280 A7 7 0 0 1 160 266 A7 7 0 0 0 160 252 Z" fill="%s"/>' % MATS["jade"][1])
    s.add('<path d="M160 252 A14 14 0 0 0 160 280 A7 7 0 0 0 160 266 A7 7 0 0 1 160 252 Z" fill="%s"/>' % INK)
    s.circle(160, 259, 2.5, MATS["jade"][1], 0); s.circle(160, 273, 2.5, INK, 0)
    for dx in (-6, -2, 2, 6):
        s.line("M%d 286 L%d 316" % (160 + dx, 160 + dx * 1.4), MATS["jade"][2], 3.5)
    s.path("M150 284 L170 284 L168 292 L152 292 Z", s.mat("gold"), 1.5)
    bezel(s, "jade", trim=MATS["gold"][1])

def DEMONHUNTER(s):
    def side():
        # ala de murciélago
        s.path("M92 130 L22 70 L2 128 L18 124 L8 170 L28 160 L26 206 L48 186 L60 222 L94 184 Z", s.mat("mem"))
        for p in ((22, 70), (18, 124), (28, 160), (48, 186)):
            s.line("M92 134 L%d %d" % p, MATS["horn"][0], 3)
        s.line("M70 120 L40 132 M64 152 L36 170", "#7fe84a", 1.4, op=.9)
        # cuerno
        horn(s, [(130, 104), (110, 70), (96, 40), (100, 16), (120, 4), (132, 8)], 26, "horn", rings=6)
        # gujas
        s.path("M100 216 C 70 236, 70 274, 100 300 C 92 270, 96 244, 118 228 Z", s.mat("steel", False))
        s.line("M98 228 C 82 246, 82 270, 96 290", MATS["steel"][3], 1.5)
    s.mirrored(side)
    s.dgem(160, 250, 9, "#5fd15a", "horn")
    s.path("M150 260 L170 260 L160 290 Z", s.mat("horn"), 2)
    bezel(s, "horn", trim="#5fd15a")

def EVOKER(s):
    def side():
        # ala de dragón festoneada
        s.path("M94 138 L40 70 L14 96 L24 110 L4 136 L24 146 L6 176 L30 180 L20 212 L48 200 L56 232 L96 186 Z", s.mat("teal"))
        for p in ((40, 70), (24, 110), (24, 146), (30, 180), (48, 200)):
            s.beam("M94 140 L%d %d" % p, "bronze", 3)
        # cuernos
        horn(s, [(132, 102), (118, 70), (98, 44), (72, 30), (52, 30)], 22, "bronze", rings=5)
        horn(s, [(144, 96), (136, 66), (126, 42), (118, 26)], 14, "ivory", rings=3)
        # escamas
        for (x, y) in ((70, 128), (60, 150), (74, 156), (64, 176)):
            s.path("M%d %d Q%d %d %d %d Q%d %d %d %d Z" % (x, y, x - 10, y + 4, x - 6, y + 14, x + 4, y + 10, x, y), s.mat("bronze"), 1.4)
    s.mirrored(side)
    s.path("M134 226 L186 226 L196 252 L160 300 L124 252 Z", s.mat("bronze"))
    s.path("M160 236 L176 248 L176 266 L160 278 L144 266 L144 248 Z", s.gemfill("#33d6b0"), 1.8)
    s.add('<path d="M160 239 L148 249 L160 252 Z" fill="#ffffff" opacity=".5"/>')
    bezel(s, "bronze", trim="#33937f")

ALL = ["WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "DEATHKNIGHT", "SHAMAN", "MAGE", "WARLOCK", "MONK", "DRUID", "DEMONHUNTER", "EVOKER"]
for k in ALL:
    s = Svg(); globals()[k](s); s.save("crest_" + k)
print("ok", len(ALL))

# ---------------------------------------------------------------- rangos (UF-2: lado exterior = derecha)
def flip(s, fn):
    start = len(s.body); fn(); part = "".join(s.body[start:]); del s.body[start:]
    s.add('<g transform="translate(320 0) scale(-1 1)">%s</g>' % part)

def silver_wing(s, n=6, base=(100, 150), m="silver", a0=186):
    for i, a in enumerate(range(a0, a0 + n * 12, 12)):
        feather(s, base, a, 168 - i * 9, 12, m)
    for i, a in enumerate(range(176, 176 + (n - 2) * 15, 15)):
        feather(s, (98, 164), a, 96 - i * 5, 10, "ivory" if m == "silver" else m)

def dragon_wing(s, mem="mem", rib="gold"):
    s.path("M94 132 L46 52 L20 80 L30 96 L6 116 L26 128 L2 156 L28 162 L8 196 L36 194 L30 228 L58 210 L72 240 L96 190 Z", s.mat(mem))
    for p in ((46, 52), (30, 96), (26, 128), (28, 162), (36, 194), (58, 210)):
        s.beam("M94 136 L%d %d" % p, rib, 3.5)
    s.circle(46, 52, 5, s.mat(rib), 2)

def dragon_wing2(s, mem="drag", rib="gold"):
    S, E, W = (96, 140), (52, 76), (4, 36)
    F = [(-66, 34), (-78, 92), (-64, 150), (-30, 196), (20, 222)]
    B = (90, 200)
    pts = [W] + F + [B]
    d = "M%s L%s L%s" % (P(S), P(E), P(W))
    for a, b in zip(pts[:-1], pts[1:]):
        m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
        c = (m[0] + (W[0] - m[0]) * .32 + (S[0] - m[0]) * .1, m[1] + (W[1] - m[1]) * .32 + (S[1] - m[1]) * .1)
        d += " Q%s %s" % (P(c), P(b))
    s.path(d + " Z", s.mat(mem))
    # pliegues de la membrana
    for f in F:
        s.line("M%s L%s" % (P(W), P(f)), darken(MATS[mem][3], .2), 6, op=.35)
    for f in F:
        s.beam("M%s L%s" % (P(W), P(f)), rib, 3)
    s.beam("M%s L%s L%s" % (P(S), P(E), P(W)), rib, 7)
    s.path("M%s L%s L%s Z" % (P((W[0] - 4, W[1] + 2)), P((W[0] - 2, W[1] - 20)), P((W[0] + 6, W[1] - 2))), s.mat("ivory"), 1.8)
    s.circle(E[0], E[1], 5, s.mat(rib), 2)

def RANK_rare(s):
    flip(s, lambda: silver_wing(s, 7, (100, 148)))
    s.path("M146 92 L160 58 L174 92 Z", s.mat("silver"))
    feather(s, (152, 88), 240, 40, 6, "silver"); feather(s, (168, 88), 300, 40, 6, "silver")
    s.dgem(160, 78, 8, "#b3d9ff", "silver")
    bezel(s, "silver", trim="#b3d9ff")

def RANK_elite(s):
    flip(s, lambda: dragon_wing2(s, "drag", "gold"))
    horn(s, [(166, 96), (172, 70), (190, 50), (216, 42)], 13, "gold", rings=3)
    horn(s, [(152, 96), (150, 64), (162, 36), (188, 20)], 17, "gold", rings=4)
    s.dgem(160, 82, 7, "#ffd11a", "gold")
    s.path("M140 226 L180 226 L172 262 L160 278 L148 262 Z", s.mat("gold"))
    s.gem(160, 246, 6, "#c8302a", "gold")
    bezel(s, "gold", trim=MATS["bronze"][1])

def RANK_rareelite(s):
    def w():
        dragon_wing2(s, "drag", "gold")
        for i, a in enumerate(range(140, 200, 12)):
            feather(s, (96, 178), a, 120 - i * 8, 11, "silver")
    flip(s, w)
    s.path("M112 98 L122 60 L138 80 L148 44 L160 70 L172 44 L182 80 L198 60 L208 98 Z", s.mat("gold"))
    s.path("M114 86 L206 86 L208 100 L112 100 Z", s.mat("silver"), 2)
    for x, y in ((122, 60), (148, 44), (172, 44), (198, 60)):
        s.gem(x, y, 4, "#d98cff", "silver")
    s.dgem(160, 64, 7, "#b3d9ff", "silver")
    s.path("M140 226 L180 226 L172 262 L160 278 L148 262 Z", s.mat("silver"))
    s.gem(160, 246, 6, "#d98cff", "gold")
    bezel(s, "gold", trim=MATS["silver"][1])

def RANK_boss(s):
    def spikes():
        for (y, ln, w) in ((122, 96, 24), (160, 130, 30), (198, 96, 24)):
            s.path("M92 %d L%d %d L92 %d Z" % (y - w / 2, 92 - ln, y, y + w / 2), s.mat("dsteel", False))
            s.line("M88 %d L%d %d" % (y, 92 - ln + 10, y), "#c8302a", 2)
        chain(s, (96, 196), (60, 262), 4, "dsteel")
    flip(s, spikes)
    horn(s, [(144, 52), (116, 40), (96, 18), (100, 0)], 18, "horn", rings=4)
    horn(s, [(176, 52), (204, 40), (224, 18), (220, 0)], 18, "horn", rings=4)
    s.path("M134 70 Q130 28 160 24 Q190 28 186 70 Q186 82 176 86 L176 100 L144 100 L144 86 Q134 82 134 70 Z", s.mat("bone"))
    s.add('<ellipse cx="149" cy="64" rx="8" ry="9" fill="%s"/><ellipse cx="171" cy="64" rx="8" ry="9" fill="%s"/>' % (INK, INK))
    s.circle(149, 65, 3, s.gemfill("#e0453a"), 0); s.circle(171, 65, 3, s.gemfill("#e0453a"), 0)
    s.path("M160 72 L155 82 L165 82 Z", INK, 0)
    for x in (150, 156, 162, 168):
        s.line("M%d 88 L%d 99" % (x + 1, x + 1), INK, 1.6)
    s.path("M136 224 L184 224 L176 236 L184 270 L160 300 L136 270 L144 236 Z", s.mat("dsteel"))
    s.dgem(160, 262, 9, "#e0453a", "dsteel")
    bezel(s, "dsteel", trim="#e0453a")

for k in ("rare", "elite", "rareelite", "boss"):
    s = Svg(); globals()["RANK_" + k](s); s.save("rank_" + k, 400)
print("ranks ok")

# ---------------------------------------------------------------- dragón mecánico que abraza el rombo (UF-2, lado derecho)
def mech_spine(d=12):
    pts = []
    def seg(a, b, n):
        for k in range(n):
            t = k / n; pts.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    o = d * .7071
    seg((160 + o, 80 - o), (240 + o, 160 - o), 9)
    for k in range(4):
        a = -45 + k * 22.5; pts.append(pol(a, d, 240, 160))
    seg((240 + o, 160 + o), (160 + o, 240 + o), 9)
    tail = [(160 + o, 240 + o), (152, 258), (136, 266), (118, 264), (104, 254), (96, 240)]
    for i in range(len(tail) - 1):
        seg(tail[i], tail[i + 1], 2)
    pts.append(tail[-1])
    return pts

def mech_wing(s, plate, trim, big=False):
    S, E, W = (212, 108), (250, 62), (292, 30)
    F = [(342, 18), (374, 52), (378, 96), (352, 128)]
    if big:
        F = [(340, 6), (382, 38), (392, 86), (372, 128), (330, 146)]
    B = (262, 130)
    ring = [W] + F
    # paneles articulados (sin membrana): placas con hueco
    for a, b in zip(ring[1:-1], ring[2:]):
        m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
        p1 = (W[0] + (a[0] - W[0]) * .18, W[1] + (a[1] - W[1]) * .18)
        p2 = (W[0] + (b[0] - W[0]) * .18, W[1] + (b[1] - W[1]) * .18)
        q1 = (a[0] + (m[0] - a[0]) * .1, a[1] + (m[1] - a[1]) * .1)
        q2 = (b[0] + (m[0] - b[0]) * .1, b[1] + (m[1] - b[1]) * .1)
        s.path(polyd([p1, q1, (m[0] + (W[0] - m[0]) * .12, m[1] + (W[1] - m[1]) * .12), q2, p2]), s.mat("dsteel"), 2)
        s.line("M%s L%s" % (P(((p1[0] + p2[0]) / 2, (p1[1] + p2[1]) / 2)), P(m)), MATS["dsteel"][0], 1.2, op=.5)
    for f in F:
        s.beam("M%s L%s" % (P(W), P(f)), trim, 3.5)
        s.path(polyd([f, pol(math.degrees(math.atan2(f[1] - W[1], f[0] - W[0])), 12, *f),
                      pol(math.degrees(math.atan2(f[1] - W[1], f[0] - W[0])) + 70, 5, *f)]), s.mat(trim), 1.5)
    s.beam("M%s L%s L%s" % (P(S), P(E), P(W)), plate, 8)
    # pistón hidráulico
    s.beam("M%s L%s" % (P((S[0] + 14, S[1] + 4)), P(((E[0] + W[0]) / 2 + 4, (E[1] + W[1]) / 2 + 6))), "steel", 3)
    for j in (S, E, W):
        s.circle(j[0], j[1], 6, s.mat(trim), 2); s.circle(j[0], j[1], 2, INK, 0)

def mech_head(s, plate, trim, eye, horns=2):
    # cuernos
    horn(s, [(160, 44), (144, 34), (126, 30), (110, 34)], 11, trim, rings=3)
    horn(s, [(166, 38), (156, 22), (142, 10), (124, 6)], 12, trim, rings=3)
    if horns > 2:
        horn(s, [(172, 36), (172, 18), (164, 4), (150, -4)], 10, trim, rings=3)
    # mandíbula inferior
    s.path(polyd([(170, 62), (212, 62), (222, 66), (206, 74), (174, 74), (160, 68)]), s.mat(plate), 2)
    for x in (182, 192, 202):
        s.path(polyd([(x, 62), (x + 4, 62), (x + 2, 57)]), s.mat("ivory"), 1)
    # cráneo y hocico angulosos
    s.path(polyd([(150, 52), (160, 36), (188, 34), (216, 42), (228, 52), (214, 58), (186, 60), (166, 66), (152, 62)]), s.mat(plate), 2.5)
    for x in (192, 200, 208):
        s.path(polyd([(x, 58), (x + 4, 58), (x + 2, 63)]), s.mat("ivory"), 1)
    s.line("M162 44 L188 40 L214 46", MATS[plate][0], 1.4, op=.8)
    s.line("M170 60 L176 46 M196 58 L200 44", darken(MATS[plate][3], .2), 1.3)
    s.path(polyd([(176, 42), (192, 40), (186, 50), (174, 50)]), INK, 0)
    s.dgem(182, 45, 3.6, eye, plate)
    s.rivet(160, 56, 2.6, trim); s.rivet(208, 50, 2.2, trim)
    s.circle(224, 51, 2, INK, 0)

def mech_claw(s, plate, trim):
    s.beam("M244 138 L270 150 L262 166", plate, 8)
    s.circle(270, 150, 5.5, s.mat(trim), 2)
    for (b, c) in (((232, 146), (244, 144)), ((228, 160), (242, 156)), ((234, 176), (244, 170))):
        a = (262, 164)
        s.path("M%s Q%s %s Q%s %s Z" % (P((a[0], a[1] - 4)), P(c), P(b), P((c[0] + 4, c[1] + 8)), P((a[0], a[1] + 4))), s.mat("ivory"), 1.8)
    s.circle(262, 165, 7, s.mat(plate), 2); s.circle(262, 165, 2.4, INK, 0)

def mech_dragon(s, plate, trim, eye, bezel_m, bezel_trim, big=False, horns=2, chest=None, wing=True):
    if wing:
        mech_wing(s, plate, trim, big)
    bezel(s, bezel_m, trim=bezel_trim)
    sp = mech_spine()
    n = len(sp)
    # espina dorsal oscura continua
    s.line(smooth(sp, closed=False), INK, 26)
    s.line(smooth(sp, closed=False), MATS["dsteel"][2], 20)
    s.line(smooth(sp, closed=False), "#1a1f24", 3)
    # placas de la cola hacia el cuello (el cuello queda encima)
    for i in range(n - 2, -1, -1):
        p = sp[i]; q = sp[i + 1]
        dx, dy = q[0] - p[0], q[1] - p[1]; l = math.hypot(dx, dy) or 1
        ux, uy = dx / l, dy / l; nx, ny = uy, -ux
        t = i / (n - 1)
        w = 24 - 14 * t
        L = l * 1.35
        c = ((p[0] + q[0]) / 2, (p[1] + q[1]) / 2)
        a1 = (c[0] - ux * L / 2 + nx * w / 2, c[1] - uy * L / 2 + ny * w / 2)
        a2 = (c[0] + ux * L / 2 + nx * w / 2, c[1] + uy * L / 2 + ny * w / 2)
        a3 = (c[0] + ux * (L / 2 + 3), c[1] + uy * (L / 2 + 3))
        a4 = (c[0] + ux * L / 2 - nx * w / 2, c[1] + uy * L / 2 - ny * w / 2)
        a5 = (c[0] - ux * L / 2 - nx * w / 2, c[1] - uy * L / 2 - ny * w / 2)
        if i % 2 == 0:
            sb = (c[0] + nx * w / 2 + ux * 3, c[1] + ny * w / 2 + uy * 3)
            st = (c[0] + nx * (w / 2 + 11 - 5 * t) + ux * 9, c[1] + ny * (w / 2 + 11 - 5 * t) + uy * 9)
            sc = (c[0] + nx * w / 2 - ux * 5, c[1] + ny * w / 2 - uy * 5)
            s.path(polyd([sc, st, sb]), s.mat(trim, False), 1.6)
        s.path(polyd([a1, a2, a3, a4, a5]), s.mat(plate), 1.8)
        s.line("M%s L%s" % (P(a1), P(a2)), MATS[plate][0], 1.3, op=.8)
        if i % 3 == 0:
            s.rivet(c[0], c[1], 2.4, trim)
    # punta de la cola: hoja
    p, q = sp[-2], sp[-1]
    ang = math.degrees(math.atan2(q[1] - p[1], q[0] - p[0]))
    s.path(polyd([pol(ang + 90, 7, *q), pol(ang, 26, *q), pol(ang - 90, 7, *q), pol(ang + 180, 4, *q)]), s.mat(trim, False), 2)
    mech_claw(s, plate, trim)
    if chest:
        s.dgem(246 + 8, 160, 6, chest, trim)
    # cuello que une la cabeza con la espina
    s.beam("M166 64 Q170 72 172 76", plate, 12)
    mech_head(s, plate, trim, eye, horns)

def DRAGON_rare(s): mech_dragon(s, "silver", "silver", "#4fa3ff", "silver", "#b3d9ff")
def DRAGON_elite(s): mech_dragon(s, "gold", "gold", "#e0453a", "gold", MATS["bronze"][1])
def DRAGON_rareelite(s): mech_dragon(s, "silver", "gold", "#b45cff", "gold", MATS["silver"][1], big=True, chest="#b45cff")
def DRAGON_boss(s): mech_dragon(s, "dsteel", "bronze", "#ff3b2f", "dsteel", "#e0453a", big=True, horns=3, chest="#ff3b2f")

ARGS = {
    "rare": ("silver", "silver", "#4fa3ff", "silver", "#b3d9ff", False, 2, None),
    "elite": ("gold", "gold", "#e0453a", "gold", MATS["bronze"][1], False, 2, None),
    "rareelite": ("silver", "gold", "#b45cff", "gold", MATS["silver"][1], True, 2, "#b45cff"),
    "boss": ("dsteel", "bronze", "#ff3b2f", "dsteel", "#e0453a", True, 3, "#ff3b2f"),
}
for k, a in ARGS.items():
    for wing in (True, False):
        s = Svg(); mech_dragon(s, *a, wing=wing); s.save("dragon_" + k + ("" if wing else "_nowing"), 400)
print("dragons ok")

# ---------------------------------------------------------------- dragón caligráfico (silueta con degradado) que abraza el rombo
def catmull(cp, n=10):
    out = []
    for i in range(len(cp) - 1):
        p0 = cp[max(i - 1, 0)]; p1 = cp[i]; p2 = cp[i + 1]; p3 = cp[min(i + 2, len(cp) - 1)]
        for k in range(n):
            t = k / n; t2 = t * t; t3 = t2 * t
            out.append(tuple(.5 * ((2 * p1[j]) + (-p0[j] + p2[j]) * t + (2 * p0[j] - 5 * p1[j] + 4 * p2[j] - p3[j]) * t2 + (-p0[j] + 3 * p1[j] - 3 * p2[j] + p3[j]) * t3) for j in (0, 1)))
    out.append(cp[-1])
    return out

def prof(t, table):
    for (t0, w0), (t1, w1) in zip(table[:-1], table[1:]):
        if t <= t1:
            k = (t - t0) / (t1 - t0) if t1 > t0 else 0
            return w0 + (w1 - w0) * k
    return table[-1][1]

def ribbon(pts, table):
    L, R, N = [], [], []
    n = len(pts)
    for i, p in enumerate(pts):
        q = pts[min(i + 1, n - 1)]; o = pts[max(i - 1, 0)]
        dx, dy = q[0] - o[0], q[1] - o[1]; l = math.hypot(dx, dy) or 1
        w = prof(i / (n - 1), table)
        nx, ny = -dy / l, dx / l
        L.append((p[0] + nx * w / 2, p[1] + ny * w / 2)); R.append((p[0] - nx * w / 2, p[1] - ny * w / 2)); N.append((nx, ny, w))
    d = "M" + P(L[0]) + "".join(" L" + P(p) for p in L[1:]) + "".join(" L" + P(p) for p in R[::-1]) + " Z"
    return d, L, R, N

def cal_grad(s, stops):
    gid = "cal"
    st = "".join('<stop offset="%s" stop-color="%s"/>' % (o, c) for o, c in stops)
    s.defs[gid] = '<linearGradient id="%s" gradientUnits="userSpaceOnUse" x1="90" y1="10" x2="330" y2="320">%s</linearGradient>' % (gid, st)
    return "url(#%s)" % gid

def cal_dragon(s, stops, eye, wing=True, horns=2):
    F = cal_grad(s, stops)
    OUT = 1.3
    # bisel fino del mismo degradado
    s.path("M160 88 L232 160 L160 232 L88 160 Z M160 99 L221 160 L160 221 L99 160 Z", F, OUT, 'fill-rule="evenodd"')
    s.line("M160 104 L216 160 L160 216 L104 160 Z", INK, 2, op=.6)
    if wing:
        for (tip, w0, bend) in (((292, 6), 7, (240, 40)), ((338, 34), 6, (276, 54)), ((350, 78), 5, (290, 80))):
            pts = catmull([(196, 100), bend, tip], 12)
            d, *_ = ribbon(pts, [(0, w0), (.25, w0 * .85), (1, .5)])
            s.path(d, F, OUT)
    # cuerpo: cuello sobre la punta superior, curva por la derecha, cola bajo la punta inferior
    body = catmull([(134, 62), (150, 64), (168, 72), (190, 94), (214, 118), (236, 140), (250, 160), (240, 180),
                    (220, 199), (198, 220), (176, 242), (156, 254), (132, 264), (110, 278), (92, 296), (82, 320)], 8)
    d, L, R, N = ribbon(body, [(0, 17), (.06, 13), (.4, 16), (.62, 13), (.8, 8), (1, .6)])
    # cresta de púas en el lado exterior
    n = len(body)
    spikes = []
    for i in range(3, int(n * .62), 4):
        t = i / (n - 1); nx, ny, w = N[i]
        nx, ny = -nx, -ny
        p = R[i]; q = body[min(i + 3, n - 1)]
        ux, uy = q[0] - body[i][0], q[1] - body[i][1]; l = math.hypot(ux, uy) or 1; ux, uy = ux / l, uy / l
        h = 13 * (1 - t * 1.2) + 4
        tipp = (p[0] + nx * h + ux * h * .9, p[1] + ny * h + uy * h * .9)
        spikes.append(polyd([(p[0] - ux * 4, p[1] - uy * 4), tipp, (p[0] + ux * 6, p[1] + uy * 6)]))
    for sp in spikes:
        s.path(sp, F, OUT)
    # hebras de la cola
    for cp, w0 in (([(176, 242), (152, 266), (130, 290), (118, 320)], 6), ([(198, 220), (178, 254), (158, 288), (150, 322)], 6)):
        dd, *_ = ribbon(catmull(cp, 12), [(0, w0), (.3, w0 * .8), (1, .5)])
        s.path(dd, F, OUT)
    s.path(d, F, OUT)
    # cuernos largos y finos hacia atrás
    hs = [([(132, 46), (150, 30), (170, 16), (196, 6)], 6), ([(140, 48), (162, 36), (188, 26), (214, 22)], 5)]
    if horns > 2:
        hs.append(([(126, 46), (136, 26), (146, 10), (158, -2)], 5))
    for cp, w0 in hs:
        dd, *_ = ribbon(catmull(cp, 10), [(0, w0), (1, .5)])
        s.path(dd, F, OUT)
    # cabeza angulosa mirando a la izquierda (hacia las barras)
    hx0, hy0 = 138, 62
    head = [(10, -7), (2, -12), (-8, -14), (-14, -22), (-17, -12), (-30, -10), (-44, -6), (-56, -2), (-64, 3), (-56, 6), (-46, 7),
            (-38, 9), (-46, 13), (-54, 17), (-60, 25), (-50, 21), (-38, 18), (-24, 17), (-12, 19), (-2, 15), (8, 9)]
    s.path(polyd([(hx0 + x, hy0 + y) for x, y in head]), F, OUT)
    s.path(polyd([(hx0 - 8, hy0 + 16), (hx0 + 4, hy0 + 28), (hx0 + 2, hy0 + 12)]), F, OUT)
    # ojo rasgado con gema
    s.path(polyd([(hx0 - 30, hy0 - 5), (hx0 - 12, hy0 - 9), (hx0 - 17, hy0 - 2)]), INK, 0)
    s.path(polyd([(hx0 - 25, hy0 - 5), (hx0 - 15, hy0 - 7.4), (hx0 - 18, hy0 - 3.6)]), eye, 0)
    s.line("M%s L%s" % (P((hx0 - 50, hy0 + 8)), P((hx0 - 30, hy0 + 12))), INK, 1.4)
    s.line("M%s L%s" % (P((hx0 - 54, hy0 - 1)), P((hx0 - 36, hy0 - 6))), "#ffffff", 1, op=.35)

CAL = {
    "rare":      ([(0, "#ffffff"), (.45, "#c3ccd3"), (1, "#6e7a85")], "#4fa3ff", 2),
    "elite":     ([(0, "#fff0b8"), (.45, "#e8b23a"), (1, "#8a5512")], "#e0453a", 2),
    "rareelite": ([(0, "#f4f7fa"), (.35, "#b9c3cc"), (.65, "#e8b23a"), (1, "#9a6416")], "#b45cff", 2),
    "boss":      ([(0, "#7a1020"), (.45, "#c8302a"), (1, "#ff801a")], "#ffd11a", 3),
}
for k, (stops, eye, hn) in CAL.items():
    for wing in (True, False):
        s = Svg(); cal_dragon(s, stops, eye, wing, hn); s.save("cal_" + k + ("" if wing else "_nowing"), 400)
print("cal ok")

# ---------------------------------------------------------------- dragón caligráfico v2 (menos «pez»): cabeza con
# ceja, colmillos y gola; púas cortas; garra que agarra el rombo; ala de murciélago con membrana; cola en pala
def taper(s, F, cp, w0, w1=.5, n=10, sw=1.6):
    d, *_ = ribbon(catmull(cp, n), [(0, w0), (1, w1)])
    s.path(d, F, sw)

def V(a, b, k=1): return (a[0] + b[0] * k, a[1] + b[1] * k)

def cal_dragon2(s, stops, eye, wing=True, horns=2):
    F = cal_grad(s, stops)
    OUT = 1.6
    s.path("M160 88 L232 160 L160 232 L88 160 Z M160 99 L221 160 L160 221 L99 160 Z", F, OUT, 'fill-rule="evenodd"')
    s.line("M160 104 L216 160 L160 216 L104 160 Z", INK, 2, op=.6)
    hx0, hy0 = 136, 66
    if wing:
        S, E, W = (214, 102), (248, 58), (290, 34)
        T = [(350, 30), (370, 78), (348, 124)]
        B = (252, 146)
        def scal(a, b, k=.32):
            m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
            return (m[0] + (W[0] - m[0]) * k, m[1] + (W[1] - m[1]) * k)
        d = "M%s L%s L%s L%s" % (P(S), P(E), P(W), P(T[0]))
        d += " Q%s %s Q%s %s Q%s %s Z" % (P(scal(T[0], T[1])), P(T[1]), P(scal(T[1], T[2])), P(T[2]), P(scal(T[2], B, .25)), P(B))
        s.path(d, F, 1.3, 'fill-opacity=".55"')
        taper(s, F, [S, (232, 74), E, (270, 44), W], 10, 5)
        for t in T:
            taper(s, F, [W, ((W[0] + t[0]) / 2 + (t[1] - W[1]) * .08, (W[1] + t[1]) / 2 - (t[0] - W[0]) * .08), t], 5, .6)
        s.path(polyd([(W[0] - 4, W[1] - 2), (W[0] + 2, W[1] - 16), (W[0] + 4, W[1] - 1)]), F, OUT)
    body = catmull([(hx0 + 4, hy0 + 2), (160, 64), (184, 74), (206, 94), (228, 116), (248, 138), (260, 160), (250, 184),
                    (230, 206), (206, 230), (182, 250), (158, 262), (134, 272), (116, 286), (104, 302)], 8)
    d, L, R, N = ribbon(body, [(0, 21), (.1, 17), (.35, 19), (.55, 15), (.8, 8), (1, 3)])
    n = len(body)
    # púas cortas y triangulares en el lomo (lado exterior)
    for i in range(2, int(n * .74), 3):
        t = i / (n - 1); nx, ny, w = N[i]
        p = R[i]; nx, ny = -nx, -ny; q = body[min(i + 2, n - 1)]
        ux, uy = q[0] - body[i][0], q[1] - body[i][1]; l = math.hypot(ux, uy) or 1; ux, uy = ux / l, uy / l
        h = 9 * (1 - t) + 3
        tipp = (p[0] + nx * h + ux * h * .55, p[1] + ny * h + uy * h * .55)
        s.path(polyd([(p[0] - ux * 3.5, p[1] - uy * 3.5), tipp, (p[0] + ux * 3.5, p[1] + uy * 3.5)]), F, 1.3)
    # cola en pala
    e = body[-1]; q = body[-3]
    dx, dy = e[0] - q[0], e[1] - q[1]; l = math.hypot(dx, dy); dx, dy = dx / l, dy / l
    nx, ny = -dy, dx
    s.path(polyd([V(e, (nx, ny), 2), V(V(e, (nx, ny), 10), (dx, dy), -4), V(e, (dx, dy), 18),
                  V(V(e, (-nx, -ny), 10), (dx, dy), -4), V(e, (-nx, -ny), 2)]), F, OUT)
    s.path(d, F, OUT)
    # pata delantera con garras sobre el bisel (abajo a la derecha)
    paw = (240, 162)
    taper(s, F, [(264, 140), (258, 150), (248, 158), paw], 13, 9)
    inw = (-1, 0); al = (0, 1)
    for j in (-1, 0, 1):
        b0 = V(paw, al, j * 6)
        b0 = V(b0, inw, -2)
        tip = V(V(b0, inw, 15), al, j * 4)
        mid = V(V(b0, inw, 9), al, j * 3 + 4)
        s.path("M%s Q%s %s L%s Z" % (P(V(b0, al, -3.5)), P(mid), P(tip), P(V(b0, al, 3.5))), F, 1.3)
    # cuernos hacia atrás
    hs = [([(hx0 + 2, hy0 - 14), (156, 38), (178, 28), (206, 24)], 7), ([(hx0 - 6, hy0 - 16), (142, 32), (158, 16), (182, 6)], 6)]
    if horns > 2:
        hs.append(([(hx0 - 14, hy0 - 16), (128, 32), (136, 14), (148, 0)], 5))
    for cp, w0 in hs:
        taper(s, F, cp, w0)
    # cabeza: cráneo con ceja, hocico, colmillos, mandíbula abierta y gola
    head = [(10, -6), (4, -14), (-4, -18), (-12, -18), (-18, -13), (-28, -12), (-40, -10), (-48, -9), (-52, -13), (-55, -8),
            (-61, -5), (-61, -1), (-57, 0), (-55, 5), (-52, 1), (-45, 1), (-43, 6), (-40, 1), (-30, 2), (-21, 6),
            (-30, 9), (-39, 10), (-41, 6), (-44, 11), (-50, 12), (-55, 15), (-48, 19), (-36, 20), (-24, 20), (-14, 23),
            (-8, 32), (-1, 23), (6, 17), (12, 8)]
    s.path(polyd([(hx0 + x, hy0 + y) for x, y in head]), F, OUT)
    # gola: dos púas hacia atrás en la mejilla
    for a, b2, c in (((-4, 14), (14, 24), (2, 10)), ((2, 6), (20, 12), (6, 2))):
        s.path(polyd([(hx0 + a[0], hy0 + a[1]), (hx0 + b2[0], hy0 + b2[1]), (hx0 + c[0], hy0 + c[1])]), F, 1.3)
    # ceja marcada, ojo rasgado con gema, fosa nasal, línea de la mandíbula
    s.line("M%s L%s" % (P((hx0 - 30, hy0 - 11)), P((hx0 - 10, hy0 - 15))), INK, 2)
    s.path(polyd([(hx0 - 28, hy0 - 6), (hx0 - 10, hy0 - 11), (hx0 - 14, hy0 - 4)]), INK, 0)
    s.path(polyd([(hx0 - 24, hy0 - 6.5), (hx0 - 13, hy0 - 9.4), (hx0 - 15, hy0 - 5.4)]), eye, 0)
    s.circle(hx0 - 52, hy0 - 6, 1.6, INK, 0)
    s.line("M%s L%s" % (P((hx0 - 20, hy0 + 14)), P((hx0 - 2, hy0 + 12))), INK, 1.2, op=.7)

for k, (stops, eye, hn) in CAL.items():
    for wing in (True, False):
        s = Svg(); cal_dragon2(s, stops, eye, wing, hn); s.save("cal2_" + k + ("" if wing else "_nowing"), 400)
print("cal2 ok")
