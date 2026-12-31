-- Enso · Placas de nombre: su página en la configuración.
--
--   AJUSTES RÁPIDOS   placas de muestra, qué significa cada color y lo básico
--   DISEÑADOR         una placa de verdad: se pulsa una pieza, se mueve y se
--                     cambia todo lo suyo
--
-- Los controles de cada pieza salen de PC.SCHEMA (PlateCore.lua): una opción
-- nueva allí aparece aquí sola. Todo se guarda con PC.Set, así que solo queda
-- lo que el usuario cambió. Los controles son los de Config.lua (CF.ui).

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local PC, PB, PP = ns.PlateCore, ns.PlateBase, ns.PlateParts
local C, M = HUI.colors, HUI.media

local CF = HUI.modules.Config
local U = CF.ui

local OPT = { ut = "ENEMY_NPC", part = "health",
	state = { target = true, cast = true, locked = false, quest = true, mark = true, auras = true, rank = "elite" } }
ns.PlateOptions = OPT

local UT_NAME = { ENEMY_NPC = L["ENEMIGO"], ENEMY_PLAYER = L["JUGADOR ENEMIGO"], FRIEND_PLAYER = L["ALIADO"], FRIEND_NPC = L["PNJ ALIADO"] }
local PART_NAME = { health = L["VIDA"], name = L["NOMBRE"], level = L["NIVEL"], hptext = L["TEXTO DE VIDA"], rank = L["RANGO"],
	target = L["OBJETIVO"], cast = L["LANZAMIENTO"], casttarget = L["A QUIÉN APUNTA"], debuffs = L["DEBUFFS"], buffs = L["BENEFICIOS"],
	cc = L["CONTROL"], mark = L["MARCA"], quest = L["MISIÓN"], icons = L["ICONOS"] }
local PART_DESC = {
	health = L["La barra de vida: medidas, borde, textura y color. PRIORIDAD POR COLOR distingue lanzadores, jefes y tenientes."],
	name = L["El nombre. La hermandad solo sale cuando la placa es solo nombre."],
	level = L["El nivel, con el color de dificultad del juego. En POP va dentro de un círculo."],
	hptext = L["La vida en porcentaje, en cifra o las dos."],
	rank = L["El dragón de élite, raro y jefe, a la izquierda de la barra."],
	target = L["Cómo se distingue tu objetivo: borde, flechas y tamaño. Aquí también se atenúan las demás placas."],
	cast = L["La barra de lanzamiento: un color si se puede cortar, otro si es urgente y gris con rayas si no se puede."],
	casttarget = L["A quién va el lanzamiento, junto al tiempo."],
	debuffs = L["Los perjuicios, encima del nombre."],
	buffs = L["Los beneficios del enemigo, una fila más arriba."],
	cc = L["El control de masas, aparte, para que los debuffs no lo muevan."],
	mark = L["La marca de banda: calavera, cruz, estrella…"],
	quest = L["Lo que te falta de ese bicho para tu misión."],
	icons = L["Facción del jugador y si está en combate. Apagados de serie."],
}
local VALUE = {
	outline = { NONE = L["SIN"], THIN = L["FINO"], THICK = L["GRUESO"] },
	align = { LEFT = L["IZQUIERDA"], CENTER = L["CENTRO"] },
	colorMode = { AUTO = L["AUTO"], REACTION = L["REACCIÓN"], CLASS = L["CLASE"], CUSTOM = L["PROPIO"], DIFFICULTY = L["DIFICULTAD"] },
	mode = { PCT = "%", NUM = L["CIFRA"], BOTH = L["LOS DOS"], NONE = L["NADA"] },
	texture = CF.BAR_TEX_NAMES,
	prio = { INSTANCE = L["MAZMORRAS"], ALWAYS = L["SIEMPRE"], NONE = "NO" },
	tint = { ALL = L["TODOS"], IMPORTANT = L["URGENTES"], NONE = "NO" },
	font = {},
}
for _, it in ipairs(CF.FontItems()) do VALUE.font[it[1]] = it[2] end
function OPT.ValueName(key, v) return VALUE[key] and VALUE[key][v] end

