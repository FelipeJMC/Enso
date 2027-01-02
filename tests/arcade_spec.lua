local T = ...
local stub, test, eq = T.stub, T.test, T.eq

---------------------------------------------------------------------------
-- La ventana de los minijuegos, la pantalla común y el dibujo de Serpiente y Pila
---------------------------------------------------------------------------
local arcade = assert(loadfile(stub.root .. "tests/arcade_env.lua"))(stub)
local function near(got, want, what)
	if math.abs(got - want) > 0.01 then error(("%s: esperaba %s, llegó %s"):format(what, want, got), 2) end
end
local function shown(list) local n = 0 for _, t in ipairs(list) do if t.shown then n = n + 1 end end return n end

test("pantalla: el tamaño de serie no pasa del 70 % del alto", function()
	local _, _, ns = arcade()
	local Z = ns.ArcadeScreen.FitZoom
	eq(Z(768), 1, "768") eq(Z(1080), 2, "1080") eq(Z(1440), 3, "1440") eq(Z(2160), 5, "2160")
	eq(Z(300), 1, "nunca menos de 1") eq(Z(9000), 6, "nunca más de 6")
end)

test("arcade: los tres juegos usan la misma ventana y el mismo tamaño", function()
	local AR = arcade({ db = { game = "snake", scale = 1.5 } })
	local w, h = AR.frame.w, AR.frame.h
	if h <= w then error("no es vertical") end
	for _, key in ipairs({ "pila", "grifo", "snake" }) do
		local before = AR:Game()
		AR:Select(key)
		eq(AR.frame.w, w, key .. " ancho") eq(AR.frame.h, h, key .. " alto") eq(AR.sizeText.text, "×3", key .. " tamaño")
		eq(AR:Game().screen.shown, true, key .. " a la vista") eq(before.screen.shown, false, "el anterior, no")
	end
	AR:StepScale(-1)
	eq(AR.sizeText.text, "×2", "un paso menos") eq(AR.frame.scaleV, 1.25, "la ventana no cambia de escala")
	AR:Select("pila")
	eq(AR.sizeText.text, "×2", "vale para todos")
end)

test("arcade: abrir un juego por su nombre, en español o en inglés", function()
	local AR, env = arcade({ db = { game = "snake" } })
	local cmd = env.HUI.cmd
	AR.frame:Hide()
	for arg, want in pairs({ grifo = "grifo", griffin = "grifo", serpiente = "snake", snake = "snake", pila = "pila", stack = "pila" }) do
		AR.frame:Hide()
		cmd(arg)
		eq(AR.gameKey, want, arg) eq(AR.frame.shown, true, arg .. " abre")
		cmd(arg)
		eq(AR.frame.shown, true, arg .. " otra vez no cierra")
	end
	cmd("")
	eq(AR.frame.shown, false, "sin nombre abre y cierra")
end)


-- en vuelo por una ruta medida, con el juego dicho empezado
local function flying(game, t)
	local AR, env, ns, tick, press, release = arcade({ db = { game = game, auto = true, routes = { ["A > B"] = { t = t, n = 1 } } } })
	AR.frame:Hide() AR.frame.scripts.OnHide(AR.frame)
	AR.pendingRoute, AR.pendingAt = "A > B", env.now
	AR:FlightStart()
	AR.frame.scripts.OnShow(AR.frame)
	AR:Start()
	return AR, env, ns, tick, press, release
end

