-- Enso · GRIFO: reglas del juego, sin nada de WoW (se prueban en tests/grifo_spec.lua)
--
-- Todo va en píxeles de una pantalla de 224×288, con y hacia abajo. El mundo
-- avanza a pasos fijos de 1/60 s; At() da la posición entre dos pasos para
-- que se vea fluido a cualquier cantidad de fotogramas.

local _, ns = ...
local G = {}
ns.GrifoCore = G

local floor, max, min, sqrt, abs, sin, cos = math.floor, math.max, math.min, math.sqrt, math.abs, math.sin, math.cos

G.W, G.H = 224, 288
G.MX, G.MY = 16, 24      -- el centro del grifo no se acerca más a los bordes
G.SCROLL = 60            -- suelo, píxeles por segundo: uno justo por paso, para que no tiemble
local STEP = 1 / 60
local MAX_DT = 0.05      -- tras un tirón no intenta ponerse al día
local KEY_V, MOUSE_V = 130, 260
local PAN = 32           -- lo que sobra de suelo a lo ancho (256 - 224)
local FLAP = 8           -- fotogramas de aleteo por segundo
local CLOUD_TOP = -48

G.HEARTS, G.BOMBS, G.POWER = 3, 3, 4 -- máximos
G.MAX = { shots = 30, bullets = 80, enemies = 16, booms = 12, items = 8, parts = 48, pops = 6 }
G.FLASH = 0.35                       -- destello de la bomba
local SAFE = 1.5                     -- a salvo tras un golpe
local BOMB_DAMAGE, SPARE = 30, 500   -- SPARE: puntos de una mejora que ya sobra
local BOOM_FPS = 20
local BOOM_LEN = { boom = 12 / BOOM_FPS, smallBoom = 8 / BOOM_FPS }
-- hw y hh: medio ancho y medio alto donde aciertan los disparos
local KIND = {
	harpy = { hp = 2, pts = 50, hw = 15, hh = 11, boom = "smallBoom" },
	gyro = { hp = 5, pts = 100, hw = 13, hh = 14, boom = "boom" },
	balloon = { hp = 18, pts = 300, hw = 18, hh = 25, boom = "boom" },
}
-- Disparo por nivel: pasos entre ráfagas y { x, y, velocidad a lo ancho }
local GUNS = {
	{ every = 9, { -6, 0, 0 }, { 6, 0, 0 } },
	{ every = 9, { -10, 4, 0 }, { 0, 0, 0 }, { 10, 4, 0 } },
	{ every = 6, { -10, 4, 0 }, { 0, 0, 0 }, { 10, 4, 0 } },
	{ every = 9, { -12, 6, -90 }, { -6, 2, -42 }, { 0, 0, 0 }, { 6, 2, 42 }, { 12, 6, 90 } },
}
local SHOT_V = 380

-- Jefe: vida, a qué parte de ella cambia de fase y cuándo entra
-- (con más disparo aguanta más: la pelea dura unos 20 s llegues como llegues)
G.BOSS_2, G.BOSS_3 = 0.6, 0.25
local BOSS_HP = { 320, 420, 540, 660 }
local BOSS_LEFT, BOSS_EVERY = 50, 130  -- a falta de 50 s; sin ruta conocida, cada 2:10
local BOSS_Y, EYE, GUN_Y = 80, 19, 22
local GUN_X = { -61, 61, -49, 49 }
local WARN, ENTER, DYING = 3, 2.6, 2.6
G.PART_LEN = { spark = 0.16, ring = 0.4, blast = 0.45, plank = 0.8, plume = 0.9, smoke = 0.7 }
G.POP_LEN, G.CARD = 0.8, 2.6           -- rótulo de puntos; rótulo de ronda

-- Aumento de serie: el mayor que no pase del 70 % del alto de la pantalla
function G.Zoom(physH)
	return max(1, min(6, floor(physH * 0.7 / G.H)))
end

