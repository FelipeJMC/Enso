-- Enso · RM-1 Recordatorios (bufos y consumibles)
--
--  ● RM-1 READY
--  [frasco][comida][runa][arma][int]
--   FRASCO COMIDA  RUNA  ARMA   INT
--
-- Aparece SOLO si te falta algo y estás en una mazmorra (también M+) o una
-- banda (o siempre si lo eliges). Clic en el icono = usarlo:
--   · consumibles: el recomendado por ClassCodex si lo llevas, si no el que
--     encuentre en tus bolsas (arma: se aplica a la mano principal)
--   · bufos de banda: si eres tú quien lo da, lo lanzas; si no, avisa de quién
-- Frasco, runa y arma solo se piden si llevas alguno encima; los consumibles
-- solo a nivel máximo. Botones SEGUROS: se configuran fuera de combate y el
-- panel se oculta en combate.
--
-- /enso recordatorios instancia | siempre | off | prueba

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local RM = HUI:NewModule("Reminders")

local SIZE, GAP, MAX = 36, 6, 8
local FOREVER = HUI.IS_FOREVER
local IsSecret = issecretvalue or function() return false end

local function Opt(k, default)
	local db = HUI.db.reminders
	local v = db and db[k]
	if v == nil then return default end
	return v
end

local function SpellName(id)
	if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(id) end
	return GetSpellInfo and (GetSpellInfo(id))
end

local function SpellIcon(id)
	if C_Spell and C_Spell.GetSpellTexture then return C_Spell.GetSpellTexture(id) end
	return GetSpellTexture and GetSpellTexture(id)
end

local function Known(id)
	if C_SpellBook and C_SpellBook.IsSpellKnown and C_SpellBook.IsSpellKnown(id) then return true end
	if IsPlayerSpell and IsPlayerSpell(id) then return true end
	if IsSpellKnown and IsSpellKnown(id) then return true end
	return false
end

---------------------------------------------------------------------------
-- Bufos de banda: cast = lo que lanzas, any = cualquiera de estos cuenta
---------------------------------------------------------------------------
local RAID_BUFFS = FOREVER and {
	MAGE   = { cast = 1459, any = { 1459, 23028 }, label = L["INTELECTO"] }, -- Intelecto arcano / Luminosidad arcana
	PRIEST = { cast = 1243, any = { 1243, 21562 }, label = L["ENTEREZA"] },  -- Palabra de poder: entereza / Rezo de entereza
	DRUID  = { cast = 1126, any = { 1126, 21849 }, label = L["MARCA"] },     -- Marca / Don de lo salvaje
} or {
	MAGE    = { cast = 1459, any = { 1459 }, label = L["INTELECTO"] },          -- Intelecto arcano
	PRIEST  = { cast = 21562, any = { 21562 }, label = L["ENTEREZA"] },         -- Palabra de poder: entereza
	WARRIOR = { cast = 6673, any = { 6673 }, label = L["GRITO"] },              -- Grito de batalla
	DRUID   = { cast = 1126, any = { 1126 }, label = L["MARCA"] },              -- Marca de lo salvaje
	SHAMAN  = { cast = 462854, any = { 462854 }, label = L["FURIA"] },          -- Furia celeste
	EVOKER  = { cast = 364342, any = { 364342, 381748 }, label = L["BRONCE"] }, -- Bendición del bronce
}

---------------------------------------------------------------------------
-- Lectura de auras (fuera de combate)
---------------------------------------------------------------------------
local WELL_FED_ICON = 136000
-- Con las auras secretas (M+ en curso, encuentros) leerlas da error aunque
-- no estemos en combate: entonces devuelve nil y RM-1 no adivina
local GetAura = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
local function AurasSecret()
	if C_Secrets and C_Secrets.ShouldAurasBeSecret then
		local ok, v = pcall(C_Secrets.ShouldAurasBeSecret)
		if ok and v then return true end
	end
	return false
end
local function Auras()
	if not GetAura or AurasSecret() then return nil end
	local ids, names, fed = {}, {}, false
	local fedName = SpellName(19705)
	fedName = fedName and fedName:lower()
	for i = 1, 80 do
		local ok, a = pcall(GetAura, "player", i, "HELPFUL")
		if not ok then return nil end
		if not a then break end
		local id, n, icon = a.spellId, a.name, a.icon
		if id and not IsSecret(id) then ids[id] = true end
		if n and not IsSecret(n) then
			n = n:lower()
			names[n] = true
			if n == fedName or n:find("well fed", 1, true) or n:find("bien alimentado", 1, true) then fed = true end
		end
		if icon and not IsSecret(icon) and icon == WELL_FED_ICON then fed = true end
	end
	return ids, names, fed
end

