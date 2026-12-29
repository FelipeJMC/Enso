-- Enso · CD-1 · gestor de reutilizaciones (2026-12-22)
--
-- El juego trae su gestor de reutilizaciones (Esenciales, Utilidades, Buffs
-- seguidos y Barras seguidas). No lo sustituimos: QUÉ hechizos van en cada
-- fila lo sigue decidiendo el gestor de Blizzard (Modo edición). CD-1:
--   · viste cada icono con la piel del estilo (MINIMAL redondeado sobre filo
--     negro, TÁCTICO cuadrado con borde, ALEGRE «caramelo», ESTELAR con
--     esquinas cortadas); proc = filo del color del estilo, sin brillo
--   · coloca las filas él mismo: BAJO EL CÍRCULO (o bajo UF-1/UF-2) o
--     LIBRES (MOVE UI), con su tamaño, separación, iconos por fila y hacia
--     dónde crecen
--   · cuándo se ve cada fila (siempre, en combate, con enemigo), el formato
--     del tiempo y si se tiñe fuera de alcance o sin recurso
--
-- MUY IMPORTANTE (datos secretos de Midnight): nunca llamamos a funciones del
-- gestor ni escribimos campos en sus marcos. Solo texturas, fuentes, tamaños
-- y anclajes visuales; lo nuestro va en tablas aparte (data[item]). Cada
-- icono se viste dentro de un pcall: si algo falla, queda como lo dibuja
-- Blizzard y el gestor sigue funcionando.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local CD = HUI:NewModule("Cooldowns")

local T = [[Interface\AddOns\Enso\Media\Textures\]]
local VIEWERS = {
	EssentialCooldownViewer = "icon",
	UtilityCooldownViewer   = "icon",
	BuffIconCooldownViewer  = "icon",
	BuffBarCooldownViewer   = "bar",
}

-- Filas: visor de Blizzard y valores de serie
CD.ROWS = {
	{ key = "ess",  viewer = "EssentialCooldownViewer", label = L["ESENCIALES"],     size = 46, gap = 4, perRow = 8,  font = 16 },
	{ key = "uti",  viewer = "UtilityCooldownViewer",   label = L["UTILIDADES"],     size = 34, gap = 4, perRow = 10, font = 13 },
	{ key = "buff", viewer = "BuffIconCooldownViewer",  label = L["BUFFS SEGUIDOS"], size = 30, gap = 4, perRow = 10, font = 11 },
	{ key = "bars", viewer = "BuffBarCooldownViewer",   label = L["BARRAS SEGUIDAS"], bars = true },
}
local ROW = {}
for _, r in ipairs(CD.ROWS) do ROW[r.key] = r end
local ROW_OF_VIEWER = {}
for _, r in ipairs(CD.ROWS) do ROW_OF_VIEWER[r.viewer] = r.key end

local data = setmetatable({}, { __mode = "k" }) -- lo nuestro de cada icono
local skinned = setmetatable({}, { __mode = "k" })

local function IsSecret(v) return issecretvalue and issecretvalue(v) end

---------------------------------------------------------------------------
-- Ajustes
---------------------------------------------------------------------------
local function DB()
	HUI.db.cooldowns = HUI.db.cooldowns or {}
	return HUI.db.cooldowns
end

-- Valores de serie de las opciones que no dependen de la fila
-- (dir: H / V · shape: STYLE / SQUARE / ROUND · ooc: opacidad fuera de
-- combate en %)
local OPT_DEF = { vis = "ALWAYS", grow = "CENTER", range = "TINT", mana = "TINT", time = "SEC",
	dir = "H", shape = "STYLE", ooc = 100 }
local function Def(key, k)
	local r = ROW[key]
	if k == "managed" then return not (r and r.bars) end
	if OPT_DEF[k] ~= nil then return OPT_DEF[k] end
	return r and r[k]
end

-- Opción de una fila (o la de serie)
function CD:Opt(key, k)
	local rows = DB().rows
	local v = rows and rows[key] and rows[key][k]
	if v ~= nil then return v end
	return Def(key, k)
end

local function SetRaw(key, k, v)
	local db = DB()
	db.rows = db.rows or {}
	db.rows[key] = db.rows[key] or {}
	if v == Def(key, k) then v = nil end
	db.rows[key][k] = v
	if not next(db.rows[key]) then db.rows[key] = nil end
end

function CD:SetOpt(key, k, v)
	SetRaw(key, k, v)
	self:Apply(key)
end

-- Iconos por fila que la persona tenía en el gestor de Blizzard (instalador)
function CD:ApplyCensus(cdm)
	for _, key in ipairs({ "ess", "uti", "buff" }) do
		if cdm[key] then SetRaw(key, "perRow", cdm[key]) end
	end
	self:Apply()
end

-- Letra de cargas y acumulaciones: la suya o el 80 % de la del tiempo
function CD:ChargeSize(key)
	return self:Opt(key, "chargeFont") or math.max(9, math.floor((self:Opt(key, "font") or 14) * 0.8 + 0.5))
end

-- COPIAR ESTA FILA A LAS DEMÁS: los mismos valores (no el sitio)
local COPY = { "size", "gap", "perRow", "font", "chargeFont", "vis", "grow", "range", "mana", "time", "dir", "shape", "ooc" }
function CD:CopyRow(from)
	local shapeChanged = false
	for _, r in ipairs(self.ROWS) do
		if not r.bars and r.key ~= from then
			if self:Opt(r.key, "shape") ~= self:Opt(from, "shape") then shapeChanged = true end
			for _, k in ipairs(COPY) do
				local v = self:Opt(from, k)
				if k == "chargeFont" then v = DB().rows and DB().rows[from] and DB().rows[from].chargeFont end
				SetRaw(r.key, k, v)
			end
		end
	end
	self:Apply()
	return shapeChanged
end

