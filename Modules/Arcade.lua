-- Enso · AR-1 Arcade: minijuegos para la espera de los vuelos
--
--  ● AR-1 ARCADE             [-] ×3 [+]  [AUTO: SÍ] [×]
--  [SERPIENTE] [PILA] [GRIFO]
--  ┌──────── la pantalla del juego, 224×288 ────────┐
--
-- Aquí están la ventana, el vuelo y el estado de la partida. Cada juego va en
-- su archivo (Serpiente, Pila, Grifo) y comparten pantalla (ArcadeScreen.lua).
-- · Se abre sola al despegar en un vuelo (tecla AUTO); al aterrizar enseña el
--   resultado y se cierra. /enso arcade (minijuegos) la abre cuando quieras, y
--   con el nombre de un juego va directo a ese: /enso arcade grifo.
-- · El tiempo de cada ruta se aprende: el primer vuelo se mide y en los
--   siguientes se muestra la cuenta atrás.
-- · Teclado: solo se "come" las teclas del juego mientras juegas; el resto
--   (chat, atajos) siguen funcionando. En combate se oculta y se pausa.
-- · Tamaño: botones - / + de la cabecera (o Ctrl + rueda sobre la ventana), a
--   pasos enteros; se guarda y la ventana crece desde su centro.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C = HUI.colors

local AR = HUI:NewModule("Arcade")

local PAD, HEAD_H, TABS_H = 10, 26, 26
local MIN_W = 302 -- lo que piden la cabecera y las pestañas
local SCALE = 1.25
local floor, max = math.floor, math.max

local function DB()
	local d = HUI.db.arcade or {}
	HUI.db.arcade = d
	d.best = d.best or {}
	d.routes = d.routes or {}
	if d.auto == nil then d.auto = true end
	return d
end

local function Clock(sec)
	sec = max(0, floor(sec + 0.5))
	return string.format("%02d:%02d", floor(sec / 60), sec % 60)
end

