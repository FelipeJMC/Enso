-- Enso · Diseños de los miembros de grupo y banda (1.10.0)
--
--   ZEN   A = LINE     nombre con contorno y barra fina, sin caja
--         B = CANVAS   la casilla entera es la vida
--   POP   A = PANEL    un panel oscuro por grupo, con etiqueta y filas
--         B = CAPSULE  círculo y cápsula con el nombre dentro
--   OLD   los marcos de antes de la 1.10.0 (Party.lua y Raid.lua)
--
-- Se elige en el diseñador, por separado para grupo ("party"), banda de hasta
-- 20 ("20") y de 21 a 40 ("40"). Medidas y piezas se guardan por diseño:
--   db.party.skin = "B" | "OLD" (nil = A) · db.raid.skin20 / skin40
--   db.party.size_LINE, db.raid.size20_LINE ...      medidas (MS.DIMS)
--   db.party.design_LINE, db.raid.design20_LINE ...  piezas (HUI.GroupDesign)
-- TÁCTICO y ESTELAR: siempre OLD.
--
-- Aquí se crean, colocan y pintan las piezas; las unidades y los sucesos son de
-- Party.lua y Raid.lua. La vida puede ser un valor SECRETO: nunca se compara.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local MS = {}
HUI.MemberSkins = MS

local IsSecret = issecretvalue or function() return false end
local TEX = (M.path or "") .. [[Textures\]]
local CIRCLE, ARROW = TEX .. "port_circle.tga", TEX .. "arrow_r.tga"

local WHITE, BLACK = { 1, 1, 1, 1 }, { 0, 0, 0, 1 }
local GOLD, LOW = { 1, 0.82, 0.29, 1 }, { 1, 0.42, 0.37, 1 }
local OFFNAME, OFFTEXT, SOFT = { 0.66, 0.68, 0.72, 1 }, { 0.79, 0.80, 0.82, 1 }, { 0.87, 0.90, 0.93, 1 }
local CYAN, BLUE = { 0.25, 0.82, 0.88, 1 }, { 0.2, 0.6, 1, 1 }
local INK, TRACK, RIM = { 0.106, 0.114, 0.165, 1 }, { 0.043, 0.047, 0.075, 1 }, { 0.03, 0.03, 0.047, 1 }
local PURPLE = { 0.357, 0.294, 0.816, 1 }
local LOW_HP = 0.35

---------------------------------------------------------------------------
-- Qué diseño toca
---------------------------------------------------------------------------
MS.MEMBER = { party = true, ["20"] = true, ["40"] = true }
local BY_LOOK = { MINIMAL = { A = "LINE", B = "CANVAS" }, ALEGRE = { A = "PANEL", B = "CAPSULE" } }
MS.NAME = { LINE = L["LÍNEA"], CANVAS = L["LIENZO"], PANEL = L["PANEL"], CAPSULE = L["CÁPSULA"], OLD = L["ANTERIOR"] }
local POP = { PANEL = true, CAPSULE = true }

local function Look()
	return BY_LOOK[HUI.isMinimal and "MINIMAL" or HUI.isAlegre and "ALEGRE" or ""]
end
-- Tabla de ajustes y final de la clave
local function Store(kind)
	local sec = kind == "party" and "party" or "raid"
	HUI.db[sec] = HUI.db[sec] or {}
	return HUI.db[sec], kind == "party" and "" or kind
end

function MS:Choice(kind)
	local db, k = Store(kind)
	local v = db["skin" .. k]
	return (v == "B" or v == "OLD") and v or "A"
end
-- "LINE", "CANVAS", "PANEL", "CAPSULE" o nil (ANTERIOR, y los estilos congelados)
function MS:Style(kind)
	if not self.MEMBER[kind] then return nil end
	local look = Look()
	return look and look[self:Choice(kind)] or nil
end
-- Para comparar lo elegido con lo que se creó al arrancar
function MS:Key(kind) return self:Style(kind) or "OLD" end
function MS:Options()
	local look = Look()
	if not look then return nil end
	return { { "A", self.NAME[look.A] }, { "B", self.NAME[look.B] }, { "OLD", self.NAME.OLD } }
end
function MS:SetChoice(kind, v)
	local db, k = Store(kind)
	db["skin" .. k] = (v == "B" or v == "OLD") and v or nil
	self:Seed(kind)
end

-- La primera vez que se usa un diseño hereda solo lo elegido para los buffs
-- (encendidos, tiempo, solo los tuyos). Las piezas movidas no: son de otro dibujo
function MS:Seed(kind)
	local st = self:Style(kind)
	if not st then return end
	local db, k = Store(kind)
	local key = "design" .. k .. "_" .. st
	if db[key] then return end
	local old = db["design" .. k]
	old = old and old.buffs
	db[key] = old and { buffs = { show = old.show, timer = old.timer, mine = old.mine } } or {}
	if db[key].buffs and not next(db[key].buffs) then db[key].buffs = nil end
end

