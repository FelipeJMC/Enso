-- Enso · Novedades (2026-12-31): qué trae una versión, una sola vez.
--
-- Sale al entrar la primera vez después de actualizar. Nunca en una instalación
-- nueva (el instalador la da por vista), en combate ni dentro de una mazmorra.
-- NW.VERSION es la última versión con novedades: un arreglo pequeño no la cambia
-- y así no vuelve a salir.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local NW = HUI:NewModule("News")
ns.News = NW

NW.VERSION = "1.10.0"

local CF = HUI.modules.Config
local U = CF.ui
local HB = U.HB

-- Cada una con su botón para ir a verla
local function Play(game)
	return function()
		local AR = HUI.modules.Arcade
		if not (AR and AR:Open(game)) then HUI:ToggleConfig("MODULES") end
	end
end
-- El diseñador o la página de un panel
local function Settings(panel) return function() CF:OpenFor(panel) end end
local CHAT = { GetName = function() return "Enso_Chat" end }
NW.ITEMS = {
	{ title = L["Grupo y banda nuevos"], text = L["Dos diseños por estilo, a elegir por separado para el grupo, la banda de 20 y la de 40. Los de antes siguen ahí: DISEÑO › ANTERIOR."],
		button = L["Elegir"], run = Settings({ huiKey = "party" }) },
	{ title = L["La letra del chat, a tu gusto"], text = L["Fuente, tamaño, negrita, cursiva, contorno, sombra y espacio entre líneas, con una muestra al lado."],
		button = L["Ver"], run = Settings(CHAT) },
	{ title = L["Serpiente: el templo perdido"], text = L["Come ocho frutas, sal por la reja y entra en la siguiente sala. Un choque te quita un corazón, pero la partida sigue."],
		button = L["Jugar"], run = Play("snake") },
	{ title = L["Pila: la mina goblin"], text = L["Cargas nuevas, dinamita que estalla en cadena y una vagoneta que llenar. Ves las tres siguientes y puedes guardar una."],
		button = L["Jugar"], run = Play("pila") },
}
NW.CHANGES = {
	L["Grupo y banda: tu objetivo lleva borde blanco, lo que puedes disipar tiñe el marco y el nombre ya no se pisa con nada."],
	L["Banda: cada columna es un grupo de verdad, con su número. El recurso sale solo en los sanadores; se cambia en el diseñador."],
	L["Cada diseño guarda sus piezas y medidas. Lo que tenías está sin tocar en ANTERIOR."],
	L["Los dos tienen ahora dibujos, portada, efectos y sonidos como Grifo, y al aterrizar enseñan el resultado."],
	L["Serpiente: flechas o WASD, y Espacio para correr. Pila: arriba gira, Espacio suelta y C guarda."],
	L["Los récords empiezan de cero porque cambian las reglas. El de antes sale en la portada."],
	L["El botón de los minijuegos dice ahora AUTO: SÍ o AUTO: NO. Si no se abren solos al despegar, míralo ahí."],
	L["/enso arcade serpiente · /enso arcade snake, /enso arcade pila · /enso arcade stack los abren cuando quieras."],
}

-- Alto justo para las tarjetas; de dos a cuatro
local W, PAD = 640, 26
local H = 176 + 108 * #NW.ITEMS

local function DB()
	if type(HUI.db.news) ~= "table" then HUI.db.news = {} end
	return HUI.db.news
end
function NW.MarkSeen() DB().seen = NW.VERSION end
function NW.Pending()
	local db = DB()
	return db.notify ~= false and db.seen ~= NW.VERSION
end

---------------------------------------------------------------------------
-- Ventana
---------------------------------------------------------------------------
local function Text(p, size, color, w)
	local t = HUI:CreateText(p, size, color, true)
	t:SetJustifyH("LEFT")
	if w then
		t:SetWidth(w)
		t:SetWordWrap(true)
	end
	return t
end

