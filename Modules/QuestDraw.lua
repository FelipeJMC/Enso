-- Enso · Seguimiento de misiones: el dibujo (2026-12-27).
--
--   ZEN  «Cuentas»: sin cajas, texto con contorno y un círculo por misión, todos
--        en el mismo eje junto al borde. La destacada, con el trazo ensō.
--   POP  «Sobria»: un panel índigo, medallón y barras finas violeta. El verde
--        solo significa «lista para entregar».
--
-- QW.New(padre, estilo, nombre, on) → vista. vista:Paint(modelo, get) la pinta
-- entera; modelo = { groups (QuestCore.Groups), total, ready, popups, closed },
-- get(clave) = opción. on = { click(id, botón), enter(marco), leave(marco), fold(),
-- popup(aviso) }: sin él la vista no recibe el ratón (vista previa).
-- No lee el juego ni registra eventos: la vista previa usa lo mismo.
-- Medidas: las de la maqueta entre 1,5, con la letra un 13 % más grande (pedido al
-- verla en el juego, 2026-12-27). Son finales: aquí no se usa HUI:FS (ZEN
-- volvería a agrandarlas un 15 %), solo el tamaño de letra que elija el usuario.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local QC = ns.QuestCore

local QW = {}
ns.QuestDraw = QW

local TEX = [[Interface\AddOns\Enso\Media\Textures\]]
local ENSO, RING, DISC = TEX .. [[Agua\enso.tga]], TEX .. "ring.tga", TEX .. "port_circle.tga"
local BEAD = TEX .. "quest_ring.tga" -- aro de las filas de ZEN, más grueso (tools/gen_quest_ring.py)

local function Hex(h)
	return { tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 }
end
local WHITE = { 1, 1, 1 }
local K = {
	MINIMAL = { accent = Hex("80D1FF"), dim = Hex("D3D8E0"), ready = Hex("80D1FF"), failed = Hex("FF8478"), mark = Hex("0D0E11") },
	ALEGRE = { accent = Hex("8F76FF"), dim = Hex("B4B0CC"), ready = Hex("6FD693"), failed = Hex("F08A7E"), mark = Hex("1B1C27"),
		light = Hex("C3B6FF"), tag = Hex("5B45C4"), track = Hex("3A3D52"), medal = Hex("262837") },
}
local HARD, NORMAL, EASY, GRAY = Hex("F08A7E"), Hex("F0C063"), Hex("6FD693"), Hex("B4B0CC")
local PANEL = Hex("1B1C27")
-- Medallón de POP según lo que pide la misión
local ICON = { kill = "swords", loot = "backpack", talk = "message_circle", other = "scroll_text" }

-- Medidas por estilo. axis = ancho de la columna de círculos
local SIZE = {
	MINIMAL = { pad = 0, top = 0, head = 26, axis = 70, row = 28, name = 17, note = 16.5, count = 17, ring = 20, disc = 17, label = 15, labelH = 26,
		popup = 44, place = 15, title = 15, big = 23, small = 12.5, hero = 24.5, level = 16, line = 17, more = 15 },
	ALEGRE = { pad = 9, top = 10, head = 29, axis = 32, row = 31, rowNote = 40, name = 13, note = 11.5, count = 12.5, disc = 16, label = 12.5, labelH = 25,
		popup = 38, place = 11.5, title = 12.5, lvl = 24, lvlText = 11, hero = 15.5, level = 12.5, line = 12.5, lineCount = 13, more = 11.5 },
}
local MAX_LINES, MAX_STAGE = 4, 8 -- objetivos a la vista; en una etapa, más
local LAST_MINUTE = 60
local AWAY = 0.6
local MORE_H = 20
local FADE, GLIDE = 0.2, 0.3
local POPUP = { OFFER = [[Interface\GossipFrame\AvailableQuestIcon]], COMPLETE = [[Interface\GossipFrame\ActiveQuestIcon]] }
-- El juego pinta un texto centrado un poco a la izquierda de su sitio (medido en
-- capturas): lo que se corrige dentro de los círculos
local NUDGE = { pop = { 1.25, -0.75 }, zen = 2 }

---------------------------------------------------------------------------
-- Piezas
---------------------------------------------------------------------------
local function Tint(t, c, a) t:SetVertexColor(c[1], c[2], c[3], a or 1) end

local function Text(parent)
	local fs = parent:CreateFontString(nil, "OVERLAY")
	fs:SetFont(HUI.media.font, 12, "") -- el juego no admite texto sin letra; Font() pone la suya
	fs:SetWordWrap(false)
	return fs
end
local function TextW(fs)
	return math.ceil(fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth() or fs:GetStringWidth() or 0)
end

