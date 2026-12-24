-- Enso · Recursos: barras propias de PODER y RECURSO DE CLASE (ZEN y POP)
--
--   ██████████████████████░░░░░░░░  75      PODER (color del tipo de poder)
--   ████ ████ ████ ░░░░ ░░░░                RECURSO DE CLASE (un segmento por punto)
--
-- Qué recurso de clase hay lo decide UF.ClassResource() (lo mismo que usan
-- la barra de Player y los puntos del círculo). Cada segmento es una barra
-- de un punto (mín. i-1, máx. i) con el valor tal cual: vale con valores
-- secretos. Caballero de la muerte: 6 runas con su recarga.
--
-- SITIO de cada barra (db.cooldowns.res, perfil del estilo; ver RS:Cfg):
--   PODER: CD (soporte «res» de Cooldowns, en la pila de filas) · PLAYER
--          (lo dibuja Player, como siempre) · FREE (soporte propio en MOVE UI)
--   RECURSO DE CLASE: CD · CIRCLE (puntos del círculo) · PLAYER
-- Seguro: sin Cooldowns listo (módulo apagado o visor de esenciales de
-- Blizzard oculto), lo que estaba en CD lo dibuja Player; sin círculo (o
-- con sus puntos apagados), lo que estaba en CIRCLE también.
-- Solo ZEN y POP; en los demás estilos este módulo no hace nada y Player
-- sigue como siempre. Una barra que dibuja Player queda aparcada en un
-- contenedor oculto (RS.frame) y no se actualiza.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local RS = HUI:NewModule("Resources")
HUI.RS = RS

local W = 232       -- ancho hasta que RS:Place les da el suyo
local MAX_SEGS = 10 -- como los puntos del círculo
local IsSecret = issecretvalue or function() return false end
local MONO_PW = { 0.62, 0.62, 0.62 } -- (como Player con vida MONO)

local function UF() return HUI.UF end
local function CDM() return HUI.modules and HUI.modules.Cooldowns end

-- Alto de PODER y de RECURSO DE CLASE de serie según el estilo
function RS:Heights()
	if HUI.isAlegre then return 12, 8 end
	return 10, 6
end

---------------------------------------------------------------------------
-- Ajustes y sitio
---------------------------------------------------------------------------
-- vis / ooc: CUÁNDO SE VE y FUERA DE COMBATE, como las filas de Cooldowns
-- w: ancho con width = "OWN"
local DEF = { power = "CD", class = "CD", pos = "TOP", text = "NUM", width = "ROWS",
	vis = "ALWAYS", ooc = 100, w = 232 }
local SITES = {
	power = { CD = true, PLAYER = true, FREE = true },
	class = { CD = true, CIRCLE = true, PLAYER = true },
}

-- db.cooldowns.res con lo que falte de serie (hp / hc: altos del estilo)
function RS:Cfg()
	local db = HUI.db
	db.cooldowns = db.cooldowns or {}
	local c = db.cooldowns.res
	if type(c) ~= "table" then
		c = {}
		db.cooldowns.res = c
	end
	for k, v in pairs(DEF) do
		if c[k] == nil then c[k] = v end
	end
	local ph, ch = self:Heights()
	if c.hp == nil then c.hp = ph end
	if c.hc == nil then c.hc = ch end
	return c
end

-- Sitio de una barra (puro): sin Cooldowns listo, CD pasa a PLAYER; sin
-- círculo o con sus puntos apagados (circleOk falso), CIRCLE también, para
-- que el recurso de clase no se quede sin dibujar en ningún sitio
function RS.ResolveSite(kind, cfg, cdReady, circleOk)
	local ok = SITES[kind]
	local s = cfg and cfg[kind]
	if not (ok and ok[s]) then s = DEF[kind] end
	if s == "CD" and not cdReady then return "PLAYER" end
	if s == "CIRCLE" and not circleOk then return "PLAYER" end
	return s
end

