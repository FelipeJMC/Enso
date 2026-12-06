-- HardwareUI · Aviso de subida de nivel
--
--            ◆  NIVEL
--               31
--          ───────────
--   +124 VIDA · +80 MANÁ · +2 AGILIDAD
--
-- Al subir de nivel, un cartel discreto arriba: baja con un fundido, se
-- queda unos segundos y se desvanece. Con lo que dio el nivel: vida, poder
-- y el atributo que más subió (sin aguante: ya lo dice la vida).
-- Implementación propia (idea estudiada en EllesmereUI; sin copiar código).

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local LU = HUI:NewModule("LevelUp")

local IN, HOLD, OUT, DY = 0.35, 4.5, 0.9, 14

function LU:Build()
	local f = CreateFrame("Frame", "HardwareUI_LevelUp", UIParent)
	f:SetSize(360, 96)
	f:SetFrameStrata("HIGH")
	f:EnableMouse(false)
	self.frame = f
	local holder = CreateFrame("Frame", nil, f)
	holder:SetAllPoints()
	self.holder = holder
	local gem = holder:CreateTexture(nil, "ARTWORK")
	gem:SetTexture(M.path .. [[Textures\diamond.tga]])
	gem:SetSize(9, 9)
	self.gem = gem
	local lbl = HUI:TacFont(HUI:CreateText(holder, 11, C.accent, true), 12)
	lbl:SetPoint("TOP", holder, "TOP", 6, 0)
	lbl:SetText(L["NIVEL"])
	gem:SetPoint("RIGHT", lbl, "LEFT", -6, 0)
	self.lbl = lbl
	local num = HUI:TacFont(HUI:CreateText(holder, 40, C.text, true), 44)
	num:SetPoint("TOP", lbl, "BOTTOM", -3, -2)
	self.num = num
	local rule = holder:CreateTexture(nil, "ARTWORK")
	rule:SetTexture(M.white)
	rule:SetSize(150, 2)
	rule:SetPoint("TOP", num, "BOTTOM", 0, -4)
	self.rule = rule
	local gains = HUI:TacFont(HUI:CreateText(holder, 11, C.text, true), 13)
	gains:SetPoint("TOP", rule, "BOTTOM", 0, -6)
	self.gains = gains
	f:Hide()
	HUI:MakeMovable(f, "levelup", { "TOP", "TOP", 0, -150 }, { mouseOnlyUnlocked = true, label = L["SUBIDA DE NIVEL"] })
	f:SetScript("OnUpdate", function(self)
		local t = GetTime() - (LU.t0 or 0)
		local a, dy
		if t < IN then
			local k = t / IN
			a, dy = k, (1 - k) * (1 - k) * DY
		elseif t < IN + HOLD then
			a, dy = 1, 0
		elseif t < IN + HOLD + OUT then
			a, dy = 1 - (t - IN - HOLD) / OUT, 0
		else
			if not LU.moving then self:Hide() end
			return
		end
		holder:ClearAllPoints()
		holder:SetPoint("TOPLEFT", 0, dy)
		holder:SetPoint("BOTTOMRIGHT", 0, dy)
		holder:SetAlpha(a)
	end)
end

function LU:Show(level, hp, power, stats)
	local A = C.accent
	self.gem:SetVertexColor(A[1], A[2], A[3])
	self.rule:SetVertexColor(A[1], A[2], A[3], 0.8)
	self.lbl:SetTextColor(A[1], A[2], A[3])
	self.num:SetText(level or "?")
	local parts = {}
	if hp and hp > 0 then parts[#parts + 1] = "+" .. hp .. " " .. L["VIDA"] end
	if power and power > 0 then
		local _, token = UnitPowerType("player")
		local pname = (token and _G[token]) or L["PODER"]
		parts[#parts + 1] = "+" .. power .. " " .. tostring(pname):upper()
	end
	-- el atributo que más subió (fuerza / agilidad / intelecto / espíritu)
	local best, bestV
	for name, v in pairs(stats or {}) do
		if v and v > 0 and (not bestV or v > bestV) then best, bestV = name, v end
	end
	if best then parts[#parts + 1] = "+" .. bestV .. " " .. best end
	self.gains:SetText(table.concat(parts, "  ·  "))
	self.t0 = GetTime()
	self.frame:Show()
	HUI:Sound("open")
end

function LU:OnLockChanged(locked)
	if not self.frame then return end
	self.moving = not locked
	if not locked then
		self:Show(UnitLevel("player"), 124, 80, { [L["AGILIDAD"]] = 2 })
		self.t0 = GetTime() - IN
	else
		self.frame:Hide()
	end
end

function LU:Enable()
	self:Build()
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("PLAYER_LEVEL_UP")
	ev:SetScript("OnEvent", function(_, _, level, hp, power, a4, a5, a6, a7, a8, a9)
		local stats
		if HUI.IS_FOREVER then
			-- clásico: nivel, vida, maná, talentos, fue, agi, agu, int, esp
			stats = { [L["FUERZA"]] = a5, [L["AGILIDAD"]] = a6, [L["INTELECTO"]] = a8, [L["ESPÍRITU"]] = a9 }
		else
			-- actual: nivel, vida, poder, talentos, pvp, fue, agi, agu, int
			stats = { [L["FUERZA"]] = a6, [L["AGILIDAD"]] = a7, [L["INTELECTO"]] = a9 }
		end
		local ok = pcall(LU.Show, LU, level, tonumber(hp), tonumber(power), stats)
		if not ok then LU:Show(level) end
	end)
	HUI:RegisterCommand("levelup", L["muestra el aviso de subida de nivel (prueba)"], function()
		LU:Show(UnitLevel("player") + 1, 124, 80, { [L["AGILIDAD"]] = 2 })
	end)
end
