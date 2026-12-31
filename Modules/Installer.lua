-- Enso · Instalador: ventana propia de 7 pasos (bienvenida e idioma, estilo,
-- pantalla y escala, barras, rol, ajustes del juego, listo).
--
-- Solo guarda lo elegido en IN.state; nada se aplica hasta el botón final,
-- que llama a IN.onFinish(state). Lo único que cambia en vivo es esta
-- ventana: el idioma (ns.SetLang, que se deshace al cerrar sin terminar) y
-- su aspecto (acento, esquinas y letra de ZEN o POP), nunca el resto de la
-- interfaz. Las miniaturas son texturas planas (sin brillos ni pulsos).
--
-- IN.state = { step, lang (nil = automático, "es", "en"), look ("MINIMAL" /
-- "ALEGRE"), res (id de tarjeta), gs (escala del juego), es (tamaño de los
-- paneles, db.style.uiScale), zone (zona de juego, nil si la pantalla no es
-- ancha), census (Modules/BarCensus.lua), bars ({ [n] = true }), barMode
-- ("ENSO" / "SAME"), role ("DPS" / "HEAL"), auto (cambio por
-- especialización), opts (clave de HUI.GAME_OPTS = true / false) }

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local M = HUI.media

local IN = HUI:NewModule("Installer")
IN.VERSION = 1 -- se guarda en db.installDone al terminar (o saltar)

local W, H = 1040, 760
local HEAD_H, FOOT_H, PAD_X, PAD_Y = 70, 76, 34, 28
local BODY_W, BODY_H = W - 2 * PAD_X, H - HEAD_H - FOOT_H - 2 * PAD_Y
local ES_MIN, ES_MAX = 0.70, 1.30

local FONT = M.path .. [[Fonts\]]
local TEX = M.path .. [[Textures\]]
local CHECK = [[Interface\Buttons\UI-CheckBox-Check]]

-- Aspecto de la ventana según el estilo elegido en el paso 2
IN.STYLES = {
	MINIMAL = { name = "ZEN", accent = { 0.247, 0.816, 0.878 }, tint = 0.14, win = { 0.059, 0.075, 0.098 },
		round = false, head = FONT .. "BarlowCondensed-SemiBold.ttf", body = FONT .. "BarlowCondensed-Medium.ttf" },
	ALEGRE = { name = "POP", accent = { 1, 0.435, 0.682 }, tint = 0.16, win = { 0.078, 0.098, 0.137 },
		round = true, head = FONT .. "Nunito-ExtraBold.ttf", body = FONT .. "Nunito-Bold.ttf" },
}
local STYLES = IN.STYLES
local TXT, SUB, DIM, FAINT = { 0.910, 0.925, 0.945, 1 }, { 0.725, 0.761, 0.804, 1 }, { 0.545, 0.584, 0.639, 1 },
	{ 0.420, 0.455, 0.502, 1 }
local OFF, INK, STAGE = { 0.227, 0.255, 0.294, 1 }, { 0.039, 0.051, 0.071, 1 }, { 0.027, 0.039, 0.055, 1 }
local WHITE, CLEAR, LINE = { 1, 1, 1, 1 }, { 0, 0, 0, 0 }, { 1, 1, 1, 0.12 }
local LABEL = { 0.788, 0.820, 0.859, 1 }

IN.STEPS = { "Bienvenida", "Estilo", "Pantalla", "Barras", "Rol", "Ajustes", "Listo" }

-- (los mismos textos que el selector de estilo de la configuración)
IN.LOOK_DESC = {
	MINIMAL = "Moderno y limpio: sin cajas en el HUD, texto blanco con borde negro, barras finas y un círculo central entre tu marco y el del objetivo que muestra lo que lanzas.",
	ALEGRE = "Colores vivos: barras en cápsula con brillo, retratos redondos con anillo de clase, esquinas suaves y letra Nunito.",
}

IN.RES_NOTES = {
	["1080"] = "Cada píxel de la interfaz es un píxel de tu pantalla: bordes y letras nítidos. Es la base del diseño.",
	["1440"] = "Más espacio: los paneles quedan más pequeños y separados. Por debajo de 0,64 Enso ajusta la escala por ti, Blizzard no deja bajar tanto.",
	["4k"] = "Se ve del mismo tamaño que en 1080p, pero cada línea usa dos píxeles: el mismo diseño, el doble de fino. Si quieres más espacio, baja a 0,53.",
	uw = "Los paneles se juntan al centro. Con la zona de juego eliges cuánto se abren.",
	suw = "Los paneles se juntan al centro. Con la zona de juego eliges cuánto se abren.",
	custom = "Tu pantalla no está en la lista: la escala recomendada sale de su alto, para que cada píxel de la interfaz sea uno de tu pantalla.",
}

IN.ROLE_NAME = { DPS = "DPS / Tanque", HEAL = "Sanador" }
IN.ROLE_DESC = {
	DPS = "Cooldowns y recursos al centro sobre el círculo, grupo a la izquierda. Al tanquear, la amenaza se ve en el círculo.",
	DPS_FOREVER = "Cooldowns y recursos al centro sobre el círculo, grupo a la izquierda. Al tanquear aparece la lista de amenaza junto al objetivo (línea discontinua).",
	HEAL = "Grupo y banda grandes en el centro, bajo el círculo, donde ya miras. Disipar resaltado y click cast listo.",
}

-- Miniaturas: { izquierda, arriba, ancho, alto (en % del recuadro), nombre }
IN.BLOCKS = {
	all = {
		{ 86, 2, 12, 20, "Minimapa", round = true }, { 87, 27, 11, 26, "Misiones" },
		{ 1, 70, 21, 23, "Chat" }, { 80, 70, 19, 23, "Medidor" },
		{ 34, 85, 32, 8, "Barras" }, { 0, 96, 100, 4, "" },
	},
	HEAL = {
		{ 24, 54, 14, 6, "Player" }, { 46, 47, 8, 14, "", round = true }, { 62, 54, 14, 6, "Target" },
		{ 41, 40, 18, 5, "Cooldowns" }, { 32, 64, 36, 18, "Grupo / banda", hi = true },
	},
	DPS = {
		{ 27, 58, 14, 6, "Player" }, { 46, 55, 8, 14, "", round = true }, { 59, 58, 14, 6, "Target" },
		{ 2, 28, 10, 32, "Grupo" }, { 37, 42, 26, 10, "Cooldowns + recursos", hi = true },
	},
	-- la lista de amenaza es un panel solo de Forever (en Retail va en el círculo)
	THREAT = { { 75, 50, 9, 15, "Amenaza", hi = true, dash = true } },
}

-- Un bloque de 16:9 en otra pantalla. k = lo que ocupa una 16:9 en ella (1 en
-- las normales), zone = zona de juego: lo de los lados va a los lados de la zona
-- y lo del centro no se mueve
local function Fit(l, w, k, zone)
	if w >= 100 then return l, w end
	local c, side = l + w / 2, (100 - 100 * zone) / 2
	if c < 15 then return side + l * k, w * k
	elseif c > 85 then return 100 - side - (100 - l) * k, w * k end
	return 50 + (l - 50) * k, w * k
end