-- El círculo puede dibujar los puntos: encendido (HUB › CIRCLE) y con
-- PUNTOS DE CLASE activados
function RS:CircleOk()
	if not (HUI.CircleOn and HUI:CircleOn()) then return false end
	local c = HUI.CircleCfg and HUI:CircleCfg()
	return not (type(c) == "table" and c.pips == false)
end

-- Solo ZEN y POP usan estas barras
function RS:Active() return (HUI.isMinimal or HUI.isAlegre) and true or false end

-- Cooldowns listo: el módulo activo y el visor de esenciales de Blizzard a la
-- vista (solo se lee). Con CUÁNDO SE VE = En combate (Modo edición) el visor
-- se oculta fuera de combate: también cuenta como listo, para que las barras
-- no salten de sitio en cada combate.
function RS:CdReady()
	local cd = CDM()
	if not (cd and cd.holders) then return false end
	local db = HUI.db.cooldowns
	if db and db.enabled == false then return false end
	local v = EssentialCooldownViewer
	if not v then return false end
	if v:IsShown() then return true end
	if v.GetSettingValue then
		local E = Enum and Enum.EditModeCooldownViewerSetting
		local V = Enum and Enum.CooldownViewerVisibleSetting
		local ok, val = pcall(v.GetSettingValue, v, (E and E.VisibleSetting) or 6)
		if ok and val ~= nil and not IsSecret(val) and val == ((V and V.InCombat) or 1) then return true end
	end
	return false
end

-- Para UF: "CD" | "PLAYER" | "FREE" | "CIRCLE"; nil = como siempre (otro
-- estilo, o este módulo aún sin arrancar / sin cargar: Player lo dibuja todo)
function HUI:ResSite(kind)
	local st = RS:Active() and RS.sites
	return st and st[kind] or nil
end

-- Hay algo en el soporte «res» de Cooldowns (si no, la pila se lo salta)
function RS:HasCD() return self.placedHas and true or false end
function RS:ResPos()
	if not self:HasCD() then return nil end
	return self:Cfg().pos == "BOTTOM" and "BOTTOM" or "TOP"
end

local function Valid(e)
	return not (C_EventUtils and C_EventUtils.IsEventValid) or C_EventUtils.IsEventValid(e)
end

---------------------------------------------------------------------------
-- Construcción
---------------------------------------------------------------------------
-- Barra con la textura y la forma del estilo (POP: PillBar desde UseBarTex;
-- ZEN: filo negro de 1 px, en la propia barra para que se oculte con ella)
local function Bar(parent)
	local bar = CreateFrame("StatusBar", nil, parent)
	HUI:UseBarTex(bar)
	bar:SetMinMaxValues(0, 1)
	bar:SetValue(0)
	local bg = bar:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetTexture(M.white)
	bg:SetVertexColor(unpack(C.bgHi))
	bar.bg = bg
	HUI:InsetTrack(bar)
	if not HUI.isAlegre then
		local o = bar:CreateTexture(nil, "BACKGROUND", nil, -8)
		o:SetTexture(M.white)
		o:SetVertexColor(0, 0, 0, 0.9)
		o:SetPoint("TOPLEFT", bar, "TOPLEFT", -1, 1)
		o:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 1, -1)
		bg:SetVertexColor(0, 0, 0, 0.5)
		bar.huiOutline = o
	end
	return bar
end

-- Gota: el relleno cae a su sitio (15 px desde arriba) mientras crece,
-- como los puntos del círculo (GOTAS DE RECURSO)
local function AddDrop(bar)
	local fill = bar:GetStatusBarTexture()
	if not fill then return end
	local g = fill:CreateAnimationGroup()
	local up = g:CreateAnimation("Translation")
	up:SetOffset(0, 15) up:SetDuration(0) up:SetOrder(1)
	local down = g:CreateAnimation("Translation")
	down:SetOffset(0, -15) down:SetDuration(0.45) down:SetOrder(2) down:SetSmoothing("OUT")
	local grow = g:CreateAnimation("Scale")
	grow:SetDuration(0.45) grow:SetOrder(2) grow:SetSmoothing("OUT")
	if grow.SetScaleFrom then grow:SetScaleFrom(0.3, 0.3) grow:SetScaleTo(1, 1)
	elseif grow.SetFromScale then grow:SetFromScale(0.3, 0.3) grow:SetToScale(1, 1)
	else grow:SetDuration(0) end
	bar.drop = g
