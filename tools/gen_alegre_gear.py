# Iconos de ranura de equipo para CP-1 ALEGRE (arte propio, rejilla 24). v2: más detalle.
# Elementos: (tipo, datos, acento)
#   "s" = forma cerrada: contorno + relleno suave · "l" = trazo principal · "d" = trazo fino de detalle
#   "f" = relleno sólido · "c" = círculo trazo (cx, cy, r) · "sc" = círculo con relleno suave · "fc" = círculo relleno
# Capas para TGA: main (s/l/d/c/sc contorno + fc), fill (relleno suave de s/sc), accent (lo marcado con 1)
# Uso:
#   python3 tools/gen_alegre_gear.py sheet <salida.svg>   → hoja de prueba (las 3 variantes)
#   python3 tools/gen_alegre_gear.py svgs <carpeta>       → un SVG por icono y capa para pasar a TGA

import sys, os

ICONS = [
 ("head", "Cabeza", [
   ("s", "M5 15.5 V11 C5 6.6 8.1 3.5 12 3.5 C15.9 3.5 19 6.6 19 11 V15.5 L17.2 19.8 C15.6 20.6 13.8 21 12 21 C10.2 21 8.4 20.6 6.8 19.8 Z", 0),
   ("d", "M12 3.5 V9.4 M5.3 9.2 C8 8.4 16 8.4 18.7 9.2 M12 13 V19.6", 0),
   ("l", "M7 11.6 H10.4 M13.6 11.6 H17", 1),
   ("x", (9.2, 15.2, 0.75), 0), ("x", (9.2, 17.3, 0.75), 0), ("x", (14.8, 15.2, 0.75), 0), ("x", (14.8, 17.3, 0.75), 0)]),
 ("neck", "Cuello", [
   ("l", "M4.5 3.5 C5 10 8.3 13.2 12 13.2 C15.7 13.2 19 10 19.5 3.5", 0),
   ("d", "M6.2 3.5 C6.7 9 9.1 11.7 12 11.7 C14.9 11.7 17.3 9 17.8 3.5", 0),
   ("s", "M12 13.2 L15.4 16.9 L12 21.2 L8.6 16.9 Z", 0),
   ("f", "M12 15.1 L13.7 17 L12 19.2 L10.3 17 Z", 1),
   ("fc", (12, 13, 1.1), 0)]),
 ("shoulder", "Hombros", [
   ("s", "M3 13.4 C3 7.6 7.2 4 12.6 4 C17 4 20.4 6.6 21 10.4 C17.4 9.6 14 10.2 11 12.2 C8.2 14 6.2 16.6 5.6 19.4 C3.9 17.8 3 15.7 3 13.4 Z", 0),
   ("s", "M5.6 19.4 C6.2 16.6 8.2 14 11 12.2 C14 10.2 17.4 9.6 21 10.4 L20.8 13.4 C17.8 12.8 15 13.4 12.6 15 C10.4 16.5 8.9 18.6 8.5 21 Z", 0),
   ("d", "M5.2 15.2 C5.6 10.6 8.8 7.2 13.2 6.8 C15.4 6.6 17.4 7.2 18.8 8.4", 0),
   ("s", "M14.2 4.1 L16.6 1.2 L17.2 4.7 Z", 1),
   ("fc", (7.6, 9.4, 0.8), 1), ("fc", (10.6, 15.6, 0.75), 1), ("fc", (17.8, 12.2, 0.75), 1)]),
 ("back", "Espalda", [
   ("s", "M8 3.5 H16 L17.4 7.2 L20.4 20 L16.2 18.4 L12 20.6 L7.8 18.4 L3.6 20 L6.6 7.2 Z", 0),
   ("l", "M6.6 7.2 C9 8.4 15 8.4 17.4 7.2", 0),
   ("d", "M9.6 10.2 L8.4 17.4 M12 10 V19.4 M14.4 10.2 L15.6 17.4", 0),
   ("d", "M10.3 7.9 H13.7", 1),
   ("fc", (9.2, 7.9, 1.15), 1), ("fc", (14.8, 7.9, 1.15), 1)]),
 ("chest", "Pecho", [
   ("s", "M7.5 3.5 L4 5.5 V12 C4 16 7.6 19.6 12 21 C16.4 19.6 20 16 20 12 V5.5 L16.5 3.5 C15.5 5.3 13.9 6.3 12 6.3 C10.1 6.3 8.5 5.3 7.5 3.5 Z", 0),
   ("d", "M6.2 13.2 C9.4 14.7 14.6 14.7 17.8 13.2 M8 16.9 C10.5 17.9 13.5 17.9 16 16.9 M12 11.8 V20.4", 0),
   ("f", "M12 7.2 L13.8 9.4 L12 11.6 L10.2 9.4 Z", 1),
   ("fc", (6.1, 6.6, 0.7), 0), ("fc", (17.9, 6.6, 0.7), 0)]),
 ("shirt", "Camisa", [
   ("s", "M8.5 3.5 L3.5 6.5 L5.5 10.5 L7.5 9.5 V20.5 H16.5 V9.5 L18.5 10.5 L20.5 6.5 L15.5 3.5 C14.6 5.2 13.4 6 12 6 C10.6 6 9.4 5.2 8.5 3.5 Z", 0),
   ("d", "M12 6 V20.5 M4.4 8.4 L6.4 7.4 M19.6 8.4 L17.6 7.4", 0),
   ("fc", (12, 9, 0.6), 1), ("fc", (12, 12, 0.6), 1), ("fc", (12, 15, 0.6), 1),
   ("l", "M13.8 11.2 H16 V13.6 H13.8 Z", 1)]),
 ("tabard", "Tabardo", [
   ("s", "M6 3.5 H18 V17.2 L12 21 L6 17.2 Z", 0),
   ("l", "M6 6.6 H18", 0),
   ("d", "M8 6.6 V16.2 L12 18.6 L16 16.2 V6.6", 0),
   ("f", "M12 9 L14.6 10 V12.6 C14.6 14.2 13.4 15.2 12 15.8 C10.6 15.2 9.4 14.2 9.4 12.6 V10 Z", 1)]),
 ("wrist", "Muñecas", [
   ("s", "M6.6 4 H17.4 L16.2 20 H7.8 Z", 0),
   ("l", "M6.9 8 H17.1 M7.5 16 H16.5", 0),
   ("d", "M9.2 9.6 L14.8 14.4 M14.8 9.6 L9.2 14.4 M7.1 5.8 H16.9 M7.6 18.2 H16.4", 0),
   ("fc", (12, 12, 1.5), 1)]),
 ("hands", "Manos", [
   ("s", "M8 10.5 V5.6 C8 4.4 9.8 4.4 9.8 5.6 V4.5 C9.8 3.3 11.6 3.3 11.6 4.5 V4.9 C11.6 3.7 13.4 3.7 13.4 4.9 V6.2 C13.4 5 15.2 5 15.2 6.2 V10.5 Z", 0),
   ("d", "M9.8 6.2 V10.5 M11.6 5.4 V10.5 M13.4 6.6 V10.5", 0),
   ("s", "M8 10.5 V12.6 L5.6 10.6 C4.8 9.9 3.6 10.9 4.3 11.8 L8 16.4 V17.6 H15.2 V10.5 Z", 0),
   ("s", "M7.2 17.6 H16 L16.8 21 H6.4 Z", 0),
   ("d", "M8.4 7.6 H9.4 M10.2 6.8 H11.2 M12 7 H13 M13.8 8.2 H14.8", 0),
   ("fc", (11.6, 19.3, 0.9), 1)]),
 ("waist", "Cintura", [
   ("s", "M9 9.5 H2.5 V14.5 H9 Z", 0),
   ("s", "M15 9.5 H20.4 L22 12 L20.4 14.5 H15 Z", 0),
   ("d", "M3.8 11 H9 M3.8 13 H9", 0),
   ("x", (17.2, 12, 0.75), 0), ("x", (19.2, 12, 0.75), 0),
   ("s", "M9 7.2 H15 V16.8 H9 Z", 1),
   ("d", "M10.7 8.9 H13.3 V15.1 H10.7 Z", 1),
   ("l", "M12 10.4 V13.6", 1)]),
 ("legs", "Piernas", [
   ("s", "M6.5 3.5 H17.5 L19 20.5 H14 L12 10.5 L10 20.5 H5 Z", 0),
   ("l", "M6.3 6.4 H17.7", 0),
   ("d", "M12 6.4 V10.5 M5.7 17.8 H10.5 M13.5 17.8 H18.3", 0),
   ("sc", (8.4, 13.8, 1.5), 1), ("sc", (15.6, 13.8, 1.5), 1)]),
 ("feet", "Pies", [
   ("s", "M7.5 3.5 H14 V12.5 L18.8 14.4 C20.2 15 21 16 21 17.6 V20.5 H7.5 Z", 0),
   ("l", "M7.5 6.5 H14", 0),
   ("d", "M9.4 9 H12.2 M9.4 11.2 H12.2 M14 12.5 L13.2 17.8 M16.8 13.6 L16.2 17.8", 0),
   ("l", "M7.5 17.8 H21", 1)]),
 ("finger", "Anillo", [
   ("sc", (12, 15.4, 5.6), 0),
   ("d", "M12 11.2 A4.2 4.2 0 1 1 11.99 11.2", 0),
   ("s", "M8.8 6.8 L10.4 4 H13.6 L15.2 6.8 L12 9.8 Z", 0),
   ("f", "M10.7 6.6 L11.5 5.2 H12.5 L13.3 6.6 L12 8.1 Z", 1),
   ("d", "M17.4 3.6 L18.6 2.4 M18.2 6 H19.8", 1)]),
 ("trinket", "Abalorio", [
   ("sc", (12, 13.8, 6.8), 0),
   ("d", "M12 8.6 A5.2 5.2 0 1 1 11.99 8.6", 0),
   ("c", (12, 4.2, 1.5), 0),
   ("l", "M12 5.7 V7", 0),
   ("f", "M12 9.8 L13.1 12.7 L16 13.8 L13.1 14.9 L12 17.8 L10.9 14.9 L8 13.8 L10.9 12.7 Z", 1)]),
 ("empty", "Vacío", [
   ("d", "M5 8 V5 H8 M16 5 H19 V8 M19 16 V19 H16 M8 19 H5 V16", 0),
   ("l", "M12 8.5 V15.5 M8.5 12 H15.5", 0)]),
 ("sword", "Espada", [
   ("s", "M20.5 3.5 V7.5 L11 17 L7 13 L16.5 3.5 Z", 0),
   ("d", "M18.6 5.4 L10 14", 0),
   ("s", "M5 11.4 L6.4 10 L14 17.6 L12.6 19 Z", 0),
   ("l", "M7.6 16.4 L4.8 19.2", 0),
   ("d", "M5.8 16.6 L7.4 18.2", 0),
   ("fc", (3.9, 20.1, 1.5), 1), ("fc", (9.5, 14.5, 0.9), 1)]),
 ("axe", "Hacha", [
   ("l", "M3.8 20.6 L16.8 7.6", 0),
   ("d", "M5.2 17.8 L6.6 19.2 M6.6 16.4 L8 17.8", 0),
   ("s", "M12.6 6.6 C14 3.4 18.4 2.4 21.2 4.8 C21.8 8 20.6 11.2 17.4 11.4 Z", 0),
   ("d", "M15.2 5.4 C17.2 4.4 19.4 4.8 20.4 6.2", 0),
   ("s", "M12.4 6.4 L9.2 4.2 L10.6 7.6 Z", 0),
   ("fc", (16.2, 7.6, 1.1), 1)]),
 ("mace", "Maza", [
   ("l", "M4 20.5 L12.6 11.9", 0),
   ("d", "M5.4 17.8 L6.8 19.2 M6.8 16.4 L8.2 17.8", 0),
   ("sc", (15.5, 8.5, 4.1), 0),
   ("l", "M15.5 2.2 V4.4 M21.8 8.5 H19.6 M20 4 L18.4 5.6 M11 4 L12.6 5.6 M20 13 L18.4 11.4", 0),
   ("d", "M15.5 6.1 A2.4 2.4 0 1 1 15.49 6.1", 0),
   ("fc", (15.5, 8.5, 1.2), 1)]),
 ("dagger", "Daga", [
   ("s", "M12 2.5 L14.2 5.5 V13 H9.8 V5.5 Z", 0),
   ("d", "M12 4.8 V12", 0),
   ("s", "M6.6 13 H17.4 L16.4 14.6 H7.6 Z", 0),
   ("l", "M12 14.6 V18.8", 0),
   ("fc", (12, 20.4, 1.5), 1)]),
 ("fist", "Puño", [
   ("s", "M5 11 H18 V15.5 C18 17.8 16.4 19 14.5 19 H8.5 C6.6 19 5 17.8 5 15.5 Z", 0),
   ("s", "M6.8 11 L8.6 3.4 L9.2 11 Z", 0),
   ("s", "M10.8 11 L12.3 2.4 L13 11 Z", 0),
   ("s", "M14.8 11 L16.2 3.4 L16.8 11 Z", 0),
   ("fc", (8.6, 15, 1.1), 1), ("fc", (11.5, 15, 1.1), 1), ("fc", (14.4, 15, 1.1), 1)]),
 ("glaive", "Guja", [
   ("s", "M3.5 4.5 C10.5 4 15.6 8.4 16 15 L13 13.6 C12 9.8 8.8 6.8 3.5 4.5 Z", 0),
   ("d", "M6.2 5.4 C10.2 6 13.2 8.8 14.6 12.6", 0),
   ("l", "M14.6 14.4 L20.4 20.2", 0),
   ("d", "M16.6 17.6 L17.6 16.6 M18 19 L19 18", 0),
   ("l", "M18 13.6 L13.8 17.8", 1)]),
 ("staff", "Bastón", [
   ("l", "M4.5 21 L15.2 8.8", 0),
   ("d", "M6.6 17.4 L8 18.6 M7.8 16 L9.2 17.2", 0),
   ("sc", (17.4, 6.4, 2.9), 1),
   ("l", "M14.6 8.6 C13 7.6 12.8 5 14.2 3.6 M20 9.2 C21.4 8 21.6 5.4 20.4 4", 0),
   ("fc", (16.6, 5.6, 0.8), 0),
   ("d", "M21.6 1.6 V3.2 M20.8 2.4 H22.4", 1)]),
 ("polearm", "Asta", [
   ("l", "M3.5 20.5 L15.8 8.2", 0),
   ("s", "M15.8 8.2 L15.2 5.4 L20.6 3.4 L18.6 8.8 Z", 0),
   ("s", "M16.4 9.8 C17.6 12.2 19.8 13 21.2 12.2 L18.2 7.6 Z", 0),
   ("d", "M17.6 6.6 L19.4 4.8", 0),
   ("l", "M11.2 10.8 L13.2 12.8", 1)]),
 ("bow", "Arco", [
   ("s", "M6.5 3 C15.5 5.5 15.5 18.5 6.5 21 C12.8 17.2 12.8 6.8 6.5 3 Z", 0),
   ("d", "M6.5 3 V21", 0),
   ("l", "M3 12 H17.5", 0),
   ("d", "M3 12 L4.8 10.4 M3 12 L4.8 13.6 M4.8 12 L6.6 10.4 M4.8 12 L6.6 13.6", 0),
   ("s", "M17 9.6 L20.6 12 L17 14.4 Z", 1)]),
 ("gun", "Rifle", [
   ("s", "M2.5 11 L6.5 9 H21.5 V11.6 H11 L10 13.6 H7.4 L4.4 17 H2.5 Z", 0),
   ("d", "M8 13.6 C8 15 8.8 15.6 9.8 15.4 M18.4 9 V11.6 M3.8 12.6 L7 11.2", 0),
   ("s", "M11 6.2 H17 V8.2 H11 Z", 1),
   ("d", "M12.4 8.2 V9 M15.6 8.2 V9", 1)]),
 ("crossbow", "Ballesta", [
   ("s", "M10.8 4.6 H13.2 V18.6 L12 21 L10.8 18.6 Z", 0),
   ("l", "M3.5 9.5 C7.5 6.3 16.5 6.3 20.5 9.5", 0),
   ("d", "M3.5 9.5 L12 14 L20.5 9.5 M13.2 15.4 L14.8 16.6", 0),
   ("s", "M10.4 5.2 L12 2.6 L13.6 5.2 Z", 1)]),
 ("wand", "Varita", [
   ("s", "M3.8 18.8 L13.6 9.2 L14.8 10.4 L5.2 20.2 Z", 0),
   ("d", "M5.4 16.4 L7.6 18.6 M6.6 15.2 L8.8 17.4", 0),
   ("f", "M17.5 2.6 L18.6 5.3 L21.4 5.6 L19.3 7.5 L19.9 10.3 L17.5 8.8 L15.1 10.3 L15.7 7.5 L13.6 5.6 L16.4 5.3 Z", 1),
   ("d", "M21.6 1.8 L22.6 0.8 M22 10.6 L23 11.6 M13.2 2 L12.2 1", 1)]),
 ("shield", "Escudo", [
   ("s", "M12 3 L20 6 V11.5 C20 16.2 16.6 19.6 12 21 C7.4 19.6 4 16.2 4 11.5 V6 Z", 0),
   ("d", "M12 5 L18.2 7.3 V11.5 C18.2 15.2 15.6 18 12 19.1 C8.4 18 5.8 15.2 5.8 11.5 V7.3 Z", 0),
   ("c", (12, 11.6, 2.6), 0),
   ("fc", (12, 11.6, 1.2), 1),
   ("fc", (8, 8.6, 0.6), 0), ("fc", (16, 8.6, 0.6), 0), ("fc", (12, 16.6, 0.6), 0)]),
 ("tome", "Libro", [
   ("s", "M5.5 19 V5.5 C5.5 4.4 6.4 3.5 7.5 3.5 H18.5 V21 H7.5 C6.4 21 5.5 20.1 5.5 19 Z", 0),
   ("l", "M5.5 19 C5.5 17.9 6.4 17 7.5 17 H18.5", 0),
   ("d", "M7.5 19 H18.5 M9 5.8 H15.8 V14.6 H9 Z", 0),
   ("f", "M12.4 7.4 L14.2 10.2 L12.4 13 L10.6 10.2 Z", 1)]),
 ("orb", "Orbe", [
   ("sc", (12, 9.6, 6), 0),
   ("d", "M8.8 9.6 C8.8 7.6 10.4 6.2 12.4 6.4", 0),
   ("fc", (9.6, 7.2, 0.8), 0),
   ("s", "M8 15.2 L9.5 20.5 H14.5 L16 15.2 C14.8 15.8 13.4 16.1 12 16.1 C10.6 16.1 9.2 15.8 8 15.2 Z", 1),
   ("d", "M19 3.6 L20 2.6 M19.8 6 H21.2", 1)]),
]