---------------------------------------------------------------------------
-- Medidas de serie. w, h: miembro · hp, pw: altos de vida y recurso · pww: %
-- de ancho del recurso · gap: entre miembros · cgap: entre grupos
---------------------------------------------------------------------------
MS.DIMS = {
	LINE = {
		party = { w = 150, h = 30, hp = 8, pw = 3, gap = 9 },
		["20"] = { w = 92, h = 23, hp = 6, pw = 2, gap = 5, cgap = 12 },
		["40"] = { w = 80, h = 20, hp = 5, pw = 2, gap = 4, cgap = 10 },
	},
	CANVAS = {
		party = { w = 150, h = 33, hp = 33, pw = 3, gap = 5 },
		["20"] = { w = 92, h = 25, hp = 25, pw = 2, gap = 3, cgap = 6 },
		["40"] = { w = 78, h = 22, hp = 22, pw = 2, gap = 2, cgap = 5 },
	},
	PANEL = {
		party = { w = 161, h = 37, hp = 9, pw = 3, gap = 3 },
		["20"] = { w = 86, h = 24, hp = 6, pw = 2, gap = 2, cgap = 13 },
		["40"] = { w = 78, h = 21, hp = 5, pw = 2, gap = 2, cgap = 12 },
	},
	CAPSULE = {
		party = { w = 161, h = 31, hp = 19, pw = 4, gap = 8 },
		["20"] = { w = 92, h = 19, hp = 14, pw = 2, gap = 6, cgap = 7 },
		["40"] = { w = 80, h = 17, hp = 12, pw = 2, gap = 4, cgap = 6 },
	},
}
-- Letra: nombre, %, cifra, nivel
local FONT = {
	LINE = { party = { 12, 10, 8, 8 }, ["20"] = { 10, 8, 7, 7 }, ["40"] = { 9, 8, 7, 7 } },
	CANVAS = { party = { 12, 10, 8, 8 }, ["20"] = { 10, 8, 7, 7 }, ["40"] = { 9, 8, 7, 7 } },
	PANEL = { party = { 10, 9, 7, 7 }, ["20"] = { 8, 7, 6, 6 }, ["40"] = { 8, 7, 6, 6 } },
	CAPSULE = { party = { 10, 9, 7, 7 }, ["20"] = { 8, 7, 6, 6 }, ["40"] = { 8, 7, 6, 6 } },
}
-- Aire del panel alrededor de las filas
local PAD = { party = { x = 6, top = 11, bottom = 4 }, raid = { x = 4, top = 9, bottom = 3 } }
local function Pad(kind) return kind == "party" and PAD.party or PAD.raid end

function MS:Dim(kind, field, style)
	style = style or self:Style(kind)
	if not style then return nil end
	local db, k = Store(kind)
	local own = db["size" .. k .. "_" .. style]
	return own and own[field] or self.DIMS[style][kind][field] or (field == "pww" and 100) or 0
end
function MS:SetDim(kind, field, v)
	local style = self:Style(kind)
	if not style then return end
	local db, k = Store(kind)
	local key = "size" .. k .. "_" .. style
	db[key] = db[key] or {}
	db[key][field] = v
end
function MS:ResetDims(kind)
	local style = self:Style(kind)
	if not style then return end
	local db, k = Store(kind)
	db["size" .. k .. "_" .. style] = nil
end

---------------------------------------------------------------------------
-- Piezas para el diseñador (Party.lua: GD.KIND_PARTS las nombra todas)
---------------------------------------------------------------------------
local ONLY_NEW = { mark = true, group = true, pct = true, val = true }
function MS:HasPart(kind, part, style)
	if part == "port" then return POP[style] or (style == nil and HUI.isAlegre and kind == "party") or false end
	if part == "leader" then return style ~= nil or kind == "party" end
	if part == "group" then return style ~= nil and (kind ~= "party" or style == "PANEL") end
	if ONLY_NEW[part] then return style ~= nil end
	return true
end
-- Apagadas de serie: en banda, el nivel y la cifra de vida
function MS:OffByDefault(kind, part)
	return kind ~= "party" and (part == "level" or part == "val") and self:Style(kind) ~= nil
end

---------------------------------------------------------------------------
-- Crear las piezas (una vez por marco)
---------------------------------------------------------------------------
local function Tex(p, layer, file, c, sub)
	local t = p:CreateTexture(nil, layer, nil, sub)
	t:SetTexture(file or M.white)
	if c then t:SetVertexColor(c[1], c[2], c[3], c[4] or 1) end
	return t
end
local function Level(f, n)
	local w = CreateFrame("Frame", nil, f)
	w:SetAllPoints()
	w:SetFrameLevel(f:GetFrameLevel() + n)
	return w
end
-- Las esquinas redondas de las texturas son para paneles grandes: aquí se
-- dibujan en un marco más pequeño de escala, y el radio encoge con él
local ROUND = 0.75
local function Small(p, scale, to)
	local w = CreateFrame("Frame", nil, p)
	w:SetScale(scale)
	w:SetAllPoints(to or p)
	w:SetFrameLevel(p:GetFrameLevel())
	return w
end
-- Borde alrededor de `to`: recto (cuatro lados) o redondeado. Devuelve las
-- texturas, para que también las pueda teñir el contenedor de auras
local function Edge(p, to, round, out)
	if round then
		local t = p:CreateTexture(nil, "OVERLAY")
		t:SetPoint("TOPLEFT", to, "TOPLEFT", -out, out)
		t:SetPoint("BOTTOMRIGHT", to, "BOTTOMRIGHT", out, -out)
		HUI:Slice(t, "round_s_edge.tga", 8)
		return { t }
	end
	local r = {}
	for i = 1, 4 do r[i] = Tex(p, "OVERLAY") end
	local t, b, l, d = r[1], r[2], r[3], r[4]
	t:SetPoint("TOPLEFT", to, "TOPLEFT", -out, out)
	t:SetPoint("BOTTOMRIGHT", to, "TOPRIGHT", out, 0)
	b:SetPoint("TOPLEFT", to, "BOTTOMLEFT", -out, 0)
	b:SetPoint("BOTTOMRIGHT", to, "BOTTOMRIGHT", out, -out)
	l:SetPoint("TOPLEFT", to, "TOPLEFT", -out, 0)
	l:SetPoint("BOTTOMRIGHT", to, "BOTTOMLEFT", 0, 0)
	d:SetPoint("TOPLEFT", to, "TOPRIGHT", 0, 0)
	d:SetPoint("BOTTOMRIGHT", to, "BOTTOMRIGHT", out, 0)
	return r
end
local function Arrow(p, right)
	local a = CreateFrame("Frame", nil, p)
	a:SetSize(6, 11)
	local e = Tex(a, "ARTWORK", ARROW, BLACK, 1)
	e:SetPoint("TOPLEFT", -1, 1)
	e:SetPoint("BOTTOMRIGHT", 1, -1)
	local t = Tex(a, "ARTWORK", ARROW, CYAN, 2)
	t:SetAllPoints()
	if right then
		e:SetTexCoord(1, 0, 0, 1)
		t:SetTexCoord(1, 0, 0, 1)
	end
	return a