end

-- n barras repartidas a lo ancho de owner, en anchos enteros (lo que sobra,
-- un punto más a las primeras): así todas las juntas miden igual
local function Spread(owner, bars, n)
	local w = math.floor((owner:GetWidth() or 0) + 0.5)
	local gap = HUI.isAlegre and 3 or 2
	local avail = math.max(n, w - (n - 1) * gap)
	local bw = math.floor(avail / n)
	local extra = avail - bw * n
	local x = 0
	for i = 1, n do
		local b = bars[i]
		local bwi = bw + (i <= extra and 1 or 0)
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", owner, "TOPLEFT", x, 0)
		b:SetPoint("BOTTOMLEFT", owner, "BOTTOMLEFT", x, 0)
		b:SetWidth(bwi)
		x = x + bwi + gap
	end
end

-- Runas: valores legibles (GetRuneCooldown); se repinta cada 0,1 s mientras
-- alguna se recarga (como las de Player)
local function RuneTick(holder, dt)
	holder.elapsed = (holder.elapsed or 0) + dt
	if holder.elapsed < 0.1 then return end
	holder.elapsed = 0
	local now, full = GetTime(), true
	for i, b in ipairs(holder.bars) do
		local start, duration, ready = GetRuneCooldown(i)
		local ok, v = pcall(function()
			if ready or not start or not duration or duration == 0 then return 1 end
			return math.min(1, (now - start) / duration)
		end)
		-- (si no se pudo leer: llena y atenuada, como las de Player; y se
		-- vuelve a mirar en el próximo tick)
		b:SetMinMaxValues(0, 1)
		b:SetValue(ok and v or 1)
		b:SetAlpha((ok and v >= 1) and 1 or 0.55)
		if not (ok and v >= 1) then full = false end
	end
	if full then holder:SetScript("OnUpdate", nil) end
end

function RS:Build()
	if self.frame then return end
	local ph, ch = self:Heights()
	-- contenedor provisional: oculto hasta que Cooldowns coloque las barras
	local frame = CreateFrame("Frame", "Enso_Resources", UIParent)
	frame:SetSize(W, ph + ch + 4)
	frame:SetPoint("CENTER", UIParent, "CENTER", 0, -120)
	frame:Hide()
	self.frame = frame

	-- PODER
	local box = CreateFrame("Frame", nil, frame)
	box:SetSize(W, ph)
	box:SetPoint("TOP", frame, "TOP", 0, 0)
	self.powerBox = box
	local p = Bar(box)
	p:SetAllPoints(box)
	p:SetStatusBarColor(0.3, 0.5, 1)
	HUI:AddFlow(p)
	-- el texto encima del agua (la capa del agua va un nivel por encima)
	local tf = CreateFrame("Frame", nil, p)
	tf:SetAllPoints(p)
	tf:SetFrameLevel(p:GetFrameLevel() + 3)
	p.text = HUI:CreateText(tf, HUI.isAlegre and 10 or 9, C.text, true)
	p.text:SetPoint("CENTER", p, "CENTER", 0, 0)
	p.textFrame = tf
	self.power = p

	-- RECURSO DE CLASE
	local cls = CreateFrame("Frame", nil, frame)
	cls:SetSize(W, ch)
	cls:SetPoint("TOP", box, "BOTTOM", 0, -4)
	cls.segs = {}
	for i = 1, MAX_SEGS do
		local s = Bar(cls)
		HUI:AddFlow(s) -- agua (solo ZEN y POP; sigue al relleno sin leer valores)
		AddDrop(s)
		s:Hide()
		cls.segs[i] = s
	end
	local runes = CreateFrame("Frame", nil, cls)
	runes:SetAllPoints(cls)
	runes.bars = {}
	for i = 1, 6 do
		runes.bars[i] = Bar(runes)
		HUI:AddFlow(runes.bars[i])
	end
	runes:Hide()
	cls.runes = runes
	cls:SetScript("OnSizeChanged", function() RS:LayoutClass() end)
	runes:SetScript("OnSizeChanged", function(r) Spread(r, r.bars, 6) end)
	Spread(runes, runes.bars, 6)
	self.class = cls

	self.textMode = self.textMode or "NUM"
	self.lastMax = {}