local function HasAny(ids, names, list, words)
	for _, id in ipairs(list or {}) do
		if ids[id] then return true end
		local n = SpellName(id)
		if n and names[n:lower()] then return true end
	end
	for n in pairs(names) do
		for _, w in ipairs(words or {}) do
			if n:find(w, 1, true) then return true end
		end
	end
	return false
end

---------------------------------------------------------------------------
-- Consumibles en las bolsas
---------------------------------------------------------------------------
local FLASK_WORDS  = { "flask", "frasco", "phial", "redoma", "vial" }
local ELIXIR_WORDS = { "elixir" }
local RUNE_WORDS   = { "rune", "runa" }
local OIL_WORDS    = { "oil", "aceite", "whetstone", "weightstone", "sharpening", "piedra de afilar",
	"piedra de peso", "piedra de pulir" }

local function Has(words, s)
	s = s and s:lower() or ""
	for _, w in ipairs(words) do if s:find(w, 1, true) then return true end end
	return false
end

-- ¿La comida da "bien alimentado"? (se mira el tooltip una vez por objeto)
local fedCache = {}
local function GivesWellFed(id)
	if fedCache[id] ~= nil then return fedCache[id] end
	local ok, data = pcall(C_TooltipInfo and C_TooltipInfo.GetItemByID or function() end, id)
	if not (ok and data and data.lines) then return false end -- sin datos aún: no cachear
	local fedName = (SpellName(19705) or "well fed"):lower()
	local yes = false
	for _, l in ipairs(data.lines) do
		local t = l.leftText
		if t and not IsSecret(t) then
			t = t:lower()
			if t:find(fedName, 1, true) or t:find("well fed", 1, true) or t:find("bien alimentado", 1, true) then yes = true break end
		end
	end
	fedCache[id] = yes
	return yes
end

local function IdOf(v) return type(v) == "table" and (v.itemId or v.id) or v end