end
-- Lo que rodean el borde blanco y el de disipable
local function Around(f) return f.mstyle == "CANVAS" and f or f.mstyle == "PANEL" and f.row or f.hp end

function MS:Skin(f, kind, style)
	style = style or self:Style(kind)
	local party, pop = kind == "party", POP[style]
	local font = FONT[style][kind]
	f.mstyle, f.mkind = style, kind
	local hp = CreateFrame("StatusBar", nil, f)
	f.hp = hp
	hp:SetSize(self:Dim(kind, "w", style), self:Dim(kind, "hp", style))
	HUI:UseBarTex(hp)
	if style == "PANEL" and HUI.RoundPill then HUI:RoundPill(hp) end
	local bg = Tex(hp, "BACKGROUND", nil, pop and TRACK or { 0, 0, 0, 0.55 })
	bg:SetAllPoints()
	hp.bg = bg
	if style == "LINE" then
		-- filo negro fino: la barra se recorta sobre cualquier fondo
		for _, t in ipairs(Edge(Level(f, 0), hp, false, 0.5)) do t:SetVertexColor(0, 0, 0, 0.75) end
	end
	HUI:AddTrail(hp)
	HUI:AttachPrediction(hp)
	HUI:AddFlow(hp)
	if style == "CANVAS" then
		-- velo sobre la vida: el nombre se lee también en los colores claros
		local veil = hp:CreateTexture(nil, "ARTWORK", nil, 5)
		veil:SetAllPoints(hp:GetStatusBarTexture())
		HUI:VGrad(veil, { 0, 0, 0, 0.18 }, { 0, 0, 0, 0.36 })
	end
	f.power = HUI:CreatePowerBar(f)
	f.power:SetFrameLevel(f:GetFrameLevel() + 4)
	if f.power.bg then
		local c = pop and TRACK or { 0, 0, 0, style == "CANVAS" and 0.25 or 0.55 }
		f.power.bg:SetVertexColor(c[1], c[2], c[3], c[4])
	end
	HUI:AddFlow(f.power)

	-- PANEL: la fila entera (un poco más ancha que el miembro)
	if style == "PANEL" then
		f.row = CreateFrame("Frame", nil, f)
		f.row:SetPoint("TOPLEFT", party and -3 or -2, 0)
		f.row:SetPoint("BOTTOMRIGHT", party and 3 or 2, 0)
		f.row:SetFrameLevel(f:GetFrameLevel())
	end
	-- Disipable (muestra; el de verdad, AddDispel) y, encima, objetivo
	f.dispFake = Level(f, 5)
	for _, t in ipairs(Edge(pop and Small(f.dispFake, ROUND) or f.dispFake, Around(f), pop, pop and 1 / ROUND or 1)) do t:SetVertexColor(unpack(BLUE)) end
	f.dispFake:Hide()
	f.mark = Level(f, 6)
	local on = CreateFrame("Frame", nil, f.mark)
	on:SetAllPoints()
	on:SetFrameLevel(f.mark:GetFrameLevel()) -- por debajo del círculo de CÁPSULA
	f.mark.on = on
	for _, t in ipairs(Edge(pop and Small(on, ROUND) or on, Around(f), pop, pop and 1 / ROUND or 1)) do t:SetVertexColor(1, 1, 1, 1) end
	if style == "PANEL" then
		local t = Tex(Small(on, ROUND), "BACKGROUND")
		t:SetAllPoints(f.row)
		HUI:Slice(t, "round_s_fill.tga", 8)
		t:SetVertexColor(1, 1, 1, 0.07)
	elseif style == "LINE" then
		f.arrowL, f.arrowR = Arrow(on, false), Arrow(on, true)
		f.arrowL:SetPoint("RIGHT", hp, "LEFT", -4, 0)
		f.arrowR:SetPoint("LEFT", hp, "RIGHT", 4, 0)
	end
	on:SetAlpha(0)

	-- POP: círculo. En grupo, tu retrato; en banda, el icono del rol dentro
	if pop then
		local p = CreateFrame("Frame", nil, f)
		p:SetFrameLevel(f:GetFrameLevel() + 7)
		f.port = p
		if style == "CAPSULE" then
			local halo = Tex(on, "ARTWORK", CIRCLE, WHITE)
			halo:SetPoint("TOPLEFT", p, "TOPLEFT", -1.5, 1.5)
			halo:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", 1.5, -1.5)
		end
		f.portRing = Tex(p, "BACKGROUND", CIRCLE)
		f.portRing:SetAllPoints()
		local b = party and 1.75 or 1.25
		local ink = Tex(p, "BORDER", CIRCLE, INK)
		ink:SetPoint("TOPLEFT", b, -b)
		ink:SetPoint("BOTTOMRIGHT", -b, b)
		if party then
			local face = p:CreateTexture(nil, "ARTWORK")
			face:SetPoint("TOPLEFT", b + 0.5, -b - 0.5)
			face:SetPoint("BOTTOMRIGHT", -b - 0.5, b + 0.5)
			local m = p:CreateMaskTexture()
			m:SetTexture(M.circleMask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
			m:SetAllPoints(face)
			face:AddMaskTexture(m)
			f.portFace = face
		end
	end

	-- Textos e iconos, por encima de las barras
	local tx = Level(f, 8)
	f.tx = tx
	local function Text(size, color)
		local fs = HUI:CreateText(tx, size, color, true)
		if style == "CAPSULE" and HUI.AlegreGroup then HUI.AlegreGroup.Outline(fs) end
		fs:SetWordWrap(false)
		return fs
	end
	f.name = Text(font[1], WHITE)
	f.name:SetJustifyH("LEFT")
	f.pct = Text(font[2], WHITE)
	f.status = Text(font[2], OFFTEXT)
	f.val = Text(font[3], SOFT)
	f.level = Text(font[4], GOLD)
	f.leader = HUI:CreateIcon(tx, "crown", font[1] - 2, GOLD, "OVERLAY")
	f.leader:Hide()
	-- rol: en ZEN, con sombra para que se vea sobre fondos claros
	local role = CreateFrame("Frame", nil, tx)
	if not pop then
		role.shade = Tex(role, "ARTWORK", nil, { 0, 0, 0, 0.9 })
		role.shade:SetPoint("TOPLEFT", 0.8, -0.8)
		role.shade:SetPoint("BOTTOMRIGHT", 0.8, -0.8)
	end
	role.tex = Tex(role, "OVERLAY")
	role.tex:SetAllPoints()
	role:Hide()
	f.role = role
	-- el nombre y lo que lleva pegado los coloca Fit
	f.name.huiOwnPlace, f.level.huiOwnPlace, f.leader.huiOwnPlace = true, true, true
	-- y estas van pegadas a otra pieza: si se mueve, la siguen
	f.val.huiGDFollow, role.huiGDFollow = true, pop and true or nil
	self:Layout(f)
end

---------------------------------------------------------------------------
-- Colocar: medidas del diseño y sitio de serie de cada pieza. GD:Apply suma
-- después el desplazamiento y el tamaño del diseñador (lee huiGDPts)
---------------------------------------------------------------------------
local function At(r, pt, rel, rpt, x, y, w, h)
	r.huiGDPts = { { pt, rel, rpt, x, y } }
	if w then
		r.huiGDSize = { w, h or w }
		r:SetSize(w, h or w)
	end
	r:ClearAllPoints()
	r:SetPoint(pt, rel, rpt, x, y)
end

local ruler
-- Ancho de un texto fijo con la letra de fs (sin leer lo que enseña fs, que
-- puede ser secreto)
local function Measure(fs, txt, scale)
	local file, size, flags = fs:GetFont()
	if not file then return 0 end
	ruler = ruler or UIParent:CreateFontString(nil, "ARTWORK")
	ruler:Hide()
	ruler:SetFont(file, size, flags or "")
	ruler:SetText(txt)
	return ruler:GetStringWidth() * (scale or 1)
end

function MS:Layout(f)
	local GD = HUI.GroupDesign
	local st, kind = f.mstyle, f.mkind
	local party = kind == "party"
	local W, H = self:Dim(kind, "w", st), self:Dim(kind, "h", st)
	local HP, PW = self:Dim(kind, "hp", st), self:Dim(kind, "pw", st)
	local hx, hy, px, py = 0, 0, 0, 0
	if GD then hx, hy, px, py = GD:BarOffsets(kind) end
	local hp, pw = f.hp, f.power
	local g = { w = W, right = 0 }
	f.geo = g
	-- barras: borde izquierdo, derecho y de abajo de cada una
	local hl, hr, hb, hh, pl, pr, pb = 0, 0, 0, HP, 0, 0, 0
	if st == "LINE" then
		hb = PW > 0 and PW + 1.5 or 0
		hh = math.max(2, math.min(HP, H - 10 - hb))
		g.x, g.y = 0, -(H - hb - hh) / 2
	elseif st == "CANVAS" then
		hh = H
		g.x, g.right = party and 5 or 4, party and 5 or 4
		g.y = -(party and 11 or 8.5)
		g.free = true -- el % va en otra línea: el nombre tiene todo el ancho
	elseif st == "PANEL" then
		local ps = math.max(10, H - (party and 9 or 8))
		local foot = party and 5 or 1.5
		hl, hr = ps + (party and 8 or 4), 2
		pl, pr, pb = hl + 2, hr + 2, foot
		hb = foot + (PW > 0 and PW + (party and 2 or 1) or 0)
		hh = math.max(2, math.min(HP, H - 10 - hb))
		g.x, g.right, g.y = hl, 2, -(H - hb - hh) / 2
		At(f.port, "LEFT", f, "LEFT", 1, 0, ps)
	else
		local ps = H - (party and 2 or 1)
		hl = ps * 0.8
		hh = math.max(6, math.min(HP, H))
		if party and PW > 0 then
			hh = math.max(6, math.min(HP, H - PW - 4))
			hb = PW + 4
			pl, pr, pb = ps, 7, 2
		else
			hb = (H - hh) / 2
			pl, pr, pb = ps, 4, hb
		end
		g.x, g.right, g.y = ps + (party and 6 or 3), party and 6 or 4, -(H - hb - hh / 2)
		At(f.port, "TOPLEFT", f, "TOPLEFT", 0, party and 0 or -0.5, ps)
	end
	hp:ClearAllPoints()
	hp:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", hl + hx, hb + hy)
	hp:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -hr + hx, hb + hy)
	hp:SetHeight(hh)
	f.pwOn = PW > 0
	pw:SetHeight(math.max(1, PW))
	pw:ClearAllPoints()
	pw:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", pl + px, pb + py)
	local pct = self:Dim(kind, "pww", st)
	if pct < 100 then pw:SetWidth(math.max(4, (W - pl - pr) * pct / 100))
	else pw:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -pr + px, pb + py) end

	local fs = FONT[st][kind]
	if POP[st] then
		-- en banda el círculo ES el rol; en grupo va pegado a su borde de abajo
		if party then At(f.role, "BOTTOMRIGHT", f.port, "BOTTOMRIGHT", 3, -2, 13)
		else At(f.role, "CENTER", f.port, "CENTER", 0, 0, f.port.huiGDSize[1] * 0.78) end
	else
		At(f.role, "LEFT", f, "TOPLEFT", g.x, g.y, fs[1] - 1)
	end
	if st == "CANVAS" then
		local low = PW > 0 and PW + 1.5 or 3
		At(f.pct, "BOTTOMRIGHT", f, "BOTTOMRIGHT", -g.right, low)
		At(f.status, "BOTTOMRIGHT", f, "BOTTOMRIGHT", -g.right, low)
	else
		At(f.pct, "RIGHT", f, "TOPRIGHT", -g.right, g.y)
		At(f.status, "RIGHT", f, "TOPRIGHT", -g.right, g.y)
	end
	At(f.val, "RIGHT", f.pct, "LEFT", -4, 0)
	if f.arrowL then
		local on = not GD or GD:Opt(kind, "mark", "arrows") ~= false
		f.arrowL:SetShown(on)
		f.arrowR:SetShown(on)
	end
	self:PlaceDispel(f)
	self:Fit(f)
