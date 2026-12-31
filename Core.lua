-- Enso · Core
-- Namespace, paleta, base de datos, sistema de módulos, movers y comandos.

local ADDON, ns = ...

local HUI = CreateFrame("Frame")
ns.HUI = HUI
local L = ns.L
_G.Enso = HUI

-- WoW Forever (tipo de juego "camelot"): el MISMO motor 12.1 con contenido
-- vanilla; su TOC es 16001 (Classic Era = 115xx, Retail = 12xxxx). Un solo
-- addon para los dos: lo que no existe allá se desactiva con HUI.IS_FOREVER.
do
	local iface = select(4, GetBuildInfo())
	HUI.IS_FOREVER = type(iface) == "number" and iface >= 16000 and iface < 20000
end

---------------------------------------------------------------------------
-- Media y paleta
---------------------------------------------------------------------------
local PATH = [[Interface\AddOns\Enso\Media\]]

HUI.media = {
	path       = PATH,
	font       = PATH .. [[Fonts\ChakraPetch-Medium.ttf]],
	fontBold   = PATH .. [[Fonts\ChakraPetch-SemiBold.ttf]],
	white      = [[Interface\Buttons\WHITE8x8]],
	circleMask = [[Interface\CHARACTERFRAME\TempPortraitAlphaMask]],
}

