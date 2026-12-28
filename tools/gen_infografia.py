"""Infografías del README (2026-12-23).

  python3 tools/gen_infografia.py docs/POP.png docs/ZEN.png
    -> docs/infografia-pop.jpg, docs/infografia-zen.jpg, docs/circulo-central.png
       y en inglés (README.en.md): docs/infografia-pop-en.jpg,
       docs/infografia-zen-en.jpg, docs/circulo-central-en.png

    -> docs/misiones.jpg: la lista de misiones de cerca, ZEN y POP

docs/POP.png / docs/ZEN.png: capturas (2026-12-27, versión 1.5.0) con la
interfaz de cada estilo. Las cajas de cada panel están en coordenadas de esa
captura. Lo que no es de Ensō (guías, flechas, otros addons) se tapa.
"""
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..")
FONTS = os.path.join(ROOT, "Media", "Fonts")
sys.path.insert(0, HERE)
import gen_logo_enso as logo  # noqa: E402

W = 1920
BG = (13, 16, 20)
TEXT = (232, 237, 242)
DIM = (160, 170, 180)
CYAN = (63, 208, 224)
PINK = (255, 95, 162)
AMBER = (255, 193, 69)


def font(name, size):
    return ImageFont.truetype(os.path.join(FONTS, name), size)


F_TITLE = font("BarlowCondensed-SemiBold.ttf", 54)
F_SUB = font("BarlowCondensed-Medium.ttf", 26)
F_HEAD = font("BarlowCondensed-SemiBold.ttf", 28)
F_BODY = font("FiraSansCondensed-Medium.ttf", 21)
F_NUM = font("BarlowCondensed-SemiBold.ttf", 26)

# (caja en la captura, título, texto)
# "tapar": lo que no es de Ensō (guías, flechas, avisos de otros addons) se
# cubre con el paisaje de al lado: ("espejo", caja, eje x), ("mover", caja,
# dx, dy) o ("liso", caja, color).
POP = {
    "title": "Ensō · estilo POP",
    "sub": "Colores vivos, esquinas redondeadas, letra Nunito y el círculo ANILLO. Sin consola: las barras van sueltas con su etiqueta.",
    "accent": PINK,
    "tapar": [
        ("espejo", (0, 0, 374, 478), 374),
        ("mover", (1190, 14, 1354, 142), 190, 0),
        ("mover", (402, 556, 660, 620), 0, 76),
        ("mover", (614, 1138, 742, 1188), 130, 0),
        ("liso", (30, 1152, 566, 1335), (300, 1148)),
        ("liso", (560, 1182, 590, 1335), (300, 1148)),
    ],
    "items": [
        ([(778, 996, 1112, 1098)], "Player", "Retrato, vida, nivel y experiencia."),
        ([(1210, 975, 1348, 1112)], "Círculo central", "Tu lanzamiento, la amenaza y el estado del personaje. En reposo, el icono de tu clase."),
        ([(1445, 1010, 1768, 1104)], "Target", "Vida, recurso y nivel de tu objetivo, en espejo con Player."),
        ([(1012, 334, 1252, 400), (1018, 506, 1232, 564)], "Placas de nombre", "Barra redondeada con el nivel en un círculo; la de tu objetivo, con borde blanco."),
        ([(2190, 264, 2557, 842)], "Objectives", "Lista de misiones propia: arriba la que estás haciendo, con su avance; luego las de tu zona y las listas para entregar."),
        ([(1182, 858, 1332, 952)], "Range · Aspect", "Distancia al objetivo y tu aspecto o aura; te avisa si te falta (WoW Forever)."),
        ([(1090, 1118, 1468, 1218)], "Recurso y cooldowns", "Tu recurso y las filas del gestor de reutilizaciones de Blizzard, con la piel del estilo."),
        ([(1082, 1264, 1476, 1382)], "Bar 1 · Bar 2", "Barras de acción con su etiqueta, en vez de la consola."),
        ([(938, 1256, 1078, 1382), (1480, 1256, 1620, 1382)], "Extra", "Barras extra a los lados, cada una con su etiqueta."),
        ([(1662, 1200, 1794, 1382)], "Consumables", "Pociones, comida y vendas de tus bolsas, a un clic."),
        ([(1808, 1230, 1998, 1308)], "Ammo", "Munición equipada y cuánta queda (WoW Forever)."),
        ([(2220, 1108, 2557, 1244)], "Meter", "Medidor de daño y curación."),
        ([(0, 1102, 596, 1400)], "Chat", "Chat con pestañas preparadas: General, Party, Whisper, Guild y Loot."),
        ([(2308, 4, 2557, 260)], "Minimap", "Minimapa cuadrado con la zona y el botón Apps."),
        ([(0, 1404, 2557, 1437)], "Data bar", "Profesiones, FPS y latencia, amigos, hermandad, oro, XP, hora, nivel de objeto, durabilidad, volumen, piedra de hogar y micromenú."),
    ],
}