---------------------------------------------------------------------------
-- Listas de tamaño fijo: los primeros n están en juego y el resto espera. No
-- se crea nada durante la partida.
---------------------------------------------------------------------------
local function Pool(size)
	local p = { n = 0, size = size }
	for i = 1, size do p[i] = {} end
	return p
end

local function Add(p, x, y)
	if p.n >= p.size then return nil end
	p.n = p.n + 1
	local o = p[p.n]
	o.x, o.y, o.px, o.py = x, y, x, y
	return o
end

local function Drop(p, i)
	p[i], p[p.n] = p[p.n], p[i]
	p.n = p.n - 1
end

-- Sin rnd solo hay paisaje; con rnd (azar entre 0 y 1) es una partida
function G.New(rnd)
	local w = { t = 0, acc = 0, x = G.W / 2, y = G.H - 62, scroll = 0, rnd = rnd,
		score = 0, hearts = G.HEARTS, bombs = 2, power = 1, shield = false, over = false,
		safe = 0, flash = 0, gun = 0, wave = 3, balloon = 16, shake = 0, lean = 0,
		round = 1, downs = 0, card = G.CARD, nextBoss = BOSS_EVERY, ev = {}, clouds = {
		{ kind = 1, x = -22, y = 40, v = 84 },
		{ kind = 2, x = 168, y = 190, v = 96 },
		{ kind = 3, x = 60, y = -150, v = 108 },
	} }
	w.px, w.py, w.pscroll = w.x, w.y, w.scroll
	for _, c in ipairs(w.clouds) do c.py = c.y end
	for name, size in pairs(G.MAX) do w[name] = Pool(size) end
	return w
end

-- Dificultad: de 0 al empezar a 1 a los dos minutos, y un escalón por jefe
local function Hard(w) return min(1.6, min(1, w.t / 120) + 0.3 * (w.round - 1)) end

function G.Spawn(w, kind, x, y)
	local e = Add(w.enemies, x, y)
	if not e then return nil end
	e.kind, e.hp, e.hit, e.age, e.bx = kind, KIND[kind].hp, 0, 0, x
	e.fire = 0.5 + (w.rnd and w.rnd() or 0) * 0.8
	return e
end

function G.Bullet(w, x, y, vx, vy, kind)
	local b = Add(w.bullets, x, y)
	if b then b.vx, b.vy, b.kind = vx, vy, kind or "bullet" end
	return b
end

function G.Item(w, kind, x, y)
	local it = Add(w.items, max(14, min(G.W - 14, x)), y)
	if it then it.kind = kind end
	return it
end

local function Boom(w, kind, x, y)
	local b = Add(w.booms, x, y)
	if b then b.kind, b.age = kind, 0 end
	w.ev.boom = true -- w.ev: lo que ha pasado, para que suene
end

-- Adornos: chispas, restos, humo y ondas. No tocan nada.
local function Part(w, kind, x, y, vx, vy)
	local p = Add(w.parts, x, y)
	if p then p.kind, p.vx, p.vy, p.age = kind, vx or 0, vy or 0, 0 end
end
local function Scatter(w, kind, n, x, y, v)
	for i = 1, n do
		local a = (i + w.rnd()) / n * 6.283
		local s = v * (0.5 + w.rnd())
		Part(w, kind, x, y, cos(a) * s, sin(a) * s)
	end
end
-- Rótulo que sube: unos puntos o el nombre de una mejora
local function Pop(w, text, x, y)
	local p = Add(w.pops, max(20, min(G.W - 20, x)), max(34, y))
	if p then p.text, p.age = text, 0 end
end

-- Lo que suelta un enemigo al caer
local function Loot(w, e)
	local r = w.rnd()
	if e.kind == "balloon" then
		G.Item(w, r < 0.5 and "feather" or r < 0.75 and "shield" or "bomb", e.x, e.y)
	elseif e.kind == "gyro" then
		if r < 0.14 then G.Item(w, "feather", e.x, e.y)
		elseif r < 0.18 then G.Item(w, "shield", e.x, e.y)
		elseif r < 0.45 then G.Item(w, "coin", e.x, e.y) end
	elseif r < 0.15 then
		G.Item(w, "coin", e.x, e.y)
	end
