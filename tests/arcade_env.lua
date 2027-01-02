-- Los minijuegos en un WoW de mentira, para grifo_spec y arcade_spec.
-- → AR, entorno, ns, tick(dt), press(tecla), release(tecla)
local stub = ...
local function arcade(opts)
	opts = opts or {}
	local env = setmetatable({}, { __index = _G })
	env._G, env.now, env.cursor, env.down = env, 100, { 0, 0 }, {}
	env.CreateFrame = function(...)
		local f = stub.CreateFrame(...)
		f.huiBorder = false
		if f.kind == "Frame" then env.ev = f end -- el último que se crea es el de los eventos
		f.GetLeft = function(s) return s.leftV or 0 end
		f.GetTop = function(s) return s.topV or 0 end
		f.GetCenter = function() return 500, 500 end
		f.GetEffectiveScale = function(s) return s.scaleV or 1 end
		f.SetPropagateKeyboardInput = function(s, v) s.propagate = v end
		return f
	end
	env.hooksecurefunc = function() end
	env.InCombatLockdown = function() return false end
	env.IsControlKeyDown = function() return false end
	env.IsKeyDown = function(k) return env.down[k] or false end
	env.GetCurrentKeyBoardFocus = function() return env.typing end
	env.GetCursorPosition = function() return env.cursor[1], env.cursor[2] end
	env.GetPhysicalScreenSize = function() return 2560, opts.height or 1440 end
	env.GetTime = function() return env.now end
	env.UnitOnTaxi = function() return false end
	env.C_Timer = stub.timers()
	env.C_Timer.NewTicker = function() end
	env.UIParent = stub.CreateFrame("Frame")
	local col = setmetatable({}, { __index = function() return { 0.5, 0.5, 0.5, 1 } end })
	local HUI = { db = { style = {}, arcade = opts.db }, media = { path = "P\\", white = "W" }, colors = col }
	local none = function() end
	for _, k in ipairs({ "CreateBackground", "CreateBorder", "SafeRegister", "Print" }) do HUI[k] = none end
	HUI.sounds = {}
	function HUI:Sound(n) self.sounds[#self.sounds + 1] = n end
	function HUI:RegisterCommand(_, _, fn) self.cmd = fn end
	function HUI:CreateText(p) return p:CreateFontString() end
	function HUI:CreatePanel(_, p, o) local f = env.CreateFrame("Frame", nil, p) f:SetSize(o.width, o.height) return f end
	local AR
	function HUI:NewModule() AR = {} return AR end
	function HUI:GetModule() return AR end
	HUI.modules = setmetatable({}, { __index = function() return AR end })
	local ns = { HUI = HUI, L = setmetatable({}, { __index = function(_, k) return k end }) }
	for _, p in ipairs({ "Arcade", "GrifoArt", "ArcadeArt", "ArcadeScreen", "ArcadePool", "SerpienteCore", "Serpiente", "PilaCore", "Pila", "GrifoCore", "Grifo" }) do
		local chunk = assert(loadfile(stub.root .. "Modules/" .. p .. ".lua"))
		setfenv(chunk, env)
		chunk("Enso", ns)
	end
	AR:Enable()
	AR.frame:Show()
	AR.frame.scripts.OnShow(AR.frame)
	local function tick(dt) env.now = env.now + (dt or 1 / 60) AR.frame.scripts.OnUpdate(AR.frame, dt or 1 / 60) end
	local function press(k) env.down[k] = true AR.frame.scripts.OnKeyDown(AR.frame, k) end
	local function release(k) env.down[k] = nil AR.frame.scripts.OnKeyUp(AR.frame, k) end
	env.HUI = HUI
	return AR, env, ns, tick, press, release
end

return arcade
