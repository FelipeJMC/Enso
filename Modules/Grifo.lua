-- Enso · GRIFO: juego de naves visto desde arriba, una pestaña del arcade
--
-- Aquí van el dibujo y los mandos; las reglas están en GrifoCore.lua, la pantalla
-- común en ArcadeScreen.lua y el sitio de cada dibujo en la hoja, en GrifoArt.lua
-- (lo genera tools/grifo/gen.py).

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local G, ART, S = ns.GrifoCore, ns.GrifoArt, ns.ArcadeScreen
local AR = HUI.modules.Arcade

local floor, max, min, sin, pairs, ipairs, random = math.floor, math.max, math.min, math.sin, pairs, ipairs, math.random
local Show, Hide, Anim, Label, Fill = S.Show, S.Hide, S.Anim, S.Label, S.Fill
local Sprite, Sprites = S.GrifoSprite, S.GrifoSprites
local WHITE, GOLD, DIRS = S.WHITE, S.GOLD, S.DIRS

local Grifo = S.Mix({ key = "grifo", name = "GRIFO", logoName = "logo", input = {} })

local BAR_X, BAR_W = 42, 140 -- barra de vida del jefe

function Grifo:Create(layer)
	self.ground = S.Pixel(layer:CreateTexture(nil, "BACKGROUND"), "Grifo\\ground.tga", "REPEAT")
	self.ground:SetAllPoints(layer)
	-- de abajo arriba: sombras, nubes, objetos, enemigos y jefe, disparos,
	-- grifo, explosiones y adornos, balas (siempre a la vista), destello
	self.shadow = Sprite(layer, "BORDER", 0)
	self.shadows = Sprites(layer, G.MAX.enemies, "BORDER", 0)
	self.bossShadow = Sprite(layer, "BORDER", 0)
	self.clouds = Sprites(layer, #ART.cloud, "ARTWORK", 0)
	self.items = Sprites(layer, G.MAX.items, "ARTWORK", 1)
	self.enemies = Sprites(layer, G.MAX.enemies, "ARTWORK", 2)
	self.boss = Sprite(layer, "ARTWORK", 3)
	self.bossHit = Sprite(layer, "ARTWORK", 4)
	self.bossHit:SetAlpha(0.35)
	self.flames = Sprites(layer, 3, "ARTWORK", 5)
	self.shots = Sprites(layer, G.MAX.shots, "ARTWORK", 6)
	self.griffin = Sprite(layer, "OVERLAY", 0)
	self.muzzle = Sprites(layer, 2, "OVERLAY", 1)
	self.bubble = Sprite(layer, "OVERLAY", 1)
	self.booms = Sprites(layer, G.MAX.booms, "OVERLAY", 2)
	self.parts = Sprites(layer, G.MAX.parts, "OVERLAY", 2)
	self.bullets = Sprites(layer, G.MAX.bullets, "OVERLAY", 3)
	self.flash = Fill(layer, 4, 1, 0.95, 0.85)
	self.flash:SetAllPoints(layer)
	self.alarm = Fill(layer, 4, 0.9, 0.05, 0.05)
	self.alarm:SetAllPoints(layer)

	-- marcadores
	self.hearts = Sprites(layer, G.HEARTS, "OVERLAY", 6)
	self.bombIcons = Sprites(layer, G.BOMBS, "OVERLAY", 6)
	for i, t in ipairs(self.hearts) do t:SetPoint("TOPLEFT", layer, "TOPLEFT", 4 + (i - 1) * 12, -(G.H - 13)) end
	for i, t in ipairs(self.bombIcons) do t:SetPoint("TOPLEFT", layer, "TOPLEFT", G.W - 2 - i * 11, -(G.H - 13)) end
	self.pops = {}
	for i = 1, G.MAX.pops do self.pops[i] = Label(layer, 10, 0, 0, 0.5, GOLD) end

	-- vida del jefe: marco, fondo, barra, brillo y las marcas de sus fases
	self.bar = { Fill(layer, 5, 0.06, 0.04, 0.1), Fill(layer, 6, 0.25, 0.08, 0.12), Fill(layer, 7, 0.91, 0.28, 0.23), Fill(layer, 7, 1, 0.7, 0.5) }
	self.bar[1]:SetPoint("TOPLEFT", layer, "TOPLEFT", BAR_X - 1, -23)
	self.bar[1]:SetSize(BAR_W + 2, 7)
	self.bar[2]:SetPoint("TOPLEFT", layer, "TOPLEFT", BAR_X, -24)
	self.bar[2]:SetSize(BAR_W, 5)
	self.bar[3]:SetPoint("TOPLEFT", layer, "TOPLEFT", BAR_X, -24)
	self.bar[4]:SetPoint("TOPLEFT", layer, "TOPLEFT", BAR_X, -24)
	self.marks = {}
	for i, at in ipairs({ G.BOSS_2, G.BOSS_3 }) do
		self.marks[i] = Fill(layer, 7, 0.06, 0.04, 0.1)
		self.marks[i]:SetPoint("TOPLEFT", layer, "TOPLEFT", BAR_X + floor(BAR_W * at), -24)
		self.marks[i]:SetSize(1, 5)
	end

	-- rótulos grandes: aviso del jefe, rondas, portada, pausa y resultado
	self.hazard = Sprites(layer, 6, "OVERLAY", 6)
	self.warning = Label(layer, 10, G.W / 2, 112, 0.5, GOLD, 3)
	self.logo = Sprite(layer, "OVERLAY", 6)
	self:CreateHUD(layer, 6, { L["MOVER: FLECHAS, WASD O RATÓN"], L["BOMBA: ESPACIO O CLIC"], L["PAUSA: P   CERRAR: ESC"] })
end

---------------------------------------------------------------------------
-- Mandos: teclas o ratón, manda lo último que se usó
---------------------------------------------------------------------------
function Grifo:Key(k)
	if DIRS[k] then
		self:Press(k)
		self.mouse = false
		return true
	elseif k == "SPACE" then
		if self:Press(k) then self:Bomb() end -- una bomba por pulsación
		return true
	end
	return false
end

function Grifo:Bomb() G.Bomb(self.world) end

function Grifo:ReadInput()
	local held, input = self.held, self.input
	self:CheckKeys()
	local dx, dy = 0, 0
	for k in pairs(held) do
		local d = DIRS[k]
		if d then dx, dy = dx + d[1], dy + d[2] end
	end
	input.dx, input.dy = max(-1, min(1, dx)), max(-1, min(1, dy))

	local cx, cy = GetCursorPosition()
	if cx ~= self.cx or cy ~= self.cy then
		local s = self.screen
		local e = s:GetEffectiveScale()
		local x, y = cx / e - (s:GetLeft() or 0), (s:GetTop() or 0) - cy / e
		if x >= 0 and x <= G.W and y >= 0 and y <= G.H then
			if self.cx then self.mouse = true end
			self.tx, self.ty = x, y
		end
		self.cx, self.cy = cx, cy
	end
	input.tx, input.ty = self.mouse and self.tx or nil, self.mouse and self.ty or nil
	return input
end

---------------------------------------------------------------------------
-- Partida
---------------------------------------------------------------------------
function Grifo:Reset()
	local old = self.world
	self.world, self.score, self.result = G.New(random), 0, nil
	if old then -- el suelo sigue donde estaba: empezar no da un salto
		self.world.scroll, self.world.pscroll, self.world.clouds = old.scroll, old.scroll, old.clouds
	end
	self.mouse, self.cx, self.cy = false, nil, nil
	self:Release()
end

-- El vuelo terminó con la partida en marcha: cuenta los premios
function Grifo:Land()
	local r = G.Land(self.world)
	self:SetResult(r.total, { L["PUNTOS"] .. "  " .. r.score, L["DIRIGIBLE"] .. "  +" .. r.boss,
		L["CORAZONES"] .. " " .. r.left .. "  +" .. r.hearts, L["TOTAL"] .. "  " .. r.total })
end

local SOUNDS = {}
for _, name in ipairs({ "boom", "hit", "up", "coin", "bomb", "warning", "win" }) do SOUNDS[name] = "grifo_" .. name end

local STILL, DEMO = {}, {}
-- Cada fotograma: antes de empezar y al acabar el mundo sigue; en pausa, nada.
-- left: segundos que faltan de vuelo, o nil si no se sabe
function Grifo:Frame(dt, state, left)
	if not self.screen then return end
	self.world = self.world or G.New()
	local w = self.world
	if state == "play" then
		w.left = left
		G.Advance(w, dt, self:ReadInput())
		self.score = w.score
		-- muchas explosiones a la vez suenan como una
		if w.ev.boom then
			if GetTime() - (self.boomAt or 0) > 0.09 then self.boomAt = GetTime() else w.ev.boom = nil end
		end
		self:Play(w.ev, SOUNDS)
		if w.over then AR:GameOver() end
	elseif state == "idle" then
		DEMO.tx, DEMO.ty = G.W / 2 + 46 * sin(w.t * 0.9), 226 + 8 * sin(w.t * 1.7)
		G.Advance(w, dt, DEMO)
	elseif state ~= "pause" then
		G.Advance(w, dt, STILL)
	end
	self:Draw()
	self:DrawHUD(AR.state)
end

local ENEMY = {
	harpy = { ART.harpy, ART.harpyHit, ART.harpyShadow[1], 8 },
	gyro = { ART.gyro, ART.gyroHit, ART.gyroShadow[1], 16 },
	balloon = { ART.balloon, ART.balloonHit, ART.balloonShadow[1], 4 },
}

-- El mundo, el aumento y la capa del fotograma que se dibuja
local w, z, layer
local shakeX, shakeY = 0, 0

-- Centrado en x, y; en píxeles enteros del monitor
local function Put(t, at, x, y)
	S.Put(t, layer, z, at, x + shakeX, y + shakeY)
end

-- Pinta los que están en juego y esconde el resto
local function List(textures, pool, draw)
	for i = 1, #textures do
		local o = pool[i]
		if i <= pool.n then draw(textures[i], o, G.Lerp(w, o.px, o.x), G.Lerp(w, o.py, o.y)) else Hide(textures[i]) end
	end
end

local function DrawEnemy(t, e, x, y)
	local a = ENEMY[e.kind]
	Put(t, Anim(e.hit > 0 and a[2] or a[1], w.t, a[4]), x, y)
end
local function DrawShadow(t, e, x, y) Put(t, ENEMY[e.kind][3], x + 18, y + 30) end
local function DrawShot(t, _, x, y) Put(t, ART.shot[1], x, y) end
local function DrawBullet(t, b, x, y) Put(t, Anim(ART[b.kind], w.t, 10), x, y) end
local function DrawItem(t, it, x, y) Put(t, Anim(ART[it.kind], w.t, 8), x, y) end
local function DrawBoom(t, b, x, y)
	local frames = ART[b.kind]
	Put(t, frames[min(#frames, G.BoomFrame(b))], x, y)
end

-- Una onda doble (bomba, jefe) es la misma a doble tamaño
local function DrawPart(t, p, x, y)
	local frames = ART[p.kind == "blast" and "ring" or p.kind]
	local zoom = p.kind == "blast" and 2 or 1
	if t.zoom ~= zoom then t.zoom, t.at = zoom, nil end
	local k = p.age / G.PART_LEN[p.kind]
	if p.kind == "plank" or p.kind == "plume" then k = p.age * 9 % #frames / #frames end -- dan vueltas
	Put(t, frames[min(#frames, floor(k * #frames) + 1)], x, y)
end

-- La luz cambia con la partida: de día, al atardecer cuando llega el jefe, de
-- noche con el siguiente
local LIGHT = { { 1, 1, 1 }, { 1, 0.8, 0.66 }, { 0.56, 0.62, 0.92 } }
function Grifo:Light(boss)
	local now = self.light
	if not now then now = { 1, 1, 1 } self.light = now end
	local want = LIGHT[(w.round - 1 + (boss and 1 or 0)) % #LIGHT + 1]
	for i = 1, 3 do now[i] = now[i] + max(-0.004, min(0.004, want[i] - now[i])) end
	self.ground:SetVertexColor(now[1], now[2], now[3])
	for _, t in ipairs(self.clouds) do t:SetVertexColor(now[1], now[2], now[3]) end
end

local FLAMES = { { -24, -14, 2 }, { 27, 4, 3 }, { -52, 2, 3 } } -- x, y y desde qué fase

function Grifo:Draw()
	w, z, layer = self.world, self.zoom, self.layer
	local amp = min(3, w.shake * 8)
	shakeX, shakeY = floor(sin(w.t * 71) * amp + 0.5), floor(sin(w.t * 53) * amp + 0.5)

	local x, y = G.At(w, "x"), G.At(w, "y")
	local pan = floor(G.Pan(x) * z + 0.5) / z
	local left = max(0, min(ART.groundW - G.W, pan - shakeX))
	local top = (-floor(G.At(w, "scroll") * z + 0.5) / z - shakeY) % ART.groundH
	self.ground:SetTexCoord(left / ART.groundW, (left + G.W) / ART.groundW,
		top / ART.groundH, (top + G.H) / ART.groundH)
	self:Light(w.boss)
	for i, c in ipairs(w.clouds) do
		-- más cerca: se corren más que el suelo
		local at = ART.cloud[c.kind]
		Put(self.clouds[i], at, c.x + at[3] / 2 - pan * 1.4, G.Lerp(w, c.py, c.y) + at[4] / 2)
	end

	-- el grifo se inclina al girar y parpadea mientras está a salvo
	local flap = G.Flap(w)
	local body = w.lean < -0.45 and ART.griffinLeft or w.lean > 0.45 and ART.griffinRight or ART.griffin
	if w.over or (w.safe > 0 and floor(w.safe * 15) % 2 == 0) then Hide(self.griffin) else Put(self.griffin, body[flap], x, y) end
	if w.over then Hide(self.shadow) else Put(self.shadow, ART.griffinShadow[flap], x + 23, y + 30) end
	if w.shield and not w.over then Put(self.bubble, Anim(ART.bubble, w.t, 8), x, y) else Hide(self.bubble) end
	local fires = G.Fires(w)
	for i, t in ipairs(self.muzzle) do
		if fires then Put(t, Anim(ART.muzzle, w.t, 30), x - 15 + i * 10, y - 27) else Hide(t) end
	end

	local b = w.boss
	if b and b.state ~= "warning" then
		local bx, by = G.Lerp(w, b.px, b.x), G.Lerp(w, b.py, b.y)
		Put(self.bossShadow, ART.airshipShadow[1], bx + 26, by + 62)
		Put(self.boss, Anim(ART.airship, w.t, 12), bx, by)
		if b.hit > 0 then Put(self.bossHit, ART.airshipHit[1], bx, by) else Hide(self.bossHit) end
		for i, t in ipairs(self.flames) do
			local f = FLAMES[i]
			if b.phase >= f[3] then Put(t, Anim(ART.flame, w.t + i * 0.1, 10), bx + f[1], by + f[2] - 8) else Hide(t) end
		end
	else
		Hide(self.boss) Hide(self.bossHit) Hide(self.bossShadow)
		for _, t in ipairs(self.flames) do Hide(t) end
	end

	List(self.enemies, w.enemies, DrawEnemy)
	List(self.shadows, w.enemies, DrawShadow)
	List(self.shots, w.shots, DrawShot)
	List(self.bullets, w.bullets, DrawBullet)
	List(self.items, w.items, DrawItem)
	List(self.booms, w.booms, DrawBoom)
	List(self.parts, w.parts, DrawPart)
	if w.flash > 0 then self.flash:SetAlpha(w.flash / G.FLASH * 0.55) end
	self.flash:SetShown(w.flash > 0)
end

---------------------------------------------------------------------------
-- Marcadores y rótulos
---------------------------------------------------------------------------
local POP = { feather = L["MÁS DISPARO"], shield = L["ESCUDO"], bomb = L["BOMBA"] }

function Grifo:DrawHUD(state)
	local game = w.rnd ~= nil -- sin partida no hay marcadores
	local play = state == "play"
	for i, t in ipairs(self.hearts) do
		if game then Show(t, ART.heart[i <= w.hearts and 1 or 2]) else Hide(t) end
	end
	for i, t in ipairs(self.bombIcons) do
		if game and i <= w.bombs then Show(t, ART.bombIcon[1]) else Hide(t) end
	end
	self:DrawScore(w.score, game)
	for i, l in ipairs(self.pops) do
		local p = w.pops[i]
		if i <= w.pops.n then
			l:Set(POP[p.text] or p.text)
			l:At(floor(p.x), floor(G.Lerp(w, p.py, p.y)))
		else l:Set("") end
	end

	local b = w.boss
	local fight = b and (b.state == "fight" or b.state == "enter")
	for _, t in ipairs(self.bar) do t:SetShown(fight or false) end
	for _, t in ipairs(self.marks) do t:SetShown(fight or false) end
	if fight then
		-- al entrar se llena
		local full = b.state == "enter" and min(1, b.age / 2) or b.hp / b.max
		local wide = max(1, floor(BAR_W * full + 0.5))
		self.bar[3]:SetSize(wide, 5)
		self.bar[4]:SetSize(wide, 1)
	end

	-- aviso del jefe: franjas que corren y la pantalla en rojo, despacio
	local warn = b and b.state == "warning" and play
	self.alarm:SetShown(warn or false)
	if warn then self.alarm:SetAlpha(0.1 + 0.1 * sin(b.age * 8)) end
	local run = warn and floor(b.age * 40) % 16 or 0
	for i, t in ipairs(self.hazard) do
		if warn then
			local up = i <= 3
			Show(t, ART.hazard[1])
			t:SetPoint("TOPLEFT", layer, "TOPLEFT", (up and -16 + run or -run) + ((i - 1) % 3) * 128, up and -92 or -160)
		else Hide(t) end
	end
	self.warning:Set(warn and b.age % 0.75 < 0.55 and L["¡ALERTA!"] or "")

	-- rótulo de ronda, o lo que toque
	local card, sub = "", ""
	if warn then sub = L["SE ACERCA UN DIRIGIBLE"]
	elseif b and b.state == "dying" and play then card = L["¡DERRIBADO!"]
	elseif game and w.card > 0 and play then
		card, sub = L["RONDA"] .. " " .. w.round, w.round == 1 and L["EL RÍO DEL BOSQUE"] or L["VIENEN MÁS"]
	end
	self:DrawState(state, card, sub, warn and 144)
end

AR:AddGame("grifo", Grifo, true)
