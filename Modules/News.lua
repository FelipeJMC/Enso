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

NW.VERSION = "1.7.0"

local CF = HUI.modules.Config
local U = CF.ui
local HB = U.HB

-- Cada una con su botón para ir a verla
NW.ITEMS = {
	{ title = L["Placas que dicen a quién ir"], text = L["En mazmorras, un color para lanzadores y otro para jefes y tenientes. Si hay que cortar, la barra se tiñe."],
		button = L["Abrir"], run = function() HUI:ToggleConfig("NAMEPLATES") end },
	{ title = L["Teclas más fáciles"], text = L["Ves todas tus barras con su tecla. Haz clic en un botón y pulsa la que quieras."],
		button = L["Abrir"], run = function() HUI:ToggleConfig("KEYBINDS") end },
	{ title = L["Comparte tu perfil completo"], text = L["Un solo texto lleva estilo, posiciones, marcos, placas y misiones."],
		button = L["Abrir"], run = function()
			HUI:ToggleConfig("PROFILES")
			CF:SelectTab(CF.pages.PROFILES, 2)
		end },
	{ title = L["Pantalla de descanso"], text = L["Al quedarte ausente, tu personaje, la hora y lo que tienes pendiente."],
		button = L["Verla"], run = function() ns.Rest:Open(true, function() NW:Open() end) end },
}
NW.CHANGES = {
	L["Placas: color propio para lanzadores y para jefes y tenientes, y la barra se tiñe mientras lanzan algo que se puede cortar, con otro color si es urgente."],
	L["Tus buffs y debuffs, en tu marco o en un panel aparte que mueves y cambias de tamaño (UNIT FRAMES, BUFFS Y DEBUFFS)."],
	L["Página de teclas nueva: icono y tecla de cada botón, teclas libres a mano y deshacer. Si una tecla ya la usa otra cosa, te lo dice antes de cambiarla."],
	L["Teclas para todos tus personajes o solo para este."],
	L["Perfil completo en un texto, por partes. Antes de importar se guarda una copia de lo tuyo. Los textos de versiones anteriores siguen valiendo."],
	L["Los perfiles con nombre guardan también el círculo, la zona de juego y los módulos encendidos."],
	L["Pantalla de descanso al quedarte ausente. Se apaga en la configuración, en MODULES."],
	L["Esta ventana, una vez por versión. Vuelve a abrirla con /enso novedades."],
	L["Fuera lo que ya no hacía falta: el botón «BARRA 3» y el registro temporal de las barras."],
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
