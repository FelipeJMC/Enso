# Instalador 2 — plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Que instalar Ensō no quite ninguna barra en uso, quede centrado en pantallas anchas y se pueda deshacer del todo.

**Architecture:** `Before.lua` guarda y repone la interfaz anterior y define cuándo Ensō está «en espera» (sin crear módulos). `Modules/BarCensus.lua` lee las barras y decide el plan (lógica pura más una capa fina de lectura). `Arrange.lua` coloca las barras del plan, aparta lo que pisen y trabaja dentro de una zona centrada. El instalador gana un paso y Configuración una página.

**Tech Stack:** Lua 5.1, API de WoW (Retail 12.x y Forever 16001), pruebas offline con `tests/stub.lua`.

**Spec:** `docs/superpowers/specs/2026-12-29-instalador-2-design.md` · Maqueta: https://claude.ai/artifact/BnnXU7gk3BCnMxmrzfTCaf

## Global Constraints

- Mismo código en Retail y Forever. Toda función del juego que pueda faltar se comprueba antes; lo que pueda ser secreto pasa por `issecretvalue` antes de comparar.
- Nada protegido en combate. Nunca escribir campos en marcos de Blizzard. `SetActionBarToggles` solo justo antes de `ReloadUI()`.
- **Nunca** escribir en un diseño del Modo Edición que no cumpla `HUI.IsHUILayout(nombre)`.
- La copia no se sobrescribe si ya existe.
- Quien ya usa Ensō (`db.style.look` elegido) no nota ningún cambio al entrar: mismas barras, sitios y ajustes.
- Con `db.zone == nil` las posiciones son idénticas a las de hoy.
- No copiar ni abrir código de otros addons.
- Texto visible nuevo: `L["español"]` más inglés en `Locale.lua`. Sin códigos tácticos. «Enso» en ASCII.
- Al cerrar cada tarea: `lua5.1 tests/run.lua` (de partida 541 pasan, 0 fallan), `luac5.1 -p` en cada `.lua` tocado y `rm -f luac.out`, `python3 -I tests/missing_locale.py .` → 0 faltantes, `git diff --check`, `sh sync_forever.sh`.
- **Sin commits**: el autor los pide. Archivos nuevos en el TOC → reiniciar el juego entero.

## Review Focus

1. **Cerrar con AHORA NO y volver a entrar**: interfaz de Blizzard intacta, instalador otra vez, copia sin duplicar. → Tasks 1 y 3.
2. **Actualizar teniendo Ensō de antes**: no entra en espera ni se mueve nada. → Task 1.
3. **Personaje nuevo con más barras que el primero**: se ven y no pisan nada. → Task 8.
4. **El diseño anterior fue borrado o no hay hueco para él**: se recrea o se avisa; nunca se queda a medias sin decirlo. → Task 4.
5. **Barra con huecos** (hechizo en el botón 12 y ninguno en el 9): no se corta. → Task 5.

## Estructura de archivos

| Archivo | Responsabilidad |
|---|---|
| `Before.lua` (nuevo, tras `Setup.lua`) | `ns.Before`: espera, copia, vuelta atrás |
| `Modules/BarCensus.lua` (nuevo, tras `Modules\ActionBars.lua`) | `ns.BarCensus`: leer barras y reutilizaciones; decidir el plan |
| `Modules/BeforeUI.lua` (nuevo, tras `Modules\Installer.lua`) | Ventana COPIA DE SEGURIDAD |
| `Core.lua` | Arranque en espera; comandos en espera |
| `Modules/Arrange.lua` | Zona; colocar barras; apartar paneles |
| `Modules/ActionBars.lua` | No tocar diseños ajenos; quitar la oferta de la barra 3; aplicar el plan |
| `Modules/Installer.lua`, `Setup.lua` | Paso Barras, zona, saltar / ahora no |
| `Modules/DataBar.lua`, `Modules/Config.lua` | Contenido en la zona; botón y control de zona |
| `tests/before_spec.lua`, `tests/bars_spec.lua` (nuevos) | Añadir a `SPECS` en `tests/run.lua` |