ZEN = {
    "title": "Ensō · estilo ZEN",
    "sub": "Limpio: sin cajas en el HUD, texto blanco con borde negro, barras finas y el círculo central como barra de lanzamiento.",
    "accent": CYAN,
    "tapar": [
        ("mover", (0, 0, 374, 474), 384, 0),
        ("mover", (1190, 4, 1350, 136), 190, 0),
        ("mover", (402, 552, 658, 616), 0, 76),
        ("mover", (846, 452, 876, 476), 40, 0),
        ("mover", (612, 1136, 738, 1178), 0, -60),
    ],
    "items": [
        ([(738, 1066, 1102, 1132)], "Player", "Nombre y nivel fuera de la barra, vida en número y porcentaje, y una barra fina."),
        ([(1212, 943, 1348, 1078)], "Círculo central", "Aro fino con tu lanzamiento, la amenaza y el estado. En reposo, el icono de tu clase."),
        ([(1442, 1066, 1788, 1158)], "Target", "Tu objetivo, en espejo con Player: vida, recurso, nivel y tipo."),
        ([(1804, 474, 2072, 542)], "Placas de nombre", "Barra fina con nivel, nombre y porcentaje encima; dos flechas marcan tu objetivo."),
        ([(2170, 258, 2550, 795)], "Objectives", "Lista de misiones propia, sin fondo: arriba la que estás haciendo, con su círculo; luego las de tu zona y las listas para entregar."),
        ([(1183, 853, 1318, 908)], "Range · Aspect", "Distancia al objetivo y tu aspecto o aura; te avisa si te falta (WoW Forever)."),
        ([(1132, 1084, 1418, 1168)], "Cooldowns y recurso", "Las filas del gestor de reutilizaciones de Blizzard, sueltas junto al círculo, y tu recurso debajo."),
        ([(1085, 1305, 1472, 1385)], "Barras de acción", "Barras 1 y 2, sin cajas ni etiquetas; iconos con esquinas redondeadas."),
        ([(974, 1244, 1078, 1385), (1482, 1250, 1580, 1385)], "Extra", "Barras extra a los lados."),
        ([(1594, 1214, 1718, 1385)], "Consumables", "Pociones, comida y vendas de tus bolsas, a un clic."),
        ([(772, 1216, 932, 1266)], "Ammo", "Munición sin caja: icono redondo, número grande y barra fina (WoW Forever)."),
        ([(1992, 1204, 2550, 1264)], "Meter", "Medidor de daño y curación, sin caja."),
        ([(0, 1128, 590, 1390)], "Chat", "Chat sin caja: solo un velo bajo la línea de escribir."),
        ([(2322, 0, 2550, 246)], "Minimap", "Minimapa cuadrado con el botón Apps."),
        ([(0, 1396, 2550, 1427)], "Data bar", "Sin separadores ni rótulos largos: profesiones, rendimiento, oro, XP, hora, nivel de objeto, durabilidad, volumen, hogar y micromenú."),
    ],
}

