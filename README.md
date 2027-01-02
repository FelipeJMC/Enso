<p align="center">
  <img src="docs/logo.png" alt="Ensō" width="720">
</p>

<p align="center">
  <b>Español</b> · <a href="README.en.md">English</a>
</p>

<p align="center">
  <b>Interfaz completa para World of Warcraft con dos estilos:</b><br>
  <b>ZEN</b> (limpio: texto con borde, barras finas y un círculo central de lanzamiento) y <b>POP</b> (colores vivos, esquinas redondeadas, letra Nunito y círculo ANILLO).
</p>

<p align="center">
  Versión 1.10.0 · Retail (Midnight 12.x) · WoW Forever · Español / English · Todos los derechos reservados
</p>

<p align="center">
  <i>Antes se llamaba <b>HardwareUI</b>. Si lo usabas, mira <a href="#vienes-de-hardwareui">Vienes de HardwareUI</a>.</i>
</p>

---

## Índice

- [Novedades en 1.8](#novedades-en-18)
- [Lo que llegó en la 1.7](#lo-que-llegó-en-la-17)
- [Lo que llegó de la 1.4 a la 1.6](#lo-que-llegó-de-la-14-a-la-16)
- [Qué es](#qué-es)
- [Cómo se ve](#cómo-se-ve)
- [Instalación paso a paso](#instalación-paso-a-paso)
- [Primeros pasos](#primeros-pasos)
- [Qué incluye](#qué-incluye)
- [Comandos](#comandos)
- [Atajos de teclado](#atajos-de-teclado)
- [Actualizar y desinstalar](#actualizar-y-desinstalar)
- [Vienes de HardwareUI](#vienes-de-hardwareui)
- [Preguntas frecuentes](#preguntas-frecuentes)
- [Para desarrolladores](#para-desarrolladores)
- [Créditos y licencias](#créditos-y-licencias)

> **Idioma:** con el cliente del juego en español (España o México, esES / esMX) Ensō sale en español; con cualquier otro idioma, en inglés. Se puede cambiar a mano en el primer paso del instalador (se guarda para toda la cuenta).

---

## Novedades en 1.10

![Serpiente en el templo y Pila en la mina goblin](docs/minijuegos.jpg)

- **SERPIENTE, el templo perdido:** la serpiente se desliza por cinco salas distintas. Come 8 frutas, sal por la reja y sigue. Tres corazones, racha hasta ×4, pera dorada, pimiento y vasijas.
- **PILA, la mina goblin:** pozo y cargas propios, de 3 a 6 bloques, con dinamita que estalla en cadena y una vagoneta que llenar cada 10 filas. Ves las tres siguientes y guardas una.
- Los dos enseñan el resultado al aterrizar, como Grifo. Los récords empiezan de cero; el de antes sale en la portada.
- El botón de los minijuegos dice si se abren solos: **AUTO: SÍ** o **AUTO: NO**.

## Lo que llegó en la 1.9

![El juego del grifo: portada, aviso del jefe y dos momentos de la pelea](docs/grifo.jpg)

- **GRIFO, un juego de naves para los vuelos:** a lomos de un grifo contra goblins y arpías, con un dirigible al final. Cuatro niveles de disparo, bombas, escudo y récord. Si Ensō ya midió la ruta, el jefe llega antes de aterrizar; al llegar sale el resultado y se cierra solo.
- Se abre al despegar, como los otros minijuegos, o con `/enso arcade grifo`.
- **El taller, a un clic:** un martillo en la barra de datos. Clic derecho, la cola de recetas.
- **Arreglado:** las barras de acción podían quedarse bloqueadas al abrir los talentos con puntos sin gastar.

## Lo que llegó en la 1.8

- **Taller de profesiones** (`/enso taller`, el martillo de las bolsas o una tecla): un solo botón hace el siguiente paso.
- **Desencantar en cadena:** tus verdes en una lista, con filtros. Cada pulsación hace uno y prepara el siguiente. En Retail, moler y prospectar por montones enteros.
- **Cola de recetas:** qué materiales faltan y qué personaje los tiene. En Forever los saca del banco. Nunca compra.
- **Avisos de profesiones:** topes de habilidad, concentración, conocimiento de la semana y reutilizaciones de todos tus personajes.
- **Comandos en español y en inglés**, los dos en cualquier cliente.

## Lo que llegó en la 1.7

- **Página de teclas nueva** (HUB › KEYBINDS): tus barras con el icono y la tecla de cada botón. Clic en un botón y pulsa la tecla; si ya la usa otra cosa, te dice cuál antes de cambiarla. Sugiere teclas libres, deja deshacer y sirve para todos tus personajes o solo para uno.
- **Compartir el perfil completo** (HUB › PROFILES › COMPARTIR): un solo texto con el estilo, las posiciones, los marcos, las placas, las misiones, las barras y el círculo. Eliges qué partes salen y cuáles entran, y antes de importar se guarda una copia de lo tuyo.
- **Placas con prioridad por color:** en mazmorras, lanzadores en azul y jefes y tenientes en morado; la barra se tiñe mientras lanzan algo que se puede cortar, con otro color si es urgente.
- **Tus buffs y debuffs donde quieras:** en tu marco o en un panel propio que se mueve y cambia de tamaño.
- **Pantalla de descanso**: al quedarte ausente, tu personaje dentro del círculo, la hora y lo que tienes pendiente (susurros, correo, durabilidad y bolsas). Se quita al moverte, con cualquier tecla y siempre al entrar en combate.
- **Ventana de novedades**: una vez por versión, con un botón para ir a cada cosa.

## Lo que llegó de la 1.4 a la 1.6

- **Placas de nombre propias**, diseñadas para cada estilo, con ajustes rápidos y diseñador (1.4).
- **Lista de misiones propia** para ZEN y POP, con la misión en la que estás arriba y botones para sus objetos (1.5).
- **Instalador que parte de tus barras**, zona de juego para pantallas anchas y copia de seguridad de tu interfaz anterior (1.6).

El historial completo está en las [versiones publicadas](https://github.com/FelipeJMC/Enso/releases).

---

## Qué es

Ensō sustituye o reviste casi toda la interfaz del juego: marcos de unidad, barras de acción, bolsas, banco, chat, minimapa, tooltips, placas de nombre, grupo y banda, personaje, botín y mucho más. Todo comparte el mismo lenguaje visual, alrededor de un **círculo central** que muestra tu lanzamiento, la amenaza y el estado del personaje. Su nombre viene del *ensō*, el círculo zen trazado de una sola pincelada, que es también su logo. Cada panel lleva su nombre (Player, Console, Data bar…), el mismo que ves en el HUB y en MOVE UI.

- **Un único addon, sin dependencias.** No necesita librerías ni otros addons.
- **El mismo código en Retail y en WoW Forever.** El addon detecta el juego y activa solo lo que existe en cada cliente.
- **Respeta lo de Blizzard.** Cuando es posible, *adopta* los botones y ventanas reales de Blizzard en lugar de imitarlos, así siguen funcionando los atajos, el arrastrar y soltar, los cooldowns y la seguridad en combate.
- **Todo es opcional.** Cada módulo se activa o desactiva por separado en el panel de configuración.
- **Arte propio.** Texturas, iconos tácticos, blasones de clase, dragones de rango, sonidos y logo están hechos para este proyecto.

---

## Cómo se ve

Los dos estilos de la 1.0, con cada panel marcado. Todo se mueve y se cambia de tamaño en MOVE UI, y cada panel tiene sus ajustes en el HUB.

**POP**: colores vivos, esquinas redondeadas y las barras sueltas con su etiqueta.

![Ensō en estilo POP, con cada panel numerado](docs/infografia-pop.jpg)

**ZEN**: sin cajas en el HUD, texto blanco con borde negro y barras finas.

![Ensō en estilo ZEN, con cada panel numerado](docs/infografia-zen.jpg)

**El círculo central**, entre Player y Target: qué dice cada aro y cada texto, en ZEN y en POP.

![Qué muestra cada parte del círculo central](docs/circulo-central.png)

### Lista de misiones

![Lista de misiones en los estilos ZEN y POP](docs/misiones.jpg)

---

## Instalación paso a paso

### Requisitos

- World of Warcraft **Retail** (Midnight, interfaz 12.x) y/o **WoW Forever**.
- Nada más: no hace falta ningún gestor de addons.

### Opción A · ZIP del release (la más sencilla)

1. **Cierra el juego por completo** (no basta con salir al menú de personajes).
2. En **Releases** (columna derecha de esta página de GitHub) abre la última versión y descarga **`Enso-v1.10.0.zip`**.
3. **Descomprime** el archivo dentro de la carpeta `Interface/AddOns` de tu juego (cómo encontrarla: paso 5 de la Opción A2). Ya trae la carpeta **`Enso`** con el nombre correcto; comprueba que quede como en el paso 6 de la Opción A2.

### Opción A2 · ZIP del código

1. **Cierra el juego por completo**.
2. En esta página de GitHub pulsa el botón verde **`Code`** y luego **`Download ZIP`**.
3. **Descomprime** el archivo descargado. Obtendrás una carpeta llamada **`Enso-main`**.
4. **Cámbiale el nombre a `Enso`** (exactamente así: sin `-main` y sin tilde en la o).
   > ⚠️ Si la carpeta no se llama `Enso`, el juego no carga el addon.
5. Abre la carpeta de addons de tu juego:

   | Juego | Carpeta (Windows, instalación por defecto) |
   |---|---|
   | Retail | `C:\Program Files (x86)\World of Warcraft\_retail_\Interface\AddOns\` |
   | WoW Forever | `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\` |

   Si no sabes dónde está el juego: abre **Battle.net**, elige World of Warcraft, pulsa el **engranaje** junto a «Jugar» y luego **Mostrar en el explorador**. Si la carpeta `Interface\AddOns` no existe, créala.
6. **Mueve la carpeta `Enso`** dentro de `AddOns`. Debe quedar así:

   ```
   _retail_\Interface\AddOns\Enso\Enso.toc
   _retail_\Interface\AddOns\Enso\Core.lua
   _retail_\Interface\AddOns\Enso\Modules\...
   ```

   > ⚠️ Comprueba que **no** quede una carpeta dentro de otra (`AddOns\Enso\Enso\...`). El archivo `Enso.toc` debe estar directamente dentro de `AddOns\Enso\`.
7. Si juegas en los dos clientes, **copia la misma carpeta** también en el `AddOns` del otro juego.
8. **Abre el juego.** En la pantalla de selección de personaje pulsa **`AddOns`** (abajo a la izquierda), comprueba que **Ensō** está marcado y, si aparece, activa **«Cargar addons desactualizados»**.
9. Entra con tu personaje. Verás el mensaje de Ensō en el chat y la nueva interfaz.

### Opción B · Con Git (para actualizar con un comando)

```bash
cd "C:/Program Files (x86)/World of Warcraft/_retail_/Interface/AddOns"
git clone https://github.com/FelipeJMC/Enso.git Enso
```

Para actualizar más adelante: `git pull` dentro de la carpeta `Enso`, y reinicia el juego.

---

## Primeros pasos

La primera vez que entras (sin estilo elegido y fuera de combate) se abre solo el **instalador**. Mientras no lo termines, Ensō no toca nada: detrás sigue la interfaz de Blizzard tal como la tenías. Son 7 pasos (solo la ventana cambia en vivo):

1. **Bienvenida:** idioma (Automático, Español o English).
2. **Estilo:** ZEN o POP.
3. **Pantalla:** 1920 × 1080 (la más usada), 2560 × 1440, 4K, ultrapanorámica 21:9, superpanorámica 32:9 o, si la tuya no está, una tarjeta con su medida. Muestra la escala del juego recomendada; puedes ajustarla junto con el tamaño de los paneles. En las pantallas anchas eliges también la [zona de juego](#pantallas-anchas).
4. **Barras:** cuántas quieres y dónde ([Tus barras](#tus-barras)).
5. **Rol:** DPS / Tanque o Sanador, y si quieres **cambiar solo al cambiar de especialización**. El instalador prepara los dos diseños, DPS / Tanque (perfil A) y Sanador (perfil B): la colocación de sanador, con el grupo en el centro, la pone el instalador, no viene de serie en el perfil B.
6. **Ajustes:** casillas con las opciones del juego que Ensō necesita o mejora (en WoW Forever no sale la del gestor de reutilizaciones), y si quieres las placas de nombre de Ensō (marcadas, salvo que tengas otro addon de placas).
7. **Listo:** resumen y **RECARGAR LA INTERFAZ**, que lo aplica todo.

Si prefieres no usarlo, **Saltar: usar lo recomendado** aplica los valores recomendados con todas las barras que ya usas, sin tocar el resto de ajustes del juego (la escala sí se pone). Con Esc puedes elegir **AHORA NO**: todo sigue como estaba y te lo pregunta en la próxima entrada.

Puedes volver a abrirlo con **`/enso install`** o con el botón **INSTALADOR** de la cabecera de HUB. Si ya usabas Ensō, antes de aplicar guarda una copia de los perfiles de diseño A y B, la escala, el estilo, las barras, la zona de juego y el perfil activo; **RESTAURAR DISEÑO ANTERIOR** (en la ventana **COPIA DE SEGURIDAD** y en el último paso del instalador, solo si hay copia) pide confirmación, la repone y recarga. Se guarda solo la última copia. No deshace los ajustes del juego ni el idioma: para volver a la interfaz de Blizzard, mira [Volver a tu interfaz anterior](#volver-a-tu-interfaz-anterior).

1. Escribe **`/enso`** en el chat para abrir **HUB**, el panel de configuración Es una ventana ancha que se ajusta sola a tu pantalla (Ctrl + rueda la agranda o achica), de estilo plano **DUOTONO**: buscador arriba, páginas con icono a la izquierda, lo elegido en el color de acento y los títulos de sección en violeta; los diseñadores de UNIT FRAMES y NAMEPLATES van en pestañas, con una vista previa grande a la izquierda y la pieza elegida a la derecha. La vista previa se centra al abrir el diseñador o al cambiar de marco y se queda quieta mientras ajustas: se recorre con las barras de abajo y de la derecha o arrastrando el fondo, − y + la acercan (50-300 %) y **CENTRAR** la vuelve a ajustar a lo que se ve. En todos los diseñadores cada pieza se mueve sola: mover una no arrastra a las que van junto a ella. HUB solo enseña lo que sirve en tu estilo y en tu cliente: en ALEGRE y ESTELAR no salen el ESTILO de UF ni el BLASÓN (ALEGRE tampoco el dragón de rango ni la pieza ÉLITE; ESTELAR lo llama ARO DE RANGO), el BRILLO DEL MARCO solo sale en ESTELAR, la 3.ª fila de Console solo con los diseños A y B, y MODULES no lista lo que no hace nada en ese cliente (munición, golpe automático, aspecto, recolección y subir rangos solo en Forever; Mount solo en Retail). El tamaño y la posición del retrato van en la pieza RETRATO del diseñador; Meter se enciende en MODULES y las vistas de prueba en VER GRUPO / VER BANDA / VER JEFES.
   También se abre desde el botón de addons del minimapa (compartimento de addons) o con su atajo de teclado.
2. El estilo se elige en el instalador: **ZEN** (moderno y limpio: sin cajas en el HUD, texto blanco con borde negro, barras finas y un círculo central que hace de barra de lanzamiento; es el de fábrica) o **POP** (colores vivos, sin códigos de panel, etiquetas de color por familia, barras en cápsula con brillo, retratos redondos con aro de clase y letra Nunito, sin Console —barras Bar 1 / Bar 2 sueltas con su etiqueta— y círculo central ANILLO). **TÁCTICO** y **ESTELAR** están congelados desde el 2026-12-22: su código sigue en el addon, pero ya no se ofrecen. Se cambia cuando quieras con el botón **ESTILO** de la cabecera (recarga la interfaz). Cada estilo tiene **su propio perfil**: colores, fuente y barras, y también los marcos con sus diseñadores, las posiciones y los ajustes de cada panel, así lo que cambies en uno no toca a los otros; los datos (oro, alts, monturas marcadas…) son comunes. La primera vez que entras en un estilo parte de lo que tenías. En **HUB > PROFILES**, **GUARDAR PERFIL** guarda una copia de todo (estilo, marcos, posiciones y paneles) con el nombre «Personaje - Clase - Spec - Estilo - fecha» (en Forever la spec es la rama de talentos con más puntos); los guardados se eligen en la lista desplegable y **CARGAR** los aplica al momento (recarga la interfaz). **BORRAR** pide confirmación. Se guardan en la cuenta, así sirven para cualquier personaje.
3. En **STYLE** elige paleta, color de acento, escala y fuente.
4. En **MODULES** activa o desactiva los módulos que quieras usar.
5. Para **mover paneles** escribe **`/enso unlock`** (o pulsa **MOVE** en la consola). Aparece **Unlock mode**, con rejilla, imán, deshacer y distribuciones listas (CENTRADA, SANADOR, FOCO, **COMPACTO** y **ALAS**). COMPACTO pone Console en B · GRANDE con tu lanzamiento y el Cooldown Manager encima, entre Player y Target; ALAS deja Console fina y pone cada panel según **tu plantilla** (la que acomodaste a mano; `/enso alas guardar` la vuelve a capturar, `/enso alas` la aplica). En otra resolución o escala cada panel conserva su relación: pegado a su borde si estaba cerca de uno, o a su distancia del centro (comprimida si la pantalla es más estrecha). Al terminar pulsa **LOCK**.
6. Las barras de acción deben estar en **12 botones** en el **Edit Mode** de Blizzard. Con **HUB › BARS › EDIT MODE DE BLIZZARD = LAYOUT ENSO** (activo por defecto) Ensō crea diseños de Edit Mode **«Enso Clasico / A / B»** (uno por diseño de Console) que ya las ponen a 12 y coloca el Cooldown Manager y demás piezas de Blizzard junto a tus paneles. Si prefieres tu propio diseño, pon cada barra a 12 a mano y elige **NO TOCAR**.

> 💡 Algunas opciones piden `/reload`. Cambios de archivos (actualizaciones del addon, texturas nuevas) requieren **reiniciar el juego** por completo.

### Tus barras

El instalador mira tus barras antes de cambiar nada y te las enseña: cuáles tenías encendidas y cuántos hechizos hay en cada una. **Todo lo que usas viene marcado**; si quitas una con hechizos, te avisa (los hechizos no se borran). Eliges cuántas quieres, de 1 a 8, y cómo:

- **Ordenadas por Ensō:** 1, 2, 3 y 8 apiladas al centro; 4 y 5 a los lados en bloques de 6 × 2, y encima 6 y 7.
- **Donde las tenía:** el mismo sitio, filas y tamaño, con el estilo de Ensō. Lo que choque se aparta: se mueve el panel de Ensō, no tu barra. No se ofrece si usas otro addon de barras, porque entonces no se sabe dónde estaban.

Los iconos por fila del gestor de reutilizaciones también se conservan. Si entras con otro personaje que usa más barras, se añaden y te lo dice en el chat.

### Pantallas anchas

En 21:9 y 32:9 los paneles se reúnen en una **zona de juego** centrada, para no girar la cabeza: **Todo al centro** (como en una pantalla 16:9), **Intermedio** o **A los bordes**, con un control para afinar. Se cambia después en **HUB › GENERAL › ZONA DE JUEGO**, sin perder lo que hayas movido.

### Volver a tu interfaz anterior

Antes de cambiar nada, Ensō guarda cómo estaba la interfaz del juego: tu diseño del Modo Edición, las barras encendidas, la escala, las pestañas del chat y los ajustes que toca. Se ve en **HUB › COPIA DE SEGURIDAD** o con **`/enso volver`**.

- **DEJAR TODO COMO ESTABA** lo repone y deja a Ensō dormido. Tu configuración de Ensō se conserva: `/enso` lo despierta.
- El Modo Edición y las barras son de cada personaje: entra con cada uno para que recupere lo suyo. La ventana dice cuáles faltan.
- **COPIAR TEXTO** te da tu diseño para importarlo en el Modo Edición aunque Ensō ya no esté.
- Tu diseño propio del Modo Edición no se modifica nunca: Ensō trabaja en otro aparte.
- Si ya usabas Ensō antes de esta versión, la copia es parcial: lo que no se sabe vuelve a los valores de fábrica del juego.

### Diseños por rol

- **DPS / Tanque** usa el perfil de diseño **A** y **Sanador** el **B**, con los marcos de grupo más grandes y centrados y las filas de Cooldowns algo más pequeñas. El perfil **C** no se toca.
- Con el cambio automático, al cambiar de especialización se pone el perfil que toca; en combate espera a que termine. Se activa en el instalador o en **HUB > PROFILES**, junto a PERFIL A / B / C (**Cambiar de diseño al cambiar de especialización**).
- En WoW Forever, además, con especialización de tanque (Protección) se muestra el panel Threat, si su módulo está activado.
- **`/enso plantilla guardar`** guarda la distribución actual como plantilla del rol del perfil activo (A o B) para tu base de resolución (1080 o 1440); el instalador la usará en vez de la de serie. **`/enso plantilla exportar`** escribe en el chat la plantilla guardada, para compartirla o adjuntarla a un aviso de error.

---

## Qué incluye

### Páginas de HUB (2026-12-22)

- **INTERFAZ**: GENERAL (escala, letra de los paneles, sonido, tecla C, accesos e Data bar) · STYLE · **TOOLTIP** (todo Tooltips) · CHAT (tamaño, letra, negrita, cursiva, contorno, sombra y desvanecido) · OBJECTIVES · PROFILES.
- **FRAMES**: UNIT FRAMES (pestañas **Player · Target**, GRUPO Y BANDA, **TOT · MASCOTA · FOCO · JEFES** con su diseñador y tamaño, LANZAMIENTO, AJUSTES) · CIRCLE (ZEN y POP) · BAGS · **PANELS** (cada panel de MOVE UI con su tamaño, opacidad, visible y AJUSTES, que abre su página).
- **BARRAS Y TECLAS**: BARS · Cooldowns · CONSUMABLES · MOUNTS (solo con Console) · KEYBINDS · CLICK CAST.
- **EXTRAS**: **AUTOMATION** (misiones, vendedor, cinemáticas, confirmaciones, avisos de Blizzard, resurrección, ventanas de Blizzard, equipo y disfraces, registro de combate, M+ y buscador) · UTILITIES (barras suaves, Known, Group loot, Breath, Friends online, Meter, Stats · Range · Deaths) · MYTHIC+ · MODULES · HELP.

### Aspecto (STYLE)

- Estilos (botón **ESTILO** de HUB): **ZEN** y **POP**. En el código siguen llamándose MINIMAL y ALEGRE, que es lo que aparece abajo y en el historial; **TÁCTICO** y **ESTELAR** están congelados (no se ofrecen).
  - **TÁCTICO / TÁCTIL** *(congelado)*: paneles planos, borde de 1 px, cabecera con LED cuadrado y etiqueta de código, retratos en rombo.
  - **POP** (ALEGRE): paleta **INDIGO** con acento **VIOLETA**, esquinas redondeadas, barras en cápsula con textura de brillo, retratos redondos con aro del color de clase (o de reacción), insignia de nivel dorada, cargas de clase en bolitas, grupo y jefes con retrato redondo y aro, lanzamientos en cápsula con degradado crema, sin escuadras en las esquinas, LEDs redondos, botones que se iluminan y se hunden al pulsar, letra **Nunito** y HUB con lo elegido relleno del acento. Sin Console (como ZEN): las barras 1 y 2 van sueltas con su etiqueta **Bar 1** / **Bar 2** y fondo, y APPS en el minimapa. Círculo central con el diseño **ANILLO** (2026-12-22; ver ZEN para lo que muestra). Con el círculo, la barra de lanzamiento de Player se apaga (el círculo hace de barra); vuelve con UNIT FRAMES › LANZAMIENTO › Player SÍ o quitando el círculo en HUB › CIRCLE › CÍRCULO NO (también en ZEN; recarga).
  - **ALEGRE v2**: sin códigos a la vista (quedan solo en TÁCTICO): cada panel muestra su nombre en una etiqueta del color de su familia (interfaz, marcos, combate, botín, social, viaje, personaje) con su icono, también en MOVE UI, HUB y los avisos. Teclas de la consola en «caramelo» de colores con el nombre debajo y la tira de datos en colores; Character con avatar redondo y chapitas (nivel, raza y clase, hermandad), pestañas en píldora, una tarjeta por dato, piezas en tarjeta con aro de calidad, nivel y pista de mejora en chapitas, columna derecha en espejo y sin la barra de accesos de abajo; barras de los marcos rectas con borde negro fino y textos con contorno; Meter con teclas de color, color de clase vivo e icono redondo; Ammo más grande (210×80, cantidad a 22, nombre legible y la barra abajo del todo, sin LED); Data bar más alta (40) y con letra más grande, sin LED: cada dato con su color (burbuja, icono y etiqueta) y el estado en el color del valor; el retrato de Player/Target viene en **PERSONAJE** de serie (ALEGRE lo guarda aparte).
  - **Character en ALEGRE v3**: ventana más grande (1240 × 820; si no cabe en la pantalla se encoge sola) con el modelo alto a la izquierda y botones « Girar · Girar » · - Zoom · Zoom + debajo, y arriba del escenario fichas con mítica+, encantamientos, gemas y durabilidad. A la derecha, una tarjeta con nombre, nivel, spec · clase y hermandad, nivel de objeto grande en dorado y el conjunto en bolitas; otra con cinco estadísticas en fichas con su glifo y su color, la prioridad de ClassCodex y Auto · M+ · Raid · PvP. El equipo va en dos columnas de 9 (sin camisa en Forever, que lleva A DISTANCIA) con el **icono real del objeto** siempre a la izquierda, redondeado y con un aro fino del color de la calidad; las casillas vacías muestran un **icono de la ranura** propio en una burbuja apagada. Pista de mejora en chapita y encantamiento en letra más grande (11), los avisos (sin encantar, hueco vacío) en píldora roja oscura con letra blanca, encantamiento con estrella dorada, gemas al lado, BiS con aro dorado. Las pestañas (Gear, Sets, Titles, Currency, Rep, Alts, Codex, Items, Blizz) van abajo a todo el ancho con su glifo, y las demás páginas se agrandan para llenar la ventana. Inspect (inspeccionar) conserva su tamaño y muestra los iconos igual.
  - **Grupo y banda en ALEGRE** (en la 1.10.0, diseño ANTERIOR): Party sin caja, con el retrato redondo grande (aro del color de la clase) y encima de la barra una **burbuja del rol** (tanque: escudo azul · sanador: cruz verde · daño: espadas cruzadas naranjas, arte propio), el nombre en blanco con contorno y la corona dorada del líder; el nivel va sobre el borde de abajo del retrato (gris si es el tuyo, dorado si no). La vida va en cápsula con un **degradado vivo del color de la clase** y el % dentro (o Muerto / Desconectado), el recurso fino debajo y los disipables a la izquierda del retrato. El retrato es una pieza más del diseñador de Party (mostrar u ocultar, tamaño y posición). En todos los estilos, ANCHO PODER GRUPO y ANCHO PODER BANDA (HUB, en %) acortan la barra de recurso. Raid / Big raid usan la misma piel en fichas redondeadas: la vida llena la ficha con el degradado, burbuja y nombre arriba, nivel abajo a la izquierda, % abajo a la derecha y el borde de la ficha se pinta al ser tu objetivo. Texturas: `tools/gen_alegre_roles.py`.
  - **ESTELAR** *(congelado)*: paleta **NAVY** (azul marino con contornos cian) y acento **ÁMBAR**, esquinas arriba-izquierda y abajo-derecha cortadas en diagonal, una luz cian tenue arriba de los paneles, botones que se encienden en cian al pasar el ratón, retratos redondos con aro cian, vida **ROJA**, letra **Rajdhani** y minimapa cuadrado como el resto. **ESTELAR v2** en Player/Target: bandeja redondeada con borde cian y dos barras en píldora (vida y recurso), la experiencia en una banda fina debajo, el nivel en una caja junto al retrato y el nombre en cian al otro extremo; el retrato va en un dial con bisel dentado por fuera (Player a la izquierda, Target a la derecha) y élite, raro y jefe suman un medallón con el dragón del juego. En Target los PNJ de rango llevan un aro metálico por fuera del retrato: **élite y jefes en oro**, **raros en plata**, **raros élite en plata con filo y sello de oro** (UNIT FRAMES > dragón de rango NO lo quita). **Character en ESTELAR** cambia de forma: pestaña CHARACTER sobre el marco y arriba tres tarjetas (**STATS** con barras —secundarias en orden de prioridad, leech y avoidance; en Forever crit, dodge, parry, block, hit y armadura—; en el centro nombre, nivel · spec/raza · clase, título, set y «N piezas necesitan atención» con la lista al pasar el ratón; a la derecha **rating M+ · item level · gran cámara**, en Forever **honor · item level · durabilidad**), filas altas con el icono siempre a la izquierda (filete y degradado de la calidad, pista con sus pasos, encantamiento en cian o el aviso en rojo, ilvl grande), el modelo en un escenario con retícula y halo, y debajo **MYTHIC+ DUNGEONS** (en Forever la casilla A DISTANCIA y las dos profesiones con su barra). **EXTRAS** es un cajón aparte a la derecha que se pliega con su lengüeta: crestas (Forever: sesión con XP/h, para subir y descanso), mejoras pendientes, equipo completo con barra, gran cámara, M+, PvP, oro y durabilidad. Inspect (inspeccionar) usa la misma vista sin EXTRAS, con la especialización y las teclas en la tarjeta izquierda. **Sin códigos** (como ALEGRE; quedan solo en TÁCTICO): cada panel lleva una pestaña que sobresale del borde con su glifo cian de trazo fino y el nombre en ámbar (CONSOLE, DATA BAR, OBJECTIVES, MINIMAP…), también en MOVE UI, HUB y los avisos. Teclas de la consola con esquinas cortadas, filo cian, brillo interior e iconos propios angulares en blanco (más claras al pasar el ratón, ámbar al pulsar, grises si aún no hacen nada) y el nombre debajo; Data bar sin LED, con la altura (40) y la letra de ALEGRE: una franja del color de cada dato, la etiqueta en palabras (FRIENDS, GUILD, GOLD…) y el valor en blanco (rojo si hay alerta); las profesiones con el nombre grande al lado del icono, el nivel en cian (verde al máximo) sobre una barra corta, y al pasar el ratón nuestro desplegable en vez del tooltip de Blizzard. Ammo como en ALEGRE (210×80, cantidad a 22, nombre legible y la barra abajo con filete cian, sin LED). Botones de acción (BANK A/B y barras EX) con el icono de esquinas cortadas, filo cian, brillo cian al pasar el ratón, ámbar al pulsar o si está activo y la tecla asignada en cian claro; las ranuras vacías, oscuras con esquinas cortadas. En Console la ranura MENU lleva el mismo marco que las demás teclas y la tira de abajo va con cada valor de su color. Controles como en el tablero: deslizadores con flechas ◀ ▶ (un paso), carril con filete cian y tirador en pentágono (en ámbar mientras se arrastra); los SÍ/NO son casillas con esquinas cortadas (encendida, rellena de ámbar); las pestañas de Character con esquina cortada y filete arriba, la elegida en ámbar y las demás en cian; tooltip con el título en ámbar (salvo objetos, clase y reacción, que guardan su color), los rótulos en cian apagado y la barra de vida con filete cian. **BRILLO DEL MARCO** (HUB > STYLE, apagado de serie): halo cian quieto alrededor de los paneles.
  - **ZEN** (MINIMAL, 2026-12-19): paleta **SLATE** (pizarra casi negra) y acento **CIAN**, letra **Barlow**, barras planas y vida por **CLASE**. Todo el texto en blanco con borde negro. Los paneles del HUD van **sin fondo ni marco** (su nombre solo sale con MOVE UI); botín, tiradas, avisos, cola, campamento y los medidores guardan un velo negro para leerse. Player y Target juntos en el centro: el nombre (tal cual, sin mayúsculas) y el nivel fuera de la barra, la vida en número y porcentaje, barras finas de vida (6) y recurso (3) con el recurso debajo (de serie, el poder y el recurso de clase de Player van con Cooldowns: ver Cooldowns › RECURSOS; Target también con la clase o el tipo de criatura; Player no repite tu clase). Entre los dos un **círculo** de 140 px (v2, 2026-12-20) donde cada dato tiene su sitio: el aro exterior es tu lanzamiento (ámbar al lanzar, verde azulado al canalizar; blanco tenue el GCD); por dentro, el **aro de amenaza** sobre tu objetivo (lleno = le quitas el aggro; celeste seguro, amarillo sobre 70 %, naranja desde el aviso con **¡BAJA AMENAZA!** y halo naranja, rojo con **TE ATACA** si tienes el aggro sin ser tanque, verde si tanqueas); una **línea lila** con la amenaza de tu mascota; y el aro interior con el lanzamiento del objetivo enemigo (naranja, gris si no se puede cortar; **¡CORTAR!** si sí). En el centro tu **% de amenaza** en grande (o **TANQUE** / **AGGRO**), arriba la **vida del objetivo** y abajo el reloj de combate; debajo del aro, **quién tiene el aggro y tu margen** (si tanqueas, quién viene segundo). A la izquierda, cuántos **enemigos te están pegando**, y a la derecha la **vida de tu mascota** con su nombre. Al lanzar, el icono del hechizo dentro (redondo y limpio: sin el marco que traen pintado los iconos del juego ni aro alrededor) y el tiempo que queda abajo. Dentro del disco todo va en una columna: rótulo arriba (vida del objetivo o VELOCIDAD), icono al centro y el valor abajo; todos los iconos son de la misma familia de línea. Sin lanzar enseña el **icono de tu clase** (o el de tu spec), sin nombre debajo, **DESCANSANDO** con una casa en zona de descanso, **¡TIENES CORREO!** con una carta cuando hay correo nuevo (fuera de combate, hasta abrir el buzón; manda sobre descansar; ficha AVISO DE CORREO en el diseñador), espadas en combate sin amenaza que mostrar (solo y sin mascota no hay), la velocidad montado (velocímetro, **VELOCIDAD** arriba y el % abajo) y las cargas de vigor (**VIGOR n / m**), **VIDA BAJA** con un latido rojo por debajo del 35 % e **INTERRUMPIDO** en gris al cortarte. Encima, en puntos, el recurso de clase (combo, runas, poder sagrado…) si eliges **CÍRCULO** en Cooldowns › RECURSOS (de serie va con las filas de Cooldowns). En Forever la amenaza se lee exacta; en Retail se muestra lo que el juego deje leer (como mínimo el estado). **En POP** (2026-12-22) el mismo círculo con el diseño **ANILLO**: carril grueso y oscuro, disco grande del color de pantalla, el lanzamiento en el color de acento y, al lanzar, el tiempo grande en el centro con el nombre del hechizo debajo, dentro del disco (sin icono); lo demás funciona igual. **Diseñador propio en HUB > CIRCLE** (página aparte tras UNIT FRAMES, en ZEN y en POP): fichas por zona para encender o apagar cada una, vista previa con seis momentos de muestra (seguro, casi aggro, aggro, tanque, mascota, lanzando), **TAMAÑO DEL ARO** (100-200, al momento; la separación Player ↔ Target mínima es el tamaño + 100), **AVISO DE AMENAZA** (70-100 %), sonido del aviso, **SOY TANQUE** (AUTO / SÍ / NO), **ICONO EN REPOSO** (CLASE / SPEC / NADA), **TAMAÑO DEL ICONO** (50-150 %) y **ESTILO DEL ICONO** solo para el círculo (COMO STYLE o cualquiera de los paquetes de ICONOS DE CLASE, JiberishIcons incluidos; un momento REPOSO en la vista previa para verlo) y, en Forever, **MANTENER Threat** (en ZEN y POP Threat queda oculto porque la amenaza va en el círculo). Consola con solo los glifos blancos (cian al pasar el ratón), Data bar sin rótulo, LED ni separadores, más alta (42), profesiones más largas (236) con iconos de línea y toda la letra pareja (15, sin achicar: la celda se ensancha si el valor no cabe) y el micromenú algo más grande, la ranura MENU sin fondo, chat sin caja (solo un velo bajo la línea de escribir), botones de acción sin relieve y miembros de grupo sin caja con el nombre tal cual. Consumables (consumibles) sin fondo, con su etiqueta en blanco y ranuras oscuras. **Botones propios de MINIMAL** (barras 1 y 2, EX, posturas, mascota): sin panel ni cabecera, iconos con esquinas redondeadas sobre un filo negro, velo blanco suave al pasar el ratón, más oscuros al pulsar, filo del acento si están activos, la tecla arriba a la derecha (el punto de alcance ● de los botones sin tecla no se dibuja: ninguna letra del addon lo tiene) y la reutilización también redondeada; las ranuras vacías, oscuras y redondeadas. Meter y Healing van siempre del mismo tamaño (la escala de MOVE UI está enlazada). Breath (respiración, fatiga, fingir muerte) sin caja: icono redondeado con filo negro, nombre y tiempo en blanco con borde y una barra fina con filo negro (cian, ámbar o gris; ámbar y rojo cuando queda poco). Jefes (Boss frames) sin caja: nombre y porcentaje con borde sobre una barra fina; las barras de lanzamiento sin caja, con el icono y la barra con filo negro. (En ESTELAR los jefes van sin LED ni código, nombre en cian y porcentaje en ámbar.) **Character en MINIMAL** (2026-12-20): 1200 de ancho, un solo velo negro sin marcos, bordes ni separadores. Arriba el nombre grande en blanco con «nivel · clase · spec · hermandad» y las pestañas de texto (Equipo, Conjuntos, Títulos, Monedas, Reputación, Alts, Codex, Objetos, Blizzard) con raya cian bajo la elegida. El equipo en dos columnas de 9 filas sin caja, espejadas hacia el modelo: icono de 44 redondeado con el filo y un tinte del color de la calidad, nombre en blanco, pista de mejora con seis segmentos cian y las gemas en puntos (hueco vacío = aro naranja), y la tercera línea con el encantamiento en gris o el aviso en naranja (sin encantar, hueco vacío); el nivel grande del lado del modelo con **BIS** o **CONJUNTO** en cian encima. Al pasar el ratón la fila se aclara apenas. El modelo va sobre el velo, sin fondo: arriba a la izquierda el nivel de objeto en cian grande con «nivel de objeto» y, en verde, el que tendrías con tus bolsas; arriba a la derecha «Conjunto 4 / 5» con una píldora por pieza; abajo los avisos juntos en una píldora naranja (clic = las piezas afectadas se encienden, lista completa al pasar el ratón) y la cámara en botones redondos (girar, vista inicial, alejar, acercar). Debajo del equipo, cinco estadísticas (número grande y barra fina) y la prioridad de ClassCodex con Auto · M+ · Bandas · JcJ como pestañas de texto. Pie: puntuación M+ con las llaves en chapitas, JcJ 2v2 / 3v3 / Solo y durabilidad (Forever: encantamientos, gemas, durabilidad, munición, puntos de talento y honor) y a la derecha los accesos en botones redondos con su nombre. Las demás pestañas se agrandan para llenar la ventana; Inspect (inspeccionar) usa las mismas filas, modelo y pie. La letra es un 15 % más grande que en los demás estilos. **Al entrar en MINIMAL todo se coloca según el estándar del estilo** (distribución **MINIMAL**, también en MOVE UI › DISTRIBUCIÓN; Ctrl+Z la deshace), sacado de la interfaz armada a mano: **sin Console** (diseño **SIN Console**, el de serie de MINIMAL desde 2026-12-22: la consola no se ve, el minimapa con APPS dentro va en su propio soporte Minimap · MINIMAPA que se mueve en MOVE, y al pasar a él cada barra y el minimapa se quedan justo donde estaban; en MINIMAL es para siempre: HUB › BARS no enseña los diseños de Console —los demás estilos los conservan— y solo quedan las secciones **MINIMAPA** (TAMAÑO de 120 a 400, en vivo) e Data bar · EDIT MODE; en Forever tampoco va Class, el panel de clase: las barras lo sustituyen y MODULES lo vuelve a encender), barras 1 y 2 en una fila de 12 (botones de 35, espacio 1) abajo al centro, minimapa de 264 arriba a la derecha, Player · círculo (150) · Target sueltos encima con las filas de Cooldowns sueltas sobre el círculo (220 de ancho, separación 250, escala 1.25); estándar renovado el 2026-12-22 con la interfaz del usuario, grupo a la izquierda (152 × 40, escala 1.25), consumibles en 4 columnas, campamento, botín y Meter / Healing (290 de ancho, filas de 25, escala 1.3) a la derecha. Los tamaños se escriben la primera vez que entras en MINIMAL y las posiciones se adaptan a tu resolución y escala (pegadas a su borde o relativas al centro). Después cada uno lo ajusta a su gusto.
- Paletas oscuras: **SLATE** (ZEN), **INDIGO** (POP), **GUNMETAL**, **CARBON**, **GRAPHITE**, **DARK**, **MONO** (y **NAVY**, la de ESTELAR).
- Acento: **cian** (ZEN), **violeta** (POP), naranja, rojo, amarillo, verde, azul, morado, cobre o ámbar.
- Fuentes de licencia abierta (OFL) a elegir en STYLE o en los diseñadores: **Barlow** (ZEN), **Nunito** (POP), **Chakra Petch** (la de TÁCTICO), **Rajdhani**, **Fira Sans Condensed**, **Archivo Narrow**, **Open Sans Condensed**, **Fira Mono**, **Oswald**, **Barlow Condensed**, **Saira Condensed** y **Share Tech Mono**; escala de fuente y de toda la UI. Doce texturas de barra propias (plana, suave, bisel, cepillado, líneas, grano, carbono, rayas, relieve, puntos, escáner, segmentos) que cambian al momento.
- **Iconos de clase** (HUB > STYLE > ICONOS DE CLASE, 2026-12-20): un solo estilo para todos los iconos de clase de Ensō (rombo de Player/Target, vista previa del grupo, placas, avisos de amigos y medidor), en vivo y con siete clases de muestra por estilo. **De cada panel** (el de siempre en cada sitio), Blizzard cuadrados, círculos, hechizos y emblemas. Si tienes **JiberishIcons** instalado aparecen también todos sus estilos (Fabled, Realm, Pixels, Regalia, Myth… y el de especializaciones) con el nombre de su artista: se leen en vivo desde ese addon a través de su API, sin copiar ni incluir su arte. Otros paquetes se pueden sumar con `HUI:RegisterIconPack`.
- Texturas de barra propias: soft, bevel, brushed, lines, grain.
- **ANIMACIONES** (HUB › STYLE › ANIMACIONES, solo **ZEN** y **POP**): tema «agua y tinta», movimiento de agua y de pincel, sin brillos. Cada estilo guarda lo suyo, todo viene encendido y todo se puede apagar; se aplica al momento.
  - **ANIMACIONES**: interruptor general (apagado no corre nada).
  - Efectos, cada uno por separado: **VIDA QUE FLUYE** (vida, poder, experiencia y profesiones), **RASTRO DE DAÑO**, **PINCELADA DEL CÍRCULO**, **PUNTA DE PINCEL**, **FUNDIDOS**, **GOTAS DE RECURSO**, **ONDA AL PULSAR**, **TINTA EN LAS REUTILIZACIONES** y **TRAZO EN LOS PROCS**.
  - **INTENSIDAD**: deslizador de 1 (suave) a 5 (marcada), **3** de serie.
  - **VELOCIDAD**: **LENTA** (de serie) / NORMAL.

### Marcos de unidad

| Panel | Qué es |
|---|---|
| **Player / Target** | Jugador y objetivo. **Cada uno se mueve por su cuenta** en MOVE UI (2026-12-22), igual que el círculo central: escala, opacidad y posición propias; la primera vez quedan donde estaban, las distribuciones los vuelven a juntar y SEPARACIÓN los abre desde su punto medio; `/enso uf juntar` los devuelve a su sitio y `/enso uf` dice dónde está cada uno. Estilo **ROMBO** (retrato o icono de clase en rombo, vida y recurso en cuña con degradado) o **TACTICAL**. Línea de conexión entre ambos, vida en número o porcentaje, sanación entrante y absorciones, recurso de clase (combos, runas, esencia…), experiencia, auras y barra de lanzamiento propias. **Diseñador** en HUB > UNIT FRAMES (pestañas Player · Target · GRUPO Y BANDA · TOT · MASCOTA · FOCO · JEFES · LANZAMIENTO · AJUSTES; cada diseñador lleva debajo el TAMAÑO del marco elegido; en AJUSTES la vista previa queda fija a la derecha). La **letra** de la interfaz se cambia en vivo. **Forma del retrato**: rombo, círculo, cuadrado, chaflán, hexágono, escudo o cuña, una para todos o una por marco: vista previa con la piel real, pulsa una pieza (retrato, nombre, nivel, texto de vida, poder, experiencia, combate, auras, recurso de clase, buffs) para mostrarla u ocultarla (lo apagado tampoco se ve en la vista previa), cambiarle el tamaño o moverla (el rombo, los textos, la etiqueta de nivel, el aviso de combate y los buffs también se arrastran con el ratón). **BUFFS y DEBUFFS en Player y Target**: piezas aparte, cada una con su posición (arriba, abajo, a un lado o dentro), tamaño, desplazamiento, tiempo, **POR FILA** (1-20), **FILAS** (1-5) y hacia dónde **CRECEN** (izquierda/derecha; hacia fuera o hacia el marco). En Player tus buffs sustituyen a Buffs (clic derecho = cancelar) y los debuffs están apagados de serie (al encenderlos se esconden los debuffs de Blizzard de arriba a la derecha; en Retail las auras privadas de jefe salen en dos huecos junto al bloque, y en Forever, en combate, se ve el marco de Blizzard en el sitio del bloque porque el juego no deja leer las auras); en Target, en enemigos, solo tus debuffs si quieres. La vista previa los coloca igual que en el juego (donde el cliente no deja crecer hacia arriba, se reserva el alto de todas las filas: con 1 fila quedan pegados al marco). **Diseñador de lanzamiento** (Player, Target y Focus, en su propia pestaña; no aparece en la vista previa de Player/Target): icono, hechizo, tiempo, escudo y barra se muestran, cambian de tamaño y se mueven. **Apariencia por marco**: en cada diseñador, la letra y la textura de barras se eligen solo para ese marco (Player, Target, cada lanzamiento, grupo, banda, ToT...); COMO STYLE sigue a la de toda la interfaz. |
| Blasón y dragón | En estilo ROMBO, **blasón de clase** alrededor del rombo de los jugadores y **dragón de rango** para PNJ raros (plata), élite (oro), raros élite (plata → oro) y jefes (rojo, 3 cuernos), con o sin ala. |
| Élite / raro / jefe | En Target, el **dragón de élite del juego** (el de las placas de Blizzard) en la esquina del retrato: dorado para élite y jefe (más grande), plateado para raro élite y estrella plateada para raro. Se mueve, se agranda o se oculta en el diseñador de Target (pieza ÉLITE). El borde del marco toma el color de la clasificación. |
| **Focus** | Foco. |
| ToT / PET | Objetivo del objetivo y mascota (con su felicidad en Forever). Con los jefes (Boss frames) y el foco, en el diseñador **OTROS MARCOS** de HUB > UNIT FRAMES. |
| **Party** | Grupo con dos diseños por estilo. **ZEN:** LÍNEA (sin caja, barra fina bajo el nombre) o LIENZO (la casilla entera es la vida). **POP:** PANEL (un panel oscuro con filas) o CÁPSULA (círculo y cápsula). ANTERIOR deja los de la 1.9.1, con lo que tuvieras movido. Tu objetivo lleva borde blanco y lo que puedes disipar tiñe el marco. **Diseñador** en HUB > UNIT FRAMES > GRUPO Y BANDA: el DISEÑO, y nombre, nivel, rol, líder, estado, porcentaje, cifra de vida, vida, recurso, disipables y buffs (apagados de serie; posición, tiempo y solo los tuyos) se muestran u ocultan, cambian de tamaño y se arrastran. La vista previa muestra a los 5 del grupo para ver la SEPARACIÓN GRUPO (el primero es el que se edita). |
| **Raid / Big raid** | Banda hasta 20 y de 21 a 40, con plantillas seguras de Blizzard. Cada una elige su DISEÑO, los mismos que Party, en el mismo diseñador. En los nuevos, cada columna es un grupo de verdad con su número y el recurso sale solo en los sanadores (se puede cambiar). SEPARACIÓN MIEMBROS y SEPARACIÓN GRUPOS (por RD) juntan o separan las filas y las columnas. |
| Placas de nombre | Placas propias, ya diseñadas para tu estilo. **ZEN:** barra fina con nivel, nombre y porcentaje encima. **POP:** barra redondeada con el porcentaje dentro y el nivel en un círculo. El borde y el dragón dicen el rango (dorado élite, plateado raro élite y raro, rojo jefe) y tu objetivo lleva borde blanco. Muestran el lanzamiento (naranja si lo puedes cortar, gris con rayas y escudo si no) y a quién va, tus debuffs, los beneficios que puedes quitar, el control de masas aparte, la marca de banda, el `!` de misión con su avance y los colores de amenaza en grupo. Los aliados salen solo con nombre y hermandad. En una instalación nueva vienen encendidas; si ya usabas Ensō, te lo pregunta una vez. Con otro addon de placas activo (MF Nameplates, Plater, Platynator…) no se encienden. **HUB > NAMEPLATES** tiene **AJUSTES RÁPIDOS** (tamaño, texto de vida, debuffs, aliados y apilar) y un **DISEÑADOR** para cambiar cada pieza por tipo de unidad, arrastrándola en la vista previa, con copiar, deshacer y restablecer. Las placas de aliados en mazmorras y bandas son siempre las del juego. **Prioridad por color:** lanzadores, jefes y tenientes con su color en mazmorras y bandas (o siempre, o nunca). **Aviso de corte:** la barra de vida se tiñe con lo que se puede cortar, y con otro color si el juego lo marca como importante. |
| Barras de lanzamiento | Propias para Player y Target, con el icono del hechizo en rombo y aviso de interrupción. |

> En **ZEN** y **POP**, el poder y el recurso de clase de Player van de serie con las filas de Cooldowns. Para devolverlos a Player: **HUB › Cooldowns › RECURSOS** › PODER y RECURSO DE CLASE = PLAYER.

### Acción y combate

| Panel | Qué es |
|---|---|
| **Console** | *(No sale en ZEN ni en POP: allí las barras 1 y 2 van sueltas — en POP con su etiqueta **Bar 1** / **Bar 2** y fondo, como Console — y la tecla APPS va en el minimapa.)* Consola central: barras de acción (los botones reales de Blizzard), páginas, accesos de montura, mapa y bolsas (la piedra de hogar pasó a Data bar). Los rótulos BANK A / BANK B solo salen en TÁCTICO; en los diseños A / B los bancos van pegados a la fila de teclas (el espacio libre queda arriba) y de serie solo queda la tecla **APPS**, metida en la esquina inferior izquierda del minimapa (pequeña, sobre un círculo oscuro; el botón de la expansión pasa a la derecha). Su panel de accesos (Apps) es una cuadrícula de iconos (hasta 6 por fila) con el nombre del addon al pasar el ratón, y se abre hacia abajo si el minimapa está arriba (lo demás está en el micromenú de Data bar; HUB > BARS > TECLAS DE Console = TODAS las devuelve). La experiencia ya no va aquí: el nivel y el % están en la celda **XP** de Data bar, y al pasar el ratón salen XP, descanso, XP/hora, tiempo para subir, tiempo en este nivel, sesión y muertes para subir (la celda no sale al nivel máximo). La tecla de cada botón va abreviada (M4, S1, Ins…) y su letra, como la de las cargas, crece con el TAMAÑO DE BOTÓN. |
| **MOUNT de Console** | En **HUB › MOUNTS** marcas tus monturas en tres pestañas, **TERRESTRES**, **VOLADORAS** y **ACUÁTICAS** (con buscador y «marcar las favoritas»); al hacer clic en una se abre **Mount** al lado con su modelo 3D para reconocerla. El botón MOUNT elige al azar una acuática si nadas, una voladora donde se puede volar y una terrestre en el resto; si un tipo está vacío usa otro, y sin ninguna marcada, tus favoritas de Blizzard. Chamán y druida siguen usando su forma donde no se puede montar. |
| **Diseños de Console** | **CLÁSICO**, **A · COMPACTA**, **B · GRANDE** (en A y B el minimapa entra en la consola; en B las teclas van pegadas a los bancos) y **ALAS** (solo las teclas, más grandes (44) y con su nombre legible, en una fila y la tira de XP; las barras 1 y 2 van a sus paneles y el minimapa a su sitio). Al cambiar de diseño el resto de paneles se reordena solo: cada diseño recuerda sus posiciones y la primera vez aplica tu distribución (o **SOLO SUBIR**: tus posiciones, desplazando lo que hay encima de la consola). Un Ctrl+Z lo deshace. |
| **Layouts «Enso» (Edit Mode)** | Un diseño de cuenta del Edit Mode por cada diseño de Console (**Enso Clasico**, **Enso A**, **Enso B**); al cambiar de diseño se activa el suyo. Colocan lo que sigue siendo de Blizzard junto a tus paneles: Cooldown Manager entre Player y Target, barra de encuentro, seguimiento de misiones (Objectives: bajo el minimapa en CLÁSICO, bajo los debuffs en A/B), debuffs bajo los buffs, chat encima de Data bar, talking head y asiento de vehículo; barras 1-8 a 12 iconos. Lo que muevas a mano en el Edit Mode se respeta; **VOLVER A MI LAYOUT** reactiva el tuyo. |
| **Data bar abajo** | La barra de datos va pegada al borde inferior, de lado a lado: a la izquierda tus profesiones, rendimiento, amigos, hermandad y oro; la hora en el centro (si la izquierda llega hasta ahí, se corre a la derecha sin montarse); a la derecha nivel de objeto, durabilidad, volumen, hogar y el micromenú (especialización y posición, apagadas de serie). Todo lo de abajo se apoya encima y arriba queda despejado. HUB › BARS › Data bar permite volver a dejarla arriba. |
| **Quickdraw** | *Quickdraw*: anillo de acciones con una tecla (mantén, apunta a un rombo, suelta). |
| **CLICK CAST** | Hechizos, macros o acciones asignados a botones del ratón o teclas sobre los marcos. |
| **Cooldowns** | Gestor de reutilizaciones (2026-12-22): viste el de Blizzard (qué hechizos van en cada fila lo sigue decidiendo su gestor) con la piel del estilo: MINIMAL iconos redondeados sobre filo negro, TÁCTICO cuadrados con borde, ALEGRE «caramelo», ESTELAR esquinas cortadas; el proc es un filo del color del estilo, sin brillo; barrido de la reutilización con la misma forma. Coloca él mismo las filas **EN EL CÍRCULO** (con el círculo central de ZEN o POP los buffs seguidos encima y debajo las utilidades y luego las esenciales; sin círculo, bajo Player/Target con los buffs encima) o **SUELTAS** (MOVE UI), cada fila por su cuenta; arrastrar una fila en MOVE UI la suelta y las que se apoyan en ella la siguen. Página propia **HUB › Cooldowns**: vista previa con tus hechizos (cada franja dice si la fila va en el círculo o suelta, en rojo si Blizzard la oculta) y la fila elegida en tres bloques: **DÓNDE VA** (Cooldowns LA COLOCA, **SITIO** en el círculo o suelta, **DIRECCIÓN** horizontal o vertical, CRECE DESDE), **ICONOS** (TAMAÑO, SEPARACIÓN, POR FILA, LETRA DEL TIEMPO, **LETRA DE CARGAS**, **FORMA** como el estilo, cuadrada o redonda, al recargar) y **CUÁNDO SE VE** (MOSTRAR siempre / en combate / con enemigo, **FUERA DE COMBATE** con opacidad de 0 a 100 %, FUERA DE ALCANCE y SIN RECURSO, TIEMPO), más **COPIAR ESTA FILA A LAS DEMÁS**. Arriba un aviso en rojo si el gestor está apagado o el Modo edición oculta la fila. Debajo, **TODAS AL CÍRCULO**, ESTILO y RESTABLECER; el gestor de Blizzard se enciende y se abre desde ahí. Las barras seguidas solo se visten (las coloca el Modo edición). Funciona en Retail y en Forever. |
| **Meter** | Medidor de daño propio sobre la API de Blizzard (Retail). En HUB › UTILITIES: tamaño, ancho, alto de fila, número de filas, letra y su tamaño, textura de barras, iconos y vista de prueba. **Healing** es una segunda ventana con la **sanación** al lado (la primera vez a la izquierda de Meter; se mueve sola con MOVE UI y elige su propio tipo y segmento); se quita con **SANACIÓN AL LADO** en las mismas opciones. |
| **Combat text** | Texto de combate propio: daño y curas recibidas, evitados, entrar y salir de combate. |
| **Combat timer / Extra 1** | Temporizador de combate; habilidad de zona y botón extra. |
| **Raid CDs** | Resurrecciones en combate y Ansia de sangre en banda (Retail). |
| **Mythic+** | Temporizador de Mítica+ con cofres y enemigos (Retail). En una llave oculta el seguimiento de objetivos de Blizzard (lo repite) y lo devuelve al salir. |
| **Vigor** | Vigor del vuelo dinámico (Retail). |
| **Threat · Swing · Aspect · Ammo** | Amenaza (en ZEN y POP va en el círculo central y Threat queda oculto salvo MANTENER Threat), golpe y disparo automático, aspecto o forma y venenos, y munición (Forever; un arma arrojadiza de una sola pieza muestra su durabilidad, sin avisos; en ZEN sin caja: icono redondo con aro, número grande en blanco con borde y barra fina del color del estado). |
| **Breath** | Respiración, fatiga y fingir muerte. Un diseño por estilo; ámbar y rojo cuando queda poco. Tamaño en UTILIDADES. |

#### Cooldowns › RECURSOS (ZEN y POP)

De serie, **PODER** y **RECURSO DE CLASE** van junto a las filas de Cooldowns. En **HUB › Cooldowns › RECURSOS**:

- **PODER**: COOLDOWNS / PLAYER / SUELTA (se mueve en MOVE UI como «Poder»).
- **RECURSO DE CLASE**: COOLDOWNS / CÍRCULO / PLAYER (los puntos del círculo solo salen con CÍRCULO y el círculo central activado).
- **POSICIÓN** ENCIMA / DEBAJO de las filas (con las filas sueltas, como en el estándar de ZEN, de serie DEBAJO; ENCIMA se apoya en la fila suelta y la sigue) · **TEXTO** NÚMERO / % / NADA · **ANCHO** COMO LAS FILAS (con esenciales en VERTICAL, el propio) / PROPIO · **ALTO DEL PODER** y **ALTO DEL RECURSO DE CLASE**.
- **CUÁNDO SE VE** (siempre, en combate o con enemigo) y **FUERA DE COMBATE** (opacidad), como las filas.
- Si el gestor de reutilizaciones de Blizzard está apagado o oculto, o Cooldowns está desactivado en MODULES, lo que iba en COOLDOWNS vuelve a Player.

### Objetos y personaje

| Panel | Qué es |
|---|---|
| **Inventory** | Bolsa propia: todas las bolsas en una ventana, búsqueda, ordenar y objetos nuevos. **Barra lateral de categorías** (Todo, Fijados, Recientes, Equipo, Munición, Consumibles, Profesiones, Comercio, Misión, Otros, Basura, Reactivos) con su recuento: clic filtra, clic derecho renombra, oculta (va a Otros) o sube/baja. Tres **vistas** (botón de la cabecera): **COMPACTA** (bloques por categoría empaquetados en bandas), **CUADRÍCULA** (secciones con huecos LIBRES) y **LISTA** (filas con icono, nombre, nivel, tipo, cantidad y precio; clic en una columna ordena, clic derecho elige columnas). **Modos** en la cabecera: fijar (Fijados arriba), proteger (candado: no se vende, no se borra y no se puede soltar en vendedor, correo, comercio, subasta o desguace), basura (monedas: se vende con lo gris) y **acciones rápidas** (abrir, forzar cajas, desencantar, prospectar o moler; botón seguro, solo fuera de combate). **MANTENER ORDEN AL SACAR** deja los huecos hasta cerrar la bolsa. Pie: bolsas equipadas, libres / total, monedas marcadas para la mochila, valor de la basura con VENDER BASURA, REPARAR en el vendedor y el oro. **PERSONALIZAR** (engranaje): categorías (mostrar, orden), vista, columnas, tamaño de casilla y vender basura al abrir el vendedor. En MINIMAL las casillas van redondeadas con el aro de la calidad. Categorías: equipo por ranura, consumibles por tipo, una sección por cada profesión tuya (mena a Minería, barras a Herrería), RECETAS, MISIÓN solo para objetos de misión reales. El banco usa las mismas categorías. |
| **Bank** | Banco propio del personaje y de banda. |
| **Character / Inspect** | Panel de personaje e inspección: nivel de objeto, conjunto de tier, prioridad de estadísticas, conjuntos, títulos, monedas, reputación y alts. Con el addon *ClassCodex* instalado, añade la pestaña **CODEX** (guía de clase, talentos, equipo). |
| **Alt items** | Qué lleva cada personaje (bolsas, banco, equipado, correo, banda), en el tooltip y con `/enso buscar`. |
| **Marks** | Marcas de objetivo para tanques: calavera, cruz, cuadrado, luna, triángulo, rombo, círculo y estrella con un clic (clic derecho: marca de suelo del mismo color) y CLR para quitarlas. Funciona en combate y solo aparece en grupo o dentro de mazmorras y bandas. La marca se ve sobre el retrato de Player, Target, ToT, mascota, foco, jefes y grupo, y arriba de cada miembro de banda. |
| **Consumables · Reminders** | Consumibles y recordatorios de bufos y consumibles; Reminders solo aparece en mazmorras (también M+) y bandas. Piedras de afilar, contrapesos, aceites y venenos (en Forever también los que el juego clasifica como objetos comerciables): al arma con un clic (clic = mano principal, clic derecho = secundaria) o abriendo Character con las piezas válidas marcadas («APLICAR AQUÍ»; HUB > CONSUMABLES > APLICAR A UNA PIEZA). |
| **Loot · Group loot · Loot log** | Ventana de botín, tiradas de grupo (tamaño y prueba en HUB › UTILITIES) y registro de botín con oro por hora. |
| Vendedor | Vendedor ancho (20 objetos por página), compra en cantidad con Alt + clic y objetos ya conocidos en verde (**Known**). |
| **Profesiones (en Data bar)** | Las dos principales con su barra de progreso (sin nada al pasar el ratón); clic en la flecha despliega las secundarias (cocina, pesca, arqueología). Clic: abrir la profesión (pesca: pescar); clic derecho: su segunda habilidad. Sin Data bar vuelven al panel Professions. Habilidad necesaria en los nodos de recolección (Forever). |
| **Taller** | Profesiones con una sola tecla: desencantar en cadena, moler y prospectar por montones (Retail), cola de recetas con sus materiales y avisos. Lo protegido, lo fijado y lo de un conjunto nunca entra en la lista, y se cierra solo en combate. `/enso taller`, con `desencantar`, `moler`, `cola` o `avisos` para ir directo a una pestaña. |
| **Mount** | Monturas de utilidad (subasta y vendedor) a un clic. Solo en Retail (en Forever no existen esas monturas). |
| **Mejoras en la subasta** | Solo en Forever: pestaña en la casa de subastas, que se abre y escanea sola al llegar (sin la espera de 15 min; se puede apagar), con las piezas que mejoran a tu personaje, su costo neto y si caben en tu oro (apartando entrenador y montura), línea en el tooltip y columna en la búsqueda. Clic en una pieza: la abre en la vista de compra de Blizzard, donde confirmas tú. Nunca compra sola. `/enso mejoras`; ajustes en HUB › UPGRADES. |

### Navegación y mundo

| Panel | Qué es |
|---|---|
| **Data bar** | Barra de datos: hora, FPS y latencia, amigos y hermandad (clic seguro: abre su ventana), oro (en Retail la celda se llama **CURRENCY**: enseña tu oro y, al pasar el ratón, el oro de todos tus personajes, las crestas y las demás monedas de la temporada; ya no hay celda de emblemas aparte), **XP** (nivel y % con una barrita de progreso y el descanso detrás, con todo el detalle al pasar el ratón; solo mientras subes de nivel), emblemas, nivel de objeto, durabilidad, volumen, especialización y posición (estas dos apagadas de serie: se encienden en el diseñador) y **HOGAR** (la piedra de hogar, antes en Console: sin rótulo, el nombre de tu hogar hace de etiqueta y, en reutilización, el tiempo en ámbar en una segunda línea bajo el nombre —en ZEN al lado, la celda se ensancha—; clic = usarla, al azar o la fijada; clic derecho = piedras y teletransportes), más las profesiones y el micromenú. En ALEGRE, ESTELAR y MINIMAL ya no lleva el rótulo «Data bar» (el nombre sale con MOVE UI). **Diseñador** en HUB > GENERAL > Data bar (v2, 2026-12-22): los tres carriles IZQUIERDA, CENTRO y DERECHA muestran cada celda con su icono y su valor actual, como en la barra; se arrastran para cambiar orden y lado, y se llevan a **OCULTAS** para quitarlas (o clic derecho); desde OCULTAS se arrastran de vuelta. Al pasar el ratón por una celda se marca en la barra real. Por celda: MOSTRAR, ICONO, RÓTULO, FORMATO (hora 24 H / 12 H / con segundos; rendimiento FPS + MS / FPS / MS; oro completo / solo oro), ANCHO, LADO y ANTES / DESPUÉS. La **BARRA**: posición, VISIBILIDAD (siempre / sin combate / al pasar el ratón), FONDO (0-100), LETRA (+/-), ALTO (al recargar) y **PLANTILLAS** (COMPLETA, ESENCIAL, MÍNIMA: solo cambian qué celdas se ven). |
| **Minimap** | Minimapa cuadrado con la zona y botón de aplicaciones. Recuerda el rastreo activo (Buscar minerales, Buscar hierbas…) y lo vuelve a encender tras /reload (Forever lo apaga al recargar). |
| **Menu** | Micromenú: dentro de Data bar cuando va abajo; en panel propio si Data bar va arriba. |
| **Chat** | Chat con aspecto propio, pestañas preparadas y avisos. **Letra** en HUB > CHAT > LETRA: fuente, tamaño, negrita, cursiva, contorno, sombra y espacio entre líneas, con una muestra. Susurro y hermandad avisan más: la pestaña se pinta del color del canal (rosa / verde) con el número de mensajes sin leer y late 3 veces, sonido propio para cada uno (con pausas para no molestar y la hermandad en silencio en combate), aviso emergente con el diseño de Friends online (susurro si no lo ves; hermandad siempre, solo si te nombran o nunca) y tu nombre marcado en el chat de hermandad. Opciones y pruebas en HUB > CHAT > AVISOS. Los demás canales siguen con el LED pequeño. |
| **Objectives** | Lista de misiones propia en **ZEN** (sin fondo, un círculo por misión en el mismo eje) y **POP** (un panel sobrio con medallón y barras finas). Arriba, en grande, la **misión destacada**: la última que avanzó, o la que fijes con un clic; un reflejo suave recorre su círculo. Debajo, las de tu zona con su objetivo, las de otras zonas más tenues y las listas para entregar con el lugar. **Clic** fija o suelta, **clic derecho** abre el menú (detalles, seguir en el mapa, compartir, dejar de seguir), **Mayús + clic** la enlaza en el chat o deja de seguirla, y un clic en la cabecera pliega la lista. Hasta tres botones con los objetos de misión, avisos de misión nueva o completada a distancia, cuenta atrás y rueda del ratón si no cabe. En **Ahora** sale lo que está pasando: las misiones con tiempo (aunque no las sigas o solo falte entregarlas; con menos de 10 minutos se destacan solas y el último va en rojo), los eventos de la zona y las misiones del mundo cerca de ti. Dentro de una mazmorra o un evento por etapas, la **etapa** ocupa el sitio de la destacada, con sus objetivos y su reloj. En combate deja solo la destacada, las de Ahora y las de tu zona. Las etapas con panel propio (profundidades, llaves…), los logros y las recetas siguen en el seguimiento de Blizzard, debajo, con el estilo de Ensō. Todo se ajusta en HUB > OBJECTIVES (`/enso objetivos`): tamaño, letra, contenido y **quién muestra las misiones** (Ensō, Blizzard con estilo Ensō o Blizzard sin tocar). Con Kaliel's Tracker, Questie, Sorha Quest Log o el de EllesmereUI activo, Ensō se aparta solo. TÁCTICO y ESTELAR siguen con el de Blizzard. |
| **Tooltips** | Tooltips con color de clase o reacción, hermandad y objetivo. Salen en su soporte fijo (movible); junto al cursor es opcional. Sobre un botón de las barras muestran su tecla asignada (se puede apagar). **TAMAÑO DEL TOOLTIP** en HUB > GENERAL (0.8-1.6, al momento). |
| **Buffs / Debuffs** | Los tuyos, en tu marco o en su propio panel (HUB > UNIT FRAMES > BUFFS Y DEBUFFS): sitio, tamaño, iconos por fila, filas, dirección y tiempo. Los debuffs pueden quedarse también en el marco del juego. |
| **Skins** | Ventanas de Blizzard con el aspecto de la UI (menú del juego, mapa y más). |
| **Auto quests** | Misiones automáticas: aceptar y entregar. Teclas para diálogos (ESPACIO acepta o continúa). |
| Escenas | Saltar las cinemáticas ya vistas y control de la cabeza parlante. |
| **Friends online** | Aviso de amigos conectados, con un diseño por estilo. Reemplaza el aviso de Blizzard de conexión y desconexión (vuelve al desactivarlo). Tamaño en UTILIDADES; se coloca en MOVE UI. |
| Subida de nivel | Aviso con las estadísticas ganadas. |

### Utilidades

| Panel | Qué es |
|---|---|
| **HUB** | Panel de configuración de todo el addon. |
| **Unlock mode** | Modo mover: rejilla, imán, deshacer, escala (crece desde el centro, sin desplazarse) y opacidad por panel, distribuciones y perfiles A / B / C. **Coordenadas** del panel elegido en una cajita pegada a él (encima, o debajo si no cabe): X (su centro desde el centro de la pantalla) e Y (su base desde abajo) se escriben; Enter aplica, Tab pasa a la otra, Esc deja como estaba (Ctrl+Z deshace). |
| **Pantalla de descanso** | Al quedarte ausente (no dentro de mazmorras ni bandas): tu personaje, la hora y lo pendiente. Se apaga en MODULES. |
| **Drawer** | *Drawer*: calendario y recordatorios, temporizador, volumen, CPU y memoria. |
| **Arcade** | Minijuegos para los vuelos: se abren al despegar (tecla AUTO) y se cierran al llegar. **Grifo**, naves en 16 bits: flechas, WASD o ratón; dispara solo; Espacio o clic lanza una bomba; P pausa. **Serpiente**: flechas o WASD; Espacio corre. **Pila**: arriba gira, abajo baja, Espacio suelta, C guarda. El tamaño se cambia con − / + en la cabecera o Ctrl + rueda. En combate se oculta y se pausa. |
| **Camp** | Campamento en un clic (Forever). |
| Pesca | Doble clic derecho para pescar con la caña equipada (Forever). |
| Rangos | Cambio automático de rangos de hechizo en las barras al aprender uno nuevo (Forever). |
| **Highlight** | Resalte de habilidades reactivas en las barras (Forever): las que se quedan en gris hasta que pasa algo (Revenge, Overpower, Execute, Victory Rush, Riposte, Counterattack, Mongoose Bite, Hammer of Wrath) se marcan mientras se pueden usar y no están en reutilización. Además busca solas en tu libro de hechizos las que dicen «Only usable after…» (las propias de Forever incluidas). En HUB > BARS > Highlight una rejilla con las de tu clase: clic para apagar o encender cada una, y se añaden más soltando una habilidad del libro en el recuadro + o escribiendo su nombre o id (clic derecho las quita). `/enso rs` lista los hechizos de tus barras y si están en gris en ese momento. Los procs de bufos no cambian el gris y quedan fuera. Sin brillos: marco ámbar que parpadea (TÁCTICO), aro amarillo que late (ALEGRE) o esquinas cian que se cierran (ESTELAR). Se apaga en HUB > BARS o en MODULES. |
| **Class** | Panel de clase (solo Forever), en los 4 estilos (MINIMAL sin caja: iconos de esquinas redondeadas, barras finas y texto blanco con borde): cuidar la mascota, aspectos, marca del cazador con la barra del disparo automático, trampas, rastreos y munición (cazador); fragmentos, maldiciones (marca la del objetivo), tus daños en el objetivo con su tiempo (FALTA en rojo), Drenar alma (se ilumina bajo el 25 %), piedra de alma (en quién y cuánto le queda, o aviso), maná con Transfusión de vida, invocar y piedras (brujo); actitudes grandes con la ira que conservas y las habilidades de cada actitud (guerrero); auras, sellos y bendiciones (paladín); tótems por elemento (chamán); formas, maná y combo (druida); combo, tic de energía y venenos (pícaro); conjurar, teletransportes y portales (mago); bufos (sacerdote). Se mueve en MOVE UI; se apaga en MÓDULOS o en BARRAS. La mascota (marco de UF y barra Pet) va aparte, como siempre; en MINIMAL, Pet se coloca centrada encima de las barras 1 y 2. Diseñador propio en HUB > CLASS PANEL: vista previa con las secciones de tu clase; cada una se muestra u oculta, con o sin rótulo, con su tamaño, botones por fila, alto, orden (subir / bajar) y botones sueltos ocultos; ancho, letra y **tamaño** de todo el panel (escala, la misma que la rueda en MOVE UI). La rueda sobre una sección cambia su tamaño. |
| Correo | Botón **ALTS** para enviar a tus personajes con un clic. |
| **Stats** | Recuadro de estadísticas secundarias: crítico, celeridad, maestría y versatilidad (más robo de vida, evasión y velocidad si las tienes) en Retail; en Forever según la clase (poder de ataque a distancia, crítico, golpe y velocidad del arma en el cazador). Siempre, solo en combate o apagado; se mueve en MOVE UI. Su **TAMAÑO** (y el de Range y Deaths) se cambia en HUB › UTILITIES, en PANELS o con la rueda en MOVE UI. |
| **Range** | Distancia al objetivo sacada de tus propios hechizos: «30-35» = entre 30 y 35 metros (verde cuerpo a cuerpo, rojo fuera de alcance). Con objetivo, solo en combate o apagado; MOVE UI. |
| **Deaths** | Aviso en el centro «FULANO HA MUERTO» cuando muere alguien de tu grupo (o también de la banda), con su color de clase. |
| Comodidades | En HUB › AUTOMATION: aceptar sola la ventana de ligado al recogerlo; ocultar los errores rojos (en combate o siempre, menos los útiles), los tutoriales y el cartel al matar un jefe; aceptar la resurrección sola (fuera de combate o siempre); mover las ventanas de Blizzard con **Mayús + arrastrar** (se queda) o **Ctrl + arrastrar** (hasta cerrarla); nivel de objeto en la lista al cambiar una pieza; quitar solos los disfraces que elijas de tus bufos; registro de combate solo en M+ y bandas (o heroicas en Forever); piedra angular sola en el pedestal y doble clic para inscribirse en el buscador con la nota guardada (Retail). |

---

## Comandos

Todos empiezan por **`/enso`**. Escribe solo `/enso` para abrir la configuración.

| Comando | Qué hace |
|---|---|
| `/enso` · `/enso config` | Abrir HUB (configuración) |
| `/enso install` | Abrir el instalador |
| `/enso volver` | Copia de seguridad: dejar la interfaz como estaba antes de Ensō, o despertarlo |
| `/enso plantilla guardar` · `exportar` | Guardar tu distribución como plantilla del rol · escribirla en el chat |
| `/enso unlock` · `/enso lock` · `/enso reset` | Mover paneles · fijarlos · restablecer posiciones |
| `/enso kb` | Asignar teclas pasando el ratón sobre las barras |
| `/enso descanso` | Ver la pantalla de descanso |
| `/enso novedades` | Ver las novedades de la última versión |
| `/enso click` | Configurar *click cast* |
| `/enso qd` | Rellenar el anillo Quickdraw |
| `/enso bags` · `/enso char` · `/enso drawer` · `/enso arcade` | Abrir Inventory, Character, Drawer o Arcade |
| `/enso arcade grifo` · `serpiente` · `pila` | Abrir un minijuego directamente |
| `/enso taller` · `cola` · `avisos` | Taller de profesiones · su cola · sus avisos |
| `/enso buscar <texto>` | Buscar un objeto en todos tus personajes |
| `/enso chat` | Crear las pestañas Party / Whisper / Guild / Loot |
| `/enso chatfont` | Alternar la fuente del chat entre la UI y Blizzard |
| `/enso np` | Activar o desactivar las placas de nombre (al recargar) |
| `/enso cdm centrar` | Centrar el Cooldown Manager sobre Player / Target |
| `/enso cx clasico` · `a` · `b` | Cambiar el diseño de Console (y reordenar los paneles) |
| `/enso editmode` · `volver` · `off` | Actualizar el layout «Enso» del Edit Mode · volver a tu diseño · dejar de sincronizar |
| `/enso ct` · `/enso ct on` | Probar el texto de combate · activar el del juego (Combat text lo necesita) |
| `/enso loot test · gph · reset` | Registro de botín: prueba, oro por hora, reiniciar |
| `/enso recordatorios instancia · siempre · off · prueba` | Recordatorios Reminders |
| `/enso bf` | Diagnóstico de los buffs de Buffs |
| `/enso raid instancia · siempre · off` | Raid CDs (resurrecciones y ansia) |
| `/enso toast on · off` | Aviso de amigos |
| `/enso test <party · boss · …>` | Modos de prueba para ver los marcos sin grupo |
| `/enso banco cols N` | Columnas de Bank (8 a 20) |
| `/enso consumibles reset` · `/enso monturas reset` | Restablecer Consumables o Mount |
| `/enso ammo <ámbar> <rojo>` · `/enso swing test` · `/enso pesca` · `/enso campamento` | Utilidades de Forever |
| `/enso perf` | Medir el uso de CPU del addon |
| `/enso blocked` | Acciones bloqueadas por el juego («Interface action failed because of an AddOn»): qué addon y qué función, con la hora y si fue en combate. Al ocurrir también se avisa en el chat |

> Cada comando tiene nombre en español y en inglés, y los dos valen en cualquier cliente: `/enso bolsas` o `/enso bags`, `/enso mover` o `/enso unlock`. `/enso ayuda` los lista.

---

## Atajos de teclado

En **HUB › KEYBINDS** ves tus barras con la tecla de cada botón: clic en uno y pulsa la que quieras (también valen los botones y la rueda del ratón), clic derecho la borra. Ahí mismo, o en **Opciones del juego › Atajos de teclado › Ensō**, puedes asignar teclas para:

- abrir la configuración (HUB);
- modo mover (Unlock mode);
- Drawer (Drawer) y aplicaciones;
- copiar el chat;
- teletransportes;
- asignación rápida de teclas;
- campamento (Camp, Forever);
- anillo Quickdraw (Quickdraw);
- taller de profesiones: siguiente paso.

---

## Actualizar y desinstalar

**Actualizar**
1. Cierra el juego.
2. Descarga el ZIP nuevo (o usa `git pull`).
3. Sustituye la carpeta `AddOns\Enso` por la nueva. **No borres** la carpeta `WTF`, donde está tu configuración.
4. Abre el juego.

**Desinstalar**
1. **Antes de borrarlo**, usa **HUB › COPIA DE SEGURIDAD › DEJAR TODO COMO ESTABA** (o `/enso volver`) y entra una vez con cada personaje. Un addon borrado ya no puede deshacer nada: si te lo saltas, quedan activos el diseño «Enso …» del Modo Edición, la escala y las barras. Se arregla a mano en Esc › Modo Edición y en Opciones, o volviendo a instalar Ensō.
2. Cierra el juego y borra la carpeta `Interface\AddOns\Enso`.
3. Opcional: borra también `Enso.lua` en `WTF\Account\<cuenta>\SavedVariables\` para eliminar la configuración guardada.

---

## Vienes de HardwareUI

Ensō es el mismo addon con nombre nuevo (desde el 2026-12-23). La carpeta pasa de `HardwareUI` a `Enso`, el comando principal es `/enso` (`/hui` sigue valiendo) y los atajos de teclado y los diseños del Edit Mode se pasan solos al nombre nuevo.

Tu configuración no se pasa sola, porque el juego guarda los ajustes con el nombre de la carpeta. Para conservarla, **con el juego cerrado**:

1. Borra la carpeta `Interface\AddOns\HardwareUI` y pon la nueva `Interface\AddOns\Enso`.
2. En `WTF\Account\<cuenta>\SavedVariables\` copia `HardwareUI.lua` como `Enso.lua`.
3. Abre `Enso.lua` con un editor de texto y reemplaza `HardwareUIDB` por `EnsoDB` y `HardwareUI_` por `Enso_`.
4. Haz lo mismo con el `HardwareUI.lua` de cada personaje (`WTF\Account\<cuenta>\<reino>\<personaje>\SavedVariables\`), reemplazando `HardwareUICharDB` por `EnsoCharDB`.

---

## Preguntas frecuentes

**El addon no aparece en la lista de AddOns.**
La carpeta no se llama exactamente `Enso`, o quedó una carpeta dentro de otra. Revisa el paso 6 de la instalación.

**Aparece como «desactualizado».**
Activa «Cargar addons desactualizados» en la lista de AddOns.

**Faltan botones en la consola Console.**
Pon todas las barras en **12 botones** en Edit Mode y actívalas en las opciones de barras de acción de Blizzard.

**Veo cuadrados verdes o texturas vacías.**
Se añadieron archivos nuevos con el juego abierto. Reinicia el cliente por completo; `/reload` no carga texturas nuevas.

**¿Puedo usarlo con otros addons de interfaz (ElvUI, etc.)?**
No se recomienda: Ensō ya sustituye esas partes y ambos addons pelearían por los mismos marcos. Puedes desactivar en **MODULES** cualquier parte que quieras dejar a otro addon.

---

## Para desarrolladores

```
Enso/
├── Enso.toc              Interfaz Retail 120105 y Forever 16001
├── Core.lua              Arranque, base de datos, comandos /enso
├── Locale.lua            Textos (base en español e inglés; español con esES/esMX, inglés en el resto)
├── Widgets.lua · Style.lua · CastBar.lua · Auras.lua · Slant.lua
├── Data/                 Datos de reactivos de Forever
├── Modules/              Un archivo por módulo (UF, consola, bolsas…)
├── Media/                Fuentes, iconos, texturas, sonidos, logo
├── tools/                Generadores de arte (Python + SVG → TGA)
├── docs/                 Logo, infografías del README y sus capturas
└── sync_forever.sh       Copia el addon de _retail_ a _forever_
```

- **Textos:** cada texto visible se escribe en español como `L["…"]` y lleva su traducción inglesa en `Locale.lua`.
- **Arte:** los blasones y dragones salen de `tools/gen_crests.py` (SVG) y `tools/export_crests_tga.py` (TGA), con `rsvg-convert` y Pillow. El logo sale de `tools/gen_logo_enso.py` (texturas y banner) y las infografías, en español e inglés, de `tools/gen_infografia.py docs/POP.png docs/ZEN.png` (las capturas están en `docs/`).
- **Agua y tinta:** el arte de las animaciones (`Media/Textures/Agua/`) sale de `tools/gen_agua.py` (Pillow).
- **Pruebas sin el juego:** `lua5.1 tests/run.lua`.
- **Comprobar sintaxis:** `luac5.1 -p archivo.lua`.

---

## Créditos y licencias

- **Ensō** (código y arte propio): © 2026 Felipe Morales Candia, todos los derechos reservados ([LICENSE](LICENSE)). Puedes usarlo para jugar, leer el código y enviar problemas o sugerencias en los Issues; no copiarlo, modificarlo ni volver a subirlo sin permiso. Las versiones hasta la 1.2.1 salieron con licencia MIT. Las fuentes y los iconos de Lucide de esta lista conservan su propia licencia.
- **Chakra Petch:** © The Chakra Petch Project Authors, [SIL Open Font License 1.1](Media/Fonts/OFL.txt).
- **JiberishIcons** (JiberishUI, LLC y sus artistas): no viene con Ensō; si lo tienes instalado, Ensō solo muestra sus iconos leyéndolos desde ese addon.
- **Rajdhani:** © Indian Type Foundry, [SIL Open Font License 1.1](Media/Fonts/Rajdhani-OFL.txt).
- **Fira Sans Condensed** y **Fira Mono:** © The Mozilla Foundation / Telefonica S.A. / Carrois, [SIL Open Font License 1.1](Media/Fonts/FiraSans-OFL.txt) ([Fira Mono](Media/Fonts/FiraMono-OFL.txt)).
- **Archivo Narrow:** © The Archivo Narrow Project Authors, [SIL Open Font License 1.1](Media/Fonts/ArchivoNarrow-OFL.txt).
- **Open Sans Condensed:** © The Open Sans Project Authors, [SIL Open Font License 1.1](Media/Fonts/OpenSans-OFL.txt).
- **Oswald:** © The Oswald Project Authors, [SIL Open Font License 1.1](Media/Fonts/Oswald-OFL.txt) (grosores 500 y 600 fijados a partir de la fuente variable, con la caja ajustada para que quepan las tildes).
- **Barlow Condensed:** © The Barlow Project Authors, [SIL Open Font License 1.1](Media/Fonts/BarlowCondensed-OFL.txt).
- **Saira Condensed:** © The Saira Project Authors, nombre reservado «Saira», [SIL Open Font License 1.1](Media/Fonts/SairaCondensed-OFL.txt).
- **Share Tech Mono:** © Carrois Type Design, nombre reservado «Share», [SIL Open Font License 1.1](Media/Fonts/ShareTechMono-OFL.txt).
- **Nunito:** © The Nunito Project Authors, [SIL Open Font License 1.1](Media/Fonts/Nunito-OFL.txt).
- **Cursivas del chat:** versiones inclinadas de las letras de esta lista, hechas con `tools/gen_cursiva.py`, con la misma licencia ([detalle](Media/Fonts/Cursiva/LICENCIA.txt)).
- **Iconos base:** [Lucide](https://lucide.dev), licencia [ISC](Media/Icons/LICENSE-lucide.txt).
- **CODEX** solo lee en tiempo de ejecución los datos del addon *ClassCodex* (MIT) si lo tienes instalado; no incluye su código.

World of Warcraft y Blizzard Entertainment son marcas de Blizzard Entertainment, Inc. Ensō es un proyecto de aficionado sin relación con Blizzard.

---

<p align="center">
  <sub>Un proyecto de</sub><br>
  <a href="https://fjmc.cl">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="docs/logo-fjmc-dark.svg">
      <img src="docs/logo-fjmc-light.svg" alt="FJMC" width="140">
    </picture>
  </a>
</p>
