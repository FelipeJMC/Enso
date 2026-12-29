local T = ...
local stub, test, eq = T.stub, T.test, T.eq

---------------------------------------------------------------------------
-- Zona de juego (HUI.ZoneFor, db.zone) y colocación en pantallas anchas, con
-- Arrange.lua de verdad y paneles de tamaño real.
---------------------------------------------------------------------------
local PANELS = {
	bar1 = { 443, 47 }, bar2 = { 443, 47 }, bar3 = { 443, 47 }, bar8 = { 443, 47 },
	side = { 227, 83 }, bar5 = { 227, 83 }, side2 = { 227, 83 }, bar7 = { 227, 83 },
	console = { 776, 40 }, classpanel = { 300, 40 }, mountbar = { 190, 36 }, professions = { 180, 36 },
	consumables = { 148, 210 }, ammo = { 120, 30 }, camp = { 140, 36 }, stance = { 180, 36 },
	pet = { 288, 36 }, unitpet = { 176, 41 }, cast_player = { 220, 22 }, cast_target = { 220, 22 },
	ufcircle = { 150, 150 }, ufplayer = { 275, 40 }, uftarget = { 275, 40 }, unittot = { 192, 30 },
	cd1ess = { 340, 40 }, cd1uti = { 280, 30 }, cd1buff = { 300, 30 }, extra = { 64, 64 }, skyriding = { 220, 20 },
	party = { 152, 200 }, raid20 = { 400, 160 }, raid40 = { 400, 220 }, bosses = { 220, 200 }, unitfocus = { 220, 40 },
	meter = { 319, 220 }, meter2 = { 319, 220 }, cxmap = { 264, 264 }, buffs = { 300, 36 }, menu = { 260, 30 },
	reminders = { 200, 40 }, loot = { 220, 120 }, lootfeed = { 220, 120 }, swing = { 200, 20 }, threat = { 200, 140 },
}
local SCREENS = { { 1920, 1080 }, { 2560, 1440 }, { 2730.67, 1536 }, { 2580, 1080 } }

local function frame(w, h, point, x, y, sys)
	local f = { w = w, h = h, scale = 1, point = point, x = x, y = y, system = sys, systemIndex = 0 }
	f.GetWidth, f.GetHeight = function() return w end, function() return h end
	f.IsShown = function() return true end
	return f
end
local function build(w, h, files)
	local env = {
		ChatFrame1 = frame(400, 180, "BOTTOMLEFT", 8, 40, 1), MinimapCluster = frame(200, 200, "TOPRIGHT", -8, -8),
		EssentialCooldownViewer = frame(340, 46, "CENTER", 0, 0, 2), UtilityCooldownViewer = frame(280, 34, "CENTER", 0, 0, 3),
		BuffIconCooldownViewer = frame(300, 36, "CENTER", 0, 0, 4), BuffBarCooldownViewer = frame(200, 60, "CENTER", 0, 0, 5),
		EncounterBar = frame(300, 28, "CENTER", 0, 0, 6), TalkingHeadFrame = frame(500, 120, "TOP", 0, 0, 7),
		DebuffFrame = frame(300, 36, "TOPRIGHT", 0, 0, 8), ObjectiveTrackerFrame = frame(280, 400, "TOPRIGHT", -8, -230, 9),
		VehicleSeatIndicator = frame(100, 100, "TOPRIGHT", 0, 0, 10),
	}
	env._G = env
	local HUI, G = T.arrangeEnv({ w = w, h = h, env = env, files = files })
	HUI.modules = {}
	function HUI:Print() end
	HUI.ConsoleThin, HUI.ConsoleLayout = function() return true end, function() return "NONE" end
	for k, s in pairs(PANELS) do G.add(k, s[1], s[2]) end
	return HUI, G, env
end