### Datos que viajan

```lua
-- Census: lo que tenía la persona
{ other = nil,                 -- nombre de otro addon de barras activo
  bars = { [1..8] = {
    on = true,                 -- encendida en Blizzard
    spells = 9, last = 12,     -- hechizos; último botón con hechizo (0 si ninguno)
    icons = 12, rows = 1, orient = "H",       -- "H" | "V"
    rect = { cx =, cy =, btn = } } },         -- fracciones: centro (del ancho / alto) y botón (del alto); nil si no se ve
  cdm = { on = true, ess = 8, uti = 6, buff = 10 } }  -- por fila; nil si el juego no lo tiene

-- Plan: lo elegido (db.barPlan)
{ mode = "ENSO",               -- "ENSO" | "SAME"
  on = { [1] = true, ... },    -- barras marcadas
  bars = { bar1 = { shown =, hideEmpty =, buttons =, lines =, orient =, size =, gap = }, ... },
  rects = { bar4 = { cx =, cy = } },  -- solo en SAME
  toggles = { [2..8] = bool } }
```

---

# Etapa 1 · Espera, copia y vuelta atrás

### Task 1: Ensō en espera

**Files:** Create `Before.lua`, `tests/before_spec.lua` · Modify `Enso.toc`, `Core.lua`, `Modules/Arrange.lua` (los tres `PLAYER_ENTERING_WORLD`), `Modules/ActionBars.lua:1184-1260`, `Modules/Plates.lua:581`, `tests/run.lua`

**Interfaces — Produces:** `HUI:Waiting() -> bool` (en `Before.lua`), `HUI:StartModules()` (en `Core.lua`, el bucle actual de `PLAYER_LOGIN`; en espera solo activa `Installer`)

- [ ] **Step 1: Pruebas que fallan** (`before_spec.lua`)

```lua
test("espera: solo en la primera entrada o dormido", function()
	for name, c in pairs({
		["nuevo"] = { { style = {} }, true },
		["con estilo"] = { { style = { look = "MINIMAL" } }, false },
		["terminado sin estilo"] = { { style = {}, installDone = 1 }, false },
		["dormido"] = { { style = { look = "ALEGRE" }, installDone = 1, off = true }, true },
	}) do
		HUI.db = c[1] eq(HUI:Waiting(), c[2], name)
	end
end)
test("espera: arranca solo el instalador", function()
	-- módulos falsos A, Installer, B que apuntan su Enable
	HUI.db = { style = {} } HUI:StartModules() eq(table.concat(started, ","), "Installer", "en espera")
	started = {} HUI.db = { style = { look = "MINIMAL" } }
	HUI:StartModules() eq(table.concat(started, ","), "A,Installer,B", "normal")
end)
```

- [ ] **Step 2:** `lua5.1 tests/run.lua` → fallan las dos (`Waiting` es nil).
- [ ] **Step 3: Implementar.** En espera salen sin hacer nada: `MigrateBindings`, el recuerdo del Modo Edición de `Core.lua`, los tres bloques de Arrange, el `login` de Plates y `ApplyMinimalStd` (se ejecuta ya en la recarga siguiente). El manejador de comandos en espera solo deja `install` y `volver`; `/enso` a secas abre el instalador; el resto imprime `L["Enso espera a que termines el instalador: escribe /enso."]`.
- [ ] **Step 4:** Borrar la oferta automática `ENSO_MIGRATE_BAR3` (el bloque que la muestra al entrar). El comando `/enso bar3` se queda.
- [ ] **Step 5:** Comprobaciones de cierre.

### Task 2: No tocar diseños ajenos del Modo Edición

**Files:** Modify `Modules/ActionBars.lua:889-925,1080-1092`, `Setup.lua` (`ActionFor.bars`) · Test `tests/bars_spec.lua`

**Interfaces — Produces:** `AB:SyncEditModeIcons() -> "SAVED"|"PRESET"|"OWN"|nil` (`"OWN"`: el activo es de la persona y tiene menos de 12; no se escribe)

- [ ] **Step 1: Pruebas que fallan**

