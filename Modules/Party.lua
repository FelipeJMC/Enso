-- HardwareUI · PF-1 Party (marcos de grupo compactos)
--
--   25 JIBERISH       ♛ ⛨      ← nivel (amarillo si no es el tuyo)
--   ███████████████████████     ← vida (color de clase)
--   JOHNNY              ⚔
--   ███████████████████░░░░
--
-- Tú + party1-4, cada uno un botón SEGURO (clic = seleccionar, derecho = menú).
-- Visible solo en grupo (no en banda: ahí siguen los marcos de Blizzard).
-- Tamaño (ancho, alto, alto de la vida, separación) en HUB-1 > UNIT FRAMES;
-- se aplica en vivo (si estás en combate, al salir).
--
-- Midnight: UnitInRange devuelve un booleano SECRETO. No se puede usar en un
-- `if`, pero sí con Region:SetAlphaFromBoolean, que lo acepta directamente.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local PF = HUI:NewModule("Party")

-- Medidas por defecto (HUI.db.party.width/height/hpHeight/gap/pwHeight)
local DEF_W, DEF_H, DEF_HP, DEF_GAP, DEF_PW = 130, 34, 7, 5, 3
local function Dims()
	local c = HUI.db.party or {}
	return c.width or DEF_W, c.height or DEF_H, c.hpHeight or DEF_HP, c.gap or DEF_GAP, c.pwHeight or DEF_PW
end

-- Vida encima de la barra de recurso (alto 0 = sin recurso)
local function PlaceBars(f, H, HP, PW)
	local up = PW > 0 and (PW + 2) or 0
	f.power:SetShown(PW > 0)
	f.power:SetHeight(math.max(1, PW))
	f.hp:ClearAllPoints()
	f.hp:SetPoint("BOTTOMLEFT", 6, 6 + up)
	f.hp:SetPoint("BOTTOMRIGHT", -6, 6 + up)
	f.hp:SetHeight(math.max(2, math.min(HP, H - 14 - up)))
end
local UNITS = { "player", "party1", "party2", "party3", "party4" }
local VISIBILITY = "[petbattle] hide; [group:raid] hide; [group:party] show; hide"
local OUT_OF_RANGE_ALPHA = 0.45

local hidden = CreateFrame("Frame")
hidden:Hide()

local ROLE_ICON = { TANK = "shield", HEALER = "heart_pulse", DAMAGER = "swords" }

---------------------------------------------------------------------------
-- Marco de un miembro
---------------------------------------------------------------------------
local function CreateMember(container, unit, index)
	local W, H, HP, GAP, PW = Dims()
	local f = CreateFrame("Button", "HardwareUI_Party_" .. unit, container, "SecureUnitButtonTemplate")
	f:SetSize(W, H)
	f:SetPoint("TOPLEFT", container, "TOPLEFT", 0, -(index - 1) * (H + GAP))
	f:SetAttribute("unit", unit)
	f:SetAttribute("type1", "target")
	f:SetAttribute("type2", "togglemenu")
	f:RegisterForClicks("AnyUp")
	f.unit = unit
	ClickCastFrames = ClickCastFrames or {}
	ClickCastFrames[f] = true

	f:SetScript("OnEnter", function(self)
		GameTooltip_SetDefaultAnchor(GameTooltip, self)
		GameTooltip:SetUnit(self.unit)
		GameTooltip:Show()
	end)
	f:SetScript("OnLeave", GameTooltip_Hide)

	HUI:CreateBackground(f)
	HUI:CreateBorder(f)

	f.level = HUI:CreateText(f, 8, C.dim, true)
	f.level:SetPoint("TOPLEFT", 6, -6)
	f.name = HUI:CreateText(f, 10, C.text, true)
	f.name:SetPoint("TOPLEFT", 26, -5)
	f.name:SetWidth(W - 64)
	f.name:SetJustifyH("LEFT")

	f.role = HUI:CreateIcon(f, "swords", 10, C.dim, "OVERLAY")
	f.role:SetPoint("TOPRIGHT", -6, -5)
	f.leader = HUI:CreateIcon(f, "crown", 10, C.warn, "OVERLAY")
	f.leader:SetPoint("RIGHT", f.role, "LEFT", -3, 0)
	f.leader:Hide()

	f.status = HUI:CreateText(f, 8, C.dim, true)
	f.status:SetPoint("RIGHT", f.leader, "LEFT", -4, 0)

	f.hp = CreateFrame("StatusBar", nil, f)
	f.hp:SetStatusBarTexture(HUI:BarTex())
	-- Recurso (maná, ira, energía...) bajo la vida
	f.power = HUI:CreatePowerBar(f)
	f.power:SetPoint("BOTTOMLEFT", 6, 6)
	f.power:SetPoint("BOTTOMRIGHT", -6, 6)
	PlaceBars(f, H, HP, PW)
	local bg = f.hp:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetTexture(M.white)
	bg:SetVertexColor(unpack(C.bgHi))
	HUI:InsetTrack(f.hp)

	-- Sanación entrante y absorciones
	HUI:AttachPrediction(f.hp)
	-- Debuffs que TÚ puedes disipar (borde del color del tipo), a la derecha
	f.dispel = HUI:CreateAuraContainer(f, { unit = unit, filter = "HARMFUL|RAID",
		size = 18, max = 3, perLine = 3, debuff = true })
	if f.dispel then f.dispel:SetPoint("TOPLEFT", f, "TOPRIGHT", 4, -6) end

	if unit == "player" then
		-- Tú: solo mientras estés en grupo
		RegisterStateDriver(f, "visibility", "[group] show; hide")
	else
		RegisterUnitWatch(f)
	end
	return f
