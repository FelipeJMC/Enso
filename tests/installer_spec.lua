local T = ...
local stub, test, eq = T.stub, T.test, T.eq

local function near(got, want, what)
	if type(got) ~= "number" or math.abs(got - want) > 0.001 then
		error(("%s: esperaba %s, llegó %s"):format(what, tostring(want), tostring(got)), 2)
	end
end

---------------------------------------------------------------------------
-- Locale.lua, Setup.lua y Modules/Installer.lua de verdad en un entorno
-- propio. HUI solo tiene lo que el instalador usa de Core / Widgets / Style:
-- si llama a algo que no está aquí, la prueba falla.
---------------------------------------------------------------------------
local SPECS = {
	{ 65, "Sagrado", "HEALER" }, { 66, "Protección", "TANK" }, { 70, "Reprensión", "DAMAGER" },
}

local function new(opts)
	opts = opts or {}
	local env = setmetatable({}, { __index = _G })
	env._G = env
	env.C_Timer = stub.timers()
	env.combat = opts.combat or false
	env.InCombatLockdown = function() return env.combat end
	env.time = function() return 1234 end
	env.log, env.frames = {}, {}
	-- como el juego (2026-12-29): en el clic que toca las barras no deja recargar
	env.ReloadUI = function() env.log[#env.log + 1] = env.spent and "BLOQUEADO" or "ReloadUI" end
	env.GetLocale = function() return opts.locale or "esES" end
	env.EnsoDB = opts.db or { style = {} }
	env.EnsoDB.style = env.EnsoDB.style or {}
	env.EnsoDB.plates = env.EnsoDB.plates or { enabled = false }
	env.GetPhysicalScreenSize = function() return opts.w or 1920, opts.h or 1080 end
	env.GetBuildInfo = function() return "12.0.5" end
	env.UnitClass = function() return "Paladín", "PALADIN" end
	env.GetCVar = function() return "1" end
	env.GetNumSpecializations = function() return #SPECS end
	env.GetSpecialization = function() return opts.spec or 1 end
	env.GetSpecializationInfo = function(i)
		local s = SPECS[i]
		if s then return s[1], s[2], "", 0, s[3] end
	end
	env.UnitName, env.GetRealmName = function() return "Uno" end, function() return "Reino" end
	-- barras: las encendidas y los hechizos de cada una (opts.bars = { 12, 12, … })
	local SLOT = { 1, 61, 49, 25, 37, 145, 157, 169 }
	env.toggles = opts.toggles or { true, true, true, true, true, false, false, true } -- la 9.ª es del juego
	env.HasAction = function(s)
		for n, a in ipairs(SLOT) do if s >= a and s < a + ((opts.bars or {})[n] or 0) then return true end end
		return false
	end
	env.GetActionBarToggles = function() return unpack(env.toggles) end
	env.SetActionBarToggles = function(...)
		env.spent = true
		if opts.noToggles then error("bloqueado") end
		env.log[#env.log + 1] = "SetActionBarToggles"
		env.toggles = { ... }
	end
	env.C_AddOns = { IsAddOnLoaded = function(n) return n == opts.other end, GetAddOnMetadata = function() end }
	env.UISpecialFrames = {}
	env.date = os.date
	env.errors = {}
	env.geterrorhandler = function() return function(e) env.errors[#env.errors + 1] = e end end
	env.StaticPopupDialogs = {}
	env.StaticPopup_Show = function(name, arg) env.popup = { name = name, arg = arg } end
	-- los marcos con nombre quedan en el entorno global, como en WoW
	env.CreateFrame = function(kind, name, parent)
		local f = stub.CreateFrame(kind, name, parent)
		env.frames[#env.frames + 1] = f
		if name then
			env[name] = f
			f.SetScale = function(self, s) self.scale = s end
		end
		return f
	end
	env.UIParent = stub.CreateFrame("Frame")
	env.UIParent:SetSize(opts.uiW or 1920, opts.uiH or 1080)

	local ns = {}
	local function load(path)
		local chunk = assert(loadfile(stub.root .. path))
		setfenv(chunk, env)
		chunk("Enso", ns)
	end
	load("Locale.lua")

	local HUI = {
		db = env.EnsoDB, char = opts.char or { before = { noLayout = true } }, modules = {}, media = { path = "P\\", white = "W", font = "F" },
		GAME_SCALE_MIN = 0.40, GAME_SCALE_MAX = 1.15, IS_FOREVER = opts.forever and true or false,
		layoutName = opts.layout or "A", gameScale = opts.gameScale or 0.64, sounds = 0,
	}
	ns.HUI = HUI
	function HUI:NewModule(name) local m = { name = name } self.modules[name] = m return m end
	function HUI:Sound() self.sounds = self.sounds + 1 end
	function HUI:Slice(tex, file) tex.slice = file end
	function HUI:GetGameScale() return self.gameScale end
	function HUI:PlayerSpecName() return opts.tree or SPECS[opts.spec or 1][2] end
	function HUI:CreateLogo(parent, size)
		local f = env.CreateFrame("Frame", nil, parent)
		f:SetSize(size, size)
		f.base, f.acc = f:CreateTexture(), f:CreateTexture()
		return f
	end
	-- vistas previas del selector de estilo (Config.lua): se anota a quién dibujan
	HUI.previews = {}
	HUI.modules.Config = { LOOK_PREVIEWS = {
		MINIMAL = function(stage) HUI.previews.MINIMAL = stage end,
		ALEGRE = function(stage) HUI.previews.ALEGRE = stage end,
	} }
	HUI.modules.Plates = { Blocker = function() end, TurnOn = function()
		HUI.db.plates.enabled, HUI.db.plates.asked = true, true
	end }
	HUI.printed, HUI.commands = {}, {}
	function HUI:Print(s) self.printed[#self.printed + 1] = s end
	function HUI:SafeRegister(f, ...) for _, e in ipairs({ ... }) do f:RegisterEvent(e) end end
	function HUI.IsHUILayout(n) return n:sub(1, 5) == "Enso " end
	function HUI:RegisterCommand(cmd, help, func) self.commands[cmd] = { help = help, func = func } end
	function HUI:LookKey(v) return v or "MINIMAL" end
	-- como el de Style.lua: apunta lo que había escrito en ese momento
	function HUI:SetLook(look, noReload)
		env.log[#env.log + 1] = "SetLook " .. look .. " " .. tostring(noReload)
		self.atSetLook = { uiScale = self.db.style.uiScale, lang = self.db.lang }
		local changed = self.db.style.look ~= look
		self.db.style.look = look
		-- cambiar de estilo trae los diseños de su perfil
		if self.swapLayouts then self.db.layouts = self.swapLayouts end
		return changed
	end
	function HUI:SetGameScale(v)
		env.log[#env.log + 1] = "SetGameScale " .. v
		self.gameScale = v
		return true
	end
	load("Modules/PlateCore.lua")
	load("Setup.lua")
	load("Before.lua")
	load("Modules/BarCensus.lua")
	load("Modules/Installer.lua")
	load("Modules/BeforeUI.lua")
	HUI.realApplyGameOpts = HUI.ApplyGameOpts
	function HUI:SetLayout(name) env.log[#env.log + 1] = "SetLayout " .. name self.layoutName = name end
	function HUI:ApplyGameOpts(o)
		env.log[#env.log + 1] = "ApplyGameOpts"
		self.opts = o
		return { applied = { "bars", "chat" }, notes = { "nota de barras" } }
	end
	function HUI:ApplyRoleTemplates(role) env.log[#env.log + 1] = "ApplyRoleTemplates " .. role end
	HUI.modules.Config.ShowLookPicker = function() env.log[#env.log + 1] = "ShowLookPicker" end
	return HUI.modules.Installer, HUI, env, ns
end

local function click(b) b.scripts.OnClick(b) end
-- «Recargar» en la ventana de recarga: otro clic
local function reload(env)
	eq(env.popup and env.popup.name, "ENSO_RELOAD", "pide recargar")
	env.popup, env.spent = nil, nil
	env.StaticPopupDialogs.ENSO_RELOAD.OnAccept()
end

-- Busca, entre los descendientes de un marco, un texto con ese contenido
local function findText(f, text, seen)
	seen = seen or {}
	if type(f) ~= "table" or seen[f] then return false end
	seen[f] = true
	if f.kind == "FontString" and f.text == text then return true end
	for _, c in ipairs(f.children or {}) do
		if findText(c, text, seen) then return true end
	end
	return false
end

test("instalador: abre la ventana y va al paso pedido", function()
	local IN, _, env = new()
	IN:Open()
	assert(IN.win, "sin ventana")
	eq(env.Enso_Installer, IN.win, "marco Enso_Installer")
	eq(IN.win:IsShown(), true, "visible")
	eq(IN.state.step, 1, "paso inicial")
	eq(IN.pages[1]:IsShown(), true, "página 1")
	IN:Go(3)
	eq(IN.state.step, 3, "paso 3")
	eq(IN.pages[3]:IsShown(), true, "página 3")
	eq(IN.pages[1]:IsShown(), false, "página 1 oculta")
	-- la cabecera salta a cualquier paso
	click(IN.tabs[5])
	eq(IN.state.step, 5, "pestaña 5")
	IN:Go(9)
	eq(IN.state.step, 7, "como mucho el 7")
	IN:Go(0)
	eq(IN.state.step, 1, "como poco el 1")
	-- en la lista de Esc de Blizzard
	eq(env.UISpecialFrames[1], "Enso_Installer", "UISpecialFrames")
end)

test("instalador: SIGUIENTE recorre los pasos y en el 7 llama a onFinish", function()
	local IN = new()
	local got
	IN.onFinish = function(state) got = state end
	IN:Open()
	eq(IN.back:IsShown(), false, "sin ATRÁS en el paso 1")
	eq(IN.next.text:GetText(), "EMPEZAR", "texto del paso 1")
	for want = 2, 7 do
		click(IN.next)
		eq(IN.state.step, want, "paso")
	end
	eq(IN.back:IsShown(), true, "ATRÁS desde el paso 2")
	eq(IN.next.text:GetText(), "RECARGAR LA INTERFAZ", "texto del paso 7")
	eq(got, nil, "aún no")
	click(IN.next)
	eq(got, IN.state, "onFinish con el estado")
	click(IN.back)
	eq(IN.state.step, 6, "ATRÁS")
end)

test("instalador: la ventana cabe en pantallas pequeñas", function()
	local IN = new({ uiW = 1366, uiH = 768 })
	assert(IN:FitScale(1366, 768) <= (768 - 80) / 760, "1366×768")
	eq(IN:FitScale(1920, 1080), 1, "1920×1080")
	eq(IN:FitScale(2560, 1440), 1, "nunca más grande")
	IN:Open()
	near(IN.win.scale, (768 - 80) / 760, "escala aplicada al abrir")
	assert(IN.win.scale * 760 <= 768 - 80 + 0.001, "alto")
	assert(IN.win.scale * 1040 <= 1366 - 80 + 0.001, "ancho")
end)

test("instalador: tarjeta de pantalla → escala recomendada", function()
	local IN = new()
	IN:Open()
	eq(IN.state.res, "1080", "detectada")
	IN:Go(3)
	local cards = {}
	for _, b in ipairs(IN.resCards) do
		if b:IsShown() then cards[b.card.id] = b end
	end
	click(cards["1440"])
	eq(IN.state.res, "1440", "res")
	near(IN.state.gs, 0.533, "1440")
	eq(IN.view:GetHeight(), 270, "vista 16:9")
	click(cards["4k"])
	near(IN.state.gs, 0.711, "4K")
	-- el control vuelve a la recomendada aunque se hubiera movido
	IN:SetGs(0.9)
	near(IN.state.gs, 0.9, "movida a mano")
	click(cards["4k"])
	near(IN.state.gs, 0.711, "4K otra vez")
	click(cards["uw"])
	eq(IN.view:GetHeight(), 206, "vista 21:9")
	near(IN.state.gs, 0.533, "ultrapanorámica")
end)

test("instalador: pantalla fuera de la lista → una tarjeta más", function()
	local IN = new({ w = 1366, h = 768 })
	IN:Open()
	eq(IN.state.res, "custom", "detectada")
	local shown = 0
	for _, b in ipairs(IN.resCards) do if b:IsShown() then shown = shown + 1 end end
	eq(shown, 6, "tarjetas")
	eq(IN.resCards[6].name:GetText(), "1366 × 768", "nombre")
end)

test("instalador: English cambia el idioma y los textos de la ventana", function()
	local IN, _, _, ns = new()
	IN:Open()
	eq(IN.pages[1].title:GetText(), "Bienvenido a Enso", "título en español")
	local en
	for _, b in ipairs(IN.langButtons) do if b.key == "en" then en = b end end
	click(en)
	eq(ns.LANG, "en", "LANG")
	eq(IN.state.lang, "en", "estado")
	eq(IN.pages[1].title:GetText(), "Welcome to Enso", "título en inglés")
	eq(IN.next.text:GetText(), "START", "pie en inglés")
	eq(IN.tabs[2].text:GetText(), "Style", "cabecera en inglés")
	-- Automático lleva el nombre del idioma detectado
	local auto = IN.langButtons[1]
	eq(auto.key, "auto", "primer botón")
	eq(auto.text:GetText(), "Automatic · Español", "automático con el detectado")
	click(auto)
	eq(IN.state.lang, nil, "automático = nil")
	eq(ns.LANG, "es", "vuelve al del cliente")
	-- cerrar sin terminar devuelve el idioma guardado
	click(en)
	IN:Close()
	eq(ns.LANG, "es", "idioma guardado tras cerrar")
end)

test("instalador: arranca con los valores actuales del jugador", function()
	local IN = new({ db = { lang = "en", installDone = 1, roleAuto = false,
		style = { look = "ALEGRE", uiScale = 1.2 } }, layout = "B", gameScale = 0.75 })
	IN:Open()
	local s = IN.state
	eq(s.look, "ALEGRE", "estilo")
	eq(s.lang, "en", "idioma")
	near(s.gs, 0.75, "escala del juego")
	near(s.es, 1.2, "tamaño de paneles")
	eq(s.role, "HEAL", "rol del perfil activo")
	eq(s.auto, false, "automático apagado a mano")
	for _, k in ipairs({ "cdm", "chat", "anim", "combat" }) do eq(s.opts[k], true, k) end
end)

test("instalador: la primera vez, con los recomendados y el rol de la especialidad", function()
	local IN = new({ spec = 1, gameScale = 1, w = 2560, h = 1440 })
	IN:Open()
	local s = IN.state
	eq(s.look, "MINIMAL", "ZEN")
	eq(s.lang, nil, "automático")
	near(s.gs, 0.533, "recomendada")
	near(s.es, 1, "paneles")
	eq(s.role, "HEAL", "sagrado → sanador")
	eq(s.auto, true, "automático de serie")
end)

test("instalador: elegir POP cambia el aspecto de la ventana, no el resto", function()
	local IN, HUI = new()
	IN:Open()
	assert(HUI.previews.MINIMAL and HUI.previews.ALEGRE, "usa las vistas previas del selector")
	eq(IN.pal, IN.STYLES.MINIMAL, "ZEN al empezar")
	eq(IN.win.bgT.slice, "soft_fill.tga", "esquinas casi rectas")
	IN:Go(2)
	click(IN.lookCards[2])
	eq(IN.state.look, "ALEGRE", "estado")
	eq(IN.pal, IN.STYLES.ALEGRE, "paleta POP")
	eq(IN.win.bgT.slice, "round_fill.tga", "esquinas redondeadas")
	eq(HUI.db.style.look, nil, "no toca el estilo guardado")
end)

test("instalador: rol, cambio automático y especialidades", function()
	local IN = new()
	IN:Open()
	IN:Go(5)
	click(IN.roleCards[2])
	eq(IN.state.role, "HEAL", "sanador")
	click(IN.roleCards[1])
	eq(IN.state.role, "DPS", "dps")
	eq(IN.roleCards[2].specs:GetText(), "Sagrado", "especialidades del sanador")
	eq(IN.roleCards[1].specs:GetText(), "Protección, Reprensión", "especialidades de DPS / Tanque")
	eq(IN.state.auto, true, "marcado de serie")
	click(IN.autoSwitch)
	eq(IN.state.auto, false, "apagado")
end)

test("instalador: en Forever, el árbol con más puntos", function()
	local IN = new({ forever = true, tree = "Sagrado" })
	IN:Open()
	eq(IN.roleCards[2].specs:GetText(), "Sagrado", "árbol sanador")
	eq(IN.roleCards[1].specs:GetText(), "", "nada en DPS")
end)

test("instalador: una casilla por ajuste visible, todas marcadas", function()
	local IN, HUI = new()
	IN:Open()
	eq(#IN.optChecks, #HUI:VisibleGameOpts(), "Retail")
	for _, c in ipairs(IN.optChecks) do eq(IN.state.opts[c.key], true, c.key) end
	click(IN.optChecks[1])
	eq(IN.state.opts[IN.optChecks[1].key], false, "desmarcada")
	local F = new({ forever = true })
	F:Open()
	eq(#F.optChecks, 4, "Forever sin el gestor de reutilizaciones")
	for _, c in ipairs(F.optChecks) do assert(c.key ~= "cdm", "cdm en Forever") end
end)

test("instalador: Esc pregunta antes de saltar", function()
	local IN, _, env = new()
	local skipped = 0
	IN.onSkip = function() skipped = skipped + 1 end
	IN:Open()
	-- Esc: Blizzard oculta la ventana; vuelve y pregunta
	IN.win:Hide()
	IN.win.scripts.OnHide(IN.win)
	env.C_Timer.fire()
	eq(IN.win:IsShown(), true, "vuelve")
	eq(IN.confirm:IsShown(), true, "pregunta")
	click(IN.confirmNo)
	eq(IN.confirm:IsShown(), false, "seguir")
	eq(skipped, 0, "no salta")
	IN.win:Hide()
	IN.win.scripts.OnHide(IN.win)
	env.C_Timer.fire()
	click(IN.confirmYes)
	eq(skipped, 1, "salta")
	eq(IN.win:IsShown(), false, "cerrada")
	-- cerrar a propósito no vuelve a abrir
	IN.win.scripts.OnHide(IN.win)
	env.C_Timer.fire()
	eq(IN.win:IsShown(), false, "sigue cerrada")
end)

test("instalador: el enlace Saltar llama a onSkip y cierra", function()
	local IN = new()
	local skipped = 0
	IN.onSkip = function() skipped = skipped + 1 end
	IN:Open()
	click(IN.skip)
	eq(skipped, 1, "onSkip")
	eq(IN.win:IsShown(), false, "cerrada")
end)

test("instalador: resumen del paso Listo", function()
	local IN = new({ spec = 3 })
	IN:Open()
	click(IN.optChecks[1])
	IN:Go(7)
	local p = IN.pages[7]
	assert(findText(p, "ZEN"), "estilo")
	assert(findText(p, "4 de 5 aplicados"), "ajustes")
	assert(findText(p, "DPS / Tanque · cambia con la especialización"), "diseño")
end)

test("instalador: textos de tablas con su inglés", function()
	local IN, _, _, ns = new()
	ns.SetLang("en")
	local L = ns.L
	local SAME = { Chat = true, Player = true, Target = true, Cooldowns = true, [""] = true }
	local keys = {}
	for _, k in ipairs(IN.STEPS) do keys[#keys + 1] = k end
	for _, k in pairs(IN.RES_NOTES) do keys[#keys + 1] = k end
	for _, k in pairs(IN.LOOK_DESC) do keys[#keys + 1] = k end
	for _, k in pairs(IN.ROLE_DESC) do keys[#keys + 1] = k end
	for _, set in pairs(IN.BLOCKS) do
		for _, b in ipairs(set) do keys[#keys + 1] = b[5] end
	end
	for _, k in ipairs(keys) do
		if not SAME[k] then assert(L[k] ~= k, "sin inglés: " .. k) end
	end
end)

test("instalador: Config expone las vistas previas y el TOC carga el módulo tras Config", function()
	local src = assert(io.open(stub.root .. "Modules/Config.lua")):read("*a")
	assert(src:find("CF.LOOK_PREVIEWS = { MINIMAL = PreviewMinimal, ALEGRE = PreviewAlegre }", 1, true),
		"falta CF.LOOK_PREVIEWS")
	local toc = assert(io.open(stub.root .. "Enso.toc")):read("*a")
	local a = toc:find("Modules\\Config.lua", 1, true)
	local b = toc:find("Modules\\Installer.lua", 1, true)
	assert(a and b and b > a, "Installer.lua tras Config.lua en el TOC")
end)

---------------------------------------------------------------------------
-- Aplicar, saltar, primera entrada y restaurar
---------------------------------------------------------------------------
local function layouts(x)
	local function prof() return { positions = { party = { "TOP", "TOP", x, 0 } }, scales = {}, alphas = {}, hidden = {} } end
	return { A = prof(), B = prof(), C = prof() }
end

local function logged(env, what)
	local n, at = 0, nil
	for i, l in ipairs(env.log) do
		if l:sub(1, #what) == what then n, at = n + 1, at or i end
	end
	return n, at
end

local function finish(IN, set)
	IN:Open()
	for k, v in pairs(set or {}) do IN.state[k] = v end
	IN:Go(7)
	click(IN.next)
end

-- RESTAURAR y «sí» en la pregunta
local function restore(IN, env)
	env.popup = nil
	IN:Restore()
	if env.popup then env.StaticPopupDialogs[env.popup.name].OnAccept() end
end

local function fire(env, event)
	for _, f in ipairs(env.frames) do
		if f.events and f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event) end
	end
end

test("instalador: aplicar la primera vez guarda todo y recarga una vez, sin copia", function()
	local IN, HUI, env = new()
	HUI.db.layouts = layouts(10)
	for _, p in pairs(HUI.db.layouts) do p.positions = {} end
	finish(IN, { lang = "en", look = "ALEGRE", gs = 0.7, es = 1.1, role = "HEAL", auto = true })
	local db = HUI.db
	eq(db.installBackup, nil, "sin copia")
	local _, look = logged(env, "SetLook ALEGRE true")
	local _, scale = logged(env, "SetGameScale 0.7")
	assert(look and scale and look < scale, "SetLook antes de la escala")
	eq(HUI.atSetLook.uiScale, nil, "uiScale se escribe después de SetLook")
	eq(db.style.uiScale, 1.1, "tamaño de paneles")
	eq(db.lang, "en", "idioma")
	eq(db.roleAuto, true, "automático")
	eq(db.installDone, 1, "terminado")
	eq(db.installPending.role, "HEAL", "rol pendiente")
	eq(db.installPending.opts.chat, true, "casillas")
	eq(logged(env, "ReloadUI"), 1, "una recarga")
	eq(env.log[#env.log], "ReloadUI", "la recarga, al final")
	eq(logged(env, "ApplyRoleTemplates"), 0, "las plantillas, tras recargar")
end)

test("instalador: quien ya lo tenía recibe la copia antes de cambiar nada", function()
	for name, db in pairs({
		["ya terminado"] = { installDone = 1, style = { uiScale = 0.9 } },
		["jugador de antes, sin instalador"] = { style = { look = "MINIMAL", uiScale = 0.9 } },
	}) do
		db.layouts, db.layout = layouts(10), "A"
		local IN, HUI = new({ db = db })
		HUI.swapLayouts = layouts(999)
		finish(IN, { look = "ALEGRE", es = 1.2 })
		local b = assert(HUI.db.installBackup, name .. ": sin copia")
		eq(b.layouts.B.positions.party[3], 10, name .. ": posiciones previas")
		eq(b.uiScale, 0.9, name .. ": tamaño previo")
		eq(b.gameScale, 0.64, name .. ": escala previa")
		eq(b.roleAuto, nil, name .. ": automático previo")
	end
end)

test("instalador: aplicar en combate no toca nada", function()
	local IN, HUI, env = new()
	IN:Open()
	env.combat = true
	IN:Go(7)
	click(IN.next)
	eq(#env.log, 0, "nada")
	eq(HUI.db.installPending, nil, "sin pendiente")
	eq(IN.win:IsShown(), true, "sigue abierto")
	eq(#HUI.printed, 1, "aviso")
end)

test("instalador: tras recargar en combate espera y aplica una sola vez", function()
	local IN, HUI, env = new({ combat = true,
		db = { style = { look = "MINIMAL" }, installDone = 1, installPending = { role = "HEAL", opts = { bars = true } } } })
	HUI.isMinimal = true
	IN:Enable()
	fire(env, "PLAYER_ENTERING_WORLD")
	env.C_Timer.fire()
	eq(#env.log, 0, "en combate, nada")
	env.combat = false
	fire(env, "PLAYER_REGEN_ENABLED")
	fire(env, "PLAYER_REGEN_ENABLED")
	fire(env, "PLAYER_ENTERING_WORLD")
	env.C_Timer.fire()
	eq(logged(env, "ApplyGameOpts"), 1, "ajustes")
	eq(logged(env, "ApplyRoleTemplates HEAL"), 1, "plantillas")
	eq(HUI.opts.bars, true, "casillas elegidas")
	eq(HUI.db.installPending, nil, "sin pendiente")
	eq(HUI.db.minimalArranged, 3, "la distribución de serie no la pisa")
	eq(HUI.db.minimalPetSpot, 1, "ni la mascota")
	assert(table.concat(HUI.printed, "\n"):find("nota de barras", 1, true), "notas en el chat")
end)

test("instalador: saltar sin estilo deja ZEN; con estilo no toca", function()
	local IN, HUI, env = new()
	HUI.look = "MINIMAL" -- lo que ya se ve sin haber elegido
	IN:Open()
	click(IN.skip)
	eq(logged(env, "SetLook MINIMAL true"), 1, "ZEN")
	eq(HUI.db.installDone, 1, "terminado")
	eq(logged(env, "ReloadUI"), 1, "recarga")
	local IN3, HUI3, env3 = new({ db = { style = { look = "ALEGRE" } } })
	IN3:Open()
	click(IN3.skip)
	eq(#env3.log, 0, "con estilo, nada")
	eq(HUI3.db.installDone, nil, "sin marcar")
end)

test("instalador: saltar en combate no toca nada y sigue abierto", function()
	local IN, HUI, env = new()
	IN:Open()
	env.combat = true
	click(IN.skip)
	eq(#env.log, 0, "nada") eq(HUI.db.installDone, nil, "sin terminar") eq(IN.win:IsShown(), true, "abierto")
end)

test("instalador: en la primera entrada sale solo, fuera de combate", function()
	local IN, _, env = new({ combat = true })
	IN:Enable()
	fire(env, "PLAYER_ENTERING_WORLD")
	eq(env.C_Timer.list[1].delay, 2.5, "a los 2,5 s")
	env.C_Timer.fire()
	eq(IN.win, nil, "en combate espera")
	env.combat = false
	fire(env, "PLAYER_REGEN_ENABLED")
	eq(IN.win:IsShown(), true, "instalador")
	eq(logged(env, "ShowLookPicker"), 0, "no el selector")
	local IN2, _, env2 = new({ db = { style = { look = "ALEGRE" } } })
	IN2:Enable()
	fire(env2, "PLAYER_ENTERING_WORLD")
	env2.C_Timer.fire()
	eq(IN2.win, nil, "con estilo no sale")
	local src = assert(io.open(stub.root .. "Modules/Config.lua")):read("*a")
	assert(not src:find("InCombatLockdown() then CF:ShowLookPicker()", 1, true), "Config sigue abriendo el selector")
end)

test("instalador: /enso install", function()
	local IN, HUI = new()
	HUI.commands.install.func()
	eq(IN.win:IsShown(), true, "abierto")
end)

test("instalador: RESTAURAR devuelve estilo, diseños y automático, y recarga", function()
	local IN, HUI, env = new({ db = { style = { look = "MINIMAL", uiScale = 0.9 }, layouts = layouts(10) } })
	finish(IN, { look = "ALEGRE", auto = true })
	env.log = {}
	HUI.db.layouts.B.positions.party[3] = 500
	env.combat = true
	restore(IN, env)
	eq(#env.log, 0, "en combate, nada")
	env.combat = false
	restore(IN, env)
	eq(logged(env, "SetLook MINIMAL true"), 1, "vuelve el estilo")
	eq(HUI.db.layouts.B.positions.party[3], 10, "B")
	eq(HUI.db.style.uiScale, 0.9, "tamaño")
	eq(HUI.db.roleAuto, nil, "automático como estaba")
	eq(HUI.db.installPending, nil, "nada pendiente")
	eq(env.log[#env.log], "ReloadUI", "recarga")
	env.log = {}
	HUI.db.installBackup = nil
	restore(IN, env)
	eq(#env.log, 0, "sin copia, nada")
end)

test("instalador: el botón de restaurar del paso Listo solo sale si hay copia", function()
	local IN, HUI = new()
	IN:Open()
	IN:Go(7)
	eq(IN.restore:IsShown(), false, "sin copia")
	HUI.db.installBackup = {}
	IN:Go(7)
	eq(IN.restore:IsShown(), true, "con copia")
end)

test("instalador: RESTAURAR devuelve también los diseños del estilo elegido", function()
	local function pos(set, role) return set[role].positions.party[3] end
	local pop = layouts(20)
	pop.B.positions.party[3] = 21
	local IN, HUI, env = new({ db = { style = { look = "MINIMAL" }, layouts = layouts(10), layout = "A",
		lookProfiles = { ALEGRE = { layouts = pop, layout = "B" } } } })
	-- como Style.lua: guarda el perfil del estilo que se deja y trae el otro
	local function copy(v)
		if type(v) ~= "table" then return v end
		local t = {}
		for k, x in pairs(v) do t[k] = copy(x) end
		return t
	end
	function HUI:SetLook(look)
		local db = self.db
		if db.style.look == look then return false end
		db.lookProfiles[db.style.look] = { layouts = copy(db.layouts), layout = db.layout }
		local p = db.lookProfiles[look]
		if p then db.layouts, db.layout = copy(p.layouts), p.layout end
		db.style.look = look
		return true
	end
	finish(IN, { look = "ALEGRE" })
	-- tras recargar, las plantillas pisan A y B del estilo nuevo
	for _, role in ipairs({ "A", "B" }) do HUI.db.layouts[role].positions.party[3] = 777 end
	restore(IN, env)
	eq(HUI.db.style.look, "MINIMAL", "estilo")
	eq(pos(HUI.db.layouts, "A"), 10, "ZEN A")
	local p = HUI.db.lookProfiles.ALEGRE
	eq(pos(p.layouts, "A"), 20, "POP A")
	eq(pos(p.layouts, "B"), 21, "POP B")
	eq(p.layout, "B", "perfil activo de POP")
	eq(logged(env, "ReloadUI"), 2, "recargas")
	-- la copia no se gasta: cambiar el perfil repuesto no la toca
	p.layouts.A.positions.party[3] = 999
	eq(pos(HUI.db.installBackup.target.layouts, "A"), 20, "copia aparte")
end)

---------------------------------------------------------------------------
-- Revisión final
---------------------------------------------------------------------------
local function pending(opts)
	opts = opts or {}
	local db = { style = { look = "MINIMAL" }, installDone = 1, roleAuto = opts.auto, layouts = layouts(10),
		installPending = { role = opts.role or "DPS", opts = opts.opts or { bars = true } } }
	return new({ db = db })
end

local function chat(HUI) return table.concat(HUI.printed, "\n") end

test("instalador: un ajuste que falla no tumba las plantillas y sale en el resumen", function()
	local IN, HUI, env = pending({ opts = { anim = true, combat = true } })
	HUI.ApplyGameOpts = HUI.realApplyGameOpts
	function HUI:AnimCfg() error("boom anim") end
	IN:ApplyPending()
	eq(logged(env, "ApplyRoleTemplates DPS"), 1, "plantillas")
	eq(HUI.db.installPending, nil, "sin pendiente")
	assert(chat(HUI):find("No se pudo aplicar el ajuste: Animaciones agua y tinta", 1, true), "fallo en el chat")
	assert(chat(HUI):find("Ajustes del juego aplicados: 1.", 1, true), "el otro sí")
	assert(env.errors[1]:find("boom anim", 1, true), "al manejador de errores")
end)

test("instalador: si las plantillas fallan queda pendiente y solo ellas se reintentan", function()
	local IN, HUI, env = pending()
	local real = HUI.ApplyRoleTemplates
	function HUI:ApplyRoleTemplates() error("boom plantillas") end
	IN:ApplyPending()
	assert(HUI.db.installPending, "sigue pendiente")
	assert(chat(HUI):find("No se pudieron colocar los diseños", 1, true), "fallo en el chat")
	assert(not chat(HUI):find("Instalador terminado", 1, true), "no se da por terminado")
	assert(env.errors[1]:find("boom plantillas", 1, true), "al manejador de errores")
	HUI.ApplyRoleTemplates = real
	IN:ApplyPending()
	IN:ApplyPending()
	eq(logged(env, "ApplyRoleTemplates DPS"), 1, "plantillas una vez")
	eq(logged(env, "ApplyGameOpts"), 1, "los ajustes no se repiten")
	eq(HUI.db.installPending, nil, "sin pendiente")
end)

test("instalador: con automático, tras aplicar manda la especialización", function()
	local IN, HUI, env = pending({ role = "DPS", auto = true })
	IN:ApplyPending()
	local _, apply = logged(env, "ApplyRoleTemplates")
	local n, switch = logged(env, "SetLayout B")
	eq(n, 1, "cambia al del sanador")
	assert(switch > apply, "después de las plantillas")
end)

test("instalador: RESTAURAR pregunta antes, con la fecha de la copia", function()
	local IN, HUI, env = new({ db = { style = { look = "MINIMAL" }, layouts = layouts(10) } })
	finish(IN, {})
	env.log = {}
	HUI.db.layouts.A.positions.party[3] = 500
	IN:Restore()
	eq(env.popup.name, "ENSO_RESTORE", "pregunta")
	eq(env.popup.arg, os.date("%d/%m %H:%M", 1234), "fecha")
	eq(#env.log, 0, "sin recargar")
	eq(HUI.db.layouts.A.positions.party[3], 500, "sin tocar")
	env.StaticPopupDialogs.ENSO_RESTORE.OnAccept()
	eq(HUI.db.layouts.A.positions.party[3], 10, "restaurado")
	eq(env.log[#env.log], "ReloadUI", "recarga")
end)

test("instalador: sin estilo elegido pero con paneles colocados, también hay copia", function()
	for _, name in ipairs({ "A", "B" }) do
		local db = { style = {}, layouts = layouts(10), layout = "A" }
		db.layouts[name == "A" and "B" or "A"].positions = {}
		local IN, HUI = new({ db = db })
		finish(IN, {})
		local b = assert(HUI.db.installBackup, name .. ": sin copia")
		eq(b.layouts[name].positions.party[3], 10, name)
	end
end)

test("instalador: el automático apagado sigue apagado al reabrir", function()
	for name, c in pairs({
		["terminado, guardado como nil"] = { { installDone = 1 }, false },
		["sin instalador, apagado en la configuración"] = { { roleAuto = false }, false },
		["terminado y encendido"] = { { installDone = 1, roleAuto = true }, true },
		["primera vez"] = { {}, true },
	}) do
		c[1].style = {}
		local IN = new({ db = c[1] })
		IN:Open()
		eq(IN.state.auto, c[2], name)
	end
	local src = assert(io.open(stub.root .. "Modules/Config.lua")):read("*a")
	assert(not src:find("HUI.db.roleAuto = v or nil", 1, true), "Config guarda false, no nil")
end)

test("instalador: el tamaño de paneles solo se escribe si se cambia", function()
	local function open()
		local IN, HUI = new({ db = { style = { look = "MINIMAL", uiScale = 1.5 }, layouts = layouts(10) } })
		IN:Open()
		return IN, HUI
	end
	local IN, HUI = open()
	IN:Go(7)
	assert(findText(IN.pages[7], "1,50"), "el resumen dice el que queda")
	click(IN.next)
	eq(HUI.db.style.uiScale, 1.5, "sin tocar")
	IN, HUI = open()
	IN:SetEs(1.1)
	IN:Go(7)
	click(IN.next)
	eq(HUI.db.style.uiScale, 1.1, "cambiado")
end)

test("instalador: sin flechas que las fuentes no tienen, y siete pasos en la bienvenida", function()
	local src = assert(io.open(stub.root .. "Modules/Installer.lua")):read("*a")
	assert(not src:find("\226\134\146", 1, true), "queda una flecha en Installer.lua")
	assert(src:find("En siete pasos", 1, true), "bienvenida")
end)

test("instalador: Config no depende de que el módulo del instalador cargue", function()
	local src = assert(io.open(stub.root .. "Modules/Config.lua")):read("*a")
	assert(not src:find("HUI.modules.Installer:", 1, true), "llamada sin proteger")
end)

---------------------------------------------------------------------------
-- Placas de nombre (2026-12-27): una casilla más, que se decide al terminar
---------------------------------------------------------------------------
local function withPlates(o)
	o = o or {}
	local db = o.db or { style = {} }
	db.plates = o.plates or { enabled = false }
	local IN, HUI, env = new({ db = db })
	local PL = { Blocker = function() return o.blocker end }
	function PL:TurnOn() db.plates.enabled, db.plates.asked, self.live = true, true, true end
	HUI.modules.Plates = PL
	return IN, HUI, env, PL
end

test("instalador: placas marcadas; con otro addon, sin marcar", function()
	local IN = withPlates()
	IN:Open()
	eq(IN.state.opts.plates, true, "de serie")
	local B = withPlates({ blocker = "Plater" })
	B:Open()
	eq(B.state.opts.plates, false, "tiene otras")
	-- al volver a abrirlo manda lo que ya eligió
	local C = withPlates({ plates = { enabled = false, asked = true }, db = { style = { look = "MINIMAL" }, installDone = 1 } })
	C:Open()
	eq(C.state.opts.plates, false, "las apagó")
	local D = withPlates({ plates = { enabled = true, asked = true }, blocker = "Plater" })
	D:Open()
	eq(D.state.opts.plates, true, "las tenía encendidas")
end)
test("instalador: las placas quedan decididas antes de recargar", function()
	local IN, HUI = withPlates()
	IN:Open()
	IN.onFinish(IN.state)
	eq(HUI.db.plates.enabled, true, "encendidas") eq(HUI.db.plates.asked, true, "no se pregunta")
	local N, H2 = withPlates()
	N:Open()
	N:FlipOpt("plates")
	N.onFinish(N.state)
	eq(H2.db.plates.enabled, false, "apagadas") eq(H2.db.plates.asked, true, "no se pregunta")
	local B, H3 = withPlates({ blocker = "Plater" })
	B:Open()
	B.onFinish(B.state)
	eq(H3.db.plates.asked, nil, "tiene otras: se le preguntará si las quita")
end)
test("instalador: saltarlo deja las placas encendidas, salvo con otro addon", function()
	local IN, HUI = withPlates()
	IN:Open()
	IN.onSkip()
	eq(HUI.db.plates.enabled, true, "de serie") eq(HUI.db.plates.asked, true, "no se pregunta")
	local B, H2 = withPlates({ blocker = "Plater" })
	B:Open()
	B.onSkip()
	eq(H2.db.plates.enabled, false, "tiene otras")
end)
test("instalador: la casilla de placas cuenta como aplicada tras recargar", function()
	local _, HUI = withPlates({ plates = { enabled = true } })
	local r = HUI:realApplyGameOpts({ plates = true })
	eq(r.applied[1], "plates", "contada")
	eq(#r.notes, 0, "sin avisos")
end)

---------------------------------------------------------------------------
-- COPIA DE SEGURIDAD (Modules/BeforeUI.lua)
---------------------------------------------------------------------------
local function withBefore(db)
	db.before = { at = 1000, cvars = { useUiScale = "1", uiScale = "0.8", cooldownViewerEnabled = "1" }, layouts = {},
		chars = { ["Uno-Reino"] = "ready", ["Dos-Reino"] = "ready" } }
	local IN, HUI, env, ns = new({ db = db, char = { before = { at = 1000, cvars = {}, layout = { name = "Mi interfaz" },
		toggles = { true, true, false, true, false, false, false }, chat = { "General", "Registro" } } } })
	return HUI, env, ns.BeforeUI, ns, IN
end
test("copia de seguridad: dice qué hay guardado y pregunta antes de volver", function()
	local HUI, env, BU, ns = withBefore({ style = { look = "MINIMAL" }, installDone = 1 })
	local restored = 0
	ns.Before.Restore = function() restored = restored + 1 end
	HUI.commands.volver.func()
	eq(BU.win:IsShown(), true, "ventana")
	assert(findText(BU.win, "Tu interfaz de antes"), "título")
	assert(findText(BU.win, "Tu diseño «Mi interfaz», intacto: Enso trabaja en otro aparte"), "modo edición")
	assert(findText(BU.win, "4 encendidas"), "barras") assert(findText(BU.win, "0,80"), "escala")
	assert(findText(BU.win, "listo para volver"), "personajes")
	eq(BU.design:IsShown(), false, "sin copia del instalador")
	click(BU.main)
	eq(restored, 0, "pregunta") eq(env.popup.name, "ENSO_BEFORE", "aviso")
	env.StaticPopupDialogs.ENSO_BEFORE.OnAccept()
	eq(restored, 1, "tras aceptar")
end)
test("copia de seguridad: dormido ofrece despertar y dice quién falta", function()
	local HUI, _, BU, ns = withBefore({ style = { look = "MINIMAL" }, installDone = 1, off = true })
	HUI.db.before.chars["Uno-Reino"] = "done"
	local woke = 0
	ns.Before.Wake = function() woke = woke + 1 end
	HUI:OpenBefore()
	assert(findText(BU.win, "DESPERTAR ENSO"), "botón")
	assert(findText(BU.win, "falta entrar con él"), "Dos") assert(findText(BU.win, "ya está como antes"), "Uno")
	click(BU.main)
	eq(woke, 1, "despierta")
end)
test("copia de seguridad: recién instalado no hay nada que deshacer", function()
	local HUI, _, BU = withBefore({ style = {} })
	HUI:OpenBefore()
	eq(BU.main:IsShown(), false, "sin botón")
	assert(findText(BU.win, "Enso aún no ha cambiado nada: no hay nada que deshacer."), "lo dice")
end)
test("copia de seguridad: en la configuración siempre está el botón", function()
	local src = assert(io.open(stub.root .. "Modules/Config.lua")):read("*a")
	assert(src:find('L["COPIA DE SEGURIDAD"]', 1, true), "botón")
	assert(not src:find('L["RESTAURAR DISEÑO ANTERIOR"]', 1, true), "el otro va dentro de la ventana")
end)


---------------------------------------------------------------------------
-- Paso Barras (Instalador 2)
---------------------------------------------------------------------------
local SIX = { 12, 12, 10, 9, 6, 4, 0, 0 }
local function on(t)
	local out = {}
	for n = 1, 8 do if t[n] then out[#out + 1] = n end end
	return table.concat(out, ",")
end
test("instalador: el paso Barras parte de lo que se usa y avisa al quitar", function()
	local IN = new({ bars = SIX })
	IN:Open()
	IN:Go(4)
	local p = IN.pages[4]
	eq(p.count:GetText(), 6, "seis") eq(on(IN.state.bars), "1,2,3,4,5,6", "las que usa")
	assert(findText(p, "No pierdes ninguna barra con hechizos."), "tranquilo")
	click(IN.barLess)
	eq(p.count:GetText(), 5, "cinco")
	assert(findText(p, "Dejarán de verse: barra 6 (4 hechizos). Los hechizos no se borran."), "aviso")
	click(IN.barMore)
	eq(on(IN.state.bars), "1,2,3,4,5,6", "de vuelta")
	click(IN.barRows[8])
	eq(on(IN.state.bars), "1,2,3,4,5,6,8", "la 8 a mano")
	click(IN.barRows[1])
	eq(IN.state.bars[1], true, "la 1 no se quita")
	for _ = 1, 10 do IN:LessBars() end
	eq(on(IN.state.bars), "1", "como poco, una")
	for _ = 1, 10 do IN:MoreBars() end
	eq(p.count:GetText(), 8, "como mucho, ocho")
end)
test("instalador: una barra apagada con hechizos sale sin marcar y lo dice", function()
	local IN = new({ bars = { 12, 0, 0, 0, 0, 0, 5, 0 } })
	IN:Open()
	eq(on(IN.state.bars), "1", "solo la 1")
	eq(IN.barRows[7].was:GetText(), "apagada", "apagada") eq(IN.barRows[7].use:GetText(), "5 hechizos", "con hechizos")
end)
test("instalador: donde las tenía solo si se sabe", function()
	local IN, _, env = new({ bars = SIX })
	IN:Open()
	click(IN.barModes[2])
	eq(IN.state.barMode, "ENSO", "sin sitios no se puede")
	IN.state.census.bars[2].rect = { cx = 0.5, cy = 0.1, btn = 0.04 }
	click(IN.barModes[2])
	eq(IN.state.barMode, "SAME", "con sitio sí")
	IN.state.census.other = "Bartender4"
	IN:Refresh()
	IN:PickBarMode("SAME")
	eq(IN.state.barMode, "ENSO", "con otro addon, no")
	assert(findText(IN.pages[4], "Usas Bartender4: no se sabe dónde tenías cada barra, así que las ordena Enso."), "lo explica")
	assert(env, "")
end)
test("instalador: enciende las barras justo antes de recargar, sin apagar nada", function()
	local IN, HUI, env = new({ bars = SIX, toggles = { true, true, true, false, true, false, true, true } })
	IN:Open()
	IN:FlipBar(5) IN:FlipBar(8)
	IN:Go(7)
	click(IN.next)
	eq(env.log[#env.log], "SetActionBarToggles", "lo último de ese clic")
	reload(env)
	eq(env.log[#env.log], "ReloadUI", "recarga con el suyo") eq(logged(env, "BLOQUEADO"), 0, "sin acción bloqueada")
	eq(table.concat((function() local t = {} for i, v in ipairs(env.toggles) do t[i] = v and 1 or 0 end return t end)()), "11111011",
		"la 5 y la 8 encendidas; la 6 encendida sin marcar sigue; lo que añade el juego, igual")
	eq(on(HUI.db.barPlan.on), "1,2,3,4,5,6,8", "plan") eq(HUI.db.installPending.fresh, true, "recién instalado")
	assert(HUI.char.census and HUI.char.barsSeen, "personaje visto")
end)
test("instalador: si no se pueden encender, se recarga igual y se explica después", function()
	local IN, HUI, env = new({ bars = SIX, noToggles = true, toggles = { true, false, true, true, true, false, false, true } })
	IN:Open()
	IN:MoreBars()
	IN.onFinish(IN.state)
	reload(env)
	eq(env.log[#env.log], "ReloadUI", "recarga")
	HUI:SetLayout("A")
	IN:ApplyPending()
	assert(chat(HUI):find("Barras: actívalas en Opciones", 1, true), "pasos a mano")
end)
test("instalador: si el juego bloquea la recarga, se ofrece en otro clic", function()
	local IN, _, env = new({ bars = SIX })
	env.ReloadUI = function() -- por lo que sea
		for _, f in ipairs(env.frames) do
			if f.events and f.events.ADDON_ACTION_BLOCKED then f.scripts.OnEvent(f, "ADDON_ACTION_BLOCKED", "Enso", "Reload()") end
		end
	end
	IN:Open()
	IN.onFinish(IN.state)
	eq(env.popup and env.popup.name, "ENSO_RELOAD", "pide recargar")
	env.popup = nil
	for _, f in ipairs(env.frames) do
		if f.events and f.events.ADDON_ACTION_BLOCKED then
			f.scripts.OnEvent(f, "ADDON_ACTION_BLOCKED", "Otro", "Reload()")
			f.scripts.OnEvent(f, "ADDON_ACTION_BLOCKED", "Enso", "Show()")
		end
	end
	eq(env.popup, nil, "lo demás no")
end)
test("instalador: ahora no cierra sin guardar nada y vuelve a salir", function()
	local IN, HUI, env = new({ bars = SIX })
	IN:Open()
	IN:PickLook("ALEGRE")
	eq(IN.confirmLater:IsShown(), true, "se ofrece")
	click(IN.confirmLater)
	eq(HUI.db.style.look, nil, "sin estilo") eq(HUI.db.installDone, nil, "sin terminar") eq(HUI.db.barPlan, nil, "sin plan")
	eq(#env.log, 0, "nada aplicado") eq(HUI:Waiting(), true, "en espera") eq(IN.win:IsShown(), false, "cerrado")
	local IN2 = new({ db = { style = { look = "MINIMAL" } } })
	IN2:Open()
	eq(IN2.confirmLater:IsShown(), false, "con Enso ya puesto no hace falta")
end)
test("instalador: saltar conserva las barras en uso y no toca ajustes del juego", function()
	local IN, HUI, env = new({ bars = SIX })
	IN:Open()
	IN:LessBars() IN:PickLook("ALEGRE") IN:PickLang("en")
	click(IN.skip)
	local db = HUI.db
	eq(on(db.barPlan.on), "1,2,3,4,5,6", "barras") eq(db.style.look, "MINIMAL", "lo recomendado") eq(db.lang, "en", "su idioma")
	for k in pairs(db.installPending.opts) do eq(k, "plates", "sin ajustes del juego") end
	eq(env.log[#env.log], "ReloadUI", "recarga")
end)
test("instalador: no se termina hasta haber leído la interfaz", function()
	local IN, HUI, env, ns = new({ char = { before = {} } })
	IN:Open()
	IN:Go(7)
	eq(IN.next.text:GetText(), "Leyendo tu interfaz…", "botón")
	click(IN.next) click(IN.skip)
	eq(#env.log, 0, "nada") eq(IN.win:IsShown(), true, "abierto")
	HUI.char.before.layout = { preset = 1 }
	ns.Before.OnReady()
	eq(IN.next.text:GetText(), "RECARGAR LA INTERFAZ", "ya se puede")
	click(IN.next)
	eq(env.log[#env.log], "ReloadUI", "recarga")
end)
test("instalador: dormido no sale solo", function()
	local IN, _, env = new({ db = { off = true, style = {} } })
	IN:Enable()
	fire(env, "PLAYER_ENTERING_WORLD")
	env.C_Timer.fire()
	eq(IN.win, nil, "nada")
end)
test("instalador: al aplicar, primero las barras y luego los diseños", function()
	local IN, HUI, env = pending()
	HUI.db.barPlan = { on = { true } }
	for k, v in pairs({ fresh = true, plan = true, cdm = { ess = 8 } }) do HUI.db.installPending[k] = v end
	HUI.modules.ActionBars = { ApplyPlan = function() env.log[#env.log + 1] = "ApplyPlan" end }
	HUI.modules.Cooldowns = { ApplyCensus = function(_, c) env.log[#env.log + 1] = "ApplyCensus " .. c.ess end }
	function HUI:EditModeSyncOn() return true end
	function HUI:SyncEditModeLayout(force) env.log[#env.log + 1] = "Sync " .. tostring(force) end
	IN:ApplyPending()
	eq(table.concat(env.log, " · "), "ApplyGameOpts · ApplyPlan · ApplyCensus 8 · ApplyRoleTemplates DPS · Sync true", "orden")
	eq(HUI.db.ipBottomV1, true, "la distribución de una vez no lo pisa")
end)
test("instalador: al reabrirlo, las barras elegidas y los sitios de la primera vez", function()
	local census = { bars = {} }
	for n = 1, 8 do census.bars[n] = { icons = 12, rows = 1, orient = "V", rect = { cx = 0.9, cy = 0.5, btn = 0.04 } } end
	local IN = new({ bars = SIX, db = { style = { look = "MINIMAL" }, barPlan = { mode = "SAME", on = { true, [3] = true }, rects = {}, bars = {} } },
		char = { before = { noLayout = true }, census = census } })
	IN:Open()
	eq(on(IN.state.bars), "1,3", "lo elegido") eq(IN.state.barMode, "SAME", "modo")
	eq(IN.state.census.bars[3].orient, "V", "sitio de antes") eq(IN.state.census.bars[3].spells, 10, "hechizos de ahora")
end)
test("instalador: la vista de barras no pinta nada fuera ni una barra sobre otra", function()
	local IN = new({ bars = SIX, w = 3440, h = 1440 })
	IN:Open()
	for n = 1, 8 do
		IN.state.bars = {}
		for i = 1, n do IN.state.bars[i] = true end
		for _, role in ipairs({ "DPS", "HEAL" }) do
			for _, zone in ipairs({ 0.6, 0.744, 1 }) do
				IN.state.role, IN.state.zone = role, zone
				local list = IN.BarBlocks(IN.state, { w = 3440, h = 1440 })
				local bars = {}
				for _, b in ipairs(list) do
					assert(b.l > -0.01 and b.l + b.w < 100.01 and b.t >= 0, b.name .. " fuera")
					if tonumber(b.name) then bars[#bars + 1] = b end
				end
				eq(#bars, n, "barras")
				for i, a in ipairs(bars) do
					for j = i + 1, #bars do
						local b = bars[j]
						assert(a.l + a.w <= b.l + 0.01 or b.l + b.w <= a.l + 0.01 or a.t + a.h <= b.t + 0.01 or b.t + b.h <= a.t + 0.01,
							n .. ": " .. a.name .. " pisa " .. b.name)
					end
				end
			end
		end
	end
end)

---------------------------------------------------------------------------
-- Zona de juego
---------------------------------------------------------------------------
test("instalador: 3440 propone todo al centro y se guarda lo elegido", function()
	local IN, HUI = new({ w = 3440, h = 1440 })
	IN:Open()
	IN:Go(3)
	near(IN.state.zone, 0.7442, "de serie") eq(IN.zone:IsShown(), true, "control")
	eq(IN.zone.btns[1].sel, true, "Todo al centro")
	click(IN.zone.btns[2])
	near(IN.state.zone, 0.8721, "Intermedio")
	IN:SetZone(0.2)
	near(IN.state.zone, 0.6, "el mínimo")
	IN:SetZone(0.74)
	near(IN.state.zone, 0.7442, "el control se queda en la propuesta")
	IN.onFinish(IN.state)
	near(HUI.db.zone, 0.7442, "guardada")
	local IN2, HUI2 = new({ w = 3440, h = 1440 })
	IN2:Open()
	click(IN2.zone.btns[3])
	IN2.onFinish(IN2.state)
	eq(HUI2.db.zone, nil, "a los bordes = sin zona")
	local IN3 = new({ w = 3440, h = 1440, db = { style = { look = "MINIMAL" } } })
	IN3:Open()
	eq(IN3.state.zone, 1, "quien ya lo usaba, como lo tiene")
end)
test("instalador: en 16:9 no hay zona ni control", function()
	local IN, HUI = new({ w = 2560, h = 1440 })
	IN:Open()
	IN:Go(3)
	eq(IN.state.zone, nil, "sin zona") eq(IN.zone:IsShown(), false, "oculto")
	IN:PickRes("suw")
	near(IN.state.zone, 0.5, "otra pantalla") eq(IN.zone:IsShown(), true, "control")
	IN:PickRes("1440")
	eq(IN.state.zone, nil, "de vuelta")
	IN.onFinish(IN.state)
	eq(HUI.db.zone, nil, "nada")
end)

test("instalador: quien ya usaba Enso conserva sus barras si no toca el paso", function()
	local function open()
		local IN, HUI, env = new({ bars = SIX, db = { style = { look = "MINIMAL" }, layouts = layouts(10),
			actionbars = { bars = { bar3 = { size = 40 } } } } })
		local cfg = { bar4 = { shown = false }, bar6 = { hideEmpty = true } }
		HUI.modules.ActionBars = { FreeCfg = function(_, k) return cfg[k] or {} end }
		IN:Open()
		return IN, HUI, env
	end
	local IN, HUI, env = open()
	eq(on(IN.state.bars), "1,2,3,5,6", "las que ve en Enso, sin la que ocultó")
	IN.onFinish(IN.state)
	eq(HUI.db.barPlan, nil, "sin plan nuevo") eq(HUI.db.installPending.plan, nil, "nada que aplicar")
	eq(logged(env, "SetActionBarToggles"), 0, "Blizzard sin tocar")
	IN, HUI, env = open()
	IN:LessBars()
	IN.onFinish(IN.state)
	eq(on(HUI.db.barPlan.on), "1,2,3,5", "al tocarlo, sí") eq(HUI.db.installPending.plan, true, "se aplica")
	HUI.db.actionbars.bars.bar3.size, HUI.db.zone = 35, 0.8
	restore(IN, env)
	eq(HUI.db.barPlan, nil, "RESTAURAR quita el plan") eq(HUI.db.zone, nil, "y la zona")
	eq(HUI.db.actionbars.bars.bar3.size, 40, "y devuelve sus barras")
end)
