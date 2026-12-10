-- HardwareUI · OT-1 Objectives
-- Skin del seguimiento de misiones (ObjectiveTrackerFrame, Retail 11.x/12.x).
--
-- El tracker contiene botones SEGUROS (objetos de misión), así que aquí somos
-- especialmente cuidadosos para no provocar taint:
--   · no modificamos tablas ni globales de Blizzard (colores, QUEST_DASH...)
--   · no llamamos a funciones de actualización de Blizzard
--   · solo usamos hooksecurefunc, texturas propias y los objetos de fuente
--   · no tocamos los botones de objetos de misión
--
-- Igual que el chat, el panel sigue al tracker: la posición y el alto se
-- ajustan con el Edit Mode de Blizzard.

local _, ns = ...
local HUI = ns.HUI
local C, M = HUI.colors, HUI.media

local Objectives = HUI:NewModule("Objectives")

local skinned = setmetatable({}, { __mode = "k" })

-- Módulos conocidos (además de los que el tracker añada después)
local KNOWN_MODULES = {
	"ScenarioObjectiveTracker", "UIWidgetObjectiveTracker", "CampaignQuestObjectiveTracker",
	"QuestObjectiveTracker", "AdventureObjectiveTracker", "AchievementObjectiveTracker",
	"MonthlyActivitiesObjectiveTracker", "InitiativeTasksObjectiveTracker",
	"ProfessionsRecipeTracker", "BonusObjectiveTracker", "WorldQuestObjectiveTracker",
}

---------------------------------------------------------------------------
-- Fuentes: cambiamos los objetos de fuente que usa todo el tracker.
-- Blizzard los reasigna al cambiar el "Tamaño de texto" en el Edit Mode,
-- así que volvemos a aplicarlos después de cada cambio.
---------------------------------------------------------------------------
-- Ajustes de HUB-1 > OBJECTIVES (db.objectives)
Objectives.DEFAULTS = { font = 1, titleFont = 1, bg = 1, border = true, header = true }
Objectives.F_MIN, Objectives.F_MAX = 0.7, 1.6

function Objectives:Cfg(key)
	local db = HUI.db.objectives
	local v = db and db[key]
	if v == nil then return self.DEFAULTS[key] end
	return v
end

-- Tamaño que pone Blizzard (Edit Mode > Tamaño de texto); nuestro
-- multiplicador va encima. Se vuelve a leer cuando Blizzard lo cambia.
local fontBase = {}

local function ApplyFonts(fromBlizzard)
	local fonts = {
		{ ObjectiveTrackerLineFont, M.font, "font", 12 },
		{ ObjectiveTrackerHeaderFont, M.fontBold, "titleFont", 14 },
	}
	for _, f in ipairs(fonts) do
		local obj, path, key, def = f[1], f[2], f[3], f[4]
		if obj then
			if fromBlizzard or not fontBase[key] then
				local _, size = obj:GetFont()
				fontBase[key] = size or def
			end
			obj:SetFont(path, HUI:FS(fontBase[key] * Objectives:Cfg(key)), "")
		end
	end
	-- Color de las cabeceras de sección (las misiones fijan el suyo propio)
	if ObjectiveTrackerHeaderFont then ObjectiveTrackerHeaderFont:SetTextColor(unpack(C.text)) end
end

---------------------------------------------------------------------------
-- Botón de plegar con flecha
---------------------------------------------------------------------------
local function SkinCollapseButton(btn, size)
	if not btn or skinned[btn] then return end
	skinned[btn] = true
	HUI:StripTextures(btn)

	local holder = CreateFrame("Frame", nil, btn)
	holder:SetSize(size, size)
	holder:SetPoint("CENTER")
	holder:SetFrameLevel(btn:GetFrameLevel() + 1)
	HUI:CreateBackground(holder, C.bgHi)
	HUI:CreateBorder(holder)

	local icon = HUI:CreateIcon(holder, "chevron_up", size - 6, C.dim, "OVERLAY")
	icon:SetPoint("CENTER")
	btn.huiIcon = icon
	btn:HookScript("OnEnter", function() icon:SetVertexColor(unpack(C.text)) end)
	btn:HookScript("OnLeave", function() icon:SetVertexColor(unpack(C.dim)) end)
end

local function SetCollapsedIcon(btn, collapsed)
	if btn and btn.huiIcon then
		btn.huiIcon:SetTexture(HUI:IconPath(collapsed and "chevron_down" or "chevron_up"))
	end
end

