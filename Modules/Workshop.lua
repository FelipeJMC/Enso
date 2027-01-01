-- Enso · Taller: profesiones con una sola tecla (2026-12-31)
--
--   DESENCANTAR         cada pulsación desencanta una pieza y prepara la siguiente
--   MOLER Y PROSPECTAR  Retail: cada pulsación hace un montón entero
--   COLA                cada pulsación lanza la siguiente serie de recetas
--   AVISOS              tope de habilidad, concentración, conocimiento, reutilizaciones
--
-- El juego pide una pulsación real por hechizo: aquí nada se lanza solo ni se
-- compra nada. Un único botón seguro, «Enso_WorkshopNext», hace el siguiente
-- paso de la pestaña abierta; es hijo de UIParent y queda sin acción con la
-- ventana cerrada y en combate. Lógica en WorkshopCore.lua, ventana en
-- WorkshopUI.lua. Implementación propia de Enso.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local WK = ns.WorkCore

local WS = HUI:NewModule("Workshop")
ns.Workshop = WS

local DISENCHANT = 13262
local FOREVER = HUI.IS_FOREVER and true or false
local BINDING = "CLICK Enso_WorkshopNext:LeftButton"
WS.DISENCHANT, WS.BINDING = DISENCHANT, BINDING

WS.tab = "dis"
WS.skip = {}     -- piezas quitadas a mano (guid), hasta cerrar sesión
WS.skipMill = {} -- objetos quitados de moler (id)
WS.items, WS.out, WS.gains, WS.stacks = {}, {}, {}, {}

---------------------------------------------------------------------------
-- Datos guardados
---------------------------------------------------------------------------
local function DB()
	if type(HUI.db.workshop) ~= "table" then HUI.db.workshop = {} end
	return HUI.db.workshop
end
WS.DB = DB

-- De este personaje: { queue, salvage = { [receta] = { name, line, per, items } } }
local function Char()
	local c = HUI.char
	if type(c.workshop) ~= "table" then c.workshop = {} end
	c = c.workshop
	c.queue, c.salvage, c.told = c.queue or {}, c.salvage or {}, c.told or {}
	return c
end
WS.Char = Char

-- Lo que los demás personajes también ven: { class, cds, conc }
local function Shared()
	local db = DB()
	local realm, name = GetRealmName(), UnitName("player")
	db.chars = db.chars or {}
	db.chars[realm] = db.chars[realm] or {}
	local e = db.chars[realm][name] or { cds = {}, conc = {} }
	db.chars[realm][name] = e
	e.class = HUI:UnitClassToken("player")
	return e
end
WS.Shared = Shared

local function Plain(v)
	if issecretvalue and issecretvalue(v) then return nil end
	return v
end
local function Now() return GetServerTime and GetServerTime() or time() end
local function Known(id)
	return (IsPlayerSpell and IsPlayerSpell(id)) or (IsSpellKnown and IsSpellKnown(id)) or false
end
function WS:CanDisenchant() return Known(DISENCHANT) end

