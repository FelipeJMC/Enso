-- Enso · Placas de nombre: las piezas (crear, colocar y pintar).
--
--   ZEN                                   POP
--   35 Kolkar Centaur        82%             Kolkar Centaur
--   ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓░░░░  ! 3/8       (35)▓▓▓▓ 82% ▓▓▓░░░  ! 3/8
--
-- Create(padre) → Layout(f, estilo, tipo, get) → Paint(f, datos).
-- `f` mide lo que la barra y nadie más la mueve: todas las piezas se anclan a
-- `f`, así mover una no arrastra a las demás. `get(pieza, opción)` da el valor
-- (de serie o del usuario). Los datos pueden ser SECRETOS: solo se entregan
-- al juego, nunca se opera con ellos.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local PC = ns.PlateCore
local M = HUI.media

local PP = {}
ns.PlateParts = PP

local IsSecret = issecretvalue or function() return false end

local TEX = (M.path or "") .. [[Textures\]]
local BAR_MASK, CIRCLE, ARROW = TEX .. "plate_bar.tga", TEX .. "port_circle.tga", TEX .. "arrow_r.tga"
local BLACK = { 0, 0, 0 }
local MEDAL, MEDAL_BG = { 0x4a / 255, 0x52 / 255, 0x66 / 255 }, { 0x1b / 255, 0x21 / 255, 0x30 / 255 }
local GUILD = { 0xd5 / 255, 0xda / 255, 0xe2 / 255 }

-- Medidas de cada estilo que no son opciones (el tamaño de cada pieza las
-- multiplica). gap = aire entre la barra y el nombre; castInside = el texto
-- del lanzamiento va dentro de su barra
local GEO = {
	MINIMAL = { name = 13.5, alone = 14, level = 11, hptext = 12, guild = 10, gap = 2.5, lead = 4,
		rank = 26, rankGap = 6, rankGapTarget = 16, inside = false, ring = 1.4, track = BLACK,
		castGap = 5, castIndent = 0, castInside = false, castText = 11.5, castEdge = 1, shield = 10, quest = 14 },
	ALEGRE = { name = 12, alone = 13, level = 12, hptext = 11, guild = 10, gap = 3.5, lead = 16,
		rank = 27, rankGap = 14, rankGapTarget = 14, inside = true, ring = 1.8, track = { 0x15 / 255, 0x1a / 255, 0x26 / 255 },
		castGap = 7, castIndent = 14, castInside = true, castText = 10, castEdge = 2, shield = 9, quest = 13 },
}
local CIRCLE_SIZE, CIRCLE_X = 30, -3 -- centro del círculo respecto al borde izquierdo de la barra
local MARK = 20
local RANK_SCALE = { boss = 1.3, elite = 1, rareelite = 1, rare = 22 / 26 }

---------------------------------------------------------------------------
-- Ayudas
---------------------------------------------------------------------------
local FLAGS = { NONE = "", THIN = "OUTLINE", THICK = "THICKOUTLINE" }
local function Font(fs, get, part, size)
	fs:SetFont(HUI:FontByKey(get(part, "font")).bold, size, FLAGS[get(part, "outline")] or "")
end

local function Tint(t, c, a) t:SetVertexColor(c[1], c[2], c[3], a or 1) end

