local T = ...
local stub, test, eq = T.stub, T.test, T.eq

---------------------------------------------------------------------------
-- GRIFO: reglas (GrifoCore), dibujo y mandos (Grifo) y su sitio en el arcade
---------------------------------------------------------------------------
local function core()
	local ns = {}
	stub.load("Modules/GrifoCore.lua", ns)
	return ns.GrifoCore
end
local function near(got, want, what)
	if math.abs(got - want) > 0.01 then error(("%s: esperaba %s, llegó %s"):format(what, want, got), 2) end
end
local function run(G, w, seconds, input)
	for _ = 1, math.floor(seconds * 60 + 0.5) do G.Step(w, input or {}) end
end

test("grifo: el tamaño de serie no pasa del 70 % del alto", function()
	local G = core()
	eq(G.Zoom(768), 1, "768") eq(G.Zoom(1080), 2, "1080") eq(G.Zoom(1440), 3, "1440") eq(G.Zoom(2160), 5, "2160")
	eq(G.Zoom(300), 1, "nunca menos de 1") eq(G.Zoom(9000), 6, "nunca más de 6")
end)

test("grifo: con teclas va a la misma velocidad en diagonal y no sale de la pantalla", function()
	local G = core()
	local w = G.New()
	local x, y = w.x, w.y
	G.Step(w, { dx = 1, dy = 0 })
	local straight = w.x - x
	w = G.New()
	G.Step(w, { dx = 1, dy = -1 })
	near(math.sqrt((w.x - x) ^ 2 + (w.y - y) ^ 2), straight, "diagonal")
	run(G, w, 5, { dx = 1, dy = 1 })
	eq(w.x, G.W - G.MX, "borde derecho") eq(w.y, G.H - G.MY, "borde de abajo")
	run(G, w, 5, { dx = -1, dy = -1 })
	eq(w.x, G.MX, "borde izquierdo") eq(w.y, G.MY, "borde de arriba")
end)

test("grifo: el ratón se alcanza sin pasarse ni temblar", function()
	local G = core()
	local w = G.New()
	run(G, w, 2, { tx = 60, ty = 90 })
	near(w.x, 60, "x") near(w.y, 90, "y")
	G.Step(w, { tx = 60, ty = 90 })
	near(w.x, 60, "sigue en x")
	run(G, w, 3, { tx = -500, ty = 9000 })
	eq(w.x, G.MX, "fuera por la izquierda") eq(w.y, G.H - G.MY, "fuera por abajo")
end)

test("grifo: avanza por tiempo, no por fotogramas, y no se pone al día tras un tirón", function()
	local G = core()
	local a, b = G.New(), G.New()
	for _ = 1, 30 do G.Advance(a, 1 / 30, { dx = 1 }) end
	for _ = 1, 144 do G.Advance(b, 1 / 144, { dx = 1 }) end
	if math.abs(a.scroll - b.scroll) > 2 then error("el suelo depende de los fotogramas") end
	local c = G.New()
	G.Advance(c, 3, {})
	if c.scroll > G.SCROLL * 0.05 + 0.01 then error("recuperó el tirón: " .. c.scroll) end
end)

test("grifo: entre dos pasos se dibuja una posición intermedia", function()
	local G = core()
	local w = G.New()
	G.Advance(w, 1.5 / 60, { dx = 1 })
	near(G.At(w, "x"), (w.px + w.x) / 2, "mitad del paso")
end)

test("grifo: el suelo se corre con el grifo sin pasarse de la imagen", function()
	local G = core()
	local w = G.New()
	run(G, w, 5, { dx = -1 })
	near(G.Pan(w.x), 0, "a la izquierda")
	run(G, w, 5, { dx = 1 })
	near(G.Pan(w.x), 32, "a la derecha")
end)

test("grifo: las nubes vuelven por arriba y no dan un salto visible", function()
	local G = core()
	local w = G.New()
	local back = 0
	for _ = 1, 60 * 20 do
		local was = {}
		for i, c in ipairs(w.clouds) do was[i] = c.y end
		G.Step(w, {})
		for i, c in ipairs(w.clouds) do
			if c.y < was[i] then
				back = back + 1
				eq(c.py, c.y, "sin mezcla con la posición anterior")
				if c.y > -40 then error("reaparece a la vista") end
			end
		end
	end
	if back < 3 then error("las nubes no vuelven") end
end)

