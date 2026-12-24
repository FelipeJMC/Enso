# Instalador de Ensō, diseños por rol e idioma — diseño

Fecha: 2026-12-24 · Estado: revisado (preguntas del revisor respondidas por el autor) · Maqueta aprobada: https://claude.ai/artifact/85Auod9h8QckmwJbJAMhtF

## Intención

Antes de publicar Ensō en CurseForge, que alguien que no conoce el addon lo instale y en el primer minuto lo vea bien, sea cual sea su pantalla, su rol y su idioma. Hoy la primera entrada solo enseña "ELIGE TU ESTILO" dentro de la configuración; la posición de los paneles se pensó en la pantalla del autor (2560×1440) y nadie pregunta por la escala, el rol ni el idioma.

## Objetivos

1. **Instalador** en ventana propia, de 6 pasos, que sale solo en la primera entrada y se vuelve a abrir con `/enso install` y con un botón en la configuración.
2. **Escala correcta por resolución**, con 1920×1080 y 4K como casos principales, más 2560×1440 y ultrapanorámica.
3. **Dos diseños de paneles**: **DPS / Tanque** y **Sanador**, con cambio automático al cambiar de especialización (opcional).
4. **Idioma**: detección del cliente con una regla apta para CurseForge, más elección manual.

## No objetivos

- No se añaden más idiomas que español e inglés.
- No se toca TÁCTICO ni ESTELAR (congelados).
- No se rehace el selector de estilo: se reutilizan sus vistas previas.
- No hay asistente para otros addons (Details, MF, etc.).

## Anti-objetivos (fracaso aunque "funcione")

- Que el instalador cause *taint* o errores en combate (nada protegido en combate; todo lo que toque marcos seguros, fuera de combate o en cola).
- Que pise la configuración de alguien que ya usa Ensō: en jugadores existentes **no** sale solo; solo con `/enso install` o el botón.
- Que el cambio automático de diseño mueva paneles en mitad de un combate.
- Brillos o pulsos en el instalador (gusto del autor: nada de glow).

## Restricciones

- Lua 5.1, Retail 12.x (interfaz 120105) y WoW Forever (16001) desde el mismo código (`HUI.IS_FOREVER`). Tras cada cambio: `sh sync_forever.sh`.
- Cada texto nuevo: clave en español en `L["…"]` y su inglés en la tabla `EN` de `Locale.lua`. `python3 -I tests/missing_locale.py .` debe dar 0 faltantes.
- Sin códigos tácticos (HUB-1, UF-1, CX-1…) en textos visibles: nombres de panel.
- "Enso" en ASCII en el código; «Ensō» solo en fuentes propias y README.
- Valores secretos (`issecretvalue`): nunca compararlos ni operar con ellos.
- El archivo principal de `Modules/UnitFrames.lua` está en el límite de 200 locales: no añadir locales de archivo ahí.
- Pruebas fuera del juego: `lua5.1 tests/run.lua` (hoy 149 pasan) y `luac5.1 -p` en todos los `.lua`.
- No copiar código de otros addons (ElvUI, EllesmereUI, etc.). La idea de "instalador por pasos" es genérica.

## Enfoques considerados

**Dónde vive el instalador**
- **A · Ventana propia, módulo nuevo `Modules/Installer.lua` (elegido).** Como en la maqueta: centrada, independiente de la configuración, con cabecera de pasos y pie ATRÁS / SIGUIENTE. Coste: un módulo nuevo; reutiliza los widgets y las vistas previas del selector de estilo.
- B · Ampliar el selector de estilo que ya vive dentro de la configuración. Más barato, pero queda atado al tamaño y la carga de la ventana de configuración y no se parece a la maqueta aprobada.

**Dónde se guardan los diseños por rol**
- **A · Reutilizar los perfiles de diseño A/B/C que ya existen (elegido).** `db.layouts` ya guarda posición, escala, opacidad y oculto por panel, por cuenta o por personaje, y `HUI:SetLayout(name)` los cambia. Rol DPS / Tanque → perfil **A**, Sanador → perfil **B**. Los retoques del jugador en cada rol quedan guardados solos.
- B · Almacén nuevo por rol. Duplica lo que ya hacen los perfiles.

