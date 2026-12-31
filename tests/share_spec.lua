local T = ...
local stub, test, eq = T.stub, T.test, T.eq

---------------------------------------------------------------------------
-- Compartir el perfil: Modules/Share.lua con los perfiles de Style.lua
---------------------------------------------------------------------------
local function loadIn(env, ns, path)
	local chunk = assert(loadfile(stub.root .. path))
	setfenv(chunk, env)
	chunk("Enso", ns)
end
local function DB(look)
	return {
		style = { look = look or "ALEGRE", theme = "INDIGO", accent = "VIOLET", font = "NUNITO", barTex = "GLOSS", health = "CLASS",
			uiScale = 0.9, anim = { on = true, level = 3 }, lookSaved = { MINIMAL = { theme = "SLATE", font = "BARLOW" } } },
		layout = "A", layouts = { A = { positions = { bar1 = { "BOTTOM", "BOTTOM", 10.25, 42 } }, scales = { bar1 = 1.2 }, alphas = {}, hidden = {}, byConsole = { x = 1 } } },
		unitframes = { enabled = true, gap = 300 }, plates = { enabled = true, scale = 1, asked = true, before = { cvar = "1" }, looks = {} },
		circle = { size = 160 }, threat = { enabled = false, sound = true }, tooltip = { enabled = true },
		inventory = { enabled = true, protected = { [6948] = true }, scale = 1.1 },
		gold = { Kaelis = 12345 }, alts = { ["Kaelis - Skyfury"] = { name = "Kaelis" } }, stock = {}, known = { 1 },
	}
end
local function new(db, o)
	o = o or {}
	local W = { reloads = 0 }
	local env = setmetatable({ UnitName = function() return "Brumo" end, UnitClass = function() return "Cazador", "HUNTER" end,
		GetRealmName = function() return "Skyfury" end, date = function() return "2026-12-31 20:00" end, time = function() return 1 end,
		GetPhysicalScreenSize = function() return 2560, 1440 end, strtrim = function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end,
		C_EncodingUtil = o.enc, wipe = function(t) for k in pairs(t) do t[k] = nil end return t end, hooksecurefunc = function() end,
		CreateFrame = stub.CreateFrame, ReloadUI = function() W.reloads = W.reloads + 1 end, loadstring = function() error("nunca se ejecuta") end }, { __index = _G })
	env._G = env
	local ns, HUI = stub.new({ db = db or DB(), moduleOrder = { "UnitFrames", "Threat", "Tooltip", "Config", "Inventory", "Markers" },
		colors = {}, media = { path = "P\\" }, layoutName = "A", Reload = function() W.reloads = W.reloads + 1 end })
	HUI.RegisterCommand = function() end
	loadIn(env, ns, "Style.lua")
	loadIn(env, ns, "Modules/Share.lua")
	HUI.PlayerSpecName = function() end
	return ns.Share, HUI, W
