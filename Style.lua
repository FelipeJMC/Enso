-- Enso · Estilo: temas, color de acento, fuentes y escalas
--
-- Se aplica al cargar el addon (ADDON_LOADED), ANTES de construir los paneles.
-- Los colores se modifican "en el sitio" (mismas tablas) porque los módulos
-- guardan referencias a HUI.colors.*; sustituir las tablas rompería eso.
--
-- db.style = { theme, accent, font, fontScale, uiScale, health }

local _, ns = ...
local HUI = ns.HUI
local L = ns.L

local FONT_PATH = [[Interface\AddOns\Enso\Media\Fonts\]]

-- Fuente FIJA: Chakra Petch (OFL). La interfaz está diseñada con sus medidas;
-- otras fuentes descuadraban los espacios. El tamaño de los textos sigue a la
-- escala de cada panel (Enso, UF, etc.), así que crecen con la UI.
-- 2026-12-08: vuelve a poder elegirse entre fuentes de licencia abierta (OFL,
-- cada una con su licencia en Media/Fonts). fit compensa la altura de las
-- mayúsculas frente a Chakra Petch (todas son igual o más estrechas, así que
-- caben en los mismos huecos). Se aplica al recargar.
HUI.FONTS = {
	{ key = "CHAKRA", fit = 1, name = "Chakra Petch",
		regular = FONT_PATH .. "ChakraPetch-Medium.ttf", bold = FONT_PATH .. "ChakraPetch-SemiBold.ttf" },
	{ key = "RAJDHANI", fit = 1.08, name = "Rajdhani",
		regular = FONT_PATH .. "Rajdhani-SemiBold.ttf", bold = FONT_PATH .. "Rajdhani-Bold.ttf" },
	{ key = "FIRA", fit = 1.0, name = "Fira Sans Condensed",
		regular = FONT_PATH .. "FiraSansCondensed-Medium.ttf", bold = FONT_PATH .. "FiraSansCondensed-SemiBold.ttf" },
	{ key = "ARCHIVO", fit = 1.0, name = "Archivo Narrow",
		regular = FONT_PATH .. "ArchivoNarrow-Bold.ttf", bold = FONT_PATH .. "ArchivoNarrow-Bold.ttf" },
	{ key = "OPENSANS", fit = 0.98, name = "Open Sans Condensed",
		regular = FONT_PATH .. "OpenSans-CondensedRegular.ttf", bold = FONT_PATH .. "OpenSans-CondensedBold.ttf" },
	{ key = "FIRAMONO", fit = 0.94, name = "Fira Mono",
		regular = FONT_PATH .. "FiraMono-Medium.ttf", bold = FONT_PATH .. "FiraMono-Medium.ttf" },
	-- Descargadas de Google Fonts (google/fonts, OFL). Oswald: grosores fijos
	-- 500 / 600 sacados de su fuente variable (el juego no elige grosor) y caja un 13 % más
	-- alta para que quepan las tildes (tools/ajusta_tildes.py).
	{ key = "OSWALD", fit = 0.994, name = "Oswald",
		regular = FONT_PATH .. "Oswald-Medium.ttf", bold = FONT_PATH .. "Oswald-SemiBold.ttf" },
	{ key = "BARLOW", fit = 1.02, name = "Barlow Condensed",
		regular = FONT_PATH .. "BarlowCondensed-Medium.ttf", bold = FONT_PATH .. "BarlowCondensed-SemiBold.ttf" },
	{ key = "SAIRA", fit = 1.02, name = "Saira Condensed",
		regular = FONT_PATH .. "SairaCondensed-Medium.ttf", bold = FONT_PATH .. "SairaCondensed-SemiBold.ttf" },
	{ key = "SHARETECH", fit = 1.0, name = "Share Tech Mono",
		regular = FONT_PATH .. "ShareTechMono-Regular.ttf", bold = FONT_PATH .. "ShareTechMono-Regular.ttf" },
	-- 2026-12-09: letra redondeada del estilo ALEGRE (Google Fonts, OFL;
	-- grosores fijos 700 / 800 sacados de la variable). Es ancha: fit < 1.
	{ key = "NUNITO", fit = 0.92, name = "Nunito",
		regular = FONT_PATH .. "Nunito-Bold.ttf", bold = FONT_PATH .. "Nunito-ExtraBold.ttf" },
}
function HUI:FontByKey(key)
	for _, f in ipairs(self.FONTS) do if f.key == key then return f end end
	return self.FONTS[1]
end