## Lo que decidió el autor (maqueta aprobada)

### Los 6 pasos

1. **Bienvenida** — logo del ensō grande, "Bienvenido a Ensō", texto corto, y debajo:
   - **Idioma**: tres botones `Automático · <idioma detectado>` / `Español` / `English`. Al pulsar, el texto del instalador cambia de idioma en el momento.
   - Juego (Retail · Midnight 12.x / WoW Forever) y personaje (clase · especialización), solo informativos.
2. **Estilo** — tarjetas ZEN y POP (las vistas previas actuales del selector). El instalador adopta el estilo elegido en el momento: acento, esquinas y letra (ZEN: esquinas casi rectas, acento cian de marca; POP: esquinas redondeadas, letra Nunito, acento del estilo POP).
3. **Pantalla** — "Detectada: W × H" y tarjetas: **1920 × 1080** (con la etiqueta "La más usada"), **2560 × 1440**, **3840 × 2160 (4K)**, **3440 × 1440 (ultrapanorámica)**. La detectada va marcada. Si la detectada no es ninguna de esas, se añade una quinta tarjeta con su medida. A la izquierda, una vista del diseño elegido en esa pantalla; a la derecha dos controles: **Escala del juego** (con "Recomendada: X") y **Tamaño de los paneles de Ensō**, más una nota de la resolución.
4. **Rol** — dos tarjetas con miniatura: **DPS / Tanque** y **Sanador**. Interruptor **"Cambiar solo al cambiar de especialización"** (encendido de serie) con las especialidades del personaje y el diseño que toca a cada una.
5. **Ajustes del juego** — casillas (ver abajo).
6. **Listo** — resumen (idioma, estilo, pantalla y escala, tamaño de paneles, diseño, ajustes aplicados) y botón **RECARGAR LA INTERFAZ**.

Pie en todos los pasos: "Saltar instalador (queda lo de serie)", ATRÁS (desde el paso 2) y SIGUIENTE / EMPEZAR / RECARGAR LA INTERFAZ. La cabecera muestra los 6 pasos y se puede saltar a cualquiera.

**Nada se aplica hasta el botón final**, salvo el cambio de idioma y estilo *dentro del propio instalador* (solo su aspecto).

### Escala por resolución

La escala de la interfaz fija cuántas unidades de alto tiene la pantalla (768 / escala). Regla de la escala recomendada, con `h` = alto físico (`GetPhysicalScreenSize`):

- `h ≥ 2000` → `1536 / h` (doble píxel: 4K → **0,711**, se ve como 1080p pero el doble de nítido).
- si no → `768 / h` (1080 → **0,711**, 1440 → **0,533**, 1200 → 0,64).
- Limitada a `[HUI.GAME_SCALE_MIN, HUI.GAME_SCALE_MAX]` = [0,40; 1,15]. Se aplica con `HUI:SetGameScale(v)` (ya baja de 0,64 escalando UIParent).

Consecuencia que ordena el trabajo: **1080p y 4K comparten diseño** (≈1080 unidades de alto) y **1440p y ultrapanorámica comparten diseño** (≈1440). Hay dos bases de plantilla: **base 1080** y **base 1440**. Se elige por el alto de UIParent tras escalar: `< 1260` → base 1080; si no, base 1440.

El control "Tamaño de los paneles de Ensō" escribe `db.style.uiScale` (rango del instalador 0,70–1,30; por defecto 1,00).

### Diseños por rol

Las plantillas usan el mecanismo ya existente de `Modules/Arrange.lua` (`ApplyTemplate`, que adapta cada panel por bordes y centro a otra resolución, y `MINIMAL_STD` como punto de partida).