```lua
test("modo edición: el diseño propio no se escribe nunca", function()
	local saved = withLayouts({ active = "Mi interfaz", icons = 9 })
	eq(AB:SyncEditModeIcons(), "OWN", "resultado") eq(#saved, 0, "sin SaveLayouts")
end)
test("modo edición: el de Enso sí pasa a 12", function()
	local saved = withLayouts({ active = "Enso A", icons = 9 })
	eq(AB:SyncEditModeIcons(), "SAVED", "resultado") eq(#saved, 1, "una vez")
end)
```

- [ ] **Step 2:** Ver que falla la primera. **Step 3:** Implementar con `HUI.IsHUILayout`; con `"OWN"` avisar una vez por sesión: `L["Barras: tu diseño del Modo Edición muestra menos de 12 iconos en alguna barra. Si un botón no acepta hechizos, súbelos a 12 en el Modo Edición."]`.
- [ ] **Step 4:** Comprobaciones de cierre.

### Task 3: La copia

**Files:** Modify `Before.lua`, `Core.lua` (llamada al principio de `PLAYER_LOGIN`, antes de `StartModules`) · Test `tests/before_spec.lua`

**Interfaces — Produces:**
- `Before.CVARS` = `useUiScale, uiScale, cooldownViewerEnabled, chatClassColorOverride, enableFloatingCombatText, nameplateShowClassColor, nameplateShowFriendlyClassColor, nameplateUseClassColorForFriendlyPlayerUnitNames, showTutorials, showNPETutorials`
- `Before.Take()`; escribe `EnsoDB.before = { at, partial, cvars, layouts = { [nombre] = copia }, chars = { ["Nombre-Reino"] = "ready"|"pending"|"done" } }` y `EnsoCharDB.before = { at, partial, layout = { preset = n } | { name = s }, toggles = { 7 bool }, cvars, chat = { nombres } }`
- `Before.LayoutText() -> string|nil` (`C_EditMode.ConvertLayoutInfoToString`; nil si no existe o era predefinido)

`C_CVar.GetCVarInfo` dice si el valor es del personaje (4.º resultado): esos van en `char.before.cvars`; el resto, en `db.before.cvars`.

`PLAYER_LOGIN` puede llegar antes que los diseños: si `C_EditMode.GetLayouts()` aún no los da, la parte `layout` se completa en `EDIT_MODE_LAYOUTS_UPDATED`. Lo demás se guarda ya. Mientras falte, `Before.Ready()` es falso y el instalador deja RECARGAR LA INTERFAZ apagado con el texto «Leyendo tu interfaz…»; a los 10 s sigue sin esa parte y `partial = true`.

- [ ] **Step 1: Pruebas que fallan**

```lua
test("copia: se hace una vez y no se pisa", function()
	Before.Take() cvars.uiScale = "0.5" Before.Take()
	eq(db.before.cvars.uiScale, "0.8", "la primera")
end)
test("copia: lo del personaje va con el personaje", function()
	perChar.nameplateShowClassColor = true Before.Take()
	eq(char.before.cvars.nameplateShowClassColor, "0", "personaje")
	eq(db.before.cvars.nameplateShowClassColor, nil, "no en la cuenta")
end)
test("copia: un diseño de Enso no cuenta como el de antes", function()
	active("Enso A") char.emPrev = { name = "Mi interfaz" } Before.Take()
	eq(char.before.layout.name, "Mi interfaz", "el recordado")
end)
test("copia: quien ya usaba Enso la recibe marcada como parcial", function()
	db.style.look = "MINIMAL" Before.Take() eq(db.before.partial, true, "parcial")
	eq(db.before.cvars.uiScale, nil, "sin inventar valores")
end)
test("copia: ningún SetCVar del addon queda fuera de la lista", function()
	-- recorre los .lua, saca los nombres literales de SetCVar/SetCV/SetVar y exige que estén en
	-- Before.CVARS o en ALLOWED = { advancedCombatLogging, Sound_* } (los cambia la persona con un botón)
	eq(table.concat(missing, ","), "", "sin cubrir")
end)
```

