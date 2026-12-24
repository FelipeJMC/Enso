-- Enso · LR-1 Tiradas de botín de grupo
--
--  ● LR-1 GROUP LOOT
--  [ico] Edge of the Vigil                                  BIND ON PICKUP
--        ▬▬▬▬▬▬▬░░░ (tiempo)     [NEED][GREED][DE][XMOG][PASS]
--
-- Sustituye a las ventanas de tirada de Blizzard (necesidad / codicia /
-- desencantar / transfiguración / pasar). Con el aspecto de toda la UI
-- (panel, botones en relieve). Ratón sobre el icono = tooltip; Mayús+clic =
-- enlazar en el chat. Ligado al recogerlo: el juego pide confirmación igual
-- que con la ventana de Blizzard.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local LR = HUI:NewModule("LootRoll")

local W, ROW_H, HEAD_H, PAD, GAP = 380, 46, 24, 8, 4
local ICON = 32
local IsSecret = issecretvalue or function() return false end

-- Tipos de tirada (RollOnLoot): orden de los botones de izquierda a derecha
local ROLLS = {
	{ key = "need",   type = 1, label = "NEED",  color = { 0.30, 0.75, 0.35, 1 }, tip = NEED or "Need" },
	{ key = "greed",  type = 2, label = "GREED", color = { 0.95, 0.75, 0.20, 1 }, tip = GREED or "Greed" },
	{ key = "de",     type = 3, label = "DE",    color = { 0.55, 0.45, 0.95, 1 }, tip = ROLL_DISENCHANT or "Disenchant" },
	{ key = "xmog",   type = 4, label = "XMOG",  color = { 0.85, 0.45, 0.85, 1 }, tip = TRANSMOGRIFICATION or "Transmog" },
	{ key = "pass",   type = 0, label = "PASS",  color = { 0.60, 0.60, 0.58, 1 }, tip = PASS or "Pass" },
}

---------------------------------------------------------------------------
-- Una fila por tirada
---------------------------------------------------------------------------
local function Key(parent, def)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(def.key == "de" and 30 or (def.key == "xmog" and 42 or 44), 18)
	HUI:CreateBackground(b, C.bgHi)
	HUI:CreateBorder(b)
	b.text = HUI:CreateText(b, 8, def.color, true)
	b.text:SetPoint("CENTER", 0, 0)
	b.text:SetText(def.label)
	b.def = def
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(def.tip, 1, 1, 1)
		if self.reason then GameTooltip:AddLine(self.reason, 1, 0.3, 0.3, true) end
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", GameTooltip_Hide)
	b:SetScript("OnClick", function(self)
		local row = self:GetParent()
		if row.rollID and self:IsEnabled() then RollOnLoot(row.rollID, def.type) end
	end)
	return b
end

