-- HardwareUI · MN-1 Menu
-- Micromenú en un panel propio. Las casillas de bolsa viven en BG-1 (fila
-- BAGS); solo vuelven aquí si la bolsa propia BG-1 está desactivada.
--
-- No creamos botones nuevos: "adoptamos" los botones reales de Blizzard
-- (los movemos a nuestro panel y les cambiamos el aspecto). Así el clic
-- lo sigue gestionando el código de Blizzard y no provocamos taint al
-- abrir talentos, hechizos, etc.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local Menu = HUI:NewModule("Menu")

local KEY      = 26  -- tamaño de cada tecla
local GAP      = 3   -- separación entre teclas
local PAD      = 7   -- margen interior del panel
local GROUP    = 8   -- separación extra entre micromenú y bolsas
local HEADER_H = 22  -- alto de la cabecera "● MN-1 MENU"

-- Botón de Blizzard -> icono en Media\Icons
local ICONS = {
	CharacterMicroButton    = "user",
	ProfessionMicroButton   = "hammer",
	PlayerSpellsMicroButton = "sparkles",
	SpellbookMicroButton    = "book_open",
	TalentMicroButton       = "sparkles",
	AchievementMicroButton  = "trophy",
	QuestLogMicroButton     = "scroll_text",
	GuildMicroButton        = "shield",
	SocialsMicroButton      = "users",
	LFDMicroButton          = "swords",
	CollectionsMicroButton  = "gem",
	EJMicroButton           = "book_open",
	HousingMicroButton      = "house",
	StoreMicroButton        = "shopping_bag",
	MainMenuMicroButton     = "tac_menu", -- va en la tecla MENU de CX-1 (icono táctico + acento)
	HelpMicroButton         = "life_buoy",
}

local BAG_BUTTONS = {
	"CharacterBag3Slot", "CharacterBag2Slot", "CharacterBag1Slot", "CharacterBag0Slot",
	"CharacterReagentBag0Slot", "MainMenuBarBackpackButton",
}

local hidden = CreateFrame("Frame")
hidden:Hide()

---------------------------------------------------------------------------
-- Localizar botones
---------------------------------------------------------------------------
local function CollectMicroButtons()
	local list = {}
	if type(MICRO_BUTTONS) == "table" then
		for _, name in ipairs(MICRO_BUTTONS) do
			local b = _G[name]
			if b then table.insert(list, b) end
		end
	elseif MicroMenu then
		for _, b in ipairs({ MicroMenu:GetChildren() }) do
			if b:IsObjectType("Button") then table.insert(list, b) end
		end
		table.sort(list, function(a, b) return (a.layoutIndex or 0) < (b.layoutIndex or 0) end)
	end
	return list
end

local function CollectBagButtons()
	local list = {}
	for _, name in ipairs(BAG_BUTTONS) do
		local b = _G[name]
		if b then table.insert(list, b) end
	end
	return list
end

---------------------------------------------------------------------------
-- Aspecto
---------------------------------------------------------------------------
-- Oculta el arte de Blizzard (alpha 0, sin destruir nada) salvo lo indicado
local function StripArt(btn, keep, includeChildren)
	for _, r in ipairs({ btn:GetRegions() }) do
		if r:IsObjectType("Texture") and not keep[r] then r:SetAlpha(0) end
	end
	if includeChildren then
		for _, child in ipairs({ btn:GetChildren() }) do child:SetAlpha(0) end
	end
end

-- Fondo, borde de 1px y línea roja de "activo" (como un LED bajo la tecla)
local function AddKeyArt(btn)
	HUI:CreateBackground(btn, C.bgHi)
	HUI:CreateBorder(btn)

	local active = btn:CreateTexture(nil, "OVERLAY", nil, 6)
	active:SetTexture(M.white)
	active:SetVertexColor(unpack(C.accent))
	active:SetPoint("BOTTOMLEFT", 3, 2)
	active:SetPoint("BOTTOMRIGHT", -3, 2)
	active:SetHeight(2)
	active:Hide()
	btn.huiActive = active
end

-- Oculta TODO el arte de Blizzard del botón (también lo que cree más tarde,
-- p. ej. al pasar el ratón) y respeta solo nuestras piezas.
local ours = setmetatable({}, { __mode = "k" })

local function Restrip(btn)
	for _, r in ipairs({ btn:GetRegions() }) do
		if r:IsObjectType("Texture") and not ours[r] then HUI:KillTexture(r) end
	end
	for _, child in ipairs({ btn:GetChildren() }) do
		if not ours[child] then HUI:KillTexture(child) end -- KillTexture sirve para cualquier objeto con alpha
	end
end

