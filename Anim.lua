-- Enso · Animaciones «agua y tinta»: ajustes comunes a todos los efectos
--
-- Solo en ZEN y POP. Los ajustes viven en db.style.anim, así que cada estilo
-- recuerda los suyos (LOOK_KEYS en Style.lua).

local _, ns = ...
local HUI = ns.HUI

HUI.ANIM_DEF = {
	on = true,
	flow = true, trail = true, brush = true, tip = true, fade = true,
	drops = true, press = true, ink = true, proc = true,
	level = 3, -- INTENSIDAD 1-5 (antes SUAVE / MEDIA / MARCADA = 1 / 3 / 5)
	speed = "LENTA", -- LENTA / NORMAL
}

-- Opacidades por intensidad: cresta y valle del agua, línea de superficie,
-- rastro de daño y onda
local LEVELS = {
	{ crest = 0.30, trough = 0.08, surf = 0.30, trail = 0.42, ripple = 0.55 },
	{ crest = 0.38, trough = 0.12, surf = 0.375, trail = 0.52, ripple = 0.70 },
	{ crest = 0.46, trough = 0.16, surf = 0.45, trail = 0.62, ripple = 0.85 },
	{ crest = 0.54, trough = 0.20, surf = 0.525, trail = 0.70, ripple = 0.925 },
	{ crest = 0.62, trough = 0.24, surf = 0.60, trail = 0.78, ripple = 1.0 },
}
-- Perfiles guardados con la intensidad de tres pasos
local OLD_LEVEL = { SUAVE = 1, MEDIA = 3, MARCADA = 5 }

-- Nivel guardado → 1-5 (lo desconocido o fuera de rango vuelve a 3)
local function NormLevel(l)
	if type(l) == "string" then l = OLD_LEVEL[l] end
	if type(l) ~= "number" then return 3 end
	l = math.floor(l + 0.5)
	if l < 1 or l > 5 then return 3 end
	return l
end

local filled -- última tabla ya completada: Anim() se llama por fotograma

function HUI:AnimCfg()
	local st = self.db.style
	local a = st.anim
	if not a then
		a = {}
		st.anim = a
	end
	for k, v in pairs(self.ANIM_DEF) do
		if a[k] == nil then a[k] = v end
	end
	a.level = NormLevel(a.level)
	filled = a
	return a
end

function HUI:Anim(key)
	if not (self.isMinimal or self.isAlegre) then return false end
	local a = self.db.style.anim
	if not a or a ~= filled then a = self:AnimCfg() end
	return a.on and a[key] and true or false
end

function HUI:AnimLevel()
	return LEVELS[self:AnimCfg().level] or LEVELS[3]
end

-- Segundos que tarda el agua en recorrer un periodo
function HUI:FlowPeriod(low, slow)
	local t = self:AnimCfg().speed == "NORMAL" and 3.5 or 6
	if low then t = t * 0.5 end
	if slow then t = t * 14 / 10 end -- XP y profesiones, ×1,4 (así 6 da 8.4 exacto)
	return t
end

