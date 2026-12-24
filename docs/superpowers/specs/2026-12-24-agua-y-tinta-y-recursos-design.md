# Agua y tinta + recursos en Cooldowns — diseño

Fecha: 2026-12-24 · Estado: aprobado («en los dos estilos, aplica todo»)
Maqueta aprobada: canvas «Ensō · ZEN agua y tinta (maqueta)» (tableros HUD, Efectos y Recursos).

## Para qué

El usuario quiere que ZEN (y POP) tengan más vida sin perder la calma: movimiento de agua y de pincel en vez de brillos. Tras ver la maqueta pidió que se notara más («ni tan sutil ni exagerado»): el nivel por defecto es MEDIA. En la misma tanda pidió sacar el poder y el recurso de clase de Player y llevarlos junto a las filas de Cooldowns, dejando que cada uno elija dónde van. Las dos cosas valen para ZEN y POP.

## Objetivos

1. Tema «agua y tinta» con 9 efectos, todos bajo un interruptor general y cada uno apagable por separado, con INTENSIDAD (deslizador 1-5, 3 de serie) y VELOCIDAD (LENTA · NORMAL).
2. Recursos (PODER y RECURSO DE CLASE) en Cooldowns por defecto, con sitio elegible.
3. Funciona en Retail (valores secretos de Midnight) y en Forever, en ZEN y en POP.

## No-objetivos y anti-objetivos

- Nada de brillos, halos que respiran ni neón: el usuario los rechazó (2026-11-25). Todo es movimiento de agua o de trazo.
- TÁCTICO y ESTELAR (congelados) no reciben efectos.
- No se leen valores secretos para decidir nada (vida, poder): los efectos siguen el relleno de la barra sin conocer la cifra.
- Con ANIMACIONES apagado no corre ningún OnUpdate ni animación nueva: el coste es cero.
- Fracaso aunque «funcione»: efectos que distraen en combate, tirones de FPS, o barras que se ven peor que hoy con todo apagado.

## Ajustes (perfil de cada estilo)

`db.style.anim` (va en el perfil del estilo, `db.lookProfiles`, como el resto de `db.style`):

| clave | por defecto | HUB › STYLE › ANIMACIONES |
|---|---|---|
| `on` | true | ANIMACIONES (general) |
| `flow` | true | VIDA QUE FLUYE (vida, poder, XP y profesiones) |
| `trail` | true | RASTRO DE DAÑO |
| `brush` | true | PINCELADA DEL CÍRCULO |
| `tip` | true | PUNTA DE PINCEL |
| `fade` | true | FUNDIDOS (centro del círculo, onda al recibir daño, tooltips/botín/avisos, cifras de Data bar) |
| `drops` | true | GOTAS DE RECURSO |
| `press` | true | ONDA AL PULSAR (botones de acción) |
| `ink` | true | TINTA EN LAS REUTILIZACIONES |
| `proc` | true | TRAZO EN LOS PROCS |
| `level` | 3 | INTENSIDAD: deslizador 1-5 (los perfiles con SUAVE / MEDIA / MARCADA pasan a 1 / 3 / 5) |
| `speed` | "LENTA" | VELOCIDAD: LENTA / NORMAL |

Función única `HUI:Anim(key)` → true si `on` y la clave están activos y el estilo es ZEN o POP. `HUI:AnimLevel()` devuelve la tabla de la intensidad (abajo). Cambiar un ajuste se aplica al momento salvo donde se diga «al recargar».

Intensidad 1 / 2 / 3 / 4 / 5: cresta del agua 0.30 / 0.38 / 0.46 / 0.54 / 0.62, valle 0.08 / 0.12 / 0.16 / 0.20 / 0.24, línea de superficie 0.30 / 0.375 / 0.45 / 0.525 / 0.60, rastro 0.42 / 0.52 / 0.62 / 0.70 / 0.78, onda 0.55 / 0.70 / 0.85 / 0.925 / 1.0. Velocidad del agua: un periodo cada 6 s (LENTA) o 3,5 s (NORMAL); con vida bajo el 35 % (solo donde se pueda saber: Forever, o con la curva de vida baja de Retail) el doble de rápido.

