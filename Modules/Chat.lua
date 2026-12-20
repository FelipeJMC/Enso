-- HardwareUI · CH-1 Comm
-- Skin del chat + pestañas por defecto + avisos en pestañas.
--
-- El panel NO mueve el chat: se ancla alrededor de ChatFrame1. La posición
-- se sigue ajustando con Blizzard (Edit Mode / arrastrar) y el panel lo
-- acompaña. ANCHO, ALTO y ESCALA se pueden fijar en HUB-1 > CHAT (si no,
-- manda Blizzard).
--
-- Sobre todo cambiamos el aspecto (texturas, fuentes, anclajes). Los
-- mensajes solo se tocan para convertir URLs en enlaces y marcar tu nombre
-- en hermandad; susurro y hermandad se leen para sus avisos (al final).

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local Chat = HUI:NewModule("Chat")

local PAD     = 6   -- margen interior
local TOP     = 50  -- espacio sobre el chat: cabecera (fila propia) + pestañas
local EDIT_H  = 22  -- alto de la caja de texto
local RIGHT   = 10  -- hueco a la derecha para la barra de scroll
local KEY     = 22  -- tamaño de los botones laterales
local SIDE_W  = KEY + 4

local skinned = setmetatable({}, { __mode = "k" })

-- Columna izquierda (de arriba a abajo)
local SIDE_BUTTONS = {
	{ "ChatFrameChannelButton", "hash" },
	{ "ChatFrameMenuButton",    "ellipsis" },
}

---------------------------------------------------------------------------
-- Pestañas por defecto
---------------------------------------------------------------------------
local TABS = {
	{ name = "Party",   groups = { "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING",
	                               "INSTANCE_CHAT", "INSTANCE_CHAT_LEADER" } },
	{ name = "Whisper", groups = { "WHISPER", "BN_WHISPER" } },
	{ name = "Guild",   groups = { "GUILD", "OFFICER", "GUILD_ACHIEVEMENT" } },
	{ name = "Loot",    groups = { "LOOT", "MONEY", "CURRENCY", "SKILL", "TRADESKILLS" } },
}

-- Importancia de cada grupo para el LED de aviso
--   3 = rojo (susurros) · 2 = ámbar (grupo, banda, hermandad) · 1 = verde (botín)
local ALERT_LEVEL = {
	WHISPER = 3, BN_WHISPER = 3,
	PARTY = 2, PARTY_LEADER = 2, RAID = 2, RAID_LEADER = 2, RAID_WARNING = 2,
	INSTANCE_CHAT = 2, INSTANCE_CHAT_LEADER = 2, GUILD = 2, OFFICER = 2,
	LOOT = 1, MONEY = 1, CURRENCY = 1, SKILL = 1, TRADESKILLS = 1,
}
local LEVEL_STATE = { "on", "warn", "alert" }

---------------------------------------------------------------------------
-- Compatibilidad: funciones de chat de Blizzard (globales o métodos)
---------------------------------------------------------------------------
local function Call(globalName, method, cf, ...)
	local fn = _G[globalName]
	if fn then return fn(cf, ...) end
	if cf[method] then return cf[method](cf, ...) end
end

local function AddGroup(cf, g)    Call("ChatFrame_AddMessageGroup", "AddMessageGroup", cf, g) end
local function RemoveGroup(cf, g) Call("ChatFrame_RemoveMessageGroup", "RemoveMessageGroup", cf, g) end
local function RemoveAllGroups(cf) Call("ChatFrame_RemoveAllMessageGroups", "RemoveAllMessageGroups", cf) end

local function FindWindow(name)
	for i = 1, (NUM_CHAT_WINDOWS or 10) do
		local n, _, _, _, _, _, shown, _, docked = GetChatWindowInfo(i)
		if n == name and (shown or docked) then return _G["ChatFrame" .. i] end
	end
end

local function TabOf(cf)
	return cf and _G[cf:GetName() .. "Tab"]
end

local function SelectedFrame()
	if GENERAL_CHAT_DOCK and FCFDock_GetSelectedWindow then
		return FCFDock_GetSelectedWindow(GENERAL_CHAT_DOCK)
	end
	return ChatFrame1
end

---------------------------------------------------------------------------
-- Botones con icono
---------------------------------------------------------------------------
local function SkinIconButton(btn, iconName, iconSize)
	if not btn or skinned[btn] then return end
	skinned[btn] = true
	HUI:StripTextures(btn)

	local holder = CreateFrame("Frame", nil, btn)
	holder:SetAllPoints()
	holder:SetFrameLevel(btn:GetFrameLevel() + 1)
	HUI:CreateBackground(holder, C.bgHi)
	HUI:CreateBorder(holder)
	if HUI.isMinimal then -- MINIMAL: solo el icono
		if holder.huiBg then holder.huiBg:SetAlpha(0) end
		for _, t in ipairs(holder.huiBorder or {}) do t:SetAlpha(0) end
	end

	local icon = HUI:CreateIcon(holder, iconName, iconSize or 12, C.dim, "OVERLAY")
	icon:SetPoint("CENTER")
	btn:HookScript("OnEnter", function() icon:SetVertexColor(unpack(C.text)) end)
	btn:HookScript("OnLeave", function() icon:SetVertexColor(unpack(C.dim)) end)
	btn:HookScript("OnMouseDown", function() icon:SetPoint("CENTER", 0, -1) end)
	btn:HookScript("OnMouseUp", function() icon:SetPoint("CENTER", 0, 0) end)
end

---------------------------------------------------------------------------
-- Pestañas
---------------------------------------------------------------------------
local function SkinTab(tab)
	if not tab or skinned[tab] then return end
	skinned[tab] = true
	HUI:StripTextures(tab)

	local text = tab.Text or _G[(tab:GetName() or "") .. "Text"]
	if text then HUI:SetFont(text, 10, true) end
	tab.huiText = text

	-- Línea roja bajo la pestaña activa
	local line = tab:CreateTexture(nil, "OVERLAY")
	line:SetTexture(M.white)
	line:SetVertexColor(unpack(C.accent))
	line:SetHeight(2)
	line:SetPoint("BOTTOMLEFT", 8, 4)
	line:SetPoint("BOTTOMRIGHT", -8, 4)
	line:Hide()
	tab.huiLine = line

	-- LED de aviso que parpadea a la izquierda del nombre
	local led = HUI:CreateLED(tab, 5)
	if text then led:SetPoint("RIGHT", text, "LEFT", -4, 0) else led:SetPoint("LEFT", 4, 0) end
	led:Hide()
	local pulse = led:CreateAnimationGroup()
	local a = pulse:CreateAnimation("Alpha")
	a:SetFromAlpha(1)
	a:SetToAlpha(0.15)
	a:SetDuration(0.55)
	pulse:SetLooping("BOUNCE")
	tab.huiLED, tab.huiPulse = led, pulse
	Chat:SkinTabBig(tab)
end

local function ColorTab(tab, selected)
	if not tab or not tab.huiLine then return end
	tab.huiLine:SetShown(selected and true or false)
	if tab.huiText then
		local col = (selected or tab.huiLevel) and C.text or C.dim
		-- susurro / hermandad sin leer: el nombre en el color del canal
		if tab.huiBig and not selected then col = Chat.KIND_COLOR[tab.huiBig] end
		tab.huiText:SetTextColor(col[1], col[2], col[3], 1)
	end
end

function Chat:SetAlert(cf, level)
	local tab = TabOf(cf)
	if not tab or not tab.huiLED then return end
	if level then
		tab.huiLevel = math.max(tab.huiLevel or 0, level)
		tab.huiLED:SetState(LEVEL_STATE[tab.huiLevel])
		tab.huiLED:Show()
		tab.huiPulse:Play()
	else
		tab.huiLevel = nil
		tab.huiPulse:Stop()
		tab.huiLED:Hide()
		Chat:ClearBig(tab)
	end
	ColorTab(tab, cf == SelectedFrame())
end

---------------------------------------------------------------------------
-- Aviso GRANDE en la pestaña (solo susurro y hermandad, 2026-12-12): la
-- pestaña entera se pinta del color del canal, con contador de mensajes
-- sin leer; late 3 veces al llegar uno y luego se queda quieta encendida.
--   TÁCTICO  relleno + franja arriba + contador cuadrado
--   ALEGRE   relleno redondeado + burbuja con el número en la esquina
--   ESTELAR  relleno y filete de esquinas cortadas + contador ámbar
---------------------------------------------------------------------------
Chat.KIND_COLOR = { W = { 0.96, 0.45, 0.90 }, G = { 0.30, 0.90, 0.40 } }

