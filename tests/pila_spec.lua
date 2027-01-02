local T = ...
local stub, test, eq = T.stub, T.test, T.eq

---------------------------------------------------------------------------
-- PILA: reglas (PilaCore); el dibujo y los mandos, en arcade_spec
---------------------------------------------------------------------------
local function core()
	local ns = {}
	stub.load("Modules/ArcadePool.lua", ns)
	stub.load("Modules/PilaCore.lua", ns)
	return ns.PilaCore
end
local function rnd(seed)
	return function() seed = (seed * 1103515245 + 12345) % 2147483648 return seed / 2147483648 end
end
local function run(G, w, seconds) for _ = 1, math.floor(seconds * 60 + 0.5) do G.Step(w, 1 / 60) end end

-- partida con el pozo dicho (las últimas filas) y la carga dada
local function pit(rows, shape, tnt)
	local G = core()
	local w = G.New(rnd(5))
	for i, row in ipairs(rows or {}) do
		for x = 1, 9 do local c = row:sub(x, x) w.board[G.NY - #rows + i][x] = c ~= "." and c or nil end
	end
	if shape then w.piece = G.Piece(shape > 0 and shape or nil, tnt) w.x, w.y = 4, 1 end
	return G, w
end
local function row(w, y)
	local s = ""
	for x = 1, 9 do s = s .. (w.board[y][x] or ".") end
	return s
end

test("pila: cargas de 3 a 6 bloques, distintas y en un pozo propio", function()
	local G = core()
	eq(G.NX .. "x" .. G.NY, "9x16", "pozo")
	local sizes = {}
	for _, s in ipairs(G.SHAPES) do sizes[#s] = true if #s < 3 or #s > 6 then error("tamaño " .. #s) end end
	for n = 3, 6 do if not sizes[n] then error("ninguna de " .. n) end end
end)

test("pila: a los lados, con repetición al mantener y sin salirse", function()
	local G, w = pit(nil, 2)
	G.Side(w, -1)
	eq(w.x, 3, "al pulsar")
	run(G, w, 0.1)
	eq(w.x, 3, "aún no repite")
	run(G, w, 0.3)
	eq(w.x, 1, "hasta la pared")
	G.Side(w, 0) G.Side(w, 1) G.Side(w, 0)
	run(G, w, 0.3)
	eq(w.x, 2, "al soltar se para")
end)

test("pila: gira, y contra la pared se aparta", function()
	local G, w = pit(nil, 2)
	G.Rotate(w)
	local cols = {}
	for _, c in ipairs(w.piece) do cols[c[1]] = true end
	eq(next(cols, next(cols)), nil, "de pie")
	w.x = 9 - w.piece[1][1]
	G.Rotate(w)
	for _, c in ipairs(w.piece) do if w.x + c[1] > 9 or w.x + c[1] < 1 then error("se sale") end end
	local a, b = w.piece[1][2], w.piece[2][2]
	eq(a, b, "tumbada")
end)

test("pila: cae sola, baja más deprisa con la tecla y se ve dónde caerá", function()
	local G, w = pit(nil, 3)
	eq(G.Floor(w), 15, "fondo")
	run(G, w, 1)
	eq(w.y, 2, "una fila por 0,65 s")
	w.soft = true
	run(G, w, 0.21)
	if w.y < 6 then error("no baja: " .. w.y) end
	if w.score < 4 then error("sin puntos por bajar") end
end)

test("pila: medio segundo para acomodarla, que se renueva al moverla", function()
	local G, w = pit(nil, 3)
	w.y = 15
	local p = w.piece
	run(G, w, 0.4)
	eq(w.piece, p, "aún se puede mover")
	G.Side(w, 1) G.Side(w, 0)
	run(G, w, 0.4)
	eq(w.piece, p, "se renueva")
	run(G, w, 0.2)
	if w.piece == p then error("no se fija") end
	eq(row(w, 16), "....ww...", "en su sitio")
	-- pero no para siempre
	G, w = pit(nil, 3)
	w.y, p = 15, w.piece
	for i = 1, 60 do G.Side(w, i % 2 == 0 and 1 or -1) G.Side(w, 0) run(G, w, 0.2) if w.piece ~= p then break end end
	if w.piece == p then error("se queda para siempre") end
end)

test("pila: soltar la fija y da 2 puntos por fila", function()
	local G, w = pit(nil, 3)
	G.Drop(w)
	eq(w.score, 28, "14 filas") eq(row(w, 16), "...ww....", "abajo")
	if not w.piece then error("no sale otra") end
	eq(w.next[3] ~= nil, true, "siempre tres a la vista")
end)

test("pila: dos filas a la vez, puntos, racha y los de encima bajan", function()
	local G, w = pit({ "s........", "rrr..rrrr", "rrr..rrrr" }, 3)
	w.score = 0
	G.Drop(w)
	eq(w.piece, nil, "espera a que se vayan") eq(w.full[16], true, "llena")
	eq(w.score, 28 + 250, "doble") eq(w.ev.rows, 2, "suena")
	run(G, w, 0.4)
	eq(row(w, 16), "s........", "baja") eq(w.rows, 2, "cuenta")
	eq(w.streak, 1, "racha")
	G.Drop(w)
	run(G, w, 0.5)
	eq(w.streak, 0, "se corta")
end)

test("pila: el cartucho vacía un 3×3 y enciende la dinamita que toque", function()
	local G, w = pit({ "rrrrrrrr.", "rrrr.rrrr", "rrrrrtrr.", "rrrrrrrr." }, 0)
	w.x, w.y = 5, 14
	G.Drop(w)
	run(G, w, 0.5)
	eq(row(w, 13), "rrr...rr.", "arriba")
	eq(row(w, 14), "rrr....rr", "la otra dinamita alcanza una más")
	eq(row(w, 16), "rrrr...r.", "y una fila más abajo")
end)

test("pila: la dinamita de una carga estalla al completar su fila", function()
	local G, w = pit({ "rr.......", "rrr..rrrr" }, 3, 4)
	G.Drop(w)
	eq(row(w, 16), "rrrwtrrrr", "espera en su sitio")
	eq(w.blasts, 1, "estalla")
	run(G, w, 0.5)
	eq(row(w, 16), "rr.......", "se lleva lo de arriba")
	-- sin completar la fila no pasa nada
	G, w = pit(nil, 3, 4)
	G.Drop(w)
	eq(w.blasts, 0, "tranquila")
end)

test("pila: guardar una carga, una vez por turno y derecha", function()
	local G, w = pit(nil, 4)
	G.Rotate(w)
	local nxt = w.next[1]
	G.Hold(w)
	eq(w.kept.m, "v", "guardada") eq(w.piece, nxt, "sale la siguiente")
	eq(w.kept[1][1] .. w.kept[1][2], "10", "derecha")
	G.Hold(w)
	eq(w.piece, nxt, "solo una vez")
	G.Drop(w) run(G, w, 0.5)
	G.Hold(w)
	eq(w.piece.m, "v", "vuelve")
end)

test("pila: cada 10 filas sale una vagoneta, sube el nivel y va más deprisa", function()
	local G, w = pit({ "rrr..rrrr", "rrr..rrrr" }, 3)
	w.rows, w.score = 9, 0
	local pace = G.Pace(w)
	G.Drop(w) run(G, w, 0.4)
	eq(w.carts, 1, "vagoneta") eq(w.level, 2, "nivel") eq(w.score, 28 + 250 + 500, "premio") eq(w.ev.cart, true, "suena")
	if G.Pace(w) >= pace then error("no acelera") end
	eq(w.leave > 0, true, "se ve salir")
end)

test("pila: si no cabe otra carga, se acaba", function()
	local G, w = pit(nil, 3)
	for y = 2, 16 do for x = 1, 8 do w.board[y][x] = "s" end end
	w.y = 0
	run(G, w, 1)
	eq(w.over, true, "fin")
	G.Side(w, 1) G.Rotate(w) G.Drop(w) G.Hold(w)
	run(G, w, 1)
end)

test("pila: al aterrizar suma vagonetas y filas", function()
	local G, w = pit()
	w.score, w.carts, w.rows = 1000, 2, 23
	local r = G.Land(w)
	eq(r.total, 1000 + 2000 + 460, "total") eq(w.score, r.total, "se suma")
	local y = w.y
	run(G, w, 2)
	eq(w.y, y, "quieta")
end)

test("pila: la portada no necesita partida", function()
	local G = core()
	local w = G.New()
	run(G, w, 2)
	eq(w.piece, nil, "sin carga") eq(w.over, false, "sin fin") eq(w.score, 0, "sin puntos")
end)

-- Un jugador sencillo: prueba cada giro y columna y elige la que deja menos huecos
local function play(seed, drops)
	local G = core()
	local w = G.New(rnd(seed))
	local function cost(p, px, py)
		local b = {}
		for y = 1, 16 do b[y] = {} for x = 1, 9 do b[y][x] = w.board[y][x] end end
		for _, c in ipairs(p) do if py + c[2] >= 1 then b[py + c[2]][px + c[1]] = "x" end end
		local holes, tall, rough, last, full = 0, 0, 0, nil, 0
		for x = 1, 9 do
			local top = 0
			for y = 1, 16 do
				if b[y][x] then if top == 0 then top = 17 - y end elseif top > 0 then holes = holes + 1 end
			end
			tall = tall + top
			if last then rough = rough + math.abs(top - last) end
			last = top
		end
		for y = 1, 16 do local n = 0 for x = 1, 9 do if b[y][x] then n = n + 1 end end if n == 9 then full = full + 1 end end
		return holes * 7 + tall * 0.5 + rough * 0.4 - full * 6
	end
	for n = 1, drops do
		while not w.piece do G.Step(w, 1 / 60) end
		if w.over then return w, n end
		local best, bx, bp
		for _ = 1, 4 do
			for x = -1, 9 do
				if G.Fits(w, w.piece, x, w.y) then
					local y = w.y
					while G.Fits(w, w.piece, x, y + 1) do y = y + 1 end
					local c = cost(w.piece, x, y)
					if not best or c < best then best, bx, bp = c, x, w.piece end
				end
			end
			G.Rotate(w)
		end
		w.piece, w.x = bp, bx
		G.Drop(w)
		G.Step(w, 1 / 60)
	end
	return w, drops
end

test("pila: se puede jugar: con cabeza se aguanta y se llenan vagonetas", function()
	local lived, rows = 0, 0
	for seed = 1, 6 do
		local w, n = play(seed * 77, 150)
		lived, rows = lived + n, rows + w.rows
	end
	if lived / 6 < 110 or rows / 6 < 40 then error("demasiado difícil: " .. lived / 6 .. " cargas, " .. rows / 6 .. " filas") end
end)
