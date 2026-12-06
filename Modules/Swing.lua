-- HardwareUI · SW-1 Golpe / Disparo automático (solo WoW Forever)
--
--   MH  ███████████████░░░░░░▙  1.2
--   RNG █████████░░░░░░░░░░░░▙  0.8
--
-- Forever trae un temporizador de golpe nativo (Blizzard_SwingTimer):
--   PLAYER_SWING(duración, tipo)  · tipo = Enum.PlayerSwingType (0 MH · 1 OH · 2 a distancia)
--   C_SwingTimer.EnableRangeCheck(tipo, true) → PLAYER_SWING_RANGE_UPDATE(tipo, enRango, compruebaRango)
-- (en 12.x los addons no tienen registro de combate: esta es la única fuente)
-- Una fila por tipo que haya golpeado; se vacía hasta el siguiente golpe.
-- Fuera de rango la fila se apaga a gris. Sin combate ni golpes en 4 s, se
-- oculta. Barras en cuña (Media\Textures\wedge_r.tga) como la piel DIAMOND.
-- Implementación propia (idea estudiada en EllesmereUI; sin copiar código).

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local SW = HUI:NewModule("Swing")

local TEX = M.path .. [[Textures\]]
local W, ROW_H, GAP = 220, 12, 4
local IDLE = 4
local DARK = { 0.045, 0.05, 0.058, 1 }

local function Opt(k, default)
	local v = HUI.db.swing and HUI.db.swing[k]
	if v == nil then return default end
	return v
end

-- Filas en orden de pantalla
local ROWS = {
	{ type = 0, tag = "MH",  color = { 0.86, 0.72, 0.47 } },
	{ type = 1, tag = "OH",  color = { 0.70, 0.60, 0.42 } },
	{ type = 2, tag = "RNG", color = { 0.55, 0.80, 0.42 } },
}

