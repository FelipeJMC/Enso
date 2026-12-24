# Agua y tinta + recursos en Cooldowns — plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Añadir a ZEN y POP el tema «agua y tinta» (9 efectos apagables, intensidad y velocidad) y llevar PODER y RECURSO DE CLASE a Cooldowns con sitio elegible.

**Architecture:** Un archivo nuevo `Anim.lua` (núcleo: ajustes, helpers `AddFlow`/`AddTrail`/onda/trazo) que usan los módulos existentes; animaciones con AnimationGroup sobre capas recortadas ancladas a la textura de relleno (no leen valores secretos). Un módulo nuevo `Modules/Resources.lua` dibuja las barras de recursos; Cooldowns las coloca con un holder más; UnitFrames expone la lógica de recurso de clase y oculta sus barras según el sitio.

**Tech Stack:** Lua 5.1 (WoW Retail 12.x y Forever 16001), API de marcos de WoW, Python + Pillow para el arte TGA.

**Spec:** `docs/superpowers/specs/2026-12-24-agua-y-tinta-y-recursos-design.md`

## Global Constraints

- Solo ZEN (`HUI.isMinimal`) y POP (`HUI.isAlegre`); TÁCTICO y ESTELAR sin efectos.
- Valores por defecto: todo encendido, `level = "MEDIA"`, `speed = "LENTA"`; recursos `power = "CD"`, `class = "CD"`, `pos = "TOP"`, `text = "NUM"`, `width = "ROWS"`.
- Intensidad SUAVE / MEDIA / MARCADA: cresta 0.30 / 0.46 / 0.62 · valle 0.08 / 0.16 / 0.24 · superficie 0.30 / 0.45 / 0.60 · rastro 0.42 / 0.62 / 0.78 · onda 0.55 / 0.85 / 1.0.
- Periodo del agua 6 s (LENTA) / 3,5 s (NORMAL); vida baja (<35 %) ×0,5; XP y profesiones ×1,4.
- Nunca comparar ni operar con valores secretos (`issecretvalue`); pasarlos tal cual a `SetValue`.
- No tocar campos ni funciones del gestor de Blizzard en Cooldowns.
- Sin brillos ni halos que respiren.
- Cada texto visible nuevo: `L["español"]` + inglés en `Locale.lua`. Sin códigos tácticos (CX-1, UF-1…) en textos visibles nuevos.
- Arte propio generado por `tools/gen_agua.py`.
- Con ANIMACIONES apagado: ninguna AnimationGroup reproduciéndose y ninguna capa visible.
- **Commits:** el usuario hace commit/push solo cuando lo pide. Los pasos de «commit» de este plan son puntos de control: comprobar `git diff --stat` y seguir, sin `git commit`.
- Después de cada tarea: `sh sync_forever.sh`.

## Review Focus

1. **Valores secretos en Retail** (vida y poder secretos en combate): agua y rastro no deben dar error ni dejar de seguir el relleno. Test en Tarea 3 y Tarea 4 (stub de valor secreto).
2. **Cambiar ajustes o sitios en combate:** lo que mueve marcos protegidos (Player) se aplica al salir de combate, sin errores de acción bloqueada. Test en Tarea 10 (en el juego, `/enso blocked` vacío).
3. **Cambio de forma o de spec** (druida gato ↔ oso, cambio de spec, cazador sin recurso de clase): la barra de recurso de clase cambia de tipo o se oculta y la pila cierra el hueco. Test en Tarea 9 (offline) y Tarea 10 (en el juego).
4. **Gestor de reutilizaciones de Blizzard apagado o Cooldowns apagado en MODULES:** lo que estaba en CD vuelve a Player. Test en Tarea 10 (offline `ResolveSite`).
5. **ANIMACIONES apagado y cambio de estilo ZEN ↔ POP:** coste cero con todo apagado y cada estilo recuerda sus propios ajustes. Test en Tarea 1 (offline) y Tarea 12 (en el juego).

## Mapa de archivos

