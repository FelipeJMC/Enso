-- HardwareUI · PR-1 Profesiones
--
--  ● PR-1 PROFESSIONS
--  [alq] [herb] [coc] [pesca]
--  ▬▬▬▬  ▬▬▬    ▬     ▬▬▬▬     ← progreso
--  75/100 100   12/100 MAX
--
-- Acceso directo a cada profesión (botones SEGUROS que lanzan el hechizo de la
-- profesión: funciona igual en Retail y Forever) y su nivel actual.
--   clic izquierdo = abrir la profesión (pesca: pescar)
--   clic derecho   = su segunda habilidad (fundir, buscar hierbas, ...)
-- La lista se reorganiza solo fuera de combate; el progreso se actualiza siempre.
--
-- Con IP-1 activa no hay panel: las profesiones van dentro de IP-1 (DataBar:
-- principales con barra + secundarias en un desplegable). Este módulo solo
-- da los datos (PR:Scan) y avisa de los cambios. Sin IP-1, el panel de siempre.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local PR = HUI:NewModule("Professions")

local SIZE, CELL, MAX = 32, 58, 6

---------------------------------------------------------------------------
-- Datos
---------------------------------------------------------------------------
local BANK = Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player

-- Hechizos activos (no pasivos) de una profesión en el libro de hechizos
local function Abilities(offset, num)
	local out = {}
	for i = 1, num or 0 do
		local slot = offset + i
		local id, passive
		if C_SpellBook and C_SpellBook.GetSpellBookItemInfo and BANK then
			local info = C_SpellBook.GetSpellBookItemInfo(slot, BANK)
			if info then
				id, passive = info.spellID or info.actionID, info.isPassive
				local SPELL = Enum.SpellBookItemType and Enum.SpellBookItemType.Spell
				if SPELL and info.itemType and info.itemType ~= SPELL then id = nil end -- aún no aprendido
			end
		elseif GetSpellBookItemInfo then
			local _, sid = GetSpellBookItemInfo(slot, BOOKTYPE_SPELL or "spell")
			id = sid
			passive = IsPassiveSpell and sid and IsPassiveSpell(sid)
		end
		if id and not passive then out[#out + 1] = id end
	end
	return out
end

local function SpellName(id)
	if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(id) end
	return GetSpellInfo and (GetSpellInfo(id))
end

function PR:Scan()
	local list = {}
	if not GetProfessions then return list end
	local idx = { GetProfessions() }
	for i = 1, MAX do
		local p = idx[i]
		if p then
			local name, icon, level, maxLevel, numAbilities, offset, skillLine, modifier, _, _, lineName = GetProfessionInfo(p)
			if name then
				list[#list + 1] = {
					primary = i <= 2, -- GetProfessions: 1-2 principales; arqueología, pesca, cocina
					name = name, lineName = lineName, icon = icon,
					level = level or 0, max = maxLevel or 0, mod = modifier or 0,
					skillLine = skillLine, spells = Abilities(offset or 0, numAbilities),
				}
			end
		end
	end
	return list
end

---------------------------------------------------------------------------
-- Celdas
---------------------------------------------------------------------------
local function ShowTip(b)
	local e = b.entry
	if not e then return end
	GameTooltip:SetOwner(b, "ANCHOR_TOP")
	GameTooltip:AddLine(e.name, 1, 1, 1)
	if e.lineName and e.lineName ~= "" and e.lineName ~= e.name then
		GameTooltip:AddLine(e.lineName, 0.7, 0.7, 0.7)
	end
	local lvl = e.level .. " / " .. e.max
	if e.mod > 0 then lvl = lvl .. "  (+" .. e.mod .. ")" end
	GameTooltip:AddDoubleLine(L["Nivel"], lvl, 0.6, 0.6, 0.6, 1, 1, 1)
	if e.max > 0 and e.level < e.max then
		GameTooltip:AddDoubleLine(L["Faltan"], e.max - e.level, 0.6, 0.6, 0.6, 1, 1, 1)
	end
	if e.spells[1] then GameTooltip:AddLine(L["Clic: "] .. (SpellName(e.spells[1]) or "?"), 0.6, 0.6, 0.6) end
	if e.spells[2] then GameTooltip:AddLine(L["Clic derecho: "] .. (SpellName(e.spells[2]) or "?"), 0.6, 0.6, 0.6) end
	GameTooltip:Show()
end

local function CreateCell(parent, i)
	local cell = CreateFrame("Frame", nil, parent)
	cell:SetSize(CELL, SIZE + 22)

	local b = CreateFrame("Button", "HardwareUI_Profession" .. i, cell, "SecureActionButtonTemplate")
	b:SetSize(SIZE, SIZE)
	b:SetPoint("TOP")
	b:RegisterForClicks("AnyUp")
	b:SetAttribute("useOnKeyDown", false)
	HUI:CreateBackground(b, C.bgHi)
	HUI:CreateBorder(b)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetPoint("TOPLEFT", 1, -1)
	b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(C.ink[1], C.ink[2], C.ink[3], 0.14)
	b:SetScript("OnEnter", ShowTip)
	b:SetScript("OnLeave", GameTooltip_Hide)
	cell.button = b

	-- Barra de progreso
	local bar = CreateFrame("Frame", nil, cell)
	bar:SetSize(SIZE + 12, 4)
	bar:SetPoint("TOP", b, "BOTTOM", 0, -4)
	local track = bar:CreateTexture(nil, "BACKGROUND")
	track:SetAllPoints()
	track:SetTexture(M.white)
	track:SetVertexColor(unpack(C.ledOff))
	local fill = bar:CreateTexture(nil, "ARTWORK")
	fill:SetPoint("TOPLEFT")
	fill:SetPoint("BOTTOMLEFT")
	fill:SetTexture(M.white)
	cell.bar, cell.fill = bar, fill

	cell.text = HUI:CreateText(cell, 8, C.text, true)
	cell.text:SetPoint("TOP", bar, "BOTTOM", 0, -3)
	cell:Hide()
	return cell
end

local function Paint(cell, e)
	local pct = (e.max > 0) and math.min(1, e.level / e.max) or 0
	local full = e.max > 0 and e.level >= e.max
	cell.fill:SetWidth(math.max(0.01, (SIZE + 12) * pct))
	cell.fill:SetVertexColor(unpack(full and C.led or C.accent))
	cell.text:SetText(full and "MAX" or (e.level .. "/" .. e.max))
	cell.text:SetTextColor(unpack(full and C.led or C.text))
	cell.button.icon:SetTexture(e.icon)
end

---------------------------------------------------------------------------
-- Construcción
---------------------------------------------------------------------------
function PR:Rebuild()
	if self.inBar then return HUI.modules.DataBar:RebuildProfs() end
	local list = self:Scan()
	if InCombatLockdown() then
		self.pending = true
		self:Refresh(list)
		return
	end
	self.pending = false
	for i, cell in ipairs(self.cells) do
		local e = list[i]
		local b = cell.button
		if e then
			b.entry = e
			b:SetAttribute("type1", e.spells[1] and "spell" or nil)
			b:SetAttribute("spell1", e.spells[1])
			b:SetAttribute("type2", e.spells[2] and "spell" or nil)
			b:SetAttribute("spell2", e.spells[2])
			Paint(cell, e)
			cell:Show()
		else
			b.entry = nil
			b:SetAttribute("type1", nil)
			b:SetAttribute("type2", nil)
			cell:Hide()
		end
	end
	local n = math.min(#list, MAX)
	self.panel:SetWidth(math.max(140, n * CELL + 12))
	self.empty:SetShown(n == 0)
end

-- Solo textos y barras (vale en combate)
function PR:Refresh(list)
	if self.inBar then return HUI.modules.DataBar:RefreshProfs() end
	list = list or self:Scan()
	for i, cell in ipairs(self.cells) do
		local e = list[i]
		if e and cell:IsShown() and cell.button.entry and cell.button.entry.name == e.name then
			cell.button.entry = e
			Paint(cell, e)
		end
	end
end

function PR:Enable()
	local db = HUI.modules.DataBar
	if db and db.bar and db.RebuildProfs then
		self.inBar = true
		self:Watch()
		db:RebuildProfs()
		return
	end
	local p = HUI:CreatePanel("HardwareUI_Professions", UIParent,
		{ code = "PR-1", title = "Professions", width = 160, height = SIZE + 50 })
	p:SetFrameStrata("LOW")
	self.panel = p
	self.empty = HUI:CreateText(p, 8, C.dim)
	self.empty:SetPoint("BOTTOMLEFT", 8, 10)
	self.empty:SetText(L["SIN PROFESIONES"])

	self.cells = {}
	for i = 1, MAX do
		local cell = CreateCell(p, i)
		cell:SetPoint("TOPLEFT", p, "TOPLEFT", 6 + (i - 1) * CELL, -24)
		self.cells[i] = cell
	end

	HUI:MakeMovable(p, "professions", { "BOTTOMLEFT", "BOTTOMLEFT", 20, 400 }, { label = "PR-1  ·  PROFESSIONS" })
	RegisterStateDriver(p, "visibility", "[petbattle] hide; show")
	self:Watch()
	self:Rebuild()
end

function PR:Watch()
	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "PLAYER_ENTERING_WORLD", "SKILL_LINES_CHANGED", "SPELLS_CHANGED", "CHAT_MSG_SKILL",
		"TRADE_SKILL_LIST_UPDATE", "LEARNED_SPELL_IN_TAB", "LEARNED_SPELL_IN_SKILL_LINE", "PLAYER_REGEN_ENABLED")
	ev:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_ENABLED" then
			if PR.pending then PR:Rebuild() end
			return
		end
		-- Los eventos llegan en ráfagas: agrupar
		if PR.queued then return end
		PR.queued = true
		C_Timer.After(0.3, function()
			PR.queued = false
			PR:Rebuild()
		end)
	end)
end
