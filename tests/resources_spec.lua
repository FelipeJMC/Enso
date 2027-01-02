local T = ...
local stub, test, eq = T.stub, T.test, T.eq

---------------------------------------------------------------------------
-- Entorno: UnitFrames.lua (y Resources.lua) cargados enteros en un entorno
-- propio. Lo que no se define aquí es un «comodín» que acepta cualquier
-- llamada (para que el archivo cargue); lo que importa a estas pruebas se
-- define a mano con el estado del juego en G.
---------------------------------------------------------------------------
local magic
do
	local mmt = {}
	mmt.__index = function() return magic end
	mmt.__call = function() return magic end
	mmt.__concat = function() return "x" end
	mmt.__add = function() return 0 end
	mmt.__sub, mmt.__mul, mmt.__div, mmt.__unm = mmt.__add, mmt.__add, mmt.__add, mmt.__add
	magic = setmetatable({}, mmt)
end

local PT = { Mana = 0, Rage = 1, Focus = 2, Energy = 3, ComboPoints = 4, Runes = 5, RunicPower = 6,
	SoulShards = 7, LunarPower = 8, HolyPower = 9, Maelstrom = 11, Chi = 12, Insanity = 13,
	ArcaneCharges = 16, Fury = 17, Essence = 19 }

-- nombres que deben ser nil (no comodín)
local NILS = { C_SpecializationInfo = true, C_EventUtils = true }