---------------------------------------------------------------------------
-- Combate
---------------------------------------------------------------------------
-- azar repetible; calm = sin oleadas, para probar una cosa a la vez
local function battle(calm)
	local G, seed = core(), 7
	local w = G.New(function() seed = (seed * 1103515245 + 12345) % 2147483648 return seed / 2147483648 end)
	if calm then w.wave = 1e9 end
	return G, w
end

test("grifo combate: dispara solo, y cada nivel lanza lo suyo", function()
	local G = core()
	local w = G.New()
	run(G, w, 1)
	eq(w.shots.n, 0, "antes de empezar no dispara")
	local per = {}
	for level, want in ipairs({ 2, 3, 3, 5 }) do
		local g, b = battle(true)
		b.power = level
		g.Step(b, {})
		eq(b.shots.n, want, "disparos del nivel " .. level)
		local n = b.shots.n
		per[level] = 0
		for _ = 1, 60 do
			g.Step(b, {})
			if b.shots.n > n then per[level] = per[level] + 1 end
			n = b.shots.n
		end
	end
	if per[3] <= per[2] then error("el nivel 3 no es más rápido") end
end)

test("grifo combate: una arpía cae con 2 disparos y da 50 puntos", function()
	local G, w = battle(true)
	G.Spawn(w, "harpy", w.x, 120)
	run(G, w, 1)
	eq(w.enemies.n, 0, "cae") eq(w.score, 50, "puntos")
end)

test("grifo combate: vida y puntos de cada enemigo", function()
	local G, w = battle(true)
	for kind, want in pairs({ harpy = { 2, 50 }, gyro = { 5, 100 }, balloon = { 18, 300 } }) do
		local e = G.Spawn(w, kind, 100, 100)
		eq(e.hp, want[1], "vida " .. kind)
		local was = w.score
		G.Hurt(w, e, want[1] - 1)
		eq(w.score, was, kind .. " aguanta")
		G.Hurt(w, e, 1)
		eq(w.score, was + want[2], "puntos " .. kind)
	end
	run(G, w, 1 / 60)
	eq(w.enemies.n, 0, "se retiran los caídos")
end)

test("grifo combate: un golpe quita corazón y disparo, y deja 1,5 s a salvo", function()
	local G, w = battle(true)
	w.power = 3
	G.Bullet(w, w.x + 30, w.y, 0, 0)
	G.Bullet(w, 10, 10, 0, 0)
	G.Bullet(w, w.x, w.y, 0, 0)
	G.Step(w, {})
	eq(w.hearts, 2, "corazones") eq(w.power, 2, "disparo") eq(w.bullets.n, 1, "borra solo las cercanas")
	G.Bullet(w, w.x, w.y, 0, 0)
	run(G, w, 1.4)
	eq(w.hearts, 2, "a salvo")
	run(G, w, 0.2)
	eq(w.hearts, 1, "y luego ya no")
end)

test("grifo combate: solo cuenta el centro del grifo", function()
	local G, w = battle(true)
	G.Bullet(w, w.x + 10, w.y, 0, 0)
	G.Bullet(w, w.x, w.y - 12, 0, 0)
	G.Step(w, {})
	eq(w.hearts, 3, "las alas no cuentan")
end)

test("grifo combate: chocar con un enemigo también es un golpe", function()
	local G, w = battle(true)
	G.Spawn(w, "gyro", w.x, w.y)
	G.Step(w, {})
	eq(w.hearts, 2, "golpe")
end)

test("grifo combate: el escudo aguanta un golpe", function()
	local G, w = battle(true)
	w.power = 2
	G.Item(w, "shield", w.x, w.y)
	G.Step(w, {})
	eq(w.shield, true, "escudo")
	G.Bullet(w, w.x, w.y, 0, 0)
	G.Step(w, {})
	eq(w.shield, false, "se gasta") eq(w.hearts, 3, "sin perder corazón") eq(w.power, 2, "ni disparo")
end)

