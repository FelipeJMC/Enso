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

NW.VERSION = "1.8.0"

local CF = HUI.modules.Config
local U = CF.ui
local HB = U.HB

-- Cada una con su botón para ir a verla
local function Workshop(tab) if ns.Workshop then ns.Workshop:Open(tab) end end
NW.ITEMS = {
	{ title = L["Desencanta en cadena"], text = L["Tus verdes en una lista y un solo botón o tecla: cada pulsación hace uno y prepara el siguiente."],
		button = L["Abrir"], run = function() Workshop("dis") end },
	{ title = L["Cola de recetas"], text = L["Pon varias recetas seguidas y mira qué materiales faltan y qué personaje los tiene."],
		button = L["Abrir"], run = function() Workshop("queue") end },
	{ title = L["Avisos de tus profesiones"], text = L["Topes de habilidad, concentración, conocimiento de la semana y recetas listas otra vez."],
		button = L["Abrir"], run = function() Workshop("notes") end },
	{ title = L["Comandos en español e inglés"], text = L["Cada comando tiene los dos nombres y valen en cualquier cliente. La lista está en HELP."],
		button = L["Abrir"], run = function() HUI:ToggleConfig("HELP") end },
}
NW.CHANGES = {
	L["Taller de profesiones: se abre con el martillo de las bolsas, con /enso taller o con una tecla. El botón, la tecla y la rueda encima del botón hacen el siguiente paso."],
	L["Desencantar: filtros de calidad, nivel de objeto y ligado. Nunca toca lo protegido, lo fijado ni lo de un conjunto, y aparta lo que podría servirte."],
	L["Retail: moler y prospectar un montón entero por pulsación."],
	L["Cola de recetas: «Añadir a la cola» debajo de la ventana de profesión. Dice qué falta y dónde lo tienes, y busca los materiales en la subasta. Nunca compra."],
	L["Forever: un botón saca del banco los materiales que faltan."],
	L["Avisos de profesiones, también de las reutilizaciones de tus otros personajes. Se apagan en el propio taller."],
	L["Todos los comandos tienen nombre en español y en inglés."],
}

local W, H, PAD = 640, 608, 26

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
	list:SetSize(w, 330)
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
	all:SetSize(w, 438)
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
