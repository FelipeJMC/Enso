-- Enso · EX-1 (habilidad de zona + botón extra) y CB-1 (temporizador de combate)
-- Son dos módulos aparte (Extras y Combat): cada uno se activa por separado en MODULES.

local _, ns = ...
local HUI = ns.HUI
local C, M = HUI.colors, HUI.media

local EX = HUI:NewModule("Extras")

local skinned = setmetatable({}, { __mode = "k" })

---------------------------------------------------------------------------
-- Aspecto de un botón (extra o de zona): icono cuadrado con borde de 1px
---------------------------------------------------------------------------
local function SkinAbilityButton(b)
	if not b or skinned[b] then return end
	skinned[b] = true
	local icon = b.icon or b.Icon
	if icon then
		for i = icon:GetNumMaskTextures(), 1, -1 do icon:RemoveMaskTexture(icon:GetMaskTexture(i)) end
		icon:ClearAllPoints()
		icon:SetPoint("TOPLEFT", 1, -1)
		icon:SetPoint("BOTTOMRIGHT", -1, 1)
		icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	end
	if b.style then HUI:KillTexture(b.style) end           -- arte decorativo del botón extra
	if b.NormalTexture then HUI:KillTexture(b.NormalTexture) end
	if b.GetNormalTexture and b:GetNormalTexture() then HUI:KillTexture(b:GetNormalTexture()) end
	local hl = b.GetHighlightTexture and b:GetHighlightTexture()
	if hl then hl:SetColorTexture(C.ink[1], C.ink[2], C.ink[3], 0.14) hl:SetAllPoints(b) end
	local pushed = b.GetPushedTexture and b:GetPushedTexture()
	if pushed then pushed:SetColorTexture(C.ink[1], C.ink[2], C.ink[3], 0.22) pushed:SetAllPoints(b) end

	local bg = b:CreateTexture(nil, "BACKGROUND", nil, -8)
	bg:SetAllPoints()
	bg:SetTexture(M.white)
	bg:SetVertexColor(unpack(C.bgHi))
	HUI:CreateBorder(b)

	local hk = b.HotKey
	if hk then hk:SetFont(M.fontBold, HUI:FS(9), "OUTLINE") hk:ClearAllPoints() hk:SetPoint("TOPLEFT", 3, -3) end
	local count = b.Count
	if count then count:SetFont(M.fontBold, HUI:FS(12), "OUTLINE") end
	HUI:PressRipple(b)
	HUI:InkCooldown(b.cooldown or b.Cooldown)
end

local function SkinZoneButtons()
	local z = ZoneAbilityFrame
	if not z then return end
	if z.Style then HUI:KillTexture(z.Style) end
	local container = z.SpellButtonContainer
	if container and container.EnumerateActive then
		for b in container:EnumerateActive() do SkinAbilityButton(b) end
	end
end

---------------------------------------------------------------------------
-- EX-1: soporte movible para ExtraAbilityContainer (fuera de combate)
---------------------------------------------------------------------------
function EX:Place()
	if InCombatLockdown() then self.pending = true return end
	local c = ExtraAbilityContainer
	if not c then return end
	self.busy = true
	if c:GetParent() ~= self.holder then c:SetParent(self.holder) end
	c:ClearAllPoints()
	c:SetPoint("CENTER", self.holder, "CENTER", 0, 0)
	self.busy = false
end

function EX:BuildExtra()
	local h = CreateFrame("Frame", "Enso_Extra", UIParent)
	h:SetSize(120, 60)
	self.holder = h
	HUI:MakeMovable(h, "extra", { "BOTTOM", "BOTTOM", 0, 420 },
		{ mouseOnlyUnlocked = true, label = "EX-1  ·  ZONE / EXTRA" })

	local c = ExtraAbilityContainer
	if not c then return end
	self:Place()
	-- Si Blizzard lo recoloca (Edit Mode, gestión de marcos inferiores), volvemos
	hooksecurefunc(c, "SetPoint", function() if not EX.busy then EX:Place() end end)
	hooksecurefunc(c, "SetParent", function() if not EX.busy then EX:Place() end end)

	SkinAbilityButton(ExtraActionButton1)
	SkinZoneButtons()
	if ZoneAbilityFrame and ZoneAbilityFrame.UpdateDisplayedZoneAbilities then
		hooksecurefunc(ZoneAbilityFrame, "UpdateDisplayedZoneAbilities", SkinZoneButtons)
	end
