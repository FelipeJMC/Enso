# Mejoras en la subasta (Forever) — plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Una pestaña «Ensō · Mejoras» en la casa de subastas de WoW Forever que lista las piezas que mejoran al personaje con su costo neto, un veredicto según el oro disponible (oro − reserva de entrenador y montura) y la mejor combinación que cabe; más línea en el tooltip, columna en la búsqueda de Blizzard y página de configuración. Todo sin otros addons.

**Architecture:** La lógica pura (puntaje, comparación, presupuesto, veredicto, combinación, dinero) vive en `Modules/UpgradesCore.lua` como `ns.UpCore`, sin marcos, y se prueba fuera del juego. El escaneo de la subasta es `ns.UpScan` en `Modules/AuctionScan.lua`. El módulo `Upgrades` (`Modules/Upgrades.lua`) junta el estado del personaje y la API del juego; la ventana va aparte en `Modules/UpgradesUI.lua`. Los pesos de serie son datos propios en `Data/StatWeights.lua`.

**Tech Stack:** Lua 5.1, API de WoW Forever 1.60.1 (interfaz 16001: `AuctionHouseFrame`, `C_AuctionHouse`, `C_Item`), pruebas offline con `tests/stub.lua`.

**Spec:** `docs/superpowers/specs/2026-12-25-mejoras-subasta-design.md` · Maqueta aprobada: https://claude.ai/artifact/Frk28JXNmRQVqBu2rRqwcQ

## Global Constraints

- Lua 5.1. Mismo código para Retail y Forever (`HUI.IS_FOREVER`); este módulo **solo actúa en Forever** (en Retail: `Enable` sale sin hacer nada, la página no aparece, el interruptor no se lista).
- **Sin otros addons**: no leer APIs de Pawn, Forever Leveling BiS, Auctionator, TSM, One For All, Polestar aunque estén instalados. **No copiar código ni datos** de otros addons (One For All y Polestar son GPL-3; Ensō es MIT). No abrir su código para "inspirarse".
- **Nunca compra solo**: no llamar a `C_AuctionHouse.PlaceBid` ni a funciones de compra; solo llevar a la búsqueda de Blizzard.
- Cada texto visible nuevo: `L["español"]` en el código + su inglés en la tabla `EN` de `Locale.lua`. `python3 -I tests/missing_locale.py .` → 0 faltantes.
- Sin códigos tácticos (HUB-1, UF-1…) en textos visibles. "Enso" en ASCII en el código. Nada de brillos ni pulsos.
- Dinero en cobre (1 oro = 10000, 1 plata = 100) y con los símbolos de Blizzard `GOLD_AMOUNT_SYMBOL`, `SILVER_AMOUNT_SYMBOL`, `COPPER_AMOUNT_SYMBOL`.
- Valores de serie (spec): mejora mínima **0,5%** (deslizador 0–5), reserva de entrenamiento **2 niveles** (0–5), ahorro para la montura **encendido, 50 de oro**, «próximos 2 niveles» **encendido**, tooltip / columna / aviso **encendidos**.
- Verificación tras cada tarea: `lua5.1 tests/run.lua` (antes de empezar: 241 pasan, 0 fallan), `luac5.1 -p` en cada `.lua` nuevo o tocado, `python3 -I tests/missing_locale.py .`, y `sh sync_forever.sh`.
- **No hacer commits** (el autor hace commit solo cuando lo pide). Archivos nuevos en el TOC → el autor reinicia el juego entero para probar.

## Review Focus

1. **Datos del objeto aún no cargados** (`GetItemStats` devuelve nil, enlace nil en el escaneo, `hasAllInfo` false): se salta sin error y se reintenta; nunca se recomienda con datos a medias. → pruebas en Task 3 y Task 4.
2. **Arma de dos manos puesta + candidata de mano izquierda / escudo**: no se sugiere; una de una mano se compara contra la de dos manos. → prueba en Task 1.
3. **Oro por debajo de la reserva** (disponible negativo): ningún COMPRAR, combinación vacía, las cifras se muestran con signo. → prueba en Task 2.
4. **La subasta se cierra a mitad del escaneo**: se corta la lectura y se conservan los datos anteriores completos (no se guardan datos a medias). → prueba en Task 3.
5. **Personaje sin talentos o con equipo vacío** (puntaje total 0): pesos generales de la clase y mejora = diferencia en puntos, sin dividir por cero. → prueba en Task 1.

---

## Estructura de archivos

| Archivo | Responsabilidad |
|---|---|
| `Data/StatWeights.lua` (nuevo) | `ns.STAT_WEIGHTS`: arquetipos de pesos y qué arquetipo usa cada clase/árbol. Solo datos. |
| `Modules/UpgradesCore.lua` (nuevo) | `ns.UpCore`: funciones puras (sin marcos ni API del juego salvo los símbolos de dinero). |
| `Modules/AuctionScan.lua` (nuevo) | `ns.UpScan`: escaneo completo (`ReplicateItems`), lectura por partes, guardado por reino-facción. |
| `Modules/Upgrades.lua` (nuevo) | Módulo `Upgrades`: estado del personaje, evaluación de piezas, entrenador, tooltip, aviso, comando `/enso mejoras`. |
| `Modules/UpgradesUI.lua` (nuevo) | Pestaña y panel dentro de `AuctionHouseFrame`; columna en la búsqueda de Blizzard. |
| `Core.lua` | Valores de serie `upgrades = {…}`. |
| `Modules/Config.lua` | Página «MEJORAS» (solo Forever), interruptor en MÓDULOS. |
| `Locale.lua` | Inglés de cada texto nuevo. |
| `Enso.toc` | Cargar los archivos nuevos. |
| `tests/upgrades_spec.lua` (nuevo), `tests/run.lua` | Pruebas; registrar el spec en `SPECS`. |
| `README.md`, `README.en.md` | Una línea de la función nueva (los dos en sincronía). |

Orden en `Enso.toc`: `Data\StatWeights.lua` justo después de `Data\ReagentsForever.lua`; `Modules\UpgradesCore.lua`, `Modules\AuctionScan.lua`, `Modules\Upgrades.lua`, `Modules\UpgradesUI.lua` justo antes de `Modules\Config.lua`.

## Forma de las pruebas