-- { r, g, b, a } en 0..1
HUI.colors = {
	bg     = { 0.090, 0.090, 0.085, 0.92 }, -- fondo de panel
	bgHi   = { 0.140, 0.140, 0.130, 1.00 }, -- celdas / slots
	border = { 0.230, 0.230, 0.215, 1.00 }, -- bordes de 1px
	text   = { 0.933, 0.933, 0.925, 1.00 }, -- #EEEEEC
	dim    = { 0.540, 0.540, 0.530, 1.00 }, -- etiquetas
	led    = { 0.240, 0.860, 0.350, 1.00 }, -- LED verde
	ledOff = { 0.300, 0.300, 0.280, 1.00 },
	accent = { 1.000, 0.165, 0.102, 1.00 }, -- rojo SPEC (#FF2A1A)
	warn   = { 1.000, 0.700, 0.150, 1.00 },
	ink    = { 1, 1, 1, 1 },                -- contraste para brillos (ver Style.lua)
	screen = { 0.075, 0.075, 0.070, 0.94 }, -- pantalla oscura para texto de Blizzard
}

---------------------------------------------------------------------------
-- Utilidades
---------------------------------------------------------------------------
local function CopyDefaults(src, dst)
	for k, v in pairs(src) do
		if type(v) == "table" then
			if type(dst[k]) ~= "table" then dst[k] = {} end
			CopyDefaults(v, dst[k])
		elseif dst[k] == nil then
			dst[k] = v
		end
	end
	return dst
end

function HUI:Print(...)
	-- sin códigos (ZEN, POP, ESTELAR): «CM-1: …» sale como «Camp: …»
	if self.noCodes and ns.DecodeCodes then
		local t = { ... }
		for i = 1, select("#", ...) do
			if type(t[i]) == "string" and t[i]:find("%u%-%d") then t[i] = ns.DecodeCodes(t[i]) end
		end
		return print("|cff3fd0e0Enso|r", unpack(t, 1, select("#", ...)))
	end
	print("|cff3fd0e0Enso|r", ...)
end

-- Registra eventos solo si existen en esta versión del cliente
function HUI:SafeRegister(frame, ...)
	for i = 1, select("#", ...) do
		local ev = select(i, ...)
		if not (C_EventUtils and C_EventUtils.IsEventValid) or C_EventUtils.IsEventValid(ev) then
			frame:RegisterEvent(ev)
		end
	end
end

---------------------------------------------------------------------------
-- Módulos
---------------------------------------------------------------------------
HUI.modules, HUI.moduleOrder = {}, {}

function HUI:NewModule(name)
	local mod = { name = name }
	self.modules[name] = mod
	table.insert(self.moduleOrder, name)
	return mod
end

---------------------------------------------------------------------------
-- Movers: /enso unlock para arrastrar paneles
---------------------------------------------------------------------------
HUI.movables = {}

local function ValidPos(pos)
	return type(pos) == "table" and type(pos[1]) == "string" and type(pos[2]) == "string"
		and type(pos[3]) == "number" and type(pos[4]) == "number"
end

---------------------------------------------------------------------------
-- Perfiles de diseño (LAYOUTS): cada uno guarda posición, escala, opacidad y
-- si el panel está oculto. db.positions apunta siempre al perfil activo.
---------------------------------------------------------------------------
local LAYOUT_NAMES = { "A", "B", "C" }
HUI.LAYOUT_NAMES = LAYOUT_NAMES

function HUI:InitLayouts()
	local db = self.db
	db.layouts = db.layouts or {}
	if not db.layouts.A then
		-- El perfil A hereda las posiciones que ya tenías
		db.layouts.A = { positions = db.positions or {} }
	end
	for _, n in ipairs(LAYOUT_NAMES) do
		local l = db.layouts[n] or {}
		l.positions = l.positions or {}
		l.scales = l.scales or {}
		l.alphas = l.alphas or {}
		l.hidden = l.hidden or {}
		db.layouts[n] = l
	end
	db.layout = db.layout or "A"
	-- Diseño por personaje (Configuración > Profiles) o compartido por la cuenta
	local name = (self.char and self.char.perCharacter and self.char.layout) or db.layout
	if not db.layouts[name] then name = "A" end
	self.layout = db.layouts[name]
	self.layoutName = name
	db.positions = self.layout.positions
	db.unlock = db.unlock or { grid = true, snap = true, gridSize = 16 }
	if db.unlock.magnet == nil then db.unlock.magnet = true end
end

local function SavePosition(frame)
	local point, _, relPoint, x, y = frame:GetPoint()
	local pos = { point, relPoint, x, y }
	-- Nunca guardar una posición incompleta (rompería la carga siguiente)
	if ValidPos(pos) then HUI.db.positions[frame.huiKey] = pos end
end

-- Escala / opacidad / oculto del perfil activo
function HUI:ApplyLayout(frame)
	local l, key = self.layout, frame.huiKey
	if not l then return end
	-- Escala del panel × escala global de Enso (Configuración > General)
	local global = (self.db.style and self.db.style.uiScale) or 1
	if not InCombatLockdown() then
		local new, old = (l.scales[key] or 1) * global, frame:GetScale()
		-- Al cambiar la escala el panel crece o encoge desde su CENTRO y no se
		-- desplaza (las distancias guardadas van en unidades del propio panel).
		-- Al restaurar una posición NO: esa ya viene en la escala nueva.
		local cx, cy
		if not self.restoringPos and frame.huiScaleApplied and math.abs(new - old) > 0.0001
			and not frame.huiDock and frame:GetNumPoints() == 1 then
			local _, rel = frame:GetPoint(1)
			if rel == nil or rel == UIParent then
				local rl, rb, rw, rh = self:ScreenRect(frame)
				if rl then cx, cy = rl + rw / 2, rb + rh / 2 end
			end
		end
		frame:SetScale(new)
		if cx then
			local point, _, relPoint = frame:GetPoint(1)
			local fw, fh = frame:GetSize()
			local s = HUI.RelScale(frame)
			local w, h = fw * s, fh * s
			local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
			local function F(pt)
				pt = pt or "CENTER"
				local fx = pt:find("LEFT") and 0 or (pt:find("RIGHT") and 1 or 0.5)
				local fy = pt:find("BOTTOM") and 0 or (pt:find("TOP") and 1 or 0.5)
				return fx, fy
			end
			local ax, ay = F(point)
			local bx, by = F(relPoint)
			local x = ((cx - w / 2 + w * ax) - sw * bx) / s
			local y = ((cy - h / 2 + h * ay) - sh * by) / s
			frame:ClearAllPoints()
			frame:SetPoint(point, UIParent, relPoint, x, y)
			if key and self.db.positions then self.db.positions[key] = { point, relPoint, x, y } end
		end
		frame.huiScaleApplied = true
		if self.RefreshPixels then self:RefreshPixels() end -- líneas de 1 px con la escala nueva
	end
	local alpha = l.alphas[key] or 1
	if l.hidden[key] then alpha = self.db.locked and 0 or 0.3 end
	frame.huiAlpha = alpha
	frame:SetAlpha(alpha)
end

function HUI:RestorePosition(frame)
	-- Paneles fijos a un borde (IP-1 abajo a todo el ancho): se colocan solos
	if frame.huiDock then
		frame.huiDock()
		self:ApplyLayout(frame)
		return
	end
	self.restoringPos = true
	local okR, err = pcall(self.RestorePositionRaw, self, frame)
	self.restoringPos = nil
	if not okR then error(err, 0) end
end

function HUI:RestorePositionRaw(frame)
	local pos = self.db.positions[frame.huiKey]
	if not ValidPos(pos) then
		self.db.positions[frame.huiKey] = nil
		pos = frame.huiDefault
	end
	frame:ClearAllPoints()
	local x = pos[3]
	-- sitio de serie pegado a un lado: al lado de la zona de juego
	if pos == frame.huiDefault and not frame.huiOnScreen then
		local zl = self:ZoneRect() / HUI.RelScale(frame)
		if zl > 0 then x = pos[2]:find("LEFT") and x + zl or pos[2]:find("RIGHT") and x - zl or x end
	end
	local ok = pcall(frame.SetPoint, frame, pos[1], UIParent, pos[2], x, pos[4])
	if not ok then
		-- Posición guardada inválida: descartarla y usar la de por defecto
		self.db.positions[frame.huiKey] = nil
		local d = frame.huiDefault
		frame:ClearAllPoints()
		frame:SetPoint(d[1], UIParent, d[2], d[3], d[4])
	end
	self:ApplyLayout(frame)
end

---------------------------------------------------------------------------
-- Ajuste al soltar un panel (Alt = sin ajuste)
--   1. IMÁN: alinea un borde o el centro con el panel más cercano (bordes,
--      centros, o pegado a su lado con un hueco de 8), con el centro de la
--      pantalla o con el margen de los bordes de la pantalla.
--   2. REJILLA (SNAP): el eje que el imán no ajustó va a la rejilla.
-- Todo en unidades de UIParent (cada panel tiene su propia escala).
---------------------------------------------------------------------------
local MAG_DIST, MAG_GAP, MAG_EDGE = 10, 8, 8
HUI.MAG_GAP, HUI.MAG_EDGE = MAG_GAP, MAG_EDGE

local function RelScale(f) return f:GetEffectiveScale() / UIParent:GetEffectiveScale() end
HUI.RelScale = RelScale

-- Rectángulo del panel en unidades de UIParent: l, b, w, h
function HUI:ScreenRect(f)
	local l, b, w, h = f:GetRect()
	if not l or not w or w <= 0 then return end
	local s = RelScale(f)
	return l * s, b * s, w * s, h * s
end

-- Mejor ajuste por eje. Devuelve la nueva izquierda y la nueva base (o nil si
-- ese eje no se ajusta) y la posición de las guías (x vertical, y horizontal).
function HUI:Magnet(frame, l, b, w, h)
	local u = self.db.unlock
	if (u and u.magnet == false) or IsAltKeyDown() then return end
	local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
	local bestX, bestY = MAG_DIST + 0.01, MAG_DIST + 0.01
	local nl, nb, gx, gy

	local function TryX(edge, offset, target, guide)
		local d = math.abs(edge - target)
		if d < bestX then bestX, nl, gx = d, target - offset, guide or target end
	end
	local function TryY(edge, offset, target, guide)
		local d = math.abs(edge - target)
		if d < bestY then bestY, nb, gy = d, target - offset, guide or target end
	end
	local function X(target, guide) -- izquierda, centro y derecha contra un valor
		TryX(l, 0, target, guide) TryX(l + w / 2, w / 2, target, guide) TryX(l + w, w, target, guide)
	end
	local function Y(target, guide)
		TryY(b, 0, target, guide) TryY(b + h / 2, h / 2, target, guide) TryY(b + h, h, target, guide)
	end

	-- Pantalla: centro y márgenes
	TryX(l + w / 2, w / 2, sw / 2)
	TryY(b + h / 2, h / 2, sh / 2)
	TryX(l, 0, MAG_EDGE, 0) TryX(l + w, w, sw - MAG_EDGE, sw)
	TryY(b, 0, MAG_EDGE, 0) TryY(b + h, h, sh - MAG_EDGE, sh)

	for _, o in pairs(self.movables) do
		if o ~= frame and o:IsVisible() then
			local ol, ob, ow, oh = self:ScreenRect(o)
			if ol then
				X(ol) X(ol + ow / 2) X(ol + ow)
				Y(ob) Y(ob + oh / 2) Y(ob + oh)
				-- Pegado al lado (con hueco) si están a la misma altura / columna
				if b < ob + oh + 40 and b + h > ob - 40 then
					TryX(l, 0, ol + ow + MAG_GAP, ol + ow) TryX(l + w, w, ol - MAG_GAP, ol)
				end
				if l < ol + ow + 40 and l + w > ol - 40 then
					TryY(b, 0, ob + oh + MAG_GAP, ob + oh) TryY(b + h, h, ob - MAG_GAP, ob)
				end
			end
		end
	end
	return nl, nb, gx, gy
end

function HUI:SnapFrame(frame)
	if IsAltKeyDown() then return end
	local u = self.db.unlock or {}
	local s = RelScale(frame)
	local l, b, w, h = self:ScreenRect(frame)
	if not l then return end
	local nl, nb = self:Magnet(frame, l, b, w, h)
	if u.snap then
		local g = u.gridSize or 16
		nl = nl or math.floor(l / g + 0.5) * g
		nb = nb or math.floor(b / g + 0.5) * g
	end
	if not nl and not nb then return end
	frame:ClearAllPoints()
	frame:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", (nl or l) / s, (nb or b) / s)
end

-- Coloca un panel con el mismo punto en él y en la pantalla (x, y en
-- unidades de UIParent) y lo guarda en el perfil activo.
function HUI:PlaceFrame(frame, point, x, y)
	if frame.huiDock then return end
	local s = RelScale(frame)
	frame:ClearAllPoints()
	frame:SetPoint(point, UIParent, point, x / s, y / s)
	self.db.positions[frame.huiKey] = { point, point, x / s, y / s }
end

-- Centrar el panel en la pantalla: "H" (horizontal) o "V" (vertical)
function HUI:CenterFrame(frame, axis)
	if not frame or InCombatLockdown() then return end
	local l, b, w, h = self:ScreenRect(frame)
	if not l then return end
	self:CaptureUndo(frame)
	if axis == "H" then
		self:PlaceFrame(frame, "BOTTOM", 0, b)
	else
		self:PlaceFrame(frame, "LEFT", l, 0)
	end
	self:Sound("click")
end

---------------------------------------------------------------------------
-- Deshacer (Ctrl+Z en modo desbloqueado)
---------------------------------------------------------------------------
HUI.undo = {}

local function Copy(t)
	if type(t) ~= "table" then return t end
	local c = {}
	for k, v in pairs(t) do c[k] = v end
	return c
end

function HUI:CaptureUndo(frame)
	local key, l = frame.huiKey, self.layout
	table.insert(self.undo, {
		key = key, pos = Copy(self.db.positions[key]),
		scale = l.scales[key], alpha = l.alphas[key], hidden = l.hidden[key],
	})
	if #self.undo > 50 then table.remove(self.undo, 1) end
end

-- Varios paneles en un solo paso (p. ej. una distribución)
function HUI:CaptureUndoBatch(frames)
	local key, l = nil, self.layout
	local batch = {}
	for _, f in ipairs(frames) do
		key = f.huiKey
		batch[#batch + 1] = {
			key = key, pos = Copy(self.db.positions[key]),
			scale = l.scales[key], alpha = l.alphas[key], hidden = l.hidden[key],
		}
	end
	table.insert(self.undo, { batch = batch })
	if #self.undo > 50 then table.remove(self.undo, 1) end
end

function HUI:Undo()
	if InCombatLockdown() then return end
	local e = table.remove(self.undo)
	if not e then return self:Print(L["Nada que deshacer."]) end
	local l = self.layout
	for _, x in ipairs(e.batch or { e }) do
		self.db.positions[x.key] = x.pos
		l.scales[x.key], l.alphas[x.key], l.hidden[x.key] = x.scale, x.alpha, x.hidden
		local f = self.movables[x.key]
		if f then self:RestorePosition(f) end
	end
	self:NotifyUnlockUI()
end

---------------------------------------------------------------------------
-- Selección y ajustes del panel seleccionado
---------------------------------------------------------------------------
function HUI:NotifyUnlockUI()
	local m = self.modules.Unlock
	if m and m.Refresh then m:Refresh() end
end

function HUI:Select(frame)
	self.selected = frame
	for _, f in pairs(self.movables) do
		local a = (f == frame) and 0.45 or 0.22
		f.huiOverlayTex:SetVertexColor(self.colors.accent[1], self.colors.accent[2], self.colors.accent[3], a)
	end
	self:NotifyUnlockUI()
end

local function Clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end

function HUI:AdjustScale(frame, delta)
	if not frame or InCombatLockdown() then return end
	self:CaptureUndo(frame)
	local l, key = self.layout, frame.huiKey
	l.scales[key] = Clamp(math.floor(((l.scales[key] or 1) + delta) * 100 + 0.5) / 100, 0.5, 2)
	self:ApplyLayout(frame)
	-- DM-1 y DM-2 (daño y sanación) van siempre del mismo tamaño
	local twin = (key == "meter" and "meter2") or (key == "meter2" and "meter") or nil
	local tf = twin and self.movables[twin]
	if tf then
		self:CaptureUndo(tf)
		l.scales[twin] = l.scales[key]
		self:ApplyLayout(tf)
	end
	self:NotifyUnlockUI()
end

function HUI:AdjustAlpha(frame, delta)
	if not frame then return end
	self:CaptureUndo(frame)
	local l, key = self.layout, frame.huiKey
	l.alphas[key] = Clamp(math.floor(((l.alphas[key] or 1) + delta) * 100 + 0.5) / 100, 0.1, 1)
	self:ApplyLayout(frame)
	self:NotifyUnlockUI()
end

function HUI:ToggleHidden(frame)
	if not frame then return end
	self:CaptureUndo(frame)
	local l, key = self.layout, frame.huiKey
	l.hidden[key] = not l.hidden[key] or nil
	self:ApplyLayout(frame)
	self:NotifyUnlockUI()
end

function HUI:Nudge(frame, dx, dy)
	if not frame or InCombatLockdown() or frame.huiDock then return end
	self:CaptureUndo(frame)
	local point, rel, relPoint, x, y = frame:GetPoint()
	frame:ClearAllPoints()
	frame:SetPoint(point, rel, relPoint, x + dx, y + dy)
	SavePosition(frame)
end

function HUI:ResetFrame(frame)
	if not frame or InCombatLockdown() then return end
	self:CaptureUndo(frame)
	local l, key = self.layout, frame.huiKey
	self.db.positions[key] = nil
	l.scales[key], l.alphas[key], l.hidden[key] = nil, nil, nil
	self:RestorePosition(frame)
	self:NotifyUnlockUI()
end

function HUI:ResetAll()
	if InCombatLockdown() then return self:Print(L["No disponible en combate."]) end
	local l = self.layout
	wipe(l.positions) wipe(l.scales) wipe(l.alphas) wipe(l.hidden)
	wipe(self.undo)
	for _, f in pairs(self.movables) do self:RestorePosition(f) end
	self:NotifyUnlockUI()
	self:Print(L["Perfil "] .. (self.layoutName or "A") .. L[" restablecido."])
end

function HUI:ApplyAllLayouts()
	if InCombatLockdown() then return end
	for _, f in pairs(self.movables) do self:ApplyLayout(f) end
end

function HUI:SetLayout(name, quiet)
	if InCombatLockdown() or not self.db.layouts[name] then return end
	if self.char and self.char.perCharacter then self.char.layout = name else self.db.layout = name end
	self.layoutName = name
	self.layout = self.db.layouts[name]
	self.db.positions = self.layout.positions
	wipe(self.undo)
	for _, f in pairs(self.movables) do self:RestorePosition(f) end
	self:NotifyUnlockUI()
	if not quiet then self:Print(L["Perfil de diseño: "] .. name) end
end

---------------------------------------------------------------------------
-- Movers
---------------------------------------------------------------------------
-- Permite que un hijo (p. ej. una celda clicable) también arrastre al padre
function HUI:ForwardDrag(child, frame)
	child:RegisterForDrag("LeftButton")
	child:SetScript("OnDragStart", function() frame:GetScript("OnDragStart")(frame) end)
	child:SetScript("OnDragStop", function() frame:GetScript("OnDragStop")(frame) end)
end

-- opts.mouseOnlyUnlocked: el frame solo captura el ratón en modo desbloqueado
-- (útil para soportes invisibles que no deben bloquear clics al mundo)
-- Arrastre propio (sin StartMoving): sigue al cursor recolocando el panel
-- contra UIParent. Lo usan los soportes con marcos seguros dentro (UF-2)
-- a los que el arrastre del juego dejaba sin anclaje (desaparecían).
function HUI:ManualDragStart(f)
	local l, b = self:ScreenRect(f)
	if not l then return end
	local es = UIParent:GetEffectiveScale()
	local cx, cy = GetCursorPosition()
	f.huiDragFrom = { l = l, b = b, x = cx / es, y = cy / es }
	local d = self.manualDragger or CreateFrame("Frame")
	self.manualDragger = d
	d.f = f
	d:SetScript("OnUpdate", function(self)
		local fr = self.f
		local st = fr and fr.huiDragFrom
		if not st or InCombatLockdown() then return self:SetScript("OnUpdate", nil) end
		local x, y = GetCursorPosition()
		local e = UIParent:GetEffectiveScale()
		local s = HUI.RelScale(fr)
		fr:ClearAllPoints()
		fr:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", (st.l + x / e - st.x) / s, (st.b + y / e - st.y) / s)
		-- se soltó el botón sin OnDragStop (fuera de la ventana...): terminar igual
		if not IsMouseButtonDown("LeftButton") then
			local stop = fr:GetScript("OnDragStop")
			if stop then stop(fr) end
			HUI:ManualDragStop(fr)
		end
	end)
end

function HUI:ManualDragStop(f)
	f.huiDragFrom = nil
	local d = self.manualDragger
	if d and d.f == f then d:SetScript("OnUpdate", nil) d.f = nil end
end

function HUI:MakeMovable(frame, key, default, opts)
	frame.huiKey, frame.huiDefault = key, default
	frame.huiMouseOnlyUnlocked = opts and opts.mouseOnlyUnlocked
	frame.huiLabel = (opts and opts.label) or key:upper()
	self.movables[key] = frame

	frame:SetMovable(true)
	frame:SetClampedToScreen(true)
	frame:EnableMouse(not (frame.huiMouseOnlyUnlocked and self.db.locked))
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", function(f)
		-- Los paneles con frames seguros (unit frames, barras) no se pueden mover en combate
		-- (uno colocado que se puede soltar, p. ej. las filas de CD-1, se suelta aquí)
		if f.huiDock and f.huiUndock and not HUI.db.locked and not InCombatLockdown() then f.huiUndock() end
		if not HUI.db.locked and not InCombatLockdown() and not f.huiDock then
			HUI:CaptureUndo(f)
			if f.huiManualDrag then HUI:ManualDragStart(f) else f:StartMoving() end
			HUI.dragging = f
			local um = HUI.modules.Unlock
			if um and um.StartGuides then um:StartGuides(f) end
		end
	end)
	frame:SetScript("OnDragStop", function(f)
		if f.huiDock then return end
		if HUI.dragging ~= f then return end
		-- Entró el combate a mitad del arrastre: un marco protegido no se puede
		-- soltar ahora (ADDON_ACTION_BLOCKED); se suelta y guarda al salir
		if InCombatLockdown() and f.IsProtected and f:IsProtected() then
			local ev = CreateFrame("Frame")
			ev:RegisterEvent("PLAYER_REGEN_ENABLED")
			ev:SetScript("OnEvent", function(e)
				e:UnregisterAllEvents()
				if f.huiManualDrag then HUI:ManualDragStop(f) else f:StopMovingOrSizing() end
				HUI.dragging = nil
				SavePosition(f)
			end)
			return
		end
		if f.huiManualDrag then HUI:ManualDragStop(f) else f:StopMovingOrSizing() end
		HUI.dragging = nil
		local um = HUI.modules.Unlock
		if um and um.StopGuides then um:StopGuides() end
		if not HUI.db.locked then
			HUI:SnapFrame(f)
			SavePosition(f)
			HUI:Select(f)
		end
	end)

	-- Capa de desbloqueo: solo existe en modo desbloqueado y va POR ENCIMA de
	-- todos los hijos (botones de acción, marcos seguros...), así que se puede
	-- arrastrar el panel desde cualquier punto.
	--   clic izquierdo = seleccionar · arrastrar = mover · rueda = escala
	--   clic derecho = sus ajustes en HUB-1 (el modo mover sigue; ESC termina)
	local ovf = CreateFrame("Button", nil, frame)
	ovf:SetAllPoints()
	ovf:SetFrameLevel(frame:GetFrameLevel() + 20)
	ovf:RegisterForDrag("LeftButton")
	ovf:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	ovf:SetScript("OnDragStart", function() frame:GetScript("OnDragStart")(frame) end)
	ovf:SetScript("OnDragStop", function() frame:GetScript("OnDragStop")(frame) end)
	ovf:SetScript("OnClick", function(_, button)
		if button == "RightButton" then
			if HUI.OpenSettingsFor then HUI:OpenSettingsFor(frame) else HUI:SetLocked(true) end
		else
			HUI:Select(frame)
		end
	end)
	ovf:EnableMouseWheel(true)
	ovf:SetScript("OnMouseWheel", function(_, delta) HUI:AdjustScale(frame, delta * 0.05) end)

	local ov = ovf:CreateTexture(nil, "OVERLAY", nil, 7)
	ov:SetAllPoints()
	ov:SetTexture(self.media.white)
	ov:SetVertexColor(self.colors.accent[1], self.colors.accent[2], self.colors.accent[3], 0.22)
	local label = self:CreateText(ovf, 10, self.colors.text, true)
	label:SetPoint("CENTER")
	label:SetText(HUI:ShowLabel(frame.huiLabel))

	ovf:SetShown(not self.db.locked)
	frame.huiOverlay, frame.huiOverlayTex = ovf, ov
	if self.isMinimal then self:MinimalBare(frame) end

	self:RestorePosition(frame)