local function CreateRow(parent)
	local r = CreateFrame("Frame", nil, parent)
	r:SetSize(W - PAD * 2, ROW_H - GAP)
	HUI:CreateBackground(r, C.bgHi)
	HUI:CreateBorder(r)

	-- Icono (tooltip / enlazar)
	local ib = CreateFrame("Button", nil, r)
	ib:SetSize(ICON, ICON)
	ib:SetPoint("LEFT", 4, 0)
	r.iconBtn = ib
	r.icon = ib:CreateTexture(nil, "ARTWORK")
	r.icon:SetAllPoints()
	r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	r.count = HUI:CreateText(ib, 9, C.text, true)
	r.count:SetPoint("BOTTOMRIGHT", -2, 2)
	ib:SetScript("OnEnter", function(self)
		if not r.rollID then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetLootRollItem(r.rollID)
		GameTooltip:Show()
	end)
	ib:SetScript("OnLeave", GameTooltip_Hide)
	ib:SetScript("OnClick", function()
		if r.rollID and IsModifiedClick() then HandleModifiedItemClick(GetLootRollItemLink(r.rollID)) end
	end)

	-- Botones a la derecha (de derecha a izquierda: PASS ... NEED)
	r.keys = {}
	local prev
	for i = #ROLLS, 1, -1 do
		local k = Key(r, ROLLS[i])
		if prev then k:SetPoint("RIGHT", prev, "LEFT", -3, 0) else k:SetPoint("BOTTOMRIGHT", -6, 5) end
		r.keys[ROLLS[i].key] = k
		prev = k
	end

	r.bop = HUI:CreateText(r, 7, C.accent, true)
	r.bop:SetPoint("TOPRIGHT", -8, -7)
	r.name = HUI:CreateText(r, 10, C.text, true)
	r.name:SetPoint("TOPLEFT", ib, "TOPRIGHT", 8, -2)
	r.name:SetPoint("RIGHT", r.bop, "LEFT", -6, 0)
	r.name:SetJustifyH("LEFT")
	r.name:SetWordWrap(false)

	-- Tiempo restante (entre el icono y los botones)
	local t = CreateFrame("StatusBar", nil, r)
	t:SetPoint("BOTTOMLEFT", ib, "BOTTOMRIGHT", 8, 3)
	t:SetPoint("RIGHT", prev, "LEFT", -8, 0)
	t:SetHeight(4)
	HUI:UseBarTex(t)
	t:SetStatusBarColor(unpack(C.accent))
	local tbg = t:CreateTexture(nil, "BACKGROUND")
	tbg:SetAllPoints()
	tbg:SetColorTexture(0, 0, 0, 0.5)
	r.timer = t
	r:SetScript("OnUpdate", function(self, dt)
		self.tick = (self.tick or 0) + dt
		if self.tick < 0.1 or not self.rollID then return end
		self.tick = 0
		local left = GetLootRollTimeLeft(self.rollID) or 0
		if self.duration and self.duration > 0 then
			self.timer:SetValue(math.max(0, math.min(1, left / self.duration)))
		end
	end)
	r.timer:SetMinMaxValues(0, 1)
	return r
end

---------------------------------------------------------------------------
-- Ventana (soporte movible; crece con las tiradas abiertas)
---------------------------------------------------------------------------
function LR:Build()
	local f = HUI:CreatePanel("Enso_LootRoll", UIParent, { code = "LR-1", title = "Group Loot", width = W, height = HEAD_H + ROW_H + PAD })
	f:SetFrameStrata("HIGH")
	f:Hide()
	self.frame = f
	self.rows, self.active = {}, {}
	HUI:MakeMovable(f, "lootroll", { "TOP", "TOP", 0, -220 }, { label = "LR-1  ·  GROUP LOOT" })
	HUI:FadeOnShow(f)
end

local function Info(rollID)
	-- Retail: ... canDisenchant, reasonNeed, reasonGreed, reasonDisenchant, deSkillRequired, canTransmog
	return GetLootRollItemInfo(rollID)
end

local REASONS = {
	[1] = "LOOT_ROLL_INELIGIBLE_REASON1", [2] = "LOOT_ROLL_INELIGIBLE_REASON2", [3] = "LOOT_ROLL_INELIGIBLE_REASON3",
	[4] = "LOOT_ROLL_INELIGIBLE_REASON4", [5] = "LOOT_ROLL_INELIGIBLE_REASON5",
}
local function ReasonText(r)
	local key = r and REASONS[r]
	return key and _G[key] or nil
end

local function SetKey(k, can, reason)
	k:SetEnabled(can and true or false)
	k:SetAlpha(can and 1 or 0.35)
	k.reason = (not can) and ReasonText(reason) or nil
end