`tests/upgrades_spec.lua` sigue el patrón de `tests/installer_spec.lua`: recibe `T` (`T.stub`, `T.test`, `T.eq`), arma un entorno propio con `setmetatable({}, {__index=_G})`, carga los archivos reales con `loadfile` + `setfenv` pasando `("Enso", ns)`, y pone en el entorno solo la API del juego que cada prueba necesita. `ns.L` devuelve la clave. Los símbolos de dinero en las pruebas: `GOLD_AMOUNT_SYMBOL = "o"`, `SILVER_AMOUNT_SYMBOL = "p"`, `COPPER_AMOUNT_SYMBOL = "c"`. Añadir `"upgrades_spec.lua"` a `SPECS` en `tests/run.lua`. Nombres usados en las pruebas de este plan: `C = ns.UpCore`, `S = ns.UpScan`, `UP = HUI.modules.Upgrades`; `fire(evento, ...)` dispara un evento en los marcos que lo registraron, `runTimers()` ejecuta los `C_Timer` pendientes, y `LINK_*` son enlaces falsos que el entorno de la prueba sabe responder (`GetItemInfo`, `GetItemStats`). Quien implementa define estos ayudantes en el spec.

---

### Task 1: Pesos, puntaje y comparación (`UpCore` parte 1)

**Files:**
- Create: `Data/StatWeights.lua`, `Modules/UpgradesCore.lua`, `tests/upgrades_spec.lua`
- Modify: `tests/run.lua` (SPECS), `Enso.toc` (los dos archivos nuevos de esta tarea)

**Interfaces:**
- Produces:
  - `ns.STAT_WEIGHTS = { arch = { [archKey] = { [statKey] = number } }, trees = { [CLASS] = { archKey, archKey, archKey } }, general = { [CLASS] = archKey }, fallback = "MELEE_STR" }`
  - Claves de estadística: las de `GetItemStats` (`ITEM_MOD_STRENGTH_SHORT`, `ITEM_MOD_AGILITY_SHORT`, `ITEM_MOD_STAMINA_SHORT`, `ITEM_MOD_INTELLECT_SHORT`, `ITEM_MOD_SPIRIT_SHORT`, `ITEM_MOD_ATTACK_POWER_SHORT`, `ITEM_MOD_RANGED_ATTACK_POWER_SHORT`, `ITEM_MOD_HIT_RATING_SHORT`, `ITEM_MOD_CRIT_RATING_SHORT`, `ITEM_MOD_SPELL_POWER_SHORT`, `ITEM_MOD_SPELL_HEALING_DONE_SHORT`, `ITEM_MOD_MANA_REGENERATION_SHORT`, `ITEM_MOD_DEFENSE_SKILL_RATING_SHORT`, `ITEM_MOD_DODGE_RATING_SHORT`, `ITEM_MOD_PARRY_RATING_SHORT`, `ITEM_MOD_BLOCK_RATING_SHORT`, `RESISTANCE0_NAME` = armadura) más dos seudo-claves `DPS_MELEE` y `DPS_RANGED` para `ITEM_MOD_DAMAGE_PER_SECOND_SHORT`.
  - `UpCore.SLOTS[equipLoc] -> { slotId, ... }`, `UpCore.GROUP[equipLoc] -> groupKey`, `UpCore.GROUPS` (lista ordenada de `{ key, label }` para los filtros: all, head, neck, shoulder, back, chest, wrist, hands, waist, legs, feet, finger, trinket, weapon, ranged)
  - `UpCore.ActiveTree(points) -> index|nil`
  - `UpCore.WeightsFor(class, tree, custom) -> weights`
  - `UpCore.Score(stats, weights, equipLoc) -> number`
  - `UpCore.Compare(cand, worn, opts) -> res|nil`
  - `UpCore.StatDiff(newStats, oldStats, weights) -> { {key=, delta=}, ... }`

- [ ] **Step 1: Escribir las pruebas que fallan** (en `tests/upgrades_spec.lua`):

```lua
test("mejoras: árbol activo = el de más puntos; sin puntos = nil", function()
	eq(C.ActiveTree({ 0, 11, 3 }), 2, "más puntos")
	eq(C.ActiveTree({ 0, 0, 0 }), nil, "sin talentos")
	eq(C.ActiveTree({ 5, 5, 0 }), 1, "empate: el primero")
end)
test("mejoras: pesos por clase/árbol, generales sin árbol, personalizados encima", function()
	local W = ns.STAT_WEIGHTS
	eq(C.WeightsFor("ROGUE", 2, nil), W.arch[W.trees.ROGUE[2]], "árbol")
	eq(C.WeightsFor("ROGUE", nil, nil), W.arch[W.general.ROGUE], "general")
	eq(C.WeightsFor("NOEXISTE", nil, nil), W.arch[W.fallback], "clase desconocida")
	local w = C.WeightsFor("ROGUE", 2, { ITEM_MOD_STAMINA_SHORT = 2 })
	eq(w.ITEM_MOD_STAMINA_SHORT, 2, "personalizado")
	eq(w.ITEM_MOD_AGILITY_SHORT, W.arch[W.trees.ROGUE[2]].ITEM_MOD_AGILITY_SHORT, "el resto, de serie")
end)
test("mejoras: puntaje = suma de estadística × peso; DPS según ranura; claves desconocidas no suman", function()
	local w = { ITEM_MOD_AGILITY_SHORT = 1, ITEM_MOD_STAMINA_SHORT = 0.5, DPS_MELEE = 2, DPS_RANGED = 1 }
	eq(C.Score({ ITEM_MOD_AGILITY_SHORT = 6, ITEM_MOD_STAMINA_SHORT = 4, RARO = 99 }, w, "INVTYPE_CHEST"), 8, "pecho")
	eq(C.Score({ ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 10 }, w, "INVTYPE_WEAPON"), 20, "cuerpo a cuerpo")
	eq(C.Score({ ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 10 }, w, "INVTYPE_RANGED"), 10, "a distancia")
	eq(C.Score(nil, w, "INVTYPE_CHEST"), 0, "sin estadísticas")
end)
```

Pruebas de `Compare` (`worn[slotId] = { score=, sell=, name=, equipLoc= }`, `opts = { total=, dualWield= }`; resultado `{ gain=, delta=, from=, to=, replaced=, oldName=, oldSell= }`, `gain` en %, `from`/`to` = puntaje total antes/después):

