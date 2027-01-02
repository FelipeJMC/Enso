local T = ...
local stub, test, eq = T.stub, T.test, T.eq

---------------------------------------------------------------------------
-- SERPIENTE: reglas (SerpienteCore); el dibujo y los mandos, en arcade_spec
---------------------------------------------------------------------------
local function core()
	local ns = {}
	stub.load("Modules/ArcadePool.lua", ns)
	stub.load("Modules/SerpienteCore.lua", ns)
	return ns.SerpienteCore
end
local function rnd(seed)
	return function() seed = (seed * 1103515245 + 12345) % 2147483648 return seed / 2147483648 end
end
local function run(G, w, seconds) for _ = 1, math.floor(seconds * 60 + 0.5) do G.Step(w, 1 / 60) end end

-- sala vacía con la serpiente dentro, mirando a la derecha; la cabeza en x, y
local function lab(x, y, len)
	local G = core()
	local w = G.New(rnd(7))
	w.map, w.items.n, w.special = {}, 0, 1e9
	w.eaten, w.score = 0, 0
	G.Item(w, "apple", 1, 1) G.Item(w, "apple", 2, 1) -- llenas: no salen más
	for i = #w.body, 1, -1 do w.body[i] = nil end
	for i = 1, len or 5 do w.body[i] = { x - i + 1, y } end
	w.dir, w.moved, w.gone, w.arrived, w.f = G.RIGHT, G.RIGHT, nil, true, 1
	return G, w
end
local function head(w) return w.body[1][1] .. "," .. w.body[1][2] end
-- avanza hasta que la cabeza cambia de casilla n veces
local function tiles(G, w, n)
	for _ = 1, n do
		local was = w.body[1]
		for _ = 1, 200 do G.Step(w, 1 / 60) if w.body[1] ~= was then break end end
	end
end

