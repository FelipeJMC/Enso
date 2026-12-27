# Seguimiento de misiones de Ensō — plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Lista de misiones propia bajo el minimapa, en ZEN «Cuentas» y POP «Sobria», con una destacada que cambia sola, en Retail y WoW Forever.

**Architecture:** `QuestCore` (lógica pura: opciones, avance, destacada, grupos) → `QuestData` (lee el juego y devuelve misiones) → `QuestDraw` (pinta un modelo) → `QuestList` (eventos, colocación, combate, ratón, objetos). `Modules/Objectives.lua` sigue siendo el módulo registrado: decide quién muestra las misiones y aparta las dos secciones de Blizzard. `QuestOptions` arma la página a partir de la lista de opciones de `QuestCore`.

**Tech Stack:** Lua 5.1, API de WoW (Retail y Forever 16001), pruebas offline con `tests/stub.lua`.

**Spec:** `docs/superpowers/specs/2026-12-27-objetivos-design.md` · Maqueta: https://claude.ai/artifact/5FPNurk8xsXpLPBLMExT1v

## Global Constraints

- Mismo código en Retail y Forever (`HUI.IS_FOREVER`). Toda función del juego que pueda faltar se comprueba antes de llamarla; se lee con `ns.PlateBase.Safe` (nil si falla o es secreto).
- **No copiar código** de otros addons de misiones ni abrir sus archivos.
- **Nunca** escribir campos en tablas o marcos de Blizzard ni llamar a sus funciones de actualización (`Update`, `MarkDirty`, `SetModuleContainer`, `SetCollapsed`, `SetHeight` del contenedor). Solo `hooksecurefunc`, `ClearAllPoints`/`SetPoint`, `SetAlpha` y `EnableMouse`.
- `Enso_QuestList` no puede tener descendientes seguros ni marcos seguros anclados a él.
- Colores y medidas: los del spec, sección «Cómo se ven». Los tamaños de letra son finales: se multiplican por `HUI.db.style.fontScale or 1`, no por `HUI:FS`.
- Sin brillos ni pulsos. Sin códigos tácticos en textos visibles. «Enso» en ASCII en el código.
- Texto visible nuevo: `L["español"]` más su inglés en `Locale.lua`.
- Verificación al cerrar cada tarea: `lua5.1 tests/run.lua` (de partida: 470 pasan, 0 fallan), `luac5.1 -p` en cada `.lua` tocado (y `rm -f luac.out`), `python3 -I tests/missing_locale.py .` → 0 faltantes, y `sh sync_forever.sh`.
- **Sin commits**: el autor los pide. Archivos nuevos en el TOC → hay que reiniciar el juego entero.

## Review Focus

1. **Entregar o dejar de seguir la destacada o la fijada**: no queda un hueco ni una misión fantasma; pasa a la siguiente. → Task 2.
2. **Entrar al juego o cambiar de zona**: la primera lectura no cuenta como avance y la destacada no salta. → Task 2.
3. **Abrir el mapa en otra zona**: «de tu zona» no cambia. → Task 3.
4. **Matar algo en combate con objeto de misión visible**: la lista se actualiza sin tocar los botones seguros. → Task 8.
5. **Sin ninguna misión seguida**: no queda cabecera, panel vacío ni zona que capture el ratón. → Task 5.

---

## Estructura de archivos

| Archivo | Responsabilidad |
|---|---|
| `Modules/QuestCore.lua` (nuevo) | `ns.QuestCore`: opciones y valores de serie, avance, destacada, grupos, otros addons. Sin marcos. |
| `Modules/QuestData.lua` (nuevo) | `ns.QuestData`: lee el registro de misiones; datos de muestra. |
| `Modules/QuestDraw.lua` (nuevo) | `ns.QuestDraw`: crea y pinta la lista en ZEN y POP. También sirve a la vista previa. |
| `Modules/QuestList.lua` (nuevo) | `ns.QuestList`: marco, eventos, combate, ratón, menú y objetos de misión. |
| `Modules/QuestOptions.lua` (nuevo) | Página HUB › Objectives. |
| `Modules/Objectives.lua` | Quién muestra las misiones; aparta las secciones de Blizzard; piel de las demás. |
| `Modules/Mythic.lua`, `Modules/Arrange.lua` | Esconderla en llaves; colocarla bajo el minimapa. |
| `Modules/Config.lua` | Enganchar la página (`BuildObjectives`). |
| `tests/quests_spec.lua` (nuevo), `tests/run.lua` | Pruebas; añadir a `SPECS`. |