end

---------------------------------------------------------------------------
-- Actualización
---------------------------------------------------------------------------
function PF:UpdateHealth(f)
	if self.test then return end
	local u = f.unit
	if not UnitExists(u) then return end
	f.hp:SetMinMaxValues(0, UnitHealthMax(u))
	HUI:SetBar(f.hp, UnitHealth(u), u)
	HUI:UpdatePrediction(f.hp, u)

	local dead = HUI:SafeBool(UnitIsDeadOrGhost, u)
	local offline = not HUI:SafeBool(UnitIsConnected, u)
	f.status:SetText(dead and "DEAD" or offline and "OFF" or "")
	if dead or offline then
		f.hp:SetStatusBarColor(0.4, 0.4, 0.4)
	else
		local _, class = UnitClass(u)
		local c = class and RAID_CLASS_COLORS[class]
		if c then f.hp:SetStatusBarColor(c.r, c.g, c.b) else f.hp:SetStatusBarColor(unpack(C.led)) end
	end
end

function PF:UpdateInfo(f)
	if self.test then return end
	local u = f.unit
	if not UnitExists(u) then return end
	f.name:SetText(HUI:SafeUpper(UnitName(u)))
	-- Nivel: gris si es el tuyo, amarillo si no (de un vistazo quién va atrás)
	local okL, txt, same = pcall(function()
		local l = UnitLevel(u)
		return (l and l > 0) and tostring(l) or "??", l == UnitLevel("player")
	end)
	if okL then
		f.level:SetText(txt)
		f.level:SetTextColor(unpack(same and C.dim or (C.warn or C.text)))
	else
		f.level:SetText("")
	end

	local ok, role = pcall(UnitGroupRolesAssigned, u)
	local okIcon, icon = pcall(function() return ROLE_ICON[role] end)
	icon = ok and okIcon and icon or nil
	f.role:SetShown(icon ~= nil)
	if icon then f.role:SetTexture(HUI:IconPath(icon)) end

	f.leader:SetShown(HUI:SafeBool(UnitIsGroupLeader, u))
	self:UpdateHealth(f)
	self:UpdatePower(f)
end

function PF:UpdatePower(f)
	if self.test or not f.power:IsShown() then return end
	HUI:UpdatePowerBar(f.power, f.unit)
end

function PF:UpdateRange(f)
	if self.test then return end
	if f.unit == "player" or not UnitExists(f.unit) then
		f:SetAlpha(1)
		return
	end
	-- UnitInRange es secreto: se aplica directamente al alpha
	local inRange = UnitInRange(f.unit)
	if f.SetAlphaFromBoolean then
		f:SetAlphaFromBoolean(inRange, 1, OUT_OF_RANGE_ALPHA)
	end
