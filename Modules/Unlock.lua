-- HardwareUI · UM-1 UNLOCK MODE
--
--  ● UM-1 UNLOCK MODE
--  [GRID] [SNAP] [MAGNET] [GRID 16] [UNDO] [RESET ALL]  [A][B][C]   [ LOCK ]
--  SELECTED  UF-1 · UNIT FRAMES   SCALE [-] 1.00 [+]  OPACITY [-] 1.00 [+]  [HIDE] [RESET]
--  LAYOUT [CENTERED][HEALER][FOCUS][COMPACT][WINGS]       [CENTER H][CENTER V]
--  ARRASTRA · RUEDA = ESCALA · FLECHAS = MOVER (SHIFT = REJILLA) · CTRL+Z = DESHACER · ESC = TERMINAR
--
-- Imán (Core.lua: HUI:Magnet): al arrastrar se ven guías con el borde o el
-- centro del panel más cercano y al soltar se alinea ahí (Alt = sin ajuste).
-- Distribuciones (Modules/Arrange.lua): ordenan los paneles que tengas activos.
--
-- La lógica (perfiles, escala, opacidad, deshacer, ajuste) vive en Core.lua;
-- aquí está la interfaz, la cuadrícula y los atajos de teclado.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local UM = HUI:NewModule("Unlock")

local GRID_SIZES = { 8, 16, 32 }

---------------------------------------------------------------------------
-- Botón plano
---------------------------------------------------------------------------
local function Button(parent, text, w, onClick)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(w, 20)
	b.bg = HUI:CreateBackground(b, C.bgHi)
	HUI:CreateBorder(b)
	b.led = HUI:CreateLED(b, 4)
	b.led:SetPoint("LEFT", 5, 0)
	b.led:Hide()
	b.text = HUI:CreateText(b, 9, C.text, true)
	b.text:SetPoint("CENTER")
	b.text:SetText(text)
	b:SetScript("OnClick", onClick)
	b:SetScript("OnEnter", function(self) self.bg:SetVertexColor(0.22, 0.22, 0.2, 1) end)
	b:SetScript("OnLeave", function(self) self.bg:SetVertexColor(unpack(self.active and { 0.18, 0.3, 0.2, 1 } or C.bgHi)) end)
	function b:SetActive(on)
		self.active = on
		self.led:SetShown(on ~= nil)
		self.led:SetState(on and "on" or "off")
		self.bg:SetVertexColor(unpack(on and { 0.18, 0.3, 0.2, 1 } or C.bgHi))
	end
	return b
end

---------------------------------------------------------------------------
-- Cuadrícula a pantalla completa (por debajo de toda la interfaz)
---------------------------------------------------------------------------
function UM:BuildGrid()
	if self.grid then
		for _, t in ipairs(self.grid.lines) do t:Hide() end
	else
		self.grid = CreateFrame("Frame", nil, UIParent)
		self.grid:SetAllPoints(UIParent)
		self.grid:SetFrameStrata("BACKGROUND")
		self.grid.lines = {}
	end
	local g = HUI.db.unlock.gridSize or 16
	local w, h = UIParent:GetWidth(), UIParent:GetHeight()
	local n = 0
	local function Line(vertical, offset, center)
		n = n + 1
		local t = self.grid.lines[n]
		if not t then
			t = self.grid:CreateTexture(nil, "BACKGROUND")
			t:SetTexture(M.white)
			self.grid.lines[n] = t
		end
		t:ClearAllPoints()
		if vertical then
			t:SetPoint("TOP", self.grid, "TOPLEFT", offset, 0)
			t:SetPoint("BOTTOM", self.grid, "BOTTOMLEFT", offset, 0)
			HUI:Px(t, true, 1)
		else
			t:SetPoint("LEFT", self.grid, "BOTTOMLEFT", 0, offset)
			t:SetPoint("RIGHT", self.grid, "BOTTOMRIGHT", 0, offset)
			HUI:Px(t, false, 1)
		end
		if center then t:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.5)
		else t:SetVertexColor(C.ink[1], C.ink[2], C.ink[3], 0.06) end
		t:Show()
	end
	-- Líneas desde el centro hacia fuera, para que la cruz quede centrada
	local cx, cy = w / 2, h / 2
	for x = cx % g, w, g do Line(true, x, math.abs(x - cx) < 0.5) end
	for y = cy % g, h, g do Line(false, y, math.abs(y - cy) < 0.5) end
	self.grid:SetShown(not HUI.db.locked and HUI.db.unlock.grid)
