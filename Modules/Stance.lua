-- HardwareUI · AS-1 Aspecto / forma y armas (solo WoW Forever)
--
--      ◆   ASPECT OF THE HAWK
--     ◆◆◆  MH  Instant Poison · 24m
--      ◆   OH  Sharpened · 12m
--
-- Un rombo con el icono del aspecto (cazador), aura (paladín), actitud
-- (guerrero) o forma (druida) activos; vacío y en rojo si no llevas ninguno
-- (cazador / paladín / guerrero). Debajo, lo que llevan las armas: venenos,
-- imbuciones, aceites y piedras con su tiempo. El cliente solo informa de UNA
-- mejora por arma (GetWeaponEnchantInfo), así que se leen las líneas verdes
-- con tiempo del tooltip del arma: salen las dos (imbución + aceite).
-- Formas: GetShapeshiftFormInfo · aspectos y auras: por nombre en tus bufos
-- (en combate los bufos son secretos en Forever: se queda el último visto).
-- Implementación propia (idea estudiada en EllesmereUI; sin copiar código).

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local AS = HUI:NewModule("Stance")

local TEX = M.path .. [[Textures\]]
local P = 40 -- rombo

-- Hechizo base de cada aspecto / aura (el nombre del bufo no cambia con el rango)
local BUFF_SPELLS = {
	HUNTER = { 13165, 13163, 5118, 13159, 13161, 20043 },
	PALADIN = { 465, 7294, 19746, 19876, 19888, 19891, 20218 },
}
local WANTS = { HUNTER = true, PALADIN = true, WARRIOR = true, DRUID = false }

local GetName = (C_Spell and C_Spell.GetSpellName) or function(id) return (GetSpellInfo(id)) end
local GetIcon = (C_Spell and C_Spell.GetSpellTexture) or GetSpellTexture

---------------------------------------------------------------------------
-- Lectura
---------------------------------------------------------------------------
local buffNames
local function BuffNames(class)
	if buffNames then return buffNames end
	buffNames = {}
	for _, id in ipairs(BUFF_SPELLS[class] or {}) do
		local n = GetName(id)
		if n then buffNames[n] = id end
	end
	return buffNames
end

-- Devuelve icono y nombre de lo activo, o nil
function AS:Active()
	-- Actitudes y formas (barra de formas)
	local n = GetNumShapeshiftForms and GetNumShapeshiftForms() or 0
	for i = 1, n do
		local icon, active, _, spellID = GetShapeshiftFormInfo(i)
		if active then return icon, spellID and GetName(spellID) or "" end
	end
	-- Aspectos y auras: por nombre en los bufos (fuera de combate)
	local names = BuffNames(self.class)
	if not next(names) then return nil end
	local ok, icon, name = pcall(function()
		for i = 1, 40 do
			local a = C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL")
			if not a then break end
			if names[a.name] then return a.icon, a.name end
		end
	end)
	if ok then
		self.lastBuff = icon and { icon, name } or false
		return icon, name
	end
	-- secreto (en combate): lo último que se vio
	if self.lastBuff then return self.lastBuff[1], self.lastBuff[2] end
end