local function SkinMicro(btn)
	StripArt(btn, {}, true)
	AddKeyArt(btn)

	local name = btn:GetName() or ""
	local iconName = ICONS[name]
	local glyph
	if iconName then
		glyph = HUI:CreateIcon(btn, iconName, 14, C.dim, "OVERLAY")
	else
		-- Botón desconocido (p. ej. nuevo en un parche): mostramos 2 letras
		glyph = HUI:CreateText(btn, 9, C.dim, true)
		glyph:SetText(name:gsub("MicroButton", ""):sub(1, 2):upper())
	end
	glyph:SetPoint("CENTER")
	btn.huiGlyph = glyph
	-- Iconos tácticos: el detalle en color de acento va en una segunda capa
	if iconName and iconName:find("^tac_") then
		local acc = HUI:CreateIcon(btn, iconName .. "_acc", 14, C.accent, "OVERLAY")
		acc:SetPoint("CENTER", glyph)
		btn.huiGlyphAcc = acc
		ours[acc] = true
	end

	-- Registrar nuestras piezas y ocultar lo demás, ahora y cada vez que Blizzard toque el botón
	if btn.huiBg then ours[btn.huiBg] = true end
	for _, l in ipairs(btn.huiBorder or {}) do ours[l] = true end
	ours[btn.huiActive] = true
	ours[glyph] = true
	Restrip(btn)
	for _, m in ipairs({ "SetNormalAtlas", "SetNormalTexture", "SetPushedAtlas", "SetPushedTexture",
		"SetHighlightAtlas", "SetHighlightTexture", "SetDisabledAtlas", "SetDisabledTexture" }) do
		if btn[m] then hooksecurefunc(btn, m, Restrip) end
	end
	btn:HookScript("OnShow", Restrip)

	local function Paint(hover)
		local col = (hover or btn.huiPushed) and C.text or C.dim
		if glyph:IsObjectType("Texture") then
			glyph:SetVertexColor(unpack(col))
		else
			glyph:SetTextColor(unpack(col))
		end
		btn.huiActive:SetShown(btn.huiPushed)
	end

	btn:HookScript("OnEnter", function() Restrip(btn) Paint(true) end)
	btn:HookScript("OnLeave", function() Restrip(btn) Paint(false) end)
	-- Efecto de tecla: el icono "baja" 1px al pulsar
	btn:HookScript("OnMouseDown", function() glyph:SetPoint("CENTER", 0, -1) end)
	btn:HookScript("OnMouseUp", function() glyph:SetPoint("CENTER", 0, 0) end)

	-- Blizzard marca como "PUSHED" el botón cuya ventana está abierta
	hooksecurefunc(btn, "SetButtonState", function(_, state)
		Restrip(btn)
		btn.huiPushed = (state == "PUSHED")
		Paint(btn:IsMouseOver())
	end)
	btn.huiPushed = btn:GetButtonState() == "PUSHED"
	Paint(false)
end

local function SkinBag(btn)
	local icon = btn.icon or _G[(btn:GetName() or "") .. "IconTexture"]
	local count = btn.Count or _G[(btn:GetName() or "") .. "Count"]
	StripArt(btn, { [icon or 0] = true }, false)
	AddKeyArt(btn)

	if icon then
		for i = icon:GetNumMaskTextures(), 1, -1 do
			icon:RemoveMaskTexture(icon:GetMaskTexture(i))
		end
		icon:SetAlpha(1)
		icon:ClearAllPoints()
		icon:SetPoint("TOPLEFT", 2, -2)
		icon:SetPoint("BOTTOMRIGHT", -2, 2)
		icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		icon:SetDrawLayer("ARTWORK")
	end
	if count then
		HUI:SetFont(count, 9, true)
		count:ClearAllPoints()
		count:SetPoint("BOTTOMRIGHT", -1, 2)
	end
end

---------------------------------------------------------------------------
-- Adopción y layout
---------------------------------------------------------------------------
function Menu:QueueLayout()
	if self.pending then return end
	self.pending = true
	C_Timer.After(0, function()
		self.pending = false
		self:Layout()
	end)
end

-- Otros módulos pueden pedir un botón para colocarlo en su propia ranura:
--   Menu:SetExternalSlot(MainMenuMicroButton, frame)
-- (la tecla MENU de la consola usa el botón REAL del menú del juego)
Menu.external = {}

function Menu:HomeOf(btn)
	return self.external[btn] or self.host or self.panel
end

-- Dentro de IP-1 (abajo a todo el ancho): los botones van en su hueco y el
-- panel MN-1 desaparece (no se mueve ni ocupa sitio). host = nil: vuelve MN-1.
local HOST_KEY, HOST_GAP, HOST_PAD = 24, 3, 8
function Menu:SetHost(host)
	if InCombatLockdown() or not self.panel then return end
	if self.host == host then return end
	self.host = host
	local p = self.panel
	if host then
		p.huiDock = function() end
		p:Hide()
	else
		p.huiDock = nil
		p:Show()
		HUI:RestorePosition(p)
	end
	self:Layout()
