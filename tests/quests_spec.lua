local T = ...
local stub, test, eq = T.stub, T.test, T.eq

---------------------------------------------------------------------------
-- Seguimiento de misiones propio: Modules/QuestCore.lua (lógica pura)
---------------------------------------------------------------------------
local function loadIn(env, ns, path)
	local chunk = assert(loadfile(stub.root .. path))
	setfenv(chunk, env)
	chunk("Enso", ns)
end
local FONTS = { { key = "BARLOW", regular = "b", bold = "bb" }, { key = "OSWALD", regular = "o", bold = "ob" } }
local cns = stub.new({ FONTS = FONTS })
loadIn(setmetatable({}, { __index = _G }), cns, "Modules/QuestCore.lua")
local QC = cns.QuestCore

test("misiones: cada opción tiene valor de serie válido en los dos estilos", function()
	for _, look in ipairs({ "MINIMAL", "ALEGRE" }) do
		for _, o in ipairs(QC.SCHEMA) do
			local v = QC.Default(look, o.key)
			eq(v ~= nil, true, look .. o.key)
			eq(QC.Valid(o, v), v, look .. o.key .. " dentro de sus límites")
		end
	end
	eq(QC.Default("MINIMAL", "back"), 0, "ZEN sin fondo")
	eq(QC.Default("ALEGRE", "back"), 0.8, "POP 80 %")
	eq(QC.Default("ALEGRE", "width"), 300, "POP ancho")
	eq(QC.Default("ESTELAR", "align"), "RIGHT", "congelados = ZEN")
end)
test("misiones: solo se guarda lo cambiado y lo dañado se ignora", function()
	local db = { font = 1.2, bg = 0.5 }
	QC.Set(db, "ALEGRE", "width", 320) eq(QC.Get(db, "ALEGRE", "width"), 320, "cambiado")
	QC.Set(db, "ALEGRE", "width", 300) eq(db.own, nil, "sin restos")
	eq(db.font, 1.2, "los ajustes de la piel de Blizzard no se tocan")
	db.own = { width = "ancho", maxh = 5000, focus = "OTRA", face = "NOEXISTE", nuevo = 1 }
	eq(QC.Get(db, "ALEGRE", "width"), 300, "tipo equivocado")
	eq(QC.Get(db, "ALEGRE", "maxh"), 900, "fuera de rango: al límite")
	eq(QC.Get(db, "ALEGRE", "focus"), "LAST", "valor desconocido")
	eq(QC.Get(db, "ALEGRE", "face"), "STYLE", "letra que ya no está")
	db.own = 5
	eq(QC.Get(db, "ALEGRE", "width"), 300, "todo dañado")
	QC.Set(db, "ALEGRE", "level", false)
	eq(QC.Get(db, "ALEGRE", "level"), false, "apagar algo encendido de serie")
	QC.Reset(db)
	eq(db.own, nil, "restablecer") eq(db.bg, 0.5, "y la piel sigue")
end)
test("misiones: otro addon de misiones", function()
	eq(QC.OtherTracker(function(n) return n == "!KalielsTracker" end), "Kaliel's Tracker", "Kaliel")
	eq(QC.OtherTracker(function(n) return n == "EllesmereUIQuestTracker" end), "EllesmereUI Quest Tracker", "Ellesmere")
	eq(QC.OtherTracker(function(n) return n == "QuestieDB" end), nil, "solo la base de datos no cuenta")
	eq(QC.OtherTracker(function() return false end), nil, "ninguno")
end)

-- Misión de tu zona con un objetivo
local function q(id, have, need, extra)
	local t = { id = id, title = "Q" .. id, level = 30, zone = true, state = "active",
		objs = { { text = "cosa", have = have, need = need, done = have >= need } } }
	for k, v in pairs(extra or {}) do t[k] = v end
	return t
end