end

---------------------------------------------------------------------------
-- PODER
---------------------------------------------------------------------------
-- NUM: el número del juego (AbbreviateNumbers acepta secretos) · PCT:
-- UnitPowerPercent con la curva 0-100 de UF; en Forever, con los valores
-- legibles · NONE: sin texto
function RS:PaintText(ptype)
	local fs = self.power.text
	local mode = self.textMode
	fs:SetShown(mode ~= "NONE")
	if mode == "NONE" then return end
	ptype = ptype or UnitPowerType("player")
	if mode == "PCT" then
		local curve = HUI.PercentCurve and HUI.PercentCurve()
		if UnitPowerPercent and curve and pcall(function()
			fs:SetFormattedText("%.0f%%", UnitPowerPercent("player", ptype, false, curve))
		end) then return end
		local cur, max = UnitPower("player", ptype), UnitPowerMax("player", ptype)
		if not IsSecret(cur) and not IsSecret(max) and max > 0 then
			fs:SetFormattedText("%.0f%%", cur / max * 100)
		else
			fs:SetText("")
		end
		return
	end
	if not pcall(function() fs:SetText(AbbreviateNumbers(UnitPower("player", ptype))) end) then fs:SetText("") end
end

function RS:SetText(mode)
	self.textMode = (mode == "PCT" or mode == "NONE") and mode or "NUM"
	if self.power then self:PaintText() end
end

function RS:UpdatePower()
	local p = self.power
	local ptype, token = UnitPowerType("player")
	p:SetMinMaxValues(0, UnitPowerMax("player", ptype))
	HUI:SetBar(p, UnitPower("player", ptype), "player")
	if HUI.db.style and HUI.db.style.health == "MONO" then
		p:SetStatusBarColor(MONO_PW[1], MONO_PW[2], MONO_PW[3])
	else
		local c = (token and PowerBarColor[token]) or PowerBarColor[ptype] or { r = 0.3, g = 0.5, b = 1 }
		p:SetStatusBarColor(c.r, c.g, c.b)
	end
	self:PaintText(ptype)
end

---------------------------------------------------------------------------
-- RECURSO DE CLASE
---------------------------------------------------------------------------
-- cls.n: segmentos en uso (1 si el máximo es secreto y no se conoce otro)
function RS:LayoutClass()
	local cls = self.class
	if cls and cls.n then Spread(cls, cls.segs, cls.n) end
end

-- Color del recurso de clase (también la vista previa de HUB › Cooldowns):
-- runas, el de la spec (como Player); puntos, texto en ZEN y ámbar en POP
function RS:ClassColor(kind)
	local uf = UF() or {}
	if kind == "RUNES" then
		local GetSpec = (C_SpecializationInfo and C_SpecializationInfo.GetSpecialization) or GetSpecialization
		local GetInfo = (C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo) or GetSpecializationInfo
		local idx = GetSpec and GetSpec()
		local id = idx and GetInfo and GetInfo(idx)
		return (id and (uf.RUNE_COLORS or {})[id]) or C.text
	end
	return HUI.isAlegre and (uf.PIP_ON or C.accent) or C.text
end

-- Sitio que usa ahora una barra (el resuelto; antes de arrancar, el pedido)
function RS:Site(kind)
	local st = self.sites
	if st and st[kind] then return st[kind] end
	return RS.ResolveSite(kind, self:Cfg(), self:CdReady(), self:CircleOk())
