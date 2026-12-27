-- Enso · Instalador: ventana propia de 6 pasos (bienvenida e idioma, estilo,
-- pantalla y escala, rol, ajustes del juego, listo).
--
-- Solo guarda lo elegido en IN.state; nada se aplica hasta el botón final,
-- que llama a IN.onFinish(state). Lo único que cambia en vivo es esta
-- ventana: el idioma (ns.SetLang, que se deshace al cerrar sin terminar) y
-- su aspecto (acento, esquinas y letra de ZEN o POP), nunca el resto de la
-- interfaz. Las miniaturas son texturas planas (sin brillos ni pulsos).
--
-- IN.state = { step, lang (nil = automático, "es", "en"), look ("MINIMAL" /
-- "ALEGRE"), res (id de tarjeta), gs (escala del juego), es (tamaño de los
-- paneles, db.style.uiScale), role ("DPS" / "HEAL"), auto (cambio por
-- especialización), opts (clave de HUI.GAME_OPTS = true / false) }

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local M = HUI.media

local IN = HUI:NewModule("Installer")
IN.VERSION = 1 -- se guarda en db.installDone al terminar (o saltar)

local W, H = 1040, 708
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

IN.STEPS = { "Bienvenida", "Estilo", "Pantalla", "Rol", "Ajustes", "Listo" }

-- (los mismos textos que el selector de estilo de la configuración)
IN.LOOK_DESC = {
	MINIMAL = "Moderno y limpio: sin cajas en el HUD, texto blanco con borde negro, barras finas y un círculo central entre tu marco y el del objetivo que muestra lo que lanzas.",
	ALEGRE = "Colores vivos: barras en cápsula con brillo, retratos redondos con anillo de clase, esquinas suaves y letra Nunito.",
}

