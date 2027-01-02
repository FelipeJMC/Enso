-- Enso · PILA: la mina goblin, una pestaña del arcade
--
-- Aquí van el dibujo y los mandos; las reglas están en PilaCore.lua, la pantalla
-- común en ArcadeScreen.lua y el sitio de cada dibujo, en ArcadeArt.lua (lo
-- genera tools/arcade/gen.py).

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local G, ART, FX, S = ns.PilaCore, ns.ArcadeArt, ns.GrifoArt, ns.ArcadeScreen
local P = ns.ArcadePool
local AR = HUI.modules.Arcade

local floor, max, min, sin, ipairs, random = math.floor, math.max, math.min, math.sin, ipairs, math.random
local Show, Hide, Anim, Label = S.Show, S.Hide, S.Anim, S.Label
local Sprite, Sprites = S.Sprite, S.Sprites

local Pila = S.Mix({ key = "pila", name = "PILA", logoName = "pila", record = "mina",
	dark = 0.72, cardX = G.X + G.NX * G.CELL / 2 })

local BIG, CS = 6, G.CELL -- bloques de la carga más grande
local SIDE_X = 188        -- centro de los recuadros
local NEXT_Y, KEPT_Y = { 67, 87, 106 }, 150
local BLOCK, MINI = {}, { t = ART.tntMini[1] }
for _, s in ipairs(G.SHAPES) do BLOCK[s.m], MINI[s.m] = ART["block_" .. s.m][1], ART["mini_" .. s.m][1] end

---------------------------------------------------------------------------
-- Pantalla
---------------------------------------------------------------------------
function Pila:Create(layer, scr)
	local hud = self:Above(layer, scr)
	self.mine = Sprite(layer, "BACKGROUND", 0)
	self.mine:SetPoint("TOPLEFT")
	Show(self.mine, ART.floor[4])
	self.lantern = Sprite(layer, "BORDER", 0)
	self.lantern:SetPoint("TOPLEFT", 142, -38)
	self.goblin = Sprite(layer, "BORDER", 1)
	self.cart = Sprite(layer, "BORDER", 2)
	self.cells = Sprites(layer, G.NX * G.NY, "ARTWORK", 0)
	self.ghosts = Sprites(layer, BIG, "ARTWORK", 1)
	for _, t in ipairs(self.ghosts) do t:SetVertexColor(1, 0.88, 0.5) end
	self.piece = Sprites(layer, BIG, "ARTWORK", 2)
	self.bars, self.edges = {}, {}
	for i = 1, 3 do
		self.edges[i] = S.Fill(layer, 0, 1, 0.69, 0.25)
		self.bars[i] = S.Fill(layer, 1, 1, 0.97, 0.85)
	end
	self.alarm = S.Fill(layer, 0, 0.9, 0.05, 0.05)
	self.alarm:SetPoint("TOPLEFT", G.X, -G.Y)
	self.alarm:SetSize(G.NX * CS, G.NY * CS)
	self.next = {}
	for i = 1, 3 do self.next[i] = Sprites(layer, BIG, "ARTWORK", 0) end
	self.kept = Sprites(layer, BIG, "ARTWORK", 0)
	self.booms = S.GrifoSprites(layer, G.MAX.parts, "OVERLAY", 3)
	self.parts = Sprites(layer, G.MAX.parts, "OVERLAY", 2)
	self.pops = {}
	for i = 1, G.MAX.pops do self.pops[i] = Label(layer, 16, 0, 0, 0.5, S.GOLD) end

	Label(layer, 8, SIDE_X, 44, 0.5, S.CORAL):Set(L["SIGUE"])
	Label(layer, 8, SIDE_X, 124, 0.5, S.CORAL):Set(L["GUARDA"])
	self.stats = {}
	for i, name in ipairs({ L["NIVEL"], L["FILAS"], L["RACHA"] }) do
		Label(layer, 6, 160, 162 + i * 12, 0, S.CORAL):Set(name)
		self.stats[i] = Label(layer, 4, 217, 162 + i * 12, 1, S.WHITE)
	end
	self.logo = Sprite(hud, "OVERLAY", 6)
	self:CreateHUD(hud, 6, { L["MOVER: FLECHAS O WASD"], L["GIRAR: ARRIBA   SOLTAR: ESPACIO"], L["GUARDAR: C   PAUSA: P"] })
end