STATS = {
 "int": [("l", "M3 5.5 C6 4.5 9.5 4.8 12 6.5 C14.5 4.8 18 4.5 21 5.5 V19 C18 18 14.5 18.3 12 20 C9.5 18.3 6 18 3 19 Z M12 6.5 V20", 0)],
 "vers": [("l", "M12 3 L20 6 V11.5 C20 16.2 16.6 19.6 12 21 C7.4 19.6 4 16.2 4 11.5 V6 Z", 0), ("l", "M8.5 12 L11 14.5 L15.5 9.5", 0)],
 "mast": [("l", "M3.5 8 L7.5 12 L12 5 L16.5 12 L20.5 8 L19 18.5 H5 Z", 0)],
 "haste": [("l", "M13.5 2.5 L5.5 13.5 H11.5 L10.5 21.5 L18.5 10.5 H12.5 Z", 0)],
 "crit": [("l", "M12 2.5 L14 10 L21.5 12 L14 14 L12 21.5 L10 14 L2.5 12 L10 10 Z", 0)],
}

TABS = {
 "gear": [("c", (12, 8, 4), 0), ("l", "M4.5 20.5 C4.5 16 8 13.5 12 13.5 C16 13.5 19.5 16 19.5 20.5", 0)],
 "sets": [("l", "M12 3 L21 8 L12 13 L3 8 Z M3 12.5 L12 17.5 L21 12.5 M3 16.5 L12 21.5 L21 16.5", 0)],
 "titles": [("l", "M5 21 V3.5 H18.5 L16 7.5 L18.5 11.5 H5", 0)],
 "money": [("c", (9.5, 9.5, 6), 0), ("l", "M15.6 9.9 A6 6 0 1 1 9.9 15.6", 0)],
 "alts": [("c", (9, 8, 3.5), 0), ("l", "M2.5 19.5 C2.5 15.6 5.4 13.5 9 13.5 C12.6 13.5 15.5 15.6 15.5 19.5", 0), ("l", "M15.5 4.6 A3.5 3.5 0 0 1 15.5 11.4 M18 13.8 C20.2 14.6 21.5 16.6 21.5 19.5", 0)],
 "bis": [("l", "M7 3.5 H17 V9 C17 12 14.8 14 12 14 C9.2 14 7 12 7 9 Z M12 14 V18 M8 20.5 H16 M7 5.5 H4 V7.5 C4 9.4 5.4 10.5 7 10.5 M17 5.5 H20 V7.5 C20 9.4 18.6 10.5 17 10.5", 0)],
 "rep": [("c", (12, 12, 8.5), 0), ("l", "M12 7 L13.5 10.4 L17 10.7 L14.3 13 L15.1 16.5 L12 14.6 L8.9 16.5 L9.7 13 L7 10.7 L10.5 10.4 Z", 0)],
 "blizz": [("c", (12, 12, 3), 0), ("l", "M12 3 V6 M12 18 V21 M3 12 H6 M18 12 H21 M5.6 5.6 L7.8 7.8 M16.2 16.2 L18.4 18.4 M5.6 18.4 L7.8 16.2 M16.2 7.8 L18.4 5.6", 0)],
}