-- Bloques de un diseño. bars: sin el bloque «Barras» (las pinta su paso)
function IN.Blocks(role, k, zone, bars)
	k, zone = k or 1, zone or 1
	local src = {}
	for _, b in ipairs(IN.BLOCKS.all) do
		if not (bars and b[5] == "Barras") then src[#src + 1] = b end
	end
	for _, b in ipairs(IN.BLOCKS[role] or IN.BLOCKS.DPS) do src[#src + 1] = b end
	if role ~= "HEAL" and HUI.IS_FOREVER then src[#src + 1] = IN.BLOCKS.THREAT[1] end
	local out = {}
	for i, b in ipairs(src) do
		local l, w = Fit(b[1], b[3], k, zone)
		out[i] = { l = l, t = b[2], w = w, h = b[4], name = b[5], round = b.round, hi = b.hi, dash = b.dash }
	end
	return out
end

-- Barras en la miniatura (%): 1, 2, 3 y 8 apiladas al centro; 4 a 7, bloques
IN.BAR_SPOTS = { { 35, 90, 30, 4.6 }, { 35, 84.6, 30, 4.6 }, { 35, 79.2, 30, 4.6 }, { 18.5, 84.6, 15.5, 10 },
	{ 66, 84.6, 15.5, 10 }, { 18.5, 73.6, 15.5, 10 }, { 66, 73.6, 15.5, 10 }, { 35, 73.8, 30, 4.6 } }

-- Miniatura del paso Barras: el diseño del rol y encima las barras elegidas.
-- Lo del combate sube lo que haga falta, como hará HUI:PlaceBars.
function IN.BarBlocks(st, card)
	local k = math.min(1, (16 / 9) * card.h / card.w)
	local zone = st.zone or 1
	local side = (100 - 100 * zone) / 2
	local out, bars, top = IN.Blocks(st.role, k, zone, true), {}, 100
	local plan = ns.BarCensus.Plan(st.census, st.bars, st.barMode)
	for n = 1, 8 do
		if st.bars[n] then
			local s, r = IN.BAR_SPOTS[n], plan.rects["bar" .. n]
			local l, w = Fit(s[1], s[3], k, zone)
			local t, h = s[2], s[4]
			if r then
				local cfg = plan.bars["bar" .. n]
				local long, short = math.ceil(cfg.buttons / cfg.lines), cfg.lines
				if cfg.orient == "V" then long, short = short, long end
				w, h = long * r.btn * card.h / card.w * 104, short * r.btn * 104
				local cx = r.cx * 100 + (r.cx < 0.15 and side or r.cx > 0.85 and -side or 0)
				l = math.max(side, math.min(100 - side - w, cx - w / 2))
				t = math.max(0, math.min(95.5 - h, (1 - r.cy) * 100 - h / 2))
			end
			bars[#bars + 1] = { l = l, t = t, w = w, h = h, name = tostring(n), solid = true }
			if t > 50 and l < 67 and l + w > 33 then top = math.min(top, t) end
		end
	end
	local low = 0
	for _, b in ipairs(out) do
		b.hi = nil -- aquí lo que resalta son las barras
		if b.name == "Chat" or b.name == "Medidor" then -- (sitio para las 4 a 7)
			local w = 15.5 * k
			if b.name == "Medidor" then b.l = b.l + b.w - w end
			b.w = w
		end
		if b.l > 20 and b.l + b.w < 80 and b.t > 30 then low = math.max(low, b.t + b.h) end
	end
	local up = math.max(0, low + 1.5 - top)
	for _, b in ipairs(out) do
		if b.l > 20 and b.l + b.w < 80 and b.t > 30 then b.t = b.t - up end
	end
	for _, b in ipairs(bars) do out[#out + 1] = b end
	return out
end

-- Escala de la ventana para que quepa con 40 de margen por lado
function IN:FitScale(uiW, uiH)
	return math.min(1, (uiW - 80) / W, (uiH - 80) / H)
end

local function Clamp(v, a, b) return math.max(a, math.min(b, v)) end
local function Round2(v) return math.floor(v * 100 + 0.5) / 100 end

-- 0,71 en español; 0.71 en inglés
local function F2(v)
	local s = string.format("%.2f", v)
	return ns.LANG == "es" and (s:gsub("%.", ",")) or s
end

local function LangName(lang) return lang == "en" and "English" or "Español" end

---------------------------------------------------------------------------
-- Piezas (las esquinas y la letra siguen al estilo elegido en la ventana)
---------------------------------------------------------------------------
local boxes, fonts = {}, {}

local function Tex(parent, layer, file, sub)
	local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub)
	t:SetTexture(file or M.white)
	return t
end

local function Color(t, c, a)
	t:SetVertexColor(c[1], c[2], c[3], a or c[4] or 1)
end

local function TColor(fs, c)
	fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
end

-- Fondo y borde de 9 trozos
local function Box(f, small)
	f.bgT = f:CreateTexture(nil, "BACKGROUND")
	f.bgT:SetAllPoints()
	f.edgeT = f:CreateTexture(nil, "BORDER")
	f.edgeT:SetAllPoints()
	f.small = small
	boxes[#boxes + 1] = f
	return f
end

local function Skin(f, pal)
	local file = pal.round and (f.small and "round_s_" or "round_") or (f.small and "soft_s_" or "soft_")
	local margin = (pal.round and not f.small) and 16 or 8
	HUI:Slice(f.bgT, file .. "fill.tga", margin)
	HUI:Slice(f.edgeT, file .. "edge.tga", margin)
end

local function Paint(f, bg, edge)
	Color(f.bgT, bg)
	Color(f.edgeT, edge)
end

-- kind: "head" / "body" (letra del estilo de la ventana) o "MINIMAL" /
-- "ALEGRE" (siempre la de ese estilo: títulos de sus tarjetas)
local function FontFile(kind, pal)
	local fixed = STYLES[kind]
	if fixed then return fixed.head end
	return kind == "head" and pal.head or pal.body
end

local function SetFont(fs, pal)
	if not fs:SetFont(FontFile(fs.fontKind, pal), fs.fontSize, "") then fs:SetFont(M.font, fs.fontSize, "") end
end

local function Text(parent, kind, size, color)
	local fs = parent:CreateFontString(nil, "OVERLAY")
	fs.fontKind, fs.fontSize = kind, size
	SetFont(fs, IN.pal or STYLES.MINIMAL)
	fs:SetJustifyH("LEFT")
	fs:SetWordWrap(false)
	fs:SetShadowColor(0, 0, 0, 0.6)
	fs:SetShadowOffset(1, -1)
	TColor(fs, color or TXT)
	fonts[#fonts + 1] = fs
	return fs
end

local function Wrap(fs, w)
	fs:SetWidth(w)
	fs:SetWordWrap(true)
	fs:SetJustifyV("TOP")
	return fs
end

local function Width(fs) return fs:GetStringWidth() or 0 end

local function Btn(parent, w, h, onClick, small, size, kind)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(w, h)
	Box(b, small ~= false)
	b.text = Text(b, kind or "head", size or 15)
	b.text:SetPoint("CENTER")
	b:SetScript("OnClick", function(self)
		HUI:Sound("click")
		onClick(self)
	end)
	b:SetScript("OnEnter", function(self)
		self.hover = true
		if self.Paint then self:Paint() end
	end)
	b:SetScript("OnLeave", function(self)
		self.hover = nil
		if self.Paint then self:Paint() end
	end)
	return b
end

local function Tint(a) return { a[1], a[2], a[3], IN.pal.tint } end

-- Tarjeta o botón elegible: elegido = relleno suave y borde del acento
local function PaintChoice(c)
	local a = IN.pal.accent
	if c.sel then
		Paint(c, Tint(a), a)
	else
		Paint(c, { 1, 1, 1, 0.02 }, c.hover and { 1, 1, 1, 0.35 } or LINE)
	end
	if c.title then TColor(c.title, c.sel and a or TXT) end
end

-- Botón principal: relleno del acento, letra oscura
local function PaintPrimary(b)
	local a = IN.pal.accent
	local k = b.hover and 1.12 or 1
	Paint(b, { math.min(1, a[1] * k), math.min(1, a[2] * k), math.min(1, a[3] * k), 1 }, CLEAR)
	TColor(b.text, INK)
end

local function PaintOutline(b)
	Paint(b, b.hover and { 1, 1, 1, 0.05 } or CLEAR, b.hover and { 1, 1, 1, 0.35 } or LINE)
	TColor(b.text, TXT)
end

local function Line(parent)
	local t = Tex(parent, "BORDER")
	Color(t, LINE)
	return t
end

-- Encabezado de una página: título y una línea de explicación
local function Heading(p)
	p.title = Text(p, "head", 30)
	p.title:SetPoint("TOPLEFT", 0, 0)
	p.sub = Wrap(Text(p, "body", 15, DIM), BODY_W)
	p.sub:SetPoint("TOPLEFT", p.title, "BOTTOMLEFT", 0, -6)
end

-- Aviso del juego por encima de estas ventanas (el recuadro es compartido: al
-- cerrar vuelve a su capa)
local function Popup(name, def, ...)
	def.timeout, def.whileDead, def.hideOnEscape, def.preferredIndex = 0, true, true, 3
	def.OnShow = function(popup)
		popup.ensoStrata = popup:GetFrameStrata()
		popup:SetFrameStrata("FULLSCREEN_DIALOG")
	end
	def.OnHide = function(popup)
		if popup.ensoStrata then popup:SetFrameStrata(popup.ensoStrata) end
	end
	StaticPopupDialogs[name] = def
	StaticPopup_Show(name, ...)
end

-- Las mismas piezas para la ventana de la copia de seguridad (BeforeUI.lua)
ns.InstallerUI = {
	Box = Box, Text = Text, Wrap = Wrap, Btn = Btn, Line = Line, Paint = Paint, TColor = TColor, Popup = Popup,
	PaintPrimary = PaintPrimary, PaintOutline = PaintOutline,
	colors = { TXT = TXT, SUB = SUB, DIM = DIM, LINE = LINE },
	WinColor = function() local w = IN.pal.win return { w[1], w[2], w[3], 0.98 } end,
	-- esquinas y letra de un estilo en todas las piezas
	Dress = function(look)
		IN.pal, IN.skinned = STYLES[look] or STYLES.MINIMAL, nil
		for _, b in ipairs(boxes) do Skin(b, IN.pal) end
		for _, fs in ipairs(fonts) do SetFont(fs, IN.pal) end
	end,
}

---------------------------------------------------------------------------
-- Miniaturas de diseño (bloques planos)
---------------------------------------------------------------------------
local function NewBlock(view)
	local b = CreateFrame("Frame", nil, view)
	b.fill = Tex(b, "BACKGROUND")
	b.fill:SetAllPoints()
	b.disc = Tex(b, "BACKGROUND", TEX .. "port_circle.tga")
	b.disc:SetPoint("CENTER")
	b.ring = Tex(b, "BORDER", TEX .. [[Minimal\ring.tga]])
	b.ring:SetAllPoints(b.disc)
	b.edges = {}
	for i, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
		local e = Tex(b, "BORDER")
		e:SetPoint(side)
		if i <= 2 then
			e:SetPoint(side .. "LEFT")
			e:SetPoint(side .. "RIGHT")
			e:SetHeight(1)
		else
			e:SetPoint("TOP" .. side)
			e:SetPoint("BOTTOM" .. side)
			e:SetWidth(1)
		end
		b.edges[i] = e
	end
	b.dashes = {}
	b.label = Wrap(Text(b, "body", 11, LABEL), 10)
	b.label:SetJustifyH("CENTER")
	b.label:SetJustifyV("MIDDLE")
	b.label:SetPoint("CENTER")
	return b
end

-- Borde discontinuo: trozos de 4 con huecos de 3
local function Dashes(b, w, h, col)
	local n = 0
	local function Dash(x, y, dw, dh)
		n = n + 1
		local d = b.dashes[n]
		if not d then
			d = Tex(b, "BORDER")
			b.dashes[n] = d
		end
		d:ClearAllPoints()
		d:SetPoint("TOPLEFT", b, "TOPLEFT", x, -y)
		d:SetSize(dw, dh)
		Color(d, col)
		d:Show()
	end
	for x = 0, w - 4, 7 do
		Dash(x, 0, 4, 1)
		Dash(x, h - 1, 4, 1)
	end
	for y = 0, h - 4, 7 do
		Dash(0, y, 1, 4)
		Dash(w - 1, y, 1, 4)
	end
	for i = n + 1, #b.dashes do b.dashes[i]:Hide() end
end

local function DrawBlocks(view, list, labels, vw, vh)
	view.pool = view.pool or {}
	local a = IN.pal.accent
	for i, d in ipairs(list) do
		local b = view.pool[i] or NewBlock(view)
		view.pool[i] = b
		local w, h = d.w * vw / 100, d.h * vh / 100
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", view, "TOPLEFT", d.l * vw / 100, -d.t * vh / 100)
		b:SetSize(w, h)
		local fill = d.solid and { a[1], a[2], a[3], 0.9 } or d.hi and Tint(a) or { 1, 1, 1, 0.06 }
		local edge = d.hi and a or { 1, 1, 1, 0.2 }
		b.fill:SetShown(not d.round)
		b.disc:SetShown(d.round and true or false)
		b.ring:SetShown(d.round and true or false)
		if d.round then
			local s = math.min(w, h)
			b.disc:SetSize(s, s)
			Color(b.disc, fill)
			Color(b.ring, edge)
		else
			Color(b.fill, fill)
		end
		for _, e in ipairs(b.edges) do
			e:SetShown(not d.round and not d.dash)
			Color(e, edge)
		end
		if d.dash and not d.round then
			Dashes(b, math.floor(w), math.floor(h), edge)
		else
			for _, x in ipairs(b.dashes) do x:Hide() end
		end
		b.label:SetWidth(math.max(10, w - 4))
		TColor(b.label, d.solid and INK or LABEL)
		b.label:SetText(labels and d.name ~= "" and L[d.name] or "")
		b:Show()
	end
	for i = #list + 1, #view.pool do view.pool[i]:Hide() end
end

---------------------------------------------------------------------------
-- Especialidades del personaje y el diseño que les toca
---------------------------------------------------------------------------
function IN:SpecList()
	local list = {}
	if HUI.IS_FOREVER then
		-- sin especialidades: el árbol con más puntos
		local tree = HUI:PlayerSpecName()
		local role = tree and HUI.RoleForSpec({ class = select(2, UnitClass("player")), tree = tree })
		if role then list[1] = { name = tree, role = role } end
		return list
	end
	local CS = C_SpecializationInfo
	local GetNum = (CS and CS.GetNumSpecializations) or GetNumSpecializations
	local GetInfo = (CS and CS.GetSpecializationInfo) or GetSpecializationInfo
	if not (GetNum and GetInfo) then return list end
	for i = 1, GetNum() or 0 do
		local ok, _, name, _, _, specRole = pcall(GetInfo, i)
		local role = ok and HUI.RoleForSpec({ role = specRole })
		if role and name then list[#list + 1] = { name = name, role = role } end
	end
	return list
end

local function SpecNames(list, role)
	local names = {}
	for _, s in ipairs(list) do
		if s.role == role then names[#names + 1] = s.name end
	end
	return table.concat(names, ", ")
end

---------------------------------------------------------------------------
-- Páginas
---------------------------------------------------------------------------
local PAGES = {}

-- 1 · Bienvenida e idioma
PAGES[1] = function(self, p)
	p.logo = HUI:CreateLogo(p, 260)
	p.logo:SetPoint("LEFT", 10, 0)
	local col = CreateFrame("Frame", nil, p)
	col:SetSize(600, 360)
	col:SetPoint("LEFT", p, "LEFT", 318, 0)
	p.title = Text(col, "head", 44)
	p.title:SetPoint("TOPLEFT", 0, 0)
	p.text = Wrap(Text(col, "body", 17, SUB), 580)
	p.text:SetPoint("TOPLEFT", p.title, "BOTTOMLEFT", 0, -16)
	p.langLbl = Text(col, "body", 14, DIM)
	p.langLbl:SetPoint("TOPLEFT", p.text, "BOTTOMLEFT", 0, -18)
	self.langButtons = {}
	for i, key in ipairs({ "auto", "es", "en" }) do
		local b = Btn(col, 120, 40, function(btn) IN:PickLang(btn.key) end, true, 15, "body")
		b.key = key
		b.Paint = PaintChoice
		if i == 1 then
			b:SetPoint("TOPLEFT", p.langLbl, "BOTTOMLEFT", 0, -8)
		else
			b:SetPoint("LEFT", self.langButtons[i - 1], "RIGHT", 8, 0)
		end
		self.langButtons[i] = b
	end
	p.langNote = Wrap(Text(col, "body", 13, DIM), 580)
	p.langNote:SetPoint("TOPLEFT", self.langButtons[1], "BOTTOMLEFT", 0, -8)
	p.game = Text(col, "body", 14, DIM)
	p.game:SetPoint("TOPLEFT", p.langNote, "BOTTOMLEFT", 0, -18)
	p.char = Text(col, "body", 14, DIM)
	p.char:SetPoint("TOPLEFT", p.game, "BOTTOMLEFT", 0, -8)

	function p.Refresh()
		local st, a = IN.state, IN.pal.accent
		Color(p.logo.acc, a)
		p.title:SetText(L["Bienvenido a Enso"])
		p.text:SetText(L["En siete pasos dejamos tu interfaz lista: idioma, estilo, pantalla, barras, rol y ajustes del juego. Nada se aplica hasta el final y puedes volver a abrir esto cuando quieras con /enso install."])
		p.langLbl:SetText(L["Idioma"])
		for _, b in ipairs(IN.langButtons) do
			b.text:SetText(b.key == "auto" and (L["Automático"] .. " · " .. LangName(ns.AUTO_LANG)) or LangName(b.key))
			b:SetWidth(math.max(110, Width(b.text) + 36))
			b.sel = (st.lang or "auto") == b.key
			b:Paint()
		end
		p.langNote:SetText(L["Se detecta del cliente del juego: con el juego en español (España o México) sale en español; en inglés y cualquier otro idioma, en inglés."])
		local build = GetBuildInfo and GetBuildInfo()
		local game = HUI.IS_FOREVER and "WoW Forever" or ("Retail" .. (build and (" · " .. build) or ""))
		p.game:SetText(L["Juego: %s"]:format("|cffe8ecf1" .. game .. "|r"))
		local class = UnitClass and UnitClass("player")
		local spec = HUI:PlayerSpecName() or L["sin especialización"]
		p.char:SetText(L["Personaje: %s"]:format("|cffe8ecf1" .. (class or "?") .. " · " .. spec .. "|r"))
	end
end

-- 2 · Estilo (las vistas previas del selector de la configuración)
PAGES[2] = function(self, p)
	Heading(p)
	local CF = HUI.modules.Config
	local previews = CF and CF.LOOK_PREVIEWS or {}
	local CW, BW, BH = (BODY_W - 22) / 2, (BODY_W - 22) / 2 - 36, 200
	self.lookCards = {}
	for i, key in ipairs({ "MINIMAL", "ALEGRE" }) do
		local c = Btn(p, CW, 344, function(btn) IN:PickLook(btn.key) end, false)
		c.key = key
		c.Paint = PaintChoice
		c:SetPoint("TOPLEFT", (i - 1) * (CW + 22), -80)
		c.text:Hide()
		local box = CreateFrame("Frame", nil, c)
		box:SetPoint("TOPLEFT", 18, -18)
		box:SetSize(BW, BH)
		Box(box, true)
		box:SetClipsChildren(true)
		c.box = box
		-- dibujadas a 364 × 180 (su tamaño en la configuración) y agrandadas
		local stage = CreateFrame("Frame", nil, box)
		stage:SetSize(364, 180)
		stage:SetScale(math.min(BW / 364, BH / 180))
		stage:SetPoint("CENTER")
		if previews[key] then previews[key](stage) end
		c.title = Text(c, key, 24)
		c.title:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -14)
		c.title:SetText(STYLES[key].name)
		c.desc = Wrap(Text(c, "body", 14, SUB), BW)
		c.desc:SetPoint("TOPLEFT", c.title, "BOTTOMLEFT", 0, -6)
		self.lookCards[i] = c
	end

	function p.Refresh()
		p.title:SetText(L["Elige tu estilo"])
		p.sub:SetText(L["El instalador cambia contigo para que veas cómo queda. Cada estilo guarda su propia configuración."])
		for _, c in ipairs(IN.lookCards) do
			c.sel = IN.state.look == c.key
			c:Paint()
			Paint(c.box, STAGE, CLEAR)
			c.desc:SetText(L[IN.LOOK_DESC[c.key]])
		end
	end
end

local function Slider(parent, w, lo, hi, step, onChange)
	local s = CreateFrame("Slider", nil, parent)
	s:SetSize(w, 18)
	s:SetOrientation("HORIZONTAL")
	s:SetMinMaxValues(lo, hi)
	s:SetValueStep(step)
	s:SetObeyStepOnDrag(true)
	s:EnableMouse(true)
	s.track = Tex(s, "BACKGROUND")
	s.track:SetHeight(4)
	s.track:SetPoint("LEFT")
	s.track:SetPoint("RIGHT")
	Color(s.track, { 1, 1, 1, 0.12 })
	s.thumb = Tex(s, "OVERLAY", TEX .. "port_circle.tga")
	s.thumb:SetSize(16, 16)
	s:SetThumbTexture(s.thumb)
	s.fill = Tex(s, "ARTWORK")
	s.fill:SetHeight(4)
	s.fill:SetPoint("LEFT")
	s.fill:SetPoint("RIGHT", s.thumb, "CENTER")
	s:SetScript("OnValueChanged", function(self, v)
		if self.setting then return end
		onChange(Round2(v))
	end)
	function s:Set(v)
		self.setting = true
		self:SetValue(v)
		self.setting = nil
	end
	function s:Paint(a)
		Color(self.thumb, WHITE)
		Color(self.fill, a)
	end
	return s
end

-- 3 · Pantalla y escala
PAGES[3] = function(self, p)
	Heading(p)
	self.resCards = {}
	for i = 1, #HUI.RESOLUTIONS + 1 do
		local c = Btn(p, 100, 74, function(btn) IN:PickRes(btn.card.id) end, true)
		c.Paint = PaintChoice
		c.text:Hide()
		c.name = Text(c, "head", 20)
		c.name:SetPoint("TOPLEFT", 14, -12)
		c.tag = Wrap(Text(c, "body", 13, DIM), 80)
		c.tag:SetPoint("TOPLEFT", c.name, "BOTTOMLEFT", 0, -2)
		c.title = c.name
		self.resCards[i] = c
	end
	local view = CreateFrame("Frame", nil, p)
	view:SetPoint("TOPLEFT", 0, -164)
	view:SetSize(480, 270)
	Box(view, true)
	view:SetClipsChildren(true)
	self.view = view
	p.caption = Text(p, "body", 13, DIM)
	p.caption:SetPoint("TOPLEFT", view, "BOTTOMLEFT", 0, -8)

	local X, RW = 506, BODY_W - 506
	p.gsLbl = Text(p, "body", 14)
	p.gsLbl:SetPoint("TOPLEFT", X, -164)
	p.gsVal = Text(p, "head", 15)
	p.gsVal:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, -164)
	p.gs = Slider(p, RW, HUI.GAME_SCALE_MIN, HUI.GAME_SCALE_MAX, 0.01, function(v) IN:SetGs(v) end)
	p.gs:SetPoint("TOPLEFT", X, -186)
	p.gsRec = Text(p, "body", 13)
	p.gsRec:SetPoint("TOPLEFT", X, -210)
	p.esLbl = Text(p, "body", 14)
	p.esLbl:SetPoint("TOPLEFT", X, -248)
	p.esVal = Text(p, "head", 15)
	p.esVal:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, -248)
	p.es = Slider(p, RW, ES_MIN, ES_MAX, 0.05, function(v) IN:SetEs(v) end)
	p.es:SetPoint("TOPLEFT", X, -270)
	local note = CreateFrame("Frame", nil, p)
	note:SetPoint("TOPLEFT", X, -312)
	note:SetSize(RW, 100)
	Box(note, true)
	p.noteBox = note
	p.note = Wrap(Text(note, "body", 14, SUB), RW - 28)
	p.note:SetPoint("TOPLEFT", 14, -12)
	-- bordes de la zona de juego en la vista
	p.edges = { Tex(view, "OVERLAY"), Tex(view, "OVERLAY") }
	-- ZONA DE JUEGO: solo en pantallas anchas
	local zone = CreateFrame("Frame", nil, p)
	zone:SetPoint("TOPLEFT", 0, -416)
	zone:SetSize(BODY_W, 130)
	self.zone = zone
	zone.lbl = Text(zone, "head", 18)
	zone.lbl:SetPoint("TOPLEFT", 0, 0)
	zone.val = Text(zone, "body", 14, DIM)
	zone.val:SetPoint("TOPRIGHT", 0, -2)
	zone.btns = {}
	for i = 1, 3 do
		local zw = (BODY_W - 20) / 3
		local b = Btn(zone, zw, 58, function(btn) IN:SetZone(btn.zone) end, true)
		b:SetPoint("TOPLEFT", (i - 1) * (zw + 10), -28)
		b.Paint = PaintChoice
		b.text:Hide()
		b.title = Text(b, "head", 17)
		b.title:SetPoint("TOPLEFT", 14, -10)
		b.desc = Text(b, "body", 13, DIM)
		b.desc:SetPoint("TOPLEFT", b.title, "BOTTOMLEFT", 0, -3)
		zone.btns[i] = b
	end
	zone.s = Slider(zone, BODY_W, 0.5, 1, 0.01, function(v) IN:SetZone(v) end)
	zone.s:SetPoint("TOPLEFT", 0, -100)

	function p.Refresh()
		local st, a = IN.state, IN.pal.accent
		local card = IN:Card()
		p.title:SetText(L["Tu pantalla"])
		local pw, ph = IN:PhysicalSize()
		p.sub:SetText(L["Detectada: %s. Elige otra si juegas en ventana o con otro monitor."]:format(
			"|cffffffff" .. pw .. " × " .. ph .. "|r"))
		local n = #IN.cards
		local cw = (BODY_W - 12 * (n - 1)) / n
		for i, c in ipairs(IN.resCards) do
			local d = IN.cards[i]
			c:SetShown(d ~= nil)
			if d then
				c.card = d
				c:SetWidth(cw)
				c.tag:SetWidth(cw - 24)
				c:ClearAllPoints()
				c:SetPoint("TOPLEFT", (i - 1) * (cw + 12), -80)
				c.name:SetText(d.id == "custom" and d.name or L[d.name])
				local tag = d.tag and L[d.tag] or ""
				if d.detected then tag = tag ~= "" and (tag .. " · " .. L["detectada"]) or L["detectada"] end
				c.tag:SetText(tag)
				c.sel = st.res == d.id
				c:Paint()
				TColor(c.tag, c.sel and a or DIM)
			end
		end
		-- vista: 16:9 (o la forma de tu pantalla); 21:9 o 32:9 en las anchas
		local uw = card.w / card.h > 2
		local vh = uw and (card.w / card.h > 3 and 135 or 206) or math.min(300, math.floor(480 * card.h / card.w + 0.5))
		view:SetHeight(vh)
		Paint(view, STAGE, LINE)
		local centre, least = HUI.ZoneFor(card.w, card.h)
		DrawBlocks(view, IN.Blocks(st.role, centre, st.zone), true, 480, vh)
		local z = st.zone or 1
		for i, e in ipairs(p.edges) do
			e:SetShown(z < 1)
			e:SetSize(2, vh)
			e:ClearAllPoints()
			e:SetPoint("TOPLEFT", (i == 1 and (1 - z) / 2 or (1 + z) / 2) * 480 - 1, 0)
			Color(e, a, 0.6)
		end
		zone:SetShown(centre ~= nil)
		if centre then
			zone.lbl:SetText(L["Zona de juego"])
			zone.val:SetText(L["%d de %d píxeles de ancho"]:format(math.floor(card.w * z + 0.5), card.w))
			for i, d in ipairs({
				{ centre, L["Todo al centro"], L["Como en una pantalla 16:9"] },
				{ (1 + centre) / 2, L["Intermedio"], L["Un poco más abierto"] },
				{ 1, L["A los bordes"], L["Chat, mapa y medidor en las esquinas"] },
			}) do
				local b = zone.btns[i]
				b.zone, b.sel = d[1], math.abs(z - d[1]) < 0.006
				b.title:SetText(d[2])
				b.desc:SetText(d[3])
				b:Paint()
			end
			zone.s.setting = true -- (cambiar los topes también avisa)
			zone.s:SetMinMaxValues(least, 1)
			zone.s:Set(z)
			zone.s:Paint(a)
		end
		local cname = card.id == "custom" and card.name or L[card.name]
		p.caption:SetText(L["Vista del diseño %s en %s"]:format(L[IN.ROLE_NAME[st.role]], cname))

		local rec = HUI.RecommendedScale(card.h)
		local exact = math.abs(rec - (card.h >= 2000 and 1536 or 768) / card.h) < 0.001
		local why = exact and (card.h >= 2000 and L["doble nitidez"] or L["nítida al píxel"])
		p.gsLbl:SetText(L["Escala del juego"])
		p.gsVal:SetText(F2(st.gs))
		p.gs:Set(st.gs)
		p.gs:Paint(a)
		p.gsRec:SetText(why and L["Recomendada: %s · %s"]:format(F2(rec), why) or L["Recomendada: %s"]:format(F2(rec)))
		TColor(p.gsRec, a)
		p.esLbl:SetText(L["Tamaño de los paneles de Enso"])
		p.esVal:SetText(F2(st.es))
		p.es:Set(st.es)
		p.es:Paint(a)
		p.note:SetText(L[IN.RES_NOTES[card.id] or IN.RES_NOTES.custom])
		local th = p.note:GetStringHeight() or 0
		note:SetHeight(math.max(48, th + 24))
		Paint(note, { 1, 1, 1, 0.04 }, CLEAR)
	end
end

-- 4 · Barras: cuántas, cuáles y dónde
PAGES[4] = function(self, p)
	Heading(p)
	local LW, X = 420, 448
	local RW = BODY_W - X
	p.ask = Text(p, "head", 18)
	p.ask:SetPoint("TOPLEFT", 0, -88)
	local more = Btn(p, 40, 40, function() IN:MoreBars() end, true, 24)
	more:SetPoint("TOPRIGHT", p, "TOPLEFT", LW, -78)
	more.text:SetText("+")
	p.count = Text(p, "head", 26)
	p.count:SetWidth(48)
	p.count:SetJustifyH("CENTER")
	p.count:SetPoint("RIGHT", more, "LEFT", -4, 0)
	local less = Btn(p, 40, 40, function() IN:LessBars() end, true, 24)
	less:SetPoint("RIGHT", p.count, "LEFT", -4, 0)
	less.text:SetText("-")
	more.Paint, less.Paint = PaintOutline, PaintOutline
	self.barMore, self.barLess, self.barRows = more, less, {}
	for n = 1, 8 do
		local r = Btn(p, LW, 40, function(b) IN:FlipBar(b.n) end, true)
		r.n = n
		r:SetPoint("TOPLEFT", 0, -128 - (n - 1) * 41)
		r.text:Hide()
		r.box = CreateFrame("Frame", nil, r)
		r.box:SetSize(18, 18)
		r.box:SetPoint("LEFT", 10, 0)
		Box(r.box, true)
		r.mark = Tex(r.box, "OVERLAY", CHECK)
		r.mark:SetSize(18, 18)
		r.mark:SetPoint("CENTER")
		r.name = Text(r, "head", 16)
		r.name:SetPoint("LEFT", 40, 0)
		r.was = Text(r, "body", 14, DIM)
		r.was:SetPoint("LEFT", 116, 0)
		r.use = Text(r, "body", 14)
		r.use:SetPoint("RIGHT", -10, 0)
		function r:Paint()
			local on, a = IN.state.bars[self.n], IN.pal.accent
			Paint(self, self.hover and { 1, 1, 1, 0.06 } or { 1, 1, 1, 0.02 }, CLEAR)
			Paint(self.box, on and a or CLEAR, on and a or { 1, 1, 1, 0.35 })
			self.mark:SetShown(on and true or false)
			Color(self.mark, INK)
		end
		self.barRows[n] = r
	end
	p.lost = Wrap(Text(p, "body", 14), LW)
	p.lost:SetPoint("TOPLEFT", 0, -466)
	self.barModes = {}
	for i, mode in ipairs({ "ENSO", "SAME" }) do
		local b = Btn(p, (RW - 8) / 2, 40, function(btn) IN:PickBarMode(btn.mode) end, true, 15)
		b.mode = mode
		b:SetPoint("TOPLEFT", X + (i - 1) * ((RW - 8) / 2 + 8), -78)
		b.title = b.text
		b.Paint = PaintChoice
		self.barModes[i] = b
	end
	local view = CreateFrame("Frame", nil, p)
	view:SetPoint("TOPLEFT", X, -128)
	view:SetSize(RW, 295)
	Box(view, true)
	view:SetClipsChildren(true)
	self.barView = view
	p.where = Wrap(Text(p, "body", 14, SUB), RW)
	p.where:SetPoint("TOPLEFT", view, "BOTTOMLEFT", 0, -8)
	p.cdTitle = Text(p, "head", 15)
	p.cdTitle:SetPoint("TOPLEFT", p.where, "BOTTOMLEFT", 0, -10)
	p.cdText = Wrap(Text(p, "body", 13, DIM), RW)
	p.cdText:SetPoint("TOPLEFT", p.cdTitle, "BOTTOMLEFT", 0, -3)

	function p.Refresh()
		local st, BC = IN.state, ns.BarCensus
		local census, card = st.census, IN:Card()
		p.title:SetText(L["Tus barras"])
		p.sub:SetText(L["Todo lo que usas ya viene marcado: no se quita nada si tú no lo quitas."])
		p.ask:SetText(L["¿Cuántas barras quieres?"])
		local count = BC.Count(st.bars)
		p.count:SetText(count)
		TColor(p.count, IN.pal.accent)
		more:Paint()
		less:Paint()
		more:SetAlpha(count < 8 and 1 or 0.35)
		less:SetAlpha(count > 1 and 1 or 0.35)
		for n, r in ipairs(IN.barRows) do
			local b = census.bars[n]
			r.name:SetText(L["Barra %d"]:format(n))
			r.was:SetText(not b.on and not census.other and L["apagada"] or not b.rect and ""
				or (b.orient == "V" and L["vertical"] or b.rows > 1 and L["%d filas"]:format(b.rows) or L["1 fila"]))
			r.use:SetText(b.spells == 0 and L["vacía"] or b.spells == 1 and L["1 hechizo"] or L["%d hechizos"]:format(b.spells))
			TColor(r.use, b.spells > 0 and TXT or DIM)
			r:Paint()
		end
		local lost = BC.Lost(census, st.bars)
		if #lost > 0 then
			p.lost:SetText(L["Dejarán de verse: %s. Los hechizos no se borran."]:format(BC.Names(lost)))
			TColor(p.lost, { 1, 0.769, 0.420 })
		else
			p.lost:SetText(L["No pierdes ninguna barra con hechizos."])
			TColor(p.lost, { 0.561, 0.851, 0.659 })
		end
		local same = IN:CanKeepPlace()
		for _, b in ipairs(IN.barModes) do
			b.sel = st.barMode == b.mode
			b.text:SetText(b.mode == "SAME" and L["Donde las tenía"] or L["Ordenadas por Enso"])
			b:Paint()
			b:SetAlpha((b.mode == "ENSO" or same) and 1 or 0.35)
		end
		local vh = math.min(295, math.floor(RW * card.h / card.w + 0.5))
		view:SetHeight(vh)
		Paint(view, STAGE, LINE)
		DrawBlocks(view, IN.BarBlocks(st, card), true, RW, vh)
		local where = L["La 1, 2, 3 y 8 al centro. A los lados, en bloques de 6 × 2, la 4 y la 5, y encima la 6 y la 7."]
		if census.other then where = L["Usas %s: no se sabe dónde tenías cada barra, así que las ordena Enso."]:format(census.other)
		elseif st.barMode == "SAME" then where = L["Mismo sitio, filas y tamaño que tenías, con el estilo de Enso. Si algo choca, se mueve lo de Enso y no tu barra."] end
		p.where:SetText(where)
		local cd = census.cdm
		p.cdTitle:SetShown(cd ~= nil)
		p.cdText:SetShown(cd ~= nil)
		if cd then
			p.cdTitle:SetText(cd.on and L["Gestor de reutilizaciones: encendido"] or L["Gestor de reutilizaciones: apagado"])
			local rows = {}
			if cd.ess then rows[#rows + 1] = L["Esenciales: %d por fila."]:format(cd.ess) end
			if cd.uti then rows[#rows + 1] = L["Utilidad: %d por fila."]:format(cd.uti) end
			rows[#rows + 1] = L["Se conservan tus hechizos, su orden y los iconos por fila."]
			p.cdText:SetText(table.concat(rows, " "))
		end
	end
end

-- 5 · Rol
PAGES[5] = function(self, p)
	Heading(p)
	local CW = (BODY_W - 22) / 2
	self.roleCards = {}
	for i, role in ipairs({ "DPS", "HEAL" }) do
		local c = Btn(p, CW, 292, function(btn) IN:PickRole(btn.role) end, false)
		c.role = role
		c.Paint = PaintChoice
		c:SetPoint("TOPLEFT", (i - 1) * (CW + 22), -80)
		c.text:Hide()
		c.title = Text(c, "head", 22)
		c.title:SetPoint("TOPLEFT", 14, -14)
		c.specs = Text(c, "body", 13, DIM)
		c.specs:SetPoint("BOTTOMLEFT", c.title, "BOTTOMRIGHT", 10, 2)
		c.mini = CreateFrame("Frame", nil, c)
		c.mini:SetPoint("TOPLEFT", 14, -50)
		c.mini:SetSize(320, 180)
		Box(c.mini, true)
		c.mini:SetClipsChildren(true)
		c.desc = Wrap(Text(c, "body", 13, SUB), CW - 28)
		c.desc:SetPoint("TOPLEFT", c.mini, "BOTTOMLEFT", 0, -10)
		self.roleCards[i] = c
	end
	local row = CreateFrame("Frame", nil, p)
	row:SetPoint("TOPLEFT", 0, -390)
	row:SetSize(BODY_W, 64)
	Box(row, true)
	p.row = row
	local sw = Btn(row, 50, 28, function() IN:ToggleAuto() end, true)
	sw:SetPoint("LEFT", 16, 0)
	sw.text:Hide()
	sw.knob = Tex(sw, "ARTWORK", TEX .. "port_circle.tga")
	sw.knob:SetSize(22, 22)
	function sw:Paint()
		local on = IN.state.auto
		Paint(self, on and IN.pal.accent or OFF, self.hover and { 1, 1, 1, 0.35 } or CLEAR)
		Color(self.knob, WHITE)
		self.knob:ClearAllPoints()
		self.knob:SetPoint(on and "RIGHT" or "LEFT", on and -3 or 3, 0)
	end
	self.autoSwitch = sw
	p.autoTitle = Text(row, "body", 15)
	p.autoTitle:SetPoint("TOPLEFT", sw, "TOPRIGHT", 20, 4)
	p.autoTxt = Wrap(Text(row, "body", 13, DIM), 420)
	p.autoTxt:SetPoint("TOPLEFT", p.autoTitle, "BOTTOMLEFT", 0, -3)
	p.chips = {}
	for i = 1, 2 do
		local chip = CreateFrame("Frame", nil, row)
		chip:SetSize(100, 28)
		Box(chip, true)
		chip.text = Text(chip, "body", 13)
		chip.text:SetPoint("CENTER")
		if i == 1 then chip:SetPoint("RIGHT", -16, 0) else chip:SetPoint("RIGHT", p.chips[1], "LEFT", -8, 0) end
		p.chips[i] = chip
	end

	function p.Refresh()
		local st = IN.state
		p.title:SetText(L["¿Qué haces en grupo?"])
		p.sub:SetText(L["Cada rol trae su propio diseño. Lo puedes retocar después con /enso unlock."])
		local specs = IN:SpecList()
		for _, c in ipairs(IN.roleCards) do
			c.sel = st.role == c.role
			c:Paint()
			c.title:SetText(L[IN.ROLE_NAME[c.role]])
			c.specs:SetText(SpecNames(specs, c.role))
			Paint(c.mini, STAGE, CLEAR)
			DrawBlocks(c.mini, IN.Blocks(c.role), false, 320, 180)
			local desc = c.role == "DPS" and HUI.IS_FOREVER and "DPS_FOREVER" or c.role
			c.desc:SetText(L[IN.ROLE_DESC[desc]])
		end
		Paint(row, { 1, 1, 1, 0.04 }, CLEAR)
		IN.autoSwitch:Paint()
		p.autoTitle:SetText(L["Cambiar solo al cambiar de especialización"])
		if not st.auto then
			p.autoTxt:SetText(L["Siempre el diseño elegido arriba."])
		elseif HUI.IS_FOREVER then
			p.autoTxt:SetText(L["Al cambiar de talentos, el árbol con más puntos decide el diseño, fuera de combate."])
		else
			p.autoTxt:SetText(L["Al cambiar de especialización se pone el diseño que le toca, fuera de combate."])
		end
		-- una etiqueta por rol: «Sagrado · Sanador»
		local n = 0
		for _, role in ipairs({ "DPS", "HEAL" }) do
			local names = SpecNames(specs, role)
			if names ~= "" then
				n = n + 1
				local chip = p.chips[n]
				chip.text:SetText(names .. " · " .. L[IN.ROLE_NAME[role]])
				chip:SetWidth(Width(chip.text) + 20)
				Paint(chip, { 1, 1, 1, 0.07 }, CLEAR)
				chip:Show()
			end
		end
		for i = n + 1, #p.chips do p.chips[i]:Hide() end
	end
end

-- 6 · Ajustes del juego (una casilla por cada uno visible en este juego)
PAGES[6] = function(self, p)
	Heading(p)
	local CW = (BODY_W - 12) / 2
	self.optChecks = {}
	for i, o in ipairs(HUI:VisibleGameOpts()) do
		local c = Btn(p, CW, 78, function(btn) IN:FlipOpt(btn.key) end, true)
		c.key, c.opt = o.key, o
		c:SetPoint("TOPLEFT", ((i - 1) % 2) * (CW + 12), -80 - math.floor((i - 1) / 2) * 90)
		c.text:Hide()
		c.box = CreateFrame("Frame", nil, c)
		c.box:SetSize(22, 22)
		c.box:SetPoint("TOPLEFT", 16, -16)
		Box(c.box, true)
		c.mark = Tex(c.box, "OVERLAY", CHECK)
		c.mark:SetSize(22, 22)
		c.mark:SetPoint("CENTER")
		c.title = Text(c, "body", 15)
		c.title:SetPoint("TOPLEFT", 52, -14)
		c.desc = Wrap(Text(c, "body", 13, DIM), CW - 68)
		c.desc:SetPoint("TOPLEFT", c.title, "BOTTOMLEFT", 0, -3)
		function c:Paint()
			local on, a = IN.state.opts[self.key], IN.pal.accent
			local edge = on and a or { 1, 1, 1, 0.25 }
			Paint(self, { 1, 1, 1, self.hover and 0.06 or 0.03 }, edge)
			Paint(self.box, on and a or CLEAR, edge)
			self.mark:SetShown(on and true or false)
			Color(self.mark, INK)
		end
		self.optChecks[i] = c
	end

	function p.Refresh()
		p.title:SetText(L["Ajustes del juego"])
		p.sub:SetText(L["Opciones de Blizzard que Enso necesita o mejora. Quita las que no quieras tocar."])
		for _, c in ipairs(IN.optChecks) do
			c.title:SetText(L[c.opt.title])
			c.desc:SetText(L[c.opt.desc])
			c:Paint()
		end
	end
end

-- 7 · Listo
PAGES[7] = function(self, p)
	p.ring = Tex(p, "ARTWORK", TEX .. [[Minimal\ring.tga]])
	p.ring:SetSize(200, 200)
	p.ring:SetPoint("LEFT", 10, 0)
	p.check = Tex(p, "OVERLAY", CHECK)
	p.check:SetSize(120, 120)
	p.check:SetPoint("CENTER", p.ring)
	p.check:SetDesaturated(true)
	local col = CreateFrame("Frame", nil, p)
	col:SetSize(BODY_W - 254, 360)
	col:SetPoint("LEFT", p, "LEFT", 254, 0)
	p.title = Text(col, "head", 40)
	p.title:SetPoint("TOPLEFT", 0, 0)
	p.keys, p.vals = {}, {}
	for i = 1, 7 do
		local k = Text(col, "body", 16, DIM)
		k:SetPoint("TOPLEFT", 0, -64 - (i - 1) * 30)
		local v = Text(col, "head", 16)
		v:SetPoint("TOPLEFT", 170, -64 - (i - 1) * 30)
		p.keys[i], p.vals[i] = k, v
	end
	p.note = Wrap(Text(col, "body", 14, DIM), BODY_W - 254)
	p.note:SetPoint("TOPLEFT", 0, -64 - 7 * 30 - 10)
	self.restore = Btn(col, 320, 36, function() IN:Restore() end, true, 14)
	self.restore.Paint = PaintOutline
	self.restore:SetPoint("TOPLEFT", 0, -340)

	function p.Refresh()
		local st = IN.state
		Color(p.ring, IN.pal.accent)
		Color(p.check, WHITE)
		p.title:SetText(L["Todo listo"])
		local lang = st.lang and LangName(st.lang) or (L["Automático"] .. " · " .. LangName(ns.AUTO_LANG))
		local card = IN:Card()
		local cname = card.id == "custom" and card.name or L[card.name]
		local on, total = 0, 0
		for _, c in ipairs(IN.optChecks) do
			total = total + 1
			if st.opts[c.key] then on = on + 1 end
		end
		local design = L[IN.ROLE_NAME[st.role]]
		if st.auto then design = design .. " · " .. L["cambia con la especialización"] end
		local rows = {
			{ L["Idioma"], lang },
			{ L["Estilo"], STYLES[st.look].name },
			{ L["Pantalla"], L["%s · escala %s"]:format(cname, F2(st.gs)) },
			-- sin tocar el control queda el guardado, aunque se salga de su rango
			{ L["Paneles de Enso"], F2(st.es == st.esStart and tonumber(HUI.db.style.uiScale) or st.es) },
			{ L["Barras"], L["%d barras"]:format(ns.BarCensus.Count(st.bars)) .. " · "
				.. (st.barMode == "SAME" and L["Donde las tenía"] or L["Ordenadas por Enso"]) },
			{ L["Diseño"], design },
			{ L["Ajustes del juego"], L["%d de %d aplicados"]:format(on, total) },
		}
		for i, r in ipairs(rows) do
			p.keys[i]:SetText(r[1])
			p.vals[i]:SetText(r[2])
		end
		IN.restore:SetShown(HUI.db.installBackup ~= nil)
		IN.restore.text:SetText(L["RESTAURAR DISEÑO ANTERIOR"])
		IN.restore:Paint()
		p.note:SetText(L["Se recarga la interfaz una vez. Después: /enso abre la configuración y /enso install vuelve a este asistente."])
	end
end

---------------------------------------------------------------------------
-- Ventana
---------------------------------------------------------------------------
local function PaintTab(b)
	local st, a = IN.state.step, IN.pal.accent
	local cur = b.i == st
	Paint(b, cur and Tint(a) or (b.hover and { 1, 1, 1, 0.05 } or CLEAR), CLEAR)
	TColor(b.text, cur and WHITE or (b.i < st and SUB or FAINT))
	Color(b.dot, b.i <= st and a or OFF)
	TColor(b.num, INK)
end

function IN:Build()
	local f = CreateFrame("Frame", "Enso_Installer", UIParent)
	f:SetSize(W, H)
	f:SetPoint("CENTER")
	f:SetFrameStrata("DIALOG")
	f:SetToplevel(true)
	f:EnableMouse(true)
	f:SetClampedToScreen(true)
	f:Hide()
	Box(f, false)
	self.win = f

	-- cabecera: logo, nombre y los 7 pasos (se puede saltar a cualquiera)
	self.logo = HUI:CreateLogo(f, 34)
	self.logo:SetPoint("TOPLEFT", 26, -18)
	self.name = Text(f, "head", 24)
	self.name:SetPoint("LEFT", self.logo, "RIGHT", 14, 0)
	self.name:SetText("Enso")
	self.ver = Text(f, "body", 13, DIM)
	self.ver:SetPoint("LEFT", self.name, "RIGHT", 14, -1)
	local headLine = Line(f)
	headLine:SetHeight(1)
	headLine:SetPoint("TOPLEFT", 0, -HEAD_H)
	headLine:SetPoint("TOPRIGHT", 0, -HEAD_H)
	self.tabs = {}
	for i = #IN.STEPS, 1, -1 do
		local b = Btn(f, 100, 32, function(btn) IN:Go(btn.i) end, true, 13)
		b.i = i
		b.Paint = PaintTab
		if i == #IN.STEPS then
			b:SetPoint("RIGHT", f, "TOPRIGHT", -26, -HEAD_H / 2)
		else
			b:SetPoint("RIGHT", self.tabs[i + 1], "LEFT", -6, 0)
		end
		b.dot = Tex(b, "ARTWORK", TEX .. "port_circle.tga")
		b.dot:SetSize(18, 18)
		b.dot:SetPoint("LEFT", 8, 0)
		b.num = Text(b, "head", 11)
		b.num:SetPoint("CENTER", b.dot)
		b.num:SetText(i)
		b.text:ClearAllPoints()
		b.text:SetPoint("LEFT", b.dot, "RIGHT", 6, 0)
		self.tabs[i] = b
	end

	-- cuerpo: una página por paso
	local body = CreateFrame("Frame", nil, f)
	body:SetPoint("TOPLEFT", PAD_X, -(HEAD_H + PAD_Y))
	body:SetSize(BODY_W, BODY_H)
	self.pages = {}
	for i, build in ipairs(PAGES) do
		local p = CreateFrame("Frame", nil, body)
		p:SetAllPoints(body)
		p:SetSize(BODY_W, BODY_H)
		p:Hide()
		build(self, p)
		self.pages[i] = p
	end

	-- pie: Saltar, ATRÁS y SIGUIENTE
	local footLine = Line(f)
	footLine:SetHeight(1)
	footLine:SetPoint("BOTTOMLEFT", 0, FOOT_H)
	footLine:SetPoint("BOTTOMRIGHT", 0, FOOT_H)
	local skip = CreateFrame("Button", nil, f)
	skip:SetSize(240, 44)
	skip:SetPoint("BOTTOMLEFT", 26, 16)
	skip.text = Text(skip, "body", 14, DIM)
	skip.text:SetPoint("LEFT", 6, 0)
	skip.under = Tex(skip, "ARTWORK")
	skip.under:SetHeight(1)
	skip.under:SetPoint("TOPLEFT", skip.text, "BOTTOMLEFT", 0, -1)
	skip.under:SetPoint("TOPRIGHT", skip.text, "BOTTOMRIGHT", 0, -1)
	skip:SetScript("OnClick", function()
		HUI:Sound("click")
		IN:Skip()
	end)
	skip:SetScript("OnEnter", function(b) TColor(b.text, TXT) Color(b.under, TXT) end)
	skip:SetScript("OnLeave", function(b) TColor(b.text, DIM) Color(b.under, DIM) end)
	Color(skip.under, DIM)
	self.skip = skip
	self.next = Btn(f, 220, 44, function() IN:Next() end, true, 16)
	self.next.Paint = PaintPrimary
	self.next:SetPoint("BOTTOMRIGHT", -26, 16)
	self.back = Btn(f, 140, 44, function() IN:Back() end, true, 16)
	self.back.Paint = PaintOutline
	self.back:SetPoint("RIGHT", self.next, "LEFT", -12, 0)

	self:BuildConfirm()

	-- Esc: Blizzard oculta la ventana (UISpecialFrames); vuelve y pregunta.
	-- (Si se oculta porque se oculta UIParent, ella sigue «mostrada»: nada.)
	if UISpecialFrames then table.insert(UISpecialFrames, "Enso_Installer") end
	f:SetScript("OnHide", function(win)
		if IN.closing or win:IsShown() then return end
		C_Timer.After(0, function()
			if IN.closing then return end
			win:Show()
			IN.confirm:SetShown(not IN.confirm:IsShown())
		end)
	end)
end

-- ¿Saltar el instalador? (al pulsar Esc). En la primera entrada, además, AHORA NO
function IN:BuildConfirm()
	local f = self.win
	local cf = CreateFrame("Frame", nil, f)
	cf:SetAllPoints(f)
	cf:SetFrameLevel(f:GetFrameLevel() + 50)
	cf:EnableMouse(true)
	cf:Hide()
	local shade = Tex(cf, "BACKGROUND")
	shade:SetAllPoints()
	Color(shade, { 0, 0, 0, 0.6 })
	local box = CreateFrame("Frame", nil, cf)
	box:SetSize(680, 190)
	box:SetPoint("CENTER")
	Box(box, false)
	cf.box = box
	cf.title = Text(box, "head", 22)
	cf.title:SetPoint("TOP", 0, -24)
	cf.text = Wrap(Text(box, "body", 14, SUB), 580)
	cf.text:SetJustifyH("CENTER")
	cf.text:SetPoint("TOP", cf.title, "BOTTOM", 0, -10)
	self.confirmYes = Btn(box, 230, 40, function() IN:Skip() end, true, 15)
	self.confirmYes.Paint = PaintPrimary
	self.confirmYes:SetPoint("BOTTOMRIGHT", -24, 20)
	self.confirmNo = Btn(box, 160, 40, function() cf:Hide() end, true, 15)
	self.confirmNo.Paint = PaintOutline
	self.confirmNo:SetPoint("RIGHT", self.confirmYes, "LEFT", -12, 0)
	self.confirmLater = Btn(box, 160, 40, function() IN.onLater() end, true, 15)
	self.confirmLater.Paint = PaintOutline
	self.confirmLater:SetPoint("BOTTOMLEFT", 24, 20)
	self.confirm = cf
end

function IN:PhysicalSize()
	local w, h
	if GetPhysicalScreenSize then w, h = GetPhysicalScreenSize() end
	if not (w and h and w > 0 and h > 0) then w, h = 1920, 1080 end
	return w, h
end

function IN:Card(id)
	id = id or self.state.res
	for _, c in ipairs(self.cards) do
		if c.id == id then return c end
	end
	return self.cards[1]
end

-- Valores de partida: los actuales del jugador; la primera vez (sin estilo
-- elegido), los recomendados
function IN:InitState()
	local db = HUI.db
	local style = db.style or {}
	local first = not style.look
	self.cards = HUI.ResolutionCards(self:PhysicalSize())
	local res = self.cards[1]
	for _, c in ipairs(self.cards) do
		if c.detected then res = c end
	end
	local opts = {}
	for _, o in ipairs(HUI:VisibleGameOpts()) do opts[o.key] = true end
	-- placas: marcadas de serie; con otro addon de placas, no; y si ya eligió, lo suyo
	local by = IN.PlatesBlocker()
	opts.plates = db.plates ~= nil and (db.plates.enabled == true or ns.PlateCore.FirstRun(db, first, by) ~= nil)
	local lang = db.lang
	if lang ~= "es" and lang ~= "en" then lang = nil end
	local role
	if first then role = HUI:CurrentRole() or "DPS"
	else role = HUI.layoutName == HUI.LAYOUT_FOR_ROLE.HEAL and "HEAL" or "DPS" end
	local es = Round2(Clamp(tonumber(style.uiScale) or 1, ES_MIN, ES_MAX))
	local census, plan = IN.Census(), db.barPlan
	local centre = HUI.ZoneFor(res.w, res.h)
	self.state = {
		step = 1,
		lang = lang,
		look = style.look == "ALEGRE" and "ALEGRE" or "MINIMAL",
		res = res.id,
		gs = first and HUI.RecommendedScale(res.h)
			or Round2(Clamp(HUI:GetGameScale(), HUI.GAME_SCALE_MIN, HUI.GAME_SCALE_MAX)),
		es = es,
		esStart = es, -- solo se escribe si se mueve
		zone = centre and (first and centre or db.zone or 1),
		census = census,
		bars = IN.StartBars(census),
		barMode = plan and plan.mode or "ENSO",
		role = role,
		-- como esté; de serie (marcado) solo si nunca se ha elegido
		auto = db.roleAuto == true or (db.roleAuto == nil and not db.installDone),
		opts = opts,
	}
	ns.SetLang(lang)
end

-- Repinta toda la ventana con el estado (idioma y estilo incluidos)
function IN:Refresh()
	if not self.win then return end
	local st = self.state
	local pal = STYLES[st.look] or STYLES.MINIMAL
	self.pal = pal
	if self.skinned ~= st.look then
		self.skinned = st.look
		for _, b in ipairs(boxes) do Skin(b, pal) end
		for _, fs in ipairs(fonts) do SetFont(fs, pal) end
	end
	local a = pal.accent
	Paint(self.win, { pal.win[1], pal.win[2], pal.win[3], 0.98 }, LINE)
	Color(self.logo.acc, a)
	local GM = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
	local v = GM and GM("Enso", "Version")
	v = v and v:match("^(%d+%.%d+)") or v
	self.ver:SetText((v and (v .. " · ") or "") .. L["Instalador"])
	for i, b in ipairs(self.tabs) do
		b.text:SetText(L[IN.STEPS[i]])
		b:SetWidth(40 + Width(b.text))
		b:Paint()
	end
	for i, p in ipairs(self.pages) do
		p:SetShown(i == st.step)
		p.Refresh()
	end
	local first = IN.First()
	self.skip.text:SetText(first and L["Saltar: usar lo recomendado"] or L["Saltar instalador (queda lo de serie)"])
	self.skip:SetWidth(Width(self.skip.text) + 12)
	self.back.text:SetText(L["ATRÁS"])
	self.back:SetShown(st.step >= 2)
	self.back:Paint()
	local last = st.step == #IN.STEPS
	self.next.text:SetText(st.step == 1 and L["EMPEZAR"] or last and (IN.Reading() and L["Leyendo tu interfaz…"]
		or L["RECARGAR LA INTERFAZ"]) or L["SIGUIENTE"])
	self.next:SetAlpha(last and IN.Reading() and 0.5 or 1)
	self.next:SetWidth(math.max(220, Width(self.next.text) + 48))
	self.next:Paint()
	local cf = self.confirm
	Paint(cf.box, { pal.win[1], pal.win[2], pal.win[3], 1 }, LINE)
	cf.title:SetText(L["¿Saltar el instalador?"])
	cf.text:SetText(first and L["Lo recomendado conserva todas las barras que usas y recarga la interfaz. Con AHORA NO todo sigue como estaba y te lo pregunto en la próxima entrada."]
		or L["Todo queda como lo tienes. Puedes volver cuando quieras con /enso install."])
	self.confirmYes.text:SetText(first and L["USAR LO RECOMENDADO"] or L["SALTAR"])
	self.confirmLater.text:SetText(L["AHORA NO"])
	self.confirmLater:SetShown(first)
	self.confirmLater:Paint()
	self.confirmYes:Paint()
	self.confirmNo.text:SetText(L["SEGUIR"])
	self.confirmNo:Paint()
end

---------------------------------------------------------------------------
-- Acciones
---------------------------------------------------------------------------
function IN:Open()
	self:InitState()
	if not self.win then self:Build() end
	-- al llegar el diseño del Modo Edición ya se puede terminar
	ns.Before.OnReady = function() if IN.win:IsShown() then IN:Refresh() end end
	self.closing = nil
	self.confirm:Hide()
	self.win:SetScale(self:FitScale(UIParent:GetWidth(), UIParent:GetHeight()))
	self:Go(1)
	self.win:Show()
end

-- Cerrar sin terminar: el idioma vuelve al guardado
function IN:Close()
	if not self.win then return end
	self.closing = true
	self.win:Hide()
	ns.SetLang(HUI.db and HUI.db.lang)
end

function IN:Go(step)
	self.state.step = Clamp(math.floor(step), 1, #IN.STEPS)
	self:Refresh()
end

function IN:Next()
	if self.state.step >= #IN.STEPS then
		IN.onFinish(self.state)
	else
		self:Go(self.state.step + 1)
	end
end

function IN:Back() self:Go(self.state.step - 1) end

function IN:Skip()
	self.confirm:Hide()
	if IN.onSkip() == false then return end
	self:Close()
end

function IN:PickLang(key)
	self.state.lang = (key == "es" or key == "en") and key or nil
	ns.SetLang(self.state.lang)
	self:Refresh()
end

function IN:PickLook(look)
	self.state.look = STYLES[look] and look or "MINIMAL"
	self:Refresh()
end

-- Otra pantalla: la escala vuelve a la recomendada para ella
function IN:PickRes(id)
	local card = self:Card(id)
	self.state.res = card.id
	self.state.gs = HUI.RecommendedScale(card.h)
	self.state.zone = HUI.ZoneFor(card.w, card.h)
	self:Refresh()
end

-- Cerca de una de las tres propuestas, se queda en ella
function IN:SetZone(v)
	local card = self:Card()
	local centre, least = HUI.ZoneFor(card.w, card.h)
	if not centre then return end
	v = Clamp(v, least, 1)
	for _, x in ipairs({ centre, (1 + centre) / 2, 1 }) do if math.abs(v - x) < 0.006 then v = x end end
	self.state.zone = v
	self:Refresh()
end

function IN:FlipBar(n)
	if n == 1 then return end -- la barra 1 siempre está
	self.state.bars[n] = not self.state.bars[n] or nil
	self.state.barsTouched = true
	self:Refresh()
end
function IN:MoreBars()
	self.state.bars, self.state.barsTouched = ns.BarCensus.Add(self.state.bars), true
	self:Refresh()
end
function IN:LessBars()
	self.state.bars, self.state.barsTouched = ns.BarCensus.Remove(self.state.bars), true
	self:Refresh()
end

-- ¿Se sabe dónde estaba alguna barra?
function IN:CanKeepPlace()
	local c = self.state.census
	for n = 1, 8 do if not c.other and c.bars[n].rect then return true end end
	return false
end
function IN:PickBarMode(mode)
	self.state.barMode = mode == "SAME" and self:CanKeepPlace() and "SAME" or "ENSO"
	self.state.barsTouched = true
	self:Refresh()
end

function IN:SetGs(v)
	self.state.gs = Round2(Clamp(v, HUI.GAME_SCALE_MIN, HUI.GAME_SCALE_MAX))
	self:Refresh()
end

function IN:SetEs(v)
	self.state.es = Round2(Clamp(v, ES_MIN, ES_MAX))
	self:Refresh()
end

function IN:PickRole(role)
	self.state.role = role == "HEAL" and "HEAL" or "DPS"
	self:Refresh()
end

function IN:ToggleAuto()
	self.state.auto = not self.state.auto
	self:Refresh()
end

function IN:FlipOpt(key)
	self.state.opts[key] = not self.state.opts[key]
	self:Refresh()
end

---------------------------------------------------------------------------
-- Aplicar, saltar, primera entrada y restaurar
---------------------------------------------------------------------------
-- Ahora, o al salir de combate
local function OutOfCombat(fn)
	if not InCombatLockdown() then return fn() end
	local f = CreateFrame("Frame")
	f:RegisterEvent("PLAYER_REGEN_ENABLED")
	f:SetScript("OnEvent", function(self)
		self:UnregisterEvent("PLAYER_REGEN_ENABLED")
		OutOfCombat(fn)
	end)
end

-- Otro addon de placas activo (su nombre) o nil
function IN.PlatesBlocker()
	local PL = HUI.modules.Plates
	return PL and PL:Blocker()
end

-- Primera entrada: aún no hay nada de Enso puesto
function IN.First() return HUI.db.style.look == nil end

-- ¿Falta que llegue algo de la copia de la interfaz? (Before.lua)
function IN.Reading() return IN.First() and not ns.Before.Ready() end

local function NotYet()
	local why = InCombatLockdown() and L["No disponible en combate."] or IN.Reading() and L["Leyendo tu interfaz…"]
	if why then HUI:Print(why) end
	return why and true or false
end

-- Las barras de la persona. Con Enso ya puesto las de Blizzard no se ven: de
-- dónde estaban vale lo que se leyó la primera vez (EnsoCharDB.census)
function IN.Census()
	local c, old = ns.BarCensus.Read(), HUI.char and HUI.char.census
	if IN.First() or not old then return c end
	for n = 1, 8 do
		local b, o = c.bars[n], old.bars[n]
		b.icons, b.rows, b.orient, b.rect = o.icons, o.rows, o.orient, o.rect
	end
	c.cdm = old.cdm or c.cdm
	return c
end

-- Marcadas al abrir: las del plan; sin plan, las que ya se ven en Enso o, la
-- primera vez, las que usa la persona
function IN.StartBars(census)
	local BC, plan, ab = ns.BarCensus, HUI.db.barPlan, HUI.modules.ActionBars
	if plan then return BC.Copy(plan.on) end
	if IN.First() or not (ab and ab.FreeCfg) then return BC.Default(census) end
	local on = {}
	for n = 2, 8 do
		local c, b = ab:FreeCfg("bar" .. n), census.bars[n]
		if b.on and c.shown ~= false and (b.spells > 0 or not c.hideEmpty) then on[n] = true end
	end
	return BC.Copy(on)
end

-- Enciende en Blizzard las barras marcadas. Devuelve false si no se pudo.
function IN.TurnOnBars(plan)
	if not GetActionBarToggles then return false end
	local want = { GetActionBarToggles() } -- barras 2 a 8 y lo que el juego añada
	for n = 2, 8 do if plan.toggles[n] then want[n - 1] = true end end
	for i = 1, 7 do if want[i] == nil then want[i] = false end end
	return ns.Before.SetToggles(want) and true or false
end

-- RECARGAR LA INTERFAZ: guarda lo elegido; los diseños y los ajustes del
-- juego se aplican tras recargar (db.installPending)
function IN.onFinish(state)
	if NotYet() then return false end
	local db, first = HUI.db, IN.First()
	-- quien ya usaba Enso (con o sin instalador, o con paneles colocados):
	-- copia antes de tocar nada
	local function Placed(p) return p and p.positions and next(p.positions) ~= nil end
	if db.installDone or db.style.look or (db.layouts and (Placed(db.layouts.A) or Placed(db.layouts.B))) then
		HUI:InstallBackup(state.look)
	end
	-- primero el estilo: lo demás va al perfil del estilo nuevo
	HUI:SetLook(state.look, true)
	db.lang = state.lang
	if state.es ~= state.esStart then db.style.uiScale = state.es end
	HUI:SetGameScale(state.gs)
	db.roleAuto = state.auto
	local opts = {}
	for k, v in pairs(state.opts) do opts[k] = v end
	-- quien ya usaba Enso y no tocó este paso conserva sus barras como las tiene
	local plan = (first or state.barsTouched) and ns.BarCensus.Plan(state.census, state.bars, state.barMode)
	if plan then db.barPlan = plan end
	db.zone = state.zone and state.zone < 0.995 and state.zone or nil
	if first then HUI.char.census = state.census end
	HUI.char.barsSeen = true
	db.installPending = { role = state.role, opts = opts, plan = plan and true or nil, fresh = first or nil,
		cdm = first and state.census.cdm or nil }
	-- las placas arrancan al recargar: se deciden ya
	if db.plates and opts.plates ~= nil then
		db.plates.enabled = opts.plates
		if opts.plates or not IN.PlatesBlocker() then db.plates.asked = true end
	end
	db.installDone = IN.VERSION
	if first and ns.News then ns.News.MarkSeen() end -- recién llegado: nada es novedad
	IN:Close()
	-- lo último: tocar las barras de Blizzard las contamina hasta recargar
	if plan then IN.TurnOnBars(plan) end
	HUI:Reload()
end

-- Saltar: con un estilo ya elegido no toca nada; la primera vez, lo recomendado
-- con todas las barras en uso y sin tocar los ajustes del juego
function IN.onSkip()
	if HUI.db.style.look then return end
	if NotYet() then return false end
	local lang = IN.state.lang
	IN:InitState()
	local st = IN.state
	st.lang = lang
	st.opts = { plates = st.opts.plates }
	return IN.onFinish(st)
end

-- AHORA NO: todo sigue como estaba y vuelve a salir en la próxima entrada
function IN.onLater()
	IN:Close()
	HUI:WaitingNotice()
end

-- Tras recargar, con los módulos ya creados (una sola vez). Lo pendiente solo
-- se borra con los diseños ya puestos: si fallan, se reintenta al entrar.
function IN:ApplyPending()
	local db = HUI.db
	local p = db.installPending
	if not p then return end
	-- la plantilla del rol manda sobre la distribución de serie de ZEN
	if HUI.isMinimal then db.minimalArranged, db.minimalPetSpot = 3, 1 end
	db.ipBottomV1 = true -- (y sobre la de una sola vez de Arrange.lua)
	local result = { applied = {}, notes = {} }
	if p.opts then
		local ok, res = pcall(HUI.ApplyGameOpts, HUI, p.opts)
		if ok then
			result = res
			p.opts = nil -- ya aplicados: un reintento no los repite
		else
			HUI:ReportError(res)
			result.notes[1] = L["No se pudieron aplicar los ajustes del juego."]
		end
	end
	local ok, err = pcall(function()
		-- las barras, con su tamaño, antes de colocar nada
		local ab, cd = HUI.modules.ActionBars, HUI.modules.Cooldowns
		if p.plan and db.barPlan and ab and ab.ApplyPlan then ab:ApplyPlan(db.barPlan) end
		if p.cdm and cd and cd.ApplyCensus then cd:ApplyCensus(p.cdm) end
		HUI:ApplyRoleTemplates(p.role)
		-- recién instalado: aunque tenga un diseño propio, Enso trabaja en el suyo
		if p.fresh and HUI.EditModeSyncOn and HUI:EditModeSyncOn() then HUI:SyncEditModeLayout(true) end
	end)
	if ok then
		if HUI.CheckBars then
			local okB, errB = pcall(HUI.CheckBars, HUI, result.notes)
			if not okB then HUI:ReportError(errB) end
		end
		db.installPending = nil
		-- con el automático, manda ya la especialización actual
		local chosen = HUI.layoutName
		HUI:CheckRoleLayout()
		if HUI.layoutName ~= chosen and HUI.EditModeSyncOn and HUI:EditModeSyncOn() then HUI:SyncEditModeLayout() end
		HUI:Print(L["Instalador terminado. Diseño activo: %s. Ajustes del juego aplicados: %d."]:format(
			L[IN.ROLE_NAME[HUI.layoutName == HUI.LAYOUT_FOR_ROLE.HEAL and "HEAL" or "DPS"]], #result.applied))
	else
		HUI:ReportError(err)
		HUI:Print(L["No se pudieron colocar los diseños: se volverá a intentar la próxima vez que entres."])
	end
	for _, note in ipairs(result.notes) do HUI:Print(note) end
	if db.installBackup then
		HUI:Print(L["Tu diseño anterior está guardado: RESTAURAR DISEÑO ANTERIOR, en la configuración."])
	end
end

local function DoRestore()
	if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
	if not HUI:InstallRestore() then return end
	HUI.db.installPending = nil
	ReloadUI()
end

-- Pregunta antes: pisa los diseños de ahora con los de la copia
function IN:Restore()
	if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
	local b = HUI.db.installBackup
	if not b then return end
	Popup("ENSO_RESTORE", {
		text = L["|cff3fd0e0Enso|r\n\n¿Restaurar el diseño guardado el %s? Se pierden los cambios de diseño hechos desde entonces y se recarga la interfaz."],
		button1 = L["RESTAURAR"], button2 = L["CANCELAR"],
		OnAccept = DoRestore,
	}, date("%d/%m %H:%M", b.at))
end

function IN:Enable()
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	ev:SetScript("OnEvent", function(self)
		self:UnregisterEvent("PLAYER_ENTERING_WORLD")
		if HUI.db.installPending then
			C_Timer.After(3, function() OutOfCombat(function() IN:ApplyPending() end) end)
		elseif not HUI.db.style.look and not HUI.db.off then
			-- primera entrada
			C_Timer.After(2.5, function()
				OutOfCombat(function()
					if not HUI.db.style.look and not HUI.db.off and not (IN.win and IN.win:IsShown()) then IN:Open() end
				end)
			end)
		end
	end)
end

HUI:RegisterCommand("install", L["abrir el instalador"], function() IN:Open() end)