end

function PF:UpdateAll()
	for _, f in ipairs(self.frames) do self:UpdateInfo(f) end
end

---------------------------------------------------------------------------
-- Modo desbloqueado: mostrar el contenedor aunque no estés en grupo
---------------------------------------------------------------------------
function PF:OnLockChanged(locked)
	if not self.container or InCombatLockdown() or self.test then return end
	if locked then
		RegisterStateDriver(self.container, "visibility", VISIBILITY)
	else
		UnregisterStateDriver(self.container, "visibility")
		self.container:Show()
	end
end

---------------------------------------------------------------------------
-- Modo de prueba: /hui test party
-- Muestra los 5 marcos con datos ficticios. Los botones seguros apuntan a
-- "player" mientras dura la prueba (clic = seleccionarte a ti).
---------------------------------------------------------------------------
local FAKE = {
	{ name = "MASAKARI", class = "WARRIOR", role = "TANK",    hp = 0.92, leader = true, level = 25 },
	{ name = "JOHNNY",   class = "PALADIN", role = "HEALER",  hp = 0.64, level = 25 },
	{ name = "DRYWALL",  class = "HUNTER",  role = "DAMAGER", hp = 0.35, far = true, level = 22 },
	{ name = "ELUNARA",  class = "PRIEST",  role = "DAMAGER", hp = 0, dead = true, level = 24 },
	{ name = "THRAX",    class = "MAGE",    role = "DAMAGER", hp = 0.80, offline = true, level = 25 },
}

function PF:SetTestMode(on)
	if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
	self.test = on
	local c = self.container
	if on then
		UnregisterStateDriver(c, "visibility")
		c:Show()
		for i, f in ipairs(self.frames) do
			local d = FAKE[i]
			if f.unit == "player" then UnregisterStateDriver(f, "visibility") else UnregisterUnitWatch(f) end
			f:SetAttribute("unit", "player")
			f:Show()
			f.name:SetText(d.name)
			f.level:SetText(d.level)
			f.level:SetTextColor(unpack(d.level == 25 and C.dim or (C.warn or C.text)))
			f.role:SetTexture(HUI:IconPath(ROLE_ICON[d.role]))
			f.role:Show()
			f.leader:SetShown(d.leader or false)
			f.hp:SetMinMaxValues(0, 1)
			f.hp:SetValue(d.hp)
			local pc = PowerBarColor[d.class == "WARRIOR" and "RAGE" or "MANA"]
			f.power:SetMinMaxValues(0, 1)
			f.power:SetValue(d.dead and 0 or (d.class == "WARRIOR" and 0.3 or 0.75))
			if pc then f.power:SetStatusBarColor(pc.r, pc.g, pc.b) end
			f.status:SetText(d.dead and "DEAD" or d.offline and "OFF" or "")
			local col = RAID_CLASS_COLORS[d.class]
			if d.dead or d.offline then f.hp:SetStatusBarColor(0.4, 0.4, 0.4)
			else f.hp:SetStatusBarColor(col.r, col.g, col.b) end
			f:SetAlpha(d.far and OUT_OF_RANGE_ALPHA or 1)
		end
		HUI:Print(L["Prueba de grupo ACTIVADA. Escribe /hui test party otra vez para salir."])
	else
		for _, f in ipairs(self.frames) do
			f:SetAttribute("unit", f.unit)
			f:SetAlpha(1)
			if f.unit == "player" then
				RegisterStateDriver(f, "visibility", "[group] show; hide")
			else
				RegisterUnitWatch(f)
			end
		end
		if HUI.db.locked then RegisterStateDriver(c, "visibility", VISIBILITY) end
		self:UpdateAll()
		HUI:Print(L["Prueba de grupo desactivada."])
	end
end

HUI:RegisterTest("party", function() PF:SetTestMode(not PF.test) end)

---------------------------------------------------------------------------
-- Arranque
---------------------------------------------------------------------------
local function HideBlizzard()
	for _, f in ipairs({ PartyFrame, CompactPartyFrame }) do
		if type(f) == "table" and f.SetParent then f:SetParent(hidden) end
	end