def els_svg(els, main, acc, sw, only=None, fillmain=None, soft=0.16):
    """soft: opacidad del relleno suave de las formas "s"/"sc" (fillmain: color del relleno; por defecto el del trazo)"""
    out = []
    dw = sw * 0.62
    for kind, d, a in els:
        if only == "main" and a: continue
        if only == "accent" and not a: continue
        col = acc if a else main
        fcol = (fillmain or col) if not a else col
        fill_s = 'fill="%s" fill-opacity="%s"' % (fcol, soft if only != "fill" else 1)
        if only == "fill" and kind not in ("s", "sc"): continue
        if kind in ("l", "d"):
            out.append('<path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round"%s/>'
                       % (d, col, sw if kind == "l" else dw, ' stroke-opacity=".8"' if kind == "d" else ""))
        elif kind == "s":
            if only == "fill":
                out.append('<path d="%s" fill="#fff"/>' % d); continue
            out.append('<path d="%s" %s stroke="%s" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round"/>' % (d, fill_s, col, sw))
        elif kind == "f":
            out.append('<path d="%s" fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round"/>' % (d, col, col, sw * 0.4))
        elif kind in ("c", "sc"):
            cx, cy, r = d
            if only == "fill":
                out.append('<circle cx="%s" cy="%s" r="%s" fill="#fff"/>' % (cx, cy, r)); continue
            f = fill_s if kind == "sc" else 'fill="none"'
            out.append('<circle cx="%s" cy="%s" r="%s" %s stroke="%s" stroke-width="%s"/>' % (cx, cy, r, f, col, sw))
        elif kind in ("fc", "x"):
            cx, cy, r = d
            out.append('<circle cx="%s" cy="%s" r="%s" fill="%s"/>' % (cx, cy, r, col))
    return "".join(out)