-- Temas: valores de HUI.colors
--   ink    = color de contraste para brillos/resaltados
--   screen = "pantalla" oscura tras el texto que pinta Blizzard (chat)
-- Solo temas oscuros: los claros (WHITE, PAPER) se quitaron el 2026-11-23.
-- Desde el 2026-11-29 Enso tiene UN solo aspecto: TACTICAL con el
-- acabado TÁCTIL (las demás formas y acabados se retiraron). La paleta
-- (DARK, GRAPHITE, CARBON, GUNMETAL) y el acento siguen siendo elegibles.
local SCREEN = { 0.075, 0.075, 0.070, 0.94 }
HUI.THEMES = {
	{ key = "DARK", name = "DARK", colors = {
		bg = { 0.090, 0.090, 0.085, 0.92 }, bgHi = { 0.140, 0.140, 0.130, 1 }, border = { 0.230, 0.230, 0.215, 1 },
		text = { 0.933, 0.933, 0.925, 1 }, dim = { 0.540, 0.540, 0.530, 1 }, ledOff = { 0.30, 0.30, 0.28, 1 },
		ink = { 1, 1, 1, 1 }, screen = SCREEN } },
	{ key = "GRAPHITE", name = "GRAPHITE", colors = {
		bg = { 0.165, 0.165, 0.155, 0.94 }, bgHi = { 0.225, 0.225, 0.210, 1 }, border = { 0.330, 0.330, 0.310, 1 },
		text = { 0.950, 0.950, 0.940, 1 }, dim = { 0.620, 0.620, 0.600, 1 }, ledOff = { 0.38, 0.38, 0.36, 1 },
		ink = { 1, 1, 1, 1 }, screen = SCREEN } },
	-- CARBON: negro casi puro, bordes muy tenues: lo mínimo, el acento resalta
	{ key = "CARBON", name = "CARBON", colors = {
		bg = { 0.022, 0.022, 0.022, 0.95 }, bgHi = { 0.072, 0.072, 0.072, 1 }, border = { 0.145, 0.145, 0.145, 1 },
		text = { 0.960, 0.960, 0.955, 1 }, dim = { 0.500, 0.500, 0.495, 1 }, ledOff = { 0.22, 0.22, 0.22, 1 },
		ink = { 1, 1, 1, 1 }, screen = SCREEN } },
	-- MONO: grises neutros, sin tinte (propuesta A del HUD monocromo: el
	-- color lo pone el marco naranja)
	{ key = "MONO", name = "MONO", colors = {
		bg = { 0.102, 0.102, 0.102, 0.95 }, bgHi = { 0.149, 0.149, 0.149, 1 }, border = { 0.047, 0.047, 0.047, 1 },
		text = { 0.929, 0.929, 0.929, 1 }, dim = { 0.549, 0.549, 0.549, 1 }, ledOff = { 0.30, 0.30, 0.30, 1 },
		ink = { 1, 1, 1, 1 }, screen = SCREEN } },
	-- GUNMETAL: grafito frío azulado (metal de arma, carcasa militar)
	{ key = "GUNMETAL", name = "GUNMETAL", colors = {
		bg = { 0.105, 0.120, 0.135, 0.94 }, bgHi = { 0.158, 0.176, 0.195, 1 }, border = { 0.255, 0.280, 0.305, 1 },
		text = { 0.920, 0.940, 0.955, 1 }, dim = { 0.555, 0.595, 0.635, 1 }, ledOff = { 0.29, 0.32, 0.35, 1 },
		ink = { 1, 1, 1, 1 }, screen = SCREEN } },
	-- ALEGRE (2026-12-09): índigo oscuro, la base del estilo ALEGRE
	{ key = "INDIGO", name = "INDIGO", colors = {
		bg = { 0.106, 0.110, 0.153, 0.94 }, bgHi = { 0.150, 0.157, 0.220, 1 }, border = { 0.220, 0.227, 0.310, 1 },
		text = { 0.975, 0.970, 1.000, 1 }, dim = { 0.660, 0.645, 0.760, 1 }, ledOff = { 0.30, 0.30, 0.40, 1 },
		ink = { 1, 1, 1, 1 }, screen = { 0.070, 0.072, 0.100, 0.94 } } },
	-- ESTELAR (2026-12-10): azul marino profundo con el BORDE cian (todos los
	-- contornos, carriles y aros del retrato salen de border)
	{ key = "NAVY", name = "NAVY", colors = {
		bg = { 0.024, 0.055, 0.102, 0.92 }, bgHi = { 0.043, 0.090, 0.155, 1 }, border = { 0.235, 0.784, 1.000, 1 },
		text = { 0.910, 0.965, 1.000, 1 }, dim = { 0.560, 0.700, 0.800, 1 }, ledOff = { 0.16, 0.30, 0.42, 1 },
		ink = { 1, 1, 1, 1 }, screen = { 0.020, 0.040, 0.075, 0.94 } } },
	-- MINIMAL (2026-12-19): pizarra casi negra para las ventanas; los paneles
	-- del HUD van sin fondo (texto blanco con borde negro, barras finas)
	{ key = "SLATE", name = "SLATE", colors = {
		bg = { 0.050, 0.055, 0.065, 0.88 }, bgHi = { 0.090, 0.098, 0.112, 0.92 }, border = { 0, 0, 0, 1 },
		text = { 1, 1, 1, 1 }, dim = { 0.760, 0.780, 0.820, 1 }, ledOff = { 0.32, 0.34, 0.38, 1 },
		ink = { 1, 1, 1, 1 }, screen = { 0, 0, 0, 0 } } },
}

-- Colores de acento (los "puntos" de color del video)
HUI.ACCENTS = {
	{ key = "RED",    color = { 1.00, 0.165, 0.102, 1 } },
	{ key = "ORANGE", color = { 1.00, 0.500, 0.100, 1 } },
	{ key = "YELLOW", color = { 1.00, 0.820, 0.100, 1 } },
	{ key = "GREEN",  color = { 0.24, 0.860, 0.350, 1 } },
	{ key = "BLUE",   color = { 0.25, 0.550, 1.000, 1 } },
	{ key = "PURPLE", color = { 0.66, 0.360, 1.000, 1 } },
	-- COBRE: el naranja apagado del acabado TÁCTIL
	{ key = "COPPER", color = { 0.85, 0.420, 0.200, 1 } },
	-- VIOLETA: el acento del estilo ALEGRE
	{ key = "VIOLET", color = { 0.56, 0.46, 1.000, 1 } },
	-- ÁMBAR: títulos y selección del estilo ESTELAR
	{ key = "AMBER", color = { 0.94, 0.65, 0.23, 1 } },
	-- CIAN: el acento del estilo MINIMAL
	{ key = "CYAN", color = { 0.50, 0.82, 1.00, 1 } },
}

-- Colores del MARCO (adornos de los temas de forma). ACCENT = color de acento.
HUI.FRAME_COLORS = {
	WHITE  = { 0.93, 0.93, 0.92, 1 }, GREEN = { 0.24, 0.86, 0.35, 1 }, AMBER  = { 1.00, 0.70, 0.15, 1 },
	ORANGE = { 1.00, 0.50, 0.10, 1 },
	BLUE   = { 0.30, 0.60, 1.00, 1 }, CYAN  = { 0.30, 0.90, 0.90, 1 }, RED    = { 1.00, 0.25, 0.20, 1 },
	PURPLE = { 0.70, 0.45, 1.00, 1 }, METAL = { 0.56, 0.56, 0.54, 1 }, COPPER = { 0.80, 0.52, 0.33, 1 },
}
HUI.FRAME_COLOR_KEYS = { "WHITE", "GREEN", "AMBER", "ORANGE", "BLUE", "CYAN", "RED", "PURPLE", "METAL", "COPPER", "ACCENT" }
HUI.HUD_COLORS = HUI.FRAME_COLORS -- nombre antiguo

