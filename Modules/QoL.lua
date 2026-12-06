-- HardwareUI · Utilidades: correo a alts, compra en cantidad, repartir montones
--
--  Correo     tecla ALTS junto al destinatario: lista de tus personajes
--             (los que conoce CP-1 > ALTS) para rellenarlo con un clic.
--  Comerciante Alt + clic en un objeto: "¿cuántos?" y compra en tandas del
--             máximo por montón (más de un montón de golpe, con el coste total).
--  Montones   al dividir un montón (Mayús + clic) aparece REPARTIR: lo parte
--             entero en montones del tamaño elegido, en casillas libres de la
--             misma zona (bolsas, o el mismo banco).

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local QL = HUI:NewModule("QoL")

local function Opt(k)
	local db = HUI.db.qol
	return not (db and db[k] == false)
end

---------------------------------------------------------------------------
-- Correo: lista de alts
---------------------------------------------------------------------------
local function AltNames()
	local out = {}
	local myRealm, me = GetRealmName(), UnitName("player")
	for realm, chars in pairs(HUI.db.alts or {}) do
		for name, e in pairs(chars) do
			if not (realm == myRealm and name == me) then
				out[#out + 1] = { name = name, realm = realm, class = e.class, level = e.level,
					full = realm == myRealm and name or (name .. "-" .. realm:gsub("%s", "")) }
			end
		end
	end
	table.sort(out, function(a, b)
		if (a.realm == myRealm) ~= (b.realm == myRealm) then return a.realm == myRealm end
		return a.name < b.name
	end)
	return out
end

function QL:MailAlts()
	local box = SendMailNameEditBox
	if not box or self.mailKey then return end
	local k = CreateFrame("Button", nil, box)
	k:SetSize(36, 18)
	k:SetPoint("LEFT", box, "RIGHT", 4, 0)
	HUI:CreateBackground(k, C.bgHi)
	HUI:CreateBorder(k)
	local t = HUI:CreateText(k, 8, C.text, true)
	t:SetPoint("CENTER")
	t:SetText("ALTS")
	k:SetScript("OnClick", function(self)
		local list = AltNames()
		if #list == 0 then return HUI:Print(L["ML-1: aún no hay alts guardados (entra con ellos una vez)."]) end
		if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
		MenuUtil.CreateContextMenu(self, function(_, root)
			root:CreateTitle(L["ENVIAR A"])
			for _, a in ipairs(list) do
				local c = a.class and RAID_CLASS_COLORS[a.class]
				local label = (c and ("|c" .. c.colorStr) or "") .. a.full .. (c and "|r" or "")
					.. (a.level and ("  |cff8a8a87" .. a.level .. "|r") or "")
				root:CreateButton(label, function()
					box:SetText(a.full)
					if SendMailSubjectEditBox then SendMailSubjectEditBox:SetFocus() end
				end)
			end
		end)
	end)
	k:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(L["Enviar a uno de tus personajes"], 1, 1, 1)
		GameTooltip:Show()
	end)
	k:SetScript("OnLeave", GameTooltip_Hide)
	self.mailKey = k
end

---------------------------------------------------------------------------
-- Comerciante: comprar en cantidad (Alt + clic)
---------------------------------------------------------------------------
local function MerchantInfo(index)
	if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
		local i = C_MerchantFrame.GetItemInfo(index)
		if i then return i.name, i.price, i.stackCount, i.numAvailable end
	end
	local name, _, price, stack, avail = GetMerchantItemInfo(index)
	return name, price, stack, avail
end

local buying
local function BuyMany(index, qty)
	if buying then return HUI:Print(L["VN-1: ya hay una compra en marcha."]) end
	local maxStack = GetMerchantItemMaxStack and GetMerchantItemMaxStack(index) or 1
	maxStack = math.max(1, maxStack or 1)
	local left = qty
	buying = true
	local function Step()
		if left <= 0 or not (MerchantFrame and MerchantFrame:IsShown()) then buying = false return end
		local n = math.min(left, maxStack)
		BuyMerchantItem(index, n)
		left = left - n
		C_Timer.After(0.25, Step)
	end
	Step()
end

StaticPopupDialogs.HARDWAREUI_BULK_BUY = {
	text = "%s",
	button1 = PURCHASE or ACCEPT,
	button2 = CANCEL,
	hasEditBox = true,
	maxLetters = 5,
	OnShow = function(self)
		local eb = self.editBox or self.EditBox
		if eb then eb:SetNumeric(true) eb:SetText("") eb:SetFocus() end
	end,
	OnAccept = function(self, data)
		local eb = self.editBox or self.EditBox
		local n = eb and tonumber(eb:GetText())
		if n and n > 0 and data then
			local _, price, stack = MerchantInfo(data)
			local per = (price or 0) / math.max(1, stack or 1)
			if per * n > GetMoney() then return HUI:Print(L["VN-1: no te alcanza el oro."]) end
			BuyMany(data, n)
		end
	end,
	EditBoxOnEnterPressed = function(self)
		local parent = self:GetParent()
		StaticPopupDialogs.HARDWAREUI_BULK_BUY.OnAccept(parent, parent.data)
		parent:Hide()
	end,
	EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
}

