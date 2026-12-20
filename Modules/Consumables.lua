-- HardwareUI · CN-1 Consumibles
--
--  ● CN-1 CONSUMABLES
--  [poción][frasco][comida][venda][runa] ...
--      12     3      20     8     1
--
-- Recorre tus bolsas y crea un botón por cada consumible (pociones, elixires,
-- frascos, comida y bebida, vendas, runas...) con la cantidad total. Los
-- objetos de misión no cuentan. Se
-- actualiza solo al recoger, comprar o gastar objetos.
--
-- Clic = usar · Alt + clic derecho = ocultar ese objeto (la lista se guarda por
-- personaje; /hui consumibles reset la vacía).
-- Piedras de afilar, aceites y venenos (HUB-1 > CONSUMABLES > APLICAR): al
-- arma al momento (clic = mano principal, clic derecho = secundaria) o abrir
-- CP-1 con las piezas válidas marcadas.
--
-- Son botones SEGUROS (uso de objetos): la lista solo se reorganiza fuera de
-- combate; en combate se actualizan cantidades y cooldowns.
--
-- Disposición como las barras EX (HUB-1 > CONSUMABLES): cuántos botones,
-- líneas, horizontal o vertical, invertir, tamaño, espacio, cabecera, fondo,
-- cantidades y cuándo se ve.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local CN = HUI:NewModule("Consumables")

local MAX, PAD, HEAD = 24, 6, 22
local CONSUMABLE = Enum.ItemClass and Enum.ItemClass.Consumable or 0
local TRADEGOODS = Enum.ItemClass and Enum.ItemClass.Tradegoods or 7

-- Orden por tipo (subclase de consumible)
local ORDER = { [1] = 1, [3] = 2, [2] = 3, [5] = 4, [7] = 5, [9] = 6, [8] = 7 } -- poción, frasco, elixir, comida, venda, vantus, otros

---------------------------------------------------------------------------
-- Buscar consumibles en las bolsas
---------------------------------------------------------------------------
-- Objetos de misión: muchos son "consumibles" usables (sobre todo en Forever)
-- pero no pintan nada en CN-1. Se descartan si:
--   · el juego los marca como objeto de misión o que inicia una misión
--   · se ligan "de misión" (bindType 4)
local BIND_QUEST = (Enum.ItemBind and Enum.ItemBind.Quest) or 4

local function IsQuestItem(bag, slot, id)
	if C_Container.GetContainerItemQuestInfo then
		local ok, q = pcall(C_Container.GetContainerItemQuestInfo, bag, slot)
		if ok and type(q) == "table" and (q.isQuestItem or q.questID) then return true end
	end
	local bindType = select(14, C_Item.GetItemInfo(id))
	return bindType == BIND_QUEST
end