end

-- Quien llega a cero se retira en el siguiente paso
function G.Hurt(w, e, damage)
	if e.hp <= 0 then return end
	e.hp = e.hp - damage
	e.hit = 0.06
	if e.hp > 0 then return end
	local k = KIND[e.kind]
	w.score = w.score + k.pts
	Boom(w, k.boom, e.x, e.y)
	Scatter(w, e.kind == "harpy" and "plume" or "plank", e.kind == "balloon" and 6 or 3, e.x, e.y, 50)
	if e.kind ~= "harpy" then
		Part(w, "ring", e.x, e.y)
		Pop(w, k.pts, e.x, e.y)
	end
	if e.kind == "balloon" then w.shake = max(w.shake, 0.2) end
	Loot(w, e)
end

local function PlayerHit(w)
	if w.safe > 0 or w.over then return end
	w.safe = SAFE
	for i = w.bullets.n, 1, -1 do
		local b = w.bullets[i]
		if (b.x - w.x) ^ 2 + (b.y - w.y) ^ 2 < 60 ^ 2 then Drop(w.bullets, i) end
	end
	w.shake = max(w.shake, 0.3)
	w.ev.hit = true
	Part(w, "ring", w.x, w.y)
	if w.shield then w.shield = false return end
	w.hearts = w.hearts - 1
	w.power = max(1, w.power - 1)
	Boom(w, w.hearts == 0 and "boom" or "smallBoom", w.x, w.y)
	Scatter(w, "plume", w.hearts == 0 and 8 or 4, w.x, w.y, 60)
	if w.hearts == 0 then w.over = true end
end

function G.Bomb(w)
	if w.over or w.landed or w.flash > 0 or w.bombs < 1 then return end
	w.bombs = w.bombs - 1
	w.flash, w.shake = G.FLASH, 0.5
	Part(w, "blast", w.x, w.y)
	w.bullets.n = 0
	for i = 1, w.enemies.n do
		local e = w.enemies[i]
		if e.y > -KIND[e.kind].hh then G.Hurt(w, e, BOMB_DAMAGE) end
	end
	G.HurtBoss(w, BOMB_DAMAGE)
	for i = 0, 3 do Boom(w, "boom", 40 + i * 48, 70 + (i % 2) * 70) end
	w.ev.boom, w.ev.bomb = nil, true
end

local function Take(w, kind, x, y)
	w.ev[kind == "coin" and "coin" or "up"] = true
	local pop = kind
	if kind == "coin" then w.score, pop = w.score + 50, 50
	elseif kind == "feather" and w.power < G.POWER then w.power = w.power + 1
	elseif kind == "shield" and not w.shield then w.shield = true
	elseif kind == "bomb" and w.bombs < G.BOMBS then w.bombs = w.bombs + 1
	else w.score, pop = w.score + SPARE, SPARE end
	Pop(w, pop, x, y)
	if kind ~= "coin" then Part(w, "ring", w.x, w.y) end
end

---------------------------------------------------------------------------
-- Jefe: avisa, entra, pelea en tres fases y estalla
---------------------------------------------------------------------------
function G.StartBoss(w)
	w.boss = { state = "warning", age = 0, x = G.W / 2, y = -60, px = G.W / 2, py = -60,
		hp = BOSS_HP[w.power], max = BOSS_HP[w.power], phase = 1, hit = 0, fire = 1, burst = 0, turn = 0 }
	w.ev.warning = true
end

-- ¿Toca ya? Con ruta conocida, según lo que falta (w.left lo pone quien dibuja)
local function BossDue(w)
	if not w.left then return w.t >= w.nextBoss end
	if not w.cue then
		-- corto: al 60 % del vuelo; muy corto: no da tiempo
		w.cue = w.left >= 125 and BOSS_LEFT or w.left >= 40 and w.left * 0.4 or -1e9
	end
	return w.left <= w.cue
