-- HardwareUI · CM-1 Campamento en un clic (solo WoW Forever)
--
--  ● CM-1 CAMP
--  [ico]  SIGUIENTE: HOGUERA EXPERTA
--         OBJETO  MANA WELL · LISTO          ← tu objeto de campamento (1 por hora)
--         BENEFICIOS  52 MIN                 ← "Camp Benefits"
--         KITS  B 3 · J 1 · E 0
--
-- El mismo botón (o su tecla) hace en cada pulsación el siguiente paso:
--   1. sin hoguera cerca  → coloca tu MEJOR kit de hoguera (experto > oficial > básico)
--   2. hoguera cerca      → coloca tu objeto de campamento si no está en reutilización
--   3. todo puesto        → /sit (sentarse 1 minuto da los beneficios)
-- Se coloca a tus pies ([@player]) sin retícula; se puede cambiar a cursor o
-- retícula con clic derecho. Arrastra un objeto encima para elegir cuál poner.
--
-- Datos (guías de Forever): kits 279981 / 279961 / 279974; "Campfire Nearby"
-- 1283391, "Camp Benefits" 1229741. Los objetos se reconocen por el hechizo que
-- lanzan (tabla FEATURES) o los eliges tú arrastrándolos.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

if not HUI.IS_FOREVER then return end

local CM = HUI:NewModule("Camp")

local SIZE = 40
local NEARBY, BENEFITS = 1283391, 1229741

-- Kits de hoguera, del mejor al peor: { itemID, hechizo, etiqueta, corta }
local KITS = {
	{ 279974, 1291341, L["HOGUERA EXPERTA"], "E", 3 },
	{ 279961, 1283400, L["HOGUERA DE OFICIAL"], "J", 2 },
	{ 279981, 1229737, L["HOGUERA BÁSICA"], "B", 1 },
}
local KIT_BY_ID, KIT_BY_SPELL = {}, {}
for _, k in ipairs(KITS) do KIT_BY_ID[k[1]] = k KIT_BY_SPELL[k[2]] = k end
-- Por si el ID del cliente no coincide con el de las guías: por el nombre
local KIT_WORDS = { "campfire", "hoguera", "fogata", "fuego de campamento" }
local TIER_WORDS = { { 3, { "expert", "experto", "experta" } }, { 2, { "journeyman", "oficial", "jornalero" } } }

-- Objetos de campamento por el hechizo que lanzan: { profesión, nivel }
local FEATURES = {
	[1229432] = { "LW", 1 },  -- Camp Tent
	[1230171] = { "BS", 1 },  -- Sharpening Wheel
	[1263041] = { "BS", 2 },  -- Anvil
	[1263073] = { "BS", 3 },  -- Master Forge
	[1230564] = { "AL", 1 },  -- Mana Well
	[1263078] = { "AL", 3 },  -- Alchemy Laboratory
	[1230161] = { "MI", 1 },  -- Lodestone
	[1229517] = { "SK", 1 },  -- Camp Chair
	[1230643] = { "EN", 1 },  -- Enchanted Lute
	[1263034] = { "EG", 2 },  -- Repair Bot
	[1229705] = { "HE", 1 },  -- Incense Candle
	[1229745] = { "FI", 1 },  -- Fish Bowl
	[1263425] = { "TA", 1 },  -- Faction Banner (las guías dan dos IDs)
	[1229504] = { "TA", 1 },
}
-- Nombres en inglés por si el hechizo no está en la tabla (cliente en inglés)
local FEATURE_NAMES = {
	["Camp Tent"] = 1, ["Sharpening Wheel"] = 1, ["Mana Well"] = 1, ["Lodestone"] = 1, ["Camp Chair"] = 1,
	["Enchanted Lute"] = 1, ["Reagent Bot"] = 1, ["First Aid Kit"] = 1, ["Fish Bowl"] = 1, ["Incense Candle"] = 1,
	["Faction Banner"] = 1, ["Fermenter"] = 2, ["Anvil"] = 2, ["Cookie's Feast"] = 2, ["Arcane Salvager"] = 2,
	["Repair Bot"] = 2, ["Toxin Study"] = 2, ["Fishing Rack"] = 2, ["Greenhouse"] = 2, ["Tanning Rack"] = 2,
	["Rock Garden"] = 2, ["Field Guide"] = 2, ["Spinning Wheel"] = 2, ["Alchemy Laboratory"] = 3,
	["Master Forge"] = 3, ["Iron Oven"] = 3, ["Arcane Forge"] = 3, ["Anarchist's Workbench"] = 3,
	["Plague Doctor's Laboratory"] = 3, ["Fishing Hut"] = 3, ["Seed Hybridizer"] = 3, ["Sewing Machine"] = 3,
	["Molten Foundry"] = 3, ["Trapper's Workbench"] = 3, ["Loom"] = 3,
}