end

-- Aplicar el tamaño de HUB-1 (marcos seguros: solo fuera de combate)
function PF:ApplySize()
	if not self.container then return end
	if InCombatLockdown() then self.pendingSize = true return end
	self.pendingSize = false
	local W, H, HP, GAP, PW = Dims()
	for i, f in ipairs(self.frames) do
		f:SetSize(W, H)
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", self.container, "TOPLEFT", 0, -(i - 1) * (H + GAP))
		f.name:SetWidth(math.max(20, W - 64))
		PlaceBars(f, H, HP, PW)
		if not self.test then self:UpdatePower(f) end
	end
	self.container:SetSize(W, #UNITS * (H + GAP) - GAP)
	self:ApplyFonts()
end

-- LETRA GRUPO (HUB-1): solo texto, vale también en combate
function PF:ApplyFonts()
	if self.container then HUI:ApplyFontScale(self.container, HUI.db.party and HUI.db.party.font or 1) end
end

function PF:Build()
	local W, H, _, GAP = Dims()
	local c = CreateFrame("Frame", "HardwareUI_Party", UIParent)
	c:SetSize(W, #UNITS * (H + GAP) - GAP)
	c:SetFrameStrata("LOW")
	self.container = c

	self.frames, self.byUnit = {}, {}
	for i, u in ipairs(UNITS) do
		local f = CreateMember(c, u, i)
		self.frames[i] = f
		self.byUnit[u] = f
	end

	HUI:MakeMovable(c, "party", { "LEFT", "LEFT", 24, 80 },
		{ mouseOnlyUnlocked = true, label = "PF-1  ·  PARTY" })
	self:ApplyFonts()
	RegisterStateDriver(c, "visibility", VISIBILITY)

	local ev = CreateFrame("Frame")
	-- RegisterUnitEvent admite solo 2 unidades: eventos generales filtrados abajo
	HUI:SafeRegister(ev, "UNIT_HEAL_PREDICTION", "UNIT_ABSORB_AMOUNT_CHANGED", "UNIT_HEAL_ABSORB_AMOUNT_CHANGED")
	HUI:SafeRegister(ev, "UNIT_POWER_UPDATE", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER")
	HUI:SafeRegister(ev, "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_CONNECTION", "UNIT_FLAGS",
		"UNIT_NAME_UPDATE", "GROUP_ROSTER_UPDATE", "PLAYER_ROLES_ASSIGNED", "PARTY_LEADER_CHANGED",
		"PLAYER_ENTERING_WORLD", "UNIT_LEVEL", "PLAYER_LEVEL_UP", "PLAYER_REGEN_ENABLED")
	ev:SetScript("OnEvent", function(_, event, unit)
		if event:sub(1, 5) == "UNIT_" then
			local f = unit and PF.byUnit[unit]
			if not f then return end -- otra unidad (banda, placas...): ignorar
			if event == "UNIT_NAME_UPDATE" or event == "UNIT_LEVEL" then PF:UpdateInfo(f)
			elseif event == "UNIT_POWER_UPDATE" or event == "UNIT_MAXPOWER" or event == "UNIT_DISPLAYPOWER" then PF:UpdatePower(f)
			else PF:UpdateHealth(f) end
		elseif event == "PLAYER_REGEN_ENABLED" then
			if PF.pendingSize then PF:ApplySize() end
		else
			PF:UpdateAll()
		end
	end)

	-- Alcance: 2 veces por segundo
	C_Timer.NewTicker(0.5, function()
		for _, f in ipairs(PF.frames) do PF:UpdateRange(f) end
	end)

	if HUI.db.party.hideBlizzard then HideBlizzard() end
	self:UpdateAll()
end

function PF:Enable()
	if InCombatLockdown() then
		local f = CreateFrame("Frame")
		f:RegisterEvent("PLAYER_REGEN_ENABLED")
		f:SetScript("OnEvent", function(self)
			self:UnregisterAllEvents()
			PF:Enable()
		end)
		return
	end
	self:Build()
end