end

function G.HurtBoss(w, damage)
	local b = w.boss
	if not b or b.state ~= "fight" then return end
	b.hp = b.hp - damage
	b.hit = 0.06
	if b.hp <= 0 then
		b.hp, b.state, b.age = 0, "dying", 0
		w.bullets.n = 0
		w.score = w.score + 5000
		w.hearts = min(G.HEARTS, w.hearts + (w.over and 0 or 1))
		w.downs = w.downs + 1
		w.cue, w.nextBoss = -1e9, 1e9
		Pop(w, 5000, b.x, b.y)
		return
	end
	local phase = b.hp <= b.max * G.BOSS_3 and 3 or b.hp <= b.max * G.BOSS_2 and 2 or 1
	if phase == b.phase then return end
	-- respiro: se limpia la pantalla y deja algo
	b.phase, b.fire, b.burst = phase, 1.3, 0
	w.bullets.n = 0
	w.shake = 0.5
	Boom(w, "boom", b.x - 24, b.y - 6)
	Boom(w, "boom", b.x + 26, b.y + 10)
	Part(w, "blast", b.x, b.y)
	Scatter(w, "plank", 8, b.x, b.y, 80)
	G.Item(w, phase == 2 and "feather" or "bomb", b.x, b.y + 30)
end

local function Columns(w, b, v)
	if b.burst <= 0 then return end
	b.next = b.next - STEP
	if b.next > 0 then return end
	b.burst, b.next = b.burst - 1, 0.13
	for _, x in ipairs(GUN_X) do
		G.Bullet(w, b.x + x, b.y + GUN_Y, 0, v * 1.5, "needle")
		Part(w, "spark", b.x + x, b.y + GUN_Y)
	end
end

local function BossFight(w, b)
	b.x = G.W / 2 + 34 * sin(b.age * 0.75)
	b.y = BOSS_Y + 5 * sin(b.age * 1.3)
	if w.over then return end
	local v = 78 + 22 * Hard(w)
	b.fire = b.fire - STEP
	if b.fire <= 0 then
		b.turn = b.turn + 1
		if b.phase == 1 then
			b.fire, b.burst, b.next = 1.9, 5, 0
			local dx, dy = w.x - b.x, max(30, w.y - b.y - EYE)
			local d = sqrt(dx * dx + dy * dy)
			G.Bullet(w, b.x, b.y + EYE, dx * v / d, dy * v / d, "bigBullet")
		elseif b.phase == 2 then
			b.fire = 1.15
			for i = 0, 6 do -- abanico de 7, corrido medio hueco cada vez
				local a = 0.52 + (i + (b.turn % 2 - 0.5) * 0.5) * 0.349
				G.Bullet(w, b.x, b.y + EYE, cos(a) * v, sin(a) * v, "bigBullet")
			end
		else
			b.fire = 1.5
			for i = 1, 12 do -- anillo de 12, girando
				local a = (i + b.turn * 0.4) * 6.283 / 12
				G.Bullet(w, b.x, b.y + EYE, cos(a) * v, sin(a) * v, "blueBullet")
			end
			if b.turn % 2 == 0 then b.burst, b.next = 4, 0 end
		end
	end
	Columns(w, b, v)
	local shots = w.shots
	for j = shots.n, 1, -1 do
		local s = shots[j]
		local dx, dy = abs(s.x - b.x), s.y - b.y
		if (dx < 38 and abs(dy) < 40) or (dx < 68 and dy > -22 and dy < 22) then
			Part(w, "spark", s.x, s.y)
			Drop(shots, j)
			G.HurtBoss(w, 1)
			if b.state ~= "fight" then return end
		end
	end
	if abs(w.x - b.x) < 44 and abs(w.y - b.y) < 40 and w.safe <= 0 then PlayerHit(w) end
	if b.phase > 1 and w.rnd() < 0.1 * b.phase then Part(w, "smoke", b.x - 24 + w.rnd() * 8, b.y - 24, 0, -26) end