end

-- event: el que llegó (nil = repintar todo). Las runas solo se repintan
-- con RUNE_POWER_UPDATE, cambio de spec, al entrar o al aparecer: no con
-- cada tick de poder rúnico.
local RUNE_EVENTS = { RUNE_POWER_UPDATE = true, PLAYER_SPECIALIZATION_CHANGED = true, PLAYER_ENTERING_WORLD = true }
function RS:UpdateClass(event)
	local cls = self.class
	local uf = UF()
	if not (uf and uf.ClassResource) then cls:Hide() return end
	local kind, ptype, max, classic = uf.ClassResource()
	local runesWere = cls.runes:IsShown()
	cls.runes:SetShown(kind == "RUNES")
	if kind == "RUNES" then
		cls:Show()
		if runesWere and event and not RUNE_EVENTS[event] then return end
		for _, s in ipairs(cls.segs) do s:Hide() end
		cls.n, cls.val = nil, nil
		local col = self:ClassColor("RUNES")
		for _, b in ipairs(cls.runes.bars) do b:SetStatusBarColor(col[1], col[2], col[3]) end
		cls.runes.elapsed = 1 -- (repinta ya)
		cls.runes:SetScript("OnUpdate", RuneTick)
		return
	end
	if kind ~= "POINTS" then
		cls.n, cls.val = nil, nil
		cls:Hide()
		return
	end

	local val
	if classic then val = GetComboPoints("player", "target") or 0
	else val = UnitPower("player", ptype) end
	-- máximo secreto: el último legible de ese recurso; si no hay, una barra
	local n, whole = nil, false
	if IsSecret(max) then
		n = self.lastMax[ptype]
		if not n then n, whole = 1, true end
	else
		self.lastMax[ptype] = max
		n = max
	end
	n = math.min(n, MAX_SEGS)

	-- gotas: valor legible que sube con los mismos segmentos que antes
	local readable = not IsSecret(val)
	local prev = (cls.n == n and cls.ptype == ptype and not whole) and cls.val or nil
	local drops = readable and prev and val > prev and HUI:Anim("drops")
	local relayout = cls.n ~= n
	cls.n, cls.ptype = n, ptype
	cls.val = (readable and not whole) and val or nil
	if relayout then self:LayoutClass() end

	local col = self:ClassColor(kind)
	for i = 1, n do
		local s = cls.segs[i]
		s:SetStatusBarColor(col[1], col[2], col[3])
		if whole then s:SetMinMaxValues(0, max) else s:SetMinMaxValues(i - 1, i) end
		s:SetValue(val)
		s:Show()
		if drops and s.drop and i > prev and i <= val then
			s.drop:Stop()
			s.drop:Play()
		end
	end
	for i = n + 1, MAX_SEGS do cls.segs[i]:Hide() end
	cls:Show()
end

function RS:Update(event)
	local st = self.sites
	if not (self.frame and st) then return end
	if st.power ~= "PLAYER" then self:UpdatePower() end
	if st.class == "CD" then
		self:UpdateClass(event)
		-- cambio de forma o de spec: aparece o se va el recurso de clase y la
		-- pila de Cooldowns se recoloca (sin hueco)
		if self.placed and self.class:IsShown() ~= self.placedClass then
			self:Place()
			-- soporte protegido en combate: sin sitio aún, no se enseña (se
			-- montaría sobre la primera fila); sale al recolocar tras el combate
			if self.pendingPlace and not self.placedClass then self.class:Hide() end
		end
	end
end

---------------------------------------------------------------------------
-- Colocación
---------------------------------------------------------------------------
local function Locked(f) return f and f.IsProtected and f:IsProtected() end

-- Ancho: el de la fila de esenciales (ROWS) o el propio (OWN)
function RS:Width()
	local c = self:Cfg()
	local own = math.max(40, tonumber(c.w) or DEF.w)
	if c.width == "OWN" then return own end
	-- (sin ancho de fila: esenciales en VERTICAL o sin Cooldowns, el propio)
	local cd = CDM()
	local w = cd and cd.RowsWidth and cd:RowsWidth()
	if type(w) == "number" and w > 0 then return w end
	return own
