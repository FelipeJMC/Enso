-- HardwareUI · MR-1 Respiración / fatiga / fingir muerte (temporizadores espejo)
--
--  BREATH                                   0:42
--  ███████████████████░░░░░░░░░░░░░░░░░░░░░░░░░
--
-- Sustituye a las barras de Blizzard (MirrorTimerContainer en Retail,
-- MirrorTimer1-3 en Forever). Va en un soporte MOVIBLE (MR-1): panel con el
-- acabado de la UI y barra hundida. Hasta 3 barras apiladas hacia abajo.
-- En modo desbloqueado se ve una barra de ejemplo para poder colocarla.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local MR = HUI:NewModule("MirrorTimer")

local W, H, GAP, MAX = 260, 30, 4, 3
local IsSecret = issecretvalue or function() return false end

-- Color de la barra por tipo (tonos de la paleta del marco, sin brillos)
local COLORS = {
	BREATH     = function() return HUI.FRAME_COLORS.BLUE end,
	EXHAUSTION = function() return HUI.FRAME_COLORS.AMBER end,
	FEIGNDEATH = function() return HUI.FRAME_COLORS.METAL end,
}
local NAMES = { BREATH = "BREATH", EXHAUSTION = "FATIGUE", FEIGNDEATH = "FEIGN DEATH" }

local function Clock(sec)
	if sec <= 0 then return "0:00" end
	return string.format("%d:%02d", math.floor(sec / 60), math.floor(sec % 60))
end

---------------------------------------------------------------------------
-- Una barra
---------------------------------------------------------------------------
local function NewBar(parent, i)
	local b = HUI:CreatePanel(nil, parent, { width = W, height = H })
	b:SetPoint("TOP", parent, "TOP", 0, -(i - 1) * (H + GAP))

	local bar = HUI:CreatePowerBar(b) -- textura de STYLE y carril hundido
	bar:SetPoint("BOTTOMLEFT", 7, 5)
	bar:SetPoint("BOTTOMRIGHT", -7, 5)
	bar:SetHeight(5)
	b.bar = bar

	b.text = HUI:CreateText(b, 10, C.text, true)
	b.text:SetPoint("BOTTOMLEFT", bar, "TOPLEFT", 0, 3)
	b.text:SetJustifyH("LEFT")
	b.time = HUI:CreateText(b, 10, C.text, true)
	b.time:SetPoint("BOTTOMRIGHT", bar, "TOPRIGHT", 0, 3)
	b.text:SetPoint("RIGHT", b.time, "LEFT", -6, 0)
	HUI:TacFont(b.text, 12)
	HUI:TacFont(b.time, 12)

	b:SetScript("OnUpdate", function(self, dt)
		self.tick = (self.tick or 0) + dt
		if self.tick < 0.05 or not self.timer then return end
		self.tick = 0
		MR:Paint(self)
	end)
	b:Hide()
	return b
end

---------------------------------------------------------------------------
-- Estado
---------------------------------------------------------------------------
function MR:Paint(b)
	local t = b.timer
	local val = b.value or 0
	if not b.paused and GetMirrorTimerProgress then
		local ok, v = pcall(GetMirrorTimerProgress, t)
		if ok and v and not IsSecret(v) then val = v end
	end
	local max = (b.max and b.max > 0) and b.max or 1
	b.bar:SetValue(math.max(0, math.min(1, val / max)))
	b.time:SetText(Clock(val / 1000))
end

function MR:Start(timer, value, max, scale, paused, label)
	if IsSecret(timer) or not timer then return end
	local b = self.byTimer[timer]
	if not b then
		for _, x in ipairs(self.bars) do
			if not x.timer then b = x break end
		end
		if not b then return end
	end
	self.byTimer[timer] = b
	b.timer, b.value, b.max = timer, value or 0, max or 1
	b.paused = paused and paused ~= 0 and paused ~= false
	local col = (COLORS[timer] or COLORS.FEIGNDEATH)()
	b.bar:SetStatusBarColor(col[1], col[2], col[3], 1)
	local txt = (not IsSecret(label) and label and label ~= "") and label or NAMES[timer] or timer
	b.text:SetText(HUI:SafeUpper(txt))
	self:Paint(b)
	b:Show()
	self:Layout()