Orden en `Enso.toc`: `QuestCore`, `QuestData`, `QuestDraw`, `QuestList` justo después de `Modules\Objectives.lua` (que los usa solo al activarse); `QuestOptions` después de `Modules\PlateOptions.lua`. Como `PlateBase` carga más tarde, `QuestData` lee `ns.PlateBase.Safe` al usarlo, no al cargar.

`tests/quests_spec.lua` sigue el patrón de `tests/plates_spec.lua`. Nombres usados abajo: `QC = ns.QuestCore`, `QD = ns.QuestData`, `QW = ns.QuestDraw`, `QL = ns.QuestList`; `log{...}` define el registro falso; `fire(evento, ...)` dispara un evento; `tick(seg)` adelanta el reloj y los temporizadores.

### La misión, tal como viaja entre archivos

```lua
-- Quest
{ id = 101, title = "Bone Collector", level = 39, zone = true,   -- zone: de tu zona
  state = "active",                    -- "active" | "ready" | "failed"
  objs = { { text = "Kodo Bone", have = 3, need = 10, done = false } },
  pct = nil,                           -- 0–100 si va por porcentaje
  ends = nil,                          -- GetTime() en que acaba el tiempo
  place = nil,                         -- lugar de entrega, si el juego lo da
  item = nil,                          -- { link =, icon =, charges = }
  kind = "loot" }                      -- "kill" | "loot" | "talk" | "other"
```

---

# Etapa 1 · La lista

### Task 1: Opciones y valores de serie

**Files:** Create `Modules/QuestCore.lua`, `tests/quests_spec.lua` · Modify `tests/run.lua`, `Enso.toc`

**Interfaces — Produces:**
- `QC.Look(look) -> "MINIMAL"|"ALEGRE"` (cualquier otro → `MINIMAL`)
- `QC.SCHEMA = { { key=, kind="bool"|"num"|"choice"|"font", min=, max=, step=, values=, label=, group= }, ... }`
- `QC.Default(look, key)`, `QC.Get(db, look, key)`, `QC.Set(db, look, key, value)`, `QC.Reset(db)`; `db` = `HUI.db.objectives`; lo cambiado se guarda en `db.own[key]`
- `QC.OtherTracker(isLoaded) -> nombre|nil`

| key | kind | de serie | rango |
|---|---|---|---|
| `who` | choice | SKIN (hasta la Task 10) | ENSO, SKIN (Blizzard con la piel de 1.4.1), BLIZZARD |
| `scale` | num | 1 | 0.6–1.6, 0.05 |
| `width` | num | ZEN 370, POP 300 | 200–420, 10 |
| `maxh` | num | 540 | 200–900, 20 |
| `face` | font | `"STYLE"` | claves de `CF.FontItems()` |
| `titleSize`, `objSize` | num | 1 | 0.7–1.6, 0.05 |
| `gap` | num | 0 | 0–12, 1 |
| `focus` | choice | LAST | LAST, PIN, NONE |
| `level`, `place`, `counter` | bool | true | |
| `ready` | choice | BOTTOM | BOTTOM, TOP, HIDE |
| `combat` | choice | ZONE | ALL, ZONE, NONE |
| `align` | choice | ZEN RIGHT, POP LEFT | RIGHT, LEFT |
| `back` | num | ZEN 0, POP 0.8 | 0–1, 0.05 |

- [ ] **Step 1: Pruebas que fallan**

