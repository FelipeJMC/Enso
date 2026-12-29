local T = ...
local stub, test, eq = T.stub, T.test, T.eq

---------------------------------------------------------------------------
-- Arrange.lua y Setup.lua en un entorno propio. Lo que no se define es un
-- «comodín»; los paneles son marcos falsos con la geometría de Core.lua
-- (anclados a UIParent, x / y en sus propias unidades).
---------------------------------------------------------------------------
local magic
do
	local mmt = {}
	mmt.__index = function() return magic end
	mmt.__call = function() return magic end
	mmt.__concat = function() return "x" end
	magic = setmetatable({}, mmt)
end

local function new(opts)
	opts = opts or {}
	local SW, SH = opts.w or 1920, opts.h or 1080
	local G = { printed = {}, calls = {}, combat = false }
	local env = setmetatable({}, { __index = function(_, k)
		local v = _G[k]
		if v ~= nil then return v end
		return magic
	end })
	G.frames = {}
	env.CreateFrame = function(...)
		local f = stub.CreateFrame(...)
		G.frames[#G.frames + 1] = f
		return f
	end
	env.C_Timer = stub.timers()
	env.InCombatLockdown = function() return G.combat end
	env.UIParent = { GetWidth = function() return SW end, GetHeight = function() return SH end, GetEffectiveScale = function() return 1 end }
	env.print = function(s) G.printed[#G.printed + 1] = s end
	for k, v in pairs(opts.env or {}) do env[k] = v end

	local HUI = setmetatable({ db = { style = {}, unitframes = { gap = 250 }, positions = {} },
		movables = {}, modules = {}, commands = {}, MAG_EDGE = 8, layoutName = "A" },
		{ __index = function() return magic end })
	local function prof() return { positions = {}, scales = {}, hidden = {}, alphas = {} } end
	HUI.db.layouts = { A = prof(), B = prof(), C = prof() }
	HUI.layout = HUI.db.layouts.A
	HUI.db.positions = HUI.layout.positions
	HUI.UF = false
	function HUI:Print(s) G.printed[#G.printed + 1] = s end
	function HUI:RegisterCommand(cmd, help, func) self.commands[cmd] = { help = help, func = func } end
	G.mods = {}
	function HUI:NewModule(name) G.mods[name] = { name = name } return G.mods[name] end
	function HUI:BottomInset() return 0 end
	function HUI:EditModeSyncOn() return false end
	function HUI.RelScale(f) return f.scale end
	function HUI:ScreenRect(f)
		local p, x, y, s = f.point, f.x * f.scale, f.y * f.scale, f.scale
		local w, h = f.w * s, f.h * s
		local fx = p:find("LEFT") and 0 or p:find("RIGHT") and 1 or 0.5
		local fy = p:find("BOTTOM") and 0 or p:find("TOP") and 1 or 0.5
		return SW * fx + x - w * fx, SH * fy + y - h * fy, w, h
	end
	function HUI:PlaceFrame(f, point, x, y)
		f.point, f.x, f.y = point, x / f.scale, y / f.scale
		self.db.positions[f.huiKey] = { point, point, f.x, f.y }
	end
	function HUI:ApplyLayout(f) f.scale = self.layout.scales[f.huiKey] or 1 end
	function HUI:CaptureUndoBatch() end
	function HUI:SetLayout(name, quiet)
		G.calls[#G.calls + 1] = name
		if not quiet then self:Print("Perfil de diseño: " .. name) end
		self.layoutName, self.layout = name, self.db.layouts[name]
		self.db.positions = self.layout.positions
		for _, f in pairs(self.movables) do self:ApplyLayout(f) end
	end

	local ns = { HUI = HUI, L = setmetatable({}, { __index = function(_, k) return k end }) }
	for _, path in ipairs(opts.files or { "Setup.lua", "Before.lua", "Modules/Arrange.lua" }) do
		local chunk = assert(loadfile(stub.root .. path))
		setfenv(chunk, env)
		chunk("Enso", ns)
	end

	function G.add(key, w, h)
		local f = { huiKey = key, w = w, h = h, scale = 1, point = "CENTER", x = 0, y = 0 }
		f.GetWidth = function() return f.w end
		f.GetHeight = function() return f.h end
		f.IsShown = function() return true end
		HUI.movables[key] = f
		return f
	end
	G.timers = env.C_Timer
	return HUI, G
end

T.arrangeEnv = new -- (zone_spec.lua usa el mismo entorno)

local function healerPanels(G)
	G.add("party", 152, 200) G.add("raid20", 400, 160)
	G.add("bar1", 420, 35) G.add("bar2", 420, 35)
	G.add("ufplayer", 220, 40) G.add("uftarget", 220, 40) G.add("ufcircle", 150, 150)
	G.add("cd1ess", 340, 40) G.add("cd1uti", 280, 30) G.add("cd1buff", 300, 30)
end

test("plantillas: qué plantilla toca por rol y base", function()
	local HUI = new()
	local std = HUI.ROLE_TEMPLATES.DPS["1440"]
	eq(std.W, 2730.67, "estándar de ZEN")
	local t, shift = HUI:PickRoleTemplate("DPS", "1440")
	eq(t, std, "DPS 1440") eq(shift, false, "sin desplazar")
	t, shift = HUI:PickRoleTemplate("DPS", "1080")
	eq(t, std, "DPS 1080 derivada") eq(shift, false, "sin desplazar")
	t, shift = HUI:PickRoleTemplate("HEAL", "1080")
	eq(t, std, "Sanador parte de DPS") eq(shift, true, "desplazado")
	local X = { frames = {} }
	HUI.db.roleTemplates = { HEAL = { ["1080"] = X } }
	t, shift = HUI:PickRoleTemplate("HEAL", "1080")
	eq(t, X, "capturada") eq(shift, false, "sin desplazar")
end)

test("plantillas: guardar en unidades de UIParent y exportar de ida y vuelta", function()
	local HUI, G = new()
	local f = G.add("party", 152, 200)
	f.scale = 1.4
	HUI.layout.scales.party = 1.4
	HUI:PlaceFrame(f, "BOTTOM", 0, 280)
	HUI:SaveRoleTemplate("DPS")
	local saved = HUI.db.roleTemplates.DPS["1080"]
	eq(saved.frames.party[1], "BOTTOM", "punto")
	eq(math.floor(saved.frames.party[3] + 0.5), 280, "y en unidades de UIParent")
	local back = assert(loadstring("return " .. HUI:ExportRoleTemplate("DPS")))()
	eq(back.W, 1920, "W") eq(back.H, 1080, "H") eq(back.gap, 250, "gap")
	eq(back.frames.party[1], "BOTTOM", "punto")
	eq(back.frames.party[2], 0, "x")
	eq(math.floor(back.frames.party[3] + 0.5), 280, "y")
end)

test("plantillas: aplicar las dos deja activo el perfil del rol, sin chat", function()
	local HUI, G = new()
	healerPanels(G)
	HUI:ApplyRoleTemplates("HEAL")
	eq(G.calls[1], "A", "primero A") eq(G.calls[2], "B", "luego B")
	eq(HUI.layoutName, "B", "activo")
	eq(#G.printed, 0, "sin mensajes")
	eq(HUI.db.layouts.B.scales.party, 1.4, "grupo en B")
	for _, k in ipairs({ "cd1ess", "cd1uti", "cd1buff" }) do eq(HUI.db.layouts.B.scales[k], 0.85, k) end
	eq(HUI.db.layouts.A.scales.party, nil, "A sin tocar")
	eq(HUI.db.unitframes.gap, 250, "separación común sin tocar")
end)

test("plantillas: Sanador pone el grupo bajo el círculo y abre Player / Target", function()
	for _, size in ipairs({ { 1920, 1080 }, { 2560, 1440 } }) do
		local HUI, G = new({ w = size[1], h = size[2] })
		healerPanels(G)
		HUI:ApplyRoleTemplates("HEAL")
		local function R(k) local l, b, w, h = HUI:ScreenRect(HUI.movables[k]) return l, b, l + w, b + h end
		for _, k in ipairs({ "party", "raid20" }) do
			local l, b, r, t = R(k)
			eq(math.floor((l + r) / 2 + 0.5), size[1] / 2, k .. " centrado")
			eq(b >= select(4, R("bar2")), true, k .. " encima de las barras")
			eq(t <= select(2, R("ufcircle")), true, k .. " bajo el círculo")
			eq(select(3, R("ufplayer")) <= l, true, k .. " Player a la izquierda")
			eq(R("uftarget") >= r, true, k .. " Target a la derecha")
		end
		eq(select(2, R("cd1ess")) >= select(4, R("ufcircle")), true, "Cooldowns sobre el círculo")
	end
end)

test("plantillas: en combate no se toca nada", function()
	local HUI, G = new()
	healerPanels(G)
	G.combat = true
	HUI:ApplyRoleTemplates("HEAL")
	HUI:ApplyRoleTemplate("DPS")
	HUI:SaveRoleTemplate("DPS")
	eq(#G.calls, 0, "sin SetLayout")
	eq(next(HUI.db.positions), nil, "sin posiciones")
	eq(HUI.db.roleTemplates, nil, "sin plantilla")
	eq(G.printed[1], "No disponible en combate.", "aviso")
end)

test("plantillas: /enso plantilla usa el rol del perfil activo", function()
	local HUI, G = new()
	G.add("party", 152, 200)
	local cmd = HUI.commands.plantilla.func
	HUI:SetLayout("C", true)
	cmd("guardar")
	eq(HUI.db.roleTemplates, nil, "perfil C no guarda")
	eq(#G.printed, 1, "avisa")
	HUI:SetLayout("B", true)
	HUI:PlaceFrame(HUI.movables.party, "BOTTOM", 0, 200)
	cmd("guardar")
	eq(HUI.db.roleTemplates.HEAL["1080"].frames.party[3], 200, "B guarda Sanador")
	local n = #G.printed
	cmd("exportar")
	local text = table.concat(G.printed, "\n", n + 1, #G.printed - 1)
	eq(assert(loadstring("return " .. text))().frames.party[3], 200, "líneas pegables")
	HUI:SetLayout("A", true)
	n = #G.printed
	cmd("export")
	eq(#G.printed, n + 1, "sin captura solo avisa")
end)

test("plantillas: B hereda escalas, opacidad y ocultos de A, y encima el Sanador", function()
	local HUI, G = new()
	healerPanels(G)
	G.add("meter", 290, 150)
	local A = HUI.db.layouts.A
	A.scales.meter, A.scales.party, A.alphas.meter, A.hidden.raid20 = 1.1, 1.25, 0.5, true
	HUI:ApplyRoleTemplates("HEAL")
	local B = HUI.db.layouts.B
	eq(B.scales.meter, A.scales.meter, "medidor")
	eq(B.scales.party, 1.4, "grupo del Sanador")
	eq(B.alphas.meter, 0.5, "opacidad")
	eq(B.hidden.raid20, true, "oculto")
	eq(A.scales.party, 1.25, "A sin tocar")
	B.scales.meter, B.hidden.raid20 = 2, false
	eq(A.scales.meter, 1.1, "copia, no la misma tabla")
	eq(A.hidden.raid20, true, "copia, no la misma tabla")

	-- con plantilla propia de Sanador también se heredan, sin las 1,4 / 0,85
	HUI.db.roleTemplates = { HEAL = { ["1080"] = { W = 1920, H = 1080, bot = 8, gap = 250, frames = {} } } }
	HUI.db.layouts.B.scales = {}
	HUI:ApplyRoleTemplates("HEAL")
	eq(HUI.db.layouts.B.scales.meter, 1.1, "medidor")
	eq(HUI.db.layouts.B.scales.party, 1.25, "grupo como en A")
end)

test("plantillas: el Edit Mode se sincroniza una vez al final", function()
	for _, on in ipairs({ true, false }) do
		local HUI, G = new()
		healerPanels(G)
		local synced = {}
		function HUI:EditModeSyncOn() return on end
		function HUI:SyncEditModeLayout() synced[#synced + 1] = self.layoutName end
		HUI:ApplyRoleTemplates("HEAL")
		eq(#synced, on and 1 or 0, "veces")
		eq(synced[1], on and "B" or nil, "con el perfil activo")
	end
end)

test("plantillas: las escalas se guardan, se exportan y se aplican sobre las heredadas", function()
	local HUI, G = new()
	healerPanels(G)
	G.add("meter", 290, 150)
	HUI:SetLayout("B", true)
	HUI.layout.scales.party = 1.2
	HUI:PlaceFrame(HUI.movables.party, "BOTTOM", 0, 200)
	HUI:SaveRoleTemplate("HEAL")
	local saved = HUI.db.roleTemplates.HEAL["1080"]
	eq(saved.scales.party, 1.2, "capturada")
	HUI.layout.scales.party = 2
	eq(saved.scales.party, 1.2, "copia, no la misma tabla")
	local back = assert(loadstring("return " .. HUI:ExportRoleTemplate("HEAL")))()
	eq(back.scales.party, 1.2, "exportada")

	HUI.db.layouts.A.scales.meter, HUI.db.layouts.A.scales.party = 1.1, 1.25
	HUI:ApplyRoleTemplates("HEAL")
	eq(HUI.db.layouts.B.scales.party, 1.2, "la de la plantilla")
	eq(HUI.db.layouts.B.scales.meter, 1.1, "las demás de A")
	eq(HUI.movables.party.scale, 1.2, "aplicada al panel")
	eq(HUI.db.layouts.A.scales.party, 1.25, "A sin tocar")
end)

test("plantillas: con el instalador pendiente, ZEN no coloca su distribución de serie", function()
	local HUI, G = new()
	local arranged = 0
	HUI.Arrange = function() arranged = arranged + 1 end
	HUI.isMinimal, HUI.db.installPending, HUI.ConsoleLayout = true, { role = "DPS" }, false
	HUI.db.installDone = 1
	for _, f in ipairs(G.frames) do
		-- (solo los de Arrange.lua: se registran a PLAYER_ENTERING_WORLD a secas)
		if f.events and f.events.PLAYER_ENTERING_WORLD and not f.events.PLAYER_REGEN_ENABLED then
			f.scripts.OnEvent(f, "PLAYER_ENTERING_WORLD")
		end
	end
	G.timers.fire()
	eq(arranged, 0, "sin distribución de serie")
	eq(HUI.db.minimalArranged, 3, "marcada")
	eq(HUI.db.minimalPetSpot, 1, "mascota")
end)

test("plantillas: en la primera entrada, con el instalador abierto, ZEN no coloca nada", function()
	local function run(style, done)
		local HUI, G = new()
		local arranged = 0
		HUI.Arrange = function() arranged = arranged + 1 end
		HUI.isMinimal, HUI.ConsoleLayout = true, false
		HUI.db.style.look, HUI.db.installDone = style, done
		for _, f in ipairs(G.frames) do
			if f.events and f.events.PLAYER_ENTERING_WORLD and not f.events.PLAYER_REGEN_ENABLED then
				f.scripts.OnEvent(f, "PLAYER_ENTERING_WORLD")
			end
		end
		G.timers.fire()
		return arranged, HUI.db.minimalArranged
	end
	local n, mark = run(nil, nil)
	eq(n, 0, "sin estilo ni instalador: espera")
	eq(mark, nil, "sin marcar (se coloca al saltar o al entrar después)")
	eq((run("MINIMAL", nil)), 1, "con estilo elegido: coloca")
	eq((run(nil, 1)), 1, "con el instalador saltado: coloca")
end)

test("plantillas: lo que la plantilla no coloca sigue en B donde estaba en A", function()
	local HUI, G = new()
	healerPanels(G)
	G.add("databar", 300, 20)
	local A, B = HUI.db.layouts.A, HUI.db.layouts.B
	A.positions.databar = { "TOP", "TOP", 111, -5 }
	B.positions.databar = { "TOP", "TOP", 999, -999 }
	HUI:ApplyRoleTemplates("HEAL")
	eq(B.positions.databar[3], 111, "como en A")
	eq(B.positions.databar == A.positions.databar, false, "copia, no la misma tabla")
	B.positions.databar[3] = 1
	eq(A.positions.databar[3], 111, "A aparte")
end)

test("plantillas: vigor y botón extra suben sobre los Cooldowns del Modo Edición", function()
	local HUI, G = new()
	healerPanels(G)
	G.add("extra", 60, 60) G.add("skyriding", 200, 20)
	function HUI:EditModeSyncOn() return true end
	function HUI:EditModeTargets() return { top = 700 } end
	function HUI:SyncEditModeLayout() end
	HUI:ApplyRoleTemplate("DPS")
	for _, k in ipairs({ "extra", "skyriding" }) do
		local _, b = HUI:ScreenRect(HUI.movables[k])
		eq(b >= 700, true, k)
	end
end)

test("plantillas: el Sanador agranda la banda como el grupo", function()
	local HUI, G = new()
	healerPanels(G)
	HUI:ApplyRoleTemplates("HEAL")
	eq(HUI.db.layouts.B.scales.raid20, 1.4, "banda de 20")
	eq(HUI.db.layouts.B.scales.raid40, nil, "sin panel de 40 no se inventa")
	eq(HUI.db.layouts.A.scales.raid20, nil, "A sin tocar")
	G.add("raid40", 600, 160)
	HUI:ApplyRoleTemplates("HEAL")
	eq(HUI.db.layouts.B.scales.raid40, 1.4, "banda de 40")
end)