end

---------------------------------------------------------------------------
-- Panel de control
---------------------------------------------------------------------------
function UM:BuildPanel()
	local p = HUI:CreatePanel("HardwareUI_Unlock", UIParent, { code = "UM-1", title = "Unlock mode", width = 790, height = 124 })
	p:SetFrameStrata("DIALOG")
	p:SetPoint("TOP", UIParent, "TOP", 0, -70)
	p:EnableMouse(true)
	p:SetMovable(true)
	p:RegisterForDrag("LeftButton")
	p:SetScript("OnDragStart", p.StartMoving)
	p:SetScript("OnDragStop", p.StopMovingOrSizing)
	p:SetClampedToScreen(true)
	self.panel = p

	local u = HUI.db.unlock
	local x = 8
	local function Row1(b, gap)
		b:SetPoint("TOPLEFT", p, "TOPLEFT", x, -26)
		x = x + b:GetWidth() + (gap or 4)
		return b
	end

	self.bGrid = Row1(Button(p, "GRID", 54, function()
		u.grid = not u.grid
		UM:BuildGrid()
		UM:Refresh()
	end))
	self.bSnap = Row1(Button(p, "SNAP", 54, function()
		u.snap = not u.snap
		UM:Refresh()
	end))
	self.bMagnet = Row1(Button(p, L["IMÁN"], 64, function()
		u.magnet = u.magnet == false
		UM:Refresh()
	end))
	self.bSize = Row1(Button(p, "GRID 16", 62, function()
		local idx = 1
		for i, v in ipairs(GRID_SIZES) do if v == u.gridSize then idx = i end end
		u.gridSize = GRID_SIZES[idx % #GRID_SIZES + 1]
		UM:BuildGrid()
		UM:Refresh()
	end))
	self.bUndo = Row1(Button(p, "UNDO", 54, function() HUI:Undo() end))
	self.bReset = Row1(Button(p, "RESET ALL", 72, function()
		StaticPopup_Show("HARDWAREUI_RESET_ALL")
	end), 10)

	self.bLayouts = {}
	for _, n in ipairs(HUI.LAYOUT_NAMES) do
		self.bLayouts[n] = Row1(Button(p, n, 26, function() HUI:SetLayout(n) end))
	end

	local lock = Button(p, "LOCK", 84, function() UM:Finish() end)
	lock:SetPoint("TOPRIGHT", p, "TOPRIGHT", -8, -26)
	lock.bg:SetVertexColor(0.2, 0.55, 0.28, 1)
	lock:SetScript("OnLeave", function(self) self.bg:SetVertexColor(0.2, 0.55, 0.28, 1) end)

	-- Fila 2: panel seleccionado
	local sel = HUI:CreateText(p, 8, C.dim)
	sel:SetPoint("TOPLEFT", p, "TOPLEFT", 8, -56)
	sel:SetText("SELECTED")
	self.selName = HUI:CreateText(p, 9, C.text, true)
	self.selName:SetPoint("LEFT", sel, "RIGHT", 6, 0)
	self.selName:SetWidth(150)
	self.selName:SetJustifyH("LEFT")

	local function Stepper(label, xPos, onMinus, onPlus)
		local l = HUI:CreateText(p, 8, C.dim)
		l:SetPoint("TOPLEFT", p, "TOPLEFT", xPos, -56)
		l:SetText(label)
		local minus = Button(p, "-", 20, onMinus)
		minus:SetPoint("LEFT", l, "RIGHT", 6, 0)
		local v = HUI:CreateText(p, 9, C.text, true)
		v:SetPoint("LEFT", minus, "RIGHT", 6, 0)
		v:SetWidth(30)
		local plus = Button(p, "+", 20, onPlus)
		plus:SetPoint("LEFT", v, "RIGHT", 6, 0)
		return v
	end
	self.vScale = Stepper("SCALE", 230,
		function() HUI:AdjustScale(HUI.selected, -0.05) end,
		function() HUI:AdjustScale(HUI.selected, 0.05) end)
	self.vAlpha = Stepper("OPACITY", 372,
		function() HUI:AdjustAlpha(HUI.selected, -0.1) end,
		function() HUI:AdjustAlpha(HUI.selected, 0.1) end)
	self.bHide = Button(p, "HIDE", 50, function() HUI:ToggleHidden(HUI.selected) end)
	self.bHide:SetPoint("TOPRIGHT", p, "TOPRIGHT", -64, -52)
	local reset = Button(p, "RESET", 50, function() HUI:ResetFrame(HUI.selected) end)
	reset:SetPoint("TOPRIGHT", p, "TOPRIGHT", -8, -52)

	-- Fila 3: distribuciones y centrado del panel seleccionado
	local lay = HUI:CreateText(p, 8, C.dim)
	lay:SetPoint("TOPLEFT", p, "TOPLEFT", 8, -84)
	lay:SetText(L["DISTRIBUCIÓN"])
	local px = lay
	for _, def in ipairs(HUI.ARRANGE_PRESETS or {}) do
		local b = Button(p, L[def.label], 66, function()
			StaticPopup_Show("HARDWAREUI_ARRANGE", L[def.label], nil, def.id)
		end)
		b:SetPoint("LEFT", px, "RIGHT", 6, 0)
		b:SetScript("OnEnter", function(self)
			self.bg:SetVertexColor(0.22, 0.22, 0.2, 1)
			GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
			GameTooltip:SetText(L[def.label], 1, 1, 1)
			GameTooltip:AddLine(L[def.tip], nil, nil, nil, true)
			GameTooltip:Show()
		end)
		b:HookScript("OnLeave", function() GameTooltip:Hide() end)
		px = b
	end
	local cv = Button(p, L["CENTRAR V"], 70, function() HUI:CenterFrame(HUI.selected, "V") end)
	cv:SetPoint("TOPRIGHT", p, "TOPRIGHT", -8, -80)
	local ch = Button(p, L["CENTRAR H"], 70, function() HUI:CenterFrame(HUI.selected, "H") end)
	ch:SetPoint("RIGHT", cv, "LEFT", -4, 0)
	-- Alinear todo: centra, iguala parejas y filas (Modules/Arrange.lua)
	local tidy = Button(p, L["ALINEAR TODO"], 96, function() if HUI.Tidy then HUI:Tidy() end end)
	tidy:SetPoint("RIGHT", ch, "LEFT", -10, 0)
	tidy.bg:SetVertexColor(C.accent[1] * 0.45, C.accent[2] * 0.45, C.accent[3] * 0.45, 1)
	tidy:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
		GameTooltip:SetText(L["ALINEAR TODO"], 1, 1, 1)
		GameTooltip:AddLine(L["Deja exacto lo que colocaste: centra lo que está cerca del centro, iguala las parejas izquierda/derecha, alinea las filas y centra el Cooldown Manager entre UF-1 y UF-2. Ctrl+Z deshace."], nil, nil, nil, true)
		GameTooltip:Show()
	end)
	tidy:SetScript("OnLeave", function(self)
		self.bg:SetVertexColor(C.accent[1] * 0.45, C.accent[2] * 0.45, C.accent[3] * 0.45, 1)
		GameTooltip:Hide()
	end)

	-- Al terminar, si moviste algo: ¿alinear antes de bloquear?
	StaticPopupDialogs.HARDWAREUI_TIDY = {
		text = L["|cffff2a1aHardwareUI|r\n\n¿Centrar y alinear todo lo que colocaste?\n(centra lo que está cerca del centro, iguala las parejas izquierda/derecha, alinea las filas y centra el Cooldown Manager · Ctrl+Z deshace)"],
		button1 = L["ALINEAR Y TERMINAR"], button2 = L["SOLO TERMINAR"], button3 = L["SEGUIR EDITANDO"],
		OnAccept = function() if HUI.Tidy then HUI:Tidy() end HUI:SetLocked(true) end,
		OnCancel = function(_, _, reason) if reason ~= "timeout" then HUI:SetLocked(true) end end,
		OnAlt = function() end,
		timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
	}
	-- Cuenta lo que se mueve en esta sesión del modo mover
	hooksecurefunc(HUI, "CaptureUndo", function() UM.edits = (UM.edits or 0) + 1 end)
	hooksecurefunc(HUI, "CaptureUndoBatch", function() UM.edits = (UM.edits or 0) + 1 end)

	-- Coordenadas del panel elegido en una cajita PEGADA a él (encima, o
	-- debajo si no cabe): X = su centro respecto al centro de la pantalla,
	-- Y = su base desde abajo (unidades de la interfaz). Se escriben: Enter
	-- aplica (Ctrl+Z deshace), Tab pasa a la otra, Esc deja como estaba.
	local cb = CreateFrame("Frame", "HardwareUI_UnlockCoords", UIParent)
	cb:SetFrameStrata("DIALOG")
	cb:SetFrameLevel(200)
	cb:SetSize(236, 30)
	cb:SetClampedToScreen(true)
	cb:EnableMouse(true)
	local cbg = cb:CreateTexture(nil, "BACKGROUND")
	cbg:SetAllPoints()
	cbg:SetTexture(M.white)
	cbg:SetVertexColor(0.03, 0.04, 0.05, 0.92)
	HUI:CreateBorder(cb)
	cb:Hide()
	self.coord = cb
	local function Coord(label, x)
		local l = HUI:CreateText(cb, 11, C.accent, true)
		l:SetPoint("LEFT", cb, "LEFT", x, 0)
		l:SetText(label)
		local e = CreateFrame("EditBox", nil, cb)
		e:SetSize(78, 22)
		e:SetPoint("LEFT", l, "RIGHT", 6, 0)
		e:SetAutoFocus(false)
		e:SetFont(M.fontBold, HUI:FS(12), "")
		e:SetTextColor(1, 1, 1)
		e:SetJustifyH("CENTER")
		e:SetMaxLetters(6)
		local bg = e:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints()
		bg:SetTexture(M.white)
		bg:SetVertexColor(1, 1, 1, 0.08)
		HUI:CreateBorder(e)
		e:SetScript("OnEnterPressed", function(self)
			self:ClearFocus()
			UM:ApplyCoords()
		end)
		e:SetScript("OnTabPressed", function(self)
			UM:ApplyCoords()
			local other = (self == UM.eX) and UM.eY or UM.eX
			other:SetFocus()
		end)
		e:SetScript("OnEscapePressed", function(self)
			self:ClearFocus()
			UM:RefreshCoords()
		end)
		e:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
		e:SetScript("OnEditFocusLost", function(self) self:HighlightText(0, 0) end)
		return e
	end
	self.eX = Coord("X", 10)
	self.eY = Coord("Y", 124)
	cb:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:SetText(L["POSICIÓN"], 1, 1, 1)
		GameTooltip:AddLine(L["X: centro del panel desde el centro de la pantalla. Y: su base desde abajo."], nil, nil, nil, true)
		GameTooltip:AddLine(L["ENTER = APLICAR · TAB = SIGUIENTE · ESC = DEJAR"], nil, nil, nil, true)
		GameTooltip:Show()
	end)
	cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
	for _, fn in ipairs({ "Nudge", "PlaceFrame", "CenterFrame", "Undo", "ResetFrame" }) do
		if HUI[fn] then hooksecurefunc(HUI, fn, function() UM:RefreshCoords() end) end
	end

	local hint = HUI:CreateText(p, 7, C.dim)
	hint:SetPoint("BOTTOM", p, "BOTTOM", 0, 6)
	hint:SetText(L["ARRASTRA · RUEDA = ESCALA · FLECHAS = MOVER (SHIFT = REJILLA) · ALT = SIN AJUSTE · CTRL+Z = DESHACER · ESC = TERMINAR"])

	StaticPopupDialogs.HARDWAREUI_ARRANGE = {
		text = L["|cffff2a1aHardwareUI|r\n\n¿Ordenar los paneles con la distribución %s?\n(se aplica al perfil activo · Ctrl+Z deshace)"],
		button1 = YES, button2 = NO,
		OnAccept = function(_, id) HUI:Arrange(id) end,
		timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
	}

	-- Atajos de teclado (solo mientras está abierto)
	p:SetScript("OnKeyDown", function(self, key)
		local consumed = true
		local sel = HUI.selected
		local step = IsShiftKeyDown() and (HUI.db.unlock.gridSize or 16) or 1
		if key == "ESCAPE" then
			UM:Finish()
		elseif key == "Z" and IsControlKeyDown() then
			HUI:Undo()
		elseif key == "LEFT" and sel then HUI:Nudge(sel, -step, 0)
		elseif key == "RIGHT" and sel then HUI:Nudge(sel, step, 0)
		elseif key == "UP" and sel then HUI:Nudge(sel, 0, step)
		elseif key == "DOWN" and sel then HUI:Nudge(sel, 0, -step)
		else
			consumed = false
		end
		if not InCombatLockdown() then self:SetPropagateKeyboardInput(not consumed) end
	end)

	StaticPopupDialogs.HARDWAREUI_RESET_ALL = {
		text = L["|cffff2a1aHardwareUI|r\n\n¿Restablecer posición, escala y opacidad de TODOS los paneles en este perfil?"],
		button1 = YES, button2 = NO,
		OnAccept = function() HUI:ResetAll() end,
		timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
	}
	p:Hide()