def icon(els, size, main, acc=None, sw=1.7, fillmain=None, extra="", soft=0.16):
    return ('<svg width="%d" height="%d" viewBox="0 0 24 24" aria-hidden="true" style="display:block%s">%s</svg>'
            % (size, size, extra, els_svg(els, main, acc or main, sw, fillmain=fillmain, soft=soft)))


# ---------------------------------------------------------------------------
# Estilo SÓLIDO (2026-12-11, elegido para ALEGRE): silueta rellena y gruesa con
# los detalles recortados (máscara). Capa main = silueta con huecos donde va el
# acento; capa acc = el acento, que se pinta aparte con otro color.
# ---------------------------------------------------------------------------
SW_SOLID = 1.9   # grosor de los trazos "l"/"c"
GAP = 0.8        # separación (hueco) entre piezas superpuestas
CUT = 0.95       # grosor de los cortes de detalle "d"


def _shape(kind, d, paint, width, fill=True):
    if kind in ("s", "f"):
        return '<path d="%s" fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round" stroke-linecap="round"/>' % (
            d, paint if fill else "none", paint, width)
    if kind in ("l", "d"):
        return '<path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-linejoin="round" stroke-linecap="round"/>' % (d, paint, width)
    cx, cy, r = d
    if kind in ("sc", "fc"):
        return '<circle cx="%s" cy="%s" r="%s" fill="%s" stroke="%s" stroke-width="%s"/>' % (cx, cy, r, paint if fill else "none", paint, width)
    return '<circle cx="%s" cy="%s" r="%s" fill="none" stroke="%s" stroke-width="%s"/>' % (cx, cy, r, paint, width)


