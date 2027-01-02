-- Enso · RD-1 Banda (hasta 20) y RD-2 Banda (21 a 40)
--
--  ┌ MEMBER 1 ⛨ ┐ ┌ MEMBER 6 ┐ ...      columnas = grupos de banda
--  │ ██████████ │ │ ███████░ │
--
-- Usa SecureGroupHeaderTemplate (plantilla segura de Blizzard): el juego crea,
-- ordena y reasigna los botones de los miembros, también en combate. Nosotros
-- solo les damos aspecto y los actualizamos.
--
-- Visible solo en banda: RD-1 hasta 20 jugadores, RD-2 a partir de 21.
-- Midnight: UnitInRange es secreto → SetAlphaFromBoolean.
-- Tamaño de cada miembro (RD-1 y RD-2 por separado) en HUB-1 > UNIT FRAMES;
-- se aplica en vivo fuera de combate (en combate, al salir).

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local RD = HUI:NewModule("Raid")
local MS = HUI.MemberSkins -- diseños nuevos; nil/ANTERIOR = las pieles de aquí
-- Se eligió otro diseño y los marcos de verdad esperan a la recarga
local function Stale(key) return RD.built and RD.built[key] ~= MS:Key(key) end

local W, H, GAP = 96, 36, 4 -- medidas por defecto
-- Medidas de cada cabecera: key = "20" (RD-1) o "40" (RD-2)
local function Dims(key)
	if MS:Style(key) then return MS:Dim(key, "w"), MS:Dim(key, "h") end
	local c = HUI.db.raid or {}
	return c["w" .. key] or W, c["h" .. key] or H
end
local COLUMNS = { ["20"] = 4, ["40"] = 8 }
-- SEPARACIÓN (HUB-1): entre miembros de un grupo (filas) y entre grupos
-- (columnas). db.raid.gap20/gap40 y cgap20/cgap40; por defecto GAP.
local function Gaps(key)
	if MS:Style(key) then return MS:Dim(key, "gap"), MS:Dim(key, "cgap") end
	local c = HUI.db.raid or {}
	return c["gap" .. key] or GAP, c["cgap" .. key] or GAP
end
-- Alto de la barra de recurso de banda (HUI.db.raid.pwHeight; 0 = sin ella)
local function PwH()
	local c = HUI.db.raid or {}
	return c.pwHeight or 2
end
-- Con el diseño de HUB-1 (HUI.GroupDesign, Party.lua): b.designKind = "20" o "40"
local function GD() return HUI.GroupDesign end
-- ANCHO PODER BANDA (HUB-1): % del ancho disponible; 100 = de lado a lado
local function PowerW(b, inset)
	local pct = (HUI.db.raid and HUI.db.raid.pwWidth) or 100
	if pct >= 100 then return nil end
	local w = Dims(b.designKind or "20")
	return math.max(4, (w - 2 * inset) * pct / 100)
end
local function PlaceBars(b)
	local pw = PwH()
	local hx, hy, px, py = 0, 0, 0, 0
	if GD() then hx, hy, px, py = GD():BarOffsets(b.designKind or "20") end
	if b.alegre then
		-- ALEGRE: la vida llena la ficha; el recurso, fino abajo
		pw = pw > 0 and math.max(pw, 3) or 0
		local up = pw > 0 and (pw + 4) or 0
		b.power:SetShown(pw > 0)
		b.power:SetHeight(math.max(1, pw))
		b.power:ClearAllPoints()
		b.power:SetPoint("BOTTOMLEFT", 7 + px, 2 + py)
		local pwW = PowerW(b, 7)
		if pwW then b.power:SetWidth(pwW) else b.power:SetPoint("BOTTOMRIGHT", -7 + px, 2 + py) end
		b.hp:ClearAllPoints()
		b.hp:SetPoint("TOPLEFT", hx, hy)
		b.hp:SetPoint("BOTTOMRIGHT", hx, up + hy)
		return
	end
	local up = pw > 0 and (pw + 1) or 0
	b.power:SetShown(pw > 0)
	b.power:SetHeight(math.max(1, pw))
	b.power:ClearAllPoints()
	b.power:SetPoint("BOTTOMLEFT", 5 + px, 5 + py)
	local pwW = PowerW(b, 5)
	if pwW then b.power:SetWidth(pwW) else b.power:SetPoint("BOTTOMRIGHT", -5 + px, 5 + py) end
	b.hp:ClearAllPoints()
	b.hp:SetPoint("BOTTOMLEFT", 5 + hx, 5 + up + hy)
	b.hp:SetPoint("BOTTOMRIGHT", -5 + hx, 5 + up + hy)
end
local function ApplyGD(b, preview)
	if GD() and not (InCombatLockdown() and not b.isPreview) then
		GD():Apply(b, b.designKind or "20", preview)
		-- zona de clic = también las piezas desplazadas fuera (Party.lua)
		if not b.isPreview and GD().FitHit then GD():FitHit(b, { b.port, b.hp, b.power, b.role }) end
		return true
	end
	RD.pendingDesign = true
