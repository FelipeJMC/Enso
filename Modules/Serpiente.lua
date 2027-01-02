-- Enso · SERPIENTE: el templo perdido, una pestaña del arcade
--
-- Aquí van el dibujo y los mandos; las reglas están en SerpienteCore.lua, la
-- pantalla común en ArcadeScreen.lua y el sitio de cada dibujo, en ArcadeArt.lua
-- (lo genera tools/arcade/gen.py).

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local G, ART, FX, S = ns.SerpienteCore, ns.ArcadeArt, ns.GrifoArt, ns.ArcadeScreen
local P = ns.ArcadePool
local AR = HUI.modules.Arcade

local floor, max, min, sin, ipairs, random = math.floor, math.max, math.min, math.sin, ipairs, math.random
local Show, Hide, Anim, Label = S.Show, S.Hide, S.Anim, S.Label
local Sprite, Sprites = S.Sprite, S.Sprites

local Snake = S.Mix({ key = "snake", name = "SERPIENTE", logoName = "serpiente", record = "serpiente" })

local KEYS = { UP = G.UP, W = G.UP, DOWN = G.DOWN, S = G.DOWN, LEFT = G.LEFT, A = G.LEFT, RIGHT = G.RIGHT, D = G.RIGHT }
local GATE_X, GATE_Y = 93, 22

---------------------------------------------------------------------------
-- El cuerpo: un dibujo por casilla, según por dónde entra, por dónde sale y
-- cuánto ha avanzado (16 pasos de un píxel). Lados: 0 arriba, 1 derecha,
-- 2 abajo, 3 izquierda. Clases: 0 cuerpo, 1 cuello, 2 a 4 cola (2 la punta)
---------------------------------------------------------------------------
local TURN, tiles = {}, {}
do
	local n = 0
	for a = 0, 3 do
		TURN[a] = {}
		for b = 0, 3 do
			if (a + 2) % 4 ~= b then TURN[a][b] = n n = n + 1 end
		end
	end
end
local function Tile(kind, from, to, phase)
	local i = kind * 12 + (TURN[from][to] or TURN[from][from])
	local key = i * 16 + phase
	local at = tiles[key]
	if not at then
		local g = ART.snake
		at = { g.x + (floor(i / g.rows) * 16 + phase) * g.pitch, g.y + i % g.rows * g.pitch, 16, 16 }
		tiles[key] = at
	end
	return at
end
local function Side(from, to)
	if to[2] < from[2] then return 0 elseif to[1] > from[1] then return 1 elseif to[2] > from[2] then return 2 end
	return 3
end
local HEADS = { [0] = ART.headUp, ART.headRight, ART.headDown, ART.headLeft }

---------------------------------------------------------------------------
-- Pantalla
---------------------------------------------------------------------------
function Snake:Create(layer, scr)
	local hud = self:Above(layer, scr)
	self.floor = Sprite(layer, "BACKGROUND", 0)
	self.floor:SetPoint("TOPLEFT")
	-- de abajo arriba: piedras y vasijas, comida, sombra y cuerpo, columnas
	-- (tapan a quien pasa por detrás), cabeza, adornos
	local most = 0
	for _, rows in ipairs(G.MAPS) do most = max(most, select(2, table.concat(rows):gsub("[#Ccj~P]", ""))) end
	self.low = Sprites(layer, most, "BORDER", 0)
	self.gate = Sprite(layer, "BORDER", 1)
	self.gate:SetPoint("TOPLEFT", GATE_X, -GATE_Y)
	self.spots = Sprites(layer, G.MAX.items, "BORDER", 2)
	self.items = Sprites(layer, G.MAX.items, "BORDER", 3)
	self.arrow = Sprite(layer, "BORDER", 3)
	self.shadows = Sprites(layer, G.MAX_LEN + 1, "ARTWORK", 0)
	for _, t in ipairs(self.shadows) do t:SetVertexColor(0, 0, 0, 0.4) end
	self.body = Sprites(layer, G.MAX_LEN + 1, "ARTWORK", 1)
	self.head = Sprite(layer, "ARTWORK", 2)
	self.high = Sprites(layer, most, "ARTWORK", 3)
	self.lintel = Sprite(layer, "ARTWORK", 4)
	self.lintel:SetPoint("TOPLEFT", GATE_X, -GATE_Y)
	Show(self.lintel, ART.lintel[1])
	self.parts = Sprites(layer, G.MAX.parts, "OVERLAY", 0)
	self.sparks = S.GrifoSprites(layer, G.MAX.parts, "OVERLAY", 1)
	self.pops = {}
	for i = 1, G.MAX.pops do self.pops[i] = Label(layer, 12, 0, 0, 0.5, S.GOLD) end

	-- marcadores: corazones, racha, frutas que faltan y sala
	self.fade = S.Fill(hud, 0, 0.03, 0.02, 0.06)
	self.fade:SetAllPoints(hud)
	self.hearts = S.GrifoSprites(hud, G.HEARTS, "OVERLAY", 1)
	for i, t in ipairs(self.hearts) do t:SetPoint("TOPLEFT", 4 + (i - 1) * 12, -275) end
	self.combo = Label(hud, 2, 46, 276, 0, S.GOLD)
	self.comboBar = S.Fill(hud, 1, S.GOLD[1], S.GOLD[2], S.GOLD[3])
	self.comboBar:SetPoint("TOPLEFT", 62, -280)
	self.fruits = Sprites(hud, G.FRUITS, "OVERLAY", 1)
	for i, t in ipairs(self.fruits) do t:SetPoint("TOPLEFT", 78 + i * 10, -275) end
	self.room = Label(hud, 9, S.W - 5, 276, 1, S.WHITE)
	self.logo = Sprite(hud, "OVERLAY", 6)
	self:CreateHUD(hud, 6, { L["MOVER: FLECHAS O WASD"], L["CORRER: ESPACIO"], L["PAUSA: P   CERRAR: ESC"] })
