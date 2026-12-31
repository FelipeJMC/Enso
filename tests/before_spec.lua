local T = ...
local stub, test, eq = T.stub, T.test, T.eq

---------------------------------------------------------------------------
-- Core.lua, Setup.lua y Before.lua de verdad, con un juego falso: ajustes,
-- diseños del Modo Edición, barras encendidas y ventanas de chat.
---------------------------------------------------------------------------
if not string.trim then function string.trim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end end

local PRESETS = 2
local DEFAULTS = { useUiScale = "0", uiScale = "1.0", cooldownViewerEnabled = "0", chatClassColorOverride = "0",
	enableFloatingCombatText = "0", nameplateShowClassColor = "0", showTutorials = "1" }

local function copy(v)
	if type(v) ~= "table" then return v end
	local t = {}
	for k, x in pairs(v) do t[k] = copy(x) end
	return t
end

local function new(o)
	o = o or {}
	local env = setmetatable({}, { __index = _G })
	env._G = env
	env.C_Timer = stub.timers()
	env.combat = false
	env.InCombatLockdown = function() return env.combat end
	env.time = function() return 1000 end
	env.date = os.date
	env.log, env.frames, env.printed = {}, {}, {}
	env.print = function(...) env.printed[#env.printed + 1] = table.concat({ ... }, " ") end
	env.ReloadUI = function()
		if env.spent then env.log[#env.log + 1] = "BLOQUEADO" return end -- mismo clic que las barras
		env.log[#env.log + 1] = "ReloadUI"
		env.reloads = (env.reloads or 0) + 1
	end
	env.GetLocale = function() return "esES" end
	env.GetBuildInfo = function() return "12.0.5", "1", "", 120105 end
	env.UnitName = function() return env.who or "Uno" end
	env.GetRealmName = function() return "Reino" end
	env.geterrorhandler = function() return function(e) error(e, 0) end end
	env.debugstack = function() return "" end
	env.SlashCmdList, env.StaticPopupDialogs = {}, {}
	env.StaticPopup_Show = function(name) env.popup = name end
	env.CreateFrame = function(kind, name, parent)
		local f = stub.CreateFrame(kind, name, parent)
		env.frames[#env.frames + 1] = f
		return f
	end
	env.UIParent = stub.CreateFrame("Frame")
	env.C_AddOns = { IsAddOnLoaded = function() return false end }

	-- ajustes del juego
	env.cvars = { useUiScale = "1", uiScale = "0.8", cooldownViewerEnabled = "0", chatClassColorOverride = "1",
		enableFloatingCombatText = "0", nameplateShowClassColor = "0", showTutorials = "1" }
	env.perChar = {}
	env.C_CVar = {
		GetCVarInfo = function(n)
			if env.cvars[n] == nil then return end
			return env.cvars[n], DEFAULTS[n], not env.perChar[n], env.perChar[n] or false
		end,
		GetCVarDefault = function(n) return DEFAULTS[n] end,
		GetCVar = function(n) return env.cvars[n] end,
		SetCVar = function(n, v) env.cvars[n] = tostring(v) env.log[#env.log + 1] = "cvar " .. n end,
	}
	env.GetCVar, env.SetCVar = env.C_CVar.GetCVar, env.C_CVar.SetCVar

	-- Modo Edición: { nombres } y cuál está activo (cuenta los predefinidos)
	env.layouts = { { layoutName = "Mi interfaz", layoutType = 1, systems = { { system = 0, n = 9 } } },
		{ layoutName = "Enso A", layoutType = 1, systems = {} } }
	env.active = PRESETS + 1
	env.saves = 0
	env.EditModePresetLayoutManager = { GetCopyOfPresetLayouts = function() return { { layoutName = "Moderna" }, { layoutName = "Clásica" } } end }
	env.C_EditMode = {
		GetLayouts = function()
			if env.noLayouts then return nil end
			return { activeLayout = env.active, layouts = copy(env.layouts) }
		end,
		SaveLayouts = function(p)
			env.saves, env.layouts, env.active = env.saves + 1, {}, p.activeLayout
			for i = PRESETS + 1, #p.layouts do env.layouts[#env.layouts + 1] = copy(p.layouts[i]) end
		end,
		SetActiveLayout = function(i) env.active = i env.log[#env.log + 1] = "layout " .. i end,
		ConvertLayoutInfoToString = function(l) return "TEXTO:" .. l.layoutName end,
	}
	function env.activeName()
		local l = env.layouts[env.active - PRESETS]
		return l and l.layoutName or env.active
	end

	-- barras 2 a 8
	env.toggles = { true, true, false, false, false, false, false }
	env.GetActionBarToggles = function() return unpack(env.toggles, 1, 7) end
	env.SetActionBarToggles = function(...) env.spent = true env.toggles = { ... } env.log[#env.log + 1] = "toggles" end

	-- chat
	env.NUM_CHAT_WINDOWS = 10
	env.chats = { "General", "Registro" }
	env.GetChatWindowInfo = function(i) return env.chats[i], nil, nil, nil, nil, nil, env.chats[i] ~= nil end
	for i = 1, 10 do env["ChatFrame" .. i] = { id = i } end
	env.FCF_Close = function(f) env.closed = (env.closed or "") .. env.chats[f.id] env.chats[f.id] = nil end
	env.ChatFrame_AddMessageGroup = function(f, g) env.log[#env.log + 1] = "chat" .. f.id .. "+" .. g end

	env.EnsoDB, env.EnsoCharDB = o.db, o.char
	local ns = {}
	function env.load(path)
		local chunk = assert(loadfile(stub.root .. path))
		setfenv(chunk, env)
		chunk("Enso", ns)
	end
	env.load("Locale.lua")
	env.load("Core.lua")
	local HUI = ns.HUI
	HUI.GAME_SCALE_MIN, HUI.GAME_SCALE_MAX = 0.4, 1.15
	function HUI:Sound() end
	function HUI.IsHUILayout(n) return n:sub(1, 5) == "Enso " end
	env.load("Setup.lua")
	env.load("Before.lua")
	-- como el juego: primero los datos, luego la entrada
	function env.fire(event, ...)
		for _, f in ipairs(env.frames) do
			if f.events and f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
		end
	end
	function env.addon() env.fire("ADDON_LOADED", "Enso") end
	function env.login() env.fire("PLAYER_LOGIN") end
	return HUI, env, ns, ns.Before
end

---------------------------------------------------------------------------
-- Enso en espera
---------------------------------------------------------------------------
test("espera: solo en la primera entrada o dormido", function()
	local HUI = new()
	for name, c in pairs({
		["nuevo"] = { { style = {} }, true },
		["con estilo"] = { { style = { look = "MINIMAL" } }, false },
		["terminado sin estilo"] = { { style = {}, installDone = 1 }, false },
		["dormido"] = { { style = { look = "ALEGRE" }, installDone = 1, off = true }, true },
	}) do
		HUI.db = c[1]
		eq(HUI:Waiting(), c[2], name)
	end
end)

local function modules(HUI)
	local started = {}
	for _, n in ipairs({ "A", "Installer", "B" }) do
		local m = HUI:NewModule(n)
		function m:Enable() started[#started + 1] = n end
	end
	return started
end

test("espera: arranca solo el instalador", function()
	local HUI, env = new()
	local started = modules(HUI)
	env.addon()
	env.login()
	eq(table.concat(started, ","), "Installer", "en espera")
	local H2, env2 = new({ db = { style = { look = "MINIMAL" } } })
	started = modules(H2)
	env2.addon()
	env2.login()
	eq(table.concat(started, ","), "A,Installer,B", "normal")
end)

test("espera: los comandos avisan; /enso a secas abre el instalador", function()
	local HUI, env = new()
	local opened, ran = 0, 0
	HUI.modules.Installer = { Open = function() opened = opened + 1 end }
	HUI:RegisterCommand("install", "", function() opened = opened + 1 end)
	HUI:RegisterCommand("bags", "", function() ran = ran + 1 end)
	env.addon()
	env.SlashCmdList.ENSO("")
	env.SlashCmdList.ENSO("install")
	eq(opened, 2, "instalador")
	env.SlashCmdList.ENSO("bags")
	env.SlashCmdList.ENSO("unlock")
	eq(ran, 0, "no corre")
	assert(env.printed[1]:find("Enso espera a que termines el instalador", 1, true), "lo dice")
	HUI.db.style.look = "MINIMAL"
	env.SlashCmdList.ENSO("bags")
	eq(ran, 1, "normal")
end)

test("espera: no se migran teclas ni se recuerda el Modo Edición", function()
	local HUI, env = new()
	env.addon()
	local migrated = 0
	HUI.MigrateBindings = function() migrated = migrated + 1 end
	env.login()
	env.fire("PLAYER_ENTERING_WORLD", true, false)
	env.C_Timer.fire()
	env.fire("PLAYER_LOGOUT")
	eq(migrated, 0, "teclas")
	eq(HUI.char.editModeLayout, nil, "sin recuerdo")
end)

-- Lo que corre al entrar fuera de los módulos tiene que mirar si se espera
test("espera: nada suelto actúa sobre el juego", function()
	local function has(path, what)
		local src = assert(io.open(stub.root .. path)):read("*a")
		local n = select(2, src:gsub("HUI:Waiting%(%)", ""))
		eq(n >= what, true, path .. ": comprobaciones (" .. n .. ")")
		return src
	end
	has("Modules/Arrange.lua", 3)
	has("Modules/Plates.lua", 1)
	has("Modules/Inventory.lua", 1) -- vender y reparar solo
	has("Modules/Config.lua", 2)    -- atajos y botón del minimapa
	local ab = assert(io.open(stub.root .. "Modules/ActionBars.lua")):read("*a")
	assert(not ab:find("Ofrecerlo una vez por personaje", 1, true), "la barra 3 ya no se ofrece sola")
	assert(not ab:find("BAR3", 1, true) and not ab:find("TaintWatch", 1, true), "ni la migración ni el vigilante")
end)

---------------------------------------------------------------------------
-- La copia
---------------------------------------------------------------------------
-- entra con esos datos; devuelve además los guardados
local function enter(o)
	local HUI, env, ns, Before = new(o)
	env.addon()
	if o and o.setup then o.setup(HUI, env) end
	env.login()
	return HUI, env, Before, HUI.db, HUI.char
end

test("copia: se hace una vez y no se pisa", function()
	local _, env, Before, db, char = enter()
	eq(db.before.cvars.uiScale, "0.8", "la escala")
	eq(char.before.layout.name, "Mi interfaz", "el diseño activo")
	eq(db.before.layouts["Mi interfaz"].systems[1].n, 9, "y su contenido")
	eq(char.before.toggles[2], true, "barra 3") eq(char.before.toggles[3], false, "barra 4")
	eq(table.concat(char.before.chat, ","), "General,Registro", "pestañas")
	eq(db.before.chars["Uno-Reino"], "ready", "personaje")
	eq(db.before.partial, nil, "completa")
	eq(Before.Ready(), true, "lista")
	-- mientras espera (nada cambiado aún) se pone al día; elegido el estilo, ya no
	env.cvars.uiScale = "0.7"
	Before.Take()
	eq(db.before.cvars.uiScale, "0.7", "al día")
	db.style.look = "MINIMAL"
	env.cvars.uiScale, env.active = "0.5", 1
	Before.Take()
	eq(db.before.cvars.uiScale, "0.7", "no se pisa")
	eq(char.before.layout.name, "Mi interfaz", "tampoco el diseño")
end)
test("copia: lo del personaje va con el personaje", function()
	local _, _, _, db, char = enter({ setup = function(_, env) env.perChar.nameplateShowClassColor = true end })
	eq(char.before.cvars.nameplateShowClassColor, "0", "personaje")
	eq(db.before.cvars.nameplateShowClassColor, nil, "no en la cuenta")
end)
test("copia: un predefinido se recuerda por su número", function()
	local _, _, Before, _, char = enter({ setup = function(_, env) env.active = 2 end })
	eq(char.before.layout.preset, 2, "Clásica")
	eq(Before.LayoutText(), nil, "no hay texto que copiar")
end)
test("copia: un diseño de Enso no cuenta como el de antes", function()
	local _, _, Before, db, char = enter({ db = { style = { look = "MINIMAL" } }, char = { emPrev = { name = "Mi interfaz" } },
		setup = function(_, env) env.active = PRESETS + 2 end })
	eq(char.before.layout.name, "Mi interfaz", "el recordado")
	eq(db.before.layouts["Enso A"], nil, "sin guardar el de Enso")
	eq(Before.LayoutText(), "TEXTO:Mi interfaz", "texto para importar")
	-- sin recuerdo no se inventa
	local _, _, B2, _, c2 = enter({ db = { style = { look = "MINIMAL" } }, char = { x = 1 },
		setup = function(_, env) env.active = PRESETS + 2 end })
	eq(c2.before.layout, nil, "no se sabe") eq(c2.before.partial, true, "parcial") eq(B2.Ready(), true, "y sigue")
end)
test("copia: quien ya usaba Enso la recibe marcada como parcial", function()
	local _, _, _, db, char = enter({ db = { style = { look = "MINIMAL" } }, char = { editModeLayout = "Enso A" } })
	eq(db.before.partial, true, "cuenta") eq(char.before.partial, true, "personaje")
	eq(db.before.cvars.uiScale, nil, "sin inventar valores")
	eq(char.before.chat, nil, "ni pestañas")
	eq(char.before.toggles[1], true, "las barras sí: Enso no las encendía")
end)
test("copia: personaje nuevo con Enso ya puesto, completa", function()
	local _, _, _, db, char = enter({ db = { style = { look = "MINIMAL" }, installDone = 1,
		before = { at = 1, cvars = { uiScale = "0.9" }, layouts = {}, chars = { ["Otro-Reino"] = "ready" } } } })
	eq(db.before.cvars.uiScale, "0.9", "la de la cuenta, intacta")
	eq(char.before.partial, nil, "la suya, completa") eq(char.before.layout.name, "Mi interfaz", "su diseño")
end)
test("copia: si el Modo Edición tarda, se completa cuando llega; a los 10 s sigue sin él", function()
	local _, env, Before, _, char = enter({ setup = function(_, env) env.noLayouts = true end })
	eq(Before.Ready(), false, "leyendo") eq(char.before.toggles[1], true, "lo demás ya está")
	env.noLayouts = nil
	env.fire("EDIT_MODE_LAYOUTS_UPDATED")
	eq(Before.Ready(), true, "lista") eq(char.before.layout.name, "Mi interfaz", "diseño") eq(char.before.partial, nil, "completa")
	local _, env2, B2, _, c2 = enter({ setup = function(_, e) e.noLayouts = true end })
	env2.C_Timer.fire()
	eq(B2.Ready(), true, "sigue") eq(c2.before.partial, true, "parcial")
end)
test("copia: dormido no copia a un personaje nuevo", function()
	local _, _, _, db, char = enter({ db = { style = { look = "MINIMAL" }, off = true,
		before = { at = 1, cvars = {}, layouts = {}, chars = {} } } })
	eq(char.before, nil, "sin copia") eq(next(db.before.chars), nil, "sin marcar")
end)
test("copia: ningún SetCVar del addon queda fuera de la lista", function()
	local _, _, _, Before = new()
	local known = { advancedCombatLogging = true } -- (lo cambia la persona con un botón)
	for _, n in ipairs(Before.CVARS) do known[n] = true end
	local missing = {}
	local toc = assert(io.open(stub.root .. "Enso.toc")):read("*a")
	for path in toc:gmatch("[^\r\n]+%.lua") do
		local src = assert(io.open(stub.root .. path:gsub("\\", "/"))):read("*a")
		for _, pat in ipairs({ 'Set%a*C?Var%(%s*"([%w_]+)"', 'SetCV%(%s*"([%w_]+)"', 'SetCVar,%s*"([%w_]+)"', 'pcall%(set,%s*"([%w_]+)"' }) do
			for name in src:gmatch(pat) do
				if not known[name] and not name:find("^Sound_") then missing[#missing + 1] = path .. ":" .. name end
			end
		end
	end
	eq(table.concat(missing, ","), "", "sin cubrir")
end)

---------------------------------------------------------------------------
-- Dejar todo como estaba
---------------------------------------------------------------------------
local ACC = { useUiScale = "1", uiScale = "0.64", cooldownViewerEnabled = "1", enableFloatingCombatText = "1" }
local function changeEverything(HUI, env)
	for n, v in pairs(ACC) do env.cvars[n] = v end
	env.active = PRESETS + 2
	env.toggles = { true, true, true, true, true, false, false }
	env.chats[3] = "Botín"
	HUI.char.madeTabs, HUI.char.lostGroups = { ["Botín"] = true }, { "LOOT", "MONEY" }
	HUI.db.style.look, HUI.db.installDone = "MINIMAL", 1
	env.log = {}
end

-- «Recargar» en la ventana de recarga: otro clic
local function reload(env, ns)
	eq(env.popup, "ENSO_RELOAD", "pide recargar")
	env.popup, env.spent = nil, nil
	env.StaticPopupDialogs.ENSO_RELOAD.OnAccept()
	ns.touched = nil -- (tras recargar se empieza de cero)
end

test("volver: repone todo, duerme y recarga una vez", function()
	local HUI, env, Before, db, char = enter()
	changeEverything(HUI, env)
	eq(Before.Restore(), true, "hecho")
	reload(env, Before)
	eq(env.cvars.uiScale, "0.8", "escala") eq(env.cvars.cooldownViewerEnabled, "0", "reutilizaciones")
	eq(env.activeName(), "Mi interfaz", "modo edición")
	eq(env.toggles[2], true, "barra 3") eq(env.toggles[4], false, "barra 5, apagada como antes")
	eq(env.closed, "Botín", "la pestaña que creó Enso")
	assert(table.concat(env.log, ","):find("chat1+LOOT,chat1+MONEY", 1, true), "sus mensajes vuelven a General")
	eq(db.off, true, "dormido") eq(db.before.chars["Uno-Reino"], "done", "marcado")
	eq(env.reloads, 1, "una recarga") eq(env.log[#env.log], "ReloadUI", "al final")
	eq(db.style.look, "MINIMAL", "la configuración de Enso se queda") eq(char.before.at, 1000, "y la copia")
end)
test("volver: las barras se encienden sin tocarlas si ya estaban igual", function()
	local HUI, env, Before = enter()
	HUI.db.style.look = "MINIMAL"
	env.log = {}
	Before.Restore()
	assert(not table.concat(env.log, ","):find("toggles", 1, true), "sin SetActionBarToggles")
end)
test("volver: en combate no hace nada y lo dice", function()
	local HUI, env, Before, db = enter()
	changeEverything(HUI, env)
	env.combat = true
	eq((Before.Restore()), false, "no")
	eq(db.off, nil, "despierto") eq(env.reloads, nil, "sin recargar") eq(#env.log, 0, "nada")
	assert(env.printed[#env.printed]:find("No disponible en combate", 1, true), "lo dice")
end)
test("volver: diseño borrado se recrea; sin hueco, avisa y sigue", function()
	local HUI, env, Before = enter()
	changeEverything(HUI, env)
	env.layouts, env.active = { { layoutName = "Enso A", layoutType = 1 } }, PRESETS + 1
	eq((Before.Restore()), true, "hecho")
	eq(env.activeName(), "Mi interfaz", "recreado") eq(env.layouts[2].systems[1].n, 9, "con su contenido")
	HUI, env, Before = enter()
	changeEverything(HUI, env)
	env.layouts, env.active = {}, PRESETS + 1
	for i = 1, 5 do env.layouts[i] = { layoutName = "Enso " .. i, layoutType = 1 } end
	local ok, notes = Before.Restore()
	eq(ok, true, "sigue") eq(#notes, 1, "nota") eq(env.cvars.uiScale, "0.8", "lo demás sí") eq(env.saves, 0, "sin guardar")
end)
test("volver: copia parcial, los ajustes sin dato quedan de fábrica", function()
	local HUI, env, Before = enter({ db = { style = { look = "MINIMAL" } }, char = { x = 1 } })
	changeEverything(HUI, env)
	HUI.char.madeTabs = nil
	Before.Restore()
	eq(env.cvars.uiScale, "1.0", "escala de fábrica") eq(env.cvars.useUiScale, "0", "sin escala propia")
	eq(env.closed, nil, "no se sabe qué pestañas había: se dejan")
end)
test("volver: otro personaje repone lo suyo al entrar, una vez", function()
	local HUI, env, Before = enter()
	changeEverything(HUI, env)
	HUI.db.off, HUI.db.before.chars["Uno-Reino"] = true, "ready"
	Before.fresh = nil -- (la copia es de otra sesión)
	env.fire("PLAYER_ENTERING_WORLD", true, false)
	env.C_Timer.fire()
	eq(env.activeName(), "Mi interfaz", "su diseño") eq(env.toggles[4], false, "sus barras")
	eq(HUI.db.before.chars["Uno-Reino"], "done", "marcado") eq(env.popup, "ENSO_BEFORE_DONE", "se anuncia")
	env.active, env.popup = PRESETS + 2, nil
	Before.Enter()
	env.C_Timer.fire()
	eq(env.active, PRESETS + 2, "solo una vez") eq(env.popup, nil, "sin avisar")
end)
test("volver: dormido, un personaje sin copia no se toca", function()
	local HUI, env = enter({ db = { style = { look = "MINIMAL" }, off = true,
		before = { at = 1, cvars = {}, layouts = {}, chars = {} } } })
	env.log = {}
	env.fire("PLAYER_ENTERING_WORLD", true, false)
	env.C_Timer.fire()
	eq(#env.log, 0, "nada") eq(next(HUI.db.before.chars), nil, "sin marcar")
end)
test("volver: despertar recupera la configuración de Enso", function()
	local HUI, env, Before, db, char = enter()
	changeEverything(HUI, env)
	db.style.gameScale = 0.53
	Before.Restore()
	reload(env, Before)
	eq(db.style.gameScale, nil, "sin escala propia")
	Before.Wake()
	reload(env, Before)
	eq(db.style.gameScale, 0.53, "vuelve") eq(db.off, nil, "despierto")
	eq(env.cvars.uiScale, "0.64", "escala de Enso") eq(env.cvars.cooldownViewerEnabled, "1", "reutilizaciones")
	eq(env.toggles[4], true, "sus barras") eq(char.editModeLayout, "Enso A", "y su diseño, al entrar")
	eq(db.before.chars["Uno-Reino"], "ready", "se puede volver otra vez")
	eq(env.reloads, 2, "recarga") eq(char.offState, nil, "sin restos") eq(db.offState, nil, "sin restos")
end)
test("volver: el comando pregunta antes", function()
	local HUI, env = enter()
	local opened = 0
	HUI.OpenBefore = function() opened = opened + 1 end
	env.SlashCmdList.ENSO("volver")
	eq(opened, 1, "abre la ventana") eq(env.reloads, nil, "no repone solo")
end)

---------------------------------------------------------------------------
-- Posición de los paneles con Core.lua de verdad (2026-12-29: RelScale se usaba
-- antes de definirse y fallaba todo panel que siguiera en su sitio de serie)
---------------------------------------------------------------------------
test("Core: un panel en su sitio de serie se coloca, con zona de juego y sin ella", function()
	for _, c in ipairs({ { 1920, 1080, nil, "RIGHT", -20 }, { 2580, 1080, 0.6, "RIGHT", -20 - 258 },
		{ 2580, 1080, 0.6, "LEFT", 20 + 258 }, { 2580, 1080, 0.6, "CENTER", 20 } }) do
		local HUI, env = new({ db = { style = { look = "MINIMAL" }, zone = c[3], positions = {} } })
		env.UIParent.GetWidth, env.UIParent.GetHeight = function() return c[1] end, function() return c[2] end
		env.UIParent.GetEffectiveScale = function() return 1 end
		env.addon()
		-- la zona mide como mínimo una pantalla 16:9
		local w = HUI:ZoneRect()
		local f = stub.CreateFrame("Frame")
		f.GetEffectiveScale = function() return 1 end
		f.huiKey, f.huiDefault = "prueba", { c[4], c[4], c[4] == "RIGHT" and -20 or 20, 5 }
		HUI.ApplyLayout = function() end
		HUI:RestorePosition(f)
		local want = c[4] == "RIGHT" and -20 - w or c[4] == "LEFT" and 20 + w or 20
		local what = c[1] .. " " .. c[4]
		eq(#f.points, 1, what .. " colocado")
		assert(math.abs(f.points[1][4] - want) < 0.01, what .. ": esperaba " .. want .. ", llegó " .. tostring(f.points[1][4]))
		assert((w > 0) == (c[3] ~= nil), what .. " zona")
	end
end)

---------------------------------------------------------------------------
-- Comandos: cada uno con su nombre en español y en inglés
---------------------------------------------------------------------------
-- Los que se escriben igual en los dos, siglas y diagnósticos
local SAME = { chat = true, cdm = true, cx = true, rs = true, bf = true }
test("comandos: todos los del addon tienen nombre en los dos idiomas", function()
	local HUI = new()
	local miss = {}
	for line in io.lines(stub.root .. "Enso.toc") do
		local path = line:gsub("\r", ""):match("^([%w_\\/]+%.lua)$")
		local f = path and assert(io.open(stub.root .. path:gsub("\\", "/")))
		for cmd in (f and f:read("*a") or ""):gmatch('HUI:RegisterCommand%("([^"]+)", L') do
			local es, en = HUI:CommandNames(cmd)
			if es == en and not SAME[cmd] then miss[#miss + 1] = cmd end
		end
		if f then f:close() end
	end
	eq(table.concat(miss, " "), "", "sin su otro nombre")
end)
test("comandos: valen los dos nombres, con y sin tilde, y no se pisan", function()
	local HUI, env = new()
	env.addon()
	HUI.db.style.look = "MINIMAL"
	local got = {}
	for _, c in ipairs({ "bags", "buscar", "ammo", "alas", "editmode", "raid", "uf", "test" }) do
		HUI:RegisterCommand(c, "", function(a) got[#got + 1] = c .. ":" .. (a or "") end)
	end
	local function say(s) got = {} env.SlashCmdList.ENSO(s) return got[1] end
	eq(say("bolsas"), "bags:", "español") eq(say("bags"), "bags:", "inglés")
	eq(say("munición 200 50"), "ammo:200 50", "con tilde") eq(say("municion 200 50"), "ammo:200 50", "sin tilde")
	eq(say("wings save"), "alas:save", "alas en inglés")
	eq(say("edición update"), "editmode:actualizar", "orden en inglés") eq(say("uf join"), "uf:juntar", "juntar")
	eq(say("banda always"), "raid:siempre", "siempre")
	eq(say("search test"), "buscar:test", "lo que se busca no se traduce")
	eq(say("prueba grupo"), "test:party", "modos de prueba")
	for es, en in pairs(HUI.CMD_ES) do assert(not HUI.CMD_ALIAS[es], es .. " está en las dos listas") assert(not HUI.CMD_ES[en], en .. " da dos vueltas") end
	local locked
	function HUI:SetLocked(v) locked = v end
	env.SlashCmdList.ENSO("mover") eq(locked, false, "mover") env.SlashCmdList.ENSO("bloquear") eq(locked, true, "bloquear")
	eq(HUI:CommandLabel("bags"), "/enso bolsas · bags", "español primero") eq(HUI:CommandLabel("chat"), "/enso chat", "igual en los dos")
end)

return new