```lua
test("mejoras: comparar pecho, anillo contra el más débil, ranura vacía", function()
	local worn = { [5] = { score = 10, sell = 120, name = "Viejo", equipLoc = "INVTYPE_CHEST" },
		[11] = { score = 6, sell = 0, name = "A" }, [12] = { score = 4, sell = 0, name = "B" } }
	local r = C.Compare({ equipLoc = "INVTYPE_CHEST", score = 15 }, worn, { total = 50 })
	eq(r.delta, 5, "delta") eq(r.gain, 10, "5/50") eq(r.replaced, 5, "ranura") eq(r.oldSell, 120, "venta del viejo")
	eq(r.from, 50, "antes") eq(r.to, 55, "después")
	eq(C.Compare({ equipLoc = "INVTYPE_FINGER", score = 7 }, worn, { total = 50 }).replaced, 12, "el más débil")
	local e = C.Compare({ equipLoc = "INVTYPE_HEAD", score = 3 }, worn, { total = 50 })
	eq(e.delta, 3, "vacía") eq(e.oldName, nil, "sin pieza")
	eq(C.Compare({ equipLoc = "INVTYPE_CHEST", score = 9 }, worn, { total = 50 }), nil, "peor = nil")
end)
test("mejoras: armas — dos manos contra MP+MS; con dos manos puesta no se sugiere mano izquierda", function()
	local w1 = { [16] = { score = 8, equipLoc = "INVTYPE_WEAPON" }, [17] = { score = 5, equipLoc = "INVTYPE_SHIELD" } }
	eq(C.Compare({ equipLoc = "INVTYPE_2HWEAPON", score = 12 }, w1, { total = 40 }), nil, "12 < 8+5")
	eq(C.Compare({ equipLoc = "INVTYPE_2HWEAPON", score = 14 }, w1, { total = 40 }).delta, 1, "14 − 13")
	local w2 = { [16] = { score = 12, equipLoc = "INVTYPE_2HWEAPON" } }
	eq(C.Compare({ equipLoc = "INVTYPE_SHIELD", score = 30 }, w2, { total = 40 }), nil, "escudo con 2M puesta")
	eq(C.Compare({ equipLoc = "INVTYPE_HOLDABLE", score = 30 }, w2, { total = 40 }), nil, "mano izq. con 2M puesta")
	eq(C.Compare({ equipLoc = "INVTYPE_WEAPON", score = 10 }, w2, { total = 40 }), nil, "1M contra la 2M: pierde")
	local w3 = { [16] = { score = 8, equipLoc = "INVTYPE_WEAPON" }, [17] = { score = 3, equipLoc = "INVTYPE_WEAPON" } }
	eq(C.Compare({ equipLoc = "INVTYPE_WEAPON", score = 6 }, w3, { total = 40, dualWield = true }).replaced, 17, "doble arma: la mejor ganancia")
	eq(C.Compare({ equipLoc = "INVTYPE_WEAPON", score = 6 }, w3, { total = 40, dualWield = false }), nil, "sin doble arma: solo MP")
end)
test("mejoras: equipo vacío (total 0) → mejora en puntos", function()
	eq(C.Compare({ equipLoc = "INVTYPE_CHEST", score = 4 }, {}, { total = 0 }).gain, 4, "puntos")
end)
test("mejoras: diferencia por estadística ordenada por peso × cambio", function()
	local d = C.StatDiff({ ITEM_MOD_AGILITY_SHORT = 6, ITEM_MOD_STAMINA_SHORT = 4 },
		{ ITEM_MOD_STAMINA_SHORT = 1, ITEM_MOD_SPIRIT_SHORT = 3 },
		{ ITEM_MOD_AGILITY_SHORT = 1, ITEM_MOD_STAMINA_SHORT = 0.5, ITEM_MOD_SPIRIT_SHORT = 0.1 })
	eq(d[1].key, "ITEM_MOD_AGILITY_SHORT", "primero") eq(d[1].delta, 6, "+6")
	eq(d[2].key, "ITEM_MOD_STAMINA_SHORT", "segundo") eq(d[2].delta, 3, "+3")
	eq(d[3].key, "ITEM_MOD_SPIRIT_SHORT", "tercero") eq(d[3].delta, -3, "−3")
end)
```

- [ ] **Step 2: Ejecutar y comprobar que fallan.** `lua5.1 tests/run.lua` → FALLA (archivo o funciones inexistentes).

- [ ] **Step 3: Escribir `Data/StatWeights.lua`.** Seis arquetipos propios (punto de partida; el autor los afina jugando). Pesos por punto:
  - `MELEE_AGI`: AGI 1, STR 0.5, AP 0.5, STA 0.3, HIT 1.2, CRIT 1, DPS_MELEE 2.5, ARMOR 0.01
  - `MELEE_STR`: STR 1, AGI 0.6, AP 0.5, STA 0.3, HIT 1.1, CRIT 0.9, DPS_MELEE 2.5, ARMOR 0.01
  - `TANK`: STA 1, ARMOR 0.05, DEF 1.2, DODGE 1, PARRY 0.8, BLOCK 0.5, STR 0.5, AGI 0.6, HIT 0.4, DPS_MELEE 1
  - `CASTER`: SP 1, INT 0.6, HIT 1, CRIT 0.8, SPI 0.3, STA 0.3, MP5 0.8, DPS_RANGED 1
  - `HEALER`: HEAL 1, SP 0.5, INT 0.6, SPI 0.5, MP5 1, STA 0.3, CRIT 0.4, DPS_RANGED 0.5
  - `HUNTER`: AGI 1, RAP 0.5, AP 0.4, HIT 1.1, CRIT 0.9, STA 0.3, INT 0.2, DPS_RANGED 2, DPS_MELEE 0.3
  - `trees`: WARRIOR {MELEE_STR, MELEE_STR, TANK} · PALADIN {HEALER, TANK, MELEE_STR} · HUNTER {HUNTER×3} · ROGUE {MELEE_AGI×3} · PRIEST {HEALER, HEALER, CASTER} · SHAMAN {CASTER, MELEE_STR, HEALER} · MAGE {CASTER×3} · WARLOCK {CASTER×3} · DRUID {CASTER, MELEE_AGI, HEALER}
  - `general`: WARRIOR MELEE_STR · PALADIN MELEE_STR · HUNTER HUNTER · ROGUE MELEE_AGI · PRIEST CASTER · SHAMAN MELEE_STR · MAGE CASTER · WARLOCK CASTER · DRUID CASTER. `fallback = "MELEE_STR"`.
  - (Abreviaturas de arriba = las claves `ITEM_MOD_*` de Interfaces; ARMOR = `RESISTANCE0_NAME`.) Comentario de cabecera: datos propios de Ensō, sin copiar de ningún addon.