-- Color del marco de una sección (código de cabecera: "CX-1", "UF"...).
-- Por sección (style.frameColors[code]) o el de todas (style.frameColor).
-- AUTO = el propio del tema · OFF = sin marco (devuelve nil)
function HUI:FrameColor(code)
	local st = self.db and self.db.style or {}
	local key = (code and st.frameColors and st.frameColors[code]) or st.frameColor or "AUTO"
	if key == "OFF" then return nil end
	-- ALEGRE: nunca pestañas ni escuadras de TACTICAL (ni con color elegido:
	-- en cápsulas y esquinas redondas quedan sueltas; 2026-12-09)
	if self.isAlegre or self.isEstelar or self.isMinimal then return nil end
	if key == "ACCENT" then return self.colors.accent end
	if key == "AUTO" then
		local d = self.theme and self.theme.frameColor
		if type(d) == "function" then d = d(self) end
		return d or self.FRAME_COLORS.WHITE
	end
	return self.FRAME_COLORS[key] or self.FRAME_COLORS.WHITE
end
-- Tema de forma: TACTICAL (el único). Lo leen Widgets.lua y los módulos:
--   frame       adorno de los paneles (TABS: pestaña arriba, escuadra abajo)
--   squareLED · frameColor (color AUTO del marco: cobre)
--   codeTag     código de la cabecera en etiqueta rellena · tacFont fuente
--               condensada (Rajdhani) en cabeceras y números grandes
--   colors      paleta grafito cálido; solo manda con el tema DARK (con
--               GRAPHITE, CARBON o GUNMETAL se respeta el tuyo)
local SCREEN_D = { 0.030, 0.035, 0.033, 0.90 }
HUI.SHAPE_THEMES = {
	-- ALEGRE (2026-12-09): esquinas redondeadas, sin adornos, LED redondos,
	-- letra redondeada también en títulos y números
	ALEGRE = { frame = "NONE", squareLED = false, codeTag = false, tacFont = false },
	-- ESTELAR (2026-12-10): holográfico: esquinas cortadas en diagonal, borde
	-- cian, títulos ámbar, retrato redondo; LED cuadrados y letra técnica
	ESTELAR = { frame = "NONE", squareLED = true, codeTag = false, tacFont = true },
	-- MINIMAL (2026-12-19): sin fondos en el HUD, texto blanco con borde negro,
	-- barras finas, iconos de trazo; las ventanas, pizarra plana sin adornos
	MINIMAL = { frame = "NONE", squareLED = false, codeTag = false, tacFont = false },
	TACTICAL = { frame = "TABS", squareLED = true, codeTag = true, tacFont = true,
		frameColor = function(h) return h.FRAME_COLORS.COPPER end,
		colors = {
			bg = { 0.150, 0.148, 0.145, 0.97 }, bgHi = { 0.205, 0.200, 0.195, 1 }, border = { 0.070, 0.070, 0.068, 1 },
			text = { 0.935, 0.925, 0.905, 1 }, dim = { 0.600, 0.590, 0.570, 1 }, ledOff = { 0.30, 0.29, 0.28, 1 },
			ink = { 1, 1, 1, 1 }, screen = SCREEN_D } },
}

-- Antes se elegía la forma de los UF y si vestía toda la UI; ahora siempre
function HUI:ShapeTheme() return "TACTICAL" end

local function Find(list, key)
	for _, e in ipairs(list) do if e.key == key then return e end end
	return list[1]
end
HUI.FindStyle = Find

local function Set(dst, src)
	dst[1], dst[2], dst[3], dst[4] = src[1], src[2], src[3], src[4] or 1
end

HUI.STYLE_DEFAULTS = { theme = "GUNMETAL", accent = "ORANGE", font = "CHAKRA", fontScale = 1, uiScale = 1, health = "GREEN",
	shadowMode = "AUTO", frameColor = "AUTO" }

-- Paleta que corresponde a STYLE, sin tocar HUI.colors. La de TACTICAL
-- (grafito cálido) solo manda si en STYLE está DARK.
function HUI:ResolvePalette(uiTheme)
	local st = self.db.style
	local theme = Find(self.THEMES, st.theme)
	local pal = {}
	for k, v in pairs(theme.colors) do pal[k] = v end
	local T = uiTheme and self.SHAPE_THEMES[uiTheme]
	if T then
		local sp = T.colors
		if type(sp) == "function" then sp = sp(self) end
		if sp and theme.key == "DARK" then
			for k, v in pairs(sp) do pal[k] = v end
		end
	end
	return pal
end

-- Ajustes de las formas y acabados retirados (2026-11-29): se borran
local RETIRED_STYLE = { "shape", "shapeAuto", "shadow", "finish", "groups" }
local RETIRED_UF = { "tacSlant", "lcdColor", "rackColor", "hudColor", "neonColor", "shapeTheme", "meter", "portrait" }