local function Bags()
	local list = { 0, 1, 2, 3, 4 }
	local reagent = Enum.BagIndex and Enum.BagIndex.ReagentBag
	if reagent and not FOREVER then list[#list + 1] = reagent end
	return list
end

-- Ventana donde usar un objeto lo vende, lo entrega o lo guarda
local function Risky()
	if WS.bankOpen or (HUI.Vendor and HUI.Vendor.open) then return true end
	for _, n in ipairs({ "MerchantFrame", "SendMailFrame", "TradeFrame", "AuctionHouseFrame", "AuctionFrame", "ScrappingMachineFrame",
		"ItemInteractionFrame", "GuildBankFrame" }) do
		local fr = _G[n]
		if fr and fr.IsShown and fr:IsShown() then return true end
	end
	return false
end

---------------------------------------------------------------------------
-- Piezas de las bolsas
---------------------------------------------------------------------------
local function Location(bag, slot)
	return ItemLocation and ItemLocation:CreateFromBagAndSlot(bag, slot)
end
local function Guid(bag, slot)
	local ok, g = pcall(function() return C_Item.GetItemGUID(Location(bag, slot)) end)
	return ok and g or nil
end
local function Level(bag, slot, link)
	local ok, lv = pcall(function() return C_Item.GetCurrentItemLevel(Location(bag, slot)) end)
	if ok and lv then return lv end
	local get = C_Item.GetDetailedItemLevelInfo or GetDetailedItemLevelInfo
	return get and link and get(link) or 0
end

-- ¿Podría servirte? En Forever, con los pesos de Mejoras; si no hay datos (o en
-- Retail), por nivel de objeto contra lo que llevas en esa ranura
function WS:Better(link, id, equipLoc, level)
	local UP = HUI.modules.Upgrades
	if FOREVER and UP and UP.Evaluate and not (HUI.db.upgrades and HUI.db.upgrades.enabled == false) then
		local ok, res, missing = pcall(function() return UP:Evaluate(link, UP:State()) end)
		if ok and not missing then
			return res ~= nil and (res.usable or res.levelOnly) and res.gain > 0 and res.gain >= UP:Cfg("minGain") or false
		end
	end
	if C_PlayerInfo and C_PlayerInfo.CanUseItem and C_PlayerInfo.CanUseItem(id) == false then return false end
	for _, inv in ipairs(ns.UpCore and ns.UpCore.SLOTS[equipLoc] or {}) do
		local worn = GetInventoryItemLink("player", inv)
		local get = C_Item.GetDetailedItemLevelInfo or GetDetailedItemLevelInfo
		if inv ~= 17 or worn then -- (mano izquierda vacía: con un arma a dos manos es lo normal)
			if not worn or (get and get(worn) or 0) < level then return true end
		end
	end
	return false
end

local NOT_GEAR = { [""] = true, INVTYPE_NON_EQUIP = true, INVTYPE_NON_EQUIP_IGNORE = true, INVTYPE_BODY = true, INVTYPE_TABARD = true, INVTYPE_BAG = true }

local function InSet(bag, slot)
	if not C_Container.GetContainerItemEquipmentSetInfo then return false end
	return C_Container.GetContainerItemEquipmentSetInfo(bag, slot) and true or false
end

function WS:ScanGear()
	local INV = HUI.modules.Inventory
	local items = {}
	for _, bag in ipairs(Bags()) do
		for slot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			local id = info and info.itemID
			if id and (info.quality or 0) >= 2 then
				local _, _, _, equipLoc, icon, classID = C_Item.GetItemInfoInstant(id)
				local guid = (classID == 2 or classID == 4) and not NOT_GEAR[equipLoc or ""] and Guid(bag, slot)
				if guid then
					local link = info.hyperlink
					local level = Level(bag, slot, link)
					items[#items + 1] = { guid = guid, id = id, bag = bag, slot = slot, link = link, icon = info.iconFileID or icon,
						name = info.itemName or (link and link:match("%[(.-)%]")) or "?", quality = info.quality, level = level,
						bound = info.isBound, locked = info.isLocked, set = InSet(bag, slot),
						protected = INV and INV:IsProtected(id), pinned = INV and INV:IsPinned(id),
						better = self:Better(link, id, equipLoc, level) }
				end
			end
		end
	end
	return items
end

-- Materiales de oficio y gemas en las bolsas: para saber qué se obtuvo
local function MatCounts()
	local t = {}
	for _, bag in ipairs(Bags()) do
		for slot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			local id = info and info.itemID
			local class = id and select(6, C_Item.GetItemInfoInstant(id))
			if class == 7 or class == 3 then t[id] = (t[id] or 0) + (info.stackCount or 1) end
		end
	end
	return t
end

---------------------------------------------------------------------------
-- Botón
---------------------------------------------------------------------------
function WS:IsOpen() return self.frame ~= nil and self.frame:IsShown() or false end

function WS:Disarm()
	if not self.button or InCombatLockdown() then return end
	self.button:SetAttribute("type", nil)
	self.armed = nil
end

-- Deja el botón apuntando a la primera pieza de la lista
function WS:Arm()
	-- (hold: a mitad de una pulsación no se arma nada, que saldría en esa misma)
	if not self.button or self.hold or InCombatLockdown() then return end
	local it = self:IsOpen() and self.tab == "dis" and self:CanDisenchant() and self.items[1]
	if not it then return self:Disarm() end
	local b = self.button
	b:SetAttribute("spell", DISENCHANT)
	b:SetAttribute("target-bag", it.bag)
	b:SetAttribute("target-slot", it.slot)
	b:SetAttribute("type", "spell")
	self.armed = it
end

function WS:Say(text) self.status = text self:Draw() end
function WS:Draw() if self.Paint and self:IsOpen() then self:Paint() end end

function WS:Busy()
	if self.casting then return true end
	if self.looting and GetTime() - self.looting < 3 then return true end
	return C_TradeSkillUI and C_TradeSkillUI.GetRemainingRecasts and (C_TradeSkillUI.GetRemainingRecasts() or 0) > 0 or false
end

-- Antes del clic seguro: aquí se decide si pasa algo. Fuera de combate se
-- pueden cambiar los atributos; dentro ya están vacíos.
function WS:PreClick()
	self.act = nil
	if InCombatLockdown() then return end
	self.hold = true
	if not self:IsOpen() then
		self:Disarm()
		return self:Open()
	end
	if Risky() then
		self:Disarm()
		return self:Say(L["Cierra antes el vendedor, el correo, la subasta o el banco."])
	end
	if self:Busy() or GetTime() - (self.clickAt or -1) < 0.3 then return self:Disarm() end
	if self.tab ~= "dis" then
		self:Disarm()
		self.act = self.tab
		return
	end
	-- la pieza tiene que seguir en su casilla
	local it = self.armed
	if not it or Guid(it.bag, it.slot) ~= it.guid then
		self:Disarm()
		return self:Refresh()
	end
	self.act = "dis"
	self.last, self.clickAt, self.status = it, GetTime(), nil
end

function WS:PostClick()
	local act = self.act
	self.act, self.hold = nil, nil
	if InCombatLockdown() then return end
	if act == "mill" then self:RunMill()
	elseif act == "queue" then self:RunQueue()
	elseif act ~= "dis" then
		self:Arm() -- pulsación sin efecto (en curso, recién abierta): lista para la próxima
	end
end

---------------------------------------------------------------------------
-- Recetas
---------------------------------------------------------------------------
-- Datos de una receta para la cola (nil = el juego aún no los tiene)
local function ReadRecipe(id)
	local T = C_TradeSkillUI
	local s = T.GetRecipeSchematic and T.GetRecipeSchematic(id, false)
	if not s then return end
	local BASIC = Enum.CraftingReagentType and Enum.CraftingReagentType.Basic or 1
	local PICK = Enum.TradeskillSlotDataType and Enum.TradeskillSlotDataType.ModifiedReagent or 2
	local r = { slots = {}, out = s.outputItemID, made = math.max(1, s.quantityMin or 1), per = math.max(1, s.quantityMax or 1) }
	for _, slot in ipairs(s.reagentSlotSchematics or {}) do
		if slot.reagentType == BASIC and slot.required ~= false and (slot.quantityRequired or 0) > 0 then
			local ids = {}
			for _, re in ipairs(slot.reagents or {}) do if re.itemID then ids[#ids + 1] = re.itemID end end
			if #ids > 0 then
				r.slots[#r.slots + 1] = { ids = ids, need = slot.quantityRequired, index = slot.dataSlotIndex, pick = slot.dataSlotType == PICK }
			end
		end
	end
	return r
end

-- Retail fabrica también con lo del banco; Forever, solo con lo de las bolsas
local function Have(id)
	if FOREVER then return C_Item.GetItemCount(id) or 0 end
	return C_Item.GetItemCount(id, true, false, true, true) or 0
end
WS.Have = Have

local function BaseLine()
	local T = C_TradeSkillUI
	if T.IsTradeSkillReady and not T.IsTradeSkillReady() then return end
	local info = T.GetBaseProfessionInfo and T.GetBaseProfessionInfo()
	return info and info.professionID
end
local function Foreign() -- la ventana de otro jugador, de la hermandad o de un PNJ
	local T = C_TradeSkillUI
	return (T.IsTradeSkillLinked and T.IsTradeSkillLinked()) or (T.IsTradeSkillGuild and T.IsTradeSkillGuild())
		or (T.IsNPCCrafting and T.IsNPCCrafting()) or false
end

-- Añade n veces la receta. → true, o false y el motivo
function WS:Enqueue(id, n)
	local T = C_TradeSkillUI
	local info = T.GetRecipeInfo(id)
	if not info or Foreign() then return false, L["Esa receta no se puede poner en la cola."] end
	if not info.learned then return false, L["Aún no conoces esa receta."] end
	if info.isSalvageRecipe then return false, L["Eso se hace en la pestaña MOLER Y PROSPECTAR."] end
	if info.isEnchantingRecipe or info.isRecraft or info.isDummyRecipe or info.isGatheringRecipe then
		return false, L["Lo que se hace sobre un objeto no va a la cola."]
	end
	local r = ReadRecipe(id)
	local line = BaseLine()
	if not (r and line) then return false, L["El juego aún no tiene los datos de esa receta. Prueba otra vez."] end
	WK.Add(Char().queue, { id = id, name = info.name, icon = info.icon, line = line, slots = r.slots, out = r.out, made = r.made }, n)
	self:Refresh()
	return true
end

-- Abre la profesión si hace falta. → true si ya está lista
function WS:NeedProfession(line)
	if BaseLine() == line and not Foreign() then return true end
	C_TradeSkillUI.OpenTradeSkill(line)
	self:Say(L["Profesión abierta. Pulsa otra vez para empezar."])
	return false
end

function WS:RunQueue()
	local q = Char().queue
	if #q == 0 then return self:Say(L["La cola está vacía."]) end
	for _, e in ipairs(q) do
		local n, reagents = WK.Possible(e, e.left, Have)
		if n > 0 then
			if not self:NeedProfession(e.line) then return end
			self.clickAt, self.status = GetTime(), nil
			C_TradeSkillUI.CraftRecipe(e.id, n, reagents)
			return self:Say(L["En marcha: %d × %s"]:format(n, e.name))
		end
	end
	self:Say(L["Faltan materiales para todo lo que queda en la cola."])
end

---------------------------------------------------------------------------
-- Moler y prospectar (Retail)
---------------------------------------------------------------------------
function WS:MillRecipe()
	local list = Char().salvage
	local r = list[DB().mill]
	if r then return r, DB().mill end
	local first
	for id in pairs(list) do if not first or id < first then first = id end end
	return list[first], first
end

function WS:ScanStacks()
	local recipe = self:MillRecipe()
	if not recipe then return {} end
	local INV, slots, items = HUI.modules.Inventory, {}, {}
	for _, id in ipairs(recipe.items) do items[id] = true end
	for _, bag in ipairs(Bags()) do
		for slot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			local id = info and info.itemID
			if id and items[id] then
				slots[#slots + 1] = { bag = bag, slot = slot, id = id, count = info.stackCount or 1, link = info.hyperlink, icon = info.iconFileID,
					name = info.itemName or (info.hyperlink and info.hyperlink:match("%[(.-)%]")) or "?", quality = info.quality,
					locked = info.isLocked, protected = INV and INV:IsProtected(id), pinned = INV and INV:IsPinned(id) }
			end
		end
	end
	return WK.Stacks(slots, { per = recipe.per, items = items }, self.skipMill)
end

function WS:RunMill()
	local recipe, id = self:MillRecipe()
	self.stacks = self:ScanStacks()
	local s = self.stacks[1]
	if not s then return self:Say(L["No hay montones suficientes en las bolsas."]) end
	if not self:NeedProfession(recipe.line) then return end
	self.clickAt = GetTime()
	C_TradeSkillUI.CraftSalvage(id, s.casts, Location(s.bag, s.slot))
	self:Say(L["En marcha: %d × %s"]:format(s.casts, s.name))
end

---------------------------------------------------------------------------
-- Con la profesión abierta: aprender qué se muele y las reutilizaciones
---------------------------------------------------------------------------
local LONG = 3600 -- una reutilización de menos de una hora no merece aviso

function WS:ReadCooldown(id)
	local get = C_TradeSkillUI.GetRecipeCooldown
	local info = get and C_TradeSkillUI.GetRecipeInfo(id)
	if not (info and info.learned) then return end
	local name = info.name
	local cd, _, charges, maxCharges = get(id)
	local cds = Shared().cds
	if (maxCharges or 0) > 0 and (charges or 0) > 0 then cd = nil end
	if cd and cd > LONG then
		cds[id] = { name = name, at = Now() + cd }
	elseif cds[id] and cds[id].at > Now() then
		cds[id].at = Now()
	end
end

function WS:LearnRecipes()
	local T = C_TradeSkillUI
	local line = BaseLine()
	if not line or Foreign() or self.learning or self.learned == line then return end
	local get = T.GetAllRecipeIDs or T.GetFilteredRecipeIDs
	local ids = get and get() or {}
	if #ids == 0 then return end
	self.learned, self.learning = line, true
	local salvage, i = Char().salvage, 0
	local function Batch()
		if BaseLine() ~= line then WS.learning, WS.learned = nil, nil return end
		for _ = 1, 150 do
			i = i + 1
			local id = ids[i]
			if not id then
				WS.learning = nil
				WS:Refresh()
				return
			end
			local info = T.GetRecipeInfo(id)
			if info and info.learned then
				if info.isSalvageRecipe and T.GetSalvagableItemIDs then
					local r = ReadRecipe(id)
					local items = T.GetSalvagableItemIDs(id) or {}
					if r and #items > 0 then salvage[id] = { name = info.name, icon = info.icon, line = line, per = r.per, items = items } end
				else
					WS:ReadCooldown(id)
				end
			end
		end
		C_Timer.After(0, Batch)
	end
	Batch()
end

---------------------------------------------------------------------------
-- Materiales de la cola
---------------------------------------------------------------------------
function WS:Materials()
	local q = Char().queue
	local byID = {}
	for _, e in ipairs(q) do byID[e.id] = e end
	return WK.Missing(WK.Need(q, function(id) return byID[id] end), Have)
end

-- Dónde hay de eso, fuera de tus bolsas: «Banco 20 · Pepe 5»
function WS:Where(ids)
	local ST = HUI.modules.Stock
	if not (ST and ST.Lookup) then return "" end
	local order, sum = {}, {}
	local function Add(label, n)
		if not sum[label] then order[#order + 1] = label end
		sum[label] = (sum[label] or 0) + n
	end
	for _, id in ipairs(ids) do
		for _, row in ipairs((ST:Lookup(id))) do
			if row.me then
				for _, p in ipairs(row.parts) do if p[1] ~= L["Bolsa"] then Add(p[1], p[2]) end end
			else
				Add(row.label, row.total)
			end
		end
	end
	for i, label in ipairs(order) do order[i] = label .. " " .. sum[label] end
	return table.concat(order, " · ")
end

-- Sacar del banco lo que falta (solo Forever: Retail fabrica con lo del banco)
local job
local function FreeSlot(used)
	for bag = 0, 4 do
		local _, family = C_Container.GetContainerNumFreeSlots(bag)
		if (family or 0) == 0 then
			for slot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
				if not used[bag .. ":" .. slot] and not C_Container.GetContainerItemInfo(bag, slot) then return bag, slot end
			end
		end
	end
end
local function StepBank()
	local j = job
	if not j then return end
	j.tries = j.tries + 1
	local m = j.moves[1]
	if not m or not WS.bankOpen or InCombatLockdown() or j.tries > 200 then
		job = nil
		if j.done > 0 then WS:Say(L["Sacado del banco."]) end
		return WS:Refresh()
	end
	local info = C_Container.GetContainerItemInfo(m.bag, m.slot)
	if CursorHasItem() or (info and info.isLocked) then return C_Timer.After(0.15, StepBank) end
	table.remove(j.moves, 1)
	if info and info.itemID == m.id and (info.stackCount or 1) >= m.count then
		local bag, slot = FreeSlot(j.used)
		if not bag then
			job = nil
			return WS:Say(L["No quedan casillas libres en las bolsas."])
		end
		j.used[bag .. ":" .. slot] = true
		if m.whole then C_Container.PickupContainerItem(m.bag, m.slot)
		else C_Container.SplitContainerItem(m.bag, m.slot, m.count) end
		C_Container.PickupContainerItem(bag, slot)
		j.done = j.done + 1
	end
	C_Timer.After(0.25, StepBank)
end

function WS:Withdraw()
	if job or not FOREVER then return end
	if not self.bankOpen then return self:Say(L["Abre el banco para sacar los materiales."]) end
	local slots = {}
	for _, bag in ipairs(HUI.BANK_BAGS and HUI.BANK_BAGS.char or {}) do
		for slot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			if info and info.itemID then
				slots[#slots + 1] = { bag = bag, slot = slot, id = info.itemID, count = info.stackCount or 1, locked = info.isLocked }
			end
		end
	end
	local moves = WK.Withdraw(self:Materials(), slots)
	if #moves == 0 then return self:Say(L["En el banco no hay nada de lo que falta."]) end
	job = { moves = moves, used = {}, tries = 0, done = 0 }
	StepBank()
end

-- Escribe el nombre en el buscador de la subasta. Nunca compra.
function WS:SearchAH(id)
	local name = C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
	if not name then return end
	local ah = AuctionHouseFrame
	local bar = ah and ah:IsShown() and ah.SearchBar
	local buy = AuctionHouseFrameDisplayMode and AuctionHouseFrameDisplayMode.Buy
	if bar and bar.SetSearchText and bar.StartSearch and ah.SetDisplayMode and buy then
		local UP = HUI.modules.Upgrades
		if FOREVER and UP and UP.UI and UP.UI.Hide then UP.UI.Hide() end
		ah:SetDisplayMode(buy)
		bar:SetSearchText(name)
		bar:StartSearch()
	else
		HUI:Print(L["Busca en la subasta: %s"]:format(name))
	end
end

---------------------------------------------------------------------------
-- Avisos
---------------------------------------------------------------------------
-- La línea de la última expansión de una profesión y si ya la tienes
local function TopLine(base)
	local T = C_TradeSkillUI
	if not (T and T.GetAllProfessionTradeSkillLines and T.GetProfessionInfoBySkillLineID) then return end
	local top, info
	for _, line in ipairs(T.GetAllProfessionTradeSkillLines() or {}) do
		if not top or line > top then
			local i = T.GetProfessionInfoBySkillLineID(line)
			if i and i.parentProfessionID == base then top, info = line, i end
		end
	end
	return top, info and (info.skillLevel or 0) > 0
end

function WS:ReadConcentration(base, name)
	local T = C_TradeSkillUI
	local line = TopLine(base)
	local cur = line and T.GetConcentrationCurrencyID and T.GetConcentrationCurrencyID(line)
	local info = cur and cur > 0 and C_CurrencyInfo.GetCurrencyInfo(cur)
	if not info or (Plain(info.maxQuantity) or 0) <= 0 then return end
	local cycle = info.rechargingCycleDurationMS or 0
	local c = { name = name, have = info.quantity, max = info.maxQuantity, at = Now(),
		rate = cycle > 0 and (info.rechargingAmountPerCycle or 0) * 1000 / cycle or 0 }
	Shared().conc[base] = c
	return c
end

local function KnowledgeLeft(line)
	local get = C_ProfSpecs and C_ProfSpecs.GetCurrencyInfoForSkillLine
	local info = get and get(line)
	return info and info.numAvailable or 0
end

-- { { kind, text, told = función que lo da por avisado }, ... } de este personaje
function WS:Notices()
	local out = {}
	local PR = HUI.modules.Professions
	local function Add(kind, key, text)
		out[#out + 1] = { kind = kind, key = key, text = text }
	end
	for _, p in ipairs(PR and PR.Scan and PR:Scan() or {}) do
		if FOREVER then
			local r = WK.NextRank(p.level, p.max, p.skillLine)
			if r then
				local text = L["%s está al tope (%d). Ve a tu entrenador para llegar a %d."]:format(p.name, p.max, r.max)
				if r.level and UnitLevel("player") < r.level then text = text .. " " .. L["Suele pedir nivel %d."]:format(r.level) end
				Add("cap", p.skillLine .. ":" .. p.max, text)
			end
		else
			local c = self:ReadConcentration(p.skillLine, p.name)
			if c and c.have >= c.max then
				Add("conc", "conc:" .. p.skillLine, L["%s: concentración llena (%d)."]:format(p.name, c.max))
			end
			local line, learned = TopLine(p.skillLine)
			local left = line and learned and KnowledgeLeft(line) or 0
			if left > 0 then Add("know", "know:" .. p.skillLine, L["%s: %d de conocimiento sin gastar."]:format(p.name, left)) end
			local w = learned and WK.Weekly(p.skillLine, C_QuestLog.IsQuestFlaggedCompleted)
			if w and w.count > 0 then
				local t = {}
				if w.quest then t[#t + 1] = L["misión"] end
				if w.treatise then t[#t + 1] = L["tratado"] end
				if w.treasure > 0 then t[#t + 1] = L["tesoros (%d)"]:format(w.treasure) end
				if w.samples then t[#t + 1] = L["muestras"] end
				Add("week", "week:" .. p.skillLine, L["%s, esta semana falta: %s."]:format(p.name, table.concat(t, ", ")))
			end
		end
	end
	return out
end

-- Al chat, sin repetir: los topes una vez, lo demás una vez al día
function WS:Tell()
	if DB().notify == false or InCombatLockdown() then return end
	local c, today = Char(), date("%Y-%m-%d")
	for _, n in ipairs(self:Notices()) do
		local mark = n.kind == "cap" and "once" or today
		if c.told[n.key] ~= mark then
			c.told[n.key] = mark
			HUI:Print(n.text)
		end
	end
	for _, r in ipairs(WK.Cooldowns(DB().chars or {}, Now())) do
		if r.ready and not r.cd.told then
			r.cd.told = true
			HUI:Print(L["Lista otra vez: %s (%s)"]:format(r.name, r.char))
		end
	end
end

---------------------------------------------------------------------------
-- Refrescar
---------------------------------------------------------------------------
function WS:Refresh()
	if not self:IsOpen() then return end
	if self.tab == "dis" then
		self.items, self.out = WK.List(self:ScanGear(), DB(), self.skip)
	elseif self.tab == "mill" then
		self.stacks = self:ScanStacks()
	end
	self:Arm()
	self:Draw()
end

function WS:SetTab(tab)
	if tab == "mill" and FOREVER then tab = "dis" end
	self.tab, self.status = tab, nil
	self:Refresh()
end

-- Bolsas cambiadas: sumar lo obtenido y preparar lo siguiente
function WS:BagsChanged()
	local now = MatCounts()
	if self.gainAt and GetTime() - self.gainAt < 8 then WK.Gains(self.counts or now, now, self.gains) end
	self.counts = now
	-- la pieza ya no está: se puede seguir
	if self.last and Guid(self.last.bag, self.last.slot) ~= self.last.guid then self.looting = nil end
	self:Refresh()
end

function WS:Skip(it)
	if it.guid then self.skip[it.guid] = true else self.skipMill[it.id] = true end
	self:Refresh()
end
function WS:ClearSkips()
	self.skip, self.skipMill = {}, {}
	self:Refresh()
end

function WS:Open(tab, keep) -- keep = vuelve tras un combate: lo obtenido sigue
	if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
	if not (self.Build and self.button) then return end -- módulo apagado
	if not self.frame then self:Build() end
	self.status = nil
	if not self:IsOpen() then
		self.casting, self.looting = nil, nil
		self.gains, self.counts = keep and self.gains or {}, MatCounts()
		self.frame:Show()
		HUI:Sound("open")
	end
	self:SetTab(tab or (self.tab == "dis" and not self:CanDisenchant() and "queue") or self.tab)
end

-- Botón de la barra de datos: abre; otra vez (en la misma pestaña), cierra
function WS:Toggle(tab)
	if self:IsOpen() and not InCombatLockdown() and (not tab or tab == self.tab) then return self.frame:Hide() end
	self:Open(tab)
end

---------------------------------------------------------------------------
-- Eventos
---------------------------------------------------------------------------
local CANT = {}
for _, n in ipairs({ "SPELL_FAILED_CANT_BE_DISENCHANTED", "SPELL_FAILED_CANT_BE_DISENCHANTED_SKILL", "ERR_CANT_BE_DISENCHANTED" }) do
	if _G[n] then CANT[_G[n]] = true end
end

function WS:OnError(msg)
	if type(msg) ~= "string" or not self.clickAt or GetTime() - self.clickAt > 5 or not self:IsOpen() then return end
	if self.tab == "dis" and self.last and CANT[msg] then
		self.skip[self.last.guid] = true
		self.status = L["%s no se puede desencantar: fuera de la lista."]:format(self.last.name)
		return self:Refresh()
	end
	self:Say(msg)
end

function WS:OnCast(event, id)
	id = Plain(id)
	if event == "UNIT_SPELLCAST_START" then
		self.casting = true
	elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
		if id == DISENCHANT then
			self.looting, self.gainAt, self.lootUntil = GetTime(), GetTime(), GetTime() + 4
		end
		if id and Char().salvage[id] then self.gainAt = GetTime() end
		if id and WK.Done(Char().queue, id) then self:Draw() end
		if id and BaseLine() then C_Timer.After(0.5, function() WS:ReadCooldown(id) end) end
	else
		self.casting = nil
		if self:IsOpen() then self:Draw() end
	end
end

local function OnEvent(_, event, a1, a2, a3)
	if event == "PLAYER_REGEN_DISABLED" then
		-- último momento para tocar el botón seguro
		WS:Disarm()
		if WS:IsOpen() then
			WS.reopen = true
			WS.frame:Hide()
		end
	elseif event == "PLAYER_REGEN_ENABLED" then
		if WS.reopen then
			WS.reopen = nil
			WS:Open(nil, true)
		end
	elseif event == "BAG_UPDATE_DELAYED" then
		if WS:IsOpen() then WS:BagsChanged() end
	elseif event == "ITEM_LOCK_CHANGED" or event == "BAG_UPDATE" then
		-- la casilla apuntada cambió: sin acción hasta rehacer la lista
		local it = WS.armed
		if it and Guid(it.bag, it.slot) ~= it.guid then WS:Disarm() end
	elseif event == "LOOT_OPENED" then
		if WS.lootUntil and GetTime() < WS.lootUntil then
			WS.lootUntil = nil
			for i = GetNumLootItems(), 1, -1 do LootSlot(i) end
		end
	elseif event == "UI_ERROR_MESSAGE" then
		WS:OnError(Plain(a2))
	elseif event == "BANKFRAME_OPENED" then
		WS.bankOpen = true
		WS:Refresh()
	elseif event == "BANKFRAME_CLOSED" then
		WS.bankOpen = nil
		WS:Refresh()
	elseif event == "TRADE_SKILL_SHOW" or event == "TRADE_SKILL_LIST_UPDATE" then
		if WS.HookProfession then WS:HookProfession() end
		C_Timer.After(0.5, function() WS:LearnRecipes() end)
	elseif event == "TRADE_SKILL_CLOSE" then
		WS.learned = nil
	elseif event == "SKILL_LINES_CHANGED" then
		if FOREVER then WS:Tell() end
	elseif event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
		if a1 == "Enso" and type(a2) == "string" and (a2:find("CraftSalvage") or a2:find("CraftRecipe")) then
			WS:Say(L["El juego no deja lanzarlo desde aquí. Usa el botón de la ventana de la profesión."])
		end
	elseif event:find("^UNIT_SPELLCAST") then
		WS:OnCast(event, a3)
	end
end
WS.OnEvent = OnEvent

function WS:BuildButton()
	local b = CreateFrame("Button", "Enso_WorkshopNext", UIParent, "SecureActionButtonTemplate")
	b:SetFrameStrata("DIALOG")
	b:RegisterForClicks("AnyUp")
	b:SetAttribute("useOnKeyDown", false)
	b:SetScript("PreClick", function() WS:PreClick() end)
	b:SetScript("PostClick", function() WS:PostClick() end)
	b:Hide()
	self.button = b
end

function WS:Enable()
	self:BuildButton()
	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "BAG_UPDATE", "BAG_UPDATE_DELAYED", "ITEM_LOCK_CHANGED", "LOOT_OPENED",
		"UI_ERROR_MESSAGE", "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_CLOSE",
		"SKILL_LINES_CHANGED", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN")
	for _, e in ipairs({ "START", "STOP", "SUCCEEDED", "FAILED", "INTERRUPTED" }) do ev:RegisterUnitEvent("UNIT_SPELLCAST_" .. e, "player") end
	ev:SetScript("OnEvent", OnEvent)
	self.events = ev
	C_Timer.After(12, function() WS:Tell() end)
	C_Timer.NewTicker(300, function() WS:Tell() end)
	HUI:RegisterCommand("taller", L["taller: desencantar en cadena, cola de recetas y avisos de profesiones"], function(arg)
		WS:Open(({ cola = "queue", queue = "queue", avisos = "notes", notices = "notes", moler = "mill", mill = "mill", desencantar = "dis", disenchant = "dis" })[arg])
	end)
end