```lua
test("misiones: cada opción tiene valor de serie en los dos estilos", function()
	for _, look in ipairs({ "MINIMAL", "ALEGRE" }) do
		for _, o in ipairs(QC.SCHEMA) do eq(QC.Default(look, o.key) ~= nil, true, look .. o.key) end
	end
	eq(QC.Default("MINIMAL", "back"), 0, "ZEN sin fondo")
	eq(QC.Default("ALEGRE", "back"), 0.8, "POP 80 %")
	eq(QC.Default("ESTELAR", "align"), "RIGHT", "congelados = ZEN")
end)
test("misiones: solo se guarda lo cambiado y lo dañado se ignora", function()
	local db = { font = 1.2, bg = 0.5 }
	QC.Set(db, "MINIMAL", "width", 300) eq(QC.Get(db, "MINIMAL", "width"), 300, "cambiado")
	QC.Set(db, "MINIMAL", "width", 270) eq(db.own, nil, "sin restos")
	eq(db.font, 1.2, "los ajustes de la piel de Blizzard no se tocan")
	db.own = { width = "ancho", maxh = 5000, focus = "OTRA", nuevo = 1 }
	eq(QC.Get(db, "MINIMAL", "width"), 270, "tipo equivocado")
	eq(QC.Get(db, "MINIMAL", "maxh"), 900, "fuera de rango: al límite")
	eq(QC.Get(db, "MINIMAL", "focus"), "LAST", "valor desconocido")
end)
test("misiones: otro addon de misiones", function()
	eq(QC.OtherTracker(function(n) return n == "!KalielsTracker" end), "Kaliel's Tracker", "Kaliel")
	eq(QC.OtherTracker(function(n) return n == "EllesmereUIQuestTracker" end), "EllesmereUI Quest Tracker", "Ellesmere")
	eq(QC.OtherTracker(function(n) return n == "QuestieDB" end), nil, "solo la base de datos no cuenta")
	eq(QC.OtherTracker(function() return false end), nil, "ninguno")
end)
```

- [ ] **Step 2:** `lua5.1 tests/run.lua` → fallan las tres.
- [ ] **Step 3: Implementar.** Addons: `!KalielsTracker`, `EllesmereUIQuestTracker`, `Questie`, `SorhaQuestLog`.
- [ ] **Step 4:** Verificación completa.

### Task 2: Avance, destacada y grupos

**Files:** Modify `Modules/QuestCore.lua`, `tests/quests_spec.lua`

**Interfaces — Produces:**
- `QC.Progress(quest) -> frac, have, need`: fracción 0–1 de todos los objetivos juntos. Con un objetivo, `have`/`need` son su cuenta; con varios, objetivos terminados y total; con `pct`, `frac = pct/100` y `have`/`need` nil
- `QC.NewFocus(saved) -> F`; `saved = { last = id, pin = id }` (vive en `HUI.char.quests`)
- `QC.Advance(F, quests, now)`: compara con la lectura anterior y anota qué avanzó
- `QC.Focus(F, quests, mode, now) -> questID|nil`; `QC.TogglePin(F, id)`
- `QC.HOLD = 8`
- `QC.Groups(quests, focusID, opts) -> { { key="focus"|"zone"|"away"|"ready", list={...} }, ... }`; `opts = { ready=, combat=, inCombat= }`; sin grupos vacíos

- [ ] **Step 1: Pruebas que fallan** (`q(id, have, need, extra)` crea una misión de tu zona con un objetivo)