---------------------------------------------------------------------------
-- Iconos de misión (POI): de círculo dorado a tecla cuadrada.
-- Conservamos el símbolo de Blizzard (…, ?, !, estandarte) pero en gris,
-- verde si está completa y blanco con borde rojo si es la misión seguida.
-- Estos botones son del pool del tracker, no afectan al mapa.
---------------------------------------------------------------------------
local poiArt = setmetatable({}, { __mode = "k" })
local STYLE = POIButtonUtil and POIButtonUtil.Style or {}

local function PaintPOI(btn)
	local art = poiArt[btn]
	if not art then return end
	local icon = btn.Display and btn.Display.Icon
	local selected = btn.IsSelected and btn:IsSelected()
	local complete = btn.GetStyle and STYLE.QuestComplete and btn:GetStyle() == STYLE.QuestComplete

	for _, line in ipairs(art.border) do
		line:SetVertexColor(unpack(selected and C.accent or C.border))
	end
	if icon then
		icon:SetDesaturated(true)
		icon:SetVertexColor(unpack(selected and C.text or complete and C.led or C.dim))
	end
end

local function StylePOI(btn)
	if not btn then return end
	if not poiArt[btn] then
		for _, key in ipairs({ "NormalTexture", "PushedTexture", "HighlightTexture", "Glow" }) do
			if btn[key] then HUI:KillTexture(btn[key]) end
		end

		-- Tecla por debajo del símbolo (Display está un nivel por encima)
		local holder = CreateFrame("Frame", nil, btn)
		holder:SetFrameLevel(btn:GetFrameLevel())
		holder:SetSize(18, 18)
		holder:SetPoint("CENTER")
		HUI:CreateBackground(holder, C.bgHi)
		HUI:CreateBorder(holder)
		poiArt[btn] = { holder = holder, border = holder.huiBorder }

		if btn.UpdateButtonStyle then hooksecurefunc(btn, "UpdateButtonStyle", PaintPOI) end
	end
	PaintPOI(btn)
end

---------------------------------------------------------------------------
-- Bloques (una misión) y líneas (un objetivo)
---------------------------------------------------------------------------
local lineArt = setmetatable({}, { __mode = "k" })
local blockDone = setmetatable({}, { __mode = "k" })

local function UpdateDot(line)
	local dot = lineArt[line]
	if not dot then return end
	local dashShown = line.Dash and line.Dash:IsShown()
	local checkShown = line.Icon and line.Icon:IsShown()
	dot:SetShown(dashShown and not checkShown)
end

local function StyleLine(line)
	if lineArt[line] then UpdateDot(line) return end

	-- Brillos dorados de "objetivo completado"
	HUI:ClearTexture(line.CheckGlow)
	HUI:ClearTexture(line.Glow)

	-- ✓ propia en verde
	if line.Icon then
		line.Icon:SetTexture(HUI:IconPath("check"))
		line.Icon:SetVertexColor(unpack(C.led))
		hooksecurefunc(line.Icon, "Show", function() UpdateDot(line) end)
		hooksecurefunc(line.Icon, "Hide", function() UpdateDot(line) end)
	end

	-- Punto en lugar del guion (el guion sigue ahí, invisible, para no
	-- alterar las medidas que calcula Blizzard)
	local dot = line:CreateTexture(nil, "ARTWORK")
	dot:SetTexture(M.white)
	dot:SetSize(3, 3)
	dot:SetVertexColor(unpack(C.dim))
	lineArt[line] = dot
	if line.Dash then
		dot:SetPoint("CENTER", line.Dash, "CENTER", 0, 0)
		line.Dash:SetAlpha(0)
		hooksecurefunc(line.Dash, "Show", function() UpdateDot(line) end)
		hooksecurefunc(line.Dash, "Hide", function() UpdateDot(line) end)
	else
		dot:Hide()
	end
	UpdateDot(line)
end

local function ColorBlockHeader(block)
	if block.HeaderText then
		block.HeaderText:SetTextColor(unpack(block.isHighlighted and C.accent or C.text))
	end
end

local function StyleBlock(block)
	if not blockDone[block] then
		blockDone[block] = true
		HUI:ClearTexture(block.HeaderGlow)
		if block.UpdateHighlight then hooksecurefunc(block, "UpdateHighlight", ColorBlockHeader) end
	end
	ColorBlockHeader(block)
	if block.usedLines then
		for _, line in pairs(block.usedLines) do StyleLine(line) end
	end
	if block.poiButton then StylePOI(block.poiButton) end
end

