-- Enso · PILA: reglas del juego, sin nada de WoW (se prueban en tests/pila_spec.lua)
--
-- Una mina de 9×16. Caen cargas de 3 a 6 bloques; las filas llenas se van a la
-- vagoneta. Un bloque de dinamita estalla al completar su fila, y un cartucho
-- suelto, al caer. (1, 1) es la casilla de arriba a la izquierda.

local _, ns = ...
local G = {}
ns.PilaCore = G
local P = ns.ArcadePool

local floor, max, min = math.floor, math.max, math.min

G.NX, G.NY = 9, 16
G.CELL, G.X, G.Y = 14, 10, 40   -- tamaño de bloque y dónde empieza el pozo
G.CART = 10                     -- filas que llenan una vagoneta
G.MAX = { parts = 64, pops = 5 }
G.CLEAR, G.SINK, G.LEAVE, G.CARD = 0.36, 0.12, 1.5, 2.2 -- filas que se van; las de encima que bajan; vagoneta que sale; rótulo
local MAX_DT = 0.05
local REST, MOVES = 0.5, 12     -- margen antes de fijarse, y cuántas veces se renueva
local DELAY, AGAIN = 0.17, 0.045 -- repetición al mantener a un lado
local SOFT = 0.04
local ROWS = { 100, 250, 500 } -- ninguna carga llena más de tres

-- Cargas: m = de qué están hechas, often = cuánto salen
G.SHAPES = {
	{ m = "r", size = 2, often = 4, { 0, 0 }, { 0, 1 }, { 1, 1 } },
	{ m = "s", size = 3, often = 4, { 0, 1 }, { 1, 1 }, { 2, 1 } },
	{ m = "w", size = 2, often = 3, { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } },
	{ m = "v", size = 3, often = 3, { 1, 0 }, { 0, 1 }, { 1, 1 }, { 2, 1 } },
	{ m = "e", size = 3, often = 2, { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 }, { 2, 1 } },
	{ m = "b", size = 3, often = 2, { 1, 0 }, { 2, 0 }, { 0, 1 }, { 1, 1 }, { 2, 1 } },
	{ m = "g", size = 3, often = 2, { 0, 0 }, { 1, 0 }, { 2, 0 }, { 0, 1 }, { 1, 1 }, { 2, 1 } },
}
local TOTAL = 0
for _, s in ipairs(G.SHAPES) do TOTAL = TOTAL + s.often end
local STICK = 16   -- uno de cada tantos es un cartucho suelto
local LOADED = 9   -- y una de cada tantas cargas lleva un bloque de dinamita

local function At(x, y) return y * 100 + x end
function G.Pixel(x, y) return G.X + (x - 0.5) * G.CELL, G.Y + (y - 0.5) * G.CELL end

---------------------------------------------------------------------------
-- Cargas
---------------------------------------------------------------------------
-- Cada casilla es { x, y, material }
function G.Piece(shape, tnt)
	local s = G.SHAPES[shape]
	if not s then return { m = "t", size = 1, { 0, 0, "t" } } end
	local p = { m = s.m, size = s.size }
	for i, c in ipairs(s) do p[i] = { c[1], c[2], i == tnt and "t" or s.m } end
	return p
end