def _base_w(kind):
    return {"s": 1.2, "f": 0.5, "sc": 1.2, "fc": 0.01, "x": 0.01, "l": SW_SOLID, "c": SW_SOLID, "d": CUT}[kind]


def solid_parts(els):
    """devuelve (mask_main, acc_body) en blanco/negro"""
    m, a = [], []
    for kind, d, acc in els:
        w = _base_w(kind)
        if kind == "d" and not acc:
            m.append(_shape("d", d, "#000", CUT))
            continue
        if kind == "x":
            m.append(_shape("fc", d, "#000", 0.01))
            continue
        # hueco alrededor de la pieza (la separa de lo que hay debajo)
        m.append(_shape(kind, d, "#000", w + GAP * 2, fill=True))
        if acc:
            a.append(_shape(kind, d, "#fff", w))
        else:
            m.append(_shape(kind, d, "#fff", w))
    return "".join(m), "".join(a)


_uid = [0]


def solid_svg(els, main, acc, ns=False):
    _uid[0] += 1
    mid = "gm%d" % _uid[0]
    mk, ab = solid_parts(els)
    ab = ab.replace("#fff", acc)
    return ('<mask id="%s" maskUnits="userSpaceOnUse" x="0" y="0" width="24" height="24"><rect width="24" height="24" fill="#000"/>%s</mask>'
            '<rect width="24" height="24" fill="%s" mask="url(#%s)"/>%s' % (mid, mk, main, mid, ab))


