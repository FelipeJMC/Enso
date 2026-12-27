-- Enso · Mejoras en la subasta (solo WoW Forever): la pestaña «Enso ·
-- Mejoras» dentro de AuctionHouseFrame. Cabecera con oro, reserva y
-- disponible; filtros de ranura y orden; lista con precio, neto y veredicto;
-- detalle de la fila elegida; mejor combinación; pie con la reserva y el
-- interruptor de la montura. Implementación propia de Enso: nunca compra
-- nada, solo lleva a la búsqueda de Blizzard. En esa búsqueda, además, pone
-- «+N%» en cada fila de equipo. Aspecto del estilo activo
-- (paleta, letras y esquinas como el instalador), sin brillos ni pulsos.
local _, ns = ...
local HUI = ns.HUI
local C = ns.UpCore
local L = ns.L
local UP = HUI.modules.Upgrades

local UI = {}
UP.UI = UI

local ROW_H, ROWS = 28, 30 -- filas reutilizadas (se muestran las que caben)
local DEF_W, DEF_H = 1050, 668 -- tamaño de serie de la subasta con la página de Enso
local MAX_W, MAX_H = 1600, 1000
local BAR_W = 60 -- barra de la mejora
local DETAIL_W, PAD = 230, 12
local MAX_STATS, MAX_PICKS = 4, 4

local TXT, SUB, DIM = { 0.910, 0.925, 0.945, 1 }, { 0.725, 0.761, 0.804, 1 }, { 0.545, 0.584, 0.639, 1 }
local OFF, INK = { 0.227, 0.255, 0.294, 1 }, { 0.039, 0.051, 0.071, 1 }
local LINE, CLEAR = { 1, 1, 1, 0.10 }, { 0, 0, 0, 0 }
local ORANGE, GOLD = { 1, 0.62, 0.26, 1 }, { 0.945, 0.788, 0.357, 1 }

local SORTS = { { key = "value", label = L["Valor por oro"] }, { key = "gain", label = L["Mayor mejora"] },
	{ key = "cheap", label = L["Más barato"] } }

UI.filter, UI.sort = "all", "value" -- estado de la ventana (no se guarda)
UI.gap = { 3, 0 } -- separación entre pestañas, tomada de las de Blizzard
UI.rows, UI.missing, UI.visible, UI.picks, UI.offset = nil, 0, {}, {}, 0
local req = 0 -- al cambiar, las respuestas de Rows anteriores no se dibujan

---------------------------------------------------------------------------
-- Aspecto: el del estilo activo (ZEN o POP; los congelados usan el de ZEN)
---------------------------------------------------------------------------
local function Pal()
	local IN = HUI.modules.Installer
	local styles = IN and IN.STYLES
	local p = styles and (styles[HUI.look] or styles.MINIMAL)
	local M = HUI.media
	return {
		accent = HUI.colors.accent,
		win = p and p.win or { 0.059, 0.075, 0.098 },
		round = HUI.isAlegre and true or false,
		head = p and p.head or M.fontBold or M.font,
		body = p and p.body or M.font,
	}
end

