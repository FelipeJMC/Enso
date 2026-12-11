-- HardwareUI · BK-1 Banco propio (personaje y banda)
--
--  ● BK-1 BANK  [PERSONAJE][BANDA]          [ buscar... ] [DEP][SORT][BLIZZ][×]
--  [TODO][tab1][tab2][tab3]...
--  EQUIPMENT ─────────────────────────────── (TODO = por categorías)
--  [ ][ ][ ]...                              (una pestaña = todas sus casillas)
--  FREE 40/294                    BANDA 1.234g [+][-]          83,968g
--
-- Implementación propia (EllesmereUI es "todos los derechos reservados": solo
-- se estudió qué API usa). Los botones son los de Blizzard
-- (ContainerFrameItemButtonTemplate): sacar con clic derecho, arrastrar,
-- enlazar y tooltips funcionan igual. Con una pestaña elegida, el clic derecho
-- en BG-1 deposita en ESA pestaña (o en la banda si estás en BANDA).
--
-- El banco de Blizzard sigue abierto pero oculto (cambiarle el padre no cierra
-- la interacción; :Hide() sí la cerraría). BLIZZ lo muestra para lo que no
-- hacemos aquí: comprar pestañas y ajustes de pestaña (Retail).
--
-- Banco clásico (Forever): en el pie, fila BAGS con las casillas de bolsa del
-- banco: soltar una bolsa = equiparla o cambiarla · arrastrar = quitarla ·
-- clic = ver solo esa bolsa · la casilla "+" compra la siguiente (con precio).

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local BK = HUI:NewModule("Bank")

local hidden = CreateFrame("Frame")
hidden:Hide()

local INV -- Inventory.lua (cargado antes): casillas, categorías y teclas
local SIZE, GAP, PAD, SECT_H = 36, 4, 10, 18
local HEAD_H, TABS_H, FOOT_H, MAX_H = 30, 26, 28, 560

