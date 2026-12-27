local T = ...
local stub, test, eq = T.stub, T.test, T.eq

local function near(got, want, what)
	if math.abs(got - want) > 0.001 then
		error(("%s: esperaba %s, llegó %s"):format(what, tostring(want), tostring(got)), 2)
	end
end

-- Setup.lua en un entorno propio, con la escala del juego de mentira
local function setup(opts)
	opts = opts or {}
	local env = setmetatable({}, { __index = _G })
	env.time = function() return 1234 end
	env.InCombatLockdown = function() return env.combat or false end
	env.GetLocale = function() return opts.locale or "esES" end
	env.GetSpecializationInfoByID = opts.specByID
	env.GetCVar = function(k) return k == "useUiScale" and "1" or nil end
	local ns, HUI = stub.new({ GAME_SCALE_MIN = 0.40, GAME_SCALE_MAX = 1.15, IS_FOREVER = opts.forever })
	HUI.gameScale = 0.64
	function HUI:GetGameScale() return self.gameScale end
	function HUI:SetGameScale(v) self.gameScale = v return true end
	env.CreateFrame = function(...)
		env.frame = stub.CreateFrame(...)
		return env.frame
	end
	local chunk = assert(loadfile(stub.root .. "Setup.lua"))
	setfenv(chunk, env)
	chunk("Enso", ns)
	return HUI, env
end

test("instalador: escala recomendada según el alto físico", function()
	local HUI = setup()
	for h, want in pairs({ [1080] = 0.711, [1440] = 0.533, [2160] = 0.711, [1200] = 0.64,
		[768] = 1, [600] = 1.15, [4320] = 0.40 }) do
		near(HUI.RecommendedScale(h), want, "alto " .. h)
	end
end)

test("instalador: base de plantilla según el alto de UIParent", function()
	local HUI = setup()
	for h, want in pairs({ [1080] = "1080", [1259] = "1080", [1260] = "1440", [1536] = "1440" }) do
		eq(HUI.TemplateBase(h), want, "alto " .. h)
	end
end)

