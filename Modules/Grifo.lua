-- Enso · GRIFO: juego de naves visto desde arriba, otra pestaña del arcade
--
-- Aquí van el dibujo y los mandos; las reglas están en GrifoCore.lua y el sitio
-- de cada dibujo en la hoja, en GrifoArt.lua (lo genera tools/grifo/gen.py).
--
-- La pantalla mide 224×288 y se amplía por pasos enteros: cada píxel del juego
-- ocupa n×n píxeles del monitor. Por eso no hereda la escala de la interfaz y
-- todo se coloca en píxeles enteros del monitor.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local G, ART = ns.GrifoCore, ns.GrifoArt
local AR = HUI.modules.Arcade
local PATH = "Interface\\AddOns\\Enso\\Media\\Grifo\\"

local floor, max, min, sin, pairs, ipairs, random = math.floor, math.max, math.min, math.sin, pairs, ipairs, math.random

local Grifo = { key = "grifo", own = true, score = 0, held = {}, input = {} }

local BAR_X, BAR_W = 42, 140 -- barra de vida del jefe

local DIRS = {
	UP = { 0, -1 }, W = { 0, -1 }, DOWN = { 0, 1 }, S = { 0, 1 },
	LEFT = { -1, 0 }, A = { -1, 0 }, RIGHT = { 1, 0 }, D = { 1, 0 },
}

---------------------------------------------------------------------------
-- Tamaño: pasos enteros, del monitor de verdad
---------------------------------------------------------------------------
local function PhysH()
	local _, h = GetPhysicalScreenSize()
	return h and h > 0 and h or 768
end

function Grifo:Zoom()
	local z = HUI.db.arcade.zoom
	local h = PhysH()
	if type(z) ~= "number" then return G.Zoom(h) end
	-- que quepa aunque se eligiera en un monitor más grande
	return max(1, min(6, floor(h * 0.9 / G.H), floor(z)))
end

function Grifo:StepZoom(dir)
	HUI.db.arcade.zoom = self:Zoom() + dir
	HUI.db.arcade.zoom = self:Zoom()
end

-- Lo que ocupa, en unidades de la pantalla entera (768 de alto)
function Grifo:Size()
	local e = self:Zoom() * 768 / PhysH()
	return G.W * e, G.H * e
end

---------------------------------------------------------------------------
-- Pantalla (se crea la primera vez que se ve)
---------------------------------------------------------------------------
local function Pixel(t, file, wrap)
	t:SetTexture(PATH .. file, wrap, wrap, "NEAREST")
	if t.SetSnapToPixelGrid then
		t:SetSnapToPixelGrid(false)
		t:SetTexelSnappingBias(0)
	end
	return t
end

-- Pone un dibujo de la hoja y lo enseña; Hide lo quita
local function Show(t, at)
	if t.off then t.off = false t:Show() end
	if t.at == at then return end
	t.at = at
	local w, h, k = ART.sheetW, ART.sheetH, t.zoom or 1 -- zoom: doble o triple tamaño
	t:SetSize(at[3] * k, at[4] * k)
	t:SetTexCoord(at[1] / w, (at[1] + at[3]) / w, at[2] / h, (at[2] + at[4]) / h)
end

local function Hide(t)
	if not t.off then t.off = true t:Hide() end
end

local function Sprite(layer, drawLayer, sub)
	local t = Pixel(layer:CreateTexture(nil, drawLayer, nil, sub), "sprites.tga")
	t.off = true
	t:Hide()
	return t
end

local function Sprites(layer, n, drawLayer, sub)
	local list = {}
	for i = 1, n do list[i] = Sprite(layer, drawLayer, sub) end
	return list
end