end

function HUI:SetLocked(locked)
	if InCombatLockdown() then return self:Print(L["No disponible en combate."]) end
	self.db.locked = locked
	self:Sound(locked and "lock" or "toggle")
	if locked then self.selected = nil end
	for _, f in pairs(self.movables) do
		f.huiOverlay:SetShown(not locked)
		if f.huiMouseOnlyUnlocked then f:EnableMouse(not locked) end
		self:ApplyLayout(f) -- los paneles ocultos se ven tenues mientras editas
		if self.isMinimal then self:MinimalBare(f) end
	end
	-- Avisar a los módulos (p. ej. para mostrar paneles que normalmente
	-- están ocultos, como el de grupo o el de mascota, y poder moverlos)
	for _, name in ipairs(self.moduleOrder) do
		local mod = self.modules[name]
		if mod.OnLockChanged then mod:OnLockChanged(locked) end
	end
	self:Print(locked and L["Paneles bloqueados."]
		or L["Modo de edición: arrastra, rueda = escala, flechas = mover, clic derecho = ajustes, Ctrl+Z = deshacer, ESC = terminar."])
end

---------------------------------------------------------------------------
-- Arranque
---------------------------------------------------------------------------
local defaults = {
	locked = true,
	sound = true,
	positions = {},
	databar = { enabled = true },
	menu = { enabled = true },
	chat = { enabled = true, font = true },
	objectives = { enabled = true },
	unitframes = { enabled = true, hideBlizzard = true,
		shape = "TACTICAL", line = "SOLID", lineColor = "ACCENT", gap = 380, healthText = "NUMBER",
		cast = true, auras = true, tot = true, pet = true, classPower = true },
	console = { enabled = true },
	actionbars = { enabled = true },
	-- placas (Modules/Plates.lua); looks = cambios del usuario por estilo. Apagadas
	-- aquí: las enciende el instalador o la pregunta a quien ya usaba Enso
	plates = { enabled = false, scale = 1, looks = {} },
	party = { enabled = true, hideBlizzard = true },
	cooldowns = { enabled = true },
	extras = { enabled = true },
	raid = { enabled = true, hideBlizzard = true },
	tooltip = { enabled = true },
	inventory = { enabled = true },
	character = { enabled = true, replaceKey = true, inspect = true },
	vendor = { autoSell = true, autoRepair = true, guildRepair = true },
	ammo = { enabled = true, warn = 200, alert = 50 },
	skins = { enabled = true, gamemenu = true, worldmap = true, spells = true, guildbank = true },
	bank = { enabled = true },
	stock = { enabled = true, tooltip = true },
	threat = { enabled = true, sound = true },
	fishing = { enabled = true, doubleClick = true },
	mythic = { enabled = true },
	skyriding = { enabled = true },
	raidcds = { enabled = true, mode = "instance" },
	qol = { enabled = true, mailAlts = true, bulkBuy = true, stackSplit = true },
	reminders = { enabled = true, mode = "instance", consumables = true, raidBuffs = true },
	professions = { enabled = true },
	mountbar = { enabled = true },
	-- taller (Modules/Workshop.lua); chars = reutilizaciones y concentración por personaje
	workshop = { enabled = true, quality = 2, level = 0, bind = "ALL", keepBetter = true, wheel = true, notify = true },
	camp = { enabled = true, place = "player" },
	upgrades = { enabled = true, tooltip = true, column = true, warn = true, autoOpen = true, scanOnOpen = true, nextLevels = false, minGain = 0.5, trainLevels = 2, mount = true, mountGold = 50 },
}