-- Aviso de la fila elegida: el gestor apagado o la fila oculta por Blizzard
-- en el Modo edición (entonces no hay iconos que vestir ni colocar)
function CD:Warn(key)
	local get = (C_CVar and C_CVar.GetCVar) or GetCVar
	if get and get("cooldownViewerEnabled") ~= "1" then
		return L["El gestor de Blizzard está apagado: CD-1 no tiene iconos que mostrar."]
	end
	local r = ROW[key]
	local v = r and _G[r.viewer]
	if v and v.GetSettingValue then
		local E = Enum and Enum.EditModeCooldownViewerSetting
		local V = Enum and Enum.CooldownViewerVisibleSetting
		local ok, val = pcall(v.GetSettingValue, v, (E and E.VisibleSetting) or 6)
		if ok and not IsSecret(val) and val == ((V and V.Hidden) or 2) then
			return L["Blizzard oculta esta fila en el Modo edición (Visibilidad: Oculto). Cámbialo ahí o no saldrán iconos."]
		end
	end
end

-- Piel: COMO STYLE sigue al estilo de la interfaz
function CD:Look()
	local l = DB().look
	if l and l ~= "STYLE" then return l end
	if HUI.isMinimal then return "MINIMAL" end
	if HUI.isAlegre then return "ALEGRE" end
	if HUI.isEstelar then return "ESTELAR" end
	return "TACTICAL"
end

function CD:Place() return DB().place or "CIRCLE" end

---------------------------------------------------------------------------
-- Piezas comunes
---------------------------------------------------------------------------
local function ClearMasks(icon)
	for i = icon:GetNumMaskTextures(), 1, -1 do
		icon:RemoveMaskTexture(icon:GetMaskTexture(i))
	end
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
end

-- El marco redondeado de Blizzard no tiene nombre: lo buscamos por su atlas
local function KillAtlas(frame, atlas)
	for _, r in ipairs({ frame:GetRegions() }) do
		if r:IsObjectType("Texture") and r.GetAtlas and r:GetAtlas() == atlas then
			HUI:KillTexture(r)
		end
	end
end

-- Forma de cada piel: relleno, filo, máscara y si el relleno se corta en 9
local SHAPES = {
	MINIMAL = { fill = "round_s_fill.tga", edge = "round_s_edge.tga" },
	ALEGRE  = { fill = "round_fill.tga",   edge = "round_edge.tga" },
	ESTELAR = { fill = "cham_s_fill.tga",  edge = "cham_s_edge.tga", slice = true },
}

-- FORMA elegida por fila: COMO STYLE, CUADRADA (la caja de TÁCTICO) o REDONDA
local ROUND = { fill = "port_circle.tga", edge = "ring.tga" }
local function ShapeOf(key, look)
	local s = CD:Opt(key, "shape")
	if s == "ROUND" then return ROUND end
	if s == "SQUARE" then return nil end
	return SHAPES[look]
end

-- Color del filo de proc y de la cuenta atrás según la piel
local function ProcColor(look)
	if look == "ALEGRE" then return { 0.96, 0.72, 0.20 } end
	if look == "ESTELAR" then return C.border end
	return C.accent
end
local function TimeColor(look)
	if look == "ESTELAR" then return 0.56, 0.85, 1.00 end
	return 1, 1, 1
end

-- Fuente de la cuenta atrás, una por fila (cambiar su tamaño la cambia en
-- todos los iconos de la fila a la vez)
local fonts = {}
local function RowFont(key)
	local f = fonts[key]
	if not f then
		f = CreateFont("Enso_CD1Font_" .. key)
		fonts[key] = f
	end
	local size = CD:Opt(key, "font") or 14
	f:SetFont(M.fontBold, HUI:FS(size), "OUTLINE")
	f:SetTextColor(TimeColor(CD:Look()))
	return f, "Enso_CD1Font_" .. key
end

-- Caja cuadrada hacia dentro (TÁCTICO): Blizzard resta 4 px al espaciado del
-- Modo edición para que sus iconos redondeados se toquen
local INSET = 2
local function InsetBox(item, inset)
	local bg = item:CreateTexture(nil, "BACKGROUND")
	bg:SetTexture(M.white)
	bg:SetVertexColor(unpack(C.bgHi))
	bg:SetPoint("TOPLEFT", inset, -inset)
	bg:SetPoint("BOTTOMRIGHT", -inset, inset)
	local function Line(p1, p2, vertical)
		local t = HUI:CreateLine(item, nil, vertical)
		t:SetPoint(p1, bg, p1)
		t:SetPoint(p2, bg, p2)
	end
	Line("TOPLEFT", "TOPRIGHT")
	Line("BOTTOMLEFT", "BOTTOMRIGHT")
	Line("TOPLEFT", "BOTTOMLEFT", true)
	Line("TOPRIGHT", "BOTTOMRIGHT", true)
	return bg
end

-- Borde de debuff: dentro de su propio marco DebuffBorder (se ve cuando
-- Blizzard decide), con la forma de la piel
local function DebuffEdge(item, target, look)
	local db = item.DebuffBorder
	if not (db and db.Texture) then return end
	HUI:KillTexture(db.Texture)
	local r, g, b = 0.90, 0.25, 0.22
	local sh = SHAPES[look]
	if sh then
		local t = db:CreateTexture(nil, "OVERLAY")
		t:SetAllPoints(target)
		if sh.slice then HUI:Slice(t, sh.edge, 8) else t:SetTexture(T .. sh.edge) end
		t:SetVertexColor(r, g, b, 1)
		return
	end
	local function Edge(p1, p2, vertical)
		local t = db:CreateTexture(nil, "OVERLAY")
		t:SetColorTexture(r, g, b, 1)
		t:SetPoint(p1, target, p1)
		t:SetPoint(p2, target, p2)
		if vertical then HUI:Px(t, true, 2) else HUI:Px(t, false, 2) end
	end
	Edge("TOPLEFT", "TOPRIGHT")
	Edge("BOTTOMLEFT", "BOTTOMRIGHT")
	Edge("TOPLEFT", "BOTTOMLEFT", true)
	Edge("TOPRIGHT", "BOTTOMRIGHT", true)
