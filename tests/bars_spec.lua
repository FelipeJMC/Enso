local T = ...
local stub, test, eq = T.stub, T.test, T.eq

---------------------------------------------------------------------------
-- Modules/ActionBars.lua y Modules/BarCensus.lua en un entorno propio; lo que
-- no se define es un «comodín».
---------------------------------------------------------------------------
local magic
do
	local mmt = {}
	mmt.__index = function() return magic end
	mmt.__call = function() return magic end
	mmt.__concat = function() return "x" end
	magic = setmetatable({}, mmt)
end

local function copy(v)
	if type(v) ~= "table" then return v end
	local t = {}
	for k, x in pairs(v) do t[k] = copy(x) end
	return t
end

local function new(o)
	o = o or {}
	local G = { printed = {}, saved = {} }
	local env = setmetatable({}, { __index = function(_, k)
		local v = _G[k]
		if v ~= nil then return v end
		return magic
	end })
	env._G = env
	env.CreateFrame = stub.CreateFrame
	env.C_Timer = stub.timers()
	env.InCombatLockdown = function() return false end
	env.StaticPopupDialogs = {}
	env.EditModeManagerFrame = false
	env.Enum = { EditModeActionBarSetting = { NumIcons = 5 }, EditModeSystem = { ActionBar = 0 } }
	env.EditModePresetLayoutManager = { GetCopyOfPresetLayouts = function() return { {}, {} } end }
	for i, n in ipairs({ "MainActionBar", "MultiBarBottomLeft" }) do env[n] = { system = 0, systemIndex = i } end
	env.C_EditMode = {
		GetLayouts = function() return copy(G.layouts) end,
		SaveLayouts = function(p) G.saved[#G.saved + 1] = p end,
	}
	G.layouts = { activeLayout = 3, layouts = { { layoutName = o.active or "Mi interfaz",
		systems = { { system = 0, systemIndex = 1, settings = { { setting = 5, value = o.icons or 9 } } } } } } }
	local HUI = setmetatable({ db = { style = {}, actionbars = { bars = {} } }, char = {}, modules = {}, movables = {}, IS_FOREVER = false },
		{ __index = function() return magic end })
	function HUI:NewModule(name) local m = { name = name } self.modules[name] = m return m end
	function HUI:Print(s) G.printed[#G.printed + 1] = s end
	function HUI.IsHUILayout(n) return n ~= nil and n:sub(1, 5) == "Enso " end
	local ns = { HUI = HUI, L = setmetatable({}, { __index = function(_, k) return k end }) }
	function G.load(path)
		local chunk = assert(loadfile(stub.root .. path))
		setfenv(chunk, env)
		chunk("Enso", ns)
	end
	G.load("Modules/ActionBars.lua")
	G.env, G.ns, G.AB = env, ns, HUI.modules.ActionBars
	return HUI, G, G.AB
end

---------------------------------------------------------------------------
-- Modo Edición: el diseño de la persona no se toca
---------------------------------------------------------------------------
test("modo edición: el diseño propio no se escribe nunca", function()
	local _, G, AB = new({ active = "Mi interfaz", icons = 9 })
	eq(AB:SyncEditModeIcons(), "OWN", "resultado")
	eq(#G.saved, 0, "sin SaveLayouts")
	local _, G2, AB2 = new({ active = "Mi interfaz", icons = 12 })
	eq(AB2:SyncEditModeIcons(), nil, "con 12 no hay nada que decir")
	eq(#G2.saved, 0, "sin SaveLayouts")
end)
test("modo edición: el de Enso sí pasa a 12", function()
	local _, G, AB = new({ active = "Enso A", icons = 9 })
	eq(AB:SyncEditModeIcons(), "SAVED", "resultado")
	eq(#G.saved, 1, "una vez")
	eq(G.saved[1].layouts[3].systems[1].settings[1].value, 12, "a 12")
end)

---------------------------------------------------------------------------
-- Leer las barras (Modules/BarCensus.lua)
---------------------------------------------------------------------------
local SLOTS = { 1, 61, 49, 25, 37, 145, 157, 169 }
local PREFIX = { "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton", "MultiBarRightButton",
	"MultiBarLeftButton", "MultiBar5Button", "MultiBar6Button", "MultiBar7Button" }
local BAR = { "MainActionBar", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarRight", "MultiBarLeft", "MultiBar5",
	"MultiBar6", "MultiBar7" }

-- juego falso: espacios con hechizo, barras encendidas y marcos en pantalla
local function game(o)
	o = o or {}
	local HUI, G = new()
	local env = G.env
	G.slots, G.on, G.loaded = {}, { true, true, true, true, true, true, true }, {}
	env.HasAction = function(s) return G.slots[s] == true end
	env.GetActionBarToggles = function() return unpack(G.on, 1, 7) end
	env.C_AddOns = { IsAddOnLoaded = function(n) return G.loaded[n] == true end }
	env.issecretvalue = false
	local ui = o.ui or 1 -- escala de UIParent
	local SW, SH = 1920 / ui, 1080 / ui
	env.UIParent = { GetWidth = function() return SW end, GetHeight = function() return SH end, GetEffectiveScale = function() return ui end }
	for n = 1, 8 do
		env[BAR[n]] = { IsVisible = function() return false end }
		for i = 1, 12 do env[PREFIX[n] .. i] = nil end
	end
	-- barra n con sus botones de s píxeles desde (x, y), en fila o columna
	function G.bar(n, x, y, s, vertical, rows)
		env[BAR[n]] = { IsVisible = function() return true end, numRows = rows or 1, isHorizontal = not vertical, numButtonsShowable = 12 }
		for i = 1, 12 do
			local bx, by = x + (vertical and 0 or (i - 1) * s), y + (vertical and (12 - i) * s or 0)
			env[PREFIX[n] .. i] = { GetEffectiveScale = function() return ui end, GetLeft = function() return bx / ui end,
				GetBottom = function() return by / ui end, GetWidth = function() return s / ui end, GetHeight = function() return s / ui end }
		end
	end
	function G.fill(a, b) for s = a, b or a do G.slots[s] = true end end
	env.EssentialCooldownViewer, env.UtilityCooldownViewer, env.BuffIconCooldownViewer = false, false, false
	env.GetCVar = function() return "1" end
	env.C_CVar = false
	G.load("Modules/BarCensus.lua")
	return G.ns.BarCensus, G, HUI, env
end
local function near(got, want, what, tol)
	if type(got) ~= "number" or math.abs(got - want) > (tol or 0.001) then
		error(("%s: esperaba %s, llegó %s"):format(what, tostring(want), tostring(got)), 2)
	end
end

test("barras: cuenta hechizos por espacio, no por marco", function()
	local BC, G = game()
	G.fill(49, 58)
	local c = BC.Read()
	eq(c.bars[3].spells, 10, "barra 3") eq(c.bars[2].spells, 0, "barra 2")
	for n = 1, 8 do eq(BC.SLOTS[n], SLOTS[n], "espacio de la barra " .. n) end
end)
test("barras: con huecos cuenta hasta el último", function()
	local BC, G = game()
	G.fill(61) G.fill(72)
	local b = BC.Read().bars[2]
	eq(b.spells, 2, "dos") eq(b.last, 12, "último")
end)
test("barras: en uso = encendida con hechizos; la 1 siempre", function()
	local BC, G = game()
	G.on[3] = false
	G.fill(25, 30)
	local c = BC.Read()
	eq(BC.InUse(c, 1), true, "1") eq(BC.InUse(c, 4), false, "apagada") eq(c.bars[4].spells, 6, "pero se cuenta")
	G.fill(61)
	c = BC.Read()
	eq(BC.InUse(c, 2), true, "con uno basta") eq(BC.InUse(c, 5), false, "vacía")
end)
test("barras: con otro addon basta con tener hechizos y no hay sitio", function()
	local BC, G = game()
	G.loaded.Bartender4, G.on[3] = true, false
	G.fill(25, 30)
	G.bar(4, 100, 100, 40)
	local c = BC.Read()
	eq(c.other, "Bartender4", "quién") eq(BC.InUse(c, 4), true, "en uso") eq(c.bars[4].rect, nil, "sin sitio")
end)
test("barras: el sitio va en fracciones y no depende de la escala", function()
	for _, ui in ipairs({ 0.64, 1 }) do
		local BC, G = game({ ui = ui })
		G.bar(4, 1860, 300, 40, true)
		local b = BC.Read().bars[4]
		near(b.rect.cx, 1880 / 1920, "centro x") near(b.rect.cy, 540 / 1080, "centro y") near(b.rect.btn, 40 / 1080, "botón")
		eq(b.orient, "V", "vertical")
	end
end)
test("barras: reutilizaciones, por fila", function()
	local BC, _, _, env = game()
	env.Enum.EditModeCooldownViewerSetting = { IconLimit = 3 }
	env.EssentialCooldownViewer = { GetSettingValue = function(_, s) return s == 3 and 6 or 0 end }
	env.UtilityCooldownViewer = { GetSettingValue = function() error("no") end }
	local c = BC.Read()
	eq(c.cdm.on, true, "encendido") eq(c.cdm.ess, 6, "esenciales") eq(c.cdm.uti, nil, "sin dato no se inventa")
	local _, G2, H2 = game()
	H2.IS_FOREVER = true
	eq(G2.ns.BarCensus.Read().cdm, nil, "Forever no lo tiene")
end)

---------------------------------------------------------------------------
-- El plan
---------------------------------------------------------------------------
local function census(spells, o)
	local c = { bars = {} }
	for n = 1, 8 do
		local s = spells[n] or 0
		c.bars[n] = { on = s > 0 or n == 1, spells = s, last = s, icons = 12, rows = 1, orient = "H" }
	end
	for k, v in pairs(o or {}) do c[k] = v end
	return c
end
local function set(...)
	local t = {}
	for _, n in ipairs({ ... }) do t[n] = true end
	return t
end
local function list(on)
	local t = {}
	for n = 1, 8 do if on[n] then t[#t + 1] = n end end
	return table.concat(t, ",")
end

test("plan: por defecto entra todo lo que se usa", function()
	local BC = game()
	eq(list(BC.Default(census({ 12, 12, 10, 9, 6, 4, 0, 0 }))), "1,2,3,4,5,6", "seis")
	eq(list(BC.Default(census({}))), "1", "la 1 siempre")
end)
test("plan: quitar y poner respeta la 1", function()
	local BC = game()
	eq(list(BC.Remove(set(1))), "1", "la 1 no se quita")
	eq(list(BC.Remove(set(1, 2, 6))), "1,2", "la última")
	eq(list(BC.Add(set(1, 2, 6))), "1,2,3,6", "la primera libre")
	eq(list(BC.Add(set(1, 2, 3, 4, 5, 6, 7, 8))), "1,2,3,4,5,6,7,8", "ocho es el tope")
end)
test("plan: visible, preparada u oculta", function()
	local BC = game()
	local c = census({ 12, 12, 10, 0, 0, 4, 0, 0 })
	local p = BC.Plan(c, set(1, 2, 3), "ENSO")
	eq(p.bars.bar3.shown, true, "marcada") eq(p.bars.bar3.hideEmpty, false, "siempre")
	eq(p.bars.bar4.shown, true, "vacía: preparada") eq(p.bars.bar4.hideEmpty, true, "aparece si se usa")
	eq(p.bars.bar6.shown, false, "con hechizos y sin marcar: oculta")
	local lost = BC.Lost(c, set(1, 2, 3))
	eq(#lost, 1, "una") eq(lost[1].n, 6, "se avisa") eq(lost[1].spells, 4, "de cuántos")
end)
test("plan: ordenadas por Enso, y nunca se corta un hechizo", function()
	local BC = game()
	local c = census({ 12, 12, 0, 9 })
	c.bars[2].icons, c.bars[2].last = 8, 11
	c.bars[4].icons, c.bars[4].last, c.bars[4].orient = 9, 9, "V"
	local p = BC.Plan(c, set(1, 2, 4, 5), "ENSO")
	eq(p.bars.bar2.buttons, 11, "hasta el último hechizo") eq(p.bars.bar2.lines, 1, "fila")
	eq(p.bars.bar4.lines, 2, "bloque") eq(p.bars.bar4.orient, "H", "horizontal") eq(p.bars.bar4.size, 35, "35") eq(p.bars.bar4.gap, 1, "hueco")
	eq(p.bars.bar5.buttons, 12, "vacía: 12")
	eq(p.toggles[5], true, "se enciende") eq(p.toggles[2], true, "sigue") eq(p.toggles[3], false, "no hace falta")
end)
test("plan: donde las tenía conserva filas y sitio; sin sitios pasa a Enso", function()
	local BC = game()
	local c = census({ 12, 12, 0, 9 })
	c.bars[4].rect, c.bars[4].orient, c.bars[4].rows = { cx = 0.97, cy = 0.5, btn = 0.04 }, "V", 1
	local p = BC.Plan(c, set(1, 2, 4), "SAME")
	eq(p.mode, "SAME", "modo") eq(p.bars.bar4.orient, "V", "vertical") eq(p.rects.bar4.cx, 0.97, "sitio")
	eq(p.rects.bar2, nil, "sin sitio conocido") eq(p.bars.bar2.size, 35, "como las de Enso")
	eq(BC.Plan(census({ 12, 12 }), set(1, 2), "SAME").mode, "ENSO", "sin ningún sitio")
end)
test("plan: aplicar escribe los ajustes de cada barra y el tamaño físico", function()
	local BC, G, HUI = game({ ui = 0.5 }) -- UIParent de 2160 de alto
	HUI.RelScale = function() return 1.25 end
	HUI.movables.side = {}
	local c = census({ 12, 12, 0, 9 })
	c.bars[4].rect = { cx = 0.9, cy = 0.5, btn = 0.02 }
	local applied = 0
	G.AB.ApplyFree = function() applied = applied + 1 end
	G.AB:ApplyPlan(BC.Plan(c, set(1, 2, 4), "SAME"))
	local cfg = G.AB:FreeCfg("bar4")
	eq(cfg.shown, true, "visible") eq(cfg.hideEmpty, false, "siempre")
	eq(cfg.size, 35, "0.02 × 2160 / 1.25") eq(applied, 1, "una vez")
	eq(G.AB:FreeCfg("bar3").hideEmpty, true, "preparada")
	c.bars[4].rect.btn = 0.2
	G.AB:ApplyPlan(BC.Plan(c, set(1, 4), "SAME"))
	eq(G.AB:FreeCfg("bar4").size, 60, "con tope")
end)

---------------------------------------------------------------------------
-- Otro personaje de la cuenta
---------------------------------------------------------------------------
test("personaje nuevo: sus barras aparecen, salvo las que la persona ocultó", function()
	local BC, G, HUI, env = game()
	G.on = { true, false, true, true, true, true, false }
	G.fill(1, 12) G.fill(61, 70) G.fill(145, 148) G.fill(157, 160) -- 1, 2, 6 y 7
	HUI.db.barPlan = { mode = "ENSO", on = { true, true, true }, rects = {}, toggles = {}, bars = { bar6 = { hideEmpty = true }, bar7 = {} } }
	local cfg = { bar7 = { shown = false } }
	HUI.modules.ActionBars = { FreeCfg = function(_, k) cfg[k] = cfg[k] or { hideEmpty = true } return cfg[k] end,
		ApplyFree = function() end }
	HUI.LAYOUT_FOR_ROLE, HUI.layoutName = { DPS = "A", HEAL = "B" }, "A"
	local log, popup = {}, nil
	function HUI:Waiting() return false end
	function HUI:SetLayout(n) self.layoutName = n end
	function HUI:CaptureUndoBatch() log[#log + 1] = "deshacer" end
	function HUI:PlaceBars() log[#log + 1] = "colocar " .. self.layoutName end
	env.SetActionBarToggles = function() end
	env.StaticPopup_Show = function(name, arg) popup = name .. " " .. arg end
	HUI.db.installPending = false
	BC.CheckCharacter()
	local on = HUI.db.barPlan.on
	eq(on[6], true, "la 6 aparece") eq(on[7], nil, "la 7 la ocultó") eq(cfg.bar6.hideEmpty, false, "se ve siempre")
	eq(table.concat(log, ", "), "colocar B, deshacer, colocar A", "los dos diseños; el de ahora se puede deshacer")
	eq(G.printed[1], "Este personaje usa más barras: se añadieron barra 6. Ctrl+Z en el modo mover lo deshace.", "aviso")
	eq(popup, "ENSO_BARS_OFF barra 3", "la 3 la tiene apagada")
	BC.CheckCharacter()
	eq(#G.printed, 1, "una sola vez")
end)
