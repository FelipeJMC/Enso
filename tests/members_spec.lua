local T = ...
local stub, test, eq = T.stub, T.test, T.eq

---------------------------------------------------------------------------
-- Diseños de grupo y banda (Modules/MemberSkins.lua) con Widgets, Auras,
-- Party.lua y Raid.lua de verdad. opts: pop, frozen, container, party, raid
---------------------------------------------------------------------------
local function loadIn(env, ns, path)
	local chunk = assert(loadfile(stub.root .. path))
	setfenv(chunk, env)
	chunk("Enso", ns)
end
local function new(opts)
	opts = opts or {}
	local G = { units = {}, containers = {}, tests = {}, combat = false, drivers = {} }
	local env = setmetatable({}, { __index = _G })
	env._G, env.unpack = env, unpack
	env.CreateFrame = function(kind, name, parent)
		if kind == "AuraContainer" and not opts.container then error("sin contenedor") end
		local f = stub.frame(kind, parent)
		-- (los miembros guardan su texto de nivel en .level: aquí, aparte)
		local lv = (parent and parent:GetFrameLevel() or 0) + 1
		f.level = nil
		f.GetFrameLevel, f.SetFrameLevel = function() return lv end, function(_, v) lv = v end
		f.GetName = function() return name end
		f.GetEffectiveAlpha = function() return 1 end
		if kind == "AuraContainer" then
			f.AddAuraGroup = function(_, _, flt, o) f.filter, f.o = flt, o end
			f.SetUnit = function(_, u) f.unit = u end
			G.containers[#G.containers + 1] = f
		end
		if name then env[name] = f end
		return f
	end
	env.UIParent = env.CreateFrame("Frame")
	env.UIParent:SetSize(1920, 1080)
	env.PixelUtil = { SetWidth = function(t, w) t:SetWidth(w) end, SetHeight = function(t, h) t:SetHeight(h) end }
	env.Enum = { CustomAuraButtonDispelTypeTextureStyle = { PreserveAsset = 1 } }
	env.issecretvalue = stub.issecret
	env.C_Timer = { After = function(_, fn) fn() end, NewTicker = function() end }
	env.hooksecurefunc = stub.hooksecurefunc
	env.InCombatLockdown = function() return G.combat end
	env.CreateColor = function(r, g, b, a) return { r = r, g = g, b = b, a = a, GetRGB = function() return r, g, b end } end
	env.Mixin = function(t, ...) for i = 1, select("#", ...) do for k, v in pairs((select(i, ...))) do t[k] = v end end return t end
	env.CopyTable = function(t) local o = {} for k, v in pairs(t) do o[k] = v end return o end
	env.RAID_CLASS_COLORS = setmetatable({}, { __index = function() return { r = 0.5, g = 0.6, b = 0.7 } end })
	env.PowerBarColor = { MANA = { r = 0, g = 0, b = 1 }, RAGE = { r = 1, g = 0, b = 0 } }
	env.date = function() return "" end
	for _, n in ipairs({ "RegisterUnitWatch", "UnregisterUnitWatch", "GameTooltip_Hide", "SetPortraitTexture", "GetRaidTargetIndex",
		"PlaySoundFile" }) do env[n] = function() end end
	env.RegisterStateDriver = function(f, _, s) G.drivers[f] = s end
	env.UnregisterStateDriver = function(f) G.drivers[f] = nil end
	local function U(u) return G.units[u] or {} end
	env.UnitExists = function(u) return G.units[u] ~= nil end
	env.UnitName = function(u) return U(u).name or "Nadie" end
	env.UnitLevel = function(u) return U(u).level or 25 end
	env.UnitClass = function(u) return "", U(u).class or "MAGE" end
	env.UnitHealth, env.UnitHealthMax = function(u) return U(u).hp or 100 end, function(u) return U(u).max or 100 end
	env.UnitPower, env.UnitPowerMax = function() return 50 end, function() return 100 end
	env.UnitPowerType = function() return 0, "MANA" end
	env.UnitIsDeadOrGhost = function(u) return U(u).dead or false end
	env.UnitIsConnected = function(u) return not U(u).offline end
	env.UnitIsGroupLeader = function(u) return U(u).leader or false end
	env.UnitGroupRolesAssigned = function(u) return U(u).role or "DAMAGER" end
	env.UnitIsUnit = function(u, v) if G.secretUnit then return stub.secret() end return v == "target" and u == G.target end
	env.UnitInRange = function() return true end
	env.UnitGUID = function(u) return u end
	env.AbbreviateNumbers = function(v) if stub.issecret(v) then return "1.2K" end return tostring(v) end
	env.IsInGroup = function() return (G.size or 0) > 1 end
	env.IsInRaid = function() return true end
	env.GetNumSubgroupMembers = function() return (G.size or 1) - 1 end
	env.GetNumGroupMembers = function() return G.size or 0 end

	local ns, HUI = stub.new({ isMinimal = not opts.pop and not opts.frozen or nil, isAlegre = opts.pop })
	HUI.media = { path = "", white = "W", circleMask = "C", font = "f", fontBold = "fb", agua = {} }
	HUI.colors = {}
	for _, k in ipairs({ "bg", "bgHi", "border", "text", "dim", "led", "ledOff", "accent", "warn", "ink" }) do HUI.colors[k] = { 0.5, 0.5, 0.5, 1 } end
	HUI.modules, HUI.tests = {}, {}
	HUI.db = { style = {}, locked = true, party = opts.party or {}, raid = opts.raid or {} }
	function HUI:NewModule(n) local m = {} self.modules[n] = m return m end
	function HUI:RegisterTest(k, fn) G.tests[k] = fn end
	function HUI:RegisterCommand() end
	function HUI:Print() end
	function HUI:ApplyFrameLook() end
	function HUI:OnAnimChanged() end
	function HUI:SafeRegister(f, ...) for i = 1, select("#", ...) do f:RegisterEvent((select(i, ...))) end end
	function HUI:MakeMovable() end
	function HUI:IconPath(i) return i end
	function HUI:CustomClassIcon() return true end
	function HUI:FrameColor() end
	function HUI:SectionOf() end
	loadIn(env, ns, "Widgets.lua")
	loadIn(env, ns, "Auras.lua")
	for _, k in ipairs({ "AddTrail", "AddFlow", "UpdateFlowLow", "AttachRaidMark" }) do HUI[k] = function() end end
	function HUI:SetBar(bar, v) bar:SetValue(v) end
	function HUI.PercentCurve() return true end
	loadIn(env, ns, "Modules/MemberSkins.lua")
	loadIn(env, ns, "Modules/Party.lua")
	loadIn(env, ns, "Modules/Raid.lua")
	G.env, G.ns, G.HUI, G.MS, G.GD = env, ns, HUI, HUI.MemberSkins, HUI.GroupDesign
	G.PF, G.RD = HUI.modules.Party, HUI.modules.Raid
	return G
end
local function member(G, kind)
	local f = G.env.CreateFrame("Button", nil, G.env.UIParent)
	G.MS:Skin(f, kind)
	G.MS:Apply(f)
	return f
end
local LOOKS = { { false, "A", "LINE" }, { false, "B", "CANVAS" }, { true, "A", "PANEL" }, { true, "B", "CAPSULE" } }
local KINDS = { "party", "20", "40" }

test("miembros: cada estilo ofrece dos diseños y ANTERIOR; grupo, 20 y 40 eligen por separado", function()
	for _, l in ipairs(LOOKS) do
		local G = new({ pop = l[1] })
		if l[2] == "A" then eq(G.MS:Style("party"), l[3], "de serie, A") end
		G.MS:SetChoice("20", l[2])
		eq(G.MS:Style("20"), l[3], "elegido")
		G.MS:SetChoice("20", "OLD")
		eq(G.MS:Style("20"), nil, "anterior") eq(G.MS:Choice("40"), "A", "40, el suyo") eq(G.MS:Choice("party"), "A", "grupo, el suyo")
		eq(#G.MS:Options(), 3, "tres opciones")
	end
	local G = new({ frozen = true })
	eq(G.MS:Style("party"), nil, "estilos congelados: como antes") eq(G.MS:Options(), nil, "sin elección")
	eq(G.MS:Style("boss"), nil, "los jefes no van con esto")
end)

test("miembros: las piezas movidas se guardan por diseño y ANTERIOR queda intacto", function()
	local old = { name = { dx = 32 }, buffs = { show = true, mine = false, dx = 50 } }
	local G = new({ party = { design = old, width = 152, gap = 0 } })
	local GD, MS = G.GD, G.MS
	MS:Seed("party")
	eq(select(3, GD:Get("party", "name")), 0, "LÍNEA no hereda lo movido")
	eq((GD:Get("party", "buffs")), true, "los buffs siguen encendidos") eq(GD:Opt("party", "buffs", "mine"), false, "con su filtro")
	eq(select(3, GD:Get("party", "buffs")), 0, "en su sitio nuevo")
	GD:Set("party", "name", "dx", 7)
	MS:SetChoice("party", "B")
	eq(select(3, GD:Get("party", "name")), 0, "LIENZO, lo suyo")
	MS:SetChoice("party", "OLD")
	eq(select(3, GD:Get("party", "name")), 32, "ANTERIOR, tal cual") eq(G.HUI.db.party.design, old, "misma tabla")
	MS:SetChoice("party", "A")
	eq(select(3, GD:Get("party", "name")), 7, "y al volver, lo de LÍNEA")
	GD:Reset("party")
	MS:Seed("party")
	eq(select(3, GD:Get("party", "name")), 0, "restablecer") eq((GD:Get("party", "buffs")), false, "no vuelve a heredar")
	eq(G.HUI.db.party.design, old, "ni toca lo anterior")
end)

test("miembros: las medidas también son de cada diseño", function()
	local G = new({ party = { width = 152, height = 40, gap = 0, pwWidth = 35 } })
	eq(G.MS:Dim("party", "w"), 150, "de serie, no la antigua") eq(G.MS:Dim("party", "gap"), 9, "ni la separación")
	G.MS:SetDim("party", "w", 180)
	G.MS:SetChoice("party", "B")
	eq(G.MS:Dim("party", "w"), 150, "LIENZO, la suya")
	G.MS:SetChoice("party", "A")
	eq(G.MS:Dim("party", "w"), 180, "LÍNEA") eq(G.HUI.db.party.width, 152, "la antigua, igual")
	G.MS:ResetDims("party")
	eq(G.MS:Dim("party", "w"), 150, "restablecer")
end)

-- Hasta dónde llega lo de la izquierda y dónde empieza lo de la derecha
local function gapRight(G, f)
	local x = select(4, f.name:GetPoint(1))
	local left = x + f.name.w
	if f.levelText ~= "" and (G.GD:Get(f.mkind, "level")) then left = left + 2.5 + f.level:GetStringWidth() end
	if f.leader:IsShown() then left = left + 3 + f.leader:GetWidth() end
	local right = f.geo.w - f.geo.right
	if not f.geo.free then
		if f.status:IsShown() then right = right - f.status:GetStringWidth()
		else
			right = right - f.pct:GetStringWidth()
			if (G.GD:Get(f.mkind, "val")) then right = right - 4 - f.val:GetStringWidth() end
		end
	end
	return right - left
end
test("miembros: el nombre nunca toca lo que tiene a la derecha", function()
	for _, l in ipairs(LOOKS) do
		for _, kind in ipairs(KINDS) do
			local G = new({ pop = l[1] })
			G.MS:SetChoice(kind, l[2])
			local f = member(G, kind)
			for _, u in ipairs({
				{ name = "Aragornelesar", level = 9, leader = true, role = "TANK", hp = 100 },
				{ name = "Aragornelesar", dead = true, hp = 0, level = 22 },
				{ name = "Aragornelesar", offline = true, leader = true },
				{ name = "Ana", role = "HEALER" },
			}) do
				G.units.party1 = u
				G.MS:Update(f, "party1")
				local free = gapRight(G, f)
				if free < 0 then error(("%s %s %s: pisa %.1f"):format(l[3], kind, u.name, free)) end
			end
			eq(f.name.w < 40, true, "el corto no ocupa de más")
		end
	end
end)

test("miembros: muerto o desconectado, la palabra ocupa el sitio del porcentaje", function()
	for _, l in ipairs(LOOKS) do
		local G = new({ pop = l[1] })
		G.MS:SetChoice("party", l[2])
		local f = member(G, "party")
		G.units.party1 = { hp = 60 }
		G.MS:Update(f, "party1")
		eq(f.pct:IsShown(), true, "%") eq(f.status:IsShown(), false, "sin palabra") eq(f.power:IsShown(), true, "recurso")
		G.units.party1.dead = true
		G.MS:Health(f, "party1")
		eq(f.status:GetText(), "Muerto", "muerto") eq(f.pct:IsShown(), false, "sin %") eq(f.val:IsShown(), false, "sin cifra")
		eq(f.power:IsShown(), false, "sin recurso")
		G.units.party1.dead, G.units.party1.offline = false, true
		G.MS:Health(f, "party1")
		eq(f.status:GetText(), "Desconectado", "desconectado")
		G.units.party1.offline = false
		G.MS:Health(f, "party1")
		eq(f.pct:IsShown(), true, "vuelve") eq(f.status:IsShown(), false, "sin palabra")
	end
end)

test("miembros: rojo con poca vida, y con la vida secreta nada falla", function()
	local G = new()
	local f = member(G, "party")
	G.units.party1 = { hp = 20 }
	G.MS:Update(f, "party1")
	eq(f.pct.tc[2] < 0.5, true, "rojo")
	G.units.party1.hp = 80
	G.MS:Health(f, "party1")
	eq(f.pct.tc[2], 1, "blanco")
	G.env.UnitHealthPercent = function(_, _, curve)
		if curve == true then return 20 end
		return { GetRGB = function() return 1, 0.42, 0.37 end }
	end
	G.env.C_CurveUtil = { CreateColorCurve = function() return { AddPoint = function() end } end }
	G.units.party1.hp, G.units.party1.max = stub.secret(), stub.secret()
	G.MS:Health(f, "party1")
	eq(f.pct.tc[2], 0.42, "lo decide la curva del juego") eq(f.val:GetText(), "1.2K", "la cifra la escribe el juego")
	-- sin curva: blanco, sin error
	local G2 = new()
	local f2 = member(G2, "party")
	G2.units.party1 = { hp = stub.secret(), max = stub.secret() }
	G2.MS:Update(f2, "party1")
	eq(f2.pct.tc[2], 1, "sin curva, blanco")
end)

test("miembros: objetivo, también si el juego lo da secreto", function()
	local G = new()
	local f = member(G, "party")
	G.units.party1, G.target = {}, "party1"
	G.MS:Target(f, "party1")
	eq(f.mark.on:GetAlpha(), 1, "marcado")
	G.target = nil
	G.MS:Target(f, "party1")
	eq(f.mark.on:GetAlpha(), 0, "sin marcar")
	G.secretUnit = true
	G.MS:Target(f, "party1")
	eq(stub.issecret(f.mark.on.alphaFromBool[1]), true, "lo decide el juego")
	eq(f.arrowL:IsShown(), true, "flechas en LÍNEA")
	G.GD:Set("party", "mark", "arrows", false)
	G.MS:Apply(f)
	eq(f.arrowL:IsShown(), false, "y se quitan")
end)

test("miembros: nivel y recurso según la opción; en banda, recurso solo de sanadores", function()
	local G = new()
	local f = member(G, "party")
	G.units.party1 = { level = 25 }
	G.MS:Update(f, "party1")
	eq(f.level:GetText(), "", "el tuyo no se repite")
	G.GD:Set("party", "level", "when", "ALWAYS")
	G.MS:Update(f, "party1")
	eq(f.level:GetText(), "25", "siempre")
	eq(f.power:IsShown(), true, "grupo: todos")
	local r = member(G, "20")
	G.MS:Update(r, "party1")
	eq(r.power:IsShown(), false, "banda: daño, sin recurso") eq(r.role:IsShown(), false, "ZEN: sin icono de daño")
	G.units.party1.role = "HEALER"
	G.MS:Update(r, "party1")
	eq(r.power:IsShown(), true, "sanador, sí") eq(r.role:IsShown(), true, "con su icono")
	eq((G.GD:Get("20", "level")), false, "nivel apagado de serie") eq((G.GD:Get("party", "level")), true, "en grupo no")
	G.GD:Set("20", "level", "show", true)
	eq((G.GD:Get("20", "level")), true, "se enciende")
	G.GD:Set("20", "power", "who", "ALL")
	G.units.party1.role = "DAMAGER"
	G.MS:Update(r, "party1")
	eq(r.power:IsShown(), true, "recurso de todos")
	G.MS:SetDim("20", "pw", 0)
	G.MS:Apply(r)
	G.MS:Update(r, "party1")
	eq(r.power:IsShown(), false, "alto 0 = sin recurso")
end)

test("miembros: disipable, iconos y un borde que tiñe el juego", function()
	for _, l in ipairs(LOOKS) do
		local G = new({ pop = l[1], container = true })
		G.MS:SetChoice("party", l[2])
		local f = member(G, "party")
		G.MS:AddDispel(f, "party1")
		eq(#G.containers, 2, "dos contenedores")
		local edge = f.dispelEdge
		eq(edge.filter, "HARMFUL|RAID", "los que tú disipas") eq(edge.o.maxFrameCount, 1, "uno basta")
		local b, tinted = stub.frame("Button"), 0
		b.AddDispelTypeTexture = function() tinted = tinted + 1 end
		edge.o.initializeFrame(b)
		eq(tinted, l[1] and 1 or 4, "lados teñidos") eq(b.w, 1, "el botón no estorba")
		G.MS:DispelUnit(f, "party3")
		eq(edge.unit, "party3", "sigue a su unidad") eq(f.dispel.unit, "party3", "los iconos también")
	end
	local G = new()
	local f = member(G, "party")
	G.MS:AddDispel(f, "party1")
	eq(f.dispel, nil, "sin contenedor del juego no hay nada, ni error")
	eq(G.MS:BuffShift(f, "RIGHT") > 18, true, "los buffs dejan sitio a un icono") eq(G.MS:BuffShift(f, "TOP"), 0, "solo a la derecha")
end)

test("grupo: con otro diseño elegido, los marcos de verdad esperan a la recarga", function()
	local G = new({ pop = true })
	G.size = 3
	for _, u in ipairs({ "player", "party1", "party2" }) do G.units[u] = { name = u } end
	G.PF:Enable()
	local f = G.PF.frames[2]
	eq(f.mstyle, "PANEL", "de serie en POP") eq(f.name:GetText(), "party1", "pintado")
	eq(G.PF.head:IsShown(), true, "panel") eq(G.PF.head.h, 3 * 40 - 3 + 15, "tan alto como tres")
	G.size = 5
	G.PF:UpdateAll()
	eq(G.PF.head.h, 5 * 40 - 3 + 15, "y como cinco")
	G.MS:SetChoice("party", "B")
	f.w = 1
	G.PF:ApplySize()
	eq(f.w, 1, "ni se toca") eq(f.mstyle, "PANEL", "sigue el de antes")
	G.MS:SetChoice("party", "A")
	G.PF:ApplySize()
	eq(f.w, 161, "al volver, sí")
	G.MS:SetDim("party", "w", 200)
	G.PF:ApplySize()
	eq(f.w, 200, "medida en vivo")
	G.size = 1
	G.PF:UpdateAll()
	eq(G.PF.head:IsShown(), false, "solo, sin panel")
end)

test("grupo: la prueba pinta los cinco y al salir vuelven los de verdad", function()
	for _, l in ipairs(LOOKS) do
		local G = new({ pop = l[1], party = { skin = l[2] == "B" and "B" or nil } })
		G.units.player = { name = "Yo" }
		G.PF:Enable()
		G.tests.party()
		eq(G.PF.frames[1].name:GetText(), "Masakari", l[3] .. ": muestra")
		eq(G.PF.frames[3].mark.on:GetAlpha(), 1, "un objetivo") eq(G.PF.frames[4].dispFake:IsShown(), true, "un disipable")
		eq(G.PF.frames[5].status:GetText(), "Muerto", "un muerto")
		G.PF:ApplySize()
		eq(G.PF.frames[1].name:GetText(), "Masakari", "cambiar una medida no saca los de verdad")
		G.tests.party()
		eq(G.PF.frames[1].name:GetText(), "Yo", "los tuyos") eq(G.PF.frames[4].dispFake:IsShown(), false, "sin muestra")
	end
end)

test("grupo: ANTERIOR sigue siendo el de la 1.9.1", function()
	for _, pop in ipairs({ false, true }) do
		local G = new({ pop = pop, party = { skin = "OLD", width = 200 } })
		G.units.player = { name = "Yo", dead = true }
		G.PF:Enable()
		local f = G.PF.frames[1]
		eq(f.mstyle, nil, "piel antigua") eq(f.w, 200, "medida antigua") eq(G.PF.head, nil, "sin panel")
		eq(f.status:GetText(), pop and "Muerto" or "DEAD", "estado de antes")
		eq(G.GD:HasPart("party", "mark"), false, "sin piezas nuevas") eq(G.GD:HasPart("party", "port"), pop, "retrato, como antes")
	end
end)

-- Mete miembros en la cabecera de un grupo, como hace el juego
local function fill(G, h, units)
	for i, u in ipairs(units) do
		local b = h:GetAttribute("child" .. i) or G.env.CreateFrame("Button", h:GetName() .. "UnitButton" .. i, h)
		b:SetAttribute("unit", u)
		h:SetAttribute("child" .. i, b)
		G.units[u] = G.units[u] or { name = u }
	end
	local i = #units + 1
	while h:GetAttribute("child" .. i) do h:GetAttribute("child" .. i):SetAttribute("unit", nil) i = i + 1 end
end
test("banda: una cabecera por grupo, encadenadas; las vacías no ocupan", function()
	local G = new({ pop = true, container = true })
	G.RD:Enable()
	eq(#G.RD.headers, 16, "ocho para 20 y ocho para 40")
	local h1, h2, h3 = G.RD.headers[1], G.RD.headers[2], G.RD.headers[3]
	eq(h2:GetAttribute("groupFilter"), "2", "solo su grupo") eq(h2:GetAttribute("minWidth"), 0.1, "vacía, sin ancho")
	eq(select(2, h2:GetPoint(1)), h1, "pegada a la anterior")
	fill(G, h1, { "raid1", "raid2" })
	fill(G, h3, { "raid3" })
	G.RD:ScanChildren()
	local b = h1:GetAttribute("child1")
	eq(b.mstyle, "PANEL", "con su piel") eq(b.name:GetText(), "raid1", "pintado") eq(b.dispelEdge.unit, "raid1", "disipables")
	eq(h1.huiHead:IsShown(), true, "grupo 1") eq(h1.huiHead.text:GetText(), "Grupo 1", "con su número")
	eq(h1.huiHead.h, 2 * 26 - 2 + 12, "panel de dos") eq(h2.huiHead:IsShown(), false, "el 2, vacío") eq(h3.huiHead:IsShown(), true, "el 3")
	-- en combate entra otro y se va el del 3
	G.combat = true
	fill(G, h1, { "raid1", "raid2", "raid4" })
	fill(G, h3, {})
	G.RD:ScanChildren()
	eq(h1.huiHead.h, 3 * 26 - 2 + 12, "crece en combate") eq(h3.huiHead:IsShown(), false, "y el 3 se vacía")
	eq(h1:GetAttribute("child3").name:GetText(), "raid4", "el nuevo se ve")
	eq(h1:GetAttribute("child3").dispel, nil, "sus disipables esperan")
	G.combat = false
	G.RD:FlushScripts()
	eq(h1:GetAttribute("child3").dispelEdge.unit, "raid4", "al salir, los tiene")
end)
test("banda: medidas en vivo, y ANTERIOR con sus dos cabeceras", function()
	local G = new({ raid = { skin40 = "OLD", w40 = 70 } })
	G.RD:Enable()
	eq(#G.RD.headers, 9, "ocho de 20 y una de 40")
	local h1, h2, old = G.RD.headers[1], G.RD.headers[2], G.RD.headers[9]
	eq(old:GetAttribute("groupBy"), "GROUP", "como antes") eq(old.huiHead, nil, "sin etiqueta")
	fill(G, h1, { "raid1" })
	fill(G, old, { "raid2" })
	G.units.raid2.name = "Ana"
	G.RD:ScanChildren()
	G.MS:SetDim("20", "cgap", 30)
	G.MS:SetDim("20", "w", 120)
	G.RD:ApplySize()
	eq(h1:GetAttribute("child1").w, 120, "ancho") eq(select(4, h2:GetPoint(1)), 30, "separación de grupos")
	eq(old:GetAttribute("child1").w, 70, "la otra, la suya") eq(old:GetAttribute("child1").name:GetText(), "ANA", "piel antigua")
	G.MS:SetChoice("20", "B")
	G.MS:SetDim("20", "w", 60)
	G.RD:ApplySize()
	eq(h1:GetAttribute("child1").w, 120, "otro diseño: espera a la recarga")
end)
test("banda de prueba: veinte en cuatro grupos, y al cambiar de diseño cambia", function()
	local G = new({ raid = { design20 = { buffs = { show = true } } } })
	G.RD:Enable()
	G.tests.raid()
	local s = G.RD.preview.skin
	eq(s.mstyle, "LINE", "LÍNEA") eq(#s.ghosts, 19, "veinte") eq(#s.heads, 4, "cuatro grupos")
	eq(s.heads[4].text:GetText(), "GRUPO 4", "con número") eq(s.buffBlock.fake, true, "buffs de muestra")
	eq(s.ghosts[14].status:GetText(), "Desc.", "desconectado")
	G.tests.raid()
	G.MS:SetChoice("20", "B")
	G.tests.raid()
	eq(G.RD.preview.skin.mstyle, "CANVAS", "LIENZO sin recargar")
	G.tests.raid()
	G.MS:SetChoice("20", "OLD")
	G.tests.raid()
	eq(#G.RD.preview.members, 20, "los de antes")
end)

---------------------------------------------------------------------------
-- El selector DISEÑO, con el diseñador de verdad (Modules/Config.lua)
---------------------------------------------------------------------------
local function designer(opts)
	local G = new(opts)
	local HUI, env = G.HUI, G.env
	HUI.BAR_TEXTURES, HUI.FRAME_COLOR_KEYS, HUI.FONTS = { "FLAT" }, {}, { { key = "BARLOW", name = "B", bold = "b" } }
	env.StaticPopupDialogs, env.GameTooltip = {}, stub.frame("Frame")
	env.geterrorhandler = function() return error end
	function HUI:ShowLabel(s) return s end
	function HUI:TacFont(fs) return fs end
	for _, n in ipairs({ "FitText", "Sound", "SetFont", "OnRestyle" }) do HUI[n] = function() end end
	loadIn(env, G.ns, "Modules/Config.lua")
	local CF = HUI.modules.Config
	CF.NeedReload = function() G.reload = (G.reload or 0) + 1 end
	CF.AppearanceCard = function(_, _, _, y) return { Refresh = function() end, SetShown = function() end }, y end
	CF.RefreshAppearance = function() end
	local host = stub.frame("Frame")
	local page = env.CreateFrame("Frame", nil, host)
	page.cardHost, page.sections, page.words = host, {}, {}
	G.PF:Enable()
	G.RD:Enable()
	CF:BuildMemberDesigner(page, "gd", { "party", "20", "40" }, "GRUPO Y BANDA")
	local S = CF.mdes.gd
	CF:RefreshMemberDesigner(S)
	-- pulsar un botón de una fila por su valor
	function G.click(v)
		for _, r in ipairs(S.rows) do
			for _, b in ipairs(r.buttons or {}) do
				if b.value == v then b.scripts.OnClick(b) return true end
			end
		end
		error("no hay botón " .. tostring(v))
	end
	function G.chips()
		local t = {}
		for _, b in ipairs(S.chips) do if b.shown then t[b.key] = true end end
		return t
	end
	return G, S, CF
end
test("diseñador: DISEÑO cambia la muestra al momento, solo la de ese marco, y pide recargar", function()
	local G, S = designer()
	local party, twenty = S.previews.party, S.previews["20"]
	eq(party.mstyle, "LINE", "de serie") eq(G.chips().mark, true, "con sus piezas") eq(G.chips().port, nil, "sin retrato en ZEN")
	G.click("B")
	eq(S.previews.party.mstyle, "CANVAS", "LIENZO") eq(party:IsShown(), false, "la otra, fuera")
	eq(S.previews["20"], twenty, "la de 20 no se toca") eq(G.reload, 1, "recargar")
	eq(G.HUI.db.party.skin, "B", "guardado") eq(G.HUI.db.raid.skin20, nil, "la banda, no")
	G.click("B")
	eq(G.reload, 1, "pulsar el mismo no hace nada")
	S.sel = "mark"
	G.click("OLD")
	eq(S.previews.party.mstyle, nil, "ANTERIOR") eq(S.sel, "name", "la pieza que ya no existe se suelta")
	eq(G.chips().mark, nil, "ni sale su botón") eq(G.chips().name, true, "el nombre, sí")
	G.click("20")
	eq(S.previews["20"]:IsShown(), true, "la de 20 a la vista") eq(S.previews["20"].mstyle, "LINE", "con el suyo")
	eq(G.chips().mark, true, "y sus piezas")
	G.click("OLD")
	eq(G.HUI.db.raid.skin20, "OLD", "20") eq(G.HUI.db.raid.skin40, nil, "40, no")
end)
test("diseñador: los cuatro diseños y ANTERIOR se dibujan en los tres marcos, pieza a pieza", function()
	for _, pop in ipairs({ false, true }) do
		for _, k in ipairs(KINDS) do
			local G, S, CF = designer({ pop = pop })
			G.click(k)
			for _, d in ipairs({ "B", "OLD", "A" }) do
				G.click(d)
				for part in pairs(G.chips()) do
					S.sel = part
					CF:RefreshMemberDesigner(S)
					eq(S.hits[part]:IsShown(), true, k .. " " .. d .. " " .. part)
				end
			end
		end
	end
end)
test("diseñador: los estilos congelados no enseñan DISEÑO", function()
	local _, S = designer({ frozen = true })
	eq(S.skins, nil, "sin selector") eq(S.previews.party.mstyle, nil, "los de siempre")
end)