end

-- Iconos de disipables: en grupo, a la derecha y por fuera; en banda, delante
-- del % (en LIENZO, encima), para no taparlo
local DISPEL_SIZE = { party = 18, ["20"] = 12, ["40"] = 11 }
local function DispelX(f)
	if f.mstyle == "PANEL" then return Pad("party").x + 3 end
	return f.arrowL and f.arrowL:IsShown() and 13 or 5
end
function MS:PlaceDispel(f)
	local d = f.dispel
	if not (d and f.geo) then return end
	local kind, g = f.mkind, f.geo
	local size = DISPEL_SIZE[kind]
	if kind == "party" then
		At(d, "TOPLEFT", f, "TOPRIGHT", DispelX(f), -(self:Dim(kind, "h", f.mstyle) - size) / 2)
	elseif f.mstyle == "CANVAS" and kind == "20" then
		At(d, "TOPRIGHT", f, "TOPRIGHT", -2, -2)
	else
		-- (LIENZO de 40: no cabe encima del %, así que también delante)
		local y = f.mstyle == "CANVAS" and -(self:Dim(kind, "h", f.mstyle) - size) / 2 or g.y + size / 2
		At(d, "TOPRIGHT", f, "TOPRIGHT", -(g.right + Measure(f.pct, "100%") + 2), y)
	end
