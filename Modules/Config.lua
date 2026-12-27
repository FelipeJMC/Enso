-- Enso · HUB-1 Configuración
--
--  ● HUB-1 SETTINGS                                              [×]
--  ┌──────────┐ ┌─────────────────────────────────────────────────┐
--  │ GENERAL  │ │  (contenido de la sección)                       │
--  │ STYLE    │ │                                                  │
--  │ MODULES  │ │                                                  │
--  │ PROFILES │ │                                                  │
--  │ HELP     │ │                                                  │
--  └──────────┘ └─────────────────────────────────────────────────┘
--   cambios pendientes de recargar ●                    [RELOAD UI]
--
-- Se abre con /enso, /enso config, la tecla ⚙ de MN-1, el botón APPS del
-- minimapa o el engranaje del Drawer.

local ADDON, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local CF = HUI:NewModule("Config")

local W, H, NAV_W = 1340, 760, 168 -- (2026-12-08: más ancho y alto para que los diseñadores tengan sitio)
local HEADER_H = 58          -- cabecera grande (título + sección)
local CARD_PAD = 12          -- margen interior de cada recuadro
local CARD_GAP = 26          -- espacio extra entre recuadros
local CW = 640               -- ancho útil del contenido (dentro del recuadro)
local GREEN = { 0.2, 0.55, 0.28, 1 }
local CLEAR = { 0, 0, 0, 0 }

-- Contraste de capas (como un panel de hardware): ventana < recuadro < control.
-- Se calcula del tema activo, así vale también para los temas claros.
local function Mix(a, b, t)
	return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t, 1 }
end
-- Se calcula al construir la ventana (después de aplicar el tema guardado).
--
-- Estilo DUOTONO (2026-12-09, propuesta B): capas planas con bordes finos,
-- el ACENTO para lo elegido (relleno suave + contorno) y un segundo color
-- (violeta; verde azulado si el acento ya es morado) para los títulos de
-- sección y los botones principales. Sin relieve ni grano dentro de HUB-1.
local CARD, TRACK, SEL
local HB = {}
local function Palette()
	HB.win   = { 0.071, 0.075, 0.094, 0.97 } -- ventana
	HB.panel = { 0.090, 0.094, 0.118, 1 }    -- recuadros y barra lateral
	HB.ctl   = { 0.110, 0.114, 0.141, 1 }    -- botones
	HB.hover = { 0.150, 0.155, 0.192, 1 }    -- botón bajo el ratón
	HB.input = { 0.047, 0.051, 0.067, 1 }    -- casillas, carriles, buscador
	HB.line  = { 0.165, 0.173, 0.208, 1 }    -- bordes de recuadro
	HB.edge  = { 0.227, 0.235, 0.282, 1 }    -- bordes de control
	HB.track = { 0.173, 0.180, 0.220, 1 }    -- carril de los deslizadores
	local a = C.accent or { 1, 0.5, 0.1, 1 }
	local purple = a[3] > a[1] and a[3] > a[2] and a[1] > a[2]
	HB.second   = purple and { 0.184, 0.561, 0.525, 1 } or { 0.427, 0.329, 0.878, 1 }
	HB.secondLt = purple and { 0.498, 0.839, 0.800, 1 } or { 0.702, 0.639, 1.000, 1 }
	HB.accTint  = { a[1], a[2], a[3], 0.16 }
	-- ALEGRE: índigo más claro y redondeado; el segundo color es el propio
	-- acento (aclarado) y lo elegido va relleno del acento con texto blanco
	if HUI.isAlegre then
		HB.win   = { 0.106, 0.110, 0.153, 0.97 }
		HB.panel = { 0.133, 0.137, 0.200, 1 }
		HB.ctl   = { 0.149, 0.157, 0.220, 1 }
		HB.hover = { 0.200, 0.208, 0.294, 1 }
		HB.input = { 0.071, 0.075, 0.106, 1 }
		HB.line  = { 0.173, 0.180, 0.251, 1 }
		HB.edge  = { 0.227, 0.235, 0.322, 1 }
		HB.track = { 0.196, 0.204, 0.290, 1 }
		HB.second   = { a[1], a[2], a[3], 1 }
		HB.secondLt = Mix(a, { 1, 1, 1 }, 0.45)
		HB.accTint  = { a[1], a[2], a[3], 0.80 }
	end
	-- ESTELAR: capas azul marino, contornos cian (tenues en recuadros, más
	-- vivos en controles) y el acento (ámbar) para títulos, botones
	-- principales y lo elegido
	if HUI.isEstelar then
		local b = C.border
		HB.win   = { 0.020, 0.047, 0.090, 0.96 }
		HB.panel = { 0.031, 0.067, 0.122, 1 }
		HB.ctl   = { 0.043, 0.090, 0.157, 1 }
		HB.hover = { 0.067, 0.137, 0.224, 1 }
		HB.input = { 0.016, 0.035, 0.067, 1 }
		HB.line  = { b[1] * 0.40, b[2] * 0.40, b[3] * 0.40, 1 }
		HB.edge  = { b[1] * 0.70, b[2] * 0.70, b[3] * 0.70, 1 }
		HB.track = { b[1] * 0.25, b[2] * 0.25, b[3] * 0.25, 1 }
		HB.second   = { a[1], a[2], a[3], 1 }
		HB.secondLt = Mix(a, { 1, 1, 1 }, 0.35)
		HB.accTint  = { a[1], a[2], a[3], 0.16 }
	end
	CARD, TRACK, SEL = HB.panel, HB.input, HB.accTint
end
Palette()

-- Fondo y borde planos (sustituyen a los de Widgets en todo HUB-1): sin
-- color o con el de panel → recuadro; con el de botón → botón.
-- Texto de lo elegido: del acento (TÁCTICO) o blanco sobre el acento (ALEGRE)
local WHITE = { 1, 1, 1, 1 }
local function SelText() return HUI.isAlegre and WHITE or C.accent end
local function BG(frame, col)
	if col == nil or col == C.bg then col = HB.panel
	elseif col == C.bgHi then col = HB.ctl end
	return HUI:CreateBackground(frame, col)
end
local function BD(frame, col)
	return HUI:CreateBorder(frame, col or HB.line)
end
local function EdgeColor(frame, col)
	for _, l in ipairs(frame.huiBorder or {}) do l:SetVertexColor(unpack(col)) end
end

-- Búsqueda: minúsculas y sin tildes
local ACCENTS = { ["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ñ"] = "n", ["ü"] = "u",
	["Á"] = "a", ["É"] = "e", ["Í"] = "i", ["Ó"] = "o", ["Ú"] = "u", ["Ñ"] = "n", ["Ü"] = "u" }
local function Norm(str)
	return ((str or ""):gsub("\195[\128-\191]", ACCENTS):lower())
end
local function AddWords(parent, text)
	if parent and parent.words and text then parent.words[#parent.words + 1] = text end
end

---------------------------------------------------------------------------
-- Piezas
---------------------------------------------------------------------------
local function Button(parent, text, w, h, onClick)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(w, h or 20)
	b.bg = BG(b, HB.ctl)
	BD(b, HB.edge)
	b.text = HUI:CreateText(b, 9, C.text, true)
	b.text:SetPoint("CENTER")
	b.text:SetText(HUI:ShowLabel(text)) -- ALEGRE: nombres en vez de códigos
	AddWords(parent, text)
	b:SetScript("OnClick", function(self, ...) HUI:Sound("click") onClick(self, ...) end)
	-- SetColor(SEL) = elegido: relleno suave del acento, contorno y texto del
	-- acento (si después se pone otro color de texto, manda ese)
	function b:SetColor(col)
		self.col = col
		local sel = col == SEL
		self.bg:SetVertexColor(unpack(col or HB.ctl))
		if not self.huiEdgeOff then EdgeColor(self, sel and C.accent or self.edgeCol or HB.edge) end
		if sel then
			if HUI.isAlegre then self.text:SetTextColor(1, 1, 1, 1) else self.text:SetTextColor(unpack(C.accent)) end
		end
	end
	-- Botón principal (segundo color, relleno)
	function b:SetPrimary()
		self.edgeCol = HB.second
		self:SetColor(HB.second)
		self.text:SetTextColor(1, 1, 1, 1)
	end
	-- Botón de contorno del segundo color
	function b:SetOutline()
		self.edgeCol = HB.second
		self:SetColor(HB.ctl)
		self.text:SetTextColor(unpack(HB.secondLt))
	end
	b:SetScript("OnEnter", function(self)
		if self.col ~= SEL and self.col ~= HB.second then self.bg:SetVertexColor(unpack(HB.hover)) end
	end)
	b:SetScript("OnLeave", function(self) self.bg:SetVertexColor(unpack(self.col or HB.ctl)) end)
	return b
end

-- Interruptor ON/OFF (para las opciones SÍ / NO)
local function Toggle(parent, get, set)
	local row = {}
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(46, 20)
	b.bg = BG(b, HB.ctl)
	BD(b, HB.edge)
	local knob = HUI:CreateLED(b, 14) -- círculo (textura con máscara redonda)
	b.label = HUI:CreateText(b, 7, C.text, true)
	b:SetScript("OnClick", function()
		HUI:Sound("click")
		set(not get())
		row:Refresh()
	end)
	b:SetScript("OnEnter", function(self) EdgeColor(self, C.dim) end)
	b:SetScript("OnLeave", function(self) EdgeColor(self, self.on and C.accent or HB.edge) end)
	row.buttons = { b }
	function row:SetPoint(pt, rel, rp, ox, oy) b:SetPoint(pt, rel, rp, ox or 0, oy or 0) end
	function row:Refresh()
		local on = get() and true or false
		b.on = on
		-- Encendido: relleno del acento con el botón oscuro; apagado: hundido
		b.bg:SetVertexColor(unpack(on and C.accent or HB.input))
		EdgeColor(b, on and C.accent or HB.edge)
		knob:ClearAllPoints()
		knob:SetPoint(on and "RIGHT" or "LEFT", on and -3 or 3, 0)
		-- MINIMAL: el texto lleva borde negro; oscuro sobre el acento era una
		-- mancha negra → perilla y ON en blanco
		local onCol = HUI.isMinimal and { 1, 1, 1, 1 } or HB.input
		knob:SetVertexColor(unpack(on and onCol or C.dim))
		b.label:ClearAllPoints()
		b.label:SetPoint(on and "LEFT" or "RIGHT", on and 6 or -5, 0)
		b.label:SetText(on and "ON" or "OFF")
		if on then b.label:SetTextColor(unpack(onCol)) else b.label:SetTextColor(unpack(C.dim)) end
		if b.esBox then
			-- ESTELAR: casilla con esquinas cortadas; encendida, rellena de ámbar
			b.esFill:SetShown(on)
			b.label:ClearAllPoints()
			b.label:SetPoint("LEFT", b.esBox, "RIGHT", 6, 0)
			b.label:SetTextColor(unpack(on and C.text or C.dim))
		end
	end
	-- ESTELAR (tablero EstelarPaneles2): casilla en vez de interruptor
	if HUI.isEstelar then
		b.bg:SetAlpha(0)
		for _, l in ipairs(b.huiBorder or {}) do l:SetAlpha(0) end
		knob:Hide()
		local box = CreateFrame("Frame", nil, b)
		box:SetSize(18, 18)
		box:SetPoint("LEFT", 0, 0)
		local base = box:CreateTexture(nil, "BACKGROUND")
		base:SetAllPoints()
		HUI:Slice(base, "cham_s_fill.tga", 8)
		base:SetVertexColor(unpack(HB.input))
		local fill = box:CreateTexture(nil, "BORDER")
		fill:SetPoint("TOPLEFT", 3, -3)
		fill:SetPoint("BOTTOMRIGHT", -3, 3)
		HUI:Slice(fill, "cham_s_fill.tga", 8)
		fill:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 1)
		local edge = box:CreateTexture(nil, "ARTWORK")
		edge:SetAllPoints()
		HUI:Slice(edge, "cham_s_edge.tga", 8)
		edge:SetVertexColor(C.border[1], C.border[2], C.border[3], 1)
		b.esBox, b.esFill = box, fill
		HUI:SetFont(b.label, 9, true)
		b:HookScript("OnEnter", function() edge:SetVertexColor(0.61, 0.90, 1, 1) end)
		b:HookScript("OnLeave", function() edge:SetVertexColor(C.border[1], C.border[2], C.border[3], 1) end)
	end
	return row
end

-- Selector segmentado: { {value, label}, ... } dentro de un carril hundido;
-- la opción elegida se ve más clara. SÍ / NO se dibuja como interruptor.
local function Choice(parent, items, w, get, set)
	if #items == 2 and items[1][1] == true and items[2][1] == false
		and items[1][2] == L["SÍ"] and items[2][2] == "NO" then
		return Toggle(parent, get, set)
	end
	local row = { buttons = {} }
	local n = #items
	local track = CreateFrame("Frame", nil, parent)
	track:SetSize(n * w + (n - 1) * 4 + 4, 24)
	BG(track, HB.input)
	BD(track, HB.line)
	track.words = parent.words
	row.track = track
	local x = 0
	for _, it in ipairs(items) do
		local b = Button(track, it[2], w, 20, function()
			set(it[1])
			row:Refresh()
		end)
		b:SetPoint("TOPLEFT", 2 + x, -2)
		HUI:FitText(b.text, w - 4, 6) -- filas largas (FORMA): el texto no se sale
		b.huiEdgeOff = true -- contorno solo en la elegida
		for _, l in ipairs(b.huiBorder) do l:Hide() end
		b.value = it[1]
		row.buttons[#row.buttons + 1] = b
		x = x + w + 4
	end
	-- Mismo punto que antes ocupaba el primer botón
	function row:SetPoint(pt, rel, rp, ox, oy)
		track:SetPoint(pt, rel, rp, (ox or 0) - 2, (oy or 0) + 2)
	end
	function row:SetShown(v) track:SetShown(v) end
	function row:Refresh()
		local v = get()
		for _, b in ipairs(self.buttons) do
			local sel = b.value == v
			b:SetColor(sel and SEL or CLEAR)
			for _, l in ipairs(b.huiBorder) do l:SetShown(sel) l:SetVertexColor(unpack(C.accent)) end
			b.text:SetTextColor(unpack(sel and SelText() or C.dim))
		end
	end
	return row
end

-- Deslizador con casilla editable: min..max, paso. La casilla acepta solo
-- dígitos y UN punto decimal (la coma se toma como punto); Enter o salir de
-- la casilla aplica el valor (ajustado al rango), Esc lo descarta.
local function Slider(parent, w, minV, maxV, step, get, set, fmt)
	local BOX_W = 46
	local holder = CreateFrame("Frame", nil, parent)
	holder:SetSize(w, 22)
	-- Carril fino (4 px) con el tramo del acento y un tirador claro; la zona
	-- de clic es más alta que el carril
	local bar = CreateFrame("StatusBar", nil, holder)
	bar:SetPoint("LEFT", 0, 0)
	bar:SetSize(w - BOX_W - 14, 4)
	bar:SetStatusBarTexture(M.white)
	bar:SetStatusBarColor(unpack(C.accent))
	bar:SetMinMaxValues(minV, maxV)
	bar:SetHitRectInsets(-2, -2, -8, -8)
	local bg = bar:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetTexture(M.white)
	bg:SetVertexColor(unpack(HB.track))
	local knob = bar:CreateTexture(nil, "OVERLAY")
	knob:SetTexture(M.white)
	knob:SetVertexColor(unpack(C.text))
	knob:SetSize(8, 14)
	knob:SetPoint("CENTER", bar:GetStatusBarTexture(), "RIGHT", 0, 0)

	local box = CreateFrame("EditBox", nil, holder)
	box:SetSize(BOX_W, 18)
	box:SetPoint("RIGHT")
	box:SetAutoFocus(false)
	box:SetFont(M.font, HUI:FS(10), "")
	box:SetTextColor(unpack(C.text))
	box:SetJustifyH("CENTER")
	box:SetTextInsets(3, 3, 0, 0)
	box:SetMaxLetters(7)
	BG(box, HB.input)
	BD(box, HB.edge)
	holder.box = box

	local integer = step >= 1 and math.floor(step) == step
	local function round(v)
		if integer then return math.floor(v + 0.5) end
		return math.floor(v * 100 + 0.5) / 100
	end
	local function show(v)
		bar:SetValue(v)
		if not box:HasFocus() then box:SetText(string.format(fmt or "%.2f", v)) end
	end
	local function flash(color)
		for _, line in ipairs(box.huiBorder or {}) do line:SetVertexColor(unpack(color)) end
		C_Timer.After(0.6, function()
			for _, line in ipairs(box.huiBorder or {}) do line:SetVertexColor(unpack(HB.edge)) end
		end)
	end
	local function commit()
		local v = tonumber(box:GetText() or "")
		box.cancel = true -- ya resuelto aquí: que OnEditFocusLost no repita
		box:ClearFocus()
		box.cancel = nil
		if not v then flash(C.accent) show(get()) return end
		local clamped = math.max(minV, math.min(maxV, round(v)))
		if clamped ~= v then flash(C.warn) end
		show(clamped)
		if clamped ~= get() then set(clamped) end
	end

	-- Filtro: solo 0-9, un punto y (si el rango llega a negativos) un "-"
	-- al principio (lo demás se borra al escribir)
	local allowNeg = minV < 0
	box:SetScript("OnTextChanged", function(self, userInput)
		if not userInput then return end
		local raw = self:GetText()
		local clean, dot = {}, false
		for ch in raw:gsub(",", "."):gmatch(".") do
			if ch:match("%d") then clean[#clean + 1] = ch
			elseif ch == "." and not dot then dot = true clean[#clean + 1] = ch
			elseif ch == "-" and allowNeg and #clean == 0 then clean[#clean + 1] = ch end
		end
		clean = table.concat(clean)
		if clean ~= raw then
			local pos = self:GetCursorPosition() - (#raw - #clean)
			self:SetText(clean)
			self:SetCursorPosition(math.max(0, pos))
		end
	end)
	box:SetScript("OnEnterPressed", commit)
	box:SetScript("OnEscapePressed", function(self)
		self.cancel = true
		self:ClearFocus()
		show(get())
	end)
	box:SetScript("OnEditFocusGained", function(self) self.cancel = nil self:HighlightText() end)
	-- Al cerrar HUB-1 o cambiar de página, soltar el teclado sin aplicar
	box:SetScript("OnHide", function(self)
		if self:HasFocus() then self.cancel = true self:ClearFocus() end
	end)
	box:SetScript("OnEditFocusLost", function(self)
		self:HighlightText(0, 0)
		if self.cancel then self.cancel = nil return end
		local v = tonumber(self:GetText() or "")
		if v ~= get() then commit() else show(get()) end
	end)

	local function fromCursor()
		local x = GetCursorPosition() / bar:GetEffectiveScale()
		local f = math.max(0, math.min(1, (x - bar:GetLeft()) / bar:GetWidth()))
		local v = minV + f * (maxV - minV)
		return math.max(minV, math.min(maxV, round(math.floor(v / step + 0.5) * step)))
	end
	bar:EnableMouse(true)
	bar:SetScript("OnMouseDown", function(self) box:ClearFocus() self.drag = true show(fromCursor()) end)
	bar:SetScript("OnMouseUp", function(self)
		self.drag = false
		local v = fromCursor()
		-- keepStep: soltar en el paso que ya tiene el valor no lo redondea
		local cur = holder.keepStep and get()
		if cur and v == round(math.floor(cur / step + 0.5) * step) then return show(cur) end
		show(v)
		set(v)
	end)
	bar:SetScript("OnUpdate", function(self) if self.drag then show(fromCursor()) end end)
	-- ESTELAR (tablero EstelarPaneles2): flechas ◀ ▶ a los lados (un paso),
	-- carril de 6 px con filete cian, tramo cian y tirador en pentágono; en
	-- uso (arrastrando), tramo y tirador en ámbar
	if HUI.isEstelar then
		local cy, am = C.border, C.accent
		local AW, AG = 16, 6
		local function Arrow(dir)
			local a = CreateFrame("Button", nil, holder)
			a:SetSize(AW, AW)
			local base = a:CreateTexture(nil, "BACKGROUND")
			base:SetAllPoints()
			HUI:Slice(base, "cham_s_fill.tga", 8)
			base:SetVertexColor(cy[1], cy[2], cy[3], 0.20)
			local edge = a:CreateTexture(nil, "BORDER")
			edge:SetAllPoints()
			HUI:Slice(edge, "cham_s_edge.tga", 8)
			edge:SetVertexColor(cy[1], cy[2], cy[3], 1)
			local ic = HUI:CreateIcon(a, "chevron_up", 10, C.text, "ARTWORK")
			ic:SetPoint("CENTER")
			ic:SetRotation(dir < 0 and math.pi / 2 or -math.pi / 2)
			a:SetScript("OnEnter", function() base:SetVertexColor(cy[1], cy[2], cy[3], 0.40) end)
			a:SetScript("OnLeave", function() base:SetVertexColor(cy[1], cy[2], cy[3], 0.20) end)
			a:SetScript("OnClick", function()
				HUI:Sound("click")
				box:ClearFocus()
				local v = math.max(minV, math.min(maxV, round((get() or minV) + dir * step)))
				show(v)
				if v ~= get() then set(v) end
			end)
			return a
		end
		local left, right = Arrow(-1), Arrow(1)
		left:SetPoint("LEFT", 0, 0)
		bar:ClearAllPoints()
		bar:SetPoint("LEFT", left, "RIGHT", AG, 0)
		bar:SetSize(w - BOX_W - 14 - 2 * (AW + AG), 6)
		right:SetPoint("LEFT", bar, "RIGHT", AG, 0)
		bg:SetVertexColor(unpack(HB.input))
		local rim = bar:CreateTexture(nil, "BACKGROUND", nil, -1)
		rim:SetPoint("TOPLEFT", -1, 1)
		rim:SetPoint("BOTTOMRIGHT", 1, -1)
		rim:SetTexture(M.white)
		rim:SetVertexColor(cy[1], cy[2], cy[3], 0.40)
		knob:SetTexture([[Interface\AddOns\Enso\Media\Textures\]] .. "Estelar\\thumb.tga")
		knob:SetSize(12, 16)
		knob:ClearAllPoints()
		knob:SetPoint("CENTER", bar:GetStatusBarTexture(), "RIGHT", 0, 1)
		local function Paint(busy)
			local c = busy and am or cy
			bar:SetStatusBarColor(c[1], c[2], c[3])
			knob:SetVertexColor(c[1], c[2], c[3], 1)
		end
		Paint()
		bar:HookScript("OnMouseDown", function() Paint(true) end)
		bar:HookScript("OnMouseUp", function() Paint(false) end)
	end
	function holder:Refresh() show(get()) end
	-- Cambiar el rango (diseñadores: cada tipo de marco tiene el suyo)
	function holder:SetRange(a, b)
		if a == minV and b == maxV then return end
		minV, maxV = a, b
		bar:SetMinMaxValues(a, b)
	end
	return holder
end

-- Etiqueta: las de fila en claro, las notas (tamaño 8) en gris
local function Label(parent, text, size, color)
	local t = HUI:CreateText(parent, size or 9, color or ((size or 9) < 9 and C.dim or C.text), true)
	t:SetText(HUI:ShowLabel(text))
	AddWords(parent, text)
	return t
end

-- Recuadro de sección: fondo propio, borde y cabecera  TÍTULO ──────── ●
-- Se coloca después (CF:LayoutCards): cada recuadro llega hasta el siguiente.
local function Section(parent, text, y)
	local host = parent.cardHost or parent
	local card = CreateFrame("Frame", nil, host)
	BG(card, CARD)
	BD(card, HB.line)
	-- Título de sección más grande y del segundo color (DUOTONO)
	local t = HUI:CreateText(card, 11, HB.secondLt, true)
	t:SetPoint("TOPLEFT", CARD_PAD, -8)
	t:SetText(HUI:ShowLabel(text))
	AddWords(parent, text) -- el buscador de HUB-1 encuentra también los títulos
	local line = card:CreateTexture(nil, "BORDER")
	line:SetTexture(M.white)
	line:SetVertexColor(unpack(HB.line))
	line:SetHeight(1)
	line:SetPoint("LEFT", t, "RIGHT", 10, 0)
	line:SetPoint("RIGHT", card, "RIGHT", -CARD_PAD, 0)
	card:SetPoint("TOPLEFT", parent, "TOPLEFT", -CARD_PAD, y + 10)
	card:SetPoint("TOPRIGHT", parent, "TOPRIGHT", CARD_PAD, y + 10)
	card:SetHeight(40)
	if parent.sections then parent.sections[#parent.sections + 1] = { y = y, card = card } end
	AddWords(parent, text)
	return t
end

-- Tras construir una página: abrir hueco entre secciones (CARD_GAP) moviendo
-- todo lo que cuelga de la página, y ajustar cada recuadro hasta el siguiente.
local function LayoutCards(p)
	local secs = p.sections
	if not secs or #secs == 0 then return end
	table.sort(secs, function(a, b) return a.y > b.y end)
	local function extra(y)
		local n = 0
		for _, sec in ipairs(secs) do if sec.y >= y - 0.5 then n = n + 1 end end
		return math.max(0, n - 1) * CARD_GAP
	end
	local objs = { p:GetChildren() }
	for _, r in ipairs({ p:GetRegions() }) do objs[#objs + 1] = r end
	for _, o in ipairs(objs) do
		local pts, moved = {}, false
		for i = 1, o:GetNumPoints() do pts[i] = { o:GetPoint(i) } end
		for _, pt in ipairs(pts) do
			if (pt[2] == p or pt[2] == nil) and type(pt[5]) == "number" and type(pt[3]) == "string" and pt[3]:find("^TOP") then
				pt[5] = pt[5] - extra(pt[5])
				moved = true
			end
		end
		if moved then
			o:ClearAllPoints()
			for _, pt in ipairs(pts) do o:SetPoint(pt[1], pt[2] or p, pt[3], pt[4], pt[5]) end
		end
	end
	-- primero todos los desplazamientos y después aplicarlos (si no, los
	-- recuadros ya movidos dejan de contar para los de abajo y se montan)
	local shift = {}
	for i, sec in ipairs(secs) do shift[i] = extra(sec.y) end
	for i, sec in ipairs(secs) do sec.y = sec.y - shift[i] end
	for i, sec in ipairs(secs) do
		sec.card:ClearAllPoints()
		sec.card:SetPoint("TOPLEFT", p, "TOPLEFT", -CARD_PAD, sec.y + 10)
		sec.card:SetPoint("TOPRIGHT", p, "TOPRIGHT", CARD_PAD, sec.y + 10)
		local nxt = secs[i + 1]
		if nxt then sec.card:SetHeight(sec.y - nxt.y - 10) end
	end
end

-- Al mostrar la página: el último recuadro llega hasta el contenido más bajo
-- y el área de desplazamiento se ajusta a la altura real. Con pestañas
-- (PageTabs) se mide solo la pestaña visible.
local function FitPage(p)
	local top = p:GetTop()
	if not top then return end
	local target = p.activeSub or p
	local low = top
	local objs = { target:GetChildren() }
	for _, r in ipairs({ target:GetRegions() }) do objs[#objs + 1] = r end
	if target ~= p then
		for _, b in ipairs(p.tabButtons or {}) do objs[#objs + 1] = b end
	end
	for _, c in ipairs(target.colCards or {}) do objs[#objs + 1] = c end
	for _, o in ipairs(objs) do
		if o:IsShown() then
			local b = o:GetBottom()
			if b and b < low then low = b end
		end
	end
	local extent = top - low
	local secs = target.sections
	local last = secs and secs[#secs]
	if last then last.card:SetHeight(last.y + 10 - (target.tabOffset or 0) + extent + CARD_PAD) end
	p.scrollChild:SetHeight(extent + CARD_PAD + 24)
end

---------------------------------------------------------------------------
-- Pestañas dentro de una página (para no tener que desplazarse): cada
-- pestaña es un marco con sus propios recuadros y su LayoutCards.
---------------------------------------------------------------------------
local TAB_H = 36
-- Columnas de los diseñadores: izquierda la vista previa, derecha la pieza
local COL_L, COL_RX, COL_RW = 780, 812, 292

local function PageTabs(p, names)
	local subs, btns = {}, {}
	local host = p.cardHost or p
	local tw = 170
	for i, name in ipairs(names) do
		local sub = CreateFrame("Frame", nil, p)
		sub:SetPoint("TOPLEFT", 0, -TAB_H)
		sub:SetPoint("TOPRIGHT", 0, -TAB_H)
		sub:SetHeight(1)
		local cards = CreateFrame("Frame", nil, host)
		cards:SetAllPoints(host)
		sub.cardHost, sub.sections, sub.words = cards, {}, p.words
		sub.tabOffset = TAB_H
		subs[i] = sub
		local b = Button(p, name, tw, 28, function() CF:SelectTab(p, i) end)
		b:SetPoint("TOPLEFT", (i - 1) * (tw + 6), 0)
		HUI:SetFont(b.text, 10, true)
		b.mark = b:CreateTexture(nil, "OVERLAY") -- (sin uso visible: el contorno marca la elegida)
		b.mark:Hide()
		btns[i] = b
	end
	p.subs, p.tabButtons, p.tabIndex = subs, btns, 1
	return subs
end

---------------------------------------------------------------------------
-- VISTA PREVIA FIJA en las pestañas de ajustes (UNIT FRAMES, NAMEPLATES):
-- esas pestañas se estrechan y a la derecha queda un recuadro que no se
-- desplaza, con las mismas vistas previas de los diseñadores (se mueven
-- allí y vuelven al diseñador al cambiar de pestaña). Se repinta solo.
--   items() = lista de { frame, escala máx., margen derecho extra }
--   paint() = repintar las vistas previas
---------------------------------------------------------------------------
local DOCK_W = 292
function CF:PageDock(p, tabs, items, paint)
	p.dockTabs, p.dockItems, p.dockPaint = tabs, items, paint
	for i in pairs(tabs) do
		local sub = p.subs[i]
		sub:ClearAllPoints()
		sub:SetPoint("TOPLEFT", 0, -TAB_H)
		sub:SetPoint("TOPRIGHT", -(DOCK_W + 2 * CARD_PAD + 12), -TAB_H)
	end
	local scroll = p.scroll
	local dock = CreateFrame("Frame", nil, scroll)
	dock:SetFrameLevel(p:GetFrameLevel() + 5)
	BG(dock, CARD)
	BD(dock)
	dock:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", -1, -12 - TAB_H + 10)
	dock:SetPoint("BOTTOMRIGHT", scroll, "BOTTOMRIGHT", -1, 4)
	dock:SetWidth(DOCK_W + 2 * CARD_PAD)
	local t = HUI:CreateText(dock, 9, C.dim, true)
	t:SetPoint("TOPLEFT", CARD_PAD, -10)
	t:SetText(L["VISTA PREVIA"])
	local led = HUI:CreateLED(dock, 5)
	led:SetPoint("TOPRIGHT", -CARD_PAD, -12)
	local line = HUI:CreateLine(dock)
	line:SetPoint("LEFT", t, "RIGHT", 8, 0)
	line:SetPoint("RIGHT", led, "LEFT", -8, 0)
	local box = CreateFrame("Frame", nil, dock)
	box:SetPoint("TOPLEFT", CARD_PAD, -28)
	box:SetPoint("BOTTOMRIGHT", -CARD_PAD, CARD_PAD)
	box:SetClipsChildren(true)
	local bg = box:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetTexture(M.white)
	bg:SetVertexColor(0.15, 0.11, 0.085, 1)
	BD(box)
	local note = HUI:CreateText(dock, 8, C.dim, true)
	note:SetPoint("BOTTOMLEFT", box, "BOTTOMLEFT", 8, 6)
	note:SetText(L["SE ACTUALIZA SOLA"])
	dock.box = box
	dock:Hide()
	local acc = 0
	dock:SetScript("OnUpdate", function(_, dt)
		acc = acc + dt
		if acc < 0.25 then return end
		acc = 0
		pcall(paint)
	end)
	p.dock = dock
end

-- Llevar las vistas previas al recuadro fijo (y devolverlas)
local function DockIn(p)
	local box = p.dock.box
	local y = -10
	for _, it in ipairs(p.dockItems()) do
		local f, maxS, extra = it[1], it[2], it[3] or 0
		if f then
			if not f.mdSaved then
				local pts = {}
				for i = 1, f:GetNumPoints() do pts[i] = { f:GetPoint(i) } end
				f.mdSaved = { parent = f:GetParent(), scale = f:GetScale(), pts = pts, shown = f:IsShown() }
			end
			local w, h = f:GetWidth() or 1, f:GetHeight() or 1
			local sc = math.min(maxS, (DOCK_W - 20) / math.max(1, w + extra))
			if f.mdGhost then f.mdGhost:Hide() end
			f:SetParent(box)
			f:SetScale(sc)
			f:ClearAllPoints()
			f:SetPoint("TOP", box, "TOP", -extra / 2, y / sc)
			f.mdDocked = true
			f:Show()
			y = y - h * sc - (it[4] or 22)
		end
	end
end
local function DockOut(p)
	for _, it in ipairs(p.dockItems()) do
		local f = it[1]
		local sv = f and f.mdSaved
		if sv then
			f:SetParent(sv.parent)
			f:SetScale(sv.scale)
			f:ClearAllPoints()
			for _, pt in ipairs(sv.pts) do f:SetPoint(unpack(pt)) end
			f:SetShown(sv.shown)
			if f.mdGhost then f.mdGhost:Show() end
			f.mdSaved, f.mdDocked = nil, nil
		end
	end
end

function CF:SelectTab(p, i)
	if p.dock then
		local want = p.dockTabs[i] and true or false
		if want ~= p.dock:IsShown() then
			if want then DockIn(p) else DockOut(p) end
			p.dock:SetShown(want)
			if want then pcall(p.dockPaint) else C_Timer.After(0, function() CF:RefreshDesigners() end) end
		end
	end
	p.tabIndex = i
	for j, sub in ipairs(p.subs) do
		local on = j == i
		sub:SetShown(on)
		sub.cardHost:SetShown(on)
		local b = p.tabButtons[j]
		b:SetColor(on and SEL or nil)
		b.text:SetTextColor(unpack(on and C.accent or C.text))
	end
	p.activeSub = p.subs[i]
	if p.scroll then p.scroll:SetVerticalScroll(0) end
	FitPage(p)
	C_Timer.After(0, function() FitPage(p) CF:UpdateScrollbar() end)
	if self.UpdateScrollbar then self:UpdateScrollbar() end
end

-- Recuadro de columna (ancho y alto fijos, no lo mueve LayoutCards)
local function ColCard(parent, text, x, y, w, h)
	local card = CreateFrame("Frame", nil, parent.cardHost or parent)
	BG(card, CARD)
	BD(card, HB.line)
	card:SetPoint("TOPLEFT", parent, "TOPLEFT", x - CARD_PAD, y + 10)
	card:SetSize(w + 2 * CARD_PAD, h)
	local t = HUI:CreateText(card, 11, HB.secondLt, true)
	t:SetPoint("TOPLEFT", CARD_PAD, -8)
	t:SetText(HUI:ShowLabel(text))
	card.title = t
	local line = card:CreateTexture(nil, "BORDER")
	line:SetTexture(M.white)
	line:SetVertexColor(unpack(HB.line))
	line:SetHeight(1)
	line:SetPoint("LEFT", t, "RIGHT", 10, 0)
	line:SetPoint("RIGHT", card, "RIGHT", -CARD_PAD, 0)
	AddWords(parent, text)
	parent.colCards = parent.colCards or {}
	parent.colCards[#parent.colCards + 1] = card
	return card
end

-- Fondo cuadriculado de las vistas previas
local function PreviewBox(parent, w, h)
	local box = CreateFrame("Frame", nil, parent)
	box:SetSize(w, h)
	box:SetClipsChildren(true)
	local bg = box:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetTexture(M.white)
	bg:SetVertexColor(0.058, 0.062, 0.080, 1)
	BD(box, HB.line)
	for x = 20, w - 1, 20 do
		local t = box:CreateTexture(nil, "BORDER")
		t:SetTexture(M.white)
		t:SetVertexColor(1, 1, 1, 0.035)
		t:SetSize(1, h)
		t:SetPoint("TOPLEFT", x, 0)
	end
	for yy = 10, h - 1, 20 do
		local t = box:CreateTexture(nil, "BORDER")
		t:SetTexture(M.white)
		t:SetVertexColor(1, 1, 1, 0.035)
		t:SetSize(w, 1)
		t:SetPoint("TOPLEFT", 0, -yy)
	end
	local tag = HUI:CreateText(box, 8, C.dim, true)
	tag:SetPoint("TOPLEFT", 8, -6)
	tag:SetText(L["VISTA PREVIA · PULSA O ARRASTRA UNA PIEZA"])
	return box
end

-- Zoom automático: mide todo lo visible de la vista previa f (también lo
-- desplazado fuera del marco, las auras y los demás miembros), la centra en
-- su recuadro y la agranda lo que quepa (entre 0.5 y maxS). Mientras se
-- arrastra (pieza o deslizador) espera a que sueltes para no mover nada
-- bajo el ratón.
local FIT_PAD_X, FIT_PAD_TOP, FIT_PAD_BOT = 28, 30, 18
local function FitPreview(f, box, maxS)
	if not (f and box and box:IsVisible() and f:IsVisible()) or f.mdDocked then return end
	if IsMouseButtonDown("LeftButton") then
		box.fitWait = { f, maxS }
		if not box.fitHooked then
			box.fitHooked = true
			box:HookScript("OnUpdate", function(bx)
				if bx.fitWait and not IsMouseButtonDown("LeftButton") then
					local w = bx.fitWait
					bx.fitWait = nil
					FitPreview(w[1], bx, w[2])
				end
			end)
		end
		return
	end
	local E, Eb = f:GetEffectiveScale(), box:GetEffectiveScale()
	local bw, bh = box:GetWidth(), box:GetHeight()
	local capW, capH = bw * Eb * 3, bh * Eb * 3
	local l, r, b, t
	local function Add(o)
		local ok, x, y, w, h = pcall(o.GetRect, o)
		if not (ok and x and w and w > 0.5 and h > 0.5) then return end
		local es = E
		if o.GetEffectiveScale then
			local ok2, v = pcall(o.GetEffectiveScale, o)
			if ok2 and v then es = v end
		end
		x, y, w, h = x * es, y * es, w * es, h * es
		if w > capW or h > capH then return end -- (fondos enormes: fuera)
		l = l and math.min(l, x) or x
		b = b and math.min(b, y) or y
		r = r and math.max(r, x + w) or x + w
		t = t and math.max(t, y + h) or y + h
	end
	-- Solo lo que se VE: texturas y textos con alfa efectivo (piezas
	-- apagadas a alfa 0, como la barra de lanzamiento o auras ocultas, no
	-- cuentan) y no el rectángulo de los marcos contenedores, que puede ser
	-- más grande que lo que dibujan.
	local function Alpha(o)
		local ok, a = pcall(o.GetEffectiveAlpha, o)
		return ok and a or 1
	end
	local function Walk(o)
		if not o:IsVisible() or Alpha(o) < 0.02 then return end
		for _, rg in ipairs({ o:GetRegions() }) do
			if rg:IsVisible() and Alpha(rg) > 0.02 then
				-- (texto vacío fuera; el secreto no se compara: cuenta)
				local empty = false
				if rg.GetText then
					local ok, e = pcall(function() local x = rg:GetText() return x == nil or x == "" end)
					empty = ok and e
				end
				if not empty then Add(rg) end
			end
		end
		for _, ch in ipairs({ o:GetChildren() }) do Walk(ch) end
	end
	pcall(Walk, f)
	if not l or r - l < 1 or t - b < 1 then return end
	local s0 = f:GetScale()
	local k = math.min((bw - 2 * FIT_PAD_X) * Eb / (r - l), (bh - FIT_PAD_TOP - FIT_PAD_BOT) * Eb / (t - b))
	local sc = math.max(0.5, math.min(maxS or 2, s0 * k))
	-- centro de lo medido respecto al centro del marco, en unidades del marco
	local fx, fy = f:GetCenter()
	if not fx then return end
	local ox, oy = (l + r) / 2 / E - fx, (b + t) / 2 / E - fy
	f:SetScale(sc)
	f:ClearAllPoints()
	f:SetPoint("CENTER", box, "CENTER", -ox, -oy - (FIT_PAD_TOP - FIT_PAD_BOT) / 2 / sc)
end
-- Ahora y al siguiente fotograma (cuando el juego ya colocó todo)
local function FitPreviewSoon(f, box, maxS)
	FitPreview(f, box, maxS)
	C_Timer.After(0, function() FitPreview(f, box, maxS) end)
end

-- Zona clicable sobre una pieza de la vista previa. Con drag se puede
-- además arrastrar con el ratón:
--   drag.can()        ¿se mueve esta pieza? (si falta, siempre)
--   drag.get()        → dx, dy actuales
--   drag.set(dx, dy)  guarda (ya redondeados y dentro del rango)
--   drag.scale()      escala efectiva del marco de la pieza (unidades)
--   drag.dir()        1 o -1 si el eje X va al revés (rombo de UF-2)
--   drag.range        { xmin, xmax, ymin, ymax }
--   drag.done()       al soltar (aplicar a lo de verdad)
local function HitZone(box, level, title, desc, onClick, drag)
	local hb = CreateFrame("Button", nil, box)
	hb:SetFrameLevel(level)
	hb:RegisterForClicks("LeftButtonUp")
	hb:SetScript("OnClick", function(s) if not s.moved then HUI:Sound("click") end s.moved = nil end)
	hb:SetScript("OnEnter", function(s)
		GameTooltip:SetOwner(s, "ANCHOR_TOP")
		GameTooltip:AddLine(title, 1, 1, 1)
		if desc then GameTooltip:AddLine(desc, 0.75, 0.75, 0.75, true) end
		if drag and (not drag.can or drag.can()) then
			GameTooltip:AddLine(L["Arrastra para moverla."], C.accent[1], C.accent[2], C.accent[3])
		end
		GameTooltip:Show()
	end)
	hb:SetScript("OnLeave", GameTooltip_Hide)
	local function Stop(s)
		if not s.dragging then return end
		s.dragging = nil
		s:SetScript("OnUpdate", nil)
		if s.moved and drag.done then drag.done() end
	end
	hb:SetScript("OnMouseDown", function(s, button)
		if button ~= "LeftButton" then return end
		onClick() -- elegir la pieza al apretar
		s.moved = nil
		if not drag or (drag.can and not drag.can()) then return end
		local cx, cy = GetCursorPosition()
		local dx, dy = drag.get()
		s.dragging = { cx = cx, cy = cy, dx = dx or 0, dy = dy or 0, lx = dx, ly = dy }
		GameTooltip_Hide()
		s:SetScript("OnUpdate", function(self)
			local d = self.dragging
			if not d then return end
			if not IsMouseButtonDown("LeftButton") then return Stop(self) end
			local x, y = GetCursorPosition()
			local mx, my = x - d.cx, y - d.cy
			if not self.moved and math.abs(mx) + math.abs(my) < 3 then return end
			self.moved = true
			local sc = math.max(drag.scale() or 1, 0.01)
			local r = drag.clamp and drag.clamp() or drag.range
			local nx = d.dx + mx / sc * (drag.dir and drag.dir() or 1)
			local ny = d.dy + my / sc
			nx = math.max(r[1], math.min(r[2], math.floor(nx + 0.5)))
			ny = math.max(r[3], math.min(r[4], math.floor(ny + 0.5)))
			if nx ~= d.lx or ny ~= d.ly then
				d.lx, d.ly = nx, ny
				drag.set(nx, ny)
			end
		end)
	end)
	hb:SetScript("OnMouseUp", Stop)
	hb:SetScript("OnHide", Stop)
	return hb
end

-- Contorno naranja de la pieza elegida, con su nombre encima
local function SelBox(box, level)
	local sel = CreateFrame("Frame", nil, box)
	sel:SetFrameLevel(level)
	for _, e in ipairs({ { "TOPLEFT", "TOPRIGHT", nil, 1 }, { "BOTTOMLEFT", "BOTTOMRIGHT", nil, 1 },
		{ "TOPLEFT", "BOTTOMLEFT", 1 }, { "TOPRIGHT", "BOTTOMRIGHT", 1 } }) do
		local t = sel:CreateTexture(nil, "OVERLAY")
		t:SetTexture(M.white)
		t:SetVertexColor(unpack(C.accent))
		t:SetPoint(e[1])
		t:SetPoint(e[2])
		if e[3] then t:SetWidth(e[3]) else t:SetHeight(e[4]) end
	end
	sel.label = HUI:CreateText(sel, 8, C.bg, true)
	sel.label:SetShadowOffset(0, 0)
	sel.label:SetPoint("BOTTOMLEFT", sel, "TOPLEFT", 3, 2)
	sel.tag = sel:CreateTexture(nil, "ARTWORK")
	sel.tag:SetTexture(M.white)
	sel.tag:SetVertexColor(unpack(C.accent))
	sel.tag:SetPoint("TOPLEFT", sel.label, "TOPLEFT", -3, 1)
	sel.tag:SetPoint("BOTTOMRIGHT", sel.label, "BOTTOMRIGHT", 3, -1)
	return sel
end

-- Opciones compartidas (STYLE y diseñadores)
function CF.FontItems()
	local short = { CHAKRA = "CHAKRA", RAJDHANI = "RAJDHANI", FIRA = "FIRA", ARCHIVO = "ARCHIVO",
		OPENSANS = "OPEN SANS", FIRAMONO = "FIRA MONO", OSWALD = "OSWALD", BARLOW = "BARLOW", SAIRA = "SAIRA",
		SHARETECH = "SHARE TECH" }
	local out = {}
	for _, f in ipairs(HUI.FONTS) do out[#out + 1] = { f.key, short[f.key] or f.name:upper() } end
	return out
end
CF.BAR_TEX_NAMES = { FLAT = L["PLANA"], SOFT = L["SUAVE"], BEVEL = L["BISEL"], BRUSHED = L["CEPILLADO"],
	LINES = L["LÍNEAS"], GRAIN = L["GRANO"], CARBON = L["CARBONO"], HAZARD = L["RAYAS"], RIDGE = L["RELIEVE"],
	DOTS = L["PUNTOS"], SCAN = L["ESCÁNER"], SEGMENTS = L["SEGMENTOS"], GLOSS = L["BRILLO"] }
function CF.BarTexItems()
	local out = {}
	for _, k in ipairs(HUI.BAR_TEXTURES) do out[#out + 1] = { k, CF.BAR_TEX_NAMES[k] or k } end
	return out
end

-- Selector compacto  [<]  VALOR  [>]  (para listas largas en poco ancho)
local function Cycler(parent, w, items, get, set)
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(w, 20)
	local bg = BG(f, HB.input)
	BD(f, HB.edge)
	local val = HUI:CreateText(f, 9, C.text, true)
	val:SetPoint("CENTER")
	local function Index()
		local cur = get()
		for i, it in ipairs(items) do if it[1] == cur then return i end end
		return 1
	end
	local function Step(d)
		local i = Index() + d
		if i < 1 then i = #items elseif i > #items then i = 1 end
		set(items[i][1])
		f:Refresh()
	end
	local prev = Button(f, "<", 22, 20, function() Step(-1) end)
	prev:SetPoint("LEFT", 0, 0)
	local nxt = Button(f, ">", 22, 20, function() Step(1) end)
	nxt:SetPoint("RIGHT", 0, 0)
	f:EnableMouseWheel(true)
	f:SetScript("OnMouseWheel", function(_, d) Step(-d) end)
	function f:Refresh()
		local it = items[Index()]
		val:SetText(it and it[2] or "")
	end
	for _, it in ipairs(items) do AddWords(parent, it[2]) end
	f:Refresh()
	return f
end

-- Mostrar u ocultar una fila (Choice o interruptor)
local function ShowRow(row, on)
	on = on and true or false
	if row.track then row.track:SetShown(on) end
	for _, b in ipairs(row.buttons or {}) do b:SetShown(on) end
end

---------------------------------------------------------------------------
-- Cambios que requieren recargar
---------------------------------------------------------------------------
-- Tema y acento en vivo (HUI:Restyle); solo pasar de oscuro a claro (o al
-- revés) pide recargar
function CF:ApplyStyleLive()
	if HUI:Restyle() then self:NeedReload() end
	if self.themeChoice then self:RefreshStyle() end
end

-- Tras un cambio de tema: los tonos propios de HUB-1 (recuadros, opción
-- elegida) se recalculan y se repinta la página abierta
HUI:OnRestyle(function()
	local oldSecond, oldSecondLt = HB.second, HB.secondLt
	Palette()
	if CF.frame then
		HUI:RemapColors(HUI:ColorMap({ { oldSecond, HB.second }, { oldSecondLt, HB.secondLt } }), CF.frame)
		if CF.ApplyWindowLook then CF:ApplyWindowLook() end
	end
	if CF.frame and CF.section then CF:Select(CF.section) end
	if CF.pending then CF:NeedReload() end -- botón RELOAD con el acento nuevo
end)

function CF:NeedReload()
	self.pending = true
	if self.reloadNote then self.reloadNote:Show() end
	if self.reloadButton then self.reloadButton:SetColor({ C.accent[1] * 0.7, C.accent[2] * 0.7, C.accent[3] * 0.7, 1 }) end
end

---------------------------------------------------------------------------
-- ATAJOS (Bindings.xml) y modo de teclas rápido de Blizzard
---------------------------------------------------------------------------
local BINDINGS = {
	{ "ENSO_CONFIG",    L["ABRIR / CERRAR HUB-1"] },
	{ "ENSO_MOVE",      L["MODO MOVE (MOVER PANELES)"] },
	{ "ENSO_DRAWER",    "DRAWER" },
	{ "ENSO_APPS",      L["APPS (ADDONS DEL MINIMAPA)"] },
	{ "ENSO_CHATCOPY",  L["COPIAR EL CHAT"] },
	{ "ENSO_TELEPORTS", L["TELETRANSPORTES DE M+"] },
	{ "ENSO_QUICKBIND", L["MODO TECLAS RÁPIDO"] },
	{ "CLICK Enso_Quickdraw:LeftButton", L["QUICKDRAW (MANTENER)"] },
}
if HUI.IS_FOREVER then
	BINDINGS[#BINDINGS + 1] = { "CLICK Enso_CampButton:LeftButton", L["CAMPAMENTO: SIGUIENTE PASO"] }
	-- (en Forever abre las piedras, objetos y hechizos de viaje)
	for _, b in ipairs(BINDINGS) do
		if b[1] == "ENSO_TELEPORTS" then b[2] = L["VIAJE: PIEDRAS Y HECHIZOS"] end
	end
end
_G.BINDING_HEADER_ENSO = "Enso"
for _, b in ipairs(BINDINGS) do _G["BINDING_NAME_" .. b[1]] = b[2] end

-- Modo de Blizzard: pasa el ratón por un botón de acción y pulsa una tecla.
-- Nuestras barras usan los botones REALES de Blizzard, así que funciona con ellas.
function HUI:QuickKeybind()
	if InCombatLockdown() then return self:Print(L["No disponible en combate."]) end
	if not QuickKeybindFrame then
		pcall(C_AddOns.LoadAddOn, "Blizzard_QuickKeybind")
	end
	if not QuickKeybindFrame then return self:Print(L["El modo de teclas rápido no está disponible."]) end
	if CF.frame then CF.frame:Hide() end
	ShowUIPanel(QuickKeybindFrame)
	self:Print(L["Teclas: pasa el ratón por un botón y pulsa la tecla · ESC o OKAY para terminar."])
end

function HUI:BindingAction(what)
	if what == "CONFIG" then self:ToggleConfig()
	elseif what == "MOVE" then self:SetLocked(not self.db.locked)
	elseif what == "DRAWER" then if self.ToggleDrawer then self:ToggleDrawer() end
	elseif what == "APPS" then
		local nv = self.modules.Minimap
		if nv and nv.bin then
			nv:ScanButtons()
			if nv.AnchorBin then nv:AnchorBin() end
			nv.bin:SetShown(not nv.bin:IsShown())
		end
	elseif what == "CHATCOPY" then
		local ch = self.modules.Chat
		if ch and ch.ShowCopy then ch:ShowCopy() end
	elseif what == "TELEPORTS" then
		local cx = self.modules.Console
		if cx and cx.ToggleTeleports then cx:ToggleTeleports() end
	elseif what == "QUICKBIND" then self:QuickKeybind()
	end
end

---------------------------------------------------------------------------
-- KEYBINDS
---------------------------------------------------------------------------
local MODIFIER_KEYS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true,
	LMETA = true, RMETA = true, UNKNOWN = true }

local function BindingText(cmd)
	local k1, k2 = GetBindingKey(cmd)
	if not k1 then return "—" end
	local t = GetBindingText and GetBindingText(k1) or k1
	if k2 then t = t .. "  /  " .. (GetBindingText and GetBindingText(k2) or k2) end
	return t
end

function CF:BuildKeybinds(p)
	Section(p, L["TECLAS DE LAS BARRAS DE ACCIÓN"], 0)
	local l1 = Label(p, L["Pasa el ratón sobre cualquier botón de las barras y pulsa la tecla que quieras."], 8)
	l1:SetPoint("TOPLEFT", 0, -20)
	local l2 = Label(p, L["Clic derecho del ratón o SUPR sobre un botón = quitar su tecla. Rueda del ratón también se puede asignar."], 8)
	l2:SetPoint("TOPLEFT", 0, -34)
	local quick = Button(p, L["MODO TECLAS RÁPIDO"], 190, 24, function() HUI:QuickKeybind() end)
	quick:SetPoint("TOPLEFT", 0, -54)
	quick:SetPrimary()
	local blizz = Button(p, L["TODOS LOS ATAJOS (BLIZZARD)"], 210, 24, function()
		if InCombatLockdown() then return end
		CF.frame:Hide()
		if Settings and Settings.OpenToCategory and Settings.KEYBINDINGS_CATEGORY_ID then
			pcall(Settings.OpenToCategory, Settings.KEYBINDINGS_CATEGORY_ID)
		end
	end)
	blizz:SetPoint("LEFT", quick, "RIGHT", 8, 0)
	local bar3 = Button(p, L["BARRA 3 → BANK B"], 160, 24, function() StaticPopup_Show("ENSO_MIGRATE_BAR3") end)
	bar3:SetPoint("LEFT", blizz, "RIGHT", 8, 0)
	bar3:SetScript("OnEnter", function(self)
		self.bg:SetVertexColor(unpack(HB.hover))
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(L["Pasar hechizos y teclas de la barra 3 a BANK B"], 1, 1, 1)
		GameTooltip:AddLine(L["Por personaje · los hechizos se intercambian"], 0.6, 0.6, 0.6)
		GameTooltip:Show()
	end)
	bar3:SetScript("OnLeave", function(self) self.bg:SetVertexColor(unpack(self.col or HB.ctl)) GameTooltip:Hide() end)

	Section(p, L["ATAJOS DE ENSO"], -96)
	local l3 = Label(p, L["Clic en la tecla y pulsa la combinación (Mayús/Ctrl/Alt + tecla) · clic derecho = borrar · ESC = cancelar."], 8)
	l3:SetPoint("TOPLEFT", 0, -116)

	self.bindRows = {}
	for i, def in ipairs(BINDINGS) do
		local cmd, label = def[1], def[2]
		local y = -136 - (i - 1) * 28
		local name = Label(p, label, 9, C.text)
		name:SetPoint("TOPLEFT", 0, y - 5)
		local key = Button(p, "—", 200, 22, function() end)
		key:SetPoint("TOPLEFT", 300, y)
		key:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		key.cmd = cmd
		key:SetScript("OnClick", function(self, button)
			if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
			HUI:Sound("click")
			if button == "RightButton" then
				CF:StopCapture()
				for _, k in ipairs({ GetBindingKey(self.cmd) }) do SetBinding(k) end
				SaveBindings(GetCurrentBindingSet())
				CF:RefreshKeybinds()
			else
				CF:StartCapture(self)
			end
		end)
		key:SetScript("OnKeyDown", function(self, k)
			if CF.capturing ~= self then return end
			if k == "ESCAPE" then CF:StopCapture() return end
			if MODIFIER_KEYS[k] then return end
			local combo = (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "")
				.. (IsShiftKeyDown() and "SHIFT-" or "") .. k
			-- Quitar las teclas anteriores de este atajo y asignar la nueva
			for _, old in ipairs({ GetBindingKey(self.cmd) }) do SetBinding(old) end
			if SetBinding(combo, self.cmd) then
				SaveBindings(GetCurrentBindingSet())
				HUI:Print(label .. " → " .. combo)
			end
			CF:StopCapture()
		end)
		self.bindRows[i] = key
	end
end

function CF:StartCapture(btn)
	self:StopCapture()
	self.capturing = btn
	btn.text:SetText(L["PULSA UNA TECLA..."])
	btn:SetColor({ C.accent[1] * 0.7, C.accent[2] * 0.7, C.accent[3] * 0.7, 1 })
	btn:EnableKeyboard(true)
end

function CF:StopCapture()
	local btn = self.capturing
	self.capturing = nil
	if btn then
		btn:EnableKeyboard(false)
		btn:SetColor(nil)
	end
	self:RefreshKeybinds()
end

function CF:RefreshKeybinds()
	for _, key in ipairs(self.bindRows or {}) do
		if self.capturing ~= key then key.text:SetText(BindingText(key.cmd)) end
	end
end

---------------------------------------------------------------------------
-- CLICK CAST: hechizos, macros y acciones → botón del ratón o tecla
---------------------------------------------------------------------------
local CC_ROWS, CC_ROW_H, CC_LIST_W, CC_RIGHT = 10, 26, 336, 356
local CC_BIND_H = 28

local function CCIcon(tex, icon)
	tex:SetTexture(icon or 134400) -- interrogación
	if type(icon) == "string" and icon:find("Enso", 1, true) then
		tex:SetTexCoord(0, 1, 0, 1)
		tex:SetVertexColor(unpack(C.text))
	else
		tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		tex:SetVertexColor(1, 1, 1)
	end
end

local function CCText(parent, size, color, w)
	local t = HUI:CreateText(parent, size, color, true)
	t:SetJustifyH("LEFT")
	t:SetWordWrap(false)
	if w then t:SetWidth(w) end
	return t
end

function CF:BuildClickCast(p)
	local CC = HUI.ClickCast
	self.ccPage, self.ccTab, self.ccScope = p, "SPELL", "UNIT"

	Section(p, L["CLICK CAST · HECHIZOS Y MACROS"], 0)
	local l1 = Label(p, L["1) Elige un hechizo, macro o acción  ·  2) elige DÓNDE  ·  3) haz clic en el recuadro para que escuche"], 8)
	l1:SetPoint("TOPLEFT", 0, -20)
	local l2 = Label(p, L["4) pulsa el botón del ratón sobre el recuadro, una tecla o la rueda (con Mayús / Ctrl / Alt si quieres)."], 8)
	l2:SetPoint("TOPLEFT", 0, -34)
	if CC and CC.foreign then
		local warn = Label(p, L["Clique está activo: Enso no aplica sus asignaciones para no pisarlo."], 9, C.accent)
		warn:SetPoint("TOPLEFT", CC_RIGHT, -20)
	end

	-- Pestañas y buscador
	self.ccTabs = Choice(p, { { "SPELL", L["HECHIZOS"] }, { "MACRO", "MACROS" }, { "SPECIAL", L["ACCIONES"] } }, 106,
		function() return CF.ccTab end,
		function(v) CF.ccTab = v CF.ccOffset = 0 CF:RefreshClickCast(true) end)
	self.ccTabs:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -56)

	local search = CreateFrame("EditBox", nil, p)
	search:SetSize(CC_LIST_W, 22)
	search:SetPoint("TOPLEFT", 0, -88)
	search:SetAutoFocus(false)
	search:SetFont(M.font, HUI:FS(10), "")
	search:SetTextColor(unpack(C.text))
	search:SetTextInsets(8, 8, 0, 0)
	search:SetMaxLetters(30)
	BG(search, TRACK)
	BD(search)
	local ph = HUI:CreateText(search, 9, C.dim)
	ph:SetPoint("LEFT", 8, 0)
	ph:SetText(L["Buscar"])
	search:SetScript("OnTextChanged", function(self)
		ph:SetShown(self:GetText() == "")
		CF.ccOffset = 0
		CF:RefreshClickCast(true)
	end)
	search:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
	search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	search:SetScript("OnHide", function(self) self:ClearFocus() end)
	self.ccSearch = search

	-- Lista (con rueda)
	local list = CreateFrame("Frame", nil, p)
	list:SetSize(CC_LIST_W, CC_ROWS * CC_ROW_H + 4)
	list:SetPoint("TOPLEFT", 0, -116)
	BG(list, TRACK)
	BD(list)
	list:EnableMouseWheel(true)
	list:SetScript("OnMouseWheel", function(_, delta)
		local max = math.max(0, #(CF.ccData or {}) - CC_ROWS)
		CF.ccOffset = math.max(0, math.min(max, (CF.ccOffset or 0) - delta * 3))
		CF:RefreshClickCastList()
	end)
	local thumb = list:CreateTexture(nil, "OVERLAY")
	thumb:SetColorTexture(C.dim[1], C.dim[2], C.dim[3], 0.8)
	thumb:SetWidth(3)
	list.thumb = thumb
	self.ccList = list
	self.ccRows = {}
	for i = 1, CC_ROWS do
		local r = CreateFrame("Button", nil, list)
		r:SetSize(CC_LIST_W - 10, CC_ROW_H - 2)
		r:SetPoint("TOPLEFT", 3, -3 - (i - 1) * CC_ROW_H)
		r.bg = r:CreateTexture(nil, "BACKGROUND")
		r.bg:SetAllPoints()
		r.bg:SetColorTexture(1, 1, 1, 1)
		r.bg:SetVertexColor(unpack(CLEAR))
		r.icon = r:CreateTexture(nil, "ARTWORK")
		r.icon:SetSize(20, 20)
		r.icon:SetPoint("LEFT", 2, 0)
		r.name = CCText(r, 9, C.text, 170)
		r.name:SetPoint("LEFT", r.icon, "RIGHT", 8, 0)
		r.key = CCText(r, 8, C.accent, 120)
		r.key:SetJustifyH("RIGHT")
		r.key:SetPoint("RIGHT", -4, 5)
		r.sub = CCText(r, 7, C.dim, 120)
		r.sub:SetJustifyH("RIGHT")
		r.sub:SetPoint("RIGHT", -4, -6)
		r:SetScript("OnClick", function(self)
			HUI:Sound("click")
			CF.ccSel = self.entry
			if CF.ccCapture then CF.ccCapture:Arm(false) end
			CF:RefreshClickCast()
		end)
		r:SetScript("OnEnter", function(self)
			if CF.ccSel ~= self.entry then self.bg:SetVertexColor(unpack(HB.hover)) end
			if self.entry and self.entry.kind == "spell" and self.entry.id then
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				pcall(GameTooltip.SetSpellByID, GameTooltip, self.entry.id)
				GameTooltip:Show()
			end
		end)
		r:SetScript("OnLeave", function(self)
			if CF.ccSel ~= self.entry then self.bg:SetVertexColor(unpack(CLEAR)) end
			GameTooltip:Hide()
		end)
		self.ccRows[i] = r
	end
	self.ccEmpty = Label(list, L["Nada que mostrar."], 9, C.dim)
	self.ccEmpty:SetPoint("CENTER")

	-- Columna derecha: lo elegido, DÓNDE y el recuadro de captura
	local icon = p:CreateTexture(nil, "ARTWORK")
	icon:SetSize(40, 40)
	icon:SetPoint("TOPLEFT", CC_RIGHT, -56)
	self.ccSelIcon = icon
	local selName = CCText(p, 11, C.text, 236)
	selName:SetPoint("TOPLEFT", CC_RIGHT + 50, -60)
	self.ccSelName = selName
	local selSub = CCText(p, 8, C.dim, 236)
	selSub:SetPoint("TOPLEFT", CC_RIGHT + 50, -80)
	self.ccSelSub = selSub

	local where = Label(p, L["DÓNDE"], 9, C.text)
	where:SetPoint("TOPLEFT", CC_RIGHT, -118)
	self.ccScopes = Choice(p, { { "UNIT", L["MARCOS"] }, { "GLOBAL", L["SIEMPRE"] } }, 100,
		function() return CF.ccScope end,
		function(v) CF.ccScope = v CF:RefreshClickCast() end)
	self.ccScopes:SetPoint("TOPLEFT", p, "TOPLEFT", CC_RIGHT + 70, -114)
	local scopeNote = HUI:CreateText(p, 8, C.dim, true)
	scopeNote:SetPoint("TOPLEFT", CC_RIGHT, -144)
	scopeNote:SetWidth(284)
	scopeNote:SetJustifyH("LEFT")
	self.ccScopeNote = scopeNote

	local cap = CreateFrame("Button", nil, p)
	cap:SetSize(284, 80)
	cap:SetPoint("TOPLEFT", CC_RIGHT, -188)
	cap.bg = BG(cap, C.bgHi)
	BD(cap)
	cap.text = HUI:CreateText(cap, 9, C.text, true)
	cap.text:SetPoint("CENTER")
	cap.text:SetWidth(270)
	cap:RegisterForClicks("AnyUp")
	cap:EnableMouseWheel(true)
	-- Dos pasos: el primer clic SOLO pone el recuadro a escuchar (no asigna);
	-- lo siguiente (botón del ratón sobre el recuadro, tecla o rueda) es lo
	-- que se asigna. ESC, cambiar de hechizo u ocultar la página cancelan.
	local function hot(on)
		local col = HB.ctl
		if cap.armed then col = { C.accent[1] * 0.55, C.accent[2] * 0.55, C.accent[3] * 0.55, 1 }
		elseif on and CF.ccSel then col = { C.border[1], C.border[2], C.border[3], 1 } end
		cap.bg:SetVertexColor(unpack(col))
	end
	function cap:Arm(on)
		self.armed = on and CF.ccSel and true or false
		self:EnableKeyboard(self.armed)
		hot(self:IsMouseOver())
		CF:CCCaptureText()
	end
	cap:SetScript("OnClick", function(self, button)
		if not CF.ccSel then return end
		if not self.armed then self:Arm(true) return end
		local k = CC and CC.MOUSE_KEY[button]
		if k then
			CF:CCAssign(CC:Mods() .. k)
			self:Arm(false)
		end
	end)
	cap:SetScript("OnMouseWheel", function(self, delta)
		if not self.armed then return end
		CF:CCAssign(CC:Mods() .. (delta > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN"))
		self:Arm(false)
	end)
	cap:SetScript("OnEnter", function() hot(true) end)
	cap:SetScript("OnLeave", function() hot(false) end)
	cap:SetScript("OnHide", function(self) self:Arm(false) end)
	cap:SetScript("OnKeyDown", function(self, k)
		if MODIFIER_KEYS[k] then return end
		if k == "ESCAPE" then self:Arm(false) return end
		CF:CCAssign(CC:Mods() .. k)
		self:Arm(false)
	end)
	self.ccCapture = cap

	-- Quitar lo asignado al hechizo / macro elegido
	local remove = Button(p, L["QUITAR"], 80, 20, function()
		local sel = CF.ccSel
		if not (CC and sel) then return end
		local n = CC:RemoveFor(sel)
		CF.ccMsg:SetTextColor(unpack(C.accent))
		CF.ccMsg:SetText(n > 0 and string.format(L["%s: %d asignaciones quitadas"], sel.name, n) or L["No tenía asignaciones."])
		CF:RefreshClickCast()
	end)
	remove:SetPoint("TOPRIGHT", cap, "BOTTOMRIGHT", 0, -8)
	self.ccRemove = remove

	local keysNow = HUI:CreateText(p, 8, C.text, true)
	keysNow:SetPoint("TOPLEFT", CC_RIGHT, -278)
	keysNow:SetWidth(196)
	keysNow:SetJustifyH("LEFT")
	self.ccKeysNow = keysNow
	local msg = HUI:CreateText(p, 8, C.accent, true)
	msg:SetPoint("TOPLEFT", CC_RIGHT, -330)
	msg:SetWidth(284)
	msg:SetJustifyH("LEFT")
	self.ccMsg = msg

	-- Asignaciones
	local y = -(116 + CC_ROWS * CC_ROW_H + 4 + 26)
	Section(p, L["ASIGNACIONES"], y)
	local note = Label(p, L["× = quitar. MARCOS: al pasar el ratón por jugador, objetivo, grupo, banda... · SIEMPRE: como un atajo."], 8)
	note:SetPoint("TOPLEFT", 0, y - 20)
	local clear = Button(p, L["BORRAR TODO"], 110, 20, function()
		if not CC then return end
		CC:Clear()
		CF.ccMsg:SetText("")
		CF:RefreshClickCast()
	end)
	clear:SetPoint("TOPLEFT", 530, y - 40)
	-- Clics por defecto de WoW: izquierdo = seleccionar · derecho = menú
	local defaults = Button(p, L["CLICS DE WOW"], 120, 20, function()
		if not CC then return end
		CC:AddDefaults()
		CF.ccMsg:SetTextColor(unpack(C.accent))
		CF.ccMsg:SetText(L["CLIC IZQUIERDO → SELECCIONAR OBJETIVO\nCLIC DERECHO → MENÚ DE LA UNIDAD (en MARCOS)"])
		CF:RefreshClickCast()
	end)
	defaults:SetPoint("RIGHT", clear, "LEFT", -8, 0)
	defaults:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(L["CLICS DE WOW"], 1, 1, 1)
		GameTooltip:AddLine(L["Clic izquierdo = seleccionar objetivo y clic derecho = menú de la unidad en los marcos, como en WoW. Sustituye lo que tuvieran esos clics sin modificador."], 0.8, 0.8, 0.8, true)
		GameTooltip:Show()
	end)
	defaults:HookScript("OnLeave", GameTooltip_Hide)
	self.ccCount = HUI:CreateText(p, 8, C.dim, true)
	self.ccCount:SetPoint("TOPLEFT", 0, y - 44)
	local holder = CreateFrame("Frame", nil, p)
	holder:SetSize(CW, CC_BIND_H)
	holder:SetPoint("TOPLEFT", 0, y - 68)
	self.ccHolder, self.ccBindRows = holder, {}
	self.ccNone = Label(holder, L["Todavía no hay asignaciones."], 9, C.dim)
	self.ccNone:SetPoint("TOPLEFT", 0, -6)

	if CC then CC.onChange = function() if CF.frame and CF.frame:IsShown() and CF.section == "CLICK CAST" then CF:RefreshClickCast() end end end
end

function CF:CCAssign(key)
	local CC = HUI.ClickCast
	local sel = self.ccSel
	if not (CC and sel and key) then return end
	HUI:Sound("click")
	local ok, info = CC:Add(sel, key, self.ccScope)
	local text
	if ok then
		text = CC:KeyText(key) .. "  →  " .. sel.name
		if info and info ~= sel.name then text = text .. "\n" .. L["(reemplaza a "] .. info .. ")" end
		if self.ccScope ~= "GLOBAL" and (key == "BUTTON1" or key == "BUTTON2") then
			text = text .. "\n" .. L["Sin modificador sustituye a seleccionar objetivo / menú en los marcos."]
		end
		if InCombatLockdown() then text = text .. "\n" .. L["Se aplicará al salir de combate."] end
		self.ccMsg:SetTextColor(unpack(C.accent))
	else
		text = info or ""
		self.ccMsg:SetTextColor(unpack(C.warn or C.accent))
	end
	self.ccMsg:SetText(text)
	self:RefreshClickCast()
end

-- Texto del recuadro de captura: elegir · listo para escuchar · escuchando
function CF:CCCaptureText()
	local cap = self.ccCapture
	if not cap then return end
	if not self.ccSel then
		cap.text:SetText(L["Primero elige un hechizo, macro o acción"])
		cap.text:SetTextColor(unpack(C.dim))
	elseif cap.armed then
		cap.text:SetText(L["ESCUCHANDO…\nhaz clic aquí con el botón que quieras, pulsa una tecla o gira la rueda\n(ESC cancela)"])
		cap.text:SetTextColor(unpack(C.text))
	else
		cap.text:SetText(L["HAZ CLIC AQUÍ para asignar\n(el clic solo prepara; lo siguiente que pulses es lo que se asigna)"])
		cap.text:SetTextColor(unpack(C.text))
	end
end

function CF:RefreshClickCastList()
	local data = self.ccData or {}
	local off = self.ccOffset or 0
	local CC = HUI.ClickCast
	for i, r in ipairs(self.ccRows or {}) do
		local e = data[off + i]
		r.entry = e
		r:SetShown(e ~= nil)
		if e then
			CCIcon(r.icon, e.icon)
			r.name:SetText(e.name)
			r.sub:SetText(e.sub and HUI:SafeUpper(e.sub) or "")
			local keys = CC and CC:KeysFor(e) or {}
			local kt = keys[1] and CC:KeyText(keys[1].key) or ""
			if #keys > 1 then kt = kt .. " +" .. (#keys - 1) end
			r.key:SetText(kt)
			local sel = self.ccSel and self.ccSel.kind == e.kind and self.ccSel.name == e.name
			r.bg:SetVertexColor(unpack(sel and SEL or CLEAR))
			r.name:SetTextColor(unpack(sel and C.text or (keys[1] and C.text or C.dim)))
		end
	end
	self.ccEmpty:SetShown(#data == 0)
	local list = self.ccList
	local n = #data
	if n > CC_ROWS then
		local h = list:GetHeight() - 6
		local th = math.max(16, h * CC_ROWS / n)
		local frac = off / (n - CC_ROWS)
		list.thumb:ClearAllPoints()
		list.thumb:SetPoint("TOPRIGHT", -2, -3 - (h - th) * frac)
		list.thumb:SetHeight(th)
		list.thumb:Show()
	else
		list.thumb:Hide()
	end
end

-- reload = volver a leer el libro de hechizos / macros
function CF:RefreshClickCast(reload)
	local CC = HUI.ClickCast
	if not (CC and self.ccPage) then return end
	self.ccTabs:Refresh()
	self.ccScopes:Refresh()
	if reload or not self.ccData then
		local src = self.ccTab == "MACRO" and CC:Macros() or self.ccTab == "SPECIAL" and CC:Specials() or CC:Spells()
		local q = Norm(self.ccSearch:GetText() or "")
		local out = {}
		for _, e in ipairs(src) do
			if q == "" or Norm(e.name):find(q, 1, true) then out[#out + 1] = e end
		end
		self.ccData = out
		local max = math.max(0, #out - CC_ROWS)
		self.ccOffset = math.min(self.ccOffset or 0, max)
	end
	self:RefreshClickCastList()

	-- Lo elegido
	local sel = self.ccSel
	if sel then
		CCIcon(self.ccSelIcon, sel.icon)
		self.ccSelIcon:Show()
		self.ccSelName:SetText(sel.name)
		self.ccSelSub:SetText(HUI:SafeUpper(sel.sub or ""))
		self:CCCaptureText()
		local parts = {}
		for _, b in ipairs(CC:KeysFor(sel)) do
			parts[#parts + 1] = CC:KeyText(b.key) .. " (" .. (b.scope == "GLOBAL" and L["SIEMPRE"] or L["MARCOS"]) .. ")"
		end
		self.ccKeysNow:SetText(L["ASIGNADO: "] .. (#parts > 0 and table.concat(parts, ", ") or "—"))
		self.ccRemove:SetShown(#parts > 0)
	else
		self.ccSelIcon:Hide()
		self.ccSelName:SetText(L["Elige algo de la lista"])
		self.ccSelSub:SetText("")
		self:CCCaptureText()
		self.ccKeysNow:SetText("")
		self.ccRemove:Hide()
	end
	self.ccScopeNote:SetText(self.ccScope == "GLOBAL"
		and L["SIEMPRE: funciona en cualquier parte, como un atajo de teclado (no toca tus atajos de Blizzard). Clic izquierdo / derecho no se permiten."]
		or L["MARCOS: solo con el ratón encima de un marco de unidad; el hechizo va a esa unidad (ideal para curar al grupo o la banda)."])

	-- Lista de asignaciones
	local binds = CC:Binds()
	local holder = self.ccHolder
	for i, b in ipairs(binds) do
		local r = self.ccBindRows[i]
		if not r then
			r = CreateFrame("Frame", nil, holder)
			r:SetSize(CW, CC_BIND_H - 2)
			r:SetPoint("TOPLEFT", 0, -(i - 1) * CC_BIND_H)
			BG(r, TRACK)
			r.icon = r:CreateTexture(nil, "ARTWORK")
			r.icon:SetSize(20, 20)
			r.icon:SetPoint("LEFT", 4, 0)
			r.name = CCText(r, 9, C.text, 230)
			r.name:SetPoint("LEFT", r.icon, "RIGHT", 8, 0)
			r.key = CCText(r, 9, C.accent, 200)
			r.key:SetPoint("LEFT", 270, 0)
			r.scope = CCText(r, 8, C.dim, 90)
			r.scope:SetPoint("LEFT", 480, 0)
			r.del = Button(r, "×", 22, 20, function(btn)
				CC:Remove(btn.index)
				CF:RefreshClickCast()
			end)
			r.del:SetPoint("RIGHT", -4, 0)
			self.ccBindRows[i] = r
		end
		r.del.index = i
		CCIcon(r.icon, b.icon)
		local name = b.kind == "spell" and (CC.SpellName(b.id) or b.name) or b.name
		r.name:SetText(name or "?")
		r.key:SetText(CC:KeyText(b.key))
		r.scope:SetText(b.scope == "GLOBAL" and L["SIEMPRE"] or L["MARCOS"])
		r:Show()
	end
	for i = #binds + 1, #self.ccBindRows do self.ccBindRows[i]:Hide() end
	self.ccNone:SetShown(#binds == 0)
	holder:SetHeight(math.max(1, #binds) * CC_BIND_H)
	self.ccCount:SetText(string.format(L["%d asignaciones · %d marcos registrados"], #binds, CC:Count()))
	if self.section == "CLICK CAST" then
		FitPage(self.ccPage)
		self:UpdateScrollbar()
	end
end

---------------------------------------------------------------------------
-- GENERAL
---------------------------------------------------------------------------
function CF:BuildGeneral(p)
	-- Pestañas: GENERAL · IP-1 (diseñador de la barra de datos)
	local subs = PageTabs(p, { "GENERAL", L["IP-1 · BARRA DE DATOS"] })
	self:BuildDataDesigner(subs[2])
	p = subs[1]
	local st = HUI.db.style
	Section(p, L["ESCALA"], 0)
	local l1 = Label(p, L["PANELES DE ENSO"])
	l1:SetPoint("TOPLEFT", 0, -24)
	self.uiScale = Slider(p, 300, 0.3, 1.5, 0.05,
		function() return st.uiScale or 1 end,
		function(v) st.uiScale = v HUI:ApplyAllLayouts() end)
	self.uiScale:SetPoint("TOPLEFT", 190, -20)

	local l2 = Label(p, L["INTERFAZ DEL JUEGO (BLIZZARD)"])
	l2:SetPoint("TOPLEFT", 0, -52)
	-- Blizzard no baja de 0.64; por debajo HUI:SetGameScale escala UIParent (Style.lua)
	self.gameScale = Slider(p, 300, HUI.GAME_SCALE_MIN, HUI.GAME_SCALE_MAX, 0.01,
		function() return HUI:GetGameScale() end,
		function(v)
			if not HUI:SetGameScale(v) then return HUI:Print(L["No disponible en combate."]) end
		end)
	self.gameScale:SetPoint("TOPLEFT", 190, -48)

	-- Letra de todos los paneles (se aplica al recargar: los textos toman su
	-- tamaño al crearse). Los UF, grupo, banda y BG-1 tienen además la suya.
	local l3 = Label(p, L["LETRA DE LOS PANELES"])
	l3:SetPoint("TOPLEFT", 0, -80)
	self.fontScaleSl = Slider(p, 300, 0.8, 1.4, 0.05,
		function() return st.fontScale or 1 end,
		function(v)
			v = math.floor(v * 100 + 0.5) / 100
			if v ~= (st.fontScale or 1) then st.fontScale = v CF:NeedReload() end
		end)
	self.fontScaleSl:SetPoint("TOPLEFT", 190, -76)

	Section(p, L["INTERFAZ"], -114)
	local snd = Choice(p, { { true, "SOUNDS ON" }, { false, "SOUNDS OFF" } }, 110,
		function() return HUI.db.sound ~= false end,
		function(v) HUI.db.sound = v end)
	snd:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -136)
	self.generalChoices = { snd }

	-- Personaje (CP-1 / CP-2)
	local function CO(k) return function() return not (HUI.db.character and HUI.db.character[k] == false) end end
	local function CS(k)
		return function(v)
			HUI.db.character = HUI.db.character or {}
			HUI.db.character[k] = v
			if k == "replaceKey" and HUI.Character and HUI.Character.UpdateKey then HUI.Character:UpdateKey() end
		end
	end
	Section(p, L["PERSONAJE"], -172)
	local cKey = Choice(p, { { true, L["TECLA C: CP-1"] }, { false, L["TECLA C: BLIZZARD"] } }, 136,
		CO("replaceKey"), CS("replaceKey"))
	cKey:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -194)
	local cIns = Choice(p, { { true, L["INSPECCIÓN: CP-2"] }, { false, L["INSPECCIÓN: BLIZZARD"] } }, 136,
		CO("inspect"), CS("inspect"))
	cIns:SetPoint("TOPLEFT", p, "TOPLEFT", 324, -194)
	table.insert(self.generalChoices, cKey)
	table.insert(self.generalChoices, cIns)

	Section(p, L["ACCESOS"], -230)
	local edit = Button(p, L["EDITAR DISEÑO (MOVE)"], 170, 24, function()
		CF.frame:Hide()
		HUI:SetLocked(false)
	end)
	edit:SetPoint("TOPLEFT", 0, -252)
	local drawer = Button(p, "DRAWER", 100, 24, function() if HUI.ToggleDrawer then HUI:ToggleDrawer() end end)
	drawer:SetPoint("LEFT", edit, "RIGHT", 6, 0)
	local mv = Label(p, L["El tooltip, la letra del chat y el vendedor tienen ahora su página: TOOLTIP, CHAT y AUTOMATION. El tamaño y la opacidad de cada panel, en PANELS."], 8)
	mv:SetPoint("TOPLEFT", 0, -288)
	mv:SetWidth(CW)
	mv:SetJustifyH("LEFT")
end

---------------------------------------------------------------------------
-- TOOLTIP (TT-1): antes repartido en GENERAL
---------------------------------------------------------------------------
function CF:BuildTooltip(p)
	local list, y = {}, 0
	local function TO(k, default)
		return function()
			local v = HUI.db.tooltip and HUI.db.tooltip[k]
			if v == nil then return default end
			return v
		end
	end
	local function TS(k) return function(v) HUI.db.tooltip = HUI.db.tooltip or {} HUI.db.tooltip[k] = v end end
	local function Row(label, items, w, k, default)
		local l = Label(p, label)
		l:SetPoint("TOPLEFT", 0, y - 4)
		local c = Choice(p, items, w, TO(k, default), TS(k))
		c:SetPoint("TOPLEFT", p, "TOPLEFT", 200, y)
		list[#list + 1] = c
		y = y - 28
	end
	Section(p, L["TT-1 TOOLTIPS"], y) y = y - 22
	Row(L["DÓNDE SALE"], { { true, L["EN EL CURSOR"] }, { false, L["FIJO (TT-1)"] } }, 120, "cursor", false)
	Row(L["IDS"], { { true, L["CON IDS"] }, { false, L["SIN IDS"] } }, 120, "ids", true)
	Row(L["EN COMBATE"], { { false, L["VER"] }, { true, L["OCULTAR"] } }, 120, "hideInCombat", false)
	Row(L["MATERIALES"], { { true, L["PARA QUÉ PROFESIÓN"] }, { false, L["NADA"] } }, 120, "reagents", true)
	Row(L["ANIMACIÓN"], { { true, L["ANIMADO"] }, { false, L["SIN ANIMAR"] } }, 120, "anim", true)
	Row(L["TECLA EN LAS BARRAS"], { { true, L["CON TECLA"] }, { false, L["SIN TECLA"] } }, 120, "keys", true)
	local tl = Label(p, L["TAMAÑO"])
	tl:SetPoint("TOPLEFT", 0, y - 4)
	local sl = Slider(p, 300, 0.8, 1.6, 0.05,
		function() return HUI.db.tooltip and HUI.db.tooltip.scale or 1 end,
		function(v)
			v = math.floor(v * 100 + 0.5) / 100
			HUI.db.tooltip = HUI.db.tooltip or {}
			HUI.db.tooltip.scale = (v ~= 1) and v or nil
			local tt = HUI.modules.Tooltip
			if tt and tt.ApplyScale then tt:ApplyScale() end
		end)
	sl:SetPoint("TOPLEFT", 200, y)
	list[#list + 1] = sl
	y = y - 30
	local n = Label(p, L["FIJO: TT-1 se coloca en MOVE UI. MATERIALES: en los objetos de profesión, para cuál sirven."], 8)
	n:SetPoint("TOPLEFT", 0, y)
	n:SetWidth(CW)
	n:SetJustifyH("LEFT")
	self.tooltipChoices = list
end

function CF:RefreshTooltip()
	for _, c in ipairs(self.tooltipChoices or {}) do c:Refresh() end
end

function CF:RefreshGeneral()
	self.uiScale:Refresh()
	self.fontScaleSl:Refresh()
	self.gameScale:Refresh()
	for _, c in ipairs(self.generalChoices) do c:Refresh() end
	if self.ttScale then self.ttScale:Refresh() end
	self:RefreshDataDesigner()
end

---------------------------------------------------------------------------
-- STYLE
---------------------------------------------------------------------------
function CF:BuildStyle(p)
	local st = HUI.db.style
	Section(p, L["TEMA"], 0)
	local themes = {}
	for _, t in ipairs(HUI.THEMES) do themes[#themes + 1] = { t.key, t.name } end
	self.themeChoice = Choice(p, themes, 86, function() return st.theme end,
		function(v) st.theme = v CF:ApplyStyleLive() end)
	self.themeChoice:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -22)
	local tn = Label(p, L["DARK = negro suave · GRAPHITE = grafito · CARBON = negro puro · MONO = grises neutros · GUNMETAL = metal frío · INDIGO = índigo (POP) · NAVY = azul marino con borde cian."], 8)
	tn:SetPoint("TOPLEFT", 0, -48)

	Section(p, L["COLOR DE ACENTO"], -74)
	self.swatches = {}
	for i, a in ipairs(HUI.ACCENTS) do
		local b = CreateFrame("Button", nil, p)
		b:SetSize(36, 22)
		b:SetPoint("TOPLEFT", (i - 1) * 42, -96)
		local t = b:CreateTexture(nil, "ARTWORK")
		t:SetPoint("TOPLEFT", 3, -3)
		t:SetPoint("BOTTOMRIGHT", -3, 3)
		t:SetColorTexture(a.color[1], a.color[2], a.color[3], 1)
		BD(b)
		b.key = a.key
		b:SetScript("OnClick", function()
			HUI:Sound("click")
			st.accent = a.key
			CF:ApplyStyleLive()
		end)
		self.swatches[i] = b
	end
	local an = Label(p, L["LEDs de alerta, línea roja entre UF-1/UF-2, objetivo, interrupciones..."], 8)
	an:SetPoint("TOPLEFT", 0, -124)

	Section(p, L["SOMBRA"], -150)
	-- Sombra suave bajo los paneles (en vivo)
	self.shadowChoice = Choice(p, { { "AUTO", L["CON SOMBRA"] }, { "OFF", L["SIN SOMBRA"] } }, 110,
		function() return (HUI.db.style.shadowMode == "OFF") and "OFF" or "AUTO" end,
		function(v) st.shadowMode = v HUI:ApplyShapeAll() end)
	self.shadowChoice:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -172)
	-- ESTELAR > BRILLO DEL MARCO: halo cian quieto alrededor de los paneles
	-- (apagado de serie; al recargar)
	if HUI.isEstelar then
		local gl = Label(p, L["BRILLO DEL MARCO"])
		gl:SetPoint("TOPLEFT", 250, -176)
		self.glowChoice = Choice(p, { { false, L["SIN BRILLO"] }, { true, L["CON BRILLO"] } }, 96,
			function() return HUI.db.style.glow and true or false end,
			function(v) st.glow = v or nil CF:NeedReload() end)
		self.glowChoice:SetPoint("TOPLEFT", p, "TOPLEFT", 420, -172)
	end

	Section(p, L["FUENTE"], -206)
	-- Fuentes de licencia abierta (Style.lua HUI.FONTS); al recargar
	local fonts, f1, f2 = CF.FontItems(), {}, {}
	for i, it in ipairs(fonts) do table.insert(i <= 5 and f1 or f2, it) end
	local function FontRow(items, yy)
		local c = Choice(p, items, 118,
			function() return HUI.db.style.font or "CHAKRA" end,
			function(v)
				HUI:SetFontLive(v)
				if CF.fontChoice2 then CF.fontChoice:Refresh() CF.fontChoice2:Refresh() end
				CF:RefreshDesigners()
			end)
		c:SetPoint("TOPLEFT", p, "TOPLEFT", 0, yy)
		return c
	end
	self.fontChoice = FontRow(f1, -226)
	self.fontChoice2 = FontRow(f2, -250)
	local lf = Label(p, L["Todas de licencia abierta (OFL). También en LibSharedMedia: elígelas en el menú de fuentes de Details, WeakAuras, Plater, BigWigs..."], 8)
	lf:SetPoint("TOPLEFT", 0, -280)
	self.globalFontChoice = Choice(p, { { false, L["SOLO ENSO"] }, { true, L["EN TODO EL JUEGO"] } }, 160,
		function() return HUI.db.style.globalFont and true or false end,
		function(v)
			HUI.db.style.globalFont = v or nil
			-- Activar se aplica al momento; devolver las fuentes de Blizzard, al recargar
			if v then HUI:ApplyGlobalFont() else CF:NeedReload() end
		end)
	self.globalFontChoice:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -298)
	local lg = Label(p, L["EN TODO EL JUEGO: menús y ventanas de Blizzard, nombres, números de daño y addons que usan las fuentes del juego. Sin cirílico/asiático."], 8)
	lg:SetPoint("TOPLEFT", 0, -324)
	lg:SetWidth(CW)
	lg:SetWordWrap(true)
	lg:SetJustifyH("LEFT")

	self:BuildFrameColors(p, self:BuildClassIcons(p, self:BuildAnims(p, -368)))
end

---------------------------------------------------------------------------
-- ANIMACIONES (STYLE, solo ZEN y POP): los efectos de agua y tinta (Anim.lua).
-- Se lee y escribe siempre por HUI:AnimCfg(), que es la tabla del estilo
-- puesto. Todo en vivo.
---------------------------------------------------------------------------
local ANIM_ROWS = {
	{ "flow", L["VIDA QUE FLUYE"] }, { "trail", L["RASTRO DE DAÑO"] },
	{ "brush", L["PINCELADA DEL CÍRCULO"] }, { "tip", L["PUNTA DE PINCEL"] },
	{ "fade", L["FUNDIDOS"] }, { "drops", L["GOTAS DE RECURSO"] },
	{ "press", L["ONDA AL PULSAR"] }, { "ink", L["TINTA EN LAS REUTILIZACIONES"] },
	{ "proc", L["TRAZO EN LOS PROCS"] },
}
-- Devuelve dónde empieza la sección siguiente (en otros estilos, la misma y)
function CF:BuildAnims(p, y)
	if not (HUI.isMinimal or HUI.isAlegre) then return y end
	self.animRows, self.animChildren = {}, {}
	Section(p, L["ANIMACIONES"], y) y = y - 22
	local yesNo = { { true, L["SÍ"] }, { false, "NO" } }
	local function Row(x, yy, key, text, items, w, child)
		local off = items == yesNo and 210 or 90
		local l = Label(p, text)
		l:SetPoint("TOPLEFT", x, yy - 4)
		-- La etiqueta acaba antes de su control (en inglés o con letra grande)
		l:SetWidth(off - 8)
		l:SetJustifyH("LEFT")
		l:SetWordWrap(false)
		HUI:FitText(l, off - 8, 6)
		local get = function() return HUI:AnimCfg()[key] end
		local set = function(v)
			HUI:AnimCfg()[key] = v
			HUI:AnimChanged()
			CF:RefreshAnims()
		end
		-- items = { min, max }: deslizador (INTENSIDAD 1-5)
		local c = items.slider and Slider(p, 220, items[1], items[2], 1, get, set, "%d")
			or Choice(p, items, w, get, set)
		c:SetPoint("TOPLEFT", p, "TOPLEFT", x + off, yy)
		self.animRows[#self.animRows + 1] = c
		if child then self.animChildren[#self.animChildren + 1] = { label = l, row = c } end
	end
	Row(0, y, "on", L["ANIMACIONES"], yesNo, 70)
	y = y - 28
	for i, r in ipairs(ANIM_ROWS) do
		local col = (i - 1) % 2
		Row(col * 330, y - math.floor((i - 1) / 2) * 26, r[1], r[2], yesNo, 70, true)
	end
	y = y - math.ceil(#ANIM_ROWS / 2) * 26 - 6
	Row(0, y, "level", L["INTENSIDAD"], { 1, 5, slider = true }, nil, true)
	Row(330, y, "speed", L["VELOCIDAD"], { { "LENTA", L["LENTA"] }, { "NORMAL", L["NORMAL"] } }, 80, true)
	y = y - 28
	local n = Label(p, L["Agua y tinta en los paneles de este estilo. En vivo."], 8)
	n:SetPoint("TOPLEFT", 0, y)
	self:RefreshAnims()
	return y - 34
end

function CF:RefreshAnims()
	if not self.animRows then return end
	for _, c in ipairs(self.animRows) do c:Refresh() end
	-- Con el general apagado, el resto se ve atenuado
	local a = HUI:AnimCfg().on and 1 or 0.4
	for _, ch in ipairs(self.animChildren) do
		ch.label:SetAlpha(a)
		if ch.row.track then ch.row.track:SetAlpha(a)
		elseif ch.row.buttons then for _, b in ipairs(ch.row.buttons) do b:SetAlpha(a) end
		else ch.row:SetAlpha(a) end -- deslizador
	end
end

---------------------------------------------------------------------------
-- ICONOS DE CLASE (STYLE): un solo paquete para todo Enso (UF, grupo,
-- placas, avisos de amigos, medidor). Registro en Widgets.lua; los de otros
-- addons (JiberishIcons...) se leen en vivo si están instalados.
---------------------------------------------------------------------------
local ICON_SAMPLE = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "MAGE", "DRUID" }
local ICON_COLS, ICON_CW, ICON_CH, ICON_GAP = 3, 208, 62, 8
function CF:BuildClassIcons(p, y)
	Section(p, L["ICONOS DE CLASE"], y) y = y - 20
	local n = Label(p, L["Un solo estilo para todos los iconos de clase de Enso. En vivo. DE CADA PANEL = el icono de siempre de cada sitio."], 8)
	n:SetPoint("TOPLEFT", 0, y)
	n:SetWidth(CW)
	n:SetJustifyH("LEFT")
	n:SetWordWrap(true)
	y = y - 24
	self.iconCards = {}
	local packs, lastGroup, col = HUI:IconPacks(), false, 0
	local function NewRow() if col > 0 then y = y - ICON_CH - ICON_GAP col = 0 end end
	for _, pk in ipairs(packs) do
		local group = pk.group or false
		if group ~= lastGroup then
			NewRow()
			local g = Label(p, group .. "  ·  " .. L["arte de sus autores, se lee del addon instalado (no viene en Enso)"], 8)
			g:SetPoint("TOPLEFT", 0, y - 2)
			y = y - 18
			lastGroup = group
		end
		local b = CreateFrame("Button", nil, p)
		b:SetSize(ICON_CW, ICON_CH)
		b:SetPoint("TOPLEFT", col * (ICON_CW + ICON_GAP), y)
		b.bg = BG(b, HB.ctl)
		BD(b, HB.edge)
		b.pack = pk
		b.name = HUI:CreateText(b, 9, C.text, true)
		b.name:SetPoint("TOPLEFT", 8, -6)
		b.name:SetPoint("RIGHT", b, "RIGHT", -8, 0)
		b.name:SetJustifyH("LEFT")
		b.name:SetWordWrap(false)
		b.name:SetText(pk.name .. (pk.kind == "spec" and ("  |cff8c8c99" .. L["especialización"] .. "|r") or ""))
		AddWords(p, pk.name)
		b.credit = HUI:CreateText(b, 7, C.dim, false)
		b.credit:SetPoint("TOPLEFT", 8, -19)
		b.credit:SetPoint("RIGHT", b, "RIGHT", -8, 0)
		b.credit:SetJustifyH("LEFT")
		b.credit:SetWordWrap(false)
		b.credit:SetText(pk.credit or "")
		for i, cls in ipairs(ICON_SAMPLE) do
			local t = b:CreateTexture(nil, "ARTWORK")
			t:SetSize(22, 22)
			t:SetPoint("BOTTOMLEFT", 8 + (i - 1) * 27, 7)
			if not HUI:CustomClassIcon(t, cls, nil, true, pk) then t:SetColorTexture(1, 1, 1, 0.06) end
		end
		b:SetScript("OnClick", function()
			HUI:Sound("click")
			HUI:SetIconPack(pk.id)
			CF:RefreshClassIcons()
		end)
		b:SetScript("OnEnter", function(self)
			if HUI:IconPack() ~= pk then self.bg:SetVertexColor(unpack(HB.hover)) end
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:AddLine(pk.name, 1, 1, 1)
			if pk.credit then GameTooltip:AddLine(pk.credit, 0.75, 0.75, 0.75) end
			if pk.desc then GameTooltip:AddLine(pk.desc, 0.75, 0.75, 0.75, true) end
			if pk.site then GameTooltip:AddLine(pk.site, C.accent[1], C.accent[2], C.accent[3]) end
			if pk.kind == "spec" then
				GameTooltip:AddLine(L["Por especialización: donde no se sabe la especialización se usa el icono de siempre."], 0.75, 0.75, 0.75, true)
			end
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() CF:RefreshClassIcons() end)
		self.iconCards[#self.iconCards + 1] = b
		col = col + 1
		if col >= ICON_COLS then NewRow() end
	end
	NewRow()
	if not lastGroup then
		local h = Label(p, L["Instala JiberishIcons (u otro paquete compatible) para ver más estilos aquí."], 8)
		h:SetPoint("TOPLEFT", 0, y - 2)
		y = y - 18
	end
	self:RefreshClassIcons()
	return y - 18
end

function CF:RefreshClassIcons()
	local cur = HUI:IconPack()
	for _, b in ipairs(self.iconCards or {}) do
		local sel = b.pack == cur
		b.bg:SetVertexColor(unpack(sel and SEL or HB.ctl))
		EdgeColor(b, sel and C.accent or HB.edge)
		if sel then b.name:SetTextColor(unpack(SelText())) else b.name:SetTextColor(unpack(C.text)) end
	end
end

---------------------------------------------------------------------------
-- COLOR DEL MARCO (STYLE): para todas las secciones o una por una
---------------------------------------------------------------------------
-- Fila de muestras: [AUTO|GLOBAL] [NO] ■ ■ ■ ■ ■ ■ ■ ■ ■
local FRAME_COLOR_NAMES = { WHITE = L["BLANCO"], GREEN = L["VERDE"], AMBER = L["ÁMBAR"], ORANGE = L["NARANJA"],
	BLUE = L["AZUL"], CYAN = L["CIAN"], RED = L["ROJO"], PURPLE = L["MORADO"], METAL = L["METAL"], COPPER = L["COBRE"] }
local function ColorPicker(p, x, y, perSection, get, set)
	local opts = { perSection and { "GLOBAL", L["GLOBAL"] } or { "AUTO", "AUTO" }, { "OFF", "NO" } }
	for _, k in ipairs(HUI.FRAME_COLOR_KEYS) do opts[#opts + 1] = { k } end
	local picker = { buttons = {} }
	local cx = x
	for _, o in ipairs(opts) do
		local b = CreateFrame("Button", nil, p)
		local w = o[2] and 46 or 20
		b:SetSize(w, 16)
		b:SetPoint("TOPLEFT", p, "TOPLEFT", cx, y)
		cx = cx + w + 4
		if o[2] then
			BG(b, TRACK)
			local t = HUI:CreateText(b, 7, C.text, true)
			t:SetPoint("CENTER")
			t:SetText(o[2])
		else
			local col = o[1] == "ACCENT" and C.accent or HUI.FRAME_COLORS[o[1]]
			local t = b:CreateTexture(nil, "ARTWORK")
			t:SetPoint("TOPLEFT", 3, -3)
			t:SetPoint("BOTTOMRIGHT", -3, 3)
			t:SetTexture(M.white)
			t:SetVertexColor(col[1], col[2], col[3], 1)
			b.swatch = t
			-- ACENTO: un cuadrado con el acento actual y una "A" encima para
			-- distinguirlo de los colores fijos (sigue al acento en vivo)
			if o[1] == "ACCENT" then
				local a = HUI:CreateText(b, 7, { 0, 0, 0, 0.75 }, true, "OVERLAY")
				a:SetPoint("CENTER", 0, 0)
				a:SetText("A")
			end
			b:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_TOP")
				GameTooltip:AddLine(o[1] == "ACCENT" and L["ACENTO: el color de acento actual (STYLE > COLOR DE ACENTO)"]
					or FRAME_COLOR_NAMES[o[1]] or o[1], 1, 1, 1)
				GameTooltip:Show()
			end)
			b:SetScript("OnLeave", GameTooltip_Hide)
		end
		BD(b)
		b.key = o[1]
		b:SetScript("OnClick", function()
			HUI:Sound("click")
			set(o[1])
			HUI:RecolorFrames()
			CF:RefreshFrameColors()
		end)
		picker.buttons[#picker.buttons + 1] = b
	end
	function picker:Refresh()
		local cur = get()
		for _, b in ipairs(self.buttons) do
			-- Colores de las muestras (tras un cambio de acento en vivo, una muestra
			-- fija igual al acento anterior se habría repintado)
			local col = b.swatch and (b.key == "ACCENT" and C.accent or HUI.FRAME_COLORS[b.key])
			if col then b.swatch:SetVertexColor(col[1], col[2], col[3], 1) end
			for _, l in ipairs(b.huiBorder or {}) do l:SetVertexColor(unpack(b.key == cur and C.text or C.border)) end
		end
	end
	return picker
end

function CF:BuildFrameColors(p, y)
	local st = HUI.db.style
	st.frameColors = st.frameColors or {}
	self.framePickers = {}
	Section(p, L["COLOR DEL MARCO"], y) y = y - 20
	local n = Label(p, HUI.noCodes and L["Pestaña y escuadra de los paneles. En vivo."]
		or L["Pestaña y escuadra de los paneles, etiqueta del código y regla del título. En vivo."], 8)
	n:SetPoint("TOPLEFT", 0, y)
	n:SetWidth(CW)
	n:SetJustifyH("LEFT")
	y = y - 20
	local l = Label(p, L["TODAS"])
	l:SetPoint("TOPLEFT", 0, y - 3)
	self.framePickers[1] = ColorPicker(p, 170, y, false,
		function() return st.frameColor or "AUTO" end,
		function(v) st.frameColor = v end)
	local reset = Button(p, L["TODAS IGUAL"], 96, 16, function()
		wipe(st.frameColors)
		HUI:RecolorFrames()
		CF:RefreshFrameColors()
	end)
	reset:SetPoint("TOPLEFT", p, "TOPLEFT", 170 + 2 * 50 + #HUI.FRAME_COLOR_KEYS * 24 + 8, y)
	y = y - 22
	local an = Label(p, L["AUTO = cobre. Por sección: GLOBAL = el de TODAS · NO = sin marco."], 8)
	an:SetPoint("TOPLEFT", 0, y)
	y = y - 22

	-- Una fila por sección conocida (las ventanas de Blizzard aparecen al abrirlas)
	local codes = {}
	for code in pairs(HUI.sections) do codes[#codes + 1] = code end
	table.sort(codes)
	for _, code in ipairs(codes) do
		local title = HUI.sections[code]
		local lab = Label(p, code .. ((title and title ~= "") and ("  ·  " .. title) or ""), 8)
		lab:SetPoint("TOPLEFT", 0, y - 4)
		lab:SetWidth(165)
		lab:SetJustifyH("LEFT")
		self.framePickers[#self.framePickers + 1] = ColorPicker(p, 170, y, true,
			function() return st.frameColors[code] or "GLOBAL" end,
			function(v) st.frameColors[code] = (v ~= "GLOBAL") and v or nil end)
		y = y - 20
	end
end

function CF:RefreshFrameColors()
	for _, pk in ipairs(self.framePickers or {}) do pk:Refresh() end
end

function CF:RefreshStyle()
	self:RefreshFrameColors()
	self:RefreshClassIcons()
	self:RefreshAnims()
	self.themeChoice:Refresh()
	self.shadowChoice:Refresh()
	self.globalFontChoice:Refresh()
	if self.fontChoice then self.fontChoice:Refresh() self.fontChoice2:Refresh() end
	for _, b in ipairs(self.swatches) do
		local sel = b.key == HUI.db.style.accent
		for _, l in ipairs(b.huiBorder) do l:SetVertexColor(unpack(sel and C.text or C.border)) end
	end
end


---------------------------------------------------------------------------
-- UNIT FRAMES
---------------------------------------------------------------------------
-- Ver las barras de UF-1 y UF-2 mientras se ajustan (se apaga al cerrar HUB-1)
local function ToggleCastPreview()
	local uf = HUI.UF
	if not (uf and uf.PreviewCast) then return end
	uf:PreviewCast(not uf:IsPreviewingCast())
	CF:RefreshCastPreview()
end

function CF:BuildUnits(p)
	local u = HUI.db.unitframes
	local rows = {}
	local y = 0
	local function Row(label, items, w, key, live)
		local l = Label(p, label)
		l:SetPoint("TOPLEFT", 0, y - 4)
		local c = Choice(p, items, w, function() return u[key] end,
			function(v)
				u[key] = v
				if type(live) == "function" then live(v) elseif not live then CF:NeedReload() end
			end)
		c:SetPoint("TOPLEFT", p, "TOPLEFT", 150, y)
		rows[#rows + 1] = c
		y = y - 26
	end
	local function Connector() if HUI.UF and HUI.UF.ApplyConnector then HUI.UF:ApplyConnector() end end
	local function Parts() if HUI.UF and HUI.UF.ApplyParts then HUI.UF:ApplyParts() end end
	-- Pestañas: DISEÑADOR (UF-1/UF-2) · GRUPO Y BANDA · OTROS MARCOS · LANZAMIENTO · AJUSTES · TAMAÑO
	local subs = PageTabs(p, { "UF-1 · UF-2", L["GRUPO Y BANDA"], L["TOT · MASCOTA · FOCO · JEFES"], L["LANZAMIENTO"], L["AJUSTES"] })
	self.unitsPage = p
	self:BuildUFDesigner(subs[1])
	self:BuildMemberDesigner(subs[2], "gd", { "party", "20", "40" }, L["GRUPO Y BANDA"])
	self:BuildMemberDesigner(subs[3], "om", { "tot", "pet", "focus", "boss" }, L["OTROS MARCOS"])
	self:BuildMemberDesigner(subs[4], "cb", { "cast_player", "cast_target", "cast_focus" }, L["LANZAMIENTO"])
	-- AJUSTES y TAMAÑO: vista previa fija a la derecha (UF, ToT, grupo, banda, jefe)
	self:PageDock(p, { [5] = true }, function()
		local gd, om = CF.mdes and CF.mdes.gd, CF.mdes and CF.mdes.om
		return {
			{ CF.ufdPreview, 1.0, 0, 26 },
			{ om and om.previews.tot, 1.6, 0 },
			{ gd and gd.previews.party, 1.5, 62 },
			{ gd and gd.previews["20"], 1.5, 0 },
			{ om and om.previews.boss, 1.1, 0, 40 },
		}
	end, function()
		local UFm, GDm = HUI.UF, HUI.GroupDesign
		if UFm and CF.ufdPreview then UFm:PaintPreview(CF.ufdPreview, CF.ufdUnit or "player") end
		if GDm then for _, k in ipairs({ "tot", "party", "20", "boss" }) do GDm:RefreshPreview(k) end end
	end)
	p = subs[5] -- todo lo de abajo va a AJUSTES (las ayudas de arriba leen p)

	Section(p, L["LÍNEA ENTRE UF-1 Y UF-2"], y) y = y - 22
	Row(L["ESTILO"], { { "SOLID", L["CONTINUA"] }, { "DOTTED", L["PUNTEADA"] }, { "OFF", L["SIN LÍNEA"] } }, 96, "line", Connector)
	Row("COLOR", { { "ACCENT", L["ACENTO"] }, { "WHITE", L["BLANCO"] }, { "DIM", L["GRIS"] } }, 96, "lineColor", Connector)
	local gl = Label(p, L["SEPARACIÓN"])
	gl:SetPoint("TOPLEFT", 0, y - 4)
	self.gapSlider = Slider(p, 300, 40, 1600, 10,
		function() return u.gap or 380 end,
		function(v) if HUI.UF and HUI.UF.SetGap then HUI.UF:SetGap(v) end end, "%d")
	self.gapSlider:SetPoint("TOPLEFT", 150, y)
	y = y - 30

	Section(p, L["MARCO"], y) y = y - 22
	-- Estilo de UF-1 / UF-2 y qué va en el rombo (DIAMOND)
	local function UFChoice(label, items, w, get, set)
		local l = Label(p, label)
		l:SetPoint("TOPLEFT", 0, y - 4)
		local c = Choice(p, items, w, get, set)
		c:SetPoint("TOPLEFT", p, "TOPLEFT", 150, y)
		rows[#rows + 1] = c
		y = y - 26
	end
	-- (ALEGRE y ESTELAR llevan siempre su piel: el ESTILO solo cuenta en TÁCTICO)
	local tactico = not (HUI.isAlegre or HUI.isEstelar)
	if tactico then
		UFChoice(L["ESTILO"], { { "DIAMOND", L["ROMBO (B)"] }, { "TACTICAL", "TACTICAL" } }, 96,
			function() return u.ufStyle == "TACTICAL" and "TACTICAL" or "DIAMOND" end,
			function(v) u.ufStyle = v if HUI.UF and HUI.UF.Rebuild then HUI.UF:Rebuild() end end)
	end
	UFChoice(L["RETRATO"], { { "ICON", L["ICONO DE CLASE"] }, { "PORTRAIT", L["PERSONAJE"] } }, 110,
		function() return HUI.UF and HUI.UF.PortMode and HUI.UF:PortMode() or (u.portrait == "PORTRAIT" and "PORTRAIT" or "ICON") end,
		-- ALEGRE guarda el suyo aparte (de serie, PERSONAJE)
		function(v) if HUI.isAlegre then u.portraitAlegre = v else u.portrait = v end
			if HUI.UF and HUI.UF.RefreshAll then HUI.UF:RefreshAll() end end)
	-- Adorno del rombo: blasón de clase (jugadores) y dragón de rango (PNJ raro / élite / jefe)
	-- (ALEGRE: sin blasón ni dragón; ESTELAR: sin blasón, el rango es un aro)
	if tactico then
		UFChoice(L["BLASÓN"], { { "ON", L["DE CLASE"] }, { "OFF", "NO" } }, 96,
			function() return u.crest == "OFF" and "OFF" or "ON" end,
			function(v) u.crest = (v == "OFF") and "OFF" or nil if HUI.UF and HUI.UF.RefreshAll then HUI.UF:RefreshAll() end end)
		UFChoice(L["DRAGÓN DE RANGO"], { { "WING", L["CON ALA"] }, { "NOWING", L["SIN ALA"] }, { "OFF", "NO" } }, 80,
			function() return u.rankDragon or "WING" end,
			function(v) u.rankDragon = (v ~= "WING") and v or nil if HUI.UF and HUI.UF.RefreshAll then HUI.UF:RefreshAll() end end)
	elseif HUI.isEstelar then
		UFChoice(L["ARO DE RANGO"], { { "WING", L["SÍ"] }, { "OFF", "NO" } }, 70,
			function() return (u.rankDragon == "OFF") and "OFF" or "WING" end,
			function(v) u.rankDragon = (v == "OFF") and "OFF" or nil if HUI.UF and HUI.UF.RefreshAll then HUI.UF:RefreshAll() end end)
	end
	local sn = Label(p, tactico and L["ROMBO: retrato en rombo, vida y recurso en cuña con degradado. RETRATO solo en ROMBO; los PNJ siempre muestran su retrato."]
		or L["Los PNJ siempre muestran su retrato. Tamaño y posición del retrato: pieza RETRATO del diseñador."], 8)
	sn:SetPoint("TOPLEFT", 150, y + 2)
	sn:SetWidth(CW - 150)
	sn:SetWordWrap(true)
	sn:SetJustifyH("LEFT")
	y = y - 30

	Row(L["TEXTO DE VIDA"], { { "NUMBER", "472K" }, { "PERCENT", "87%" } }, 70, "healthText",
		function() if HUI.UF and HUI.UF.RefreshAll then HUI.UF:RefreshAll() end end)
	-- Color y textura de las barras (antes en STYLE): se guardan en db.style
	local st = HUI.db.style
	local function StyleRow(label, items, w, get, set)
		local l = Label(p, label)
		l:SetPoint("TOPLEFT", 0, y - 4)
		local c = Choice(p, items, w, get, set)
		c:SetPoint("TOPLEFT", p, "TOPLEFT", 150, y)
		rows[#rows + 1] = c
		y = y - 26
	end
	StyleRow(L["BARRAS DE VIDA"], { { "GREEN", L["VERDE (VIDEO)"] }, { "CLASS", L["CLASE / REACCIÓN"] },
		{ "SAND", L["ARENA"] }, { "MONO", L["BLANCO / NARANJA"] }, { "RED", L["ROJO"] } }, 94,
		function() return st.health end,
		function(v) st.health = v if HUI.UF and HUI.UF.RefreshAll then HUI.UF:RefreshAll() end
			local np = HUI.modules and HUI.modules.Nameplates
			if np and np.RefreshColors then np:RefreshColors() end end)
	local hn = Label(p, (HUI.db.nameplates and HUI.db.nameplates.enabled == false) and L["UF-1, UF-2, ToT y mascota (PNJ: reacción). BLANCO / NARANJA: blanca, naranja bajo el 30 %, recurso en gris. Grupo y banda: color de clase."] or L["UF-1, UF-2, ToT y mascota. CLASE también en las placas de jugadores (PNJ: reacción). BLANCO / NARANJA: blanca, naranja bajo el 30 %, recurso en gris. Grupo y banda: color de clase."], 8)
	hn:SetPoint("TOPLEFT", 150, y + 2)
	hn:SetWidth(CW - 150)
	hn:SetWordWrap(true)
	hn:SetJustifyH("LEFT")
	y = y - 30
	-- 12 texturas: en dos filas de 6
	local items = CF.BarTexItems()
	local row1, row2 = {}, {}
	for i, it in ipairs(items) do table.insert(i <= 6 and row1 or row2, it) end
	StyleRow(L["TEXTURA DE BARRAS"], row1, 76, function() return st.barTex or "BEVEL" end,
		function(v) HUI:SetBarTex(v) CF:RefreshUnits() end)
	StyleRow("", row2, 76, function() return st.barTex or "BEVEL" end,
		function(v) HUI:SetBarTex(v) CF:RefreshUnits() end)
	local tn = Label(p, L["UF, grupo, banda, lanzamiento... Se aplica al momento."], 8)
	tn:SetPoint("TOPLEFT", 150, y + 2)
	y = y - 18

	Section(p, L["PIEZAS"], y) y = y - 22
	-- Barra de lanzamiento de UF-1 y de UF-2, cada una por separado
	-- (sin ajuste propio vale el antiguo común "cast")
	local castL = Label(p, L["LANZAMIENTO"])
	castL:SetPoint("TOPLEFT", 0, y - 4)
	for i, which in ipairs({ "player", "target" }) do
		local tag = i == 1 and "UF-1" or "UF-2"
		local key = "cast_" .. which
		local c = Choice(p, { { true, tag .. " " .. L["SÍ"] }, { false, tag .. " NO" } }, 70,
			function()
				local v = u[key]
				if v == nil then v = u.cast ~= false end
				return v
			end,
			function(v) u[key] = v Parts() end)
		c:SetPoint("TOPLEFT", p, "TOPLEFT", 150 + (i - 1) * (2 * 74 + 12), y)
		rows[#rows + 1] = c
	end
	y = y - 26
	Row(L["AURAS EN UF-2"], { { true, L["SÍ"] }, { false, "NO" } }, 70, "auras", Parts)
	Row(L["TOT · MASCOTA"], { { true, L["TOT SÍ"] }, { false, "TOT NO" } }, 70, "tot", Parts)
	AddWords(p, "TARGET OF TARGET")
	local petRow = Choice(p, { { true, L["PET SÍ"] }, { false, "PET NO" } }, 70,
		function() return u.pet end, function(v) u.pet = v Parts() end)
	petRow:SetPoint("TOPLEFT", p, "TOPLEFT", 150 + 2 * 74 + 12, y + 26)
	rows[#rows + 1] = petRow
	Row(L["RECURSO DE CLASE"], { { true, L["SÍ"] }, { false, "NO" } }, 70, "classPower", Parts)
	self.unitRows = rows
end

function CF:RefreshCastPreview()
	local on = HUI.UF and HUI.UF.IsPreviewingCast and HUI.UF:IsPreviewingCast()
	for _, b in ipairs(self.castPreviewButtons or {}) do
		b:SetColor(on and SEL or nil)
		if not on then b.text:SetTextColor(unpack(C.text)) end
		b.text:SetText(on and L["OCULTAR CAST"] or L["VER CAST"])
	end
end

---------------------------------------------------------------------------
-- TAMAÑO dentro de los diseñadores: cada marco (UF-1, UF-2, ToT, mascota,
-- foco, grupo, banda, barras de lanzamiento) tiene sus medidas en un
-- recuadro bajo la vista previa; se ve el del marco elegido.
-- CF:SizeDefs(kind) = { rows = { {etiqueta, min, max, paso, get, set, fmt} },
--   reset = función, buttons = { {texto, función} }, note = texto }
---------------------------------------------------------------------------
local function UFApplySizes() if HUI.UF and HUI.UF.ApplyScales then HUI.UF:ApplyScales() end end
local function UFRebuild() if HUI.UF and HUI.UF.Rebuild then HUI.UF:Rebuild() end end
local function UFFonts() if HUI.UF and HUI.UF.ApplyFonts then HUI.UF:ApplyFonts() end end

-- Escala de un panel movible (la de la rueda en MOVE, por diseño)
local function LayoutScaleRow(label, key, frameName, after)
	return { label, 0.5, 2, 0.05,
		function() return HUI.layout and HUI.layout.scales[key] or 1 end,
		function(v)
			if not HUI.layout then return end
			HUI.layout.scales[key] = v
			local fr = _G[frameName]
			if fr then HUI:ApplyLayout(fr) end
			HUI:NotifyUnlockUI()
			if after then after() end
		end, "%.2f" }
end
local function ClearLayoutScale(key, frameName)
	if not HUI.layout then return end
	HUI.layout.scales[key] = nil
	if _G[frameName] then HUI:ApplyLayout(_G[frameName]) end
end

function CF:SizeDefs(kind)
	local u = HUI.db.unitframes
	local function UKey(key, default, apply, fmtStep)
		return function() local v = u[key] if v == nil then v = type(default) == "function" and default() or default end return v end,
			function(v) u[key] = v apply() end
	end
	local function Row(label, minV, maxV, step, key, default, apply, fmt)
		local g, st = UKey(key, default, apply)
		return { label, minV, maxV, step, g, st, fmt or "%.2f" }
	end
	if kind == "player" or kind == "target" then
		local which = kind
		local tag = which == "player" and "UF-1" or "UF-2"
		local scaleKey, fontKey = which == "player" and "scalePlayer" or "scaleTarget", which == "player" and "fontPlayer" or "fontTarget"
		return {
			rows = {
				Row(L["ESCALA " .. tag], 0.6, 2, 0.05, scaleKey, 1, UFApplySizes),
				Row(L["LETRA " .. tag], 0.6, 1.8, 0.05, fontKey, 1, UFFonts),
				Row(L["ANCHO"], 180, 400, 4, "width_" .. which, function() return u.width or 232 end, UFRebuild, "%d"),
				-- ALTO (marco entero) y ALTO VIDA van ligados: fijar el ALTO hace
				-- que la vida ocupe lo que falte; mover ALTO VIDA lo vuelve automático
				{ L["ALTO"], 16, 140, 1,
					function() return HUI.UF and HUI.UF.FrameHeight and HUI.UF:FrameHeight(which) or 40 end,
					function(v) u["frameH_" .. which] = v UFRebuild() end, "%d" },
				{ L["ALTO VIDA"], 3, 60, 1,
					function() return HUI.UF and HUI.UF.HpHeight and HUI.UF:HpHeight(which) or (u.hpHeight or 6) end,
					function(v) u["hpHeight_" .. which] = v u["frameH_" .. which] = nil UFRebuild() end, "%d" },
				Row(L["ALTO PODER"], 2, 12, 1, "powerHeight_" .. which, function() return u.powerHeight or 3 end, UFRebuild, "%d"),
			},
			reset = function()
				for _, k in ipairs({ scaleKey, fontKey, "width_" .. which, "frameH_" .. which, "hpHeight_" .. which,
					"powerHeight_" .. which }) do u[k] = nil end
				UFApplySizes()
				UFRebuild()
			end,
		}
	end
	local castWhich = HUI.UF and HUI.UF.CAST_KINDS and HUI.UF.CAST_KINDS[kind]
	if castWhich then
		local which = castWhich
		local function Def(i)
			return function() return HUI.UF and HUI.UF.CastSize and (select(i, HUI.UF:CastSize(which))) or (i == 1 and 232 or 32) end
		end
		local function CastApply()
			UFApplySizes()
			-- lanzamiento de muestra mientras se ajusta
			local uf = HUI.UF
			if uf and uf.PreviewCast and not uf:IsPreviewingCast() then uf:PreviewCast(true) CF:RefreshCastPreview() end
		end
		return {
			rows = {
				LayoutScaleRow(L["ESCALA CAST"], "cast_" .. which, "Enso_Cast_" .. which),
				Row(L["LETRA CAST"], 0.6, 1.8, 0.05, "fontCast_" .. which, 1, UFFonts),
				Row(L["ANCHO CAST"], 100, 500, 2, "castW_" .. which, Def(1), CastApply, "%d"),
				Row(L["ALTO CAST"], 16, 64, 1, "castH_" .. which, Def(2), CastApply, "%d"),
			},
			reset = function()
				for _, k in ipairs({ "fontCast_", "castW_", "castH_" }) do u[k .. which] = nil end
				ClearLayoutScale("cast_" .. which, "Enso_Cast_" .. which)
				UFApplySizes()
			end,
			buttons = { { L["VER CAST"], ToggleCastPreview, true } },
		}
	end
	local function MiniH(which)
		return function() return HUI.UF and HUI.UF.MiniDefaultH and HUI.UF:MiniDefaultH(which) or 30 end
	end
	if kind == "tot" or kind == "pet" then
		local T = kind == "tot" and "TOT" or "PET"
		local s, w, h, f = kind == "tot" and "scaleTot" or "scalePet", kind .. "W", kind .. "H", kind == "tot" and "fontTot" or "fontPet"
		return {
			rows = {
				Row(L["ESCALA " .. T], 0.6, 2, 0.05, s, 1, UFApplySizes),
				Row(L["LETRA " .. T], 0.6, 1.8, 0.05, f, 1, UFFonts),
				Row(L["ANCHO " .. T], 80, 300, 2, w, kind == "tot" and 120 or 140, UFApplySizes, "%d"),
				Row(L["ALTO " .. T], 20, 90, 1, h, MiniH(kind), UFApplySizes, "%d"),
			},
			reset = function() for _, k in ipairs({ s, w, h, f }) do u[k] = nil end UFApplySizes() end,
		}
	end
	if kind == "focus" then
		return {
			rows = {
				LayoutScaleRow(L["ESCALA"], "unitfocus", "Enso_unitfocusHolder"),
				Row(L["LETRA"], 0.6, 1.8, 0.05, "fontFocus", 1, UFFonts),
				Row(L["ANCHO"], 80, 300, 2, "focusW", 140, UFApplySizes, "%d"),
				Row(L["ALTO"], 20, 90, 1, "focusH", MiniH("focus"), UFApplySizes, "%d"),
			},
			reset = function()
				for _, k in ipairs({ "fontFocus", "focusW", "focusH" }) do u[k] = nil end
				ClearLayoutScale("unitfocus", "Enso_unitfocusHolder")
				UFApplySizes()
			end,
		}
	end
	if kind == "boss" then
		return { rows = { LayoutScaleRow(L["ESCALA"], "bosses", "Enso_Bosses") },
			reset = function() ClearLayoutScale("bosses", "Enso_Bosses") end,
			buttons = { { L["VER JEFES"], function() if HUI.tests.boss then HUI.tests.boss() end end } } }
	end
	-- Grupo y banda: en vivo fuera de combate
	local function G(label, minV, maxV, step, db, key, default, mod, fontRow)
		return { label, minV, maxV, step,
			function() local t = HUI.db[db] or {} return t[key] or default end,
			function(v)
				HUI.db[db] = HUI.db[db] or {}
				HUI.db[db][key] = v
				local m = HUI.modules[mod]
				if fontRow then
					if m and m.ApplyFonts then m:ApplyFonts() end
				elseif m and m.ApplySize then m:ApplySize() end
			end, fontRow and "%.2f" or "%d" }
	end
	local function ApplyMod(name)
		local m = HUI.modules[name]
		if m and m.ApplySize then m:ApplySize() end
		if m and m.ApplyFonts then m:ApplyFonts() end
	end
	if kind == "party" then
		return {
			rows = {
				LayoutScaleRow(L["ESCALA GRUPO"], "party", "Enso_Party"),
				G(L["LETRA GRUPO"], 0.6, 1.8, 0.05, "party", "font", 1, "Party", true),
				G(L["ANCHO GRUPO"], 80, 260, 2, "party", "width", 130, "Party"),
				G(L["ALTO GRUPO"], 20, 60, 1, "party", "height", 32, "Party"),
				G(L["ALTO VIDA GRUPO"], 3, 30, 1, "party", "hpHeight", 7, "Party"),
				G(L["ALTO PODER GRUPO"], 0, 10, 1, "party", "pwHeight", 3, "Party"),
				G(L["ANCHO PODER GRUPO (%)"], 20, 100, 5, "party", "pwWidth", 100, "Party"),
				G(L["SEPARACIÓN GRUPO"], 0, 20, 1, "party", "gap", 5, "Party"),
			},
			reset = function()
				for _, k in ipairs({ "width", "height", "hpHeight", "gap", "font", "pwHeight", "pwWidth" }) do
					if HUI.db.party then HUI.db.party[k] = nil end
				end
				ClearLayoutScale("party", "Enso_Party")
				ApplyMod("Party")
			end,
			buttons = { { L["VER GRUPO"], function() if HUI.tests.party then HUI.tests.party() end end } },
			note = L["ALTO PODER 0 = sin barra de recurso. En combate el cambio espera a que salgas."] .. " " .. L["El ancho del recurso es un % del marco."],
		}
	end
	if kind == "20" or kind == "40" then
		local tag = kind == "20" and "RD-1" or "RD-2"
		return {
			rows = {
				LayoutScaleRow(L["ESCALA " .. tag], "raid" .. kind, "Enso_raid" .. kind),
				G(L["LETRA BANDA"], 0.6, 1.8, 0.05, "raid", "font", 1, "Raid", true),
				G(L["ANCHO " .. tag], 50, 200, 2, "raid", "w" .. kind, 96, "Raid"),
				G(L["ALTO " .. tag], 16, 64, 1, "raid", "h" .. kind, 36, "Raid"),
				G(L["ALTO PODER BANDA"], 0, 8, 1, "raid", "pwHeight", 2, "Raid"),
				G(L["ANCHO PODER BANDA (%)"], 20, 100, 5, "raid", "pwWidth", 100, "Raid"),
				G(L["SEPARACIÓN MIEMBROS"], 0, 20, 1, "raid", "gap" .. kind, 4, "Raid"),
				G(L["SEPARACIÓN GRUPOS"], 0, 40, 1, "raid", "cgap" .. kind, 4, "Raid"),
			},
			reset = function()
				for _, k in ipairs({ "w" .. kind, "h" .. kind, "gap" .. kind, "cgap" .. kind }) do if HUI.db.raid then HUI.db.raid[k] = nil end end
				ClearLayoutScale("raid" .. kind, "Enso_raid" .. kind)
				ApplyMod("Raid")
			end,
			buttons = { { L["VER BANDA"], function() if HUI.tests.raid then HUI.tests.raid() end end } },
			note = L["LETRA BANDA y ALTO PODER BANDA valen para RD-1 y RD-2."] .. " " .. L["El ancho del recurso es un % del marco."],
		}
	end
end

-- Recuadro TAMAÑO bajo la vista previa de un diseñador: un grupo de filas por
-- marco (kinds), se ve el de kindFn(). after() = repintar el diseñador.
function CF:SizeCard(d, y, kinds, kindFn, labelFn, after)
	local card = ColCard(d, L["TAMAÑO"], 0, y, COL_L, 10)
	local top = y
	y = y - 24
	local SC = { card = card, groups = {}, kindFn = kindFn, labelFn = labelFn }
	local maxY = y
	self.sizeSliders = self.sizeSliders or {}
	for _, kind in ipairs(kinds) do
		local def = self:SizeDefs(kind)
		local g = { items = {}, sliders = {} }
		SC.groups[kind] = g
		local gy = y
		for i, r in ipairs(def and def.rows or {}) do
			local col = (i - 1) % 2
			local x = col * 310
			local l = Label(d, r[1])
			l:SetPoint("TOPLEFT", x, gy - 4)
			local sl = Slider(d, 190, r[2], r[3], r[4], r[5], function(v)
				r[6](v)
				for _, o in ipairs(g.sliders) do o:Refresh() end
				if after then after() end
			end, r[7])
			sl:SetPoint("TOPLEFT", x + 110, gy)
			g.items[#g.items + 1] = l
			g.items[#g.items + 1] = sl
			g.sliders[#g.sliders + 1] = sl
			self.sizeSliders[#self.sizeSliders + 1] = sl
			if col == 1 or i == #def.rows then gy = gy - 26 end
		end
		if not def then
			local n = Label(d, L["Este marco no tiene medidas propias."], 8)
			n:SetPoint("TOPLEFT", 0, gy - 2)
			g.items[#g.items + 1] = n
			gy = gy - 20
		end
		gy = gy - 2
		local bx = 0
		if def and def.reset then
			local rs = Button(d, L["RESTABLECER TAMAÑO"], 160, 20, function()
				def.reset()
				for _, o in ipairs(g.sliders) do o:Refresh() end
				if after then after() end
			end)
			rs:SetPoint("TOPLEFT", bx, gy)
			g.items[#g.items + 1] = rs
			bx = bx + 166
		end
		for _, bdef in ipairs(def and def.buttons or {}) do
			local b = Button(d, bdef[1], 120, 20, function() bdef[2]() end)
			b:SetPoint("TOPLEFT", bx, gy)
			g.items[#g.items + 1] = b
			if bdef[3] then self.castPreviewButtons = self.castPreviewButtons or {} table.insert(self.castPreviewButtons, b) end
			bx = bx + 126
		end
		if def and def.note then
			local n = Label(d, def.note, 8)
			n:SetPoint("TOPLEFT", bx + 4, gy - 4)
			n:SetWidth(COL_L - bx - 4)
			n:SetJustifyH("LEFT")
			g.items[#g.items + 1] = n
		end
		gy = gy - 26
		if gy < maxY then maxY = gy end
	end
	card:SetHeight(top - maxY + 6)
	self.sizeCards = self.sizeCards or {}
	self.sizeCards[#self.sizeCards + 1] = SC
	self:RefreshSizeCard(SC)
	return SC, maxY
end

function CF:RefreshSizeCard(SC)
	if not SC then return end
	local cur = SC.kindFn()
	for kind, g in pairs(SC.groups) do
		local on = kind == cur
		for _, it in ipairs(g.items) do it:SetShown(on) end
		if on then for _, sl in ipairs(g.sliders) do sl:Refresh() end end
	end
	SC.card.title:SetText(L["TAMAÑO"] .. "  ·  " .. (SC.labelFn and SC.labelFn(cur) or cur))
end

-- Diseñador de UF: vista previa, piezas e inspector
---------------------------------------------------------------------------
-- DISEÑADOR de UF-1 / UF-2 (pestaña de UNIT FRAMES): izquierda la vista
-- previa clicable, derecha la pieza elegida.
---------------------------------------------------------------------------
function CF:BuildUFDesigner(d)
	local UFm = HUI.UF
	if not (UFm and UFm.CreatePreview) then return end
	self.ufdUnit = self.ufdUnit or "player"
	self.ufdSel = self.ufdSel or "portrait"
	self.ufdRows, self.ufdSliders = {}, {}
	local function Pick(key) CF.ufdSel = key CF:RefreshUFDesigner() end

	local BOX_H = 450
	local left = ColCard(d, L["DISEÑADOR"], 0, 0, COL_L, 10)
	local y = -24
	local tabs = Choice(d, { { "player", "UF-1" }, { "target", "UF-2" } }, 100,
		function() return CF.ufdUnit end,
		function(v) CF.ufdUnit = v CF:RefreshUFDesigner() end)
	tabs:SetPoint("TOPLEFT", d, "TOPLEFT", 0, y)
	self.ufdRows[#self.ufdRows + 1] = tabs
	y = y - 30
	self.ufdChips = {}
	-- ALEGRE no lleva dragón de élite: sin su ficha
	local parts = {}
	for _, key in ipairs(UFm.DESIGN_PARTS) do
		if not (key == "elite" and HUI.isAlegre) then parts[#parts + 1] = key end
	end
	local PER = #parts > 10 and 6 or 5 -- (fichas por fila)
	for i, key in ipairs(parts) do
		local col, row = (i - 1) % PER, math.floor((i - 1) / PER)
		local b = Button(d, UFm.DESIGN_LABEL[key], 120, 22, function() Pick(key) end)
		b:SetPoint("TOPLEFT", col * 125, y - row * 26)
		HUI:FitText(b.text, 104, 6)
		b.text:ClearAllPoints()
		b.text:SetPoint("CENTER", 4, 0)
		b.led = HUI:CreateLED(b, 5)
		b.led:SetPoint("LEFT", 6, 0)
		b.key = key
		self.ufdChips[i] = b
	end
	y = y - 26 * math.ceil(#parts / PER) - 4
	local box = PreviewBox(d, COL_L, BOX_H)
	box:SetPoint("TOPLEFT", 0, y)
	local pf = UFm:CreatePreview(box)
	pf:SetScale(1.25)
	pf:ClearAllPoints()
	pf:SetPoint("CENTER", box, "CENTER", 0, -6 / 1.25)
	self.ufdPreview = pf
	self.ufdBox = box
	box:HookScript("OnShow", function() C_Timer.After(0, function() CF:RefreshUFDesigner() end) end)
	self.ufdHits = {}
	for i, key in ipairs({ "power", "xp", "hpText", "level", "name", "combat", "portrait", "buffs", "debuffs",
		"classPower", "elite" }) do
		self.ufdHits[key] = HitZone(box, box:GetFrameLevel() + 40 + i, UFm.DESIGN_LABEL[key], UFm.DESIGN_DESC[key],
			function() Pick(key) end, {
				can = function() return UFm.DESIGN_MOVE[key] and true or false end,
				get = function() return select(2, UFm:PartGeom(CF.ufdUnit, key)) end,
				set = function(dx, dy)
					UFm:SetPartGeom(CF.ufdUnit, key, "dx", dx)
					UFm:SetPartGeom(CF.ufdUnit, key, "dy", dy)
					CF:RefreshUFDesigner()
				end,
				scale = function() return pf:GetEffectiveScale() end,
				dir = function() return key == "portrait" and CF.ufdSkin and CF.ufdSkin.portDir or 1 end,
				range = UFm.AURA_PART[key] and { -200, 200, -150, 150 } or { -150, 150, -60, 60 },
			})
	end
	self.ufdSelBox = SelBox(box, box:GetFrameLevel() + 70)
	y = y - BOX_H - 10
	local n = Label(d, L["Rombo y textos usan los mismos ajustes que ROMBO y POSICIÓN DE TEXTOS. Lo apagado no se ve aquí: elígelo por su ficha para encenderlo."], 8)
	n:SetPoint("TOPLEFT", 0, y)
	n:SetWidth(COL_L)
	n:SetJustifyH("LEFT")
	y = y - 24

	-- Columna derecha: la pieza elegida
	local right = ColCard(d, L["PIEZA ELEGIDA"], COL_RX, 0, COL_RW, 10)
	local ry = -24
	self.ufdTitle = HUI:TacFont(Label(d, "", 12, C.accent), 14)
	self.ufdTitle:SetPoint("TOPLEFT", COL_RX, ry)
	self.ufdTitle:SetWidth(COL_RW)
	self.ufdTitle:SetJustifyH("LEFT")
	ry = ry - 20
	self.ufdDesc = Label(d, "", 8)
	self.ufdDesc:SetPoint("TOPLEFT", COL_RX, ry)
	self.ufdDesc:SetWidth(COL_RW)
	self.ufdDesc:SetJustifyH("LEFT")
	self.ufdDesc:SetWordWrap(true)
	ry = ry - 52
	local ml = Label(d, L["MOSTRAR"])
	ml:SetPoint("TOPLEFT", COL_RX, ry - 4)
	local show = Choice(d, { { true, L["SÍ"] }, { false, "NO" } }, 70,
		function() return UFm:PartShown(CF.ufdUnit, CF.ufdSel) end,
		function(v)
			-- (si algo falla al aplicarlo, el diseñador se repinta igual y se ve el error)
			local ok, err = pcall(UFm.SetPartShown, UFm, CF.ufdUnit, CF.ufdSel, v)
			CF:RefreshUFDesigner()
			if not ok then geterrorhandler()(err) end
		end)
	show:SetPoint("TOPLEFT", d, "TOPLEFT", COL_RX + COL_RW - 46, ry)
	self.ufdRows[#self.ufdRows + 1] = show
	ry = ry - 30
	self.ufdGeom = {}
	for i, def in ipairs({ { "size", L["TAMAÑO"], 0.5, 2, 0.05, "%.2f" }, { "dx", L["DESPLAZ. X"], -150, 150, 1, "%d" },
		{ "dy", L["DESPLAZ. Y"], -60, 60, 1, "%d" } }) do
		local l = Label(d, def[2])
		l:SetPoint("TOPLEFT", COL_RX, ry)
		local sl = Slider(d, COL_RW, def[3], def[4], def[5],
			function() return select(i, UFm:PartGeom(CF.ufdUnit, CF.ufdSel)) end,
			function(v) UFm:SetPartGeom(CF.ufdUnit, CF.ufdSel, def[1], v) CF:RefreshUFDesigner() end, def[6])
		sl:SetPoint("TOPLEFT", COL_RX, ry - 14)
		self.ufdSliders[i] = sl
		self.ufdGeom[i] = { label = l, slider = sl }
		ry = ry - 42
	end
	self.ufdFixed = Label(d, L["Esta pieza no se mueve: solo MOSTRAR."], 8)
	self.ufdFixed:SetPoint("TOPLEFT", COL_RX, ry + 126)
	self.ufdFixed:SetWidth(COL_RW)
	self.ufdFixed:SetJustifyH("LEFT")
	local extraY = ry
	self.ufdExtra, ry = self:ExtraRows(d, COL_RX, ry, COL_RW, function() return UFm.AuraKind(CF.ufdUnit) end,
		function() return CF.ufdSel end, function() CF:RefreshUFDesigner() end, true)
	-- LANZAMIENTO: sus piezas se diseñan en su pestaña
	self.ufdCastGo = Button(d, L["DISEÑAR EN LANZAMIENTO"], COL_RW, 20, function()
		local S = CF.mdes and CF.mdes.cb
		if S then S.kind = "cast_" .. CF.ufdUnit end
		if CF.unitsPage then CF:SelectTab(CF.unitsPage, 4) end
		if S then CF:RefreshMemberDesigner(S) end
	end)
	self.ufdCastGo:SetPoint("TOPLEFT", COL_RX, extraY)
	ry = ry - 6
	local rs = Button(d, L["RESTABLECER ESTE MARCO"], COL_RW, 20, function()
		UFm:ResetDesign(CF.ufdUnit)
		CF:RefreshUFDesigner()
	end)
	rs:SetPoint("TOPLEFT", COL_RX, ry)
	ry = ry - 28
	right:SetHeight(10 - ry + 2)
	ry = ry - 22
	self.ufdApp, ry = self:AppearanceCard(d, COL_RX, ry, COL_RW, function() return CF.ufdUnit end,
		function() return CF.ufdUnit end)
	left:SetHeight(10 - y)
	self.ufdSize = self:SizeCard(d, y - 22, { "player", "target" }, function() return CF.ufdUnit end,
		function(k) return k == "target" and "UF-2" or "UF-1" end, function() CF:RefreshUFDesigner() end)
end

---------------------------------------------------------------------------
-- CÍRCULO (MINIMAL, 2026-12-20): diseñador del círculo central. Fichas
-- por zona (clic = elegirla; su LED dice si está encendida), un momento de
-- combate de muestra para la vista previa y los ajustes del círculo:
-- tamaño, aviso de amenaza, sonido, tanque y TH-1.
---------------------------------------------------------------------------
local CIRCLE_ZONES = {
	{ "pips", L["PUNTOS DE RECURSO"], L["Poder Sagrado, combo o runas arriba del aro. Montado: el vigor."] },
	{ "gcd", L["TIEMPO GLOBAL"], L["Barrido blanco tenue en el aro exterior mientras corre el tiempo global (GCD)."] },
	{ "threat", L["ARO DE AMENAZA"], L["Tu amenaza sobre el objetivo; lleno, le quitas el aggro. Celeste seguro, amarillo sobre 70%, naranja desde el aviso, rojo con el aggro; si tanqueas, verde. Apagado, se apaga todo lo de amenaza."] },
	{ "pet", L["LÍNEA DE LA MASCOTA"], L["Amenaza de tu mascota, en lila, justo por dentro del aro de amenaza. Llena: la mascota tiene el aggro."] },
	{ "tcast", L["LANZAMIENTO DEL OBJETIVO"], L["Aro interior: naranja se puede cortar, gris no. Arriba sale ¡CORTAR!."] },
	{ "center", L["AMENAZA AL CENTRO"], L["Tu % de amenaza en grande en combate. Mientras lanzas, el icono del hechizo."] },
	{ "targetHP", L["VIDA DEL OBJETIVO"], L["Arriba del centro, en combate y al lanzar."] },
	{ "enemies", L["ENEMIGOS SOBRE TI"], L["A la izquierda: cuántos enemigos te están pegando (según sus placas de nombre)."] },
	{ "petHP", L["VIDA DE LA MASCOTA"], L["A la derecha, con su nombre. Sin mascota no aparece."] },
	{ "below", L["QUIÉN TIENE EL AGGRO"], L["Debajo del aro: quién tanquea y tu margen; si tanqueas, quién viene segundo."] },
	{ "halo", L["HALO DE AVISO"], L["Naranja cuando estás por quitar el aggro y rojo cuando lo tienes. La vida baja se avisa siempre."] },
	{ "mail", L["AVISO DE CORREO"], L["Fuera de combate, una carta y ¡TIENES CORREO! en el centro hasta que abras el buzón."] },
}
local CIRCLE_SAMPLE = { { "idle", L["REPOSO"] }, { "safe", L["SEGURO"] }, { "warn", L["CASI AGGRO"] }, { "aggro", L["AGGRO"] },
	{ "tank", L["TANQUE"] }, { "pet", L["MASCOTA"] }, { "cast", L["LANZANDO"] } }

local function CircleApply()
	local UFm = HUI.UF
	if UFm and UFm.CircleApply then UFm:CircleApply() end
	CF:RefreshCircleDesigner()
end

function CF:BuildCircleDesigner(d)
	local UFm = HUI.UF
	if not (UFm and UFm.CirclePreview) then
		local n = Label(d, L["Unit Frames está desactivado (HUB-1 > MODULES)."], 9)
		n:SetPoint("TOPLEFT", 0, -4)
		return
	end
	local cfg = HUI:CircleCfg()
	self.circSel = self.circSel or "threat"
	self.cdSample = self.cdSample or "warn"
	self.circRows, self.circSliders, self.cdChips = {}, {}, {}

	local left = ColCard(d, L["CÍRCULO CENTRAL"], 0, 0, COL_L, 10)
	local y = -24
	if not HUI.hasCircle then
		local n = Label(d, L["El círculo central es de los estilos ZEN y POP: estos ajustes se ven al usarlo."], 8, C.accent)
		n:SetPoint("TOPLEFT", 0, y)
		n:SetWidth(COL_L)
		n:SetJustifyH("LEFT")
		y = y - 18
	else
		-- Encender / quitar el círculo (recarga). Quitarlo devuelve la barra
		-- de lanzamiento de UF-1; ponerlo la apaga (UF-1 SÍ la vuelve a poner)
		local ol = Label(d, L["CÍRCULO"])
		ol:SetPoint("TOPLEFT", 0, y - 4)
		local on = Choice(d, { { true, L["SÍ"] }, { false, "NO" } }, 70,
			function() return HUI:CircleCfg().enabled ~= false end,
			function(v)
				HUI:CircleCfg().enabled = v
				if HUI.db.unitframes then HUI.db.unitframes.cast_player = not v end
				CF:NeedReload()
			end)
		on:SetPoint("TOPLEFT", d, "TOPLEFT", 90, y)
		self.circRows[#self.circRows + 1] = on
		local on2 = Label(d, L["Sin círculo vuelve la barra de lanzamiento de UF-1 (recarga)."], 8)
		on2:SetPoint("TOPLEFT", 160, y - 4) -- (el interruptor es una tabla, no un marco: no sirve de ancla)
		y = y - 32
	end
	local PER = 4
	for i, z in ipairs(CIRCLE_ZONES) do
		local col, row = (i - 1) % PER, math.floor((i - 1) / PER)
		local b = Button(d, z[2], 190, 22, function() CF.circSel = z[1] CF:RefreshCircleDesigner() end)
		b:SetPoint("TOPLEFT", col * 196, y - row * 26)
		HUI:FitText(b.text, 168, 6)
		b.text:ClearAllPoints()
		b.text:SetPoint("CENTER", 4, 0)
		b.led = HUI:CreateLED(b, 5)
		b.led:SetPoint("LEFT", 6, 0)
		b.key = z[1]
		self.cdChips[i] = b
	end
	y = y - 26 * math.ceil(#CIRCLE_ZONES / PER) - 6
	local ml = Label(d, L["MOMENTO"])
	ml:SetPoint("TOPLEFT", 0, y - 4)
	local smp = Choice(d, CIRCLE_SAMPLE, 94, function() return CF.cdSample end,
		function(v) CF.cdSample = v CF:RefreshCircleDesigner() end)
	smp:SetPoint("TOPLEFT", d, "TOPLEFT", 90, y)
	self.circRows[#self.circRows + 1] = smp
	y = y - 32
	local BOX_H = 400
	local box = PreviewBox(d, COL_L, BOX_H)
	box:SetPoint("TOPLEFT", 0, y)
	self.cdFace = UFm:CirclePreview(box)
	self.circBox = box
	box:HookScript("OnShow", function() C_Timer.After(0, function() CF:RefreshCircleDesigner() end) end)
	-- (sin Cooldown:Pause los arcos fijos avanzan: se repintan cada 2 s)
	local acc = 0
	box:HookScript("OnUpdate", function(_, el)
		acc = acc + el
		if acc > 2 then acc = 0 CF:PaintCirclePreview() end
	end)
	y = y - BOX_H - 10
	local n = Label(d, L["Datos de ejemplo. En combate el círculo usa la amenaza real: Forever la lee exacta; en Retail, lo que el juego deje leer (como mínimo el estado). Solo y sin mascota no hay amenaza que mostrar."], 8)
	n:SetPoint("TOPLEFT", 0, y)
	n:SetWidth(COL_L)
	n:SetJustifyH("LEFT")
	n:SetWordWrap(true)
	y = y - 30
	left:SetHeight(10 - y)

	-- Columna derecha: la zona elegida
	local right = ColCard(d, L["PIEZA ELEGIDA"], COL_RX, 0, COL_RW, 10)
	local ry = -24
	self.circTitle = HUI:TacFont(Label(d, "", 12, C.accent), 14)
	self.circTitle:SetPoint("TOPLEFT", COL_RX, ry)
	self.circTitle:SetWidth(COL_RW)
	self.circTitle:SetJustifyH("LEFT")
	ry = ry - 20
	self.cdDesc = Label(d, "", 8)
	self.cdDesc:SetPoint("TOPLEFT", COL_RX, ry)
	self.cdDesc:SetWidth(COL_RW)
	self.cdDesc:SetJustifyH("LEFT")
	self.cdDesc:SetWordWrap(true)
	ry = ry - 70
	local sl = Label(d, L["MOSTRAR"])
	sl:SetPoint("TOPLEFT", COL_RX, ry - 4)
	local show = Choice(d, { { true, L["SÍ"] }, { false, "NO" } }, 70,
		function() return HUI:CircleCfg()[CF.circSel] ~= false end,
		function(v) HUI:CircleCfg()[CF.circSel] = v CircleApply() end)
	show:SetPoint("TOPLEFT", d, "TOPLEFT", COL_RX + COL_RW - 46, ry)
	self.circRows[#self.circRows + 1] = show
	ry = ry - 30
	right:SetHeight(10 - ry + 2)

	-- Ajustes del círculo
	ry = ry - 22
	local cardY = ry
	local card = ColCard(d, L["AJUSTES DEL CÍRCULO"], COL_RX, ry, COL_RW, 10)
	ry = ry - 24
	local function SliderRow(text, minV, maxV, step, key, fmt, sample)
		local l = Label(d, text)
		l:SetPoint("TOPLEFT", COL_RX, ry)
		local s = Slider(d, COL_RW, minV, maxV, step, function() return HUI:CircleCfg()[key] end,
			function(v)
				HUI:CircleCfg()[key] = v
				if sample then CF.cdSample = sample end
				CircleApply()
			end, fmt)
		s:SetPoint("TOPLEFT", COL_RX, ry - 14)
		self.circSliders[#self.circSliders + 1] = s
		ry = ry - 42
	end
	SliderRow(L["TAMAÑO DEL ARO"], 100, 200, 2, "size", "%d")
	SliderRow(L["AVISO DE AMENAZA (%)"], 70, 100, 1, "warnAt", "%d")
	local function ToggleRow(text, key)
		local l = Label(d, text)
		l:SetPoint("TOPLEFT", COL_RX, ry - 4)
		local t = Choice(d, { { true, L["SÍ"] }, { false, "NO" } }, 70,
			function() return HUI:CircleCfg()[key] and true or false end,
			function(v) HUI:CircleCfg()[key] = v CircleApply() end)
		t:SetPoint("TOPLEFT", d, "TOPLEFT", COL_RX + COL_RW - 46, ry)
		self.circRows[#self.circRows + 1] = t
		ry = ry - 28
	end
	ToggleRow(L["SONIDO DEL AVISO"], "sound")
	local tl = Label(d, L["SOY TANQUE"])
	tl:SetPoint("TOPLEFT", COL_RX, ry - 4)
	local tk = Choice(d, { { "AUTO", L["AUTO"] }, { "YES", L["SÍ"] }, { "NO", "NO" } }, 54,
		function() return HUI:CircleCfg().tank end,
		function(v) HUI:CircleCfg().tank = v CircleApply() end)
	tk:SetPoint("TOPLEFT", d, "TOPLEFT", COL_RX + COL_RW - 170, ry)
	self.circRows[#self.circRows + 1] = tk
	ry = ry - 28
	-- Icono en reposo: clase (con su estilo propio o el de STYLE) o spec
	local il = Label(d, L["ICONO EN REPOSO"])
	il:SetPoint("TOPLEFT", COL_RX, ry - 4)
	local ic = Choice(d, { { "CLASS", L["CLASE"] }, { "SPEC", "SPEC" }, { "NONE", L["NADA"] } }, 54,
		function() return HUI:CircleCfg().idleIcon end,
		function(v) HUI:CircleCfg().idleIcon = v CF.cdSample = "idle" CircleApply() end)
	ic:SetPoint("TOPLEFT", d, "TOPLEFT", COL_RX + COL_RW - 170, ry)
	self.circRows[#self.circRows + 1] = ic
	ry = ry - 28
	SliderRow(L["TAMAÑO DEL ICONO (%)"], 50, 150, 5, "iconSize", "%d", "idle")
	local el = Label(d, L["ESTILO DEL ICONO"])
	el:SetPoint("TOPLEFT", COL_RX, ry)
	local packItems = { { "STYLE", L["COMO STYLE"] } }
	for _, pk in ipairs(HUI:IconPacks()) do
		if pk.id ~= "BLIZZARD" then
			packItems[#packItems + 1] = { pk.id, pk.name .. (pk.kind == "spec" and (" (" .. L["especialización"] .. ")") or "") }
		end
	end
	local cyc = Cycler(d, COL_RW, packItems,
		function() return HUI:CircleCfg().iconPack or "STYLE" end,
		function(v) HUI:CircleCfg().iconPack = v CF.cdSample = "idle" CircleApply() end)
	cyc:SetPoint("TOPLEFT", COL_RX, ry - 14)
	self.circRows[#self.circRows + 1] = cyc
	ry = ry - 40
	local inote = Label(d, L["Solo para el círculo. COMO STYLE = el de HUB-1 > STYLE > ICONOS DE CLASE. Rueda del ratón para recorrerlos."], 8)
	inote:SetPoint("TOPLEFT", COL_RX, ry)
	inote:SetWidth(COL_RW)
	inote:SetJustifyH("LEFT")
	inote:SetWordWrap(true)
	ry = ry - 30
	if HUI.IS_FOREVER then
		ToggleRow(L["MANTENER TH-1"], "keepTH")
		local nt = Label(d, L["En ZEN la amenaza va en el círculo y TH-1 queda oculto; enciéndelo para ver también la lista del grupo."], 8)
		nt:SetPoint("TOPLEFT", COL_RX, ry)
		nt:SetWidth(COL_RW)
		nt:SetJustifyH("LEFT")
		nt:SetWordWrap(true)
		ry = ry - 36
	end
	local rs = Button(d, L["RESTABLECER EL CÍRCULO"], COL_RW, 20, function()
		HUI.db.circle = nil
		CircleApply()
	end)
	rs:SetPoint("TOPLEFT", COL_RX, ry)
	ry = ry - 28
	card:SetHeight(10 - (ry - cardY) + 2)
end

function CF:PaintCirclePreview()
	local UFm, face = HUI.UF, self.cdFace
	if not (UFm and face and face:IsVisible()) then return end
	face:SetScale(math.min(1.4, 250 / UFm.CircleS()))
	UFm:CirclePaintSample(face, self.cdSample or "warn")
end

function CF:RefreshCircleDesigner()
	if not self.cdChips then return end
	local cfg = HUI:CircleCfg()
	local sel = self.circSel
	for _, b in ipairs(self.cdChips) do
		local shown = cfg[b.key] ~= false
		b.led:SetVertexColor(unpack(shown and C.led or C.ledOff))
		local on = b.key == sel
		b:SetColor(on and SEL or nil)
		for _, l in ipairs(b.huiBorder or {}) do l:SetVertexColor(unpack(on and C.accent or HB.edge)) end
		b.text:SetTextColor(unpack(on and C.accent or (shown and C.text or C.dim)))
	end
	for _, z in ipairs(CIRCLE_ZONES) do
		if z[1] == sel then
			self.circTitle:SetText(z[2])
			self.cdDesc:SetText(z[3])
		end
	end
	for _, row in ipairs(self.circRows) do row:Refresh() end
	for _, s in ipairs(self.circSliders) do s:Refresh() end
	self:PaintCirclePreview()
end

---------------------------------------------------------------------------
-- APARIENCIA (en los diseñadores): forma del retrato del marco elegido,
-- textura de barras (al momento) y letra (al recargar)
---------------------------------------------------------------------------
local SHAPE_NAMES = { DIAMOND = L["ROMBO"], CIRCLE = L["CÍRCULO"], SQUARE = L["CUADRADO"], CHAMFER = L["CHAFLÁN"],
	HEX = L["HEXÁGONO"], SHIELD = L["ESCUDO"], SLANT = L["CUÑA"] }
function CF.ShapeItems()
	local out = {}
	for _, k in ipairs(HUI.UF and HUI.UF.PORT_SHAPES or { "DIAMOND" }) do out[#out + 1] = { k, SHAPE_NAMES[k] or k } end
	return out
end

-- unitFn() = unidad cuyo retrato se elige (nil = el marco no tiene)
-- Volver a pintar un marco tras cambiar su letra o textura propia
function CF:ReapplyLook(key)
	local UFm, GDm = HUI.UF, HUI.GroupDesign
	if key == "player" or key == "target" then
		if UFm then UFm:ApplyDesignAll() end
	elseif GDm then
		GDm:Refresh(key)
		GDm:RefreshPreview(key)
	end
	CF:RefreshDesigners()
end

-- unitFn() = unidad de la FORMA DEL RETRATO; lookFn() = clave de la letra y
-- la textura propias del marco elegido (solo ese marco; nada más cambia)
function CF:AppearanceCard(d, x, y, w, unitFn, lookFn)
	local card = ColCard(d, L["APARIENCIA"], x, y, w, 10)
	local function LookGet(field)
		local t = HUI:FrameLook(lookFn())
		return t and t[field] or ""
	end
	local function LookSet(field, v)
		local key = lookFn()
		if not key then return end
		HUI:SetFrameLook(key, field, v ~= "" and v or nil)
		CF:ReapplyLook(key)
	end
	local top = y
	y = y - 24
	local sl = Label(d, L["FORMA DEL RETRATO"])
	sl:SetPoint("TOPLEFT", x, y)
	y = y - 14
	local shape = Cycler(d, w - 76, CF.ShapeItems(),
		function() local u = unitFn() return HUI.UF and HUI.UF:PortShape(u) or "DIAMOND" end,
		function(v)
			local u = unitFn()
			if u and HUI.UF then HUI.UF:SetPortShape(u, v) end
			CF:RefreshDesigners()
		end)
	shape:SetPoint("TOPLEFT", x, y)
	local all = Button(d, L["A TODOS"], 70, 20, function()
		if HUI.UF then HUI.UF:SetPortShape(nil, HUI.UF:PortShape(unitFn())) end
		CF:RefreshDesigners()
	end)
	all:SetPoint("TOPLEFT", x + w - 70, y)
	local na = Label(d, L["Este marco no tiene retrato."], 8)
	na:SetPoint("TOPLEFT", x, y - 4)
	y = y - 30
	local tl = Label(d, L["TEXTURA DE BARRAS"])
	tl:SetPoint("TOPLEFT", x, y)
	y = y - 14
	local texItems = CF.BarTexItems()
	table.insert(texItems, 1, { "", L["COMO STYLE"] })
	local tex = Cycler(d, w, texItems, function() return LookGet("tex") end, function(v) LookSet("tex", v) end)
	tex:SetPoint("TOPLEFT", x, y)
	y = y - 30
	local fl = Label(d, L["LETRA"])
	fl:SetPoint("TOPLEFT", x, y)
	y = y - 14
	local fontItems = CF.FontItems()
	table.insert(fontItems, 1, { "", L["COMO STYLE"] })
	local font = Cycler(d, w, fontItems, function() return LookGet("font") end, function(v) LookSet("font", v) end)
	font:SetPoint("TOPLEFT", x, y)
	y = y - 26
	local note = Label(d, L["Letra y textura solo de este marco. Las de toda la interfaz, en STYLE."], 8)
	note:SetPoint("TOPLEFT", x, y)
	note:SetWidth(w)
	note:SetJustifyH("LEFT")
	y = y - 22
	card:SetHeight(top - y + 4)
	local ctl = { shape = shape, all = all, na = na, unitFn = unitFn, rows = { shape, tex, font } }
	self.appCards = self.appCards or {}
	self.appCards[#self.appCards + 1] = ctl
	return ctl, y
end

function CF:RefreshAppearance(ctl)
	if not ctl then return end
	local has = ctl.unitFn() ~= nil
	ctl.shape:SetShown(has)
	ctl.all:SetShown(has)
	ctl.na:SetShown(not has)
	for _, r in ipairs(ctl.rows) do r:Refresh() end
end

-- Repintar todos los diseñadores (tras cambiar forma, textura...)
function CF:RefreshDesigners()
	if self.ufdChips then self:RefreshUFDesigner() end
	for _, S in pairs(self.mdes or {}) do self:RefreshMemberDesigner(S) end
	if self.npChips then self:RefreshDesigner() end
	if self.cdChips then self:RefreshCircleDesigner() end
end

---------------------------------------------------------------------------
-- DISEÑADOR de MIEMBROS (motor HUI.GroupDesign, Party.lua): un mismo
-- recuadro para GRUPO Y BANDA (PF-1, RD-1, RD-2) y OTROS MARCOS (ToT,
-- mascota, foco, jefes). S = estado: kinds, kind, sel, vistas previas...
---------------------------------------------------------------------------
local MD_PREVIEW = {
	party = { 2.4, -70, -8 }, ["20"] = { 2.6, 0, -8 }, ["40"] = { 2.6, 0, -8 },
	tot = { 3, 0, -8 }, pet = { 3, 0, -8 }, focus = { 3, 0, -8 }, boss = { 2.3, 0, 14 },
	cast_player = { 2, 0, 0 }, cast_target = { 2, 0, 0 }, cast_focus = { 2, 0, 0 },
}
local function MDCreatePreview(kind, box)
	if kind == "party" then
		local m = HUI.modules.Party
		return m and m.CreateDesignPreview and m:CreateDesignPreview(box)
	elseif kind == "20" or kind == "40" then
		local m = HUI.modules.Raid
		return m and m.CreateDesignPreview and m:CreateDesignPreview(box, kind)
	end
	return HUI.UF and HUI.UF.CreateGDPreview and HUI.UF:CreateGDPreview(box, kind)
end

-- Opciones de más de una pieza (BUFFS): POSICIÓN, TIEMPO y SOLO TUYOS.
-- getKind/getPart() = tipo y pieza elegidos. Devuelve la lista de filas y la y.
local ANCHOR_NAMES = { TOP = L["ARRIBA"], BOTTOM = L["ABAJO"], LEFT = L["IZQUIERDA"], RIGHT = L["DERECHA"],
	TOP_RIGHT = L["ARRIBA DCHA."], BOTTOM_RIGHT = L["ABAJO DCHA."],
	INSIDE = L["DENTRO"] }
-- layout = true: además POR FILA, FILAS y CRECE (UF-1 / UF-2)
function CF:ExtraRows(d, x, y, w, getKind, getPart, after, layout)
	local GDm = HUI.GroupDesign
	local rows = {}
	local function Opt(field) return GDm:Opt(getKind(), getPart(), field) end
	local function Set(field, v)
		GDm:Set(getKind(), getPart(), field, v)
		after()
		-- el contenedor de Blizzard no deja cambiar cuántos caben: al recargar
		if HUI.auraNeedReload then HUI.auraNeedReload = nil CF:NeedReload() end
	end
	local al = Label(d, L["POSICIÓN"])
	al:SetPoint("TOPLEFT", x, y - 4)
	local items = {}
	for _, k in ipairs(HUI.BUFF_ANCHORS or { "TOP", "BOTTOM", "LEFT", "RIGHT" }) do items[#items + 1] = { k, ANCHOR_NAMES[k] or k } end
	local anchor = Cycler(d, w - 96, items, function() return Opt("anchor") end, function(v) Set("anchor", v) end)
	anchor:SetPoint("TOPLEFT", x + 96, y)
	rows[#rows + 1] = { field = "anchor", label = al, ctl = anchor }
	y = y - 28
	local tl = Label(d, L["TIEMPO"])
	tl:SetPoint("TOPLEFT", x, y - 4)
	local timer = Choice(d, { { true, L["SÍ"] }, { false, "NO" } }, 70, function() return Opt("timer") end,
		function(v) Set("timer", v) end)
	timer:SetPoint("TOPLEFT", d, "TOPLEFT", x + w - 46, y)
	rows[#rows + 1] = { field = "timer", label = tl, ctl = timer }
	y = y - 28
	local ml = Label(d, L["SOLO TUYOS"])
	ml:SetPoint("TOPLEFT", x, y - 4)
	local mine = Choice(d, { { true, L["SÍ"] }, { false, "NO" } }, 70, function() return Opt("mine") end,
		function(v) Set("mine", v) end)
	mine:SetPoint("TOPLEFT", d, "TOPLEFT", x + w - 46, y)
	rows[#rows + 1] = { field = "mine", label = ml, ctl = mine }
	y = y - 28
	if layout then
		local half = math.floor(w / 2)
		local nums = {}
		for i = 1, 20 do nums[i] = { i, tostring(i) } end
		local pl = Label(d, L["POR FILA"])
		pl:SetPoint("TOPLEFT", x, y - 4)
		local per = Cycler(d, half - 66, nums, function() return Opt("perLine") end, function(v) Set("perLine", v) end)
		per:SetPoint("TOPLEFT", x + 58, y)
		rows[#rows + 1] = { field = "perLine", label = pl, ctl = per }
		local rl = Label(d, L["FILAS"])
		rl:SetPoint("TOPLEFT", x + half + 4, y - 4)
		local nr = {}
		for i = 1, 5 do nr[i] = { i, tostring(i) } end
		local rws = Cycler(d, half - 52, nr, function() return Opt("rows") end, function(v) Set("rows", v) end)
		rws:SetPoint("TOPLEFT", x + w - (half - 52), y)
		rows[#rows + 1] = { field = "rows", label = rl, ctl = rws }
		y = y - 28
		local gl = Label(d, L["CRECE"])
		gl:SetPoint("TOPLEFT", x, y - 4)
		local gw = math.floor((w - 62) / 2)
		local gh = Cycler(d, gw, { { "AUTO", L["AUTO"] }, { "LEFT", L["IZQUIERDA"] }, { "RIGHT", L["DERECHA"] } },
			function() return Opt("growH") end, function(v) Set("growH", v) end)
		gh:SetPoint("TOPLEFT", x + 58, y)
		rows[#rows + 1] = { field = "growH", label = gl, ctl = gh }
		local gv = Cycler(d, gw, { { "OUT", L["HACIA FUERA"] }, { "IN", L["HACIA EL MARCO"] } },
			function() return Opt("growV") end, function(v) Set("growV", v) end)
		gv:SetPoint("TOPLEFT", x + w - gw, y)
		rows[#rows + 1] = { field = "growV", label = Label(d, ""), ctl = gv }
		y = y - 28
		local note = Label(d, L["En algunos clientes las auras no crecen hacia arriba: se reserva el alto de todas las filas. Con 1 FILA quedan pegadas al marco."], 8)
		note:SetPoint("TOPLEFT", x, y)
		note:SetWidth(w)
		note:SetJustifyH("LEFT")
		note:SetWordWrap(true)
		rows[#rows + 1] = { field = "rows", label = note, ctl = { Refresh = function() end, SetShown = function() end } }
		y = y - 30
	end
	return rows, y
end

function CF:RefreshExtraRows(rows, kind, part)
	local GDm = HUI.GroupDesign
	for _, r in ipairs(rows or {}) do
		local on = GDm and GDm:HasExtra(kind, part, r.field) or false
		r.label:SetShown(on)
		if r.ctl.GetObjectType then r.ctl:SetShown(on) else ShowRow(r.ctl, on) end
		if on then r.ctl:Refresh() end
	end
end

function CF:BuildMemberDesigner(d, id, kinds, title)
	local GDm = HUI.GroupDesign
	if not GDm then return end
	self.mdes = self.mdes or {}
	local S = { id = id, kinds = kinds, kind = kinds[1], sel = nil, rows = {}, sliders = {}, previews = {} }
	self.mdes[id] = S
	-- piezas de todos sus tipos, en orden
	local parts, seen = {}, {}
	for _, k in ipairs(kinds) do
		for _, part in ipairs(GDm.KIND_PARTS[k]) do
			if not seen[part] then seen[part] = true parts[#parts + 1] = part end
		end
	end
	S.sel = parts[1]
	local function Pick(key) S.sel = key CF:RefreshMemberDesigner(S) end
	local function Avail(key) return GDm:HasPart(S.kind, key) end

	local BOX_H = 450
	local left = ColCard(d, title, 0, 0, COL_L, 10)
	local y = -24
	local items = {}
	for _, k in ipairs(kinds) do items[#items + 1] = { k, GDm.KIND_LABEL[k] } end
	local tabs = Choice(d, items, 100, function() return S.kind end,
		function(v) S.kind = v CF:RefreshMemberDesigner(S) end)
	tabs:SetPoint("TOPLEFT", d, "TOPLEFT", 0, y)
	S.rows[#S.rows + 1] = tabs
	y = y - 30
	S.chips = {}
	local per = math.floor((COL_L + 6) / 156)
	for i, key in ipairs(parts) do
		local col, row = (i - 1) % per, math.floor((i - 1) / per)
		local b = Button(d, GDm.LABEL[key], 150, 22, function() Pick(key) end)
		b:SetPoint("TOPLEFT", col * 156, y - row * 26)
		HUI:FitText(b.text, 130, 6)
		b.text:ClearAllPoints()
		b.text:SetPoint("CENTER", 4, 0)
		b.led = HUI:CreateLED(b, 5)
		b.led:SetPoint("LEFT", 6, 0)
		b.key = key
		S.chips[i] = b
	end
	y = y - 26 * math.ceil(#parts / per) - 4
	local box = PreviewBox(d, COL_L, BOX_H)
	box:SetPoint("TOPLEFT", 0, y)
	S.box = box
	box:HookScript("OnShow", function() C_Timer.After(0, function() CF:RefreshMemberDesigner(S) end) end)
	for _, k in ipairs(kinds) do
		local f = MDCreatePreview(k, box)
		if f then
			local pv = MD_PREVIEW[k] or { 2.4, 0, 0 }
			f:SetScale(pv[1])
			f:ClearAllPoints()
			f:SetPoint("CENTER", box, "CENTER", pv[2] / pv[1], pv[3] / pv[1])
			f.mdHome = { box, pv }
			S.previews[k] = f
		end
	end
	S.hits = {}
	for i, key in ipairs(parts) do
		S.hits[key] = HitZone(box, box:GetFrameLevel() + 40 + i, GDm.LABEL[key], GDm.DESC[key],
			function() Pick(key) end, {
				can = function() return Avail(key) end,
				get = function() return select(3, GDm:Get(S.kind, key)) end,
				set = function(dx, dy)
					GDm:Set(S.kind, key, "dx", dx, true)
					GDm:Set(S.kind, key, "dy", dy, true)
					CF:RefreshMemberDesigner(S)
				end,
				scale = function()
					local f = S.previews[S.kind]
					return f and f:GetEffectiveScale() or 1
				end,
				range = { -999, 999, -999, 999 }, -- se recorta con GDm:Range al guardar
				clamp = function() return GDm:Range(S.kind) end,
				-- rombo de la barra de UF-2 (en espejo): X al revés
				dir = function()
					local f = S.previews[S.kind]
					return (key == "icon" and f and f.bOn and f.bFlip) and -1 or 1
				end,
				done = function() GDm:Refresh(S.kind) end,
			})
	end
	S.selBox = SelBox(box, box:GetFrameLevel() + 70)
	y = y - BOX_H - 10
	local n = Label(d, L["Se aplica a los marcos de verdad fuera de combate. Para verlos sin grupo: /enso test party · raid · boss."], 8)
	n:SetPoint("TOPLEFT", 0, y)
	n:SetWidth(COL_L)
	n:SetJustifyH("LEFT")
	y = y - 24

	-- Columna derecha: la pieza elegida
	local right = ColCard(d, L["PIEZA ELEGIDA"], COL_RX, 0, COL_RW, 10)
	local ry = -24
	S.title = HUI:TacFont(Label(d, "", 12, C.accent), 14)
	S.title:SetPoint("TOPLEFT", COL_RX, ry)
	S.title:SetWidth(COL_RW)
	S.title:SetJustifyH("LEFT")
	ry = ry - 20
	S.desc = Label(d, "", 8)
	S.desc:SetPoint("TOPLEFT", COL_RX, ry)
	S.desc:SetWidth(COL_RW)
	S.desc:SetJustifyH("LEFT")
	S.desc:SetWordWrap(true)
	ry = ry - 44
	local ml = Label(d, L["MOSTRAR"])
	ml:SetPoint("TOPLEFT", COL_RX, ry - 4)
	local show = Choice(d, { { true, L["SÍ"] }, { false, "NO" } }, 70,
		function() return (GDm:Get(S.kind, S.sel)) end,
		function(v)
			local ok, err = pcall(GDm.Set, GDm, S.kind, S.sel, "show", v)
			CF:RefreshMemberDesigner(S)
			if not ok then geterrorhandler()(err) end
		end)
	show:SetPoint("TOPLEFT", d, "TOPLEFT", COL_RX + COL_RW - 46, ry)
	S.rows[#S.rows + 1] = show
	ry = ry - 28
	S.geom = {}
	for i, def in ipairs({ { "size", L["TAMAÑO"], 0.5, 2, 0.05, "%.2f" }, { "dx", L["DESPLAZ. X"], -150, 150, 1, "%d" },
		{ "dy", L["DESPLAZ. Y"], -60, 60, 1, "%d" } }) do
		local l = Label(d, def[2])
		l:SetPoint("TOPLEFT", COL_RX, ry)
		local sl = Slider(d, COL_RW, def[3], def[4], def[5],
			function() return select(i + 1, GDm:Get(S.kind, S.sel)) end,
			function(v) GDm:Set(S.kind, S.sel, def[1], v) CF:RefreshMemberDesigner(S) end, def[6])
		sl:SetPoint("TOPLEFT", COL_RX, ry - 14)
		S.sliders[i] = sl
		S.geom[i] = { label = l, slider = sl, field = def[1] }
		ry = ry - 40
	end
	S.noSize = Label(d, L["El alto de las barras se cambia en la pestaña TAMAÑO."], 8)
	S.noSize:SetPoint("TOPLEFT", COL_RX, ry + 120)
	S.noSize:SetWidth(COL_RW)
	S.noSize:SetJustifyH("LEFT")
	local hasExtra = false
	for _, k in ipairs(kinds) do
		for _, part in ipairs(GDm.KIND_PARTS[k]) do if GDm.EXTRA[part] then hasExtra = true end end
	end
	if hasExtra then
		S.extra, ry = self:ExtraRows(d, COL_RX, ry, COL_RW, function() return S.kind end, function() return S.sel end,
			function() CF:RefreshMemberDesigner(S) end)
	end
	ry = ry - 4
	local rs = Button(d, L["RESTABLECER ESTE MARCO"], COL_RW, 20, function()
		GDm:Reset(S.kind)
		CF:RefreshMemberDesigner(S)
	end)
	rs:SetPoint("TOPLEFT", COL_RX, ry)
	ry = ry - 26
	right:SetHeight(10 - ry + 4)
	ry = ry - 22
	S.app, ry = self:AppearanceCard(d, COL_RX, ry, COL_RW,
		function() return GDm.KIND_SHAPE[S.kind] or GDm.KIND_UNIT[S.kind] end, function() return S.kind end)
	left:SetHeight(10 - y)
	S.size = self:SizeCard(d, y - 22, kinds, function() return S.kind end,
		function(k) return GDm.KIND_LABEL[k] or k end, function() CF:RefreshMemberDesigner(S) end)
end

function CF:RefreshMemberDesigner(S)
	local GDm = HUI.GroupDesign
	if not (GDm and S and S.chips) then return end
	local kind, sel = S.kind, S.sel
	local function Avail(key) return GDm:HasPart(kind, key) end
	for _, b in ipairs(S.chips) do
		local avail = Avail(b.key)
		local shown = avail and (GDm:Get(kind, b.key))
		b.led:SetVertexColor(unpack(shown and C.led or C.ledOff))
		local on = b.key == sel
		b:SetColor(on and SEL or nil)
		for _, l in ipairs(b.huiBorder or {}) do l:SetVertexColor(unpack(on and C.accent or HB.edge)) end
		b.text:SetTextColor(unpack(on and C.accent or (shown and C.text or C.dim)))
		b:SetAlpha(avail and 1 or 0.4)
	end
	for k, f in pairs(S.previews) do
		if not f.mdDocked then f:SetShown(k == kind) end
	end
	local f = S.previews[kind]
	if f then GDm:RefreshPreview(kind) end
	-- Zoom automático (no en lanzamiento: abajo tiene el suyo)
	if f and not f.mdDocked and f.mdHome and not (HUI.UF and HUI.UF.CAST_KINDS and HUI.UF.CAST_KINDS[kind]) then
		FitPreviewSoon(f, S.box, f.mdHome[2][1] + 0.6)
	end
	-- Lanzamiento: la barra cambia de ancho y alto; la vista previa se
	-- encoge lo justo para que quepa entera (con el rombo y el texto)
	if f and not f.mdDocked and f.mdHome and HUI.UF and HUI.UF.CAST_KINDS[kind] then
		local bx, pv = f.mdHome[1], f.mdHome[2]
		local w, h = f:GetWidth() or 1, f:GetHeight() or 1
		local sc = math.min(pv[1], (bx:GetWidth() - 90) / math.max(1, w), (bx:GetHeight() - 110) / math.max(1, h))
		f:SetScale(math.max(0.5, sc))
		f:ClearAllPoints()
		f:SetPoint("CENTER", bx, "CENTER", (pv[2] + 20) / f:GetScale(), pv[3] / f:GetScale())
	end
	for key, hb in pairs(S.hits) do
		local r = f and not f.mdDocked and GDm:Region(f, kind, key)
		hb:ClearAllPoints()
		if r and Avail(key) then
			hb:SetAllPoints(r)
			hb:Show()
		else
			hb:Hide()
		end
	end
	local r = f and not f.mdDocked and GDm:Region(f, kind, sel)
	local box = S.selBox
	if r and Avail(sel) then
		box:ClearAllPoints()
		box:SetPoint("TOPLEFT", r, "TOPLEFT", -3, 3)
		box:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", 3, -3)
		box.label:SetText(GDm.LABEL[sel])
		box:Show()
	else
		box:Hide()
	end
	S.title:SetText(GDm.LABEL[sel] .. "  ·  " .. GDm.KIND_LABEL[kind])
	local desc = GDm.DESC[sel] or ""
	if not Avail(sel) then desc = desc .. "  " .. L["(No existe en este marco.)"] end
	S.desc:SetText(desc)
	local avail = Avail(sel)
	local R = GDm:Range(kind)
	for _, g in ipairs(S.geom) do
		local on = avail and not (g.field == "size" and GDm.NOSIZE[sel])
		g.label:SetShown(on)
		g.slider:SetShown(on)
		if g.slider.SetRange then
			if g.field == "dx" then g.slider:SetRange(R[1], R[2]) elseif g.field == "dy" then g.slider:SetRange(R[3], R[4]) end
		end
	end
	S.noSize:SetShown(avail and GDm.NOSIZE[sel] or false)
	self:RefreshExtraRows(S.extra, kind, avail and sel or nil)
	self:RefreshSizeCard(S.size)
	for _, row in ipairs(S.rows) do row:Refresh() end
	for _, sl in ipairs(S.sliders) do sl:Refresh() end
	self:RefreshAppearance(S.app)
end

---------------------------------------------------------------------------
-- DISEÑADOR de CL-1 (página CLASS PANEL, solo Forever): las secciones del
-- panel de tu clase en una vista previa (botones de mentira, mismos
-- ajustes). Pulsa una sección: a la derecha se muestra / oculta, su rótulo,
-- tamaño, por fila, alto, orden (SUBIR / BAJAR) y qué botones salen.
-- Debajo de la vista previa: ancho y letra de todo el panel.
---------------------------------------------------------------------------
local CL_FALLBACK = { size = 30, h1 = 16, h2 = 11, cols = 0 }
local CL_DESC = {
	spells = "Botones de hechizos: salen los que conoces. Pulsa un icono de abajo para ocultarlo o volver a mostrarlo.",
	stance = "Las habilidades de la actitud activa (cambian solas, también en combate).",
	forms = "Teclas grandes de las formas o actitudes, con su atajo.",
	power = "Barra de tu recurso.",
	combo = "Puntos de combo en el objetivo.",
	shards = "Fragmentos de alma: número grande y una marca por fragmento.",
	chips = "Fichas con lo que tienes puesto y lo que falta (en rojo si avisa).",
	stock = "Piedras o comida conjurada: clic para usar, clic derecho para crear.",
	mark = "Marca del cazador en tu objetivo (con su tiempo) y la barra del disparo automático.",
	dots = "Tus daños en el tiempo sobre el objetivo: botón para lanzarlo y barra con lo que le queda (FALTA en rojo). Pulsa un icono de abajo para ocultarlo.",
	action = "Botón con su ficha: Drenar alma se ilumina con el objetivo bajo el 25 %; la piedra de alma dice en quién está o avisa si no está puesta.",
	mana = "Barra de maná con Transfusión de vida al lado (se ilumina con poco maná y vida de sobra).",
}
local CL_HIDE_N, CL_HIDE_PER = 24, 8

-- Valor de un ajuste de la sección (guardado o de serie)
local function CLValue(CLm, key, field)
	local v = CLm.K.Sec(key)[field]
	if v ~= nil then return v end
	local i = CLm:SectionInfo(key)
	if i and i.def[field] ~= nil then return i.def[field] end
	if i and i.kind == "forms" and field == "h1" then return CLm.K.FormsH() end
	return CL_FALLBACK[field]
end

function CF:BuildClassPanel(p)
	local CLm = HUI.modules.ClassPanel
	local P = CLm and CLm.NewPreview and CLm:NewPreview(p)
	if not P then
		local n = Label(p, L["Tu clase no tiene panel CL-1."], 9, C.dim)
		n:SetPoint("TOPLEFT", 0, -4)
		return
	end
	local K = CLm.K
	local S = { p = p, P = P, chips = {}, rows = {}, geom = {}, hide = {} }
	self.cld = S
	local function Pick(key) S.sel = key CF:RefreshClassPanel() end
	local function Later() C_Timer.After(0.2, function() CF:RefreshClassPanel() end) end

	-- Columna izquierda: secciones + vista previa
	local BOX_H = 540
	local left = ColCard(p, "CL-1  ·  " .. (UnitClass("player") or ""), 0, 0, COL_L, 10)
	local y = -24
	local secs = CLm:Sections()
	S.per = math.floor((COL_L + 6) / 156)
	S.chipY = y
	for _, sec in ipairs(secs) do
		local b = Button(p, sec.name, 150, 22, function() Pick(sec.key) end)
		HUI:FitText(b.text, 130, 6)
		b.text:ClearAllPoints()
		b.text:SetPoint("CENTER", 4, 0)
		b.led = HUI:CreateLED(b, 5)
		b.led:SetPoint("LEFT", 6, 0)
		b.key = sec.key
		S.chips[sec.key] = b
	end
	y = y - 26 * math.ceil(#secs / S.per) - 4
	local box = PreviewBox(p, COL_L, BOX_H)
	box:SetPoint("TOPLEFT", 0, y)
	S.box = box
	P.frame:SetParent(box)
	P.frame:SetFrameLevel(box:GetFrameLevel() + 2)
	P.onRebuilt = function() CF:LayoutClassPreview() end
	-- la vista previa se actualiza como el panel (4 veces por segundo)
	local acc = 0
	box:HookScript("OnUpdate", function(_, e)
		acc = acc + e
		if acc < 0.25 then return end
		acc = 0
		P:Update()
	end)
	box:HookScript("OnShow", function()
		-- hechizos o formas nuevos desde la última vez: rehacer la vista previa
		C_Timer.After(0, function() P:Rebuild(true) CF:RefreshClassPanel() end)
	end)
	S.hits = {}
	for i, sec in ipairs(secs) do
		local hb = HitZone(box, box:GetFrameLevel() + 60 + i, sec.name, L[CL_DESC[sec.kind] or ""],
			function() Pick(sec.key) end)
		-- rueda sobre una sección: su tamaño principal
		hb:EnableMouseWheel(true)
		hb:SetScript("OnMouseWheel", function(_, d) S.sel = sec.key CF:ClassPanelWheel(sec.key, d) end)
		S.hits[sec.key] = hb
	end
	S.selBox = SelBox(box, box:GetFrameLevel() + 90)
	y = y - BOX_H - 10
	local n = Label(p, L["Los cambios se ven al momento en la vista previa y en el panel (en combate, al salir). La rueda sobre una sección cambia su tamaño. Los ajustes son de tu clase y valen en los tres estilos."], 8)
	n:SetPoint("TOPLEFT", 0, y)
	n:SetWidth(COL_L)
	n:SetJustifyH("LEFT")
	n:SetWordWrap(true)
	y = y - 30
	left:SetHeight(10 - y)

	-- Todo el panel (debajo de la vista previa)
	y = y - 22
	local y0 = y
	local pc = ColCard(p, L["PANEL"], 0, y, COL_L, 10)
	y = y - 24
	local half = math.floor((COL_L - 40) / 2)
	local wl = Label(p, L["ANCHO"])
	wl:SetPoint("TOPLEFT", 0, y)
	local wsl = Slider(p, half, 240, 560, 10, function() return K.Width() end,
		function(v) K.DB().width = v CLm:Changed() end, "%d")
	wsl:SetPoint("TOPLEFT", 0, y - 14)
	S.rows[#S.rows + 1] = wsl
	local fl = Label(p, L["LETRA"])
	fl:SetPoint("TOPLEFT", half + 40, y)
	local fsl = Slider(p, half, 0.8, 1.5, 0.05,
		function() local f = K.DB().font return type(f) == "number" and f or 1 end,
		function(v) K.DB().font = v CLm:Changed() end, "%.2f")
	fsl:SetPoint("TOPLEFT", half + 40, y - 14)
	S.rows[#S.rows + 1] = fsl
	y = y - 48
	-- Tamaño de todo el panel = su escala en MOVE UI (la misma que la rueda)
	local zl = Label(p, L["TAMAÑO"])
	zl:SetPoint("TOPLEFT", 0, y)
	local zsl = Slider(p, half, 0.5, 2, 0.05,
		function() local l = HUI.layout return (l and l.scales and l.scales.classpanel) or 1 end,
		function(v)
			if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
			local l, f = HUI.layout, CLm.frame
			if not (l and f) then return end
			l.scales.classpanel = math.floor(v * 100 + 0.5) / 100
			HUI:ApplyLayout(f)
		end, "%.2f")
	zsl:SetPoint("TOPLEFT", 0, y - 14)
	S.rows[#S.rows + 1] = zsl
	y = y - 48
	local sl = Label(p, L["PANEL CL-1"])
	sl:SetPoint("TOPLEFT", 0, y - 4)
	local show = Choice(p, { { true, L["MOSTRAR"] }, { false, L["OCULTAR"] } }, 110,
		function() return not (HUI.db.classpanel and HUI.db.classpanel.enabled == false) end,
		function(v) CLm:SetLive(v) end)
	show:SetPoint("TOPLEFT", p, "TOPLEFT", 120, y)
	S.rows[#S.rows + 1] = show
	local ra = Button(p, L["RESTABLECER TODO"], 180, 20, function() CLm:ResetAll() Later() end)
	ra:SetPoint("TOPLEFT", COL_L - 180, y)
	y = y - 30
	pc:SetHeight(y0 + 10 - y)

	-- Columna derecha: la sección elegida (se coloca en RefreshClassPanel)
	S.right = ColCard(p, L["SECCIÓN ELEGIDA"], COL_RX, 0, COL_RW, 10)
	S.title = HUI:TacFont(Label(p, "", 12, C.accent), 14)
	S.title:SetPoint("TOPLEFT", COL_RX, -24)
	S.title:SetWidth(COL_RW)
	S.title:SetJustifyH("LEFT")
	S.desc = Label(p, "", 8)
	S.desc:SetPoint("TOPLEFT", COL_RX, -44)
	S.desc:SetWidth(COL_RW)
	S.desc:SetJustifyH("LEFT")
	S.desc:SetWordWrap(true)
	local function SecTab() return K.Sec(S.sel or "?") end
	-- Filas MOSTRAR / OCULTAR (no SÍ / NO: así se pueden ocultar)
	local function Row(text, get, set)
		local l = Label(p, text)
		local c = Choice(p, { { true, L["MOSTRAR"] }, { false, L["OCULTAR"] } }, 80, get,
			function(v) set(v) CLm:Changed() Later() end)
		S.rows[#S.rows + 1] = c
		return { label = l, choice = c }
	end
	S.rShow = Row(L["SECCIÓN"], function() return SecTab().show ~= false end, function(v) SecTab().show = v end)
	S.rLabel = Row(L["RÓTULO"], function() return SecTab().label ~= false end, function(v) SecTab().label = v end)
	-- Deslizadores (rango y rótulo según el tipo de sección)
	for _, field in ipairs({ "size", "h1", "h2", "cols" }) do
		local l = Label(p, "")
		local sld = Slider(p, COL_RW, 0, 100, 1,
			function() return CLValue(CLm, S.sel or "?", field) or 0 end,
			function(v) SecTab()[field] = v CLm:Changed() end, "%d")
		S.geom[#S.geom + 1] = { field = field, label = l, slider = sld }
	end
	-- Orden
	S.ordLabel = Label(p, L["ORDEN"])
	S.up = Button(p, L["SUBIR"], 90, 20, function() if S.sel then CLm:MoveSection(S.sel, -1) Later() end end)
	S.down = Button(p, L["BAJAR"], 90, 20, function() if S.sel then CLm:MoveSection(S.sel, 1) Later() end end)
	-- Botones de la sección (ocultar uno a uno)
	S.hideLabel = Label(p, L["BOTONES (PULSA PARA OCULTAR)"])
	S.hideNone = Label(p, L["(Aún no conoces ninguno.)"], 8)
	for i = 1, CL_HIDE_N do
		local b = CreateFrame("Button", nil, p)
		b:SetSize(30, 30)
		BG(b, HB.input)
		BD(b, HB.edge)
		b.icon = b:CreateTexture(nil, "ARTWORK")
		b.icon:SetPoint("TOPLEFT", 2, -2)
		b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
		b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		b.off = b:CreateTexture(nil, "OVERLAY")
		b.off:SetTexture(M.white)
		b.off:SetSize(34, 2)
		b.off:SetPoint("CENTER")
		b.off:SetRotation(math.rad(-45))
		b.off:SetVertexColor(1, 0.3, 0.24, 1)
		b:SetScript("OnClick", function(self)
			HUI:Sound("click")
			local h = K.Hidden()
			h[self.id] = (not h[self.id]) or nil
			CLm:Changed()
			Later()
		end)
		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			if not pcall(GameTooltip.SetSpellByID, GameTooltip, self.id) then GameTooltip:AddLine(K.Name(self.id) or "?", 1, 1, 1) end
			GameTooltip:AddLine(K.Hidden()[self.id] and L["Oculto: pulsa para mostrarlo."] or L["Pulsa para ocultarlo."], 0.6, 0.6, 0.6)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", GameTooltip_Hide)
		b:Hide()
		S.hide[i] = b
	end
	S.reset = Button(p, L["RESTABLECER SECCIÓN"], COL_RW, 20, function()
		if S.sel then CLm:ResetSection(S.sel) Later() end
	end)
	S.sel = secs[1] and secs[1].key
	P:Rebuild(true)
end

-- Rueda sobre una sección de la vista previa: su tamaño principal
function CF:ClassPanelWheel(key, d)
	local CLm = HUI.modules.ClassPanel
	local info = CLm and CLm:SectionInfo(key)
	if not info then return end
	local kd = CLm.KINDS[info.kind] or {}
	local field = (kd.size and "size") or (kd.h1 and "h1")
	if not field then return end
	local r = kd[field]
	local cur = CLValue(CLm, key, field) or r[1]
	-- tamaño 0 = automático: la rueda empieza desde un valor razonable
	if cur == 0 and d > 0 then cur = math.max(r[1], 24) - 2 end
	CLm.K.Sec(key)[field] = math.max(r[1], math.min(r[2], cur + d * 2))
	CLm:Changed()
	self:RefreshClassPanel()
end

-- Vista previa: escala para que quepa, zonas de cada sección y contorno
function CF:LayoutClassPreview()
	local S = self.cld
	if not (S and S.P and S.box) then return end
	local f, box = S.P.frame, S.box
	local fw, fh = f:GetWidth() or 1, f:GetHeight() or 1
	local sc = math.max(0.5, math.min(1.6, (box:GetWidth() - 60) / fw, (box:GetHeight() - 56) / fh))
	f:SetScale(sc)
	f:ClearAllPoints()
	f:SetPoint("TOP", box, "TOP", 0, -36 / sc)
	local ranges = S.P.ranges or {}
	for key, hb in pairs(S.hits) do
		local r = ranges[key]
		hb:ClearAllPoints()
		if r then
			hb:SetPoint("TOPLEFT", f, "TOPLEFT", 4 * sc, r[1] * sc)
			hb:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", -4 * sc, r[2] * sc)
			hb:Show()
		else
			hb:Hide()
		end
	end
	local r = S.sel and ranges[S.sel]
	local sb = S.selBox
	if r then
		local info = HUI.modules.ClassPanel:SectionInfo(S.sel)
		sb:ClearAllPoints()
		sb:SetPoint("TOPLEFT", f, "TOPLEFT", 2 * sc, (r[1] + 2) * sc)
		sb:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", -2 * sc, (r[2] - 2) * sc)
		sb.label:SetText(info and info.name or "")
		sb:Show()
	else
		sb:Hide()
	end
	self:RefreshClassHide()
end

-- Iconos para ocultar botones sueltos (salen de lo que conoces)
function CF:RefreshClassHide()
	local S = self.cld
	if not (S and S.P) then return end
	local CLm = HUI.modules.ClassPanel
	local info = CLm:SectionInfo(S.sel or "")
	local kd = info and CLm.KINDS[info.kind] or {}
	local ids = (kd.spells and S.P.secSpells[S.sel]) or {}
	local hidden = CLm.K.Hidden()
	for i, b in ipairs(S.hide) do
		local id = kd.spells and S.hideTop and ids[i]
		if id then
			b.id = id
			b.icon:SetTexture(CLm.K.Icon(id) or 134400)
			local off = hidden[id] and true or false
			b.icon:SetDesaturated(off)
			b.icon:SetAlpha(off and 0.4 or 1)
			b.off:SetShown(off)
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", S.p, "TOPLEFT", COL_RX + ((i - 1) % CL_HIDE_PER) * 36,
				S.hideTop - math.floor((i - 1) / CL_HIDE_PER) * 36)
			b:Show()
		else
			b:Hide()
		end
	end
	S.hideNone:SetShown(kd.spells and S.hideTop and #ids == 0 or false)
end

function CF:RefreshClassPanel()
	local S = self.cld
	if not (S and S.P) then return end
	local CLm = HUI.modules.ClassPanel
	local p = S.p
	-- botones de sección en el orden del panel, con su LED
	local secs = CLm:Sections()
	local found = false
	for i, sec in ipairs(secs) do
		local b = S.chips[sec.key]
		if b then
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", p, "TOPLEFT", ((i - 1) % S.per) * 156, S.chipY - math.floor((i - 1) / S.per) * 26)
			local shown = CLm.K.Sec(sec.key).show ~= false
			local on = sec.key == S.sel
			if on then found = true end
			b.led:SetVertexColor(unpack(shown and C.led or C.ledOff))
			b:SetColor(on and SEL or nil)
			for _, l in ipairs(b.huiBorder or {}) do l:SetVertexColor(unpack(on and C.accent or HB.edge)) end
			b.text:SetTextColor(unpack(on and C.accent or (shown and C.text or C.dim)))
		end
	end
	if not found then S.sel = secs[1] and secs[1].key end
	local info = CLm:SectionInfo(S.sel or "")
	if not info then return end
	local kd = CLm.KINDS[info.kind] or {}
	S.title:SetText(info.name)
	S.desc:SetText(L[CL_DESC[info.kind] or ""])
	-- columna derecha de arriba abajo (cada tipo tiene sus ajustes)
	local ry = -44 - math.max(24, math.ceil((S.desc:GetStringHeight() or 12) + 10))
	local function PlaceRow(row, on)
		row.label:SetShown(on)
		row.choice:SetShown(on)
		if not on then return end
		row.label:ClearAllPoints()
		row.label:SetPoint("TOPLEFT", p, "TOPLEFT", COL_RX, ry - 4)
		row.choice:SetPoint("TOPLEFT", p, "TOPLEFT", COL_RX + COL_RW - 168, ry)
		ry = ry - 28
	end
	PlaceRow(S.rShow, true)
	PlaceRow(S.rLabel, info.label and true or false)
	local LBL = { size = L["TAMAÑO"], h1 = L["ALTO"], h2 = L["ALTO"], cols = L["POR FILA (0 = AUTO)"] }
	for _, g in ipairs(S.geom) do
		local r = kd[g.field]
		local on = r and true or false
		g.label:SetShown(on)
		g.slider:SetShown(on)
		if on then
			local a, b = r[1], r[2]
			g.slider:SetRange(a, b)
			g.label:SetText(r[3] and L[r[3]] or LBL[g.field])
			if g.field == "cols" and a > 0 then g.label:SetText(L["POR FILA"]) end
			g.label:ClearAllPoints()
			g.label:SetPoint("TOPLEFT", p, "TOPLEFT", COL_RX, ry)
			g.slider:ClearAllPoints()
			g.slider:SetPoint("TOPLEFT", p, "TOPLEFT", COL_RX, ry - 14)
			ry = ry - 42
		end
	end
	S.ordLabel:ClearAllPoints()
	S.ordLabel:SetPoint("TOPLEFT", p, "TOPLEFT", COL_RX, ry - 4)
	S.up:ClearAllPoints()
	S.up:SetPoint("TOPLEFT", p, "TOPLEFT", COL_RX + COL_RW - 184, ry)
	S.down:ClearAllPoints()
	S.down:SetPoint("TOPLEFT", p, "TOPLEFT", COL_RX + COL_RW - 90, ry)
	ry = ry - 30
	S.hideLabel:SetShown(kd.spells and true or false)
	if kd.spells then
		S.hideLabel:ClearAllPoints()
		S.hideLabel:SetPoint("TOPLEFT", p, "TOPLEFT", COL_RX, ry)
		S.hideNone:ClearAllPoints()
		S.hideNone:SetPoint("TOPLEFT", p, "TOPLEFT", COL_RX, ry - 18)
		S.hideTop = ry - 16
		ry = ry - 16 - 36 * math.ceil(CL_HIDE_N / CL_HIDE_PER) - 4
	else
		S.hideTop = nil
	end
	S.reset:ClearAllPoints()
	S.reset:SetPoint("TOPLEFT", p, "TOPLEFT", COL_RX, ry)
	ry = ry - 26
	S.right:SetHeight(10 - ry + 4)
	for _, row in ipairs(S.rows) do row:Refresh() end
	for _, g in ipairs(S.geom) do if g.slider:IsShown() then g.slider:Refresh() end end
	self:LayoutClassPreview()
end

---------------------------------------------------------------------------
-- DISEÑADOR de IP-1 (pestaña de GENERAL): las celdas en tres carriles
-- (IZQUIERDA / CENTRO / DERECHA, como en la barra de abajo); se arrastran
-- para cambiar el orden o el lado. Derecha: la celda elegida.
---------------------------------------------------------------------------
local IP_LANE_H, IP_LANE_GAP, IP_LABEL_W, IP_TOP = 34, 8, 86, 26
local IP_TRAY_W = 118 -- casillas de la bandeja (celdas ocultas)

-- Celda en el diseñador: icono y el valor que tiene ahora en la barra
local function IPChipFace(DB, b, key)
	local cell = DB.cells and DB.cells[key]
	local txt
	if key == "profs" then txt = L["PROFESIONES"]
	elseif cell then
		local v = cell.value and cell.value:GetText()
		if issecretvalue and issecretvalue(v) then v = nil end
		txt = (v and v ~= "") and v or (DB.ITEM_LABEL[key] or key)
	else txt = DB.ITEM_LABEL[key] or key end
	b.text:SetText(txt)
end

function CF:BuildDataDesigner(d)
	local DB = HUI.modules.DataBar
	if not (DB and DB.Order and DB.bar) then
		local n = Label(d, L["IP-1 está desactivado (HUB-1 > MODULES)."], 9)
		n:SetPoint("TOPLEFT", 0, -4)
		return
	end
	HUI.db.databar = HUI.db.databar or {}
	self.ipSel = self.ipSel or "time"
	self.ipRows, self.ipSliders = {}, {}
	local SIDE_LABEL = { LEFT = L["IZQUIERDA"], CENTER = L["CENTRO"], RIGHT = L["DERECHA"] }

	local left = ColCard(d, L["CELDAS DE IP-1"], 0, 0, COL_L, 10)
	local y = -24
	local TRAY_Y = IP_TOP + 3 * (IP_LANE_H + IP_LANE_GAP) + 18
	local TRAY_H = 2 * IP_LANE_H + 6
	local BOX_H = TRAY_Y + TRAY_H + 10
	local box = PreviewBox(d, COL_L, BOX_H)
	box:SetPoint("TOPLEFT", 0, y)
	box:HookScript("OnHide", function() DB:Highlight(nil) end)
	self.ipBox = box
	self.ipLanes = {}
	local function LaneBG(f)
		local bg = f:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints()
		bg:SetTexture(M.white)
		bg:SetVertexColor(0, 0, 0, 0.28)
		BD(f)
	end
	for i, side in ipairs(DB.SIDES) do
		local ly = -IP_TOP - (i - 1) * (IP_LANE_H + IP_LANE_GAP)
		local lane = CreateFrame("Frame", nil, box)
		lane:SetPoint("TOPLEFT", IP_LABEL_W, ly)
		lane:SetPoint("TOPRIGHT", -10, ly)
		lane:SetHeight(IP_LANE_H)
		LaneBG(lane)
		local t = HUI:CreateText(box, 8, C.dim, true)
		t:SetPoint("LEFT", lane, "LEFT", -IP_LABEL_W + 10, 0)
		t:SetText(SIDE_LABEL[side])
		lane.side = side
		self.ipLanes[i] = lane
	end
	-- Bandeja: las celdas ocultas (arrastrar a un carril = mostrarla)
	local tray = CreateFrame("Frame", nil, box)
	tray:SetPoint("TOPLEFT", IP_LABEL_W, -TRAY_Y)
	tray:SetPoint("TOPRIGHT", -10, -TRAY_Y)
	tray:SetHeight(TRAY_H)
	LaneBG(tray)
	local tt = HUI:CreateText(box, 8, C.dim, true)
	tt:SetPoint("TOPLEFT", tray, "TOPLEFT", -IP_LABEL_W + 10, -4)
	tt:SetText(L["OCULTAS"])
	self.ipTrayEmpty = HUI:CreateText(tray, 8, C.dim, true)
	self.ipTrayEmpty:SetPoint("CENTER")
	self.ipTrayEmpty:SetText(L["Arrastra aquí una celda para ocultarla."])
	self.ipTray = tray
	local mark = box:CreateTexture(nil, "OVERLAY")
	mark:SetTexture(M.white)
	mark:SetVertexColor(unpack(C.accent))
	mark:SetSize(2, IP_LANE_H)
	mark:Hide()
	self.ipMark = mark
	local trayGlow = tray:CreateTexture(nil, "BORDER")
	trayGlow:SetAllPoints()
	trayGlow:SetTexture(M.white)
	trayGlow:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.12)
	trayGlow:Hide()

	-- Cajas de celda: clic = elegir, arrastrar = mover, clic derecho = ocultar/mostrar
	self.ipBoxes = {}
	local function BoxXY()
		local x, yy = GetCursorPosition()
		local sc = box:GetEffectiveScale()
		return x / sc - box:GetLeft(), box:GetTop() - yy / sc
	end
	local function Drop(b, x, yy)
		if yy >= TRAY_Y - 10 then
			mark:Hide()
			trayGlow:Show()
			return "TRAY", 0
		end
		trayGlow:Hide()
		local li = math.floor((yy - IP_TOP + IP_LANE_GAP / 2) / (IP_LANE_H + IP_LANE_GAP)) + 1
		li = math.max(1, math.min(3, li))
		local side = DB.SIDES[li]
		local lane = DB:Lanes(false)[side]
		local idx, lastRight, firstLeft = 1, nil, nil
		for _, k in ipairs(lane) do
			local o = self.ipBoxes[k]
			if k ~= b.key and o and DB:ItemShown(k) then
				if o.x0 + o.w / 2 < x then
					idx = idx + 1
					lastRight = o.x0 + o.w
				elseif not firstLeft then
					firstLeft = o.x0
				end
			elseif k ~= b.key and o and not DB:ItemShown(k) then
				-- las ocultas cuentan en el orden pero no se dibujan en el carril
				if not firstLeft then idx = idx + 1 end
			end
		end
		local mx = firstLeft and (firstLeft - 2) or lastRight and (lastRight + 1) or (IP_LABEL_W + (COL_L - IP_LABEL_W - 10) / 2)
		mark:ClearAllPoints()
		mark:SetPoint("TOPLEFT", box, "TOPLEFT", mx, -IP_TOP - (li - 1) * (IP_LANE_H + IP_LANE_GAP))
		mark:Show()
		return side, idx
	end
	local function ToggleShown(key)
		if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
		DB:SetItem(key, "show", not DB:ItemShown(key))
		CF:RefreshDataDesigner()
	end
	for _, key in ipairs(DB:Order()) do
		local b = CreateFrame("Button", nil, box)
		b:SetHeight(IP_LANE_H - 8)
		b:SetFrameLevel(box:GetFrameLevel() + 10)
		b:RegisterForClicks("RightButtonUp")
		b.bg = BG(b, C.bgHi)
		BD(b)
		function b:SetColor(col) self.col = col self.bg:SetVertexColor(unpack(col or HB.ctl)) end
		local cell = DB.cells[key]
		local icon = key == "profs" and "hammer" or (cell and cell.def.icon)
		b.icon = HUI:CreateIcon(b, icon or "apps", 12, { 1, 1, 1, 0.85 })
		b.icon:SetPoint("LEFT", 6, 0)
		b.text = HUI:CreateText(b, 8, C.text, true)
		b.text:SetPoint("LEFT", b.icon, "RIGHT", 5, 0)
		b.text:SetPoint("RIGHT", -4, 0)
		b.text:SetJustifyH("LEFT")
		b.text:SetWordWrap(false)
		IPChipFace(DB, b, key)
		b.key = key
		b:SetScript("OnEnter", function(s)
			if s.dragging then return end
			DB:Highlight(key)
			GameTooltip:SetOwner(s, "ANCHOR_TOP")
			GameTooltip:AddLine(DB.ITEM_LABEL[key] or key, 1, 1, 1)
			if DB.ITEM_DESC[key] then GameTooltip:AddLine(DB.ITEM_DESC[key], 0.75, 0.75, 0.75, true) end
			GameTooltip:AddLine(L["Arrastra para cambiar el orden o el lado."], C.accent[1], C.accent[2], C.accent[3])
			GameTooltip:AddLine(DB:ItemShown(key) and L["Clic derecho: ocultar."] or L["Clic derecho: mostrar."], C.accent[1], C.accent[2], C.accent[3])
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() DB:Highlight(nil) GameTooltip_Hide() end)
		b:SetScript("OnClick", function(_, button)
			if button == "RightButton" then CF.ipSel = key ToggleShown(key) end
		end)
		local function Finish(s)
			if not s.dragging then return end
			local drop = s.drop
			s.dragging, s.drop = nil, nil
			s:SetScript("OnUpdate", nil)
			mark:Hide()
			trayGlow:Hide()
			s:SetFrameLevel(box:GetFrameLevel() + 10)
			if s.moved and drop then
				if InCombatLockdown() then
					HUI:Print(L["No disponible en combate."])
				elseif drop[1] == "TRAY" then
					if DB:ItemShown(key) then DB:SetItem(key, "show", false) end
				else
					if not DB:ItemShown(key) then DB:SetItem(key, "show", true) end
					DB:MoveItem(key, drop[1], drop[2])
				end
			end
			s.moved = nil
			CF:RefreshDataDesigner()
		end
		b:SetScript("OnMouseDown", function(s, button)
			if button ~= "LeftButton" then return end
			HUI:Sound("click")
			CF.ipSel = key
			CF:RefreshDataDesigner()
			local x, yy = BoxXY()
			s.dragging = { x = x, y = yy }
			s.moved = nil
			GameTooltip_Hide()
			s:SetScript("OnUpdate", function(self)
				if not IsMouseButtonDown("LeftButton") then return Finish(self) end
				local cx, cy = BoxXY()
				if not self.moved and math.abs(cx - self.dragging.x) + math.abs(cy - self.dragging.y) < 4 then return end
				self.moved = true
				self:SetFrameLevel(box:GetFrameLevel() + 30)
				self:ClearAllPoints()
				self:SetPoint("CENTER", box, "TOPLEFT", cx, -cy)
				local side, idx = Drop(self, cx, cy)
				self.drop = { side, idx }
			end)
		end)
		b:SetScript("OnMouseUp", Finish)
		b:SetScript("OnHide", Finish)
		self.ipBoxes[key] = b
	end
	-- Los valores de las casillas siguen a la barra (cada segundo)
	local acc = 0
	box:SetScript("OnUpdate", function(_, dt)
		acc = acc + dt
		if acc < 1 then return end
		acc = 0
		for k, b in pairs(CF.ipBoxes) do if not b.dragging then IPChipFace(DB, b, k) end end
	end)
	y = y - BOX_H - 10
	local n = Label(d, L["Así se ve tu barra: arrastra una celda para cambiarla de orden o de lado, o llévala a OCULTAS para quitarla (clic derecho también). Al pasar el ratón se marca en la barra real. Con IP-1 ARRIBA van todas en fila, en el orden de los tres carriles seguidos."], 8)
	n:SetPoint("TOPLEFT", 0, y)
	n:SetWidth(COL_L)
	n:SetJustifyH("LEFT")
	n:SetWordWrap(true)
	y = y - 40

	-- Columna derecha: la celda elegida
	local right = ColCard(d, L["CELDA ELEGIDA"], COL_RX, 0, COL_RW, 10)
	local ry = -24
	self.ipTitle = HUI:TacFont(Label(d, "", 12, C.accent), 14)
	self.ipTitle:SetPoint("TOPLEFT", COL_RX, ry)
	self.ipTitle:SetWidth(COL_RW)
	self.ipTitle:SetJustifyH("LEFT")
	ry = ry - 20
	self.ipDesc = Label(d, "", 8)
	self.ipDesc:SetPoint("TOPLEFT", COL_RX, ry)
	self.ipDesc:SetWidth(COL_RW)
	self.ipDesc:SetJustifyH("LEFT")
	self.ipDesc:SetWordWrap(true)
	ry = ry - 40
	local function ToggleRow(text, x, get, set)
		local l = Label(d, text)
		l:SetPoint("TOPLEFT", x, ry - 4)
		local t = Choice(d, { { true, L["SÍ"] }, { false, "NO" } }, 70, get, set)
		t:SetPoint("TOPLEFT", d, "TOPLEFT", x + (x == COL_RX and 96 or 90), ry)
		self.ipRows[#self.ipRows + 1] = t
		return l, t
	end
	ToggleRow(L["MOSTRAR"], COL_RX,
		function() return (DB:Item(CF.ipSel)) end,
		function(v) DB:SetItem(CF.ipSel, "show", v) CF:RefreshDataDesigner() end)
	ry = ry - 28
	self.ipIconL, self.ipIconT = ToggleRow(L["ICONO"], COL_RX,
		function() return DB:Opt(CF.ipSel, "icon") ~= false end,
		function(v) DB:SetOpt(CF.ipSel, "icon", (not v) and false or nil) CF:RefreshDataDesigner() end)
	self.ipLabL, self.ipLabT = ToggleRow(L["RÓTULO"], COL_RX + 150,
		function() return DB:Opt(CF.ipSel, "label") ~= false end,
		function(v) DB:SetOpt(CF.ipSel, "label", (not v) and false or nil) CF:RefreshDataDesigner() end)
	ry = ry - 30
	-- Formato (cada celda el suyo; solo se ve el de la elegida)
	self.ipFmtL = Label(d, L["FORMATO"])
	self.ipFmtL:SetPoint("TOPLEFT", COL_RX, ry)
	self.ipFmt = {}
	for key, list in pairs(DB.FORMATS or {}) do
		local items = {}
		for i, it in ipairs(list) do items[i] = { it[1] or "DEF", it[2] } end
		local c = Choice(d, items, math.floor((COL_RW - 4 * (#items - 1)) / #items) - 2,
			function() return DB:Opt(key, "fmt") or "DEF" end,
			function(v) DB:SetOpt(key, "fmt", v ~= "DEF" and v or nil) end)
		c:SetPoint("TOPLEFT", d, "TOPLEFT", COL_RX, ry - 14)
		self.ipFmt[key] = c
		self.ipRows[#self.ipRows + 1] = c
	end
	self.ipFmtNone = Label(d, L["Esta celda no tiene formatos."], 8)
	self.ipFmtNone:SetPoint("TOPLEFT", COL_RX, ry - 18)
	ry = ry - 46
	self.ipWLabel = Label(d, L["ANCHO"])
	self.ipWLabel:SetPoint("TOPLEFT", COL_RX, ry)
	self.ipW = Slider(d, COL_RW, 60, 320, 2,
		function() return select(2, DB:Item(CF.ipSel)) end,
		function(v) DB:SetItem(CF.ipSel, "w", v) CF:RefreshDataDesigner() end, "%d")
	self.ipW:SetPoint("TOPLEFT", COL_RX, ry - 14)
	self.ipSliders[#self.ipSliders + 1] = self.ipW
	self.ipWAuto = Label(d, L["Ancho automático: según tus profesiones."], 8)
	self.ipWAuto:SetPoint("TOPLEFT", COL_RX, ry - 14)
	ry = ry - 42
	local sl = Label(d, L["LADO (IP-1 ABAJO)"])
	sl:SetPoint("TOPLEFT", COL_RX, ry)
	ry = ry - 14
	local side = Choice(d, { { "LEFT", L["IZQUIERDA"] }, { "CENTER", L["CENTRO"] }, { "RIGHT", L["DERECHA"] } }, 94,
		function() return select(3, DB:Item(CF.ipSel)) end,
		function(v) DB:MoveItem(CF.ipSel, v, 999) CF:RefreshDataDesigner() end)
	side:SetPoint("TOPLEFT", d, "TOPLEFT", COL_RX, ry)
	self.ipRows[#self.ipRows + 1] = side
	ry = ry - 32
	local function Step(delta)
		local _, _, s = DB:Item(CF.ipSel)
		local lane = DB:Lanes(false)[s]
		for i, k in ipairs(lane) do
			if k == CF.ipSel then
				local to = i + delta
				if to >= 1 and to <= #lane then DB:MoveItem(CF.ipSel, s, to) end
				break
			end
		end
		CF:RefreshDataDesigner()
	end
	local before = Button(d, "< " .. L["ANTES"], 142, 20, function() Step(-1) end)
	before:SetPoint("TOPLEFT", COL_RX, ry)
	local after = Button(d, L["DESPUÉS"] .. " >", 142, 20, function() Step(1) end)
	after:SetPoint("TOPLEFT", COL_RX + 150, ry)
	ry = ry - 30
	right:SetHeight(10 - ry + 4)

	-- Debajo: la barra entera (posición, visibilidad, fondo, letra, alto,
	-- plantillas y restablecer)
	ry = ry - 22
	local card2 = ColCard(d, L["BARRA"], COL_RX, ry, COL_RW, 10)
	local top2 = ry
	ry = ry - 24
	local pl = Label(d, L["POSICIÓN"])
	pl:SetPoint("TOPLEFT", COL_RX, ry)
	ry = ry - 14
	local pos = Choice(d, { { "BOTTOM", L["ABAJO · TODO EL ANCHO"] }, { "TOP", L["ARRIBA"] } }, 142,
		function() return DB:IsDocked() and "BOTTOM" or "TOP" end,
		function(v)
			if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
			if (v == "TOP") == (not DB:IsDocked()) then return end
			DB:SetDock(v)
			if HUI.Arrange then HUI:Arrange(HUI.db.arrangePreset or "CENTER") end
		end)
	pos:SetPoint("TOPLEFT", d, "TOPLEFT", COL_RX, ry)
	self.ipRows[#self.ipRows + 1] = pos
	ry = ry - 32
	local vl = Label(d, L["VISIBILIDAD"])
	vl:SetPoint("TOPLEFT", COL_RX, ry)
	ry = ry - 14
	local vis = Choice(d, { { "ALWAYS", L["SIEMPRE"] }, { "COMBAT", L["SIN COMBATE"] }, { "MOUSE", L["AL PASAR"] } }, 94,
		function() return HUI.db.databar.vis or "ALWAYS" end,
		function(v) HUI.db.databar.vis = (v ~= "ALWAYS") and v or nil end)
	vis:SetPoint("TOPLEFT", d, "TOPLEFT", COL_RX, ry)
	self.ipRows[#self.ipRows + 1] = vis
	ry = ry - 32
	local bl = Label(d, L["FONDO"])
	bl:SetPoint("TOPLEFT", COL_RX, ry)
	local bgS = Slider(d, COL_RW, 0, 100, 5,
		function() return HUI.db.databar.bg or (HUI.isMinimal and 0 or 100) end,
		function(v) HUI.db.databar.bg = math.floor(v + 0.5) DB:ApplyBarLook() end, "%d")
	bgS:SetPoint("TOPLEFT", COL_RX, ry - 14)
	self.ipSliders[#self.ipSliders + 1] = bgS
	ry = ry - 42
	local fl = Label(d, L["LETRA (+/-)"])
	fl:SetPoint("TOPLEFT", COL_RX, ry)
	local fS = Slider(d, COL_RW, -3, 6, 1,
		function() return HUI.db.databar.font or 0 end,
		function(v)
			v = math.floor(v + 0.5)
			HUI.db.databar.font = (v ~= 0) and v or nil
			for _, cell in pairs(DB.cells or {}) do DB:ApplyCellLook(cell) end
			DB:Refresh("*")
			DB:ApplyDesign()
		end, "%d")
	fS:SetPoint("TOPLEFT", COL_RX, ry - 14)
	self.ipSliders[#self.ipSliders + 1] = fS
	ry = ry - 42
	local hl = Label(d, L["ALTO (AL RECARGAR)"])
	hl:SetPoint("TOPLEFT", COL_RX, ry)
	local hS = Slider(d, COL_RW, 26, 60, 1,
		function() return HUI.db.databar.h or (DB.bar and math.floor(DB.bar:GetHeight() + 0.5)) or 34 end,
		function(v)
			v = math.floor(v + 0.5)
			if v ~= HUI.db.databar.h then HUI.db.databar.h = v CF:NeedReload() end
		end, "%d")
	hS:SetPoint("TOPLEFT", COL_RX, ry - 14)
	self.ipSliders[#self.ipSliders + 1] = hS
	ry = ry - 42
	local tl = Label(d, L["PLANTILLAS"])
	tl:SetPoint("TOPLEFT", COL_RX, ry)
	ry = ry - 16
	local tw = math.floor((COL_RW - 8) / 3)
	for i, t in ipairs(DB.TEMPLATES or {}) do
		local tb = Button(d, t.label, tw, 20, function()
			if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
			DB:ApplyTemplate(t.id)
			CF:RefreshDataDesigner()
		end)
		tb:SetPoint("TOPLEFT", COL_RX + (i - 1) * (tw + 4), ry)
		tb:HookScript("OnEnter", function(s)
			GameTooltip:SetOwner(s, "ANCHOR_TOP")
			GameTooltip:AddLine(t.label, 1, 1, 1)
			if t.keys then
				local names = {}
				for _, k in ipairs(DB:Order()) do if t.keys[k] and DB:HasItem(k) then names[#names + 1] = DB.ITEM_LABEL[k] or k end end
				GameTooltip:AddLine(table.concat(names, ", "), 0.75, 0.75, 0.75, true)
			else
				GameTooltip:AddLine(L["Todas las celdas de serie."], 0.75, 0.75, 0.75, true)
			end
			GameTooltip:AddLine(L["Solo cambia qué celdas se ven (orden y anchos se quedan)."], C.accent[1], C.accent[2], C.accent[3], true)
			GameTooltip:Show()
		end)
		tb:HookScript("OnLeave", GameTooltip_Hide)
	end
	ry = ry - 30
	local rs = Button(d, L["RESTABLECER IP-1"], COL_RW, 20, function()
		DB:ResetDesign()
		CF:RefreshDataDesigner()
	end)
	rs:SetPoint("TOPLEFT", COL_RX, ry)
	ry = ry - 28
	card2:SetHeight(top2 - ry + 10)
	left:SetHeight(math.max(10 - y, 10 - ry))
end

function CF:RefreshDataDesigner()
	local DB = HUI.modules.DataBar
	if not (DB and self.ipBoxes) then return end
	HUI.db.databar = HUI.db.databar or {}
	local sel = self.ipSel
	-- Escala: el carril más largo cabe en el ancho
	local laneW = COL_L - IP_LABEL_W - 10
	local lanes = DB:Lanes(false)
	local function W(k)
		if k == "profs" then return ((DB.profW or 0) > 1) and DB.profW or 344 end
		local cell = DB.cells and DB.cells[k]
		local w = cell and cell:GetWidth()
		return (w and w > 1) and w or (select(2, DB:Item(k)))
	end
	local maxT = 1
	for _, side in ipairs(DB.SIDES) do
		local t = 0
		for _, k in ipairs(lanes[side]) do if DB:ItemShown(k) then t = t + W(k) end end
		maxT = math.max(maxT, t)
	end
	local s = math.min(0.62, (laneW - 4) / maxT)
	local function Paint(b, k)
		local on = k == sel
		b:SetColor(on and SEL or nil)
		for _, l in ipairs(b.huiBorder or {}) do l:SetVertexColor(unpack(on and C.accent or HB.edge)) end
		b.text:SetTextColor(unpack(on and C.accent or C.text))
		b.icon:SetVertexColor(unpack(on and C.accent or { 1, 1, 1, 0.85 }))
		IPChipFace(DB, b, k)
	end
	local hidden = {}
	for li, side in ipairs(DB.SIDES) do
		local list = {}
		for _, k in ipairs(lanes[side]) do
			if DB:ItemShown(k) then list[#list + 1] = k else hidden[#hidden + 1] = k end
		end
		local total = 0
		for _, k in ipairs(list) do total = total + math.floor(W(k) * s) end
		local x
		if side == "LEFT" then x = IP_LABEL_W + 2
		elseif side == "CENTER" then x = IP_LABEL_W + (laneW - total) / 2
		else x = IP_LABEL_W + laneW - total - 2 end
		for _, k in ipairs(list) do
			local b = self.ipBoxes[k]
			if b then
				local w = math.floor(W(k) * s)
				b.x0, b.w = x, w
				if not b.dragging then
					b:ClearAllPoints()
					b:SetPoint("TOPLEFT", self.ipBox, "TOPLEFT", x + 1, -IP_TOP - (li - 1) * (IP_LANE_H + IP_LANE_GAP) - 4)
				end
				b:SetWidth(math.max(18, w - 2))
				b:SetAlpha(1)
				Paint(b, k)
			end
			x = x + math.floor(W(k) * s)
		end
	end
	-- Bandeja de ocultas: casillas iguales, en filas
	local perRow = math.max(1, math.floor((laneW - 8) / (IP_TRAY_W + 4)))
	for i, k in ipairs(hidden) do
		local b = self.ipBoxes[k]
		if b then
			local c, r = (i - 1) % perRow, math.floor((i - 1) / perRow)
			b.x0, b.w = nil, nil
			if not b.dragging then
				b:ClearAllPoints()
				b:SetPoint("TOPLEFT", self.ipTray, "TOPLEFT", 4 + c * (IP_TRAY_W + 4), -4 - r * (IP_LANE_H - 4))
			end
			b:SetWidth(IP_TRAY_W)
			b:SetAlpha(0.7)
			Paint(b, k)
		end
	end
	self.ipTrayEmpty:SetShown(#hidden == 0)

	self.ipTitle:SetText(DB.ITEM_LABEL[sel] or sel)
	self.ipDesc:SetText(DB.ITEM_DESC[sel] or "")
	local auto = sel == "profs"
	self.ipW:SetShown(not auto)
	self.ipWAuto:SetShown(auto)
	-- Icono / rótulo / formato solo donde sirven
	local cell = DB.cells and DB.cells[sel]
	local hasIcon = cell and cell.icon and not HUI.isEstelar
	local hasLabel = cell and (cell.labelText or "") ~= ""
	self.ipIconL:SetShown(hasIcon and true or false)
	self.ipIconT.buttons[1]:SetShown(hasIcon and true or false)
	self.ipLabL:SetShown(hasLabel and true or false)
	self.ipLabT.buttons[1]:SetShown(hasLabel and true or false)
	local anyFmt = false
	for k, c in pairs(self.ipFmt) do
		c:SetShown(k == sel)
		if k == sel then anyFmt = true end
	end
	self.ipFmtNone:SetShown(not anyFmt)
	for _, r in ipairs(self.ipRows) do r:Refresh() end
	for _, sl in ipairs(self.ipSliders) do sl:Refresh() end
end

function CF:RefreshUFDesigner()
	local UFm = HUI.UF
	if not (UFm and self.ufdChips) then return end
	local unit, sel = self.ufdUnit, self.ufdSel
	local only = UFm.DESIGN_ONLY[sel]
	for _, b in ipairs(self.ufdChips) do
		local avail = not UFm.DESIGN_ONLY[b.key] or UFm.DESIGN_ONLY[b.key] == unit
		local shown = avail and UFm:PartShown(unit, b.key)
		b.led:SetVertexColor(unpack(shown and C.led or C.ledOff))
		local on = b.key == sel
		b:SetColor(on and SEL or nil)
		for _, l in ipairs(b.huiBorder or {}) do l:SetVertexColor(unpack(on and C.accent or HB.edge)) end
		b.text:SetTextColor(unpack(on and C.accent or (shown and C.text or C.dim)))
		b:SetAlpha(avail and 1 or 0.4)
	end
	local sk = self.ufdPreview and UFm:PaintPreview(self.ufdPreview, unit)
	self.ufdSkin = sk
	local pv = self.ufdPreview
	local fa = pv and pv.fakeAura and pv.fakeAura[unit]
	local regions = sk and { portrait = sk.pf, name = sk.name, level = sk.lv or sk.level, hpText = sk.hpText,
		power = sk.power, xp = sk.xpRest, combat = sk.combat, buffs = fa and fa.buffs.row,
		debuffs = fa and fa.debuffs.row, classPower = pv.fakeCP,
		elite = pv.classDragon and pv.classDragon:IsShown() and pv.classDragon } or {}
	for key, hb in pairs(self.ufdHits or {}) do
		local r = regions[key]
		hb:ClearAllPoints()
		if r and not (UFm.DESIGN_ONLY[key] and UFm.DESIGN_ONLY[key] ~= unit) then
			hb:SetAllPoints(r)
			hb:Show()
		else
			hb:Hide()
		end
	end
	local r = regions[sel]
	local box = self.ufdSelBox
	if r and not (only and only ~= unit) then
		box:ClearAllPoints()
		box:SetPoint("TOPLEFT", r, "TOPLEFT", -3, 3)
		box:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", 3, -3)
		box:Show()
	else
		box:Hide()
	end
	local tag = unit == "target" and "UF-2" or "UF-1"
	self.ufdTitle:SetText(UFm.DESIGN_LABEL[sel] .. "  ·  " .. HUI:ShowLabel(tag))
	local desc = UFm.DESIGN_DESC[sel] or ""
	if only and only ~= unit then desc = desc .. "  " .. L["(No existe en este marco.)"] end
	self.ufdDesc:SetText(desc)
	local movable = UFm.DESIGN_MOVE[sel] and true or false
	local wide = UFm.AURA_PART[sel] and true or false
	for i, g in ipairs(self.ufdGeom) do
		g.label:SetShown(movable)
		g.slider:SetShown(movable)
		if g.slider.SetRange and i > 1 then
			if i == 2 then g.slider:SetRange(wide and -200 or -150, wide and 200 or 150)
			else g.slider:SetRange(wide and -150 or -60, wide and 150 or 60) end
		end
	end
	if self.ufdFixed then self.ufdFixed:SetShown(not movable) end
	self:RefreshExtraRows(self.ufdExtra, UFm.AuraKind(unit), (not only or only == unit) and sel or nil)
	self:RefreshSizeCard(self.ufdSize)
	if self.ufdCastGo then self.ufdCastGo:SetShown(sel == "cast") end
	if pv and self.ufdBox then FitPreviewSoon(pv, self.ufdBox, 1.8) end
	self:RefreshAppearance(self.ufdApp)
	for _, row in ipairs(self.ufdRows) do row:Refresh() end
	for _, sl in ipairs(self.ufdSliders) do sl:Refresh() end
end

function CF:RefreshUnits()
	self:RefreshCastPreview()
	for _, r in ipairs(self.unitRows) do r:Refresh() end
	self.gapSlider:Refresh()
	for _, sl in ipairs(self.sizeSliders or {}) do sl:Refresh() end
	self:RefreshUFDesigner()
	for _, S in pairs(self.mdes or {}) do self:RefreshMemberDesigner(S) end
end

---------------------------------------------------------------------------
-- NAMEPLATES (placas de nombre): DISEÑADOR con vista previa + tamaño,
-- objetivo, aggro y comportamiento · todo en vivo
--
--  ESTILO  [A · ROMBO][B · BLOQUE][C · FINA]
--  [ENEMIGO PNJ][ENEMIGO JUGADOR][ALIADO JUGADOR][ALIADO PNJ]
--  (VIDA)(ROMBO)(NOMBRE)(NIVEL)(LANZAMIENTO)... ← piezas (LED = visible)
--  ┌──────────── vista previa (placa de verdad, clicable) ────────────┐
--  │                ★                                                 │
--  │         ◆ [LV 60> RAZORMANE ...   ▣▣▣                            │
--  └──────────────────────────────────────────────────────────────────┘
--  (OBJETIVO)(LANZANDO)(NO CORTABLE)...      ← estado de la muestra
--  PIEZA: MOSTRAR · TAMAÑO · DESPLAZ. X / Y · opciones de la pieza
---------------------------------------------------------------------------
local function ApplyPlates()
	local np = HUI.modules.Nameplates
	if np and np.ApplySettings then np:ApplySettings() end
	if CF.RefreshDesigner then CF:RefreshDesigner() end
end

-- Hasta dónde se puede desplazar una pieza de la placa (deslizador y arrastre)
local NP_DX, NP_DY = -150, -70

local PREVIEW_STATES = {
	{ "target", L["OBJETIVO"] }, { "cast", L["LANZANDO"] }, { "locked", L["NO CORTABLE"] }, { "quest", L["MISIÓN"] },
	{ "shield", L["ESCUDO"] }, { "exec", L["EJECUCIÓN"] }, { "range", L["LEJOS"] }, { "marker", L["MARCA"] },
}

function CF:BuildPlates(p)
	local np = HUI.db.nameplates
	local NPm = HUI.modules.Nameplates
	self.plateRows, self.plateSliders = {}, {}
	self.npUT = self.npUT or "ENEMY_NPC"
	self.npSel = self.npSel or "hp"
	self.npState = self.npState or { target = true, cast = true, locked = false, quest = true, shield = true,
		exec = false, range = false, marker = true, rank = "ELITE" }
	local subs = PageTabs(p, { L["DISEÑADOR"], L["TAMAÑO Y OBJETIVO"], L["COMPORTAMIENTO"] })
	-- Pestañas 2 y 3: la placa de muestra queda a la vista a la derecha
	self:PageDock(p, { [2] = true, [3] = true }, function()
		return { { CF.npPreview, 1.3, 0, 30 } }
	end, function()
		local m = HUI.modules.Nameplates
		if m and CF.npPreview then m:PaintPreview(CF.npPreview, CF.npUT, CF.npState) end
	end)
	local P, y = subs[1], 0 -- pestaña y altura en curso (las ayudas los leen)
	local function Track(c) self.plateRows[#self.plateRows + 1] = c return c end
	local function SliderRow(label, minV, maxV, step, get, set, fmt)
		local l = Label(P, label)
		l:SetPoint("TOPLEFT", 0, y - 4)
		local sl = Slider(P, 300, minV, maxV, step, get, set, fmt or "%.2f")
		sl:SetPoint("TOPLEFT", 150, y)
		self.plateSliders[#self.plateSliders + 1] = sl
		y = y - 28
		return sl, l
	end
	local function KeySlider(label, minV, maxV, step, key, default, fmt)
		return SliderRow(label, minV, maxV, step,
			function() return np[key] or default end,
			function(v) np[key] = v ApplyPlates() end, fmt)
	end
	local function ChoiceRow(label, items, w, get, set)
		local l = Label(P, label)
		l:SetPoint("TOPLEFT", 0, y - 4)
		local c = Track(Choice(P, items, w, get, set))
		c:SetPoint("TOPLEFT", P, "TOPLEFT", 150, y)
		y = y - 26
		return c, l
	end
	local function Row(label, key, default, items, w)
		return ChoiceRow(label, items or { { true, L["SÍ"] }, { false, "NO" } }, w or 70,
			function() if np[key] == nil then return default end return np[key] end,
			function(v) np[key] = v ApplyPlates() end)
	end
	local function Note(text, x, w)
		local n = Label(P, text, 8)
		n:SetPoint("TOPLEFT", x or 0, y)
		n:SetWidth(w or CW)
		n:SetJustifyH("LEFT")
		y = y - 22
		return n
	end

	-------------------------------------------------------------------
	-- Pestaña 1 · DISEÑADOR: izquierda la placa, derecha la pieza elegida
	-------------------------------------------------------------------
	local d = P
	local left = ColCard(d, L["DISEÑO"], 0, 0, COL_L, 506)
	y = -24
	local stl = Label(d, L["ESTILO"])
	stl:SetPoint("TOPLEFT", 0, y - 4)
	Track(Choice(d, { { "DIAMOND", L["A · ROMBO"] }, { "BLOCK", L["B · BLOQUE"] }, { "THIN", L["C · FINA"] } }, 100,
		function() return np.style or "DIAMOND" end,
		function(v) np.style = v ApplyPlates() end)):SetPoint("TOPLEFT", d, "TOPLEFT", 90, y)
	y = y - 30
	-- Tipo de unidad
	local tabs = {}
	for _, ut in ipairs(NPm and NPm.UTYPES or {}) do tabs[#tabs + 1] = { ut, NPm.UTYPE_LABEL[ut] } end
	Track(Choice(d, tabs, 150, function() return CF.npUT end,
		function(v) CF.npUT = v CF:RefreshDesigner() end)):SetPoint("TOPLEFT", d, "TOPLEFT", 0, y)
	y = y - 32
	-- Piezas: pulsar = elegir; el LED dice si se ve
	self.npChips = {}
	for i, key in ipairs(NPm and NPm.PARTS or {}) do
		local col, row = (i - 1) % 7, math.floor((i - 1) / 7)
		local b = Button(d, NPm.PART_LABEL[key], 85, 22, function() CF.npSel = key CF:RefreshDesigner() end)
		b:SetPoint("TOPLEFT", col * 89, y - row * 26)
		HUI:FitText(b.text, 70, 6)
		b.text:ClearAllPoints()
		b.text:SetPoint("CENTER", 4, 0)
		b.led = HUI:CreateLED(b, 5)
		b.led:SetPoint("LEFT", 6, 0)
		b.key = key
		self.npChips[#self.npChips + 1] = b
	end
	y = y - 26 * math.ceil(#(NPm and NPm.PARTS or {}) / 7) - 4

	-- Vista previa: una placa de verdad con datos de muestra
	local BOX_H = 230
	local box = PreviewBox(d, COL_L, BOX_H)
	box:SetPoint("TOPLEFT", 0, y)
	self.npBox = box
	if NPm and NPm.CreatePreview then
		local pf = NPm:CreatePreview(box)
		pf:SetScale(1.5)
		pf:ClearAllPoints()
		pf:SetPoint("CENTER", box, "CENTER", -10 / 1.5, -14 / 1.5)
		self.npPreview = pf
		-- Zonas clicables sobre cada pieza (las de después quedan encima)
		self.npHits = {}
		for i, key in ipairs(NPm.PARTS) do
			self.npHits[key] = HitZone(box, pf:GetFrameLevel() + 40 + i, NPm.PART_LABEL[key], NPm.PART_DESC[key],
				function() CF.npSel = key CF:RefreshDesigner() end, {
					get = function() return select(3, NPm:Part(CF.npUT, key)) end,
					set = function(dx, dy)
						NPm:SetPart(CF.npUT, key, "dx", dx)
						NPm:SetPart(CF.npUT, key, "dy", dy)
						CF:RefreshDesigner() -- solo la vista previa mientras se arrastra
					end,
					scale = function() return pf:GetEffectiveScale() end,
					range = { NP_DX, -NP_DX, NP_DY, -NP_DY },
					done = ApplyPlates,
				})
			self.npHits[key]:SetAllPoints(pf.P[key])
		end
		self.npSelBox = SelBox(box, pf:GetFrameLevel() + 70)
	end
	y = y - BOX_H - 8

	-- Estado de la muestra
	self.npStateChips = {}
	for i, st in ipairs(PREVIEW_STATES) do
		local b = Button(d, st[2], 74, 22, function()
			CF.npState[st[1]] = not CF.npState[st[1]]
			CF:RefreshDesigner()
		end)
		b:SetPoint("TOPLEFT", (i - 1) * 78, y)
		HUI:FitText(b.text, 68, 6)
		b.key = st[1]
		self.npStateChips[i] = b
	end
	y = y - 30
	local ml = Label(d, L["MUESTRA"])
	ml:SetPoint("TOPLEFT", 0, y - 4)
	Track(Choice(d, { { "NORMAL", L["NORMAL"] }, { "ELITE", L["ÉLITE"] }, { "RARE", L["RARO"] },
		{ "BOSS", L["JEFE"] }, { "NEUTRAL", L["NEUTRAL"] } }, 78,
		function() return CF.npState.rank end,
		function(v) CF.npState.rank = v CF:RefreshDesigner() end)):SetPoint("TOPLEFT", d, "TOPLEFT", 90, y)
	y = y - 30
	Note(L["La muestra solo cambia la vista previa. Lo demás se aplica al momento en las placas reales del tipo elegido."], 0, COL_L)

	-- Columna derecha: la pieza elegida
	local right = ColCard(d, L["PIEZA ELEGIDA"], COL_RX, 0, COL_RW, 300)
	local ry = -24
	self.npSelTitle = HUI:TacFont(Label(d, "", 12, C.accent), 14)
	self.npSelTitle:SetPoint("TOPLEFT", COL_RX, ry)
	self.npSelTitle:SetWidth(COL_RW)
	self.npSelTitle:SetJustifyH("LEFT")
	ry = ry - 20
	self.npSelDesc = Label(d, "", 8)
	self.npSelDesc:SetPoint("TOPLEFT", COL_RX, ry)
	self.npSelDesc:SetWidth(COL_RW)
	self.npSelDesc:SetJustifyH("LEFT")
	self.npSelDesc:SetWordWrap(true)
	ry = ry - 40
	local function PartGet(field, default)
		return function()
			local show, size, dx, dy = NPm:Part(CF.npUT, CF.npSel)
			local v = ({ show = show, size = size, dx = dx, dy = dy })[field]
			if v == nil then return default end
			return v
		end
	end
	local function PartSet(field)
		return function(v) NPm:SetPart(CF.npUT, CF.npSel, field, v) ApplyPlates() end
	end
	local shl = Label(d, L["MOSTRAR"])
	shl:SetPoint("TOPLEFT", COL_RX, ry - 4)
	Track(Choice(d, { { true, L["SÍ"] }, { false, "NO" } }, 70, PartGet("show", true), PartSet("show")))
		:SetPoint("TOPLEFT", d, "TOPLEFT", COL_RX + COL_RW - 46, ry)
	ry = ry - 28
	for _, def in ipairs({ { "size", L["TAMAÑO"], 0.5, 2, 0.05, "%.2f", 1 }, { "dx", L["DESPLAZ. X"], NP_DX, -NP_DX, 1, "%d", 0 },
		{ "dy", L["DESPLAZ. Y"], NP_DY, -NP_DY, 1, "%d", 0 } }) do
		local l = Label(d, def[2])
		l:SetPoint("TOPLEFT", COL_RX, ry)
		local sl = Slider(d, COL_RW, def[3], def[4], def[5], PartGet(def[1], def[7]), PartSet(def[1]), def[6])
		sl:SetPoint("TOPLEFT", COL_RX, ry - 14)
		self.plateSliders[#self.plateSliders + 1] = sl
		ry = ry - 42
	end
	-- Opciones de la pieza (hasta 4; se rellenan al elegir pieza)
	self.npOpts = {}
	for i = 1, 4 do
		local function opt() return (NPm.PART_OPTS[CF.npSel] or {})[i] end
		local l = Label(d, "")
		l:SetPoint("TOPLEFT", COL_RX, ry - 4)
		l:SetWidth(COL_RW - 56)
		l:SetJustifyH("LEFT")
		local c = Track(Choice(d, { { true, L["SÍ"] }, { false, "NO" } }, 70,
			function() local o = opt() return o and NPm:Opt(CF.npUT, CF.npSel, o[1]) or false end,
			function(v) local o = opt() if o then NPm:SetOpt(CF.npUT, CF.npSel, o[1], v) ApplyPlates() end end))
		c:SetPoint("TOPLEFT", d, "TOPLEFT", COL_RX + COL_RW - 46, ry)
		self.npOpts[i] = { row = c, label = l }
		ry = ry - 24
	end
	right:SetHeight(10 - ry + 4)

	-- Columna derecha, abajo: color y copia del tipo de unidad
	ry = ry - 22
	local typeCard = ColCard(d, L["TIPO DE UNIDAD"], COL_RX, ry, COL_RW, 10)
	local top2 = ry
	ry = ry - 24
	local cbl = Label(d, L["COLOR DE BARRA"])
	cbl:SetPoint("TOPLEFT", COL_RX, ry)
	ry = ry - 14
	Track(Choice(d, { { "AUTO", L["AUTO"] }, { "REACTION", L["REACCIÓN"] }, { "CLASS", L["CLASE"] },
		{ "THREAT", L["AMENAZA"] } }, 68,
		function() return NPm:ColorMode(CF.npUT) end,
		function(v) NPm:SetColorMode(CF.npUT, v) ApplyPlates() end)):SetPoint("TOPLEFT", d, "TOPLEFT", COL_RX, ry)
	ry = ry - 32
	local cl = Label(d, L["COPIAR ESTE DISEÑO A"])
	cl:SetPoint("TOPLEFT", COL_RX, ry)
	ry = ry - 14
	self.npCopy = {}
	for i, ut in ipairs(NPm and NPm.UTYPES or {}) do
		local b = Button(d, NPm.UTYPE_LABEL[ut], 142, 20, function()
			if ut == CF.npUT then return end
			NPm:CopyDesign(CF.npUT, ut)
			ApplyPlates()
			HUI:Print(string.format(L["Placas: diseño de %s copiado a %s."], NPm.UTYPE_LABEL[CF.npUT], NPm.UTYPE_LABEL[ut]))
		end)
		b:SetPoint("TOPLEFT", COL_RX + ((i - 1) % 2) * 150, ry - math.floor((i - 1) / 2) * 24)
		HUI:FitText(b.text, 134, 6)
		b.ut = ut
		self.npCopy[i] = b
	end
	ry = ry - 54
	local rt = Button(d, L["RESTABLECER ESTE TIPO"], COL_RW, 20, function()
		NPm:ResetDesign(CF.npUT)
		ApplyPlates()
		CF:RefreshPlates()
	end)
	rt:SetPoint("TOPLEFT", COL_RX, ry)
	ry = ry - 26
	typeCard:SetHeight(top2 - ry + 10)
	left:SetHeight(10 - ry)

	-------------------------------------------------------------------
	-- Pestaña 2 · TAMAÑO Y OBJETIVO
	-------------------------------------------------------------------
	P, y = subs[2], 0
	Section(P, L["TAMAÑO"], y) y = y - 22
	KeySlider(L["ESCALA PLACAS"], 0.6, 2, 0.05, "scale", 1)
	KeySlider(L["EXTRA OBJETIVO"], 1, 1.6, 0.05, "targetScale", 1.1)
	KeySlider(L["ANCHO PLACA"], 120, 320, 2, "width", 180, "%d")
	KeySlider(L["ALTO PLACA"], 18, 44, 1, "height", 24, "%d")
	Note(L["EXTRA OBJETIVO = tu objetivo se ve más grande que el resto (1.00 = igual)."])

	Section(P, L["OBJETIVO"], y) y = y - 22
	Row(L["FLECHAS"], "arrows", true)
	Row(L["ESTILO DE FLECHA"], "arrowStyle", "CHEVRON",
		{ { "CHEVRON", ">" }, { "DOUBLE", ">>" }, { "ARROW", "-->" }, { "TRIANGLE", L["TRIÁNGULO"] } }, 70)
	Row(L["COLOR DE FLECHA"], "arrowColor", "WHITE",
		{ { "WHITE", L["BLANCO"] }, { "ACCENT", L["ACENTO"] }, { "YELLOW", L["AMARILLO"] },
		  { "GREEN", L["VERDE"] }, { "CLASS", L["CLASE"] } }, 70)
	Row(L["ANIMADA"], "arrowAnim", true)
	Row(L["ATENUAR LAS DEMÁS"], "dimOthers", false)

	Section(P, L["AGGRO"], y) y = y - 22
	Row(L["QUIÉN TIENE EL AGGRO"], "aggro", true)
	Note(L["Nombre a la derecha de la placa · franja izquierda con tu amenaza (tanque: verde = lo tienes)."])

	-------------------------------------------------------------------
	-- Pestaña 3 · COMPORTAMIENTO
	-------------------------------------------------------------------
	P, y = subs[3], 0
	Section(P, L["COMPORTAMIENTO"], y) y = y - 22
	Row(L["ATENUAR SI ESTÁ LEJOS"], "fadeRange", true)
	KeySlider(L["EJECUCIÓN %"], 0, 50, 1, "execPct", 20, "%d")
	ChoiceRow(L["APILAR PLACAS"], { { true, L["SÍ"] }, { false, "NO" } }, 70,
		function()
			if np.stack ~= nil then return np.stack end
			return GetCVar and GetCVar("nameplateMotion") == "1"
		end,
		function(v) np.stack = v ApplyPlates() end)
	SliderRow(L["SEPARACIÓN"], 0.3, 2, 0.05,
		function() return np.overlapV or tonumber(GetCVar and GetCVar("nameplateOverlapV") or "") or 1.1 end,
		function(v) np.overlapV = v ApplyPlates() end)
	Note(L["LEJOS = fuera del alcance de tu hechizo más largo (25 yd o más). EJECUCIÓN 0 = sin raya. APILAR = una encima de otra en vez de superponerse (no en combate)."])
	y = y - 8

	Section(P, L["RESTABLECER"], y) y = y - 22
	local reset = Button(P, L["RESTABLECER TODAS LAS PLACAS"], 220, 20, function()
		np.scale, np.targetScale, np.arrows, np.dimOthers, np.aggro = 1, 1.1, true, false, true
		np.width, np.height = nil, nil
		np.arrowStyle, np.arrowColor, np.arrowAnim = "CHEVRON", "WHITE", true
		np.style, np.execPct, np.fadeRange, np.design = "DIAMOND", 20, true, nil
		ApplyPlates()
		CF:RefreshPlates()
	end)
	reset:SetPoint("TOPLEFT", 0, y - 2)
	y = y - 28
	Note(L["Estilo, diseño de todos los tipos, tamaño, objetivo y comportamiento vuelven a los de serie."])
end

-- Vista previa, piezas e inspector
function CF:RefreshDesigner()
	local NPm = HUI.modules.Nameplates
	if not (NPm and self.npChips) then return end
	local ut, sel = self.npUT, self.npSel
	for _, b in ipairs(self.npChips) do
		local show = NPm:Part(ut, b.key)
		b.led:SetVertexColor(unpack(show and C.led or C.ledOff))
		local on = b.key == sel
		b:SetColor(on and SEL or nil)
		for _, l in ipairs(b.huiBorder or {}) do l:SetVertexColor(unpack(on and C.accent or HB.edge)) end
		b.text:SetTextColor(unpack(on and C.accent or (show and C.text or C.dim)))
	end
	for _, b in ipairs(self.npStateChips or {}) do
		local on = self.npState[b.key]
		b:SetColor(on and SEL or nil)
		if not on then b.text:SetTextColor(unpack(C.text)) end
	end
	for _, b in ipairs(self.npCopy or {}) do
		b:SetAlpha(b.ut == ut and 0.35 or 1)
	end
	local pf = self.npPreview
	if pf then
		NPm:PaintPreview(pf, ut, self.npState)
		for key, hb in pairs(self.npHits) do hb:SetShown(pf.P[key]:IsShown()) end
		local part = pf.P[sel]
		local box = self.npSelBox
		box:ClearAllPoints()
		box:SetPoint("TOPLEFT", part, "TOPLEFT", -3, 3)
		box:SetPoint("BOTTOMRIGHT", part, "BOTTOMRIGHT", 3, -3)
		box.label:SetText(NPm.PART_LABEL[sel])
		box:SetShown(part:IsShown())
	end
	self.npSelTitle:SetText(NPm.PART_LABEL[sel] .. "  ·  " .. NPm.UTYPE_LABEL[ut])
	self.npSelDesc:SetText(NPm.PART_DESC[sel] or "")
	local opts = NPm.PART_OPTS[sel] or {}
	for i, o in ipairs(self.npOpts or {}) do
		local def = opts[i]
		o.label:SetText(def and def[2] or "")
		o.label:SetShown(def and true or false)
		if o.row.SetShown then o.row:SetShown(def and true or false) end
		if o.row.buttons then for _, b in ipairs(o.row.buttons) do b:SetShown(def and true or false) end end
	end
	for _, r in ipairs(self.plateRows or {}) do r:Refresh() end
	for _, sl in ipairs(self.plateSliders or {}) do sl:Refresh() end
end

function CF:RefreshPlates()
	for _, r in ipairs(self.plateRows or {}) do r:Refresh() end
	for _, sl in ipairs(self.plateSliders or {}) do sl:Refresh() end
	self:RefreshDesigner()
end

---------------------------------------------------------------------------
-- MYTHIC+: MK-1 temporizador de Mítica+ (solo Retail). Opciones en
-- db.mythic (ver Mythic.lua MK.DEFAULTS); la escala es la del modo MOVE.
---------------------------------------------------------------------------
function CF:BuildMythic(p)
	local MK = HUI.modules.Mythic
	if not MK then return end
	HUI.db.mythic = HUI.db.mythic or {}
	local db = HUI.db.mythic
	local y = 0
	self.mkCtrls = {}
	local function Apply() MK:Refresh() end
	local function Add(c) self.mkCtrls[#self.mkCtrls + 1] = c return c end
	local function SliderRow(label, minV, maxV, step, get, set, fmt)
		local l = Label(p, label)
		l:SetPoint("TOPLEFT", 0, y - 4)
		Add(Slider(p, 300, minV, maxV, step, get, set, fmt)):SetPoint("TOPLEFT", 150, y)
		y = y - 28
	end
	local function Row(label, key, items, w)
		local l = Label(p, label)
		l:SetPoint("TOPLEFT", 0, y - 4)
		Add(Choice(p, items or { { true, L["SÍ"] }, { false, "NO" } }, w or 70,
			function() return MK:Cfg(key) end,
			function(v) db[key] = v Apply() end)):SetPoint("TOPLEFT", p, "TOPLEFT", 150, y)
		y = y - 26
	end
	local function Note(text)
		local n = Label(p, text, 8)
		n:SetPoint("TOPLEFT", 0, y)
		n:SetWidth(CW)
		n:SetJustifyH("LEFT")
		n:SetWordWrap(true)
		y = y - 26
	end

	Section(p, L["TAMAÑO"], y) y = y - 22
	SliderRow(L["ESCALA"], 0.5, 2, 0.05,
		function() return HUI.layout and HUI.layout.scales.mythic or 1 end,
		function(v)
			if InCombatLockdown() or not (HUI.layout and MK.panel) then return end
			HUI.layout.scales.mythic = v
			HUI:ApplyLayout(MK.panel)
		end, "%.2f")
	SliderRow(L["ANCHO"], MK.W_MIN, MK.W_MAX, 2,
		function() return MK:Cfg("width") end, function(v) db.width = v Apply() end, "%d")
	SliderRow(L["LETRA"], MK.F_MIN, MK.F_MAX, 0.05,
		function() return MK:Cfg("font") end, function(v) db.font = v Apply() end, "%.2f")

	Section(p, L["TIEMPO"], y) y = y - 22
	Row(L["RELOJ"], "timer", { { "UP", L["TRANSCURRIDO"] }, { "DOWN", L["LO QUE QUEDA"] } }, 110)
	Row(L["COFRES +3 / +2 / +1"], "chests")
	Row(L["LOS COFRES MUESTRAN"], "chestMode", { { "LEFT", L["LO QUE QUEDA"] }, { "AT", L["MINUTO LÍMITE"] } }, 110)
	Note(L["LO QUE QUEDA = tiempo hasta perder cada cofre. MINUTO LÍMITE = en qué minuto se pierde (+3 = 60% del tiempo, +2 = 80%)."])

	Section(p, L["ENEMIGOS"], y) y = y - 22
	Row(L["BARRA DE ENEMIGOS"], "forces")
	Row(L["FORMATO"], "forcesMode",
		{ { "PCT", "%" }, { "COUNT", L["CUENTA"] }, { "BOTH", L["AMBOS"] }, { "NEED", L["LO QUE FALTA"] } }, 80)

	Section(p, L["JEFES Y PIE"], y) y = y - 22
	Row(L["JEFES"], "bosses")
	Row(L["MINUTO DE CADA JEFE"], "bossTimes")
	Row(L["MUERTES Y PENALIZACIÓN"], "deaths")
	Row(L["AFIJOS"], "affixes")
	Row(L["OCULTAR OBJETIVOS DE BLIZZARD"], "hideBlizz")
	Note(L["En una llave solo queda MK-1: el seguimiento de objetivos de Blizzard (nivel, reloj, jefes y enemigos repetidos) se oculta y vuelve al salir de la mazmorra."])

	local prev
	prev = Button(p, L["VISTA PREVIA"], 130, 20, function()
		MK:SetPreview(not MK.preview)
		CF:RefreshMythic()
	end)
	prev:SetPoint("TOPLEFT", 0, y - 6)
	self.mkPreview = prev
	local reset = Button(p, L["RESTABLECER"], 130, 20, function()
		for key in pairs(MK.DEFAULTS) do db[key] = nil end
		if HUI.layout and not InCombatLockdown() and MK.panel then
			HUI.layout.scales.mythic = nil
			HUI:ApplyLayout(MK.panel)
		end
		Apply()
		CF:RefreshMythic()
	end)
	reset:SetPoint("TOPLEFT", 140, y - 6)
	y = y - 34
	Note(L["Fuera de una llave MK-1 está oculto: VISTA PREVIA lo muestra con datos de ejemplo mientras lo ajustas. Para moverlo: modo MOVE."])
end

function CF:RefreshMythic()
	for _, c in ipairs(self.mkCtrls or {}) do c:Refresh() end
	local MK = HUI.modules.Mythic
	if self.mkPreview and MK then
		self.mkPreview:SetColor(MK.preview and SEL or nil)
		self.mkPreview.text:SetText(MK.preview and L["QUITAR VISTA PREVIA"] or L["VISTA PREVIA"])
	end
end

---------------------------------------------------------------------------
-- UPGRADES: Mejoras en la subasta (solo Forever). Ajustes en db.upgrades y
-- pesos propios por clase y árbol en char.upWeights.
---------------------------------------------------------------------------
local PSEUDO_STATS = { DPS_MELEE = L["DPS del arma"], DPS_RANGED = L["DPS a distancia"] }

local function ApplyUpgrades(UP)
	UP:Invalidate()
	local ui = UP.UI
	if ui and ui.Refresh then ui.Refresh() end
	if ui and ui.PaintBrowse then ui.PaintBrowse() end
end

local function WeightsKey(st) return st.class .. ":" .. (st.tree or 0) end

function CF:BuildUpgrades(p)
	local UP = HUI.modules.Upgrades
	if not UP then return end
	HUI.db.upgrades = HUI.db.upgrades or {}
	local y = 0
	self.upCtrls, self.upRows = {}, {}
	local function Apply() ApplyUpgrades(UP) end
	local function Add(c) self.upCtrls[#self.upCtrls + 1] = c return c end
	local function SliderRow(label, minV, maxV, step, key, fmt)
		local l = Label(p, label)
		l:SetPoint("TOPLEFT", 0, y - 4)
		Add(Slider(p, 300, minV, maxV, step, function() return UP:Cfg(key) end,
			function(v)
				if v == UP:Cfg(key) then return end
				HUI.db.upgrades[key] = v
				Apply()
			end, fmt)):SetPoint("TOPLEFT", 220, y)
		y = y - 28
	end
	local function Row(label, key)
		local l = Label(p, label)
		l:SetPoint("TOPLEFT", 0, y - 4)
		Add(Choice(p, { { true, L["SÍ"] }, { false, "NO" } }, 70,
			function() return UP:Cfg(key) end,
			function(v) HUI.db.upgrades[key] = v Apply() end)):SetPoint("TOPLEFT", p, "TOPLEFT", 220, y)
		y = y - 26
	end
	local function Note(text)
		local n = Label(p, text, 8)
		n:SetPoint("TOPLEFT", 0, y)
		n:SetWidth(CW)
		n:SetJustifyH("LEFT")
		n:SetWordWrap(true)
		y = y - 26
		return n
	end

	Section(p, L["CUÁNTO VALE CADA ESTADÍSTICA"], y) y = y - 22
	self.upSpec = Note("")
	-- la página se arma una vez: hay sitio para el árbol con más estadísticas
	local class = UP:State().class
	local room = 0
	for tree = 0, 3 do
		room = math.max(room, #UP:WeightKeys({ class = class, tree = tree > 0 and tree or nil }))
	end
	for i = 1, room do
		local row = {}
		row.label = Label(p, "")
		row.label:SetPoint("TOPLEFT", 0, y - 4)
		row.slider = Slider(p, 300, 0, 3, 0.1,
			function() return row.key and UP:State().weights[row.key] or 0 end,
			function(v)
				local st = UP:State()
				if not row.key or v == (st.weights[row.key] or 0) then return end
				HUI.char.upWeights = HUI.char.upWeights or {}
				local id = WeightsKey(st)
				HUI.char.upWeights[id] = HUI.char.upWeights[id] or {}
				HUI.char.upWeights[id][row.key] = v
				Apply()
			end, "%.2f") -- dos decimales: la armadura pesa 0,01 y 0,05
		row.slider.keepStep = true
		row.slider:SetPoint("TOPLEFT", 220, y)
		self.upRows[i] = row
		y = y - 28
	end
	local reset = Button(p, L["Valores de Ensō"], 150, 20, function()
		if HUI.char.upWeights then HUI.char.upWeights[WeightsKey(UP:State())] = nil end
		Apply()
		CF:RefreshUpgrades()
	end)
	reset:SetPoint("TOPLEFT", 0, y - 6)
	y = y - 34

	Section(p, L["PARA NO QUEDAR EN LA RUINA"], y) y = y - 22
	SliderRow(L["Entrenamiento: próximos niveles"], 0, 5, 1, "trainLevels", "%d")
	Row(L["Ahorro para la montura"], "mount")
	SliderRow(L["Oro para la montura"], 0, 200, 5, "mountGold", "%d")
	Note(L["Precios leídos de tu entrenador la última vez que lo abriste."])

	Section(p, L["LISTA"], y) y = y - 22
	SliderRow(L["Mejora mínima"], 0, 5, 0.5, "minGain", "%s%%")
	Row(L["Línea en el tooltip"], "tooltip")
	Row(L["Columna en la búsqueda de la subasta"], "column")
	Row(L["Abrir sola al llegar a la subasta"], "autoOpen")
	Row(L["Escanear al abrir la subasta"], "scanOnOpen")
	Row(L["Aviso al abrir la subasta"], "warn")
	Row(L["Incluir lo de los próximos 2 niveles"], "nextLevels")

	self:RefreshUpgrades()
end

function CF:RefreshUpgrades()
	local UP = HUI.modules.Upgrades
	if not (UP and self.upRows) then return end
	local st = UP:State()
	local class = UnitClass("player")
	local tree = UP.TreeName(st.tree)
	self.upSpec:SetText(tree and (class .. " · " .. tree) or class)
	local keys = UP:WeightKeys(st)
	for i, row in ipairs(self.upRows) do
		local key = keys[i]
		row.key = key
		row.label:SetShown(key ~= nil)
		row.slider:SetShown(key ~= nil)
		if key then
			row.label:SetText(PSEUDO_STATS[key] or _G[key] or key)
			row.slider:Refresh()
		end
	end
	for _, c in ipairs(self.upCtrls) do c:Refresh() end
end

---------------------------------------------------------------------------
-- OBJECTIVES: OT-1 (letra, títulos, fondo, borde, cabecera) · db.objectives
---------------------------------------------------------------------------
function CF:BuildObjectives(p)
	local OB = HUI.modules.Objectives
	if not OB then return end
	HUI.db.objectives = HUI.db.objectives or {}
	local db = HUI.db.objectives
	local y = 0
	self.obCtrls = {}
	local function Apply() OB:Refresh() end
	local function Add(c) self.obCtrls[#self.obCtrls + 1] = c return c end
	local function SliderRow(label, minV, maxV, step, get, set, fmt)
		local l = Label(p, label)
		l:SetPoint("TOPLEFT", 0, y - 4)
		Add(Slider(p, 300, minV, maxV, step, get, set, fmt)):SetPoint("TOPLEFT", 150, y)
		y = y - 28
	end
	local function Row(label, key)
		local l = Label(p, label)
		l:SetPoint("TOPLEFT", 0, y - 4)
		Add(Choice(p, { { true, L["SÍ"] }, { false, "NO" } }, 70,
			function() return OB:Cfg(key) end,
			function(v) db[key] = v Apply() end)):SetPoint("TOPLEFT", p, "TOPLEFT", 150, y)
		y = y - 26
	end
	local function Note(text)
		local n = Label(p, text, 8)
		n:SetPoint("TOPLEFT", 0, y)
		n:SetWidth(CW)
		n:SetJustifyH("LEFT")
		n:SetWordWrap(true)
		y = y - 26
	end

	Section(p, L["LETRA"], y) y = y - 22
	SliderRow(L["OBJETIVOS"], OB.F_MIN, OB.F_MAX, 0.05,
		function() return OB:Cfg("font") end, function(v) db.font = v Apply() end, "%.2f")
	SliderRow(L["TÍTULOS"], OB.F_MIN, OB.F_MAX, 0.05,
		function() return OB:Cfg("titleFont") end, function(v) db.titleFont = v Apply() end, "%.2f")
	Note(L["Multiplica el tamaño de texto del Edit Mode. Las líneas se reacomodan cuando el seguimiento se actualiza (al avanzar una misión) o con /reload."])

	Section(p, L["PANEL"], y) y = y - 22
	SliderRow(L["OPACIDAD FONDO"], 0, 100, 5,
		function() return math.floor(OB:Cfg("bg") * 100 + 0.5) end,
		function(v) db.bg = v / 100 Apply() end, "%d")
	Row(L["BORDE"], "border")
	Row(L["CABECERA OT-1"], "header")
	Note(L["CABECERA OT-1 = el LED, «OT-1 OBJECTIVES» y el contador de misiones. El botón de plegar se queda."])

	local reset = Button(p, L["RESTABLECER"], 130, 20, function()
		for key in pairs(OB.DEFAULTS) do db[key] = nil end
		Apply()
		CF:RefreshObjectives()
	end)
	reset:SetPoint("TOPLEFT", 0, y - 6)
	y = y - 34
	if not OB.panel then
		Note(L["OT-1 no está activo (módulo desactivado o este cliente no tiene el seguimiento de misiones)."])
	end
end

function CF:RefreshObjectives()
	for _, c in ipairs(self.obCtrls or {}) do c:Refresh() end
end

---------------------------------------------------------------------------
-- BAGS: tamaño y escala propios de BG-1 (bolsa propia), aparte de la UI
---------------------------------------------------------------------------
function CF:BuildBags(p)
	HUI.db.inventory = HUI.db.inventory or {}
	local inv = HUI.db.inventory
	local y = 0
	self.bagSliders = {}
	local function Apply(fn)
		local m = HUI.modules.Inventory
		if m and m[fn] then m[fn](m) end
	end
	local function SliderRow(label, minV, maxV, step, key, default, fmt, fn)
		local l = Label(p, label)
		l:SetPoint("TOPLEFT", 0, y - 4)
		local sl = Slider(p, 300, minV, maxV, step,
			function() return inv[key] or default end,
			function(v) inv[key] = v Apply(fn) end, fmt)
		sl:SetPoint("TOPLEFT", 150, y)
		self.bagSliders[#self.bagSliders + 1] = sl
		y = y - 28
	end
	Section(p, L["BG-1 BOLSA PROPIA"], y) y = y - 22
	SliderRow(L["ESCALA"], 0.5, 1.6, 0.05, "scale", 1, "%.2f", "ApplyScale")
	SliderRow(L["TAMAÑO CASILLA"], 24, 52, 1, "slot", 36, "%d", "Relayout")
	SliderRow(L["COLUMNAS"], 6, 24, 1, "cols", 12, "%d", "Relayout")
	SliderRow(L["ESPACIO"], 0, 10, 1, "gap", 4, "%d", "Relayout")
	SliderRow(L["LETRA"], 0.6, 1.8, 0.05, "font", 1, "%.2f", "Relayout")
	local n = Label(p, L["ESCALA se suma a la escala de Enso (GENERAL). Casilla, columnas y espacio cambian el porte de la ventana. Fuera de combate."], 8)
	n:SetPoint("TOPLEFT", 0, y)
	n:SetWidth(CW)
	n:SetJustifyH("LEFT")
	y = y - 30
	local open = Button(p, L["ABRIR BOLSAS"], 130, 20, function() if ToggleAllBags then ToggleAllBags() end end)
	open:SetPoint("TOPLEFT", 0, y)
	local reset = Button(p, L["RESTABLECER"], 130, 20, function()
		inv.scale, inv.slot, inv.cols, inv.gap, inv.font = nil, nil, nil, nil, nil
		Apply("ApplyScale")
		Apply("Relayout")
		CF:RefreshBags()
	end)
	reset:SetPoint("TOPLEFT", 140, y)
end

function CF:RefreshBags()
	for _, sl in ipairs(self.bagSliders or {}) do sl:Refresh() end
end

---------------------------------------------------------------------------
-- BARS (barras de acción)
---------------------------------------------------------------------------
local BAR_LIST = {
	{ "stance", L["STANCE (POSTURAS)"], nil }, { "pet", L["PT-1 (MASCOTA)"], nil },
}

local function ApplyBars()
	local ab = HUI.modules.ActionBars
	if InCombatLockdown() then
		if ab then ab.pending = true end
		return HUI:Print(L["Se aplicará al salir de combate."])
	end
	-- Barra EX dentro de CX-1: su número de botones cambia el alto del panel
	local cx = HUI.modules.Console
	if cx and cx.IsExtra and cx:IsExtra(CF.selBar) and cx.ApplyLayout then return cx:ApplyLayout() end
	if ab and ab.Layout and ab.placed then ab:Layout() end
end

function CF:BuildBars(p)
	local ab = HUI.modules.ActionBars
	self.selBar = self.selBar or "bar4"
	local function cfg() return ab and ab.FreeCfg and ab:FreeCfg(CF.selBar) or {} end
	local ctrls = {}
	local y = 0

	-- MINIMAL (2026-12-22): sin CX-1 (siempre SIN CX-1, APPS en el minimapa):
	-- lo de los diseños de CX-1 no se enseña
	local cxP, y0 = p, y
	if HUI.noConsole then
		cxP = CreateFrame("Frame", nil, p)
		cxP:Hide()
	end
	-- Diseño de CX-1: clásico o con el minimapa dentro (en vivo, fuera de combate)
	Section(cxP, L["DISEÑO DE CX-1"], y) y = y - 22
	HUI.db.console = HUI.db.console or {}
	self.cxLayout = Choice(cxP, { { "CLASSIC", L["CLÁSICO"] }, { "A", L["A · COMPACTA"] }, { "B", L["B · GRANDE"] }, { "WINGS", L["ALAS"] }, { "NONE", L["SIN CX-1"] } }, 80,
		function() return HUI:ConsoleLayout() end,
		function(v)
			if v == HUI:ConsoleLayout() then return end
			-- (las filas 3.ª solo con A y B: repintar al terminar el cambio)
			C_Timer.After(0.3, function() CF:RefreshBars() end)
			-- Reordena según AL CAMBIAR DE DISEÑO (Arrange.lua)
			if HUI.SwitchConsoleLayout then return HUI:SwitchConsoleLayout(v) end
			HUI.db.console.layout = (v ~= "CLASSIC") and v or nil
			local cx = HUI.modules.Console
			if cx and cx.ApplyLayout then cx:ApplyLayout() end
		end)
	self.cxLayout:SetPoint("TOPLEFT", p, "TOPLEFT", 0, y)
	local ln = Label(cxP, L["A y B: BANK A · MAIN a la izquierda y BANK B a la derecha, en 2 filas de 6, con el minimapa al centro (NV-1 y su APPS pasan a CX-1). B: ranuras más grandes y teclas pegadas a los bancos. ALAS: CX-1 fina con solo las teclas; las barras 1 y 2 van a sus paneles y el minimapa a su sitio."], 8)
	ln:SetPoint("TOPLEFT", 0, y - 28)
	ln:SetWidth(CW)
	ln:SetJustifyH("LEFT")
	y = y - 50
	-- A / B: solo APPS junto al minimapa (lo demás está en el micromenú de IP-1)
	local kl = Label(cxP, L["TECLAS DE CX-1 (A / B)"])
	kl:SetPoint("TOPLEFT", 0, y)
	local keys = Choice(cxP, { { "APPS", L["SOLO APPS"] }, { "ALL", L["TODAS"] } }, 96,
		function() return (HUI.db.console.keys == "ALL") and "ALL" or "APPS" end,
		function(v)
			if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
			HUI.db.console.keys = (v == "ALL") and "ALL" or nil
			local cx = HUI.modules.Console
			if cx and cx.ApplyLayout then cx:ApplyLayout() end
		end)
	keys:SetPoint("TOPLEFT", p, "TOPLEFT", 0, y - 14)
	y = y - 46
	-- Filas extra (A / B): una barra EX bajo cada banco
	local extras = { { "NONE", L["NINGUNA"] } }
	for n = 3, 8 do extras[#extras + 1] = { "bar" .. n, "EX-" .. (n - 2) } end
	self.cxExtras = {}
	-- (3.ª fila: solo existe en los diseños A y B; en CLÁSICO se oculta)
	self.cxRowAB = {}
	for _, def in ipairs({ { "extraA", L["3.ª FILA BANK A"], "extraB" }, { "extraB", L["3.ª FILA BANK B"], "extraA" } }) do
		local key, other = def[1], def[3]
		local xl = Label(cxP, def[2])
		xl:SetPoint("TOPLEFT", 0, y - 4)
		local c = Choice(cxP, extras, 62,
			function()
				local cx = HUI.modules.Console
				if cx and cx.ExtraBars then cx:ExtraBars() end -- pasa el ajuste antiguo
				return HUI.db.console[key] or "NONE"
			end,
			function(v)
				local db = HUI.db.console
				db[key] = (v ~= "NONE") and v or nil
				if db[key] and db[other] == db[key] then db[other] = nil end -- una barra, un sitio
				local cx = HUI.modules.Console
				if cx and cx.ApplyLayout then cx:ApplyLayout() end
				CF:RefreshBars()
			end)
		c:SetPoint("TOPLEFT", p, "TOPLEFT", 130, y)
		self.cxExtras[#self.cxExtras + 1] = c
		self.cxRowAB[#self.cxRowAB + 1] = xl
		self.cxRowAB[#self.cxRowAB + 1] = c
		y = y - 26
	end
	local xn = Label(cxP, L["Solo con A y B: los botones de esa barra EX pasan a CX-1 bajo el banco (6 por fila; con más de 6, dos filas) y su panel suelto se oculta. Tamaño y espacio: los del banco. Cuántos: BOTONES de esa barra."], 8)
	xn:SetPoint("TOPLEFT", 0, y - 2)
	xn:SetWidth(CW)
	xn:SetJustifyH("LEFT")
	self.cxRowAB[#self.cxRowAB + 1] = xn
	y = y - 32

	-- Qué pasa con el resto de paneles al cambiar de diseño + Edit Mode
	Section(cxP, L["AL CAMBIAR DE DISEÑO"], y) y = y - 22
	local function CXRow(label, items, w, get, set)
		local l = Label(cxP, label)
		l:SetPoint("TOPLEFT", 0, y - 4)
		local c = Choice(cxP, items, w, get, function(v) set(v) CF:RefreshBars() end)
		c:SetPoint("TOPLEFT", p, "TOPLEFT", 170, y)
		self.cxExtras[#self.cxExtras + 1] = c
		y = y - 26
		return c
	end
	CXRow(L["PANELES"], { { "REORDER", L["REORDENAR"] }, { "SHIFT", L["SOLO SUBIR"] }, { "NONE", L["NO TOCAR"] } }, 96,
		function() return HUI.db.console.onSwitch or "REORDER" end,
		function(v) HUI.db.console.onSwitch = (v ~= "REORDER") and v or nil end)
	local items = {}
	for _, d in ipairs(HUI.ARRANGE_PRESETS or {}) do items[#items + 1] = { d.id, L[d.label] } end
	CXRow(L["DISTRIBUCIÓN"], items, 96,
		function() return HUI.db.arrangePreset or "CENTER" end,
		function(v) HUI.db.arrangePreset = v end)
	CXRow(L["MEMORIA POR DISEÑO"], { { true, L["SÍ"] }, { false, "NO" } }, 70,
		function() return HUI.db.console.memory ~= false end,
		function(v) if v == false then HUI.db.console.memory = false else HUI.db.console.memory = nil end end)
	local forget = Button(cxP, L["OLVIDAR LA DE ESTE DISEÑO"], 170, 20, function()
		if HUI.ForgetConsoleMemory then HUI:ForgetConsoleMemory() end
	end)
	forget:SetPoint("TOPLEFT", p, "TOPLEFT", 170 + 46 + 16, y + 26)
	local mn = Label(cxP, L["REORDENAR: cada diseño recuerda sus posiciones (en el perfil de diseño activo); la primera vez aplica la DISTRIBUCIÓN. SOLO SUBIR: tus posiciones, y lo que está encima de CX-1 sube o baja lo que cambió su alto. Ctrl+Z deshace."], 8)
	mn:SetPoint("TOPLEFT", 0, y - 2)
	mn:SetWidth(CW)
	mn:SetJustifyH("LEFT")
	y = y - 34
	if HUI.noConsole then
		cxP, y = p, y0
		-- Tamaño del minimapa (va en su soporte NV-1 · MINIMAPA; MOVE lo mueve)
		Section(p, L["MINIMAPA"], y) y = y - 22
		local ml = Label(p, L["TAMAÑO"])
		ml:SetPoint("TOPLEFT", 0, y - 4)
		self.mapSize = Slider(p, 300, 120, 400, 4,
			function() return tonumber(HUI.db.console.mapSize) or 156 end,
			function(v)
				if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
				HUI.db.console.mapSize = math.floor(v + 0.5)
				local cx = HUI.modules.Console
				if cx and cx.ApplyLayout then cx:ApplyLayout() end
			end, "%d")
		self.mapSize:SetPoint("TOPLEFT", 190, y)
		y = y - 32
		Section(p, L["IP-1 · EDIT MODE"], y) y = y - 22
	end
	CXRow(L["IP-1 (DATOS)"], { { "BOTTOM", L["ABAJO · TODO EL ANCHO"] }, { "TOP", L["ARRIBA"] } }, 150,
		function() local d = HUI.modules.DataBar return (d and not d:IsDocked()) and "TOP" or "BOTTOM" end,
		function(v)
			local d = HUI.modules.DataBar
			if not d or InCombatLockdown() then return end
			if (v == "TOP") == (not d:IsDocked()) then return end
			d:SetDock(v)
			-- Cambia el borde inferior libre: se vuelve a distribuir (Ctrl+Z deshace)
			if HUI.Arrange then HUI:Arrange(HUI.db.arrangePreset or "CENTER") end
		end)
	CXRow(L["EDIT MODE DE BLIZZARD"], { { "HUI", L["LAYOUT ENSO"] }, { "OFF", L["NO TOCAR"] } }, 130,
		function() return HUI.db.console.editMode == "OFF" and "OFF" or "HUI" end,
		function(v)
			HUI.db.console.editMode = (v == "OFF") and "OFF" or nil
			if v ~= "OFF" and HUI.SyncEditModeLayout then HUI:SyncEditModeLayout(true) end
		end)
	local upd = Button(p, L["ACTUALIZAR AHORA"], 130, 20, function()
		HUI.db.console.editMode = nil
		if HUI.SyncEditModeLayout then HUI:SyncEditModeLayout(true) end
		CF:RefreshBars()
	end)
	upd:SetPoint("TOPLEFT", p, "TOPLEFT", 170, y - 2)
	local back = Button(p, L["VOLVER A MI LAYOUT"], 140, 20, function()
		if HUI.RestoreEditModeLayout then HUI:RestoreEditModeLayout() end
		CF:RefreshBars()
	end)
	back:SetPoint("LEFT", upd, "RIGHT", 8, 0)
	y = y - 26
	local en = Label(p, L["Crea un diseño de cuenta «Enso» en el Edit Mode, lo activa y coloca el Cooldown Manager, la barra de encuentro, el talking head y el asiento de vehículo según los paneles (barras 1-8 a 12 iconos). Lo que muevas a mano en el Edit Mode ya no se toca. VOLVER A MI LAYOUT reactiva el que tenías."], 8)
	en:SetPoint("TOPLEFT", 0, y - 2)
	en:SetWidth(CW)
	en:SetJustifyH("LEFT")
	y = y - 42

	Section(p, L["BARRAS DE ACCIÓN (1 A 8)"], y) y = y - 18
	local note = Label(p, L["Barras 1 y 2 = AB-1 y AB-2 (en CX-1 o en panel propio). Barras 3 a 8 = barras extra EX-1 … EX-6. Elige una y ajústala; se aplica al momento (fuera de combate). Muévelas con /enso unlock."], 8)
	note:SetPoint("TOPLEFT", 0, y)
	note:SetWidth(CW)
	note:SetJustifyH("LEFT")
	y = y - 22
	local bars = {}
	for n = 1, 8 do bars[#bars + 1] = { "bar" .. n, n <= 2 and (L["BARRA "] .. n) or ("EX-" .. (n - 2)) } end
	local sel = Choice(p, bars, 72, function() return CF.selBar end,
		function(v) CF.selBar = v CF:RefreshBars() end)
	sel:SetPoint("TOPLEFT", p, "TOPLEFT", 0, y)
	ctrls[#ctrls + 1] = sel
	y = y - 32

	local function Row(label, items, w, key)
		local l = Label(p, label)
		l:SetPoint("TOPLEFT", 0, y - 4)
		local c = Choice(p, items, w, function() return cfg()[key] end,
			function(v) cfg()[key] = v ApplyBars() end)
		c:SetPoint("TOPLEFT", p, "TOPLEFT", 170, y)
		ctrls[#ctrls + 1] = c
		y = y - 26
	end
	-- Barras 1 y 2 dentro de CX-1: TAMAÑO DE BOTÓN y ESPACIO son los de su
	-- banco en CX-1 (cxSize / cxGap: el panel se reajusta)
	-- (con CX-1 fina —ALAS / MINIMAL— las barras 1 y 2 siempre van en su
	-- panel: el tamaño es el del panel, no el del banco de CX-1)
	local function InConsole()
		if HUI.ConsoleThin and HUI:ConsoleThin() then return false end
		return (CF.selBar == "bar1" or CF.selBar == "bar2") and cfg().where ~= "PANEL"
	end
	local CX_KEY = { size = "cxSize", gap = "cxGap" }
	local function Num(label, minV, maxV, key)
		local l = Label(p, label)
		l:SetPoint("TOPLEFT", 0, y - 4)
		local sl = Slider(p, 240, minV, maxV, 1,
			function()
				if InConsole() and CX_KEY[key] then
					local cx = HUI.modules.Console
					local v = cfg()[CX_KEY[key]]
					if v == nil and cx and cx.BankSize then
						local sz, g = cx:BankSize(CF.selBar == "bar2" and 1 or 2)
						v = key == "size" and sz or g
					end
					return v
				end
				return cfg()[key]
			end,
			function(v)
				if InConsole() and CX_KEY[key] then
					cfg()[CX_KEY[key]] = v
					local cx = HUI.modules.Console
					if cx and cx.ApplyLayout then cx:ApplyLayout() end
					return
				end
				cfg()[key] = v
				ApplyBars()
			end, "%d")
		sl:SetPoint("TOPLEFT", 170, y)
		ctrls[#ctrls + 1] = sl
		y = y - 28
	end
	local YES, NO = { true, L["SÍ"] }, { false, "NO" }

	-- Solo barras 1 y 2: dentro de CX-1 o en su propio panel
	local whereL = Label(p, L["UBICACIÓN"])
	whereL:SetPoint("TOPLEFT", 0, y - 4)
	local where = Choice(p, { { "CONSOLE", L["EN CX-1"] }, { "PANEL", L["PANEL PROPIO"] } }, 96,
		function() return cfg().where end,
		function(v) cfg().where = v ApplyBars() CF:RefreshBars() end)
	where:SetPoint("TOPLEFT", p, "TOPLEFT", 170, y)
	local whereN = Label(p, L["En CX-1 cuentan MOSTRAR, BOTONES, TAMAÑO DE BOTÓN, ESPACIO, TECLA y NOMBRE DE MACRO."], 8)
	whereN:SetPoint("TOPLEFT", 170, y - 24)
	self.whereRow = { label = whereL, choice = where, note = whereN }
	ctrls[#ctrls + 1] = where
	y = y - 40

	Section(p, L["VISIBILIDAD"], y) y = y - 22
	Row(L["MOSTRAR"], { { true, "VISIBLE" }, { false, L["OCULTA"] } }, 70, "shown")
	Row(L["CUÁNDO"], { { "ALWAYS", L["SIEMPRE"] }, { "COMBAT", L["EN COMBATE"] }, { "NOCOMBAT", L["FUERA DE COMBATE"] } }, 112, "vis")
	Row(L["OCULTAR SI ESTÁ VACÍA"], { YES, NO }, 70, "hideEmpty")
	Row(L["APARECER CON EL RATÓN"], { YES, NO }, 70, "mouseover")

	Section(p, L["DISPOSICIÓN"], y) y = y - 22
	Num(L["BOTONES"], 1, 12, "buttons")
	Num(L["LÍNEAS"], 1, 12, "lines")
	Row(L["ORIENTACIÓN"], { { "H", L["HORIZONTAL"] }, { "V", L["VERTICAL"] } }, 96, "orient")
	Row(L["INVERTIR ORDEN"], { YES, NO }, 70, "reverse")
	Num(L["TAMAÑO DE BOTÓN"], 20, 56, "size")
	Num(L["ESPACIO"], 0, 12, "gap")
	local ln = Label(p, L["LÍNEAS = filas en horizontal, columnas en vertical."], 8)
	ln:SetPoint("TOPLEFT", 170, y + 4)
	y = y - 14

	Section(p, L["ASPECTO"], y) y = y - 22
	Row(L["CABECERA"], { YES, NO }, 70, "header")
	Row(L["FONDO Y MARCO"], { YES, NO }, 70, "bg")
	Row(L["TECLA"], { YES, NO }, 70, "keybind")
	Row(L["NOMBRE DE MACRO"], { YES, NO }, 70, "macro")

	-- Barras fijas: consola, posturas, mascota
	Section(p, L["CONSOLA, POSTURAS Y MASCOTA"], y) y = y - 20
	self.barRows = {}
	for i, b in ipairs(BAR_LIST) do
		local key, label, maxCount = b[1], b[2], b[3]
		local l = Label(p, label, 9, C.text)
		l:SetPoint("TOPLEFT", 0, y - 4)
		local function bcfg()
			local db = HUI.db.actionbars
			db.bars = db.bars or {}
			db.bars[key] = db.bars[key] or {}
			return db.bars[key]
		end
		local show = Choice(p, { { true, "VISIBLE" }, { false, L["OCULTA"] } }, 70,
			function() return bcfg().shown ~= false end,
			function(v) bcfg().shown = v ApplyBars() end)
		show:SetPoint("TOPLEFT", p, "TOPLEFT", 200, y)
		local row = { show = show }
		if maxCount then
			row.count = Slider(p, 150, 1, maxCount, 1,
				function() return bcfg().count or maxCount end,
				function(v) bcfg().count = v ApplyBars() end, "%d")
			row.count:SetPoint("TOPLEFT", 352, y)
		end
		self.barRows[i] = row
		y = y - 32
	end
	self.freeCtrls = ctrls

	-- RS-1 (solo Forever): resalte de Revenge, Overpower, Execute...
	if HUI.IS_FOREVER then
		y = y - 8
		Section(p, L["RS-1 RESALTE DE HABILIDADES"], y) y = y - 22
		self.rsChoice = Choice(p, { { true, L["RESALTAR"] }, { false, L["NO RESALTAR"] } }, 110,
			function() return not (HUI.db.reactive and HUI.db.reactive.enabled == false) end,
			function(v)
				local rs = HUI.modules.Reactive
				if rs and rs.SetLive then rs:SetLive(v)
				else HUI.db.reactive = HUI.db.reactive or {} HUI.db.reactive.enabled = v end
			end)
		self.rsChoice:SetPoint("TOPLEFT", 0, y)
		y = y - 28
		local n = Label(p, L["Se resaltan en las barras las habilidades que se quedan en gris hasta que pasa algo (Revenge, Overpower, Execute, Victory Rush, Riposte, Mongoose Bite, Hammer of Wrath...) mientras se pueden usar. Además busca solas en tu libro las que dicen «Only usable after...». Los procs de bufos (Clearcasting, Nightfall) no cambian el gris y no se ven aquí."], 8)
		n:SetPoint("TOPLEFT", 0, y)
		n:SetWidth(CW)
		n:SetJustifyH("LEFT")
		y = y - math.max(54, math.ceil(n:GetStringHeight() or 0) + 12)
		y = self:BuildReactiveList(p, y)
		-- CL-1 panel de clase (Stance.lua)
		y = y - 34
		Section(p, L["CL-1 PANEL DE CLASE"], y) y = y - 22
		self.clChoice = Choice(p, { { true, L["MOSTRAR"] }, { false, L["OCULTAR"] } }, 110,
			function() return not (HUI.db.classpanel and HUI.db.classpanel.enabled == false) end,
			function(v)
				local cl = HUI.modules.ClassPanel
				if cl and cl.SetLive then cl:SetLive(v)
				else HUI.db.classpanel = HUI.db.classpanel or {} HUI.db.classpanel.enabled = v end
			end)
		self.clChoice:SetPoint("TOPLEFT", 0, y)
		local cd = Button(p, L["DISEÑADOR (CLASS PANEL)"], 200, 20, function() CF:Select("CLASS PANEL") end)
		cd:SetPoint("TOPLEFT", 250, y - 2)
		y = y - 28
		local n2 = Label(p, L["Un panel con lo de tu clase: mascota, aspectos y rastreos (cazador), fragmentos, demonio y piedras (brujo), actitudes grandes (guerrero), auras y sellos (paladín), tótems (chamán), formas (druida), puntos de combo y venenos (pícaro), conjurar y portales (mago), bufos (sacerdote). Se mueve en MOVE UI."], 8)
		n2:SetPoint("TOPLEFT", 0, y)
		n2:SetWidth(CW)
		n2:SetJustifyH("LEFT")
		y = y - 40
		local n3 = Label(p, L["Cazador y brujo: mientras CL-1 está a la vista, la barra PT-1 y el marco de mascota quedan ocultos (la mascota va en el panel). Si eliges OCULTAR, vuelven los dos."], 8)
		n3:SetPoint("TOPLEFT", 0, y)
		n3:SetWidth(CW)
		n3:SetJustifyH("LEFT")
	end
end

function CF:RefreshBars()
	if self.cxLayout then self.cxLayout:Refresh() end
	for _, c in ipairs(self.cxExtras or {}) do c:Refresh() end
	local ab = HUI:ConsoleLayout() ~= "CLASSIC" and not HUI:ConsoleThin()
	for _, o in ipairs(self.cxRowAB or {}) do o:SetShown(ab) end
	for _, c in ipairs(self.freeCtrls or {}) do c:Refresh() end
	-- UBICACIÓN solo existe para las barras 1 y 2
	local w = self.whereRow
	if w then
		local on = self.selBar == "bar1" or self.selBar == "bar2"
		w.label:SetShown(on) w.choice:SetShown(on) w.note:SetShown(on)
	end
	for _, r in ipairs(self.barRows or {}) do
		r.show:Refresh()
		if r.count then r.count:Refresh() end
	end
	if self.rsChoice then self.rsChoice:Refresh() end
	if self.clChoice then self.clChoice:Refresh() end
	self:RefreshReactiveList()
end

-- RS-1: rejilla con las habilidades de tu clase (de serie, encontradas en
-- el libro y añadidas por ti) y la fila para añadir. Tamaño fijo: BARS
-- coloca todo una vez y la rejilla no puede crecer.
local RS_N, RS_PER = 28, 14
function CF:BuildReactiveList(p, y)
	local S = { slots = {} }
	self.rsList = S
	local function RSm() return HUI.modules.Reactive end
	local function Later() C_Timer.After(0.1, function() CF:RefreshReactiveList() end) end
	local hl = Label(p, L["HABILIDADES (CLIC: APAGAR / ENCENDER · CLIC DERECHO: QUITAR LAS TUYAS)"])
	hl:SetPoint("TOPLEFT", 0, y)
	S.none = Label(p, L["(Tu clase aún no tiene ninguna.)"], 8)
	S.none:SetPoint("TOPLEFT", 0, y - 22)
	y = y - 18
	local SRC = { BASE = L["De serie"], AUTO = L["Encontrada en tu libro de hechizos"], USER = L["Añadida por ti"] }
	for i = 1, RS_N do
		local b = CreateFrame("Button", nil, p)
		b:SetSize(30, 30)
		b:SetPoint("TOPLEFT", ((i - 1) % RS_PER) * 34, y - math.floor((i - 1) / RS_PER) * 34)
		BG(b, HB.input)
		BD(b, HB.edge)
		b.icon = b:CreateTexture(nil, "ARTWORK")
		b.icon:SetPoint("TOPLEFT", 2, -2)
		b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
		b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		b.off = b:CreateTexture(nil, "OVERLAY")
		b.off:SetTexture(M.white)
		b.off:SetSize(34, 2)
		b.off:SetPoint("CENTER")
		b.off:SetRotation(math.rad(-45))
		b.off:SetVertexColor(1, 0.3, 0.24, 1)
		-- marca de las tuyas (esquina) y de las encontradas
		b.tag = b:CreateTexture(nil, "OVERLAY")
		b.tag:SetTexture(M.white)
		b.tag:SetSize(6, 6)
		b.tag:SetPoint("TOPRIGHT", -2, -2)
		b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
		b:SetScript("OnClick", function(self, button)
			local rs, e = RSm(), self.e
			if not (rs and e) then return end
			HUI:Sound("click")
			if button == "RightButton" then
				if e.src == "USER" then rs:RemoveSpell(e.id) end
			else
				rs:SetSpellOn(e.name, not e.on)
			end
			Later()
		end)
		b:SetScript("OnEnter", function(self)
			local e = self.e
			if not e then return end
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			if not pcall(GameTooltip.SetSpellByID, GameTooltip, e.id) then GameTooltip:AddLine(e.name, 1, 1, 1) end
			GameTooltip:AddLine(" ")
			GameTooltip:AddLine(SRC[e.src] or "", 0.55, 0.8, 1)
			GameTooltip:AddLine(e.on and L["Se resalta: clic para apagarla."] or L["Apagada: clic para encenderla."], 0.6, 0.6, 0.6)
			if e.src == "USER" then GameTooltip:AddLine(L["Clic derecho: quitarla de la lista."], 0.6, 0.6, 0.6) end
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", GameTooltip_Hide)
		b:Hide()
		S.slots[i] = b
	end
	y = y - math.ceil(RS_N / RS_PER) * 34 - 6

	-- Añadir: soltar una habilidad en el recuadro o escribir nombre / id
	local al = Label(p, L["AÑADIR"])
	al:SetPoint("TOPLEFT", 0, y - 8)
	local function TakeCursor()
		-- "spell", índice del libro, libro, spellID
		local kind, _, _, id = GetCursorInfo()
		if kind ~= "spell" then return end
		ClearCursor()
		local rs = RSm()
		if rs and id and type(id) == "number" then
			local n = rs:AddSpell(id)
			S.msg:SetText(n and (L["Añadida: "] .. n) or L["No se pudo añadir."])
			Later()
		end
	end
	local drop = CreateFrame("Button", nil, p)
	drop:SetSize(30, 30)
	drop:SetPoint("TOPLEFT", 70, y)
	BG(drop, HB.input)
	BD(drop, HB.edge)
	local plus = HUI:CreateText(drop, 16, C.accent, true)
	plus:SetPoint("CENTER", 0, 1)
	plus:SetText("+")
	drop:SetScript("OnReceiveDrag", TakeCursor)
	drop:SetScript("OnMouseUp", TakeCursor)
	drop:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(L["Arrastra aquí una habilidad de tu libro de hechizos."], 1, 1, 1, true)
		GameTooltip:Show()
	end)
	drop:SetScript("OnLeave", GameTooltip_Hide)
	local box = CreateFrame("EditBox", nil, p)
	box:SetSize(200, 22)
	box:SetPoint("TOPLEFT", 110, y - 4)
	box:SetAutoFocus(false)
	box:SetFont(M.font, HUI:FS(10), "")
	box:SetTextColor(unpack(C.text))
	box:SetTextInsets(6, 6, 0, 0)
	box:SetMaxLetters(48)
	BG(box, C.bgHi)
	BD(box)
	local function AddTyped()
		local rs = RSm()
		local v = (box:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
		if not rs or v == "" then return end
		local n = rs:AddSpell(v)
		S.msg:SetText(n and (L["Añadida: "] .. n) or L["No la encuentro: escribe el nombre exacto de tu libro o su id."])
		if n then box:SetText("") end
		box:ClearFocus()
		Later()
	end
	box:SetScript("OnEscapePressed", box.ClearFocus)
	box:SetScript("OnEnterPressed", AddTyped)
	local add = Button(p, L["AÑADIR"], 80, 22, AddTyped)
	add:SetPoint("TOPLEFT", 318, y - 4)
	local reset = Button(p, L["RESTABLECER"], 110, 22, function()
		local rs = RSm()
		if rs then rs:ResetList() end
		S.msg:SetText("")
		Later()
	end)
	reset:SetPoint("TOPLEFT", 406, y - 4)
	y = y - 36
	S.msg = Label(p, "", 8, C.accent)
	S.msg:SetPoint("TOPLEFT", 70, y + 2)
	local n = Label(p, L["Nombre o id (de tu libro). Con /enso rs ves cada hechizo de tus barras y si está en gris ahora: las que se quedan en gris hasta que pasa algo son las que sirven."], 8)
	n:SetPoint("TOPLEFT", 0, y - 12)
	n:SetWidth(CW)
	n:SetJustifyH("LEFT")
	return y - 40
end

function CF:RefreshReactiveList()
	local S = self.rsList
	if not S then return end
	local rs = HUI.modules.Reactive
	local list = (rs and rs.Entries) and rs:Entries() or {}
	for i, b in ipairs(S.slots) do
		local e = list[i]
		b.e = e
		b:SetShown(e and true or false)
		if e then
			b.icon:SetTexture(e.icon)
			b.icon:SetDesaturated(not e.on)
			b.icon:SetAlpha(e.on and 1 or 0.45)
			b.off:SetShown(not e.on)
			b.tag:SetShown(e.src ~= "BASE")
			if e.src == "USER" then b.tag:SetVertexColor(unpack(C.accent))
			else b.tag:SetVertexColor(0.4, 0.8, 1, 1) end
		end
	end
	S.none:SetShown(#list == 0)
end

---------------------------------------------------------------------------
-- CHAT (CH-1): pestañas actuales, creación rápida y editor
---------------------------------------------------------------------------
local CHAT_PRESETS = {
	{ "Party", { PARTY = true, RAID = true, INST = true } },
	{ "Whisper", { WHISPER = true } },
	{ "Guild", { GUILD = true } },
	{ "Loot", { LOOT = true, MONEY = true, SKILL = true } },
	{ "Trade", {}, true }, -- solo canales (Comercio / BuscarGrupo)
}

-- Botón que se queda marcado (verde) mientras está activo
local function Chip(parent, text, w, onClick)
	local b = Button(parent, text, w, 22, function(self) onClick(self) end)
	function b:SetOn(on)
		self.on = on and true or false
		self:SetColor(on and SEL or nil)
		if not on then self.text:SetTextColor(unpack(C.text)) end
	end
	return b
end

function CF:BuildChat(p)
	local CH = HUI.modules.Chat
	local ed = { name = "", cats = {}, chans = {}, fromGeneral = true }
	self.chatEdit = ed
	local y = 0

	-- Tamaño y escala de CH-1 (en vivo, fuera de combate)
	Section(p, L["TAMAÑO Y ESCALA"], y) y = y - 22
	self.chatSizers = {}
	local function Size(label, minV, maxV, step, key, current, fmt)
		local l = Label(p, label)
		l:SetPoint("TOPLEFT", 0, y - 4)
		local sl = Slider(p, 300, minV, maxV, step,
			function() return HUI.db.chat[key] or current() end,
			function(v)
				HUI.db.chat[key] = v
				if CH and CH.ApplySize then CH:ApplySize() end
			end, fmt)
		sl:SetPoint("TOPLEFT", 150, y)
		self.chatSizers[#self.chatSizers + 1] = sl
		y = y - 26
	end
	local cf1 = ChatFrame1
	Size(L["ANCHO"], CH and CH.W_MIN or 240, CH and CH.W_MAX or 1000, 2, "width",
		function() return math.floor(cf1:GetWidth() + 0.5) end, "%d")
	Size(L["ALTO"], CH and CH.H_MIN or 90, CH and CH.H_MAX or 700, 2, "height",
		function() return math.floor(cf1:GetHeight() + 0.5) end, "%d")
	Size(L["ESCALA"], CH and CH.S_MIN or 0.6, CH and CH.S_MAX or 1.6, 0.05, "scale",
		function() return 1 end, "%.2f")
	-- Letra y desvanecido (antes en GENERAL)
	local function ChatRow(label, items, w, get, set)
		local l = Label(p, label)
		l:SetPoint("TOPLEFT", 0, y - 4)
		local c = Choice(p, items, w, get, set)
		c:SetPoint("TOPLEFT", p, "TOPLEFT", 150, y)
		self.chatSizers[#self.chatSizers + 1] = c
		y = y - 26
	end
	ChatRow(L["LETRA"], { { true, L["LA DE LA UI"] }, { false, "BLIZZARD" } }, 120,
		function() return HUI.db.chat.font ~= false end,
		function(v) HUI.db.chat.font = v if CH and CH.ApplyFonts then CH:ApplyFonts() end end)
	ChatRow(L["SIN USO"], { { true, L["SE DESVANECE"] }, { false, L["SIEMPRE VISIBLE"] } }, 120,
		function() return HUI.db.chat.fade ~= false end,
		function(v) HUI.db.chat.fade = v end)
	local reset = Button(p, L["COMO BLIZZARD"], 120, 20, function()
		if CH and CH.ResetSize then CH:ResetSize() end
		for _, sl in ipairs(CF.chatSizers) do sl:Refresh() end
	end)
	reset:SetPoint("TOPLEFT", 150, y)
	local rn = Label(p, L["Vuelve al tamaño del Edit Mode / de arrastrar la esquina (al recargar)."], 8)
	rn:SetPoint("LEFT", reset, "RIGHT", 10, 0)
	y = y - 34

	Section(p, L["PESTAÑAS ACTUALES"], y) y = y - 22
	local hint = Label(p, L["General y Registro de combate son fijas. BORRAR devuelve sus mensajes a General."], 8)
	hint:SetPoint("TOPLEFT", 0, y)
	y = y - 20
	self.chatRows = {}
	for i = 1, 10 do
		local col, row = (i - 1) % 2, math.floor((i - 1) / 2)
		local r = CreateFrame("Frame", nil, p)
		r:SetSize(316, 24)
		r:SetPoint("TOPLEFT", col * 324, y - row * 28)
		r.name = HUI:CreateText(r, 10, C.text, true)
		r.name:SetPoint("LEFT", 4, 0)
		r.name:SetWidth(110)
		r.name:SetJustifyH("LEFT")
		r.info = HUI:CreateText(r, 8, C.dim)
		r.info:SetPoint("LEFT", r.name, "RIGHT", 4, 0)
		r.info:SetWidth(78)
		r.info:SetJustifyH("LEFT")
		r.edit = Button(r, L["EDITAR"], 56, 20, function() CF:ChatLoad(r.cf) end)
		r.edit:SetPoint("RIGHT", -62, 0)
		r.del = Button(r, L["BORRAR"], 56, 20, function()
			if CH and CH.DeleteTab then CH:DeleteTab(r.cf) end
			C_Timer.After(0.1, function() CF:RefreshChat() end)
		end)
		r.del:SetPoint("RIGHT", 0, 0)
		self.chatRows[i] = r
	end
	y = y - 5 * 28 - 6

	Section(p, L["CREAR RÁPIDO"], y) y = y - 22
	local x = 0
	for _, pre in ipairs(CHAT_PRESETS) do
		local b = Button(p, pre[1]:upper(), 96, 22, function()
			if not CH then return end
			local chans = {}
			if pre[3] then
				for _, ch in ipairs(CH:JoinedChannels()) do
					local low = ch:lower()
					if low:find("trade") or low:find("comercio") or low:find("lookingforgroup") or low:find("buscargrupo") or low:find("world") then
						chans[ch] = true
					end
				end
			end
			CH:CreateTab(pre[1], pre[2], chans, true)
			C_Timer.After(0.1, function() CF:RefreshChat() end)
		end)
		b:SetPoint("TOPLEFT", x, y)
		x = x + 102
	end
	local all = Button(p, L["LAS 4 DE ENSO"], 116, 22, function()
		if CH and CH.SetupTabs then CH:SetupTabs() end
		C_Timer.After(0.1, function() CF:RefreshChat() end)
	end)
	all:SetPoint("TOPLEFT", x, y)
	y = y - 30

	Section(p, L["NUEVA PESTAÑA / EDITAR"], y) y = y - 24
	local nl = Label(p, L["NOMBRE"])
	nl:SetPoint("TOPLEFT", 0, y - 4)
	local box = CreateFrame("EditBox", nil, p)
	box:SetSize(200, 22)
	box:SetPoint("TOPLEFT", 90, y)
	box:SetAutoFocus(false)
	box:SetFont(M.font, HUI:FS(10), "")
	box:SetTextColor(unpack(C.text))
	box:SetTextInsets(6, 6, 0, 0)
	box:SetMaxLetters(24)
	BG(box, C.bgHi)
	BD(box)
	box:SetScript("OnEscapePressed", box.ClearFocus)
	box:SetScript("OnEnterPressed", box.ClearFocus)
	box:SetScript("OnTextChanged", function(self) ed.name = self:GetText() or "" end)
	self.chatName = box
	self.chatEditing = Label(p, "", 8)
	self.chatEditing:SetPoint("LEFT", box, "RIGHT", 10, 0)
	y = y - 32

	local ml = Label(p, L["MENSAJES"])
	ml:SetPoint("TOPLEFT", 0, y - 4)
	self.chatCats = {}
	for i, c in ipairs(CH and CH.CATEGORIES or {}) do
		local col, row = (i - 1) % 4, math.floor((i - 1) / 4)
		local b = Chip(p, c.label, 130, function(self)
			ed.cats[c.key] = not ed.cats[c.key] or nil
			self:SetOn(ed.cats[c.key])
		end)
		b:SetPoint("TOPLEFT", 90 + col * 136, y - row * 26)
		b.key = c.key
		self.chatCats[i] = b
	end
	y = y - math.ceil(#self.chatCats / 4) * 26 - 6

	local cl = Label(p, L["CANALES"])
	cl:SetPoint("TOPLEFT", 0, y - 4)
	self.chatChans = {}
	for i = 1, 8 do
		local col, row = (i - 1) % 4, math.floor((i - 1) / 4)
		local b = Chip(p, "", 130, function(self)
			if not self.chan then return end
			ed.chans[self.chan] = not ed.chans[self.chan] or nil
			self:SetOn(ed.chans[self.chan])
		end)
		b:SetPoint("TOPLEFT", 90 + col * 136, y - row * 26)
		self.chatChans[i] = b
	end
	self.chatNoChan = Label(p, L["No estás en ningún canal."], 8)
	self.chatNoChan:SetPoint("TOPLEFT", 90, y - 4)
	y = y - 2 * 26 - 6

	self.chatGeneral = Choice(p, { { true, L["QUITARLOS DE GENERAL"] }, { false, L["DEJARLOS EN GENERAL"] } }, 160,
		function() return ed.fromGeneral end, function(v) ed.fromGeneral = v end)
	self.chatGeneral:SetPoint("TOPLEFT", p, "TOPLEFT", 90, y)
	y = y - 32

	local create = Button(p, L["CREAR PESTAÑA"], 140, 24, function()
		if CH then CH:CreateTab(ed.name, ed.cats, ed.chans, ed.fromGeneral) end
		C_Timer.After(0.1, function() CF:RefreshChat() end)
	end)
	create:SetPoint("TOPLEFT", 90, y)
	create:SetPrimary()
	local save = Button(p, L["GUARDAR CAMBIOS"], 140, 24, function()
		if not (CH and ed.cf) then return HUI:Print(L["CH-1: elige antes una pestaña con EDITAR."]) end
		if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
		CH:ApplyContents(ed.cf, ed.cats, ed.chans, ed.fromGeneral)
		local n = strtrim(ed.name or "")
		if n ~= "" and FCF_SetWindowName and ed.cf ~= ChatFrame1 and ed.cf ~= ChatFrame2 then FCF_SetWindowName(ed.cf, n) end
		C_Timer.After(0.1, function() CF:RefreshChat() end)
	end)
	save:SetPoint("LEFT", create, "RIGHT", 6, 0)
	local clear = Button(p, L["LIMPIAR"], 90, 24, function() CF:ChatLoad(nil) end)
	clear:SetPoint("LEFT", save, "RIGHT", 6, 0)
	y = y - 36

	-- Avisos de susurro y hermandad (db.chat.notify; Chat.lua)
	Section(p, L["AVISOS: SUSURRO Y HERMANDAD"], y) y = y - 22
	self.chatNotify = {}
	local function NC() return CH and CH.NotifyCfg and CH:NotifyCfg() or {} end
	local function NRow(label, items, w, key)
		local l = Label(p, label)
		l:SetPoint("TOPLEFT", 0, y - 4)
		local c = Choice(p, items, w, function() return NC()[key] end, function(v) NC()[key] = v end)
		c:SetPoint("TOPLEFT", p, "TOPLEFT", 170, y)
		self.chatNotify[#self.chatNotify + 1] = c
		y = y - 26
	end
	local YN = { { true, L["SÍ"] }, { false, "NO" } }
	NRow(L["SONIDO SUSURRO"], YN, 70, "wSound")
	NRow(L["SONIDO HERMANDAD"], YN, 70, "gSound")
	NRow(L["HERMANDAD EN COMBATE"], { { true, L["EN SILENCIO"] }, { false, L["CON SONIDO"] } }, 110, "gCombat")
	NRow(L["AVISO SUSURRO"], YN, 70, "wToast")
	NRow(L["AVISO HERMANDAD"], { { "ALWAYS", L["SIEMPRE"] }, { "NAME", L["SI TE NOMBRAN"] }, { "OFF", L["NUNCA"] } }, 110, "gToast")
	NRow(L["CANAL DE AUDIO"], { { "Master", L["GENERAL"] }, { "SFX", L["EFECTOS"] }, { "Dialog", L["DIÁLOGO"] } }, 96, "channel")
	local tw = Button(p, L["PROBAR SUSURRO"], 140, 22, function() if CH and CH.TestNotify then CH:TestNotify("W") end end)
	tw:SetPoint("TOPLEFT", 170, y)
	local tg = Button(p, L["PROBAR HERMANDAD"], 140, 22, function() if CH and CH.TestNotify then CH:TestNotify("G") end end)
	tg:SetPoint("LEFT", tw, "RIGHT", 6, 0)
	y = y - 30
	local nn = Label(p, L["La pestaña se pinta del color del canal con el número de mensajes sin leer. El aviso emergente de susurro sale si no estás viendo esa pestaña; en hermandad, las líneas con tu nombre se marcan y avisan siempre. Los demás canales siguen con el LED pequeño."], 8)
	nn:SetPoint("TOPLEFT", 0, y)
	nn:SetWidth(CW)
	nn:SetJustifyH("LEFT")
	y = y - 40

	Section(p, L["RESTABLECER"], y) y = y - 24
	local reset = Button(p, L["CHAT DE BLIZZARD DE FÁBRICA"], 220, 24, function() StaticPopup_Show("ENSO_CHAT_RESET") end)
	reset:SetPoint("TOPLEFT", 0, y)
	local rn = Label(p, L["Sirve si otro addon (como ElvUI) dejó el chat desordenado. Después usa CREAR RÁPIDO."], 8)
	rn:SetPoint("LEFT", reset, "RIGHT", 10, 0)
end

-- Cargar una pestaña en el editor (nil = editor vacío para una nueva)
function CF:ChatLoad(cf)
	local CH, ed = HUI.modules.Chat, self.chatEdit
	ed.cf = cf
	ed.cats, ed.chans = {}, {}
	if cf and CH then
		ed.cats, ed.chans = CH:Contents(cf)
		ed.name = (cf == ChatFrame1 or cf == ChatFrame2) and "" or (GetChatWindowInfo(cf:GetID()) or "")
		self.chatEditing:SetText(L["Editando: "] .. (GetChatWindowInfo(cf:GetID()) or ""))
	else
		ed.name = ""
		self.chatEditing:SetText("")
	end
	self.chatName:SetText(ed.name)
	self:RefreshChat()
end

function CF:RefreshChat()
	local CH, ed = HUI.modules.Chat, self.chatEdit
	if not (CH and ed) then return end
	for _, sl in ipairs(self.chatSizers or {}) do sl:Refresh() end
	local wins = CH:Windows()
	for i, r in ipairs(self.chatRows) do
		local w = wins[i]
		r.cf = w and w.cf
		r:SetShown(w ~= nil)
		if w then
			r.name:SetText(w.name)
			local cats, chans = CH:Contents(w.cf)
			local n = 0
			for _ in pairs(cats) do n = n + 1 end
			for _ in pairs(chans) do n = n + 1 end
			r.info:SetText(n .. L[" tipos"])
			r.del:SetShown(not w.fixed)
		end
	end
	for _, b in ipairs(self.chatCats) do b:SetOn(ed.cats[b.key]) end
	local joined = CH:JoinedChannels()
	for ch in pairs(ed.chans) do
		local found = false
		for _, j in ipairs(joined) do if j == ch then found = true end end
		if not found then joined[#joined + 1] = ch end
	end
	for i, b in ipairs(self.chatChans) do
		local ch = joined[i]
		b.chan = ch
		b:SetShown(ch ~= nil)
		if ch then b.text:SetText(ch:upper()) b:SetOn(ed.chans[ch]) end
	end
	self.chatNoChan:SetShown(#joined == 0)
	self.chatGeneral:Refresh()
	for _, c in ipairs(self.chatNotify or {}) do c:Refresh() end
end

---------------------------------------------------------------------------
-- CONSUMABLES (CN-1): misma disposición que las barras EX
---------------------------------------------------------------------------
function CF:BuildConsumables(p)
	local function cn() return HUI.modules.Consumables end
	local function cfg() local m = cn() return m and m.Cfg and m:Cfg() or {} end
	local function Apply() local m = cn() if m and m.panel and m.Apply then m:Apply() end end
	local ctrls, y = {}, 0
	local function Row(label, items, w, key)
		local l = Label(p, label)
		l:SetPoint("TOPLEFT", 0, y - 4)
		local c = Choice(p, items, w, function() return cfg()[key] end,
			function(v) cfg()[key] = v Apply() end)
		c:SetPoint("TOPLEFT", p, "TOPLEFT", 170, y)
		ctrls[#ctrls + 1] = c
		y = y - 26
	end
	local function Num(label, minV, maxV, key)
		local l = Label(p, label)
		l:SetPoint("TOPLEFT", 0, y - 4)
		local sl = Slider(p, 240, minV, maxV, 1, function() return cfg()[key] end,
			function(v) cfg()[key] = v Apply() end, "%d")
		sl:SetPoint("TOPLEFT", 170, y)
		ctrls[#ctrls + 1] = sl
		y = y - 28
	end
	local YES, NO = { true, L["SÍ"] }, { false, "NO" }

	Section(p, L["CN-1 CONSUMIBLES"], y) y = y - 18
	local note = Label(p, L["Pociones, frascos, comida y vendas de tus bolsas. Se aplica al momento (fuera de combate). Muévelo con /enso unlock; Alt + clic derecho en un objeto lo oculta."], 8)
	note:SetPoint("TOPLEFT", 0, y)
	note:SetWidth(CW)
	note:SetJustifyH("LEFT")
	y = y - 30

	Section(p, L["VISIBILIDAD"], y) y = y - 22
	Row(L["CUÁNDO"], { { "ALWAYS", L["SIEMPRE"] }, { "COMBAT", L["EN COMBATE"] }, { "NOCOMBAT", L["FUERA DE COMBATE"] } }, 112, "vis")

	Section(p, L["DISPOSICIÓN"], y) y = y - 22
	Num(L["BOTONES"], 1, 24, "buttons")
	Num(L["LÍNEAS"], 1, 12, "lines")
	Row(L["ORIENTACIÓN"], { { "H", L["HORIZONTAL"] }, { "V", L["VERTICAL"] } }, 96, "orient")
	Row(L["INVERTIR ORDEN"], { YES, NO }, 70, "reverse")
	Num(L["TAMAÑO DE BOTÓN"], 20, 56, "size")
	Num(L["ESPACIO"], 0, 12, "gap")
	local ln = Label(p, L["LÍNEAS = filas en horizontal, columnas en vertical."], 8)
	ln:SetPoint("TOPLEFT", 170, y + 4)
	y = y - 14

	Section(p, L["ASPECTO"], y) y = y - 22
	Row(L["CABECERA"], { YES, NO }, 70, "header")
	Row(L["FONDO Y MARCO"], { YES, NO }, 70, "bg")
	Row(L["CANTIDADES"], { YES, NO }, 70, "counts")

	Section(p, L["APLICAR A UNA PIEZA"], y) y = y - 22
	Row(L["PIEDRAS Y ACEITES"], { { "DIRECT", L["AL ARMA YA"] }, { "PANEL", L["ABRIR CP-1"] }, { "OFF", L["NORMAL"] } }, 100, "apply")
	local an = Label(p, L["AL ARMA YA: clic = mano principal, clic derecho = secundaria. ABRIR CP-1: abre el equipo y marca las piezas donde se puede aplicar (los kits de armadura siempre así)."], 8)
	an:SetPoint("TOPLEFT", 0, y + 2)
	an:SetWidth(CW)
	an:SetJustifyH("LEFT")
	y = y - 30
	y = y - 6
	local reset = Button(p, L["MOSTRAR LOS OCULTADOS"], 200, 24, function()
		HUI.char.consumableIgnore = {}
		Apply()
	end)
	reset:SetPoint("TOPLEFT", 0, y)
	self.cnCtrls = ctrls
end

function CF:RefreshConsumables()
	for _, c in ipairs(self.cnCtrls or {}) do c:Refresh() end
end

---------------------------------------------------------------------------
-- MOUNTS: monturas del botón MOUNT de CX-1, por tipo
---------------------------------------------------------------------------
local MT_COLS, MT_ROWS, MT_ROW_H = 2, 11, 26
local MT_COL_W = (CW - 8) / MT_COLS

function CF:BuildMounts(p)
	local function CX() return HUI.modules.Console end
	local function Cfg() local cx = CX() return cx and cx.MountCfg and cx:MountCfg() or {} end
	self.mtTab, self.mtFilter, self.mtOffset = "ground", "ALL", 0

	Section(p, L["MOUNT · MONTURAS DE CX-1"], 0)
	local n1 = Label(p, L["El botón MOUNT de CX-1 elige al azar entre las que marques: ACUÁTICAS si nadas, VOLADORAS donde se puede volar y TERRESTRES en el resto."], 8)
	n1:SetPoint("TOPLEFT", 0, -20)
	n1:SetWidth(CW)
	n1:SetJustifyH("LEFT")
	local n2 = Label(p, L["Si un tipo no tiene ninguna marcada usa otro; sin ninguna, tus favoritas de Blizzard."], 8)
	n2:SetPoint("TOPLEFT", 0, -34)
	n2:SetWidth(CW)
	n2:SetJustifyH("LEFT")
	local ml = Label(p, L["USAR"])
	ml:SetPoint("TOPLEFT", 0, -62)
	self.mtMode = Choice(p, { { "SEL", L["MI SELECCIÓN"] }, { "FAV", L["FAVORITAS DE BLIZZARD"] } }, 150,
		function() return Cfg().mode == "FAV" and "FAV" or "SEL" end,
		function(v) Cfg().mode = v end)
	self.mtMode:SetPoint("TOPLEFT", p, "TOPLEFT", 170, -58)

	Section(p, L["MONTURAS"], -100)
	if not (C_MountJournal and C_MountJournal.GetMountIDs) then
		local na = Label(p, L["Este cliente no tiene diario de monturas."], 9, C.dim)
		na:SetPoint("TOPLEFT", 0, -122)
		self.mtNA = true
		return
	end
	self.mtTabs = Choice(p, { { "ground", L["TERRESTRES"] }, { "fly", L["VOLADORAS"] }, { "water", L["ACUÁTICAS"] } }, 110,
		function() return CF.mtTab end,
		function(v) CF.mtTab = v CF.mtOffset = 0 CF:RefreshMounts(false) end)
	self.mtTabs:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -122)
	local count = HUI:CreateText(p, 8, C.dim, true)
	count:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, -130)
	count:SetJustifyH("RIGHT")
	self.mtCount = count
	local hint = HUI:CreateText(p, 8, C.dim, true)
	hint:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, -160)
	hint:SetJustifyH("RIGHT")
	hint:SetText(L["Casilla: marcar · clic en el nombre: ver el modelo"])

	local search = CreateFrame("EditBox", nil, p)
	search:SetSize(300, 22)
	search:SetPoint("TOPLEFT", 0, -154)
	search:SetAutoFocus(false)
	search:SetFont(M.font, HUI:FS(10), "")
	search:SetTextColor(unpack(C.text))
	search:SetTextInsets(8, 8, 0, 0)
	search:SetMaxLetters(30)
	BG(search, TRACK)
	BD(search)
	local ph = HUI:CreateText(search, 9, C.dim)
	ph:SetPoint("LEFT", 8, 0)
	ph:SetText(L["Buscar"])
	search:SetScript("OnTextChanged", function(s)
		ph:SetShown(s:GetText() == "")
		CF.mtOffset = 0
		CF:RefreshMounts(false)
	end)
	search:SetScript("OnEscapePressed", function(s) s:SetText("") s:ClearFocus() end)
	search:SetScript("OnEnterPressed", function(s) s:ClearFocus() end)
	search:SetScript("OnHide", function(s) s:ClearFocus() end)
	self.mtSearch = search
	self.mtFilt = Choice(p, { { "ALL", L["TODAS"] }, { "ON", L["MARCADAS"] } }, 90,
		function() return CF.mtFilter end,
		function(v) CF.mtFilter = v CF.mtOffset = 0 CF:RefreshMounts(false) end)
	self.mtFilt:SetPoint("TOPLEFT", p, "TOPLEFT", 316, -153)

	-- Lista en 2 columnas (con rueda)
	local list = CreateFrame("Frame", nil, p)
	list:SetSize(CW, MT_ROWS * MT_ROW_H + 6)
	list:SetPoint("TOPLEFT", 0, -184)
	BG(list, TRACK)
	BD(list)
	list:EnableMouseWheel(true)
	list:SetScript("OnMouseWheel", function(_, delta)
		local rows = math.ceil(#(CF.mtData or {}) / MT_COLS)
		local max = math.max(0, rows - MT_ROWS) * MT_COLS
		CF.mtOffset = math.max(0, math.min(max, (CF.mtOffset or 0) - delta * 2 * MT_COLS))
		CF:RefreshMountList()
	end)
	local thumb = list:CreateTexture(nil, "OVERLAY")
	thumb:SetColorTexture(C.dim[1], C.dim[2], C.dim[3], 0.8)
	thumb:SetWidth(3)
	list.thumb = thumb
	self.mtList = list
	self.mtRows = {}
	for i = 1, MT_COLS * MT_ROWS do
		local col, row = (i - 1) % MT_COLS, math.floor((i - 1) / MT_COLS)
		local r = CreateFrame("Button", nil, list)
		r:SetSize(MT_COL_W - 6, MT_ROW_H - 2)
		r:SetPoint("TOPLEFT", 3 + col * MT_COL_W, -3 - row * MT_ROW_H)
		r.bg = r:CreateTexture(nil, "BACKGROUND")
		r.bg:SetAllPoints()
		r.bg:SetColorTexture(1, 1, 1, 1)
		r.bg:SetVertexColor(unpack(CLEAR))
		-- Casilla = marcar · resto de la fila = ver el modelo (MV-1)
		local box = CreateFrame("Button", nil, r)
		box:SetSize(12, 12)
		box:SetPoint("LEFT", 4, 0)
		box:SetHitRectInsets(-5, -6, -6, -6)
		BG(box, C.bg)
		BD(box)
		box.fill = box:CreateTexture(nil, "OVERLAY")
		box.fill:SetPoint("TOPLEFT", 3, -3)
		box.fill:SetPoint("BOTTOMRIGHT", -3, 3)
		box.fill:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 1)
		box:SetScript("OnClick", function()
			local e = r.entry
			if not e then return end
			HUI:Sound("click")
			local set = Cfg()[CF.mtTab]
			set[e.id] = (not set[e.id]) or nil
			CF:RefreshMounts(false)
		end)
		box:SetScript("OnEnter", function() r:GetScript("OnEnter")(r) end)
		box:SetScript("OnLeave", function() r:GetScript("OnLeave")(r) end)
		r.box = box
		r.icon = r:CreateTexture(nil, "ARTWORK")
		r.icon:SetSize(20, 20)
		r.icon:SetPoint("LEFT", box, "RIGHT", 8, 0)
		r.name = CCText(r, 9, C.text, MT_COL_W - 70)
		r.name:SetPoint("LEFT", r.icon, "RIGHT", 8, 0)
		r:SetScript("OnClick", function(s)
			if not s.entry then return end
			HUI:Sound("click")
			CF:MountPreview(s.entry)
		end)
		r:SetScript("OnEnter", function(s)
			if CF.mtView ~= s.entry then s.bg:SetVertexColor(unpack(HB.hover)) end
		end)
		r:SetScript("OnLeave", function(s)
			if CF.mtView ~= s.entry then s.bg:SetVertexColor(unpack(CLEAR)) end
		end)
		self.mtRows[i] = r
	end
	self.mtEmpty = Label(list, L["Nada que mostrar."], 9, C.dim)
	self.mtEmpty:SetPoint("CENTER")

	-- Acciones sobre lo que se ve (pestaña + búsqueda + filtro)
	local by = -184 - (MT_ROWS * MT_ROW_H + 6) - 10
	local function Mark(pred, v)
		local set = Cfg()[CF.mtTab]
		for _, e in ipairs(CF.mtData or {}) do
			if pred(e) then set[e.id] = v or nil end
		end
		CF:RefreshMounts(false)
	end
	local b1 = Button(p, L["MARCAR LAS FAVORITAS"], 200, 24, function() Mark(function(e) return e.fav end, true) end)
	b1:SetPoint("TOPLEFT", 0, by)
	local b2 = Button(p, L["MARCAR LAS VISIBLES"], 200, 24, function() Mark(function() return true end, true) end)
	b2:SetPoint("TOPLEFT", 210, by)
	local b3 = Button(p, L["DESMARCAR LAS VISIBLES"], 200, 24, function() Mark(function() return true end, false) end)
	b3:SetPoint("TOPLEFT", 420, by)
	self:BuildMountPreview(p)
end

-- MV-1: ventana al lado de HUB-1 con el modelo de la montura elegida
-- (arrastrar = girar · rueda = acercar), su tipo, descripción y origen
local MV_W, MV_MODEL_H = 270, 250
function CF:BuildMountPreview(p)
	local f = HUI:CreatePanel("Enso_MountPreview", self.frame, { code = "MV-1", title = "Mount", width = MV_W, height = 420 })
	f:SetPoint("TOPLEFT", self.frame, "TOPRIGHT", 8, 0)
	f:SetFrameStrata("DIALOG")
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:Hide()
	self.mvFrame = f

	local well = CreateFrame("Frame", nil, f)
	well:SetPoint("TOPLEFT", 8, -28)
	well:SetPoint("TOPRIGHT", -8, -28)
	well:SetHeight(MV_MODEL_H)
	BG(well, TRACK)
	BD(well)
	local m = CreateFrame("PlayerModel", nil, well)
	m:SetPoint("TOPLEFT", 2, -2)
	m:SetPoint("BOTTOMRIGHT", -2, 2)
	m.rot, m.zoom = 0.6, 1
	m:EnableMouse(true)
	m:EnableMouseWheel(true)
	m:SetScript("OnMouseDown", function(s) s.dragX = GetCursorPosition() end)
	m:SetScript("OnMouseUp", function(s) s.dragX = nil end)
	m:SetScript("OnUpdate", function(s)
		if not s.dragX then return end
		local x = GetCursorPosition()
		s.rot = s.rot + (x - s.dragX) / 80
		s.dragX = x
		s:SetFacing(s.rot)
	end)
	m:SetScript("OnMouseWheel", function(s, d)
		s.zoom = math.max(0.4, math.min(2.5, s.zoom - d * 0.1))
		pcall(s.SetCamDistanceScale, s, s.zoom)
	end)
	self.mvModel = m
	local help = HUI:CreateText(well, 7, C.dim, true)
	help:SetPoint("BOTTOM", 0, 5)
	help:SetText(L["Arrastra para girar · rueda para acercar"])

	local name = HUI:CreateText(f, 11, C.text, true)
	name:SetPoint("TOPLEFT", well, "BOTTOMLEFT", 2, -10)
	name:SetPoint("RIGHT", f, "RIGHT", -10, 0)
	name:SetJustifyH("LEFT")
	self.mvName = name
	local kind = HUI:CreateText(f, 8, C.accent, true)
	kind:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -4)
	self.mvKind = kind
	local desc = HUI:CreateText(f, 8, C.text)
	desc:SetPoint("TOPLEFT", kind, "BOTTOMLEFT", 0, -8)
	desc:SetPoint("RIGHT", f, "RIGHT", -10, 0)
	desc:SetJustifyH("LEFT")
	desc:SetWordWrap(true)
	self.mvDesc = desc
	local src = HUI:CreateText(f, 8, C.dim)
	src:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", 0, -6)
	src:SetPoint("RIGHT", f, "RIGHT", -10, 0)
	src:SetJustifyH("LEFT")
	src:SetWordWrap(true)
	self.mvSrc = src

	local mark = Button(f, "", MV_W - 16, 24, function()
		local e, cx = CF.mtView, HUI.modules.Console
		if not (e and cx) then return end
		local set = cx:MountCfg()[CF.mtTab]
		set[e.id] = (not set[e.id]) or nil
		CF:RefreshMounts(false)
	end)
	mark:SetPoint("BOTTOMLEFT", 8, 8)
	self.mvMark = mark
	local close = Button(f, "X", 18, 16, function() CF:MountPreview(nil) end)
	close:SetPoint("TOPRIGHT", -6, -5)

	-- Fuera de la página MOUNTS no se ve
	p:HookScript("OnHide", function() CF:MountPreview(nil) end)
end

local MV_KIND = { ground = "TERRESTRES", fly = "VOLADORAS", water = "ACUÁTICAS" }

function CF:MountPreview(e)
	local f = self.mvFrame
	if not f then return end
	self.mtView = e
	if not e then
		f:Hide()
		if self.mtRows then self:RefreshMountList() end
		return
	end
	local J = C_MountJournal
	local display, description, source = J.GetMountInfoExtraByID(e.id)
	if not display and J.GetMountAllCreatureDisplayInfoByID then
		local all = J.GetMountAllCreatureDisplayInfoByID(e.id)
		display = all and all[1] and all[1].creatureDisplayID
	end
	local m = self.mvModel
	m:ClearModel()
	m.rot, m.zoom = 0.6, 1
	if display then
		m:SetDisplayInfo(display)
		m:SetFacing(m.rot)
		pcall(m.SetCamDistanceScale, m, m.zoom)
	end
	self.mvName:SetText(e.name)
	local kinds = {}
	for _, k in ipairs({ "ground", "fly", "water" }) do
		if e[k] then kinds[#kinds + 1] = L[MV_KIND[k]] end
	end
	self.mvKind:SetText(table.concat(kinds, "  ·  "))
	self.mvDesc:SetText(description or "")
	self.mvSrc:SetText(source or "")
	f:Show()
	self:RefreshMountList()
end

function CF:RefreshMounts(rebuild)
	local cx = HUI.modules.Console
	if self.mtMode then self.mtMode:Refresh() end
	if self.mtNA or not (cx and cx.MountCfg) then return end
	if rebuild ~= false or not self.mtAll then self.mtAll = cx:OwnedMounts() end
	self.mtTabs:Refresh()
	self.mtFilt:Refresh()
	local set = cx:MountCfg()[self.mtTab]
	local q = Norm(self.mtSearch:GetText())
	local data = {}
	for _, e in ipairs(self.mtAll) do
		if e[self.mtTab] and (q == "" or Norm(e.name):find(q, 1, true))
			and (self.mtFilter ~= "ON" or set[e.id]) then
			data[#data + 1] = e
		end
	end
	self.mtData = data
	local n = cx:MountCounts()
	self.mtCount:SetText(string.format(L["MARCADAS: %d terrestres · %d voladoras · %d acuáticas"], n.ground, n.fly, n.water))
	self:RefreshMountList()
end

function CF:RefreshMountList()
	local data, list = self.mtData or {}, self.mtList
	local per = MT_COLS * MT_ROWS
	local rows = math.ceil(#data / MT_COLS)
	local max = math.max(0, rows - MT_ROWS) * MT_COLS
	self.mtOffset = math.max(0, math.min(max, self.mtOffset or 0))
	local set = HUI.modules.Console:MountCfg()[self.mtTab]
	for i, r in ipairs(self.mtRows) do
		local e = data[self.mtOffset + i]
		r.entry = e
		r:SetShown(e ~= nil)
		if e then
			local on = set[e.id] and true or false
			r.icon:SetTexture(e.icon)
			r.icon:SetDesaturated(not on)
			r.icon:SetAlpha(on and 1 or 0.6)
			r.name:SetText(e.name)
			r.name:SetTextColor(unpack(on and C.text or C.dim))
			r.box.fill:SetShown(on)
			r.bg:SetVertexColor(unpack(self.mtView == e and SEL or CLEAR))
		end
	end
	if self.mvMark and self.mtView then
		local on = set[self.mtView.id] and true or false
		local tab = L[MV_KIND[self.mtTab]]
		self.mvMark.text:SetText(string.format(on and L["DESMARCAR DE %s"] or L["MARCAR EN %s"], tab))
	end
	self.mtEmpty:SetShown(#data == 0)
	if #data > per then
		local h = list:GetHeight() - 6
		local th = math.max(16, h * per / (rows * MT_COLS))
		list.thumb:ClearAllPoints()
		list.thumb:SetPoint("TOPRIGHT", list, "TOPRIGHT", -2, -3 - (h - th) * (self.mtOffset / max))
		list.thumb:SetHeight(th)
		list.thumb:Show()
	else
		list.thumb:Hide()
	end
end

---------------------------------------------------------------------------
-- UTILITIES: barras suaves, misiones, vendedor, cinemáticas
---------------------------------------------------------------------------
function CF:BuildUtilities(p)
	local st = HUI.db.style
	local list, y = {}, 0
	local function Add(c, x) c:SetPoint("TOPLEFT", p, "TOPLEFT", x or 0, y) list[#list + 1] = c end
	local function Note(text)
		local n = Label(p, text, 8)
		n:SetPoint("TOPLEFT", 0, y)
		n:SetWidth(CW)
		n:SetJustifyH("LEFT")
		y = y - 26
	end

	Section(p, L["BARRAS"], y) y = y - 22
	Add(Choice(p, { { true, L["BARRAS SUAVES"] }, { false, L["BARRAS AL INSTANTE"] } }, 150,
		function() return st.smooth ~= false end,
		function(v) st.smooth = v end))
	y = y - 26
	Note(L["Vida y recurso de UF, grupo y banda se deslizan al valor nuevo en vez de saltar."])


	Section(p, L["YC-1 VENDEDOR"], y) y = y - 22
	Add(Choice(p, { { true, L["YA CONOCIDO: VERDE"] }, { false, L["YA CONOCIDO: NADA"] } }, 150,
		function() return not (HUI.db.known and HUI.db.known.enabled == false) end,
		function(v) HUI.db.known = HUI.db.known or {} HUI.db.known.enabled = v CF:NeedReload() end))
	y = y - 26
	Note(L["Recetas, monturas, juguetes y apariencias que ya aprendiste: icono en verde en el vendedor."])


	-- LR-1: tamaño = escala del panel en el diseño activo (la misma que la
	-- rueda del ratón en MOVE UI)
	Section(p, L["LR-1 TIRADAS DE GRUPO"], y) y = y - 22
	local lt = Label(p, L["TAMAÑO"])
	lt:SetPoint("TOPLEFT", 0, y - 4)
	local function LRFrame() return _G.Enso_LootRoll end
	local sl = Slider(p, 300, 0.5, 2, 0.05,
		function() local l = HUI.layout return (l and l.scales and l.scales.lootroll) or 1 end,
		function(v)
			if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
			local l, f = HUI.layout, LRFrame()
			if not (l and f) then return end
			l.scales.lootroll = math.floor(v * 100 + 0.5) / 100
			HUI:ApplyLayout(f)
		end)
	sl:SetPoint("TOPLEFT", 120, y)
	list[#list + 1] = sl
	local pv = Button(p, L["VER PRUEBA"], 110, 22, function()
		local lr = HUI.modules.LootRoll
		if lr and lr.Preview then lr:Preview() end
	end)
	pv:SetPoint("TOPLEFT", 440, y)
	y = y - 30
	Note(L["Agranda o achica la ventana de tiradas (también con la rueda del ratón en MOVE UI). VER PRUEBA muestra tiradas de muestra; otra vez para quitarlas."])

	-- MR-1: tamaño = escala del panel en el diseño activo (como LR-1)
	Section(p, L["MR-1 RESPIRACIÓN"], y) y = y - 22
	local mt = Label(p, L["TAMAÑO"])
	mt:SetPoint("TOPLEFT", 0, y - 4)
	local msl = Slider(p, 300, 0.5, 2, 0.05,
		function() local l = HUI.layout return (l and l.scales and l.scales.mirrortimer) or 1 end,
		function(v)
			if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
			local l, f = HUI.layout, _G.Enso_MirrorTimer
			if not (l and f) then return end
			l.scales.mirrortimer = math.floor(v * 100 + 0.5) / 100
			HUI:ApplyLayout(f)
		end)
	msl:SetPoint("TOPLEFT", 120, y)
	list[#list + 1] = msl
	local mpv = Button(p, L["VER PRUEBA"], 110, 22, function()
		local mr = HUI.modules.MirrorTimer
		if mr and mr.TogglePreview then mr:TogglePreview() end
	end)
	mpv:SetPoint("TOPLEFT", 440, y)
	y = y - 30
	Note(L["Respiración, fatiga y fingir muerte (también con la rueda del ratón en MOVE UI). VER PRUEBA muestra una barra de muestra; otra vez para quitarla."])

	-- FT-1: aviso propio de amigos; tamaño en db.friendtoast.scale
	local function FTM() return HUI.modules.FriendToast end
	Section(p, L["FT-1 AVISO DE AMIGOS"], y) y = y - 22
	Add(Choice(p, { { true, L["AVISO DE LA UI"] }, { false, L["AVISO DE BLIZZARD"] } }, 150,
		function() local m = FTM() return not m or not m.IsOn or m:IsOn() end,
		function(v) local m = FTM() if m and m.SetOn then m:SetOn(v) end end))
	y = y - 28
	local ft = Label(p, L["TAMAÑO"])
	ft:SetPoint("TOPLEFT", 0, y - 4)
	local fsl = Slider(p, 300, 0.6, 1.6, 0.05,
		function() return (HUI.db.friendtoast and HUI.db.friendtoast.scale) or 1 end,
		function(v)
			HUI.db.friendtoast = HUI.db.friendtoast or {}
			HUI.db.friendtoast.scale = math.floor(v * 100 + 0.5) / 100
			local m = FTM()
			if m and m.ApplyScale then m:ApplyScale() end
		end)
	fsl:SetPoint("TOPLEFT", 120, y)
	list[#list + 1] = fsl
	local fpv = Button(p, L["VER PRUEBA"], 110, 22, function()
		local m = FTM()
		if m and m.Test then m:Test() end
	end)
	fpv:SetPoint("TOPLEFT", 440, y)
	y = y - 30
	Note(L["AVISO DE LA UI apaga el de Blizzard cuando un amigo se conecta o se desconecta (invitaciones y solicitudes siguen siendo suyas). AVISO DE BLIZZARD lo devuelve como estaba."] .. " " .. L["Se coloca en MOVE UI (arrastrar; la rueda cambia el tamaño de todo el grupo)."])
	y = y - 10 -- la nota ocupa 3 líneas

	-- DM-1 medidor propio: escala, ancho, alto de fila, filas, letra,
	-- tamaño de letra, textura de barras e iconos (db.meter)
	local function MT() HUI.db.meter = HUI.db.meter or {} return HUI.db.meter end
	local function DMM() return HUI.modules.Meter end
	local function Relook() local m = DMM() if m and m.ApplyLook then m:ApplyLook() end end
	local function Def(k) local m = DMM() return m and m.DEF and m.DEF[k] end
	Section(p, L["DM-1 MEDIDOR PROPIO"], y) y = y - 22
	local function Row(label, ctl, extra)
		local l = Label(p, label)
		l:SetPoint("TOPLEFT", 0, y - 4)
		ctl:SetPoint("TOPLEFT", 120, y)
		list[#list + 1] = ctl
		if extra then extra:SetPoint("TOPLEFT", 440, y) end
		y = y - 28
	end
	Row(L["TAMAÑO"], Slider(p, 300, 0.5, 2, 0.05,
		function() local l = HUI.layout return (l and l.scales and l.scales.meter) or 1 end,
		function(v)
			if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
			local l, f = HUI.layout, _G.Enso_Meter
			if not (l and f) then return end
			l.scales.meter = math.floor(v * 100 + 0.5) / 100
			HUI:ApplyLayout(f)
			-- DM-2 (sanación) con la misma escala
			local f2 = _G.Enso_Meter2
			if f2 then l.scales.meter2 = l.scales.meter HUI:ApplyLayout(f2) end
		end), Button(p, L["VER PRUEBA"], 110, 22, function()
			local m = DMM()
			if m and m.TogglePreview then m:TogglePreview() end
		end))
	Row(L["ANCHO"], Slider(p, 300, 200, 640, 10,
		function() return MT().width or Def("width") or 340 end,
		function(v) MT().width = v Relook() end))
	Row(L["ALTO DE FILA"], Slider(p, 300, 14, 44, 1,
		function() return MT().rowH or Def("rowH") or 26 end,
		function(v) MT().rowH = v Relook() end))
	Row(L["FILAS"], Slider(p, 300, 3, 25, 1,
		function() return MT().rows or Def("rows") or 8 end,
		function(v) MT().rows = v Relook() end))
	local fontItems = CF.FontItems()
	table.insert(fontItems, 1, { "", L["COMO STYLE"] })
	Row(L["LETRA"], Cycler(p, 300, fontItems,
		function() return MT().font or "" end,
		function(v) MT().font = (v ~= "") and v or nil Relook() end))
	Row(L["TAMAÑO DE LETRA"], Slider(p, 300, 7, 20, 1,
		function() return MT().fontSize or Def("fontSize") or 11 end,
		function(v) MT().fontSize = v Relook() end))
	local texItems = CF.BarTexItems()
	table.insert(texItems, 1, { "", L["COMO STYLE"] })
	Row(L["TEXTURA DE BARRAS"], Cycler(p, 300, texItems,
		function() return MT().barTex or "" end,
		function(v) MT().barTex = (v ~= "") and v or nil Relook() end))
	Row(L["ICONOS"], Choice(p, { { true, L["CON ICONO"] }, { false, L["SIN ICONO"] } }, 110,
		function() return MT().icons ~= false end,
		function(v) MT().icons = v Relook() end))
	Row(L["SANACIÓN AL LADO"], Choice(p, { { true, L["SÍ"] }, { false, "NO" } }, 70,
		function() return MT().second ~= false end,
		function(v)
			MT().second = v
			local m = DMM()
			if m and m.ApplySecond then m:ApplySecond() end
		end))
	local rs = Button(p, L["VALORES DE FÁBRICA"], 150, 22, function()
		local m = MT()
		m.width, m.rowH, m.rows, m.font, m.fontSize, m.barTex, m.icons = nil, nil, nil, nil, nil, nil, nil
		Relook()
		CF:RefreshUtilities()
	end)
	rs:SetPoint("TOPLEFT", 120, y)
	y = y - 30
	Note(L["Solo el medidor propio (HUB-1 > MÓDULOS > DM-1 MEDIDOR PROPIO). VER PRUEBA lo llena con datos de muestra para ajustarlo; otra vez para volver a los reales."] .. " " .. L["SANACIÓN AL LADO: una segunda ventana (DM-2) que empieza en sanación; cada una cambia de tipo por su cuenta."])

	-- Comodidades (QoL.lua): cada ajuste se aplica al momento
	local QM = HUI.modules.QoL
	if QM and QM.Get then
		local function G(k) return function() return QM:Get(k) end end
		local function S(k, reload) return function(v) QM:Set(k, v) if reload then CF:NeedReload() end end end
		local function QRow(label, ctl, extra, extraX)
			local l = Label(p, label)
			l:SetPoint("TOPLEFT", 0, y - 4)
			ctl:SetPoint("TOPLEFT", p, "TOPLEFT", 200, y)
			list[#list + 1] = ctl
			if extra then extra:SetPoint("TOPLEFT", extraX or 470, y) end
			y = y - 28
		end
		local function QNote(t) Note(t) y = y - 10 end
		-- TAMAÑO de un panel de MOVE UI (la misma escala que la rueda y PANELS);
		-- vale aunque el panel aún no exista (se aplica al crearse)
		local function ScaleSlider(key)
			return Slider(p, 170, 0.5, 2, 0.05,
				function() local ly = HUI.layout return ly and ly.scales[key] or 1 end,
				function(v)
					if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
					local ly = HUI.layout
					if not ly then return end
					v = math.floor(v * 100 + 0.5) / 100
					ly.scales[key] = (v ~= 1) and v or nil
					local f = HUI.movables and HUI.movables[key]
					if f then HUI:ApplyLayout(f) end
				end)
		end

		-- (2026-12-23: solo los códigos en el título; sin códigos se leen
		-- «Stats · Range · Deaths». Antes salía «Stats STATS»)
		Section(p, "SS-1 · RG-1 · DA-1", y) y = y - 22
		QRow(L["ESTADÍSTICAS"], Choice(p, { { "OFF", "NO" }, { "ALWAYS", L["SIEMPRE"] }, { "COMBAT", L["EN COMBATE"] } }, 110,
			G("stats"), S("stats")))
		QRow("   " .. L["TAMAÑO"], ScaleSlider("qolstats"))
		QRow(L["DISTANCIA AL OBJETIVO"], Choice(p, { { "OFF", "NO" }, { "ON", L["CON OBJETIVO"] }, { "COMBAT", L["EN COMBATE"] } }, 110,
			G("range"), S("range")))
		QRow("   " .. L["TAMAÑO"], ScaleSlider("qolrange"))
		QRow(L["AVISO DE MUERTE"], Choice(p, { { "OFF", "NO" }, { "PARTY", L["GRUPO"] }, { "ALL", L["GRUPO Y BANDA"] } }, 110,
			G("deaths"), S("deaths")))
		QRow("   " .. L["TAMAÑO"], ScaleSlider("qoldeaths"),
			Button(p, L["VER PRUEBA"], 110, 22, function() QM:DeathTest() end), 390)
		QNote(L["Se colocan en MOVE UI (arrastrar; la rueda también cambia el tamaño). La distancia sale de tus hechizos: «30-35» = entre 30 y 35 metros; verde = cuerpo a cuerpo, rojo = fuera de alcance."])

	end
	self.utilChoices = list
end

function CF:RefreshUtilities()
	for _, c in ipairs(self.utilChoices or {}) do c:Refresh() end
end

---------------------------------------------------------------------------
-- AUTOMATION (2026-12-22): lo que la UI hace sola (antes en UTILITIES y GENERAL)
---------------------------------------------------------------------------
function CF:BuildAuto(p)
	local list, y = {}, 0
	local function Add(c, x) c:SetPoint("TOPLEFT", p, "TOPLEFT", x or 0, y) list[#list + 1] = c end
	local function Note(text)
		local n = Label(p, text, 8)
		n:SetPoint("TOPLEFT", 0, y)
		n:SetWidth(CW)
		n:SetJustifyH("LEFT")
		y = y - 26
	end
	local function Q(k) return function() return not (HUI.db.quests and HUI.db.quests[k] == false) end end
	local function QS(k) return function(v) HUI.db.quests = HUI.db.quests or {} HUI.db.quests[k] = v end end
	Section(p, L["QA-1 MISIONES"], y) y = y - 22
	Add(Choice(p, { { true, L["ACEPTAR SOLO"] }, { false, L["ACEPTAR A MANO"] } }, 136, Q("accept"), QS("accept")))
	Add(Choice(p, { { true, L["ENTREGAR SOLO"] }, { false, L["ENTREGAR A MANO"] } }, 136, Q("turnIn"), QS("turnIn")), 324)
	y = y - 26
	Note(L["MAYÚS al hablar con el PNJ = a mano. Con varias recompensas no elige: marca con una moneda la que más vale y espera tu clic."])

	-- Vendedor (las teclas SELL JUNK / REPAIR del pie de BG-1 van siempre)
	local function VO(k) return function() return not (HUI.db.vendor and HUI.db.vendor[k] == false) end end
	local function VS(k) return function(v) HUI.db.vendor = HUI.db.vendor or {} HUI.db.vendor[k] = v end end
	Section(p, L["VENDEDOR"], y) y = y - 22
	Add(Choice(p, { { true, L["AUTO VENDER BASURA"] }, { false, L["VENDER A MANO"] } }, 136, VO("autoSell"), VS("autoSell")))
	Add(Choice(p, { { true, L["AUTO REPARAR"] }, { false, L["REPARAR A MANO"] } }, 136, VO("autoRepair"), VS("autoRepair")), 324)
	y = y - 26
	if not HUI.IS_FOREVER then
		Add(Choice(p, { { true, L["REPARAR: HERMANDAD PRIMERO"] }, { false, L["REPARAR: MI ORO"] } }, 160, VO("guildRepair"), VS("guildRepair")))
		y = y - 26
	end
	y = y - 6

	local function S() HUI.db.scenes = HUI.db.scenes or {} return HUI.db.scenes end
	Section(p, L["CINEMÁTICAS"], y) y = y - 22
	Add(Choice(p, { { "OFF", L["VER TODAS"] }, { "SEEN", L["SALTAR VISTAS"] }, { "ALL", L["SALTAR TODAS"] } }, 136,
		function() return S().mode or "SEEN" end,
		function(v) S().mode = v end))
	y = y - 26
	Add(Choice(p, { { true, L["CABEZA PARLANTE: VER"] }, { false, L["CABEZA PARLANTE: OCULTAR"] } }, 180,
		function() return S().talkingHead ~= false end,
		function(v) S().talkingHead = v end))
	y = y - 26
	Note(L["SALTAR VISTAS: los videos que ya viste y las escenas que ya viste en ese mismo lugar."])

	-- Comodidades (QoL.lua): cada ajuste se aplica al momento
	local QM = HUI.modules.QoL
	if QM and QM.Get then
		local function G(k) return function() return QM:Get(k) end end
		local function S(k, reload) return function(v) QM:Set(k, v) if reload then CF:NeedReload() end end end
		local function QRow(label, ctl, extra)
			local l = Label(p, label)
			l:SetPoint("TOPLEFT", 0, y - 4)
			ctl:SetPoint("TOPLEFT", p, "TOPLEFT", 200, y)
			list[#list + 1] = ctl
			if extra then extra:SetPoint("TOPLEFT", 470, y) end
			y = y - 28
		end
		local function QNote(t) Note(t) y = y - 10 end
		local function YN(k, reload) return Choice(p, { { true, L["SÍ"] }, { false, "NO" } }, 70, G(k), S(k, reload)) end

		Section(p, L["CONFIRMACIONES AUTOMÁTICAS"], y) y = y - 22
		QRow(L["LIGADO AL RECOGERLO"], YN("confirmBoP"))
		QRow(L["LIGADO AL EQUIPARLO / USARLO"], YN("confirmBoE"))
		QRow(L["REEMPLAZAR ENCANTAMIENTO"], YN("confirmEnchant"))
		QNote(L["Acepta sola la ventana de «¿seguro?» en esos casos. Las piezas reembolsables siguen preguntando."])

		Section(p, L["AVISOS DE BLIZZARD"], y) y = y - 22
		QRow(L["ERRORES ROJOS"], Choice(p, { { "SHOW", L["VER"] }, { "COMBAT", L["OCULTAR EN COMBATE"] }, { "ALWAYS", L["OCULTAR SIEMPRE"] } }, 130,
			G("errors"), S("errors")))
		QRow(L["TUTORIALES"], Choice(p, { { false, L["VER"] }, { true, L["OCULTAR"] } }, 90, G("tutorials"), S("tutorials")))
		if not HUI.IS_FOREVER then
			QRow(L["CARTEL AL MATAR UN JEFE"], Choice(p, { { false, L["VER"] }, { true, L["OCULTAR"] } }, 90, G("bossBanner"),
				function(v) QM:Set("bossBanner", v) if not v then CF:NeedReload() end end))
		end
		QNote(L["Errores ocultos: «fuera de alcance», «no tienes suficiente…». Siguen viéndose los útiles (bolsas llenas, registro de misiones lleno)."])

		Section(p, L["RESURRECCIÓN"], y) y = y - 22
		QRow(L["ACEPTAR SOLA"], Choice(p, { { "ASK", L["PREGUNTAR"] }, { "OOC", L["FUERA DE COMBATE"] }, { "ALWAYS", L["SIEMPRE"] } }, 130,
			G("autoRes"), S("autoRes")))
		QNote(L["FUERA DE COMBATE: si quien te resucita está en combate (resurrección de combate), pregunta como siempre."])

		Section(p, L["VENTANAS DE BLIZZARD"], y) y = y - 22
		QRow(L["MOVER CON MAYÚS / CTRL"], YN("movePanels"), Button(p, L["RESTABLECER"], 110, 22, function() QM:ResetPanels() end))
		QNote(L["Mayús + arrastrar: la ventana se queda ahí. Ctrl + arrastrar: solo hasta que la cierras. Personaje, amigos, buscador, logros, colecciones, profesiones, subasta…"])

		Section(p, L["EQUIPO Y DISFRACES"], y) y = y - 22
		QRow(L["NIVEL AL CAMBIAR UNA PIEZA"], YN("flyoutIlvl"))
		QRow(L["QUITAR DISFRACES"], YN("dropAuras"), Button(p, L["ELEGIR BUFOS"], 110, 22, function(self) QM:DropMenu(self) end))
		QNote(L["NIVEL: en la lista que sale al pasar el ratón por una ranura del personaje. DISFRACES: ELEGIR BUFOS muestra los que tienes puestos; los de la lista se quitan solos fuera de combate."])

		Section(p, L["REGISTRO DE COMBATE"], y) y = y - 22
		QRow(L["ACTIVAR SOLO EN"], Choice(p, { { "OFF", L["NUNCA"] },
			{ "MPLUS", HUI.IS_FOREVER and L["HEROICAS Y BANDAS"] or L["M+ Y BANDAS"] }, { "ALL", L["TODA INSTANCIA"] } }, 130,
			G("combatLog"), S("combatLog")))
		QNote(L["Para Warcraft Logs: lo enciende al entrar y lo apaga al salir (solo si lo encendió la UI)."])

		if not HUI.IS_FOREVER then
			Section(p, L["MÍTICA+ Y BUSCADOR"], y) y = y - 22
			QRow(L["PIEDRA ANGULAR SOLA"], YN("keystone"))
			QRow(L["DOBLE CLIC = INSCRIBIRSE"], YN("quickSignup"))
			QRow(L["LA NOTA SE MANTIENE"], YN("keepNote"))
			QNote(L["Doble clic en un grupo del buscador te inscribe con tus roles (MAYÚS = la ventana de siempre). La nota que escribiste vuelve a salir la próxima vez."])
		end
	end
	self.autoChoices = list
end

function CF:RefreshAuto()
	for _, c in ipairs(self.autoChoices or {}) do c:Refresh() end
end


---------------------------------------------------------------------------
-- PANELS (2026-12-22): todos los paneles que se mueven en MOVE UI en una
-- lista: tamaño (la escala de la rueda), opacidad, visible y AJUSTES (su
-- página con letra, medidas y diseño, si la tiene). Lo que se crea después
-- (paneles que salen al abrirse) se añade al volver a la página.
---------------------------------------------------------------------------
function CF:BuildPanels(p)
	Section(p, L["PANELES"], 0)
	local n = Label(p, L["Cada panel que se mueve en MOVE UI. TAMAÑO es la misma escala que la rueda; AJUSTES abre su página (letra, medidas, diseño). Se guarda en el diseño activo (PROFILES)."], 8)
	n:SetPoint("TOPLEFT", 0, -18)
	n:SetWidth(CW)
	n:SetJustifyH("LEFT")
	for _, h in ipairs({ { L["TAMAÑO"], 170 }, { L["OPACIDAD"], 350 }, { L["VISIBLE"], 488 } }) do
		local t = Label(p, h[1], 8, C.dim)
		t:SetPoint("TOPLEFT", h[2], -48)
	end
	self.panelPage, self.panelRows, self.panelY = p, {}, -64
	self:AddPanelRows()
end

local function PanelName(f) return HUI:ShowLabel(f.huiLabel or f.huiKey or "?") end

function CF:AddPanelRows()
	local p = self.panelPage
	if not p then return end
	local have, list = {}, {}
	for _, r in ipairs(self.panelRows) do have[r.frame] = true end
	for _, f in pairs(HUI.movables or {}) do
		if not have[f] and f.huiKey then list[#list + 1] = f end
	end
	table.sort(list, function(a, b) return PanelName(a):lower() < PanelName(b):lower() end)
	for _, f in ipairs(list) do
		local key, y = f.huiKey, self.panelY
		local r = { frame = f, ctl = {} }
		local l = Label(p, PanelName(f), 9, C.text)
		l:SetPoint("TOPLEFT", 0, y - 4)
		l:SetWidth(164)
		l:SetJustifyH("LEFT")
		l:SetWordWrap(false)
		local function Lay() return HUI.layout end
		local sc = Slider(p, 170, 0.5, 2, 0.05,
			function() local ly = Lay() return ly and ly.scales[key] or 1 end,
			function(v)
				if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
				local ly = Lay()
				if not ly then return end
				v = math.floor(v * 100 + 0.5) / 100
				ly.scales[key] = (v ~= 1) and v or nil
				HUI:ApplyLayout(f)
			end)
		sc:SetPoint("TOPLEFT", 170, y)
		local op = Slider(p, 130, 0.1, 1, 0.05,
			function() local ly = Lay() return ly and ly.alphas[key] or 1 end,
			function(v)
				local ly = Lay()
				if not ly then return end
				v = math.floor(v * 100 + 0.5) / 100
				ly.alphas[key] = (v < 1) and v or nil
				HUI:ApplyLayout(f)
			end)
		op:SetPoint("TOPLEFT", 350, y)
		local vis = Choice(p, { { true, L["SÍ"] }, { false, "NO" } }, 70,
			function() local ly = Lay() return not (ly and ly.hidden[key]) end,
			function(v)
				local ly = Lay()
				if not ly then return end
				ly.hidden[key] = (not v) or nil
				HUI:ApplyLayout(f)
			end)
		vis:SetPoint("TOPLEFT", p, "TOPLEFT", 488, y)
		r.ctl = { sc, op, vis }
		if CF:PageFor(f) ~= "MODULES" then
			local go = Button(p, L["AJUSTES"], 86, 20, function() CF:OpenFor(f) end)
			go:SetPoint("TOPLEFT", 554, y)
		end
		self.panelRows[#self.panelRows + 1] = r
		self.panelY = y - 28
	end
end

function CF:RefreshPanels()
	local before = #self.panelRows
	self:AddPanelRows()
	for _, r in ipairs(self.panelRows) do for _, c in ipairs(r.ctl) do c:Refresh() end end
	if #self.panelRows ~= before and self.panelPage then
		local pg = self.panelPage
		C_Timer.After(0, function() if FitPage then FitPage(pg) end CF:UpdateScrollbar() end)
	end
end

---------------------------------------------------------------------------
-- MODULES
---------------------------------------------------------------------------
local MODULE_NAMES = {
	DataBar = L["IP-1 barra de datos"], Menu = L["MN-1 menú"], Chat = "CH-1 chat", Objectives = L["OT-1 misiones"],
	UnitFrames = L["UF unit frames / jefes"], Console = L["CX-1 consola"], ActionBars = L["Barras de acción"],
	Nameplates = L["Placas de nombre"], Camp = L["CM-1 campamento (Forever)"], Party = L["PF-1 grupo"], Cooldowns = L["CD-1 reutilizaciones"],
	Extras = L["EX-1 zona / botón extra"], Combat = L["CB-1 temporizador de combate"], Arcade = L["AR-1 arcade de vuelo"], Raid = L["RD banda"], Minimap = L["NV-1 minimapa"], Loot = L["LT-1 botín"], LootRoll = L["LR-1 tiradas de grupo"],
	DamageMeter = L["DM-1 medidor de daño"], Buffs = "BF-1 buffs", Bags = L["Skin bolsas/banco Blizzard"], Inventory = L["BG-1 bolsa propia"], Bank = L["BK-1 banco propio"], Stock = L["ST-1 objetos de alts"], Reminders = L["RM-1 recordatorios"], Threat = L["TH-1 amenaza (Forever)"], Fishing = L["Pesca doble clic (Forever)"], Mythic = L["MK-1 temporizador M+"], Skyriding = L["VG-1 vigor (vuelo dinámico)"], RaidCDs = L["BR-1 rez / ansia"], QoL = L["Comodidades (correo, avisos, SS-1, RG-1, DA-1…)"], Character = L["CP-1 panel de personaje"], Ammo = L["AM-1 munición (Forever)"], Drawer = "DR-1 drawer",
	Consumables = L["CN-1 consumibles"], Markers = L["TM-1 marcas de objetivo"], Meter = L["DM-1 medidor propio"], Tooltip = "TT-1 tooltips",
	Swing = L["SW-1 golpe / disparo automático (Forever)"], Uprank = L["Subir rangos en las barras (Forever)"],
	Gather = L["Recolección en el tooltip (Forever)"], LootFeed = L["FD-1 botín y oro por hora"],
	LevelUp = L["Aviso de subida de nivel"], Stance = L["AS-1 aspecto / forma y armas (Forever)"],
	DialogKeys = L["Teclas para diálogos (espacio, 1-9)"], Quickdraw = L["QD-1 quickdraw (anillo de acciones)"],
	CombatText = L["CT-1 texto de combate propio"],
	Skins = L["SK skin mapa/hechizos/menú"], Quests = L["QA-1 misiones automáticas"], Known = L["YC-1 ya conocido (vendedor)"], Merchant = L["Vendedor ancho (20 por página)"], ClickCast = L["CC click cast (ratón y teclas)"], Scenes = L["Cinemáticas y cabeza parlante"], Professions = L["PR-1 profesiones"], MountBar = L["MT-1 monturas"],
	Reactive = L["RS-1 resalte de habilidades (Forever)"], ClassPanel = L["CL-1 panel de clase (Forever)"],
	Upgrades = L["Mejoras en la subasta (Forever)"],
}

-- Módulos que solo hacen algo en un cliente: en el otro no se listan
-- (los que ni se cargan fuera de su cliente ya no aparecen solos)
local CLIENT_ONLY = { Ammo = "FOREVER", Swing = "FOREVER", Stance = "FOREVER", Gather = "FOREVER",
	Uprank = "FOREVER", MountBar = "RETAIL", Reactive = "FOREVER", ClassPanel = "FOREVER",
	Upgrades = "FOREVER" }
-- Nombre sin «(Forever)»: cada cliente ya solo ve los suyos
local function ModName(n) return (MODULE_NAMES[n]:gsub("%s*%(Forever%)", "")) end

function CF:BuildModules(p)
	Section(p, L["MÓDULOS"], 0)
	local note = Label(p, L["Desactivar un módulo devuelve el elemento original de Blizzard (al recargar)."], 8)
	note:SetPoint("TOPLEFT", 0, -18)
	self.modButtons = {}
	-- Siempre en orden alfabético (por el nombre que se ve, sin mayúsculas ni
	-- tildes), de arriba abajo en la columna izquierda y luego la derecha
	local function SortKey(n)
		local t = ModName(n):lower()
		for from, to in pairs({ ["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ü"] = "u", ["ñ"] = "n~" }) do
			t = t:gsub(from, to)
		end
		return t
	end
	local list = {}
	for _, name in ipairs(HUI.moduleOrder) do
		local only = CLIENT_ONLY[name]
		local here = not only or ((only == "FOREVER") == (HUI.IS_FOREVER and true or false))
		if MODULE_NAMES[name] and here then list[#list + 1] = name end
	end
	table.sort(list, function(a, b) return SortKey(a) < SortKey(b) end)
	local perCol = math.ceil(#list / 2)
	for i, name in ipairs(list) do
		do
			local col, row = math.floor((i - 1) / perCol), (i - 1) % perCol
			local bw = (CW - 6) / 2
			local b = Button(p, "", bw, 22, function()
				local key = name:lower()
				HUI.db[key] = HUI.db[key] or {}
				HUI.db[key].enabled = (HUI.db[key].enabled == false)
				-- DM-1: encender el propio vuelve a ocultar el de Blizzard
				if key == "meter" then HUI.db.meter.replaceBlizzard = nil end
				-- Módulos que saben apagarse/encenderse al momento; el resto, al recargar
				local mod = HUI.modules[name]
				if mod and mod.SetLive then
					mod:SetLive(HUI.db[key].enabled ~= false)
				else
					CF:NeedReload()
				end
				CF:RefreshModules()
			end)
			b:SetPoint("TOPLEFT", col * (bw + 6), -36 - row * 26)
			b.text:ClearAllPoints()
			b.text:SetPoint("LEFT", 20, 0)
			b.led = HUI:CreateLED(b, 6)
			b.led:SetPoint("LEFT", 8, 0)
			b.failed = HUI:CreateText(b, 8, C.accent, true)
			b.failed:SetPoint("RIGHT", -6, 0)
			b.module = name
			AddWords(p, ModName(name))
			self.modButtons[#self.modButtons + 1] = b
		end
	end
end

function CF:RefreshModules()
	local failed = {}
	for _, n in ipairs(HUI.failed or {}) do failed[n] = true end
	for _, b in ipairs(self.modButtons) do
		local cfg = HUI.db[b.module:lower()]
		local on = not (cfg and cfg.enabled == false)
		b.text:SetText(ModName(b.module))
		b.text:SetTextColor(unpack(on and C.text or C.dim))
		b.led:SetState(failed[b.module] and "alert" or on and "on" or "off")
		b.failed:SetText(failed[b.module] and "ERROR" or "")
	end
end

---------------------------------------------------------------------------
-- PROFILES
---------------------------------------------------------------------------
-- Serialización simple (tablas de cadenas/números/booleanos)
local function Serialize(v)
	local t = type(v)
	if t == "table" then
		local parts = {}
		for k, val in pairs(v) do
			local key = type(k) == "number" and ("[" .. k .. "]") or ("[" .. string.format("%q", k) .. "]")
			parts[#parts + 1] = key .. "=" .. Serialize(val)
		end
		return "{" .. table.concat(parts, ",") .. "}"
	elseif t == "string" then
		return string.format("%q", v)
	elseif t == "number" or t == "boolean" then
		return tostring(v)
	end
	return "nil"
end

local function Deserialize(str)
	local body = str:match("^HUI1:(.+)$")
	if not body then return nil, L["no es un perfil de Enso"] end
	local fn, err = loadstring("return " .. body)
	if not fn then return nil, err end
	setfenv(fn, {}) -- sin acceso a nada: solo datos
	local ok, data = pcall(fn)
	if not ok or type(data) ~= "table" then return nil, L["datos inválidos"] end
	return data
end

function CF:BuildProfiles(p)
	-- PERFILES GUARDADOS (2026-12-10): una copia de todo con nombre
	-- «Personaje - Clase - Spec - Estilo - fecha»; se elige en la lista y
	-- CARGAR la aplica (recarga). Se guardan en la cuenta.
	Section(p, L["PERFILES GUARDADOS"], 0)
	local function Sel()
		local list = HUI:SavedProfiles()
		return list[CF.profSel or 0]
	end
	local save = Button(p, L["GUARDAR PERFIL"], 130, 22, function()
		local pr, i = HUI:SaveNamedProfile()
		CF.profSel = i
		CF:RefreshSaved()
		HUI:Print(L["Perfil guardado: "] .. pr.name)
	end)
	save:SetPoint("TOPLEFT", 0, -20)
	local LOAD_W, DEL_W = 80, 70
	local dd = Button(p, "", CW - 130 - LOAD_W - DEL_W - 8 - 6 - 6, 22, function(self)
		local list = HUI:SavedProfiles()
		if #list == 0 then return end
		if not (MenuUtil and MenuUtil.CreateContextMenu) then
			-- sin menús (cliente antiguo): cada clic pasa al siguiente
			CF.profSel = ((CF.profSel or 0) % #list) + 1
			CF:RefreshSaved()
			return
		end
		MenuUtil.CreateContextMenu(self, function(_, root)
			root:CreateTitle(L["PERFILES GUARDADOS"])
			for i = #list, 1, -1 do -- los más nuevos arriba
				root:CreateRadio(list[i].name or "?", function() return CF.profSel == i end,
					function() CF.profSel = i CF:RefreshSaved() end)
			end
		end)
	end)
	dd:SetPoint("LEFT", save, "RIGHT", 8, 0)
	dd.text:ClearAllPoints()
	dd.text:SetPoint("LEFT", 8, 0)
	dd.text:SetPoint("RIGHT", -22, 0)
	dd.text:SetJustifyH("LEFT")
	dd.text:SetWordWrap(false)
	local chev = HUI:CreateIcon(dd, "chevron_down", 10, C.dim, "OVERLAY")
	chev:SetPoint("RIGHT", -7, 0)
	local load = Button(p, L["CARGAR"], LOAD_W, 22, function()
		local pr = Sel()
		if pr then HUI:LoadNamedProfile(pr) end
	end)
	load:SetPoint("LEFT", dd, "RIGHT", 6, 0)
	local del = Button(p, L["BORRAR"], DEL_W, 22, function()
		local pr = Sel()
		if not pr then return end
		StaticPopupDialogs.ENSO_DELETE_PROFILE = StaticPopupDialogs.ENSO_DELETE_PROFILE or {
			text = L["¿Borrar el perfil «%s»?"], button1 = YES, button2 = NO,
			OnAccept = function()
				local list = HUI:SavedProfiles()
				for i, x in ipairs(list) do
					if x == CF.profDel then table.remove(list, i) break end
				end
				CF.profSel = #list > 0 and #list or nil
				CF:RefreshSaved()
			end,
			timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
		}
		CF.profDel = pr
		StaticPopup_Show("ENSO_DELETE_PROFILE", pr.name)
	end)
	del:SetPoint("LEFT", load, "RIGHT", 6, 0)
	local hint = Label(p, L["Guarda todo: estilo, marcos, posiciones y paneles. CARGAR recarga la interfaz."], 8)
	hint:SetPoint("TOPLEFT", 0, -48)
	self.profDD, self.profLoad, self.profDel = dd, load, del
	function CF:RefreshSaved()
		local list = HUI:SavedProfiles()
		if not list[self.profSel or 0] then self.profSel = #list > 0 and #list or nil end
		local pr = list[self.profSel or 0]
		self.profDD.text:SetText(pr and pr.name or L["Sin perfiles guardados"])
		self.profDD.text:SetTextColor(unpack(pr and C.text or C.dim))
		self.profLoad:SetAlpha(pr and 1 or 0.4)
		self.profDel:SetAlpha(pr and 1 or 0.4)
	end
	self:RefreshSaved()

	Section(p, L["DÓNDE SE GUARDA"], -64)
	local where = Label(p, L["Cuenta:     WTF\\Account\\<CUENTA>\\SavedVariables\\Enso.lua\n"] ..
		L["Personaje: WTF\\Account\\<CUENTA>\\<REINO>\\<PJ>\\SavedVariables\\Enso.lua\n"] ..
		L["Se escribe al recargar (/reload) o al salir del juego."], 8, C.text)
	where:SetPoint("TOPLEFT", 0, -82)
	where:SetJustifyH("LEFT")
	where:SetWordWrap(true)
	where:SetWidth(CW)

	Section(p, L["DISEÑO ACTIVO (POSICIÓN, ESCALA, OPACIDAD)"], -134)
	local names = {}
	for _, n in ipairs(HUI.LAYOUT_NAMES) do names[#names + 1] = { n, L["PERFIL "] .. n } end
	self.layoutChoice = Choice(p, names, 90, function() return HUI.layoutName end,
		function(v) HUI:SetLayout(v) end)
	self.layoutChoice:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -156)
	self.roleAuto = Choice(p, { { true, L["SÍ"] }, { false, "NO" } }, 70,
		function() return HUI.db.roleAuto and true or false end,
		function(v)
			HUI.db.roleAuto = v and true or false
			HUI:CheckRoleLayout()
			self.layoutChoice:Refresh()
		end)
	self.roleAuto:SetPoint("TOPLEFT", p, "TOPLEFT", 330, -156)
	local auto = Label(p, L["Cambiar de diseño al cambiar de especialización"], 8, C.text)
	auto:SetPoint("TOPLEFT", 384, -160)
	auto:SetWidth(CW - 384)
	auto:SetJustifyH("LEFT")
	auto:SetWordWrap(true)
	local autoHint = Label(p, L["DPS / Tanque usa el perfil A y Sanador el B"], 8)
	autoHint:SetPoint("TOPLEFT", 384, -184)
	autoHint:SetWidth(CW - 384)
	autoHint:SetJustifyH("LEFT")
	autoHint:SetWordWrap(true)
	self.perChar = Choice(p, { { true, L["POR PERSONAJE"] }, { false, L["COMPARTIDO (CUENTA)"] } }, 150,
		function() return HUI.char.perCharacter and true or false end,
		function(v)
			HUI.char.perCharacter = v or nil
			HUI.char.layout = v and HUI.layoutName or nil
		end)
	self.perChar:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -182)

	local cl = Label(p, L["COPIAR EL ACTIVO A:"])
	cl:SetPoint("TOPLEFT", 0, -214)
	local x = 130
	for _, n in ipairs(HUI.LAYOUT_NAMES) do
		local b = Button(p, n, 30, 20, function()
			if n == HUI.layoutName then return end
			local src, dst = HUI.layout, HUI.db.layouts[n]
			for _, k in ipairs({ "positions", "scales", "alphas", "hidden" }) do
				wipe(dst[k])
				for key, v in pairs(src[k]) do dst[k][key] = type(v) == "table" and { unpack(v) } or v end
			end
			HUI:Print(L["Perfil "] .. HUI.layoutName .. L[" copiado a "] .. n .. ".")
		end)
		b:SetPoint("TOPLEFT", x, -210)
		x = x + 34
	end
	local reset = Button(p, L["RESTABLECER EL ACTIVO"], 170, 20, function() StaticPopup_Show("ENSO_RESET_ALL") end)
	reset:SetPoint("TOPLEFT", x + 16, -210)

	Section(p, L["EXPORTAR / IMPORTAR (ESTILO + DISEÑO ACTIVO)"], -246)
	local box = CreateFrame("EditBox", nil, p)
	box:SetSize(CW, 60)
	box:SetPoint("TOPLEFT", 0, -266)
	box:SetMultiLine(true)
	box:SetAutoFocus(false)
	box:SetFont(M.font, HUI:FS(9), "")
	box:SetTextInsets(6, 6, 6, 6)
	box:SetMaxLetters(0)
	BG(box, C.bgHi)
	BD(box)
	box:SetScript("OnEscapePressed", box.ClearFocus)
	self.exportBox = box
	local exp = Button(p, L["EXPORTAR"], 100, 22, function()
		local data = { v = 1, style = HUI.db.style, layout = HUI.layout }
		box:SetText("HUI1:" .. Serialize(data))
		box:HighlightText()
		box:SetFocus()
		HUI:Print(L["Copia el texto con Ctrl+C."])
	end)
	exp:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -6)
	local imp = Button(p, L["IMPORTAR"], 100, 22, function()
		local data, err = Deserialize(box:GetText() or "")
		if not data then return HUI:Print(L["No se pudo importar: "] .. tostring(err)) end
		if type(data.style) == "table" then
			for k, v in pairs(data.style) do HUI.db.style[k] = v end
		end
		if type(data.layout) == "table" then
			for _, k in ipairs({ "positions", "scales", "alphas", "hidden" }) do
				if type(data.layout[k]) == "table" then
					wipe(HUI.layout[k])
					for key, v in pairs(data.layout[k]) do HUI.layout[k][key] = v end
				end
			end
		end
		HUI:Print(L["Perfil importado. Recarga la interfaz para aplicarlo."])
		CF:NeedReload()
	end)
	imp:SetPoint("LEFT", exp, "RIGHT", 6, 0)
	local hint = Label(p, L["Para importar: pega el texto (Ctrl+V) y pulsa IMPORTAR."], 8)
	hint:SetPoint("LEFT", imp, "RIGHT", 10, 0)
end

function CF:RefreshProfiles()
	if self.RefreshSaved then self:RefreshSaved() end
	self.layoutChoice:Refresh()
	self.roleAuto:Refresh()
	self.perChar:Refresh()
end

---------------------------------------------------------------------------
-- HELP
---------------------------------------------------------------------------
function CF:BuildHelp(p)
	Section(p, L["COMANDOS"], 0)
	-- Los básicos primero (con su texto) y después TODOS los comandos que
	-- registran los módulos (HUI:RegisterCommand), en orden alfabético.
	-- Los "|" se doblan: el juego los lee como códigos de color.
	local function Esc(t) return (tostring(t or ""):gsub("|", "||")) end
	local base = {
		{ "", "/enso", L["abrir esta configuración"] },
		{ "unlock", "/enso unlock · lock", L["modo de edición (o la tecla MOVE)"] },
		{ "reset", "/enso reset", L["restablecer el diseño activo"] },
		{ "drawer", "/enso drawer [pestaña]", L["calendario, temporizador, volumen, CPU"] },
		{ "test", "/enso test party|boss|raid", L["vistas de prueba"] },
		{ "chat", "/enso chat", L["crear pestañas Party/Whisper/Guild/Loot"] },
		{ "np", "/enso np", L["activar/desactivar placas de nombre"] },
		{ "chatfont", "/enso chatfont", L["fuente del chat HUI/Blizzard"] },
		{ "perf", "/enso perf", L["medir CPU del addon"] },
		{ "debug", "/enso debug", L["guardar diagnóstico (luego /reload)"] },
	}
	local seen, rows = { lock = true }, {}
	local npOff = HUI.db.nameplates and HUI.db.nameplates.enabled == false
	for _, e in ipairs(base) do
		seen[e[1]] = true
		if not (e[1] == "np" and npOff) then rows[#rows + 1] = { e[2], e[3] } end
	end
	local extra = {}
	for cmd, def in pairs(HUI.commands or {}) do
		if not seen[cmd] then extra[#extra + 1] = { "/enso " .. cmd, def.help or "" } end
	end
	table.sort(extra, function(x, y) return x[1] < y[1] end)
	for _, e in ipairs(extra) do rows[#rows + 1] = e end
	local CMD_W = 190
	local y = -20
	for _, r in ipairs(rows) do
		local c = Label(p, Esc(r[1]), 9, C.accent)
		c:SetPoint("TOPLEFT", 0, y)
		c:SetWidth(CMD_W - 8)
		c:SetJustifyH("LEFT")
		c:SetWordWrap(false)
		local d = Label(p, Esc(r[2]), 9, C.text)
		d:SetPoint("TOPLEFT", CMD_W, y)
		d:SetWidth(CW - CMD_W)
		d:SetJustifyH("LEFT")
		d:SetWordWrap(true)
		y = y - math.max(16, math.ceil(d:GetStringHeight()) + 4)
	end
	y = y - 16
	Section(p, L["ACERCA DE"], y)
	local v = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "Version") or "?"
	local about = Label(p, "Ensō " .. v .. L[" · antes HardwareUI · interfaz tranquila (ZEN) o con color (POP) alrededor de un círculo central · todos los derechos reservados.\n"] ..
		L["Fuentes OFL (Google Fonts) · iconos Lucide (ISC)."], 9, C.text)
	about:SetPoint("TOPLEFT", 0, y - 20)
	about:SetWidth(CW)
	about:SetJustifyH("LEFT")
	about:SetWordWrap(true)
end

---------------------------------------------------------------------------
-- CD-1 (gestor de reutilizaciones, 2026-12-22): vista previa de las filas
-- con tus hechizos de ahora, la fila elegida y los ajustes de CD-1. Qué
-- hechizos van en cada fila lo decide el gestor de Blizzard.
---------------------------------------------------------------------------
-- Botón seguro FUERA de HUB-1 (2026-12-22). Un hijo seguro vuelve protegida
-- toda la ventana y abrirla en combate da ADDON_ACTION_BLOCKED
-- (Enso_Config:Show). Este cuelga de UIParent y se coloca encima de su
-- botón solo fuera de combate y mientras el botón se ve entero en la página;
-- al entrar en combate se esconde (en PLAYER_REGEN_DISABLED todavía se puede).
function CF:FloatSecure(owner, macrotext)
	local s = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate")
	s:SetFrameStrata("FULLSCREEN_DIALOG")
	s:RegisterForClicks("AnyUp")
	s:Hide()
	local function Setup()
		s:SetAttribute("useOnKeyDown", false)
		s:SetAttribute("type", "macro")
		s:SetAttribute("macrotext", macrotext)
		s.ready = true
	end
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("PLAYER_REGEN_DISABLED")
	ev:RegisterEvent("PLAYER_REGEN_ENABLED")
	ev:SetScript("OnEvent", function(_, e)
		if e == "PLAYER_REGEN_DISABLED" then
			if s:IsShown() then s:Hide() end
		elseif not s.ready then
			Setup()
		end
	end)
	if not InCombatLockdown() then Setup() end
	s:HookScript("PreClick", function() HUI:Sound("click") end)
	s:SetScript("OnEnter", function() local fn = owner:GetScript("OnEnter") if fn then fn(owner) end end)
	s:SetScript("OnLeave", function() local fn = owner:GetScript("OnLeave") if fn then fn(owner) end end)
	-- el recorte de la página (marco con desplazamiento) que contiene el botón
	local clip = owner:GetParent()
	while clip and not clip.GetVerticalScroll do clip = clip:GetParent() end
	local function Off() if s:IsShown() and not InCombatLockdown() then s:Hide() end end
	local watch = CreateFrame("Frame", nil, owner)
	watch:SetScript("OnHide", Off)
	watch:SetScript("OnUpdate", function()
		if InCombatLockdown() or not s.ready then return end
		local l, b, w, h = owner:GetRect()
		if not l then return Off() end
		local es = owner:GetEffectiveScale()
		local x1, y1, x2, y2 = l * es, b * es, (l + w) * es, (b + h) * es
		if clip then
			local cl, cb, cw, ch = clip:GetRect()
			local ce = clip:GetEffectiveScale()
			if not cl or x1 < cl * ce - 1 or y1 < cb * ce - 1 or x2 > (cl + cw) * ce + 1 or y2 > (cb + ch) * ce + 1 then
				return Off()
			end
		end
		local us = UIParent:GetEffectiveScale()
		s:ClearAllPoints()
		s:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x1 / us, y1 / us)
		s:SetSize(w * es / us, h * es / us)
		if not s:IsShown() then s:Show() end
	end)
	return s
end

function CF:BuildCD1(d)
	local CDm = HUI.modules.Cooldowns
	if not (CDm and CDm.ROWS and CDm.holders) then
		local n = Label(d, L["CD-1 está desactivado (HUB-1 > MODULES)."], 9)
		n:SetPoint("TOPLEFT", 0, -4)
		return
	end
	self.cdSel = self.cdSel or "ess"
	self.cdRows, self.cdSliders = {}, {}
	local left = ColCard(d, L["CD-1 · FILAS"], 0, 0, COL_L, 10)
	local y = -24
	-- RECURSOS (solo ZEN y POP): su franja en la vista previa (encima de la
	-- primera fila o bajo la pila, según POSICIÓN) y su bloque debajo
	local RS = HUI.RS
	local hasRes = (RS and RS.frame and RS:Active()) and true or false
	local BOX_H = hasRes and 310 or 250
	local box = PreviewBox(d, COL_L, BOX_H)
	box:SetPoint("TOPLEFT", 0, y)
	self.cdBox = box
	-- Una franja por fila (clic = elegirla) con sus casillas
	self.cdLanes = {}
	local LANE = { ess = { 40, 56 }, uti = { 108, 44 }, buff = { 164, 40 }, bars = { 214, 26 } }
	self.cdLaneDef = LANE
	for _, r in ipairs(CDm.ROWS) do
		local ln = CreateFrame("Button", nil, box)
		ln:SetPoint("TOPLEFT", 10, -LANE[r.key][1] + 16)
		ln:SetPoint("TOPRIGHT", -10, -LANE[r.key][1] + 16)
		ln:SetHeight(LANE[r.key][2])
		ln.bg = ln:CreateTexture(nil, "BACKGROUND")
		ln.bg:SetAllPoints()
		ln.bg:SetTexture(M.white)
		ln.bg:SetVertexColor(0, 0, 0, 0.25)
		BD(ln)
		ln.name = HUI:CreateText(ln, 8, C.dim, true)
		ln.name:SetPoint("LEFT", 8, 0)
		ln.name:SetText(r.label)
		ln.tiles = {}
		ln:SetScript("OnClick", function() HUI:Sound("click") CF.cdSel = r.key CF:RefreshCD1() end)
		self.cdLanes[r.key] = ln
	end
	self.cdResLane = hasRes and self:BuildCD1ResLane(box) or nil
	y = y - BOX_H - 10
	local n = Label(d, L["Qué hechizos van en cada fila lo decide el gestor de reutilizaciones de Blizzard (Modo edición > Gestor de reutilizaciones). CD-1 no repite esa lista: toma sus iconos, los viste con el estilo y los coloca. Clic en una franja para elegir la fila."], 8)
	n:SetPoint("TOPLEFT", 0, y)
	n:SetWidth(COL_L)
	n:SetJustifyH("LEFT")
	n:SetWordWrap(true)
	y = y - 40
	local gl = Label(d, L["GESTOR DE BLIZZARD"])
	gl:SetPoint("TOPLEFT", 0, y - 4)
	local gm = Choice(d, { { true, L["ACTIVADO"] }, { false, L["DESACTIVADO"] } }, 110,
		function()
			local get = (C_CVar and C_CVar.GetCVar) or GetCVar
			return get and get("cooldownViewerEnabled") == "1"
		end,
		function(v)
			if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
			local set = (C_CVar and C_CVar.SetCVar) or SetCVar
			if set then pcall(set, "cooldownViewerEnabled", v and "1" or "0") end
		end)
	gm:SetPoint("TOPLEFT", d, "TOPLEFT", 150, y)
	self.cdRows[#self.cdRows + 1] = gm
	-- (solo llega este clic si el botón seguro no está encima: en combate)
	local ob = Button(d, L["ABRIR EL GESTOR DE BLIZZARD"], 240, 20, function() HUI:Print(L["No disponible en combate."]) end)
	ob:SetPoint("TOPLEFT", 400, y)
	CF:FloatSecure(ob, CDm.OPEN_MACRO)
	y = y - 34

	-- Derecha: la fila elegida, en tres bloques (DÓNDE VA · ICONOS · CUÁNDO SE VE)
	local right = ColCard(d, L["FILA ELEGIDA"], COL_RX, 0, COL_RW, 10)
	local ry = -24
	self.cdTitle = HUI:TacFont(Label(d, "", 12, C.accent), 14)
	self.cdTitle:SetPoint("TOPLEFT", COL_RX, ry)
	ry = ry - 22
	-- aviso en rojo: gestor apagado o fila oculta en el Modo edición
	self.cdWarn = Label(d, "", 8, { 1, 0.42, 0.42 })
	self.cdWarn:SetPoint("TOPLEFT", COL_RX, ry)
	self.cdWarn:SetWidth(COL_RW)
	self.cdWarn:SetJustifyH("LEFT")
	self.cdWarn:SetWordWrap(true)
	self.cdWarnY = ry
	self.cdBarsNote = Label(d, L["Las barras las coloca el Modo edición de Blizzard; CD-1 solo las viste con el estilo."], 8)
	self.cdBarsNote:SetWidth(COL_RW)
	self.cdBarsNote:SetJustifyH("LEFT")
	self.cdBarsNote:SetWordWrap(true)
	-- (todo lo de abajo se ancla a este marco: baja si hay aviso)
	local body = CreateFrame("Frame", nil, d)
	body:SetSize(COL_RW, 1)
	body:SetPoint("TOPLEFT", d, "TOPLEFT", COL_RX, ry)
	self.cdBody = body
	self.cdBarsNote:SetPoint("TOPLEFT", body, "TOPLEFT", 0, 0)
	local by = 0
	self.cdCtl = {}
	local function Ctl(f) self.cdCtl[#self.cdCtl + 1] = f return f end
	local function Sub(text)
		by = by - 4
		Ctl(HUI:TacFont(Label(d, text, 9, C.accent), 11)):SetPoint("TOPLEFT", body, "TOPLEFT", 0, by)
		by = by - 20
	end
	local function Sl(text, k, lo, hi, get, set)
		Ctl(Label(d, text)):SetPoint("TOPLEFT", body, "TOPLEFT", 0, by)
		local s = Slider(d, COL_RW, lo, hi, 1,
			get or function() return CDm:Opt(CF.cdSel, k) or lo end,
			set or function(v) CDm:SetOpt(CF.cdSel, k, math.floor(v + 0.5)) CF:RefreshCD1() end, "%d")
		s:SetPoint("TOPLEFT", body, "TOPLEFT", 0, by - 14)
		Ctl(s)
		self.cdSliders[#self.cdSliders + 1] = s
		by = by - 40
	end
	local function Ch(text, k, items, get, set)
		Ctl(Label(d, text)):SetPoint("TOPLEFT", body, "TOPLEFT", 0, by)
		local w = math.floor((COL_RW - 4 * (#items - 1)) / #items) - 2
		local c = Choice(d, items, w,
			get or function() return CDm:Opt(CF.cdSel, k) end,
			set or function(v) CDm:SetOpt(CF.cdSel, k, v) CF:RefreshCD1() end)
		c:SetPoint("TOPLEFT", body, "TOPLEFT", 0, by - 14)
		Ctl(c.track)
		self.cdRows[#self.cdRows + 1] = c
		by = by - 42
	end

	Sub(L["DÓNDE VA"])
	Ctl(Label(d, L["CD-1 LA COLOCA"])):SetPoint("TOPLEFT", body, "TOPLEFT", 0, by - 4)
	local mg = Choice(d, { { true, L["SÍ"] }, { false, "NO" } }, 70,
		function() return CDm:Opt(CF.cdSel, "managed") end,
		function(v) CDm:SetOpt(CF.cdSel, "managed", v) if not v then CF:NeedReload() end CF:RefreshCD1() end)
	mg:SetPoint("TOPLEFT", body, "TOPLEFT", 150, by)
	Ctl(mg.buttons[1])
	self.cdRows[#self.cdRows + 1] = mg
	by = by - 30
	Ch(L["SITIO"], nil, { { "CIRCLE", L["EN EL CÍRCULO"] }, { "FREE", L["SUELTA (MOVE)"] } },
		function() return CDm:Site(CF.cdSel) end,
		function(v) CDm:SetSite(CF.cdSel, v) CF:RefreshCD1() end)
	Ch(L["DIRECCIÓN"], "dir", { { "H", L["HORIZONTAL"] }, { "V", L["VERTICAL"] } })
	Ch(L["CRECE DESDE"], "grow", { { "CENTER", L["EL CENTRO"] }, { "LEFT", L["IZQ. / ARRIBA"] }, { "RIGHT", L["DER. / ABAJO"] } })

	Sub(L["ICONOS"])
	Sl(L["TAMAÑO"], "size", 20, 80)
	Sl(L["SEPARACIÓN"], "gap", 0, 20)
	Sl(L["POR FILA"], "perRow", 1, 20)
	Sl(L["LETRA DEL TIEMPO"], "font", 8, 28)
	Sl(L["LETRA DE CARGAS"], "chargeFont", 8, 28,
		function() return CDm:ChargeSize(CF.cdSel) end,
		function(v) CDm:SetOpt(CF.cdSel, "chargeFont", math.floor(v + 0.5)) CF:RefreshCD1() end)
	Ch(L["FORMA (AL RECARGAR)"], "shape", { { "STYLE", L["COMO STYLE"] }, { "SQUARE", L["CUADRADA"] }, { "ROUND", L["REDONDA"] } },
		nil, function(v)
			if v ~= CDm:Opt(CF.cdSel, "shape") then CDm:SetOpt(CF.cdSel, "shape", v) CF:NeedReload() end
			CF:RefreshCD1()
		end)

	Sub(L["CUÁNDO SE VE"])
	Ch(L["MOSTRAR"], "vis", { { "ALWAYS", L["SIEMPRE"] }, { "COMBAT", L["EN COMBATE"] }, { "ENEMY", L["CON ENEMIGO"] } })
	Sl(L["FUERA DE COMBATE (OPACIDAD %)"], "ooc", 0, 100)
	Ch(L["FUERA DE ALCANCE"], "range", { { "TINT", L["TINTE ROJO"] }, { "NONE", L["NADA"] } })
	Ch(L["SIN RECURSO"], "mana", { { "TINT", L["APAGADO AZUL"] }, { "NONE", L["NADA"] } })
	Ch(L["TIEMPO"], "time", { { "SEC", L["SEGUNDOS"] }, { "TENTHS", L["DÉCIMAS < 3 S"] }, { "NONE", L["SIN TIEMPO"] } })
	by = by - 4
	local cp = Ctl(Button(d, L["COPIAR ESTA FILA A LAS DEMÁS"], COL_RW, 20, function()
		if CDm:CopyRow(CF.cdSel) then CF:NeedReload() end
		HUI:Print(L["CD-1: las demás filas copian los ajustes de esta (el sitio no cambia)."])
		CF:RefreshCD1()
	end))
	cp:SetPoint("TOPLEFT", body, "TOPLEFT", 0, by)
	by = by - 28
	self.cdBodyH = -by
	-- (alto de la tarjeta con el aviso más largo posible: dos líneas)
	local WARN_H = 30
	right:SetHeight(-ry + self.cdBodyH + WARN_H + 4)
	ry = ry - self.cdBodyH - WARN_H

	-- Debajo: CD-1 entero
	ry = ry - 22
	local card2 = ColCard(d, "CD-1", COL_RX, ry, COL_RW, 10)
	local top2 = ry
	ry = ry - 24
	local all = Button(d, L["TODAS AL CÍRCULO"], COL_RW, 20, function()
		CDm:SetPlace("CIRCLE")
		CF:RefreshCD1()
	end)
	all:SetPoint("TOPLEFT", COL_RX, ry)
	ry = ry - 26
	local ph = Label(d, L["Arrastra una fila en MOVE UI y queda suelta; TODAS AL CÍRCULO las vuelve a colocar."], 8)
	ph:SetPoint("TOPLEFT", COL_RX, ry)
	ph:SetWidth(COL_RW)
	ph:SetJustifyH("LEFT")
	ph:SetWordWrap(true)
	ry = ry - 26
	Label(d, L["ESTILO (AL RECARGAR)"]):SetPoint("TOPLEFT", COL_RX, ry)
	local lk = Choice(d, { { "STYLE", L["COMO STYLE"] }, { "MINIMAL", "ZEN" }, { "TACTICAL", L["TÁCTICO"] } }, 94,
		function() return (HUI.db.cooldowns and HUI.db.cooldowns.look) or "STYLE" end,
		function(v)
			HUI.db.cooldowns = HUI.db.cooldowns or {}
			local nv = (v ~= "STYLE") and v or nil
			if nv ~= HUI.db.cooldowns.look then HUI.db.cooldowns.look = nv CF:NeedReload() end
		end)
	lk:SetPoint("TOPLEFT", d, "TOPLEFT", COL_RX, ry - 14)
	self.cdRows[#self.cdRows + 1] = lk
	ry = ry - 44
	local rs = Button(d, L["RESTABLECER CD-1"], COL_RW, 20, function()
		CDm:Reset()
		CF:RefreshCD1()
	end)
	rs:SetPoint("TOPLEFT", COL_RX, ry)
	ry = ry - 28
	card2:SetHeight(top2 - ry + 10)
	if hasRes then
		-- el bloque RECURSOS va bajo las filas; los dos recuadros de la
		-- izquierda acaban a la altura de la columna derecha
		left:SetHeight(10 - y)
		self:BuildCD1Res(d, y - 20, ry)
	else
		left:SetHeight(math.max(10 - y, 10 - ry))
	end
	-- La vista previa sigue a tus hechizos (cada segundo, solo con la página a la vista)
	local acc = 0
	box:SetScript("OnUpdate", function(_, dt)
		acc = acc + dt
		if acc < 1 then return end
		acc = 0
		CF:PaintCD1Preview()
	end)
end

function CF:PaintCD1Preview()
	local CDm = HUI.modules.Cooldowns
	if not (CDm and self.cdLanes) then return end
	local essW -- ancho de los iconos de esenciales (ANCHO = COMO LAS FILAS)
	for _, r in ipairs(CDm.ROWS) do
		local ln = self.cdLanes[r.key]
		local on = r.key == self.cdSel
		for _, l in ipairs(ln.huiBorder or {}) do l:SetVertexColor(unpack(on and C.accent or HB.line)) end
		local warned = CDm:Warn(r.key)
		local site = (not r.bars) and (CDm:Docked(r.key) and L["EN EL CÍRCULO"] or L["SUELTA"]) or L["EDIT MODE"]
		ln.name:SetText(r.label .. "  ·  " .. site)
		if warned then ln.name:SetTextColor(1, 0.42, 0.42)
		else ln.name:SetTextColor(unpack(on and C.accent or C.dim)) end
		if not r.bars then
			local icons = CDm:PreviewIcons(r.key)
			local sz = math.min(ln:GetHeight() - 8, math.floor((CDm:Opt(r.key, "size") or 36) * 0.9))
			local gap = math.max(1, math.floor((CDm:Opt(r.key, "gap") or 4) * 0.9))
			local count = #icons > 0 and #icons or math.min(CDm:Opt(r.key, "perRow") or 8, 8)
			local total = count * (sz + gap) - gap
			if r.key == "ess" then essW = total end
			local x0 = math.floor((ln:GetWidth() - total) / 2)
			for i = 1, math.max(count, #ln.tiles) do
				local t = ln.tiles[i]
				if not t and i <= count then
					t = ln:CreateTexture(nil, "ARTWORK")
					ln.tiles[i] = t
				end
				if t then
					if i <= count then
						t:ClearAllPoints()
						t:SetSize(sz, sz)
						t:SetPoint("LEFT", ln, "LEFT", x0 + (i - 1) * (sz + gap), 0)
						local tex = icons[i]
						if tex then
							t:SetTexture(tex)
							t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
							t:SetVertexColor(1, 1, 1, 1)
						else
							t:SetTexture(M.white)
							t:SetVertexColor(1, 1, 1, 0.08)
						end
						t:Show()
					else
						t:Hide()
					end
				end
			end
		end
	end
	self:PaintCD1Res(essW)
end

function CF:RefreshCD1()
	local CDm = HUI.modules.Cooldowns
	if not (CDm and self.cdLanes) then return end
	local r
	for _, rr in ipairs(CDm.ROWS) do if rr.key == self.cdSel then r = rr end end
	self.cdTitle:SetText(r and r.label or "")
	local bars = r and r.bars
	local warn = r and CDm:Warn(r.key)
	self.cdWarn:SetText(warn or "")
	self.cdWarn:SetShown(warn and true or false)
	local wh = warn and (math.ceil(self.cdWarn:GetStringHeight()) + 8) or 0
	self.cdBody:SetPoint("TOPLEFT", self.cdBody:GetParent(), "TOPLEFT", COL_RX, self.cdWarnY - wh)
	self.cdBarsNote:SetShown(bars and true or false)
	for _, f in ipairs(self.cdCtl) do f:SetShown(not bars) end
	for _, c in ipairs(self.cdRows) do c:Refresh() end
	for _, s in ipairs(self.cdSliders) do s:Refresh() end
	self:RefreshCD1Res()
	self:PaintCD1Preview()
end

---------------------------------------------------------------------------
-- RECURSOS (HUB › Cooldowns, solo ZEN y POP): sitio y aspecto de PODER y
-- RECURSO DE CLASE (Modules/Resources.lua). Se lee y escribe por RS:Cfg();
-- RS:Apply() lo recoloca y repinta en vivo (lo protegido, al salir de
-- combate).
---------------------------------------------------------------------------
local function ResSet(k, v)
	HUI.RS:Cfg()[k] = v
	HUI.RS:Apply()
	CF:RefreshCD1()
end

-- Franja de la vista previa: barra de poder y segmentos de muestra
function CF:BuildCD1ResLane(box)
	local ln = CreateFrame("Frame", nil, box)
	ln:SetHeight(52) -- (caben los dos altos al máximo: 20 + 4 + 20)
	ln.bg = ln:CreateTexture(nil, "BACKGROUND")
	ln.bg:SetAllPoints()
	ln.bg:SetTexture(M.white)
	ln.bg:SetVertexColor(0, 0, 0, 0.25)
	BD(ln)
	ln.name = HUI:CreateText(ln, 8, C.dim, true)
	ln.name:SetPoint("LEFT", 8, 0)
	ln.name:SetText(L["RECURSOS"])
	local function Tex(layer, sub)
		local t = ln:CreateTexture(nil, layer, nil, sub)
		t:SetTexture(M.white)
		return t
	end
	ln.pBg, ln.pFill = Tex("ARTWORK", 0), Tex("ARTWORK", 1)
	ln.segs = {}
	for i = 1, 10 do ln.segs[i] = Tex("ARTWORK", 1) end
	ln.text = HUI:CreateText(ln, 8, C.text, true)
	ln.text:SetPoint("CENTER", ln.pBg, "CENTER", 0, 0)
	return ln
end

-- essW: ancho de los iconos de esenciales en la vista previa
function CF:PaintCD1Res(essW)
	local ln = self.cdResLane
	if not ln then return end
	local box, cfg = self.cdBox, HUI.RS:Cfg()
	-- Las franjas: RECURSOS arriba del todo o tras las utilidades
	local top = cfg.pos ~= "BOTTOM"
	for key, def in pairs(self.cdLaneDef) do
		local row = self.cdLanes[key]
		if row then
			local shift = (top or key == "buff" or key == "bars") and 60 or 0
			local y = -def[1] + 16 - shift
			row:SetPoint("TOPLEFT", box, "TOPLEFT", 10, y)
			row:SetPoint("TOPRIGHT", box, "TOPRIGHT", -10, y)
		end
	end
	local ly = top and -24 or -144
	ln:ClearAllPoints()
	ln:SetPoint("TOPLEFT", box, "TOPLEFT", 10, ly)
	ln:SetPoint("TOPRIGHT", box, "TOPRIGHT", -10, ly)

	local w = essW or 232
	if cfg.width == "OWN" then w = math.max(40, math.min(460, (tonumber(cfg.w) or 232) * 0.9)) end
	local hp = math.max(2, tonumber(cfg.hp) or 10)
	local hc = math.max(2, tonumber(cfg.hc) or 6)
	local uf = HUI.UF
	local kind, _, max
	if uf and uf.ClassResource then kind, _, max = uf.ClassResource() end
	local n = 0
	if kind == "RUNES" then
		n = 6
	elseif kind == "POINTS" then
		n = 5
		if not (issecretvalue and issecretvalue(max)) then n = math.min(max, 10) end
	end
	local x = math.floor((ln:GetWidth() - w) / 2)
	local y = -math.floor((ln:GetHeight() - hp - (n > 0 and hc + 4 or 0)) / 2)

	-- Lo que no se dibuja en Cooldowns se ve atenuado
	local function Put(t, dx, dy, tw, th, r, g, b, a)
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT", ln, "TOPLEFT", x + dx, y + dy)
		t:SetSize(math.max(1, tw), th)
		t:SetVertexColor(r, g, b, a)
		t:Show()
	end
	-- (el sitio resuelto: con el gestor de Blizzard apagado, CD es Player)
	local RS = HUI.RS
	local pa = RS:Site("power") == "CD" and 1 or 0.3
	local ptype, token = UnitPowerType("player")
	local pc = (token and PowerBarColor[token]) or PowerBarColor[ptype] or { r = 0.3, g = 0.5, b = 1 }
	if HUI.db.style and HUI.db.style.health == "MONO" then pc = { r = 0.62, g = 0.62, b = 0.62 } end
	Put(ln.pBg, 0, 0, w, hp, 0, 0, 0, 0.6 * pa)
	Put(ln.pFill, 0, 0, w * 0.75, hp, pc.r, pc.g, pc.b, pa)
	ln.text:SetText(cfg.text == "NONE" and "" or cfg.text == "PCT" and "75%" or "75")
	ln.text:SetAlpha(pa)

	local ca = RS:Site("class") == "CD" and 1 or 0.3
	-- los colores de las barras de verdad (RS:UpdateClass)
	local cc = RS:ClassColor(kind)
	local gap = HUI.isAlegre and 3 or 2
	local sw = (w - (n - 1) * gap) / math.max(1, n)
	for i, s in ipairs(ln.segs) do
		if i <= n then
			local on = i <= math.ceil(n * 0.6)
			Put(s, (i - 1) * (sw + gap), -(hp + 4), sw, hc, on and cc[1] or 0, on and cc[2] or 0, on and cc[3] or 0, (on and 1 or 0.6) * ca)
		else
			s:Hide()
		end
	end
end

-- Bloque de ajustes: dos columnas bajo CD-1 · FILAS. bottom: hasta dónde
-- llega la columna derecha (el recuadro llega hasta ahí)
function CF:BuildCD1Res(d, y, bottom)
	local RS = HUI.RS
	local card = ColCard(d, L["RECURSOS"], 0, y, COL_L, 10)
	local W = math.floor((COL_L - 30) / 2)
	local function Sl(x, yy, text, k, lo, hi)
		local l = Label(d, text)
		l:SetPoint("TOPLEFT", x, yy)
		local s = Slider(d, W, lo, hi, 1,
			function() return RS:Cfg()[k] end,
			function(v) ResSet(k, math.floor(v + 0.5)) end, "%d")
		s:SetPoint("TOPLEFT", d, "TOPLEFT", x, yy - 14)
		self.cdSliders[#self.cdSliders + 1] = s
		return l, s
	end
	local function Ch(x, yy, text, k, items)
		Label(d, text):SetPoint("TOPLEFT", x, yy)
		local w = math.floor((W - 4 * (#items - 1)) / #items) - 2
		local c = Choice(d, items, w, function() return RS:Cfg()[k] end, function(v) ResSet(k, v) end)
		c:SetPoint("TOPLEFT", d, "TOPLEFT", x, yy - 14)
		self.cdRows[#self.cdRows + 1] = c
	end

	-- Izquierda: dónde va y cómo (ANCHO PROPIO al final: oculto no deja hueco)
	local a = y - 24
	Ch(0, a, L["PODER"], "power", { { "CD", "COOLDOWNS" }, { "PLAYER", "PLAYER" }, { "FREE", L["SUELTA"] } })
	a = a - 42
	Ch(0, a, L["RECURSO DE CLASE"], "class", { { "CD", "COOLDOWNS" }, { "CIRCLE", L["CÍRCULO"] }, { "PLAYER", "PLAYER" } })
	a = a - 40
	self.cdResHint = Label(d, L["Los puntos solo se ven con el círculo central activado."], 8)
	self.cdResHint:SetPoint("TOPLEFT", 0, a)
	a = a - 16
	Ch(0, a, L["POSICIÓN"], "pos", { { "TOP", L["ENCIMA"] }, { "BOTTOM", L["DEBAJO"] } })
	a = a - 42
	Ch(0, a, L["TEXTO"], "text", { { "NUM", L["NÚMERO"] }, { "PCT", "%" }, { "NONE", L["NADA"] } })
	a = a - 42
	Ch(0, a, L["ANCHO"], "width", { { "ROWS", L["COMO LAS FILAS"] }, { "OWN", L["PROPIO"] } })
	a = a - 42
	self.cdResW = { Sl(0, a, L["ANCHO PROPIO"], "w", 80, 500) }
	a = a - 40

	-- Derecha: altos y cuándo se ve (como las filas)
	local x, b = W + 30, y - 24
	Sl(x, b, L["ALTO DEL PODER"], "hp", 4, 20)
	b = b - 40
	Sl(x, b, L["ALTO DEL RECURSO DE CLASE"], "hc", 4, 20)
	b = b - 44
	HUI:TacFont(Label(d, L["CUÁNDO SE VE"], 9, C.accent), 11):SetPoint("TOPLEFT", x, b)
	b = b - 20
	Ch(x, b, L["MOSTRAR"], "vis", { { "ALWAYS", L["SIEMPRE"] }, { "COMBAT", L["EN COMBATE"] }, { "ENEMY", L["CON ENEMIGO"] } })
	b = b - 42
	Sl(x, b, L["FUERA DE COMBATE (OPACIDAD %)"], "ooc", 0, 100)
	b = b - 40

	card:SetHeight(y + 10 - math.min(a, b, bottom))
end

function CF:RefreshCD1Res()
	if not self.cdResLane then return end
	local cfg = HUI.RS:Cfg()
	self.cdResHint:SetShown(cfg.class == "CIRCLE")
	for _, f in ipairs(self.cdResW) do f:SetShown(cfg.width == "OWN") end
end

---------------------------------------------------------------------------
-- Ventana
---------------------------------------------------------------------------
local SECTIONS = {
	{ "GENERAL", "settings" }, { "STYLE", "palette" }, { "CHAT", "message_circle" }, { "OBJECTIVES", "scroll_text" }, { "UNIT FRAMES", "square_user" },
	{ "BARS", "layout_grid" }, { "CD-1", "clock" }, { "CONSUMABLES", "heart_pulse" }, { "MOUNTS", "tac_mount" }, { "NAMEPLATES", "map_pin" }, { "BAGS", "backpack" }, { "PANELS", "move" }, { "KEYBINDS", "keyboard" }, { "CLICK CAST", "swords" }, { "MODULES", "layers" }, { "AUTOMATION", "rotate_ccw" }, { "UTILITIES", "sparkles" }, { "PROFILES", "user" },
	{ "TOOLTIP", "message_circle" },
	{ "HELP", "book_open" },
}

-- Barra lateral agrupada (clic en el grupo = su primera página)
local NAV_GROUPS = {
	{ L["INTERFAZ"], { "GENERAL", "STYLE", "TOOLTIP", "CHAT", "OBJECTIVES", "PROFILES" } },
	{ "FRAMES", { "UNIT FRAMES", "NAMEPLATES", "BAGS", "PANELS" } },
	{ L["BARRAS Y TECLAS"], { "BARS", "CD-1", "CONSUMABLES", "MOUNTS", "KEYBINDS", "CLICK CAST" } },
	{ "EXTRAS", { "AUTOMATION", "UTILITIES", "MODULES", "HELP" } },
}
-- CL-1 (panel de clase) solo existe en Forever: su diseñador, tras BARS
if HUI.IS_FOREVER then
	table.insert(SECTIONS, 7, { "CLASS PANEL", "shield" })
	table.insert(NAV_GROUPS[3][2], 2, "CLASS PANEL")
	-- Mejoras en la subasta: tras AUTOMATION
	table.insert(SECTIONS, #SECTIONS, { "UPGRADES", "coins" })
	table.insert(NAV_GROUPS[4][2], 2, "UPGRADES")
end
-- MK-1 (Mítica+) solo existe en Retail
if not HUI.IS_FOREVER then
	table.insert(SECTIONS, #SECTIONS, { "MYTHIC+", "trophy" })
	table.insert(NAV_GROUPS[4][2], 3, "MYTHIC+") -- AUTOMATION · UTILITIES · MYTHIC+ · MODULES · HELP
end

local BUILDERS = {
	GENERAL = "BuildGeneral", STYLE = "BuildStyle", ["UNIT FRAMES"] = "BuildUnits",
	BARS = "BuildBars", CHAT = "BuildChat", CONSUMABLES = "BuildConsumables", MOUNTS = "BuildMounts", UTILITIES = "BuildUtilities", NAMEPLATES = "BuildPlates", BAGS = "BuildBags", KEYBINDS = "BuildKeybinds", ["CLICK CAST"] = "BuildClickCast", MODULES = "BuildModules",
	PROFILES = "BuildProfiles", HELP = "BuildHelp", ["MYTHIC+"] = "BuildMythic",
	OBJECTIVES = "BuildObjectives", ["CLASS PANEL"] = "BuildClassPanel", CIRCLE = "BuildCircle",
	["CD-1"] = "BuildCD1", TOOLTIP = "BuildTooltip", AUTOMATION = "BuildAuto", PANELS = "BuildPanels",
	UPGRADES = "BuildUpgrades",
}
function CF:BuildCircle(p) self:BuildCircleDesigner(p) end

function CF:Build()
	Palette()
	-- MINIMAL: el diseñador del círculo central, en su propia página tras UNIT FRAMES
	if HUI.hasCircle and not CF.circleSection then
		CF.circleSection = true
		for i, sdef in ipairs(SECTIONS) do
			if sdef[1] == "UNIT FRAMES" then table.insert(SECTIONS, i + 1, { "CIRCLE", "circle_dot" }) break end
		end
		for i, key in ipairs(NAV_GROUPS[2][2]) do
			if key == "UNIT FRAMES" then table.insert(NAV_GROUPS[2][2], i + 1, "CIRCLE") break end
		end
	end
	-- ZEN y POP: sin CX-1 no hay tecla MOUNT, así que MOUNTS no sale
	if HUI.noConsole then
		for i = #SECTIONS, 1, -1 do if SECTIONS[i][1] == "MOUNTS" then table.remove(SECTIONS, i) end end
		for _, g in ipairs(NAV_GROUPS) do
			for i = #g[2], 1, -1 do if g[2][i] == "MOUNTS" then table.remove(g[2], i) end end
		end
	end
	-- Placas propias apagadas (se usan las de MF Nameplates): sin su página
	if HUI.db.nameplates and HUI.db.nameplates.enabled == false then
		for i = #SECTIONS, 1, -1 do if SECTIONS[i][1] == "NAMEPLATES" then table.remove(SECTIONS, i) end end
		for _, g in ipairs(NAV_GROUPS) do
			for i = #g[2], 1, -1 do if g[2][i] == "NAMEPLATES" then table.remove(g[2], i) end end
		end
	end
	local f = HUI:CreatePanel("Enso_Config", UIParent, { width = W, height = H })
	HUI:RegisterSection(f, "HUB-1", "SETTINGS")
	f:SetFrameStrata("DIALOG")
	f:SetToplevel(true)
	f:SetPoint("CENTER")
	f:EnableMouse(true)
	f:SetMovable(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	f:SetClampedToScreen(true)
	f:Hide()
	tinsert(UISpecialFrames, "Enso_Config")
	self.frame = f
	-- Tamaño de la ventana: Ctrl + rueda (se guarda)
	-- Una vez (2026-12-01): HUB-1 un 20 % más grande para leerlo mejor
	if not HUI.db.configScaleV2 then
		HUI.db.configScaleV2 = true
		HUI.db.configScale = math.min(1.8, (HUI.db.configScale or 1.0) + 0.2)
	end
	-- Nunca más grande que la pantalla (la ventana es ancha: 1340 × 760)
	local function FitScale(v)
		local sw, sh = UIParent:GetWidth() or W, UIParent:GetHeight() or H
		return math.min(v, math.min(sw / W, sh / H) * 0.97)
	end
	self.FitScale = function() f:SetScale(FitScale(HUI.db.configScale or 1.2)) end
	f:SetScale(FitScale(HUI.db.configScale or 1.2))
	f:HookScript("OnShow", function() f:SetScale(FitScale(HUI.db.configScale or 1.2)) end)
	local function ScaleWheel(delta)
		local v = math.max(0.7, math.min(2.2, (HUI.db.configScale or 1.2) + delta * 0.05))
		v = math.max(0.7, FitScale(v))
		HUI.db.configScale = v
		f:SetScale(v)
	end
	f:EnableMouseWheel(true)
	f:SetScript("OnMouseWheel", function(_, delta) if IsControlKeyDown() then ScaleWheel(delta) end end)

	-- Cabecera:  ENSO / HUB-1            [MOVE UI] [DRAWER] [×]
	--            SECCIÓN
	-- Logo (H en cuña) a la izquierda del título
	-- (DUOTONO) logo · «HUB-1 ENSO» con HUB-1 del acento · buscador
	-- ancho en el centro · DRAWER · MOVE UI (contorno) · RELOAD UI (principal) · ×
	local logo = HUI:CreateLogo(f, 36)
	logo:SetPoint("TOPLEFT", 14, -10)
	local title = HUI:CreateText(f, 17, C.text, true)
	title:SetPoint("TOPLEFT", logo, "TOPRIGHT", 10, -3)
	self.title = title
	local sub = HUI:CreateText(f, 9, C.dim, true)
	sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 1, -4)
	self.subtitle = sub
	local close = Button(f, "×", 30, 30, function() f:Hide() end)
	close:SetPoint("TOPRIGHT", -14, -12)
	local reload = Button(f, "RELOAD UI", 104, 30, function() ReloadUI() end)
	reload:SetPoint("RIGHT", close, "LEFT", -8, 0)
	self.reloadButton = reload
	local move = Button(f, "MOVE UI", 92, 30, function()
		f:Hide()
		HUI:SetLocked(false)
	end)
	move:SetPoint("RIGHT", reload, "LEFT", -6, 0)
	self.moveButton = move
	local drawer = Button(f, "DRAWER", 86, 30, function() if HUI.ToggleDrawer then HUI:ToggleDrawer() end end)
	drawer:SetPoint("RIGHT", move, "LEFT", -6, 0)
	-- ESTILO: vuelve a la pantalla de elegir TÁCTICO / ALEGRE
	local lookB = Button(f, L["ESTILO"], 80, 30, function() CF:ShowLookPicker() end)
	lookB:SetPoint("RIGHT", drawer, "LEFT", -6, 0)
	self.lookButton = lookB
	-- INSTALADOR y, si hay copia, RESTAURAR DISEÑO ANTERIOR
	local installB = Button(f, L["INSTALADOR"], 106, 30, function()
		local IN = HUI.modules.Installer
		if not (IN and IN.Open) then return CF:ShowLookPicker() end
		f:Hide()
		IN:Open()
	end)
	installB:SetPoint("RIGHT", lookB, "LEFT", -6, 0)
	self.installButton = installB
	local restoreB = Button(f, L["RESTAURAR DISEÑO ANTERIOR"], 204, 30, function()
		local IN = HUI.modules.Installer
		if IN and IN.Restore then IN:Restore() end
	end)
	restoreB:SetPoint("RIGHT", installB, "LEFT", -6, 0)
	self.restoreButton = restoreB
	local hl = f:CreateTexture(nil, "BORDER")
	hl:SetTexture(M.white)
	hl:SetHeight(1)
	hl:SetPoint("TOPLEFT", 12, -HEADER_H + 4)
	hl:SetPoint("TOPRIGHT", -12, -HEADER_H + 4)
	self.headLine = hl

	-- Barra lateral: buscador + grupos
	local nav = CreateFrame("Frame", nil, f)
	nav:SetPoint("TOPLEFT", 12, -HEADER_H - 6)
	nav:SetPoint("BOTTOMLEFT", 12, 12)
	nav:SetWidth(NAV_W - 4)
	self.nav = nav
	BG(nav, HB.panel)
	BD(nav, HB.line)

	local search = CreateFrame("EditBox", nil, f)
	search:SetHeight(30)
	-- el buscador llega hasta el primer botón visible
	local function FitHeader()
		local backup = HUI.db.installBackup ~= nil
		restoreB:SetShown(backup)
		search:ClearAllPoints()
		search:SetPoint("LEFT", f, "TOPLEFT", 320, -27)
		search:SetPoint("RIGHT", backup and restoreB or installB, "LEFT", -12, 0)
	end
	f:HookScript("OnShow", FitHeader)
	FitHeader()
	search:SetAutoFocus(false)
	search:SetFont(M.font, HUI:FS(10), "")
	search:SetTextColor(unpack(C.text))
	search:SetTextInsets(12, 10, 0, 0)
	search:SetMaxLetters(30)
	BG(search, HB.input)
	BD(search, HB.line)
	local ph = HUI:CreateText(search, 10, C.dim)
	ph:SetPoint("LEFT", 12, 0)
	ph:SetText(L["Buscar cualquier ajuste"])
	search:SetScript("OnTextChanged", function(self)
		ph:SetShown(self:GetText() == "")
		CF:FilterNav(self:GetText())
	end)
	search:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
	search:SetScript("OnEnterPressed", function(self)
		self:ClearFocus()
		if CF.firstMatch then CF:Select(CF.firstMatch) end
	end)
	search:SetScript("OnHide", function(self) self:ClearFocus() end)
	self.search = search

	self.navItems, self.navGroups = {}, {}
	local ICON = {}
	for _, sd in ipairs(SECTIONS) do ICON[sd[1]] = sd[2] end
	for _, g in ipairs(NAV_GROUPS) do
		local gb = CreateFrame("Button", nil, nav)
		gb:SetSize(NAV_W - 24, 18)
		gb.text = HUI:CreateText(gb, 8, HB.secondLt, true)
		gb.text:SetPoint("LEFT", 2, 0)
		gb.text:SetText(g[1])
		gb.items = {}
		gb:SetScript("OnClick", function()
			HUI:Sound("click")
			for _, it in ipairs(gb.items) do if it:IsShown() then return CF:Select(it.name) end end
		end)
		for _, name in ipairs(g[2]) do
			-- Cada página es un botón con borde; la elegida, del acento
			local it = CreateFrame("Button", nil, nav)
			it:SetSize(NAV_W - 24, 24)
			it.bg = BG(it, HB.ctl)
			BD(it, HB.line)
			it.icon = it:CreateTexture(nil, "OVERLAY")
			it.icon:SetSize(13, 13)
			it.icon:SetPoint("LEFT", 9, 0)
			it.icon:SetTexture(HUI:IconPath(ICON[name] or "settings"))
			it.text = HUI:CreateText(it, 9, C.text, true)
			it.text:SetPoint("LEFT", 30, 0)
			it.text:SetText(name)
			it.hit = HUI:CreateLED(it, 4) -- coincidencia de búsqueda dentro de la página
			it.hit:SetPoint("RIGHT", -6, 0)
			it.hit:Hide()
			it.name = name
			it:SetScript("OnClick", function() HUI:Sound("click") CF:Select(name) end)
			it:SetScript("OnEnter", function(self) if CF.section ~= name then self.bg:SetVertexColor(unpack(HB.hover)) end end)
			it:SetScript("OnLeave", function(self) if CF.section ~= name then self.bg:SetVertexColor(unpack(HB.ctl)) end end)
			gb.items[#gb.items + 1] = it
			self.navItems[name] = it
		end
		self.navGroups[#self.navGroups + 1] = gb
	end

	-- Páginas: cada una en su área con rueda (los recuadros van detrás del contenido)
	self.pages = {}
	for _, sdef in ipairs(SECTIONS) do
		local name = sdef[1]
		local scroll = CreateFrame("ScrollFrame", nil, f)
		scroll:SetPoint("TOPLEFT", nav, "TOPRIGHT", 16, 0)
		scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -18, 44)
		local sc = CreateFrame("Frame", nil, scroll)
		sc:SetSize(W - NAV_W - 12 + 4 - 16 - 18, 10)
		scroll:SetScrollChild(sc)
		scroll:SetScript("OnSizeChanged", function(_, w) if w and w > 0 then sc:SetWidth(w) end end)
		local cards = CreateFrame("Frame", nil, sc)
		cards:SetAllPoints()
		local page = CreateFrame("Frame", nil, sc)
		page:SetPoint("TOPLEFT", CARD_PAD + 1, -12)
		page:SetPoint("TOPRIGHT", -(CARD_PAD + 1), -12)
		page:SetHeight(2000)
		page:SetFrameLevel(sc:GetFrameLevel() + 10)
		page.cardHost, page.sections, page.words = cards, {}, { name }
		page.scroll, page.scrollChild = scroll, sc
		scroll:EnableMouseWheel(true)
		scroll:SetScript("OnMouseWheel", function(self, delta)
			if IsControlKeyDown() then return ScaleWheel(delta) end
			local max = math.max(0, sc:GetHeight() - self:GetHeight())
			self:SetVerticalScroll(math.max(0, math.min(max, self:GetVerticalScroll() - delta * 48)))
			CF:UpdateScrollbar()
		end)
		scroll:Hide()
		self.pages[name] = page
	end

	-- Barra de desplazamiento fina a la derecha
	local sb = CreateFrame("Frame", nil, f)
	sb:SetPoint("TOPRIGHT", f, "TOPRIGHT", -6, -HEADER_H - 6)
	sb:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -6, 44)
	sb:SetWidth(4)
	local sbt = sb:CreateTexture(nil, "BACKGROUND")
	sbt:SetAllPoints()
	sbt:SetColorTexture(HB.line[1], HB.line[2], HB.line[3], 1)
	sb.thumb = sb:CreateTexture(nil, "ARTWORK")
	sb.thumb:SetColorTexture(HB.edge[1] + 0.12, HB.edge[2] + 0.12, HB.edge[3] + 0.14, 1)
	sb.thumb:SetWidth(4)
	self.scrollbar = sb

	for _, sdef in ipairs(SECTIONS) do
		local page = self.pages[sdef[1]]
		-- una página que falla no debe dejar HUB-1 a medias (sin pie ni
		-- selección): el error se informa y las demás se construyen
		xpcall(function() self[BUILDERS[sdef[1]]](self, page) end, geterrorhandler())
		LayoutCards(page)
		for _, sub in ipairs(page.subs or {}) do LayoutCards(sub) end
		if page.subs then
			for _, sub in ipairs(page.subs) do sub:Hide() sub.cardHost:Hide() end
			page.subs[page.tabIndex or 1]:Show()
			page.subs[page.tabIndex or 1].cardHost:Show()
			page.activeSub = page.subs[page.tabIndex or 1]
		end
		page.search = Norm(table.concat(page.words, " "))
	end

	-- Barra inferior
	-- Aviso con LED de verdad (el carácter "●" no existe en nuestras fuentes)
	local note = CreateFrame("Frame", nil, f)
	note:SetSize(260, 16)
	note:SetPoint("BOTTOMRIGHT", -22, 16)
	local nt = HUI:CreateText(note, 9, C.accent, true)
	nt:SetPoint("RIGHT")
	nt:SetText(L["HAY CAMBIOS PENDIENTES DE RECARGAR"])
	local nled = HUI:CreateLED(note, 6)
	nled:SetPoint("RIGHT", nt, "LEFT", -6, 0)
	nled:SetState("alert")
	note:Hide()
	self.reloadNote = note
	local ver = HUI:CreateText(nav, 8, C.dim)
	ver:SetPoint("BOTTOMLEFT", 10, 10)
	ver:SetPoint("BOTTOMRIGHT", -10, 10)
	ver:SetJustifyH("LEFT")
	ver:SetWordWrap(true)
	ver:SetText(L["Perfil activo: —"])
	self.footer = ver

	self:ApplyWindowLook()
	self:FilterNav("")
	self:Select("GENERAL")
	self:BuildLookPicker()
end

-- Ventana DUOTONO: fondo plano (sin grano ni degradado), título con HUB-1
-- del acento, línea de la cabecera y botones principales
function CF:ApplyWindowLook()
	local f = self.frame
	if not f then return end
	if f.huiBg then f.huiBg:SetVertexColor(unpack(HB.win)) end
	for _, t in ipairs(f.huiTactile or {}) do t:Hide() end
	EdgeColor(f, HB.line)
	local a = C.accent
	-- 2026-12-23: sin códigos (ZEN, POP, ESTELAR) solo el nombre; TÁCTICO conserva HUB-1
	if HUI.noCodes then
		self.title:SetText(HUI.isAlegre and "Ensō" or "ENSŌ")
	else
		self.title:SetText(string.format("|cff%02x%02x%02xHUB-1|r  ENSŌ", math.floor(a[1] * 255), math.floor(a[2] * 255), math.floor(a[3] * 255)))
	end
	if not self.verText then
		local GM = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
		local v = GM and GM(ADDON, "Version")
		self.verText = (v and ("v" .. v .. " · ") or "") .. (HUI.IS_FOREVER and "WOW FOREVER" or "RETAIL")
	end
	self.headLine:SetVertexColor(unpack(HB.line))
	self.reloadButton:SetPrimary()
	self.moveButton:SetOutline()
	if self.lookButton then self.lookButton:SetOutline() end
	if self.installButton then self.installButton:SetOutline() self.restoreButton:SetOutline() end
end

---------------------------------------------------------------------------
-- Elegir ESTILO (TÁCTICO / ALEGRE): pantalla sobre HUB-1. Sale con el
-- botón ESTILO de la cabecera (la primera entrada abre el instalador).
-- Las vistas previas se dibujan con texturas (no dependen del estilo actual).
---------------------------------------------------------------------------
local TEXP = M.path .. [[Textures\]]
local function PTex(parent, layer, file, col, w, h)
	local t = parent:CreateTexture(nil, layer or "ARTWORK")
	t:SetTexture(file or M.white)
	if col then t:SetVertexColor(col[1], col[2], col[3], col[4] or 1) end
	if w then t:SetSize(w, h or w) end
	return t
end
local function PFont(fs, file, size)
	local old, _, flags = fs:GetFont()
	if not fs:SetFont(file, size, "") then fs:SetFont(old or M.font, size, flags or "") end
end

-- Vista TÁCTICA: rombo, barras rectas, LEDs cuadrados, MAYÚSCULAS
local function PreviewTactical(box)
	local OR, CL = { 1, 0.52, 0.10 }, { 0.25, 0.78, 0.92 }
	local d1 = PTex(box, "ARTWORK", TEXP .. "diamond.tga", OR, 76)
	d1:SetPoint("LEFT", 26, 0)
	local d2 = PTex(box, "ARTWORK", TEXP .. "diamond.tga", { 0.06, 0.06, 0.07 }, 68)
	d2:SetDrawLayer("ARTWORK", 1)
	d2:SetPoint("CENTER", d1)
	local d3 = PTex(box, "ARTWORK", TEXP .. "diamond.tga", CL, 54)
	d3:SetDrawLayer("ARTWORK", 2)
	d3:SetPoint("CENTER", d1)
	local x0 = 122
	local name = box:CreateFontString(nil, "OVERLAY")
	PFont(name, M.fontBold, 14)
	name:SetTextColor(OR[1], OR[2], OR[3])
	name:SetPoint("TOPLEFT", box, "TOPLEFT", x0, -44)
	name:SetText("ENSŌ  ·  80")
	for i = 1, 3 do
		local led = PTex(box, "OVERLAY", nil, i == 1 and OR or (i == 2 and { 0.29, 0.85, 0.36 } or { 0.25, 0.26, 0.3 }), 7)
		led:SetPoint("TOPRIGHT", box, "TOPRIGHT", -26 - (3 - i) * 12, -48)
	end
	local hb = PTex(box, "ARTWORK", nil, { 0.04, 0.04, 0.05 }, 224, 20)
	hb:SetPoint("TOPLEFT", box, "TOPLEFT", x0, -66)
	local hf = PTex(box, "ARTWORK", TEXP .. [[Bars\bevel.tga]], { 0.29, 0.75, 0.33 }, 224 * 0.72, 20)
	hf:SetDrawLayer("ARTWORK", 1)
	hf:SetPoint("TOPLEFT", hb)
	local ht = box:CreateFontString(nil, "OVERLAY")
	PFont(ht, M.fontBold, 11)
	ht:SetPoint("RIGHT", hb, "RIGHT", -6, 0)
	ht:SetText("72%")
	local pb = PTex(box, "ARTWORK", nil, { 0.04, 0.04, 0.05 }, 224, 7)
	pb:SetPoint("TOPLEFT", hb, "BOTTOMLEFT", 0, -4)
	local pf = PTex(box, "ARTWORK", nil, { 0.22, 0.47, 0.96 }, 224 * 0.55, 7)
	pf:SetDrawLayer("ARTWORK", 1)
	pf:SetPoint("TOPLEFT", pb)
	local tag = box:CreateFontString(nil, "OVERLAY")
	PFont(tag, M.font, 9)
	tag:SetTextColor(0.55, 0.56, 0.62)
	tag:SetPoint("TOPLEFT", pb, "BOTTOMLEFT", 0, -8)
	tag:SetText(HUI:ShowLabel("UF-1") .. "  ·  MAGE  ·  ONLINE")
end

-- Vista ALEGRE: retrato redondo con anillo, barras en cápsula con brillo,
-- insignia de nivel dorada y letra Nunito
local function PreviewAlegre(box)
	local CL, VI, GO = { 0.25, 0.78, 0.92 }, { 0.56, 0.46, 1.0 }, { 0.96, 0.77, 0.26 }
	local NUN = M.path .. [[Fonts\Nunito-ExtraBold.ttf]]
	local r1 = PTex(box, "ARTWORK", TEXP .. "port_circle.tga", CL, 78)
	r1:SetPoint("LEFT", 24, 0)
	local r2 = PTex(box, "ARTWORK", TEXP .. "port_circle.tga", { 0.055, 0.058, 0.085 }, 70)
	r2:SetDrawLayer("ARTWORK", 1)
	r2:SetPoint("CENTER", r1)
	local r3 = PTex(box, "ARTWORK", TEXP .. "port_circle.tga", { 0.36, 0.30, 0.70 }, 62)
	r3:SetDrawLayer("ARTWORK", 2)
	r3:SetPoint("CENTER", r1)
	local lv = PTex(box, "OVERLAY", nil, GO, 30, 16)
	HUI:Slice(lv, "round_s_fill.tga", 8)
	lv:SetVertexColor(GO[1], GO[2], GO[3])
	lv:SetPoint("CENTER", r1, "BOTTOM", 0, 4)
	local lt = box:CreateFontString(nil, "OVERLAY", nil, 7)
	PFont(lt, NUN, 10)
	lt:SetTextColor(0.15, 0.10, 0.02)
	lt:SetPoint("CENTER", lv, "CENTER", 0, 0)
	lt:SetText("80")
	local x0 = 122
	local name = box:CreateFontString(nil, "OVERLAY")
	PFont(name, NUN, 15)
	name:SetTextColor(1, 1, 1)
	name:SetPoint("TOPLEFT", box, "TOPLEFT", x0, -42)
	name:SetText("Ensō")
	local function Pill(y, h, col, frac)
		local fr = CreateFrame("Frame", nil, box)
		fr:SetSize(224, h)
		fr:SetPoint("TOPLEFT", box, "TOPLEFT", x0, y)
		local m = fr:CreateMaskTexture()
		m:SetTexture(TEXP .. "pill.tga", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		m:SetAllPoints(fr)
		local bg = PTex(fr, "BACKGROUND", nil, { 0.055, 0.058, 0.085 })
		bg:SetAllPoints(fr)
		bg:AddMaskTexture(m)
		local fill = PTex(fr, "ARTWORK", TEXP .. [[Bars\gloss.tga]], col, 224 * frac, h)
		fill:SetPoint("TOPLEFT")
		fill:AddMaskTexture(m)
		return fr
	end
	local hb = Pill(-64, 20, { 0.35, 0.85, 0.45 }, 0.72)
	local ht = hb:CreateFontString(nil, "OVERLAY")
	PFont(ht, NUN, 11)
	ht:SetPoint("RIGHT", hb, "RIGHT", -10, 0)
	ht:SetText("72%")
	Pill(-89, 9, VI, 0.55)
	for i = 1, 4 do
		local pip = PTex(box, "OVERLAY", TEXP .. "port_circle.tga", i <= 3 and GO or { 0.25, 0.26, 0.34 }, 11)
		pip:SetPoint("TOPLEFT", box, "TOPLEFT", x0 + (i - 1) * 16, -106)
	end
end

-- Vista ESTELAR: retrato redondo con aro cian y arco dorado de élite,
-- carcasa de esquinas cortadas, vida roja y recurso ámbar
local function PreviewEstelar(box)
	local CY, AM, NV = { 0.235, 0.784, 1.0 }, { 0.94, 0.65, 0.23 }, { 0.024, 0.063, 0.110 }
	local RAJ = M.path .. [[Fonts\Rajdhani-Bold.ttf]]
	local arc = PTex(box, "ARTWORK", TEXP .. [[Estelar\arc_elite.tga]], nil, 118)
	arc:SetTexCoord(1, 0, 0, 1)
	arc:SetPoint("CENTER", box, "LEFT", 62, 0)
	local r1 = PTex(box, "ARTWORK", TEXP .. "port_circle.tga", CY, 76)
	r1:SetDrawLayer("ARTWORK", 1)
	r1:SetPoint("CENTER", arc)
	local r2 = PTex(box, "ARTWORK", TEXP .. "port_circle.tga", NV, 72)
	r2:SetDrawLayer("ARTWORK", 2)
	r2:SetPoint("CENTER", arc)
	local r3 = PTex(box, "ARTWORK", TEXP .. "port_circle.tga", { 0.20, 0.25, 0.34 }, 60)
	r3:SetDrawLayer("ARTWORK", 3)
	r3:SetPoint("CENTER", arc)
	local x0 = 122
	local house = CreateFrame("Frame", nil, box)
	house:SetPoint("TOPLEFT", box, "TOPLEFT", x0 - 8, -36)
	house:SetSize(240, 84)
	local hf = PTex(house, "BACKGROUND", nil, NV)
	hf:SetAllPoints()
	HUI:Slice(hf, "cham_fill.tga", 16)
	hf:SetVertexColor(NV[1], NV[2], NV[3], 1)
	local he = PTex(house, "BORDER", nil, CY)
	he:SetAllPoints()
	HUI:Slice(he, "cham_edge.tga", 16)
	he:SetVertexColor(CY[1], CY[2], CY[3], 1)
	local name = house:CreateFontString(nil, "OVERLAY")
	PFont(name, RAJ, 16)
	name:SetTextColor(0.91, 0.96, 1)
	name:SetPoint("TOPLEFT", house, "TOPLEFT", 10, -8)
	name:SetText("ENSŌ")
	local cls = house:CreateFontString(nil, "OVERLAY")
	PFont(cls, RAJ, 11)
	cls:SetTextColor(CY[1], CY[2], CY[3])
	cls:SetPoint("LEFT", name, "RIGHT", 8, -1)
	cls:SetText("MAGE · 80")
	local hb = PTex(house, "ARTWORK", nil, { 0.05, 0.02, 0.02 }, 220, 18)
	hb:SetPoint("TOPLEFT", house, "TOPLEFT", 10, -32)
	local fill = PTex(house, "ARTWORK", TEXP .. [[Bars\soft.tga]], { 0.84, 0.16, 0.13 }, 220 * 0.72, 18)
	fill:SetDrawLayer("ARTWORK", 1)
	fill:SetPoint("TOPLEFT", hb)
	local ht = house:CreateFontString(nil, "OVERLAY")
	PFont(ht, RAJ, 12)
	ht:SetPoint("RIGHT", hb, "RIGHT", -6, 0)
	ht:SetText("72%")
	local pb = PTex(house, "ARTWORK", nil, { 0.06, 0.05, 0.02 }, 200, 6)
	pb:SetPoint("TOPLEFT", hb, "BOTTOMLEFT", 0, -5)
	local pf = PTex(house, "ARTWORK", nil, AM, 200 * 0.6, 6)
	pf:SetDrawLayer("ARTWORK", 1)
	pf:SetPoint("TOPLEFT", pb)
	local tag = box:CreateFontString(nil, "OVERLAY")
	PFont(tag, RAJ, 11)
	tag:SetTextColor(AM[1], AM[2], AM[3])
	tag:SetPoint("TOPLEFT", house, "BOTTOMLEFT", 10, -10)
	tag:SetText(HUI:ShowLabel("UF-2") .. "  ·  " .. L["ÉLITE"])
end

-- Vista MINIMAL: UF juntos separados por el círculo central, barras finas,
-- texto blanco con borde negro y sin cajas
local function PreviewMinimal(box)
	local BAR = M.path .. [[Fonts\BarlowCondensed-SemiBold.ttf]]
	local ring = PTex(box, "ARTWORK", TEXP .. [[Minimal\ring.tga]], { 1, 1, 1, 0.22 }, 64)
	ring:SetPoint("CENTER", box, "CENTER", 0, -4)
	local arc = PTex(box, "ARTWORK", TEXP .. [[Minimal\ring.tga]], { 0.95, 0.76, 0.31, 1 }, 64)
	arc:SetDrawLayer("ARTWORK", 1)
	arc:SetPoint("CENTER", ring)
	arc:SetTexCoord(0, 0.5, 0, 1)
	arc:SetSize(32, 64)
	arc:ClearAllPoints()
	arc:SetPoint("RIGHT", ring, "CENTER", 0, 0)
	local disc = PTex(box, "ARTWORK", TEXP .. "port_circle.tga", { 0.05, 0.055, 0.07, 0.9 }, 42)
	disc:SetDrawLayer("ARTWORK", 2)
	disc:SetPoint("CENTER", ring)
	local ico = PTex(box, "OVERLAY", HUI:IconPath("swords"), { 1, 1, 1 }, 22)
	ico:SetPoint("CENTER", ring)
	for i = 1, 5 do
		local a = math.rad(90 + 36 - (i - 1) * 18)
		local p = PTex(box, "OVERLAY", TEXP .. "port_circle.tga", i <= 3 and { 0.96, 0.77, 0.30 } or { 0, 0, 0, 0.8 }, 7)
		p:SetPoint("CENTER", ring, "CENTER", 40 * math.cos(a), 40 * math.sin(a))
	end
	local function Side(dir, name, hp, col, frac)
		local x = dir * 40
		local bar = PTex(box, "ARTWORK", nil, { 0, 0, 0, 0.6 }, 92, 6)
		bar:SetPoint(dir < 0 and "RIGHT" or "LEFT", ring, "CENTER", x, 0)
		local fill = PTex(box, "ARTWORK", nil, col, 92 * frac, 6)
		fill:SetDrawLayer("ARTWORK", 1)
		fill:SetPoint(dir < 0 and "LEFT" or "RIGHT", bar)
		local pw = PTex(box, "ARTWORK", nil, { 0.29, 0.55, 1 }, 92, 2)
		pw:SetPoint("TOP", bar, "BOTTOM", 0, -3)
		local n = box:CreateFontString(nil, "OVERLAY")
		n:SetFont(BAR, 13, "OUTLINE")
		n:SetPoint(dir < 0 and "BOTTOMLEFT" or "BOTTOMRIGHT", bar, dir < 0 and "TOPLEFT" or "TOPRIGHT", 0, 4)
		n:SetText(name)
		local v = box:CreateFontString(nil, "OVERLAY")
		v:SetFont(BAR, 12, "OUTLINE")
		v:SetPoint(dir < 0 and "BOTTOMRIGHT" or "BOTTOMLEFT", bar, dir < 0 and "TOPRIGHT" or "TOPLEFT", 0, 4)
		v:SetText(hp)
	end
	Side(-1, "Ensō  80", "692K", { 0.96, 0.55, 0.73 }, 0.93)
	Side(1, "Dummy  80", "4.5M", { 0.85, 0.36, 0.36 }, 0.64)
	local cast = box:CreateFontString(nil, "OVERLAY")
	cast:SetFont(BAR, 12, "OUTLINE")
	cast:SetPoint("TOP", ring, "BOTTOM", 0, -4)
	cast:SetText("DIVINE TOLL")
end

-- (el instalador, Modules/Installer.lua, reutiliza las de ZEN y POP)
CF.LOOK_PREVIEWS = { MINIMAL = PreviewMinimal, ALEGRE = PreviewAlegre }

-- ZEN (MINIMAL) y POP (ALEGRE). TÁCTICO y ESTELAR, congelados (2026-12-22):
-- sus vistas previas siguen aquí por si vuelven; basta con añadirlos a la lista.
local LOOKS = {
	{ key = "MINIMAL", title = "ZEN", preview = PreviewMinimal,
	  desc = "Moderno y limpio: sin cajas en el HUD, texto blanco con borde negro, barras finas y un círculo central entre tu marco y el del objetivo que muestra lo que lanzas." },
	{ key = "ALEGRE", title = "POP", preview = PreviewAlegre,
	  desc = "Colores vivos: barras en cápsula con brillo, retratos redondos con anillo de clase, esquinas suaves y letra Nunito." },
}

function CF:BuildLookPicker()
	local f = self.frame
	local ov = CreateFrame("Frame", nil, f)
	ov:SetAllPoints(f)
	ov:SetFrameLevel(f:GetFrameLevel() + 60)
	ov:EnableMouse(true)
	ov:EnableMouseWheel(true)
	ov:SetScript("OnMouseWheel", function() end)
	ov:Hide()
	self.lookPicker = ov
	local bg = BG(ov, HB.win)
	bg:SetVertexColor(HB.win[1], HB.win[2], HB.win[3], 1)
	BD(ov, HB.line)

	local t = HUI:CreateText(ov, 20, C.text, true)
	t:SetPoint("TOP", 0, -64)
	t:SetText(L["ELIGE TU ESTILO"])
	local st = HUI:CreateText(ov, 10, C.dim)
	st:SetPoint("TOP", t, "BOTTOM", 0, -10)
	st:SetText(L["Cambia el aspecto de toda la interfaz. Puedes volver a elegir cuando quieras con el botón ESTILO."])

	ov.cards = {}
	local CWD, CHT, GAP = 400, 400, 28
	-- las tarjetas se ajustan al ancho de la ventana
	local fw = f:GetWidth() or 0
	if fw > 0 then CWD = math.max(300, math.min(400, math.floor((fw - 60 - GAP * (#LOOKS - 1)) / #LOOKS))) end
	for i, lk in ipairs(LOOKS) do
		local c = CreateFrame("Button", nil, ov)
		c:SetSize(CWD, CHT)
		c:SetPoint("TOP", ov, "TOP", (i - (#LOOKS + 1) / 2) * (CWD + GAP), -140)
		c.bg = BG(c, HB.panel)
		BD(c, HB.line)
		c.key = lk.key
		local box = CreateFrame("Frame", nil, c)
		box:SetPoint("TOPLEFT", 18, -18)
		box:SetPoint("TOPRIGHT", -18, -18)
		box:SetHeight(180)
		BG(box, HB.input)
		-- la vista previa se dibuja a su tamaño de diseño (tarjeta de 400) y
		-- se encoge para caber; lo que sobre se recorta en el recuadro
		box:SetClipsChildren(true)
		local stage = CreateFrame("Frame", nil, box)
		stage:SetSize(364, 180)
		local sc = math.min(1, (CWD - 36) / 364)
		stage:SetScale(sc)
		stage:SetPoint("CENTER", box, "CENTER", 0, 0)
		lk.preview(stage)
		c.title = HUI:CreateText(c, 18, C.text, true)
		c.title:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 4, -20)
		c.title:SetText(L[lk.title])
		c.cur = HUI:CreateText(c, 9, C.dim, true)
		c.cur:SetPoint("LEFT", c.title, "RIGHT", 10, 0)
		c.cur:SetText("· " .. L["ACTUAL"])
		local d = HUI:CreateText(c, 11, C.dim)
		d:SetPoint("TOPLEFT", c.title, "BOTTOMLEFT", 0, -12)
		d:SetWidth(CWD - 44)
		d:SetWordWrap(true)
		d:SetJustifyH("LEFT")
		d:SetText(L[lk.desc])
		c.mark = PTex(c, "OVERLAY", TEXP .. "port_circle.tga", nil, 16)
		c.mark:SetPoint("TOPRIGHT", -18, -(18 + 180 + 22))
		c:SetScript("OnClick", function() HUI:Sound("click") ov.sel = lk.key CF:RefreshLookPicker() end)
		c:SetScript("OnDoubleClick", function() ov.sel = lk.key ov.go:Click() end)
		c:SetScript("OnEnter", function(self) if ov.sel ~= self.key then EdgeColor(self, HB.edge) end end)
		c:SetScript("OnLeave", function() CF:RefreshLookPicker() end)
		ov.cards[i] = c
	end

	local go = Button(ov, L["CONTINUAR"], 180, 34, function()
		local changed = HUI:SetLook(ov.sel or "MINIMAL")
		if not changed then ov:Hide() end
	end)
	go:SetPoint("TOP", ov, "TOP", 98, -140 - CHT - 30)
	go:SetPrimary()
	ov.go = go
	local later = Button(ov, L["MÁS TARDE"], 180, 34, function() ov:Hide() end)
	later:SetPoint("RIGHT", go, "LEFT", -16, 0)
	later:SetOutline()
	ov.later = later
	local note = HUI:CreateText(ov, 9, C.dim)
	note:SetPoint("TOP", ov, "TOP", 0, -140 - CHT - 80)
	note:SetText(L["Al cambiar de estilo se recarga la interfaz. Tus colores, fuente y barras de cada estilo se guardan por separado."])

	-- primera entrada (sin estilo): el instalador en vez de la configuración
	f:HookScript("OnShow", function()
		if HUI.db.style.look then return end
		-- sin el instalador (no cargó), el selector de estilo de siempre
		local IN = HUI.modules.Installer
		if not (IN and IN.Open) then return CF:ShowLookPicker() end
		f:Hide()
		IN:Open()
	end)
end

function CF:ShowLookPicker()
	local ov = self.lookPicker
	if not ov then return end
	ov.sel = HUI.db.style.look or ov.sel or "MINIMAL"
	-- un estilo congelado no tiene tarjeta: se propone ZEN
	if ov.sel ~= "MINIMAL" and ov.sel ~= "ALEGRE" then ov.sel = "MINIMAL" end
	if self.frame and not self.frame:IsShown() then HUI:ToggleConfig() end
	ov:Show()
	self:RefreshLookPicker()
end

function CF:RefreshLookPicker()
	local ov = self.lookPicker
	if not ov then return end
	local cur = HUI.db.style.look
	for _, c in ipairs(ov.cards) do
		local on = ov.sel == c.key
		c.bg:SetVertexColor(unpack(on and { C.accent[1] * 0.22 + HB.panel[1] * 0.78, C.accent[2] * 0.22 + HB.panel[2] * 0.78,
			C.accent[3] * 0.22 + HB.panel[3] * 0.78, 1 } or HB.panel))
		EdgeColor(c, on and C.accent or HB.line)
		c.title:SetTextColor(unpack(on and C.accent or C.text))
		c.cur:SetShown(cur == c.key)
		c.mark:SetVertexColor(unpack(on and C.accent or HB.edge))
	end
	ov.later:SetShown(true)
end

-- Coloca grupos y páginas de la barra lateral; con texto, solo lo que coincide
function CF:FilterNav(q)
	q = Norm(q or ""):gsub("^%s+", ""):gsub("%s+$", "")
	local y = -10
	self.firstMatch = nil
	for _, gb in ipairs(self.navGroups) do
		local any = false
		for _, it in ipairs(gb.items) do
			local page = self.pages[it.name]
			local inName = Norm(it.name):find(q, 1, true)
			local inPage = page.search and page.search:find(q, 1, true)
			local show = q == "" or inName or inPage
			it:SetShown(show and true or false)
			it:SetHeight(24)
			it.hit:SetShown(q ~= "" and inPage and true or false)
			if show then any = true end
		end
		gb:SetShown(any)
		if any then
			gb:ClearAllPoints()
			gb:SetPoint("TOPLEFT", 12, y)
			y = y - 20
			for _, it in ipairs(gb.items) do
				if it:IsShown() then
					it:ClearAllPoints()
					it:SetPoint("TOPLEFT", 12, y)
					y = y - 27
					self.firstMatch = self.firstMatch or it.name
				end
			end
			y = y - 6
		end
	end
	self:FitNav()
end

-- La barra lateral deja libres los 32 px del pie. Solo si la última fila lo
-- pisaría se juntan las filas; si cabe, queda como está.
function CF:FitNav()
	local groups, rows = 0, 0
	for _, gb in ipairs(self.navGroups) do
		if gb:IsShown() then groups = groups + 1 end
		for _, it in ipairs(gb.items) do if it:IsShown() then rows = rows + 1 end end
	end
	local limit = H - HEADER_H - 18 - 32
	if rows == 0 or 4 + 26 * groups + 27 * (rows - 1) + 24 <= limit then return end
	local pitch = math.floor((limit - 2 - 26 * groups) / rows)
	local y = -10
	for _, gb in ipairs(self.navGroups) do
		if gb:IsShown() then
			gb:SetPoint("TOPLEFT", 12, y)
			y = y - 20
			for _, it in ipairs(gb.items) do
				if it:IsShown() then
					it:SetPoint("TOPLEFT", 12, y)
					it:SetHeight(pitch - 2)
					y = y - pitch
				end
			end
			y = y - 6
		end
	end
end

function CF:UpdateScrollbar()
	local page = self.pages[self.section]
	local sb = self.scrollbar
	if not (page and sb) then return end
	local scroll, sc = page.scroll, page.scrollChild
	local view, total = scroll:GetHeight(), sc:GetHeight()
	if not view or view <= 0 or total <= view + 1 then sb:Hide() return end
	sb:Show()
	local h = sb:GetHeight()
	local th = math.max(20, h * view / total)
	local frac = scroll:GetVerticalScroll() / (total - view)
	sb.thumb:ClearAllPoints()
	sb.thumb:SetPoint("TOP", sb, "TOP", 0, -(h - th) * frac)
	sb.thumb:SetHeight(th)
end

function CF:Select(name)
	if not self.pages[name] then name = "GENERAL" end
	self.section = name
	for n, page in pairs(self.pages) do page.scroll:SetShown(n == name) end
	for n, it in pairs(self.navItems) do
		local sel = n == name
		it.bg:SetVertexColor(unpack(sel and SEL or HB.ctl))
		EdgeColor(it, sel and C.accent or HB.line)
		it.text:SetTextColor(unpack(sel and SelText() or C.text))
		it.icon:SetVertexColor(unpack(sel and SelText() or C.dim))
	end
	self.subtitle:SetText(name .. "   ·   " .. (self.verText or ""))
	if name == "GENERAL" then self:RefreshGeneral()
	elseif name == "STYLE" then self:RefreshStyle()
	elseif name == "UNIT FRAMES" then self:RefreshUnits()
	elseif name == "BARS" then self:RefreshBars()
	elseif name == "CLASS PANEL" then self:RefreshClassPanel()
	elseif name == "CIRCLE" then self:RefreshCircleDesigner()
	elseif name == "CD-1" then self:RefreshCD1()
	elseif name == "CHAT" then self:RefreshChat()
	elseif name == "CONSUMABLES" then self:RefreshConsumables()
	elseif name == "MOUNTS" then self:RefreshMounts()
	elseif name == "UTILITIES" then self:RefreshUtilities()
	elseif name == "AUTOMATION" then self:RefreshAuto()
	elseif name == "TOOLTIP" then self:RefreshTooltip()
	elseif name == "PANELS" then self:RefreshPanels()
	elseif name == "NAMEPLATES" then self:RefreshPlates()
	elseif name == "BAGS" then self:RefreshBags()
	elseif name == "KEYBINDS" then self:RefreshKeybinds()
	elseif name == "CLICK CAST" then self:RefreshClickCast(true)
	elseif name == "MYTHIC+" then self:RefreshMythic()
	elseif name == "UPGRADES" then self:RefreshUpgrades()
	elseif name == "OBJECTIVES" then self:RefreshObjectives()
	elseif name == "MODULES" then self:RefreshModules()
	elseif name == "PROFILES" then self:RefreshProfiles() end
	self.footer:SetText(L["Perfil activo: "] .. (HUI.layoutName or "A") ..
		(HUI.char.perCharacter and L[" (por personaje)"] or L[" (cuenta)"]))
	local page = self.pages[name]
	page.scroll:SetVerticalScroll(0)
	FitPage(page)
	C_Timer.After(0, function() FitPage(page) CF:UpdateScrollbar() end)
	self:UpdateScrollbar()
end

function HUI:ToggleConfig(section)
	local f = CF.frame
	if not f then return end
	if f:IsShown() and not section then f:Hide() return end
	if Enso_Drawer and Enso_Drawer:IsShown() then Enso_Drawer:Hide() end
	-- Red de seguridad: si algo seguro quedara dentro, en combate no se abre
	if InCombatLockdown() and f:IsProtected() then return HUI:Print(L["No disponible en combate."]) end
	f:Show()
	f:Raise()
	HUI:Sound("open")
	CF:Select(section or CF.section or "GENERAL")
end

---------------------------------------------------------------------------
-- Clic derecho sobre un panel → HUB-1 en la página de sus ajustes.
-- SOLO en modo MOVE: lo atiende la capa de cada panel (Core.lua
-- MakeMovable → HUI:OpenSettingsFor). Fuera de MOVE el clic derecho no hace
-- nada nuestro (menú de unidad, chat, cámara... siguen como siempre).
---------------------------------------------------------------------------
local PAGE_BY_KEY = {
	console = "BARS", stance = "BARS", pet = "BARS", menu = "BARS", classpanel = "CLASS PANEL",
	consumables = "CONSUMABLES",
	unitframes = "UNIT FRAMES", ufplayer = "UNIT FRAMES", uftarget = "UNIT FRAMES", ufcircle = "CIRCLE", unittot = "UNIT FRAMES", unitpet = "UNIT FRAMES", party = "UNIT FRAMES",
	bosses = "UNIT FRAMES", raid20 = "UNIT FRAMES", raid40 = "UNIT FRAMES", unitfocus = "UNIT FRAMES",
	databar = "GENERAL", meter = "UTILITIES", meter2 = "UTILITIES", tooltip = "TOOLTIP", mythic = "MYTHIC+", cxmap = "BARS",
	lootroll = "UTILITIES", mirrortimer = "UTILITIES", friendtoast = "UTILITIES",
	qolstats = "UTILITIES", qolrange = "UTILITIES", qoldeaths = "UTILITIES",
}
-- Paneles sin soporte movible (los registra su módulo por nombre)
local PAGE_BY_NAME = { Enso_Chat = "CHAT", Enso_Inventory = "BAGS", Enso_Bank = "BAGS" }

function CF:PageFor(f)
	local key = f.huiKey
	if key then
		-- EX-n: soporte "barN" (EX-2 / EX-4 se llaman "side" / "side2")
		local bar = (key == "side" and "bar4") or (key == "side2" and "bar6") or (key:match("^bar%d+$") and key)
		if bar then return "BARS", bar end
		if key:match("^cast_") then return "UNIT FRAMES" end
		if key:match("^cd1") then return "CD-1" end
		if PAGE_BY_KEY[key] then return PAGE_BY_KEY[key] end
	end
	return PAGE_BY_NAME[f:GetName() or ""] or "MODULES"
end

-- Modo mover: clic derecho en la capa de un panel (Core.lua MakeMovable)
function HUI:OpenSettingsFor(frame) CF:OpenFor(frame) end

-- Pestaña de la página para algunos paneles (y qué marco elegir en ella)
local TAB_BY_KEY = { databar = 2, unitframes = 1, ufplayer = 1, uftarget = 1, party = 2, raid20 = 2, raid40 = 2,
	unittot = 3, unitpet = 3, unitfocus = 3, bosses = 3, cast_player = 4, cast_target = 4, cast_focus = 4 }
local GD_KIND_BY_KEY = { party = { "gd", "party" }, raid20 = { "gd", "20" }, raid40 = { "gd", "40" },
	unittot = { "om", "tot" }, unitpet = { "om", "pet" }, unitfocus = { "om", "focus" }, bosses = { "om", "boss" },
	cast_player = { "cb", "cast_player" }, cast_target = { "cb", "cast_target" }, cast_focus = { "cb", "cast_focus" } }

function CF:OpenFor(panel)
	local page, bar = self:PageFor(panel)
	if bar then self.selBar = bar end
	local key = panel.huiKey
	local mk = key and GD_KIND_BY_KEY[key]
	if mk and self.mdes and self.mdes[mk[1]] then self.mdes[mk[1]].kind = mk[2] end
	if key == "ufplayer" or key == "uftarget" then self.ufdUnit = (key == "uftarget") and "target" or "player" end
	HUI:ToggleConfig(page)
	local pg = self.pages and self.pages[page]
	local tab = key and TAB_BY_KEY[key]
	if pg and pg.subs and tab and pg.subs[tab] then
		self:SelectTab(pg, tab)
		if page == "UNIT FRAMES" then self:RefreshUnits() end
	end
end

-- Botón del compartimento de addons del minimapa (## AddonCompartmentFunc)
function Enso_OnAddonCompartmentClick()
	HUI:ToggleConfig()
end

function CF:Enable()
	-- (antes de Build: HELP lista los comandos registrados)
	HUI:RegisterCommand("config", L["abrir la configuración"], function() HUI:ToggleConfig() end)
	HUI:RegisterCommand("kb", L["modo de teclas rápido (asignar teclas a las barras)"], function() HUI:QuickKeybind() end)
	HUI:RegisterCommand("click", L["click cast: hechizos y macros al ratón o teclas"], function() HUI:ToggleConfig("CLICK CAST") end)
	-- (antes de Build: si una página fallara, el botón del menú Esc sigue)
	self:GameMenuButton()
	self:Build()
	self.frame:HookScript("OnHide", function()
		CF:StopCapture()
		local uf = HUI.UF
		if uf and uf.IsPreviewingCast and uf:IsPreviewingCast() then uf:PreviewCast(false) end
	end)
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("UPDATE_BINDINGS")
	ev:SetScript("OnEvent", function() if CF.section == "KEYBINDS" then CF:RefreshKeybinds() end end)
end

-- Botón ENSO en el menú del juego (Esc / GM-1), justo debajo de "Opciones".
-- Blizzard rehace la lista en cada apertura (InitButtons); tras ella se añade el
-- nuestro y se corren los siguientes un puesto.
function CF:GameMenuButton()
	local gm = GameMenuFrame
	if not (gm and gm.InitButtons and gm.AddButton and gm.buttonPool) then return end
	hooksecurefunc(gm, "InitButtons", function(menu)
		local ok, err = pcall(function()
			local after = 0
			for b in menu.buttonPool:EnumerateActive() do
				if b.layoutIndex and b:GetText() == GAMEMENU_OPTIONS then after = b.layoutIndex end
			end
			local btn = menu:AddButton("Enso", function()
				PlaySound(SOUNDKIT.IG_MAINMENU_OPTION)
				HideUIPanel(menu)
				HUI:ToggleConfig("GENERAL")
			end)
			for b in menu.buttonPool:EnumerateActive() do
				if b ~= btn and b.layoutIndex and b.layoutIndex > after then b.layoutIndex = b.layoutIndex + 1 end
			end
			btn.layoutIndex = after + 1
			btn.topPadding = nil
			menu:MarkDirty()
		end)
		if not ok then geterrorhandler()(err) end
	end)
end