end

---------------------------------------------------------------------------
-- Mandos y partida
---------------------------------------------------------------------------
function Snake:Key(k)
	if KEYS[k] then
		if self:Press(k) then G.Turn(self.world, KEYS[k]) end
		return true
	elseif k == "SPACE" then
		self:Press(k)
		return true
	end
	return false
end

function Snake:Reset()
	self.world, self.score, self.result = G.New(random), 0, nil
	self:Release()
end

function Snake:Land()
	local r = G.Land(self.world)
	self:SetResult(r.total, { L["PUNTOS"] .. "  " .. r.score, L["SALAS"] .. " " .. r.rooms .. "  +" .. r.roomPts,
		L["CORAZONES"] .. " " .. r.left .. "  +" .. r.hearts, L["TOTAL"] .. "  " .. r.total })
end

local SOUNDS = { eat = "arcade_eat", pear = "grifo_coin", up = "grifo_up", crash = "grifo_hit",
	jar = "arcade_jar", gate = "arcade_gate", room = "grifo_up" }

-- Cada fotograma: en la portada se mueve sola; en pausa, nada
function Snake:Frame(dt, state)
	if not self.screen then return end
	if not self.world or state == "idle" and not self.world.demo then self.world = G.New(random, true) end
	local w = self.world
	if state == "play" then
		self:CheckKeys()
		w.turbo = self:Down("SPACE")
		G.Step(w, dt)
		self.score = w.score
		self:Play(w.ev, SOUNDS)
		if w.over then AR:GameOver() end
	elseif state ~= "pause" then
		G.Step(w, dt)
	end
	self:Draw(dt)
	self:DrawHUD(AR.state)
end

---------------------------------------------------------------------------
-- Dibujo
---------------------------------------------------------------------------
local w, z, layer
local function Put(t, at, x, y) S.Put(t, layer, z, at, x, y) end

local function Color(t, r, g, b)
	if t.cr == r and t.cg == g and t.cb == b then return end
	t.cr, t.cg, t.cb = r, g, b
	t:SetVertexColor(r, g, b)
end

function Snake:DrawRoom()
	Show(self.floor, ART.floor[(w.room - 1) % 3 + 1])
	for i = 1, #self.low do
		local o, low, high = w.solid[i], self.low[i], self.high[i]
		local kind = o and w.map[o.y * 100 + o.x]
		local x, y = 0, 0
		if kind then x, y = G.X + (o.x - 1) * G.CELL, G.Y + (o.y - 1) * G.CELL end
		if kind == "C" then
			Show(high, ART.column[1])
			high:SetPoint("TOPLEFT", x - 1, -(y - 12))
		else Hide(high) end
		if kind == "#" then Show(low, ART.rock[1]) low:SetPoint("TOPLEFT", x - 1, -(y - 2))
		elseif kind == "c" then Show(low, ART.column[2]) low:SetPoint("TOPLEFT", x - 1, -(y - 12))
		elseif kind == "j" then Show(low, ART.jar[1]) low:SetPoint("TOPLEFT", x + 3, -(y + 2))
		elseif kind == "P" then Show(low, Anim(ART.pond, w.t, 2)) low:SetPoint("TOPLEFT", x, -y)
		else Hide(low) end
	end
end

