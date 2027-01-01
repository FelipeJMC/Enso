-- Enso · AR-1 Arcade: minijuegos para la espera de los vuelos
--
--  ● AR-1 ARCADE                                   [AUTO] [×]
--  [SERPIENTE] [PILA] [GRIFO]
--  ┌──────────── pantalla LCD 20×20 ────────────┐  PUNTOS
--  │                                             │  1250
--  │                                             │  RÉCORD
--  │                                             │  SIGUIENTE
--  └─────────────────────────────────────────────┘  (ayuda)
--  LLEGADA EN 00:42  ███████████░░░░░░
--
-- · SERPIENTE: come, crece y no te muerdas ni choques con el borde.
-- · PILA: juego propio de bloques que caen (piezas de 4 casillas y, de vez
--   en cuando, una BOMBA de una casilla que vuela un 3×3 al caer). Las filas
--   completas desaparecen; cada 10 filas sube el nivel.
-- · GRIFO: naves visto desde arriba, con su propia pantalla (Grifo.lua).
-- · Se abre sola al despegar en un vuelo (tecla AUTO) y al aterrizar se pausa
--   y se cierra. /enso arcade (minijuegos) la abre cuando quieras, y con el
--   nombre de un juego va directo a ese: /enso arcade grifo.
-- · El tiempo de cada ruta se aprende: el primer vuelo se mide y en los
--   siguientes se muestra la cuenta atrás.
-- · Teclado: solo se "come" las teclas del juego mientras juegas; el resto
--   (chat, atajos) siguen funcionando. En combate se oculta y se pausa.
-- · Tamaño: botones - / + de la cabecera (o Ctrl + rueda sobre la ventana),
--   de 80 % a 200 %; se guarda y la ventana crece desde su centro.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local AR = HUI:NewModule("Arcade")

local CELL = 12
local COLS, ROWS = 20, 20
local SW, SH = COLS * CELL, ROWS * CELL
local PAD, HEAD_H, TABS_H, SIDE_W, ETA_H = 10, 26, 26, 104, 20
local PCELL = 10 -- casillas de la vista previa
local OWN_MIN_W = 302 -- lo que piden la cabecera y las pestañas
local SCALE_MIN, SCALE_MAX, SCALE_STEP, SCALE_DEF = 0.8, 2.0, 0.1, 1.25

local random, floor, max, min = math.random, math.floor, math.max, math.min

local function DB()
	local d = HUI.db.arcade or {}
	HUI.db.arcade = d
	d.best = d.best or {}
	d.routes = d.routes or {}
	if d.auto == nil then d.auto = true end
	if type(d.scale) ~= "number" then d.scale = SCALE_DEF end
	return d
end

local function Clock(sec)
	sec = max(0, floor(sec + 0.5))
	return string.format("%02d:%02d", floor(sec / 60), sec % 60)
end

---------------------------------------------------------------------------
-- SERPIENTE
---------------------------------------------------------------------------
local DIRS = {
	UP = { 0, -1 }, W = { 0, -1 }, DOWN = { 0, 1 }, S = { 0, 1 },
	LEFT = { -1, 0 }, A = { -1, 0 }, RIGHT = { 1, 0 }, D = { 1, 0 },
}

local Snake = { key = "snake" }

function Snake:Reset()
	self.body = { { 10, 10 }, { 9, 10 }, { 8, 10 } }
	self.dir, self.queue = { 1, 0 }, {}
	self.score, self.step, self.acc = 0, 0.15, 0
	self:Food()
end

function Snake:Food()
	local occ = {}
	for _, p in ipairs(self.body) do occ[p[1] * 100 + p[2]] = true end
	local x, y
	repeat x, y = random(1, COLS), random(1, ROWS) until not occ[x * 100 + y]
	self.food = { x, y }
end