- **DPS / Tanque** (perfil A): el estándar ZEN actual. Cooldowns y recursos sobre el círculo, grupo compacto a la izquierda, medidor a la derecha. Si la especialización es de tanque, se muestra además la lista de amenaza junto al objetivo (en la maqueta, línea discontinua).
- **Solo posición y escala** (decisión del autor): los perfiles A/B/C guardan posición, escala, opacidad y oculto por panel, y con eso basta. Las medidas propias de cada panel (ancho y alto de las celdas del grupo, separación de Player/Target, tamaño de los cooldowns) siguen siendo comunes a los dos roles; "más grande" en Sanador se consigue con la escala del panel dentro del perfil B.
- **Sanador** (perfil B): grupo y banda de hasta 20 grandes en el centro, bajo el círculo; Player y Target se abren a los lados para dejar sitio; cooldowns más pequeños encima del círculo. La banda de 40 puede seguir a la izquierda. Disipar resaltado y click cast como ya están.

Plantillas a entregar: **DPS/Tanque base 1080**, **DPS/Tanque base 1440**, **Sanador base 1080**, **Sanador base 1440**. La base 1440 de DPS/Tanque es el `MINIMAL_STD` actual. Las otras tres se derivan de ella (adaptación a 1080 unidades y recolocación del grupo para Sanador) y el autor las afinará en el juego.

Para que el autor afine sin tocar código: **`/enso plantilla guardar`** captura las posiciones actuales como plantilla del rol y la base activos (como ya hace `/enso alas guardar`), y **`/enso plantilla exportar`** las imprime en un formato que se pueda pegar en el código como nueva plantilla de serie.

### Cambio automático por especialización

- Encendido de serie. Al cambiar de especialización (`PLAYER_SPECIALIZATION_CHANGED` en Retail), si el rol de la nueva especialización es sanador → perfil B; si no → perfil A, con `HUI:SetLayout`. Fuera de combate; si llega en combate, se aplica al salir (`PLAYER_REGEN_ENABLED`).
- Rol en Retail: el rol de la especialización según la API.
- Rol en Forever (no hay especialidades): el árbol de talentos con más puntos, que ya calcula `HUI:PlayerSpecName()`; son sanador los árboles Sagrado (paladín), Sagrado y Disciplina (sacerdote), Restauración (druida y chamán). Sin puntos → no se cambia.
- Se comprueba también al entrar al mundo (`PLAYER_ENTERING_WORLD`), no solo al cambiar: así un personaje sanador que entra después de uno DPS recibe su diseño aunque los perfiles sean de la cuenta.
- **Solo se enciende al terminar el instalador** (allí viene marcado de serie). Para quien nunca lo terminó (jugadores existentes, o "Saltar instalador") queda apagada, porque su perfil B puede estar vacío o ser uno suyo.
- La opción también vive en la configuración (para apagarla después).

### Ajustes del juego (paso 5)

Cada uno es una casilla; todas encendidas de serie salvo que se diga. **Una casilla desmarcada significa "no tocar"**, no "apagar" (salvo la de animaciones, que es un ajuste propio de Ensō).

1. **Barras de Blizzard: activar y 12 iconos.** Lo que exigen los botones adoptados (si la barra está apagada o tiene menos iconos en el Edit Mode, los botones no aceptan hechizos). Reutilizar `AB:SyncEditModeIcons`. Activar las barras solo por vías que no causen *taint*; si no hay una segura, la casilla se convierte en un aviso con los pasos para hacerlo a mano.
2. **Gestor de reutilizaciones de Blizzard** (solo Retail): CVar `cooldownViewerEnabled` = 1, como ya hace la configuración. En Forever la casilla no aparece.
3. **Preparar el chat.**
4. **Animaciones agua y tinta** (ZEN y POP): encendidas con intensidad 3 y velocidad lenta (sus valores de serie); desmarcar = apagarlas.
5. **Opciones de combate recomendadas**: texto de combate flotante de Blizzard apagado cuando el texto de combate de Ensō está activo, y colores de clase en las placas de nombre.

En la maqueta había un sexto ajuste, "Atajos de Ensō", apagado de serie. **Se quita** (decisión de quien escribe esto): asignar teclas sin saber cuáles usa el jugador es más riesgo que ayuda.