end

-- Tiempo: segundos, décimas por debajo de 3 s o sin números
local function ApplyTime(cd, key)
	if not cd then return end
	local mode = CD:Opt(key, "time")
	if cd.SetHideCountdownNumbers then pcall(cd.SetHideCountdownNumbers, cd, mode == "NONE") end
	if cd.SetCountdownMillisecondsThreshold then
		pcall(cd.SetCountdownMillisecondsThreshold, cd, mode == "TENTHS" and 3 or 0)
	end
	local _, name = RowFont(key)
	if cd.SetCountdownFont then pcall(cd.SetCountdownFont, cd, name) end
end

-- Fuera de alcance / sin recurso: Blizzard tiñe el icono (rojo / azul). Con
-- NADA lo devolvemos al blanco.
local function WatchTint(icon, key)
	local busy
	hooksecurefunc(icon, "SetVertexColor", function(t, r, g, b)
		if busy or IsSecret(r) or IsSecret(g) or IsSecret(b) or type(r) ~= "number" then return end
		local range = r > 0.6 and g < 0.45 and b < 0.45
		local mana = b > 0.6 and r < 0.6 and g < 0.75
		if (range and CD:Opt(key, "range") == "NONE") or (mana and CD:Opt(key, "mana") == "NONE") then
			busy = true
			t:SetVertexColor(1, 1, 1)
			busy = false
		end
	end)
end

