-- Enso · Distribuciones de paneles (modo mover, UM-1)
--
-- Ordenan de una vez los paneles que tengas activos, alineados y centrados.
-- Se miden en el momento (escala incluida), así que se adaptan a lo que esté
-- activado: un panel que no existe (módulo apagado), está oculto en el perfil
-- o es una barra desactivada no ocupa sitio y el resto se recoloca.
--
--   CENTRADO  consola abajo al centro, barras encima, UF-1/UF-2 sobre ellas,
--             grupo y banda a la izquierda sobre el chat.
--   SANADOR   igual, pero el grupo y la banda de hasta 20 van al centro,
--             entre UF-1 y UF-2 (o encima si no caben).
--   ENFOQUE   centro despejado: la barra de lanzamiento propia al centro
--             sobre las barras y UF-1/UF-2 más arriba, a los lados.
--
-- Lo fijo (chat, minimapa, objetivos) no se mueve: se esquiva.
-- Todo en unidades de UIParent; HUI:PlaceFrame convierte a la escala del panel.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L

HUI.ARRANGE_PRESETS = {
	{ id = "CENTER", label = "CENTRADO", tip = "Consola y barras abajo al centro, UF-1 y UF-2 encima, grupo y banda a la izquierda sobre el chat." },
	{ id = "HEALER", label = "SANADOR",  tip = "Como CENTRADO, pero el grupo y la banda (hasta 20) van al centro, entre UF-1 y UF-2." },
	{ id = "FOCUS",  label = "ENFOQUE",  tip = "Centro despejado: tu barra de lanzamiento al centro sobre las barras y UF-1/UF-2 más arriba." },
	{ id = "COMPACT", label = "COMPACTO", tip = "Opción A: CX-1 en B · GRANDE sin hueco; tu lanzamiento y el Cooldown Manager encima, entre UF-1 y UF-2. Posturas, montura y mascota a la izquierda de CX-1." },
	{ id = "WINGS",  label = "ALAS",     tip = "Opción B · tu plantilla: CX-1 fina (solo teclas) y cada panel donde lo dejaste, adaptado a la resolución y la escala. /enso alas guardar la vuelve a capturar." },
	{ id = "MINIMAL", label = "ZEN", tip = "El estándar del estilo ZEN: CX-1 fina abajo, barras 1 y 2 en 6 × 2 a cada lado con las posturas en medio, UF-1 y UF-2 encima con el círculo; grupo a la izquierda, consumibles y medidores a la derecha. Se adapta a tu resolución." },
}
-- Diseño de CX-1 que pide cada distribución (se cambia antes de medir)
local PRESET_CONSOLE = { COMPACT = "B", WINGS = "WINGS", MINIMAL = "NONE" }

local EDGE = HUI.MAG_EDGE or 8 -- margen con el borde de la pantalla
local GAP = 12                -- hueco entre paneles

-- Barras que pueden estar apagadas (Blizzard / Edit Mode): solo cuentan si se ven
local NEEDS_SHOWN = {
	bar1 = true, bar2 = true, bar3 = true, bar8 = true,
	side = true, side2 = true, bar5 = true, bar7 = true,
	stance = true, aspect = true, debuffs = true,
}

-- Margen inferior: IP-1 abajo a todo el ancho ocupa el borde (Core/DataBar)
function HUI:BottomInset()
	local db = self.modules.DataBar
	local bar = db and db.docked and db.bar
	if not bar or (self.layout and self.layout.hidden.databar) then return 0 end
	return (bar:GetHeight() or 0) * self.RelScale(bar)
end

-- Todo se coloca dentro de la ZONA DE JUEGO (HUI:ZoneRect, Setup.lua): W es su
-- ancho y X0 su izquierda en la pantalla. Las cuentas van en coordenadas de la
-- zona; solo se convierten al colocar (Put) y al leer (ZRect).
local W, H
local X0 = 0
local function Measure()
	X0, W = HUI:ZoneRect()
	H = UIParent:GetHeight()
end
local function ToScreen(point, x)
	return point:find("LEFT") and x + X0 or point:find("RIGHT") and x - X0 or x
end
local function Put(f, point, x, y) HUI:PlaceFrame(f, point, ToScreen(point, x), y) end
-- de una posición guardada (unidades del panel) a la zona
local function FromScreen(point, x, s)
	return point:find("LEFT") and x - X0 / s or point:find("RIGHT") and x + X0 / s or x
end
local function ZRect(f)
	local l, b, w, h = HUI:ScreenRect(f)
	if l then return l - X0, b, w, h end
end
local BOT = EDGE -- base de lo que va abajo (EDGE + IP-1 si está abajo)
local moved, used -- paneles movidos · rectángulos ocupados {l, b, r, t}

-- Panel disponible: frame, ancho, alto (unidades de UIParent)
local function Get(key)
	local f = HUI.movables[key]
	-- UF-1/UF-2 sueltos (2026-12-22): "unitframes" es su grupo invisible
	if not f and key == "unitframes" and HUI.UF and HUI.UF.movers then f = HUI.UF.group end
	if not f or f.huiDock or HUI.layout.hidden[key] then return end
	if NEEDS_SHOWN[key] and not f:IsShown() then return end
	-- Mascota: su sitio se reserva aunque ahora no haya mascota (si no, al
	-- aparecer pisaría UF-1/UF-2); salvo que esté apagada en BARS
	if key == "pet" and not f:IsShown() then
		local ab = HUI.modules.ActionBars
		local ok, cfg = pcall(function() return ab:BarCfg("pet") end)
		if ok and cfg and cfg.shown == false then return end
	end
	local s = HUI.RelScale(f)
	local w, h = (f:GetWidth() or 0) * s, (f:GetHeight() or 0) * s
	if w < 2 or h < 2 then return end
	return f, w, h
end

