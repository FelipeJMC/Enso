-- Enso · Widgets
-- Piezas reutilizables: fuentes, bordes de 1px, LED, paneles con cabecera "CX-1 CONSOLE".

local _, ns = ...
local HUI = ns.HUI
local M, C = HUI.media, HUI.colors

-- Sonidos de interfaz (Media\Sounds\*.ogg, síntesis propia estilo hardware)
-- click · toggle · lock · open · alert · done   — se desactivan con db.sound = false
function HUI:Sound(name)
	if self.db and self.db.sound == false then return end
	PlaySoundFile(M.path .. [[Sounds\]] .. name .. ".ogg", "Master")
end

-- Ayudas para valores que pueden ser secretos (Midnight)
function HUI:SafeUpper(s)
	local ok, r = pcall(string.upper, s)
	return ok and r or s
end

-- Clase de una unidad (token en inglés) o nil si llega SECRETA (Midnight /
-- Forever con PNJ y a veces con el objetivo de tu objetivo): así nunca se usa
-- un secreto como clave de RAID_CLASS_COLORS, CLASS_ICON_TCOORDS...
function HUI:UnitClassToken(unit)
	local ok, _, class = pcall(UnitClass, unit)
	if not ok or class == nil or (issecretvalue and issecretvalue(class)) then return nil end
	return class
end

function HUI:SafeBool(fn, ...)
	local ok, r = pcall(fn, ...)
	if not ok then return false end
	local ok2, b = pcall(function() return r and true or false end)
	return ok2 and b
end

-- Tamaño de letra compensado por el ancho de la fuente elegida (Style.lua: fit)
-- para las fuentes que se ponen directamente con SetFont(M.font...)
function HUI:FS(n)
	return math.max(6, math.floor(n * (self.fontScale or self.fontFit or 1) + 0.5))
end

function HUI:SetFont(fs, size, bold)
	-- Escala de fuente de Configuración > Fonts (se aplica al crear el texto)
	size = math.floor(size * (self.fontScale or 1) + 0.5)
	-- MINIMAL: letra blanca con borde negro (se lee sobre cualquier fondo)
	fs:SetFont(bold and M.fontBold or M.font, size, self.isMinimal and "OUTLINE" or "")
	fs:SetShadowColor(0, 0, 0, self.isMinimal and 0.6 or 0.8)
	fs:SetShadowOffset(1, -1)
end

-- Tamaño de letra de un elemento (HUB-1 > tamaños: LETRA UF-1, LETRA GRUPO...):
-- recorre el marco y sus hijos y pone cada texto a su tamaño original × mult.
-- El tamaño original se guarda la primera vez (fs.huiFontBase), así se puede
-- volver a aplicar con otro valor en vivo. Los textos nuevos (pieles, miembros
-- que crea el juego) se ajustan al volver a llamarlo.
local function ScaleFonts(f, mult, depth)
	if depth > 12 then return end
	for _, r in ipairs({ f:GetRegions() }) do
		if r.GetObjectType and r:GetObjectType() == "FontString" then
			local path, size, flags = r:GetFont()
			if path and size then
				-- textos que se achican solos (HUI:AutoFit, nombres largos): su
				-- tamaño base es el de antes de achicarse, y se vuelve a ajustar
				if not r.huiFontBase then r.huiFontBase = r.huiFitBase or size end
				local want = math.max(5, math.floor(r.huiFontBase * mult + 0.5))
				if r.huiAutoFit then
					r.huiFitBase = want
					HUI:FitText(r, r.huiFitW, r.huiFitMin)
				elseif math.abs(size - want) > 0.01 then
					r:SetFont(path, want, flags or "")
				end
			end
		end
	end
	for _, c in ipairs({ f:GetChildren() }) do ScaleFonts(c, mult, depth + 1) end
end
function HUI:ApplyFontScale(f, mult)
	if f then pcall(ScaleFonts, f, mult or 1, 0) end
end

-- Barra de recurso (maná, ira, energía...) de grupo y banda
-- Textura de las barras (HUB-1 > UNIT FRAMES > TEXTURA DE BARRAS). Texturas propias
-- en gris claro: toman el color de cada barra.
local BAR_TEX = {
	FLAT = M.white,
	SOFT = M.path .. [[Textures\Bars\soft.tga]],
	BEVEL = M.path .. [[Textures\Bars\bevel.tga]],
	BRUSHED = M.path .. [[Textures\Bars\brushed.tga]],
	LINES = M.path .. [[Textures\Bars\lines.tga]],
	GRAIN = M.path .. [[Textures\Bars\grain.tga]],
	-- 2026-12-08 (arte propio)
	CARBON = M.path .. [[Textures\Bars\carbon.tga]],
	HAZARD = M.path .. [[Textures\Bars\hazard.tga]],
	RIDGE = M.path .. [[Textures\Bars\ridge.tga]],
	DOTS = M.path .. [[Textures\Bars\dots.tga]],
	SCAN = M.path .. [[Textures\Bars\scan.tga]],
	SEGMENTS = M.path .. [[Textures\Bars\segments.tga]],
	-- 2026-12-09: brillo arriba (estilo ALEGRE)
	GLOSS = M.path .. [[Textures\Bars\gloss.tga]],
}
HUI.BAR_TEXTURES = { "FLAT", "SOFT", "BEVEL", "BRUSHED", "LINES", "GRAIN",
	"CARBON", "HAZARD", "RIDGE", "DOTS", "SCAN", "SEGMENTS", "GLOSS" }

function HUI:BarTex()
	local k = self.db and self.db.style and self.db.style.barTex
	if not k then k = self.isAlegre and "GLOSS" or "BEVEL" end
	return BAR_TEX[k] or M.white -- por defecto, en relieve (ALEGRE: con brillo)
end

-- Barras que siguen la TEXTURA DE BARRAS: se cambian todas al momento
local texBars = setmetatable({}, { __mode = "k" })
-- noPill: ALEGRE sin cápsula (fichas de banda: las recorta su propia máscara)
function HUI:UseBarTex(bar, noPill)
	texBars[bar] = true
	bar:SetStatusBarTexture(self:BarTex())
	if self.isAlegre and not noPill then self:PillBar(bar) end
end