end
local ROLE_ICON = { TANK = "shield", HEALER = "heart_pulse", DAMAGER = "swords" }
local OUT_OF_RANGE = 0.4

-- ALEGRE: burbuja del rol y degradado de clase (HUI.AlegreGroup, Party.lua)
local function AG() return HUI.AlegreGroup end
local function SetRole(b, role)
	if b.alegre then return AG().Role(b.role, role) end
	local ok, icon = pcall(function() return ROLE_ICON[role] end)
	icon = ok and icon or nil
	b.role:SetShown(icon ~= nil)
	if icon then b.role:SetTexture(HUI:IconPath(icon)) end
end
local function PaintHP(b, class, gray)
	if b.alegre then return AG().PaintHP(b.hp, class, gray) end
	local c = class and RAID_CLASS_COLORS[class]
	if gray then b.hp:SetStatusBarColor(0.4, 0.4, 0.4)
	elseif c then b.hp:SetStatusBarColor(c.r, c.g, c.b)
	else b.hp:SetStatusBarColor(unpack(C.led)) end
end
local function NameW(b, w) return math.max(20, w - (b.alegre and 30 or 40)) end

local hidden = CreateFrame("Frame")
hidden:Hide()

local skinned = setmetatable({}, { __mode = "k" })

---------------------------------------------------------------------------
-- Aspecto de un miembro (sirve también para la vista previa de prueba)
---------------------------------------------------------------------------
local function Style0(b)
	HUI:CreateBackground(b)
	HUI:CreateBorder(b)
	b.name = HUI:CreateText(b, 9, C.text, true)
	b.name:SetPoint("TOPLEFT", 5, -5)
	b.name:SetWidth(math.max(20, (b:GetWidth() or W) - 24))
	b.name:SetJustifyH("LEFT")
	b.role = HUI:CreateIcon(b, "swords", 9, C.dim, "OVERLAY")
	b.role:SetPoint("TOPRIGHT", -5, -5)
	b.status = HUI:CreateText(b, 8, C.dim, true)
	b.status:SetPoint("RIGHT", b.role, "LEFT", -3, 0)
	b.level = HUI:CreateText(b, 8, C.dim, true)
	b.level:SetPoint("RIGHT", b.status, "LEFT", -3, 0)
	b.hp = CreateFrame("StatusBar", nil, b)
	b.hp:SetHeight(8)
	HUI:UseBarTex(b.hp)
	-- Recurso (maná, ira, energía...) bajo la vida
	b.power = HUI:CreatePowerBar(b)
	b.power:SetPoint("BOTTOMLEFT", 5, 5)
	b.power:SetPoint("BOTTOMRIGHT", -5, 5)
	PlaceBars(b)
	local bg = b.hp:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetTexture(M.white)
	bg:SetVertexColor(unpack(C.bgHi))
	b.hp.bg = bg
	HUI:InsetTrack(b.hp)
	HUI:AddTrail(b.hp)
	HUI:AddFlow(b.hp)
	HUI:AddFlow(b.power)
end