- Create `Anim.lua` (en el TOC después de `Style.lua`): ajustes `db.style.anim`, `HUI:Anim`, `HUI:AnimLevel`, `HUI:FlowPeriod`, `HUI:OnAnimChanged`, `HUI:AddFlow`, `HUI:AddTrail`, `HUI:PlayRipple`, `HUI:StrokeIn`, `HUI:FadeIn`.
- Create `Modules/Resources.lua` (en el TOC después de `Modules\Cooldowns.lua`): barras de PODER y RECURSO DE CLASE.
- Create `tools/gen_agua.py` → `Media/Textures/Agua/{wave,glint,enso,drop,ripple,inkedge}.tga`.
- Create `tests/run.lua`, `tests/stub.lua`, `tests/anim_spec.lua`, `tests/resources_spec.lua` (pruebas offline con `lua5.1`; el juego no las carga porque no están en el TOC).
- Modify `Style.lua` (LOOK_KEYS), `Widgets.lua` (`HUI:SetBar` → rastro), `Modules/UnitFrames.lua`, `Modules/Party.lua`, `Modules/Raid.lua`, `Modules/DataBar.lua`, `Modules/ActionBars.lua`, `Modules/Cooldowns.lua`, `Modules/Tooltip.lua`, `Modules/Loot.lua`, `Modules/LootRoll.lua`, `Modules/FriendToast.lua`, `Modules/QoL.lua` (Deaths), `Modules/Config.lua`, `Locale.lua`, `Enso.toc`, `README.md`, `README.en.md`.

---

### Task 1: Núcleo de ajustes de animación

**Files:**
- Create: `Anim.lua`, `tests/stub.lua`, `tests/run.lua`, `tests/anim_spec.lua`, `tests/missing_locale.py` (copia del buscador de `L["…"]` sin traducción usado el 2026-12-23: imprime `N keys in EN; M missing`)
- Modify: `Style.lua:294` (LOOK_KEYS), `Enso.toc`

**Interfaces:**
- Produces: `HUI.ANIM_DEF` (tabla de la spec), `HUI:AnimCfg() -> table` (rellena faltantes con `ANIM_DEF`), `HUI:Anim(key: string) -> boolean`, `HUI:AnimLevel() -> {crest, trough, surf, trail, ripple}`, `HUI:FlowPeriod(low: boolean, slow: boolean) -> number` (segundos), `HUI:OnAnimChanged(fn)` y `HUI:AnimChanged()` (llama a cada fn registrada).

- [ ] **Step 1: Escribir las pruebas** en `tests/anim_spec.lua` (con `tests/stub.lua` cargando `Anim.lua` sobre un `HUI` falso con `db.style = {}`):
  - `AnimCfg()` en un perfil vacío devuelve `on, flow, trail, brush, tip, fade, drops, press, ink, proc = true`, `level == "MEDIA"`, `speed == "LENTA"`.
  - `Anim("flow")` es `true` con `HUI.isMinimal = true`; `false` con `isMinimal = false, isAlegre = false`; `false` si `db.style.anim.on = false`; `false` si `db.style.anim.flow = false`.
  - `AnimLevel()` con `level = "SUAVE"` → `crest 0.30, trough 0.08, surf 0.30, trail 0.42, ripple 0.55`; `"MARCADA"` → `0.62, 0.24, 0.60, 0.78, 1.0`; valor desconocido → MEDIA.
  - `FlowPeriod(false,false) == 6`, con `speed = "NORMAL"` → `3.5`, `FlowPeriod(true,false) == 3`, `FlowPeriod(false,true) == 8.4`.
  - `"anim"` está en la lista de claves por estilo (exponer `HUI.LOOK_KEYS` desde Style.lua y comprobarlo cargando Style.lua no es práctico: comprobar con `grep -n '"anim"' Style.lua`).
- [ ] **Step 2: Ejecutar** `lua5.1 tests/run.lua` → FALLA (no existe `Anim.lua`).
- [ ] **Step 3: Implementar** `Anim.lua` con las funciones de Interfaces; añadir `"anim"` a `LOOK_KEYS` en `Style.lua:294`; añadir `Anim.lua` al TOC tras `Style.lua`.
- [ ] **Step 4: Ejecutar** `lua5.1 tests/run.lua` → PASA; `luac5.1 -p Anim.lua Style.lua` → sin salida.
- [ ] **Step 5: Punto de control** `git diff --stat`.

### Task 2: Arte de agua y tinta

**Files:**
- Create: `tools/gen_agua.py`, `Media/Textures/Agua/*.tga`

