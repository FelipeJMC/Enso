-- Enso · Seguimiento de misiones: lógica pura (2026-12-27). Sin marcos.
--
--   QuestCore   este archivo: opciones, avance, destacada y grupos
--   QuestData   lee el registro de misiones del juego
--   QuestDraw   dibuja la lista en ZEN y POP
--   QuestList   la pone en pantalla y la mantiene al día
--
-- Una misión (Quest) viaja entre ellos así:
--   { id, title, level, zone = de tu zona, state = "active"|"ready"|"failed",
--     objs = { { text, have, need, done }, ... }, pct = 0-100, ends = hora en que
--     acaba, place = dónde se entrega, auto = se entrega a distancia,
--     item = { link, id, icon, charges, whenDone = también se usa terminada }, kind = "kill"|"loot"|"talk"|"other",
--     extra = sale sin que la sigas, task = evento de zona o misión del mundo (world; watched = la sigues),
--     scenario = etapa de un evento o una mazmorra, stage = «Etapa 2 de 4 · Nombre» }
-- Un objetivo puede llevar pct (0-100) en vez de cuenta.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L

local QC = {}
ns.QuestCore = QC

---------------------------------------------------------------------------
-- Opciones. En db.objectives.own se guarda solo lo que el usuario cambió
---------------------------------------------------------------------------
-- who: ENSO = lista propia · SKIN = la de Blizzard con nuestra piel ·
--      BLIZZARD = la de Blizzard sin tocar
QC.SCHEMA = {
	{ key = "who", label = L["QUIÉN MUESTRA LAS MISIONES"], kind = "choice", values = { "ENSO", "SKIN", "BLIZZARD" } },
	{ key = "scale", label = L["ESCALA"], kind = "num", min = 0.6, max = 1.6, step = 0.05 },
	{ key = "width", label = L["ANCHO"], kind = "num", min = 200, max = 420, step = 10 },
	{ key = "maxh", label = L["ALTO MÁXIMO"], kind = "num", min = 200, max = 900, step = 20 },
	{ key = "face", label = L["LETRA"], kind = "font" },
	{ key = "titleSize", label = L["LETRA DE TÍTULOS"], kind = "num", min = 0.7, max = 1.6, step = 0.05 },
	{ key = "objSize", label = L["LETRA DE OBJETIVOS"], kind = "num", min = 0.7, max = 1.6, step = 0.05 },
	{ key = "gap", label = L["ESPACIO ENTRE FILAS"], kind = "num", min = 0, max = 12, step = 1 },
	{ key = "focus", label = L["MISIÓN DESTACADA"], kind = "choice", values = { "LAST", "PIN", "NONE" } },
	{ key = "level", label = L["NIVEL"], kind = "bool" },
	{ key = "place", label = L["DÓNDE SE ENTREGA"], kind = "bool" },
	{ key = "counter", label = L["CUENTA EN LA CABECERA"], kind = "bool" },
	{ key = "spin", label = L["CÍRCULO ANIMADO"], kind = "bool" },
	{ key = "ready", label = L["LISTAS PARA ENTREGAR"], kind = "choice", values = { "BOTTOM", "TOP", "HIDE" } },
	{ key = "combat", label = L["EN COMBATE"], kind = "choice", values = { "ALL", "ZONE", "NONE" } },
	{ key = "align", label = L["ALINEADA A LA"], kind = "choice", values = { "RIGHT", "LEFT" } },
	{ key = "back", label = L["FONDO"], kind = "num", min = 0, max = 1, step = 0.05 },
}
local OPT = {}
for _, o in ipairs(QC.SCHEMA) do OPT[o.key] = o end

-- La lista propia, de serie solo en ZEN y POP; los estilos congelados siguen con
-- la de Blizzard y nuestra piel (aquí cuenta el estilo de verdad, no QC.Look)
local WHO = { MINIMAL = "ENSO", ALEGRE = "ENSO" }
local COMMON = { scale = 1, maxh = 540, face = "STYLE", titleSize = 1, objSize = 1, gap = 0,
	focus = "LAST", level = true, place = true, counter = true, spin = true, ready = "BOTTOM", combat = "ZONE" }
local BY_LOOK = {
	MINIMAL = { width = 370, align = "RIGHT", back = 0 },
	ALEGRE = { width = 300, align = "LEFT", back = 0.8 },
}

function QC.Look(look) return look == "ALEGRE" and "ALEGRE" or "MINIMAL" end
function QC.Default(look, key)
	if key == "who" then return WHO[look] or "SKIN" end
	local v = BY_LOOK[QC.Look(look)][key]
	if v == nil then v = COMMON[key] end
	return v
end

