-- HardwareUI · MR-1 Respiración / fatiga / fingir muerte (temporizadores espejo)
--
-- Sustituye a las barras de Blizzard (MirrorTimerContainer en Retail,
-- MirrorTimer1-3 en Forever). Va en un soporte MOVIBLE (MR-1). Hasta 3
-- barras apiladas hacia abajo. Un diseño por estilo (2026-12-12):
--
--  TÁCTICO   ┌[ic] BREATH ─────────────── 0:42┐  panel, icono cuadrado,
--            │     ████████████│░░░│░░░│░░░░░░ │  barra con marcas cada 10 %
--  ALEGRE    (◉)( Respiración ██████░░░░ 0:42 )   burbuja redonda + cápsula
--  ESTELAR   [ic] RESPIRACIÓN ·········· 0:42     ámbar / cian, carril con
--            ▕██████████│░░░│░░░│░░░░░░░░░░▏     filete y marcas
--  MINIMAL   (ic) Respiración            0:42     sin caja, letra blanca con
--                 ▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬       borde; barra fina con filo
--                                                 negro (cian / ámbar / gris)
--
-- Con poco tiempo la barra pasa a ámbar (25 %) y a rojo (10 %).
-- En modo desbloqueado (o VER PRUEBA en UTILIDADES) se ve una barra de
-- ejemplo. Tamaño: escala del panel (rueda en MOVE UI o UTILIDADES).

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local MR = HUI:NewModule("MirrorTimer")

local MAX = 3
local IsSecret = issecretvalue or function() return false end

-- Medidas de cada estilo (se eligen en Enable)
local DIMS = {
	TACTICAL = { w = 260, h = 34, gap = 4 },
	ALEGRE   = { w = 250, h = 34, gap = 6 },
	ESTELAR  = { w = 260, h = 32, gap = 6 },
	MINIMAL  = { w = 240, h = 30, gap = 6 },
}
local D = DIMS.TACTICAL

local function Look()
	if HUI.isMinimal then return "MINIMAL" end
	if HUI.isAlegre then return "ALEGRE" end
	if HUI.isEstelar then return "ESTELAR" end
	return "TACTICAL"
end

-- Color de la barra por tipo y estilo (sin brillos)
local COLORS = {
	TACTICAL = {
		BREATH     = function() return HUI.FRAME_COLORS.BLUE end,
		EXHAUSTION = function() return HUI.FRAME_COLORS.AMBER end,
		FEIGNDEATH = function() return HUI.FRAME_COLORS.METAL end,
	},
	ALEGRE = {
		BREATH     = function() return { 0.30, 0.64, 0.95 } end,
		EXHAUSTION = function() return { 0.96, 0.72, 0.20 } end,
		FEIGNDEATH = function() return { 0.56, 0.45, 0.96 } end,
	},
	MINIMAL = {
		BREATH     = function() return { 0.25, 0.82, 0.90 } end,
		EXHAUSTION = function() return { 0.96, 0.77, 0.30 } end,
		FEIGNDEATH = function() return { 0.72, 0.76, 0.80 } end,
	},
	ESTELAR = {
		BREATH     = function() return C.border end,
		EXHAUSTION = function() return C.accent end,
		FEIGNDEATH = function() return { 0.62, 0.70, 0.80 } end,
	},
}
local WARN, ALERT = { 0.98, 0.70, 0.20 }, { 0.95, 0.28, 0.22 }
-- Solo estos se agotan (fingir muerte no es un peligro)
local DANGER = { BREATH = true, EXHAUSTION = true }

local ICONS = {
	BREATH     = [[Interface\Icons\Spell_Shadow_DemonBreath]],
	EXHAUSTION = [[Interface\Icons\Spell_Nature_Sleep]],
	FEIGNDEATH = [[Interface\Icons\Ability_Rogue_FeignDeath]],
}
local NAMES = { BREATH = L["Respiración"], EXHAUSTION = L["Fatiga"], FEIGNDEATH = L["Fingir muerte"] }

local function Clock(sec)
	if sec <= 0 then return "0:00" end
	return string.format("%d:%02d", math.floor(sec / 60), math.floor(sec % 60))
end

