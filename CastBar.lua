-- Enso · Barra de lanzamiento reutilizable (UF-1, UF-2, placas)
--
--  [ico] FROSTBOLT              ⛨  1.4
--        ██████████████░░░░░░░░░░░
--
--  · verde  = se puede interrumpir
--  · gris + ⛨ = NO se puede interrumpir
--  · INTERRUPTED (rojo) / FAILED se muestran un momento al terminar
--
-- Midnight: UnitCastingInfo puede devolver valores SECRETOS (nombre, icono,
-- tiempos, interrumpible). Nunca operamos con ellos en Lua:
--   · SetMinMaxValues(inicio, fin) + SetValue(ahora) → el juego calcula el progreso
--   · SetText / SetTexture aceptan secretos
--   · SetVertexColorFromBoolean / SetAlphaFromBoolean para "interrumpible"
-- El tiempo restante solo se muestra si los tiempos NO son secretos.

local _, ns = ...
local HUI = ns.HUI
local C, M = HUI.colors, HUI.media

local CAN  = CreateColor(0.33, 0.62, 0.36, 1) -- interrumpible (verde de la UI)
local CANT = CreateColor(0.45, 0.45, 0.45, 1)                 -- no interrumpible
local IsSecret = issecretvalue or function() return false end

local HOLD = 0.9 -- segundos que se ve INTERRUPTED / FAILED

-- Las placas de nombre (Modules/PlateParts.lua) construyen su propia barra y
-- usan estos métodos; sus campos: canColor, cantColor, trackColor, stripes y
-- onCast(barra, noInterrumpible, id del hechizo, colores invertidos), que se
-- llama sin datos cuando deja de lanzar
local CastBarMixin = {}
HUI.CastBarMixin = CastBarMixin

local function AlphaIf(region, notInt, whenNot, whenCan)
	if not region.SetAlphaFromBoolean or not pcall(region.SetAlphaFromBoolean, region, notInt, whenNot, whenCan) then
		if not IsSecret(notInt) then region:SetAlpha(notInt and whenNot or whenCan) end
	end
end

---------------------------------------------------------------------------
-- Lectura del lanzamiento actual
---------------------------------------------------------------------------
-- Devuelve: esCanalización, nombre, icono, inicioMs, finMs, noInterrumpible,
-- id del hechizo
-- ¿Tiene valor? Un secreto siempre cuenta como "hay algo" (sin evaluarlo)
local function HasValue(v)
	return IsSecret(v) or v ~= nil
end

local function ReadCast(unit)
	local name, displayName, tex, startMs, endMs, _, _, notInt, spell = UnitCastingInfo(unit)
	if HasValue(name) then
		local label = name
		if HasValue(displayName) then label = displayName end
		return false, label, tex, startMs, endMs, notInt, spell
	end
	local cname, cdisplay, ctex, cstart, cend, _, cnotInt, cspell, isEmpowered = UnitChannelInfo(unit)
	if HasValue(cname) then
		-- Los potenciados (Evocador) se cargan, no se vacían
		local label = cname
		if HasValue(cdisplay) then label = cdisplay end
		return not isEmpowered, label, ctex, cstart, cend, cnotInt, cspell
	end
end

function CastBarMixin:SetUnit(unit)
	self.unit = unit
	self:Refresh()
end

function CastBarMixin:Clear()
	self.casting, self.holdUntil, self.durObj = nil, nil, nil
	if self.onCast then self:onCast() end
	self.flash:Hide()
	self:Hide()
end

