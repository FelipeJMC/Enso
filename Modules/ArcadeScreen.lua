-- Enso · Pantalla común de los minijuegos (Serpiente, Pila y Grifo)
--
-- Mide 224×288 y se amplía por pasos enteros: cada píxel del juego ocupa n×n
-- píxeles del monitor. Por eso no hereda la escala de la interfaz y todo se
-- coloca en píxeles enteros del monitor.
--
-- S.Mix(juego) le da tamaño, marcadores, portada, pausa y resultado; el juego
-- pone Create (sus dibujos), Frame, Reset y Land. La letra, los corazones y los
-- efectos salen de la hoja de Grifo; los demás dibujos, de ArcadeArt.lua.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local FONT = ns.GrifoArt
local AR = HUI.modules.Arcade

local floor, max, min, sin, pairs, ipairs = math.floor, math.max, math.min, math.sin, pairs, ipairs

local S = { W = 224, H = 288 }
ns.ArcadeScreen = S

S.WHITE, S.GOLD, S.CORAL, S.SKY = { 1, 1, 1 }, { 1, 0.85, 0.42 }, { 1, 0.5, 0.4 }, { 0.66, 0.85, 1 }
S.DIRS = {
	UP = { 0, -1 }, W = { 0, -1 }, DOWN = { 0, 1 }, S = { 0, 1 },
	LEFT = { -1, 0 }, A = { -1, 0 }, RIGHT = { 1, 0 }, D = { 1, 0 },
}

-- Aumento de serie: el mayor que no pase del 70 % del alto de la pantalla
function S.FitZoom(physH) return max(1, min(6, floor(physH * 0.7 / S.H))) end

local function PhysH()
	local _, h = GetPhysicalScreenSize()
	return h and h > 0 and h or 768
end

---------------------------------------------------------------------------
-- Dibujos de una hoja
---------------------------------------------------------------------------
function S.Pixel(t, file, wrap)
	t:SetTexture("Interface\\AddOns\\Enso\\Media\\" .. file, wrap, wrap, "NEAREST")
	if t.SetSnapToPixelGrid then
		t:SetSnapToPixelGrid(false)
		t:SetTexelSnappingBias(0)
	end
	return t
end

-- Pone un dibujo de la hoja y lo enseña; Hide lo quita
function S.Show(t, at)
	if t.off then t.off = false t:Show() end
	if t.at == at then return end
	t.at = at
	local w, h, k = t.art.sheetW, t.art.sheetH, t.zoom or 1 -- zoom: doble o triple tamaño
	t:SetSize(at[3] * k, at[4] * k)
	t:SetTexCoord(at[1] / w, (at[1] + at[3]) / w, at[2] / h, (at[2] + at[4]) / h)
end
function S.Hide(t)
	if not t.off then t.off = true t:Hide() end
end
local Show, Hide = S.Show, S.Hide

-- Centrado en x, y; en píxeles enteros del monitor
function S.Put(t, layer, z, at, x, y)
	Show(t, at)
	local k = t.zoom or 1
	t:SetPoint("TOPLEFT", layer, "TOPLEFT", floor((x - at[3] * k / 2) * z + 0.5) / z, -floor((y - at[4] * k / 2) * z + 0.5) / z)
end

-- Quien crea texturas de una hoja: Sprite una, Sprites una lista
function S.Sheet(file, art)
	local function Sprite(layer, drawLayer, sub)
		local t = S.Pixel(layer:CreateTexture(nil, drawLayer, nil, sub), file)
		t.off, t.art = true, art
		t:Hide()
		return t
	end
	return Sprite, function(layer, n, drawLayer, sub)
		local list = {}
		for i = 1, n do list[i] = Sprite(layer, drawLayer, sub) end
		return list
	end
end
S.GrifoSprite, S.GrifoSprites = S.Sheet("Grifo\\sprites.tga", FONT)
S.Sprite, S.Sprites = S.Sheet("Arcade\\sprites.tga", ns.ArcadeArt)