```lua
test("misiones: avance de una o varias cuentas y de porcentaje", function()
	local f, h, n = QC.Progress(q(1, 3, 10)) eq(f, 0.3, "una") eq(h, 3, "llevas") eq(n, 10, "total")
	local many = { objs = { { have = 0, need = 1 }, { have = 2, need = 4 }, { have = 8, need = 8, done = true } } }
	f, h, n = QC.Progress(many) eq(f, 0.5, "media de los tres") eq(h, 1, "terminados") eq(n, 3, "objetivos")
	f, h = QC.Progress({ pct = 72, objs = {} }) eq(f, 0.72, "porcentaje") eq(h, nil, "sin cuenta")
	eq((QC.Progress({ objs = {} })), 0, "sin objetivos")
end)
test("misiones: la destacada es la última que avanzó y la primera lectura no cuenta", function()
	local F = QC.NewFocus({ last = 2 })
	QC.Advance(F, { q(1, 0, 5), q(2, 1, 5), q(3, 0, 5) }, 0)
	eq(QC.Focus(F, { q(1, 0, 5), q(2, 1, 5), q(3, 0, 5) }, "LAST", 0), 2, "la recordada")
	local now = { q(1, 0, 5), q(2, 1, 5), q(3, 1, 5) }
	QC.Advance(F, now, 1) eq(QC.Focus(F, now, "LAST", 1), 3, "avanzó la 3")
	now = { q(2, 1, 5), q(1, 0, 5), q(3, 1, 5) }
	QC.Advance(F, now, 2) eq(QC.Focus(F, now, "LAST", 2), 3, "reordenar no cambia nada")
end)
test("misiones: completada se queda 8 s y luego pasa a la anterior", function()
	local F = QC.NewFocus()
	QC.Advance(F, { q(1, 0, 5), q(2, 0, 2), q(3, 0, 5) }, 0)
	QC.Advance(F, { q(1, 1, 5), q(2, 0, 2), q(3, 0, 5) }, 1)
	local now = { q(1, 1, 5), q(2, 2, 2, { state = "ready" }), q(3, 0, 5) }
	QC.Advance(F, now, 2)
	eq(QC.Focus(F, now, "LAST", 9.9), 2, "todavía")
	eq(QC.Focus(F, now, "LAST", 10), 1, "la que avanzó antes")
end)
test("misiones: entregar la destacada, y quedarse solo con listas", function()
	local F = QC.NewFocus({ last = 9 })
	local now = { q(1, 0, 5, { zone = false }), q(2, 0, 5) }
	QC.Advance(F, now, 0) eq(QC.Focus(F, now, "LAST", 0), 2, "la primera de la zona")
	eq(QC.Focus(F, { q(3, 5, 5, { state = "ready" }) }, "LAST", 0), nil, "solo listas")
	eq(QC.Focus(F, {}, "LAST", 0), nil, "ninguna")
end)
test("misiones: fijar, soltar y los otros modos", function()
	local F = QC.NewFocus()
	local now = { q(1, 0, 5), q(2, 0, 5) }
	QC.Advance(F, now, 0) QC.TogglePin(F, 1)
	QC.Advance(F, { q(1, 0, 5), q(2, 1, 5) }, 1)
	eq(QC.Focus(F, now, "LAST", 1), 1, "fijada: no cambia")
	eq(QC.Focus(F, now, "NONE", 1), nil, "ninguna")
	eq(QC.Focus(F, { q(1, 5, 5, { state = "ready" }), q(2, 1, 5) }, "PIN", 60), 1, "fijada y completa: sigue")
	eq(QC.Focus(F, { q(2, 1, 5) }, "LAST", 2), 2, "la fijada ya no está: se suelta")
	QC.TogglePin(F, 2) QC.TogglePin(F, 2)
	eq(QC.Focus(F, now, "PIN", 3), nil, "soltada")
end)
test("misiones: grupos y combate", function()
	local all = { q(1, 0, 5, { zone = false }), q(2, 0, 5, { state = "failed" }), q(3, 0, 5), q(4, 0, 5),
		q(5, 5, 5, { state = "ready", zone = false }), q(6, 5, 5, { state = "ready" }) }
	local function keys(o) local s = {} for _, g in ipairs(QC.Groups(all, 4, o)) do
		local ids = {} for _, x in ipairs(g.list) do ids[#ids + 1] = x.id end s[#s + 1] = g.key .. table.concat(ids, ",") end return table.concat(s, " ") end
	eq(keys({ ready = "BOTTOM", combat = "ZONE" }), "focus4 zone3,2 away1 ready6,5", "de serie; fallida al final")
	eq(keys({ ready = "TOP", combat = "ZONE" }), "focus4 ready6,5 zone3,2 away1", "arriba")
	eq(keys({ ready = "HIDE", combat = "ZONE" }), "focus4 zone3,2 away1", "ocultas")
	eq(keys({ ready = "BOTTOM", combat = "ZONE", inCombat = true }), "focus4 zone3,2", "peleando")
	eq(keys({ ready = "BOTTOM", combat = "NONE", inCombat = true }), "", "nada")
end)
```

- [ ] **Step 2:** Fallan las seis.
- [ ] **Step 3: Implementar.** `Advance` guarda por misión la suma de `have`, los objetivos terminados, `pct` y `state`; avanza si alguno sube. Mantiene una lista de ids por orden de avance (máximo 25). Una misión que desaparece sale de la lectura anterior: si vuelve, no cuenta como avance.
- [ ] **Step 4:** Verificación completa.

### Task 3: Leer las misiones del juego