function CastBarMixin:Refresh()
	local unit = self.unit
	if not unit or not UnitExists(unit) then return self:Clear() end

	local isChannel, name, tex, startMs, endMs, notInt, spell = ReadCast(unit)
	if isChannel == nil then
		if self.onCast then self:onCast() end
		if not self.holdUntil then self:Hide() end
		return
	end

	self.casting, self.isChannel, self.holdUntil = true, isChannel, nil
	self.endMs = endMs
	self.flash:Hide()

	self.icon:SetTexture(tex)
	self.text:SetText(name)
	self.text:SetTextColor(unpack(C.text))

	-- "noInterrumpible" puede ser secreto o nil
	if not IsSecret(notInt) then notInt = (notInt == true) end

	-- Preferente (12.x): objeto de duración. El JUEGO anima la barra y da el
	-- tiempo restante, aunque los valores sean secretos. El objeto en sí no es
	-- secreto, así que un addon puede pasarlo a SetTimerDuration.
	self.durObj = nil
	if self.bar.SetTimerDuration and UnitCastingDuration and Enum.StatusBarTimerDirection then
		local dur, direction
		if isChannel == false then
			dur = UnitCastingDuration(unit)
			direction = Enum.StatusBarTimerDirection.ElapsedTime
		else
			dur = UnitChannelDuration and UnitChannelDuration(unit)
			direction = Enum.StatusBarTimerDirection.RemainingTime -- canalización: se vacía
		end
		if not dur and UnitEmpoweredChannelDuration then
			dur = UnitEmpoweredChannelDuration(unit, true) -- potenciados: se cargan
			direction = Enum.StatusBarTimerDirection.ElapsedTime
		end
		if dur and pcall(self.bar.SetTimerDuration, self.bar, dur, nil, direction) then
			self.durObj = dur
		end
	end
	if not self.durObj then
		-- Respaldo: inicio/fin + "ahora" (el juego calcula el progreso)
		self.bar:SetMinMaxValues(startMs, endMs)
		self.bar:SetValue(GetTime() * 1000)
	end

	-- Con objeto de duración la barra ya se vacía sola en canalizaciones: color
	-- normal. En el respaldo, truco de colores invertidos (el relleno es "fondo"
	-- y el fondo es el color) para que la parte coloreada se vaya vaciando.
	local fill, back = self.bar:GetStatusBarTexture(), self.barBG
	local can, cant, track = self.canColor or CAN, self.cantColor or CANT, self.trackColor or C.bgHi
	if isChannel and not self.durObj then
		fill:SetVertexColor(unpack(track))
		back:SetVertexColorFromBoolean(notInt, cant, can)
	else
		back:SetVertexColor(unpack(track))
		fill:SetVertexColorFromBoolean(notInt, cant, can)
	end
	if self.stripes then AlphaIf(self.stripes, notInt, 1, 0) end
	self.shield:SetAlphaFromBoolean(notInt, 1, 0)
	if self.cream then
		if (isChannel and not self.durObj) or self.kick then self.cream:SetAlpha(0)
		else self.cream:SetAlphaFromBoolean(notInt, 0, 1) end
	end
	if self.kick then self:PaintKick(notInt, isChannel and not self.durObj) end
	if self.onCast then self:onCast(notInt, spell, isChannel and not self.durObj) end
	self:Show()
end

---------------------------------------------------------------------------
-- Estilo KICK (placas): lo interrumpible destaca, lo que no, se ve bloqueado
--   ◆KICK ┏━━━━━━━━━━━━━━━━━━━━━━━┓   interrumpible: barra naranja (acento),
--         ┃[ico] FROSTBOLT     1.4 ┃   marco naranja de 2 px y pestaña KICK
--         ┃     ███████████░░░░░░░ ┃
--         ┗━━━━━━━━━━━━━━━━━━━━━━━┛
--   no interrumpible: barra gris oscuro, rayas diagonales sobre el cast,
--   icono oscurecido con un escudo grande encima
-- "noInterrumpible" puede ser SECRETO: todo va con *FromBoolean (sin if).
---------------------------------------------------------------------------
local LOCKED = CreateColor(0.30, 0.30, 0.32, 1)