end
-- «compresión» de mentira: basta con que ida y vuelta sean inversas
local ENC = { CompressString = function(s) return s:reverse() end, DecompressString = function(s) return s:reverse() end,
	EncodeBase64 = function(s) return (s:gsub(".", function(c) return ("%02x"):format(c:byte()) end)) end,
	DecodeBase64 = function(s) assert(#s % 2 == 0) return (s:gsub("..", function(h) return string.char(tonumber(h, 16)) end)) end }

test("compartir: ida y vuelta, comprimido y sin comprimir", function()
	for _, enc in ipairs({ ENC, false }) do
		local SH = new(nil, { enc = enc or nil })
		local text = SH.Export()
		eq(text:match("^(%w+):"), enc and "ENSO2" or "ENSO2T", "formato")
		local p = assert(SH.Read("  " .. text .. "\n"))
		eq(p.look, "ALEGRE", "estilo") eq(p.w, 2560, "pantalla")
		eq(p.data.layouts.A.positions.bar1[3], 10.25, "posición") eq(p.data.circle.size, 160, "círculo") eq(p.on.threat, false, "módulo apagado")
		eq(p.data.layouts.A.byConsole, nil, "sin restos de estilos retirados")
	end
end)
test("compartir: no sale nada personal", function()
	local db = DB()
	db.tooltip.nota = "Soy Brumo" db.tooltip.Kaelis = 1 db.tooltip.enlace = "|Hitem:1|h" db.tooltip.modo = "TOP"
	local SH = new(db)
	local text = SH.Export()
	for _, bad in ipairs({ "Brumo", "Kaelis", "Skyfury", "12345", "6948", "Hitem", "gold", "alts", "stock", "known", "before", "asked", "savedProfiles" }) do
		eq(text:find(bad, 1, true), nil, bad)
	end
	eq(text:find('"TOP"', 1, true) ~= nil, true, "las opciones sí")
end)
test("compartir: solo las partes elegidas, al salir y al entrar", function()
	local SH = new()
	local p = SH.Read(SH.Export({ STYLE = false, PLACE = false, FRAMES = false, PLATES = false, QUESTS = false, BARS = false, PANELS = false }))
	eq(p.parts.CIRCLE, true, "el círculo va") eq(p.parts.PLACE, nil, "las posiciones no") eq(p.data.layouts, nil, "ni sus datos") eq(p.style.theme, nil, "ni el estilo")
	local full = SH.Read(SH.Export())
	local db = DB() db.circle.size, db.unitframes.gap = 120, 380
	local SH2, HUI = new(db)
	SH2.Apply(full, { FRAMES = false })
	eq(HUI.db.circle.size, 160, "círculo nuevo") eq(HUI.db.unitframes.gap, 380, "marcos como estaban")
end)
test("compartir: al aplicar conserva lo de cada uno y guarda una copia que vuelve", function()
	local src = DB() src.plates.scale = 1.3 src.threat.enabled = false src.zone = 0.8
	local text = new(src).Export()
	local db = DB() db.threat.enabled = true db.inventory.protected = { [1] = true } db.circle.size = 111 db.gold = { yo = 7 }
	local SH, HUI, W = new(db)
	local copy = SH.Apply(SH.Read(text))
	eq(copy.name:find("Antes de importar", 1, true), 1, "nombre de la copia") eq(#HUI.db.savedProfiles, 1, "guardada")
	eq(db.plates.scale, 1.3, "placas") eq(db.plates.before.cvar, "1", "sus ajustes de antes siguen") eq(db.plates.asked, true, "y la pregunta hecha")
	eq(db.inventory.protected[1], true, "objetos protegidos suyos") eq(db.threat.enabled, false, "módulo apagado") eq(db.zone, 0.8, "zona")
	eq(db.gold.yo, 7, "el oro no se toca") eq(W.reloads, 0, "recarga quien llama")
	HUI:LoadNamedProfile(copy)
	eq(db.circle.size, 111, "vuelve el círculo") eq(db.threat.enabled, true, "y los módulos") eq(db.zone, nil, "y la zona") eq(W.reloads, 1, "recarga")
end)
test("compartir: un perfil de otro estilo no estropea el tuyo", function()
	local text = new(DB("ALEGRE")).Export()
	local db = DB("MINIMAL") db.style.theme, db.style.font, db.unitframes.gap = "SLATE", "BARLOW", 380
	local SH, HUI = new(db)
	SH.Apply(SH.Read(text))
	eq(db.style.look, "ALEGRE", "pasa a POP") eq(db.style.font, "NUNITO", "con su letra") eq(db.unitframes.gap, 300, "y sus marcos")
	eq(db.style.lookSaved.MINIMAL.font, "BARLOW", "la letra de ZEN sigue guardada") eq(db.lookProfiles.MINIMAL.unitframes.gap, 380, "y sus marcos")
	-- sin la parte de estilo, no cambia de estilo
	local db2 = DB("MINIMAL") db2.style.theme = "SLATE"
	local SH2 = new(db2) SH2.Apply(SH2.Read(text), { STYLE = false })
	eq(db2.style.look, "MINIMAL", "sigue en ZEN") eq(db2.style.theme, "SLATE", "con sus colores")
end)
test("compartir: un texto malicioso o roto nunca se ejecuta ni entra", function()
	local SH = new(nil, { enc = ENC })
	for _, bad in ipairs({ "", "hola", "ENSO2:", "ENSO2:zz", "ENSO2T:{", 'ENSO2T:{["v"]=2}', "ENSO2T:os.exit()", 'ENSO2T:{["v"]=(function() end)()}',
		'ENSO2T:{["v"]=2,["style"]={},["data"]={},["parts"]={}} os.exit()', "HUI1:{while true do end}", 'HUI1:{["style"]=5}', "ENSO9:x", "ENSO2T:" .. ("{[1]="):rep(500) .. "1" .. ("}"):rep(500),
		'ENSO2T:{["v"]=nan}', 'ENSO2T:{["v"]="\\999"}' }) do
		eq(SH.Read(bad), nil, "rechazado: " .. bad:sub(1, 40))
	end
	local good = SH.Export()
	eq(SH.Read(good:sub(1, -9)), nil, "cortado al copiar")
	eq(select(2, SH.Read("hola")) ~= select(2, SH.Read(good:sub(1, -9))), true, "dice si no es de Enso o si está cortado")
end)
test("compartir: datos de otro tipo o desconocidos no entran", function()
	local db = DB()
	local SH, HUI = new(db)
	local p = { v = 2, style = { look = "RARO", theme = { 1 }, uiScale = "grande" }, on = { threat = "si", tooltip = false },
		data = { unitframes = { gap = "ancho", enabled = false, extra = "|TInterface:0|t" }, gold = { Brumo = 1 }, circle = 7 },
		parts = { STYLE = true, PLACE = true, FRAMES = true, CIRCLE = true, PANELS = true } }
	SH.Merge(p)
	eq(db.style.look, "ALEGRE", "estilo desconocido") eq(db.style.theme, "INDIGO", "tema") eq(db.style.uiScale, 0.9, "tamaño")
	eq(db.unitframes.gap, 300, "hueco") eq(db.unitframes.extra, nil, "códigos del juego") eq(db.unitframes.enabled, true, "encendido lo dice PANELS")
	eq(db.circle.size, 160, "tabla por número") eq(db.gold.Kaelis, 12345, "el oro no es una parte") eq(db.threat.enabled, false, "ni un sí de texto") eq(db.tooltip.enabled, false, "esto sí")
end)
test("compartir: los textos de antes se siguen leyendo", function()
	local db = DB()
	local SH, HUI = new(db)
	local p = assert(SH.Read('HUI1:{["v"]=1,["style"]={["theme"]="NAVY"},["layout"]={["positions"]={["bar1"]={[1]="TOP",[2]="TOP",[3]=-5,[4]=1e1}}}}'))
	eq(p.parts.STYLE and p.parts.PLACE, true, "trae estilo y diseño")
	SH.Apply(p)
	eq(db.style.theme, "NAVY", "tema") eq(db.layouts.A.positions.bar1[4], 10, "posición") eq(db.layouts.A.scales.bar1, 1.2, "lo que no trae, se queda")
	eq(SH.Parse(('{["a"]=%q}'):format('di "hola"\n\\')).a, 'di "hola"\n\\', "comillas y saltos de %q")
end)