-- Botones de objeto de misión (seguros: solo texturas)
local itemDone = setmetatable({}, { __mode = "k" })
local function StyleItemButton(btn)
	if itemDone[btn] or not btn.icon or not btn.NormalTexture then return end
	itemDone[btn] = true
	pcall(function()
		HUI:KillTexture(btn.NormalTexture)
		local pushed = btn.GetPushedTexture and btn:GetPushedTexture()
		if pushed then pushed:SetColorTexture(C.ink[1], C.ink[2], C.ink[3], 0.2) pushed:SetAllPoints(btn) end
		btn.icon:ClearAllPoints()
		btn.icon:SetPoint("TOPLEFT", 1, -1)
		btn.icon:SetPoint("BOTTOMRIGHT", -1, 1)
		btn.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		local bg = btn:CreateTexture(nil, "BACKGROUND", nil, -8)
		bg:SetAllPoints()
		bg:SetTexture(M.white)
		bg:SetVertexColor(unpack(C.bgHi))
		HUI:CreateBorder(btn)
		if btn.HotKey then btn.HotKey:SetFont(M.fontBold, HUI:FS(8), "OUTLINE") end
		if btn.Count then btn.Count:SetFont(M.fontBold, HUI:FS(10), "OUTLINE") end
	end)
end

-- Se llama cada vez que una sección termina de colocar sus misiones
local function OnModuleLayout(module)
	if module.usedRightEdgeFrames then
		for _, frame in pairs(module.usedRightEdgeFrames) do StyleItemButton(frame) end
	end
	if not module.usedBlocks then return end
	for _, blocks in pairs(module.usedBlocks) do
		for _, block in pairs(blocks) do StyleBlock(block) end
	end
end

---------------------------------------------------------------------------
-- Cabeceras de sección ("Misiones", "Campaña", "Logros"...)
---------------------------------------------------------------------------
local function SkinModule(module)
	if not module or skinned[module] or not module.Header then return end
	skinned[module] = true
	local header = module.Header

	-- Blizzard las anima (AddAnim), por eso vaciamos en vez de usar alpha
	HUI:ClearTexture(header.Background)
	HUI:ClearTexture(header.Glow)
	HUI:ClearTexture(header.Shine)

	if module.EndLayout then hooksecurefunc(module, "EndLayout", OnModuleLayout) end
	OnModuleLayout(module)

	-- Línea fina bajo la cabecera
	local line = HUI:CreateLine(header)
	line:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 4, 2)
	line:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", -4, 2)

	SkinCollapseButton(header.MinimizeButton, 16)
	SetCollapsedIcon(header.MinimizeButton, module.IsCollapsed and module:IsCollapsed())
	if header.SetCollapsed then
		hooksecurefunc(header, "SetCollapsed", function(h, collapsed)
			SetCollapsedIcon(h.MinimizeButton, collapsed)
		end)
	end
end

local function SkinAllModules()
	local tracker = ObjectiveTrackerFrame
	if tracker.modules then
		for _, m in ipairs(tracker.modules) do SkinModule(m) end
	end
	for _, name in ipairs(KNOWN_MODULES) do SkinModule(_G[name]) end
end

---------------------------------------------------------------------------
-- Panel
---------------------------------------------------------------------------
function Objectives:Layout(collapsed)
	local tracker = ObjectiveTrackerFrame
	local panel = self.panel
	panel:ClearAllPoints()
	panel:SetPoint("TOPLEFT", tracker.NineSlice, "TOPLEFT", 0, 4)
	if collapsed then
		panel:SetPoint("BOTTOMRIGHT", tracker.Header, "BOTTOMRIGHT", 5, -2)
	else
		panel:SetPoint("BOTTOMRIGHT", tracker.NineSlice, "BOTTOMRIGHT", 0, 0)
	end
end

function Objectives:UpdateCount()
	local n = C_QuestLog.GetNumQuestWatches and C_QuestLog.GetNumQuestWatches() or 0
	self.count:SetText(format("%02d", n))
	self.led:SetState(n > 0 and "on" or "off")
end

