-- Enso · OT-1 Objectives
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
local sections = {} -- secciones ya vestidas, para repintarlas al cambiar un ajuste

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
Objectives.DEFAULTS = { font = 1, titleFont = 1, bg = 1, border = true, header = true, bars = true, strip = true }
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

-- Avance que dice el texto de un objetivo («3/8 Colmillos», «Oro: 1.250/2.000»)
-- → lleva, total. nil si no hay números, si es de uno solo o si ya está.
function Objectives.Progress(text)
	if issecretvalue and issecretvalue(text) then return end
	if type(text) ~= "string" then return end
	text = text:gsub("|c%x%x%x%x%x%x%x%x", "") -- el color no es un número
	local a, b = text:match("(%d[%d%.,]*)%s*/%s*(%d[%d%.,]*)")
	if not a then return end
	a, b = tonumber((a:gsub("[%.,]", ""))), tonumber((b:gsub("[%.,]", "")))
	if not (a and b) or b <= 1 or a >= b then return end
	return a, b
end

-- Barra fina bajo la línea, en el hueco de 4 px que Blizzard deja entre
-- líneas: no cambia ninguna medida. Las líneas se reutilizan, así que se
-- vuelve a decidir en cada pasada.
local lineBars = setmetatable({}, { __mode = "k" })
function Objectives:LineBar(line)
	local bar = lineBars[line]
	local n, total
	if line.Text and not line.progressBar and self:Cfg("bars") then
		n, total = self.Progress(line.Text:GetText())
	end
	if not n then
		if bar then bar:Hide() end
		return bar
	end
	if not bar then
		bar = CreateFrame("StatusBar", nil, line)
		lineBars[line] = bar
		bar:SetHeight(2)
		bar:SetPoint("TOPLEFT", line.Text, "BOTTOMLEFT", 0, -1)
		bar:SetPoint("TOPRIGHT", line, "BOTTOMRIGHT", -4, -1)
		bar:SetStatusBarTexture(M.white)
		local track = bar:CreateTexture(nil, "BACKGROUND")
		track:SetAllPoints()
		track:SetTexture(M.white)
		track:SetVertexColor(C.dim[1], C.dim[2], C.dim[3], 0.25)
	end
	bar:SetStatusBarColor(C.accent[1], C.accent[2], C.accent[3], 0.9)
	bar:SetMinMaxValues(0, total)
	bar:SetValue(n)
	bar:Show()
	return bar
end

-- Franja a la izquierda de la misión, entre su icono y el título: verde si ya
-- se puede entregar, del acento si es la que sigues, discreta si no.
local strips = setmetatable({}, { __mode = "k" })
function Objectives:BlockStrip(block)
	local t = strips[block]
	if not (block.HeaderText and self:Cfg("strip")) then
		if t then t:Hide() end
		return t
	end
	if not t then
		t = block:CreateTexture(nil, "ARTWORK")
		strips[block] = t
		t:SetTexture(M.white)
		t:SetWidth(HUI.isAlegre and 3 or 2)
		t:SetPoint("TOPLEFT", block, "TOPLEFT", -5, 0)
		t:SetPoint("BOTTOMLEFT", block, "BOTTOMLEFT", -5, 0)
	end
	t:SetVertexColor(unpack(block.poiIsComplete and C.led or block.poiIsSuperTracked and C.accent or C.border))
	t:Show()
	return t
end

local function ColorBlockHeader(block)
	if block.HeaderText then
		block.HeaderText:SetTextColor(unpack(block.isHighlighted and C.accent or block.poiIsComplete and C.led or C.text))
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
		for _, line in pairs(block.usedLines) do
			StyleLine(line)
			Objectives:LineBar(line)
		end
	end
	Objectives:BlockStrip(block)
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

-- Barras del propio juego (avance en % y cuentas atrás): plana, del acento y
-- con nuestra letra. Mismo tamaño, valor y sitio que las de Blizzard.
local barDone = setmetatable({}, { __mode = "k" })
local function StyleGameBar(frame)
	local bar = frame.Bar
	if not bar then return end
	if not barDone[bar] then
		barDone[bar] = true
		for _, t in ipairs({ bar:GetRegions() }) do
			if t:IsObjectType("Texture") and t ~= bar:GetStatusBarTexture() and t ~= bar.Icon then HUI:ClearTexture(t) end
		end
		bar:SetStatusBarTexture(M.white)
		local track = bar:CreateTexture(nil, "BACKGROUND", nil, -8)
		track:SetAllPoints()
		track:SetTexture(M.white)
		track:SetVertexColor(unpack(C.bgHi))
		HUI:CreateBorder(bar)
		local label = bar.Label or frame.Label
		if label then label:SetFont(M.fontBold, HUI:FS(10), "") end
	end
	bar:SetStatusBarColor(C.accent[1], C.accent[2], C.accent[3], 0.6)