- [ ] **Step 4: Implementar en `Modules/UpgradesCore.lua`** `ns.UpCore` con `SLOTS`, `GROUP`, `GROUPS`, `ActiveTree`, `WeightsFor` (sin personalizados devuelve la tabla del arquetipo, la misma referencia, como pide la prueba; con personalizados, una tabla nueva: copia del arquetipo con `custom` encima), `Score`, `Compare`, `StatDiff`. Mapeos de `SLOTS`: HEAD {1}, NECK {2}, SHOULDER {3}, CLOAK {15}, CHEST y ROBE {5}, WRIST {9}, HAND {10}, WAIST {6}, LEGS {7}, FEET {8}, FINGER {11,12}, TRINKET {13,14}, WEAPON {16,17}, WEAPONMAINHAND {16}, 2HWEAPON {16}, WEAPONOFFHAND / SHIELD / HOLDABLE {17}, RANGED / RANGEDRIGHT / THROWN / RELIC {18}. `INVTYPE_BODY`, `INVTYPE_TABARD` y lo no listado: sin entrada (no se evalúa). Reglas de `Compare` = las de la spec (sección «Con qué se compara»); devuelve nil si `delta <= 0`. Archivo sin marcos; cabecera con lo que hace y que es implementación propia.

- [ ] **Step 5: Ejecutar y comprobar que pasan.** `lua5.1 tests/run.lua` → todas pasan (241 + las nuevas). `luac5.1 -p Data/StatWeights.lua Modules/UpgradesCore.lua tests/upgrades_spec.lua`. Añadir las dos líneas al TOC (ver «Estructura de archivos»). `sh sync_forever.sh`.

---

### Task 2: Dinero, presupuesto, veredicto, orden y mejor combinación (`UpCore` parte 2)

**Files:**
- Modify: `Modules/UpgradesCore.lua`, `tests/upgrades_spec.lua`

**Interfaces:**
- Consumes: `ns.UpCore` de Task 1.
- Produces:
  - `UpCore.Money(copper) -> string`
  - `UpCore.TrainCost(list, level, n) -> copper` — `list = { {cost=, req=}, ... }` (solo hechizos aún no aprendidos)
  - `UpCore.Budget(money, trainCopper, mountOn, mountGold) -> { money, train, mount, reserve, avail }` (en cobre; `mountGold` en oro)
  - `UpCore.Net(price, oldSell) -> copper`
  - `UpCore.PerGold(gain, net) -> number`
  - `UpCore.Verdict(row, ctx) -> "BUY"|"PRICEY"|"LEVEL"|nil` — `row = { gain, net, req, usable }`, `ctx = { level, avail, minGain, nextLevels }`
  - `UpCore.Sort(rows, mode)` — en el sitio; `mode` = `"value"|"gain"|"cheap"`; desempate por `name`
  - `UpCore.BestCombo(rows, avail) -> picks, totalNet, totalGain` — `rows[i] = { replaced=slotId, gain=, net=, twoHand=bool }`; solo filas con `verdict ~= "LEVEL"` las pasa quien llama

- [ ] **Step 1: Escribir las pruebas que fallan:**

```lua
test("mejoras: dinero con símbolos de Blizzard", function()
	eq(C.Money(841200), "84o 12p", "oro y plata") eq(C.Money(840000), "84o", "solo oro")
	eq(C.Money(1250), "12p 50c", "plata y cobre") eq(C.Money(0), "0c", "cero") eq(C.Money(-5000), "-50p", "negativo")
end)
test("mejoras: entrenamiento hasta nivel + N, presupuesto y disponible", function()
	local list = { { cost = 3000, req = 26 }, { cost = 2000, req = 28 }, { cost = 9000, req = 30 } }
	eq(C.TrainCost(list, 26, 2), 5000, "26 y 28") eq(C.TrainCost(list, 26, 0), 3000, "solo lo de ahora")
	local b = C.Budget(841200, 60000, true, 50)
	eq(b.reserve, 560000, "6o + 50o") eq(b.avail, 281200, "84o12p − 56o")
	eq(C.Budget(841200, 60000, false, 50).avail, 781200, "sin montura")
	eq(C.Budget(100000, 60000, true, 50).avail, -460000, "por debajo de la reserva")
end)
test("mejoras: neto nunca negativo y valor por oro", function()
	eq(C.Net(64000, 1200), 62800, "precio − venta") eq(C.Net(500, 1200), 0, "mínimo 0")
	eq(C.PerGold(12, 50000), 2.4, "12% / 5 oro") eq(C.PerGold(3, 0), math.huge, "gratis")
end)
test("mejoras: veredictos", function()
	local ctx = { level = 26, avail = 240000, minGain = 0.5, nextLevels = true }
	eq(C.Verdict({ gain = 12, net = 52000, req = 25, usable = true }, ctx), "BUY", "cabe")
	eq(C.Verdict({ gain = 18, net = 289000, req = 26, usable = true }, ctx), "PRICEY", "no cabe")
	eq(C.Verdict({ gain = 7, net = 9000, req = 27, usable = true }, ctx), "LEVEL", "nivel 27")
	eq(C.Verdict({ gain = 7, net = 9000, req = 29, usable = true }, ctx), nil, "más de 2 niveles")
	eq(C.Verdict({ gain = 0.4, net = 100, req = 20, usable = true }, ctx), nil, "bajo la mínima")
	eq(C.Verdict({ gain = 9, net = 100, req = 20, usable = false }, ctx), nil, "no la puede usar")
	eq(C.Verdict({ gain = 7, net = 9000, req = 27, usable = true }, { level = 26, avail = 1, minGain = 0.5, nextLevels = false }), nil, "sin próximos niveles")
	eq(C.Verdict({ gain = 12, net = 100, req = 25, usable = true }, { level = 26, avail = -5, minGain = 0.5, nextLevels = true }), "PRICEY", "disponible negativo")
end)
test("mejoras: ordenar por valor, mejora y precio", function()
	local rows = { { name = "a", gain = 12, net = 52000, per = 2.3 }, { name = "b", gain = 9, net = 104000, per = 0.87 }, { name = "c", gain = 5, net = 16500, per = 3.03 } }
	C.Sort(rows, "value") eq(rows[1].name, "c", "valor")
	C.Sort(rows, "gain") eq(rows[1].name, "a", "mejora")
	C.Sort(rows, "cheap") eq(rows[1].name, "c", "barato")
end)
test("mejoras: mejor combinación exacta (no codiciosa), una por ranura, dos anillos", function()
	local p, net, gain = C.BestCombo({ { replaced = 5, gain = 7, net = 60000 }, { replaced = 6, gain = 5, net = 50000 },
		{ replaced = 7, gain = 5, net = 50000 } }, 100000)
	eq(#p, 2, "dos piezas") eq(gain, 10, "5+5 gana a 7") eq(net, 100000, "neto")
	local _, _, g2 = C.BestCombo({ { replaced = 5, gain = 4, net = 1000 }, { replaced = 5, gain = 6, net = 1000 } }, 100000)
	eq(g2, 6, "una por ranura")
	local p3 = C.BestCombo({ { replaced = 11, gain = 3, net = 1000 }, { replaced = 12, gain = 2, net = 1000 } }, 100000)
	eq(#p3, 2, "dos anillos")
	local p4 = C.BestCombo({ { replaced = 16, gain = 9, net = 1000, twoHand = true }, { replaced = 17, gain = 4, net = 1000 } }, 100000)
	eq(#p4, 1, "dos manos ocupa también la secundaria")
	eq(#C.BestCombo({ { replaced = 5, gain = 4, net = 1000 } }, -10), 0, "disponible negativo")
end)
```