HUI:RegisterEvent("ADDON_LOADED")
HUI:RegisterEvent("PLAYER_LOGIN")
HUI:SetScript("OnEvent", function(self, event, arg1)
	if event == "ADDON_LOADED" and arg1 == ADDON then
		EnsoDB = CopyDefaults(defaults, EnsoDB or {})
		self.db = EnsoDB
		ns.SetLang(self.db.lang) -- idioma elegido a mano (nil = el del cliente)
		EnsoCharDB = EnsoCharDB or {} -- datos por personaje
		self.char = EnsoCharDB
		self.db.taint = nil -- registro temporal de las barras (quitado en la 1.7.0)
		self:InitLayouts()
		self.db.style = self.db.style or {}
		if self.ApplyStyle then self:ApplyStyle() end -- Style.lua: tema, acento, fuente
		-- MINIMAL: ajustes del estándar antes de crear los módulos (Arrange.lua)
		if self.isMinimal and self.ApplyMinimalStd then self:ApplyMinimalStd() end
		-- MINIMAL (2026-12-22): sin el panel de clase (CL-1); las barras lo sustituyen.
		-- Una vez: MODULES lo vuelve a encender
		-- ZEN (2026-12-22): sin CL-1 la munición no se veía; AM-1 se enciende una vez
		if self.isMinimal and not self.db.minAmmoOn then
			self.db.minAmmoOn = true
			self.db.ammo = self.db.ammo or {}
			self.db.ammo.enabled = true
		end
		if self.isMinimal and not self.db.minClassOff then
			self.db.minClassOff = true
			self.db.classpanel = self.db.classpanel or {}
			self.db.classpanel.enabled = false
		end
		self:UnregisterEvent("ADDON_LOADED")
	elseif event == "PLAYER_LOGIN" then
		-- antes que nada: la copia de la interfaz de antes (Before.lua)
		local ok, err = pcall(ns.Before.Take)
		if not ok then geterrorhandler()(err) end
		self:StartModules()
		if not self:Waiting() then C_Timer.After(3, function() HUI:MigrateBindings() end) end
	end
end)