end

local function Boss(w)
	local b = w.boss
	if not b then
		if not w.over and BossDue(w) then G.StartBoss(w) end
		return
	end
	b.px, b.py = b.x, b.y
	b.age = b.age + STEP
	b.hit = max(0, b.hit - STEP)
	if b.state == "warning" then
		if b.age >= WARN then b.state, b.age = "enter", 0 end
	elseif b.state == "enter" then
		local k = min(1, b.age / ENTER)
		b.y = -60 + (BOSS_Y + 60) * (1 - (1 - k) ^ 3)
		if k >= 1 then b.state, b.age, b.fire = "fight", 0, 0.8 end
	elseif b.state == "fight" then
		BossFight(w, b)
	else
		b.y = b.y + 9 * STEP
		w.shake = max(w.shake, 0.25)
		b.fire = b.fire - STEP
		if b.fire <= 0 or b.fire > 0.12 then -- explosiones en cadena
			b.fire = 0.12
			local x, y = b.x - 56 + w.rnd() * 112, b.y - 34 + w.rnd() * 68
			Boom(w, w.rnd() < 0.5 and "boom" or "smallBoom", x, y)
			Scatter(w, "plank", 1, x, y, 90)
		end
		if b.age >= DYING then
			for i = -1, 1 do Boom(w, "boom", b.x + i * 36, b.y + (i % 2) * 18) end
			Part(w, "blast", b.x, b.y)
			Scatter(w, "plank", 14, b.x, b.y, 130)
			w.flash, w.shake = G.FLASH, 0.7
			w.boss, w.round, w.card, w.wave, w.balloon = nil, w.round + 1, G.CARD, G.CARD, 14
			w.nextBoss = w.t + BOSS_EVERY
			w.ev.win = true
		end
	end
end

-- Aterrizaje: cuenta los premios y deja solo el paisaje y al grifo, que se va
function G.Land(w)
	local r = { score = w.score, boss = w.downs > 0 and 2000 or 0, hearts = w.hearts * 500, left = w.hearts }
	r.total = r.score + r.boss + r.hearts
	w.score, w.landed, w.boss = r.total, true, nil
	w.safe, w.shake, w.flash, w.card = 0, 0, 0, 0
	for name in pairs(G.MAX) do w[name].n = 0 end
	return r
end

---------------------------------------------------------------------------
-- Oleadas
---------------------------------------------------------------------------
local function Wave(w)
	local d, rnd = Hard(w), w.rnd
	w.wave = 2.8 - 1.5 * d + rnd() * 0.8
	local kind, n = "gyro", 1 + floor(rnd() * (1.6 + 1.9 * d))
	if w.balloon <= 0 then kind, n = "balloon", 1
	elseif rnd() < 0.5 then kind, n = "harpy", 4 + floor(rnd() * 2) end
	if w.enemies.n + n > min(G.MAX.enemies, 7 + floor(9 * d)) then w.wave = 0.5 return end -- ya hay bastantes
	if kind == "balloon" then
		w.balloon = 20 - 9 * d
		G.Spawn(w, kind, 50 + rnd() * (G.W - 100), -32)
	elseif kind == "harpy" then
		local x = 56 + rnd() * (G.W - 112)
		for i = 1, n do G.Spawn(w, kind, x, -16 - i * 24) end -- en fila: hacen la misma ese
	else
		local lane = (G.W - 48) / n
		for i = 1, n do G.Spawn(w, kind, 24 + (i - 1 + 0.15 + rnd() * 0.7) * lane, -20 - rnd() * 30) end
	end
end

local function Aim(w, e, y, spread)
	local dx, dy = w.x - e.x, w.y - y
	local d = max(1, sqrt(dx * dx + dy * dy))
	local v = 72 + 48 * Hard(w)
	local vx, vy = dx * v / d, dy * v / d
	if spread then
		local c, s = cos(spread), sin(spread)
		vx, vy = vx * c - vy * s, vx * s + vy * c
	end
	G.Bullet(w, e.x, y, vx, vy)