local function Mask(owner, tex, on)
	if on and not tex.huiMask then
		local m = owner:CreateMaskTexture()
		m:SetTexture(BAR_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		m:SetAllPoints(tex.huiMaskTo or tex)
		tex.huiMask = m
	end
	if tex.huiMask and (tex.huiMasked or false) ~= on then
		tex.huiMasked = on
		if on then tex:AddMaskTexture(tex.huiMask) else tex:RemoveMaskTexture(tex.huiMask) end
	end
end

-- Marco de color alrededor de `p`: recto = cuatro lados (el interior queda
-- transparente); redondeado = una pieza llena por detrás de la barra
local function NewRing(p, sub)
	local r = { p = p }
	r.fill = p:CreateTexture(nil, "BACKGROUND", nil, sub)
	r.fill:SetTexture(M.white)
	r.sides = {}
	for i = 1, 4 do
		r.sides[i] = p:CreateTexture(nil, "BACKGROUND", nil, sub)
		r.sides[i]:SetTexture(M.white)
	end
	return r
end
-- De `from` a `to` unidades hacia fuera
local function SetRing(r, round, from, to, col)
	local on = col and to > from
	r.fill:SetShown(on and round or false)
	for i = 1, 4 do r.sides[i]:SetShown(on and not round or false) end
	if not on then return end
	local p = r.p
	if round then
		r.fill:ClearAllPoints()
		r.fill:SetPoint("TOPLEFT", p, "TOPLEFT", -to, to)
		r.fill:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", to, -to)
		Mask(p, r.fill, true)
		return Tint(r.fill, col)
	end
	local t, b, l, rt = r.sides[1], r.sides[2], r.sides[3], r.sides[4]
	for i = 1, 4 do r.sides[i]:ClearAllPoints() Tint(r.sides[i], col) end
	t:SetPoint("TOPLEFT", p, "TOPLEFT", -to, to)
	t:SetPoint("BOTTOMRIGHT", p, "TOPRIGHT", to, from)
	b:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", -to, -to)
	b:SetPoint("TOPRIGHT", p, "BOTTOMRIGHT", to, -from)
	l:SetPoint("TOPLEFT", p, "TOPLEFT", -to, from)
	l:SetPoint("BOTTOMRIGHT", p, "BOTTOMLEFT", -from, -from)
	rt:SetPoint("TOPRIGHT", p, "TOPRIGHT", to, from)
	rt:SetPoint("BOTTOMLEFT", p, "BOTTOMRIGHT", from, -from)
end

local function Text(p, layer)
	local fs = p:CreateFontString(nil, layer or "OVERLAY")
	-- (sin letra, SetText da error: una de paso hasta colocar)
	fs:SetFont(HUI:FontByKey("BARLOW").bold, 12, "OUTLINE")
	fs:SetWordWrap(false)
	return fs
end

-- Flecha del objetivo: triángulo con filo negro
local function NewArrow(f, right)
	local a = CreateFrame("Frame", nil, f)
	a:SetSize(7, 13)
	local edge = a:CreateTexture(nil, "ARTWORK", nil, 1)
	edge:SetTexture(ARROW)
	edge:SetPoint("TOPLEFT", -1.5, 1.5)
	edge:SetPoint("BOTTOMRIGHT", 1.5, -1.5)
	Tint(edge, BLACK)
	a.fill = a:CreateTexture(nil, "ARTWORK", nil, 2)
	a.fill:SetTexture(ARROW)
	a.fill:SetAllPoints()
	-- la de la derecha apunta a la izquierda (hacia la placa)
	if right then
		edge:SetTexCoord(1, 0, 0, 1)
		a.fill:SetTexCoord(1, 0, 0, 1)
	end
	a:Hide()
	return a
end

---------------------------------------------------------------------------
-- Aviso de corte: una capa de color sobre el relleno de una barra. Si se puede
-- cortar y si es urgente pueden ser SECRETOS los dos: el marco se ve según lo
-- primero y el color de la textura sale de lo segundo, sin mirar ninguno
---------------------------------------------------------------------------
local CLEAR = { 0, 0, 0 }
local function NewWarn(bar)
	local w = CreateFrame("Frame", nil, bar)
	w:SetAllPoints(bar)
	w:SetFrameLevel(bar:GetFrameLevel() + 1)
	w.tex = w:CreateTexture(nil, "ARTWORK")
	w.tex:SetTexture(M.white)
	w.tex:SetAllPoints(bar:GetStatusBarTexture())
	w.tex.huiMaskTo = bar
	w:Hide()
	return w
end
-- can = color si se puede cortar (nil = solo avisa de lo urgente)
local function ShowWarn(w, locked, urgent, can, hot)
	local a = CreateColor(hot[1], hot[2], hot[3], 1)
	local b = can or CLEAR
	local ok = pcall(function()
		w:SetAlphaFromBoolean(locked, 0, 1)
		w.tex:SetVertexColorFromBoolean(urgent, a, CreateColor(b[1], b[2], b[3], can and 1 or 0))
	end)
	w:SetShown(ok)
end

---------------------------------------------------------------------------
-- Lanzamiento: barra propia con los métodos de la barra común (CastBar.lua),
-- que es quien lee el lanzamiento y sabe tratar los datos secretos
---------------------------------------------------------------------------
local STRIPES = TEX .. "stripes.tga"
local function NewCast(p)
	local cb = CreateFrame("Frame", nil, p)
	cb:SetAllPoints(p)
	cb.edge = NewRing(cb, -6)
	cb.barBG = cb:CreateTexture(nil, "BACKGROUND", nil, -5)
	cb.barBG:SetTexture(M.white)
	cb.barBG:SetAllPoints()
	cb.bar = CreateFrame("StatusBar", nil, cb)
	cb.bar:SetAllPoints(cb)
	cb.bar:SetStatusBarTexture(M.white)
	local fill = cb.bar:GetStatusBarTexture()
	fill.huiMaskTo = cb.bar
	-- Rayas sobre lo ya lanzado (no se puede cortar)
	cb.stripes = cb.bar:CreateTexture(nil, "ARTWORK", nil, 2)
	cb.stripes:SetTexture(STRIPES, "REPEAT", "REPEAT")
	cb.stripes:SetHorizTile(true)
	cb.stripes:SetVertTile(true)
	cb.stripes:SetAllPoints(fill)
	cb.stripes.huiMaskTo = cb.bar
	cb.stripes:SetAlpha(0)
	cb.flash = cb.bar:CreateTexture(nil, "OVERLAY")
	cb.flash:SetTexture(M.white)
	cb.flash:SetAllPoints()
	cb.flash:Hide()

	cb.warn = NewWarn(cb.bar)
	local over = CreateFrame("Frame", nil, cb)
	over:SetAllPoints()
	over:SetFrameLevel(cb.bar:GetFrameLevel() + 2)
	cb.text, cb.time = Text(over), Text(over)
	cb.text:SetJustifyH("LEFT")
	cb.time:SetJustifyH("RIGHT")
	cb.shield = HUI:CreateIcon(over, "shield", 10, GUILD, "OVERLAY")
	cb.shield:SetAlpha(0)

	local ih = CreateFrame("Frame", nil, cb)
	ih:SetPoint("RIGHT", cb, "LEFT", -3, 0)
	local ib = ih:CreateTexture(nil, "BACKGROUND")
	ib:SetTexture(M.white)
	ib:SetAllPoints()
	Tint(ib, BLACK)
	cb.icon = ih:CreateTexture(nil, "ARTWORK")
	cb.icon:SetPoint("TOPLEFT", 1, -1)
	cb.icon:SetPoint("BOTTOMRIGHT", -1, 1)
	cb.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	cb.iconHolder = ih

	Mixin(cb, HUI.CastBarMixin)
	cb:SetScript("OnUpdate", cb.OnUpdate)
	cb:Hide()
	return cb
end

local function StyleCast(f)
	local cb, get, geo, round = f.cast, f.get, f.geo, f.round
	local h = get("cast", "h")
	SetRing(cb.edge, round, 0, geo.castEdge, BLACK)
	Mask(cb, cb.barBG, round)
	Mask(cb, cb.flash, round)
	local fill = cb.bar:GetStatusBarTexture()
	fill:SetTexture(HUI:BarTexFile(get("health", "texture")) or M.white)
	Mask(cb.bar, fill, round)
	Mask(cb.bar, cb.stripes, round)
	cb.warn.tex:SetTexture(HUI:BarTexFile(get("health", "texture")) or M.white)
	Mask(cb.warn, cb.warn.tex, round)
	local can, cant = get("cast", "color"), get("cast", "lockedColor")
	cb.canColor = CreateColor(can[1], can[2], can[3], 1)
	cb.cantColor = CreateColor(cant[1], cant[2], cant[3], 1)
	cb.trackColor = { geo.track[1], geo.track[2], geo.track[3], get("health", "back") }
	-- la raya, un tono más oscura que el relleno
	cb.stripes:SetVertexColor(cant[1] * 0.78, cant[2] * 0.79, cant[3] * 0.80, 1)

	Font(cb.text, get, "cast", geo.castText)
	Font(cb.time, get, "cast", geo.castText)
	-- ancho fijo: si no, el texto baila con cada décima
	local time = get("cast", "time")
	cb.time:SetWidth(time and geo.castText * 2 or 0.1)
	cb.time:SetShown(time)
	cb.text:SetShown(get("cast", "name"))
	cb.time:ClearAllPoints()
	cb.text:ClearAllPoints()
	-- A quién va: junto al tiempo; el nombre del hechizo se corta antes
	local p, s = f.P.casttarget, get("casttarget", "size")
	local x, y = get("casttarget", "x"), get("casttarget", "y")
	p:SetScale(s)
	p:ClearAllPoints()
	f.ctgt:ClearAllPoints()
	Font(f.ctgt, get, "cast", geo.castText)
	if geo.castInside then
		cb.time:SetPoint("RIGHT", cb, "RIGHT", -5, 0)
		cb.text:SetPoint("LEFT", cb, "LEFT", 5, 0)
		p:SetPoint("RIGHT", cb.time, "LEFT", (-2 + x) / s, y / s)
		f.ctgt:SetPoint("RIGHT", p, "RIGHT", 0, 0)
		cb.text:SetPoint("RIGHT", f.ctgt, "LEFT", -3 - x, -y)
	else
		cb.time:SetPoint("TOPRIGHT", cb, "BOTTOMRIGHT", 0, -2.5)
		cb.text:SetPoint("TOPLEFT", cb, "BOTTOMLEFT", 0, -2.5)
		p:SetPoint("TOPRIGHT", cb.time, "TOPLEFT", (-2 + x) / s, y / s)
		f.ctgt:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, 0)
		cb.text:SetPoint("TOPRIGHT", f.ctgt, "TOPLEFT", -3 - x, -y)
	end
	-- Icono y escudo, a la izquierda de la barra (así el nombre no salta)
	local icon = get("cast", "icon")
	local side = math.max(h, 14)
	cb.iconHolder:SetSize(side, side)
	cb.iconHolder:SetShown(icon)
	cb.shield:SetSize(geo.shield, geo.shield)
	cb.shield:ClearAllPoints()
	cb.shield:SetPoint("RIGHT", cb, "LEFT", icon and -(side + 6) or -4, 0)