-- live = repintado desde HUB-1 (tema y acento en vivo)
function HUI:ApplyStyle(live)
	local st = self.db.style
	local u = self.db.unitframes
	if not live then
		for _, k in ipairs(RETIRED_STYLE) do st[k] = nil end
		if u then
			for _, k in ipairs(RETIRED_UF) do u[k] = nil end
			u.shape = "TACTICAL"
		end
	end
	st.frameColors = st.frameColors or {}
	-- Una sola vez (2026-11-29): pasar a la propuesta A del HUD monocromo
	-- (paleta MONO, vida blanca / naranja). Después se cambia en STYLE.
	if not live and not st.monoA then
		st.monoA = true
		st.theme, st.health = "MONO", "MONO"
	end
	for k, v in pairs(self.STYLE_DEFAULTS) do if st[k] == nil then st[k] = v end end
	-- Temas claros retirados: quien los tenía pasa a DARK
	local known = false
	for _, t in ipairs(self.THEMES) do if t.key == st.theme then known = true end end
	if not known then st.theme = "DARK" end
	if self.db.chat then self.db.chat.lightMode = nil end
	if not (st.font and self:FontByKey(st.font).key == st.font) then st.font = "CHAKRA" end
	-- LETRA DE LOS PANELES (GENERAL > ESCALA): 0.8–1.4, al recargar
	st.fontScale = math.max(0.8, math.min(1.4, tonumber(st.fontScale) or 1))

	-- ESTILO (2026-12-09): TÁCTICO (el de siempre), ALEGRE o ESTELAR
	-- (2026-12-10). Se elige en la primera pantalla de HUB-1 (o con el botón
	-- ESTILO) y se aplica al recargar.
	if not live then
		self.look = self:LookKey(st.look)
		self.isAlegre = self.look == "ALEGRE"
		self.isEstelar = self.look == "ESTELAR"
		self.isMinimal = self.look == "MINIMAL"
		-- ZEN y POP (2026-12-22): sin CX-1; barras 1 y 2 en sus paneles, APPS en el minimapa
		self.noConsole = self.isMinimal or self.isAlegre
		-- 2026-12-22: el círculo central va en ZEN y en POP (POP: diseño ANILLO)
		self.hasCircle = self.isMinimal or self.isAlegre
		-- ALEGRE, ESTELAR y MINIMAL: sin códigos (CX-1, IP-1...); se ve el nombre del panel
		self.noCodes = self.isAlegre or self.isEstelar or self.isMinimal
		self.uiTheme = "TACTICAL"
		self.baseTheme = self.uiTheme
		self.theme = self.SHAPE_THEMES[self.look] or self.SHAPE_THEMES.TACTICAL
	end
	local pal = self:ResolvePalette(self.baseTheme)
	for k, v in pairs(pal) do
		if self.colors[k] then Set(self.colors[k], v) else self.colors[k] = { unpack(v) } end
	end
	Set(self.colors.accent, Find(self.ACCENTS, st.accent).color)

	-- La fuente se elige al cargar; HUI:SetFontLive la cambia en vivo
	local font = live and self.activeFont or self:FontByKey(st.font)
	self.activeFont = font
	self.media.font, self.media.fontBold = font.regular, font.bold
	self.media.fontTac = FONT_PATH .. "Rajdhani-Bold.ttf" -- títulos y números de TACTICAL (OFL)
	if self.isAlegre then self.media.fontTac = FONT_PATH .. "Nunito-ExtraBold.ttf" end
	if self.isMinimal then self.media.fontTac = font.bold end -- MINIMAL: una sola letra
	-- (ESTELAR: Rajdhani también, como TÁCTICO)
	-- MINIMAL: sin fondos el texto necesita más cuerpo (un 15 % más grande)
	self.fontFit = (font.fit or 1) * (self.isMinimal and 1.15 or 1)
	self.fontScale = (st.fontScale or 1) * self.fontFit

	-- Objetos de fuente creados antes de aplicar el estilo
	if _G.Enso_CooldownFont then
		_G.Enso_CooldownFont:SetFont(font.bold, math.floor(16 * self.fontFit + 0.5), "OUTLINE")
	end
end

---------------------------------------------------------------------------
-- ESTILO: TÁCTICO o ALEGRE (2026-12-09). Cada estilo recuerda su paleta,
-- acento, letra, textura de barras y color de vida: al volver a uno se
-- recupera lo que tenías. La primera vez, ALEGRE trae sus valores propios y
-- TÁCTICO deja todo como estaba. Recarga la interfaz (las formas se crean
-- al cargar).
---------------------------------------------------------------------------
local LOOK_KEYS = { "theme", "accent", "font", "barTex", "health", "anim" }
HUI.LOOK_PRESETS = {
	ALEGRE = { theme = "INDIGO", accent = "VIOLET", font = "NUNITO", barTex = "GLOSS", health = "CLASS" },
	ESTELAR = { theme = "NAVY", accent = "AMBER", font = "RAJDHANI", barTex = "SOFT", health = "RED" },
	MINIMAL = { theme = "SLATE", accent = "CYAN", font = "BARLOW", barTex = "FLAT", health = "CLASS" },
}
local LOOKS = { TACTICAL = true, ALEGRE = true, ESTELAR = true, MINIMAL = true }
-- Sin estilo elegido: ZEN (MINIMAL) es el de fábrica desde el 2026-12-22
function HUI:LookKey(v) return LOOKS[v or ""] and v or "MINIMAL" end
-- PERFILES POR ESTILO (2026-12-10): cada estilo guarda su propia copia de
-- la configuración visual y de colocación (marcos y sus diseñadores,
-- posiciones, barras, paneles...), así cambiar algo en ALEGRE no toca
-- ESTELAR ni TÁCTICO. Los datos (oro, alts, monturas marcadas, avisos ya
-- vistos...) son comunes. La primera vez que se entra en un estilo parte de
-- lo que había.
local PROFILE_KEYS = {
	"unitframes", "positions", "layout", "layouts", "console", "databar", "character", "meter", "ammo",
	"consumables", "party", "raid", "actionbars", "menu", "objectives", "extras", "tooltip",
	"mountbar", "inventory", "chat", "cooldowns", "camp", "threat", "swing", "timer", "raidcds", "lootfeed",
	"friendtoast", "combat", "cdmCenter", "arrangePreset", "skins", "unlock", "configScale", "bank",
	"professions", "reminders", "quests", "fishing", "skyriding",
}
-- Lo que no es de cada estilo pero sí de tu interfaz: va en los perfiles con
-- nombre (2026-12-31; los de antes no lo traen y no lo tocan)
local EXTRA_KEYS = { "circle", "classpanel", "zone", "roleAuto", "rest" }
local function DeepCopy(v)
	if type(v) ~= "table" then return v end
	local t = {}
	for k, x in pairs(v) do t[k] = DeepCopy(x) end
	return t
end
function HUI:SaveLookProfile(look)
	local db = self.db
	db.lookProfiles = db.lookProfiles or {}
	local p = {}
	for _, k in ipairs(PROFILE_KEYS) do p[k] = DeepCopy(db[k]) end
	db.lookProfiles[look] = p
end
function HUI:LoadLookProfile(look)
	local p = self.db.lookProfiles and self.db.lookProfiles[look]
	if not p then return false end
	for _, k in ipairs(PROFILE_KEYS) do self.db[k] = DeepCopy(p[k]) end
	return true
end