-- Crea los módulos encendidos. En espera (Before.lua), solo el instalador.
function HUI:StartModules()
	local waiting = self:Waiting()
	for _, name in ipairs(self.moduleOrder) do
		local mod = self.modules[name]
		local cfg = self.db[name:lower()]
		if mod.Enable and (not waiting or name == "Installer") and (not cfg or cfg.enabled ~= false) then
			-- Un módulo que falle NO debe impedir que carguen los demás.
			-- El error se sigue mostrando (BugSack) gracias a geterrorhandler.
			-- (y queda guardado en db.debug.moduleErrors para revisarlo fuera del juego)
			local ok = xpcall(mod.Enable, function(err)
				self.db.debug = self.db.debug or {}
				self.db.debug.moduleErrors = self.db.debug.moduleErrors or {}
				self.db.debug.moduleErrors[name] = date("%Y-%m-%d %H:%M") .. " · " .. tostring(err) .. "\n" .. (debugstack(2, 12, 0) or "")
				return geterrorhandler()(err)
			end, mod)
			if not ok then
				self.failed = self.failed or {}
				table.insert(self.failed, name)
				self:Print(L["El módulo "] .. name .. L[" falló al cargar; el resto sigue funcionando."])
			end
		end
	end
end

-- 2026-12-23: HardwareUI pasó a llamarse Enso. Los atajos asignados a los
-- comandos de antes pasan a los nuevos (una vez; fuera de combate).
function HUI:MigrateBindings()
	if not (GetBindingKey and SetBinding and SaveBindings) then return end
	if InCombatLockdown() then
		C_Timer.After(5, function() HUI:MigrateBindings() end)
		return
	end
	local changed = false
	local function Move(old, new)
		for _, k in ipairs({ GetBindingKey(old) }) do
			if k and GetBindingAction(k) == old and SetBinding(k, new) then changed = true end
		end
	end
	for _, n in ipairs({ "CONFIG", "MOVE", "DRAWER", "APPS", "CHATCOPY", "TELEPORTS", "QUICKBIND" }) do
		Move("HARDWARE" .. "UI_" .. n, "ENSO_" .. n)
	end
	Move("CLICK Hardware" .. "UI_CampButton:LeftButton", "CLICK Enso_CampButton:LeftButton")
	Move("CLICK Hardware" .. "UI_Quickdraw:LeftButton", "CLICK Enso_Quickdraw:LeftButton")
	if changed then SaveBindings(GetCurrentBindingSet()) end
