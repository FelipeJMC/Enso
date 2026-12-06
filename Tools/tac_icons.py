# Iconos tácticos de CX-1 (rejilla 24). Elementos: (tipo, d, acento)
#   tipo "l" = trazo, "f" = relleno
ICONS = [
 ("MOUNT", "magnet", [("l","M6 3 V13 L9 19 H15 L18 13 V3",0),("l","M4 3 H8",1),("l","M16 3 H20",1)],
   ["M4.2 9 H7.8","M16.2 9 H19.8","M12 17.2 V20.8"]),
 ("HEARTH", "house", [("l","M3 11 L12 3 L21 11",0),("l","M5 9.5 V21 H19 V9.5",0),("l","M10 21 V15 H14 V21",1)],
   ["M3.2 16 H6.8","M17.2 16 H20.8"]),
 ("MAP", "map", [("l","M3 5 L9 3 L15 5 L21 3 V19 L15 21 L9 19 L3 21 Z",0),("l","M9 3 V19",0),("l","M15 5 V21",0),("f","M12 9.2 L14.3 11.5 L12 13.8 L9.7 11.5 Z",1)],
   ["M6 1.5 V6","M18 17.5 V22.5"]),
 ("BAGS", "briefcase", [("l","M3 9 H21 V20 H3 Z",0),("l","M5 9 L7 5 H17 L19 9",0),("l","M10 13.5 H14",1)],
   ["M1.2 15 H4.8","M19.2 15 H22.8"]),
 ("HUB-1", "settings", [("l","M6 3 V21",0),("l","M12 3 V21",0),("l","M18 3 V21",0),("f","M3.5 13 H8.5 V17 H3.5 Z",1),("f","M9.5 6 H14.5 V10 H9.5 Z",1),("f","M15.5 10 H20.5 V14 H15.5 Z",1)],
   ["M4.2 7.5 H7.8","M10.2 15 H13.8","M16.2 18 H19.8"]),
 ("CLICK", None, [("l","M3 8 V3 H8",0),("l","M16 3 H21 V8",0),("l","M21 16 V21 H16",0),("l","M8 21 H3 V16",0),("f","M9 6.5 L17.5 14.6 H13.2 L15.6 19.3 L13.8 20.2 L11.4 15.5 L9 18 Z",1)],
   []),
 ("APPS", "layout_grid", [("l","M4 4 H10 V10 H4 Z",0),("l","M14 4 H20 V10 H14 Z",0),("l","M4 14 H10 V20 H4 Z",0),("l","M14 14 H20 V17.5 L17.5 20 H14 Z",1)],
   []),
 ("DRAWER", "archive", [("l","M3 4 H21 V20 H3 Z",0),("l","M3 12 H21",0),("l","M10 8 H14",0),("l","M10 16 H14",1)],
   ["M1.2 8 H4.8","M19.2 16 H22.8"]),
 ("MOVE", "move", [("l","M12 3 V21",0),("l","M3 12 H21",0),("l","M9 6 L12 3 L15 6",0),("l","M9 18 L12 21 L15 18",0),("l","M6 9 L3 12 L6 15",0),("l","M18 9 L21 12 L18 15",0),("f","M10.2 10.2 H13.8 V13.8 H10.2 Z",1)],
   []),
 ("CAL", "calendar", [("l","M3 6 H21 V20 H3 Z",0),("l","M3 10.5 H21",0),("l","M8 3 V7.5",0),("l","M16 3 V7.5",0),("f","M6.5 13 H10 V16.5 H6.5 Z",1),("f","M14 13 H17.5 V16.5 H14 Z",0)],
   ["M1.2 15 H4.8","M19.2 15 H22.8"]),
 ("MENU", "menu", [("l","M9 6 H21",0),("l","M9 12 H21",0),("l","M9 18 H21",0),("f","M3 4.5 H6 V7.5 H3 Z",1),("f","M3 10.5 H6 V13.5 H3 Z",0),("f","M3 16.5 H6 V19.5 H3 Z",0)],
   ["M15 4.2 V7.8","M15 10.2 V13.8","M15 16.2 V19.8"]),
]

def svg(icon, style, ink="#ededed", acc="#FF7A1A", size=None, uid="x", only=None):
    """style: A línea · B stencil · C línea + acento. only: None | 'main' | 'accent' (para TGA)"""
    name, _, els, gaps = icon
    sw = 2.8 if style == "B" else 2
    out = []
    mask = ""
    if style == "B" and gaps:
        mid = "m%s%s" % (uid, name.replace("-", ""))
        mask = '<mask id="%s" maskUnits="userSpaceOnUse" x="0" y="0" width="24" height="24"><rect width="24" height="24" fill="#fff"/>%s</mask>' % (
            mid, "".join('<path d="%s" stroke="#000" stroke-width="1.5" fill="none"/>' % g for g in gaps))
        out.append('<g mask="url(#%s)">' % mid)
    for kind, d, a in els:
        isacc = style == "C" and a
        if only == "main" and isacc: continue
        if only == "accent" and not isacc: continue
        col = acc if isacc else ink
        if kind == "l":
            out.append('<path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-linecap="square" stroke-linejoin="miter"/>' % (d, col, sw))
        else:
            out.append('<path d="%s" fill="%s"/>' % (d, col))
    if mask: out.append("</g>")
    sz = ' width="%d" height="%d"' % (size, size) if size else ""
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"%s aria-hidden="true">%s%s</svg>' % (sz, mask, "".join(out))
