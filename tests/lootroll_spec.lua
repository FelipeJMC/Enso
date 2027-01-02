local T = ...
local stub, test, eq = T.stub, T.test, T.eq

---------------------------------------------------------------------------
-- Tiradas de grupo (Modules/LootRoll.lua) con las ventanas de Blizzard: cada
-- una se apunta en un contenedor CENTRADO que recibe el ratón y crece con cada
-- tirada; la ventana se borra de él sola, al cancelarse la tirada, y solo si
-- sigue abierta. Si se cierra a la fuerza, el contenedor crece sin fin.
---------------------------------------------------------------------------
local function new()
	local env = setmetatable({}, { __index = _G })
	env._G, env.unpack = env, unpack
	local ns, HUI = stub.new({})
	local function frame(parent)
		local f = stub.frame("Frame", parent)
		f.mouse, f.events = true, {}
		f.EnableMouse = function(s, v) s.mouse = v end
		f.RegisterEvent = function(s, e) s.events[e] = true end
		f.UnregisterEvent = function(s, e) s.events[e] = nil end
		f.UnregisterAllEvents = function(s) s.events = {} end
		f.GetChildren = function(s) return unpack(s.kids or {}) end
		f.shown = false
		f.Show = function(s) if not s.shown then s.shown = true if s.scripts.OnShow then s.scripts.OnShow(s) end end end
		f.Hide = function(s) if s.shown then s.shown = false if s.scripts.OnHide then s.scripts.OnHide(s) end end end
		return f
	end
	local B = { box = frame(), rolls = {}, wins = {} }
	env.GroupLootContainer, env.NUM_GROUP_LOOT_FRAMES = B.box, nil
	local function size()
		local top = 0
		for i in pairs(B.rolls) do top = math.max(top, i) end
		B.box:SetHeight(100 * top)
		B.box:SetShown(top > 0)
	end
	for i = 1, 4 do
		local w = frame()
		w.kids = { frame(w) }
		w.kids[1].kids = { frame(w.kids[1]) }
		w:SetScript("OnShow", function(s) s.events.CANCEL_LOOT_ROLL = true end)
		w:SetScript("OnHide", function(s) s.events.CANCEL_LOOT_ROLL = nil end)
		B.wins[i], env["GroupLootFrame" .. i] = w, w
	end
	function B.start(id)
		for _, w in ipairs(B.wins) do
			if not w:IsShown() then
				w.rollID = id
				local n = 1
				while B.rolls[n] do n = n + 1 end
				B.rolls[n] = w
				size()
				w:Show()
				return
			end
		end
	end
	function B.cancel(id)
		for _, w in ipairs(B.wins) do
			if w.rollID == id and w.events.CANCEL_LOOT_ROLL and w:IsShown() then
				for i, o in pairs(B.rolls) do if o == w then B.rolls[i] = nil end end
				w:Hide()
				size()
			end
		end
	end
	local made = {}
	env.CreateFrame = function(k, _, p) local f = stub.frame(k, p) made[#made + 1] = f return f end
	env.UIParent = stub.frame("Frame")
	env.GetLootRollItemInfo = function() return "tex", "Objeto", 1, 2, false, true, true, false end
	env.GetLootRollTimeLeft = function() return 60 end
	env.ITEM_QUALITY_COLORS, env.GameTooltip = {}, stub.frame("Frame")
	env.GameTooltip.IsOwned = function() return false end
	HUI.db, HUI.media = { locked = true }, {}
	HUI.colors = setmetatable({}, { __index = function() return { 1, 1, 1, 1 } end })
	HUI.modules = {}
	function HUI:NewModule(n) local m = {} self.modules[n] = m return m end
	function HUI:CreateText(p) return p:CreateFontString() end
	function HUI:CreatePanel() return stub.frame("Frame") end
	setmetatable(HUI, { __index = function(_, k) if type(k) == "string" and k:match("^%u%l") then return function() end end end })
	local chunk = assert(loadfile(stub.root .. "Modules/LootRoll.lua"))
	setfenv(chunk, env)
	chunk("Enso", ns)
	local LR = HUI.modules.LootRoll
	LR:Enable()
	function B.event(e, id) LR.ev.scripts.OnEvent(LR.ev, e, id, 60) end
	return B, LR
end

test("tiradas: el contenedor invisible de Blizzard no tapa el centro ni crece sin fin", function()
	local B, LR = new()
	for id = 1, 15 do
		B.start(id) B.event("START_LOOT_ROLL", id)
		eq(B.box:GetHeight(), 100, "una tirada abierta, un hueco (" .. id .. ")")
		eq(LR.frame:IsShown(), true, "la nuestra se ve")
		B.cancel(id) B.event("CANCEL_LOOT_ROLL", id)
		eq(B.box:IsShown(), false, "sin tiradas, sin contenedor")
		eq(LR.frame:IsShown(), false, "ni la nuestra")
	end
	eq(B.box.mouse, false, "y nunca recibe el ratón")
end)
test("tiradas: las ventanas de Blizzard no se ven ni reciben clics, tampoco sus botones", function()
	local B = new()
	B.start(1) B.start(2)
	for i = 1, 2 do
		local w = B.wins[i]
		eq(w:IsShown(), true, "abierta para Blizzard") eq(w:GetAlpha(), 0, "invisible")
		eq(w.mouse, false, "ventana") eq(w.kids[1].mouse, false, "hijo") eq(w.kids[1].kids[1].mouse, false, "botón")
	end
	B.cancel(1)
	eq(B.box:IsShown(), true, "queda la otra")
	B.cancel(2)
	eq(B.box:IsShown(), false, "vacío")
end)