**Interfaces:**
- Produces: rutas `Interface\AddOns\Enso\Media\Textures\Agua\wave.tga` (256×32, repetible en horizontal: valle oscuro y cresta blanca inclinada 104°, alfa codificado para teñir con `SetVertexColor`), `glint.tga` (128×32, mancha elíptica), `enso.tga` (256×256: aro con hueco del 10 % y puntas afiladas), `drop.tga` (32×32), `ripple.tga` (128×128, aro suave), `inkedge.tga` (16×64, filo claro). Exponer `HUI.media.agua = { wave=…, glint=…, enso=…, drop=…, ripple=…, inkedge=… }` en `Anim.lua`.

- [ ] **Step 1:** Escribir `tools/gen_agua.py` (Pillow, sin dependencias nuevas; mismo estilo que `tools/gen_minimal.py`).
- [ ] **Step 2: Verificar** `python3 tools/gen_agua.py && python3 -I -c "from PIL import Image;import glob;[print(f,Image.open(f).size,Image.open(f).mode) for f in sorted(glob.glob('Media/Textures/Agua/*.tga'))]"` → 6 archivos, lados potencia de 2, modo RGBA; `wave.tga`: la columna 0 y la 255 casi iguales (repetible).
- [ ] **Step 3: Punto de control.**

### Task 3: Vida que fluye

**Files:**
- Modify: `Anim.lua`, `Modules/UnitFrames.lua` (barras de Player, Target, Focus, ToT, mascota, jefes), `Modules/Party.lua`, `Modules/Raid.lua`, `Modules/DataBar.lua:776-782` (XP y profesiones)
- Test: `tests/anim_spec.lua`

**Interfaces:**
- Consumes: Task 1, Task 2.
- Produces: `HUI:AddFlow(bar: StatusBar, opts?: {slow=bool, mask=texturePath}) -> flow` (guarda `bar.huiFlow`; idempotente), `HUI:RefreshFlows()` (registrada en `OnAnimChanged`: muestra/oculta, ajusta alfas de la intensidad y duración de la Translation de cada flow registrado; con `Anim("flow")` falso para y oculta todo).

- [ ] **Step 1: Pruebas offline** (stub de marcos con `CreateFrame`, `CreateTexture`, `CreateAnimationGroup` que registran llamadas): `AddFlow(bar)` dos veces crea un solo flow; el marco recortado se ancla a `bar:GetStatusBarTexture()` (TOPLEFT y BOTTOMRIGHT) y llama a `SetClipsChildren(true)`; con `anim.flow = false`, `RefreshFlows()` deja el grupo parado (`Stop` llamado) y la capa oculta; con `level = "MARCADA"` el alfa de la cresta es 0.62. **Secretos:** con `issecretvalue` que devuelve true para cualquier valor, `HUI:SetBar(bar, secreto)` seguido de `RefreshFlows()` no da error y no llama a ninguna aritmética sobre el valor (el stub del valor es una tabla con metatabla que lanza error en `__lt`, `__add`, `__sub`).
- [ ] **Step 2:** `lua5.1 tests/run.lua` → FALLA.
- [ ] **Step 3: Implementar** `AddFlow`: marco hijo recortado anclado al relleno; dentro, `wave` en mosaico horizontal (`SetHorizTile(true)`, ancho = ancho de la barra + 256, con `SetTexture(…, "REPEAT")`) y `glint`; Translation de −256 px en `FlowPeriod` s en bucle (`SetLooping("REPEAT")`); línea de superficie de 1–2 px arriba con alfa `surf`. POP: `opts.mask` = la textura de la cápsula de la barra como MaskTexture del marco de la capa. Llamar a `AddFlow` al construir cada barra listada en Files (XP y profesiones con `slow = true`).
- [ ] **Step 4:** `lua5.1 tests/run.lua` → PASA; `luac5.1 -p` de cada archivo tocado → sin salida.
- [ ] **Step 5: En el juego (usuario):** ZEN y POP, `/reload`: la vida de Player y Target fluye; con vida baja en Forever corre el doble; con ANIMACIONES o VIDA QUE FLUYE apagado no hay corriente. Punto de control.

### Task 4: Rastro de daño

**Files:**
- Modify: `Anim.lua`, `Widgets.lua:326` (`HUI:SetBar`), las barras de vida de `Modules/UnitFrames.lua`, `Modules/Party.lua`, `Modules/Raid.lua`
- Test: `tests/anim_spec.lua`