end

---------------------------------------------------------------------------
-- Comandos
---------------------------------------------------------------------------
-- Los módulos pueden añadir comandos: HUI:RegisterCommand("chat", "descripción", func)
HUI.commands = {}

function HUI:RegisterCommand(cmd, help, func)
	self.commands[cmd] = { help = help, func = func }
end

-- Modos de prueba: HUI:RegisterTest("party", func) → /enso test party
HUI.tests = {}
function HUI:RegisterTest(name, func) self.tests[name] = func end
HUI:RegisterCommand("test", L["modos de prueba: /enso test <party|boss|...>"], function(arg)
	local fn = HUI.tests[arg]
	if fn then
		fn()
	else
		local names = {}
		for n in pairs(HUI.tests) do table.insert(names, n) end
		table.sort(names)
		HUI:Print(L["Uso: /enso test <"] .. table.concat(names, "|") .. ">")
	end
end)

-- Cada comando tiene nombre en español y en inglés, y valen los dos en
-- cualquier cliente. CMD_ALIAS = inglés de los que nacieron en español;
-- CMD_ES = español de los que nacieron en inglés.
HUI.CMD_ALIAS = { fishing = "pesca", mounts = "monturas", search = "buscar", consumables = "consumibles",
	bank = "banco", reminders = "recordatorios", camp = "campamento", template = "plantilla", upgrades = "mejoras",
	objectives = "objetivos", restore = "volver", rest = "descanso", news = "novedades", workshop = "taller", wings = "alas" }