end

function Menu:SetExternalSlot(btn, slot)
	if not btn then return end
	self.external[btn] = slot
	if self.panel then self:QueueLayout() end
end

function Menu:Adopt(btn)
	btn:SetParent(self:HomeOf(btn))

	-- Si Blizzard intenta recuperar el botón (vehículos, Edit Mode,
	-- duelos de mascotas...) lo devolvemos a su sitio.
	hooksecurefunc(btn, "SetParent", function(b, parent)
		local home = Menu:HomeOf(b)
		if parent ~= home and not Menu.busy then
			Menu.busy = true
			b:SetParent(home)
			Menu.busy = false
			Menu:QueueLayout()
		end
	end)
	hooksecurefunc(btn, "SetPoint", function()
		if not Menu.busy then Menu:QueueLayout() end
	end)
	btn:HookScript("OnShow", function() Menu:QueueLayout() end)
	btn:HookScript("OnHide", function() Menu:QueueLayout() end)
end

function Menu:Layout()
	self.busy = true
	local host = self.host
	local home = host or self.panel
	-- MINIMAL: IP-1 más alta (42), los botones del micromenú un poco más grandes
	local key, gap = host and (HUI.isMinimal and 28 or HOST_KEY) or KEY, host and HOST_GAP or GAP
	local x = host and HOST_PAD or PAD

	local function Place(btn)
		btn:ClearAllPoints()
		btn:SetSize(key, key)
		if host then btn:SetPoint("LEFT", host, "LEFT", x, 0)
		else btn:SetPoint("TOPLEFT", self.panel, "TOPLEFT", x, -HEADER_H) end
		x = x + key + gap
	end

	for _, b in ipairs(self.micro) do
		local slot = self.external[b]
		if slot then
			-- Vive en la ranura de otro módulo
			if b:GetParent() ~= slot then b:SetParent(slot) end
			b:ClearAllPoints()
			b:SetAllPoints(slot)
			-- En CX-1 (MENU) va sin marco, como las demás teclas de la consola
			for _, l in ipairs(b.huiBorder or {}) do l:Hide() end
			if b.huiBg then b.huiBg:SetVertexColor(C.bgHi[1], C.bgHi[2], C.bgHi[3], 0.45) end
			-- mismo tamaño de icono que las teclas de CX-1
			if b.huiGlyph and b.huiGlyph.SetSize then b.huiGlyph:SetSize(18, 18) end
			if b.huiGlyphAcc then b.huiGlyphAcc:SetSize(18, 18) end
			-- ESTELAR: la ranura ya trae el marco de las teclas; fuera el fondo
			-- propio y el icono en blanco, como los glifos de las demás
			if HUI.isEstelar or HUI.isMinimal then
				if b.huiBg then b.huiBg:SetAlpha(0) end
				if b.huiGlyph and b.huiGlyph.SetVertexColor then b.huiGlyph:SetVertexColor(0.91, 0.965, 1, 1) end
				if b.huiGlyphAcc and b.huiGlyphAcc.SetVertexColor then b.huiGlyphAcc:SetVertexColor(0.91, 0.965, 1, 1) end
			end
		elseif b:IsShown() then
			if b:GetParent() ~= home then b:SetParent(home) end
			Place(b)
		end
	end

	if #self.bags > 0 then
		x = x + GROUP / 2
		self.sep:ClearAllPoints()
		if host then self.sep:SetPoint("LEFT", host, "LEFT", x - gap / 2, 0)
		else self.sep:SetPoint("TOPLEFT", self.panel, "TOPLEFT", x - GAP / 2, -(HEADER_H + 4)) end
		self.sep:SetHeight(key - 8)
		x = x + GROUP / 2
		for _, b in ipairs(self.bags) do
			if b:IsShown() then
				if b:GetParent() ~= home then b:SetParent(home) end
				Place(b)
			end
		end
	end

	-- ⚙ Configuración de HardwareUI, al final
	if self.gear then
		x = x + GROUP
		Place(self.gear)
	end

	if host then
		host:SetWidth(math.max(1, x - gap + HOST_PAD))
	else
		self.panel:SetSize(x - GAP + PAD, HEADER_H + KEY + PAD)
	end
	self.busy = false
end

