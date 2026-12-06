#!/usr/bin/env python3
# HardwareUI · genera Data/ReagentsForever.lua (materiales → profesión/clase)
#
# Fuente: tablas del cliente de WoW Forever (producto "wowf") en wago.tools:
# SpellReagents (qué materiales pide cada hechizo/receta), SkillLineAbility
# (a qué profesión o clase pertenece el hechizo) y SkillLine (categoría).
# Uso:  python3 tools/gen_reagents_forever.py           (último build)
#       python3 tools/gen_reagents_forever.py 1.60.1.71037
import csv, io, json, os, sys, urllib.request

PRODUCT = "wowf"
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "Data", "ReagentsForever.lua")
UA = {"User-Agent": "HardwareUI-reagent-generator"}

def get(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=90) as r:
        return r.read().decode("utf-8")

def table(name, build):
    return list(csv.DictReader(io.StringIO(get(f"https://wago.tools/db2/{name}/csv?build={build}"))))

build = sys.argv[1] if len(sys.argv) > 1 else json.loads(get("https://wago.tools/api/builds"))[PRODUCT][0]["version"]

PROF = {"Alchemy": "alch", "Blacksmithing": "bs", "Enchanting": "ench", "Engineering": "eng",
        "Leatherworking": "lw", "Tailoring": "tail", "Cooking": "cook", "First Aid": "fa",
        "Mining": "mine", "Poisons": "poison"}
CLASS_BITS = {1: "WARRIOR", 2: "PALADIN", 4: "HUNTER", 8: "ROGUE", 16: "PRIEST", 64: "SHAMAN",
              128: "MAGE", 256: "WARLOCK", 1024: "DRUID"}

skill = {r["ID"]: r for r in table("SkillLine", build)}
race_class = {}
for r in table("SkillRaceClassInfo", build):
    race_class[r["SkillID"]] = race_class.get(r["SkillID"], 0) | (int(r["ClassMask"]) & 0xFFFF)
owners = {}  # spell → set of keys
rank = {}    # spell → habilidad mínima de la profesión
for r in table("SkillLineAbility", build):
    sl = skill.get(r["SkillLine"])
    if not sl:
        continue
    cat, name = sl["CategoryID"], sl["DisplayName_lang"]
    keys = set()
    if name in PROF and cat in ("9", "11"):
        keys.add(PROF[name])
    elif cat == "7":
        mask = int(r["ClassMask"]) or race_class.get(r["SkillLine"], 0)
        keys |= {c for b, c in CLASS_BITS.items() if mask & b}
    if keys:
        owners.setdefault(r["Spell"], set()).update(keys)
        if cat in ("9", "11"):
            rank[r["Spell"]] = int(r["MinSkillLineRank"] or 0)

use = {}  # item → key → {(rango, hechizo)}
for r in table("SpellReagents", build):
    keys = owners.get(r["SpellID"])
    if not keys:
        continue
    items = {int(r[f"Reagent_{i}"]) for i in range(8) if int(r[f"Reagent_{i}"]) > 0}
    for it in items:
        for k in keys:
            use.setdefault(it, {}).setdefault(k, set()).add((rank.get(r["SpellID"], 0), int(r["SpellID"])))

lines = [
    "-- HardwareUI · materiales de WoW Forever → profesiones / clases que los usan",
    f"-- GENERADO por tools/gen_reagents_forever.py (wago.tools, {PRODUCT} {build}). No editar a mano.",
    "-- Valor: { clave = { hechizo, hechizo... } } (receta o hechizo que lo pide;",
    "-- clave en mayúsculas = clase). Los nombres se leen en el juego (C_Spell).",
    "local _, ns = ...",
    "if not (ns.HUI and ns.HUI.IS_FOREVER) then return end",
    f"ns.REAGENTS_BUILD = \"{build}\"",
    "ns.REAGENTS = {",
]
for it in sorted(use):
    parts = []
    for k, spells in sorted(use[it].items(), key=lambda e: (-len(e[1]), e[0])):
        flat = ",".join(str(sp) for sp in sorted({sp for _, sp in spells}))
        parts.append(f"{k}={{{flat}}}")
    lines.append(f"\t[{it}] = {{ {', '.join(parts)} }},")
lines.append("}")
os.makedirs(os.path.dirname(OUT), exist_ok=True)
with open(OUT, "w", encoding="utf-8") as f:
    f.write("\n".join(lines) + "\n")
print(f"{len(use)} materiales · build {build} → {os.path.normpath(OUT)}")