function CN:Scan()
	local found, list = {}, {}
	local ignore = HUI.char.consumableIgnore or {}
	local lastBag = (NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4) + 1
	for bag = 0, lastBag do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			local id = info and info.itemID
			if id and not found[id] and not ignore[id] then
				local _, _, _, _, icon, classID, subClassID = C_Item.GetItemInfoInstant(id)
				local ok = classID == CONSUMABLE and C_Item.IsUsableItem and select(1, C_Item.IsUsableItem(id)) ~= nil
				-- En Forever (contenido clásico) las piedras de afilar, contrapesos y
				-- aceites son «Objetos comerciables»: entran si se aplican a una pieza
				if not ok and classID == TRADEGOODS then
					local CP = HUI.Character
					ok = CP and CP.ApplyKind and CP:ApplyKind(id) ~= nil
				end
				if ok and not IsQuestItem(bag, slot, id) then
					found[id] = true
					list[#list + 1] = { id = id, icon = icon, order = classID == CONSUMABLE and ORDER[subClassID] or 8 }
				end
			end
		end
	end
	table.sort(list, function(a, b)
		if a.order ~= b.order then return a.order < b.order end
		return a.id < b.id
	end)
	return list
end

---------------------------------------------------------------------------
-- Botones
---------------------------------------------------------------------------
-- Ajustes (HUB-1 > CONSUMABLES)
local DEFAULTS = {
	buttons = 16, lines = 1, orient = "H", reverse = false, size = 30, gap = 4,
	header = true, bg = true, counts = true, vis = "ALWAYS",
	apply = "DIRECT", -- piedras/aceites/venenos: DIRECT al arma · PANEL abre CP-1 · OFF normal
}

function CN:Cfg()
	HUI.db.consumables = HUI.db.consumables or {}
	local cfg = HUI.db.consumables
	for k, v in pairs(DEFAULTS) do if cfg[k] == nil then cfg[k] = v end end
	return cfg
end

local VIS = {
	ALWAYS = "[petbattle] hide; show",
	COMBAT = "[petbattle] hide; [combat] show; hide",
	NOCOMBAT = "[petbattle] hide; [combat] hide; show",
}

local function CreateButton(parent, i)
	local b = CreateFrame("Button", "HardwareUI_Consumable" .. i, parent, "SecureActionButtonTemplate")
	b:SetSize(30, 30)
	b:RegisterForClicks("AnyUp")
	b:SetAttribute("useOnKeyDown", false)
	HUI:CreateBackground(b, C.bgHi)
	HUI:CreateBorder(b)
	if HUI.isMinimal then -- MINIMAL: ranura oscura sin marco, como las barras
		if b.huiBg then b.huiBg:SetVertexColor(0, 0, 0, 0.35) end
		for _, t in ipairs(b.huiBorder or {}) do t:SetAlpha(0) end
	end
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetPoint("TOPLEFT", 1, -1)
	b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
	b.cd:SetAllPoints(b.icon)
	b.cd:SetSwipeTexture(M.white)
	b.cd:SetSwipeColor(0, 0, 0, 0.6)
	b.cd:SetDrawEdge(false)
	b.count = b:CreateFontString(nil, "OVERLAY")
	b.count:SetFont(M.fontBold, HUI:FS(11), "OUTLINE")
	b.count:SetPoint("BOTTOMRIGHT", 1, 1)
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(C.ink[1], C.ink[2], C.ink[3], 0.14)

	b:SetScript("OnEnter", function(self)
		if not self.itemID then return end
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetItemByID(self.itemID)
		if self.applyMode == "DIRECT" then
			GameTooltip:AddLine(L["Clic: aplicar a la mano principal · clic derecho: a la secundaria"], 0.4, 0.85, 0.48)
		elseif self.applyMode == "PANEL" then
			GameTooltip:AddLine(L["Clic: usar y elegir la pieza en CP-1"], 0.4, 0.85, 0.48)
		end
		GameTooltip:AddLine(L["Alt + clic derecho: ocultar de CN-1"], 0.6, 0.6, 0.6)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", GameTooltip_Hide)
	-- Alt + clic derecho = ignorar (no es una acción segura: type1 solo usa con clic izquierdo)
	b:HookScript("OnMouseUp", function(self, button)
		if button == "RightButton" and IsAltKeyDown() and self.itemID then
			HUI.char.consumableIgnore = HUI.char.consumableIgnore or {}
			HUI.char.consumableIgnore[self.itemID] = true
			HUI:Print(L["Ocultado de CN-1. /hui consumibles reset para volver a mostrar todo."])
			CN:Rebuild()
		end
	end)
	-- Objetos que se aplican a una pieza: recordar cuál es (para el resalte
	-- de CP-1) y, en modo PANEL, abrir CP-1 en el equipo
	b:HookScript("PostClick", function(self, button)
		if not self.itemID or IsAltKeyDown() then return end
		local CP = HUI.Character
		if not (CP and CP.NoteUsed) then return end
		-- Respaldo de DIRECTO: si tras el clic el juego sigue esperando la pieza
		-- (el macro no llegó o el objeto aún no se reconocía como «de arma»),
		-- se aplica aquí a la mano principal (clic) o secundaria (clic derecho)
		if CN:Cfg().apply == "DIRECT" and SpellIsTargeting and SpellIsTargeting()
			and not InCombatLockdown() and CP.ApplyKind and CP:ApplyKind(self.itemID) == "weapon" then
			CP:NoteUsed(self.itemID)
			PickupInventoryItem(button == "RightButton" and 17 or 16)
			if self.applyMode ~= "DIRECT" then CN:Rebuild() end
			return
		end
		if self.applyMode == "PANEL" and button == "LeftButton" then
			CP:OpenForApply(self.itemID)
		elseif self.applyMode then
			CP:NoteUsed(self.itemID)
		end
	end)
	b:Hide()
	return b
end

-- Qué hace el clic. Piedras de afilar, aceites y venenos (ARMA):
--   DIRECT → macro «/use objeto» + «/use 16» (clic) o «/use 17» (clic derecho):
--            se aplica al momento, sin elegir la pieza
--   PANEL  → se usa normal y se abre CP-1 con las piezas válidas marcadas
-- Kits de armadura (varias piezas posibles): siempre como PANEL salvo OFF.
function CN:SetUse(b, id, mode)
	local CP = HUI.Character
	local kind = (mode ~= "OFF") and CP and CP.ApplyKind and CP:ApplyKind(id)
	b:SetAttribute("type1", nil)
	b:SetAttribute("type2", nil)
	b:SetAttribute("macrotext1", nil)
	b:SetAttribute("macrotext2", nil)
	b:SetAttribute("alt-type2", nil)
	b:SetAttribute("alt-macrotext2", nil)
	b.applyMode = nil
	if kind == "weapon" and mode == "DIRECT" then
		local use = "/use item:" .. id .. "\n"
		b:SetAttribute("type1", "macro")
		b:SetAttribute("macrotext1", use .. "/use 16")
		b:SetAttribute("type2", "macro")
		b:SetAttribute("macrotext2", use .. "/use 17")
		-- Alt + clic derecho = ocultar (no aplicar)
		b:SetAttribute("alt-type2", "macro")
		b:SetAttribute("alt-macrotext2", "")
		b.applyMode = "DIRECT"
	else
		b:SetAttribute("type1", "item")
		b:SetAttribute("item", "item:" .. id)
		if kind then b.applyMode = "PANEL" end
	end
end

-- Reorganiza la lista (solo fuera de combate)
function CN:Rebuild()
	if InCombatLockdown() then self.pending = true return end
	self.pending = false
	local cfg = self:Cfg()
	local list = self:Scan()
	local limit = math.max(1, math.min(MAX, cfg.buttons or 16))
	local shown = math.min(#list, limit)
	for i, b in ipairs(self.buttons) do
		local e = list[i]
		if e and i <= limit then
			b.itemID = e.id
			self:SetUse(b, e.id, cfg.apply)
			b.icon:SetTexture(e.icon)
			b:Show()
		else
			b.itemID, b.applyMode = nil, nil
			b:SetAttribute("type1", nil)
			b:SetAttribute("type2", nil)
			b:Hide()
		end
	end
	self:Layout(shown)
	self.empty:SetShown(shown == 0)
	self:UpdateCounts()
end

-- Rejilla como las barras EX: LÍNEAS = filas en horizontal, columnas en vertical
function CN:Layout(n)
	local cfg, p = self:Cfg(), self.panel
	local size, gap = cfg.size or 30, cfg.gap or 4
	local slots = math.max(1, n)
	local lines = math.max(1, math.min(slots, cfg.lines or 1))
	local per = math.ceil(slots / lines)
	local vertical = cfg.orient == "V"
	local cols, rows = vertical and lines or per, vertical and per or lines
	local top = cfg.header and HEAD or PAD
	local gridW = PAD * 2 + cols * (size + gap) - gap
	local w = gridW
	-- Cabecera completa si cabe; si el panel es angosto, solo el código
	local hd = self.head.header
	if cfg.header and hd then
		local full = HUI:HeaderWidth(self.head)
		local short = math.ceil(8 + 5 + 6 + hd.code:GetStringWidth() + 16)
		local compact = gridW + 40 < full
		hd.title:SetShown(not compact)
		if hd.sep then hd.sep:SetShown(not compact) end
		w = math.max(gridW, compact and short or full)
	end
	if n == 0 then w = math.max(w, self.empty:GetStringWidth() + PAD * 2 + 4) end
	local x0 = PAD + math.floor((w - gridW) / 2)
	for i, b in ipairs(self.buttons) do
		if i <= n then
			local k = cfg.reverse and (n - i) or (i - 1)
			local c, r
			if vertical then c, r = math.floor(k / per), k % per else c, r = k % per, math.floor(k / per) end
			b:SetSize(size, size)
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", p, "TOPLEFT", x0 + c * (size + gap), -(top + r * (size + gap)))
			b.count:SetFont(M.fontBold, HUI:FS(math.max(8, math.floor(size * 0.36 + 0.5))), "OUTLINE")
		end
	end
	p:SetSize(w, top + rows * (size + gap) - gap + PAD)
	self.chrome:SetShown(cfg.bg)
	self.head:SetShown(cfg.header)
	local vis = VIS[cfg.vis] or VIS.ALWAYS
	if self.vis ~= vis then self.vis = vis RegisterStateDriver(p, "visibility", vis) end
end

-- Desde HUB-1: aplicar al momento (fuera de combate)
function CN:Apply()
	if InCombatLockdown() then self.pending = true return end
	self:Rebuild()
end

-- Cantidades y cooldowns (se puede en combate)
function CN:UpdateCounts()
	for _, b in ipairs(self.buttons) do
		if b.itemID then
			local n = C_Item.GetItemCount(b.itemID) or 0
			b.count:SetText((n > 1 and self:Cfg().counts) and n or "")
			b.icon:SetDesaturated(n == 0)
			local ok, start, duration, enable = pcall(C_Container.GetItemCooldown, b.itemID)
			if ok and start then CooldownFrame_Set(b.cd, start, duration, enable) end
		end
	end
end

function CN:Enable()
	-- Fondo y cabecera en marcos propios (se apagan por separado, como EX)
	local p = CreateFrame("Frame", "HardwareUI_Consumables", UIParent)
	p:SetSize(160, 60)
	p:SetFrameStrata("LOW")
	HUI:RegisterSection(p, "CN-1", "Consumables")
	local chrome = CreateFrame("Frame", nil, p)
	chrome:SetAllPoints()
	chrome:SetFrameLevel(p:GetFrameLevel())
	HUI:CreateBackground(chrome)
	HUI:CreateBorder(chrome)
	local head = CreateFrame("Frame", nil, p)
	head:SetAllPoints()
	HUI:CreateHeader(head, "CN-1", "Consumables")
	self.panel, self.chrome, self.head = p, chrome, head
	self.empty = HUI:CreateText(p, 8, C.dim)
	self.empty:SetPoint("BOTTOMLEFT", PAD + 2, PAD + 2)
	self.empty:SetText(L["SIN CONSUMIBLES EN LAS BOLSAS"])

	self.buttons = {}
	for i = 1, MAX do
		local b = CreateButton(p, i)
		b:SetFrameLevel(p:GetFrameLevel() + 4)
		self.buttons[i] = b
	end

	HUI:MakeMovable(p, "consumables", { "BOTTOMLEFT", "BOTTOMLEFT", 20, 330 }, { label = "CN-1  ·  CONSUMABLES" })
	-- MINIMAL: sin fondo; la etiqueta (glifo + nombre) sí queda a la vista
	if HUI.isMinimal then chrome:SetAlpha(0) end

	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "BAG_UPDATE_DELAYED", "PLAYER_REGEN_ENABLED", "BAG_UPDATE_COOLDOWN",
		"GET_ITEM_INFO_RECEIVED", "PLAYER_ENTERING_WORLD", "QUEST_ACCEPTED", "QUEST_REMOVED")
	ev:SetScript("OnEvent", function(_, event)
		if event == "BAG_UPDATE_COOLDOWN" then
			CN:UpdateCounts()
		elseif event == "PLAYER_REGEN_ENABLED" then
			if CN.pending then CN:Rebuild() end
		elseif event ~= "BAG_UPDATE_DELAYED" and event ~= "PLAYER_ENTERING_WORLD" then
			-- La info de algún objeto llegó tarde o cambió una misión (un objeto
			-- puede dejar de ser "de misión"): reorganizar con calma
			if not CN.queued then
				CN.queued = true
				C_Timer.After(1, function() CN.queued = false CN:Rebuild() end)
			end
		else
			CN:UpdateCounts()
			CN:Rebuild()
			-- el texto de «Uso:» (piedras, aceites...) puede llegar tarde
			if event == "PLAYER_ENTERING_WORLD" then C_Timer.After(4, function() CN:Rebuild() end) end
		end
	end)

	HUI:RegisterCommand("consumibles", L["consumibles: 'reset' vuelve a mostrar los ocultados"], function(arg)
		if arg == "reset" then
			HUI.char.consumableIgnore = {}
			CN:Rebuild()
			HUI:Print(L["CN-1: se muestran todos los consumibles."])
		end
	end)
	self:Rebuild()
end