-- Marcas cada 10 % sobre la barra (TÁCTICO / ESTELAR). Se recolocan al
-- cambiar el ancho de la barra.
local function Ticks(bar, a)
	bar.ticks = {}
	for i = 1, 9 do
		local t = bar:CreateTexture(nil, "OVERLAY", nil, 2)
		t:SetTexture(M.white)
		t:SetVertexColor(0, 0, 0, a or 0.55)
		t:SetWidth(1)
		t:SetPoint("TOP")
		t:SetPoint("BOTTOM")
		bar.ticks[i] = t
	end
	local function Place()
		local w = bar:GetWidth()
		if not w or w <= 0 then return end
		for i, t in ipairs(bar.ticks) do
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", bar, "TOPLEFT", math.floor(w * i / 10 + 0.5), 0)
			t:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", math.floor(w * i / 10 + 0.5), 0)
		end
	end
	bar:HookScript("OnSizeChanged", Place)
	Place()
end

-- Icono cuadrado con borde propio
local function SquareIcon(parent, size)
	local ih = CreateFrame("Frame", nil, parent)
	ih:SetSize(size, size)
	local tex = ih:CreateTexture(nil, "ARTWORK")
	tex:SetPoint("TOPLEFT", 1, -1)
	tex:SetPoint("BOTTOMRIGHT", -1, 1)
	tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	ih.tex = tex
	return ih
end

---------------------------------------------------------------------------
-- Una barra, según el estilo
---------------------------------------------------------------------------
local Builders = {}

-- TÁCTICO: panel con icono, nombre y tiempo arriba, barra con marcas abajo
function Builders.TACTICAL(parent)
	local b = HUI:CreatePanel(nil, parent, { width = D.w, height = D.h })
	local ih = SquareIcon(b, 22)
	ih:SetPoint("LEFT", 6, 0)
	HUI:CreateBackground(ih, C.bgHi)
	HUI:CreateBorder(ih)
	b.icon = ih.tex

	local bar = HUI:CreatePowerBar(b) -- textura de STYLE y carril hundido
	bar:SetPoint("BOTTOMLEFT", ih, "BOTTOMRIGHT", 8, 1)
	bar:SetPoint("BOTTOMRIGHT", -7, 7)
	bar:SetHeight(6)
	Ticks(bar)
	b.bar = bar

	b.text = HUI:CreateText(b, 10, C.text, true)
	b.text:SetPoint("BOTTOMLEFT", bar, "TOPLEFT", 0, 4)
	b.text:SetJustifyH("LEFT")
	b.time = HUI:CreateText(b, 10, C.text, true)
	b.time:SetPoint("BOTTOMRIGHT", bar, "TOPRIGHT", 0, 4)
	b.text:SetPoint("RIGHT", b.time, "LEFT", -6, 0)
	HUI:TacFont(b.text, 12)
	HUI:TacFont(b.time, 12)
	b.upper = true
	return b
end

