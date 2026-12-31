-- Enso · BG-1 Bolsa propia (todas las bolsas en una ventana)
--
--  ● BG-1 INVENTORY        [ buscar...          ] [CAT] [SORT] [×]
--  BAGS [mochila][b1][b2][b3][b4]  [comp.]                 [EQUIPAR 30]
--  NEW ─────────────────────────────────────────────
--  [ ][ ][ ]
--  EQUIPMENT ───────────────────────────────────────
--  [639][645][ ]...
--  CONSUMABLES · TRADE GOODS · QUEST · OTHER · JUNK · REAGENT BAG
--  [ 23 ]  ← casillas libres (soltar aquí)
--  FREE 23/120                                   83,968g
--
-- Los botones son los de Blizzard (ContainerFrameItemButtonTemplate): usar,
-- arrastrar, vender, enlazar y tooltips funcionan igual. Solo se crean FUERA
-- de combate (consejo habitual para esta plantilla); colocarlos sí se puede.
--
-- Las ventanas de bolsas de Blizzard siguen existiendo pero ocultas: nuestra
-- ventana se abre y se cierra cuando ellas lo hacen, así cualquier cosa del
-- juego que abra o cierre las bolsas (tecla B, vendedor, banco...) funciona.
--
-- Fila BAGS (antes en MN-1): las casillas de bolsa equipadas. Soltar una
-- bolsa encima la equipa o la cambia; arrastrar una la quita; pasar el ratón
-- o hacer clic resalta su contenido. Si en tus bolsas hay una más grande que
-- la más pequeña equipada (o tienes una casilla vacía), la casilla destino se
-- marca en rojo, la bolsa nueva lleva una flecha y EQUIPAR la cambia de un clic.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local INV = HUI:NewModule("Inventory")

local SIZE, GAP, PAD, HEAD_H, FOOT_H, SECT_H = 36, 4, 10, 30, 26, 18
local BAR_H, BSLOT = 36, 26 -- fila BAGS
local BACKPACK_ICON = "Interface\\Icons\\INV_Misc_Bag_08"
local IsSecret = issecretvalue or function() return false end

local hidden = CreateFrame("Frame")
hidden:Hide()

local function Opt(k, default)
	local db = HUI.db.inventory
	local v = db and db[k]
	if v == nil then return default end
	return v
end