def solid_icon(els, size, main, acc, extra=""):
    return ('<svg width="%d" height="%d" viewBox="0 0 24 24" aria-hidden="true" style="display:block%s">%s</svg>'
            % (size, size, extra, solid_svg(els, main, acc)))


def by_key(k):
    for i in ICONS:
        if i[0] == k: return i
    raise KeyError(k)


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "sheet"
    if mode == "sheet":
        cell = 72
        cols = 15
        rows_per = 2
        W = cols * cell + 20
        styles = [("A", "#ffd970", "#ffd970", 1.5), ("B", "#f3efff", "#c77dff", 1.5), ("C", "#ffffff", "#ffffff", 1.6)]
        H = len(styles) * rows_per * cell + 20
        body = ['<rect width="%d" height="%d" fill="#1b1c27"/>' % (W, H)]
        for si, (s, m, a, sw) in enumerate(styles):
            for n, (k, lab, els) in enumerate(ICONS):
                x = 10 + (n % cols) * cell
                y = 10 + (si * rows_per + n // cols) * cell
                body.append('<rect x="%d" y="%d" width="60" height="60" rx="14" fill="%s"/>' % (x, y, "#7b5bd6" if s == "C" else "#262838"))
                body.append('<g transform="translate(%d %d) scale(1.75)">%s</g>' % (x + 9, y + 9, els_svg(els, m, a, sw)))
        svg = '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d">%s</svg>' % (W, H, "".join(body))
        open(sys.argv[2], "w").write(svg)
    elif mode == "solidsheet":
        cell = 80
        cols = 15
        W = cols * cell + 20
        H = 2 * cell + 20
        qs = ["#8f4fe0", "#e07a1f", "#3f7fe0", "#2fa85a"]
        body = ['<rect width="%d" height="%d" fill="#1b1c27"/>' % (W, H)]
        for n, (k, lab, els) in enumerate(ICONS):
            x = 10 + (n % cols) * cell
            y = 10 + (n // cols) * cell
            q = qs[n % 4]
            body.append('<rect x="%d" y="%d" width="68" height="68" rx="18" fill="%s"/><rect x="%d" y="%d" width="68" height="34" rx="18" fill="#fff" fill-opacity=".14"/>' % (x, y, q, x, y))
            body.append('<svg x="%d" y="%d" width="48" height="48" viewBox="0 0 24 24">%s</svg>' % (x + 10, y + 10, solid_svg(els, "#ffffff", "#%02x%02x%02x" % tuple(int(int(q[i:i+2],16)*0.4) for i in (1,3,5)))))
        open(sys.argv[2], "w").write('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d">%s</svg>' % (W, H, "".join(body)))
    elif mode == "solid":
        # TGA de 64×64: gear_<k>.svg (silueta) y gear_<k>_acc.svg (acento)
        outdir = sys.argv[2]
        os.makedirs(outdir, exist_ok=True)
        for k, _, els in ICONS:
            mk, ab = solid_parts(els)
            open(os.path.join(outdir, "gear_%s.svg" % k), "w").write(
                '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 24 24"><mask id="m" maskUnits="userSpaceOnUse" x="0" y="0" width="24" height="24"><rect width="24" height="24" fill="#000"/>%s</mask><rect width="24" height="24" fill="#fff" mask="url(#m)"/></svg>' % mk)
            if ab:
                open(os.path.join(outdir, "gear_%s_acc.svg" % k), "w").write(
                    '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 24 24">%s</svg>' % ab)
    elif mode == "tga":
        # Texturas del juego: Media/Textures/Alegre/Gear/ (128×128, blanco + alfa: se tiñen)
        #   gear_<k>.tga (silueta) · gear_<k>_acc.tga (acento) · bubble.tga (ficha con degradado)
        #   bubble_fx.tga (brillo arriba + sombra abajo, sin teñir) · bubble_ring.tga (aro BiS)
        import subprocess, io
        import numpy as np
        from PIL import Image
        out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Media", "Textures", "Alegre", "Gear")
        os.makedirs(out, exist_ok=True)
        N = 128

        def raster(svg):
            png = subprocess.run(["rsvg-convert", "-w", str(N), "-h", str(N)], input=svg.encode(), capture_output=True, check=True).stdout
            return Image.open(io.BytesIO(png)).convert("RGBA")

        def white(img):
            a = np.array(img)
            alpha = a[..., 3].astype(np.float64) * (a[..., 0].astype(np.float64) / 255.0 if False else 1)
            o = np.zeros_like(a); o[..., :3] = 255; o[..., 3] = a[..., 3]
            return Image.fromarray(o, "RGBA")

        for k, _, els in ICONS:
            mk, ab = solid_parts(els)
            main = ('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 24 24"><mask id="m" maskUnits="userSpaceOnUse" x="0" y="0" width="24" height="24"><rect width="24" height="24" fill="#000"/>%s</mask><rect width="24" height="24" fill="#fff" mask="url(#m)"/></svg>' % (N, N, mk))
            white(raster(main)).save(os.path.join(out, "gear_%s.tga" % k))
            if ab:
                acc = '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 24 24">%s</svg>' % (N, N, ab)
                white(raster(acc)).save(os.path.join(out, "gear_%s_acc.tga" % k))

        SS = 4
        def rr(w, h, r, inset=0.0):
            H2, W2 = h * SS, w * SS
            y, x = np.mgrid[0:H2, 0:W2].astype(np.float64)
            x = (x + 0.5) / SS; y = (y + 0.5) / SS
            x0, y0, x1, y1 = inset, inset, w - inset, h - inset
            r2 = max(0.0, r - inset)
            cx = np.clip(x, x0 + r2, x1 - r2); cy = np.clip(y, y0 + r2, y1 - r2)
            d = np.hypot(x - cx, y - cy)
            ins = (x >= x0) & (x <= x1) & (y >= y0) & (y <= y1) & (d <= r2 + 1e-9)
            return ins.astype(np.float64).reshape(h, SS, w, SS).mean(axis=(1, 3))

        R = 34
        base = rr(N, N, R)
        yy = np.linspace(0, 1, N)[:, None] * np.ones((1, N))
        img = np.zeros((N, N, 4), np.uint8)
        g = (255 - 60 * yy)  # degradado: arriba claro, abajo más oscuro
        img[..., 0] = img[..., 1] = img[..., 2] = g.astype(np.uint8)
        img[..., 3] = (base * 255).astype(np.uint8)
        Image.fromarray(img, "RGBA").save(os.path.join(out, "bubble.tga"))
        # brillo (mitad de arriba) + filo claro arriba + sombra interior abajo
        top = rr(N, N // 2, R) * 0.0
        fx = np.zeros((N, N, 4), np.float64)
        gloss = np.zeros((N, N))
        gloss[: N // 2] = rr(N, N // 2, R)[: N // 2] if False else base[: N // 2]
        hl = np.clip(base - np.vstack([np.zeros((4, N)), base[:-4]]), 0, 1)   # filo de arriba
        lo = np.clip(base - np.vstack([base[5:], np.zeros((5, N))]), 0, 1)    # filo de abajo
        wa = np.clip(gloss * 0.13 + hl * 0.30, 0, 1)
        ba = np.clip(lo * 0.28, 0, 1)
        a = np.clip(wa + ba, 0, 1)
        col = np.where(ba > wa, 0, 255)
        fx[..., 0] = fx[..., 1] = fx[..., 2] = col
        fx[..., 3] = a * 255
        Image.fromarray(fx.astype(np.uint8), "RGBA").save(os.path.join(out, "bubble_fx.tga"))
        ring = np.clip(rr(N, N, R) - rr(N, N, R, inset=7), 0, 1)
        o = np.zeros((N, N, 4), np.uint8); o[..., :3] = 255; o[..., 3] = (ring * 255).astype(np.uint8)
        Image.fromarray(o, "RGBA").save(os.path.join(out, "bubble_ring.tga"))
        print("ok", out)
    elif mode == "svgs":
        outdir = sys.argv[2]
        os.makedirs(outdir, exist_ok=True)
        for k, _, els in ICONS:
            for layer, suf in (("main", ""), ("fill", "_fill"), ("accent", "_acc")):
                if layer == "accent" and not any(e[2] for e in els): continue
                if layer == "fill" and not any(e[0] in ("s", "sc") for e in els): continue
                body = els_svg(els, "#ffffff", "#ffffff", 1.6, only=layer)
                open(os.path.join(outdir, "gear_%s%s.svg" % (k, suf)), "w").write(
                    '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 24 24">%s</svg>' % body)
