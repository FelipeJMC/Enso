-- HardwareUI · Subir rangos (solo WoW Forever)
--
-- Al aprender un rango más alto de un hechizo, cambia en las barras de acción
-- cada rango inferior de ese hechizo por el nuevo y lo dice en el chat. La
-- barra de la mascota ya sigue sola su libro de hechizos.
-- Se guarda (por personaje) el rango más alto visto de cada hechizo: la
-- primera revisión sube todo; después solo actúa cuando aparece un rango
-- NUEVO, así que un rango bajo puesto a propósito se queda.
-- Las barras son seguras: solo fuera de combate (si no, al salir).
-- Implementación propia (idea estudiada en EllesmereUI; sin copiar código).

local _, ns = ...
local HUI = ns.HUI
local L = ns.L

local UP = HUI:NewModule("Uprank")

local MAX_SLOT = 180

local GetName = (C_Spell and C_Spell.GetSpellName) or function(id) return (GetSpellInfo(id)) end
local GetSub = (C_Spell and C_Spell.GetSpellSubtext) or GetSpellSubtext

local function Rank(id)
	local sub = id and GetSub and GetSub(id)
	return sub and tonumber(sub:match("(%d+)")) or nil
end

-- Rango más alto de cada hechizo en el libro: nombre → { id, rango }
local function ScanBook()
	local best = {}
	local function Consider(id)
		if not id then return end
		local name, r = GetName(id), Rank(id)
		if name and r and (not best[name] or r > best[name].rank) then
			best[name] = { id = id, rank = r }
		end
	end
	local SB = C_SpellBook
	if SB and SB.GetNumSpellBookSkillLines and SB.GetSpellBookItemInfo and Enum.SpellBookSpellBank then
		for i = 1, SB.GetNumSpellBookSkillLines() do
			local line = SB.GetSpellBookSkillLineInfo(i)
			if line and not line.shouldHide then
				for j = line.itemIndexOffset + 1, line.itemIndexOffset + line.numSpellBookItems do
					local info = SB.GetSpellBookItemInfo(j, Enum.SpellBookSpellBank.Player)
					if info and info.spellID and not info.isPassive
						and (not Enum.SpellBookItemType or info.itemType == Enum.SpellBookItemType.Spell) then
						Consider(info.spellID)
					end
				end
			end
		end
	elseif GetNumSpellTabs and GetSpellBookItemInfo then
		for t = 1, GetNumSpellTabs() do
			local _, _, offset, num = GetSpellTabInfo(t)
			for j = offset + 1, offset + num do
				local kind, id = GetSpellBookItemInfo(j, BOOKTYPE_SPELL or "spell")
				if kind == "SPELL" then Consider(id) end
			end
		end
	end
	return best
end

function UP:Check()
	if InCombatLockdown() then self.pending = true return end
	self.pending = false
	local db = HUI.char
	db.uprank = db.uprank or {}
	local seen = db.uprank
	local first = not seen.__done
	local best = ScanBook()
	-- Hechizos con un rango NUEVO desde la última vez (o todos, la primera)
	local fresh = {}
	for name, b in pairs(best) do
		if first or (seen[name] and b.rank > seen[name]) then fresh[name] = b end
		seen[name] = math.max(seen[name] or 0, b.rank)
	end
	seen.__done = true
	if not next(fresh) then return end
	local changed = {}
	for slot = 1, MAX_SLOT do
		local kind, id = GetActionInfo(slot)
		if kind == "spell" and id then
			local name = GetName(id)
			local b = name and fresh[name]
			local r = Rank(id)
			if b and r and r < b.rank and id ~= b.id then
				ClearCursor()
				if C_Spell and C_Spell.PickupSpell then C_Spell.PickupSpell(b.id) else PickupSpell(b.id) end
				PlaceAction(slot)
				ClearCursor()
				changed[name] = b.rank
			end
		end
	end
	for name, r in pairs(changed) do
		HUI:Print(string.format(L["Rango subido en las barras: %s (rango %d)"], name, r))
	end
end

function UP:Queue()
	if self.queued then return end
	self.queued = true
	C_Timer.After(1, function()
		UP.queued = false
		UP:Check()
	end)
end

function UP:Enable()
	if not HUI.IS_FOREVER then return end
	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "PLAYER_ENTERING_WORLD", "LEARNED_SPELL_IN_TAB", "SPELLS_CHANGED", "PLAYER_REGEN_ENABLED")
	ev:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_ENABLED" then
			if UP.pending then UP:Queue() end
			return
		end
		UP:Queue()
	end)
end