local function Color(t, c, a) t:SetVertexColor(c[1], c[2], c[3], a or c[4] or 1) end
local function TColor(fs, c) fs:SetTextColor(c[1], c[2], c[3], c[4] or 1) end
-- c aclarado hacia el blanco (k = 0..1), para textos que deben leerse bien
local function Lift(c, k) return { c[1] + (1 - c[1]) * k, c[2] + (1 - c[2]) * k, c[3] + (1 - c[3]) * k, 1 } end
local function Hex(c) return string.format("|cff%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255) end

local function Tex(parent, layer)
	local t = parent:CreateTexture(nil, layer or "ARTWORK")
	t:SetTexture(HUI.media.white)
	return t
end

-- Fondo y borde de 9 trozos con las esquinas del estilo
local function Box(f, small)
	f.bgT = f:CreateTexture(nil, "BACKGROUND")
	f.bgT:SetAllPoints()
	f.edgeT = f:CreateTexture(nil, "BORDER")
	f.edgeT:SetAllPoints()
	local round = UI.pal.round
	local file = round and (small and "round_s_" or "round_") or (small and "soft_s_" or "soft_")
	local margin = (round and not small) and 16 or 8
	HUI:Slice(f.bgT, file .. "fill.tga", margin)
	HUI:Slice(f.edgeT, file .. "edge.tga", margin)
	return f
end

local function Paint(f, bg, edge)
	Color(f.bgT, bg)
	Color(f.edgeT, edge)
end

local function Tint(c, a) return { c[1], c[2], c[3], a } end

local function Text(parent, kind, size, color, justify)
	local fs = parent:CreateFontString(nil, "OVERLAY")
	if not fs:SetFont(kind == "head" and UI.pal.head or UI.pal.body, size, "") then
		fs:SetFont(HUI.media.font, size, "")
	end
	fs:SetJustifyH(justify or "LEFT")
	fs:SetWordWrap(false)
	fs:SetShadowColor(0, 0, 0, 0.6)
	fs:SetShadowOffset(1, -1)
	TColor(fs, color or TXT)
	return fs
end

local function Line(parent)
	local t = Tex(parent, "BORDER")
	Color(t, LINE)
	return t
end

local function Width(fs) return fs:GetStringWidth() or 0 end

local function Btn(parent, w, h, onClick, size)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(w, h)
	Box(b, true)
	b.text = Text(b, "head", size or 13, TXT, "CENTER")
	b.text:SetPoint("CENTER")
	b:SetScript("OnClick", function(self, ...)
		if self.disabled then return end
		HUI:Sound("click")
		onClick(self, ...)
	end)
	b:SetScript("OnEnter", function(self) self.hover = true if self.Paint then self:Paint() end end)
	b:SetScript("OnLeave", function(self) self.hover = nil if self.Paint then self:Paint() end end)
	return b
end

-- Botón elegible (filtro u orden): elegido = relleno suave y borde del acento
local function PaintChoice(b)
	local a = UI.pal.accent
	if b.sel then
		Paint(b, Tint(a, 0.14), a)
		TColor(b.text, a)
	else
		Paint(b, CLEAR, b.hover and { 1, 1, 1, 0.35 } or LINE)
		TColor(b.text, SUB)
	end
end

local function PaintPrimary(b)
	local a = UI.pal.accent
	if b.disabled then
		Paint(b, OFF, CLEAR)
		TColor(b.text, DIM)
		return
	end
	local k = b.hover and 1.12 or 1
	Paint(b, { math.min(1, a[1] * k), math.min(1, a[2] * k), math.min(1, a[3] * k), 1 }, CLEAR)
	TColor(b.text, INK)
end

local function PaintOutline(b)
	local a = UI.pal.accent
	if b.disabled then
		Paint(b, CLEAR, LINE)
		TColor(b.text, DIM)
		return
	end
	Paint(b, b.hover and Tint(a, 0.10) or CLEAR, a)
	TColor(b.text, a)
end

---------------------------------------------------------------------------
-- Textos
---------------------------------------------------------------------------
local function QualityColor(q)
	local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
	if c and c.r then return { c.r, c.g, c.b, 1 } end
	return TXT
end

local function GroupLabel(key)
	for _, g in ipairs(C.GROUPS) do
		if g.key == key then return g.label end
	end
	return key or ""
end

local function SlotName(row)
	local s = row.equipLoc and _G[row.equipLoc]
	return type(s) == "string" and s or GroupLabel(row.group)
end

local function VerdictText(row)
	if row.verdict == "BUY" then return L["COMPRAR"], UI.pal.accent end
	if row.verdict == "PRICEY" then return L["CARO"], ORANGE end
	return string.format(L["NIVEL %d"], row.req or 0), DIM
end

---------------------------------------------------------------------------
-- Construcción
---------------------------------------------------------------------------
local function StatBox(parent, label)
	local f = Box(CreateFrame("Frame", nil, parent), true)
	f:SetSize(96, 38)
	f.label = Text(f, "body", 10, DIM)
	f.label:SetPoint("TOPLEFT", 9, -6)
	f.label:SetText(label)
	f.value = Text(f, "head", 14, TXT)
	f.value:SetPoint("BOTTOMLEFT", 9, 5)
	f.value:SetWidth(82)
	return f
end

local function BuildHeader(p)
	if HUI.CreateLogo then
		p.logo = HUI:CreateLogo(p, 26)
		p.logo:SetPoint("TOPLEFT", PAD, -12)
	end
	p.title = Text(p, "head", 20, TXT)
	p.title:SetPoint("TOPLEFT", PAD + 34, -9)
	p.title:SetText(L["MEJORAS EN LA SUBASTA"])
	p.who = Text(p, "body", 12, DIM)
	p.who:SetPoint("TOPLEFT", p.title, "BOTTOMLEFT", 0, -2)

	UI.closeBtn = Btn(p, 24, 24, function() UI.Hide() end, 14)
	UI.closeBtn:SetPoint("TOPRIGHT", -8, -8)
	UI.closeBtn.text:SetText("×")
	UI.closeBtn.Paint = PaintOutline
	UI.closeBtn:Paint()
	UI.scanBtn = Btn(p, 110, 26, function() ns.UpScan.Start() UI.UpdateScan() end, 13)
	UI.scanBtn:SetPoint("TOPRIGHT", UI.closeBtn, "TOPLEFT", -8, -1)
	UI.scanBtn.Paint = PaintOutline
	UI.scanNote = Text(p, "body", 10, DIM, "RIGHT")
	UI.scanNote:SetPoint("TOPRIGHT", UI.scanBtn, "BOTTOMRIGHT", 0, -3)
	UI.scanNote:SetWidth(132)

	UI.availBox = StatBox(p, L["DISPONIBLE"])
	UI.availBox:SetPoint("TOPRIGHT", UI.scanBtn, "TOPLEFT", -26, 1)
	UI.reserveBox = StatBox(p, L["RESERVA"])
	UI.reserveBox:SetPoint("RIGHT", UI.availBox, "LEFT", -6, 0)
	UI.goldBox = StatBox(p, L["ORO"])
	UI.goldBox:SetPoint("RIGHT", UI.reserveBox, "LEFT", -6, 0)

	local l = Line(p)
	l:SetPoint("TOPLEFT", 0, -56)
	l:SetPoint("TOPRIGHT", 0, -56)
	l:SetHeight(1)
end

-- Filtros de ranura en filas que se llenan de izquierda a derecha; el orden
-- va a la derecha de la primera fila. Devuelve el alto ocupado.
local function BuildFilters(p, width)
	local top = -64
	UI.sortBtns = {}
	local x = width - PAD
	for i = #SORTS, 1, -1 do
		local s = SORTS[i]
		local b = Btn(p, 10, 22, function() UI.SetSort(s.key) end, 12)
		b.text:SetText(s.label)
		b:SetWidth(math.max(64, Width(b.text) + 18))
		b:SetPoint("TOPRIGHT", p, "TOPRIGHT", x - width, top)
		x = x - b:GetWidth() - 4
		b.key, b.Paint = s.key, PaintChoice
		UI.sortBtns[i] = b
	end
	local sortLbl = Text(p, "body", 12, DIM, "RIGHT")
	sortLbl:SetText(L["Ordenar"])
	sortLbl:SetPoint("RIGHT", UI.sortBtns[1], "LEFT", -8, 0)
	local sortLeft = x - Width(sortLbl) - 16

	UI.filterBtns = {}
	local cx, cy, right = PAD, top, sortLeft
	for _, g in ipairs(C.GROUPS) do
		local b = Btn(p, 10, 22, function() UI.SetFilter(g.key) end, 12)
		b.text:SetText(g.label)
		local w = math.max(30, Width(b.text) + 16)
		b:SetWidth(w)
		if cx + w > right and cx > PAD then
			cx, cy, right = PAD, cy - 26, width - PAD
		end
		b:SetPoint("TOPLEFT", p, "TOPLEFT", cx, cy)
		cx = cx + w + 4
		b.key, b.Paint = g.key, PaintChoice
		UI.filterBtns[#UI.filterBtns + 1] = b
	end
	return (top - cy) + 22 + 8
end

local function BuildRow(list, i)
	local r = CreateFrame("Button", nil, list)
	r:SetHeight(ROW_H)
	r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
	r:SetPoint("TOPRIGHT", 0, -(i - 1) * ROW_H)
	r.bg = Tex(r, "BACKGROUND")
	r.bg:SetAllPoints()
	r.edge = Tex(r, "BORDER")
	r.edge:SetPoint("TOPLEFT")
	r.edge:SetPoint("BOTTOMLEFT")
	r.edge:SetWidth(2)
	r.iconEdge = Tex(r, "BORDER")
	r.iconEdge:SetSize(24, 24)
	r.iconEdge:SetPoint("LEFT", 8, 0)
	r.icon = r:CreateTexture(nil, "ARTWORK")
	r.icon:SetSize(22, 22)
	r.icon:SetPoint("CENTER", r.iconEdge)
	r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

	r.verdictBox = Box(CreateFrame("Frame", nil, r), true)
	r.verdictBox:SetSize(66, 18)
	r.verdictBox:SetPoint("RIGHT", -6, 0)
	r.verdict = Text(r.verdictBox, "head", 11, TXT, "CENTER")
	r.verdict:SetPoint("CENTER")
	r.net = Text(r, "body", 12, SUB, "RIGHT")
	r.net:SetWidth(60)
	r.net:SetPoint("RIGHT", r.verdictBox, "LEFT", -8, 0)
	r.price = Text(r, "body", 12, GOLD, "RIGHT")
	r.price:SetWidth(60)
	r.price:SetPoint("RIGHT", r.net, "LEFT", -8, 0)
	r.gain = Text(r, "head", 15, TXT, "RIGHT")
	r.gain:SetWidth(56)
	r.gain:SetPoint("RIGHT", r.price, "LEFT", -10, 0)
	r.track = Tex(r, "ARTWORK")
	r.track:SetSize(BAR_W, 6)
	r.track:SetPoint("RIGHT", r.gain, "LEFT", -6, 0)
	Color(r.track, { 1, 1, 1, 0.10 })
	r.bar = Tex(r, "OVERLAY")
	r.bar:SetHeight(6)
	r.bar:SetPoint("LEFT", r.track, "LEFT")

	-- nombre y ranura: lo que queda a la izquierda de la barra
	r.name = Text(r, "body", 12, TXT)
	r.name:SetPoint("TOPLEFT", r.iconEdge, "TOPRIGHT", 7, 0)
	r.name:SetPoint("RIGHT", r.track, "LEFT", -10, 0)
	r.sub = Text(r, "body", 10, DIM)
	r.sub:SetPoint("BOTTOMLEFT", r.iconEdge, "BOTTOMRIGHT", 7, 0)
	r.sub:SetPoint("RIGHT", r.track, "LEFT", -10, 0)

	-- clic: directo a la vista de compra de Blizzard (la compra la confirma el jugador)
	r:SetScript("OnClick", function(self)
		if not self.row then return end
		HUI:Sound("click")
		UI.Buy(self.row)
	end)
	-- pasar el ratón: el detalle sigue a la fila
	r:SetScript("OnEnter", function(self)
		self.hover = true
		if self.row and UI.sel ~= self.row.link then
			UI.sel = self.row.link
			UI.Draw()
		end
		UI.PaintRow(self)
		if self.row and GameTooltip then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetHyperlink(self.row.link)
			GameTooltip:Show()
		end
	end)
	r:SetScript("OnLeave", function(self)
		self.hover = nil
		UI.PaintRow(self)
		if GameTooltip then GameTooltip:Hide() end
	end)
	r:Hide()
	return r
end

local function BuildList(p, top)
	local box = CreateFrame("Frame", nil, p)
	box:SetPoint("TOPLEFT", p, "TOPLEFT", PAD, -top)
	box:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -(PAD + DETAIL_W + PAD), 36)

	local head = CreateFrame("Frame", nil, box)
	head:SetHeight(18)
	head:SetPoint("TOPLEFT")
	head:SetPoint("TOPRIGHT")
	local function Col(text, w, rel, x, justify)
		local fs = Text(head, "body", 10, DIM, justify)
		fs:SetText(text)
		if w then fs:SetWidth(w) end
		fs:SetPoint("RIGHT", rel, rel == head and "RIGHT" or "LEFT", x, 0)
		return fs
	end
	local v = Col(L["VEREDICTO"], 66, head, -6, "CENTER")
	local n = Col(L["NETO"], 60, v, -8, "RIGHT")
	local pr = Col(L["PRECIO"], 60, n, -8, "RIGHT")
	local g = Col(L["MEJORA"], BAR_W + 6 + 56, pr, -10, "LEFT")
	local item = Text(head, "body", 10, DIM)
	item:SetText(L["OBJETO"])
	item:SetPoint("LEFT", 8, 0)
	UI.loading = Text(head, "body", 10, DIM)
	UI.loading:SetPoint("LEFT", item, "RIGHT", 12, 0)
	UI.loading:SetPoint("RIGHT", g, "LEFT", -8, 0)
	UI.loading:Hide()
	local l = Line(box)
	l:SetPoint("TOPLEFT", 0, -18)
	l:SetPoint("TOPRIGHT", 0, -18)
	l:SetHeight(1)

	local list = CreateFrame("Frame", nil, box)
	list:SetPoint("TOPLEFT", 0, -20)
	list:SetPoint("BOTTOMRIGHT")
	list:SetClipsChildren(true)
	list:EnableMouseWheel(true)
	list:SetScript("OnMouseWheel", function(_, delta) UI.Scroll(-delta * 3) end)
	UI.list, UI.fit = list, 1
	UI.lines = {}
	for i = 1, ROWS do UI.lines[i] = BuildRow(list, i) end

	UI.note = Text(list, "body", 13, DIM, "CENTER")
	UI.note:SetPoint("TOPLEFT", 20, -60)
	UI.note:SetPoint("TOPRIGHT", -20, -60)
	UI.note:SetWordWrap(true)
	UI.note:Hide()
end

local function BuildDetail(p, top)
	local d = CreateFrame("Frame", nil, p)
	d:SetPoint("TOPRIGHT", p, "TOPRIGHT", -PAD, -top)
	d:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -PAD, 36)
	d:SetWidth(DETAIL_W)
	UI.detail = d
	local sep = Line(p)
	sep:SetPoint("TOPRIGHT", d, "TOPLEFT", -PAD / 2, 0)
	sep:SetPoint("BOTTOMRIGHT", d, "BOTTOMLEFT", -PAD / 2, 0)
	sep:SetWidth(1)

	d.label = Text(d, "body", 10, DIM)
	d.label:SetPoint("TOPLEFT")
	d.label:SetText(L["COMPARADO CON LO QUE LLEVAS"])
	d.name = Text(d, "head", 15, TXT)
	d.name:SetPoint("TOPLEFT", d.label, "BOTTOMLEFT", 0, -4)
	d.name:SetWidth(DETAIL_W)
	d.old = Text(d, "body", 11, DIM)
	d.old:SetPoint("TOPLEFT", d.name, "BOTTOMLEFT", 0, -2)
	d.old:SetWidth(DETAIL_W)
	d.empty = Text(d, "body", 12, DIM)
	d.empty:SetPoint("TOPLEFT", d.label, "BOTTOMLEFT", 0, -8)
	d.empty:SetWidth(DETAIL_W)
	d.empty:SetWordWrap(true)
	d.empty:SetText(L["Elige una fila para ver el detalle."])

	d.stats = {}
	for i = 1, MAX_STATS do
		local k = Text(d, "body", 11, SUB)
		k:SetPoint("TOPLEFT", d.old, "BOTTOMLEFT", 0, -6 - (i - 1) * 15)
		local v = Text(d, "head", 11, TXT, "RIGHT")
		v:SetPoint("TOPRIGHT", k, "TOPLEFT", DETAIL_W, 0)
		d.stats[i] = { k = k, v = v }
	end

	local s = Box(CreateFrame("Frame", nil, d), true)
	s:SetSize(DETAIL_W, 80)
	s:SetPoint("TOPLEFT", d.old, "BOTTOMLEFT", 0, -12 - MAX_STATS * 15)
	d.scoreBox = s
	Paint(s, { 1, 1, 1, 0.04 }, LINE)
	d.scoreLbl = Text(s, "body", 10, DIM)
	d.scoreLbl:SetPoint("TOPLEFT", 9, -6)
	d.scoreLbl:SetText(L["Puntaje de equipo (pesos de Enso)"])
	d.score = Text(s, "head", 20, TXT)
	d.score:SetPoint("TOPLEFT", d.scoreLbl, "BOTTOMLEFT", 0, -3)
	d.sell = Text(s, "body", 10, SUB)
	d.sell:SetPoint("TOPLEFT", d.score, "BOTTOMLEFT", 0, -3)
	d.sell:SetWidth(DETAIL_W - 18)
	d.per = Text(s, "body", 10, SUB)
	d.per:SetPoint("TOPLEFT", d.sell, "BOTTOMLEFT", 0, -2)
	d.per:SetWidth(DETAIL_W - 18)

	d.search = Btn(d, DETAIL_W, 28, function()
		local row = UI.Selected()
		if row then UI.Buy(row) end
	end, 13)
	d.search:SetPoint("TOPLEFT", s, "BOTTOMLEFT", 0, -8)
	d.search.text:SetText(L["BUSCAR EN LA SUBASTA"])
	d.search.Paint = PaintPrimary
	d.confirm = Text(d, "body", 10, DIM)
	d.confirm:SetPoint("TOPLEFT", d.search, "BOTTOMLEFT", 0, -3)
	d.confirm:SetWidth(DETAIL_W)
	d.confirm:SetText(L["La compra la confirmas tú en la ventana de Blizzard."])

	-- mejor combinación
	local l = Line(d)
	l:SetPoint("TOPLEFT", d.confirm, "BOTTOMLEFT", 0, -8)
	l:SetWidth(DETAIL_W)
	l:SetHeight(1)
	d.comboTitle = Text(d, "head", 13, TXT)
	d.comboTitle:SetPoint("TOPLEFT", l, "BOTTOMLEFT", 0, -6)
	d.comboTitle:SetWidth(DETAIL_W)
	d.combo = {}
	for i = 1, MAX_PICKS do
		local n = Text(d, "body", 11, TXT)
		n:SetPoint("TOPLEFT", d.comboTitle, "BOTTOMLEFT", 0, -4 - (i - 1) * 14)
		n:SetWidth(DETAIL_W - 64)
		local v = Text(d, "body", 11, GOLD, "RIGHT")
		v:SetPoint("TOPRIGHT", n, "TOPLEFT", DETAIL_W, 0)
		d.combo[i] = { name = n, net = v }
	end
	d.comboTotal = Text(d, "head", 12, TXT)
	d.comboTotal:SetPoint("TOPLEFT", d.comboTitle, "BOTTOMLEFT", 0, -8 - MAX_PICKS * 14)
	d.comboNet = Text(d, "head", 12, GOLD, "RIGHT")
	d.comboNet:SetPoint("TOPRIGHT", d.comboTotal, "TOPLEFT", DETAIL_W, 0)
