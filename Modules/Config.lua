-- HardwareUI · HUB-1 Configuración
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
-- Se abre con /hui, /hui config, la tecla ⚙ de MN-1, el botón APPS del
-- minimapa o el engranaje del Drawer.

local ADDON, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local CF = HUI:NewModule("Config")

local W, H, NAV_W = 880, 660, 168 -- (alto 600 → 660: la barra lateral ya no cabía)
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
local CARD, TRACK, SEL
local function Palette()
	CARD  = Mix(C.bg, C.bgHi, 0.55)       -- fondo del recuadro
	TRACK = { C.bg[1], C.bg[2], C.bg[3], 1 } -- carril de los selectores (más hundido)
	SEL   = Mix(C.bgHi, C.border, 0.9)     -- opción elegida (más clara)
end
Palette()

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
	b.bg = HUI:CreateBackground(b, C.bgHi)
	HUI:CreateBorder(b)
	b.text = HUI:CreateText(b, 9, C.text, true)
	b.text:SetPoint("CENTER")
	b.text:SetText(text)
	AddWords(parent, text)
	b:SetScript("OnClick", function(self, ...) HUI:Sound("click") onClick(self, ...) end)
	function b:SetColor(col) self.col = col self.bg:SetVertexColor(unpack(col or C.bgHi)) end
	b:SetScript("OnEnter", function(self) self.bg:SetVertexColor(C.border[1], C.border[2], C.border[3], 1) end)
	b:SetScript("OnLeave", function(self) self.bg:SetVertexColor(unpack(self.col or C.bgHi)) end)
	return b
end

-- Interruptor ON/OFF (para las opciones SÍ / NO)
local function Toggle(parent, get, set)
	local row = {}
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(46, 20)
	b.bg = HUI:CreateBackground(b, C.bgHi)
	HUI:CreateBorder(b)
	local knob = HUI:CreateLED(b, 14) -- círculo (textura con máscara redonda)
	b.label = HUI:CreateText(b, 7, C.text, true)
	b:SetScript("OnClick", function()
		HUI:Sound("click")
		set(not get())
		row:Refresh()
	end)
	b:SetScript("OnEnter", function(self) for _, l in ipairs(self.huiBorder) do l:SetVertexColor(unpack(C.dim)) end end)
	b:SetScript("OnLeave", function(self) for _, l in ipairs(self.huiBorder) do l:SetVertexColor(unpack(C.border)) end end)
	row.buttons = { b }
	function row:SetPoint(pt, rel, rp, ox, oy) b:SetPoint(pt, rel, rp, ox or 0, oy or 0) end
	function row:Refresh()
		local on = get() and true or false
		b.bg:SetVertexColor(unpack(on and GREEN or TRACK))
		knob:ClearAllPoints()
		knob:SetPoint(on and "RIGHT" or "LEFT", on and -3 or 3, 0)
		knob:SetVertexColor(unpack(on and C.text or C.dim))
		b.label:ClearAllPoints()
		b.label:SetPoint(on and "LEFT" or "RIGHT", on and 6 or -5, 0)
		b.label:SetText(on and "ON" or "OFF")
		b.label:SetTextColor(unpack(on and C.text or C.dim))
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
	HUI:CreateBackground(track, TRACK)
	HUI:CreateBorder(track)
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
			b.text:SetTextColor(unpack(sel and C.text or C.dim))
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
	local bar = CreateFrame("StatusBar", nil, holder)
	bar:SetPoint("LEFT")
	bar:SetSize(w - BOX_W - 8, 8)
	bar:SetStatusBarTexture(M.white)
	bar:SetStatusBarColor(0.33, 0.62, 0.36)
	bar:SetMinMaxValues(minV, maxV)
	local bg = bar:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetTexture(M.white)
	bg:SetVertexColor(unpack(C.bgHi))
	HUI:CreateBorder(bar)

	local box = CreateFrame("EditBox", nil, holder)
	box:SetSize(BOX_W, 18)
	box:SetPoint("RIGHT")
	box:SetAutoFocus(false)
	box:SetFont(M.font, HUI:FS(10), "")
	box:SetTextColor(unpack(C.text))
	box:SetJustifyH("CENTER")
	box:SetTextInsets(3, 3, 0, 0)
	box:SetMaxLetters(7)
	HUI:CreateBackground(box, C.bgHi)
	HUI:CreateBorder(box)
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
			for _, line in ipairs(box.huiBorder or {}) do line:SetVertexColor(unpack(C.border)) end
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
		show(v)
		set(v)
	end)
	bar:SetScript("OnUpdate", function(self) if self.drag then show(fromCursor()) end end)
	function holder:Refresh() show(get()) end
	return holder
end

-- Etiqueta: las de fila en claro, las notas (tamaño 8) en gris
local function Label(parent, text, size, color)
	local t = HUI:CreateText(parent, size or 9, color or ((size or 9) < 9 and C.dim or C.text), true)
	t:SetText(text)
	AddWords(parent, text)
	return t
end