- [ ] **Step 2: Ejecutar y comprobar que fallan.** `lua5.1 tests/run.lua`.

- [ ] **Step 3: Implementar las funciones de Interfaces.** `Money`: con oro muestra oro (+ plata si no es 0); sin oro, plata (+ cobre si no es 0); cero = `"0" .. COPPER_AMOUNT_SYMBOL`; negativo con «-» delante. `BestCombo`: exacto. Agrupar por ranura (`replaced`; una fila `twoHand` ocupa 16 y 17), luego mochila de elección múltiple sobre el neto discretizado: paso = `max(100, ceil(avail / 2000))` cobres, redondeando el neto hacia arriba al paso (nunca se pasa de lo disponible). Pocas filas por ranura: antes de la mochila quedarse con las 5 de más mejora por ranura.

- [ ] **Step 4: Ejecutar y comprobar que pasan.** `lua5.1 tests/run.lua`, `luac5.1 -p Modules/UpgradesCore.lua`, `sh sync_forever.sh`.

---

### Task 3: Escaneo propio de la subasta (`ns.UpScan`)

**Files:**
- Create: `Modules/AuctionScan.lua`
- Modify: `Enso.toc`, `tests/upgrades_spec.lua`

**Interfaces:**
- Consumes: `UpCore.SLOTS` (para saber si un objeto es equipo evaluable).
- Produces:
  - `UpScan.Key(link) -> string|nil` — `"itemID:suffixID"` (el 8.º campo del item string; sin sufijo = 0)
  - `UpScan.Start() -> ok, reason` — `reason` = `"closed"|"cooldown"|"busy"`
  - `UpScan.Remaining() -> seconds` — hasta poder escanear otra vez (`COOLDOWN = 900` desde el último inicio, propio u observado)
  - `UpScan.Data() -> { t = time, n = count, items = { [key] = { link =, price = } } }|nil` — de `HUI.db.ahscan[realmKey]`
  - `UpScan.RealmKey() -> "Reino-Facción"`
  - `UpScan.reading` (bool), `UpScan.OnDone` (callback opcional que fija la UI), `UpScan.gen` (número que sube con cada escaneo terminado)
  - Eventos: registra `AUCTION_HOUSE_SHOW`, `AUCTION_HOUSE_CLOSED`, `REPLICATE_ITEM_LIST_UPDATE` (con `HUI:SafeRegister`) solo en Forever, desde `UpScan.Init()` que llamará el módulo `Upgrades` en Task 4.

- [ ] **Step 1: Escribir las pruebas que fallan.** Entorno con `C_AuctionHouse` falso (`ReplicateItems`, `GetNumReplicateItems`, `GetReplicateItemInfo(i)` devolviendo en las posiciones 10 = precio de compra, 3 = cantidad, 17 = itemID, 18 = hasAllInfo, `GetReplicateItemLink(i)`), `C_Item.GetItemInfoInstant(id)` (posiciones 4 = equipLoc, 6 = classID), `GetRealmName`, `UnitFactionGroup`, `time`, `C_Timer` de `stub.timers()`:

```lua
test("subasta: clave por variante (sufijo aleatorio)", function()
	eq(S.Key("|cff1eff00|Hitem:1234:0:0:0:0:0:-17:12345:26|h[x]|h|r"), "1234:-17", "con sufijo")
	eq(S.Key("|Hitem:1234::::::::26|h[x]|h"), "1234:0", "sin sufijo") eq(S.Key(nil), nil, "nil")
end)
test("subasta: guarda solo equipo, la compra más barata por variante, leyendo por partes", function()
	-- 2500 entradas: un pecho a 900 y a 640, una tela (classID 7), sin precio de compra (0), una camisa
	-- ... (armar la lista falsa) ...
	S.Start() fire("REPLICATE_ITEM_LIST_UPDATE")
	eq(S.reading, true, "lee por partes, no de golpe")
	runTimers()
	local d = S.Data()
	eq(d.items["1234:-17"].price, 640, "la más barata") eq(d.items["7777:0"], nil, "no es equipo")
	eq(d.items["5555:0"], nil, "camisa fuera") eq(S.reading, false, "terminó")
end)
test("subasta: sin todos los datos se reintenta y no se guarda a medias", function()
	-- una entrada con hasAllInfo = false y enlace nil en la primera pasada, completa en la segunda
end)
test("subasta: cerrar a mitad conserva el escaneo anterior completo", function()
	-- escaneo 1 completo → Data().n = N1; escaneo 2: fire AUCTION_HOUSE_CLOSED a mitad → Data().n sigue N1, reading = false
end)
test("subasta: espera de 15 min y subasta cerrada", function()
	-- Start() con la subasta cerrada → false, "closed"; tras Start() correcto, otro Start() → false, "cooldown"; Remaining() ≈ 900
end)
```

(Los cuerpos marcados con «…» los completa quien implementa con datos falsos; las afirmaciones de cada prueba son las que importan.)

- [ ] **Step 2: Ejecutar y comprobar que fallan.**

- [ ] **Step 3: Implementar `Modules/AuctionScan.lua`.** Lectura por partes: `BATCH = 1000` entradas por cuadro con `C_Timer.After(0, …)`; los resultados se acumulan en una tabla temporal y **solo al terminar** reemplazan `HUI.db.ahscan[realmKey]` (`{ t = time(), n = #items, items = … }`). Equipo = `classID` 2 o 4 y `UpCore.SLOTS[equipLoc]` existe. Precio = compra / cantidad, ignorando compra 0. Entradas sin datos: pedir `C_Item.RequestLoadItemDataByID(itemID)` y releer esos índices una vez tras 2 s; lo que siga sin datos se descarta. Un `REPLICATE_ITEM_LIST_UPDATE` que no inició Ensō (otro addon) también se lee y marca el inicio para la espera. `AUCTION_HOUSE_CLOSED` corta la lectura sin guardar. Al terminar: `UpScan.gen = UpScan.gen + 1` y `UpScan.OnDone()` si existe.