function Chat:SkinTabBig(tab)
	if tab.huiBigF then return end
	-- relleno y filete en la propia pestaña (su arte ya está quitado), así
	-- no quedan por debajo del panel
	local f = tab
	local fill = f:CreateTexture(nil, "BACKGROUND", nil, 1)
	fill:SetPoint("TOPLEFT", 3, -3)
	fill:SetPoint("BOTTOMRIGHT", -3, 3)
	fill:Hide()
	local edge
	if HUI.isAlegre then
		HUI:Slice(fill, "round_s_fill.tga", 8)
	elseif HUI.isEstelar then
		HUI:Slice(fill, "cham_s_fill.tga", 8)
		edge = f:CreateTexture(nil, "BORDER")
		edge:SetAllPoints(fill)
		HUI:Slice(edge, "cham_s_edge.tga", 8)
	else
		fill:SetTexture(M.white)
		edge = f:CreateTexture(nil, "BORDER") -- franja arriba
		edge:SetTexture(M.white)
		edge:SetPoint("TOPLEFT", fill)
		edge:SetPoint("TOPRIGHT", fill)
		edge:SetHeight(2)
	end
	if edge then edge:Hide() end
	-- contador (por encima del texto de la pestaña)
	local b = CreateFrame("Frame", nil, tab)
	b:SetFrameLevel(tab:GetFrameLevel() + 4)
	b:SetSize(14, 14)
	b:SetPoint("CENTER", tab, "TOPRIGHT", -5, -5)
	b:Hide()
	local bg = b:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	local num = HUI:CreateText(b, 8, { 1, 1, 1, 1 }, true)
	num:SetPoint("CENTER", 0, 0)
	if HUI.isAlegre then
		bg:SetTexture(M.path .. [[Textures\port_circle.tga]])
		b:SetSize(15, 15)
	elseif HUI.isEstelar then
		HUI:Slice(bg, "cham_s_fill.tga", 4)
		bg:SetVertexColor(0.024, 0.063, 0.11, 0.95)
		num:SetTextColor(C.accent[1], C.accent[2], C.accent[3], 1)
	else
		bg:SetTexture(M.white)
	end
	-- 3 latidos al llegar un mensaje (toda la pestaña)
	local ag = tab:CreateAnimationGroup()
	for i = 1, 6 do
		local a = ag:CreateAnimation("Alpha")
		a:SetOrder(i)
		a:SetDuration(0.22)
		if i % 2 == 1 then a:SetFromAlpha(1) a:SetToAlpha(0.25) else a:SetFromAlpha(0.25) a:SetToAlpha(1) end
	end
	tab.huiBigF, tab.huiBigFill, tab.huiBigEdge, tab.huiBadge, tab.huiBadgeBG, tab.huiBadgeNum, tab.huiBigAnim =
		true, fill, edge, b, bg, num, ag
	-- Blizzard atenúa las pestañas no elegidas sin el ratón encima: con
	-- aviso grande se queda entera
	hooksecurefunc(tab, "SetAlpha", function(t, a)
		if t.huiBig and a < 1 then t:SetAlpha(1) end
	end)
end

function Chat:SetBig(cf, kind)
	local tab = TabOf(cf)
	if not tab or not tab.huiBigF then return end
	-- susurro manda sobre hermandad (el color se queda en rosa)
	if tab.huiBig ~= "W" then tab.huiBig = kind end
	tab.huiCount = (tab.huiCount or 0) + 1
	local col = self.KIND_COLOR[tab.huiBig]
	tab.huiBigFill:SetVertexColor(col[1], col[2], col[3], HUI.isEstelar and 0.20 or 0.24)
	if tab.huiBigEdge then tab.huiBigEdge:SetVertexColor(col[1], col[2], col[3], 1) end
	if not HUI.isEstelar then tab.huiBadgeBG:SetVertexColor(col[1], col[2], col[3], 1) end
	if not HUI.isEstelar then
		-- número oscuro sobre el verde / rosa claro
		tab.huiBadgeNum:SetTextColor(0.06, 0.06, 0.08, 1)
	end
	tab.huiBadgeNum:SetText(tab.huiCount > 99 and "99" or tab.huiCount)
	local w = math.max(14, math.ceil(tab.huiBadgeNum:GetStringWidth()) + 7)
	tab.huiBadge:SetWidth(HUI.isAlegre and math.max(15, w) or w)
	tab.huiBigFill:Show()
	if tab.huiBigEdge then tab.huiBigEdge:Show() end
	tab.huiBadge:Show()
	tab:SetAlpha(1)
	tab.huiBigAnim:Stop()
	tab.huiBigAnim:Play()
	ColorTab(tab, cf == SelectedFrame())
end

function Chat:ClearBig(tab)
	if not tab or not tab.huiBigF then return end
	tab.huiBig, tab.huiCount = nil, nil
	tab.huiBigAnim:Stop()
	tab.huiBigFill:Hide()
	if tab.huiBigEdge then tab.huiBigEdge:Hide() end
	tab.huiBadge:Hide()
end

function Chat:RefreshTabs()
	local sel = SelectedFrame()
	for cf in pairs(self.frames) do
		if cf == sel then self:SetAlert(cf, nil) end
		ColorTab(TabOf(cf), cf == sel)
	end
end

-- ¿Esta ventana muestra este evento? (según sus grupos de mensajes)
local function FrameShowsEvent(cf, event)
	if not cf.messageTypeList or not ChatTypeGroup then return false end
	for _, group in pairs(cf.messageTypeList) do
		local events = ChatTypeGroup[group]
		if events then
			for _, ev in pairs(events) do
				if ev == event then return true end
			end
		end
	end
	return false
end

function Chat:SetupAlerts()
	if not ChatTypeGroup then return end
	self.eventLevel = {}
	local f = CreateFrame("Frame")
	for group, level in pairs(ALERT_LEVEL) do
		for _, ev in pairs(ChatTypeGroup[group] or {}) do
			-- Ignora tus propios mensajes enviados (WHISPER_INFORM, etc.)
			if not ev:find("_INFORM$") then
				self.eventLevel[ev] = math.max(self.eventLevel[ev] or 0, level)
				HUI:SafeRegister(f, ev)
			end
		end
	end
	f:SetScript("OnEvent", function(_, event)
		local level = Chat.eventLevel[event]
		for cf in pairs(Chat.frames) do
			-- Solo pestañas acopladas que no estás viendo
			if cf ~= ChatFrame2 and (cf == ChatFrame1 or cf.isDocked)
				and not cf:IsVisible() and FrameShowsEvent(cf, event) then
				Chat:SetAlert(cf, level)
			end
		end
	end)
end

---------------------------------------------------------------------------
-- Caja de texto
---------------------------------------------------------------------------
function Chat:AnchorEditBox(eb, cf)
	self.busy = true
	eb:ClearAllPoints()
	if cf == ChatFrame1 or cf.isDocked then
		eb:SetPoint("TOPLEFT", self.slot, "TOPLEFT", 12, 0)
		eb:SetPoint("BOTTOMRIGHT", self.slot, "BOTTOMRIGHT", 0, 0)
	else
		eb:SetPoint("TOPLEFT", cf, "BOTTOMLEFT", 0, -6)
		eb:SetPoint("TOPRIGHT", cf, "BOTTOMRIGHT", 0, -6)
		eb:SetHeight(EDIT_H)
	end
	self.busy = false
end

-- Historial persistente del chat (últimas 50 líneas, por personaje)
local HISTORY_MAX = 50