end

---------------------------------------------------------------------------
-- Auras: contenedor del juego (se ve y cuenta el tiempo también en combate) o,
-- si el cliente no lo tiene, nuestra fila mientras se puedan leer. La fila de
-- Blizzard no se vuelve a mostrar nunca: era el recuadro gris.
-- Los botones del contenedor quedan en el 4.º nivel por debajo de la placa a
-- propósito: otros addons recorren sus hijos hasta el 3.º y ahí no se les deja.
---------------------------------------------------------------------------
local function HasFilter(name)
	local AF = AuraUtil and AuraUtil.AuraFilters
	if type(AF) ~= "table" then return false end
	for _, v in pairs(AF) do if v == name then return true end end
	return false
end

-- Control de masas por hechizo, para la fila de respaldo: por id y por NOMBRE
-- (en el idioma del cliente), que vale para los rangos de Forever
local CC_SPELLS = { 853, 408, 1833, 5211, 20549, 19577, 30283, 46968, 179057, 119381, 9005, 12809, 20253, 89766,
	118, 6770, 1776, 2637, 20066, 3355, 19386, 51514, 115078, 99, 710, 9484, 217832,
	5782, 8122, 5484, 5246, 6358, 2094, 31661, 105421, 1513, 10326, 6789, 207167,
	15487, 1330, 18469, 47476, 34490, 18498, 24259, 204490 }
local ccId, ccName
local function IsCC(aura)
	if not ccId then
		ccId, ccName = {}, {}
		for _, id in ipairs(CC_SPELLS) do
			ccId[id] = true
			local ok, n = pcall(function() return C_Spell.GetSpellName(id) end)
			if ok and type(n) == "string" and n ~= "" then ccName[n] = true end
		end
	end
	local id, name = aura.spellId, aura.name
	return (id and not IsSecret(id) and ccId[id]) or (name and not IsSecret(name) and ccName[name]) or false
end
local function IsPurge(aura) return aura.isStealable == true or aura.dispelName == "Magic" end

local SETS = {
	debuffs = { filter = function(get) return get("debuffs", "mine") and "HARMFUL|PLAYER" or "HARMFUL" end },
	buffs = { left = true, pred = IsPurge, row = "HELPFUL", filter = function(get)
		if get("buffs", "purge") and HasFilter("RAID_PLAYER_DISPELLABLE") then return "HELPFUL|RAID_PLAYER_DISPELLABLE" end
		return "HELPFUL|INCLUDE_NAME_PLATE_ONLY"
	end },
	cc = { left = true, one = true, pred = IsCC, row = "HARMFUL", need = "CROWD_CONTROL",
		filter = function() return "HARMFUL|CROWD_CONTROL" end },
}
PP.SET_KEYS = { "debuffs", "buffs", "cc" }

local function AurasSecret()
	if not (C_Secrets and C_Secrets.ShouldAurasBeSecret) then return false end
	local ok, v = pcall(C_Secrets.ShouldAurasBeSecret)
	return ok and (IsSecret(v) or v == true)
end

local function PaintButton(b, col)
	for _, line in ipairs(b.huiBorder or {}) do line:SetVertexColor(col[1], col[2], col[3], 1) end
end