# Inglés (2026-12-23): mismas cajas, otros textos (en el mismo orden).
def english(spec, title, sub, texts):
    assert len(texts) == len(spec["items"])
    return dict(spec, title=title, sub=sub,
                items=[(b, t, body) for (b, _, _), (t, body) in zip(spec["items"], texts)])


POP_EN = english(POP, "Ensō · POP style",
    "Bright colours, rounded corners, the Nunito font and the RING circle. No console: the bars stand alone with their label.", [
    ("Player", "Portrait, health, level and experience."),
    ("Central circle", "Your cast, threat and character state. When idle, your class icon."),
    ("Target", "Your target's health, resource and level, mirroring Player."),
    ("Nameplates", "Rounded bar with the level in a circle; your target's has a white border."),
    ("Objectives", "Its own quest list: the quest you are working on at the top with its progress, then your zone's and those ready to turn in."),
    ("Range · Aspect", "Distance to your target and your aspect or aura; it warns you if it's missing (WoW Forever)."),
    ("Resource and cooldowns", "Your resource and the rows of Blizzard's cooldown manager, in the style's skin."),
    ("Bar 1 · Bar 2", "Action bars with their label, instead of the console."),
    ("Extra", "Extra bars on the sides, each with its label."),
    ("Consumables", "Potions, food and bandages from your bags, one click away."),
    ("Ammo", "Equipped ammo and how much is left (WoW Forever)."),
    ("Meter", "Damage and healing meter."),
    ("Chat", "Chat with ready-made tabs: General, Party, Whisper, Guild and Loot."),
    ("Minimap", "Square minimap with the zone and the Apps button."),
    ("Data bar", "Professions, FPS and latency, friends, guild, gold, XP, clock, item level, durability, volume, hearthstone and micro menu."),
])

ZEN_EN = english(ZEN, "Ensō · ZEN style",
    "Clean: no boxes on the HUD, white text with a black outline, thin bars and the central circle as the cast bar.", [
    ("Player", "Name and level outside the bar, health as a number and percentage, and a thin bar."),
    ("Central circle", "A thin ring with your cast, threat and state. When idle, your class icon."),
    ("Target", "Your target, mirroring Player: health, resource, level and type."),
    ("Nameplates", "Thin bar with level, name and percentage above it; two arrows mark your target."),
    ("Objectives", "Its own quest list, no backdrop: the quest you are working on at the top with its circle, then your zone's and those ready to turn in."),
    ("Range · Aspect", "Distance to your target and your aspect or aura; it warns you if it's missing (WoW Forever)."),
    ("Cooldowns and resource", "The rows of Blizzard's cooldown manager, free-standing next to the circle, with your resource below."),
    ("Action bars", "Bars 1 and 2, with no boxes or labels; icons with rounded corners."),
    ("Extra", "Extra bars on the sides."),
    ("Consumables", "Potions, food and bandages from your bags, one click away."),
    ("Ammo", "Ammo with no box: round icon, large number and a thin bar (WoW Forever)."),
    ("Meter", "Damage and healing meter, with no box."),
    ("Chat", "Chat with no box: just a veil under the input line."),
    ("Minimap", "Square minimap with the Apps button."),
    ("Data bar", "No separators or long labels: professions, performance, gold, XP, clock, item level, durability, volume, hearth and micro menu."),
])