test("arcade: al aterrizar, Serpiente y Pila enseñan el resultado, guardan el récord y se cierran", function()
	for game, want in pairs({ snake = { "serpiente", 1000 + 2 * 500 + 3 * 300 }, pila = { "mina", 1000 + 1000 + 12 * 20 } }) do
		local AR, env, _, tick = flying(game, 200)
		local g = AR:Game()
		tick()
		AR:UpdateETA()
		eq(g.timeLabel.text, "LLEGADA EN", game .. " cuenta atrás")
		g.world.score, g.world.room, g.world.carts, g.world.rows = 1000, 3, 1, 12
		env.now = env.now + 100
		AR:FlightEnd()
		eq(AR.state, "landed", game .. " resultado") eq(env.HUI.db.arcade.best[want[1]], want[2], game .. " récord")
		for _ = 1, 30 do tick(0.1) end
		eq(g.lines[4].text, "TOTAL  " .. want[2], game .. " total")
		local t = env.C_Timer.list[#env.C_Timer.list]
		eq(t.delay, 6, "6 s")
		t.fn()
		eq(AR.frame.shown, false, "se cierra")
	end
end)

test("arcade: el récord de antes se guarda aparte y sale en la portada", function()
	local AR, env, _, tick = arcade({ db = { game = "pila", best = { pila = 4300, snake = 200 } } })
	tick()
	local g = AR:Game()
	eq(g.lines[5].text .. g.lines[6].text, "RÉCORD CLÁSICO 4300", "clásico") eq(g.bestText.text, "000000", "el nuevo, a cero")
	AR:Start() tick()
	g.world.score = 500
	tick()
	AR:GameOver()
	eq(env.HUI.db.arcade.best.mina, 500, "el nuevo") eq(env.HUI.db.arcade.best.pila, 4300, "el viejo no se toca")
	tick()
	eq(g.lines[2].text, "PUNTOS 500", "fin")
	AR:Select("grifo") tick()
	eq(AR:Game().lines[6].text, "", "Grifo no tiene")
end)

test("serpiente: teclas, carrera con Espacio y pausa", function()
	local AR, _, ns, tick, press, release = arcade({ db = { game = "snake" } })
	local g, G = AR:Game(), ns.SerpienteCore
	tick()
	eq(g.world.demo, true, "en la portada se mueve sola")
	press("SPACE")
	eq(AR.state, "play", "empieza") eq(g.world.demo, nil, "partida")
	tick()
	eq(g.world.turbo, false, "el Espacio de empezar no corre")
	release("SPACE") tick()
	press("SPACE") tick()
	eq(g.world.turbo, true, "mantener corre")
	release("SPACE") tick()
	eq(g.world.turbo, false, "al soltar, no")
	press("LEFT")
	eq(g.world.queue[1], G.LEFT, "gira") eq(AR.frame.propagate, false, "la tecla no pasa a WoW")
	press("M")
	eq(AR.frame.propagate, true, "las demás pasan")
	press("P")
	local f = g.world.f
	for _ = 1, 5 do tick() end
	eq(g.world.f, f, "en pausa no avanza")
end)

test("serpiente: el cuerpo se dibuja entero, sin huecos ni saltos", function()
	local AR, _, ns, tick = arcade({ db = { game = "snake" } })
	local g, G = AR:Game(), ns.SerpienteCore
	AR:Start()
	local w = g.world
	w.map, w.solid, w.special = {}, {}, 1e9
	local lastX, lastY
	for i = 1, 60 * 20 do
		if i % 9 == 0 then w.queue[1] = nil G.Turn(w, G.Pilot(w) or w.dir) end
		w.hearts = 3
		if w.open then w.open, w.eaten = false, 0 end
		tick()
		local n = #w.body
		if w.body[n][2] <= G.NY and w.fade == 0 then
			local seen = shown(g.body)
			if seen < n - 1 or seen > n then error(("se ven %d de %d casillas"):format(seen, n)) end
			local _, _, _, x, y = g.head:GetPoint(#g.head.points)
			x = x * g.zoom y = y * g.zoom
			if lastX and math.abs(x - lastX) + math.abs(y - lastY) > 3 * g.zoom then error("la cabeza da un salto") end
			lastX, lastY = x, y
		end
	end
	if #w.body < 8 then error("no ha comido: " .. #w.body) end
end)

test("pila: teclas: una vez por pulsación, y mantener a los lados o abajo", function()
	local AR, _, _, tick, press, release = arcade({ db = { game = "pila" } })
	local g = AR:Game()
	tick()
	press("SPACE") tick()
	local w = g.world
	eq(w.score, 0, "el Espacio de empezar no suelta la carga")
	release("SPACE") tick()
	local x = w.x
	press("A") press("A") press("A")
	eq(w.x, x - 1, "una casilla por pulsación")
	for _ = 1, 40 do tick() end
	if w.x > 1 then error("no repite al mantener") end
	press("D") release("A") tick()
	eq(w.side, 1, "cambia de lado") release("D") tick()
	eq(w.side, 0, "se para")
	press("DOWN") tick() eq(w.soft, true, "baja") release("DOWN") tick() eq(w.soft, false, "ya no")
	local p = w.piece
	press("C") press("C")
	eq(w.kept ~= nil and w.piece ~= p, true, "guarda")
	press("SPACE") press("SPACE")
	local n = 0
	for y = 1, 16 do for c = 1, 9 do if w.board[y][c] then n = n + 1 end end end
	if n > 6 then error("soltó dos cargas") end
end)

test("pila: dibuja el pozo, la carga, su sombra y las siguientes", function()
	local AR, _, ns, tick = arcade({ db = { game = "pila" } })
	local g, G = AR:Game(), ns.PilaCore
	AR:Start()
	local w = g.world
	w.piece, w.x, w.y = G.Piece(3), 4, 1
	w.next[1], w.next[2], w.next[3] = G.Piece(7), G.Piece(1), G.Piece()
	w.board[16][1] = "s"
	tick()
	eq(shown(g.cells), 1, "un bloque en el pozo") eq(shown(g.piece), 4, "carga") eq(shown(g.ghosts), 4, "sombra")
	eq(shown(g.next[1]) + shown(g.next[2]) + shown(g.next[3]), 6 + 3 + 1, "siguientes") eq(shown(g.kept), 0, "nada guardado")
	for x = 1, 9 do w.board[16][x] = x ~= 4 and x ~= 5 and "r" or nil w.board[15][x] = w.board[16][x] end
	G.Drop(w) tick()
	eq(shown(g.bars), 2, "dos filas que se van")
	for _ = 1, 60 do tick() end
	eq(shown(g.bars), 0, "ya no están") eq(w.rows, 2, "cuenta")
end)

test("arcade: al cambiar de juego o escribir se sueltan las teclas", function()
	local AR, env, _, tick, press = arcade({ db = { game = "pila" } })
	AR:Start()
	local w = AR:Game().world
	press("S") tick()
	env.typing = {}
	tick()
	eq(w.soft, false, "escribiendo no baja")
	env.typing = nil
	AR:Select("snake")
	eq(AR.state, "idle", "portada")
	AR:Select("pila") tick()
	eq(AR:Game().world.rnd, nil, "la partida vieja no vuelve")
end)

test("arcade: todos los sonidos y dibujos que se piden existen", function()
	for _, name in ipairs({ "Serpiente", "Pila", "Grifo" }) do
		local src = io.open(stub.root .. "Modules/" .. name .. ".lua"):read("*a")
		for s in src:gmatch('"(arcade_%a+)"') do assert(io.open(stub.root .. "Media/Sounds/" .. s .. ".ogg"), "falta " .. s) end
	end
	local _, _, ns = arcade()
	local A = ns.ArcadeArt
	for _, k in ipairs({ "apple", "pear", "pepper", "mushroom", "heart", "shard", "scale", "star" }) do if not A[k] then error("falta " .. k) end end
	for _, s in ipairs(ns.PilaCore.SHAPES) do if not (A["block_" .. s.m] and A["mini_" .. s.m] and A["bit_" .. s.m]) then error("falta " .. s.m) end end
	eq(#A.cart, 11, "vagonetas")
	for name, t in pairs(A) do
		if type(t) == "table" and type(t[1]) == "table" then
			for _, at in ipairs(t) do if at[1] + at[3] > A.sheetW or at[2] + at[4] > A.sheetH then error(name .. " se sale de la hoja") end end
		end
	end
end)

test("arcade: los rótulos entienden tildes, usan letras que existen y caben en la pantalla", function()
	local AR, _, ns, tick = arcade()
	local function check(s, wide)
		local n = 0
		for ch in s:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
			n = n + 1
			if ch ~= " " and not ns.GrifoArt.font[ch] then error(("falta la letra «%s» en «%s»"):format(ch, s)) end
		end
		if n > wide then error(("no cabe: «%s»"):format(s)) end
	end
	-- todos los textos de los juegos y su inglés
	local en = io.open(stub.root .. "Locale.lua"):read("*a")
	local n = 0
	for _, name in ipairs({ "ArcadeScreen", "Serpiente", "Pila", "Grifo" }) do
		local src = io.open(stub.root .. "Modules/" .. name .. ".lua"):read("*a")
		for key in src:gmatch('L%["(.-)"%]') do
			n = n + 1
			check(key, 36)
			local at = en:find('["' .. key .. '"] = "', 1, true)
			if not at then error("sin inglés: " .. key) end
			check(en:sub(at):match('^%[".-"%] = "(.-)"'), 36)
		end
	end
	if n < 30 then error("no encuentra los textos") end
	AR:Start() tick()
	local l = AR:Game().card
	l:Set("RÍO") eq(l.count, 3, "una letra por carácter, con tilde o sin ella")
end)

-- 2027-01-02: se apagó con un clic sin querer y los juegos dejaron de abrirse
test("arcade: AUTO dice si está encendido y avisa al cambiar", function()
	local AR, env = arcade({ db = { auto = true } })
	local said = {}
	env.HUI.Print = function(_, t) said[#said + 1] = t end
	AR:Refresh()
	eq(AR.auto.text:GetText(), "AUTO: SÍ", "encendido")
	AR.auto.scripts.OnClick(AR.auto)
	eq(AR.auto.text:GetText(), "AUTO: NO", "apagado")
	eq(#said, 1, "lo dice en el chat")
	AR.frame:Hide()
	AR:FlightStart()
	eq(AR.frame:IsShown(), false, "apagado no se abre")
	AR:FlightEnd()
	AR.auto.scripts.OnClick(AR.auto)
	AR:FlightStart()
	eq(AR.frame:IsShown(), true, "encendido se abre al despegar")
end)