local function DB() return HUI.db.plates end
local function Plates() return HUI.modules.Plates end

---------------------------------------------------------------------------
-- Cambiar: se guarda, se ve al momento en la muestra y, un instante después,
-- en las placas reales (un color se arrastra: no hace falta en cada paso)
---------------------------------------------------------------------------
local soon
local function ApplySoon()
	if soon then return end
	soon = true
	C_Timer.After(0.1, function()
		soon = nil
		Plates():RefreshAll()
	end)
end
local function Changed()
	ApplySoon()
	CF:RefreshPlatePage()
end

function OPT.Get(part, key) return PC.Get(DB().looks, HUI.look, OPT.ut, part, key) end
local function Put(part, key, v) PC.Set(DB().looks, HUI.look, OPT.ut, part, key, v) end
-- tag: cambios seguidos que cuentan como un solo paso al deshacer
function OPT.Set(part, key, v, tag)
	PC.Undo.Push(DB(), tag)
	Put(part, key, v)
	Changed()
end
function OPT.Undo()
	local stack = DB().stack
	if not PC.Undo.Pop(DB()) then return end
	if DB().stack ~= stack then Plates():ApplyStack() end
	Changed()
end
-- "part" = la pieza elegida · "type" = este tipo de unidad · "all" = todo el estilo
function OPT.Reset(what)
	PC.Undo.Push(DB())
	PC.Reset(DB().looks, HUI.look, what ~= "all" and OPT.ut or nil, what == "part" and OPT.part or nil)
	Changed()
end
function OPT.CopyTo(ut)
	if ut == OPT.ut then return end
	PC.Undo.Push(DB())
	PC.Copy(DB().looks, HUI.look, OPT.ut, ut)
	Changed()
	HUI:Print(string.format(L["Placas: diseño de %s copiado a %s."], UT_NAME[OPT.ut], UT_NAME[ut]))
end
function OPT.Quick(key, v)
	-- sin elegir = como lo tenga el juego: se anota, para poder deshacer
	if key == "stack" and DB().stack == nil then DB().stack = PB.Stacked() end
	PC.Undo.Push(DB(), key == "scale" and "scale" or nil)
	PC.QuickSet(DB(), HUI.look, key, v)
	if key == "stack" then Plates():ApplyStack() end
	Changed()
end

-- Selector de color del juego. «Color propio» no se vería con el modo en
-- automático: al elegirlo, el modo pasa a PROPIO
local picks = 0
function OPT.PickColor(part, key)
	local CP = ColorPickerFrame
	if not (CP and CP.SetupColorPickerAndShow) then return end
	picks = picks + 1
	local ut, tag, was = OPT.ut, "color " .. picks, OPT.Get(part, key)
	local mode = key == "color" and OPT.Get(part, "colorMode") or nil
	local function Write(col, m)
		PC.Undo.Push(DB(), tag)
		-- (el selector sigue abierto aunque se cambie de pestaña)
		PC.Set(DB().looks, HUI.look, ut, part, key, col)
		if m then PC.Set(DB().looks, HUI.look, ut, part, "colorMode", m) end
		Changed()
	end
	OPT.picking = nil -- (el selector avisa del color al abrirse)
	CP:SetupColorPickerAndShow({ r = was[1], g = was[2], b = was[3], hasOpacity = false,
		swatchFunc = function()
			local r, g, b = CP:GetColorRGB()
			-- (al abrirse avisa con el mismo color: no es un cambio)
			if math.abs(r - was[1]) + math.abs(g - was[2]) + math.abs(b - was[3]) < 0.004
				and not OPT.picking then return end
			OPT.picking = true
			Write({ r, g, b }, mode and "CUSTOM")
		end,
		cancelFunc = function()
			OPT.picking = nil
			Write(was, mode)
		end })
	CP:Raise()
end