-- ALEGRE: barra en cápsula (extremos redondos). Máscara sobre el relleno y
-- sobre las texturas del propio marco de la barra (fondo, hundido...), que
-- suelen crearse justo después: se aplica también al siguiente fotograma.
-- ALEGRE v2 (2026-12-10): ya no cápsula sino barra recta con esquinas apenas
-- redondeadas y un borde negro fino alrededor (como la captura de referencia)
local PILL = M.path .. [[Textures\Alegre\rbar.tga]]
function HUI:PillBar(bar)
	if bar.huiPill or not bar.CreateMaskTexture then return end
	local m = bar:CreateMaskTexture()
	m:SetTexture(PILL, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	m:SetAllPoints(bar)
	bar.huiPill = m
	bar.huiMaskFile = PILL -- para las capas que se ponen encima (AddFlow)
	-- Borde negro: en el padre, por detrás, 1 px más grande que la barra
	local p = bar:GetParent()
	if p and p.CreateTexture and p.CreateMaskTexture then
		local o = p:CreateTexture(nil, "BORDER", nil, -8) -- encima del fondo del padre
		o:SetTexture(M.white)
		o:SetVertexColor(0, 0, 0, 0.95)
		o:SetPoint("TOPLEFT", bar, "TOPLEFT", -1, 1)
		o:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 1, -1)
		local om = p:CreateMaskTexture()
		om:SetTexture(PILL, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		om:SetAllPoints(o)
		o:AddMaskTexture(om)
		o:SetShown(bar:IsShown())
		bar:HookScript("OnShow", function() o:Show() end)
		bar:HookScript("OnHide", function() o:Hide() end)
		bar.huiOutline, bar.huiOutlineMask = o, om
	end
	local function Mask()
		local done = bar.huiPillDone or {}
		bar.huiPillDone = done
		local t = bar:GetStatusBarTexture()
		if t and not done[t] then pcall(t.AddMaskTexture, t, m) done[t] = true end
		for _, r in ipairs({ bar:GetRegions() }) do
			if r ~= m and r.AddMaskTexture and r:IsObjectType("Texture") and not done[r] then
				pcall(r.AddMaskTexture, r, m)
				done[r] = true
			end
		end
	end
	Mask()
	C_Timer.After(0, Mask)
end
-- ALEGRE grupo (2026-12-11): cápsula de verdad (extremos del todo redondos)
-- en vez de las esquinas apenas redondeadas de PillBar
local ROUND_PILL = M.path .. [[Textures\pill.tga]]
function HUI:RoundPill(bar)
	if not bar.huiPill then self:PillBar(bar) end
	if bar.huiPill then bar.huiPill:SetTexture(ROUND_PILL, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE") end
	bar.huiMaskFile = ROUND_PILL
	if bar.huiOutlineMask then bar.huiOutlineMask:SetTexture(ROUND_PILL, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE") end
end
function HUI:IsTexBar(bar) return texBars[bar] and true or false end
function HUI:BarTexFile(key) return key and BAR_TEX[key] end
function HUI:SetBarTex(key)
	self.db.style.barTex = key
	local file = self:BarTex()
	for bar in pairs(texBars) do
		-- (las barras con textura propia de su marco no siguen a STYLE)
		if not bar.huiTexOwn then
			-- el mismo objeto de textura: máscaras y degradados se conservan
			local t = bar:GetStatusBarTexture()
			if t then t:SetTexture(file) else bar:SetStatusBarTexture(file) end
		end
	end
	if self.UF and self.UF.RefreshAll then pcall(self.UF.RefreshAll, self.UF) end
end

-- La parte vacía de la barra se ve hundida (sombra interior arriba).
-- Va en el fondo: el relleno la tapa.
function HUI:InsetTrack(bar)
	if bar.huiInset then return end
	local t = bar:CreateTexture(nil, "BACKGROUND", nil, 3)
	t:SetAllPoints()
	self:VGrad(t, { 0, 0, 0, 0.55 }, { 0, 0, 0, 0 })
	bar.huiInset = t
end

function HUI:CreatePowerBar(parent)
	local bar = CreateFrame("StatusBar", nil, parent)
	self:UseBarTex(bar)
	bar:SetStatusBarColor(0.3, 0.5, 1)
	bar:SetMinMaxValues(0, 1)
	bar:SetValue(0)
	local bg = bar:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetTexture(M.white)
	bg:SetVertexColor(unpack(C.bgHi))
	bar.bg = bg
	self:InsetTrack(bar)
	return bar
end

-- Valores secretos en Midnight: van directos a SetMinMaxValues/SetValue
function HUI:UpdatePowerBar(bar, unit)
	if not (bar and unit and UnitExists(unit)) then return end
	local ptype, token = UnitPowerType(unit)
	bar:SetMinMaxValues(0, UnitPowerMax(unit, ptype))
	bar:SetValue(UnitPower(unit, ptype))
	local ok, c = pcall(function() return (token and PowerBarColor[token]) or PowerBarColor[ptype] end)
	c = ok and c or nil
	if c then bar:SetStatusBarColor(c.r, c.g, c.b) else bar:SetStatusBarColor(0.3, 0.5, 1) end
end

-- Ranura de botón SIN marco (CX-1 y barras EX): solo un fondo tenue para ver
-- dónde hay un hueco vacío; el botón la cubre entera. No lleva el relieve de
-- los botones: es una ranura hundida.
function HUI:SlotBack(s)
	-- MINIMAL: velo negro tenue, sin sombra interior
	if self.isMinimal then
		local bg = s:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints()
		bg:SetTexture(M.path .. [[Textures\round_s_fill.tga]]) -- esquinas redondeadas
		bg:SetVertexColor(0, 0, 0, 0.35)
		s.huiBg, s.huiBorder = bg, {}
		return bg
	end
	-- ESTELAR (2026-12-10): ranura oscura con esquinas cortadas y filo cian tenue
	if self.isEstelar then
		local bg = s:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints()
		self:Slice(bg, "cham_s_fill.tga", 8)
		bg:SetVertexColor(0.024, 0.063, 0.11, 0.85)
		local e = s:CreateTexture(nil, "BACKGROUND", nil, 2)
		e:SetAllPoints()
		self:Slice(e, "cham_s_edge.tga", 8)
		e:SetVertexColor(C.border[1], C.border[2], C.border[3], 0.22)
		s.huiBg, s.huiBorder, s.huiSlotEdge = bg, {}, e
		return bg
	end
	local bg = s:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetTexture(M.white)
	bg:SetVertexColor(C.bgHi[1], C.bgHi[2], C.bgHi[3], 0.45)
	s.huiBg, s.huiBorder = bg, {}
	-- ranura hundida (sombra interior arriba)
	local sh = s:CreateTexture(nil, "BACKGROUND", nil, 2)
	sh:SetAllPoints()
	self:VGrad(sh, { 0, 0, 0, 0.50 }, { 0, 0, 0, 0 })
	return bg
end

function HUI:CreateText(parent, size, color, bold, layer)
	local fs = parent:CreateFontString(nil, layer or "OVERLAY")
	self:SetFont(fs, size, bold)
	fs:SetTextColor(unpack(color or C.text))
	fs:SetWordWrap(false)
	return fs
end

-- Línea de 1 píxel físico (independiente de la escala de la UI)
-- Cuadradito de color para textos (|T...|t). Nuestras fuentes no tienen "●".
function HUI:Dot(col, size)
	col, size = col or C.accent, size or 7
	return string.format("|T%s:%d:%d:0:0:8:8:0:8:0:8:%d:%d:%d|t", M.white, size, size,
		math.floor(col[1] * 255 + 0.5), math.floor(col[2] * 255 + 0.5), math.floor(col[3] * 255 + 0.5))
end

---------------------------------------------------------------------------
-- Píxel exacto: una línea de n px mide n píxeles REALES del monitor.
-- PixelUtil lo calcula con la escala del momento; como la escala del panel
-- cambia después (perfil, rueda en modo edición, escala global, resolución),
-- cada línea queda anotada y se vuelve a medir con HUI:RefreshPixels().
---------------------------------------------------------------------------
HUI.pxLines = setmetatable({}, { __mode = "k" })

function HUI:Px(t, vertical, n)
	n = n or 1
	self.pxLines[t] = vertical and -n or n
	if vertical then PixelUtil.SetWidth(t, n, n) else PixelUtil.SetHeight(t, n, n) end
	return t
end

function HUI:RefreshPixels()
	if self.pxPending then return end
	self.pxPending = true
	C_Timer.After(0, function()
		self.pxPending = nil
		-- Una línea puede quedar en un marco que el juego vuelve PROHIBIDO
		-- (botones de Blizzard revestidos): medirla da error → se descarta
		for t, n in pairs(self.pxLines) do
			if t.IsForbidden and t:IsForbidden() then
				self.pxLines[t] = nil
			else
				local ok
				if n < 0 then ok = pcall(PixelUtil.SetWidth, t, -n, -n) else ok = pcall(PixelUtil.SetHeight, t, n, n) end
				if not ok then self.pxLines[t] = nil end
			end
		end
	end)
end

do
	local w = CreateFrame("Frame")
	HUI:SafeRegister(w, "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED", "PLAYER_ENTERING_WORLD")
	w:SetScript("OnEvent", function() HUI:RefreshPixels() end)
end

-- Barras suaves (vida y recurso): el CLIENTE interpola hacia el valor nuevo,
-- así que funciona también con los valores secretos de Midnight (Lua no hace
-- cuentas con ellos). Al cambiar de unidad (otro objetivo, otro miembro en
-- esa casilla) la barra salta de golpe: no "viaja" del valor del anterior.
-- Configuración > UTILITIES > BARRAS SUAVES.
local SMOOTH = Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.ExponentialEaseOut
local INSTANT = Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.Immediate

function HUI:SetBar(bar, value, unit)
	local isNew = false
	if unit then
		local g = UnitGUID(unit)
		if g and issecretvalue and issecretvalue(g) then g = nil end
		if g ~= bar.huiGUID then bar.huiGUID = g isNew = true end
	end
	local mode
	if SMOOTH and not (self.db.style and self.db.style.smooth == false) then
		mode = isNew and INSTANT or SMOOTH
	end
	bar.huiSetting = true -- para el rastro: este SetValue es nuestro
	if mode then bar:SetValue(value, mode) else bar:SetValue(value) end
	bar.huiSetting = false
	if bar.huiTrail then self:TrailValue(bar, value, unit, isNew) end
end

function HUI:CreateLine(parent, color, vertical)
	local t = parent:CreateTexture(nil, "BORDER")
	t:SetTexture(M.white)
	if not color and self.isEstelar then
		-- ESTELAR: separadores en cian tenue (el borde pleno queda para los contornos)
		t:SetVertexColor(C.border[1], C.border[2], C.border[3], 0.35)
	else
		t:SetVertexColor(unpack(color or C.border))
	end
	self:Px(t, vertical, 1)
	return t
end

---------------------------------------------------------------------------
-- ACABADO TÁCTIL (el único aspecto desde 2026-11-29): material
-- neo-esqueuomórfico. Paneles con grano, degradado (luz arriba, sombra
-- abajo), filo de luz, sombra suave y esquinas de radio pequeño; botones en
-- relieve que se hunden al pulsarlos; casillas, carriles y barras hundidos.
---------------------------------------------------------------------------
local TEX = [[Interface\AddOns\Enso\Media\Textures\]]
-- part = "fill" / "edge": paneles con las de radio mayor, el resto pequeñas
local function SoftFile(part, panel)
	if HUI.isAlegre then return (panel and "round_" or "round_s_") .. part .. ".tga" end
	-- ESTELAR: esquinas arriba-izquierda y abajo-derecha cortadas en diagonal
	if HUI.isEstelar then return (panel and "cham_" or "cham_s_") .. part .. ".tga" end
	return (panel and "soft_" or "soft_s_") .. part .. ".tga"
end
-- Corte del 9-slice: ALEGRE tiene esquinas mayores (radio 14 / 7)
local function SoftMargin(panel)
	if HUI.isAlegre or HUI.isEstelar then return panel and 16 or 8 end
	return 8
end
local function Slice(tex, file, margin)
	tex:SetTexture(TEX .. file)
	if tex.SetTextureSliceMargins then
		tex:SetTextureSliceMargins(margin, margin, margin, margin)
		if tex.SetTextureSliceMode and Enum.UITextureSliceMode then
			tex:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
		end
	end
end

HUI.Slice = function(_, tex, file, margin) Slice(tex, file, margin) end

-- HUB-1 > STYLE > SOMBRA: AUTO / ON = sombra suave bajo los paneles · OFF = sin
function HUI:HasShadow()
	if self.isMinimal then return false end -- MINIMAL: plano
	local m = self.db and self.db.style and self.db.style.shadowMode or "AUTO"
	return m ~= "OFF"
end

---------------------------------------------------------------------------
-- MARCO: adornos de TACTICAL (pestaña, escuadra, etiqueta del código, regla
-- del título). Toman el color del marco de su sección (HUB-1 > STYLE >
-- COLOR DEL MARCO) y se recolorean en vivo.
---------------------------------------------------------------------------
HUI.hudTex = {}     -- todos los adornos
HUI.sections = {}   -- código de cabecera → título (para la lista de STYLE)

-- Sección a la que pertenece un marco: el primer antepasado con código
function HUI:SectionOf(f)
	local n = 0
	while f and f ~= UIParent and n < 30 do
		if f.huiCode then return f.huiCode end
		f = f.GetParent and f:GetParent()
		n = n + 1
	end
end

function HUI:RegisterSection(f, code, title)
	if not code or code == "" then return end
	f.huiCode = code
	if not self.sections[code] then self.sections[code] = title or "" end
	for _, t in ipairs(f.huiDeco or {}) do self:PaintDeco(t) end
end

-- Marcos que el juego vuelve PROHIBIDOS a ratos (tooltips dentro de widgets):
-- mientras lo están, tocarlos a ellos o a sus texturas da error
local function Forbidden(o) return o.IsForbidden and o:IsForbidden() end

local function ShowDeco(t)
	if Forbidden(t) then return end
	t:SetShown(not t.huiOff and not t.huiTiny)
	if t.huiOnShow then t.huiOnShow(t:IsShown()) end
end

function HUI:PaintDeco(t)
	if Forbidden(t) then return end
	local col = self:FrameColor(self:SectionOf(t.huiOwner))
	t.huiOff = not col
	if col then t:SetVertexColor(col[1], col[2], col[3], t.huiHudAlpha) end
	ShowDeco(t)
end

function HUI:Deco(owner, layer, sub, alpha)
	local t = owner:CreateTexture(nil, layer or "BORDER", nil, sub or 2)
	t:SetTexture(M.white)
	t.huiOwner, t.huiHudAlpha = owner, alpha or 1
	owner.huiDeco = owner.huiDeco or {}
	table.insert(owner.huiDeco, t)
	self.hudTex[#self.hudTex + 1] = t
	self:PaintDeco(t)
	return t
end

function HUI:RecolorHud()
	for _, t in ipairs(self.hudTex) do self:PaintDeco(t) end
end
-- (nombre antiguo, lo usan STYLE y el cambio de tema en vivo)
function HUI:RecolorFrames() self:RecolorHud() end

-- Llama a fn(lado menor) ahora y cada vez que el marco cambie de tamaño
local function OnFit(f, fn)
	local function Fit(frame, w, h)
		if Forbidden(frame) then return end
		w, h = w or frame:GetWidth(), h or frame:GetHeight()
		if issecretvalue and (issecretvalue(w) or issecretvalue(h)) then return end -- tooltip con tamaño secreto
		fn(math.min(w or 0, h or 0))
	end
	f:HookScript("OnSizeChanged", Fit)
	Fit(f)
end
local function Tiny(list, tiny)
	for _, t in ipairs(list) do t.huiTiny = tiny ShowDeco(t) end
end

-- Pestaña gruesa sobre el borde superior izquierdo y escuadra abajo a la
-- derecha (como las placas de un kit táctico); en marcos pequeños no van
local function PanelTabs(self, f)
	local tab = self:Deco(f, "BORDER", 3, 1)
	tab:SetPoint("TOPLEFT", 0, 0)
	tab:SetSize(26, 2)
	local list = { tab }
	for i = 1, 2 do
		local t = self:Deco(f, "BORDER", 3, 0.9)
		if i == 1 then t:SetSize(10, 2) else t:SetSize(2, 10) end
		t:SetPoint("BOTTOMRIGHT")
		list[#list + 1] = t
	end
	OnFit(f, function(m)
		if Forbidden(tab) then return end
		tab:SetWidth(math.min(26, math.floor(m / 3)))
		Tiny(list, m < 36)
	end)
end

-- El código de la cabecera va en una etiqueta rellena del color del marco,
-- con texto negro. Sin marco (OFF) la etiqueta no se ve y el texto vuelve al
-- color normal. fixed = color propio (no sigue al marco).
local TAG_INK = { 0, 0, 0, 1 }
function HUI:CodeTag(owner, codeFS, fixed)
	local t
	if fixed then
		t = owner:CreateTexture(nil, "BORDER", nil, 3)
		t:SetTexture(M.white)
		t:SetVertexColor(unpack(fixed))
	else
		t = self:Deco(owner, "BORDER", 3, 1)
	end
	t:SetPoint("TOPLEFT", codeFS, "TOPLEFT", -4, 2)
	t:SetPoint("BOTTOMRIGHT", codeFS, "BOTTOMRIGHT", 4, -1)
	codeFS:SetShadowOffset(0, 0)
	t.huiOnShow = function(shown) codeFS:SetTextColor(unpack(shown and TAG_INK or C.text)) end
	t.huiOnShow(t:IsShown())
	return t
end

-- Fuente condensada (Rajdhani): títulos, etiquetas y números grandes
function HUI:TacFont(fs, size)
	fs:SetFont(self.media.fontTac or self.media.fontBold, self:FS(size), self.isMinimal and "OUTLINE" or "")
	fs.huiTac = true -- (la letra en vivo no la toca)
	return fs
end

-- Regla fina desde el título hasta el borde (CONSOLE ────────).
-- from = pieza junto a la que empieza; side = "RIGHT" (hacia la derecha) o
-- "LEFT" (cabecera pegada a la derecha: la regla va hacia la izquierda)
local function TitleRule(self, f, from, side)
	local r = self:Deco(f, "BORDER", 2, 0.45)
	HUI:Px(r, false, 1)
	if side == "LEFT" then r:SetPoint("RIGHT", from, "LEFT", -8, 0)
	else r:SetPoint("LEFT", from, "RIGHT", 8, 0) end
	local function Fit()
		-- huiRuleReserve: hueco a la derecha para textos propios de la
		-- cabecera (p. ej. LV y % de CX-1), así la regla no pasa por debajo
		local w = (f:GetWidth() or 0) - self:HeaderWidth(f) - 2 - (f.huiRuleReserve or 0)
		r:SetWidth(math.max(1, w))
		r.huiTiny = w < 12
		ShowDeco(r)
	end
	f.huiRuleFit = Fit
	f:HookScript("OnSizeChanged", Fit)
	Fit()
	return r
end

-- Borde de 1px de una pieza (textura 9-slice de esquinas suaves). Es una
-- lista (frame.huiBorder) porque los módulos la recorren para colorearla.
-- Los paneles llevan además la pestaña y la escuadra.
function HUI:CreateBorder(frame, color)
	if frame.huiIsPanel then PanelTabs(self, frame) end
	local t = frame:CreateTexture(nil, "BORDER")
	t:SetAllPoints()
	Slice(t, SoftFile("edge", frame.huiIsPanel), SoftMargin(frame.huiIsPanel))
	t:SetVertexColor(unpack(color or C.border))
	frame.huiBorder = { t }
end

-- Sombra suave y brillo superior de los paneles (STYLE > SOMBRA)
local function ShadowParts(self, frame)
	local sh = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
	sh:SetPoint("TOPLEFT", -7, 6)
	sh:SetPoint("BOTTOMRIGHT", 7, -9)
	Slice(sh, "shadow.tga", 20)
	sh:SetVertexColor(0, 0, 0, 0.55)
	frame.huiShadow = sh
	local parts = { sh }
	-- ESTELAR > BRILLO (HUB-1 > STYLE, apagado de serie): halo cian suave
	-- alrededor del panel, quieto (sin pulso)
	if self.isEstelar and self.db.style.glow then
		local g = frame:CreateTexture(nil, "BACKGROUND", nil, -7)
		g:SetPoint("TOPLEFT", -6, 6)
		g:SetPoint("BOTTOMRIGHT", 6, -6)
		Slice(g, "shadow.tga", 20)
		local b = C.border
		g:SetVertexColor(b[1], b[2], b[3], 0.35)
		g:SetBlendMode("ADD")
		parts[#parts + 1] = g
	end
	-- Brillo superior muy sutil (como una tecla iluminada desde arriba)
	local hl = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
	hl:SetPoint("TOPLEFT", 2, -1)
	hl:SetPoint("TOPRIGHT", -2, -1)
	hl:SetHeight(14)
	hl:SetTexture(M.white)
	if hl.SetGradient and CreateColor then
		hl:SetGradient("VERTICAL", CreateColor(1, 1, 1, 0), CreateColor(1, 1, 1, 0.045))
	else
		hl:SetVertexColor(1, 1, 1, 0.03)
	end
	parts[#parts + 1] = hl
	return parts
end

-- Degradado vertical (top / bottom = { r, g, b, a })
local function VGrad(t, top, bottom)
	t:SetTexture(M.white)
	if t.SetGradient and CreateColor then
		t:SetGradient("VERTICAL", CreateColor(unpack(bottom)), CreateColor(unpack(top)))
	else
		t:SetVertexColor(top[1], top[2], top[3], (top[4] + bottom[4]) / 2)
	end
end
HUI.VGrad = function(_, t, top, bottom) VGrad(t, top, bottom) end

-- Material de un panel: grano, degradado (luz arriba, sombra abajo) y filo
-- de luz. Es público: la piel de los UF (Slant.lua) lo usa también.
function HUI:TactileSurface(frame, inset)
	inset = inset or 2
	-- ALEGRE: superficie lisa (la luz de arriba dejaba una franja detrás
	-- de los nombres; 2026-12-09)
	if self.isAlegre or self.isMinimal then return {} end
	-- ESTELAR: sin grano; una luz cian muy tenue que baja desde arriba
	if self.isEstelar then
		local glow = frame:CreateTexture(nil, "BACKGROUND", nil, 2)
		glow:SetPoint("TOPLEFT", inset, -inset)
		glow:SetPoint("TOPRIGHT", -inset, -inset)
		glow:SetHeight(18)
		local b = C.border
		VGrad(glow, { b[1], b[2], b[3], 0.10 }, { b[1], b[2], b[3], 0 })
		return { glow }
	end
	local grain = frame:CreateTexture(nil, "BACKGROUND", nil, 2)
	grain:SetTexture(TEX .. "grain_tile.tga", "REPEAT", "REPEAT")
	grain:SetPoint("TOPLEFT", inset, -inset)
	grain:SetPoint("BOTTOMRIGHT", -inset, inset)
	grain:SetVertexColor(1, 1, 1, 0.06)
	local function Fit()
		-- El tamaño del tooltip puede ser secreto (Midnight): entonces no se toca
		if Forbidden(frame) or Forbidden(grain) then return end
		local fw, fh = frame:GetWidth(), frame:GetHeight()
		if issecretvalue and (issecretvalue(fw) or issecretvalue(fh)) then return end
		local w, h = (fw or 0) - inset * 2, (fh or 0) - inset * 2
		local f = PixelUtil and PixelUtil.GetPixelToUIUnitFactor and PixelUtil.GetPixelToUIUnitFactor() or 1
		local tile = 64 * f / math.max(frame:GetEffectiveScale() or 1, 0.01)
		if w > 0 and h > 0 then grain:SetTexCoord(0, w / tile, 0, h / tile) end
	end
	frame:HookScript("OnSizeChanged", Fit)
	Fit()
	local shade = frame:CreateTexture(nil, "BACKGROUND", nil, 3)
	shade:SetPoint("TOPLEFT", inset, -inset)
	shade:SetPoint("BOTTOMRIGHT", -inset, inset)
	VGrad(shade, { 1, 1, 1, 0.045 }, { 0, 0, 0, 0.20 })
	local lip = frame:CreateTexture(nil, "BORDER", nil, 2)
	lip:SetTexture(M.white)
	lip:SetVertexColor(1, 1, 1, 0.09)
	lip:SetPoint("TOPLEFT", 5, -1)
	lip:SetPoint("TOPRIGHT", -5, -1)
	self:Px(lip, false, 1)
	return { grain, shade, lip }
end

-- Sombra de los paneles EN VIVO (STYLE > SOMBRA)
HUI.shapeFrames = setmetatable({}, { __mode = "k" })
function HUI:ApplyFrameShape(frame)
	if not (frame.huiIsPanel and frame.huiBg) then return end
	local on = self:HasShadow() and not frame.huiNoPanel
	if on and not frame.huiShadowParts then frame.huiShadowParts = ShadowParts(self, frame) end
	for _, t in ipairs(frame.huiShadowParts or {}) do t:SetShown(on) end
end

function HUI:ApplyShapeAll()
	for f in pairs(self.shapeFrames) do pcall(self.ApplyFrameShape, self, f) end
end

-- Botón en relieve (se hunde mientras se pulsa). Las casillas y carriles
-- (marcos que no son botones) van siempre hundidos. Va por debajo del icono
-- (ARTWORK); el relleno lo pone la paleta (C.bgHi).
local function Edge(f, point, r, g, b, a)
	local t = f:CreateTexture(nil, "BORDER", nil, 1)
	t:SetTexture(M.white)
	t:SetVertexColor(r, g, b, a)
	t:SetPoint(point .. "LEFT", 1, point == "TOP" and -1 or 1)
	t:SetPoint(point .. "RIGHT", -1, point == "TOP" and -1 or 1)
	HUI:Px(t, false, 1)
	return t
end
-- ALEGRE: botón con luz arriba y sombra; al pasar el ratón se aclara con
-- un aro claro (parece que sube) y al pulsar se oscurece (se hunde). Con
-- capa HIGHLIGHT y textura «pulsada»: no necesita scripts (los módulos
-- ponen los suyos con SetScript y borrarían los ganchos).
local function ReliefAlegre(f)
	local up = f:CreateTexture(nil, "BACKGROUND", nil, 3)
	up:SetPoint("TOPLEFT", 1, -1)
	up:SetPoint("BOTTOMRIGHT", -1, 1)
	Slice(up, "round_s_fill.tga", 8)
	if up.SetGradient and CreateColor then
		up:SetGradient("VERTICAL", CreateColor(0, 0, 0, 0.18), CreateColor(1, 1, 1, 0.10))
	else
		up:SetVertexColor(1, 1, 1, 0.05)
	end
	local drop = f:CreateTexture(nil, "BACKGROUND", nil, -7)
	drop:SetPoint("TOPLEFT", 0, -2)
	drop:SetPoint("BOTTOMRIGHT", 0, -2)
	Slice(drop, "round_s_fill.tga", 8)
	drop:SetVertexColor(0, 0, 0, 0.45)
	local isButton = f.IsObjectType and f:IsObjectType("Button")
	if isButton and not f.huiNoPress then
		local hl = f:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		Slice(hl, "round_s_fill.tga", 8)
		hl:SetVertexColor(1, 1, 1, 0.10)
		hl:SetBlendMode("ADD")
		local ring = f:CreateTexture(nil, "HIGHLIGHT", nil, 1)
		ring:SetAllPoints()
		Slice(ring, "round_s_edge.tga", 8)
		ring:SetVertexColor(1, 1, 1, 0.55)
		if f.SetPushedTexture then
			local pushed = f:CreateTexture(nil, "OVERLAY", nil, 7)
			pushed:SetAllPoints()
			Slice(pushed, "round_s_fill.tga", 8)
			pushed:SetVertexColor(0, 0, 0, 0.30)
			pcall(f.SetPushedTexture, f, pushed)
		end
	end
	f.huiPress = function() end
end

-- ESTELAR: botón plano de esquinas cortadas; al pasar el ratón se enciende
-- un velo cian y su contorno, al pulsar se oscurece. Igual que ALEGRE: capa
-- HIGHLIGHT y textura «pulsada», sin scripts (huiNoPress: Forever).
local function ReliefEstelar(f)
	local up = f:CreateTexture(nil, "BACKGROUND", nil, 3)
	up:SetPoint("TOPLEFT", 1, -1)
	up:SetPoint("BOTTOMRIGHT", -1, 1)
	Slice(up, "cham_s_fill.tga", 8)
	local b = C.border
	if up.SetGradient and CreateColor then
		up:SetGradient("VERTICAL", CreateColor(0, 0, 0, 0.10), CreateColor(b[1], b[2], b[3], 0.10))
	else
		up:SetVertexColor(b[1], b[2], b[3], 0.05)
	end
	local isButton = f.IsObjectType and f:IsObjectType("Button")
	if isButton and not f.huiNoPress then
		local hl = f:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		Slice(hl, "cham_s_fill.tga", 8)
		hl:SetVertexColor(b[1], b[2], b[3], 0.16)
		hl:SetBlendMode("ADD")
		local ring = f:CreateTexture(nil, "HIGHLIGHT", nil, 1)
		ring:SetAllPoints()
		Slice(ring, "cham_s_edge.tga", 8)
		ring:SetVertexColor(b[1], b[2], b[3], 0.9)
		if f.SetPushedTexture then
			local pushed = f:CreateTexture(nil, "OVERLAY", nil, 7)
			pushed:SetAllPoints()
			Slice(pushed, "cham_s_fill.tga", 8)
			-- pulsado en ámbar (tablero EstelarPaneles2), algo transparente
			-- para que el texto se siga leyendo
			local a = C.accent
			if pushed.SetGradient and CreateColor then
				pushed:SetGradient("VERTICAL", CreateColor(a[1], a[2], a[3], 0.55), CreateColor(a[1] * 0.42, a[2] * 0.36, a[3] * 0.1, 0.55))
			else
				pushed:SetVertexColor(a[1], a[2], a[3], 0.45)
			end
			pcall(f.SetPushedTexture, f, pushed)
		end
	end
	f.huiPress = function() end
end

-- MINIMAL: botón plano; al pasar el ratón un velo blanco, al pulsar se oscurece
local function ReliefMinimal(f)
	local isButton = f.IsObjectType and f:IsObjectType("Button")
	if isButton and not f.huiNoPress then
		local hl = f:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		hl:SetTexture(M.white)
		hl:SetVertexColor(1, 1, 1, 0.10)
		if f.SetPushedTexture then
			local pushed = f:CreateTexture(nil, "OVERLAY", nil, 7)
			pushed:SetAllPoints()
			pushed:SetTexture(M.white)
			pushed:SetVertexColor(0, 0, 0, 0.30)
			pcall(f.SetPushedTexture, f, pushed)
		end
	end
	f.huiPress = function() end
end

local function Relief(f)
	if HUI.isMinimal then return ReliefMinimal(f) end
	if HUI.isAlegre then return ReliefAlegre(f) end
	if HUI.isEstelar then return ReliefEstelar(f) end
	local up = f:CreateTexture(nil, "BACKGROUND", nil, 3)
	up:SetPoint("TOPLEFT", 1, -1)
	up:SetPoint("BOTTOMRIGHT", -1, 1)
	VGrad(up, { 1, 1, 1, 0.10 }, { 0, 0, 0, 0.22 })
	local down = f:CreateTexture(nil, "BACKGROUND", nil, 3)
	down:SetPoint("TOPLEFT", 1, -1)
	down:SetPoint("BOTTOMRIGHT", -1, 1)
	VGrad(down, { 0, 0, 0, 0.45 }, { 0, 0, 0, 0 })
	local lip = Edge(f, "TOP", 1, 1, 1, 0.16)
	local drop = f:CreateTexture(nil, "BACKGROUND", nil, -7)
	drop:SetTexture(M.white)
	drop:SetVertexColor(0, 0, 0, 0.50)
	drop:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 1, 0)
	drop:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", -1, 0)
	HUI:Px(drop, false, 1)
	local function Press(on)
		up:SetShown(not on) lip:SetShown(not on) drop:SetShown(not on)
		down:SetShown(on)
	end
	local isButton = f.IsObjectType and f:IsObjectType("Button")
	Press(not isButton)
	-- huiNoPress: botones de los contenedores de auras de Blizzard. Con
	-- cualquier script (aunque sea un gancho) el contenedor no puede
	-- mostrarlos/ocultarlos con datos secretos y falla entero (Forever).
	if isButton and not f.huiNoPress then
		f:HookScript("OnMouseDown", function() Press(true) end)
		f:HookScript("OnMouseUp", function() Press(false) end)
		f:HookScript("OnHide", function() Press(false) end)
	end
	f.huiPress = Press
end

-- Fondo. Si usa el color de PANEL (sin color o C.bg) es un panel: material,
-- sombra suave y esquinas mayores. Con C.bgHi es un botón o una casilla (en
-- relieve / hundida). Otros colores: solo el relleno con esquinas pequeñas.
function HUI:CreateBackground(frame, color)
	local isPanel = (color == nil or color == C.bg)
	frame.huiIsPanel = isPanel
	local bg = frame:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	Slice(bg, SoftFile("fill", isPanel), SoftMargin(isPanel))
	bg:SetVertexColor(unpack(color or C.bg))
	frame.huiBg = bg
	if isPanel then
		frame.huiTactile = self:TactileSurface(frame)
		self.shapeFrames[frame] = true
		self:ApplyFrameShape(frame)
	elseif color == C.bgHi then
		Relief(frame)
	end
	return bg
end

-- Anclajes de una pieza { {punto, relativo, punto rel., x, y}, ... } para
-- volver a colocarla con un desplazamiento (diseñadores). Midnight: un texto
-- que ya mostró un dato SECRETO (hechizo, nombre) devuelve sus anclajes como
-- secretos y no se puede operar con ellos → nil (quedarse con lo guardado).
function HUI:ReadPoints(r)
	local isS = issecretvalue
	local n = r:GetNumPoints()
	if isS and isS(n) then return nil end
	local pts = {}
	for i = 1, n do
		local pt = { r:GetPoint(i) }
		if isS then
			for k = 1, 5 do if isS(pt[k]) then return nil end end
		end
		pts[i] = pt
	end
	return pts
end

-- Icono de línea (Media\Icons\<nombre>.tga, blancos para poder teñirlos)
function HUI:IconPath(name)
	return M.path .. [[Icons\]] .. name .. ".tga"
end

-- Botón SEGURO encima de otro botón nuestro, que ejecuta un macro.
-- Para abrir ventanas de Blizzard (personaje, reputación, monedas): si las
-- abre nuestro código, toda la apertura queda "contaminada" por Enso y
-- Blizzard falla al comparar valores secretos (p. ej. la vida del PlayerFrame).
-- Con un clic seguro lo ejecuta el juego, como si pulsaras su botón. Eso vale
-- para /click; un /run sigue contando como código nuestro: solo para ventanas
-- que no tocan nada protegido.
-- pre / post: funciones nuestras antes y después (no tocan lo de Blizzard).
function HUI:SecureOverlay(owner, macrotext, pre, post)
	local s = CreateFrame("Button", nil, owner, "SecureActionButtonTemplate")
	s:SetAllPoints(owner)
	s:SetFrameLevel(owner:GetFrameLevel() + 5)
	s:RegisterForClicks("AnyUp")
	local function Setup()
		s:SetAttribute("useOnKeyDown", false)
		s:SetAttribute("type", "macro")
		s:SetAttribute("macrotext", macrotext)
	end
	if InCombatLockdown() then
		local w = CreateFrame("Frame")
		w:RegisterEvent("PLAYER_REGEN_ENABLED")
		w:SetScript("OnEvent", function(self) self:UnregisterAllEvents() Setup() end)
	else
		Setup()
	end
	s:HookScript("PreClick", function() HUI:Sound("click") if pre then pre() end end)
	if post then s:HookScript("PostClick", function() post() end) end
	-- El ratón lo recibe el botón seguro: le pasamos el resalte y el tooltip
	s:SetScript("OnEnter", function() local fn = owner:GetScript("OnEnter") if fn then fn(owner) end end)
	s:SetScript("OnLeave", function() local fn = owner:GetScript("OnLeave") if fn then fn(owner) end end)
	return s
end

function HUI:CreateIcon(parent, name, size, color, layer)
	local t = parent:CreateTexture(nil, layer or "ARTWORK")
	t:SetTexture(self:IconPath(name))
	t:SetSize(size or 12, size or 12)
	t:SetVertexColor(unpack(color or C.dim))
	return t
end

-- Oculta texturas de un frame de Blizzard y las mantiene ocultas aunque
-- Blizzard les vuelva a cambiar el alpha (fundidos del chat, etc.)
local zeroLocked = setmetatable({}, { __mode = "k" })

function HUI:KillTexture(tex)
	tex:SetAlpha(0)
	if not zeroLocked[tex] then
		zeroLocked[tex] = true
		hooksecurefunc(tex, "SetAlpha", function(t, a)
			if a ~= 0 then t:SetAlpha(0) end
		end)
	end
end

-- Vacía una textura. Úsalo cuando Blizzard la anima con AnimationGroups:
-- las animaciones cambian el alpha sin pasar por SetAlpha, pero sin imagen
-- no hay nada que mostrar.
function HUI:ClearTexture(tex)
	if not tex then return end
	tex:SetTexture(nil)
	tex:SetAlpha(0)
end

function HUI:StripTextures(frame, keep)
	if not frame then return end
	for _, r in ipairs({ frame:GetRegions() }) do
		if r:IsObjectType("Texture") and not (keep and keep[r]) then
			self:KillTexture(r)
		end
	end
end

-- LED redondo: led:SetState("on" | "off" | "warn" | "alert")
local LED_STATES = { on = C.led, off = C.ledOff, warn = C.warn, alert = C.accent }

function HUI:CreateLED(parent, size)
	size = size or 5
	local led = parent:CreateTexture(nil, "ARTWORK")
	led:SetTexture(M.white)
	-- ALEGRE: LED redondo
	if HUI.isAlegre or HUI.isMinimal then led:SetTexture(M.path .. [[Textures\port_circle.tga]]) size = size + 1 end
	led:SetSize(size, size)

	-- LED cuadrado (TACTICAL)
	function led:SetState(state)
		self:SetVertexColor(unpack(LED_STATES[state] or C.led))
	end
	led:SetState("on")
	return led
end

-- ESTELAR (2026-12-10): el LED de una cabecera hecha a mano pasa a ser el
-- glifo del panel (cian; apagado = gris, aviso/alerta = ámbar) y el texto
-- del código (que ya muestra el nombre) va en ámbar
function HUI:LedToGlyph(led, code, codeFS)
	if not (self.isEstelar and led) then return end
	local _, _, icon = self:PanelInfo(code)
	led:SetTexture(TEX .. "Estelar\\g_" .. (icon or "apps") .. ".tga")
	led:SetSize(12, 12)
	function led:SetState(state)
		local c = (state == "off" and C.dim) or ((state == "warn" or state == "alert") and C.accent) or C.border
		self:SetVertexColor(c[1], c[2], c[3], 1)
	end
	led:SetState("on")
	if codeFS then codeFS:SetTextColor(C.accent[1], C.accent[2], C.accent[3], 1) end
end

-- Panel base. opts = { code = "CX-1", title = "Console", width, height }
function HUI:CreatePanel(name, parent, opts)
	opts = opts or {}
	local f = CreateFrame("Frame", name, parent or UIParent)
	if opts.width then f:SetSize(opts.width, opts.height or opts.width) end
	self:CreateBackground(f)
	self:CreateBorder(f)
	if opts.code then
		self:CreateHeader(f, opts.code, opts.title, opts.headerAlign)
		-- El panel nunca más angosto que su cabecera (+ margen de las escuadras)
		if opts.width then
			local need = self:HeaderWidth(f)
			if need > f:GetWidth() then f:SetWidth(need) end
		end
	end
	return f
end

-- Ancho mínimo para que quepa la cabecera ● CODE // TÍTULO (+ márgenes)
function HUI:HeaderWidth(f)
	local hd = f.header
	if not hd then return 0 end
	return math.ceil(8 + 5 + 6 + hd.code:GetStringWidth() + 6 + hd.title:GetStringWidth()
		+ (hd.sep and hd.sep:GetStringWidth() + 4 or 0) + (hd.tag and 8 or 0) + 16)
end

---------------------------------------------------------------------------
-- ALEGRE v2 (2026-12-10): sin códigos. La cabecera es una etiqueta de color
-- (según la familia del panel) con su icono y el nombre: «[◉ Console]».
---------------------------------------------------------------------------
HUI.TAG_FAMILY = {
	hud    = { 0.56, 0.45, 0.96 }, -- interfaz: violeta
	combat = { 0.95, 0.42, 0.36 }, -- combate: coral
	loot   = { 0.96, 0.72, 0.20 }, -- botín y oro
	social = { 0.94, 0.45, 0.74 }, -- social: rosa
	travel = { 0.30, 0.64, 0.95 }, -- viaje: celeste
	char   = { 0.30, 0.78, 0.47 }, -- personaje: verde
	frames = { 0.97, 0.56, 0.24 }, -- marcos: naranja
}
-- Nombre, familia e icono de un panel (el título de siempre si lo tiene)
function HUI:PanelInfo(code, title)
	local n = ns.PANEL_NAMES and ns.PANEL_NAMES[code or ""]
	local name = title and title ~= "" and title or (n and n[1]) or code or ""
	-- títulos en MAYÚSCULAS (SOCIAL, MAIL...) → «Social», «Mail»
	if name == name:upper() and name:find("%a%a") then
		name = name:lower():gsub("(%a)([%w']*)", function(a, b) return a:upper() .. b end, 1)
	end
	local rn = ns.PANEL_RENAME and ns.PANEL_RENAME[name]
	if rn then return rn[1], rn[2], rn[3] end
	return name, n and n[2] or "hud", n and n[3] or "apps"
end
-- Código suelto que se muestra (cabeceras hechas a mano): en ALEGRE, el nombre
function HUI:ShowCode(code)
	if not self.noCodes then return code end
	local name = self:PanelInfo(code)
	return (self.isEstelar or self.isMinimal) and name:upper() or name -- ESTELAR / MINIMAL: en mayúsculas
end
-- "CX-1  ·  CONSOLE" (etiquetas de MOVE UI y similares) → "Console"
function HUI:ShowLabel(s)
	if not (self.noCodes and type(s) == "string") then return s end
	local code, title = s:match("^(%u%u%u?%-%d)%s*·%s*(.+)$")
	if code then
		local name = self:PanelInfo(code, title)
		return self.isEstelar and name:upper() or name
	end
	return ns.DecodeCodes and ns.DecodeCodes(s) or s
end
-- Glifo de ALEGRE (Media\Textures\Alegre\g_*.tga, blanco: se tiñe)
function HUI:AlegreGlyph(parent, name, size, layer)
	local t = parent:CreateTexture(nil, layer or "OVERLAY")
	t:SetTexture(TEX .. "Alegre\\g_" .. (name or "apps") .. ".tga")
	t:SetSize(size, size)
	return t
end
-- La etiqueta. Devuelve (frame, texto). align = "RIGHT": esquina derecha
function HUI:AlegreTag(parent, code, title, align)
	local name, fam, icon = self:PanelInfo(code, title)
	local col = self.TAG_FAMILY[fam] or self.TAG_FAMILY.hud
	local tag = CreateFrame("Frame", nil, parent)
	tag:SetFrameLevel(parent:GetFrameLevel() + 6)
	tag:SetHeight(22)
	if align == "RIGHT" then tag:SetPoint("TOPRIGHT", -6, 5) else tag:SetPoint("TOPLEFT", 6, 5) end
	local bg = tag:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	Slice(bg, "Alegre\\tag.tga", 11)
	bg:SetVertexColor(col[1], col[2], col[3], 1)
	local bub = tag:CreateTexture(nil, "BORDER")
	bub:SetTexture(TEX .. "Alegre\\bubble.tga")
	bub:SetSize(18, 18)
	bub:SetPoint("LEFT", 2, 0)
	bub:SetVertexColor(1, 1, 1, 0.24)
	local g = self:AlegreGlyph(tag, icon, 12, "ARTWORK")
	g:SetPoint("CENTER", bub)
	local fs = self:CreateText(tag, 11, { 1, 1, 1, 1 }, true)
	fs:SetPoint("LEFT", bub, "RIGHT", 4, 0)
	fs:SetShadowColor(0, 0, 0, 0.45)
	fs:SetShadowOffset(0, -1)
	local function Fit() tag:SetWidth(math.ceil(2 + 18 + 4 + fs:GetStringWidth() + 10)) end
	hooksecurefunc(fs, "SetText", Fit)
	tag:SetScript("OnShow", Fit)
	fs:SetText(name)
	tag.text, tag.bg, tag.glyph = fs, bg, g
	return tag, fs
end

---------------------------------------------------------------------------
-- ESTELAR (2026-12-10): pestaña de cabecera que sobresale del panel, con las
-- esquinas arriba-der. y abajo-izq. cortadas (Estelar\tab*.tga), filete
-- cian arriba, glifo de trazo fino (Estelar\g_*.tga) y el nombre en ámbar.
---------------------------------------------------------------------------
function HUI:EstelarGlyph(parent, name, size, layer)
	local t = parent:CreateTexture(nil, layer or "OVERLAY")
	t:SetTexture(TEX .. "Estelar\\g_" .. (name or "apps") .. ".tga")
	t:SetSize(size, size)
	return t
end
function HUI:EstelarTag(parent, code, title, align)
	local name, _, icon = self:PanelInfo(code, title)
	local b = C.border
	local tag = CreateFrame("Frame", nil, parent)
	tag:SetFrameLevel(parent:GetFrameLevel() + 6)
	tag:SetHeight(20)
	if align == "RIGHT" then tag:SetPoint("TOPRIGHT", -12, 9) else tag:SetPoint("TOPLEFT", 12, 9) end
	local base = tag:CreateTexture(nil, "BACKGROUND")
	base:SetAllPoints()
	Slice(base, "Estelar\\tab.tga", 8)
	base:SetVertexColor(C.bg[1], C.bg[2], C.bg[3], 0.92)
	local bg = tag:CreateTexture(nil, "BORDER")
	bg:SetAllPoints()
	Slice(bg, "Estelar\\tab_grad.tga", 8)
	bg:SetVertexColor(b[1], b[2], b[3], 0.40)
	local top = tag:CreateTexture(nil, "ARTWORK")
	top:SetTexture(M.white)
	top:SetHeight(1)
	top:SetPoint("TOPLEFT", 0, 0)
	top:SetPoint("TOPRIGHT", -8, 0)
	top:SetVertexColor(b[1], b[2], b[3], 1)
	local g = self:EstelarGlyph(tag, icon, 12, "ARTWORK")
	g:SetPoint("LEFT", 10, 0)
	g:SetVertexColor(b[1], b[2], b[3], 1)
	local fs = self:CreateText(tag, 11, C.accent, true)
	fs:SetPoint("LEFT", g, "RIGHT", 5, 0)
	local function Fit() tag:SetWidth(math.ceil(10 + 12 + 5 + fs:GetStringWidth() + 14)) end
	hooksecurefunc(fs, "SetText", Fit)
	tag:SetScript("OnShow", Fit)
	fs:SetText(name:upper())
	tag.text, tag.bg, tag.glyph, tag.top = fs, bg, g, top
	return tag, fs
end
---------------------------------------------------------------------------
-- MINIMAL (2026-12-19): la cabecera es solo el nombre en pequeño, blanco
-- tenue con borde negro, con el glifo de trazo delante. Sin fondo.
---------------------------------------------------------------------------
function HUI:MinimalTag(parent, code, title, align)
	local name, _, icon = self:PanelInfo(code, title)
	local tag = CreateFrame("Frame", nil, parent)
	tag:SetFrameLevel(parent:GetFrameLevel() + 6)
	tag:SetHeight(14)
	if align == "RIGHT" then tag:SetPoint("TOPRIGHT", -6, -3) else tag:SetPoint("TOPLEFT", 6, -3) end
	local g = self:EstelarGlyph(tag, icon, 11, "ARTWORK")
	g:SetPoint("LEFT", 0, 0)
	g:SetVertexColor(1, 1, 1, 0.85)
	local fs = self:CreateText(tag, 10, { 1, 1, 1, 0.92 }, true) -- blanco: se lee sin fondo
	fs:SetPoint("LEFT", g, "RIGHT", 4, 0)
	local function Fit() tag:SetWidth(math.ceil(11 + 4 + fs:GetStringWidth() + 2)) end
	hooksecurefunc(fs, "SetText", Fit)
	tag:SetScript("OnShow", Fit)
	fs:SetText(name:upper())
	tag.text, tag.glyph = fs, g
	return tag, fs
end

-- MINIMAL: los paneles del HUD (los que se mueven con MOVE) van sin fondo
-- ni borde; su etiqueta solo se ve en MOVE. Los avisos y ventanas de botín
-- llevan un velo oscuro para leerse.
local MIN_KEEP = { loot = true, meter = true, meter2 = true, lootroll = true, friendtoast = true, levelup = true, reminders = true,
	queue = true, camp = true }
function HUI:MinimalBare(f)
	if not self.isMinimal or not f then return end
	local keep = f.huiKey and MIN_KEEP[f.huiKey]
	if not f.huiMinDone then
		f.huiMinDone = true
		if f.huiBg then
			if keep then f.huiBg:SetVertexColor(0, 0, 0, 0.55) else f.huiBg:SetAlpha(0) end
		end
		for _, t in ipairs(f.huiBorder or {}) do t:SetAlpha(0) end
		for _, t in ipairs(f.huiTactile or {}) do t:SetAlpha(0) end
	end
	local tag = f.header and f.header.tag
	if tag and not keep and not f.huiMinKeepTag then tag:SetShown(not self.db.locked) end
end

-- La etiqueta del estilo: ALEGRE (cápsula de color), ESTELAR (pestaña) o MINIMAL (texto)
function HUI:StyleTag(parent, code, title, align)
	if self.isMinimal then return self:MinimalTag(parent, code, title, align) end
	if self.isEstelar then return self:EstelarTag(parent, code, title, align) end
	return self:AlegreTag(parent, code, title, align)
end

-- Cabecera:  ■ [CX-1] CONSOLE ──────────   (código en etiqueta rellena,
-- título en fuente condensada, regla hasta el borde). align = "RIGHT" la
-- pega a la esquina superior derecha.
function HUI:CreateHeader(f, code, title, align)
	if self.noCodes then
		-- ALEGRE / ESTELAR: la etiqueta hace de «código» (así el modo compacto
		-- de las barras, que oculta el título, sigue mostrando el nombre)
		local tag, fs = self:StyleTag(f, code, title, align)
		local titleFS = self:CreateText(f, 10, C.dim)
		titleFS:SetText("")
		titleFS:SetPoint("LEFT", tag, "RIGHT", 0, 0)
		titleFS:Hide()
		f.header = { code = fs, title = titleFS, tag = tag, pill = tag }
		self:RegisterSection(f, code, title and title:upper())
		return f.header
	end
	local led = self:CreateLED(f)
	local codeFS = self:CreateText(f, 10, C.text, true)
	local titleFS = self:CreateText(f, 10, C.dim)
	codeFS:SetText(code)
	titleFS:SetText(title and title:upper() or "")
	self:TacFont(codeFS, 12)
	self:TacFont(titleFS, 12)
	local gap = 10
	if align == "RIGHT" then
		titleFS:SetPoint("TOPRIGHT", -8, -6)
		codeFS:SetPoint("RIGHT", titleFS, "LEFT", -gap, 0)
		led:SetPoint("RIGHT", codeFS, "LEFT", -gap, 0)
	else
		led:SetPoint("TOPLEFT", 8, -8)
		codeFS:SetPoint("LEFT", led, "RIGHT", gap, 0)
		titleFS:SetPoint("LEFT", codeFS, "RIGHT", gap, 0)
	end

	f.header = { led = led, code = codeFS, title = titleFS }
	f.header.tag = self:CodeTag(f, codeFS)
	if align == "RIGHT" then TitleRule(self, f, led, "LEFT") else TitleRule(self, f, titleFS, "RIGHT") end
	self:RegisterSection(f, code, title and title:upper())
	return f.header
end

-- Cabeceras hechas a mano (Skins): código en etiqueta y título tras él
function HUI:HudSep(parent, codeFS, titleFS)
	if self.noCodes then
		-- ALEGRE / ESTELAR: fuera el LED, el código y el título; va la etiqueta
		local code, title = codeFS:GetText(), titleFS:GetText()
		local _, rel = codeFS:GetPoint(1)
		if rel and rel ~= parent and rel.Hide and rel.GetObjectType and rel:GetObjectType() == "Texture" then rel:Hide() end
		codeFS:Hide()
		titleFS:Hide()
		parent.huiTag = self:StyleTag(parent, code, title)
		self:RegisterSection(parent, code, title)
		return
	end
	self:TacFont(codeFS, 12)
	self:TacFont(titleFS, 12)
	-- Etiqueta rellena: el código se separa un poco más del LED
	local p, rel, rp, x, y = codeFS:GetPoint(1)
	if p then codeFS:SetPoint(p, rel, rp, (x or 0) + 4, y or 0) end
	self:CodeTag(parent, codeFS)
	titleFS:SetPoint("LEFT", codeFS, "RIGHT", 10, 0)
	self:RegisterSection(parent, codeFS:GetText(), titleFS:GetText())
end

-- Ocultar un marco de Blizzard SIN cambiarle el padre (invisible y sin ratón).
-- Para marcos del Edit Mode que llaman a métodos de su padre (en Forever falla
-- si se pasan a un marco oculto). Las animaciones de Blizzard cambian la
-- opacidad sin pasar por SetAlpha: por eso también se apagan hijos y texturas.
function HUI:HideInPlace(f)
	if not f or f.huiHiddenInPlace then return end
	f.huiHiddenInPlace = true
	local busy = false
	f:SetAlpha(0)
	hooksecurefunc(f, "SetAlpha", function(self, a)
		if busy or a == 0 then return end
		busy = true
		self:SetAlpha(0)
		busy = false
	end)
	for _, r in ipairs({ f:GetRegions() }) do r:SetAlpha(0) end
	local function NoMouse(frame, isChild)
		if isChild then frame:SetAlpha(0) end
		if frame.EnableMouse and not frame:IsProtected() then frame:EnableMouse(false) end
		for _, child in ipairs({ frame:GetChildren() }) do NoMouse(child, true) end
	end
	NoMouse(f)
end

-- Pasar un marco a un padre oculto y MANTENERLO ahí aunque Blizzard intente
-- devolverlo (p. ej. el marco de mascota en Forever, que Blizzard recoloca al
-- reaplicar su Modo Edición). En combate no se le puede cambiar el padre: se
-- deja invisible (eso sí se puede) y se aparca al salir.
local pendingPark = {}
local parkWatcher
function HUI:KeepParked(f, hiddenParent)
	if not f then return end
	local function Park()
		if InCombatLockdown() then
			pendingPark[f] = hiddenParent
			f:SetAlpha(0)
			if not parkWatcher then
				parkWatcher = CreateFrame("Frame")
				parkWatcher:RegisterEvent("PLAYER_REGEN_ENABLED")
				parkWatcher:SetScript("OnEvent", function()
					for frame, p in pairs(pendingPark) do frame:SetParent(p) end
					wipe(pendingPark)
				end)
			end
			return
		end
		f:SetParent(hiddenParent)
	end
	Park()
	hooksecurefunc(f, "SetParent", function(self, p)
		if p ~= hiddenParent then Park() end
	end)
end

-- Clasificación de PNJ: BOSS / RARE ELITE / ELITE / RARE (nil = normal)
-- Devuelve { label, short, hex, r, g, b }. Protegido contra valores secretos.
local CLASSIF = {
	boss      = { key = "boss", label = "BOSS",       short = "B",  hex = "ff4433", r = 1.00, g = 0.27, b = 0.20 },
	rareelite = { key = "rareelite", label = "RARE ELITE", short = "R+", hex = "d98cff", r = 0.85, g = 0.55, b = 1.00 },
	elite     = { key = "elite", label = "ELITE",      short = "+",  hex = "ffd11a", r = 1.00, g = 0.82, b = 0.10 },
	rare      = { key = "rare", label = "RARE",       short = "R",  hex = "b3d9ff", r = 0.70, g = 0.85, b = 1.00 },
}
HUI.CLASSIF = CLASSIF
function HUI:GetClassification(unit)
	local isSecret = issecretvalue or function() return false end
	local okP, isPlayer = pcall(UnitIsPlayer, unit)
	if okP and not isSecret(isPlayer) and isPlayer then return end
	local ok, cl = pcall(UnitClassification, unit)
	if not ok or cl == nil or isSecret(cl) then return end
	if cl == "worldboss" then return CLASSIF.boss end
	if cl == "elite" then
		-- Jefes de mazmorra/banda: élite con nivel "??" (-1)
		local okL, lvl = pcall(UnitLevel, unit)
		if okL and not isSecret(lvl) and lvl == -1 then return CLASSIF.boss end
	end
	return CLASSIF[cl]
end

-- Dibujo del rango (élite, raro, jefe): atlas del juego y, si el cliente no
-- lo tiene, su archivo equivalente. Jefe = dragón dorado grande. Lo usan el
-- marco del objetivo y las placas de nombre.
local DRAGONS = {
	boss      = { "nameplates-icon-elite-gold", [[Interface\Tooltips\EliteNameplateIcon]], 32 },
	elite     = { "nameplates-icon-elite-gold", [[Interface\Tooltips\EliteNameplateIcon]], 26 },
	rareelite = { "nameplates-icon-elite-silver", [[Interface\Tooltips\RareEliteNameplateIcon]], 26 },
	rare      = { "UI-HUD-UnitFrame-Target-PortraitOn-Boss-Rare-Star", [[Interface\Tooltips\RareEliteNameplateIcon]], 22 },
}
local function HasAtlas(name)
	return C_Texture and C_Texture.GetAtlasInfo and pcall(C_Texture.GetAtlasInfo, name)
		and C_Texture.GetAtlasInfo(name) ~= nil
end
-- El arte mira a la izquierda; dado la vuelta, a la derecha
function HUI:FlipIcon(tex)
	local ulx, uly, llx, lly, urx, ury, lrx, lry = tex:GetTexCoord()
	tex:SetTexCoord(urx, ury, lrx, lry, ulx, uly, llx, lly)
end
-- Lado de serie del dibujo (nil = rango sin dibujo)
function HUI:RankIconSize(key)
	local d = key and DRAGONS[key]
	return d and d[3]
end
function HUI:SetRankIcon(tex, key, flip)
	local d = key and DRAGONS[key]
	if not d then return end
	if HasAtlas(d[1]) then tex:SetAtlas(d[1]) else tex:SetTexture(d[2]) tex:SetTexCoord(0, 1, 0, 1) end
	if flip then self:FlipIcon(tex) end
	return d[3]
end

-- Achica un texto lo justo para que quepa en maxW (vuelve a su tamaño base
-- cada vez, así crece de nuevo si el texto se acorta). Para espacios fijos
-- (etiquetas de teclas, celdas) con fuentes anchas.
function HUI:FitText(fs, maxW, minSize)
	local font, size, flags = fs:GetFont()
	if not font or not maxW or maxW <= 0 then return end
	fs.huiFitBase = fs.huiFitBase or size
	size = fs.huiFitBase
	fs:SetFont(font, size, flags)
	minSize = minSize or 5
	local n = 0
	-- Texto secreto (p. ej. nombre de un PNJ en Midnight/Forever): su ancho
	-- también es secreto y no se puede comparar; se queda en su tamaño base
	while n < 24 and size > minSize do
		local w = fs:GetStringWidth()
		if (issecretvalue and issecretvalue(w)) or not (w > maxW) then break end
		size, n = size - 0.5, n + 1
		fs:SetFont(font, size, flags)
	end
end

---------------------------------------------------------------------------
-- MARCA DE OBJETIVO (☠ ✕ ■ ...) en los marcos de unidad: UF, ToT, foco,
-- mascota, jefes, grupo y banda (antes solo la mostraban las placas propias).
-- owner.huiMarkAt() → marco sobre cuyo borde de arriba va centrada (retrato).
-- Unidad: atributo "unit" del botón (la banda la reasigna) o owner.unit.
-- Si el índice llega secreto, no se muestra.
---------------------------------------------------------------------------
local raidMarks = setmetatable({}, { __mode = "k" })
function HUI:AttachRaidMark(owner, size, dy)
	if owner.huiRaidMark then return owner.huiRaidMark end
	local h = CreateFrame("Frame", nil, owner)
	h:SetSize(size or 18, size or 18)
	h:SetFrameLevel(owner:GetFrameLevel() + 30)
	local t = h:CreateTexture(nil, "OVERLAY", nil, 7)
	t:SetAllPoints()
	t:SetTexture([[Interface\TargetingFrame\UI-RaidTargetingIcons]])
	h:Hide()
	h.dy = dy or 0
	owner.huiRaidMark, h.tex = h, t
	raidMarks[owner] = true
	self:UpdateRaidMark(owner)
	return h
end
function HUI:UpdateRaidMark(owner)
	local h = owner and owner.huiRaidMark
	if not h then return end
	local unit = owner.GetAttribute and owner:GetAttribute("unit") or owner.unit
	if owner.huiMarkFake then unit = nil end
	local idx
	if unit then
		local ok, v = pcall(GetRaidTargetIndex, unit)
		if ok and v ~= nil and not (issecretvalue and issecretvalue(v)) and type(v) == "number" and v >= 1 and v <= 8 then
			idx = v
		end
	end
	if not idx then h:Hide() return end
	local at = owner.huiMarkAt and owner.huiMarkAt() or owner
	h:ClearAllPoints()
	h:SetPoint("CENTER", at, "TOP", 0, h.dy)
	SetRaidTargetIconTexture(h.tex, idx)
	h:Show()
end
function HUI:UpdateRaidMarks()
	for owner in pairs(raidMarks) do self:UpdateRaidMark(owner) end
end
do
	local ev = CreateFrame("Frame")
	for _, e in ipairs({ "RAID_TARGET_UPDATE", "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "GROUP_ROSTER_UPDATE",
		"PLAYER_ENTERING_WORLD", "INSTANCE_ENCOUNTER_ENGAGE_UNIT", "UNIT_PET" }) do
		pcall(ev.RegisterEvent, ev, e)
	end
	pcall(ev.RegisterUnitEvent, ev, "UNIT_TARGET", "target")
	local queued
	ev:SetScript("OnEvent", function(_, event)
		if queued then return end
		queued = true
		-- (la banda reasigna sus botones un instante después)
		C_Timer.After(event == "GROUP_ROSTER_UPDATE" and 0.3 or 0, function()
			queued = false
			HUI:UpdateRaidMarks()
		end)
	end)
end

-- Igual, pero se reajusta solo cada vez que cambia el texto
function HUI:AutoFit(fs, maxW, minSize)
	fs.huiFitW, fs.huiFitMin = maxW, minSize
	if not fs.huiAutoFit then
		fs.huiAutoFit = true
		hooksecurefunc(fs, "SetText", function(self) HUI:FitText(self, self.huiFitW, self.huiFitMin) end)
	end
	self:FitText(fs, maxW, minSize)
end

---------------------------------------------------------------------------
-- Logo de Enso (propuesta C · "cuña", 2026-12-01): H de barras en cuña
-- con el travesaño como barra de vida medio llena y el LED arriba. Dos capas:
-- las barras en gris (logo_base) y el LED + relleno en blanco (logo_acc),
-- teñidos con el color de acento (sigue a HUB-1 > STYLE). Arte propio.
---------------------------------------------------------------------------
function HUI:CreateLogo(parent, size, layer)
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(size, size)
	local base = f:CreateTexture(nil, layer or "ARTWORK", nil, 1)
	base:SetAllPoints()
	base:SetTexture(self.media.path .. "logo_base.tga")
	local acc = f:CreateTexture(nil, layer or "ARTWORK", nil, 2)
	acc:SetAllPoints()
	acc:SetTexture(self.media.path .. "logo_acc.tga")
	local function Paint() acc:SetVertexColor(unpack(self.colors.accent)) end
	Paint()
	if self.OnRestyle then self:OnRestyle(Paint) end
	f.base, f.acc = base, acc
	return f
end


---------------------------------------------------------------------------
-- ICONOS DE CLASE: registro central (HUB-1 > STYLE > ICONOS DE CLASE)
-- Un paquete = { name, credit, kind = "class"|"spec", Get(class, unit, preview)
-- → archivo, coordenadas (4 u 8 números) [, esAtlas] }. "BLIZZARD" = cada
-- panel con su icono de siempre. Los paquetes de otros addons se leen en vivo
-- del addon instalado (su arte no se copia ni se incluye en Enso).
-- Para añadir más: HUI:RegisterIconPack(id, def) desde cualquier módulo.
---------------------------------------------------------------------------
local ICON_PACKS, ICON_ORDER, iconHooks = {}, {}, {}
local LL = ns.L or setmetatable({}, { __index = function(_, k) return k end })

function HUI:RegisterIconPack(id, def)
	if not ICON_PACKS[id] then ICON_ORDER[#ICON_ORDER + 1] = id end
	def.id = id
	ICON_PACKS[id] = def
end

local function BlizzTC(class) return CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class] end
HUI:RegisterIconPack("BLIZZARD", { name = LL["De cada panel"], credit = "Blizzard Entertainment", kind = "class",
	Get = function(class) local tc = BlizzTC(class) if tc then return [[Interface\WorldStateFrame\Icons-Classes]], tc end end })
HUI:RegisterIconPack("B_SQUARE", { name = LL["Blizzard · cuadrados"], credit = "Blizzard Entertainment", kind = "class",
	Get = function(class) local tc = BlizzTC(class) if tc then return [[Interface\WorldStateFrame\Icons-Classes]], tc end end })
HUI:RegisterIconPack("B_CIRCLE", { name = LL["Blizzard · círculos"], credit = "Blizzard Entertainment", kind = "class",
	Get = function(class) local tc = BlizzTC(class) if tc then return [[Interface\TargetingFrame\UI-Classes-Circles]], tc end end })
HUI:RegisterIconPack("B_SPELL", { name = LL["Blizzard · hechizos"], credit = "Blizzard Entertainment", kind = "class",
	Get = function(class) return [[Interface\Icons\ClassIcon_]] .. class, { 0.08, 0.92, 0.08, 0.92 } end })
HUI:RegisterIconPack("B_CREST", { name = LL["Blizzard · emblemas"], credit = "Blizzard Entertainment", kind = "class",
	Avail = function() return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("classicon-warrior") and true end,
	Get = function(class) return "classicon-" .. class:lower(), nil, true end })

-- JiberishIcons (si está instalado): sus estilos de clase y de especialización
local jiDone
local function JiberishPacks()
	if jiDone then return end
	local eng = rawget(_G, "JiberishIcons")
	local JI = type(eng) == "table" and eng[1]
	if not (type(JI) == "table" and JI.GetIdentityIcon) then return end
	local merged = JI.mergedStylePacks
	local packs = (merged and merged.class and merged) or JI.defaultStylePacks
	if not packs then return end
	jiDone = true
	local function FirstSpec(class)
		local sp = JI.dataHelper and JI.dataHelper.spec and JI.dataHelper.spec[class]
		local best
		for id in pairs(sp and sp.specIDs or {}) do if not best or id < best then best = id end end
		return best
	end
	for _, kind in ipairs({ "class", "spec" }) do
		local g = packs[kind]
		local styles = g and g.styles or {}
		local ids = {}
		for id in pairs(styles) do ids[#ids + 1] = id end
		table.sort(ids, function(a, b) return (styles[a].name or a) < (styles[b].name or b) end)
		for _, style in ipairs(ids) do
			local s = styles[style]
			HUI:RegisterIconPack("JI:" .. style, {
				name = s.name or style, kind = kind, group = "JiberishIcons",
				credit = (s.artist and (s.artist .. " · ") or "") .. "JiberishIcons",
				site = s.site, desc = s.description,
				Get = function(class, unit, preview)
					local ok, icon, path = pcall(function()
						if kind == "spec" then
							if unit then return JI:GetUnitIcon(unit, style, class) end
							if preview then return JI:GetIdentityIcon(class, nil, style, FirstSpec(class)) end
							return
						end
						return JI:GetIdentityIcon(class, nil, style)
					end)
					if ok and type(icon) == "table" and icon.texCoords and path then return path, icon.texCoords end
				end })
		end
	end
end

-- Paquetes disponibles, en orden (los de otros addons, al primer uso)
function HUI:IconPacks()
	JiberishPacks()
	local t = {}
	for _, id in ipairs(ICON_ORDER) do
		local p = ICON_PACKS[id]
		if not p.Avail or p.Avail() then t[#t + 1] = p end
	end
	return t
end

function HUI:IconPack()
	JiberishPacks()
	local id = self.db and self.db.classIcons
	return ICON_PACKS[id or "BLIZZARD"] or ICON_PACKS.BLIZZARD
end

-- Pone en tex el icono de clase del paquete pedido (o del elegido). Devuelve
-- false con "De cada panel" o si el paquete no lo tiene: el panel usa el suyo.
function HUI:CustomClassIcon(tex, class, unit, preview, pack)
	if not (tex and type(class) == "string") or (issecretvalue and issecretvalue(class)) then return false end
	pack = pack or self:IconPack()
	if pack.id == "BLIZZARD" and not preview then return false end
	local ok, file, tc, atlas = pcall(pack.Get, class, unit, preview)
	if not ok or not file then return false end
	if atlas then
		if not pcall(tex.SetAtlas, tex, file) then return false end
	else
		tex:SetTexture(file)
		if tc and #tc == 8 then tex:SetTexCoord(unpack(tc))
		elseif tc then tex:SetTexCoord(tc[1], tc[2], tc[3], tc[4])
		else tex:SetTexCoord(0, 1, 0, 1) end
	end
	tex:SetVertexColor(1, 1, 1, 1)
	return true
end

function HUI:SetIconPack(id)
	self.db.classIcons = (id ~= "BLIZZARD") and id or nil
	for _, fn in ipairs(iconHooks) do pcall(fn) end
end

-- Los módulos que pintan iconos de clase se vuelven a pintar al cambiar
function HUI:OnIconPack(fn) iconHooks[#iconHooks + 1] = fn end