- [ ] **Step 4: Ejecutar y comprobar que pasan.** Añadir `Modules\AuctionScan.lua` al TOC. `lua5.1 tests/run.lua`, `luac5.1 -p Modules/AuctionScan.lua`, `sh sync_forever.sh`.

---

### Task 4: Módulo `Upgrades` — estado, evaluación, entrenador, valores de serie

**Files:**
- Create: `Modules/Upgrades.lua`
- Modify: `Core.lua` (defaults), `Enso.toc`, `Locale.lua`, `tests/upgrades_spec.lua`

**Interfaces:**
- Consumes: `UpCore` (Tasks 1–2), `UpScan` (Task 3).
- Produces (módulo `HUI.modules.Upgrades`, aquí `UP`):
  - Valores de serie en `Core.lua`: `upgrades = { enabled = true, tooltip = true, column = true, warn = true, nextLevels = true, minGain = 0.5, trainLevels = 2, mount = true, mountGold = 50 }`. Pesos personalizados: `HUI.char.upWeights[class .. ":" .. (tree or 0)] = { [statKey] = n }`. Entrenador: `HUI.char.upTrainer = { t = time, list = { {cost=, req=} } }`.
  - `UP:Cfg(key)` — valor de `HUI.db.upgrades` con la serie como respaldo.
  - `UP:State() -> state` — `{ level, class, tree, weights, total, worn = { [slotId] = { score, sell, link, name, equipLoc, stats } }, dualWield }`; en caché hasta `PLAYER_EQUIPMENT_CHANGED`, `PLAYER_LEVEL_UP`, `CHARACTER_POINTS_CHANGED` o cambio de pesos (`UP:Invalidate()`).
  - `UP:Usable(link) -> usable, levelOnly` — lee el tooltip con un `GameTooltip` oculto propio y llama a `UpCore.RedLines`.
  - `UpCore.RedLines(lines, levelPattern) -> blocked, levelBlocked` — **nueva función pura en `UpgradesCore.lua`**: `lines = { {text, r, g, b}, ... }`; rojo = r > 0.9, g < 0.2, b < 0.2; la línea de nivel se reconoce con `levelPattern` (de `ITEM_MIN_LEVEL`, «Requiere nivel %d»).
  - `UP:Evaluate(link, state) -> res|nil` — `res = { link, name, quality, icon, equipLoc, group, req, gain, delta, from, to, replaced, oldName, oldSell, usable, levelOnly, diff, twoHand }`; nil si faltan datos del objeto (`GetItemInfo`/`GetItemStats` nil) o si no mejora.
  - `UP:Budget() -> UpCore.Budget(...)` más `{ trainFrom, trainTo, hasTrainer }`.
  - `UP:Rows(done)` — recorre `UpScan.Data().items` por partes (200 por cuadro), evalúa, rellena `price`, `net`, `per`, `verdict` y llama `done(rows)`; filas con `verdict == nil` no se incluyen. Objetos sin datos: se piden y se recalcula una vez en `GET_ITEM_INFO_RECEIVED` (agrupado, como mucho una vez por segundo).
  - `UP:ReadTrainer()` en `TRAINER_SHOW` (solo entrenador de clase: `IsTradeskillTrainer` falso o inexistente): guarda los servicios con categoría distinta de `"used"`, con `GetTrainerServiceCost(i)` y `GetTrainerServiceLevelReq(i)`.
  - `UP:Enable()` — sale si `not HUI.IS_FOREVER`; llama `ns.UpScan.Init()`; registra los eventos.

- [ ] **Step 1: Escribir las pruebas que fallan:**

```lua
test("mejoras: líneas rojas del tooltip — la de nivel aparte", function()
	local pat = "^Requiere nivel (%d+)$"
	local b, lv = C.RedLines({ { "Mallas", 1, 0.1, 0.1 }, { "Requiere nivel 20", 1, 1, 1 } }, pat)
	eq(b, true, "mallas en rojo") eq(lv, false, "nivel bien")
	b, lv = C.RedLines({ { "Requiere nivel 27", 1, 0.1, 0.1 } }, pat)
	eq(b, false, "solo nivel") eq(lv, true, "nivel en rojo")
end)
test("mejoras: Evaluate con equipo falso", function()
	-- entorno: UnitLevel=26, UnitClass→"ROGUE", GetTalentTabInfo (3 árboles, 0/11/3 puntos), GetInventoryItemLink,
	-- GetItemInfo (nombre, enlace, calidad, nivel, nivel requerido 25, …, equipLoc, icono, precio de venta), GetItemStats.
	local r = UP:Evaluate(LINK_PECHO, UP:State())
	eq(r.replaced, 5, "pecho") eq(r.req, 25, "nivel") eq(r.usable, true, "usable")
	eq(UP:Evaluate(LINK_SIN_DATOS, UP:State()), nil, "datos aún no cargados")
end)
test("mejoras: entrenador guarda lo no aprendido y la reserva lo suma", function()
	-- GetNumTrainerServices=3, GetTrainerServiceInfo(i) → categorías "available","unavailable","used"
	UP:ReadTrainer()
	eq(#HUI.char.upTrainer.list, 2, "sin lo ya aprendido")
	eq(UP:Budget().train, 5000, "nivel 26 + 2")
end)
test("mejoras: en Retail no hace nada", function()
	-- HUI.IS_FOREVER = false → UP:Enable() no registra eventos ni llama a UpScan.Init
end)
```

- [ ] **Step 2: Ejecutar y comprobar que fallan.**
- [ ] **Step 3: Implementar** `UpCore.RedLines` en `UpgradesCore.lua` y `Modules/Upgrades.lua` según Interfaces. Doble arma: `CanDualWield()` si existe; si no, falso. `total` = suma de `worn[*].score`. Textos nuevos (si los hay) con su inglés en `Locale.lua`. Valores de serie en `Core.lua`. TOC: `Modules\Upgrades.lua`.
- [ ] **Step 4: Ejecutar y comprobar que pasan.** `lua5.1 tests/run.lua`, `luac5.1 -p`, `python3 -I tests/missing_locale.py .`, `sh sync_forever.sh`.

---

### Task 5: Línea en el tooltip, aviso al abrir la subasta y comando `/enso mejoras`

**Files:**
- Modify: `Modules/Upgrades.lua`, `Locale.lua`, `tests/upgrades_spec.lua`

**Interfaces:**
- Consumes: `UP:Evaluate`, `UP:State`, `UP:Rows`, `UP:Cfg`, `UpScan.Data`, `UpScan.Key`, `UpCore.Money`, `UpCore.Net`.
- Produces: `UP:TooltipLines(link) -> { {text, r, g, b}, ... }|nil` (pura respecto de su entrada; la usa el gancho y la prueba).