---------------------------------------------------------------------------
-- Controles de una pieza: uno por cada opción de PC.SCHEMA
---------------------------------------------------------------------------
local RW = 278
local rows = {}
local function Control(p, part, o, y)
	local function get() return OPT.Get(part, o.key) end
	local function set(v) OPT.Set(part, o.key, v) end
	if o.kind ~= "color" then return U.Option(p, 0, y, RW, o, get, set, VALUE[o.key]) end
	U.Label(p, o.label):SetPoint("TOPLEFT", 0, y - 4)
	local b = CreateFrame("Button", nil, p)
	b:SetSize(46, 18)
	b:SetPoint("TOPLEFT", RW - 46, y)
	local t = b:CreateTexture(nil, "ARTWORK")
	t:SetTexture(M.white)
	t:SetAllPoints()
	HUI:CreateBorder(b, C.dim)
	b:SetScript("OnClick", function() HUI:Sound("click") OPT.PickColor(part, o.key) end)
	function b:Refresh()
		local c = get()
		t:SetVertexColor(c[1], c[2], c[3], 1)
	end
	return b, 28
end

-- { { option, control }, ... }; se construyen la primera vez
function OPT.Rows(part)
	if rows[part] then return rows[part] end
	local list, y = {}, 0
	local p = CreateFrame("Frame", nil, OPT.body)
	p:SetPoint("TOPLEFT", 0, 0)
	p:SetWidth(RW)
	for i, o in ipairs(PC.SCHEMA[part]) do
		local c, h = Control(p, part, o, y)
		list[i] = { option = o, control = c }
		y = y - h
	end
	p:SetHeight(-y)
	p:Hide()
	list.frame = p
	rows[part] = list
	return list
end

---------------------------------------------------------------------------
-- Vista previa del diseñador
---------------------------------------------------------------------------
local ZOOM = 1.75
local function Getter(ut)
	return function(part, key) return PC.Get(DB().looks, HUI.look, ut, part, key) end
end
local function PlaceSel(f)
	local sel, r = OPT.sel, PP.Region(f, OPT.part)
	local on = PP.PartShown(f, OPT.part)
	sel:SetShown(on)
	if not on then return end
	sel:ClearAllPoints()
	sel:SetPoint("TOPLEFT", r, "TOPLEFT", -3, 3)
	sel:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", 3, -3)
	sel.label:SetText(PART_NAME[OPT.part])
end
-- Solo la muestra (también mientras se arrastra)
function OPT.Repaint()
	local f = OPT.frame
	PP.PaintSample(f, HUI.look, OPT.ut, OPT.state, Getter(OPT.ut))
	U.Stage(OPT.box):Show(f, OPT.ut, function() return { "CENTER", ZOOM, 0, -14 } end)
	for part, z in pairs(OPT.zones) do
		local r = part == "target" and f.arrowL or PP.Region(f, part)
		z:ClearAllPoints()
		z:SetPoint("TOPLEFT", r, "TOPLEFT", 0, 0)
		z:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", 0, 0)
		z:SetShown(PP.PartShown(f, part))
	end
	PlaceSel(f)
end

-- Al elegir una pieza que la muestra no enseña, se enciende su estado
local NEEDS = { cast = "cast", casttarget = "cast", quest = "quest", mark = "mark", target = "target",
	debuffs = "auras", buffs = "auras", cc = "auras" }
function OPT.Select(part)
	OPT.part = part
	local st = OPT.state
	if NEEDS[part] then st[NEEDS[part]] = true end
	if part == "rank" and st.rank == "normal" then st.rank = "elite" end
	if OPT.scroll then OPT.scroll:SetVerticalScroll(0) end
	CF:RefreshPlatePage()
end