end
-- Cuánto se apartan los buffs para dejar sitio a un icono de disipable
function MS:BuffShift(f, anchor)
	if f.mkind ~= "party" or anchor ~= "RIGHT" then return 0 end
	return DispelX(f) + DISPEL_SIZE.party
end

-- Nombre, nivel y corona: el nombre se acorta (…) antes de tocar lo que haya a
-- su derecha; el nivel y la corona van justo detrás
function MS:Fit(f)
	local GD, g, kind = HUI.GroupDesign, f.geo, f.mkind
	if not (GD and g) then return end
	local function Has(part, r) return r:IsShown() and (GD:Get(kind, part)) end
	local x, limit = g.x, g.w - g.x - g.right
	if not POP[f.mstyle] and Has("role", f.role) then
		local w = f.role.huiGDSize[1] * select(2, GD:Get(kind, "role")) + 2.5
		x, limit = x + w, limit - w
	end
	if not g.free then
		if (f.state or "") ~= "" then
			if GD:Get(kind, "status") then limit = limit - Measure(f.status, f.state, select(2, GD:Get(kind, "status"))) - 4 end
		else
			local on, size = GD:Get(kind, "pct")
			if on then limit = limit - Measure(f.pct, "100%", size) - 4 end
			on, size = GD:Get(kind, "val")
			if on then limit = limit - Measure(f.val, "99.9K", size) - 4 end
		end
	end
	local lv = (f.levelText or "") ~= "" and (GD:Get(kind, "level"))
	if lv then limit = limit - Measure(f.level, f.levelText, select(2, GD:Get(kind, "level"))) - 2.5 end
	local crown = Has("leader", f.leader)
	if crown then limit = limit - f.leader:GetWidth() - 3 end
	limit = math.max(14, limit)

	local name = f.name
	name:SetWidth(0)
	-- (ancho secreto: todo el sitio que haya)
	local ok, w = pcall(function() return math.min(math.ceil(name:GetStringWidth()) + 1, limit) end)
	name:SetWidth(ok and w or limit)
	local _, _, dx, dy = GD:Get(kind, "name")
	name:ClearAllPoints()
	name:SetPoint("LEFT", f, "TOPLEFT", x + dx, g.y + dy)
	_, _, dx, dy = GD:Get(kind, "level")
	f.level:ClearAllPoints()
	f.level:SetPoint("LEFT", name, "RIGHT", 2.5 + dx, -0.5 + dy)
	_, _, dx, dy = GD:Get(kind, "leader")
	f.leader:ClearAllPoints()
	f.leader:SetPoint("LEFT", lv and f.level or name, "RIGHT", 3 + dx, dy)
end

---------------------------------------------------------------------------
-- Disipables: iconos y borde del color del tipo (lo tiñe el juego)
---------------------------------------------------------------------------
function MS:AddDispel(f, unit)
	local kind = f.mkind
	f.dispel = HUI:CreateAuraContainer(f, { unit = unit, filter = "HARMFUL|RAID", size = DISPEL_SIZE[kind],
		max = kind == "party" and 3 or 2, perLine = 3, debuff = true, growLeft = kind ~= "party" or nil })
	if not f.dispel then return end
	f.dispel:SetFrameLevel(f:GetFrameLevel() + 9)
	self:PlaceDispel(f)
	local style = Enum and Enum.CustomAuraButtonDispelTypeTextureStyle
	if not style then return end
	local to, pop = Around(f), POP[f.mstyle]
	local c = HUI:CreateAuraContainer(f, { unit = unit, filter = "HARMFUL|RAID", size = 1, max = 1, perLine = 1,
		paint = function(button)
			button:SetSize(1, 1)
			pcall(button.EnableMouse, button, false)
			if pop then pcall(button.SetScale, button, ROUND) end
			for _, t in ipairs(Edge(button, to, pop, pop and 1 / ROUND or 1)) do
				pcall(button.AddDispelTypeTexture, button, t, { style = style.PreserveAsset,
					showWhenHarmful = true, showWithoutDispelType = true })
			end
		end })
	if c then
		c:SetPoint("TOPLEFT", f, "TOPLEFT")
		c:SetFrameLevel(f:GetFrameLevel() + 4)
		f.dispelEdge = c
	end