Textos (español → inglés): «Ensō · mejora +%s%% (%s)» → «Ensō · upgrade +%s%% (%s)»; «Ensō · mejora +%s%% al nivel %d» → «Ensō · upgrade +%s%% at level %d»; «En la subasta desde %s · neto %s» → «On the auction house from %s · net %s»; «Mejoras: %d caben en lo disponible.» → «Upgrades: %d fit what you can spend.». El % con una cifra decimal y coma en español (`12`, `0,8`), punto en inglés. Nombre de la ranura: `_G[equipLoc]` (cadena localizada del cliente).

- [ ] **Step 1: Escribir las pruebas que fallan:**

```lua
test("tooltip: mejora con precio del escaneo", function()
	local t = UP:TooltipLines(LINK_PECHO)
	eq(#t, 2, "dos líneas") eq(t[1][1]:find("+12", 1, true) ~= nil, true, "mejora")
	eq(t[2][1]:find("6o 40p", 1, true) ~= nil, true, "precio")
end)
test("tooltip: nivel futuro, no mejora y apagado", function()
	eq(UP:TooltipLines(LINK_NIVEL27)[1][1]:find("27", 1, true) ~= nil, true, "al nivel 27")
	eq(UP:TooltipLines(LINK_PEOR), nil, "no mejora: nada")
	HUI.db.upgrades.tooltip = false eq(UP:TooltipLines(LINK_PECHO), nil, "apagado")
end)
```

- [ ] **Step 2: Ejecutar y comprobar que fallan.**
- [ ] **Step 3: Implementar.** Gancho del tooltip como `Modules/Stock.lua` (`ST:HookTooltips`: `TooltipDataProcessor` si existe, si no `OnTooltipSetItem` en `GameTooltip` e `ItemRefTooltip`, todo dentro de `pcall`): separador y las líneas en el color de acento. Aviso: en `AUCTION_HOUSE_SHOW`, si `warn` y hay `UpScan.Data()`, `UP:Rows` y, si hay filas COMPRAR, una línea con `HUI:Print`. Comando con `HUI:RegisterCommand("mejoras", L["mejoras en la subasta (Forever)"], fn)`: sin argumento abre la subasta en la pestaña si está abierta (si no, imprime que hay que abrirla); `escaneo` imprime hora, cantidad de piezas y 3 claves de ejemplo con su enlace y precio (prueba en el juego de que llegan sufijos y precios); `stats` imprime las claves y valores de `GetItemStats` del objeto bajo el ratón (para que el autor vea las claves reales de Forever).
- [ ] **Step 4: Ejecutar y comprobar que pasan.** `lua5.1 tests/run.lua`, `luac5.1 -p`, `python3 -I tests/missing_locale.py .`, `sh sync_forever.sh`.

---

### Task 6: Pestaña «Ensō · Mejoras» en la subasta

**Files:**
- Create: `Modules/UpgradesUI.lua`
- Modify: `Enso.toc`, `Locale.lua`, `tests/upgrades_spec.lua`

**Interfaces:**
- Consumes: `UP:Rows`, `UP:Budget`, `UP:State`, `UP:Cfg`, `UpCore.Sort`, `UpCore.BestCombo`, `UpCore.Money`, `UpCore.GROUPS`, `UpScan.Start`, `UpScan.Remaining`, `UpScan.Data`, `UpScan.OnDone`.
- Produces: `UP.UI = { Build(), Show(), Hide(), Refresh(), SearchInAH(name) }`; la pestaña se crea en el primer `AUCTION_HOUSE_SHOW`.

Contenido y textos = la sección «Pestaña en la subasta» de la spec y la maqueta (cabecera con ORO / RESERVA / DISPONIBLE y ESCANEAR, filtros de ranura y orden, lista con PRECIO / NETO / VEREDICTO, detalle, mejor combinación, pie con reserva e interruptor de montura). Veredictos: «COMPRAR» → «BUY», «CARO» → «PRICEY», «NIVEL %d» → «LEVEL %d»; colores: acento, naranja `{1, 0.62, 0.26}`, gris. Aspecto: el del look activo, como `Modules/Installer.lua` (paleta, letras, esquinas); nada de brillos.

- [ ] **Step 1: Escribir las pruebas que fallan** (con un `AuctionHouseFrame` falso hecho con `stub.CreateFrame`, con `Tabs = { tab1, tab2, tab3 }` y los `PanelTemplates_*` como funciones vacías):

```lua
test("pestaña: se crea una vez al abrir la subasta, al final de las de Blizzard", function()
	fire("AUCTION_HOUSE_SHOW") fire("AUCTION_HOUSE_SHOW")
	eq(#AuctionHouseFrame.Tabs, 4, "una sola pestaña nueva")
end)
test("pestaña: elegir otra pestaña de Blizzard oculta el panel", function()
	UP.UI.Show() eq(UP.UI.panel:IsShown(), true, "visible")
	AuctionHouseFrame:SetDisplayMode("x") eq(UP.UI.panel:IsShown(), false, "oculto")
end)
test("pestaña: filtros y orden aplicados a las filas", function()
	-- UP:Rows falso que devuelve 3 filas (pecho, pies, arma); filtro "chest" → 1 fila visible; orden "cheap" → la más barata primero
end)
```

- [ ] **Step 2: Ejecutar y comprobar que fallan.**
- [ ] **Step 3: Implementar.** Pestaña: `CreateFrame("Button", "EnsoUpgradesTab", AuctionHouseFrame, "AuctionHouseFrameDisplayModeTabTemplate")` si la plantilla existe (si no, botón propio con el mismo tamaño), añadida a `AuctionHouseFrame.Tabs`, `PanelTemplates_SetNumTabs`, anclada a la derecha de la última. El panel es hijo de `AuctionHouseFrame`, ocupa su área de contenido con fondo opaco y nivel de marco por encima; al elegir la pestaña se muestra, y `hooksecurefunc(AuctionHouseFrame, "SetDisplayMode", …)` lo oculta y deselecciona la pestaña. Lista con filas reutilizadas (sin crear marcos por cada refresco) y desplazamiento con la rueda. ESCANEAR desactivado mientras `UpScan.Remaining() > 0` (texto «espera %s»). `SearchInAH(name)`: si existen `AuctionHouseFrame.SetDisplayMode`, `AuctionHouseFrameDisplayMode.Buy` y `AuctionHouseFrame.SearchBar` con `SetSearchText`/`StartSearch`, cambia a Comprar y busca el nombre; si no, solo imprime el nombre. Nada de compra directa. El interruptor de montura escribe `HUI.db.upgrades.mount` y refresca. TOC: `Modules\UpgradesUI.lua`.
- [ ] **Step 4: Ejecutar y comprobar que pasan.** `lua5.1 tests/run.lua`, `luac5.1 -p`, `python3 -I tests/missing_locale.py .`, `sh sync_forever.sh`.
- [ ] **Step 5: Prueba del autor en el juego** (anotarla en el informe, no bloquea): reiniciar el juego, abrir la subasta, pestaña visible y comprar de Blizzard funcionando igual.