- [ ] **Step 2:** Verlas fallar. **Step 3:** Implementar. **Step 4:** Comprobaciones de cierre.

### Task 4: Dejar todo como estaba

**Files:** Create `Modules/BeforeUI.lua` · Modify `Before.lua`, `Modules/Config.lua:7594-7625`, `Modules/Installer.lua` (página Listo), `Enso.toc`, `Locale.lua` · Test `tests/before_spec.lua`

**Interfaces — Consumes:** Task 3, `HUI:InstallRestore()` (existente), `ns.PlateBase.RestoreCVars()` · **Produces:** `Before.Restore() -> ok, notas`, `Before.RestoreChar() -> ok, notas`, `Before.Wake()`, `Before.Open()`, comando `volver`

Orden dentro de `Restore`: placas (`RestoreCVars`) → ajustes de cuenta y personaje → escala propia (`db.style.gameScale` pasa a `db.offScale`; `Wake` la devuelve) → `RestoreChar` → `db.off = true` → `ReloadUI()`. Ajustes sin dato en una copia parcial: `GetCVarDefault`.

`RestoreChar`: barras encendidas → chat → `SetActiveLayout`. Marca `chars[yo] = "done"`. Dormido, corre sola al entrar si el personaje está `"ready"`. Un personaje que entra por primera vez estando dormido no se copia ni se marca.

- [ ] **Step 1: Pruebas que fallan**

```lua
test("volver: repone todo, duerme y recarga una vez", function()
	take() changeEverything() eq(Before.Restore(), true, "hecho")
	eq(cvars.uiScale, "0.8", "escala") eq(activeLayout(), "Mi interfaz", "modo edición")
	eq(toggles[2], true, "barra 3") eq(db.off, true, "dormido") eq(reloads, 1, "una recarga")
end)
test("volver: en combate no hace nada y lo dice", function()
	combat = true eq(Before.Restore(), false, "no") eq(db.off, nil, "despierto") eq(reloads, 0, "sin recargar")
end)
test("volver: diseño borrado se recrea; sin hueco, avisa y sigue", function()
	take() deleteLayout("Mi interfaz") Before.Restore() eq(activeLayout(), "Mi interfaz", "recreado")
	reset() take() deleteLayout("Mi interfaz") fillLayouts()
	local ok, notes = Before.Restore() eq(ok, true, "sigue") eq(#notes, 1, "nota") eq(cvars.uiScale, "0.8", "lo demás sí")
end)
test("volver: otro personaje repone lo suyo al entrar, una vez", function()
	db.off = true db.before.chars[me] = "ready" login() login()
	eq(restoredTimes, 1, "una") eq(db.before.chars[me], "done", "marcado")
end)
test("volver: despertar recupera la configuración de Enso", function()
	db.style.gameScale = 0.53 Before.Restore() eq(db.style.gameScale, nil, "sin escala propia")
	Before.Wake() eq(db.style.gameScale, 0.53, "vuelve") eq(db.off, nil, "despierto")
end)
```

- [ ] **Step 2:** Verlas fallar. **Step 3:** Implementar la lógica.
- [ ] **Step 4:** Ventana como la tercera pantalla de la maqueta, con las piezas del instalador; sin la fila «Hechizos y teclas». El texto del Modo Edición va en un `EditBox` de solo lectura; COPIAR TEXTO lo selecciona y muestra `L["Pulsa Ctrl+C"]`. Pregunta antes de reponer: `L["¿Dejar todo como estaba antes de Enso? Tu configuración de Enso se guarda y se recarga la interfaz."]`. Dormido, `/enso` abre esta ventana con el botón DESPERTAR ENSO.
- [ ] **Step 5:** En Configuración, el botón pasa a `L["COPIA DE SEGURIDAD"]`, siempre visible; RESTAURAR DISEÑO ANTERIOR queda dentro de la ventana si hay `db.installBackup`.
- [ ] **Step 6:** Comprobaciones de cierre.

**ALTO: prueba del autor.** Con un personaje de prueba y `EnsoDB` apartado: entrar → interfaz de Blizzard intacta → terminar → `/enso volver` → comparar con una captura previa. En Retail y en Forever.

