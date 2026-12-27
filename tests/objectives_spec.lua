local T = ...
local stub, test, eq = T.stub, T.test, T.eq

---------------------------------------------------------------------------
-- Seguimiento de misiones: franja de estado, barras de avance y títulos
---------------------------------------------------------------------------
local LED, ACC, TEXT, BORDER = { 0, 1, 0, 1 }, { 1, 0, 0, 1 }, { 1, 1, 1, 1 }, { 0.2, 0.2, 0.2, 1 }
local function world(o)
	o = o or {}
	local env = setmetatable({}, { __index = _G })
	env._G = env
	env.CreateFrame, env.unpack, env.format = stub.CreateFrame, unpack, string.format
	env.hooksecurefunc = stub.hooksecurefunc
	env.issecretvalue = stub.issecret
	env.InCombatLockdown = function() return false end
	env.C_QuestLog = { GetNumQuestWatches = function() return 3 end,
		GetQuestIDForQuestWatchIndex = function(i) return i end, IsComplete = function(id) return id == 2 end }
	local ns, HUI = stub.new({ noCodes = true, isMinimal = not o.pop, isAlegre = o.pop })
	HUI.db = { objectives = o.db or {} }
	HUI.colors = { text = TEXT, dim = { 0.5, 0.5, 0.5, 1 }, led = LED, accent = ACC, border = BORDER, bg = { 0, 0, 0, 1 }, bgHi = { 0.1, 0.1, 0.1, 1 }, ink = TEXT }
	HUI.media = { white = "white", path = "P\\", font = "f", fontBold = "fb" }
	HUI.modules = {}
	function HUI:NewModule(n) local m = { name = n } self.modules[n] = m return m end
	function HUI:FS(n) return n end
	function HUI:IconPath(n) return n end
	function HUI:CreateText(p) return p:CreateFontString() end
	function HUI:CreateIcon(p) return p:CreateTexture() end
	function HUI:CreateLine(p) return p:CreateTexture() end
	function HUI:CreateLED(p) local t = p:CreateTexture() t.SetState = function() end return t end
	function HUI:CreateBackground(f) return f:CreateTexture() end
	function HUI:CreateBorder(f) f.huiBorder = { f:CreateTexture() } end
	function HUI:ShowCode(c) return c end
	for _, n in ipairs({ "KillTexture", "ClearTexture", "StripTextures", "LedToGlyph", "SafeRegister" }) do HUI[n] = function() end end
	-- Seguimiento de Blizzard con una sección
	local tr = stub.frame("Frame")
	tr.Header, tr.NineSlice = stub.frame("Frame", tr), stub.frame("Frame", tr)
	tr.Header.Text = tr.Header:CreateFontString()
	tr.Header.MinimizeButton = stub.frame("Button", tr.Header)
	tr.IsCollapsed = function() return false end
	tr.SetCollapsed = function() end
	local m = stub.frame("Frame", tr)
	m.Header = stub.frame("Frame", m)
	m.Header.MinimizeButton = stub.frame("Button", m.Header)
	m.usedBlocks = { t = {} }
	m.EndLayout = function() end
	tr.modules = { m }
	env.ObjectiveTrackerFrame = tr
	local G = { HUI = HUI, m = m }
	function G.block(id, info, ...)
		local b = stub.frame("Frame", m)
		for k, v in pairs(info) do b[k] = v end
		b.HeaderText = b:CreateFontString()
		b.UpdateHighlight = function() end
		b.usedLines = {}
		for i, text in ipairs({ ... }) do
			local l = stub.frame("Frame", b)
			l.Text, l.Dash = l:CreateFontString(), l:CreateFontString()
			l.Icon = l:CreateTexture()
			l.Icon:Hide()
			l.Text:SetText(text)
			b.usedLines[i] = l
		end
		b.HeaderText.SetTextColor = function(self, r, g, bl) self.tc = { r, g, bl } end
		m.usedBlocks.t[id] = b
		return b
	end
	local chunk = assert(loadfile(stub.root .. "Modules/Objectives.lua"))
	setfenv(chunk, env)
	chunk("Enso", ns)
	G.OB = HUI.modules.Objectives
	G.env = env
	G.OB:Enable()
	return G
end
local function same(a, b) return a and a[1] == b[1] and a[2] == b[2] and a[3] == b[3] end