# Textos del esquema del círculo
CIRCLE_ES = {
    "title": "El círculo central",
    "sub": "Entre Player y Target. Cada dato tiene su sitio; lo que no te sirva se apaga en HUB › CIRCLE.",
    "hp": "VIDA 64%", "below": "AGGRO: TANQUE · MARGEN 18%", "on_you": "sobre ti", "pet": "mascota",
    "notes": [
        ("Aro exterior", "Tu lanzamiento: ámbar al lanzar, verde azulado al canalizar; blanco tenue el GCD."),
        ("Aro de amenaza", "Sobre tu objetivo: celeste, amarillo desde el 70 %, naranja con ¡BAJA AMENAZA!, rojo si te ataca, verde si tanqueas."),
        ("Aro interior", "El lanzamiento del enemigo: naranja; gris si no se puede cortar. ¡CORTAR! arriba cuando sí."),
        ("Línea lila", "La amenaza de tu mascota."),
        ("Puntos de arriba", "Recurso de clase: combo, runas, poder sagrado… y el vigor montado."),
        ("Centro", "Tu % de amenaza (o TANQUE / AGGRO), arriba la vida del objetivo y abajo el reloj de combate."),
        ("A los lados", "A la izquierda, cuántos enemigos te pegan; a la derecha, la vida de tu mascota."),
        ("Debajo", "Quién tiene el aggro y tu margen; si tanqueas, quién viene segundo."),
    ],
    "pop": "POP · diseño ANILLO", "combat": "En combate", "casting": "Lanzando: tiempo y nombre",
    "pop_note": "Carril grueso, disco grande y el lanzamiento en el color de acento. Lo demás funciona igual que en ZEN.",
}
CIRCLE_EN = {
    "title": "The central circle",
    "sub": "Between Player and Target. Each piece of data has its place; turn off what you don't need in HUB › CIRCLE.",
    "hp": "HEALTH 64%", "below": "AGGRO: TANK · MARGIN 18%", "on_you": "on you", "pet": "pet",
    "notes": [
        ("Outer ring", "Your cast: amber when casting, teal when channelling; faint white for the GCD."),
        ("Threat ring", "On your target: light blue, yellow from 70 %, orange with DROP THREAT!, red if it's on you, green if you're tanking."),
        ("Inner ring", "The enemy's cast: orange; grey if it can't be interrupted. KICK! on top when it can."),
        ("Lilac line", "Your pet's threat."),
        ("Dots on top", "Class resource: combo, runes, holy power… and vigor when mounted."),
        ("Centre", "Your threat % (or TANK / AGGRO), the target's health above and the combat timer below."),
        ("On the sides", "On the left, how many enemies are hitting you; on the right, your pet's health."),
        ("Below", "Who has aggro and your margin; if you're tanking, who is second."),
    ],
    "pop": "POP · RING design", "combat": "In combat", "casting": "Casting: time and name",
    "pop_note": "Thick track, large disc and the cast in the accent colour. Everything else works as in ZEN.",
}


def wrap(d, text, f, width):
    words, lines, cur = text.split(), [], ""
    for w in words:
        t = (cur + " " + w).strip()
        if d.textlength(t, font=f) <= width:
            cur = t
        else:
            lines.append(cur)
            cur = w
    if cur:
        lines.append(cur)
    return lines


def badge(d, x, y, n, col, r=19):
    d.ellipse([x - r - 3, y - r - 3, x + r + 3, y + r + 3], fill=(255, 255, 255))
    d.ellipse([x - r, y - r, x + r, y + r], fill=col)
    s = str(n)
    tw = d.textlength(s, font=F_NUM)
    d.text((x - tw / 2, y - 16), s, font=F_NUM, fill=(13, 16, 20))


def header(im, d, title, sub, accent, y=0, h=130):
    d.rectangle([0, y, W, y + h], fill=BG)
    lg = logo.render(size=88, ring=accent + (255,), dotc=(255, 255, 255, 255))
    im.paste(lg, (36, y + 21), lg)
    d.text((146, y + 18), title, font=F_TITLE, fill=TEXT)
    d.text((148, y + 82), sub, font=F_SUB, fill=DIM)


def load_shot(spec, path, gamma=0.72):
    """La captura sin lo que no es de Ensō y aclarada (se sacó de noche)."""
    shot = Image.open(path).convert("RGB")
    w, h = shot.size
    for how, box, *arg in spec["tapar"]:
        x0, y0, x1, y1 = box
        layer = shot.copy()
        soft = 6
        if how == "espejo":
            part = shot.crop((arg[0], 0, min(w, 2 * arg[0]), h)).transpose(Image.FLIP_LEFT_RIGHT)
            layer.paste(part, (0, 0))
        elif how == "mover":
            layer.paste(shot, (-arg[0], -arg[1]))
        else:
            layer.paste(shot.getpixel(arg[0]), box)
            soft = 0
        # contra el borde de la pantalla no se difumina
        big = Image.new("L", (w + 120, h + 120), 0)
        ImageDraw.Draw(big).rectangle([(x0 or -60) + 60, (y0 or -60) + 60, x1 + 60, y1 + 60], fill=255)
        mask = big.filter(ImageFilter.GaussianBlur(soft)).crop((60, 60, 60 + w, 60 + h))
        shot = Image.composite(layer, shot, mask)
    return shot.point([round(255 * (v / 255) ** gamma) for v in range(256)] * 3)