---

# Etapa 2 · Análisis y paso Barras

### Task 5: Leer las barras

**Files:** Create `Modules/BarCensus.lua` · Modify `Enso.toc` · Test `tests/bars_spec.lua`

**Interfaces — Produces:** `BC.Read() -> Census`, `BC.InUse(census, n) -> bool`, `BC.SLOTS = { 1, 61, 49, 25, 37, 145, 157, 169 }` (primer espacio de cada barra), `BC.OTHERS = { "Bartender4", "Dominos", "ElvUI", "EllesmereUI" }`

Barra 1: `on` siempre. Se cuenta con `HasAction(espacio)`. Filas, orientación e iconos: del marco de Blizzard (`numRows`, `isHorizontal`, `numButtonsShowable`) si está visible; si no, 1, "H" y 12. Botón: ancho × escala efectiva entre el alto de pantalla en las mismas unidades. Iconos por fila de reutilizaciones: `GetSettingValue(Enum.EditModeCooldownViewerSetting.IconLimit)` protegido con `pcall`.

- [ ] **Step 1: Pruebas que fallan**

```lua
test("barras: cuenta hechizos por espacio, no por marco", function()
	actions(49, 58) local c = BC.Read()
	eq(c.bars[3].spells, 10, "barra 3") eq(c.bars[2].spells, 0, "barra 2")
end)
test("barras: con huecos cuenta hasta el último", function()
	action(61) action(72) local b = BC.Read().bars[2] eq(b.spells, 2, "dos") eq(b.last, 12, "último")
end)
test("barras: en uso = encendida con hechizos; la 1 siempre", function()
	toggles({ [4] = false }) actions(25, 30) local c = BC.Read()
	eq(BC.InUse(c, 1), true, "1") eq(BC.InUse(c, 4), false, "apagada") eq(c.bars[4].spells, 6, "pero se cuenta")
end)
test("barras: con otro addon basta con tener hechizos y no hay sitio", function()
	loaded.Bartender4 = true toggles({ [4] = false }) actions(25, 30) local c = BC.Read()
	eq(c.other, "Bartender4", "quién") eq(BC.InUse(c, 4), true, "en uso") eq(c.bars[4].rect, nil, "sin sitio")
end)
test("barras: el sitio va en fracciones y no depende de la escala", function()
	-- el mismo rectángulo físico con UIParent a 0.64 y a 1 da el mismo rect (tolerancia 0.001)
end)
```

- [ ] **Step 2:** Verlas fallar. **Step 3:** Implementar. **Step 4:** Comprobaciones de cierre.

### Task 6: Decidir y aplicar el plan

**Files:** Modify `Modules/BarCensus.lua`, `Modules/ActionBars.lua`, `Modules/Arrange.lua` (`MINIMAL_SETTINGS.bars.bar4.orient = "H"`, solo afecta a instalaciones nuevas), `Modules/Cooldowns.lua` · Test `tests/bars_spec.lua`

**Interfaces — Produces:**
- `BC.Default(census) -> on` · `BC.Add(on) -> on` · `BC.Remove(on) -> on`
- `BC.Lost(census, on) -> { { n =, spells = } }`
- `BC.Plan(census, on, mode) -> Plan` (`"SAME"` sin ningún `rect` → `"ENSO"`)
- `AB:ApplyPlan(plan)` escribe en `FreeCfg` de cada barra; `CD:ApplyCensus(cdm)` escribe `perRow`

`buttons = max(icons, last)`; una barra vacía, 12. ENSO: `size = 35, gap = 1, orient = "H"`, `lines` 1 en 1, 2, 3 y 8, y 2 en 4 a 7. SAME: filas y orientación leídas, `size = clamp(redondear(btn × alto de UIParent), 20, 60)`; las barras sin `rect` usan ENSO.

- [ ] **Step 1: Pruebas que fallan**