-- Círculo que se llena en el sentido del reloj. El trazo ensō tiene su hueco
-- arriba a la derecha: empieza a 30° y ahí se descuenta.
local function Ring(parent, size, file)
	local r = { gap = file == ENSO and 30 / 360 or 0 }
	r.base = parent:CreateTexture(nil, "ARTWORK")
	r.full = parent:CreateTexture(nil, "ARTWORK", nil, 1)
	r.cd = CreateFrame("Cooldown", nil, parent)
	for _, t in ipairs({ r.base, r.full }) do t:SetTexture(file) t:SetSize(size, size) end
	r.full:SetPoint("CENTER", r.base, "CENTER")
	r.cd:SetSize(size, size)
	r.cd:SetPoint("CENTER", r.base, "CENTER")
	r.cd:SetSwipeTexture(file)
	r.cd:SetReverse(true)
	r.cd:SetDrawEdge(false)
	r.cd:SetDrawBling(false)
	r.cd:SetHideCountdownNumbers(true)
	r.cd.noCooldownCount = true -- sin números de otros addons
	function r:Set(frac, color, back, backA)
		self.frac = frac
		Tint(self.base, back, backA)
		self.base:Show()
		Tint(self.full, color)
		self.cd:SetSwipeColor(color[1], color[2], color[3], 1)
		self:Turn(frac)
	end
	-- lo que se ve ahora mismo (frac es a lo que va)
	function r:Turn(frac)
		self.now = frac
		self.full:SetShown(frac >= 1)
		local part = frac > 0 and frac < 1
		self.cd:SetShown(part)
		if part then
			-- un «tiempo de reutilización» parado en su sitio
			local now = GetTime()
			local d = math.max(1, math.min(1000, now))
			self.cd:SetCooldown(now - d * (self.gap + (1 - self.gap) * frac), d)
			self.cd:Pause()
		end
	end
	function r:Hide() self.base:Hide() self.full:Hide() self.cd:Hide() end
	return r
end

