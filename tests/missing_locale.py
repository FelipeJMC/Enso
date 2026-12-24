#!/usr/bin/env python3
"""Textos L["..."] sin inglés en Locale.lua.  Uso: python3 -I tests/missing_locale.py ."""
import os
import re
import sys

STRING = r'"(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])*\''
# comentarios y cadenas se consumen enteros: un L["x"] dentro de ellos no cuenta
TOKEN = re.compile(
    r'--\[(=*)\[.*?\]\1\]|--[^\n]*'
    r'|(?<![\w.:])L\[\s*(?P<key>' + STRING + r')\s*\]'
    r'|' + STRING + r'|\[(=*)\[.*?\]\3\]',
    re.S)
EN_KEY = re.compile(r'--[^\n]*|\[\s*(?P<key>' + STRING + r')\s*\]\s*=|' + STRING)


def unquote(s):
    return re.sub(r'\\(.)', lambda m: {"n": "\n", "t": "\t"}.get(m[1], m[1]), s[1:-1])


def read(path):
    with open(path, encoding="utf-8") as f:
        return f.read()


def main(root):
    block = re.search(r'^local EN = \{\n(.*?)^\}', read(os.path.join(root, "Locale.lua")), re.M | re.S)
    en = {unquote(m["key"]) for m in EN_KEY.finditer(block[1]) if m["key"]}
    used = {}
    for folder, dirs, files in os.walk(root):
        dirs[:] = sorted(d for d in dirs if not d.startswith("."))
        for name in sorted(files):
            if name.endswith(".lua"):
                path = os.path.join(folder, name)
                for m in TOKEN.finditer(read(path)):
                    if m["key"]:
                        used.setdefault(unquote(m["key"]), os.path.relpath(path, root))
    missing = [k for k in used if k not in en]
    for k in missing:
        print(f"{used[k]}: {k!r}")
    print(f"{len(en)} keys in EN; {len(missing)} missing")


main(sys.argv[1] if len(sys.argv) > 1 else ".")