-- PERFILES CON NOMBRE (2026-12-10): HUB-1 > PROFILES > GUARDAR PERFIL copia
-- todo el perfil (estilo incluido) con el nombre «Personaje - Clase - Spec -
-- Estilo - fecha». Se guardan en la cuenta (sirven para cualquier personaje);
-- se eligen en la lista y CARGAR los aplica (recarga la interfaz).
-- 2026-12-22: MINIMAL se ve como ZEN y ALEGRE como POP (las claves internas no cambian);
-- TÁCTICO y ESTELAR quedan congelados: su código sigue, pero ya no se ofrecen
local LOOK_NAME = { TACTICAL = "TÁCTICO", ALEGRE = "POP", ESTELAR = "ESTELAR", MINIMAL = "ZEN" }
-- Nombre de la spec. Retail: la de la API. Forever: la API da una sola spec
-- con el nombre de la clase y los talentos clásicos son grupos de un árbol
-- de rasgos (C_Traits): la spec es el grupo con más puntos (sin puntos: nil)
local function Plain(v)
	if issecretvalue then
		local ok, secret = pcall(issecretvalue, v)
		if not ok or secret then return nil end
	end
	return v
end
local function ForeverSpec()
	if not (C_Traits and C_Traits.GetConfigInfo and C_Traits.GetGroupDisplayInfoByTreeID
		and C_Traits.GetGroupCurrencyInfo and C_ClassTalents and C_ClassTalents.GetActiveConfigID) then return end
	local ok, configID = pcall(C_ClassTalents.GetActiveConfigID)
	if not ok or not configID then return end
	local okC, info = pcall(C_Traits.GetConfigInfo, configID)
	local tree = okC and type(info) == "table" and type(info.treeIDs) == "table" and info.treeIDs[1]
	if not tree then return end
	local okG, groups = pcall(C_Traits.GetGroupDisplayInfoByTreeID, tree)
	if not okG or type(groups) ~= "table" or #groups == 0 then return end
	local ids, names = {}, {}
	for i, g in ipairs(groups) do
		ids[i] = g.groupID
		names[g.groupID] = g.displayName
	end
	local okS, cur = pcall(C_Traits.GetGroupCurrencyInfo, configID, ids)
	if not okS or type(cur) ~= "table" then return end
	local best, most = nil, 0
	for _, c in ipairs(cur) do
		local ci = type(c) == "table" and type(c.currencyInfos) == "table" and c.currencyInfos[1]
		local spent = ci and tonumber(Plain(ci.spent))
		local name = c.traitNodeGroupID and names[c.traitNodeGroupID]
		if spent and spent > most and type(name) == "string" and name ~= "" then best, most = name, spent end
	end
	return best
end
function HUI:PlayerSpecName()
	if self.IS_FOREVER then return ForeverSpec() end
	local GetSpec = (C_SpecializationInfo and C_SpecializationInfo.GetSpecialization) or GetSpecialization
	local GetInfo = (C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo) or GetSpecializationInfo
	local ok, idx = pcall(function() return GetSpec and GetSpec() end)
	if ok and idx and idx > 0 and GetInfo then
		local ok2, _, name = pcall(GetInfo, idx)
		-- la spec de relleno con el nombre de la clase no cuenta
		if ok2 and type(name) == "string" and name ~= "" and name ~= UnitClass("player") then return name end
	end