-- Recuadro de sección: fondo propio, borde y cabecera  TÍTULO ──────── ●
-- Se coloca después (CF:LayoutCards): cada recuadro llega hasta el siguiente.
local function Section(parent, text, y)
	local host = parent.cardHost or parent
	local card = CreateFrame("Frame", nil, host)
	HUI:CreateBackground(card, CARD)
	HUI:CreateBorder(card)
	local t = HUI:CreateText(card, 9, C.dim, true)
	t:SetPoint("TOPLEFT", CARD_PAD, -10)
	t:SetText(text)
	AddWords(parent, text) -- el buscador de HUB-1 encuentra también los títulos
	local led = HUI:CreateLED(card, 5)
	led:SetPoint("TOPRIGHT", -CARD_PAD, -12)
	local line = HUI:CreateLine(card)
	line:SetPoint("LEFT", t, "RIGHT", 8, 0)
	line:SetPoint("RIGHT", led, "LEFT", -8, 0)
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
-- y el área de desplazamiento se ajusta a la altura real.
local function FitPage(p)
	local top = p:GetTop()
	if not top then return end
	local low = top
	local objs = { p:GetChildren() }
	for _, r in ipairs({ p:GetRegions() }) do objs[#objs + 1] = r end
	for _, o in ipairs(objs) do
		if o:IsShown() then
			local b = o:GetBottom()
			if b and b < low then low = b end
		end
	end
	local extent = top - low
	local secs = p.sections
	local last = secs and secs[#secs]
	if last then last.card:SetHeight(last.y + 10 + extent + CARD_PAD) end
	p.scrollChild:SetHeight(extent + CARD_PAD + 24)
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
	local oldCard, oldSel = CARD, SEL
	Palette()
	if CF.frame then HUI:RemapColors(HUI:ColorMap({ { oldCard, CARD }, { oldSel, SEL } }), CF.frame) end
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
	{ "HARDWAREUI_CONFIG",    L["ABRIR / CERRAR HUB-1"] },
	{ "HARDWAREUI_MOVE",      L["MODO MOVE (MOVER PANELES)"] },
	{ "HARDWAREUI_DRAWER",    "DRAWER" },
	{ "HARDWAREUI_APPS",      L["APPS (ADDONS DEL MINIMAPA)"] },
	{ "HARDWAREUI_CHATCOPY",  L["COPIAR EL CHAT"] },
	{ "HARDWAREUI_TELEPORTS", L["TELETRANSPORTES DE M+"] },
	{ "HARDWAREUI_QUICKBIND", L["MODO TECLAS RÁPIDO"] },
	{ "CLICK HardwareUI_Quickdraw:LeftButton", L["QUICKDRAW (MANTENER)"] },
}
if HUI.IS_FOREVER then
	BINDINGS[#BINDINGS + 1] = { "CLICK HardwareUI_CampButton:LeftButton", L["CAMPAMENTO: SIGUIENTE PASO"] }
end
_G.BINDING_HEADER_HARDWAREUI = "HardwareUI"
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
		if nv and nv.bin then nv:ScanButtons() nv.bin:SetShown(not nv.bin:IsShown()) end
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
	quick:SetColor(GREEN)
	local blizz = Button(p, L["TODOS LOS ATAJOS (BLIZZARD)"], 210, 24, function()
		if InCombatLockdown() then return end
		CF.frame:Hide()
		if Settings and Settings.OpenToCategory and Settings.KEYBINDINGS_CATEGORY_ID then
			pcall(Settings.OpenToCategory, Settings.KEYBINDINGS_CATEGORY_ID)
		end
	end)
	blizz:SetPoint("LEFT", quick, "RIGHT", 8, 0)
	local bar3 = Button(p, L["BARRA 3 → BANK B"], 160, 24, function() StaticPopup_Show("HARDWAREUI_MIGRATE_BAR3") end)
	bar3:SetPoint("LEFT", blizz, "RIGHT", 8, 0)
	bar3:SetScript("OnEnter", function(self)
		self.bg:SetVertexColor(C.border[1], C.border[2], C.border[3], 1)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(L["Pasar hechizos y teclas de la barra 3 a BANK B"], 1, 1, 1)
		GameTooltip:AddLine(L["Por personaje · los hechizos se intercambian"], 0.6, 0.6, 0.6)
		GameTooltip:Show()
	end)
	bar3:SetScript("OnLeave", function(self) self.bg:SetVertexColor(unpack(self.col or C.bgHi)) GameTooltip:Hide() end)

	Section(p, L["ATAJOS DE HARDWAREUI"], -96)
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
	if type(icon) == "string" and icon:find("HardwareUI", 1, true) then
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
		local warn = Label(p, L["Clique está activo: HardwareUI no aplica sus asignaciones para no pisarlo."], 9, C.accent)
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
	HUI:CreateBackground(search, TRACK)
	HUI:CreateBorder(search)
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
	HUI:CreateBackground(list, TRACK)
	HUI:CreateBorder(list)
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
			if CF.ccSel ~= self.entry then self.bg:SetVertexColor(C.bgHi[1], C.bgHi[2], C.bgHi[3], 1) end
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
	cap.bg = HUI:CreateBackground(cap, C.bgHi)
	HUI:CreateBorder(cap)
	cap.text = HUI:CreateText(cap, 9, C.text, true)
	cap.text:SetPoint("CENTER")
	cap.text:SetWidth(270)
	cap:RegisterForClicks("AnyUp")
	cap:EnableMouseWheel(true)
	-- Dos pasos: el primer clic SOLO pone el recuadro a escuchar (no asigna);
	-- lo siguiente (botón del ratón sobre el recuadro, tecla o rueda) es lo
	-- que se asigna. ESC, cambiar de hechizo u ocultar la página cancelan.
	local function hot(on)
		local col = C.bgHi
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
			HUI:CreateBackground(r, TRACK)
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
	local st = HUI.db.style
	Section(p, L["ESCALA"], 0)
	local l1 = Label(p, L["PANELES DE HARDWAREUI"])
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
	local chat = Choice(p, { { true, L["CHAT: FUENTE HUI"] }, { false, L["CHAT: FUENTE BLIZZARD"] } }, 150,
		function() return HUI.db.chat.font ~= false end,
		function(v) HUI.db.chat.font = v local ch = HUI.modules.Chat if ch and ch.ApplyFonts then ch:ApplyFonts() end end)
	chat:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -162)
	local fade = Choice(p, { { true, L["CHAT SE DESVANECE"] }, { false, L["CHAT SIEMPRE VISIBLE"] } }, 150,
		function() return HUI.db.chat.fade ~= false end,
		function(v) HUI.db.chat.fade = v end)
	fade:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -188)
	local meter = Choice(p, { { true, L["MEDIDOR: DM-1 PROPIO"] }, { false, L["MEDIDOR: BLIZZARD"] } }, 150,
		function() return not (HUI.db.meter and HUI.db.meter.replaceBlizzard == false) end,
		function(v)
			HUI.db.meter = HUI.db.meter or {}
			HUI.db.meter.replaceBlizzard = v
			HUI.db.meter = HUI.db.meter
			local key = "meter"
			HUI.db[key].enabled = v
			CF:NeedReload()
		end)
	meter:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -214)
	-- Tooltips (TT-1), columna derecha
	local function TO(k, default)
		return function()
			local v = HUI.db.tooltip and HUI.db.tooltip[k]
			if v == nil then return default end
			return v
		end
	end
	local function TS(k) return function(v) HUI.db.tooltip = HUI.db.tooltip or {} HUI.db.tooltip[k] = v end end
	local ttCursor = Choice(p, { { true, "TOOLTIP: CURSOR" }, { false, L["TOOLTIP: FIJO TT-1"] } }, 136,
		TO("cursor", false), TS("cursor"))
	ttCursor:SetPoint("TOPLEFT", p, "TOPLEFT", 324, -136)
	local ttIds = Choice(p, { { true, L["TOOLTIP: CON IDS"] }, { false, L["TOOLTIP: SIN IDS"] } }, 136,
		TO("ids", true), TS("ids"))
	ttIds:SetPoint("TOPLEFT", p, "TOPLEFT", 324, -162)
	local ttCombat = Choice(p, { { false, L["EN COMBATE: VER"] }, { true, L["EN COMBATE: OCULTAR"] } }, 136,
		TO("hideInCombat", false), TS("hideInCombat"))
	ttCombat:SetPoint("TOPLEFT", p, "TOPLEFT", 324, -188)
	-- Materiales: para qué profesión sirven (TT-1)
	local ttReag = Choice(p, { { true, L["MATERIALES: PROFESIÓN"] }, { false, L["MATERIALES: NADA"] } }, 136,
		TO("reagents", true), TS("reagents"))
	ttReag:SetPoint("TOPLEFT", p, "TOPLEFT", 324, -214)
	-- Animación al aparecer (fundido + deslizamiento corto)
	local ttAnim = Choice(p, { { true, L["TOOLTIP: ANIMADO"] }, { false, L["TOOLTIP: SIN ANIMAR"] } }, 136,
		TO("anim", true), TS("anim"))
	ttAnim:SetPoint("TOPLEFT", p, "TOPLEFT", 324, -240)
	self.generalChoices = { snd, chat, fade, meter, ttCursor, ttIds, ttCombat, ttReag, ttAnim }

	-- Vendedor (las teclas SELL JUNK / REPAIR del pie de BG-1 van siempre)
	local function VO(k)
		return function() return not (HUI.db.vendor and HUI.db.vendor[k] == false) end
	end
	local function VS(k) return function(v) HUI.db.vendor = HUI.db.vendor or {} HUI.db.vendor[k] = v end end
	Section(p, L["VENDEDOR"], -360)
	local vSell = Choice(p, { { true, L["AUTO VENDER BASURA"] }, { false, L["VENDER A MANO"] } }, 136,
		VO("autoSell"), VS("autoSell"))
	vSell:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -382)
	local vRep = Choice(p, { { true, L["AUTO REPARAR"] }, { false, L["REPARAR A MANO"] } }, 136,
		VO("autoRepair"), VS("autoRepair"))
	vRep:SetPoint("TOPLEFT", p, "TOPLEFT", 324, -382)
	table.insert(self.generalChoices, vSell)
	table.insert(self.generalChoices, vRep)
	if not HUI.IS_FOREVER then
		local vGuild = Choice(p, { { true, L["REPARAR: HERMANDAD PRIMERO"] }, { false, L["REPARAR: MI ORO"] } }, 160,
			VO("guildRepair"), VS("guildRepair"))
		vGuild:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -408)
		table.insert(self.generalChoices, vGuild)
	end

	-- Personaje (CP-1 / CP-2)
	local function CO(k) return function() return not (HUI.db.character and HUI.db.character[k] == false) end end
	local function CS(k)
		return function(v)
			HUI.db.character = HUI.db.character or {}
			HUI.db.character[k] = v
			if k == "replaceKey" and HUI.Character and HUI.Character.UpdateKey then HUI.Character:UpdateKey() end
		end
	end
	Section(p, L["PERSONAJE"], -440)
	local cKey = Choice(p, { { true, L["TECLA C: CP-1"] }, { false, L["TECLA C: BLIZZARD"] } }, 136,
		CO("replaceKey"), CS("replaceKey"))
	cKey:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -462)
	local cIns = Choice(p, { { true, L["INSPECCIÓN: CP-2"] }, { false, L["INSPECCIÓN: BLIZZARD"] } }, 136,
		CO("inspect"), CS("inspect"))
	cIns:SetPoint("TOPLEFT", p, "TOPLEFT", 324, -462)
	table.insert(self.generalChoices, cKey)
	table.insert(self.generalChoices, cIns)

	Section(p, L["ACCESOS"], -274)
	local edit = Button(p, L["EDITAR DISEÑO (MOVE)"], 170, 24, function()
		CF.frame:Hide()
		HUI:SetLocked(false)
	end)
	edit:SetPoint("TOPLEFT", 0, -296)
	local drawer = Button(p, "DRAWER", 100, 24, function() if HUI.ToggleDrawer then HUI:ToggleDrawer() end end)
	drawer:SetPoint("LEFT", edit, "RIGHT", 6, 0)
	local np = Button(p, L["PRUEBA: GRUPO"], 120, 24, function() if HUI.tests.party then HUI.tests.party() end end)
	np:SetPoint("TOPLEFT", 0, -326)
	local boss = Button(p, L["PRUEBA: JEFES"], 120, 24, function() if HUI.tests.boss then HUI.tests.boss() end end)
	boss:SetPoint("LEFT", np, "RIGHT", 6, 0)
	local raid = Button(p, L["PRUEBA: BANDA"], 120, 24, function() if HUI.tests.raid then HUI.tests.raid() end end)
	raid:SetPoint("LEFT", boss, "RIGHT", 6, 0)
end

function CF:RefreshGeneral()
	self.uiScale:Refresh()
	self.fontScaleSl:Refresh()
	self.gameScale:Refresh()
	for _, c in ipairs(self.generalChoices) do c:Refresh() end
end