-- set: { managed, base = tamaño con que se creó, max, color }
local function NewSet(holder, key, get, size, max)
	local def = SETS[key]
	local set = { base = size, max = max, color = BLACK, buttons = {} }
	local corner = def.left and "BOTTOMRIGHT" or "BOTTOMLEFT"
	local c
	if not def.need or HasFilter(def.need) then
		c = HUI:CreateAuraContainer(holder, { filter = def.filter(get), size = size, max = max, perLine = max, gap = 3,
			growLeft = def.left, onButton = function(b)
				set.buttons[#set.buttons + 1] = b
				PaintButton(b, set.color)
				if b.huiTime then b.huiTime:SetFont(HUI:FontByKey(get("name", "font")).bold, math.max(8, size * 0.56), "OUTLINE") end
			end })
	end
	set.managed = c and true or false
	c = c or HUI:CreateAuraRow(holder, { size = size, max = max, gap = 3, filter = def.row or def.filter(get), growLeft = def.left,
		pred = def.pred and function(a)
			if key == "buffs" and not get("buffs", "purge") then return true end
			return def.pred(a)
		end })
	c:SetPoint(corner, holder, corner, 0, 0)
	set.c = c
	function set:Update(unit)
		if not self.managed then
			if AurasSecret() then c:Clear() else c:Update(unit) end
			return
		end
		-- La placa se reutiliza (nameplate3 = otro bicho): apagar, cambiar de
		-- unidad y encender para que lea las auras de la nueva
		pcall(c.SetEnabled, c, false)
		pcall(c.SetUnit, c, unit)
		pcall(c.SetEnabled, c, true)
		c:Show()
	end
	function set:Clear()
		if self.managed then pcall(c.SetEnabled, c, false) else c:Clear() end
	end
	function set:Restyle(g)
		if self.managed then HUI:SetAuraFilter(c, def.filter(g))
		elseif not def.row then c.filter = def.filter(g) end
		self.color = key == "cc" and g("cc", "borderColor") or BLACK
		c.tint = self.color
		for _, b in ipairs(self.buttons) do pcall(PaintButton, b, self.color) end
	end
	return set
end

-- Vista previa: iconos dibujados, con los mismos métodos
local ICONS = [[Interface\Icons\]]
local SAMPLE = {
	debuffs = { { "Spell_Shadow_CurseOfSargeras", "12" }, { "Spell_Fire_Immolation", "9" }, { "Spell_Shadow_AbominationExplosion", "4" },
		{ "Ability_Gouge", "7" }, { "Spell_Nature_FaerieFire", "31" }, { "Spell_Frost_FrostArmor02", "5" } },
	buffs = { { "Spell_Nature_Rejuvenation", "8" }, { "Spell_Holy_PowerWordShield", "22" } },
	cc = { { "Spell_Nature_Polymorph", "6" } },
}
local function NewSampleSet(holder, key, get, size, max)
	local left = SETS[key].left
	local corner = left and "BOTTOMRIGHT" or "BOTTOMLEFT"
	local set = { base = size, max = max, edges = {} }
	local c = CreateFrame("Frame", nil, holder)
	c:SetAllPoints(holder)
	c:Hide()
	set.c = c
	for i = 1, math.min(max, #SAMPLE[key]) do
		local x = (i - 1) * (size + 3) * (left and -1 or 1)
		local edge = c:CreateTexture(nil, "BACKGROUND")
		edge:SetTexture(M.white)
		edge:SetSize(size, size)
		edge:SetPoint(corner, c, corner, x, 0)
		local icon = c:CreateTexture(nil, "ARTWORK")
		icon:SetTexture(ICONS .. SAMPLE[key][i][1])
		icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		icon:SetPoint("TOPLEFT", edge, "TOPLEFT", 1, -1)
		icon:SetPoint("BOTTOMRIGHT", edge, "BOTTOMRIGHT", -1, 1)
		local t = Text(c)
		t:SetFont(HUI:FontByKey(get("name", "font")).bold, math.max(8, size * 0.56), "OUTLINE")
		t:SetPoint("CENTER", edge, "CENTER", 0, 0)
		t:SetText(SAMPLE[key][i][2])
		set.edges[i] = edge
	end
	function set:Update() c:Show() end
	function set:Clear() c:Hide() end
	function set:Restyle(g)
		local col = key == "cc" and g("cc", "borderColor") or BLACK
		for _, e in ipairs(self.edges) do Tint(e, col) end
	end
	return set
end

---------------------------------------------------------------------------
-- Crear
---------------------------------------------------------------------------
function PP.Create(parent, preview)
	local f = CreateFrame("Frame", nil, parent)
	f:SetPoint("CENTER", parent, "CENTER", 0, 0)
	f.preview, f.P, f.on = preview, {}, {}
	local function Part(key, level)
		local p = CreateFrame("Frame", nil, f)
		p:SetFrameLevel(f:GetFrameLevel() + level)
		p:SetSize(1, 1)
		f.P[key] = p
		return p
	end

	-- Vida: borde exterior · color · borde · fondo · barra
	local h = Part("health", 1)
	f.outer, f.ring, f.edge = NewRing(h, -8), NewRing(h, -7), NewRing(h, -6)
	f.track = h:CreateTexture(nil, "BACKGROUND", nil, -5)
	f.track:SetTexture(M.white)
	f.track:SetAllPoints()
	f.hp = CreateFrame("StatusBar", nil, h)
	f.hp:SetAllPoints(h)
	f.hp:SetStatusBarTexture(M.white)
	f.hp:SetMinMaxValues(0, 1)
	f.hp:SetValue(1)
	f.hp:GetStatusBarTexture().huiMaskTo = f.hp
	HUI:AttachPrediction(f.hp)
	f.warn = NewWarn(f.hp)
	-- (por encima del aviso de corte)
	local top = CreateFrame("Frame", nil, f.hp)
	top:SetAllPoints()
	top:SetFrameLevel(f.hp:GetFrameLevel() + 2)
	f.exec = top:CreateTexture(nil, "OVERLAY")
	f.exec:SetTexture(M.white)
	f.exec:SetWidth(1.5)
	f.exec:Hide()

	-- Nivel, en su círculo (POP) o en la línea del nombre
	local lv = Part("level", 8)
	f.circle = CreateFrame("Frame", nil, lv)
	f.circle:SetAllPoints(lv)
	-- un marco hijo nace un nivel por encima y taparía el número, que es de lv
	f.circle:SetFrameLevel(math.max(0, lv:GetFrameLevel() - 1))
	local function Disc(sub, out)
		local t = f.circle:CreateTexture(nil, "BACKGROUND", nil, sub)
		t:SetTexture(CIRCLE)
		t:SetPoint("TOPLEFT", -out, out)
		t:SetPoint("BOTTOMRIGHT", out, -out)
		return t
	end
	f.circleEdge, f.circleRing, f.circleBg = Disc(1, 1.6), Disc(2, 0), Disc(3, -3)
	Tint(f.circleBg, MEDAL_BG)
	f.lvl = Text(lv)

	f.name = Text(Part("name", 7))
	f.guild = Text(f.P.name)
	f.guild:SetPoint("TOP", f.name, "BOTTOM", 0, -1)
	f.guild:SetTextColor(GUILD[1], GUILD[2], GUILD[3])
	f.hptext = Text(Part("hptext", 7))

	local rk = Part("rank", 6)
	f.rankTex = rk:CreateTexture(nil, "ARTWORK")
	f.rankTex:SetAllPoints()

	Part("target", 5)
	f.arrowL, f.arrowR = NewArrow(f.P.target, false), NewArrow(f.P.target, true)

	-- Lanzamiento y auras se crean la primera vez que hacen falta
	Part("cast", 4)
	f.ctgt = Text(Part("casttarget", 9))
	f.sets = {}
	for _, key in ipairs(PP.SET_KEYS) do Part(key, 4) end

	f.mark = Part("mark", 7):CreateTexture(nil, "OVERLAY")
	f.mark:SetAllPoints()
	f.mark:SetTexture([[Interface\TargetingFrame\UI-RaidTargetingIcons]])
	f.P.mark:Hide()

	local q = Part("quest", 7)
	-- el «!» amarillo de los personajes con misión (la imagen trae aire a los lados)
	f.questIcon = q:CreateTexture(nil, "ARTWORK")
	f.questIcon:SetTexture([[Interface\GossipFrame\AvailableQuestIcon]])
	f.questIcon:SetSize(17, 17)
	f.questIcon:SetPoint("LEFT", q, "LEFT", -4, 0)
	f.quest = Text(q)
	f.quest:SetPoint("LEFT", f.questIcon, "RIGHT", -2, 0)

	local ic = Part("icons", 7)
	f.faction = ic:CreateTexture(nil, "ARTWORK")
	f.faction:SetSize(14, 14)
	f.combat = HUI:CreateIcon(ic, "swords", 11, PC.COLORS.HOSTILE, "ARTWORK")
	return f
end

---------------------------------------------------------------------------
-- Colocar (al aparecer la placa y al cambiar el diseño)
---------------------------------------------------------------------------
-- Pieza a su tamaño (por k, si se da), con el desplazamiento del usuario
local function Place(f, part, point, rel, x, y, k)
	local p, get = f.P[part], f.get
	local s = get(part, "size") * (k or 1)
	p:SetScale(s)
	p:ClearAllPoints()
	p:SetPoint(point, f, rel, (x + get(part, "x")) / s, (y + get(part, "y")) / s)
	p:SetShown(get(part, "show"))
	return p, s
end

function PP.Layout(f, look, ut, get)
	look = PC.Look(look)
	local geo = GEO[look]
	f.look, f.ut, f.get, f.geo = look, ut, get, geo
	local w, h = get("health", "w"), get("health", "h")
	local bar = get("health", "show")
	f.hasBar = bar
	f:SetSize(w, h)

	-- Vida
	local P = f.P
	local round = get("health", "round")
	f.round = round
	Place(f, "health", "CENTER", "CENTER", 0, 0):SetSize(w, h)
	Mask(P.health, f.track, round)
	Tint(f.track, geo.track, get("health", "back"))
	local fill = f.hp:GetStatusBarTexture()
	fill:SetTexture(HUI:BarTexFile(get("health", "texture")) or M.white)
	Mask(f.hp, fill, round)
	f.warn.tex:SetTexture(HUI:BarTexFile(get("health", "texture")) or M.white)
	Mask(f.warn, f.warn.tex, round)
	local exec = get("health", "exec")
	f.exec:SetShown(exec > 0)
	f.exec:ClearAllPoints()
	f.exec:SetPoint("TOPLEFT", f.hp, "TOPLEFT", w * exec / 100, 0)
	f.exec:SetPoint("BOTTOMLEFT", f.hp, "BOTTOMLEFT", w * exec / 100, 0)

	-- Nivel
	local lvOn, circle = get("level", "show"), get("level", "circle")
	local lv, ls
	if circle then
		lv, ls = Place(f, "level", "CENTER", "LEFT", CIRCLE_X, 0)
		lv:SetSize(CIRCLE_SIZE, CIRCLE_SIZE)
	elseif bar then
		lv, ls = Place(f, "level", "BOTTOMLEFT", "TOPLEFT", 0, geo.gap)
	else
		lv, ls = Place(f, "level", "RIGHT", "LEFT", 0, 0)
	end
	f.circle:SetShown(circle and lvOn)
	Font(f.lvl, get, "level", geo.level)
	f.lvl:ClearAllPoints()
	-- (el juego pinta el texto centrado algo a la izquierda y arriba: se compensa)
	if circle then f.lvl:SetPoint("CENTER", lv, "CENTER", 1.5, -0.5)
	else f.lvl:SetPoint("BOTTOMLEFT", lv, "BOTTOMLEFT", 0, 0) end

	-- Texto de vida: dentro de la barra (POP) o al final de la línea del nombre
	local hpOn = get("hptext", "show") and get("hptext", "mode") ~= "NONE"
	local ht
	if geo.inside then
		ht = Place(f, "hptext", "CENTER", "CENTER", (circle and lvOn) and 6 or 0, 0)
	else
		ht = Place(f, "hptext", "BOTTOMRIGHT", "TOPRIGHT", 0, geo.gap)
	end
	ht:SetShown(hpOn)
	Font(f.hptext, get, "hptext", geo.hptext)
	local hc = get("hptext", "color")
	f.hptext:SetTextColor(hc[1], hc[2], hc[3])
	f.hptext:ClearAllPoints()
	f.hptext:SetPoint(geo.inside and "CENTER" or "BOTTOMRIGHT", ht, geo.inside and "CENTER" or "BOTTOMRIGHT", 0, 0)

	-- Nombre: con barra, entre el nivel y el texto de vida; sin ella, solo
	local nm, ns_ = Place(f, "name", bar and "BOTTOMLEFT" or "CENTER", bar and "TOPLEFT" or "CENTER", 0, bar and geo.gap or 0)
	nm:SetSize(w / ns_, geo.name)
	Font(f.name, get, "name", bar and geo.name or geo.alone)
	f.name:ClearAllPoints()
	if bar then
		-- (el desplazamiento del nivel y del texto de vida se descuenta: mover
		-- uno de ellos no arrastra el nombre)
		if circle and lvOn then
			f.name:SetPoint("BOTTOMLEFT", nm, "BOTTOMLEFT", geo.lead / ns_, 0)
		elseif lvOn then
			f.name:SetPoint("BOTTOMLEFT", f.lvl, "BOTTOMRIGHT", (4 + get("name", "x") - get("level", "x")) / ns_,
				(get("name", "y") - get("level", "y")) / ns_)
		else
			f.name:SetPoint("BOTTOMLEFT", nm, "BOTTOMLEFT", 0, 0)
		end
		if hpOn and not geo.inside then
			f.name:SetPoint("BOTTOMRIGHT", f.hptext, "BOTTOMLEFT", (-4 + get("name", "x") - get("hptext", "x")) / ns_,
				(get("name", "y") - get("hptext", "y")) / ns_)
		else
			f.name:SetPoint("BOTTOMRIGHT", nm, "BOTTOMRIGHT", 0, 0)
		end
		f.name:SetJustifyH(get("name", "align"))
	else
		f.name:SetPoint("CENTER", nm, "CENTER", 0, 0)
		f.name:SetJustifyH("CENTER")
		if not circle then
			f.lvl:ClearAllPoints()
			f.lvl:SetPoint("RIGHT", f.name, "LEFT", -4, 0)
		end
	end
	f.guild:SetFont(HUI:FontByKey(get("name", "font")).bold, geo.guild, FLAGS[get("name", "outline")] or "")

	-- Objetivo
	Place(f, "target", "CENTER", "CENTER", 0, 0):SetSize(w, h)
	local ac = get("target", "arrowColor")
	Tint(f.arrowL.fill, ac)
	Tint(f.arrowR.fill, ac)
	f.arrowL:ClearAllPoints()
	f.arrowL:SetPoint("RIGHT", P.target, "LEFT", -6, 0)
	f.arrowR:ClearAllPoints()
	f.arrowR:SetPoint("LEFT", P.target, "RIGHT", 6, 0)

	f.bounds = { PP.Bounds(look, get) }

	-- Lanzamiento: debajo de la barra
	f.on = {}
	local indent = (circle and lvOn) and geo.castIndent or 0
	f.on.cast = bar and get("cast", "show")
	Place(f, "cast", "TOPLEFT", "BOTTOMLEFT", indent, -geo.castGap):SetSize(w - indent, get("cast", "h"))
	P.cast:SetShown(f.on.cast)
	if f.on.cast then
		if not f.cast then
			f.cast = NewCast(P.cast)
			f.cast.onCast = function(_, locked, spell, inverted) PP.Warn(f, locked, spell, inverted) end
		end
		StyleCast(f)
	end
	f.on.casttarget = f.on.cast and get("casttarget", "show")
	P.casttarget:SetShown(f.on.casttarget)

	-- Encima del nombre: debuffs a la izquierda; control y marca a la derecha;
	-- los beneficios, una fila más arriba
	f.topY = (bar and get("name", "show")) and geo.gap + geo.name * ns_ + 4 or geo.gap + 2
	f.leadX = (circle and lvOn) and geo.lead or 0
	for _, key in ipairs(PP.SET_KEYS) do
		local on = bar and get(key, "show")
		f.on[key] = on
		local set = f.sets[key]
		if on then
			local size, max = get(key, "icon"), key == "cc" and 1 or get(key, "max")
			if not set or set.max ~= max then
				if set then set:Clear() set.c:Hide() end
				set = (f.preview and NewSampleSet or NewSet)(P[key], key, get, size, max)
				f.sets[key] = set
			end
			set:Restyle(get)
			P[key]:SetSize(max * (set.base + 3) - 3, set.base)
			PP.PlaceSet(f, key)
		else
			if set then set:Clear() end
			P[key]:Hide()
		end
	end

	-- Marca, misión e iconos
	Font(f.quest, get, "quest", geo.quest)
	local qc = get("quest", "color")
	f.quest:SetTextColor(qc[1], qc[2], qc[3])
end

function PP.PlaceSet(f, key)
	local set = f.sets[key]
	local k = f.get(key, "icon") / set.base
	if key == "debuffs" then return Place(f, key, "BOTTOMLEFT", "TOPLEFT", f.leadX, f.topY, k) end
	if key == "buffs" then
		-- por encima de lo más alto de la fila de abajo
		local row = MARK
		for _, o in ipairs({ "debuffs", "cc" }) do
			if f.get(o, "show") then row = math.max(row, f.get(o, "icon") * f.get(o, "size")) end
		end
		return Place(f, key, "BOTTOMRIGHT", "TOPRIGHT", 0, f.topY + row + 4, k)
	end
	-- control: a la izquierda de la marca de banda, si la hay
	return Place(f, key, "BOTTOMRIGHT", "TOPRIGHT", f.marked and -(MARK + 3) or 0, f.topY, k)
end

-- Lo que se pulsa y se apila: ancho, alto y cuánto sube su centro
function PP.Bounds(look, get)
	local geo, w, h, s = GEO[PC.Look(look)], get("health", "w"), get("health", "h"), get("name", "size")
	if not get("health", "show") then
		if not get("name", "show") then return 1, 1, 0 end -- nada a la vista: nada que pulsar
		return w * 0.75, geo.alone * s + 4, 0
	end
	local up = get("name", "show") and (geo.gap + geo.name * s) or 0
	return w, h + up, up / 2
end

---------------------------------------------------------------------------
-- Pintar
---------------------------------------------------------------------------
-- Vida, máximo, porcentaje (0-100) y cifra ya abreviada
function PP.SetHealth(f, health, max, pct, num)
	f.hp:SetMinMaxValues(0, max)
	f.hp:SetValue(health)
	local mode, fs = f.get("hptext", "mode"), f.hptext
	local hasPct = IsSecret(pct) or pct ~= nil
	local hasNum = IsSecret(num) or num ~= nil
	local ok
	if mode == "BOTH" and hasPct and hasNum then ok = pcall(fs.SetFormattedText, fs, "%s  %.0f%%", num, pct)
	elseif mode == "NUM" and hasNum then ok = pcall(fs.SetText, fs, num)
	elseif mode ~= "NUM" and mode ~= "NONE" and hasPct then ok = pcall(fs.SetFormattedText, fs, "%.0f%%", pct) end
	if not ok then fs:SetText("") end
end

-- d.bar = color; d.ask = { booleano SECRETO, color si sí, color si no }: ahí
-- elige el juego
function PP.PaintBar(f, d)
	local col, ask = d.bar or PC.COLORS.HOSTILE, d.ask
	f.hp:SetStatusBarColor(col[1], col[2], col[3])
	if ask then
		local a, b = ask[2], ask[3]
		pcall(function()
			f.hp:GetStatusBarTexture():SetVertexColorFromBoolean(ask[1], CreateColor(a[1], a[2], a[3], 1), CreateColor(b[1], b[2], b[3], 1))
		end)
	end
end

-- Marca de banda (1-8, puede ser secreta) o nil
-- ¿Hechizo importante? Lo dice el juego (los que matan si no se cortan)
local function Urgent(spell)
	if not (C_Spell and C_Spell.IsSpellImportant) or not (IsSecret(spell) or spell) then return false end
	local ok, yes = pcall(C_Spell.IsSpellImportant, spell)
	if not ok then return false end
	if IsSecret(yes) then return yes end
	return yes == true
end
-- Mientras lanza algo que se puede cortar: su barra de lanzamiento cambia de
-- color si es urgente y la de vida se tiñe. Sin datos = ya no lanza.
-- inverted = la barra se vacía con los colores al revés: esa no se toca
function PP.Warn(f, locked, spell, inverted)
	f.warn:Hide()
	f.cast.warn:Hide()
	if not IsSecret(locked) and locked == nil then return end
	PP.PaintWarn(f, locked, Urgent(spell), inverted)
end
function PP.PaintWarn(f, locked, urgent, inverted)
	local get = f.get
	local hot, tint = get("cast", "urgentColor"), get("cast", "tint")
	if not inverted then ShowWarn(f.cast.warn, locked, urgent, nil, hot) end
	if tint == "NONE" or (f.d and f.d.info and f.d.info.tapped) then return end
	ShowWarn(f.warn, locked, urgent, tint == "ALL" and get("cast", "color") or nil, hot)
end

function PP.PaintMark(f, index)
	local on = f.get("mark", "show")
	if on and IsSecret(index) then
		on = pcall(f.mark.SetSpriteSheetCell, f.mark, index, 4, 4, 64, 64)
	elseif on and type(index) == "number" and index > 0 then
		SetRaidTargetIconTexture(f.mark, index)
	else
		on = false
	end
	if f.hasBar then Place(f, "mark", "BOTTOMRIGHT", "TOPRIGHT", 0, f.topY)
	else Place(f, "mark", "BOTTOM", "CENTER", 0, f.geo.alone / 2 + 3) end
	f.P.mark:SetSize(MARK, MARK)
	f.P.mark:SetShown(on)
	f.marked = on
	if f.on.cc then PP.PlaceSet(f, "cc") end
end

-- «3/8» o nil. A la derecha de la barra; con la flecha del objetivo, más lejos
function PP.PaintQuest(f, d)
	local on = d.quest and f.hasBar and f.get("quest", "show") and true or false
	local far = d.isTarget and f.get("target", "show") and f.get("target", "arrows")
	Place(f, "quest", "LEFT", "RIGHT", far and 17 or 7, 0)
	f.P.quest:SetSize(44, f.geo.quest)
	f.P.quest:SetShown(on)
	f.quest:SetText(on and d.quest or "")
end

-- d.faction = "Alliance" | "Horde" | nil; d.fighting = en combate
function PP.PaintIcons(f, d)
	local on = f.hasBar and f.get("icons", "show")
	local fac = on and f.get("icons", "faction") and d.faction or nil
	local comb = on and f.get("icons", "combat") and d.fighting or false
	-- debajo del contador de misión
	Place(f, "icons", "TOPLEFT", "BOTTOMRIGHT", 7, -4)
	f.P.icons:SetSize(28, 14)
	f.P.icons:SetShown((fac or comb) and true or false)
	f.faction:SetShown(fac and true or false)
	f.faction:SetPoint("LEFT", f.P.icons, "LEFT", 0, 0)
	if fac then
		f.faction:SetTexture([[Interface\TargetingFrame\UI-PVP-]] .. fac)
		f.faction:SetTexCoord(0, 0.62, 0, 0.62)
	end
	f.combat:SetShown(comb)
	f.combat:ClearAllPoints()
	f.combat:SetPoint("LEFT", f.P.icons, "LEFT", fac and 16 or 0, 0)
end

local function PaintRank(f, d)
	local p, geo = f.P.rank, f.geo
	local on = d.rank and f.get("rank", "show") and f.hasBar
	p:SetShown(on and true or false)
	if not on then return end
	HUI:SetRankIcon(f.rankTex, d.rank, true)
	local side = geo.rank * (RANK_SCALE[d.rank] or 1)
	p:SetSize(side, side)
	local gap = (d.isTarget and f.get("target", "arrows")) and geo.rankGapTarget or geo.rankGap
	Place(f, "rank", "RIGHT", "LEFT", -gap, 0)
end

local function PaintBorder(f, d)
	local get = f.get
	local rank = f.get("rank", "show") and get("rank", "border") and PC.RankColor(d.rank or nil)
	local circle = get("level", "circle") and get("level", "show")
	local extra = d.isTarget and get("target", "show") and get("target", "borderColor") or nil
	if not extra and rank and not circle then extra = rank end
	local b, own = get("health", "border"), get("health", "borderColor")
	f.borderColor = extra or own
	local ring = extra and f.geo.ring or 0
	SetRing(f.edge, f.round, 0, b, own)
	SetRing(f.ring, f.round, b, b + ring, extra)
	SetRing(f.outer, f.round, b + ring, b + ring + 0.9, extra and own)
	if circle then
		f.ringColor = rank or d.classColor or MEDAL
		Tint(f.circleRing, f.ringColor)
		Tint(f.circleEdge, extra or BLACK)
	end
end

-- d = { name, guild, level, levelColor, nameColor, classColor, rank, bar,
--       health, healthMax, pct, num, isTarget, hasTarget, far }
function PP.Paint(f, d)
	local get = f.get
	-- Nombre
	f.name:SetText(d.name)
	local mode = get("name", "colorMode")
	local nc = (mode == "CUSTOM" and get("name", "color")) or (mode == "CLASS" and d.classColor)
		or d.nameColor or get("name", "color")
	f.name:SetTextColor(nc[1], nc[2], nc[3])
	local guild = not f.hasBar and get("name", "guild") and d.guild
	f.guild:SetShown(guild and true or false)
	f.guild:SetText(guild and ("<" .. guild .. ">") or "")
	-- Nivel
	f.lvl:SetText(d.level)
	local lc = get("level", "colorMode") == "DIFFICULTY" and d.levelColor or get("level", "color")
	f.lvl:SetTextColor(lc[1], lc[2], lc[3])
	-- Vida
	PP.PaintBar(f, d)
	if IsSecret(d.health) or d.health ~= nil then PP.SetHealth(f, d.health, d.healthMax, d.pct, d.num) end
	PP.PaintTarget(f, d)
end

-- Lo que cambia con tu objetivo y la distancia
function PP.PaintTarget(f, d)
	local get = f.get
	PaintRank(f, d)
	PaintBorder(f, d)
	PP.PaintQuest(f, d)
	local arrows = d.isTarget and get("target", "show") and get("target", "arrows") and f.hasBar or false
	f.arrowL:SetShown(arrows)
	f.arrowR:SetShown(arrows)
	local a = 1
	if not d.isTarget then
		if d.hasTarget then a = get("target", "dim") end
		if d.far then a = math.min(a, get("target", "far")) end
	end
	f:SetAlpha(a)
end

---------------------------------------------------------------------------
-- Vista previa (opciones): una placa de verdad con datos de muestra.
-- state = { target, cast, locked, urgent, caster, quest, mark, auras, rank,
-- others }; others = hay un objetivo y no es esta
---------------------------------------------------------------------------
local YELLOW = { 1, 0.82, 0 }
local WHO = {
	ENEMY_NPC = { name = L["Centauro Kolkar"], level = "35" },
	ENEMY_PLAYER = { name = "Thalena", level = "60", class = "MAGE", faction = "Horde" },
	FRIEND_PLAYER = { name = "Brunhild", level = "60", class = "PRIEST", faction = "Alliance", guild = "Enso" },
	FRIEND_NPC = { name = L["Guardia de Ventormenta"], level = "55" },
}
function PP.Sample(ut, state, get)
	local w = WHO[ut]
	local friend = ut == "FRIEND_PLAYER" or ut == "FRIEND_NPC"
	local d = { name = w.name, level = w.level, levelColor = YELLOW, guild = w.guild, faction = w.faction,
		classColor = PC.ClassColor(w.class), rank = ut == "ENEMY_NPC" and state.rank ~= "normal" and state.rank or nil,
		nameColor = ut == "FRIEND_NPC" and PC.COLORS.FRIEND or nil,
		health = 82, healthMax = 100, pct = 82, num = "4.1K", fighting = true,
		quest = state.quest and ut == "ENEMY_NPC" and "3/8" or nil,
		isTarget = state.target and true or false, hasTarget = (state.target or state.others) and true or false }
	local role = ut == "ENEMY_NPC" and get("health", "prio") ~= "NONE"
		and PC.Role({ rank = state.rank, power = state.caster and 0 or 1 })
	d.bar = PC.BarColor({ player = w.class ~= nil, class = w.class, friend = friend, reaction = 2,
		role = role and get("health", PC.ROLE_COLOR[role]) or nil }, get("health", "colorMode"), get("health", "color"))
	return d
end

local function SampleCast(f, state)
	local cb, on = f.cast, f.on.cast and (state.cast or state.locked)
	f.ctgt:SetText(on and f.on.casttarget and L["> Tú"] or "")
	if not cb then return end
	cb:SetShown(on and true or false)
	f.warn:Hide()
	cb.warn:Hide()
	if not on then return end
	PP.PaintWarn(f, state.locked and true or false, state.urgent and true or false)
	local col = state.locked and cb.cantColor or cb.canColor
	cb.bar:SetMinMaxValues(0, 1)
	cb.bar:SetValue(0.6)
	cb.bar:GetStatusBarTexture():SetVertexColor(col.r, col.g, col.b, 1)
	Tint(cb.barBG, cb.trackColor, cb.trackColor[4])
	cb.stripes:SetAlpha(state.locked and 1 or 0)
	cb.shield:SetAlpha(state.locked and 1 or 0)
	cb.icon:SetTexture(ICONS .. "Spell_Frost_FrostBolt02")
	cb.text:SetText(L["Descarga de Escarcha"])
	cb.text:SetTextColor(1, 1, 1)
	cb.time:SetText("1.4")
end

function PP.PaintSample(f, look, ut, state, get)
	PP.Layout(f, look, ut, get)
	local d = PP.Sample(ut, state, get)
	PP.Paint(f, d)
	PP.PaintIcons(f, d)
	PP.PaintMark(f, state.mark and 8 or nil)
	SampleCast(f, state)
	for key, set in pairs(f.sets) do
		if f.on[key] and state.auras then set:Update() else set:Clear() end
	end
end

-- Lo que se pulsa y se enmarca de cada pieza
function PP.Region(f, part)
	if part == "name" then return f.name end
	if part == "hptext" then return f.hptext end
	if part == "casttarget" then return f.ctgt end
	if part == "level" and not f.circle:IsShown() then return f.lvl end
	return f.P[part]
end
function PP.PartShown(f, part)
	if not f.P[part]:IsShown() then return false end
	if part == "cast" then return f.cast and f.cast:IsShown() or false end
	if part == "casttarget" then return (f.ctgt:GetText() or "") ~= "" end
	if part == "target" then return f.arrowL:IsShown() end
	local set = f.sets[part]
	if set then return set.c:IsShown() end
	return true
end