**Files:** Create `Modules/QuestData.lua` · Modify `Enso.toc`, `tests/quests_spec.lua`

**Interfaces — Produces:**
- `QD.Read() -> { Quest, ... }` en el orden de `C_QuestLog.GetQuestIDForQuestWatchIndex`
- `QD.Popups() -> { { id =, title =, kind = "OFFER"|"COMPLETE" }, ... }`
- `QD.Sample(n) -> { Quest, ... }`: las 18 de la maqueta (`LONG` y `READY`), sin tocar el juego
- `QD.Split(text) -> nombre, have, need`

- [ ] **Step 1: Pruebas que fallan**, por nombre y aserciones:
  - «texto del objetivo»: `"3/10 Kodo Bone"` y `"Kodo Bone: 3/10"` → `"Kodo Bone", 3, 10`; `"Habla con Marshal"` → el texto, nil, nil. Si el juego da `numFulfilled`/`numRequired`, mandan sobre el texto.
  - «no salen» las que tienen `isTask`, `isBounty` o `isHidden`, ni un id sin entrada en el registro.
  - «estado»: `IsFailed` → failed; `ReadyForTurnIn` o `IsComplete` → ready; misión sin objetivos y completa → ready.
  - «de tu zona»: está en `C_QuestLog.GetQuestsOnMap(C_Map.GetBestMapForUnit("player"))` → true; su encabezado (`GetHeaderIndexForQuest`) es `GetRealZoneText()` → true; si no, false. Con el mapa abierto en otra zona (`isOnMap` cambiado) el resultado es el mismo. Sin mapa (nil) usa solo el encabezado.
  - «lugar»: nombre del mapa de `C_QuestLog.GetNextWaypoint`; nil si no lo da. Nunca texto inventado.
  - «falta una función del juego o devuelve un secreto»: la misión sale con lo que haya y sin error.
- [ ] **Step 2:** Fallan.
- [ ] **Step 3: Implementar.** Tiempo: `GetTimeAllowed` → `ends = GetTime() + total - elapsed`, solo si `total > 0`. Porcentaje: objetivo de tipo `"progressbar"` → `GetQuestProgressBarPercent`. Objeto: `GetQuestLogSpecialItemInfo(logIndex)`. `kind`: tipo del objetivo `monster` → kill, `item` → loot, sin cuenta → talk, resto → other.
- [ ] **Step 4:** Verificación completa.

### Task 4: Dibujar la lista

**Files:** Create `Modules/QuestDraw.lua` · Modify `Enso.toc`, `Locale.lua`, `tests/quests_spec.lua`

**Interfaces:**
- Consumes: `QC.Progress`, `QC.Groups`, `QC.Get`
- Produces: `QW.New(parent, look) -> V` (marco con `V.head`, `V.scroll`, `V.rows`); `V:Paint(model, get)`; `V:Height()`; `V:ScrollBy(n)`; `model = { groups=, popups=, total=, ready= }`; `get(key)` devuelve una opción; `QW.LevelColor(look, level, playerLevel) -> r, g, b`

- [ ] **Step 1: Pruebas que fallan**, por nombre y aserciones:
  - «ZEN»: con la destacada `q(1, 1, 2)`, el círculo dice «1» y «de 2», nombre 22, objetivo 15; una fila mide 25; todos los círculos comparten el mismo centro horizontal.
  - «POP»: ancho 270, fondo `(27,28,39)/255` con alfa 0.8; barra de la destacada al 50 %; una lista usa verde y ninguna otra lo usa.
  - «otras zonas al 60 %» y «fallida en rojo suave con «Fallida»».
  - «pintar dos veces no crea marcos nuevos» y «de 18 a 3 misiones no deja filas viejas a la vista».
  - «alto máximo»: 18 misiones con `maxh` 480 → `V:Height() <= 480`; destacada fuera del desplazamiento; el texto dice cuántas quedan y baja al recorrer; con 3 misiones no hay barra ni rueda (`EnableMouseWheel(false)`).
  - «nombre muy largo»: se corta antes de la cuenta, sin pisarla (ancho del nombre + cuenta + círculo ≤ `width`).
  - «alinear a la izquierda» refleja la columna de círculos.