end
-- La banda reasigna sus botones: los contenedores siguen al miembro
function MS:DispelUnit(f, unit)
	for _, c in ipairs({ f.dispel or false, f.dispelEdge or false }) do
		if c then
			pcall(c.SetUnit, c, unit)
			pcall(c.SetEnabled, c, true)
			if c.UpdateAllAuras then pcall(c.UpdateAllAuras, c) end
		end
	end
end

---------------------------------------------------------------------------
-- Pintar
---------------------------------------------------------------------------
local ROLE_ICON = { TANK = "shield", HEALER = "heart_pulse", DAMAGER = "swords" }

function MS:SetRole(f, role)
	local ok, known = pcall(function() return ROLE_ICON[role] and role end)
	role = ok and known or nil
	f.roleKey = role
	if POP[f.mstyle] then
		local path = role and HUI.AlegreGroup and HUI.AlegreGroup.ROLE[role]
		f.role:SetShown(path and true or false)
		if path then f.role.tex:SetTexture(path) end
		return
	end
	-- ZEN: solo tanques y sanadores (lo demás es ruido)
	local icon = role and role ~= "DAMAGER" and HUI:IconPath(ROLE_ICON[role])
	f.role:SetShown(icon and true or false)
	if icon then
		f.role.tex:SetTexture(icon)
		f.role.shade:SetTexture(icon)
	end
end

-- Nivel: siempre, o solo si no es el tuyo
function MS:SetLevel(f, text, same)
	local GD = HUI.GroupDesign
	if same and GD and GD:Opt(f.mkind, "level", "when") ~= "ALWAYS" then text = "" end
	f.levelText = text
	f.level:SetText(text)
	f.level:SetTextColor(unpack(same and OFFTEXT or GOLD))
end

-- ¿Se ve el recurso de este miembro? (todos o solo los sanadores)
function MS:PowerOn(f)
	if not f.pwOn then return false end
	local GD = HUI.GroupDesign
	return not GD or GD:Opt(f.mkind, "power", "who") ~= "HEAL" or f.roleKey == "HEALER"
end

-- Muerto o desconectado: la palabra ocupa el sitio del % y el nombre se apaga
function MS:SetState(f, dead, offline)
	local st = dead and L["Muerto"] or offline and (f.mkind == "party" and L["Desconectado"] or L["Desc."]) or ""
	f.status:SetText(st)
	f.status:SetShown(st ~= "")
	f.pct:SetShown(st == "")
	f.val:SetShown(st == "")
	f.name:SetTextColor(unpack(st ~= "" and OFFNAME or WHITE))
	f.power:SetShown(st == "" and self:PowerOn(f))
	if f.role.tex.SetDesaturated then f.role.tex:SetDesaturated(st ~= "") end
	local changed = f.state ~= st
	f.state = st
	return changed
end

local function PaintClass(f, class, gray)
	local c = class and RAID_CLASS_COLORS[class]
	local r, g, b = 0.4, 0.4, 0.42
	if not gray then
		if c then r, g, b = c.r, c.g, c.b else r, g, b = C.led[1], C.led[2], C.led[3] end
	end
	f.hp:SetStatusBarColor(r, g, b)
	if f.portRing then
		-- CÁPSULA en banda: aro neutro (el color ya lo da la barra)
		if gray then r, g, b = 0.29, 0.30, 0.36
		elseif f.mstyle == "CAPSULE" and f.mkind ~= "party" then r, g, b = 0.20, 0.215, 0.285 end
		f.portRing:SetVertexColor(r, g, b, 1)
	end
	if f.portFace then f.portFace:SetDesaturated(gray and true or false) end
end

-- % en rojo con poca vida. Valor secreto: lo decide el juego con una curva
local lowCurve
local function LowColor(fs, unit)
	local ok, low = pcall(function()
		local m = UnitHealthMax(unit)
		return m > 0 and UnitHealth(unit) / m < LOW_HP
	end)
	if ok then return fs:SetTextColor(unpack(low and LOW or WHITE)) end
	if lowCurve == nil then
		local okC, cv = pcall(function()
			local c = C_CurveUtil.CreateColorCurve()
			if c.SetType and Enum.LuaCurveType then c:SetType(Enum.LuaCurveType.Step) end
			c:AddPoint(0, CreateColor(LOW[1], LOW[2], LOW[3], 1))
			c:AddPoint(LOW_HP, CreateColor(1, 1, 1, 1))
			return c
		end)
		lowCurve = okC and cv or false
	end
	local done = lowCurve and pcall(function()
		fs:SetTextColor(UnitHealthPercent(unit, true, lowCurve):GetRGB())
	end)
	if not done then fs:SetTextColor(1, 1, 1, 1) end
end

function MS:Health(f, u)
	if not UnitExists(u) then return end
	f.hp:SetMinMaxValues(0, UnitHealthMax(u))
	HUI:SetBar(f.hp, UnitHealth(u), u)
	HUI:UpdateFlowLow(f.hp, u)
	HUI:UpdatePrediction(f.hp, u)
	local dead = HUI:SafeBool(UnitIsDeadOrGhost, u)
	local offline = not HUI:SafeBool(UnitIsConnected, u)
	local changed = self:SetState(f, dead, offline)
	PaintClass(f, HUI:UnitClassToken(u), dead or offline)
	if f.state == "" then
		HUI.AlegreGroup.SetPct(f.pct, u)
		LowColor(f.pct, u)
		if not pcall(function() f.val:SetText(AbbreviateNumbers(UnitHealth(u))) end) then f.val:SetText("") end
	end
	if changed then self:Fit(f) end
end

-- El azul y el rojo del juego son muy puros: se aclaran un poco
local POWER = { ZEN = { MANA = { 0.17, 0.31, 1 }, RAGE = { 0.88, 0.13, 0.13 } },
	POP = { MANA = { 0.43, 0.48, 1 }, RAGE = { 0.95, 0.38, 0.36 } } }
local function PowerColor(f, token) return POWER[POP[f.mstyle] and "POP" or "ZEN"][token] end
function MS:Power(f, u)
	if not f.power:IsShown() then return end
	HUI:UpdatePowerBar(f.power, u)
	pcall(function()
		local c = PowerColor(f, (select(2, UnitPowerType(u))))
		if c then f.power:SetStatusBarColor(c[1], c[2], c[3]) end
	end)