IN.RES_NOTES = {
	["1080"] = "Cada píxel de la interfaz es un píxel de tu pantalla: bordes y letras nítidos. Es la base del diseño.",
	["1440"] = "Más espacio: los paneles quedan más pequeños y separados. Por debajo de 0,64 Enso ajusta la escala por ti, Blizzard no deja bajar tanto.",
	["4k"] = "Se ve del mismo tamaño que en 1080p, pero cada línea usa dos píxeles: el mismo diseño, el doble de fino. Si quieres más espacio, baja a 0,53.",
	uw = "Los paneles de combate se juntan al centro para no girar la cabeza; chat, medidor y misiones van a los lados.",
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

-- Bloques de un diseño; en ultrapanorámica (21:9) lo del centro se junta
-- hacia el centro y lo de los bordes se queda pegado a ellos
function IN.Blocks(role, uw)
	local src = {}
	for _, b in ipairs(IN.BLOCKS.all) do src[#src + 1] = b end
	for _, b in ipairs(IN.BLOCKS[role] or IN.BLOCKS.DPS) do src[#src + 1] = b end
	if role ~= "HEAL" and HUI.IS_FOREVER then src[#src + 1] = IN.BLOCKS.THREAT[1] end
	local out = {}
	for i, b in ipairs(src) do
		local l, w = b[1], b[3]
		if uw and w < 100 then
			local k, c = 16 / 21, b[1] + b[3] / 2
			w = b[3] * k
			if c < 15 then l = b[1] * k
			elseif c > 85 then l = 100 - (100 - b[1] - b[3]) * k - w
			else l = 50 + (c - 50) * k - w / 2 end
		end
		out[i] = { l = l, t = b[2], w = w, h = b[4], name = b[5], round = b.round, hi = b.hi, dash = b.dash }
	end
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
		local fill = d.hi and Tint(a) or { 1, 1, 1, 0.06 }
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
		p.text:SetText(L["En seis pasos dejamos tu interfaz lista: idioma, estilo, pantalla, rol y ajustes del juego. Nada se aplica hasta el final y puedes volver a abrir esto cuando quieras con /enso install."])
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
	for i = 1, 5 do
		local c = Btn(p, 100, 66, function(btn) IN:PickRes(btn.card.id) end, true)
		c.Paint = PaintChoice
		c.text:Hide()
		c.name = Text(c, "head", 20)
		c.name:SetPoint("TOPLEFT", 14, -12)
		c.tag = Text(c, "body", 13, DIM)
		c.tag:SetPoint("TOPLEFT", c.name, "BOTTOMLEFT", 0, -4)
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
		-- vista: 16:9 (o la forma de tu pantalla); 21:9 en ultrapanorámica
		local uw = card.w / card.h > 2
		local vh = uw and 206 or math.min(300, math.floor(480 * card.h / card.w + 0.5))
		view:SetHeight(vh)
		Paint(view, STAGE, LINE)
		DrawBlocks(view, IN.Blocks(st.role, uw), true, 480, vh)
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

-- 4 · Rol
PAGES[4] = function(self, p)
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
			DrawBlocks(c.mini, IN.Blocks(c.role, false), false, 320, 180)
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

-- 5 · Ajustes del juego (una casilla por cada uno visible en este juego)
PAGES[5] = function(self, p)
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

-- 6 · Listo
PAGES[6] = function(self, p)
	p.ring = Tex(p, "ARTWORK", TEX .. [[Minimal\ring.tga]])
	p.ring:SetSize(200, 200)
	p.ring:SetPoint("LEFT", 10, 0)
	p.check = Tex(p, "OVERLAY", CHECK)
	p.check:SetSize(120, 120)
	p.check:SetPoint("CENTER", p.ring)
	p.check:SetDesaturated(true)
	local col = CreateFrame("Frame", nil, p)
	col:SetSize(BODY_W - 254, 330)
	col:SetPoint("LEFT", p, "LEFT", 254, 0)
	p.title = Text(col, "head", 40)
	p.title:SetPoint("TOPLEFT", 0, 0)
	p.keys, p.vals = {}, {}
	for i = 1, 6 do
		local k = Text(col, "body", 16, DIM)
		k:SetPoint("TOPLEFT", 0, -64 - (i - 1) * 30)
		local v = Text(col, "head", 16)
		v:SetPoint("TOPLEFT", 170, -64 - (i - 1) * 30)
		p.keys[i], p.vals[i] = k, v
	end
	p.note = Wrap(Text(col, "body", 14, DIM), BODY_W - 254)
	p.note:SetPoint("TOPLEFT", 0, -64 - 6 * 30 - 10)
	self.restore = Btn(col, 320, 36, function() IN:Restore() end, true, 14)
	self.restore.Paint = PaintOutline
	self.restore:SetPoint("TOPLEFT", 0, -310)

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

	-- cabecera: logo, nombre y los 6 pasos (se puede saltar a cualquiera)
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

-- ¿Saltar el instalador? (al pulsar Esc)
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
	box:SetSize(460, 180)
	box:SetPoint("CENTER")
	Box(box, false)
	cf.box = box
	cf.title = Text(box, "head", 22)
	cf.title:SetPoint("TOP", 0, -24)
	cf.text = Wrap(Text(box, "body", 14, SUB), 400)
	cf.text:SetJustifyH("CENTER")
	cf.text:SetPoint("TOP", cf.title, "BOTTOM", 0, -10)
	self.confirmYes = Btn(box, 160, 40, function() IN:Skip() end, true, 15)
	self.confirmYes.Paint = PaintPrimary
	self.confirmYes:SetPoint("BOTTOMRIGHT", -24, 20)
	self.confirmNo = Btn(box, 160, 40, function() cf:Hide() end, true, 15)
	self.confirmNo.Paint = PaintOutline
	self.confirmNo:SetPoint("RIGHT", self.confirmYes, "LEFT", -12, 0)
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
	self.state = {
		step = 1,
		lang = lang,
		look = style.look == "ALEGRE" and "ALEGRE" or "MINIMAL",
		res = res.id,
		gs = first and HUI.RecommendedScale(res.h)
			or Round2(Clamp(HUI:GetGameScale(), HUI.GAME_SCALE_MIN, HUI.GAME_SCALE_MAX)),
		es = es,
		esStart = es, -- solo se escribe si se mueve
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
	self.skip.text:SetText(L["Saltar instalador (queda lo de serie)"])
	self.skip:SetWidth(Width(self.skip.text) + 12)
	self.back.text:SetText(L["ATRÁS"])
	self.back:SetShown(st.step >= 2)
	self.back:Paint()
	self.next.text:SetText(st.step == 1 and L["EMPEZAR"] or st.step == #IN.STEPS and L["RECARGAR LA INTERFAZ"]
		or L["SIGUIENTE"])
	self.next:SetWidth(math.max(220, Width(self.next.text) + 48))
	self.next:Paint()
	local cf = self.confirm
	Paint(cf.box, { pal.win[1], pal.win[2], pal.win[3], 1 }, LINE)
	cf.title:SetText(L["¿Saltar el instalador?"])
	cf.text:SetText(L["Todo queda como viene de serie. Puedes volver cuando quieras con /enso install."])
	self.confirmYes.text:SetText(L["SALTAR"])
	self.confirmYes:Paint()
	self.confirmNo.text:SetText(L["SEGUIR"])
	self.confirmNo:Paint()
end

---------------------------------------------------------------------------
-- Acciones
---------------------------------------------------------------------------
function IN:Open()
	if not self.win then self:Build() end
	self:InitState()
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
	IN.onSkip()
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

-- RECARGAR LA INTERFAZ: guarda lo elegido; los diseños y los ajustes del
-- juego se aplican tras recargar (db.installPending)
function IN.onFinish(state)
	if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
	local db = HUI.db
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
	db.installPending = { role = state.role, opts = opts }
	-- las placas arrancan al recargar: se deciden ya
	if db.plates and opts.plates ~= nil then
		db.plates.enabled = opts.plates
		if opts.plates or not IN.PlatesBlocker() then db.plates.asked = true end
	end
	db.installDone = IN.VERSION
	IN:Close()
	ReloadUI()
end

-- Saltar: sin estilo elegido queda ZEN y no vuelve a salir
function IN.onSkip()
	local db = HUI.db
	if db.style.look then return end
	local seen = HUI:LookKey(HUI.look) -- el que ya se ve
	HUI:SetLook("MINIMAL", true)
	db.installDone = IN.VERSION
	if db.plates and ns.PlateCore.FirstRun(db, true, IN.PlatesBlocker()) == "ON" then HUI.modules.Plates:TurnOn() end
	if seen ~= "MINIMAL" then return ReloadUI() end
	-- ZEN esperó al instalador para colocar su distribución de serie (Arrange.lua);
	-- en combate queda para la próxima entrada
	if HUI.isMinimal and db.minimalArranged ~= 3 and HUI.Arrange and not InCombatLockdown() then
		db.minimalArranged, db.minimalPetSpot = 3, 1
		HUI:Arrange("MINIMAL")
	end
end

-- Tras recargar, con los módulos ya creados (una sola vez). Lo pendiente solo
-- se borra con los diseños ya puestos: si fallan, se reintenta al entrar.
function IN:ApplyPending()
	local db = HUI.db
	local p = db.installPending
	if not p then return end
	-- la plantilla del rol manda sobre la distribución de serie de ZEN
	if HUI.isMinimal then db.minimalArranged, db.minimalPetSpot = 3, 1 end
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
	local ok, err = pcall(HUI.ApplyRoleTemplates, HUI, p.role)
	if ok then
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
	StaticPopupDialogs.ENSO_RESTORE = {
		text = L["|cff3fd0e0Enso|r\n\n¿Restaurar el diseño guardado el %s? Se pierden los cambios de diseño hechos desde entonces y se recarga la interfaz."],
		button1 = L["RESTAURAR"], button2 = L["CANCELAR"],
		OnAccept = DoRestore,
		-- por encima de la ventana del instalador (el recuadro es compartido:
		-- al cerrar vuelve a su capa)
		OnShow = function(popup)
			popup.ensoStrata = popup:GetFrameStrata()
			popup:SetFrameStrata("FULLSCREEN_DIALOG")
		end,
		OnHide = function(popup)
			if popup.ensoStrata then popup:SetFrameStrata(popup.ensoStrata) end
		end,
		timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
	}
	StaticPopup_Show("ENSO_RESTORE", date("%d/%m %H:%M", b.at))
end

function IN:Enable()
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	ev:SetScript("OnEvent", function(self)
		self:UnregisterEvent("PLAYER_ENTERING_WORLD")
		if HUI.db.installPending then
			C_Timer.After(3, function() OutOfCombat(function() IN:ApplyPending() end) end)
		elseif not HUI.db.style.look then
			-- primera entrada
			C_Timer.After(2.5, function()
				OutOfCombat(function()
					if not HUI.db.style.look and not (IN.win and IN.win:IsShown()) then IN:Open() end
				end)
			end)
		end
	end)
end

HUI:RegisterCommand("install", L["abrir el instalador"], function() IN:Open() end)