end

-- Se llama cada vez que una sección termina de colocar sus misiones
local function OnModuleLayout(module)
	for _, bars in ipairs({ module.usedProgressBars or {}, module.usedTimerBars or {} }) do
		for _, frame in pairs(bars) do StyleGameBar(frame) end
	end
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
	sections[#sections + 1] = module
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
	-- y un trazo del acento donde empieza
	local mark = header:CreateTexture(nil, "ARTWORK")
	mark:SetTexture(M.white)
	mark:SetVertexColor(unpack(C.accent))
	mark:SetSize(28, HUI.isAlegre and 3 or 2)
	mark:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 4, 2)
	-- POP: además, un velo del acento que se apaga hacia la derecha
	if HUI.isAlegre and mark.SetGradient and CreateColor then
		local r, g, b = C.accent[1], C.accent[2], C.accent[3]
		local veil = header:CreateTexture(nil, "BACKGROUND")
		veil:SetTexture(M.white)
		veil:SetPoint("TOPLEFT", header, "TOPLEFT", 4, -2)
		veil:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", -4, 2)
		veil:SetGradient("HORIZONTAL", CreateColor(r, g, b, 0.22), CreateColor(r, g, b, 0))
	end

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
	self.count:SetText(format("%d", n))
	self.led:SetState(n > 0 and "on" or "off")
	-- Las que ya puedes entregar, en verde
	local done = 0
	if C_QuestLog.GetQuestIDForQuestWatchIndex and C_QuestLog.IsComplete then
		for i = 1, n do
			local id = C_QuestLog.GetQuestIDForQuestWatchIndex(i)
			if id and C_QuestLog.IsComplete(id) then done = done + 1 end
		end
	end
	self.ready:SetText(format("%d", done))
	local show = done > 0 and self:Cfg("header")
	self.ready:SetShown(show)
	self.readyIcon:SetShown(show)
end

-- Al arrastrarlo en el Modo Edición el juego puede dejarlo sin ningún anclaje, y
-- entonces falla su propio código (2026-12-29): se le pone donde se soltó.
-- SetPointBase es el SetPoint del juego, sin lo que le añade el Modo Edición.
function Objectives.KeepAnchor(tracker)
	local from, last
	local function Rect() -- borde derecho y techo, en unidades de UIParent
		local l, b, w, h = HUI:ScreenRect(tracker)
		if l then return { x = l + w, y = b + h } end
	end
	local function Cursor()
		local s = UIParent:GetEffectiveScale()
		local x, y = GetCursorPosition()
		return x / s, y / s
	end
	if tracker.OnEditModeEnter then hooksecurefunc(tracker, "OnEditModeEnter", function() last = Rect() end) end
	hooksecurefunc(tracker, "StartMoving", function()
		from = Rect() or last
		if from then from.cx, from.cy = Cursor() end
	end)
	hooksecurefunc(tracker, "StopMovingOrSizing", function()
		local at = from
		from = nil
		if tracker:GetNumPoints() > 0 then
			last = Rect() or last
			return
		end
		if not at or InCombatLockdown() then return end
		local s, x, y = HUI.RelScale(tracker), Cursor()
		last = { x = at.x + x - at.cx, y = at.y + y - at.cy }
		local set = tracker.SetPointBase or tracker.SetPoint
		set(tracker, "TOPRIGHT", UIParent, "TOPRIGHT", (last.x - UIParent:GetWidth()) / s, (last.y - UIParent:GetHeight()) / s)
	end)
end

function Objectives:Build()
	local tracker = ObjectiveTrackerFrame
	local header = tracker.Header

	ApplyFonts(true)
	if ObjectiveTrackerManager and ObjectiveTrackerManager.SetTextSize then
		hooksecurefunc(ObjectiveTrackerManager, "SetTextSize", function() ApplyFonts(true) end)
	end

	self.KeepAnchor(tracker)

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

	-- Cabecera propia "● OBJECTIVES ........ ✓ 1  7 [^]"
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
	-- «✓ 1» a la izquierda del total
	self.ready = HUI:CreateText(panel, 10, C.led, true)
	self.ready:SetPoint("RIGHT", count, "LEFT", -8, 0)
	self.readyIcon = HUI:CreateIcon(panel, "check", 10, C.led, "OVERLAY")
	self.readyIcon:SetPoint("RIGHT", self.ready, "LEFT", -2, 0)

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
	self:Refresh()

	-- Blizzard se refresca con una copia de Update guardada al cargar: engancharse
	-- a Update no sirve. UpdateHeaderPosition es lo último que llama, por su nombre.
	if self.who == "ENSO" then
		if tracker.UpdateHeaderPosition then
			hooksecurefunc(tracker, "UpdateHeaderPosition", self.Tidy)
		else
			local soon
			for _, m in ipairs(tracker.modules or {}) do
				if m.EndLayout then
					hooksecurefunc(m, "EndLayout", function()
						if soon then return end
						soon = true
						C_Timer.After(0, function() soon = nil Objectives.Tidy() end)
					end)
				end
			end
		end
		self.Tidy()
	end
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
	self:UpdateCount()
	for _, module in ipairs(sections) do OnModuleLayout(module) end
