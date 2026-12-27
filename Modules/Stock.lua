-- Enso · ST-1 Objetos de tus personajes
--
-- Guarda qué lleva cada personaje (bolsas, banco, equipado, correo) y el banco
-- de banda, y lo enseña:
--   · en el tooltip de cualquier objeto:
--       ● ALTS                               TOTAL 28
--       Pepe          Bolsa 5 · Banco 20
--       Juan-OtroReino        Equipado 1
--       Banda                          2
--   · en CP-1 > ITEMS: buscador por nombre en todos tus personajes
--     (/enso buscar <texto> lo abre directamente)
--
-- El banco y el correo solo se pueden leer con ellos abiertos: se actualizan
-- cada vez que los visitas. Cada cliente (Retail / Forever) tiene sus datos.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local ST = HUI:NewModule("Stock")

local PLACES = { { "bags", L["Bolsa"] }, { "bank", L["Banco"] }, { "equip", L["Equipado"] }, { "mail", L["Correo"] } }

---------------------------------------------------------------------------
-- Datos
---------------------------------------------------------------------------
local function DB()
	local s = HUI.db.stock
	s.chars = s.chars or {}
	s.warband = s.warband or {}
	s.names = s.names or {}
	return s
end

local function Me()
	local realm, name = GetRealmName(), UnitName("player")
	if not (realm and name) then return end
	local chars = DB().chars
	chars[realm] = chars[realm] or {}
	local e = chars[realm][name] or {}
	chars[realm][name] = e
	local _, class = UnitClass("player")
	e.class = class
	return e, realm, name
end

local function Remember(id, link)
	if not (id and link) then return end
	local n = link:match("%[(.-)%]")
	if n and n ~= "" then DB().names[id] = n end
end

local function ScanBags(list)
	local out = {}
	for _, bag in ipairs(list) do
		for slot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			local id = info and info.itemID
			if id then
				out[id] = (out[id] or 0) + (info.stackCount or 1)
				Remember(id, info.hyperlink)
			end
		end
	end
	return out
end