test("serpiente: salas bien hechas, con la reja despejada y sin callejones", function()
	local G = core()
	for n, rows in ipairs(G.MAPS) do
		eq(#rows, G.NY, "filas de la sala " .. n)
		local function open(x, y) return x >= 1 and x <= G.NX and y >= 1 and y <= G.NY and rows[y]:sub(x, x) == "." end
		for y, row in ipairs(rows) do
			eq(#row, G.NX, ("sala %d, fila %d"):format(n, y))
			for x = 1, G.NX do
				if open(x, y) then
					local ways = (open(x - 1, y) and 1 or 0) + (open(x + 1, y) and 1 or 0) + (open(x, y - 1) and 1 or 0) + (open(x, y + 1) and 1 or 0)
					if ways < 2 then error(("sala %d: callejón en %d,%d"):format(n, x, y)) end
				end
				if row:sub(x, x) == "P" then eq(row:sub(x, x + 2) .. rows[y + 1]:sub(x, x + 2), "P~~~~~", "estanque de 3×2") end
			end
		end
		for _, y in ipairs({ 1, 2, 3, 12, 13, 14 }) do if not open(G.DOOR, y) then error("sala " .. n .. ": puerta tapada") end end
	end
end)

test("serpiente: entra por abajo y luego gira con las teclas", function()
	local G = core()
	local w = G.New(rnd(1))
	eq(head(w), "7,15", "empieza fuera")
	G.Turn(w, G.LEFT)
	tiles(G, w, 1)
	eq(head(w), "7,14", "primero entra") eq(w.hearts, 3, "sin chocar")
	tiles(G, w, 1)
	eq(head(w), "6,14", "y gira")
end)

test("serpiente: dos giros en cola y nunca media vuelta", function()
	local G, w = lab(6, 7)
	G.Turn(w, G.LEFT)
	eq(#w.queue, 0, "media vuelta no")
	G.Turn(w, G.UP) G.Turn(w, G.DOWN) G.Turn(w, G.LEFT) G.Turn(w, G.DOWN)
	eq(#w.queue, 2, "dos como mucho")
	tiles(G, w, 2)
	eq(head(w), "5,6", "arriba y a la izquierda")
end)

test("serpiente: se desliza, y va igual con pocos o muchos fotogramas", function()
	local G, a = lab(3, 7)
	local _, b = lab(3, 7)
	for _ = 1, 30 do G.Step(a, 1 / 30) end
	for _ = 1, 144 do G.Step(b, 1 / 144) end
	if math.abs(a.body[1][1] + a.f - b.body[1][1] - b.f) > 0.3 then error("depende de los fotogramas") end
	local _, c = lab(3, 7)
	G.Step(c, 5)
	eq(head(c), "4,7", "tras un tirón no salta")
end)

test("serpiente: comer da puntos, crece y sube la racha hasta ×4", function()
	local G, w = lab(3, 7)
	for i = 1, 5 do G.Item(w, "apple", 3 + i, 7) end
	tiles(G, w, 6)
	eq(w.score, 10 + 20 + 30 + 40 + 40, "racha") eq(w.eaten, 5, "cuenta") eq(#w.body, 10, "una casilla por fruta")
	run(G, w, 0.5)
	w.comboT = 0.01
	G.Step(w, 1 / 60)
	eq(w.combo, 1, "sin comer se pierde")
end)

test("serpiente: un choque quita un corazón y acorta la cola, pero sigue", function()
	local G, w = lab(13, 7, 9)
	run(G, w, 0.1)
	eq(w.hearts, 3, "margen para girar en el último momento")
	run(G, w, 0.1)
	eq(w.hearts, 2, "corazón") eq(#w.body, 6, "tres casillas menos") eq(w.ev.crash, true, "avisa")
	eq(head(w), "13,7", "quieta")
	run(G, w, 1)
	eq(w.hearts, 2, "no choca otra vez") if head(w) == "13,7" then error("no sale sola") end
end)

test("serpiente: girar durante el margen evita el choque", function()
	local G, w = lab(13, 7)
	run(G, w, 0.06)
	G.Turn(w, G.DOWN)
	run(G, w, 0.06)
	eq(head(w), "13,8", "gira") eq(w.hearts, 3, "a salvo")
	-- pegada al muro, pulsar a un lado y corregir al otro también vale
	G, w = lab(13, 1)
	G.Turn(w, G.UP)
	G.Step(w, 1 / 60)
	G.Turn(w, G.DOWN)
	G.Step(w, 1 / 60)
	eq(head(w), "13,2", "corrige")
end)

test("serpiente: tras un choque atraviesa su cuerpo un momento", function()
	local G, w = lab(6, 6, 5)
	-- en espiral: la cabeza topa con su cuerpo
	w.body = { { 6, 6 }, { 6, 7 }, { 7, 7 }, { 7, 6 }, { 7, 5 }, { 6, 5 }, { 5, 5 }, { 5, 6 }, { 5, 7 }, { 5, 8 }, { 5, 9 } }
	w.dir, w.moved = G.UP, G.UP
	eq(G.Blocked(w, 6, 5), "body", "cerrada")
	run(G, w, 0.3)
	eq(w.hearts, 2, "choca")
	run(G, w, 1.2)
	eq(w.hearts, 2, "y sale")
end)

test("serpiente: la cola deja sitio en el mismo paso, salvo al crecer", function()
	local G, w = lab(6, 6)
	w.body = { { 6, 6 }, { 6, 7 }, { 7, 7 }, { 7, 6 } }
	eq(G.Blocked(w, 7, 6), nil, "la cola se aparta")
	w.grow = 1
	eq(G.Blocked(w, 7, 6), "body", "al crecer no")
end)

test("serpiente: tres choques y se acaba", function()
	local G, w = lab(13, 7)
	w.hearts = 1
	run(G, w, 0.5)
	eq(w.over, true, "fin") eq(w.hearts, 0, "sin corazones")
	local x = head(w)
	run(G, w, 2)
	eq(head(w), x, "quieta")
end)

test("serpiente: las vasijas solo se rompen con el pimiento", function()
	local G, w = lab(5, 7)
	w.map[707] = "j"
	run(G, w, 1)
	eq(w.hearts, 2, "sin pimiento, choca")
	G, w = lab(5, 7)
	w.map[707] = "j"
	G.Item(w, "pepper", 6, 7)
	tiles(G, w, 3)
	eq(head(w), "8,7", "pasa") eq(w.map[707], nil, "rota") eq(w.hearts, 3, "sin daño") eq(w.ev.jar, true, "suena")
end)

test("serpiente: seta, corazón y lo que caduca", function()
	local G, w = lab(3, 7, 12)
	w.hearts = 1
	G.Item(w, "mushroom", 4, 7) G.Item(w, "heart", 5, 7) G.Item(w, "pear", 12, 12)
	tiles(G, w, 3)
	eq(#w.body, 8, "cuatro menos") eq(w.hearts, 2, "corazón") eq(w.eaten, 0, "no son fruta")
	w.items[3].age = 6.99
	run(G, w, 0.1)
	eq(w.items.n, 2, "la pera se va; las manzanas no")
end)

test("serpiente: con 8 frutas se abre la reja, sale por arriba y entra en otra sala", function()
	local G, w = lab(6, 1)
	eq(G.Blocked(w, 7, 0), "wall", "cerrada")
	w.eaten = 7
	G.Item(w, "apple", 7, 1)
	tiles(G, w, 1)
	G.Turn(w, G.UP)
	tiles(G, w, 1)
	eq(w.open, true, "abierta") eq(w.leaving, true, "sale")
	local pts = w.score
	run(G, w, 2)
	eq(w.room, 2, "sala 2") eq(w.score, pts + 250, "premio") eq(w.eaten, 0, "otras ocho") eq(w.hearts, 3, "sin daño")
	eq(#w.body, 6, "con el mismo largo")
	if G.Pace(w) >= G.Pace(G.New(rnd(1))) then error("no va más deprisa") end
end)

test("serpiente: al aterrizar suma salas y corazones, y se queda quieta", function()
	local G, w = lab(3, 7)
	w.score, w.room, w.hearts = 1000, 3, 2
	local r = G.Land(w)
	eq(r.roomPts, 1000, "salas") eq(r.hearts, 600, "corazones") eq(r.total, 2600, "total") eq(w.score, 2600, "se suma")
	run(G, w, 1)
	eq(head(w), "3,7", "quieta")
end)

test("serpiente: cinco minutos sola por todas las salas, sin salirse de los límites", function()
	local G = core()
	local w = G.New(rnd(3), true)
	local rooms, long, kinds = 1, 0, {}
	for _ = 1, 60 * 300 do
		G.Step(w, 1 / 60)
		rooms, long = math.max(rooms, w.room), math.max(long, #w.body)
		for i = 1, w.items.n do
			local it = w.items[i]
			kinds[it.kind] = true
			if w.map[it.cy * 100 + it.cx] then error("comida dentro de un obstáculo") end
		end
		if #w.body > G.MAX_LEN then error("demasiado larga") end
		for i = 2, #w.body do
			local a, b = w.body[i - 1], w.body[i]
			if math.abs(a[1] - b[1]) + math.abs(a[2] - b[2]) ~= 1 then error("cuerpo partido") end
		end
	end
	if rooms < 6 then error("solo llegó a la sala " .. rooms) end
	if not (kinds.apple and kinds.pear and kinds.pepper) then error("falta comida") end
	eq(w.hearts, 3, "en la portada no se pierde")
end)
