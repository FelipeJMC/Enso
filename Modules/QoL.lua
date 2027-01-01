-- Enso · Utilidades: correo a alts, compra en cantidad, repartir montones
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

StaticPopupDialogs.ENSO_BULK_BUY = {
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
		StaticPopupDialogs.ENSO_BULK_BUY.OnAccept(parent, parent.data)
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
		StaticPopup_Show("ENSO_BULK_BUY", text, nil, index)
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
-- Comodidades (2026-12-22): ideas sueltas, código propio
--
--  Confirmaciones  ligado al recogerlo / al equiparlo / reemplazar encantamiento
--  Avisos          errores rojos (en combate o siempre), tutoriales, cartel de jefe
--  Resurrección    aceptar sola (fuera de combate o siempre)
--  Ventanas        Mayús + arrastrar = se queda ahí · Ctrl + arrastrar = hasta cerrarla
--  SS-1 STATS      recuadro de estadísticas secundarias (MOVE UI)
--  RG-1 RANGE      distancia al objetivo, p. ej. «30-35» (MOVE UI)
--  DA-1 DEATHS     «FULANO HA MUERTO» en el grupo (MOVE UI)
--  Mítica+         piedra angular sola en el pedestal (Retail)
--  Buscador        doble clic = inscribirse; la nota se mantiene (Retail)
--  Registro        registro de combate solo en míticas y bandas
--  Equipo          nivel de objeto en la lista al cambiar una pieza
--  Disfraces       bufos que se quitan solos fuera de combate (tu lista)
---------------------------------------------------------------------------
local QDEF = {
	confirmBoP = true, confirmBoE = true, confirmEnchant = true,
	errors = "COMBAT", tutorials = true, bossBanner = false,
	autoRes = "OOC", movePanels = true,
	stats = "ALWAYS", range = "ON", deaths = "PARTY",
	keystone = true, quickSignup = true, keepNote = true,
	combatLog = "OFF", flyoutIlvl = true, dropAuras = true,
}
QL.QDEF = QDEF

function QL:Get(k)
	local db = HUI.db.qol
	local v = db and db[k]
	if v == nil then return QDEF[k] end
	return v
end

-- Guardar y aplicar al momento (lo que no se puede deshacer en vivo avisa
-- con RECARGAR desde la página)
function QL:Set(k, v)
	HUI.db.qol = HUI.db.qol or {}
	HUI.db.qol[k] = v
	if self.ready then self:ApplyAll() end
end

local function Listener(fn)
	local f = CreateFrame("Frame")
	f:SetScript("OnEvent", fn)
	return f
end

local function Events(f, on, ...)
	for i = 1, select("#", ...) do
		local e = select(i, ...)
		if on then pcall(f.RegisterEvent, f, e) else pcall(f.UnregisterEvent, f, e) end
	end
end

local function HidePopup(...)
	local names = { ... }
	C_Timer.After(0, function()
		if not StaticPopup_Hide then return end
		for _, n in ipairs(names) do StaticPopup_Hide(n) end
	end)
end

local function Call(fn, ...)
	if type(fn) == "function" then return pcall(fn, ...) end
end

---------------------------------------------------------------------------
-- Confirmaciones automáticas
---------------------------------------------------------------------------
function QL:ApplyConfirms()
	if not self.confirmEv then
		self.confirmEv = Listener(function(_, e, a1, a2)
			if e == "LOOT_BIND_CONFIRM" then
				Call(ConfirmLootSlot, a1)
				HidePopup("LOOT_BIND")
			elseif e == "CONFIRM_LOOT_ROLL" then
				Call(ConfirmLootRoll, a1, a2)
				HidePopup("CONFIRM_LOOT_ROLL")
			elseif e == "EQUIP_BIND_CONFIRM" or e == "EQUIP_BIND_TRADEABLE_CONFIRM" then
				Call(EquipPendingItem or (C_Item and C_Item.EquipPendingItem), a1)
				HidePopup("EQUIP_BIND", "EQUIP_BIND_TRADEABLE")
			elseif e == "USE_BIND_CONFIRM" then
				Call(ConfirmBindOnUse)
				HidePopup("USE_BIND")
			elseif e == "REPLACE_ENCHANT" then
				Call(ReplaceEnchant)
				HidePopup("REPLACE_ENCHANT")
			elseif e == "REPLACE_TRADESKILL_ENCHANT" then
				Call(ReplaceTradeskillEnchant)
				HidePopup("REPLACE_TRADESKILL_ENCHANT")
			end
		end)
	end
	local f = self.confirmEv
	Events(f, self:Get("confirmBoP"), "LOOT_BIND_CONFIRM", "CONFIRM_LOOT_ROLL")
	Events(f, self:Get("confirmBoE"), "EQUIP_BIND_CONFIRM", "EQUIP_BIND_TRADEABLE_CONFIRM", "USE_BIND_CONFIRM")
	Events(f, self:Get("confirmEnchant"), "REPLACE_ENCHANT", "REPLACE_TRADESKILL_ENCHANT")
end

---------------------------------------------------------------------------
-- Avisos de Blizzard: errores rojos, tutoriales, cartel de jefe
---------------------------------------------------------------------------
-- Errores que se ven igual aunque estén ocultos (son útiles)
local KEEP_NAMES = { "ERR_INV_FULL", "ERR_QUEST_LOG_FULL", "ERR_ITEM_MAX_COUNT", "ERR_LOOT_GONE",
	"ERR_NOT_ENOUGH_MONEY", "ERR_BAG_FULL" }
local keepErr

function QL:ApplyErrors()
	local uef = UIErrorsFrame
	if not uef then return end
	local on = self:Get("errors") ~= "SHOW"
	if on and not self.errOn then
		if not keepErr then
			keepErr = {}
			for _, n in ipairs(KEEP_NAMES) do if type(_G[n]) == "string" then keepErr[_G[n]] = true end end
		end
		self.errOn = true
		uef:UnregisterEvent("UI_ERROR_MESSAGE")
		self.errEv = self.errEv or Listener(function(_, e, ...)
			local mode = QL:Get("errors")
			if mode == "ALWAYS" or (mode == "COMBAT" and InCombatLockdown()) then
				local msg = select(2, ...)
				local ok, keep = pcall(function() return msg ~= nil and keepErr[msg] end)
				if not (ok and keep) then return end
			end
			local fn = uef:GetScript("OnEvent")
			if fn then fn(uef, e, ...) end
		end)
		self.errEv:RegisterEvent("UI_ERROR_MESSAGE")
	elseif not on and self.errOn then
		self.errOn = false
		self.errEv:UnregisterEvent("UI_ERROR_MESSAGE")
		uef:RegisterEvent("UI_ERROR_MESSAGE")
	end
end

-- Cerrar un globo con el Hide del propio marco, nunca con HelpTip:Hide ni con
-- sus métodos: esos corren a nombre de Enso y, en el aviso «talentos sin
-- gastar», dejaban marcadas las barras de acción (bloqueos en combate). Con el
-- Hide del marco, su OnHide lo lanza el juego y el cierre queda limpio.
local function HideTip(parent, text)
	local found
	for f in HelpTip.framePool:EnumerateActive() do
		if f.info and f.info.text == text and f:GetParent() == parent then found = f break end
	end
	if found then found:Hide() end
end

function QL:ApplyTutorials()
	local db = HUI.db.qol or {}
	if self:Get("tutorials") then
		Call(SetCVar, "showTutorials", "0")
		Call(SetCVar, "showNPETutorials", "0")
		db.tutSet = true
		if HelpTip and HelpTip.Show and not self.tipHooked then
			self.tipHooked = true
			hooksecurefunc(HelpTip, "Show", function(_, parent, info)
				if not QL:Get("tutorials") or type(info) ~= "table" then return end
				-- Marcarlo como visto: no vuelve a salir
				if info.cvarBitfield and info.bitfieldFlag and C_CVar and C_CVar.SetCVarBitfield then
					Call(C_CVar.SetCVarBitfield, info.cvarBitfield, info.bitfieldFlag, true)
				end
				if info.cvar then Call(SetCVar, info.cvar, info.cvarValue or "1") end
				C_Timer.After(0, function() Call(HideTip, parent, info.text) end)
			end)
		end
	elseif db.tutSet then
		db.tutSet = nil
		Call(SetCVar, "showTutorials", "1")
	end
	-- Cartel grande al matar un jefe (botín): volver a verlo pide recargar
	if self:Get("bossBanner") and BossBanner and not self.bannerOff then
		self.bannerOff = true
		BossBanner:UnregisterAllEvents()
		BossBanner:Hide()
	end
end

---------------------------------------------------------------------------
-- Resurrección automática
---------------------------------------------------------------------------
function QL:ApplyRes()
	if not self.resEv then
		self.resEv = Listener(function(_, _, inviter)
			local mode = QL:Get("autoRes")
			if mode == "ASK" then return end
			if mode == "OOC" then
				local ok, busy = pcall(function() return inviter and UnitAffectingCombat(inviter) and true or false end)
				if not ok or busy then return end
			end
			C_Timer.After(0.3, function()
				if not UnitIsDeadOrGhost("player") then return end
				Call(AcceptResurrect)
				-- Solo se cierra la ventana si de verdad funcionó
				C_Timer.After(1, function()
					if not UnitIsDeadOrGhost("player") then
						HidePopup("RESURRECT", "RESURRECT_NO_SICKNESS", "RESURRECT_NO_TIMER")
					end
				end)
			end)
		end)
	end
	Events(self.resEv, self:Get("autoRes") ~= "ASK", "RESURRECT_REQUEST")
end

---------------------------------------------------------------------------
-- Mover ventanas de Blizzard: Mayús + arrastrar (se guarda) o Ctrl +
-- arrastrar (solo hasta que se cierra)
---------------------------------------------------------------------------
local PANELS = {
	"CharacterFrame", "FriendsFrame", "GossipFrame", "QuestFrame", "MerchantFrame", "MailFrame",
	"SpellBookFrame", "PVEFrame", "DressUpFrame", "TradeFrame", "ItemTextFrame", "TabardFrame",
	"PetStableFrame", "TaxiFrame", "QuestLogFrame", "AddonList", "SettingsPanel", "HelpFrame",
	"LFGParentFrame", "PVPFrame", "WorldStateScoreFrame", "PlayerSpellsFrame", "ProfessionsFrame",
	"ProfessionsBookFrame", "AchievementFrame", "CollectionsJournal", "EncounterJournal",
	"CommunitiesFrame", "AuctionHouseFrame", "AuctionFrame", "ClassTrainerFrame", "MacroFrame",
	"InspectFrame", "PlayerTalentFrame", "TalentFrame", "CalendarFrame", "WeeklyRewardsFrame",
	"ItemUpgradeFrame", "ItemSocketingFrame", "TradeSkillFrame", "CraftFrame", "KeyBindingFrame",
	"GuildBankFrame", "VoidStorageFrame", "ScrappingMachineFrame", "ChallengesKeystoneFrame",
	"GenericTraitFrame", "DelvesCompanionConfigurationFrame", "GuildFrame", "TimeManagerFrame",
	"BlackMarketFrame", "TransmogFrame", "WardrobeFrame", "ProfessionsCustomerOrdersFrame",
	"CooldownViewerSettings", "InspectRecipeFrame", "GuildControlUI", "LookingForGuildFrame",
}
local hookedPanels, tempPos = {}, setmetatable({}, { __mode = "k" })

local function PanelPos(f)
	local saved = HUI.db.qol and HUI.db.qol.panels
	return tempPos[f] or (saved and saved[f:GetName() or ""])
end

local function PlacePanel(f)
	if not QL:Get("movePanels") or f.huiMoveMode then return end
	local p = PanelPos(f)
	if not p or (InCombatLockdown() and f:IsProtected()) then return end
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", p[1], p[2])
end

local function HookPanel(f)
	if not f or hookedPanels[f] or not f.HookScript or not f.GetName or not f:GetName() then return end
	hookedPanels[f] = true
	f:HookScript("OnMouseDown", function(self, btn)
		if btn ~= "LeftButton" or not QL:Get("movePanels") then return end
		local shift, ctrl = IsShiftKeyDown(), IsControlKeyDown()
		if not (shift or ctrl) or (InCombatLockdown() and self:IsProtected()) then return end
		self:SetMovable(true)
		self:StartMoving()
		self.huiMoveMode = shift and "SAVE" or "TEMP"
	end)
	f:HookScript("OnMouseUp", function(self)
		local mode = self.huiMoveMode
		if not mode then return end
		self:StopMovingOrSizing()
		self.huiMoveMode = nil
		if self.SetUserPlaced then pcall(self.SetUserPlaced, self, false) end
		local x, y = self:GetLeft(), self:GetTop()
		if not x then return end
		x, y = math.floor(x + 0.5), math.floor(y + 0.5)
		if mode == "TEMP" then
			tempPos[self] = { x, y }
		else
			tempPos[self] = nil
			HUI.db.qol = HUI.db.qol or {}
			HUI.db.qol.panels = HUI.db.qol.panels or {}
			HUI.db.qol.panels[self:GetName()] = { x, y }
		end
		PlacePanel(self)
	end)
	f:HookScript("OnShow", PlacePanel)
	f:HookScript("OnHide", function(self)
		tempPos[self] = nil
		if self.huiMoveMode then self:StopMovingOrSizing() self.huiMoveMode = nil end
	end)
	if f:IsShown() then PlacePanel(f) end
end

function QL:HookPanels()
	if not self:Get("movePanels") then return end
	for _, n in ipairs(PANELS) do HookPanel(_G[n]) end
	-- Blizzard recoloca sus ventanas cada vez que abre otra: se vuelve a poner
	if not self.panelPosHooked and type(UpdateUIPanelPositions) == "function" then
		self.panelPosHooked = true
		hooksecurefunc("UpdateUIPanelPositions", function()
			for f in pairs(hookedPanels) do if f:IsShown() then PlacePanel(f) end end
		end)
	end
end

function QL:ResetPanels()
	if HUI.db.qol then HUI.db.qol.panels = nil end
	wipe(tempPos)
	HUI:Print(L["Ventanas de Blizzard: posiciones borradas (se notan al volver a abrirlas)."])
end

---------------------------------------------------------------------------
-- SS-1 STATS: recuadro de estadísticas secundarias
---------------------------------------------------------------------------
local function N(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, a = pcall(fn, ...)
	if ok and type(a) == "number" then return a end
end

local function MaxSchool(fn)
	local best
	for s = 2, 7 do
		local v = N(fn, s)
		if v and (not best or v > best) then best = v end
	end
	return best
end

local function AP(ranged)
	local fn = ranged and UnitRangedAttackPower or UnitAttackPower
	if type(fn) ~= "function" then return nil end
	local ok, b, p, n = pcall(fn, "player")
	if ok and type(b) == "number" then return b + (p or 0) + (n or 0) end
end

function QL:StatRows()
	local out = {}
	local function Add(label, v, fmt, always)
		if v and (always or v > 0.05) then out[#out + 1] = { label, string.format(fmt or "%.1f%%", v) } end
	end
	if not HUI.IS_FOREVER then
		local crit = math.max(N(GetCritChance) or 0, N(GetRangedCritChance) or 0, MaxSchool(GetSpellCritChance) or 0)
		Add("CRIT", crit, nil, true)
		Add("HASTE", N(GetHaste), nil, true)
		Add("MASTERY", N(GetMasteryEffect), nil, true)
		local cv = CR_VERSATILITY_DAMAGE_DONE
		if cv then Add("VERS", (N(GetCombatRatingBonus, cv) or 0) + (N(GetVersatilityBonus, cv) or 0), nil, true) end
		Add("LEECH", N(GetLifesteal))
		Add("AVOID", N(GetAvoidance))
		Add("SPEED", N(GetSpeed))
	else
		local _, cls = UnitClass("player")
		if cls == "HUNTER" then
			Add("RAP", AP(true), "%d", true)
			Add("CRIT", N(GetRangedCritChance), nil, true)
			Add("HIT", N(GetHitModifier), nil, true)
			Add("SPEED", N(UnitRangedDamage, "player"), "%.2fs")
		elseif cls == "MAGE" or cls == "WARLOCK" or cls == "PRIEST" then
			Add("SP", MaxSchool(GetSpellBonusDamage), "%d", true)
			Add("CRIT", MaxSchool(GetSpellCritChance), nil, true)
			Add("HIT", N(GetSpellHitModifier), nil, true)
		elseif cls == "PALADIN" or cls == "SHAMAN" or cls == "DRUID" then
			Add("AP", AP(false), "%d", true)
			Add("SP", MaxSchool(GetSpellBonusDamage), "%d")
			Add("CRIT", N(GetCritChance), nil, true)
			Add("S.CRIT", MaxSchool(GetSpellCritChance))
			Add("HIT", N(GetHitModifier))
		else
			Add("AP", AP(false), "%d", true)
			Add("CRIT", N(GetCritChance), nil, true)
			Add("HIT", N(GetHitModifier), nil, true)
			Add("DODGE", N(GetDodgeChance))
		end
	end
	return out
end

local STAT_W, STAT_ROW = 118, 14

function QL:BuildStats()
	if self.statsFrame then return self.statsFrame end
	local f = HUI:CreatePanel("Enso_Stats", UIParent, { width = STAT_W, height = 4 * STAT_ROW + 10 })
	f:SetFrameStrata("LOW")
	f.rows = {}
	f:Hide()
	self.statsFrame = f
	HUI:MakeMovable(f, "qolstats", { "LEFT", "LEFT", 24, 140 }, { mouseOnlyUnlocked = true, label = "SS-1  ·  STATS" })
	local acc = 0
	f:SetScript("OnUpdate", function(_, el)
		acc = acc + el
		if acc < 0.5 then return end
		acc = 0
		QL:PaintStats()
	end)
	return f
end

function QL:PaintStats()
	local f = self.statsFrame
	if not f then return end
	local ok, list = pcall(self.StatRows, self)
	if not ok or type(list) ~= "table" then return end
	for i, r in ipairs(list) do
		local row = f.rows[i]
		if not row then
			row = {}
			row.l = HUI:CreateText(f, 9, C.dim, true)
			row.l:SetPoint("TOPLEFT", 8, -5 - (i - 1) * STAT_ROW)
			row.v = HUI:CreateText(f, 10, C.text, true)
			row.v:SetPoint("TOPRIGHT", -8, -5 - (i - 1) * STAT_ROW)
			f.rows[i] = row
		end
		row.l:SetText(r[1])
		row.v:SetText(r[2])
		row.l:Show() row.v:Show()
	end
	for i = #list + 1, #f.rows do f.rows[i].l:Hide() f.rows[i].v:Hide() end
	local h = math.max(1, #list) * STAT_ROW + 10
	if math.abs(f:GetHeight() - h) > 0.5 and not InCombatLockdown() then f:SetHeight(h) end
end

function QL:StatsVisible()
	local m = self:Get("stats")
	if m == "OFF" then return false end
	if not HUI.db.locked then return true end
	return m == "ALWAYS" or (m == "COMBAT" and (InCombatLockdown() or UnitAffectingCombat("player")))
end

function QL:ApplyStats()
	if self:Get("stats") == "OFF" and not self.statsFrame then return end
	local f = self:BuildStats()
	if not self.statsEv then
		self.statsEv = Listener(function() QL:ApplyStats() end)
		self.statsEv:RegisterEvent("PLAYER_REGEN_DISABLED")
		self.statsEv:RegisterEvent("PLAYER_REGEN_ENABLED")
	end
	local show = self:StatsVisible()
	f:SetShown(show)
	if show then self:PaintStats() end
end

---------------------------------------------------------------------------
-- RG-1 RANGE: distancia al objetivo con los hechizos que conoces
-- (el más corto que llega y el más largo que no llega = «30-35»)
---------------------------------------------------------------------------
local BOOK = BOOKTYPE_SPELL or "spell"

local function SpellRange(id, slot)
	if id and C_Spell and C_Spell.GetSpellInfo then
		local i = C_Spell.GetSpellInfo(id)
		if i then return i.minRange, i.maxRange end
	elseif slot and GetSpellInfo then
		local name = GetSpellBookItemName and GetSpellBookItemName(slot, BOOK)
		if name then
			local _, _, _, _, mn, mx = GetSpellInfo(name)
			return mn, mx
		end
	end
end

function QL:ScanRange()
	local harm, help = {}, {}
	local function Consider(id, slot)
		local ok, mn, mx = pcall(SpellRange, id, slot)
		if not ok or type(mx) ~= "number" or mx <= 0 or mx > 100 or (mn or 0) > 0 then return end
		mx = math.floor(mx + 0.5)
		local okH, harmful = pcall(function()
			if id and C_Spell and C_Spell.IsSpellHarmful then return C_Spell.IsSpellHarmful(id) and true or false end
			return IsHarmfulSpell and IsHarmfulSpell(slot, BOOK) and true or false
		end)
		local okP, helpful = pcall(function()
			if id and C_Spell and C_Spell.IsSpellHelpful then return C_Spell.IsSpellHelpful(id) and true or false end
			return IsHelpfulSpell and IsHelpfulSpell(slot, BOOK) and true or false
		end)
		local t = (okH and harmful) and harm or (okP and helpful) and help
		if t and not t[mx] then t[mx] = { range = mx, id = id, slot = slot } end
	end
	if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines and Enum and Enum.SpellBookSpellBank then
		local bank = Enum.SpellBookSpellBank.Player
		for i = 1, C_SpellBook.GetNumSpellBookSkillLines() or 0 do
			local line = C_SpellBook.GetSpellBookSkillLineInfo(i)
			if line and not line.shouldHide and not line.offSpecID then
				for s = line.itemIndexOffset + 1, line.itemIndexOffset + line.numSpellBookItems do
					local it = C_SpellBook.GetSpellBookItemInfo(s, bank)
					if it and it.spellID and not it.isPassive and not it.isOffSpec
						and it.itemType == Enum.SpellBookItemType.Spell then
						Consider(it.spellID)
					end
				end
			end
		end
	elseif GetNumSpellTabs then
		for t = 1, GetNumSpellTabs() or 0 do
			local _, _, offset, num = GetSpellTabInfo(t)
			for s = (offset or 0) + 1, (offset or 0) + (num or 0) do
				if not (IsPassiveSpell and IsPassiveSpell(s, BOOK)) then
					local sid
					if GetSpellBookItemInfo then
						local ok, kind, id = pcall(GetSpellBookItemInfo, s, BOOK)
						if ok and kind == "SPELL" and type(id) == "number" then sid = id end
					end
					Consider(sid, s)
				end
			end
		end
	end
	local function Sorted(t)
		local out = {}
		for _, p in pairs(t) do out[#out + 1] = p end
		table.sort(out, function(a, b) return a.range < b.range end)
		return out
	end
	self.rHarm, self.rHelp = Sorted(harm), Sorted(help)
end

local function InRange(p, unit)
	local ok, r = pcall(function()
		if p.id and C_Spell and C_Spell.IsSpellInRange then
			local v = C_Spell.IsSpellInRange(p.id, unit)
			if v == nil then return nil end
			return v and true or false
		elseif p.slot and IsSpellInRange then
			local v = IsSpellInRange(p.slot, BOOK, unit)
			if v == nil then return nil end
			return v == 1 or v == true
		end
	end)
	if ok then return r end
end

local function Interact(unit, idx)
	if InCombatLockdown() or not CheckInteractDistance then return nil end
	local ok, r = pcall(function() return CheckInteractDistance(unit, idx) and true or false end)
	if ok then return r end
end

-- Devuelve el texto y si está dentro del alcance (true/false/nil)
function QL:RangeText(unit)
	if not self.rHarm then self:ScanRange() end
	local hostile = UnitCanAttack("player", unit)
	local list = hostile and self.rHarm or self.rHelp
	local minIn, maxOut
	for _, p in ipairs(list) do
		local r = InRange(p, unit)
		if r == true then
			if not minIn or p.range < minIn then minIn = p.range end
		elseif r == false then
			if not maxOut or p.range > maxOut then maxOut = p.range end
		end
	end
	-- Fuera de combate se afina con las distancias de interacción (~10 y ~28)
	for _, e in ipairs({ { 3, 10 }, { 1, 28 } }) do
		local r = Interact(unit, e[1])
		if r == true then
			if not minIn or e[2] < minIn then minIn = e[2] end
		elseif r == false then
			if not maxOut or e[2] > maxOut then maxOut = e[2] end
		end
	end
	if minIn and maxOut and maxOut < minIn then return maxOut .. "-" .. minIn, true, minIn end
	if minIn then return "0-" .. minIn, true, minIn end
	if maxOut then return maxOut .. "+", false end
end

function QL:BuildRange()
	if self.rangeFrame then return self.rangeFrame end
	local f = CreateFrame("Frame", "Enso_Range", UIParent)
	f:SetSize(80, 22)
	f:SetFrameStrata("LOW")
	local t = HUI:CreateText(f, 15, C.text, true)
	t:SetPoint("CENTER")
	f.text = t
	f:Hide()
	self.rangeFrame = f
	HUI:MakeMovable(f, "qolrange", { "CENTER", "CENTER", 0, -170 }, { mouseOnlyUnlocked = true, label = "RG-1  ·  RANGE" })
	local acc = 0
	f:SetScript("OnUpdate", function(self, el)
		acc = acc + el
		if acc < 0.1 then return end
		acc = 0
		if not HUI.db.locked and not UnitExists("target") then self.text:SetText("30-35") return end
		local txt, inside, near = QL:RangeText("target")
		self.text:SetText(txt or "--")
		local col = inside == false and C.warn or (near and near <= 5) and { 0.30, 0.85, 0.40, 1 } or C.text
		self.text:SetTextColor(unpack(col))
	end)
	return f
end

function QL:RangeVisible()
	local m = self:Get("range")
	if m == "OFF" then return false end
	if not HUI.db.locked then return true end
	if not UnitExists("target") or UnitIsUnit("target", "player") then return false end
	return m == "ON" or (m == "COMBAT" and (InCombatLockdown() or UnitAffectingCombat("player")))
end

function QL:ApplyRange()
	if self:Get("range") == "OFF" and not self.rangeFrame then return end
	local f = self:BuildRange()
	if not self.rangeEv then
		self.rangeEv = Listener(function(_, e)
			if e == "SPELLS_CHANGED" or e == "PLAYER_TALENT_UPDATE" or e == "LEARNED_SPELL_IN_TAB" then QL.rHarm = nil end
			f:SetShown(QL:RangeVisible())
		end)
		HUI:SafeRegister(self.rangeEv, "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
			"SPELLS_CHANGED", "PLAYER_TALENT_UPDATE", "LEARNED_SPELL_IN_TAB")
	end
	f:SetShown(self:RangeVisible())
end

---------------------------------------------------------------------------
-- DA-1 DEATHS: aviso en el centro cuando muere alguien del grupo
---------------------------------------------------------------------------
local DEATH_LINES, DEATH_TIME = 3, 4

function QL:BuildDeaths()
	if self.deathFrame then return self.deathFrame end
	local f = CreateFrame("Frame", "Enso_Deaths", UIParent)
	f:SetSize(320, 64)
	f:SetFrameStrata("HIGH")
	local t = HUI:CreateText(f, 18, C.text, true)
	t:SetPoint("TOP")
	t:SetWidth(600)
	t:SetJustifyH("CENTER")
	f.text = t
	f.lines = {}
	f:Hide()
	self.deathFrame = f
	HUI:MakeMovable(f, "qoldeaths", { "TOP", "TOP", 0, -230 }, { mouseOnlyUnlocked = true, label = "DA-1  ·  DEATHS" })
	HUI:FadeOnShow(f)
	f:SetScript("OnUpdate", function(self)
		if not HUI.db.locked then return end
		local left = (self.hideAt or 0) - GetTime()
		if left <= 0 then
			wipe(self.lines)
			self:Hide()
		else
			self:SetAlpha(math.min(1, left / 0.6))
		end
	end)
	return f
end

function QL:AnnounceDeath(name, class)
	local f = self:BuildDeaths()
	local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
	local who = c and ("|c" .. c.colorStr .. name .. "|r") or name
	table.insert(f.lines, string.format(L["%s HA MUERTO"], who))
	while #f.lines > DEATH_LINES do table.remove(f.lines, 1) end
	f.text:SetText(table.concat(f.lines, "\n"))
	f.text:SetTextColor(unpack(C.warn or C.accent))
	f.hideAt = GetTime() + DEATH_TIME
	f:SetAlpha(1)
	f:Show()
end

function QL:DeathTest()
	local _, cls = UnitClass("player")
	self:AnnounceDeath(UnitName("player") or "?", cls)
end

local deadState = {}

local function DeathKey(unit)
	local ok, k = pcall(function()
		local n, r = UnitName(unit)
		if not n then return nil end
		return r and r ~= "" and (n .. "-" .. r) or n
	end)
	if ok then return k end
end

local function IsDead(unit)
	local ok, d = pcall(function()
		if UnitIsFeignDeath and UnitIsFeignDeath(unit) then return false end
		return UnitIsDead(unit) and true or false
	end)
	return ok and d
end

local function GroupUnit(unit)
	if type(unit) ~= "string" then return false end
	if IsInRaid() then return unit:find("^raid%d") ~= nil end
	return unit:find("^party%d") ~= nil
end

function QL:SeedDeaths()
	wipe(deadState)
	local prefix, n = IsInRaid() and "raid" or "party", GetNumGroupMembers()
	for i = 1, n do
		local u = prefix .. i
		local k = UnitExists(u) and DeathKey(u)
		if k then deadState[k] = IsDead(u) end
	end
end

function QL:ApplyDeaths()
	local mode = self:Get("deaths")
	if not self.deathEv then
		self.deathEv = Listener(function(_, e, unit)
			if e == "GROUP_ROSTER_UPDATE" or e == "PLAYER_ENTERING_WORLD" then return QL:SeedDeaths() end
			if not GroupUnit(unit) then return end
			local m = QL:Get("deaths")
			if m == "PARTY" and IsInRaid() then return end
			local k = DeathKey(unit)
			if not k then return end
			local dead = IsDead(unit)
			if dead and deadState[k] == false then
				local _, cls = UnitClass(unit)
				QL:AnnounceDeath((UnitName(unit)), cls)
			end
			deadState[k] = dead
		end)
	end
	Events(self.deathEv, mode ~= "OFF", "UNIT_HEALTH", "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD")
	if mode ~= "OFF" then self:SeedDeaths() end
end

---------------------------------------------------------------------------
-- Mítica+: piedra angular sola en el pedestal (Retail)
---------------------------------------------------------------------------
function QL:SlotKeystone()
	if not (C_ChallengeMode and C_ChallengeMode.SlotKeystone) then return end
	if C_ChallengeMode.HasSlottedKeystone and C_ChallengeMode.HasSlottedKeystone() then return end
	local isKey = C_Item and C_Item.IsItemKeystoneByID
	if not isKey then return end
	for bag = 0, (NUM_BAG_SLOTS or 4) + 1 do
		for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			if info and info.itemID and isKey(info.itemID) then
				C_Container.PickupContainerItem(bag, slot)
				if CursorHasItem() then C_ChallengeMode.SlotKeystone() end
				return
			end
		end
	end
end

function QL:ApplyKeystone()
	if HUI.IS_FOREVER then return end
	self.keyEv = self.keyEv or Listener(function() QL:SlotKeystone() end)
	Events(self.keyEv, self:Get("keystone"), "CHALLENGE_MODE_KEYSTONE_RECEPTABLE_OPEN")
end

---------------------------------------------------------------------------
-- Buscador de grupos: doble clic = inscribirse; la nota se mantiene (Retail)
---------------------------------------------------------------------------
function QL:HookLFG()
	if HUI.IS_FOREVER or self.lfgHooked then return end
	local panel = LFGListFrame and LFGListFrame.SearchPanel
	local dlg = LFGListApplicationDialog
	if not (panel and panel.ScrollBox and dlg and ScrollUtil and ScrollUtil.AddInitializedFrameCallback) then return end
	self.lfgHooked = true
	local function OnDouble(_, button)
		if button ~= "LeftButton" or not QL:Get("quickSignup") or IsShiftKeyDown() then return end
		if panel.SignUpButton and panel.SignUpButton:IsEnabled() and LFGListSearchPanel_SignUp then
			QL.autoSign = true
			LFGListSearchPanel_SignUp(panel)
			QL.autoSign = nil
		end
	end
	ScrollUtil.AddInitializedFrameCallback(panel.ScrollBox, function(_, entry)
		if entry and not entry.huiDouble and entry.HookScript then
			entry.huiDouble = true
			entry:HookScript("OnDoubleClick", OnDouble)
		end
	end, self, true)
	local box = dlg.Description and dlg.Description.EditBox
	dlg:HookScript("OnShow", function(d)
		if box and QL:Get("keepNote") and HUI.char.lfgNote and HUI.char.lfgNote ~= "" then
			box:SetText(HUI.char.lfgNote)
		end
		if QL.autoSign and d.SignUpButton and d.SignUpButton:IsEnabled() then d.SignUpButton:Click() end
	end)
	if dlg.SignUpButton and box then
		dlg.SignUpButton:HookScript("OnClick", function()
			if QL:Get("keepNote") then HUI.char.lfgNote = box:GetText() end
		end)
	end
end

---------------------------------------------------------------------------
-- Registro de combate solo donde sirve
---------------------------------------------------------------------------
function QL:WantLog()
	local mode = self:Get("combatLog")
	if mode == "OFF" then return false end
	local inside, kind = IsInInstance()
	if not inside then return false end
	if mode == "ALL" then return kind == "party" or kind == "raid" or kind == "scenario" end
	local diff = select(3, GetInstanceInfo())
	if kind == "raid" then return true end
	if kind == "party" then
		if HUI.IS_FOREVER then return diff == 2 end -- heroica
		return diff == 8 or diff == 23 -- piedra angular / mítica
	end
	return false
end

function QL:CheckLog()
	if not LoggingCombat then return end
	local want, on = self:WantLog(), LoggingCombat()
	if want and not on then
		LoggingCombat(true)
		HUI.char.qolLogOn = true
		Call(SetCVar, "advancedCombatLogging", "1")
		HUI:Print(L["Registro de combate: ACTIVADO (Logs\\WoWCombatLog.txt)."])
	elseif not want and on and HUI.char.qolLogOn then
		LoggingCombat(false)
		HUI.char.qolLogOn = nil
		HUI:Print(L["Registro de combate: DESACTIVADO."])
	end
end

function QL:ApplyLog()
	self.logEv = self.logEv or Listener(function() C_Timer.After(1, function() QL:CheckLog() end) end)
	local on = self:Get("combatLog") ~= "OFF" or HUI.char.qolLogOn
	Events(self.logEv, on, "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "CHALLENGE_MODE_START", "PLAYER_DIFFICULTY_CHANGED")
	if on then self:CheckLog() end
end

---------------------------------------------------------------------------
-- Nivel de objeto en la lista al cambiar una pieza (EquipmentFlyout)
---------------------------------------------------------------------------
local function LinkAt(loc)
	if EquipmentManager_GetLocationData then
		local d = EquipmentManager_GetLocationData(loc)
		if d then
			if d.isBags then return C_Container.GetContainerItemLink(d.bag, d.slot) end
			if d.isPlayer then return GetInventoryItemLink("player", d.slot) end
		end
	elseif EquipmentManager_UnpackLocation then
		local player, _, bags, _, slot, bag = EquipmentManager_UnpackLocation(loc)
		if bags then
			local get = (C_Container and C_Container.GetContainerItemLink) or GetContainerItemLink
			return get and get(bag, slot)
		elseif player then
			return GetInventoryItemLink("player", slot)
		end
	end
end

function QL:HookFlyout()
	if self.flyHooked or type(EquipmentFlyout_DisplayButton) ~= "function" then return end
	self.flyHooked = true
	hooksecurefunc("EquipmentFlyout_DisplayButton", function(button)
		local fs = button.huiIlvl
		if not fs then
			fs = HUI:CreateText(button, 10, C.text, true, "OVERLAY")
			fs:SetPoint("BOTTOM", 0, 2)
			button.huiIlvl = fs
		end
		fs:SetText("")
		local loc = button.location
		if not QL:Get("flyoutIlvl") or not loc then return end
		if EQUIPMENTFLYOUT_FIRST_SPECIAL_LOCATION and loc >= EQUIPMENTFLYOUT_FIRST_SPECIAL_LOCATION then return end
		local ok, link = pcall(LinkAt, loc)
		if not ok or not link then return end
		local getLvl = (C_Item and C_Item.GetDetailedItemLevelInfo) or GetDetailedItemLevelInfo
		local okL, lvl = pcall(getLvl or error, link)
		if not okL or not lvl then return end
		fs:SetText(lvl)
		local q = select(3, ((C_Item and C_Item.GetItemInfo) or GetItemInfo)(link))
		local qc = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
		if qc then fs:SetTextColor(qc.r, qc.g, qc.b) else fs:SetTextColor(unpack(C.text)) end
	end)
end

---------------------------------------------------------------------------
-- Disfraces: bufos de tu lista que se quitan solos fuera de combate
-- (gorro de cocinero, disfraces, juguetes...). La lista se arma desde
-- HUB-1 > UTILITIES con los bufos que tengas puestos en ese momento.
---------------------------------------------------------------------------
local function EachBuff(fn)
	for i = 1, 40 do
		local name, id, icon
		if C_UnitAuras and C_UnitAuras.GetBuffDataByIndex then
			local a = C_UnitAuras.GetBuffDataByIndex("player", i)
			if not a then return end
			name, id, icon = a.name, a.spellId, a.icon
		elseif UnitBuff then
			local n, ic, _, _, _, _, _, _, _, sid = UnitBuff("player", i)
			if not n then return end
			name, id, icon = n, sid, ic
		else
			return
		end
		if fn(i, name, id, icon) then return end
	end
end
QL.EachBuff = EachBuff

function QL:DropList()
	HUI.db.qol = HUI.db.qol or {}
	HUI.db.qol.dropList = HUI.db.qol.dropList or {}
	return HUI.db.qol.dropList
end

function QL:DropAuras()
	if InCombatLockdown() or not self:Get("dropAuras") then return end
	local list = HUI.db.qol and HUI.db.qol.dropList
	if not list or not next(list) then return end
	pcall(EachBuff, function(i, _, id)
		if id and list[id] then
			Call(CancelUnitBuff, "player", i, "HELPFUL")
			return true -- uno por vez: los índices cambian
		end
	end)
end

function QL:ApplyDrop()
	self.dropEv = self.dropEv or Listener(function() QL:DropAuras() end)
	local on = self:Get("dropAuras") and HUI.db.qol and HUI.db.qol.dropList and next(HUI.db.qol.dropList) ~= nil
	if on then
		if self.dropEv.RegisterUnitEvent then self.dropEv:RegisterUnitEvent("UNIT_AURA", "player")
		else self.dropEv:RegisterEvent("UNIT_AURA") end
		self.dropEv:RegisterEvent("PLAYER_REGEN_ENABLED")
		self:DropAuras()
	else
		self.dropEv:UnregisterAllEvents()
	end
end

-- Menú: añadir uno de los bufos que tienes ahora o quitar uno de la lista
function QL:DropMenu(owner)
	if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
	local list = self:DropList()
	MenuUtil.CreateContextMenu(owner, function(_, root)
		root:CreateTitle(L["AÑADIR (BUFOS QUE TIENES AHORA)"])
		local any = false
		pcall(EachBuff, function(_, name, id, icon)
			if id and name and not list[id] then
				any = true
				root:CreateButton((icon and ("|T" .. icon .. ":14|t ") or "") .. name, function()
					list[id] = name
					QL:ApplyDrop()
				end)
			end
		end)
		if not any then root:CreateTitle("|cff8a8a87" .. L["(ninguno)"] .. "|r") end
		if next(list) then
			root:CreateDivider()
			root:CreateTitle(L["QUITAR DE LA LISTA"])
			for id, name in pairs(list) do
				root:CreateButton(name .. " |cff8a8a87(" .. id .. ")|r", function()
					list[id] = nil
					QL:ApplyDrop()
				end)
			end
		end
	end)
end

---------------------------------------------------------------------------
-- MOVE UI: los marcos nuevos se ven mientras editas
---------------------------------------------------------------------------
function QL:OnLockChanged(locked)
	if self.statsFrame then self:ApplyStats() end
	if self.rangeFrame then self.rangeFrame:SetShown(self:RangeVisible()) end
	if self.deathFrame then
		if not locked then
			self.deathFrame.text:SetText(string.format(L["%s HA MUERTO"], UnitName("player") or "?"))
			self.deathFrame:SetAlpha(1)
			self.deathFrame:Show()
		else
			wipe(self.deathFrame.lines)
			self.deathFrame:Hide()
		end
	end
end

function QL:ApplyAll()
	self:ApplyConfirms()
	self:ApplyErrors()
	self:ApplyTutorials()
	self:ApplyRes()
	self:HookPanels()
	self:ApplyStats()
	self:ApplyRange()
	self:ApplyDeaths()
	self:ApplyKeystone()
	self:ApplyLog()
	self:ApplyDrop()
end

---------------------------------------------------------------------------
function QL:Enable()
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("MAIL_SHOW")
	ev:RegisterEvent("MERCHANT_SHOW")
	ev:RegisterEvent("ADDON_LOADED")
	ev:SetScript("OnEvent", function(_, event)
		if event == "MAIL_SHOW" and Opt("mailAlts") then QL:MailAlts()
		elseif event == "MERCHANT_SHOW" and Opt("bulkBuy") then QL:BulkBuy()
		elseif event == "ADDON_LOADED" then
			-- Ventanas que Blizzard carga al abrirlas por primera vez
			QL:HookPanels()
			QL:HookLFG()
			QL:HookFlyout()
		end
	end)
	if Opt("stackSplit") then self:StackSplit() end
	self:HookLFG()
	self:HookFlyout()
	self.ready = true
	self:ApplyAll()
end
