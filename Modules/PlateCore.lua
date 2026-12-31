-- Enso · Placas de nombre: diseño de serie, cambios del usuario y reglas de
-- color (lógica pura: sin marcos; las pruebas la cargan sola).
--
-- El diseño de cada estilo (ZEN = MINIMAL, POP = ALEGRE) son datos fijos de
-- aquí. En la configuración se guarda SOLO lo que el usuario cambió:
--     store[estilo][tipo de unidad][pieza][opción] = valor
-- así una versión que mejora el diseño llega sin borrar lo suyo.
--
-- SCHEMA describe todas las opciones de cada pieza; el diseñador se arma
-- leyéndola. Opción nueva = una línea en SCHEMA y su valor en BASE.

local _, ns = ...
local L = ns.L

local PC = {}
ns.PlateCore = PC

PC.UTYPES = { "ENEMY_NPC", "ENEMY_PLAYER", "FRIEND_PLAYER", "FRIEND_NPC" }
PC.PARTS = { "health", "name", "level", "hptext", "rank", "target", "cast", "casttarget",
	"debuffs", "buffs", "cc", "mark", "quest", "icons" }

local function Hex(h)
	return { tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 }
end

PC.COLORS = {
	HOSTILE = Hex("d2453b"), NEUTRAL = Hex("e0b93f"), FRIEND = Hex("4fb06a"), TAPPED = Hex("8b929c"),
	HAS = Hex("2fb7c9"), LOSING = Hex("f2c230"), LOST = Hex("ff5fa2"),
	GOLD = Hex("ffc93c"), SILVER = Hex("d6e8fa"), BOSS = Hex("ff5a4a"), QUEST = Hex("ffd54a"),
	LOCKED = Hex("8b929c"), LOCKED2 = Hex("6c737d"),
	CASTER = Hex("4c7dff"), CHIEF = Hex("a35bff"), URGENT = Hex("b6f02a"),
}
local K = PC.COLORS
local BLACK, WHITE = { 0, 0, 0 }, { 1, 1, 1 }