end

-- LOCK / ESC: si moviste algo, preguntar si alinear antes de bloquear
function UM:Finish()
	if (self.edits or 0) > 0 and not InCombatLockdown() then
		StaticPopup_Show("HARDWAREUI_TIDY")
	else
		HUI:SetLocked(true)
	end
end

function UM:Refresh()
	if not self.panel then return end
	local u, l = HUI.db.unlock, HUI.layout
	self.bGrid:SetActive(u.grid)
	self.bSnap:SetActive(u.snap)
	self.bMagnet:SetActive(u.magnet ~= false)
	self.bSize.text:SetText("GRID " .. (u.gridSize or 16))
	for n, b in pairs(self.bLayouts) do b:SetActive(n == HUI.layoutName) end
	self.bUndo.text:SetTextColor(unpack(#HUI.undo > 0 and C.text or C.dim))

	local f = HUI.selected
	if f then
		local key = f.huiKey
		self.selName:SetText(HUI:ShowLabel(f.huiLabel or key))
		self.vScale:SetFormattedText("%.2f", l.scales[key] or 1)
		self.vAlpha:SetFormattedText("%.2f", l.alphas[key] or 1)
		self.bHide.text:SetText(l.hidden[key] and "SHOW" or "HIDE")
	else
		self.selName:SetText(L["— haz clic en un panel —"])
		self.vScale:SetText("---")
		self.vAlpha:SetText("---")
		self.bHide.text:SetText("HIDE")
	end
	self:RefreshCoords()
end

-- Coordenadas del panel elegido (sin pisar lo que se está escribiendo)
function UM:Coords(f)
	local l, b, w = HUI:ScreenRect(f)
	if not l then return end
	return math.floor(l + w / 2 - UIParent:GetWidth() / 2 + 0.5), math.floor(b + 0.5)
end

function UM:RefreshCoords()
	local cb = self.coord
	if not (self.panel and cb) then return end
	local f = HUI.selected
	if HUI.db.locked or not f or f.huiDock or not f:IsShown() then
		if self.eX:HasFocus() then self.eX:ClearFocus() end
		if self.eY:HasFocus() then self.eY:ClearFocus() end
		cb:Hide()
		return
	end
	local x, y = self:Coords(f)
	if not x then cb:Hide() return end
	-- encima del panel; si no cabe, debajo
	local l, b, w, h = HUI:ScreenRect(f)
	cb:ClearAllPoints()
	if b + h + 40 < UIParent:GetHeight() then
		cb:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", l + w / 2, b + h + 6)
	else
		cb:SetPoint("TOP", UIParent, "BOTTOMLEFT", l + w / 2, b - 6)
	end
	if not self.eX:HasFocus() then self.eX:SetText(tostring(x)) end
	if not self.eY:HasFocus() then self.eY:SetText(tostring(y)) end
	cb:Show()
end

function UM:ApplyCoords()
	local f = HUI.selected
	if not f or f.huiDock then return end
	if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
	local cx, cy = self:Coords(f)
	if not cx then return end
	local function Num(box, cur)
		local t = (box:GetText() or ""):gsub(",", "."):gsub("%s", "")
		return tonumber(t) or cur
	end
	local x, y = Num(self.eX, cx), Num(self.eY, cy)
	x, y = math.floor(x + 0.5), math.floor(y + 0.5)
	if x == cx and y == cy then return self:RefreshCoords() end
	HUI:CaptureUndo(f)
	HUI:PlaceFrame(f, "BOTTOM", x, y)
	self:RefreshCoords()
end

---------------------------------------------------------------------------
-- Guías del imán mientras se arrastra un panel
---------------------------------------------------------------------------
function UM:StartGuides(frame)
	if self.coord then self.coord:Hide() end
	if not self.guides then
		local g = CreateFrame("Frame", nil, UIParent)
		g:SetAllPoints(UIParent)
		g:SetFrameStrata("TOOLTIP")
		local function Line(vertical)
			local t = g:CreateTexture(nil, "OVERLAY")
			t:SetTexture(M.white)
			t:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.9)
			if vertical then HUI:Px(t, true, 1) else HUI:Px(t, false, 1) end
			t:Hide()
			return t
		end
		g.v, g.h = Line(true), Line(false)
		g:SetScript("OnUpdate", function(self, el)
			self.t = (self.t or 0) + el
			if self.t < 0.03 then return end
			self.t = 0
			local f = HUI.dragging
			if not f then return UM:StopGuides() end
			local l, b, w, h = HUI:ScreenRect(f)
			local _, _, gx, gy
			if l then _, _, gx, gy = HUI:Magnet(f, l, b, w, h) end
			self.v:SetShown(gx ~= nil)
			self.h:SetShown(gy ~= nil)
			if gx then
				self.v:ClearAllPoints()
				self.v:SetPoint("TOP", self, "TOPLEFT", gx, 0)
				self.v:SetPoint("BOTTOM", self, "BOTTOMLEFT", gx, 0)
			end
			if gy then
				self.h:ClearAllPoints()
				self.h:SetPoint("LEFT", self, "BOTTOMLEFT", 0, gy)
				self.h:SetPoint("RIGHT", self, "BOTTOMRIGHT", 0, gy)
			end
		end)
		self.guides = g
	end
	self.guides.t = 1
	self.guides:Show()
end

function UM:StopGuides()
	local g = self.guides
	if not g then return end
	g:Hide()
	g.v:Hide()
	g.h:Hide()
end

function UM:OnLockChanged(locked)
	if not locked then self.edits = 0 end
	if not self.panel then return end
	self.panel:SetShown(not locked)
	self.panel:EnableKeyboard(not locked)
	if self.grid then self.grid:SetShown(not locked and HUI.db.unlock.grid) end
	if not locked then self:BuildGrid() end
	self:Refresh()
end

function UM:Enable()
	self:BuildPanel()
	self:BuildGrid()
	-- Si empieza un combate en modo edición, se bloquea solo
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("PLAYER_REGEN_DISABLED")
	ev:RegisterEvent("UI_SCALE_CHANGED")
	ev:RegisterEvent("DISPLAY_SIZE_CHANGED")
	ev:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_DISABLED" then
			if not HUI.db.locked then HUI:SetLocked(true) end
		else
			UM:BuildGrid()
		end
	end)
	self:OnLockChanged(HUI.db.locked)
end