function Chat:SaveHistory(text)
	if self.restoring or type(text) ~= "string" or text == "" then return end
	local h = HUI.char.chatHistory or {}
	HUI.char.chatHistory = h
	if h[#h] == text then return end -- no repetir la última
	table.insert(h, text)
	while #h > HISTORY_MAX do table.remove(h, 1) end
end

function Chat:RestoreHistory(eb)
	local h = HUI.char.chatHistory
	if not h or not eb.AddHistoryLine then return end
	self.restoring = true
	for _, line in ipairs(h) do eb:AddHistoryLine(line) end
	self.restoring = false
end

function Chat:SkinEditBox(eb, cf)
	if not eb or skinned[eb] then return end
	skinned[eb] = true
	HUI:StripTextures(eb)

	eb:SetFont(M.font, HUI:FS(12), "")
	local header = eb.header or _G[(eb:GetName() or "") .. "Header"]
	if header then HUI:SetFont(header, 12, true) end

	-- Historial: flecha arriba/abajo SIN Alt, y guardado por personaje
	-- (sobrevive a /reload y a reiniciar el juego)
	-- Navegación PROPIA con ↑/↓ sobre nuestra lista guardada; el historial
	-- nativo se vacía para que no compitan (la plantilla de Blizzard trae
	-- ignoreArrows="true" y en Midnight no respondía).
	if eb.SetAltArrowKeyMode then eb:SetAltArrowKeyMode(false) end
	if eb.ClearHistory then eb:ClearHistory() end
	if eb.AddHistoryLine then
		hooksecurefunc(eb, "AddHistoryLine", function(self, text)
			Chat:SaveHistory(text)
			self.huiHistIndex = nil
			if self.ClearHistory then self:ClearHistory() end
		end)
	end
	eb:HookScript("OnArrowPressed", function(self, key)
		if key ~= "UP" and key ~= "DOWN" then return end
		if AutoCompleteBox and AutoCompleteBox:IsShown() then return end -- lista de nombres
		local h = HUI.char.chatHistory
		if not h or #h == 0 then return end
		local i = self.huiHistIndex or (#h + 1)
		i = (key == "UP") and math.max(1, i - 1) or math.min(#h + 1, i + 1)
		self.huiHistIndex = i
		local text = h[i] or ""
		self:SetText(text)
		self:SetCursorPosition(#text)
	end)
	eb:HookScript("OnEditFocusGained", function(self)
		self.huiHistIndex = nil
		if self.SetAltArrowKeyMode then self:SetAltArrowKeyMode(false) end
	end)

	self:AnchorEditBox(eb, cf)
	if eb:GetFrameStrata() == self.slot:GetFrameStrata() and eb:GetFrameLevel() <= self.slot:GetFrameLevel() then
		eb:SetFrameLevel(self.slot:GetFrameLevel() + 2)
	end
	hooksecurefunc(eb, "SetPoint", function()
		if not Chat.busy then Chat:AnchorEditBox(eb, cf) end
	end)

	eb:HookScript("OnShow", function() Chat:UpdateSlot() end)
	eb:HookScript("OnHide", function() Chat:UpdateSlot() end)
	eb:HookScript("OnEditFocusGained", function() Chat:UpdateSlot() end)
	eb:HookScript("OnEditFocusLost", function() Chat:UpdateSlot() end)
end

function Chat:UpdateSlot()
	local shown, typing = false, false
	for cf in pairs(self.frames) do
		local eb = cf.editBox or _G[cf:GetName() .. "EditBox"]
		if eb and eb:IsShown() and (cf == ChatFrame1 or cf.isDocked) then
			shown = true
			if eb:HasFocus() then typing = true end
		end
	end
	self.placeholder:SetShown(not shown)
	self.slot.led:SetState(typing and "on" or "off")
end

---------------------------------------------------------------------------
-- Ventanas de chat
---------------------------------------------------------------------------
function Chat:SkinFrame(cf)
	if not cf or skinned[cf] then return end
	skinned[cf] = true
	self.frames[cf] = true
	local name = cf:GetName()

	if type(CHAT_FRAME_TEXTURES) == "table" then
		for _, suffix in ipairs(CHAT_FRAME_TEXTURES) do
			local t = _G[name .. suffix]
			if t and t.IsObjectType and t:IsObjectType("Texture") then HUI:KillTexture(t) end
		end
	end
	HUI:StripTextures(cf)
	if cf.buttonFrame then HUI:StripTextures(cf.buttonFrame) end

	cf.huiOrigFont = { cf:GetFont() }
	cf.huiOrigShadow = { cf:GetShadowColor() }
	self:ApplyFont(cf)

	SkinTab(TabOf(cf))
	self:SkinEditBox(cf.editBox or _G[name .. "EditBox"], cf)
	if cf.ScrollToBottomButton then SkinIconButton(cf.ScrollToBottomButton, "chevrons_down", 11) end
	self:SkinScrollBar(cf.ScrollBar)

	-- Al mostrar una ventana (cambiar a su pestaña) se apaga su aviso
	cf:HookScript("OnShow", function() Chat:SetAlert(cf, nil) end)
end

-- Fuente de los mensajes (HUB-1 > GENERAL > CHAT: FUENTE), en vivo:
-- la nuestra o la original de Blizzard (con cirílico/asiático)
function Chat:ApplyFont(cf)
	local orig = cf.huiOrigFont
	if not orig then return end
	local _, size = cf:GetFont()
	if HUI.db.chat.font then
		cf:SetFont(M.font, size or 13, "")
		cf:SetShadowColor(0, 0, 0, 0.8)
		cf:SetShadowOffset(1, -1)
	elseif orig[1] then
		cf:SetFont(orig[1], size or orig[2] or 13, orig[3] or "")
		local sh = cf.huiOrigShadow or {}
		cf:SetShadowColor(sh[1] or 0, sh[2] or 0, sh[3] or 0, sh[4] or 1)
	end
end

function Chat:ApplyFonts()
	for cf in pairs(self.frames or {}) do self:ApplyFont(cf) end
end

function Chat:SkinAll()
	if type(CHAT_FRAMES) == "table" then
		for _, name in ipairs(CHAT_FRAMES) do self:SkinFrame(_G[name]) end
	end
	for i = 1, (NUM_CHAT_WINDOWS or 10) do self:SkinFrame(_G["ChatFrame" .. i]) end
	self:UpdateSlot()
	self:RefreshTabs()
end

---------------------------------------------------------------------------
-- Columna lateral: # y ⋯ viven en nuestro panel para que no desaparezcan
-- al cambiar de pestaña (antes eran hijos de la ventana General).
---------------------------------------------------------------------------
-- Barra de scroll fina: sin flechas, carril tenue y "pulgar" de 3 px
function Chat:SkinScrollBar(sb)
	if not sb or skinned[sb] then return end
	skinned[sb] = true
	for _, key in ipairs({ "Back", "Forward" }) do
		local arrow = sb[key]
		if arrow then
			HUI:StripTextures(arrow)
			arrow:SetAlpha(0)
			arrow:EnableMouse(false)
		end
	end
	local track = sb.Track
	if not track then return end
	HUI:StripTextures(track)
	local rail = track:CreateTexture(nil, "BACKGROUND")
	rail:SetPoint("TOP", 0, -2)
	rail:SetPoint("BOTTOM", 0, 2)
	HUI:Px(rail, true, 1)
	rail:SetTexture(M.white)
	rail:SetVertexColor(1, 1, 1, 0.10)
	local thumb = track.Thumb
	if thumb then
		HUI:StripTextures(thumb)
		local t = thumb:CreateTexture(nil, "OVERLAY")
		t:SetPoint("TOP", 0, -1)
		t:SetPoint("BOTTOM", 0, 1)
		t:SetWidth(3)
		t:SetTexture(M.white)
		t:SetVertexColor(0.6, 0.6, 0.58, 0.8)
		thumb:HookScript("OnEnter", function() t:SetVertexColor(unpack(C.accent)) end)
		thumb:HookScript("OnLeave", function() t:SetVertexColor(0.6, 0.6, 0.58, 0.8) end)
	end
end

---------------------------------------------------------------------------
-- Copiar el chat: ventana con el texto de la pestaña actual, seleccionable
---------------------------------------------------------------------------
local IsSecretValue = issecretvalue or function() return false end

local function CleanLine(t)
	t = t:gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|K.-|k", "<BNet>")
	t = t:gsub("|H.-|h(.-)|h", "%1")
	t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:]*:", ""):gsub("|r", "")
	return t
end

function Chat:BuildCopyWindow()
	local f = HUI:CreatePanel("HardwareUI_ChatCopy", UIParent, { code = "CP-1", title = "Copy", width = 560, height = 360 })
	f:SetFrameStrata("DIALOG")
	f:SetPoint("CENTER")
	f:EnableMouse(true)
	f:SetMovable(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	f:SetClampedToScreen(true)
	f:Hide()
	tinsert(UISpecialFrames, "HardwareUI_ChatCopy")

	local hint = HUI:CreateText(f, 8, C.dim)
	hint:SetPoint("TOPRIGHT", -30, -8)
	hint:SetText(L["CTRL+A SELECCIONA TODO · CTRL+C COPIA"])

	local close = CreateFrame("Button", nil, f)
	close:SetSize(18, 18)
	close:SetPoint("TOPRIGHT", -5, -4)
	HUI:CreateBackground(close, C.bgHi)
	HUI:CreateBorder(close)
	local x = HUI:CreateText(close, 10, C.text, true)
	x:SetPoint("CENTER")
	x:SetText("×")
	close:SetScript("OnClick", function() f:Hide() end)

	local inset = CreateFrame("Frame", nil, f)
	inset:SetPoint("TOPLEFT", 8, -28)
	inset:SetPoint("BOTTOMRIGHT", -8, 8)
	HUI:CreateBackground(inset, C.screen)
	HUI:CreateBorder(inset)

	local ok, sf = pcall(CreateFrame, "ScrollFrame", nil, inset, "ScrollFrameTemplate")
	if not ok then sf = CreateFrame("ScrollFrame", nil, inset, "UIPanelScrollFrameTemplate") end
	sf:SetPoint("TOPLEFT", 6, -6)
	sf:SetPoint("BOTTOMRIGHT", -18, 6)
	if sf.ScrollBar then self:SkinScrollBar(sf.ScrollBar) end

	local eb = CreateFrame("EditBox", nil, sf)
	eb:SetMultiLine(true)
	eb:SetAutoFocus(false)
	eb:SetMaxLetters(0)
	eb:SetFont(M.font, HUI:FS(12), "")
	eb:SetTextColor(0.93, 0.93, 0.92)
	eb:SetWidth(510)
	eb:SetScript("OnEscapePressed", function() f:Hide() end)
	sf:SetScrollChild(eb)
	sf:SetScript("OnSizeChanged", function(_, w) eb:SetWidth(w - 4) end)
	f.edit, f.scroll = eb, sf
	self.copyFrame = f
end

function Chat:ShowCopy()
	if not self.copyFrame then self:BuildCopyWindow() end
	local cf = SelectedFrame() or ChatFrame1
	local lines, skipped = {}, 0
	for i = 1, (cf.GetNumMessages and cf:GetNumMessages() or 0) do
		local text = cf:GetMessageInfo(i)
		if text == nil then
			-- nada
		elseif IsSecretValue(text) then
			skipped = skipped + 1
		else
			lines[#lines + 1] = CleanLine(text)
		end
	end
	if skipped > 0 then
		lines[#lines + 1] = string.format(L["(%d mensajes protegidos por el juego no se pueden copiar)"], skipped)
	end
	local f = self.copyFrame
	f.edit:SetText(table.concat(lines, "\n"))
	f:Show()
	HUI:Sound("open")
	f.edit:SetFocus()
	f.edit:HighlightText()
	C_Timer.After(0, function()
		local sb = f.scroll
		if sb.GetVerticalScrollRange then sb:SetVerticalScroll(sb:GetVerticalScrollRange()) end
	end)
end

function Chat:LayoutSide()
	self.busy = true
	local y = -TOP
	for _, b in ipairs(self.side) do
		b:ClearAllPoints()
		b:SetSize(KEY, KEY)
		b:SetPoint("TOPLEFT", self.panel, "TOPLEFT", PAD, y)
		y = y - (KEY + 3)
	end
	self.busy = false
end

function Chat:AdoptSideButtons()
	self.side = {}
	for _, def in ipairs(SIDE_BUTTONS) do
		local b = _G[def[1]]
		if b then
			SkinIconButton(b, def[2])
			b:SetParent(self.panel)
			-- Por encima del chat para que nada le robe los clics
			b:SetFrameStrata(ChatFrame1:GetFrameStrata())
			b:SetFrameLevel(ChatFrame1:GetFrameLevel() + 5)
			hooksecurefunc(b, "SetParent", function(btn, parent)
				if parent ~= Chat.panel and not Chat.busy then
					Chat.busy = true
					btn:SetParent(Chat.panel)
					Chat.busy = false
					Chat:LayoutSide()
				end
			end)
			hooksecurefunc(b, "SetPoint", function()
				if not Chat.busy then Chat:LayoutSide() end
			end)
			table.insert(self.side, b)
		end
	end
	-- Botón propio: copiar el chat
	local copy = CreateFrame("Button", "HardwareUI_ChatCopyButton", self.panel)
	copy:SetFrameStrata(ChatFrame1:GetFrameStrata())
	copy:SetFrameLevel(ChatFrame1:GetFrameLevel() + 5)
	copy:SetScript("OnClick", function() HUI:Sound("click") Chat:ShowCopy() end)
	copy:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(L["Copiar el chat"], 1, 1, 1)
		GameTooltip:AddLine(L["Abre el texto de la pestaña actual para seleccionarlo"], 0.6, 0.6, 0.6)
		GameTooltip:Show()
	end)
	copy:SetScript("OnLeave", GameTooltip_Hide)
	SkinIconButton(copy, "copy", 11) -- después de SetScript (sus HookScript no se pierden)
	table.insert(self.side, copy)
	self:LayoutSide()
end

---------------------------------------------------------------------------
-- Panel
---------------------------------------------------------------------------
function Chat:LayoutPanel()
	local cf = ChatFrame1
	self.panel:ClearAllPoints()
	self.panel:SetPoint("TOPLEFT", cf, "TOPLEFT", -(SIDE_W + PAD), TOP)
	self.panel:SetPoint("BOTTOMRIGHT", cf, "BOTTOMRIGHT", RIGHT, -(EDIT_H + PAD * 2 + 2))

	self.slot:ClearAllPoints()
	self.slot:SetPoint("BOTTOMLEFT", self.panel, "BOTTOMLEFT", SIDE_W + PAD, PAD)
	self.slot:SetPoint("BOTTOMRIGHT", self.panel, "BOTTOMRIGHT", -PAD, PAD)
	self.slot:SetHeight(EDIT_H)
end

---------------------------------------------------------------------------
-- Tamaño y escala (HUB-1 > CHAT > TAMAÑO): db.chat.width / height / scale.
-- nil = lo que tenga Blizzard. La escala se aplica igual a todas las piezas
-- (ventanas, pestañas, caja de texto y CH-1) para que sigan encajadas; el
-- chat crece desde su esquina de anclaje (sus anclajes no se tocan, así
-- Blizzard los guarda igual que siempre).
---------------------------------------------------------------------------
Chat.W_MIN, Chat.W_MAX = 240, 1000
Chat.H_MIN, Chat.H_MAX = 90, 700
Chat.S_MIN, Chat.S_MAX = 0.6, 1.6

function Chat:ScaledParts()
	local list = { self.panel, GeneralDockManager }
	for i = 1, (NUM_CHAT_WINDOWS or 10) do
		list[#list + 1] = _G["ChatFrame" .. i]
		list[#list + 1] = _G["ChatFrame" .. i .. "Tab"]
	end
	return list
end

function Chat:ApplySize()
	local cfg = HUI.db.chat
	if InCombatLockdown() then
		if not self.sizeWait then
			self.sizeWait = CreateFrame("Frame")
			self.sizeWait:SetScript("OnEvent", function(f)
				f:UnregisterAllEvents()
				Chat:ApplySize()
			end)
		end
		self.sizeWait:RegisterEvent("PLAYER_REGEN_ENABLED")
		return
	end
	local s = cfg.scale
	if s or self.scaled then
		local parts, set = self:ScaledParts(), {}
		for _, f in pairs(parts) do if f then set[f] = true end end
		-- Una pieza dentro de otra que ya se escala (pestañas acopladas en la
		-- barra de pestañas, botones adoptados por CH-1) hereda: escala 1
		local function Inside(f)
			local p, n = f:GetParent(), 0
			while p and n < 10 do
				if set[p] then return true end
				p, n = p:GetParent(), n + 1
			end
		end
		for f in pairs(set) do
			if f.SetScale then pcall(f.SetScale, f, (s and not Inside(f)) and s or 1) end
		end
		self.scaled = s ~= nil
	end
	local cf = ChatFrame1
	if cfg.width or cfg.height then
		cf:SetSize(cfg.width or cf:GetWidth(), cfg.height or cf:GetHeight())
	end
	self:ApplyPos()
end

-- Posición propia (modo MOVE): db.chat.pos = { x, y } = esquina inferior
-- izquierda de ChatFrame1 en sus propias coordenadas. nil = la de Blizzard.
function Chat:ApplyPos()
	local pos = HUI.db.chat.pos
	if not pos or InCombatLockdown() then return end
	local cf = ChatFrame1
	cf:ClearAllPoints()
	cf:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", pos[1], pos[2])
end

function Chat:SavePos()
	local cf = ChatFrame1
	local x, y = cf:GetLeft(), cf:GetBottom()
	if not x or not y then return end
	HUI.db.chat.pos = { math.floor(x + 0.5), math.floor(y + 0.5) }
	self:ApplyPos()
end

-- Volver a lo de Blizzard (el tamaño anterior vuelve al recargar)
function Chat:ResetSize()
	local cfg = HUI.db.chat
	cfg.width, cfg.height, cfg.scale, cfg.pos = nil, nil, nil, nil
	self:ApplySize()
end

---------------------------------------------------------------------------
-- Modo MOVE: capa sobre CH-1 como la de los demás paneles (Core.lua
-- MakeMovable), pero propia: CH-1 cuelga de ChatFrame1, así que lo que se
-- arrastra es la ventana de Blizzard y el panel la sigue.
--   arrastrar = mover · rueda = escala · clic derecho = HUB-1 > CHAT
---------------------------------------------------------------------------
function Chat:CreateMover()
	local ovf = CreateFrame("Button", nil, self.panel)
	ovf:SetAllPoints()
	ovf:SetFrameStrata("HIGH") -- por encima de las ventanas y pestañas del chat
	ovf:RegisterForDrag("LeftButton")
	ovf:RegisterForClicks("RightButtonUp")
	ovf:SetScript("OnDragStart", function()
		if InCombatLockdown() or HUI.db.locked then return end
		ChatFrame1:SetMovable(true)
		ChatFrame1:StartMoving()
		Chat.moving = true
	end)
	ovf:SetScript("OnDragStop", function()
		if not Chat.moving then return end
		Chat.moving = nil
		ChatFrame1:StopMovingOrSizing()
		Chat:SavePos()
	end)
	ovf:SetScript("OnClick", function(_, button)
		if button == "RightButton" and HUI.OpenSettingsFor then HUI:OpenSettingsFor(Chat.panel) end
	end)
	ovf:EnableMouseWheel(true)
	ovf:SetScript("OnMouseWheel", function(_, delta)
		if InCombatLockdown() then return end
		local cfg = HUI.db.chat
		local s = math.floor(((cfg.scale or 1) + delta * 0.05) * 100 + 0.5) / 100
		cfg.scale = math.max(Chat.S_MIN, math.min(Chat.S_MAX, s))
		Chat:ApplySize()
		if HUI.modules.Config and HUI.modules.Config.chatSizers then
			for _, sl in ipairs(HUI.modules.Config.chatSizers) do sl:Refresh() end
		end
	end)

	local ov = ovf:CreateTexture(nil, "OVERLAY", nil, 7)
	ov:SetAllPoints()
	ov:SetTexture(M.white)
	ov:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.22)
	local label = HUI:CreateText(ovf, 10, C.text, true)
	label:SetPoint("CENTER")
	label:SetText(HUI:ShowCode("CH-1"))

	ovf:SetShown(not HUI.db.locked)
	self.mover = ovf
end

function Chat:OnLockChanged(locked)
	if self.mover then self.mover:SetShown(not locked) end
	if locked and self.moving then
		self.moving = nil
		ChatFrame1:StopMovingOrSizing()
		self:SavePos()
	end
end

---------------------------------------------------------------------------
-- Avisos de Blizzard junto al chat (amigo de Battle.net conectado,
-- invitaciones, grupo rápido...): van en ChatAlertFrame, que Blizzard ancla
-- a los botones del chat original, tapados por CH-1, y el aviso tiene estrato
-- LOW. Aquí van justo encima del panel y por delante del resto.
---------------------------------------------------------------------------
function Chat:AnchorAlerts()
	local caf = ChatAlertFrame
	if not caf or not self.panel then return end
	local function Place()
		if Chat.placingAlerts then return end
		Chat.placingAlerts = true
		caf:ClearAllPoints()
		caf:SetPoint("BOTTOMLEFT", Chat.panel, "TOPLEFT", 0, 6)
		Chat.placingAlerts = false
	end
	Place()
	hooksecurefunc(caf, "SetPoint", Place)
	if BNToastFrame then BNToastFrame:SetFrameStrata("DIALOG") end
end

---------------------------------------------------------------------------
-- Creación de pestañas (una vez por personaje, con confirmación)
---------------------------------------------------------------------------
-- Acopla al panel las ventanas de nuestras pestañas que estén sueltas (p. ej.
-- una "Loot" flotante que ya existía): sin acoplar, sus mensajes quedan
-- flotando sin fondo encima del chat.
function Chat:DockOurTabs()
	if InCombatLockdown() or not FCF_DockFrame then return end
	for _, def in ipairs(TABS) do
		local cf = FindWindow(def.name)
		if cf and cf ~= ChatFrame1 and not cf.isDocked then
			pcall(FCF_DockFrame, cf, nil, false)
			self:SkinFrame(cf)
		end
	end
	if FCF_SelectDockFrame then pcall(FCF_SelectDockFrame, ChatFrame1) end
end

function Chat:SetupTabs()
	for _, def in ipairs(TABS) do
		local cf = FindWindow(def.name)
		if not cf and FCF_OpenNewWindow then
			cf = FCF_OpenNewWindow(def.name, true) or FindWindow(def.name)
		end
		if cf then
			if not cf.isDocked and FCF_DockFrame then pcall(FCF_DockFrame, cf, nil, false) end
			RemoveAllGroups(cf)
			for _, g in ipairs(def.groups) do AddGroup(cf, g) end
			-- Que estos mensajes ya no salgan también en General
			for _, g in ipairs(def.groups) do RemoveGroup(ChatFrame1, g) end
		else
			HUI:Print(L["No se pudo crear la pestaña "] .. def.name .. L[" (¿límite de ventanas de chat?)."])
		end
	end
	if FCF_SelectDockFrame then FCF_SelectDockFrame(ChatFrame1) end
	self:SkinAll()
	HUI.char.chatTabsDone = true
	HUI:Print(L["Pestañas de chat creadas: Party, Whisper, Guild y Loot."])
end

---------------------------------------------------------------------------
-- Editor de pestañas (HUB-1 > CHAT)
---------------------------------------------------------------------------
-- Categorías que se pueden marcar en una pestaña (grupos de mensajes de Blizzard)
Chat.CATEGORIES = {
	{ key = "SAY",     label = L["DECIR / GRITAR"], groups = { "SAY", "YELL", "EMOTE" } },
	{ key = "PARTY",   label = L["GRUPO"], groups = { "PARTY", "PARTY_LEADER" } },
	{ key = "RAID",    label = L["BANDA"], groups = { "RAID", "RAID_LEADER", "RAID_WARNING" } },
	{ key = "INST",    label = L["INSTANCIA"], groups = { "INSTANCE_CHAT", "INSTANCE_CHAT_LEADER" } },
	{ key = "GUILD",   label = L["HERMANDAD"], groups = { "GUILD", "OFFICER", "GUILD_ACHIEVEMENT" } },
	{ key = "WHISPER", label = L["SUSURROS"], groups = { "WHISPER", "BN_WHISPER" } },
	{ key = "LOOT",    label = L["BOTÍN"], groups = { "LOOT" } },
	{ key = "MONEY",   label = L["DINERO"], groups = { "MONEY", "CURRENCY" } },
	{ key = "SKILL",   label = L["PROFESIONES"], groups = { "SKILL", "TRADESKILLS" } },
	{ key = "XP",      label = L["EXPERIENCIA"], groups = { "COMBAT_XP_GAIN", "COMBAT_FACTION_CHANGE", "COMBAT_HONOR_GAIN" } },
	{ key = "NPC",     label = L["PNJ"], groups = { "MONSTER_SAY", "MONSTER_YELL", "MONSTER_EMOTE", "MONSTER_WHISPER", "RAID_BOSS_EMOTE" } },
	{ key = "SYSTEM",  label = L["SISTEMA"], groups = { "SYSTEM" } },
	{ key = "ACHIEV",  label = L["LOGROS"], groups = { "ACHIEVEMENT" } },
}

local function AddChannel(cf, ch)    Call("ChatFrame_AddChannel", "AddChannel", cf, ch) end
local function RemoveChannel(cf, ch) Call("ChatFrame_RemoveChannel", "RemoveChannel", cf, ch) end

-- Ventanas de chat que existen (las 10 de Blizzard que estén visibles o acopladas)
function Chat:Windows()
	local out = {}
	for i = 1, (NUM_CHAT_WINDOWS or 10) do
		local name, _, _, _, _, _, shown, _, docked = GetChatWindowInfo(i)
		local cf = _G["ChatFrame" .. i]
		if cf and name and name ~= "" and (shown or docked or i == 1) then
			out[#out + 1] = { index = i, cf = cf, name = name, fixed = (i <= 2) }
		end
	end
	return out
end

-- Canales a los que estás unido (General, Comercio, BuscarGrupo…)
function Chat:JoinedChannels()
	local out, list = {}, { GetChannelList() }
	for i = 1, #list, 3 do
		local name = list[i + 1]
		if type(name) == "string" and name ~= "" then out[#out + 1] = name end
	end
	return out
end

-- Qué tiene ahora una ventana: categorías marcadas y canales
function Chat:Contents(cf)
	local cats, chans = {}, {}
	local have = {}
	for _, g in ipairs(cf.messageTypeList or {}) do have[g] = true end
	for _, c in ipairs(self.CATEGORIES) do
		for _, g in ipairs(c.groups) do if have[g] then cats[c.key] = true break end end
	end
	for _, ch in ipairs(cf.channelList or {}) do chans[ch] = true end
	return cats, chans
end

-- Pone en la ventana exactamente esas categorías y canales
function Chat:ApplyContents(cf, cats, chans, fromGeneral)
	RemoveAllGroups(cf)
	local old = {}
	for _, ch in ipairs(cf.channelList or {}) do old[#old + 1] = ch end
	for _, ch in ipairs(old) do RemoveChannel(cf, ch) end
	for _, c in ipairs(self.CATEGORIES) do
		if cats[c.key] then
			for _, g in ipairs(c.groups) do
				AddGroup(cf, g)
				if fromGeneral and cf ~= ChatFrame1 then RemoveGroup(ChatFrame1, g) end
			end
		end
	end
	for ch in pairs(chans) do
		AddChannel(cf, ch)
		if fromGeneral and cf ~= ChatFrame1 then RemoveChannel(ChatFrame1, ch) end
	end
end

-- Crea (o reutiliza si ya existe con ese nombre) una pestaña acoplada
function Chat:CreateTab(name, cats, chans, fromGeneral)
	if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
	name = strtrim(name or "")
	if name == "" then return HUI:Print(L["CH-1: ponle un nombre a la pestaña."]) end
	local cf = FindWindow(name)
	if not cf and FCF_OpenNewWindow then cf = FCF_OpenNewWindow(name, true) or FindWindow(name) end
	if not cf then
		return HUI:Print(L["No se pudo crear la pestaña "] .. name .. L[" (¿límite de ventanas de chat?)."])
	end
	if not cf.isDocked and FCF_DockFrame then pcall(FCF_DockFrame, cf, nil, false) end
	self:ApplyContents(cf, cats, chans, fromGeneral)
	self:SkinAll()
	if FCF_SelectDockFrame then FCF_SelectDockFrame(cf) end
	return cf
end

-- Borra una pestaña; lo que mostraba vuelve a General para no perder mensajes
function Chat:DeleteTab(cf)
	if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
	if not cf or cf == ChatFrame1 or cf == ChatFrame2 or not FCF_Close then return end
	for _, g in ipairs(cf.messageTypeList or {}) do AddGroup(ChatFrame1, g) end
	for _, ch in ipairs(cf.channelList or {}) do AddChannel(ChatFrame1, ch) end
	FCF_Close(cf)
	if FCF_SelectDockFrame then FCF_SelectDockFrame(ChatFrame1) end
end

-- Chat de Blizzard de fábrica (ventanas, pestañas y colores) + nuestro aspecto
function Chat:ResetBlizzard()
	if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
	if FCF_ResetChatWindows then FCF_ResetChatWindows() end
	self:SkinAll()
	self:LayoutPanel()
	HUI:Print(L["CH-1: chat restablecido."])
end

StaticPopupDialogs.HARDWAREUI_CHAT_RESET = {
	text = L["|cffff2a1aHardwareUI|r\n\n¿Restablecer el chat de Blizzard?\n\nSe borran todas las pestañas y vuelven General y Registro de combate de fábrica."],
	button1 = YES,
	button2 = NO,
	OnAccept = function() Chat:ResetBlizzard() end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}

StaticPopupDialogs.HARDWAREUI_CHAT_SETUP = {
	text = L["|cffff2a1aHardwareUI|r\n\n¿Crear las pestañas de chat |cffffffffParty, Whisper, Guild y Loot|r?\n\nEsos mensajes dejarán de salir en General y se verán en su pestaña."],
	button1 = YES,
	button2 = NO,
	OnAccept = function() Chat:SetupTabs() end,
	OnCancel = function() HUI.char.chatTabsDone = true end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}

---------------------------------------------------------------------------
-- Arranque
---------------------------------------------------------------------------
function Chat:Enable()
	self.frames = {}

	local panel = HUI:CreatePanel("HardwareUI_Chat", UIParent,
		{ code = "CH-1", title = "Comm", headerAlign = "RIGHT" })
	panel:SetFrameStrata("BACKGROUND")
	if ChatFrame1:GetFrameStrata() == "BACKGROUND" then panel:SetFrameLevel(0) end
	self.panel = panel

	local slot = CreateFrame("Frame", nil, panel)
	HUI:CreateBackground(slot, C.bgHi)
	HUI:CreateBorder(slot)
	slot.led = HUI:CreateLED(slot)
	slot.led:SetPoint("LEFT", 7, 0)
	slot.led:SetState("off")
	self.slot = slot

	local ph = HUI:CreateText(slot, 9, C.dim)
	ph:SetPoint("LEFT", slot.led, "RIGHT", 7, 0)
	ph:SetText("PRESS ENTER TO CHAT")
	self.placeholder = ph
	-- MINIMAL: sin fondo ni marco; solo un velo negro bajo la línea de escribir
	if HUI.isMinimal then
		HUI:MinimalBare(panel)
		if panel.header and panel.header.tag then panel.header.tag:Hide() end
		if slot.huiBg then slot.huiBg:SetVertexColor(0, 0, 0, 0.35) end
		for _, t in ipairs(slot.huiBorder or {}) do t:SetAlpha(0) end
		slot.led:Hide()
		ph:ClearAllPoints()
		ph:SetPoint("LEFT", slot, "LEFT", 8, 0)
	end

	self:LayoutPanel()
	self:CreateMover()
	self:AnchorAlerts()
	-- Tamaño y escala propios: tras cargar Blizzard sus ventanas, al entrar y
	-- al salir del Edit Mode (que vuelve a poner el suyo)
	local sz = CreateFrame("Frame")
	HUI:SafeRegister(sz, "PLAYER_ENTERING_WORLD", "UPDATE_CHAT_WINDOWS")
	sz:SetScript("OnEvent", function() C_Timer.After(0.5, function() Chat:ApplySize() end) end)
	if EditModeManagerFrame then
		EditModeManagerFrame:HookScript("OnHide", function() C_Timer.After(0, function() Chat:ApplySize() end) end)
	end
	-- Al acoplar / soltar ventanas las pestañas cambian de padre
	if FCF_DockUpdate then
		hooksecurefunc("FCF_DockUpdate", function() if HUI.db.chat.scale then Chat:ApplySize() end end)
	end
	self:SkinAll()
	self:AdoptSideButtons()
	self:SetupAlerts()

	if FCFTab_UpdateColors then
		hooksecurefunc("FCFTab_UpdateColors", function(tab, selected) ColorTab(tab, selected) end)
	end
	if FCF_SelectDockFrame then
		hooksecurefunc("FCF_SelectDockFrame", function() Chat:RefreshTabs() end)
	end
	if FCF_OpenTemporaryWindow then
		hooksecurefunc("FCF_OpenTemporaryWindow", function() Chat:SkinAll() end)
	end
	-- Los avisos propios de Blizzard (p. ej. susurros) también encienden el LED
	if FCF_StartAlertFlash then
		hooksecurefunc("FCF_StartAlertFlash", function(cf)
			-- Nivel mínimo: si nuestro propio aviso ya puso uno más alto, se respeta
			if cf ~= SelectedFrame() then Chat:SetAlert(cf, 1) end
		end)
	end

	HUI:RegisterCommand("chat", L["crear las pestañas Party / Whisper / Guild / Loot"], function()
		StaticPopup_Show("HARDWAREUI_CHAT_SETUP")
	end)

	-- Ventanas de nuestras pestañas que hayan quedado sueltas → al panel
	C_Timer.After(3, function() Chat:DockOurTabs() end)

	-- Primera vez en este personaje: ofrecer crear las pestañas.
	-- Esperamos unos segundos a que Blizzard termine de cargar las ventanas.
	if not HUI.char.chatTabsDone then
		C_Timer.After(4, function()
			if not InCombatLockdown() then StaticPopup_Show("HARDWAREUI_CHAT_SETUP") end
		end)
	end
end

-- /hui chatfont: usar la fuente de la UI o la de Blizzard en los mensajes.
-- La de Blizzard tiene caracteres cirílicos y asiáticos (nombres rusos, coreanos...).
HUI:RegisterCommand("chatfont", L["alternar fuente del chat UI/Blizzard"], function()
	local cfg = HUI.db.chat
	cfg.font = not cfg.font
	Chat:ApplyFonts()
	HUI:Print(L["Fuente del chat: "] .. (cfg.font and "HardwareUI (Chakra Petch)" or L["Blizzard (con cirílico/asiático)"]))
end)

---------------------------------------------------------------------------
-- URLs: las direcciones web de los mensajes se convierten en enlaces; al
-- hacer clic aparece una ventanita para copiarlas (Ctrl+C).
-- Mensajes secretos (en instancias, en combate) se dejan tal cual.
---------------------------------------------------------------------------
local IsSecret = issecretvalue or function() return false end
local URL_EVENTS = { "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER",
	"CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER",
	"CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER", "CHAT_MSG_WHISPER",
	"CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_BN_WHISPER", "CHAT_MSG_BN_WHISPER_INFORM",
	"CHAT_MSG_CHANNEL", "CHAT_MSG_COMMUNITIES_CHANNEL" }

local function Linkify(msg)
	local out, n = msg:gsub("(https?://[%w%-%._~:/%?#%[%]@!%$&'%(%)%*%+,;=%%]+)", "|cff66ccff|Hhuiurl:%1|h[%1]|h|r")
	if n == 0 then
		out = msg:gsub("(www%.[%w%-]+%.[%a%.]+[%w%-%._~:/%?#@!%$&'%*%+,;=%%]*)", "|cff66ccff|Hhuiurl:%1|h[%1]|h|r")
	end
	return out
end

local function URLFilter(_, _, msg, ...)
	if IsSecret(msg) or type(msg) ~= "string" then return false end
	local ok, new = pcall(Linkify, msg)
	if ok and new ~= msg then return false, new, ... end
	return false
end

StaticPopupDialogs.HARDWAREUI_URL = {
	text = L["|cffff2a1aHardwareUI|r · copia el enlace con Ctrl+C"],
	button1 = CLOSE,
	hasEditBox = true,
	editBoxWidth = 320,
	OnShow = function(self, url)
		local eb = self.editBox or self.EditBox
		if eb then eb:SetText(url or "") eb:HighlightText() eb:SetFocus() end
	end,
	EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
	timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

local function ShowURL(url)
	StaticPopup_Show("HARDWAREUI_URL", nil, nil, url)
end

function Chat:SetupURLs()
	local add = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter
	if add then
		for _, e in ipairs(URL_EVENTS) do pcall(add, e, URLFilter) end
	end
	if LinkUtil and LinkUtil.RegisterLinkHandler then
		pcall(LinkUtil.RegisterLinkHandler, "huiurl", function(link, text, ...)
			local url = type(link) == "string" and link:match("^huiurl:(.+)$")
			if url then ShowURL(url) end
			return LinkProcessorResponse and LinkProcessorResponse.Handled
		end)
	end
end

---------------------------------------------------------------------------
-- Desvanecer: el panel CH-1 se atenúa si no lo usas (vuelve al pasar el
-- ratón, al escribir o al llegar mensajes). Configuración: db.chat.fade
---------------------------------------------------------------------------
local FADE_AFTER, FADE_ALPHA = 12, 0.35

function Chat:SetupFade()
	if not self.panel then return end
	local last = GetTime()
	local function Wake() last = GetTime() end
	for cf in pairs(self.frames) do
		hooksecurefunc(cf, "AddMessage", Wake)
	end
	C_Timer.NewTicker(0.25, function()
		local p = Chat.panel
		local typing = false
		for cf in pairs(Chat.frames) do
			local eb = cf.editBox or _G[cf:GetName() .. "EditBox"]
			if eb and eb:HasFocus() then typing = true break end
		end
		-- HUB-1 > GENERAL > CHAT SIEMPRE VISIBLE (en vivo)
		if HUI.db.chat.fade == false then
			if p:GetAlpha() < 1 then p:SetAlpha(1) end
			return
		end
		if typing or p:IsMouseOver() then Wake() end
		local target = (GetTime() - last > FADE_AFTER) and FADE_ALPHA or 1
		local a = p:GetAlpha()
		if math.abs(a - target) > 0.01 then
			p:SetAlpha(a + (target - a) * 0.35)
		end
	end)
end

local baseEnable = Chat.Enable
function Chat:Enable()
	baseEnable(self)
	self:SetupURLs()
	self:SetupFade()
end

---------------------------------------------------------------------------
-- Avisos de SUSURRO y HERMANDAD (2026-12-12). El resto de canales sigue con
-- el LED pequeño: hay mucho más chat y con sonido sería insoportable.
--   · pestaña entera del color del canal con contador (SetBig, arriba)
--   · sonido propio: whisper.ogg (dos notas que suben) / guild.ogg (toque
--     suave y grave). Anti-ruido: un susurrador cada 3 s, hermandad cada
--     10 s, opcionalmente sin sonido de hermandad en combate
--   · aviso emergente (el de FT-1, con su diseño por estilo): susurro si no
--     lo estás viendo; hermandad SIEMPRE / SOLO SI TE NOMBRAN / NUNCA
--   · en hermandad, las líneas que dicen tu nombre llevan una barrita verde
--     y tu nombre resaltado (y avisan aunque la hermandad no avise)
-- Opciones: HUB-1 > CHAT > AVISOS (db.chat.notify)
---------------------------------------------------------------------------
local NOTIFY_DEF = { wSound = true, gSound = true, wToast = true, gToast = "NAME", gCombat = true, channel = "Master" }
local KIND_OF = { CHAT_MSG_WHISPER = "W", CHAT_MSG_BN_WHISPER = "W", CHAT_MSG_GUILD = "G", CHAT_MSG_OFFICER = "G" }
local SOUND_FILE = { W = M.path .. [[Sounds\whisper.ogg]], G = M.path .. [[Sounds\guild.ogg]] }

function Chat:NotifyCfg()
	local c = HUI.db.chat
	c.notify = c.notify or {}
	local n = c.notify
	for k, v in pairs(NOTIFY_DEF) do if n[k] == nil then n[k] = v end end
	return n
end

local function Plain(v) return v ~= nil and not IsSecret(v) end

function Chat:PlayKind(kind)
	local n = self:NotifyCfg()
	pcall(PlaySoundFile, SOUND_FILE[kind], n.channel or "Master")
end

-- ¿El mensaje dice tu nombre? (palabra entera, sin distinguir mayúsculas)
local function Mentions(msg, me)
	if not (Plain(msg) and type(msg) == "string" and me) then return false end
	local lo, ml = msg:lower(), me:lower()
	local init = 1
	while true do
		local s, e = lo:find(ml, init, true)
		if not s then return false end
		local before, after = lo:sub(s - 1, s - 1), lo:sub(e + 1, e + 1)
		if not before:find("[%w]") and not after:find("[%w]") then return true end
		init = e + 1
	end
end

-- Texto limpio para el aviso: sin colores, enlaces ni iconos
local function CleanText(msg)
	if not (Plain(msg) and type(msg) == "string") then return "" end
	local s = msg:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1")
		:gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|K.-|k", "")
	if #s > 140 then
		s = s:sub(1, 140):gsub("[\192-\255][\128-\191]*$", "") .. "..."
	end
	return s
end

-- ¿Lo estás viendo en una pestaña propia? (General no cuenta: ahí los
-- susurros se pierden entre todo lo demás)
local function FrameSeesEvent(event)
	for cf in pairs(Chat.frames) do
		if cf ~= ChatFrame1 and cf:IsVisible() and FrameShowsEvent(cf, event) then return true end
	end
	return false
end

local function OpenChat(text)
	local fn = ChatFrame_OpenChat or (ChatFrameUtil and ChatFrameUtil.OpenChat)
	if fn then pcall(fn, text) end
end
local function SendTell(name)
	local fn = ChatFrame_SendTell or (ChatFrameUtil and ChatFrameUtil.SendTell)
	if fn then pcall(fn, name) end
end
local function SendBNetTell(name)
	local fn = ChatFrame_SendBNetTell or (ChatFrameUtil and ChatFrameUtil.SendBNetTell)
	if fn then pcall(fn, name) end
end

local KIND_HEAD = {
	W = { L["Susurro"], L["SUSURRO"] },
	G = { L["Hermandad"], L["HERMANDAD"] },
}
local function HeadText(kind)
	local h = KIND_HEAD[kind]
	if HUI.isAlegre then return h[1] end
	if HUI.isEstelar then return h[2] end
	return HUI:ShowCode("CH-1") .. "  " .. h[2]
end

function Chat:OnNotify(event, msg, sender, guid, bnID)
	local kind = KIND_OF[event]
	local n = self:NotifyCfg()
	local me = UnitName("player")
	-- tus propios mensajes de hermandad no avisan
	if kind == "G" and Plain(sender) and Ambiguate and Ambiguate(sender, "none") == me then return end
	local mention = kind == "G" and Mentions(msg, me)
	local now = GetTime()
	self.lastSound = self.lastSound or {}

	-- pestañas: aviso grande en las acopladas que no estás viendo
	for cf in pairs(self.frames) do
		if cf ~= ChatFrame2 and (cf == ChatFrame1 or cf.isDocked)
			and not cf:IsVisible() and FrameShowsEvent(cf, event) then
			self:SetBig(cf, kind)
		end
	end

	-- sonido
	local want = (kind == "W" and n.wSound) or (kind == "G" and n.gSound)
	if want and kind == "G" and n.gCombat and InCombatLockdown() and not mention then want = false end
	if want then
		local key = kind == "W" and ("W" .. (Plain(sender) and tostring(sender) or "?")) or "G"
		local gap = kind == "W" and 3 or 10
		if mention or not self.lastSound[key] or now - self.lastSound[key] >= gap then
			self.lastSound[key] = now
			self:PlayKind(kind)
		end
	end

	-- aviso emergente
	local toast = false
	if kind == "W" then toast = n.wToast
	elseif n.gToast == "ALWAYS" then toast = true
	elseif n.gToast == "NAME" then toast = mention end
	if not toast or (kind == "W" and FrameSeesEvent(event)) then return end
	local FT = HUI.modules.FriendToast
	if not (FT and FT.Show) then return end

	local name, token, reply, noUpper = "?", nil, nil, false
	if event == "CHAT_MSG_BN_WHISPER" then
		-- el nombre llega como |K…|k (protegido): se muestra tal cual
		name, noUpper = Plain(sender) and sender or "?", true
		local acc = Plain(bnID) and C_BattleNet and C_BattleNet.GetAccountInfoByID
			and select(2, pcall(C_BattleNet.GetAccountInfoByID, bnID))
		if type(acc) == "table" then
			local g = acc.gameAccountInfo
			if g and Plain(g.className) and LOCALIZED_CLASS_NAMES_MALE then
				for tk, loc in pairs(LOCALIZED_CLASS_NAMES_MALE) do
					if loc == g.className then token = tk break end
				end
			end
			if acc.accountName then reply = function() SendBNetTell(acc.accountName) end end
		end
	else
		if Plain(sender) then
			name = Ambiguate and Ambiguate(sender, "short") or sender
			local full = sender
			reply = kind == "W" and function() SendTell(full) end or function() OpenChat("/g ") end
		end
		if Plain(guid) and guid ~= "" and GetPlayerInfoByGUID then
			local ok, _, cls = pcall(GetPlayerInfoByGUID, guid)
			if ok and Plain(cls) then token = cls end
		end
	end
	local cc = token and RAID_CLASS_COLORS and RAID_CLASS_COLORS[token]
	FT:Show({
		online = true, force = true, silent = true, time = 8,
		key = kind .. tostring(name), name = name, noUpper = noUpper, token = token,
		color = cc and { cc.r, cc.g, cc.b } or self.KIND_COLOR[kind],
		head = HeadText(kind), headCol = self.KIND_COLOR[kind],
		led = kind == "W" and "alert" or "on",
		info = CleanText(msg), whisper = reply,
	})
end

-- Tu nombre en hermandad: barrita del color del canal + nombre resaltado
local function MentionFilter(_, _, msg, sender, ...)
	if not (Plain(msg) and type(msg) == "string") then return false end
	local me = UnitName("player")
	if not Mentions(msg, me) then return false end
	if Plain(sender) and Ambiguate and Ambiguate(sender, "none") == me then return false end
	local g = Chat.KIND_COLOR.G
	local r, gg, b = math.floor(g[1] * 255), math.floor(g[2] * 255), math.floor(g[3] * 255)
	local bar = string.format("|T%s:12:3:0:0:8:8:0:8:0:8:%d:%d:%d|t ", M.white, r, gg, b)
	local out = msg
	-- con enlaces dentro no se toca el texto (solo la barrita)
	if not msg:find("|H", 1, true) then
		local lo, ml = msg:lower(), me:lower()
		local parts, init = {}, 1
		while true do
			local s, e = lo:find(ml, init, true)
			if not s then break end
			local before, after = lo:sub(s - 1, s - 1), lo:sub(e + 1, e + 1)
			if not before:find("[%w]") and not after:find("[%w]") then
				parts[#parts + 1] = msg:sub(init, s - 1)
				parts[#parts + 1] = string.format("|cff%02x%02x%02x%s|r", r, gg, b, msg:sub(s, e))
			else
				parts[#parts + 1] = msg:sub(init, e)
			end
			init = e + 1
		end
		parts[#parts + 1] = msg:sub(init)
		out = table.concat(parts)
	end
	return false, bar .. out, sender, ...
end

function Chat:SetupNotify()
	self:NotifyCfg()
	local f = CreateFrame("Frame")
	for ev in pairs(KIND_OF) do HUI:SafeRegister(f, ev) end
	-- WHISPER: msg, sender, ..., [12] guid, [13] bnSenderID
	f:SetScript("OnEvent", function(_, event, msg, sender, _, _, _, _, _, _, _, _, _, guid, bnID)
		local ok, err = pcall(Chat.OnNotify, Chat, event, msg, sender, guid, bnID)
		if not ok and HUI.debug then HUI:Print(tostring(err)) end
	end)
	local add = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter
	if add then
		pcall(add, "CHAT_MSG_GUILD", MentionFilter)
		pcall(add, "CHAT_MSG_OFFICER", MentionFilter)
	end
end

-- Prueba desde HUB-1 (sin mensaje de verdad)
function Chat:TestNotify(kind)
	local me = UnitName("player") or "?"
	local _, cls = UnitClass("player")
	local cc = cls and RAID_CLASS_COLORS and RAID_CLASS_COLORS[cls]
	self:PlayKind(kind)
	local cf = ChatFrame1
	for c in pairs(self.frames) do
		if c ~= ChatFrame2 and not c:IsVisible() and c.isDocked
			and FrameShowsEvent(c, kind == "W" and "CHAT_MSG_WHISPER" or "CHAT_MSG_GUILD") then cf = c break end
	end
	if cf ~= SelectedFrame() then self:SetBig(cf, kind) end
	local FT = HUI.modules.FriendToast
	if FT and FT.Show then
		FT:Show({
			online = true, force = true, silent = true, time = 8, key = "test" .. kind,
			name = me, token = cls, color = cc and { cc.r, cc.g, cc.b },
			head = HeadText(kind), headCol = self.KIND_COLOR[kind], led = kind == "W" and "alert" or "on",
			info = kind == "W" and L["¿Vamos a la mazmorra?"] or (me .. L[", ¿tienes un momento?"]),
		})
	end
end

local baseEnable2 = Chat.Enable
function Chat:Enable()
	baseEnable2(self)
	self:SetupNotify()
end