---------------------------------------------------------------------------
-- STYLE
---------------------------------------------------------------------------
function CF:BuildStyle(p)
	local st = HUI.db.style
	Section(p, L["TEMA"], 0)
	local themes = {}
	for _, t in ipairs(HUI.THEMES) do themes[#themes + 1] = { t.key, t.name } end
	self.themeChoice = Choice(p, themes, 110, function() return st.theme end,
		function(v) st.theme = v CF:ApplyStyleLive() end)
	self.themeChoice:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -22)
	local tn = Label(p, L["DARK = negro suave · GRAPHITE = grafito · CARBON = negro puro · MONO = grises neutros · GUNMETAL = metal frío."], 8)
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
		HUI:CreateBorder(b)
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

	Section(p, L["FUENTE CHAKRA PETCH EN OTROS ADDONS"], -206)
	local lf = Label(p, L["Ya está en LibSharedMedia: elígela en el menú de fuentes de Details, WeakAuras, Plater, BigWigs..."], 8)
	lf:SetPoint("TOPLEFT", 0, -226)
	self.globalFontChoice = Choice(p, { { false, L["SOLO HARDWAREUI"] }, { true, L["EN TODO EL JUEGO"] } }, 160,
		function() return HUI.db.style.globalFont and true or false end,
		function(v)
			HUI.db.style.globalFont = v or nil
			-- Activar se aplica al momento; devolver las fuentes de Blizzard, al recargar
			if v then HUI:ApplyGlobalFont() else CF:NeedReload() end
		end)
	self.globalFontChoice:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -244)
	local lg = Label(p, L["EN TODO EL JUEGO: menús y ventanas de Blizzard, nombres, números de daño y addons que usan las fuentes del juego. Sin cirílico/asiático."], 8)
	lg:SetPoint("TOPLEFT", 0, -270)
	lg:SetWidth(CW)
	lg:SetWordWrap(true)
	lg:SetJustifyH("LEFT")

	self:BuildFrameColors(p, -314)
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
			HUI:CreateBackground(b, TRACK)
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
		HUI:CreateBorder(b)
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
	local n = Label(p, L["Pestaña y escuadra de los paneles, etiqueta del código y regla del título. En vivo."], 8)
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
	self.themeChoice:Refresh()
	self.shadowChoice:Refresh()
	self.globalFontChoice:Refresh()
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
	UFChoice(L["ESTILO"], { { "DIAMOND", L["ROMBO (B)"] }, { "TACTICAL", "TACTICAL" } }, 96,
		function() return u.ufStyle == "TACTICAL" and "TACTICAL" or "DIAMOND" end,
		function(v) u.ufStyle = v if HUI.UF and HUI.UF.Rebuild then HUI.UF:Rebuild() end end)
	UFChoice(L["RETRATO"], { { "ICON", L["ICONO DE CLASE"] }, { "PORTRAIT", L["PERSONAJE"] } }, 110,
		function() return u.portrait == "PORTRAIT" and "PORTRAIT" or "ICON" end,
		function(v) u.portrait = v if HUI.UF and HUI.UF.RefreshAll then HUI.UF:RefreshAll() end end)
	-- Adorno del rombo: blasón de clase (jugadores) y dragón de rango (PNJ raro / élite / jefe)
	UFChoice(L["BLASÓN"], { { "ON", L["DE CLASE"] }, { "OFF", "NO" } }, 96,
		function() return u.crest == "OFF" and "OFF" or "ON" end,
		function(v) u.crest = (v == "OFF") and "OFF" or nil if HUI.UF and HUI.UF.RefreshAll then HUI.UF:RefreshAll() end end)
	UFChoice(L["DRAGÓN DE RANGO"], { { "WING", L["CON ALA"] }, { "NOWING", L["SIN ALA"] }, { "OFF", "NO" } }, 80,
		function() return u.rankDragon or "WING" end,
		function(v) u.rankDragon = (v ~= "WING") and v or nil if HUI.UF and HUI.UF.RefreshAll then HUI.UF:RefreshAll() end end)
	local sn = Label(p, L["ROMBO: retrato en rombo, vida y recurso en cuña con degradado. RETRATO solo en ROMBO; los PNJ siempre muestran su retrato."], 8)
	sn:SetPoint("TOPLEFT", 150, y + 2)
	sn:SetWidth(CW - 150)
	sn:SetWordWrap(true)
	sn:SetJustifyH("LEFT")
	y = y - 30

	-- ROMBO: tamaño y posición de cada rombo (en vivo; solo con ESTILO = ROMBO)
	Section(p, L["ROMBO"], y) y = y - 22
	self.portUnit = self.portUnit or "player"
	self.portSliders = {}
	local function PK(k) return k .. "_" .. CF.portUnit end
	local function Port() if HUI.UF and HUI.UF.LayoutPorts then HUI.UF:LayoutPorts() end end
	UFChoice(L["MARCO"], { { "player", "UF-1" }, { "target", "UF-2" }, { "focus", "UF-3" }, { "targettarget", "TOT" }, { "pet", "PET" },
		{ "cast_player", "CAST UF-1" }, { "cast_target", "CAST UF-2" } }, 58,
		function() return CF.portUnit end,
		function(v)
			CF.portUnit = v
			for _, sl in ipairs(CF.portSliders) do sl:Refresh() end
		end)
	local function PortSlider(label, minV, maxV, step, key, def, fmt)
		local l = Label(p, label)
		l:SetPoint("TOPLEFT", 0, y - 4)
		local sl = Slider(p, 300, minV, maxV, step,
			function() return u[PK(key)] or def end,
			function(v)
				if v == def then v = nil end
				u[PK(key)] = v
				Port()
			end, fmt)
		sl:SetPoint("TOPLEFT", 150, y)
		self.portSliders[#self.portSliders + 1] = sl
		y = y - 28
	end
	PortSlider(L["TAMAÑO"], 0.6, 1.8, 0.05, "portScale", 1, "%.2f")
	PortSlider(L["HORIZONTAL"], -60, 60, 1, "portX", 0, "%d")
	PortSlider(L["VERTICAL"], -40, 40, 1, "portY", 0, "%d")
	local resetP = Button(p, L["RESTABLECER"], 130, 20, function()
		for _, k in ipairs({ "portScale", "portX", "portY" }) do u[PK(k)] = nil end
		Port()
		for _, sl in ipairs(CF.portSliders) do sl:Refresh() end
	end)
	resetP:SetPoint("TOPLEFT", 150, y - 2)
	y = y - 30
	local pn = Label(p, L["HORIZONTAL > 0 = hacia las barras · VERTICAL > 0 = hacia arriba. Se aplica al momento."], 8)
	pn:SetPoint("TOPLEFT", 150, y + 2)
	y = y - 20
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
		{ "SAND", L["ARENA"] }, { "MONO", L["BLANCO / NARANJA"] } }, 106,
		function() return st.health end,
		function(v) st.health = v if HUI.UF and HUI.UF.RefreshAll then HUI.UF:RefreshAll() end
			local np = HUI.modules and HUI.modules.Nameplates
			if np and np.RefreshColors then np:RefreshColors() end end)
	local hn = Label(p, L["UF-1, UF-2, ToT y mascota. CLASE también en las placas de jugadores (PNJ: reacción). BLANCO / NARANJA: blanca, naranja bajo el 30 %, recurso en gris. Grupo y banda: color de clase."], 8)
	hn:SetPoint("TOPLEFT", 150, y + 2)
	hn:SetWidth(CW - 150)
	hn:SetWordWrap(true)
	hn:SetJustifyH("LEFT")
	y = y - 30
	local names = { FLAT = L["PLANA"], SOFT = L["SUAVE"], BEVEL = L["BISEL"], BRUSHED = L["CEPILLADO"],
		LINES = L["LÍNEAS"], GRAIN = L["GRANO"] }
	local items = {}
	for _, k in ipairs(HUI.BAR_TEXTURES) do items[#items + 1] = { k, names[k] } end
	StyleRow(L["TEXTURA DE BARRAS"], items, 76, function() return st.barTex or "BEVEL" end,
		function(v) st.barTex = v CF:NeedReload() end)
	local tn = Label(p, L["UF, grupo, banda, lanzamiento... Se aplica al recargar."], 8)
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

	-- Tamaños, cada grupo en su recuadro, en esta misma página
	self:BuildUnitSizes(p, y)
end

function CF:RefreshCastPreview()
	local on = HUI.UF and HUI.UF.IsPreviewingCast and HUI.UF:IsPreviewingCast()
	for _, b in ipairs(self.castPreviewButtons or {}) do
		b:SetColor(on and GREEN or nil)
		b.text:SetText(on and L["OCULTAR CAST"] or L["VER CAST"])
	end
end

function CF:RefreshUnits()
	self:RefreshCastPreview()
	for _, r in ipairs(self.unitRows) do r:Refresh() end
	self.gapSlider:Refresh()
	for _, sl in ipairs(self.sizeSliders or {}) do sl:Refresh() end
	for _, sl in ipairs(self.portSliders or {}) do sl:Refresh() end
end

---------------------------------------------------------------------------
-- TAMAÑO de UNIT FRAMES (recuadros al final de esa página), en dos columnas (UF-1 | UF-2).
-- Cada deslizador lleva su casilla para escribir el valor exacto.
-- En vivo salvo lo marcado con * (medidas internas de UF-1/UF-2).
---------------------------------------------------------------------------
local function ApplyUnitSizes()
	if HUI.UF and HUI.UF.ApplyScales then HUI.UF:ApplyScales() end
end

local function ShowCastWhileSizing()
	local uf = HUI.UF
	if uf and uf.PreviewCast and not uf:IsPreviewingCast() then
		uf:PreviewCast(true)
		CF:RefreshCastPreview()
	end
end

local SIZE_KEYS = { "textOff", "scalePlayer", "scaleTarget", "scaleTot", "scalePet", "width", "hpHeight", "powerHeight",
	"width_player", "width_target", "hpHeight_player", "hpHeight_target", "powerHeight_player", "powerHeight_target", "frameH_player", "frameH_target",
	"castW_player", "castW_target", "castH_player", "castH_target", "totW", "totH", "petW", "petH",
	"fontPlayer", "fontTarget", "fontTot", "fontPet", "fontCast_player", "fontCast_target" }

function CF:BuildUnitSizes(p, y)
	local u = HUI.db.unitframes
	self.sizeSliders = {}
	self.castPreviewButtons = {}
	-- col 1 = izquierda (UF-1), col 2 = derecha (UF-2); la fila baja tras la col 2
	local function Add(col, label, minV, maxV, step, get, set, fmt)
		local x = col == 1 and 0 or 300
		local l = Label(p, label)
		l:SetPoint("TOPLEFT", x, y - 4)
		local sl = Slider(p, 180, minV, maxV, step, get, set, fmt)
		sl:SetPoint("TOPLEFT", x + 105, y)
		self.sizeSliders[#self.sizeSliders + 1] = sl
		if col == 2 then y = y - 25 end
	end
	local function Size(col, label, minV, maxV, step, key, default, live, fmt)
		Add(col, label, minV, maxV, step,
			function() local v = u[key] if v == nil then v = type(default) == "function" and default() or default end return v end,
			function(v)
				u[key] = v
				if live == "rebuild" then
					if HUI.UF and HUI.UF.Rebuild then HUI.UF:Rebuild() end
				elseif live == "font" then
					if HUI.UF and HUI.UF.ApplyFonts then HUI.UF:ApplyFonts() end
				elseif live then ApplyUnitSizes() else CF:NeedReload() end
				if live == "cast" then ShowCastWhileSizing() end
			end, fmt)
	end
	-- Barras de lanzamiento: escala = la de la rueda en el modo edición
	-- (se guarda en el diseño activo, como posición y opacidad)
	local function CastScale(col, label, which)
		Add(col, label, 0.5, 2, 0.05,
			function() return HUI.layout and HUI.layout.scales["cast_" .. which] or 1 end,
			function(v)
				if not HUI.layout then return end
				HUI.layout.scales["cast_" .. which] = v
				local h = _G["HardwareUI_Cast_" .. which]
				if h then HUI:ApplyLayout(h) end
				HUI:NotifyUnlockUI()
				ShowCastWhileSizing()
			end, "%.2f")
	end
	-- Escala de un panel movible (la de la rueda del modo edición, por diseño)
	local function LayoutScale(col, label, key, frameName)
		Add(col, label, 0.5, 2, 0.05,
			function() return HUI.layout and HUI.layout.scales[key] or 1 end,
			function(v)
				if not HUI.layout then return end
				HUI.layout.scales[key] = v
				local fr = _G[frameName]
				if fr then HUI:ApplyLayout(fr) end
				HUI:NotifyUnlockUI()
			end, "%.2f")
	end
	local function Font(col, label, key)
		Size(col, label, 0.6, 1.8, 0.05, key, 1, "font", "%.2f")
	end
	local function CastDefault(which, i)
		return function()
			if HUI.UF and HUI.UF.CastSize then return (select(i, HUI.UF:CastSize(which))) end
			return i == 1 and (u["width_" .. which] or u.width or 232) or 32
		end
	end

	-- Cada marco en su recuadro: UF-1 y UF-2 con sus medidas (ancho, alto de
	-- las barras: el alto del marco sale de ellas) y su barra de lanzamiento
	local function Common(key, def)
		return function() local v = u[key] if v == nil then v = def end return v end
	end
	local function Pair(which, tag, scaleKey, fontKey)
		Section(p, L["TAMAÑO " .. tag], y) y = y - 22
		Size(1, L["ESCALA " .. tag], 0.6, 2, 0.05, scaleKey, 1, true)
		Font(2, L["LETRA " .. tag], fontKey)
		-- ALTO (marco entero) y ALTO VIDA van ligados: fijar el ALTO hace que
		-- la vida ocupe lo que falte; mover ALTO VIDA vuelve el alto a automático
		local linked = {}
		local function Rebuilt()
			if HUI.UF and HUI.UF.Rebuild then HUI.UF:Rebuild() end
			for _, sl in ipairs(linked) do sl:Refresh() end
		end
		Size(1, L["ANCHO"], 180, 400, 4, "width_" .. which, Common("width", 232), "rebuild", "%d")
		Add(2, L["ALTO"], 16, 140, 1,
			function() return HUI.UF and HUI.UF.FrameHeight and HUI.UF:FrameHeight(which) or 40 end,
			function(v) u["frameH_" .. which] = v Rebuilt() end, "%d")
		linked[1] = self.sizeSliders[#self.sizeSliders]
		Add(1, L["ALTO VIDA"], 3, 60, 1,
			function() return HUI.UF and HUI.UF.HpHeight and HUI.UF:HpHeight(which) or (u.hpHeight or 6) end,
			function(v) u["hpHeight_" .. which] = v u["frameH_" .. which] = nil Rebuilt() end, "%d")
		linked[2] = self.sizeSliders[#self.sizeSliders]
		Add(2, L["ALTO PODER"], 2, 12, 1,
			function() local v = u["powerHeight_" .. which] if v == nil then v = u.powerHeight or 3 end return v end,
			function(v) u["powerHeight_" .. which] = v Rebuilt() end, "%d")
		CastScale(1, L["ESCALA CAST"], which)
		Font(2, L["LETRA CAST"], "fontCast_" .. which)
		Size(1, L["ANCHO CAST"], 100, 500, 2, "castW_" .. which, CastDefault(which, 1), "cast", "%d")
		Size(2, L["ALTO CAST"], 16, 64, 1, "castH_" .. which, CastDefault(which, 2), "cast", "%d")
		y = y - 6
	end
	Pair("player", "UF-1", "scalePlayer", "fontPlayer")
	Pair("target", "UF-2", "scaleTarget", "fontTarget")

	Section(p, L["CAST DE MUESTRA"], y) y = y - 22
	local prev = Button(p, L["VER CAST"], 110, 20, ToggleCastPreview)
	prev:SetPoint("TOPLEFT", 0, y)
	self.castPreviewButtons[1] = prev
	local pn = Label(p, L["Lanzamiento de muestra en bucle sobre UF-1 y UF-2 (se apaga al cerrar)."], 8)
	pn:SetPoint("LEFT", prev, "RIGHT", 10, 0)
	y = y - 26
	y = y - 6

	-- Posición de los textos de UF-1 / UF-2 (X / Y sobre su sitio en la forma)
	Section(p, L["POSICIÓN DE TEXTOS UF-1 · UF-2"], y) y = y - 22
	local txtUnit, txtKey = "player", "name"
	local function Off()
		u.textOff = u.textOff or {}
		u.textOff[txtUnit] = u.textOff[txtUnit] or {}
		return u.textOff[txtUnit]
	end
	local function OffGet(i)
		return function()
			local t = u.textOff and u.textOff[txtUnit] and u.textOff[txtUnit][txtKey]
			return t and t[i] or 0
		end
	end
	local function OffSet(i)
		return function(v)
			local o = Off()
			o[txtKey] = o[txtKey] or { 0, 0 }
			o[txtKey][i] = v
			if HUI.UF and HUI.UF.ApplyTextOffsets then HUI.UF:ApplyTextOffsets() end
		end
	end
	local offSliders = {}
	local function RefreshOff() for _, sl in ipairs(offSliders) do sl:Refresh() end end
	local ul = Label(p, L["MARCO"])
	ul:SetPoint("TOPLEFT", 0, y - 4)
	local uc = Choice(p, { { "player", "UF-1" }, { "target", "UF-2" } }, 70,
		function() return txtUnit end, function(v) txtUnit = v RefreshOff() end)
	uc:SetPoint("TOPLEFT", p, "TOPLEFT", 105, y)
	y = y - 26
	local kl = Label(p, L["TEXTO"])
	kl:SetPoint("TOPLEFT", 0, y - 4)
	local kc = Choice(p, { { "name", L["NOMBRE"] }, { "level", L["NIVEL"] }, { "hpText", L["VIDA"] },
		{ "label", L["CLASE / TIPO"] } }, 90,
		function() return txtKey end, function(v) txtKey = v RefreshOff() end)
	kc:SetPoint("TOPLEFT", p, "TOPLEFT", 105, y)
	y = y - 28
	Add(1, L["EJE X"], -150, 150, 1, OffGet(1), OffSet(1), "%d")
	offSliders[#offSliders + 1] = self.sizeSliders[#self.sizeSliders]
	Add(2, L["EJE Y"], -60, 60, 1, OffGet(2), OffSet(2), "%d")
	offSliders[#offSliders + 1] = self.sizeSliders[#self.sizeSliders]
	local ro = Button(p, L["RESTABLECER TEXTOS"], 150, 20, function()
		u.textOff = nil
		if HUI.UF and HUI.UF.ApplyTextOffsets then HUI.UF:ApplyTextOffsets() end
		RefreshOff()
	end)
	ro:SetPoint("TOPLEFT", 0, y)
	local rn = Label(p, L["En px sobre su sitio en la forma (se guarda por UF y texto). El nivel va pegado a la clase en algunas formas: moverla lo arrastra."], 8)
	rn:SetPoint("LEFT", ro, "RIGHT", 10, 0)
	y = y - 26
	y = y - 6

	local function MiniH(which)
		return function() return HUI.UF and HUI.UF.MiniDefaultH and HUI.UF:MiniDefaultH(which) or 30 end
	end
	-- Objetivo del objetivo y mascota, cada uno en su recuadro
	Section(p, L["TAMAÑO TARGET OF TARGET (TOT)"], y) y = y - 22
	AddWords(p, L["OBJETIVO DEL OBJETIVO"])
	Size(1, L["ESCALA TOT"], 0.6, 2, 0.05, "scaleTot", 1, true)
	Size(2, L["ANCHO TOT"], 80, 300, 2, "totW", 120, true, "%d")
	Size(1, L["ALTO TOT"], 20, 90, 1, "totH", MiniH("tot"), true, "%d")
	Font(2, L["LETRA TOT"], "fontTot")
	y = y - 8

	Section(p, L["TAMAÑO MASCOTA (PET)"], y) y = y - 22
	Size(1, L["ESCALA PET"], 0.6, 2, 0.05, "scalePet", 1, true)
	Size(2, L["ANCHO PET"], 80, 300, 2, "petW", 140, true, "%d")
	Size(1, L["ALTO PET"], 20, 90, 1, "petH", MiniH("pet"), true, "%d")
	Font(2, L["LETRA PET"], "fontPet")
	y = y - 8

	-- Grupo (PF-1) y banda (RD-1 hasta 20 · RD-2 de 21 a 40): en vivo fuera de combate
	Section(p, L["TAMAÑO GRUPO (PF-1)"], y) y = y - 22
	local function GroupSize(col, label, minV, maxV, step, db, key, default, apply)
		Add(col, label, minV, maxV, step,
			function() local t = HUI.db[db] or {} return t[key] or default end,
			function(v)
				HUI.db[db] = HUI.db[db] or {}
				HUI.db[db][key] = v
				local mod = HUI.modules[apply]
				if mod and mod.ApplySize then mod:ApplySize() end
			end, "%d")
	end
	local function GroupFont(col, label, db, apply)
		Add(col, label, 0.6, 1.8, 0.05,
			function() local t = HUI.db[db] or {} return t.font or 1 end,
			function(v)
				HUI.db[db] = HUI.db[db] or {}
				HUI.db[db].font = v
				local mod = HUI.modules[apply]
				if mod and mod.ApplyFonts then mod:ApplyFonts() end
			end, "%.2f")
	end
	LayoutScale(1, L["ESCALA GRUPO"], "party", "HardwareUI_Party")
	GroupFont(2, L["LETRA GRUPO"], "party", "Party")
	GroupSize(1, L["ANCHO GRUPO"], 80, 260, 2, "party", "width", 130, "Party")
	GroupSize(2, L["ALTO GRUPO"], 20, 60, 1, "party", "height", 32, "Party")
	GroupSize(1, L["ALTO VIDA GRUPO"], 3, 30, 1, "party", "hpHeight", 7, "Party")
	GroupSize(2, L["ALTO PODER GRUPO"], 0, 10, 1, "party", "pwHeight", 3, "Party")
	GroupSize(1, L["SEPARACIÓN GRUPO"], 0, 20, 1, "party", "gap", 5, "Party")
	y = y - 25
	y = y - 6

	Section(p, L["TAMAÑO BANDA (RD-1 HASTA 20 · RD-2 DE 21 A 40)"], y) y = y - 22
	LayoutScale(1, L["ESCALA RD-1"], "raid20", "HardwareUI_raid20")
	LayoutScale(2, L["ESCALA RD-2"], "raid40", "HardwareUI_raid40")
	GroupSize(1, L["ANCHO RD-1"], 50, 200, 2, "raid", "w20", 96, "Raid")
	GroupSize(2, L["ANCHO RD-2"], 50, 200, 2, "raid", "w40", 96, "Raid")
	GroupSize(1, L["ALTO RD-1"], 16, 64, 1, "raid", "h20", 36, "Raid")
	GroupSize(2, L["ALTO RD-2"], 16, 64, 1, "raid", "h40", 36, "Raid")
	GroupFont(1, L["LETRA BANDA"], "raid", "Raid")
	GroupSize(2, L["ALTO PODER BANDA"], 0, 8, 1, "raid", "pwHeight", 2, "Raid")
	y = y - 6
	local vp = Button(p, L["VER GRUPO"], 110, 20, function() if HUI.tests.party then HUI.tests.party() end end)
	vp:SetPoint("TOPLEFT", 0, y)
	local vr = Button(p, L["VER BANDA"], 110, 20, function() if HUI.tests.raid then HUI.tests.raid() end end)
	vr:SetPoint("LEFT", vp, "RIGHT", 6, 0)
	local gr = Button(p, L["RESTABLECER"], 110, 20, function()
		for _, k in ipairs({ "width", "height", "hpHeight", "gap", "font", "pwHeight" }) do if HUI.db.party then HUI.db.party[k] = nil end end
		for _, k in ipairs({ "w20", "h20", "w40", "h40", "font", "pwHeight" }) do if HUI.db.raid then HUI.db.raid[k] = nil end end
		if HUI.layout then
			for _, k in ipairs({ "party", "raid20", "raid40" }) do HUI.layout.scales[k] = nil end
			for _, n in ipairs({ "HardwareUI_Party", "HardwareUI_raid20", "HardwareUI_raid40" }) do
				if _G[n] then HUI:ApplyLayout(_G[n]) end
			end
		end
		for _, m in ipairs({ "Party", "Raid" }) do
			local mod = HUI.modules[m]
			if mod and mod.ApplySize then mod:ApplySize() end
			if mod and mod.ApplyFonts then mod:ApplyFonts() end
		end
		CF:RefreshUnits()
	end)
	gr:SetPoint("LEFT", vr, "RIGHT", 6, 0)
	y = y - 24
	local gn = Label(p, L["VER GRUPO / VER BANDA muestran marcos de prueba (repite para quitarlos). ALTO PODER 0 = sin barra de recurso. En combate el cambio espera a que salgas."], 8)
	gn:SetPoint("TOPLEFT", 0, y)
	y = y - 18

	local note = Label(p, L["Arrastra la barra o escribe el número en la casilla y pulsa Enter (Esc cancela)."], 8)
	note:SetPoint("TOPLEFT", 0, y)
	y = y - 22
	local reset = Button(p, L["RESTABLECER TAMAÑO"], 170, 20, function()
		for _, k in ipairs(SIZE_KEYS) do u[k] = nil end
		if HUI.layout then
			for _, which in ipairs({ "player", "target" }) do
				HUI.layout.scales["cast_" .. which] = nil
				local h = _G["HardwareUI_Cast_" .. which]
				if h then HUI:ApplyLayout(h) end
			end
		end
		ApplyUnitSizes()
		if HUI.UF and HUI.UF.Rebuild then HUI.UF:Rebuild() end
		CF:RefreshUnits()
	end)
	reset:SetPoint("TOPLEFT", 0, y)
end

---------------------------------------------------------------------------
-- NAMEPLATES (placas de nombre): tamaño, objetivo, aggro · todo en vivo
---------------------------------------------------------------------------
local function ApplyPlates()
	local np = HUI.modules.Nameplates
	if np and np.ApplySettings then np:ApplySettings() end
end

function CF:BuildPlates(p)
	local np = HUI.db.nameplates
	local y = 0
	self.plateRows, self.plateSliders = {}, {}
	local function SliderRow(label, minV, maxV, step, key, default, fmt)
		local l = Label(p, label)
		l:SetPoint("TOPLEFT", 0, y - 4)
		local sl = Slider(p, 300, minV, maxV, step,
			function() return np[key] or default end,
			function(v) np[key] = v ApplyPlates() end, fmt or "%.2f")
		sl:SetPoint("TOPLEFT", 150, y)
		self.plateSliders[#self.plateSliders + 1] = sl
		y = y - 28
	end
	local function Row(label, key, default, items, w)
		local l = Label(p, label)
		l:SetPoint("TOPLEFT", 0, y - 4)
		local c = Choice(p, items or { { true, L["SÍ"] }, { false, "NO" } }, w or 70,
			function() if np[key] == nil then return default end return np[key] end,
			function(v) np[key] = v ApplyPlates() end)
		c:SetPoint("TOPLEFT", p, "TOPLEFT", 150, y)
		self.plateRows[#self.plateRows + 1] = c
		y = y - 26
	end
	Section(p, L["TAMAÑO"], y) y = y - 22
	SliderRow(L["ESCALA PLACAS"], 0.6, 2, 0.05, "scale", 1)
	SliderRow(L["EXTRA OBJETIVO"], 1, 1.6, 0.05, "targetScale", 1.1)
	SliderRow(L["ANCHO PLACA"], 120, 320, 2, "width", 180, "%d")
	SliderRow(L["ALTO PLACA"], 18, 44, 1, "height", 24, "%d")
	local n1 = Label(p, L["EXTRA OBJETIVO = tu objetivo se ve más grande que el resto (1.00 = igual)."], 8)
	n1:SetPoint("TOPLEFT", 0, y)
	y = y - 22

	Section(p, L["OBJETIVO"], y) y = y - 22
	Row(L["FLECHAS"], "arrows", true)
	Row(L["ESTILO DE FLECHA"], "arrowStyle", "CHEVRON",
		{ { "CHEVRON", ">" }, { "DOUBLE", ">>" }, { "ARROW", "-->" }, { "TRIANGLE", L["TRIÁNGULO"] } }, 70)
	Row(L["COLOR DE FLECHA"], "arrowColor", "WHITE",
		{ { "WHITE", L["BLANCO"] }, { "ACCENT", L["ACENTO"] }, { "YELLOW", L["AMARILLO"] },
		  { "GREEN", L["VERDE"] }, { "CLASS", L["CLASE"] } }, 70)
	Row(L["ANIMADA"], "arrowAnim", true)
	Row(L["ATENUAR LAS DEMÁS"], "dimOthers", false)

	Section(p, L["AGGRO"], y) y = y - 22
	Row(L["QUIÉN TIENE EL AGGRO"], "aggro", true)
	local n2 = Label(p, L["Nombre a la derecha de la placa · franja izquierda con tu amenaza (tanque: verde = lo tienes)."], 8)
	n2:SetPoint("TOPLEFT", 0, y)
	y = y - 22

	local reset = Button(p, L["RESTABLECER"], 130, 20, function()
		np.scale, np.targetScale, np.arrows, np.dimOthers, np.aggro = 1, 1.1, true, false, true
		np.width, np.height = nil, nil
		np.arrowStyle, np.arrowColor, np.arrowAnim = "CHEVRON", "WHITE", true
		ApplyPlates()
		CF:RefreshPlates()
	end)
	reset:SetPoint("TOPLEFT", 0, y - 6)
end

function CF:RefreshPlates()
	for _, r in ipairs(self.plateRows or {}) do r:Refresh() end
	for _, sl in ipairs(self.plateSliders or {}) do sl:Refresh() end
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
	local n = Label(p, L["ESCALA se suma a la escala de HardwareUI (GENERAL). Casilla, columnas y espacio cambian el porte de la ventana. Fuera de combate."], 8)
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

	-- Diseño de CX-1: clásico o con el minimapa dentro (en vivo, fuera de combate)
	Section(p, L["DISEÑO DE CX-1"], y) y = y - 22
	HUI.db.console = HUI.db.console or {}
	self.cxLayout = Choice(p, { { "CLASSIC", L["CLÁSICO"] }, { "A", L["A · COMPACTA"] }, { "B", L["B · GRANDE"] } }, 110,
		function() return HUI:ConsoleLayout() end,
		function(v)
			if v == HUI:ConsoleLayout() then return end
			-- Reordena según AL CAMBIAR DE DISEÑO (Arrange.lua)
			if HUI.SwitchConsoleLayout then return HUI:SwitchConsoleLayout(v) end
			HUI.db.console.layout = (v ~= "CLASSIC") and v or nil
			local cx = HUI.modules.Console
			if cx and cx.ApplyLayout then cx:ApplyLayout() end
		end)
	self.cxLayout:SetPoint("TOPLEFT", p, "TOPLEFT", 0, y)
	local ln = Label(p, L["A y B: BANK A · MAIN a la izquierda y BANK B a la derecha, en 2 filas de 6, con el minimapa al centro (NV-1 y su APPS pasan a CX-1). B: ranuras y mapa más grandes."], 8)
	ln:SetPoint("TOPLEFT", 0, y - 28)
	ln:SetWidth(CW)
	ln:SetJustifyH("LEFT")
	y = y - 50
	-- Filas extra (A / B): una barra EX bajo cada banco
	local extras = { { "NONE", L["NINGUNA"] } }
	for n = 3, 8 do extras[#extras + 1] = { "bar" .. n, "EX-" .. (n - 2) } end
	self.cxExtras = {}
	for _, def in ipairs({ { "extraA", L["3.ª FILA BANK A"], "extraB" }, { "extraB", L["3.ª FILA BANK B"], "extraA" } }) do
		local key, other = def[1], def[3]
		local xl = Label(p, def[2])
		xl:SetPoint("TOPLEFT", 0, y - 4)
		local c = Choice(p, extras, 62,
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
		y = y - 26
	end
	local xn = Label(p, L["Solo con A y B: los botones de esa barra EX pasan a CX-1 bajo el banco (6 por fila; con más de 6, dos filas) y su panel suelto se oculta. Tamaño y espacio: los del banco. Cuántos: BOTONES de esa barra."], 8)
	xn:SetPoint("TOPLEFT", 0, y - 2)
	xn:SetWidth(CW)
	xn:SetJustifyH("LEFT")
	y = y - 32

	-- Qué pasa con el resto de paneles al cambiar de diseño + Edit Mode
	Section(p, L["AL CAMBIAR DE DISEÑO"], y) y = y - 22
	local function CXRow(label, items, w, get, set)
		local l = Label(p, label)
		l:SetPoint("TOPLEFT", 0, y - 4)
		local c = Choice(p, items, w, get, function(v) set(v) CF:RefreshBars() end)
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
		function(v) HUI.db.console.memory = (v == false) and false or nil end)
	local forget = Button(p, L["OLVIDAR LA DE ESTE DISEÑO"], 170, 20, function()
		if HUI.ForgetConsoleMemory then HUI:ForgetConsoleMemory() end
	end)
	forget:SetPoint("TOPLEFT", p, "TOPLEFT", 170 + 46 + 16, y + 26)
	local mn = Label(p, L["REORDENAR: cada diseño recuerda sus posiciones (en el perfil de diseño activo); la primera vez aplica la DISTRIBUCIÓN. SOLO SUBIR: tus posiciones, y lo que está encima de CX-1 sube o baja lo que cambió su alto. Ctrl+Z deshace."], 8)
	mn:SetPoint("TOPLEFT", 0, y - 2)
	mn:SetWidth(CW)
	mn:SetJustifyH("LEFT")
	y = y - 34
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
	CXRow(L["EDIT MODE DE BLIZZARD"], { { "HUI", L["LAYOUT HARDWAREUI"] }, { "OFF", L["NO TOCAR"] } }, 130,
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
	local en = Label(p, L["Crea un diseño de cuenta «HardwareUI» en el Edit Mode, lo activa y coloca el Cooldown Manager, la barra de encuentro, el talking head y el asiento de vehículo según los paneles (barras 1-8 a 12 iconos). Lo que muevas a mano en el Edit Mode ya no se toca. VOLVER A MI LAYOUT reactiva el que tenías."], 8)
	en:SetPoint("TOPLEFT", 0, y - 2)
	en:SetWidth(CW)
	en:SetJustifyH("LEFT")
	y = y - 42

	Section(p, L["BARRAS DE ACCIÓN (1 A 8)"], y) y = y - 18
	local note = Label(p, L["Barras 1 y 2 = AB-1 y AB-2 (en CX-1 o en panel propio). Barras 3 a 8 = barras extra EX-1 … EX-6. Elige una y ajústala; se aplica al momento (fuera de combate). Muévelas con /hui unlock."], 8)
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
	local function InConsole()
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
end

function CF:RefreshBars()
	if self.cxLayout then self.cxLayout:Refresh() end
	for _, c in ipairs(self.cxExtras or {}) do c:Refresh() end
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
	function b:SetOn(on) self.on = on and true or false self:SetColor(on and GREEN or nil) end
	b:SetScript("OnLeave", function(self) self.bg:SetVertexColor(unpack(self.col or C.bgHi)) end)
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
	local all = Button(p, L["LAS 4 DE HARDWAREUI"], 116, 22, function()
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
	HUI:CreateBackground(box, C.bgHi)
	HUI:CreateBorder(box)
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
	create:SetColor(GREEN)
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

	Section(p, L["RESTABLECER"], y) y = y - 24
	local reset = Button(p, L["CHAT DE BLIZZARD DE FÁBRICA"], 220, 24, function() StaticPopup_Show("HARDWAREUI_CHAT_RESET") end)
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
	local note = Label(p, L["Pociones, frascos, comida y vendas de tus bolsas. Se aplica al momento (fuera de combate). Muévelo con /hui unlock; Alt + clic derecho en un objeto lo oculta."], 8)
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
	HUI:CreateBackground(search, TRACK)
	HUI:CreateBorder(search)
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
	HUI:CreateBackground(list, TRACK)
	HUI:CreateBorder(list)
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
		HUI:CreateBackground(box, C.bg)
		HUI:CreateBorder(box)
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
			if CF.mtView ~= s.entry then s.bg:SetVertexColor(C.bgHi[1], C.bgHi[2], C.bgHi[3], 1) end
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
	local f = HUI:CreatePanel("HardwareUI_MountPreview", self.frame, { code = "MV-1", title = "Mount", width = MV_W, height = 420 })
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
	HUI:CreateBackground(well, TRACK)
	HUI:CreateBorder(well)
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

	local function Q(k) return function() return not (HUI.db.quests and HUI.db.quests[k] == false) end end
	local function QS(k) return function(v) HUI.db.quests = HUI.db.quests or {} HUI.db.quests[k] = v end end
	Section(p, L["QA-1 MISIONES"], y) y = y - 22
	Add(Choice(p, { { true, L["ACEPTAR SOLO"] }, { false, L["ACEPTAR A MANO"] } }, 136, Q("accept"), QS("accept")))
	Add(Choice(p, { { true, L["ENTREGAR SOLO"] }, { false, L["ENTREGAR A MANO"] } }, 136, Q("turnIn"), QS("turnIn")), 324)
	y = y - 26
	Note(L["MAYÚS al hablar con el PNJ = a mano. Con varias recompensas no elige: marca con una moneda la que más vale y espera tu clic."])

	Section(p, L["YC-1 VENDEDOR"], y) y = y - 22
	Add(Choice(p, { { true, L["YA CONOCIDO: VERDE"] }, { false, L["YA CONOCIDO: NADA"] } }, 150,
		function() return not (HUI.db.known and HUI.db.known.enabled == false) end,
		function(v) HUI.db.known = HUI.db.known or {} HUI.db.known.enabled = v CF:NeedReload() end))
	y = y - 26
	Note(L["Recetas, monturas, juguetes y apariencias que ya aprendiste: icono en verde en el vendedor."])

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
	self.utilChoices = list
end

function CF:RefreshUtilities()
	for _, c in ipairs(self.utilChoices or {}) do c:Refresh() end
end

---------------------------------------------------------------------------
-- MODULES
---------------------------------------------------------------------------
local MODULE_NAMES = {
	DataBar = L["IP-1 barra de datos"], Menu = L["MN-1 menú"], Chat = "CH-1 chat", Objectives = L["OT-1 misiones"],
	UnitFrames = L["UF unit frames / jefes"], Console = L["CX-1 consola"], ActionBars = L["Barras de acción"],
	Nameplates = L["Placas de nombre"], Camp = L["CM-1 campamento (Forever)"], Party = L["PF-1 grupo"], Cooldowns = "Cooldown Manager",
	Extras = L["EX-1 zona / botón extra"], Combat = L["CB-1 temporizador de combate"], Arcade = L["AR-1 arcade de vuelo"], Raid = L["RD banda"], Minimap = L["NV-1 minimapa"], Loot = L["LT-1 botín"], LootRoll = L["LR-1 tiradas de grupo"],
	DamageMeter = L["DM-1 medidor de daño"], Buffs = "BF-1 buffs", Bags = L["Skin bolsas/banco Blizzard"], Inventory = L["BG-1 bolsa propia"], Bank = L["BK-1 banco propio"], Stock = L["ST-1 objetos de alts"], Reminders = L["RM-1 recordatorios"], Threat = L["TH-1 amenaza (Forever)"], Fishing = L["Pesca doble clic (Forever)"], Mythic = L["MK-1 temporizador M+"], Skyriding = L["VG-1 vigor (vuelo dinámico)"], RaidCDs = L["BR-1 rez / ansia"], QoL = L["Correo alts · compra · repartir"], Character = L["CP-1 panel de personaje"], Ammo = L["AM-1 munición (Forever)"], Drawer = "DR-1 drawer",
	Consumables = L["CN-1 consumibles"], Markers = L["TM-1 marcas de objetivo"], Meter = L["DM-1 medidor propio"], Tooltip = "TT-1 tooltips",
	Swing = L["SW-1 golpe / disparo automático (Forever)"], Uprank = L["Subir rangos en las barras (Forever)"],
	Gather = L["Recolección en el tooltip (Forever)"], LootFeed = L["FD-1 botín y oro por hora"],
	LevelUp = L["Aviso de subida de nivel"], Stance = L["AS-1 aspecto / forma y armas (Forever)"],
	DialogKeys = L["Teclas para diálogos (espacio, 1-9)"], Quickdraw = L["QD-1 quickdraw (anillo de acciones)"],
	CombatText = L["CT-1 texto de combate propio"],
	Skins = L["SK skin mapa/hechizos/menú"], Quests = L["QA-1 misiones automáticas"], Known = L["YC-1 ya conocido (vendedor)"], Merchant = L["Vendedor ancho (20 por página)"], ClickCast = L["CC click cast (ratón y teclas)"], Scenes = L["Cinemáticas y cabeza parlante"], Professions = L["PR-1 profesiones"], MountBar = L["MT-1 monturas"],
}

function CF:BuildModules(p)
	Section(p, L["MÓDULOS"], 0)
	local note = Label(p, L["Desactivar un módulo devuelve el elemento original de Blizzard (al recargar)."], 8)
	note:SetPoint("TOPLEFT", 0, -18)
	self.modButtons = {}
	-- Siempre en orden alfabético (por el nombre que se ve, sin mayúsculas ni
	-- tildes), de arriba abajo en la columna izquierda y luego la derecha
	local function SortKey(n)
		local t = MODULE_NAMES[n]:lower()
		for from, to in pairs({ ["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ü"] = "u", ["ñ"] = "n~" }) do
			t = t:gsub(from, to)
		end
		return t
	end
	local list = {}
	for _, name in ipairs(HUI.moduleOrder) do
		if MODULE_NAMES[name] then list[#list + 1] = name end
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
			AddWords(p, MODULE_NAMES[name])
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
		b.text:SetText(MODULE_NAMES[b.module])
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
	if not body then return nil, L["no es un perfil de HardwareUI"] end
	local fn, err = loadstring("return " .. body)
	if not fn then return nil, err end
	setfenv(fn, {}) -- sin acceso a nada: solo datos
	local ok, data = pcall(fn)
	if not ok or type(data) ~= "table" then return nil, L["datos inválidos"] end
	return data
end

function CF:BuildProfiles(p)
	Section(p, L["DÓNDE SE GUARDA"], 0)
	local where = Label(p, L["Cuenta:     WTF\\Account\\<CUENTA>\\SavedVariables\\HardwareUI.lua\n"] ..
		L["Personaje: WTF\\Account\\<CUENTA>\\<REINO>\\<PJ>\\SavedVariables\\HardwareUI.lua\n"] ..
		L["Se escribe al recargar (/reload) o al salir del juego."], 8, C.text)
	where:SetPoint("TOPLEFT", 0, -18)
	where:SetJustifyH("LEFT")
	where:SetWordWrap(true)
	where:SetWidth(CW)

	Section(p, L["DISEÑO ACTIVO (POSICIÓN, ESCALA, OPACIDAD)"], -70)
	local names = {}
	for _, n in ipairs(HUI.LAYOUT_NAMES) do names[#names + 1] = { n, L["PERFIL "] .. n } end
	self.layoutChoice = Choice(p, names, 90, function() return HUI.layoutName end,
		function(v) HUI:SetLayout(v) end)
	self.layoutChoice:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -92)
	self.perChar = Choice(p, { { true, L["POR PERSONAJE"] }, { false, L["COMPARTIDO (CUENTA)"] } }, 150,
		function() return HUI.char.perCharacter and true or false end,
		function(v)
			HUI.char.perCharacter = v or nil
			HUI.char.layout = v and HUI.layoutName or nil
		end)
	self.perChar:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -118)

	local cl = Label(p, L["COPIAR EL ACTIVO A:"])
	cl:SetPoint("TOPLEFT", 0, -150)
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
		b:SetPoint("TOPLEFT", x, -146)
		x = x + 34
	end
	local reset = Button(p, L["RESTABLECER EL ACTIVO"], 170, 20, function() StaticPopup_Show("HARDWAREUI_RESET_ALL") end)
	reset:SetPoint("TOPLEFT", x + 16, -146)

	Section(p, L["EXPORTAR / IMPORTAR (ESTILO + DISEÑO ACTIVO)"], -182)
	local box = CreateFrame("EditBox", nil, p)
	box:SetSize(CW, 60)
	box:SetPoint("TOPLEFT", 0, -202)
	box:SetMultiLine(true)
	box:SetAutoFocus(false)
	box:SetFont(M.font, HUI:FS(9), "")
	box:SetTextInsets(6, 6, 6, 6)
	box:SetMaxLetters(0)
	HUI:CreateBackground(box, C.bgHi)
	HUI:CreateBorder(box)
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
	self.layoutChoice:Refresh()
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
		{ "", "/hui", L["abrir esta configuración"] },
		{ "unlock", "/hui unlock · lock", L["modo de edición (o la tecla MOVE)"] },
		{ "reset", "/hui reset", L["restablecer el diseño activo"] },
		{ "drawer", "/hui drawer [pestaña]", L["calendario, temporizador, volumen, CPU"] },
		{ "test", "/hui test party|boss|raid", L["vistas de prueba"] },
		{ "chat", "/hui chat", L["crear pestañas Party/Whisper/Guild/Loot"] },
		{ "np", "/hui np", L["activar/desactivar placas de nombre"] },
		{ "chatfont", "/hui chatfont", L["fuente del chat HUI/Blizzard"] },
		{ "perf", "/hui perf", L["medir CPU del addon"] },
		{ "debug", "/hui debug", L["guardar diagnóstico (luego /reload)"] },
	}
	local seen, rows = { lock = true }, {}
	for _, e in ipairs(base) do seen[e[1]] = true rows[#rows + 1] = { e[2], e[3] } end
	local extra = {}
	for cmd, def in pairs(HUI.commands or {}) do
		if not seen[cmd] then extra[#extra + 1] = { "/hui " .. cmd, def.help or "" } end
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
	local about = Label(p, "HardwareUI " .. v .. L[" · interfaz estilo hardware inspirada en SPEC-01 (MIT).\n"] ..
		L["Fuentes OFL (Google Fonts) · iconos Lucide (ISC)."], 9, C.text)
	about:SetPoint("TOPLEFT", 0, y - 20)
	about:SetWidth(CW)
	about:SetJustifyH("LEFT")
	about:SetWordWrap(true)
end

---------------------------------------------------------------------------
-- Ventana
---------------------------------------------------------------------------
local SECTIONS = {
	{ "GENERAL", "settings" }, { "STYLE", "palette" }, { "CHAT", "message_circle" }, { "OBJECTIVES", "scroll_text" }, { "UNIT FRAMES", "square_user" },
	{ "BARS", "layout_grid" }, { "CONSUMABLES", "heart_pulse" }, { "MOUNTS", "tac_mount" }, { "NAMEPLATES", "map_pin" }, { "BAGS", "backpack" }, { "KEYBINDS", "keyboard" }, { "CLICK CAST", "swords" }, { "MODULES", "layers" }, { "UTILITIES", "sparkles" }, { "PROFILES", "user" },
	{ "HELP", "book_open" },
}

-- Barra lateral agrupada (clic en el grupo = su primera página)
local NAV_GROUPS = {
	{ L["INTERFAZ"], { "GENERAL", "STYLE", "CHAT", "OBJECTIVES", "PROFILES" } },
	{ "FRAMES", { "UNIT FRAMES", "NAMEPLATES", "BAGS" } },
	{ L["BARRAS Y TECLAS"], { "BARS", "CONSUMABLES", "MOUNTS", "KEYBINDS", "CLICK CAST" } },
	{ "EXTRAS", { "MODULES", "UTILITIES", "HELP" } },
}
-- MK-1 (Mítica+) solo existe en Retail
if not HUI.IS_FOREVER then
	table.insert(SECTIONS, #SECTIONS, { "MYTHIC+", "trophy" })
	table.insert(NAV_GROUPS[4][2], 3, "MYTHIC+")
end

local BUILDERS = {
	GENERAL = "BuildGeneral", STYLE = "BuildStyle", ["UNIT FRAMES"] = "BuildUnits",
	BARS = "BuildBars", CHAT = "BuildChat", CONSUMABLES = "BuildConsumables", MOUNTS = "BuildMounts", UTILITIES = "BuildUtilities", NAMEPLATES = "BuildPlates", BAGS = "BuildBags", KEYBINDS = "BuildKeybinds", ["CLICK CAST"] = "BuildClickCast", MODULES = "BuildModules",
	PROFILES = "BuildProfiles", HELP = "BuildHelp", ["MYTHIC+"] = "BuildMythic",
	OBJECTIVES = "BuildObjectives",
}

function CF:Build()
	Palette()
	local f = HUI:CreatePanel("HardwareUI_Config", UIParent, { width = W, height = H })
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
	tinsert(UISpecialFrames, "HardwareUI_Config")
	self.frame = f
	-- Tamaño de la ventana: Ctrl + rueda (se guarda)
	-- Una vez (2026-12-01): HUB-1 un 20 % más grande para leerlo mejor
	if not HUI.db.configScaleV2 then
		HUI.db.configScaleV2 = true
		HUI.db.configScale = math.min(1.8, (HUI.db.configScale or 1.0) + 0.2)
	end
	f:SetScale(HUI.db.configScale or 1.2)
	local function ScaleWheel(delta)
		local v = math.max(0.7, math.min(2.2, (HUI.db.configScale or 1.2) + delta * 0.05))
		HUI.db.configScale = v
		f:SetScale(v)
	end
	f:EnableMouseWheel(true)
	f:SetScript("OnMouseWheel", function(_, delta) if IsControlKeyDown() then ScaleWheel(delta) end end)

	-- Cabecera:  HARDWAREUI / HUB-1            [MOVE UI] [DRAWER] [×]
	--            SECCIÓN
	-- Logo (H en cuña) a la izquierda del título
	local logo = HUI:CreateLogo(f, 38)
	logo:SetPoint("TOPLEFT", 14, -10)
	local title = HUI:CreateText(f, 18, C.text, true)
	title:SetPoint("TOPLEFT", logo, "TOPRIGHT", 8, -4)
	title:SetText("HARDWAREUI / HUB-1")
	local sub = HUI:CreateText(f, 9, C.dim, true)
	sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 1, -5)
	self.subtitle = sub
	local close = Button(f, "×", 26, 26, function() f:Hide() end)
	close:SetPoint("TOPRIGHT", -14, -14)
	local move = Button(f, "MOVE UI", 96, 26, function()
		f:Hide()
		HUI:SetLocked(false)
	end)
	move:SetPoint("RIGHT", close, "LEFT", -8, 0)
	local drawer = Button(f, "DRAWER", 90, 26, function() if HUI.ToggleDrawer then HUI:ToggleDrawer() end end)
	drawer:SetPoint("RIGHT", move, "LEFT", -6, 0)
	local hl = HUI:CreateLine(f)
	hl:SetPoint("TOPLEFT", 12, -HEADER_H + 4)
	hl:SetPoint("TOPRIGHT", -12, -HEADER_H + 4)

	-- Barra lateral: buscador + grupos
	local nav = CreateFrame("Frame", nil, f)
	nav:SetPoint("TOPLEFT", 12, -HEADER_H - 6)
	nav:SetPoint("BOTTOMLEFT", 12, 44)
	nav:SetWidth(NAV_W - 4)
	self.nav = nav
	local vl = HUI:CreateLine(f, nil, true)
	vl:SetPoint("TOPLEFT", nav, "TOPRIGHT", 7, 0)
	vl:SetPoint("BOTTOMLEFT", nav, "BOTTOMRIGHT", 7, 0)

	local search = CreateFrame("EditBox", nil, nav)
	search:SetSize(NAV_W - 4, 26)
	search:SetPoint("TOPLEFT")
	search:SetAutoFocus(false)
	search:SetFont(M.font, HUI:FS(10), "")
	search:SetTextColor(unpack(C.text))
	search:SetTextInsets(10, 10, 0, 0)
	search:SetMaxLetters(30)
	HUI:CreateBackground(search, TRACK)
	HUI:CreateBorder(search)
	local ph = HUI:CreateText(search, 10, C.dim)
	ph:SetPoint("LEFT", 10, 0)
	ph:SetText(L["Buscar"])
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
	for _, g in ipairs(NAV_GROUPS) do
		local gb = CreateFrame("Button", nil, nav)
		gb:SetSize(NAV_W - 4, 20)
		gb.led = HUI:CreateLED(gb, 5)
		gb.led:SetPoint("LEFT", 4, 0)
		gb.text = HUI:CreateText(gb, 9, C.text, true)
		gb.text:SetPoint("LEFT", 16, 0)
		gb.text:SetText(g[1])
		gb.items = {}
		gb:SetScript("OnClick", function()
			HUI:Sound("click")
			for _, it in ipairs(gb.items) do if it:IsShown() then return CF:Select(it.name) end end
		end)
		for _, name in ipairs(g[2]) do
			local it = CreateFrame("Button", nil, nav)
			it:SetSize(NAV_W - 12, 19)
			it.bg = HUI:CreateBackground(it, C.bgHi)
			it.bg:SetVertexColor(unpack(CLEAR))
			it.dot = HUI:CreateLED(it, 4)
			it.dot:SetPoint("LEFT", 8, 0)
			it.text = HUI:CreateText(it, 9, C.dim, true)
			it.text:SetPoint("LEFT", 20, 0)
			it.text:SetText(name)
			it.hit = HUI:CreateLED(it, 4) -- coincidencia de búsqueda dentro de la página
			it.hit:SetPoint("RIGHT", -6, 0)
			it.hit:Hide()
			it.name = name
			it:SetScript("OnClick", function() HUI:Sound("click") CF:Select(name) end)
			it:SetScript("OnEnter", function(self) if CF.section ~= name then self.text:SetTextColor(unpack(C.text)) end end)
			it:SetScript("OnLeave", function(self) if CF.section ~= name then self.text:SetTextColor(unpack(C.dim)) end end)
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
	sb:SetPoint("TOPRIGHT", f, "TOPRIGHT", -8, -HEADER_H - 6)
	sb:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -8, 44)
	sb:SetWidth(3)
	local sbt = sb:CreateTexture(nil, "BACKGROUND")
	sbt:SetAllPoints()
	sbt:SetColorTexture(C.border[1], C.border[2], C.border[3], 0.6)
	sb.thumb = sb:CreateTexture(nil, "ARTWORK")
	sb.thumb:SetColorTexture(C.dim[1], C.dim[2], C.dim[3], 1)
	sb.thumb:SetWidth(3)
	self.scrollbar = sb

	for _, sdef in ipairs(SECTIONS) do
		local page = self.pages[sdef[1]]
		self[BUILDERS[sdef[1]]](self, page)
		LayoutCards(page)
		page.search = Norm(table.concat(page.words, " "))
	end

	-- Barra inferior
	local reload = Button(f, "RELOAD UI", 110, 24, function() ReloadUI() end)
	reload:SetPoint("BOTTOMRIGHT", -12, 10)
	reload:SetColor(GREEN)
	self.reloadButton = reload
	-- Aviso con LED de verdad (el carácter "●" no existe en nuestras fuentes)
	local note = CreateFrame("Frame", nil, f)
	note:SetSize(260, 16)
	note:SetPoint("RIGHT", reload, "LEFT", -10, 0)
	local nt = HUI:CreateText(note, 9, C.accent, true)
	nt:SetPoint("RIGHT")
	nt:SetText(L["HAY CAMBIOS PENDIENTES DE RECARGAR"])
	local nled = HUI:CreateLED(note, 6)
	nled:SetPoint("RIGHT", nt, "LEFT", -6, 0)
	nled:SetState("alert")
	note:Hide()
	self.reloadNote = note
	local ver = HUI:CreateText(f, 8, C.dim)
	ver:SetPoint("BOTTOMLEFT", 14, 16)
	ver:SetText(L["Perfil activo: —"])
	self.footer = ver

	self:FilterNav("")
	self:Select("GENERAL")
end

-- Coloca grupos y páginas de la barra lateral; con texto, solo lo que coincide
function CF:FilterNav(q)
	q = Norm(q or ""):gsub("^%s+", ""):gsub("%s+$", "")
	local y = -36
	self.firstMatch = nil
	for _, gb in ipairs(self.navGroups) do
		local any = false
		for _, it in ipairs(gb.items) do
			local page = self.pages[it.name]
			local inName = Norm(it.name):find(q, 1, true)
			local inPage = page.search and page.search:find(q, 1, true)
			local show = q == "" or inName or inPage
			it:SetShown(show and true or false)
			it.hit:SetShown(q ~= "" and inPage and true or false)
			if show then any = true end
		end
		gb:SetShown(any)
		if any then
			gb:ClearAllPoints()
			gb:SetPoint("TOPLEFT", 0, y)
			y = y - 21
			for _, it in ipairs(gb.items) do
				if it:IsShown() then
					it:ClearAllPoints()
					it:SetPoint("TOPLEFT", 8, y)
					y = y - 21
					self.firstMatch = self.firstMatch or it.name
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
		it.bg:SetVertexColor(unpack(sel and SEL or CLEAR))
		it.text:SetTextColor(unpack(sel and C.text or C.dim))
		it.dot:SetState(sel and "on" or "off")
	end
	self.subtitle:SetText(name)
	if name == "GENERAL" then self:RefreshGeneral()
	elseif name == "STYLE" then self:RefreshStyle()
	elseif name == "UNIT FRAMES" then self:RefreshUnits()
	elseif name == "BARS" then self:RefreshBars()
	elseif name == "CHAT" then self:RefreshChat()
	elseif name == "CONSUMABLES" then self:RefreshConsumables()
	elseif name == "MOUNTS" then self:RefreshMounts()
	elseif name == "UTILITIES" then self:RefreshUtilities()
	elseif name == "NAMEPLATES" then self:RefreshPlates()
	elseif name == "BAGS" then self:RefreshBags()
	elseif name == "KEYBINDS" then self:RefreshKeybinds()
	elseif name == "CLICK CAST" then self:RefreshClickCast(true)
	elseif name == "MYTHIC+" then self:RefreshMythic()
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
	if HardwareUI_Drawer and HardwareUI_Drawer:IsShown() then HardwareUI_Drawer:Hide() end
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
	console = "BARS", stance = "BARS", pet = "BARS", menu = "BARS",
	consumables = "CONSUMABLES",
	unitframes = "UNIT FRAMES", unittot = "UNIT FRAMES", unitpet = "UNIT FRAMES", party = "UNIT FRAMES",
	bosses = "UNIT FRAMES", raid20 = "UNIT FRAMES", raid40 = "UNIT FRAMES",
	databar = "GENERAL", meter = "GENERAL", tooltip = "GENERAL", mythic = "MYTHIC+",
}
-- Paneles sin soporte movible (los registra su módulo por nombre)
local PAGE_BY_NAME = { HardwareUI_Chat = "CHAT", HardwareUI_Inventory = "BAGS", HardwareUI_Bank = "BAGS" }

function CF:PageFor(f)
	local key = f.huiKey
	if key then
		-- EX-n: soporte "barN" (EX-2 / EX-4 se llaman "side" / "side2")
		local bar = (key == "side" and "bar4") or (key == "side2" and "bar6") or (key:match("^bar%d+$") and key)
		if bar then return "BARS", bar end
		if key:match("^cast_") then return "UNIT FRAMES" end
		if PAGE_BY_KEY[key] then return PAGE_BY_KEY[key] end
	end
	return PAGE_BY_NAME[f:GetName() or ""] or "MODULES"
end

-- Modo mover: clic derecho en la capa de un panel (Core.lua MakeMovable)
function HUI:OpenSettingsFor(frame) CF:OpenFor(frame) end

function CF:OpenFor(panel)
	local page, bar = self:PageFor(panel)
	if bar then self.selBar = bar end
	HUI:ToggleConfig(page)
end

-- Botón del compartimento de addons del minimapa (## AddonCompartmentFunc)
function HardwareUI_OnAddonCompartmentClick()
	HUI:ToggleConfig()
end

function CF:Enable()
	-- (antes de Build: HELP lista los comandos registrados)
	HUI:RegisterCommand("config", L["abrir la configuración"], function() HUI:ToggleConfig() end)
	HUI:RegisterCommand("kb", L["modo de teclas rápido (asignar teclas a las barras)"], function() HUI:QuickKeybind() end)
	HUI:RegisterCommand("click", L["click cast: hechizos y macros al ratón o teclas"], function() HUI:ToggleConfig("CLICK CAST") end)
	self:Build()
	self.frame:HookScript("OnHide", function()
		CF:StopCapture()
		local uf = HUI.UF
		if uf and uf.IsPreviewingCast and uf:IsPreviewingCast() then uf:PreviewCast(false) end
	end)
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("UPDATE_BINDINGS")
	ev:SetScript("OnEvent", function() if CF.section == "KEYBINDS" then CF:RefreshKeybinds() end end)
	self:GameMenuButton()
end

-- Botón HARDWAREUI en el menú del juego (Esc / GM-1), justo debajo de "Opciones".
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
			local btn = menu:AddButton("HardwareUI", function()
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