-- Recomendados por ClassCodex (Retail) para un tipo
local function Recommended(key)
	local CX = HUI.Codex
	if not (CX and CX.Section) then return {} end
	local ok, cons = pcall(CX.Section, CX, "consumables")
	local list = ok and type(cons) == "table" and cons[key]
	local out = {}
	for _, v in ipairs(type(list) == "table" and list or {}) do
		local id = IdOf(v)
		if type(id) == "number" then out[#out + 1] = id end
	end
	return out
end

-- Recorre las bolsas: { flask = {ids}, food = {ids}, rune = {ids}, oil = {ids} } + spells que dan
function RM:ScanBags()
	local found = { flask = {}, food = {}, rune = {}, oil = {} }
	local spells = { flask = {}, rune = {} }
	local seen = {}
	for bag = 0, (NUM_BAG_SLOTS or 4) do
		for slot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			local id = info and info.itemID
			if id and not seen[id] then
				seen[id] = true
				local name = info.hyperlink and info.hyperlink:match("%[(.-)%]") or ""
				local _, _, _, _, _, classID, sub = C_Item.GetItemInfoInstant(id)
				local kind
				if classID == 0 then
					if sub == 3 or Has(FLASK_WORDS, name) or (FOREVER and (sub == 2 or Has(ELIXIR_WORDS, name))) then
						kind = "flask"
					elseif Has(RUNE_WORDS, name) and not FOREVER then
						kind = "rune"
					elseif sub == 5 then
						if GivesWellFed(id) then kind = "food" end
					end
				end
				if not kind and Has(OIL_WORDS, name) then kind = "oil" end
				if kind then
					table.insert(found[kind], id)
					if spells[kind] and C_Item.GetItemSpell then
						local _, sid = C_Item.GetItemSpell(id)
						if sid then table.insert(spells[kind], sid) end
					end
				end
			end
		end
	end
	return found, spells
end

local function Pick(key, found)
	for _, id in ipairs(Recommended(key)) do
		if (C_Item.GetItemCount(id) or 0) > 0 then return id end
	end
	return found[1]
end

---------------------------------------------------------------------------
-- Qué falta → lista de { key, label, icon, kind = "item"|"spell"|"none", id, tip }
---------------------------------------------------------------------------
local function GroupClasses()
	local set = {}
	local _, me = UnitClass("player")
	if me then set[me] = "player" end
	local n = GetNumGroupMembers and GetNumGroupMembers() or 0
	local prefix = IsInRaid() and "raid" or "party"
	for i = 1, n do
		local u = prefix .. i
		if UnitExists(u) and not UnitIsUnit(u, "player") then
			local cls = HUI:UnitClassToken(u)
			if cls and not set[cls] then set[cls] = UnitName(u) or "?" end
		end
	end
	return set
end

local function ItemIcon(id) return C_Item.GetItemIconByID and C_Item.GetItemIconByID(id) or 134400 end

function RM:Missing()
	local out = {}
	local ids, names, fed = Auras()
	if not ids then return out end -- auras ilegibles ahora: sin avisos
	local found, spells = self:ScanBags()
	local maxLevel = UnitLevel("player") >= (GetMaxPlayerLevel and GetMaxPlayerLevel() or 999)

	if maxLevel and Opt("consumables", true) then
		-- Frasco / redoma (Forever: también elixires)
		local fl = Pick("flask", found.flask)
		if fl and not HasAny(ids, names, spells.flask, FOREVER and { "flask", "frasco", "elixir" } or FLASK_WORDS) then
			out[#out + 1] = { key = "flask", label = L["FRASCO"], icon = ItemIcon(fl), kind = "item", id = fl,
				tip = L["Sin frasco. Clic: usar "] .. (C_Item.GetItemNameByID and C_Item.GetItemNameByID(fl) or "") }
		end
		-- Comida
		if not fed then
			local food = Pick("food", found.food)
			if food or not FOREVER then
				out[#out + 1] = { key = "food", label = L["COMIDA"], icon = food and ItemIcon(food) or WELL_FED_ICON,
					kind = food and "item" or "none", id = food,
					tip = food and (L["Sin «bien alimentado». Clic: comer "] .. (C_Item.GetItemNameByID(food) or ""))
						or L["Sin «bien alimentado» y no llevas comida con bufo."] }
			end
		end
		-- Runa de aumento (Retail)
		local rune = not FOREVER and Pick("augmentRune", found.rune)
		if rune and not HasAny(ids, names, spells.rune, { "augment", "aumento" }) then
			out[#out + 1] = { key = "rune", label = L["RUNA"], icon = ItemIcon(rune), kind = "item", id = rune,
				tip = L["Sin runa de aumento. Clic: usar "] .. (C_Item.GetItemNameByID(rune) or "") }
		end
		-- Aceite / piedra en el arma
		local oil = Pick("weaponBuff", found.oil)
		local hasMain = GetWeaponEnchantInfo and GetWeaponEnchantInfo()
		if oil and not hasMain and GetInventoryItemID("player", 16) then
			out[#out + 1] = { key = "oil", label = L["ARMA"], icon = ItemIcon(oil), kind = "item", id = oil, slot = 16,
				tip = L["Arma sin aceite / piedra. Clic: aplicar "] .. (C_Item.GetItemNameByID(oil) or "") .. L[" a la mano principal"] }
		end
	end

	if Opt("raidBuffs", true) then
		local classes = GroupClasses()
		local _, me = UnitClass("player")
		for cls, b in pairs(RAID_BUFFS) do
			local who = classes[cls]
			if who and not HasAny(ids, names, b.any) then
				local name = SpellName(b.cast) or "?"
				local mine = cls == me and Known(b.cast)
				if who ~= "player" or mine then
					out[#out + 1] = { key = "buff" .. cls, label = b.label, icon = SpellIcon(b.cast),
						kind = mine and "spell" or "none", id = b.cast, spellName = name,
						tip = mine and (L["Falta "] .. name .. L[". Clic: lanzarlo"])
							or (L["Falta "] .. name .. L[" · tiene que darlo "] .. who) }
				end
			end
		end
	end
	return out
end

---------------------------------------------------------------------------
-- Botones
---------------------------------------------------------------------------
local function CreateButton(parent, i)
	local b = CreateFrame("Button", "Enso_Reminder" .. i, parent, "SecureActionButtonTemplate")
	b:SetSize(SIZE, SIZE)
	b:RegisterForClicks("AnyUp")
	b:SetAttribute("useOnKeyDown", false)
	HUI:CreateBackground(b, C.bgHi)
	HUI:CreateBorder(b, C.warn)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetPoint("TOPLEFT", 1, -1)
	b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(C.ink[1], C.ink[2], C.ink[3], 0.14)
	b.label = HUI:CreateText(b, 7, C.text, true)
	b.label:SetPoint("TOP", b, "BOTTOM", 0, -3)
	b:SetScript("OnEnter", function(self)
		if not self.e then return end
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(HUI:ShowCode("RM-1") .. " · " .. self.e.label, 1, 1, 1)
		GameTooltip:AddLine(self.e.tip, 0.8, 0.8, 0.8, true)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", GameTooltip_Hide)
	b:SetScript("PostClick", function() C_Timer.After(1, function() RM:Update() end) end)
	b:Hide()
	return b
end

local function ShouldShow()
	local mode = Opt("mode", "instance")
	if mode == "off" then return false end
	if RM.test then return true end
	if mode == "always" then return true end
	-- Solo mazmorras (también M+) y bandas: ni gestas, ni profundidades, ni
	-- mundo abierto; el aviso de listo tampoco lo saca fuera de ellas
	local inInst, t = IsInInstance()
	return inInst and (t == "party" or t == "raid") or false
end

function RM:Update()
	if InCombatLockdown() then self.pending = true return end
	self.pending = false
	local list = (ShouldShow() or not HUI.db.locked) and self:Missing() or {}
	if self.test and #list == 0 then
		list = { { key = "test", label = L["PRUEBA"], icon = WELL_FED_ICON, kind = "none", tip = L["Así se ve RM-1 cuando falta algo."] } }
	end
	local n = math.min(#list, MAX)
	for i, b in ipairs(self.buttons) do
		local e = list[i]
		if e and i <= MAX then
			b.e = e
			b.icon:SetTexture(e.icon)
			b.label:SetText(e.label)
			if HUI.FitText then HUI:FitText(b.label, SIZE + GAP - 2, 6) end
			if e.kind == "item" then
				b:SetAttribute("type1", "item")
				b:SetAttribute("item1", "item:" .. e.id)
				b:SetAttribute("target-slot1", e.slot)
			elseif e.kind == "spell" then
				b:SetAttribute("type1", "spell")
				b:SetAttribute("spell1", e.spellName or e.id)
				b:SetAttribute("target-slot1", nil)
			else
				b:SetAttribute("type1", nil)
			end
			b.icon:SetDesaturated(e.kind == "none")
			b:Show()
		else
			b.e = nil
			b:SetAttribute("type1", nil)
			b:Hide()
		end
	end
	local p = self.panel
	p:SetWidth(math.max(110, n * (SIZE + GAP) - GAP + 14))
	if n > 0 or not HUI.db.locked then
		p:SetAlpha(1)
		p:Show()
	else
		p:SetAlpha(0) -- al salir de combate el driver lo muestra un instante: que no se vea vacío
		p:Hide()
	end
end

function RM:OnLockChanged() self:Update() end

function RM:Enable()
	local p = HUI:CreatePanel("Enso_Reminders", UIParent, { code = "RM-1", title = "Ready", width = 140, height = SIZE + 42 })
	p:SetFrameStrata("MEDIUM")
	self.panel = p
	self.buttons = {}
	for i = 1, MAX do
		local b = CreateButton(p, i)
		b:SetPoint("TOPLEFT", p, "TOPLEFT", 7 + (i - 1) * (SIZE + GAP), -22)
		self.buttons[i] = b
	end
	HUI:MakeMovable(p, "reminders", { "TOP", "TOP", 0, -170 }, { mouseOnlyUnlocked = true, label = "RM-1  ·  READY" })
	RegisterStateDriver(p, "visibility", "[combat][petbattle] hide; show")
	p:Hide()

	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "GROUP_ROSTER_UPDATE", "UNIT_AURA",
		"BAG_UPDATE_DELAYED", "UNIT_INVENTORY_CHANGED", "PLAYER_REGEN_ENABLED", "READY_CHECK", "READY_CHECK_FINISHED",
		"PLAYER_LEVEL_UP", "SPELLS_CHANGED")
	ev:SetScript("OnEvent", function(_, event, unit)
		if (event == "UNIT_AURA" or event == "UNIT_INVENTORY_CHANGED") and unit ~= "player" then return end
		if event == "READY_CHECK" then
			RM.readyUntil = GetTime() + 30
		elseif event == "READY_CHECK_FINISHED" then
			RM.readyUntil = GetTime() + 5
			C_Timer.After(5.5, function() RM:Update() end)
		end
		if InCombatLockdown() then RM.pending = true return end
		-- Agrupar ráfagas (auras, bolsas); al salir de combate, después del driver de visibilidad
		if RM.queued then return end
		RM.queued = true
		C_Timer.After(event == "PLAYER_REGEN_ENABLED" and 0.3 or 0.5, function()
			RM.queued = false
			RM:Update()
		end)
	end)

	HUI:RegisterCommand("recordatorios", L["recordatorios: instancia | siempre | off | prueba"], function(arg)
		arg = (arg or ""):lower()
		HUI.db.reminders = HUI.db.reminders or {}
		if arg == "siempre" then HUI.db.reminders.mode = "always"
		elseif arg == "instancia" then HUI.db.reminders.mode = "instance"
		elseif arg == "off" then HUI.db.reminders.mode = "off"
		elseif arg == "prueba" then
			RM.test = not RM.test
			HUI:Print(L["RM-1: prueba "] .. (RM.test and L["activada (muestra lo que falta en cualquier sitio)"] or L["desactivada"]))
			RM:Update()
			return
		else
			HUI:Print(L["RM-1: modo actual "] .. Opt("mode", "instance") .. L[". Usa: instancia | siempre | off | prueba"])
			return
		end
		HUI:Print(L["RM-1: modo "] .. HUI.db.reminders.mode)
		RM:Update()
	end)
	self:Update()
end