end

function MR:Stop(timer)
	local b = timer and self.byTimer[timer]
	if not b then return end
	self.byTimer[timer] = nil
	b.timer = nil
	b:Hide()
	self:Layout()
end

function MR:Pause(timer, paused)
	local b = timer and self.byTimer[timer]
	if not b then return end
	paused = tonumber(paused) or (paused and 1 or 0)
	if paused > 0 and GetMirrorTimerProgress then
		local ok, v = pcall(GetMirrorTimerProgress, timer)
		if ok and v and not IsSecret(v) then b.value = v end
		b.paused = true
	else
		b.paused = false
	end
end

-- Las barras activas se apilan desde arriba sin huecos
function MR:Layout()
	local n = 0
	for _, b in ipairs(self.bars) do
		if b:IsShown() then
			b:ClearAllPoints()
			b:SetPoint("TOP", self.holder, "TOP", 0, -n * (H + GAP))
			n = n + 1
		end
	end
end

-- Barras que ya corrían al entrar / recargar
function MR:Scan()
	if not GetMirrorTimerInfo then return end
	for i = 1, MAX do
		local ok, timer, value, max, scale, paused, label = pcall(GetMirrorTimerInfo, i)
		if ok and timer and not IsSecret(timer) and timer ~= "UNKNOWN" and max and max > 0 then
			self:Start(timer, value, max, scale, paused, label)
		end
	end
end

-- Modo desbloqueado: barra de ejemplo para ver dónde queda
function MR:OnLockChanged(locked)
	if not locked then
		if not self.byTimer.BREATH and not next(self.byTimer) then
			self:Start("BREATH", 42000, 60000, -1, 1, nil)
			self.preview = true
		end
	elseif self.preview then
		self.preview = nil
		self:Stop("BREATH")
		self:Scan()
	end
end

---------------------------------------------------------------------------
-- Barras de Blizzard: fuera (sin eventos y ocultas siempre)
---------------------------------------------------------------------------
local function Silence(f)
	if not f then return end
	f:UnregisterAllEvents()
	f:Hide()
	f:HookScript("OnShow", f.Hide)
end

function MR:HideBlizzard()
	Silence(_G.MirrorTimerContainer)
	for i = 1, (_G.MIRRORTIMER_NUMTIMERS or MAX) do Silence(_G["MirrorTimer" .. i]) end
end

function MR:Enable()
	local h = CreateFrame("Frame", "HardwareUI_MirrorTimer", UIParent)
	h:SetSize(W, H * MAX + GAP * (MAX - 1))
	h:SetFrameStrata("MEDIUM")
	self.holder = h
	self.bars, self.byTimer = {}, {}
	for i = 1, MAX do self.bars[i] = NewBar(h, i) end
	HUI:MakeMovable(h, "mirrortimer", { "TOP", "TOP", 0, -120 },
		{ mouseOnlyUnlocked = true, label = "MR-1  ·  " .. L["RESPIRACIÓN"] })

	self:HideBlizzard()
	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "MIRROR_TIMER_START", "MIRROR_TIMER_STOP", "MIRROR_TIMER_PAUSE", "PLAYER_ENTERING_WORLD")
	ev:SetScript("OnEvent", function(_, event, ...)
		if event == "MIRROR_TIMER_START" then
			if MR.preview then MR.preview = nil MR:Stop("BREATH") end
			MR:Start(...)
		elseif event == "MIRROR_TIMER_STOP" then
			MR:Stop(...)
		elseif event == "MIRROR_TIMER_PAUSE" then
			MR:Pause(...)
		else
			MR:Scan()
		end
	end)
end
