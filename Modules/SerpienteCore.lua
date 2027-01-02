-- Enso · SERPIENTE: reglas del juego, sin nada de WoW (se prueban en
-- tests/serpiente_spec.lua)
--
-- El templo es de 13×14 casillas, con (1, 1) arriba a la izquierda. La serpiente
-- es una lista de casillas, la cabeza primero. w.f va de 0 a 1 mientras la cabeza
-- cruza de body[2] a body[1]: el dibujo la desliza con eso.

local _, ns = ...
local G = {}
ns.SerpienteCore = G
local P = ns.ArcadePool

local floor, max, min, abs = math.floor, math.max, math.min, math.abs

G.NX, G.NY = 13, 14
G.CELL, G.X, G.Y = 16, 8, 40          -- tamaño de casilla y dónde empieza el tablero
G.DOOR = 7                            -- columna de la reja (arriba) y de la entrada (abajo)
G.HEARTS, G.FRUITS, G.MAX_LEN = 3, 8, 60
G.MAX = { items = 8, parts = 48, pops = 5 }
G.COMBO = 5.5                         -- segundos para no perder la racha
G.FIRE = 6                            -- lo que dura el pimiento
G.CARD, G.FADE = 2.2, 0.45
local MAX_DT = 0.05                   -- tras un tirón no intenta ponerse al día
local START, SHORT, CUT = 5, 4, 3     -- largo de salida, mínimo, y lo que quita un choque
local GRACE = 0.13                    -- margen para girar cuando ya estás pegado a algo
local BUMP, SAFE = 0.6, 2.2           -- quieta tras un choque; a salvo de su propio cuerpo
local TURBO, HOT = 1.9, 1.35          -- velocidad con Espacio y con pimiento

-- Lo que hay para comer: puntos y segundos que dura (sin life no se va)
local FOOD = {
	apple = { pts = 10, fruit = true }, pear = { pts = 50, fruit = true, life = 7 },
	pepper = { pts = 20, fruit = true, life = 8 }, mushroom = { pts = 20, life = 8 }, heart = { pts = 50, life = 8 },
}

-- Salas: # roca, C columna, c columna rota, j vasija, P y ~ estanque de 3×2
G.MAPS = {
	{ ".............",
		"..c.......c..",
		".............",
		"..#.......#..",
		".............",
		".............",
		"j...........j",
		".............",
		"...C.....C...",
		".............",
		".............",
		".#.........#.",
		".............",
		"j...........j" },
	{ ".............",
		".C...C.C...C.",
		".............",
		".............",
		".C..#...#..C.",
		".............",
		"j...c...c...j",
		".............",
		".C..#...#..C.",
		".............",
		".............",
		".C.........C.",
		".............",
		"............." },
	{ ".............",
		"..c.......c..",
		".............",
		".P~~.....P~~.",
		".~~~.....~~~.",
		".............",
		"....j...j....",
		".............",
		"..#.......#..",
		".............",
		"....C...C....",
		".............",
		".#.........#.",
		"............." },
	{ ".............",
		"..####.####..",
		".............",
		".............",
		".C.........C.",
		"...j.....j...",
		".....#.#.....",
		".............",
		".C.........C.",
		".............",
		"..####.####..",
		".............",
		".............",
		"............." },
	{ ".............",
		".C.C.....C.C.",
		".............",
		".............",
		".............",
		"..j.c...c.j..",
		".............",
		".P~~.....P~~.",
		".~~~.....~~~.",
		".............",
		".............",
		".C.........C.",
		".............",
		"............." },
}

local function At(x, y) return y * 100 + x end

-- Centro de una casilla, en píxeles de la pantalla
function G.Pixel(x, y) return G.X + (x - 0.5) * G.CELL, G.Y + (y - 0.5) * G.CELL end

---------------------------------------------------------------------------
-- Sala y partida
---------------------------------------------------------------------------
local function Pop(w, x, y, text, color)
	local p = P.Part(w.pops, color, x, y, 0, -16, 0.9)
	if p then p.text = text end
end

local function Burst(w, kind, n, x, y, v, len, g)
	local px, py = G.Pixel(x, y)
	P.Burst(w.parts, w.rnd, kind, n, px, py, v, len, g)
end