end

function MS:Target(f, u)
	local ok, v = pcall(UnitIsUnit, u, "target")
	local on = f.mark.on
	if ok and IsSecret(v) then
		if on.SetAlphaFromBoolean then pcall(on.SetAlphaFromBoolean, on, v, 1, 0) end
		return
	end
	on:SetAlpha(ok and v and 1 or 0)
end

-- Todo el miembro
function MS:Update(f, u)
	if not (u and UnitExists(u)) then return end
	f.name:SetText(UnitName(u))
	local okL, txt, same = pcall(function()
		local l = UnitLevel(u)
		return (l and l > 0) and tostring(l) or "??", l == UnitLevel("player")
	end)
	self:SetLevel(f, okL and txt or "", okL and same)
	local ok, role = pcall(UnitGroupRolesAssigned, u)
	self:SetRole(f, ok and role or nil)
	f.leader:SetShown(HUI:SafeBool(UnitIsGroupLeader, u))
	if f.portFace then
		SetPortraitTexture(f.portFace, u)
		f.portFace:SetTexCoord(0, 1, 0, 1)
	end
	self:Health(f, u)
	self:Power(f, u)
	self:Target(f, u)
	self:Fit(f)
end

---------------------------------------------------------------------------
-- Miembros de muestra (pruebas y diseñador)
---------------------------------------------------------------------------
local T, H, D = "TANK", "HEALER", "DAMAGER"
MS.SAMPLE = {
	{ "Masakari", "WARRIOR", T, 0.92, leader = true, val = 2100 }, { "Johnny", "PALADIN", H, 0.64, val = 1300 },
	{ "Drywall", "HUNTER", D, 0.78, val = 1500, lower = 1, target = true }, { "Elunara", "MAGE", D, 0.30, val = 412, disp = true },
	{ "Thrax", "WARLOCK", D, 0, lower = 3, dead = true },
	{ "Bragor", "WARRIOR", T, 0.55 }, { "Nahiru", "SHAMAN", H, 0.97 }, { "Solenne", "ROGUE", D, 0.45 },
	{ "Yaruk", "DRUID", D, 0.70, lower = 2 }, { "Mirelle", "PRIEST", D, 0.88 },
	{ "Ferrun", "DRUID", T, 0.83 }, { "Ysolde", "PRIEST", H, 1 }, { "Dorn", "ROGUE", D, 0.60, far = true },
	{ "Alaric", "PALADIN", D, 0.74 }, { "Zinnia", "MAGE", D, 0, offline = true },
	{ "Korvash", "PALADIN", T, 0.67 }, { "Amberlynn", "DRUID", H, 0.91 }, { "Vexia", "WARLOCK", D, 0.52 },
	{ "Tharok", "HUNTER", D, 0.28 }, { "Lyrienne", "PRIEST", H, 0.79 },
}
function MS:Fake(f, i)
	local d = self.SAMPLE[(i - 1) % #self.SAMPLE + 1]
	local gray = d.dead or d.offline
	f.name:SetText(d[1])
	local lv = UnitLevel("player") or 25
	self:SetLevel(f, tostring(math.max(1, lv - (d.lower or 0))), not d.lower)
	self:SetRole(f, d[3])
	f.leader:SetShown(d.leader or false)
	f.hp:SetMinMaxValues(0, 1)
	f.hp:SetValue(d[4])
	self:SetState(f, d.dead, d.offline)
	PaintClass(f, d[2], gray)
	f.pct:SetFormattedText("%.0f%%", d[4] * 100)
	f.pct:SetTextColor(unpack(d[4] < LOW_HP and LOW or WHITE))
	local v = d.val or math.floor(d[4] * 2400)
	f.val:SetText(v >= 1000 and string.format("%.1fK", v / 1000) or tostring(v))
	local token = d[2] == "WARRIOR" and "RAGE" or "MANA"
	local pc = PowerColor(f, token)
	f.power:SetStatusBarColor(pc[1], pc[2], pc[3])
	f.power:SetMinMaxValues(0, 1)
	f.power:SetValue(token == "RAGE" and 0.3 or 0.25 + ((i * 53) % 70) / 100)
	if f.portFace and not HUI:CustomClassIcon(f.portFace, d[2], nil, true) then
		f.portFace:SetTexture("Interface\\Icons\\ClassIcon_" .. d[2])
		f.portFace:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	end
	f.fake = d
	f.mark.on:SetAlpha(d.target and 1 or 0)
	f.dispFake:SetShown(d.disp or false)
	self:Fit(f)
end

-- Icono de disipable de muestra (uno: el hueco que se reserva)
function MS:FakeDispel(f)
	local size = DISPEL_SIZE[f.mkind]
	local b = CreateFrame("Frame", nil, f)
	b:SetFrameLevel(f:GetFrameLevel() + 9)
	b:SetSize(size, size)
	local ic = b:CreateTexture(nil, "ARTWORK")
	ic:SetPoint("TOPLEFT", 1, -1)
	ic:SetPoint("BOTTOMRIGHT", -1, 1)
	ic:SetTexture([[Interface\Icons\Spell_Frost_FrostNova]])
	ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	HUI:CreateBorder(b, BLUE)
	f.dispel = b
	self:PlaceDispel(f)
end

---------------------------------------------------------------------------
-- Cabecera de un grupo: «Grupo 1» y, en PANEL, el panel de detrás. Marco sin
-- proteger anclado a la cabecera segura: cambia de alto también en combate
---------------------------------------------------------------------------
local HeadMixin = {}
-- rows = miembros · label = texto (nil: solo el panel)
function HeadMixin:Set(rows, label)
	local kind, style = self.kind, self.style
	self:SetShown(rows > 0)
	if rows <= 0 then return end
	local W, HH, gap = MS:Dim(kind, "w", style), MS:Dim(kind, "h", style), MS:Dim(kind, "gap", style)
	local p = self.panel and Pad(kind) or { x = 0, top = 0, bottom = 0 }
	self:ClearAllPoints()
	self:SetPoint("TOPLEFT", self.anchor, "TOPLEFT", -p.x, p.top)
	self:SetSize(W + 2 * p.x, rows * (HH + gap) - gap + p.top + p.bottom)
	local GD = HUI.GroupDesign
	local on = label and (not GD or (GD:Get(kind, "group")))
	self.label:SetShown(on and true or false)
	if on then
		self.text:SetText(label)
		if self.tag then self.label:SetWidth(math.ceil(self.text:GetStringWidth()) + 12)
		else self.label:SetWidth(math.ceil(self.text:GetStringWidth()) + 2) end
	end
end
function MS:Head(parent, anchor, kind, style)
	local h = CreateFrame("Frame", nil, parent)
	for k, v in pairs(HeadMixin) do h[k] = v end
	h.kind, h.style, h.anchor = kind, style, anchor
	h:SetFrameLevel(math.max(0, anchor:GetFrameLevel()))
	if style == "PANEL" then
		local sm = Small(h, 0.55)
		h.panel = sm:CreateTexture(nil, "BACKGROUND", nil, -6)
		h.panel:SetAllPoints()
		HUI:Slice(h.panel, "round_fill.tga", 16)
		h.panel:SetVertexColor(INK[1], INK[2], INK[3], 0.93)
		h.edge = sm:CreateTexture(nil, "BORDER", nil, -6)
		h.edge:SetAllPoints()
		HUI:Slice(h.edge, "round_edge.tga", 16)
		h.edge:SetVertexColor(unpack(RIM))
	end
	local lb = CreateFrame("Frame", nil, h)
	lb:SetFrameLevel(h:GetFrameLevel() + 10)
	h.label = lb
	h.text = HUI:CreateText(lb, 7, POP[style] and WHITE or SOFT, true)
	if POP[style] then
		h.tag = Small(lb, 0.55):CreateTexture(nil, "BACKGROUND")
		h.tag:SetAllPoints()
		HUI:Slice(h.tag, "round_s_fill.tga", 7)
		h.tag:SetVertexColor(unpack(PURPLE))
		lb:SetHeight(12)
		h.text:SetPoint("CENTER", 0, 0)
		if style == "PANEL" then lb:SetPoint("LEFT", h, "TOPLEFT", 6, 0) else lb:SetPoint("BOTTOMLEFT", h, "TOPLEFT", 0, 3) end
	else
		lb:SetHeight(9)
		h.text:SetPoint("LEFT", 0, 0)
		lb:SetPoint("BOTTOMLEFT", h, "TOPLEFT", 0, 1)
	end
	return h
end
function MS:GroupName(style, n)
	return string.format(POP[style] and L["Grupo %d"] or L["GRUPO %d"], n)
end

---------------------------------------------------------------------------
-- Aplicar medidas y diseño a un marco (GD:Apply, de Party.lua, hace las piezas)
---------------------------------------------------------------------------
function MS:Apply(f, preview)
	self:Layout(f)
	HUI.GroupDesign:Apply(f, f.mkind, preview)
end

-- Vista previa del diseñador: `count` miembros en columnas de cinco; el primero
-- es el que se toca. Se repinta con PaintPreview
function MS:CreatePreview(parent, kind, count)
	local style = self:Style(kind)
	self:Seed(kind)
	local f = CreateFrame("Frame", nil, parent)
	f.isPreview, f.designKind, f.ghosts, f.heads = true, kind, {}, {}
	f:SetSize(self:Dim(kind, "w"), self:Dim(kind, "h"))
	self:Skin(f, kind, style)
	self:FakeDispel(f)
	f.mdGhost = CreateFrame("Frame", nil, f)
	f.mdGhost:SetAllPoints()
	f.mdGhost:SetFrameLevel(f:GetFrameLevel())
	for i = 2, count do
		local g = CreateFrame("Frame", nil, f.mdGhost)
		g.isPreview, g.designKind = true, kind
		g:SetSize(f:GetWidth(), f:GetHeight())
		self:Skin(g, kind, style)
		if self.SAMPLE[i].disp then self:FakeDispel(g) end
		f.ghosts[#f.ghosts + 1] = g
	end
	if kind ~= "party" or style == "PANEL" then
		for c = 1, math.ceil(count / 5) do
			local first = c == 1 and f or f.ghosts[(c - 1) * 5]
			f.heads[c] = self:Head(c == 1 and f or f.mdGhost, first, kind, style)
			f.heads[c]:SetFrameLevel(math.max(0, f:GetFrameLevel() - 1))
		end
	end
	f.group = f.heads[1] and f.heads[1].label
	return f
end
function MS:PaintPreview(f, font)
	local kind, style = f.mkind, f.mstyle
	local W, HH = self:Dim(kind, "w", style), self:Dim(kind, "h", style)
	local gap, cgap = self:Dim(kind, "gap", style), self:Dim(kind, "cgap", style)
	local all = { f }
	for i, g in ipairs(f.ghosts) do all[i + 1] = g end
	for i, m in ipairs(all) do
		m:SetSize(W, HH)
		self:Apply(m, true)
		if i > 1 then
			local col, row = math.floor((i - 1) / 5), (i - 1) % 5
			m:ClearAllPoints()
			m:SetPoint("TOPLEFT", f, "TOPLEFT", col * (W + cgap), -row * (HH + gap))
			m:SetAlpha(self.SAMPLE[i].far and 0.45 or 1)
		end
	end
	HUI:ApplyFontScale(f, font or 1)
	for i, m in ipairs(all) do self:Fake(m, i) end
	-- al elegir la pieza OBJETIVO, el primero se ve como objetivo
	if HUI.GroupDesign.sel == "mark" then f.mark.on:SetAlpha(1) end
	for c, h in ipairs(f.heads) do
		h:Set(5, kind == "party" and L["Grupo"] or self:GroupName(style, c))
	end
end