HUI.CMD_ES = { bolsas = "bags", personaje = "char", configuracion = "config", instalar = "install", municion = "ammo",
	botin = "loot", banda = "raid", cajon = "drawer", minijuegos = "arcade", placas = "np", teclas = "kb", fuente = "chatfont",
	marcos = "uf", amigos = "toast", golpe = "swing", anillo = "qd", clic = "click", prueba = "test", combate = "ct",
	edicion = "editmode", nivel = "levelup", estilo = "style", rendimiento = "perf", bloqueos = "blocked", diagnostico = "debug",
	mover = "unlock", bloquear = "lock", reiniciar = "reset", ayuda = "help" }
-- Primera palabra detrás del comando (menos en «buscar», que es texto libre)
HUI.ARG_ALIAS = { instance = "instancia", always = "siempre", test = "prueba", update = "actualizar", join = "juntar",
	scan = "escaneo", reiniciar = "reset", columnas = "cols", columns = "cols" }
HUI.TEST_ALIAS = { grupo = "party", banda = "raid", jefe = "boss", lanzamiento = "cast", tiradas = "lootroll", objectives = "objetivos" }
local ES_OF, EN_OF = {}, {}
for en, es in pairs(HUI.CMD_ALIAS) do EN_OF[es] = en end
for es, en in pairs(HUI.CMD_ES) do ES_OF[en] = es end

-- → nombre en español, nombre en inglés
function HUI:CommandNames(cmd) return ES_OF[cmd] or cmd, EN_OF[cmd] or cmd end

-- «/enso bolsas · bags»: primero el del idioma de la interfaz
function HUI:CommandLabel(cmd)
	local es, en = self:CommandNames(cmd)
	if es == en then return "/enso " .. cmd end
	if ns.LANG == "en" then es, en = en, es end
	return "/enso " .. es .. " · " .. en
end

