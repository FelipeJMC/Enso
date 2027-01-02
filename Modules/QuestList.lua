-- Enso · Seguimiento de misiones: la lista en pantalla (2026-12-27).
--
-- La enciende Modules/Objectives.lua cuando «quién muestra las misiones» es
-- ENSO. Junta los avisos del juego en una lectura cada 0,1 s, decide con
-- QuestCore y pinta con QuestDraw.
--
-- El marco NO puede llevar dentro botones seguros, ni tener anclado nada que
-- los lleve: el juego lo protegería y en combate no podría cambiar de tamaño.
-- Por eso los botones de objeto cuelgan de UIParent, en coordenadas sueltas.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local QC, QD, QW = ns.QuestCore, ns.QuestData, ns.QuestDraw
local C, M = HUI.colors, HUI.media
local IsSecret = issecretvalue or function() return false end

local QL = {}
ns.QuestList = QL

local KEY = "questlist"
local BOTTOM_GAP = 20 -- lo que se deja libre hasta el borde de abajo

function QL:Get(key) return QC.Get(HUI.db.objectives, HUI.look, key) end

---------------------------------------------------------------------------
-- Sitio. De serie, el mismo que el seguimiento de Blizzard (bajo el minimapa,
-- o donde lo pusieras en el Edit Mode); al moverla, donde la dejes.
---------------------------------------------------------------------------
function QL:Place()
	local a = self.anchor
	if HUI.db.positions[KEY] or HUI.dragging == a then return end
	local l, b, w, h
	for _, f in ipairs({ ObjectiveTrackerFrame or false, HUI.modules.Minimap and HUI.modules.Minimap.panel or false }) do
		if f and not l then
			l, b, w, h = HUI:ScreenRect(f)
			if l and f ~= ObjectiveTrackerFrame then b, h = b - 8, 0 end -- debajo del minimapa
		end
	end
	if not l then return end
	-- (dentro de la zona de juego, si la hay)
	local zl, zw = HUI:ZoneRect()
	if zl > 0 then w = math.min(l + w, zl + zw - 8) - l end
	local s = HUI.RelScale(a)
	local x, y = (l + w - UIParent:GetWidth()) / s, (b + h - UIParent:GetHeight()) / s
	local d = a.huiDefault
	if math.abs(d[3] - x) < 0.5 and math.abs(d[4] - y) < 0.5 then return end
	a.huiDefault, a.huiOnScreen = { "TOPRIGHT", "TOPRIGHT", x, y }, true
	HUI:RestorePosition(a)
end

-- En el modo mover se agarra de toda la lista, no solo de la franja del ancla
function QL:Cover()
	local a, view = self.anchor, self.view
	local over = a.huiOverlay
	local more = view:IsShown() and view:GetHeight() * self:Get("scale") - a:GetHeight() or 0
	over:ClearAllPoints()
	over:SetPoint("TOPLEFT", a, "TOPLEFT")
	over:SetPoint("BOTTOMRIGHT", a, "BOTTOMRIGHT", 0, -math.max(0, more))
end

-- Borde derecho y base de la lista, en unidades de UIParent (ahí van las
-- demás secciones de Blizzard)
function QL:Bottom()
	if self.view:IsShown() then
		local l, b, w = HUI:ScreenRect(self.view)
		if l then return l + w, b end
	end
	local l, b, w, h = HUI:ScreenRect(self.anchor)
	if l then return l + w, b + h end
end

---------------------------------------------------------------------------
-- Ponerse al día
---------------------------------------------------------------------------
function QL:Queue()
	if self.queued then return end
	self.queued = true
	C_Timer.After(0.1, function()
		QL.queued = nil
		QL:Refresh()
	end)
end

