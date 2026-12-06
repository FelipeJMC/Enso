-- HardwareUI · Distribuciones de paneles (modo mover, UM-1)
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
}

local EDGE = HUI.MAG_EDGE or 8 -- margen con el borde de la pantalla
local GAP = 12                -- hueco entre paneles

-- Barras que pueden estar apagadas (Blizzard / Edit Mode): solo cuentan si se ven
local NEEDS_SHOWN = {
	bar1 = true, bar2 = true, bar3 = true, bar8 = true,
	side = true, side2 = true, bar5 = true, bar7 = true,
	stance = true, pet = true,
}

local W, H -- tamaño de la pantalla
local moved, used -- paneles movidos · rectángulos ocupados {l, b, r, t}

-- Panel disponible: frame, ancho, alto (unidades de UIParent)
local function Get(key)
	local f = HUI.movables[key]
	if not f or HUI.layout.hidden[key] then return end
	if NEEDS_SHOWN[key] and not f:IsShown() then return end
	local s = HUI.RelScale(f)
	local w, h = (f:GetWidth() or 0) * s, (f:GetHeight() or 0) * s
	if w < 2 or h < 2 then return end
	return f, w, h
end

local function Place(key, point, x, y)
	local f, w, h = Get(key)
	if not f then return end
	HUI:PlaceFrame(f, point, x, y)
	moved[#moved + 1] = f
	local l, b = HUI:ScreenRect(f)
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
	if f and f:IsShown() then return HUI:ScreenRect(f) end
end

-- Lo que no se mueve y hay que esquivar
local function Obstacles()
	local o = {}
	local chat = HUI.modules.Chat and HUI.modules.Chat.panel or ChatFrame1
	local cl, cb, cw, ch = Rect(chat)
	o.chatTop = cl and (cb + ch) or H * 0.3
	o.chatRight = cl and (cl + cw) or 440
	-- (con el minimapa dentro de CX-1, NV-1 no está: se esquiva la zona de Blizzard)
	local nv = HUI.modules.Minimap
	local mm = (nv and not nv.docked and nv.panel) or MinimapCluster
	local ml, mb = Rect(mm)
	o.mmLeft = ml or (W - 240)
	o.mmBottom = mb or (H - 260)
	local ob = HUI.modules.Objectives and HUI.modules.Objectives.panel or ObjectiveTrackerFrame
	local ol = Rect(ob)
	o.objLeft = ol and math.min(ol, o.mmLeft) or o.mmLeft
	return o
end

-- Hueco libre entre UF-1 y UF-2 (centro de la pantalla, ancho)
local function UFGap()
	local UF = HUI.UF
	if not (UF and UF.player and UF.target and UF.player.holder and UF.target.holder) then return 0 end
	local pl, _, pw = HUI:ScreenRect(UF.player.holder)
	local tl = HUI:ScreenRect(UF.target.holder)
	if not (pl and tl) then return 0 end
	return math.max(0, tl - (pl + pw))
end

---------------------------------------------------------------------------
-- Piezas comunes
---------------------------------------------------------------------------
-- Consola, barras pequeñas en sus esquinas y barras horizontales extra.
-- Devuelve la y libre encima y los bordes de la consola.
local function BottomCenter()
	local y = EDGE
	local cw, ch = Place("console", "BOTTOM", 0, y)
	cw = cw or 600
	local cl, cr = W / 2 - cw / 2, W / 2 + cw / 2
	if ch then y = y + ch + GAP end

	-- Postura en la esquina izquierda, mascota en la derecha
	local _, sh = Place("stance", "BOTTOMLEFT", cl, y)
	local _, ph = Place("pet", "BOTTOMRIGHT", cr - W, y)
	local rowH = math.max(sh or 0, ph or 0)
	if rowH > 0 then y = y + rowH + GAP end

	y = Stack({ "bar1", "bar2", "bar8", "bar3" }, "BOTTOM", 0, y, 1)

	-- A los lados de la consola, de abajo arriba
	Stack({ "professions", "mountbar", "camp" }, "BOTTOMRIGHT", (cl - GAP) - W, EDGE, 1)
	Stack({ "consumables", "ammo", "raidcds" }, "BOTTOMLEFT", cr + GAP, EDGE, 1)
	return y, cl, cr
end

-- Esquina inferior derecha, barras verticales a su izquierda, arriba y derecha
local function Edges(o)
	local x = -EDGE
	local cornerW = Size({ "menu", "queue", "meter", "tooltip" })
	Stack({ "menu", "queue", "meter", "tooltip" }, "BOTTOMRIGHT", x, EDGE, 1)
	if cornerW > 0 then x = x - cornerW - GAP end
	Row({ "side", "side2", "bar5", "bar7" }, "BOTTOMRIGHT", x, EDGE, -1)

	-- Arriba al centro
	Stack({ "databar", "combat", "reminders" }, "TOP", 0, -EDGE, -1)

	-- Arriba a la derecha: auras junto al minimapa, debajo la columna de
	-- información, a la izquierda de los objetivos
	local bx = (o.mmLeft - GAP) - W
	local _, bh = Place("buffs", "TOPRIGHT", bx, -EDGE)
	local top = -EDGE - (bh and (bh + GAP) or 0)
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
	local y = BottomCenter()
	local above = UnitFrames(y)
	CenterExtras(y, above)
	-- Grupo y banda: a la izquierda, encima del chat
	SideSlot({ "party", "raid20", "raid40" }, EDGE, o.chatTop + GAP)
	Edges(o)
end

function PRESETS.HEALER(o)
	local y = BottomCenter()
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
	Edges(o)
end

function PRESETS.FOCUS(o)
	local y = BottomCenter()
	-- Tu lanzamiento justo encima de las barras, al centro
	local _, ch = Place("cast_player", "BOTTOM", 0, y)
	if ch then y = y + ch + GAP end
	CenterExtras(y, y)
	local _, eh = Size({ "skyriding", "extra" })
	-- UF-1/UF-2 más arriba (a la altura del tercio inferior), a los lados
	local ufBase = math.max(y + (eh > 0 and (eh + GAP) * 2 or 0), H * 0.28)
	UnitFrames(ufBase, true)
	SideSlot({ "party", "raid20", "raid40" }, EDGE, o.chatTop + GAP)
	Edges(o)
end

function HUI:Arrange(id)
	local fn = PRESETS[id]
	if not fn then return end
	if InCombatLockdown() then return self:Print(L["No disponible en combate."]) end
	W, H = UIParent:GetWidth(), UIParent:GetHeight()
	-- Deshacer de una vez: se guarda el estado de todos los paneles
	local all = {}
	for _, f in pairs(self.movables) do all[#all + 1] = f end
	self:CaptureUndoBatch(all)
	moved, used = {}, {}
	local ok, err = pcall(fn, Obstacles())
	if not ok then geterrorhandler()(err) end
	for _, f in ipairs(moved) do self:ApplyLayout(f) end
	self:Sound("toggle")
	self:NotifyUnlockUI()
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
		if not self.layout.hidden[key] and f:IsShown() then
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