---------------------------------------------------------------------------
-- Construcción
---------------------------------------------------------------------------
local function Masked(owner, tex)
	local m = owner:CreateMaskTexture()
	m:SetTexture(TEX .. "wedge_r.tga", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	m:SetAllPoints(tex)
	tex:AddMaskTexture(m)
	return m
end

local function CreateRow(parent, def)
	local r = CreateFrame("Frame", nil, parent)
	r:SetSize(W, ROW_H + 6)
	r.def = def
	local tag = HUI:TacFont(HUI:CreateText(r, 9, C.dim, true), 10)
	tag:SetPoint("LEFT", 0, 0)
	tag:SetWidth(26)
	tag:SetJustifyH("LEFT")
	tag:SetText(def.tag)
	local outer = r:CreateTexture(nil, "BACKGROUND", nil, 1)
	outer:SetTexture(M.white)
	outer:SetVertexColor(unpack(C.border))
	outer:SetPoint("TOPLEFT", 28, 0)
	outer:SetPoint("BOTTOMRIGHT", 0, 0)
	Masked(r, outer)
	local ink = r:CreateTexture(nil, "BACKGROUND", nil, 2)
	ink:SetTexture(M.white)
	ink:SetVertexColor(unpack(DARK))
	ink:SetPoint("TOPLEFT", outer, "TOPLEFT", 2, -2)
	ink:SetPoint("BOTTOMRIGHT", outer, "BOTTOMRIGHT", -2, 2)
	Masked(r, ink)
	local bar = CreateFrame("StatusBar", nil, r)
	bar:SetPoint("TOPLEFT", outer, "TOPLEFT", 3, -3)
	bar:SetPoint("BOTTOMRIGHT", outer, "BOTTOMRIGHT", -3, 3)
	bar:SetStatusBarTexture(HUI:BarTex())
	bar:SetMinMaxValues(0, 1)
	bar:SetValue(0)
	local bm = bar:CreateMaskTexture()
	bm:SetTexture(TEX .. "wedge_r.tga", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	bm:SetAllPoints(bar)
	bar:GetStatusBarTexture():AddMaskTexture(bm)
	r.bar = bar
	local tf = CreateFrame("Frame", nil, r)
	tf:SetAllPoints(bar)
	tf:SetFrameLevel(bar:GetFrameLevel() + 2)
	r.time = HUI:TacFont(HUI:CreateText(tf, 10, C.text, true), 11)
	r.time:SetPoint("RIGHT", tf, "RIGHT", -12, 0)
	r:Hide()
	return r
end

function SW:Paint(r)
	local c = r.def.color
	local k = (r.inRange == false) and 0.35 or 1
	if r.inRange == false then
		r.bar:SetStatusBarColor(0.45, 0.45, 0.45)
	else
		r.bar:SetStatusBarColor(c[1] * k, c[2] * k, c[3] * k)
	end
	-- degradado: oscuro al empezar, pleno al final (como DIAMOND)
	local tex = r.bar:GetStatusBarTexture()
	pcall(function()
		local cr, cg, cb = tex:GetVertexColor()
		if CreateColor then
			tex:SetGradient("HORIZONTAL", CreateColor(cr * 0.4, cg * 0.4, cb * 0.4, 1), CreateColor(cr, cg, cb, 1))
		end
	end)
end

function SW:Layout()
	local y, n = 0, 0
	for _, r in ipairs(self.rows) do
		r:ClearAllPoints()
		if r:IsShown() then
			r:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 0, -y)
			y = y + ROW_H + 6 + GAP
			n = n + 1
		end
	end
	self.frame:SetHeight(math.max(ROW_H + 6, y - GAP))
end

function SW:Build()
	local f = CreateFrame("Frame", "HardwareUI_Swing", UIParent)
	f:SetSize(W, (ROW_H + 6) * 2 + GAP)
	f:SetFrameStrata("MEDIUM")
	self.frame = f
	self.rows, self.byType = {}, {}
	for _, def in ipairs(ROWS) do
		local r = CreateRow(f, def)
		self.rows[#self.rows + 1] = r
		self.byType[def.type] = r
		self:Paint(r)
	end
	HUI:MakeMovable(f, "swing", { "BOTTOM", "BOTTOM", -306, 300 }, { mouseOnlyUnlocked = true, label = "SW-1  ·  SWING" })

	f:SetScript("OnUpdate", function()
		local now = GetTime()
		local any = false
		for _, r in ipairs(SW.rows) do
			if r.start then
				local left = r.start + r.dur - now
				if left > 0 then
					r.bar:SetValue(1 - left / r.dur)
					r.time:SetFormattedText("%.1f", left)
					any = true
				else
					r.bar:SetValue(1)
					r.time:SetText("")
					r.start = nil
				end
			end
		end
		-- Ocultar tras un rato sin golpes y fuera de combate (o sin repetir)
		if not any and not SW.preview and now - (SW.last or 0) > IDLE
			and not InCombatLockdown() and not SW.autoRepeat then
			for _, r in ipairs(SW.rows) do r:Hide() end
			SW:Layout()
		end
	end)
end

function SW:OnSwing(dur, kind)
	local r = self.byType[kind]
	if not r or not dur or dur <= 0 then return end
	r.start, r.dur = GetTime(), dur
	self.last = r.start
	if not r:IsShown() then
		r:Show()
		self:Layout()
	end
end

-- Vista previa en modo MOVE
function SW:SetPreview(on)
	self.preview = on
	for i, r in ipairs(self.rows) do
		if on then
			r:Show()
			r.start, r.dur = GetTime() - i * 0.4, 2.4 + i * 0.3
		end
	end
	self:Layout()
end

function SW:Enable()
	if not (HUI.IS_FOREVER and C_SwingTimer) then return end
	HUI.db.swing = HUI.db.swing or {}
	self:Build()
	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "PLAYER_SWING", "PLAYER_SWING_RANGE_UPDATE", "START_AUTOREPEAT_SPELL",
		"STOP_AUTOREPEAT_SPELL", "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_DISABLED")
	ev:SetScript("OnEvent", function(_, event, a, b, c)
		if event == "PLAYER_SWING" then
			SW:OnSwing(a, b)
		elseif event == "PLAYER_SWING_RANGE_UPDATE" then
			local r = SW.byType[a]
			if r then
				if c == false then r.inRange = nil else r.inRange = b end
				SW:Paint(r)
			end
		elseif event == "START_AUTOREPEAT_SPELL" or event == "STOP_AUTOREPEAT_SPELL" then
			SW.autoRepeat = event == "START_AUTOREPEAT_SPELL"
			if SW.autoRepeat then
				local r = SW.byType[2]
				if r and not r:IsShown() then r:Show() SW:Layout() end
			end
		else
			-- nuevo objetivo / entrar en combate: volver a preguntar el rango
			for _, r in ipairs(SW.rows) do
				local ok, inR = pcall(C_SwingTimer.IsTargetWithinSwingRange, r.def.type)
				r.inRange = ok and inR or nil
				SW:Paint(r)
			end
		end
	end)
	for _, def in ipairs(ROWS) do pcall(C_SwingTimer.EnableRangeCheck, def.type, true) end
	HUI:RegisterCommand("swing", L["SW-1: /hui swing test (muestra las barras unos segundos)"], function(arg)
		SW:SetPreview(true)
		C_Timer.After(6, function() SW:SetPreview(false) SW.last = 0 end)
	end)
end

-- Modo MOVE: mostrar las filas para colocarlas
function SW:OnLockChanged(locked)
	if self.frame then
		self:SetPreview(not locked)
		if locked then self.last = 0 end
	end
end