function QL:BulkBuy()
	if self.bulkHooked or not MerchantItemButton_OnModifiedClick then return end
	self.bulkHooked = true
	hooksecurefunc("MerchantItemButton_OnModifiedClick", function(btn)
		if not IsAltKeyDown() or not (MerchantFrame and MerchantFrame.selectedTab == 1) then return end
		local index = btn:GetID()
		local name, price, stack = MerchantInfo(index)
		if not name then return end
		local per = (price or 0) / math.max(1, stack or 1)
		local text = string.format(L["VN-1 · ¿Cuántos %s quieres comprar?\n|cff8a8a87%s cada uno|r"], name,
			per > 0 and GetMoneyString(math.ceil(per), true) or "—")
		StaticPopup_Show("HARDWAREUI_BULK_BUY", text, nil, index)
	end)
end

---------------------------------------------------------------------------
-- Repartir un montón en montones iguales
---------------------------------------------------------------------------
local function ZoneOf(bag)
	if bag >= 0 and bag <= 4 then return { 0, 1, 2, 3, 4 } end
	local bb = HUI.BANK_BAGS
	if bb then
		for _, list in pairs(bb) do
			for _, b in ipairs(list) do if b == bag then return list end end
		end
	end
	return { bag }
end

local job
local function StepSplit()
	if not job then return end
	local j = job
	j.steps = j.steps + 1
	if j.steps > 80 then job = nil return end
	local info = C_Container.GetContainerItemInfo(j.bag, j.slot)
	if not info or info.itemID ~= j.itemID or (info.stackCount or 0) <= j.size then job = nil return end
	if info.isLocked or CursorHasItem() then C_Timer.After(0.15, StepSplit) return end
	-- Casilla libre que no hayamos usado ya (el objeto tarda en aparecer)
	local tb, ts
	for _, b in ipairs(j.zone) do
		for s = 1, (C_Container.GetContainerNumSlots(b) or 0) do
			local key = b .. ":" .. s
			if not j.used[key] and not C_Container.GetContainerItemInfo(b, s) then tb, ts = b, s break end
		end
		if tb then break end
	end
	if not tb then
		HUI:Print(L["No quedan casillas libres para seguir repartiendo."])
		job = nil
		return
	end
	j.used[tb .. ":" .. ts] = true
	C_Container.SplitContainerItem(j.bag, j.slot, j.size)
	C_Container.PickupContainerItem(tb, ts)
	C_Timer.After(0.25, StepSplit)
end

function QL:StackSplit()
	local f = StackSplitFrame
	if not f or self.splitKey then return end
	local k = CreateFrame("Button", nil, f)
	k:SetSize(80, 18)
	k:SetPoint("TOP", f, "BOTTOM", 0, -2)
	HUI:CreateBackground(k, C.bgHi)
	HUI:CreateBorder(k)
	local t = HUI:CreateText(k, 8, C.text, true)
	t:SetPoint("CENTER")
	t:SetText(L["REPARTIR"])
	k:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
		GameTooltip:AddLine(L["Repartir todo el montón en montones de este tamaño"], 1, 1, 1)
		GameTooltip:Show()
	end)
	k:SetScript("OnLeave", GameTooltip_Hide)
	k:SetScript("OnClick", function()
		local owner = f.owner
		local size = f.split
		if not (owner and size and size > 0) then return end
		local parent = owner.GetParent and owner:GetParent()
		local bag = owner.GetBagID and owner:GetBagID() or (parent and parent:GetID())
		local slot = owner:GetID()
		local info = bag and C_Container.GetContainerItemInfo(bag, slot)
		f:Hide()
		if not info then return end
		job = { bag = bag, slot = slot, size = size, itemID = info.itemID, zone = ZoneOf(bag), used = {}, steps = 0 }
		StepSplit()
	end)
	f:HookScript("OnShow", function()
		-- Solo para casillas de bolsa/banco (no comerciante ni banco de hermandad)
		local owner = f.owner
		local isContainer = owner and (owner.GetBagID or (owner.GetParent and owner:GetParent() and owner:GetParent().GetID))
			and not (owner.GetName and owner:GetName() and owner:GetName():find("Merchant"))
			and not (GuildBankFrame and owner.GetParent and owner:GetParent() and owner:GetParent():GetParent() == GuildBankFrame)
		k:SetShown(isContainer and true or false)
	end)
	self.splitKey = k
end

---------------------------------------------------------------------------
function QL:Enable()
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("MAIL_SHOW")
	ev:RegisterEvent("MERCHANT_SHOW")
	ev:SetScript("OnEvent", function(_, event)
		if event == "MAIL_SHOW" and Opt("mailAlts") then QL:MailAlts()
		elseif event == "MERCHANT_SHOW" and Opt("bulkBuy") then QL:BulkBuy() end
	end)
	if Opt("stackSplit") then self:StackSplit() end
end