local function sorted(t)
	local k = {}
	for x in pairs(t) do k[#k + 1] = x end
	table.sort(k)
	return k
end
-- dónde queda cada panel, en una línea
local function where(HUI)
	local out = {}
	for _, k in ipairs(sorted(HUI.movables)) do
		local l, b = HUI:ScreenRect(HUI.movables[k])
		out[#out + 1] = ("%s:%.1f,%.1f"):format(k, l, b)
	end
	local ok, t = pcall(HUI.EditModeTargets, HUI)
	if not ok then error(t, 0) end
	for i, e in ipairs(t.list) do out[#out + 1] = ("em%d:%s,%.1f,%.1f"):format(i, e.point, e.x, e.y) end
	return table.concat(out, " ")
end
-- todas las distribuciones y las dos plantillas por rol, en cada pantalla
local function shots(files)
	local out = {}
	for _, s in ipairs(SCREENS) do
		for _, id in ipairs({ "CENTER", "HEALER", "FOCUS", "COMPACT", "WINGS", "MINIMAL", "DPS", "HEAL" }) do
			local HUI = build(s[1], s[2], files)
			if #id > 4 then HUI:Arrange(id) else HUI:ApplyRoleTemplate(id) end
			out[("%s@%d"):format(id, s[1])] = where(HUI)
		end
	end
	return out
end

-- (la instantánea se sacó del Arrange.lua de la 1.5.0: tests/zone_snapshot.lua)
if T.takeSnapshot then return T.takeSnapshot(shots, sorted) end

test("zona: sin zona, todas las distribuciones quedan como en la 1.5.0", function()
	local want, got = dofile(stub.root .. "tests/zone_snapshot.lua"), shots()
	for k, v in pairs(want) do eq(got[k], v, k) end
end)

---------------------------------------------------------------------------
-- Barras del plan (HUI:PlaceBars): nada se pisa
---------------------------------------------------------------------------
-- (en ZEN y POP no hay consola: su panel existe pero no se ve)
local function zen(...)
	local HUI, G, env = build(...)
	HUI.movables.console = nil
	return HUI, G, env
end
local BAR_KEYS = { "bar1", "bar2", "bar3", "side", "bar5", "side2", "bar7", "bar8" }
local function plan(n, rects, mode)
	local p = { mode = mode or "ENSO", on = {}, bars = {}, rects = rects or {}, toggles = {} }
	for i = 1, n do p.on[i] = true end
	return p
end
-- avisos que solo salen un momento y pueden compartir sitio entre ellos
local function overlaps(HUI, on)
	local bad = {}
	for i, k in ipairs(BAR_KEYS) do
		if on[i] then
			local l, b, w, h = HUI:ScreenRect(HUI.movables[k])
			for _, o in ipairs(sorted(HUI.movables)) do
				local isBar
				for j, x in ipairs(BAR_KEYS) do if x == o then isBar = j end end
				if o ~= k and not (isBar and (not on[isBar] or isBar < i)) then
					local ol, ob, ow, oh = HUI:ScreenRect(HUI.movables[o])
					if ol < l + w - 0.5 and ol + ow > l + 0.5 and ob < b + h - 0.5 and ob + oh > b + 0.5 then bad[#bad + 1] = k .. "/" .. o end
				end
			end
		end
	end
	return table.concat(bad, " ")
end
local function outside(HUI, w, h, l0, r0, sides)
	local bad = {}
	for _, k in ipairs(sorted(HUI.movables)) do
		local l, b, pw, ph = HUI:ScreenRect(HUI.movables[k])
		if l < (l0 or 0) - 0.5 or l + pw > (r0 or w) + 0.5 or not sides and (b < -0.5 or b + ph > h + 0.5) then bad[#bad + 1] = ("%s:%.0f,%.0f"):format(k, l, b) end
	end
	return table.concat(bad, " ")
end

test("barras: ninguna combinación pisa nada", function()
	for _, s in ipairs({ { 1920, 1080 }, { 2560, 1440 }, { 3440, 1440 } }) do
		for n = 1, 8 do
			for _, role in ipairs({ "DPS", "HEAL" }) do
				local HUI = zen(s[1], s[2])
				HUI.db.barPlan = plan(n)
				HUI:ApplyRoleTemplate(role)
				local what = ("%dx%d %d %s"):format(s[1], s[2], n, role)
				eq(overlaps(HUI, HUI.db.barPlan.on), "", what)
				eq(outside(HUI, s[1], s[2]), "", what .. ", dentro de la pantalla")
			end
		end
	end
end)
test("barras: apiladas al centro y los bloques a los lados", function()
	local HUI = zen(2560, 1440)
	HUI.db.barPlan = plan(8)
	HUI:ApplyRoleTemplate("DPS")
	local at = {}
	for _, k in ipairs(BAR_KEYS) do
		local l, b, w = HUI:ScreenRect(HUI.movables[k])
		at[k] = { c = l + w / 2, b = b }
	end
	for _, k in ipairs({ "bar1", "bar2", "bar3", "bar8" }) do eq(at[k].c, 1280, k .. " centrada") end
	assert(at.bar1.b < at.bar2.b and at.bar2.b < at.bar3.b and at.bar3.b < at.bar8.b, "en orden desde abajo")
	eq(at.side.b, at.bar1.b, "4 a ras de la 1") eq(at.side.c - 1280, 1280 - at.bar5.c, "4 y 5 en espejo")
	eq(at.side2.c, at.side.c, "6 sobre 4") eq(at.bar7.c, at.bar5.c, "7 sobre 5")
	assert(at.side.c < 1280 and at.side2.b > at.side.b, "4 a la izquierda, 6 encima")
end)
test("barras: el bloque de combate sube entero", function()
	local function ys(n)
		local HUI = zen(1920, 1080)
		HUI.db.barPlan = plan(n)
		HUI:ApplyRoleTemplate("DPS")
		local t = {}
		for _, k in ipairs({ "ufplayer", "uftarget", "ufcircle", "cd1ess", "cast_player", "unittot" }) do t[k] = select(2, HUI:ScreenRect(HUI.movables[k])) end
		return t
	end
	local a, b = ys(1), ys(8)
	local d = b.ufplayer - a.ufplayer
	assert(d > 20, "sube")
	for k in pairs(a) do assert(math.abs(b[k] - a[k] - d) < 0.01, k .. " sube lo mismo") end
end)
test("barras: donde las tenía conserva el centro", function()
	local HUI = zen(1920, 1080)
	HUI.movables.side.w, HUI.movables.side.h = 47, 443 -- vertical
	HUI.db.barPlan = plan(4, { bar4 = { cx = 0.97, cy = 0.5 }, bar1 = { cx = 0.5, cy = 0.02 } }, "SAME")
	HUI:ApplyRoleTemplate("DPS")
	local l, b, w, h = HUI:ScreenRect(HUI.movables.side)
	assert(math.abs(l + w / 2 - 0.97 * 1920) < 1 and math.abs(b + h / 2 - 540) < 1, "la 4 en su sitio")
	local _, b1 = HUI:ScreenRect(HUI.movables.bar1)
	eq(b1, 8, "la 1 no se sale por abajo")
	eq(overlaps(HUI, HUI.db.barPlan.on), "", "se aparta lo de Enso")
	eq(outside(HUI, 1920, 1080), "", "dentro de la pantalla")
end)
test("barras: lo oculto por la persona no reserva sitio y lo preparado queda encima", function()
	local HUI = zen(1920, 1080)
	HUI.db.barPlan = plan(2)
	HUI:ApplyRoleTemplate("DPS")
	local _, b2, _, h2 = HUI:ScreenRect(HUI.movables.bar2)
	local _, b3 = HUI:ScreenRect(HUI.movables.bar3)
	eq(b3, b2 + h2, "la 3, si aparece, encima de la 2")
end)

---------------------------------------------------------------------------
-- Zona de juego
---------------------------------------------------------------------------
local function near(a, b, what, tol)
	assert(type(a) == "number" and math.abs(a - b) < (tol or 0.001), ("%s: %s, se esperaba %s"):format(what, tostring(a), tostring(b)))
end
test("zona: solo en pantallas más anchas que 2:1", function()
	local HUI = build(1920, 1080)
	eq(HUI.ZoneFor(2560, 1440), nil, "16:9") eq(HUI.ZoneFor(2160, 1080), nil, "2:1")
	near(HUI.ZoneFor(3440, 1440), 0.744, "21:9") near(HUI.ZoneFor(5120, 1440), 0.5, "32:9")
	near(select(2, HUI.ZoneFor(3440, 1440)), 0.6, "mínimo") near(select(2, HUI.ZoneFor(5120, 1440)), 0.5, "mínimo 32:9")
	HUI.db.zone = 0.7
	local l, w = HUI:ZoneRect()
	eq(l, 0, "una zona guardada no cuenta en 16:9") eq(w, 1920, "todo el ancho")
end)
test("zona: en 3440 y 5120 todo cabe dentro y sigue centrado", function()
	for _, s in ipairs({ { 3440, 0.744 }, { 3440, 0.6 }, { 3440, 0.87 }, { 5120, 0.5 }, { 5120, 0.75 } }) do
		local l0 = s[1] * (1 - s[2]) / 2
		for _, id in ipairs({ "CENTER", "HEALER", "FOCUS", "COMPACT", "WINGS", "MINIMAL", "DPS", "HEAL" }) do
			local HUI = build(s[1], 1440)
			HUI.db.zone = s[2]
			if #id > 4 then HUI:Arrange(id) else HUI:ApplyRoleTemplate(id) end
			local what = ("%s %d %.2f"):format(id, s[1], s[2])
			-- (solo los lados: la plantilla de ALAS trae paneles bajo el borde de abajo)
			eq(outside(HUI, s[1], 1440, l0, s[1] - l0, true), "", what)
			for _, e in ipairs(HUI:EditModeTargets().list) do
				local half = e.f.w
				if e.point:find("RIGHT") then assert(s[1] + e.x <= s[1] - l0 + 0.5, what .. " Modo Edición, derecha")
				elseif e.point:find("LEFT") then assert(e.x >= l0 - 0.5, what .. " Modo Edición, izquierda " .. e.x)
				else assert(math.abs(e.x) + half / 2 <= s[1] / 2 - l0 + 0.5, what .. " Modo Edición, centro") end
			end
		end
	end
end)
test("zona: en 3440 con la zona de serie sale lo mismo que en 2560", function()
	local a, b = zen(2560, 1440), zen(3440, 1440)
	b.db.zone = b.ZoneFor(3440, 1440)
	for _, HUI in ipairs({ a, b }) do HUI.db.barPlan = plan(6) HUI:ApplyRoleTemplate("DPS") end
	for _, k in ipairs(sorted(a.movables)) do
		local l1, b1 = a:ScreenRect(a.movables[k])
		local l2, b2 = b:ScreenRect(b.movables[k])
		near(l2 - 440, l1, k, 0.5) near(b2, b1, k .. " alto", 0.5)
	end
end)
test("zona: ninguna combinación de barras pisa nada", function()
	for n = 1, 8 do
		for _, role in ipairs({ "DPS", "HEAL" }) do
			local HUI = zen(3440, 1440)
			HUI.db.zone, HUI.db.barPlan = 0.744, plan(n)
			HUI:ApplyRoleTemplate(role)
			eq(overlaps(HUI, HUI.db.barPlan.on), "", n .. " " .. role)
			eq(outside(HUI, 3440, 1440, 440, 3000), "", n .. " " .. role .. " dentro")
		end
	end
end)
test("zona: donde las tenía, dentro de la zona", function()
	local HUI = zen(3440, 1440)
	HUI.db.zone = 0.744
	HUI.db.barPlan = plan(4, { bar4 = { cx = 0.98, cy = 0.5 }, bar1 = { cx = 0.4, cy = 0.1 } }, "SAME")
	HUI:ApplyRoleTemplate("DPS")
	local l, _, w = HUI:ScreenRect(HUI.movables.side)
	near(l + w, 3440 - 440.3, "la del borde, al borde de la zona", 9)
	local l1, _, w1 = HUI:ScreenRect(HUI.movables.bar1)
	near(l1 + w1 / 2, 1376, "la que cabe, en su centro", 1)
end)
test("zona: cambiarla mueve los lados, respeta lo tuyo y se puede deshacer", function()
	local HUI = zen(3440, 1440)
	HUI:ApplyRoleTemplate("DPS")
	local function at(k) local l, b, w = HUI:ScreenRect(HUI.movables[k]) return l, b, w end
	HUI:PlaceFrame(HUI.movables.meter, "BOTTOMRIGHT", -30, 500)
	HUI:PlaceFrame(HUI.movables.ufplayer, "BOTTOM", -260, 333)
	eq(HUI:SetZone(0.744), true, "cambia") near(HUI.db.zone, 0.744, "guardada")
	local l, b, w = at("meter")
	near(l + w, 3440 - 440.3 - 30, "el medidor, a la misma distancia del lado", 1) near(b, 500, "misma altura", 0.5)
	local pl, _, pw = at("ufplayer")
	near(pl + pw / 2, 1720 - 260, "Player no se mueve", 0.5)
	eq(outside(HUI, 3440, 1440, 440, 3000), "", "todo dentro")
	eq(HUI.layoutName, "A", "mismo perfil")
	eq(HUI:SetZone(0.744), false, "la misma: nada")
	eq(HUI:SetZone(1), true, "a los bordes") eq(HUI.db.zone, nil, "sin zona")
	l, b, w = at("meter")
	near(l + w, 3410, "de vuelta a su borde", 1)
end)
test("zona: el chat vuelve a donde estaba", function()
	local HUI = build(3440, 1440)
	eq(HUI:ChatLeft(35), 35, "sin zona") eq(HUI.db.zoneChat, nil, "nada que recordar")
	HUI.db.zone = 0.6
	local x = HUI:ChatLeft(35)
	near(x, 688 + 8, "dentro") near(HUI:ChatLeft(x), x, "otra vez: igual")
	HUI.db.zone = 0.8
	near(HUI:ChatLeft(x), 344 + 8, "zona más ancha")
	HUI.db.zone = nil
	eq(HUI:ChatLeft(352), 35, "sin zona, donde estaba")
end)
test("zona: lo de dentro de la barra de datos, en la zona; el fondo no", function()
	local HUI, G = build(3440, 1440, { "Setup.lua", "Before.lua", "Modules/Arrange.lua", "Modules/DataBar.lua" })
	local DB = G.mods.DataBar
	local bar = { GetWidth = function() return 3440 end, GetEffectiveScale = function() return 1 end }
	local function cell(w)
		local c = { w = w }
		function c:GetWidth() return w end
		function c:ClearAllPoints() c.p = nil end
		function c:SetShown() end
		function c:IsShown() return true end
		function c:SetPoint(...) c.p = { ... } end
		return c
	end
	local self = { bar = bar, codeCell = cell(66), menuHost = cell(300), SIDES = { "LEFT", "CENTER", "RIGHT" },
		cells = { a = cell(100), b = cell(200), c = cell(150) },
		Lanes = function() return { LEFT = { "a" }, CENTER = { "b" }, RIGHT = { "c" } } end }
	for _, z in ipairs({ 1, 0.744 }) do
		HUI.db.zone = z
		DB.AnchorCells(self, true)
		local x0 = 3440 * (1 - z) / 2
		near(self.codeCell.p[4], x0, "izquierda") near(self.menuHost.p[4], -x0, "derecha")
		near(self.cells.b.p[4] + 100, 1720, "centro")
	end
end)
test("zona: dos barras verticales en el borde siguen una al lado de la otra", function()
	for _, c in ipairs({ { 3440, 1440, 0.744 }, { 3440, 1440, 0.6 }, { 5120, 1440, 0.5 }, { 3440, 1440 }, { 1920, 1080 } }) do
		for _, side in ipairs({ "RIGHT", "LEFT" }) do
			local HUI = zen(c[1], c[2])
			HUI.db.zone = c[3]
			for _, k in ipairs({ "side", "bar5", "side2" }) do HUI.movables[k].w, HUI.movables[k].h = 47, 443 end
			local function at(px) return { cx = (side == "RIGHT" and c[1] - px or px) / c[1], cy = 0.5 } end
			HUI.db.barPlan = plan(6, { bar4 = at(40), bar5 = at(90), bar6 = at(140) }, "SAME")
			HUI:ApplyRoleTemplate("DPS")
			local what = ("%d %s %s"):format(c[1], tostring(c[3]), side)
			eq(overlaps(HUI, HUI.db.barPlan.on), "", what)
			local x0 = c[3] and c[1] * (1 - c[3]) / 2 or 0
			eq(outside(HUI, c[1], c[2], x0, c[1] - x0), "", what .. " dentro")
			local l4, b4 = HUI:ScreenRect(HUI.movables.side)
			local l5, b5 = HUI:ScreenRect(HUI.movables.bar5)
			near(b5, b4, what .. " misma altura") assert((l5 < l4) == (side == "RIGHT"), what .. " mismo orden")
		end
	end
end)