-- Mejoras de un arma: líneas verdes con "(N min)" / "(N sec)" / "(N h)" del tooltip
local scan
local function WeaponBuffs(slot)
	if not scan then
		scan = CreateFrame("GameTooltip", "HardwareUI_StanceScan", nil, "GameTooltipTemplate")
	end
	scan:SetOwner(WorldFrame, "ANCHOR_NONE")
	scan:ClearLines()
	local ok = pcall(scan.SetInventoryItem, scan, "player", slot)
	local out = {}
	if not ok then return out end
	for i = 2, scan:NumLines() do
		local fs = _G["HardwareUI_StanceScanTextLeft" .. i]
		local txt = fs and fs:GetText()
		if txt and not (issecretvalue and issecretvalue(txt)) then
			local r, g, b = fs:GetTextColor()
			local name, t = txt:match("^(.-)%s*%((%d+%s*%a+)%)%s*$")
			if name and g > 0.8 and r < 0.3 and b < 0.3 then
				out[#out + 1] = { name = name:gsub("%s*%(.-%)$", ""), time = t }
			end
		end
	end
	scan:Hide()
	return out
end

---------------------------------------------------------------------------
-- Panel
---------------------------------------------------------------------------
function AS:Build()
	local f = CreateFrame("Frame", "HardwareUI_Stance", UIParent)
	f:SetSize(220, P + 4)
	f:SetFrameStrata("MEDIUM")
	self.frame = f
	local function D(size, sub, col)
		local t = f:CreateTexture(nil, "BACKGROUND", nil, sub)
		t:SetTexture(TEX .. "diamond.tga")
		t:SetSize(size, size)
		t:SetPoint("CENTER", f, "LEFT", P / 2 + 2, 0)
		t:SetVertexColor(unpack(col))
		return t
	end
	D(P, 1, { 0.045, 0.05, 0.058, 1 })
	self.border = D(P - 4, 2, C.border)
	self.inner = D(P - 8, 3, C.bgHi)
	local icon = f:CreateTexture(nil, "ARTWORK")
	icon:SetSize(P - 8, P - 8)
	icon:SetPoint("CENTER", self.inner, "CENTER")
	local m = f:CreateMaskTexture()
	m:SetTexture(TEX .. "diamond.tga", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	m:SetAllPoints(self.inner)
	icon:AddMaskTexture(m)
	self.icon = icon
	self.name = HUI:TacFont(HUI:CreateText(f, 11, C.accent, true), 12)
	self.name:SetPoint("TOPLEFT", f, "TOPLEFT", P + 8, -2)
	self.lines = {}
	for i = 1, 3 do
		local l = HUI:CreateText(f, 10, C.text)
		l:SetPoint("TOPLEFT", self.name, "BOTTOMLEFT", 0, -2 - (i - 1) * 12)
		l:SetJustifyH("LEFT")
		self.lines[i] = l
	end
	HUI:MakeMovable(f, "stance", { "BOTTOM", "BOTTOM", -420, 200 }, { mouseOnlyUnlocked = true, label = "AS-1  ·  ASPECT" })
end

function AS:Update()
	local icon, name = self:Active()
	local A = C.accent
	if icon then
		self.icon:SetTexture(icon)
		self.icon:Show()
		self.name:SetText(name and name:upper() or "")
		self.name:SetTextColor(A[1], A[2], A[3])
		self.border:SetVertexColor(unpack(C.border))
	else
		self.icon:Hide()
		local want = WANTS[self.class]
		self.name:SetText(want and L["SIN ASPECTO / AURA"] or "")
		self.name:SetTextColor(1, 0.25, 0.2)
		self.border:SetVertexColor(want and 1 or C.border[1], want and 0.25 or C.border[2], want and 0.2 or C.border[3])
	end
	-- Armas
	local n = 0
	for _, slot in ipairs({ 16, 17 }) do
		if GetInventoryItemID("player", slot) then
			for _, b in ipairs(WeaponBuffs(slot)) do
				n = n + 1
				if n <= #self.lines then
					self.lines[n]:SetText(string.format("|cff%s%s|r  %s  |cffaaaaaa%s|r",
						"8e98a2", slot == 16 and "MH" or "OH", b.name, b.time))
				end
			end
		end
	end
	for i = n + 1, #self.lines do self.lines[i]:SetText("") end
	local show = icon or WANTS[self.class] or n > 0
	self.frame:SetAlpha(show and 1 or 0)
end

function AS:Enable()
	if not HUI.IS_FOREVER then return end
	local _, class = UnitClass("player")
	self.class = class
	self:Build()
	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "PLAYER_ENTERING_WORLD", "UPDATE_SHAPESHIFT_FORM", "UPDATE_SHAPESHIFT_FORMS",
		"PLAYER_REGEN_ENABLED", "UNIT_INVENTORY_CHANGED", "PLAYER_EQUIPMENT_CHANGED")
	ev:RegisterUnitEvent("UNIT_AURA", "player")
	ev:SetScript("OnEvent", function()
		if AS.queued then return end
		AS.queued = true
		C_Timer.After(0.2, function() AS.queued = false AS:Update() end)
	end)
	-- el tiempo de las armas baja solo: refresco lento
	C_Timer.NewTicker(15, function() AS:Update() end)
	self:Update()
end