local function Bags()
	local list = { 0, 1, 2, 3, 4 }
	local reagent = Enum.BagIndex and Enum.BagIndex.ReagentBag
	if reagent and not HUI.IS_FOREVER then list[#list + 1] = reagent end
	return list, reagent
end

---------------------------------------------------------------------------
-- Categorías
---------------------------------------------------------------------------
local CATS = {
	{ key = "new",     label = "NEW" },
	{ key = "equip",   label = "EQUIPMENT" },
	{ key = "ammo",    label = "AMMO" },
	{ key = "consume", label = "CONSUMABLES" },
	{ key = "trade",   label = "TRADE GOODS" },
	{ key = "quest",   label = "QUEST" },
	{ key = "other",   label = "OTHER" },
	{ key = "junk",    label = "JUNK" },
	{ key = "reagent", label = "REAGENT BAG" },
}

-- CATEGORÍAS v2 (2026-12-11):
--  · EQUIPMENT por lugar (armas, cabeza, pecho... anillos, abalorios)
--  · CONSUMABLES por tipo (pociones, comida y bebida, vendas, mejoras)
--  · una sección por cada profesión TUYA con sus materiales, recetas y
--    herramientas (herrería: barras; minería: menas y piedras...)
--  · RECIPES: recetas de profesiones que no tienes
--  · QUEST solo para objetos de misión de verdad (clase Misión, ligados a
--    la misión o que empiezan una): un material que una misión pide (tela,
--    menas...) se queda en su sitio
-- Dentro de cada sección: calidad, nivel de objeto (equipo) y mismo objeto
-- junto. Clic en una cabecera: plegar / desplegar.
local SLOT_OF = {
	INVTYPE_WEAPON = "weapon", INVTYPE_2HWEAPON = "weapon", INVTYPE_WEAPONMAINHAND = "weapon",
	INVTYPE_WEAPONOFFHAND = "weapon", INVTYPE_SHIELD = "weapon", INVTYPE_HOLDABLE = "weapon",
	INVTYPE_RANGED = "weapon", INVTYPE_RANGEDRIGHT = "weapon", INVTYPE_THROWN = "weapon", INVTYPE_RELIC = "weapon",
	INVTYPE_HEAD = "head", INVTYPE_NECK = "neck", INVTYPE_SHOULDER = "shoulder", INVTYPE_CLOAK = "back",
	INVTYPE_CHEST = "chest", INVTYPE_ROBE = "chest", INVTYPE_WRIST = "wrist", INVTYPE_HAND = "hands",
	INVTYPE_WAIST = "waist", INVTYPE_LEGS = "legs", INVTYPE_FEET = "feet", INVTYPE_FINGER = "finger",
	INVTYPE_TRINKET = "trinket",
}
local EQUIP_SUBS = {
	{ "weapon", L["ARMAS"] }, { "head", L["CABEZA"] }, { "neck", L["CUELLO"] }, { "shoulder", L["HOMBROS"] },
	{ "back", L["ESPALDA"] }, { "chest", L["PECHO"] }, { "wrist", L["MUÑECAS"] }, { "hands", L["MANOS"] },
	{ "waist", L["CINTURA"] }, { "legs", L["PIERNAS"] }, { "feet", L["PIES"] }, { "finger", L["ANILLOS"] },
	{ "trinket", L["ABALORIOS"] }, { "other", L["OTRO EQUIPO"] },
}
-- Consumibles por subclase: 1-3 pociones/elixires/frascos · 5 comida ·
-- 6 mejoras (piedras de afilar, aceites) · 7 vendas
local CONSUME_OF = { [1] = "potion", [2] = "potion", [3] = "potion", [5] = "food", [6] = "enhance", [7] = "bandage" }
local CONSUME_SUBS = {
	{ "potion", L["POCIONES"] }, { "food", L["COMIDA Y BEBIDA"] }, { "bandage", L["VENDAS"] },
	{ "enhance", L["MEJORAS"] }, { "other", L["OTROS"] },
}
-- Profesiones (línea de habilidad): 164 herrería · 165 peletería ·
-- 171 alquimia · 182 herboristería · 185 cocina · 186 minería · 197 sastrería
-- · 202 ingeniería · 333 encantamiento · 393 desuello · 755 joyería ·
-- 773 inscripción · 356 pesca · 129 primeros auxilios
-- Materiales (clase 7) por subclase → profesiones, en orden de preferencia
local TRADE_PROF = {
	[1] = { 202 }, [2] = { 202 }, [3] = { 202 }, [4] = { 755 }, [5] = { 197, 129 }, [6] = { 165, 393 },
	[7] = { 164, 186, 202, 755 }, [8] = { 185 }, [9] = { 182, 171, 773 }, [12] = { 333 }, [16] = { 773 },
}
-- Menas y piedras en bruto: primero minería (las barras, primero herrería)
local RAW_ORE = {
	[2770] = true, [2771] = true, [2772] = true, [2775] = true, [2776] = true, [3858] = true, [7911] = true,
	[10620] = true, [11370] = true, [2835] = true, [2836] = true, [2838] = true, [7912] = true, [12365] = true,
}
local ORE_FIRST = { 186, 164, 202, 755 }
-- Recetas (clase 9) por subclase → profesión
local RECIPE_PROF = { [1] = 165, [2] = 197, [3] = 202, [4] = 164, [5] = 185, [6] = 171, [7] = 129, [8] = 333,
	[9] = 356, [10] = 755, [11] = 773 }
-- Herramientas (Forever: se equipan como armas): martillo, pico, cuchillo
-- de desollar, llaves de ingeniero, varas de encantador
local TOOL_PROF = { [5956] = 164, [2901] = 186, [7005] = 393, [6219] = 202, [10498] = 202, [6218] = 333,
	[6339] = 333, [11130] = 333, [11145] = 333, [16207] = 333 }
-- Equipo de profesión de Retail (clase 19) por subclase
local PROFEQ_PROF = { [0] = 164, [1] = 165, [2] = 171, [3] = 182, [4] = 185, [5] = 186, [6] = 197, [7] = 202,
	[8] = 333, [9] = 356, [10] = 393, [11] = 755, [12] = 773 }

-- Profesiones del personaje: { [línea] = nombre } y la lista en orden
INV.profs, INV.profList = {}, {}
function INV:RefreshProfs()
	local PR = HUI.modules.Professions
	local ok, list = pcall(function() return PR and PR.Scan and PR:Scan() or {} end)
	wipe(self.profs)
	wipe(self.profList)
	for _, e in ipairs(ok and list or {}) do
		if e.skillLine and e.name and not self.profs[e.skillLine] then
			self.profs[e.skillLine] = e.name
			self.profList[#self.profList + 1] = { skill = e.skillLine, name = e.name }
		end
	end
end
local function Owned(list)
	for _, sk in ipairs(list or {}) do if INV.profs[sk] then return sk end end
end
local function ProfFor(itemID, classID, subID)
	local own = INV.profs
	if TOOL_PROF[itemID] and own[TOOL_PROF[itemID]] then return TOOL_PROF[itemID] end
	if classID == 7 then
		if subID == 7 and RAW_ORE[itemID] then return Owned(ORE_FIRST) end
		return Owned(TRADE_PROF[subID])
	elseif classID == 3 then
		return own[755] and 755 or nil
	elseif classID == 9 then
		local sk = RECIPE_PROF[subID]
		return sk and own[sk] and sk or nil
	elseif classID == 19 then
		local sk = PROFEQ_PROF[subID]
		return sk and own[sk] and sk or nil
	end
end

-- Lista ordenada de secciones (cambia con las profesiones del personaje).
-- group = sección madre (equipo, consumibles) con sus subsecciones
function INV:Sections()
	self:RefreshProfs()
	local out = { { key = "pin", label = L["FIJADOS"] }, { key = "new", label = L["RECIENTES"] } }
	for _, e in ipairs(EQUIP_SUBS) do
		out[#out + 1] = { key = "equip_" .. e[1], label = e[2], group = "equip", groupLabel = "EQUIPMENT" }
	end
	out[#out + 1] = { key = "ammo", label = "AMMO" }
	for _, e in ipairs(CONSUME_SUBS) do
		out[#out + 1] = { key = "consume_" .. e[1], label = e[2], group = "consume", groupLabel = "CONSUMABLES" }
	end
	for _, p in ipairs(self.profList) do
		-- mayúsculas también con tilde (HERRERÍA): á..ý (C3 A0-BF) → Á..Ý (C3 80-9F)
		local up = tostring(p.name):upper():gsub("\195([\160-\190])", function(c)
			return "\195" .. string.char(c:byte() - 32)
		end)
		out[#out + 1] = { key = "prof" .. p.skill, label = up }
	end
	out[#out + 1] = { key = "recipe", label = L["RECETAS"] }
	out[#out + 1] = { key = "trade", label = "TRADE GOODS" }
	out[#out + 1] = { key = "quest", label = "QUEST" }
	out[#out + 1] = { key = "other", label = "OTHER" }
	out[#out + 1] = { key = "junk", label = "JUNK" }
	out[#out + 1] = { key = "reagent", label = "REAGENT BAG" }
	return out
end

local function Categorize(bag, slot, info, reagentBag)
	if bag == reagentBag then return "reagent" end
	if C_NewItems and C_NewItems.IsNewItem(bag, slot) then return "new" end
	if info.quality == 0 then return "junk" end
	local _, _, _, equipLoc, _, classID, subID = C_Item.GetItemInfoInstant(info.itemID)
	-- Munición (Forever): flechas y balas, aparte del equipo
	if classID == 6 or equipLoc == "INVTYPE_AMMO" then return "ammo" end
	if classID == 12 then return "quest" end
	local q = C_Container.GetContainerItemQuestInfo(bag, slot)
	if q and q.questID then return "quest" end -- empieza una misión
	if q and q.isQuestItem then
		-- ligado a la misión (bindType 4) = de misión; si aún no hay datos,
		-- solo cuenta si no es material ni consumible
		local bind = select(14, C_Item.GetItemInfo(info.itemID))
		if bind == 4 or (bind == nil and classID ~= 7 and classID ~= 0) then return "quest" end
	end
	local prof = ProfFor(info.itemID, classID, subID)
	if prof then return "prof" .. prof end
	if classID == 2 or classID == 4 or (equipLoc and equipLoc ~= "" and equipLoc ~= "INVTYPE_NON_EQUIP_IGNORE"
		and equipLoc ~= "INVTYPE_BAG") then return "equip_" .. (SLOT_OF[equipLoc] or "other") end
	if classID == 0 then return "consume_" .. (CONSUME_OF[subID] or "other") end
	if classID == 9 then return "recipe" end
	if classID == 7 or classID == 5 or classID == 3 then return "trade" end
	return "other"
end

-- Orden dentro de una sección: calidad, nivel de objeto (equipo), mismo
-- objeto junto (montón más grande primero) y, si no, el orden de la bolsa
function INV.SortList(list, infoOf, withLevel)
	local key = {}
	for i, b in ipairs(list) do
		local info = infoOf[b] or {}
		local lvl = 0
		if withLevel and info.hyperlink then
			local ok, v = pcall(C_Item.GetDetailedItemLevelInfo, info.hyperlink)
			if ok and type(v) == "number" and not IsSecret(v) then lvl = v end
		end
		key[b] = { q = info.quality or 1, lvl = lvl, id = info.itemID or 0, n = info.stackCount or 1, i = i }
	end
	table.sort(list, function(a, b)
		local A, B = key[a], key[b]
		if A.q ~= B.q then return A.q > B.q end
		if A.lvl ~= B.lvl then return A.lvl > B.lvl end
		if A.id ~= B.id then return A.id < B.id end
		if A.n ~= B.n then return A.n > B.n end
		return A.i < B.i
	end)
	return list
end

-- Dibuja las secciones. api = { Header(text, key), Sub(text), Grid(list),
-- collapsed = tabla o nil }. Las de un mismo grupo van bajo una cabecera
-- madre; con una sola subsección llena, sin subcabecera
function INV.RenderSections(order, sections, infoOf, api)
	local col = api.collapsed or {}
	local i = 1
	while i <= #order do
		local c = order[i]
		if c.group then
			local subs, n, j = {}, 0, i
			while j <= #order and order[j].group == c.group do
				local l = sections[order[j].key]
				if l and #l > 0 then subs[#subs + 1] = order[j] n = n + #l end
				j = j + 1
			end
			if n > 0 then
				api.Header(string.format("%s  ·  %d", c.groupLabel, n), c.group)
				if not col[c.group] then
					local lvl = c.group == "equip"
					for _, sub in ipairs(subs) do
						local l = sections[sub.key]
						if #subs > 1 then api.Sub(string.format("%s  ·  %d", sub.label, #l)) end
						api.Grid(INV.SortList(l, infoOf, lvl))
					end
				end
			end
			i = j
		else
			local l = sections[c.key]
			if c.key ~= "reagent" and l and #l > 0 then
				api.Header(string.format("%s  ·  %d", c.label, #l), c.key)
				if not col[c.key] then api.Grid(INV.SortList(l, infoOf)) end
			elseif c.key == "reagent" and api.Reagent then
				api.Reagent(c, l)
			end
			i = i + 1
		end
	end
end

---------------------------------------------------------------------------
-- Teclas de texto (cabecera, pie, PERSONALIZAR; también las usa BK-1)
---------------------------------------------------------------------------
---------------------------------------------------------------------------
-- Construcción
---------------------------------------------------------------------------
local function HeaderKey(parent, w, text, tip, onClick)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(w, 18)
	b.bg = HUI:CreateBackground(b, C.bgHi)
	HUI:CreateBorder(b)
	b.text = HUI:CreateText(b, 8, C.text, true)
	b.text:SetPoint("CENTER")
	b.text:SetText(text)
	b:SetScript("OnClick", function(self, ...) HUI:Sound("click") onClick(self, ...) end)
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(tip, 1, 1, 1)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", GameTooltip_Hide)
	return b
end

INV.HeaderKey = HeaderKey

---------------------------------------------------------------------------
-- Fila BAGS: casillas de bolsa equipadas (antes en MN-1)
---------------------------------------------------------------------------
-- Casilla de inventario de una bolsa (1-4, componentes); la mochila no tiene
local function InvSlot(bag)
	if not bag or bag <= 0 then return nil end
	local fn = (C_Container and C_Container.ContainerIDToInventoryID) or ContainerIDToInventoryID
	if not fn then return nil end
	local ok, id = pcall(fn, bag)
	if ok then return id end
end

-- Casillas de una bolsa que está DENTRO de tus bolsas: el juego solo lo dice
-- en el tooltip ("30 Slot Bag"). Se lee una vez por objeto y se guarda.
local slotCache, scanTip, slotsPat = {}, nil, nil
local function SlotsPattern()
	local s = CONTAINER_SLOTS or "%d Slot %s"
	s = s:gsub("%%%d%$", "%%")                      -- "%1$d" -> "%d"
	s = s:gsub("([%^%$%(%)%.%[%]%*%+%-%?])", "%%%1") -- escapar lo demás
	s = s:gsub("%%d", "(%%d+)")
	s = s:gsub("%%s", ".+")
	return "^" .. s
end

local function BagItemSlots(bag, slot, itemID)
	if slotCache[itemID] then return slotCache[itemID] end
	if not scanTip then
		scanTip = CreateFrame("GameTooltip", "Enso_BagScanTip", nil, "GameTooltipTemplate")
		slotsPat = SlotsPattern()
	end
	scanTip:SetOwner(WorldFrame, "ANCHOR_NONE")
	scanTip:ClearLines()
	local n
	if pcall(scanTip.SetBagItem, scanTip, bag, slot) then
		for i = 2, math.min(scanTip:NumLines() or 0, 8) do
			local fs = _G["Enso_BagScanTipTextLeft" .. i]
			local t = fs and fs:GetText()
			if t and not IsSecret(t) then
				local m = t:match(slotsPat)
				if m then n = tonumber(m) break end
			end
		end
	end
	scanTip:Hide()
	if n then slotCache[itemID] = n end
	return n
end

-- ¿Hay en tus bolsas una bolsa mejor que la que tienes equipada?
--  · bolsas normales: contra la casilla vacía o la bolsa normal más pequeña
--    (las de profesión equipadas no se tocan)
--  · bolsa de componentes (retail): contra la casilla de componentes
function INV:FindUpgrades(bags, reagentBag)
	local up = {}
	local tBag, tSize
	for bag = 1, (NUM_BAG_SLOTS or 4) do
		local inv = InvSlot(bag)
		if inv then
			local id = GetInventoryItemID("player", inv)
			local size
			if not id then
				size = 0
			elseif select(7, C_Item.GetItemInfoInstant(id)) == 0 then
				size = C_Container.GetContainerNumSlots(bag) or 0
			end
			if size and (not tSize or size < tSize) then tBag, tSize = bag, size end
		end
	end
	local rSize
	if reagentBag and not HUI.IS_FOREVER and InvSlot(reagentBag) then
		rSize = C_Container.GetContainerNumSlots(reagentBag) or 0
	end
	for _, bag in ipairs(bags) do
		for slot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			local id = info and info.itemID
			if id then
				local _, _, _, _, _, classID, subID = C_Item.GetItemInfoInstant(id)
				if classID == 1 then
					local target, size
					if subID == 0 then
						target, size = tBag, tSize
					elseif subID == 11 and rSize then
						target, size = reagentBag, rSize
					end
					-- (si está DENTRO de la bolsa destino, SwapInto la saca antes)
					if target then
						local n = BagItemSlots(bag, slot, id)
						if n and n > size and (not up[target] or n > up[target].slots) then
							up[target] = { bag = bag, slot = slot, slots = n, from = size, link = info.hyperlink }
						end
					end
				end
			end
		end
	end
	self.upgrades = up
	for _, list in pairs(self.buttons) do
		for _, b in pairs(list) do if b.huiUp then b.huiUp:Hide() end end
	end
	for _, u in pairs(up) do
		local b = self.buttons[u.bag] and self.buttons[u.bag][u.slot]
		if b and b.huiUp then b.huiUp:Show() end
	end
end

-- Hueco libre en una bolsa normal (familia 0) que no sea `except`
local function FreeSlotOutside(except)
	for _, bag in ipairs((Bags())) do
		if bag ~= except and bag ~= select(2, Bags()) then
			local free, family = C_Container.GetContainerNumFreeSlots(bag)
			if (free or 0) > 0 and (family or 0) == 0 then
				for slot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
					if not C_Container.GetContainerItemInfo(bag, slot) then return bag, slot end
				end
			end
		end
	end
end

-- Pone la bolsa de (srcBag, srcSlot) en la casilla de bolsa `target`.
-- El juego no deja meter una bolsa en la casilla de la bolsa que la contiene:
-- en ese caso primero se mueve a un hueco de otra bolsa, se espera a que el
-- servidor lo confirme y luego se hace el cambio.
function INV:SwapInto(target, srcBag, srcSlot, label)
	local inv = InvSlot(target)
	if not inv then return end
	if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
	local function Put(bag, slot)
		ClearCursor()
		C_Container.PickupContainerItem(bag, slot)
		PutItemInBag(inv)
		if label then HUI:Print(L["Cambiando bolsa: "] .. label) end
	end
	if srcBag ~= target then return Put(srcBag, srcSlot) end

	local fb, fs = FreeSlotOutside(target)
	if not fb then return HUI:Print(L["No hay hueco fuera de esa bolsa para sacar la nueva antes del cambio."]) end
	local info = C_Container.GetContainerItemInfo(srcBag, srcSlot)
	local itemID = info and info.itemID
	ClearCursor()
	C_Container.PickupContainerItem(srcBag, srcSlot)
	C_Container.PickupContainerItem(fb, fs)
	local tries = 0
	C_Timer.NewTicker(0.1, function(t)
		tries = tries + 1
		local moved = C_Container.GetContainerItemInfo(fb, fs)
		if moved and moved.itemID == itemID and not moved.isLocked then
			t:Cancel()
			Put(fb, fs)
		elseif tries >= 30 then
			t:Cancel()
			HUI:Print(L["No se pudo mover la bolsa; inténtalo otra vez."])
		end
	end, 30)
end

function INV:EquipBag(target)
	local u = target and self.upgrades and self.upgrades[target]
	if not u then return end
	self:SwapInto(target, u.bag, u.slot, (u.link or "") .. string.format(" (%d → %d)", u.from, u.slots))
end

-- Soltar lo que lleva el cursor en una casilla de bolsa
local function DropOnSlot(bag)
	local kind, itemID = GetCursorInfo()
	if kind ~= "item" then return false end
	if bag == 0 then
		PutItemInBackpack()
		return true
	end
	-- ¿Viene de dentro de esa misma bolsa? (el objeto cogido queda bloqueado)
	for slot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
		local info = C_Container.GetContainerItemInfo(bag, slot)
		if info and info.isLocked and info.itemID == itemID then
			ClearCursor()
			INV:SwapInto(bag, bag, slot, info.hyperlink)
			return true
		end
	end
	local inv = InvSlot(bag)
	if inv then PutItemInBag(inv) end
	return true
end

-- Resaltar el contenido de la bolsa bajo el ratón (o la fijada con clic)
function INV:ApplyHighlight()
	local hb = self.hoverBag or self.pinned
	for bag, list in pairs(self.buttons or {}) do
		for _, b in pairs(list) do b:SetAlpha((hb == nil or bag == hb) and 1 or 0.2) end
	end
	for _, s in ipairs(self.bagSlots or {}) do
		local col = (self.upgrades and self.upgrades[s.bag] and C.accent) or (self.pinned == s.bag and C.text) or C.border
		for _, l in ipairs(s.huiBorder or {}) do l:SetVertexColor(unpack(col)) end
		s.up:SetShown(self.upgrades and self.upgrades[s.bag] and true or false)
	end
	if self.ApplyModeVisuals then self:ApplyModeVisuals() end
end

local function SlotTooltip(s)
	local bag, inv = s.bag, InvSlot(s.bag)
	local reagent = select(2, Bags())
	GameTooltip:SetOwner(s, "ANCHOR_TOP")
	local equipped = inv and GetInventoryItemID("player", inv)
	if bag == 0 then
		GameTooltip:AddLine(L["Mochila"], 1, 1, 1)
	elseif equipped then
		GameTooltip:SetInventoryItem("player", inv)
	else
		GameTooltip:AddLine(bag == reagent and L["Casilla de bolsa de componentes vacía"] or L["Casilla de bolsa vacía"], 1, 1, 1)
	end
	if (s.total or 0) > 0 then
		GameTooltip:AddLine(string.format(L["Casillas: %d / %d usadas"], s.used or 0, s.total), 0.8, 0.8, 0.8)
	end
	local u = INV.upgrades and INV.upgrades[bag]
	if u then
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine(L["Mejor bolsa en tu inventario: "] .. (u.link or "?") .. " (" .. u.slots .. ")", C.accent[1], C.accent[2], C.accent[3])
		GameTooltip:AddLine(L["Clic derecho: equiparla aquí"], 0.8, 0.8, 0.8)
	end
	GameTooltip:AddLine(" ")
	if bag ~= 0 then GameTooltip:AddLine(L["Suelta una bolsa aquí para equiparla o cambiarla"], 0.6, 0.6, 0.6) end
	GameTooltip:AddLine(equipped and L["Arrastrar: quitarla · clic: resaltar su contenido"] or L["Clic: resaltar su contenido"], 0.6, 0.6, 0.6)
	GameTooltip:Show()
end

function INV:BagSlot(parent, bag)
	local s = CreateFrame("Button", nil, parent)
	s:SetSize(BSLOT, BSLOT)
	s.bag = bag
	HUI:CreateBackground(s, C.bgHi)
	HUI:CreateBorder(s)
	s.icon = s:CreateTexture(nil, "ARTWORK")
	s.icon:SetPoint("TOPLEFT", 2, -2)
	s.icon:SetPoint("BOTTOMRIGHT", -2, 2)
	s.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	s.plus = HUI:CreateText(s, 12, C.dim, true)
	s.plus:SetPoint("CENTER")
	s.plus:SetText("+")
	s.count = s:CreateFontString(nil, "OVERLAY")
	s.count:SetFont(M.fontBold, HUI:FS(9), "OUTLINE")
	s.count:SetPoint("BOTTOMRIGHT", -1, 2)
	-- Barra de ocupación bajo la casilla
	s.fill = s:CreateTexture(nil, "OVERLAY")
	s.fill:SetTexture(M.white)
	s.fill:SetHeight(2)
	s.fill:SetPoint("TOPLEFT", s, "BOTTOMLEFT", 0, -2)
	local hl = s:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(C.ink[1], C.ink[2], C.ink[3], 0.14)
	-- Destino de una bolsa mejor (además del borde, por si el tema no dibuja bordes)
	s.up = HUI:CreateIcon(s, "chevron_up", 10, C.accent, "OVERLAY")
	s.up:SetPoint("TOPLEFT", 1, -1)
	s.up:Hide()

	s:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	s:RegisterForDrag("LeftButton")
	s:SetScript("OnClick", function(self, button)
		if DropOnSlot(self.bag) then return end
		if button == "RightButton" then
			if INV.upgrades and INV.upgrades[self.bag] then INV:EquipBag(self.bag) end
			return
		end
		HUI:Sound("click")
		INV.pinned = (INV.pinned ~= self.bag) and self.bag or nil
		INV:ApplyHighlight()
	end)
	s:SetScript("OnReceiveDrag", function(self) DropOnSlot(self.bag) end)
	s:SetScript("OnDragStart", function(self)
		local inv = InvSlot(self.bag)
		if inv and GetInventoryItemID("player", inv) then PickupBagFromSlot(inv) end
	end)
	s:SetScript("OnEnter", function(self)
		INV.hoverBag = self.bag
		INV:ApplyHighlight()
		SlotTooltip(self)
	end)
	s:SetScript("OnLeave", function()
		INV.hoverBag = nil
		INV:ApplyHighlight()
		GameTooltip_Hide()
	end)
	return s
end

function INV:BuildBagBar(f)
	-- (2026-12-22) en el pie, primera fila: las casillas de bolsa y EQUIPAR
	local bar = CreateFrame("Frame", nil, f)
	bar:SetPoint("BOTTOMLEFT", PAD, 30)
	bar:SetPoint("BOTTOMRIGHT", -PAD, 30)
	bar:SetHeight(BSLOT + 2)
	self.bagBar = bar

	self.bagSlots = {}
	local x = 0
	local bags, reagent = Bags()
	for _, bag in ipairs(bags) do
		if bag == reagent or bag == 1 then x = x + 6 end -- la mochila y la de componentes, aparte
		local s = self:BagSlot(bar, bag)
		s:SetPoint("LEFT", bar, "LEFT", x, 0)
		x = x + BSLOT + 4
		self.bagSlots[#self.bagSlots + 1] = s
	end

	local key = INV.HeaderKey(bar, 84, L["EQUIPAR"], "", function() INV:EquipBag(INV.upTarget) end)
	key:SetPoint("LEFT", bar, "LEFT", x + 8, 0)
	key.text:SetTextColor(unpack(C.accent))
	key:SetScript("OnEnter", function(self)
		local u = INV.upgrades and INV.upgrades[INV.upTarget]
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(L["Equipar la bolsa más grande"], 1, 1, 1)
		if u then
			GameTooltip:AddLine(u.link or "?")
			GameTooltip:AddLine(u.from > 0 and string.format(L["%d casillas · reemplaza una de %d"], u.slots, u.from)
				or string.format(L["%d casillas · en una casilla vacía"], u.slots), 0.8, 0.8, 0.8)
		end
		GameTooltip:Show()
	end)
	key:Hide()
	self.upKey = key
end

function INV:UpdateBagBar(usedBy, totals)
	if not self.bagSlots then return end
	for _, s in ipairs(self.bagSlots) do
		local bag = s.bag
		local total, used = totals[bag] or 0, usedBy[bag] or 0
		local tex
		if bag == 0 then
			tex = BACKPACK_ICON
		else
			local inv = InvSlot(bag)
			tex = inv and GetInventoryItemTexture("player", inv)
		end
		s.icon:SetTexture(tex)
		s.icon:SetShown(tex ~= nil)
		s.plus:SetShown(tex == nil)
		s.count:SetText(total > 0 and total or "")
		s.used, s.total = used, total
		local pct = total > 0 and used / total or 0
		s.fill:SetWidth(math.max(0.01, BSLOT * pct))
		s.fill:SetShown(total > 0 and used > 0)
		s.fill:SetVertexColor(unpack(pct >= 0.9 and C.accent or C.dim))
	end
	local target
	for _, s in ipairs(self.bagSlots) do
		if self.upgrades and self.upgrades[s.bag] then target = s.bag break end
	end
	self.upTarget = target
	if target then
		self.upKey.text:SetText(L["EQUIPAR"] .. " " .. self.upgrades[target].slots)
		self.upKey:Show()
	else
		self.upKey:Hide()
	end
end

---------------------------------------------------------------------------
-- BG-1 v2 (2026-12-22): barra lateral de categorías, vistas COMPACTA /
-- CUADRÍCULA / LISTA, objetos FIJADOS, PROTEGIDOS y marcados como BASURA,
-- ACCIONES RÁPIDAS, panel PERSONALIZAR y pie con bolsas, monedas y basura.
--
-- Fijar, proteger y marcar no tocan el botón de Blizzard: un botón NUESTRO
-- (normal) se pone encima de la casilla bajo el ratón, solo fuera de combate,
-- y se queda con el clic. Las acciones rápidas usan un botón SEGURO propio
-- (tipo hechizo con target-bag / target-slot), también fuera de combate.
---------------------------------------------------------------------------
local SIDE_W, ROW_H, HEAD2, FOOT2, BLOCK_GAP, LBL_H = 150, 24, 40, 62, 14, 16
local MIN_ROUND = M.path .. [[Textures\round_s_fill.tga]]
local LOCK_COL = { 1, 0.83, 0.42, 1 }

local function TopOf(key)
	if key:sub(1, 6) == "equip_" then return "equip" end
	if key:sub(1, 8) == "consume_" then return "consume" end
	if key:sub(1, 4) == "prof" or key == "recipe" then return "prof" end
	return key
end
INV.TopOf = TopOf

local TOPS = {
	{ key = "pin", label = L["FIJADOS"], icon = "map_pin", fixed = true },
	{ key = "new", label = L["RECIENTES"], icon = "clock", fixed = true },
	{ key = "equip", label = L["EQUIPO"], icon = "shield" },
	{ key = "ammo", label = L["MUNICIÓN"], icon = "chevron_up" },
	{ key = "consume", label = L["CONSUMIBLES"], icon = "heart_pulse" },
	{ key = "prof", label = L["PROFESIONES"], icon = "hammer" },
	{ key = "trade", label = L["COMERCIO"], icon = "layers" },
	{ key = "quest", label = L["MISIÓN"], icon = "scroll_text" },
	{ key = "other", label = L["VARIOS"], icon = "archive", noHide = true },
	{ key = "junk", label = L["BASURA"], icon = "coins" },
	{ key = "reagent", label = L["BOLSA DE COMPONENTES"], icon = "briefcase" },
}
INV.TOPS = TOPS
local TOP_BY = {}
for _, t in ipairs(TOPS) do TOP_BY[t.key] = t end

local function IDB()
	HUI.db.inventory = HUI.db.inventory or {}
	return HUI.db.inventory
end
local function ISet(name)
	local db = IDB()
	db[name] = db[name] or {}
	return db[name]
end
function INV:IsPinned(id) return id and ISet("pinned")[id] or false end
function INV:IsProtected(id) return id and ISet("protected")[id] or false end
function INV:IsJunkMarked(id) return id and ISet("junkMark")[id] or false end

function INV:TopLabel(key)
	local n = IDB().names and IDB().names[key]
	return (n and n ~= "" and n) or (TOP_BY[key] and TOP_BY[key].label) or key
end
function INV:TopHidden(key)
	local t = TOP_BY[key]
	if not t or t.fixed or t.noHide then return false end
	local h = IDB().hide
	return h and h[key] or false
end
-- Orden de las categorías: Fijados y Recientes siempre arriba
function INV:TopOrder()
	local out, seen = {}, {}
	for _, t in ipairs(TOPS) do if t.fixed then out[#out + 1] = t.key seen[t.key] = true end end
	for _, k in ipairs(IDB().catOrder or {}) do
		if TOP_BY[k] and not seen[k] then out[#out + 1] = k seen[k] = true end
	end
	for _, t in ipairs(TOPS) do if not seen[t.key] then out[#out + 1] = t.key seen[t.key] = true end end
	return out
end
function INV:MoveTop(key, dir)
	local order = self:TopOrder()
	local i
	for j, k in ipairs(order) do if k == key then i = j end end
	local j = i and i + dir
	if not i or TOP_BY[key].fixed or not order[j] or TOP_BY[order[j]].fixed then return end
	order[i], order[j] = order[j], order[i]
	IDB().catOrder = order
	self:Relayout()
	self:FillPanel()
end
function INV:SetTopHidden(key, v)
	local h = ISet("hide")
	h[key] = v or nil
	if v and self.filter == key then self.filter = nil end
	self:Relayout()
	self:FillPanel()
end

---------------------------------------------------------------------------
-- Botones
---------------------------------------------------------------------------
local function SkinButton(b)
	b:SetSize(SIZE, SIZE)
	local icon = b.icon or b.Icon or _G[b:GetName() .. "IconTexture"]
	local ins = HUI.isMinimal and 2 or 1
	if icon then
		for i = icon:GetNumMaskTextures(), 1, -1 do icon:RemoveMaskTexture(icon:GetMaskTexture(i)) end
		icon:ClearAllPoints()
		icon:SetPoint("TOPLEFT", ins, -ins)
		icon:SetPoint("BOTTOMRIGHT", -ins, ins)
		icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	end
	b.huiIconTex = icon
	local nt = b:GetNormalTexture()
	if nt then HUI:KillTexture(nt) end
	for _, key in ipairs({ "IconBorder", "ItemSlotBackground", "NewItemTexture", "BattlepayItemTexture" }) do
		if b[key] then HUI:KillTexture(b[key]) end
	end
	local hl = b:GetHighlightTexture()
	if hl then hl:SetColorTexture(C.ink[1], C.ink[2], C.ink[3], 0.14) hl:SetAllPoints(b) end
	local pushed = b:GetPushedTexture()
	if pushed then pushed:SetColorTexture(C.ink[1], C.ink[2], C.ink[3], 0.2) pushed:SetAllPoints(b) end
	if b.Cooldown then
		b.Cooldown:ClearAllPoints()
		b.Cooldown:SetPoint("TOPLEFT", ins, -ins)
		b.Cooldown:SetPoint("BOTTOMRIGHT", -ins, ins)
	end

	local bg = b:CreateTexture(nil, "BACKGROUND", nil, -8)
	bg:SetAllPoints()
	bg:SetTexture(M.white)
	bg:SetVertexColor(unpack(C.bgHi))
	b.huiBack = bg
	HUI:CreateBorder(b)
	-- MINIMAL: casilla redondeada; filo negro por fuera y, por dentro, un aro
	-- del color de la calidad (gris oscuro si no tiene)
	if HUI.isMinimal then
		for _, l in ipairs(b.huiBorder or {}) do l:Hide() end
		HUI:Slice(bg, "round_s_fill.tga", 8)
		bg:SetVertexColor(0, 0, 0, 0.9)
		local ring = b:CreateTexture(nil, "BACKGROUND", nil, -7)
		HUI:Slice(ring, "round_s_fill.tga", 8)
		ring:SetPoint("TOPLEFT", 1, -1)
		ring:SetPoint("BOTTOMRIGHT", -1, 1)
		ring:SetVertexColor(0.13, 0.15, 0.18, 1)
		b.huiRing = ring
		if icon then
			local mk = b:CreateMaskTexture()
			mk:SetTexture(MIN_ROUND, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
			mk:SetAllPoints(icon)
			icon:AddMaskTexture(mk)
		end
		if hl then HUI:Slice(hl, "round_s_fill.tga", 8) hl:SetVertexColor(1, 1, 1, 0.14) end
		if pushed then HUI:Slice(pushed, "round_s_fill.tga", 8) pushed:SetVertexColor(0, 0, 0, 0.35) end
		if b.Cooldown and b.Cooldown.SetSwipeTexture then
			pcall(b.Cooldown.SetSwipeTexture, b.Cooldown, MIN_ROUND)
			pcall(b.Cooldown.SetSwipeColor, b.Cooldown, 0, 0, 0, 0.75)
		end
	end
	local ins2 = 2

	local count = b.Count or _G[b:GetName() .. "Count"]
	if count then
		count:SetFont(M.fontBold, HUI:FS(11), "OUTLINE")
		count:ClearAllPoints()
		count:SetPoint("BOTTOMRIGHT", -ins2, ins2)
	end
	b.huiCount = count
	-- Nivel de objeto (equipo) arriba a la izquierda
	b.huiLevel = b:CreateFontString(nil, "OVERLAY")
	b.huiLevel:SetFont(M.fontBold, HUI:FS(10), "OUTLINE")
	b.huiLevel:SetPoint("TOPLEFT", ins2, -ins2)
	-- Objeto nuevo: punto de acento
	b.huiNew = b:CreateTexture(nil, "OVERLAY", nil, 7)
	b.huiNew:SetSize(6, 6)
	b.huiNew:SetPoint("TOPRIGHT", -3, -3)
	if HUI.isMinimal then b.huiNew:SetTexture([[Interface\AddOns\Enso\Media\Textures\port_circle.tga]])
	else b.huiNew:SetTexture(M.white) end
	b.huiNew:SetVertexColor(unpack(C.accent))
	b.huiNew:Hide()
	-- Casillas libres agrupadas: número grande en el centro
	b.huiFree = b:CreateFontString(nil, "OVERLAY")
	b.huiFree:SetFont(M.fontBold, HUI:FS(12), "OUTLINE")
	b.huiFree:SetPoint("CENTER")
	b.huiFree:SetTextColor(unpack(C.dim))
	-- Marca: candado (protegido) o monedas (marcado como basura)
	b.huiMark = HUI:CreateIcon(b, "lock", 11, LOCK_COL, "OVERLAY")
	b.huiMark:SetPoint("BOTTOMLEFT", 2, 2)
	b.huiMark:Hide()
	-- Acción rápida: chapita arriba a la izquierda
	b.huiAct = b:CreateFontString(nil, "OVERLAY", nil, 7)
	b.huiAct:SetFont(M.fontBold, HUI:FS(8), "OUTLINE")
	b.huiAct:SetPoint("TOPLEFT", 2, -2)
	b.huiAct:SetTextColor(unpack(C.accent))
end

-- Forma del botón: casilla (SIZE × SIZE) o fila de la vista LISTA (icono a
-- la izquierda y columnas de texto)
function INV:Shape(b, row, w, h)
	b:SetSize(w, h)
	if b.huiRowMode == row then return end
	b.huiRowMode = row
	local ins = HUI.isMinimal and 2 or 1
	local function Fit(t, inset)
		if not t then return end
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT", inset, -inset)
		if row then t:SetSize(h - inset * 2, h - inset * 2) else t:SetPoint("BOTTOMRIGHT", -inset, inset) end
	end
	Fit(b.huiIconTex, ins)
	Fit(b.huiBack, 0)
	Fit(b.huiRing, 1)
	Fit(b.Cooldown, ins)
	for _, l in ipairs(b.huiBorder or {}) do l:SetShown(not row and not HUI.isMinimal) end
	if b.huiCount then
		b.huiCount:ClearAllPoints()
		if row then b.huiCount:SetPoint("BOTTOMRIGHT", b, "BOTTOMLEFT", h - 1, 1)
		else b.huiCount:SetPoint("BOTTOMRIGHT", -2, 2) end
	end
	b.huiLevel:SetShown(not row)
	b.huiNew:ClearAllPoints()
	if row then b.huiNew:SetPoint("TOPRIGHT", b, "TOPLEFT", h - 2, -2) else b.huiNew:SetPoint("TOPRIGHT", -3, -3) end
	for _, fs in pairs(b.huiCols or {}) do fs:SetShown(row) end
end

function INV:GetButton(bag, slot)
	self.buttons[bag] = self.buttons[bag] or {}
	local b = self.buttons[bag][slot]
	if b then return b end
	if InCombatLockdown() then return nil end -- se crean al salir de combate
	local holder = self.holders[bag]
	if not holder then
		holder = CreateFrame("Frame", nil, self.content)
		holder:SetID(bag)
		holder:SetAllPoints(self.content)
		self.holders[bag] = holder
	end
	b = CreateFrame("ItemButton", "Enso_Bag" .. bag .. "_" .. slot, holder, "ContainerFrameItemButtonTemplate")
	b:SetID(slot)
	SkinButton(b)
	-- Bolsa más grande que una equipada: flecha de acento
	b.huiUp = HUI:CreateIcon(b, "chevron_up", 14, C.accent, "OVERLAY")
	b.huiUp:SetPoint("TOPLEFT", 2, -2)
	b.huiUp:Hide()
	-- BK-1 abierto con una pestaña elegida: el clic derecho deposita AHÍ
	-- (banda o pestaña concreta) en lugar de donde Blizzard decida
	b:HookScript("PreClick", function(self, button) if HUI.BankRoute then HUI.BankRoute(self, button) end end)
	b:HookScript("PostClick", function(self, button) if HUI.BankRouteDone then HUI.BankRouteDone(self, button) end end)
	-- Modos (fijar, proteger, basura, acciones rápidas) y objetos protegidos
	b:HookScript("OnEnter", function(self) INV:OnItemEnter(self) end)
	self.buttons[bag][slot] = b
	self.fontDirty = true
	return b
end

local function QualityColor(q)
	if q and q >= 2 and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q] then
		local c = ITEM_QUALITY_COLORS[q]
		return c.r, c.g, c.b
	end
end

function INV:UpdateButton(b, tooltipOwner)
	local bag, slot = b:GetParent():GetID(), b:GetID()
	local info = C_Container.GetContainerItemInfo(bag, slot)
	local tex = info and info.iconFileID
	local quality = info and info.quality
	local link = info and info.hyperlink

	pcall(ClearItemButtonOverlay, b)
	b:SetHasItem(tex)
	b:SetItemButtonTexture(tex)
	pcall(SetItemButtonQuality, b, quality, link, false, info and info.isBound)
	SetItemButtonCount(b, info and info.stackCount)
	SetItemButtonDesaturated(b, info and info.isLocked)
	if b.IconBorder then b.IconBorder:SetAlpha(0) end
	local q = C_Container.GetContainerItemQuestInfo(bag, slot)
	pcall(b.UpdateQuestItem, b, q and q.isQuestItem, q and q.questID, q and q.isActive)
	pcall(b.UpdateJunkItem, b, quality, info and info.hasNoValue)
	pcall(b.UpdateItemContextMatching, b)
	pcall(b.UpdateCooldown, b, tex)
	b:SetReadable(info and info.IsReadable)
	b:SetMatchesSearch(not (info and info.isFiltered))
	pcall(b.CheckUpdateTooltip, b, tooltipOwner)

	-- Nuestro estilo: borde de calidad (amarillo si es de misión)
	local r, g, bl = QualityColor(quality)
	if q and (q.questID or q.isQuestItem) then r, g, bl = 1, 0.82, 0.1 end
	for _, line in ipairs(b.huiBorder or {}) do
		if r then line:SetVertexColor(r, g, bl, 1) else line:SetVertexColor(unpack(C.border)) end
	end
	if b.huiRing then
		if r then b.huiRing:SetVertexColor(r, g, bl, 1)
		elseif tex then b.huiRing:SetVertexColor(0.30, 0.33, 0.37, 1)
		else b.huiRing:SetVertexColor(0.13, 0.15, 0.18, 1) end
	end
	-- Nivel de objeto en el equipo
	local lvlText = ""
	if link and info.itemID then
		local _, _, _, equipLoc, _, classID = C_Item.GetItemInfoInstant(info.itemID)
		if (classID == 2 or classID == 4) and equipLoc and equipLoc ~= "" and equipLoc ~= "INVTYPE_NON_EQUIP_IGNORE" then
			local ok, lvl = pcall(C_Item.GetDetailedItemLevelInfo, link)
			if ok and lvl and not IsSecret(lvl) and lvl > 1 then lvlText = tostring(lvl) end
		end
	end
	b.huiLevel:SetText(lvlText)
	if r then b.huiLevel:SetTextColor(r, g, bl) else b.huiLevel:SetTextColor(unpack(C.text)) end
	b.huiNew:SetShown(tex and C_NewItems and C_NewItems.IsNewItem(bag, slot) or false)
	b.huiFree:SetText("")
	-- Candado / basura marcada (también en BK-1: la protección vale para todo)
	if b.huiMark then
		local id = info and info.itemID
		local prot, junk = id and INV:IsProtected(id), id and INV:IsJunkMarked(id)
		if prot then
			b.huiMark:SetTexture(HUI:IconPath("lock"))
			b.huiMark:SetVertexColor(unpack(LOCK_COL))
		elseif junk then
			b.huiMark:SetTexture(HUI:IconPath("coins"))
			b.huiMark:SetVertexColor(0.75, 0.75, 0.75, 1)
		end
		b.huiMark:SetShown((prot or junk) and true or false)
	end
	return info
end

---------------------------------------------------------------------------
-- Vista LISTA: columnas de cada fila
---------------------------------------------------------------------------
local COL_W = { ilvl = 40, type = 96, price = 78 }
local function MoneyShort(m)
	m = m or 0
	local g, s, c = math.floor(m / 10000), math.floor(m / 100) % 100, m % 100
	if g > 0 then return string.format("%d|cffffd100g|r %02d|cffc7c7cfs|r", g, s) end
	if s > 0 then return string.format("%d|cffc7c7cfs|r %02d|cffeda55fc|r", s, c) end
	return c .. "|cffeda55fc|r"
end
INV.MoneyShort = MoneyShort

local function RowCols(b)
	if b.huiCols then return b.huiCols end
	local c = {
		name = HUI:CreateText(b, 10, C.text, true), ilvl = HUI:CreateText(b, 10, C.text, true),
		type = HUI:CreateText(b, 10, C.dim, true), price = HUI:CreateText(b, 10, C.text, true),
	}
	c.name:SetJustifyH("LEFT")
	c.type:SetJustifyH("LEFT")
	c.ilvl:SetJustifyH("RIGHT")
	c.price:SetJustifyH("RIGHT")
	b.huiCols = c
	return c
end

function INV:ListCols()
	local hide = IDB().listHide or {}
	return { ilvl = not hide.ilvl, type = not hide.type, price = not hide.price }
end

-- Datos de una fila (también para ordenar)
local function RowData(info)
	if not info or not info.itemID then return { name = "", ilvl = 0, type = "", price = 0 } end
	local name, _, _, _, _, itype, isub, _, _, _, price = C_Item.GetItemInfo(info.hyperlink or info.itemID)
	name = name or (info.hyperlink and info.hyperlink:match("%[(.-)%]")) or "?"
	local lvl = 0
	local _, _, _, equipLoc, _, classID = C_Item.GetItemInfoInstant(info.itemID)
	if (classID == 2 or classID == 4) and equipLoc and equipLoc ~= "" and info.hyperlink then
		local ok, v = pcall(C_Item.GetDetailedItemLevelInfo, info.hyperlink)
		if ok and type(v) == "number" and not IsSecret(v) and v > 1 then lvl = v end
	end
	return { name = name, ilvl = lvl, type = isub or itype or "", price = (price or 0) * (info.stackCount or 1), q = info.quality }
end

function INV:FillRow(b, d, W, free)
	local c = RowCols(b)
	local cols = self:ListCols()
	local right = W - 6
	local function Col(fs, on, w)
		fs:ClearAllPoints()
		if not on then fs:SetText("") return end
		fs:SetPoint("RIGHT", b, "LEFT", right, 0)
		fs:SetWidth(w)
		right = right - w - 8
	end
	Col(c.price, cols.price, COL_W.price)
	Col(c.type, cols.type, COL_W.type)
	Col(c.ilvl, cols.ilvl, COL_W.ilvl)
	c.name:ClearAllPoints()
	c.name:SetPoint("LEFT", b, "LEFT", ROW_H + 6, 0)
	c.name:SetPoint("RIGHT", b, "LEFT", right, 0)
	if free then
		c.name:SetText(string.format(L["%d casillas libres"], free))
		c.name:SetTextColor(unpack(C.dim))
		c.ilvl:SetText("") c.type:SetText("") c.price:SetText("")
		return
	end
	c.name:SetText(d.name)
	local r, g, bl = QualityColor(d.q)
	if d.q == 0 then r, g, bl = 0.62, 0.62, 0.62 end
	if r then c.name:SetTextColor(r, g, bl) else c.name:SetTextColor(unpack(C.text)) end
	if cols.ilvl then c.ilvl:SetText(d.ilvl > 0 and d.ilvl or "") end
	if cols.type then c.type:SetText(d.type) end
	if cols.price then c.price:SetText(d.price > 0 and MoneyShort(d.price) or "") end
end

---------------------------------------------------------------------------
-- Disposición
---------------------------------------------------------------------------
-- Tamaño propio de BG-1 (HUB-1 > BOLSAS): casilla, espacio y escala
function INV:Metrics()
	return Opt("slot", SIZE), Opt("gap", GAP)
end

function INV:ApplyScale()
	if not self.frame then return end
	if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
	self.frame:SetScale(((HUI.db.style and HUI.db.style.uiScale) or 1) * Opt("scale", 1))
end

function INV:Relayout()
	if not self.frame then return end
	if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
	if self.frame:IsShown() then self:Layout() else self.dirty = true end
end

INV.VIEWS = { "compact", "grid", "list" }
INV.VIEW_LABEL = { compact = L["COMPACTA"], grid = L["CUADRÍCULA"], list = L["LISTA"] }
function INV:View()
	if not Opt("categories", true) then return "grid" end
	local v = Opt("view", "compact")
	return self.VIEW_LABEL[v] and v or "compact"
end

function INV:Layout()
	if not self.frame then return end
	local cols = Opt("cols", 12)
	local SIZE, GAP = self:Metrics()
	local useCats = Opt("categories", true)
	local view = self:View()
	local owner = GameTooltip:GetOwner()
	local bags, reagentBag = Bags()
	local filter = useCats and self.filter or nil

	local sections, order = {}, useCats and self:Sections() or {}
	for _, c in ipairs(order) do sections[c.key] = {} end
	local infoOf = {}
	local plain, free, freeReagent = {}, {}, {}
	local total, used = 0, 0
	local usedBy, totals = {}, {}
	self.holdSig, self.needFull = {}, false

	for _, bag in ipairs(bags) do
		local n = C_Container.GetContainerNumSlots(bag) or 0
		totals[bag], usedBy[bag] = n, 0
		for slot = 1, n do
			local b = self:GetButton(bag, slot)
			if b then
				total = total + 1
				local info = self:UpdateButton(b, owner)
				self.holdSig[b] = info and info.itemID or false
				if info and info.itemID then
					used = used + 1
					usedBy[bag] = usedBy[bag] + 1
					if useCats then
						infoOf[b] = info
						local key
						if self:IsPinned(info.itemID) and bag ~= reagentBag then key = "pin"
						elseif self:IsJunkMarked(info.itemID) and bag ~= reagentBag then key = "junk"
						else key = Categorize(bag, slot, info, reagentBag) end
						if self:TopHidden(TopOf(key)) then key = "other" end
						table.insert(sections[key] or sections.other, b)
					else
						plain[#plain + 1] = b
					end
				else
					if bag == reagentBag then freeReagent[#freeReagent + 1] = b else free[#free + 1] = b end
					if not useCats then plain[#plain + 1] = b end
				end
			else
				self.pendingCreate = true
			end
		end
		-- Casillas que ya no existen (bolsa quitada)
		for slot, b in pairs(self.buttons[bag] or {}) do
			if slot > n then b:Hide() end
		end
	end
	self.holdTotal = total

	self:FindUpgrades(bags, reagentBag)

	-- Cuántos hay por categoría (barra lateral)
	local counts = {}
	for key, l in pairs(sections) do
		local t = TopOf(key)
		counts[t] = (counts[t] or 0) + #l
	end
	self.topCounts, self.usedCount = counts, used
	if filter and (counts[filter] or 0) == 0 then filter, self.filter = nil, nil end

	-- Orden de las categorías (PERSONALIZAR) y nombres propios
	if useCats then
		local rank = {}
		for i, k in ipairs(self:TopOrder()) do rank[k] = i end
		local idx = {}
		for i, c in ipairs(order) do idx[c] = i end
		table.sort(order, function(a, b)
			local ra, rb = rank[TopOf(a.key)] or 99, rank[TopOf(b.key)] or 99
			if ra ~= rb then return ra < rb end
			return idx[a] < idx[b]
		end)
		local kept = {}
		for _, c in ipairs(order) do
			if c.group then c.groupLabel = self:TopLabel(c.group)
			elseif c.key == TopOf(c.key) then c.label = self:TopLabel(c.key) end
			if not filter or TopOf(c.key) == filter then kept[#kept + 1] = c end
		end
		order = kept
	end

	local x0 = PAD + (useCats and (SIDE_W + 10) or 0)
	local gridW = cols * (SIZE + GAP) - GAP
	local y = -HEAD2
	for _, h in ipairs(self.headers) do
		h:Hide()
		h.line:Hide()
		if h.btn then h.btn:Hide() h.chev:Hide() end
	end
	local hi = 0
	local placed = {}
	local tile = function(b) self:Shape(b, false, SIZE, SIZE) end

	local function Grid(list)
		for i, b in ipairs(list) do
			local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
			b:ClearAllPoints()
			tile(b)
			b:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x0 + col * (SIZE + GAP), y - row * (SIZE + GAP))
			b:Show()
			placed[b] = true
		end
		y = y - math.ceil(#list / cols) * (SIZE + GAP)
	end
	local function NewHeader()
		hi = hi + 1
		local h = self.headers[hi]
		if not h then
			h = HUI:CreateText(self.frame, 9, C.dim, true)
			h.line = HUI:CreateLine(self.frame)
			h.chev = HUI:CreateIcon(self.frame, "chevron_down", 10, C.dim, "OVERLAY")
			h.btn = CreateFrame("Button", nil, self.frame)
			h.btn:SetScript("OnClick", function(btn)
				if not btn.key then return end
				local db = IDB()
				db.collapsed = db.collapsed or {}
				db.collapsed[btn.key] = (not db.collapsed[btn.key]) or nil
				HUI:Sound("click")
				INV:Relayout()
			end)
			h.btn:SetScript("OnEnter", function(btn)
				if not btn.key then return end
				GameTooltip:SetOwner(btn, "ANCHOR_TOP")
				GameTooltip:AddLine(L["Clic: plegar / desplegar"], 1, 1, 1)
				GameTooltip:Show()
			end)
			h.btn:SetScript("OnLeave", GameTooltip_Hide)
			self.headers[hi] = h
		end
		h:SetWidth(0)
		if HUI.isMinimal then h:SetTextColor(1, 1, 1, 0.92) end
		return h
	end
	-- Cabecera de sección (CUADRÍCULA y LISTA): con key, un clic la pliega
	local collapsed = IDB().collapsed or {}
	local function Header(text, key)
		local h = NewHeader()
		h:ClearAllPoints()
		h:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x0, y - 3)
		h:SetText(text)
		h.chev:ClearAllPoints()
		h.chev:SetPoint("RIGHT", self.frame, "TOPLEFT", x0 + gridW, y - 3 - 5)
		h.chev:SetRotation(key and collapsed[key] and math.pi / 2 or 0)
		h.chev:SetShown(key ~= nil)
		h.line:ClearAllPoints()
		h.line:SetPoint("LEFT", h, "RIGHT", 6, 0)
		h.line:SetPoint("RIGHT", self.frame, "TOPLEFT", x0 + gridW - (key and 14 or 0), y - 3 - 5)
		h.btn.key = key
		h.btn:ClearAllPoints()
		h.btn:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x0, y)
		h.btn:SetPoint("BOTTOMRIGHT", self.frame, "TOPLEFT", x0 + gridW, y - SECT_H)
		h.btn:SetShown(key ~= nil)
		h:Show()
		h.line:SetShown(not HUI.isMinimal)
		y = y - SECT_H
	end
	-- Subcabecera (equipo y consumibles): más chica y algo metida
	local si = 0
	self.subHeaders = self.subHeaders or {}
	for _, t in ipairs(self.subHeaders) do t:Hide() end
	local function Sub(text)
		si = si + 1
		local t = self.subHeaders[si]
		if not t then
			t = HUI:CreateText(self.frame, 8, C.dim, true)
			self.subHeaders[si] = t
		end
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x0 + 6, y - 1)
		t:SetText(text)
		t:SetAlpha(0.8)
		t:Show()
		y = y - 13
	end

	-- Bloques (COMPACTA y LISTA): uno por categoría; equipo y consumibles juntan
	-- sus subsecciones, cada profesión va aparte
	local function Blocks()
		local out, i = {}, 1
		while i <= #order do
			local c = order[i]
			if c.group then
				local list, j = {}, i
				while j <= #order and order[j].group == c.group do
					for _, b in ipairs(INV.SortList(sections[order[j].key] or {}, infoOf, c.group == "equip")) do list[#list + 1] = b end
					j = j + 1
				end
				if #list > 0 then out[#out + 1] = { label = c.groupLabel, items = list, n = #list } end
				i = j
			else
				local l = sections[c.key] or {}
				if c.key == "reagent" then
					local n = #l
					INV.SortList(l, infoOf)
					if freeReagent[1] and view ~= "list" then l[#l + 1] = freeReagent[1] end
					if #l > 0 then out[#out + 1] = { label = c.label, items = l, n = n } end
				elseif #l > 0 then
					out[#out + 1] = { label = c.label, items = INV.SortList(l, infoOf), n = #l }
				end
				i = i + 1
			end
		end
		if not filter and free[1] then out[#out + 1] = { label = L["LIBRES"], items = { free[1] }, n = #free, free = true } end
		return out
	end

	self.listHead:Hide()
	if not useCats then
		Grid(plain)
	elseif view == "grid" then
		INV.RenderSections(order, sections, infoOf, {
			Header = Header, Sub = Sub, Grid = Grid, collapsed = collapsed,
			-- Bolsa de componentes: sus objetos + una casilla libre agrupada
			Reagent = function(c, list)
				local n = #list
				INV.SortList(list, infoOf)
				if freeReagent[1] then list[#list + 1] = freeReagent[1] end
				if #list > 0 then
					Header(string.format("%s  ·  %d", c.label, n), "reagent")
					if not collapsed.reagent then Grid(list) end
				end
			end,
		})
		-- Casillas libres: una sola, con el número (se puede soltar un objeto ahí)
		if free[1] and not filter then
			Header(L["LIBRES"])
			Grid({ free[1] })
			free[1].huiFree:SetText(#free)
		end
	elseif view == "compact" then
		-- Bloques uno al lado del otro en bandas; cada bloque, un rectángulo
		local x, bandRows = 0, 0
		for _, bl in ipairs(Blocks()) do
			local n = #bl.items
			local bc = n <= 6 and n or math.min(cols, math.max(6, math.ceil(n / 2)))
			bc = math.max(math.min(2, cols), math.min(bc, cols))
			local bw = bc * (SIZE + GAP) - GAP
			if x > 0 and x + bw > gridW + 0.5 then
				y = y - LBL_H - bandRows * (SIZE + GAP) - (BLOCK_GAP - GAP)
				x, bandRows = 0, 0
			end
			local h = NewHeader()
			h:ClearAllPoints()
			h:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x0 + x, y - 2)
			h:SetWidth(bw + BLOCK_GAP - 4)
			h:SetJustifyH("LEFT")
			h:SetText(string.format("%s  |cff8a939b%d|r", bl.label, bl.n))
			h:Show()
			for k, b in ipairs(bl.items) do
				local cc, rr = (k - 1) % bc, math.floor((k - 1) / bc)
				b:ClearAllPoints()
				tile(b)
				b:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x0 + x + cc * (SIZE + GAP), y - LBL_H - rr * (SIZE + GAP))
				b:Show()
				placed[b] = true
			end
			if bl.free then bl.items[1].huiFree:SetText(bl.n) end
			bandRows = math.max(bandRows, math.ceil(n / bc))
			x = x + bw + BLOCK_GAP
		end
		if bandRows > 0 then y = y - LBL_H - bandRows * (SIZE + GAP) end
	else
		-- LISTA: cabecera de columnas y una fila por objeto
		local lh = self.listHead
		lh:ClearAllPoints()
		lh:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x0, y)
		lh:SetSize(gridW, 18)
		self:LayoutListHead(gridW)
		lh:Show()
		y = y - 20
		local sort = IDB().listSort or { k = "name" }
		for _, bl in ipairs(Blocks()) do
			Header(string.format("%s  ·  %d", bl.label, bl.n))
			local data = {}
			for _, b in ipairs(bl.items) do data[b] = RowData(infoOf[b]) end
			if not bl.free then
				local k, desc = sort.k or "name", sort.desc
				table.sort(bl.items, function(a, b)
					local A, B = data[a][k], data[b][k]
					if A == B then return data[a].name < data[b].name end
					if desc then return A > B end
					return A < B
				end)
			end
			for _, b in ipairs(bl.items) do
				b:ClearAllPoints()
				self:Shape(b, true, gridW, ROW_H)
				self:FillRow(b, data[b], gridW, bl.free and bl.n)
				b:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x0, y)
				b:Show()
				placed[b] = true
				y = y - ROW_H - 2
			end
			y = y - 4
		end
	end

	-- Ocultar lo no colocado
	for _, list in pairs(self.buttons) do
		for _, b in pairs(list) do
			if not placed[b] then b:Hide() end
		end
	end

	-- Barra lateral
	local sideH = useCats and self:LayoutSide() or 0
	self.side:SetShown(useCats)

	local contentH = math.max(-y - HEAD2, sideH, 120)
	local w = math.max(600, x0 + gridW + PAD)
	self.frame:SetSize(w, HEAD2 + contentH + 8 + FOOT2)
	-- LETRA (HUB-1 > BAGS): solo si cambió o hay casillas nuevas
	local fm = Opt("font", 1)
	if self.fontApplied ~= fm or (self.fontDirty and fm ~= 1) then
		HUI:ApplyFontScale(self.frame, fm)
		self.fontApplied, self.fontDirty = fm, false
	end
	self:UpdateBagBar(usedBy, totals)
	self:UpdateFooter()
	self:ApplyHighlight()
	self.dirty = false
end

-- Cabecera de columnas de la LISTA: clic = ordenar (otra vez = al revés);
-- clic derecho = mostrar u ocultar columnas
function INV:BuildListHead(f)
	local lh = CreateFrame("Frame", nil, f)
	lh:Hide()
	self.listHead = lh
	lh.cols = {}
	for _, k in ipairs({ "name", "ilvl", "type", "price" }) do
		local b = CreateFrame("Button", nil, lh)
		b:SetHeight(18)
		b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		b.text = HUI:CreateText(b, 8, C.dim, true)
		b.text:SetPoint(k == "name" and "LEFT" or (k == "type" and "LEFT" or "RIGHT"))
		b.key = k
		b:SetScript("OnClick", function(self, button)
			if button == "RightButton" then return INV:ListColumnsMenu(self) end
			local db = IDB()
			local s = db.listSort or { k = "name" }
			if s.k == self.key then s.desc = not s.desc else s = { k = self.key, desc = self.key ~= "name" and self.key ~= "type" } end
			db.listSort = s
			HUI:Sound("click")
			INV:Relayout()
		end)
		lh.cols[k] = b
	end
	local line = HUI:CreateLine(lh)
	line:SetPoint("BOTTOMLEFT", 0, 0)
	line:SetPoint("BOTTOMRIGHT", 0, 0)
end

local LIST_LABEL = { name = L["NOMBRE"], ilvl = "ILVL", type = L["TIPO"], price = L["VENTA"] }
function INV:LayoutListHead(W)
	local lh, cols = self.listHead, self:ListCols()
	local s = IDB().listSort or { k = "name" }
	local right = W - 6
	for _, k in ipairs({ "price", "type", "ilvl" }) do
		local b = lh.cols[k]
		b:ClearAllPoints()
		b:SetShown(cols[k])
		if cols[k] then
			b:SetPoint("RIGHT", lh, "LEFT", right, 0)
			b:SetWidth(COL_W[k])
			right = right - COL_W[k] - 8
		end
	end
	local nb = lh.cols.name
	nb:ClearAllPoints()
	nb:SetPoint("LEFT", lh, "LEFT", ROW_H + 6, 0)
	nb:SetPoint("RIGHT", lh, "LEFT", right, 0)
	for k, b in pairs(lh.cols) do
		local arrow = (s.k == k) and (s.desc and " ▾" or " ▴") or ""
		b.text:SetText(LIST_LABEL[k] .. arrow)
		b.text:SetTextColor(unpack(s.k == k and C.text or C.dim))
	end
end

function INV:ListColumnsMenu(owner)
	if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
	MenuUtil.CreateContextMenu(owner, function(_, root)
		root:CreateTitle(L["COLUMNAS"])
		for _, k in ipairs({ "ilvl", "type", "price" }) do
			root:CreateCheckbox(LIST_LABEL[k], function() return INV:ListCols()[k] end, function()
				local h = ISet("listHide")
				h[k] = (not h[k]) or nil
				INV:Relayout()
			end)
		end
	end)
end

---------------------------------------------------------------------------
-- Barra lateral de categorías
---------------------------------------------------------------------------
local SIDE_ROW = 22
function INV:BuildSide(f)
	local side = CreateFrame("Frame", nil, f)
	side:SetPoint("TOPLEFT", PAD, -HEAD2)
	side:SetWidth(SIDE_W)
	self.side, self.sideRows = side, {}
	self.sideNote = HUI:CreateText(side, 8, C.dim)
	self.sideNote:SetWidth(SIDE_W - 12)
	self.sideNote:SetWordWrap(true)
	self.sideNote:SetJustifyH("LEFT")
	self.sideNote:SetText(L["Clic derecho: renombrar, ocultar u ordenar."])
end

local function SideRow(i)
	local self = INV
	local r = self.sideRows[i]
	if r then return r end
	r = CreateFrame("Button", nil, self.side)
	r:SetSize(SIDE_W, SIDE_ROW)
	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	r.bg = r:CreateTexture(nil, "BACKGROUND")
	r.bg:SetAllPoints()
	HUI:Slice(r.bg, "round_s_fill.tga", 6)
	r.bg:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.16)
	r.bg:Hide()
	local hl = r:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	HUI:Slice(hl, "round_s_fill.tga", 6)
	hl:SetVertexColor(1, 1, 1, 0.06)
	r.icon = HUI:CreateIcon(r, "layout_grid", 13, C.text, "OVERLAY")
	r.icon:SetPoint("LEFT", 8, 0)
	r.label = HUI:CreateText(r, 10, C.text, true)
	r.label:SetPoint("LEFT", r.icon, "RIGHT", 7, 0)
	r.label:SetPoint("RIGHT", -30, 0)
	r.label:SetJustifyH("LEFT")
	r.count = HUI:CreateText(r, 9, C.dim, true)
	r.count:SetPoint("RIGHT", -8, 0)
	r:SetScript("OnClick", function(row, button)
		if button == "RightButton" then
			if row.key ~= "all" then INV:SideMenu(row) end
			return
		end
		HUI:Sound("click")
		INV.filter = (row.key ~= "all") and row.key or nil
		INV:Layout()
	end)
	self.sideRows[i] = r
	return r
end

-- Devuelve el alto que ocupa
function INV:LayoutSide()
	local rows = { { key = "all", label = L["TODO"], icon = "layout_grid", n = self.usedCount or 0 } }
	for _, k in ipairs(self:TopOrder()) do
		local n = self.topCounts and self.topCounts[k] or 0
		if n > 0 then rows[#rows + 1] = { key = k, label = self:TopLabel(k), icon = TOP_BY[k].icon, n = n } end
	end
	local y = 0
	for i, e in ipairs(rows) do
		local r = SideRow(i)
		r.key = e.key
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", 0, -y)
		r.icon:SetTexture(HUI:IconPath(e.icon))
		local label = e.label
		if e.key ~= "all" then
			-- «MUNICIÓN» → «Munición» (las tildes: Á..Ý → á..ý)
			label = label:sub(1, 1) .. label:sub(2):lower():gsub("\195([\128-\158])", function(c)
				return "\195" .. string.char(c:byte() + 32)
			end)
		end
		r.label:SetText(label)
		r.count:SetText(e.n)
		local on = (self.filter or "all") == e.key
		r.bg:SetShown(on)
		local col = on and C.accent or C.text
		r.label:SetTextColor(unpack(col))
		r.icon:SetVertexColor(unpack(col))
		r:Show()
		y = y + SIDE_ROW + 2
	end
	for i = #rows + 1, #self.sideRows do self.sideRows[i]:Hide() end
	self.sideNote:ClearAllPoints()
	self.sideNote:SetPoint("TOPLEFT", 8, -(y + 8))
	local noteH = self.sideNote:GetStringHeight() or 20
	self.side:SetHeight(y + 12 + noteH)
	return y + 12 + noteH
end

StaticPopupDialogs["ENSO_BAG_RENAME"] = {
	text = L["Nuevo nombre para la categoría (vacío = el de siempre):"],
	button1 = ACCEPT, button2 = CANCEL, hasEditBox = true, timeout = 0, whileDead = true, hideOnEscape = true,
	OnShow = function(self, data)
		local eb = self.editBox or self.EditBox
		if eb then eb:SetText(INV:TopLabel(data)) eb:HighlightText() end
	end,
	OnAccept = function(self, data)
		local eb = self.editBox or self.EditBox
		local t = eb and eb:GetText() or ""
		t = t:gsub("^%s+", ""):gsub("%s+$", "")
		local names = ISet("names")
		names[data] = (t ~= "" and t ~= (TOP_BY[data] and TOP_BY[data].label)) and t:upper() or nil
		INV:Relayout()
		INV:FillPanel()
	end,
	EditBoxOnEnterPressed = function(self)
		local p = self:GetParent()
		StaticPopupDialogs.ENSO_BAG_RENAME.OnAccept(p, p.data)
		p:Hide()
	end,
	EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
}

function INV:SideMenu(owner)
	local key = owner.key
	if not (MenuUtil and MenuUtil.CreateContextMenu) then return self:TogglePanel(true) end
	MenuUtil.CreateContextMenu(owner, function(_, root)
		root:CreateTitle(self:TopLabel(key))
		root:CreateButton(L["Renombrar"], function() StaticPopup_Show("ENSO_BAG_RENAME", nil, nil, key) end)
		local t = TOP_BY[key]
		if not (t.fixed or t.noHide) then
			root:CreateButton(L["Ocultar (sus objetos van a Varios)"], function() INV:SetTopHidden(key, true) end)
		end
		if not t.fixed then
			root:CreateButton(L["Subir"], function() INV:MoveTop(key, -1) end)
			root:CreateButton(L["Bajar"], function() INV:MoveTop(key, 1) end)
		end
		root:CreateButton(L["Personalizar…"], function() INV:TogglePanel(true) end)
	end)
end

---------------------------------------------------------------------------
-- Modos: FIJAR · PROTEGER · BASURA (botón nuestro sobre la casilla) y
-- ACCIONES RÁPIDAS (botón seguro propio)
---------------------------------------------------------------------------
local function Known(id)
	return (IsPlayerSpell and IsPlayerSpell(id)) or (IsSpellKnown and IsSpellKnown(id)) or false
end
local PROSPECT_ORE = { [2770] = true, [2771] = true, [2772] = true, [3858] = true, [10620] = true, [23424] = true,
	[23425] = true, [36909] = true, [36912] = true, [36910] = true }

local function IsLockedBox(bag, slot)
	if not scanTip then
		scanTip = CreateFrame("GameTooltip", "Enso_BagScanTip", nil, "GameTooltipTemplate")
		slotsPat = SlotsPattern()
	end
	scanTip:SetOwner(WorldFrame, "ANCHOR_NONE")
	scanTip:ClearLines()
	local locked = false
	if pcall(scanTip.SetBagItem, scanTip, bag, slot) then
		for i = 2, math.min(scanTip:NumLines() or 0, 6) do
			local fs = _G["Enso_BagScanTipTextLeft" .. i]
			local t = fs and fs:GetText()
			if t and not IsSecret(t) and t == (LOCKED or "Locked") then locked = true break end
		end
	end
	scanTip:Hide()
	return locked
end

-- Acción rápida para un objeto: texto de la chapita y atributos del botón seguro
function INV:QuickAction(bag, slot, info)
	if not (info and info.itemID) then return end
	local _, _, _, _, _, classID, subID = C_Item.GetItemInfoInstant(info.itemID)
	local q, n = info.quality or 1, info.stackCount or 1
	if info.hasLoot then
		if IsLockedBox(bag, slot) then
			if Known(1804) then return L["ABRIR"], { type = "spell", spell = 1804 } end
			return
		end
		return L["ABRIR"], { type = "item", item = bag .. " " .. slot }
	end
	if Known(13262) and (classID == 2 or classID == 4) and q >= 2 and q <= 4 then return L["DESENC."], { type = "spell", spell = 13262 } end
	if Known(31252) and PROSPECT_ORE[info.itemID] and n >= 5 then return L["PROSP."], { type = "spell", spell = 31252 } end
	if Known(51005) and classID == 7 and subID == 9 and n >= 5 then return L["MOLER"], { type = "spell", spell = 51005 } end
end

local MODE_KEYS = { pin = true, protect = true, junk = true, quick = true }
function INV:SetMode(m)
	if m and not MODE_KEYS[m] then m = nil end
	if self.mode == m then m = nil end
	if m and InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
	self.mode = m
	for k, key in pairs(self.modeKeys or {}) do key:SetOn(k == m) end
	if self.catcher then self.catcher:Hide() end
	if self.quick and not InCombatLockdown() then self.quick:Hide() end
	self:ApplyHighlight()
	if m then HUI:Print(({
		pin = L["FIJAR: clic en un objeto para fijarlo arriba (otra vez = soltarlo)."],
		protect = L["PROTEGER: clic en un objeto = nunca se vende ni se borra (otra vez = quitar)."],
		junk = L["BASURA: clic en un objeto para venderlo con la basura (otra vez = quitar)."],
		quick = L["ACCIONES RÁPIDAS: clic en un objeto encendido para usar la acción."],
	})[m]) end
end

-- ¿Ventana donde un clic vende, entrega o rompe el objeto?
local function RiskyContext()
	if HUI.Vendor and HUI.Vendor.open then return true end
	for _, n in ipairs({ "SendMailFrame", "TradeFrame", "AuctionHouseFrame", "AuctionFrame", "ScrappingMachineFrame",
		"ItemInteractionFrame" }) do
		local fr = _G[n]
		if fr and fr.IsShown and fr:IsShown() then return true end
	end
	return false
end

function INV:OnItemEnter(b)
	if InCombatLockdown() or not (self.frame and self.frame:IsShown()) then return end
	local bag, slot = b:GetParent():GetID(), b:GetID()
	local info = C_Container.GetContainerItemInfo(bag, slot)
	if not (info and info.itemID) then return end
	local m = self.mode
	if m == "quick" then
		local label, attrs = self:QuickAction(bag, slot, info)
		if not label then return end
		local q = self.quick
		for _, k in ipairs({ "type", "spell", "item", "target-bag", "target-slot" }) do q:SetAttribute(k, nil) end
		for k, v in pairs(attrs) do q:SetAttribute(k, v) end
		if attrs.type == "spell" then q:SetAttribute("target-bag", bag) q:SetAttribute("target-slot", slot) end
		q.bag, q.slot = bag, slot
		q:ClearAllPoints()
		q:SetAllPoints(b)
		q:Show()
		return
	end
	if m or (self:IsProtected(info.itemID) and RiskyContext()) then
		local c = self.catcher
		c.target = b
		c:ClearAllPoints()
		c:SetAllPoints(b)
		c:Show()
	end
end

function INV:CatcherClick(b)
	if not b then return end
	local bag, slot = b:GetParent():GetID(), b:GetID()
	local info = C_Container.GetContainerItemInfo(bag, slot)
	local id = info and info.itemID
	if not id then return end
	local m = self.mode
	if m == "pin" then
		local s = ISet("pinned")
		s[id] = (not s[id]) or nil
	elseif m == "protect" then
		local s = ISet("protected")
		s[id] = (not s[id]) or nil
		if s[id] then ISet("junkMark")[id] = nil end
		HUI:Print((s[id] and L["Protegido: "] or L["Ya no está protegido: "]) .. (info.hyperlink or "?"))
	elseif m == "junk" then
		if self:IsProtected(id) then return HUI:Print(L["Ese objeto está protegido."]) end
		local s = ISet("junkMark")
		s[id] = (not s[id]) or nil
	else
		return HUI:Print(L["Objeto protegido: aquí no se puede vender ni entregar."])
	end
	HUI:Sound("click")
	self.catcher:Hide()
	self:Layout()
end

-- Modo ACCIONES RÁPIDAS: chapitas y el resto apagado (se llama tras el
-- resaltado de bolsas)
function INV:ApplyModeVisuals()
	local quick = self.mode == "quick"
	for bag, list in pairs(self.buttons or {}) do
		for slot, b in pairs(list) do
			if b.huiAct then
				local label
				if quick and b:IsShown() then
					label = self:QuickAction(bag, slot, C_Container.GetContainerItemInfo(bag, slot))
					if not label then b:SetAlpha(0.28) end
				end
				b.huiAct:SetText(label or "")
				b.huiAct:SetShown(label ~= nil)
			end
		end
	end
end

function INV:BuildModes(f)
	-- Botón NUESTRO (normal) que se queda con el clic
	local c = CreateFrame("Button", nil, f)
	c:SetFrameLevel(f:GetFrameLevel() + 60)
	c:RegisterForClicks("AnyUp")
	local tint = c:CreateTexture(nil, "OVERLAY")
	tint:SetAllPoints()
	if HUI.isMinimal then HUI:Slice(tint, "round_s_fill.tga", 8) else tint:SetTexture(M.white) end
	tint:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.22)
	c:SetScript("OnClick", function(self) INV:CatcherClick(self.target) end)
	c:SetScript("OnEnter", function(self)
		local b = self.target
		if not b then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		pcall(GameTooltip.SetBagItem, GameTooltip, b:GetParent():GetID(), b:GetID())
		GameTooltip:Show()
	end)
	c:SetScript("OnLeave", function(self) self:Hide() GameTooltip_Hide() end)
	c:Hide()
	self.catcher = c
	-- Botón SEGURO de las acciones rápidas
	-- (hijo de UIParent, no de BG-1: así cerrar la bolsa en combate no
	-- toca un marco protegido)
	local q = CreateFrame("Button", "Enso_BagQuick", UIParent, "SecureActionButtonTemplate")
	q:SetFrameStrata("DIALOG")
	q:RegisterForClicks("AnyUp")
	q:SetAttribute("useOnKeyDown", false)
	local qt = q:CreateTexture(nil, "OVERLAY")
	qt:SetAllPoints()
	if HUI.isMinimal then HUI:Slice(qt, "round_s_fill.tga", 8) else qt:SetTexture(M.white) end
	qt:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.25)
	q:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		if self.bag then pcall(GameTooltip.SetBagItem, GameTooltip, self.bag, self.slot) end
		GameTooltip:Show()
	end)
	q:SetScript("OnLeave", function(self)
		GameTooltip_Hide()
		if not InCombatLockdown() then self:Hide() end
	end)
	q:HookScript("PostClick", function() C_Timer.After(1.5, function() INV:Refresh() end) end)
	q:Hide()
	self.quick = q
end

---------------------------------------------------------------------------
-- Pie: bolsas, casillas libres, monedas, basura y oro
---------------------------------------------------------------------------
function INV:UpdateFooter()
	if not self.freeText then return end
	local free, total = 0, 0
	for _, bag in ipairs((Bags())) do
		local f = C_Container.GetContainerNumFreeSlots(bag) or 0
		free = free + f
		total = total + (C_Container.GetContainerNumSlots(bag) or 0)
	end
	self.freeText:SetFormattedText(L["%d libres"], free)
	self.countText:SetFormattedText("%d / %d", total - free, total)
	local m = GetMoney()
	local g, sv, cp = math.floor(m / 10000), math.floor(m / 100) % 100, m % 100
	self.goldText:SetText(g > 0 and string.format("%s|cffffd100g|r %02d|cffc7c7cfs|r %02d|cffeda55fc|r", BreakUpLargeNumbers(g), sv, cp)
		or MoneyShort(m))
	local list, value = HUI.Vendor:Junk()
	self.junkText:SetText(#list > 0 and (L["Basura: "] .. MoneyShort(value)) or "")
	self.sellKey:SetShown(#list > 0)
	self.sellKey:SetAlpha(HUI.Vendor.open and 1 or 0.45)
	-- Monedas marcadas para la mochila (pestaña Monedas)
	local i = 0
	local get = C_CurrencyInfo and C_CurrencyInfo.GetBackpackCurrencyInfo
	for n = 1, 3 do
		local ok, ci = false, nil
		if get then ok, ci = pcall(get, n) end
		local cur = self.curr[n]
		if ok and ci and ci.iconFileID then
			i = i + 1
			cur.icon:SetTexture(ci.iconFileID)
			cur.text:SetText(BreakUpLargeNumbers and BreakUpLargeNumbers(ci.quantity or 0) or (ci.quantity or 0))
			cur.id = ci.currencyTypesID
			cur:Show()
		else
			cur:Hide()
		end
	end
end

function INV:BuildFooter(f)
	self.freeText = HUI:CreateText(f, 10, C.text, true)
	self.goldText = HUI:CreateText(f, 11, C.text, true)
	self.goldText:SetPoint("BOTTOMRIGHT", -PAD, 10)
	self.junkText = HUI:CreateText(f, 9, C.dim, true)
	-- Vendedor: VENDER BASURA (atenuada sin vendedor) · REPAIR
	local repair = HeaderKey(f, 54, "REPAIR", L["Reparar todo"], function() HUI.Vendor:Repair(true) end)
	repair:SetPoint("RIGHT", self.goldText, "LEFT", -10, 0)
	local sell = HeaderKey(f, 96, L["VENDER BASURA"], L["Vender la basura (gris)"], function() HUI.Vendor:SellJunk(true) end)
	sell:SetPoint("RIGHT", repair, "LEFT", -4, 0)
	self.sellKey = sell
	self.junkText:SetPoint("RIGHT", sell, "LEFT", -8, 0)
	repair:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(L["Reparar todo"], 1, 1, 1)
		local cost, can = GetRepairAllCost()
		if CanMerchantRepair and CanMerchantRepair() and can and cost and cost > 0 then
			GameTooltip:AddDoubleLine(L["Coste"], GetMoneyString(cost, true), 0.6, 0.6, 0.6, 1, 1, 1)
		else
			GameTooltip:AddLine(CanMerchantRepair and CanMerchantRepair() and L["Nada que reparar"] or L["Este vendedor no repara"],
				0.6, 0.6, 0.6)
		end
		GameTooltip:Show()
	end)
	sell:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(L["Vender basura"], 1, 1, 1)
		local list, value = HUI.Vendor:Junk()
		GameTooltip:AddDoubleLine(L["Objetos"], #list, 0.6, 0.6, 0.6, 1, 1, 1)
		if value > 0 then GameTooltip:AddDoubleLine(L["Valor"], GetMoneyString(value, true), 0.6, 0.6, 0.6, 1, 1, 1) end
		if not HUI.Vendor.open then GameTooltip:AddLine(L["Abre un vendedor para vender la basura."], 0.6, 0.6, 0.6) end
		GameTooltip:AddLine(L["Los objetos protegidos nunca se venden."], 0.6, 0.6, 0.6)
		GameTooltip:Show()
	end)
	local function VendorKeys()
		local open = HUI.Vendor.open
		repair:SetShown(open)
		if open then
			local cost, can = GetRepairAllCost()
			local need = CanMerchantRepair and CanMerchantRepair() and can and cost and cost > 0
			repair:SetAlpha(need and 1 or 0.4)
		end
		if INV.frame:IsShown() then INV:UpdateFooter() end
	end
	HUI.Vendor.OnChange = VendorKeys
	-- Monedas (las marcadas «mostrar en la mochila»)
	self.curr = {}
	local prev
	for n = 1, 3 do
		local cur = CreateFrame("Frame", nil, f)
		cur:SetSize(70, 16)
		if prev then cur:SetPoint("LEFT", prev, "RIGHT", 6, 0) else cur:SetPoint("BOTTOMLEFT", PAD, 10) end
		cur.icon = cur:CreateTexture(nil, "ARTWORK")
		cur.icon:SetSize(14, 14)
		cur.icon:SetPoint("LEFT")
		cur.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		cur.text = HUI:CreateText(cur, 9, C.text, true)
		cur.text:SetPoint("LEFT", cur.icon, "RIGHT", 4, 0)
		cur:EnableMouse(true)
		cur:SetScript("OnEnter", function(self)
			if not self.id then return end
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			pcall(GameTooltip.SetCurrencyByID, GameTooltip, self.id)
			GameTooltip:Show()
		end)
		cur:SetScript("OnLeave", GameTooltip_Hide)
		cur:Hide()
		self.curr[n] = cur
		prev = cur
	end
	local line = HUI:CreateLine(f)
	line:SetPoint("BOTTOMLEFT", PAD, FOOT2 - 4)
	line:SetPoint("BOTTOMRIGHT", -PAD, FOOT2 - 4)
	VendorKeys()
end

---------------------------------------------------------------------------
-- PERSONALIZAR: sale a la izquierda de la ventana
---------------------------------------------------------------------------
function INV:TogglePanel(force)
	if not self.panel then self:BuildPanel() end
	local show = force or not self.panel:IsShown()
	self.panel:SetShown(show)
	if self.customKey then self.customKey:SetOn(show) end
	if show then self:FillPanel() end
end

function INV:BuildPanel()
	local p = CreateFrame("Frame", nil, self.frame)
	p:SetPoint("TOPRIGHT", self.frame, "TOPLEFT", -6, 0)
	p:SetWidth(250)
	p:EnableMouse(true)
	HUI:CreateBackground(p)
	HUI:CreateBorder(p)
	if HUI.isMinimal then
		HUI:Slice(p.huiBg, "round_s_fill.tga", 8)
		p.huiBg:SetVertexColor(0, 0, 0, 0.82)
		for _, l in ipairs(p.huiBorder or {}) do l:Hide() end
		for _, t in ipairs(p.huiTactile or {}) do t:SetAlpha(0) end
	end
	p.title = HUI:CreateText(p, 11, C.text, true)
	p.title:SetPoint("TOPLEFT", 10, -10)
	p.title:SetText(L["PERSONALIZAR"])
	local close = HeaderKey(p, 18, "×", L["Cerrar"], function() INV:TogglePanel(false) end)
	close:SetPoint("TOPRIGHT", -6, -6)
	p.rows = {}
	p:Hide()
	self.panel = p
end

function INV:FillPanel()
	local p = self.panel
	if not (p and p:IsShown()) then return end
	for _, r in ipairs(p.rows) do r:Hide() end
	local i, y = 0, -32
	local function Row()
		i = i + 1
		local r = p.rows[i]
		if not r then
			r = CreateFrame("Frame", nil, p)
			r:SetSize(230, 22)
			r.label = HUI:CreateText(r, 10, C.text, true)
			r.label:SetPoint("LEFT", 0, 0)
			r.label:SetJustifyH("LEFT")
			r.keys = {}
			p.rows[i] = r
		end
		for _, k in ipairs(r.keys) do k:Hide() end
		r.label:SetTextColor(unpack(C.text))
		r.label:SetWidth(150)
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", 10, y)
		r:Show()
		y = y - 24
		return r
	end
	local function Key(r, n, w, text, tip, fn)
		local k = r.keys[n]
		if not k then
			k = HeaderKey(r, w, text, tip or text, function() fn() end)
			r.keys[n] = k
		end
		k:SetWidth(w)
		k.text:SetText(text)
		k:SetScript("OnClick", function() HUI:Sound("click") fn() end)
		k:ClearAllPoints()
		if n == 1 then k:SetPoint("RIGHT", r, "RIGHT", 0, 0) else k:SetPoint("RIGHT", r.keys[n - 1], "LEFT", -3, 0) end
		k:Show()
		return k
	end
	local function Title(text)
		local r = Row()
		r.label:SetText(text)
		r.label:SetTextColor(unpack(C.dim))
		r.label:SetWidth(230)
	end
	Title(L["CATEGORÍAS"])
	for _, key in ipairs(self:TopOrder()) do
		local t = TOP_BY[key]
		local r = Row()
		r.label:SetWidth(140)
		r.label:SetText(self:TopLabel(key))
		local hiddenNow = self:TopHidden(key)
		if hiddenNow then r.label:SetTextColor(unpack(C.dim)) end
		if t.fixed or t.noHide then
			Key(r, 1, 34, "—", L["Siempre visible"], function() end)
		else
			Key(r, 1, 34, hiddenNow and L["NO"] or L["SÍ"], L["Mostrar u ocultar (sus objetos van a Varios)"],
				function() INV:SetTopHidden(key, not hiddenNow) end)
		end
		if not t.fixed then
			Key(r, 2, 18, "▼", L["Bajar"], function() INV:MoveTop(key, 1) end)
			Key(r, 3, 18, "▲", L["Subir"], function() INV:MoveTop(key, -1) end)
		end
	end
	y = y - 6
	Title(L["OPCIONES"])
	local function Set(k, v) IDB()[k] = v INV:Relayout() INV:FillPanel() end
	local r = Row()
	r.label:SetText(L["VISTA"])
	Key(r, 1, 90, self.VIEW_LABEL[self:View()], L["Cambiar de vista"], function()
		local cur, nxt = self:View(), "compact"
		for j, v in ipairs(self.VIEWS) do if v == cur then nxt = self.VIEWS[j % #self.VIEWS + 1] end end
		Set("view", nxt)
	end)
	r = Row()
	r.label:SetText(L["POR CATEGORÍAS"])
	Key(r, 1, 40, Opt("categories", true) and L["SÍ"] or L["NO"], L["Por categorías o en el orden de las bolsas"],
		function() Set("categories", not Opt("categories", true)) end)
	r = Row()
	r.label:SetText(L["MANTENER ORDEN AL SACAR"])
	Key(r, 1, 40, Opt("hold", true) and L["SÍ"] or L["NO"], L["Con la ventana abierta, los huecos no se reacomodan hasta cerrarla"],
		function() Set("hold", not Opt("hold", true)) end)
	r = Row()
	r.label:SetText(L["VENDER BASURA AL ABRIR VENDEDOR"])
	r.label:SetWidth(180)
	local auto = not (HUI.db.vendor and HUI.db.vendor.autoSell == false)
	Key(r, 1, 40, auto and L["SÍ"] or L["NO"], L["Vender la basura al abrir un vendedor"], function()
		HUI.db.vendor = HUI.db.vendor or {}
		HUI.db.vendor.autoSell = not auto
		INV:FillPanel()
	end)
	r = Row()
	r.label:SetText(L["COLUMNAS"])
	Key(r, 1, 18, "+", "+", function() Set("cols", math.min(24, Opt("cols", 12) + 1)) end)
	Key(r, 2, 30, tostring(Opt("cols", 12)), L["COLUMNAS"], function() end)
	Key(r, 3, 18, "−", "−", function() Set("cols", math.max(6, Opt("cols", 12) - 1)) end)
	r = Row()
	r.label:SetText(L["TAMAÑO CASILLA"])
	Key(r, 1, 18, "+", "+", function() Set("slot", math.min(56, (Opt("slot", SIZE)) + 2)) end)
	Key(r, 2, 30, tostring(Opt("slot", SIZE)), L["TAMAÑO CASILLA"], function() end)
	Key(r, 3, 18, "−", "−", function() Set("slot", math.max(26, (Opt("slot", SIZE)) - 2)) end)
	r = Row()
	r.label:SetText(L["RESTABLECER CATEGORÍAS"])
	r.label:SetWidth(160)
	Key(r, 1, 50, "OK", L["Orden, nombres y visibilidad de serie"], function()
		local db = IDB()
		db.catOrder, db.names, db.hide = nil, nil, nil
		INV:Relayout()
		INV:FillPanel()
	end)
	local note = p.note or HUI:CreateText(p, 8, C.dim)
	p.note = note
	note:SetWordWrap(true)
	note:SetWidth(230)
	note:SetJustifyH("LEFT")
	note:ClearAllPoints()
	note:SetPoint("TOPLEFT", 10, y - 6)
	note:SetText(L["Monedas del pie: las que marques en la pestaña Monedas (mostrar en la mochila). Fijar, proteger, basura y acciones rápidas: iconos de la cabecera."])
	p:SetHeight(-y + 16 + (note:GetStringHeight() or 30))
end


-- Piezas compartidas con BK-1 (banco)
INV.SkinButton, INV.Categorize, INV.CATS, INV.QualityColor = SkinButton, Categorize, CATS, QualityColor
INV.METRICS = { SIZE = SIZE, GAP = GAP, PAD = PAD, HEAD_H = HEAD_H, FOOT_H = FOOT_H, SECT_H = SECT_H }

-- MANTENER ORDEN AL SACAR: con la ventana abierta, si solo se vaciaron
-- casillas (vender, usar, tirar) no se recoloca nada: el hueco queda donde
-- estaba. Si entra algo nuevo o cambia una bolsa, se recoloca todo.
function INV:Refresh()
	if not (self.frame and self.frame:IsShown()) then self.dirty = true return end
	if Opt("hold", true) and self.holdSig and not self.needFull then
		local changed, total = false, 0
		for _, bag in ipairs((Bags())) do
			local n = C_Container.GetContainerNumSlots(bag) or 0
			total = total + n
			for slot = 1, n do
				local b = self.buttons[bag] and self.buttons[bag][slot]
				local info = C_Container.GetContainerItemInfo(bag, slot)
				local id = info and info.itemID or false
				if not b or (id and self.holdSig[b] ~= id) then changed = true break end
			end
			if changed then break end
		end
		if total ~= self.holdTotal then changed = true end
		if not changed then
			self:UpdateAll()
			self:UpdateFooter()
			return
		end
	end
	self:Layout()
end

-- Actualización ligera (bloqueo/cooldown/búsqueda) sin recolocar
function INV:UpdateAll()
	if not (self.frame and self.frame:IsShown()) then return end
	local owner = GameTooltip:GetOwner()
	for _, list in pairs(self.buttons) do
		for _, b in pairs(list) do
			if b:IsShown() then
				local free = b.huiFree:GetText()
				self:UpdateButton(b, owner)
				if free and free ~= "" then b.huiFree:SetText(free) end
			end
		end
	end
	self:ApplyModeVisuals()
end

---------------------------------------------------------------------------
-- Sincronía con las bolsas de Blizzard (ocultas)
---------------------------------------------------------------------------
local function BlizzardBagsOpen()
	if ContainerFrameCombinedBags and ContainerFrameCombinedBags:IsShown() then return true end
	for i = 1, 13 do
		local f = _G["ContainerFrame" .. i]
		if f and f:IsShown() then
			local id = f:GetID()
			if id and id >= 0 and id <= 5 then return true end
		end
	end
	return false
end

function INV:Sync()
	if not self.frame then return end
	local open = BlizzardBagsOpen()
	if open and not self.frame:IsShown() then
		self.frame:Show()
	elseif not open and self.frame:IsShown() then
		self.syncing = true
		self.frame:Hide()
		self.syncing = false
	end
end

function INV:ParkBlizzard()
	if ContainerFrameCombinedBags then ContainerFrameCombinedBags:SetParent(hidden) end
	for i = 1, 13 do
		local f = _G["ContainerFrame" .. i]
		if f then f:SetParent(hidden) end
	end
end

-- Tecla de icono de la cabecera (con estado encendido)
local function IconKey(parent, icon, tip, onClick)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(22, 18)
	b.bg = HUI:CreateBackground(b, C.bgHi)
	HUI:CreateBorder(b)
	b.icon = HUI:CreateIcon(b, icon, 12, C.text, "OVERLAY")
	b.icon:SetPoint("CENTER")
	function b:SetOn(on)
		self.on = on
		self.icon:SetVertexColor(unpack(on and C.accent or C.text))
		for _, l in ipairs(self.huiBorder or {}) do l:SetVertexColor(unpack(on and C.accent or C.border)) end
		if self.bg then self.bg:SetVertexColor(unpack(on and { C.accent[1], C.accent[2], C.accent[3], 0.22 } or C.bgHi)) end
	end
	b:SetScript("OnClick", function(self, ...) HUI:Sound("click") onClick(self, ...) end)
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		if type(tip) == "function" then tip() else GameTooltip:AddLine(tip, 1, 1, 1) end
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", GameTooltip_Hide)
	return b
end

function INV:Build()
	HUI.db.inventory = HUI.db.inventory or {}
	self.buttons, self.holders, self.headers = {}, {}, {}

	local f = HUI:CreatePanel("Enso_Inventory", UIParent, { code = "BG-1", title = "Inventory" })
	f:SetFrameStrata("HIGH")
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:SetMovable(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local p, _, rp, x, y = self:GetPoint(1)
		HUI.db.inventory.pos = { p, rp, x, y }
	end)
	local pos = HUI.db.inventory.pos
	if type(pos) == "table" and pos[1] then
		f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
	else
		f:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -20, 260)
	end
	f:SetScale(((HUI.db.style and HUI.db.style.uiScale) or 1) * Opt("scale", 1))
	-- MINIMAL: un velo negro redondeado, sin marco
	if HUI.isMinimal and f.huiBg then
		HUI:Slice(f.huiBg, "round_s_fill.tga", 8)
		f.huiBg:SetVertexColor(0, 0, 0, 0.82)
		for _, l in ipairs(f.huiBorder or {}) do l:Hide() end
		for _, t in ipairs(f.huiTactile or {}) do t:SetAlpha(0) end
	end
	f:Hide()
	tinsert(UISpecialFrames, "Enso_Inventory")
	self.frame = f
	self.content = CreateFrame("Frame", nil, f)
	self.content:SetAllPoints()
	self:BuildBagBar(f)
	self:BuildSide(f)
	self:BuildListHead(f)
	self:BuildModes(f)
	self:BuildFooter(f)

	-- Cabecera (de derecha a izquierda): × · personalizar · vista · ordenar ·
	-- basura · acciones rápidas · proteger · fijar · buscar · ocupadas
	local close = HeaderKey(f, 18, "×", L["Cerrar"], function() f:Hide() end)
	close:SetPoint("TOPRIGHT", -6, -8)
	local custom = IconKey(f, "settings", L["Personalizar: categorías, vista y opciones"], function() INV:TogglePanel() end)
	custom:SetPoint("RIGHT", close, "LEFT", -4, 0)
	self.customKey = custom
	local view = HeaderKey(f, 78, self.VIEW_LABEL[self:View()], L["Vista: compacta, cuadrícula o lista"], function(k)
		local cur, nxt = INV:View(), "compact"
		for j, v in ipairs(INV.VIEWS) do if v == cur then nxt = INV.VIEWS[j % #INV.VIEWS + 1] end end
		HUI.db.inventory.view = nxt
		if not Opt("categories", true) then HUI.db.inventory.categories = true end
		k.text:SetText(INV.VIEW_LABEL[nxt])
		INV:Relayout()
		INV:FillPanel()
	end)
	view:SetPoint("RIGHT", custom, "LEFT", -4, 0)
	self.viewKey = view
	local sort = IconKey(f, "layers", L["Ordenar las bolsas"], function()
		if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
		if C_Container.SortBags then C_Container.SortBags() end
	end)
	sort:SetPoint("RIGHT", view, "LEFT", -6, 0)
	self.modeKeys = {}
	local prev = sort
	for _, m in ipairs({
		{ "junk", "coins", L["Marcar como basura (se vende con la basura)"] },
		{ "quick", "sparkles", L["Acciones rápidas: abrir, desencantar, prospectar, moler"] },
		{ "protect", "lock", L["Proteger: nunca se vende ni se borra"] },
		{ "pin", "map_pin", L["Fijar arriba"] },
	}) do
		local k = IconKey(f, m[2], m[3], function() INV:SetMode(m[1]) end)
		k:SetPoint("RIGHT", prev, "LEFT", -3, 0)
		self.modeKeys[m[1]] = k
		prev = k
	end
	if HUI.modules.Workshop and not (HUI.db.workshop and HUI.db.workshop.enabled == false) then
		local k = IconKey(f, "hammer", L["Taller: desencantar en cadena y cola de recetas"], function() HUI.modules.Workshop:Open() end)
		k:SetPoint("RIGHT", prev, "LEFT", -3, 0)
		prev = k
	end

	local search = CreateFrame("EditBox", nil, f)
	search:SetSize(125, 18)
	search:SetPoint("RIGHT", prev, "LEFT", -8, 0)
	search:SetAutoFocus(false)
	search:SetFont(M.font, HUI:FS(10), "")
	search:SetTextColor(unpack(C.text))
	search:SetTextInsets(6, 6, 0, 0)
	HUI:CreateBackground(search, C.bgHi)
	HUI:CreateBorder(search)
	local ph = HUI:CreateText(search, 9, C.dim)
	ph:SetPoint("LEFT", 6, 0)
	ph:SetText(L["BUSCAR..."])
	search:SetScript("OnTextChanged", function(self)
		local t = self:GetText()
		ph:SetShown(t == "")
		C_Container.SetItemSearch(t)
	end)
	search:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
	search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	self.search = search
	self.countText = HUI:CreateText(f, 9, C.dim, true)
	self.countText:SetPoint("RIGHT", search, "LEFT", -8, 0)

	f:SetScript("OnShow", function()
		HUI:Sound("open")
		INV.viewKey.text:SetText(INV.VIEW_LABEL[INV:View()])
		INV:Layout()
	end)
	f:SetScript("OnHide", function()
		search:SetText("")
		search:ClearFocus()
		INV.pinned, INV.hoverBag = nil, nil
		if INV.mode then INV:SetMode(nil) end
		if INV.catcher then INV.catcher:Hide() end
		if INV.quick and not InCombatLockdown() then INV.quick:Hide() end
		if C_NewItems and C_NewItems.ClearAll then C_NewItems.ClearAll() end
		-- Cerrado por nosotros (×, ESC): cerrar también las de Blizzard
		if not INV.syncing and BlizzardBagsOpen() then CloseAllBags() end
	end)

	-- Botones para todas las casillas actuales (fuera de combate)
	for _, bag in ipairs((Bags())) do
		for slot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do self:GetButton(bag, slot) end
	end

	self:ParkBlizzard()
	for _, name in ipairs({ "ToggleAllBags", "OpenAllBags", "CloseAllBags", "ToggleBackpack", "OpenBackpack",
		"CloseBackpack", "ToggleBag", "OpenBag", "CloseBag" }) do
		if _G[name] then hooksecurefunc(name, function() INV:Sync() end) end
	end

	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "BAG_UPDATE_DELAYED", "ITEM_LOCK_CHANGED", "BAG_UPDATE_COOLDOWN", "INVENTORY_SEARCH_UPDATE",
		"PLAYER_MONEY", "QUEST_ACCEPTED", "UNIT_QUEST_LOG_CHANGED", "MERCHANT_SHOW", "MERCHANT_CLOSED",
		"BAG_NEW_ITEMS_UPDATED", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "BAG_CONTAINER_UPDATE",
		"DELETE_ITEM_CONFIRM", "CURRENCY_DISPLAY_UPDATE",
		"SKILL_LINES_CHANGED") -- profesiones aprendidas u olvidadas: sus secciones
	ev:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_MONEY" or event == "CURRENCY_DISPLAY_UPDATE" then
			if INV.frame:IsShown() then INV:UpdateFooter() end
		elseif event == "DELETE_ITEM_CONFIRM" then
			-- Objeto protegido: se suelta del cursor y el diálogo se cierra solo
			local kind, id = GetCursorInfo()
			if kind == "item" and INV:IsProtected(id) then
				ClearCursor()
				HUI:Print(L["Objeto protegido: no se borra."])
			end
		elseif event == "PLAYER_REGEN_DISABLED" then
			if INV.catcher then INV.catcher:Hide() end
			if INV.quick then INV.quick:Hide() end
		elseif event == "ITEM_LOCK_CHANGED" or event == "BAG_UPDATE_COOLDOWN" or event == "INVENTORY_SEARCH_UPDATE"
			or event == "MERCHANT_SHOW" or event == "MERCHANT_CLOSED" then
			INV:UpdateAll()
		elseif event == "PLAYER_REGEN_ENABLED" then
			if INV.pendingCreate then INV.pendingCreate = false INV.needFull = true INV:Refresh() end
		else
			if event == "BAG_CONTAINER_UPDATE" or event == "SKILL_LINES_CHANGED" or event == "QUEST_ACCEPTED" then
				INV.needFull = true
			end
			INV:Refresh()
			if HUI.Vendor.open and HUI.Vendor.OnChange then HUI.Vendor.OnChange() end
		end
	end)
end


function INV:Enable()
	if InCombatLockdown() then
		local f = CreateFrame("Frame")
		f:RegisterEvent("PLAYER_REGEN_ENABLED")
		f:SetScript("OnEvent", function(self) self:UnregisterAllEvents() INV:Enable() end)
		return
	end
	self:Build()
	HUI:RegisterCommand("bags", L["abrir/cerrar la bolsa BG-1"], function() ToggleAllBags() end)
end

---------------------------------------------------------------------------
-- Vendedor: vender basura y reparar (automático al abrir el vendedor, y a
-- mano con las teclas SELL JUNK / REPAIR del pie de BG-1).
-- Va aparte del módulo de la bolsa: funciona aunque BG-1 esté desactivada.
---------------------------------------------------------------------------
local V = { open = false }
HUI.Vendor = V

local function VOpt(k, default)
	local db = HUI.db and HUI.db.vendor
	local v = db and db[k]
	if v == nil then return default end
	return v
end

local function Money(c) return GetMoneyString(math.max(0, c or 0), true) end

-- Lista de basura vendible: { {bag, slot, value}, ... }, valor total
function V:Junk()
	local list, total = {}, 0
	local poor = (Enum.ItemQuality and Enum.ItemQuality.Poor) or 0
	for _, bag in ipairs((Bags())) do
		for slot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			-- (gris o marcado como basura en BG-1; los protegidos, nunca)
			local inv = HUI.modules.Inventory
			local id = info and info.itemID
			local marked = id and inv and inv.IsJunkMarked and inv:IsJunkMarked(id)
			local prot = id and inv and inv.IsProtected and inv:IsProtected(id)
			if info and (info.quality == poor or marked) and not prot and not info.hasNoValue and not info.isLocked then
				local price = select(11, C_Item.GetItemInfo(info.itemID or info.hyperlink)) or 0
				local value = price * (info.stackCount or 1)
				list[#list + 1] = { bag, slot, value }
				total = total + value
			end
		end
	end
	return list, total
end

-- Venta por tandas (el servidor descarta peticiones si van todas de golpe);
-- repasa hasta que no quede basura o se cierre el vendedor.
function V:SellJunk(manual)
	if not self.open then
		if manual then HUI:Print(L["Abre un vendedor para vender la basura."]) end
		return
	end
	if self.selling then return end
	local list, value = self:Junk()
	if #list == 0 then
		if manual then HUI:Print(L["No hay basura que vender."]) end
		return
	end
	self.selling = true
	local sold, gained, passes = 0, 0, 0
	local function Pass()
		if not V.open then V.selling = false return end
		passes = passes + 1
		local items = V:Junk()
		if #items == 0 or passes > 12 then
			V.selling = false
			if sold > 0 then
				HUI:Print(string.format(L["Basura vendida: %d objeto%s · %s"], sold, sold == 1 and "" or "s", Money(gained)))
			end
			if V.OnChange then V.OnChange() end
			return
		end
		for i = 1, math.min(10, #items) do
			local it = items[i]
			C_Container.UseContainerItem(it[1], it[2])
			sold, gained = sold + 1, gained + it[3]
		end
		C_Timer.After(0.35, Pass)
	end
	Pass()
end

function V:Repair(manual)
	if not (self.open and CanMerchantRepair and CanMerchantRepair()) then
		if manual then HUI:Print(L["Este vendedor no repara."]) end
		return
	end
	local cost, can = GetRepairAllCost()
	if not can or not cost or cost <= 0 then
		if manual then HUI:Print(L["No hay nada que reparar."]) end
		return
	end
	-- Banco de hermandad: el servidor paga lo que cubra el permiso y el resto
	-- sale de tu oro (como el botón de Blizzard)
	local guild = VOpt("guildRepair", true) and IsInGuild() and CanGuildBankRepair and CanGuildBankRepair()
	if guild then
		RepairAllItems(true)
		HUI:Print(L["Reparado: "] .. Money(cost) .. L[" (banco de hermandad primero)"])
	elseif GetMoney() >= cost then
		RepairAllItems()
		HUI:Print(L["Reparado: "] .. Money(cost))
	else
		HUI:Print(L["|cffff2a1aNo te alcanza el oro para reparar ("] .. Money(cost) .. ").|r")
		return
	end
	C_Timer.After(0.5, function() if V.OnChange then V.OnChange() end end)
end

do
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("MERCHANT_SHOW")
	ev:RegisterEvent("MERCHANT_CLOSED")
	ev:SetScript("OnEvent", function(_, event)
		if HUI:Waiting() then return end
		V.open = event == "MERCHANT_SHOW"
		if V.open then
			if VOpt("autoRepair", true) then V:Repair() end
			-- La basura un poco después: los datos de los objetos y el cobro
			-- de la reparación ya han llegado
			if VOpt("autoSell", true) then C_Timer.After(0.6, function() V:SellJunk() end) end
		end
		if V.OnChange then V.OnChange() end
	end)
end