## Los efectos

1. **Vida que fluye.** Helper `HUI:AddFlow(bar)`: un marco que recorta (`SetClipsChildren`) anclado a la textura de relleno de la StatusBar (sigue el relleno sin leer el valor); dentro, una textura de ola en mosaico horizontal (arte propio `Media/Textures/Agua/wave.tga`, generado por `tools/gen_agua.py`: valle oscuro, cresta clara inclinada, repetible) que se desplaza con una animación Translation en bucle, más una línea de superficie arriba. En POP la capa lleva como máscara la textura de la cápsula para no salirse de las puntas. Se aplica a: vida y poder de Player, Target, Focus, ToT, mascota, jefes, grupo y banda; poder y recurso en Cooldowns; XP y profesiones de Data bar (estas más lentas, ×1,4).
2. **Rastro de daño.** Helper en `HUI:SetBar`: si la barra tiene rastro, una segunda StatusBar detrás del relleno (toma el fondo de la barra) recibe el mismo valor con 0,5 s de retraso e interpolación suave. Con daño se ve el tramo perdido en blanco translúcido vaciándose; con curas queda tapado por el relleno, así no hace falta comparar valores secretos. Player, Target, Focus, jefes, grupo y banda.
3. **Pincelada del círculo.** ZEN: en reposo, un ensō (arte propio `Agua/enso.tga`, aro con hueco y puntas afiladas de pincel) que gira en 32 s con una animación Rotation. Al entrar en combate el aro guía y el de amenaza se trazan de 0 a lleno en 0,6 s (fracción animada en `CircleArcs`, que ya corre cada fotograma). POP: solo el trazado al entrar en combate sobre el carril de ANILLO (su reposo no cambia).
4. **Punta de pincel.** Una gota (`Agua/drop.tga`) en la punta del arco de lanzamiento propio, colocada cada fotograma en `CircleArcs` según la fracción. ZEN y POP.
5. **Fundidos.** El centro del círculo hace fundido + escala (0,88 → 1, 0,45 s) al cambiar de modo. Onda al recibir daño: un aro que se expande y se apaga sobre el círculo con `UNIT_COMBAT` del jugador (si el cliente no lo da, no hay onda). Tooltips: la animación de entrada actual pasa a escala + alfa algo más marcada; botín, tiradas, Friends online y Deaths entran igual. Data bar: las celdas que cambian solas (FPS, latencia, hora) hacen un fundido corto al cambiar el texto.
6. **Gotas de recurso.** Puntos de clase del círculo y segmentos de RECURSO DE CLASE: el punto que se llena cae (Translation −15 px + Scale 0,3 → 1, 0,45 s). Solo cuando se puede saber que subió (valor legible); si es secreto, sin gota.
7. **Onda al pulsar.** Botones de acción propios (barras 1 y 2, extra, posturas, mascota) y los adoptados de Blizzard: al pasar a estado pulsado (`SetButtonState` "PUSHED" con hooksecurefunc, o OnMouseDown), una onda de agua sale del icono (textura `Agua/ripple.tga`, Scale + Alpha 0,6 s). Solo visual: nada protegido.
8. **Tinta en las reutilizaciones.** En los iconos de Cooldowns y en los botones de acción de ZEN/POP: filo claro en el barrido (`SetDrawEdge(true)` + `SetEdgeTexture(Agua/inkedge.tga)`), velo con la forma del estilo.
9. **Trazo en los procs.** El filo de proc de Cooldowns y de los botones aparece trazándose (4 lados con Scale desde su esquina, en secuencia, 0,35 s) en lugar de aparecer de golpe. Sin brillo.

## Recursos en Cooldowns

- Nuevo módulo `Modules/Resources.lua` (`HUI:NewModule("Resources")`): dos barras propias.
  - **PODER:** StatusBar con el color del tipo de poder (PowerBarColor), texto NÚMERO / % / NADA (con valores secretos el texto lo formatea el juego, como hoy en UF).
  - **RECURSO DE CLASE:** segmentos (combo, cargas, esencia…) con una barra por segmento mín. i−1, máx. i (vale con secretos, como `ClassPips`); runas del caballero de la muerte con su recarga.
  - La lógica de qué recurso tiene cada clase/spec se comparte con UF: se expone `UF.ClassResource()` (lo que hoy deciden `UpdateClassPower` y `CirclePips`) en lugar de duplicarla.