-- Rótulo con la letra propia (las del dibujo «font»), de 6 píxeles por letra.
-- Cada uno va en su marco: se mueve y se esconde entero. align: 0 empieza en x,
-- 0.5 centrado, 1 acaba en x
local LETTER = "[%z\1-\127\194-\244][\128-\191]*"
local function Label(layer, size, x, y, align, color, zoom)
	zoom = zoom or 1
	local box = CreateFrame("Frame", nil, layer)
	box:SetSize(1, 1)
	local l = { text = "", count = 0, box = box, glyphs = Sprites(box, size, "OVERLAY", 0) }
	for _, t in ipairs(l.glyphs) do t.zoom = zoom end
	function l:Color(c)
		if self.color == c then return end
		self.color = c
		for _, t in ipairs(self.glyphs) do t:SetVertexColor(c[1], c[2], c[3]) end
	end
	function l:At(px, py)
		if px == self.x and py == self.y then return end
		self.x, self.y = px, py
		box:SetPoint("TOPLEFT", layer, "TOPLEFT", px, -py)
	end
	function l:Set(text)
		if text == self.text then return end
		self.text, self.count = text, 0
		for ch in tostring(text):gmatch(LETTER) do
			self.count = self.count + 1
			local t = self.glyphs[self.count]
			if t then
				local at = ART.font[ch]
				t.glyph = at
				if at then Show(t, at) else Hide(t) end
			end
		end
		local left = -floor(self.count * 6 * align) * zoom
		for i, t in ipairs(self.glyphs) do
			if i > self.count then Hide(t)
			elseif t.glyph then
				-- las letras con tilde miden 3 píxeles más por arriba
				t:SetPoint("TOPLEFT", box, "TOPLEFT", left + (i - 1) * 6 * zoom, (t.glyph[4] - 9) * zoom)
			end
		end
	end
	l:Color(color)
	l:At(x, y)
	return l
end

local WHITE, GOLD, CORAL, SKY = { 1, 1, 1 }, { 1, 0.85, 0.42 }, { 1, 0.5, 0.4 }, { 0.66, 0.85, 1 }

local function Fill(layer, sub, r, g, b, a)
	local t = layer:CreateTexture(nil, "OVERLAY", nil, sub)
	t:SetColorTexture(r, g, b, a or 1)
	t:Hide()
	return t
end

function Grifo:Create(f)
	local scr = CreateFrame("Frame", nil, f)
	scr:SetIgnoreParentScale(true)
	scr:SetSize(G.W, G.H)
	scr:SetClipsChildren(true)
	scr:EnableMouse(true)
	scr:SetScript("OnMouseDown", function(_, button)
		if button == "LeftButton" then AR:OnClick() end
	end)
	-- lo que sobresale se recorta en los hijos: las texturas van en uno
	local layer = CreateFrame("Frame", nil, scr)
	layer:SetAllPoints(scr)
	self.ground = Pixel(layer:CreateTexture(nil, "BACKGROUND"), "ground.tga", "REPEAT")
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
	self.shade = Fill(layer, 5, 0.03, 0.02, 0.08, 0.5)
	self.shade:SetAllPoints(layer)

	-- marcadores
	self.hearts = Sprites(layer, G.HEARTS, "OVERLAY", 6)
	self.bombIcons = Sprites(layer, G.BOMBS, "OVERLAY", 6)
	for i, t in ipairs(self.hearts) do t:SetPoint("TOPLEFT", layer, "TOPLEFT", 4 + (i - 1) * 12, -(G.H - 13)) end
	for i, t in ipairs(self.bombIcons) do t:SetPoint("TOPLEFT", layer, "TOPLEFT", G.W - 2 - i * 11, -(G.H - 13)) end
	self.scoreLabel = Label(layer, 6, 5, 3, 0, CORAL)
	self.scoreText = Label(layer, 7, 5, 12, 0, WHITE)
	self.bestLabel = Label(layer, 8, G.W / 2, 3, 0.5, CORAL)
	self.bestText = Label(layer, 7, G.W / 2, 12, 0.5, WHITE)
	self.timeLabel = Label(layer, 14, G.W - 5, 3, 1, CORAL)
	self.timeText = Label(layer, 7, G.W - 5, 12, 1, GOLD)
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
	self.card = Label(layer, 24, G.W / 2, 104, 0.5, GOLD, 2)
	self.sub = Label(layer, 30, G.W / 2, 128, 0.5, WHITE)
	self.logo = Sprite(layer, "OVERLAY", 6)
	self.lines = {}
	for i = 1, 5 do self.lines[i] = Label(layer, 34, G.W / 2, 0, 0.5, WHITE) end
	self.layer, self.screen = layer, scr
end