function NW:Build()
	local f = CreateFrame("Frame", "Enso_News", UIParent)
	f:Hide()
	f:SetSize(W, H)
	f:SetPoint("CENTER")
	f:SetFrameStrata("DIALOG")
	f:SetScale(math.min(1.25, (UIParent:GetHeight() - 80) / H, (UIParent:GetWidth() - 80) / W))
	f:EnableMouse(true)
	U.BG(f, HB.win)
	U.BD(f, HB.line)
	tinsert(UISpecialFrames, "Enso_News") -- ESC la cierra
	self.frame = f

	local ring = f:CreateTexture(nil, "ARTWORK")
	ring:SetTexture(M.path .. [[Textures\Agua\enso.tga]])
	ring:SetSize(52, 52)
	ring:SetPoint("TOPLEFT", PAD, -22)
	local col = HUI.isAlegre and C.accent or C.text
	ring:SetVertexColor(col[1], col[2], col[3], 1)
	local title = Text(f, 20, C.text)
	title:SetPoint("TOPLEFT", PAD + 66, -26)
	title:SetText(L["Novedades de Ensō %s"]:format(NW.VERSION))
	local sub = Text(f, 11, C.dim)
	sub:SetPoint("TOPLEFT", PAD + 66, -54)
	sub:SetText(L["Tus ajustes siguen como los dejaste."])

	local w = W - 2 * PAD
	local list = CreateFrame("Frame", nil, f)
	list:SetPoint("TOPLEFT", PAD, -92)
	list:SetSize(w, H - 176)
	self.list = list
	for i, it in ipairs(self.ITEMS) do
		local card = CreateFrame("Frame", nil, list)
		card:SetSize(w, 98)
		card:SetPoint("TOPLEFT", 0, -(i - 1) * 108)
		U.BG(card, HB.panel)
		U.BD(card, HB.line)
		local t = Text(card, 14, C.text)
		t:SetPoint("TOPLEFT", 18, -20)
		t:SetText(it.title)
		local d = Text(card, 10, C.dim, w - 18 - 140)
		d:SetPoint("TOPLEFT", 18, -44)
		d:SetText(it.text)
		local b = U.Button(card, it.button, 96, 30, function()
			f:Hide()
			it.run()
		end)
		b:SetPoint("RIGHT", -18, 0)
	end
	local all = CreateFrame("Frame", nil, f)
	all:SetPoint("TOPLEFT", PAD, -92)
	all:SetSize(w, H - 170)
	all:Hide()
	self.all = all
	local prev
	for _, line in ipairs(self.CHANGES) do
		local t = Text(all, 11, C.text, w - 16)
		if prev then t:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -11) else t:SetPoint("TOPLEFT", 16, -4) end
		t:SetText(line)
		local dot = all:CreateTexture(nil, "ARTWORK")
		dot:SetTexture(M.white)
		dot:SetVertexColor(unpack(C.accent))
		dot:SetSize(5, 5)
		dot:SetPoint("TOPLEFT", t, "TOPLEFT", -14, -5)
		prev = t
	end

	local say = U.Choice(f, { { true, L["SÍ"] }, { false, "NO" } }, 70,
		function() return DB().notify ~= false end, function(v) DB().notify = v end)
	say:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", PAD + 2, 28)
	self.say = say
	local sl = Text(f, 10, C.dim)
	sl:SetPoint("BOTTOMLEFT", PAD + 56, 34)
	sl:SetText(L["Avisarme cuando haya novedades"])
	local ok = U.Button(f, L["Entendido"], 116, 32, function() f:Hide() end)
	ok:SetPoint("BOTTOMRIGHT", -PAD, 24)
	ok:SetPrimary()
	self.more = U.Button(f, L["Ver todos los cambios"], 176, 32, function() NW:ShowAll(not all:IsShown()) end)
	self.more:SetPoint("RIGHT", ok, "LEFT", -8, 0)
end

function NW:ShowAll(on)
	self.all:SetShown(on)
	self.list:SetShown(not on)
	self.more.text:SetText(on and L["Volver"] or L["Ver todos los cambios"])
end

function NW:Open()
	if not self.frame then self:Build() end
	NW.MarkSeen()
	self:ShowAll(false)
	self.say:Refresh()
	self.frame:Show()
	self.frame:Raise()
	HUI:Sound("open")
end

---------------------------------------------------------------------------
-- Cuándo sale
---------------------------------------------------------------------------
-- → true si ya no hay nada más que esperar
function NW:Try()
	if not NW.Pending() then return true end
	-- recién pasado el instalador: ya hay bastante en pantalla
	if HUI.db.installPending or self.busy then return false end
	if InCombatLockdown() or IsInInstance and IsInInstance() then return false end
	self:Open()
	return true
end

function NW:Enable()
	if not NW.Pending() then return end
	self.busy = HUI.db.installPending ~= nil
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	ev:RegisterEvent("PLAYER_REGEN_ENABLED")
	ev:SetScript("OnEvent", function(self)
		C_Timer.After(6, function()
			if NW:Try() then self:UnregisterAllEvents() end
		end)
	end)
end

HUI:RegisterCommand("novedades", L["ver las novedades de la última versión"], function() NW:Open() end)