- **Sitio** (perfil del estilo, `db.cooldowns.res`): `power` = CD / PLAYER / FREE (por defecto CD); `class` = CD / CIRCLE / PLAYER (por defecto CD); `pos` = TOP / BOTTOM (por defecto TOP); `text` = NUM / PCT / NONE (por defecto NUM); `width` = ROWS / OWN (por defecto ROWS: el ancho de la fila de esenciales); alto del poder 10 (ZEN) / 12 (POP), del recurso de clase 6 / 8; `vis` y `ooc` como las filas.
- **Colocación:** un holder nuevo `res` en Cooldowns (`CD:Dock`): con TOP va entre el círculo (o Player/Target) y la primera fila, y esa fila se ancla debajo; con BOTTOM va debajo de la última fila. Con PODER en FREE la barra tiene su propio holder movible en MOVE UI («Poder»).
- **Player:** con PODER fuera de PLAYER, Player oculta su barra de poder (y su texto) y recoloca lo que haya debajo; con RECURSO DE CLASE fuera de PLAYER, oculta `cp` y runas. **Círculo:** sus puntos solo salen con RECURSO DE CLASE = CIRCLE.
- **Seguro:** si el gestor de reutilizaciones de Blizzard está apagado o Cooldowns está desactivado en MODULES, lo que estaba en CD se dibuja en PLAYER (no desaparece).
- **HUB › Cooldowns:** nueva fila RECURSOS en la vista previa y un bloque con SITIO del poder, SITIO del recurso de clase, POSICIÓN, TEXTO, ANCHO y ALTO; CUÁNDO SE VE y FUERA DE COMBATE como las filas.
- Migración: perfiles existentes reciben los valores por defecto (los recursos pasan a Cooldowns en ZEN y POP). Se avisa una vez en el chat de dónde se devuelven a Player.

## Restricciones

- Midnight: nunca hacer cuentas ni comparaciones con valores secretos; anclar a la textura de relleno y pasar valores a `SetValue` tal cual.
- Cooldowns: no tocar campos ni funciones del gestor de Blizzard (regla del módulo); solo anclajes, texturas y nuestros holders.
- Combate: crear marcos y animaciones al construir, no en combate; nada de llamadas protegidas en los hooks visuales.
- Rendimiento: animaciones con AnimationGroup (las corre el cliente); un solo OnUpdate nuevo como mucho (el del rastro no lo necesita: `C_Timer.After`). Con el general apagado, los grupos se paran y las capas se ocultan.
- Textos: cada texto nuevo en español con `L[...]` y su inglés en Locale.lua. Sin códigos tácticos en textos visibles.
- Arte propio generado por script (`tools/gen_agua.py`, TGA).
- Mismo código en Forever (sync con `sync_forever.sh`).

## Enfoques considerados

1. **Desplazar coordenadas de textura en OnUpdate** (SetTexCoord sobre una textura del ancho del relleno). Descartado: necesita el ancho del relleno, que en Retail puede ser secreto, y un OnUpdate por barra.
2. **Capa recortada + animación Translation (elegido).** No lee valores, la anima el cliente, una sola textura de mosaico por barra.
3. **Shaders/efectos de modelo.** No existen para la UI de addons.

Para los recursos: reubicar las barras existentes de Player dentro de Cooldowns (descartado: el diseño de Player las recoloca y pelearían por los anclajes) frente a un módulo con barras propias y lógica de clase compartida (elegido).

## Lo que queda al criterio de quien lo construya

Tamaños exactos de las texturas de arte, la curva de la animación de trazado, el orden de las tareas y los nombres internos, siempre dentro de lo anterior. Comprobar en el juego que `UNIT_COMBAT` llega en Retail; si no, la onda al recibir daño queda solo en Forever y se dice.