end

-- Interruptor: carril con perilla (redondo en POP)
local function PaintSwitch(b)
	local on = UP:Cfg("mount") and true or false
	local a = UI.pal.accent
	Paint(b.track, on and a or OFF, CLEAR)
	b.knob:ClearAllPoints()
	b.knob:SetPoint(on and "RIGHT" or "LEFT", b.track, on and "RIGHT" or "LEFT", on and -2 or 2, 0)
end

local function BuildFooter(p)
	local l = Line(p)
	l:SetPoint("BOTTOMLEFT", 0, 28)
	l:SetPoint("BOTTOMRIGHT", 0, 28)
	l:SetHeight(1)
	UI.reserveText = Text(p, "body", 11, DIM)
	UI.reserveText:SetPoint("BOTTOMLEFT", PAD, 9)

	local b = CreateFrame("Button", nil, p)
	b:SetSize(220, 22)
	b:SetPoint("LEFT", UI.reserveText, "RIGHT", 18, 0)
	b.track = Box(CreateFrame("Frame", nil, b), true)
	b.track:SetSize(30, 16)
	b.track:SetPoint("LEFT")
	b.knob = Tex(b.track, "OVERLAY")
	b.knob:SetSize(12, 12)
	Color(b.knob, { 1, 1, 1, 1 })
	UI.mountText = Text(b, "body", 11, SUB)
	UI.mountText:SetPoint("LEFT", b.track, "RIGHT", 8, 0)
	b:SetScript("OnClick", function()
		HUI:Sound("toggle")
		HUI.db.upgrades = HUI.db.upgrades or {}
		HUI.db.upgrades.mount = not UP:Cfg("mount")
		UI.Refresh()
	end)
	UI.mountBtn = b