end

---------------------------------------------------------------------------
-- CB-1 COMBAT: temporizador de combate (visible en combate y unos
-- segundos después, con el tiempo final)
---------------------------------------------------------------------------
local LINGER = 5
local CB = HUI:NewModule("Combat")

function CB:Enable()
	local f = HUI:CreatePanel("Enso_Combat", UIParent, { width = 150, height = 26 })
	f:SetFrameStrata("MEDIUM")
	local led = HUI:CreateLED(f)
	led:SetPoint("LEFT", 8, 0)
	led:SetState("alert")
	local code = HUI:CreateText(f, 10, C.text, true)
	code:SetPoint("LEFT", led, "RIGHT", 5, 0)
	code:SetText(HUI:ShowCode("CB-1"))
	HUI:LedToGlyph(led, "CB-1", code)
	local title = HUI:CreateText(f, 9, C.dim)
	title:SetPoint("LEFT", code, "RIGHT", 5, 0)
	title:SetText(HUI.noCodes and "" or "COMBAT") -- ALEGRE: el nombre ya lo dice
	local time = HUI:CreateText(f, 13, C.accent, true)
	time:SetPoint("RIGHT", -8, 0)
	time:SetText("00:00")
	f.led, f.time = led, time
	f:SetAlpha(0)
	self.combat = f

	HUI:MakeMovable(f, "combat", { "TOP", "TOP", 0, -40 }, { mouseOnlyUnlocked = true, label = "CB-1  ·  COMBAT" })

	local function fmt(sec)
		sec = math.floor(sec)
		return string.format("%02d:%02d", sec / 60, sec % 60)
	end

	local ev = CreateFrame("Frame")
	self.ev = ev
	HUI:SafeRegister(ev, "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED")
	ev:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_DISABLED" then
			f.start, f.stopAt = GetTime(), nil
			f.led:SetState("alert")
			f.time:SetTextColor(unpack(C.accent))
			f:SetAlpha(1)
		else
			f.stopAt = GetTime()
			f.led:SetState("off")
			f.time:SetTextColor(unpack(C.text))
		end
	end)
	f:SetScript("OnUpdate", function(self)
		if not self.start then return end
		local now = GetTime()
		if self.stopAt then
			self.time:SetText(fmt(self.stopAt - self.start))
			if now - self.stopAt > LINGER then
				self:SetAlpha(HUI.db.locked and 0 or 1)
				self.start = nil
			end
		else
			self.time:SetText(fmt(now - self.start))
		end
	end)
end

-- Activar/desactivar en vivo desde MODULES (sin recargar)
function CB:SetLive(on)
	if on then
		if not self.combat then return self:Enable() end
		HUI:SafeRegister(self.ev, "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED")
		self.combat.start, self.combat.stopAt = nil, nil
		self.combat:SetAlpha(HUI.db.locked and 0 or 1)
		self.combat:Show()
	elseif self.combat then
		self.ev:UnregisterAllEvents()
		self.combat.start = nil
		self.combat:Hide()
	end
end

-- En modo desbloqueado, CB-1 se ve para poder colocarlo
function CB:OnLockChanged(locked)
	if self.combat and not self.combat.start then
		self.combat:SetAlpha(locked and 0 or 1)
	end
end

function EX:Enable()
	if InCombatLockdown() then
		local f = CreateFrame("Frame")
		f:RegisterEvent("PLAYER_REGEN_ENABLED")
		f:SetScript("OnEvent", function(self) self:UnregisterAllEvents() EX:BuildExtra() end)
	else
		self:BuildExtra()
	end
	local f = CreateFrame("Frame")
	f:RegisterEvent("PLAYER_REGEN_ENABLED")
	f:SetScript("OnEvent", function()
		if EX.pending then EX.pending = false EX:Place() end
	end)
end