def closeup(out, zen, pop, k=1.5):
    """ZEN y POP lado a lado, de cerca y sin texto (vale para los dos idiomas)."""
    gap, top = 40, 76
    a, b = [i.resize((round(i.width * k), round(i.height * k)), Image.LANCZOS) for i in (zen, pop)]
    im = Image.new("RGB", (a.width + b.width + 3 * gap, max(a.height, b.height) + top + gap), BG)
    d = ImageDraw.Draw(im)
    x = gap
    for name, part, acc in (("ZEN", a, CYAN), ("POP", b, PINK)):
        d.text((x, 18), name, font=font("BarlowCondensed-SemiBold.ttf", 42), fill=acc)
        mask = Image.new("L", part.size, 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, part.width - 1, part.height - 1], 16, fill=255)
        im.paste(part, (x, top), mask)
        x += part.width + gap
    im.save(out, quality=90, optimize=True)
    print(out, im.size)


def infographic(spec, shot_path, out):
    shot = load_shot(spec, shot_path)
    k = W / shot.width
    sh = round(shot.height * k)
    shot = shot.resize((W, sh), Image.LANCZOS)
    acc = spec["accent"]

    # leyenda: 3 columnas
    cols, colw, pad = 3, (W - 80) // 3, 40
    tmp = ImageDraw.Draw(Image.new("RGB", (10, 10)))
    rows = []
    for i, (_, t, body) in enumerate(spec["items"]):
        lines = wrap(tmp, body, F_BODY, colw - 70)
        rows.append((i + 1, t, lines, 40 + 26 * len(lines) + 18))
    col_items = [rows[c::cols] for c in range(cols)]
    leg_h = max(sum(r[3] for r in ci) for ci in col_items) + 50

    H = 130 + sh + leg_h
    im = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(im)
    header(im, d, spec["title"], spec["sub"], acc)
    im.paste(shot, (0, 130))

    ov = Image.new("RGBA", (W, sh), (0, 0, 0, 0))
    od = ImageDraw.Draw(ov)
    marks = []
    for i, (boxes, _, _) in enumerate(spec["items"]):
        for (x0, y0, x1, y1) in boxes:
            r = [x0 * k, y0 * k, x1 * k, y1 * k]
            r = [max(2, r[0]), max(2, r[1]), min(W - 3, r[2]), min(sh - 3, r[3])]
            od.rounded_rectangle(r, radius=8, outline=acc + (230,), width=3)
            bx = min(max(r[0] + 6, 26), W - 26)
            by = min(max(r[1] - 4, 26), sh - 26)
            marks.append((bx, by, i + 1))
    im.paste(ov, (0, 130), ov)
    for bx, by, n in marks:
        badge(d, bx, by + 130, n, acc)

    y0 = 130 + sh + 34
    for c, ci in enumerate(col_items):
        x, y = pad + c * colw, y0
        for n, t, lines, hgt in ci:
            badge(d, x + 20, y + 18, n, acc, r=17)
            d.text((x + 52, y + 2), t, font=F_HEAD, fill=TEXT)
            for j, ln in enumerate(lines):
                d.text((x + 52, y + 40 + 26 * j), ln, font=F_BODY, fill=DIM)
            y += hgt
    im.save(out, quality=88, optimize=True)
    print(out, im.size)