local function Place(key, point, x, y)
	local f, w, h = Get(key)
	if not f then return end
	local UF = HUI.UF
	if UF and f == UF.group and UF.PlaceTrio then
		UF:PlaceTrio(point, ToScreen(point, x), y)
		for _, m in pairs(UF.movers or {}) do moved[#moved + 1] = m end
	else
		Put(f, point, x, y)
		moved[#moved + 1] = f
	end
	local l, b = ZRect(f)
	if l then used[key] = { l, b, l + w, b + h } end
	return w, h
end

-- Apila hacia arriba (dir = 1, y = base) o hacia abajo (dir = -1, y = techo)
-- con el mismo punto de anclaje. Devuelve la siguiente y libre.
local function Stack(keys, point, x, y, dir)
	for _, k in ipairs(keys) do
		local _, h = Place(k, point, x, y)
		if h then y = y + dir * (h + GAP) end
	end
	return y
end

-- Fila horizontal: x es el borde inicial, dir = 1 hacia la derecha, -1 hacia la izquierda
local function Row(keys, point, x, y, dir)
	for _, k in ipairs(keys) do
		local w = Place(k, point, x, y)
		if w then x = x + dir * (w + GAP) end
	end
	return x
end

-- Lo más ancho y lo más alto de varios paneles
local function Size(keys)
	local mw, mh = 0, 0
	for _, k in ipairs(keys) do
		local _, w, h = Get(k)
		if w then mw, mh = math.max(mw, w), math.max(mh, h) end
	end
	return mw, mh
end

-- Base (y) más baja desde "y" en la que un bloque de w × h con su izquierda
-- en "l" no pisa nada de lo ya colocado (sube por encima de lo que choque)
local function FreeY(l, y, w, h)
	for _ = 1, 20 do
		local bumped
		for _, r in pairs(used) do
			if l < r[3] and r[1] < l + w and y < r[4] and r[2] < y + h then
				y, bumped = r[4] + GAP, true
			end
		end
		if not bumped then break end
	end
	if y + h > H - EDGE then return end -- no cabe: que se quede donde se pidió
	return y
end

-- Varios paneles que nunca se ven a la vez (grupo / banda) comparten sitio
-- (anclados abajo a la izquierda; suben si chocan con algo ya colocado)
local function SideSlot(keys, x, y)
	local w, h = Size(keys)
	if w == 0 then return end
	y = FreeY(x, y, w, h) or y
	for _, k in ipairs(keys) do Place(k, "BOTTOMLEFT", x, y) end
end

local function Slot(keys, point, x, y)
	local mw, mh = 0, 0
	for _, k in ipairs(keys) do
		local w, h = Place(k, point, x, y)
		if w then mw, mh = math.max(mw, w), math.max(mh, h) end
	end
	return mw, mh
end

local function Rect(f)
	if f and f:IsShown() then return ZRect(f) end
end

-- Lo que no se mueve y hay que esquivar
local function Obstacles()
	local o = {}
	local chat = HUI.modules.Chat and HUI.modules.Chat.panel or ChatFrame1
	local cl, cb, cw, ch = Rect(chat)
	o.chatTop = cl and (cb + ch) or H * 0.3
	-- El chat sube encima de IP-1 (lo coloca el layout del Edit Mode)
	if cl and cb < BOT then o.chatTop = o.chatTop + (BOT - cb) end
	o.chatRight = cl and (cl + cw) or 440
	-- Con el minimapa dentro de CX-1 (diseños A / B) la esquina superior
	-- derecha queda libre (el MinimapCluster vacío no tiene ratón ni piezas):
	-- AURAS pasa a la esquina
	local nv = HUI.modules.Minimap
	if nv and nv.docked then
		o.mmLeft, o.mmBottom = W - EDGE + GAP, H - EDGE
	else
		local mm = (nv and nv.panel) or MinimapCluster
		local ml, mb = Rect(mm)
		o.mmLeft = math.min(ml or (W - 240), W - EDGE + GAP) -- (puede quedar fuera de la zona)
		o.mmBottom = mb or (H - 260)
	end
	local ob = ns.QuestList and ns.QuestList.anchor or HUI.modules.Objectives and HUI.modules.Objectives.panel or ObjectiveTrackerFrame
	local ol = Rect(ob)
	o.objLeft = ol and math.min(ol, o.mmLeft) or o.mmLeft
	return o
end

-- Hueco libre entre UF-1 y UF-2 (centro de la pantalla, ancho)
local function UFGap()
	local UF = HUI.UF
	if not (UF and UF.player and UF.target and UF.player.holder and UF.target.holder) then return 0 end
	local pl, _, pw = ZRect(UF.player.holder)
	local tl = ZRect(UF.target.holder)
	if not (pl and tl) then return 0 end
	return math.max(0, tl - (pl + pw))
end

---------------------------------------------------------------------------
-- Piezas comunes
---------------------------------------------------------------------------
-- Consola y sus alas. Las barras EX se reparten por su forma:
--   horizontales (anchas)      · centradas encima de CX-1
--   en rejilla (EX de 4 × 3…)  · ala izquierda, pegadas a CX-1
--   verticales (1 columna)     · borde derecho (Edges)
-- Ala izquierda: rejillas y encima PROFESIONES / MONTURAS. Ala derecha:
-- CONSUMIBLES y a su lado CAMPAMENTO con MUNICIÓN / BR-1 encima.
-- Encima de CX-1: barras horizontales y luego POSTURAS + MASCOTA centradas.
-- Devuelve la y libre encima, los bordes de la consola y las verticales.
local FREE_KEYS = { "bar1", "bar2", "bar8", "bar3", "side", "side2", "bar5", "bar7" }

local function BarShape(key)
	local f, w, h = Get(key)
	if not f then return end
	if w < 70 and h > w then return "V" end
	if w <= 320 and h >= 60 then return "GRID" end
	return "H"
end

local function BottomCenter()
	local y = BOT
	local cw, ch = Place("console", "BOTTOM", 0, y)
	cw = cw or 600
	local cl, cr = W / 2 - cw / 2, W / 2 + cw / 2
	if ch then y = y + ch + GAP end

	local wide, grid, vert = {}, {}, {}
	for _, k in ipairs(FREE_KEYS) do
		local shape = BarShape(k)
		if shape == "H" then wide[#wide + 1] = k
		elseif shape == "GRID" then grid[#grid + 1] = k
		elseif shape == "V" then vert[#vert + 1] = k end
	end

	-- Encima: barras anchas centradas, luego posturas + mascota en una fila centrada
	y = Stack(wide, "BOTTOM", 0, y, 1)
	local row, tw = {}, 0
	for _, k in ipairs({ "stance", "aspect", "pet" }) do
		local f, w = Get(k)
		if f then row[#row + 1], tw = k, tw + w end
	end
	if #row > 0 then
		tw = tw + (#row - 1) * GAP
		local _, rh = Size(row)
		Row(row, "BOTTOMLEFT", W / 2 - tw / 2, y, 1)
		y = y + rh + GAP
	end

	-- Ala izquierda
	Row(grid, "BOTTOMRIGHT", (cl - GAP) - W, BOT, -1)
	local _, gh = Size(grid)
	Stack({ "professions", "mountbar" }, "BOTTOMRIGHT", (cl - GAP) - W, BOT + (gh > 0 and (gh + GAP) or 0), 1)

	-- Ala derecha
	local cnW = Place("consumables", "BOTTOMLEFT", cr + GAP, BOT)
	local x2 = cr + GAP + (cnW and (cnW + GAP) or 0)
	Stack({ "camp", "ammo", "raidcds", "markers" }, "BOTTOMLEFT", x2, BOT, 1)
	return y, cl, cr, vert
end

-- Esquina inferior derecha, barras verticales a su izquierda, arriba y derecha
local function Edges(o, vert, lift)
	local x = -EDGE
	local cornerW = Size({ "menu", "queue", "meter", "tooltip" })
	Stack({ "menu", "queue", "meter", "tooltip" }, "BOTTOMRIGHT", x, BOT + (lift or 0), 1)
	if cornerW > 0 then x = x - cornerW - GAP end
	Row(vert or {}, "BOTTOMRIGHT", x, BOT, -1)

	-- Arriba al centro
	Stack({ "databar", "combat", "reminders" }, "TOP", 0, -EDGE, -1)

	-- Arriba a la derecha: auras junto al minimapa, debajo la columna de
	-- información, a la izquierda de los objetivos
	local bx = (o.mmLeft - GAP) - W
	local _, bh = Place("buffs", "TOPRIGHT", bx, -EDGE)
	local top = -EDGE - (bh and (bh + GAP) or 0)
	local _, dh = Place("debuffs", "TOPRIGHT", bx, top)
	top = top - (dh and (dh + GAP) or 0)
	local ix = (o.objLeft - GAP) - W
	Stack({ "mythic", "bosses", "threat", "loot" }, "TOPRIGHT", ix, top, -1)
end

-- UF-1/UF-2 con su base en y; barras de lanzamiento sobre cada marco.
-- castCenter: la propia va al centro (ENFOQUE). Devuelve la y libre encima.
local function UnitFrames(y, castCenter)
	local w, h = Place("unitframes", "BOTTOM", 0, y)
	if not w then return y end
	local top = y + h + GAP
	local ul, ur = W / 2 - w / 2, W / 2 + w / 2
	if not castCenter then Place("cast_player", "BOTTOMLEFT", ul, top) end
	Place("cast_target", "BOTTOMRIGHT", ur - W, top)
	local _, ch = Size({ "cast_player", "cast_target" })
	return top + (ch > 0 and (ch + GAP) or 0)
end

-- Vigor y botón extra: en el hueco central si caben, si no encima
local function CenterExtras(base, above)
	local gw = UFGap()
	local w = Size({ "skyriding", "extra" })
	local y = (w > 0 and w + 2 * GAP <= gw) and base or above
	Stack({ "skyriding", "extra" }, "BOTTOM", 0, y, 1)
end

---------------------------------------------------------------------------
-- Distribuciones
---------------------------------------------------------------------------
local PRESETS = {}

function PRESETS.CENTER(o)
	local y, _, _, vert = BottomCenter()
	local above = UnitFrames(y)
	CenterExtras(y, above)
	-- Grupo y banda: a la izquierda, encima del chat
	SideSlot({ "party", "raid20", "raid40" }, EDGE, o.chatTop + GAP)
	Edges(o, vert)
end

function PRESETS.HEALER(o)
	local y, _, _, vert = BottomCenter()
	-- Grupo y banda de hasta 20 al centro; la de 40 (más ancha) a la izquierda
	local gw, gh = Size({ "party", "raid20" })
	local ufBase = y
	if gw > 0 then
		Slot({ "party", "raid20" }, "BOTTOM", 0, y)
		local ufw = select(2, Get("unitframes")) or 0
		-- ¿Cabe entre UF-1 y UF-2? Si no, los marcos van encima del grupo
		if gw + 2 * GAP > UFGap() or ufw == 0 then ufBase = y + gh + GAP end
	end
	local above = UnitFrames(ufBase)
	CenterExtras(gh > 0 and (y + gh + GAP) or ufBase, above)
	SideSlot({ "raid40" }, EDGE, o.chatTop + GAP)
	Edges(o, vert)
end

function PRESETS.FOCUS(o)
	local y, _, _, vert = BottomCenter()
	-- Tu lanzamiento justo encima de las barras, al centro
	local _, ch = Place("cast_player", "BOTTOM", 0, y)
	if ch then y = y + ch + GAP end
	CenterExtras(y, y)
	local _, eh = Size({ "skyriding", "extra" })
	-- UF-1/UF-2 más arriba (a la altura del tercio inferior), a los lados
	local ufBase = math.max(y + (eh > 0 and (eh + GAP) * 2 or 0), H * 0.28)
	UnitFrames(ufBase, true)
	SideSlot({ "party", "raid20", "raid40" }, EDGE, o.chatTop + GAP)
	Edges(o, vert)
end

---------------------------------------------------------------------------
-- 2026-12-19 · maquetas del tablero «maquetas de distribución»
--   COMPACTO (A) · CX-1 abajo; encima tu lanzamiento (ancho del CDM) y el
--                  CDM entre UF-1 y UF-2 (se separan lo justo); posturas,
--                  montura y mascota a la izquierda de CX-1, consumibles a
--                  la derecha; lanzamiento del objetivo sobre UF-2.
--   ALAS (B)     · CX-1 fina; a cada lado un ala: abajo posturas / montura
--                  (izq.) o consumibles (der.), encima BANK A / BANK B (6×2)
--                  y encima UF-1 / UF-2. En el centro tu lanzamiento sobre
--                  CX-1 y el CDM encima (en el hueco de UF-1/UF-2).
---------------------------------------------------------------------------
local function CDMWidth()
	local function Wd(f, d)
		if not f then return d end
		local w = (f:GetWidth() or 0) * HUI.RelScale(f)
		return w > 4 and w or d
	end
	return math.max(Wd(_G.EssentialCooldownViewer, 340), Wd(_G.UtilityCooldownViewer, 280))
end

-- Separación UF-1 ↔ UF-2 para que entre `inner` (unidades de UIParent) en medio
local function SetUFGap(inner, onlyGrow)
	local UF = HUI.UF
	local g = UF and UF.group
	if not (g and UF.SetGap) then return end
	local s = HUI.RelScale(g)
	if not s or s <= 0 then return end
	local want = inner / s
	local cur = HUI.db.unitframes.gap or 380
	if onlyGrow and cur >= want then return end
	UF:SetGap(want)
end

-- Ala derecha de CX-1 (consumibles y a su lado campamento / munición / BR-1)
local function RightOf(x, y)
	local cnW = Place("consumables", "BOTTOMLEFT", x, y)
	local x2 = x + (cnW and (cnW + GAP) or 0)
	Stack({ "camp", "ammo", "raidcds", "markers" }, "BOTTOMLEFT", x2, y, 1)
end

local function SplitBars()
	local wide, grid, vert = {}, {}, {}
	for _, k in ipairs(FREE_KEYS) do
		if k ~= "bar1" and k ~= "bar2" or not (HUI.ConsoleThin and HUI:ConsoleThin()) then
			local shape = BarShape(k)
			if shape == "H" then wide[#wide + 1] = k
			elseif shape == "GRID" then grid[#grid + 1] = k
			elseif shape == "V" then vert[#vert + 1] = k end
		end
	end
	return wide, grid, vert
end

function PRESETS.COMPACT(o)
	local cw, ch = Place("console", "BOTTOM", 0, BOT)
	cw = cw or 600
	local cl, cr = W / 2 - cw / 2, W / 2 + cw / 2
	local y = BOT + (ch and (ch + GAP) or 0)
	local wide, grid, vert = SplitBars()
	y = Stack(wide, "BOTTOM", 0, y, 1)
	-- Izquierda de CX-1, de abajo arriba: montura, profesiones, posturas
	local lx = (cl - GAP) - W
	local col = { "mountbar", "professions", "stance", "aspect" }
	local colW = Size(col)
	local ly = Stack(col, "BOTTOMRIGHT", lx, BOT, 1)
	-- Mascota: a la izquierda de esa columna si cabe antes del chat; si no, encima
	local _, pw = Get("pet")
	if pw then
		local px = cl - GAP - (colW > 0 and (colW + GAP) or 0)
		if px - pw >= o.chatRight + GAP then Place("pet", "BOTTOMRIGHT", px - W, BOT)
		else Place("pet", "BOTTOMRIGHT", lx, ly) end
	end
	-- Rejillas EX: más a la izquierda, sobre el chat no (suben si chocan)
	Row(grid, "BOTTOMRIGHT", lx, math.max(ly, BOT), -1)
	RightOf(cr + GAP, BOT)
	-- Centro: tu lanzamiento del ancho del CDM, y encima CDM entre UF-1 / UF-2
	local cdmW = CDMWidth()
	local castF, castW, castH = Get("cast_player")
	if castF then
		Place("cast_player", "BOTTOM", 0, y)
		y = y + castH + GAP
	end
	SetUFGap(math.max(cdmW, castW or 0) + 4 * GAP)
	UnitFrames(y, true)
	CenterExtras(y, y)
	SideSlot({ "party", "raid20", "raid40" }, EDGE, o.chatTop + GAP)
	Edges(o, vert)
end

---------------------------------------------------------------------------
-- ALAS = PLANTILLA del usuario (2026-12-19). Lo acomodó a mano en ALAS
-- (2560×1440, escala 0.64) y se guarda tal cual: posición de cada panel (en
-- sus unidades, como db.positions), separación UF-1/UF-2 y barras 1 y 2.
-- /enso alas guardar la vuelve a capturar (con el tamaño exacto de pantalla y
-- el rectángulo de cada panel); si no hay captura vale la de abajo.
-- Al aplicarla en otra resolución o escala (UIParent de otro tamaño), cada
-- panel conserva su relación: cerca de un borde (12 % del ancho) sigue
-- pegado a ese borde; si no, su distancia al CENTRO (comprimida si la
-- pantalla es más estrecha). En vertical: la mitad de abajo se mide desde
-- la base (sobre IP-1) y la de arriba desde el techo.
---------------------------------------------------------------------------
local WINGS_DEFAULT = {
	W = 2133.33, H = 1200, bot = 44, gap = 444,
	bars = { bar1 = { lines = 2, size = 50, gap = 1, buttons = 12 }, bar2 = { lines = 2, size = 50, gap = 1, buttons = 12 } },
	frames = {
		bar1 = { "BOTTOM", -487.78, 224.44 }, bar2 = { "BOTTOM", 487.78, 224.44 }, bar8 = { "BOTTOMLEFT", 1016.47, 1091.76 },
		bosses = { "TOPRIGHT", -229.63, -256.37 }, buffs = { "TOPRIGHT", -251.67, -8.89 },
		cast_focus = { "BOTTOMLEFT", 2240.37, 300.22 }, cast_player = { "BOTTOM", -391.11, 496.67 },
		cast_target = { "BOTTOM", 391.11, 496.67 }, combat = { "TOP", 0, -8.89 },
		combattext = { "BOTTOMLEFT", 1447.04, 548.67 }, console = { "BOTTOM", 0, 48.89 },
		consumables = { "BOTTOMLEFT", 1810.37, 48.89 }, extra = { "BOTTOM", 0, 837.67 },
		friendtoast = { "BOTTOMLEFT", 8.89, 593.67 }, loot = { "BOTTOM", 1042.22, 788.89 },
		lootfeed = { "BOTTOMLEFT", 2169.81, 8.89 }, lootroll = { "BOTTOM", 444.44, 788.89 },
		markers = { "BOTTOMLEFT", 2001.70, 126.22 }, menu = { "BOTTOM", 1344.44, 8.89 },
		meter = { "BOTTOMRIGHT", -8.47, 102.12 }, mountbar = { "BOTTOMRIGHT", -1810.37, 48.89 },
		mythic = { "TOPRIGHT", -237.55, -76.02 }, party = { "BOTTOMLEFT", 0, 310.53 }, pet = { "BOTTOM", 0, 322.22 },
		petmenu = { "BOTTOMLEFT", 1345.54, 334.22 }, professions = { "BOTTOM", -520.00, 8.89 },
		queue = { "BOTTOMRIGHT", -8.89, 48.89 }, raid20 = { "BOTTOMLEFT", 6.35, 299.44 },
		raid40 = { "BOTTOMLEFT", 8.89, 419.22 }, raidcds = { "BOTTOMLEFT", 2001.70, 48.89 },
		reminders = { "TOP", 0, -48.22 }, side = { "BOTTOMLEFT", 2428.24, 583.53 },
		side2 = { "BOTTOMLEFT", 2315.29, 583.53 }, skyriding = { "BOTTOM", 0, 766.33 },
		stance = { "BOTTOM", 0, 322.22 }, tooltip = { "BOTTOM", 1397.78, 188.89 },
		unitfocus = { "BOTTOM", 793.33, 332.22 }, unitframes = { "BOTTOM", 0, 387.22 },
		unitpet = { "BOTTOM", -577.78, 188.89 }, unittot = { "BOTTOMLEFT", 2074.43, 459.56 },
	},
}

local function WingsTemplate() return HUI.db.wingsTemplate or WINGS_DEFAULT end

-- Fracción horizontal / vertical del punto de anclaje (LEFT 0, centro 0.5, RIGHT 1)
local function PointFrac(point)
	local fx = point:find("LEFT") and 0 or point:find("RIGHT") and 1 or 0.5
	local fy = point:find("BOTTOM") and 0 or point:find("TOP") and 1 or 0.5
	return fx, fy
end

-- Captura la distribución actual como plantilla de ALAS
function HUI:SaveWingsTemplate(quiet)
	if InCombatLockdown() then return self:Print(L["No disponible en combate."]) end
	Measure()
	local t = { W = W, H = H, bot = EDGE + self:BottomInset(),
		gap = self.db.unitframes.gap, bars = {}, frames = {} }
	for key, f in pairs(self.movables) do
		local pos = self.db.positions[key]
		if not f.huiDock and type(pos) == "table" and pos[1] and pos[1] == pos[2] and pos[3] and pos[4] then
			local e = { pos[1], FromScreen(pos[1], pos[3], HUI.RelScale(f)), pos[4] }
			local l, b, w, h = ZRect(f)
			if l then e[4], e[5], e[6], e[7] = l, b, w, h end
			t.frames[key] = e
		end
	end
	local ab = self.modules.ActionBars
	if ab and ab.FreeCfg then
		for _, key in ipairs({ "bar1", "bar2" }) do
			local c = ab:FreeCfg(key)
			t.bars[key] = { lines = c.lines, size = c.size, gap = c.gap, buttons = c.buttons }
		end
	end
	self.db.wingsTemplate = t
	if not quiet then self:Print(L["ALAS: distribución guardada como plantilla."]) end
end

-- Aplica una plantilla { W, H, bot, gap, frames = { clave = { punto, x, y [, l, b, w, h] } } }.
-- ui = true: x / y ya van en unidades de UIParent (si no, en las del panel,
-- como db.positions). Misma pantalla: cada panel exacto; otra resolución o
-- escala: cerca de un borde sigue pegado a ese borde, si no relativo al centro.
-- keep: lo relativo al centro no se comprime (cambio de zona de juego).
local function ApplyTemplate(T, ui, keep)
	local RW, RH = T.W or W, T.H or H
	local same = math.abs(RW - W) < 2 and math.abs(RH - H) < 2
	local fx, fy = keep and 1 or math.min(1, W / RW), math.min(1, H / RH)
	local rbot = T.bot or BOT
	-- Separación UF-1 / UF-2 (la de la plantilla, comprimida si hace falta)
	local UF = HUI.UF
	if T.gap and UF and UF.SetGap then UF:SetGap(T.gap * (same and 1 or fx)) end
	-- el grupo de UF primero: colocarlo devuelve UF-1 / UF-2 / círculo a su
	-- sitio de serie, y la plantilla los pone después donde van
	local order = {}
	for key in pairs(T.frames or {}) do if key ~= "unitframes" then order[#order + 1] = key end end
	table.sort(order)
	if T.frames and T.frames.unitframes then table.insert(order, 1, "unitframes") end
	for _, key in ipairs(order) do
		local e = T.frames[key]
		local f, w, h = Get(key)
		if f then
			local s = ui and 1 or HUI.RelScale(f)
			local point, x, y = e[1], e[2] * s, e[3] * s
			if same then
				Place(key, point, x, y)
			else
				-- Rectángulo en la pantalla de la plantilla (capturado o calculado)
				local px, py = PointFrac(point)
				local l, b, w0, h0 = e[4], e[5], e[6], e[7]
				if not l then
					w0, h0 = w, h
					l = RW * px + x - w0 * px
					b = RH * py + y - h0 * py
				end
				-- Horizontal: pegado a un borde o relativo al centro
				local np, nx
				if l <= RW * 0.12 then np, nx = "LEFT", l
				elseif l + w0 >= RW * 0.88 then np, nx = "RIGHT", (l + w0) - RW
				else np, nx = "", ((l + w0 / 2) - RW / 2) * fx end
				-- Vertical: mitad de abajo desde la base, de arriba desde el techo
				local vp, ny
				if b + h0 / 2 < RH / 2 then vp, ny = "BOTTOM", BOT + (b - rbot) * fy
				else vp, ny = "TOP", ((b + h0) - RH) * fy end
				Place(key, (vp .. np ~= "") and (vp .. np) or "CENTER", nx, ny)
			end
		end
	end
end

function PRESETS.WINGS()
	ApplyTemplate(WingsTemplate())
end

---------------------------------------------------------------------------
-- MINIMAL (2026-12-19) · la maqueta del estilo (tablero C). Medidas de la
-- maqueta (1600 × 900) pasadas a UIParent:
--   abajo   · CX-1 fina centrada (sobre IP-1, que va abajo a todo el ancho)
--   encima  · barras 1 y 2 en 6 × 2 a cada lado del centro, posturas y
--             mascota en el hueco; montura / profesiones a la izquierda,
--             consumibles a la derecha
--   encima  · UF-1 · círculo · UF-2 (el CDM lo pone el Edit Mode encima)
--   izq.    · grupo / banda a un tercio de la altura
--   der.    · DM-1 en la esquina y DM-2 a su lado; MK-1 bajo el minimapa
---------------------------------------------------------------------------
-- ESTÁNDAR DE MINIMAL (2026-12-19): la interfaz del usuario tal como la dejó
-- en Forever (2560×1440, UIParent 2730×1536 con escala de juego 0.5 y
-- Enso al 0.95). Posiciones en unidades de UIParent; en otra
-- resolución o escala se adapta como ALAS (bordes / centro).
local MINIMAL_STD = {
	-- 2026-12-22: SIN CX-1, UF-1 / círculo / UF-2 sueltos, minimapa en su
	-- soporte (cxmap), filas de CD-1 sueltas
	W = 2730.67, H = 1536, bot = 40.3, gap = 250,
	frames = {
		ammo = { "BOTTOMLEFT", 1731.5, 196.6 },
		aspect = { "BOTTOMLEFT", 1260.8, 556.6 },
		bar1 = { "BOTTOMLEFT", 1154.9, 47.9 },
		bar2 = { "BOTTOMLEFT", 1154.9, 92.6 },
		bar3 = { "BOTTOMLEFT", 1577.8, 47.9 },
		bar5 = { "BOTTOM", 179.0, 209.0 },
		bar7 = { "BOTTOMRIGHT", -162.0, 122.3 },
		bar8 = { "BOTTOMRIGHT", -122.5, 116.2 },
		bosses = { "BOTTOMLEFT", 2157.0, 950.5 },
		buffs = { "TOPRIGHT", -264.0, -8.0 },
		camp = { "BOTTOMLEFT", 1922.8, 40.3 },
		cast_focus = { "BOTTOM", 786.0, 299.0 },
		cast_player = { "BOTTOMLEFT", 1176.9, 509.2 },
		cast_target = { "BOTTOM", 337.0, 262.0 },
		cd1buff = { "BOTTOMLEFT", 1205.7, 525.0 },
		cd1ess = { "BOTTOM", 0.0, 299.0 },
		cd1uti = { "BOTTOMLEFT", 1186.7, 340.7 },
		classpanel = { "BOTTOMLEFT", 638.0, 47.9 },
		combat = { "BOTTOMLEFT", 1368.0, 1553.8 },
		combattext = { "BOTTOMLEFT", 1298.8, 606.4 },
		console = { "BOTTOMLEFT", 977.3, 47.9 },
		consumables = { "BOTTOMLEFT", 1698.9, 47.9 },
		cxmap = { "BOTTOMLEFT", 2479.9, 1264.0 },
		extra = { "BOTTOMLEFT", 1308.3, 203.7 },
		friendtoast = { "BOTTOMLEFT", 2234.4, 1264.0 },
		levelup = { "BOTTOM", 0.0, 1309.0 },
		loot = { "BOTTOMLEFT", 1685.6, 746.2 },
		lootfeed = { "BOTTOMLEFT", 2181.2, 40.3 },
		lootroll = { "BOTTOM", 591.0, 834.0 },
		markers = { "BOTTOM", -867.0, 358.0 },
		menu = { "BOTTOMRIGHT", -8.0, 32.7 },
		meter = { "BOTTOMLEFT", 2427.6, 176.5 },
		meter2 = { "BOTTOMLEFT", 2124.6, 176.5 },
		mirrortimer = { "BOTTOM", 0.0, 1131.0 },
		mountbar = { "BOTTOMLEFT", 708.4, 92.3 },
		party = { "BOTTOMLEFT", 719.5, 401.3 },
		pet = { "BOTTOM", 0.0, 137.0 },
		petmenu = { "BOTTOMLEFT", 681.1, 758.2 },
		professions = { "BOTTOMRIGHT", -1765.4, 170.1 },
		raid20 = { "BOTTOMLEFT", 16.0, 714.8 },
		raid40 = { "BOTTOMLEFT", 16.0, 714.8 },
		reminders = { "TOP", 0.0, -8.0 },
		side = { "BOTTOMLEFT", 1037.0, 47.9 },
		side2 = { "RIGHT", -425.7, -69.5 },
		stance = { "BOTTOM", -1220.0, 422.0 },
		swing = { "BOTTOMLEFT", 905.3, 505.1 },
		threat = { "BOTTOM", 582.0, 422.0 },
		tooltip = { "BOTTOMLEFT", 2521.7, 256.0 },
		ufcircle = { "BOTTOMLEFT", 1294.1, 377.6 },
		ufplayer = { "BOTTOM", -327.0, 299.0 },
		uftarget = { "BOTTOM", 327.0, 299.0 },
		unitfocus = { "BOTTOMLEFT", 2041.1, 326.4 },
		unitframes = { "BOTTOM", 0.0, 358.0 },
		unitpet = { "BOTTOM", -337.0, 262.0 },
		unittot = { "BOTTOM", 557.0, 299.0 },
	},
}

-- MINIMAL: PT-1 (mascota) centrada justo encima de las barras 1 y 2 (en el
-- estándar quedaba debajo de ellas, tapada; se armó con un paladín sin
-- mascota; 2026-12-21)
function HUI:MinimalPetSpot()
	if InCombatLockdown() or not self.movables then return end
	local f = self.movables.pet
	if not f or f.huiDock or (self.layout and self.layout.hidden.pet) then return end
	local top
	for _, k in ipairs({ "bar1", "bar2", "bar5", "stance" }) do
		local b = self.movables[k]
		if b and b:IsShown() and not (self.layout and self.layout.hidden[k]) then
			local l, bt, _, h = self:ScreenRect(b)
			if l then top = math.max(top or 0, bt + h) end
		end
	end
	if top then self:PlaceFrame(f, "BOTTOM", 0, top + 6) end
end

-- Con las filas de Cooldowns sueltas, RECURSOS ENCIMA chocaría con el
-- círculo: POSICIÓN = DEBAJO (como la migración, RS.FreeRows)
function HUI:MinimalResBelow()
	local RS = self.RS
	local cdb = self.db and self.db.cooldowns
	if not (RS and RS.frame and RS.FreeRows and RS:Active() and cdb) then return end
	local res = cdb.res
	if type(res) ~= "table" or res.pos ~= "TOP" or not RS.FreeRows(cdb) then return end
	res.pos = "BOTTOM"
	RS:Apply()
end

function PRESETS.MINIMAL()
	ApplyTemplate(MINIMAL_STD, true)
	HUI:MinimalPetSpot()
	HUI:MinimalResBelow()
end

-- Ajustes del estándar (tamaños de paneles, marcos y barras): se escriben al
-- cargar, ANTES de crear los módulos, la primera vez que se entra en
-- MINIMAL (o con esta versión del estándar). Luego cada uno los cambia.
local MINIMAL_STD_VERSION = 1
local MINIMAL_SETTINGS = {
	unitframes = {
		width_player = 220, width_target = 220, gap = 250, scalePlayer = 1.25, scaleTarget = 1.25,
		hpHeight_player = 6, hpHeight_target = 6, powerHeight_player = 3, powerHeight_target = 3,
		cast_player = false, classPower = false, totW = 192, petW = 176, petH = 41,
		textOff = { player = { hpText = { -3, 0 } },
			target = { combat = { -116, -55 }, elite = { 119, 0 }, hpText = { 3, 0 } } },
		gd_uf1 = { buffs = { anchor = "TOP", dx = -1, dy = 35, perLine = 8, rows = 3, show = true },
			debuffs = { dy = -2, show = true } },
		gd_uf2 = { buffs = { anchor = "TOP", dx = 6, dy = -118, growV = "IN", show = false },
			debuffs = { anchor = "TOP", dx = 3, dy = -5, growV = "IN" } },
		gd_tot = { portrait = { show = false } },
		minimalInit = 2,
	},
	party = {
		width = 152, height = 40, gap = 0, pwHeight = 4, pwWidth = 35,
		design = { dispel = { dx = 53, dy = -8 }, hp = { dx = 44, dy = 4 }, name = { dx = 32 },
			port = { dx = 51, dy = -2, size = 0.75 }, power = { dx = 49, dy = 9 }, role = { dx = 37 } },
	},
	meter = { width = 290, rowH = 25 },
	consumables = { buttons = 24, lines = 4, orient = "V", size = 30, gap = 4 },
	-- SIN CX-1 para siempre; minimapa de 264
	console = { layout = "NONE", noneAuto = true, mapSize = 264 },
	-- filas de CD-1 sueltas (cada una en su sitio de la plantilla)
	cooldowns = { rows = { ess = { free = true }, uti = { free = true }, buff = { free = true } } },
	circle = { size = 150, warnAt = 90, idleIcon = "CLASS", iconPack = "JI:fabledregalia", petHP = false },
	bars = {
		bar1 = { size = 35, gap = 1, lines = 1, buttons = 12 }, bar2 = { size = 35, gap = 1, lines = 1, buttons = 12 },
		bar3 = { size = 35, gap = 1, lines = 4, buttons = 12 }, bar4 = { size = 35, gap = 4, lines = 4, buttons = 12, orient = "H" },
		bar5 = { size = 32, gap = 4, lines = 1, buttons = 12, shown = false },
	},
	scales = { cast_player = 1.05, classpanel = 0.9, lootroll = 1.5, meter = 1.1, meter2 = 1.1, party = 1.25 },
}
local function Copy(v)
	if type(v) ~= "table" then return v end
	local t = {}
	for k, x in pairs(v) do t[k] = Copy(x) end
	return t
end
function HUI:ApplyMinimalStd()
	local db = self.db
	if not (self.isMinimal and db) or db.minimalStd == MINIMAL_STD_VERSION then return end
	db.minimalStd = MINIMAL_STD_VERSION
	local S = MINIMAL_SETTINGS
	for _, sec in ipairs({ "unitframes", "party", "meter", "consumables", "console", "cooldowns", "circle" }) do
		db[sec] = db[sec] or {}
		for k, v in pairs(S[sec]) do db[sec][k] = Copy(v) end
	end
	-- filas sueltas: RECURSOS ENCIMA chocaría con el círculo (antes de crear
	-- los módulos: sin Apply; la distribución a mano, MinimalResBelow)
	local r = db.cooldowns and db.cooldowns.res
	if type(r) == "table" and r.pos == "TOP" then r.pos = "BOTTOM" end
	db.actionbars = db.actionbars or {}
	db.actionbars.bars = db.actionbars.bars or {}
	for key, c in pairs(S.bars) do
		local b = db.actionbars.bars[key] or {}
		for k, v in pairs(c) do b[k] = v end
		db.actionbars.bars[key] = b
	end
	local l = self.layout
	if l and l.scales then for k, v in pairs(S.scales) do l.scales[k] = v end end
	db.minimalArranged = nil -- y al entrar, las posiciones del estándar
end

-- MINIMAL: barras con las medidas del estándar (MINIMAL_SETTINGS.bars)
function HUI:PrepMinimalBars()
	local ab = self.modules.ActionBars
	if not (ab and ab.FreeCfg) then return end
	-- con barras elegidas en el instalador mandan esas
	if self.db.barPlan and ab.ApplyPlan then return ab:ApplyPlan(self.db.barPlan) end
	for key, c in pairs(MINIMAL_SETTINGS.bars) do
		local cfg = ab:FreeCfg(key)
		for k, v in pairs(c) do cfg[k] = v end
	end
end

-- Al entrar por primera vez en MINIMAL (o tras esta versión) se coloca todo
-- como en la maqueta; luego cada uno lo ajusta (Ctrl+Z lo deshace)
do
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	ev:SetScript("OnEvent", function(f)
		f:UnregisterAllEvents()
		C_Timer.After(4, function()
			if not (HUI.isMinimal and HUI.db and HUI.movables) or HUI:Waiting() then return end
			-- recién salido del instalador: manda la plantilla de rol
			if HUI.db.installPending then
				HUI.db.minimalArranged, HUI.db.minimalPetSpot = 3, 1
				return
			end
			-- (una vez) PT-1 que quedó tapada por las barras 1 y 2
			if HUI.db.minimalArranged == 3 and HUI.db.minimalPetSpot ~= 1 then
				local function Pet()
					if InCombatLockdown() then return C_Timer.After(5, Pet) end
					HUI.db.minimalPetSpot = 1
					HUI:MinimalPetSpot()
				end
				Pet()
			end
			if HUI.db.minimalArranged == 3 then return end
			local function Go()
				if InCombatLockdown() then return C_Timer.After(5, Go) end
				HUI.db.minimalArranged = 3
				HUI.db.minimalPetSpot = 1
				HUI:Arrange("MINIMAL")
			end
			Go()
		end)
	end)
end

---------------------------------------------------------------------------
-- PLANTILLAS POR ROL (instalador): DPS / Tanque (perfil A) y Sanador (B),
-- base 1080 o 1440. Mismo formato que ApplyTemplate, con x / y SIEMPRE en
-- unidades de UIParent (las capturadas también: /enso plantilla exportar las
-- imprime para pegarlas aquí). `scales` (panel → escala) es opcional.
-- Un hueco se deriva: de la otra base y, para
-- Sanador, de la de DPS con el grupo desplazado al centro.
---------------------------------------------------------------------------
HUI.ROLE_TEMPLATES = {
	DPS = { ["1440"] = MINIMAL_STD, ["1080"] = nil },
	HEAL = { ["1440"] = nil, ["1080"] = nil },
}
local ROLE_NAMES = { DPS = "DPS / Tanque", HEAL = "Sanador" }
local CD_ROWS = { "cd1ess", "cd1uti", "cd1buff" }

local function CurrentBase() return HUI.TemplateBase(UIParent:GetHeight()) end

local function CapturedTemplate(role, base)
	local t = HUI.db.roleTemplates
	return t and t[role] and t[role][base]
end

-- plantilla, y si hay que desplazar el grupo (Sanador sin plantilla propia)
function HUI:PickRoleTemplate(role, base)
	local set = self.ROLE_TEMPLATES[role] or {}
	local t = CapturedTemplate(role, base) or set[base] or set[base == "1080" and "1440" or "1080"]
	if t then return t, false end
	if role == "DPS" then return MINIMAL_STD, false end
	return (self:PickRoleTemplate("DPS", base)), true
end

local function Bounds(key)
	local f = Get(key)
	if not f then return end
	local l, b, w, h = ZRect(f)
	if l then return l, b, l + w, b + h end
end

-- Mueve en horizontal un panel ya colocado
local function Shift(key, dx)
	local l, b = Bounds(key)
	if l then Place(key, "BOTTOMLEFT", l + dx, b) end
end

-- Sanador: grupo y banda de hasta 20 al centro encima de las barras; el
-- círculo y los Cooldowns suben lo que haga falta, y Player / Target se abren.
-- Solo mueve posiciones (la separación común de Player / Target no se toca).
local function HealerShift()
	local group = { "party", "raid20" }
	local gw, gh = Size(group)
	if gw == 0 then return end
	local gl, gr = W / 2 - gw / 2, W / 2 + gw / 2
	local y = BOT
	local under = { "console", "bar1", "bar2", "bar3", "bar5", "stance", "aspect", "pet" }
	if HUI.db.barPlan then for _, k in ipairs({ "side", "side2", "bar7", "bar8" }) do under[#under + 1] = k end end
	for _, k in ipairs(under) do
		local l, b, r, t = Bounds(k)
		if l and l < gr and r > gl and b < H / 2 then y = math.max(y, t + GAP) end
	end
	Slot(group, "BOTTOM", 0, y)
	local top = y + gh + GAP
	local _, cb, _, ct = Bounds("ufcircle")
	if cb then
		if cb < top then
			local _, h = Place("ufcircle", "BOTTOM", 0, top)
			ct = top + h
		end
		top = ct + GAP
	end
	Stack({ "cd1ess", "cd1uti", "cd1buff", "cast_player", "extra", "skyriding" }, "BOTTOM", 0, top, 1)
	-- Player y Target (y lo que cuelga de cada uno) a los lados del grupo
	local _, _, pr = Bounds("ufplayer")
	if pr and pr > gl - GAP then
		for _, k in ipairs({ "ufplayer", "unitpet" }) do Shift(k, gl - GAP - pr) end
	end
	local tl = Bounds("uftarget")
	if tl and tl < gr + GAP then
		for _, k in ipairs({ "uftarget", "cast_target", "unittot" }) do Shift(k, gr + GAP - tl) end
	end
end

---------------------------------------------------------------------------
-- BARRAS DEL PLAN (db.barPlan, instalador: Modules/BarCensus.lua)
--
-- ENSO · 1, 2, 3 y 8 apiladas al centro desde abajo; 4 y 5 a los lados de la
--        pila y 6 y 7 encima de ellas.
-- SAME · cada una con el centro que tenía en Blizzard, sin salirse.
--
-- Las barras mandan: lo que pisen se aparta. Los paneles de la franja baja
-- salen hacia su lado y el bloque de combate sube entero, para no deshacer su
-- composición. Las barras sin marcar también tienen sitio (encima de las
-- marcadas), por si un personaje las usa, pero no apartan nada.
---------------------------------------------------------------------------
local BAR_PANEL = { "bar1", "bar2", "bar3", "side", "bar5", "side2", "bar7", "bar8" }
local LOW = { "console", "classpanel", "mountbar", "professions", "consumables", "ammo", "camp", "stance" }
local HUD = { "petmenu", "unitpet", "cast_player", "cast_target", "ufcircle", "ufplayer", "uftarget", "unittot",
	"cd1ess", "cd1uti", "cd1buff", "extra", "skyriding", "swing", "threat", "aspect", "combattext" }
local BAR_PAD = 6 -- borde vacío de los paneles de barra (ActionBars.lua)

local function Hits(a, b) return a[1] < b[3] - 0.5 and b[1] < a[3] - 0.5 and a[2] < b[4] - 0.5 and b[2] < a[4] - 0.5 end
local function HitAny(r, list)
	for _, o in ipairs(list) do if Hits(r, o) then return o end end
end
-- Sube hasta no pisar nada de la lista (nil: no cabe)
local function Climb(l, b, w, h, list)
	for _ = 1, 40 do
		local o = HitAny({ l, b, l + w, b + h }, list)
		if not o then break end
		b = o[4] + GAP
	end
	if b + h <= H - EDGE then return b end
end

-- El desplazamiento más corto que no pisa la lista ni se sale; mejor si
-- tampoco cae sobre otro panel (others)
local function Nearest(l, b, w, h, list, others)
	local best, bl, bb
	local function Try(x, y)
		if x < EDGE - 0.5 or y < BOT - 0.5 or x + w > W - EDGE + 0.5 or y + h > H - EDGE + 0.5 then return end
		local rect = { x, y, x + w, y + h }
		if HitAny(rect, list) then return end
		local cost = math.abs(x - l) + math.abs(y - b) + (HitAny(rect, others) and 2 * W or 0)
		if not best or cost < best then best, bl, bb = cost, x, y end
	end
	for _, o in ipairs(list) do
		for _, x in ipairs({ l, o[1] - GAP - w, o[3] + GAP }) do
			for _, y in ipairs({ b, o[2] - GAP - h, o[4] + GAP }) do Try(x, y) end
		end
	end
	return bl, bb
end

-- La plantilla se midió con otro tamaño de paneles: nada fuera de la zona
local function KeepInside()
	for key in pairs(HUI.movables) do
		local l, b, r = Bounds(key)
		if l and (l < 0 or r > W) and r - l < W then
			Place(key, "BOTTOMLEFT", math.max(EDGE, math.min(W - EDGE - (r - l), l)), b)
		end
	end
end

function HUI:PlaceBars(plan)
	if not (plan and self.movables) or InCombatLockdown() then return end
	local on, solid = plan.on, {}
	KeepInside()
	-- medidas (también de las que ahora no se ven)
	local size = {}
	for n, key in ipairs(BAR_PANEL) do
		local f = self.movables[key]
		if f and not f.huiDock then
			local s = HUI.RelScale(f)
			size[n] = { f = f, w = (f:GetWidth() or 0) * s, h = (f:GetHeight() or 0) * s, s = s }
		end
	end
	local function PutBar(n, l, b)
		local z = size[n]
		Put(z.f, "BOTTOMLEFT", l, b)
		moved[#moved + 1] = z.f
		local rect = { l, b, l + z.w, b + z.h }
		if on[n] then
			used[BAR_PANEL[n]] = rect
			solid[#solid + 1] = rect
		else used[BAR_PANEL[n]] = nil end
		return rect
	end
	-- donde las tenía (los bordes vacíos de los paneles sí pueden montarse)
	local own = {}
	for n = 1, 8 do
		local r = plan.mode == "SAME" and on[n] and plan.rects["bar" .. n]
		if r and size[n] then
			local z = size[n]
			-- pegada a un lado de la pantalla: a la misma distancia del de la zona
			local cx = r.cx * UIParent:GetWidth()
			cx = r.cx < 0.15 and cx or r.cx > 0.85 and cx - 2 * X0 or cx - X0
			local l = math.max(EDGE, math.min(W - EDGE - z.w, cx - z.w / 2))
			local b = math.max(BOT, math.min(H - EDGE - z.h, r.cy * H - z.h / 2))
			local pad, inner = BAR_PAD * z.s, {}
			for i, o in ipairs(own) do inner[i] = { o[1] + pad, o[2] + pad, o[3] - pad, o[4] - pad } end
			local free = Climb(l + pad, b + pad, z.w - 2 * pad, z.h - 2 * pad, inner)
			if free then b = free - pad
			else
				local x, y = Nearest(l, b, z.w, z.h, own, {}) -- arriba no cabe
				l, b = x or l, y or b
			end
			own[#own + 1] = PutBar(n, l, b)
		end
	end
	-- ordenadas por Enso: primero las marcadas de cada columna y luego las demás
	local function Column(list, x, side)
		local y = BOT
		for _, want in ipairs({ true, false }) do
			for _, n in ipairs(list) do
				if size[n] and (on[n] == true) == want and not (plan.mode == "SAME" and on[n] and plan.rects["bar" .. n]) then
					local z = size[n]
					local l = side == 0 and x - z.w / 2 or side < 0 and x - z.w or x
					local b = Climb(l, y, z.w, z.h, own) or y
					PutBar(n, l, b)
					y = b + z.h
				end
			end
		end
	end
	Column({ 1, 2, 3, 8 }, W / 2, 0)
	local half = 0
	for _, n in ipairs({ 1, 2, 3, 8 }) do if size[n] then half = math.max(half, size[n].w / 2) end end
	Column({ 4, 6 }, W / 2 - half - 4, -1)
	Column({ 5, 7 }, W / 2 + half + 4, 1)

	-- mascota: justo encima de la pila del centro
	local _, pw, ph = Get("pet")
	if pw then
		local l = W / 2 - pw / 2
		local b = Climb(l, BOT, pw, ph, solid)
		if b then
			b = b - GAP + 6
			Place("pet", "BOTTOMLEFT", l, b)
			solid[#solid + 1] = { l, b, l + pw, b + ph }
		end
	end

	-- el bloque de combate, entero: la subida mayor que haga falta
	local hud, lift = {}, 0
	for _, k in ipairs(HUD) do
		local l, b, r, t = Bounds(k)
		if l then hud[k] = { l, b, r, t } end
	end
	for _ = 1, 20 do
		local more = 0
		for _, p in pairs(hud) do
			local o = HitAny({ p[1], p[2] + lift, p[3], p[4] + lift }, solid)
			if o then more = math.max(more, o[4] + GAP - p[2] - lift) end
		end
		if more == 0 then break end
		lift = lift + more
	end
	-- (una barra a media pantalla no se lleva todo el bloque: sube solo lo pisado)
	local whole = lift <= H * 0.3
	for _, k in ipairs(HUD) do
		local p = hud[k]
		if p and lift > 0 then
			local b = whole and math.min(p[2] + lift, H - EDGE - (p[4] - p[2])) or Climb(p[1], p[2], p[3] - p[1], p[4] - p[2], solid)
			if b and b ~= p[2] then Place(k, "BOTTOMLEFT", p[1], b) end
		end
	end

	-- la franja baja: de dentro hacia fuera, cada uno por su lado
	local isHud = { unitframes = true, pet = true }
	for _, k in ipairs(HUD) do isHud[k] = true end
	for _, k in ipairs(BAR_PANEL) do isHud[k] = true end
	local wall = {}
	for i, o in ipairs(solid) do wall[i] = o end
	for _, k in ipairs({ "meter", "meter2", "cxmap", "menu", "party" }) do
		local l, b, r, t = Bounds(k)
		if l and not HitAny({ l, b, r, t }, solid) then wall[#wall + 1] = { l, b, r, t } end
	end
	local low = {}
	for _, k in ipairs(LOW) do
		isHud[k] = true
		local l, b, r, t = Bounds(k)
		-- (en ZEN y POP la consola no se ve, aunque su panel exista)
		if l and not (k == "console" and self.noConsole) then low[#low + 1] = { key = k, l = l, b = b, w = r - l, h = t - b, far = math.abs((l + r) / 2 - W / 2) } end
	end
	table.sort(low, function(x, y) if x.far ~= y.far then return x.far < y.far end return x.key < y.key end)
	for _, p in ipairs(low) do
		local left = p.l + p.w / 2 < W / 2
		local l, b, out = p.l, p.b, false
		for _ = 1, 20 do
			local o = HitAny({ l, b, l + p.w, b + p.h }, wall)
			if not o then break end
			l = left and o[1] - GAP - p.w or o[3] + GAP
			if l < EDGE or l + p.w > W - EDGE then out = true break end
		end
		if out then
			-- sin sitio a su lado: el hueco más cercano que no tape el combate
			local others = {}
			for _, key in ipairs(HUD) do
				local ol, ob, oright, ot = Bounds(key)
				if ol then others[#others + 1] = { ol, ob, oright, ot } end
			end
			local x, y = Nearest(p.l, p.b, p.w, p.h, wall, others)
			l, b = x or p.l, y or p.b
		end
		if l ~= p.l or b ~= p.b then Place(p.key, "BOTTOMLEFT", l, b) end
		wall[#wall + 1] = { l, b, l + p.w, b + p.h }
	end
	-- y cualquier otro panel que una barra pise: al hueco más cercano
	local rest = {}
	for k in pairs(self.movables) do if not isHud[k] then rest[#rest + 1] = k end end
	table.sort(rest)
	for _, k in ipairs(rest) do
		local l, b, r, t = Bounds(k)
		if l and HitAny({ l, b, r, t }, solid) then
			local others = {}
			for o in pairs(self.movables) do
				local ol, ob, oright, ot = Bounds(o)
				if o ~= k and ol then others[#others + 1] = { ol, ob, oright, ot } end
			end
			local x, y = Nearest(l, b, r - l, t - b, solid, others)
			if x then Place(k, "BOTTOMLEFT", x, y) end
		end
	end
end

-- Con el layout «Enso» del Edit Mode: el CDM va al centro y VIGOR / botón
-- extra suben por encima de él
local function LiftExtras()
	if not HUI:EditModeSyncOn() then return end
	local ok, top = pcall(HUI.EditModeTargets, HUI, true)
	if ok and top and top.top then Stack({ "skyriding", "extra" }, "BOTTOM", 0, top.top + GAP, 1) end
end

-- Coloca los paneles del perfil activo con la plantilla de ese rol
function HUI:ApplyRoleTemplate(role)
	if InCombatLockdown() then return self:Print(L["No disponible en combate."]) end
	Measure()
	BOT = EDGE + self:BottomInset()
	local T, shift = self:PickRoleTemplate(role, CurrentBase())
	local all = {}
	for _, f in pairs(self.movables) do all[#all + 1] = f end
	self:CaptureUndoBatch(all)
	moved, used = {}, {}
	-- antes de medir: las escalas de la plantilla y, si se desplaza el grupo,
	-- este más grande y los Cooldowns más pequeños
	local scales = Copy(T.scales or {})
	if shift then
		scales.party = 1.4
		-- la banda, como el grupo
		for _, k in ipairs({ "raid20", "raid40" }) do
			if self.movables[k] or self.layout.scales[k] then scales[k] = 1.4 end
		end
		for _, k in ipairs(CD_ROWS) do scales[k] = 0.85 end
	end
	for k, s in pairs(scales) do
		self.layout.scales[k] = s
		if self.movables[k] then self:ApplyLayout(self.movables[k]) end
	end
	ApplyTemplate(T, true)
	if T == MINIMAL_STD then
		self:MinimalPetSpot()
		self:MinimalResBelow()
	end
	if self.db.barPlan then self:PlaceBars(self.db.barPlan) elseif X0 > 0 then KeepInside() end
	if shift then HealerShift() else LiftExtras() end
	for _, f in ipairs(moved) do self:ApplyLayout(f) end
	self:NotifyUnlockUI()
end

-- Los dos diseños de una vez, dejando activo el del rol elegido
function HUI:ApplyRoleTemplates(activeRole)
	if InCombatLockdown() then return self:Print(L["No disponible en combate."]) end
	for _, role in ipairs({ "DPS", "HEAL" }) do
		if role == "HEAL" then
			-- el Sanador parte de los tamaños y ocultos de DPS
			local a, b = self.db.layouts.A, self.db.layouts.B
			-- (y de sus posiciones: la plantilla no coloca todos los paneles)
			b.scales, b.alphas, b.hidden = Copy(a.scales), Copy(a.alphas), Copy(a.hidden)
			b.positions = Copy(a.positions)
		end
		self:SetLayout(self.LAYOUT_FOR_ROLE[role], true)
		self:ApplyRoleTemplate(role)
	end
	self:SetLayout(self.LAYOUT_FOR_ROLE[activeRole] or "A", true)
	if self:EditModeSyncOn() then self:SyncEditModeLayout() end
end

-- ALAS: las barras 1 y 2 en sus paneles como en la plantilla (si no, 6 × 2
-- con el tamaño de los bancos)
function HUI:PrepWingsBars()
	local cx, ab = self.modules.Console, self.modules.ActionBars
	if not (ab and ab.FreeCfg and cx and cx.BankSize) then return end
	local T = WingsTemplate()
	for row, key in ipairs({ "bar2", "bar1" }) do
		local sz, g = cx:BankSize(row)
		local tb = T.bars and T.bars[key] or {}
		local cfg = ab:FreeCfg(key)
		cfg.lines, cfg.buttons = tb.lines or 2, tb.buttons or 12
		cfg.size, cfg.gap = tb.size or sz, tb.gap or g
	end
end

-- Primera vez con esta versión: si ya estás en ALAS, lo que tienes es tu
-- plantilla (se captura sola, con el tamaño exacto de la pantalla)
do
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	ev:SetScript("OnEvent", function(f)
		f:UnregisterAllEvents()
		C_Timer.After(4, function()
			if HUI.db and not HUI:Waiting() and not HUI.db.wingsTemplate and HUI.ConsoleLayout and HUI:ConsoleLayout() == "WINGS"
				and not InCombatLockdown() and HUI.movables then
				HUI:SaveWingsTemplate(true)
			end
		end)
	end)
end

HUI:RegisterCommand("alas", L["ALAS: /enso alas (aplicar) · /enso alas guardar (tu distribución actual como plantilla)"], function(arg)
	arg = (arg or ""):lower()
	if arg == "guardar" or arg == "save" then return HUI:SaveWingsTemplate() end
	HUI:Arrange("WINGS")
end)

-- La distribución actual como plantilla (x / y en unidades de UIParent)
local function Capture()
	Measure()
	local t = { W = W, H = H, bot = EDGE + HUI:BottomInset(),
		gap = HUI.db.unitframes.gap, scales = Copy(HUI.layout.scales), frames = {} }
	for key, f in pairs(HUI.movables) do
		local pos = HUI.db.positions[key]
		if not f.huiDock and type(pos) == "table" and pos[1] and pos[1] == pos[2] and pos[3] and pos[4] then
			local s = HUI.RelScale(f)
			local e = { pos[1], FromScreen(pos[1], pos[3], s) * s, pos[4] * s }
			local l, b, w, h = ZRect(f)
			if l then e[4], e[5], e[6], e[7] = l, b, w, h end
			t.frames[key] = e
		end
	end
	return t
end

-- Cambiar la zona de juego (nil o 1 = toda la pantalla) sin perder lo que
-- moviste: en cada perfil, lo pegado a un lado va al lado nuevo y el centro se
-- queda como está. Devuelve si cambió algo.
function HUI:SetZone(v)
	local centre, least = HUI.ZoneFor(UIParent:GetWidth(), UIParent:GetHeight())
	if not least then return false end
	if type(v) == "number" and math.abs(v - centre) < 0.006 then v = centre end -- (la de serie, exacta)
	v = type(v) == "number" and v < 0.995 and math.max(least, v) or nil
	if v == self.db.zone then return false end
	if InCombatLockdown() then self:Print(L["No disponible en combate."]) return false end
	local current, from = self.layoutName, {}
	BOT = EDGE + self:BottomInset()
	for _, name in ipairs({ "A", "B", "C" }) do
		if self.db.layouts[name] then
			self:SetLayout(name, true)
			from[name] = Capture()
			from[name].gap = nil -- la separación de Player y Target no cambia
		end
	end
	self.db.zone = v
	for _, name in ipairs({ "A", "B", "C" }) do
		if from[name] then
			self:SetLayout(name, true)
			Measure()
			moved, used = {}, {}
			ApplyTemplate(from[name], true, true)
			KeepInside()
			for _, f in ipairs(moved) do self:ApplyLayout(f) end
		end
	end
	self:SetLayout(current, true)
	local bar = self.modules.DataBar
	if bar and bar.ApplyDock then bar:ApplyDock() end
	if self:EditModeSyncOn() then self:SyncEditModeLayout() end
	return true
end

function HUI:SaveRoleTemplate(role)
	if InCombatLockdown() then return self:Print(L["No disponible en combate."]) end
	local base = CurrentBase()
	self.db.roleTemplates = self.db.roleTemplates or {}
	self.db.roleTemplates[role] = self.db.roleTemplates[role] or {}
	self.db.roleTemplates[role][base] = Capture()
	self:Print(string.format(L["Plantilla guardada: %s · base %s."], L[ROLE_NAMES[role]], base))
end

local function Num(v) return (string.format("%.2f", v):gsub("%.?0+$", "")) end

-- Texto Lua de la plantilla del rol (base actual), pegable en ROLE_TEMPLATES
function HUI:ExportRoleTemplate(role)
	local T = self:PickRoleTemplate(role, CurrentBase())
	local keys = {}
	for key in pairs(T.frames) do keys[#keys + 1] = key end
	table.sort(keys)
	local out = { "{", string.format("\tW = %s, H = %s, bot = %s, gap = %s,",
		Num(T.W), Num(T.H), Num(T.bot), Num(T.gap)), "\tframes = {" }
	for _, key in ipairs(keys) do
		local e, v = T.frames[key], {}
		for i = 2, #e do v[#v + 1] = Num(e[i]) end
		out[#out + 1] = string.format("\t\t[%q] = { %q, %s },", key, e[1], table.concat(v, ", "))
	end
	out[#out + 1] = "\t},"
	if T.scales then
		local names = {}
		for key in pairs(T.scales) do names[#names + 1] = key end
		table.sort(names)
		out[#out + 1] = "\tscales = {"
		for _, key in ipairs(names) do
			out[#out + 1] = string.format("\t\t[%q] = %s,", key, Num(T.scales[key]))
		end
		out[#out + 1] = "\t},"
	end
	out[#out + 1] = "}"
	return table.concat(out, "\n")
end

HUI:RegisterCommand("plantilla", L["plantillas por rol: /enso plantilla guardar · /enso plantilla exportar"], function(arg)
	arg = (arg or ""):lower()
	local save = arg == "guardar" or arg == "save"
	if not save and arg ~= "exportar" and arg ~= "export" then
		return HUI:Print(L["plantillas por rol: /enso plantilla guardar · /enso plantilla exportar"])
	end
	local role
	for r, name in pairs(HUI.LAYOUT_FOR_ROLE) do
		if name == HUI.layoutName then role = r end
	end
	if not role then return HUI:Print(L["El perfil C no tiene rol: usa el A (DPS / Tanque) o el B (Sanador)."]) end
	if save then return HUI:SaveRoleTemplate(role) end
	local base = CurrentBase()
	if not CapturedTemplate(role, base) then
		return HUI:Print(string.format(L["Sin plantilla guardada de %s · base %s: usa /enso plantilla guardar."],
			L[ROLE_NAMES[role]], base))
	end
	-- sin el prefijo de Enso, para que las líneas se puedan pegar tal cual
	for line in HUI:ExportRoleTemplate(role):gmatch("[^\n]+") do print(line) end
	HUI:Print(L["Copia esas líneas con el botón de copiar el chat."])
end)

-- quiet: desde el cambio de diseño de CX-1 (ese ya guardó el deshacer y avisa)
function HUI:Arrange(id, quiet)
	local fn = PRESETS[id]
	if not fn then return end
	if InCombatLockdown() then return self:Print(L["No disponible en combate."]) end
	Measure()
	BOT = EDGE + self:BottomInset()
	if not quiet then
		-- Deshacer de una vez: se guarda el estado de todos los paneles
		local all = {}
		for _, f in pairs(self.movables) do all[#all + 1] = f end
		self:CaptureUndoBatch(all)
		self.db.arrangePreset = id -- la que usa el cambio de diseño de CX-1
	end
	-- Opción A / B: primero el diseño de CX-1 que piden (y las barras 1 y 2
	-- de ALAS en 6 × 2 con el tamaño de los bancos), luego se mide
	local wantCX = not quiet and PRESET_CONSOLE[id]
	if wantCX then
		local cx = self.modules.Console
		local ab = self.modules.ActionBars
		if id == "WINGS" then self:PrepWingsBars() end
		if id == "MINIMAL" then self:PrepMinimalBars() end
		if self:ConsoleLayout() ~= wantCX then
			self.db.console = self.db.console or {}
			self.db.console.layout = wantCX
		end
		if cx and cx.ApplyLayout then cx:ApplyLayout() end
		if ab and ab.ApplyFree then ab:ApplyFree() end
		local cf = self.modules.Config
		if cf and cf.RefreshBars then pcall(cf.RefreshBars, cf) end
	end
	moved, used = {}, {}
	local ok, err = pcall(fn, Obstacles())
	if not ok then geterrorhandler()(err) end
	if id == "MINIMAL" and self.db.barPlan then self:PlaceBars(self.db.barPlan) elseif X0 > 0 then KeepInside() end
	-- (ALAS es tu plantilla: vigor y botón extra se quedan donde los pusiste)
	if id ~= "WINGS" then LiftExtras() end
	for _, f in ipairs(moved) do self:ApplyLayout(f) end
	if quiet then return end
	self:Sound("toggle")
	self:NotifyUnlockUI()
	if self:EditModeSyncOn() then self:SyncEditModeLayout() end
	for _, def in ipairs(self.ARRANGE_PRESETS) do
		if def.id == id then self:Print(L["Distribución aplicada: "] .. L[def.label] .. L[" (Ctrl+Z deshace)"]) end
	end
end

---------------------------------------------------------------------------
-- ALINEAR TODO (UM-1, y pregunta al terminar el modo mover)
--
-- Respeta lo que colocaste a mano y solo lo deja exacto:
--   1. CENTRO   · lo que está cerca del centro horizontal queda centrado
--   2. ESPEJO   · parejas izquierda/derecha de tamaño parecido y casi a la
--                 misma altura (CAST UF-1 / CAST UF-2…) quedan simétricas
--   3. FILAS    · paneles con la base casi a la misma altura comparten base
--   4. PÍXEL    · todo a píxeles enteros
--   5. CDM      · el Cooldown Manager de Blizzard, centrado entre UF-1 y UF-2
-- Ctrl+Z lo deshace de una vez.
---------------------------------------------------------------------------
function HUI:Tidy()
	if InCombatLockdown() then return self:Print(L["No disponible en combate."]) end
	local SW, SH = UIParent:GetWidth(), UIParent:GetHeight()
	local CENTER_TOL = math.max(40, SW * 0.06)
	local PAIR_TOL = math.max(30, SW * 0.05)
	local Y_TOL, ROW_TOL = 32, 6

	-- Paneles visibles y activos (unidades de UIParent; cx respecto al centro)
	local list = {}
	for key, f in pairs(self.movables) do
		if not self.layout.hidden[key] and f:IsShown() and not f.huiDock then
			local l, b, w, h = self:ScreenRect(f)
			if l and w > 4 and h > 4 then
				list[#list + 1] = { key = key, f = f, w = w, h = h,
					cx = l + w / 2 - SW / 2, b = b, nb = b, done = false }
			end
		end
	end
	for _, p in ipairs(list) do p.ncx = p.cx end

	-- 1) centro
	for _, p in ipairs(list) do
		if math.abs(p.cx) < CENTER_TOL and p.w < SW * 0.9 then p.ncx, p.done = 0, true end
	end
	-- 2) espejo
	for i, a in ipairs(list) do
		if not a.done and a.cx < 0 then
			local best, bestD
			for j, b in ipairs(list) do
				if i ~= j and not b.done and b.cx > 0 then
					local ratio = a.w / b.w
					local d = math.abs(-a.cx - b.cx)
					if d < PAIR_TOL and math.abs(a.b - b.b) < Y_TOL and ratio > 0.7 and ratio < 1.43
						and (not bestD or d < bestD) then
						best, bestD = b, d
					end
				end
			end
			if best then
				local x = (-a.cx + best.cx) / 2
				local y = (a.b + best.b) / 2
				a.ncx, best.ncx = -x, x
				a.nb, best.nb = y, y
				a.done, best.done = true, true
			end
		end
	end
	-- 3) filas (bases casi iguales → la media)
	table.sort(list, function(x, y) return x.nb < y.nb end)
	local i = 1
	while i <= #list do
		local j = i
		while j < #list and list[j + 1].nb - list[i].nb <= ROW_TOL do j = j + 1 end
		if j > i then
			local sum = 0
			for k = i, j do sum = sum + list[k].nb end
			local avg = sum / (j - i + 1)
			for k = i, j do list[k].nb = avg end
		end
		i = j + 1
	end

	-- Aplicar (solo lo que cambia) con deshacer en bloque
	local changed = {}
	for _, p in ipairs(list) do
		p.ncx = math.floor(p.ncx + 0.5)
		p.nb = math.floor(p.nb + 0.5)
		if math.abs(p.ncx - p.cx) > 0.5 or math.abs(p.nb - p.b) > 0.5 then changed[#changed + 1] = p end
	end
	if #changed > 0 then
		local frames = {}
		for _, p in ipairs(changed) do frames[#frames + 1] = p.f end
		self:CaptureUndoBatch(frames)
		for _, p in ipairs(changed) do
			self:PlaceFrame(p.f, "BOTTOM", p.ncx, p.nb)
			self:ApplyLayout(p.f)
		end
	end
	-- 5) Cooldown Manager entre UF-1 y UF-2
	if self.CenterCooldowns then
		self.db.cdmCenter = true
		self:CenterCooldowns()
	end
	self:Sound("toggle")
	self:NotifyUnlockUI()
	self:Print(string.format(L["Alineado: %d paneles ajustados (Ctrl+Z deshace)."], #changed))
end

---------------------------------------------------------------------------
-- CAMBIO DE DISEÑO DE CX-1 (HUB-1 > BARS > DISEÑO DE CX-1 · /enso cx)
--
-- CLÁSICO, A y B no miden lo mismo (162 / 238 / 278 de alto) y en A / B el
-- minimapa entra en CX-1. Al cambiar, según AL CAMBIAR DE DISEÑO:
--   REORDENAR  · cada diseño tiene su MEMORIA de posiciones (dentro del perfil
--                de diseño activo). Se guarda la del que dejas; si el nuevo ya
--                tiene, se recupera; si no, se aplica la DISTRIBUCIÓN.
--   SOLO SUBIR · tus posiciones; lo que está encima de CX-1 sube o baja lo
--                mismo que cambió su alto.
--   NO TOCAR   · como antes.
-- Después: layout «Enso» del Edit Mode (si está activo) y CDM centrado.
-- Un solo Ctrl+Z lo deshace (los paneles; el diseño de CX-1 se queda).
---------------------------------------------------------------------------
local function CXCfg()
	HUI.db.console = HUI.db.console or {}
	return HUI.db.console
end

function HUI:ConsoleSwitchMode() return CXCfg().onSwitch or "REORDER" end
function HUI:ConsoleMemoryOn() return CXCfg().memory ~= false end

local function CopyPositions(src)
	local t = {}
	for k, v in pairs(src or {}) do
		if type(v) == "table" then t[k] = { v[1], v[2], v[3], v[4] } end
	end
	return t
end

-- Memoria del diseño de CX-1 en el perfil de diseño activo
function HUI:ConsoleMemory(name, create)
	local l = self.layout
	if not l then return end
	if create then l.byConsole = l.byConsole or {} end
	return l.byConsole and l.byConsole[name]
end

function HUI:ForgetConsoleMemory(name)
	local l = self.layout
	name = name or self:ConsoleLayout()
	if l and l.byConsole then l.byConsole[name] = nil end
	self:Print(L["Memoria olvidada para el diseño "] .. L[name == "CLASSIC" and "CLÁSICO" or name] .. ".")
end

local function ConsoleRect()
	local cx = HUI.modules.Console
	local p = cx and cx.panel
	if p and p:IsShown() then return HUI:ScreenRect(p) end
end

function HUI:SwitchConsoleLayout(v)
	if self.noConsole and self.db.console and self.db.console.noneAuto then return end -- ZEN y POP: siempre SIN CX-1
	if v == "NONE" then -- SIN CX-1: conserva dónde está cada cosa
		local cx = self.modules.Console
		if cx and cx.GoNone and self:ConsoleLayout() ~= "NONE" then cx:GoNone() end
		return
	end
	if v ~= "A" and v ~= "B" and v ~= "WINGS" then v = "CLASSIC" end
	local old = self:ConsoleLayout()
	if v == old then return end
	local cx = self.modules.Console
	if InCombatLockdown() then
		-- Se aplica al salir de combate (el diseño ya queda elegido)
		self.pendingConsole = v
		if not self.consoleWait then
			self.consoleWait = CreateFrame("Frame")
			self.consoleWait:SetScript("OnEvent", function(f)
				f:UnregisterEvent("PLAYER_REGEN_ENABLED")
				local want = HUI.pendingConsole
				HUI.pendingConsole = nil
				if want then HUI:SwitchConsoleLayout(want) end
			end)
		end
		self.consoleWait:RegisterEvent("PLAYER_REGEN_ENABLED")
		return self:Print(L["Se aplicará al salir de combate."])
	end
	local mode = self:ConsoleSwitchMode()
	Measure()
	local mid = UIParent:GetWidth() / 2
	local _, ob, _, oh = ConsoleRect()
	local oldTop = ob and (ob + oh)

	if mode ~= "NONE" then
		local all = {}
		for _, f in pairs(self.movables) do all[#all + 1] = f end
		self:CaptureUndoBatch(all)
		if self:ConsoleMemoryOn() and self.layout then
			self:ConsoleMemory(old, true)
			self.layout.byConsole[old] = CopyPositions(self.db.positions)
		end
	end

	-- ALAS: barras 1 y 2 en 6 × 2 (antes de rehacer CX-1 y sus paneles)
	if v == "WINGS" then self:PrepWingsBars() end
	CXCfg().layout = (v ~= "CLASSIC") and v or nil
	if cx and cx.ApplyLayout then cx:ApplyLayout() end
	local abm = self.modules.ActionBars
	if abm and abm.ApplyFree then abm:ApplyFree() end

	local how
	if mode == "REORDER" then
		if v == "WINGS" and CXCfg().wingsV ~= 2 then
			if self.layout and self.layout.byConsole then self.layout.byConsole.WINGS = nil end
			CXCfg().wingsV = 2
		end
		local mem = self:ConsoleMemoryOn() and self:ConsoleMemory(v)
		if mem then
			-- db.positions es la misma tabla que la del perfil: se rellena, no se cambia
			local pos = self.db.positions
			wipe(pos)
			for k, p in pairs(CopyPositions(mem)) do pos[k] = p end
			for _, f in pairs(self.movables) do self:RestorePosition(f) end
			how = L["memoria del diseño"]
		else
			-- ALAS tiene su distribución propia; y ALAS no sirve sin CX-1 fina
			local id = self.db.arrangePreset or "CENTER"
			if v == "WINGS" then id = "WINGS"
			elseif id == "WINGS" then id = "CENTER" end
			self:Arrange(id, true)
			for _, def in ipairs(self.ARRANGE_PRESETS) do
				if def.id == id then how = L[def.label] end
			end
		end
	elseif mode == "SHIFT" then
		local _, nb, nw, nh = ConsoleRect()
		local dy = (oldTop and nb) and ((nb + nh) - oldTop) or 0
		local n = 0
		if math.abs(dy) > 0.5 then
			-- Lo que está encima de CX-1 y en la franja central de la pantalla
			local half = math.max(nw or 0, 600) / 2 + 400
			for key, f in pairs(self.movables) do
				if key ~= "console" and f:IsShown() then
					local l, b, w = self:ScreenRect(f)
					if l and b >= oldTop - 4 and b < H * 0.6
						and l < mid + half and l + w > mid - half then
						self:PlaceFrame(f, "BOTTOMLEFT", l, b + dy)
						n = n + 1
					end
				end
			end
		end
		how = string.format(L["%d paneles desplazados"], n)
	end

	if mode ~= "NONE" then
		if self.CenterCooldowns and self.db.cdmCenter then self:CenterCooldowns() end
		if self:EditModeSyncOn() then self:SyncEditModeLayout() end
		self:NotifyUnlockUI()
		self:Sound("toggle")
	end
	local name = (v == "CLASSIC") and L["CLÁSICO"] or (v == "A") and L["A · COMPACTA"] or (v == "WINGS") and L["ALAS"] or L["B · GRANDE"]
	self:Print(L["Diseño de CX-1: "] .. name .. (how and (" · " .. how) or "") .. (mode ~= "NONE" and L[" (Ctrl+Z deshace)"] or ""))
	local cf = self.modules.Config
	if cf and cf.RefreshBars then pcall(cf.RefreshBars, cf) end
end

HUI:RegisterCommand("cx", L["diseño de CX-1: /enso cx clasico | a | b"], function(arg)
	arg = (arg or ""):lower()
	local v = (arg == "a" and "A") or (arg == "b" and "B") or ((arg == "alas" or arg == "wings") and "WINGS") or ((arg == "clasico" or arg == "clásico" or arg == "classic" or arg == "c") and "CLASSIC")
	if not v then return HUI:Print(L["diseño de CX-1: /enso cx clasico | a | b"]) end
	HUI:SwitchConsoleLayout(v)
end)

---------------------------------------------------------------------------
-- EDIT MODE DE BLIZZARD · layout «Enso» (HUB-1 > BARS)
--
-- Un diseño de cuenta del Edit Mode que Enso crea (copia del que
-- tenías activo), activa y reescribe al cambiar de diseño de CX-1 o aplicar
-- una distribución. Coloca lo que sigue siendo de Blizzard según los paneles:
--   CDM UTILIDAD / ESENCIAL  · en el hueco entre UF-1 y UF-2 (o encima)
--   CDM AURAS (ICONOS)       · encima, al centro; BARRA DE ENCUENTRO encima
--   CDM AURAS (BARRAS)       · encima del lanzamiento de UF-1
--   TALKING HEAD             · arriba al centro, bajo IP-1
--   ASIENTO DE VEHÍCULO      · bajo AURAS, a la izquierda de los objetivos
--   BARRAS 1-8               · 12 iconos
-- Se guarda con C_EditMode.SaveLayouts (lo aplica el código de Blizzard al
-- activarlo o al recargar) y además se coloca ya (solo anclajes, fuera de
-- combate). Un sistema que muevas a mano en el Edit Mode pasa a ser tuyo y
-- no se vuelve a tocar (ACTUALIZAR AHORA lo devuelve al automático).
---------------------------------------------------------------------------
-- Un layout por diseño de CX-1; «Enso» (versión anterior) pasa a ser el de A
local EM_LEGACY = "Enso"
local EM_NAMES = { CLASSIC = "Enso Clasico", A = "Enso A", B = "Enso B", WINGS = "Enso Alas" }
EM_NAMES.NONE = EM_NAMES.WINGS -- SIN CX-1: las barras 1 y 2 en sus paneles, como ALAS
-- 2026-12-23: HardwareUI pasó a llamarse Enso. Los diseños con el nombre de
-- antes se renombran al sincronizar (no se crean otros: el Edit Mode tiene
-- un máximo de diseños de cuenta)
local EM_OLD = { ["HardwareUI"] = EM_NAMES.A, ["HardwareUI A"] = EM_NAMES.A, ["HardwareUI B"] = EM_NAMES.B,
	["HardwareUI Clasico"] = EM_NAMES.CLASSIC, ["HardwareUI Alas"] = EM_NAMES.WINGS }
local function IsHUILayout(name)
	return name == EM_LEGACY or name == EM_NAMES.CLASSIC or name == EM_NAMES.A or name == EM_NAMES.B or name == EM_NAMES.WINGS
		or (name ~= nil and EM_OLD[name] ~= nil)
end
HUI.IsHUILayout = IsHUILayout

function HUI:EditModeSyncOn()
	return CXCfg().editMode ~= "OFF" and C_EditMode ~= nil and C_EditMode.SaveLayouts ~= nil
end

local function SysKey(f) return tostring(f.system) .. ":" .. tostring(f.systemIndex or 0) end

local function FrameSize(f, dw, dh)
	if not f then return dw, dh end
	local s = HUI.RelScale(f)
	local w, h = (f:GetWidth() or 0) * s, (f:GetHeight() or 0) * s
	return (w > 4) and w or dw, (h > 4) and h or dh
end

-- Izquierda del chat dentro de la zona. Se recuerda la que tenía, para
-- devolverla si la zona se abre (db.zoneChat).
function HUI:ChatLeft(l)
	local zl = self:ZoneRect()
	local mem = self.db.zoneChat
	local own = mem and math.abs(l - mem.to) < 3 and mem.from or l
	local x = zl > 0 and math.max(own, zl + EDGE) or own
	self.db.zoneChat = x ~= own and { from = own, to = x } or nil
	return x
end

-- Destinos en unidades de UIParent. Devuelve { list = {...}, top = y libre }.
-- ignoreExtras: VIGOR / botón extra no ocupan el hueco (la distribución los
-- sube encima del CDM justo después)
function HUI:EditModeTargets(ignoreExtras)
	local SW, SH = UIParent:GetWidth(), UIParent:GetHeight()
	local E, G = EDGE, GAP
	-- (aquí todo va en coordenadas de la pantalla: solo cambian los bordes)
	local zl, zw = self:ZoneRect()
	local right = zl + zw
	local list = {}
	local function Add(name, point, x, y)
		local f = _G[name]
		if f and f.system then list[#list + 1] = { f = f, point = point, x = x, y = y } end
	end
	local mv = self.movables or {}
	local function R(key)
		local f = mv[key]
		if f and f:IsShown() and not (self.layout and self.layout.hidden[key]) then return self:ScreenRect(f) end
		-- UF-1/UF-2 sueltos: lo que ocupan los dos juntos
		if key == "unitframes" then
			local l, b, r, t
			for _, k in ipairs({ "ufplayer", "uftarget" }) do
				local x, y, w, h = R(k)
				if x then
					l, b = math.min(l or x, x), math.min(b or y, y)
					r, t = math.max(r or x + w, x + w), math.max(t or y + h, y + h)
				end
			end
			if l then return l, b, r - l, t - b end
		end
	end

	-- Base: UF-1/UF-2 (o, sin ellos, encima de CX-1)
	local ul, ub, uw, uh = R("unitframes")
	local cx = SW / 2
	local top
	if ul then
		cx = ul + uw / 2
		top = ub + uh
		for _, k in ipairs({ "cast_player", "cast_target" }) do
			local l, b, w, h = R(k)
			if l and l < ul + uw and l + w > ul and b >= ub then top = math.max(top, b + h) end
		end
	else
		local _, cb, _, ch = ConsoleRect()
		ub = cb and (cb + ch + G) or 200
		top = ub
	end

	local ess, util = _G.EssentialCooldownViewer, _G.UtilityCooldownViewer
	local ew, eh = FrameSize(ess, 340, 46)
	local tw, th = FrameSize(util, 280, 34)
	local inGap = false
	if ul then
		-- ¿Cabe en el hueco entre UF-1 y UF-2 sin pisar ningún panel?
		local UF = self.UF
		local gl, gr
		if UF and UF.player and UF.target and UF.player.holder and UF.target.holder then
			local pl, _, pw = self:ScreenRect(UF.player.holder)
			local tl = self:ScreenRect(UF.target.holder)
			if pl and tl then gl, gr = pl + pw, tl end
		end
		local need = math.max(ew, tw) + 2 * G
		if gl and gr - gl >= need and eh + th + 8 <= uh + 40 then
			local bl, br, bb, bt = cx - need / 2, cx + need / 2, ub, ub + th + 8 + eh
			inGap = true
			for key, f in pairs(mv) do
				if key ~= "unitframes" and key ~= "ufplayer" and key ~= "uftarget" and key ~= "ufcircle"
					and f:IsShown() and not self.layout.hidden[key]
					and not (ignoreExtras and (key == "skyriding" or key == "extra")) then
					local l, b, w, h = self:ScreenRect(f)
					if l and l < br and l + w > bl and b < bt and b + h > bb then inGap = false break end
				end
			end
		end
	end
	local y = top + G
	-- ALAS: el CDM baja hasta justo encima de tu lanzamiento central (o de
	-- CX-1): esencial abajo, utilidad encima
	local thinBase
	if self.ConsoleThin and self:ConsoleThin() then
		local cf = mv.cast_player
		local cl2, cb2, cw2, ch2
		if cf and not (self.layout and self.layout.hidden.cast_player) then cl2, cb2, cw2, ch2 = self:ScreenRect(cf) end
		-- solo con tu lanzamiento al centro; si no, el CDM va como siempre
		-- (entre UF-1 y UF-2 si cabe)
		if cl2 and math.abs(cl2 + cw2 / 2 - SW / 2) < 60 then thinBase = cb2 + ch2 + G end
	end
	if thinBase then
		Add("EssentialCooldownViewer", "BOTTOM", cx - SW / 2, thinBase)
		Add("UtilityCooldownViewer", "BOTTOM", cx - SW / 2, thinBase + eh + 8)
		top = math.max(top, thinBase + eh + 8 + th)
		y = top + G
	elseif inGap then
		Add("UtilityCooldownViewer", "BOTTOM", cx - SW / 2, ub)
		Add("EssentialCooldownViewer", "BOTTOM", cx - SW / 2, ub + th + 8)
		top = math.max(top, ub + th + 8 + eh)
		y = top + G
	else
		Add("EssentialCooldownViewer", "BOTTOM", cx - SW / 2, y)
		y = y + eh + 8
		Add("UtilityCooldownViewer", "BOTTOM", cx - SW / 2, y)
		y = y + th + G
	end
	local _, bh = FrameSize(_G.BuffIconCooldownViewer, 300, 36)
	Add("BuffIconCooldownViewer", "BOTTOM", cx - SW / 2, y)
	y = y + bh + G
	local enc = _G.EncounterBar
	local _, nh = FrameSize(enc, 300, 28)
	Add("EncounterBar", "BOTTOM", cx - SW / 2, y)
	y = y + nh
	-- Barras de auras: encima del lanzamiento de UF-1, por la izquierda
	local pl, pb, _, ph = R("cast_player")
	if not pl and ul then pl, pb, ph = ul, ub, uh end
	if pl then Add("BuffBarCooldownViewer", "BOTTOMLEFT", pl, pb + ph + G) end

	-- Arriba: talking head bajo IP-1 (o pegado al borde si IP-1 está abajo)
	local dbm = self.modules.DataBar
	local dl, dbot = nil, nil
	if not (dbm and dbm.docked) then dl, dbot = R("databar") end
	Add("TalkingHeadFrame", "TOP", 0, ((dl and dbot) or (SH - E + G)) - G - SH)

	-- Esquina superior derecha. CLÁSICO: NV-1 en la esquina, AURAS a su
	-- izquierda y OT-1 bajo NV-1. A / B (minimapa en CX-1): AURAS en la
	-- esquina y OT-1 bajo los debuffs. Debuffs (marco de Blizzard) bajo AURAS.
	local bl, bb, bw = R("buffs")
	local bRight = bl and (bl + bw) or (right - E)
	local bBottom = bb or (SH - E - 60)
	local dh = select(2, FrameSize(_G.DebuffFrame, 0, 36))
	dh = math.max(dh, 36)
	Add("DebuffFrame", "TOPRIGHT", bRight - SW, bBottom - G - SH)
	-- Forever: los buffs de Blizzard se ven en combate en el sitio de BF-1
	local bfm = self.modules.Buffs
	if bfm and bfm.blizzCombat and bl then
		local _, _, _, bhh = R("buffs")
		Add("BuffFrame", "TOPRIGHT", bRight - SW, (bb + bhh) - SH)
	end
	local debBottom = bBottom - G - dh
	local nv = self.modules.Minimap
	local nvl, nvb, nvw
	if nv and not nv.docked and nv.panel and nv.panel:IsShown() then nvl, nvb, nvw = self:ScreenRect(nv.panel) end
	local otRight, otTop
	if nvl then
		otRight, otTop = zl > 0 and math.min(nvl + nvw, right - E) or nvl + nvw, nvb - G
	else
		otRight, otTop = right - E, debBottom - G
	end
	local otW = FrameSize(_G.ObjectiveTrackerFrame, 280, 400)
	Add("ObjectiveTrackerFrame", "TOPRIGHT", otRight - SW, otTop - SH)
	-- Asiento de vehículo: bajo los debuffs, a la izquierda de los objetivos
	Add("VehicleSeatIndicator", "TOPRIGHT", (math.min(bRight, otRight - otW) - G) - SW, debBottom - G - SH)

	-- Chat: encima de IP-1 (misma x; solo sube si hace falta)
	local cf = _G.ChatFrame1
	if cf and cf.system then
		local chp = self.modules.Chat and self.modules.Chat.panel
		local fl, fb = self:ScreenRect(cf)
		local pb = chp and chp:IsShown() and select(2, self:ScreenRect(chp)) or fb
		if fl and pb then
			local need = (EDGE + self:BottomInset()) - pb
			Add("ChatFrame1", "BOTTOMLEFT", self:ChatLeft(fl), fb + math.max(0, need))
		end
	end
	return { list = list, top = y }
end

local function NumPresets()
	local m = EditModePresetLayoutManager
	if m and m.GetCopyOfPresetLayouts then
		local ok, list = pcall(m.GetCopyOfPresetLayouts, m)
		if ok and type(list) == "table" then return #list, list end
	end
end

-- Colocar ya (solo anclajes; Blizzard lo hará igual al aplicar el layout)
local function PlaceNow(t)
	local f = t.f
	local s = HUI.RelScale(f)
	HUI.emPlacing = true
	pcall(function()
		f:ClearAllPoints()
		f:SetPoint(t.point, UIParent, t.point, t.x / s, t.y / s)
	end)
	HUI.emPlacing = false
end

-- Mover a mano en el Edit Mode = ese sistema es tuyo
function HUI:HookEditModeDrag(f)
	self.emHooked = self.emHooked or {}
	if self.emHooked[f] then return end
	self.emHooked[f] = true
	-- El recuadro de selección del Edit Mode llama al método del sistema
	if type(f.OnDragStop) ~= "function" then return end
	hooksecurefunc(f, "OnDragStop", function(frame)
		if EditModeManagerFrame and EditModeManagerFrame:IsShown() and HUI:EditModeSyncOn() then
			local c = CXCfg()
			c.emUser = c.emUser or {}
			c.emUser[SysKey(frame)] = true
		end
	end)
end

function HUI:SyncEditModeLayout(force)
	if InCombatLockdown() or not self:EditModeSyncOn() then return end
	if EditModeManagerFrame and EditModeManagerFrame:IsShown() then return end -- no pisar una edición abierta
	local np, presets = NumPresets()
	local info = C_EditMode.GetLayouts and C_EditMode.GetLayouts()
	if not (np and info and info.layouts and info.activeLayout) then return end
	-- Un diseño propio activo (no de Enso, p. ej. «Enso Minimal»
	-- hecho a mano) se respeta: solo «ACTUALIZAR AHORA» / /enso editmode lo cambia
	if not force and info.activeLayout > np then
		local cur = info.layouts[info.activeLayout - np]
		if cur and not IsHUILayout(cur.layoutName) then return end
	end
	local c = CXCfg()
	if force then c.emUser = nil end
	local user = c.emUser or {}
	local ACCOUNT = Enum and Enum.EditModeLayoutType and Enum.EditModeLayoutType.Account or 1

	local want = EM_NAMES[self:ConsoleLayout()] or EM_NAMES.A
	do -- nombres de HardwareUI → Enso (si el nuevo aún no existe)
		local have = {}
		for _, l in ipairs(info.layouts) do have[l.layoutName] = true end
		for _, l in ipairs(info.layouts) do
			local nn = EM_OLD[l.layoutName]
			if nn and not have[nn] then
				have[nn] = true
				l.layoutName = nn
			end
		end
	end
	local idx, active, legacy, anyHUI = nil, info.activeLayout, nil, nil
	for i, l in ipairs(info.layouts) do
		if l.layoutName == want then idx = i end
		if l.layoutName == EM_LEGACY then legacy = i end
		if IsHUILayout(l.layoutName) then anyHUI = anyHUI or i end
	end
	-- El «Enso» de antes pasa a llamarse «Enso A»
	if legacy then
		local hasA
		for _, l in ipairs(info.layouts) do if l.layoutName == EM_NAMES.A then hasA = true end end
		if not hasA then
			info.layouts[legacy].layoutName = EM_NAMES.A
			if want == EM_NAMES.A then idx = legacy end
		end
	end
	local created = false
	if not idx then
		local max = (Constants and Constants.EditModeConsts and Constants.EditModeConsts.EditModeMaxLayoutsPerType) or 5
		local count, lastAccount = 0, 0
		for i, l in ipairs(info.layouts) do
			if l.layoutType == ACCOUNT then count, lastAccount = count + 1, i end
		end
		if count >= max then
			-- Sin hueco: se comparte uno de los de Enso que ya existan
			if not anyHUI then
				return self:Print(string.format(L["Edit Mode: ya tienes el máximo de diseños de cuenta; borra uno para crear «%s»."], want))
			end
			idx = anyHUI
		else
			-- Copia de otro de Enso (conserva lo que ajustaste) o del activo
			local base = (anyHUI and info.layouts[anyHUI])
				or ((active <= np) and presets[active] or info.layouts[active - np])
			if not (base and base.systems) then return end
			local new = CopyTable(base)
			new.layoutName, new.layoutType = want, ACCOUNT
			idx = lastAccount + 1
			table.insert(info.layouts, idx, new)
			if active > np and active - np >= idx then active = active + 1 end
			created = true
		end
	end
	local ourName = info.layouts[idx].layoutName
	-- Recordar el diseño que tenías (para VOLVER A MI LAYOUT)
	if active ~= idx + np and self.char then
		if active <= np then
			self.char.emPrev = { preset = active }
		else
			local l = info.layouts[active - np]
			if l and not IsHUILayout(l.layoutName) then self.char.emPrev = { name = l.layoutName } end
		end
	end

	local ours = info.layouts[idx]
	local T = self:EditModeTargets()
	local E = Enum or {}
	local NUM = E.EditModeActionBarSetting and E.EditModeActionBarSetting.NumIcons
	local AB = E.EditModeSystem and E.EditModeSystem.ActionBar
	for _, sys in ipairs(ours.systems or {}) do
		if AB and NUM and sys.system == AB then
			for _, st in ipairs(sys.settings or {}) do
				if st.setting == NUM and (st.value or 12) < 12 then st.value = 12 end
			end
		end
		for _, t in ipairs(T.list) do
			local f = t.f
			if sys.system == f.system and (sys.systemIndex or 0) == (f.systemIndex or 0) and not user[SysKey(f)] then
				local s = self.RelScale(f)
				sys.anchorInfo = { point = t.point, relativeTo = "UIParent", relativePoint = t.point,
					offsetX = math.floor(t.x / s + 0.5), offsetY = math.floor(t.y / s + 0.5) }
				sys.anchorInfo2 = nil
				sys.isInDefaultPosition = false
			end
		end
	end
	local payload = { activeLayout = active, layouts = presets }
	for _, l in ipairs(info.layouts) do table.insert(payload.layouts, l) end
	local ok, err = pcall(C_EditMode.SaveLayouts, payload)
	if not ok then return self:Print(L["Edit Mode: no se pudo guardar «Enso»: "] .. tostring(err)) end
	if active ~= idx + np then
		-- Activar otro layout: Blizzard lo aplica con su código (copia al día)
		pcall(C_EditMode.SetActiveLayout, idx + np)
		self.emStale = false
	else
		-- Ya activo: Blizzard tiene su copia en memoria hasta recargar
		self.emStale = true
	end
	-- OT-1 lleva botones seguros (objetos de misión): solo lo coloca Blizzard
	local NOLIVE = { [_G.ObjectiveTrackerFrame or false] = true }
	local waitReload = false
	for _, t in ipairs(T.list) do
		self:HookEditModeDrag(t.f)
		if not user[SysKey(t.f)] then
			if NOLIVE[t.f] then waitReload = self.emStale and true or waitReload
			else PlaceNow(t) end
		end
	end
	if waitReload and not self.emReloadHint then
		self.emReloadHint = true
		self:Print(L["Edit Mode: los objetivos se recolocan al hacer /reload."])
	end
	if self.CenterCooldowns and self.db.cdmCenter then self:CenterCooldowns() end
	if created then self:Print(string.format(L["Edit Mode: creado y activado el diseño «%s»."], ourName)) end
end

-- VOLVER A MI LAYOUT: reactiva el que tenías y deja de sincronizar
function HUI:RestoreEditModeLayout()
	if InCombatLockdown() then return self:Print(L["No disponible en combate."]) end
	CXCfg().editMode = "OFF"
	local prev = self.char and self.char.emPrev
	local np = NumPresets()
	local info = C_EditMode and C_EditMode.GetLayouts and C_EditMode.GetLayouts()
	if not (prev and np and info) then
		return self:Print(L["Edit Mode: sincronización desactivada (no había otro diseño guardado)."])
	end
	local target = prev.preset
	if prev.name then
		for i, l in ipairs(info.layouts or {}) do
			if l.layoutName == prev.name then target = i + np end
		end
	end
	if target then
		pcall(C_EditMode.SetActiveLayout, target)
		self:Print(L["Edit Mode: de vuelta a tu diseño. «Enso» queda guardado pero sin sincronizar."])
	end
end

-- Paneles que pisan IP-1 (abajo a todo el ancho): suben hasta su borde + margen.
-- No reordena nada más (respeta tus posiciones).
function HUI:LiftAboveBar()
	if InCombatLockdown() then return end
	local inset = self:BottomInset()
	if inset <= 0 then return end
	local base = EDGE + inset
	local n = 0
	for _, f in pairs(self.movables) do
		if not f.huiDock and f:IsShown() then
			local l, b = self:ScreenRect(f)
			if l and b < base - 0.5 then
				self:PlaceFrame(f, "BOTTOMLEFT", l, base)
				n = n + 1
			end
		end
	end
	if n > 0 then self:NotifyUnlockUI() end
	return n
end

-- Al entrar: si usas los layouts de Enso, el activo es el del diseño de
-- CX-1 que tiene este personaje. Y una sola vez (IP-1 pasa abajo): se olvida
-- la memoria de posiciones de los diseños y se aplica la distribución.
do
	local f = CreateFrame("Frame")
	f:RegisterEvent("PLAYER_ENTERING_WORLD")
	f:SetScript("OnEvent", function(self, _, isLogin, isReload)
		if not (isLogin or isReload) then return end
		C_Timer.After(5, function()
			if InCombatLockdown() or HUI:Waiting() then return end
			local db = HUI.db
			if not db.ipBottomV1 then
				db.ipBottomV1 = true
				for _, l in pairs(db.layouts or {}) do l.byConsole = nil end
				local dbm = HUI.modules.DataBar
				if dbm and dbm.docked then
					HUI:Arrange(db.arrangePreset or "CENTER")
					return
				end
			end
			-- IP-1 más alta: lo que quede por debajo de su borde sube lo justo
			local lifted = HUI:LiftAboveBar()
			if not HUI:EditModeSyncOn() then return end
			-- El chat y lo de Blizzard también se apoyan en el nuevo borde
			-- Forever: una vez, para que el layout lleve los buffs de Blizzard a BF-1
			local bfm = HUI.modules.Buffs
			local bfOnce = bfm and bfm.blizzCombat and not db.bfBlizzV1
			if bfOnce then db.bfBlizzV1 = true end
			if (lifted and lifted > 0) or bfOnce then HUI:SyncEditModeLayout() end
			local np = NumPresets()
			local info = C_EditMode.GetLayouts and C_EditMode.GetLayouts()
			if not (np and info and info.layouts and info.activeLayout) then return end
			local cur = info.activeLayout > np and info.layouts[info.activeLayout - np]
			if not (cur and IsHUILayout(cur.layoutName)) then return end
			local want = EM_NAMES[HUI:ConsoleLayout()]
			if cur.layoutName == want then return end
			for i, l in ipairs(info.layouts) do
				if l.layoutName == want then pcall(C_EditMode.SetActiveLayout, i + np) return end
			end
		end)
	end)
end

-- Aviso: si «Enso» se reescribió estando activo, el Edit Mode abierto
-- muestra la copia de antes hasta recargar
do
	local f = CreateFrame("Frame")
	f:RegisterEvent("PLAYER_LOGIN")
	f:SetScript("OnEvent", function()
		if EditModeManagerFrame then
			EditModeManagerFrame:HookScript("OnShow", function()
				if HUI.emStale then
					HUI:Print(L["Edit Mode: «Enso» se actualizó; /reload para verlo aquí antes de guardar cambios."])
				end
			end)
		end
	end)
end

HUI:RegisterCommand("editmode", L["layout «Enso» del Edit Mode: /enso editmode actualizar | volver | off"], function(arg)
	arg = (arg or ""):lower()
	if arg == "volver" or arg == "restore" then
		HUI:RestoreEditModeLayout()
	elseif arg == "off" then
		CXCfg().editMode = "OFF"
		HUI:Print(L["Edit Mode: sincronización desactivada."])
	else
		CXCfg().editMode = nil
		HUI:SyncEditModeLayout(true)
		HUI:Print(L["Edit Mode: «Enso» actualizado."])
	end
end)