function S.Fill(layer, sub, r, g, b, a)
	local t = layer:CreateTexture(nil, "OVERLAY", nil, sub)
	t:SetColorTexture(r, g, b, a or 1)
	t:Hide()
	return t
end

-- Dibujo de una animación según el tiempo
function S.Anim(list, t, fps) return list[floor(t * fps) % #list + 1] end

-- Rótulo con la letra propia (las del dibujo «font»), de 6 píxeles por letra.
-- Cada uno va en su marco: se mueve y se esconde entero. align: 0 empieza en x,
-- 0.5 centrado, 1 acaba en x
local LETTER = "[%z\1-\127\194-\244][\128-\191]*"
function S.Label(layer, size, x, y, align, color, zoom)
	zoom = zoom or 1
	local box = CreateFrame("Frame", nil, layer)
	box:SetSize(1, 1)
	local l = { text = "", count = 0, box = box, glyphs = S.GrifoSprites(box, size, "OVERLAY", 0) }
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
				local at = FONT.font[ch]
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

---------------------------------------------------------------------------
-- Lo que tienen todos los juegos
---------------------------------------------------------------------------
local Game = {}

function Game:Zoom()
	local z = HUI.db.arcade.zoom
	local h = PhysH()
	if type(z) ~= "number" then return S.FitZoom(h) end
	-- que quepa aunque se eligiera en un monitor más grande
	return max(1, min(6, floor(h * 0.9 / S.H), floor(z)))
end

function Game:StepZoom(dir)
	HUI.db.arcade.zoom = self:Zoom() + dir
	HUI.db.arcade.zoom = self:Zoom()
end

-- Lo que ocupa, en unidades de la pantalla entera (768 de alto)
function Game:Size()
	local e = self:Zoom() * 768 / PhysH()
	return S.W * e, S.H * e
end

-- La pantalla se crea la primera vez que se ve. Lo que sobresale se recorta en
-- los hijos: las texturas van en uno, que es lo que recibe Create
function Game:Open(f)
	local scr = CreateFrame("Frame", nil, f)
	scr:SetIgnoreParentScale(true)
	scr:SetSize(S.W, S.H)
	scr:SetClipsChildren(true)
	scr:EnableMouse(true)
	scr:SetScript("OnMouseDown", function(_, button)
		if button == "LeftButton" then AR:OnClick() end
	end)
	local layer = CreateFrame("Frame", nil, scr)
	layer:SetAllPoints(scr)
	self.layer, self.screen = layer, scr
	self:Create(layer, scr)
end

-- Para los que tiemblan: la capa de los dibujos suelta y otra encima, quieta,
-- para los marcadores. → la de encima
function Game:Above(layer, scr)
	local back = scr:CreateTexture(nil, "BACKGROUND")
	back:SetAllPoints(scr)
	back:SetColorTexture(0.05, 0.04, 0.08, 1)
	layer:ClearAllPoints()
	layer:SetSize(S.W, S.H)
	layer:SetPoint("TOPLEFT", scr, "TOPLEFT", 0, 0)
	self.shakeX, self.shakeY = 0, 0
	local hud = CreateFrame("Frame", nil, scr)
	hud:SetAllPoints(scr)
	hud:SetFrameLevel(layer:GetFrameLevel() + 10)
	return hud
end

-- Centrada en la ventana, a `top` del borde de arriba, en píxeles enteros
function Game:Place(f, top)
	if not self.screen then self:Open(f) end
	local z, h = self:Zoom(), PhysH()
	local e, fs = z * 768 / h, f:GetEffectiveScale()
	local function Snap(v) return floor(v * h / 768 + 0.5) * 768 / h end
	local left, up = (f:GetLeft() or 0) * fs, (f:GetTop() or 0) * fs
	local x = Snap(left + (f:GetWidth() * fs - S.W * e) / 2)
	local y = Snap(up - top * fs)
	self.zoom = z
	self.screen:SetScale(e)
	self.screen:ClearAllPoints()
	self.screen:SetPoint("TOPLEFT", f, "TOPLEFT", (x - left) / e, (y - up) / e)
	return self.screen
end

-- Mandos: self.held[tecla] mientras está pulsada. → true solo la primera vez
-- (con la tecla pulsada WoW la repite)
function Game:Press(k)
	local first = not self.held[k]
	self.held[k] = self.held[k] or 1
	return first
end
function Game:KeyUp(k) self.held[k] = nil end
function Game:Down(k) return (self.held[k] or 0) > 0 end

-- Suelta todo: al empezar, al pausar y al escribir. El Espacio de empezar o
-- seguir queda con un 0 hasta que se suelte: no cuenta en la partida
function Game:Release()
	for k in pairs(self.held) do self.held[k] = nil end
	self.held.SPACE = 0
end

-- Cada fotograma: por si WoW no avisa al soltar (cambiar de ventana con la
-- tecla pulsada) o se está escribiendo
function Game:CheckKeys()
	if GetCurrentKeyBoardFocus() then self:Release() end
	for k, seen in pairs(self.held) do
		if not IsKeyDown(k) then
			if seen ~= 1 then self.held[k] = nil end
		elseif seen == 1 then self.held[k] = 2 end
	end
end

-- Marcadores y rótulos, sobre todo lo demás. help: líneas de la portada
function Game:CreateHUD(layer, sub, help)
	self.help = help
	self.shade = S.Fill(layer, sub - 1, 0.03, 0.02, 0.08, self.dark or 0.5)
	self.shade:SetAllPoints(layer)
	self.scoreLabel = S.Label(layer, 6, 5, 3, 0, S.CORAL)
	self.scoreText = S.Label(layer, 7, 5, 12, 0, S.WHITE)
	self.bestLabel = S.Label(layer, 8, S.W / 2, 3, 0.5, S.CORAL)
	self.bestText = S.Label(layer, 7, S.W / 2, 12, 0.5, S.WHITE)
	self.timeLabel = S.Label(layer, 14, S.W - 5, 3, 1, S.CORAL)
	self.timeText = S.Label(layer, 7, S.W - 5, 12, 1, S.GOLD)
	self.card = S.Label(layer, 24, S.W / 2, 104, 0.5, S.GOLD, 2)
	self.sub = S.Label(layer, 34, S.W / 2, 128, 0.5, S.WHITE)
	self.lines = {}
	for i = 1, 6 do self.lines[i] = S.Label(layer, 36, S.W / 2, 0, 0.5, S.WHITE) end
end

function Game:SetTime(label, value)
	if not self.timeText then return end
	self.timeLabel:Set(label)
	self.timeText:Set(value)
end

-- playing: hay partida (en la portada no hay puntos)
function Game:DrawScore(score, playing)
	local best = HUI.db.arcade.best[self.record or self.key] or 0
	score = playing and score or 0
	if self.lastScore == score and self.lastBest == best and self.lastGame == playing then return end -- solo si cambia
	self.lastScore, self.lastBest, self.lastGame = score, best, playing
	self.scoreLabel:Set(playing and L["PUNTOS"] or "")
	self.scoreText:Set(playing and ("%06d"):format(score) or "")
	self.bestLabel:Set(L["RÉCORD"])
	self.bestText:Set(("%06d"):format(max(best, score)))
end

-- Líneas de la portada, la pausa y los resultados: { texto, y, color }
function Game:Say(i, text, y, color)
	local l = self.lines[i]
	l:Set(text)
	if y then l:At(S.W / 2, y) l:Color(color or S.WHITE) end
end

local CARDS = { pause = L["PAUSA"], over = L["FIN DE LA PARTIDA"], landed = L["¡HAS LLEGADO!"] }
-- card, sub, subY: rótulo de la partida en marcha (centrado en self.cardX); fuera
-- de ella manda el estado
function Game:DrawState(state, card, sub, subY)
	local play = state == "play"
	local x = play and self.cardX or S.W / 2
	self.card:At(x, play and 104 or 84)
	self.card:Set(CARDS[state] or play and card or "")
	self.sub:At(x, subY or 128)
	self.sub:Set(play and sub or "")
	if state ~= self.said then
		self.said = state
		for _, l in ipairs(self.lines) do l:Set("") end
		if state ~= "landed" then self:SayState(state) end
	end
	self.shade:SetShown(not play)
	if state == "idle" then Show(self.logo, self:LogoArt()) else Hide(self.logo) end
	if state == "idle" or state == "over" then
		self.lines[1].box:SetAlpha(GetTime() % 1 < 0.65 and 1 or 0) -- «pulsa…» parpadea
	else
		self.lines[1].box:SetAlpha(1)
	end
	if state == "landed" then self:DrawResult() end
end

-- El logotipo en el idioma de la interfaz
function Game:LogoArt()
	return self.logo.art[self.logoName .. (L[self.name] == self.name and "ES" or "EN")][1]
end

function Game:SayState(state)
	if state == "idle" then
		local logo = self:LogoArt()
		self.logo:SetPoint("TOPLEFT", self.layer, "TOPLEFT", floor((S.W - logo[3]) / 2), -56)
		self:Say(1, L["PULSA ESPACIO O CLIC"], 116, S.GOLD)
		for i, text in ipairs(self.help) do self:Say(i + 1, text, 134 + i * 12) end
		-- el récord de antes de rehacer el juego, con otras reglas
		local old = self.record and HUI.db.arcade.best[self.key] or 0
		if old > 0 then self:Say(6, L["RÉCORD CLÁSICO"] .. " " .. old, 146 + #self.help * 12 + 4, S.SKY) end
	elseif state == "pause" then
		self:Say(2, L["SEGUIR: P, ESPACIO O CLIC"], 116)
	elseif state == "over" then
		self:Say(2, L["PUNTOS"] .. " " .. self.score, 116)
		if AR.newBest then self:Say(3, L["¡NUEVO RÉCORD!"], 132, S.CORAL) end
		self:Say(1, L["OTRA: ESPACIO O CLIC"], 160, S.SKY)
	end
end

-- Resultado del vuelo: una línea cada vez. rows: textos, el último es el total
function Game:SetResult(total, rows)
	self.score = total
	self.result = { at = GetTime(), shown = 0, rows = rows }
end
function Game:DrawResult()
	local r = self.result
	if not r then return end
	local last = #r.rows
	local n = min(last + 1, floor((GetTime() - r.at) / 0.45))
	while r.shown < n do
		r.shown = r.shown + 1
		local i = r.shown
		if i < last then self:Say(i, r.rows[i], 102 + i * 14)
		elseif i == last then self:Say(i, r.rows[i], 108 + i * 14, S.GOLD)
		elseif AR.newBest then self:Say(i, L["¡NUEVO RÉCORD!"], 110 + i * 14, S.CORAL) end
		if i <= last then HUI:Sound("grifo_coin") end
	end
end

-- Lo que ha pasado en la partida (w.ev) suena; names: { suceso = sonido }
function Game:Play(ev, names)
	for what in pairs(ev) do
		ev[what] = nil
		if names[what] then HUI:Sound(names[what]) end
	end
end

-- Tiembla sin mover los marcadores (que van en su propio marco)
function Game:Shake(w)
	local amp = min(3, w.shake * 9)
	local x, y = floor(sin(w.t * 71) * amp + 0.5), floor(sin(w.t * 53) * amp + 0.5)
	if x == self.shakeX and y == self.shakeY then return end
	self.shakeX, self.shakeY = x, y
	self.layer:SetPoint("TOPLEFT", self.screen, "TOPLEFT", x, -y)
end

-- Al cambiar de juego o acabar el vuelo: la próxima vez, la portada
function Game:Leave() self.world, self.result = nil, nil end

-- Un clic en plena partida no hace nada, salvo que el juego diga otra cosa
function Game:Bomb() end

-- El juego se queda con lo suyo y recibe lo que no tenga
function S.Mix(game)
	game.own, game.score, game.held = true, 0, {}
	for k, fn in pairs(Game) do game[k] = game[k] or fn end
	return game
end
