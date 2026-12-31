local T = ...
local stub, test, eq = T.stub, T.test, T.eq

---------------------------------------------------------------------------
-- Placas de nombre: Modules/PlateCore.lua (lógica pura)
---------------------------------------------------------------------------
local CLASS = { MAGE = { r = 0.25, g = 0.78, b = 0.92 }, WARRIOR = { r = 0.78, g = 0.61, b = 0.43 } }
local core = setmetatable({ RAID_CLASS_COLORS = CLASS }, { __index = _G })
core._G = core
local cns = { L = setmetatable({}, { __index = function(_, k) return k end }) }
local function loadIn(env, ns, path)
	local chunk = assert(loadfile(stub.root .. path))
	setfenv(chunk, env)
	chunk("Enso", ns)
end
loadIn(core, cns, "Modules/PlateCore.lua")
local PC = cns.PlateCore

local function same(a, b)
	return type(a) == "table" and type(b) == "table" and a[1] == b[1] and a[2] == b[2] and a[3] == b[3]
end

test("placas: cada opción de la lista tiene valor de serie válido en los dos estilos y los cuatro tipos", function()
	for _, look in ipairs({ "MINIMAL", "ALEGRE" }) do
		for _, ut in ipairs(PC.UTYPES) do
			for _, part in ipairs(PC.PARTS) do
				for _, o in ipairs(PC.SCHEMA[part]) do
					local what = table.concat({ look, ut, part, o.key }, ".")
					local v = PC.Preset(look, ut, part, o.key)
					eq(v ~= nil, true, what)
					eq(PC.Valid(o, v) ~= nil, true, what .. " dentro de sus límites")
				end
			end
		end
	end
end)
test("placas: medidas aprobadas", function()
	eq(PC.Preset("MINIMAL", "ENEMY_NPC", "health", "w"), 162, "ZEN ancho")
	eq(PC.Preset("MINIMAL", "ENEMY_NPC", "health", "h"), 9, "ZEN alto")
	eq(PC.Preset("ALEGRE", "ENEMY_NPC", "health", "w"), 150, "POP ancho")
	eq(PC.Preset("ALEGRE", "ENEMY_NPC", "health", "h"), 15, "POP alto")
	eq(PC.Preset("ALEGRE", "ENEMY_NPC", "level", "circle"), true, "POP círculo")
	eq(PC.Preset("MINIMAL", "FRIEND_PLAYER", "health", "show"), false, "aliado: solo nombre")
	eq(PC.Look("ESTELAR"), "MINIMAL", "congelados = ZEN")
end)
test("placas: el cambio del usuario va aparte y volver al de serie lo borra", function()
	local s = {}
	PC.Set(s, "MINIMAL", "ENEMY_NPC", "health", "w", 200)
	eq(PC.Get(s, "MINIMAL", "ENEMY_NPC", "health", "w"), 200, "cambiado")
	eq(PC.Get(s, "ALEGRE", "ENEMY_NPC", "health", "w"), 150, "POP no se toca")
	eq(PC.Preset("MINIMAL", "ENEMY_NPC", "health", "w"), 162, "el de serie no cambia")
	PC.Set(s, "MINIMAL", "ENEMY_NPC", "health", "w", 162)
	eq(next(s), nil, "sin restos")
	PC.Set(s, "MINIMAL", "ENEMY_NPC", "cc", "borderColor", { 1, 0, 0 })
	eq(same(PC.Get(s, "MINIMAL", "ENEMY_NPC", "cc", "borderColor"), { 1, 0, 0 }), true, "color")
	local d = PC.Preset("MINIMAL", "ENEMY_NPC", "cc", "borderColor")
	PC.Set(s, "MINIMAL", "ENEMY_NPC", "cc", "borderColor", { d[1], d[2], d[3] })
	eq(next(s), nil, "el mismo color, sin restos")
end)
test("placas: configuración dañada o desconocida = la de serie", function()
	local s = { MINIMAL = { ENEMY_NPC = { health = { w = "ancho", h = 999, nuevo = 1, borderColor = { 1 }, texture = "XX" },
		pieza9 = { x = 1 }, name = 5 } } }
	local function G(p, k) return PC.Get(s, "MINIMAL", "ENEMY_NPC", p, k) end
	eq(G("health", "w"), 162, "tipo equivocado")
	eq(G("health", "h"), 40, "fuera de rango: al límite")
	eq(G("name", "size"), 1, "pieza dañada")
	eq(G("health", "borderColor"), PC.Preset("MINIMAL", "ENEMY_NPC", "health", "borderColor"), "color a medias")
	eq(G("health", "texture"), PC.Preset("MINIMAL", "ENEMY_NPC", "health", "texture"), "opción que no existe")
	eq(PC.Get("roto", "MINIMAL", "ENEMY_NPC", "health", "w"), 162, "todo dañado")
	eq(PC.Get({ MINIMAL = 3 }, "MINIMAL", "ENEMY_NPC", "health", "w"), 162, "estilo dañado")
	PC.Set(s, "MINIMAL", "ENEMY_NPC", "name", "size", 2)
	eq(G("name", "size"), 2, "se puede volver a guardar encima")
end)
test("placas: copiar y restablecer", function()
	local s = {}
	PC.Set(s, "MINIMAL", "ENEMY_NPC", "health", "h", 20)
	PC.Copy(s, "MINIMAL", "ENEMY_NPC", "FRIEND_NPC")
	eq(PC.Get(s, "MINIMAL", "FRIEND_NPC", "health", "h"), 20, "copiado")
	eq(PC.Get(s, "MINIMAL", "FRIEND_NPC", "health", "show"), true, "también lo de serie que era distinto")
	PC.Reset(s, "MINIMAL", "ENEMY_NPC", "health")
	eq(PC.Get(s, "MINIMAL", "ENEMY_NPC", "health", "h"), 9, "pieza")
	eq(PC.Get(s, "MINIMAL", "FRIEND_NPC", "health", "h"), 20, "el otro tipo sigue")
	PC.Reset(s, "MINIMAL")
	eq(next(s), nil, "todo")
	PC.Reset(s, "MINIMAL", "ENEMY_NPC", "health") -- nada guardado: sin error
end)

test("placas: amenaza de tanque, de no tanque y a solas", function()
	eq(PC.Threat(3, true, true), "HAS", "la tiene")
	eq(PC.Threat(2, true, true), "LOSING", "se le escapa")
	eq(PC.Threat(0, true, true), "LOST", "perdida")
	eq(PC.Threat(nil, true, true), "LOST", "sin amenaza")
	eq(PC.Threat(1, false, true), "LOSING", "a punto de quitarla")
	eq(PC.Threat(3, false, true), "LOST", "le ataca a él")
	eq(PC.Threat(0, false, true), nil, "normal")
	eq(PC.Threat(3, true, false), nil, "solo: sin colores")
end)
test("placas: prioridad del color de la barra", function()
	local K = PC.COLORS
	eq(PC.BarColor({ reaction = 2, tapped = true, threat = "HAS" }, "AUTO"), K.TAPPED, "reclamado manda")
	eq(PC.BarColor({ reaction = 2, threat = "HAS" }, "AUTO"), K.HAS, "amenaza")
	eq(PC.BarColor({ reaction = 2, gray = true }, "AUTO"), K.TAPPED, "sin experiencia")
	eq(PC.BarColor({ reaction = 4 }, "AUTO"), K.NEUTRAL, "neutral")
	eq(PC.BarColor({ friend = true, reaction = 5 }, "AUTO"), K.FRIEND, "aliado")
	eq(PC.BarColor({}, "AUTO"), K.HOSTILE, "sin dato")
	eq(PC.BarColor({ player = true, class = "MAGE" }, "AUTO")[1], CLASS.MAGE.r, "clase")
	eq(PC.BarColor({ player = true, class = "NOEXISTE" }, "AUTO"), K.HOSTILE, "clase desconocida")
	eq(PC.BarColor({ player = true, class = "MAGE" }, "REACTION"), K.HOSTILE, "por reacción")
	local mine = { 0, 0, 1 }
	eq(PC.BarColor({ tapped = true }, "CUSTOM", mine), mine, "color propio")
end)
test("placas: papel del enemigo, y qué color manda", function()
	eq(PC.Role({ rank = "boss" }), "CHIEF", "jefe")
	eq(PC.Role({ rank = "elite", lieutenant = true, power = 0 }), "CHIEF", "teniente, aunque lance")
	eq(PC.Role({ rank = "elite", dungeon = true, level = 91, me = 90 }), "CHIEF", "un nivel por encima en mazmorra")
	eq(PC.Role({ rank = "elite", dungeon = false, level = 91, me = 90 }), nil, "fuera de ella no dice nada")
	eq(PC.Role({ rank = "elite", dungeon = true, level = 90, me = 90, power = 0 }), "CASTER", "maná")
	eq(PC.Role({ dungeon = true, power = 1 }), nil, "el resto") eq(PC.Role({}), nil, "sin datos")
	local K, blue = PC.COLORS, { 0, 0, 1 }
	eq(PC.BarColor({ reaction = 2, role = blue }, "AUTO"), blue, "su papel")
	eq(PC.BarColor({ reaction = 2, role = blue, threat = "HAS" }, "AUTO"), blue, "tanque y la tiene: sigue su papel")
	eq(PC.BarColor({ reaction = 2, role = blue, threat = "LOST" }, "AUTO"), K.LOST, "perdida: manda la amenaza")
	eq(PC.BarColor({ reaction = 2, role = blue, tapped = true }, "AUTO"), K.TAPPED, "reclamado")
	eq(PC.BarColor({ reaction = 2, role = blue }, "REACTION"), K.HOSTILE, "por reacción")
	eq(PC.BarColor({ reaction = 2, role = blue, threat = "HAS" }, "REACTION"), K.HAS, "por reacción, con amenaza")
end)
test("placas: rango y otros addons de placas", function()
	eq(PC.RankColor("rareelite"), PC.COLORS.SILVER, "raro élite")
	eq(PC.RankColor("rare"), PC.COLORS.SILVER, "raro")
	eq(PC.RankColor("elite"), PC.COLORS.GOLD, "élite")
	eq(PC.RankColor("boss"), PC.COLORS.BOSS, "jefe")
	eq(PC.RankColor(nil), nil, "normal")
	eq(PC.OtherPlates(function(n) return n == "MFNameplates" end), "MF Nameplates", "MF")
	eq(PC.OtherPlates(function(n) return n == "ElvUI" end, false), nil, "ElvUI sin placas")
	eq(PC.OtherPlates(function(n) return n == "ElvUI" end, true), "ElvUI", "ElvUI con placas")
	eq(PC.OtherPlates(function() return false end), nil, "ninguno")
end)