end
function HUI:ProfileLabel()
	local L = ns.L
	local parts = { UnitName("player") or "?", (UnitClass("player")) }
	local spec = self:PlayerSpecName()
	if spec then parts[#parts + 1] = spec end
	parts[#parts + 1] = L[LOOK_NAME[self:LookKey(self.db.style.look)]]
	parts[#parts + 1] = date("%Y-%m-%d %H:%M")
	return table.concat(parts, " - ")
end
function HUI:SavedProfiles()
	self.db.savedProfiles = self.db.savedProfiles or {}
	return self.db.savedProfiles
end
-- Módulos encendidos: { [clave en EnsoDB] = sí / no }
local NOT_MODULES = { installer = true, config = true, news = true }
function HUI:ModulesOn()
	local on = {}
	for _, name in ipairs(self.moduleOrder or {}) do
		local key = name:lower()
		local cfg = self.db[key]
		if not NOT_MODULES[key] then on[key] = not (type(cfg) == "table" and cfg.enabled == false) end
	end
	return on
end
function HUI:SetModulesOn(on)
	for _, name in ipairs(self.moduleOrder or {}) do
		local key = name:lower()
		local want, cfg = on[key], self.db[key]
		if type(want) == "boolean" and not NOT_MODULES[key] and (type(cfg) == "table" or cfg == nil and not want) then
			self.db[key] = cfg or {}
			self.db[key].enabled = want
		end
	end
end
-- why: por qué se guardó («Antes de importar»), delante del nombre
function HUI:SaveNamedProfile(why)
	local db = self.db
	local p = { name = (why and why .. " - " or "") .. self:ProfileLabel(), time = time(), style = DeepCopy(db.style), data = {} }
	p.style.lookSaved = nil -- lo de los otros estilos no viaja en el perfil
	for _, k in ipairs(PROFILE_KEYS) do p.data[k] = DeepCopy(db[k]) end
	-- placas: ya separan sus cambios por estilo, por eso no van en PROFILE_KEYS
	p.data.plates = DeepCopy(db.plates)
	if p.data.plates then p.data.plates.before = nil end -- ajustes del juego de antes: no viajan
	p.extra, p.on = {}, self:ModulesOn()
	for _, k in ipairs(EXTRA_KEYS) do p.extra[k] = DeepCopy(db[k]) end
	local list = self:SavedProfiles()
	list[#list + 1] = p
	return p, #list
end
function HUI:LoadNamedProfile(p)
	if type(p) ~= "table" or type(p.data) ~= "table" or type(p.style) ~= "table" then return end
	local db, st = self.db, self.db.style
	-- lo de ahora queda en el perfil de su estilo (no se pierde)
	local cur = self:LookKey(st.look)
	self:SaveLookProfile(cur)
	local saved = st.lookSaved or {}
	local keep = {}
	for _, k in ipairs(LOOK_KEYS) do keep[k] = st[k] end
	saved[cur] = keep
	wipe(st)
	for k, v in pairs(DeepCopy(p.style)) do st[k] = v end
	st.lookSaved = saved
	for _, k in ipairs(PROFILE_KEYS) do db[k] = DeepCopy(p.data[k]) end
	if type(p.data.plates) == "table" then -- (los perfiles de antes de las placas no la traen)
		local old = db.plates or {}
		db.plates = DeepCopy(p.data.plates)
		db.plates.before, db.plates.asked = old.before, old.asked
	end
	if type(p.extra) == "table" then
		for _, k in ipairs(EXTRA_KEYS) do db[k] = DeepCopy(p.extra[k]) end
	end
	if type(p.on) == "table" then self:SetModulesOn(p.on) end
	-- y pasa a ser el perfil de su estilo
	self:SaveLookProfile(self:LookKey(st.look))
	self:Reload()
end

function HUI:SetLook(look, noReload)
	local st = self.db.style
	look = self:LookKey(look)
	local cur = self:LookKey(st.look)
	st.lookSaved = st.lookSaved or {}
	if look ~= cur then
		local keep = {}
		for _, k in ipairs(LOOK_KEYS) do keep[k] = st[k] end
		st.lookSaved[cur] = keep
		local src = st.lookSaved[look] or self.LOOK_PRESETS[look]
		if src then for _, k in ipairs(LOOK_KEYS) do st[k] = src[k] end end
		-- perfil: guardar el del estilo que se deja y traer el del nuevo
		self:SaveLookProfile(cur)
		self:LoadLookProfile(look)
	end
	local changed = (st.look or "TACTICAL") ~= look or (self.look or "TACTICAL") ~= look
	st.look = look
	if changed and not noReload then ReloadUI() end
	return changed
end

---------------------------------------------------------------------------
-- Tema y acento EN VIVO (HUB-1 > STYLE)
--
-- Los colores se cambian en las mismas tablas, así que todo lo que se pinta
-- al actualizarse (pasar el ratón, LEDs, barras...) ya usa los nuevos. Lo que
-- se pintó una sola vez al construir se repinta buscando, en todas las
-- piezas, los colores de la paleta anterior y cambiándolos por los nuevos
-- (se conserva la opacidad propia de cada pieza).
-- Entre oscuro y claro también: las piezas propias de los temas claros
-- (pantalla del chat, sombreado) se muestran/ocultan, y las ventanas que van
-- siempre oscuras (skins de Blizzard, tooltips, medidor) no se repintan.
---------------------------------------------------------------------------
local REPAINT_KEYS = { "bg", "bgHi", "border", "text", "dim", "ledOff", "accent" }
local function Byte(v) return math.floor((v or 0) * 255 + 0.5) end
local function RGBKey(r, g, b) return Byte(r) * 65536 + Byte(g) * 256 + Byte(b) end

HUI.restyleHooks = {}
-- Los módulos registran aquí lo que deben volver a pintar tras un cambio de tema
function HUI:OnRestyle(fn) self.restyleHooks[#self.restyleHooks + 1] = fn end


-- Mapa color anterior → nuevo a partir de pares { viejo, nuevo } (solo los
-- que cambian; si dos viejos iguales piden nuevos distintos, se descartan)
function HUI:ColorMap(list)
	local map, clash = {}, {}
	for _, pr in ipairs(list) do
		local o, n = pr[1], pr[2]
		local key = RGBKey(o[1], o[2], o[3])
		if key ~= RGBKey(n[1], n[2], n[3]) or Byte(o[4] or 1) ~= Byte(n[4] or 1) then
			if map[key] and map[key].n ~= n then clash[key] = true end
			map[key] = { a = Byte(o[4] or 1), n = n }
		end
	end
	for key in pairs(clash) do map[key] = nil end
	-- Colores fijos que coinciden con alguno de la paleta (el acento VERDE es
	-- el mismo verde que los LED encendidos): no se tocan
	for _, k in ipairs({ "led", "warn" }) do
		local c = self.colors[k]
		if c then map[RGBKey(c[1], c[2], c[3])] = nil end
	end
	return map
end

-- Repinta las piezas cuyo color está en el mapa. root = solo ese marco y
-- sus hijos; sin root, todos los marcos del juego.
function HUI:RemapColors(map, root)
	if not next(map) then return 0 end
	local painted = 0
	local function New(r, g, b, a)
		if not r then return end
		local e = map[RGBKey(r, g, b)]
		if not e then return end
		a = a or 1
		if Byte(a) == e.a then a = e.n[4] or 1 end -- opacidad de la paleta → la nueva
		return e.n[1], e.n[2], e.n[3], a
	end
	local function Paint(obj, get, set)
		local r, g, b, a = New(obj[get](obj))
		if r then obj[set](obj, r, g, b, a) painted = painted + 1 end
	end
	local function Region(r)
		if r:IsObjectType("FontString") then Paint(r, "GetTextColor", "SetTextColor")
		elseif r:IsObjectType("Texture") then Paint(r, "GetVertexColor", "SetVertexColor") end
	end
	local function Frame(f)
		if f.IsForbidden and f:IsForbidden() then return end
		for _, r in ipairs({ f:GetRegions() }) do pcall(Region, r) end
		if f:IsObjectType("EditBox") then pcall(Paint, f, "GetTextColor", "SetTextColor") end
		if f.GetBackdropColor then
			pcall(Paint, f, "GetBackdropColor", "SetBackdropColor")
			pcall(Paint, f, "GetBackdropBorderColor", "SetBackdropBorderColor")
		end
	end
	if root then
		local function Walk(f)
			pcall(Frame, f)
			for _, c in ipairs({ f:GetChildren() }) do Walk(c) end
		end
		Walk(root)
		return painted
	end
	local f = EnumerateFrames()
	while f do
		pcall(Frame, f)
		f = EnumerateFrames(f)
	end
	return painted
end

-- Todo en vivo (antes pedía recargar)
-- Registro del último cambio (se escribe en disco al recargar; /enso style)
local function Log(self, info)
	local st = self.db.style
	info.at, info.theme, info.accent, info.uiTheme = date("%H:%M:%S"), st.theme, st.accent, self.baseTheme or "-"
	self.db.lastRestyle = info
end

function HUI:Restyle()
	local list = {}
	for _, k in ipairs(REPAINT_KEYS) do
		local c = self.colors[k]
		list[#list + 1] = { { c[1], c[2], c[3], c[4] or 1 }, c } -- c = misma tabla: tras ApplyStyle, el nuevo
	end
	self:ApplyStyle(true)
	local map = self:ColorMap(list)
	local keys = 0
	for _ in pairs(map) do keys = keys + 1 end
	local t0 = debugprofilestop and debugprofilestop() or 0
	local ok, painted = pcall(self.RemapColors, self, map)
	self:RecolorFrames()
	local errs = 0
	for _, fn in ipairs(self.restyleHooks) do if not pcall(fn) then errs = errs + 1 end end
	Log(self, { result = ok and "LIVE" or ("ERROR " .. tostring(painted)), colors = keys,
		painted = ok and painted or 0, hookErrors = errs,
		ms = debugprofilestop and math.floor(debugprofilestop() - t0) or 0 })
end

HUI:RegisterCommand("style", L["estado del tema (y del último cambio en vivo)"], function()
	local st, r = HUI.db.style, HUI.db.lastRestyle
	local bg = HUI.colors.bg
	HUI:Print(string.format("STYLE %s · %s · forma %s · bg %.3f %.3f %.3f %.2f", st.theme, st.accent,
		HUI.baseTheme or "-", bg[1], bg[2], bg[3], bg[4] or 1))
	if r then
		HUI:Print(string.format(L["Último cambio %s: %s · colores %s · piezas %s · %s ms"], r.at or "?", r.result or "?",
			tostring(r.colors or 0), tostring(r.painted or 0), tostring(r.ms or 0)))
	end
end)

---------------------------------------------------------------------------
-- Compartir la fuente con otros addons
---------------------------------------------------------------------------
-- 1) LibSharedMedia: "Chakra Petch" aparece en los menús de fuentes de los
--    addons que la usan (Details, WeakAuras, Plater, BigWigs, OmniCD...).
--    La biblioteca viene dentro de esos addons: se registra en cuanto exista.
local function RegisterSharedMedia()
	if HUI.lsmDone then return true end
	local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
	if not LSM then return false end
	local western = LSM.LOCALE_BIT_western
	for _, f in ipairs(HUI.FONTS) do
		LSM:Register("font", f.name, f.regular, western)
		if f.bold ~= f.regular then LSM:Register("font", f.name .. " Bold", f.bold, western) end
	end
	LSM:Register("statusbar", "Enso Flat", [[Interface\Buttons\WHITE8x8]])
	HUI.lsmDone = true
	return true
end

-- 2) Opcional (Configuración > Style): reemplazar las fuentes base del juego.
--    Cambia todos los objetos de fuente con nombre (menús, ventanas, addons que
--    los usan) y los textos del mundo (nombres, números de daño). Conserva el
--    tamaño y el contorno de cada uno. Chakra Petch no tiene cirílico/asiático.
function HUI:ApplyGlobalFont()
	if not (self.db.style and self.db.style.globalFont) or self:Waiting() then return end
	local regular, bold = self.media.font, self.media.fontBold
	STANDARD_TEXT_FONT = regular
	UNIT_NAME_FONT = regular
	DAMAGE_TEXT_FONT = bold
	NAMEPLATE_FONT = regular
	local names = GetFonts and GetFonts() or {}
	for _, name in ipairs(names) do
		local fo = _G[name]
		if type(fo) == "table" and fo.GetFont and fo.SetFont then
			local file, size, flags = fo:GetFont()
			if file and size then
				local isBold = tostring(name):find("Large") or tostring(name):find("Huge") or tostring(name):find("Header")
				pcall(fo.SetFont, fo, isBold and bold or regular, size, flags or "")
			end
		end
	end
end

---------------------------------------------------------------------------
-- LETRA EN VIVO (HUB-1 > STYLE y APARIENCIA de los diseñadores)
-- Recorre todos los marcos del juego y cambia los textos que usan la letra
-- anterior por la nueva (regular → regular, negrita → negrita), con el
-- tamaño corregido por el ajuste de altura (fit) de cada fuente. Los textos
-- que se achican solos guardan su tamaño base: también se corrige. Lo que se
-- cree después ya nace con la nueva (HUI.media).
---------------------------------------------------------------------------
local function NormPath(p) return p and tostring(p):lower():gsub("/", "\\") end

function HUI:SetFontLive(key)
	local old, new = self.activeFont, self:FontByKey(key)
	self.db.style.font = new.key
	if not old or old.key == new.key then return end
	local ratio = (new.fit or 1) / (old.fit or 1)
	local map = {}
	map[NormPath(old.regular)] = new.regular
	map[NormPath(old.bold)] = new.bold -- (si eran el mismo archivo, gana la negrita)
	self.activeFont = new
	self.media.font, self.media.fontBold = new.regular, new.bold
	self.fontFit = (new.fit or 1) * (self.isMinimal and 1.15 or 1)
	self.fontScale = (self.db.style.fontScale or 1) * self.fontFit
	local function Fix(obj)
		-- Letra propia de su marco (APARIENCIA del diseñador): solo cambia la
		-- que tendría sin ella
		if obj.huiLookNat then
			obj.huiLookNat = map[NormPath(obj.huiLookNat)] or obj.huiLookNat
			return
		end
		if obj.huiTac then return end
		local file, size, flags = obj:GetFont()
		local to = file and map[NormPath(file)]
		if not (to and size) then return end
		for _, k in ipairs({ "huiFitBase", "huiFontBase", "huiDesignBase", "huiGDBase", "huiCastBase" }) do
			if type(obj[k]) == "number" then obj[k] = obj[k] * ratio end
		end
		obj:SetFont(to, math.max(5, size * ratio), flags or "")
		if obj.huiAutoFit and obj.huiFitW then pcall(HUI.FitText, HUI, obj, obj.huiFitW, obj.huiFitMin) end
	end
	local f = EnumerateFrames()
	while f do
		if not (f.IsForbidden and f:IsForbidden()) then
			for _, r in ipairs({ f:GetRegions() }) do
				if r.IsObjectType and r:IsObjectType("FontString") then pcall(Fix, r) end
			end
			if f.IsObjectType and f:IsObjectType("EditBox") then pcall(Fix, f) end
		end
		f = EnumerateFrames(f)
	end
	-- Objetos de fuente (temporizadores, y los del juego con LETRA GLOBAL)
	if _G.Enso_CooldownFont then
		_G.Enso_CooldownFont:SetFont(new.bold, math.floor(16 * self.fontFit + 0.5), "OUTLINE")
	end
	for _, name in ipairs(GetFonts and GetFonts() or {}) do
		local fo = _G[name]
		if type(fo) == "table" and fo.GetFont and fo.SetFont then pcall(Fix, fo) end
	end
	self:ApplyGlobalFont()
end

---------------------------------------------------------------------------
-- APARIENCIA POR MARCO (diseñadores de HUB-1): letra y textura de barras
-- propias de un marco (UF-1, UF-2, cada lanzamiento, grupo, banda, ToT...).
-- Sin ajuste propio, el marco sigue a STYLE. Cambiar una no toca nada más.
--   HUI.db.style.per[clave] = { font = "OSWALD", tex = "CARBON" }
-- Claves: "player", "target" (UF-1/UF-2) y los tipos del motor de diseño
-- ("party", "20", "40", "tot", "pet", "focus", "boss", "cast_player"...).
---------------------------------------------------------------------------
function HUI:FrameLook(key)
	local per = key and self.db.style.per
	return per and per[key]
end

function HUI:SetFrameLook(key, field, v)
	local st = self.db.style
	st.per = st.per or {}
	local t = st.per[key] or {}
	t[field] = v
	st.per[key] = next(t) and t or nil
end

local function IsBoldFile(file)
	local n = NormPath(file)
	if n == NormPath(HUI.media.fontTac) then return true end
	for _, f in ipairs(HUI.FONTS) do
		if f.bold ~= f.regular and NormPath(f.bold) == n then return true end
	end
	return false
end

-- Recorre el marco y sus hijos: textos con la letra propia (regular o negrita
-- según la que tenían) y barras con la textura propia. huiLookNat = la letra
-- que tendría sin ajuste propio (si otro código la cambia, esa pasa a ser la
-- natural); al quitar el ajuste se le devuelve.
function HUI:ApplyFrameLook(root, key)
	if not (root and root.GetChildren) then return end
	local look = self:FrameLook(key) or {}
	local F = look.font and self:FontByKey(look.font)
	local texFile = look.tex and self:BarTexFile(look.tex)
	local function Font(fs)
		local file, size, flags = fs:GetFont()
		if not (file and size) then return end
		if F then
			if not fs.huiLookNat or NormPath(file) ~= NormPath(fs.huiLookCur) then fs.huiLookNat = file end
			local want = IsBoldFile(fs.huiLookNat) and F.bold or F.regular
			fs.huiLookCur = want
			if NormPath(file) ~= NormPath(want) then fs:SetFont(want, size, flags or "") end
		elseif fs.huiLookNat then
			if NormPath(file) == NormPath(fs.huiLookCur) then fs:SetFont(fs.huiLookNat, size, flags or "") end
			fs.huiLookNat, fs.huiLookCur = nil, nil
		end
	end
	local function Bar(b)
		if not self:IsTexBar(b) then return end
		if not texFile and not b.huiTexOwn then return end
		b.huiTexOwn = texFile
		local want = texFile or self:BarTex()
		local t = b:GetStatusBarTexture()
		if t then t:SetTexture(want) else b:SetStatusBarTexture(want) end
	end
	local function Walk(f, depth)
		if depth > 14 or (f.IsForbidden and f:IsForbidden()) then return end
		if f:IsObjectType("StatusBar") then Bar(f) end
		for _, r in ipairs({ f:GetRegions() }) do
			if r.IsObjectType and r:IsObjectType("FontString") then pcall(Font, r) end
		end
		for _, c in ipairs({ f:GetChildren() }) do Walk(c, depth + 1) end
	end
	pcall(Walk, root, 0)
end

do
	local f = CreateFrame("Frame")
	f:RegisterEvent("ADDON_LOADED")
	f:RegisterEvent("PLAYER_LOGIN")
	f:SetScript("OnEvent", function(self, event, addon)
		if event == "ADDON_LOADED" and addon == "Enso" then
			-- Después de ApplyStyle (Core.lua lo llama en su ADDON_LOADED, que va antes)
			C_Timer.After(0, function() HUI:ApplyGlobalFont() end)
		end
		if HUI.media and RegisterSharedMedia() then
			self:UnregisterEvent("ADDON_LOADED")
		end
	end)
end

---------------------------------------------------------------------------
-- Escala de la interfaz del juego (Configuración > General)
-- El ajuste de Blizzard (CVar uiScale) no baja de 0.64. Por debajo se deja el
-- CVar en 0.64 y se escala UIParent a mano (fuera de combate), y se vuelve a
-- aplicar cuando el juego lo restablece (cambio de resolución, etc.).
-- Si el jugador mueve la escala en las opciones de Blizzard, manda esa.
---------------------------------------------------------------------------
HUI.GAME_SCALE_MIN, HUI.GAME_SCALE_MAX = 0.40, 1.15
local CVAR_MIN = 0.64

local function Override()
	return HUI.db and HUI.db.style and HUI.db.style.gameScale
end

function HUI:GetGameScale()
	return Override() or tonumber(GetCVar("uiScale")) or 1
end

function HUI:ApplyGameScale()
	local s = Override()
	if not s then return end
	if InCombatLockdown() then self.pendingGameScale = true return end
	self.pendingGameScale = nil
	if math.abs(UIParent:GetScale() - s) > 0.001 then UIParent:SetScale(s) end
end

function HUI:SetGameScale(v)
	if InCombatLockdown() then return false end
	SetCVar("useUiScale", "1")
	if v < CVAR_MIN then
		self.db.style.gameScale = v
		SetCVar("uiScale", CVAR_MIN)
		self:ApplyGameScale()
	else
		self.db.style.gameScale = nil
		SetCVar("uiScale", v)
		UIParent:SetScale(v) -- por si el CVar no cambió (venía de 0.64 + escala propia)
	end
	return true
end

do
	local f = CreateFrame("Frame")
	for _, ev in ipairs({ "PLAYER_LOGIN", "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED", "PLAYER_REGEN_ENABLED" }) do
		pcall(f.RegisterEvent, f, ev)
	end
	f:SetScript("OnEvent", function(_, event)
		if not Override() then return end
		if event == "PLAYER_REGEN_ENABLED" and not HUI.pendingGameScale then return end
		if event == "UI_SCALE_CHANGED" then
			-- ¿Lo cambió el jugador desde las opciones de Blizzard? Entonces se respeta.
			local cv = tonumber(GetCVar("uiScale")) or 1
			if GetCVar("useUiScale") ~= "1" or math.abs(cv - CVAR_MIN) > 0.005 then
				HUI.db.style.gameScale = nil
				return
			end
		end
		C_Timer.After(0, function() HUI:ApplyGameScale() end)
	end)
end