---------------------------------------------------------------------------
-- Mandos y partida
---------------------------------------------------------------------------
local SIDE = { LEFT = -1, A = -1, RIGHT = 1, D = 1 }
function Pila:Key(k)
	local w = self.world
	if SIDE[k] then
		if self:Press(k) then G.Side(w, SIDE[k]) end
	elseif k == "UP" or k == "W" or k == "X" then
		if self:Press(k) then G.Rotate(w) end
	elseif k == "DOWN" or k == "S" then self:Press(k)
	elseif k == "SPACE" then
		if self:Press(k) then G.Drop(w) end
	elseif k == "C" then
		if self:Press(k) then G.Hold(w) end
	else return false end
	return true
end

-- Al soltar un lado se para, o sigue hacia el otro si también está pulsado
function Pila:Steer(w)
	local left, right = self:Down("LEFT") or self:Down("A"), self:Down("RIGHT") or self:Down("D")
	if w.side < 0 and not left or w.side > 0 and not right then G.Side(w, left and -1 or right and 1 or 0) end
	w.soft = self:Down("DOWN") or self:Down("S")
end

function Pila:Reset()
	self.world, self.score, self.result = G.New(random), 0, nil
	self:Release()
end

function Pila:Land()
	local r = G.Land(self.world)
	self:SetResult(r.total, { L["PUNTOS"] .. "  " .. r.score, L["VAGONETAS"] .. " " .. r.carts .. "  +" .. r.cartPts,
		L["FILAS"] .. " " .. r.rows .. "  +" .. r.rowPts, L["TOTAL"] .. "  " .. r.total })
end

local SOUNDS = { turn = "arcade_turn", hold = "arcade_turn", land = "arcade_land", rows = "arcade_row",
	blast = "grifo_boom", cart = "grifo_win" }

function Pila:Frame(dt, state)
	if not self.screen then return end
	if not self.world or state == "idle" and self.world.rnd then self.world = G.New() end
	local w = self.world
	if state == "play" then
		self:CheckKeys()
		self:Steer(w)
		G.Step(w, dt)
		self.score = w.score
		if w.ev.rows or w.ev.blast then w.ev.land = nil end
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
local function Block(m) return m == "t" and Anim(ART.tnt, w.t, 8) or BLOCK[m] end

function Pila:DrawBoard()
	local sink = w.sink / G.SINK
	local move = sink > 0 or self.sinking or not self.placed
	self.sinking, self.placed = sink > 0, true
	local off = w.clear > 0 and floor(w.clear * 20) % 2 == 0 -- lo que vuela la dinamita parpadea
	for y = 1, G.NY do
		local dy = move and (w.sunk[y] or 0) * CS * sink or 0
		for x = 1, G.NX do
			local t, m = self.cells[(y - 1) * G.NX + x], w.board[y][x]
			if move then t:SetPoint("TOPLEFT", G.X + (x - 1) * CS, -floor(G.Y + (y - 1) * CS - dy)) end
			if m and not (off and w.gone[y * 100 + x]) then Show(t, Block(m)) else Hide(t) end
		end
	end
	-- filas llenas: una barra clara que se abre desde el centro
	local n = 0
	for y = 1, w.clear > 0 and G.NY or 0 do
		if w.full[y] and n < 3 then
			n = n + 1
			local half = max(1, floor(G.NX * CS / 2 * min(1, (1 - w.clear / G.CLEAR) * 1.8)))
			local bar, edge, mid = self.bars[n], self.edges[n], G.X + G.NX * CS / 2
			bar:SetPoint("TOPLEFT", mid - half, -(G.Y + (y - 1) * CS + 1)) bar:SetSize(half * 2, CS - 2) bar:Show()
			edge:SetPoint("TOPLEFT", mid - half, -(G.Y + (y - 1) * CS)) edge:SetSize(half * 2, CS) edge:Show()
		end
	end
	for i = n + 1, 3 do self.bars[i]:Hide() self.edges[i]:Hide() end
end

-- La carga se desliza hasta su casilla en vez de saltar
function Pila:DrawPiece(dt)
	local p = w.piece
	if p and p ~= self.was then
		-- girada sigue donde iba; una nueva sale ya en su sitio
		if not self.was or self.wasY and w.y < self.wasY - 1 or self.wasGone then self.vx, self.vy = w.x, w.y end
		self.was = p
	end
	self.wasGone, self.wasY = not p, w.y
	if p then
		local k = min(1, dt * 28)
		self.vx, self.vy = self.vx + (w.x - self.vx) * k, self.vy + (w.y - self.vy) * k
	end
	local low = p and G.Floor(w)
	for i = 1, BIG do
		local c, t, g = p and p[i], self.piece[i], self.ghosts[i]
		if c then
			local x, y = G.Pixel(self.vx + c[1], self.vy + c[2])
			Put(t, Block(c[3]), x, y)
			if low > w.y then Put(g, ART.ghost[1], G.Pixel(w.x + c[1], low + c[2])) else Hide(g) end
		else Hide(t) Hide(g) end
	end