function QL:Refresh()
	if not self.view then return end
	local now, view, a = GetTime(), self.view, self.anchor
	local quests, focus, popups
	self.taken, self.panel = {}, QD.OwnPanel()
	if self.sample then
		quests, focus, popups = QD.Sample(18, self.sample), -1, {}
	else
		popups = QD.Popups()
		quests, self.taken = QD.Read()
		self.taken = self.taken or {}
		-- una etapa solo cabe entera en la destacada: sin ella, la enseña Blizzard
		if self:Get("focus") == "NONE" and quests[1] and quests[1].scenario then
			self.taken.ScenarioObjectiveTracker = nil
			table.remove(quests, 1)
		end
		QC.Advance(self.F, quests, now)
		focus = QC.Focus(self.F, quests, self:Get("focus"), now)
	end
	local groups = QC.Groups(quests, focus, { ready = self:Get("ready"), combat = self:Get("combat"), inCombat = self.combat })
	local ready, total = 0, 0
	for _, quest in ipairs(quests) do
		if quest.state == "ready" then ready = ready + 1 end
		if not (quest.task or quest.scenario) then total = total + 1 end
	end

	if self.combat and self:Get("combat") == "NONE" then popups = {} end
	self.model = { groups = groups, total = total, ready = ready, popups = popups, closed = HUI.char.quests.closed }

	self:Place()
	if #groups + #popups > 0 and next(self.hidden) == nil then
		local scale, side = self:Get("scale"), self:Get("align")
		a:SetSize(self:Get("width") * scale, 40)
		view:SetScale(scale)
		view:ClearAllPoints()
		view:SetPoint("TOP" .. side, a, "TOP" .. side)
		local _, b, _, h = HUI:ScreenRect(a)
		self.room = b and math.max(120, (b + h) / HUI.RelScale(view) - BOTTOM_GAP) or nil
		view:Show()
		self:Paint()
	else
		view:Hide()
		self:Cover()
	end
	if self.Tidy then self.Tidy() end
	self.quests = quests
	if not InCombatLockdown() then self:PlaceItems(quests, focus) end
	self:PaintItems()
	-- la ayuda abierta, al día
	local tip = self.tip
	if tip and GameTooltip:IsOwned(tip) then
		if tip:IsShown() then self:Tooltip(tip) else GameTooltip:Hide() end
	end

	-- Una recién completada baja sola: hay que volver a mirar entonces
	local left = not self.sample and QC.HoldLeft(self.F, now)
	if left and not (self.holdAt and self.holdAt > now) then
		self.holdAt = now + left + 0.05
		C_Timer.After(left + 0.05, function() QL.holdAt = nil QL:Queue() end)
	end
end

-- Pinta lo ya leído. Con una misión con tiempo a la vista, otra vez cada segundo
function QL:Paint()
	local m, now = self.model, GetTime()
	self.view:Paint(m, self.get)
	self:Cover()
	if self.ticking or m.closed then return end
	for _, g in ipairs(m.groups) do
		for _, quest in ipairs(g.list) do
			if quest.ends and quest.ends > now and quest.state ~= "failed" then
				self.ticking = true
				C_Timer.After(1, function()
					QL.ticking = nil
					if QL.view:IsShown() then QL:Paint() end
				end)
				return
			end
		end
	end
end

-- Motivos para no enseñarla: "mythic", "arena", "petbattle". Se ve sin ninguno
QL.hidden = {}
function QL:SetHidden(reason, on)
	on = on and true or nil
	if self.hidden[reason] == on then return end
	self.hidden[reason] = on
	self:Refresh()
end

---------------------------------------------------------------------------
-- Objetos de misión: hasta 3 botones junto a la destacada, hacia el centro de
-- la pantalla. PlaceItems solo fuera de combate (son botones seguros);
-- PaintItems, cargas y recarga, siempre.
---------------------------------------------------------------------------
local ITEM, ITEM_GAP, ITEM_OFF = 39, 4, 8