```lua
test("plan: por defecto entra todo lo que se usa", function()
	local on = BC.Default(census({ 12, 12, 10, 9, 6, 4, 0, 0 }))
	eq(list(on), "1,2,3,4,5,6", "seis")
end)
test("plan: quitar y poner respeta la 1", function()
	eq(list(BC.Remove({ [1] = true })), "1", "la 1 no se quita")
	eq(list(BC.Remove(set(1, 2, 6))), "1,2", "la última") eq(list(BC.Add(set(1, 2, 6))), "1,2,3,6", "la primera libre")
end)
test("plan: visible, preparada u oculta", function()
	local p = BC.Plan(census({ 12, 12, 10, 0, 0, 4, 0, 0 }), set(1, 2, 3), "ENSO")
	eq(p.bars.bar3.shown, true, "marcada") eq(p.bars.bar3.hideEmpty, false, "siempre")
	eq(p.bars.bar4.shown, true, "vacía: preparada") eq(p.bars.bar4.hideEmpty, true, "aparece si se usa")
	eq(p.bars.bar6.shown, false, "con hechizos y sin marcar: oculta")
	eq(BC.Lost(census({ 12, 12, 10, 0, 0, 4, 0, 0 }), set(1, 2, 3))[1].n, 6, "se avisa")
end)
test("plan: donde las tenía sin sitios pasa a Enso", function()
	eq(BC.Plan(census({ 12, 12 }), set(1, 2), "SAME").mode, "ENSO", "modo")
end)
```

- [ ] **Step 2:** Verlas fallar. **Step 3:** Implementar. **Step 4:** Comprobaciones de cierre.

### Task 7: Colocar sin pisar nada

**Files:** Modify `Modules/Arrange.lua` (`HealerShift`, `ApplyRoleTemplate`, función nueva) · Test `tests/templates_spec.lua`

**Interfaces — Consumes:** `db.barPlan` · **Produces:** `HUI:PlaceBars(plan)`, llamada en `ApplyRoleTemplate` después de `ApplyTemplate` y antes de `HealerShift`; sin `db.barPlan` no hace nada

```lua
local LOW = { "console", "classpanel", "mountbar", "professions", "consumables", "ammo", "camp", "stance" }
local HUD = { "pet", "petmenu", "unitpet", "cast_player", "cast_target", "ufcircle", "ufplayer", "uftarget", "unittot",
	"cd1ess", "cd1uti", "cd1buff", "extra", "skyriding", "swing", "threat", "aspect", "combattext" }
```

`LOW`: el que pise una barra sale hacia el lado de su centro, a `GAP` del borde del bloque, y empuja a los siguientes de su lado. Si se sale de la pantalla, sube con `FreeY`. `HUD`: se calcula la subida mayor que haga falta y se aplica la misma a todos.

- [ ] **Step 1: Pruebas que fallan.** Paneles con tamaños reales: los de `healerPanels`, más los de `LOW`, `meter` 319×220, `cxmap` 264×264 y las ocho barras según el plan.

```lua
test("barras: ninguna combinación pisa nada", function()
	for _, s in ipairs({ { 1920, 1080 }, { 2560, 1440 }, { 3440, 1440 } }) do
		for n = 1, 8 do for _, role in ipairs({ "DPS", "HEAL" }) do
			local HUI, G = withPanels(s, n) HUI:ApplyRoleTemplate(role)
			eq(overlaps(HUI, "bars", "all"), "", ("%dx%d %d %s"):format(s[1], s[2], n, role))
			eq(outside(HUI), "", "dentro de la pantalla")
		end end
	end
end)
test("barras: el bloque de combate sube entero", function()
	-- con 8 barras: ufplayer, uftarget, ufcircle y cd1ess suben exactamente lo mismo respecto a 2 barras
end)
test("barras: donde las tenía conserva el centro", function()
	-- plan SAME con bar4 en cx=0.97, cy=0.5 → centro a menos de 1 unidad, salvo recorte por el borde
end)
test("barras: sin plan, igual que hoy", function()
	-- posiciones de todos los paneles idénticas a las de ApplyTemplate sin PlaceBars
end)
```

- [ ] **Step 2:** Verlas fallar. **Step 3:** Implementar. **Step 4:** Comprobaciones de cierre.

### Task 8: El paso en el instalador y otros personajes