- [ ] **Step 2:** Fallan.
- [ ] **Step 3: Implementar.** Círculos: `Cooldown` en pausa, con `SetSwipeTexture` (`Agua/enso.tga` el grande; `Minimal/ring.tga` los demás y el aro de POP), `SetReverse(true)`, sin borde ni números, colocado en la fracción con `SetCooldown(GetTime() - 1000 * f, 1000)` y `Pause()`; en 0 se oculta y en 1 se pinta la textura entera. Debajo, la misma textura tenue como fondo. El grande gira 30° para que el trazo empiece donde el dibujo. Letras con `fs:SetFont` directo. Nada de esto captura el ratón salvo las filas.
- [ ] **Step 4:** Verificación completa.

### Task 5: Ponerla en pantalla y apartar la de Blizzard

**Files:** Create `Modules/QuestList.lua` · Modify `Modules/Objectives.lua`, `Modules/Arrange.lua` (~179, ~1518, ~1542), `Enso.toc`, `tests/quests_spec.lua`, `tests/objectives_spec.lua`

**Interfaces:**
- Consumes: todo lo anterior
- Produces: `QL:Enable()`, `QL:Refresh()`, `QL:Queue()` (una actualización cada 0,1 s), `QL.anchor` (movible `"questlist"`), `QL.view`; `Objectives:Who() -> "ENSO"|"BLIZZARD", nombreDelOtro|nil`; `Objectives.Tidy()`

- [ ] **Step 1: Pruebas que fallan**, por nombre y aserciones:
  - «una ráfaga de avisos, una sola lectura»: 20 `QUEST_LOG_UPDATE` seguidos y `tick(0.1)` → `QD.Read` se llamó 1 vez.
  - «sin misiones seguidas»: la lista está oculta y no captura ratón ni rueda.
  - «completada»: a los 8 s se repinta sola, sin otro aviso del juego.
  - «Tidy»: con secciones [mazmorra, campaña, misiones, logros], campaña y misiones quedan en x = -5000 con alfa 0; mazmorra va por coordenadas justo debajo de la lista (anclada, la protegería si tuviera botones seguros) y logros tras mazmorra; no se escribe ningún campo en las secciones (comparar claves antes y después) ni se llama a `Update` o `MarkDirty`.
  - «quién»: `BLIZZARD` → ni lista ni piel; otro addon cargado → `Who()` devuelve `"BLIZZARD"` y su nombre, y no se toca nada; ENSO → lista propia y piel en las demás secciones.
  - «bloqueo»: `Enso_QuestList` no tiene descendientes seguros.
- [ ] **Step 2:** Fallan.
- [ ] **Step 3: Implementar.**
  - `QL.anchor`: `Enso_QuestAnchor`, 270 × 40, `HUI:MakeMovable(anchor, "questlist", …)`; la lista cuelga de su borde de arriba, del lado de `align`, y crece hacia abajo. De serie, bajo el minimapa, donde `Arrange` pone hoy `ObjectiveTrackerFrame`. La lista no puede bajar de la pantalla: `maxh` se recorta al espacio que hay.
  - **Enganche:** el refresco diferido de Blizzard llama a una copia de `Update` guardada al cargar, así que engancharse a `ObjectiveTrackerFrame.Update` no serviría. `UpdateHeaderPosition` se llama al final de cada refresco y se busca por nombre: `hooksecurefunc(ObjectiveTrackerFrame, "UpdateHeaderPosition", Objectives.Tidy)`. Existe igual en las dos ramas. Si falta, se usa `EndLayout` de cada sección con `C_Timer.After(0, …)`.
  - `Tidy` recorre `ObjectiveTrackerFrame.modules` en orden y solo ancla las visibles con contenido. Si el marco está protegido en combate, solo baja el alfa y repite al salir.
  - Con Ensō: `Objectives.panel` y la cabecera de Blizzard a alfa 0 y su botón sin ratón, salvo que el seguimiento esté plegado (entonces se deja ver para poder abrirlo).
  - Avisos: `QUEST_LOG_UPDATE`, `QUEST_WATCH_LIST_CHANGED`, `QUEST_WATCH_UPDATE`, `QUEST_ACCEPTED`, `QUEST_REMOVED`, `QUEST_TURNED_IN`, `QUEST_POI_UPDATE`, `ZONE_CHANGED_NEW_AREA`, `ZONE_CHANGED`, `PLAYER_LEVEL_UP`, `PLAYER_ENTERING_WORLD`, `PLAYER_REGEN_DISABLED`, `PLAYER_REGEN_ENABLED`.
  - Provisional hasta la etapa 3: `/enso objetivos` alterna `who` y recarga; `/enso test objetivos` muestra `QD.Sample(18)`.