test("objetivos: el avance se lee del texto, también con miles y con el número delante", function()
	local P = world().OB.Progress
	local function is(text, a, b, what)
		local x, y = P(text)
		eq(x, a, what .. " (llevas)") eq(y, b, what .. " (total)")
	end
	is("3/8 Colmillos de lobo", 3, 8, "delante")
	is("Colmillos de lobo: 0/12", 0, 12, "detrás")
	is("Oro 1.250/2,000", 1250, 2000, "miles")
	is("8/8 Colmillos", nil, nil, "completo: sin barra")
	is("0/1 Carta", nil, nil, "uno solo: sin barra")
	is("Habla con Marshal McBride", nil, nil, "sin números")
	is(nil, nil, nil, "vacío")
	is(stub.secret(), nil, nil, "secreto")
end)
test("objetivos: barra fina bajo cada línea con avance, y se quita al reutilizar la línea", function()
	local G = world()
	local b = G.block(1, {}, "3/8 Colmillos", "Vuelve con Marshal")
	G.m:EndLayout()
	local bar = G.OB:LineBar(b.usedLines[1])
	eq(bar:IsShown(), true, "barra") eq(bar.value, 3, "lleva") eq(bar.max, 8, "total")
	local other = G.OB:LineBar(b.usedLines[2])
	eq(other and other:IsShown() or false, false, "sin números, sin barra")
	b.usedLines[1].Text:SetText("Habla con alguien")
	G.m:EndLayout()
	eq(bar:IsShown(), false, "fuera")
	b.usedLines[1].Text:SetText("5/8 Colmillos")
	b.usedLines[1].progressBar = {}
	G.m:EndLayout()
	eq(bar:IsShown(), false, "si el juego ya pone su barra, la nuestra no")
end)
test("objetivos: franja y título según la misión: seguida, lista para entregar o normal", function()
	local G = world()
	local a = G.block(1, { poiIsSuperTracked = true }, "1/2 A")
	local b = G.block(2, { poiIsComplete = true, poiIsSuperTracked = true }, "Lista")
	local c = G.block(3, {}, "1/2 C")
	G.m:EndLayout()
	eq(same(G.OB:BlockStrip(a).vc, ACC), true, "seguida: del acento")
	eq(same(G.OB:BlockStrip(b).vc, LED), true, "lista: verde, aunque sea la seguida")
	eq(same(G.OB:BlockStrip(c).vc, BORDER), true, "normal: discreta")
	eq(same(b.HeaderText.tc, LED), true, "título verde") eq(same(c.HeaderText.tc, TEXT), true, "título normal")
	-- la misma casilla para otra misión
	b.poiIsComplete, b.poiIsSuperTracked = nil, nil
	G.m:EndLayout()
	eq(same(G.OB:BlockStrip(b).vc, BORDER), true, "se reutiliza sin arrastrar el color")
end)
test("objetivos: las opciones apagan barras y franja en vivo", function()
	local G = world()
	local b = G.block(1, {}, "3/8 Colmillos")
	G.m:EndLayout()
	G.HUI.db.objectives.bars, G.HUI.db.objectives.strip = false, false
	G.OB:Refresh()
	eq(G.OB:LineBar(b.usedLines[1]):IsShown(), false, "barra") eq(G.OB:BlockStrip(b):IsShown(), false, "franja")
	G.HUI.db.objectives.bars, G.HUI.db.objectives.strip = nil, nil
	G.OB:Refresh()
	eq(G.OB:LineBar(b.usedLines[1]):IsShown(), true, "de vuelta") eq(G.OB:BlockStrip(b):IsShown(), true, "de vuelta")
end)
test("objetivos: la cabecera cuenta las seguidas y las listas para entregar", function()
	local G = world()
	eq(G.OB.count:GetText(), "3", "seguidas") eq(G.OB.ready:GetText(), "1", "listas")
	eq(G.OB.ready:IsShown(), true, "a la vista")
	G.env.C_QuestLog.IsComplete = function() return false end
	G.OB:UpdateCount()
	eq(G.OB.ready:IsShown(), false, "ninguna: no se muestra")
	G.HUI.db.objectives.header = false
	G.env.C_QuestLog.IsComplete = function() return true end
	G.OB:Refresh() G.OB:UpdateCount()
	eq(G.OB.ready:IsShown(), false, "sin cabecera, tampoco")
end)
test("objetivos: las barras de Blizzard toman el estilo, en POP también, sin errores", function()
	for _, pop in ipairs({ false, true }) do
		local G = world({ pop = pop })
		local pb = stub.frame("Frame", G.m)
		pb.Bar = stub.frame("StatusBar", pb)
		pb.Bar.Label = pb.Bar:CreateFontString()
		pb.Bar.SetStatusBarTexture = function(self, t) self.tex = t end
		G.m.usedProgressBars = { [1] = pb }
		G.m:EndLayout()
		eq(pb.Bar.tex, "white", "plana") eq(same(pb.Bar.color, ACC), true, "del acento")
	end
end)
