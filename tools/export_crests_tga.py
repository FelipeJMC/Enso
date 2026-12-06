#!/usr/bin/env python3
# Exporta los SVG de gen_crests.py a TGA para el juego: lienzo cuadrado centrado en el
# rombo (160,160), semilado H en unidades SVG. En el juego, 80 unidades = medio rombo.
import re, subprocess, sys, os
from PIL import Image
src, dst, tmp = sys.argv[1], sys.argv[2], sys.argv[3]
os.makedirs(dst, exist_ok=True); os.makedirs(tmp, exist_ok=True)
JOBS = [("crest_%s" % c, "Crests/crest_%s" % c, 160, 256) for c in
        ("WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "DEATHKNIGHT", "SHAMAN", "MAGE", "WARLOCK", "MONK", "DRUID", "DEMONHUNTER", "EVOKER")]
for r in ("rare", "elite", "rareelite", "boss"):
    JOBS.append(("cal2_" + r, "Dragons/drag_" + r, 215, 512))
    JOBS.append(("cal2_%s_nowing" % r, "Dragons/drag_%s_nw" % r, 215, 512))
for name, out, H, px in JOBS:
    svg = open(os.path.join(src, name + ".svg")).read()
    svg = re.sub(r'viewBox="[^"]*" width="\d+" height="\d+"',
                 'viewBox="%d %d %d %d" width="%d" height="%d"' % (160 - H, 160 - H, 2 * H, 2 * H, px, px), svg, 1)
    svg = svg.replace("M-100 -40H", "M-400 -400H").replace("V360H-100Z", "V800H-400Z")
    svg = re.sub(r"M-400 -400H\d+", "M-400 -400H800", svg)
    t = os.path.join(tmp, name + ".svg"); open(t, "w").write(svg)
    png = t[:-4] + ".png"
    subprocess.run(["rsvg-convert", "-w", str(px), "-h", str(px), t, "-o", png], check=True)
    o = os.path.join(dst, out + ".tga"); os.makedirs(os.path.dirname(o), exist_ok=True)
    Image.open(png).convert("RGBA").save(o)
print("tga", len(JOBS))