- [ ] **Step 4:** Verificación completa y `sh sync_forever.sh`.
- [ ] **Step 5: ALTO — prueba del autor** (reiniciar el juego). Que mire: tamaño frente a la maqueta; que la destacada cambie al avanzar; que «de tu zona» acierte, también con el mapa abierto en otra parte; cuántas listas muestran lugar; una mazmorra o evento debajo de la lista; un combate sin mensajes de acción bloqueada.

---

# Etapa 2 · Uso

### Task 6: Ratón y menú

**Files:** Modify `Modules/QuestList.lua`, `Locale.lua`, `tests/quests_spec.lua`

**Interfaces — Produces:** `QL:Click(id, button)`, `QL:Menu(id) -> { { text, func }, ... }`, `QL:Tooltip(row)`

- [ ] **Step 1: Pruebas que fallan**, por nombre y aserciones:
  - «clic fija y otro clic suelta»; se guarda en `HUI.char.quests.pin`.
  - «mayús + clic»: con el chat abierto llama a `ChatFrameUtil.TryInsertQuestLinkForQuestID` y no deja de seguir; con el chat cerrado llama a `C_QuestLog.RemoveQuestWatch`.
  - «menú»: detalles, seguir en el mapa, compartir (solo en grupo y si `C_QuestLog.IsPushableQuest`), dejar de seguir (solo si `QuestUtil.CanRemoveQuestWatch()`).
  - «detalles en combate»: no abre el mapa y lo dice en el chat.
  - «ayuda en grupo» usa `GameTooltip:SetQuestPartyProgress`; solo, lista todos los objetivos.
- [ ] **Step 2:** Fallan.
- [ ] **Step 3: Implementar.** Menú con `MenuUtil.CreateContextMenu`; detalles con `QuestMapFrame_OpenToQuestDetails`, o `ShowQuestComplete` si es de completar a distancia; mapa con `C_SuperTrack.SetSuperTrackedQuestID`; compartir con `QuestLogPushQuest`.
- [ ] **Step 4:** Verificación completa.

### Task 7: Avisos, plegar, tiempo y combate

**Files:** Modify `Modules/QuestList.lua`, `Modules/QuestDraw.lua`, `Modules/Mythic.lua` (~381–410), `Locale.lua`, `tests/quests_spec.lua`

**Interfaces — Produces:** `QL:SetHidden(reason, on)` con `reason` = `"mythic"`, `"arena"` o `"petbattle"`: se ve si no hay ningún motivo

- [ ] **Step 1: Pruebas que fallan**, por nombre y aserciones:
  - «aviso de misión»: `OFFER` → clic llama a `ShowQuestOffer`; `COMPLETE` → `ShowQuestComplete`; después `RemoveAutoQuestPopUp`. Sale aunque no se siga ninguna misión.
  - «plegar»: clic en la cabecera deja solo la cabecera; se recuerda en `HUI.char.quests.closed`; un aviso se ve igual plegada.
  - «tiempo»: 252 s → «4:12»; se repinta cada segundo solo mientras haya una misión con tiempo.
  - «combate»: con `ZONE`, al entrar desaparecen otras zonas y listas, y vuelven al salir; con `NONE` se oculta la lista.
  - «llave de Mythic+»: `MK:HideBlizzard(true)` la oculta y `false` la devuelve; dos motivos a la vez no se pisan.
- [ ] **Step 2:** Fallan.
- [ ] **Step 3: Implementar.** Fundido de 0,2 s al cambiar la destacada y avance de 0,3 s, con lo que ya usa `Anim.lua`.
- [ ] **Step 4:** Verificación completa.

### Task 8: Objetos de misión

**Files:** Modify `Modules/QuestCore.lua`, `Modules/QuestList.lua`, `Locale.lua`, `tests/quests_spec.lua`

**Interfaces — Produces:** `QC.Items(quests, focusID) -> { Quest, ... }` (máximo 3); `QL.items` (`Enso_QuestItem1..3`)

