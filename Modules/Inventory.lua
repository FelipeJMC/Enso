-- HardwareUI · BG-1 Bolsa propia (todas las bolsas en una ventana)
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
	local out = { { key = "new", label = "NEW" } }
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
-- Botones
---------------------------------------------------------------------------
local function SkinButton(b)
	b:SetSize(SIZE, SIZE)
	local icon = b.icon or b.Icon or _G[b:GetName() .. "IconTexture"]
	if icon then
		for i = icon:GetNumMaskTextures(), 1, -1 do icon:RemoveMaskTexture(icon:GetMaskTexture(i)) end
		icon:ClearAllPoints()
		icon:SetPoint("TOPLEFT", 1, -1)
		icon:SetPoint("BOTTOMRIGHT", -1, 1)
		icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	end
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
		b.Cooldown:SetPoint("TOPLEFT", 1, -1)
		b.Cooldown:SetPoint("BOTTOMRIGHT", -1, 1)
	end

	local bg = b:CreateTexture(nil, "BACKGROUND", nil, -8)
	bg:SetAllPoints()
	bg:SetTexture(M.white)
	bg:SetVertexColor(unpack(C.bgHi))
	HUI:CreateBorder(b)
	local ins = 2

	local count = b.Count or _G[b:GetName() .. "Count"]
	if count then
		count:SetFont(M.fontBold, HUI:FS(11), "OUTLINE")
		count:ClearAllPoints()
		count:SetPoint("BOTTOMRIGHT", -ins, ins)
	end
	-- Nivel de objeto (equipo) arriba a la izquierda
	b.huiLevel = b:CreateFontString(nil, "OVERLAY")
	b.huiLevel:SetFont(M.fontBold, HUI:FS(10), "OUTLINE")
	b.huiLevel:SetPoint("TOPLEFT", ins, -ins)
	-- Objeto nuevo: punto de acento
	b.huiNew = b:CreateTexture(nil, "OVERLAY", nil, 7)
	b.huiNew:SetSize(6, 6)
	b.huiNew:SetPoint("TOPRIGHT", -3, -3)
	b.huiNew:SetTexture(M.white)
	b.huiNew:SetVertexColor(unpack(C.accent))
	b.huiNew:Hide()
	-- Casillas libres agrupadas: número grande en el centro
	b.huiFree = b:CreateFontString(nil, "OVERLAY")
	b.huiFree:SetFont(M.fontBold, HUI:FS(12), "OUTLINE")
	b.huiFree:SetPoint("CENTER")
	b.huiFree:SetTextColor(unpack(C.dim))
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
	b = CreateFrame("ItemButton", "HardwareUI_Bag" .. bag .. "_" .. slot, holder, "ContainerFrameItemButtonTemplate")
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
	return info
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