function Snake:Key(k)
	local d = DIRS[k]
	if not d then return false end
	-- Hasta 2 giros en cola (giros rápidos); nunca media vuelta
	local last = self.queue[#self.queue] or self.dir
	local reverse = d[1] == -last[1] and d[2] == -last[2]
	local same = d[1] == last[1] and d[2] == last[2]
	if not reverse and not same and #self.queue < 2 then self.queue[#self.queue + 1] = d end
	return true
end

function Snake:Tick()
	if #self.queue > 0 then self.dir = table.remove(self.queue, 1) end
	local head = self.body[1]
	local nx, ny = head[1] + self.dir[1], head[2] + self.dir[2]
	if nx < 1 or nx > COLS or ny < 1 or ny > ROWS then return AR:GameOver() end
	local eat = self.food[1] == nx and self.food[2] == ny
	-- La cola se mueve en este paso (salvo al comer): no cuenta como choque
	for i = 1, #self.body - (eat and 0 or 1) do
		local p = self.body[i]
		if p[1] == nx and p[2] == ny then return AR:GameOver() end
	end
	table.insert(self.body, 1, { nx, ny })
	if eat then
		self.score = self.score + 10
		self.step = max(0.06, self.step - 0.003)
		HUI:Sound("click")
		if #self.body >= COLS * ROWS then return AR:GameOver() end
		self:Food()
	else
		table.remove(self.body)
	end
end

function Snake:Update(dt)
	self.acc = self.acc + dt
	while self.acc >= self.step and AR.state == "play" do
		self.acc = self.acc - self.step
		self:Tick()
	end
end

function Snake:Render(Cell)
	local blink = (GetTime() % 0.6) < 0.4
	if blink then Cell(self.food[1], self.food[2], C.accent[1], C.accent[2], C.accent[3], 1) end
	for i = #self.body, 1, -1 do
		local p = self.body[i]
		if i == 1 then Cell(p[1], p[2], C.text[1], C.text[2], C.text[3], 1)
		else Cell(p[1], p[2], C.led[1], C.led[2], C.led[3], 1) end
	end
end

function Snake:Stat() return L["LARGO"], tostring(#self.body) end

Snake.help = function() return L["FLECHAS o WASD: mover\nP: pausa · ESC: cerrar"] end

---------------------------------------------------------------------------
-- PILA (bloques que caen; diseño propio)
---------------------------------------------------------------------------
local BW, BH, OX = 10, 20, 5 -- tablero 10×20, desde la columna 6 de la pantalla

local SHAPES = {
	{ size = 4, { 0, 1 }, { 1, 1 }, { 2, 1 }, { 3, 1 } },
	{ size = 4, fixed = true, { 1, 0 }, { 2, 0 }, { 1, 1 }, { 2, 1 } },
	{ size = 3, { 1, 0 }, { 0, 1 }, { 1, 1 }, { 2, 1 } },
	{ size = 3, { 1, 0 }, { 2, 0 }, { 0, 1 }, { 1, 1 } },
	{ size = 3, { 0, 0 }, { 1, 0 }, { 1, 1 }, { 2, 1 } },
	{ size = 3, { 0, 0 }, { 0, 1 }, { 1, 1 }, { 2, 1 } },
	{ size = 3, { 2, 0 }, { 0, 1 }, { 1, 1 }, { 2, 1 } },
}
local function PieceColors()
	return { C.accent, C.led, C.warn or { 1, 0.8, 0.2, 1 }, { 0.30, 0.70, 1.00, 1 },
		{ 0.75, 0.45, 1.00, 1 }, { 1.00, 0.55, 0.20, 1 }, C.text }
end

local Pila = { key = "pila" }

function Pila:NewPiece()
	if random(1, 25) == 1 then
		return { cells = { { 0, 0 } }, size = 1, fixed = true, bomb = true, color = C.accent }
	end
	local i = random(1, #SHAPES)
	if i == self.lastShape then i = random(1, #SHAPES) end -- menos repeticiones
	self.lastShape = i
	local s = SHAPES[i]
	local cells = {}
	for n = 1, #s do cells[n] = { s[n][1], s[n][2] } end
	return { cells = cells, size = s.size, fixed = s.fixed, color = PieceColors()[i] }
end

function Pila:Spawn(p)
	local minY = 99
	for _, c in ipairs(p.cells) do minY = min(minY, c[2]) end
	p.x = floor((BW - p.size) / 2)
	p.y = -minY
	return p
end

function Pila:Fits(cells, px, py)
	for _, c in ipairs(cells) do
		local x, y = px + c[1], py + c[2]
		if x < 0 or x >= BW or y >= BH then return false end
		if y >= 0 and self.board[y][x] then return false end
	end
	return true
end

function Pila:Move(dx, dy)
	local p = self.piece
	if self:Fits(p.cells, p.x + dx, p.y + dy) then
		p.x, p.y = p.x + dx, p.y + dy
		return true
	end
	return false
end

function Pila:Rotate()
	local p = self.piece
	if p.fixed then return end
	local rot = {}
	for i, c in ipairs(p.cells) do rot[i] = { p.size - 1 - c[2], c[1] } end
	for _, kick in ipairs({ 0, -1, 1, -2, 2 }) do
		if self:Fits(rot, p.x + kick, p.y) then
			p.cells, p.x = rot, p.x + kick
			return
		end
	end
end

function Pila:Reset()
	self.board = {}
	for y = 0, BH - 1 do self.board[y] = {} end
	self.score, self.lines, self.level, self.acc = 0, 0, 1, 0
	self.piece = self:Spawn(self:NewPiece())
	self.next = self:NewPiece()
end

function Pila:Interval() return max(0.08, 0.7 - (self.level - 1) * 0.06) end

function Pila:Lock()
	local p = self.piece
	for _, c in ipairs(p.cells) do
		local x, y = p.x + c[1], p.y + c[2]
		if y < 0 then return AR:GameOver() end
		self.board[y][x] = p.color
	end
	if p.bomb then
		-- BOMBA: vacía el 3×3 alrededor de donde cae
		for y = p.y - 1, p.y + 1 do
			for x = p.x - 1, p.x + 1 do
				if self.board[y] and x >= 0 and x < BW then self.board[y][x] = nil end
			end
		end
		self.score = self.score + 50 * self.level
		HUI:Sound("alert")
	end
	-- Filas completas
	local kept, n = {}, 0
	for y = BH - 1, 0, -1 do
		local full = true
		for x = 0, BW - 1 do if not self.board[y][x] then full = false break end end
		if full then n = n + 1 else kept[#kept + 1] = self.board[y] end
	end
	if n > 0 then
		for y = BH - 1, 0, -1 do self.board[y] = kept[BH - y] or {} end
		self.score = self.score + n * n * 50 * self.level
		self.lines = self.lines + n
		self.level = 1 + floor(self.lines / 10)
		HUI:Sound("done")
	elseif not p.bomb then
		HUI:Sound("click")
	end
	self.piece = self:Spawn(self.next)
	self.next = self:NewPiece()
	if not self:Fits(self.piece.cells, self.piece.x, self.piece.y) then AR:GameOver() end
end

function Pila:Update(dt)
	self.acc = self.acc + dt
	if self.acc >= self:Interval() then
		self.acc = 0
		if not self:Move(0, 1) then self:Lock() end
	end
end

function Pila:Key(k)
	if k == "LEFT" or k == "A" then self:Move(-1, 0)
	elseif k == "RIGHT" or k == "D" then self:Move(1, 0)
	elseif k == "UP" or k == "W" or k == "X" then self:Rotate()
	elseif k == "DOWN" or k == "S" then
		if self:Move(0, 1) then self.score = self.score + 1 self.acc = 0 end
	elseif k == "SPACE" then
		local n = 0
		while self:Move(0, 1) do n = n + 1 end
		self.score = self.score + 2 * n
		self:Lock()
	else
		return false
	end
	return true
end

function Pila:Render(Cell)
	local b = C.border
	for y = 1, ROWS do
		Cell(OX, y, b[1], b[2], b[3], 0.9)
		Cell(OX + BW + 1, y, b[1], b[2], b[3], 0.9)
	end
	for y = 0, BH - 1 do
		for x = 0, BW - 1 do
			local col = self.board[y][x]
			if col then Cell(OX + x + 1, y + 1, col[1], col[2], col[3], 1) end
		end
	end
	local p = self.piece
	if not p then return end
	-- Sombra: dónde caería
	local gy = p.y
	while self:Fits(p.cells, p.x, gy + 1) do gy = gy + 1 end
	local col = p.color
	if p.bomb and (GetTime() % 0.4) < 0.2 then col = C.text end
	for _, c in ipairs(p.cells) do
		local x, y = p.x + c[1], gy + c[2]
		if y >= 0 then Cell(OX + x + 1, y + 1, col[1], col[2], col[3], 0.22) end
	end
	for _, c in ipairs(p.cells) do
		local x, y = p.x + c[1], p.y + c[2]
		if y >= 0 then Cell(OX + x + 1, y + 1, col[1], col[2], col[3], 1) end
	end
end

function Pila:Preview(Set)
	local p = self.next
	if not p then return end
	local ox = floor((4 - p.size) / 2)
	for _, c in ipairs(p.cells) do Set(c[1] + ox + 1, c[2] + 1, p.color) end
end

function Pila:Stat() return L["NIVEL"] .. " · " .. L["LÍNEAS"], self.level .. " · " .. self.lines end

Pila.help = function() return L["IZQ/DER: mover · ARRIBA: girar\nABAJO: bajar · ESPACIO: soltar\nP: pausa · ESC: cerrar"] end

local GAMES = { snake = Snake, pila = Pila }
local ORDER = { "snake", "pila" }
local NAMES = { snake = "SERPIENTE", pila = "PILA" }
local DEFAULT = "snake" -- para quien nunca eligió

-- Juego hecho en otro archivo. Con game.own trae su pantalla en vez de las
-- celdas y sus rótulos: Size, StepZoom, Place, Frame, Bomb, Land, Leave, Release
-- y SetTime (ver Grifo.lua)
function AR:AddGame(key, game, name, default)
	GAMES[key], NAMES[key], ORDER[#ORDER + 1] = game, name, key
	if default then DEFAULT = key end
end

---------------------------------------------------------------------------
-- Estado de partida
---------------------------------------------------------------------------
AR.state = "idle" -- idle · play · pause · over · landed (resultado del vuelo)

function AR:Game() return GAMES[self.gameKey or "snake"] end

function AR:Start()
	-- en los juegos de acción, el último golpe de tecla no debe empezar otra
	if self:Game().own and self.state ~= "idle" and GetTime() - (self.overAt or 0) < (self.state == "landed" and 2 or 0.8) then return end
	self:Game():Reset()
	self.state = "play"
	self.newBest = false
	HUI:Sound("open")
	self:Refresh()
end

function AR:Finish(state)
	local g = self:Game()
	self.state, self.overAt = state, GetTime()
	local best = DB().best
	if g.score > (best[g.key] or 0) then
		best[g.key] = g.score
		self.newBest = true
		HUI:Sound("done")
	elseif state == "over" then
		HUI:Sound("alert")
	end
	self:Refresh()
end
function AR:GameOver() self:Finish("over") end

function AR:Pause(on)
	if on and self.state == "play" then self.state = "pause"
	elseif not on and self.state == "pause" then self.state = "play" end
	local g = self:Game()
	if g.Release then g:Release() end
	self:Refresh()
end

function AR:Select(key)
	if self.gameKey == key then return end
	if self.state == "play" or self.state == "pause" then
		-- Cambiar de juego cierra la partida (la puntuación cuenta para el récord)
		local g = self:Game()
		local best = DB().best
		if g.score and g.score > (best[g.key] or 0) then best[g.key] = g.score end
	end
	if self:Game().Leave then self:Game():Leave() end
	self.gameKey = key
	DB().game = key
	self.state = "idle"
	self:ApplyScale(true)
	self:Refresh()
	self:UpdateETA()
end

-- Clic en la pantalla de un juego propio
function AR:OnClick()
	if self.state == "pause" then self:Pause(false)
	elseif self.state == "play" then self:Game():Bomb()
	else self:Start() end
end

-- Teclas: true = la usamos (no pasa al juego/atajos)
function AR:OnKey(key)
	if key == "ESCAPE" then self.frame:Hide() return true end
	local st = self.state
	if st == "play" then
		if key == "P" then self:Pause(true) return true end
		local used = self:Game():Key(key)
		if used then self.dirty = true end
		return used
	elseif st == "pause" then
		if key == "P" or key == "SPACE" then self:Pause(false) return true end
	else
		if key == "SPACE" then self:Start() return true end
	end
	return false
end

---------------------------------------------------------------------------
-- Pintado
---------------------------------------------------------------------------
function AR:Render()
	if self:Game().own then return end -- se dibuja solo en cada fotograma
	local ink = C.ink
	for _, t in ipairs(self.cells) do t:SetVertexColor(ink[1], ink[2], ink[3], 0.035) end
	for _, t in ipairs(self.prev) do t:SetVertexColor(ink[1], ink[2], ink[3], 0.035) end
	local g = self:Game()
	if g.board or g.body then
		g:Render(function(x, y, r, gg, b, a)
			local t = self.cells[(y - 1) * COLS + x]
			if t then t:SetVertexColor(r, gg, b, a) end
		end)
	end
	if g.Preview and g.next then
		g:Preview(function(x, y, col)
			local t = self.prev[(y - 1) * 4 + x]
			if t then t:SetVertexColor(col[1], col[2], col[3], 1) end
		end)
	end
	self.score:SetText(g.score or 0)
	self.dirty = false
end

function AR:Refresh()
	if not self.frame then return end
	local g = self:Game()
	for key, tab in pairs(self.tabs) do
		local on = key == (self.gameKey or "snake")
		tab.text:SetTextColor(unpack(on and C.accent or C.dim))
		for _, l in ipairs(tab.huiBorder or {}) do l:SetVertexColor(unpack(on and C.accent or C.border)) end
	end
	self.auto.text:SetTextColor(unpack(DB().auto and C.accent or C.dim))
	self.best:SetText(DB().best[g.key] or 0)
	local label, value = "", ""
	if g.Stat and (g.board or g.body) then label, value = g:Stat() end
	self.statLabel:SetText(label)
	self.stat:SetText(value)
	local hasPrev = g.Preview ~= nil
	self.prevLabel:SetShown(hasPrev)
	self.prevBox:SetShown(hasPrev)
	self.help:SetText(g.help and g.help() or "")

	local st = self.state
	self.overlay:SetShown(st ~= "play" and not g.own)
	if st == "idle" then
		self.ovTitle:SetText(L[NAMES[g.key]])
		self.ovText:SetText(L["ESPACIO = EMPEZAR"])
	elseif st == "pause" then
		self.ovTitle:SetText(L["PAUSA"])
		self.ovText:SetText(L["P o ESPACIO = SEGUIR"])
	elseif st == "over" then
		self.ovTitle:SetText(string.format(L["FIN · %d PUNTOS"], g.score or 0))
		self.ovText:SetText((self.newBest and (L["¡NUEVO RÉCORD!"] .. "\n") or "") .. L["ESPACIO = OTRA PARTIDA"])
	end
	self:Render()
end

---------------------------------------------------------------------------
-- Vuelos: abrir al despegar, cerrar al aterrizar, tiempo de cada ruta
---------------------------------------------------------------------------
local function TaxiName(i)
	if not TaxiNodeName then return nil end
	local ok, n = pcall(TaxiNodeName, i)
	return ok and type(n) == "string" and n or nil
end

function AR:HookTaxi()
	if not TakeTaxiNode then return end
	hooksecurefunc("TakeTaxiNode", function(dest)
		local from
		if NumTaxiNodes and TaxiNodeGetType then
			for i = 1, NumTaxiNodes() do
				local ok, t = pcall(TaxiNodeGetType, i)
				if ok and t == "CURRENT" then from = TaxiName(i) break end
			end
		end
		local to = TaxiName(dest)
		AR.pendingRoute = (from and to) and (from .. " > " .. to) or nil
		AR.pendingAt = GetTime()
	end)
end

function AR:FlightStart()
	if self.flying then return end
	self.flying = true
	self.flightStart = GetTime()
	if self:Game().own and self.state == "over" then self.state = "idle" end
	self.route = (self.pendingAt and GetTime() - self.pendingAt < 15) and self.pendingRoute or nil
	self.pendingRoute = nil
	if self.off or not DB().auto or InCombatLockdown() then return end
	if not self.frame:IsShown() then
		self.autoOpened = true
		self.frame:Show()
	end
end

function AR:FlightEnd()
	if not self.flying then return end
	self.flying = false
	local dur = GetTime() - (self.flightStart or GetTime())
	if self.route and dur > 5 then
		local r = DB().routes[self.route]
		-- Media de los vuelos medidos (el tiempo varía un poco)
		if type(r) == "table" then
			r.t = (r.t * r.n + dur) / (r.n + 1)
			r.n = min(r.n + 1, 5)
		else
			DB().routes[self.route] = { t = dur, n = 1 }
		end
	end
	self.route = nil
	-- con pantalla propia el vuelo cierra la partida; las demás esperan en pausa
	local g, shown = self:Game(), self.frame:IsShown()
	local done = g.own and (self.state == "play" or self.state == "pause")
	if done then
		g:Land()
		self:Finish("landed")
		if not shown then self:Forget() end
	elseif self.state == "play" then
		self:Pause(true)
	end
	if self.autoOpened and shown then
		self.landed = GetTime()
		C_Timer.After(done and 6 or 2, function()
			if not AR.flying and AR.autoOpened and (not done or AR.state == "landed") then
				AR.autoOpened = false
				AR.frame:Hide()
			end
		end)
	end
end

-- El resultado ya se vio: la próxima vez, la portada
function AR:Forget()
	self.state = "idle"
	self:Game():Leave()
end

-- Segundos que faltan para llegar, o nil si la ruta no está medida
function AR:FlightLeft()
	local r = self.flying and self.route and DB().routes[self.route]
	if type(r) ~= "table" or r.t <= 0 then return nil end
	return r.t - (GetTime() - self.flightStart)
end

function AR:UpdateETA()
	local bar, text = self.etaBar, self.etaText
	local g = self:Game()
	if g.SetTime then
		local left = self:FlightLeft()
		if left then g:SetTime(L["LLEGADA EN"], Clock(left))
		elseif self.flying then g:SetTime(L["VOLANDO"], Clock(GetTime() - self.flightStart))
		else g:SetTime("", "") end
		return
	end
	if not self.flying then
		text:SetText(self.landed and GetTime() - self.landed < 3 and L["ATERRIZADO"] or L["EN TIERRA · /enso arcade"])
		text:SetTextColor(unpack(C.dim))
		bar:Hide()
		return
	end
	local elapsed = GetTime() - self.flightStart
	local r = self.route and DB().routes[self.route]
	text:SetTextColor(unpack(C.text))
	if type(r) == "table" and r.t > 0 then
		text:SetText(L["LLEGADA EN"] .. " " .. Clock(r.t - elapsed))
		bar:SetWidth(max(1, (SW + 10 + SIDE_W) * min(1, elapsed / r.t)))
		bar:Show()
	else
		text:SetText(L["RUTA NUEVA · midiendo"] .. " " .. Clock(elapsed))
		bar:Hide()
	end
end

---------------------------------------------------------------------------
-- Tamaño de la ventana (sobre la escala general de la UI)
---------------------------------------------------------------------------
function AR:ApplyScale(keepCenter)
	local f = self.frame
	if not f then return end
	local db, g = DB(), self:Game()
	local s = floor(min(SCALE_MAX, max(SCALE_MIN, db.scale)) * 100 + 0.5) / 100
	db.scale = s
	local cx, cy = f:GetCenter()
	local e0 = f:GetEffectiveScale()
	-- con pantalla propia la ventana no escala: crece la pantalla, a pasos enteros
	f:SetScale(((HUI.db.style and HUI.db.style.uiScale) or 1) * (g.own and SCALE_DEF or s))
	local e1 = f:GetEffectiveScale()
	if g.own then
		local w, h = g:Size()
		f:SetSize(max(OWN_MIN_W, w / e1 + 2 * PAD), HEAD_H + TABS_H + h / e1 + PAD)
	else
		f:SetSize(self.lcdW, self.lcdH)
	end
	if keepCenter and cx then
		-- Mantiene el centro en el mismo sitio de la pantalla
		f:ClearAllPoints()
		f:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx * e0 / e1, cy * e0 / e1)
		local _, _, _, x, y = f:GetPoint(1)
		db.pos = { "CENTER", "BOTTOMLEFT", x, y }
	end
	self.sizeText:SetText(g.own and "×" .. g:Zoom() or floor(s * 100 + 0.5) .. "%")

	for _, part in ipairs({ self.screen, self.side, self.etaText }) do part:SetShown(not g.own) end
	if g.own then self.etaBar:Hide() end
	for _, other in pairs(GAMES) do
		if other.screen then other.screen:SetShown(other == g) end
	end
	-- se crea y se coloca al abrir la ventana
	if g.own and f:IsShown() then g:Place(f, HEAD_H + TABS_H) end
end

function AR:StepScale(dir)
	local g = self:Game()
	if g.own then g:StepZoom(dir) else DB().scale = DB().scale + dir * SCALE_STEP end
	self:ApplyScale(true)
end

---------------------------------------------------------------------------
-- Construcción
---------------------------------------------------------------------------
local function Key(parent, w, text, onClick, tip)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(w, 18)
	HUI:CreateBackground(b, C.bgHi)
	HUI:CreateBorder(b)
	b.text = HUI:CreateText(b, 8, C.text, true)
	b.text:SetPoint("CENTER")
	b.text:SetText(text)
	b:SetScript("OnClick", function(self) HUI:Sound("click") onClick(self) end)
	if tip then
		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:AddLine(tip, 1, 1, 1)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", GameTooltip_Hide)
	end
	return b
end

function AR:Build()
	local db = DB()
	self.gameKey = GAMES[db.game] and db.game or DEFAULT

	local W = PAD + SW + 10 + SIDE_W + PAD
	local H = HEAD_H + TABS_H + SH + 6 + ETA_H + PAD
	local f = HUI:CreatePanel("Enso_Arcade", UIParent, { code = "AR-1", title = "Arcade", width = W, height = H })
	f:SetFrameStrata("HIGH")
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:SetMovable(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local p, _, rp, x, y = self:GetPoint(1)
		DB().pos = { p, rp, x, y }
		AR:ApplyScale(false)
	end)
	local pos = db.pos
	if type(pos) == "table" and pos[1] then
		f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
	else
		f:SetPoint("CENTER", UIParent, "CENTER", 0, 120)
	end
	f:Hide()
	self.frame, self.lcdW, self.lcdH = f, f:GetWidth(), f:GetHeight()

	-- Cabecera: AUTO · ×
	local close = Key(f, 18, "×", function() f:Hide() end, L["Cerrar"])
	close:SetPoint("TOPRIGHT", -6, -6)
	self.auto = Key(f, 40, "AUTO", function()
		DB().auto = not DB().auto
		AR:Refresh()
	end, L["Abrir AR-1 solo al despegar en un vuelo"])
	self.auto:SetPoint("RIGHT", close, "LEFT", -4, 0)

	-- Tamaño: -  125%  +
	local bigger = Key(f, 18, "+", function() AR:StepScale(1) end, L["Agrandar ventana"])
	bigger:SetPoint("RIGHT", self.auto, "LEFT", -8, 0)
	self.sizeText = HUI:CreateText(f, 8, C.dim, true)
	self.sizeText:SetPoint("RIGHT", bigger, "LEFT", -4, 0)
	self.sizeText:SetWidth(32)
	self.sizeText:SetJustifyH("CENTER")
	local smaller = Key(f, 18, "-", function() AR:StepScale(-1) end, L["Achicar ventana"])
	smaller:SetPoint("RIGHT", self.sizeText, "LEFT", -4, 0)

	-- Ctrl + rueda sobre la ventana también cambia el tamaño
	f:EnableMouseWheel(true)
	f:SetScript("OnMouseWheel", function(_, delta)
		if IsControlKeyDown() then AR:StepScale(delta > 0 and 1 or -1) end
	end)

	-- Pestañas de juego
	self.tabs = {}
	for i, key in ipairs(ORDER) do
		local t = Key(f, 90, L[NAMES[key]], function() AR:Select(key) end)
		t:SetPoint("TOPLEFT", PAD + (i - 1) * 94, -HEAD_H)
		self.tabs[key] = t
	end

	-- Pantalla
	local scr = CreateFrame("Frame", nil, f)
	scr:SetSize(SW, SH)
	scr:SetPoint("TOPLEFT", PAD, -(HEAD_H + TABS_H))
	HUI:CreateBackground(scr, C.screen or { 0.075, 0.075, 0.07, 0.94 })
	HUI:CreateBorder(scr)
	self.screen = scr
	self.cells = {}
	for y = 1, ROWS do
		for x = 1, COLS do
			local t = scr:CreateTexture(nil, "ARTWORK")
			t:SetTexture(M.white)
			t:SetSize(CELL - 2, CELL - 2)
			t:SetPoint("TOPLEFT", (x - 1) * CELL + 1, -((y - 1) * CELL + 1))
			self.cells[(y - 1) * COLS + x] = t
		end
	end

	-- Mensaje sobre la pantalla (empezar / pausa / fin)
	local ov = CreateFrame("Frame", nil, f)
	ov:SetAllPoints(scr)
	ov:SetFrameLevel(scr:GetFrameLevel() + 5)
	local shade = ov:CreateTexture(nil, "BACKGROUND")
	shade:SetPoint("LEFT")
	shade:SetPoint("RIGHT")
	shade:SetHeight(70)
	shade:SetColorTexture(0, 0, 0, 0.7)
	self.ovTitle = HUI:CreateText(ov, 14, C.text, true)
	self.ovTitle:SetPoint("BOTTOM", ov, "CENTER", 0, 4)
	self.ovText = HUI:CreateText(ov, 9, C.dim, true)
	self.ovText:SetPoint("TOP", ov, "CENTER", 0, -4)
	self.ovText:SetJustifyH("CENTER")
	self.overlay = ov

	-- Lateral: puntos, récord, dato del juego, siguiente pieza, ayuda
	local side = CreateFrame("Frame", nil, f)
	side:SetPoint("TOPLEFT", scr, "TOPRIGHT", 10, 0)
	side:SetSize(SIDE_W, SH)
	self.side = side
	local function Label(text, y)
		local l = HUI:CreateText(side, 8, C.dim, true)
		l:SetPoint("TOPLEFT", 0, y)
		l:SetText(text)
		return l
	end
	Label(L["PUNTOS"], 0)
	self.score = HUI:CreateText(side, 16, C.text, true)
	self.score:SetPoint("TOPLEFT", 0, -12)
	Label(L["RÉCORD"], -40)
	self.best = HUI:CreateText(side, 12, C.accent, true)
	self.best:SetPoint("TOPLEFT", 0, -52)
	self.statLabel = Label("", -76)
	self.stat = HUI:CreateText(side, 11, C.text, true)
	self.stat:SetPoint("TOPLEFT", 0, -88)
	self.prevLabel = Label(L["SIGUIENTE"], -112)
	local box = CreateFrame("Frame", nil, side)
	box:SetSize(4 * PCELL + 4, 4 * PCELL + 4)
	box:SetPoint("TOPLEFT", 0, -124)
	HUI:CreateBackground(box, C.screen or { 0.075, 0.075, 0.07, 0.94 })
	HUI:CreateBorder(box)
	self.prevBox = box
	self.prev = {}
	for y = 1, 4 do
		for x = 1, 4 do
			local t = box:CreateTexture(nil, "ARTWORK")
			t:SetTexture(M.white)
			t:SetSize(PCELL - 2, PCELL - 2)
			t:SetPoint("TOPLEFT", 2 + (x - 1) * PCELL + 1, -(2 + (y - 1) * PCELL + 1))
			self.prev[(y - 1) * 4 + x] = t
		end
	end
	self.help = HUI:CreateText(side, 7, C.dim)
	self.help:SetPoint("BOTTOMLEFT", 0, 0)
	self.help:SetWidth(SIDE_W)
	self.help:SetJustifyH("LEFT")

	-- Vuelo: llegada estimada + barra
	self.etaText = HUI:CreateText(f, 9, C.dim, true)
	self.etaText:SetPoint("TOPLEFT", scr, "BOTTOMLEFT", 0, -6)
	local bar = f:CreateTexture(nil, "ARTWORK")
	bar:SetTexture(M.white)
	bar:SetVertexColor(unpack(C.accent))
	bar:SetHeight(2)
	bar:SetPoint("TOPLEFT", scr, "BOTTOMLEFT", 0, -20)
	self.etaBar = bar

	-- Teclado: solo mientras se ve el panel
	f:EnableKeyboard(true)
	f:SetScript("OnKeyDown", function(self, key)
		local used = AR:OnKey(key)
		if not InCombatLockdown() then self:SetPropagateKeyboardInput(not used) end
	end)

	f:SetScript("OnKeyUp", function(_, key)
		local g = AR:Game()
		if g.KeyUp then g:KeyUp(key) end
	end)

	local acc, etaAcc = 0, 1
	f:SetScript("OnUpdate", function(_, dt)
		dt = min(dt, 0.25)
		local own = AR:Game().own
		if own then
			AR:Game():Frame(dt, AR.state, AR:FlightLeft())
		elseif AR.state == "play" then
			AR:Game():Update(dt)
			AR.dirty = true
		end
		acc = acc + dt
		if AR.dirty and not own and acc >= 0.03 then
			acc = 0
			AR:Render()
			local g = AR:Game()
			if g.Stat then local _, v = g:Stat() AR.stat:SetText(v) end
		end
		etaAcc = etaAcc + dt
		if etaAcc >= 0.25 then etaAcc = 0 AR:UpdateETA() end
	end)
	f:SetScript("OnShow", function()
		HUI:Sound("open")
		AR:ApplyScale(false)
		AR:Refresh()
		AR:UpdateETA()
	end)
	f:SetScript("OnHide", function()
		if AR.state == "play" then AR:Pause(true) end
		if AR.state == "landed" then AR:Forget() end
		AR.autoOpened = false
	end)

	self:ApplyScale(false)
	self:Refresh()
end

-- Con el nombre de un juego va a ese y no cierra nada; sin él, abre y cierra.
-- → false si el módulo está apagado
local BY_NAME = { grifo = "grifo", griffin = "grifo", serpiente = "snake", snake = "snake", pila = "pila", stack = "pila" }
function AR:Open(game)
	if self.off or not self.frame then return false end
	if InCombatLockdown() then HUI:Print(L["No disponible en combate."]) return true end
	if game then self:Select(game) end
	self.frame:SetShown(game ~= nil or not self.frame:IsShown())
	return true
end

function AR:Enable()
	self:Build()
	self:HookTaxi()
	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED", "PLAYER_ENTERING_WORLD",
		"PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED")
	ev:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_CONTROL_LOST" or event == "PLAYER_ENTERING_WORLD" then
			C_Timer.After(0.5, function() if UnitOnTaxi("player") then AR:FlightStart() end end)
		elseif event == "PLAYER_CONTROL_GAINED" then
			C_Timer.After(0.5, function() if not UnitOnTaxi("player") then AR:FlightEnd() end end)
		elseif event == "PLAYER_REGEN_DISABLED" then
			-- En combate: fuera de la vista y en pausa
			if AR.frame:IsShown() then AR.combatHidden = true AR.frame:Hide() end
		elseif event == "PLAYER_REGEN_ENABLED" then
			if AR.combatHidden and AR.flying and not AR.off then AR.frame:Show() end
			AR.combatHidden = false
		elseif AR.frame:IsShown() then
			AR:ApplyScale(false) -- cambió el tamaño de la pantalla o de la interfaz
		end
	end)
	-- Por si se pierde un evento: comprobación lenta durante el vuelo
	C_Timer.NewTicker(2, function()
		if AR.flying and not UnitOnTaxi("player") then AR:FlightEnd() end
	end)
	HUI:RegisterCommand("arcade", L["abrir o cerrar los minijuegos, o ir a uno: grifo · griffin, serpiente · snake, pila · stack"], function(arg)
		AR:Open(BY_NAME[arg or ""])
	end)
end

-- Encender/apagar en vivo desde MODULES
function AR:SetLive(on)
	if on then
		self.off = false
		if not self.frame then self:Enable() end
	else
		self.off = true
		if self.frame then self.frame:Hide() end
	end
end