end

-- Pestaña de Blizzard (o un botón propio del mismo tamaño si falta la plantilla)
local function BuildTab(ah)
	-- Con Auctionator (u otro addon que la traiga), la pestaña va por LibAHTab,
	-- la biblioteca común de pestañas: la pone en fila tras las otras de addons
	-- y esconde las páginas ajenas al elegirla.
	local lib = LibStub and LibStub("LibAHTab-1-0", true)
	if lib and lib.CreateTab and lib.SetSelected then
		local ok = lib:DoesIDExist("Enso") or pcall(lib.CreateTab, lib, "Enso", UI.panel, L["Enso · Mejoras"],
			"Enso")
		if ok then
			UI.lib = lib
			return lib:GetButton("Enso")
		end
	end
	local tabs = ah.Tabs
	local n = tabs and #tabs or 0
	local last, before = tabs and tabs[n], tabs and tabs[n - 1]
	-- la misma separación que hay entre las de Blizzard
	local x, y = 3, 0
	if last and before then
		local _, rel, _, px, py = last:GetPoint(1)
		if rel == before and type(px) == "number" then x, y = px, py or 0 end
	end
	UI.gap = { x, y }
	local ok, tab = pcall(CreateFrame, "Button", "EnsoUpgradesTab", ah, "AuctionHouseFrameDisplayModeTabTemplate")
	if ok and tab then
		if tabs then
			tabs[n + 1] = tab
			tab:SetID(n + 1)
			if PanelTemplates_SetNumTabs then PanelTemplates_SetNumTabs(ah, n + 1) end
			UI.tabIndex = n + 1
		end
	else
		tab = CreateFrame("Button", "EnsoUpgradesTab", ah)
		tab:SetSize(last and last:GetWidth() or 110, last and last:GetHeight() or 32)
		tab.label = Text(tab, "body", 12, SUB, "CENTER")
		tab.label:SetPoint("CENTER")
		tab.SetText = function(self, t) self.label:SetText(t) end
		tab.GetText = function(self) return self.label:GetText() end
	end
	if last then
		tab:SetPoint("LEFT", last, "RIGHT", x, y)
	else
		tab:SetPoint("TOPLEFT", ah, "BOTTOMLEFT", 20, 2)
	end
	tab:SetText(L["Enso · Mejoras"])
	if UI.tabIndex and PanelTemplates_TabResize then pcall(PanelTemplates_TabResize, tab, 15, nil, 70) end
	-- la plantilla llamaría a SetDisplayMode: la nuestra solo muestra el panel
	tab:SetScript("OnClick", function()
		HUI:Sound("click")
		UI.Show()
	end)
	return tab
end

-- Agarradera de la esquina: arrastrar cambia el tamaño, clic derecho vuelve al de serie
-- Agarradera de la esquina: agranda la ventana de la subasta (la página va
-- dentro); clic derecho vuelve al tamaño de serie.
local function BuildGrip(p)
	local g = CreateFrame("Button", nil, p)
	g:SetSize(16, 16)
	g:SetPoint("BOTTOMRIGHT", -3, 3)
	g:SetFrameLevel(p:GetFrameLevel() + 20)
	g:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
	g:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
	g:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
	g:SetScript("OnMouseDown", function(_, button)
		local ah = AuctionHouseFrame
		if button == "LeftButton" and ah and UI.ahSize then
			ah:SetResizable(true)
			ah:StartSizing("BOTTOMRIGHT")
		end
	end)
	g:SetScript("OnMouseUp", function(_, button)
		local ah = AuctionHouseFrame
		if button == "RightButton" then
			if HUI.db.upgrades then HUI.db.upgrades.win = nil end
		elseif ah then
			ah:StopMovingOrSizing()
			HUI.db.upgrades = HUI.db.upgrades or {}
			HUI.db.upgrades.win = { w = math.floor((ah:GetWidth() or 0) + 0.5), h = math.floor((ah:GetHeight() or 0) + 0.5) }
		end
		UI.Grow()
	end)
	g:SetScript("OnEnter", function(self)
		if not GameTooltip then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(L["Arrastra para cambiar el tamaño"])
		GameTooltip:AddLine(L["Clic derecho: tamaño de serie"], 1, 1, 1)
		GameTooltip:Show()
	end)
	g:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
	UI.grip = g
end

local function Clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end