# ---------------------------------------------------------------------------
# Esquema del círculo central
# ---------------------------------------------------------------------------
def arc(d, c, r, w, frac, col, start=-90):
    if frac <= 0:
        return
    box = [c[0] - r, c[1] - r, c[0] + r, c[1] + r]
    d.arc(box, start, start + 360 * frac, fill=col, width=w)


def ring(d, c, r, w, col):
    d.ellipse([c[0] - r, c[1] - r, c[0] + r, c[1] + r], outline=col, width=w)


def ctext(d, x, y, s, f, col):
    tw = d.textlength(s, font=f)
    d.text((x - tw / 2, y), s, font=f, fill=col)


THREAT = (110, 200, 255)  # celeste: amenaza segura


def on_ring(c, r, deg):
    a = math.radians(deg)  # grados en sentido horario desde arriba
    return c[0] + r * math.sin(a), c[1] - r * math.cos(a)


def circle_zen(d, c, S, T):
    R = S / 2
    d.ellipse([c[0] - R * 0.61, c[1] - R * 0.61, c[0] + R * 0.61, c[1] + R * 0.61], fill=(18, 23, 28))
    ring(d, c, R - 6, 5, (60, 66, 72))                           # carril
    arc(d, c, R - 6, 9, 0.65, (245, 196, 77))                    # tu lanzamiento
    ring(d, c, R * 0.855 - 5, 4, (50, 56, 62))
    arc(d, c, R * 0.855 - 5, 9, 0.60, THREAT)                    # amenaza
    arc(d, c, R * 0.78, 4, 0.45, (178, 140, 255))                # mascota
    arc(d, c, R * 0.70 - 4, 7, 0.40, (255, 140, 50))             # lanzamiento del enemigo
    fb = font("BarlowCondensed-SemiBold.ttf", int(S * 0.2))
    fs = font("BarlowCondensed-Medium.ttf", int(S * 0.075))
    ctext(d, c[0], c[1] - S * 0.13, T["hp"], fs, (200, 205, 210))
    ctext(d, c[0], c[1] - S * 0.08, "60%", fb, (255, 255, 255))
    ctext(d, c[0], c[1] + S * 0.15, "0:42", fs, (200, 205, 210))
    for i in range(5):                                           # recurso de clase
        x = c[0] + (i - 2) * S * 0.075
        col = (245, 196, 77) if i < 3 else (70, 74, 80)
        d.ellipse([x - S * 0.022, c[1] - R - S * 0.11, x + S * 0.022, c[1] - R - S * 0.066], fill=col)
    ctext(d, c[0], c[1] + R + S * 0.03, T["below"], fs, (220, 225, 230))
    fbad = font("BarlowCondensed-SemiBold.ttf", int(S * 0.09))
    for sx, txt, cap, col in ((-1, "3", T["on_you"], (255, 110, 100)), (1, "100%", T["pet"], (178, 140, 255))):
        x = c[0] + sx * (R + S * 0.13 + 20)
        ctext(d, x, c[1] - S * 0.07, txt, fbad, col)
        ctext(d, x, c[1] + S * 0.03, cap, fs, (190, 195, 200))


def circle_pop(d, c, S, casting):
    R = S / 2
    for fr, col in ((1, (58, 45, 82)), (0.955, (58, 45, 82)), (0.91, (58, 45, 82))):
        ring(d, c, R * fr - 4, 7, col)
    d.ellipse([c[0] - R * 0.84, c[1] - R * 0.84, c[0] + R * 0.84, c[1] + R * 0.84], fill=(36, 27, 54))
    fb = font("Nunito-ExtraBold.ttf", int(S * 0.2))
    fs = font("Nunito-Bold.ttf", int(S * 0.085))
    if casting:
        for fr in (1, 0.955, 0.91):
            arc(d, c, R * fr - 4, 8, 0.65, PINK)
        ctext(d, c[0], c[1] - S * 0.12, "1.2", fb, (255, 255, 255))
        ctext(d, c[0], c[1] + S * 0.12, "Aimed Shot", fs, (210, 200, 230))
    else:
        arc(d, c, R * 0.855 - 5, 8, 0.60, THREAT)
        ctext(d, c[0], c[1] - S * 0.12, "60%", fb, (255, 255, 255))
        ctext(d, c[0], c[1] + S * 0.12, "0:42", fs, (210, 200, 230))