function CastBarMixin:EnableKickStyle()
	if self.kick then return end
	local k = { can = {}, cant = {} }
	self.kick = k
	-- barra más gruesa (3 → 5 px) para que el color se lea
	self.bar:SetHeight(5)

	-- Marco de 2 px (interrumpible)
	local over = CreateFrame("Frame", nil, self)
	over:SetAllPoints()
	over:SetFrameLevel(self:GetFrameLevel() + 6)
	local function Edge(p1, p2, w, h)
		local t = over:CreateTexture(nil, "OVERLAY")
		t:SetTexture(M.white)
		t:SetPoint(p1)
		t:SetPoint(p2)
		if w then t:SetWidth(w) else t:SetHeight(h) end
		k.can[#k.can + 1] = t
		return t
	end
	Edge("TOPLEFT", "TOPRIGHT", nil, 2)
	Edge("BOTTOMLEFT", "BOTTOMRIGHT", nil, 2)
	Edge("TOPLEFT", "BOTTOMLEFT", 2)
	Edge("TOPRIGHT", "BOTTOMRIGHT", 2)

	-- Pestaña KICK a la izquierda
	local tab = over:CreateTexture(nil, "OVERLAY")
	tab:SetTexture(M.white)
	tab:SetSize(36, 14)
	tab:SetPoint("RIGHT", self, "LEFT", 1, 0)
	k.can[#k.can + 1] = tab
	local gem = over:CreateTexture(nil, "OVERLAY", nil, 2)
	gem:SetTexture(M.path .. [[Textures\diamond.tga]])
	gem:SetSize(7, 7)
	gem:SetPoint("LEFT", tab, "LEFT", 4, 0)
	gem:SetVertexColor(0.05, 0.05, 0.06, 1)
	local word = HUI:CreateText(over, 8, C.bg, true)
	word:SetPoint("LEFT", gem, "RIGHT", 2, 0)
	word:SetText("KICK")
	word:SetShadowOffset(0, 0)
	k.dark = { gem, word }

	-- Rayas sobre todo el cast (no interrumpible)
	local stripes = over:CreateTexture(nil, "BORDER")
	stripes:SetTexture(M.path .. [[Textures\stripes.tga]], "REPEAT", "REPEAT")
	stripes:SetHorizTile(true)
	stripes:SetVertTile(true)
	stripes:SetPoint("TOPLEFT", 1, -1)
	stripes:SetPoint("BOTTOMRIGHT", -1, 1)
	stripes:SetVertexColor(1, 1, 1, 1)
	k.stripes = stripes
	-- Icono oscurecido + escudo grande
	local ih = self.iconHolder
	local dim = ih:CreateTexture(nil, "OVERLAY", nil, 1)
	dim:SetTexture(M.white)
	dim:SetVertexColor(0, 0, 0, 1)
	dim:SetPoint("TOPLEFT", self.icon)
	dim:SetPoint("BOTTOMRIGHT", self.icon)
	k.dim = dim
	local lock = HUI:CreateIcon(ih, "shield", math.max(10, ih:GetWidth() - 2), C.text, "OVERLAY")
	lock:SetDrawLayer("OVERLAY", 2)
	lock:SetPoint("CENTER", ih, "CENTER")
	k.lock = lock
	k.cant = { lock }
	self:HideKick()
end

function CastBarMixin:PaintKick(notInt, inverted)
	local k = self.kick
	local A = C.accent
	-- La barra: acento si se puede, gris oscuro si no
	local can = CreateColor(A[1], A[2], A[3], 1)
	if inverted then
		self.barBG:SetVertexColorFromBoolean(notInt, LOCKED, can)
	else
		self.bar:GetStatusBarTexture():SetVertexColorFromBoolean(notInt, LOCKED, can)
	end
	for _, t in ipairs(k.can) do
		t:SetVertexColor(A[1], A[2], A[3], 1)
		AlphaIf(t, notInt, 0, 1)
	end
	for _, t in ipairs(k.dark) do AlphaIf(t, notInt, 0, 1) end
	AlphaIf(k.stripes, notInt, 0.10, 0)
	AlphaIf(k.dim, notInt, 0.55, 0)
	AlphaIf(k.lock, notInt, 1, 0)
	-- el escudo pequeño junto al tiempo sobra con el grande
	self.shield:SetAlpha(0)
end

function CastBarMixin:HideKick()
	local k = self.kick
	if not k then return end
	for _, t in ipairs(k.can) do t:SetAlpha(0) end
	for _, t in ipairs(k.dark) do t:SetAlpha(0) end
	k.stripes:SetAlpha(0)
	k.dim:SetAlpha(0)
	k.lock:SetAlpha(0)
end

function CastBarMixin:Stop(reason)
	if reason == "done" then
		if not self.holdUntil then self:Clear() end
		return
	end
	-- INTERRUPTED / FAILED: barra llena en rojo o gris durante un momento
	self.casting = nil
	self.durObj = nil
	if self.onCast then self:onCast() end
	self.holdUntil = GetTime() + HOLD
	-- Capa de color a lo ancho (la barra puede seguir con su temporizador debajo:
	-- no hay forma de detenerlo, así que lo tapamos)
	local col = reason == "interrupted" and C.accent or C.ledOff
	self.flash:SetVertexColor(col[1], col[2], col[3], 1)
	self.flash:Show()
	self.text:SetText(reason == "interrupted" and "INTERRUPTED" or "FAILED")
	self.text:SetTextColor(unpack(C.text))
	self.time:SetText("")
	self.shield:SetAlpha(0)
	if self.stripes then self.stripes:SetAlpha(0) end
	self:HideKick()
	self:Show()
end

function CastBarMixin:OnUpdate()
	if self.casting and self.durObj then
		-- Tiempo restante desde el objeto de duración (SetFormattedText acepta secretos)
		local d = self.durObj
		if d.GetRemainingDuration then
			local ok = pcall(self.time.SetFormattedText, self.time, "%.1f", d:GetRemainingDuration())
			if not ok then self.time:SetText("") end
		end
	elseif self.casting then
		local now = GetTime() * 1000
		self.bar:SetValue(now)
		if not IsSecret(self.endMs) and self.endMs then
			local left = (self.endMs - now) / 1000
			self.time:SetFormattedText(left > 0 and "%.1f" or "", left)
		else
			self.time:SetText("")
		end
	elseif self.holdUntil and GetTime() > self.holdUntil then
		self:Clear()
	end
end

-- Traduce los eventos UNIT_SPELLCAST_* de la unidad
local EVENTS = {
	UNIT_SPELLCAST_START = "refresh", UNIT_SPELLCAST_CHANNEL_START = "refresh",
	UNIT_SPELLCAST_EMPOWER_START = "refresh", UNIT_SPELLCAST_DELAYED = "refresh",
	UNIT_SPELLCAST_CHANNEL_UPDATE = "refresh", UNIT_SPELLCAST_EMPOWER_UPDATE = "refresh",
	UNIT_SPELLCAST_INTERRUPTIBLE = "refresh", UNIT_SPELLCAST_NOT_INTERRUPTIBLE = "refresh",
	UNIT_SPELLCAST_STOP = "done", UNIT_SPELLCAST_CHANNEL_STOP = "done",
	UNIT_SPELLCAST_EMPOWER_STOP = "done",
	UNIT_SPELLCAST_FAILED = "failed", UNIT_SPELLCAST_INTERRUPTED = "interrupted",
}
HUI.CAST_EVENTS = EVENTS

function CastBarMixin:HandleEvent(event)
	local what = EVENTS[event]
	if what == "refresh" then
		self:Refresh()
	elseif what == "failed" then
		if self.casting then self:Stop("failed") end
	elseif what then
		self:Stop(what)
	end
end

---------------------------------------------------------------------------
-- Construcción
---------------------------------------------------------------------------
function HUI:CreateCastBar(parent, width, height, fontSize)
	-- [ico]  NOMBRE DEL HECHIZO              ⛨ 1.5
	-- [ico]  ███████████████░░░░░░░░░░░░░░░░░░░
	local cb = CreateFrame("Frame", nil, parent)
	cb:SetSize(width, height)
	self:CreateBackground(cb)
	self:CreateBorder(cb)

	local iconSize = height - 8
	local barH = math.max(3, math.floor(height * 0.16))
	fontSize = fontSize or 10

	-- Icono cuadrado con su propio borde
	local ih = CreateFrame("Frame", nil, cb)
	ih:SetSize(iconSize, iconSize)
	ih:SetPoint("LEFT", 4, 0)
	cb.icon = ih:CreateTexture(nil, "ARTWORK")
	cb.icon:SetPoint("TOPLEFT", 1, -1)
	cb.icon:SetPoint("BOTTOMRIGHT", -1, 1)
	cb.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	if self.isAlegre then
		-- ALEGRE: icono redondo con aro fino
		local ring = ih:CreateTexture(nil, "BACKGROUND")
		ring:SetTexture(M.path .. [[Textures\port_circle.tga]])
		ring:SetAllPoints()
		ring:SetVertexColor(unpack(C.border))
		local im = ih:CreateMaskTexture()
		im:SetTexture(M.circleMask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		im:SetAllPoints(cb.icon)
		cb.icon:AddMaskTexture(im)
		cb.iconMask, cb.iconMaskOff = im, false
	else
		self:CreateBackground(ih, C.bgHi)
		self:CreateBorder(ih)
	end

	-- Barra fina abajo
	cb.bar = CreateFrame("StatusBar", nil, cb)
	-- (el icono está centrado con 4px arriba y abajo: su base queda a 4px)
	cb.bar:SetPoint("BOTTOMLEFT", ih, "BOTTOMRIGHT", 7, 1)
	cb.bar:SetPoint("BOTTOMRIGHT", cb, "BOTTOMRIGHT", -7, 5)
	cb.bar:SetHeight(barH)
	HUI:UseBarTex(cb.bar)
	cb.barBG = cb.bar:CreateTexture(nil, "BACKGROUND")
	cb.barBG:SetAllPoints()
	cb.barBG:SetTexture(M.white)
	HUI:InsetTrack(cb.bar)
	cb.flash = cb.bar:CreateTexture(nil, "OVERLAY")
	cb.flash:SetAllPoints()
	cb.flash:SetTexture(M.white)
	cb.flash:Hide()
	-- ALEGRE: relleno con brillo en degradado de tonos crema (caramelo →
	-- crema clara) encima del color; solo se ve si se puede interrumpir
	if HUI.isAlegre then
		local cr = cb.bar:CreateTexture(nil, "ARTWORK", nil, 3)
		cr:SetTexture(HUI:BarTexFile("GLOSS") or M.white)
		cr:SetPoint("TOPLEFT", cb.bar:GetStatusBarTexture(), "TOPLEFT")
		cr:SetPoint("BOTTOMRIGHT", cb.bar:GetStatusBarTexture(), "BOTTOMRIGHT")
		if cr.SetGradient and CreateColor then
			cr:SetGradient("HORIZONTAL", CreateColor(0.78, 0.58, 0.40, 1), CreateColor(1.00, 0.93, 0.78, 1))
		else
			cr:SetVertexColor(0.93, 0.80, 0.62, 1)
		end
		cr:SetAlpha(0)
		cb.cream = cr
	end

	-- Texto arriba: nombre a la izquierda, tiempo (y escudo) a la derecha
	cb.time = self:CreateText(cb, fontSize, C.text, true)
	cb.time:SetPoint("BOTTOMRIGHT", cb.bar, "TOPRIGHT", 0, 3)
	cb.shield = self:CreateIcon(cb, "shield", fontSize, C.text, "OVERLAY")
	cb.shield:SetPoint("RIGHT", cb.time, "LEFT", -4, 0)
	cb.text = self:CreateText(cb, fontSize, C.text, true)
	cb.text:SetPoint("BOTTOMLEFT", cb.bar, "TOPLEFT", 0, 3)
	cb.text:SetPoint("RIGHT", cb.shield, "LEFT", -4, 0)
	cb.text:SetJustifyH("LEFT")

	-- MINIMAL: sin caja; icono con filo negro y barra fina con filo negro
	if self.isMinimal then
		if cb.huiBg then cb.huiBg:SetAlpha(0) end
		for _, t in ipairs(cb.huiBorder or {}) do t:SetAlpha(0) end
		for _, t in ipairs(cb.huiTactile or {}) do t:SetAlpha(0) end
		if ih.huiBg then ih.huiBg:SetVertexColor(0, 0, 0, 0.9) end
		for _, t in ipairs(ih.huiBorder or {}) do t:SetAlpha(0) end
		local o = cb:CreateTexture(nil, "BACKGROUND", nil, 2)
		o:SetTexture(M.white)
		o:SetVertexColor(0, 0, 0, 0.9)
		o:SetPoint("TOPLEFT", cb.bar, "TOPLEFT", -1, 1)
		o:SetPoint("BOTTOMRIGHT", cb.bar, "BOTTOMRIGHT", 1, -1)
		cb.barBG:SetVertexColor(0, 0, 0, 0.5)
		cb.minOutline = o
	end

	Mixin(cb, CastBarMixin)
	cb:SetScript("OnUpdate", cb.OnUpdate)
	cb.iconHolder = ih
	-- Cambiar ancho y alto en vivo (icono y barra fina se recalculan).
	-- Si la barra va pegada a un soporte (SetAllPoints), basta con el alto.
	function cb:Resize(w, h)
		if w then self:SetWidth(w) end
		if h then
			self:SetHeight(h)
			self.iconHolder:SetSize(h - 8, h - 8)
			self.bar:SetHeight(math.max(3, math.floor(h * 0.16)))
		end
	end
	cb:Hide()
	return cb
end