**Files:** Modify `Modules/Installer.lua`, `Setup.lua` (`GAME_OPTS` sin `bars`), `Modules/BarCensus.lua`, `Locale.lua` · Test `tests/installer_spec.lua`

**Interfaces — Consumes:** Tasks 3, 5, 6 y 7 · **Produces:** `IN.state.census, .bars, .barMode`; `IN:FlipBar(n)`, `IN:MoreBars()`, `IN:LessBars()`, `IN:PickBarMode(mode)`; `IN.onSkip()`, `IN.onLater()`; `BC.CheckCharacter()`

Al terminar: `db.barPlan`; `SetActionBarToggles` con `plan.toggles` (en `pcall`, justo antes de recargar; si falla o no existe, queda la nota con los pasos a mano). Saltar en la primera entrada usa el mismo camino con `opts = {}`. `installPending` gana `cdm`.

`BC.CheckCharacter()`: en la primera entrada de otro personaje con Ensō ya instalado, si usa barras fuera de `plan.on` que no estén ocultas por la persona, las añade al plan, llama a `PlaceBars` y avisa: `L["Este personaje usa más barras: se añadieron %s. Ctrl+Z en el modo mover lo deshace."]`.

- [ ] **Step 1: Actualizar las pruebas que cuentan 6 pasos (son 7; Rol pasa al 5, Ajustes al 6, Listo al 7) y añadir las que fallan**

```lua
test("instalador: el paso Barras parte de lo que se usa y avisa al quitar", function()
	open({ 12, 12, 10, 9, 6, 4, 0, 0 }) IN:Go(4) eq(count(), "6", "seis")
	IN:LessBars() eq(count(), "5", "cinco")
	eq(findText(IN.pages[4], "Dejarán de verse: barra 6 (4 hechizos). Los hechizos no se borran."), true, "aviso")
end)
test("instalador: enciende las barras justo antes de recargar", function()
	finish(...) eq(env.log[#env.log - 1], "SetActionBarToggles", "penúltimo") eq(env.log[#env.log], "ReloadUI", "último")
end)
test("instalador: si no se pueden encender, se explica y se recarga igual", function() end)
test("instalador: ahora no cierra sin guardar nada y vuelve a salir", function()
	IN.onLater() eq(HUI.db.style.look, nil, "sin estilo") eq(HUI.db.installDone, nil, "sin terminar")
	eq(#env.log, 0, "nada aplicado") eq(HUI:Waiting(), true, "en espera")
end)
test("instalador: saltar conserva las barras en uso y no toca ajustes del juego", function()
	skip() eq(list(HUI.db.barPlan.on), "1,2,3,4,5,6", "barras") eq(next(HUI.db.installPending.opts), nil, "sin ajustes")
end)
test("personaje nuevo: sus barras aparecen, salvo las que la persona ocultó", function() end)
```

- [ ] **Step 2:** Verlas fallar. **Step 3:** Implementar la página como la primera pantalla de la maqueta (la ventana sube de 708 a 760 de alto; `FitScale` ya la encoge si no cabe). La vista previa usa `DrawBlocks` con los sitios del spec: 6 y 7 sobre 4 y 5.
- [ ] **Step 4:** Comprobaciones de cierre.

**ALTO: prueba del autor.** Con 6 barras en uso: ordenadas y donde estaban; quitar una; poner hechizos en el botón 12; entrar con otro personaje. Comprobar que no sale «acción bloqueada».

---

# Etapa 3 · Pantalla ancha

### Task 9: Zona de juego

**Files:** Modify `Setup.lua`, `Modules/Arrange.lua`, `Modules/DataBar.lua:1463-1515` · Test `tests/setup_spec.lua`, `tests/templates_spec.lua`

**Interfaces — Produces:** `HUI.ZoneFor(w, h) -> centro, mínimo` (nil, nil si `w/h ≤ 2`; si no `centro = (16/9)·h/w`, `mínimo = min(0.6, centro)`), `HUI:ZoneRect() -> izquierda, ancho` en unidades de UIParent