local function ItemButton(i)
	local b = CreateFrame("Button", "Enso_QuestItem" .. i, UIParent, "SecureActionButtonTemplate")
	b:Hide()
	b:SetFrameStrata("LOW")
	b:SetSize(ITEM, ITEM)
	b:RegisterForClicks("AnyUp")
	b:SetAttribute("useOnKeyDown", false)
	b:SetAttribute("type1", "item")
	HUI:CreateBackground(b, C.bgHi)
	HUI:CreateBorder(b)
	if HUI.isMinimal then -- ZEN: ranura oscura sin marco, como las barras
		if b.huiBg then b.huiBg:SetVertexColor(0, 0, 0, 0.35) end
		for _, t in ipairs(b.huiBorder or {}) do t:SetAlpha(0) end
	end
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetPoint("TOPLEFT", 2, -2)
	b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
	b.cd:SetAllPoints(b.icon)
	b.cd:SetSwipeTexture(M.white)
	b.cd:SetSwipeColor(0, 0, 0, 0.6)
	b.cd:SetDrawEdge(false)
	b.count = b:CreateFontString(nil, "OVERLAY")
	b.count:SetFont(M.fontBold, 13, "OUTLINE")
	b.count:SetPoint("BOTTOMRIGHT", -1, 2)
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints(b.icon)
	hl:SetColorTexture(C.ink[1], C.ink[2], C.ink[3], 0.14)
	b:SetScript("OnEnter", function(self)
		if not self.link then return end
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:SetHyperlink(self.link)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return b
end

function QL:PlaceItems(quests, focus)
	local view, list = self.view, {}
	if view:IsShown() and not self.sample and not self.model.closed then list = QC.Items(quests, focus) end
	local l, b, w, h
	if #list > 0 then l, b, w, h = HUI:ScreenRect(view) end
	if not l then
		for _, btn in ipairs(self.items or {}) do btn:Hide() end
		return
	end
	if not self.items then
		self.items = {}
		for i = 1, QC.MAX_ITEMS do self.items[i] = ItemButton(i) end
	end
	-- junto al texto si la lista se alinea a ese lado; si no, fuera de ella
	local s = w / view:GetWidth()
	local near = {}
	for _, quest in ipairs(quests) do
		if quest.id == focus or (quest.zone and quest.state == "active") then near[#near + 1] = quest end
	end
	local reach = view:Reach(near, #list * (ITEM + ITEM_GAP)) * s
	local side, screen, x = self:Get("align"), UIParent:GetWidth(), nil
	if l + w / 2 >= screen / 2 then
		x = (side == "RIGHT" and l + w - reach or l) - (ITEM_OFF + ITEM) * s
	else
		x = (side == "LEFT" and l + reach or l + w) + ITEM_OFF * s
	end
	x = math.max(0, math.min(screen - ITEM * s, x))
	local y = b + h - view.focusY * s
	for i, btn in ipairs(self.items) do
		local item = list[i] and list[i].item
		if item then
			if btn.itemID ~= item.id then
				btn.itemID = item.id
				btn:SetAttribute("item1", "item:" .. item.id)
			end
			btn.link = item.link
			btn.icon:SetTexture(item.icon)
			btn:SetScale(s)
			btn:ClearAllPoints()
			btn:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / s, y / s - (i - 1) * (ITEM + ITEM_GAP))
			btn:Show()
		else
			btn:Hide()
		end
	end
end

function QL:PaintItems()
	for _, btn in ipairs(self.items or {}) do
		if btn:IsShown() then
			for _, quest in ipairs(self.quests) do
				local item = quest.item
				if item and item.id == btn.itemID then btn.count:SetText(item.charges and item.charges > 1 and item.charges or "") end
			end
			local ok, start, duration, enable = pcall(C_Container.GetItemCooldown, btn.itemID)
			if ok and start and not IsSecret(start) then CooldownFrame_Set(btn.cd, start, duration, enable) end
		end
	end
end

---------------------------------------------------------------------------
-- Ratón
---------------------------------------------------------------------------
local function Super() return C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID and C_SuperTrack.GetSuperTrackedQuestID() end

function QL:Quest(id)
	for _, g in ipairs(self.model.groups) do
		for _, quest in ipairs(g.list) do if quest.id == id then return quest end end
	end
end

function QL:Details(id)
	-- abrir el mapa desde un addon en combate es una acción bloqueada
	if InCombatLockdown() then return HUI:Print(L["En combate no se puede abrir el registro de misiones."]) end
	QuestMapFrame_OpenToQuestDetails(id)
end

-- Las que salen sin seguirlas no se pueden dejar de seguir, salvo las del mundo
local function CanUntrack(quest)
	if not quest then return false end
	if quest.extra then return quest.watched or false end
	return QuestUtil.CanRemoveQuestWatch()
end
local function Untrack(quest)
	if not CanUntrack(quest) then return end
	if quest.world then QuestUtil.UntrackWorldQuest(quest.id) else C_QuestLog.RemoveQuestWatch(quest.id) end
end

-- Lo que se puede hacer con una misión: { { texto, función }, ... }
function QL:Menu(id)
	local quest, out = self:Quest(id), {}
	local function Add(text, fn) out[#out + 1] = { text, fn } end
	if quest and quest.auto and quest.state == "ready" then Add(L["Completar misión"], function() ShowQuestComplete(id) end) end
	if not (quest and quest.task) then Add(L["Ver detalles"], function() QL:Details(id) end) end
	if Super() == id then Add(L["Quitar del mapa"], function() C_SuperTrack.SetSuperTrackedQuestID(0) end)
	elseif Super() then Add(L["Seguir en el mapa"], function() C_SuperTrack.SetSuperTrackedQuestID(id) end) end
	if IsInGroup() and not (quest and quest.task) and C_QuestLog.IsPushableQuest(id) then Add(L["Compartir con el grupo"], function() QuestUtil.ShareQuest(id) end) end
	if CanUntrack(quest) then Add(L["Dejar de seguir"], function() Untrack(quest) end) end
	return out
end

function QL:Click(id, button)
	local quest = self:Quest(id)
	if not quest or id < 0 then return end -- (negativas: las de muestra y la etapa)
	if ChatFrameUtil and ChatFrameUtil.TryInsertQuestLinkForQuestID and ChatFrameUtil.TryInsertQuestLinkForQuestID(id) then return end
	if button == "RightButton" then
		if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
		MenuUtil.CreateContextMenu(self.view, function(_, root)
			root:CreateTitle(quest.title)
			for _, e in ipairs(QL:Menu(id)) do root:CreateButton(e[1], e[2]) end
		end)
	elseif button == "LeftButton" then
		if IsModifiedClick("QUESTWATCHTOGGLE") then Untrack(quest)
		elseif self:Get("focus") == "NONE" then
			if not quest.task then self:Details(id) end
		else
			QC.TogglePin(self.F, id)
			self:Queue()
		end
	end
end

-- Ayuda de una fila, la destacada o la cabecera, hacia el centro de la pantalla
function QL:Tooltip(f)
	local quest, tip = f.quest, GameTooltip
	if not quest and f ~= self.view.head then return end
	self.tip = f
	tip:SetOwner(f, "ANCHOR_NONE")
	tip:ClearAllPoints()
	local l, _, w = HUI:ScreenRect(self.view)
	if l and l + w / 2 < UIParent:GetWidth() / 2 then tip:SetPoint("TOPLEFT", f, "TOPRIGHT", 8, 0)
	else tip:SetPoint("TOPRIGHT", f, "TOPLEFT", -8, 0) end
	if not quest then
		tip:SetText(HUI.char.quests.closed and L["Clic: desplegar la lista"] or L["Clic: plegar la lista"])
		return tip:Show()
	end
	if IsInGroup() and quest.id > 0 and tip.SetQuestPartyProgress then
		tip:SetQuestPartyProgress(quest.id)
	else
		tip:SetText(quest.title, 1, 1, 1)
		if quest.stage then tip:AddLine(quest.stage, 0.6, 0.6, 0.6) end
		if quest.state == "ready" then
			tip:AddLine(L["Lista para entregar"] .. (quest.place and " · " .. quest.place or ""), 0.44, 0.84, 0.58)
		else
			for _, o in ipairs(quest.objs) do
				local c = o.done and 0.55 or 0.85
				tip:AddDoubleLine(o.text, o.pct and ("%d%%"):format(o.pct) or o.need and ("%d/%d"):format(o.have or 0, o.need) or "", c, c, c, c, c, c)
			end
		end
	end
	if self:Get("focus") ~= "NONE" and not quest.scenario then
		tip:AddLine(self.F.saved.pin == quest.id and L["Clic: soltar · clic derecho: menú"] or L["Clic: fijar arriba · clic derecho: menú"], 0.6, 0.6, 0.6)
	end
	tip:Show()
end

function QL:Fold()
	local saved = HUI.char.quests
	saved.closed = not saved.closed or nil
	self:Refresh()
end

function QL:OpenPopup(p)
	if p.kind == "OFFER" then ShowQuestOffer(p.id) else ShowQuestComplete(p.id) end
	RemoveAutoQuestPopUp(p.id)
	self:Queue()
end

local ON = {
	click = function(id, button) QL:Click(id, button) end,
	enter = function(f) QL:Tooltip(f) end,
	leave = function(f) if GameTooltip:IsOwned(f) then GameTooltip:Hide() end end,
	fold = function() QL:Fold() end,
	popup = function(p) QL:OpenPopup(p) end,
}

---------------------------------------------------------------------------
-- Encendido (una vez por sesión)
---------------------------------------------------------------------------
local EVENTS = { "QUEST_LOG_UPDATE", "QUEST_WATCH_LIST_CHANGED", "QUEST_WATCH_UPDATE", "QUEST_ACCEPTED", "QUEST_REMOVED",
	"QUEST_TURNED_IN", "QUEST_POI_UPDATE", "ZONE_CHANGED", "ZONE_CHANGED_NEW_AREA", "PLAYER_LEVEL_UP", "PLAYER_ENTERING_WORLD",
	"PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "EDIT_MODE_LAYOUTS_UPDATED", "UI_SCALE_CHANGED",
	"QUEST_AUTOCOMPLETE", "PET_BATTLE_OPENING_START", "PET_BATTLE_CLOSE", "BAG_UPDATE_DELAYED",
	"BAG_UPDATE_COOLDOWN", "SCENARIO_UPDATE", "SCENARIO_CRITERIA_UPDATE", "SCENARIO_COMPLETED", "SCENARIO_CRITERIA_SHOW_STATE_UPDATE",
	"SCENARIO_BONUS_VISIBILITY_UPDATE", "SCENARIO_SPELL_UPDATE" }

-- Tidy: función que recoloca las secciones de Blizzard tras cada repintado
function QL:Enable(tidy)
	if self.view then return end
	self.Tidy = tidy
	-- la última que avanzó y la fijada, por personaje
	if type(HUI.char.quests) ~= "table" then HUI.char.quests = {} end
	self.F = QC.NewFocus(HUI.char.quests)
	self.combat = InCombatLockdown() and true or false
	self.get = function(key)
		local v = QL:Get(key)
		if key == "maxh" and QL.room then v = math.min(v, QL.room) end
		return v
	end

	local a = CreateFrame("Frame", "Enso_QuestAnchor", UIParent)
	self.anchor = a
	a:SetFrameStrata("LOW")
	a:SetSize(self:Get("width") * self:Get("scale"), 40)
	self.view = QW.New(a, HUI.look, "Enso_QuestList", ON)
	self.view:Hide()
	a.huiManualDrag = true -- el arrastre del juego puede dejarla sin anclaje
	HUI:MakeMovable(a, KEY, { "TOPRIGHT", "TOPRIGHT", -20, -260 }, { mouseOnlyUnlocked = true, label = L["OBJETIVOS"] })
	local stop = a:GetScript("OnDragStop") -- al soltarla, los botones y las demás secciones van detrás
	a:SetScript("OnDragStop", function(f) stop(f) QL:Queue() end)

	HUI:OnAnimChanged(function() QL:Queue() end)

	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, unpack(EVENTS))
	ev:SetScript("OnEvent", function(_, event)
		if event == "BAG_UPDATE_COOLDOWN" then return QL:PaintItems() end
		if event == "PLAYER_REGEN_DISABLED" then
			QL.combat = true
			if QL.sample then QL:SetSample(false) end
		elseif event == "PLAYER_REGEN_ENABLED" then
			QL.combat = false
		elseif event == "PLAYER_ENTERING_WORLD" then
			local _, kind = IsInInstance()
			QL:SetHidden("arena", kind == "arena")
		elseif event == "PET_BATTLE_OPENING_START" or event == "PET_BATTLE_CLOSE" then
			QL:SetHidden("petbattle", event == "PET_BATTLE_OPENING_START")
		end
		QL:Queue()
	end)
	self:Queue()
end

---------------------------------------------------------------------------
-- Lista larga de muestra, y comandos
---------------------------------------------------------------------------
-- onSample: la página de configuración, para marcar su botón
function QL:SetSample(on)
	self.sample = on and GetTime() + 180 or nil -- cuándo acaba la que tiene tiempo
	if self.onSample then self.onSample() end
	self:Queue()
end

HUI:RegisterCommand("objetivos", L["opciones de la lista de misiones"], function() HUI:ToggleConfig("OBJECTIVES") end)
HUI:RegisterTest("objetivos", function()
	if not QL.view then return HUI:Print(L["La lista de misiones de Enso está apagada: /enso objetivos"]) end
	QL:SetSample(not QL.sample)
end)