-- El valor si sirve para esa opción (al límite si se pasa), o nil
function QC.Valid(o, v)
	if o.kind == "bool" then
		if type(v) == "boolean" then return v end
	elseif o.kind == "num" then
		if type(v) == "number" and v == v then return math.max(o.min, math.min(o.max, v)) end
	elseif o.kind == "choice" then
		for _, x in ipairs(o.values) do if x == v then return v end end
	elseif o.kind == "font" then
		if v == "STYLE" then return v end
		for _, f in ipairs(HUI.FONTS or {}) do if f.key == v then return v end end
	end
end

function QC.Get(db, look, key)
	local o = OPT[key]
	if not o then return nil end
	local own = type(db) == "table" and type(db.own) == "table" and db.own
	local v
	if own and own[key] ~= nil then v = QC.Valid(o, own[key]) end
	if v == nil then v = QC.Default(look, key) end
	return v
end
function QC.Set(db, look, key, value)
	local o = OPT[key]
	if not o then return end
	if type(db.own) ~= "table" then db.own = {} end
	if value ~= nil then value = QC.Valid(o, value) end
	if value == QC.Default(look, key) then value = nil end
	db.own[key] = value
	if next(db.own) == nil then db.own = nil end
end
function QC.Reset(db) db.own = nil end

-- Otro addon de misiones activo: su nombre, o nil
local OTHERS = {
	{ "!KalielsTracker", "Kaliel's Tracker" }, { "EllesmereUIQuestTracker", "EllesmereUI Quest Tracker" },
	{ "Questie", "Questie" }, { "SorhaQuestLog", "Sorha Quest Log" },
}
function QC.OtherTracker(isLoaded)
	for _, o in ipairs(OTHERS) do if isLoaded(o[1]) then return o[2] end end
end

---------------------------------------------------------------------------
-- Avance: fracción de toda la misión y su cuenta. Con un objetivo, la suya;
-- con varios, cuántos llevas terminados.
---------------------------------------------------------------------------
local function ObjFrac(o)
	if o.done then return 1 end
	if o.pct then return math.max(0, math.min(1, o.pct / 100)) end
	if o.need and o.need > 0 then return math.max(0, math.min(1, (o.have or 0) / o.need)) end
	return 0
end
QC.ObjFrac = ObjFrac
function QC.Progress(quest)
	if quest.pct then return math.max(0, math.min(1, quest.pct / 100)) end
	local objs = quest.objs or {}
	local n = #objs
	if n == 0 then return quest.state == "ready" and 1 or 0 end
	if n == 1 then
		local o = objs[1]
		if o.need and o.need > 0 then return ObjFrac(o), o.have or 0, o.need end
		return ObjFrac(o), o.done and 1 or 0, 1
	end
	local sum, fin = 0, 0
	for _, o in ipairs(objs) do
		sum = sum + ObjFrac(o)
		if o.done then fin = fin + 1 end
	end
	return sum / n, fin, n
end

---------------------------------------------------------------------------
-- La destacada: la última que avanzó, o la que fijaste. El avance se saca de
-- comparar dos lecturas: ningún aviso del juego sirve él solo para todo.
-- saved = { last, pin } se guarda por personaje.
---------------------------------------------------------------------------
QC.HOLD = 8 -- segundos que una recién completada sigue arriba
QC.SOON = 600 -- con menos tiempo que esto, se destaca sola
QC.SCENARIO = -1000000 -- id de la etapa en curso (no es una misión)
local MAX_ORDER = 25

function QC.NewFocus(saved)
	saved = saved or {}
	return { saved = saved, order = { saved.last }, doneAt = {}, prev = {} }
end