-- Con la página de Enso a la vista, la ventana de la subasta toma el tamaño
-- guardado (o el de serie); su tamaño propio se apunta para devolverlo.
function UI.Grow()
	local ah = AuctionHouseFrame
	if not ah then return end
	if not UI.ahSize then
		UI.ahSize = { ah:GetWidth() or 0, ah:GetHeight() or 0 }
		local minW, minH = UI.ahSize[1], UI.ahSize[2]
		if ah.SetResizeBounds then
			ah:SetResizeBounds(minW, minH, MAX_W, MAX_H)
		elseif ah.SetMinResize then
			ah:SetMinResize(minW, minH)
			ah:SetMaxResize(MAX_W, MAX_H)
		end
	end
	local win = HUI.db.upgrades and HUI.db.upgrades.win
	ah:SetSize(Clamp(win and tonumber(win.w) or DEF_W, UI.ahSize[1], MAX_W),
		Clamp(win and tonumber(win.h) or DEF_H, UI.ahSize[2], MAX_H))
	UI.Layout()
end

-- Otra pestaña o la subasta cerrada: la ventana vuelve a su tamaño.
function UI.Shrink()
	local ah, size = AuctionHouseFrame, UI.ahSize
	if not (ah and size) then return end
	UI.ahSize = nil
	ah:StopMovingOrSizing()
	ah:SetSize(size[1], size[2])
	if ah.SetResizable then ah:SetResizable(false) end
	UI.Layout()
end

-- Las filas que caben con el alto actual
function UI.Layout()
	local p, ah = UI.panel, AuctionHouseFrame
	if not (p and UI.top) then return end
	local h = p:GetHeight() or 0
	if h <= 0 and ah then h = (ah:GetHeight() or 0) - 28 end -- aún sin medir: el hueco de la subasta
	local listH = h - UI.top - 36 - 20
	UI.fit = math.min(ROWS, math.max(1, math.floor(listH / ROW_H)))
	if UI.visible then UI.Scroll(0) end
end

function UI.Build()
	if UI.panel then return UI.panel end
	local ah = AuctionHouseFrame
	if not ah then return nil end
	UI.pal = Pal()

	local p = CreateFrame("Frame", nil, ah)
	UI.panel = p
	p:SetFrameLevel(ah:GetFrameLevel() + 50)
	p:EnableMouse(true)
	p:EnableMouseWheel(true)
	p:SetScript("OnMouseWheel", function() end)
	-- dentro de la ventana de la subasta; el mínimo es su hueco de siempre,
	-- y los filtros se acomodan a ese ancho
	p:SetPoint("TOPLEFT", ah, "TOPLEFT", 6, -24)
	p:SetPoint("BOTTOMRIGHT", ah, "BOTTOMRIGHT", -4, 4)
	local W = (ah:GetWidth() or 0) > 0 and ah:GetWidth() - 10 or 790
	local H = (ah:GetHeight() or 0) > 0 and ah:GetHeight() - 28 or 510
	UI.minW, UI.minH = W, H
	Box(p)
	Paint(p, { UI.pal.win[1], UI.pal.win[2], UI.pal.win[3], 1 }, LINE)

	BuildHeader(p)
	UI.top = 64 + BuildFilters(p, W)
	BuildList(p, UI.top)
	BuildDetail(p, UI.top)
	BuildFooter(p)
	BuildGrip(p)
	p:SetScript("OnSizeChanged", function() UI.Layout() end)
	UI.Layout()

	-- el contador de espera de ESCANEAR, una vez por segundo
	local acc = 0
	p:SetScript("OnUpdate", function(_, elapsed)
		acc = acc + elapsed
		if acc < 1 then return end
		acc = 0
		UI.UpdateScan()
	end)

	if hooksecurefunc and ah.SetDisplayMode then
		hooksecurefunc(ah, "SetDisplayMode", function(_, mode) UI.OnDisplayMode(mode) end)
	end
	p:Hide()
	UI.tab = BuildTab(ah)
	-- a la vista (también desde la pestaña de LibAHTab, que solo la muestra):
	-- la subasta se agranda; al apartarse, vuelve a su tamaño
	p:SetScript("OnShow", function()
		UI.Grow()
		UI.Refresh()
	end)
	p:SetScript("OnHide", function() UI.Shrink() end)
	return p
end

---------------------------------------------------------------------------
-- Sitio de la pestaña: tras la última visible, también las de otros addons
---------------------------------------------------------------------------
-- ¿f está anclada, directa o indirectamente, a nuestra pestaña?
local function DependsOnTab(f)
	for _ = 1, 20 do
		if not (f and f.GetPoint) then return false end
		local _, rel = f:GetPoint(1)
		if rel == UI.tab then return true end
		f = rel
	end
	return false
end

local function Usable(f)
	return f and f ~= UI.tab and f ~= UI.panel and f.IsShown and f:IsShown() and not DependsOnTab(f)
end

local function LastTab(ah)
	local tabs = ah.Tabs or {}
	local best
	for i = #tabs, 1, -1 do
		if Usable(tabs[i]) then best = tabs[i] break end
	end
	-- con el diseño ya calculado: también las pestañas de otros addons que no
	-- están en ah.Tabs (misma fila y alto que la primera de Blizzard)
	local first = tabs[1]
	local bottom = first and first.GetBottom and first:GetBottom()
	if not (bottom and ah.GetChildren) then return best end
	local h = first:GetHeight() or 0
	local right = best and best.GetRight and best:GetRight() or 0
	for _, f in ipairs({ ah:GetChildren() }) do
		local b, r = f.GetBottom and f:GetBottom(), f.GetRight and f:GetRight()
		if b and r and r > right and math.abs(b - bottom) <= 4 and math.abs((f:GetHeight() or 0) - h) <= 8
			and Usable(f) then
			best, right = f, r
		end
	end
	return best
end

function UI.PlaceTab()
	local ah, tab = AuctionHouseFrame, UI.tab
	if not (ah and tab) or UI.lib then return end
	local target = LastTab(ah)
	if not target then return end
	tab:ClearAllPoints()
	if not pcall(tab.SetPoint, tab, "LEFT", target, "RIGHT", UI.gap[1], UI.gap[2]) then
		tab:ClearAllPoints()
		tab:SetPoint("TOPLEFT", ah, "BOTTOMLEFT", 20, 2)
	end
end

---------------------------------------------------------------------------
-- Mostrar / ocultar
---------------------------------------------------------------------------
local function SelectBlizzardTab(mode)
	local ah = AuctionHouseFrame
	if not (ah and ah.Tabs and PanelTemplates_SetTab) then return end
	for i, tab in ipairs(ah.Tabs) do
		if tab ~= UI.tab and tab.displayMode ~= nil and tab.displayMode == mode then
			return PanelTemplates_SetTab(ah, i)
		end
	end
end

function UI.Show()
	if not UI.Build() then return end
	if UI.lib then pcall(UI.lib.SetSelected, UI.lib, "Enso") end
	UI.panel:Show()
	UI.Grow()
	if UI.tabIndex and PanelTemplates_SetTab then PanelTemplates_SetTab(AuctionHouseFrame, UI.tabIndex) end
	UI.Refresh()
end

function UI.Hide()
	if not (UI.panel and UI.panel:IsShown()) then return end
	UI.panel:Hide()
	UI.Shrink()
	local ah = AuctionHouseFrame
	local mode = ah and ah.displayMode
	-- LibAHTab deja la subasta sin vista: se vuelve a Comprar
	local buy = AuctionHouseFrameDisplayMode and AuctionHouseFrameDisplayMode.Buy
	if ah and not mode and buy and ah.SetDisplayMode then
		ah:SetDisplayMode(buy)
		mode = buy
	end
	SelectBlizzardTab(mode)
end