test("grifo combate: la bomba borra las balas y hace 30 de daño", function()
	local G, w = battle(true)
	eq(w.bombs, 2, "de salida")
	G.Spawn(w, "balloon", 60, 100)
	local boss = G.Spawn(w, "gyro", 180, 60)
	boss.hp = 40
	for i = 1, 20 do G.Bullet(w, i * 9, 40, 0, 10) end
	G.Bomb(w)
	eq(w.bullets.n, 0, "sin balas") eq(w.bombs, 1, "gastada") eq(boss.hp, 10, "daño") eq(w.score, 300, "el globo cae")
	G.Bomb(w)
	eq(w.bombs, 1, "no se gastan dos seguidas")
	run(G, w, 1)
	G.Bomb(w) run(G, w, 1) G.Bomb(w)
	eq(w.bombs, 0, "sin bombas no pasa nada")
end)

test("grifo combate: lo que cae", function()
	local G, w = battle(true)
	local function take(kind) G.Item(w, kind, w.x, w.y) G.Step(w, {}) end
	take("feather") eq(w.power, 2, "pluma")
	take("coin") eq(w.score, 50, "moneda")
	take("bomb") eq(w.bombs, 3, "bomba")
	take("bomb") eq(w.bombs, 3, "máximo 3") eq(w.score, 550, "la que sobra da puntos")
	w.power = 4
	take("feather") eq(w.power, 4, "máximo") eq(w.score, 1050, "al máximo, 500")
	eq(w.items.n, 0, "se recogen")
end)

test("grifo combate: el globo siempre suelta algo", function()
	local G, w = battle(true)
	for i = 1, 8 do G.Hurt(w, G.Spawn(w, "balloon", 20 + i, 20), 99) eq(w.items.n, i, "suelta") end
end)

test("grifo combate: sin corazones se acaba, y ya no dispara ni recibe", function()
	local G, w = battle(true)
	w.hearts = 1
	G.Bullet(w, w.x, w.y, 0, 0)
	G.Step(w, {})
	eq(w.over, true, "fin")
	run(G, w, 2)
	eq(w.shots.n, 0, "no dispara") eq(w.hearts, 0, "no baja de cero")
	G.Bomb(w) eq(w.bombs, 2, "ni bombas")
end)

test("grifo combate: si no queda sitio no sale uno más, y los huecos se reutilizan", function()
	local G, w = battle(true)
	w.x, w.y = 20, 260
	for _ = 1, 100 do G.Bullet(w, 200, 20, 0, 0) end
	eq(w.bullets.n, 80, "balas")
	local first = w.bullets[1]
	first.y = 500
	G.Step(w, {})
	eq(w.bullets.n, 79, "sale una")
	eq(G.Bullet(w, 1, 2, 0, 0), first, "se reutiliza") eq(first.px, 1, "sin arrastrar su posición vieja")
end)

test("grifo combate: cinco minutos de partida con todo dentro de los límites", function()
	local G, w = battle()
	local seen, most, early, late = {}, 0, 0, 0
	for i = 1, 60 * 300 do
		w.hearts = 3
		G.Step(w, { tx = 112 + 90 * math.sin(i / 90), ty = 230 })
		for j = 1, w.enemies.n do
			local e = w.enemies[j]
			seen[e.kind] = true
			if e.x < 8 or e.x > G.W - 8 then error(e.kind .. " se sale de la pantalla") end
		end
		most = math.max(most, w.bullets.n)
		if i <= 60 * 30 then early = early + w.enemies.n elseif i > 60 * 270 then late = late + w.enemies.n end
	end
	if not (seen.harpy and seen.gyro and seen.balloon) then error("faltan enemigos") end
	if most < 3 then error("no disparan") end
	if late <= early then error("no sube la dificultad") end
	if w.score < 3000 then error("apenas puntúa: " .. w.score) end
end)

---------------------------------------------------------------------------
-- El jefe y la duración del vuelo
---------------------------------------------------------------------------
-- segundos hasta que avisa el jefe, con un vuelo al que le faltan `left`
local function bossAt(left, limit)
	local G, w = battle(true)
	for i = 1, (limit or 400) * 60 do
		if left then w.left = left - i / 60 end
		w.hearts = 3
		G.Step(w, {})
		if w.boss then return i / 60 end
	end