-- Quien tenga capas o animaciones se registra aquí para aplicar los cambios
local hooks = {}
function HUI:OnAnimChanged(fn) hooks[#hooks + 1] = fn end

function HUI:AnimChanged()
	for _, fn in ipairs(hooks) do fn() end
end

-- Arte del tema (tools/gen_agua.py). Todo blanco para teñir; wave.tga lleva
-- además el valle en negro con alfa 0.35 de la cresta: teñir con
-- SetVertexColor(r, g, b, cresta de AnimLevel) y mezcla normal (no ADD).
local AGUA = [[Interface\AddOns\Enso\Media\Textures\Agua\]]
HUI.media.agua = {
	wave = AGUA .. "wave.tga",
	glint = AGUA .. "glint.tga",
	enso = AGUA .. "enso.tga",
	drop = AGUA .. "drop.tga",
	ripple = AGUA .. "ripple.tga",
	inkedge = AGUA .. "inkedge.tga",
}

---------------------------------------------------------------------------
-- 1 · Vida que fluye
--
-- Un marco recortado anclado a la textura de relleno (la barra sigue el valor
-- sola, aunque sea secreto: aquí no se lee nunca) con la ola, el brillo y la
-- línea de superficie dentro. La corriente es una Translation en bucle que
-- anima el cliente.
---------------------------------------------------------------------------
local TILE = 256 -- ancho de wave.tga: un bucle entero sin salto (glint, 128)
local flows = {}

local function ApplyFlow(flow)
	if not HUI:Anim("flow") then
		for _, g in ipairs(flow.groups) do g:Stop() end
		flow.clip:Hide()
		return
	end
	local v = HUI:AnimLevel()
	flow.wave:SetVertexColor(1, 1, 1, v.crest)
	flow.glint:SetVertexColor(1, 1, 1, v.surf / 2)
	-- (barra fina: la línea de 1 px pesa demasiado, va a media luz)
	flow.surf:SetVertexColor(1, 1, 1, flow.thin and v.surf / 2 or v.surf)
	-- visible antes de arrancar: no depende de que OnShow lo vuelva a hacer
	flow.clip:Show()
	local period = HUI:FlowPeriod(flow.low, flow.slow)
	local changed = period ~= flow.period
	flow.period = period
	for i, g in ipairs(flow.groups) do
		if changed or not g:IsPlaying() then
			g:Stop()
			flow.moves[i]:SetDuration(period)
			g:Play()
		end
	end
end

-- bar: StatusBar, o la textura de relleno de una barra hecha a mano.
-- opts.slow = XP y profesiones. opts.mask = forma de la barra (POP; por
-- defecto la que apuntó quien la puso: bar.huiMaskFile sobre bar.huiMaskTo).
function HUI:AddFlow(bar, opts)
	if bar.huiFlow then return bar.huiFlow end
	if not (self.isMinimal or self.isAlegre) then return end
	local fill = bar.GetStatusBarTexture and bar:GetStatusBarTexture()
	local owner = fill and bar or bar:GetParent()
	fill = fill or bar

	local clip = CreateFrame("Frame", nil, owner)
	clip:SetPoint("TOPLEFT", fill, "TOPLEFT")
	clip:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT")
	clip:SetClipsChildren(true)
	clip:SetFrameLevel(owner:GetFrameLevel() + 1)

	local maskFile, mask = (opts and opts.mask) or bar.huiMaskFile, nil
	if maskFile then
		mask = clip:CreateMaskTexture()
		mask:SetTexture(maskFile, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		mask:SetAllPoints(bar.huiMaskTo or bar)
	end

	local flow = { clip = clip, slow = opts and opts.slow or false, low = false, groups = {}, moves = {} }
	-- alto conocido al construir (0 = aún sin medida: se trata como normal)
	local h = bar.GetHeight and bar:GetHeight()
	flow.thin = type(h) == "number" and not (issecretvalue and issecretvalue(h)) and h > 0 and h <= 5
	local function Layer(sub, file)
		local t = clip:CreateTexture(nil, "ARTWORK", nil, sub)
		t:SetTexture(file, "REPEAT", "CLAMP")
		if mask then t:AddMaskTexture(mask) end
		return t
	end
	-- anclada a la barra entera (no al relleno) para que el dibujo no se estire
	local function Drift(sub, file)
		local t = Layer(sub, file)
		t:SetHorizTile(true)
		t:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
		t:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", TILE, 0)
		local g = t:CreateAnimationGroup()
		g:SetLooping("REPEAT")
		local move = g:CreateAnimation("Translation")
		move:SetOffset(-TILE, 0)
		flow.groups[#flow.groups + 1], flow.moves[#flow.moves + 1] = g, move
		return t
	end
	flow.wave = Drift(1, self.media.agua.wave)
	flow.glint = Drift(2, self.media.agua.glint)
	flow.surf = Layer(3, self.media.white)
	flow.surf:SetPoint("TOPLEFT", clip, "TOPLEFT")
	flow.surf:SetPoint("TOPRIGHT", clip, "TOPRIGHT")
	flow.surf:SetHeight(1)
	-- al volver a verse, que siga corriendo
	clip:SetScript("OnShow", function()
		for _, g in ipairs(flow.groups) do
			if not g:IsPlaying() then g:Play() end
		end
	end)

	flows[#flows + 1] = flow
	bar.huiFlow = flow
	ApplyFlow(flow)
	return flow
end

function HUI:RefreshFlows()
	for _, flow in ipairs(flows) do ApplyFlow(flow) end
end
HUI:OnAnimChanged(function() HUI:RefreshFlows() end)

-- Vida baja: el agua corre el doble. Solo reinicia al cambiar de estado.
function HUI:SetFlowLow(bar, low)
	local flow = bar.huiFlow
	low = low and true or false
	if not flow or flow.low == low then return end
	flow.low = low
	ApplyFlow(flow)
end

local LOW_HP = 0.35

-- Solo donde la vida se puede leer (Forever; Retail con valores no secretos)
function HUI:UpdateFlowLow(bar, unit)
	-- (sin agua: ni se lee la vida; al encenderla vale el último estado
	-- hasta el siguiente cambio de vida)
	if not bar.huiFlow or not self:Anim("flow") then return end
	local hp, max, low = UnitHealth(unit), UnitHealthMax(unit), false
	if not (issecretvalue and (issecretvalue(hp) or issecretvalue(max))) then
		low = max > 0 and hp / max < LOW_HP
	end
	self:SetFlowLow(bar, low)
end

---------------------------------------------------------------------------
-- 2 · Rastro de daño
--
-- Una StatusBar blanca detrás del relleno que recibe el mismo valor con
-- medio segundo de retraso: con daño se ve el tramo perdido vaciándose y con
-- curas queda tapada, así que no se compara ningún valor (pueden ser
-- secretos). Es hija de la barra (se ve, se oculta y se desvanece con ella),
-- un nivel por debajo, y lleva su fondo: si no, el fondo la taparía.
---------------------------------------------------------------------------
local TRAIL_DELAY = 0.5
local SMOOTH = Enum and Enum.StatusBarInterpolation
	and Enum.StatusBarInterpolation.ExponentialEaseOut
local trails = {}
local watcher

local function Copy(trail, bar, value)
	trail:SetMinMaxValues(bar:GetMinMaxValues())
	trail:SetValue(value)
	-- lo que hubiera pendiente pasa a ser esto mismo: no lo pisa al vencer
	trail.due, trail.has = value, false
end

local function ApplyTrail(trail)
	local alpha = HUI:Anim("trail") and HUI:AnimLevel().trail or 0
	trail:SetStatusBarColor(1, 1, 1, alpha)
end

-- Con el GUID secreto SetBar no nota que la unidad es otra: avisan los eventos
local function OnUnitChanged(_, event)
	for _, trail in ipairs(trails) do
		local unit = trail.unit
		if unit and ((event == "PLAYER_TARGET_CHANGED" and unit == "target")
			or (event == "PLAYER_FOCUS_CHANGED" and unit == "focus")
			or (event == "INSTANCE_ENCOUNTER_ENGAGE_UNIT" and unit:match("^boss"))) then
			trail.snap = true -- si la barra se actualiza después que esto
			Copy(trail, trail.bar, trail.bar:GetValue()) -- y si ya lo hizo
		end
	end
end

-- El fondo pasa al rastro, con la forma del rastro en vez de la de la barra
local function Adopt(tex, trail, bar, mask)
	if not tex then return end
	for i = (tex.GetNumMaskTextures and tex:GetNumMaskTextures() or 0), 1, -1 do
		tex:RemoveMaskTexture(tex:GetMaskTexture(i))
	end
	local layer, sub
	if tex.GetDrawLayer then layer, sub = tex:GetDrawLayer() end
	tex:SetParent(trail)
	if layer then tex:SetDrawLayer(layer, sub) end
	tex:ClearAllPoints()
	tex:SetAllPoints(bar)
	if mask then tex:AddMaskTexture(mask) end
end

-- Llamar antes de AttachPrediction / AddFlow y de colgar textos de la barra
-- (la barra sube un nivel). El fondo: bar.bg y bar.huiInset, si los tiene.
function HUI:AddTrail(bar)
	if bar.huiTrail then return bar.huiTrail end
	if not (self.isMinimal or self.isAlegre) then return end
	if not watcher then
		watcher = CreateFrame("Frame")
		self:SafeRegister(watcher, "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED",
			"INSTANCE_ENCOUNTER_ENGAGE_UNIT")
		watcher:SetScript("OnEvent", OnUnitChanged)
	end

	local level = bar:GetFrameLevel()
	bar:SetFrameLevel(level + 1)
	local trail = CreateFrame("StatusBar", nil, bar)
	trail:SetFrameLevel(level)
	trail:SetAllPoints(bar)
	trail:SetStatusBarTexture(self.media.white)
	trail:SetMinMaxValues(bar:GetMinMaxValues())
	trail:SetValue(0)
	trail:SetReverseFill(bar:GetReverseFill())

	local mask
	if bar.huiMaskFile then
		mask = trail:CreateMaskTexture()
		mask:SetTexture(bar.huiMaskFile, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		mask:SetAllPoints(bar.huiMaskTo or bar)
		trail:GetStatusBarTexture():AddMaskTexture(mask)
	end
	Adopt(bar.bg, trail, bar, mask)
	Adopt(bar.huiInset, trail, bar, mask)

	trail.bar = bar
	-- un solo cierre por barra, reutilizado en cada espera
	trail.fire = function()
		trail:SetMinMaxValues(bar:GetMinMaxValues())
		if SMOOTH then trail:SetValue(trail.due, SMOOTH) else trail:SetValue(trail.due) end
		if trail.has then -- llegó otro valor mientras tanto
			trail.due, trail.has = trail.next, false
			C_Timer.After(TRAIL_DELAY, trail.fire)
		else
			trail.pending = false
		end
	end
	-- quien ponga el valor sin HUI:SetBar (vistas previas) no deja rastro viejo
	hooksecurefunc(bar, "SetValue", function(_, value)
		if not bar.huiSetting then Copy(trail, bar, value) end
	end)
	hooksecurefunc(bar, "SetReverseFill", function(_, on) trail:SetReverseFill(on) end)

	trails[#trails + 1] = trail
	bar.huiTrail = trail
	ApplyTrail(trail)
	return trail
end

-- Lo llama HUI:SetBar. isNew: la barra ha pasado a otra unidad (salta)
function HUI:TrailValue(bar, value, unit, isNew)
	local trail = bar.huiTrail
	trail.unit = unit or trail.unit
	if isNew or trail.snap or not self:Anim("trail") then
		trail.snap = false
		return Copy(trail, bar, value)
	end
	-- el máximo, ya: si no, al cambiar parecería que hay daño
	trail:SetMinMaxValues(bar:GetMinMaxValues())
	if trail.pending then
		trail.next, trail.has = value, true
	else
		trail.due, trail.has, trail.pending = value, false, true
		C_Timer.After(TRAIL_DELAY, trail.fire)
	end
end

HUI:OnAnimChanged(function()
	for _, trail in ipairs(trails) do ApplyTrail(trail) end
end)

-- Pieles que se tiran (UF:Rebuild, mini que cambia de tamaño): su agua y su
-- rastro salen de los registros para no recorrerlos ni hacerlos sonar más.
-- (Una tabla débil no bastaría: WoW no recoge nunca un marco.)
local function Under(region, root)
	while region do
		if rawequal(region, root) then return true end
		region = region:GetParent()
	end
	return false
end

function HUI:ReleaseAnim(root)
	for i = #flows, 1, -1 do
		local flow = flows[i]
		if Under(flow.clip, root) then
			for _, g in ipairs(flow.groups) do g:Stop() end
			flow.clip:Hide()
			table.remove(flows, i)
		end
	end
	for i = #trails, 1, -1 do
		if Under(trails[i], root) then table.remove(trails, i) end
	end
end

---------------------------------------------------------------------------
-- 3 · Onda y fundido (círculo; botones de acción, tooltips, botín, avisos)
--
-- Cada marco lleva su textura y su AnimationGroup hechas una sola vez
-- (MakeRipple / MakeFade, también para crearlas al construir) y se
-- repiten. Las dos van con un interruptor: opts.key, "fade" si no se dice
-- (los botones pasan "press"). Con su interruptor apagado no hacen nada, y
-- al apagarlo se para lo que estuviera sonando. Las opts se leen al crear.
---------------------------------------------------------------------------
local once = {} -- { g, key, tex? } de cada onda y cada fundido

-- Escala absoluta de una animación Scale (en clientes sin ella: false).
-- También la usa Tooltip.lua (HUI.ScaleFromTo)
local function ScaleFromTo(s, from, to, fromY, toY)
	if s.SetScaleFrom then
		s:SetScaleFrom(from, fromY or from)
		s:SetScaleTo(to, toY or to)
	elseif s.SetFromScale then
		s:SetFromScale(from, fromY or from)
		s:SetToScale(to, toY or to)
	else
		return false
	end
	return true
end

HUI.ScaleFromTo = ScaleFromTo

local function RippleAlpha(r)
	r.tex:SetVertexColor(r.col[1], r.col[2], r.col[3], HUI:AnimLevel().ripple)
end

-- Onda: un aro (ripple.tga) que crece de opts.from a opts.to (veces el
-- tamaño) mientras se apaga, en opts.dur s. opts.color = {r, g, b} (blanco).
function HUI:MakeRipple(frame, opts)
	if frame.huiRipple then return frame.huiRipple end
	opts = opts or {}
	local tex = frame:CreateTexture(nil, opts.layer or "OVERLAY")
	tex:SetTexture(self.media.agua.ripple)
	tex:SetPoint("CENTER")
	tex:Hide()
	local g = tex:CreateAnimationGroup()
	local s = g:CreateAnimation("Scale")
	s:SetDuration(opts.dur or 0.6)
	s:SetSmoothing("OUT")
	local a = g:CreateAnimation("Alpha")
	a:SetFromAlpha(1)
	a:SetToAlpha(0)
	a:SetDuration(opts.dur or 0.6)
	a:SetSmoothing("IN")
	g:SetScript("OnFinished", function() tex:Hide() end)
	g:SetScript("OnStop", function() tex:Hide() end)
	local r = { g = g, tex = tex, key = opts.key or "fade", col = opts.color or { 1, 1, 1 },
		from = opts.from or 0.55, to = opts.to or 1.35 }
	-- sin escala absoluta: la textura empieza pequeña y crece en proporción
	r.abs = ScaleFromTo(s, r.from, r.to)
	if not r.abs and s.SetScale then s:SetScale(r.to / r.from, r.to / r.from) end
	RippleAlpha(r)
	once[#once + 1] = r
	frame.huiRipple = r
	return r
end

-- size = lado del aro al tamaño normal. Si ya está sonando no la corta
-- (golpes seguidos: ondas una tras otra) salvo con opts.restart.
function HUI:PlayRipple(frame, size, opts)
	local key = opts and opts.key or (frame.huiRipple and frame.huiRipple.key) or "fade"
	if not self:Anim(key) then return false end
	local r = self:MakeRipple(frame, opts)
	if r.g:IsPlaying() then
		if not (opts and opts.restart) then return false end
		r.g:Stop()
	end
	local side = size * (r.abs and 1 or r.from)
	r.tex:SetSize(side, side)
	r.tex:Show()
	r.g:Play()
	return true
end

-- Fundido de entrada: alfa opts.alpha → 1 y escala opts.scale → 1 en
-- opts.dur s (por defecto 0, 0.88 y 0.45; el centro del círculo). Sobre
-- un marco o una textura; la región sigue con su alfa y escala de siempre.
function HUI:MakeFade(region, opts)
	if region.huiFade then return region.huiFade end
	opts = opts or {}
	local dur = opts.dur or 0.45
	local g = region:CreateAnimationGroup()
	local a = g:CreateAnimation("Alpha")
	a:SetFromAlpha(opts.alpha or 0)
	a:SetToAlpha(1)
	a:SetDuration(dur)
	a:SetSmoothing("OUT")
	local scale = opts.scale or 0.88
	if scale ~= 1 then
		local s = g:CreateAnimation("Scale")
		s:SetDuration(dur)
		s:SetSmoothing("OUT")
		-- (sin escala absoluta: solo el alfa)
		if not ScaleFromTo(s, scale, 1) then s:SetDuration(0) end
	end
	local f = { g = g, key = opts.key or "fade" }
	once[#once + 1] = f
	region.huiFade = f
	return f
end

function HUI:FadeIn(region, opts)
	local key = opts and opts.key or (region.huiFade and region.huiFade.key) or "fade"
	if not self:Anim(key) then return false end
	local f = self:MakeFade(region, opts)
	f.g:Stop()
	f.g:Play()
	return true
end

-- Ventanas y avisos (botín, tiradas, amigos, muertes): el fundido se hace
-- al construirlos y entra cada vez que se muestran
function HUI:FadeOnShow(frame)
	self:MakeFade(frame)
	frame:HookScript("OnShow", function(f) HUI:FadeIn(f) end)
end

-- Interruptor apagado: se para (y se oculta) lo que suene; intensidad nueva
HUI:OnAnimChanged(function()
	for _, o in ipairs(once) do
		if not HUI:Anim(o.key) then o.g:Stop() end
		if o.tex then RippleAlpha(o) end
	end
end)

---------------------------------------------------------------------------
-- 7 · Onda al pulsar
--
-- Sobre botones de Blizzard (protegidos): la textura y su grupo se crean al
-- vestirlos y los enganches solo la hacen sonar. Nada protegido.
---------------------------------------------------------------------------
-- el aro nace en el borde del icono y sale; cada pulsación lo reinicia
local PRESS = { key = "press", from = 0.75, to = 1.5, restart = true }

local function Press(btn)
	if HUI:Anim("press") then HUI:PlayRipple(btn, btn:GetWidth(), PRESS) end
end

local later -- botones vestidos en combate: su onda, al salir
local function PressLater(btn)
	if not later then
		later = { list = {} }
		later.f = CreateFrame("Frame")
		later.f:RegisterEvent("PLAYER_REGEN_ENABLED")
		later.f:SetScript("OnEvent", function()
			local list = later.list
			later.list = {}
			for b in pairs(list) do HUI:PressRipple(b) end
		end)
	end
	later.list[btn] = true
end

function HUI:PressRipple(btn)
	if btn.huiRipple or not (self.isMinimal or self.isAlegre) then return end
	-- vestido tarde, en combate: su onda se pone al salir de combate
	if InCombatLockdown() and btn:IsProtected() then return PressLater(btn) end
	self:MakeRipple(btn, PRESS)
	-- teclas: SetButtonState; ratón: OnMouseDown
	hooksecurefunc(btn, "SetButtonState", function(b, state)
		if state == "PUSHED" then Press(b) end
	end)
	btn:HookScript("OnMouseDown", Press)
end

---------------------------------------------------------------------------
-- 8 · Tinta en las reutilizaciones
--
-- Filo claro en el barrido. Blizzard vuelve a poner SetDrawEdge (y a veces
-- la textura) al actualizar: se apunta lo que pide, para devolverlo al
-- apagar, y se repone lo nuestro. Lo nuestro va en tabla aparte.
---------------------------------------------------------------------------
local BLIZZ_EDGE = [[Interface\Cooldown\edge]]
local inks = setmetatable({}, { __mode = "k" })

local function Secret(v) return issecretvalue and issecretvalue(v) end

local function Put(cd, s, method, ...)
	s.busy = true
	pcall(cd[method], cd, ...)
	s.busy = false
end

-- el filo de «pérdida de control» (rojo) se respeta: por ruta o por su
-- número de archivo (los que dan las rutas conocidas en este cliente)
local LOC_PATHS = { [[Interface\Cooldown\edge-LoC]], [[Interface\Cooldown\UI-HUD-ActionBar-LoC]] }
local LOC_IDS = {}
for _, path in ipairs(LOC_PATHS) do
	local id = GetFileIDFromPath and GetFileIDFromPath(path)
	if type(id) == "number" and not Secret(id) then LOC_IDS[id] = true end
end
HUI.LOC_IDS = LOC_IDS -- (pruebas)

local function IsLoC(tex)
	if Secret(tex) then return false end
	if type(tex) == "number" then return LOC_IDS[tex] == true end
	return type(tex) == "string" and tex:lower():find("loc", 1, true) ~= nil
end

local function Ink(cd, s)
	if HUI:Anim("ink") then
		s.on = true
		Put(cd, s, "SetDrawEdge", true)
		if not IsLoC(s.tex) then Put(cd, s, "SetEdgeTexture", HUI.media.agua.inkedge) end
	elseif s.on then
		s.on = false
		Put(cd, s, "SetDrawEdge", s.draw)
		-- con el color que pidió Blizzard (si pidió alguno)
		local c = s.col
		if c then Put(cd, s, "SetEdgeTexture", s.tex, c[1], c[2], c[3], c[4])
		else Put(cd, s, "SetEdgeTexture", s.tex) end
	end
end

function HUI:InkCooldown(cd)
	if not cd or inks[cd] or not (self.isMinimal or self.isAlegre) then return end
	if not (cd.SetDrawEdge and cd.SetEdgeTexture) then return end
	local s = { draw = false, tex = BLIZZ_EDGE }
	if cd.GetDrawEdge then
		local ok, v = pcall(cd.GetDrawEdge, cd)
		if ok and not Secret(v) then s.draw = v and true or false end
	end
	inks[cd] = s
	hooksecurefunc(cd, "SetDrawEdge", function(_, v)
		if s.busy then return end
		if Secret(v) then s.draw = false else s.draw = v and true or false end
		-- (si Blizzard ya pidió el filo, nada que reponer)
		if HUI:Anim("ink") and not s.draw then Put(cd, s, "SetDrawEdge", true) end
	end)
	hooksecurefunc(cd, "SetEdgeTexture", function(_, tex, r, g, b, a)
		if s.busy then return end
		-- (se guardan tal cual, sin mirarlos: pueden ser secretos)
		s.tex, s.col = tex, type(r) ~= "nil" and { r, g, b, a } or nil
		if HUI:Anim("ink") and not IsLoC(tex) then
			Put(cd, s, "SetEdgeTexture", HUI.media.agua.inkedge)
		end
	end)
	Ink(cd, s)
end

HUI:OnAnimChanged(function()
	for cd, s in pairs(inks) do Ink(cd, s) end
end)

---------------------------------------------------------------------------
-- 9 · Trazo de proc
--
-- Cuatro lados (texturas propias: arriba, derecha, abajo, izquierda) que
-- crecen desde su esquina uno detrás de otro, en el sentido del reloj.
---------------------------------------------------------------------------
local STROKE = 0.35
local SIDES = { -- esquina de la que sale y escala inicial (x, y)
	{ "TOPLEFT", 0.001, 1 }, { "TOPRIGHT", 1, 0.001 },
	{ "BOTTOMRIGHT", 0.001, 1 }, { "BOTTOMLEFT", 1, 0.001 },
}
local strokes = {}

-- edges = { top, right, bottom, left }; los grupos se crean una vez
function HUI:MakeStroke(edges)
	if edges.huiStroke then return edges.huiStroke end
	local st = { groups = {} }
	for i, side in ipairs(SIDES) do
		local g = edges[i]:CreateAnimationGroup()
		local s = g:CreateAnimation("Scale")
		s:SetDuration(STROKE / 4)
		s:SetOrigin(side[1], 0, 0)
		if not ScaleFromTo(s, side[2], 1, side[3], 1) then s:SetDuration(0) end
		g:SetScript("OnFinished", function()
			if not st.playing then return end
			if i < 4 then
				edges[i + 1]:Show()
				st.groups[i + 1]:Play()
			else
				st.playing = false
				if st.done then st.done() end
			end
		end)
		st.groups[i] = g
	end
	strokes[#strokes + 1] = st
	edges.huiStroke = st
	return st
end

function HUI:Stroking(edges)
	local st = edges.huiStroke
	if not (st and st.playing) then return false end
	for _, g in ipairs(st.groups) do
		if g:IsPlaying() then return true end
	end
	return false
end

function HUI:StopStroke(edges)
	local st = edges.huiStroke
	if not st then return end
	st.playing = false
	for _, g in ipairs(st.groups) do g:Stop() end
end

-- done() al terminar. Con «proc» apagado no hace nada y devuelve false: quien
-- llama enseña su filo de golpe, como siempre.
function HUI:StrokeIn(edges, done)
	if not self:Anim("proc") then return false end
	local st = self:MakeStroke(edges)
	self:StopStroke(edges)
	st.done, st.playing = done, true
	for i = 1, 4 do edges[i]:Hide() end
	edges[1]:Show()
	st.groups[1]:Play()
	return true
end

-- apagado a media pasada: se para y queda el filo entero
HUI:OnAnimChanged(function()
	if HUI:Anim("proc") then return end
	for _, st in ipairs(strokes) do
		if st.playing then
			st.playing = false
			for _, g in ipairs(st.groups) do g:Stop() end
			if st.done then st.done() end
		end
	end
end)