function INV:Layout()
	if not self.frame then return end
	local cols = Opt("cols", 12)
	local SIZE, GAP = self:Metrics()
	local useCats = Opt("categories", true)
	local owner = GameTooltip:GetOwner()
	local bags, reagentBag = Bags()

	local sections, order = {}, useCats and self:Sections() or {}
	for _, c in ipairs(order) do sections[c.key] = {} end
	local infoOf = {}
	local plain, free, freeReagent = {}, {}, {}
	local total, used = 0, 0
	local usedBy, totals = {}, {}

	for _, bag in ipairs(bags) do
		local n = C_Container.GetContainerNumSlots(bag) or 0
		totals[bag], usedBy[bag] = n, 0
		for slot = 1, n do
			local b = self:GetButton(bag, slot)
			if b then
				total = total + 1
				local info = self:UpdateButton(b, owner)
				if info and info.itemID then
					used = used + 1
					usedBy[bag] = usedBy[bag] + 1
					if useCats then
						infoOf[b] = info
						local key = Categorize(bag, slot, info, reagentBag)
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

	self:FindUpgrades(bags, reagentBag)

	-- nunca más angosta que la cabecera (buscar, CAT, SORT) y el pie
	local w = math.max(400, PAD * 2 + cols * (SIZE + GAP) - GAP)
	local y = -(HEAD_H + 4 + BAR_H)
	for _, h in ipairs(self.headers) do
		h:Hide()
		h.line:Hide()
		if h.btn then h.btn:Hide() h.chev:Hide() end
	end
	local hi = 0
	local placed = {}

	local function Grid(list)
		for i, b in ipairs(list) do
			local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
			b:ClearAllPoints()
			b:SetSize(SIZE, SIZE)
			b:SetPoint("TOPLEFT", self.frame, "TOPLEFT", PAD + col * (SIZE + GAP), y - row * (SIZE + GAP))
			b:Show()
			placed[b] = true
		end
		y = y - math.ceil(#list / cols) * (SIZE + GAP)
	end
	-- Cabecera de sección: con key, un clic la pliega / despliega (la flecha
	-- de la derecha apunta abajo abierta y a la derecha plegada)
	local collapsed = (HUI.db.inventory and HUI.db.inventory.collapsed) or {}
	local function Header(text, key)
		hi = hi + 1
		local h = self.headers[hi]
		if not h then
			h = HUI:CreateText(self.frame, 9, C.dim, true)
			h.line = HUI:CreateLine(self.frame)
			h.chev = HUI:CreateIcon(self.frame, "chevron_down", 10, C.dim, "OVERLAY")
			h.btn = CreateFrame("Button", nil, self.frame)
			h.btn:SetScript("OnClick", function(btn)
				if not btn.key then return end
				HUI.db.inventory = HUI.db.inventory or {}
				local db = HUI.db.inventory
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
		h:ClearAllPoints()
		h:SetPoint("TOPLEFT", PAD, y - 3)
		h:SetText(text)
		h.chev:ClearAllPoints()
		h.chev:SetPoint("RIGHT", self.frame, "TOPRIGHT", -PAD, y - 3 - 5)
		h.chev:SetRotation(key and collapsed[key] and math.pi / 2 or 0)
		h.chev:SetShown(key ~= nil)
		h.line:ClearAllPoints()
		h.line:SetPoint("LEFT", h, "RIGHT", 6, 0)
		h.line:SetPoint("RIGHT", self.frame, "RIGHT", key and -(PAD + 14) or -PAD, 0)
		h.btn.key = key
		h.btn:ClearAllPoints()
		h.btn:SetPoint("TOPLEFT", self.frame, "TOPLEFT", PAD, y)
		h.btn:SetPoint("BOTTOMRIGHT", self.frame, "TOPRIGHT", -PAD, y - SECT_H)
		h.btn:Show()
		h:Show()
		h.line:Show()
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
		t:SetPoint("TOPLEFT", PAD + 6, y - 1)
		t:SetText(text)
		t:SetAlpha(0.8)
		t:Show()
		y = y - 13
	end

	if useCats then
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
		if free[1] then
			Header("FREE")
			Grid({ free[1] })
			free[1].huiFree:SetText(#free)
		end
		if freeReagent[1] then freeReagent[1].huiFree:SetText(#freeReagent) end
	else
		Grid(plain)
	end

	-- Ocultar lo no colocado
	for _, list in pairs(self.buttons) do
		for _, b in pairs(list) do
			if not placed[b] then b:Hide() end
		end
	end

	self.frame:SetSize(w, -y + FOOT_H + 6)
	-- LETRA (HUB-1 > BAGS): solo si cambió o hay casillas nuevas
	local fm = Opt("font", 1)
	if self.fontApplied ~= fm or (self.fontDirty and fm ~= 1) then
		HUI:ApplyFontScale(self.frame, fm)
		self.fontApplied, self.fontDirty = fm, false
	end
	self.freeText:SetFormattedText("FREE  %d / %d", total - used, total)
	self.goldText:SetText(GetMoneyString(GetMoney(), true))
	self:UpdateBagBar(usedBy, totals)
	self:ApplyHighlight()
	self.dirty = false
end

-- Piezas compartidas con BK-1 (banco)
INV.SkinButton, INV.Categorize, INV.CATS, INV.QualityColor = SkinButton, Categorize, CATS, QualityColor
INV.METRICS = { SIZE = SIZE, GAP = GAP, PAD = PAD, HEAD_H = HEAD_H, FOOT_H = FOOT_H, SECT_H = SECT_H }

function INV:Refresh()
	if self.frame and self.frame:IsShown() then self:Layout() else self.dirty = true end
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
		scanTip = CreateFrame("GameTooltip", "HardwareUI_BagScanTip", nil, "GameTooltipTemplate")
		slotsPat = SlotsPattern()
	end
	scanTip:SetOwner(WorldFrame, "ANCHOR_NONE")
	scanTip:ClearLines()
	local n
	if pcall(scanTip.SetBagItem, scanTip, bag, slot) then
		for i = 2, math.min(scanTip:NumLines() or 0, 8) do
			local fs = _G["HardwareUI_BagScanTipTextLeft" .. i]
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
	local bar = CreateFrame("Frame", nil, f)
	bar:SetPoint("TOPLEFT", PAD, -(HEAD_H + 4))
	bar:SetPoint("TOPRIGHT", -PAD, -(HEAD_H + 4))
	bar:SetHeight(BAR_H - 6)
	self.bagBar = bar
	local label = HUI:CreateText(bar, 9, C.dim, true)
	label:SetPoint("LEFT", 0, 0)
	label:SetText("BAGS")
	local line = HUI:CreateLine(bar)
	line:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 0, -3)
	line:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, -3)

	self.bagSlots = {}
	local x = 40
	local bags, reagent = Bags()
	for _, bag in ipairs(bags) do
		if bag == reagent or bag == 1 then x = x + 8 end -- la mochila y la de componentes, aparte
		local s = self:BagSlot(bar, bag)
		s:SetPoint("LEFT", bar, "LEFT", x, 1)
		x = x + BSLOT + 4
		self.bagSlots[#self.bagSlots + 1] = s
	end

	local key = INV.HeaderKey(bar, 84, L["EQUIPAR"], "", function() INV:EquipBag(INV.upTarget) end)
	key:SetPoint("RIGHT", bar, "RIGHT", 0, 1)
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

function INV:Build()
	HUI.db.inventory = HUI.db.inventory or {}
	self.buttons, self.holders, self.headers = {}, {}, {}

	local f = HUI:CreatePanel("HardwareUI_Inventory", UIParent, { code = "BG-1", title = "Inventory" })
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
	f:Hide()
	tinsert(UISpecialFrames, "HardwareUI_Inventory")
	self.frame = f
	self.content = CreateFrame("Frame", nil, f)
	self.content:SetAllPoints()
	self:BuildBagBar(f)

	-- Cabecera: buscar · CAT · SORT · ×
	local close = HeaderKey(f, 18, "×", L["Cerrar"], function() f:Hide() end)
	close:SetPoint("TOPRIGHT", -6, -6)
	local sort = HeaderKey(f, 42, "SORT", L["Ordenar las bolsas"], function()
		if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
		if C_Container.SortBags then C_Container.SortBags() end
	end)
	sort:SetPoint("RIGHT", close, "LEFT", -4, 0)
	local cat = HeaderKey(f, 36, "CAT", L["Ver por categorías / en orden de bolsa"], function()
		HUI.db.inventory.categories = not Opt("categories", true)
		INV:Layout()
	end)
	cat:SetPoint("RIGHT", sort, "LEFT", -4, 0)
	self.catKey = cat

	local search = CreateFrame("EditBox", nil, f)
	search:SetSize(150, 18)
	search:SetPoint("RIGHT", cat, "LEFT", -6, 0)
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

	-- Pie: libres y oro
	self.freeText = HUI:CreateText(f, 9, C.dim, true)
	self.freeText:SetPoint("BOTTOMLEFT", PAD, 9)
	self.goldText = HUI:CreateText(f, 10, C.text, true)
	self.goldText:SetPoint("BOTTOMRIGHT", -PAD, 9)

	-- Vendedor abierto: SELL JUNK · REPAIR (por si lo automático no saltó)
	local repair = HeaderKey(f, 54, "REPAIR", L["Reparar todo"], function() HUI.Vendor:Repair(true) end)
	repair:SetPoint("RIGHT", self.goldText, "LEFT", -10, 0)
	local sell = HeaderKey(f, 70, "SELL JUNK", L["Vender la basura (gris)"], function() HUI.Vendor:SellJunk(true) end)
	sell:SetPoint("RIGHT", repair, "LEFT", -4, 0)
	-- Tooltips con el importe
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
		GameTooltip:Show()
	end)
	local function VendorKeys()
		local open = HUI.Vendor.open
		sell:SetShown(open)
		repair:SetShown(open)
		if open then
			local cost, can = GetRepairAllCost()
			local need = CanMerchantRepair and CanMerchantRepair() and can and cost and cost > 0
			repair:SetAlpha(need and 1 or 0.4)
			sell:SetAlpha(#(HUI.Vendor:Junk()) > 0 and 1 or 0.4)
		end
	end
	HUI.Vendor.OnChange = VendorKeys
	VendorKeys()

	f:SetScript("OnShow", function()
		HUI:Sound("open")
		INV:Layout()
	end)
	f:SetScript("OnHide", function()
		search:SetText("")
		search:ClearFocus()
		INV.pinned, INV.hoverBag = nil, nil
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
		"BAG_NEW_ITEMS_UPDATED", "PLAYER_REGEN_ENABLED", "BAG_CONTAINER_UPDATE",
		"SKILL_LINES_CHANGED") -- profesiones aprendidas u olvidadas: sus secciones
	ev:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_MONEY" then
			if INV.frame:IsShown() then INV.goldText:SetText(GetMoneyString(GetMoney(), true)) end
		elseif event == "ITEM_LOCK_CHANGED" or event == "BAG_UPDATE_COOLDOWN" or event == "INVENTORY_SEARCH_UPDATE"
			or event == "MERCHANT_SHOW" or event == "MERCHANT_CLOSED" then
			INV:UpdateAll()
		elseif event == "PLAYER_REGEN_ENABLED" then
			if INV.pendingCreate then INV.pendingCreate = false INV:Refresh() end
		else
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
			if info and info.quality == poor and not info.hasNoValue and not info.isLocked then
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