def circle_sheet(out, T):
    H = 1080
    im = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(im)
    header(im, d, T["title"], T["sub"], CYAN)
    # panel ZEN con notas
    d.rounded_rectangle([30, 160, 1290, 1050], radius=22, fill=(20, 24, 29))
    d.text((60, 180), "ZEN", font=F_HEAD, fill=CYAN)
    c, S = (660, 600), 380
    circle_zen(d, c, S, T)
    R = S / 2
    side_x = R + S * 0.13 + 20
    notes = [
        # (punto, lado, y del texto, título, texto) · derecha: de arriba abajo
        (on_ring(c, R - 6, 40), 1, 230, *T["notes"][0]),
        (on_ring(c, R * 0.855 - 5, 80), 1, 400, *T["notes"][1]),
        (on_ring(c, R * 0.70 - 4, 130), 1, 640, *T["notes"][2]),
        (on_ring(c, R * 0.78, 150), 1, 800, *T["notes"][3]),
        # izquierda
        ((c[0] - S * 0.15, c[1] - R - S * 0.088), -1, 230, *T["notes"][4]),
        ((c[0] - S * 0.16, c[1] - S * 0.02), -1, 400, *T["notes"][5]),
        ((c[0] - side_x - 40, c[1] + S * 0.02), -1, 600, *T["notes"][6]),
        ((c[0] - S * 0.45, c[1] + R + S * 0.095), -1, 800, *T["notes"][7]),
    ]
    for (px, py), side, ty, t, body in notes:
        tx = 1000 if side > 0 else 60
        lines = wrap(d, body, F_BODY, 270)
        ax = tx - 14 if side > 0 else tx + 290
        d.line([(px, py), (ax, ty + 16)], fill=(90, 100, 110), width=2)
        d.ellipse([px - 5, py - 5, px + 5, py + 5], fill=CYAN)
        d.text((tx, ty), t, font=F_HEAD, fill=TEXT)
        for j, ln in enumerate(lines):
            d.text((tx, ty + 36 + 25 * j), ln, font=F_BODY, fill=DIM)
    # panel POP
    d.rounded_rectangle([1320, 160, 1890, 1050], radius=22, fill=(42, 31, 61))
    d.text((1350, 180), T["pop"], font=F_HEAD, fill=PINK)
    circle_pop(d, (1605, 400), 260, False)
    ctext(d, 1605, 548, T["combat"], F_HEAD, TEXT)
    circle_pop(d, (1605, 750), 260, True)
    ctext(d, 1605, 898, T["casting"], F_HEAD, TEXT)
    for j, ln in enumerate(wrap(d, T["pop_note"], F_BODY, 500)):
        ctext(d, 1605, 950 + 25 * j, ln, F_BODY, (214, 200, 238))
    # momentos
    im.save(out, optimize=True)
    print(out, im.size)


def main():
    if len(sys.argv) < 3:
        print(__doc__)
        return
    docs = os.path.join(ROOT, "docs")
    infographic(POP, sys.argv[1], os.path.join(docs, "infografia-pop.jpg"))
    infographic(ZEN, sys.argv[2], os.path.join(docs, "infografia-zen.jpg"))
    circle_sheet(os.path.join(docs, "circulo-central.png"), CIRCLE_ES)
    infographic(POP_EN, sys.argv[1], os.path.join(docs, "infografia-pop-en.jpg"))
    infographic(ZEN_EN, sys.argv[2], os.path.join(docs, "infografia-zen-en.jpg"))
    circle_sheet(os.path.join(docs, "circulo-central-en.png"), CIRCLE_EN)
    closeup(os.path.join(docs, "misiones.jpg"),
            load_shot(ZEN, sys.argv[2]).crop((2130, 250, 2552, 833)),
            load_shot(POP, sys.argv[1]).crop((2137, 262, 2559, 845)))


if __name__ == "__main__":
    main()