---

### Task 7: Columna «Ensō» en la búsqueda de Blizzard

**Files:**
- Modify: `Modules/UpgradesUI.lua`, `Locale.lua`, `tests/upgrades_spec.lua`

**Interfaces:**
- Consumes: `UP:Evaluate`, `UP:State`, `UP:Cfg("column")`.
- Produces: `UP.UI.BrowseText(itemKey) -> text, r, g, b` — `itemKey = { itemID, itemSuffix }` (como en los resultados de la búsqueda moderna); arma un enlace `"item:" .. itemID .. ":0:0:0:0:0:" .. (itemSuffix or 0)` para evaluar. Devuelve `"+12%"` (acento), `"—"` (gris) si no sirve o no mejora, `"niv. 27"` (gris) si es de nivel futuro; `nil` si faltan datos del objeto.

- [ ] **Step 1: Escribir las pruebas que fallan:**

```lua
test("columna: texto por resultado", function()
	eq((UP.UI.BrowseText({ itemID = 1234, itemSuffix = -17 })), "+12%", "mejora")
	eq((UP.UI.BrowseText({ itemID = 4321 })), "—", "no sirve")
	eq((UP.UI.BrowseText({ itemID = 2727 })), "niv. 27", "nivel futuro")
	HUI.db.upgrades.column = false eq(UP.UI.BrowseText({ itemID = 1234, itemSuffix = -17 }), nil, "apagada")
end)
```

- [ ] **Step 2: Ejecutar y comprobar que fallan.**
- [ ] **Step 3: Implementar.** Enganchar el refresco de las filas de `AuctionHouseFrame.BrowseResultsFrame.ItemList` (con `hooksecurefunc` sobre su método de refresco o el `ScrollBox` de filas; cada fila con `rowData.itemKey`) y poner un `FontString` propio por fila, a la derecha del nombre. Si la estructura no está (otra versión del cliente), no hacer nada y no dar error. Nada de tocar funciones protegidas ni reemplazar métodos de Blizzard (solo `hooksecurefunc`).
- [ ] **Step 4: Ejecutar y comprobar que pasan.** `lua5.1 tests/run.lua`, `luac5.1 -p`, `sh sync_forever.sh`.

---

### Task 8: Página «MEJORAS» en la configuración, interruptor del módulo y README

**Files:**
- Modify: `Modules/Config.lua`, `Locale.lua`, `README.md`, `README.en.md`, `tests/upgrades_spec.lua` (si hace falta)

**Interfaces:**
- Consumes: `UP:Cfg`, `UP:State`, `UP:Invalidate`, `HUI.char.upWeights`, `ns.STAT_WEIGHTS`, `UP.UI.Refresh` (si la pestaña existe).
- Produces: `CF:BuildUpgrades(p)`.

- [ ] **Step 1: Escribir la prueba que falla** (con el `new()` de `tests/modules_spec.lua` o uno propio, cargando `Modules/Config.lua` solo si es viable; si no lo es, prueba sobre una función pura nueva `UP:WeightKeys(state) -> { statKey, ... }` que da las estadísticas que se muestran: las de peso de serie > 0 del arquetipo activo, en orden fijo):

```lua
test("configuración: estadísticas que se muestran para el pícaro", function()
	local keys = UP:WeightKeys(UP:State())
	eq(keys[1], "ITEM_MOD_AGILITY_SHORT", "agilidad primero")
	-- ninguna clave con peso de serie 0 (p. ej. ITEM_MOD_SPELL_HEALING_DONE_SHORT para el pícaro)
end)
```

- [ ] **Step 2: Ejecutar y comprobar que falla.**
- [ ] **Step 3: Implementar.** Sección nueva solo en Forever, como la del panel de clase: entrada `{ "UPGRADES", <icono existente en Media> }` en `SECTIONS` y en el grupo «EXTRAS» de `NAV_GROUPS` tras `AUTOMATION`, `BUILDERS.UPGRADES = "BuildUpgrades"`, título visible «MEJORAS» / «UPGRADES» con el mismo mecanismo que usan las otras secciones. Contenido (helpers de `Config.lua`: `Section`, `Label`, `Slider`, `Choice`, `Button`, como `CF:BuildMythic`):
  - «CUÁNTO VALE CADA ESTADÍSTICA» + nota «<clase> · <árbol>»: un deslizador 0–3 (paso 0,1) por cada clave de `UP:WeightKeys`, con la etiqueta `_G[statKey]` (o «DPS del arma» / «DPS a distancia» para las seudo-claves); escribe en `HUI.char.upWeights` y llama `UP:Invalidate()`. Botón «Valores de Ensō» borra los personalizados de ese árbol.
  - «PARA NO QUEDAR EN LA RUINA»: deslizador «Entrenamiento: próximos niveles» 0–5; «Ahorro para la montura» SÍ/NO + deslizador 0–200 oro (paso 5); nota «Precios leídos de tu entrenador la última vez que lo abriste.»
  - «LISTA»: deslizador «Mejora mínima» 0–5 (paso 0,5, formato «%s%%»); SÍ/NO para tooltip, columna, aviso, próximos 2 niveles.
  - En MÓDULOS: `MODULE_NAMES.Upgrades = L["Mejoras en la subasta (Forever)"]` y `CLIENT_ONLY.Upgrades = "FOREVER"`.
  - README.md y README.en.md: una línea en la lista de funciones de Forever describiendo la pestaña de mejoras (los dos iguales en contenido).
- [ ] **Step 4: Ejecutar y comprobar que pasa todo.** `lua5.1 tests/run.lua`, `luac5.1 -p Modules/Config.lua`, `python3 -I tests/missing_locale.py .` → 0 faltantes, `sh sync_forever.sh`.
- [ ] **Step 5: Lista de pruebas del autor en el juego** (al final del informe): reiniciar el juego; `/enso mejoras stats` sobre una pieza (claves reales); ESCANEAR y `/enso mejoras escaneo` (sufijos y precios); la pestaña con filtros, orden, detalle, combinación y montura; tooltip; columna en la búsqueda; la página MEJORAS; que comprar con Blizzard sigue igual.
