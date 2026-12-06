-- HardwareUI · VG-1 Vigor (vuelo dinámico, solo Retail)
--
--  ● VG-1 VIGOR                       812%
--  [■][■][■][■][▤][ ]     ← cargas de Ascenso celeste (la siguiente se rellena)
--  [■][■][ ]              ← Segundo aliento
--
-- Aparece al montar en una montura de vuelo dinámico (C_PlayerInfo.GetGlidingInfo)
-- y se oculta al bajarte. La velocidad sale de la misma función.

local _, ns = ...
local HUI = ns.HUI
local C, M = HUI.colors, HUI.media

if HUI.IS_FOREVER then return end

local VG = HUI:NewModule("Skyriding")

local SKYWARD, SECOND_WIND = 372610, 425782
local PIP_W, PIP_H, GAP = 30, 12, 4
local IsSecret = issecretvalue or function() return false end

local function Charges(id)
	if not (C_Spell and C_Spell.GetSpellCharges) then return end
	local ok, info = pcall(C_Spell.GetSpellCharges, id)
	if not ok or not info or IsSecret(info.currentCharges) then return end
	local cur, max = info.currentCharges or 0, info.maxCharges or 0
	local prog = 0
	if info.cooldownDuration and info.cooldownDuration > 0 and cur < max then
		prog = math.max(0, math.min(1, (GetTime() - (info.cooldownStartTime or 0)) / info.cooldownDuration))
	end
	return cur, max, prog
end

local function NewPips(p, n, y, h)
	local row = {}
	for i = 1, n do
		local f = CreateFrame("Frame", nil, p)
		f:SetSize(PIP_W, h)
		f:SetPoint("TOPLEFT", 8 + (i - 1) * (PIP_W + GAP), y)
		local bg = f:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints()
		bg:SetTexture(M.white)
		bg:SetVertexColor(unpack(C.bgHi))
		HUI:CreateBorder(f)
		f.fill = f:CreateTexture(nil, "ARTWORK")
		f.fill:SetPoint("TOPLEFT", 1, -1)
		f.fill:SetPoint("BOTTOMLEFT", 1, 1)
		f.fill:SetTexture(M.white)
		f:Hide()
		row[i] = f
	end
	return row
end

local function PaintPips(row, cur, max, prog, color)
	for i, f in ipairs(row) do
		if i <= max then
			local w = PIP_W - 2
			if i <= cur then
				f.fill:SetWidth(w)
				f.fill:SetVertexColor(unpack(color))
				f.fill:SetAlpha(1)
			elseif i == cur + 1 and prog > 0 then
				f.fill:SetWidth(math.max(0.01, w * prog))
				f.fill:SetVertexColor(unpack(color))
				f.fill:SetAlpha(0.45)
			else
				f.fill:SetWidth(0.01)
			end
			f:Show()
		else
			f:Hide()
		end
	end
end

function VG:Update()
	local p = self.panel
	local _, canGlide, speed = false, false, 0
	if C_PlayerInfo and C_PlayerInfo.GetGlidingInfo then
		local ok, g, cg, sp = pcall(C_PlayerInfo.GetGlidingInfo)
		if ok then canGlide, speed = (not IsSecret(cg)) and cg or false, (not IsSecret(sp)) and sp or 0 end
	end
	if not canGlide and HUI.db.locked then
		if p:IsShown() then p:Hide() end
		return
	end
	local cur, max, prog = Charges(SKYWARD)
	if not cur then cur, max, prog = 6, 6, 0 end
	PaintPips(self.vigor, cur, math.min(max, #self.vigor), prog, C.accent)
	local scur, smax, sprog = Charges(SECOND_WIND)
	if scur and smax > 0 then
		PaintPips(self.wind, scur, math.min(smax, #self.wind), sprog, C.led)
	else
		for _, f in ipairs(self.wind) do f:Hide() end
	end
	-- Velocidad respecto a la de correr (7 m/s)
	p.speed:SetText(speed > 0 and string.format("%d%%", math.floor(speed / 7 * 100 + 0.5)) or "")
	local width = math.max(math.min(max, #self.vigor), 1) * (PIP_W + GAP) - GAP + 16
	p:SetWidth(math.max(140, width))
	if not p:IsShown() then p:Show() end
end

function VG:OnLockChanged() self:Update() end

function VG:Enable()
	local p = HUI:CreatePanel("HardwareUI_Skyriding", UIParent, { code = "VG-1", title = "Vigor", width = 220, height = 58 })
	p:SetFrameStrata("LOW")
	self.panel = p
	p.speed = HUI:CreateText(p, 10, C.text, true)
	p.speed:SetPoint("TOPRIGHT", -8, -6)
	self.vigor = NewPips(p, 6, -22, PIP_H)
	self.wind = NewPips(p, 3, -22 - PIP_H - 5, 7)
	HUI:MakeMovable(p, "skyriding", { "BOTTOM", "BOTTOM", 0, 250 }, { label = "VG-1  ·  VIGOR" })
	p:Hide()

	-- Rápido mientras está a la vista (cargas y velocidad); lento si no
	local acc = 0
	local driver = CreateFrame("Frame")
	driver:SetScript("OnUpdate", function(_, dt)
		acc = acc + dt
		if acc < (p:IsShown() and 0.05 or 0.5) then return end
		acc = 0
		VG:Update()
	end)
end