local BT = Enum.BankType
local CHAR_BAGS, ACCT_BAGS = {}, {}
if Enum.BagIndex then
	for i = 1, 9 do
		local id = Enum.BagIndex["CharacterBankTab_" .. i]
		if id then CHAR_BAGS[#CHAR_BAGS + 1] = id end
	end
	for i = 1, 5 do
		local id = Enum.BagIndex["AccountBankTab_" .. i]
		if id then ACCT_BAGS[#ACCT_BAGS + 1] = id end
	end
end
-- Cliente sin pestañas: banco clásico (contenedor -1 + bolsas de banco)
if #CHAR_BAGS == 0 then
	CHAR_BAGS[1] = BANK_CONTAINER or -1
	local first = (NUM_BAG_SLOTS or 4) + 1
	for i = first, first + (NUM_BANKBAGSLOTS or 7) - 1 do CHAR_BAGS[#CHAR_BAGS + 1] = i end
end

HUI.BANK_BAGS = { char = CHAR_BAGS, acct = ACCT_BAGS } -- ST-1 (objetos de alts)

local state = { kind = "char", tab = 0, warbandOnly = false }

-- Banco clásico: contenedor -1 + bolsas (sin pestañas de Retail)
local CLASSIC_BANK = not (Enum.BagIndex and Enum.BagIndex.CharacterBankTab_1)
local BSLOT = 20

---------------------------------------------------------------------------
-- Pestañas
---------------------------------------------------------------------------
local function NumSlots(bag) return C_Container.GetContainerNumSlots(bag) or 0 end

local function Tabs(kind)
	local bags = kind == "acct" and ACCT_BAGS or CHAR_BAGS
	local out = {}
	if kind == "acct" then
		if not (C_Bank and BT and BT.Account) then return out end
		if C_Bank.FetchBankLockedReason and C_Bank.FetchBankLockedReason(BT.Account) ~= nil then return out end
	end
	local data
	if C_Bank and C_Bank.FetchPurchasedBankTabData and BT then
		local ok, d = pcall(C_Bank.FetchPurchasedBankTabData, kind == "acct" and BT.Account or BT.Character)
		if ok then data = d end
	end
	for i, bag in ipairs(bags) do
		local n = NumSlots(bag)
		if n > 0 then
			local td = data and data[i]
			local name = td and td.name ~= "" and td.name
			if not name and C_Container.GetBagName then name = C_Container.GetBagName(bag) end
			local icon = td and td.icon
			if icon == 134400 then icon = nil end -- interrogación = sin icono: se muestra el número
			out[#out + 1] = { bag = bag, slots = n, name = name or ("TAB " .. i), icon = icon, index = i }
		end
	end
	return out
end

local function HasWarband()
	return not HUI.IS_FOREVER and #ACCT_BAGS > 0 and C_Bank and BT and BT.Account
		and (not C_Bank.CanViewBank or C_Bank.CanViewBank(BT.Account))
end

local function BankType()
	return BT and (state.kind == "acct" and BT.Account or BT.Character)
end

---------------------------------------------------------------------------
-- Casillas
---------------------------------------------------------------------------
function BK:GetButton(bag, slot)
	self.buttons[bag] = self.buttons[bag] or {}
	local b = self.buttons[bag][slot]
	if b then return b end
	if InCombatLockdown() then return nil end
	local holder = self.holders[bag]
	if not holder then
		holder = CreateFrame("Frame", nil, self.child)
		holder:SetID(bag)
		holder:SetAllPoints(self.child)
		self.holders[bag] = holder
	end
	b = CreateFrame("ItemButton", "HardwareUI_Bank" .. (bag < 0 and ("m" .. -bag) or bag) .. "_" .. slot, holder,
		"ContainerFrameItemButtonTemplate")
	b:SetID(slot)
	INV.SkinButton(b)
	self.buttons[bag][slot] = b
	return b
end

---------------------------------------------------------------------------
-- Depósito dirigido (clic derecho en BG-1 con una pestaña elegida)
---------------------------------------------------------------------------
local routed = setmetatable({}, { __mode = "k" }) -- fuera del botón: no ensuciar la plantilla

local function FreeSlot(bags)
	for _, bag in ipairs(bags) do
		for slot = 1, NumSlots(bag) do
			if not C_Container.GetContainerItemInfo(bag, slot) then return bag, slot end
		end
	end
end

function HUI.BankRoute(btn, button)
	if button ~= "RightButton" or IsModifierKeyDown() then return end
	if not (BK.frame and BK.frame:IsShown()) then return end
	-- Personaje en TODO: lo decide Blizzard (como siempre)
	if state.kind == "char" and state.tab == 0 then return end
	local srcBag, srcSlot = btn:GetParent():GetID(), btn:GetID()
	if not C_Container.GetContainerItemInfo(srcBag, srcSlot) then return end
	-- ¿Se puede guardar en la banda?
	if state.kind == "acct" and C_Bank and C_Bank.IsItemAllowedInBankType and ItemLocation then
		local loc = ItemLocation:CreateFromBagAndSlot(srcBag, srcSlot)
		local ok, allowed = pcall(C_Bank.IsItemAllowedInBankType, BT.Account, loc)
		if ok and not allowed then return end
	end
	local targets = {}
	if state.tab ~= 0 then
		targets[1] = state.tab
	else
		for _, t in ipairs(Tabs(state.kind)) do targets[#targets + 1] = t.bag end
	end
	local bag, slot = FreeSlot(targets)
	if not bag then
		HUI:Print(L["BK-1: no queda sitio en "] .. (state.tab ~= 0 and L["esa pestaña"] or L["la banda"])
			.. L["; Blizzard lo guarda donde pueda."])
		return
	end
	ClearCursor()
	C_Container.PickupContainerItem(srcBag, srcSlot)
	C_Container.PickupContainerItem(bag, slot)
	routed[btn] = true
end

function HUI.BankRouteDone(btn)
	if routed[btn] then
		routed[btn] = nil
		ClearCursor()
	end
end

---------------------------------------------------------------------------
-- Disposición
---------------------------------------------------------------------------
function BK:Layout()
	if not (self.frame and self.frame:IsShown()) then return end
	local cols = (HUI.db.bank and HUI.db.bank.cols) or 14
	local owner = GameTooltip:GetOwner()
	local tabs = Tabs(state.kind)

	-- Pestaña elegida que ya no existe → TODO
	if state.tab ~= 0 then
		local found = false
		for _, t in ipairs(tabs) do if t.bag == state.tab then found = true end end
		if not found then state.tab = 0 end
	end
	self:LayoutTabs(tabs)

	local placed = {}
	local y = 0
	local hi = 0
	for _, h in ipairs(self.headers) do h:Hide() h.line:Hide() end
	local function Grid(list)
		for i, b in ipairs(list) do
			local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", self.child, "TOPLEFT", col * (SIZE + GAP), y - row * (SIZE + GAP))
			b:Show()
			placed[b] = true
		end
		y = y - math.ceil(#list / cols) * (SIZE + GAP)
	end
	local function Header(text)
		hi = hi + 1
		local h = self.headers[hi]
		if not h then
			h = HUI:CreateText(self.child, 9, C.dim, true)
			h.line = HUI:CreateLine(self.child)
			self.headers[hi] = h
		end
		h:ClearAllPoints()
		h:SetPoint("TOPLEFT", 0, y - 3)
		h:SetText(text)
		h.line:ClearAllPoints()
		h.line:SetPoint("LEFT", h, "RIGHT", 6, 0)
		h.line:SetPoint("RIGHT", self.child, "RIGHT", 0, 0)
		h:Show()
		h.line:Show()
		y = y - SECT_H
	end

	local total, used = 0, 0
	-- Las categorías de BG-1 (equipo por lugar, consumibles por tipo, una
	-- sección por profesión tuya...): INV:Sections / INV.RenderSections
	local sections, free = {}, {}
	local order, infoOf = INV:Sections(), {}
	for _, c in ipairs(order) do sections[c.key] = {} end
	local single = {}
	for _, t in ipairs(tabs) do
		for slot = 1, t.slots do
			local b = self:GetButton(t.bag, slot)
			if b then
				total = total + 1
				local info = INV:UpdateButton(b, owner)
				if info and info.itemID then used = used + 1 end
				if state.tab == t.bag then
					single[#single + 1] = b
				elseif state.tab == 0 then
					if info and info.itemID then
						local cat = INV.Categorize(t.bag, slot, info, nil)
						if cat == "new" then cat = "other" end
						infoOf[b] = info
						table.insert(sections[cat] or sections.other, b)
					else
						free[#free + 1] = b
					end
				end
			else
				self.pendingCreate = true
			end
		end
	end

	if #tabs == 0 then
		self.emptyText:SetText(state.kind == "acct" and L["BANCO DE BANDA NO DISPONIBLE · USA BLIZZ PARA COMPRAR PESTAÑAS"]
			or L["SIN PESTAÑAS · PULSA BLIZZ PARA ACTIVAR / COMPRAR LA PRIMERA"])
		self.emptyText:Show()
		y = -40
	else
		self.emptyText:Hide()
		if state.tab ~= 0 then
			Grid(single)
		else
			INV.RenderSections(order, sections, infoOf, { Header = Header, Sub = Header, Grid = Grid })
			if free[1] then
				Header("FREE")
				Grid({ free[1] })
				free[1].huiFree:SetText(#free)
			end
		end
	end

	for _, list in pairs(self.buttons) do
		for _, b in pairs(list) do
			if not placed[b] then b:Hide() end
		end
	end

	local w = cols * (SIZE + GAP) - GAP
	local contentH = math.max(40, -y)
	self.child:SetSize(w, contentH)
	local viewH = math.min(contentH, MAX_H)
	self.scroll:SetHeight(viewH)
	self.frame:SetSize(w + PAD * 2 + 8, HEAD_H + TABS_H + viewH + FOOT_H + 8)
	local maxScroll = math.max(0, contentH - viewH)
	if self.scroll:GetVerticalScroll() > maxScroll then self.scroll:SetVerticalScroll(maxScroll) end

	self.freeText:SetFormattedText("FREE  %d / %d", total - used, total)
	self:UpdateBagSlots()
	self:UpdateFooter()
	self.dirty = false
end

function BK:UpdateAll()
	if not (self.frame and self.frame:IsShown()) then return end
	local owner = GameTooltip:GetOwner()
	for _, list in pairs(self.buttons) do
		for _, b in pairs(list) do
			if b:IsShown() then
				local free = b.huiFree:GetText()
				INV:UpdateButton(b, owner)
				if free and free ~= "" then b.huiFree:SetText(free) end
			end
		end
	end
end

function BK:Refresh()
	if self.queued then return end
	self.queued = true
	C_Timer.After(0.1, function()
		BK.queued = false
		BK:Layout()
	end)
end

---------------------------------------------------------------------------
-- Cabecera: tipo de banco y pestañas
---------------------------------------------------------------------------
local Key -- INV.HeaderKey

local function PaintKey(k, on)
	k.bg:SetVertexColor(unpack(on and C.accent or C.bgHi))
	k.text:SetTextColor(unpack(on and { 1, 1, 1, 1 } or C.text))
end

function BK:LayoutTabs(tabs)
	local hasAcct = HasWarband()
	self.charKey:SetShown(not state.warbandOnly)
	self.acctKey:SetShown(hasAcct and true or false)
	PaintKey(self.charKey, state.kind == "char")
	PaintKey(self.acctKey, state.kind == "acct")

	for _, k in ipairs(self.tabKeys) do k:Hide() end
	local all = self.tabKeys[0]
	all:Show()
	PaintKey(all, state.tab == 0)
	local prev = all
	for i, t in ipairs(tabs) do
		local k = self.tabKeys[i]
		if not k then
			k = Key(self.frame, 22, "", "", function(self) state.tab = self.bag BK:Layout() end)
			k:SetHeight(20)
			k.icon = k:CreateTexture(nil, "ARTWORK")
			k.icon:SetPoint("TOPLEFT", 2, -2)
			k.icon:SetPoint("BOTTOMRIGHT", -2, 2)
			k.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			k:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_TOP")
				GameTooltip:AddLine(self.tabName or "", 1, 1, 1)
				GameTooltip:AddLine(L["Clic derecho en tu bolsa: depositar aquí"], 0.6, 0.6, 0.6)
				GameTooltip:Show()
			end)
			self.tabKeys[i] = k
		end
		k.bag, k.tabName = t.bag, t.name
		if t.icon then
			k.icon:SetTexture(t.icon)
			k.icon:Show()
			k.text:SetText("")
			k:SetWidth(22)
		else
			k.icon:Hide()
			k.text:SetText(tostring(i))
			k:SetWidth(22)
		end
		k:ClearAllPoints()
		k:SetPoint("LEFT", prev, "RIGHT", 4, 0)
		PaintKey(k, state.tab == t.bag)
		if t.icon then k.bg:SetVertexColor(unpack(C.bgHi)) end
		for _, line in ipairs(k.huiBorder or {}) do
			line:SetVertexColor(unpack(state.tab == t.bag and C.accent or C.border))
		end
		k:Show()
		prev = k
	end
	self.depKey.text:SetText(state.kind == "acct" and L["DEP BANDA"] or L["DEP COMP."])
end

function BK:UpdateFooter()
	self.goldText:SetText(GetMoneyString(GetMoney(), true))
	local acct = state.kind == "acct" and C_Bank and C_Bank.FetchDepositedMoney and BT
	if acct then
		local ok, money = pcall(C_Bank.FetchDepositedMoney, BT.Account)
		self.acctGold:SetText(L["BANDA  "] .. GetMoneyString((ok and money) or 0, true))
	end
	self.acctGold:SetShown(acct and true or false)
	self.moneyIn:SetShown(acct and true or false)
	self.moneyOut:SetShown(acct and true or false)
end

---------------------------------------------------------------------------
-- Oro de la banda
---------------------------------------------------------------------------
StaticPopupDialogs.HARDWAREUI_BANK_MONEY = {
	text = "%s",
	button1 = ACCEPT,
	button2 = CANCEL,
	hasMoneyInputFrame = true,
	OnAccept = function(self, fn)
		local mf = self.moneyInputFrame or self.MoneyInputFrame or (self.GetName and _G[self:GetName() .. "MoneyInputFrame"])
		local copper = mf and MoneyInputFrame_GetCopper and MoneyInputFrame_GetCopper(mf)
		if copper and copper > 0 and fn then fn(copper) end
	end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
}

local function AskMoney(text, fn)
	StaticPopup_Show("HARDWAREUI_BANK_MONEY", text, nil, fn)
end

---------------------------------------------------------------------------
-- Banco de Blizzard (oculto)
---------------------------------------------------------------------------
function BK:ParkBlizzard()
	if BankFrame and BankFrame:GetParent() ~= hidden then BankFrame:SetParent(hidden) end
end

function BK:ShowBlizzard()
	if not BankFrame then return end
	BankFrame:SetParent(UIParent)
	self.blizzMode = true
	self.syncing = true
	self.frame:Hide()
	self.syncing = false
end

---------------------------------------------------------------------------
-- Casillas de bolsa del banco (banco clásico / Forever)
---------------------------------------------------------------------------
local function BankInv(bag)
	local fn = (C_Container and C_Container.ContainerIDToInventoryID) or ContainerIDToInventoryID
	if not fn then return nil end
	local ok, id = pcall(fn, bag)
	if ok then return id end
end

local function Purchased()
	if not GetNumBankSlots then return 0 end
	return (GetNumBankSlots()) or 0
end

StaticPopupDialogs.HARDWAREUI_BANK_BUYSLOT = {
	text = "%s",
	button1 = PURCHASE or ACCEPT,
	button2 = CANCEL,
	OnAccept = function() if PurchaseSlot then PurchaseSlot() end end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}

-- Soltar lo que lleva el cursor en la casilla (equipar / cambiar la bolsa)
local function DropBag(s)
	if GetCursorInfo() ~= "item" or not s.inv or not s.bought then return false end
	PutItemInBag(s.inv)
	return true
end

local function SlotTip(s)
	GameTooltip:SetOwner(s, "ANCHOR_TOP")
	if not s.bought then
		local cost = GetBankSlotCost and GetBankSlotCost(Purchased())
		GameTooltip:AddLine(L["Casilla de bolsa del banco sin comprar"], 1, 1, 1)
		if cost then GameTooltip:AddLine(L["Precio: "] .. GetMoneyString(cost, true), 0.8, 0.8, 0.8) end
		GameTooltip:AddLine(L["Clic: comprarla"], 0.6, 0.6, 0.6)
	elseif s.inv and GetInventoryItemID("player", s.inv) then
		GameTooltip:SetInventoryItem("player", s.inv)
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine(L["Suelta una bolsa aquí para cambiarla"], 0.6, 0.6, 0.6)
		GameTooltip:AddLine(L["Arrastrar: quitarla · clic: ver solo esta bolsa"], 0.6, 0.6, 0.6)
	else
		GameTooltip:AddLine(L["Casilla de bolsa del banco vacía"], 1, 1, 1)
		GameTooltip:AddLine(L["Suelta una bolsa aquí para equiparla"], 0.6, 0.6, 0.6)
	end
	GameTooltip:Show()
end

function BK:BuildBagSlots(f)
	local label = HUI:CreateText(f, 9, C.dim, true)
	label:SetPoint("BOTTOMLEFT", PAD, 10)
	label:SetText("BAGS")
	self.bagSlots = {}
	local prev
	for i = 2, #CHAR_BAGS do
		local bag = CHAR_BAGS[i]
		local s = CreateFrame("Button", nil, f)
		s:SetSize(BSLOT, BSLOT)
		s.bag, s.n, s.inv = bag, i - 1, BankInv(bag)
		HUI:CreateBackground(s, C.bgHi)
		HUI:CreateBorder(s)
		s.icon = s:CreateTexture(nil, "ARTWORK")
		s.icon:SetPoint("TOPLEFT", 2, -2)
		s.icon:SetPoint("BOTTOMRIGHT", -2, 2)
		s.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		s.mark = HUI:CreateText(s, 10, C.dim, true)
		s.mark:SetPoint("CENTER")
		local hl = s:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		hl:SetColorTexture(C.ink[1], C.ink[2], C.ink[3], 0.14)
		s:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		s:RegisterForDrag("LeftButton")
		s:SetScript("OnClick", function(self)
			if DropBag(self) then return end
			HUI:Sound("click")
			if not self.bought then
				local cost = GetBankSlotCost and GetBankSlotCost(Purchased())
				if cost and PurchaseSlot then
					StaticPopup_Show("HARDWAREUI_BANK_BUYSLOT",
						L["BK-1 · ¿Comprar otra casilla de bolsa del banco por "] .. GetMoneyString(cost, true) .. "?")
				end
				return
			end
			if C_Container.GetContainerNumSlots(self.bag) > 0 then
				state.tab = (state.tab == self.bag) and 0 or self.bag
				BK:Layout()
			end
		end)
		s:SetScript("OnReceiveDrag", function(self) DropBag(self) end)
		s:SetScript("OnDragStart", function(self)
			if self.bought and self.inv and GetInventoryItemID("player", self.inv) then PickupBagFromSlot(self.inv) end
		end)
		s:SetScript("OnEnter", SlotTip)
		s:SetScript("OnLeave", GameTooltip_Hide)
		s:SetPoint("BOTTOMLEFT", prev or label, prev and "BOTTOMRIGHT" or "BOTTOMRIGHT", prev and 4 or 8, prev and 0 or -6)
		prev = s
		self.bagSlots[#self.bagSlots + 1] = s
	end
	-- FREE pasa a la derecha de la fila
	if prev then
		self.freeText:ClearAllPoints()
		self.freeText:SetPoint("LEFT", prev, "RIGHT", 12, 0)
	end
end

function BK:UpdateBagSlots()
	if not self.bagSlots then return end
	local bought = Purchased()
	for _, s in ipairs(self.bagSlots) do
		s.inv = s.inv or BankInv(s.bag)
		s.bought = s.n <= bought
		local tex = s.bought and s.inv and GetInventoryItemTexture("player", s.inv)
		s.icon:SetTexture(tex or nil)
		s.icon:SetShown(tex and true or false)
		-- Sin comprar: solo se ve la siguiente (para comprarla); las demás, ocultas
		s:SetShown(s.bought or s.n == bought + 1)
		s.mark:SetText(tex and "" or (s.bought and "+" or "$"))
		s.mark:SetTextColor(unpack(s.bought and C.dim or C.accent))
		local col = (state.tab == s.bag and C.accent) or C.border
		for _, l in ipairs(s.huiBorder or {}) do l:SetVertexColor(unpack(col)) end
	end
end

---------------------------------------------------------------------------
-- Construcción
---------------------------------------------------------------------------
function BK:Build()
	HUI.db.bank = HUI.db.bank or {}
	Key = INV.HeaderKey
	self.buttons, self.holders, self.headers, self.tabKeys = {}, {}, {}, {}

	local f = HUI:CreatePanel("HardwareUI_Bank", UIParent, { code = "BK-1", title = "Bank" })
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
		HUI.db.bank.pos = { p, rp, x, y }
	end)
	local pos = HUI.db.bank.pos
	if type(pos) == "table" and pos[1] then
		f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
	else
		f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 20, -120)
	end
	f:SetScale((HUI.db.style and HUI.db.style.uiScale) or 1)
	f:Hide()
	tinsert(UISpecialFrames, "HardwareUI_Bank")
	self.frame = f

	-- Tipo de banco (junto al título)
	self.charKey = Key(f, 70, L["PERSONAJE"], L["Banco del personaje"], function()
		state.kind, state.tab = "char", 0
		BK:Layout()
	end)
	self.charKey:SetPoint("TOPLEFT", 92, -6)
	self.acctKey = Key(f, 50, L["BANDA"], L["Banco de banda (compartido)"], function()
		state.kind, state.tab = "acct", 0
		BK:Layout()
	end)
	self.acctKey:SetPoint("LEFT", self.charKey, "RIGHT", 4, 0)

	-- Derecha: × · BLIZZ · SORT · DEP · buscar
	local close = Key(f, 18, "×", L["Cerrar el banco"], function() f:Hide() end)
	close:SetPoint("TOPRIGHT", -6, -6)
	local blizz = Key(f, 44, "BLIZZ", L["Banco de Blizzard: comprar pestañas, ajustes, huecos de bolsa"], function()
		BK:ShowBlizzard()
	end)
	blizz:SetPoint("RIGHT", close, "LEFT", -4, 0)
	local sort = Key(f, 42, "SORT", L["Ordenar este banco"], function()
		if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
		if C_Container.SortBank and BankType() then
			C_Container.SortBank(BankType())
		elseif C_Container.SortBankBags then
			C_Container.SortBankBags()
		end
	end)
	sort:SetPoint("RIGHT", blizz, "LEFT", -4, 0)
	self.depKey = Key(f, 70, L["DEP COMP."], L["Depositar todo lo permitido (componentes / objetos de banda)"], function()
		if C_Bank and C_Bank.AutoDepositItemsIntoBank and BankType() then
			C_Bank.AutoDepositItemsIntoBank(BankType())
		elseif DepositReagentBank then
			DepositReagentBank()
		end
	end)
	self.depKey:SetPoint("RIGHT", sort, "LEFT", -4, 0)
	self.depKey:SetShown(not HUI.IS_FOREVER)

	local search = CreateFrame("EditBox", nil, f)
	search:SetSize(130, 18)
	search:SetPoint("RIGHT", HUI.IS_FOREVER and sort or self.depKey, "LEFT", -6, 0)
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

	-- Fila de pestañas
	local all = Key(f, 44, L["TODO"], L["Todas las pestañas, por categorías"], function()
		state.tab = 0
		BK:Layout()
	end)
	all:SetHeight(20)
	all:SetPoint("TOPLEFT", PAD, -(HEAD_H))
	self.tabKeys[0] = all

	-- Contenido con desplazamiento
	local scroll = CreateFrame("ScrollFrame", nil, f)
	scroll:SetPoint("TOPLEFT", PAD, -(HEAD_H + TABS_H))
	scroll:SetPoint("RIGHT", -PAD, 0)
	scroll:SetHeight(200)
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(self, delta)
		local max = math.max(0, BK.child:GetHeight() - self:GetHeight())
		self:SetVerticalScroll(math.min(max, math.max(0, self:GetVerticalScroll() - delta * (SIZE + GAP) * 2)))
	end)
	local child = CreateFrame("Frame", nil, scroll)
	child:SetSize(100, 100)
	scroll:SetScrollChild(child)
	self.scroll, self.child = scroll, child
	self.emptyText = HUI:CreateText(child, 9, C.dim, true)
	self.emptyText:SetPoint("TOPLEFT", 0, -8)

	-- Pie
	self.freeText = HUI:CreateText(f, 9, C.dim, true)
	self.freeText:SetPoint("BOTTOMLEFT", PAD, 10)
	if CLASSIC_BANK then self:BuildBagSlots(f) end
	self.goldText = HUI:CreateText(f, 10, C.text, true)
	self.goldText:SetPoint("BOTTOMRIGHT", -PAD, 10)
	self.moneyOut = Key(f, 22, "-", L["Sacar oro de la banda"], function()
		if C_Bank.CanWithdrawMoney and not C_Bank.CanWithdrawMoney(BT.Account) then return end
		AskMoney(L["BK-1 · Sacar oro del banco de banda"], function(c) C_Bank.WithdrawMoney(BT.Account, c) end)
	end)
	self.moneyOut:SetPoint("RIGHT", self.goldText, "LEFT", -12, 0)
	self.moneyIn = Key(f, 22, "+", L["Guardar oro en la banda"], function()
		if C_Bank.CanDepositMoney and not C_Bank.CanDepositMoney(BT.Account) then return end
		AskMoney(L["BK-1 · Guardar oro en el banco de banda"], function(c) C_Bank.DepositMoney(BT.Account, c) end)
	end)
	self.moneyIn:SetPoint("RIGHT", self.moneyOut, "LEFT", -4, 0)
	self.acctGold = HUI:CreateText(f, 9, C.dim, true)
	self.acctGold:SetPoint("RIGHT", self.moneyIn, "LEFT", -6, 0)

	f:SetScript("OnShow", function()
		HUI:Sound("open")
		BK:Layout()
	end)
	f:SetScript("OnHide", function()
		search:SetText("")
		search:ClearFocus()
		-- Cerrado por nosotros (×, ESC): terminar la interacción con el banquero
		if not BK.syncing and BK.open then
			if C_Bank and C_Bank.CloseBankFrame then C_Bank.CloseBankFrame()
			elseif CloseBankFrame then CloseBankFrame() end
		end
	end)

	self:ParkBlizzard()
	if BankFrame then
		-- Al cerrar el de Blizzard (modo BLIZZ) vuelve a ocultarse
		BankFrame:HookScript("OnHide", function()
			if BK.blizzMode then
				BK.blizzMode = false
				BK:ParkBlizzard()
			end
		end)
	end

	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "BAG_UPDATE_DELAYED", "PLAYERBANKSLOTS_CHANGED",
		"BANK_TABS_CHANGED", "PLAYERBANKBAGSLOTS_CHANGED", "BANK_TAB_SETTINGS_UPDATED", "PLAYER_ACCOUNT_BANK_TAB_SLOTS_CHANGED", "ITEM_LOCK_CHANGED",
		"INVENTORY_SEARCH_UPDATE", "PLAYER_MONEY", "ACCOUNT_MONEY", "BAG_CONTAINER_UPDATE", "PLAYER_REGEN_ENABLED",
		"PLAYERREAGENTBANKSLOTS_CHANGED")
	ev:SetScript("OnEvent", function(_, event)
		if event == "BANKFRAME_OPENED" then
			BK.open = true
			state.warbandOnly = C_PlayerInteractionManager and Enum.PlayerInteractionType
				and Enum.PlayerInteractionType.AccountBanker
				and C_PlayerInteractionManager.IsInteractingWithNpcOfType(Enum.PlayerInteractionType.AccountBanker) or false
			state.kind = state.warbandOnly and "acct" or "char"
			state.tab = 0
			BK.blizzMode = false
			BK:ParkBlizzard()
			f:Show()
			f:Raise()
			-- El banco de Blizzard (oculto) no abre las bolsas: lo hacemos aquí
			if OpenAllBags then OpenAllBags() BK.openedBags = true end
			C_Timer.After(0.2, function() BK:Layout() end) -- los datos del banco llegan un poco después
		elseif event == "BANKFRAME_CLOSED" then
			BK.open = false
			BK.syncing = true
			f:Hide()
			BK.syncing = false
			if BK.openedBags and CloseAllBags then CloseAllBags() end
			BK.openedBags = false
		elseif event == "ITEM_LOCK_CHANGED" or event == "INVENTORY_SEARCH_UPDATE" then
			BK:UpdateAll()
		elseif event == "PLAYER_MONEY" or event == "ACCOUNT_MONEY" then
			if f:IsShown() then BK:UpdateFooter() end
		elseif event == "PLAYER_REGEN_ENABLED" then
			if BK.pendingCreate then BK.pendingCreate = false BK:Refresh() end
		elseif f:IsShown() then
			BK:Refresh()
		end
	end)
end

function BK:Enable()
	INV = HUI.modules.Inventory
	if not (INV and INV.SkinButton) then return end
	if InCombatLockdown() then
		local w = CreateFrame("Frame")
		w:RegisterEvent("PLAYER_REGEN_ENABLED")
		w:SetScript("OnEvent", function(self) self:UnregisterAllEvents() BK:Enable() end)
		return
	end
	self:Build()
	HUI:RegisterCommand("banco", L["banco: 'cols N' columnas de BK-1 (8-20)"], function(arg)
		local n = tonumber((arg or ""):match("cols%s+(%d+)"))
		if n then
			HUI.db.bank.cols = math.max(8, math.min(20, n))
			BK:Layout()
			HUI:Print("BK-1: " .. HUI.db.bank.cols .. L[" columnas."])
		end
	end)
end