local TILDES = { ["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["Á"] = "a", ["É"] = "e", ["Í"] = "i", ["Ó"] = "o", ["Ú"] = "u" }

SLASH_ENSO1 = "/enso"
SLASH_ENSO2 = "/hui" -- (el comando de antes sigue valiendo)
SlashCmdList.ENSO = function(msg)
	msg = (msg or ""):lower():trim()
	local cmd, rest = msg:match("^(%S*)%s*(.-)$")
	cmd = (cmd or ""):gsub("\195[\128-\191]", TILDES)
	cmd = HUI.CMD_ALIAS[cmd] or HUI.CMD_ES[cmd] or cmd
	-- en espera no hay módulos: solo el instalador y la vuelta atrás
	if HUI:Waiting() and cmd ~= "volver" and not (cmd == "install" and not HUI.db.off) then
		if msg == "" or cmd == "install" then return HUI:OpenWaiting() end
		return HUI:WaitingNotice()
	end
	if HUI.commands[cmd] and cmd ~= "buscar" then
		local names = cmd == "test" and HUI.TEST_ALIAS or HUI.ARG_ALIAS
		rest = rest:gsub("^(%S+)", function(a) return names[a] end)
	end
	if HUI.commands[cmd] then
		HUI.commands[cmd].func(rest)
	elseif cmd == "unlock" then
		HUI:SetLocked(false)
	elseif cmd == "lock" then
		HUI:SetLocked(true)
	elseif cmd == "reset" then
		HUI:ResetAll()
	elseif msg == "" and HUI.ToggleConfig then
		HUI:ToggleConfig() -- /enso sin nada = configuración
	else
		HUI:Print(L["Comandos: %s"]:format(HUI:CommandLabel("unlock") .. "  " .. HUI:CommandLabel("lock") .. "  " .. HUI:CommandLabel("reset")))
		for c, def in pairs(HUI.commands) do
			HUI:Print("  " .. HUI:CommandLabel(c) .. " — " .. def.help)
		end
	end
end

---------------------------------------------------------------------------
-- /enso perf: cuánto tiempo de CPU usa Enso (perfilador de Blizzard)
-- Muestra un resumen y lo guarda en EnsoDB.debug.perf (se escribe en
-- disco con /reload, para poder revisarlo fuera del juego).
---------------------------------------------------------------------------
HUI:RegisterCommand("perf", L["medir el uso de CPU del addon"], function()
	local P, E = C_AddOnProfiler, Enum.AddOnProfilerMetric
	if not (P and P.IsEnabled and P.IsEnabled() and E) then
		return HUI:Print(L["El perfilador de addons no está disponible."])
	end
	local function m(metric) return P.GetAddOnMetric(ADDON, metric) end
	local perf = {
		time = date("%H:%M:%S"),
		fps = math.floor(GetFramerate() + 0.5),
		recentMs = m(E.RecentAverageTime),
		sessionMs = m(E.SessionAverageTime),
		peakMs = m(E.PeakTime),
		over5ms = m(E.CountTimeOver5Ms),
		over10ms = m(E.CountTimeOver10Ms),
		allAddonsRecentMs = P.GetOverallMetric(E.RecentAverageTime),
		appRecentMs = P.GetApplicationMetric(E.RecentAverageTime),
		top = {},
	}
	for _, r in ipairs(P.GetTopKAddOnsForMetric(E.RecentAverageTime, 6) or {}) do
		table.insert(perf.top, string.format("%s = %.3f ms", r.addOnName, r.metricValue))
	end
	HUI.db.debug = HUI.db.debug or {}
	HUI.db.debug.perf = perf
	HUI:Print(string.format(L["CPU: %.3f ms/fotograma (media reciente) · pico %.1f ms · todos los addons %.3f ms · fotograma total %.2f ms · %d FPS"],
		perf.recentMs, perf.peakMs, perf.allAddonsRecentMs, perf.appRecentMs, perf.fps))
	HUI:Print(L["Guardado. Haz /reload si quieres que lo revise."])
end)

---------------------------------------------------------------------------
-- Edit Mode de Blizzard: recordar el diseño activo (por personaje) al salir
-- y restaurarlo al entrar si el juego vuelve a otro (p. ej. "Modern").
---------------------------------------------------------------------------
do
	local function NumPresets()
		local m = EditModePresetLayoutManager
		if m and m.GetCopyOfPresetLayouts then
			local ok, list = pcall(m.GetCopyOfPresetLayouts, m)
			if ok and type(list) == "table" then return #list end
		end
		return 2
	end

	local function ActiveLayoutName()
		local info = C_EditMode and C_EditMode.GetLayouts and C_EditMode.GetLayouts()
		if not info or not info.activeLayout then return end
		local presets = NumPresets()
		if info.activeLayout <= presets then return nil, info, presets end
		local l = info.layouts and info.layouts[info.activeLayout - presets]
		return l and l.layoutName, info, presets
	end

	local ready = false
	local em = CreateFrame("Frame")
	em:RegisterEvent("PLAYER_ENTERING_WORLD")
	em:RegisterEvent("PLAYER_LOGOUT")
	em:SetScript("OnEvent", function(_, event, isLogin, isReload)
		if not HUI.char or not C_EditMode or HUI:Waiting() then return end
		if event == "PLAYER_LOGOUT" then
			if ready then HUI.char.editModeLayout = ActiveLayoutName() or false end
			return
		end
		if not (isLogin or isReload) then return end
		C_Timer.After(3, function()
			local saved = HUI.char.editModeLayout
			local current, info, presets = ActiveLayoutName()
			if type(saved) == "string" and saved ~= current and info and not InCombatLockdown() then
				for i, l in ipairs(info.layouts or {}) do
					if l.layoutName == saved then
						local ok = pcall(C_EditMode.SetActiveLayout, i + presets)
						if ok then HUI:Print(L["Edit Mode: restaurado tu diseño '"] .. saved .. "'.") end
						break
					end
				end
			end
			ready = true
		end)
	end)
end

-- Aviso: otra interfaz completa activa a la vez (se pelearían por los mismos marcos)
do
	local w = CreateFrame("Frame")
	w:RegisterEvent("PLAYER_LOGIN")
	w:SetScript("OnEvent", function()
		C_Timer.After(4, function()
			for _, name in ipairs({ "EllesmereUI", "ElvUI", "TukUI" }) do
				if C_AddOns.IsAddOnLoaded(name) then
					HUI:Print(L["|cffffb000Atención:|r "] .. name .. L[" está activo junto a Enso. Desactívalo para evitar conflictos."])
				end
			end
		end)
	end)
end

-- Acciones bloqueadas («Interface action failed because of an AddOn»): el
-- juego no las manda a BugSack. Se anotan (addon, función, combate) en
-- db.blocked (las 20 últimas) y se avisan en el chat; /enso blocked las lista
do
	local w = CreateFrame("Frame")
	w:RegisterEvent("ADDON_ACTION_BLOCKED")
	w:RegisterEvent("ADDON_ACTION_FORBIDDEN")
	local seen = {}
	w:SetScript("OnEvent", function(_, event, addon, func)
		if not HUI.db then return end
		addon, func = tostring(addon or "?"), tostring(func or "?")
		local list = HUI.db.blocked or {}
		HUI.db.blocked = list
		table.insert(list, 1, { date("%Y-%m-%d %H:%M:%S"), event, addon, func, InCombatLockdown() and "combate" or "fuera" })
		while #list > 20 do table.remove(list) end
		local key = addon .. func
		if not seen[key] then
			seen[key] = true
			HUI:Print(L["Acción bloqueada: "] .. addon .. " → " .. func)
		end
	end)
end
HUI:RegisterCommand("blocked", L["acciones bloqueadas (addon → función)"], function()
	local list = HUI.db.blocked or {}
	if #list == 0 then return HUI:Print(L["Sin acciones bloqueadas."]) end
	for i = 1, math.min(10, #list) do
		local e = list[i]
		HUI:Print(e[1] .. "  " .. e[3] .. " → " .. e[4] .. " (" .. e[5] .. ")")
	end
end)