local function new(opts)
	opts = opts or {}
	local G = { class = "ROGUE", ptype = PT.Energy, token = "ENERGY", max = {}, power = {},
		combo = 0, ready = {}, specIdx = 1, specID = 0 }
	local env = setmetatable({}, { __index = function(_, k)
		if NILS[k] then return nil end
		local v = _G[k]
		if v ~= nil then return v end
		return magic
	end })
	env.CreateFrame = stub.CreateFrame
	env.UIParent = stub.CreateFrame("Frame")
	env.issecretvalue = stub.issecret
	env.Enum = { PowerType = PT, StatusBarInterpolation = {} }
	env.UnitClass = function() return "x", G.class end
	env.GetSpecialization = function() return G.specIdx end
	env.GetSpecializationInfo = function() return G.specID end
	env.UnitPowerType = function() return G.ptype, G.token end
	env.UnitPowerMax = function(_, pt) if pt == nil then pt = G.ptype end return G.max[pt] or 0 end
	env.UnitPower = function(_, pt) if pt == nil then pt = G.ptype end return G.power[pt] or 0 end
	env.UnitExists = function() return true end
	env.GetComboPoints = function() return G.combo end
	env.GetRuneCooldown = function(i) return 90, 10, G.ready[i] and true or false end
	env.GetTime = function() return 95 end
	env.PowerBarColor = { ENERGY = { r = 1, g = 0.9, b = 0.2 }, RAGE = { r = 1, g = 0, b = 0 },
		MANA = { r = 0, g = 0.5, b = 1 }, [PT.Mana] = { r = 0, g = 0.5, b = 1 } }
	env.AbbreviateNumbers = function(v)
		if stub.issecret(v) then return "<secreto>" end
		return tostring(v)
	end
	env.UnitPowerPercent = function() return G.pct or 0 end
	env.C_CurveUtil = { CreateCurve = function() return { AddPoint = function() end } end }
	env.C_Timer = stub.timers()
	env.InCombatLockdown = function() return G.combat and true or false end
	-- visor de esenciales de Blizzard (false = no existe)
	env.EssentialCooldownViewer = (not opts.noViewer) and stub.CreateFrame("Frame") or false

	local colors = setmetatable({}, { __index = function() return { 0.5, 0.5, 0.5, 1 } end })
	local modules = {}
	-- Cooldowns activo (sin cargar su archivo): un módulo falso con soportes
	if not opts.cooldowns and not opts.noCD then
		modules.Cooldowns = { name = "Cooldowns", holders = {}, redocks = 0 }
		function modules.Cooldowns:Redock() self.redocks = self.redocks + 1 end
	end
	G.printed = {}
	local HUI = setmetatable({
		db = { style = {}, unitframes = { classPower = true } },
		media = { path = "P\\", white = "W", agua = {} },
		colors = colors,
		modules = modules, movables = {},
		IS_FOREVER = opts.forever and true or false,
		isMinimal = not opts.pop and not opts.other, isAlegre = opts.pop and true or false,
	}, { __index = function() return magic end })
	function HUI:NewModule(name) local m = { name = name } modules[name] = m return m end
	function HUI:Print(...) G.printed[#G.printed + 1] = table.concat({ ... }, " ") end
	function HUI:MakeMovable(frame, key, _, o)
		frame.huiKey, frame.huiLabel = key, o and o.label
		self.movables[key] = frame
	end
	function HUI:RestorePosition() end
	function HUI:Anim(key) return G.anim and G.anim[key] or false end
	function HUI:CircleCfg() return { pips = true } end
	function HUI:UseBarTex(bar) bar.barTex = true end
	function HUI:InsetTrack() end
	function HUI:PillBar() end
	function HUI:CreateText(parent) return parent:CreateFontString() end
	function HUI:SetFont() end
	function HUI:SetBar(bar, v) bar:SetValue(v) end
	-- como Anim.lua: nada fuera de ZEN/POP; idempotente
	function HUI:AddFlow(bar)
		if not (self.isMinimal or self.isAlegre) then return end
		bar.huiFlow = bar.huiFlow or { bar = bar }
		return bar.huiFlow
	end
	function HUI:SafeRegister(f, ...) for i = 1, select("#", ...) do f:RegisterEvent((select(i, ...))) end end
	local ns = { HUI = HUI, L = setmetatable({}, { __index = function(_, k) return k end }) }

	local function load(path)
		local chunk = assert(loadfile(stub.root .. path))
		setfenv(chunk, env)
		chunk("Enso", ns)
	end
	load("Modules/UnitFrames.lua")
	local UF = modules.UnitFrames
	if opts.cooldowns then load("Modules/Cooldowns.lua") end
	if opts.resources then load("Modules/Resources.lua") end
	return { G = G, env = env, HUI = HUI, UF = UF, RS = modules.Resources, CD = modules.Cooldowns, load = load }
end

---------------------------------------------------------------------------
-- A. Lo que muestran hoy UF:UpdateClassPower (barra cp de Player) y
-- UF:CirclePips (puntos del círculo). Escritas ANTES de extraer
-- ClassResource: deben seguir igual después.
---------------------------------------------------------------------------
local function withFrames(w)
	local cp = stub.CreateFrame("StatusBar")
	cp.dividers = {}
	cp:SetWidth(100)
	w.UF.player = stub.CreateFrame("Frame")
	w.UF.player.cp = cp
	local c = stub.CreateFrame("Frame")
	c.st, c.pips, c.top, c.S = { mode = "combat" }, {}, stub.CreateFrame("Frame"), 140
	w.UF.circle = c
	return w
end

-- shown, min, max, value de la barra cp (y si hay runas a la vista)
local function cpState(w)
	w.UF:UpdateClassPower()
	local cp = w.UF.player.cp
	local runes = w.UF.runes and w.UF.runes.shown or false
	return cp.shown, cp.min, cp.max, cp.value, runes
end

-- número de puntos visibles del círculo y el valor del primero
local function pipState(w)
	w.UF:CirclePips()
	local n, val = 0, nil
	for _, p in ipairs(w.UF.circle.pips) do
		if p.shown then n = n + 1 val = p.value end
	end
	return n, val
end

local function setup(w, class, ptype, max, power, extra)
	local G = w.G
	G.class, G.ptype = class, ptype or PT.Energy
	G.max, G.power = max or {}, power or {}
	for k, v in pairs(extra or {}) do G[k] = v end
	return w
end

test("UF hoy: pícaro con 5 puntos", function()
	local w = setup(withFrames(new()), "ROGUE", PT.Energy, { [PT.ComboPoints] = 5 }, { [PT.ComboPoints] = 3 })
	local shown, mn, mx, val, runes = cpState(w)
	eq(shown, true, "cp visible") eq(mn, 0, "mín") eq(mx, 5, "máx") eq(val, 3, "valor") eq(runes, false, "runas")
	local n, pv = pipState(w)
	eq(n, 5, "puntos del círculo") eq(pv, 3, "valor de los puntos")
end)

test("UF hoy: cazador sin recurso de clase", function()
	local w = setup(withFrames(new()), "HUNTER", PT.Focus, { [PT.Focus] = 100 })
	eq((cpState(w)), false, "cp oculto")
	eq((pipState(w)), 0, "sin puntos")
end)

test("UF hoy: druida oso / gato", function()
	local w = setup(withFrames(new()), "DRUID", PT.Rage, { [PT.ComboPoints] = 5 }, { [PT.ComboPoints] = 2 })
	eq((cpState(w)), false, "oso: cp oculto")
	eq((pipState(w)), 0, "oso: sin puntos")
	w.G.ptype = PT.Energy
	local shown, _, mx, val = cpState(w)
	eq(shown, true, "gato: cp visible") eq(mx, 5, "gato: máx") eq(val, 2, "gato: valor")
	eq((pipState(w)), 5, "gato: 5 puntos")
end)

test("UF hoy: monje y mago solo en su spec", function()
	local w = setup(withFrames(new()), "MONK", PT.Energy, { [PT.Chi] = 5 }, { [PT.Chi] = 1 }, { specID = 268 })
	eq((cpState(w)), false, "monje cervecero: oculto")
	eq((pipState(w)), 0, "monje cervecero: sin puntos")
	w.G.specID = 269
	local shown, _, mx = cpState(w)
	eq(shown, true, "viajero del viento: visible") eq(mx, 5, "chi máx")
	eq((pipState(w)), 5, "viajero del viento: puntos")
	w = setup(withFrames(new()), "MAGE", PT.Mana, { [PT.ArcaneCharges] = 4 }, {}, { specID = 63 })
	eq((cpState(w)), false, "mago de fuego: oculto")
	w.G.specID = 62
	local s2, _, m2 = cpState(w)
	eq(s2, true, "arcano: visible") eq(m2, 4, "arcano: 4 cargas")
end)

test("UF hoy: máximo 0 legible oculta", function()
	local w = setup(withFrames(new()), "PALADIN", PT.Mana, { [PT.HolyPower] = 0 })
	eq((cpState(w)), false, "cp oculto")
	eq((pipState(w)), 0, "sin puntos")
end)

test("UF hoy: máximo secreto", function()
	local sec = stub.secret()
	local w = setup(withFrames(new()), "ROGUE", PT.Energy, { [PT.ComboPoints] = sec }, { [PT.ComboPoints] = 2 })
	local shown, _, mx = cpState(w)
	eq(shown, true, "cp visible con máximo secreto")
	eq(rawequal(mx, sec), true, "máximo secreto tal cual")
	eq((pipState(w)), 0, "el círculo no pinta puntos")
end)

test("UF hoy: Forever, combo clásico en el objetivo", function()
	local w = setup(withFrames(new({ forever = true })), "ROGUE", PT.Energy, {}, {}, { combo = 2 })
	local shown, _, mx, val = cpState(w)
	eq(shown, true, "sin máximo: visible igual") eq(mx, 5, "máx 5 supuesto") eq(val, 2, "valor del objetivo")
	eq((pipState(w)), 0, "el círculo no lo pinta")
	w.G.max = { [PT.ComboPoints] = 5 }
	w.G.power = { [PT.ComboPoints] = 1 }
	w.G.combo = 4
	local _, _, mx2, val2 = cpState(w)
	eq(mx2, 5, "máx del juego") eq(val2, 4, "cp: valor del objetivo")
	local n, pv = pipState(w)
	eq(n, 5, "círculo: 5 puntos") eq(pv, 1, "círculo: UnitPower")
	w.G.class, w.G.ptype = "DRUID", PT.Rage
	eq((cpState(w)), false, "druida oso en Forever: oculto")
end)

test("UF hoy: caballero de la muerte con runas", function()
	local w = setup(withFrames(new()), "DEATHKNIGHT", PT.RunicPower, {}, {}, { ready = { true, true, false, true } })
	local shown, _, _, _, runes = cpState(w)
	eq(shown, false, "cp oculto") eq(runes, true, "runas visibles")
	local n, pv = pipState(w)
	eq(n, 6, "6 puntos") eq(pv, 3, "runas listas")
end)

test("UF hoy: RECURSO DE CLASE apagado en Player", function()
	local w = setup(withFrames(new()), "ROGUE", PT.Energy, { [PT.ComboPoints] = 5 })
	w.HUI.db.unitframes.classPower = false
	eq((cpState(w)), false, "cp oculto")
	eq((pipState(w)), 5, "el círculo no depende de esa opción")
end)

---------------------------------------------------------------------------
-- B. UF.ClassResource(): kind, ptype, max, classic
---------------------------------------------------------------------------
local function CR(w) return w.UF.ClassResource() end

test("ClassResource: caballero de la muerte → RUNES", function()
	local w = setup(new(), "DEATHKNIGHT", PT.RunicPower)
	local kind, ptype, max = CR(w)
	eq(kind, "RUNES", "kind") eq(ptype, PT.Runes, "ptype") eq(max, 6, "max")
end)

test("ClassResource: pícaro → POINTS, ComboPoints, 5", function()
	local w = setup(new(), "ROGUE", PT.Energy, { [PT.ComboPoints] = 5 })
	local kind, ptype, max, classic = CR(w)
	eq(kind, "POINTS", "kind") eq(ptype, PT.ComboPoints, "ptype") eq(max, 5, "max") eq(classic, nil, "classic")
end)

test("ClassResource: cazador → nil", function()
	local w = setup(new(), "HUNTER", PT.Focus, { [PT.Focus] = 100 })
	eq(CR(w), nil, "kind")
end)

test("ClassResource: druida oso → nil, gato → POINTS", function()
	local w = setup(new(), "DRUID", PT.Rage, { [PT.ComboPoints] = 5 })
	eq(CR(w), nil, "oso")
	w.G.ptype = PT.Energy
	local kind, ptype, max = CR(w)
	eq(kind, "POINTS", "gato") eq(ptype, PT.ComboPoints, "ptype") eq(max, 5, "max")
end)

test("ClassResource: monje no viajero del viento → nil", function()
	local w = setup(new(), "MONK", PT.Energy, { [PT.Chi] = 5 }, {}, { specID = 270 })
	eq(CR(w), nil, "tejedor de niebla")
	w.G.specID = 269
	eq(CR(w), "POINTS", "viajero del viento")
end)

test("ClassResource: máximo 0 legible → nil", function()
	local w = setup(new(), "PALADIN", PT.Mana, { [PT.HolyPower] = 0 })
	eq(CR(w), nil, "kind")
end)

test("ClassResource: UnitPowerMax secreto → POINTS con max secreto", function()
	local sec = stub.secret()
	local w = setup(new(), "ROGUE", PT.Energy, { [PT.ComboPoints] = sec })
	local kind, ptype, max = CR(w)
	eq(kind, "POINTS", "kind") eq(ptype, PT.ComboPoints, "ptype")
	eq(rawequal(max, sec), true, "max secreto tal cual")
end)

test("ClassResource: Forever, combo clásico", function()
	local w = setup(new({ forever = true }), "ROGUE", PT.Energy, {})
	local kind, ptype, max, classic = CR(w)
	eq(kind, "POINTS", "kind") eq(ptype, PT.ComboPoints, "ptype") eq(max, 5, "max supuesto") eq(classic, true, "classic")
	w.G.max = { [PT.ComboPoints] = 5 }
	local _, _, max2, classic2 = CR(w)
	eq(max2, 5, "max del juego") eq(classic2, true, "classic con máximo del juego")
	w.G.class, w.G.ptype = "DRUID", PT.Rage
	eq(CR(w), nil, "druida oso")
end)

---------------------------------------------------------------------------
-- C. Modules/Resources.lua
---------------------------------------------------------------------------
local function rs(opts, class, ptype, max, power, extra)
	opts = opts or {}
	opts.resources = true
	local w = setup(new(opts), class or "ROGUE", ptype, max, power, extra)
	w.RS:Enable()
	return w
end

-- segmentos visibles y sus mín./máx./valor
local function segs(w)
	local out = {}
	for _, s in ipairs(w.RS.class.segs) do
		if s.shown then out[#out + 1] = s end
	end
	return out
end

local function fire(w, event, ...)
	w.RS.events.scripts.OnEvent(w.RS.events, event, ...)
end

test("Resources: construye PODER y RECURSO DE CLASE sin enseñar nada aún", function()
	local w = rs(nil, "ROGUE", PT.Energy, { [PT.ComboPoints] = 5, [PT.Energy] = 100 })
	local RS = w.RS
	eq(RS.power.kind, "StatusBar", "RS.power es una StatusBar")
	eq(RS.power.huiFlow ~= nil, true, "agua en el poder")
	eq(RS.class.kind, "Frame", "RS.class es un marco")
	eq(RS.frame.shown, false, "contenedor temporal oculto")
	eq(RS.power:GetParent():GetParent(), RS.frame, "poder dentro del contenedor")
	eq(RS.class:GetParent(), RS.frame, "clase dentro del contenedor")
	RS:Build()
	eq(RS.power, w.RS.power, "Build es idempotente")
end)

test("Resources: altos por estilo", function()
	local w = rs(nil, "ROGUE", PT.Energy, { [PT.ComboPoints] = 5 })
	eq(w.RS.powerBox.h, 10, "ZEN poder") eq(w.RS.class.h, 6, "ZEN clase")
	w = rs({ pop = true }, "ROGUE", PT.Energy, { [PT.ComboPoints] = 5 })
	eq(w.RS.powerBox.h, 12, "POP poder") eq(w.RS.class.h, 8, "POP clase")
end)

test("Resources: poder con color, valor y texto", function()
	local w = rs(nil, "ROGUE", PT.Energy, { [PT.Energy] = 100, [PT.ComboPoints] = 5 }, { [PT.Energy] = 75 })
	local p = w.RS.power
	eq(p.min, 0, "mín") eq(p.max, 100, "máx") eq(p.value, 75, "valor")
	eq(p.color[1], 1, "color de ENERGY (r)") eq(p.color[2], 0.9, "color de ENERGY (g)")
	eq(p.text:GetText(), "75", "texto NUM por defecto")
	w.G.pct = 60
	w.RS:SetText("PCT")
	eq(p.text:GetText(), "60%", "texto PCT")
	w.RS:SetText("NONE")
	eq(p.text.shown, false, "texto NONE oculto")
	w.RS:SetText("NUM")
	eq(p.text.shown, true, "NUM vuelve") eq(p.text:GetText(), "75", "NUM")
end)

test("Resources: poder secreto pasa tal cual", function()
	local sec, secMax = stub.secret(), stub.secret()
	local w = rs(nil, "WARRIOR", PT.Rage, { [PT.Rage] = secMax }, { [PT.Rage] = sec }, { token = "RAGE" })
	eq(rawequal(w.RS.power.value, sec), true, "valor secreto")
	eq(rawequal(w.RS.power.max, secMax), true, "máximo secreto")
	eq(w.RS.power.text:GetText(), "<secreto>", "texto formateado por el juego")
	w.RS:SetText("PCT")
	eq(w.RS.power.text:GetText(), "0%", "PCT por UnitPowerPercent")
end)

test("Resources: pícaro, un segmento por punto", function()
	local w = rs(nil, "ROGUE", PT.Energy, { [PT.ComboPoints] = 5 }, { [PT.ComboPoints] = 3 })
	eq(w.RS.class.shown, true, "clase visible")
	local s = segs(w)
	eq(#s, 5, "5 segmentos")
	for i, b in ipairs(s) do
		eq(b.min, i - 1, "mín " .. i) eq(b.max, i, "máx " .. i) eq(b.value, 3, "valor " .. i)
	end
	eq(w.RS.class.runes.shown, false, "sin runas")
end)

test("Resources: segmentos en anchos enteros con juntas iguales", function()
	local function check(w, width, n, gap, what)
		w.RS.class:SetWidth(width)
		w.RS:LayoutClass()
		local x, mn, mx = 0, math.huge, 0
		for i = 1, n do
			local b = w.RS.class.segs[i]
			eq(b.w, math.floor(b.w), what .. ": ancho entero " .. i)
			eq(b.points[1][4], x, what .. ": junta " .. i)
			mn, mx = math.min(mn, b.w), math.max(mx, b.w)
			x = x + b.w + gap
		end
		eq(x - gap, math.floor(width + 0.5), what .. ": llena el ancho")
		eq(mx - mn <= 1, true, what .. ": como mucho un punto de diferencia")
	end
	local w = rs(nil, "ROGUE", PT.Energy, { [PT.ComboPoints] = 5 }, { [PT.ComboPoints] = 3 })
	check(w, 101, 5, 2, "ZEN 101")
	check(w, 232.4, 5, 2, "ZEN 232.4")
	w = rs({ pop = true }, "ROGUE", PT.Energy, { [PT.ComboPoints] = 7 }, { [PT.ComboPoints] = 3 })
	check(w, 200, 7, 3, "POP 200")
end)

test("Vista previa de RECURSOS: colores de las barras de verdad y sitio resuelto", function()
	local w = rs(nil, "ROGUE", PT.Energy, { [PT.ComboPoints] = 5 }, { [PT.ComboPoints] = 3 })
	w.HUI.colors.text = { 0.9, 0.8, 0.7 }
	local zc = w.RS:ClassColor("POINTS")
	eq(zc[1], 0.9, "ZEN: color del texto")
	eq(segs(w)[1].color[1], 0.5, "(pintada antes del cambio)")
	w.RS:UpdateClass()
	eq(segs(w)[1].color[1], 0.9, "la barra de verdad usa el mismo")
	w = rs({ pop = true }, "ROGUE", PT.Energy, { [PT.ComboPoints] = 5 }, { [PT.ComboPoints] = 3 })
	eq(w.RS:ClassColor("POINTS"), w.UF.PIP_ON, "POP: ámbar de los puntos")
	w = rs(nil, "DEATHKNIGHT", PT.RunicPower, { [PT.RunicPower] = 100 }, {}, { specID = 250 })
	eq(w.RS:ClassColor("RUNES"), w.UF.RUNE_COLORS[250], "runas: color de la spec")
	eq(w.RS.class.runes.bars[1].color[1], w.UF.RUNE_COLORS[250][1], "la runa de verdad usa el mismo")
	-- gestor de Blizzard apagado: la vista previa ve PLAYER, no CD
	w = rs({ noViewer = true })
	eq(w.RS:Cfg().power, "CD", "pedido: CD")
	eq(w.RS:Site("power"), "PLAYER", "resuelto: Player")
	eq(w.RS:Site("class"), "PLAYER", "resuelto: Player (clase)")
end)

test("Resources: cazador sin recurso de clase", function()
	local w = rs(nil, "HUNTER", PT.Focus, { [PT.Focus] = 100 })
	eq(w.RS.class.shown, false, "clase oculta")
	eq(w.RS.power.shown, true, "el poder sigue")
end)

test("Resources: druida cambia de forma y de spec", function()
	local w = rs(nil, "DRUID", PT.Rage, { [PT.ComboPoints] = 5 }, { [PT.ComboPoints] = 1 }, { token = "RAGE" })
	eq(w.RS.class.shown, false, "oso: oculto")
	eq(w.RS.power.color[1], 1, "oso: color de ira") eq(w.RS.power.color[2], 0, "oso: color de ira (g)")
	w.G.ptype, w.G.token = PT.Energy, "ENERGY"
	fire(w, "UPDATE_SHAPESHIFT_FORM")
	eq(w.RS.class.shown, true, "gato: visible")
	eq(#segs(w), 5, "gato: 5 segmentos")
	eq(w.RS.power.color[2], 0.9, "gato: color de energía")
	w.G.class, w.G.ptype = "MONK", PT.Energy
	w.G.max = { [PT.Chi] = 6 }
	w.G.specID = 268
	fire(w, "PLAYER_SPECIALIZATION_CHANGED")
	eq(w.RS.class.shown, false, "cambio de spec sin recurso: oculto")
	w.G.specID = 269
	fire(w, "PLAYER_SPECIALIZATION_CHANGED")
	eq(#segs(w), 6, "viajero del viento: 6 chi")
end)

test("Resources: máximo secreto sin error", function()
	local sec = stub.secret()
	local w = rs(nil, "ROGUE", PT.Energy, { [PT.ComboPoints] = sec }, { [PT.ComboPoints] = 2 })
	eq(w.RS.class.shown, true, "visible")
	local s = segs(w)
	eq(#s, 1, "sin máximo conocido: una barra continua")
	eq(s[1].min, 0, "de 0") eq(rawequal(s[1].max, sec), true, "al máximo secreto")
	-- con un máximo legible anterior se siguen viendo los segmentos
	w = rs(nil, "ROGUE", PT.Energy, { [PT.ComboPoints] = 5 }, { [PT.ComboPoints] = 2 })
	w.G.max[PT.ComboPoints] = sec
	w.G.power[PT.ComboPoints] = stub.secret()
	fire(w, "UNIT_POWER_FREQUENT", "player")
	s = segs(w)
	eq(#s, 5, "último máximo legible")
	eq(rawequal(s[5].value, w.G.power[PT.ComboPoints]), true, "valor secreto tal cual")
end)

test("Resources: gotas al subir un valor legible", function()
	local w = rs(nil, "ROGUE", PT.Energy, { [PT.ComboPoints] = 5 }, { [PT.ComboPoints] = 2 })
	w.G.anim = { drops = true }
	w.G.power[PT.ComboPoints] = 3
	fire(w, "UNIT_POWER_FREQUENT", "player")
	local s = segs(w)
	eq(s[3].drop.plays, 1, "cae el tercero")
	eq(s[2].drop.plays, nil, "el segundo no")
	w.G.power[PT.ComboPoints] = stub.secret()
	fire(w, "UNIT_POWER_FREQUENT", "player")
	w.G.power[PT.ComboPoints] = 4
	fire(w, "UNIT_POWER_FREQUENT", "player")
	eq(s[4].drop.plays, nil, "tras un secreto, sin gota")
	w.G.anim = { drops = false }
	w.G.power[PT.ComboPoints] = 5
	fire(w, "UNIT_POWER_FREQUENT", "player")
	eq(s[5].drop.plays, nil, "GOTAS apagado")
end)

test("Resources: runas del caballero de la muerte", function()
	local w = rs(nil, "DEATHKNIGHT", PT.RunicPower, { [PT.RunicPower] = 100 }, {}, { ready = { true, true, true, false, false, true } })
	eq(w.RS.class.shown, true, "clase visible")
	eq(#segs(w), 0, "sin segmentos")
	local r = w.RS.class.runes
	eq(r.shown, true, "runas visibles")
	eq(#r.bars, 6, "6 runas")
	r.scripts.OnUpdate(r, 1)
	eq(r.bars[1].value, 1, "lista llena")
	eq(r.bars[4].value, 0.5, "recargando a la mitad")
	eq(r.bars[1]:GetAlpha(), 1, "lista: entera")
	eq(r.bars[4]:GetAlpha(), 0.55, "recargando: atenuada")
	-- recarga ilegible (valores secretos): llena y atenuada, como Player
	w.env.GetRuneCooldown = function(i) return stub.secret(), 10, false end
	r.scripts.OnUpdate(r, 1)
	eq(r.bars[2].value, 1, "ilegible: llena")
	eq(r.bars[2]:GetAlpha(), 0.55, "ilegible: atenuada")
	eq(type(r.scripts.OnUpdate), "function", "ilegible: se vuelve a mirar")
	-- otro personaje sin runas: se ocultan
	w.G.class = "ROGUE"
	w.G.max = { [PT.ComboPoints] = 5 }
	fire(w, "PLAYER_SPECIALIZATION_CHANGED")
	eq(r.shown, false, "runas ocultas")
	eq(#segs(w), 5, "segmentos de vuelta")
end)

test("Resources: Forever, combo en el objetivo", function()
	local w = rs({ forever = true }, "ROGUE", PT.Energy, {}, {}, { combo = 2 })
	local s = segs(w)
	eq(#s, 5, "5 supuestos") eq(s[1].value, 2, "valor de GetComboPoints")
	eq(w.RS.events.events.PLAYER_TARGET_CHANGED, true, "cambia con el objetivo")
	w.G.combo = 4
	fire(w, "PLAYER_TARGET_CHANGED")
	eq(segs(w)[1].value, 4, "nuevo objetivo")
end)

test("Resources: eventos", function()
	local w = rs(nil, "ROGUE", PT.Energy, { [PT.ComboPoints] = 5 })
	for _, e in ipairs({ "UNIT_POWER_FREQUENT", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER", "RUNE_POWER_UPDATE",
		"PLAYER_SPECIALIZATION_CHANGED", "UPDATE_SHAPESHIFT_FORM", "PLAYER_ENTERING_WORLD" }) do
		eq(w.RS.events.events[e], true, e)
	end
	-- otra unidad no repinta
	w.G.power[PT.ComboPoints] = 4
	fire(w, "UNIT_POWER_FREQUENT", "target")
	eq(segs(w)[1].value, 0, "target no cuenta")
end)

test("Resources: agua en el poder, en cada segmento y en cada runa (solo ZEN/POP)", function()
	for _, o in ipairs({ { name = "ZEN", want = true }, { name = "POP", pop = true, want = true },
		{ name = "otro estilo", other = true, want = false } }) do
		local w = rs({ pop = o.pop, other = o.other }, "ROGUE", PT.Energy, { [PT.ComboPoints] = 5 })
		local RS = w.RS
		eq(RS.power.huiFlow ~= nil, o.want, o.name .. ": poder")
		eq(#RS.class.segs, 10, o.name .. ": 10 segmentos construidos")
		for i, s in ipairs(RS.class.segs) do eq(s.huiFlow ~= nil, o.want, o.name .. ": segmento " .. i) end
		eq(#RS.class.runes.bars, 6, o.name .. ": 6 runas construidas")
		for i, b in ipairs(RS.class.runes.bars) do eq(b.huiFlow ~= nil, o.want, o.name .. ": runa " .. i) end
	end
end)

test("Resources: runas solo se repintan con sus eventos", function()
	local w = rs(nil, "DEATHKNIGHT", PT.RunicPower, { [PT.RunicPower] = 100 }, {}, { ready = { true, true, true, true, true, false } })
	local r = w.RS.class.runes
	r.scripts.OnUpdate(r, 1) -- recarga
	r.elapsed = 0
	local b1 = r.bars[1]
	b1.color = nil
	fire(w, "UNIT_POWER_FREQUENT", "player")
	eq(b1.color, nil, "poder rúnico: sin repintar las runas")
	eq(r.elapsed, 0, "poder rúnico: sin forzar el repintado")
	eq(w.RS.class.shown, true, "siguen a la vista")
	fire(w, "RUNE_POWER_UPDATE")
	eq(b1.color ~= nil, true, "RUNE_POWER_UPDATE repinta")
	eq(r.elapsed, 1, "y fuerza el siguiente tick")
	b1.color = nil
	fire(w, "PLAYER_SPECIALIZATION_CHANGED")
	eq(b1.color ~= nil, true, "cambio de spec repinta")
end)

---------------------------------------------------------------------------
-- D. Colocación: sitio de cada barra, pila de Cooldowns, Player y círculo
---------------------------------------------------------------------------
test("ResolveSite: CD vuelve a PLAYER sin Cooldowns listo", function()
	local RS = rs().RS
	eq(RS.ResolveSite("power", { power = "CD" }, false), "PLAYER", "poder CD sin gestor")
	eq(RS.ResolveSite("power", { power = "CD" }, true), "CD", "poder CD con gestor")
	eq(RS.ResolveSite("class", { class = "CIRCLE" }, false, true), "CIRCLE", "clase en el círculo")
	eq(RS.ResolveSite("class", { class = "CIRCLE" }, true, false), "PLAYER", "sin círculo (o sin puntos): Player")
	eq(RS.ResolveSite("class", { class = "CIRCLE" }, true), "PLAYER", "sin saber del círculo: Player")
	eq(RS.ResolveSite("class", { class = "CD" }, true, false), "CD", "CD no depende del círculo")
	eq(RS.ResolveSite("class", { class = "CD" }, false), "PLAYER", "clase CD sin gestor")
	eq(RS.ResolveSite("class", { class = "CD" }, true), "CD", "clase CD con gestor")
	eq(RS.ResolveSite("power", { power = "FREE" }, false), "FREE", "poder libre no depende del gestor")
	eq(RS.ResolveSite("power", { power = "PLAYER" }, true), "PLAYER", "poder en Player")
	eq(RS.ResolveSite("power", {}, true), "CD", "sin valor: el de serie")
	eq(RS.ResolveSite("class", { class = "FREE" }, true), "CD", "valor no válido: el de serie")
end)

test("RECURSO DE CLASE = CÍRCULO: sin círculo o sin sus puntos, a Player (y vuelve)", function()
	local w = withFrames(rs(nil, "ROGUE", PT.Energy, { [PT.ComboPoints] = 5 }, { [PT.ComboPoints] = 3 }))
	w.HUI.hasCircle = true
	w.HUI.db.cooldowns.res.class = "CIRCLE"
	w.RS:Apply()
	eq(w.HUI:ResSite("class"), "CIRCLE", "círculo con puntos")
	-- PUNTOS DE CLASE apagados en HUB › CIRCLE (CircleApply avisa a RECURSOS;
	-- sin cara real del círculo: solo el aviso)
	local face = w.UF.circle
	local function apply() w.UF.circle = nil w.UF:CircleApply() w.UF.circle = face end
	w.HUI:CircleCfg().pips = false
	apply()
	eq(w.HUI:ResSite("class"), "PLAYER", "sin puntos: Player")
	eq((cpState(w)), true, "Player dibuja el recurso de clase")
	w.HUI:CircleCfg().pips = true
	apply()
	eq(w.HUI:ResSite("class"), "CIRCLE", "puntos otra vez: círculo")
	eq((cpState(w)), false, "Player lo suelta")
	-- círculo apagado (recarga)
	w.HUI:CircleCfg().enabled = false
	w.RS:Apply()
	eq(w.HUI:ResSite("class"), "PLAYER", "sin círculo: Player")
	w.HUI:CircleCfg().enabled = true
	w.HUI.hasCircle = false
	w.RS:Apply()
	eq(w.HUI:ResSite("class"), "PLAYER", "estilo sin círculo: Player")
end)

local function chain(list)
	local out = {}
	for _, e in ipairs(list) do out[#out + 1] = e[1] .. "<" .. e[2] end
	return table.concat(out, ",")
end

test("DockChain: orden de la pila en el círculo y fuera", function()
	local CD = new({ cooldowns = true }).CD
	eq(chain(CD:DockChain("TOP", true, true)), "res<ANCHOR,uti<res,ess<uti", "TOP en el círculo")
	eq(chain(CD:DockChain("BOTTOM", true, true)), "uti<ANCHOR,ess<uti,res<ess", "BOTTOM en el círculo")
	eq(chain(CD:DockChain(nil, false, true)), "ess<ANCHOR", "sin recursos ni utilidades")
	eq(chain(CD:DockChain(nil, true, true)), "uti<ANCHOR,ess<uti", "como antes en el círculo")
	eq(chain(CD:DockChain("TOP", false, false)), "res<ANCHOR", "solo recursos")
	eq(chain(CD:DockChain("TOP", true, true, true)), "res<ANCHOR,ess<res,uti<ess", "TOP bajo Player/Target")
	eq(chain(CD:DockChain("BOTTOM", true, true, true)), "ess<ANCHOR,uti<ess,res<uti", "BOTTOM bajo Player/Target")
end)

test("RS:Cfg rellena un perfil vacío (por estilo)", function()
	local w = rs()
	local c = w.RS:Cfg()
	eq(c.power, "CD", "power") eq(c.class, "CD", "class") eq(c.pos, "TOP", "pos")
	eq(c.text, "NUM", "text") eq(c.width, "ROWS", "width")
	eq(c.hp, 10, "ZEN alto del poder") eq(c.hc, 6, "ZEN alto del recurso")
	eq(c.vis, "ALWAYS", "vis como las filas") eq(c.ooc, 100, "ooc como las filas")
	eq(w.HUI.db.cooldowns.res, c, "en db.cooldowns.res (perfil del estilo)")
	local p = rs({ pop = true }).RS:Cfg()
	eq(p.hp, 12, "POP alto del poder") eq(p.hc, 8, "POP alto del recurso")
	w = rs()
	w.HUI.db.cooldowns.res = { power = "FREE", hp = 14 }
	c = w.RS:Cfg()
	eq(c.power, "FREE", "respeta lo guardado") eq(c.hp, 14, "alto guardado") eq(c.class, "CD", "rellena lo que falta")
end)

test("Sitios: gestor listo, sin visor, otro estilo", function()
	local w = rs()
	eq(w.HUI:ResSite("power"), "CD", "ZEN: poder en CD")
	eq(w.HUI:ResSite("class"), "CD", "ZEN: clase en CD")
	w = rs({ noViewer = true })
	eq(w.HUI:ResSite("power"), "PLAYER", "sin visor: poder a Player")
	eq(w.HUI:ResSite("class"), "PLAYER", "sin visor: clase a Player")
	w = rs({ noCD = true })
	eq(w.HUI:ResSite("power"), "PLAYER", "Cooldowns apagado: poder a Player")
	w = rs()
	w.HUI.db.cooldowns.enabled = false
	w.RS:Apply()
	eq(w.HUI:ResSite("power"), "PLAYER", "Cooldowns desactivado en MODULES")
	w = rs({ other = true })
	eq(w.HUI:ResSite("power"), nil, "otro estilo: como siempre")
	eq(w.RS.events.events and w.RS.events.events.UNIT_POWER_FREQUENT or nil, nil, "otro estilo: sin eventos frecuentes")
end)

test("Sin trabajo si Player dibuja las dos barras", function()
	local w = rs({ noViewer = true }, "ROGUE", PT.Energy, { [PT.Energy] = 100, [PT.ComboPoints] = 5 }, { [PT.Energy] = 40 })
	eq(w.RS.events.events.UNIT_POWER_FREQUENT, nil, "sin UNIT_POWER_FREQUENT")
	eq(w.RS.power.value, 0, "el poder no se actualiza")
	eq(w.RS.power:GetParent():GetParent(), w.RS.frame, "aparcado en el contenedor oculto")
	eq(w.RS.frame.shown, false, "contenedor oculto")
	-- poder libre: vuelve a trabajar y va a su soporte movible
	w.HUI.db.cooldowns.res.power = "FREE"
	w.RS:Apply()
	eq(w.RS.events.events.UNIT_POWER_FREQUENT, true, "FREE: eventos de vuelta")
	eq(w.RS.power.value, 40, "FREE: valor")
	eq(w.RS.powerBox:GetParent(), w.RS.free, "FREE: en su soporte")
	eq(w.RS.free.shown, true, "FREE: soporte visible")
	eq(w.HUI.movables[w.RS.free.huiKey], w.RS.free, "FREE: en MOVE UI")
	eq(w.RS.free.huiLabel, "Poder", "FREE: etiqueta")
	w.HUI.db.cooldowns.res.power = "PLAYER"
	w.RS:Apply()
	eq(w.RS.free.shown, false, "PLAYER: soporte oculto")
	eq(w.HUI.movables[w.RS.free.huiKey], nil, "PLAYER: fuera de MOVE UI")
end)

test("El visor de Blizzard se oculta: CD vuelve a Player y regresa", function()
	local w = rs(nil, "ROGUE", PT.Energy, { [PT.ComboPoints] = 5 })
	local v = w.env.EssentialCooldownViewer
	eq(type(v.scripts.OnHide), "function", "OnHide enganchado")
	v:Hide()
	v.scripts.OnHide(v)
	w.env.C_Timer.fire()
	eq(w.HUI:ResSite("power"), "PLAYER", "oculto: Player")
	eq(w.RS.events.events.UNIT_POWER_FREQUENT, nil, "oculto: sin eventos frecuentes")
	v:Show()
	v.scripts.OnShow(v)
	w.env.C_Timer.fire()
	eq(w.HUI:ResSite("power"), "CD", "visible: CD")
	eq(w.RS.events.events.UNIT_POWER_FREQUENT, true, "visible: eventos")
end)

-- Player falso con piel: poder, filo, texto y lo de debajo
local function withSkin(w)
	withFrames(w)
	local f = w.UF.player
	local sk = {} -- (tabla simple: ApplyTextOffsets no encuentra textos)
	sk.power, sk.powerOuter, sk.pwText = stub.CreateFrame("StatusBar"), stub.CreateFrame("Frame"), stub.CreateFrame("Frame")
	sk.placed = 0
	sk.placeBelow = function() sk.placed = sk.placed + 1 end
	sk.placeCP = function() end
	f.skins, f.shape, f.unit = { MINIMAL = sk }, "MINIMAL", "player"
	return w, sk
end

test("Player oculta poder y recurso de clase fuera de PLAYER", function()
	local w, sk = withSkin(rs(nil, "ROGUE", PT.Energy, { [PT.ComboPoints] = 5 }, { [PT.ComboPoints] = 2 }))
	w.UF:ApplyResSites()
	eq(sk.power.shown, false, "barra de poder oculta") eq(sk.powerOuter.shown, false, "filo oculto")
	eq(sk.pwText.shown, false, "texto oculto")
	eq(sk.placed, 1, "lo de debajo sube")
	eq((cpState(w)), false, "cp oculto (clase en CD)")
	eq((pipState(w)), 0, "círculo sin puntos (clase en CD)")
	w.HUI.db.cooldowns.res.class = "CIRCLE"
	w.RS:Apply()
	eq((pipState(w)), 5, "CIRCLE: puntos en el círculo")
	eq((cpState(w)), false, "CIRCLE: cp oculto")
	eq(w.RS.class:GetParent(), w.RS.frame, "CIRCLE: la barra de Resources aparcada")
	w.HUI.db.cooldowns.res.class = "PLAYER"
	w.HUI.db.cooldowns.res.power = "PLAYER"
	w.RS:Apply()
	eq((cpState(w)), true, "PLAYER: cp visible")
	eq((pipState(w)), 0, "PLAYER: círculo sin puntos")
	eq(sk.power.shown, true, "PLAYER: barra de poder visible")
	eq(sk.pwText.shown, true, "PLAYER: texto visible")
	eq(sk.placed, 2, "PLAYER: lo de debajo vuelve a su sitio")
end)

test("Otro estilo: Player y círculo como siempre", function()
	local w, sk = withSkin(rs({ other = true }, "ROGUE", PT.Energy, { [PT.ComboPoints] = 5 }))
	w.UF:ApplyResSites()
	eq(sk.power.shown, true, "poder visible") eq(sk.placed, 0, "sin recolocar")
	eq((cpState(w)), true, "cp visible")
	eq((pipState(w)), 5, "puntos del círculo")
end)

test("Cambiar sitios en combate: Player se recoloca al salir", function()
	local w, sk = withSkin(rs({ noViewer = true }, "ROGUE", PT.Energy, { [PT.ComboPoints] = 5 }))
	w.UF:ApplyResSites()
	eq(sk.power.shown, true, "fuera de combate: Player con poder")
	w.G.combat = true
	w.HUI.db.cooldowns.res.power = "FREE"
	w.RS:Apply()
	eq(sk.placed, 0, "en combate: sin recolocar Player")
	eq(w.UF.pendingRes, true, "pendiente")
	w.G.combat = false
	w.UF:OnRegenRes()
	eq(sk.placed, 1, "al salir: recolocado")
	eq(sk.power.shown, false, "al salir: poder oculto en Player")
	eq(w.UF.pendingRes, false, "nada pendiente")
end)

test("Cambio de forma: la pila cierra el hueco", function()
	local w = rs(nil, "DRUID", PT.Rage, { [PT.ComboPoints] = 5 }, {}, { token = "RAGE" })
	w.CD.resHolder = stub.CreateFrame("Frame")
	w.HUI.db.cooldowns.res.power = "FREE"
	w.RS:Apply()
	local CD = w.CD
	eq(w.RS:HasCD(), false, "oso, poder libre: nada en CD")
	local n = CD.redocks
	w.G.ptype, w.G.token = PT.Energy, "ENERGY"
	fire(w, "UPDATE_SHAPESHIFT_FORM")
	eq(w.RS:HasCD(), true, "gato: puntos en CD")
	eq(CD.redocks, n + 1, "gato: se recoloca la pila")
	fire(w, "UNIT_POWER_FREQUENT", "player")
	eq(CD.redocks, n + 1, "sin cambio de tipo: sin recolocar")
	w.G.ptype, w.G.token = PT.Rage, "RAGE"
	fire(w, "UPDATE_SHAPESHIFT_FORM")
	eq(w.RS:HasCD(), false, "oso otra vez: nada en CD")
	eq(CD.redocks, n + 2, "oso: se recoloca la pila")
end)

test("Pila real: el soporte de recursos se salta si no ocupa sitio", function()
	local w = new({ cooldowns = true, resources = true })
	setup(w, "HUNTER", PT.Focus, { [PT.Focus] = 100 })
	local CD = w.CD
	w.env.EssentialCooldownViewer = stub.CreateFrame("Frame")
	CD:BuildHolders()
	w.RS:Enable()
	eq(CD.resHolder ~= nil, true, "soporte res creado")
	eq(w.RS:HasCD(), true, "cazador: el poder ocupa sitio")
	eq(w.RS.powerBox:GetParent(), CD.resHolder, "poder en el soporte de CD")
	w.HUI.db.cooldowns.res.power = "PLAYER"
	w.RS:Apply()
	eq(w.RS:HasCD(), false, "cazador con poder en Player: nada en CD")
	eq(CD.resHolder.shown, false, "soporte res oculto")
end)

test("Migración: valores de serie y un aviso en el chat una vez", function()
	local w = rs()
	eq(#w.G.printed, 1, "un aviso")
	eq(w.G.printed[1]:find("Cooldowns", 1, true) ~= nil, true, "habla de Cooldowns")
	eq(w.HUI.db.resNotice, true, "marcado")
	eq(w.HUI.db.cooldowns.res.power, "CD", "valores de serie")
	-- otro perfil sin res (otro estilo guardado): sin repetir el aviso
	w.HUI.db.cooldowns.res = nil
	w.RS:Migrate()
	eq(#w.G.printed, 1, "sin segundo aviso")
	eq(w.HUI.db.cooldowns.res.power, "CD", "valores de serie otra vez")
	-- perfil ya migrado: nada
	w = rs()
	w.G.printed = {}
	w.RS:Migrate()
	eq(#w.G.printed, 0, "ya migrado")
	w = rs({ other = true })
	eq(#w.G.printed, 0, "otro estilo: sin aviso")
	eq(w.HUI.db.cooldowns == nil or w.HUI.db.cooldowns.res == nil, true, "otro estilo: sin tocar el perfil")
end)

---------------------------------------------------------------------------
-- E. Revisión final: filas sueltas, combate, ancho en vertical, aviso
---------------------------------------------------------------------------
-- Cooldowns de verdad con el círculo a la vista; cdb = db.cooldowns de partida
local function realStack(cdb, class, ptype, max)
	local w = new({ cooldowns = true, resources = true })
	setup(w, class or "HUNTER", ptype or PT.Focus, max or { [PT.Focus] = 100 })
	local circle = stub.CreateFrame("Frame")
	circle.IsVisible = function() return true end
	w.circle = circle
	w.env._G = setmetatable({ Enso_Circle = circle }, { __index = w.env })
	w.HUI.db.cooldowns = cdb
	w.HUI.db.positions = {}
	w.env.EssentialCooldownViewer = stub.CreateFrame("Frame")
	w.CD:BuildHolders()
	w.RS:Enable()
	return w
end

local function only(f)
	eq(#f.points, 1, "un solo anclaje")
	return f.points[1]
end

test("Filas sueltas: RECURSOS ARRIBA va encima de la fila suelta y anclado a ella", function()
	local w = realStack({ rows = { uti = { free = true }, ess = { free = true } }, res = { pos = "TOP" } })
	local CD = w.CD
	local p = only(CD.resHolder)
	eq(p[1], "BOTTOM", "su borde de abajo") eq(p[2], CD.holders.uti, "en la fila de utilidades (suelta)")
	eq(p[3], "TOP", "encima de ella") eq(p[5], 6, "con la separación de la pila")
	-- (anclado a la fila: si se arrastra, la sigue)
	-- utilidades colocada y esenciales suelta: bajo el círculo como siempre
	w.HUI.db.cooldowns.rows = { ess = { free = true } }
	CD:Redock()
	p = only(CD.resHolder)
	eq(p[1], "TOP", "colocadas: arriba") eq(p[2], w.circle, "bajo el círculo") eq(p[5], -12, "a 12")
	p = only(CD.holders.uti)
	eq(p[2], CD.resHolder, "utilidades bajo los recursos")
end)

test("Filas sueltas: RECURSOS ABAJO bajo la última fila suelta", function()
	local w = realStack({ rows = { uti = { free = true }, ess = { free = true } }, res = { pos = "BOTTOM" } })
	local p = only(w.CD.resHolder)
	eq(p[1], "TOP", "arriba") eq(p[2], w.CD.holders.ess, "de la fila de esenciales") eq(p[3], "BOTTOM", "bajo ella")
end)

test("Soltar una fila arrastrándola: los recursos ARRIBA pasan a ella", function()
	local w = realStack({ res = { pos = "TOP" } })
	local CD = w.CD
	eq(only(CD.resHolder)[2], w.circle, "todo colocado: bajo el círculo")
	CD:Undock("uti")
	local p = only(CD.resHolder)
	eq(p[2], CD.holders.uti, "ahora sobre la fila suelta") eq(p[1], "BOTTOM", "encima")
end)

test("Distribución MINIMAL con filas sueltas: RECURSOS ENCIMA pasa a DEBAJO", function()
	local function arrange(cdb)
		local w = realStack(cdb)
		w.load("Modules/Arrange.lua")
		function w.HUI:ScreenRect() end -- (sin pantalla: nada que esquivar)
		function w.HUI:ZoneRect() return 0, 1920 end
		w.env.geterrorhandler = function() return error end
		w.HUI:Arrange("MINIMAL", true)
		return w
	end
	-- filas colocadas: la distribución no toca la posición
	local w = arrange({ res = { pos = "TOP" } })
	eq(w.HUI.db.cooldowns.res.pos, "TOP", "filas en la pila: sigue ENCIMA")
	eq(only(w.CD.resHolder)[2], w.circle, "colocadas: bajo el círculo")
	-- el estándar de ZEN suelta las filas (ApplyMinimalStd, al cargar) en un
	-- perfil que ya tenía RECURSOS ENCIMA; luego la distribución coloca
	w = arrange({ rows = { ess = { free = true }, uti = { free = true }, buff = { free = true } }, res = { pos = "TOP" } })
	eq(w.HUI.db.cooldowns.res.pos, "BOTTOM", "filas sueltas: DEBAJO")
	eq(only(w.CD.resHolder)[2], w.CD.holders.ess, "bajo las esenciales, lejos del círculo")
	-- otro estilo: nada
	w = realStack({ rows = { ess = { free = true } }, res = { pos = "TOP" } })
	w.load("Modules/Arrange.lua")
	w.HUI.isMinimal = false
	w.HUI:MinimalResBelow()
	eq(w.HUI.db.cooldowns.res.pos, "TOP", "otro estilo: sin tocar")
end)

test("RESTABLECER de Cooldowns: RECURSOS también vuelve a los de serie", function()
	local w = realStack({ res = { power = "PLAYER", class = "PLAYER", pos = "BOTTOM", hp = 18, text = "PCT" } })
	eq(w.HUI:ResSite("power"), "PLAYER", "antes: Player")
	w.CD:Reset()
	local c = w.HUI.db.cooldowns.res
	eq(c.power, "CD", "poder") eq(c.class, "CD", "clase") eq(c.pos, "TOP", "posición")
	eq(c.hp, 10, "alto del poder del estilo") eq(c.text, "NUM", "texto")
	eq(w.HUI:ResSite("power"), "CD", "aplicado: poder en Cooldowns")
	eq(w.RS.powerBox.h, 10, "alto aplicado")
	eq(only(w.CD.resHolder)[2], w.circle, "en la pila, bajo el círculo")
end)

test("Ciclo: el círculo se oculta y vuelve (las filas invierten el orden)", function()
	for _, res in ipairs({ "TOP", "BOTTOM", "PLAYER" }) do
		local cdb = res == "PLAYER" and { res = { power = "PLAYER", class = "PLAYER" } } or { res = { pos = res } }
		local w = realStack(cdb)
		local CD, H = w.CD, w.CD.holders
		w.circle.IsVisible = function() return false end
		CD:Redock()
		eq(only(H.uti)[2], H.ess, res .. ": sin círculo, utilidades cuelga de esenciales")
		-- OnShow del círculo → Redock: esenciales primero, hacia utilidades
		w.circle.IsVisible = function() return true end
		CD:Redock()
		eq(only(H.ess)[2], H.uti, res .. ": con círculo, esenciales bajo utilidades")
		local up = only(H.uti)[2]
		eq(up == w.circle or up == CD.resHolder, true, res .. ": utilidades bajo el círculo (o los recursos)")
		-- y otra vez sin círculo
		w.circle.IsVisible = function() return false end
		CD:Redock()
		eq(only(H.uti)[2], H.ess, res .. ": de vuelta sin círculo")
	end
end)

test("Estándar de ZEN (ApplyMinimalStd): suelta las filas y RECURSOS ENCIMA pasa a DEBAJO", function()
	local function std(res)
		local w = rs()
		w.load("Modules/Arrange.lua")
		w.HUI.layout = false -- (sin escalas guardadas)
		w.HUI.db.minimalStd = nil
		w.HUI.db.cooldowns = { res = res }
		w.HUI:ApplyMinimalStd()
		return w.HUI.db.cooldowns
	end
	local c = std({ pos = "TOP", power = "PLAYER" })
	eq(c.rows.ess.free, true, "filas sueltas")
	eq(c.res.pos, "BOTTOM", "ENCIMA → DEBAJO")
	eq(c.res.power, "PLAYER", "lo demás, igual")
	eq(std({ pos = "BOTTOM" }).res.pos, "BOTTOM", "DEBAJO se queda")
	eq(std(nil).res, nil, "sin RECURSOS aún: lo hará la migración")
end)

test("Migración con filas sueltas (estándar de ZEN): POSICIÓN = DEBAJO", function()
	local w = realStack({ rows = { uti = { free = true }, ess = { free = true }, buff = { free = true } } })
	eq(w.HUI.db.cooldowns.res.pos, "BOTTOM", "debajo")
	eq(only(w.CD.resHolder)[2], w.CD.holders.ess, "bajo las esenciales, lejos del círculo")
	w = realStack({})
	eq(w.HUI.db.cooldowns.res.pos, "TOP", "colocadas en el círculo: encima")
	eq(w.RS.FreeRows({ place = "FREE" }), true, "COLOCACIÓN antigua LIBRE")
	eq(w.RS.FreeRows({ rows = { buff = { free = true } } }), false, "solo los buffs sueltos no cuentan")
	eq(w.RS.FreeRows(nil), false, "sin ajustes")
end)

-- soporte de recursos protegido (anclado a algo seguro) y en combate
local function lockIn(w)
	w.CD.resHolder = w.CD.resHolder or stub.CreateFrame("Frame")
	w.CD.resHolder.IsProtected = function() return true end
	w.G.combat = true
end

test("Combate con soporte protegido: Apply espera y no cambia los sitios de Player", function()
	local w, sk = withSkin(rs(nil, "ROGUE", PT.Energy, { [PT.ComboPoints] = 5 }))
	w.CD.resHolder = stub.CreateFrame("Frame")
	w.RS:Apply()
	w.UF:ApplyResSites()
	local placed = sk.placed
	eq(w.HUI:ResSite("power"), "CD", "de partida en CD")
	lockIn(w)
	w.HUI.db.cooldowns.res.power = "PLAYER"
	w.RS:Apply()
	eq(w.HUI:ResSite("power"), "CD", "en combate: sitios viejos")
	eq(w.RS.pendingApply, true, "pendiente")
	eq(sk.placed, placed, "Player sin tocar")
	eq(sk.power.shown, false, "Player sigue sin su barra de poder")
	w.G.combat = false
	fire(w, "PLAYER_REGEN_ENABLED")
	eq(w.RS.pendingApply, nil, "nada pendiente")
	eq(w.HUI:ResSite("power"), "PLAYER", "al salir: sitio nuevo")
	eq(sk.power.shown, true, "al salir: Player con su poder")
end)

test("Druida oso → gato en combate con soporte protegido: los puntos esperan su sitio", function()
	local w = rs(nil, "DRUID", PT.Rage, { [PT.ComboPoints] = 5 }, {}, { token = "RAGE" })
	w.CD.resHolder = stub.CreateFrame("Frame")
	w.RS:Apply()
	eq(w.RS.class.shown, false, "oso: sin puntos")
	lockIn(w)
	w.G.ptype, w.G.token = PT.Energy, "ENERGY"
	fire(w, "UPDATE_SHAPESHIFT_FORM")
	eq(w.RS.pendingPlace, true, "colocación pendiente")
	eq(w.RS.class.shown, false, "gato en combate: sin enseñar (no pisa la primera fila)")
	fire(w, "UNIT_POWER_FREQUENT", "player")
	eq(w.RS.class.shown, false, "siguen ocultos con cada evento")
	w.G.combat = false
	fire(w, "PLAYER_REGEN_ENABLED")
	eq(w.RS.class.shown, true, "al salir: a la vista")
	eq(w.RS.class:GetParent(), w.CD.resHolder, "en su sitio de la pila")
	eq(w.RS.placedClass, true, "colocados")
end)

test("ANCHO = COMO LAS FILAS con esenciales en VERTICAL: ancho propio", function()
	local w = realStack({ res = { pos = "TOP" } })
	local CD = w.CD
	CD.holders.ess:SetWidth(300)
	eq(w.RS:Width(), 300, "horizontal: el de la fila")
	w.HUI.db.cooldowns.rows = { ess = { dir = "V" } }
	CD.holders.ess:SetWidth(46)
	eq(CD:RowsWidth(), nil, "vertical: sin ancho de fila")
	eq(w.RS:Width(), 232, "vertical: el propio de serie")
	w.HUI.db.cooldowns.res.w = 180
	eq(w.RS:Width(), 180, "vertical: el propio guardado")
end)

test("Aviso de la migración: solo cuando las barras pasan a Cooldowns", function()
	local w = rs({ noViewer = true })
	eq(#w.G.printed, 0, "sin gestor: sin aviso")
	eq(w.HUI.db.cooldowns.res ~= nil, true, "migrado igual")
	eq(w.HUI.db.resNotice, "DUE", "aviso pendiente")
	w.env.EssentialCooldownViewer = stub.CreateFrame("Frame")
	w.RS:Refresh()
	eq(#w.G.printed, 1, "el gestor aparece: aviso")
	eq(w.HUI.db.resNotice, true, "marcado")
	w.RS:Apply()
	eq(#w.G.printed, 1, "una sola vez")
end)

test("PODER SUELTA → CD → SUELTA con MOVE UI abierto: el recuadro vuelve", function()
	local w = rs(nil, "HUNTER", PT.Focus, { [PT.Focus] = 100 })
	w.HUI.db.locked = false
	w.HUI.db.cooldowns.res.power = "FREE"
	w.RS:Apply()
	local ov = stub.CreateFrame("Frame")
	w.RS.free.huiOverlay = ov
	w.HUI.db.cooldowns.res.power = "CD"
	w.RS:Apply()
	eq(ov.shown, false, "en CD: recuadro oculto")
	w.HUI.db.cooldowns.res.power = "FREE"
	w.RS:Apply()
	eq(ov.shown, true, "suelta otra vez: recuadro a la vista")
	w.HUI.db.locked = true
	w.RS:Apply()
	eq(ov.shown, false, "bloqueado: sin recuadro")
end)

---------------------------------------------------------------------------
-- F. Círculo en combate: onda y fundido que no distraen
---------------------------------------------------------------------------
test("Onda al recibir daño: como mucho una cada 1,5 s", function()
	local UF = new().UF
	local c = {}
	eq(UF.RippleDue(c, 10), true, "la primera")
	eq(UF.RippleDue(c, 10.5), false, "medio segundo después: no")
	eq(UF.RippleDue(c, 11.4), false, "aún no")
	eq(UF.RippleDue(c, 11.5), true, "a los 1,5 s")
	eq(UF.RippleDue(c, 12), false, "y vuelve a esperar")
end)

test("Fundido del centro: al entrar en combate sí, entre modos de combate no", function()
	local F = new().UF.CircleFades
	eq(F(nil, "idle", false, nil), false, "primer modo: no")
	eq(F("idle", "idle", false, false), false, "sin cambio: no")
	eq(F("idle", "combat", true, false), true, "entrar en combate")
	eq(F("idle", "cast", true, false), true, "entrar lanzando")
	eq(F("combat", "idle", false, true), true, "salir de combate")
	eq(F("rest", "idle", false, false), true, "reposo ↔ descanso")
	eq(F("mount", "combat", true, true), true, "montura → combate")
	eq(F("idle", "cast", false, false), true, "lanzar fuera de combate")
	for _, m in ipairs({ { "combat", "cast" }, { "cast", "combat" }, { "combat", "channel" },
		{ "combat", "target" }, { "cast", "fail" }, { "fail", "combat" }, { "combat", "low" } }) do
		eq(F(m[1], m[2], true, true), false, m[1] .. " → " .. m[2] .. " en combate")
	end
end)

---------------------------------------------------------------------------
-- G. Sin ciclos de anclaje recursos ↔ fila (el stub da error como WoW)
---------------------------------------------------------------------------
test("Ciclo: fila suelta vuelve a la pila con RECURSOS ARRIBA (ApplyPlace)", function()
	local w = realStack({ rows = { uti = { free = true } }, res = { pos = "TOP" } })
	local CD = w.CD
	eq(only(CD.resHolder)[2], CD.holders.uti, "de partida sobre la fila suelta")
	w.HUI.db.cooldowns.rows = nil
	CD:ApplyPlace()
	eq(only(CD.resHolder)[2], w.circle, "recursos bajo el círculo")
	eq(only(CD.holders.uti)[2], CD.resHolder, "utilidades bajo los recursos")
end)

test("Ciclo: SITIO = EN EL CÍRCULO tras soltar la fila arrastrándola", function()
	local w = realStack({ res = { pos = "TOP" } })
	local CD = w.CD
	CD:Undock("uti")
	eq(only(CD.resHolder)[2], CD.holders.uti, "sobre la fila suelta")
	CD:SetSite("uti", "CIRCLE")
	eq(only(CD.resHolder)[2], w.circle, "recursos bajo el círculo")
	eq(only(CD.holders.uti)[2], CD.resHolder, "utilidades bajo los recursos")
	CD:Undock("uti")
	CD:SetPlace("CIRCLE")
	eq(only(CD.holders.uti)[2], CD.resHolder, "SetPlace: igual")
	CD:Undock("uti")
	CD:Reset()
	eq(only(CD.holders.uti)[2], CD.resHolder, "Reset: igual")
end)

test("Ciclo: sitios a PLAYER, fila de vuelta a la pila y poder otra vez en CD", function()
	local w = realStack({ rows = { uti = { free = true } }, res = { pos = "TOP" } })
	local CD, c = w.CD, w.HUI.db.cooldowns.res
	c.power, c.class = "PLAYER", "PLAYER"
	w.RS:Apply()
	eq(w.RS:HasCD(), false, "nada en CD")
	CD:SetSite("uti", "CIRCLE")
	c.power = "CD"
	w.RS:Apply()
	eq(only(CD.resHolder)[2], w.circle, "recursos bajo el círculo")
	eq(only(CD.holders.uti)[2], CD.resHolder, "utilidades bajo los recursos")
end)

test("Ciclo: soltar una fila sin rectángulo en pantalla", function()
	local w = realStack({ res = { pos = "TOP" } })
	local CD = w.CD
	w.HUI.ScreenRect = function() return nil end
	CD:Undock("uti")
	eq(only(CD.resHolder)[2], CD.holders.uti, "recursos sobre la fila suelta")
end)

---------------------------------------------------------------------------
-- Ajustes (tanda 1): agua más rápida con vida baja en jefes, ToT, mascota y
-- foco; el centro del círculo por encima de puntos e insignias; las gotas se
-- paran con su interruptor
---------------------------------------------------------------------------
local function flowSpy(w)
	local seen = {}
	function w.HUI:UpdateFlowLow(bar, unit) seen[#seen + 1] = { bar = bar, unit = unit } end
	return seen
end

test("Vida baja: los jefes también avisan al agua", function()
	local w = new()
	local seen = flowSpy(w)
	local f = stub.CreateFrame("Frame")
	f.unit = "boss1"
	f.name = f:CreateFontString()
	f.hp = stub.CreateFrame("StatusBar", nil, f)
	f.pct = { SetFormattedText = function() end, SetText = function() end }
	w.UF:UpdateBoss(f)
	eq(#seen, 1, "una llamada")
	eq(rawequal(seen[1].bar, f.hp), true, "su barra")
	eq(seen[1].unit, "boss1", "su unidad")
	w.UF.bossTest = true
	w.UF:UpdateBoss(f)
	eq(#seen, 1, "en la prueba de jefes, no")
end)

test("Vida baja: mascota (marco pequeño) también avisa al agua", function()
	local w = new()
	local seen = flowSpy(w)
	w.UF.group = stub.CreateFrame("Frame")
	w.UF.player = { holder = stub.CreateFrame("Frame") }
	w.UF:CreatePet()
	local t = w.UF.pet
	t.scripts.OnUpdate(t, 1)
	local last = seen[#seen]
	eq(last ~= nil, true, "llamada")
	eq(last.unit, "pet", "unidad")
	eq(rawequal(last.bar, t.hp), true, "su barra")
end)

test("Círculo: el centro por encima de puntos e insignias", function()
	local w = setup(new(), "ROGUE", PT.Energy, { [PT.ComboPoints] = 5 }, { [PT.ComboPoints] = 3 })
	local c = w.UF:CircleFace(stub.CreateFrame("Frame"))
	w.UF.circle = c
	c.st.mode = "combat"
	w.UF:CirclePips()
	eq(#c.pips > 0, true, "hay puntos")
	eq(c.mid.level > c.pips[1].level, true, "sobre los puntos")
	eq(c.mid.level > c.lb.level, true, "sobre la insignia izquierda")
	eq(c.mid.level > c.rb.level, true, "sobre la derecha")
	eq(c.mid.level > c.top.level, true, "hijo de top: sus rótulos debajo")
end)

test("Círculo: apagar las gotas para las que caen", function()
	local w = setup(new(), "ROGUE", PT.Energy, { [PT.ComboPoints] = 5 }, { [PT.ComboPoints] = 3 })
	local hooks = {}
	function w.HUI:OnAnimChanged(fn) hooks[#hooks + 1] = fn end
	local c = w.UF:CircleFace(stub.CreateFrame("Frame"))
	w.UF.circle = c
	c.st.mode = "combat"
	w.UF:CirclePips()
	w.UF:CircleInk(c)
	eq(#hooks, 1, "un enganche")
	for _, p in ipairs(c.pips) do p.drop:Play() end
	w.G.anim = { drops = true }
	hooks[1]()
	eq(c.pips[1].drop.playing, true, "encendidas: siguen")
	w.G.anim = { drops = false }
	hooks[1]()
	for i, p in ipairs(c.pips) do eq(p.drop.playing, false, "parada " .. i) end
end)

-- Piel real de Player (POP / ZEN): PODER fuera de Player sube lo de debajo
local function realSkin(opts)
	local w = rs(opts, "ROGUE", PT.Energy, { [PT.ComboPoints] = 5 }, { [PT.ComboPoints] = 2 })
	local f = stub.CreateFrame("Button")
	f.unit, f.skins = "player", {}
	f.cp = stub.CreateFrame("StatusBar")
	w.UF.player = f
	w.UF:ApplyShape(f)
	return w, f, f.skins[f.shape]
end

test("POP: sin PODER, nivel y experiencia suben justo lo que ocupaba la barra", function()
	local w, f, sk = realSkin({ pop = true })
	eq(f.shape, "DIAMOND", "piel")
	local function topY(r) return r.points[#r.points][5] end
	eq(sk.powerShift, true, "poder en Cooldowns: lo de debajo sube")
	local slot = topY(sk.powerOuter)
	eq(topY(sk.lv), slot, "el nivel ocupa el sitio exacto de la barra de poder")
	eq(topY(sk.xp), slot - 19, "la experiencia, bajo el nivel como siempre")
	w.HUI.db.cooldowns.res.power = "PLAYER"
	w.RS:Apply()
	eq(sk.powerShift, false, "poder en Player")
	local lvTop = -topY(sk.lv)
	eq(lvTop > -slot, true, "el nivel vuelve bajo la barra")
end)

test("ZEN: sin PODER sube la clase; el texto del poder (oculto) no se mueve", function()
	local w, f, sk = realSkin()
	eq(f.shape, "MINIMAL", "piel")
	eq(sk.powerShift, true, "poder en Cooldowns")
	eq(sk.pwText.shown, false, "texto del poder oculto")
	local pwY = sk.pwText.points[1][5]
	local shifted = sk.label.points[#sk.label.points][5]
	eq(pwY < shifted, true, "el texto del poder no sube con la clase")
	w.HUI.db.cooldowns.res.power = "PLAYER"
	w.RS:Apply()
	eq(sk.pwText.shown, true, "poder en Player: texto a la vista")
	eq(sk.pwText.points[1][5], pwY, "y en su sitio de siempre")
	eq(sk.label.points[#sk.label.points][5], pwY, "la clase vuelve a su altura")
end)

-- ZEN, Target (2027-01-01): nivel, espadas y dragón cuelgan del principio del
-- nombre; movidos a otro lado, un nombre largo los dejaba encima del texto
local function zenTarget(off, name)
	local w = new()
	w.env.UnitName = function(u) return u == "player" and "Rattito" or name end
	w.HUI.ReadPoints = function(_, r) local t = {} for i = 1, r:GetNumPoints() do t[i] = { r:GetPoint(i) } end return t end
	w.HUI.RankIconSize = function() return 24 end
	w.HUI.db.unitframes.textOff = { target = off }
	local f, sk = stub.CreateFrame("Frame"), stub.CreateFrame("Frame")
	f.unit, f.shape, f.mirror, f.skins = "target", "MINIMAL", true, { MINIMAL = sk }
	sk.side = "RIGHT"
	for _, k in ipairs({ "name", "level", "combat" }) do sk[k] = sk:CreateFontString() end
	sk.name:SetPoint("BOTTOMRIGHT", sk, "TOPRIGHT", 0, 0)
	sk.level:SetPoint("BOTTOMRIGHT", sk.name, "BOTTOMLEFT", -6, 1)
	sk.combat:SetPoint("RIGHT", sk.level, "LEFT", -5, 0)
	sk.name:SetText(name) sk.level:SetText("15")
	w.UF:ApplyTextOffsets(f)
	w.UF:ClassDragon(f, { key = "elite" })
	-- borde derecho de una pieza, contado desde el del marco
	local function right(r)
		if r == sk then return 0 end
		local _, rel, at, x = r:GetPoint(1)
		return right(rel) - (at:find("LEFT") and rel:GetStringWidth() or 0) + (x or 0)
	end
	local _, _, _, dx = f.classDragon:GetPoint(1)
	local _, rel = f.classDragon:GetPoint(1)
	return { level = right(sk.level), combat = right(sk.combat), dragon = right(rel) - rel:GetStringWidth() + dx }
end
test("Target en ZEN: lo que mueves a otro lado queda fijo con cualquier nombre", function()
	local off = { level = { 87, -39 }, elite = { 24, 39 }, combat = { 39, 18 } }
	local mine, long = zenTarget(off, "Rattito"), zenTarget(off, "Searing Blade Enforcer")
	for _, k in ipairs({ "level", "dragon", "combat" }) do eq(long[k], mine[k], k) end
	eq(mine.level, -35 - 6 + 87, "como en el diseñador")
	eq(mine.dragon, mine.level - 10 - 2 + 24, "con lo que ya tenías guardado")
end)
test("Target en ZEN: lo que sigue junto al nombre se corre con él", function()
	for what, off in pairs({ serie = {}, poco = { level = { -3, 1 }, elite = { 2, 0 }, combat = { -4, 2 } } }) do
		local mine, long = zenTarget(off, "Rattito"), zenTarget(off, "Searing Blade Enforcer")
		for _, k in ipairs({ "level", "dragon", "combat" }) do eq(mine[k] - long[k], 75, what .. " " .. k) end
	end
	-- el nivel lejos y las espadas en su sitio: ocupan el hueco, sin pisar el nombre
	local l = zenTarget({ level = { 87, -39 } }, "Searing Blade Enforcer")
	eq(l.combat, -110 - 6)
	-- solo el dragón lejos
	local a, b = zenTarget({ elite = { 90, 0 } }, "Rattito"), zenTarget({ elite = { 90, 0 } }, "Searing Blade Enforcer")
	eq(a.dragon, b.dragon) eq(a.level ~= b.level, true)
end)
