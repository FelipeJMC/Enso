<p align="center">
  <img src="docs/logo.png" alt="Ensō" width="720">
</p>

<p align="center">
  <a href="README.md">Español</a> · <b>English</b>
</p>

<p align="center">
  <b>A complete World of Warcraft interface with two styles:</b><br>
  <b>ZEN</b> (clean: outlined text, thin bars and a central cast circle) and <b>POP</b> (bright colours, rounded corners, the Nunito font and the RING circle).
</p>

<p align="center">
  Version 1.10.0 · Retail (Midnight 12.x) · WoW Forever · Español / English · All rights reserved
</p>

<p align="center">
  <i>It used to be called <b>HardwareUI</b>. If you used it, see <a href="#coming-from-hardwareui">Coming from HardwareUI</a>.</i>
</p>

---

## Contents

- [What's new in 1.8](#whats-new-in-18)
- [What came in 1.7](#what-came-in-17)
- [What came in 1.4 to 1.6](#what-came-in-14-to-16)
- [What it is](#what-it-is)
- [What it looks like](#what-it-looks-like)
- [Step-by-step installation](#step-by-step-installation)
- [Getting started](#getting-started)
- [What's included](#whats-included)
- [Commands](#commands)
- [Key bindings](#key-bindings)
- [Updating and uninstalling](#updating-and-uninstalling)
- [Coming from HardwareUI](#coming-from-hardwareui)
- [FAQ](#faq)
- [For developers](#for-developers)
- [Credits and licences](#credits-and-licences)

> **Language:** with the game client in Spanish (Spain or Mexico, esES / esMX) Ensō is shown in Spanish; with any other language, in English. You can change it by hand in the first step of the installer (saved for the whole account). The labels in this README are the ones you see in English.

---

## What's new in 1.10

![Snake in the temple and Stack in the goblin mine](docs/minijuegos-en.jpg)

- **SNAKE, the lost temple:** the snake glides through five different rooms. Eat 8 fruits, leave through the gate and go on. Three hearts, streaks up to ×4, a golden pear, a hot pepper and jars to break.
- **STACK, the goblin mine:** its own pit and loads, from 3 to 6 blocks, with dynamite that chains and a cart to fill every 10 rows. You see the next three and can hold one.
- Both show your result when you land, like Griffin. Best scores start from zero; your old one is on the title screen.
- The mini-games button says whether they open by themselves: **AUTO: ON** or **AUTO: OFF**.

## What came in 1.9

![The griffin game: title, boss warning and two moments of the fight](docs/grifo-en.jpg)

- **GRIFFIN, a shoot 'em up for your flights:** ride a griffin against goblins and harpies, with an airship at the end. Four shot levels, bombs, a shield and a best score. If Ensō already timed the route, the boss arrives before you land; on arrival you get your result and it closes by itself.
- It opens when you take off, like the other mini-games, or with `/enso arcade griffin`.
- **The workshop, one click away:** a hammer on the data bar. Right-click for the recipe queue.
- **Fixed:** action bars could get blocked when opening talents with unspent points.

## What came in 1.8

- **Profession workshop** (`/enso workshop`, the hammer in the bags or a key): a single button does the next step.
- **Chain disenchanting:** your greens in a list, with filters. Each press does one and prepares the next. In Retail, milling and prospecting by whole stacks.
- **Recipe queue:** which materials are missing and which character has them. In Forever it takes them out of the bank. It never buys.
- **Profession notices:** skill caps, concentration, weekly knowledge and cooldowns on all your characters.
- **Commands in Spanish and English**, both in any client.

## What came in 1.7

- **New keybinds page** (HUB › KEYBINDS): your bars with the icon and key of every button. Click a button and press the key; if something else already uses it, you are told what before anything changes. It suggests free keys, lets you undo, and works for all your characters or just one.
- **Share your whole profile** (HUB › PROFILES › SHARE): a single text with style, positions, frames, nameplates, quests, bars and circle. You choose which parts go out and which come in, and a copy of yours is saved before importing.
- **Nameplates with priority colours:** in dungeons, casters in blue and bosses and lieutenants in purple; the bar is tinted while they cast something you can interrupt, with another colour if it is urgent.
- **Your buffs and debuffs where you want them:** on your frame or in a panel of their own that moves and resizes.
- **Rest screen**: when you go away, your character inside the circle, the time and what is waiting for you (whispers, mail, durability and bags). It goes away when you move, with any key and always when combat starts.
- **What's new window**: once per version, with a button to go to each thing.

## What came in 1.4 to 1.6

- **Its own nameplates**, designed for each style, with quick settings and a designer (1.4).
- **Its own quest list** for ZEN and POP, with the quest you are on at the top and buttons for its items (1.5).
- **An installer that starts from your bars**, a play area for wide screens and a backup of your previous interface (1.6).

The full history is in the [published releases](https://github.com/FelipeJMC/Enso/releases).

---

## What it is

Ensō replaces or reskins almost the whole game interface: unit frames, action bars, bags, bank, chat, minimap, tooltips, nameplates, party and raid, character, loot and much more. Everything shares the same visual language, built around a **central circle** that shows your cast, threat and character state. Its name comes from the *ensō*, the Zen circle drawn in a single brushstroke, which is also its logo. Each panel has a name (Player, Console, Data bar…), the same one you see in HUB and in MOVE UI.

- **A single addon, no dependencies.** It needs no libraries and no other addons.
- **The same code on Retail and WoW Forever.** The addon detects the game and only turns on what exists in each client.
- **It respects Blizzard's UI.** Whenever possible it *adopts* Blizzard's real buttons and windows instead of imitating them, so key bindings, drag and drop, cooldowns and combat security keep working.
- **Everything is optional.** Each module is turned on or off separately in the settings panel.
- **Original art.** Textures, tactical icons, class crests, rank dragons, sounds and the logo are made for this project.

---

## What it looks like

The two styles of 1.0, with every panel marked. Everything can be moved and resized in MOVE UI, and every panel has its settings in HUB.

**POP**: bright colours, rounded corners and free-standing bars with their label.

![Ensō in the POP style, with every panel numbered](docs/infografia-pop-en.jpg)

**ZEN**: no boxes on the HUD, white text with a black outline and thin bars.

![Ensō in the ZEN style, with every panel numbered](docs/infografia-zen-en.jpg)

**The central circle**, between Player and Target: what each ring and each text means, in ZEN and in POP.

![What each part of the central circle shows](docs/circulo-central-en.png)

### Quest list

![Quest list in the ZEN and POP styles](docs/misiones.jpg)

---

## Step-by-step installation

### Requirements

- World of Warcraft **Retail** (Midnight, interface 12.x) and/or **WoW Forever**.
- Nothing else: no addon manager is needed.

### Option A · Release ZIP (the easiest)

1. **Close the game completely** (logging out to character select is not enough).
2. Under **Releases** (right-hand column of this GitHub page) open the latest version and download **`Enso-v1.10.0.zip`**.
3. **Unzip** the file into your game's `Interface/AddOns` folder (how to find it: step 5 of Option A2). It already contains the **`Enso`** folder with the right name; check that it ends up like step 6 of Option A2.

### Option A2 · Source ZIP

1. **Close the game completely**.
2. On this GitHub page press the green **`Code`** button and then **`Download ZIP`**.
3. **Unzip** the downloaded file. You will get a folder called **`Enso-main`**.
4. **Rename it to `Enso`** (exactly that: no `-main` and no accent on the o).
   > ⚠️ If the folder is not called `Enso`, the game will not load the addon.
5. Open your game's addons folder:

   | Game | Folder (Windows, default install) |
   |---|---|
   | Retail | `C:\Program Files (x86)\World of Warcraft\_retail_\Interface\AddOns\` |
   | WoW Forever | `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\` |

   If you don't know where the game is: open **Battle.net**, pick World of Warcraft, press the **gear** next to "Play" and then **Show in Explorer**. If the `Interface\AddOns` folder doesn't exist, create it.
6. **Move the `Enso` folder** into `AddOns`. It must look like this:

   ```
   _retail_\Interface\AddOns\Enso\Enso.toc
   _retail_\Interface\AddOns\Enso\Core.lua
   _retail_\Interface\AddOns\Enso\Modules\...
   ```

   > ⚠️ Make sure there is **no** folder inside another folder (`AddOns\Enso\Enso\...`). The `Enso.toc` file must sit directly inside `AddOns\Enso\`.
7. If you play both clients, **copy the same folder** into the other game's `AddOns` too.
8. **Start the game.** On the character select screen press **`AddOns`** (bottom left), check that **Ensō** is ticked and, if it appears, turn on **"Load out of date AddOns"**.
9. Log in with your character. You will see Ensō's message in chat and the new interface.

### Option B · With Git (update with one command)

```bash
cd "C:/Program Files (x86)/World of Warcraft/_retail_/Interface/AddOns"
git clone https://github.com/FelipeJMC/Enso.git Enso
```

To update later: `git pull` inside the `Enso` folder, then restart the game.

---

## Getting started

The first time you log in (no style chosen yet, and out of combat) the **installer** opens on its own. Until you finish it, Ensō touches nothing: Blizzard's interface stays behind it just as you had it. There are 7 steps (only its own window changes live):

1. **Welcome:** language (Automatic, Español or English).
2. **Style:** ZEN or POP.
3. **Screen:** 1920 × 1080 (most common), 2560 × 1440, 4K, ultrawide 21:9, super ultrawide 32:9 or, if yours isn't listed, a card with its size. It shows the recommended game scale; you can adjust it along with the panel size. On wide screens you also choose the [play area](#wide-screens).
4. **Bars:** how many you want and where ([Your bars](#your-bars)).
5. **Role:** DPS / Tank or Healer, and whether to **switch automatically when you change specialization**. The installer prepares both layouts, DPS / Tank (profile A) and Healer (profile B): the healer arrangement, with the group in the centre, is put there by the installer; profile B doesn't come with it out of the box.
6. **Settings:** checkboxes for the game options Ensō needs or improves (on WoW Forever the cooldown manager one is not shown), and whether you want Ensō's nameplates (checked, unless you have another nameplate addon).
7. **Done:** summary and **RELOAD THE INTERFACE**, which applies everything.

If you'd rather not use it, **Skip: use the recommended setup** applies the recommended values with every bar you already use, without touching the other game settings (the scale is set). With Esc you can choose **NOT NOW**: everything stays as it was and it asks again next time you log in.

Open it again with **`/enso install`** or the **INSTALLER** button in the HUB header. If you were already using Ensō, before applying it saves a copy of layout profiles A and B, the scale, the style, the bars, the play area and the active profile; **RESTORE PREVIOUS LAYOUT** (in the **BACKUP** window and on the installer's last step, only when there is a copy) asks for confirmation, puts it back and reloads. Only the latest copy is kept. It doesn't undo game settings or the language: to go back to Blizzard's interface, see [Going back to your previous interface](#going-back-to-your-previous-interface).

1. Type **`/enso`** in chat to open **HUB**, the settings panel. It is a wide window that fits itself to your screen (Ctrl + mouse wheel makes it bigger or smaller), in a flat **DUOTONE** style: search box at the top, pages with an icon on the left, the selected item in the accent colour and section titles in violet; the UNIT FRAMES and NAMEPLATES designers use tabs, with a large preview on the left and the selected piece on the right. The preview is centred when you open the designer or switch frames and stays still while you change settings: move around it with the bars at the bottom and right or by dragging the background, − and + zoom it (50-300 %) and **CENTER** fits it again to what is visible. In every designer each piece moves on its own: moving one doesn't drag the ones next to it. HUB only shows what is useful in your style and client: in ALEGRE and ESTELAR the UF STYLE and the CREST don't appear (ALEGRE also hides the RANK DRAGON and the ELITE piece; ESTELAR calls it RANK RING), FRAME GLOW only appears in ESTELAR, the 3rd row of Console only with layouts A and B, and MODULES doesn't list what does nothing in that client (ammo, auto shot, aspect, gathering and rank upgrades only on Forever; Mount only on Retail). Portrait size and position are set in the PORTRAIT piece of the designer; Meter is turned on in MODULES, and the test views in SHOW PARTY / SHOW RAID / SHOW BOSSES.
   It also opens from the minimap addon button (addon compartment) or with its key binding.
2. You pick the style in the installer: **ZEN** (modern and clean: no boxes on the HUD, white text with a black outline, thin bars and a central circle that doubles as the cast bar; it is the default) or **POP** (bright colours, no panel codes, colour labels by family, capsule bars with a sheen, round portraits with a class ring and the Nunito font, no Console —Bar 1 / Bar 2 stand alone with their label— and the RING central circle). **TÁCTICO** and **ESTELAR** have been frozen since 2026-12-22: their code is still in the addon, but they are no longer offered. Switch whenever you like with the **STYLE** button in the header (reloads the UI). Each style has **its own profile**: colours, font and bars, and also the frames with their designers, positions and each panel's settings, so what you change in one doesn't touch the others; data (gold, alts, marked mounts…) is shared. The first time you enter a style it starts from what you had. In **HUB > PROFILES**, **SAVE PROFILE** saves a copy of everything (style, frames, positions and panels) named "Character - Class - Spec - Style - date" (on Forever the spec is the talent tree with the most points); saved profiles are picked from the drop-down list and **LOAD** applies them right away (reloads the UI). **DELETE** asks for confirmation. They are stored account-wide, so they work for any character.
3. In **STYLE** pick the palette, accent colour, scale and font.
4. In **MODULES** turn on or off the modules you want to use.
5. To **move panels** type **`/enso unlock`** (or press **MOVE** on the console). **Unlock mode** appears, with a grid, snapping, undo and ready-made layouts (CENTERED, HEALER, FOCUS, **COMPACT** and **WINGS**). COMPACT sets Console to B · LARGE with your cast and the Cooldown Manager above it, between Player and Target; WINGS leaves a slim Console and places each panel according to **your template** (the one you arranged by hand; `/enso wings save` captures it again, `/enso wings` applies it). At another resolution or scale each panel keeps its relationship: stuck to its edge if it was close to one, or at its distance from the centre (compressed if the screen is narrower). When you're done press **LOCK**.
6. The action bars must be set to **12 buttons** in Blizzard's **Edit Mode**. With **HUB › BARS › BLIZZARD EDIT MODE = ENSO LAYOUT** (on by default) Ensō creates Edit Mode layouts **"Enso Clasico / A / B"** (one per Console layout) that already set them to 12 and place the Cooldown Manager and other Blizzard pieces next to your panels. If you prefer your own layout, set each bar to 12 by hand and choose **LEAVE AS IS**.

> 💡 Some options need `/reload`. File changes (addon updates, new textures) need a **full game restart**.

### Your bars

The installer looks at your bars before changing anything and shows them to you: which ones were on and how many spells each one holds. **Everything you use is already ticked**; if you remove one with spells it warns you (the spells are not deleted). You choose how many you want, from 1 to 8, and how:

- **Arranged by Ensō:** 1, 2, 3 and 8 stacked in the centre; 4 and 5 on the sides in 6 × 2 blocks, with 6 and 7 above them.
- **Where I had them:** the same place, rows and size, in the Ensō style. Whatever overlaps steps aside: the Ensō panel moves, not your bar. It is not offered if you use another bar addon, because then there is no way to know where they were.

The icons per row of the cooldown manager are kept too. If you log in with another character that uses more bars, they are added and a chat message tells you.

### Wide screens

On 21:9 and 32:9 the panels gather in a centred **play area**, so you don't have to turn your head: **Everything centred** (like on a 16:9 screen), **Halfway** or **To the edges**, with a slider for fine tuning. Change it later in **HUB › GENERAL › PLAY AREA**, without losing what you moved.

### Going back to your previous interface

Before changing anything, Ensō saves how the game's interface was: your Edit Mode layout, the bars that were on, the scale, the chat tabs and the settings it touches. See it in **HUB › BACKUP** or with **`/enso restore`**.

- **PUT EVERYTHING BACK** restores it and puts Ensō to sleep. Your Ensō settings are kept: `/enso` wakes it up.
- Edit Mode and bars belong to each character: log in with each one so it gets its own back. The window tells you which ones are left.
- **COPY TEXT** gives you your layout to import in Edit Mode even when Ensō is gone.
- Your own Edit Mode layout is never modified: Ensō works on a separate one.
- If you already used Ensō before this version, the copy is partial: whatever is unknown goes back to the game defaults.

### Layouts by role

- **DPS / Tank** uses layout profile **A** and **Healer** uses **B**, with larger, more central party frames and slightly smaller Cooldowns rows. Profile **C** is never touched.
- With automatic switching, changing specialization puts the matching profile in place; in combat it waits until combat ends. Turn it on in the installer or in **HUB > PROFILES**, next to PROFILE A / B / C (**Switch layout when you change specialization**).
- On WoW Forever, a tank specialization (Protection) also shows the Threat panel, if its module is on.
- **`/enso template save`** saves the current arrangement as the template for the active profile's role (A or B) and your resolution base (1080 or 1440); the installer will use it instead of the built-in one. **`/enso template export`** prints the saved template in chat, to share it or attach it to a bug report.

---

## What's included

### HUB pages (2026-12-22)

- **INTERFACE**: GENERAL (scale, panel font, sound, C key, shortcuts and Data bar) · STYLE · **TOOLTIP** (all of Tooltips) · CHAT (size, font, bold, italic, outline, shadow and fading) · OBJECTIVES · PROFILES.
- **FRAMES**: UNIT FRAMES (tabs **Player · Target**, PARTY AND RAID, **TOT · PET · FOCUS · BOSSES** with their designer and size, CAST BAR, SETTINGS) · CIRCLE (ZEN and POP) · BAGS · **PANELS** (every MOVE UI panel with its size, opacity, visibility and SETTINGS, which opens its page).
- **BARS & KEYS**: BARS · Cooldowns · CONSUMABLES · MOUNTS (only with Console) · KEYBINDS · CLICK CAST.
- **EXTRAS**: **AUTOMATION** (quests, vendor, cinematics, confirmations, Blizzard alerts, resurrection, Blizzard windows, gear and costumes, combat log, M+ and group finder) · UTILITIES (smooth bars, Known, Group loot, Breath, Friends online, Meter, Stats · Range · Deaths) · MYTHIC+ · MODULES · HELP.

### Look (STYLE)

- Styles (HUB's **STYLE** button): **ZEN** and **POP**. In the code they are still called MINIMAL and ALEGRE, which is what appears below and in the history; **TÁCTICO** and **ESTELAR** are frozen (not offered).
  - **TÁCTICO / TÁCTIL** *(frozen)*: flat panels, 1 px border, header with a square LED and a code label, diamond portraits.
  - **POP** (ALEGRE): **INDIGO** palette with a **VIOLET** accent, rounded corners, capsule bars with a sheen texture, round portraits with a ring in the class (or reaction) colour, a gold level badge, class charges as dots, party and bosses with a round portrait and ring, capsule casts with a cream gradient, no corner brackets, round LEDs, buttons that light up and sink when pressed, the **Nunito** font and HUB with the selected item filled in the accent. No Console (like ZEN): bars 1 and 2 stand alone with their **Bar 1** / **Bar 2** label and backdrop, and APPS sits on the minimap. Central circle with the **RING** design (2026-12-22; see ZEN for what it shows). With the circle, Player's cast bar is turned off (the circle acts as the bar); it comes back with UNIT FRAMES › CAST BAR › Player YES or by removing the circle in HUB › CIRCLE › CIRCLE NO (also in ZEN; reloads).
  - **ALEGRE v2**: no codes on screen (they remain only in TÁCTICO): each panel shows its name on a label in its family's colour (interface, frames, combat, loot, social, travel, character) with its icon, also in MOVE UI, HUB and alerts. Console keys as colourful "candy" with the name underneath and the data strip in colour; Character with a round avatar and chips (level, race and class, guild), pill tabs, one card per stat, pieces in cards with a quality ring, level and upgrade track in chips, a mirrored right column and no shortcut bar at the bottom; frame bars straight with a thin black border and outlined texts; Meter with coloured keys, vivid class colour and a round icon; bigger Ammo (210×80, count at 22, readable name and the bar at the very bottom, no LED); taller Data bar (40) with a bigger font, no LED: each stat with its own colour (bubble, icon and label) and the state in the value's colour; Player/Target portraits default to **CHARACTER** (ALEGRE stores it separately).
  - **Character in ALEGRE v3**: bigger window (1240 × 820; it shrinks itself if it doesn't fit the screen) with the tall model on the left and « Rotate · Rotate » · - Zoom · Zoom + buttons below, and above the stage chips with mythic+, enchants, gems and durability. On the right, a card with name, level, spec · class and guild, item level large in gold and the set as dots; another with five stats as chips with their glyph and colour, the ClassCodex priority and Auto · M+ · Raid · PvP. Gear goes in two columns of 9 (no shirt on Forever, which has RANGED) with the **real item icon** always on the left, rounded and with a thin ring in the quality colour; empty slots show an original **slot icon** in a dim bubble. Upgrade track in a chip and enchant in a bigger font (11), warnings (not enchanted, empty socket) in a dark red pill with white text, enchant with a gold star, gems beside it, BiS with a gold ring. The tabs (Gear, Sets, Titles, Currency, Rep, Alts, Codex, Items, Blizz) run full width along the bottom with their glyph, and the other pages grow to fill the window. Inspect keeps its size and shows the icons the same way.
  - **Party and raid in ALEGRE** (PREVIOUS design from 1.10.0 on): Party without a box, with a big round portrait (ring in the class colour) and above the bar a **role bubble** (tank: blue shield · healer: green cross · damage: orange crossed swords, original art), the name in white with an outline and the leader's gold crown; the level sits on the bottom edge of the portrait (grey if it's yours, gold if not). Health is a capsule with a **vivid gradient in the class colour** and the % inside (or Dead / Offline), the thin resource underneath and dispellables to the left of the portrait. The portrait is one more piece in the Party designer (show or hide, size and position). In every style, PARTY POWER WIDTH and RAID POWER WIDTH (HUB, in %) shorten the resource bar. Raid / Big raid use the same skin on rounded tiles: health fills the tile with the gradient, bubble and name on top, level bottom left, % bottom right and the tile border lights up when it's your target. Textures: `tools/gen_alegre_roles.py`.
  - **ESTELAR** *(frozen)*: **NAVY** palette (navy blue with cyan outlines) and an **AMBER** accent, top-left and bottom-right corners cut diagonally, a faint cyan light along the top of panels, buttons that light up cyan on mouseover, round portraits with a cyan ring, **RED** health, the **Rajdhani** font and a square minimap like everything else. **ESTELAR v2** on Player/Target: a rounded tray with a cyan border and two pill bars (health and resource), experience as a thin band underneath, the level in a box next to the portrait and the name in cyan at the other end; the portrait sits in a dial with a toothed bezel on the outside (Player on the left, Target on the right) and elite, rare and boss add a medallion with the game's dragon. On Target, ranked NPCs get a metal ring outside the portrait: **elite and bosses in gold**, **rares in silver**, **rare elites in silver with a gold edge and seal** (UNIT FRAMES > rank dragon NO removes it). **Character in ESTELAR** changes shape: a CHARACTER tab on the frame and three cards on top (**STATS** with bars —secondaries in priority order, leech and avoidance; on Forever crit, dodge, parry, block, hit and armour—; in the centre name, level · spec/race · class, title, set and "N pieces need attention" with the list on mouseover; on the right **M+ rating · item level · great vault**, on Forever **honour · item level · durability**), tall rows with the icon always on the left (quality fillet and gradient, track with its steps, enchant in cyan or the warning in red, large ilvl), the model on a stage with a reticle and halo, and below **MYTHIC+ DUNGEONS** (on Forever the RANGED slot and both professions with their bar). **EXTRAS** is a separate drawer on the right that folds away with its tab: crests (Forever: session with XP/h, to level and rested), pending upgrades, full gear with a bar, great vault, M+, PvP, gold and durability. Inspect uses the same view without EXTRAS, with the specialization and keys in the left card. **No codes** (like ALEGRE; they remain only in TÁCTICO): each panel has a tab sticking out of its edge with its thin-stroke cyan glyph and the name in amber (CONSOLE, DATA BAR, OBJECTIVES, MINIMAP…), also in MOVE UI, HUB and alerts. Console keys with cut corners, a cyan edge, an inner glow and original angular white icons (lighter on mouseover, amber when pressed, grey if they don't do anything yet) and the name underneath; Data bar with no LED, ALEGRE's height (40) and font: a strip in each stat's colour, the label in words (FRIENDS, GUILD, GOLD…) and the value in white (red on alert); professions with the name large next to the icon, the level in cyan (green at max) above a short bar, and on mouseover our own drop-down instead of Blizzard's tooltip. Ammo like ALEGRE (210×80, count at 22, readable name and the bar at the bottom with a cyan fillet, no LED). Action buttons (BANK A/B and EX bars) with a cut-corner icon, cyan edge, cyan glow on mouseover, amber when pressed or active and the bound key in light cyan; empty slots dark with cut corners. In Console the MENU slot has the same frame as the other keys and the bottom strip shows each value in its colour. Dashboard-style controls: sliders with ◀ ▶ arrows (one step), a track with a cyan fillet and a pentagon handle (amber while dragging); YES/NO are cut-corner checkboxes (on = filled with amber); Character tabs with a cut corner and a fillet on top, the selected one in amber and the rest in cyan; tooltip with the title in amber (except items, class and reaction, which keep their colour), labels in dim cyan and the health bar with a cyan fillet. **FRAME GLOW** (HUB > STYLE, off by default): a still cyan halo around panels.
  - **ZEN** (MINIMAL, 2026-12-19): **SLATE** palette (near-black slate) and a **CYAN** accent, the **Barlow** font, flat bars and health by **CLASS**. All text white with a black outline. HUD panels have **no backdrop or frame** (their name only shows in MOVE UI); loot, rolls, alerts, queue, camp and the meters keep a black veil to stay readable. Player and Target together in the centre: the name (as is, not upper-cased) and the level outside the bar, health as a number and percentage, thin health (6) and resource (3) bars with the resource underneath (by default Player's power and class resource sit with Cooldowns: see Cooldowns › RESOURCES; Target also shows the class or creature type; Player doesn't repeat your class). Between them a 140 px **circle** (v2, 2026-12-20) where each piece of data has its place: the outer ring is your cast (amber when casting, teal when channelling; faint white for the GCD); inside it, the **threat ring** on your target (full = you pull aggro; light blue safe, yellow above 70 %, orange from the warning on with **DROP THREAT!** and an orange halo, red with **ON YOU** if you have aggro and aren't a tank, green if you're tanking); a **lilac line** with your pet's threat; and the inner ring with the enemy target's cast (orange, grey if it can't be interrupted; **KICK!** if it can). In the centre your **threat %** in large type (or **TANK** / **AGGRO**), above it the **target's health** and below it the combat timer; under the ring, **who has aggro and your margin** (if you're tanking, who is second). On the left, how many **enemies are hitting you**, and on the right your **pet's health** with its name. While casting, the spell icon sits inside (round and clean: without the frame the game's icons have painted on and no ring around it) with the remaining time below. Inside the disc everything goes in one column: label on top (target health or SPEED), icon in the middle and the value below; all icons come from the same line-icon family. When not casting it shows **your class icon** (or your spec's), with no name underneath, **RESTING** with a house in a rest area, **YOU'VE GOT MAIL!** with a letter when there's new mail (out of combat, until you open the mailbox; takes priority over resting; MAIL ALERT piece in the designer), swords in combat with no threat to show (solo with no pet there is none), mounted speed (speedometer, **SPEED** on top and the % below) and vigor charges (**VIGOR n / m**), **LOW HEALTH** with a red heartbeat under 35 % and **INTERRUPTED** in grey when you get kicked. Above it, as dots, your class resource (combo, runes, holy power…) if you pick **CIRCLE** in Cooldowns › RESOURCES (by default it sits with the Cooldowns rows). On Forever threat is read exactly; on Retail it shows whatever the game lets you read (at least the state). **In POP** (2026-12-22) the same circle with the **RING** design: a thick dark track, a large disc in the screen colour, the cast in the accent colour and, while casting, the time large in the centre with the spell name underneath, inside the disc (no icon); everything else works the same. **Its own designer in HUB > CIRCLE** (a separate page after UNIT FRAMES, in ZEN and POP): chips per zone to turn each one on or off, a preview with six sample moments (safe, near aggro, aggro, tank, pet, casting), **RING SIZE** (100-200, live; the minimum Player ↔ Target spacing is the size + 100), **THREAT WARNING** (70-100 %), warning sound, **I AM A TANK** (AUTO / YES / NO), **IDLE ICON** (CLASS / SPEC / NONE), **ICON SIZE** (50-150 %) and **ICON STYLE** just for the circle (LIKE STYLE or any of the CLASS ICONS packs, JiberishIcons included; an IDLE moment in the preview to see it) and, on Forever, **KEEP Threat** (in ZEN and POP Threat is hidden because threat goes in the circle). Console with only the white glyphs (cyan on mouseover), Data bar with no label, LED or separators, taller (42), longer professions (236) with line icons and an even font throughout (15, never shrunk: the cell widens if the value doesn't fit) and a slightly bigger micro menu, the MENU slot with no backdrop, chat with no box (just a veil under the input line), flat action buttons and party members with no box and the name as is. Consumables with no backdrop, their label in white and dark slots. **MINIMAL's own buttons** (bars 1 and 2, EX, stances, pet): no panel or header, rounded-corner icons on a black edge, a soft white veil on mouseover, darker when pressed, an accent edge when active, the key top right (the range dot ● on buttons with no key isn't drawn: none of the addon's fonts has it) and the cooldown rounded too; empty slots dark and rounded. Meter and Healing are always the same size (their MOVE UI scale is linked). Breath (breath, fatigue, feign death) with no box: rounded icon with a black edge, name and time in white with an outline and a thin bar with a black edge (cyan, amber or grey; amber and red when time runs low). Bosses (Boss frames) with no box: name and percentage outlined above a thin bar; cast bars with no box, with the icon and the bar on a black edge. (In ESTELAR bosses have no LED or code, the name in cyan and the percentage in amber.) **Character in MINIMAL** (2026-12-20): 1200 wide, a single black veil with no frames, borders or separators. On top the name large in white with "level · class · spec · guild" and the text tabs (Gear, Sets, Titles, Currency, Reputation, Alts, Codex, Items, Blizzard) with a cyan line under the selected one. Gear in two columns of 9 rows with no box, mirrored towards the model: a 44 rounded icon with an edge and a tint in the quality colour, the name in white, the upgrade track as six cyan segments and gems as dots (empty socket = orange ring), and the third line with the enchant in grey or the warning in orange (not enchanted, empty socket); the item level large on the model side with **BIS** or **SET** in cyan above it. On mouseover the row brightens slightly. The model sits on the veil, with no backdrop: top left the item level large in cyan with "item level" and, in green, the one you would have with your bags; top right "Set 4 / 5" with a pill per piece; at the bottom the warnings together in an orange pill (click = the affected pieces light up, full list on mouseover) and the camera as round buttons (rotate, reset view, zoom out, zoom in). Under the gear, five stats (large number and thin bar) and the ClassCodex priority with Auto · M+ · Raids · PvP as text tabs. Footer: M+ score with the keys as chips, PvP 2v2 / 3v3 / Solo and durability (Forever: enchants, gems, durability, ammo, talent points and honour) and on the right the shortcuts as round buttons with their name. The other tabs grow to fill the window; Inspect uses the same rows, model and footer. The font is 15 % bigger than in the other styles. **When you enter MINIMAL everything is placed according to the style's standard** (the **MINIMAL** layout, also in MOVE UI › LAYOUT; Ctrl+Z undoes it), taken from the interface the author arranged by hand: **no Console** (the **NO Console** layout, MINIMAL's default since 2026-12-22: the console isn't shown, the minimap with APPS inside sits on its own Minimap · MINIMAP holder that moves in MOVE, and when switching to it every bar and the minimap stay exactly where they were; in MINIMAL it's permanent: HUB › BARS doesn't show the Console layouts —the other styles keep them— and only the **MINIMAP** (SIZE from 120 to 400, live) and Data bar · EDIT MODE sections remain; on Forever Class, the class panel, is also left out: the bars replace it and MODULES turns it back on), bars 1 and 2 in one row of 12 (35 px buttons, spacing 1) at the bottom centre, a 264 minimap top right, Player · circle (150) · Target standing free above with the Cooldowns rows free above the circle (220 wide, spacing 250, scale 1.25); standard refreshed on 2026-12-22 with the user's interface, party on the left (152 × 40, scale 1.25), consumables in 4 columns, camp, loot and Meter / Healing (290 wide, 25 px rows, scale 1.3) on the right. Sizes are written the first time you enter MINIMAL and positions adapt to your resolution and scale (stuck to their edge or relative to the centre). After that everyone adjusts it to their taste.
- Dark palettes: **SLATE** (ZEN), **INDIGO** (POP), **GUNMETAL**, **CARBON**, **GRAPHITE**, **DARK**, **MONO** (and **NAVY**, ESTELAR's).
- Accent: **cyan** (ZEN), **violet** (POP), orange, red, yellow, green, blue, purple, copper or amber.
- Open-licence (OFL) fonts to choose in STYLE or in the designers: **Barlow** (ZEN), **Nunito** (POP), **Chakra Petch** (TÁCTICO's), **Rajdhani**, **Fira Sans Condensed**, **Archivo Narrow**, **Open Sans Condensed**, **Fira Mono**, **Oswald**, **Barlow Condensed**, **Saira Condensed** and **Share Tech Mono**; font scale and whole-UI scale. Twelve original bar textures (flat, soft, bevel, brushed, lines, grain, carbon, stripes, emboss, dots, scanner, segments) that change instantly.
- **Class icons** (HUB > STYLE > CLASS ICONS, 2026-12-20): a single style for every class icon in Ensō (Player/Target diamond, party preview, nameplates, friend alerts and the meter), live and with seven sample classes per style. **Per panel** (the usual one in each place), Blizzard squares, circles, spells and emblems. If you have **JiberishIcons** installed all its styles appear too (Fabled, Realm, Pixels, Regalia, Myth… and the specialization one) with their artist's name: they are read live from that addon through its API, without copying or bundling its art. Other packs can be added with `HUI:RegisterIconPack`.
- Original bar textures: soft, bevel, brushed, lines, grain.
- **ANIMATIONS** (HUB › STYLE › ANIMATIONS, **ZEN** and **POP** only): the "water and ink" theme, water and brush movement, no glows. Each style keeps its own settings, everything is on by default and everything can be switched off; changes apply instantly.
  - **ANIMATIONS**: the general switch (when off, nothing runs).
  - Effects, each one on its own: **FLOWING HEALTH** (health, power, experience and professions), **DAMAGE TRAIL**, **CIRCLE BRUSHSTROKE**, **BRUSH TIP**, **FADES**, **RESOURCE DROPS**, **PRESS RIPPLE**, **INK ON COOLDOWNS** and **STROKE ON PROCS**.
  - **INTENSITY**: slider from 1 (soft) to 5 (strong), **3** by default.
  - **SPEED**: **SLOW** (default) / NORMAL.

### Unit frames

| Panel | What it is |
|---|---|
| **Player / Target** | Player and target. **Each one moves on its own** in MOVE UI (2026-12-22), just like the central circle: its own scale, opacity and position; the first time they stay where they were, the layouts bring them back together and SPACING spreads them from their midpoint; `/enso uf reset` puts them back in place and `/enso uf` says where each one is. **ROMBO** style (portrait or class icon in a diamond, health and resource in a wedge with a gradient) or **TACTICAL**. A connecting line between them, health as a number or percentage, incoming heals and absorbs, class resource (combo, runes, essence…), experience, their own auras and cast bar. **Designer** in HUB > UNIT FRAMES (tabs Player · Target · PARTY AND RAID · TOT · PET · FOCUS · BOSSES · CAST BAR · SETTINGS; each designer has the SIZE of the selected frame underneath; in SETTINGS the preview stays fixed on the right). The interface **font** changes live. **Portrait shape**: diamond, circle, square, chamfer, hexagon, shield or wedge, one for all or one per frame: a preview with the real skin, click a piece (portrait, name, level, health text, power, experience, combat, auras, class resource, buffs) to show or hide it (what's off isn't shown in the preview either), resize it or move it (the diamond, texts, level label, combat warning and buffs can also be dragged with the mouse). **BUFFS and DEBUFFS on Player and Target**: separate pieces, each with its position (above, below, to one side or inside), size, offset, timer, **PER ROW** (1-20), **ROWS** (1-5) and which way they **GROW** (left/right; outwards or towards the frame). On Player your buffs replace Buffs (right click = cancel) and debuffs are off by default (turning them on hides Blizzard's debuffs at the top right; on Retail private boss auras appear in two slots next to the block, and on Forever, in combat, you see Blizzard's frame in the block's place because the game doesn't allow reading the auras); on Target, on enemies, only your debuffs if you want. The preview places them exactly as in game (where the client doesn't allow growing upwards, the height of all rows is reserved: with 1 row they hug the frame). **Cast bar designer** (Player, Target and Focus, in their own tab; not shown in the Player/Target preview): icon, spell, time, shield and bar can be shown, resized and moved. **Per-frame look**: in each designer, the font and bar texture are chosen just for that frame (Player, Target, each cast bar, party, raid, ToT...); LIKE STYLE follows the whole interface. |
| Crest and dragon | In ROMBO style, a **class crest** around players' diamond and a **rank dragon** for rare (silver), elite (gold), rare elite (silver → gold) and boss (red, 3 horns) NPCs, with or without a wing. |
| Elite / rare / boss | On Target, the **game's elite dragon** (the one on Blizzard's nameplates) in the corner of the portrait: gold for elite and boss (bigger), silver for rare elite and a silver star for rare. It can be moved, enlarged or hidden in the Target designer (ELITE piece). The frame border takes the classification's colour. |
| **Focus** | Focus. |
| ToT / PET | Target of target and pet (with its happiness on Forever). Together with bosses (Boss frames) and focus, in the **OTHER FRAMES** designer in HUB > UNIT FRAMES. |
| **Party** | Party with two designs per style. **ZEN:** LINE (no box, thin bar under the name) or CANVAS (the whole tile is the health bar). **POP:** PANEL (one dark panel with rows) or CAPSULE (circle and capsule). PREVIOUS keeps the 1.9.1 frames, with anything you had moved. Your target has a white border and debuffs you can dispel tint the frame. **Designer** in HUB > UNIT FRAMES > PARTY AND RAID: the DESIGN, and name, level, role, leader, status, percentage, health number, health, resource, dispellables and buffs (off by default; position, timer and only yours) can be shown or hidden, resized and dragged. The preview shows all 5 party members so you can see PARTY SPACING (the first one is the one being edited). |
| **Raid / Big raid** | Raid up to 20 and from 21 to 40, with Blizzard's secure templates. Each picks its own DESIGN, the same ones as Party, in the same designer. In the new ones, every column is a real group with its number and only healers show their resource (you can change it). MEMBER SPACING and GROUP SPACING (per RD) bring rows and columns closer or further apart. |
| Nameplates | Ensō's own nameplates, already designed for your style. **ZEN:** a thin bar with level, name and percentage above it. **POP:** a rounded bar with the percentage inside and the level in a circle. The border and the dragon show the rank (gold for elite, silver for rare elite and rare, red for boss) and your target gets a white border. They show the cast (orange if you can interrupt it, grey with stripes and a shield if not) and who it targets, your debuffs, buffs you can remove, crowd control on its own, the raid mark, the quest `!` with its progress and threat colours in a group. Friendlies show only their name and guild. They are on in a new installation; if you were already using Ensō, it asks you once. They stay off while another nameplate addon is active (MF Nameplates, Plater, Platynator…). **HUB > NAMEPLATES** has **QUICK SETTINGS** (size, health text, debuffs, friendlies and stacking) and a **DESIGNER** to change each piece per unit type by dragging it in the preview, with copy, undo and reset. Friendly nameplates in dungeons and raids are always the game's own. **Priority colours:** casters, bosses and lieutenants get their own colour in dungeons and raids (or always, or never). **Interrupt warning:** the health bar is tinted by casts you can interrupt, with another colour if the game marks them as important. |
| Cast bars | Their own for Player and Target, with the spell icon in a diamond and an interrupt warning. |

> In **ZEN** and **POP**, Player's power and class resource sit with the Cooldowns rows by default. To move them back to Player: **HUB › Cooldowns › RESOURCES** › POWER and CLASS RESOURCE = PLAYER.

### Action and combat

| Panel | What it is |
|---|---|
| **Console** | *(Not shown in ZEN or POP: there bars 1 and 2 stand alone — in POP with their **Bar 1** / **Bar 2** label and backdrop, like Console — and the APPS key sits on the minimap.)* Central console: action bars (Blizzard's real buttons), pages, mount, map and bag shortcuts (the hearthstone moved to Data bar). The BANK A / BANK B labels only appear in TÁCTICO; in layouts A / B the banks hug the row of keys (the free space stays on top) and by default only the **APPS** key remains, tucked into the bottom-left corner of the minimap (small, on a dark circle; the expansion button moves to the right). Its shortcut panel (Apps) is a grid of icons (up to 6 per row) with the addon name on mouseover, and opens downwards if the minimap is at the top (everything else is in the Data bar micro menu; HUB > BARS > Console KEYS = ALL brings them back). Experience no longer lives here: level and % are in Data bar's **XP** cell, and on mouseover you get XP, rested, XP/hour, time to level, time at this level, session and kills to level (the cell is hidden at max level). Each button's key is abbreviated (M4, S1, Ins…) and its font, like the charges', grows with BUTTON SIZE. |
| **Console MOUNT** | In **HUB › MOUNTS** you mark your mounts in three tabs, **GROUND**, **FLYING** and **AQUATIC** (with search and "mark favourites"); clicking one opens **Mount** alongside with its 3D model so you can recognise it. The MOUNT button picks a random aquatic one if you're swimming, a flying one where you can fly and a ground one everywhere else; if a type is empty it uses another, and with none marked, your Blizzard favourites. Shamans and druids still use their form where you can't mount. |
| **Console layouts** | **CLASSIC**, **A · COMPACT**, **B · LARGE** (in A and B the minimap goes inside the console; in B the keys hug the banks) and **WINGS** (keys only, bigger (44) and with a readable name, in one row plus the XP strip; bars 1 and 2 go to their panels and the minimap to its spot). When you change layout the other panels rearrange themselves: each layout remembers its positions and the first time it applies your layout (or **SHIFT ONLY**: your positions, moving whatever is above the console). One Ctrl+Z undoes it. |
| **"Enso" layouts (Edit Mode)** | An account-wide Edit Mode layout for each Console layout (**Enso Clasico**, **Enso A**, **Enso B**); when you change layout its own is activated. They place what still belongs to Blizzard next to your panels: Cooldown Manager between Player and Target, encounter bar, quest tracker (Objectives: under the minimap in CLASSIC, under the debuffs in A/B), debuffs under the buffs, chat above Data bar, talking head and vehicle seat; bars 1-8 at 12 icons. What you move by hand in Edit Mode is respected; **BACK TO MY LAYOUT** reactivates yours. |
| **Data bar at the bottom** | The data bar sits on the bottom edge, from side to side: on the left your professions, performance, friends, guild and gold; the clock in the centre (if the left side reaches it, it slides right instead of overlapping); on the right item level, durability, volume, hearth and the micro menu (specialization and position, off by default). Everything at the bottom rests on top of it and the top stays clear. HUB › BARS › Data bar lets you put it back at the top. |
| **Quickdraw** | *Quickdraw*: a ring of actions on one key (hold, aim at a diamond, release). |
| **CLICK CAST** | Spells, macros or actions bound to mouse buttons or keys over the frames. |
| **Cooldowns** | Cooldown manager (2026-12-22): it dresses Blizzard's (which spells go in each row is still decided by its manager) in the style's skin: MINIMAL rounded icons on a black edge, TÁCTICO squares with a border, ALEGRE "candy", ESTELAR cut corners; the proc is an edge in the style's colour, with no glow; the cooldown sweep follows the same shape. It places the rows itself **ON THE CIRCLE** (with ZEN's or POP's central circle, tracked buffs above and below the utilities and then the essentials; without the circle, under Player/Target with the buffs above) or **FREE** (MOVE UI), each row on its own; dragging a row in MOVE UI frees it and the rows resting on it follow. Its own page **HUB › Cooldowns**: a preview with your spells (each strip says whether the row is on the circle or free, in red if Blizzard hides it) and the selected row in three blocks: **WHERE IT GOES** (Cooldowns PLACES IT, **PLACE** on the circle or free, **DIRECTION** horizontal or vertical, GROWS FROM), **ICONS** (SIZE, SPACING, PER ROW, TIMER FONT, **CHARGES FONT**, **SHAPE** like the style, square or round, on reload) and **WHEN IT SHOWS** (SHOW always / in combat / with an enemy, **OUT OF COMBAT** with opacity from 0 to 100 %, OUT OF RANGE and NO RESOURCE, TIMER), plus **COPY THIS ROW TO THE OTHERS**. On top a red warning if the manager is off or Edit Mode hides the row. Below, **ALL TO THE CIRCLE**, STYLE and RESET; Blizzard's manager is turned on and opened from there. Tracked bars are only dressed (Edit Mode places them). Works on Retail and Forever. |
| **Meter** | Its own damage meter on Blizzard's API (Retail). In HUB › UTILITIES: size, width, row height, number of rows, font and its size, bar texture, icons and a test view. **Healing** is a second window with **healing** alongside (the first time to the left of Meter; it moves on its own in MOVE UI and picks its own type and segment); remove it with **HEALING BESIDE IT** in the same options. |
| **Combat text** | Its own combat text: damage and heals taken, avoids, entering and leaving combat. |
| **Combat timer / Extra 1** | Combat timer; zone ability and extra action button. |
| **Raid CDs** | Battle resurrections and Bloodlust in raids (Retail). |
| **Mythic+** | Mythic+ timer with chests and enemy forces (Retail). In a key it hides Blizzard's objective tracker (it repeats it) and brings it back when you leave. |
| **Vigor** | Skyriding vigor (Retail). |
| **Threat · Swing · Aspect · Ammo** | Threat (in ZEN and POP it goes in the central circle and Threat is hidden unless KEEP Threat), swing and auto shot, aspect or form and poisons, and ammo (Forever; a single-piece thrown weapon shows its durability, with no warnings; in ZEN with no box: round icon with a ring, large white number with an outline and a thin bar in the state colour). |
| **Breath** | Breath, fatigue and feign death. One design per style; amber and red when time runs low. Size in UTILITIES. |

#### Cooldowns › RESOURCES (ZEN and POP)

By default, **POWER** and **CLASS RESOURCE** sit with the Cooldowns rows. In **HUB › Cooldowns › RESOURCES**:

- **POWER**: COOLDOWNS / PLAYER / LOOSE (moved in MOVE UI as "Power").
- **CLASS RESOURCE**: COOLDOWNS / CIRCLE / PLAYER (the circle's dots only show with CIRCLE and the central circle turned on).
- **POSITION** ABOVE / BELOW the rows (with loose rows, as in the ZEN standard, BELOW by default; ABOVE rests on the loose row and follows it) · **TEXT** NUMBER / % / NONE · **WIDTH** LIKE THE ROWS (with vertical essential rows, the custom width) / CUSTOM · **POWER HEIGHT** and **CLASS RESOURCE HEIGHT**.
- **WHEN IT SHOWS** (always, in combat or with an enemy) and **OUT OF COMBAT** (opacity), like the rows.
- If Blizzard's cooldown manager is off or hidden, or Cooldowns is disabled in MODULES, whatever was set to COOLDOWNS goes back to Player.

### Items and character

| Panel | What it is |
|---|---|
| **Inventory** | Its own bag: all bags in one window, search, sort and new items. **Category sidebar** (All, Pinned, Recent, Gear, Ammo, Consumables, Professions, Trade, Quest, Other, Junk, Reagents) with counts: click filters, right click renames, hides (goes to Other) or moves up/down. Three **views** (header button): **COMPACT** (category blocks packed into bands), **GRID** (sections with FREE slots) and **LIST** (rows with icon, name, level, type, count and price; click a column to sort, right click to pick columns). **Modes** in the header: pin (Pinned on top), protect (padlock: can't be sold, deleted or dropped on vendor, mail, trade, auction house or scrapper), junk (coins: sold with the greys) and **quick actions** (open, pick locks, disenchant, prospect or mill; secure button, out of combat only). **KEEP LAYOUT WHEN TAKING OUT** keeps the gaps until you close the bag. Footer: equipped bags, free / total, currencies marked for the backpack, junk value with SELL JUNK, REPAIR at the vendor and gold. **CUSTOMIZE** (gear): categories (show, order), view, columns, slot size and sell junk when opening the vendor. In MINIMAL the slots are rounded with the quality ring. Categories: gear by slot, consumables by type, one section for each of your professions (ore to Mining, bars to Blacksmithing), RECIPES, QUEST only for real quest items. The bank uses the same categories. |
| **Bank** | Its own character and warband bank. |
| **Character / Inspect** | Character and inspect panel: item level, tier set, stat priority, sets, titles, currencies, reputation and alts. With the *ClassCodex* addon installed, it adds the **CODEX** tab (class guide, talents, gear). |
| **Alt items** | What each character carries (bags, bank, equipped, mail, warband), in the tooltip and with `/enso search`. |
| **Marks** | Target marks for tanks: skull, cross, square, moon, triangle, diamond, circle and star in one click (right click: world marker of the same colour) and CLR to remove them. Works in combat and only appears in a group or inside dungeons and raids. The mark shows above the portrait of Player, Target, ToT, pet, focus, bosses and party, and above each raid member. |
| **Consumables · Reminders** | Consumables and buff and consumable reminders; Reminders only appears in dungeons (M+ too) and raids. Whetstones, weightstones, oils and poisons (on Forever also the ones the game classes as trade goods): onto the weapon in one click (click = main hand, right click = off hand) or by opening Character with the valid pieces marked ("APPLY HERE"; HUB > CONSUMABLES > APPLY TO A PIECE). |
| **Loot · Group loot · Loot log** | Loot window, group rolls (size and test in HUB › UTILITIES) and a loot log with gold per hour. |
| Vendor | Wide vendor (20 items per page), bulk buy with Alt + click and already-known items in green (**Known**). |
| **Professions (in Data bar)** | The two primary ones with their progress bar (nothing on mouseover); clicking the arrow unfolds the secondary ones (cooking, fishing, archaeology). Click: open the profession (fishing: fish); right click: its second skill. Without Data bar they go back to the Professions panel. Required skill on gathering nodes (Forever). |
| **Workshop** | Professions with a single key: chain disenchanting, milling and prospecting by stacks (Retail), a recipe queue with its materials, and notices. Protected, pinned and equipment set items never enter the list, and it closes by itself in combat. `/enso workshop`, with `disenchant`, `mill`, `queue` or `notices` to go straight to a tab. |
| **Mount** | Utility mounts (auction house and vendor) in one click. Retail only (those mounts don't exist on Forever). |
| **Auction house upgrades** | Forever only: a tab in the auction house that opens and scans by itself when you arrive (no 15-minute wait; can be turned off), with the items that upgrade your character, their net cost and whether your gold covers them (setting aside training and mount), a tooltip line and a column in the search. Click an item to open it in Blizzard's buy view, where you confirm. It never buys on its own. `/enso upgrades`; settings in HUB › UPGRADES. |

### Navigation and world

| Panel | What it is |
|---|---|
| **Data bar** | Data bar: clock, FPS and latency, friends and guild (secure click: opens their window), gold (on Retail the cell is called **CURRENCY**: it shows your gold and, on mouseover, the gold of all your characters, crests and the season's other currencies; there's no separate emblems cell any more), **XP** (level and % with a small progress bar and rested behind it, with full detail on mouseover; only while levelling), emblems, item level, durability, volume, specialization and position (these two off by default: turn them on in the designer) and **HOME** (the hearthstone, formerly on Console: no label, your home's name acts as the label and, on cooldown, the time in amber on a second line under the name —in ZEN beside it, the cell widens—; click = use it, random or the pinned one; right click = hearthstones and teleports), plus professions and the micro menu. In ALEGRE, ESTELAR and MINIMAL it no longer has the "Data bar" label (the name shows in MOVE UI). **Designer** in HUB > GENERAL > Data bar (v2, 2026-12-22): the three lanes LEFT, CENTER and RIGHT show each cell with its icon and current value, as on the bar; drag them to change order and side, and drag them to **HIDDEN** to remove them (or right click); from HIDDEN drag them back. Hovering a cell highlights it on the real bar. Per cell: SHOW, ICON, LABEL, FORMAT (clock 24 H / 12 H / with seconds; performance FPS + MS / FPS / MS; gold full / gold only), WIDTH, SIDE and BEFORE / AFTER. The **BAR**: position, VISIBILITY (always / out of combat / on mouseover), BACKDROP (0-100), FONT (+/-), HEIGHT (on reload) and **TEMPLATES** (FULL, ESSENTIAL, MINIMAL: they only change which cells are shown). |
| **Minimap** | Square minimap with the zone and an apps button. It remembers the active tracking (Find Minerals, Find Herbs…) and turns it back on after /reload (Forever turns it off on reload). |
| **Menu** | Micro menu: inside Data bar when it's at the bottom; in its own panel if Data bar is at the top. |
| **Chat** | Chat with its own look, ready-made tabs and alerts. **Text** in HUB > CHAT > FONT: font, size, bold, italic, outline, shadow and line spacing, with a live sample. Whispers and guild alert more: the tab is painted in the channel colour (pink / green) with the unread count and pulses 3 times, its own sound for each (with pauses so it doesn't nag, and guild silent in combat), a pop-up alert with the Friends online design (whisper if you can't see it; guild always, only when you're named or never) and your name highlighted in guild chat. Options and tests in HUB > CHAT > ALERTS: WHISPER AND GUILD. Other channels keep the small LED. |
| **Objectives** | Its own quest list in **ZEN** (no backdrop, one circle per quest on the same axis) and **POP** (a quiet panel with a medallion and thin bars). At the top, larger, the **highlighted quest**: the last one that progressed, or the one you pin with a click; a soft gleam travels along its circle. Below it, the quests in your zone with their objective, those in other zones dimmer, and the ones ready to turn in with the place. **Click** pins or unpins, **right-click** opens the menu (details, track on map, share, untrack), **Shift-click** links it in chat or untracks it, and a click on the header collapses the list. Up to three buttons with quest items, notices for new quests or quests completed remotely, countdowns, and the mouse wheel when it doesn't fit. **Now** shows what is happening: timed quests (even if you don't track them or only have to turn them in; under 10 minutes they get highlighted on their own, and the last one turns red), zone events and nearby world quests. Inside a dungeon or a staged event, the **stage** takes the highlighted spot, with its objectives and its clock. In combat only the highlighted quest, those under Now and those in your zone stay. Stages with their own panel (delves, keystones…), achievements and recipes remain in Blizzard's tracker, underneath, in Ensō's style. Everything is adjusted in HUB > OBJECTIVES (`/enso objectives`): size, font, content and **who shows your quests** (Ensō, Blizzard in Ensō style or Blizzard untouched). With Kaliel's Tracker, Questie, Sorha Quest Log or EllesmereUI's tracker active, Ensō steps aside. TÁCTICO and ESTELAR keep Blizzard's. |
| **Tooltips** | Tooltips with class or reaction colour, guild and target. They appear on their fixed (movable) anchor; next to the cursor is optional. Over an action bar button they show its bound key (can be turned off). **TOOLTIP SIZE** in HUB > GENERAL (0.8-1.6, live). |
| **Buffs / Debuffs** | Yours, on your frame or in their own panel (HUB > UNIT FRAMES > BUFFS AND DEBUFFS): place, size, icons per row, rows, direction and time. Debuffs can also stay in the game's frame. |
| **Skins** | Blizzard windows with the UI's look (game menu, map and more). |
| **Auto quests** | Automatic quests: accept and turn in. Keys for dialogues (SPACE accepts or continues). |
| Cutscenes | Skip cinematics you've already seen and control the talking head. |
| **Friends online** | Friend online alert, with one design per style. Replaces Blizzard's online and offline alert (it comes back when you turn this off). Size in UTILITIES; placed in MOVE UI. |
| Level up | Alert with the stats gained. |

### Utilities

| Panel | What it is |
|---|---|
| **HUB** | Settings panel for the whole addon. |
| **Unlock mode** | Move mode: grid, snapping, undo, per-panel scale (grows from the centre, without shifting) and opacity, layouts and profiles A / B / C. **Coordinates** of the selected panel in a small box attached to it (above, or below if it doesn't fit): X (its centre from the centre of the screen) and Y (its base from the bottom) can be typed; Enter applies, Tab moves to the other, Esc leaves it as it was (Ctrl+Z undoes). |
| **Rest screen** | When you go away (not inside dungeons or raids): your character, the time and what is waiting. Turned off in MODULES. |
| **Drawer** | *Drawer*: calendar and reminders, timer, volume, CPU and memory. |
| **Arcade** | Mini-games for your flights: they open when you take off (AUTO key) and close when you arrive. **Griffin**, a 16-bit shoot 'em up: arrows, WASD or mouse; it fires on its own; Space or click drops a bomb; P pauses. **Snake**: arrows or WASD; Space runs. **Stack**: up turns, down lowers, Space drops, C holds. Change the size with − / + in the header or Ctrl + mouse wheel. In combat it hides and pauses. |
| **Camp** | One-click camp (Forever). |
| Fishing | Double right click to fish with the equipped pole (Forever). |
| Ranks | Automatically swaps spell ranks on the bars when you learn a new one (Forever). |
| **Highlight** | Highlights reactive abilities on the bars (Forever): the ones that stay grey until something happens (Revenge, Overpower, Execute, Victory Rush, Riposte, Counterattack, Mongoose Bite, Hammer of Wrath) are marked while usable and not on cooldown. It also searches your spellbook on its own for the ones that say "Only usable after…" (Forever's own included). In HUB > BARS > Highlight a grid with your class's: click to turn each one off or on, and add more by dropping an ability from the spellbook on the + box or typing its name or id (right click removes them). `/enso rs` lists the spells on your bars and whether they're grey right now. Buff procs don't change the grey and are left out. No glows: a blinking amber frame (TÁCTICO), a pulsing yellow ring (ALEGRE) or cyan corners that close in (ESTELAR). Turned off in HUB > BARS or in MODULES. |
| **Class** | Class panel (Forever only), in all 4 styles (MINIMAL with no box: rounded-corner icons, thin bars and white text with an outline): pet care, aspects, hunter's mark with the auto shot bar, traps, tracking and ammo (hunter); shards, curses (marks the one on the target), your damage on the target with its timer (MISSING in red), Drain Soul (lights up under 25 %), soulstone (on whom and how long it has left, or a warning), mana with Life Tap, summons and stones (warlock); big stances with the rage you keep and each stance's abilities (warrior); auras, seals and blessings (paladin); totems by element (shaman); forms, mana and combo (druid); combo, energy tick and poisons (rogue); conjure, teleports and portals (mage); buffs (priest). Moves in MOVE UI; turned off in MODULES or in BARS. The pet (UF frame and Pet bar) stays separate, as always; in MINIMAL, Pet is centred above bars 1 and 2. Its own designer in HUB > CLASS PANEL: a preview with your class's sections; each can be shown or hidden, with or without a label, with its size, buttons per row, height, order (up / down) and individual hidden buttons; width, font and **size** of the whole panel (scale, the same as the mouse wheel in MOVE UI). The mouse wheel over a section changes its size. |
| Mail | **ALTS** button to send to your characters in one click. |
| **Stats** | Secondary stats box: critical strike, haste, mastery and versatility (plus leech, avoidance and speed if you have them) on Retail; on Forever by class (ranged attack power, crit, hit and weapon speed for hunters). Always, only in combat or off; moves in MOVE UI. Its **SIZE** (and Range's and Deaths') is changed in HUB › UTILITIES, in PANELS or with the mouse wheel in MOVE UI. |
| **Range** | Distance to the target worked out from your own spells: "30-35" = between 30 and 35 yards (green in melee, red out of range). With a target, only in combat or off; MOVE UI. |
| **Deaths** | Centre-screen alert "SO-AND-SO HAS DIED" when someone in your party (or the raid too) dies, in their class colour. |
| Conveniences | In HUB › AUTOMATION: automatically accept the bind-on-pickup window; hide red errors (in combat or always, except the useful ones), tutorials and the boss-kill banner; accept resurrection automatically (out of combat or always); move Blizzard windows with **Shift + drag** (stays) or **Ctrl + drag** (until closed); item level in the list when swapping a piece; automatically remove the costumes you choose from your buffs; combat log only in M+ and raids (or heroics on Forever); keystone slotted automatically into the pedestal and double click to sign up in the group finder with the saved note (Retail). |

---

## Commands

All of them start with **`/enso`**. Type just `/enso` to open the settings.

| Command | What it does |
|---|---|
| `/enso` · `/enso config` | Open HUB (settings) |
| `/enso install` | Open the installer |
| `/enso restore` | Backup: put the interface back as it was before Ensō, or wake it up |
| `/enso template save` · `export` | Save your arrangement as the role template · print it in chat |
| `/enso unlock` · `/enso lock` · `/enso reset` | Move panels · lock them · reset positions |
| `/enso kb` | Bind keys by hovering over the bars |
| `/enso rest` | See the rest screen |
| `/enso news` | See what's new in the latest version |
| `/enso click` | Set up *click cast* |
| `/enso qd` | Fill the Quickdraw ring |
| `/enso bags` · `/enso char` · `/enso drawer` · `/enso arcade` | Open Inventory, Character, Drawer or Arcade |
| `/enso arcade griffin` · `snake` · `stack` | Open a mini-game directly |
| `/enso workshop` · `queue` · `notices` | Profession workshop · its queue · its notices |
| `/enso search <text>` | Search for an item across all your characters |
| `/enso chat` | Create the Party / Whisper / Guild / Loot tabs |
| `/enso chatfont` | Toggle the chat font between the UI's and Blizzard's |
| `/enso np` | Turn the nameplates on or off (after a reload) |
| `/enso cdm center` | Centre the Cooldown Manager over Player / Target |
| `/enso cx classic` · `a` · `b` | Change the Console layout (and rearrange the panels) |
| `/enso editmode` · `restore` · `off` | Refresh the "Enso" Edit Mode layout · go back to your layout · stop syncing |
| `/enso ct` · `/enso ct on` | Test the combat text · turn on the game's (Combat text needs it) |
| `/enso loot test · gph · reset` | Loot log: test, gold per hour, reset |
| `/enso reminders instance · always · off · test` | Reminders |
| `/enso bf` | Diagnostics for Buffs |
| `/enso raid instance · always · off` | Raid CDs (resurrections and lust) |
| `/enso toast on · off` | Friend alert |
| `/enso test <party · boss · …>` | Test modes to see the frames without a group |
| `/enso bank cols N` | Bank columns (8 to 20) |
| `/enso consumables reset` · `/enso mounts reset` | Reset Consumables or Mount |
| `/enso ammo <amber> <red>` · `/enso swing test` · `/enso fishing` · `/enso camp` | Forever utilities |
| `/enso perf` | Measure the addon's CPU usage |
| `/enso blocked` | Actions blocked by the game ("Interface action failed because of an AddOn"): which addon and which function, with the time and whether it was in combat. When it happens there's also a chat warning |

> Every command has an English and a Spanish name, and both work in any client: `/enso bags` or `/enso bolsas`, `/enso unlock` or `/enso mover`. `/enso help` lists them.

---

## Key bindings

In **HUB › KEYBINDS** you see your bars with the key of every button: click one and press the key you want (mouse buttons and the wheel work too), right-click clears it. There, or in **Options › Keybindings › Ensō**, you can bind keys to:

- open the settings (HUB);
- move mode (Unlock mode);
- Drawer and apps;
- copy chat;
- teleports;
- quick key binding;
- camp (Camp, Forever);
- the Quickdraw ring;
- profession workshop: next step.

---

## Updating and uninstalling

**Updating**
1. Close the game.
2. Download the new ZIP (or use `git pull`).
3. Replace the `AddOns\Enso` folder with the new one. **Don't delete** the `WTF` folder, which holds your settings.
4. Start the game.

**Uninstalling**
1. **Before deleting it**, use **HUB › BACKUP › PUT EVERYTHING BACK** (or `/enso restore`) and log in once with each character. A deleted addon can no longer undo anything: if you skip this, the "Enso …" Edit Mode layout, the scale and the bars stay as they are. Fix it by hand in Esc › Edit Mode and in Options, or by installing Ensō again.
2. Close the game and delete the `Interface\AddOns\Enso` folder.
3. Optional: also delete `Enso.lua` in `WTF\Account\<account>\SavedVariables\` to remove the saved settings.

---

## Coming from HardwareUI

Ensō is the same addon with a new name (since 2026-12-23). The folder changes from `HardwareUI` to `Enso`, the main command is `/enso` (`/hui` still works) and key bindings and Edit Mode layouts move over to the new name on their own.

Your settings don't move over on their own, because the game stores settings under the folder name. To keep them, **with the game closed**:

1. Delete the `Interface\AddOns\HardwareUI` folder and put in the new `Interface\AddOns\Enso`.
2. In `WTF\Account\<account>\SavedVariables\` copy `HardwareUI.lua` as `Enso.lua`.
3. Open `Enso.lua` in a text editor and replace `HardwareUIDB` with `EnsoDB` and `HardwareUI_` with `Enso_`.
4. Do the same with each character's `HardwareUI.lua` (`WTF\Account\<account>\<realm>\<character>\SavedVariables\`), replacing `HardwareUICharDB` with `EnsoCharDB`.

---

## FAQ

**The addon doesn't show up in the AddOns list.**
The folder isn't called exactly `Enso`, or there's a folder inside another folder. Check step 6 of the installation.

**It shows as "out of date".**
Turn on "Load out of date AddOns" in the AddOns list.

**Buttons are missing from the Console.**
Set every bar to **12 buttons** in Edit Mode and turn them on in Blizzard's action bar options.

**I see green squares or empty textures.**
New files were added while the game was running. Restart the client completely; `/reload` doesn't load new textures.

**Can I use it with other interface addons (ElvUI, etc.)?**
It isn't recommended: Ensō already replaces those parts and both addons would fight over the same frames. You can turn off in **MODULES** any part you want to leave to another addon.

---

## For developers

```
Enso/
├── Enso.toc              Retail 120105 and Forever 16001 interface
├── Core.lua              Startup, database, /enso commands
├── Locale.lua            Texts (Spanish base and English; Spanish on esES/esMX, English otherwise)
├── Widgets.lua · Style.lua · CastBar.lua · Auras.lua · Slant.lua
├── Data/                 Forever reagent data
├── Modules/              One file per module (UF, console, bags…)
├── Media/                Fonts, icons, textures, sounds, logo
├── tools/                Art generators (Python + SVG → TGA)
├── docs/                 Logo, README infographics and their screenshots
└── sync_forever.sh       Copies the addon from _retail_ to _forever_
```

- **Texts:** every visible text is written in Spanish as `L["…"]` and has its English translation in `Locale.lua`.
- **Art:** crests and dragons come from `tools/gen_crests.py` (SVG) and `tools/export_crests_tga.py` (TGA), with `rsvg-convert` and Pillow. The logo comes from `tools/gen_logo_enso.py` (textures and banner) and the infographics, in Spanish and English, from `tools/gen_infografia.py docs/POP.png docs/ZEN.png` (the screenshots are in `docs/`).
- **Water and ink:** the animation art (`Media/Textures/Agua/`) comes from `tools/gen_agua.py` (Pillow).
- **Offline tests:** `lua5.1 tests/run.lua`.
- **Syntax check:** `luac5.1 -p file.lua`.

---

## Credits and licences

- **Ensō** (code and original art): © 2026 Felipe Morales Candia, all rights reserved ([LICENSE](LICENSE)). You may use it to play, read the code and send problems or suggestions through Issues; you may not copy, modify or re-upload it without permission. Versions up to 1.2.1 were released under the MIT licence. The fonts and Lucide icons in this list keep their own licences.
- **Chakra Petch:** © The Chakra Petch Project Authors, [SIL Open Font License 1.1](Media/Fonts/OFL.txt).
- **JiberishIcons** (JiberishUI, LLC and its artists): not bundled with Ensō; if you have it installed, Ensō only shows its icons by reading them from that addon.
- **Rajdhani:** © Indian Type Foundry, [SIL Open Font License 1.1](Media/Fonts/Rajdhani-OFL.txt).
- **Fira Sans Condensed** and **Fira Mono:** © The Mozilla Foundation / Telefonica S.A. / Carrois, [SIL Open Font License 1.1](Media/Fonts/FiraSans-OFL.txt) ([Fira Mono](Media/Fonts/FiraMono-OFL.txt)).
- **Archivo Narrow:** © The Archivo Narrow Project Authors, [SIL Open Font License 1.1](Media/Fonts/ArchivoNarrow-OFL.txt).
- **Open Sans Condensed:** © The Open Sans Project Authors, [SIL Open Font License 1.1](Media/Fonts/OpenSans-OFL.txt).
- **Oswald:** © The Oswald Project Authors, [SIL Open Font License 1.1](Media/Fonts/Oswald-OFL.txt) (weights 500 and 600 fixed from the variable font, with its box adjusted so accents fit).
- **Barlow Condensed:** © The Barlow Project Authors, [SIL Open Font License 1.1](Media/Fonts/BarlowCondensed-OFL.txt).
- **Saira Condensed:** © The Saira Project Authors, reserved name "Saira", [SIL Open Font License 1.1](Media/Fonts/SairaCondensed-OFL.txt).
- **Share Tech Mono:** © Carrois Type Design, reserved name "Share", [SIL Open Font License 1.1](Media/Fonts/ShareTechMono-OFL.txt).
- **Nunito:** © The Nunito Project Authors, [SIL Open Font License 1.1](Media/Fonts/Nunito-OFL.txt).
- **Chat italics:** slanted versions of the fonts in this list, made with `tools/gen_cursiva.py`, under the same licence ([details](Media/Fonts/Cursiva/LICENCIA.txt)).
- **Base icons:** [Lucide](https://lucide.dev), [ISC](Media/Icons/LICENSE-lucide.txt) licence.
- **CODEX** only reads the *ClassCodex* addon's (MIT) data at runtime if you have it installed; it doesn't include its code.

World of Warcraft and Blizzard Entertainment are trademarks of Blizzard Entertainment, Inc. Ensō is a fan project unaffiliated with Blizzard.

---

<p align="center">
  <sub>A project by</sub><br>
  <a href="https://fjmc.cl">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="docs/logo-fjmc-dark.svg">
      <img src="docs/logo-fjmc-light.svg" alt="FJMC" width="140">
    </picture>
  </a>
</p>