end

-- Soporte movible de PODER en FREE (se crea la primera vez)
function RS:Free()
	if self.free then return self.free end
	local f = CreateFrame("Frame", "Enso_ResPower", UIParent)
	f:SetSize(DEF.w, 10)
	f:SetFrameStrata("LOW")
	self.free = f
	HUI:MakeMovable(f, "respower", { "CENTER", "CENTER", 0, -150 }, { label = L["Poder"], mouseOnlyUnlocked = true })
	return f
end

-- Apila las barras en el soporte (de arriba abajo) y le da su tamaño
local function Stack(holder, items, w)
	local y = 0
	for i, it in ipairs(items) do
		if i > 1 then y = y + 4 end
		it:SetParent(holder)
		it:ClearAllPoints()
		it:SetPoint("TOP", holder, "TOP", 0, -y)
		it:SetWidth(w)
		y = y + (it:GetHeight() or 0)
	end
	holder:SetSize(w, math.max(1, y))
end

local function Park(self, f)
	f:SetParent(self.frame)
	f:ClearAllPoints()
	f:SetPoint("TOP", self.frame, "TOP", 0, 0)
end

-- Cada barra a su sitio y la pila de Cooldowns recolocada. Son marcos
-- propios (sin plantilla segura): se pueden mover en combate; si alguno
-- quedara protegido, al salir de combate.
function RS:Place()
	if not self.frame then return end
	local st = self.sites or {}
	local cd = CDM()
	local rh = cd and cd.resHolder
	if InCombatLockdown() and (Locked(rh) or Locked(self.free)) then
		self.pendingPlace = true
		return
	end
	local w = self:Width()
	local inCD = {}
	-- PODER
	local pHome = (st.power == "CD" and rh) or (st.power == "FREE" and self:Free()) or nil
	if pHome == rh and rh then
		inCD[#inCD + 1] = self.powerBox
	elseif pHome then
		Stack(pHome, { self.powerBox }, w)
	else
		Park(self, self.powerBox)
	end
	if self.free then
		local on = pHome == self.free
		self.free:SetShown(on)
		HUI.movables[self.free.huiKey] = on and self.free or nil
		-- (el recuadro de MOVE UI, como lo deja SetLocked)
		if self.free.huiOverlay then self.free.huiOverlay:SetShown(on and not HUI.db.locked) end
	end
	-- RECURSO DE CLASE (solo ocupa sitio si la clase tiene uno ahora)
	local cHome = st.class == "CD" and rh or nil
	self.placedClass = self.class:IsShown()
	if cHome and self.placedClass then
		inCD[#inCD + 1] = self.class
	elseif cHome then
		self.class:SetParent(rh)
	else
		Park(self, self.class)
	end
	if rh then
		if #inCD > 0 then Stack(rh, inCD, w) end
		rh:SetShown(#inCD > 0)
	end
	self.placedHas = #inCD > 0
	self.placed = true
	-- (al cambiar de padre: el texto sigue por encima del agua)
	self.power.textFrame:SetFrameLevel(self.power:GetFrameLevel() + 3)
	if cd and cd.Redock then cd:Redock() end
end

-- La fila de esenciales cambió de ancho (ROWS): las barras la siguen
function RS:OnRowsSized()
	if not (self.sites and self.placed) or self:Cfg().width ~= "ROWS" then return end
	local cd = CDM()
	local rh = cd and cd.resHolder
	if InCombatLockdown() and (Locked(rh) or Locked(self.free)) then
		self.pendingPlace = true
		return
	end
	local w = self:Width()
	for _, h in ipairs({ rh, self.free }) do
		if h and h:IsShown() then
			h:SetWidth(w)
			for _, b in ipairs({ self.powerBox, self.class }) do
				if b:GetParent() == h then b:SetWidth(w) end
			end
		end
	end
end

-- CUÁNDO SE VE / FUERA DE COMBATE, como las filas (alfa del soporte)
function RS:ApplyVis()
	if not self.sites then return end
	local c = self:Cfg()
	local combat = InCombatLockdown() or UnitAffectingCombat("player")
	local hostile = UnitExists("target") and UnitCanAttack("player", "target") and not UnitIsDead("target")
	if IsSecret(hostile) then hostile = true end
	local mode = c.vis
	local ooc = math.max(0, math.min(100, tonumber(c.ooc) or 100)) / 100
	local a = 1
	if HUI.db.locked and not (mode == "ALWAYS" and (ooc >= 1 or combat)) then
		local on = mode == "ALWAYS" or (mode == "COMBAT" and combat) or (mode == "ENEMY" and (hostile or combat))
		a = on and (combat and 1 or ooc) or 0
	end
	local cd = CDM()
	for _, h in ipairs({ cd and cd.resHolder or false, self.free or false }) do
		if h then h:SetAlpha(a) end
	end
end
function RS:OnLockChanged() self:ApplyVis() end

---------------------------------------------------------------------------
-- Eventos: los frecuentes solo si alguna barra la dibuja este módulo
---------------------------------------------------------------------------
local FREQUENT = { "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER" }
function RS:Listen()
	local ev = self.events
	local st = self.sites
	local need = (st and (st.power ~= "PLAYER" or st.class == "CD")) and true or false
	if not ev or need == self.listening then return end
	self.listening = need
	local power = Valid("UNIT_POWER_FREQUENT") and "UNIT_POWER_FREQUENT" or "UNIT_POWER_UPDATE"
	for _, e in ipairs({ power, FREQUENT[1], FREQUENT[2] }) do
		if Valid(e) then
			if need then ev:RegisterUnitEvent(e, "player") else ev:UnregisterEvent(e) end
		end
	end
	if Valid("RUNE_POWER_UPDATE") then
		if need then ev:RegisterEvent("RUNE_POWER_UPDATE") else ev:UnregisterEvent("RUNE_POWER_UPDATE") end
	end
end

-- Re-leer ajustes y sitios y colocarlo todo (HUB › Cooldowns › RECURSOS)
function RS:Apply()
	if not self.frame then return end
	if not self:Active() then self.sites = nil return end
	-- un soporte protegido en combate no se puede mover: se queda todo como
	-- está (sitios incluidos, para que Player no cambie a medias) hasta salir
	local cd = CDM()
	if InCombatLockdown() and (Locked(cd and cd.resHolder) or Locked(self.free)) then
		self.pendingApply = true
		return
	end
	self.pendingApply = nil
	local cfg = self:Cfg()
	local ready, circ = self:CdReady(), self:CircleOk()
	self.sites = { power = RS.ResolveSite("power", cfg, ready), class = RS.ResolveSite("class", cfg, ready, circ) }
	self:SetText(cfg.text)
	self.powerBox:SetHeight(math.max(2, tonumber(cfg.hp) or 10))
	self.class:SetHeight(math.max(2, tonumber(cfg.hc) or 6))
	self:Listen()
	self:Update()
	self:Place()
	local uf = UF()
	if uf and uf.ApplyResSites then uf:ApplyResSites() end
	self:ApplyVis()
	-- aviso de la migración: cuando las barras pasan de verdad a Cooldowns
	if HUI.db.resNotice == "DUE" and (self.sites.power == "CD" or self.sites.class == "CD") then
		HUI.db.resNotice = true
		-- (HUI:Print ya pone «Enso» delante)
		local msg = L["Enso: el poder y el recurso de clase ahora van con Cooldowns. Para devolverlos a Player: HUB › Cooldowns › RECURSOS."]
		HUI:Print((msg:gsub("^Enso:%s*", "")))
	end
end

-- Cooldowns listo cambió (visor oculto / a la vista): solo si cambia algún sitio
function RS:Refresh()
	if not (self.frame and self:Active()) then return end
	local cfg, ready = self:Cfg(), self:CdReady()
	local st = self.sites
	if st and st.power == RS.ResolveSite("power", cfg, ready)
		and st.class == RS.ResolveSite("class", cfg, ready, self:CircleOk()) then return end
	self:Apply()
end

-- OnShow / OnHide del visor de esenciales (solo un gancho de script: no se
-- tocan sus campos ni sus funciones)
function RS:HookViewer()
	local v = EssentialCooldownViewer
	if not v or self.viewerHooked == v then return end
	self.viewerHooked = v
	local function Later()
		if RS.refreshQueued then return end
		RS.refreshQueued = true
		C_Timer.After(0, function()
			RS.refreshQueued = nil
			RS:Refresh()
		end)
	end
	v:HookScript("OnShow", Later)
	v:HookScript("OnHide", Later)
end

-- Filas de Cooldowns sueltas (puro): el estándar de ZEN las deja así, con
-- la de utilidades justo bajo el círculo
function RS.FreeRows(cdb)
	if type(cdb) ~= "table" then return false end
	if cdb.place ~= nil and cdb.place ~= "CIRCLE" then return true end
	local r = type(cdb.rows) == "table" and cdb.rows or {}
	for _, k in ipairs({ "ess", "uti" }) do
		if type(r[k]) == "table" and r[k].free then return true end
	end
	return false
end

-- Una vez por perfil: los valores de serie (los recursos pasan a Cooldowns).
-- Con filas sueltas, POSICIÓN = ABAJO: encima de las filas las barras
-- chocarían con el círculo. El aviso en el chat, una vez en la cuenta y
-- solo cuando las barras pasan de verdad a Cooldowns (RS:Apply).
function RS:Migrate()
	if not self:Active() then return end
	local db = HUI.db
	db.cooldowns = db.cooldowns or {}
	if db.cooldowns.res ~= nil then return end
	local free = RS.FreeRows(db.cooldowns)
	local c = self:Cfg()
	if free then c.pos = "BOTTOM" end
	if not db.resNotice then db.resNotice = "DUE" end
end

---------------------------------------------------------------------------
-- Arranque
---------------------------------------------------------------------------
function RS:Enable()
	self:Build()
	local ev = CreateFrame("Frame")
	self.events = ev
	ev:SetScript("OnEvent", function(_, event, arg)
		if event == "ADDON_LOADED" then
			if arg == "Blizzard_CooldownViewer" then RS:HookViewer() RS:Refresh() end
			return
		end
		if event == "PLAYER_REGEN_ENABLED" or event == "PLAYER_REGEN_DISABLED" then
			if event == "PLAYER_REGEN_ENABLED" and RS.pendingApply then
				RS.pendingPlace = nil
				RS:Apply()
			elseif event == "PLAYER_REGEN_ENABLED" and RS.pendingPlace then
				RS.pendingPlace = nil
				-- (un recurso de clase que no se enseñó por falta de sitio, ya)
				if RS.sites and RS.sites.class == "CD" then RS:UpdateClass() end
				RS:Place()
			end
			return RS:ApplyVis()
		end
		if event == "PLAYER_TARGET_CHANGED" then
			RS:ApplyVis()
			-- Forever: los puntos de combo son del objetivo
			if not (HUI.IS_FOREVER and RS.listening) then return end
		end
		if event:sub(1, 5) == "UNIT_" and arg ~= "player" then return end
		if event == "PLAYER_ENTERING_WORLD" then
			RS:HookViewer()
			RS:Refresh()
		end
		RS:Update(event)
	end)
	-- otros estilos: nada (ni eventos ni barras a la vista)
	if not self:Active() then return end
	self:Migrate()
	HUI:SafeRegister(ev, "PLAYER_ENTERING_WORLD", "PLAYER_SPECIALIZATION_CHANGED", "UPDATE_SHAPESHIFT_FORM",
		"PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "PLAYER_TARGET_CHANGED", "ADDON_LOADED")
	self:HookViewer()
	self:Apply()
end