local function Snapshot(quest)
	local s = { n = #(quest.objs or {}), have = 0, need = 0, fin = 0, pct = quest.pct, state = quest.state }
	for _, o in ipairs(quest.objs or {}) do
		s.have = s.have + (o.have or 0)
		s.need = s.need + (o.need or 0)
		if o.done then s.fin = s.fin + 1 end
	end
	return s
end
local function Moved(a, b)
	if a.pct and b.pct and b.pct > a.pct then return true end
	-- otros objetivos: el registro acaba de cargar, o es otra fase de la misión
	if a.n == 0 or a.n ~= b.n or a.need ~= b.need then return false end
	return b.have > a.have or b.fin > a.fin or (b.state == "ready" and a.state == "active")
end

function QC.Advance(F, quests, now)
	local cur = {}
	for _, quest in ipairs(quests) do
		local id, s = quest.id, Snapshot(quest)
		if quest.scenario then s.n = 0 end -- una etapa manda siempre: ni avanza ni se recuerda
		cur[id] = s
		local p = F.prev[id]
		if s.state ~= "ready" then F.doneAt[id] = nil
		elseif p and p.state ~= "ready" then F.doneAt[id] = now end
		if p and Moved(p, s) then
			for i = #F.order, 1, -1 do if F.order[i] == id then table.remove(F.order, i) end end
			table.insert(F.order, 1, id)
			F.order[MAX_ORDER + 1] = nil
			F.saved.last = id
		end
	end
	for id in pairs(F.doneAt) do if not cur[id] then F.doneAt[id] = nil end end
	F.prev = cur
end

function QC.TogglePin(F, id)
	if F.saved.pin == id then F.saved.pin = nil else F.saved.pin = id end
end

function QC.Focus(F, quests, mode, now)
	local byId, loaded, soon = {}, false, nil
	for _, quest in ipairs(quests) do
		byId[quest.id] = quest
		loaded = loaded or not quest.extra
		local mine = not quest.task or quest.zone -- una del mundo que está lejos no
		if mine and quest.ends and quest.state ~= "failed" and quest.ends - now < QC.SOON and not (soon and soon.ends <= quest.ends) then soon = quest end
	end
	-- (sin ninguna misión seguida, el registro puede estar aún sin cargar)
	if F.saved.pin and loaded and not byId[F.saved.pin] then F.saved.pin = nil end
	if mode == "NONE" then return nil end
	if byId[QC.SCENARIO] then return QC.SCENARIO end
	if F.saved.pin and byId[F.saved.pin] then return F.saved.pin end
	if mode == "PIN" then return nil end
	if soon then return soon.id end
	for _, id in ipairs(F.order) do
		local quest, t = byId[id], F.doneAt[id]
		if quest and (quest.state == "active" or (quest.state == "ready" and t and now < t + QC.HOLD)) then return id end
	end
	local any
	for _, quest in ipairs(quests) do
		if quest.state == "active" then
			if quest.zone then return quest.id end
			any = any or quest.id
		end
	end
	return any
end

-- Segundos hasta que caduque la próxima recién completada, o nil
function QC.HoldLeft(F, now)
	local left
	for _, t in pairs(F.doneAt) do
		local d = t + QC.HOLD - now
		if d > 0 and (not left or d < left) then left = d end
	end
	return left
end

---------------------------------------------------------------------------
-- Grupos, en el orden en que se ven y sin los vacíos. opts = { ready, combat,
-- inCombat }. Dentro de cada uno se respeta el orden del juego, menos en «now»
-- (lo que pasa ahora): la etapa, las que tienen tiempo y los eventos de donde estás.
---------------------------------------------------------------------------
function QC.Groups(quests, focusID, opts)
	local hide = opts.inCombat and opts.combat or "ALL"
	if hide == "NONE" then return {} end
	local G = { focus = {}, now = {}, zone = {}, away = {}, ready = {} }
	local at = {}
	local late = { zone = {}, away = {}, ready = {} } -- fallidas; listas de otras zonas
	for _, quest in ipairs(quests) do
		if quest.id == focusID then
			table.insert(G.focus, quest)
		elseif quest.state ~= "failed" and (quest.scenario or quest.task and quest.zone or quest.ends and not quest.task) then
			table.insert(G.now, quest)
			at[quest] = #G.now
		elseif quest.state == "ready" then
			table.insert(quest.zone and G.ready or late.ready, quest)
		else
			local key = quest.zone and "zone" or "away"
			table.insert((quest.state == "failed" and late or G)[key], quest)
		end
	end
	for key, list in pairs(late) do
		for _, quest in ipairs(list) do table.insert(G[key], quest) end
	end
	local function Rank(quest) return quest.scenario and 0 or quest.ends or math.huge end
	table.sort(G.now, function(a, b)
		local ra, rb = Rank(a), Rank(b)
		if ra ~= rb then return ra < rb end
		return at[a] < at[b]
	end)
	local order = opts.ready == "TOP" and { "focus", "now", "ready", "zone", "away" } or { "focus", "now", "zone", "away", "ready" }
	local out = {}
	for _, key in ipairs(order) do
		local skip = (key == "ready" and opts.ready == "HIDE") or (hide == "ZONE" and (key == "ready" or key == "away"))
		if not skip and #G[key] > 0 then out[#out + 1] = { key = key, list = G[key] } end
	end
	return out
end

---------------------------------------------------------------------------
-- Misiones cuyo objeto sale en un botón: la destacada y luego las de tu zona.
-- Todas las de la zona y no solo la destacada: en combate los botones no se
-- pueden cambiar, y así el de la siguiente ya está puesto.
---------------------------------------------------------------------------
QC.MAX_ITEMS = 3
function QC.Items(quests, focusID)
	local out, seen = {}, {}
	local function Add(quest)
		local item = quest.item
		if not item or seen[item.id] or #out >= QC.MAX_ITEMS then return end
		if quest.state == "failed" or (quest.state == "ready" and not item.whenDone) then return end
		seen[item.id] = true
		out[#out + 1] = quest
	end
	for _, quest in ipairs(quests) do if quest.id == focusID then Add(quest) end end
	for _, quest in ipairs(quests) do if quest.zone then Add(quest) end end
	return out
end
