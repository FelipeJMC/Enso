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
	env.ReloadUI = function() env.log[#env.log + 1] = "ReloadUI" end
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
		db = env.EnsoDB, modules = {}, media = { path = "P\\", white = "W", font = "F" },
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
	load("Modules/Installer.lua")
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
	eq(IN.state.step, 6, "como mucho el 6")
	IN:Go(0)
	eq(IN.state.step, 1, "como poco el 1")
	-- en la lista de Esc de Blizzard
	eq(env.UISpecialFrames[1], "Enso_Installer", "UISpecialFrames")
end)

test("instalador: SIGUIENTE recorre los pasos y en el 6 llama a onFinish", function()
	local IN = new()
	local got
	IN.onFinish = function(state) got = state end
	IN:Open()
	eq(IN.back:IsShown(), false, "sin ATRÁS en el paso 1")
	eq(IN.next.text:GetText(), "EMPEZAR", "texto del paso 1")
	for want = 2, 6 do
		click(IN.next)
		eq(IN.state.step, want, "paso")
	end
	eq(IN.back:IsShown(), true, "ATRÁS desde el paso 2")
	eq(IN.next.text:GetText(), "RECARGAR LA INTERFAZ", "texto del paso 6")
	eq(got, nil, "aún no")
	click(IN.next)
	eq(got, IN.state, "onFinish con el estado")
	click(IN.back)
	eq(IN.state.step, 5, "ATRÁS")
end)

test("instalador: la ventana cabe en pantallas pequeñas", function()
	local IN = new({ uiW = 1366, uiH = 768 })
	assert(IN:FitScale(1366, 768) <= (768 - 80) / 708, "1366×768")
	eq(IN:FitScale(1920, 1080), 1, "1920×1080")
	eq(IN:FitScale(2560, 1440), 1, "nunca más grande")
	IN:Open()
	near(IN.win.scale, (768 - 80) / 708, "escala aplicada al abrir")
	assert(IN.win.scale * 708 <= 768 - 80 + 0.001, "alto")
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

test("instalador: pantalla fuera de la lista → quinta tarjeta", function()
	local IN = new({ w = 1366, h = 768 })
	IN:Open()
	eq(IN.state.res, "custom", "detectada")
	local shown = 0
	for _, b in ipairs(IN.resCards) do if b:IsShown() then shown = shown + 1 end end
	eq(shown, 5, "tarjetas")
	eq(IN.resCards[5].name:GetText(), "1366 × 768", "nombre")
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
	for _, k in ipairs({ "bars", "cdm", "chat", "anim", "combat" }) do eq(s.opts[k], true, k) end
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
	IN:Go(4)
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
	eq(#F.optChecks, 5, "Forever sin el gestor de reutilizaciones")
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
	IN:Go(6)
	local p = IN.pages[6]
	assert(findText(p, "ZEN"), "estilo")
	assert(findText(p, "5 de 6 aplicados"), "ajustes")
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
	IN:Go(6)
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
	eq(db.installPending.opts.bars, true, "casillas")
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
	IN:Go(6)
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
	eq(logged(env, "ReloadUI"), 0, "se ve igual: sin recargar")
	local IN2, HUI2, env2 = new()
	HUI2.look = "ALEGRE"
	IN2:Open()
	click(IN2.skip)
	eq(logged(env2, "ReloadUI"), 1, "si cambia el estilo, recarga")
	local IN3, HUI3, env3 = new({ db = { style = { look = "ALEGRE" } } })
	IN3:Open()
	click(IN3.skip)
	eq(#env3.log, 0, "con estilo, nada")
	eq(HUI3.db.installDone, nil, "sin marcar")
end)

test("instalador: saltar en ZEN coloca la distribución de serie al momento (fuera de combate)", function()
	local IN, HUI, env = new()
	local arranged = {}
	HUI.Arrange = function(_, name) arranged[#arranged + 1] = name end
	HUI.look, HUI.isMinimal = "MINIMAL", true
	IN:Open()
	click(IN.skip)
	eq(arranged[1], "MINIMAL", "distribución de ZEN")
	eq(#arranged, 1, "una vez")
	eq(HUI.db.minimalArranged, 3, "marcada")
	local IN2, HUI2, env2 = new()
	local n = 0
	HUI2.Arrange = function() n = n + 1 end
	HUI2.look, HUI2.isMinimal = "MINIMAL", true
	IN2:Open()
	env2.combat = true
	IN2.onSkip()
	eq(n, 0, "en combate no mueve nada")
	eq(HUI2.db.minimalArranged, nil, "queda para la próxima entrada")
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
	IN:Go(6)
	eq(IN.restore:IsShown(), false, "sin copia")
	HUI.db.installBackup = {}
	IN:Go(6)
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
	IN:Go(6)
	assert(findText(IN.pages[6], "1,50"), "el resumen dice el que queda")
	click(IN.next)
	eq(HUI.db.style.uiScale, 1.5, "sin tocar")
	IN, HUI = open()
	IN:SetEs(1.1)
	IN:Go(6)
	click(IN.next)
	eq(HUI.db.style.uiScale, 1.1, "cambiado")
end)

test("instalador: sin flechas que las fuentes no tienen, y seis pasos en la bienvenida", function()
	local src = assert(io.open(stub.root .. "Modules/Installer.lua")):read("*a")
	assert(not src:find("\226\134\146", 1, true), "queda una flecha en Installer.lua")
	assert(src:find("En seis pasos", 1, true), "bienvenida")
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
	local IN, HUI, _, PL = withPlates()
	IN:Open()
	IN.onSkip()
	eq(HUI.db.plates.enabled, true, "de serie") eq(PL.live, true, "sin recargar")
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