-- Centrada en la ventana, a `top` del borde de arriba, en píxeles enteros
function Grifo:Place(f, top)
	if not self.screen then self:Create(f) end
	local z, h = self:Zoom(), PhysH()
	local e, fs = z * 768 / h, f:GetEffectiveScale()
	local function Snap(v) return floor(v * h / 768 + 0.5) * 768 / h end
	local left, up = (f:GetLeft() or 0) * fs, (f:GetTop() or 0) * fs
	local x = Snap(left + (f:GetWidth() * fs - G.W * e) / 2)
	local y = Snap(up - top * fs)
	self.zoom = z
	self.screen:SetScale(e)
	self.screen:ClearAllPoints()
	self.screen:SetPoint("TOPLEFT", f, "TOPLEFT", (x - left) / e, (y - up) / e)
	return self.screen
end

---------------------------------------------------------------------------
-- Mandos: teclas o ratón, manda lo último que se usó
---------------------------------------------------------------------------
function Grifo:Key(k)
	if DIRS[k] then
		self.held[k] = self.held[k] or 1
		self.mouse = false
		return true
	elseif k == "SPACE" then
		-- con la tecla pulsada WoW la repite: una bomba por pulsación
		if not self.space then self.space = true self:Bomb() end
		return true
	end
	return false
end

function Grifo:KeyUp(k)
	self.held[k] = nil
	if k == "SPACE" then self.space = false end
end

function Grifo:Bomb() G.Bomb(self.world) end

function Grifo:Release()
	for k in pairs(self.held) do self.held[k] = nil end
	self.space = true -- el Espacio de empezar o seguir no gasta una bomba
end

function Grifo:ReadInput()
	local held, input = self.held, self.input
	if GetCurrentKeyBoardFocus() then self:Release() end
	if self.space and not IsKeyDown("SPACE") then self.space = false end
	local dx, dy = 0, 0
	for k, seen in pairs(held) do
		-- por si WoW no avisa al soltar (cambiar de ventana con la tecla pulsada)
		if IsKeyDown(k) then held[k] = 2 elseif seen == 2 then held[k] = nil end
		if held[k] then dx, dy = dx + DIRS[k][1], dy + DIRS[k][2] end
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

-- Al cambiar de juego: la próxima vez, solo paisaje
function Grifo:Leave() self.world, self.result = nil, nil end

-- El vuelo terminó con la partida en marcha: cuenta los premios
function Grifo:Land()
	self.result = G.Land(self.world)
	self.result.at, self.result.shown = GetTime(), 0
	self.score = self.result.total
end

local SOUNDS = { "boom", "hit", "up", "coin", "bomb", "warning", "win" }
function Grifo:Play(ev)
	local now = GetTime()
	for _, name in ipairs(SOUNDS) do
		if ev[name] then
			ev[name] = nil
			-- muchas explosiones a la vez suenan como una
			if name ~= "boom" or now - (self.boomAt or 0) > 0.09 then
				if name == "boom" then self.boomAt = now end
				HUI:Sound("grifo_" .. name)
			end
		end
	end
end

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
		self:Play(w.ev)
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