- [ ] **Step 1: Pruebas que fallan**, por nombre y aserciones:
  - «cuáles»: primero la destacada, luego las de tu zona en orden, sin repetir objeto, máximo 3; las de otras zonas no.
  - «en combate no se toca nada»: cambiar de destacada en combate no llama a `SetAttribute`, `SetPoint`, `Show` ni `Hide` en los botones; al salir se ponen al día.
  - «no cuelgan de la lista»: el padre es `UIParent` y su anclaje también.
  - «cargas y recarga» sí se actualizan en combate.
- [ ] **Step 2:** Fallan.
- [ ] **Step 3: Implementar.** Patrón de `Modules/Consumables.lua:112`: `SecureActionButtonTemplate`, `type1 = "item"`, `item1 = enlace`, `useOnKeyDown = false`, 39 de lado, uno debajo de otro con 4 de hueco. Coordenadas absolutas calculadas a partir de la destacada, del lado contrario al borde de la pantalla.
- [ ] **Step 4:** Verificación completa y `sh sync_forever.sh`.
- [ ] **Step 5: ALTO — prueba del autor:** usar un objeto de misión dentro y fuera de combate, el menú, compartir en grupo, un combate con varias misiones de la zona, plegar.

---

# Etapa 3 · Opciones y publicación

### Task 9: Página HUB › Objectives

**Files:** Create `Modules/QuestOptions.lua` · Modify `Modules/Config.lua` (~4685), `Enso.toc`, `Locale.lua`, `tests/quests_spec.lua`, `tests/menu_spec.lua`

**Interfaces — Produces:** `ns.QuestOptions.Rows() -> { { option, control }, ... }`: un control por cada entrada de `QC.SCHEMA`

- [ ] **Step 1: Pruebas que fallan**, por nombre y aserciones:
  - «cada opción tiene su control»: `#Rows() == #QC.SCHEMA` y su texto existe en `Locale.lua`.
  - «cambiar una opción repinta la vista previa y la lista»; cambiar `who` no aplica nada hasta recargar y ofrece el botón.
  - «ver lista larga» pone 18 de muestra en la lista real y se quita al cerrar la configuración o entrar en combate.
  - «restablecer» deja `db.own` en nil y no toca `font`, `bg` ni lo demás de la piel.
  - «otro addon activo»: la página dice cuál y los controles salen apagados.
- [ ] **Step 2:** Fallan.
- [ ] **Step 3: Implementar.** Dos columnas como la maqueta, con `CF.ui`. Vista previa: `QW.New` con `QD.Sample(4)`. Los ajustes de la piel de Blizzard que ya existen quedan al final, en un bloque para las demás secciones.
- [ ] **Step 4:** Verificación completa.

### Task 10: Encenderlo para todos

**Files:** Modify `Modules/QuestCore.lua`, `Locale.lua`, `README.md`, `README.en.md`, `CHANGELOG.md`, `docs/curseforge/page.md`, `tests/quests_spec.lua`

- [ ] **Step 1: Prueba que falla**

```lua
test("misiones al publicar: Enso en ZEN y POP, los congelados siguen igual", function()
	eq(QC.Get({}, "MINIMAL", "who"), "ENSO", "ZEN")
	eq(QC.Get({}, "ALEGRE", "who"), "ENSO", "POP")
	eq(QC.Get({}, "TACTICAL", "who"), "SKIN", "TÁCTICO")
	eq(QC.Get({ own = { who = "BLIZZARD" } }, "MINIMAL", "who"), "BLIZZARD", "se respeta lo elegido")
end)
```

- [ ] **Step 2:** Falla.
- [ ] **Step 3: Implementar.** El valor de serie de `who` depende del estilo real (`HUI.look`), no de `QC.Look`: `ENSO` solo en `MINIMAL` y `ALEGRE`. Quitar el alternador provisional de `/enso objetivos` (que ahora abre la página). README en los dos idiomas y registro de cambios, con cómo volver al de Blizzard.
- [ ] **Step 4:** Verificación completa, `sh sync_forever.sh` y repaso de los cinco puntos de Review Focus.
- [ ] **Step 5: ALTO — visto bueno del autor** en Forever y Retail. Versión, commit y publicación solo cuando él lo pida.
