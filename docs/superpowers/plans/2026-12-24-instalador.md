# Instalador, diseños por rol e idioma · Plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Un instalador de 6 pasos para la primera entrada (idioma, estilo, pantalla y escala, rol, ajustes del juego, listo), dos diseños por rol (DPS / Tanque y Sanador) con cambio automático por especialización, y una regla de idioma apta para CurseForge con elección manual.

**Architecture:** La lógica pura (escala recomendada, base de plantilla, rol por especialización, copia/restauración, regla de idioma) va en `Setup.lua`, cargado tras `Style.lua` y probado fuera del juego. Las plantillas por rol se apoyan en `ApplyTemplate` y los perfiles de diseño A/B de `Modules/Arrange.lua` y `Core.lua`. La ventana va en un módulo nuevo `Modules/Installer.lua`, que solo escribe en la base de datos y deja una marca para aplicar tras recargar.

**Tech Stack:** Lua 5.1 · API de WoW Retail 12.x (120105) y WoW Forever (16001) · pruebas offline `lua5.1 tests/run.lua` con `tests/stub.lua`.

**Spec:** `docs/superpowers/specs/2026-12-24-instalador-design.md` (maqueta: https://claude.ai/artifact/85Auod9h8QckmwJbJAMhtF)

## Global Constraints

- Mismo código para Retail (120105) y Forever (16001): las diferencias se separan con `HUI.IS_FOREVER`. Tras cada tarea: `sh sync_forever.sh` (debe terminar sin error).
- Cada texto visible nuevo: clave en español en `L["…"]` y su inglés en la tabla `EN` de `Locale.lua`. `python3 -I tests/missing_locale.py .` → `0 missing`.
- Sin códigos tácticos (HUB-1, UF-1, CX-1, CD-1…) en textos visibles: nombres de panel (Player, Target, Cooldowns, Data bar…).
- "Enso" en ASCII en el código (marcos `Enso_*`); «Ensō» solo en fuentes propias y README.
- Nada protegido en combate; lo que mueva marcos o cambie perfiles, fuera de combate o en cola hasta `PLAYER_REGEN_ENABLED`. Cambios de Blizzard solo por vías sin *taint*.
- Valores secretos (`issecretvalue`): nunca compararlos ni operar con ellos.
- No añadir locales de archivo a `Modules/UnitFrames.lua` (está en el límite de 200).
- Sin brillos ni pulsos (nada de glow) en el instalador.
- No copiar código de otros addons.
- Verificación de cada tarea: `lua5.1 tests/run.lua` (todas pasan; hoy 149), `luac5.1 -p` en cada `.lua` tocado, `missing_locale` en 0.
- **Sin commits**: el autor hace commit cuando lo pide. Los pasos "Commit" de la plantilla se sustituyen por `sh sync_forever.sh`.
- Escala recomendada: `h ≥ 2000` → `1536/h`; si no `768/h`; limitada a `[HUI.GAME_SCALE_MIN, HUI.GAME_SCALE_MAX]` = [0,40; 1,15].
- Base de plantilla: alto de UIParent `< 1260` → `"1080"`; si no `"1440"`.
- Rol DPS / Tanque → perfil de diseño `"A"`; Sanador → `"B"`. El `"C"` no se toca.
- Regla de idioma: `esES`/`esMX` → `"es"`; cualquier otro cliente → `"en"`. Elección manual en `EnsoDB.lang` (`nil` = automático, `"es"`, `"en"`).
- Árboles sanadores en Forever: PALADIN Sagrado; PRIEST Sagrado y Disciplina; DRUID Restauración; SHAMAN Restauración (por el nombre que da `HUI:PlayerSpecName()`, en el idioma del cliente: comparar con los nombres localizados de esos árboles, no con texto español fijo).

## Review Focus

1. **Combate durante el cambio automático o la aplicación tras recargar** → se espera a salir de combate y se aplica una sola vez (pruebas en las tareas 4 y 7).
2. **Jugador existente con perfil B propio que termina el instalador** → se copia antes y RESTAURAR lo devuelve tal cual (prueba en la tarea 7).
3. **Idioma manual distinto del automático** → ningún texto queda en el idioma automático por leerse al cargar el archivo (prueba en la tarea 1).
4. **Pantalla fuera de la lista** (1366×768, 2560×1080, 1920×1200) → quinta tarjeta con su medida y escala por la fórmula (prueba en la tarea 2).
5. **Pantalla pequeña** (UIParent 1366×768 a escala 1) → la ventana del instalador cabe entera (prueba en la tarea 6).

---

### Task 1: Idioma · regla nueva, elección manual y textos leídos al cargar

**Files:**
- Modify: `Locale.lua` (regla y cambio de diccionario en vivo)
- Modify: `Core.lua` (aplicar `EnsoDB.lang` en `ADDON_LOADED`, antes de que se construyan los módulos)
- Modify: los archivos que lean `L[...]` al cargarse (los que señale la prueba)
- Create: `tests/locale_spec.lua` y añadirlo a `SPECS` en `tests/run.lua`

**Interfaces:**
- Produces: `ns.LangFor(locale: string) -> "es"|"en"`; `ns.SetLang(lang: "es"|"en"|nil)` (nil = automático; cambia el diccionario que usa `ns.L` en el momento); `ns.LANG` (idioma en uso); `ns.AUTO_LANG` (el que daría el cliente).

- [ ] **Step 1: Pruebas que fallan** en `tests/locale_spec.lua`:
  - `LangFor`: `"esES"`→`"es"`, `"esMX"`→`"es"`, `"enUS"`→`"en"`, `"enGB"`→`"en"`, `"deDE"`→`"en"`, `"ptBR"`→`"en"`, `"koKR"`→`"en"`.
  - Con `GetLocale` falso = `"esES"`: tras `ns.SetLang("en")`, `ns.L["ANIMACIONES"] == "ANIMATIONS"`; tras `ns.SetLang("es")`, `== "ANIMACIONES"`; tras `ns.SetLang(nil)`, vuelve a `ns.AUTO_LANG`.
  - **Lecturas al cargar**: carga cada archivo `.lua` del `Enso.toc` (salvo `Locale.lua` y `Data/*`) en un entorno comodín, con un `ns.L` que anota cada clave pedida *mientras se ejecuta el archivo*; espera **0 lecturas** fuera de una lista permitida vacía. (Para cargar módulos enteros, reutiliza el patrón de entorno comodín de `tests/resources_spec.lua` / `tests/modules_spec.lua`.)
- [ ] **Step 2:** `lua5.1 tests/run.lua` → fallan las nuevas (y la de lecturas lista los archivos y claves).
- [ ] **Step 3: Implementar.** En `Locale.lua`, la regla de arriba y `SetLang`. En `Core.lua`, dentro del `ADDON_LOADED` de Enso y antes de crear módulos: `ns.SetLang(EnsoDB.lang)`. Convertir cada lectura al cargar en lectura diferida: guardar la clave española y traducir al usarla (`L[clave]` dentro de la función que pinta). Actualizar el comentario de cabecera de `Locale.lua` con la regla nueva.
- [ ] **Step 4:** `lua5.1 tests/run.lua` → todas pasan. `luac5.1 -p` en los archivos tocados. `missing_locale` → 0.
- [ ] **Step 5:** `sh sync_forever.sh`.

### Task 2: Lógica del instalador · escala, resolución, base, rol, copia

**Files:**
- Create: `Setup.lua` (en `Enso.toc` justo después de `Anim.lua`)
- Create: `tests/setup_spec.lua` (añadir a `SPECS`)

**Interfaces:**
- Consumes: `HUI.GAME_SCALE_MIN`, `HUI.GAME_SCALE_MAX`, `HUI:GetGameScale()`, `HUI:SetGameScale(v)` (Style.lua); `db.layouts` (Core.lua).
- Produces:
  - `HUI.RecommendedScale(physH: number) -> number`
  - `HUI.TemplateBase(uiParentH: number) -> "1080"|"1440"`
  - `HUI.RESOLUTIONS` = lista ordenada `{ id, w, h, name, tag }`: `"1080"` 1920×1080 tag `"La más usada"`; `"1440"` 2560×1440 tag `"QHD"`; `"4k"` 3840×2160 tag `"4K"`; `"uw"` 3440×1440 tag `"Ultrapanorámica 21:9"`.
  - `HUI.ResolutionCards(physW, physH) -> list` = `RESOLUTIONS` con `detected = true` en la que coincide; si ninguna coincide, se añade al final `{ id = "custom", w = physW, h = physH, name = "W × H", detected = true }`.
  - `HUI.RoleForSpec(info) -> "DPS"|"HEAL"|nil` con `info = { role = "HEALER"|"TANK"|"DAMAGER"|nil, class = "PALADIN"…, tree = "<nombre de árbol>"|nil }` (Retail usa `role`; Forever usa `class` + `tree` con la tabla de árboles sanadores de Global Constraints; sin datos → nil).
  - `HUI.LAYOUT_FOR_ROLE = { DPS = "A", HEAL = "B" }`
  - `HUI:InstallBackup()` → guarda en `db.installBackup = { at = time(), layouts = { A = copia, B = copia }, gameScale = HUI:GetGameScale(), uiScale = db.style.uiScale }`; `HUI:InstallRestore() -> boolean` (repone lo guardado, `SetGameScale`, y devuelve false si no hay copia). Solo una copia (la última).

- [ ] **Step 1: Pruebas que fallan** en `tests/setup_spec.lua`:
  - `RecommendedScale(1080)` ≈ 0,711 (±0,001); `(1440)` ≈ 0,533; `(2160)` ≈ 0,711; `(1200)` = 0,64; `(768)` = 1; `(600)` = 1,15 (tope); `(4320)` ≈ 0,40 (suelo: 1536/4320 = 0,356 → 0,40).
  - `TemplateBase(1080)` = `"1080"`; `(1259)` = `"1080"`; `(1260)` = `"1440"`; `(1536)` = `"1440"`.
  - `ResolutionCards(1920,1080)` → 4 tarjetas, la `"1080"` con `detected`; `ResolutionCards(1366,768)` → 5, la última `custom` 1366×768 `detected`; `ResolutionCards(3440,1440)` → `"uw"` detectada.
  - `RoleForSpec({ role = "HEALER" })` = `"HEAL"`; `{ role = "TANK" }` = `"DPS"`; `{ role = "DAMAGER" }` = `"DPS"`; Forever `{ class = "PALADIN", tree = <nombre localizado de Sagrado> }` = `"HEAL"`; `{ class = "WARRIOR", tree = "…" }` = `"DPS"`; `{}` = nil.
  - `InstallBackup` + cambiar `db.layouts.A.positions.party` + `InstallRestore()` → vuelve el valor original; `InstallRestore()` sin copia → false.
- [ ] **Step 2:** `lua5.1 tests/run.lua` → fallan.
- [ ] **Step 3: Implementar** en `Setup.lua`. Las etiquetas (`name`, `tag`) son claves españolas que se traducen al pintar (no leer `L` al cargar: lo vigila la prueba de la tarea 1). Para los árboles de Forever, usar la API de árboles/talentos para obtener el nombre localizado o, si no es posible, una tabla con los nombres en español e inglés.
- [ ] **Step 4:** pruebas pasan; `luac5.1 -p Setup.lua`; `missing_locale` → 0.
- [ ] **Step 5:** `sh sync_forever.sh`.

### Task 3: Plantillas por rol · aplicar, guardar y exportar

**Files:**
- Modify: `Modules/Arrange.lua`
- Create: `tests/templates_spec.lua` (añadir a `SPECS`)

**Interfaces:**
- Consumes: `HUI.TemplateBase`, `HUI.LAYOUT_FOR_ROLE` (tarea 2); `ApplyTemplate`, `MINIMAL_STD`, `PRESETS.HEALER` (Arrange.lua); `HUI:SetLayout(name)` (Core.lua).
- Produces:
  - `HUI.ROLE_TEMPLATES = { DPS = { ["1440"] = MINIMAL_STD, ["1080"] = nil }, HEAL = { ["1440"] = nil, ["1080"] = nil } }` (un `nil` = derivar: se usa la otra base adaptada por `ApplyTemplate`; Sanador sin plantilla = la de DPS más el desplazamiento de Sanador).
  - `HUI:PickRoleTemplate(role, base) -> template, needsHealerShift: boolean` (orden: plantilla capturada por el autor en `db.roleTemplates[role][base]` → de serie de esa base → de serie de la otra base → DPS).
  - `HUI:ApplyRoleTemplate(role)` → coloca los paneles visibles con la plantilla de ese rol y la base actual (`HUI.TemplateBase(UIParent:GetHeight())`); con `needsHealerShift`, grupo y banda de hasta 20 centrados bajo el círculo y Player/Target abiertos a los lados (reutilizar la lógica de `PRESETS.HEALER`) y en el perfil B escala del grupo **1,4** y de las filas de Cooldowns **0,85**.
  - `HUI:ApplyRoleTemplates(activeRole)` → `SetLayout("A")` + `ApplyRoleTemplate("DPS")`, `SetLayout("B")` + `ApplyRoleTemplate("HEAL")`, y deja activo el perfil de `activeRole`. Sin mensajes en el chat por cada `SetLayout` (añadir un parámetro `quiet` a `SetLayout`).
  - `HUI:SaveRoleTemplate(role)` y `HUI:ExportRoleTemplate(role) -> string` (texto Lua de una tabla con `W`, `H`, `bot`, `gap`, `frames`, pegable como plantilla de serie).
  - Comando `/enso plantilla guardar` (rol del perfil activo: A → DPS, B → HEAL; con el perfil C avisa y no hace nada) y `/enso plantilla exportar` (imprime el texto en una ventana copiable o en el chat en trozos).

- [ ] **Step 1: Pruebas que fallan** en `tests/templates_spec.lua`:
  - `PickRoleTemplate("DPS","1440")` devuelve `MINIMAL_STD` y `false`; `("DPS","1080")` devuelve la de 1440 (derivada) y `false`; `("HEAL","1080")` devuelve una plantilla y `true`; con `db.roleTemplates.HEAL["1080"] = X`, `("HEAL","1080")` devuelve `X` y `false`.
  - Ida y vuelta: `loadstring("return " .. HUI:ExportRoleTemplate("DPS"))()` reproduce `W`, `H` y la posición de `party` de la plantilla guardada.
  - `ApplyRoleTemplates("HEAL")` llama a `SetLayout` con `"A"`, luego `"B"`, y termina con el perfil `"B"` activo, sin imprimir en el chat.
- [ ] **Step 2:** pruebas fallan.
- [ ] **Step 3: Implementar.** Fuera de combate siempre (en combate: aviso "No disponible en combate." y nada). Textos del comando, con su inglés.
- [ ] **Step 4:** pruebas pasan; `luac5.1 -p Modules/Arrange.lua Core.lua`; `missing_locale` → 0.
- [ ] **Step 5:** `sh sync_forever.sh`.

### Task 4: Cambio automático de diseño por especialización

**Files:**
- Modify: `Setup.lua` (lógica y eventos)
- Modify: `Modules/Config.lua` (interruptor en la página de perfiles de diseño, junto a A/B/C)
- Test: `tests/setup_spec.lua`

**Interfaces:**
- Consumes: `HUI.RoleForSpec`, `HUI.LAYOUT_FOR_ROLE` (tarea 2); `HUI:SetLayout(name, quiet)` (tarea 3); `HUI:PlayerSpecName()` (Style.lua).
- Produces: `db.roleAuto` (booleano, `nil` = apagado); `HUI:CurrentSpecRole() -> "TANK"|"HEALER"|"DAMAGER"|nil` (Retail: API de la especialización; Forever: `HEALER` si el árbol es sanador, `DAMAGER` si hay árbol, nil sin puntos); `HUI:CurrentRole() -> "DPS"|"HEAL"|nil`; `HUI:UpdateTankExtras()` (con `CurrentSpecRole() == "TANK"` se muestra el panel de amenaza; si no, se oculta; siempre, aunque `roleAuto` esté apagado; fuera de combate); `HUI:CheckRoleLayout()` (si `db.roleAuto` y el perfil activo no es el del rol → `SetLayout(perfil)`; en combate, marca y espera a `PLAYER_REGEN_ENABLED`). Eventos: `PLAYER_SPECIALIZATION_CHANGED` (solo Retail; registrar con `pcall`), `PLAYER_ENTERING_WORLD`, `PLAYER_REGEN_ENABLED`, y en Forever `TRAIT_CONFIG_UPDATED`.

- [ ] **Step 1: Pruebas que fallan:**
  - `roleAuto = true`, rol `HEAL`, perfil activo `"A"` → `SetLayout("B")` una vez.
  - Mismo caso con el perfil ya en `"B"` → ninguna llamada.
  - `roleAuto = nil` → ninguna llamada.
  - En combate → ninguna llamada; al disparar `PLAYER_REGEN_ENABLED` → una llamada.
  - Perfil activo `"C"` con `roleAuto = true` → cambia igual (el automático manda mientras esté encendido).
  - Rol nil (Forever sin puntos) → ninguna llamada.
  - `UpdateTankExtras`: rol `TANK` → panel de amenaza visible; `DAMAGER` → oculto; en combate → se aplica al salir.
- [ ] **Step 2:** fallan.
- [ ] **Step 3: Implementar.** Interruptor en la configuración: "Cambiar de diseño al cambiar de especialización" con su texto de ayuda ("DPS / Tanque usa el perfil A y Sanador el B"), en español e inglés.
- [ ] **Step 4:** pasan; `luac5.1 -p`; `missing_locale` → 0.
- [ ] **Step 5:** `sh sync_forever.sh`.

### Task 5: Ajustes del juego (paso 5)

**Files:**
- Modify: `Setup.lua`
- Test: `tests/setup_spec.lua`

**Interfaces:**
- Consumes: `AB:SyncEditModeIcons()` (Modules/ActionBars.lua); CVar `cooldownViewerEnabled`; `db.style.anim` (Anim.lua: `HUI.ANIM_DEF`, nivel 3, velocidad lenta de serie); módulo `CombatText`.
- Produces: `HUI.GAME_OPTS` = lista ordenada `{ key, title, desc, retailOnly }` con las claves `bars`, `cdm` (`retailOnly = true`), `chat`, `anim`, `combat`; `HUI:ApplyGameOpts(opts: { [key] = boolean }) -> { applied = {key…}, notes = {texto…} }`.
  - `bars`: `SyncEditModeIcons`; encender las barras solo por una vía sin *taint*; si no la hay, añade a `notes` el texto con los pasos a mano (Opciones › Barras de acción y Edit Mode › 12 iconos).
  - `cdm`: `SetCVar("cooldownViewerEnabled", "1")`; en Forever no está en la lista.
  - `chat`: pestañas General, Registro de combate y Botín (con los mensajes de botín y dinero) y colores de clase en el chat; fuera de combate.
  - `anim`: `true` → animaciones encendidas con nivel 3 y velocidad lenta; `false` → apagadas. Solo ZEN y POP.
  - `combat`: texto de combate flotante de Blizzard apagado si el texto de combate de Ensō está activo; colores de clase en las placas de nombre.
  - Una clave a `false` o ausente = **no tocar** (salvo `anim`).

- [ ] **Step 1: Pruebas que fallan** (con `SetCVar` y `C_CVar.SetCVar` falsos que anotan):
  - `ApplyGameOpts({ cdm = true })` en Retail → anota `cooldownViewerEnabled = "1"`; en Forever (`IS_FOREVER = true`) → no anota nada y `cdm` no está en `HUI.GAME_OPTS` visibles.
  - `ApplyGameOpts({})` → ninguna CVar tocada.
  - `ApplyGameOpts({ anim = false })` → animaciones apagadas en `db.style.anim`; `{ anim = true }` → nivel 3, velocidad lenta.
  - En combate → no hace nada y devuelve `notes` con "No disponible en combate.".
- [ ] **Step 2:** fallan.
- [ ] **Step 3: Implementar.** Títulos y descripciones como en la maqueta, con su inglés.
- [ ] **Step 4:** pasan; `luac5.1 -p`; `missing_locale` → 0.
- [ ] **Step 5:** `sh sync_forever.sh`.

### Task 6: Ventana del instalador (los 6 pasos)

**Files:**
- Create: `Modules/Installer.lua` (en `Enso.toc` tras `Modules/Config.lua`)
- Modify: `Modules/Config.lua` (exponer las vistas previas de ZEN y POP del selector de estilo para reutilizarlas: `CF.LOOK_PREVIEWS = { MINIMAL = PreviewMinimal, ALEGRE = PreviewAlegre }`)
- Create: `tests/installer_spec.lua` (añadir a `SPECS`)

**Interfaces:**
- Consumes: tareas 1, 2 y 5 (`ns.SetLang`, `ns.AUTO_LANG`, `HUI.ResolutionCards`, `HUI.RecommendedScale`, `HUI.GAME_OPTS`); `HUI.CreateLogo`, `HUI:CreateText`, botones y widgets de `Widgets.lua`.
- Produces: módulo `HUI.modules.Installer` con `IN:Open()`, `IN:Close()`, `IN:Go(step: 1..6)`, `IN.state = { step, lang, look, res, gs, es, role, auto, opts }`, `IN:FitScale(uiW, uiH) -> number` y el gancho `IN.onFinish(state)` / `IN.onSkip()` que rellena la tarea 7.

Contenido de cada paso, textos y comportamiento: los de la maqueta y el spec (§ Los 6 pasos). Además:
- Ventana propia `Enso_Installer`, centrada, 1040×708 a escala 1; `FitScale` = `min(1, (uiW - 80)/1040, (uiH - 80)/708)`. Por encima de todo (`DIALOG`), se cierra con Esc (cuenta como "Saltar" solo si se confirma).
- Paso 1: los tres botones de idioma llaman a `ns.SetLang` y repintan todos los textos de la ventana; el botón "Automático" lleva el nombre del idioma detectado.
- Paso 2: al elegir, la ventana cambia de acento, esquinas y letra (ZEN / POP), sin recargar.
- Paso 3: tarjetas de `ResolutionCards`; elegir una cambia la escala recomendada (`RecommendedScale(card.h)`), el control de escala vuelve a la recomendada y la vista muestra el diseño de esa base (21:9 en ultrapanorámica).
- Paso 4: tarjetas DPS / Tanque y Sanador con miniatura; interruptor de cambio automático (marcado de serie) y las especialidades del personaje con su diseño (`RoleForSpec`). En Forever, el árbol con más puntos.
- Paso 5: una casilla por cada `GAME_OPTS` visible, todas marcadas.
- Paso 6: resumen y RECARGAR LA INTERFAZ (`IN.onFinish(state)`).
- Los controles arrancan con los valores actuales (estilo, idioma, `GetGameScale()`, `db.style.uiScale`, rol del perfil activo).

- [ ] **Step 1: Pruebas que fallan** en `tests/installer_spec.lua` (cargando el módulo en el entorno de `stub.lua`):
  - `IN:Open()` crea la ventana sin errores; `IN:Go(3)` deja `IN.state.step == 3`; SIGUIENTE en el paso 6 llama a `onFinish` con el estado.
  - `IN:FitScale(1366, 768)` ≤ `(768 - 80)/708` y `IN:FitScale(1920, 1080) == 1`.
  - Elegir la tarjeta `"1440"` pone `IN.state.gs ≈ 0,533`; elegir `"4k"` → ≈ 0,711.
  - Pulsar `English` → `ns.LANG == "en"` y un texto de la ventana (el título del paso 1) pasa a `"Welcome to Ensō"`.
- [ ] **Step 2:** fallan.
- [ ] **Step 3: Implementar.** Miniaturas con texturas planas (bloques como en la maqueta); sin brillos.
- [ ] **Step 4:** pasan; `luac5.1 -p`; `missing_locale` → 0.
- [ ] **Step 5:** `sh sync_forever.sh`.

### Task 7: Aplicar, primera entrada, copia y restaurar

**Files:**
- Modify: `Modules/Installer.lua` (`onFinish`, `onSkip`, aplicación tras recargar)
- Modify: `Modules/Config.lua` (primera entrada: abrir el instalador en vez del selector de estilo; botones INSTALADOR y RESTAURAR DISEÑO ANTERIOR en la cabecera, junto a ESTILO)
- Modify: `Core.lua` o `Modules/Installer.lua` (comando `/enso install`)
- Test: `tests/installer_spec.lua`

**Interfaces:**
- Consumes: todo lo anterior; `HUI:SetLook(look, noReload)` (Style.lua); `HUI:SetGameScale` ; `HUI:ApplyRoleTemplates` (tarea 3); `HUI:ApplyGameOpts` (tarea 5); `HUI:InstallBackup` / `InstallRestore` (tarea 2).
- Produces: `db.installDone` (versión del instalador, `1`); `db.installPending = { role, base, opts }`; comportamiento:
  - **onFinish(state)**: si `db.installDone` ya existía → `InstallBackup()`. Luego `SetLook(state.look, true)`, después escribir `db.lang` (`nil` si automático), `db.style.uiScale = state.es`, `SetGameScale(state.gs)`, `db.roleAuto = state.auto`, `db.installPending`, `db.installDone = 1`, y `ReloadUI()`.
  - **Tras recargar** (`PLAYER_ENTERING_WORLD` + ~3 s, fuera de combate; en combate, al salir): `ApplyGameOpts(pending.opts)`, `ApplyRoleTemplates(pending.role)`, borrar `db.installPending`, imprimir un resumen en el chat. Si en la primera entrada de ZEN ya iba a correr la distribución de serie (`db.minimalArranged`), no se pisan: con `installPending`, la plantilla de rol manda y se marca `minimalArranged = 3`.
  - **onSkip()**: si no hay estilo, `SetLook("MINIMAL", true)` y `db.installDone = 1`; recarga solo si el estilo cambió.
  - **Primera entrada**: sin `db.style.look` → `IN:Open()` a los 2,5 s, fuera de combate (sustituye a `ShowLookPicker` en ese caso; el botón ESTILO sigue abriendo el selector).
  - `/enso install` y botón INSTALADOR → `IN:Open()`. RESTAURAR DISEÑO ANTERIOR (solo visible si hay `db.installBackup`) → `InstallRestore()` y `ReloadUI()`.

- [ ] **Step 1: Pruebas que fallan:**
  - `onFinish` con `db.installDone = nil` → no crea `installBackup`; con `installDone = 1` → crea la copia **antes** de cambiar nada (la copia guarda las posiciones previas).
  - `onFinish` llama a `SetLook` con `noReload = true` **antes** de escribir `uiScale` (orden comprobado en un registro de llamadas) y termina con `ReloadUI` una vez.
  - Aplicación tras recargar con `installPending` en combate → nada; tras `PLAYER_REGEN_ENABLED` → `ApplyGameOpts` y `ApplyRoleTemplates("HEAL")` una vez, e `installPending` queda nil.
  - `onSkip` sin estilo → `SetLook("MINIMAL", true)` y `installDone = 1`; con estilo → no recarga.
  - Primera entrada sin `db.style.look` → se abre el instalador y no `ShowLookPicker`.
- [ ] **Step 2:** fallan.
- [ ] **Step 3: Implementar.** Textos del resumen en el chat y de los botones nuevos, con su inglés.
- [ ] **Step 4:** pasan; `luac5.1 -p`; `missing_locale` → 0.
- [ ] **Step 5:** `sh sync_forever.sh`.

### Task 8: README y ayuda

**Files:**
- Modify: `README.md`, `README.en.md` (deben seguir iguales en contenido)
- Modify: texto de ayuda de `/enso` si lista comandos

- [ ] **Step 1:** En ambos README: en "Primeros pasos" / "First steps", el instalador (6 pasos, `/enso install`, botones INSTALADOR y RESTAURAR); nueva subsección "Diseños por rol" (DPS / Tanque = perfil A, Sanador = perfil B, cambio automático por especialización, `/enso plantilla guardar|exportar`); en "Comandos", `/enso install` y `/enso plantilla`; nota de idioma (español con cliente en español; inglés con cualquier otro; se cambia en el instalador). Sin códigos tácticos.
- [ ] **Step 2:** `grep -n "install\|plantilla" README.md README.en.md` muestra las entradas en los dos.
- [ ] **Step 3:** `sh sync_forever.sh`.