**Interfaces:**
- Produces: `HUI:AddTrail(bar) -> trail` (StatusBar hermana detrás del relleno; toma el fondo de la barra: el `bg` de la barra pasa a ser hijo del rastro); en `HUI:SetBar`, si `bar.huiTrail` y `HUI:Anim("trail")`, `C_Timer.After(0.5, function() trail:SetMinMaxValues(bar:GetMinMaxValues()) trail:SetValue(value, SMOOTH) end)`; si no, el rastro copia el valor al instante y queda oculto.

- [ ] **Step 1: Pruebas offline:** `SetBar` con rastro programa un `C_Timer.After(0.5, …)` (stub que guarda la función) y al ejecutarla el rastro recibe el mismo valor; con `anim.trail = false` no programa nada y el rastro está oculto; con valor secreto (stub de la Tarea 3) no hay error.
- [ ] **Step 2:** `lua5.1 tests/run.lua` → FALLA.
- [ ] **Step 3: Implementar** según Interfaces; color del rastro blanco con alfa `AnimLevel().trail`; aplicarlo a vida de Player, Target, Focus, jefes, grupo y banda.
- [ ] **Step 4:** pruebas PASAN; `luac5.1 -p` sin salida.
- [ ] **Step 5: En el juego:** un golpe deja el tramo claro que se vacía; una cura no muestra rastro. Punto de control.

### Task 5: Círculo (pincelada, punta, fundido, onda, gotas)

**Files:**
- Modify: `Modules/UnitFrames.lua` (sección del círculo: `CircleFace` 3610, `CircleLayout` 3678, `CirclePaint` 3855, `CreateCircle` 4091, `CircleArcs` 4157, `CirclePips` 4305; `PaintPips`)

**Interfaces:**
- Consumes: Task 1, Task 2; `HUI:PlayRipple(frame, size)` y `HUI:FadeIn(region)` (se definen aquí en `Anim.lua` y los usan las Tareas 6 y 7).
- Produces: `c.enso` (textura `enso.tga` con Rotation en bucle de 32 s, solo ZEN, solo en reposo), `c.tip` (textura `drop.tga`), `c.st.drawT` (momento de entrada en combate para el trazado).

- [ ] **Step 1: Implementar ensō:** en ZEN con `Anim("brush")` y modo de reposo, `c.enso` visible y girando; el aro guía de hoy se oculta mientras se ve el ensō. Fuera del reposo, oculto y parado.
- [ ] **Step 2: Implementar trazado:** al pasar a combate (cambio de `st.mode` en `CirclePaint`), `st.drawT = GetTime()`; en `CircleArcs`, durante 0,6 s la fracción visible del aro guía y del de amenaza es `ease(t/0.6)` (`1-(1-x)^3`) multiplicada por la que tocaría. En POP sobre el carril de ANILLO.
- [ ] **Step 3: Implementar punta:** con `Anim("tip")` y lanzamiento propio, `c.tip` en el ángulo `frac*360°` sobre el radio del arco de lanzamiento (posición con seno/coseno desde arriba en sentido horario, como `on_ring` de `tools/gen_infografia.py`), tamaño 12 % del aro.
- [ ] **Step 4: Implementar fundido del centro** (`HUI:FadeIn` sobre el grupo central al cambiar de modo: alfa 0→1 y escala 0,88→1 en 0,45 s) y **onda** (`UNIT_COMBAT` con unidad `"player"` registrado de forma segura; `HUI:PlayRipple(c, S)` con alfa `AnimLevel().ripple`), ambos con `Anim("fade")`.
- [ ] **Step 5: Implementar gotas:** en `PaintPips`, si el valor es legible y un punto pasa de apagado a encendido, animarlo (Translation −15 px→0 + Scale 0,3→1, 0,45 s) con `Anim("drops")`.
- [ ] **Step 6:** `luac5.1 -p Modules/UnitFrames.lua Anim.lua` sin salida.
- [ ] **Step 7: En el juego:** reposo en ZEN con el ensō girando; al entrar en combate los aros se trazan; al lanzar, la gota sigue la punta; el centro se funde al cambiar; los puntos caen al llenarse; con cada interruptor apagado su efecto desaparece. Comprobar si llega `UNIT_COMBAT` en Retail y anotarlo. Punto de control.

### Task 6: Botones y Cooldowns (onda al pulsar, tinta, trazo de proc)

**Files:**
- Modify: `Anim.lua`, `Modules/ActionBars.lua` (`SkinButton` 119, `Adopt` 454), `Modules/Cooldowns.lua` (`SkinIcon` 290, `HookProcs` 481)

