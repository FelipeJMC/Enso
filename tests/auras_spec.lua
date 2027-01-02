local T = ...
local stub, test, eq = T.stub, T.test, T.eq

---------------------------------------------------------------------------
-- Buffs y debuffs del jugador: dónde van y su panel (Modules/Buffs.lua), con
-- Auras.lua de verdad. opts.container = hay contenedor de auras del juego
---------------------------------------------------------------------------
local function loadIn(env, ns, path)
	local chunk = assert(loadfile(stub.root .. path))
	setfenv(chunk, env)
	chunk("Enso", ns)
end
local function new(opts)
	opts = opts or {}
	local G = { combat = false, frames = {}, drivers = {}, private = {}, blizz = 0, placed = {} }
	local env = setmetatable({}, { __index = _G })
	env._G, env.unpack = env, unpack
	env.InCombatLockdown = function() return G.combat end
	env.Mixin = function(t, ...) for i = 1, select("#", ...) do for k, v in pairs((select(i, ...))) do t[k] = v end end return t end
	env.CreateFrame = function(kind, name, parent, tpl)
		if kind == "AuraContainer" and not opts.container then error("sin contenedor") end
		local f = stub.CreateFrame(kind, name, parent)
		f.IsVisible = function(s) return s.shown end
		if kind == "AuraContainer" then
			f.AddAuraGroup = function(_, key, flt, o) f.group = { key = key, filter = flt, o = o } end
			f.SetAuraGroupMaxFrameCount = function(_, _, n) f.max = n end
			f.SetEnabled = function(_, v) f.enabled = v end
			f.SetFlowLayoutMaximumLineSize = function(_, n) f.line = n end
			f.SetFlowLayoutGrowthDirection = function(_, h, v) f.grow = h .. " " .. v end
		end
		f.name = name
		G.frames[#G.frames + 1] = f
		return f
	end
	env.AnchorUtil = { FlowDirection = { Left = "Left", Right = "Right", Up = "Up", Down = "Down" } }
	env.Enum = {}
	env.UIParent = stub.frame("Frame")
	env.UIParent:SetSize(1920, 1080)
	env.BuffFrame, env.DebuffFrame = stub.frame("Frame"), stub.frame("Frame")
	env.RegisterStateDriver = function(f, _, s) G.drivers[f] = s f:Show() end
	env.UnregisterStateDriver = function(f) G.drivers[f] = nil end
	env.C_Timer = { After = function(_, fn) fn() end, NewTicker = function() end }
	env.GetTime = function() return 0 end
	env.hooksecurefunc = stub.hooksecurefunc
	env.UnitExists = function() return true end
	env.GameTooltip_Hide = function() end
	env.C_UnitAuras = { GetAuraDataByIndex = function(_, i, flt) if i <= (G.count or 0) then return { icon = i, applications = 1, duration = 0, expirationTime = 0 } end end,
		AddPrivateAuraAnchor = function(o) G.private[#G.private + 1] = o end }
	local ns, HUI = stub.new({ IS_FOREVER = opts.forever, layout = { scales = {} } })
	HUI.db = { positions = {}, unitframes = {}, style = {}, locked = true }
	HUI.colors = { bg = { 0, 0, 0 }, bgHi = { 0, 0, 0 }, border = { 0, 0, 0 }, text = { 1, 1, 1 }, accent = { 1, 0, 0 }, dim = { 1, 1, 1 } }
	HUI.media, HUI.modules, HUI.movables = { white = "w", fontBold = "fb" }, {}, {}
	function HUI:NewModule(n) local m = {} self.modules[n] = m return m end
	function HUI:CreateBackground(f) return f:CreateTexture() end
	function HUI:CreateBorder(f) f.huiBorder = { f:CreateTexture() } end
	function HUI:CreateText(p) return p:CreateFontString() end
	function HUI:FS(n) return n end
	function HUI:RegisterCommand() end
	function HUI:SafeRegister(f, ...) for i = 1, select("#", ...) do f:RegisterEvent((select(i, ...))) end end
	function HUI:MakeMovable(f, key, def) self.movables[key], f.huiKey, f.huiDefault = f, key, def end
	function HUI:ApplyLayout() G.layouts = (G.layouts or 0) + 1 end
	function HUI:RestorePosition(f) G.restored = f.huiKey end
	function HUI:NotifyUnlockUI() end
	function HUI:PlaceFrame(f, pt, x, y) G.placed[f.huiKey] = pt .. " " .. x .. " " .. y self.db.positions[f.huiKey] = { pt, pt, x, y } end
	HUI.rects = {}
	function HUI:ScreenRect(f) return unpack(self.rects[f] or {}) end
	HUI.RelScale = function() return 1 end
	HUI.UF = { BlizzDebuffs = function() G.blizz = G.blizz + 1 end }
	-- el diseñador: solo qué piezas están en el marco
	G.onFrame = {}
	HUI.GroupDesign = { Get = function(_, _, part) return G.onFrame[part] == true end,
		Set = function(_, _, part, _, v) G.onFrame[part] = v or nil end }
	loadIn(env, ns, "Auras.lua")
	loadIn(env, ns, "Modules/Buffs.lua")
	G.env, G.ns, G.HUI, G.BF = env, ns, HUI, HUI.modules.Buffs
	function G.setCombat(v)
		G.combat = v
		for _, f in ipairs(G.frames) do
			local e = v and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED"
			if f.events and f.events[e] and f.scripts.OnEvent then f.scripts.OnEvent(f, e) end
		end
	end
	return G, G.BF
end

test("auras: de serie, los buffs en su panel de siempre y los debuffs donde el juego", function()
	local G, BF = new({ container = true })
	BF:Enable()
	eq(BF:Where("buffs"), "PANEL", "buffs") eq(BF:Where("debuffs"), "BLIZZARD", "debuffs")
	eq(BF.holder:GetWidth(), 404, "ancho") eq(BF.holder:GetHeight(), 88, "alto")
	eq(BF.block.c.max or BF.block.c.group.o.maxFrameCount, 24, "24 buffs") eq(BF.block.c.grow, "Left Down", "crece a la izquierda y abajo")
	eq(BF.debHolder, nil, "sin panel de debuffs") eq(BF:DebuffPanel(), nil, "el de Blizzard se queda")
	eq(next(G.HUI.db.unitframes), nil, "nada guardado")
end)
test("auras: los debuffs pasan a su panel, con sitio para las mecánicas de jefe", function()
	local G, BF = new({ container = true })
	BF:Enable()
	eq(BF:SetWhere("debuffs", "PANEL"), nil, "sin recargar")
	eq(BF:Where("debuffs"), "PANEL", "panel")
	eq(BF.debHolder:IsShown(), true, "a la vista") eq(BF.debBlock.c.group.filter, "HARMFUL", "debuffs")
	eq(#G.private, 2, "dos huecos") eq(BF.debHolder:GetHeight(), 122, "dos filas y la de jefe")
	eq(BF.private:GetPoint(1), "BOTTOMRIGHT", "debajo")
	eq(BF:DebuffPanel(), BF.debBlock, "el de Blizzard se esconde") eq(G.blizz > 0, true, "avisado")
	BF:SetWhere("debuffs", "FRAME")
	eq(BF:Where("debuffs"), "FRAME", "en el marco") eq(BF.debHolder:IsShown(), false, "panel fuera")
	eq(BF.debBlock.c.enabled, false, "y apagado") eq(BF:DebuffPanel(), nil, "ya no manda")
	BF:SetWhere("debuffs", "BLIZZARD")
	eq(BF:Where("debuffs"), "BLIZZARD", "el del juego") eq(BF.debHolder:IsShown(), false, "sigue fuera")
	BF:SetWhere("debuffs", "PANEL")
	eq(#G.private, 2, "no se repiten los huecos") eq(BF.debHolder:IsShown(), true, "vuelve")
end)
test("auras: buffs al marco y de vuelta al panel", function()
	local G, BF = new({ container = true })
	BF:Enable()
	BF:SetWhere("buffs", "FRAME")
	eq(BF.holder:IsShown(), false, "oculto") eq(G.drivers[BF.holder], nil, "y el juego no lo vuelve a sacar")
	BF:SetWhere("buffs", "PANEL")
	eq(BF.holder:IsShown(), true, "de vuelta")
end)
test("auras: por fila, filas, dirección y tiempo cambian el panel; lo de serie no se guarda", function()
	local G, BF = new({ container = true })
	BF:Enable()
	BF:SetOpt("buffs", "per", 5) BF:SetOpt("buffs", "rows", 3)
	eq(BF.holder:GetWidth(), 166, "ancho") eq(BF.holder:GetHeight(), 134, "alto") eq(BF.block.c.max, 15, "quince")
	BF:SetOpt("buffs", "growH", "RIGHT") BF:SetOpt("buffs", "growV", "UP")
	eq(BF.block.c.grow, "Right Up", "hacia dónde") eq(BF.block.c:GetPoint(1), "BOTTOMLEFT", "desde esa esquina")
	local _, rel, rp, x, y = BF.block.c:GetPoint(1)
	eq(rel, BF.holder, "en su soporte") eq(rp, "TOPRIGHT", "esquina") eq(x, -166, "ocupa el ancho") eq(y, -122, "y el alto, con el tiempo debajo")
	BF:SetOpt("buffs", "timer", false)
	eq(BF.holder:GetHeight(), 98, "sin tiempo, más bajo")
	for _, k in ipairs({ { "per", 12 }, { "rows", 2 }, { "growH", "LEFT" }, { "growV", "DOWN" }, { "timer", true } }) do BF:SetOpt("buffs", k[1], k[2]) end
	eq(next(G.HUI.db.unitframes.auraPanel.buffs), nil, "sin restos")
	BF:SetOpt("buffs", "per", 20) BF:SetOpt("buffs", "rows", 6)
	eq(BF.block.c.max, 40, "tope") eq(BF.holder:GetHeight(), 88, "el alto de lo que cabe")
end)
test("auras: ajustes dañados = los de serie", function()
	local G, BF = new({ container = true })
	G.HUI.db.unitframes.auraPanel = { buffs = { per = "x", rows = 99, growH = 3, timer = "no" }, debuffs = 7 }
	eq(BF:Opt("buffs", "per"), 12, "tipo") eq(BF:Opt("buffs", "rows"), 6, "al límite") eq(BF:Opt("buffs", "timer"), true, "tiempo")
	eq(BF:Where("debuffs"), "BLIZZARD", "grupo dañado")
	BF:Enable()
	BF:SetWhere("debuffs", "PANEL")
	eq(BF:Where("debuffs"), "PANEL", "se puede guardar encima")
end)
test("auras: en combate se espera a salir", function()
	local G, BF = new({ container = true })
	BF:Enable()
	G.combat = true
	BF:SetOpt("buffs", "per", 6)
	eq(BF.holder:GetWidth(), 404, "aún no")
	G.setCombat(false)
	eq(BF.holder:GetWidth(), 200, "al salir")
end)
test("auras: junto al minimapa, por dentro, y los debuffs sin pisar a los buffs", function()
	local G, BF = new({ container = true })
	local HUI = G.HUI
	BF:Enable()
	local mm = stub.frame("Frame")
	mm.IsVisible = function() return true end
	G.env.Minimap = mm
	HUI.rects[mm] = { 1700, 860, 200, 200 }
	BF:ByMinimap("buffs")
	eq(G.placed.buffs, "TOPRIGHT -236 -20", "a su izquierda")
	HUI.rects[BF.holder] = { 1280, 972, 404, 88 }
	BF:SetWhere("debuffs", "PANEL")
	eq(G.placed.debuffs, "TOPRIGHT -236 -116", "debajo de los buffs")
	HUI.rects[mm] = { 20, 20, 200, 200 }
	BF:ByMinimap("debuffs")
	eq(G.placed.debuffs, "BOTTOMLEFT 236 20", "abajo a la izquierda, por el otro lado")
	mm.IsVisible = function() return false end
	BF:ByMinimap("debuffs")
	eq(G.restored, "debuffs", "sin minimapa, su sitio de serie") eq(HUI.db.positions.debuffs, nil, "sin guardar")
end)
test("auras: sin contenedor (Forever), botones propios con las mismas opciones", function()
	local G, BF = new({ forever = true })
	G.count = 30
	BF:Enable()
	eq(BF.block, nil, "sin bloque") eq(BF.limit, 24, "24 a la vista")
	eq(BF.buttons[24]:IsShown(), true, "el último") eq(BF.buttons[25]:IsShown(), false, "el siguiente no")
	BF:SetOpt("buffs", "per", 4) BF:SetOpt("buffs", "growH", "RIGHT")
	local pt, _, _, x, y = BF.buttons[6]:GetPoint(1)
	eq(pt .. x .. y, "TOPLEFT34-46", "segunda fila, segundo")
	eq(BF.buttons[8]:GetAlpha(), 1, "con buff") eq(BF.buttons[9]:IsShown(), false, "fuera")
	BF:SetWhere("debuffs", "PANEL")
	eq(#G.private, 0, "sin mecánicas privadas") eq(BF.debBlock.row ~= nil, true, "fila propia")
	eq(BF.debHolder:GetHeight(), 88, "sin fila de jefe")
	local blk, corner = BF:DebuffPanel()
	eq(blk, BF.debBlock, "manda") eq(corner, "TOPRIGHT", "y el de Blizzard, en su esquina")
end)
test("auras: con el módulo apagado se enciende al pedir panel y avisa de recargar", function()
	local G, BF = new({ container = true })
	G.HUI.db.buffs = { enabled = false }
	eq(BF:Where("buffs"), "BLIZZARD", "apagado")
	eq(BF:SetWhere("buffs", "PANEL"), true, "recargar") eq(G.HUI.db.buffs.enabled, true, "encendido")
end)

---------------------------------------------------------------------------
-- Página de la configuración, con los controles de verdad de Config.lua
---------------------------------------------------------------------------
local function config(G)
	local HUI, env, ns = G.HUI, G.env, G.ns
	for _, k in ipairs({ "led", "ledOff", "warn" }) do HUI.colors[k] = { 1, 1, 0, 1 } end
	HUI.media.font, HUI.media.path = "f", ""
	HUI.BAR_TEXTURES, HUI.FRAME_COLOR_KEYS, HUI.FONTS = { "FLAT" }, {}, { { key = "BARLOW", name = "B", bold = "b" } }
	env.StaticPopupDialogs, env.GameTooltip = {}, stub.frame("Frame")
	function HUI:CreateLED(p) return p:CreateTexture() end
	HUI.CreateLine = HUI.CreateLED
	function HUI:ShowLabel(s) return s end
	function HUI:TacFont(fs) return fs end
	for _, n in ipairs({ "FitText", "Sound", "SetFont", "OnRestyle", "IconPath" }) do HUI[n] = function() end end
	loadIn(env, ns, "Modules/Config.lua")
	loadIn(env, ns, "Modules/AurasPage.lua")
	local host = stub.frame("Frame")
	local page = stub.CreateFrame("Frame", nil, host)
	page.cardHost, page.sections, page.words = host, {}, {}
	local function Read()
		local texts = {}
		local function Walk(o)
			for _, c in ipairs(o.children) do
				if c.shown then
					if type(c.text) == "string" then texts[c.text] = (texts[c.text] or 0) + 1 end
					Walk(c)
				end
			end
		end
		Walk(page)
		return texts
	end
	return HUI.modules.Config, page, Read
end
test("auras: la página enseña las opciones del panel solo cuando van en él", function()
	local G, BF = new({ container = true })
	BF:Enable()
	local CF, page, Read = config(G)
	CF:BuildAurasPage(page)
	CF:RefreshAurasPage()
	eq(Read()["POR FILA"], 1, "solo en la columna de los buffs")
	BF:SetWhere("debuffs", "PANEL")
	CF:RefreshAurasPage()
	eq(Read()["POR FILA"], 2, "en las dos")
	BF:SetWhere("buffs", "FRAME")
	CF:RefreshAurasPage()
	eq(Read()["POR FILA"], 1, "los buffs, en el marco")
end)
test("auras: en el diseñador, tus buffs eligen dónde van y su panel se mueve desde ahí", function()
	local G, BF = new({ container = true })
	G.onFrame.buffs = true
	BF:Enable()
	local CF, page, Read = config(G)
	CF.ufdSel = "buffs"
	local label = page:CreateFontString()
	CF.ufdShow = { label = label, ctl = {} }
	CF:AuraPlace(page, 0)
	eq(CF:RefreshAuraPlace("player", "buffs"), nil, "en el marco: sus ajustes de siempre")
	eq(label:IsShown(), false, "sin MOSTRAR") eq(Read()["PANEL PROPIO"], 1, "sino dónde van") eq(Read()["MOVERLO"], nil, "nada que mover")
	CF.RefreshUFDesigner = function() G.away = CF:RefreshAuraPlace("player", "buffs") end
	for _, b in ipairs(CF.ufdPlace.buffs.buttons) do if b.value == "PANEL" then b.scripts.OnClick(b) end end
	eq(G.away, "PANEL", "al panel") eq(BF.holder:IsShown(), true, "a la vista") eq(Read()["MOVERLO"], 1, "y se puede mover")
	function G.HUI:SetLocked(v) G.locked = v end
	function G.HUI:Select(f) G.selected = f end
	CF.frame = stub.frame("Frame")
	BF:Move("buffs")
	eq(G.locked, false, "modo mover") eq(G.selected, BF.holder, "con el panel elegido") eq(CF.frame:IsShown(), false, "sin la ventana delante")
	eq(CF:RefreshAuraPlace("target", "buffs"), nil, "los del objetivo, no")
	eq(label:IsShown(), true, "con su MOSTRAR") eq(Read()["PANEL PROPIO"], nil, "sin elegir sitio")
	eq(CF:RefreshAuraPlace("player", "debuffs"), "BLIZZARD", "los debuffs, donde el juego") eq(Read()["MOVERLO"], nil, "ese no es nuestro")
end)

---------------------------------------------------------------------------
-- El plano de los diseñadores (Stage y FitPreview, en Config.lua)
---------------------------------------------------------------------------
local function stage()
	local G = new({ container = true })
	local T = stub.timers()
	G.env.C_Timer = T
	local mouse = { x = 0, y = 0, down = false }
	G.env.GetCursorPosition = function() return mouse.x, mouse.y end
	G.env.IsMouseButtonDown = function() return mouse.down end
	local CF, page = config(G)
	local box = CF.ui.PreviewBox(page, 780, 450)
	box.GetEffectiveScale = function() return 1 end
	local f = stub.CreateFrame("Frame", nil, box)
	f:SetSize(200, 40)
	local V = CF.ui.Stage(box)
	-- tirar de algo: apretar, mover y soltar
	function mouse.drag(o, dx, dy)
		mouse.x, mouse.y, mouse.down = 0, 0, true
		o.scripts.OnMouseDown(o, "LeftButton")
		mouse.x, mouse.y = dx, dy
		for _, c in ipairs(box.children) do if c.move and c.shown then c.scripts.OnUpdate(c) end end
		mouse.down = false
		for _, c in ipairs(box.children) do if c.move and c.shown then c.scripts.OnUpdate(c) end end
	end
	return CF, box, f, V, T, mouse
end
local function at(f)
	local p, _, rp, x, y = f:GetPoint(1)
	return ("%s %s %g %g x%g"):format(p, rp, x * f:GetScale(), y * f:GetScale(), f:GetScale())
end
test("plano: la muestra se centra al abrir y no se mueve al cambiar ajustes", function()
	local _, box, f, V, T = stage()
	local n, x = 0, 30
	local function measure() n = n + 1 return { "CENTER", 1.5, x, 0 } end
	V:Show(f, "player", measure)
	T.fire()
	eq(at(f), "CENTER CENTER 30 0 x1.5", "centrada") eq(n, 2, "medida al abrir y al fotograma siguiente")
	x = 90 -- una pieza se fue a un lado
	for _ = 1, 5 do V:Show(f, "player", measure) end
	T.fire()
	eq(at(f), "CENTER CENTER 30 0 x1.5", "quieta") eq(n, 2, "sin volver a medir")
	V:Fit()
	eq(at(f), "CENTER CENTER 90 0 x1.5", "CENTRAR la ajusta a lo que hay")
	x = 10
	V:Show(f, "target", measure)
	eq(at(f), "CENTER CENTER 10 0 x1.5", "otro marco, otra vez centrado")
	x = 20
	box.scripts.OnShow(box)
	eq(at(f), "CENTER CENTER 20 0 x1.5", "y al volver a la página")
end)
test("plano: se recorre arrastrando el fondo o con las barras, con tope", function()
	local _, box, f, V, T, mouse = stage()
	V:Show(f, "player", function() return { "CENTER", 1, 0, 0 } end)
	T.fire()
	mouse.drag(box, 50, -20)
	eq(at(f), "CENTER CENTER 50 -20 x1", "sigue al ratón")
	V:Show(f, "player", function() end)
	eq(at(f), "CENTER CENTER 50 -20 x1", "y ahí se queda")
	mouse.drag(box, 9999, 9999)
	eq(at(f), "CENTER CENTER 390 225 x1", "hasta el tope")
	eq(select(2, V.thumbX:GetPoint(1)), 0, "la barra de abajo, al principio")
	V:Fit()
	mouse.drag(V.thumbX, 9999, 0)
	eq(V.x, -390, "la barra lleva al otro lado") eq(V.y, 0, "sin tocar el alto")
	mouse.drag(V.thumbY, 0, -9999)
	eq(V.y, 225, "bajar la barra enseña lo de abajo")
end)
test("plano: acercar mantiene el centro y vuelve a 100 % exacto", function()
	local _, _, f, V, T = stage()
	V:Show(f, "player", function() return { "CENTER", 1, 40, 0 } end)
	T.fire()
	V.x = 10
	V:Zoom(2)
	eq(at(f), "CENTER CENTER 100 0 x2", "todo el doble")
	V:Zoom(100) eq(V.zoom, 3, "tope")
	V:Fit() V:Zoom(1.25) V:Zoom(1 / 1.25)
	eq(V.zoom, 1, "de vuelta")
end)
test("plano: acoplada en otra pestaña, no se toca", function()
	local _, _, f, V, T = stage()
	V:Show(f, "player", function() return { "CENTER", 1, 0, 0 } end)
	T.fire()
	f.mdDocked = true
	f:ClearAllPoints() f:SetPoint("TOP", 0, 0) f:SetScale(0.7)
	V:Show(f, "player", function() end) V:Fit() V:Zoom(2)
	eq(f:GetPoint(1), "TOP", "en su sitio") eq(f:GetScale(), 0.7, "a su tamaño")
end)
test("plano: un texto con la vida protegida no descuadra la medida", function()
	local CF, box, f = stage()
	local function region(x, y, w, h, text)
		return { IsVisible = function() return true end, GetEffectiveAlpha = function() return 1 end,
			GetRect = function() return x, y, w, h end, GetText = text and function() return text end or nil }
	end
	local function frame(o, regions, kids)
		o.IsVisible = function() return true end
		o.GetEffectiveScale, o.GetEffectiveAlpha = function() return 1 end, function() return 1 end
		o.GetRegions = function() return unpack(regions) end
		o.GetChildren = function() return unpack(kids or {}) end
		return o
	end
	box.IsVisible = function() return true end
	f.GetCenter = function() return 500, 300 end
	local s = stub.secret()
	local aura = frame({}, { region(400, 340, 300, 30) })
	-- la vida va en medio: lo de después también cuenta
	frame(f, { region(400, 280, 100, 40), region(s, s, s, s, s), region(500, 280, 100, 40) }, { aura })
	local b = CF.ui.FitPreview(f, box, 1)
	eq(b[2], 1, "cabe a su tamaño") eq(b[3], -50, "de 400 a 700: el centro es 550") eq(b[4], -31, "de 280 a 370, y el hueco del título")
end)

test("auras: la lista de posiciones nombra las cuatro esquinas y cada una va a la suya", function()
	local G = new({ container = true })
	local CF, page = config(G)
	local at, GD = "TOP", G.HUI.GroupDesign
	GD.Opt = function(_, _, _, field) if field == "anchor" then return at end end
	GD.Set = function(_, _, _, field, v) if field == "anchor" then at = v end end
	local rows = CF:ExtraRows(page, 0, 0, 300, function() return "uf2" end, function() return "buffs" end, function() end)
	local cycler
	for _, r in ipairs(rows) do if r.field == "anchor" then cycler = r.ctl end end
	local frame = stub.frame("Frame")
	local block = G.HUI:CreateBuffBlock(frame, { unit = "target", filter = "HELPFUL", size = 20, max = 4, perLine = 4, gap = 2 })
	local function Name()
		for _, r in ipairs(cycler.children) do if type(r.text) == "string" and #r.text > 1 then return r.text end end
	end
	local want = { TOP = { "ARRIBA IZQ.", "BOTTOMLEFT", "TOPLEFT" }, TOP_RIGHT = { "ARRIBA DCHA.", "BOTTOMRIGHT", "TOPRIGHT" },
		BOTTOM = { "ABAJO IZQ.", "TOPLEFT", "BOTTOMLEFT" }, BOTTOM_RIGHT = { "ABAJO DCHA.", "TOPRIGHT", "BOTTOMRIGHT" } }
	local seen = 0
	for _ = 1, #G.HUI.BUFF_ANCHORS do
		local w = want[at]
		if w then
			seen = seen + 1
			eq(Name(), w[1], at .. ": nombre")
			block:Place(at, 1, 0, 0)
			local pt, _, rp, x = block.c:GetPoint(1)
			eq(pt, w[2], at .. ": esquina del bloque") eq(rp, w[3], at .. ": esquina del marco") eq(x, 0, at .. ": pegado al borde")
		end
		cycler.scripts.OnMouseWheel(cycler, -1)
	end
	eq(seen, 4, "las cuatro") eq(at, "TOP", "y da la vuelta")
end)

---------------------------------------------------------------------------
-- Grupo y banda de prueba (/enso test party · raid): buffs de muestra en todos
---------------------------------------------------------------------------
local function group(file, mod)
	local G = new({ container = true })
	local env, HUI = G.env, G.HUI
	setmetatable(HUI, { __index = function(t, k)
		if type(k) ~= "string" or not k:match("^%u%l") then return nil end
		if k:match("^Create") then return function(_, p) return p:CreateTexture() end end
		return function() end
	end })
	HUI.CreatePowerBar = function(_, p) return stub.CreateFrame("StatusBar", nil, p) end
	HUI.RegisterTest = function(_, k, fn) G.test = fn end
	HUI.ReadPoints = function(_, r) return {} end
	HUI.media.path, HUI.UF, HUI.colors.warn, HUI.colors.led = "", nil, { 1, 1, 0 }, { 0, 1, 0 }
	HUI.db.party, HUI.db.raid = { design = { buffs = { show = true } } }, { design20 = { buffs = { show = true } } }
	env.CopyTable = function(t) local o = {} for k, v in pairs(t) do o[k] = v end return o end
	env.RAID_CLASS_COLORS, env.PowerBarColor = {}, {}
	env.UnitLevel = function() return 25 end
	for _, n in ipairs({ "RegisterUnitWatch", "UnregisterUnitWatch", "GameTooltip_Hide" }) do env[n] = function() end end
	loadIn(env, G.ns, "Modules/MemberSkins.lua")
	loadIn(env, G.ns, "Modules/Party.lua")
	if file then loadIn(env, G.ns, file) end
	return G, HUI.modules[mod]
end
local function shownIcons(row)
	local n = 0
	for _, b in ipairs(row.icons) do if b:IsShown() then n = n + 1 end end
	return n
end
test("grupo de prueba: los cinco enseñan buffs de muestra, y al salir vuelven los de verdad", function()
	local G, PF = group(nil, "Party")
	PF.container, PF.frames = stub.frame("Frame"), {}
	PF.UpdateAll = function() end
	for i, u in ipairs({ "player", "party1", "party2", "party3", "party4" }) do
		local f = stub.CreateFrame("Button", nil, PF.container)
		f.unit = u
		PF.Skin(f, 130, 34, 7, 3)
		G.HUI.GroupDesign:ApplyBuffs(f, "party")
		PF.frames[i] = f
	end
	G.test()
	for i, f in ipairs(PF.frames) do
		eq(f.buffFake.row:IsShown(), true, i .. ": muestra") eq(shownIcons(f.buffFake.row), 6, i .. ": seis iconos")
		eq(f.buffBlock.c:IsShown(), false, i .. ": los suyos, escondidos")
	end
	-- cambiar el diseño con la prueba puesta no saca los de verdad
	G.HUI.GroupDesign:ApplyBuffs(PF.frames[2], "party")
	eq(PF.frames[2].buffBlock.c:IsShown(), false, "siguen escondidos")
	G.test()
	for i, f in ipairs(PF.frames) do
		eq(f.buffFake.row:IsShown(), false, i .. ": sin muestra") eq(f.buffBlock.c:IsShown(), true, i .. ": los suyos")
		eq(f.buffBlock.unit, f.unit, i .. ": de su unidad")
	end
end)
test("grupo de prueba: con los buffs apagados no enseña ninguno", function()
	local G, PF = group(nil, "Party")
	G.HUI.db.party.design = {}
	PF.container, PF.frames = stub.frame("Frame"), {}
	local f = stub.CreateFrame("Button", nil, PF.container)
	f.unit = "player"
	PF.Skin(f, 130, 34, 7, 3)
	f.buffSample = true
	local alpha
	local Make = G.HUI.CreateFakeBuffBlock
	function G.HUI:CreateFakeBuffBlock(...) local o = Make(self, ...) o.row.SetAlpha = function(_, a) alpha = a end return o end
	G.HUI.GroupDesign:ApplyBuffs(f, "party")
	eq(alpha, 0, "invisibles") eq(f.buffBlock, nil, "ni crea los de verdad")
end)
test("banda de prueba: los veinte enseñan buffs de muestra", function()
	local G, RD = group("Modules/Raid.lua", "Raid")
	RD.holder20 = stub.frame("Frame")
	G.test()
	eq(#RD.preview.members, 20, "veinte")
	for i, b in ipairs(RD.preview.members) do
		eq(b.buffBlock and b.buffBlock.fake, true, i .. ": de muestra") eq(shownIcons(b.buffBlock.row), 3, i .. ": tres iconos")
	end
end)