test("instalador: tarjetas de resolución con la detectada marcada", function()
	local HUI = setup()
	local function detected(cards)
		local ids = {}
		for _, c in ipairs(cards) do if c.detected then ids[#ids + 1] = c.id end end
		return table.concat(ids, ",")
	end
	local c = HUI.ResolutionCards(1920, 1080)
	eq(#c, 4, "tarjetas 1080p")
	eq(detected(c), "1080", "detectada")
	eq(detected(HUI.ResolutionCards(3440, 1440)), "uw", "ultrapanorámica")
	c = HUI.ResolutionCards(1366, 768)
	eq(#c, 5, "tarjetas 1366")
	local last = c[5]
	eq(last.id, "custom", "id")
	eq(last.w, 1366, "w")
	eq(last.h, 768, "h")
	eq(last.name, "1366 × 768", "nombre")
	eq(detected(c), "custom", "detectada")
	-- la lista fija no queda marcada ni crece
	eq(#HUI.RESOLUTIONS, 4, "RESOLUTIONS")
	eq(detected(HUI.RESOLUTIONS), "", "sin marcas")
end)

test("instalador: rol en Retail según la especialidad", function()
	local HUI = setup()
	eq(HUI.RoleForSpec({ role = "HEALER" }), "HEAL", "sanador")
	eq(HUI.RoleForSpec({ role = "TANK" }), "DPS", "tanque")
	eq(HUI.RoleForSpec({ role = "DAMAGER" }), "DPS", "dps")
	eq(HUI.RoleForSpec({}), nil, "sin datos")
	eq(HUI.RoleForSpec(nil), nil, "sin tabla")
	eq(HUI.LAYOUT_FOR_ROLE.DPS, "A", "perfil DPS")
	eq(HUI.LAYOUT_FOR_ROLE.HEAL, "B", "perfil sanador")
end)

test("instalador: rol en Forever según el árbol", function()
	for _, locale in ipairs({ "esES", "esMX", "enUS" }) do
		local HUI = setup({ forever = true, locale = locale })
		local en = locale == "enUS"
		for _, c in ipairs({ { "PALADIN", "Sagrado", "Holy" }, { "PRIEST", "Sagrado", "Holy" },
			{ "PRIEST", "Disciplina", "Discipline" }, { "DRUID", "Restauración", "Restoration" },
			{ "SHAMAN", "Restauración", "Restoration" } }) do
			local tree = en and c[3] or c[2]
			eq(HUI.RoleForSpec({ class = c[1], tree = tree }), "HEAL", c[1] .. " " .. tree)
		end
		eq(HUI.RoleForSpec({ class = "PRIEST", tree = en and "Shadow" or "Sombra" }), "DPS", "sombra")
		eq(HUI.RoleForSpec({ class = "WARRIOR", tree = en and "Arms" or "Armas" }), "DPS", "guerrero")
		-- sin puntos en ningún árbol no se sabe (aunque la API dé un rol de relleno)
		eq(HUI.RoleForSpec({ class = "PALADIN", role = "DAMAGER" }), nil, "sin árbol")
		eq(HUI.RoleForSpec({}), nil, "sin datos")
	end
end)

test("instalador: Forever en otro idioma usa el nombre que da el juego", function()
	local names = { [65] = "Heilig" }
	local HUI = setup({ forever = true, locale = "deDE",
		specByID = function(id) return id, names[id] end })
	eq(HUI.RoleForSpec({ class = "PALADIN", tree = "Heilig" }), "HEAL", "sagrado")
	eq(HUI.RoleForSpec({ class = "PALADIN", tree = "Schutz" }), "DPS", "protección")
	-- sin nombre del juego para esa clase no se adivina
	eq(HUI.RoleForSpec({ class = "DRUID", tree = "Wiederherstellung" }), nil, "desconocido")
	eq(HUI.RoleForSpec({ class = "WARRIOR", tree = "Waffen" }), "DPS", "guerrero")
end)

local function withLayouts()
	local HUI, env = setup()
	HUI.db = { style = { uiScale = 0.9 }, layouts = {
		A = { positions = { party = { "LEFT", "LEFT", 10, 0 } } },
		B = { positions = {} }, C = { positions = { x = 1 } } } }
	return HUI, env
end

test("instalador: restaurar sin copia no hace nada", function()
	local HUI = withLayouts()
	eq(HUI:InstallRestore(), false, "sin copia")
	eq(HUI.gameScale, 0.64, "escala")
end)

test("instalador: la copia repone diseños y escalas", function()
	local HUI, env = withLayouts()
	HUI:InstallBackup()
	eq(HUI.db.installBackup.at, 1234, "fecha")
	eq(HUI.db.installBackup.layouts.C, nil, "C no se copia")
	for _ = 1, 2 do -- la copia no se gasta al restaurar
		HUI.db.layouts.A.positions.party[3] = 500
		HUI.db.layouts.B.positions.raid = { "TOP", "TOP", 0, 0 }
		HUI.db.layouts.C.positions.x = 2
		HUI.db.style.uiScale, HUI.gameScale = 1.2, 0.53
		eq(HUI:InstallRestore(), true, "restaurado")
		eq(HUI.db.layouts.A.positions.party[3], 10, "A")
		eq(HUI.db.layouts.B.positions.raid, nil, "B")
		eq(HUI.db.layouts.C.positions.x, 2, "C intacto")
		eq(HUI.db.style.uiScale, 0.9, "tamaño de paneles")
		eq(HUI.gameScale, 0.64, "escala del juego")
	end
end)

test("instalador: restaurar en combate no toca nada", function()
	local HUI, env = withLayouts()
	HUI:InstallBackup()
	HUI.db.layouts.A.positions.party[3] = 500
	env.combat = true
	eq(HUI:InstallRestore(), false, "en combate")
	eq(HUI.db.layouts.A.positions.party[3], 500, "A")
end)

test("instalador: restaurar deja apagada la escala de interfaz si lo estaba", function()
	local HUI, env = withLayouts()
	local cvars = { useUiScale = "0" }
	env.GetCVar = function(k) return cvars[k] end
	env.SetCVar = function(k, v) cvars[k] = tostring(v) end
	local calls = 0
	function HUI:SetGameScale(v) calls = calls + 1 self.gameScale = v return true end
	HUI:InstallBackup()
	cvars.useUiScale, HUI.db.style.gameScale = "1", 0.53 -- lo que deja el instalador
	eq(HUI:InstallRestore(), true, "restaurado")
	eq(cvars.useUiScale, "0", "useUiScale")
	eq(HUI.db.style.gameScale, nil, "sin escala propia")
	eq(calls, 0, "sin SetGameScale")
	-- con una escala propia de Enso se repone aunque el CVar estuviera apagado
	HUI.db.style.gameScale, cvars.useUiScale, HUI.gameScale = 0.53, "0", 0.53
	HUI:InstallBackup()
	HUI.gameScale = 0.9
	eq(HUI:InstallRestore(), true, "restaurado con escala propia")
	eq(calls, 1, "SetGameScale")
	eq(HUI.gameScale, 0.53, "escala propia")
end)

---------------------------------------------------------------------------
-- Cambio automático de diseño y amenaza para tanques
---------------------------------------------------------------------------
-- role = rol de la especialidad que da el juego (Retail)
local function auto(role, opts)
	opts = opts or {}
	local HUI, env = setup(opts)
	env.role = role
	env.GetSpecialization = function() return 1 end
	env.C_SpecializationInfo = nil
	env.GetSpecializationInfo = function() return 1, "Spec", "", 0, env.role end
	env.UnitClass = function() return "Sacerdote", "PRIEST" end
	function HUI:PlayerSpecName() if env.role then return env.tree or "Spec" end end
	local function prof() return { positions = { party = { "TOP", "TOP", 0, 0 } } } end
	HUI.db = { style = {}, roleAuto = true, layouts = { A = prof(), B = prof(), C = prof() } }
	HUI.layoutName = "A"
	local calls = {}
	function HUI:SetLayout(name, quiet)
		calls[#calls + 1] = name .. (quiet and "" or " ruidoso")
		self.layoutName = name
	end
	local function fire(event, arg)
		env.frame.scripts.OnEvent(env.frame, event, arg)
	end
	return HUI, env, calls, fire
end

test("instalador: rol actual en Retail y en Forever", function()
	local HUI, env = auto("TANK")
	eq(HUI:CurrentSpecRole(), "TANK", "tanque")
	eq(HUI:CurrentRole(), "DPS", "rol del tanque")
	env.role = "HEALER"
	eq(HUI:CurrentRole(), "HEAL", "sanador")
	env.role = nil
	eq(HUI:CurrentSpecRole(), nil, "sin especialidad")
	eq(HUI:CurrentRole(), nil, "sin rol")
	HUI, env = auto("DAMAGER", { forever = true })
	env.tree = "Sagrado"
	eq(HUI:CurrentSpecRole(), "HEALER", "árbol sanador")
	env.tree = "Sombra"
	eq(HUI:CurrentSpecRole(), "DAMAGER", "otro árbol")
	env.role = nil
	eq(HUI:CurrentSpecRole(), nil, "sin puntos")
end)

test("instalador: el automático cambia al perfil del rol, una sola vez", function()
	local HUI, _, calls, fire = auto("HEALER")
	fire("PLAYER_SPECIALIZATION_CHANGED", "player")
	fire("PLAYER_ENTERING_WORLD")
	eq(table.concat(calls, ","), "B", "llamadas")
	HUI.layoutName, HUI.db.roleAuto = "C", true
	fire("PLAYER_ENTERING_WORLD")
	eq(table.concat(calls, ","), "B,B", "desde C")
end)

test("instalador: sin automático, sin rol o ya en su perfil no cambia", function()
	local HUI, env, calls = auto("HEALER")
	HUI.db.roleAuto = nil
	HUI:CheckRoleLayout()
	HUI.db.roleAuto, HUI.layoutName = true, "B"
	HUI:CheckRoleLayout()
	HUI.layoutName, env.role = "A", nil
	HUI:CheckRoleLayout()
	eq(#calls, 0, "llamadas")
end)

test("instalador: el automático no cambia a un perfil sin paneles colocados", function()
	local HUI, _, calls = auto("HEALER")
	HUI.db.layouts.B.positions = {}
	HUI:CheckRoleLayout()
	HUI.db.layouts.B.positions = nil
	HUI:CheckRoleLayout()
	eq(#calls, 0, "llamadas")
	eq(HUI.layoutName, "A", "se queda")
end)

test("instalador: la especialización de otro jugador no cuenta", function()
	local _, _, calls, fire = auto("HEALER")
	fire("PLAYER_SPECIALIZATION_CHANGED", "party1")
	eq(#calls, 0, "llamadas")
end)

test("instalador: en combate espera y cambia una sola vez al salir", function()
	local _, env, calls, fire = auto("HEALER")
	env.combat = true
	fire("PLAYER_SPECIALIZATION_CHANGED", "player")
	eq(#calls, 0, "en combate")
	env.combat = false
	fire("PLAYER_REGEN_ENABLED")
	fire("PLAYER_REGEN_ENABLED")
	eq(table.concat(calls, ","), "B", "llamadas")
end)

test("instalador: eventos registrados según el juego", function()
	local _, env = auto("TANK")
	eq(env.frame.events.PLAYER_SPECIALIZATION_CHANGED, true, "Retail")
	eq(env.frame.events.TRAIT_CONFIG_UPDATED, nil, "Retail sin rasgos")
	eq(env.frame.events.PLAYER_REGEN_ENABLED, true, "combate")
	_, env = auto("DAMAGER", { forever = true })
	eq(env.frame.events.TRAIT_CONFIG_UPDATED, true, "Forever")
end)

local function withThreat(HUI)
	local th = { panel = {}, updates = 0 }
	function th:Update() self.updates = self.updates + 1 end
	HUI.modules = { Threat = th }
	return th
end

-- Forever: clase y árbol con más puntos
local function forever(class, tree, locale, specByID)
	local HUI, env, calls, fire = auto("DAMAGER", { forever = true, locale = locale, specByID = specByID })
	env.UnitClass = function() return class, class end
	env.tree = tree
	return HUI, env, calls, fire
end

test("instalador: rol de tanque y sanador en Forever", function()
	for _, c in ipairs({ { "WARRIOR", "Protección", "TANK" }, { "PALADIN", "Protección", "TANK" },
		{ "WARRIOR", "Protection", "TANK", "enUS" }, { "PALADIN", "Sagrado", "HEALER" },
		{ "PALADIN", "Holy", "HEALER", "enUS" }, { "PRIEST", "Disciplina", "HEALER" },
		{ "WARRIOR", "Armas", "DAMAGER" }, { "PALADIN", "Reprensión", "DAMAGER" },
		{ "DRUID", "Combate feral", "DAMAGER" } }) do
		local HUI = forever(c[1], c[2], c[4])
		eq(HUI:CurrentSpecRole(), c[3], c[1] .. " " .. c[2])
	end
	local HUI = forever("WARRIOR", "Protección")
	eq(HUI:CurrentRole(), "DPS", "el tanque usa el diseño DPS / Tanque")
	-- otro idioma: el nombre que da el juego
	HUI = forever("WARRIOR", "Schutz", "deDE", function(id) return id, id == 73 and "Schutz" or nil end)
	eq(HUI:CurrentSpecRole(), "TANK", "deDE")
end)

test("instalador: amenaza para el tanque de Forever, nunca se oculta a la fuerza", function()
	local HUI, env, _, fire = forever("WARRIOR", "Protección")
	local th = withThreat(HUI)
	HUI.db.roleAuto = nil
	fire("PLAYER_ENTERING_WORLD")
	eq(th.tank, true, "tanque")
	env.tree = "Armas"
	fire("TRAIT_CONFIG_UPDATED")
	eq(th.tank, nil, "dps: como siempre")
	env.combat, env.tree = true, "Protección"
	fire("TRAIT_CONFIG_UPDATED")
	eq(th.tank, nil, "en combate no cambia")
	env.combat = false
	local n = th.updates
	fire("PLAYER_REGEN_ENABLED")
	eq(th.tank, true, "al salir")
	eq(th.updates, n + 1, "una vez")
end)

test("instalador: amenaza apagada en ajustes no se toca", function()
	local HUI = forever("WARRIOR", "Protección")
	local th = withThreat(HUI)
	HUI.db.threat = { enabled = false }
	HUI:UpdateTankExtras()
	eq(th.tank, nil, "apagada")
	eq(th.updates, 0, "sin Update")
end)

test("instalador: en Retail la amenaza no se toca", function()
	local HUI, env = auto("TANK")
	local th = withThreat(HUI)
	for _, combat in ipairs({ false, true }) do
		env.combat = combat
		HUI:UpdateTankExtras()
	end
	eq(th.tank, nil, "tank")
	eq(th.updates, 0, "sin Update")
	eq(HUI.tankPending, nil, "nada pendiente")
end)

test("instalador: el panel de amenaza obedece al rol", function()
	local ns, HUI = stub.new({ IS_FOREVER = true, colors = {} })
	local mod = {}
	function HUI:NewModule() return mod end
	function HUI:SafeUpper(s) return s end
	local env = setmetatable({}, { __index = _G })
	env.UnitExists = function() return false end
	env.InCombatLockdown = function() return false end
	env.UnitName = function() return "Yo" end
	env.UnitClass = function() return "Guerrero", "WARRIOR" end
	env.RAID_CLASS_COLORS = {}
	local chunk = assert(loadfile(stub.root .. "Modules/Threat.lua"))
	setfenv(chunk, env)
	chunk("Enso", ns)
	mod.panel, mod.rows = stub.frame(), {}
	mod.panel.target, mod.panel.warn = stub.frame(), stub.frame()
	HUI.colors.text, HUI.colors.accent = {}, {}
	HUI.db.locked = false
	mod:Update()
	eq(mod.panel.shown, true, "vista de ejemplo")
	-- en combate con objetivo y sin datos
	env.InCombatLockdown = function() return true end
	env.UnitExists = function(u) return u == "target" end
	env.UnitCanAttack = function() return true end
	env.IsInRaid = function() return false end
	env.GetNumSubgroupMembers = function() return 0 end
	HUI.db.locked = true
	mod:Update()
	eq(mod.panel.shown, true, "sin círculo, como siempre")
	-- el círculo de ZEN lo ocultaría; al tanque se le muestra
	function HUI:CircleOn() return true end
	function HUI:CircleCfg() return {} end
	mod:Update()
	eq(mod.panel.shown, false, "ZEN sin ser tanque")
	mod.tank = true
	mod:Update()
	eq(mod.panel.shown, true, "tanque")
end)

---------------------------------------------------------------------------
-- Ajustes del juego (paso 5)
---------------------------------------------------------------------------
-- Setup.lua + Anim.lua con CVars, chat y Modo Edición de mentira
local function game(opts)
	local HUI, env = setup(opts)
	local ns = { HUI = HUI, L = setmetatable({}, { __index = function(_, k) return k end }) }
	HUI.db, HUI.char = { style = {} }, {}
	local w = { cvars = {}, windows = {}, created = 0, colored = {}, synced = 0 }
	local function record(k, v) w.cvars[k] = v end
	env.SetCVar = record
	env.C_CVar = { SetCVar = record }
	env.SetChatColorNameByClass = function(t, on) w.colored[t] = on end
	local function window(name, shown)
		local cf = { name = name, shown = shown, isDocked = shown, messageTypeList = {} }
		function cf:AddMessageGroup(g) self.messageTypeList[#self.messageTypeList + 1] = g end
		function cf:RemoveMessageGroup(g)
			for i = #self.messageTypeList, 1, -1 do
				if self.messageTypeList[i] == g then table.remove(self.messageTypeList, i) end
			end
		end
		function cf:RemoveAllMessageGroups() self.messageTypeList = {} end
		w.windows[#w.windows + 1] = cf
		env["ChatFrame" .. #w.windows] = cf
		return cf
	end
	for _, g in ipairs({ "SAY", "LOOT", "MONEY" }) do
		(w.windows[1] or window("General", true)):AddMessageGroup(g)
	end
	window("Combat Log", false)
	env._G = env -- Setup.lua busca los marcos de chat en _G
	env.NUM_CHAT_WINDOWS = 10
	env.GetChatWindowInfo = function(i)
		local cf = w.windows[i]
		if cf then return cf.name, 12, 1, 1, 1, 1, cf.shown, false, cf.isDocked end
	end
	env.FCF_OpenNewWindow = function(name)
		w.created = w.created + 1
		return window(name, true)
	end
	env.FCF_DockFrame = function(cf) cf.shown, cf.isDocked = true, true end
	HUI.modules = { ActionBars = { SyncEditModeIcons = function() w.synced = w.synced + 1 return w.sync end } }
	local chunk = assert(loadfile(stub.root .. "Setup.lua"))
	setfenv(chunk, env)
	chunk("Enso", ns)
	stub.load("Anim.lua", ns)
	return HUI, env, w
end

local function keys(list)
	local out = {}
	for i, o in ipairs(list) do out[i] = o.key or o end
	return table.concat(out, ",")
end

test("instalador: ajustes del juego visibles según el juego", function()
	local HUI = game()
	eq(keys(HUI.GAME_OPTS), "bars,cdm,chat,anim,combat,plates", "lista")
	eq(keys(HUI:VisibleGameOpts()), "bars,cdm,chat,anim,combat,plates", "Retail")
	HUI = game({ forever = true })
	eq(keys(HUI:VisibleGameOpts()), "bars,chat,anim,combat,plates", "Forever")
end)

test("instalador: los ajustes del juego tienen texto en inglés", function()
	local HUI = game()
	local ns = {}
	stub.load("Locale.lua", ns)
	ns.SetLang("en")
	for _, o in ipairs(HUI.GAME_OPTS) do
		for _, text in ipairs({ o.title, o.desc }) do
			if ns.L[text] == text then error("sin inglés: " .. text) end
		end
	end
end)

test("instalador: el gestor de reutilizaciones solo en Retail", function()
	local HUI, _, w = game()
	eq(keys(HUI:ApplyGameOpts({ cdm = true }).applied), "cdm", "aplicado")
	eq(w.cvars.cooldownViewerEnabled, "1", "CVar")
	HUI, _, w = game({ forever = true })
	eq(#HUI:ApplyGameOpts({ cdm = true }).applied, 0, "Forever")
	eq(next(w.cvars), nil, "sin CVars")
end)

test("instalador: sin casillas no se toca nada", function()
	for _, opts in ipairs({ {}, { bars = false, cdm = false, chat = false, combat = false } }) do
		local HUI, _, w = game()
		local r = HUI:ApplyGameOpts(opts)
		eq(#r.applied, 0, "aplicados")
		eq(#r.notes, 0, "notas")
		eq(next(w.cvars), nil, "CVars")
		eq(next(w.colored), nil, "chat")
		eq(w.created + w.synced, 0, "pestañas y Modo Edición")
		eq(HUI.db.style.anim, nil, "animaciones")
	end
end)

test("instalador: animaciones encendidas de serie o apagadas", function()
	local HUI = game()
	HUI.db.style.anim = { on = true, level = 5, speed = "NORMAL" }
	local changed = 0
	HUI:OnAnimChanged(function() changed = changed + 1 end)
	HUI:ApplyGameOpts({ anim = false })
	eq(HUI.db.style.anim.on, false, "apagadas")
	eq(HUI.db.style.anim.level, 5, "el resto no se toca")
	HUI:ApplyGameOpts({ anim = true })
	eq(HUI.db.style.anim.on, true, "encendidas")
	eq(HUI.db.style.anim.level, 3, "nivel")
	eq(HUI.db.style.anim.speed, "LENTA", "velocidad")
	eq(changed, 2, "aviso a las capas")
end)

test("instalador: en combate los ajustes no se aplican", function()
	local HUI, env, w = game()
	env.combat = true
	local r = HUI:ApplyGameOpts({ bars = true, cdm = true, chat = true, anim = true, combat = true })
	eq(#r.applied, 0, "aplicados")
	eq(table.concat(r.notes), "No disponible en combate.", "nota")
	eq(next(w.cvars), nil, "CVars")
	eq(w.created + w.synced, 0, "pestañas y Modo Edición")
	eq(HUI.db.style.anim, nil, "animaciones")
end)

test("instalador: barras, 12 iconos y aviso para activarlas a mano", function()
	local HUI, env, w = game()
	env.SetActionBarToggles = function() error("taint") end
	local r = HUI:ApplyGameOpts({ bars = true })
	eq(w.synced, 1, "Modo Edición")
	eq(#r.applied, 0, "sin cambios no cuenta como aplicado")
	eq(#r.notes, 1, "nota")
	w.sync = "SAVED"
	r = HUI:ApplyGameOpts({ bars = true })
	eq(keys(r.applied), "bars", "aplicado")
	eq(#r.notes, 2, "pasos a mano y /reload")
end)

test("instalador: el aviso de las barras solo si hay alguna apagada", function()
	local HUI, env, w = game()
	env.GetActionBarToggles = function() return true, true, true, true end
	eq(#HUI:ApplyGameOpts({ bars = true }).notes, 0, "todas encendidas")
	w.sync = "SAVED"
	eq(#HUI:ApplyGameOpts({ bars = true }).notes, 1, "solo el /reload")
	w.sync = nil
	env.GetActionBarToggles = function() return true, false, true, true end
	eq(#HUI:ApplyGameOpts({ bars = true }).notes, 1, "una apagada")
	-- una barra que Enso no usa puede estar apagada
	HUI.modules.ActionBars.FreeCfg = function(_, key) return { shown = key ~= "bar3" and key < "bar6" } end
	eq(#HUI:ApplyGameOpts({ bars = true }).notes, 0, "apagada pero sin usar")
	-- las que se ocultan vacías (6 a 8 de serie) no piden nada
	HUI.modules.ActionBars.FreeCfg = function(_, key) return { shown = true, hideEmpty = key >= "bar6" } end
	env.GetActionBarToggles = function() return true, true, true, true end
	eq(#HUI:ApplyGameOpts({ bars = true }).notes, 0, "vacías ocultas")
end)

test("instalador: el chat no duplica pestañas", function()
	local HUI, _, w = game()
	for _ = 1, 2 do eq(keys(HUI:ApplyGameOpts({ chat = true }).applied), "chat", "aplicado") end
	eq(w.created, 1, "una pestaña")
	local loot = w.windows[3]
	eq(loot.name, "Botín", "nombre")
	eq(table.concat(loot.messageTypeList, ","), "LOOT,MONEY", "botín y dinero, sin repetir")
	eq(table.concat(w.windows[1].messageTypeList, ","), "SAY", "fuera de General")
	eq(w.windows[2].isDocked, true, "registro de combate")
	eq(w.cvars.chatClassColorOverride, "0", "colores de clase")
	eq(w.colored.SAY, true, "decir")
	eq(w.colored.CHANNEL1, true, "canales")
	eq(HUI.char.chatTabsDone, true, "sin el aviso de pestañas")
end)

test("instalador: el chat reutiliza la pestaña Loot que ya había", function()
	local HUI, env, w = game()
	local loot = env.FCF_OpenNewWindow("Loot")
	loot:AddMessageGroup("SKILL")
	w.created = 0
	HUI:ApplyGameOpts({ chat = true })
	eq(w.created, 0, "sin pestaña nueva")
	eq(table.concat(loot.messageTypeList, ","), "SKILL,LOOT,MONEY", "conserva lo suyo")
end)

test("instalador: sin sitio para la pestaña, se avisa y no se quita nada", function()
	local HUI, env, w = game()
	env.FCF_OpenNewWindow = function() end
	local r = HUI:ApplyGameOpts({ chat = true })
	eq(#r.applied, 0, "aplicados")
	eq(#r.notes, 1, "nota")
	eq(table.concat(w.windows[1].messageTypeList, ","), "SAY,LOOT,MONEY", "General intacto")
end)

test("instalador: opciones de combate", function()
	local HUI, _, w = game()
	HUI:ApplyGameOpts({ combat = true })
	-- el texto de Enso se alimenta del CVar del juego (y ya oculta el de Blizzard)
	eq(w.cvars.enableFloatingCombatText, "1", "con el texto de Enso")
	eq(w.cvars.nameplateShowClassColor, "1", "placas enemigas")
	eq(w.cvars.nameplateShowFriendlyClassColor, "1", "placas amigas")
	HUI, _, w = game()
	HUI.db.combattext = { enabled = false }
	HUI:ApplyGameOpts({ combat = true })
	eq(w.cvars.enableFloatingCombatText, nil, "sin el texto de Enso no se toca")
	eq(w.cvars.nameplateShowClassColor, "1", "placas")
end)