**Interfaces:**
- Consumes: `HUI:PlayRipple(frame, size)` (Tarea 5), arte `ripple`, `inkedge`.
- Produces: `HUI:StrokeIn(edgeTextures: {top,right,bottom,left})` (Scale desde su esquina, en secuencia, 0,35 s en total).

- [ ] **Step 1: Onda al pulsar:** en cada botón vestido en ZEN/POP, `hooksecurefunc(btn, "SetButtonState", function(b, s) if s == "PUSHED" and HUI:Anim("press") then HUI:PlayRipple(b, b:GetWidth()) end end)` y `HookScript("OnMouseDown")` para el clic; solo texturas y animaciones (nada protegido).
- [ ] **Step 2: Tinta:** con `Anim("ink")`, en el Cooldown de cada botón e icono de Cooldowns `SetDrawEdge(true)` + `SetEdgeTexture(agua.inkedge)`; sin él, `SetDrawEdge(false)` como hoy.
- [ ] **Step 3: Trazo de proc:** donde Cooldowns y los botones muestran el filo de proc, con `Anim("proc")` llamar a `HUI:StrokeIn` con los 4 lados en lugar de mostrarlo de golpe.
- [ ] **Step 4:** `luac5.1 -p` sin salida.
- [ ] **Step 5: En el juego:** pulsar una tecla de barra (y clic) saca la onda, en combate sin errores (`/enso blocked` vacío); la reutilización muestra el filo; un proc se traza. Punto de control.

### Task 7: Fundidos de la interfaz

**Files:**
- Modify: `Modules/Tooltip.lua:60-90`, `Modules/Loot.lua`, `Modules/LootRoll.lua`, `Modules/FriendToast.lua`, `Modules/QoL.lua` (aviso de Deaths), `Modules/DataBar.lua` (celdas de FPS, latencia y hora)

**Interfaces:**
- Consumes: `HUI:FadeIn(region)` (Tarea 5).

- [ ] **Step 1:** Tooltip: con `Anim("fade")`, la entrada actual (`ANIM_T 0.14`, `ANIM_DY 6`) pasa a 0,22 s con escala 0,96→1 además del alfa; sin él, como hoy.
- [ ] **Step 2:** Botín, tiradas, Friends online y Deaths: `HUI:FadeIn(frame)` en su `OnShow` con `Anim("fade")`.
- [ ] **Step 3:** Data bar: al cambiar el texto de FPS, latencia u hora, fundido corto (alfa 0,4→1 en 0,25 s) con `Anim("fade")`.
- [ ] **Step 4:** `luac5.1 -p` sin salida; en el juego cada uno aparece con fundido y con FUNDIDOS apagado como hoy. Punto de control.

### Task 8: HUB › STYLE › ANIMACIONES

**Files:**
- Modify: `Modules/Config.lua` (página STYLE, cerca de `SOMBRA` 1808), `Locale.lua`

**Interfaces:**
- Consumes: `HUI:AnimCfg()`, `HUI:AnimChanged()`.

- [ ] **Step 1:** Sección `L["ANIMACIONES"]` solo en ZEN y POP: interruptor general y los 9 interruptores con los nombres de la spec (VIDA QUE FLUYE, RASTRO DE DAÑO, PINCELADA DEL CÍRCULO, PUNTA DE PINCEL, FUNDIDOS, GOTAS DE RECURSO, ONDA AL PULSAR, TINTA EN LAS REUTILIZACIONES, TRAZO EN LOS PROCS), INTENSIDAD (SUAVE / MEDIA / MARCADA) y VELOCIDAD (LENTA / NORMAL), con los controles `Choice` de la página; cada cambio escribe en `db.style.anim` y llama a `HUI:AnimChanged()` (en vivo).
- [ ] **Step 2:** Inglés en `Locale.lua`: ANIMATIONS, FLOWING HEALTH, DAMAGE TRAIL, CIRCLE BRUSHSTROKE, BRUSH TIP, FADES, RESOURCE DROPS, PRESS RIPPLE, INK ON COOLDOWNS, STROKE ON PROCS, INTENSITY, SOFT, MEDIUM, STRONG, SPEED, SLOW, NORMAL.
- [ ] **Step 3: Verificar** `luac5.1 -p Modules/Config.lua Locale.lua` y `python3 -I tests/missing_locale.py .` → `0 missing`.
- [ ] **Step 4: En el juego:** cada interruptor cambia su efecto al momento. Punto de control.

