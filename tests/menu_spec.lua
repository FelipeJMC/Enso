local T = ...
local stub, test, eq = T.stub, T.test, T.eq

---------------------------------------------------------------------------
-- Textos de la interfaz sin códigos (CX-1, IP-1...) y lista de MÓDULOS
---------------------------------------------------------------------------
local function locale(client, db, HUI)
	local env = setmetatable({ GetLocale = function() return client end, EnsoDB = db }, { __index = _G })
	local ns = { HUI = HUI or {} }
	local chunk = assert(loadfile(stub.root .. "Locale.lua"))
	setfenv(chunk, env)
	chunk("Enso", ns)
	return ns
end

-- Todos los L["..."] del addon (archivo:línea → clave)
local function keys()
	local files, toc = {}, assert(io.open(stub.root .. "Enso.toc")):read("*a")
	for f in toc:gmatch("[^\r\n]+") do
		if f:match("%.lua%s*$") and not f:match("^#") and not f:match("^Locale") then files[#files + 1] = (f:gsub("\\", "/"):gsub("%s+$", "")) end
	end
	local out = {}
	for _, f in ipairs(files) do
		local n = 0
		for line in io.lines(stub.root .. f) do
			n = n + 1
			if not line:match("^%s*%-%-") then
				for q in line:gmatch('L%[("[^"\\]*")%]') do out[#out + 1] = { f .. ":" .. n, (q:sub(2, -2)) } end
			end
		end
	end
	return out
end

test("textos: ningún código a la vista ni nombres repetidos, en los dos idiomas", function()
	local all = keys()
	eq(#all > 1000, true, "se leen los textos")
	for _, client in ipairs({ "esES", "enUS" }) do
		local L = locale(client).L
		for _, k in ipairs(all) do
			local v = L[k[2]]
			local at = k[1] .. " (" .. client .. "): «" .. v .. "»"
			eq(v:match("%f[%w]%u%u%u?%-%d%f[%W]"), nil, "código en " .. at)
			if k[2]:find("%u%u%-%d") then
				local prev
				for w in v:lower():gmatch("[%w\128-\255]+") do
					eq(w == prev and #w > 3, false, "«" .. w .. "» repetido en " .. at)
					prev = w
				end
			end
		end
	end
end)
test("textos: los de las tablas que se leen al cargar tampoco llevan códigos; en TÁCTICO, sí", function()
	-- (al cargar, HUI.noCodes aún no existe: manda el estilo guardado)
	eq(locale("enUS", nil).L["Diseño de CX-1: "], "Console layout: ", "instalación nueva")
	eq(locale("enUS", { style = { look = "ALEGRE" } }).L["Diseño de CX-1: "], "Console layout: ", "POP")
	eq(locale("enUS", { style = { look = "TACTICAL" } }).L["Diseño de CX-1: "], "CX-1 layout: ", "TÁCTICO")
	eq(locale("enUS", nil, { noCodes = false }).L["Diseño de CX-1: "], "CX-1 layout: ", "ya aplicado, manda el estilo")
end)
test("textos: el panel de clase no se confunde con Colecciones, y CD-1 tiene nombre", function()
	local ns = locale("enUS")
	eq(ns.DecodeCodes("CL-1"), "Class", "clase")
	eq(ns.DecodeCodes("CD-1"), "Cooldowns", "reutilizaciones")
end)

-- Config.lua de verdad, con los módulos que se le digan
local ORDER = { "DataBar", "Console", "Plates", "Meter", "DamageMeter", "Inventory", "Bank", "Bags", "Threat",
	"QoL", "Scenes", "Quests", "Known", "Reactive", "ClassPanel", "Ammo", "MountBar", "Combat", "Nuevo" }
local function list(o)
	local ns, HUI = stub.new({ noConsole = o.noConsole, hasCircle = o.hasCircle, IS_FOREVER = o.forever, noCodes = true })
	ns.L = locale(o.client or "enUS", nil, HUI).L
	local env = setmetatable({ CreateFrame = stub.CreateFrame, unpack = unpack, InCombatLockdown = function() return false end }, { __index = _G })
	env._G = env
	HUI.colors = setmetatable({}, { __index = function() return { 0, 0, 0, 1 } end })
	HUI.media, HUI.modules, HUI.moduleOrder = { white = "w", path = "P\\" }, {}, ORDER
	HUI.db = o.db or {}
	function HUI:NewModule(n) local m = { name = n } self.modules[n] = m return m end
	setmetatable(HUI, { __index = function(_, k) if k:match("^%u%l") then return function() end end end })
	local chunk = assert(loadfile(stub.root .. "Modules/Config.lua"))
	setfenv(chunk, env)
	chunk("Enso", ns)
	local names, order = {}, {}
	for i, m in ipairs(HUI.modules.Config:ModuleList()) do names[m.key], order[i] = m.name, m.name end
	return names, order
end

test("módulos: en ZEN y POP no sale lo que ya se maneja en otra página o no hace nada", function()
	local n = list({ noConsole = true, hasCircle = true, forever = true })
	for _, k in ipairs({ "Console", "DamageMeter", "Bags", "Threat", "QoL", "Scenes", "Quests", "Known", "Reactive", "ClassPanel" }) do
		eq(n[k], nil, k)
	end
	for _, k in ipairs({ "DataBar", "Plates", "Meter", "Inventory", "Bank", "Ammo", "Combat" }) do eq(n[k] ~= nil, true, k) end
	eq(n.MountBar, nil, "solo Retail") eq(n.Nuevo, nil, "sin nombre no se lista")
	eq(n.DataBar, "Data bar", "nombre limpio") eq(n.Meter, "Damage meter", "nombre limpio")
end)
test("módulos: lo que está apagado se sigue viendo, para poder encenderlo", function()
	local off = { enabled = false }
	local n = list({ noConsole = true, hasCircle = true, forever = true,
		db = { console = off, qol = off, threat = off, meter = off, inventory = off } })
	for _, k in ipairs({ "Console", "QoL", "Threat", "Meter", "Inventory" }) do eq(n[k] ~= nil, true, k) end
	eq(n.DamageMeter ~= nil, true, "sin el medidor propio, el aspecto del de Blizzard cuenta")
	eq(n.Bags ~= nil, true, "sin las bolsas propias, el de las de Blizzard también")
end)
test("módulos: con consola (TÁCTICO) se puede apagar, y van por orden alfabético", function()
	local n, order = list({ forever = true })
	eq(n.Console ~= nil, true, "consola") eq(n.Threat ~= nil, true, "sin círculo, la amenaza va en su panel")
	for i = 2, #order do eq(order[i - 1]:lower() <= order[i]:lower(), true, order[i - 1] .. " < " .. order[i]) end
	local _, es = list({ client = "esES", noConsole = true, forever = true })
	for _, name in ipairs(es) do eq(name:find("%u%u%-%d"), nil, name) eq(name:find("Forever"), nil, name) end
end)

---------------------------------------------------------------------------
-- Botón ENSO del menú del juego (Esc). Lo que un addon escribe en la lista de
-- Blizzard contamina todas sus entradas: «Modo Edición» acababa en error.
---------------------------------------------------------------------------
test("menú Esc: el botón ENSO es propio y no toca nada de la lista de Blizzard", function()
	local ns, HUI = stub.new({ noCodes = true })
	ns.L = locale("enUS", nil, HUI).L
	local log, made = {}, {}
	local env = setmetatable({ unpack = unpack, hooksecurefunc = stub.hooksecurefunc, SOUNDKIT = {},
		InCombatLockdown = function() return false end, PlaySound = function() end }, { __index = _G })
	env._G = env
	env.CreateFrame = function(kind, name, parent, tpl)
		local f = stub.CreateFrame(kind, name, parent)
		f.SetText = function(_, t) f.label = t end
		made[#made + 1] = { f = f, parent = parent, tpl = tpl }
		return f
	end
	local gm, entry = stub.frame("Frame"), stub.frame("Button")
	entry.layoutIndex, entry.topPadding = 1, 20
	gm.buttonPool = { EnumerateActive = function() return pairs({ [entry] = true }) end }
	gm.AddButton = function() log[#log + 1] = "AddButton" return stub.frame("Button") end
	gm.MarkDirty = function() log[#log + 1] = "MarkDirty" end
	gm.InitButtons = function() end
	env.GameMenuFrame = gm
	env.HideUIPanel = function(f) log[#log + 1] = f == gm and "cierra" or "otro" end
	HUI.colors = setmetatable({}, { __index = function() return { 0, 0, 0, 1 } end })
	HUI.media, HUI.modules, HUI.db = { white = "w", path = "P\\" }, {}, {}
	function HUI:NewModule(n) local m = { name = n } self.modules[n] = m return m end
	setmetatable(HUI, { __index = function(_, k) if k:match("^%u%l") then return function() end end end })
	local chunk = assert(loadfile(stub.root .. "Modules/Config.lua"))
	setfenv(chunk, env)
	chunk("Enso", ns)
	local function copy(t) local c = {} for k, v in pairs(t) do c[k] = v end return c end
	local function same(t, before, what)
		for k, v in pairs(t) do eq(v, before[k], what .. "." .. tostring(k)) end
		for k in pairs(before) do eq(t[k] ~= nil, true, what .. "." .. tostring(k)) end
	end
	local g0, e0 = copy(gm), copy(entry)
	made = {}
	function HUI:ToggleConfig(page) log[#log + 1] = page end
	HUI.modules.Config:GameMenuButton()
	gm:InitButtons() gm:InitButtons()
	same(gm, g0, "menú") same(entry, e0, "entrada")
	eq(#log, 0, "sin AddButton ni MarkDirty")
	eq(#made, 1, "un solo botón, aunque el menú se abra varias veces")
	local b = made[1].f
	eq(made[1].parent, gm, "sale y se va con el menú")
	eq(b.label, "Enso", "texto") eq(rawget(b, "layoutIndex"), nil, "fuera de la lista")
	local p, rel, rp = b:GetPoint(1)
	eq(p == "TOP" and rel == gm and rp == "BOTTOM", true, "debajo del menú")
	b.scripts.OnClick(b)
	eq(table.concat(log, " "), "cierra GENERAL", "cierra el menú y abre HUB")
end)