-- ZEN / POP: cuatro lados para trazar el filo de proc, que acaban como el
-- filo final: con la forma del estilo, el propio filo hace de máscara y cada
-- lado (media casilla de ancho) descubre su mitad, así al cerrar ya está
-- entero; recortado (ESTELAR) las líneas no llegan a las esquinas cortadas;
-- cuadrado, con el alfa del filo final (0.35).
CD.PROC_SQUARE_ALPHA = 0.35
CD.PROC_SLICE_INSET = 4
local function ProcSides(item, target, sh, color)
	if not (HUI.isMinimal or HUI.isAlegre) then return end
	local mask
	if sh and not sh.slice then
		mask = item:CreateMaskTexture()
		mask:SetTexture(T .. sh.edge, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		mask:SetAllPoints(item)
	end
	local area = sh and item or target
	local alpha = sh and 1 or CD.PROC_SQUARE_ALPHA
	local k = (sh and sh.slice) and CD.PROC_SLICE_INSET or 0
	local function Side(p1, x1, y1, p2, x2, y2)
		local t = item:CreateTexture(nil, "OVERLAY", nil, 6)
		t:SetColorTexture(color[1], color[2], color[3], alpha)
		t:SetPoint(p1, area, p1, x1, y1)
		t:SetPoint(p2, area, p2, x2, y2)
		if mask then t:AddMaskTexture(mask) end
		t:Hide()
		return t
	end
	local sides = {
		Side("TOPLEFT", k, 0, "TOPRIGHT", -k, 0), Side("TOPRIGHT", 0, -k, "BOTTOMRIGHT", 0, k),
		Side("BOTTOMLEFT", k, 0, "BOTTOMRIGHT", -k, 0), Side("TOPLEFT", 0, -k, "BOTTOMLEFT", 0, k),
	}
	sides.masked = mask ~= nil
	HUI:MakeStroke(sides)
	return sides
end

local function HideSides(D)
	for _, t in ipairs(D.sides) do t:Hide() end
end

-- Proc encendido: trazado (ZEN / POP) o de golpe
local function ShowProc(item, D)
	if D.ring:IsShown() then return end
	if D.sides then
		if HUI:Stroking(D.sides) then return end
		-- con máscara, cada lado es media casilla: entre los cuatro descubren
		-- el filo entero, esquinas redondeadas incluidas
		local th = D.sides.masked and math.max(3, item:GetWidth() * 0.5) or 2
		D.sides[1]:SetHeight(th)
		D.sides[2]:SetWidth(th)
		D.sides[3]:SetHeight(th)
		D.sides[4]:SetWidth(th)
		if HUI:StrokeIn(D.sides, D.done) then return end
		HideSides(D)
	end
	D.ring:Show()
end

local function HideProc(D)
	if D.sides then
		HUI:StopStroke(D.sides)
		HideSides(D)
	end
	D.ring:Hide()
end

---------------------------------------------------------------------------
-- Iconos (Esenciales, Utilidades, Buffs seguidos)
---------------------------------------------------------------------------
local function SkinIcon(item, key)
	local icon = item.Icon
	if not icon or not icon.IsObjectType or not icon:IsObjectType("Texture") then return end
	local look = CD:Look()
	local D = {}
	data[item] = D
	D.key = key

	ClearMasks(icon)
	KillAtlas(item, "UI-HUD-CoolDownManager-IconOverlay")
	local sh = ShapeOf(key, look)
	local target
	if sh then
		-- Relleno (filo de la casilla) y el icono 2 px dentro, con la forma
		local back = item:CreateTexture(nil, "BACKGROUND", nil, -7)
		back:SetAllPoints(item)
		if sh.slice then HUI:Slice(back, sh.fill, 8) else back:SetTexture(T .. sh.fill) end
		if look == "MINIMAL" then back:SetVertexColor(0, 0, 0, 0.9)
		elseif look == "ALEGRE" then back:SetVertexColor(1, 1, 1, 0.22)
		else back:SetVertexColor(0.42, 0.29, 0.09, 1) end
		D.back = back
		icon:ClearAllPoints()
		icon:SetPoint("TOPLEFT", item, "TOPLEFT", 2, -2)
		icon:SetPoint("BOTTOMRIGHT", item, "BOTTOMRIGHT", -2, 2)
		local mk = item:CreateMaskTexture()
		mk:SetTexture(T .. sh.fill, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		mk:SetAllPoints(icon)
		icon:AddMaskTexture(mk)
		target = icon
		if look == "ESTELAR" and sh.slice then
			local edge = item:CreateTexture(nil, "OVERLAY", nil, -1)
			edge:SetAllPoints(item)
			HUI:Slice(edge, sh.edge, 8)
			edge:SetVertexColor(1.00, 0.71, 0.24, 0.55)
		end
	else
		-- TÁCTICO: cuadrado, caja hacia dentro y el icono 1 px dentro
		local box = InsetBox(item, INSET)
		icon:ClearAllPoints()
		icon:SetPoint("TOPLEFT", item, "TOPLEFT", INSET + 1, -(INSET + 1))
		icon:SetPoint("BOTTOMRIGHT", item, "BOTTOMRIGHT", -(INSET + 1), INSET + 1)
		target = box
	end
	DebuffEdge(item, target, look)

	-- Reutilización: barrido con la forma del icono
	local cd = item.Cooldown
	if cd then
		cd:ClearAllPoints()
		cd:SetAllPoints(icon)
		if sh and not sh.slice then pcall(cd.SetSwipeTexture, cd, T .. sh.fill)
		else pcall(cd.SetSwipeTexture, cd, M.white) end
		pcall(cd.SetSwipeColor, cd, 0, 0, 0, 0.72)
		ApplyTime(cd, key)
		HUI:InkCooldown(cd) -- ZEN / POP: filo de tinta en el barrido
	end

	-- Proc / activo: filo del color de la piel, sin brillo
	local pc = ProcColor(look)
	local ring = item:CreateTexture(nil, "OVERLAY", nil, 6)
	ring:SetAllPoints(item)
	if sh then
		if sh.slice then HUI:Slice(ring, sh.edge, 8) else ring:SetTexture(T .. sh.edge) end
	else
		ring:SetTexture(M.white)
		ring:ClearAllPoints()
		ring:SetPoint("TOPLEFT", target, "TOPLEFT", -1, 1)
		ring:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", 1, -1)
		ring:SetAlpha(0.35)
	end
	ring:SetVertexColor(pc[1], pc[2], pc[3], 1)
	ring:Hide()
	D.ring = ring
	D.sides = ProcSides(item, target, sh, pc)
	if D.sides then
		D.done = function() HideSides(D) ring:Show() end
	end

	-- Cargas y acumulaciones: abajo a la derecha
	local size = CD:ChargeSize(key)
	local charges = item.ChargeCount and item.ChargeCount.Current
	if charges then
		charges:SetFont(M.fontBold, HUI:FS(size), "OUTLINE")
		charges:ClearAllPoints()
		charges:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", -1, 1)
		D.charges = charges
	end
	local stacks = item.Applications and item.Applications.Applications
	if stacks then
		stacks:SetFont(M.fontBold, HUI:FS(size), "OUTLINE")
		stacks:ClearAllPoints()
		stacks:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", -1, 1)
		D.stacks = stacks
	end

	WatchTint(icon, key)
	-- Cada vez que un icono aparece o se va, la fila se recoloca
	item:HookScript("OnShow", function() CD:Queue(key) end)
	item:HookScript("OnHide", function() CD:Queue(key) end)
end

---------------------------------------------------------------------------
-- Barras de buffs (Barras seguidas): planas, con el color de la piel
---------------------------------------------------------------------------
local function SkinBar(item)
	local look = CD:Look()
	local holder = item.Icon
	local icon = holder and holder.Icon
	if icon then
		ClearMasks(icon)
		KillAtlas(holder, "UI-HUD-CoolDownManager-IconOverlay")
		if look == "MINIMAL" then
			local mk = holder:CreateMaskTexture()
			mk:SetTexture(T .. "round_s_fill.tga", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
			mk:SetAllPoints(icon)
			icon:AddMaskTexture(mk)
		else
			HUI:CreateBorder(holder)
		end
		DebuffEdge(item, holder, look)
	end
	local stacks = holder and holder.Applications
	if stacks and stacks.SetFont then stacks:SetFont(M.fontBold, HUI:FS(10), "OUTLINE") end

	local bar = item.Bar
	if bar then
		bar:SetStatusBarTexture(M.white)
		local col = (look == "ALEGRE" and { 0.56, 0.45, 0.96 }) or (look == "ESTELAR" and { 1.00, 0.71, 0.24 }) or C.accent
		bar:SetStatusBarColor(col[1], col[2], col[3], 1)
		if bar.BarBG then HUI:KillTexture(bar.BarBG) end
		if bar.Pip then HUI:KillTexture(bar.Pip) end
		HUI:CreateBackground(bar, C.bg)
		if look == "MINIMAL" then
			if bar.huiBg then bar.huiBg:SetVertexColor(0, 0, 0, 0.6) end
		else
			HUI:CreateBorder(bar)
		end
		if bar.Name then bar.Name:SetFont(M.fontBold, HUI:FS(11), HUI.isMinimal and "OUTLINE" or "") end
		if bar.Duration then bar.Duration:SetFont(M.font, HUI:FS(11), HUI.isMinimal and "OUTLINE" or "") end
	end
end

---------------------------------------------------------------------------
-- Enganche con los visores
---------------------------------------------------------------------------
local function Skin(item, kind, key)
	if skinned[item] then return end
	skinned[item] = true
	local ok, err
	if kind == "bar" then ok, err = pcall(SkinBar, item)
	else ok, err = pcall(SkinIcon, item, key) end
	if not ok then
		-- No rompemos nada: el icono se queda con el aspecto de Blizzard
		CD.lastError = err
		HUI.db.debug = HUI.db.debug or {}
		HUI.db.debug.cooldownErrors = HUI.db.debug.cooldownErrors or {}
		local k = kind .. ":" .. tostring(key)
		HUI.db.debug.cooldownErrors[k] = HUI.db.debug.cooldownErrors[k] or tostring(err)
	end
	if key then CD:Queue(key) end
end

local LAYOUT_METHODS = { "RefreshLayout", "Layout", "UpdateLayout", "MarkDirty" }

function CD:HookViewer(name, kind)
	local viewer = _G[name]
	if not viewer or self.hooked[viewer] then return end
	self.hooked[viewer] = true
	local key = ROW_OF_VIEWER[name]
	-- Iconos que se creen a partir de ahora
	if viewer.OnAcquireItemFrame then
		hooksecurefunc(viewer, "OnAcquireItemFrame", function(_, item) Skin(item, kind, key) end)
	end
	-- Iconos que ya existen (hijos directos del visor)
	for _, child in ipairs({ viewer:GetChildren() }) do
		if child.Icon or child.Bar then Skin(child, kind, key) end
	end
	-- Cuando Blizzard recoloca la fila, la volvemos a colocar nosotros
	if kind == "icon" then
		for _, m in ipairs(LAYOUT_METHODS) do
			if type(viewer[m]) == "function" then
				hooksecurefunc(viewer, m, function() CD:Queue(key) end)
			end
		end
		viewer:HookScript("OnShow", function() CD:Queue(key) end)
		viewer:HookScript("OnSizeChanged", function() CD:Queue(key) end)
	end
end

function CD:HookAll()
	for name, kind in pairs(VIEWERS) do self:HookViewer(name, kind) end
	self:HookCenter()
	self:HookProcs()
end

-- Proc: el juego enciende un brillo en el icono; lo cambiamos por el filo
function CD:HookProcs()
	if self.procHooked then return end
	local SAM = ActionButtonSpellAlertManager
	if not (SAM and SAM.ShowAlert and SAM.HideAlert) then return end
	self.procHooked = true
	hooksecurefunc(SAM, "ShowAlert", function(_, f)
		local D = f and data[f]
		if not (D and D.ring) then return end
		ShowProc(f, D)
		local a = f.SpellActivationAlert
		if a and a.SetAlpha then D.alert = a a:SetAlpha(0) end
	end)
	hooksecurefunc(SAM, "HideAlert", function(_, f)
		local D = f and data[f]
		if not D then return end
		if D.ring then HideProc(D) end
		-- (el brillo vuelve a la reserva de Blizzard: sin nuestro alfa)
		if D.alert then D.alert:SetAlpha(1) D.alert = nil end
	end)
end

---------------------------------------------------------------------------
-- COLOCACIÓN: cada fila tiene su soporte (Enso_CD1_<fila>). Los
-- iconos siguen siendo hijos del visor de Blizzard (su visibilidad la manda
-- el juego) pero se anclan al soporte con el tamaño y la separación de CD-1.
---------------------------------------------------------------------------
local FREE_DEFAULT = {
	ess  = { "CENTER", "CENTER", 0, -190 },
	uti  = { "CENTER", "CENTER", 0, -240 },
	buff = { "CENTER", "CENTER", 0, -40 },
}

function CD:Queue(key)
	if not key or not self.holders or not self.holders[key] then return end
	self.dirty = self.dirty or {}
	self.dirty[key] = true
	if self.queued then return end
	self.queued = true
	C_Timer.After(0, function()
		CD.queued = nil
		local d = CD.dirty
		CD.dirty = {}
		for k in pairs(d) do CD:Layout(k) end
	end)
end

local function LayoutIndex(item)
	local ok, v = pcall(function() return item.layoutIndex end)
	if ok and type(v) == "number" and not IsSecret(v) then return v end
	return nil
end

function CD:Items(key)
	local r = ROW[key]
	local v = r and _G[r.viewer]
	local list = {}
	if not v then return list end
	for i, c in ipairs({ v:GetChildren() }) do
		if data[c] and c:IsShown() then
			list[#list + 1] = { f = c, i = LayoutIndex(c) or (1000 + i) }
		end
	end
	table.sort(list, function(a, b) return a.i < b.i end)
	return list
end

function CD:Layout(key)
	local h = self.holders and self.holders[key]
	if not h or not self:Opt(key, "managed") then return end
	local sz = math.max(16, self:Opt(key, "size") or 36)
	local gap = math.max(0, self:Opt(key, "gap") or 4)
	local per = math.max(1, self:Opt(key, "perRow") or 8)
	local grow = self:Opt(key, "grow")
	-- VERTICAL: columnas en vez de filas (CRECE DESDE: izquierda = arriba)
	local vert = self:Opt(key, "dir") == "V"
	local list = self:Items(key)
	local n = #list
	local lines = math.max(1, math.ceil(n / per))
	local W = per * (sz + gap) - gap
	local T = lines * (sz + gap) - gap
	if vert then h:SetSize(T, W) else h:SetSize(W, T) end
	local hs = h:GetEffectiveScale()
	for i, e in ipairs(list) do
		local it = e.f
		local r, c = math.floor((i - 1) / per), (i - 1) % per
		local inRow = math.min(per, n - r * per)
		local rowW = inRow * (sz + gap) - gap
		local x0 = (grow == "LEFT" and 0) or (grow == "RIGHT" and (W - rowW)) or (W - rowW) / 2
		local k = hs / it:GetEffectiveScale()
		local along, across = x0 + c * (sz + gap), r * (sz + gap)
		if vert then along, across = across, along end
		local px, py, ps = along * k, -across * k, sz * k
		-- (solo si cambia: así no peleamos cada cuadro con el diseño de Blizzard)
		pcall(function()
			local p1, rel, p2, ox, oy = it:GetPoint(1)
			if it:GetNumPoints() ~= 1 or p1 ~= "TOPLEFT" or rel ~= h or p2 ~= "TOPLEFT"
				or math.abs((ox or 0) - px) > 0.05 or math.abs((oy or 0) - py) > 0.05 then
				it:ClearAllPoints()
				it:SetPoint("TOPLEFT", h, "TOPLEFT", px, py)
			end
			if math.abs(it:GetWidth() - ps) > 0.05 or math.abs(it:GetHeight() - ps) > 0.05 then
				it:SetSize(ps, ps)
			end
		end)
	end
end

-- EN EL CÍRCULO: con el círculo de MINIMAL los buffs seguidos van ENCIMA
-- y debajo las utilidades (pegadas al círculo) y luego las esenciales.
-- Sin círculo, bajo UF-1/UF-2 como antes (buffs encima). Una fila
-- arrastrada en MOVE UI queda LIBRE (rows[key].free) y las que se apoyan
-- en ella la siguen.
-- RECURSOS (Modules/Resources.lua): su soporte «res» va entre el ancla y la
-- primera fila (TOP) o bajo la última (BOTTOM); si no tiene nada, se salta.
function CD:Docked(key)
	return self:Place() == "CIRCLE" and not self:Opt(key, "free")
end

-- Orden de la pila (puro): pares { fila, en qué se apoya } de arriba abajo;
-- "ANCHOR" = el círculo (o UF-1/UF-2 con offCircle)
function CD:DockChain(resPos, hasUti, hasEss, offCircle)
	local rows = {}
	local first, second = "uti", "ess"
	if offCircle then first, second = "ess", "uti" end
	local has = { uti = hasUti, ess = hasEss }
	if has[first] then rows[#rows + 1] = first end
	if has[second] then rows[#rows + 1] = second end
	if resPos == "TOP" then table.insert(rows, 1, "res")
	elseif resPos == "BOTTOM" then rows[#rows + 1] = "res" end
	local out, prev = {}, "ANCHOR"
	for _, k in ipairs(rows) do
		out[#out + 1] = { k, prev }
		prev = k
	end
	return out
end

-- f cuelga (directa o indirectamente) de target por sus anclajes
local function DependsOn(f, target)
	local seen = {}
	local function walk(x)
		if seen[x] then return false end
		seen[x] = true
		local ok, n = pcall(x.GetNumPoints, x)
		if not ok or type(n) ~= "number" then return false end
		for i = 1, n do
			local _, rel = x:GetPoint(i)
			if rel == target then return true end
			if type(rel) == "table" and rel.GetNumPoints and walk(rel) then return true end
		end
		return false
	end
	return walk(f)
end

function CD:Holder(key)
	if key == "res" then return self.resHolder end
	return self.holders and self.holders[key]
end

function CD:Dock(key)
	local h = self:Holder(key)
	if not h then return end
	local circle = _G.Enso_Circle
	local uf = (HUI.movables and HUI.movables.unitframes) or (HUI.UF and HUI.UF.group)
	local anchor = (circle and circle:IsVisible() and circle) or uf or UIParent
	local isC = anchor == circle
	local H = self.holders
	local function On(k) return H[k] and self:Opt(k, "managed") end
	h:ClearAllPoints()
	if key == "buff" then
		h:SetPoint("BOTTOM", anchor, "TOP", 0, isC and 16 or 12)
		return
	end
	local RS = HUI.RS
	local resPos = RS and RS.ResPos and RS:ResPos() or nil
	local list = self:DockChain(resPos, On("uti"), On("ess"), not isC)
	-- RECURSOS ARRIBA con la fila de debajo suelta (estándar de ZEN): encima
	-- de esa fila y anclado a ella (la sigue si se arrastra), no bajo el
	-- círculo, donde quedaría encima de las filas
	if key == "res" and resPos == "TOP" then
		for _, e in ipairs(list) do
			local row = e[2] == "res" and self.holders[e[1]]
			-- (si la fila aún cuelga de los recursos, no: sería un ciclo)
			if row and not self:Docked(e[1]) and not DependsOn(row, h) then
				h:SetPoint("BOTTOM", row, "TOP", 0, 6)
				return
			end
		end
	end
	for _, e in ipairs(list) do
		if e[1] == key then
			local to = e[2] ~= "ANCHOR" and self:Holder(e[2])
			-- Lo de arriba aún cuelga de esta fila (orden de antes): la fila
			-- vuelve a la pila con los recursos colgando de ella, o el círculo
			-- reaparece y invierte el orden (sin él, utilidades cuelga de
			-- esenciales). Pasa ya bajo el ancla, sin ciclo; su propio Dock
			-- (después, en Redock) la deja en su sitio. Una fila suelta no se
			-- mueve: esta va bajo el ancla.
			if to and DependsOn(to, h) then
				if to == self.resHolder or self:Docked(e[2]) then
					to:ClearAllPoints()
					to:SetPoint("TOP", anchor, "BOTTOM", 0, -12)
				else
					to = nil
				end
			end
			if to then h:SetPoint("TOP", to, "BOTTOM", 0, -6)
			else h:SetPoint("TOP", anchor, "BOTTOM", 0, -12) end
			return
		end
	end
	h:SetPoint("TOP", anchor, "BOTTOM", 0, -12)
end

-- Volver a colocar todo lo que va en la pila (filas colocadas y recursos).
-- Soportes propios (sin plantilla segura): valen en combate; si alguno
-- quedara protegido, al salir de combate.
function CD:Redock()
	if not self.holders then return end
	if InCombatLockdown() then
		for _, k in ipairs({ "ess", "uti", "buff", "res" }) do
			local h = self:Holder(k)
			if h and h.IsProtected and h:IsProtected() then
				self.pendingRedock = true
				return
			end
		end
	end
	for _, k in ipairs({ "ess", "uti", "buff" }) do
		if self.holders[k] and self:Docked(k) then self:Dock(k) end
	end
	local RS = HUI.RS
	if self.resHolder and RS and RS.HasCD and RS:HasCD() then self:Dock("res") end
end

-- Ancho de la fila de esenciales (el de nuestro soporte) para RECURSOS;
-- en VERTICAL ese ancho es el grosor de la columna: nil (ancho propio)
function CD:RowsWidth()
	if self:Opt("ess", "dir") == "V" then return nil end
	local h = self.holders and self.holders.ess
	return h and h:GetWidth() or nil
end

-- Arrastrar una fila colocada en el círculo la suelta: queda donde está
-- (anclada a la pantalla) y desde ahí se mueve como cualquier panel
function CD:Undock(key)
	local h = self.holders and self.holders[key]
	if not h then return end
	local l, b = HUI:ScreenRect(h)
	local db = DB()
	db.rows = db.rows or {}
	db.rows[key] = db.rows[key] or {}
	db.rows[key].free = true
	h.huiDock = nil
	if l then
		local s = HUI.RelScale(h)
		h:ClearAllPoints()
		h:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l / s, b / s)
		HUI.db.positions[h.huiKey] = { "BOTTOMLEFT", "BOTTOMLEFT", l / s, b / s }
	else
		-- sin rectángulo: a su sitio suelto (guardado o de serie), sin el
		-- anclaje de la pila (los recursos van a apoyarse en ella)
		h:ClearAllPoints()
		HUI:RestorePosition(h)
	end
	-- (RECURSOS ARRIBA pasa a apoyarse en la fila suelta y la sigue)
	self:Redock()
end

function CD:BuildHolders()
	if self.holders then return end
	self.holders = {}
	for _, r in ipairs(self.ROWS) do
		if not r.bars then
			local h = CreateFrame("Frame", "Enso_CD1_" .. r.key, UIParent)
			h:SetSize(r.perRow * (r.size + r.gap), r.size)
			h:SetFrameStrata("LOW")
			self.holders[r.key] = h
			HUI:MakeMovable(h, "cd1" .. r.key, FREE_DEFAULT[r.key],
				{ label = "CD-1 · " .. r.label, mouseOnlyUnlocked = true })
			local key = r.key
			h.huiUndock = function() CD:Undock(key) end
		end
	end
	-- RECURSOS: soporte no movible que sigue a la pila (lo llena Resources)
	local rh = CreateFrame("Frame", "Enso_CD1_res", UIParent)
	rh:SetSize(232, 1)
	rh:SetFrameStrata("LOW")
	rh:Hide()
	self.resHolder = rh
	-- con ANCHO = FILAS las barras siguen a la fila de esenciales
	self.holders.ess:HookScript("OnSizeChanged", function()
		local RS = HUI.RS
		if RS and RS.OnRowsSized then RS:OnRowsSized() end
	end)
	self:ApplyPlace()
end

function CD:ApplyPlace()
	if not self.holders then return end
	-- (primero las sueltas: las colocadas pueden apoyarse en ellas)
	for _, pass in ipairs({ false, true }) do
		for key, h in pairs(self.holders) do
			local docked = self:Docked(key)
			if docked == pass then
				h.huiDock = docked and function() CD:Dock(key) end or nil
				HUI:RestorePosition(h)
				self:Queue(key)
			end
		end
	end
	-- RECURSOS: con las filas recién sueltas o colocadas
	self:Redock()
end

-- COLOCACIÓN elegida en HUB-1: EN EL CÍRCULO vuelve a colocar todas las filas
function CD:SetPlace(v)
	local db = DB()
	db.place = (v ~= "CIRCLE") and v or nil
	if v == "CIRCLE" and db.rows then
		for k, t in pairs(db.rows) do
			t.free = nil
			if not next(t) then db.rows[k] = nil end
		end
	end
	self:ApplyPlace()
end

-- SITIO de una fila: EN EL CÍRCULO o SUELTA (queda donde está y se mueve en
-- MOVE UI). Con la COLOCACIÓN antigua LIBRE, las demás siguen sueltas.
function CD:Site(key) return self:Docked(key) and "CIRCLE" or "FREE" end
function CD:SetSite(key, site)
	local db = DB()
	if site == "CIRCLE" then
		if db.place == "FREE" then
			db.place = nil
			for _, r in ipairs(self.ROWS) do
				if not r.bars and r.key ~= key then SetRaw(r.key, "free", true) end
			end
		end
		SetRaw(key, "free", nil)
		self:ApplyPlace()
		self:Apply()
	elseif self:Docked(key) then
		self:Undock(key)
		self:Apply()
	end
end

---------------------------------------------------------------------------
-- Visibilidad por fila: SIEMPRE (como lo deja el juego), EN COMBATE o CON
-- ENEMIGO (objetivo hostil). Con alfa sobre el visor.
---------------------------------------------------------------------------
function CD:ApplyVis()
	local combat = InCombatLockdown() or UnitAffectingCombat("player")
	local hostile = UnitExists("target") and UnitCanAttack("player", "target") and not UnitIsDead("target")
	if IsSecret(hostile) then hostile = true end
	self.visTouched = self.visTouched or {}
	for _, r in ipairs(self.ROWS) do
		local v = _G[r.viewer]
		if v then
			local mode = self:Opt(r.key, "vis")
			local ooc = math.max(0, math.min(100, self:Opt(r.key, "ooc") or 100)) / 100
			if not HUI.db.locked or (mode == "ALWAYS" and (ooc >= 1 or combat)) then
				if self.visTouched[r.key] then v:SetAlpha(1) self.visTouched[r.key] = nil end
			else
				-- (FUERA DE COMBATE atenúa lo que se vea sin estar en combate)
				local on = mode == "ALWAYS" or (mode == "COMBAT" and combat) or (mode == "ENEMY" and (hostile or combat))
				v:SetAlpha(on and (combat and 1 or ooc) or 0)
				self.visTouched[r.key] = true
			end
		end
	end
end

---------------------------------------------------------------------------
-- Aplicar los ajustes de una fila (o todas)
---------------------------------------------------------------------------
function CD:Apply(key)
	for _, r in ipairs(self.ROWS) do
		if not key or key == r.key then
			RowFont(r.key)
			local size = self:ChargeSize(r.key)
			for item, D in pairs(data) do
				if D.key == r.key then
					ApplyTime(item.Cooldown, r.key)
					if D.charges then D.charges:SetFont(M.fontBold, HUI:FS(size), "OUTLINE") end
					if D.stacks then D.stacks:SetFont(M.fontBold, HUI:FS(size), "OUTLINE") end
				end
			end
			self:Queue(r.key)
		end
	end
	self:Redock()
	self:ApplyVis()
end

function CD:Reset()
	local db = DB()
	db.rows, db.place, db.look = nil, nil, nil
	if self.holders then
		for _, h in pairs(self.holders) do HUI.db.positions[h.huiKey] = nil end
	end
	self:ApplyPlace()
	self:Apply()
	-- RECURSOS (ZEN y POP) también, a los de serie
	local RS = HUI.RS
	if RS and RS.Cfg and RS:Active() then
		db.res = nil
		RS:Cfg()
		RS:Apply()
	end
end

-- Iconos de la fila ahora (para la vista previa de HUB-1)
function CD:PreviewIcons(key)
	local out = {}
	for _, e in ipairs(self:Items(key)) do
		local icon = e.f.Icon
		local ok, tex = pcall(icon.GetTexture, icon)
		if ok and not IsSecret(tex) then out[#out + 1] = tex or false else out[#out + 1] = false end
	end
	return out
end

---------------------------------------------------------------------------
-- Centrado horizontal antiguo (UM-1 > ALINEAR TODO · /enso cdm centrar|off):
-- solo cuenta si CD-1 no coloca la fila (CD-1 la ancla a su soporte).
---------------------------------------------------------------------------
local CENTERED = { "EssentialCooldownViewer", "UtilityCooldownViewer" }

function HUI:CenterCooldowns()
	if not self.db.cdmCenter then return end
	if InCombatLockdown() then CD.pendingCenter = true return end
	CD.pendingCenter = false
	local SW = UIParent:GetWidth()
	local tx = 0
	local uf = (self.movables and self.movables.unitframes) or (self.UF and self.UF.group)
	if uf and uf:IsShown() then
		local l, _, w = self:ScreenRect(uf)
		if l then tx = l + w / 2 - SW / 2 end
	end
	for _, name in ipairs(CENTERED) do
		local v = _G[name]
		local key = ROW_OF_VIEWER[name]
		if v and v:IsShown() and not (CD.holders and CD:Opt(key, "managed")) then
			local l, b, w = self:ScreenRect(v)
			if l and math.abs(l + w / 2 - SW / 2 - tx) > 0.5 then
				local s = self.RelScale(v)
				CD.guard = true
				pcall(function()
					v:ClearAllPoints()
					v:SetPoint("BOTTOM", UIParent, "BOTTOM", tx / s, b / s)
				end)
				CD.guard = false
			end
		end
	end
end

function CD:HookCenter()
	self.centerHooked = self.centerHooked or {}
	for _, name in ipairs(CENTERED) do
		local v = _G[name]
		if v and not self.centerHooked[v] then
			self.centerHooked[v] = true
			hooksecurefunc(v, "SetPoint", function()
				if CD.guard or not HUI.db.cdmCenter then return end
				C_Timer.After(0, function() HUI:CenterCooldowns() end)
			end)
		end
	end
end

-- Abrir los ajustes del gestor de Blizzard (qué hechizos van en cada fila)
CD.OPEN_MACRO = "/run local f=CooldownViewerSettings if not f then C_AddOns.LoadAddOn('Blizzard_CooldownViewer') f=CooldownViewerSettings end if f then if f:IsShown() then HideUIPanel(f) else ShowUIPanel(f) end end"

function CD:Enable()
	self.hooked = setmetatable({}, { __mode = "k" })
	DB()
	self:BuildHolders()
	self:HookAll()
	local f = CreateFrame("Frame")
	f:RegisterEvent("ADDON_LOADED")
	f:SetScript("OnEvent", function(_, event, addon)
		if event == "ADDON_LOADED" then
			if addon == "Blizzard_CooldownViewer" then CD:HookAll() CD:Apply() end
			return
		end
		if event == "PLAYER_REGEN_ENABLED" and CD.pendingCenter then HUI:CenterCooldowns() end
		if event == "PLAYER_REGEN_ENABLED" and CD.pendingRedock then
			CD.pendingRedock = nil
			CD:Redock()
		end
		if event == "PLAYER_ENTERING_WORLD" or event == "EDIT_MODE_LAYOUTS_UPDATED" then
			C_Timer.After(0.5, function()
				HUI:CenterCooldowns()
				CD:Apply()
			end)
		end
		CD:ApplyVis()
	end)
	HUI:SafeRegister(f, "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "PLAYER_TARGET_CHANGED",
		"PLAYER_ENTERING_WORLD", "EDIT_MODE_LAYOUTS_UPDATED")
	HUI:RegisterCommand("cdm", L["Cooldown Manager: /enso cdm centrar (centrado sobre UF-1/UF-2) · off"], function(arg)
		arg = (arg or ""):lower()
		HUI.db.cdmCenter = not (arg == "off" or arg == "no")
		if HUI.db.cdmCenter then HUI:CenterCooldowns() end
		HUI:Print(HUI.db.cdmCenter and L["CDM: centrado activado."] or L["CDM: centrado desactivado (vale lo del Edit Mode tras /reload)."])
	end)
	C_Timer.After(1, function()
		CD:Apply()
		-- el círculo de MINIMAL puede aparecer o irse después: recolocar
		local c = _G.Enso_Circle
		if c and not CD.circleHooked then
			CD.circleHooked = true
			local function Redock()
				if not CD.holders or InCombatLockdown() then return end
				CD:Redock()
			end
			c:HookScript("OnShow", Redock)
			c:HookScript("OnHide", Redock)
		end
	end)
end

-- MOVE UI: al bloquear/desbloquear, la visibilidad (desbloqueado se ve todo)
function CD:OnLockChanged() self:ApplyVis() end