end
local function aboutly(got, want, what)
	if not got or math.abs(got - want) > 0.1 then error(("%s: esperaba %s, llegó %s"):format(what, want, tostring(got)), 2) end
end

test("grifo jefe: entra según lo que falta de vuelo", function()
	aboutly(bossAt(224), 174, "a falta de 50 s")
	aboutly(bossAt(125), 75, "justo 125")
	aboutly(bossAt(100), 60, "al 60 % en los cortos")
	eq(bossAt(39), nil, "en menos de 40 s no hay")
	aboutly(bossAt(nil), 130, "sin saber la duración, a los 2:10")
end)

-- lleva la partida hasta que el jefe pelea
local function facing()
	local G, w = battle(true)
	G.StartBoss(w)
	eq(w.boss.state, "warning", "primero avisa")
	G.HurtBoss(w, 50)
	run(G, w, 3.1)
	eq(w.boss.state, "enter", "luego entra")
	G.HurtBoss(w, 50)
	w.shots.n = 0
	for _ = 1, 600 do
		w.gun, w.safe = 99, 9
		G.Step(w, {})
		if w.boss.state == "fight" then break end
	end
	eq(w.boss.state, "fight", "y pelea") eq(w.boss.hp, 320, "hasta entonces no se le hace daño")
	return G, w
end

test("grifo jefe: tres fases, cada una con su ataque", function()
	local G, w = facing()
	local function kinds(seconds)
		local k, most = {}, 0
		for _ = 1, seconds * 60 do
			w.gun, w.safe = 99, 9
			local n = w.bullets.n
			G.Step(w, {})
			if w.bullets.n - n > most then most = w.bullets.n - n end
			for i = 1, w.bullets.n do k[w.bullets[i].kind] = true end
		end
		return k, most
	end
	local k = kinds(5)
	eq(k.needle, true, "columnas") eq(k.blueBullet, nil, "sin anillo")
	G.HurtBoss(w, 320 * 0.4)
	eq(w.boss.phase, 2, "al 60 %") eq(w.bullets.n, 0, "se limpian las balas")
	local _, fan = kinds(5)
	if fan < 7 then error("el abanico no es de 7") end
	G.HurtBoss(w, 320 * 0.35)
	eq(w.boss.phase, 3, "al 25 %")
	local k3, ring = kinds(6)
	eq(k3.blueBullet, true, "anillo") eq(k3.needle, true, "y columnas")
	if ring < 12 then error("el anillo no es de 12") end
end)

test("grifo jefe: al caer da 5000, un corazón, otra ronda y más dificultad", function()
	local G, w = facing()
	w.hearts, w.score = 1, 0
	G.HurtBoss(w, 999)
	eq(w.score, 5000, "puntos") eq(w.hearts, 2, "corazón") eq(w.downs, 1, "cuenta") eq(w.boss.state, "dying", "estalla")
	G.HurtBoss(w, 999)
	eq(w.score, 5000, "una sola vez")
	for _ = 1, 60 * 3 do G.Step(w, {}) if not w.boss then break end end
	eq(w.boss, nil, "desaparece") eq(w.round, 2, "ronda 2")
	local t = w.t
	for _ = 1, 60 * 200 do w.hearts = 3 G.Step(w, {}) if w.boss then break end end
	aboutly(w.t - t, 130, "en tierra vuelve a los 2:10")
end)

test("grifo jefe: en un vuelo conocido solo viene una vez", function()
	local G, w = battle(true)
	w.left = 49
	local seen = 0
	for i = 1, 60 * 80 do
		w.hearts = 3
		w.left = 60 - i / 60
		local had = w.boss
		G.Step(w, {})
		if w.boss and not had then seen = seen + 1 end
		if w.boss and w.boss.state == "fight" then G.HurtBoss(w, 999) end
	end
	eq(seen, 1, "una vez")
end)

test("grifo jefe: con más disparo aguanta más", function()
	local last = 0
	for power = 1, 4 do
		local G, w = battle(true)
		w.power = power
		G.StartBoss(w)
		if w.boss.hp <= last then error("nivel " .. power) end
		last = w.boss.hp
	end
end)

test("grifo jefe: la bomba también le hace 30", function()
	local G, w = facing()
	G.Bomb(w)
	eq(w.boss.hp, 290, "vida")
end)