function LR:Fill(r, rollID, duration)
	local tex, name, count, quality, bop, canNeed, canGreed, canDE, rNeed, rGreed, rDE, _, canXmog = Info(rollID)
	r.rollID, r.duration = rollID, (duration and duration > 0) and duration or (GetLootRollTimeLeft(rollID) or 1)
	r.icon:SetTexture(tex)
	r.count:SetText((count and count > 1) and count or "")
	r.name:SetText(name or "")
	local col = quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
	if col then r.name:SetTextColor(col.r, col.g, col.b) else r.name:SetTextColor(unpack(C.text)) end
	r.bop:SetText(bop and (ITEM_BIND_ON_PICKUP or "BoP"):upper() or "")
	if col then
		for _, line in ipairs(r.huiBorder or {}) do line:SetVertexColor(col.r, col.g, col.b, 1) end
	end
	SetKey(r.keys.need, canNeed, rNeed)
	SetKey(r.keys.greed, canGreed, rGreed)
	SetKey(r.keys.de, canDE, rDE)
	local xm = not HUI.IS_FOREVER and canXmog ~= nil
	r.keys.xmog:SetShown(xm)
	r.keys.xmog:SetWidth(xm and 42 or 0.1) -- oculto: no deja hueco
	SetKey(r.keys.xmog, canXmog, nil)
	SetKey(r.keys.pass, true)
	r.timer:SetValue(1)
end

function LR:Layout()
	local n = 0
	for _, rollID in ipairs(self.active) do
		local r = self.rowsByID[rollID]
		if r then
			n = n + 1
			r:ClearAllPoints()
			r:SetPoint("TOPLEFT", self.frame, "TOPLEFT", PAD, -(HEAD_H + (n - 1) * ROW_H))
			r:Show()
		end
	end
	self.frame:SetHeight(HEAD_H + math.max(1, n) * ROW_H + PAD - GAP)
	if n > 0 then self.frame:Show() elseif HUI.db.locked then self.frame:Hide() end
end