-- ALEGRE: burbuja redonda con el icono (aro del color del tipo) y cápsula
-- con brillo; el nombre y el tiempo van dentro de la cápsula
function Builders.ALEGRE(parent)
	local b = CreateFrame("Frame", nil, parent)
	b:SetSize(D.w, D.h)

	local bub = CreateFrame("Frame", nil, b)
	bub:SetSize(D.h, D.h)
	bub:SetPoint("LEFT", 0, 0)
	bub:SetFrameLevel(b:GetFrameLevel() + 4)
	local ring = bub:CreateTexture(nil, "BACKGROUND")
	ring:SetTexture(M.path .. [[Textures\port_circle.tga]])
	ring:SetAllPoints()
	local edge = bub:CreateTexture(nil, "BACKGROUND", nil, -1) -- contorno negro
	edge:SetTexture(M.path .. [[Textures\port_circle.tga]])
	edge:SetPoint("TOPLEFT", -1, 1)
	edge:SetPoint("BOTTOMRIGHT", 1, -1)
	edge:SetVertexColor(0, 0, 0, 0.95)
	local icon = bub:CreateTexture(nil, "ARTWORK")
	icon:SetPoint("TOPLEFT", 3, -3)
	icon:SetPoint("BOTTOMRIGHT", -3, 3)
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local im = bub:CreateMaskTexture()
	im:SetTexture(M.circleMask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	im:SetAllPoints(icon)
	icon:AddMaskTexture(im)
	b.icon, b.ring = icon, ring

	-- la cápsula sale de debajo de la burbuja
	local holder = CreateFrame("Frame", nil, b)
	holder:SetPoint("LEFT", bub, "CENTER", 0, 0)
	holder:SetPoint("RIGHT", 0, 0)
	holder:SetHeight(20)
	local bar = CreateFrame("StatusBar", nil, holder)
	bar:SetAllPoints()
	bar:SetMinMaxValues(0, 1)
	HUI:UseBarTex(bar, true)
	local bg = bar:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetTexture(M.white)
	bg:SetVertexColor(0.06, 0.06, 0.10, 0.85)
	HUI:InsetTrack(bar)
	HUI:RoundPill(bar)
	b.bar = bar

	local top = CreateFrame("Frame", nil, bar)
	top:SetAllPoints()
	top:SetFrameLevel(bar:GetFrameLevel() + 2)
	b.text = HUI:CreateText(top, 11, { 1, 1, 1, 1 }, true)
	b.text:SetPoint("LEFT", bar, "LEFT", D.h / 2 + 6, 0)
	b.text:SetJustifyH("LEFT")
	b.time = HUI:CreateText(top, 11, { 1, 1, 1, 1 }, true)
	b.time:SetPoint("RIGHT", bar, "RIGHT", -10, 0)
	b.text:SetPoint("RIGHT", b.time, "LEFT", -6, 0)
	for _, fs in ipairs({ b.text, b.time }) do
		fs:SetShadowColor(0, 0, 0, 0.8)
		fs:SetShadowOffset(1, -1)
	end
	return b
end

-- ESTELAR: panel oscuro; icono con filete cian, nombre en ámbar, tiempo en
-- cian; carril fino con filete y marcas
function Builders.ESTELAR(parent)
	local b = HUI:CreatePanel(nil, parent, { width = D.w, height = D.h })
	local ih = SquareIcon(b, 20)
	ih:SetPoint("LEFT", 7, 0)
	local ie = ih:CreateTexture(nil, "BACKGROUND")
	ie:SetAllPoints()
	ie:SetTexture(M.white)
	ie:SetVertexColor(C.border[1], C.border[2], C.border[3], 0.7)
	b.icon = ih.tex

	local bar = CreateFrame("StatusBar", nil, b)
	bar:SetPoint("BOTTOMLEFT", ih, "BOTTOMRIGHT", 9, 1)
	bar:SetPoint("BOTTOMRIGHT", -9, 7)
	bar:SetHeight(5)
	bar:SetMinMaxValues(0, 1)
	HUI:UseBarTex(bar)
	local bg = bar:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetTexture(M.white)
	bg:SetVertexColor(0.024, 0.063, 0.11, 1)
	local edge = bar:CreateTexture(nil, "BACKGROUND", nil, -1)
	edge:SetPoint("TOPLEFT", -1, 1)
	edge:SetPoint("BOTTOMRIGHT", 1, -1)
	edge:SetTexture(M.white)
	edge:SetVertexColor(C.border[1], C.border[2], C.border[3], 0.45)
	Ticks(bar, 0.7)
	b.bar = bar

	b.text = HUI:CreateText(b, 10, C.accent, true)
	b.text:SetPoint("BOTTOMLEFT", bar, "TOPLEFT", 0, 4)
	b.text:SetJustifyH("LEFT")
	b.time = HUI:CreateText(b, 11, C.border, true)
	b.time:SetPoint("BOTTOMRIGHT", bar, "TOPRIGHT", 0, 3)
	b.text:SetPoint("RIGHT", b.time, "LEFT", -6, 0)
	b.upper, b.timeCol = true, C.border
	return b
end

-- MINIMAL: sin caja. Icono de esquinas redondeadas sobre un filo negro,
-- nombre tal cual y tiempo en blanco con borde, barra fina con filo negro
local MIN_ROUND = M.path .. [[Textures\round_s_fill.tga]]
function Builders.MINIMAL(parent)
	local b = CreateFrame("Frame", nil, parent)
	b:SetSize(D.w, D.h)
	local ih = CreateFrame("Frame", nil, b)
	ih:SetSize(D.h - 4, D.h - 4)
	ih:SetPoint("LEFT", 0, 0)
	local back = ih:CreateTexture(nil, "BACKGROUND")
	back:SetTexture(MIN_ROUND)
	back:SetVertexColor(0, 0, 0, 0.9)
	back:SetAllPoints()
	local icon = ih:CreateTexture(nil, "ARTWORK")
	icon:SetPoint("TOPLEFT", 1, -1)
	icon:SetPoint("BOTTOMRIGHT", -1, 1)
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local mk = ih:CreateMaskTexture()
	mk:SetTexture(MIN_ROUND, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mk:SetAllPoints(icon)
	icon:AddMaskTexture(mk)
	b.icon = icon

	local bar = CreateFrame("StatusBar", nil, b)
	bar:SetPoint("BOTTOMLEFT", ih, "BOTTOMRIGHT", 8, 2)
	bar:SetPoint("BOTTOMRIGHT", -1, 3)
	bar:SetHeight(4)
	bar:SetMinMaxValues(0, 1)
	HUI:UseBarTex(bar)
	local bg = bar:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetTexture(M.white)
	bg:SetVertexColor(0, 0, 0, 0.5)
	local edge = bar:CreateTexture(nil, "BACKGROUND", nil, -1)
	edge:SetPoint("TOPLEFT", -1, 1)
	edge:SetPoint("BOTTOMRIGHT", 1, -1)
	edge:SetTexture(M.white)
	edge:SetVertexColor(0, 0, 0, 0.9)
	b.bar = bar

	b.text = HUI:CreateText(b, 12, { 1, 1, 1, 1 }, true)
	b.text:SetPoint("BOTTOMLEFT", bar, "TOPLEFT", 0, 4)
	b.text:SetJustifyH("LEFT")
	b.time = HUI:CreateText(b, 12, { 1, 1, 1, 1 }, true)
	b.time:SetPoint("BOTTOMRIGHT", bar, "TOPRIGHT", 0, 4)
	b.text:SetPoint("RIGHT", b.time, "LEFT", -6, 0)
	b.timeCol = { 1, 1, 1, 1 }
	return b
end

local function NewBar(parent, i)
	local b = Builders[Look()](parent)
	b:SetPoint("TOP", parent, "TOP", 0, -(i - 1) * (D.h + D.gap))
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
	local frac = math.max(0, math.min(1, val / max))
	b.bar:SetValue(frac)
	b.time:SetText(Clock(val / 1000))
	-- poco tiempo: ámbar y luego rojo (barra y tiempo)
	local col = b.col
	if DANGER[t] then
		if frac <= 0.10 then col = ALERT elseif frac <= 0.25 then col = WARN end
	end
	if col ~= b.shownCol then
		b.shownCol = col
		b.bar:SetStatusBarColor(col[1], col[2], col[3], 1)
		if b.ring then b.ring:SetVertexColor(col[1], col[2], col[3], 1) end
		local tc = (col == b.col) and (b.timeCol or C.text) or col
		if b.ring then tc = { 1, 1, 1, 1 } end -- ALEGRE: texto blanco sobre la cápsula
		b.time:SetTextColor(tc[1], tc[2], tc[3], 1)
	end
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
	local set = COLORS[Look()]
	b.col = (set[timer] or set.FEIGNDEATH)()
	b.shownCol = nil
	b.icon:SetTexture(ICONS[timer] or ICONS.BREATH)
	local txt = (not IsSecret(label) and label and label ~= "") and label or NAMES[timer] or timer
	b.text:SetText(b.upper and HUI:SafeUpper(txt) or txt)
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
			b:SetPoint("TOP", self.holder, "TOP", 0, -n * (D.h + D.gap))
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

-- Barra de ejemplo (modo desbloqueado / VER PRUEBA). Se quita sola cuando
-- empieza un temporizador de verdad.
function MR:ShowPreview()
	if not self.holder or self.preview or next(self.byTimer) then return end
	self:Start("BREATH", 42000, 60000, -1, 1, nil)
	self.preview = true
end

function MR:HidePreview()
	if not self.preview then return end
	self.preview = nil
	self:Stop("BREATH")
	self:Scan()
end

function MR:TogglePreview()
	if self.preview then self:HidePreview() else self:ShowPreview() end
end

function MR:OnLockChanged(locked)
	if not locked then self:ShowPreview() else self:HidePreview() end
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
	D = DIMS[Look()]
	local h = CreateFrame("Frame", "HardwareUI_MirrorTimer", UIParent)
	h:SetSize(D.w, D.h * MAX + D.gap * (MAX - 1))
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