function Menu:Enable()
	if InCombatLockdown() then
		-- Por seguridad no tocamos frames de Blizzard en combate
		local f = CreateFrame("Frame")
		f:RegisterEvent("PLAYER_REGEN_ENABLED")
		f:SetScript("OnEvent", function(self)
			self:UnregisterAllEvents()
			Menu:Enable()
		end)
		return
	end

	local panel = HUI:CreatePanel("HardwareUI_Menu", UIParent, { code = "MN-1", title = "Menu" })
	panel:SetFrameStrata("MEDIUM")
	self.panel = panel

	self.sep = HUI:CreateLine(panel, nil, true)

	self.micro = CollectMicroButtons()
	-- Con BG-1 activa las bolsas se gestionan allí: aquí solo se esconden
	local invOn = not (HUI.db.inventory and HUI.db.inventory.enabled == false)
	local blizzBags = CollectBagButtons()
	self.bags = invOn and {} or blizzBags
	-- Contenedores originales (se ocultan después: quedan vacíos pero su arte
	-- seguiría visible, p. ej. la barra de bolsas en Forever)
	local containers = {}
	for _, b in ipairs(self.micro) do containers[b:GetParent() or UIParent] = true end
	for _, b in ipairs(blizzBags) do containers[b:GetParent() or UIParent] = true end
	for _, f in ipairs({ BagsBar, MicroMenuContainer, MicroMenu, MicroButtonAndBagsBar }) do
		if type(f) == "table" then containers[f] = true end
	end

	for _, b in ipairs(self.micro) do
		self:Adopt(b)
		SkinMicro(b)
	end
	for _, b in ipairs(self.bags) do
		self:Adopt(b)
		b:Show() -- aunque estuvieran plegadas en la barra de Blizzard
		SkinBag(b)
	end

	if invOn then
		for _, b in ipairs(blizzBags) do HUI:HideInPlace(b) end
	end

	-- La flecha para plegar bolsas ya no tiene sentido
	if BagBarExpandToggle then BagBarExpandToggle:SetParent(hidden) end
	for f in pairs(containers) do
		if f ~= UIParent and f ~= panel and f.GetRegions then HUI:HideInPlace(f) end
	end

	-- HUB-1 ya no va aquí: tiene su tecla en CX-1 (y /hui, clic derecho en un panel)

	self:Layout()
	HUI:MakeMovable(panel, "menu", { "BOTTOMRIGHT", "BOTTOMRIGHT", -8, 8 }, { label = "MN-1  ·  MENU" })
	self:AdoptQueueEye()
	-- IP-1 abajo a todo el ancho: el micromenú va dentro de ella
	local db = HUI.modules.DataBar
	if db and db.docked and db.menuHost then
		self:SetHost(db.menuHost)
		if db.AnchorCells then db.AnchorCells(db, true) end
	end
end

-- Ojo de la cola (mazmorra, M+, banda, JcJ). En retail es hijo del contenedor
-- del micro-menú de Blizzard, que ocultamos al pasar sus botones a MN-1: el
-- ojo desaparecía con él. Va en su propio soporte movible (/hui unlock), por
-- defecto encima del extremo derecho de MN-1. Blizzard lo muestra/oculta
-- solo al entrar o salir de una cola; si lo vuelve a anclar, vuelve aquí.
function Menu:AdoptQueueEye()
	if HUI.IS_FOREVER or self.queueHolder then return end
	local eye = QueueStatusButton
	if not eye then
		-- Aún no cargado: esperar a su addon
		if not self.queueWait then
			self.queueWait = CreateFrame("Frame")
			self.queueWait:RegisterEvent("ADDON_LOADED")
			self.queueWait:SetScript("OnEvent", function(f)
				if QueueStatusButton then f:UnregisterAllEvents() Menu:AdoptQueueEye() end
			end)
		end
		return
	end
	-- HideInPlace dejó transparentes el botón y TODOS sus hijos (el ojo
	-- animado es un hijo: QueueStatusButton.Eye)
	local function Visible(f)
		f:SetAlpha(1)
		for _, c in ipairs({ f:GetChildren() }) do Visible(c) end
	end
	local h = CreateFrame("Frame", "HardwareUI_Queue", UIParent)
	h:SetSize(45, 45)
	h:SetFrameStrata("MEDIUM")
	self.queueHolder = h
	local busy = false
	local function Place()
		if busy then return end
		busy = true
		if eye:GetParent() ~= h then eye:SetParent(h) end
		eye:ClearAllPoints()
		eye:SetPoint("CENTER", h, "CENTER", 0, 0)
		Visible(eye)
		eye:EnableMouse(true)
		busy = false
	end
	Place()
	hooksecurefunc(eye, "SetPoint", Place)
	hooksecurefunc(eye, "SetParent", Place)
	HUI:MakeMovable(h, "queue", { "BOTTOMRIGHT", "BOTTOMRIGHT", -8, 8 + math.floor(self.panel:GetHeight() + 0.5) + 8 },
		{ mouseOnlyUnlocked = true, label = L["COLA"] })
end
