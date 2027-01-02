# CurseForge page — draft

Copy each block into the CurseForge form. Rule from CurseForge: the name in English, and English before Spanish in summary and description.

## Project name

Enso UI

(Options: "Enso UI", "Ensō UI", "Enso". "Enso" alone is a common word and harder to find in search.)

## Summary (one line)

A complete World of Warcraft interface in two styles, calm ZEN or colourful POP, built around a central cast circle, with a first-run installer.

## Logo

docs/curseforge/avatar-400.png (400×400 PNG)

## Class / categories

- Class: Addons
- Main category: Unit Frames
- Additional (up to 4): Action Bars, Bags & Inventory, Chat & Communication, Map & Minimap

## Game versions

Retail 12.x (Midnight) and WoW Forever. Release type: Release (from 1.7.0).

## License

All Rights Reserved

## Links

- Source: https://github.com/FelipeJMC/Enso
- Issues: https://github.com/FelipeJMC/Enso/issues

## Description

Paste in Markdown mode. The images load from GitHub (main branch), so updating a file in `docs/` updates the page.

```markdown
![Ensō](https://raw.githubusercontent.com/FelipeJMC/Enso/main/docs/logo.png)

**A complete interface for World of Warcraft, in two styles.**

- **ZEN**: clean. Outlined text, thin bars and a central cast circle.
- **POP**: bright colours, rounded corners, the Nunito font and the RING circle.

Ensō replaces or reskins almost the whole game interface: unit frames, action bars, bags, bank, chat, minimap, tooltips, nameplates, party and raid, character, loot and more. Everything is built around a **central circle** between Player and Target that shows your cast, threat and character state. The name comes from the *ensō*, the Zen circle drawn in a single brushstroke.

### ZEN

![Ensō in the ZEN style, with every panel numbered](https://raw.githubusercontent.com/FelipeJMC/Enso/main/docs/infografia-zen-en.jpg)

### POP

![Ensō in the POP style, with every panel numbered](https://raw.githubusercontent.com/FelipeJMC/Enso/main/docs/infografia-pop-en.jpg)

### The central circle

![What each part of the central circle shows](https://raw.githubusercontent.com/FelipeJMC/Enso/main/docs/circulo-central-en.png)

### First-run installer

On your first login a short installer sets everything up in seven steps. Until you finish it, your interface stays as it was:

1. Language
2. Style
3. Screen and scale (1920×1080, 2560×1440, 4K, 21:9, 32:9 or your own)
4. Your bars
5. Role
6. Game settings
7. Done

You can skip it, and open it again any time with `/enso install`.

### Your bars

The installer reads your action bars first and keeps **every bar you use**. Choose how many you want, from 1 to 8, and whether Ensō arranges them or leaves them **where you had them**.

### Wide screens

On 21:9 and 32:9 the panels gather in a centred play area. You choose how far they open: everything centred, halfway or to the edges.

### Going back to your previous interface

Ensō saves your Edit Mode layout, bars, scale, chat tabs and the settings it touches before changing anything. **PUT EVERYTHING BACK** (HUB › BACKUP or `/enso restore`) restores them.

**Use it before deleting the addon**, and log in once with each character: a deleted addon can no longer undo its changes.

### Layouts by role

- **DPS / Tank** has its own layout.
- **Healer** has its own layout, with larger, more central party frames.
- Ensō can switch between the two when you change specialization. In combat, it waits until combat ends.

### Nameplates

Ensō's own nameplates come already designed for each style: rank dragon and border, casts you can interrupt in orange, your debuffs, crowd control, quest progress and threat colours. Seven quick settings cover the usual changes, and a full designer lets you move every piece per unit type. They stay off if you use another nameplate addon. In dungeons, casters, bosses and lieutenants have their own colour, and the health bar is tinted while an enemy casts something you can interrupt.

### Frames, buffs and debuffs

Every frame has its own designer: click a piece to show, hide, resize or move it. Your buffs and debuffs can sit on your frame or in a panel of their own, which you can move anywhere and resize, with your choice of icons per row, rows and direction.

### Party and raid

Each style has two designs, chosen separately for party, raids up to 20 and raids of 21 to 40:

- **ZEN:** LINE, a thin bar under the name with no box, or CANVAS, where the whole tile is the health bar.
- **POP:** PANEL, one quiet panel per group, or CAPSULE, a circle and a capsule.

Your target has a white border, and debuffs you can dispel tint the frame in the color of their type. In raids each column is a real group with its number.

### Chat

Your own look, ready-made tabs and whisper and guild alerts. Choose the font, size, bold, italic, outline, shadow and line spacing, with a live sample.

### Quest list

![Quest list in the ZEN and POP styles](https://raw.githubusercontent.com/FelipeJMC/Enso/main/docs/misiones.jpg)

Ensō's own quest list for ZEN and POP. The quest you are working on is shown larger at the top and changes by itself as you progress, or you can pin one with a click. Quests in your zone come first, those ready to turn in show where, and quest items get their own buttons. Size, font and content are adjustable, and you can go back to Blizzard's tracker at any time. It steps aside if you use Kaliel's Tracker, Questie, Sorha Quest Log or EllesmereUI's tracker.

### Keybinds, profiles and rest screen

- **Keybinds page:** your bars with the icon and key of every button. Click one and press the key. If something else uses it, you are told before anything changes. For all your characters or just one.
- **Share your profile:** one text carries style, positions, frames, nameplates, quests and bars. Choose which parts to use; a copy of yours is saved first. Your name, gold, characters and keybinds are never included.
- **Rest screen:** when you go away, your character, the time, and unread whispers, mail, durability and bags. It closes when you move or enter combat.

### Profession workshop

One window and one key for your professions. Open it with the hammer on the data bar or in the bags, or with `/enso workshop`.

- **Chain disenchanting:** your greens in a list, with filters. Each press does one item and prepares the next. Protected, pinned and equipment set items are never touched.
- **Milling and prospecting (Retail):** a whole stack per press.
- **Recipe queue:** line up recipes and see which materials are missing and where you have them, on other characters too. It never buys anything.
- **Notices:** skill caps in Forever; concentration and weekly knowledge in Retail; and cooldowns that are ready on any of your characters.

### Games for your flights

![The griffin game: title, boss warning and two moments of the fight](https://raw.githubusercontent.com/FelipeJMC/Enso/main/docs/grifo-en.jpg)

**GRIFFIN** is a 16-bit shoot 'em up that opens when you take a flight path. Ride a griffin against goblins and harpies, collect upgrades and bring down an airship. It fits the length of your flight and closes when you arrive. It hides in combat, and you can turn it off. `/enso arcade griffin`.

![Snake in the temple and Stack in the goblin mine](https://raw.githubusercontent.com/FelipeJMC/Enso/main/docs/minijuegos-en.jpg)

**SNAKE** crosses the rooms of a lost temple: eat eight fruits and the gate opens. **STACK** is a goblin mine with its own loads, dynamite that chains and a cart to fill. `/enso arcade snake` · `/enso arcade stack`.

### Auction house upgrades (WoW Forever)

A tab inside the auction house lists the items that upgrade your character, with their net cost and whether your gold covers them after setting aside training and your mount. It opens and scans by itself when you arrive, with no 15-minute wait. Click an item to open Blizzard's buy view, where you confirm: Ensō never buys on its own. It also adds a tooltip line and a column in the search. `/enso upgrades`.

### Highlights

- One addon, no dependencies.
- The same code on Retail (Midnight) and WoW Forever.
- Uses Blizzard's own buttons and windows where possible, so key bindings, drag and drop and combat security keep working.
- Every module can be turned on or off.
- Water-and-ink animations, each one optional, with no glows or pulsing.
- Original art: textures, icons, class crests, sounds and logo.
- English and Spanish. It follows your game client, and you can change it in the installer.

### Commands

- `/enso` opens the settings (HUB).
- `/enso install` opens the installer.
- `/enso restore` puts your previous interface back.
- `/enso help` lists every command. Each one has an English and a Spanish name, and both work.

### Feedback

Bug reports and ideas are welcome in the comments or on GitHub: https://github.com/FelipeJMC/Enso/issues

---

**Una interfaz completa para World of Warcraft, en dos estilos.**

- **ZEN**: limpia. Texto con contorno, barras finas y un círculo central de lanzamiento.
- **POP**: colores vivos, esquinas redondeadas, la fuente Nunito y el círculo RING.

Ensō reemplaza o reviste casi toda la interfaz: marcos de unidad, barras de acción, bolsas, banco, chat, minimapa, tooltips, placas de nombre, grupo y banda, personaje, botín y más. Todo gira en torno a un **círculo central** entre Player y Target, que muestra tu lanzamiento, la amenaza y el estado del personaje.

![Ensō en el estilo ZEN, con cada panel numerado](https://raw.githubusercontent.com/FelipeJMC/Enso/main/docs/infografia-zen.jpg)

![Ensō en el estilo POP, con cada panel numerado](https://raw.githubusercontent.com/FelipeJMC/Enso/main/docs/infografia-pop.jpg)

![Qué muestra cada parte del círculo central](https://raw.githubusercontent.com/FelipeJMC/Enso/main/docs/circulo-central.png)

### Instalador de primera entrada

La primera vez que entras, un instalador corto lo deja todo listo en siete pasos. Hasta que lo termines, tu interfaz sigue como estaba:

1. Idioma
2. Estilo
3. Pantalla y escala (1920×1080, 2560×1440, 4K, 21:9, 32:9 o la tuya)
4. Tus barras
5. Rol
6. Ajustes del juego
7. Listo

Se puede saltar, y se vuelve a abrir con `/enso install`.

### Tus barras

El instalador lee primero tus barras de acción y conserva **todas las que usas**. Eliges cuántas quieres, de 1 a 8, y si las ordena Ensō o se quedan **donde las tenías**.

### Pantallas anchas

En 21:9 y 32:9 los paneles se reúnen en una zona de juego centrada. Tú eliges cuánto se abren: todo al centro, intermedio o a los bordes.

### Volver a tu interfaz anterior

Antes de cambiar nada, Ensō guarda tu diseño del Modo Edición, las barras, la escala, las pestañas del chat y los ajustes que toca. **DEJAR TODO COMO ESTABA** (HUB › COPIA DE SEGURIDAD o `/enso volver`) los repone.

**Úsalo antes de borrar el addon** y entra una vez con cada personaje: un addon borrado ya no puede deshacer sus cambios.

### Diseños por rol

- **DPS / Tanque** tiene su propio diseño.
- **Sanador** tiene su propio diseño, con los marcos de grupo más grandes y centrados.
- Ensō puede cambiar entre los dos al cambiar de especialización. En combate, espera a que termine.

### Placas de nombre

Las placas de Ensō vienen ya diseñadas para cada estilo: dragón y borde de rango, en naranja los lanzamientos que puedes cortar, tus debuffs, control de masas, avance de misión y colores de amenaza. Siete ajustes rápidos cubren lo habitual y un diseñador completo mueve cada pieza por tipo de unidad. Si usas otro addon de placas, no se encienden. En mazmorras, los lanzadores, los jefes y los tenientes llevan su propio color, y la barra de vida se tiñe mientras un enemigo lanza algo que puedes cortar.

### Marcos, buffs y debuffs

Cada marco tiene su diseñador: pulsa una pieza para mostrarla, ocultarla, cambiar su tamaño o moverla. Tus buffs y debuffs pueden ir en tu marco o en un panel propio, que mueves a donde quieras y cambias de tamaño, con los iconos por fila, las filas y la dirección que elijas.

### Grupo y banda

Cada estilo tiene dos diseños, a elegir por separado para el grupo, la banda de hasta 20 y la de 21 a 40:

- **ZEN:** LÍNEA, una barra fina bajo el nombre y sin caja, o LIENZO, donde la casilla entera es la vida.
- **POP:** PANEL, un panel sobrio por grupo, o CÁPSULA, un círculo y una cápsula.

Tu objetivo lleva borde blanco, y lo que puedes disipar tiñe el marco con el color de su tipo. En banda, cada columna es un grupo de verdad, con su número.

### Chat

Aspecto propio, pestañas preparadas y avisos de susurro y hermandad. Eliges fuente, tamaño, negrita, cursiva, contorno, sombra y espacio entre líneas, con una muestra.

### Lista de misiones

![Lista de misiones en los estilos ZEN y POP](https://raw.githubusercontent.com/FelipeJMC/Enso/main/docs/misiones.jpg)

Lista de misiones propia de Ensō para ZEN y POP. La misión en la que estás sale arriba, más grande, y cambia sola según avanzas, o fijas la que quieras con un clic. Primero van las de tu zona, las listas para entregar dicen dónde y los objetos de misión tienen sus propios botones. Tamaño, letra y contenido se ajustan, y puedes volver al seguimiento de Blizzard cuando quieras. Se aparta si usas Kaliel's Tracker, Questie, Sorha Quest Log o el de EllesmereUI.

### Teclas, perfiles y pantalla de descanso

- **Página de teclas:** tus barras con el icono y la tecla de cada botón. Clic en uno y pulsa la tecla. Si ya la usa otra cosa, te lo dice antes de cambiar nada. Para todos tus personajes o solo para uno.
- **Comparte tu perfil:** un solo texto lleva estilo, posiciones, marcos, placas, misiones y barras. Eliges qué partes usar y antes se guarda una copia de lo tuyo. Nunca incluye tu nombre, tu oro, tus personajes ni tus teclas.
- **Pantalla de descanso:** al quedarte ausente, tu personaje, la hora y los susurros sin leer, el correo, la durabilidad y las bolsas. Se cierra al moverte o entrar en combate.

### Taller de profesiones

Una ventana y una tecla para tus profesiones. Se abre con el martillo de la barra de datos o de las bolsas, o con `/enso taller`.

- **Desencantar en cadena:** tus verdes en una lista, con filtros. Cada pulsación hace una pieza y prepara la siguiente. Lo protegido, lo fijado y lo de un conjunto no se toca nunca.
- **Moler y prospectar (Retail):** un montón entero por pulsación.
- **Cola de recetas:** pon varias seguidas y mira qué materiales faltan y dónde los tienes, también en otros personajes. Nunca compra nada.
- **Avisos:** topes de habilidad en Forever; concentración y conocimiento de la semana en Retail; y reutilizaciones listas en cualquiera de tus personajes.

### Juegos para tus vuelos

![El juego del grifo: portada, aviso del jefe y dos momentos de la pelea](https://raw.githubusercontent.com/FelipeJMC/Enso/main/docs/grifo.jpg)

**GRIFO** es un juego de naves en 16 bits que se abre al tomar un vuelo. A lomos de un grifo contra goblins y arpías, recoges mejoras y derribas un dirigible. Se ajusta a lo que dura el vuelo y se cierra al llegar. En combate se oculta, y se puede apagar. `/enso arcade grifo`.

![Serpiente en el templo y Pila en la mina goblin](https://raw.githubusercontent.com/FelipeJMC/Enso/main/docs/minijuegos.jpg)

**SERPIENTE** recorre las salas de un templo perdido: come ocho frutas y se abre la reja. **PILA** es una mina goblin con cargas propias, dinamita que estalla en cadena y una vagoneta que llenar. `/enso arcade serpiente` · `/enso arcade pila`.

### Mejoras en la subasta (WoW Forever)

Una pestaña dentro de la casa de subastas lista las piezas que mejoran a tu personaje, con su costo neto y si te alcanza el oro después de apartar el entrenador y la montura. Se abre y escanea sola al llegar, sin la espera de 15 minutos. Clic en una pieza abre la vista de compra de Blizzard, donde confirmas tú: Ensō nunca compra solo. También añade una línea en el tooltip y una columna en la búsqueda. `/enso mejoras`.

**Idioma:** español con el cliente en español (esES / esMX); inglés con cualquier otro. Se cambia en el instalador.

---

*Ensō is a fan project, not affiliated with Blizzard Entertainment. World of Warcraft is a trademark of Blizzard Entertainment, Inc.*
```

## Changelog for the first CurseForge file

**1.2.0 (beta)**
- New first-run installer: language, style, screen and scale, role, game settings. Reopen with `/enso install`.
- Layouts by role: DPS / Tank and Healer, with an optional automatic switch on specialization change.
- RESTORE PREVIOUS LAYOUT brings back your layout from before the installer.
- Language follows the game client: Spanish for esES / esMX, English for every other client; it can be changed in the installer.
- `/enso template save|export` (or `/enso plantilla guardar|exportar`) to capture your arrangement as the template for your role.