-- Dibujo de una animación según el tiempo
local function Anim(list, t, fps) return list[floor(t * fps) % #list + 1] end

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
	Show(t, at)
	local k = t.zoom or 1
	t:SetPoint("TOPLEFT", layer, "TOPLEFT", floor((x + shakeX - at[3] * k / 2) * z + 0.5) / z,
		-floor((y + shakeY - at[4] * k / 2) * z + 0.5) / z)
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

-- Líneas de la portada, la pausa y los resultados: { texto, y, color }
function Grifo:Say(i, text, y, color)
	local l = self.lines[i]
	l:Set(text)
	if y then l:At(G.W / 2, y) l:Color(color or WHITE) end
end

function Grifo:DrawHUD(state)
	local game = w.rnd ~= nil -- sin partida no hay marcadores
	local play = state == "play"
	for i, t in ipairs(self.hearts) do
		if game then Show(t, ART.heart[i <= w.hearts and 1 or 2]) else Hide(t) end
	end
	for i, t in ipairs(self.bombIcons) do
		if game and i <= w.bombs then Show(t, ART.bombIcon[1]) else Hide(t) end
	end
	local best = HUI.db.arcade.best.grifo or 0
	if self.lastScore ~= w.score or self.lastBest ~= best or self.lastGame ~= game then -- solo si cambia
		self.lastScore, self.lastBest, self.lastGame = w.score, best, game
		self.scoreLabel:Set(game and L["PUNTOS"] or "")
		self.scoreText:Set(game and ("%06d"):format(w.score) or "")
		self.bestLabel:Set(L["RÉCORD"])
		self.bestText:Set(("%06d"):format(max(best, w.score)))
	end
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
	if state == "pause" then card = L["PAUSA"]
	elseif state == "over" then card = L["FIN DE LA PARTIDA"]
	elseif state == "landed" then card = L["¡HAS LLEGADO!"]
	elseif warn then sub = L["SE ACERCA UN DIRIGIBLE"]
	elseif b and b.state == "dying" and play then card = L["¡DERRIBADO!"]
	elseif game and w.card > 0 and play then
		card, sub = L["RONDA"] .. " " .. w.round, w.round == 1 and L["EL RÍO DEL BOSQUE"] or L["VIENEN MÁS"]
	end
	self.card:At(G.W / 2, play and 104 or 84)
	self.card:Set(card)
	self.sub:At(G.W / 2, warn and 144 or 128)
	self.sub:Set(sub)

	if state ~= self.said then
		self.said = state
		for _, l in ipairs(self.lines) do l:Set("") end
		if state ~= "landed" then self:SayState(state) end
	end
	self.shade:SetShown(not play)
	if state == "idle" then Show(self.logo, ART[L["GRIFO"] == "GRIFO" and "logoES" or "logoEN"][1]) else Hide(self.logo) end
	if state == "idle" or state == "over" then
		self.lines[1].box:SetAlpha(GetTime() % 1 < 0.65 and 1 or 0) -- «pulsa…» parpadea
	else
		self.lines[1].box:SetAlpha(1)
	end
	if state == "landed" then self:DrawResult() end
end

function Grifo:SayState(state)
	if state == "idle" then
		local logo = ART[L["GRIFO"] == "GRIFO" and "logoES" or "logoEN"][1]
		self.logo:SetPoint("TOPLEFT", layer, "TOPLEFT", floor((G.W - logo[3]) / 2), -56)
		self:Say(1, L["PULSA ESPACIO O CLIC"], 116, GOLD)
		self:Say(2, L["MOVER: FLECHAS, WASD O RATÓN"], 146)
		self:Say(3, L["BOMBA: ESPACIO O CLIC"], 158)
		self:Say(4, L["PAUSA: P   CERRAR: ESC"], 170)
	elseif state == "pause" then
		self:Say(2, L["SEGUIR: P, ESPACIO O CLIC"], 116)
	elseif state == "over" then
		self:Say(2, L["PUNTOS"] .. " " .. w.score, 116)
		if AR.newBest then self:Say(3, L["¡NUEVO RÉCORD!"], 132, CORAL) end
		self:Say(1, L["OTRA: ESPACIO O CLIC"], 160, SKY)
	end
end

-- Resultado del vuelo: una línea cada vez
function Grifo:DrawResult()
	local r = self.result
	if not r then return end
	local n = min(5, floor((GetTime() - r.at) / 0.45))
	while r.shown < n do
		r.shown = r.shown + 1
		local i = r.shown
		if i == 1 then self:Say(1, L["PUNTOS"] .. "  " .. r.score, 116)
		elseif i == 2 then self:Say(2, L["DIRIGIBLE"] .. "  +" .. r.boss, 130)
		elseif i == 3 then self:Say(3, L["CORAZONES"] .. " " .. r.left .. "  +" .. r.hearts, 144)
		elseif i == 4 then self:Say(4, L["TOTAL"] .. "  " .. r.total, 164, GOLD)
		elseif AR.newBest then self:Say(5, L["¡NUEVO RÉCORD!"], 180, CORAL) end
		if i < 5 then HUI:Sound("grifo_coin") end
	end
end

function Grifo:SetTime(label, value)
	if not self.timeText then return end
	self.timeLabel:Set(label)
	self.timeText:Set(value)
end

AR:AddGame("grifo", Grifo, "GRIFO", true)
