-- HardwareUI · BR-1 Resurrecciones en combate y Ansia de sangre (solo Retail)
--
--  ● BR-1 RAID
--  [rebirth]  [lust]
--    2  4:12   ACTIVO 0:31  /  AGOTADO 7:12  /  LISTO
--
-- REZ: cargas compartidas de resurrección en combate (las de Renacer: el
-- juego las usa como contador común en M+ y bandas) y el tiempo hasta la
-- siguiente.
-- ANSIA: lee tu debuff de "Saciado/Agotamiento". Recién aparecido = el ansia
-- está activa (40 s); después, lo que falta para poder recibirla otra vez.
-- En combate algunos valores pueden venir secretos (Midnight): se usa la
-- última hora conocida.
--
-- Se ve en mazmorras, bandas y gestas (o siempre: /hui raid siempre).

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

if HUI.IS_FOREVER then return end

local BR = HUI:NewModule("RaidCDs")

local SIZE = 34
local BREZ = 20484
local LUST_SPELLS = { 2825, 32182, 80353, 390386, 272678 }
local SATED = { 57723, 57724, 80354, 95809, 160455, 264689, 390435 }
local SATED_TIME, LUST_TIME = 600, 40
local IsSecret = issecretvalue or function() return false end

local function Clock(s)
	s = math.max(0, math.floor(s))
	if s >= 60 then return string.format("%d:%02d", math.floor(s / 60), s % 60) end
	return s .. "s"
end

local function Icon(id)
	return C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(id) or 136080
end

-- Tu ansia (la que puedes lanzar) o la de la facción
local lustIcon
local function LustIcon()
	if lustIcon then return lustIcon end
	for _, id in ipairs(LUST_SPELLS) do
		if IsPlayerSpell and IsPlayerSpell(id) then lustIcon = Icon(id) return lustIcon end
	end
	return Icon(UnitFactionGroup("player") == "Alliance" and 32182 or 2825)
end

local function FindSated()
	if not (C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID) then return end
	for _, id in ipairs(SATED) do
		local ok, a = pcall(C_UnitAuras.GetPlayerAuraBySpellID, id)
		if ok and a then return a end
	end
end

local function NewIcon(p, x)
	local f = CreateFrame("Frame", nil, p)
	f:SetSize(SIZE, SIZE)
	f:SetPoint("TOPLEFT", x, -22)
	HUI:CreateBackground(f, C.bgHi)
	HUI:CreateBorder(f)
	f.icon = f:CreateTexture(nil, "ARTWORK")
	f.icon:SetPoint("TOPLEFT", 1, -1)
	f.icon:SetPoint("BOTTOMRIGHT", -1, 1)
	f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	f.count = f:CreateFontString(nil, "OVERLAY")
	f.count:SetFont(M.fontBold, HUI:FS(14), "OUTLINE")
	f.count:SetPoint("BOTTOMRIGHT", -2, 2)
	f.text = HUI:CreateText(p, 9, C.text, true)
	f.text:SetPoint("LEFT", f, "RIGHT", 6, 0)
	f.text:SetWidth(70)
	f.text:SetJustifyH("LEFT")
	return f
end

function BR:UpdateBrez()
	local f = self.brez
	local ok, info = pcall(C_Spell.GetSpellCharges, BREZ)
	if not ok or not info or not info.maxCharges or IsSecret(info.currentCharges) then
		f.count:SetText("")
		f.text:SetText("REZ  —")
		f.text:SetTextColor(unpack(C.dim))
		f.icon:SetDesaturated(true)
		return false
	end
	local cur, max = info.currentCharges, info.maxCharges
	local left = ""
	if cur < max and info.cooldownDuration and info.cooldownDuration > 0 and not IsSecret(info.cooldownStartTime) then
		left = Clock(info.cooldownStartTime + info.cooldownDuration - GetTime())
	end
	f.count:SetText(cur)
	f.count:SetTextColor(unpack(cur > 0 and C.led or C.accent))
	f.icon:SetDesaturated(cur == 0)
	f.text:SetText("REZ  " .. left)
	f.text:SetTextColor(unpack(C.text))
	return true
end

function BR:UpdateLust()
	local f = self.lust
	local a = FindSated()
	local now = GetTime()
	if a then
		local exp = a.expirationTime
		if exp and not IsSecret(exp) and exp > 0 then
			self.satedUntil = exp
		elseif not self.satedUntil or self.satedUntil < now then
			self.satedUntil = now + SATED_TIME -- recién aparecido en combate: lo cronometramos nosotros
		end
		local left = self.satedUntil - now
		if left > SATED_TIME - LUST_TIME then
			f.text:SetText(L["ACTIVO "] .. Clock(left - (SATED_TIME - LUST_TIME)))
			f.text:SetTextColor(unpack(C.led))
			f.icon:SetTexture(LustIcon())
			f.icon:SetDesaturated(false)
		else
			f.text:SetText(L["AGOTADO "] .. Clock(left))
			f.text:SetTextColor(unpack(C.accent))
			f.icon:SetDesaturated(true)
		end
	else
		self.satedUntil = nil
		f.icon:SetTexture(LustIcon())
		f.icon:SetDesaturated(false)
		f.text:SetText(L["LISTO"])
		f.text:SetTextColor(unpack(C.text))
	end
end

local function ShouldShow()
	local mode = HUI.db.raidcds and HUI.db.raidcds.mode or "instance"
	if mode == "off" then return false end
	if mode == "always" then return true end
	local inInst, t = IsInInstance()
	return inInst and (t == "party" or t == "raid" or t == "scenario")
end

function BR:Update()
	local show = ShouldShow() or not HUI.db.locked
	self.panel:SetShown(show)
	if not show then return end
	self:UpdateBrez()
	self:UpdateLust()
end

function BR:OnLockChanged() self:Update() end

function BR:Enable()
	local p = HUI:CreatePanel("HardwareUI_RaidCDs", UIParent, { code = "BR-1", title = "Raid", width = 236, height = SIZE + 30 })
	p:SetFrameStrata("LOW")
	self.panel = p
	self.brez = NewIcon(p, 7)
	self.brez.icon:SetTexture(Icon(BREZ))
	self.lust = NewIcon(p, 122)
	HUI:MakeMovable(p, "raidcds", { "TOPRIGHT", "TOPRIGHT", -20, -200 }, { label = "BR-1  ·  RAID" })
	p:Hide()
	C_Timer.NewTicker(0.5, function() if p:IsShown() then BR:Update() end end)
	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "CHALLENGE_MODE_START", "ENCOUNTER_START",
		"ENCOUNTER_END", "SPELL_UPDATE_CHARGES", "PLAYER_SPECIALIZATION_CHANGED")
	ev:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_SPECIALIZATION_CHANGED" or event == "PLAYER_ENTERING_WORLD" then lustIcon = nil end
		BR:Update()
	end)
	HUI:RegisterCommand("raid", L["raid: instancia | siempre | off (BR-1 rez y ansia)"], function(arg)
		arg = (arg or ""):lower()
		local map = { instancia = "instance", siempre = "always", off = "off" }
		if not map[arg] then return HUI:Print(L["BR-1: usa instancia | siempre | off"]) end
		HUI.db.raidcds = HUI.db.raidcds or {}
		HUI.db.raidcds.mode = map[arg]
		BR:Update()
		HUI:Print(L["BR-1: modo "] .. arg)
	end)
	self:Update()
end