-- Guías del imán: el sitio de serie (0) y los bordes y el centro de la barra.
-- Devuelve las listas y dónde se dibuja cada guía respecto al centro de f
local function Guides(part, dx, dy)
	local f = OPT.frame
	local gx, gy, line = { 0 }, { 0 }, { x = {}, y = {} }
	local function Rect(o)
		local ok, l, b, w, h = pcall(o.GetRect, o)
		if not (ok and l and w) then return end
		-- (los textos miden en la escala de su marco)
		local owner = o.GetFrameLevel and o or o:GetParent()
		local k = owner:GetEffectiveScale() / f:GetEffectiveScale()
		return l * k, b * k, w * k, h * k
	end
	local l, b, w, h = Rect(PP.Region(f, part))
	local L0, B0, W0, H0 = Rect(f)
	if part == "health" or not (l and L0) then return { x = gx, y = gy }, line end
	local function Add(list, lines, off, base, size, at, len)
		for _, k in ipairs({ 0, 0.5, 1 }) do
			local v = math.floor(off + (at + len * k) - (base + size * k) + 0.5)
			list[#list + 1] = v
			lines[v] = lines[v] or len * k - len / 2
		end
	end
	Add(gx, line.x, dx, l, w, L0, W0)
	Add(gy, line.y, dy, b, h, B0, H0)
	return { x = gx, y = gy }, line
end

local function NewZone(box, part)
	local f = OPT.frame
	local drags, guides, lines, tag = 0, nil, nil, nil
	local function Range(key)
		for _, o in ipairs(PC.SCHEMA[part]) do if o.key == key then return o.min, o.max end end
	end
	local x1, x2 = Range("x")
	local y1, y2 = Range("y")
	return U.HitZone(box, f:GetFrameLevel() + 40 + OPT.order[part], PART_NAME[part], PART_DESC[part],
		function() OPT.Select(part) end, {
			get = function()
				drags = drags + 1
				tag = part .. " " .. drags
				local dx, dy = OPT.Get(part, "x"), OPT.Get(part, "y")
				guides, lines = Guides(part, dx, dy)
				return dx, dy
			end,
			set = function(x, y)
				local gx, gy
				-- con Mayús, sin imán
				if not IsShiftKeyDown() then x, y, gx, gy = PC.Snap(x, y, guides, 3) end
				PC.Undo.Push(DB(), tag)
				Put(part, "x", x)
				Put(part, "y", y)
				OPT.Repaint()
				local vx, vy = gx and lines.x[gx], gy and lines.y[gy]
				OPT.lineV:SetShown(vx and true or false)
				OPT.lineH:SetShown(vy and true or false)
				if vx then OPT.lineV:SetPoint("CENTER", f, "CENTER", vx, 0) end
				if vy then OPT.lineH:SetPoint("CENTER", f, "CENTER", 0, vy) end
			end,
			scale = function() return f:GetEffectiveScale() end,
			range = { x1, x2, y1, y2 },
			done = function()
				OPT.lineV:Hide()
				OPT.lineH:Hide()
				Changed()
			end,
		})
end

-- Flechas del teclado: solo con el ratón sobre la vista previa y fuera de
-- combate (en combate el juego no deja soltar el teclado)
local ARROW = { UP = { 0, 1 }, DOWN = { 0, -1 }, LEFT = { -1, 0 }, RIGHT = { 1, 0 } }
local function OnKey(key)
	local a = ARROW[key]
	if not a or IsControlKeyDown() or IsAltKeyDown() or not OPT.box:IsMouseOver() then return false end
	local k = IsShiftKeyDown() and 10 or 1
	local tag = "tecla " .. OPT.ut .. OPT.part
	if a[1] ~= 0 then OPT.Set(OPT.part, "x", OPT.Get(OPT.part, "x") + a[1] * k, tag)
	else OPT.Set(OPT.part, "y", OPT.Get(OPT.part, "y") + a[2] * k, tag) end
	return true
end
local function NewKeyboard(box)
	local kb = CreateFrame("Frame", nil, box)
	OPT.keyboard = kb
	kb:EnableKeyboard(false)
	kb:SetScript("OnKeyDown", function(self, key)
		if InCombatLockdown() then return end
		local ok, used = pcall(OnKey, key)
		self:SetPropagateKeyboardInput(not (ok and used))
	end)
	local function Sync(_, event)
		if InCombatLockdown() then return end
		kb:EnableKeyboard(event ~= "PLAYER_REGEN_DISABLED")
		kb:SetPropagateKeyboardInput(true)
	end
	kb:RegisterEvent("PLAYER_REGEN_DISABLED")
	kb:RegisterEvent("PLAYER_REGEN_ENABLED")
	kb:SetScript("OnEvent", Sync)
	kb:SetScript("OnShow", Sync)
	Sync()
end

---------------------------------------------------------------------------
-- Página
---------------------------------------------------------------------------
local QUICK = {
	{ "hptext", L["TEXTO DE VIDA"], { { "PCT", L["PORCENTAJE"] }, { "NUM", L["CIFRA"] }, { "BOTH", L["LOS DOS"] }, { "NONE", L["NADA"] } } },
	{ "debuffs", L["DEBUFFS"], { { "MINE", L["LOS MÍOS"] }, { "ALL", L["TODOS"] }, { "NONE", L["NINGUNO"] } } },
	{ "prio", L["PRIORIDAD POR COLOR"], { { "INSTANCE", L["MAZMORRAS"] }, { "ALWAYS", L["SIEMPRE"] }, { "NONE", "NO" } } },
	{ "tint", L["AVISO DE CORTE"], { { "ALL", L["TODOS"] }, { "IMPORTANT", L["URGENTES"] }, { "NONE", "NO" } } },
	{ "friends", L["ALIADOS"], { { "NAME", L["SOLO NOMBRE"] }, { "BAR", L["CON BARRA"] }, { "NONE", L["NADA"] } } },
}
-- Las muestras de los ajustes rápidos
local SHOW = {
	{ "ENEMY_NPC", L["ENEMIGO"], { others = true, quest = true, rank = "normal" } },
	{ "ENEMY_NPC", L["LANZADOR"], { others = true, caster = true, rank = "normal" } },
	{ "ENEMY_NPC", L["ÉLITE · TU OBJETIVO"], { target = true, cast = true, auras = true, rank = "elite" } },
	{ "ENEMY_PLAYER", L["JUGADOR ENEMIGO"], { others = true, rank = "normal" } },
	{ "FRIEND_PLAYER", L["ALIADO"], { others = true, rank = "normal" } },
}
local WIDE = 1104
-- Qué significa cada color, con los que tenga puestos el usuario
local LEGEND = { { "health", "casterColor", L["Lanzador"] }, { "health", "chiefColor", L["Jefe o teniente"] },
	{ "cast", "color", L["Se puede cortar"] }, { "cast", "urgentColor", L["Urgente de cortar"] },
	{ "cast", "lockedColor", L["No se puede cortar"] } }
local function BuildLegend(p, y)
	OPT.legend = {}
	local x = 0
	for i, g in ipairs(LEGEND) do
		local t = p:CreateTexture(nil, "ARTWORK")
		t:SetTexture(M.white)
		t:SetSize(18, 8)
		t:SetPoint("TOPLEFT", x, y - 2)
		local l = U.Label(p, g[3], 9)
		l:SetPoint("LEFT", t, "RIGHT", 6, 0)
		OPT.legend[i] = t
		x = x + 190
	end
end
local function PaintLegend()
	for i, g in ipairs(LEGEND) do
		local c = PC.Get(DB().looks, HUI.look, "ENEMY_NPC", g[1], g[2])
		OPT.legend[i]:SetVertexColor(c[1], c[2], c[3], 1)
	end
end

local function BuildQuick(p)
	local ctl, y = {}, 0
	OPT.quick = ctl
	U.Section(p, L["PLACAS DE NOMBRE"], y)
	y = y - 24
	local function Row(text, c)
		U.Label(p, text):SetPoint("TOPLEFT", 0, y - 4)
		c:SetPoint("TOPLEFT", p, "TOPLEFT", 170, y)
		ctl[#ctl + 1] = c
		y = y - 32
	end
	Row(L["USAR LAS DE ENSO"], U.Choice(p, { { true, L["SÍ"] }, { false, "NO" } }, 70,
		function() return DB().enabled == true end,
		function(v) DB().enabled = v CF:NeedReload() OPT.Status() end))
	OPT.status = U.Label(p, "", 9, C.dim)
	OPT.status:SetPoint("TOPLEFT", 240, y + 28)
	local box = U.PreviewBox(p, WIDE, 190, L["ASÍ SE VEN"])
	box:SetPoint("TOPLEFT", 0, y)
	OPT.samples = {}
	for i, s in ipairs(SHOW) do
		local f = PP.Create(box, true)
		local x = WIDE * (i - 0.5) / #SHOW - WIDE / 2
		f.sampleX, f.ut, f.state = x, s[1], s[3]
		OPT.samples[i] = f
		local t = U.Label(box, s[2], 8)
		t:SetPoint("BOTTOM", box, "BOTTOM", x, 10)
	end
	y = y - 204
	BuildLegend(p, y)
	y = y - 34

	U.Section(p, L["AJUSTES RÁPIDOS"], y)
	y = y - 24
	Row(L["TAMAÑO"], U.Slider(p, 300, PC.SCALE[1], PC.SCALE[2], 0.05,
		function() return PC.QuickGet(DB(), HUI.look, "scale") end,
		function(v) OPT.Quick("scale", v) end, "%.2f"))
	for _, q in ipairs(QUICK) do
		Row(q[2], U.Choice(p, q[3], 110, function() return PC.QuickGet(DB(), HUI.look, q[1]) end,
			function(v) OPT.Quick(q[1], v) end))
	end
	Row(L["APILAR"], U.Choice(p, { { true, L["SÍ"] }, { false, "NO" } }, 70, function()
		local v = PC.QuickGet(DB(), HUI.look, "stack")
		if v == nil then return PB.Stacked() end
		return v
	end, function(v) OPT.Quick("stack", v) end))
	local n = U.Label(p, L["APILAR = una encima de otra, sin pisarse. Si una fila no marca nada es porque lo cambiaste distinto en cada tipo de unidad."], 8)
	n:SetPoint("TOPLEFT", 0, y)
	y = y - 30
	local go = U.Button(p, L["DISEÑAR PIEZA POR PIEZA"], 260, 30, function() CF:SelectTab(OPT.page, 2) CF:RefreshPlatePage() end)
	go:SetPoint("TOPLEFT", 0, y)
	go:SetPrimary()
end

function OPT.Status()
	local db, by = DB(), Plates():Blocker()
	local txt
	if by then txt = string.format(L["%s está activo: las de Enso no se encienden mientras lo tengas. Desactívalo y recarga."], by)
	elseif not db.enabled then txt = L["Las placas de Enso están apagadas. Enciéndelas y recarga para verlas."]
	elseif not Plates().on then txt = L["Recarga para encenderlas."]
	else txt = "" end
	OPT.status:SetText(txt)
	OPT.status:SetTextColor(unpack(by and C.warn or C.dim))
end

local STATES = { { "target", L["OBJETIVO"] }, { "cast", L["LANZANDO"] }, { "urgent", L["URGENTE"] }, { "locked", L["NO CORTABLE"] }, { "caster", L["LANZADOR"] }, { "quest", L["MISIÓN"] },
	{ "mark", L["MARCA"] }, { "auras", L["ICONOS DE AURAS"] } }

local function BuildDesigner(p)
	local W, RX, H = U.COL_L, U.COL_RX, 556
	OPT.ctl, OPT.chips, OPT.stateChips, OPT.copies, OPT.zones, OPT.order = {}, {}, {}, {}, {}, {}
	U.ColCard(p, L["DISEÑO"], 0, 0, W, H)
	local y = -24
	-- Tipo de unidad
	local types = {}
	for i, ut in ipairs(PC.UTYPES) do types[i] = { ut, UT_NAME[ut] } end
	local ty = U.Choice(p, types, 150, function() return OPT.ut end, function(v) OPT.ut = v CF:RefreshPlatePage() end)
	ty:SetPoint("TOPLEFT", p, "TOPLEFT", 2, y)
	OPT.ctl[1] = ty
	local undo = U.Button(p, L["DESHACER"], 130, 24, function() OPT.Undo() end)
	undo:SetPoint("TOPLEFT", W - 130, y + 2)
	y = y - 34
	-- Piezas: la luz dice si se ve
	for i, part in ipairs(PC.PARTS) do
		OPT.order[part] = i
		local b = U.Button(p, PART_NAME[part], 108, 22, function() OPT.Select(part) end)
		b:SetPoint("TOPLEFT", ((i - 1) % 7) * 112, y - math.floor((i - 1) / 7) * 26)
		HUI:FitText(b.text, 86, 6)
		b.text:ClearAllPoints()
		b.text:SetPoint("CENTER", 5, 0)
		b.led = HUI:CreateLED(b, 5)
		b.led:SetPoint("LEFT", 6, 0)
		OPT.chips[part] = b
	end
	y = y - 60
	-- La placa de muestra
	local box = U.PreviewBox(p, W, 262)
	box:SetPoint("TOPLEFT", 0, y)
	OPT.box = box
	local f = PP.Create(box, true)
	OPT.frame = f
	local top = CreateFrame("Frame", nil, f)
	top:SetFrameLevel(f:GetFrameLevel() + 39)
	local function Line(w, h)
		local t = top:CreateTexture(nil, "OVERLAY")
		t:SetTexture(M.white)
		t:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.8)
		t:SetSize(w, h)
		t:Hide()
		return t
	end
	OPT.lineV, OPT.lineH = Line(0.7, 400), Line(900, 0.7)
	for _, part in ipairs(PC.PARTS) do OPT.zones[part] = NewZone(box, part) end
	OPT.sel = U.SelBox(box, f:GetFrameLevel() + 70)
	NewKeyboard(box)
	y = y - 270
	-- Qué enseña la muestra
	for i, st in ipairs(STATES) do
		local step = W / #STATES
		local b = U.Button(p, st[2], step - 4, 22, function()
			OPT.state[st[1]] = not OPT.state[st[1]]
			CF:RefreshPlatePage()
		end)
		b:SetPoint("TOPLEFT", (i - 1) * step, y)
		HUI:FitText(b.text, step - 10, 6)
		OPT.stateChips[st[1]] = b
	end
	y = y - 30
	U.Label(p, L["RANGO DE LA MUESTRA"]):SetPoint("TOPLEFT", 0, y - 4)
	local rk = U.Choice(p, { { "normal", L["NORMAL"] }, { "elite", L["ÉLITE"] }, { "rare", L["RARO"] },
		{ "rareelite", L["RARO ÉLITE"] }, { "boss", L["JEFE"] } }, 100,
		function() return OPT.state.rank end, function(v) OPT.state.rank = v CF:RefreshPlatePage() end)
	rk:SetPoint("TOPLEFT", p, "TOPLEFT", 170, y)
	OPT.ctl[2] = rk
	y = y - 32
	U.Label(p, L["COPIAR ESTE DISEÑO A"]):SetPoint("TOPLEFT", 0, y - 4)
	for i, ut in ipairs(PC.UTYPES) do
		local b = U.Button(p, UT_NAME[ut], 128, 22, function() OPT.CopyTo(ut) end)
		b:SetPoint("TOPLEFT", 168 + (i - 1) * 132, y)
		HUI:FitText(b.text, 120, 6)
		OPT.copies[ut] = b
	end
	y = y - 30
	U.Label(p, L["VOLVER A LO DE SERIE"]):SetPoint("TOPLEFT", 0, y - 4)
	for i, r in ipairs({ { "part", L["ESTA PIEZA"] }, { "type", L["ESTE TIPO"] }, { "all", L["TODO"] } }) do
		local b = U.Button(p, r[2], 128, 22, function() OPT.Reset(r[1]) end)
		b:SetPoint("TOPLEFT", 168 + (i - 1) * 132, y)
	end
	y = y - 30
	local n = U.Label(p, L["Arrastra una pieza (se pega a la barra; con Mayús, no) o muévela con las flechas del teclado y el ratón encima. Todo se puede deshacer."], 8)
	n:SetPoint("TOPLEFT", 0, y)

	-- La pieza elegida, con desplazamiento propio
	U.ColCard(p, L["PIEZA ELEGIDA"], RX, 0, U.COL_RW, H)
	OPT.title = HUI:TacFont(U.Label(p, "", 12, C.accent), 14)
	OPT.title:SetPoint("TOPLEFT", RX, -24)
	OPT.desc = U.Label(p, "", 8)
	OPT.desc:SetPoint("TOPLEFT", RX, -44)
	OPT.desc:SetWidth(U.COL_RW)
	OPT.desc:SetJustifyH("LEFT")
	OPT.desc:SetWordWrap(true)
	local scroll = CreateFrame("ScrollFrame", nil, p)
	scroll:SetPoint("TOPLEFT", RX, -98)
	scroll:SetSize(U.COL_RW, H - 98)
	OPT.scroll = scroll
	OPT.body = CreateFrame("Frame", nil, scroll)
	OPT.body:SetSize(U.COL_RW, 10)
	scroll:SetScrollChild(OPT.body)
	local thumb = p:CreateTexture(nil, "ARTWORK")
	thumb:SetTexture(M.white)
	thumb:SetVertexColor(C.dim[1], C.dim[2], C.dim[3], 0.6)
	thumb:SetWidth(3)
	function OPT.Thumb()
		local view, total = scroll:GetHeight(), OPT.body:GetHeight()
		thumb:SetShown(total > view + 1)
		if total <= view + 1 then return end
		thumb:SetHeight(view * view / total)
		thumb:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", 4, -(scroll:GetVerticalScroll() or 0) * view / total)
	end
	scroll:EnableMouseWheel(true)
	scroll:SetScript("OnMouseWheel", function(self, d)
		local max = math.max(0, OPT.body:GetHeight() - self:GetHeight())
		self:SetVerticalScroll(math.max(0, math.min(max, (self:GetVerticalScroll() or 0) - d * 40)))
		OPT.Thumb()
	end)
end

function CF:BuildPlatePage(p)
	rows = {}
	OPT.page = p
	local subs = U.PageTabs(p, { L["AJUSTES RÁPIDOS"], L["DISEÑADOR"] })
	BuildQuick(subs[1])
	BuildDesigner(subs[2])
	for _, sub in ipairs(subs) do sub:HookScript("OnShow", function() CF:RefreshPlatePage() end) end
end

local BAR_FREE = { health = true, name = true, mark = true }
local function RefreshDesigner()
	local ut, sel, get = OPT.ut, OPT.part, Getter(OPT.ut)
	for part, b in pairs(OPT.chips) do
		local on = get(part, "show")
		U.Pick(b, part == sel, not on)
		b.led:SetVertexColor(unpack(on and C.led or C.ledOff))
	end
	for key, b in pairs(OPT.stateChips) do U.Pick(b, OPT.state[key]) end
	for u, b in pairs(OPT.copies) do b:SetAlpha(u == ut and 0.35 or 1) end
	for _, c in ipairs(OPT.ctl) do c:Refresh() end
	OPT.title:SetText(PART_NAME[sel] .. "  ·  " .. UT_NAME[ut])
	local desc = PART_DESC[sel]
	if not get("health", "show") and not BAR_FREE[sel] then
		desc = L["Este tipo de unidad va sin barra de vida: esta pieza no se ve hasta que enciendas MOSTRAR en VIDA."]
	elseif not get(sel, "show") then
		desc = L["Apagada en este tipo de unidad: enciéndela con MOSTRAR."]
	end
	OPT.desc:SetText(desc)
	local list = OPT.Rows(sel)
	for _, r in pairs(rows) do r.frame:SetShown(r == list) end
	for _, r in ipairs(list) do r.control:Refresh() end
	OPT.body:SetHeight(list.frame:GetHeight())
	OPT.Thumb()
	OPT.Repaint()
end

function CF:RefreshPlatePage()
	local p = OPT.page
	if not p then return end
	if p.tabIndex == 2 then return RefreshDesigner() end
	for _, c in ipairs(OPT.quick) do c:Refresh() end
	PaintLegend()
	OPT.Status()
	-- (con placas muy grandes no cabrían todas)
	local k = math.min(1.15 * PC.QuickGet(DB(), HUI.look, "scale"), 1.2)
	for _, f in ipairs(OPT.samples) do
		PP.PaintSample(f, HUI.look, f.ut, f.state, Getter(f.ut))
		local s = k * (f.state.target and PC.Get(DB().looks, HUI.look, f.ut, "target", "scale") or 1)
		f:SetScale(s)
		f:ClearAllPoints()
		f:SetPoint("CENTER", f:GetParent(), "CENTER", f.sampleX / s, -6 / s)
	end
end