function Objectives:Build()
	local tracker = ObjectiveTrackerFrame
	local header = tracker.Header

	ApplyFonts(true)
	if ObjectiveTrackerManager and ObjectiveTrackerManager.SetTextSize then
		hooksecurefunc(ObjectiveTrackerManager, "SetTextSize", function() ApplyFonts(true) end)
	end

	-- Fondo de Blizzard fuera (su opacidad del Edit Mode deja de importar)
	if tracker.NineSlice then HUI:StripTextures(tracker.NineSlice) end

	-- Nuestro panel: hijo del tracker para que se oculte con él
	local panel = CreateFrame("Frame", nil, tracker)
	panel:SetFrameLevel(tracker:GetFrameLevel())
	HUI:CreateBackground(panel)
	HUI:CreateBorder(panel)
	self.panel = panel
	-- Todo lo que se cree a partir de aquí es cabecera (no fondo)
	local before = {}
	for _, r in ipairs({ panel:GetRegions() }) do before[r] = true end

	-- Cabecera propia "● OT-1 OBJECTIVES ........ 07 [^]"
	HUI:ClearTexture(header.Background)
	if header.Text then header.Text:SetAlpha(0) end

	local led = HUI:CreateLED(panel)
	-- El panel empieza 30px a la izquierda del tracker (columna de iconos de misión)
	led:SetPoint("LEFT", header, "LEFT", -22, 0)
	self.led = led

	local code = HUI:CreateText(panel, 10, C.text, true)
	code:SetPoint("LEFT", led, "RIGHT", 6, 0)
	code:SetText(HUI:ShowCode("OT-1"))
	HUI:LedToGlyph(led, "OT-1", code)

	local title = HUI:CreateText(panel, 10, C.dim)
	title:SetPoint("LEFT", code, "RIGHT", 6, 0)
	title:SetText(HUI.noCodes and "" or "OBJECTIVES") -- ALEGRE: el nombre ya lo dice

	local count = HUI:CreateText(panel, 10, C.dim, true)
	if header.MinimizeButton then
		count:SetPoint("RIGHT", header.MinimizeButton, "LEFT", -6, 0)
	else
		count:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -8, -8)
	end
	self.count = count

	local divider = HUI:CreateLine(panel)
	divider:SetPoint("TOPLEFT", header, "BOTTOMLEFT", -30, 2)
	divider:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT", 5, 2)

	self.headerRegions = {}
	for _, r in ipairs({ panel:GetRegions() }) do
		if not before[r] then self.headerRegions[r] = true end
	end
	self.headerText = { led, code, title, count, divider }

	SkinCollapseButton(header.MinimizeButton, 18)
	SetCollapsedIcon(header.MinimizeButton, tracker:IsCollapsed())

	self:Layout(tracker:IsCollapsed())
	hooksecurefunc(tracker, "SetCollapsed", function(_, collapsed)
		Objectives:Layout(collapsed)
		SetCollapsedIcon(header.MinimizeButton, collapsed)
	end)

	-- Secciones actuales y futuras
	SkinAllModules()
	if tracker.AddModule then
		hooksecurefunc(tracker, "AddModule", function(_, module) SkinModule(module) end)
	end

	-- Contador de misiones seguidas
	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "QUEST_WATCH_LIST_CHANGED", "QUEST_LOG_UPDATE", "PLAYER_ENTERING_WORLD")
	ev:SetScript("OnEvent", function() Objectives:UpdateCount() end)
	self:UpdateCount()
	self:Refresh()
end

-- Aplica los ajustes de HUB-1 (en vivo, sin tocar funciones de Blizzard)
function Objectives:Refresh()
	if not self.panel then return end
	ApplyFonts()
	local border = {}
	for _, t in ipairs(self.panel.huiBorder or {}) do border[t] = true end
	local bgA, showBorder = self:Cfg("bg"), self:Cfg("border")
	-- En una textura SetAlpha ES el alfa de SetVertexColor (el grano TÁCTIL
	-- usa 0.06): guardamos el alfa original y lo multiplicamos
	self.baseAlpha = self.baseAlpha or setmetatable({}, { __mode = "k" })
	local base = self.baseAlpha
	for _, r in ipairs({ self.panel:GetRegions() }) do
		if r.GetObjectType and r:GetObjectType() == "Texture" and not self.headerRegions[r] then
			if not base[r] then base[r] = r:GetAlpha() end
			r:SetAlpha(base[r] * (border[r] and (showBorder and 1 or 0) or bgA))
		end
	end
	local show = self:Cfg("header")
	for _, r in ipairs(self.headerText) do r:SetShown(show) end
end

function Objectives:Enable()
	-- Fuera de combate: el tracker tiene botones seguros
	if InCombatLockdown() then
		local f = CreateFrame("Frame")
		f:RegisterEvent("PLAYER_REGEN_ENABLED")
		f:SetScript("OnEvent", function(self)
			self:UnregisterAllEvents()
			Objectives:Enable()
		end)
		return
	end

	if ObjectiveTrackerFrame then
		self:Build()
	else
		-- Por si el tracker se carga más tarde
		local f = CreateFrame("Frame")
		f:RegisterEvent("ADDON_LOADED")
		f:SetScript("OnEvent", function(self, _, name)
			if name == "Blizzard_ObjectiveTracker" and ObjectiveTrackerFrame then
				self:UnregisterAllEvents()
				Objectives:Build()
			end
		end)
	end
end