### Idioma

- Regla automática nueva: cliente `esES` o `esMX` → **español**; **cualquier otro** (enUS, enGB, deDE, frFR, ptBR, ruRU, koKR, zhCN…) → **inglés**. Hoy es al revés (solo enUS/enGB van a inglés).
- Elección manual guardada en la base de datos (`Automático` / `es` / `en`), aplicada al recargar.
- Problema conocido: `Locale.lua` decide al cargar el archivo, antes de que existan las variables guardadas (llegan en `ADDON_LOADED`). La elección manual tiene que aplicarse en `ADDON_LOADED` de Enso, antes de que los módulos construyan su interfaz. Los textos que algún archivo lee con `L[...]` **al cargarse** (a nivel de archivo) quedarían en el idioma automático: hay que localizarlos y convertirlos en lecturas diferidas, con una prueba fuera del juego que lo vigile.
- El selector de la bienvenida cambia el diccionario en vivo solo para el instalador (que vuelve a pintar sus textos).

### Cuándo sale y cómo se aplica

- **Primera entrada** (no hay `db.style.look`): sale el instalador en lugar del selector de estilo actual, a los ~2,5 s y fuera de combate.
- **Jugadores existentes**: no sale solo. `/enso install` y un botón **INSTALADOR** en la cabecera de la configuración (junto a ESTILO).
- Al pulsar RECARGAR LA INTERFAZ: se guarda todo en la base de datos (estilo con `HUI:SetLook(look, true)` antes de escribir los ajustes, para que vayan al perfil del estilo nuevo; idioma; escala del juego; tamaño de paneles; rol y cambio automático; casillas), se deja una marca `db.installPending` con rol y base, y se recarga una vez. Tras recargar, fuera de combate y con los módulos ya creados, se aplican las plantillas a los perfiles A y B, se activa el del rol elegido y se borra la marca.
- **Jugador existente que termina el instalador** (decisión del autor: copia y aplicar): antes de aplicar se guarda una copia de los perfiles A y B, la escala del juego y el tamaño de paneles (`db.installBackup`, con fecha). Luego se aplican los diseños nuevos. Un botón **RESTAURAR DISEÑO ANTERIOR** (en el paso Listo de la siguiente vez y en la configuración, junto a INSTALADOR) devuelve lo copiado y recarga. Solo se guarda la última copia.
- Los controles del instalador arrancan con los valores actuales del jugador (estilo, idioma, escala, tamaño de paneles); en la primera entrada, con los recomendados.
- "Saltar instalador": guarda ZEN como estilo si no había ninguno, deja todo lo demás de serie y cierra (sin recargar si el estilo no cambió).

## Lo que queda a criterio del constructor

- **Tarjeta de resolución distinta de la detectada**: cuenta como elección real (sirve para juego en ventana o detección errónea): cambia la escala recomendada y la base de plantilla que se aplica. La detectada solo decide qué tarjeta sale marcada al principio. (Decisión de quien escribe esto.)
- Medidas exactas de la ventana (la maqueta usa 1040×708 sobre 1440×900) y su escalado para que quepa en 1080p con escala 0,71.
- El formato exacto de `/enso plantilla exportar` y cómo se guardan las plantillas capturadas.
- Qué hace exactamente "Preparar el chat" (pestañas y colores), siempre fuera de combate y sin funciones protegidas.
- Cómo se dibujan las miniaturas de rol y la vista de pantalla dentro del juego (texturas planas, como en la maqueta).
- Estructura interna del módulo y nombres de funciones, siguiendo los patrones del proyecto.

## Decisiones de quien escribe esto (el autor puede corregirlas)

- POP usa las mismas plantillas de posición que ZEN (los dos tienen el círculo y no tienen consola). Hoy POP no tiene distribución de serie propia.
- Quitar "Atajos de Ensō" del paso 5.
- El rol DPS / Tanque va al perfil A y Sanador al B; el perfil C queda libre para el jugador.
- La regla de idioma: todo lo que no sea español va a inglés.