function LR:Start(rollID, duration)
	if self.rowsByID[rollID] then return end
	local r
	for _, row in ipairs(self.rows) do
		if not row.rollID then r = row break end
	end
	if not r then
		r = CreateRow(self.frame)
		self.rows[#self.rows + 1] = r
	end
	self.rowsByID[rollID] = r
	table.insert(self.active, rollID)
	self:Fill(r, rollID, duration)
	self:Layout()
	HUI:Sound("open")
end

function LR:Stop(rollID)
	local r = self.rowsByID[rollID]
	if not r then return end
	self.rowsByID[rollID] = nil
	r.rollID = nil
	r:Hide()
	for i, id in ipairs(self.active) do
		if id == rollID then table.remove(self.active, i) break end
	end
	if GameTooltip:IsOwned(r.iconBtn) then GameTooltip:Hide() end
	self:Layout()
end

function LR:StopAll()
	for _, id in ipairs({ unpack(self.active) }) do self:Stop(id) end
end

-- Ventanas de Blizzard: fuera. UIParent (o el marco que sea en cada
-- cliente) abre una GroupLootFrameN por tirada; esos marcos pueden crearse
-- tarde (addon de Blizzard cargado al vuelo), así que se repasa al cargar
-- addons, al entrar al mundo y en cada tirada. A cada ventana se le engancha
-- OnShow → Hide. Solo marcos de Blizzard con nombre conocido (los addons
-- de botín de otros, p. ej. de banda, siguen recibiendo el evento). El
-- contenedor no se oculta: también lleva la tirada de bonificación.
local function KillLootFrame(g)
	if not g or g.huiMuted then return end
	g.huiMuted = true
	pcall(g.UnregisterAllEvents, g)
	g:Hide()
	g:HookScript("OnShow", function(self) self:Hide() end)
end
local function IsBlizzLootOwner(fr)
	if fr == UIParent or fr == GroupLootContainer then return true end
	local ok, name = pcall(fr.GetName, fr)
	return ok and type(name) == "string" and (name:find("^GroupLoot") ~= nil)
end
local function MuteBlizzard()
	if UIParent then
		UIParent:UnregisterEvent("START_LOOT_ROLL")
		UIParent:UnregisterEvent("CANCEL_LOOT_ROLL")
	end
	if GetFramesRegisteredForEvent then
		for _, e in ipairs({ "START_LOOT_ROLL", "CANCEL_LOOT_ROLL" }) do
			for _, fr in ipairs({ GetFramesRegisteredForEvent(e) }) do
				if fr ~= LR.ev and IsBlizzLootOwner(fr) then pcall(fr.UnregisterEvent, fr, e) end
			end
		end
	end
	for i = 1, math.max(NUM_GROUP_LOOT_FRAMES or 4, 4) do KillLootFrame(_G["GroupLootFrame" .. i]) end
	-- Por si el juego las abre por otro camino
	if GroupLootFrame_OpenNewFrame and not LR.hookedOpen then
		LR.hookedOpen = true
		hooksecurefunc("GroupLootFrame_OpenNewFrame", function()
			for i = 1, math.max(NUM_GROUP_LOOT_FRAMES or 4, 4) do KillLootFrame(_G["GroupLootFrame" .. i]) end
		end)
	end
end

function LR:Enable()
	self.rowsByID = {}
	self:Build()
	MuteBlizzard()

	local ev = CreateFrame("Frame")
	self.ev = ev
	HUI:SafeRegister(ev, "START_LOOT_ROLL", "CANCEL_LOOT_ROLL", "CANCEL_ALL_LOOT_ROLLS", "PLAYER_ENTERING_WORLD",
		"ADDON_LOADED")
	ev:SetScript("OnEvent", function(_, event, rollID, duration)
		if event == "ADDON_LOADED" then return MuteBlizzard() end
		if event == "START_LOOT_ROLL" or event == "PLAYER_ENTERING_WORLD" then MuteBlizzard() end
		if event == "START_LOOT_ROLL" then
			if rollID and not IsSecret(rollID) then LR:Start(rollID, duration) end
		elseif event == "CANCEL_LOOT_ROLL" then
			LR:Stop(rollID)
		elseif event == "CANCEL_ALL_LOOT_ROLLS" then
			LR:StopAll()
		elseif event == "PLAYER_ENTERING_WORLD" then
			-- Recargar en medio de una tirada: las que siguen abiertas
			if GetActiveLootRollIDs then
				for _, id in ipairs(GetActiveLootRollIDs() or {}) do LR:Start(id) end
			end
		end
	end)

	HUI:RegisterTest("lootroll", function() LR:Preview() end)
end

-- Vista previa (/enso test lootroll): dos tiradas de muestra sin acción
function LR:Preview()
	if self.previewRows then
		for _, r in ipairs(self.previewRows) do r:Hide() end
		self.previewRows = nil
		self:Layout()
		return
	end
	self.previewRows = {}
	local demo = {
		{ 135349, "Edge of the Vigil", 4, true },
		{ 132608, "Linen Cloth", 1, false },
	}
	for i, d in ipairs(demo) do
		local r = CreateRow(self.frame)
		r:SetPoint("TOPLEFT", self.frame, "TOPLEFT", PAD, -(HEAD_H + (i - 1) * ROW_H))
		r.icon:SetTexture(d[1])
		r.name:SetText(d[2])
		local col = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[d[3]]
		if col then
			r.name:SetTextColor(col.r, col.g, col.b)
		end
		r.bop:SetText(d[4] and (ITEM_BIND_ON_PICKUP or "BoP"):upper() or "")
		r.timer:SetValue(0.65 - i * 0.2)
		r.keys.xmog:SetShown(not HUI.IS_FOREVER)
		r.keys.xmog:SetWidth(HUI.IS_FOREVER and 0.1 or 42)
		SetKey(r.keys.de, i == 1, 1)
		self.previewRows[i] = r
		r:Show()
	end
	self.frame:SetHeight(HEAD_H + #demo * ROW_H + PAD - GAP)
	self.frame:Show()
end

-- En modo desbloqueado se muestra vacía para poder colocarla
function LR:OnLockChanged(locked)
	if not self.frame then return end
	if not locked then self.frame:Show() else self:Layout() end
end