-- Blizzard cambió de pestaña (o la misma de antes): el panel se aparta
function UI.OnDisplayMode(mode)
	if not (UI.panel and UI.panel:IsShown()) then return end
	UI.panel:Hide()
	UI.Shrink()
	SelectBlizzardTab(mode)
end

---------------------------------------------------------------------------
-- Datos
---------------------------------------------------------------------------
-- Pide las filas (la pasada se comparte con el aviso de Upgrades); solo la
-- respuesta más nueva se dibuja.
function UI.Fetch()
	req = req + 1
	local mine = req
	UP:Rows(function(rows, missing)
		if mine ~= req then return end
		UI.rows, UI.missing = rows, missing or 0
		if UI.panel and UI.panel:IsShown() then UI.Draw() end
	end)
end

function UI.Refresh()
	if not (UI.panel and UI.panel:IsShown()) then return end
	UI.Draw()
	UI.Fetch()
end

function UI.SetFilter(key)
	UI.filter, UI.offset = key, 0
	UI.Draw()
end

function UI.SetSort(mode)
	UI.sort, UI.offset = mode, 0
	UI.Draw()
end

function UI.Scroll(n)
	local max = math.max(0, #UI.visible - UI.fit)
	UI.offset = math.max(0, math.min(max, UI.offset + n))
	UI.DrawList()
end

function UI.Selected()
	for _, row in ipairs(UI.visible) do
		if row.link == UI.sel then return row end
	end
	return UI.visible[1]
end

---------------------------------------------------------------------------
-- Dibujo
---------------------------------------------------------------------------
function UI.UpdateScan()
	local b = UI.scanBtn
	if not b then return end
	local S = ns.UpScan
	if S.reading then
		b.disabled = true
		b.text:SetText(L["escaneando…"])
	else
		b.disabled = false
		b.text:SetText(L["ESCANEAR"])
	end
	b:Paint()
	local data = S.Data()
	if S.lastAbort == "other" or S.lastAbort == "failure" or S.lastAbort == "timeout" then
		UI.scanNote:SetText(L["se cortó · pulsa ESCANEAR"])
	elseif data and data.t then
		local min = math.max(0, math.floor((time() - data.t) / 60))
		if min >= 60 then
			UI.scanNote:SetText(string.format(L["hace %d h · %d piezas"], math.floor(min / 60), data.n or 0))
		else
			UI.scanNote:SetText(string.format(L["hace %d min · %d piezas"], min, data.n or 0))
		end
	else
		UI.scanNote:SetText(L["sin escaneo"])
	end
end

local function DrawHeader(budget)
	local st = UP:State()
	local class = UnitClass and UnitClass("player") or ""
	local tree = UP.TreeName(st.tree)
	if tree then
		UI.panel.who:SetText(string.format(L["%s · %s · nivel %d"], class, tree, st.level or 0))
	else
		UI.panel.who:SetText(string.format(L["%s · nivel %d"], class, st.level or 0))
	end
	local a = UI.pal.accent
	UI.goldBox.value:SetText(C.Money(budget.money))
	TColor(UI.goldBox.value, GOLD)
	Paint(UI.goldBox, CLEAR, LINE)
	UI.reserveBox.value:SetText(C.Money(budget.reserve))
	Paint(UI.reserveBox, CLEAR, LINE)
	UI.availBox.value:SetText(C.Money(budget.avail))
	TColor(UI.availBox.value, a)
	TColor(UI.availBox.label, a)
	Paint(UI.availBox, Tint(a, 0.08), a)
	UI.UpdateScan()
	for _, b in ipairs(UI.filterBtns) do
		b.sel = b.key == UI.filter
		b:Paint()
	end
	for _, b in ipairs(UI.sortBtns) do
		b.sel = b.key == UI.sort
		b:Paint()
	end
end

function UI.PaintRow(r)
	local a = UI.pal.accent
	local on = r.row and r.row.link == UI.sel
	Color(r.bg, on and Tint(a, 0.08) or (r.hover and { 1, 1, 1, 0.04 }) or CLEAR)
	Color(r.edge, on and a or CLEAR)
end

function UI.DrawList()
	local maxGain = 0
	for _, row in ipairs(UI.visible) do maxGain = math.max(maxGain, row.gain or 0) end
	local a = UI.pal.accent
	for i, r in ipairs(UI.lines) do
		-- solo las que caben: las de más abajo taparían el pie
		local row = i <= UI.fit and UI.visible[UI.offset + i] or nil
		r.row = row
		if row then
			local q = QualityColor(row.quality)
			r.icon:SetTexture(row.icon)
			Color(r.iconEdge, q)
			r.name:SetText(row.name)
			TColor(r.name, q)
			r.sub:SetText(string.format(L["%s · nivel %d"], SlotName(row), row.req or 0))
			r.gain:SetText("+" .. UP.Percent(row.gain) .. (row.from and row.from > 0 and "%" or ""))
			TColor(r.gain, Lift(a, 0.35))
			r.bar:SetWidth(math.max(1, BAR_W * (maxGain > 0 and row.gain / maxGain or 0)))
			Color(r.bar, a)
			r.price:SetText(C.Money(row.price or 0))
			r.net:SetText(C.Money(row.net or 0))
			local text, col = VerdictText(row)
			r.verdict:SetText(text)
			TColor(r.verdict, col)
			Paint(r.verdictBox, CLEAR, col)
			UI.PaintRow(r)
			r:Show()
		else
			r:Hide()
		end
	end
end

local function StatName(key)
	local s = _G[key]
	return type(s) == "string" and s or key
end

local function DrawDetail(row, weights)
	local d = UI.detail
	local show = row ~= nil
	for _, part in ipairs({ d.name, d.old, d.scoreBox, d.search, d.confirm }) do part:SetShown(show) end
	d.empty:SetShown(not show)
	for _, s in ipairs(d.stats) do
		s.k:SetText("") s.v:SetText("")
	end
	if not row then return end
	local a = UI.pal.accent
	d.name:SetText(row.name)
	TColor(d.name, QualityColor(row.quality))
	d.old:SetText(string.format(L["en vez de %s"], row.oldName or L["(vacío)"]))
	for i, s in ipairs(d.stats) do
		local diff = row.diff and row.diff[i]
		if diff then
			local w = weights[diff.key]
			if diff.key == "ITEM_MOD_DAMAGE_PER_SECOND_SHORT" then
				w = math.max(weights.DPS_MELEE or 0, weights.DPS_RANGED or 0)
			end
			s.k:SetText(StatName(diff.key))
			s.v:SetText((diff.delta > 0 and "+" or "-") .. UP.Percent(math.abs(diff.delta)))
			TColor(s.v, (not w or w == 0) and DIM or diff.delta > 0 and a or ORANGE)
		end
	end
	local pct = row.from and row.from > 0
	d.score:SetText(string.format("%s » %s%s (+%s%s)|r", UP.Percent(row.from or 0), Hex(a), UP.Percent(row.to or 0),
		UP.Percent(row.gain), pct and "%" or ""))
	d.sell:SetText(string.format(L["El viejo se vende por %s · neto %s"],
		(row.oldSell or 0) > 0 and C.Money(row.oldSell) or L["nada"], C.Money(row.net or 0)))
	if row.per == math.huge then
		d.per:SetText(L["Gratis: lo cubre la venta del viejo."])
	else
		d.per:SetText(string.format(L["+%s%% por cada oro gastado"], UP.Percent(row.per or 0)))
	end
	d.search:Paint()
end

local function DrawCombo(budget)
	local d = UI.detail
	local today = {}
	for _, row in ipairs(UI.rows or {}) do
		if row.verdict ~= "LEVEL" then today[#today + 1] = row end
	end
	local picks, net, gain = C.BestCombo(today, budget.avail)
	UI.picks = picks
	d.comboTitle:SetText(string.format(L["MEJOR COMBINACIÓN CON %s"], C.Money(budget.avail)))
	-- la segunda de un par (dedos, abalorios) va contra la otra ranura: net2
	local seen, lines = {}, {}
	for _, p in ipairs(picks) do
		local second = p.replaced and seen[p.replaced]
		if p.replaced then seen[p.replaced] = true end
		lines[#lines + 1] = { p, second and (p.net2 or p.net) or p.net }
	end
	local shown = #lines > MAX_PICKS and MAX_PICKS - 1 or #lines
	for i, c in ipairs(d.combo) do
		local l = lines[i]
		if i <= shown then
			c.name:SetText(l[1].name)
			TColor(c.name, QualityColor(l[1].quality))
			c.net:SetText(C.Money(l[2]))
		elseif i == shown + 1 and #lines > shown then
			c.name:SetText(string.format(L["y %d más"], #lines - shown))
			TColor(c.name, DIM)
			c.net:SetText("")
		elseif i == 1 then
			c.name:SetText(L["Nada cabe en lo disponible."])
			TColor(c.name, DIM)
			c.net:SetText("")
		else
			c.name:SetText("")
			c.net:SetText("")
		end
	end
	if #picks > 0 then
		local pct = picks[1].from and picks[1].from > 0
		d.comboTotal:SetText(string.format(L["Total +%s%s"], UP.Percent(gain), pct and "%" or ""))
		d.comboNet:SetText(C.Money(net))
	else
		d.comboTotal:SetText("")
		d.comboNet:SetText("")
	end
end

local function DrawFooter(budget)
	local w = Hex(TXT)
	if budget.hasTrainer then
		UI.reserveText:SetText(string.format(L["Reserva: entrenamiento niv. %d–%d %s (leído del entrenador)"],
			budget.trainFrom, budget.trainTo, w .. C.Money(budget.train) .. "|r"))
	else
		UI.reserveText:SetText(string.format(L["Reserva: entrenamiento niv. %d–%d: abre tu entrenador para calcularla"],
			budget.trainFrom, budget.trainTo))
	end
	UI.mountText:SetText(string.format(L["Ahorro para la montura %s"], C.Money((UP:Cfg("mountGold") or 0) * 10000)))
	PaintSwitch(UI.mountBtn)
end

function UI.Draw()
	if not UI.panel then return end
	local budget = UP:Budget()
	DrawHeader(budget)
	DrawFooter(budget)

	-- COMPRAR / CARO con el disponible de ahora (montura, oro), sin esperar a
	-- Rows; el disponible no quita filas, así que un nil deja el veredicto de Rows
	local st = UP:State()
	local ctx = { level = st.level, avail = budget.avail, money = budget.money, minGain = UP:Cfg("minGain"),
		nextLevels = UP:Cfg("nextLevels") }
	local visible = {}
	for _, row in ipairs(UI.rows or {}) do
		row.verdict = C.Verdict(row, ctx) or row.verdict
		if UI.filter == "all" or row.group == UI.filter then visible[#visible + 1] = row end
	end
	C.Sort(visible, UI.sort)
	UI.visible = visible
	UI.offset = math.max(0, math.min(UI.offset, #visible - UI.fit))
	UI.DrawList()

	local note
	if not ns.UpScan.Data() then
		note = L["Pulsa ESCANEAR para leer la subasta"]
	elseif UI.rows and #UI.rows == 0 and UI.missing == 0 then
		note = L["Nada en la subasta mejora tu equipo ahora"]
	elseif UI.rows and #UI.rows > 0 and #visible == 0 then
		note = L["Ninguna mejora en esta ranura"]
	end
	UI.note:SetText(note or "")
	UI.note:SetShown(note ~= nil)
	if (UI.missing or 0) > 0 then
		UI.loading:SetText(string.format(L["cargando… %d piezas"], UI.missing))
		UI.loading:Show()
	else
		UI.loading:Hide()
	end

	local row = UI.Selected()
	UI.sel = row and row.link
	for _, r in ipairs(UI.lines) do UI.PaintRow(r) end
	DrawDetail(row, UP:State().weights or {})
	DrawCombo(budget)
end

---------------------------------------------------------------------------
-- Buscar en la subasta de Blizzard: nunca compra, solo busca el nombre
---------------------------------------------------------------------------
-- La subasta moderna agrupa las variantes («del Mono», «del Oso») bajo el
-- objeto base: se busca su nombre sin sufijo, si el juego ya lo tiene.
function UI.BaseName(row)
	local id = row.link and tonumber(row.link:match("item:(%d+)"))
	local name = id and C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
	if not name and id then name = UP.ItemInfo(id) end
	return name or row.name
end

function UI.SearchInAH(name)
	local ah = AuctionHouseFrame
	local bar = ah and ah.SearchBar
	local buy = AuctionHouseFrameDisplayMode and AuctionHouseFrameDisplayMode.Buy
	if ah and ah.SetDisplayMode and buy and bar and bar.SetSearchText and bar.StartSearch then
		ah:SetDisplayMode(buy)
		UI.Hide()
		bar:SetSearchText(name)
		bar:StartSearch()
	else
		HUI:Print(string.format(L["Busca en la subasta: %s"], name))
	end
end

-- La pieza en la vista de compra de Blizzard (la de sus botones de compra):
-- con la variante más barata del escaneo. Si el juego aún no tiene los datos
-- de esa variante, la búsqueda por nombre.
function UI.Buy(row)
	local ah, CAH = AuctionHouseFrame, C_AuctionHouse
	local id = ns.UpScan.ItemID(row.link)
	if id and ah and ah.SelectBrowseResult and CAH then
		local lv, sfx = row.lv or 0, row.sfx or 0
		local key = CAH.MakeItemKey and CAH.MakeItemKey(id, lv, sfx, 0)
			or { itemID = id, itemLevel = lv, itemSuffix = sfx, battlePetSpeciesID = 0 }
		if CAH.GetItemKeyInfo and CAH.GetItemKeyInfo(key) then
			local ok = pcall(ah.SelectBrowseResult, ah, { itemKey = key, minPrice = row.price or 0, totalQuantity = 1 })
			if ok then
				UI.Hide()
				return
			end
		end
	end
	UI.SearchInAH(UI.BaseName(row))
end

---------------------------------------------------------------------------
-- Columna «Enso» en la búsqueda de Blizzard: un texto propio por fila
---------------------------------------------------------------------------
local BROWSE_RIGHT = 110 -- hueco a la derecha: la columna de cantidad de Blizzard
local BROWSE_WAIT = 1 -- segundos para agrupar GET_ITEM_INFO_RECEIVED

local labels = setmetatable({}, { __mode = "k" }) -- fila -> FontString
local asked = {} -- objetos ya pedidos en esta visita
local failed = {} -- errores ya avisados en esta visita
local queued

-- texto, r, g, b para un resultado, o nil (sin texto): apagada, sin datos o
-- algo que no es equipo. «—» = equipo que no sirve o no mejora.
function UI.BrowseText(itemKey)
	local id = itemKey and itemKey.itemID
	if not (id and UP:Cfg("enabled") and UP:Cfg("column")) then return nil end
	-- el objeto pelado, como lo guarda el escaneo (el sufijo de la búsqueda no es el del enlace)
	local link = ns.UpScan.Bare(id)
	local st = UP:State()
	local res, missing = UP:Evaluate(link, st)
	if missing then
		if not asked[id] then
			asked[id] = true
			UP.Request(link)
		end
		return nil
	end
	if not res then
		-- Evaluate también calla con equipo que no mejora: ese sí lleva «—»
		local equipLoc = select(9, UP.ItemInfo(link))
		if not C.SLOTS[equipLoc] then return nil end
	else
		-- la misma regla que la ventana; el precio aquí no cuenta
		local verdict = C.Verdict({ usable = res.usable, gain = res.gain, req = res.req, net = 0 },
			{ level = st.level, avail = 0, minGain = UP:Cfg("minGain"), nextLevels = UP:Cfg("nextLevels") })
		if verdict == "LEVEL" then
			return string.format(L["niv. %d"], res.req), DIM[1], DIM[2], DIM[3]
		elseif verdict then
			local a = HUI.colors.accent
			return "+" .. UP.Percent(res.gain) .. "%", a[1], a[2], a[3]
		end
	end
	return "—", DIM[1], DIM[2], DIM[3]
end

local function PaintBrowseRow(row)
	local data = row.GetElementData and row:GetElementData()
	-- en la lista de Blizzard el elemento es un índice: los datos van en rowData
	if not (type(data) == "table" and data.itemKey) then data = row.rowData end
	local text, r, g, b = UI.BrowseText(data and data.itemKey)
	local fs = labels[row]
	if not text then
		if fs then fs:Hide() end
		return
	end
	if not fs then
		fs = Text(row, "head", 13, DIM, "RIGHT")
		fs:SetPoint("RIGHT", row, "RIGHT", -BROWSE_RIGHT, 0)
		labels[row] = fs
	end
	fs:SetText(text)
	fs:SetTextColor(r, g, b, 1)
	fs:Show()
end

-- cada error distinto, una vez por visita (no una por fila y cuadro)
local function Fail(err)
	local key = tostring(err)
	if failed[key] then return end
	failed[key] = true
	UP.Report(err)
end

-- una fila mala no corta las demás ni la lista de Blizzard
local function BrowseRow(row)
	local ok, err = pcall(PaintBrowseRow, row)
	if ok then return end
	if labels[row] then labels[row]:Hide() end
	Fail(err)
end

local function PaintBrowse(box)
	local ok, err = pcall(function()
		if box.ForEachFrame then
			box:ForEachFrame(BrowseRow)
		elseif box.GetFrames then
			for _, row in ipairs(box:GetFrames()) do BrowseRow(row) end
		end
	end)
	if not ok then Fail(err) end
end

-- Se engancha una vez y solo por hooksecurefunc y callbacks. Hacen falta los
-- dos: RefreshScrollFrame (resultados nuevos) y el cambio de rango del
-- ScrollBox (al desplazar las filas se reutilizan). Sin esa estructura, nada.
function UI.HookBrowse()
	if UI.browseHooked then return end
	local function at(t, k) return type(t) == "table" and t[k] or nil end
	local list = at(at(AuctionHouseFrame, "BrowseResultsFrame"), "ItemList")
	local box = at(list, "ScrollBox")
	if type(box) ~= "table" then return end
	local function paint() PaintBrowse(box) end
	local refresh = hooksecurefunc and list.RefreshScrollFrame
		and pcall(hooksecurefunc, list, "RefreshScrollFrame", paint)
	local scroll = box.RegisterCallback and pcall(box.RegisterCallback, box, "OnDataRangeChanged", paint, UI)
	if refresh or scroll then UI.browseHooked, UI.PaintBrowse = true, paint end
end

-- llegaron datos de objetos: las filas visibles otra vez, como mucho 1 por segundo
local function QueueBrowse()
	if queued or not (UI.browseHooked and AuctionHouseFrame:IsShown()) then return end
	queued = true
	C_Timer.After(BROWSE_WAIT, function()
		queued = false
		if AuctionHouseFrame:IsShown() then UI.PaintBrowse() end
	end)
end

---------------------------------------------------------------------------
-- Eventos: la pestaña se crea al abrir la subasta por primera vez
---------------------------------------------------------------------------
local visit = 0 -- cada apertura de la subasta; la espera de una vieja no vale
local function OnShow()
	if not UI.Build() then return end
	UI.HookBrowse()
	-- las filas se piden ya: el aviso de Upgrades pide las mismas a la vez
	if ns.UpScan.Data() then UI.Fetch() end
	-- Blizzard y otros addons agregan pestañas y eligen la suya al abrir:
	-- un momento después, la pestaña se pone al final y el panel se abre
	visit = visit + 1
	local mine = visit
	C_Timer.After(0.2, function()
		local ah = AuctionHouseFrame
		if mine ~= visit or not (ah and ah:IsShown()) then return end
		UI.PlaceTab()
		if UP:Cfg("autoOpen") then UI.Show() end
		if UP:Cfg("scanOnOpen") then
			ns.UpScan.Start(2)
			UI.UpdateScan()
		end
	end)
end

local function OnEvent(_, event)
	if event == "AUCTION_HOUSE_SHOW" then
		-- AuctionHouseFrame se carga al abrir la subasta: si aún no está, al cuadro siguiente
		if AuctionHouseFrame then OnShow() else C_Timer.After(0, OnShow) end
	elseif event == "AUCTION_HOUSE_CLOSED" then
		visit = visit + 1
		if UI.panel then UI.panel:Hide() end
		UI.Shrink()
		req = req + 1
		UI.rows, UI.missing = nil, 0
		asked, failed = {}, {}
	elseif event == "GET_ITEM_INFO_RECEIVED" then
		QueueBrowse()
	elseif event == "PLAYER_MONEY" then
		UI.Refresh()
	else
		-- equipo, nivel o talentos: al cuadro siguiente, cuando Upgrades ya
		-- haya invalidado su estado (el orden de los marcos no está garantizado)
		C_Timer.After(0, UI.Refresh)
	end
end

-- El escaneo solo pide páginas con nuestra pestaña o la compra de Blizzard a
-- la vista: en vender, tus subastas o la pestaña de otro addon, espera.
function UI.ScanHold()
	if UI.panel and UI.panel:IsShown() then return false end
	local ah = AuctionHouseFrame
	local buy = AuctionHouseFrameDisplayMode and AuctionHouseFrameDisplayMode.Buy
	return ah ~= nil and buy ~= nil and ah.displayMode ~= nil and ah.displayMode ~= buy
end

function UI.Init()
	if UI.events or not HUI.IS_FOREVER then return end
	UI.events = CreateFrame("Frame")
	UI.events:SetScript("OnEvent", OnEvent)
	HUI:SafeRegister(UI.events, "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "PLAYER_MONEY",
		"GET_ITEM_INFO_RECEIVED", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP", "CHARACTER_POINTS_CHANGED")
	ns.UpScan.Hold = UI.ScanHold
	local prev = ns.UpScan.OnDone
	ns.UpScan.OnDone = function()
		if prev then prev() end
		UI.Refresh()
	end
end

-- Solo cuando el módulo arranca (Forever y encendido)
local enable = UP.Enable
function UP:Enable(...)
	enable(self, ...)
	if self.frame then UI.Init() end
end