-- Los juegos, en el orden de las pestañas. Cada uno es una tabla con key, name y
-- lo que pone S.Mix (ArcadeScreen.lua) más lo suyo: Create, Frame, Key, Reset,
-- Land y Leave. record: con qué nombre guarda su récord, si no es key.
local GAMES, ORDER = {}, {}
local DEFAULT -- para quien nunca eligió
function AR:AddGame(key, game, default)
	GAMES[key], ORDER[#ORDER + 1] = game, key
	if default then DEFAULT = key end
end

---------------------------------------------------------------------------
-- Estado de partida
---------------------------------------------------------------------------
AR.state = "idle" -- idle · play · pause · over · landed (resultado del vuelo)

function AR:Game() return GAMES[self.gameKey] end

-- Guarda los puntos si son el mejor resultado
local function Record(g)
	local best, key = DB().best, g.record or g.key
	if g.score <= (best[key] or 0) then return false end
	best[key] = g.score
	return true
end

function AR:Start()
	-- el último golpe de tecla no debe empezar otra
	if self.state ~= "idle" and GetTime() - (self.overAt or 0) < (self.state == "landed" and 2 or 0.8) then return end
	self:Game():Reset()
	self.state = "play"
	self.newBest = false
	HUI:Sound("open")
	self:Refresh()
end

function AR:Finish(state)
	self.state, self.overAt = state, GetTime()
	if Record(self:Game()) then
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
	self:Game():Release()
	self:Refresh()
end

function AR:Select(key)
	if self.gameKey == key then return end
	if self.state == "play" or self.state == "pause" then
		-- Cambiar de juego cierra la partida (la puntuación cuenta para el récord)
		Record(self:Game())
	end
	self:Game():Leave()
	self.gameKey = key
	DB().game = key
	self.state = "idle"
	self:ApplyScale(true)
	self:Refresh()
	self:UpdateETA()
end

-- Clic en la pantalla del juego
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
		return self:Game():Key(key)
	elseif st == "pause" then
		if key == "P" or key == "SPACE" then self:Pause(false) return true end
	else
		if key == "SPACE" then self:Start() return true end
	end
	return false
end

function AR:Refresh()
	if not self.frame then return end
	for key, tab in pairs(self.tabs) do
		local on = key == self.gameKey
		tab.text:SetTextColor(unpack(on and C.accent or C.dim))
		for _, l in ipairs(tab.huiBorder or {}) do l:SetVertexColor(unpack(on and C.accent or C.border)) end
	end
	self.auto.text:SetText(DB().auto and L["AUTO: SÍ"] or L["AUTO: NO"])
	self.auto.text:SetTextColor(unpack(DB().auto and C.accent or C.dim))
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
	if self.state == "over" then self.state = "idle" end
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
			r.n = math.min(r.n + 1, 5)
		else
			DB().routes[self.route] = { t = dur, n = 1 }
		end
	end
	self.route = nil
	local shown = self.frame:IsShown()
	local done = self.state == "play" or self.state == "pause"
	if done then
		self:Game():Land()
		self:Finish("landed")
		if not shown then self:Forget() end
	end
	if self.autoOpened and shown then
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
	local g, left = self:Game(), self:FlightLeft()
	if left then g:SetTime(L["LLEGADA EN"], Clock(left))
	elseif self.flying then g:SetTime(L["VOLANDO"], Clock(GetTime() - self.flightStart))
	else g:SetTime("", "") end
end

---------------------------------------------------------------------------
-- Tamaño de la ventana: la que pida la pantalla del juego
---------------------------------------------------------------------------
function AR:ApplyScale(keepCenter)
	local f = self.frame
	if not f then return end
	local g = self:Game()
	local cx, cy = f:GetCenter()
	local e0 = f:GetEffectiveScale()
	-- la ventana no escala: crece la pantalla, a pasos enteros
	f:SetScale(((HUI.db.style and HUI.db.style.uiScale) or 1) * SCALE)
	local e1 = f:GetEffectiveScale()
	local w, h = g:Size()
	f:SetSize(max(MIN_W, w / e1 + 2 * PAD), HEAD_H + TABS_H + h / e1 + PAD)
	if keepCenter and cx then
		-- Mantiene el centro en el mismo sitio de la pantalla
		f:ClearAllPoints()
		f:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx * e0 / e1, cy * e0 / e1)
		local _, _, _, x, y = f:GetPoint(1)
		DB().pos = { "CENTER", "BOTTOMLEFT", x, y }
	end
	self.sizeText:SetText("×" .. g:Zoom())
	for _, other in pairs(GAMES) do
		if other.screen then other.screen:SetShown(other == g) end
	end
	-- se crea y se coloca al abrir la ventana
	if f:IsShown() then g:Place(f, HEAD_H + TABS_H) end
end

function AR:StepScale(dir)
	self:Game():StepZoom(dir)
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

	local f = HUI:CreatePanel("Enso_Arcade", UIParent, { code = "AR-1", title = "Arcade", width = MIN_W, height = MIN_W })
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
	self.frame = f

	-- Cabecera: AUTO · ×
	local close = Key(f, 18, "×", function() f:Hide() end, L["Cerrar"])
	close:SetPoint("TOPRIGHT", -6, -6)
	self.auto = Key(f, 60, "", function()
		DB().auto = not DB().auto
		HUI:Print(DB().auto and L["Minijuegos: se abren solos al despegar."]
			or L["Minijuegos: ya no se abren solos al despegar."])
		AR:Refresh()
	end, L["Abrir los minijuegos solos al despegar en un vuelo"])
	self.auto:SetPoint("RIGHT", close, "LEFT", -4, 0)

	-- Tamaño: -  ×3  +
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
		local t = Key(f, 90, L[GAMES[key].name], function() AR:Select(key) end)
		t:SetPoint("TOPLEFT", PAD + (i - 1) * 94, -HEAD_H)
		self.tabs[key] = t
	end

	-- Teclado: solo mientras se ve el panel
	f:EnableKeyboard(true)
	f:SetScript("OnKeyDown", function(self, key)
		local used = AR:OnKey(key)
		if not InCombatLockdown() then self:SetPropagateKeyboardInput(not used) end
	end)

	f:SetScript("OnKeyUp", function(_, key)
		AR:Game():KeyUp(key)
	end)

	local etaAcc = 1
	f:SetScript("OnUpdate", function(_, dt)
		AR:Game():Frame(dt, AR.state, AR:FlightLeft())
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