end

local function MoveEnemy(w, e)
	local d = Hard(w)
	e.px, e.py = e.x, e.y
	e.age = e.age + STEP
	e.hit = max(0, e.hit - STEP)
	if e.kind == "harpy" then
		e.y = e.y + (88 + 34 * d) * STEP
		e.x = e.bx + 38 * sin(e.y / 34)
		return
	end
	-- no disparan desde fuera, ni a quien ya han dejado atrás
	local aims = not w.over and e.y > 4 and e.y < w.y - 40
	if aims then e.fire = e.fire - STEP end
	if e.kind == "gyro" then
		e.y = e.y + (54 + 26 * d) * STEP
		if aims and e.fire <= 0 then
			e.fire = 1.9 - 0.8 * d
			Aim(w, e, e.y + 12)
		end
	else
		e.y = e.y + 20 * STEP
		e.x = e.bx + 14 * sin(e.age * 0.9)
		if aims and e.fire <= 0 then
			e.fire = 2.1 - 0.6 * d
			for i = -1, 1 do Aim(w, e, e.y + 24, i * 0.34) end
		end
	end
end

local function Fight(w)
	w.safe, w.flash = max(0, w.safe - STEP), max(0, w.flash - STEP)
	w.shake, w.card = max(0, w.shake - STEP), max(0, w.card - STEP)
	Boss(w)
	if not w.boss and not w.over then
		w.wave, w.balloon = w.wave - STEP, w.balloon - STEP
		if w.wave <= 0 then Wave(w) end
	end

	-- disparos propios: la ráfaga sale entera o no sale
	local shots, enemies = w.shots, w.enemies
	for i = shots.n, 1, -1 do
		local s = shots[i]
		s.px, s.py = s.x, s.y
		s.x, s.y = s.x + s.vx * STEP, s.y - SHOT_V * STEP
		if s.y < -8 or s.x < -4 or s.x > G.W + 4 then Drop(shots, i) end
	end
	w.gun = w.gun - 1
	local gun = GUNS[w.power]
	if w.gun <= 0 and not w.over and shots.n + #gun <= shots.size then
		w.gun = gun.every
		for _, at in ipairs(gun) do
			Add(shots, w.x + at[1], w.y - 26 + at[2]).vx = at[3]
		end
	end

	for i = enemies.n, 1, -1 do
		local e = enemies[i]
		local k = KIND[e.kind]
		if e.hp > 0 then
			MoveEnemy(w, e)
			for j = shots.n, 1, -1 do
				local s = shots[j]
				if e.hp > 0 and e.y > -k.hh and abs(s.x - e.x) < k.hw + 2 and abs(s.y - e.y) < k.hh + 5 then
					Part(w, "spark", s.x, s.y - 4)
					Drop(shots, j)
					G.Hurt(w, e, 1)
				end
			end
			if e.hp > 0 and abs(e.x - w.x) < k.hw * 0.7 + 3 and abs(e.y - w.y) < k.hh * 0.7 + 3 and w.safe <= 0 and not w.over then
				PlayerHit(w)
				G.Hurt(w, e, 5)
			end
		end
		if e.hp <= 0 or e.y > G.H + 34 then Drop(enemies, i) end
	end

	local bullets = w.bullets
	local hit = false
	for i = bullets.n, 1, -1 do
		local b = bullets[i]
		b.px, b.py = b.x, b.y
		b.x, b.y = b.x + b.vx * STEP, b.y + b.vy * STEP
		if b.x < -6 or b.x > G.W + 6 or b.y < -6 or b.y > G.H + 6 then Drop(bullets, i)
		-- 6×6 en el centro del grifo, más el corazón de la bala
		elseif abs(b.x - w.x) < 5 and abs(b.y - w.y) < 5 then hit = true end
	end
	if hit then PlayerHit(w) end

	local items = w.items
	for i = items.n, 1, -1 do
		local it = items[i]
		it.px, it.py = it.x, it.y
		it.y = it.y + 42 * STEP
		if not w.over and abs(it.x - w.x) < 24 and abs(it.y - w.y) < 24 then
			Take(w, it.kind, it.x, it.y)
			Drop(items, i)
		elseif it.y > G.H + 10 then Drop(items, i) end
	end

	local booms = w.booms
	for i = booms.n, 1, -1 do
		local b = booms[i]
		b.age = b.age + STEP
		if b.age >= BOOM_LEN[b.kind] then Drop(booms, i) end
	end
	local parts = w.parts
	for i = parts.n, 1, -1 do
		local p = parts[i]
		p.px, p.py, p.age = p.x, p.y, p.age + STEP
		p.x, p.y = p.x + p.vx * STEP, p.y + p.vy * STEP
		if p.age >= G.PART_LEN[p.kind] then Drop(parts, i) end
	end
	local pops = w.pops
	for i = pops.n, 1, -1 do
		local p = pops[i]
		p.py, p.age = p.y, p.age + STEP
		p.y = p.y - 22 * STEP
		if p.age >= G.POP_LEN then Drop(pops, i) end
	end