local function BagList()
	local list = { 0, 1, 2, 3, 4 }
	local reagent = Enum.BagIndex and Enum.BagIndex.ReagentBag
	if reagent and not HUI.IS_FOREVER then list[#list + 1] = reagent end
	return list
end

function ST:CaptureBags()
	local e = Me()
	if not e then return end
	e.bags = ScanBags(BagList())
	local eq = {}
	for slot = 1, 19 do
		local id = GetInventoryItemID("player", slot)
		if id then
			eq[id] = (eq[id] or 0) + 1
			Remember(id, GetInventoryItemLink("player", slot))
		end
	end
	e.equip = eq
	e.at = time()
end

function ST:CaptureBank()
	local e = Me()
	local bags = HUI.BANK_BAGS
	if not (e and bags) then return end
	local bank = ScanBags(bags.char)
	-- Con el banco recién abierto los datos pueden no haber llegado: no
	-- borrar lo guardado con una lectura vacía
	if next(bank) or not e.bank then e.bank = bank end
	if not HUI.IS_FOREVER and #bags.acct > 0 then
		local w = ScanBags(bags.acct)
		if next(w) or not next(DB().warband) then
			local s = DB()
			s.warband = w
			s.warbandAt = time()
		end
	end
end

function ST:CaptureMail()
	local e = Me()
	if not (e and GetInboxNumItems and GetInboxItem) then return end
	local out = {}
	for i = 1, (GetInboxNumItems() or 0) do
		for a = 1, (ATTACHMENTS_MAX_RECEIVE or 16) do
			local _, id, _, count = GetInboxItem(i, a)
			if id then
				out[id] = (out[id] or 0) + (count or 1)
				if GetInboxItemLink then Remember(id, GetInboxItemLink(i, a)) end
			end
		end
	end
	e.mail = out
end

-- { {label, class, parts = {{"Bolsa", 5}, ...}, total}, ... }, total, extra
-- extra = true si hay algo además de lo que llevas encima en las bolsas
function ST:Lookup(id)
	local s = DB()
	local myRealm, me = GetRealmName(), UnitName("player")
	local rows, total, extra = {}, 0, false
	for realm, chars in pairs(s.chars) do
		for name, e in pairs(chars) do
			local parts, sum = {}, 0
			for _, p in ipairs(PLACES) do
				local n = e[p[1]] and e[p[1]][id]
				if n and n > 0 then
					parts[#parts + 1] = { p[2], n }
					sum = sum + n
					if not (realm == myRealm and name == me and p[1] == "bags") then extra = true end
				end
			end
			if sum > 0 then
				rows[#rows + 1] = { label = (realm == myRealm) and name or (name .. "-" .. realm), class = e.class,
					parts = parts, total = sum, me = realm == myRealm and name == me }
				total = total + sum
			end
		end
	end
	table.sort(rows, function(a, b)
		if a.me ~= b.me then return a.me end
		return a.total > b.total
	end)
	local w = s.warband[id]
	if w and w > 0 then
		rows[#rows + 1] = { label = L["Banda"], parts = { { "", w } }, total = w, warband = true }
		total = total + w
		extra = true
	end
	return rows, total, extra
end

local function PartsText(parts)
	local t = {}
	for _, p in ipairs(parts) do t[#t + 1] = (p[1] ~= "" and (p[1] .. " ") or "") .. p[2] end
	return table.concat(t, " · ")
end
ST.PartsText = PartsText

---------------------------------------------------------------------------
-- Tooltip
---------------------------------------------------------------------------
local MAX_LINES = 8

local function AddLines(tt, id)
	if not id or (HUI.db.stock.tooltip == false) then return end
	local rows, total, extra = ST:Lookup(id)
	if not extra or #rows == 0 then return end
	tt:AddLine(" ")
	tt:AddDoubleLine(HUI:Dot() .. " ALTS", "TOTAL " .. total, 0.6, 0.6, 0.6, 1, 1, 1)
	for i, r in ipairs(rows) do
		if i > MAX_LINES then
			tt:AddLine(L["… y "] .. (#rows - MAX_LINES) .. L[" más"], 0.5, 0.5, 0.5)
			break
		end
		local c = r.class and RAID_CLASS_COLORS[r.class]
		local lr, lg, lb = 0.85, 0.85, 0.85
		if c then lr, lg, lb = c.r, c.g, c.b end
		if r.warband then lr, lg, lb = 0.4, 0.75, 1 end
		tt:AddDoubleLine(r.label, PartsText(r.parts), lr, lg, lb, 0.9, 0.9, 0.9)
	end
	tt:Show()
end

local function ItemIDFrom(tt, data)
	if data and type(data.id) == "number" then return data.id end
	local ok, _, link = pcall(tt.GetItem, tt)
	if ok and link then return (C_Item.GetItemInfoInstant(link)) end
end

function ST:HookTooltips()
	local wanted = { [GameTooltip] = true }
	if ItemRefTooltip then wanted[ItemRefTooltip] = true end
	if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum.TooltipDataType then
		TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt, data)
			if not wanted[tt] or tt:IsForbidden() then return end
			pcall(AddLines, tt, ItemIDFrom(tt, data))
		end)
	else
		for tt in pairs(wanted) do
			tt:HookScript("OnTooltipSetItem", function(self) pcall(AddLines, self, ItemIDFrom(self)) end)
		end
	end
end

---------------------------------------------------------------------------
-- CP-1 > ITEMS (buscador)
---------------------------------------------------------------------------
local CP = HUI.Character

local function BuildItems(parent)
	local UI = CP.UI
	local p = UI.NewPage(parent)
	p.info = HUI:CreateText(p, 9, C.dim, true)
	p.info:SetPoint("TOPLEFT", 0, -6)
	p.search = UI.NewSearch(p, 260, function(q) p.query = q CP:QueuePage("ITEMS") end, L["BUSCAR EN TODOS TUS PERSONAJES..."])
	p.search:SetPoint("TOPRIGHT", 0, 0)
	p.list = UI.NewList(p, 0, -28, UI.PAGE_W, UI.PAGE_H - 52, 30, function(l)
		local r = UI.RowBase(l)
		r.icon = UI.Icon(r, 24)
		r.icon:SetPoint("LEFT", 6, 0)
		r.name = HUI:CreateText(r, 11, C.text, true)
		r.name:SetPoint("LEFT", r.icon, "RIGHT", 8, 0)
		r.name:SetWidth(330)
		r.name:SetJustifyH("LEFT")
		r.total = HUI:CreateText(r, 12, C.text, true)
		r.total:SetPoint("LEFT", 380, 0)
		r.where = HUI:CreateText(r, 10, C.dim)
		r.where:SetPoint("LEFT", 450, 0)
		r.where:SetPoint("RIGHT", -8, 0)
		r.where:SetJustifyH("LEFT")
		r:SetScript("OnEnter", function(self)
			if not self.e then return end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetItemByID(self.e.id)
			GameTooltip:Show()
		end)
		r:SetScript("OnLeave", GameTooltip_Hide)
		r:SetScript("OnClick", function(self)
			if self.e and IsModifiedClick("CHATLINK") then
				local _, link = C_Item.GetItemInfo(self.e.id)
				if link then ChatEdit_InsertLink(link) end
			end
		end)
		return r
	end)
	return p
end

local function Render(r, e)
	r.e = e
	r.icon:SetTexture(C_Item.GetItemIconByID and C_Item.GetItemIconByID(e.id) or 134400)
	r.name:SetText(e.name)
	local q = C_Item.GetItemQualityByID and C_Item.GetItemQualityByID(e.id)
	local c = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
	if c then r.name:SetTextColor(c.r, c.g, c.b) else r.name:SetTextColor(unpack(C.text)) end
	r.total:SetText(e.total)
	local t = {}
	for _, row in ipairs(e.rows) do t[#t + 1] = row.label .. " " .. row.total end
	r.where:SetText(table.concat(t, "  ·  "))
end

local function RefreshItems(p)
	ST:CaptureBags()
	local s = DB()
	local nChars = 0
	for _, chars in pairs(s.chars) do for _ in pairs(chars) do nChars = nChars + 1 end end
	p.info:SetText(string.format(L["%d PERSONAJES GUARDADOS · EL BANCO Y EL CORREO SE ACTUALIZAN AL VISITARLOS"], nChars))
	local q = p.query or ""
	local items = {}
	if #q >= 2 then
		for id, name in pairs(s.names) do
			if name:lower():find(q, 1, true) then
				local rows, total = ST:Lookup(id)
				if total > 0 then items[#items + 1] = { id = id, name = name, rows = rows, total = total } end
				if #items >= 300 then break end
			end
		end
		table.sort(items, function(a, b) return a.name < b.name end)
	end
	p.list:SetItems(items, Render, #q >= 2 and L["NADIE TIENE ESE OBJETO"] or L["ESCRIBE AL MENOS 2 LETRAS"])
end

---------------------------------------------------------------------------
-- Arranque
---------------------------------------------------------------------------
function ST:Enable()
	self:HookTooltips()
	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "PLAYER_ENTERING_WORLD", "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "BANKFRAME_OPENED",
		"BANKFRAME_CLOSED", "PLAYERBANKSLOTS_CHANGED", "PLAYER_ACCOUNT_BANK_TAB_SLOTS_CHANGED", "MAIL_SHOW",
		"MAIL_INBOX_UPDATE", "MAIL_CLOSED", "PLAYER_LOGOUT")
	local bankOpen, mailOpen = false, false
	local queued = {}
	local function Later(what, delay)
		if queued[what] then return end
		queued[what] = true
		C_Timer.After(delay or 1, function()
			queued[what] = false
			if what == "bags" then ST:CaptureBags()
			elseif what == "bank" then if bankOpen then ST:CaptureBank() end
			elseif what == "mail" then if mailOpen then ST:CaptureMail() end end
		end)
	end
	ev:SetScript("OnEvent", function(_, event)
		if event == "BANKFRAME_OPENED" then
			bankOpen = true
			Later("bank", 1)
		elseif event == "BANKFRAME_CLOSED" then
			bankOpen = false
		elseif event == "PLAYERBANKSLOTS_CHANGED" or event == "PLAYER_ACCOUNT_BANK_TAB_SLOTS_CHANGED" then
			Later("bank", 0.5)
		elseif event == "MAIL_SHOW" then
			mailOpen = true
		elseif event == "MAIL_INBOX_UPDATE" then
			Later("mail", 0.5)
		elseif event == "MAIL_CLOSED" then
			mailOpen = false
		elseif event == "PLAYER_LOGOUT" then
			ST:CaptureBags()
		else
			Later("bags", 1)
			if bankOpen then Later("bank", 1) end
		end
	end)

	HUI:RegisterCommand("buscar", L["buscar <texto>: busca un objeto en todos tus personajes (CP-1 > ITEMS)"], function(arg)
		if not (CP and CP.Toggle and CP.UI and not (HUI.db.character and HUI.db.character.enabled == false)) then
			HUI:Print(L["Objetos de tus personajes: necesita el panel de personaje activado."])
			return
		end
		if not (CP.frame and CP.frame:IsShown()) then CP:Toggle() end
		CP:SelectPage("ITEMS")
		local pg = CP.pages and CP.pages.ITEMS and CP.pages.ITEMS.frame
		if pg and arg and arg ~= "" then pg.search:SetText(arg) end
	end)
end

if CP and CP.RegisterPage then
	CP:RegisterPage("ITEMS", "ITEMS", BuildItems, RefreshItems, function()
		return HUI.db.stock and HUI.db.stock.enabled ~= false
	end)
end