test("grifo jefe: durante el aviso y la pelea no salen oleadas, y al morir tú no se rompe nada", function()
	local G, w = battle()
	G.StartBoss(w)
	w.left = 0
	for _ = 1, 60 * 12 do w.hearts = 3 G.Step(w, {}) eq(w.enemies.n, 0, "sin oleadas") end
	w.hearts, w.safe, w.shield = 1, 0, false
	G.Bullet(w, w.x, w.y, 0, 0)
	G.Step(w, {})
	eq(w.over, true, "fin")
	run(G, w, 10)
end)

test("grifo: al aterrizar suma el jefe y los corazones, y el grifo se va por arriba", function()
	local G, w = battle()
	run(G, w, 12)
	w.score, w.hearts, w.downs = 1000, 2, 1
	local r = G.Land(w)
	eq(r.score, 1000, "puntos") eq(r.boss, 2000, "jefe") eq(r.hearts, 1000, "corazones") eq(r.total, 4000, "total")
	eq(w.score, 4000, "se suma")
	eq(w.enemies.n + w.bullets.n + w.shots.n, 0, "pantalla limpia")
	run(G, w, 4)
	if w.y > -30 then error("no se va") end
	w = select(2, battle()) w.downs = 0
	eq(G.Land(w).boss, 0, "sin jefe, sin premio")
end)