En `Arrange.lua`, `W` pasa a ser el ancho de la zona. La conversión va en dos sitios y en ninguno más: `Place` suma la izquierda de la zona a los puntos con LEFT y la resta en los que llevan RIGHT, y toda lectura pasa por una función local que resta esa izquierda a `ScreenRect`. `EditModeTargets` y el chat usan los bordes de la zona. En la barra de datos cambian el anclaje inicial, el final y el centro; el fondo, no.

- [ ] **Step 1: Pruebas que fallan**

```lua
test("zona: solo en pantallas anchas", function()
	eq(HUI.ZoneFor(2560, 1440), nil, "16:9") near(HUI.ZoneFor(3440, 1440), 0.744, "21:9")
	near(HUI.ZoneFor(5120, 1440), 0.5, "32:9") near(select(2, HUI.ZoneFor(3440, 1440)), 0.6, "mínimo")
end)
test("zona: sin zona, todas las distribuciones quedan como antes", function()
	-- instantánea de posiciones de cada preset y plantilla tomada ANTES de tocar Arrange.lua
end)
test("zona: en 3440 todo cabe dentro y sigue centrado", function()
	HUI.db.zone = 0.744
	for _, id in ipairs({ "CENTER", "HEALER", "FOCUS", "COMPACT", "WINGS", "MINIMAL" }) do
		HUI:Arrange(id) eq(outsideZone(HUI), "", id) near(center("bar1"), 1720, id .. " barra 1")
	end
end)
```

- [ ] **Step 2:** Tomar la instantánea con el código actual y ver fallar las otras. **Step 3:** Implementar. **Step 4:** Comprobaciones de cierre.

### Task 10: Elegir la zona

**Files:** Modify `Modules/Installer.lua` (Pantalla), `Setup.lua` (`RESOLUTIONS`), `Modules/Config.lua` (General), `Locale.lua` · Test `tests/installer_spec.lua`, `tests/setup_spec.lua`

- [ ] **Step 1: Pruebas que fallan**

```lua
test("instalador: 3440 propone todo al centro y se guarda", function()
	open({ w = 3440, h = 1440 }) near(IN.state.zone, 0.744, "de serie") IN:SetZone(1) finish()
	eq(HUI.db.zone, nil, "a los bordes = sin zona")
end)
test("instalador: en 16:9 no hay zona ni control", function()
	open({ w = 2560, h = 1440 }) eq(IN.state.zone, nil, "sin zona") eq(IN.zone:IsShown(), false, "oculto")
end)
test("instalador: 5120 x 1440 tiene tarjeta", function() eq(detected(HUI.ResolutionCards(5120, 1440)), "suw", "32:9") end)
```

- [ ] **Step 2:** Verlas fallar. **Step 3:** Implementar los tres botones y el control como la segunda pantalla de la maqueta, y `IN:SetZone(v)`. La vista previa usa la zona elegida; se quita la compresión fija 16/21 de `IN.Blocks`. En Configuración › General, control «Zona de juego», visible solo en pantallas anchas, que guarda y vuelve a aplicar la distribución actual.
- [ ] **Step 4:** Corregir la nota `uw`: `L["Los paneles se juntan al centro. Con la zona de juego eliges cuánto se abren."]`.
- [ ] **Step 5:** Comprobaciones de cierre.

**ALTO: prueba del autor.** El autor no tiene 3440 × 1440: ventana del juego a 2560 × 1072 (misma proporción) y, si puede, una captura de alguien de la guild.

---

# Etapa 4 · Cierre

### Task 11: Textos y repaso

**Files:** Modify `README.md`, `README.en.md`, `CHANGELOG.md`, `docs/curseforge/page.md`

- [ ] **Step 1:** Secciones «Tus barras», «Pantallas anchas» y «Volver a tu interfaz anterior» en los dos README y en la página de CurseForge. Decir claramente: usar **Dejar todo como estaba** antes de borrar Ensō, y qué pasa si no se usa.
- [ ] **Step 2:** Pasada completa: los cinco comandos de cierre y las cinco líneas de Review Focus, una por una.
- [ ] **Step 3:** Versión y etiqueta, solo cuando el autor lo pida.