### Task 9: Lógica compartida de recursos y barras propias

**Files:**
- Modify: `Modules/UnitFrames.lua` (`UpdateClassPower` 1688, `CirclePips` 4305)
- Create: `Modules/Resources.lua`, `tests/resources_spec.lua`
- Modify: `Enso.toc`

**Interfaces:**
- Produces: `UF.ClassResource() -> kind, ptype, max` con `kind` ∈ `"RUNES"`, `"POINTS"`, `nil` (lo que hoy deciden `UpdateClassPower` y `CirclePips`: CLASS_POWER, SPEC_ONLY, druida en energía, combo clásico de Forever); `RS` = `HUI:NewModule("Resources")` con `RS:Build()`, `RS.power` (StatusBar), `RS.class` (marco con segmentos), `RS:Update()`, `RS:SetText(mode: "NUM"|"PCT"|"NONE")`.

- [ ] **Step 1: Pruebas offline** de `UF.ClassResource` con stubs de `UnitClass`, `GetSpecialization`, `UnitPowerType`, `UnitPowerMax`: caballero de la muerte → `"RUNES"`; pícaro → `"POINTS", ComboPoints, 5`; cazador → `nil`; druida en forma de oso → `nil`, en gato → `"POINTS"`; monje no viento caminante → `nil`; `UnitPowerMax` secreto → `"POINTS"` con `max` secreto sin error.
- [ ] **Step 2:** `lua5.1 tests/run.lua` → FALLA.
- [ ] **Step 3: Implementar** `UF.ClassResource` y hacer que `UpdateClassPower` y `CirclePips` la usen (sin cambiar lo que muestran hoy).
- [ ] **Step 4: Implementar** `Modules/Resources.lua`: PODER con color `PowerBarColor`, texto según modo (con secretos, formateado por el juego como `UpdatePower`); RECURSO DE CLASE con una StatusBar por segmento (mín. i−1, máx. i; vale con secretos) o 6 runas con su recarga (como `CreateRunes`); eventos `UNIT_POWER_FREQUENT`, `UNIT_MAXPOWER`, `UNIT_DISPLAYPOWER`, `RUNE_POWER_UPDATE`, `PLAYER_SPECIALIZATION_CHANGED`, `UPDATE_SHAPESHIFT_FORM`; sin recurso de clase, `RS.class` oculto. Agua (`AddFlow`) y gotas en los segmentos. Alto 10/6 (ZEN) y 12/8 (POP). Añadir al TOC tras Cooldowns.
- [ ] **Step 5:** pruebas PASAN; `luac5.1 -p` sin salida. Punto de control.

### Task 10: Colocación en Cooldowns, Player, círculo y seguro

**Files:**
- Modify: `Modules/Cooldowns.lua` (`ROWS`, `Dock` 596, `BuildHolders` 643, `ApplyVis` 714), `Modules/Resources.lua`, `Modules/UnitFrames.lua` (`ApplyParts` 1263, `UpdateClassPower`, `CirclePips`), `Locale.lua`
- Test: `tests/resources_spec.lua`

**Interfaces:**
- Consumes: Task 9.
- Produces: `RS:Cfg() -> {power, class, pos, text, width, hp, hc}` en `HUI.db.cooldowns.res` con los valores por defecto; `RS.ResolveSite(kind: "power"|"class", cfg, cdReady: boolean) -> "CD"|"PLAYER"|"FREE"|"CIRCLE"` (con `cdReady` falso, `"CD"` → `"PLAYER"`); `CD:DockChain(resPos: "TOP"|"BOTTOM"|nil, hasUti: bool, hasEss: bool) -> list` de pares `{key, anchorKey}` en orden (`anchorKey` `"ANCHOR"` = círculo o Player/Target); `HUI:ResSite(kind)` para UF.