end

-- Una carga en pequeño, centrada en los recuadros
local function Small(textures, p, y)
	if textures.p == p then return end
	textures.p = p
	local wide, tall = 0, 9
	local top = 9
	for _, c in ipairs(p or {}) do wide, top = max(wide, c[1] + 1), min(top, c[2]) end
	tall = 0
	for _, c in ipairs(p or {}) do tall = max(tall, c[2] - top + 1) end
	for i, t in ipairs(textures) do
		local c = p and p[i]
		if c then
			Show(t, MINI[c[3]])
			t:SetPoint("TOPLEFT", SIDE_X - floor(wide * 9 / 2) + c[1] * 9, -(y - floor(tall * 9 / 2) + (c[2] - top) * 9))
		else Hide(t) end
	end
end

-- La luz de la mina cambia con cada vagoneta
local LIGHT = { { 1, 1, 1 }, { 0.72, 0.9, 1 }, { 1, 0.8, 0.7 }, { 0.8, 1, 0.82 }, { 0.95, 0.75, 1 } }
function Pila:Light()
	local now = self.light
	if not now then now = { 1, 1, 1 } self.light = now end
	local want = LIGHT[(w.level - 1) % #LIGHT + 1]
	for i = 1, 3 do now[i] = now[i] + max(-0.01, min(0.01, want[i] - now[i])) end
	self.mine:SetVertexColor(now[1], now[2], now[3])
end

function Pila:DrawMiner()
	local joy, fear = w.joy > 0, w.high <= 5
	local pose = joy and ART.goblinJoy or fear and ART.goblinFear or ART.goblin
	local jump = joy and floor(3 * max(0, sin(w.t * 14))) or 0
	Show(self.goblin, Anim(pose, w.t, joy and 8 or fear and 10 or 2))
	self.goblin:SetPoint("TOPLEFT", 149, -(232 - jump))
	-- llena sale por la derecha y vuelve vacía
	local fill, x = w.rows % G.CART, 184
	if w.leave > 0 then
		local k = 1 - w.leave / G.LEAVE
		if k < 0.5 then fill, x = G.CART, x + k * k * 4 * 48 else x = x + (1 - k) * 2 * 48 end
	end
	Show(self.cart, ART.cart[fill + 1])
	self.cart:SetPoint("TOPLEFT", floor(x), -246)
	Show(self.lantern, Anim(ART.lantern, w.t, 3))
end

local BITS, NAMES = {}, { "", L["DOBLE"] .. " ", L["TRIPLE"] .. " " }
for _, s in ipairs(G.SHAPES) do BITS["bit_" .. s.m] = ART["bit_" .. s.m] end
BITS.dust = ART.dust

function Pila:Draw(dt)
	w, z, layer = self.world, self.zoom, self.layer
	self:Shake(w)
	self:Light()
	self:DrawBoard()
	self:DrawPiece(dt)
	self:DrawMiner()
	for i = 1, 3 do Small(self.next[i], w.next and w.next[i], NEXT_Y[i]) end
	Small(self.kept, w.kept, KEPT_Y)
	local fear = w.high <= 5 and not w.over
	self.alarm:SetShown(fear)
	if fear then self.alarm:SetAlpha(0.08 + 0.06 * sin(w.t * 6)) end
	for i, t in ipairs(self.parts) do
		local p, b = w.parts[i], self.booms[i]
		if i > w.parts.n then Hide(t) Hide(b)
		elseif p.kind == "boom" then Hide(t) Put(b, FX.boom[P.Frame(p, #FX.boom)], p.x, p.y)
		else Hide(b) Put(t, BITS[p.kind][P.Frame(p, #BITS[p.kind])], p.x, p.y) end
	end
	for i, l in ipairs(self.pops) do
		local p = w.pops[i]
		if i <= w.pops.n then
			l:Set((NAMES[p.kind] or "") .. p.text)
			l:At(floor(p.x), floor(p.y))
		else l:Set("") end
	end
end

function Pila:DrawHUD(state)
	local game = w.rnd ~= nil
	self.stats[1]:Set(game and tostring(w.level) or "")
	self.stats[2]:Set(game and tostring(w.rows) or "")
	self.stats[3]:Set(game and tostring(w.streak) or "")
	self:DrawScore(w.score, game)
	local card, sub
	if game and w.card > 0 then
		card = L["NIVEL"] .. " " .. w.level
		sub = w.level == 1 and L["LLENA LA VAGONETA"] or L["¡VAGONETA LLENA!"]
	end
	self:DrawState(state, card, sub)
end

AR:AddGame("pila", Pila)