---------------------------------------------------------------------------
-- En el arcade
---------------------------------------------------------------------------
local function arcade(opts)
	opts = opts or {}
	local env = setmetatable({}, { __index = _G })
	env._G, env.now, env.cursor, env.down = env, 100, { 0, 0 }, {}
	env.CreateFrame = function(...)
		local f = stub.CreateFrame(...)
		f.huiBorder = false
		if f.kind == "Frame" then env.ev = f end -- el último que se crea es el de los eventos
		f.GetLeft = function(s) return s.leftV or 0 end
		f.GetTop = function(s) return s.topV or 0 end
		f.GetCenter = function() return 500, 500 end
		f.GetEffectiveScale = function(s) return s.scaleV or 1 end
		f.SetPropagateKeyboardInput = function(s, v) s.propagate = v end
		return f
	end
	env.hooksecurefunc = function() end
	env.InCombatLockdown = function() return false end
	env.IsControlKeyDown = function() return false end
	env.IsKeyDown = function(k) return env.down[k] or false end
	env.GetCurrentKeyBoardFocus = function() return env.typing end
	env.GetCursorPosition = function() return env.cursor[1], env.cursor[2] end
	env.GetPhysicalScreenSize = function() return 2560, opts.height or 1440 end
	env.GetTime = function() return env.now end
	env.UnitOnTaxi = function() return false end
	env.C_Timer = stub.timers()
	env.C_Timer.NewTicker = function() end
	env.UIParent = stub.CreateFrame("Frame")
	local col = setmetatable({}, { __index = function() return { 0.5, 0.5, 0.5, 1 } end })
	local HUI = { db = { style = {}, arcade = opts.db }, media = { path = "P\\", white = "W" }, colors = col }
	local none = function() end
	for _, k in ipairs({ "CreateBackground", "CreateBorder", "SafeRegister", "Print" }) do HUI[k] = none end
	HUI.sounds = {}
	function HUI:Sound(n) self.sounds[#self.sounds + 1] = n end
	function HUI:RegisterCommand(_, _, fn) self.cmd = fn end
	function HUI:CreateText(p) return p:CreateFontString() end
	function HUI:CreatePanel(_, p, o) local f = env.CreateFrame("Frame", nil, p) f:SetSize(o.width, o.height) return f end
	local AR
	function HUI:NewModule() AR = {} return AR end
	function HUI:GetModule() return AR end
	HUI.modules = setmetatable({}, { __index = function() return AR end })
	local ns = { HUI = HUI, L = setmetatable({}, { __index = function(_, k) return k end }) }
	for _, p in ipairs({ "Modules/Arcade.lua", "Modules/GrifoArt.lua", "Modules/GrifoCore.lua", "Modules/Grifo.lua" }) do
		local chunk = assert(loadfile(stub.root .. p))
		setfenv(chunk, env)
		chunk("Enso", ns)
	end
	AR:Enable()
	AR.frame:Show()
	AR.frame.scripts.OnShow(AR.frame)
	local function tick(dt) env.now = env.now + (dt or 1 / 60) AR.frame.scripts.OnUpdate(AR.frame, dt or 1 / 60) end
	local function press(k) env.down[k] = true AR.frame.scripts.OnKeyDown(AR.frame, k) end
	local function release(k) env.down[k] = nil AR.frame.scripts.OnKeyUp(AR.frame, k) end
	env.HUI = HUI
	return AR, env, ns, tick, press, release
end

test("grifo: es el juego de serie solo para quien nunca eligió", function()
	eq((arcade()).gameKey, "grifo", "sin elegir")
	eq((arcade({ db = { game = "pila" } })).gameKey, "pila", "quien eligió Pila")
	local AR = arcade()
	if not (AR.tabs.grifo and AR.tabs.snake and AR.tabs.pila) then error("faltan pestañas") end
end)

test("grifo: la ventana toma su forma y al volver a Serpiente recupera la suya", function()
	local AR = arcade({ db = { game = "snake", scale = 1.5 } })
	local w, h = AR.frame.w, AR.frame.h
	eq(AR.sizeText.text, "150%", "tamaño de Serpiente")
	AR:Select("grifo")
	eq(AR.sizeText.text, "×3", "tamaño del grifo")
	eq(AR.screen.shown, false, "pantalla de celdas oculta") eq(AR.side.shown, false, "lateral oculto")
	if AR.frame.h <= AR.frame.w then error("no es vertical") end
	eq(AR:Game().screen.shown, true, "su pantalla")
	AR:StepScale(-1)
	eq(AR.sizeText.text, "×2", "un paso menos") eq(AR.frame.scaleV, 1.25, "la ventana no cambia de escala")
	AR:Select("snake")
	eq(AR.frame.w, w, "ancho") eq(AR.frame.h, h, "alto")
	eq(AR.screen.shown, true, "celdas a la vista") eq(AR:Game().screen, nil, "Serpiente no tiene pantalla propia")
	eq(AR.sizeText.text, "150%", "su tamaño sigue igual")
end)

test("grifo: un píxel del juego ocupa píxeles enteros de la pantalla", function()
	local AR = arcade()
	near(AR:Game().screen.scaleV * 1440 / 768, 3, "zoom")
	AR.frame.leftV, AR.frame.topV = 100.37, 400.81
	AR:ApplyScale(false)
	local p = AR:Game().screen.points[1]
	local px = (100.37 * 1.25 + p[4] * AR:Game().screen.scaleV) * 1440 / 768
	near(px, math.floor(px + 0.5), "borde izquierdo en un píxel entero")
end)

test("grifo: teclado, ratón y el último que se usa manda", function()
	local AR, env, _, tick, press, release = arcade()
	local g = AR:Game()
	tick() tick()
	press("SPACE")
	eq(AR.state, "play", "empieza")
	local x = g.world.x
	press("D")
	eq(AR.frame.propagate, false, "la tecla no pasa a WoW")
	for _ = 1, 20 do tick() end
	if g.world.x <= x then error("no se mueve con la tecla") end
	press("M")
	eq(AR.frame.propagate, true, "las demás teclas pasan")
	release("D")
	x = g.world.x
	for _ = 1, 20 do tick() end
	eq(g.world.x, x, "se para al soltar")
	g.world.wave = 1e9
	-- ratón sobre la pantalla del juego
	local s = g.screen
	s.leftV, s.topV = 0, 288
	env.cursor = { 40 * s.scaleV, (288 - 100) * s.scaleV }
	for _ = 1, 120 do tick() end
	near(g.world.x, 40, "va al ratón x") near(g.world.y, 100, "va al ratón y")
	press("D")
	for _ = 1, 20 do tick() end
	if g.world.x <= 41 then error("la tecla no recupera el mando") end
end)

test("grifo: las teclas se sueltan al escribir, al pausar y al ocultar", function()
	local AR, env, _, tick, press = arcade()
	local g = AR:Game()
	local function stopped(what)
		local x = g.world.x
		for _ = 1, 10 do tick() end
		eq(g.world.x, x, what)
	end
	press("SPACE") press("A") tick()
	env.typing = {}
	stopped("escribiendo")
	env.typing = nil
	stopped("al cerrar el chat no sigue sola")
	press("A") tick()
	AR:Pause(true)
	stopped("en pausa")
	AR:Pause(false)
	stopped("al seguir")
	press("D") tick()
	AR.frame:Hide() AR.frame.scripts.OnHide(AR.frame)
	eq(AR.state, "pause", "ocultar pausa")
	AR.frame:Show() AR.frame.scripts.OnShow(AR.frame)
	AR:Pause(false)
	stopped("al volver")
end)

test("grifo: clic en la pantalla empieza y sigue", function()
	local AR = arcade()
	local click = AR:Game().screen.scripts.OnMouseDown
	click(nil, "RightButton")
	eq(AR.state, "idle", "el derecho no")
	click(nil, "LeftButton")
	eq(AR.state, "play", "empieza")
	AR:Pause(true)
	click(nil, "LeftButton")
	eq(AR.state, "play", "sigue")
end)

test("grifo: Espacio y clic lanzan una bomba, sin repetir con la tecla pulsada", function()
	local AR, _, _, tick, press, release = arcade()
	local g = AR:Game()
	press("SPACE")
	g.world.wave = 1e9
	for _ = 1, 60 do press("SPACE") tick() end
	eq(g.world.bombs, 2, "el Espacio de empezar no gasta bomba")
	release("SPACE") tick()
	for _ = 1, 90 do press("SPACE") tick() end
	eq(g.world.bombs, 1, "una por pulsación")
	g.screen.scripts.OnMouseDown(nil, "LeftButton")
	eq(g.world.bombs, 0, "clic")
end)

test("grifo: al quedarse sin corazones guarda el récord y no reinicia por un clic de más", function()
	local AR, env, _, tick = arcade()
	local g = AR:Game()
	AR:Start()
	g.world.wave, g.world.score, g.world.hearts = 1e9, 1234, 0
	g.world.over = true
	tick()
	eq(AR.state, "over", "fin") eq(g.score, 1234, "puntos")
	eq(AR.newBest, true, "récord")
	AR:OnClick() AR:OnKey("SPACE")
	eq(AR.state, "over", "un clic de bomba tardío no reinicia")
	env.now = env.now + 1
	AR:OnClick()
	eq(AR.state, "play", "después sí") eq(g.world.hearts, 3, "partida nueva") eq(g.score, 0, "a cero")
end)

test("grifo: dibuja los puntos y solo lo que hay en juego", function()
	local AR, _, ns, tick = arcade()
	local g = AR:Game()
	AR:Start()
	g.world.wave, g.world.score = 1e9, 450
	ns.GrifoCore.Spawn(g.world, "gyro", 100, 50)
	tick()
	eq(g.scoreText.text, "000450", "puntos")
	eq(g.enemies[1].shown, true, "enemigo") eq(g.enemies[2].shown, false, "los libres no se ven")
	eq(g.bombIcons[3].shown, false, "dos bombas")
	AR:Select("snake") AR:Select("grifo")
	tick()
	eq(g.enemies[1].shown, false, "al salir no queda nada de la partida")
end)

-- en vuelo por una ruta ya medida, con la partida empezada
local function flying(t)
	local AR, env, ns, tick, press, release = arcade({ db = { game = "grifo", auto = true, routes = { ["A > B"] = { t = t, n = 1 } } } })
	AR.frame:Hide() AR.frame.scripts.OnHide(AR.frame)
	env.IsInInstance = nil
	AR.pendingRoute, AR.pendingAt = "A > B", env.now
	AR:FlightStart()
	AR.frame.scripts.OnShow(AR.frame)
	eq(AR.frame.shown, true, "se abre al despegar")
	AR:Start()
	AR:Game().world.wave = 1e9
	return AR, env, ns, tick, press, release
end

test("grifo vuelo: el jefe se ajusta a lo que falta de verdad, aunque se pause", function()
	local AR, env, _, tick = flying(200)
	local w = AR:Game().world
	tick()
	near(w.left, 200 - 1 / 60, "lo que falta")
	AR:Pause(true)
	env.now = env.now + 150
	AR:Pause(false)
	tick() tick()
	if not w.boss then error("no avisa a falta de 50 s") end
end)

test("grifo vuelo: al aterrizar enseña el resultado 6 s, guarda el récord y se cierra", function()
	local AR, env, _, tick = flying(200)
	local g = AR:Game()
	g.world.score = 1000
	tick()
	env.now = env.now + 100
	AR:FlightEnd()
	eq(AR.state, "landed", "resultado") eq(env.HUI.db.arcade.best.grifo, 2500, "1000 y tres corazones")
	local t = env.C_Timer.list[#env.C_Timer.list]
	eq(t.delay, 6, "se queda 6 s")
	tick()
	AR:OnClick()
	eq(AR.state, "landed", "un clic tardío no lo quita")
	t.fn()
	eq(AR.frame.shown, false, "se cierra")
	AR.frame.scripts.OnHide(AR.frame)
	eq(AR.state, "idle", "y el próximo vuelo empieza de cero")
end)

test("grifo vuelo: si empiezas otra tras el resultado, no se te cierra", function()
	local AR, env, _, tick = flying(200)
	env.now = env.now + 100
	AR:FlightEnd()
	local t = env.C_Timer.list[#env.C_Timer.list]
	env.now = env.now + 3
	AR:OnClick() tick()
	eq(AR.state, "play", "otra")
	t.fn()
	eq(AR.frame.shown, true, "sigue abierta")
end)

test("grifo vuelo: con la ventana cerrada en pausa, aterrizar cuenta igual y no deja restos", function()
	local AR, env = flying(200)
	AR:Game().world.score = 700
	AR.frame:Hide() AR.frame.scripts.OnHide(AR.frame)
	eq(AR.state, "pause", "pausa")
	env.now = env.now + 100
	AR:FlightEnd()
	eq(AR.state, "idle", "sin restos") eq(env.HUI.db.arcade.best.grifo, 2200, "récord")
end)

test("arcade: los otros juegos siguen cerrando a los 2 s y en pausa", function()
	local AR, env = flying(200)
	AR:Select("snake") AR:Start()
	env.now = env.now + 100
	AR:FlightEnd()
	eq(AR.state, "pause", "pausa") eq(env.C_Timer.list[#env.C_Timer.list].delay, 2, "2 s")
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

test("grifo: suena lo que pasa, sin repetir explosiones a la vez", function()
	local AR, env, ns, tick = arcade()
	local g = AR:Game()
	AR:Start()
	local G, w = ns.GrifoCore, g.world
	w.wave = 1e9
	env.HUI.sounds = {}
	for i = 1, 5 do G.Hurt(w, G.Spawn(w, "harpy", 30 * i, 60), 9) end
	tick() tick()
	eq(#env.HUI.sounds, 1, "una explosión") eq(env.HUI.sounds[1], "grifo_boom", "explosión")
	G.Bullet(w, w.x, w.y, 0, 0)
	tick()
	eq(env.HUI.sounds[2], "grifo_hit", "golpe")
	local f = io.open(stub.root .. "Media/Sounds/grifo_boom.ogg") assert(f, "falta el sonido") f:close()
end)

test("grifo: los rótulos entienden tildes y solo usan letras que existen", function()
	local AR, env, ns, tick = arcade()
	local g = AR:Game()
	local function check(s)
		for ch in s:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
			if ch ~= " " and not ns.GrifoArt.font[ch] then error(("falta la letra «%s» en «%s»"):format(ch, s)) end
		end
	end
	-- todos los textos de Grifo.lua y su inglés
	local src = io.open(stub.root .. "Modules/Grifo.lua"):read("*a")
	local en = io.open(stub.root .. "Locale.lua"):read("*a")
	local n = 0
	for key in src:gmatch('L%["(.-)"%]') do
		n = n + 1
		check(key)
		local at = en:find('["' .. key .. '"] = "', 1, true)
		if at then check(en:sub(at):match('^%[".-"%] = "(.-)"')) end
	end
	if n < 15 then error("no encuentra los textos") end
	AR:Start() tick()
	local l = g.card
	l:Set("RÍO") eq(l.count, 3, "una letra por carácter, con tilde o sin ella")
end)