function Snake:DrawSnake()
	local body, n, f = w.body, #w.body, min(1, w.f)
	local phase = floor((f + 0.5) % 1 * 16)
	local first = f >= 0.5 and 1 or 2             -- casilla en la que va la cabeza
	local last = w.gone and f < 0.5 and n + 1 or n -- y la punta de la cola
	local r, g, b = 1, 1, 1
	if w.safe > 0 and not w.over and floor(w.safe * 10) % 2 == 0 then r, g, b = 1, 0.55, 0.55 end
	for i, t in ipairs(self.body) do
		local s = self.shadows[i]
		local c = i >= first and i <= last and (i > n and w.gone or body[i])
		if c and c[2] <= G.NY and c[2] >= 0 then
			local behind = i >= n and w.gone or body[i + 1]
			local to = i > 1 and Side(c, body[i - 1])
			local from = behind and behind ~= c and Side(behind, c) or to
			local kind, p = 0, phase
			if i == first then kind = 1
			elseif last - i <= 2 then kind, p = 2 + last - i, w.gone and phase or 8 end -- al crecer la cola espera
			local at = Tile(kind, from, to or from, p)
			local x, y = G.Pixel(c[1], c[2])
			Put(t, at, x, y)
			Put(s, at, x + 3, y + 5)
			Color(t, r, g, b)
		else Hide(t) Hide(s) end
	end
	-- la cabeza va de una casilla a otra en línea recta
	local a, c = body[2], body[1]
	local x, y = G.Pixel(a[1] + (c[1] - a[1]) * f, a[2] + (c[2] - a[2]) * f)
	if y > G.Y + G.NY * G.CELL + 2 or y < G.Y - 20 then Hide(self.head) return end
	local mood = w.t % 2.4 < 0.35 and 2 or 1
	if w.bump > 0 or w.over then mood = 4
	else
		for i = 1, w.items.n do
			local it = w.items[i]
			if not w.arrived and it.cx == c[1] and it.cy == c[2] then mood = 3 end
		end
	end
	Put(self.head, HEADS[Side(a, c)][mood], x, y)
	Color(self.head, r, g, b)
end

local POP = { fire = L["¡PICANTE!"], open = L["¡ABIERTA!"] }
local GRIFO_PART = { spark = FX.spark }

function Snake:Draw(dt)
	w, z, layer = self.world, self.zoom, self.layer
	self:Shake(w)
	self:DrawRoom()
	self:DrawSnake()
	-- la reja sube y baja
	self.up = w.open and min(3, (self.up or 0) + dt * 9) or 0
	Show(self.gate, ART.gate[floor(self.up) + 1])
	if w.open and not w.leaving then Put(self.arrow, ART.arrow[1], 112, 50 + 2 * sin(w.t * 7)) else Hide(self.arrow) end
	for i, t in ipairs(self.items) do
		local it = w.items[i]
		local left = i <= w.items.n and (it.life or 99) - it.age
		if left and (left > 2 or floor(left * 8) % 2 == 0) then
			Put(t, ART[it.kind][1], it.x, it.y - floor(1.5 + 1.5 * sin(w.t * 5 + it.cx)))
			Put(self.spots[i], ART.spot[1], it.x + 1, it.y + 6)
		else Hide(t) Hide(self.spots[i]) end
	end
	for i, t in ipairs(self.parts) do
		local p, fx = w.parts[i], self.sparks[i]
		if i > w.parts.n then Hide(t) Hide(fx)
		elseif GRIFO_PART[p.kind] then Hide(t) Put(fx, GRIFO_PART[p.kind][P.Frame(p, 4)], p.x, p.y)
		else Hide(fx) Put(t, Anim(ART[p.kind], p.age, 10), p.x, p.y) end
	end
	for i, l in ipairs(self.pops) do
		local p = w.pops[i]
		if i <= w.pops.n then
			l:Set(POP[p.text] or p.text)
			l:Color(p.kind == "hot" and S.CORAL or S.GOLD)
			l:At(floor(p.x), floor(p.y))
		else l:Set("") end
	end
end

function Snake:DrawHUD(state)
	local game = not w.demo
	self.fade:SetShown(w.fade > 0)
	if w.fade > 0 then self.fade:SetAlpha(w.fade / G.FADE) end
	for i, t in ipairs(self.hearts) do
		if game then Show(t, FX.heart[i <= w.hearts and 1 or 2]) else Hide(t) end
	end
	for i, t in ipairs(self.fruits) do
		if game then Show(t, ART.fruit[i <= w.eaten and 1 or 2]) else Hide(t) end
	end
	local streak = game and w.combo > 1
	self.combo:Set(streak and "X" .. w.combo or "")
	self.comboBar:SetShown(streak)
	if streak then self.comboBar:SetSize(max(1, floor(18 * w.comboT / G.COMBO + 0.5)), 2) end
	if self.lastRoom ~= (game and w.room) then
		self.lastRoom = game and w.room
		self.room:Set(game and L["SALA"] .. " " .. w.room or "")
	end
	self:DrawScore(w.score, game)
	local card, sub
	if w.card > 0 then card, sub = L["SALA"] .. " " .. w.room, w.room == 1 and L["COME 8 FRUTAS Y SAL POR LA REJA"] or "" end
	self:DrawState(state, card, sub)
end

AR:AddGame("snake", Snake)