---------------------------------------------------------------------------
-- Entorno con juego falso: PlateBase, PlateParts y el módulo Plates.
-- G.units[token] = datos; G.cvars; G.fire(evento, ...); G.combat(bool)
---------------------------------------------------------------------------
local FILES = { "Modules/PlateCore.lua", "Modules/PlateBase.lua", "Modules/PlateParts.lua", "Modules/Plates.lua" }
local function game(opts)
	opts = opts or {}
	local G = { units = {}, cvars = opts.cvars or {}, inCombat = false, printed = {}, errors = {}, plates = {}, frames = {}, sizes = {} }
	local env = setmetatable({}, { __index = _G })
	env._G = env
	env.RAID_CLASS_COLORS = CLASS
	env.issecretvalue = stub.issecret
	env.InCombatLockdown = function() return G.inCombat end
	env.hooksecurefunc = stub.hooksecurefunc
	env.unpack = unpack
	env.wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
	env.CreateFrame = function(kind, name, parent)
		local f = stub.CreateFrame(kind, name, parent)
		G.frames[#G.frames + 1] = f
		return f
	end
	env.CreateColor = function(r, g, b, a) return { r = r, g = g, b = b, a = a, GetRGBA = function() return r, g, b, a end } end
	env.GetCVar = function(k) return G.cvars[k] end
	env.SetCVar = function(k, v)
		assert(not G.inCombat, "SetCVar en combate")
		G.cvars[k] = tostring(v)
	end
	env.geterrorhandler = function() return function(e) G.errors[#G.errors + 1] = e end end
	env.GetTime = function() return 0 end
	G.timers = stub.timers()
	env.C_Timer = { After = G.timers.After, NewTicker = function(_, fn) G.tick = fn end }
	env.UIParent = stub.frame("Frame")
	-- Unidades
	local function U(field, default)
		return function(u)
			local d = G.units[u]
			if not d then return nil end
			if d[field] == nil then return default end
			return d[field]
		end
	end
	env.UnitExists = function(u) return G.units[u] ~= nil end
	env.UnitName = U("name", "?")
	env.UnitLevel = U("level", 10)
	env.UnitIsPlayer = U("player", false)
	env.UnitClassification = U("classification", "normal")
	env.UnitClass = function(u) local d = G.units[u] return d and d.class, d and d.class end
	env.UnitHealth, env.UnitHealthMax = U("health", 100), U("healthMax", 100)
	env.UnitCreatureType = U("ctype", "Beast")
	env.UnitVehicleSeatCount = U("seats", 0)
	env.UnitIsGameObject = U("gameObject", false)
	env.UnitNameplateShowsWidgetsOnly = U("widgetsOnly", false)
	env.UnitIsTapDenied = U("tapped", false)
	env.UnitAffectingCombat = U("combat", false)
	env.UnitReaction = function(u) local d = G.units[u] return d and (d.reaction or 2) end
	env.UnitCanAttack = function(_, u) local d = G.units[u] return d and not d.friend and not d.gameObject or false end
	env.UnitIsFriend = function(_, u) local d = G.units[u] return d and d.friend or false end
	env.UnitIsUnit = function(a, b)
		if b == "target" then a, b = b, a end
		if a == "target" then return G.target == b end
		return a == b
	end
	env.GetGuildInfo = U("guild")
	env.UnitGUID = U("guid")
	env.GetQuestGreenRange = false
	env.UnitIsTrivial = false
	env.UnitGroupRolesAssigned = function() return G.role or "NONE" end
	env.IsInGroup = function() return G.grouped or false end
	env.GetSpecialization = false
	env.IsInInstance = function() return G.instance ~= nil, G.instance or "none" end
	env.IsPlayerAtEffectiveMaxLevel = function() return true end
	env.UnitEffectiveLevel = function(u) if u == "player" then return 10 end return G.units[u] and (G.units[u].level or 10) end
	env.UnitPowerType = U("power", 1)
	env.UnitIsLieutenant, env.UnitIsBossMob = U("lieutenant", false), false
	env.UnitHealthPercent = false
	env.C_CurveUtil = false
	env.AbbreviateNumbers = tostring
	env.C_Texture = { GetAtlasInfo = function() return {} end }
	env.C_SpellBook, env.C_Spell = false, false
	env.C_NamePlate = {
		GetNamePlateForUnit = function(u) return G.plates[u] end,
		SetNamePlateSize = function(w, h)
			assert(not G.inCombat, "tamaño en combate")
			G.sizes[#G.sizes + 1] = { w, h }
		end,
	}
	env.Mixin = function(t, ...) for i = 1, select("#", ...) do for k, v in pairs((select(i, ...))) do t[k] = v end end return t end
	env.Enum = { TooltipDataLineType = { QuestObjective = 8 } }
	-- cast = { nombre, no interrumpible, canalizado, id }
	env.UnitCastingInfo = function(u)
		local c = G.units[u] and G.units[u].cast
		if c and not c[3] then return c[1], nil, "tex", 0, 2000, nil, nil, c[2], c[4] end
	end
	env.UnitChannelInfo = function(u)
		local c = G.units[u] and G.units[u].cast
		if c and c[3] then return c[1], nil, "tex", 0, 2000, nil, c[2], c[4] end
	end
	env.UnitCastingDuration, env.UnitChannelDuration, env.UnitEmpoweredChannelDuration = false, false, false
	env.UnitThreatSituation = function(_, u) return G.units[u] and G.units[u].threat end
	env.UnitPlayerOrPetInParty = U("inGroup", false)
	env.UnitPlayerOrPetInRaid = U("inGroup", false)
	env.GetRaidTargetIndex = U("mark")
	env.SetRaidTargetIconTexture = function(t, i) t.markIndex = i end
	env.UnitFactionGroup = U("faction")
	env.C_TooltipInfo = { GetUnit = function(u)
		local q = G.units[u] and G.units[u].quest
		return { lines = q and { { type = 8, leftText = q } } or {} }
	end }
	env.AuraUtil = { AuraFilters = { CrowdControl = "CROWD_CONTROL", Dispel = "RAID_PLAYER_DISPELLABLE" } }
	env.C_Secrets = { ShouldAurasBeSecret = function() return G.secretAuras or false end }
	env.C_AddOns = { IsAddOnLoaded = function(n) return (opts.loaded or {})[n] or false end }
	env.ElvUI = nil

	local ns, HUI = stub.new({ look = opts.look or "MINIMAL", IS_FOREVER = opts.forever })
	HUI.db.plates = opts.db or { enabled = true, scale = 1, looks = {} }
	HUI.colors = { bg = { 0, 0, 0 }, bgHi = { 0.1, 0.1, 0.1 }, ledOff = { 0.3, 0.3, 0.3 }, text = { 1, 1, 1 }, dim = { 0.6, 0.6, 0.6 }, accent = { 1, 0, 0 }, border = { 0, 0, 0 } }
	HUI.media = { white = "white", path = "P\\", circleMask = "cm" }
	HUI.FONTS = { { key = "BARLOW", bold = "barlow" }, { key = "NUNITO", bold = "nunito" } }
	HUI.modules, HUI.commands = {}, {}
	function HUI:NewModule(n) local m = { name = n } self.modules[n] = m return m end
	function HUI:FontByKey(k) for _, f in ipairs(self.FONTS) do if f.key == k then return f end end return self.FONTS[1] end
	function HUI:BarTexFile(k) return "tex-" .. tostring(k) end
	function HUI:SafeRegister(f, ...) for i = 1, select("#", ...) do f:RegisterEvent((select(i, ...))) end end
	function HUI:Print(m) G.printed[#G.printed + 1] = m end
	function HUI:RegisterCommand(n, _, fn) self.commands[n] = fn end
	function HUI:AttachPrediction(hp) hp.huiPrediction = { heal = stub.frame("StatusBar", hp), absorb = stub.frame("StatusBar", hp) } end
	function HUI:UpdatePrediction() end
	function HUI:GetClassification(u)
		local d = G.units[u]
		local c = d and d.classification
		if c == "worldboss" then c = "boss" end
		return ({ boss = 1, elite = 1, rare = 1, rareelite = 1 })[c or ""] and { key = c } or nil
	end
	function HUI:SetRankIcon(tex, key, flip)
		tex.rank, tex.flip = key, flip
		return ({ boss = 32, elite = 26, rareelite = 26, rare = 22 })[key]
	end
	function HUI:CreateIcon(parent) return parent:CreateTexture() end
	-- Contenedor de auras del juego: anota lo que se le pide
	G.containers, G.rows = {}, {}
	function HUI:CreateAuraContainer(parent, o)
		if opts.noContainer then return nil end
		local c = stub.frame("Frame", parent)
		c.o, c.log = o, {}
		c.SetEnabled = function(_, v) c.log[#c.log + 1] = v and "on" or "off" end
		c.SetUnit = function(_, u) c.log[#c.log + 1] = u end
		G.containers[#G.containers + 1] = c
		return c
	end
	function HUI:SetAuraFilter(c, flt) c.o.filter = flt end
	function HUI:CreateAuraRow(parent, o)
		local r = stub.frame("Frame", parent)
		r.o, r.filter = o, o.filter
		function r:Update(u) self.unit = u end
		function r:Clear() self.unit = nil end
		G.rows[#G.rows + 1] = r
		return r
	end
	G.env, G.ns, G.HUI = env, ns, HUI
	loadIn(env, ns, "CastBar.lua")
	for i = 1, opts.files or #FILES do loadIn(env, ns, FILES[i]) end

	function G.fire(event, ...)
		for _, f in ipairs(G.frames) do
			if f.events and f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
		end
	end
	function G.combat(v)
		G.inCombat = v
		G.fire(v and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
	end
	-- Placa de Blizzard con su marco, sus widgets y su barra
	function G.newPlate(o)
		o = o or {}
		local p = stub.frame("Frame")
		local uf = stub.frame("Frame", p)
		uf.IsProtected = function() return o.protected or false end
		uf:RegisterEvent("UNIT_HEALTH")
		uf.castBar = stub.frame("StatusBar", uf)
		uf.castBar:RegisterEvent("UNIT_SPELLCAST_START")
		uf.WidgetContainer = stub.frame("Frame", uf)
		uf.WidgetContainer:SetPoint("TOP", uf, "BOTTOM", 0, -2)
		uf.HealthBarsContainer = stub.frame("Frame", uf)
		uf.SoftTargetFrame = stub.frame("Frame", uf)
		uf.SoftTargetFrame:SetPoint("BOTTOM", uf, "TOP", 0, -8)
		-- Blizzard ancla de nuevo sus piezas cada vez que asigna unidad
		function uf.anchor(y)
			local hc, wc = uf.HealthBarsContainer, uf.WidgetContainer
			hc:ClearAllPoints()
			hc:SetPoint("BOTTOMLEFT", uf, "BOTTOMLEFT", 12, y)
			hc:SetPoint("BOTTOMRIGHT", uf, "BOTTOMRIGHT", -12, y)
			wc:ClearAllPoints()
			wc:SetPoint("BOTTOM", uf, "BOTTOM", 0, y)
		end
		p.UnitFrame = uf
		p.AcquireUnitFrame = function() end
		if o.noHit then p.CanChangeHitTestPoints = false
		else
			p.CanChangeHitTestPoints = function() return true end
			p.SetAllHitTestPoints = function(_, f) p.hit = f end
		end
		if o.noStack then p.SetStackingBoundsFrame = false
		else p.SetStackingBoundsFrame = function(_, f) p.stack = f end end
		return p, stub.frame("Frame", p)
	end
	-- Aparece / desaparece una placa
	function G.add(u, d, o)
		G.units[u] = d or G.units[u]
		G.plates[u] = G.plates[u] or G.newPlate(o)
		G.fire("NAME_PLATE_UNIT_ADDED", u)
		return G.plates[u]
	end
	function G.remove(u) G.fire("NAME_PLATE_UNIT_REMOVED", u) G.units[u] = nil end
	return G
end

---------------------------------------------------------------------------
-- PlateBase
---------------------------------------------------------------------------
local function base(o) local G = game({ files = 2, cvars = o and o.cvars, db = o and o.db }) return G, G.ns.PlateBase end

test("placas: nada de Blizzard queda a la vista, aunque ignore la transparencia", function()
	local G, PB = base()
	local p, f = G.newPlate()
	local uf = p.UnitFrame
	PB.Take(p, f)
	eq(uf:GetParent():IsShown(), false, "guardada en un marco oculto")
	eq(next(uf.events), nil, "sin eventos")
	eq(next(uf.castBar.events), nil, "su barra de lanzamiento tampoco")
	eq(uf.WidgetContainer:GetParent(), f, "los widgets se siguen viendo")
	uf:SetParent(p) -- Blizzard la devuelve al reutilizar la placa
	PB.Take(p, f)
	eq(uf:GetParent():IsShown(), false, "otra vez guardada")
end)
test("placas: el juego cambia el marco de la placa sin avisar: también se guarda", function()
	local G, PB = base()
	local p, f = G.newPlate()
	PB.Take(p, f)
	local other = G.newPlate().UnitFrame
	other:SetParent(p)
	p.UnitFrame = other
	p:AcquireUnitFrame()
	eq(other:GetParent():IsShown(), false, "el nuevo")
end)
test("placas: Give devuelve la de Blizzard completa", function()
	local G, PB = base()
	local p, f = G.newPlate()
	PB.Take(p, f)
	PB.Give(p)
	eq(p.UnitFrame:GetParent(), p, "su sitio")
	eq(p.UnitFrame.WidgetContainer:GetParent(), p.UnitFrame, "sus widgets")
	eq(select(2, p.UnitFrame.WidgetContainer:GetPoint(1)), p.UnitFrame, "donde estaban")
	eq(p.UnitFrame:GetAlpha(), 1, "visible")
	p:AcquireUnitFrame()
	eq(p.UnitFrame:GetParent(), p, "y no se vuelve a guardar sola")
	PB.Give(p) -- dos veces: sin error
end)
test("placas: al devolver una reutilizada queda como la dejó Blizzard, con todos sus anclajes", function()
	local G, PB = base()
	local p, f = G.newPlate()
	local uf = p.UnitFrame
	local hc, wc = uf.HealthBarsContainer, uf.WidgetContainer
	uf.anchor(5)
	PB.Take(p, f) PB.Fit(p, f, 162, 30)
	PB.Give(p)
	eq(hc:GetNumPoints(), 2, "los dos puntos: sin ellos no tiene ancho")
	eq(select(5, hc:GetPoint(2)), 5, "el segundo") eq(select(2, hc:GetPoint(1)), uf, "a su marco")
	-- otra unidad: Blizzard ancla de nuevo antes de que se devuelva
	PB.Take(p, f) PB.Fit(p, f, 162, 30)
	uf.anchor(9)
	PB.Give(p)
	eq(hc:GetNumPoints(), 2, "dos") eq(select(5, hc:GetPoint(1)), 9, "lo nuevo, no lo de antes")
	eq(select(5, wc:GetPoint(1)), 9, "los widgets también") eq(wc:GetParent(), uf, "en su marco")
end)
test("placas: el marco pasa a otra placa: nada queda anclado a la primera", function()
	local G, PB = base()
	local p, f = G.newPlate()
	local q, g = G.newPlate()
	local uf = p.UnitFrame
	uf.anchor(5)
	PB.Take(p, f) PB.Fit(p, f, 162, 30)
	uf:SetParent(q) q.UnitFrame, p.UnitFrame = uf, nil
	PB.Take(q, g) PB.Fit(q, g, 162, 30)
	eq(uf.WidgetContainer:GetParent(), g, "widgets en la nueva")
	uf.WidgetContainer:ClearAllPoints() uf.WidgetContainer:SetPoint("TOP", uf, "BOTTOM", 0, 0)
	PB.Take(q, g)
	eq(select(2, uf.WidgetContainer:GetPoint(1)), g, "y debajo de la nuestra aunque Blizzard los mueva")
	PB.Give(q)
	eq(select(2, uf.HealthBarsContainer:GetPoint(1)), uf, "su anclaje de antes")
	eq(select(5, uf.HealthBarsContainer:GetPoint(1)), 5, "tal cual")
end)
test("placas: el icono de la tecla de interactuar se sigue viendo, encima del nombre", function()
	local G, PB = base()
	local p, f = G.newPlate()
	local st = p.UnitFrame.SoftTargetFrame
	PB.Take(p, f) PB.Fit(p, f, 162, 30)
	eq(st:GetParent(), f, "fuera del marco oculto")
	eq(select(2, st:GetPoint(1)), p.hit, "encima de lo que se ve")
	PB.Give(p)
	eq(st:GetParent(), p.UnitFrame, "devuelto") eq(select(5, st:GetPoint(1)), -8, "a su sitio")
end)
test("placas: al cambiar las opciones de Blizzard se recupera la zona de clic", function()
	local G, PB = base()
	G.env.NamePlateDriverFrame = { UpdateNamePlateOptions = function() end }
	local p, f = G.newPlate()
	local q, g = G.newPlate()
	PB.SetSize(162, 30)
	PB.Take(p, f) PB.Fit(p, f, 162, 30)
	PB.Take(q, g) PB.Fit(q, g, 162, 30) g:Hide()
	local box = p.hit
	p.hit, q.hit = "blizzard", "blizzard"
	p.UnitFrame.anchor(3)
	G.env.NamePlateDriverFrame.UpdateNamePlateOptions()
	eq(p.hit, box, "la nuestra") eq(select(2, p.UnitFrame.HealthBarsContainer:GetPoint(1)), box, "y su contenedor")
	eq(q.hit, "blizzard", "las que no están a la vista, no")
end)
test("placas: si algo pendiente de combate falla, lo demás se hace y se avisa", function()
	local G, PB = base()
	local done = 0
	G.combat(true)
	for i = 1, 6 do PB.OutOfCombat("k" .. i, function() if i == 3 then error("roto") end done = done + 1 end) end
	G.combat(false)
	eq(done, 5, "los otros cinco") eq(#G.errors, 1, "un aviso")
end)
test("placas: un marco protegido en combate no se toca y no da error", function()
	local G, PB = base()
	local p, f = G.newPlate({ protected = true })
	G.combat(true)
	PB.Take(p, f)
	eq(p.UnitFrame:GetParent(), p, "igual")
	G.combat(false)
	eq(p.UnitFrame:GetParent():IsShown(), false, "al salir de combate")
end)
test("placas: zona de clic y de apilado del tamaño de lo que se ve", function()
	local G, PB = base()
	local p, f = G.newPlate()
	PB.Fit(p, f, 162, 30)
	eq(p.hit:GetWidth(), 162, "ancho del clic")
	eq(p.stack:GetHeight(), 30, "alto del apilado")
	local q, g = G.newPlate({ noHit = true, noStack = true })
	PB.Fit(q, g, 162, 30) -- sin esas funciones: sin error
end)
test("placas: los ajustes del juego se guardan y se devuelven", function()
	local G, PB = base({ cvars = { nameplateNotSelectedAlpha = "0.5" } })
	PB.ApplyCVars({ nameplateNotSelectedAlpha = 1, noExiste = 1 })
	eq(G.cvars.nameplateNotSelectedAlpha, "1", "cambiado")
	eq(G.cvars.noExiste, nil, "el que no existe, no se crea")
	PB.ApplyCVars({ nameplateNotSelectedAlpha = 0.9 })
	PB.RestoreCVars()
	eq(G.cvars.nameplateNotSelectedAlpha, "0.5", "el del usuario, no el nuestro")
	eq(G.HUI.db.plates.before, nil, "sin restos")
end)
test("placas: ajustes y tamaño en combate esperan a salir", function()
	local G, PB = base({ cvars = { nameplateMinScale = "0.8" } })
	G.combat(true)
	PB.ApplyCVars({ nameplateMinScale = 1 })
	PB.SetSize(162, 30)
	eq(G.cvars.nameplateMinScale, "0.8", "aún no")
	eq(#G.sizes, 0, "aún no")
	G.combat(false)
	eq(G.cvars.nameplateMinScale, "1", "al salir")
	eq(G.sizes[1][1], 162, "tamaño al salir")
end)
test("placas: objetos y solo widgets", function()
	local G, PB = base()
	G.units.nameplate1 = { widgetsOnly = true }
	G.units.nameplate2 = { gameObject = true }
	G.units.nameplate3 = {}
	G.units.nameplate4 = { friend = true, seats = 1 }
	G.units.nameplate5 = { friend = true }
	eq(PB.IsObject("nameplate1"), true, "widgets")
	eq(PB.IsObject("nameplate2"), true, "objeto")
	eq(PB.IsObject("nameplate3"), false, "bicho")
	eq(PB.IsObject("nameplate4"), true, "silla")
	eq(PB.IsObject("nameplate5"), false, "PNJ aliado")
end)

---------------------------------------------------------------------------
-- PlateParts
---------------------------------------------------------------------------
local function mk(look, ut, d)
	local G = game({ files = 3, look = look })
	local P, core = G.ns.PlateParts, G.ns.PlateCore
	local f = P.Create(stub.frame("Frame"))
	P.Layout(f, look, ut, function(part, key) return core.Get({}, look, ut, part, key) end)
	P.Paint(f, d)
	local function repaint(extra)
		local t = {}
		for k, v in pairs(d) do t[k] = v end
		for k, v in pairs(extra) do t[k] = v end
		P.Paint(f, t)
	end
	return f, repaint, P, core
end
local function anchoredTo(r, point, to, rel)
	for _, p in ipairs(r.points) do if p[1] == point and p[2] == to and p[3] == rel then return true end end
	return false
end

test("placas ZEN: nivel, nombre y % encima; sin círculo; flechas solo en el objetivo", function()
	local f, paint = mk("MINIMAL", "ENEMY_NPC", { name = "Kolkar Centaur", level = "35", pct = 82, health = 82, healthMax = 100 })
	eq(f.P.health:GetHeight(), 9, "alto")
	eq(f.P.health:GetWidth(), 162, "ancho")
	eq(f.hptext:GetText(), "82%", "porcentaje")
	eq(f.name:GetText(), "Kolkar Centaur", "nombre")
	eq(f.lvl:GetText(), "35", "nivel")
	eq(f.circle:IsShown(), false, "sin círculo")
	eq(f.arrowL:IsShown(), false, "no es objetivo")
	paint({ isTarget = true, hasTarget = true })
	eq(f.arrowL:IsShown() and f.arrowR:IsShown(), true, "objetivo")
end)
test("placas POP: nivel en el círculo y sin flechas", function()
	local f, paint = mk("ALEGRE", "ENEMY_NPC", { name = "Kolkar Centaur", level = "35" })
	eq(f.P.health:GetHeight(), 15, "alto")
	eq(f.circle:IsShown(), true, "círculo")
	eq(f.circle:GetFrameLevel() < f.lvl:GetParent():GetFrameLevel(), true, "el número, por delante del círculo")
	paint({ isTarget = true, hasTarget = true })
	eq(f.arrowL:IsShown(), false, "sin flechas")
	eq(same(f.borderColor, { 1, 1, 1 }), true, "borde blanco")
end)
test("placas: rango = dibujo y borde; en el objetivo el borde es blanco y el dibujo sigue", function()
	local f, paint, _, core = mk("MINIMAL", "ENEMY_NPC", { name = "Rok'Alim", level = "??", rank = "boss" })
	eq(same(f.borderColor, core.COLORS.BOSS), true, "borde de jefe")
	eq(f.P.rank:IsShown(), true, "dragón")
	eq(f.rankTex.flip, true, "mira hacia la barra")
	local big = f.P.rank:GetWidth()
	paint({ rank = "boss", isTarget = true, hasTarget = true })
	eq(same(f.borderColor, { 1, 1, 1 }), true, "blanco")
	eq(f.P.rank:IsShown(), true, "sigue")
	paint({ rank = "elite" })
	eq(math.abs(big / f.P.rank:GetWidth() - 1.3) < 0.001, true, "jefe 1,3 veces más grande")
	paint({ rank = false })
	eq(f.P.rank:IsShown(), false, "bicho normal")
	eq(same(f.borderColor, { 0, 0, 0 }), true, "borde normal")
end)
test("placas POP: el rango tiñe el aro del círculo, no la barra", function()
	local f, _, _, core = mk("ALEGRE", "ENEMY_NPC", { name = "Rok'Alim", level = "??", rank = "rareelite" })
	eq(same(f.ringColor, core.COLORS.SILVER), true, "aro plateado")
	eq(same(f.borderColor, { 0, 0, 0 }), true, "barra con su borde negro")
end)
test("placas: aliado = solo nombre y hermandad", function()
	local f = mk("ALEGRE", "FRIEND_PLAYER", { name = "Eldrigan", guild = "Kaer Morhen", classColor = { 0.7, 0.8, 0.4 } })
	eq(f.P.health:IsShown(), false, "sin barra")
	eq(f.guild:GetText(), "<Kaer Morhen>", "hermandad")
	eq(f.guild:IsShown(), true, "a la vista")
	eq(f.circle:IsShown(), false, "sin nivel")
end)
test("placas: los demás al 86 % solo si hay objetivo; lejos al 50 %", function()
	local f, paint = mk("MINIMAL", "ENEMY_NPC", { name = "A" })
	eq(f:GetAlpha(), 1, "sin objetivo")
	paint({ hasTarget = true })
	eq(f:GetAlpha(), 0.86, "otro es el objetivo")
	paint({ hasTarget = true, far = true })
	eq(f:GetAlpha(), 0.5, "lejos")
	paint({ hasTarget = true, far = true, isTarget = true })
	eq(f:GetAlpha(), 1, "tu objetivo siempre entero")
end)
test("placas: el nombre largo termina antes del porcentaje", function()
	local f = mk("MINIMAL", "ENEMY_NPC", { name = "Theramore Practicing Guard", pct = 100 })
	eq(anchoredTo(f.name, "BOTTOMRIGHT", f.hptext, "BOTTOMLEFT"), true, "tope")
	eq(f.name.wordWrap, false, "una línea")
end)
test("placas: datos secretos sin error", function()
	local f, _, P = mk("MINIMAL", "ENEMY_NPC", { name = "A" })
	local s = stub.secret()
	P.SetHealth(f, s, s, s, s)
	eq(rawequal(f.hp:GetValue(), s), true, "tal cual al juego")
	P.Paint(f, { name = s, level = s })
	eq(rawequal(f.name:GetText(), s), true, "nombre tal cual")
end)
test("placas: cambiar de diseño sobre la misma placa no deja piezas del otro", function()
	local f, _, P, core = mk("ALEGRE", "ENEMY_NPC", { name = "A", level = "5" })
	P.Layout(f, "MINIMAL", "FRIEND_NPC", function(part, key) return core.Get({}, "MINIMAL", "FRIEND_NPC", part, key) end)
	P.Paint(f, { name = "Tabernera", level = "5", rank = "elite" })
	eq(f.circle:IsShown(), false, "círculo")
	eq(f.P.health:IsShown(), false, "barra")
	eq(f.P.rank:IsShown(), false, "dragón")
	eq(f.bounds[1] > 0 and f.bounds[2] > 0, true, "zona de clic")
end)

---------------------------------------------------------------------------
-- Módulo Plates
---------------------------------------------------------------------------
-- Como al entrar al juego: Core llama a Enable si está encendido y luego
-- llega PLAYER_LOGIN a los demás marcos
local function boot(o)
	o = o or {}
	local G = game(o)
	G.PL = G.HUI.modules.Plates
	if G.HUI.db.plates.enabled then G.PL:Enable() end
	G.fire("PLAYER_LOGIN")
	return G, G.PL
end
local function listens(G, event)
	for _, f in ipairs(G.frames) do if f.events and f.events[event] then return true end end
	return false
end
local OFF = function(extra)
	local d = { enabled = false, scale = 1, looks = {} }
	for k, v in pairs(extra or {}) do d[k] = v end
	return d
end

test("placas: aparece, se reutiliza para otro bicho y no arrastra nada", function()
	local G, PL = boot()
	G.add("nameplate1", { name = "Rok'Alim", level = -1, classification = "worldboss" })
	local f = PL.active.nameplate1
	eq(f.P.rank:IsShown(), true, "jefe")
	eq(f.lvl:GetText(), "??", "nivel oculto")
	eq(G.plates.nameplate1.UnitFrame:GetParent():IsShown(), false, "la de Blizzard, guardada")
	G.remove("nameplate1")
	eq(PL.active.nameplate1, nil, "fuera")
	eq(f:IsShown(), false, "oculta")
	G.add("nameplate1", { name = "Jabalí", level = 5 })
	f = PL.active.nameplate1
	eq(f:IsShown(), true, "visible")
	eq(f.P.rank:IsShown(), false, "sin dragón")
	eq(f.name:GetText(), "Jabalí", "nombre")
	eq(same(f.borderColor, { 0, 0, 0 }), true, "borde normal")
end)
test("placas: tamaño general dañado = el normal; fuera de límites = al límite", function()
	for bad, want in pairs({ abc = 1, [0] = 0.6, [-1] = 0.6, [50] = 2 }) do
		local G, PL = boot({ db = { enabled = true, scale = bad, looks = {} } })
		G.add("nameplate1", { name = "A" })
		eq(PL.active.nameplate1:GetScale(), want, "escala " .. tostring(bad))
		local w = G.ns.PlateParts.Bounds("MINIMAL", function(part, key) return PL:Get("ENEMY_NPC", part, key) end)
		eq(G.sizes[#G.sizes][1], w * want, "sitio reservado " .. tostring(bad))
		eq(PC.QuickGet({ scale = bad }, "MINIMAL", "scale"), want, "en la página")
		eq(G.errors[1], nil, "sin errores")
	end
end)
test("placas: si falla el diseño, los eventos siguientes no dan más errores", function()
	local G, PL = boot()
	G.ns.PlateParts.Layout = function() error("diseño roto") end
	G.add("nameplate1", { name = "A" })
	local n = #G.errors
	eq(n > 0, true, "avisado")
	for _, e in ipairs({ "UNIT_SPELLCAST_START", "UNIT_AURA", "UNIT_HEALTH", "UNIT_TARGET" }) do G.fire(e, "nameplate1") end
	G.fire("PLAYER_TARGET_CHANGED")
	G.remove("nameplate1")
	eq(PL.active.nameplate1, nil, "y se va bien")
end)
-- El secreto de mentira es una tabla: no puede fallar al preguntar si es
-- verdadero, y el del juego sí. Se mira el código
test("placas: la marca de banda, que puede ser secreta, no se usa como condición", function()
	local src = assert(io.open(stub.root .. "Modules/Plates.lua")):read("*a")
	local body = src:match("local function Mark%b()(.-)\nend")
	eq(body ~= nil, true, "se encuentra")
	eq(body:find("%f[%w]i%s+or%f[%W]") or body:find("and%s+i%f[%W]") or body:find("if%s+i%f[%W]"), nil, "sin condiciones con ella")
end)
test("placas: si una pieza falla, las demás se pintan y se avisa una vez", function()
	local G, PL = boot()
	table.insert(PL.PAINTERS, 1, { "rota", function() error("x") end })
	G.add("nameplate1", { name = "Jabalí" })
	G.add("nameplate2", { name = "Lobo" })
	eq(PL.active.nameplate1.name:GetText(), "Jabalí", "nombre pintado")
	eq(PL.active.nameplate2.name:GetText(), "Lobo", "la segunda también")
	eq(#G.errors, 1, "un aviso")
end)
test("placas: un objeto no recibe placa nuestra; si la placa era de un bicho, vuelve la de Blizzard", function()
	local G, PL = boot()
	local p = G.add("nameplate3", { name = "Lobo" })
	G.remove("nameplate3")
	G.add("nameplate3", { gameObject = true })
	eq(PL.active.nameplate3, nil, "sin placa")
	eq(p.UnitFrame:GetParent(), p, "la de Blizzard")
	eq(p.UnitFrame.WidgetContainer:GetParent(), p.UnitFrame, "con sus widgets")
end)
test("placas: tipo de unidad, y un aliado que se vuelve hostil cambia de diseño", function()
	local G, PL = boot()
	G.add("nameplate1", { name = "Eldrigan", player = true, class = "MAGE", friend = true, guild = "Kaer Morhen" })
	local f = PL.active.nameplate1
	eq(f.ut, "FRIEND_PLAYER", "aliado")
	eq(f.P.health:IsShown(), false, "solo nombre")
	G.units.nameplate1.friend = false
	G.fire("UNIT_FACTION", "nameplate1")
	eq(f.ut, "ENEMY_PLAYER", "hostil")
	eq(f.P.health:IsShown(), true, "con barra")
	eq(f.hp.color[1], CLASS.MAGE.r, "color de clase")
end)
test("placas: colores de reacción y reclamado; la vida se actualiza", function()
	local G, PL = boot()
	local K = G.ns.PlateCore.COLORS
	G.add("nameplate1", { name = "Ciervo", reaction = 4, health = 40, healthMax = 80 })
	local f = PL.active.nameplate1
	eq(same(f.hp.color, K.NEUTRAL), true, "neutral")
	eq(f.hptext:GetText(), "50%", "porcentaje")
	G.units.nameplate1.tapped = true
	G.fire("UNIT_FLAGS", "nameplate1")
	eq(same(f.hp.color, K.TAPPED), true, "de otro")
	G.units.nameplate1.health = 20
	G.fire("UNIT_HEALTH", "nameplate1")
	eq(f.hptext:GetText(), "25%", "baja")
end)
test("placas: vida, nombre y nivel secretos (Retail en mazmorra) sin error", function()
	local G, PL = boot()
	local s = stub.secret()
	G.add("nameplate1", { name = s, level = s, health = s, healthMax = s, reaction = s, classification = "normal" })
	eq(#G.errors, 0, "sin errores")
	eq(rawequal(PL.active.nameplate1.name:GetText(), s), true, "nombre tal cual")
	eq(rawequal(PL.active.nameplate1.hp:GetValue(), s), true, "vida tal cual")
end)
test("placas: cambiar de objetivo mueve el borde, el tamaño y la opacidad", function()
	local G, PL = boot()
	G.add("nameplate1", { name = "A" })
	G.add("nameplate2", { name = "B" })
	local a, b = PL.active.nameplate1, PL.active.nameplate2
	G.target = "nameplate1" G.units.target = {}
	G.fire("PLAYER_TARGET_CHANGED")
	eq(a:GetScale(), 1.1, "objetivo más grande") eq(b:GetAlpha(), 0.86, "el otro, atenuado")
	G.target = "nameplate2"
	G.fire("PLAYER_TARGET_CHANGED")
	eq(a:GetScale(), 1, "vuelve") eq(a.arrowL:IsShown(), false, "sin flechas") eq(b.arrowL:IsShown(), true, "ahora él")
	G.target, G.units.target = nil, nil
	G.fire("PLAYER_TARGET_CHANGED")
	eq(b:GetAlpha(), 1, "sin objetivo, todas enteras")
end)
test("placas: cambiar una opción se ve al momento y queda guardada", function()
	local G, PL = boot()
	G.add("nameplate1", { name = "A" })
	PL:Set("ENEMY_NPC", "health", "w", 200)
	eq(PL.active.nameplate1.P.health:GetWidth(), 200, "a la vista")
	eq(G.HUI.db.plates.looks.MINIMAL.ENEMY_NPC.health.w, 200, "guardado")
end)
test("placas: con otro addon de placas no se enciende y lo dice una sola vez", function()
	local G, PL = boot({ loaded = { MFNameplates = true } })
	eq(PL.blockedBy, "MF Nameplates", "quién")
	eq(PL:Active(), false, "no manda")
	eq(listens(G, "NAME_PLATE_UNIT_ADDED"), false, "sin eventos")
	eq(#G.printed, 1, "un mensaje")
	local G2 = boot({ loaded = { MFNameplates = true }, db = G.HUI.db.plates })
	eq(#G2.printed, 0, "la próxima vez, callado")
end)
test("placas: apagadas no hacen nada; al apagarlas vuelven los ajustes del juego", function()
	local G, PL = boot({ db = OFF() })
	eq(listens(G, "NAME_PLATE_UNIT_ADDED"), false, "apagadas")
	eq(PL:Active(), false, "no manda")
	local B = boot({ db = OFF({ before = { nameplateMinScale = "0.8" } }), cvars = { nameplateMinScale = "1" } })
	eq(B.cvars.nameplateMinScale, "0.8", "devuelto")
	eq(B.HUI.db.plates.before, nil, "sin restos")
end)
test("placas: encendidas ponen los ajustes del juego y guardan los de antes", function()
	local G, PL = boot({ cvars = { nameplateMinScale = "0.8", nameplateNotSelectedAlpha = "0.5" } })
	eq(PL:Active(), true, "mandan")
	eq(G.cvars.nameplateMinScale, "1", "escala")
	eq(G.HUI.db.plates.before.nameplateNotSelectedAlpha, "0.5", "guardado")
	eq(G.sizes[#G.sizes][1], 162, "tamaño de placa")
end)
test("placas: las que ya estaban a la vista (tras recargar) se visten", function()
	local G = game({})
	G.units.nameplate7 = { name = "Lobo" }
	G.plates.nameplate7 = G.newPlate()
	G.HUI.modules.Plates:Enable()
	eq(G.HUI.modules.Plates.active.nameplate7 ~= nil, true, "vestida")
end)
test("placas: si no se sabe si es hostil (secreto), se trata como enemigo", function()
	local G, PL = boot()
	G.env.UnitCanAttack = function() return stub.secret() end
	G.env.UnitIsFriend = function() return stub.secret() end
	G.add("nameplate1", { name = "Guardia" })
	eq(PL.active.nameplate1.ut, "ENEMY_NPC", "enemigo")
	G.env.UnitIsFriend = function() return true end
	G.add("nameplate2", { name = "Tabernera" })
	eq(PL.active.nameplate2.ut, "FRIEND_NPC", "aliado seguro")
end)
test("placas: objetivo con respuesta secreta: se reconoce por su placa", function()
	local G, PL = boot()
	G.env.UnitIsUnit = function(_, b) if b == "target" then return stub.secret() end return false end
	G.add("nameplate1", { name = "A" })
	G.add("nameplate2", { name = "B" })
	G.units.target, G.plates.target = {}, G.plates.nameplate2
	G.fire("PLAYER_TARGET_CHANGED")
	eq(PL.active.nameplate2.arrowL:IsShown(), true, "objetivo")
	eq(PL.active.nameplate1.arrowL:IsShown(), false, "el otro no")
end)
test("placas: al reutilizar la placa, la zona de clic vuelve a ser la nuestra", function()
	local G, PL = boot()
	local p = G.add("nameplate1", { name = "A" })
	local box = p.hit
	eq(box, PL.active.nameplate1.huiBox, "nuestra")
	G.remove("nameplate1")
	p.hit, p.stack = "blizzard", "blizzard"
	G.add("nameplate1", { name = "B" })
	eq(p.hit, box, "clic") eq(p.stack, box, "apilado")
end)
test("placas: el contenedor de vida de Blizzard sigue a nuestra zona y Give lo devuelve", function()
	local G, PB = base()
	local p, f = G.newPlate()
	local hc = p.UnitFrame.HealthBarsContainer
	hc:SetPoint("LEFT", p.UnitFrame, "LEFT", 5, 0)
	PB.Take(p, f)
	PB.Fit(p, f, 162, 30)
	eq(select(2, hc:GetPoint(1)), f.huiBox, "nuestra zona, una esquina")
	eq(select(2, hc:GetPoint(2)), f.huiBox, "y la otra")
	PB.Fit(p, f, 180, 30)
	PB.Give(p)
	eq(select(2, hc:GetPoint(1)), p.UnitFrame, "donde estaba")
end)

---------------------------------------------------------------------------
-- Etapa 2 · Lanzamientos
---------------------------------------------------------------------------
local function near(a, b) return a and math.abs(a[1] - b[1]) + math.abs(a[2] - b[2]) + math.abs(a[3] - b[3]) < 0.001 end
local function hex(h) return { tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 } end
local function one(d, o)
	local G, PL = boot(o)
	G.add("nameplate1", d)
	return PL.active.nameplate1, G, PL
end
local function barColor(cb) return cb.bar:GetStatusBarTexture().vc end

test("lanzamiento ZEN: barra de 5 con el texto debajo; POP: barra de 13 con el texto dentro", function()
	local f = one({ name = "A", cast = { "Lightning Bolt", false } })
	eq(f.P.cast:GetHeight(), 5, "ZEN alto")
	eq(f.P.cast:GetWidth(), 162, "ZEN ancho")
	eq(f.cast:IsShown(), true, "a la vista")
	eq(f.cast.text:GetText(), "Lightning Bolt", "nombre")
	eq(anchoredTo(f.cast.text, "TOPLEFT", f.cast, "BOTTOMLEFT"), true, "debajo")
	f = one({ name = "A", cast = { "Lightning Bolt", false } }, { look = "ALEGRE" })
	eq(f.P.cast:GetHeight(), 13, "POP alto")
	eq(f.P.cast:GetWidth(), 136, "POP metida 14")
	eq(anchoredTo(f.cast.text, "LEFT", f.cast, "LEFT"), true, "dentro")
end)
test("lanzamiento: cortable naranja; no cortable gris con rayas y escudo", function()
	local f, G = one({ name = "A", cast = { "Bolt", false } })
	eq(near(barColor(f.cast), hex("ff8a1e")), true, "ZEN naranja")
	eq(f.cast.stripes:GetAlpha(), 0, "sin rayas")
	eq(f.cast.shield:GetAlpha(), 0, "sin escudo")
	G.units.nameplate1.cast = { "Bolt", true }
	G.fire("UNIT_SPELLCAST_NOT_INTERRUPTIBLE", "nameplate1")
	eq(near(barColor(f.cast), hex("8b929c")), true, "gris")
	eq(f.cast.stripes:GetAlpha(), 1, "rayas")
	eq(f.cast.shield:GetAlpha(), 1, "escudo")
	f = one({ name = "A", cast = { "Bolt", false } }, { look = "ALEGRE" })
	eq(near(barColor(f.cast), hex("ff9a2e")), true, "POP naranja")
end)
test("lanzamiento: interrumpible secreto, decide el juego", function()
	local s = stub.secret()
	local f, G = one({ name = "A", cast = { stub.secret(), s } })
	eq(#G.errors, 0, "sin errores")
	eq(rawequal(f.cast.bar:GetStatusBarTexture().fromBool[1], s), true, "color")
	eq(rawequal(f.cast.stripes.alphaFromBool[1], s), true, "rayas")
	eq(rawequal(f.cast.shield.alphaFromBool[1], s), true, "escudo")
end)
test("lanzamiento: dice > Tú si va hacia ti, el nombre si va a otro", function()
	local f, G, PL = one({ name = "A" })
	local function cast(target)
		G.units.nameplate1target = target
		G.units.nameplate1.cast = { "Bolt", false }
		G.fire("UNIT_SPELLCAST_START", "nameplate1")
		return f.ctgt:GetText()
	end
	local plain = G.env.UnitIsUnit
	G.env.UnitIsUnit = function(a, b)
		if a == "nameplate1target" then return G.units[a].is == b end
		return plain(a, b)
	end
	eq(cast({ name = "Yo", is = "player" }), "> Tú", "a ti")
	eq(cast({ name = "Thrall", is = "x" }), "> Thrall", "a otro")
	eq(cast({ name = "Rex", is = "pet" }), "> Tu mascota", "a tu mascota")
	eq(cast(nil), "", "a nadie")
	PL:Set("ENEMY_NPC", "casttarget", "onlyMe", true)
	eq(cast({ name = "Thrall", is = "x" }), "", "solo si soy yo")
	eq(cast({ name = "Yo", is = "player" }), "> Tú", "yo sí")
	G.units.nameplate1.cast = nil
	G.fire("UNIT_SPELLCAST_STOP", "nameplate1")
	eq(f.ctgt:GetText(), "", "al terminar se borra")
end)
test("lanzamiento: cortado avisa y se quitan las rayas; un cambio de estado no lo borra", function()
	local f, G = one({ name = "A", cast = { "Bolt", true } })
	G.units.nameplate1.cast = nil
	G.fire("UNIT_SPELLCAST_INTERRUPTED", "nameplate1")
	eq(f.cast.text:GetText(), "INTERRUPTED", "aviso")
	eq(f.cast.stripes:GetAlpha(), 0, "sin rayas")
	G.fire("UNIT_FLAGS", "nameplate1")
	eq(f.cast:IsShown(), true, "sigue a la vista")
end)
test("lanzamiento: placa reutilizada a mitad de uno, y aliados sin barra", function()
	local f, G, PL = one({ name = "A", cast = { "Bolt", false } })
	G.remove("nameplate1")
	G.add("nameplate1", { name = "B" })
	eq(PL.active.nameplate1.cast:IsShown(), false, "el nuevo no lanza")
	eq(PL.active.nameplate1.ctgt:GetText(), "", "ni apunta")
	G.remove("nameplate1")
	G.add("nameplate1", { name = "C", friend = true, cast = { "Heal", false } })
	eq(PL.active.nameplate1.cast:IsShown(), false, "aliado: solo nombre")
	local g = one({ name = "D", friend = true, cast = { "Heal", false } })
	eq(g.cast, nil, "y ni se crea")
end)

---------------------------------------------------------------------------
-- Etapa 2 · Debuffs, beneficios y control
---------------------------------------------------------------------------
local function setOf(G, flt)
	for _, c in ipairs(G.containers) do if c.o.filter:find(flt, 1, true) then return c end end
end
test("auras: filtros y tamaños de serie", function()
	local f, G, PL = one({ name = "A" })
	local d, c = setOf(G, "HARMFUL|PLAYER"), setOf(G, "CROWD_CONTROL")
	eq(d.o.size, 17, "debuffs") eq(d.o.max, 6, "cuántos")
	eq(c.o.size, 24, "control") eq(c.o.max, 1, "uno")
	eq(setOf(G, "HELPFUL").o.filter, "HELPFUL|RAID_PLAYER_DISPELLABLE", "purgables")
	PL:Set("ENEMY_NPC", "debuffs", "mine", false)
	eq(d.o.filter, "HARMFUL", "todos")
	PL:Set("ENEMY_NPC", "buffs", "purge", false)
	eq(setOf(G, "HELPFUL").o.filter, "HELPFUL|INCLUDE_NAME_PLATE_ONLY", "todos los beneficios")
end)
test("auras: el control no se mueve con los debuffs", function()
	local f, G, PL = one({ name = "A" })
	local function at() local p = f.P.cc.points[1] return table.concat({ p[1], tostring(p[2] == f), p[3], p[4], p[5] }, " ") end
	local was = at()
	PL:Set("ENEMY_NPC", "debuffs", "x", 40)
	PL:Set("ENEMY_NPC", "debuffs", "icon", 30)
	eq(at(), was, "en su sitio")
	eq(select(2, f.P.cc:GetPoint(1)), f, "anclado a la placa, no a los debuffs")
end)
test("auras: placa reutilizada, el contenedor se apaga, cambia de unidad y se enciende", function()
	local f, G = one({ name = "A" })
	local d = setOf(G, "HARMFUL|PLAYER")
	G.remove("nameplate1")
	eq(d.log[#d.log], "off", "apagado al irse")
	d.log = {}
	G.add("nameplate1", { name = "B" })
	eq(table.concat(d.log, " "), "off nameplate1 on", "orden")
	d.log = {}
	G.fire("UNIT_FLAGS", "nameplate1")
	eq(#d.log, 0, "no se reinicia con cada cambio")
end)
test("auras: cambiar cuántos rehace el grupo y apaga el viejo; el tamaño solo escala", function()
	local f, G, PL = one({ name = "A" })
	local d, n = setOf(G, "HARMFUL|PLAYER"), #G.containers
	PL:Set("ENEMY_NPC", "debuffs", "icon", 34)
	eq(#G.containers, n, "mismo contenedor") eq(f.P.debuffs:GetScale(), 2, "el doble")
	PL:Set("ENEMY_NPC", "debuffs", "max", 3)
	eq(#G.containers, n + 1, "uno nuevo") eq(G.containers[n + 1].o.max, 3, "de tres")
	eq(d.log[#d.log], "off", "el viejo, apagado") eq(d:IsShown(), false, "y oculto")
end)
test("auras: sin contenedor y con auras secretas, la fila se vacía y Blizzard sigue guardada", function()
	local f, G = one({ name = "A" }, { noContainer = true })
	eq(G.rows[1].unit, "nameplate1", "fuera de combate, nuestra fila")
	G.secretAuras = true
	G.combat(true)
	eq(G.rows[1].unit, nil, "vacía")
	eq(G.plates.nameplate1.UnitFrame:GetParent():IsShown(), false, "la de Blizzard no vuelve")
	G.secretAuras = false
	G.combat(false)
	eq(G.rows[1].unit, "nameplate1", "vuelve")
	eq(#G.errors, 0, "sin errores")
end)
test("auras: aliados con solo nombre no crean contenedores", function()
	local _, G = one({ name = "A", friend = true })
	eq(#G.containers, 0, "ninguno")
end)

---------------------------------------------------------------------------
-- Etapa 2 · Amenaza, marcas, misión
---------------------------------------------------------------------------
local function tankGame(d, o)
	local G, PL = boot(o)
	G.role, G.grouped = "TANK", true
	G.fire("PLAYER_ROLES_ASSIGNED")
	d.combat = d.combat == nil and true or d.combat
	G.units.nameplate1target = { inGroup = true }
	G.add("nameplate1", d)
	return PL.active.nameplate1, G, PL
end
test("amenaza: tanque en grupo, cian / amarillo / rosa; fuera de combate, hostil", function()
	local f, G = tankGame({ name = "A", threat = 3 })
	eq(near(f.hp.color, hex("2fb7c9")), true, "la tiene")
	local function to(v) G.units.nameplate1.threat = v G.fire("UNIT_THREAT_LIST_UPDATE", "nameplate1") return f.hp.color end
	eq(near(to(2), hex("f2c230")), true, "se le escapa")
	eq(near(to(0), hex("ff5fa2")), true, "perdida")
	G.units.nameplate1.combat = false
	G.fire("UNIT_FLAGS", "nameplate1")
	eq(near(f.hp.color, hex("d2453b")), true, "hostil")
end)
test("amenaza: un bicho que pelea con gente de fuera del grupo no se pinta", function()
	local G, PL = boot()
	G.role, G.grouped = "TANK", true
	G.fire("PLAYER_ROLES_ASSIGNED")
	G.units.nameplate1target = { inGroup = false }
	G.add("nameplate1", { name = "A", combat = true })
	eq(near(PL.active.nameplate1.hp.color, hex("d2453b")), true, "hostil normal")
end)
test("amenaza: pasar a tanque repinta las placas a la vista", function()
	local G, PL = boot()
	G.grouped = true
	G.fire("GROUP_ROSTER_UPDATE")
	G.units.nameplate1target = { inGroup = true }
	G.add("nameplate1", { name = "A", combat = true, threat = 3 })
	local f = PL.active.nameplate1
	eq(near(f.hp.color, hex("ff5fa2")), true, "no tanque: le ataca")
	G.HUI.CurrentSpecRole = function() return "TANK" end
	G.fire("PLAYER_SPECIALIZATION_CHANGED", "player")
	eq(near(f.hp.color, hex("2fb7c9")), true, "tanque: la tiene")
	G.grouped = false
	G.fire("GROUP_ROSTER_UPDATE")
	eq(near(f.hp.color, hex("d2453b")), true, "solo: sin amenaza")
end)
test("amenaza secreta: decide el juego, y al salir de combate se limpia", function()
	local s = stub.secret()
	local G, PL = boot()
	local plain = G.env.UnitIsUnit
	G.env.UnitIsUnit = function(a, b) if a == "nameplate1target" then return s end return plain(a, b) end
	G.role, G.grouped = "TANK", true
	G.fire("PLAYER_ROLES_ASSIGNED")
	G.units.nameplate1target = { inGroup = true }
	G.add("nameplate1", { name = "A", combat = true, threat = stub.secret() })
	local tex = PL.active.nameplate1.hp:GetStatusBarTexture()
	eq(#G.errors, 0, "sin errores")
	eq(rawequal(tex.fromBool[1], s), true, "según a quién ataca")
	eq(near({ tex.fromBool[2].r, tex.fromBool[2].g, tex.fromBool[2].b }, hex("2fb7c9")), true, "a ti: la tienes")
	eq(near({ tex.fromBool[3].r, tex.fromBool[3].g, tex.fromBool[3].b }, hex("ff5fa2")), true, "a otro: perdida")
end)
---------------------------------------------------------------------------
-- Prioridad por color y aviso de corte
---------------------------------------------------------------------------
test("prioridad: en mazmorra, lanzador azul y teniente morado; en el mundo, solo si se pide", function()
	local G, PL = boot()
	G.add("nameplate1", { name = "Mago", power = 0 })
	G.add("nameplate2", { name = "Capitán", classification = "elite", level = 11 })
	local function col(i) return PL.active["nameplate" .. i].hp.color end
	eq(near(col(1), hex("d2453b")), true, "en el mundo, hostil")
	PL:Set("ENEMY_NPC", "health", "prio", "ALWAYS")
	eq(near(col(1), hex("4c7dff")), true, "siempre")
	PL:Set("ENEMY_NPC", "health", "prio", "INSTANCE")
	G.instance = "party"
	G.fire("PLAYER_ENTERING_WORLD")
	eq(near(col(1), hex("4c7dff")), true, "lanzador")
	G.fire("UNIT_FLAGS", "nameplate2")
	eq(near(col(2), hex("a35bff")), true, "teniente")
	PL:Set("ENEMY_NPC", "health", "casterColor", { 1, 1, 1 })
	eq(near(col(1), { 1, 1, 1 }), true, "el color que quiera el usuario")
	PL:Set("ENEMY_NPC", "health", "prio", "NONE")
	eq(near(col(2), hex("d2453b")), true, "apagado")
	eq(#G.errors, 0, "sin errores")
end)
test("prioridad: el tanque ve el papel mientras tiene la amenaza, y el aviso si la pierde", function()
	local f, G = tankGame({ name = "Mago", power = 0, threat = 3 })
	G.instance = "party"
	G.fire("PLAYER_ENTERING_WORLD")
	eq(near(f.hp.color, hex("4c7dff")), true, "la tiene: azul")
	G.units.nameplate1.threat = 0
	G.fire("UNIT_THREAT_LIST_UPDATE", "nameplate1")
	eq(near(f.hp.color, hex("ff5fa2")), true, "perdida")
end)
local function warn(w) return w:IsShown() and w:GetAlpha() > 0 and w.tex.vc or nil end
test("corte: la barra de vida se tiñe mientras lanza algo cortable y vuelve al terminar", function()
	local f, G, PL = one({ name = "A", cast = { "Bolt", false, false, 5 } })
	eq(near(warn(f.warn), hex("ff8a1e")), true, "naranja")
	G.units.nameplate1.cast[2] = true
	G.fire("UNIT_SPELLCAST_NOT_INTERRUPTIBLE", "nameplate1")
	eq(warn(f.warn), nil, "no cortable: nada")
	G.units.nameplate1.cast = { "Bolt", false, false, 5 }
	G.fire("UNIT_SPELLCAST_START", "nameplate1")
	eq(warn(f.warn) ~= nil, true, "otra vez")
	G.units.nameplate1.cast = nil
	G.fire("UNIT_SPELLCAST_INTERRUPTED", "nameplate1")
	eq(warn(f.warn), nil, "cortado")
	eq(warn(f.cast.warn), nil, "y en su barra de lanzamiento")
	G.units.nameplate1.cast = { "Bolt", false, false, 5 }
	G.fire("UNIT_SPELLCAST_START", "nameplate1")
	G.remove("nameplate1")
	G.add("nameplate1", { name = "B" })
	eq(warn(f.warn), nil, "placa reutilizada")
	G.units.nameplate1.cast = { "Bolt", false, false, 5 }
	PL:Set("ENEMY_NPC", "cast", "tint", "NONE")
	eq(warn(f.warn), nil, "apagado")
end)
test("corte: lo urgente lleva su color en las dos barras; solo lo urgente si así se pide", function()
	local G, PL = boot()
	G.env.C_Spell = { IsSpellImportant = function(id) return id == 7 end }
	G.add("nameplate1", { name = "A", cast = { "Muerte", false, false, 7 } })
	G.add("nameplate2", { name = "B", cast = { "Bolt", false, false, 5 } })
	local a, b = PL.active.nameplate1, PL.active.nameplate2
	eq(near(warn(a.warn), hex("b6f02a")), true, "vida") eq(near(warn(a.cast.warn), hex("b6f02a")), true, "lanzamiento")
	eq(b.cast.warn.tex.alpha == nil or b.cast.warn.tex:GetAlpha() ~= nil, true, "la otra, sin color propio")
	PL:Set("ENEMY_NPC", "cast", "tint", "IMPORTANT")
	eq(near(warn(a.warn), hex("b6f02a")), true, "urgente: sigue")
	eq(b.warn.tex.fromColor.a, 0, "la normal, transparente")
end)
test("corte: con todo secreto decide el juego, sin errores", function()
	local s, imp, id = stub.secret(), stub.secret(), stub.secret()
	local G, PL = boot()
	G.env.C_Spell = { IsSpellImportant = function(x) assert(rawequal(x, id)) return imp end }
	G.add("nameplate1", { name = "A", cast = { stub.secret(), s, false, id } })
	local f = PL.active.nameplate1
	eq(#G.errors, 0, "sin errores")
	eq(rawequal(f.warn.alphaFromBool[1], s), true, "se ve si se puede cortar") eq(f.warn.alphaFromBool[2], 0, "y si no, no")
	eq(rawequal(f.warn.tex.fromBool[1], imp), true, "el color, según sea urgente")
end)
test("misión: fuera de la barra, a su derecha, y lejos de la flecha del objetivo", function()
	local f, G = one({ name = "A", quest = "Centauros muertos: 3/8" })
	eq(f.quest:GetText(), "3/8", "progreso") eq(f.P.quest:IsShown(), true, "a la vista")
	local p = f.P.quest.points[1]
	eq(p[1] .. p[3] .. p[4], "LEFTRIGHT7", "a la derecha") eq(p[2], f, "de la barra")
	G.target, G.units.target = "nameplate1", {}
	G.fire("PLAYER_TARGET_CHANGED")
	eq(f.P.quest.points[1][4], 17, "deja sitio a la flecha")
	G.units.nameplate1.quest = "Centauros muertos: 8/8"
	G.fire("QUEST_LOG_UPDATE") G.fire("QUEST_LOG_UPDATE")
	G.timers.fire()
	eq(f.P.quest:IsShown(), false, "completa")
end)
test("marca de banda: a la derecha; el control se corre para no pisarla", function()
	local f, G = one({ name = "A" })
	local free = f.P.cc.points[1][4]
	eq(f.P.mark:IsShown(), false, "sin marca")
	G.units.nameplate1.mark = 8
	G.fire("RAID_TARGET_UPDATE")
	eq(f.P.mark:IsShown(), true, "calavera") eq(f.mark.markIndex, 8, "la que es")
	eq(free - f.P.cc.points[1][4], 23, "sitio de la marca")
	G.units.nameplate1.mark = nil
	G.fire("RAID_TARGET_UPDATE")
	eq(f.P.cc.points[1][4], free, "vuelve")
	G.remove("nameplate1")
	G.add("nameplate1", { name = "B", friend = true, mark = 1 })
	eq(f.P.mark:IsShown(), true, "también en aliados")
end)
test("iconos: apagados de serie; encendidos muestran facción y combate", function()
	local f, G, PL = one({ name = "A", player = true, class = "MAGE", faction = "Horde", combat = true })
	eq(f.P.icons:IsShown(), false, "de serie, no")
	PL:Set("ENEMY_PLAYER", "icons", "show", true)
	eq(f.faction:IsShown() and f.combat:IsShown(), true, "los dos")
	G.units.nameplate1.combat = false
	G.fire("UNIT_FLAGS", "nameplate1")
	eq(f.combat:IsShown(), false, "sale de combate") eq(f.faction:IsShown(), true, "facción sigue")
	eq(#G.errors, 0, "sin errores")
end)
test("placas: un combate entero no deja errores (aparecer, pelear, lanzar, cambiar opciones, irse)", function()
	for _, look in ipairs({ "MINIMAL", "ALEGRE" }) do
		local G, PL = boot({ look = look })
		G.role, G.grouped = "TANK", true
		G.fire("GROUP_ROSTER_UPDATE")
		for i = 1, 5 do
			G.add("nameplate" .. i, { name = "M" .. i, combat = true, threat = i % 4, cast = { "Bolt", i % 2 == 0, i == 3 }, mark = i, quest = "x 1/5" })
		end
		G.combat(true)
		for _, e in ipairs({ "UNIT_HEALTH", "UNIT_AURA", "UNIT_TARGET", "UNIT_THREAT_LIST_UPDATE", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_FACTION" }) do
			G.fire(e, "nameplate2")
		end
		for _, ut in ipairs(G.ns.PlateCore.UTYPES) do
			for _, part in ipairs(G.ns.PlateCore.PARTS) do
				for _, o in ipairs(G.ns.PlateCore.SCHEMA[part]) do
					if o.kind == "bool" then
						PL:Set(ut, part, o.key, not PL:Get(ut, part, o.key))
					elseif o.kind == "num" then
						PL:Set(ut, part, o.key, o.max)
					elseif o.kind == "choice" then
						for _, v in ipairs(o.values) do PL:Set(ut, part, o.key, v) end
					end
				end
			end
		end
		G.tick()
		G.combat(false)
		for i = 1, 5 do G.remove("nameplate" .. i) end
		eq(G.errors[1], nil, look)
	end
end)
test("lanzamiento: si la barra se oculta sin aviso de fin, no queda el destino escrito", function()
	local f, G = one({ name = "A", cast = { "Bolt", false } })
	G.units.nameplate1target = { name = "Thrall" }
	G.fire("UNIT_TARGET", "nameplate1")
	eq(f.ctgt:GetText(), "> Thrall", "lanzando")
	-- el lanzamiento ya no existe y llega otro evento que relee
	G.units.nameplate1.cast = nil
	G.fire("UNIT_SPELLCAST_DELAYED", "nameplate1")
	eq(f.cast:IsShown(), false, "barra oculta")
	eq(f.ctgt:GetText(), "", "sin destino")
end)
test("auras: los beneficios quedan encima de los iconos de abajo aunque se agranden", function()
	local f, _, PL = one({ name = "A" })
	local function y() local _, _, _, _, v = f.P.buffs:GetPoint(1) return math.floor((v * f.P.buffs:GetScale() - f.topY) * 10 + 0.5) / 10 end
	eq(y(), 28, "de serie")
	PL:Set("ENEMY_NPC", "debuffs", "icon", 40)
	eq(y(), 44, "debuffs grandes")
	PL:Set("ENEMY_NPC", "cc", "icon", 60)
	eq(y(), 64, "control grande")
	PL:Set("ENEMY_NPC", "cc", "show", false)
	PL:Set("ENEMY_NPC", "debuffs", "show", false)
	eq(y(), 24, "solo la marca")
end)
test("misión: el signo de exclamación del juego, con su propio color", function()
	local f, _, PL = one({ name = "A", quest = "x 3/8" })
	eq(f.questIcon.texture, [[Interface\GossipFrame\AvailableQuestIcon]], "icono")
	PL:Set("ENEMY_NPC", "quest", "color", { 0, 1, 0 })
	eq(f.questIcon.vc, nil, "no se tiñe con el color del texto")
end)

---------------------------------------------------------------------------
-- Etapa 3: ajustes rápidos, deshacer, imán
---------------------------------------------------------------------------
test("ajustes rápidos: escriben en el mismo sitio que el diseñador", function()
	local db = { scale = 1, looks = {} }
	PC.QuickSet(db, "MINIMAL", "debuffs", "ALL")
	eq(PC.Get(db.looks, "MINIMAL", "ENEMY_NPC", "debuffs", "mine"), false, "PNJ")
	eq(PC.Get(db.looks, "MINIMAL", "ENEMY_PLAYER", "debuffs", "mine"), false, "jugador")
	PC.QuickSet(db, "MINIMAL", "friends", "BAR")
	eq(PC.Get(db.looks, "MINIMAL", "FRIEND_PLAYER", "health", "show"), true, "aliado con barra")
	eq(PC.QuickGet(db, "MINIMAL", "friends"), "BAR", "lee lo mismo")
	PC.QuickSet(db, "MINIMAL", "friends", "NAME") PC.QuickSet(db, "MINIMAL", "debuffs", "MINE")
	eq(next(db.looks), nil, "volver a lo de serie no deja restos")
end)
test("ajustes rápidos: un diseño mezclado no marca ninguna opción", function()
	local db = { scale = 1, looks = {} }
	PC.Set(db.looks, "MINIMAL", "ENEMY_PLAYER", "hptext", "mode", "NUM")
	eq(PC.QuickGet(db, "MINIMAL", "hptext"), nil, "mezclado")
end)
test("ajustes rápidos: cada valor se lee igual que se escribió; el tamaño, con sus límites", function()
	for _, look in ipairs({ "MINIMAL", "ALEGRE" }) do
		local db = { looks = {} }
		for key, values in pairs({ hptext = { "PCT", "NUM", "BOTH", "NONE", "PCT" }, debuffs = { "NONE", "ALL", "MINE" },
			friends = { "NONE", "BAR", "NAME" }, stack = { true, false } }) do
			for _, v in ipairs(values) do
				PC.QuickSet(db, look, key, v)
				eq(PC.QuickGet(db, look, key), v, look .. "." .. key)
			end
		end
		eq(PC.QuickGet(db, look, "scale"), 1, "sin guardar: 1")
		PC.QuickSet(db, look, "scale", 9) eq(db.scale, 2, "máximo")
		PC.QuickSet(db, look, "scale", 0) eq(db.scale, 0.6, "mínimo")
	end
	-- apagado desde el diseñador = NADA; elegir una cifra lo vuelve a encender
	local db = { looks = {} }
	for _, ut in ipairs({ "ENEMY_NPC", "ENEMY_PLAYER" }) do PC.Set(db.looks, "MINIMAL", ut, "hptext", "show", false) end
	eq(PC.QuickGet(db, "MINIMAL", "hptext"), "NONE", "apagado")
	PC.QuickSet(db, "MINIMAL", "hptext", "PCT")
	eq(next(db.looks), nil, "encendido otra vez")
end)
test("deshacer: paso a paso, hasta 30, y un arrastre es un solo paso", function()
	local s = {}
	local db = { looks = s }
	eq(PC.Undo.Pop(db), false, "nada que deshacer")
	PC.Undo.Push(db) PC.Set(s, "MINIMAL", "ENEMY_NPC", "health", "w", 200)
	PC.Undo.Push(db) PC.Set(s, "MINIMAL", "ENEMY_NPC", "cc", "borderColor", { 1, 0, 0 })
	eq(PC.Undo.Pop(db), true, "color")
	eq(PC.Get(s, "MINIMAL", "ENEMY_NPC", "health", "w"), 200, "el ancho sigue")
	eq(PC.Undo.Pop(db), true, "ancho") eq(next(s), nil, "como al principio")
	eq(PC.Undo.Pop(db), false, "tercero: nada")
	for x = 1, 5 do PC.Undo.Push(db, "arrastre 1") PC.Set(s, "MINIMAL", "ENEMY_NPC", "cc", "x", x) end
	eq(PC.Undo.Pop(db), true, "todo el arrastre") eq(next(s), nil, "de una vez")
	for x = 1, 40 do PC.Undo.Push(db) PC.Set(s, "MINIMAL", "ENEMY_NPC", "cc", "x", x) end
	local n = 0
	while PC.Undo.Pop(db) do n = n + 1 end
	eq(n, 30, "treinta pasos") eq(PC.Get(s, "MINIMAL", "ENEMY_NPC", "cc", "x"), 10, "hasta ahí")
	-- elegir lo que ya estaba no gasta un deshacer
	s = {}
	db = { looks = s }
	PC.Undo.Push(db) PC.Set(s, "MINIMAL", "ENEMY_NPC", "cc", "x", 5)
	PC.Undo.Push(db) PC.Set(s, "MINIMAL", "ENEMY_NPC", "cc", "x", 5)
	eq(PC.Undo.Pop(db), true, "deshace") eq(next(s), nil, "el cambio de verdad")
	-- otra configuración (perfil cargado): lo de antes ya no vale
	PC.Undo.Push(db) PC.Set(s, "MINIMAL", "ENEMY_NPC", "cc", "x", 5)
	eq(PC.Undo.Pop({ looks = {} }), false, "otra configuración")
end)
test("imán: se pega a la guía cercana y la dice", function()
	local x, y, gx, gy = PC.Snap(3, 40, { 0 }, 4)
	eq(x, 0, "x pegada") eq(y, 40, "y libre") eq(gx, 0, "guía x") eq(gy, nil, "sin guía y")
	eq((PC.Snap(9, 40, { 0 }, 4)), 9, "lejos")
	eq((PC.Snap(11, 0, { x = { 0, 8, 12 }, y = {} }, 4)), 12, "la más cercana")
end)

---------------------------------------------------------------------------
-- Página de opciones, con los controles de verdad de Config.lua
---------------------------------------------------------------------------
local function options(opts)
	local G = boot and boot(opts) or game(opts)
	local HUI, env, ns = G.HUI, G.env, G.ns
	local function col(...) return { ... } end
	for k, v in pairs({ bg = col(0, 0, 0, 1), bgHi = col(0.1, 0.1, 0.1, 1), led = col(0, 1, 0, 1), ledOff = col(0.3, 0.3, 0.3, 1),
		text = col(1, 1, 1, 1), dim = col(0.6, 0.6, 0.6, 1), accent = col(1, 0, 0, 1), border = col(0, 0, 0, 1), warn = col(1, 1, 0, 1) }) do HUI.colors[k] = v end
	HUI.media.font, HUI.media.fontBold = "f", "fb"
	HUI.BAR_TEXTURES, HUI.FRAME_COLOR_KEYS = { "FLAT", "SOFT", "GLOSS" }, {}
	for _, fnt in ipairs(HUI.FONTS) do fnt.name = fnt.key end
	env.StaticPopupDialogs, env.GameTooltip, env.GameTooltip_Hide = {}, stub.frame("Frame"), function() end
	env.IsMouseButtonDown = function() return G.mouse or false end
	env.GetCursorPosition = function() return G.cx or 0, G.cy or 0 end
	env.IsShiftKeyDown = function() return G.shift or false end
	env.IsModifierKeyDown = function() return G.shift or G.ctrl or false end
	env.IsControlKeyDown = function() return G.ctrl or false end
	env.IsAltKeyDown = function() return false end
	function HUI:CreateText(p, size, c) local t = p:CreateFontString() t.size, t.tc = size, c return t end
	function HUI:CreateBackground(f, c) local t = f:CreateTexture() t.vc = c return t end
	function HUI:CreateBorder(f) f.huiBorder = { f:CreateTexture() } end
	function HUI:CreateLED(p) return p:CreateTexture() end
	function HUI:CreateLine(p) return p:CreateTexture() end
	function HUI:ShowLabel(s) return s end
	function HUI:TacFont(fs) return fs end
	function HUI:FS(n) return n end
	for _, n in ipairs({ "FitText", "Sound", "SetFont", "OnRestyle", "IconPath" }) do HUI[n] = function() end end
	loadIn(env, ns, "Modules/Config.lua")
	loadIn(env, ns, "Modules/PlateOptions.lua")
	local CF, OPT = HUI.modules.Config, ns.PlateOptions
	local host = stub.frame("Frame")
	local page = stub.CreateFrame("Frame", nil, host)
	page.cardHost, page.sections, page.words = host, {}, {}
	page.scroll, page.scrollChild = stub.frame("ScrollFrame"), host
	CF.pages, CF.section = { NAMEPLATES = page }, "NAMEPLATES"
	CF:BuildPlatePage(page)
	CF:RefreshPlatePage()
	CF:SelectTab(page, 2)
	return G, OPT, CF, page
end

test("diseñador: cada opción de cada pieza tiene su control, y su texto está traducido", function()
	local _, OPT = options()
	local locale = assert(io.open(stub.root .. "Locale.lua")):read("*a")
	for _, part in ipairs(PC.PARTS) do
		local rows = OPT.Rows(part)
		eq(#rows, #PC.SCHEMA[part], part)
		for i, r in ipairs(rows) do
			eq(r.option.key, PC.SCHEMA[part][i].key, part .. " en orden")
			eq(type(r.control.Refresh), "function", part .. "." .. r.option.key)
			eq(locale:find('["' .. r.option.label .. '"]', 1, true) ~= nil, true, "traducción de " .. r.option.label)
			for _, v in ipairs(r.option.values or {}) do
				eq(OPT.ValueName(r.option.key, v) ~= nil, true, "nombre de " .. r.option.key .. "=" .. v)
			end
		end
	end
end)
test("diseñador: cambiar, deshacer y restablecer llega a las placas a la vista", function()
	local G, OPT = options()
	G.add("nameplate1", { name = "A" })
	local PL = G.HUI.modules.Plates
	local f = PL.active.nameplate1
	OPT.Set("health", "w", 220)
	G.timers.fire()
	eq(f:GetWidth(), 220, "placa real") eq(OPT.frame:GetWidth(), 220, "vista previa")
	OPT.Set("health", "h", 20)
	OPT.Undo() G.timers.fire()
	eq(f:GetHeight(), 9, "deshecho") eq(f:GetWidth(), 220, "solo el último")
	OPT.CopyTo("FRIEND_NPC")
	eq(PC.Get(G.HUI.db.plates.looks, "MINIMAL", "FRIEND_NPC", "health", "w"), 220, "copiado")
	OPT.Reset("part") eq(PL:Get("ENEMY_NPC", "health", "w"), 162, "pieza")
	eq(PC.Get(G.HUI.db.plates.looks, "MINIMAL", "FRIEND_NPC", "health", "w"), 220, "el otro sigue")
	OPT.Reset("all") eq(next(G.HUI.db.plates.looks), nil, "todo")
	OPT.Undo() eq(PL:Get("FRIEND_NPC", "health", "w"), 220, "hasta el restablecer se deshace")
	eq(G.errors[1], nil, "sin errores")
end)
test("diseñador: DESHACER también deshace el tamaño general y APILAR, sin tocar lo anterior", function()
	local G, OPT = options({ cvars = { nameplateMotion = "0" } })
	local db = G.HUI.db.plates
	OPT.Set("health", "w", 220)
	for v = 11, 15 do OPT.Quick("scale", v / 10) end
	OPT.Undo()
	eq(db.scale, 1, "todo el arrastre del tamaño") eq(OPT.Get("health", "w"), 220, "el ancho sigue")
	OPT.Quick("stack", true)
	eq(G.cvars.nameplateMotion, "1", "apiladas")
	OPT.Undo()
	eq(G.cvars.nameplateMotion, "0", "como estaban") eq(OPT.Get("health", "w"), 220, "el ancho sigue")
	OPT.Undo() eq(OPT.Get("health", "w"), 162, "y ahora el ancho")
end)
test("diseñador: volver a abrir el selector de color no cambia el modo", function()
	local G, OPT = options()
	local info
	local r = { 0, 0, 1 }
	-- (el del juego avisa del color nada más abrirse)
	G.env.ColorPickerFrame = { SetupColorPickerAndShow = function(_, i) info = i r = { i.r, i.g, i.b } i.swatchFunc() end,
		GetColorRGB = function() return r[1], r[2], r[3] end, Raise = function() end }
	OPT.PickColor("health", "color") r = { 0, 0, 1 } info.swatchFunc()
	eq(OPT.Get("health", "colorMode"), "CUSTOM", "elegido")
	OPT.Set("health", "colorMode", "REACTION")
	OPT.PickColor("health", "color")
	eq(OPT.Get("health", "colorMode"), "REACTION", "solo abrirlo no lo cambia")
end)
test("diseñador: elegir un color propio pone el modo en PROPIO; cancelar lo devuelve", function()
	local G, OPT = options()
	local info
	G.env.ColorPickerFrame = { SetupColorPickerAndShow = function(_, i) info = i end, GetColorRGB = function() return 0, 0, 1 end, Raise = function() end }
	OPT.PickColor("health", "color")
	info.swatchFunc()
	eq(OPT.Get("health", "colorMode"), "CUSTOM", "modo") eq(OPT.Get("health", "color")[3], 1, "azul")
	info.swatchFunc()
	info.cancelFunc()
	eq(next(G.HUI.db.plates.looks), nil, "cancelar no deja nada")
	OPT.PickColor("health", "color") info.swatchFunc() info.swatchFunc()
	OPT.Undo() eq(next(G.HUI.db.plates.looks), nil, "un solo paso")
end)
test("diseñador: flechas del teclado, solo con el ratón encima y nunca en combate", function()
	local G, OPT = options()
	OPT.Select("cc")
	local kb, over = OPT.keyboard, true
	OPT.box.IsMouseOver = function() return over end
	local propagate, enabled
	kb.SetPropagateKeyboardInput = function(_, v) assert(not G.inCombat, "en combate") propagate = v end
	kb.EnableKeyboard = function(_, v) assert(not G.inCombat, "en combate") enabled = v end
	local function key(k) kb.scripts.OnKeyDown(kb, k) return OPT.Get("cc", "x"), OPT.Get("cc", "y") end
	local x, y = key("RIGHT") eq(x, 1, "uno") eq(propagate, false, "consumida")
	G.shift = true
	x, y = key("UP") eq(y, 10, "con Mayús, diez")
	G.shift = false
	key("W") eq(propagate, true, "las demás teclas siguen al juego")
	over = false
	x = key("LEFT") eq(x, 1, "fuera de la vista previa no mueve") eq(propagate, true, "y sigue al juego")
	over = true
	-- el aviso de combate llega cuando aún se puede tocar
	G.fire("PLAYER_REGEN_DISABLED")
	eq(enabled, false, "suelta el teclado") eq(propagate, true, "y deja pasar")
	G.inCombat = true
	x = key("LEFT") eq(x, 1, "en combate no mueve")
	G.inCombat = false
	G.fire("PLAYER_REGEN_ENABLED") eq(enabled, true, "vuelve al salir")
end)
test("diseñador: arrastrar mueve la pieza, se pega al sitio de serie y es un solo deshacer", function()
	local G, OPT = options()
	OPT.Select("quest")
	OPT.frame.GetEffectiveScale = function() return 2 end
	local z = OPT.zones.quest
	G.mouse, G.cx, G.cy = true, 0, 0
	z.scripts.OnMouseDown(z, "LeftButton")
	G.cx, G.cy = 40, 30 z.scripts.OnUpdate(z)
	eq(OPT.Get("quest", "x"), 20, "x") eq(OPT.Get("quest", "y"), 15, "y")
	G.cx, G.cy = 50, 4 z.scripts.OnUpdate(z)
	eq(OPT.Get("quest", "x"), 25, "x") eq(OPT.Get("quest", "y"), 0, "imán")
	G.mouse = false z.scripts.OnUpdate(z)
	OPT.Undo() eq(next(G.HUI.db.plates.looks), nil, "un paso")
end)
test("vista previa: todas las muestras, en los dos estilos, sin errores ni auras de verdad", function()
	for _, look in ipairs({ "MINIMAL", "ALEGRE" }) do
		local G, OPT = options({ look = look })
		local PP = G.ns.PlateParts
		local made = #G.containers + #G.rows
		for _, ut in ipairs(PC.UTYPES) do
			for _, rank in ipairs({ "normal", "elite", "rare", "rareelite", "boss" }) do
				for _, on in ipairs({ true, false }) do
					OPT.state = { target = on, cast = on, locked = not on, quest = on, mark = on, auras = on, rank = rank }
					OPT.ut = ut
					OPT.Repaint()
				end
			end
			for _, part in ipairs(PC.PARTS) do OPT.Select(part) end
		end
		eq(#G.containers + #G.rows, made, "ningún contenedor real")
		OPT.ut, OPT.state = "ENEMY_NPC", { target = true, cast = true, quest = true, mark = true, auras = true, rank = "elite" }
		OPT.Repaint()
		local f = OPT.frame
		for _, part in ipairs({ "health", "name", "level", "hptext", "rank", "cast", "casttarget", "debuffs", "buffs", "cc", "mark", "quest" }) do
			eq(PP.PartShown(f, part), true, look .. " " .. part)
		end
		OPT.state = { rank = "normal" } OPT.Repaint()
		for _, part in ipairs({ "rank", "cast", "casttarget", "debuffs", "cc", "mark", "quest" }) do
			eq(PP.PartShown(f, part), false, look .. " sin " .. part)
		end
		eq(G.errors[1], nil, "sin errores")
	end
end)
test("página: apagadas o con otro addon lo dice, y no toca las placas", function()
	local G, OPT = options({ db = { enabled = false, scale = 1, looks = {} } })
	eq(OPT.status:GetText(), "Las placas de Enso están apagadas. Enciéndelas y recarga para verlas.", "apagadas")
	local n = #G.sizes
	OPT.Quick("scale", 1.5) G.timers.fire()
	eq(G.HUI.db.plates.scale, 1.5, "se guarda") eq(#G.sizes, n, "sin tocar el juego")
	G, OPT = options({ loaded = { Plater = true } })
	eq(OPT.status:GetText():find("Plater", 1, true) ~= nil, true, "el otro addon")
end)
test("apilar: escribe el ajuste que tenga el juego y se devuelve al apagar", function()
	local G, OPT = options({ cvars = { nameplateMotion = "0" } })
	OPT.Quick("stack", true)
	eq(G.cvars.nameplateMotion, "1", "ajuste clásico")
	G.ns.PlateBase.RestoreCVars() eq(G.cvars.nameplateMotion, "0", "devuelto")
	-- cliente con el ajuste por bits (enemigos, aliados)
	local bits = { [1] = false, [2] = true }
	G, OPT = options({ cvars = { nameplateStackingTypes = "x" } })
	G.env.Enum.NamePlateStackType = { Enemy = 1, Friendly = 2 }
	G.env.C_CVar = { GetCVarBitfield = function(_, i) return bits[i] end,
		SetCVarBitfield = function(_, i, v) assert(not G.inCombat, "en combate") bits[i] = v end }
	eq(G.ns.PlateBase.Stacked(), false, "lo que hay")
	OPT.Quick("stack", true) eq(bits[1] and bits[2], true, "los dos")
	OPT.Quick("stack", false) eq(bits[1] or bits[2], false, "ninguno")
	G.ns.PlateBase.RestoreCVars() eq(bits[1], false, "enemigos") eq(bits[2], true, "aliados")
end)
test("aliados NADA: sin zona de clic que estorbe", function()
	local G, OPT = options()
	OPT.Quick("friends", "NONE") G.timers.fire()
	G.add("nameplate1", { name = "B", friend = true, player = true, class = "MAGE" })
	local f = G.HUI.modules.Plates.active.nameplate1
	eq(f.bounds[1], 1, "ancho") eq(f.bounds[2], 1, "alto")
	eq(f.P.name:IsShown(), false, "sin nombre")
end)
test("página: al mostrar cada pestaña se rellena sola", function()
	local _, OPT, CF, page = options()
	OPT.part = "quest"
	page.tabIndex = 2
	page.subs[2].scripts.OnShow(page.subs[2])
	eq(OPT.title:GetText(), "MISIÓN  ·  ENEMIGO", "diseñador")
	page.tabIndex = 1
	OPT.status:SetText("viejo")
	page.subs[1].scripts.OnShow(page.subs[1])
	eq(OPT.status:GetText(), "", "ajustes rápidos")
	page.tabButtons[2].scripts.OnClick(page.tabButtons[2])
	eq(page.tabIndex, 2, "pulsar la pestaña")
end)
test("imán: también a los bordes de la barra, con la pieza a otra escala", function()
	local G, OPT = options()
	local f = OPT.frame
	OPT.Select("quest")
	f.GetEffectiveScale = function() return 2 end
	f.GetRect = function() return 100, 100, 160, 10 end
	-- misión: ancho 40, a la derecha de la barra (borde en 267)
	f.P.quest.GetRect = function() return 534, 200, 80, 20 end
	f.P.quest.GetEffectiveScale = function() return 1 end
	local z = OPT.zones.quest
	G.mouse, G.cx, G.cy = true, 0, 0
	z.scripts.OnMouseDown(z, "LeftButton")
	G.cx = -2 * 48 z.scripts.OnUpdate(z) -- borde derecho a 1 del borde de la barra
	eq(OPT.Get("quest", "x"), -47, "borde derecho con borde derecho")
	eq(OPT.lineV:IsShown(), true, "guía a la vista") eq(OPT.lineV.points[1][4], 80, "en el borde")
	G.shift = true G.cx = -2 * 49 z.scripts.OnUpdate(z)
	eq(OPT.Get("quest", "x"), -49, "con Mayús, libre")
end)

---------------------------------------------------------------------------
-- Etapa 4 · Publicar
---------------------------------------------------------------------------
test("placas al publicar: nueva instalación, usuario actual y otro addon", function()
	eq(PC.FirstRun({ plates = {} }, true, nil), "ON", "nueva")
	eq(PC.FirstRun({ plates = {} }, false, nil), "ASK", "ya usaba Enso")
	eq(PC.FirstRun({ plates = {} }, false, "Plater"), nil, "tiene otras")
	eq(PC.FirstRun({ plates = {} }, true, "Plater"), nil, "nueva, pero tiene otras")
	eq(PC.FirstRun({ plates = { asked = true } }, false, nil), nil, "ya se preguntó")
	eq(PC.FirstRun({ plates = { enabled = true } }, false, nil), nil, "ya las usa")
end)

-- Entrar al juego con las placas apagadas; popup = la pregunta que salió
local function enter(db, o)
	o = o or {}
	local popup
	local G = game({ db = db, loaded = o.loaded })
	G.env.StaticPopupDialogs = {}
	G.env.StaticPopup_Show = function(n) popup = G.env.StaticPopupDialogs[n] end
	G.HUI.db.style = { look = o.new ~= true and "MINIMAL" or nil }
	G.HUI.db.installPending = o.pending
	G.inCombat = o.combat or false
	G.fire("PLAYER_LOGIN")
	G.timers.fire()
	return G, function() return popup end
end

test("placas: a quien ya usaba Enso se le pregunta una vez y SÍ las enciende sin recargar", function()
	local G, popup = enter(OFF())
	local d = assert(popup(), "pregunta")
	G.units.nameplate3 = { name = "Lobo" }
	G.plates.nameplate3 = G.newPlate()
	d.OnAccept()
	local PL, db = G.HUI.modules.Plates, G.HUI.db.plates
	eq(db.enabled, true, "encendidas") eq(db.asked, true, "ya preguntado")
	eq(PL.on, true, "en marcha") eq(PL.active.nameplate3 ~= nil, true, "la que estaba a la vista")
	local _, again = enter(db)
	eq(again(), nil, "no se repite")
end)
test("placas: AHORA NO las deja apagadas, dice dónde están y no se repite", function()
	local G, popup = enter(OFF())
	popup().OnCancel()
	eq(G.HUI.db.plates.enabled, false, "apagadas") eq(G.HUI.db.plates.asked, true, "ya preguntado")
	eq(#G.printed, 1, "dónde encenderlas")
	eq(listens(G, "NAME_PLATE_UNIT_ADDED"), false, "sin eventos")
	local _, again = enter(G.HUI.db.plates)
	eq(again(), nil, "no se repite")
end)
test("placas: la pregunta no sale a quien estrena Enso, con el instalador a medias ni con otro addon", function()
	local _, a = enter(OFF(), { new = true })
	eq(a(), nil, "lo lleva el instalador")
	local _, b = enter(OFF(), { pending = { role = "DPS" } })
	eq(b(), nil, "instalador a medias")
	local G, c = enter(OFF(), { loaded = { Plater = true } })
	eq(c(), nil, "tiene otras")
	eq(G.HUI.db.plates.asked, nil, "si algún día las quita, se le pregunta")
end)
test("placas: en combate, la pregunta espera a que termine", function()
	local G, popup = enter(OFF(), { combat = true })
	eq(popup(), nil, "en combate no")
	G.combat(false)
	eq(popup() ~= nil, true, "al salir")
end)
test("placas: quien ya las tuvo encendidas y las apaga no recibe la pregunta", function()
	local G = boot()
	local db = G.HUI.db.plates
	db.enabled = false
	local _, popup = enter(db)
	eq(popup(), nil, "ya las conoce")
end)
test("placas: del módulo antiguo no queda nada cargado", function()
	local toc = assert(io.open(stub.root .. "Enso.toc")):read("*a")
	eq(toc:find("Modules\\Nameplates.lua", 1, true), nil, "fuera del TOC")
	for path in toc:gmatch("[^\r\n]+%.lua") do
		local src = assert(io.open(stub.root .. path:gsub("\\", "/"))):read("*a")
		eq(src:find("modules.Nameplates", 1, true), nil, path)
		eq(src:find("db.nameplates", 1, true), nil, path)
	end
end)