test("misiones: avance de una o varias cuentas y de porcentaje", function()
	local f, h, n = QC.Progress(q(1, 3, 10)) eq(f, 0.3, "una") eq(h, 3, "llevas") eq(n, 10, "total")
	local many = { objs = { { have = 0, need = 1 }, { have = 2, need = 4 }, { have = 8, need = 8, done = true } } }
	f, h, n = QC.Progress(many) eq(f, 0.5, "media de los tres") eq(h, 1, "terminados") eq(n, 3, "objetivos")
	f, h = QC.Progress({ pct = 72, objs = {} }) eq(f, 0.72, "porcentaje") eq(h, nil, "sin cuenta")
	eq((QC.Progress({ objs = {} })), 0, "sin objetivos")
	eq((QC.Progress({ objs = {}, state = "ready" })), 1, "lista y sin objetivos")
	f, h, n = QC.Progress({ objs = { { text = "Habla con Marshal" } } }) eq(f, 0, "hablar") eq(h, 0, "0") eq(n, 1, "de 1")
end)
test("misiones: la destacada es la última que avanzó y la primera lectura no cuenta", function()
	local F = QC.NewFocus({ last = 2 })
	QC.Advance(F, { q(1, 0, 5), q(2, 1, 5), q(3, 0, 5) }, 0)
	eq(QC.Focus(F, { q(1, 0, 5), q(2, 1, 5), q(3, 0, 5) }, "LAST", 0), 2, "la recordada")
	local now = { q(1, 0, 5), q(2, 1, 5), q(3, 1, 5) }
	QC.Advance(F, now, 1) eq(QC.Focus(F, now, "LAST", 1), 3, "avanzó la 3")
	eq(F.saved.last, 3, "y se recuerda")
	now = { q(2, 1, 5), q(1, 0, 5), q(3, 1, 5) }
	QC.Advance(F, now, 2) eq(QC.Focus(F, now, "LAST", 2), 3, "reordenar no cambia nada")
end)
test("misiones: datos que llegan a medias al entrar no cuentan como avance", function()
	local F = QC.NewFocus({ last = 1 })
	QC.Advance(F, { q(1, 0, 5), q(2, 0, 0, { objs = {} }) }, 0)
	local now = { q(1, 0, 5), q(2, 3, 5) }
	QC.Advance(F, now, 1)
	eq(QC.Focus(F, now, "LAST", 1), 1, "sigue la recordada")
end)
test("misiones: completada se queda 8 s y luego pasa a la anterior", function()
	local F = QC.NewFocus()
	QC.Advance(F, { q(1, 0, 5), q(2, 0, 2), q(3, 0, 5) }, 0)
	QC.Advance(F, { q(1, 1, 5), q(2, 0, 2), q(3, 0, 5) }, 1)
	local now = { q(1, 1, 5), q(2, 2, 2, { state = "ready" }), q(3, 0, 5) }
	QC.Advance(F, now, 2)
	eq(QC.Focus(F, now, "LAST", 9.9), 2, "todavía")
	eq(QC.HoldLeft(F, 4), 6, "cuánto falta para volver a mirar")
	eq(QC.Focus(F, now, "LAST", 10), 1, "la que avanzó antes")
	eq(QC.HoldLeft(F, 10), nil, "nada pendiente")
end)
test("misiones: entregar la destacada, y quedarse solo con listas", function()
	local F = QC.NewFocus({ last = 9 })
	local now = { q(1, 0, 5, { zone = false }), q(2, 0, 5) }
	QC.Advance(F, now, 0) eq(QC.Focus(F, now, "LAST", 0), 2, "la primera de la zona")
	eq(QC.Focus(F, { q(1, 0, 5, { zone = false }) }, "LAST", 0), 1, "si no hay en la zona, la primera")
	eq(QC.Focus(F, { q(3, 5, 5, { state = "ready" }), q(4, 0, 5, { state = "failed" }) }, "LAST", 0), nil, "solo listas y fallidas")
	eq(QC.Focus(F, {}, "LAST", 0), nil, "ninguna")
end)
test("misiones: fijar, soltar y los otros modos", function()
	local F = QC.NewFocus()
	local now = { q(1, 0, 5), q(2, 0, 5) }
	QC.Advance(F, now, 0) QC.TogglePin(F, 1)
	QC.Advance(F, { q(1, 0, 5), q(2, 1, 5) }, 1)
	eq(QC.Focus(F, now, "LAST", 1), 1, "fijada: no cambia")
	eq(QC.Focus(F, now, "NONE", 1), nil, "ninguna")
	eq(QC.Focus(F, { q(1, 5, 5, { state = "ready" }), q(2, 1, 5) }, "PIN", 60), 1, "fijada y completa: sigue")
	eq(QC.Focus(F, {}, "LAST", 2), nil, "registro sin cargar")
	eq(F.saved.pin, 1, "no pierde la fijada")
	eq(QC.Focus(F, { q(2, 1, 5) }, "LAST", 2), 2, "la fijada ya no está: se suelta")
	eq(F.saved.pin, nil, "suelta")
	QC.TogglePin(F, 2) QC.TogglePin(F, 2)
	eq(QC.Focus(F, now, "PIN", 3), nil, "soltada")
end)
test("misiones: grupos y combate", function()
	local all = { q(1, 0, 5, { zone = false }), q(2, 0, 5, { state = "failed" }), q(3, 0, 5), q(4, 0, 5),
		q(5, 5, 5, { state = "ready", zone = false }), q(6, 5, 5, { state = "ready" }) }
	local function keys(o)
		local s = {}
		for _, g in ipairs(QC.Groups(all, 4, o)) do
			local ids = {}
			for _, x in ipairs(g.list) do ids[#ids + 1] = x.id end
			s[#s + 1] = g.key .. table.concat(ids, ",")
		end
		return table.concat(s, " ")
	end
	eq(keys({ ready = "BOTTOM", combat = "ZONE" }), "focus4 zone3,2 away1 ready6,5", "de serie; fallida al final")
	eq(keys({ ready = "TOP", combat = "ZONE" }), "focus4 ready6,5 zone3,2 away1", "arriba")
	eq(keys({ ready = "HIDE", combat = "ZONE" }), "focus4 zone3,2 away1", "ocultas")
	eq(keys({ ready = "BOTTOM", combat = "ZONE", inCombat = true }), "focus4 zone3,2", "peleando")
	eq(keys({ ready = "BOTTOM", combat = "ALL", inCombat = true }), "focus4 zone3,2 away1 ready6,5", "todo")
	eq(keys({ ready = "BOTTOM", combat = "NONE", inCombat = true }), "", "nada")
end)

test("misiones: lo que pasa ahora va en su grupo, y se ve también en combate", function()
	local SC = QC.SCENARIO
	local all = { q(SC, 0, 2, { scenario = true, extra = true }), q(1, 0, 5), q(2, 5, 5, { state = "ready", ends = 900, zone = false }),
		q(3, 0, 5, { ends = 300 }), q(4, 0, 1, { task = true, extra = true }), q(5, 0, 1, { task = true, extra = true, zone = false }),
		q(6, 0, 5, { ends = 50, state = "failed" }) }
	local function keys(focus, o)
		local s = {}
		for _, g in ipairs(QC.Groups(all, focus, o)) do
			local ids = {}
			for _, x in ipairs(g.list) do ids[#ids + 1] = x.id end
			s[#s + 1] = g.key .. table.concat(ids, ",")
		end
		return table.concat(s, " ")
	end
	eq(keys(SC, { ready = "HIDE", combat = "ZONE" }), "focus" .. SC .. " now3,2,4 zone1,6 away5", "la que antes acaba, primero")
	eq(keys(1, { ready = "TOP", combat = "ZONE", inCombat = true }), "focus1 now" .. SC .. ",3,2,4 zone6", "peleando")
end)
test("misiones: la etapa manda, y una cuenta atrás corta se destaca sola", function()
	local F = QC.NewFocus({ last = 1 })
	local a, short, long = q(1, 0, 5), q(2, 0, 5, { ends = 500 }), q(3, 0, 5, { ends = 9000 })
	eq(QC.Focus(F, { a, short, long }, "LAST", 0), 2, "le quedan menos de 10 min")
	eq(QC.Focus(F, { a, long }, "LAST", 0), 1, "con horas por delante, no")
	eq(QC.Focus(F, { a, q(2, 5, 5, { ends = 180, state = "ready" }) }, "LAST", 0), 2, "también si solo falta entregarla")
	eq(QC.Focus(F, { a, q(4, 0, 1, { ends = 60, task = true, extra = true, zone = false }) }, "LAST", 0), 1, "una del mundo que está lejos, no")
	eq(QC.Focus(F, { a, short }, "PIN", 0), nil)
	QC.TogglePin(F, 1)
	eq(QC.Focus(F, { a, short }, "LAST", 0), 1, "la fijada la eliges tú")
	local sc = q(QC.SCENARIO, 0, 5, { scenario = true, extra = true })
	eq(QC.Focus(F, { sc, a, short }, "LAST", 0), QC.SCENARIO) eq(QC.Focus(F, { sc, a }, "PIN", 0), QC.SCENARIO) eq(QC.Focus(F, { sc, a }, "NONE", 0), nil)
	eq(QC.Focus(F, { sc }, "LAST", 0), QC.SCENARIO) eq(F.saved.pin, 1, "el registro aún sin cargar: no pierde la fijada")
	QC.Advance(F, { sc, a }, 0) QC.Advance(F, { q(QC.SCENARIO, 2, 5, { scenario = true }), a }, 1)
	eq(F.saved.last, 1, "una etapa no se recuerda")
end)

---------------------------------------------------------------------------
-- Leer el registro: Modules/QuestData.lua con un juego falso.
-- G.log = { { id, title, level, header = "Zona", objs = {...}, ... }, ... }
---------------------------------------------------------------------------
local function game(log, o)
	o = o or {}
	local G = { log = log, map = o.map or 10, onMap = o.onMap or {}, zone = o.zone or "Barrens", now = 100, popups = {} }
	local env = setmetatable({}, { __index = _G })
	env._G = env
	env.issecretvalue = stub.issecret
	env.GetTime = function() return G.now end
	env.GetRealZoneText = function() return G.zone end
	local function find(id) for i, e in ipairs(G.log) do if e.id == id then return e, i * 2 end end end
	local function at(i) return G.log[i / 2] end -- par: misión; impar: su encabezado
	local C = {}
	local function watched() local t = {} for _, e in ipairs(G.log) do if not e.unwatched then t[#t + 1] = e.id end end return t end
	C.GetNumQuestWatches = function() return #watched() end
	C.GetQuestIDForQuestWatchIndex = function(i) return watched()[i] end
	C.GetQuestTimers = function() return G.timers or {} end
	C.GetLogIndexForQuestID = function(id) local e, i = find(id) if e and not e.gone then return i end end
	C.GetInfo = function(i)
		if i % 2 == 1 then return { title = G.log[(i + 1) / 2].header, isHeader = true } end
		local e = at(i)
		return e and { title = e.title, questID = e.id, level = e.level or 30, isTask = e.isTask, isBounty = e.isBounty, isHidden = e.isHidden, isOnMap = e.isOnMap }
	end
	C.GetHeaderIndexForQuest = function(id) local e, i = find(id) return e and i - 1 end
	C.GetQuestObjectives = function(id) return find(id).objs or {} end
	C.IsComplete = function(id) return find(id).complete or false end
	C.ReadyForTurnIn = function(id) return find(id).readyTo or false end
	C.IsFailed = function(id) return find(id).failed or false end
	C.GetQuestsOnMap = function(map) local t = {} if map == G.map then for _, id in ipairs(G.onMap) do t[#t + 1] = { questID = id } end end return t end
	C.GetTimeAllowed = function(id) local e = find(id) if e.time then return e.time[1], e.time[2] end end
	C.GetTitleForQuestID = function(id) return "T" .. id end
	env.C_QuestLog = C
	env.C_Map = { GetBestMapForUnit = function() return G.map end, GetMapInfo = function(m) return ({ [20] = { name = "Booty Bay" }, [21] = { name = "Portal" } })[m] end }
	env.GetQuestUiMapID = function(id) return find(id).place or 0 end
	env.GetQuestProgressBarPercent = function(id) return find(id).bar end
	env.GetQuestLogSpecialItemInfo = function(i) local e = at(i) if e and e.item then return e.item, 134, 3, e.whenDone or false end end
	env.GetQuestLogCompletionText = function(i) return at(i).turnin end
	env.GetNumAutoQuestPopUps = function() return #G.popups end
	env.GetAutoQuestPopUp = function(i) return unpack(G.popups[i]) end
	local ns = stub.new({ FONTS = FONTS })
	loadIn(env, ns, "Modules/QuestCore.lua")
	loadIn(env, ns, "Modules/QuestData.lua")
	G.env, G.ns, G.QD = env, ns, ns.QuestData
	return G
end
local function obj(text, have, need, kind) return { text = text, type = kind or "monster", finished = have ~= nil and have >= need, numFulfilled = have, numRequired = need } end

test("misiones: el texto del objetivo se separa de su cuenta", function()
	local S = game({}).QD.Split
	local function is(text, name, a, b) local x, y, z = S(text) eq(x, name, text) eq(y, a, text) eq(z, b, text) end
	is("3/10 Kodo Bone", "Kodo Bone", 3, 10)
	is("Kodo Bone: 3/10", "Kodo Bone", 3, 10)
	is("Oro 1.250/2.000", "Oro", 1250, 2000)
	is("Habla con Marshal", "Habla con Marshal", nil, nil)
	is("Kodo Bone (Complete)", "Kodo Bone (Complete)", nil, nil)
	eq((S(nil)), "", "sin texto")
	eq((S(stub.secret())), "", "secreto")
end)
test("misiones: se leen con su avance, nivel y tipo", function()
	local G = game({ { id = 1, title = "Bone Collector", level = 39, header = "Barrens", objs = { obj("3/10 Kodo Bone", 3, 10, "item") }, item = "item:5" },
		{ id = 2, title = "Hablar", header = "Barrens", objs = { { text = "Habla con Marshal", type = "event", finished = false, numFulfilled = 0, numRequired = 1 } } } })
	local r = G.QD.Read()
	eq(#r, 2, "las dos")
	local a = r[1]
	eq(a.title, "Bone Collector") eq(a.level, 39) eq(a.state, "active") eq(a.kind, "loot")
	eq(a.objs[1].text, "Kodo Bone") eq(a.objs[1].have, 3) eq(a.objs[1].need, 10) eq(a.objs[1].done, false)
	eq(a.item.link, "item:5") eq(a.item.icon, 134) eq(a.item.id, 5) eq(a.item.whenDone, nil)
	eq(r[2].kind, "talk", "hablar")
end)
test("misiones: no salen las tareas, recompensas, ocultas ni las que no están en el registro", function()
	local G = game({ { id = 1, header = "A", isTask = true }, { id = 2, header = "A", isBounty = true }, { id = 3, header = "A", isHidden = true },
		{ id = 4, header = "A", gone = true }, { id = 5, title = "Sí", header = "A" } })
	local r = G.QD.Read()
	eq(#r, 1) eq(r[1].id, 5)
end)
test("misiones: estado", function()
	local G = game({ { id = 1, header = "A", failed = true }, { id = 2, header = "A", complete = true }, { id = 3, header = "A", readyTo = true },
		{ id = 4, header = "A" } })
	local r = G.QD.Read()
	eq(r[1].state, "failed") eq(r[2].state, "ready") eq(r[3].state, "ready") eq(r[4].state, "active")
end)
test("misiones: de tu zona, mire donde mire el mapa abierto", function()
	local log = { { id = 1, header = "Desolace" }, { id = 2, header = "Barrens" }, { id = 3, header = "Desolace", isOnMap = true } }
	local G = game(log, { onMap = { 1 } })
	local r = G.QD.Read()
	eq(r[1].zone, true, "el juego la pone en tu mapa") eq(r[2].zone, true, "su encabezado es la zona")
	eq(r[3].zone, false, "isOnMap habla del mapa abierto, no del tuyo")
	G.map = nil
	r = G.QD.Read()
	eq(r[1].zone, false, "sin mapa: solo el encabezado") eq(r[2].zone, true)
end)
test("misiones: dónde se entrega solo si el juego lo dice", function()
	local G = game({ { id = 1, header = "A", complete = true, place = 20 }, { id = 2, header = "A", complete = true }, { id = 3, header = "A", place = 20 } })
	local r = G.QD.Read()
	eq(r[1].place, "Booty Bay") eq(r[2].place, nil, "no se inventa") eq(r[3].place, nil, "sin terminar no hace falta")
	G.env.C_QuestLog.GetNextWaypoint = function(id) if id == 2 then return 21, 0.5, 0.5 end end
	eq(G.QD.Read()[2].place, "Portal", "si no hay mapa de la misión, el siguiente punto")
end)
test("misiones: porcentaje y tiempo", function()
	local G = game({ { id = 1, header = "A", bar = 72, objs = { { text = "Escolta", type = "progressbar", finished = false } }, time = { 300, 48 } },
		{ id = 2, header = "A", time = { 0, 0 } } })
	local r = G.QD.Read()
	eq(r[1].pct, 72) eq(r[1].ends, 352, "100 + 300 - 48") eq(r[2].ends, nil)
end)
-- Forever da el tiempo por GetQuestTimers y lo enseña en un marco aparte, que
-- quedaba detrás de la lista (2027-01-01)
test("misiones: las que tienen tiempo salen siempre, aunque no las sigas", function()
	local G = game({ { id = 1, title = "A", header = "A" }, { id = 2, title = "B", header = "A", unwatched = true, complete = true, place = 20 },
		{ id = 3, title = "C", header = "A", unwatched = true } })
	G.timers = { { questID = 2, questTimer = 180 }, { questID = 1, questTimer = 60 }, { questID = 99, questTimer = 5 }, { questID = 3, questTimer = stub.secret() } }
	local r = G.QD.Read()
	eq(#r, 2) eq(r[1].id, 1) eq(r[1].ends, 160) eq(r[1].extra, nil, "esta la sigues")
	eq(r[2].id, 2) eq(r[2].ends, 280) eq(r[2].state, "ready") eq(r[2].place, "Booty Bay") eq(r[2].extra, true)
end)
local function task(G, id, t)
	G.tasks = G.tasks or {}
	G.tasks[#G.tasks + 1] = id
	G.task = G.task or {}
	G.task[id] = t
	G.env.GetTasksTable = function() return G.tasks end
	G.env.GetTaskInfo = function(i) local x = G.task[i] if x then return x.here or false, true, x.n or 1, x.name, false end end
	local C = G.env.C_QuestLog
	C.IsWorldQuest = function(i) return G.task[i] and G.task[i].world or false end
	local old = C.GetQuestObjectives
	C.GetQuestObjectives = function(i) if G.task[i] then return G.task[i].objs or {} end return old(i) end
	C.GetNumWorldQuestWatches = function() return #(G.wq or {}) end
	C.GetQuestIDForWorldQuestWatchIndex = function(i) return G.wq[i] end
	G.env.C_TaskQuest = { GetQuestTimeLeftSeconds = function(i) return G.task[i] and G.task[i].left end }
end
test("misiones: eventos de la zona y misiones del mundo", function()
	local G = game({ { id = 1, title = "A", header = "A" } })
	task(G, 50, { name = "Defiende el puente", here = true, objs = { obj("2/8 Ogros", 2, 8) } })
	task(G, 51, { name = "Lejos", objs = { obj("0/1 X", 0, 1) } })
	task(G, 52, { name = "Del mundo", world = true, left = 1200, objs = { obj("0/1 Y", 0, 1) } })
	task(G, 53, { name = "Con días", world = true, here = true, left = 90000 })
	G.wq = { 52 }
	local r, taken = G.QD.Read()
	eq(#r, 4, "la seguida, las dos de aquí y la del mundo que sigues")
	eq(r[2].id, 50) eq(r[2].title, "Defiende el puente") eq(r[2].task, true) eq(r[2].zone, true) eq(r[2].extra, true)
	eq(r[2].objs[1].text, "Ogros") eq(r[2].objs[1].have, 2) eq(r[2].objs[1].need, 8)
	eq(r[3].id, 53) eq(r[3].ends, nil, "le quedan días: sin reloj")
	eq(r[4].id, 52) eq(r[4].zone, false) eq(r[4].ends, 1300) eq(r[4].watched, true) eq(r[3].watched, nil)
	eq(taken.BonusObjectiveTracker, true) eq(taken.WorldQuestObjectiveTracker, true) eq(taken.ScenarioObjectiveTracker, nil)
end)
local function stage(G, o)
	o = o or {}
	local info = { o.name or "Asalto", o.at or 2, o.of or 4, o.flags or 0, false, false, false, 0, 0, o.kind or 0, "", nil, 7 }
	local step = { o.title or "Abre la puerta", o.text or "Encuentra la llave", #(o.crit or {}), false, false, false, false, 0, o.spells, o.weight, nil, o.widgets }
	G.env.LE_SCENARIO_TYPE_CHALLENGE_MODE, G.env.LE_SCENARIO_TYPE_PROVING_GROUNDS, G.env.LE_SCENARIO_TYPE_USE_DUNGEON_DISPLAY = 1, 2, 3
	G.env.SCENARIO_FLAG_SUPRESS_STAGE_TEXT = 8
	G.env.bit = { band = function(a, b) return a % (2 * b) >= b and b or 0 end }
	G.env.C_Scenario = { GetInfo = function() return unpack(info, 1, 13) end, GetStepInfo = function() return unpack(step, 1, 12) end,
		GetBonusSteps = function() return o.bonus or {} end, ShouldShowCriteria = function() return o.criteria ~= false end }
	G.env.C_ScenarioInfo = { GetCriteriaInfo = function(i) return o.crit[i] end, IsTieredEntranceScenario = function() return o.tiers or false end }
end
local function crit(text, have, need, o)
	local c = { description = text, quantity = have, totalQuantity = need, completed = have >= need, duration = 0, elapsed = 0 }
	for k, v in pairs(o or {}) do c[k] = v end
	return c
end
test("misiones: la etapa de un evento o una mazmorra, con sus objetivos y su reloj", function()
	local G = game({ { id = 1, title = "A", header = "A" } })
	stage(G, { crit = { crit("Guardias", 3, 10, { duration = 180, elapsed = 30 }), crit("Llave", 1, 1), crit("Asedio", 40, 100, { isWeightedProgress = true }),
		crit("4/6 Torres", 4, 6, { isFormatted = true }) } })
	local r, taken = G.QD.Read()
	eq(#r, 2)
	local s = r[1]
	eq(s.id, G.ns.QuestCore.SCENARIO) eq(s.scenario, true) eq(s.title, "Abre la puerta") eq(s.stage, "Etapa 2 de 4 · Asalto") eq(s.ends, 250, "100 + 180 - 30")
	eq(#s.objs, 4) eq(s.objs[1].have, 3) eq(s.objs[2].done, true) eq(s.objs[3].pct, 40) eq(s.objs[3].need, nil)
	eq(s.objs[4].text, "Torres") eq(s.objs[4].have, 4)
	eq(taken.ScenarioObjectiveTracker, true)
	stage(G, { kind = 3, of = 1, at = 1, name = "Minas", title = "Jefes", crit = { crit("Jefe", 0, 1) } })
	eq(G.QD.Read()[1].stage, "Minas", "mazmorra: sin etapas, solo su nombre")
	stage(G, { weight = 35, crit = {} })
	s = G.QD.Read()[1] eq(s.pct, 35) eq(s.objs[1].text, "Encuentra la llave")
	stage(G, { crit = {} })
	s = G.QD.Read()[1] eq(s.objs[1].text, "Encuentra la llave", "sin lista: lo que hay que hacer") eq(s.pct, nil)
	stage(G, { bonus = { 3 }, crit = { crit("X", 0, 1) } })
	r, taken = G.QD.Read() eq(taken.BonusObjectiveTracker, nil, "con objetivos extra de la etapa, esa sección sigue siendo suya")
end)
test("misiones: las etapas con panel propio se dejan a Blizzard", function()
	local G = game({})
	local one = { crit("X", 0, 1) }
	for what, o in pairs({ llave = { kind = 1 }, arena = { kind = 2 }, panel = { widgets = 12 }, hechizos = { spells = { {} } }, niveles = { tiers = true },
		fuera = { of = 0, at = 0 }, acabada = { at = 5 }, secreto = { title = stub.secret() } }) do
		o.crit = one
		stage(G, o)
		local r, taken = G.QD.Read()
		eq(#r, 0, what) eq(taken.ScenarioObjectiveTracker, nil, what)
	end
	stage(G, { crit = one })
	eq(#G.QD.Read(), 1)
	G.env.ScenarioObjectiveTracker = { MawBuffsBlock = { IsShown = function() return true end } }
	eq(#G.QD.Read(), 0, "enseña un bloque que no sabemos pintar")
	G.env.ScenarioObjectiveTracker = { TopWidgetContainerBlock = { WidgetContainer = { GetNumWidgetsShowing = function() return 2 end } } }
	eq(#G.QD.Read(), 0, "o un panel del propio evento")
end)
test("misiones: falta una función del juego o devuelve un secreto", function()
	local G = game({ { id = 1, title = "A", header = "A", complete = true, place = 20, item = "item:5", objs = { { text = "3/10 X", type = "monster", finished = false, numFulfilled = stub.secret(), numRequired = stub.secret() } } } })
	for _, k in ipairs({ "GetTimeAllowed", "GetQuestsOnMap", "GetHeaderIndexForQuest", "ReadyForTurnIn", "IsFailed" }) do G.env.C_QuestLog[k] = nil end
	G.env.GetQuestUiMapID = function() return stub.secret() end
	G.env.GetQuestLogSpecialItemInfo = function() error("no disponible") end
	local r = G.QD.Read()
	eq(#r, 1) eq(r[1].state, "ready") eq(r[1].place, nil) eq(r[1].item, nil)
	eq(r[1].objs[1].have, 3, "del texto, si el número es secreto")
	G.env.C_QuestLog = nil
	eq(#G.QD.Read(), 0, "sin registro")
end)
test("misiones: avisos del juego y datos de muestra", function()
	local G = game({})
	G.popups = { { 7, "OFFER" }, { 8, "COMPLETE" } }
	local p = G.QD.Popups()
	eq(#p, 2) eq(p[1].id, 7) eq(p[1].kind, "OFFER") eq(p[2].title, "T8")
	eq(#G.QD.Sample(18), 18, "larga")
	local s = G.QD.Sample(4)
	eq(#s, 4)
	local ready = 0
	for _, x in ipairs(s) do if x.state == "ready" then ready = ready + 1 end end
	eq(ready, 1, "la corta también enseña una lista")
end)

---------------------------------------------------------------------------
-- Dibujo: Modules/QuestDraw.lua
---------------------------------------------------------------------------
stub.strictFont = true
local function near(got, want, what) if math.abs(got - want) > 0.01 then error(("%s: esperaba %s, llegó %s"):format(what, want, got), 2) end end
local function draw(look, own, quests, o)
	o = o or {}
	local D = { frames = 0 }
	local env = setmetatable({}, { __index = _G })
	env._G = env
	env.CreateFrame = function(...) D.frames = D.frames + 1 return stub.CreateFrame(...) end
	env.GetTime = function() return 5000 end
	env.UnitLevel = function() return 36 end
	local ns, HUI = stub.new({ FONTS = FONTS, look = look })
	HUI.media = { font = "f", fontBold = "fb", white = "white", path = "P\\" }
	function HUI:IconPath(n) return "icon:" .. n end
	function HUI:Slice(t, f) t:SetTexture(f) end
	function HUI:FontByKey(k) for _, f in ipairs(FONTS) do if f.key == k then return f end end end
	for _, f in ipairs({ "QuestCore", "QuestData", "QuestDraw" }) do loadIn(env, ns, "Modules/" .. f .. ".lua") end
	local db = { own = own }
	local core = ns.QuestCore
	function D.get(key) return core.Get(db, look, key) end
	function HUI:Anim() return o.anim or false end
	function HUI:AnimLevel() return { ripple = 0.85 } end
	function HUI:FlowPeriod() return 6 end
	D.v = ns.QuestDraw.New(stub.frame("Frame"), look, nil, o.on)
	D.QW, D.QD, D.db = ns.QuestDraw, ns.QuestData, db
	function D.paint(list, focus, extra)
		local ready = 0
		for _, x in ipairs(list) do if x.state == "ready" then ready = ready + 1 end end
		local m = { groups = core.Groups(list, focus, { ready = D.get("ready"), combat = "ALL" }), popups = {}, total = #list, ready = ready }
		for k, x in pairs(extra or {}) do m[k] = x end
		D.v:Paint(m, D.get)
	end
	if quests then D.paint(quests, o.focus) end
	return D
end
local function rows(D) local t = {} for _, r in ipairs(D.v.rows) do if r:IsShown() then t[#t + 1] = r end end return t end
local function rowOf(D, id) for _, r in ipairs(rows(D)) do if r.quest and r.quest.id == id then return r end end end

test("misiones ZEN: destacada con su círculo y filas en el mismo eje", function()
	local D = draw("MINIMAL", nil, { q(1, 1, 2, { title = "Catch of the Day", level = 37 }), q(2, 3, 10), q(3, 0, 1, { zone = false }), q(4, 1, 1, { state = "ready", place = "Booty Bay" }) }, { focus = 1 })
	local f = D.v.focus
	eq(f:IsShown(), true) eq(f.big.text, "1") eq(f.small.text, "de 2") eq(f.name.text, "Catch of the Day") eq(f.level.text, "37")
	eq(f.name.fontSize, 24.5) eq(f.big.fontSize, 23) eq(f.lines[1].text.fontSize, 17) eq(f.lines[1].text.text, "cosa")
	eq(f.name.fontFlags, "OUTLINE", "se lee sobre el mundo")
	near(f.ring.frac, 0.5, "medio círculo")
	eq(rowOf(D, 2).h, 28) eq(rowOf(D, 2).count.text, "3/10") eq(rowOf(D, 2).note.text, "cosa")
	eq(rowOf(D, 3).note:IsShown(), false, "otra zona: solo nombre y cuenta") eq(rowOf(D, 3):GetAlpha(), 0.6)
	eq(rowOf(D, 4).note.text, "Booty Bay") eq(rowOf(D, 4).check:IsShown(), true)
	local function axis(r) return r.points[1][4] end -- centro, contado desde el borde
	eq(axis(rowOf(D, 2).ring.base), -35) eq(axis(rowOf(D, 4).disc), -35) eq(axis(f.ring.base), -35)
	eq(D.v.bg:IsShown(), false, "sin caja")
end)
test("misiones POP: panel sobrio, barra y verde solo para las listas", function()
	local D = draw("ALEGRE", nil, { q(1, 1, 2), q(2, 3, 10, { level = 39 }), q(3, 1, 1, { state = "ready" }) }, { focus = 1 })
	eq(D.v:GetWidth(), 300)
	near(D.v.bg.vc[1], 27 / 255, "rojo") near(D.v.bg.alpha, 0.8, "80 %")
	local l = D.v.focus.lines[1]
	near(l.bar.frac, 0.5, "barra") eq(l.count.text, "1/2") eq(D.v.focus.name.fontSize, 15.5)
	eq(rowOf(D, 2).lvl.text, "39") near(rowOf(D, 2).lvlRing.vc[1], 0xF0 / 255, "difícil: coral")
	eq(rowOf(D, 2).name.fontFlags, "", "sin contorno")
	near(l.bar.fill.vc[1], 0x8F / 255, "violeta")
	near(rowOf(D, 3).disc.vc[1], 0x6F / 255, "lista: verde")
end)
test("misiones: color del nivel", function()
	local L = draw("ALEGRE").QW.LevelColor
	near(L(39, 36)[1], 0xF0 / 255, "difícil") near(L(39, 36)[2], 0x8A / 255, "coral")
	near(L(36, 36)[2], 0xC0 / 255, "normal") near(L(32, 36)[1], 0x6F / 255, "fácil")
	near(L(10, 36)[1], 0xB4 / 255, "sin experiencia") near(L(nil, 36)[2], 0xC0 / 255, "sin nivel")
end)
test("misiones: varios objetivos, porcentaje, completada y fallida", function()
	for _, look in ipairs({ "MINIMAL", "ALEGRE" }) do
		local many = q(1, 0, 1, { objs = { { text = "A", have = 8, need = 8, done = true }, { text = "B", have = 2, need = 3 }, { text = "C", have = 0, need = 1 },
			{ text = "D", have = 0, need = 1 }, { text = "E", have = 0, need = 1 } } })
		local D = draw(look, nil, { many }, { focus = 1 })
		local shown = {}
		for _, l in ipairs(D.v.focus.lines) do if l.text:IsShown() then shown[#shown + 1] = l.text.text:sub(1, 1) end end
		eq(table.concat(shown), "BCDE", look .. " primero lo que falta, cuatro como mucho")
		D.paint({ q(1, 0, 1, { pct = 72 }) }, 1)
		eq(look == "MINIMAL" and D.v.focus.big.text or D.v.focus.lines[1].count.text, "72%", look)
		D.paint({ q(1, 10, 10, { state = "ready", place = "Booty Bay" }) }, 1)
		eq(D.v.focus.lines[1].text.text, "Lista para entregar · Booty Bay", look)
		D.paint({ q(2, 0, 10, { state = "failed" }) })
		eq(rowOf(D, 2).count.text, "Fallida", look)
	end
end)
test("misiones: repintar no crea marcos ni deja filas viejas", function()
	for _, look in ipairs({ "MINIMAL", "ALEGRE" }) do
		local D = draw(look)
		D.paint(D.QD.Sample(18), -1)
		local n = D.frames
		D.paint(D.QD.Sample(18), -2)
		eq(D.frames, n, look .. " mismos marcos")
		D.paint({ q(1, 0, 5), q(2, 0, 5), q(3, 0, 5) }, 1)
		eq(#rows(D), 2, look .. " solo las de ahora")
		D.paint({ q(1, 0, 5) }, nil)
		eq(D.v.focus:IsShown(), false, look .. " sin destacada")
	end
end)
test("misiones: alto máximo y rueda", function()
	for _, look in ipairs({ "MINIMAL", "ALEGRE" }) do
		local D = draw(look, { maxh = 300 })
		D.paint(D.QD.Sample(18), -1)
		eq(D.v:Height() <= 300, true, look .. " no pasa del máximo: " .. D.v:Height())
		eq(D.v.scroll.wheel, true, look .. " rueda") eq(D.v.thumb:IsShown(), true, look)
		local before = tonumber(D.v.more.text:match("%d+"))
		D.v:ScrollBy(2)
		eq(tonumber(D.v.more.text:match("%d+")) < before, true, look .. " quedan menos")
		D.v:ScrollBy(99)
		eq(D.v.more.text, "", look .. " al final no queda nada")
		local off = D.v.scroll.scrollY
		D.v:ScrollBy(5) eq(D.v.scroll.scrollY, off, look .. " no pasa del final")
		D.v:ScrollBy(-99) eq(D.v.scroll.scrollY, 0, look .. " ni del principio")
		local cut = 0
		D.v:ScrollBy(3)
		for _, r in ipairs(rows(D)) do
			local whole = r.y >= D.v.off - 1 and r.y + r:GetHeight() <= D.v.off + D.v.viewH + 1
			if not whole and r:GetAlpha() > 0 then cut = cut + 1 end
		end
		eq(cut, 0, look .. " ninguna fila a medias")
		D.v:ScrollBy(99)
		D.paint({ q(1, 0, 5), q(2, 0, 5) }, 1)
		eq(rowOf(D, 2):GetAlpha(), 1, look .. " y se vuelve a ver")
		eq(D.v.scroll.scrollY, 0, look .. " lista corta: arriba") eq(D.v.scroll.wheel, false, look .. " sin rueda")
		eq(D.v.thumb:IsShown(), false, look) eq(D.v.more:IsShown(), false, look)
	end
end)
test("misiones: un nombre muy largo no pisa la cuenta", function()
	local long = "The Really Long Quest Name That Never Seems To End"
	for _, look in ipairs({ "MINIMAL", "ALEGRE" }) do
		local D = draw(look, nil, { q(1, 1, 2, { title = long }), q(2, 3, 10, { title = long }) }, { focus = 1 })
		local r = rowOf(D, 2)
		local taken = look == "MINIMAL" and 70 or 24 + 35
		eq(r.name:GetWidth() + r.count:GetStringWidth() + taken <= D.v:GetWidth(), true, look .. " fila")
		eq(D.v.focus.name:GetWidth() + D.v.focus.level:GetStringWidth() + (look == "MINIMAL" and 70 or 47) <= D.v:GetWidth(), true, look .. " destacada")
		eq(r.name:GetWidth() > 60, true, look .. " se lee algo")
	end
end)
test("misiones: opciones que cambian el dibujo", function()
	local list = { q(1, 1, 2), q(2, 3, 10), q(3, 1, 1, { state = "ready", place = "Booty Bay" }) }
	local D = draw("MINIMAL", { align = "LEFT", level = false, place = false, counter = false, titleSize = 1.5, face = "OSWALD", back = 0.5 }, list, { focus = 1 })
	eq(D.v.focus.ring.base.points[1][4], 35, "el eje pasa a la izquierda")
	eq(D.v.focus.level:IsShown(), false, "sin nivel") eq(rowOf(D, 3).note:IsShown(), false, "sin lugar")
	eq(D.v.total:IsShown(), false, "sin contador") eq(D.v.focus.name.fontSize, 24.5 * 1.5) eq(D.v.focus.name.fontFile, "ob")
	eq(D.v.bg:IsShown(), true, "con fondo")
end)
test("misiones: tiempo restante", function()
	local QW = draw("MINIMAL").QW
	eq(QW.Clock(252), "4:12") eq(QW.Clock(3725), "1:02:05") eq(QW.Clock(-3), "0:00")
	local D = draw("MINIMAL", nil, { q(1, 0, 1, { ends = 5252 }) }, { focus = 1 })
	eq(D.v.focus.lines[2].text.text, "Quedan 4:12")
end)

test("misiones: el tiempo se ve también en la que solo falta entregar", function()
	for _, look in ipairs({ "MINIMAL", "ALEGRE" }) do
		local t = { state = "ready", place = "Booty Bay", ends = 5180 }
		local D = draw(look, nil, { q(1, 1, 1, t), q(2, 0, 1) }, { focus = 1 })
		eq(D.v.focus.lines[2].text.text, "Quedan 3:00", look)
		D.paint({ q(1, 1, 1, t), q(2, 0, 1) }, 2)
		eq(rowOf(D, 1).note.text, "Quedan 3:00 · Booty Bay", look) eq(rowOf(D, 1).disc:IsShown(), false)
		eq(D.v.labels[1].text, "Ahora", look)
		D.paint({ q(1, 1, 1, { ends = 5030 }) }, 1)
		eq(D.v.focus.lines[2].text.tc[1] > 0.9, true, look .. " el último minuto, en rojo")
	end
end)
test("misiones: una etapa enseña su número y hasta ocho objetivos", function()
	for _, look in ipairs({ "MINIMAL", "ALEGRE" }) do
		local objs = {} for i = 1, 9 do objs[i] = { text = "Jefe " .. i, have = 0, need = 1, done = false } end
		objs[1] = { text = "Asedio", pct = 40 }
		local D = draw(look, nil, { q(QC.SCENARIO, 0, 1, { scenario = true, stage = "Etapa 2 de 4 · Asalto", objs = objs, ends = 5180 }) }, { focus = QC.SCENARIO })
		local l = D.v.focus.lines
		eq(l[1].text.text, "Etapa 2 de 4 · Asalto", look) eq(l[9].text.text:find("Jefe 8") ~= nil, true) eq(l[10].text.text, "Quedan 3:00")
		eq((look == "MINIMAL" and l[2].text.text or l[2].count.text):find("40%%") ~= nil, true, look .. " porcentaje")
	end
	near((QC.Progress({ objs = { { pct = 40 }, { done = true } } })), 0.7, "cuenta en el total")
end)

---------------------------------------------------------------------------
-- En pantalla: Modules/QuestList.lua, y el sitio de las secciones de Blizzard
-- (Modules/Objectives.lua)
---------------------------------------------------------------------------
local function screen(own, look)
	if own then local copy = {} for k, v in pairs(own) do copy[k] = v end own = copy end
	local S = { list = {}, reads = 0, now = 100, combat = false, timers = {}, evs = {}, loaded = {} }
	local env = setmetatable({}, { __index = _G })
	env._G = env
	env.UIParent = stub.frame("Frame")
	env.UIParent:SetSize(1920, 1080)
	env.CreateFrame = function(kind, name, parent, tpl)
		local f = stub.CreateFrame(kind, name, parent)
		f.name, f.tpl = name, tpl
		S.evs[#S.evs + 1] = f
		return f
	end
	env.GetTime, env.format, env.unpack = function() return S.now end, string.format, unpack
	env.UnitLevel = function() return 36 end
	env.InCombatLockdown = function() return S.combat end
	env.hooksecurefunc = stub.hooksecurefunc
	env.ReloadUI = function() S.reloaded = true end
	env.C_AddOns = { IsAddOnLoaded = function(n) return S.loaded[n] or false end }
	env.C_Timer = { After = function(d, fn) S.timers[#S.timers + 1] = { at = S.now + d, fn = fn } end }
	local ns, HUI = stub.new({ FONTS = FONTS, look = look or "MINIMAL", isMinimal = look ~= "ALEGRE", noCodes = true })
	HUI.media = { font = "f", fontBold = "fb", white = "white", path = "P\\" }
	local col = { 0.5, 0.5, 0.5, 1 }
	HUI.colors = { text = col, dim = col, led = col, accent = col, border = col, bg = col, bgHi = col, ink = col }
	HUI.db = { style = {}, positions = {}, objectives = { own = own } }
	HUI.char, HUI.modules, HUI.commands, HUI.tests, HUI.movables = {}, {}, {}, {}, {}
	function HUI:NewModule(n) local m = { name = n } self.modules[n] = m return m end
	function HUI:IconPath(n) return n end
	function HUI:ShowCode(n) return n end
	function HUI:FS(n) return n end
	function HUI:Slice(t, f) t:SetTexture(f) end
	function HUI:RegisterCommand(n, _, fn) self.commands[n] = fn end
	function HUI:RegisterTest(n, fn) self.tests[n] = fn end
	function HUI:Print(m) S.said = m end
	function HUI:Anim() return S.anim or false end
	function HUI:AnimLevel() return { ripple = 0.85 } end
	function HUI:FlowPeriod() return 6 end
	function HUI:OnAnimChanged(fn) S.animChanged = fn end
	function HUI:CreateText(p) local fs = p:CreateFontString() fs:SetFont("f", 10, "") return fs end
	for _, k in ipairs({ "CreateIcon", "CreateLine", "CreateBackground" }) do HUI[k] = function(_, p) return p:CreateTexture() end end
	function HUI:CreateLED(p) local t = p:CreateTexture() t.SetState = function() end return t end
	function HUI:CreateBorder(f) f.huiBorder = {} end
	for _, k in ipairs({ "KillTexture", "ClearTexture", "StripTextures", "LedToGlyph" }) do HUI[k] = function() end end
	function HUI:SafeRegister(f, ...) for i = 1, select("#", ...) do f:RegisterEvent((select(i, ...))) end end
	HUI.RelScale = function() return 1 end
	function HUI:ScreenRect(f) if f.rect then return unpack(f.rect) end if f.anchorRect then return f.anchorRect() end end
	function HUI:MakeMovable(f, key, default) f.huiOverlay = env.CreateFrame("Button", nil, f) f.huiKey, f.huiDefault, self.movables[key] = key, default, f f:SetScript("OnDragStop", function() end) self:RestorePosition(f) end
	function HUI:RestorePosition(f) local d = self.db.positions[f.huiKey] or f.huiDefault f:ClearAllPoints() f:SetPoint(d[1], env.UIParent, d[2], d[3], d[4]) end
	-- seguimiento de Blizzard: mazmorra, campaña, misiones y logros
	local tr = stub.frame("Frame", env.UIParent)
	tr.rect = { 1600, 200, 280, 600 }
	tr.Header, tr.NineSlice = stub.frame("Frame", tr), stub.frame("Frame", tr)
	tr.Header.Text = tr.Header:CreateFontString()
	tr.Header.MinimizeButton = stub.frame("Button", tr.Header)
	tr.IsCollapsed = function() return S.collapsed or false end
	tr.SetCollapsed = function() end
	for _, k in ipairs({ "Update", "MarkDirty", "UpdateHeaderPosition" }) do tr[k] = function() S[k] = (S[k] or 0) + 1 end end
	tr.modules = {}
	for i, n in ipairs({ "ScenarioObjectiveTracker", "CampaignQuestObjectiveTracker", "QuestObjectiveTracker", "AchievementObjectiveTracker" }) do
		local m = stub.frame("Frame", tr)
		m.Header = stub.frame("Frame", m)
		m.Header.MinimizeButton = stub.frame("Button", m.Header)
		m.usedBlocks = {}
		m.Update, m.MarkDirty, m.EndLayout = tr.Update, tr.MarkDirty, function() end
		m:SetPoint("TOP", tr, "TOP", 0, -30 * i)
		for _, k in ipairs({ "ChallengeModeBlock", "ProvingGroundsBlock", "MawBuffsBlock", "TieredEntranceTraitsBlock", "TopWidgetContainerBlock", "BottomWidgetContainerBlock" }) do m[k] = false end
		env[n], tr.modules[i] = m, m
	end
	env.ObjectiveTrackerFrame = tr
	env.C_QuestLog = { GetNumQuestWatches = function() return 0 end }
	-- lo que se le pide al juego queda apuntado en S.did: { "Función", id }
	S.did, S.popups, S.group, S.shift, S.removable = {}, {}, false, false, true
	local function note(name) return function(id) S.did[#S.did + 1] = name .. ":" .. tostring(id) end end
	env.C_QuestLog.RemoveQuestWatch = note("RemoveQuestWatch")
	env.C_QuestLog.IsPushableQuest = function(id) return id ~= 9 end
	env.C_SuperTrack = { GetSuperTrackedQuestID = function() return S.tracked or 0 end, SetSuperTrackedQuestID = note("Super") }
	env.QuestUtil = { CanRemoveQuestWatch = function() return S.removable end, ShareQuest = note("Share") }
	env.ChatFrameUtil = { TryInsertQuestLinkForQuestID = function(id) if S.typing then note("Link")(id) return true end return false end }
	for _, k in ipairs({ "QuestMapFrame_OpenToQuestDetails", "ShowQuestComplete", "ShowQuestOffer", "RemoveAutoQuestPopUp" }) do env[k] = note(k) end
	env.IsModifiedClick = function() return S.shift end
	env.IsInGroup = function() return S.group end
	env.IsInInstance = function() return S.instance ~= nil, S.instance or "none" end
	env.MenuUtil = { CreateContextMenu = function(_, build)
		S.menu = {}
		build(nil, { CreateTitle = function(_, t) S.menu.title = t end, CreateButton = function(_, t, fn) S.menu[#S.menu + 1] = t S.menu[t] = fn end })
	end }
	local tip = stub.frame("Frame")
	S.tip, env.GameTooltip = tip, tip
	function tip:SetOwner(f) self.owner, self.lines, self.party = f, {}, nil end
	function tip:IsOwned(f) return self.owner == f end
	function tip:AddLine(t) self.lines[#self.lines + 1] = t end
	function tip:SetText(t) self:AddLine(t) end
	function tip:AddDoubleLine(a, b) self.lines[#self.lines + 1] = a .. "|" .. b end
	function tip:SetQuestPartyProgress(id) self.party = id end
	function tip:Hide() self.owner = nil end
	env.C_Item = { GetItemCount = function() return 1 end }
	env.C_Container = { GetItemCooldown = function() return S.cdStart or 0, S.cdDur or 0, 1 end }
	S.cdFrames = 0
	env.CooldownFrame_Set = function(cd, start, dur) cd.cooldown = { start, dur } end
	for _, f in ipairs({ "Objectives", "QuestCore", "QuestData", "QuestDraw", "QuestList" }) do loadIn(env, ns, "Modules/" .. f .. ".lua") end
	ns.QuestData.Read = function() S.reads = S.reads + 1 return S.list, S.taken end
	ns.QuestData.Popups = function() return S.popups end
	function S.load(path) loadIn(env, ns, path) end
	-- el marco (destacada o fila) que enseña esa misión
	function S.at(id)
		local v = S.QL.view
		if v.focus:IsShown() and v.focus.quest and v.focus.quest.id == id then return v.focus end
		for _, r in ipairs(v.rows) do if r:IsShown() and r.quest and r.quest.id == id then return r end end
	end
	function S.click(f, button)
		if type(f) == "number" then f = S.at(f) end
		if not f.mouse then error("no recibe el ratón", 2) end
		f.scripts.OnMouseUp(f, button or "LeftButton", true)
	end
	function S.asked() local t = table.concat(S.did, " ") S.did = {} return t end
	S.ns, S.env, S.HUI, S.tr, S.QL, S.OB, S.QC = ns, env, HUI, tr, ns.QuestList, HUI.modules.Objectives, ns.QuestCore
	function S.fire(ev, ...) for _, f in ipairs(S.evs) do if f.events and f.events[ev] and f.scripts.OnEvent then f.scripts.OnEvent(f, ev, ...) end end end
	function S.tick(sec)
		S.now = S.now + sec
		local due = S.timers
		S.timers = {}
		for _, t in ipairs(due) do if t.at <= S.now + 0.001 then t.fn() else S.timers[#S.timers + 1] = t end end
	end
	function S.start(list)
		S.list = list or S.list
		S.OB:Enable()
		if S.QL.view then S.QL.view.anchorRect = function() local w, h = S.QL.view:GetWidth(), S.QL.view:GetHeight() return 1880 - w, 800 - h, w, h end end
		if S.QL.anchor then S.QL.anchor.rect = { 1540, 760, 340, 40 } end
		S.tick(0.1)
	end
	return S
end
local OWN = { who = "ENSO" }

test("misiones: una ráfaga de avisos, una sola lectura", function()
	local S = screen(OWN) S.start({ q(1, 0, 5) })
	local n = S.reads
	for _ = 1, 20 do S.fire("QUEST_LOG_UPDATE") end
	S.tick(0.1)
	eq(S.reads, n + 1, "una")
	eq(S.QL.view:IsShown(), true)
end)
test("misiones: sin ninguna seguida no queda nada en pantalla", function()
	local S = screen(OWN) S.start({})
	eq(S.QL.view:IsShown(), false, "oculta") eq(S.QL.anchor.mouse or false, false, "sin ratón")
	S.list = { q(1, 0, 5) } S.fire("QUEST_WATCH_LIST_CHANGED") S.tick(0.1)
	eq(S.QL.view:IsShown(), true, "vuelve")
end)
test("misiones: la completada baja sola a los 8 s", function()
	local S = screen(OWN) S.start({ q(1, 0, 5), q(2, 1, 2) })
	S.list = { q(1, 0, 5), q(2, 2, 2, { state = "ready" }) } S.fire("QUEST_LOG_UPDATE") S.tick(0.1)
	eq(S.QL.view.focus.quest.id, 2, "se ve completa")
	S.tick(8.1) S.tick(0.1)
	eq(S.QL.view.focus.quest.id, 1, "sin que el juego avise")
	eq(#S.timers, 0, "sin temporizadores colgados")
end)
test("misiones: en combate, la destacada y las de tu zona", function()
	local S = screen(OWN) S.start({ q(1, 0, 5), q(2, 0, 5), q(3, 0, 5, { zone = false }) })
	local function n() local c = 0 for _, r in ipairs(S.QL.view.rows) do if r:IsShown() then c = c + 1 end end return c end
	eq(n(), 2)
	S.fire("PLAYER_REGEN_DISABLED") S.tick(0.1) eq(n(), 1, "peleando")
	S.fire("PLAYER_REGEN_ENABLED") S.tick(0.1) eq(n(), 2, "al salir")
end)
test("misiones: las de Blizzard se apartan y las demás secciones quedan debajo", function()
	local S = screen(OWN) S.start({ q(1, 0, 5), q(2, 0, 5) })
	local before = {}
	for i, m in ipairs(S.tr.modules) do before[i] = {} for k in pairs(m) do before[i][k] = true end end
	S.tr:UpdateHeaderPosition()
	local dungeon, campaign, quests, feats = unpack(S.tr.modules)
	for _, m in ipairs({ campaign, quests }) do eq(m.points[1][4], -5000, "fuera") eq(m:GetAlpha(), 0) end
	eq(#dungeon.points, 1) eq(dungeon.points[1][2], S.env.UIParent, "por coordenadas: anclada a la lista, la protegería")
	eq(dungeon.points[1][4], 1880, "mismo borde derecho") eq(dungeon.points[1][5], 800 - S.QL.view:GetHeight() - 12, "justo debajo")
	eq(feats.points[1][2], dungeon, "y la siguiente, tras ella")
	eq(S.Update, nil, "no se llama a Update") eq(S.MarkDirty, nil, "ni a MarkDirty")
	for i, m in ipairs(S.tr.modules) do for k in pairs(m) do if k ~= "alphaV" then eq(before[i][k], true, "campo nuevo en una sección: " .. tostring(k)) end end end
	eq(S.tr.Header:GetAlpha(), 0, "su cabecera tampoco") eq(S.OB.panel:GetAlpha(), 0)
	S.collapsed = true S.tr:UpdateHeaderPosition()
	eq(S.tr.Header:GetAlpha(), 1, "plegado: se deja ver para poder abrirlo")
end)
test("misiones: el marco de tiempos de Blizzard no queda detrás de la lista", function()
	local S = screen(OWN)
	local t = stub.frame("Frame", S.tr)
	t:SetPoint("TOP", S.tr, "TOP", 0, -10)
	S.env.QuestTimerFrame = t
	S.start({ q(1, 0, 5) })
	eq(t:GetAlpha(), 0) eq(#t.points, 1) eq(t.points[1][4], -5000, "fuera de la pantalla")
	S = screen({ who = "SKIN" }) t = stub.frame("Frame", S.tr) S.env.QuestTimerFrame = t S.start({ q(1, 0, 5) })
	eq(t:GetAlpha(), 1, "con el seguimiento de Blizzard, se queda")
end)
test("misiones: la sección de Blizzard se aparta mientras la enseña Ensō, y vuelve", function()
	local S = screen(OWN)
	local sc = q(-1000000, 0, 2, { scenario = true, extra = true })
	S.taken = { ScenarioObjectiveTracker = true }
	S.start({ sc, q(1, 0, 5) })
	local d = S.tr.modules[1]
	eq(d:GetAlpha(), 0) eq(d.points[1][4], -5000) eq(S.QL.view.focus.quest, sc) eq(S.QL.model.total, 1, "la etapa no cuenta como misión")
	S.click(sc.id) eq(S.HUI.char.quests.pin, nil, "no se fija") S.click(sc.id, "RightButton") eq(S.menu, nil, "ni tiene menú")
	S.list, S.taken = { q(1, 0, 5) }, {} S.fire("SCENARIO_UPDATE") S.tick(0.1)
	eq(d:GetAlpha(), 1) eq(d.points[1][4], 1880, "otra vez bajo la lista")
	S = screen({ who = "ENSO", focus = "NONE" }) S.taken = { ScenarioObjectiveTracker = true } S.start({ sc, q(1, 0, 5) })
	eq(S.tr.modules[1]:GetAlpha(), 1, "sin destacada no cabe: la enseña Blizzard") eq(S.at(sc.id), nil)
end)
test("misiones: si el panel del evento llega después, se vuelve a decidir", function()
	local S = screen(OWN) S.start({ q(1, 0, 5) })
	local n, panel = S.reads, false
	S.tr:UpdateHeaderPosition() S.tick(0.1) eq(S.reads, n, "sin cambios no se relee")
	S.env.ScenarioObjectiveTracker.MawBuffsBlock = { IsShown = function() return panel end }
	panel = true S.tr:UpdateHeaderPosition() S.tick(0.1) eq(S.reads, n + 1)
	S.tr:UpdateHeaderPosition() S.tick(0.1) eq(S.reads, n + 1, "una vez")
end)
test("misiones: menú de un evento y de una con tiempo que no sigues", function()
	local S = screen(OWN)
	S.env.QuestUtil.UntrackWorldQuest = function(id) S.did[#S.did + 1] = "UntrackWorld:" .. id end
	S.start({ q(1, 0, 5), q(2, 0, 5, { task = true, extra = true }), q(3, 0, 5, { task = true, extra = true, world = true, watched = true }), q(4, 0, 5, { extra = true, ends = 9000 }) })
	S.click(2, "RightButton") eq(table.concat(S.menu, ","), "Seguir en el mapa", "evento de zona")
	S.click(3, "RightButton") S.menu["Dejar de seguir"]() eq(S.asked(), "UntrackWorld:3")
	S.click(4, "RightButton") eq(S.menu["Dejar de seguir"], nil, "no la sigues") eq(S.menu["Ver detalles"] ~= nil, true)
end)
test("misiones: una sección protegida no se mueve en combate y se pone al día al salir", function()
	local S = screen(OWN) S.start({ q(1, 0, 5) })
	local d = S.tr.modules[1]
	d.IsProtected = function() return true end
	S.combat = true S.fire("PLAYER_REGEN_DISABLED")
	d:ClearAllPoints() S.tr:UpdateHeaderPosition()
	eq(#d.points, 0, "ni se toca")
	S.combat = false S.fire("PLAYER_REGEN_ENABLED") S.tick(0.1)
	eq(#d.points, 1, "colocada")
end)
test("misiones: quién las muestra", function()
	local S = screen({ who = "BLIZZARD" }) S.start({ q(1, 0, 5) })
	eq(S.QL.view, nil, "sin lista") eq(S.OB.panel, nil, "ni piel")
	S = screen({ who = "SKIN" }) S.start({ q(1, 0, 5) })
	eq(S.QL.view, nil, "piel: sin lista") eq(S.OB.panel ~= nil, true) eq(S.OB.panel:GetAlpha(), 1)
	S.tr:UpdateHeaderPosition() eq(S.tr.modules[3].points[1][4], 0, "y las misiones en su sitio")
	S = screen(OWN) S.loaded.EllesmereUIQuestTracker = true S.start({ q(1, 0, 5) })
	local who, other = S.OB:Who()
	eq(who, "BLIZZARD") eq(other, "EllesmereUI Quest Tracker") eq(S.QL.view, nil, "se aparta solo") eq(S.OB.panel, nil)
	S = screen({ who = "ENSO" }) S.start({ q(1, 0, 5) })
	eq(S.QL.view ~= nil, true) eq(S.OB.panel ~= nil, true, "la piel sigue en las demás secciones")
end)
test("misiones: la lista no lleva nada seguro dentro", function()
	local S = screen(OWN) S.start({ q(1, 0, 5), q(2, 0, 5) })
	for _, f in ipairs(S.evs) do eq(tostring(f.tpl or ""):find("Secure"), nil, "marco seguro") end
end)
test("misiones: sale donde estaba la de Blizzard, o donde la dejaste", function()
	local S = screen(OWN) S.start({ q(1, 0, 5) })
	local p = S.QL.anchor.points[1]
	eq(p[1], "TOPRIGHT") eq(p[4], 1880 - 1920) eq(p[5], 800 - 1080)
	S.HUI.db.positions.questlist = { "CENTER", "CENTER", 5, 5 }
	S.HUI:RestorePosition(S.QL.anchor)
	S.fire("QUEST_LOG_UPDATE") S.tick(0.1)
	eq(S.QL.anchor.points[1][1], "CENTER", "no se recoloca")
end)
-- Mover (2026-12-29): solo se podía agarrar por una franja de 40 px arriba
test("misiones: al mover se agarra de toda la lista, con el arrastre propio", function()
	local list = {} for i = 1, 6 do list[i] = q(i, 0, 5) end
	local S = screen(OWN) S.start(list)
	local a = S.QL.anchor
	eq(a.huiManualDrag, true, "arrastre propio")
	local function bottom()
		local o = a.huiOverlay
		eq(o.points[1][1], "TOPLEFT") eq(o.points[2][1], "BOTTOMRIGHT") eq(o.points[2][2], a)
		return a:GetHeight() - (o.points[2][5] or 0)
	end
	local tall = bottom()
	assert(tall >= S.QL.view:GetHeight() * S.QL:Get("scale") - 0.5 and tall > 100, "cubre la lista: " .. tall)
	S.list = {} S.fire("QUEST_LOG_UPDATE") S.tick(0.1)
	eq(bottom(), 40, "sin misiones, solo la franja")
end)
test("misiones: el seguimiento de Blizzard no se queda sin sitio al moverlo en el Modo Edición", function()
	local S = screen(OWN)
	local tr, x, y = S.tr, 1000, 500
	S.env.GetCursorPosition = function() return x, y end
	S.env.UIParent.GetEffectiveScale = function() return 1 end
	tr.OnEditModeEnter = function() end
	tr.StartMoving = function(f) f:ClearAllPoints() end
	tr.StopMovingOrSizing = function(f) if S.good then f:SetPoint("CENTER", S.env.UIParent, "CENTER", 1, 2) end end
	tr.SetPointBase = tr.SetPoint
	S.start({ q(1, 0, 5) })
	tr:StartMoving() x, y = 900, 450 tr:StopMovingOrSizing()
	eq(#tr.points, 1, "tiene sitio")
	local p = tr.points[1]
	eq(p[1], "TOPRIGHT") eq(p[3], "TOPRIGHT") eq(p[4], 1880 - 1920 - 100, "sigue al ratón") eq(p[5], 800 - 1080 - 50)
	-- sin medida al empezar (el juego lo acaba de soltar de su columna): vale la de antes
	tr:OnEditModeEnter() tr.rect, tr.points = {}, {}
	tr:StartMoving() x = 910 tr:StopMovingOrSizing()
	eq(#tr.points, 1, "también") eq(tr.points[1][4], 1880 - 1920 + 10)
	S.good = true tr:StartMoving() tr:StopMovingOrSizing()
	eq(#tr.points, 1) eq(tr.points[1][1], "CENTER", "si el juego lo deja bien, no se toca")
end)
test("misiones: nunca pasa del borde de abajo de la pantalla", function()
	local S = screen(OWN) S.start({})
	S.QL.anchor.rect = { 1540, 260, 340, 40 } -- solo quedan 300 hacia abajo
	S.list = {} for i = 1, 25 do S.list[i] = q(i, 0, 5) end
	S.fire("QUEST_LOG_UPDATE") S.tick(0.1)
	eq(S.QL.view:GetHeight() <= 280, true, "alto " .. S.QL.view:GetHeight())
end)
test("misiones: el comando abre su página y la muestra larga se quita sola", function()
	local S = screen(OWN) S.start({ q(1, 0, 5) })
	function S.HUI:ToggleConfig(page) S.page = page end
	S.HUI.commands.objetivos() eq(S.page, "OBJECTIVES") eq(S.reloaded, nil)
	S = screen(OWN) S.start({ q(1, 0, 5) })
	S.HUI.tests.objetivos() S.tick(0.1) eq(S.QL.view.focus.quest.id, -1, "muestra")
	S.fire("PLAYER_REGEN_DISABLED") S.tick(0.1) eq(S.QL.view.focus.quest.id, 1, "en combate, las de verdad")
end)

---------------------------------------------------------------------------
-- Ratón y menú
---------------------------------------------------------------------------
test("misiones: clic fija y otro clic suelta", function()
	local S = screen(OWN) S.start({ q(1, 0, 5), q(2, 0, 5) })
	eq(S.at(1) == S.QL.view.focus, true, "la primera")
	S.click(2) S.tick(0.1)
	eq(S.HUI.char.quests.pin, 2, "se guarda") eq(S.QL.view.focus.quest.id, 2, "arriba")
	S.click(2) S.tick(0.1)
	eq(S.HUI.char.quests.pin, nil, "suelta") eq(S.QL.view.focus.quest.id, 1)
	S.QL.view.focus.scripts.OnMouseUp(S.QL.view.focus, "LeftButton", false)
	eq(S.HUI.char.quests.pin, nil, "soltar el botón fuera no cuenta")
end)
test("misiones: sin destacada, el clic abre los detalles", function()
	local S = screen({ who = "ENSO", focus = "NONE" }) S.start({ q(1, 0, 5) })
	S.click(1)
	eq(S.asked(), "QuestMapFrame_OpenToQuestDetails:1") eq(S.HUI.char.quests.pin, nil)
end)
test("misiones: mayús + clic enlaza en el chat o deja de seguir", function()
	local S = screen(OWN) S.start({ q(1, 0, 5) })
	S.shift, S.typing = true, true S.click(1) eq(S.asked(), "Link:1", "escribiendo: solo enlaza")
	S.typing = false S.click(1) eq(S.asked(), "RemoveQuestWatch:1")
	S.removable = false S.click(1) eq(S.asked(), "", "el juego no deja quitarla")
	eq(S.HUI.char.quests.pin, nil, "y no la fija")
end)
test("misiones: menú con el botón derecho", function()
	local S = screen(OWN) S.start({ q(1, 0, 5), q(9, 0, 5) })
	local function names() return table.concat(S.menu, ", ") end
	S.click(1, "RightButton")
	eq(S.menu.title, "Q1") eq(names(), "Ver detalles, Seguir en el mapa, Dejar de seguir", "sin grupo no se comparte")
	S.group, S.tracked = true, 1
	S.click(1, "RightButton")
	eq(names(), "Ver detalles, Quitar del mapa, Compartir con el grupo, Dejar de seguir")
	for _, k in ipairs({ "Ver detalles", "Quitar del mapa", "Compartir con el grupo", "Dejar de seguir" }) do S.menu[k]() end
	eq(S.asked(), "QuestMapFrame_OpenToQuestDetails:1 Super:0 Share:1 RemoveQuestWatch:1")
	S.removable = false
	S.click(9, "RightButton") eq(names(), "Ver detalles, Seguir en el mapa", "ni compartir ni quitar")
	S.menu["Seguir en el mapa"]() eq(S.asked(), "Super:9")
end)
test("misiones: los detalles no se abren en combate, y se dice", function()
	local S = screen(OWN) S.start({ q(1, 0, 5), q(2, 5, 5, { state = "ready", auto = true }) })
	S.combat = true
	S.click(1, "RightButton") S.menu["Ver detalles"]()
	eq(S.asked(), "", "no se toca el mapa") eq(S.said, "En combate no se puede abrir el registro de misiones.")
	S.click(2, "RightButton") S.menu["Completar misión"]()
	eq(S.asked(), "ShowQuestComplete:2", "completar a distancia no abre el mapa")
end)
test("misiones: ayuda, a solas y en grupo", function()
	local S = screen(OWN)
	S.start({ q(1, 0, 5, { objs = { { text = "A", have = 1, need = 5 }, { text = "B", have = 2, need = 2, done = true } } }), q(2, 5, 5, { state = "ready", place = "Booty Bay" }) })
	local f = S.at(1)
	f.scripts.OnEnter(f)
	eq(table.concat(S.tip.lines, " / "), "Q1 / A|1/5 / B|2/2 / Clic: fijar arriba · clic derecho: menú")
	near(f.name.tc[1], 0x80 / 255, "el nombre se ilumina")
	S.list[1].objs[1].have = 3 S.fire("QUEST_LOG_UPDATE") S.tick(0.1)
	eq(S.tip.lines[2], "A|3/5", "al día mientras se mira") near(f.name.tc[1], 0x80 / 255, "sigue iluminado")
	f.scripts.OnLeave(f) eq(S.tip.owner, nil, "se quita") eq(f.name.tc[1], 1)
	f = S.at(2) f.scripts.OnEnter(f)
	eq(S.tip.lines[2], "Lista para entregar · Booty Bay")
	S.group = true f = S.at(1) f.scripts.OnEnter(f)
	eq(S.tip.party, 1, "en grupo, el avance de todos")
end)
test("misiones: el ratón solo se queda donde hay texto", function()
	local on = { click = function() end, enter = function() end, leave = function() end, fold = function() end, popup = function() end }
	local D = draw("MINIMAL", { maxh = 300 }, nil, { on = on })
	D.paint(D.QD.Sample(18), -1)
	local r = rows(D)[1]
	eq(r.mouse, true) eq(r.hit[1] > 30, true, "hueco a la izquierda: pasa de largo") eq(r.hit[2], 0)
	for _, x in ipairs(rows(D)) do eq(x.mouse, x:GetAlpha() > 0, "las que no se ven no estorban") end
	D = draw("MINIMAL", { align = "LEFT" }, { q(1, 0, 5), q(2, 0, 5) }, { on = on, focus = 1 })
	eq(rowOf(D, 2).hit[1], 0) eq(rowOf(D, 2).hit[2] > 50, true, "alineada a la izquierda, al revés")
	D = draw("ALEGRE", nil, { q(1, 0, 5), q(2, 0, 5) }, { focus = 1 })
	eq(rowOf(D, 2).mouse or false, false, "la vista previa no recibe el ratón") eq(D.v.focus.mouse or false, false)
end)
test("misiones: las de muestra no hacen nada", function()
	local S = screen(OWN) S.start({ q(1, 0, 5) })
	S.HUI.tests.objetivos() S.tick(0.1)
	S.click(-2) S.click(-2, "RightButton")
	eq(S.asked(), "") eq(S.menu, nil) eq(S.HUI.char.quests.pin, nil)
end)

---------------------------------------------------------------------------
-- Avisos, plegar, tiempo, ocultar y movimiento
---------------------------------------------------------------------------
test("misiones: aviso de misión descubierta o completada a distancia", function()
	for _, look in ipairs({ "MINIMAL", "ALEGRE" }) do
		local S = screen(OWN, look)
		S.popups = { { id = 7, kind = "OFFER", title = "Nueva" }, { id = 8, kind = "COMPLETE", title = "Hecha" } }
		S.start({})
		local v = S.QL.view
		eq(v:IsShown(), true, look .. " sale aunque no sigas ninguna")
		eq(v.pops[1].name.text, "Nueva") eq(v.pops[2].name.text, "Hecha")
		S.click(v.pops[1]) eq(S.asked(), "ShowQuestOffer:7 RemoveAutoQuestPopUp:7")
		S.click(v.pops[2]) eq(S.asked(), "ShowQuestComplete:8 RemoveAutoQuestPopUp:8")
		S.popups = {} S.list = { q(1, 0, 5) } S.fire("QUEST_AUTOCOMPLETE") S.tick(0.1)
		eq(v.pops[1]:IsShown(), false, look .. " se va") eq(v.focus:IsShown(), true)
	end
end)
test("misiones: los avisos van encima de la destacada", function()
	local D = draw("ALEGRE")
	D.paint({ q(1, 0, 5) }, 1)
	local y = D.v.focus.points[1][5]
	D.paint({ q(1, 0, 5) }, 1, { popups = { { id = 7, kind = "OFFER", title = "Nueva" } } })
	eq(D.v.focus.points[1][5] < y, true, "la destacada baja") eq(D.v.pops[1].points[1][5], y, "y él ocupa su sitio")
end)
test("misiones: plegar deja solo la cabecera y se recuerda", function()
	for _, look in ipairs({ "MINIMAL", "ALEGRE" }) do
		local S = screen(OWN, look) S.start({ q(1, 0, 5), q(2, 0, 5) })
		local v = S.QL.view
		local full = v:GetHeight()
		S.click(v.head) S.tick(0.1)
		eq(S.HUI.char.quests.closed, true, look) eq(v:IsShown(), true) eq(v.focus:IsShown(), false) eq(S.at(2), nil)
		eq(v:GetHeight() < 40 and v:GetHeight() < full, true, look .. " alto") eq(v.bg:IsShown(), false, look .. " sin panel")
		S.popups = { { id = 7, kind = "OFFER", title = "Nueva" } } S.fire("QUEST_LOG_UPDATE") S.tick(0.1)
		eq(v.pops[1]:IsShown(), true, look .. " un aviso se ve igual")
		S.click(v.head) S.tick(0.1)
		eq(S.HUI.char.quests.closed, nil) eq(v.focus:IsShown(), true, look .. " desplegada")
	end
end)
test("misiones: el tiempo se repinta cada segundo solo si hace falta", function()
	local S = screen(OWN) S.start({ q(1, 0, 5, { ends = 352.1 }), q(2, 0, 5) })
	local v = S.QL.view
	eq(v.focus.lines[2].text.text, "Quedan 4:12") eq(#S.timers, 1, "un reloj")
	local n = S.reads
	S.tick(1) eq(v.focus.lines[2].text.text, "Quedan 4:11") eq(S.reads, n, "sin volver a leer el registro") eq(#S.timers, 1)
	S.click(2) S.tick(0.1) eq(S.at(1).note.text, "Quedan 4:11", "también en la fila")
	S.list = { q(2, 0, 5) } S.fire("QUEST_REMOVED") S.tick(0.1) S.tick(1)
	eq(#S.timers, 0, "se para")
end)
test("misiones: con «nada» en combate no queda nada", function()
	local S = screen({ who = "ENSO", combat = "NONE" }) S.popups = { { id = 7, kind = "OFFER", title = "Nueva" } } S.start({ q(1, 0, 5) })
	S.fire("PLAYER_REGEN_DISABLED") S.tick(0.1) eq(S.QL.view:IsShown(), false, "peleando")
	S.fire("PLAYER_REGEN_ENABLED") S.tick(0.1) eq(S.QL.view:IsShown(), true, "al salir")
end)
test("misiones: se esconde por varios motivos sin que se pisen", function()
	local S = screen(OWN) S.start({ q(1, 0, 5) })
	local v = S.QL.view
	S.QL:SetHidden("mythic", true) eq(v:IsShown(), false, "al momento")
	S.QL:SetHidden("arena", true) S.QL:SetHidden("mythic", false) eq(v:IsShown(), false, "queda un motivo")
	S.fire("QUEST_LOG_UPDATE") S.tick(0.1) eq(v:IsShown(), false, "y no vuelve sola")
	S.QL:SetHidden("arena", false) eq(v:IsShown(), true)
	S.instance = "arena" S.fire("PLAYER_ENTERING_WORLD") S.tick(0.1) eq(v:IsShown(), false, "arena")
	S.instance = nil S.fire("PLAYER_ENTERING_WORLD") S.tick(0.1) eq(v:IsShown(), true)
	S.fire("PET_BATTLE_OPENING_START") eq(v:IsShown(), false, "duelo de mascotas")
	S.fire("PET_BATTLE_CLOSE") eq(v:IsShown(), true)
	S = screen({ who = "SKIN" }) S.QL:SetHidden("mythic", true) eq(S.QL.view, nil, "apagada: no pasa nada")
end)
test("misiones: en una llave de Mythic+ se esconde con las de Blizzard", function()
	local S = screen(OWN)
	S.env.C_ChallengeMode = {}
	S.HUI.db.mythic = {}
	S.load("Modules/Mythic.lua")
	S.start({ q(1, 0, 5) })
	local MK
	for _, m in pairs(S.HUI.modules) do if m.HideBlizzard then MK = m end end
	MK:HideBlizzard(true) eq(S.QL.view:IsShown(), false, "en la llave")
	MK:HideBlizzard(false) eq(S.QL.view:IsShown(), true, "al salir")
	S.HUI.db.mythic.hideBlizz = false
	MK:HideBlizzard(true) eq(S.QL.view:IsShown(), true, "si no escondes las de Blizzard, tampoco")
end)
test("misiones: fundido al cambiar la destacada y avance suave", function()
	for _, look in ipairs({ "MINIMAL", "ALEGRE" }) do
		local D = draw(look, nil, { q(1, 0, 4), q(2, 0, 4) }, { focus = 1, anim = true })
		local f = D.v.focus
		eq(f.scripts.OnUpdate, nil, look .. " la primera vez, sin movimiento")
		D.paint({ q(1, 2, 4), q(2, 0, 4) }, 1)
		near(f.ring.now, 0, look .. " sale de donde estaba")
		f.scripts.OnUpdate(f, 0.1) eq(f.ring.now > 0 and f.ring.now < 0.5, true, look .. " avanza") eq(f:GetAlpha(), 1, "sin fundido")
		D.paint({ q(1, 2, 4), q(2, 0, 4) }, 1) eq(f.ring.now > 0, true, look .. " repintar no lo reinicia")
		f.scripts.OnUpdate(f, 0.3) near(f.ring.now, 0.5, look .. " llega") eq(f.scripts.OnUpdate, nil, look .. " y se para")
		D.paint({ q(1, 2, 4), q(2, 1, 4) }, 2)
		eq(f:GetAlpha(), 0, look .. " otra misión: fundido") near(f.ring.now, 0.25, look .. " con su avance ya puesto")
		f.scripts.OnUpdate(f, 0.1) near(f:GetAlpha(), 0.5, look) f.scripts.OnUpdate(f, 0.3) eq(f:GetAlpha(), 1, look)
	end
	local D = draw("MINIMAL", nil, { q(1, 0, 4) }, { focus = 1 })
	D.paint({ q(1, 2, 4) }, 1) near(D.v.focus.ring.now, 0.5, "animaciones apagadas: directo")
end)

---------------------------------------------------------------------------
-- Objetos de misión
---------------------------------------------------------------------------
local function it(id, extra) local t = { link = "item:" .. id, id = id, icon = id, charges = 0 } for k, v in pairs(extra or {}) do t[k] = v end return { item = t } end
local function with(id, item, extra) local quest = q(id, 0, 5, item) for k, v in pairs(extra or {}) do quest[k] = v end return quest end

test("misiones: qué objetos salen", function()
	local list = { with(1, it(11)), with(2, it(12), { zone = false }), with(3, it(13)), with(4, it(11)), with(5, it(15)), with(6, it(16)) }
	local function ids(quests, focus) local t = {} for _, x in ipairs(QC.Items(quests, focus)) do t[#t + 1] = x.item.id end return table.concat(t, ",") end
	eq(ids(list, 3), "13,11,15", "la destacada, luego tu zona; sin repetir y tres como mucho")
	eq(ids(list, 2), "12,11,13", "la destacada aunque sea de otra zona")
	eq(ids({ q(1, 0, 5), with(2, it(12), { zone = false }) }, 1), "", "las de otras zonas no")
	eq(ids({ with(1, it(11), { state = "failed" }), with(2, it(12), { state = "ready" }), with(3, it(13, { whenDone = true }), { state = "ready" }) }, 2), "13",
		"ni fallidas ni terminadas, salvo que el juego lo pida")
end)
local function shown(S) local t = {} for _, b in ipairs(S.QL.items or {}) do if b:IsShown() then t[#t + 1] = b.itemID end end return table.concat(t, ",") end
test("misiones: los botones no cuelgan de la lista y usan el objeto", function()
	for _, look in ipairs({ "MINIMAL", "ALEGRE" }) do
		local S = screen(OWN, look) S.start({ with(1, it(11, { charges = 3 })), with(2, it(12)) })
		eq(shown(S), "11,12", look)
		local b, c = S.QL.items[1], S.QL.items[2]
		eq(b.name, "Enso_QuestItem1") eq(b.tpl, "SecureActionButtonTemplate")
		eq(b.parent, S.env.UIParent, "el padre") eq(b.points[1][2], S.env.UIParent, "y el ancla")
		eq(b.attrs.type1, "item") eq(b.attrs.item1, "item:11") eq(b.attrs.useOnKeyDown, false)
		eq(b.w, 39) eq(b.points[1][5] - c.points[1][5], 43, "uno debajo de otro")
		eq(b.points[1][4] + 39 < 1880 - (look == "MINIMAL" and 100 or 299), true, look .. " al lado del texto, hacia el centro")
		eq(b.points[1][5] <= 800, true) eq(b.count.text, 3, "cargas")
		S.list = { q(1, 0, 5) } S.fire("QUEST_LOG_UPDATE") S.tick(0.1) eq(shown(S), "", "sin objeto, se va")
	end
end)
test("misiones: con la lista a la izquierda de la pantalla, los botones van a su derecha", function()
	local S = screen({ who = "ENSO", align = "LEFT" }) S.start({})
	S.QL.view.anchorRect = function() local h = S.QL.view:GetHeight() return 20, 800 - h, 370, h end
	S.list = { with(1, it(11)) } S.fire("QUEST_LOG_UPDATE") S.tick(0.1)
	local x = S.QL.items[1].points[1][4]
	eq(x > 100 and x < 400, true, "x " .. x)
end)
test("misiones: en combate los botones no se tocan; al salir se ponen al día", function()
	local S = screen(OWN) S.start({ with(1, it(11, { charges = 3 })), with(2, it(12)) })
	local b, touched = S.QL.items[1], {}
	for _, x in ipairs(S.QL.items) do
		for _, k in ipairs({ "SetAttribute", "SetPoint", "ClearAllPoints", "Show", "Hide", "SetShown", "SetSize", "SetScale", "SetAlpha", "EnableMouse", "SetParent" }) do
			local real = x[k]
			x[k] = function(...) if S.combat then touched[#touched + 1] = k end return real(...) end
		end
	end
	S.combat = true S.fire("PLAYER_REGEN_DISABLED") S.tick(0.1)
	S.list = { with(1, it(11, { charges = 2 })), with(3, it(13)) } S.fire("QUEST_LOG_UPDATE") S.tick(0.1)
	S.click(3) S.tick(0.1) S.click(S.QL.view.head) S.QL:SetHidden("arena", true) S.QL:SetHidden("arena", false) S.click(S.QL.view.head)
	eq(table.concat(touched, " "), "", "nada protegido") eq(shown(S), "11,12", "los de antes")
	eq(b.count.text, 2, "las cargas sí")
	S.cdStart, S.cdDur = 90, 30 S.fire("BAG_UPDATE_COOLDOWN") eq(b.cd.cooldown[2], 30, "y la recarga")
	S.combat = false S.fire("PLAYER_REGEN_ENABLED") S.tick(0.1)
	eq(shown(S), "13,11", "al salir, la fijada primero") eq(b.attrs.item1, "item:13")
end)
test("misiones: entrar al juego en combate crea los botones al salir", function()
	local S = screen(OWN) S.combat = true S.start({ with(1, it(11)) })
	eq(S.QL.items, nil, "todavía no")
	S.combat = false S.fire("PLAYER_REGEN_ENABLED") S.tick(0.1) eq(shown(S), "11")
end)
test("misiones: sin botones si la lista está plegada, escondida o es de muestra", function()
	local S = screen(OWN) S.start({ with(1, it(11)) })
	S.click(S.QL.view.head) eq(shown(S), "", "plegada") S.click(S.QL.view.head) eq(shown(S), "11")
	S.QL:SetHidden("petbattle", true) eq(shown(S), "", "escondida") S.QL:SetHidden("petbattle", false)
	S.HUI.tests.objetivos() S.tick(0.1) eq(shown(S), "", "muestra")
	S = screen({ who = "ENSO", combat = "NONE" }) S.start({ with(1, it(11)) })
	S.combat = true S.fire("PLAYER_REGEN_DISABLED") S.tick(0.1)
	eq(S.QL.view:IsShown(), false) eq(shown(S), "11", "«nada» en combate deja los objetos")
end)
test("misiones ZEN: los botones no tapan texto, sea cual sea la destacada", function()
	local long = "The Really Long Quest Name That Never Ends"
	local D = draw("MINIMAL", nil, { q(1, 0, 5), q(2, 0, 5, { title = long }) }, { focus = 1 })
	local short = D.v:Reach({ q(1, 0, 5) }, 10)
	eq(D.v:Reach({ q(1, 0, 5) }, 125) > short, true, "cuenta las filas que quedan a su altura")
	eq(D.v:Reach({ q(1, 0, 5), q(2, 0, 5, { title = long }) }, 10) > short, true, "y la que podría pasar a destacada")
	eq(D.v:Reach({ q(2, 0, 5, { title = long:rep(3) }) }, 10) <= 370, true, "sin pasar del ancho")
	D = draw("ALEGRE", nil, { q(1, 0, 5) }, { focus = 1 }) eq(D.v:Reach({}, 10), 300, "POP: fuera del panel")
end)

---------------------------------------------------------------------------
-- El círculo de la destacada, y encendido de serie
---------------------------------------------------------------------------
test("misiones: un reflejo recorre el círculo de la destacada", function()
	for _, look in ipairs({ "MINIMAL", "ALEGRE" }) do
		local D = draw(look, nil, { q(1, 1, 4), q(2, 0, 4) }, { focus = 1, anim = true })
		local r = D.v.focus.ring
		eq(r.spin.playing, true, look) eq(r.sweep:IsShown(), true, look)
		eq(r.spin.looping, "REPEAT") eq(r.turn.duration, 6) eq(r.turn.degrees, -360, "en el sentido del reloj")
		eq(#r.sweep.masks, 1, look .. " solo se ve sobre el trazo")
		D.paint({ q(1, 2, 4), q(2, 0, 4) }, 1) eq(r.spin.plays, 1, look .. " repintar no lo reinicia")
		D.paint({ q(1, 4, 4, { state = "failed" }) }, 1) eq(r.sweep:IsShown(), false, look .. " fallida: quieto") eq(r.spin.playing, false)
		D = draw(look, { spin = false }, { q(1, 1, 4) }, { focus = 1, anim = true }) eq(D.v.focus.ring.sweep:IsShown(), false, look .. " apagado")
		D = draw(look, nil, { q(1, 1, 4) }, { focus = 1 }) eq(D.v.focus.ring.sweep:IsShown(), false, look .. " sin animaciones")
	end
end)
test("misiones: apagar las animaciones llega al círculo al momento", function()
	local S = screen(OWN) S.anim = true S.start({ q(1, 0, 5) })
	eq(S.QL.view.focus.ring.sweep:IsShown(), true)
	S.anim = false S.animChanged() S.tick(0.1)
	eq(S.QL.view.focus.ring.sweep:IsShown(), false)
end)
test("misiones al publicar: Enso en ZEN y POP, los congelados siguen igual", function()
	eq(QC.Get({}, "MINIMAL", "who"), "ENSO", "ZEN")
	eq(QC.Get({}, "ALEGRE", "who"), "ENSO", "POP")
	eq(QC.Get({}, "TACTICAL", "who"), "SKIN", "TÁCTICO")
	eq(QC.Get({}, "ESTELAR", "who"), "SKIN", "ESTELAR")
	eq(QC.Get({ own = { who = "BLIZZARD" } }, "MINIMAL", "who"), "BLIZZARD", "se respeta lo elegido")
	local db = { own = { who = "BLIZZARD" } }
	QC.Set(db, "MINIMAL", "who", "ENSO") eq(db.own, nil, "volver a lo de serie no deja restos")
	QC.Set(db, "ESTELAR", "who", "ENSO") eq(QC.Get(db, "ESTELAR", "who"), "ENSO", "en un congelado se puede elegir")
end)

---------------------------------------------------------------------------
-- Página HUB > OBJECTIVES, con los controles de verdad de Config.lua
---------------------------------------------------------------------------
local function options(own, look, setup)
	local S = screen(own, look)
	local env, HUI = S.env, S.HUI
	setmetatable(HUI.colors, { __index = function() return { 0.5, 0.5, 0.5, 1 } end })
	for _, fnt in ipairs(FONTS) do fnt.name = fnt.key end
	HUI.BAR_TEXTURES, HUI.FRAME_COLOR_KEYS = {}, {}
	env.StaticPopupDialogs, env.GameTooltip_Hide = {}, function() end
	for _, k in ipairs({ "IsMouseButtonDown", "IsShiftKeyDown", "IsControlKeyDown", "IsAltKeyDown", "IsModifierKeyDown" }) do env[k] = function() return false end end
	function HUI:ShowLabel(t) return t end
	function HUI:CreateBackground(f, c) local t = f:CreateTexture() t.vc = c return t end
	function HUI:CreateBorder(f) f.huiBorder = { f:CreateTexture() } end
	function HUI:SetLocked(v) S.locked = v end
	for _, n in ipairs({ "FitText", "Sound", "SetFont", "OnRestyle" }) do HUI[n] = function() end end
	S.load("Modules/Config.lua") S.load("Modules/QuestOptions.lua")
	if setup then setup(S) end
	S.start({ q(1, 0, 5), q(2, 0, 5) })
	local CF, host = HUI.modules.Config, stub.frame("Frame")
	local page = stub.CreateFrame("Frame", nil, host)
	page.cardHost, page.sections, page.words = host, {}, {}
	page.scroll, page.scrollChild = stub.frame("ScrollFrame"), host
	CF.pages, CF.section, CF.frame = { OBJECTIVES = page }, "OBJECTIVES", stub.frame("Frame")
	CF:BuildObjectives(page)
	CF:SelectTab(page, 1)
	CF:RefreshObjectives()
	S.CF, S.page = CF, page
	return S, S.ns.QuestOptions, CF
end
test("página de misiones: cada opción tiene su control, y su texto está traducido", function()
	local _, OPT = options(nil)
	local locale = assert(io.open(stub.root .. "Locale.lua")):read("*a")
	local rows, seen = OPT.Rows(), {}
	eq(#rows, #QC.SCHEMA)
	for _, r in ipairs(rows) do
		local o = r.option
		eq(seen[o.key], nil, "repetida " .. o.key) seen[o.key] = true
		eq(type(r.control.Refresh), "function", o.key)
		eq(locale:find('["' .. o.label .. '"]', 1, true) ~= nil, true, "traducción de " .. o.label)
		for _, v in ipairs(o.values or {}) do eq(OPT.ValueName(o.key, v) ~= nil, true, "nombre de " .. o.key .. "=" .. v) end
	end
	for _, o in ipairs(QC.SCHEMA) do eq(seen[o.key], true, "falta " .. o.key) end
end)
test("página de misiones: cambiar una opción se ve en la muestra y en la lista", function()
	local S, OPT = options(nil)
	OPT.Set("width", 320)
	eq(OPT.view:GetWidth(), 320, "muestra") S.tick(0.1) eq(S.QL.view:GetWidth(), 320, "lista")
	eq(S.CF.pending, nil, "sin recargar")
	OPT.Set("level", false) eq(OPT.view.focus.level:IsShown(), false)
	eq(OPT.view.on, nil, "la muestra no recibe el ratón")
end)
test("página de misiones: quién las muestra pide recargar y no cambia nada antes", function()
	local S, OPT = options(nil)
	OPT.Set("who", "BLIZZARD") S.tick(0.1)
	eq(S.CF.pending, true) eq(S.QL.view:IsShown(), true, "sigue hasta recargar")
	eq(OPT.status.text, "Recarga para aplicar el cambio.") eq(OPT.reload:IsShown(), true)
	eq(OPT.cover:IsShown(), true, "las opciones de la lista no cuentan")
	OPT.Set("who", "ENSO") eq(OPT.reload:IsShown(), false, "como estaba") eq(OPT.cover:IsShown(), false)
end)
test("página de misiones: lista larga, mover y restablecer", function()
	local S, OPT = options({ width = 320 })
	OPT.Long() S.tick(0.1) eq(S.QL.view.focus.quest.id, -1, "muestra de 18") eq(S.QL.model.total, 19, "y la que tiene tiempo")
	S.page.scripts.OnHide(S.page) S.tick(0.1) eq(S.QL.view.focus.quest.id, 1, "al cerrar, las tuyas")
	OPT.Long() S.fire("PLAYER_REGEN_DISABLED") S.tick(0.1) eq(S.QL.sample, nil, "en combate se quita")
	S.fire("PLAYER_REGEN_ENABLED")
	OPT.Move() eq(S.locked, false) eq(S.CF.frame:IsShown(), false)
	S.HUI.db.objectives.font, S.HUI.db.objectives.bg = 1.2, 0.5
	OPT.Reset() S.tick(0.1)
	eq(S.HUI.db.objectives.own, nil) eq(S.HUI.db.objectives.font, 1.2, "la piel de Blizzard no se toca") eq(S.HUI.db.objectives.bg, 0.5)
	eq(S.QL.view:GetWidth(), 370) eq(S.CF.pending, nil, "restablecer no pide recargar si no cambia quién")
end)
test("página de misiones: con otro addon activo lo dice y las opciones van apagadas", function()
	local S, OPT = options(nil, nil, function(S) S.loaded["!KalielsTracker"] = true end)
	eq(OPT.status.text:find("Kaliel's Tracker", 1, true) ~= nil, true, OPT.status.text)
	eq(OPT.cover:IsShown(), true) eq(S.QL.view, nil)
	OPT.Long() eq(S.QL.sample, nil, "no hay lista que alargar")
end)
test("página de misiones: los ajustes de las demás secciones siguen en su pestaña", function()
	local S, _, CF = options(nil)
	eq(#CF.obCtrls > 5, true) CF:SelectTab(S.page, 2) CF:RefreshObjectives()
end)

stub.strictFont = nil