local function Deal(w)
	local rnd = w.rnd
	if floor(rnd() * STICK) == 0 then return G.Piece() end
	local shape
	for _ = 1, 3 do -- menos repeticiones
		local r = rnd() * TOTAL
		for i, s in ipairs(G.SHAPES) do
			r = r - s.often
			if r < 0 then shape = i break end
		end
		if shape ~= w.last then break end
	end
	w.last = shape
	return G.Piece(shape, floor(rnd() * LOADED) == 0 and 1 + floor(rnd() * #G.SHAPES[shape]) or nil)
end

function G.Fits(w, p, px, py)
	for _, c in ipairs(p) do
		local x, y = px + c[1], py + c[2]
		if x < 1 or x > G.NX or y > G.NY then return false end
		if y >= 1 and w.board[y][x] then return false end
	end
	return true
end

-- Fila en la que se posaría
function G.Floor(w)
	local p, y = w.piece, w.y
	while G.Fits(w, p, w.x, y + 1) do y = y + 1 end
	return y
end

local function Spawn(w, p)
	local top = 9
	for _, c in ipairs(p) do top = min(top, c[2]) end
	w.piece, w.x, w.y = p, floor((G.NX - p.size) / 2) + 1, 1 - top
	w.fall, w.rest, w.moves = 0, 0, 0
	if not G.Fits(w, p, w.x, w.y) then w.over = true end
end

local function Next(w)
	w.swapped = false
	Spawn(w, table.remove(w.next, 1))
	w.next[3] = Deal(w)
end

---------------------------------------------------------------------------
-- Partida. Sin rnd es la portada: una mina a medias, sin carga
---------------------------------------------------------------------------
local DEMO = { "s........", "sw.....bb", "wwe...ssb", "gee...sbb", "ggrvtwwbs", ".rrvvwwss" }

function G.New(rnd)
	local w = { t = 0, rnd = rnd, board = {}, score = 0, rows = 0, level = 1, carts = 0, streak = 0, over = false,
		clear = 0, sink = 0, sunk = {}, leave = 0, shake = 0, joy = 0, card = G.CARD, side = 0, sideT = 0, high = G.NY + 1,
		full = {}, gone = {}, ev = {} }
	for name, size in pairs(G.MAX) do w[name] = P.New(size) end
	for y = 1, G.NY do
		w.board[y] = {}
		local row = not rnd and DEMO[y - G.NY + #DEMO] or ""
		for x = 1, #row do w.board[y][x] = row:sub(x, x) ~= "." and row:sub(x, x) or nil end
	end
	if rnd then
		w.next = {}
		for i = 1, 3 do w.next[i] = Deal(w) end
		Next(w)
	end
	return w
end

-- Segundos por fila
function G.Pace(w) return max(0.07, 0.65 * 0.86 ^ (w.level - 1)) end

---------------------------------------------------------------------------
-- Mandos
---------------------------------------------------------------------------
-- ¿hay una carga que mover?
local function Ready(w) return w.piece and w.clear == 0 and not w.over and not w.landed end

-- Moverla posada renueva el margen, con un tope
local function Renew(w)
	if w.rest > 0 and w.moves < MOVES then w.rest, w.moves = 0, w.moves + 1 end
end

local function Shift(w, dx)
	if not G.Fits(w, w.piece, w.x + dx, w.y) then return false end
	w.x = w.x + dx
	Renew(w)
	return true
end

-- Al pulsar (dir -1 o 1) y al soltar (0)
function G.Side(w, dir)
	w.side, w.sideT = dir, DELAY
	if dir ~= 0 and Ready(w) and Shift(w, dir) then w.ev.move = true end
end

local KICKS = { { 0, 0 }, { -1, 0 }, { 1, 0 }, { 0, -1 }, { -2, 0 }, { 2, 0 } }
function G.Rotate(w)
	local p = w.piece
	if not Ready(w) or p.m == "w" or p.size == 1 then return end
	local r = { m = p.m, size = p.size }
	for i, c in ipairs(p) do r[i] = { p.size - 1 - c[2], c[1], c[3] } end
	for _, k in ipairs(KICKS) do
		if G.Fits(w, r, w.x + k[1], w.y + k[2]) then
			w.piece, w.x, w.y, w.ev.turn = r, w.x + k[1], w.y + k[2], true
			Renew(w)
			return
		end
	end
end

-- Guarda la carga para luego (una vez por carga)
function G.Hold(w)
	if not Ready(w) or w.swapped then return end
	local now, kept = w.piece, w.kept
	-- se guarda derecha
	for i, s in ipairs(G.SHAPES) do
		if s.m == now.m then
			local tnt
			for j, c in ipairs(now) do if c[3] == "t" then tnt = j end end
			now = G.Piece(i, tnt)
			break
		end
	end
	w.kept, w.ev.hold = now, true
	if kept then Spawn(w, kept) else Next(w) end
	w.swapped = true
end

---------------------------------------------------------------------------
-- Fijar, dinamita y filas
---------------------------------------------------------------------------
-- Vacía un 3×3, y si dentro hay más dinamita, también la suya
local function Blast(w, x, y)
	w.ev.blast, w.shake = true, 0.35
	w.blasts = w.blasts + 1
	local px, py = G.Pixel(x, y)
	P.Part(w.parts, "boom", px, py, 0, 0, 0.5)
	for cy = max(1, y - 1), min(G.NY, y + 1) do
		for cx = max(1, x - 1), min(G.NX, x + 1) do
			local m, at = w.board[cy][cx], At(cx, cy)
			if m and not w.gone[at] then
				w.gone[at] = true
				w.hits = w.hits + 1
				if m == "t" then Blast(w, cx, cy) end
			end
		end
	end
end

local function Lock(w)
	local p, board = w.piece, w.board
	for _, c in ipairs(p) do
		if w.y + c[2] < 1 then w.over = true return end
		board[w.y + c[2]][w.x + c[1]] = c[3]
	end
	w.ev.land = true
	w.blasts, w.hits = 0, 0
	for k in pairs(w.gone) do w.gone[k] = nil end
	for k in pairs(w.full) do w.full[k] = nil end
	if p.size == 1 then
		w.gone[At(w.x, w.y)] = true
		Blast(w, w.x, w.y)
	end
	local n, mid = 0, 0
	for y = 1, G.NY do
		local all = true
		for x = 1, G.NX do if not board[y][x] or w.gone[At(x, y)] then all = false break end end
		if all then n, mid, w.full[y] = n + 1, mid + y, true end
	end
	for y = 1, G.NY do
		for x = 1, w.full[y] and G.NX or 0 do
			if board[y][x] == "t" and not w.gone[At(x, y)] then w.gone[At(x, y)] = true Blast(w, x, y) end
		end
	end
	w.piece = nil
	if n == 0 and w.blasts == 0 then
		w.streak = 0
		Next(w)
		return
	end
	w.streak = w.streak + 1
	local pts = ((ROWS[n] or 0) + 15 * w.hits + 50 * (w.streak - 1)) * w.level
	w.score = w.score + pts
	w.clear, w.joy, w.cleared = G.CLEAR, 1.3, n
	local _, py = G.Pixel(1, n > 0 and floor(mid / n + 0.5) or w.y)
	local pop = P.Part(w.pops, n, G.X + G.NX * G.CELL / 2, max(G.Y + 24, py - 8), 0, -18, 1.1)
	if pop then pop.text, pop.streak = "+" .. pts, w.streak end
	if n > 0 then w.ev.rows = n end
end

-- Los bloques que se van saltan en pedazos
local function Debris(w, x, y, m)
	local px, py = G.Pixel(x, y)
	for _ = 1, 2 do
		P.Part(w.parts, "bit_" .. (m == "t" and "r" or m), px, py, (w.rnd() - 0.5) * 120, -40 - w.rnd() * 70, 0.5 + w.rnd() * 0.4, 320)
	end
end

local function Settle(w)
	local board = w.board
	for y = 1, G.NY do
		for x = 1, G.NX do
			if board[y][x] and (w.full[y] or w.gone[At(x, y)]) then
				Debris(w, x, y, board[y][x])
				board[y][x] = nil
			end
		end
	end
	-- cuántas filas baja cada una, para verlo caer
	local n = 0
	for y = G.NY, 1, -1 do
		if w.full[y] then n = n + 1 else w.sunk[y + n] = n end
	end
	for y = 1, n do w.sunk[y] = 0 end
	w.sink = n > 0 and G.SINK or 0
	for y = 1, G.NY do
		if w.full[y] then table.insert(board, 1, table.remove(board, y)) end
	end
	w.rows = w.rows + w.cleared
	while w.rows >= (w.carts + 1) * G.CART do
		w.carts, w.level = w.carts + 1, w.level + 1
		w.score = w.score + 500 * (w.level - 1)
		w.leave, w.card, w.joy, w.ev.cart = G.LEAVE, G.CARD, 2, true
	end
	Next(w)
end

---------------------------------------------------------------------------
-- El tiempo
---------------------------------------------------------------------------
local TIMERS = { "sink", "leave", "shake", "joy", "card" }
function G.Step(w, dt)
	dt = min(dt, MAX_DT)
	w.t = w.t + dt
	for _, k in ipairs(TIMERS) do w[k] = max(0, w[k] - dt) end
	P.Age(w.parts, dt)
	P.Age(w.pops, dt)
	if not w.rnd or w.over or w.landed then return end
	if w.clear > 0 then
		w.clear = max(0, w.clear - dt)
		if w.clear == 0 then Settle(w) end
	end
	w.high = G.NY + 1
	for y = G.NY, 1, -1 do if next(w.board[y]) then w.high = y end end
	if not Ready(w) then return end

	if w.side ~= 0 then
		w.sideT = w.sideT - dt
		while w.sideT <= 0 do
			w.sideT = w.sideT + AGAIN
			if not Shift(w, w.side) then w.sideT = 0.001 break end -- pegada: en cuanto quepa
		end
	end
	if G.Fits(w, w.piece, w.x, w.y + 1) then
		w.rest = 0
		w.fall = w.fall + dt
		local pace = w.soft and min(SOFT, G.Pace(w)) or G.Pace(w)
		while w.fall >= pace and G.Fits(w, w.piece, w.x, w.y + 1) do
			w.fall, w.y = w.fall - pace, w.y + 1
			if w.soft then w.score = w.score + 1 end
		end
	else
		w.fall, w.rest = 0, w.rest + dt
		if w.rest >= REST then Lock(w) end
	end
end

-- La suelta hasta el fondo y la fija
function G.Drop(w)
	if not Ready(w) then return end
	local y = G.Floor(w)
	w.score = w.score + 2 * (y - w.y)
	for _, c in ipairs(w.piece) do
		local px, py = G.Pixel(w.x + c[1], y + c[2])
		P.Part(w.parts, "dust", px, py + 6, (w.rnd() - 0.5) * 30, -8, 0.3)
	end
	w.y, w.shake = y, max(w.shake, 0.08)
	Lock(w)
end

-- Aterrizaje: cuenta los premios
function G.Land(w)
	local r = { score = w.score, carts = w.carts, cartPts = w.carts * 1000, rows = w.rows, rowPts = w.rows * 20 }
	r.total = r.score + r.cartPts + r.rowPts
	w.score, w.landed = r.total, true
	return r
end
