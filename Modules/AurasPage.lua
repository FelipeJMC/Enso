-- Enso · Dónde van tus buffs y tus debuffs (configuración, UNIT FRAMES).
--
--  BUFFS                              DEBUFFS
--  (EN EL MARCO) (PANEL PROPIO)       (EN EL MARCO) (PANEL PROPIO) (EL DEL JUEGO)
--  [muestra del panel]                [muestra del panel]
--  tamaño · por fila · filas · hacia dónde crece · tiempo
--  [JUNTO AL MINIMAPA] [MOVERLO]
--
-- Lo que hace cada opción está en Buffs.lua; en el marco, en el diseñador.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L

local CF = HUI.modules.Config
local U = CF.ui
local C = HUI.colors

local W, GAP_X, BOX_H = 524, 40, 170
local FAKE = { { 136139, "12s" }, { 136188, "8s" }, { 132090, "1m" }, { 136118, "5s" }, { 135849, "3s" }, { 136093, "20s" } }
local TITLE = { buffs = L["BUFFS"], debuffs = L["DEBUFFS"] }
local cols = {}

local function BF() return HUI.modules.Buffs end
local function Holder(part) return BF():Holder(part) end

-- Tras cambiar algo: el juego no siempre deja cambiar cuántos caben sin recargar
local function After(reload)
	if reload or HUI.auraNeedReload then
		HUI.auraNeedReload = nil
		CF:NeedReload()
	end
	CF:RefreshAurasPage()
end

-- Tamaño del icono: la escala del panel, la misma que la rueda en modo mover
local function IconSize(part) return math.floor(BF().SIZE * (HUI.layout and HUI.layout.scales[part] or 1) + 0.5) end
local function SetIconSize(part, v)
	if InCombatLockdown() or not HUI.layout then return end
	HUI.layout.scales[part] = v / BF().SIZE
	if Holder(part) then HUI:ApplyLayout(Holder(part)) end
	HUI:NotifyUnlockUI()
	After()
end

local function BuildColumn(p, part, x)
	local col = { panel = {}, frame = {}, game = {}, ctl = {} }
	cols[part] = col
	U.ColCard(p, TITLE[part], x, 0, W, 560)
	local y = -26
	U.Label(p, L["DÓNDE VAN"]):SetPoint("TOPLEFT", x, y - 4)
	y = y - 20
	local places = { { "FRAME", L["EN EL MARCO"] }, { "PANEL", L["PANEL PROPIO"] } }
	if part == "debuffs" then places[3] = { "BLIZZARD", L["EL DEL JUEGO"] } end
	local where = U.Choice(p, places, 140, function() return BF():Where(part) end, function(v)
		if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
		After(BF():SetWhere(part, v))
	end)
	where:SetPoint("TOPLEFT", p, "TOPLEFT", x + 2, y)
	col.ctl[1] = where
	y = y - 34
	col.note = U.Label(p, "", 8)
	col.note:SetPoint("TOPLEFT", x, y)
	col.note:SetWidth(W)
	col.note:SetJustifyH("LEFT")
	col.note:SetWordWrap(true)
	y = y - 32

	-- En el marco: el diseñador
	local go = U.Button(p, L["DISEÑAR EN EL MARCO"], 220, 26, function()
		CF.ufdUnit, CF.ufdSel = "player", part
		CF:SelectTab(CF.unitsPage, 1)
		CF:RefreshUnits()
	end)
	go:SetPoint("TOPLEFT", x, y)
	col.frame[1] = go

	-- Panel propio: muestra y opciones
	local panel = CreateFrame("Frame", nil, p)
	panel:SetPoint("TOPLEFT", x, y)
	panel:SetSize(W, 10)
	col.panel[1] = panel
	local box = U.PreviewBox(panel, W, BOX_H)
	box:SetPoint("TOPLEFT", 0, 0)
	col.stage = CreateFrame("Frame", nil, box)
	col.stage:SetPoint("CENTER")
	col.fake = HUI:CreateFakeBuffBlock(col.stage, { size = BF().SIZE, gap = BF().GAP, max = 8, cap = HUI.AURA_ROW_CAP,
		icons = part == "debuffs" and FAKE or nil })
	local py = -BOX_H - 12
	local function Slide(text, min, max, get, set)
		U.Label(panel, text):SetPoint("TOPLEFT", 0, py - 4)
		local s = U.Slider(panel, W - 150, min, max, 1, get, set, "%d")
		s:SetPoint("TOPLEFT", 150, py)
		col.ctl[#col.ctl + 1] = s
		py = py - 32
	end
	local function Opt(key) return function() return BF():Opt(part, key) end, function(v) BF():SetOpt(part, key, v) After() end end
	Slide(L["TAMAÑO DEL ICONO"], 15, 60, function() return IconSize(part) end, function(v) SetIconSize(part, v) end)
	Slide(L["POR FILA"], BF().RANGE.per[1], BF().RANGE.per[2], Opt("per"))
	Slide(L["FILAS"], BF().RANGE.rows[1], BF().RANGE.rows[2], Opt("rows"))
	local function Row(text, items, w, key)
		U.Label(panel, text):SetPoint("TOPLEFT", 0, py - 4)
		local c = U.Choice(panel, items, w, Opt(key))
		c:SetPoint("TOPLEFT", panel, "TOPLEFT", 152, py)
		col.ctl[#col.ctl + 1] = c
		py = py - 32
	end
	Row(L["CRECE HACIA"], { { "LEFT", L["IZQUIERDA"] }, { "RIGHT", L["DERECHA"] } }, 110, "growH")
	Row("", { { "DOWN", L["HACIA ABAJO"] }, { "UP", L["HACIA ARRIBA"] } }, 110, "growV")
	Row(L["TIEMPO RESTANTE"], { { true, L["SÍ"] }, { false, "NO" } }, 70, "timer")
	py = py - 4
	local near = U.Button(panel, L["JUNTO AL MINIMAPA"], 200, 26, function() BF():Near(part) end)
	near:SetPoint("TOPLEFT", 0, py)
	local move = U.Button(panel, L["MOVERLO"], 200, 26, function() BF():Move(part) end)
	move:SetPoint("TOPLEFT", 208, py)
	move:SetPrimary()
end

local NOTE = {
	FRAME = L["Pegados a tu marco. Sitio, tamaño y filas se cambian en su diseñador."],
	PANEL = L["En un panel aparte: arrástralo a donde quieras y cambia su tamaño con la rueda o aquí."],
	BLIZZARD = L["Los pone el juego. Se mueven con su modo de edición."],
}
function CF:RefreshAurasPage()
	for part, col in pairs(cols) do
		local where = BF():Where(part)
		col.note:SetText(NOTE[where])
		for _, o in ipairs(col.panel) do o:SetShown(where == "PANEL") end
		for _, o in ipairs(col.frame) do o:SetShown(where == "FRAME") end
		for _, c in ipairs(col.ctl) do c:Refresh() end
		if where == "PANEL" then
			local w, h, private = BF():Measure(part)
			h = h - private
			col.stage:SetSize(w, h)
			-- a su tamaño real mientras quepa
			col.stage:SetScale(math.min(IconSize(part) / BF().SIZE, (W - 24) / w, (BOX_H - 20) / h))
			BF():LayBlock(col.fake, part)
		end
	end
end

function CF:BuildAurasPage(p)
	cols = {}
	if not BF() then return end
	BuildColumn(p, "buffs", 0)
	BuildColumn(p, "debuffs", W + GAP_X)
	p:HookScript("OnShow", function() CF:RefreshAurasPage() end)
end