-- ALEGRE (2026-12-11): ficha redondeada oscura; la vida la llena con el
-- degradado de la clase (recortada por la misma forma), burbuja del rol
-- arriba a la izquierda con el nombre al lado, % o estado abajo a la derecha
-- y el recurso fino abajo. El borde de la ficha se pinta al ser tu objetivo.
-- Todo se coloca antes del primer GD:Apply (el diseñador guarda los anclajes).
local function StyleAlegre(b)
	local ag = AG()
	b.alegre = true
	local rim = b:CreateTexture(nil, "BACKGROUND", nil, -8)
	rim:SetTexture(ag.TILE)
	rim:SetPoint("TOPLEFT", -1.5, 1.5)
	rim:SetPoint("BOTTOMRIGHT", 1.5, -1.5)
	rim:SetVertexColor(unpack(ag.RIM))
	local bg = b:CreateTexture(nil, "BACKGROUND")
	bg:SetTexture(ag.TILE)
	bg:SetAllPoints()
	bg:SetVertexColor(0.078, 0.082, 0.118, 0.95)
	b.huiBg, b.huiBorder = bg, { rim }

	b.hp = CreateFrame("StatusBar", nil, b)
	HUI:UseBarTex(b.hp, true)
	b.power = HUI:CreatePowerBar(b)
	PlaceBars(b)
	HUI:InsetTrack(b.hp)
	-- Recorte con la forma de la ficha (relleno y sombra hundida)
	local m = b.hp:CreateMaskTexture()
	m:SetTexture(ag.TILE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	m:SetAllPoints(b)
	b.hp:GetStatusBarTexture():AddMaskTexture(m)
	b.hp.huiInset:AddMaskTexture(m)
	b.hpMask = m
	b.hp.huiMaskFile, b.hp.huiMaskTo = ag.TILE, b
	HUI:AddTrail(b.hp)
	HUI:AddFlow(b.hp)
	HUI:AddFlow(b.power)

	local tx = CreateFrame("Frame", nil, b)
	tx:SetAllPoints()
	tx:SetFrameLevel(b.hp:GetFrameLevel() + 4)
	b.role = tx:CreateTexture(nil, "OVERLAY")
	b.role:SetSize(16, 16)
	b.role:SetPoint("TOPLEFT", 4, -4)
	b.name = HUI:CreateText(tx, 11, ag.WHITE, true)
	ag.Outline(b.name)
	b.name:SetPoint("LEFT", b.role, "RIGHT", 3, 0)
	b.name:SetWidth(NameW(b, b:GetWidth() or W))
	b.name:SetJustifyH("LEFT")
	b.pct = HUI:CreateText(tx, 10, ag.WHITE, true)
	ag.Outline(b.pct)
	b.pct:SetPoint("BOTTOMRIGHT", b.hp, "BOTTOMRIGHT", -5, 3)
	b.status = HUI:CreateText(tx, 9, ag.WHITE, true)
	ag.Outline(b.status)
	b.status:SetPoint("BOTTOMRIGHT", b.hp, "BOTTOMRIGHT", -5, 3)
	b.level = HUI:CreateText(tx, 9, ag.WHITE, true)
	ag.Outline(b.level)
	b.level:SetPoint("BOTTOMLEFT", b.hp, "BOTTOMLEFT", 6, 3)
end

local function Style(b)
	if skinned[b] then return end
	-- b.huiStyle: el diseño de su cabecera ("LINE"..., o "OLD")
	local new = b.huiStyle ~= "OLD" and b.huiStyle or nil
	if new then MS:Skin(b, b.designKind, new) elseif HUI.isAlegre and AG() then StyleAlegre(b) else Style0(b) end
	-- Hecho solo cuando ya tiene fondo, textos y barra: si algo de lo opcional
	-- falla, el miembro se sigue viendo
	skinned[b] = true
	if not b.isPreview then
		pcall(HUI.AttachRaidMark, HUI, b, 14, -2)
		local ok, err = true, nil
		if not new then ok, err = pcall(HUI.AttachPrediction, HUI, b.hp) end
		if not ok then RD.lastError = "prediction: " .. tostring(err) end
		RD:AddScripts(b)
		ok, err = pcall(RD.AddDispel, RD, b)
		if not ok then RD.lastError = "dispel: " .. tostring(err) end
	end
end

-- Debuffs que puedes disipar (contenedor de Blizzard). Se crea fuera de combate.
local pendingDispel = {}
function RD:AddDispel(b)
	if b.dispel then return end
	if InCombatLockdown() then pendingDispel[b] = true return end
	pendingDispel[b] = nil
	if b.mstyle then
		local u = b:GetAttribute("unit")
		MS:AddDispel(b, u)
		if u then MS:DispelUnit(b, u) end
		ApplyGD(b)
		return
	end
	b.dispel = HUI:CreateAuraContainer(b, { filter = "HARMFUL|RAID", size = 13, max = 3, perLine = 3,
		growLeft = true, debuff = true })
	if b.dispel then
		b.dispel:SetPoint("TOPRIGHT", b, "TOPRIGHT", -4, b.alegre and -4 or -16)
		-- (ALEGRE: arriba a la derecha, por encima del final del nombre). En
		-- los dos, por encima de la vida: el rastro la sube y el agua va encima
		b.dispel:SetFrameLevel(b:GetFrameLevel() + 8)
		local u = b:GetAttribute("unit")
		if u then pcall(b.dispel.SetUnit, b.dispel, u) pcall(b.dispel.SetEnabled, b.dispel, true) end
		ApplyGD(b)
	end
end

-- Los scripts de un botón protegido no se pueden asignar en combate:
-- si un miembro entra a mitad de pelea, se añaden al salir de combate.
local pendingScripts = {}
function RD:AddScripts(b)
	if InCombatLockdown() then pendingScripts[b] = true return end
	pendingScripts[b] = nil
	do
		b:SetScript("OnEnter", function(self)
			local u = self:GetAttribute("unit")
			if not u then return end
			GameTooltip_SetDefaultAnchor(GameTooltip, self)
			GameTooltip:SetUnit(u)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", GameTooltip_Hide)
		ClickCastFrames = ClickCastFrames or {}
		ClickCastFrames[b] = true
	end
end

function RD:FlushScripts()
	for b in pairs(pendingScripts) do self:AddScripts(b) end
	for b in pairs(pendingDispel) do self:AddDispel(b) end
end

local function UpdateMember(b)
	local u = b:GetAttribute("unit")
	if not u or not UnitExists(u) then return end
	if b.mstyle then return MS:Update(b, u) end
	if b.alegre then b.name:SetText(UnitName(u)) else b.name:SetText(HUI:SafeUpper(UnitName(u))) end
	if b.level and GD() then GD():PaintLevel(b.level, u, b.alegre) end
	b.hp:SetMinMaxValues(0, UnitHealthMax(u))
	HUI:SetBar(b.hp, UnitHealth(u), u)
	HUI:UpdateFlowLow(b.hp, u)
	HUI:UpdatePrediction(b.hp, u)

	local dead = HUI:SafeBool(UnitIsDeadOrGhost, u)
	local offline = not HUI:SafeBool(UnitIsConnected, u)
	if b.alegre then AG().State(b, u, dead, offline)
	else b.status:SetText(dead and "DEAD" or offline and "OFF" or "") end
	PaintHP(b, HUI:UnitClassToken(u), dead or offline)

	if b.power:IsShown() then HUI:UpdatePowerBar(b.power, u) end

	local ok, role = pcall(UnitGroupRolesAssigned, u)
	SetRole(b, ok and role or nil)

	-- Borde rojo si es tu objetivo (ALEGRE: el aro de la ficha, oscuro si no)
	local isTarget = HUI:SafeBool(UnitIsUnit, u, "target")
	local rest = b.alegre and AG().RIM or C.border
	for _, line in ipairs(b.huiBorder) do
		line:SetVertexColor(unpack(isTarget and C.accent or rest))
	end
end

---------------------------------------------------------------------------
-- Cabeceras seguras
---------------------------------------------------------------------------
-- Se ejecuta en entorno seguro al crear cada botón. RegisterForClicks ya no
-- existe en el entorno restringido (2026-12: «attempt to call a nil value»
-- en cada botón nuevo): se hace en Lua desde ScanChildren, fuera de combate.
local function InitConfig(w, h)
	return string.format([[
		self:SetWidth(%d)
		self:SetHeight(%d)
		self:SetAttribute("*type1", "target")
		self:SetAttribute("*type2", "togglemenu")
	]], w, h)
end

-- group: solo ese grupo de la banda (diseños nuevos: una cabecera por grupo)
local function CreateHeader(name, columns, visibility, key, group)
	local h = CreateFrame("Frame", name, UIParent, "SecureGroupHeaderTemplate")
	h:SetFrameStrata("LOW")
	h:SetAttribute("template", "SecureUnitButtonTemplate")
	h.sizeKey = key
	h:SetAttribute("initialConfigFunction", InitConfig(Dims(key)))
	h:SetAttribute("showRaid", true)
	h:SetAttribute("showParty", false)
	h:SetAttribute("showPlayer", true)
	h:SetAttribute("showSolo", false)
	h.huiGroup, h.huiStyle = group, MS:Key(key)
	if group then
		h:SetAttribute("groupFilter", tostring(group))
		-- vacía no ocupa: la siguiente se le pega
		h:SetAttribute("minWidth", 0.1)
		h:SetAttribute("minHeight", 0.1)
		h:SetSize(0.1, 0.1)
	else
		h:SetAttribute("groupBy", "GROUP")
		h:SetAttribute("groupingOrder", "1,2,3,4,5,6,7,8")
		h:SetAttribute("groupFilter", "1,2,3,4,5,6,7,8")
	end
	local gy, gx = Gaps(key)
	h:SetAttribute("point", "TOP")
	h:SetAttribute("yOffset", -gy)
	h:SetAttribute("unitsPerColumn", 5)
	h:SetAttribute("maxColumns", columns)
	h:SetAttribute("columnSpacing", gx)
	h:SetAttribute("columnAnchorPoint", "LEFT")
	RegisterStateDriver(h, "visibility", visibility)
	return h
end

-- Soporte movible (la cabecera se ancla dentro)
local function CreateHolder(key, label, columns, default)
	local holder = CreateFrame("Frame", "Enso_" .. key, UIParent)
	local w, h = Dims(key:sub(-2))
	local gy, gx = Gaps(key:sub(-2))
	holder:SetSize(columns * (w + gx) - gx, 5 * (h + gy) - gy)
	HUI:MakeMovable(holder, key, default, { mouseOnlyUnlocked = true, label = label })
	return holder
end

function RD:ScanChildren()
	self.byUnit = {}
	for _, h in ipairs(self.headers) do
		local i, count = 1, 0
		local base = h:GetName() .. "UnitButton"
		local b = h:GetAttribute("child" .. i) or _G[base .. i]
		while b do
			b.designKind, b.huiStyle = h.sizeKey, h.huiStyle
			if not b.huiClicks and not InCombatLockdown() then
				b.huiClicks = true
				b:RegisterForClicks("AnyUp")
			end
			local ok, err = pcall(Style, b)
			if ok and skinned[b] and not b.huiGDDone then
				if ApplyGD(b) then b.huiGDDone = true end
			end
			if not ok then RD.lastError = "style: " .. tostring(err) end
			local u = b:GetAttribute("unit")
			if u then count = count + 1 end
			if u and skinned[b] then
				-- La cabecera reasigna unidades: el contenedor sigue al miembro
				if b.dispel and b.dispelUnit ~= u then
					b.dispelUnit = u
					MS:DispelUnit(b, u)
				end
				if b.buffBlock and b.buffUnit ~= u then
					b.buffUnit = u
					pcall(b.buffBlock.SetUnit, b.buffBlock, u)
				end
				self.byUnit[u] = self.byUnit[u] or {}
				table.insert(self.byUnit[u], b)
				local okU, errU = pcall(UpdateMember, b)
				if not okU then RD.lastError = "update: " .. tostring(errU) end
			end
			i = i + 1
			b = h:GetAttribute("child" .. i) or _G[base .. i]
		end
		h.huiCount = count
		self:UpdateHead(h)
	end
	self:ApplyFonts()
end

-- «Grupo 3» encima de su cabecera (y su panel, en PANEL)
function RD:UpdateHead(h)
	if h.huiHead then h.huiHead:Set(h.huiCount or 0, MS:GroupName(h.huiStyle, h.huiGroup)) end
end

-- LETRA BANDA (HUB-1): miembros de las dos cabeceras y la vista previa
function RD:ApplyFonts()
	local mult = HUI.db.raid and HUI.db.raid.font or 1
	for _, h in ipairs(self.headers or {}) do HUI:ApplyFontScale(h, mult) end
	-- otra letra, otro ancho: el nombre se vuelve a ajustar
	for _, list in pairs(self.byUnit or {}) do
		for _, b in ipairs(list) do if b.mstyle then MS:Fit(b) end end
	end
	if self.preview then
		if not self.preview.skin then HUI:ApplyFontScale(self.preview, mult)
		elseif self.preview:IsShown() then MS:PaintPreview(self.preview.skin, mult) end
	end
end

function RD:Build()
	self.holder20 = CreateHolder("raid20", L["RD-1  ·  RAID (HASTA 20)"], 4, { "TOPLEFT", "TOPLEFT", 20, -260 })
	self.holder40 = CreateHolder("raid40", L["RD-2  ·  RAID (21 A 40)"], 8, { "BOTTOMLEFT", "BOTTOMLEFT", 20, 300 })

	-- (una banda de 5 o menos usa PF-1, como un grupo: Party.lua)
	self.headers, self.built = {}, {}
	for _, d in ipairs({
		{ "20", self.holder20, "[petbattle] hide; [@raid21,exists] hide; [@raid6,exists] show; hide" },
		{ "40", self.holder40, "[petbattle] hide; [@raid21,exists] show; hide" },
	}) do
		local key, holder, vis = d[1], d[2], d[3]
		local name = "Enso_Raid" .. key .. "Header"
		MS:Seed(key)
		self.built[key] = MS:Key(key)
		if MS:Style(key) then
			-- Una cabecera por grupo, encadenadas de izquierda a derecha
			local _, gx = Gaps(key)
			local prev
			for g = 1, 8 do
				local h = CreateHeader(name .. g, 1, vis, key, g)
				if prev then h:SetPoint("TOPLEFT", prev, "TOPRIGHT", gx, 0) else h:SetPoint("TOPLEFT", holder, "TOPLEFT") end
				h.huiPrev, prev = prev, h
				h.huiHead = MS:Head(h, h, key, h.huiStyle)
				self.headers[#self.headers + 1] = h
			end
		else
			local h = CreateHeader(name, COLUMNS[key], vis, key)
			h:SetPoint("TOPLEFT", holder, "TOPLEFT")
			self.headers[#self.headers + 1] = h
		end
		-- Las cabeceras cuelgan de UIParent: siguen la escala de su soporte
		-- (rueda del modo edición o ESCALA RD-1 / RD-2 de HUB-1)
		hooksecurefunc(holder, "SetScale", function() RD:FollowScale() end)
	end
	self:FollowScale()

	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD", "UNIT_HEALTH", "UNIT_MAXHEALTH",
		"UNIT_CONNECTION", "UNIT_FLAGS", "UNIT_NAME_UPDATE", "PLAYER_ROLES_ASSIGNED", "PLAYER_TARGET_CHANGED",
		"PLAYER_REGEN_ENABLED", "UNIT_HEAL_PREDICTION", "UNIT_ABSORB_AMOUNT_CHANGED", "UNIT_HEAL_ABSORB_AMOUNT_CHANGED",
		"UNIT_LEVEL", "PLAYER_LEVEL_UP")
	HUI:SafeRegister(ev, "UNIT_POWER_UPDATE", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER")
	ev:SetScript("OnEvent", function(_, event, unit)
		if event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_ROLES_ASSIGNED" then
			-- La cabecera reasigna botones justo después: esperamos un instante
			C_Timer.After(0.1, function() RD:ScanChildren() end)
		elseif event == "PLAYER_REGEN_ENABLED" then
			RD:FlushScripts()
			RD:ScanChildren() -- (clic derecho de los botones creados en combate)
			if RD.pendingSize or RD.pendingDesign then RD:ApplySize() end
			if RD.pendingScale then RD:FollowScale() end
		elseif event == "PLAYER_TARGET_CHANGED" or event == "PLAYER_LEVEL_UP" then
			for u, list in pairs(RD.byUnit or {}) do
				for _, b in ipairs(list) do
					if b.mstyle and event == "PLAYER_TARGET_CHANGED" then pcall(MS.Target, MS, b, u) else pcall(UpdateMember, b) end
				end
			end
		elseif event == "UNIT_POWER_UPDATE" or event == "UNIT_MAXPOWER" or event == "UNIT_DISPLAYPOWER" then
			-- Solo la barra de recurso (llega muy a menudo)
			local list = unit and RD.byUnit and RD.byUnit[unit]
			if list then
				for _, b in ipairs(list) do
					if b.mstyle then pcall(MS.Power, MS, b, unit)
					elseif b.power and b.power:IsShown() then pcall(HUI.UpdatePowerBar, HUI, b.power, unit) end
				end
			end
		else
			local list = unit and RD.byUnit and RD.byUnit[unit]
			-- (nombre y nivel: todo; lo demás es vida, que llega muy a menudo)
			local all = event == "UNIT_NAME_UPDATE" or event == "UNIT_LEVEL"
			for _, b in ipairs(list or {}) do
				if b.mstyle and not all then pcall(MS.Health, MS, b, unit) else pcall(UpdateMember, b) end
			end
		end
	end)

	-- Alcance (secreto → SetAlphaFromBoolean)
	C_Timer.NewTicker(0.5, function()
		for u, list in pairs(RD.byUnit or {}) do
			for _, b in ipairs(list) do
				if UnitExists(u) and b.SetAlphaFromBoolean and not HUI:SafeBool(UnitIsUnit, u, "player") then
					b:SetAlphaFromBoolean(UnitInRange(u), 1, OUT_OF_RANGE)
				else
					b:SetAlpha(1)
				end
			end
		end
	end)

	if HUI.db.raid.hideBlizzard then
		for _, f in ipairs({ CompactRaidFrameContainer, CompactRaidFrameManager }) do
			if type(f) == "table" and f.SetParent then f:SetParent(hidden) end
		end
	end
	self:ScanChildren()
end

function RD:FollowScale()
	if InCombatLockdown() then self.pendingScale = true return end
	self.pendingScale = false
	for _, h in ipairs(self.headers or {}) do
		h:SetScale((h.sizeKey == "20" and self.holder20 or self.holder40):GetScale())
	end
end

---------------------------------------------------------------------------
-- Tamaño en vivo (HUB-1): los botones son seguros → solo fuera de combate
---------------------------------------------------------------------------
function RD:ApplySize()
	if not self.headers then return end
	if InCombatLockdown() then self.pendingSize = true return end
	self.pendingSize, self.pendingDesign = false, false
	for _, hd in ipairs(self.headers) do
		local key = hd.sizeKey
		if not Stale(key) then
			local w, h = Dims(key)
			hd:SetAttribute("initialConfigFunction", InitConfig(w, h))
			local i = 1
			local base = hd:GetName() .. "UnitButton"
			local b = hd:GetAttribute("child" .. i) or _G[base .. i]
			while b do
				b:SetSize(w, h)
				b.designKind = key
				if b.mstyle then
					MS:Layout(b)
				else
					if b.name then b.name:SetWidth(NameW(b, w)) end
					if b.power then PlaceBars(b) end
				end
				if skinned[b] then ApplyGD(b) b.huiGDDone = true end
				if b.mstyle then pcall(UpdateMember, b) end
				i = i + 1
				b = hd:GetAttribute("child" .. i) or _G[base .. i]
			end
			local holder = key == "20" and self.holder20 or self.holder40
			local gy, gx = Gaps(key)
			holder:SetSize(COLUMNS[key] * (w + gx) - gx, 5 * (h + gy) - gy)
			hd:SetAttribute("columnSpacing", gx)
			-- Cambiar un atributo hace que la cabecera recoloque a los miembros
			hd:SetAttribute("yOffset", -gy)
			if hd.huiPrev then
				hd:ClearAllPoints()
				hd:SetPoint("TOPLEFT", hd.huiPrev, "TOPRIGHT", gx, 0)
			end
			self:UpdateHead(hd)
		end
	end
	if self.preview and self.preview.skin then
		self:ApplyFonts()
	elseif self.preview then
		local w, h = Dims("20")
		local gy, gx = Gaps("20")
		for i, b in ipairs(self.preview.members) do
			b:SetSize(w, h)
			b.name:SetWidth(NameW(b, w))
			PlaceBars(b)
			ApplyGD(b, true)
			local col, row = math.floor((i - 1) / 5), (i - 1) % 5
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", col * (w + gx), -row * (h + gy))
		end
	end
end

---------------------------------------------------------------------------
-- /enso test raid: vista previa con 20 miembros ficticios (marcos no seguros)
---------------------------------------------------------------------------
local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK",
	"MONK", "DRUID", "DEMONHUNTER", "DEATHKNIGHT", "EVOKER" }

-- Un miembro ficticio número i (vista previa de banda y del diseñador)
local function FakeMember(b, i)
	b.name:SetText((b.alegre and "Member " or "MEMBER ") .. i)
	local plv = UnitLevel("player") or 1
	b.level:SetText(tostring(i % 4 == 0 and plv - 2 or plv))
	GD():LevelColor(b.level, i % 4 ~= 0, b.alegre)
	local role = (i % 5 == 1) and "TANK" or (i % 5 == 2) and "HEALER" or "DAMAGER"
	SetRole(b, role)
	local class = CLASSES[(i - 1) % #CLASSES + 1]
	b.hp:SetMinMaxValues(0, 1)
	if i == 9 or i == 17 then
		b.hp:SetValue(0)
		if b.alegre then AG().State(b, nil, true) else b.status:SetText("DEAD") end
		PaintHP(b, class, true)
	else
		local v = 0.3 + ((i * 37) % 70) / 100
		b.hp:SetValue(v)
		PaintHP(b, class)
		if b.alegre then
			AG().State(b, nil)
			b.pct:SetFormattedText("%.0f%%", math.min(1, v) * 100)
		end
		local pc = PowerBarColor[(i % 4 == 0) and "RAGE" or (i % 4 == 1) and "ENERGY" or "MANA"]
		b.power:SetMinMaxValues(0, 1)
		b.power:SetValue(0.25 + ((i * 53) % 70) / 100)
		if pc then b.power:SetStatusBarColor(pc.r, pc.g, pc.b) end
	end
	if i == 6 or i == 14 then b:SetAlpha(OUT_OF_RANGE) end
end

function RD:TogglePreview()
	local key = MS:Key("20")
	local on = self.preview and self.preview:IsShown()
	if self.preview and not on and self.preview.key ~= key then self.preview = nil end -- otro diseño: otra muestra
	if not self.preview and key ~= "OLD" then
		local p = CreateFrame("Frame", nil, self.holder20)
		p:SetAllPoints()
		p:SetFrameLevel(self.holder20:GetFrameLevel() + 5)
		p.key, p.skin = key, MS:CreatePreview(p, "20", 20)
		p.skin:SetPoint("TOPLEFT")
		p:Hide()
		self.preview = p
	elseif not self.preview then
		local p = CreateFrame("Frame", nil, self.holder20)
		p:SetAllPoints()
		p:SetFrameLevel(self.holder20:GetFrameLevel() + 5)
		p.members, p.key = {}, key
		for i = 1, 20 do
			local b = CreateFrame("Frame", nil, p)
			b.isPreview = true
			local pw, ph = Dims("20")
			local gy, gx = Gaps("20")
			b:SetSize(pw, ph)
			local col, row = math.floor((i - 1) / 5), (i - 1) % 5
			b:SetPoint("TOPLEFT", col * (pw + gx), -row * (ph + gy))
			p.members[i] = b
			b.designKind, b.huiStyle = "20", "OLD"
			Style(b)
			ApplyGD(b, true) -- con buffs de muestra
			FakeMember(b, i)
		end
		self.preview = p
		p:Hide()
		self:ApplyFonts()
	end
	self.preview:SetShown(not on)
	self:ApplyFonts()
	HUI:Print(L["Vista previa de banda "] .. (self.preview:IsShown() and L["ACTIVADA (repite para salir)."] or L["desactivada."]))
end

HUI:RegisterTest("raid", function() RD:TogglePreview() end)

---------------------------------------------------------------------------
-- Diseño (HUB-1 > UNIT FRAMES > GRUPO Y BANDA)
---------------------------------------------------------------------------
function RD:ApplyDesign()
	for key in pairs(self.dpreviews or {}) do self:PaintDesignPreview(key) end
	if not self.headers then return end
	if InCombatLockdown() then self.pendingDesign = true return end
	self:ApplySize()
end

-- Un miembro de muestra para el diseñador (key = "20" o "40")
function RD:CreateDesignPreview(parent, key)
	self.dpreviews = self.dpreviews or {}
	if MS:Style(key) then
		self.dpreviews[key] = MS:CreatePreview(parent, key, 10)
		self:PaintDesignPreview(key)
		return self.dpreviews[key]
	end
	local b = CreateFrame("Frame", nil, parent)
	b.isPreview, b.designKind, b.huiStyle = true, key, "OLD"
	b:SetSize(Dims(key))
	Style(b)
	b.dispel = GD():FakeDispel(b, 13, true)
	b.dispel:SetPoint("TOPRIGHT", b, "TOPRIGHT", -4, b.alegre and -4 or -16)
	if b.alegre then b.dispel:SetFrameLevel(b:GetFrameLevel() + 8) end
	b.name:SetText(b.alegre and "Masakari" or "MASAKARI")
	b.level:SetText(tostring((UnitLevel("player") or 1) + 1))
	GD():LevelColor(b.level, false, b.alegre)
	SetRole(b, "TANK")
	b.status:SetText("OFF")
	if b.alegre then
		b.status:SetText("")
		b.pct:SetText("68%")
	end
	b.hp:SetMinMaxValues(0, 1)
	b.hp:SetValue(0.68)
	PaintHP(b, "WARRIOR")
	local pc = PowerBarColor and PowerBarColor.RAGE
	b.power:SetMinMaxValues(0, 1)
	b.power:SetValue(0.45)
	if pc then b.power:SetStatusBarColor(pc.r, pc.g, pc.b) end
	-- El resto de dos grupos (2 × 5), solo para ver la SEPARACIÓN: no se
	-- pulsan; se mueven con el primero. mdGhost: Config los oculta al acoplar.
	b.mdGhost = CreateFrame("Frame", nil, b)
	b.mdGhost:SetAllPoints()
	b.ghosts = {}
	for i = 2, 10 do
		local g = CreateFrame("Frame", nil, b.mdGhost)
		g.isPreview, g.designKind, g.huiStyle = true, key, "OLD"
		g:SetSize(Dims(key))
		Style(g)
		FakeMember(g, i)
		g.dispel = GD():FakeDispel(g, 13, true)
		g.dispel:SetPoint("TOPRIGHT", g, "TOPRIGHT", -4, g.alegre and -4 or -16)
		if g.alegre then g.dispel:SetFrameLevel(g:GetFrameLevel() + 8) end
		b.ghosts[#b.ghosts + 1] = g
	end
	self.dpreviews[key] = b
	self:PaintDesignPreview(key)
	return b
end

function RD:PaintDesignPreview(key)
	local b = self.dpreviews[key]
	if b.mstyle then return MS:PaintPreview(b, HUI.db.raid and HUI.db.raid.font) end
	local w, h = Dims(key)
	b:SetSize(w, h)
	b.name:SetWidth(NameW(b, w))
	PlaceBars(b)
	GD():Apply(b, key, true)
	local gy, gx = Gaps(key)
	for j, g in ipairs(b.ghosts or {}) do
		g:SetSize(w, h)
		g.name:SetWidth(NameW(g, w))
		PlaceBars(g)
		GD():Apply(g, key, true)
		local col, row = math.floor(j / 5), j % 5
		g:ClearAllPoints()
		g:SetPoint("TOPLEFT", b, "TOPLEFT", col * (w + gx), -row * (h + gy))
	end
	HUI:ApplyFontScale(b, HUI.db.raid and HUI.db.raid.font or 1)
end

---------------------------------------------------------------------------
-- /enso raid: diagnóstico de las cabeceras de banda (chat + HUI.db.debug.raid)
---------------------------------------------------------------------------
function RD:Debug()
	local d = { time = date("%H:%M:%S"), inRaid = IsInRaid(), members = GetNumGroupMembers(),
		combat = InCombatLockdown(), built = self.headers ~= nil, lastError = self.lastError,
		blizzard = CompactRaidFrameContainer and CompactRaidFrameContainer:IsVisible() or false }
	for i, h in ipairs(self.headers or {}) do
		local e = { shown = h:IsShown(), visible = h:IsVisible(), alpha = h:GetEffectiveAlpha(),
			w = math.floor(h:GetWidth() or 0), h = math.floor(h:GetHeight() or 0),
			left = h:GetLeft() and math.floor(h:GetLeft()), top = h:GetTop() and math.floor(h:GetTop()),
			kids = 0, kidsShown = 0, styled = 0, units = {} }
		local n = 1
		local base = h:GetName() .. "UnitButton"
		local b = h:GetAttribute("child" .. n) or _G[base .. n]
		while b do
			e.kids = e.kids + 1
			if b:IsShown() then e.kidsShown = e.kidsShown + 1 end
			if skinned[b] then e.styled = e.styled + 1 end
			if n <= 3 then
				e.units[n] = string.format("%s %dx%d a%.2f", tostring(b:GetAttribute("unit")),
					math.floor(b:GetWidth() or 0), math.floor(b:GetHeight() or 0), b:GetEffectiveAlpha())
			end
			n = n + 1
			b = h:GetAttribute("child" .. n) or _G[base .. n]
		end
		d["header" .. i] = e
	end
	return d
end

HUI:RegisterCommand("raid", L["diagnóstico de los marcos de banda (RD-1 / RD-2)"], function()
	local d = RD:Debug()
	HUI.db.debug = HUI.db.debug or {}
	HUI.db.debug.raid = d
	local function YN(v) return v and L["SÍ"] or "NO" end
	HUI:Print(string.format(L["Banda: %s · miembros %d · combate %s · Blizzard visible %s"],
		YN(d.inRaid), d.members or 0, YN(d.combat), YN(d.blizzard)))
	for i, h in ipairs(self.headers or {}) do
		local e = d["header" .. i]
		-- (una cabecera por grupo: solo las que tienen gente)
		if e and (not h.huiGroup or e.kidsShown > 0) then
			HUI:Print(string.format("%s: %s %s · %dx%d · %s/%s · %d/%d/%d · %s", h.sizeKey .. (h.huiGroup and " · " .. h.huiGroup or ""),
				L["visible"], YN(e.visible), e.w, e.h, tostring(e.left), tostring(e.top),
				e.kids, e.kidsShown, e.styled, e.units[1] or "-"))
		end
	end
	if d.lastError then HUI:Print("|cffff5555" .. tostring(d.lastError) .. "|r") end
	if not d.built then HUI:Print(L["Las cabeceras de banda no se crearon (¿módulo desactivado?)."]) end
end)

function RD:Enable()
	if InCombatLockdown() then
		local f = CreateFrame("Frame")
		f:RegisterEvent("PLAYER_REGEN_ENABLED")
		f:SetScript("OnEvent", function(self) self:UnregisterAllEvents() RD:Build() end)
		return
	end
	self:Build()
end