-- Un reflejo que recorre el trazo, siempre despacio, por encima del avance. Lo
-- gira el cliente; el trazo lo recorta. No dice nada del avance: solo da vida.
local function Sweep(parent, r, size, file)
	local top = CreateFrame("Frame", nil, parent)
	top:SetAllPoints(r.base)
	top:SetFrameLevel(r.cd:GetFrameLevel() + 1)
	local t, mask = top:CreateTexture(nil, "ARTWORK"), top:CreateMaskTexture()
	t:SetTexture(TEX .. "quest_sweep.tga")
	t:SetSize(size, size)
	t:SetPoint("CENTER")
	mask:SetTexture(file, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints(top)
	t:AddMaskTexture(mask)
	local spin = t:CreateAnimationGroup()
	spin:SetLooping("REPEAT")
	local turn = spin:CreateAnimation("Rotation")
	turn:SetDegrees(-360)
	r.sweep, r.spin, r.turn = t, spin, turn
	-- (esconder la interfaz para las animaciones)
	top:SetScript("OnShow", function() if t:IsShown() and not spin:IsPlaying() then spin:Play() end end)
	function r:Spin(on)
		t:SetShown(on)
		if not on then spin:Stop() return end
		t:SetVertexColor(1, 1, 1, HUI:AnimLevel().ripple * 0.8)
		local period = HUI:FlowPeriod()
		if period ~= self.period then
			self.period = period
			spin:Stop()
			turn:SetDuration(period)
		end
		if not spin:IsPlaying() then spin:Play() end
	end
end

-- Barra fina de extremos redondos (long: la de la destacada)
local function Bar(parent, h, long)
	local b = CreateFrame("Frame", nil, parent)
	b:SetHeight(h)
	local mask = b:CreateMaskTexture()
	mask:SetTexture(TEX .. (long and "quest_bar.tga" or "quest_bar_s.tga"), "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints(b)
	b.track = b:CreateTexture(nil, "BACKGROUND")
	b.track:SetAllPoints(b)
	b.fill = b:CreateTexture(nil, "ARTWORK")
	b.fill:SetPoint("TOPLEFT")
	b.fill:SetPoint("BOTTOMLEFT")
	for _, t in ipairs({ b.track, b.fill }) do t:SetTexture(HUI.media.white) t:AddMaskTexture(mask) end
	function b:Set(frac, w, color)
		self.frac, self.full = frac, w
		self:SetWidth(w)
		Tint(self.track, K.ALEGRE.track)
		Tint(self.fill, color)
		self:Turn(frac)
		self:Show()
	end
	function b:Turn(frac)
		self.now = frac
		self.fill:SetShown(frac > 0)
		self.fill:SetWidth(math.max(1, self.full * frac))
	end
	return b
end

-- Dificultad de la misión para tu nivel
function QW.LevelColor(level, player)
	if not (level and player) then return NORMAL end
	if level >= player + 3 then return HARD end
	if level >= player - 2 then return NORMAL end
	local range = GetQuestGreenRange and GetQuestGreenRange() or UnitQuestTrivialLevelRange and UnitQuestTrivialLevelRange("player")
	range = type(range) == "number" and range or player <= 39 and math.floor(player / 10) + 4 or math.floor(player / 5)
	return level < player - range and GRAY or EASY
end

function QW.Clock(sec)
	sec = math.max(0, math.floor(sec + 0.5))
	local h, m, s = math.floor(sec / 3600), math.floor(sec / 60) % 60, sec % 60
	if h > 0 then return ("%d:%02d:%02d"):format(h, m, s) end
	return ("%d:%02d"):format(m, s)
end

local function Pct(v) return ("%d%%"):format(math.floor(v + 0.5)) end
local function Count(o) return o.pct and not o.done and Pct(o.pct) or o.need and ("%d/%d"):format(o.have or 0, o.need) or "" end

-- Objetivos en el orden en que importan: primero lo que falta
local function Sorted(quest)
	local out = {}
	for _, o in ipairs(quest.objs) do if not o.done then out[#out + 1] = o end end
	for _, o in ipairs(quest.objs) do if o.done then out[#out + 1] = o end end
	return out
end

---------------------------------------------------------------------------
-- La vista
---------------------------------------------------------------------------
local View = {}

-- Ratón de un marco con .name (el texto que se ilumina)
local function Listen(v, f, click)
	if not v.on then return end
	f:SetScript("OnEnter", function(self) self.over = true v:Tone(self) v.on.enter(self) end)
	f:SetScript("OnLeave", function(self) self.over = nil v:Tone(self) v.on.leave(self) end)
	f:SetScript("OnMouseUp", function(self, button, inside) if inside then click(self, button) end end)
end

function QW.New(parent, look, name, on)
	local v = CreateFrame("Frame", name, parent)
	for k, fn in pairs(View) do v[k] = fn end
	v.look = QC.Look(look)
	v.pop = v.look == "ALEGRE"
	v.S, v.K = SIZE[v.look], K[v.look]
	v.rows, v.labels, v.pops, v.off, v.on = {}, {}, {}, 0, on
	local function Click(f, button) on.click(f.quest.id, button) end
	v.Click = Click
	v:SetSize(QC.Default(look, "width"), 1)

	v.bg = v:CreateTexture(nil, "BACKGROUND")
	HUI:Slice(v.bg, "round_fill.tga", 16)
	-- Cabecera: título, cuántas sigues y cuántas puedes entregar
	v.title, v.total, v.readyN = Text(v), Text(v), Text(v)
	if v.pop then
		v.tag, v.bubble = v:CreateTexture(nil, "BORDER"), v:CreateTexture(nil, "BORDER")
		for _, t in ipairs({ v.tag, v.bubble }) do HUI:Slice(t, "round_s_fill.tga", 8) end
		v.line = v:CreateTexture(nil, "BORDER")
		v.line:SetTexture(HUI.media.white)
	else
		v.readyDisc, v.readyMark = v:CreateTexture(nil, "ARTWORK"), v:CreateTexture(nil, "OVERLAY")
		v.readyDisc:SetTexture(DISC)
		v.readyMark:SetTexture(HUI:IconPath("check"))
	end
	v.head = CreateFrame("Frame", nil, v)
	v.head:SetPoint("TOPLEFT")
	v.head.name = v.title
	Listen(v, v.head, function(_, button) if button == "LeftButton" then on.fold() end end)

	-- Destacada
	local f = CreateFrame("Frame", nil, v)
	v.focus = f
	f.level, f.name, f.lines = Text(f), Text(f), {}
	if v.pop then
		f.disc = f:CreateTexture(nil, "BACKGROUND")
		f.disc:SetTexture(DISC)
		f.disc:SetSize(45, 45)
		f.ring = Ring(f, 47, RING)
		f.icon = f:CreateTexture(nil, "OVERLAY")
		f.icon:SetSize(22, 22)
		f.icon:SetPoint("CENTER", f.ring.base, "CENTER")
		f.disc:SetPoint("CENTER", f.ring.base, "CENTER")
		Sweep(f, f.ring, 47, RING)
	else
		f.ring = Ring(f, 70, ENSO)
		Sweep(f, f.ring, 70, ENSO)
		f.big, f.small = Text(f), Text(f)
		f.check = f:CreateTexture(nil, "OVERLAY")
		f.check:SetTexture(HUI:IconPath("check"))
		f.check:SetSize(26, 26)
		f.check:SetPoint("CENTER", f.ring.base, "CENTER")
	end
	for i = 1, MAX_STAGE + 2 do -- + la etapa y el tiempo
		local l = { text = Text(f), count = Text(f) }
		if v.pop then l.bar = Bar(f, 5, true) end
		f.lines[i] = l
	end
	Listen(v, f, Click)

	-- El resto, dentro de un marco que se recorre con la rueda
	v.scroll = CreateFrame("ScrollFrame", nil, v)
	v.body = CreateFrame("Frame", nil, v.scroll)
	v.body:SetSize(1, 1)
	v.scroll:SetScrollChild(v.body)
	v.scroll:SetScript("OnMouseWheel", function(_, delta) v:ScrollBy(-delta) end)
	v.scroll:EnableMouseWheel(false)
	v.thumb = v:CreateTexture(nil, "OVERLAY")
	v.thumb:SetTexture(HUI.media.white)
	v.more = Text(v)
	return v
end

-- Letra: la del estilo o la elegida, al tamaño dado por la opción key
function View:Font(fs, size, bold, key)
	local face = self.get("face")
	local file
	if face ~= "STYLE" then
		local f = HUI:FontByKey(face)
		file = bold and f.bold or f.regular
	else
		file = bold and HUI.media.fontBold or HUI.media.font
	end
	local user = HUI.db and HUI.db.style and tonumber(HUI.db.style.fontScale) or 1
	fs:SetFont(file, size * self.get(key) * user, self.pop and "" or "OUTLINE")
	fs:SetShadowColor(0, 0, 0, self.pop and 0.5 or 0.7)
	fs:SetShadowOffset(1, -1)
end

-- Coloca r a x del borde del eje (o del contrario, con far) y a y del techo.
-- at = "CENTER" pone su centro ahí; si no, su borde.
function View:Put(r, to, x, y, at, far)
	local side = self.side
	if far then side = side == "RIGHT" and "LEFT" or "RIGHT" end
	r:ClearAllPoints()
	r:SetPoint(at or side, to, "TOP" .. side, side == "RIGHT" and -x or x, -y)
	if r.SetJustifyH then r:SetJustifyH(side) end
end

-- Texto con ancho máximo (el juego lo corta con «…»). Devuelve lo que ocupa
function View:Fit(fs, text, max)
	fs:SetText(text)
	max = math.max(1, max)
	local w = math.min(TextW(fs) + 1, max)
	fs:SetWidth(w)
	fs:Show()
	return w
end

-- El nombre se ilumina bajo el ratón
function View:Tone(f) f.name:SetTextColor(unpack(f.over and (self.K.light or self.K.accent) or WHITE)) end

-- El ratón solo se queda en lo que ocupa el texto (used, desde el borde del eje):
-- en el hueco pasa de largo y se puede girar la cámara
function View:Catch(f, used, W)
	if not self.on then return end
	local cut = math.max(0, W - used)
	f:EnableMouse(true)
	f:SetHitRectInsets(self.side == "RIGHT" and cut or 0, self.side == "RIGHT" and 0 or cut, 0, 0)
end

---------------------------------------------------------------------------
-- Cabecera
---------------------------------------------------------------------------
function View:PaintHead(m)
	local S, C, get = self.S, self.K, self.get
	local counter = get("counter")
	self.total:SetText(tostring(m.total))
	self.readyN:SetText(tostring(m.ready))
	self.total:SetShown(counter)
	self.head:SetSize(self:GetWidth(), S.head)
	if self.pop then
		self.title:SetText(L["Objetivos"])
		for _, fs in ipairs({ self.title, self.total }) do
			self:Font(fs, S.title, true, "titleSize")
			fs:SetTextColor(1, 1, 1)
		end
		self:Tone(self.head)
		self:Catch(self.head, self:GetWidth(), self:GetWidth())
		self:Put(self.title, self, 18, S.top)
		self:Put(self.total, self, 17, S.top, nil, true)
		for t, fs in pairs({ [self.tag] = self.title, [self.bubble] = self.total }) do
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", fs, "TOPLEFT", -8, 4)
			t:SetPoint("BOTTOMRIGHT", fs, "BOTTOMRIGHT", 8, -4)
		end
		Tint(self.tag, C.tag)
		Tint(self.bubble, C.track)
		self.bubble:SetShown(counter)
		self.readyN:Hide()
		return S.head
	end
	-- ZEN, desde el borde: ✓5 · 11 · OBJETIVOS
	for _, fs in ipairs({ self.title, self.total, self.readyN }) do self:Font(fs, S.title, true, "titleSize") end
	self.title:SetText(L["OBJETIVOS"])
	self:Tone(self.head)
	self.total:SetTextColor(1, 1, 1)
	self.readyN:SetTextColor(unpack(C.ready))
	local done = counter and m.ready > 0
	for _, r in ipairs({ self.readyN, self.readyDisc, self.readyMark }) do r:SetShown(done) end
	local x, y = 4, 8
	if done then
		self:Put(self.readyN, self, x, y)
		x = x + TextW(self.readyN) + 4 + 6
		self.readyDisc:SetSize(12, 12)
		self.readyMark:SetSize(9, 9)
		self:Put(self.readyDisc, self, x, y, "CENTER")
		self:Put(self.readyMark, self, x, y, "CENTER")
		Tint(self.readyDisc, C.ready)
		Tint(self.readyMark, C.mark)
		x = x + 6 + 9
	end
	if counter then
		self:Put(self.total, self, x, y)
		x = x + TextW(self.total) + 9
	end
	self:Put(self.title, self, x, y)
	self:Catch(self.head, x + TextW(self.title) + 4, self:GetWidth())
	return S.head
end

---------------------------------------------------------------------------
-- Avisos del juego. Devuelve su alto
---------------------------------------------------------------------------
function View:PaintPopups(list, y, W)
	local S, C = self.S, self.K
	local tm = math.max(1, self.get("titleSize"))
	local h, x = math.floor(S.popup * tm + 0.5), S.axis + (self.pop and 4 or 8)
	for i, p in ipairs(list) do
		local r = self.pops[i]
		if not r then
			r = CreateFrame("Frame", nil, self)
			self.pops[i] = r
			r.icon, r.name, r.note = r:CreateTexture(nil, "ARTWORK"), Text(r), Text(r)
			r.icon:SetSize(24, 24)
			Listen(self, r, function(f, button) if button == "LeftButton" then self.on.popup(f.popup) end end)
		end
		r.popup = p
		r:SetSize(W, h)
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", self, "TOPLEFT", S.pad, -(y + (i - 1) * h))
		r.icon:SetTexture(POPUP[p.kind])
		self:Put(r.icon, r, S.axis / 2, h / 2, "CENTER")
		self:Font(r.name, S.name, true, "titleSize")
		self:Font(r.note, S.note, false, "objSize")
		self:Tone(r)
		r.note:SetTextColor(unpack(C.dim))
		local nw = self:Fit(r.name, p.title, W - x)
		local tw = self:Fit(r.note, p.kind == "OFFER" and L["Misión nueva · clic para verla"] or L["Completa · clic para entregarla"], W - x)
		self:Put(r.name, r, x, h / 2 - S.name * 0.55 * tm)
		self:Put(r.note, r, x, h / 2 + S.name * 0.55 * tm)
		self:Catch(r, x + math.max(nw, tw), W)
		r:Show()
	end
	for i = #list + 1, #self.pops do self.pops[i]:Hide() end
	return #list > 0 and #list * h + 6 or 0
end

---------------------------------------------------------------------------
-- Destacada. Devuelve su alto
---------------------------------------------------------------------------
-- Tiempo que queda, o nil; y si es el último minuto
local function Left(quest)
	if not quest.ends or quest.state == "failed" then return nil end
	local s = quest.ends - GetTime()
	return L["Quedan %s"]:format(QW.Clock(s)), s < LAST_MINUTE
end

-- Líneas de texto: { text, count, frac, dim, failed = en rojo }
function View:FocusLines(quest)
	local out = {}
	local function Time()
		local text, last = Left(quest)
		if text then out[#out + 1] = { text = text, count = "", failed = last } end
		return out
	end
	if quest.state == "ready" then
		local place = self.get("place") and quest.place
		local _, have, need = QC.Progress(quest)
		out[1] = { text = L["Lista para entregar"] .. (place and " · " .. place or ""), frac = 1,
			count = need and ("%d/%d"):format(have, need) or "" }
		return Time()
	elseif quest.state == "failed" then
		out[1] = { text = L["Fallida"], frac = 0, count = "", failed = true }
		return out
	end
	if quest.stage then out[1] = { text = quest.stage, count = "" } end
	for i, o in ipairs(Sorted(quest)) do
		if i > (quest.scenario and MAX_STAGE or MAX_LINES) then break end
		out[#out + 1] = { text = o.text, count = quest.pct and i == 1 and Pct(quest.pct) or Count(o),
			frac = quest.pct and i == 1 and quest.pct / 100 or QC.ObjFrac(o), dim = o.done }
	end
	if #out == 0 and quest.pct then out[1] = { text = "", count = Pct(quest.pct), frac = quest.pct / 100 } end
	return Time()
end

-- ZEN con varios objetivos: el círculo cuenta los terminados, así que cada línea
-- lleva su cuenta al lado
local function LineText(quest, d)
	if #quest.objs > 1 and quest.state == "active" and d.count ~= "" then return d.text .. "  " .. d.count end
	return d.text
end

-- Hasta dónde llega el texto, desde el borde del eje, en los primeros h a partir
-- de la destacada. Cuenta con que pase a serlo cualquiera de quests: es donde van
-- los botones de objeto, que en combate no se pueden apartar.
function View:Reach(quests, h)
	local W = self:GetWidth()
	if self.pop then return W end
	local S, best = self.S, self.focus:IsShown() and self.focus.used or 0
	for _, r in ipairs(self.rows) do
		if r:IsShown() and r:GetAlpha() > 0 and self.scrollY0 - self.focusY + r.y - self.off < h then best = math.max(best, r.used) end
	end
	local t = self.probe or Text(self)
	self.probe = t
	t:Hide()
	local function Width(text, size, bold, key)
		self:Font(t, size, bold, key)
		t:SetText(text)
		return TextW(t) + 1
	end
	for _, quest in ipairs(quests) do
		local w = Width(quest.title, S.hero, true, "titleSize")
		if self.get("level") and quest.level then w = w + Width(tostring(quest.level), S.level, true, "titleSize") + 7 end
		for _, d in ipairs(self:FocusLines(quest)) do w = math.max(w, Width(LineText(quest, d), S.line, false, "objSize")) end
		best = math.max(best, S.axis + 9 + w)
	end
	return math.min(W, best)
end

-- Movimiento: fundido al cambiar de misión; el círculo y las barras corren desde
-- donde estaban. Before antes de pintar, After después.
function View:Before(quest)
	local f = self.focus
	local old, id = f.id, quest and quest.id
	f.id = id
	f.ring.from = nil
	for _, l in ipairs(f.lines) do if l.bar then l.bar.from = nil end end
	if not (id and old and HUI:Anim("fade")) then return end
	if old ~= id then f:SetAlpha(0) return end
	f.ring.from = f.ring.now
	for _, l in ipairs(f.lines) do if l.bar and l.bar:IsShown() then l.bar.from, l.bar.was = l.bar.now, l.key end end
end
function View:After()
	local f = self.focus
	local parts, a0, t = {}, f:GetAlpha(), 0
	local function Add(p) if p.from and p.from ~= p.frac then parts[#parts + 1] = p p:Turn(p.from) end end
	Add(f.ring)
	for _, l in ipairs(f.lines) do if l.bar and l.bar:IsShown() and l.bar.was == l.key then Add(l.bar) end end
	if #parts == 0 and a0 >= 1 or not HUI:Anim("fade") then
		f:SetAlpha(1)
		f:SetScript("OnUpdate", nil)
		return
	end
	f:SetScript("OnUpdate", function(self, dt)
		t = t + dt
		self:SetAlpha(math.min(1, a0 + t / FADE))
		local k = math.min(1, t / GLIDE)
		for _, p in ipairs(parts) do p:Turn(k == 1 and p.frac or p.from + (p.frac - p.from) * k * (2 - k)) end
		if k == 1 then self:SetScript("OnUpdate", nil) end
	end)
end

function View:PaintFocus(quest, y, W)
	local f, S, C, get = self.focus, self.S, self.K, self.get
	self:Before(quest)
	f.quest = quest
	f:SetShown(quest ~= nil)
	if not quest then
		f:SetAlpha(1)
		f:SetScript("OnUpdate", nil)
		return 0
	end
	local tm, om = get("titleSize"), get("objSize")
	local lines = self:FocusLines(quest)
	local frac, have, need = QC.Progress(quest)
	local color = quest.state == "ready" and C.ready or quest.state == "failed" and C.failed or C.accent
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", self, "TOPLEFT", S.pad, -y)
	f:SetWidth(W)
	local showLevel = get("level") and quest.level ~= nil
	f.level:SetShown(showLevel)
	f.level:SetText(showLevel and tostring(quest.level) or "")
	self:Tone(f)

	local h
	local used = W -- lo que ocupa el texto, desde el borde del eje
	if self.pop then
		local x, room = 47 + 9, W - 47 - 9
		self:Font(f.name, S.hero, true, "titleSize")
		self:Font(f.level, S.level, true, "titleSize")
		f.level:SetTextColor(unpack(QW.LevelColor(quest.level, UnitLevel and UnitLevel("player"))))
		self:Fit(f.name, quest.title, room - (showLevel and TextW(f.level) + 6 or 0))
		self:Put(f.name, f, x, 10 * tm)
		self:Put(f.level, f, 0, 10 * tm, nil, true)
		local ly, step = 20 * tm + 4, 15 * om + 3 + 5 + 4
		for i, l in ipairs(f.lines) do
			local d = lines[i]
			l.key = d and d.text
			l.text:SetShown(d ~= nil) l.count:SetShown(d ~= nil)
			l.bar:SetShown(d ~= nil and d.frac ~= nil)
			if d then
				local c = (d.dim or quest.state == "ready") and C.ready or d.failed and C.failed or nil
				self:Font(l.text, S.line, false, "objSize")
				self:Font(l.count, S.lineCount, true, "objSize")
				l.count:SetText(d.count)
				l.text:SetTextColor(unpack(d.failed and C.failed or C.dim))
				l.count:SetTextColor(unpack(c or WHITE))
				self:Fit(l.text, d.text, room - TextW(l.count) - 6)
				self:Put(l.text, f, x, ly + 7 * om)
				self:Put(l.count, f, 0, ly + 7 * om, nil, true)
				if d.frac then
					l.bar:Set(d.frac, room, c or C.accent)
					self:Put(l.bar, f, x, ly + 15 * om + 3 + 2.5)
					ly = ly + step
				else
					ly = ly + 15 * om + 4
				end
			end
		end
		h = math.max(47, ly - 2)
		self:Put(f.ring.base, f, 23.5, 23.5, "CENTER")
		f.ring:Set(frac, color, C.track, 1)
		Tint(f.disc, C.medal)
		local item = quest.item and quest.item.icon
		f.icon:SetTexture(item or HUI:IconPath(ICON[quest.kind] or ICON.other))
		if item then Tint(f.icon, WHITE) else Tint(f.icon, color == C.accent and C.light or color) end
	else
		local x = S.axis + 9
		self:Font(f.name, S.hero, true, "titleSize")
		self:Font(f.level, S.level, true, "titleSize")
		f.level:SetTextColor(unpack(C.accent))
		local lw = showLevel and TextW(f.level) + 7 or 0
		local step, nameH = 20 * om, 27 * tm
		local block = nameH + #lines * step
		h = math.max(70, block)
		local ty = (h - block) / 2
		local nw = self:Fit(f.name, quest.title, W - x - lw)
		self:Put(f.name, f, x, ty + nameH / 2)
		self:Put(f.level, f, x + nw + 7, ty + nameH / 2 + 2)
		used = x + nw + lw
		for i, l in ipairs(f.lines) do
			local d = lines[i]
			l.text:SetShown(d ~= nil)
			l.count:Hide()
			if d then
				self:Font(l.text, S.line, false, "objSize")
				l.text:SetTextColor(unpack(d.failed and C.failed or C.dim))
				l.text:SetAlpha(d.dim and AWAY or 1)
				used = math.max(used, x + self:Fit(l.text, LineText(quest, d), W - x))
				self:Put(l.text, f, x, ty + nameH + (i - 0.5) * step)
			end
		end
		self:Put(f.ring.base, f, S.axis / 2, h / 2, "CENTER")
		f.ring:Set(frac, color, WHITE, 0.38)
		local big = quest.pct and quest.state == "active" and Pct(quest.pct) or have and tostring(have) or ""
		local small = have and need and not quest.pct and L["de %d"]:format(need) or ""
		self:Font(f.big, big:len() > 3 and 18 or S.big, true, "objSize")
		self:Font(f.small, S.small, true, "objSize")
		f.big:SetText(big)
		f.small:SetText(small)
		f.big:SetTextColor(1, 1, 1)
		f.small:SetTextColor(unpack(C.dim))
		f.big:ClearAllPoints()
		f.big:SetPoint("CENTER", f.ring.base, "CENTER", NUDGE.zen, small ~= "" and 5 or 0)
		f.small:ClearAllPoints()
		f.small:SetPoint("CENTER", f.ring.base, "CENTER", NUDGE.zen, -12)
		f.check:SetShown(big == "" and quest.state == "ready")
		Tint(f.check, color)
	end
	f:SetHeight(h)
	f.ring:Spin(get("spin") and quest.state ~= "failed" and HUI:Anim("on"))
	f.used = used
	self:Catch(f, used, W)
	self:After()
	return h
end

---------------------------------------------------------------------------
-- Filas
---------------------------------------------------------------------------
function View:Row(i)
	local r = self.rows[i]
	if r then return r end
	r = CreateFrame("Frame", nil, self.body)
	self.rows[i] = r
	r.name, r.note, r.count = Text(r), Text(r), Text(r)
	r.disc, r.check = r:CreateTexture(nil, "ARTWORK"), r:CreateTexture(nil, "OVERLAY")
	r.disc:SetTexture(DISC)
	r.check:SetTexture(HUI:IconPath("check"))
	if self.pop then
		r.lvlRing, r.lvl = r:CreateTexture(nil, "ARTWORK"), Text(r)
		r.lvlRing:SetTexture(RING)
		r.lvlRing:SetSize(self.S.lvl, self.S.lvl)
		r.lvl:SetPoint("CENTER", r.lvlRing, "CENTER", NUDGE.pop[1], NUDGE.pop[2])
		r.bar = Bar(r, 4)
	else
		r.ring = Ring(r, self.S.ring, BEAD)
	end
	Listen(self, r, self.Click)
	return r
end

-- Título de «para entregar»
function View:Label(i)
	local fs = self.labels[i]
	if not fs then
		fs = Text(self.body)
		self.labels[i] = fs
	end
	return fs
end

function View:PaintRow(r, quest, key, W)
	local S, C, get = self.S, self.K, self.get
	r.quest = quest
	local tm = math.max(1, get("titleSize"))
	local ready = key == "ready"
	local obj = not ready and Sorted(quest)[1] or nil
	local note = ready and get("place") and quest.place or (key == "zone" or key == "now") and obj and quest.state == "active" and obj.text or nil
	if note == "" then note = nil end
	local time, last = Left(quest)
	if time then note = time .. (quest.state == "ready" and get("place") and quest.place and " · " .. quest.place or "") end
	local used = W
	local twoLines = self.pop and note and not ready
	local h = math.floor((twoLines and S.rowNote or S.row) * tm + 0.5)
	r:SetSize(W, h)
	r.shade = key == "away" and AWAY or 1
	r:SetAlpha(r.shade)
	local mid = h / 2

	self:Font(r.name, S.name, true, "titleSize")
	self:Font(r.count, S.count, true, "titleSize")
	self:Font(r.note, ready and S.place or S.note, false, "objSize")
	self:Tone(r)
	r.note:SetTextColor(unpack(last and C.failed or C.dim))
	local count = quest.state == "failed" and L["Fallida"] or ready and "" or quest.pct and Pct(quest.pct) or obj and Count(obj) or ""
	r.count:SetText(count)
	r.count:SetShown(count ~= "")
	r.count:SetTextColor(unpack(quest.state == "failed" and C.failed or self.pop and WHITE or C.dim))
	r.note:SetShown(note ~= nil)
	r.disc:SetShown(ready)
	r.check:SetShown(ready)
	if ready then
		r.disc:SetSize(S.disc, S.disc)
		r.check:SetSize(S.disc - 4, S.disc - 4)
		local ax = self.pop and S.lvl / 2 or S.axis / 2
		self:Put(r.disc, r, ax, mid, "CENTER")
		self:Put(r.check, r, ax, mid, "CENTER")
		Tint(r.disc, C.ready)
		Tint(r.check, C.mark)
	end
	local cw = count ~= "" and TextW(r.count) or 0
	local frac = QC.Progress(quest)

	if self.pop then
		local lvl = not ready and get("level") and quest.level
		r.lvlRing:SetShown(lvl and true or false)
		r.lvl:SetShown(lvl and true or false)
		if lvl then
			local c = QW.LevelColor(lvl, UnitLevel and UnitLevel("player"))
			self:Font(r.lvl, S.lvlText, true, "objSize")
			r.lvl:SetText(tostring(lvl))
			r.lvl:SetTextColor(unpack(c))
			Tint(r.lvlRing, c)
			self:Put(r.lvlRing, r, S.lvl / 2, mid, "CENTER")
		end
		local x = (lvl or ready) and S.axis or 0
		local bar = not ready and quest.state == "active"
		local right = cw > 0 and math.max(cw, 30) or 0 -- la cuenta, en columna
		if bar then
			r.bar:Set(frac, 35, C.accent)
			self:Put(r.bar, r, right + 7, mid, nil, true)
			right = right + 7 + 35
		else
			r.bar:Hide()
		end
		self:Put(r.count, r, 0, mid, nil, true)
		if ready then
			local nw = note and self:Fit(r.note, note, W * 0.4) or 0
			self:Put(r.note, r, 0, mid, nil, true)
			right = note and nw or 0
		end
		self:Fit(r.name, quest.title, W - x - right - 7)
		self:Put(r.name, r, x, twoLines and mid - 8 * tm or mid)
		if twoLines then
			self:Fit(r.note, note, W - x - right - 7)
			self:Put(r.note, r, x, mid + 8 * tm)
		end
	else
		local x = S.axis + 8
		if ready then
			r.ring:Hide()
		else
			self:Put(r.ring.base, r, S.axis / 2, mid, "CENTER")
			r.ring:Set(quest.state == "failed" and 1 or frac, quest.state == "failed" and C.failed or quest.state == "ready" and C.ready or C.accent, WHITE, 0.42)
			self:Put(r.count, r, x, mid)
			if cw > 0 then x = x + cw + 7 end
		end
		if ready then
			local nw = self:Fit(r.name, quest.title, W - x)
			self:Put(r.name, r, x, mid)
			used = x + nw
			x = used + 8
			if note then
				local w = self:Fit(r.note, note, W - x)
				self:Put(r.note, r, x, mid)
				r.note:SetShown(W - x > 25)
				if W - x > 25 then used = x + w end
			end
		else
			-- «Bone Collector  Kodo Bone 3/10»: el nombre manda; el objetivo usa lo que
			-- sobre, y si no llega a leerse no sale
			r.name:SetText(quest.title)
			local nameW = TextW(r.name) + 1
			local room = W - x - nameW - 9
			if note and room >= 45 then
				local w = self:Fit(r.note, note, room)
				self:Put(r.note, r, x, mid)
				x = x + w + 9
			else
				r.note:Hide()
			end
			used = x + self:Fit(r.name, quest.title, W - x)
			self:Put(r.name, r, x, mid)
		end
	end
	r.used = used
	self:Catch(r, used, W)
	r:Show()
	return h
end

---------------------------------------------------------------------------
-- Desplazamiento
---------------------------------------------------------------------------
function View:PaintScroll()
	local viewH, bodyH = self.viewH or 0, self.bodyH or 0
	local max = math.max(0, bodyH - viewH)
	self.off = math.max(0, math.min(max, self.off))
	self.scroll:SetVerticalScroll(self.off)
	local over = max > 0
	self.scroll:EnableMouseWheel(over)
	self.thumb:SetShown(over)
	self.more:SetShown(over)
	if not over then return end
	-- Una fila que no cabe entera no se enseña cortada
	local left = 0
	local function Whole(r, h)
		local below = r.y + h > self.off + viewH + 1
		local hide = below or r.y < self.off - 1
		r:SetAlpha(hide and 0 or r.shade or 1)
		if self.on and r.name then r:EnableMouse(not hide) end
		return below
	end
	for _, r in ipairs(self.rows) do
		if r:IsShown() and Whole(r, r:GetHeight()) then left = left + 1 end
	end
	for _, fs in ipairs(self.labels) do if fs:IsShown() then Whole(fs, self.S.labelH) end end
	self.more:SetText(left > 0 and L["%d más"]:format(left) or "")
	local h = math.max(16, viewH * viewH / bodyH)
	self.thumb:SetSize(3, h)
	self:Put(self.thumb, self, self.pop and 3 or 0, self.scrollY0 + h / 2 + (viewH - h) * self.off / max, nil, self.pop)
end
-- n filas hacia abajo (negativo: hacia arriba), siempre hasta el borde de una
function View:ScrollBy(n)
	local step = n > 0 and 1 or -1
	for _ = 1, math.abs(n) do
		local best
		for _, r in ipairs(self.rows) do
			if r:IsShown() and (r.y - self.off) * step > 1 and (not best or (best - r.y) * step > 0) then best = r.y end
		end
		if not best then
			if step < 0 then self.off = 0 end
			break
		end
		self.off = best
	end
	self:PaintScroll()
end

---------------------------------------------------------------------------
-- Todo
---------------------------------------------------------------------------
function View:Paint(m, get)
	self.get, self.side = get, get("align")
	local S, C = self.S, self.K
	local width = get("width")
	local W = width - 2 * S.pad
	self:SetWidth(width)

	local popups, groups = m.popups or {}, m.closed and {} or m.groups
	local y = self:PaintHead(m)
	y = y + self:PaintPopups(popups, y, W)
	self.focusY = y
	local focus
	for _, g in ipairs(groups) do if g.key == "focus" then focus = g.list[1] end end
	y = y + self:PaintFocus(focus, y, W)

	local gap, by, n, nl = get("gap"), 0, 0, 0
	for _, g in ipairs(groups) do
		if g.key ~= "focus" then
			if g.key == "ready" or g.key == "now" then
				nl = nl + 1
				local fs = self:Label(nl)
				self:Font(fs, S.label, true, "titleSize")
				fs:SetText(g.key == "now" and L["Ahora"] or L["Para entregar"])
				fs:SetTextColor(unpack(g.key == "now" and (C.light or C.accent) or C.ready))
				fs:Show()
				fs:SetAlpha(1)
				if by > 0 then by = by + 4 end
				fs.y = by
				self:Put(fs, self.body, self.pop and 0 or S.axis + 8, by + S.labelH / 2)
				by = by + S.labelH
			end
			for _, quest in ipairs(g.list) do
				n = n + 1
				local r = self:Row(n)
				local h = self:PaintRow(r, quest, g.key, W)
				r.y = by
				r:ClearAllPoints()
				r:SetPoint("TOPLEFT", self.body, "TOPLEFT", 0, -by)
				by = by + h + gap
			end
		end
	end
	for i = n + 1, #self.rows do self.rows[i].quest = nil self.rows[i]:Hide() end
	for i = nl + 1, #self.labels do self.labels[i]:Hide() end

	if focus and n > 0 then
		y = y + (self.pop and 11 or 7)
	end
	if self.pop then
		self.line:SetShown(focus ~= nil and n > 0)
		self.line:SetVertexColor(1, 1, 1, 0.12)
		self.line:SetSize(W, 1)
		self.line:ClearAllPoints()
		self.line:SetPoint("TOPLEFT", self, "TOPLEFT", S.pad, -(y - 6))
	end

	local empty = not focus and n == 0 -- plegada, o solo con avisos
	local bottom = self.pop and not (empty and #popups == 0) and 7 or 0
	local room = math.max(S.row * 2, get("maxh") - y - bottom)
	local over = by > room
	self.bodyH, self.viewH, self.scrollY0 = by, over and room - MORE_H or by, y
	self.body:SetSize(W, math.max(1, by))
	self.scroll:ClearAllPoints()
	self.scroll:SetPoint("TOPLEFT", self, "TOPLEFT", S.pad, -y)
	self.scroll:SetSize(W, math.max(1, self.viewH))
	self.scroll:SetShown(n > 0)
	self:Font(self.more, S.more, true, "objSize")
	self.more:SetTextColor(unpack(C.light or C.accent))
	Tint(self.thumb, C.accent)
	self:Put(self.more, self, self.pop and width / 2 or S.axis + 8, y + self.viewH + MORE_H / 2, self.pop and "CENTER" or nil)
	self:PaintScroll()

	local total = y + self.viewH + (over and MORE_H or 0) + bottom
	self:SetHeight(total)
	local back = get("back")
	self.bg:SetShown(back > 0 and not (empty and #popups == 0))
	self.bg:ClearAllPoints()
	self.bg:SetPoint("TOPLEFT", self, "TOPLEFT", self.pop and 0 or -8, self.pop and -S.top or 6)
	self.bg:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", self.pop and 0 or 8, self.pop and 0 or -6)
	Tint(self.bg, PANEL, back)
end

function View:Height() return self:GetHeight() end