---------------------------------------------------------------------------
-- Opciones de cada pieza
---------------------------------------------------------------------------
local FONTS = {}
for _, f in ipairs(ns.HUI and ns.HUI.FONTS or {}) do FONTS[#FONTS + 1] = f.key end
if #FONTS == 0 then FONTS = { "BARLOW", "NUNITO" } end

local function Num(key, label, min, max, step) return { key = key, kind = "num", label = label, min = min, max = max, step = step } end
local function Bool(key, label) return { key = key, kind = "bool", label = label } end
local function Pick(key, label, values) return { key = key, kind = "choice", label = label, values = values } end
local function Color(key, label) return { key = key, kind = "color", label = label } end
local function Font() return Pick("font", L["LETRA"], FONTS) end
local function Outline() return Pick("outline", L["CONTORNO"], { "NONE", "THIN", "THICK" }) end

local OWN = {
	health = { Num("w", L["ANCHO"], 80, 300, 1), Num("h", L["ALTO"], 4, 40, 1),
		Pick("texture", L["TEXTURA"], { "FLAT", "SOFT", "GLOSS" }), Bool("round", L["ESQUINAS REDONDEADAS"]),
		Num("border", L["GROSOR DEL BORDE"], 0, 4, 0.5), Color("borderColor", L["COLOR DEL BORDE"]),
		Num("back", L["FONDO"], 0, 1, 0.05),
		Pick("colorMode", L["COLOR DE BARRA"], { "AUTO", "REACTION", "CLASS", "CUSTOM" }), Color("color", L["COLOR PROPIO"]),
		Pick("prio", L["PRIORIDAD POR COLOR"], { "INSTANCE", "ALWAYS", "NONE" }),
		Color("casterColor", L["LANZADORES"]), Color("chiefColor", L["JEFES Y TENIENTES"]),
		Bool("threat", L["COLOR DE AMENAZA"]), Bool("absorb", L["ABSORCIÓN"]), Num("exec", L["EJECUCIÓN %"], 0, 50, 1) },
	name = { Font(), Outline(), Pick("align", L["ALINEACIÓN"], { "LEFT", "CENTER" }),
		Pick("colorMode", L["COLOR"], { "AUTO", "CLASS", "CUSTOM" }), Color("color", L["COLOR PROPIO"]), Bool("guild", L["HERMANDAD"]) },
	level = { Font(), Outline(), Bool("circle", L["EN UN CÍRCULO"]),
		Pick("colorMode", L["COLOR"], { "DIFFICULTY", "CUSTOM" }), Color("color", L["COLOR PROPIO"]) },
	hptext = { Pick("mode", L["TEXTO"], { "PCT", "NUM", "BOTH", "NONE" }), Font(), Outline(), Color("color", L["COLOR"]) },
	rank = { Bool("border", L["BORDE DEL COLOR DEL RANGO"]) },
	target = { Color("borderColor", L["COLOR DEL BORDE"]), Bool("arrows", L["FLECHAS"]), Color("arrowColor", L["COLOR DE FLECHA"]),
		Num("scale", L["TAMAÑO DEL OBJETIVO"], 1, 1.6, 0.05), Num("dim", L["OPACIDAD DE LAS DEMÁS"], 0.2, 1, 0.02),
		Num("far", L["OPACIDAD SI ESTÁ LEJOS"], 0.2, 1, 0.05) },
	cast = { Num("h", L["ALTO"], 3, 30, 1), Font(), Outline(), Bool("icon", L["ICONO"]), Bool("name", L["NOMBRE"]), Bool("time", L["TIEMPO"]),
		Color("color", L["SE PUEDE CORTAR"]), Color("urgentColor", L["URGENTE DE CORTAR"]), Color("lockedColor", L["NO SE PUEDE CORTAR"]),
		Pick("tint", L["TEÑIR LA BARRA DE VIDA"], { "ALL", "IMPORTANT", "NONE" }) },
	casttarget = { Bool("onlyMe", L["SOLO SI SOY YO"]), Bool("pet", L["AVISAR SI ES TU MASCOTA"]) },
	debuffs = { Num("icon", L["TAMAÑO DEL ICONO"], 10, 40, 1), Num("max", L["CUÁNTOS"], 1, 10, 1), Bool("mine", L["SOLO MÍOS"]) },
	buffs = { Num("icon", L["TAMAÑO DEL ICONO"], 10, 40, 1), Num("max", L["CUÁNTOS"], 1, 10, 1), Bool("purge", L["SOLO PURGABLES"]) },
	cc = { Num("icon", L["TAMAÑO DEL ICONO"], 12, 60, 1), Color("borderColor", L["COLOR DEL BORDE"]) },
	mark = {},
	quest = { Font(), Outline(), Color("color", L["COLOR"]) },
	icons = { Bool("faction", L["FACCIÓN"]), Bool("combat", L["EN COMBATE"]) },
}

PC.SCHEMA = {}
local OPT = {} -- [pieza][opción] = descripción
for _, part in ipairs(PC.PARTS) do
	local list = { Bool("show", L["MOSTRAR"]), Num("size", L["TAMAÑO"], 0.5, 2.5, 0.05),
		Num("x", L["DESPLAZ. X"], -120, 120, 1), Num("y", L["DESPLAZ. Y"], -60, 60, 1) }
	for _, o in ipairs(OWN[part]) do list[#list + 1] = o end
	PC.SCHEMA[part], OPT[part] = list, {}
	for _, o in ipairs(list) do OPT[part][o.key] = o end
end

---------------------------------------------------------------------------
-- Diseño de serie: común < estilo < tipo de unidad
---------------------------------------------------------------------------
local BASE = {
	health = { border = 1, borderColor = BLACK, back = 0.62, colorMode = "AUTO", color = K.HOSTILE,
		prio = "NONE", casterColor = K.CASTER, chiefColor = K.CHIEF, threat = false, absorb = true, exec = 0 },
	name = { outline = "THIN", align = "LEFT", colorMode = "AUTO", color = WHITE, guild = true },
	level = { outline = "THIN", circle = false, colorMode = "DIFFICULTY", color = WHITE },
	hptext = { mode = "PCT", outline = "THIN", color = WHITE },
	rank = { border = true },
	target = { borderColor = WHITE, arrows = false, arrowColor = Hex("3fd0e0"), scale = 1.1, dim = 0.86, far = 0.5 },
	cast = { outline = "THIN", icon = false, name = true, time = true, lockedColor = K.LOCKED,
		urgentColor = K.URGENT, tint = "NONE" },
	casttarget = { onlyMe = false, pet = true },
	debuffs = { icon = 17, max = 6, mine = true },
	buffs = { icon = 17, max = 4, purge = true },
	cc = { icon = 24 },
	mark = {},
	quest = { outline = "THIN", color = K.QUEST },
	icons = { show = false, faction = true, combat = true },
}
local FONT_PARTS = { "name", "level", "hptext", "cast", "quest" }
local LOOK = {
	MINIMAL = {
		health = { w = 162, h = 9, texture = "FLAT", round = false },
		target = { arrows = true },
		cast = { h = 5, color = Hex("ff8a1e") },
		cc = { borderColor = Hex("37d5e6") },
	},
	ALEGRE = {
		health = { w = 150, h = 15, texture = "GLOSS", round = true, border = 2, back = 0.95 },
		level = { circle = true },
		cast = { h = 13, color = Hex("ff9a2e") },
		cc = { borderColor = Hex("ff6fae") },
	},
}
for look, font in pairs({ MINIMAL = "BARLOW", ALEGRE = "NUNITO" }) do
	for _, part in ipairs(FONT_PARTS) do
		LOOK[look][part] = LOOK[look][part] or {}
		LOOK[look][part].font = font
	end
end
-- Aliados: solo nombre (con su hermandad) y marca de banda
local NAME_ONLY = { name = { align = "CENTER", colorMode = "CLASS" } }
for _, part in ipairs(PC.PARTS) do
	if part ~= "name" and part ~= "mark" and part ~= "target" then NAME_ONLY[part] = { show = false } end
end
local UT = {
	ENEMY_NPC = { health = { threat = true, prio = "INSTANCE" }, cast = { tint = "ALL" } },
	ENEMY_PLAYER = { quest = { show = false }, rank = { show = false } },
	FRIEND_PLAYER = NAME_ONLY,
	FRIEND_NPC = NAME_ONLY,
}
local COMMON = { show = true, size = 1, x = 0, y = 0 }

function PC.Look(look) return look == "ALEGRE" and "ALEGRE" or "MINIMAL" end

local function Read(t, part, key)
	local p = t and t[part]
	return p and p[key]
end
function PC.Preset(look, ut, part, key)
	local v = Read(UT[ut], part, key)
	if v == nil then v = Read(LOOK[PC.Look(look)], part, key) end
	if v == nil then v = Read(BASE, part, key) end
	if v == nil then v = COMMON[key] end
	return v
end

---------------------------------------------------------------------------
-- Cambios del usuario
---------------------------------------------------------------------------
-- Valor aceptable para la opción (los números, al límite) o nil
function PC.Valid(o, v)
	if o.kind == "bool" then
		if type(v) == "boolean" then return v end
	elseif o.kind == "num" then
		if type(v) == "number" and v == v then return math.max(o.min, math.min(o.max, v)) end
	elseif o.kind == "choice" then
		for _, x in ipairs(o.values) do if x == v then return v end end
	elseif type(v) == "table" then
		for i = 1, 3 do
			if type(v[i]) ~= "number" or v[i] < 0 or v[i] > 1 then return nil end
		end
		return v
	end
end

local function Sub(t, k)
	local v = type(t) == "table" and t[k]
	return type(v) == "table" and v or nil
end

function PC.Get(store, look, ut, part, key)
	look = PC.Look(look)
	local o = OPT[part] and OPT[part][key]
	if not o then return nil end
	local p = Sub(Sub(Sub(store, look), ut), part)
	local v
	if p and p[key] ~= nil then v = PC.Valid(o, p[key]) end
	if v == nil then v = PC.Preset(look, ut, part, key) end
	return v
end

local function Same(a, b)
	if type(a) == "table" and type(b) == "table" then return a[1] == b[1] and a[2] == b[2] and a[3] == b[3] end
	return a == b
end

-- Quita las tablas vacías del camino
local function Prune(store, look, ut, part)
	local l = Sub(store, look)
	local u = Sub(l, ut)
	if u and part and type(u[part]) == "table" and next(u[part]) == nil then u[part] = nil end
	if u and next(u) == nil then l[ut] = nil end
	if l and next(l) == nil then store[look] = nil end
end

function PC.Set(store, look, ut, part, key, value)
	look = PC.Look(look)
	local o = OPT[part] and OPT[part][key]
	if not o then return end
	value = PC.Valid(o, value)
	if value == nil then return end
	if Same(value, PC.Preset(look, ut, part, key)) then
		local p = Sub(Sub(Sub(store, look), ut), part)
		if p then p[key] = nil end
		return Prune(store, look, ut, part)
	end
	local t = store
	for _, k in ipairs({ look, ut, part }) do
		if type(t[k]) ~= "table" then t[k] = {} end
		t = t[k]
	end
	-- los colores se copian: quien llama puede reutilizar su tabla
	t[key] = type(value) == "table" and { value[1], value[2], value[3] } or value
end

function PC.Reset(store, look, ut, part)
	look = PC.Look(look)
	if not ut then store[look] = nil return end
	local l = Sub(store, look)
	if not l then return end
	if part then
		local u = Sub(l, ut)
		if u then u[part] = nil end
	else
		l[ut] = nil
	end
	Prune(store, look, ut)
end

-- «to» pasa a verse igual que «from», también en lo de serie
function PC.Copy(store, look, from, to)
	if from == to then return end
	for _, part in ipairs(PC.PARTS) do
		for _, o in ipairs(PC.SCHEMA[part]) do
			PC.Set(store, look, to, part, o.key, PC.Get(store, look, from, part, o.key))
		end
	end
end

---------------------------------------------------------------------------
-- Ajustes rápidos: escriben en las mismas opciones que el diseñador
---------------------------------------------------------------------------
PC.SCALE = { 0.6, 2 }
-- Tamaño general guardado; dañado = 1
function PC.Scale(db)
	local v = db.scale
	if type(v) ~= "number" or v ~= v then return 1 end
	return math.max(PC.SCALE[1], math.min(PC.SCALE[2], v))
end
local ENEMIES, FRIENDS = { "ENEMY_NPC", "ENEMY_PLAYER" }, { "FRIEND_PLAYER", "FRIEND_NPC" }
local NPC = { "ENEMY_NPC" }
-- get(pieza, opción) → valor; set(pieza, opción, valor)
local QUICK = {
	hptext = { ENEMIES, function(get) return get("hptext", "show") and get("hptext", "mode") or "NONE" end,
		function(set, v)
			if v ~= "NONE" then set("hptext", "show", true) end
			set("hptext", "mode", v)
		end },
	debuffs = { ENEMIES, function(get) return not get("debuffs", "show") and "NONE" or get("debuffs", "mine") and "MINE" or "ALL" end,
		function(set, v)
			set("debuffs", "show", v ~= "NONE")
			if v ~= "NONE" then set("debuffs", "mine", v == "MINE") end
		end },
	prio = { NPC, function(get) return get("health", "prio") end, function(set, v) set("health", "prio", v) end },
	tint = { NPC, function(get) return get("cast", "tint") end, function(set, v) set("cast", "tint", v) end },
	friends = { FRIENDS, function(get) return get("health", "show") and "BAR" or get("name", "show") and "NAME" or "NONE" end,
		function(set, v)
			set("health", "show", v == "BAR")
			set("name", "show", v ~= "NONE")
		end },
}
-- nil = los tipos de unidad no coinciden (diseño propio) o no se ha elegido
function PC.QuickGet(db, look, key)
	if key == "scale" then return PC.Scale(db) end
	if key == "stack" then return db.stack end
	local q, all = QUICK[key], nil
	for _, ut in ipairs(q[1]) do
		local v = q[2](function(part, k) return PC.Get(db.looks, look, ut, part, k) end)
		if all ~= nil and v ~= all then return nil end
		all = v
	end
	return all
end
function PC.QuickSet(db, look, key, value)
	if key == "scale" then db.scale = PC.Scale({ scale = value }) return end
	if key == "stack" then db.stack = value and true or false return end
	local q = QUICK[key]
	for _, ut in ipairs(q[1]) do
		q[3](function(part, k, v) PC.Set(db.looks, look, ut, part, k, v) end, value)
	end
end

---------------------------------------------------------------------------
-- Deshacer: copias de los cambios del usuario, la última al final. `db` =
-- { looks = cambios del diseño, scale = tamaño general, stack = apilar }
---------------------------------------------------------------------------
local STEPS = 30
local function Clone(t)
	if type(t) ~= "table" then return t end
	local c = {}
	for k, v in pairs(t) do c[k] = Clone(v) end
	return c
end
local function Equal(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then return a == b end
	for k, v in pairs(a) do if not Equal(v, b[k]) then return false end end
	for k in pairs(b) do if a[k] == nil then return false end end
	return true
end
PC.Undo = {}
local steps, stepsOf, lastTag = {}, nil, nil
-- Antes de cambiar algo. Con la misma `tag` seguida (un arrastre, una tecla
-- repetida) todo cuenta como un paso
local function Shot(db) return { looks = db.looks, scale = db.scale, stack = db.stack } end
function PC.Undo.Push(db, tag)
	local store = db.looks
	if stepsOf ~= store then steps, stepsOf, lastTag = {}, store, nil end
	if tag and tag == lastTag then return end
	lastTag = tag
	if #steps > 0 and Equal(steps[#steps], Shot(db)) then return end
	steps[#steps + 1] = Clone(Shot(db))
	if #steps > STEPS then table.remove(steps, 1) end
end
function PC.Undo.Pop(db)
	local store = db.looks
	if stepsOf ~= store then return false end
	lastTag = nil
	while #steps > 0 do
		local old = table.remove(steps)
		-- (un paso que no cambió nada no cuenta)
		if not Equal(old, Shot(db)) then
			for k in pairs(store) do store[k] = nil end
			for k, v in pairs(old.looks) do store[k] = v end
			db.scale, db.stack = old.scale, old.stack
			return true
		end
	end
	return false
end

---------------------------------------------------------------------------
-- Imán: guides = lista para los dos ejes, o { x = lista, y = lista }.
-- Devuelve x, y y la guía a la que se pegó cada uno (nil = ninguna)
---------------------------------------------------------------------------
local function Near(v, list, dist)
	local best
	for _, g in ipairs(list) do
		local d = math.abs(v - g)
		if d <= dist and (not best or d < math.abs(v - best)) then best = g end
	end
	return best or v, best
end
function PC.Snap(x, y, guides, dist)
	local nx, gx = Near(x, guides.x or guides, dist)
	local ny, gy = Near(y, guides.y or guides, dist)
	return nx, ny, gx, gy
end

---------------------------------------------------------------------------
-- Colores
---------------------------------------------------------------------------
-- status = UnitThreatSituation (nil = sin amenaza). Tanque: la tiene / se le
-- escapa / la tiene otro. No tanque: a punto de quitarla / le ataca a él.
function PC.Threat(status, tank, grouped)
	if not grouped then return nil end
	if tank then
		return (status == 3 and "HAS") or (status == 2 and "LOSING") or "LOST"
	end
	if status == 2 or status == 3 then return "LOST" end
	if status == 1 then return "LOSING" end
end

function PC.ClassColor(class)
	local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
	return c and { c.r, c.g, c.b } or nil
end

-- Papel de un enemigo en el combate. El juego deja leer estos datos también en
-- mazmorras (el nombre no). i = { rank = clasificación, boss, lieutenant,
-- level, me = tu nivel, dungeon = mazmorra a nivel máximo, power = tipo de
-- recurso }. En mazmorras a nivel máximo los tenientes van un nivel por encima
-- de los demás; quien usa maná es lanzador
function PC.Role(i)
	if i.rank == "boss" or i.boss or i.lieutenant then return "CHIEF" end
	if i.dungeon and (i.rank == "elite" or i.rank == "rareelite") and i.level and i.me and i.level > i.me then return "CHIEF" end
	if i.power == 0 then return "CASTER" end
end

-- Opción de VIDA con el color de cada papel
PC.ROLE_COLOR = { CHIEF = "chiefColor", CASTER = "casterColor" }

-- i = { friend, player, class, reaction, tapped, gray, threat, role }, sin
-- secretos. role = color de su papel (nil = sin él): cede ante la amenaza que
-- pide actuar, no ante «la tienes tú», que es lo normal si eres tanque
function PC.BarColor(i, mode, custom)
	if mode == "CUSTOM" and custom then return custom end
	if i.tapped then return K.TAPPED end
	if i.threat and not (i.role and i.threat == "HAS" and mode ~= "REACTION") then return K[i.threat] end
	if i.gray then return K.TAPPED end
	if i.role and mode ~= "REACTION" then return i.role end
	if i.player and mode ~= "REACTION" then
		local c = PC.ClassColor(i.class)
		if c then return c end
	end
	if i.friend then return K.FRIEND end
	if i.reaction == 4 then return K.NEUTRAL end
	return K.HOSTILE
end

local RANK = { boss = K.BOSS, elite = K.GOLD, rareelite = K.SILVER, rare = K.SILVER }
function PC.RankColor(key) return key and RANK[key] or nil end

---------------------------------------------------------------------------
-- Otro addon de placas activo: su nombre, o nil
---------------------------------------------------------------------------
local OTHERS = {
	{ "MFNameplates", "MF Nameplates" }, { "Plater", "Plater" }, { "Platynator", "Platynator" },
	{ "Kui_Nameplates", "Kui Nameplates" }, { "TidyPlates_ThreatPlates", "Threat Plates" },
	{ "NeatPlates", "NeatPlates" }, { "EllesmereUINameplates", "EllesmereUI Nameplates" },
}
function PC.OtherPlates(isLoaded, elvPlatesOn)
	for _, o in ipairs(OTHERS) do if isLoaded(o[1]) then return o[2] end end
	if elvPlatesOn and isLoaded("ElvUI") then return "ElvUI" end
end

-- ¿Qué hacer con quien aún no ha decidido? "ON" = instalación nueva, de serie
-- encendidas; "ASK" = ya usaba Enso, se le pregunta; nil = nada. Con otro addon
-- de placas no se decide: si algún día lo quita, entonces se le pregunta.
function PC.FirstRun(db, isNew, blockedBy)
	local p = db.plates
	if p.asked or p.enabled or blockedBy then return nil end
	return isNew and "ON" or "ASK"
end