local IsSecret = issecretvalue or function() return false end

local function DB()
	HUI.db.camp = HUI.db.camp or {}
	return HUI.db.camp
end

local function Aura(id)
	if not (C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID) then return end
	local ok, a = pcall(C_UnitAuras.GetPlayerAuraBySpellID, id)
	if ok then return a end
end

local function Count(id) return C_Item.GetItemCount(id) or 0 end

local function ItemName(id)
	return (C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)) or ("item:" .. id)
end

local function ItemIcon(id)
	return (C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)) or 134400
end

-- Segundos de reutilización que le quedan a un objeto (0 = listo)
local function Cooldown(id)
	local start, dur = C_Container.GetItemCooldown(id)
	if not start or IsSecret(start) or not dur or dur <= 1.5 then return 0 end
	return math.max(0, start + dur - GetTime())
end

local function Clock(s)
	s = math.floor(s)
	if s >= 60 then return string.format("%d:%02d", math.floor(s / 60), s % 60) end
	return s .. "s"
end

---------------------------------------------------------------------------
-- Inventario: kits y objetos de campamento en las bolsas
---------------------------------------------------------------------------
function CM:Scan()
	local feats, kits, seen = {}, {}, {}
	for bag = 0, 4 do
		for slot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			local id = info and info.itemID
			if id and not seen[id] then
				seen[id] = true
				local sname, sid = C_Item.GetItemSpell(id)
				local name = ItemName(id)
				local kit = KIT_BY_ID[id] or (sid and KIT_BY_SPELL[sid])
				local lname = name:lower()
				if not kit then
					for _, w in ipairs(KIT_WORDS) do
						if lname:find(w, 1, true) and not lname:find("receta", 1, true) and not lname:find("recipe", 1, true)
							and not lname:find("plan", 1, true) and not lname:find("blueprint", 1, true) then
							local tier = 1
							for _, t in ipairs(TIER_WORDS) do
								for _, tw in ipairs(t[2]) do if lname:find(tw, 1, true) then tier = math.max(tier, t[1]) end end
							end
							kit = { id, nil, name:upper(), tier == 3 and "E" or tier == 2 and "J" or "B", tier }
							break
						end
					end
				end
				if kit then
					kits[#kits + 1] = { id = id, tier = kit[5], label = kit[3], short = kit[4] }
				else
					local f = sid and FEATURES[sid]
					local tier = (f and f[2]) or (sname and FEATURE_NAMES[sname])
					if tier then feats[#feats + 1] = { id = id, tier = tier, name = name } end
				end
			end
		end
	end
	table.sort(feats, function(a, b)
		if a.tier ~= b.tier then return a.tier > b.tier end
		return a.name < b.name
	end)
	table.sort(kits, function(a, b) return a.tier > b.tier end)
	self.features, self.kits = feats, kits
end

-- { id, label } del kit a usar: el elegido a mano, o el mejor que se pueda usar
function CM:BestKit()
	local pick = DB().kit
	if pick and Count(pick) > 0 then return { id = pick, label = ItemName(pick):upper() } end
	local owned
	for _, k in ipairs(self.kits or {}) do
		if Count(k.id) > 0 then
			owned = owned or k
			-- El de oficial / experto pide nivel de Cocina: el primero que se pueda usar
			if C_Item.IsUsableItem(k.id) then return k end
		end
	end
	return owned
end

function CM:Feature()
	local pick = DB().feature
	if pick and Count(pick) > 0 then return pick end
	local f = self.features and self.features[1]
	return f and f.id
end

---------------------------------------------------------------------------
-- Siguiente paso → atributos del botón seguro (solo fuera de combate)
---------------------------------------------------------------------------
local function Target()
	local mode = DB().place or "player"
	if mode == "cursor" then return "[@cursor] " end
	if mode == "reticle" then return "" end
	return "[@player] "
end

function CM:NextStep()
	local near = Aura(NEARBY)
	if not near then
		local kit = self:BestKit()
		if not kit then
			return "nokit", nil, [[Interface\Icons\INV_Misc_QuestionMark]], L["SIN KITS DE HOGUERA"]
		end
		-- Las hogueras tienen su propia espera (5 min según las guías)
		local cd = Cooldown(kit.id)
		if cd > 0 then
			return "firecd", nil, ItemIcon(kit.id), L["HOGUERA EN ESPERA "] .. Clock(cd)
		end
		return "fire", "/use " .. Target() .. "item:" .. kit.id, ItemIcon(kit.id), kit.label
	end
	local feat = self:Feature()
	if feat and Cooldown(feat) == 0 then
		return "feature", "/use " .. Target() .. "item:" .. feat, ItemIcon(feat), ItemName(feat):upper()
	end
	return "sit", "/sit", [[Interface\Icons\Spell_Nature_Sleep]], L["SENTARSE (1 MIN = BENEFICIOS)"]
end

function CM:Refresh()
	local p = self.panel
	if not p then return end
	local step, macro, icon, label = self:NextStep()
	if InCombatLockdown() then
		self.pending = true
	elseif self.step ~= step or self.macro ~= macro then
		self.step, self.macro = step, macro
		local b = self.button
		b:SetAttribute("type1", macro and "macro" or nil)
		b:SetAttribute("macrotext1", macro)
	end
	self.button.icon:SetTexture(icon)
	self.button.icon:SetDesaturated(step == "nokit" or step == "firecd")
	if self.errorUntil and GetTime() < self.errorUntil then
		p.next:SetText(self.errorText)
		p.next:SetTextColor(unpack(C.accent))
	else
		p.next:SetText(L["SIGUIENTE: "] .. label)
		p.next:SetTextColor(unpack((step == "nokit" or step == "firecd") and C.warn or C.text))
	end
	self:RefreshText()
end

-- Textos con tiempo (cada segundo mientras se ve)
function CM:RefreshText()
	local p = self.panel
	local feat = self:Feature()
	if feat then
		local cd = Cooldown(feat)
		p.feat:SetText(L["OBJETO  "] .. ItemName(feat):upper() .. " · " ..
			(cd > 0 and ("|cffffb000" .. Clock(cd) .. "|r") or ("|cff3ddb59" .. L["LISTO"] .. "|r")))
	else
		p.feat:SetText(L["OBJETO  —  (arrastra uno al botón)"])
	end
	local a = Aura(BENEFITS)
	local exp = a and a.expirationTime
	if a and exp and not IsSecret(exp) and exp > 0 then
		local left = exp - GetTime()
		p.buff:SetText(L["BENEFICIOS  "] .. (left > 300 and "|cff3ddb59" or "|cffffb000") ..
			math.ceil(left / 60) .. " MIN|r")
	elseif a then
		p.buff:SetText(L["BENEFICIOS  "] .. "|cff3ddb59" .. L["ACTIVOS"] .. "|r")
	else
		p.buff:SetText(L["BENEFICIOS  "] .. "|cff8a8a87" .. L["NO"] .. "|r")
	end
	local by = { B = 0, J = 0, E = 0 }
	for _, k in ipairs(self.kits or {}) do by[k.short] = by[k.short] + Count(k.id) end
	local parts = {}
	for _, sh in ipairs({ "B", "J", "E" }) do
		local n = by[sh]
		parts[#parts + 1] = sh .. " " .. (n > 0 and n or ("|cff8a8a87" .. n .. "|r"))
	end
	p.kits:SetText(L["KITS  "] .. table.concat(parts, " · "))
	-- La espera de la hoguera va corriendo: el texto "EN ESPERA m:ss"
	if self.step == "firecd" and not InCombatLockdown() then
		local step, _, _, label = self:NextStep()
		if step ~= "firecd" then
			self:Refresh() -- terminó la espera: ya toca colocar la hoguera
		elseif not (self.errorUntil and GetTime() < self.errorUntil) then
			p.next:SetText(L["SIGUIENTE: "] .. label)
		end
	end
end

---------------------------------------------------------------------------
-- Menú (clic derecho) y arrastrar
---------------------------------------------------------------------------
local function SetFeature(id)
	DB().feature = id
	CM:Refresh()
end

function CM:OpenMenu(b)
	if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
	self:Scan()
	MenuUtil.CreateContextMenu(b, function(_, root)
		root:CreateTitle(L["CM-1 · OBJETO DE CAMPAMENTO"])
		root:CreateRadio(L["Automático (el de más nivel)"], function() return not DB().feature end,
			function() SetFeature(nil) end)
		for _, f in ipairs(self.features or {}) do
			root:CreateRadio(f.name, function() return DB().feature == f.id end, function() SetFeature(f.id) end)
		end
		root:CreateDivider()
		root:CreateTitle(L["KIT DE HOGUERA"])
		root:CreateRadio(L["Automático (el mejor que puedas usar)"], function() return not DB().kit end,
			function() DB().kit = nil CM:Refresh() end)
		for _, k in ipairs(self.kits or {}) do
			root:CreateRadio(ItemName(k.id), function() return DB().kit == k.id end,
				function() DB().kit = k.id CM:Refresh() end)
		end
		root:CreateDivider()
		root:CreateTitle(L["DÓNDE SE COLOCA"])
		for _, m in ipairs({ { "player", L["A tus pies (sin retícula)"] }, { "cursor", L["Donde está el ratón"] },
			{ "reticle", L["Con retícula (eliges el sitio)"] } }) do
			root:CreateRadio(m[2], function() return (DB().place or "player") == m[1] end,
				function() DB().place = m[1] CM.macro = nil CM:Refresh() end)
		end
		root:CreateDivider()
		root:CreateTitle(L["Arrastra al botón tu kit (sin hoguera) o tu objeto (con hoguera)"])
	end)
end

local function ShowTip(b)
	GameTooltip:SetOwner(b, "ANCHOR_TOP")
	GameTooltip:AddLine(HUI:ShowCode("CM-1") .. " · " .. L["CAMPAMENTO EN UN CLIC"], 1, 1, 1)
	GameTooltip:AddLine(L["1) hoguera  ·  2) tu objeto  ·  3) sentarse"], 0.8, 0.8, 0.8)
	GameTooltip:AddLine(L["Clic: siguiente paso · Clic derecho: opciones · Arrastra un objeto encima para elegirlo"],
		0.6, 0.6, 0.6, true)
	GameTooltip:AddLine(L["Tecla: HUB-1 > KEYBINDS > CAMPAMENTO"], 0.6, 0.6, 0.6)
	GameTooltip:Show()
end

---------------------------------------------------------------------------
-- Panel
---------------------------------------------------------------------------
function CM:Build()
	local p = HUI:CreatePanel("HardwareUI_Camp", UIParent, { code = "CM-1", title = "Camp", width = 250, height = SIZE + 32 })
	p:SetFrameStrata("LOW")
	self.panel = p

	local b = CreateFrame("Button", "HardwareUI_CampButton", p, "SecureActionButtonTemplate")
	b:SetSize(SIZE, SIZE)
	b:SetPoint("TOPLEFT", 7, -22)
	b:RegisterForClicks("AnyUp")
	b:SetAttribute("useOnKeyDown", false)
	HUI:CreateBackground(b, C.bgHi)
	HUI:CreateBorder(b)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetPoint("TOPLEFT", 1, -1)
	b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints(b.icon)
	hl:SetColorTexture(1, 1, 1, 0.15)
	b:HookScript("PreClick", function() HUI:Sound("click") end)
	b:HookScript("PostClick", function(self, button)
		if button == "RightButton" then CM:OpenMenu(self) return end
		CM.clickedAt, CM.clickedStep = GetTime(), CM.step
		if CM.step == "nokit" then
			HUI:Print(L["CM-1: no encuentro kits de hoguera en tus bolsas. Si tienes uno, arrástralo encima del botón."])
		elseif CM.step == "firecd" then
			HUI:Print(L["CM-1: la hoguera aún está en espera."])
		end
		-- ¿Salió la retícula? Entonces el juego no aceptó "a tus pies"
		C_Timer.After(0.15, function()
			if (CM.step == "fire" or CM.step == "feature") and SpellIsTargeting and SpellIsTargeting()
				and (DB().place or "player") == "player" and not CM.hintShown then
				CM.hintShown = true
				HUI:Print(L["CM-1: el juego pide elegir el sitio: haz clic en el suelo. (Clic derecho en CM-1 > Con retícula, para que sea siempre así)"])
			end
		end)
		-- El aura / la reutilización llegan con un poco de retraso
		C_Timer.After(0.5, function() CM:Refresh() end)
		C_Timer.After(3, function() CM:Refresh() end)
	end)
	-- Arrastrar: sin hoguera cerca = es tu kit; con hoguera = tu objeto
	local function Drop()
		local kind, id = GetCursorInfo()
		if kind ~= "item" or not id then return end
		ClearCursor()
		if not Aura(NEARBY) then
			DB().kit = id
			HUI:Print("CM-1: " .. ItemName(id) .. L[" será tu kit de hoguera."])
			CM:Refresh()
		else
			SetFeature(id)
			HUI:Print("CM-1: " .. ItemName(id) .. L[" será tu objeto de campamento."])
		end
	end
	b:SetScript("OnReceiveDrag", Drop)
	b:SetScript("OnEnter", ShowTip)
	b:SetScript("OnLeave", GameTooltip_Hide)
	self.button = b

	local x = SIZE + 14
	p.next = HUI:CreateText(p, 9, C.text, true)
	p.next:SetPoint("TOPLEFT", x, -22)
	p.next:SetWidth(250 - x - 8)
	p.next:SetJustifyH("LEFT")
	p.feat = HUI:CreateText(p, 8, C.dim, true)
	p.feat:SetPoint("TOPLEFT", x, -34)
	p.feat:SetWidth(250 - x - 8)
	p.feat:SetJustifyH("LEFT")
	p.buff = HUI:CreateText(p, 8, C.dim, true)
	p.buff:SetPoint("TOPLEFT", x, -45)
	p.kits = HUI:CreateText(p, 8, C.dim, true)
	p.kits:SetPoint("TOPLEFT", x, -56)

	-- En combate no se usa (y los atributos no se pueden cambiar)
	RegisterStateDriver(p, "visibility", "[combat][petbattle] hide; show")
	HUI:MakeMovable(p, "camp", { "BOTTOMLEFT", "BOTTOMLEFT", 380, 220 }, { label = "CM-1  ·  CAMP" })
end

function CM:Enable()
	self:Build()
	self:Scan()
	_G["BINDING_NAME_CLICK HardwareUI_CampButton:LeftButton"] = L["CAMPAMENTO: SIGUIENTE PASO"]

	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "BAG_UPDATE_DELAYED", "BAG_UPDATE_COOLDOWN", "PLAYER_REGEN_ENABLED",
		"PLAYER_ENTERING_WORLD", "SKILL_LINES_CHANGED")
	ev:RegisterUnitEvent("UNIT_AURA", "player")
	ev:RegisterEvent("UI_ERROR_MESSAGE")
	ev:SetScript("OnEvent", function(_, event, a1, a2)
		if event == "UI_ERROR_MESSAGE" then
			-- Error del juego en el segundo siguiente a pulsar: lo mostramos en CM-1
			if CM.clickedAt and GetTime() - CM.clickedAt < 1.5 then
				local msg = type(a2) == "string" and a2 or (type(a1) == "string" and a1) or nil
				if msg and not IsSecret(msg) then
					CM.errorText, CM.errorUntil = "! " .. msg:upper(), GetTime() + 5
					CM:Refresh()
				end
			end
			return
		end
		if event == "BAG_UPDATE_DELAYED" or event == "PLAYER_ENTERING_WORLD" then CM:Scan() end
		if event == "PLAYER_REGEN_ENABLED" then CM.pending = false end
		CM:Refresh()
	end)
	C_Timer.NewTicker(1, function() if CM.panel:IsVisible() then CM:RefreshText() end end)

	HUI:RegisterCommand("campamento", L["campamento: muestra / oculta CM-1 (campamento en un clic) · 'debug' = diagnóstico"], function(arg)
		local db = DB()
		if arg == "debug" then
			CM:Scan()
			HUI:Print("CM-1 · " .. L["kits en bolsas:"])
			for _, k in ipairs(CM.kits or {}) do
				local _, sid = C_Item.GetItemSpell(k.id)
				HUI:Print(string.format("  %s  id %d  x%d  %s  %s  cd %s", ItemName(k.id), k.id, Count(k.id),
					C_Item.IsUsableItem(k.id) and L["usable"] or L["NO usable"], "spell " .. tostring(sid), Clock(Cooldown(k.id))))
			end
			if #(CM.kits or {}) == 0 then HUI:Print("  —") end
			HUI:Print(L["objetos:"])
			for _, f in ipairs(CM.features or {}) do
				HUI:Print(string.format("  %s  id %d  T%d  cd %s", f.name, f.id, f.tier, Clock(Cooldown(f.id))))
			end
			HUI:Print(L["hoguera cerca: "] .. tostring(Aura(NEARBY) ~= nil) .. "  ·  " .. L["paso: "] .. tostring(CM.step)
				.. "  ·  macro: " .. tostring(CM.macro))
			return
		end
		db.hidden = not db.hidden
		if not InCombatLockdown() then
			if db.hidden then UnregisterStateDriver(CM.panel, "visibility") CM.panel:Hide()
			else RegisterStateDriver(CM.panel, "visibility", "[combat][petbattle] hide; show") end
		end
		HUI:Print("CM-1: " .. (db.hidden and L["oculto"] or L["visible"]))
	end)
	if DB().hidden then UnregisterStateDriver(self.panel, "visibility") self.panel:Hide() end
	self:Refresh()
end