-- Entra por abajo, estirada en vertical desde fuera del tablero
local function Enter(w, len)
	local rows = G.MAPS[(w.room - 1) % #G.MAPS + 1]
	w.map, w.solid = {}, {}
	for y = 1, G.NY do
		for x = 1, G.NX do
			local c = rows[y]:sub(x, x)
			if c ~= "." then w.map[At(x, y)] = c w.solid[#w.solid + 1] = { x = x, y = y, kind = c } end
		end
	end
	for i = 1, max(len, #w.body) do w.body[i] = i <= len and { G.DOOR, G.NY + i } or nil end
	w.dir, w.moved, w.gone, w.grow = G.UP, G.UP, nil, 0
	w.queue[1], w.queue[2] = nil, nil
	w.f, w.edge, w.bump, w.safe, w.fire = 0, 0, 0, 0, 0
	w.eaten, w.open, w.leaving, w.arrived = 0, false, false, true
	w.items.n, w.special = 0, 6
	w.fade, w.card = G.FADE, G.CARD
end

G.UP, G.DOWN, G.LEFT, G.RIGHT = { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 }
local DIRS = { G.UP, G.RIGHT, G.DOWN, G.LEFT }

-- rnd: azar entre 0 y 1. demo: la de la portada, que se mueve sola y no pierde
function G.New(rnd, demo)
	local w = { t = 0, rnd = rnd, demo = demo, score = 0, hearts = G.HEARTS, room = 1, over = false,
		combo = 1, comboT = 0, shake = 0, body = {}, queue = {}, ev = {} }
	for name, size in pairs(G.MAX) do w[name] = P.New(size) end
	Enter(w, START)
	return w
end

-- Segundos por casilla: más deprisa con cada sala y cada fruta
function G.Pace(w)
	if w.leaving then return min(0.04, 1.2 / #w.body) end
	local s = max(0.085, 0.165 - 0.007 * (w.room - 1) - 0.002 * w.eaten)
	if w.fire > 0 then s = s / HOT end
	if w.turbo then s = s / TURBO end
	return s
end

---------------------------------------------------------------------------
-- Por dónde se puede pasar
---------------------------------------------------------------------------
-- → con qué choca en x, y: "wall", "solid", "jar" o "body"; nil si está libre
function G.Blocked(w, x, y)
	if y == 0 and x == G.DOOR and w.open then return nil end
	if x < 1 or x > G.NX or y < 1 or y > G.NY then
		return not (x == G.DOOR and y > G.NY and w.body[1][2] > G.NY) and "wall" or nil -- aún está entrando
	end
	local c = w.map[At(x, y)]
	if c then return c == "j" and "jar" or "solid" end
	if w.safe > 0 then return nil end
	-- la cola se mueve en este paso (salvo al crecer): no cuenta
	for i = 1, #w.body - (w.grow > 0 and 0 or 1) do
		local p = w.body[i]
		if p[1] == x and p[2] == y then return "body" end
	end
end

-- Hasta 2 giros en cola (giros rápidos); nunca media vuelta
function G.Turn(w, d)
	local q = w.queue
	local last = q[#q] or w.moved
	if d[1] == -last[1] and d[2] == -last[2] then return end
	if d == (q[#q] or w.dir) or #q >= 2 then return end
	q[#q + 1] = d
end

---------------------------------------------------------------------------
-- Comida
---------------------------------------------------------------------------
-- Casilla libre, lejos de la cabeza y que no quede tapada por una columna
local function Spot(w)
	local head = w.body[1]
	for try = 1, 80 do
		local x, y = 1 + floor(w.rnd() * G.NX), 1 + floor(w.rnd() * G.NY)
		local free = not w.map[At(x, y)] and w.map[At(x, y + 1)] ~= "C"
			and (abs(x - head[1]) + abs(y - head[2]) > 3 or try > 60)
		for i = 1, free and #w.body or 0 do
			if w.body[i][1] == x and w.body[i][2] == y then free = false break end
		end
		for i = 1, free and w.items.n or 0 do
			if w.items[i].cx == x and w.items[i].cy == y then free = false break end
		end
		if free then return x, y end
	end
end

function G.Item(w, kind, x, y)
	if not x then x, y = Spot(w) end
	if not x then return end
	local it = P.Add(w.items, G.Pixel(x, y))
	if it then it.kind, it.cx, it.cy, it.age, it.life = kind, x, y, 0, FOOD[kind].life end
	return it
end

local function Special(w)
	w.special = 6 + w.rnd() * 5
	local r = w.rnd()
	if w.hearts < G.HEARTS and w.rnd() < 0.35 then return G.Item(w, "heart") end
	G.Item(w, r < 0.3 and #w.body >= 12 and "mushroom" or r < 0.6 and "pepper" or "pear")
end

-- Quita n casillas de la cola, con un corte que se ve
local function Cut(w, n)
	local body = w.body
	for _ = 1, min(n, #body - SHORT) do
		local p = body[#body]
		Burst(w, "scale", 3, p[1], p[2], 50, 0.5, 120)
		body[#body] = nil
	end
	w.gone, w.grow = nil, 0
end

local function Eat(w, it)
	local food = FOOD[it.kind]
	if food.fruit then
		w.combo = w.comboT > 0 and min(4, w.combo + 1) or 1
		w.comboT = G.COMBO
		w.eaten, w.grow = w.eaten + 1, w.grow + 1
	end
	local pts = food.pts * w.combo
	w.score = w.score + pts
	Pop(w, it.x, it.y - 10, it.kind == "pepper" and "fire" or "+" .. pts, w.combo > 1 and "hot" or "gold")
	Burst(w, "spark", 3, it.cx, it.cy, 40, 0.3)
	w.ev[it.kind == "apple" and "eat" or it.kind == "pear" and "pear" or "up"] = true
	if it.kind == "pepper" then w.fire = G.FIRE
	elseif it.kind == "mushroom" then Cut(w, 4)
	elseif it.kind == "heart" then w.hearts = min(G.HEARTS, w.hearts + 1) end
	if w.eaten >= G.FRUITS and not w.open then
		w.open, w.ev.gate = true, true
		local x, y = G.Pixel(G.DOOR, 2)
		Pop(w, x, y, "open", "gold")
		for i = w.items.n, 1, -1 do
			if w.items[i] ~= it and w.items[i].kind == "apple" then P.Drop(w.items, i) end
		end
	end
end

-- La cabeza llega al centro de su casilla
local function Arrive(w)
	w.arrived = true
	local head = w.body[1]
	for i = w.items.n, 1, -1 do
		local it = w.items[i]
		if it.cx == head[1] and it.cy == head[2] then
			Eat(w, it)
			-- Eat puede retirar otras: se busca otra vez
			for j = 1, w.items.n do if w.items[j] == it then P.Drop(w.items, j) break end end
			return
		end
	end
end

---------------------------------------------------------------------------
-- Avanzar una casilla
---------------------------------------------------------------------------
local function Crash(w)
	w.ev.crash, w.shake = true, 0.35
	w.bump, w.safe, w.edge, w.combo, w.comboT = BUMP, SAFE, 0, 1, 0
	w.queue[1], w.queue[2] = nil, nil
	Burst(w, "star", 5, w.body[1][1], w.body[1][2], 45, 0.6)
	Cut(w, CUT)
	if w.demo then return end
	w.hearts = w.hearts - 1
	if w.hearts <= 0 then w.hearts, w.over = 0, true end
end

local function Free(w, d)
	local head = w.body[1]
	return not (d[1] == -w.moved[1] and d[2] == -w.moved[2]) and not G.Blocked(w, head[1] + d[1], head[2] + d[2])
end

-- → true si se movió; si no, espera pegada a lo que tiene delante
local function Tick(w)
	if not w.arrived then Arrive(w) end
	local head, body = w.body[1], w.body
	if w.leaving then w.dir = G.UP
	elseif w.demo then w.dir = G.Pilot(w) or w.dir
	elseif w.queue[1] and head[2] <= G.NY then w.dir = table.remove(w.queue, 1) end
	local x, y = head[1] + w.dir[1], head[2] + w.dir[2]
	local what = not w.leaving and G.Blocked(w, x, y)
	if what == "jar" and w.fire > 0 then
		w.map[At(x, y)], w.ev.jar, what = nil, true, nil
		w.score = w.score + 30 * w.combo
		Burst(w, "shard", 7, x, y, 70, 0.6, 200)
		local px, py = G.Pixel(x, y)
		Pop(w, px, py - 10, "+" .. 30 * w.combo, "gold")
	elseif what and w.safe > 0 then
		-- tras un choque sale sola por donde pueda
		for _, d in ipairs(DIRS) do
			if Free(w, d) then w.dir, what = d, nil break end
		end
		x, y = head[1] + w.dir[1], head[2] + w.dir[2]
	end
	if what then
		if w.edge >= GRACE then Crash(w) end
		return false
	end
	if y == 0 then w.leaving = true end
	local cell
	if w.grow > 0 and #body < G.MAX_LEN then
		w.grow, w.gone = w.grow - 1, nil
		cell = {}
	else
		cell, w.grow = w.gone or {}, 0
		w.gone = table.remove(body)
	end
	cell[1], cell[2] = x, y
	table.insert(body, 1, cell)
	w.moved, w.edge, w.arrived = w.dir, 0, false
	return true
end

local function NextRoom(w)
	local pts = 250 * w.room
	w.score, w.room, w.ev.room = w.score + pts, w.room + 1, true
	Enter(w, #w.body)
	Pop(w, 112, 150, "+" .. pts, "gold")
end

---------------------------------------------------------------------------
-- El tiempo
---------------------------------------------------------------------------
local TIMERS = { "shake", "safe", "fade", "card", "bump" }
function G.Step(w, dt)
	dt = min(dt, MAX_DT)
	w.t = w.t + dt
	for _, k in ipairs(TIMERS) do w[k] = max(0, w[k] - dt) end
	P.Age(w.parts, dt)
	P.Age(w.pops, dt)
	if w.over or w.landed then return end
	w.fire = max(0, w.fire - dt)
	w.comboT = max(0, w.comboT - dt)
	if w.comboT == 0 then w.combo = 1 end
	local head = w.body[1]
	for i = w.items.n, 1, -1 do
		local it = w.items[i]
		it.age = it.age + dt
		if it.life and it.age >= it.life and not (it.cx == head[1] and it.cy == head[2]) then P.Drop(w.items, i) end
	end
	-- con el pimiento va soltando chispas
	if w.fire > 0 then
		w.glow = (w.glow or 0) - dt
		if w.glow <= 0 then
			w.glow = 0.05
			local p = w.body[1 + floor(w.rnd() * #w.body)]
			if p[2] >= 1 and p[2] <= G.NY then Burst(w, "spark", 1, p[1], p[2], 30, 0.35, -60) end
		end
	end
	if not w.open and head[2] <= G.NY then
		local apples = 0
		for i = 1, w.items.n do if w.items[i].kind == "apple" then apples = apples + 1 end end
		if apples < min(2, G.FRUITS - w.eaten) then G.Item(w, "apple") end
		w.special = w.special - dt
		if w.special <= 0 then Special(w) end
	end
	if w.bump > 0 then return end
	w.f = w.f + dt / G.Pace(w)
	while w.f >= 1 do
		if Tick(w) then w.f = w.f - 1
		else
			w.f, w.edge = 1, w.edge + dt
			return
		end
	end
	if w.leaving and w.body[#w.body][2] <= 0 then NextRoom(w) end
end

-- Aterrizaje: cuenta los premios
function G.Land(w)
	local rooms = w.room - 1
	local r = { score = w.score, rooms = rooms, roomPts = rooms * 500, left = w.hearts, hearts = w.hearts * 300 }
	r.total = r.score + r.roomPts + r.hearts
	w.score, w.landed = r.total, true
	return r
end

---------------------------------------------------------------------------
-- Va sola a por la comida más cercana (portada y pruebas)
---------------------------------------------------------------------------
local from, line = {}, {}
function G.Pilot(w)
	local head = w.body[1]
	if head[2] > G.NY then return G.UP end
	for k in pairs(from) do from[k] = nil end
	local first, last = 1, 0
	for _, d in ipairs(DIRS) do
		if Free(w, d) then
			local at = At(head[1] + d[1], head[2] + d[2])
			from[at], last = d, last + 1
			line[last] = at
		end
	end
	local any = line[1] and last > 0 and from[line[1]]
	while first <= last do
		local at = line[first]
		first = first + 1
		local x, y = at % 100, floor(at / 100)
		if y == 0 then return from[at] end
		for i = 1, w.open and 0 or w.items.n do
			if w.items[i].cx == x and w.items[i].cy == y then return from[at] end
		end
		for _, d in ipairs(DIRS) do
			local nx, ny = x + d[1], y + d[2]
			local to = At(nx, ny)
			if not from[to] and not G.Blocked(w, nx, ny) then
				from[to], last = from[at], last + 1
				line[last] = to
			end
		end
		any = from[at] -- sin comida a la vista, hacia lo más lejano
	end
	return any or nil
end