end

---------------------------------------------------------------------------
-- Quién muestra las misiones (2026-12-27): ENSO = lista propia (QuestList), con
-- la piel en las demás secciones · SKIN = todo de Blizzard con la piel ·
-- BLIZZARD = sin tocar nada. Con otro addon de misiones activo, sin tocar.
---------------------------------------------------------------------------
local function Loaded(name)
	if C_AddOns and C_AddOns.IsAddOnLoaded then return C_AddOns.IsAddOnLoaded(name) and true or false end
	return IsAddOnLoaded and IsAddOnLoaded(name) and true or false
end
function Objectives:Who()
	local QC = ns.QuestCore
	if not QC then return "SKIN" end
	local other = QC.OtherTracker(Loaded)
	if other then return "BLIZZARD", other end
	return QC.Get(HUI.db.objectives, HUI.look, "who")
end

-- Con la lista propia, las misiones de Blizzard se llevan fuera de la pantalla
-- y las demás secciones (mazmorra, eventos, logros...) suben debajo de ella.
-- Solo posición y transparencia: ni un campo suyo ni una función de
-- actualización, que contaminaría su código (acciones bloqueadas en combate).
-- Se colocan por coordenadas y no ancladas a la lista: una sección con botones
-- seguros la dejaría protegida.
-- Además de esas dos, se van las que la lista cubra en cada momento (QL.taken), y
-- vuelven cuando deja de hacerlo.
local OUT = { QuestObjectiveTracker = true, CampaignQuestObjectiveTracker = true }
local gone = {}
local function Fixed(f) return InCombatLockdown() and f.IsProtected and f:IsProtected() end
function Objectives.Tidy()
	local tracker, QL = ObjectiveTrackerFrame, ns.QuestList
	if not (tracker and tracker.modules and QL and QL.view) then return end
	local out = {}
	for _, names in ipairs({ OUT, QL.taken or {} }) do
		for name in pairs(names) do if _G[name] then out[_G[name]] = true end end
	end
	-- El panel de un evento puede llegar después que su etapa: se decide otra vez
	if ns.QuestData.OwnPanel() ~= QL.panel then QL:Queue() end
	-- Forever pinta el tiempo de las misiones en un marco suyo, justo detrás de la lista
	local timer = QuestTimerFrame
	if timer then
		timer:SetAlpha(0)
		timer:ClearAllPoints()
		timer:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", -5000, 0)
	end
	local collapsed = tracker:IsCollapsed()
	local x, y = QL:Bottom()
	local prev
	for _, m in ipairs(tracker.modules) do
		if gone[m] and not out[m] then
			gone[m] = nil
			m:SetAlpha(1)
		end
		if out[m] then
			gone[m] = true
			m:SetAlpha(0)
			if not Fixed(m) then
				m:ClearAllPoints()
				m:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", -5000, 0)
			end
		elseif x and m:IsShown() and not Fixed(m) then
			m:ClearAllPoints()
			if prev then
				m:SetPoint("TOPRIGHT", prev, "BOTTOMRIGHT", 0, -10)
			else
				local s = HUI.RelScale(m)
				m:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", x / s, y / s - 12)
			end
			prev = m
		end
	end
	-- Su cabecera sobra, salvo plegado: su botón es lo único que lo abre
	local header = tracker.Header
	if Objectives.panel then Objectives.panel:SetAlpha(0) end
	header:SetAlpha(collapsed and 1 or 0)
	if header.MinimizeButton then header.MinimizeButton:EnableMouse(collapsed and true or false) end
	if collapsed and x and not Fixed(header) then
		-- (mismo punto que usa Blizzard: así lo suyo lo reemplaza sin más)
		local s = HUI.RelScale(header)
		header:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / s - header:GetWidth(), y / s - 12)
	end
end

function Objectives:Enable()
	local who, other = self:Who()
	self.who, self.other = who, other
	if who == "BLIZZARD" then return end
	if who == "ENSO" then ns.QuestList:Enable(self.Tidy) end
	self:Skin()
end

function Objectives:Skin()
	-- Fuera de combate: el tracker tiene botones seguros
	if InCombatLockdown() then
		local f = CreateFrame("Frame")
		f:RegisterEvent("PLAYER_REGEN_ENABLED")
		f:SetScript("OnEvent", function(self)
			self:UnregisterAllEvents()
			Objectives:Skin()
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