- [ ] **Step 1: Pruebas offline:** `ResolveSite("power", {power="CD"}, false) == "PLAYER"`; con `true` → `"CD"`; `ResolveSite("class", {class="CIRCLE"}, false) == "CIRCLE"`. `DockChain("TOP", true, true)` en el círculo → `{res,ANCHOR},{uti,res},{ess,uti}`; `DockChain("BOTTOM", true, true)` → `{uti,ANCHOR},{ess,uti},{res,ess}`; `DockChain(nil, false, true)` → `{ess,ANCHOR}`. `RS:Cfg()` en un perfil vacío → `power="CD", class="CD", pos="TOP", text="NUM", width="ROWS"`.
- [ ] **Step 2:** `lua5.1 tests/run.lua` → FALLA.
- [ ] **Step 3: Implementar** holder `res` en Cooldowns (no movible, sigue a la pila) y `CD:Dock` usando `DockChain` en las dos ramas (círculo y Player/Target); ancho = ancho de la fila de esenciales (`width = "ROWS"`) o el propio. PODER en FREE: holder movible propio en MOVE UI (`L["Poder"]`). `cdReady` = módulo Cooldowns activo y visor `EssentialCooldownViewer` mostrado.
- [ ] **Step 4: Implementar** en UF: Player oculta poder (barra y texto) si `HUI:ResSite("power") ~= "PLAYER"` y `cp`/runas si `HUI:ResSite("class") ~= "PLAYER"`, recolocando lo de debajo; el círculo pinta puntos solo con `"CIRCLE"`. Cambios en combate: encolar a `PLAYER_REGEN_ENABLED` lo que toque marcos protegidos.
- [ ] **Step 5: Migración:** la primera vez (`db.cooldowns.res == nil`) aplicar los valores por defecto y escribir una vez en el chat `L["Ensō: el poder y el recurso de clase ahora van con Cooldowns. Para devolverlos a Player: HUB › Cooldowns › RECURSOS."]` (con su inglés).
- [ ] **Step 6:** pruebas PASAN; `luac5.1 -p` sin salida.
- [ ] **Step 7: En el juego:** DK, pícaro y cazador en ZEN y POP: las barras salen bajo el círculo encima de las filas; cambiar de forma/spec cambia la barra; apagar el gestor de Blizzard devuelve las barras a Player; cambiar sitios en combate no da `/enso blocked`. Punto de control.

### Task 11: HUB › Cooldowns › RECURSOS

**Files:**
- Modify: `Modules/Config.lua` (página Cooldowns: vista previa y bloques), `Locale.lua`

**Interfaces:**
- Consumes: `RS:Cfg()`, `RS:Apply()` (recolocar y repintar), `CD:Apply()`.

- [ ] **Step 1:** Fila RECURSOS en la vista previa (poder y recurso de clase de muestra con los colores de la clase del jugador) y bloque con: PODER (COOLDOWNS / PLAYER / SUELTA), RECURSO DE CLASE (COOLDOWNS / CÍRCULO / PLAYER), POSICIÓN (ENCIMA / DEBAJO), TEXTO (NÚMERO / % / NADA), ANCHO (COMO LAS FILAS / PROPIO), ALTO del poder y del recurso de clase (deslizadores 4–20), CUÁNDO SE VE y FUERA DE COMBATE (como las filas).
- [ ] **Step 2:** Inglés en `Locale.lua` (RESOURCES, POWER, CLASS RESOURCE, POSITION, ABOVE, BELOW, TEXT, NUMBER, NONE, WIDTH, LIKE THE ROWS, OWN, HEIGHT, LOOSE…); `python3 -I tests/missing_locale.py .` → `0 missing`.
- [ ] **Step 3:** `luac5.1 -p` sin salida; en el juego cada control cambia la colocación al momento (o al salir de combate). Punto de control.

### Task 12: Documentación, Forever y repaso final

**Files:**
- Modify: `README.md`, `README.en.md` (STYLE › ANIMACIONES y Cooldowns › RECURSOS; sin códigos tácticos)

- [ ] **Step 1:** Añadir a los dos READMEs lo nuevo en las secciones Aspecto (STYLE) y Cooldowns, y en Unit frames que el poder va con Cooldowns por defecto.
- [ ] **Step 2: Verificar** `lua5.1 tests/run.lua` PASA; `for f in $(git ls-files '*.lua') Anim.lua Modules/Resources.lua; do luac5.1 -p "$f"; done` sin salida; `python3 -I tests/missing_locale.py .` → `0 missing`; `sh sync_forever.sh`.
- [ ] **Step 3: En el juego (usuario), Retail y Forever, ZEN y POP:** con ANIMACIONES apagado, `/enso perf` igual que antes del cambio; cambiar ZEN ↔ POP conserva los ajustes de cada uno; recorrer la lista de comprobación de las Tareas 3–11.
- [ ] **Step 4:** En la receta del ZIP del release (memoria del repo) añadir `':(exclude)tests'`.
- [ ] **Step 5:** Esperar a que el usuario pida commit/push.