end

-- ¿Se ve el fogonazo? (los tres pasos después de cada ráfaga)
function G.Fires(w)
	return w.rnd ~= nil and not w.over and not w.landed and w.gun > GUNS[w.power].every - 3
end

function G.BoomFrame(b) return floor(b.age * BOOM_FPS) + 1 end

-- input: { dx, dy } con teclas (-1, 0, 1) o { tx, ty } a donde apunta el ratón
function G.Step(w, input)
	w.px, w.py, w.pscroll = w.x, w.y, w.scroll
	w.t = w.t + STEP
	w.scroll = w.scroll + G.SCROLL * STEP
	if w.rnd and not w.landed then Fight(w) end
	local dx, dy, far
	if w.over then
		dx, dy, far = 0, 0, 1
	elseif input.tx then
		dx, dy = input.tx - w.x, input.ty - w.y
		far = MOUSE_V * STEP
	else
		dx, dy = (input.dx or 0) * 1000, (input.dy or 0) * 1000
		far = KEY_V * STEP
	end
	local d = sqrt(dx * dx + dy * dy)
	if d > far then dx, dy = dx * far / d, dy * far / d end
	if w.landed then
		w.away = (w.away or -40) + 160 * STEP -- coge carrerilla y se va por arriba
		w.y = max(-60, w.y - w.away * STEP)
	else
		w.x = max(G.MX, min(G.W - G.MX, w.x + dx))
		w.y = max(G.MY, min(G.H - G.MY, w.y + dy))
	end
	-- cuánto se inclina, de -1 a 1, para el dibujo del giro
	w.lean = w.lean + (max(-1, min(1, (w.x - w.px) / (KEY_V * STEP))) - w.lean) * 0.2
	for _, c in ipairs(w.clouds) do
		c.py = c.y
		c.y = c.y + c.v * STEP
		if c.y > G.H then
			c.y = CLOUD_TOP
			c.py = c.y
			-- otro sitio a lo ancho, sin azar: basta con que no se repita enseguida
			c.x = (c.x + 131) % (G.W + 40) - 60
		end
	end
end

function G.Advance(w, dt, input)
	w.acc = w.acc + min(dt, MAX_DT)
	while w.acc >= STEP do
		w.acc = w.acc - STEP
		G.Step(w, input)
	end
end

-- Posición a dibujar de t[k], entre el paso anterior (t["p" .. k]) y el actual
function G.Lerp(w, from, to) return from + (to - from) * w.acc / STEP end
function G.At(w, k) return G.Lerp(w, w["p" .. k], w[k]) end

-- Cuánto se corre el suelo a lo ancho según dónde está el grifo
function G.Pan(x) return PAN * (x - G.MX) / (G.W - 2 * G.MX) end

-- Dibujo del aleteo (1 a 4)
function G.Flap(w) return floor(w.t * FLAP) % 4 + 1 end
