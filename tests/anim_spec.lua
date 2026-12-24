local T = ...
local stub, test, eq = T.stub, T.test, T.eq

-- Anim.lua recién cargado sobre un perfil vacío (ZEN salvo que se diga)
local function load(opts)
	local ns, HUI = stub.new(opts or { isMinimal = true })
	stub.load("Anim.lua", ns)
	return HUI
end

local KEYS = { "on", "flow", "trail", "brush", "tip", "fade", "drops", "press", "ink", "proc" }

test("AnimCfg rellena un perfil vacío", function()
	local HUI = load()
	local a = HUI:AnimCfg()
	for _, k in ipairs(KEYS) do eq(a[k], true, k) end
	eq(a.level, 3, "level")
	eq(a.speed, "LENTA", "speed")
	eq(HUI.db.style.anim, a, "se guarda en db.style.anim")
end)

test("AnimCfg solo rellena lo que falta", function()
	local HUI = load()
	HUI.db.style.anim = { flow = false, level = 2 }
	local a = HUI:AnimCfg()
	eq(a.flow, false, "flow")
	eq(a.level, 2, "level")
	eq(a.trail, true, "trail")
end)

test("Anim según estilo y ajustes", function()
	eq(load({ isMinimal = true }):Anim("flow"), true, "ZEN")
	eq(load({ isAlegre = true }):Anim("flow"), true, "POP")
	eq(load({ isMinimal = false, isAlegre = false }):Anim("flow"), false, "otro estilo")

	local HUI = load()
	HUI.db.style.anim = { on = false }
	eq(HUI:Anim("flow"), false, "general apagado")

	HUI = load()
	HUI.db.style.anim = { flow = false }
	eq(HUI:Anim("flow"), false, "flow apagado")
	eq(HUI:Anim("trail"), true, "los demás siguen")
end)

test("Anim rellena un perfil parcial y ve el cambio de tabla", function()
	local HUI = load()
	HUI.db.style.anim = {}
	eq(HUI:Anim("ink"), true, "parcial")
	HUI.db.style.anim = nil
	eq(HUI:Anim("ink"), true, "sin tabla")
	HUI.db.style.anim.ink = false
	eq(HUI:Anim("ink"), false, "apagado en vivo")
end)

test("AnimLevel", function()
	local HUI = load()
	local function check(level, crest, trough, surf, trail, ripple)
		HUI:AnimCfg().level = level
		local v = HUI:AnimLevel()
		local n = tostring(level)
		eq(v.crest, crest, n .. " crest")
		eq(v.trough, trough, n .. " trough")
		eq(v.surf, surf, n .. " surf")
		eq(v.trail, trail, n .. " trail")
		eq(v.ripple, ripple, n .. " ripple")
	end
	check(1, 0.30, 0.08, 0.30, 0.42, 0.55)
	check(2, 0.38, 0.12, 0.375, 0.52, 0.70)
	check(3, 0.46, 0.16, 0.45, 0.62, 0.85)
	check(4, 0.54, 0.20, 0.525, 0.70, 0.925)
	check(5, 0.62, 0.24, 0.60, 0.78, 1.0)
	-- perfiles guardados con los tres pasos de antes
	check("SUAVE", 0.30, 0.08, 0.30, 0.42, 0.55)
	check("MEDIA", 0.46, 0.16, 0.45, 0.62, 0.85)
	check("MARCADA", 0.62, 0.24, 0.60, 0.78, 1.0)
	check("OTRA", 0.46, 0.16, 0.45, 0.62, 0.85)
	check(0, 0.46, 0.16, 0.45, 0.62, 0.85)
	check(6, 0.46, 0.16, 0.45, 0.62, 0.85)
	check(true, 0.46, 0.16, 0.45, 0.62, 0.85)
end)

test("AnimCfg convierte la intensidad guardada a 1-5", function()
	local HUI = load()
	local function conv(saved, want)
		HUI.db.style.anim = { level = saved }
		eq(HUI:AnimCfg().level, want, tostring(saved))
		eq(HUI.db.style.anim.level, want, tostring(saved) .. " guardado")
	end
	conv("SUAVE", 1)
	conv("MEDIA", 3)
	conv("MARCADA", 5)
	conv("OTRA", 3)
	conv(0, 3)
	conv(9, 3)
	conv(4, 4)
	-- Anim() también ve la tabla convertida al cambiar de perfil
	HUI.db.style.anim = { level = "MARCADA" }
	eq(HUI:Anim("flow"), true, "anim")
	eq(HUI.db.style.anim.level, 5, "convertido por Anim")
end)

test("FlowPeriod", function()
	local HUI = load()
	eq(HUI:FlowPeriod(false, false), 6, "lenta")
	eq(HUI:FlowPeriod(true, false), 3, "vida baja")
	eq(HUI:FlowPeriod(false, true), 8.4, "XP y profesiones")
	eq(HUI:FlowPeriod(true, true), 4.2, "las dos")
	HUI:AnimCfg().speed = "NORMAL"
	eq(HUI:FlowPeriod(false, false), 3.5, "normal")
	HUI:AnimCfg().speed = "OTRA"
	eq(HUI:FlowPeriod(false, false), 6, "desconocida = lenta")
end)

test("AnimChanged avisa a todos en orden", function()
	local HUI = load()
	local seen = ""
	HUI:OnAnimChanged(function() seen = seen .. "a" end)
	HUI:OnAnimChanged(function() seen = seen .. "b" end)
	HUI:AnimChanged()
	eq(seen, "ab", "llamadas")
end)

test("anim se guarda por estilo (LOOK_KEYS)", function()
	local f = assert(io.open(stub.root .. "Style.lua"))
	local line = f:read("*a"):match("local LOOK_KEYS = (%b{})")
	f:close()
	eq(line ~= nil and line:find('"anim"', 1, true) ~= nil, true, '"anim" en LOOK_KEYS')
end)

---------------------------------------------------------------------------
-- Vida que fluye
---------------------------------------------------------------------------
local G = { "CreateFrame", "issecretvalue", "Enum", "C_Timer", "UnitHealth", "UnitHealthMax", "UnitGUID",
	"hooksecurefunc", "InCombatLockdown", "GetFileIDFromPath" }
-- prueba con las globales de WoW que haga falta, restauradas al terminar
local function wow(name, globals, fn)
	T.test(name, function()
		local old = {}
		for _, k in ipairs(G) do old[k] = _G[k] end
		_G.CreateFrame = stub.CreateFrame
		for k, v in pairs(globals) do _G[k] = v end
		local ok, err = pcall(fn)
		for _, k in ipairs(G) do _G[k] = old[k] end
		if not ok then error(err, 0) end
	end)
end

local function flowLoad(opts)
	local HUI = load(opts)
	HUI.media.white = "white"
	return HUI
end

local function byKind(f, kind)
	local out = {}
	for _, c in ipairs(f.children) do
		if c.kind == kind then out[#out + 1] = c end
	end
	return out
end

-- capas del flow: marco recortado, ola, brillo, superficie y sus animaciones
local function parts(bar)
	local clip = byKind(bar, "Frame")[1]
	local tex = byKind(clip, "Texture")
	local wave, glint, surf = tex[1], tex[2], tex[3]
	local group = byKind(wave, "AnimationGroup")[1]
	return clip, wave, glint, surf, group, byKind(group, "Translation")[1]
end

local function newBar() return stub.frame("StatusBar") end

wow("AddFlow crea un solo flow recortado sobre el relleno", {}, function()
	local HUI = flowLoad()
	local bar = newBar()
	local f = HUI:AddFlow(bar)
	eq(HUI:AddFlow(bar), f, "idempotente")
	eq(bar.huiFlow, f, "guardado en la barra")
	eq(#byKind(bar, "Frame"), 1, "un marco")
	local clip, wave, glint, surf, group, move = parts(bar)
	local fill = bar:GetStatusBarTexture()
	eq(clip.clips, true, "recorta")
	eq(clip.points[1][1], "TOPLEFT", "ancla 1")
	eq(clip.points[1][2], fill, "al relleno")
	eq(clip.points[2][1], "BOTTOMRIGHT", "ancla 2")
	eq(clip.points[2][2], fill, "al relleno")
	eq(clip.level, 2, "sobre la barra")
	eq(wave.horizTile, true, "mosaico")
	eq(wave.wrapH, "REPEAT", "repite en horizontal")
	eq(wave.wrapV, "CLAMP", "no en vertical")
	eq(wave.points[2][4], 256, "256 más ancha que la barra")
	eq(glint.horizTile, true, "brillo en mosaico")
	eq(move.x, -256, "desplazamiento")
	eq(move.duration, 6, "periodo")
	eq(group.looping, "REPEAT", "en bucle")
	eq(group.playing, true, "en marcha")
	eq(wave.alpha, 0.46, "cresta")
	eq(surf.alpha, 0.45, "superficie")
	eq(clip.shown, true, "visible")
	eq(#wave.masks, 0, "ZEN sin máscara")
end)

wow("sin ZEN ni POP no se crea nada", {}, function()
	local HUI = flowLoad({})
	local bar = newBar()
	eq(HUI:AddFlow(bar), nil, "sin flow")
	eq(#bar.children, 0, "sin capas")
end)

wow("apagar y encender: RefreshFlows para, oculta y reanuda", {}, function()
	local HUI = flowLoad()
	local bar = newBar()
	HUI:AddFlow(bar, { slow = true })
	local clip, wave, glint, _, group, move = parts(bar)
	eq(move.duration, 8.4, "lenta")
	HUI:AnimCfg().flow = false
	HUI:AnimChanged()
	eq(group.playing, false, "grupo parado")
	eq(byKind(glint, "AnimationGroup")[1].playing, false, "brillo parado")
	eq(clip.shown, false, "capa oculta")
	HUI:AnimCfg().flow = true
	HUI:AnimCfg().level = 5
	HUI:AnimCfg().speed = "NORMAL"
	HUI:RefreshFlows()
	eq(group.playing, true, "otra vez")
	eq(clip.shown, true, "visible")
	eq(wave.alpha, 0.62, "cresta MARCADA")
	eq(move.duration, 3.5 * 14 / 10, "periodo nuevo")
end)

wow("apagado desde el principio: nada en marcha", {}, function()
	local HUI = flowLoad()
	HUI.db.style.anim = { on = false }
	local bar = newBar()
	HUI:AddFlow(bar)
	local clip, _, _, _, group = parts(bar)
	eq(clip.shown, false, "oculta")
	eq(group.plays, nil, "nunca se reprodujo")
end)

wow("máscara de POP sobre las tres capas", {}, function()
	local HUI = flowLoad({ isAlegre = true })
	local bar = newBar()
	bar.huiMaskFile = "pill.tga"
	HUI:AddFlow(bar)
	local clip, wave, glint, surf = parts(bar)
	local m = byKind(clip, "MaskTexture")[1]
	eq(m.texture, "pill.tga", "textura de la cápsula")
	eq(wave.masks[1], m, "ola")
	eq(glint.masks[1], m, "brillo")
	eq(surf.masks[1], m, "superficie")
end)

wow("sobre una textura de relleno (profesiones)", {}, function()
	local HUI = flowLoad()
	local row = stub.frame("Button")
	local fill = row:CreateTexture()
	HUI:AddFlow(fill, { slow = true })
	local clip = byKind(row, "Frame")[1]
	eq(clip.points[1][2], fill, "anclado a la textura")
end)

wow("vida baja: el doble de rápido y solo reinicia al cambiar", {}, function()
	local HUI = flowLoad()
	local bar = newBar()
	HUI:AddFlow(bar)
	local _, _, _, _, group, move = parts(bar)
	_G.UnitHealth = function() return 30 end
	_G.UnitHealthMax = function() return 100 end
	HUI:UpdateFlowLow(bar, "player")
	eq(move.duration, 3, "rápida")
	local n = group.plays
	HUI:UpdateFlowLow(bar, "player")
	HUI:RefreshFlows()
	eq(group.plays, n, "sin reiniciar")
	_G.UnitHealth = function() return 35 end
	HUI:UpdateFlowLow(bar, "player")
	eq(move.duration, 6, "normal")
	HUI:SetFlowLow(newBar(), true) -- barra sin flow: nada
end)

-- Valores secretos: el HUI:SetBar de verdad (Widgets.lua)
local secrets = {
	issecretvalue = function() return true end,
	Enum = { StatusBarInterpolation = { ExponentialEaseOut = 1, Immediate = 0 } },
	C_Timer = { After = function() end },
}
wow("secretos: SetBar + RefreshFlows sin operar con el valor", secrets, function()
	local ns, HUI = stub.new({ isMinimal = true, colors = {}, SafeRegister = function() end })
	HUI.media.path, HUI.media.white = "", "white"
	stub.load("Widgets.lua", ns)
	stub.load("Anim.lua", ns)
	local hp, max = stub.secret(), stub.secret()
	_G.UnitHealth = function() return hp end
	_G.UnitHealthMax = function() return max end
	_G.UnitGUID = function() return stub.secret() end
	local bar = newBar()
	HUI:AddFlow(bar)
	bar:SetMinMaxValues(0, max)
	HUI:SetBar(bar, hp, "target")
	HUI:UpdateFlowLow(bar, "target")
	HUI:RefreshFlows()
	eq(rawequal(bar.value, hp), true, "el valor llega tal cual")
	local _, _, _, _, _, move = parts(bar)
	eq(move.duration, 6, "secreto = velocidad normal")
end)

---------------------------------------------------------------------------
-- Rastro de daño (con el HUI:SetBar de verdad)
---------------------------------------------------------------------------
local ENUM = { StatusBarInterpolation = { ExponentialEaseOut = 1, Immediate = 0 } }

local function trailWow(name, extra, fn)
	local timers = stub.timers()
	local globals = { Enum = ENUM, C_Timer = timers, hooksecurefunc = stub.hooksecurefunc,
		UnitGUID = function() return "uno" end, issecretvalue = function() return false end }
	for k, v in pairs(extra) do globals[k] = v end
	wow(name, globals, function()
		local frames = {}
		local ns, HUI = stub.new({ isMinimal = true, colors = {},
			SafeRegister = function(_, f) frames[#frames + 1] = f end })
		HUI.media.path, HUI.media.white = "", "white"
		stub.load("Widgets.lua", ns)
		stub.load("Anim.lua", ns)
		fn(HUI, timers, frames)
	end)
end

-- barra como las del addon: hija de un marco, con su fondo y ya en (0, 100)
local function trailBar(HUI, prep)
	local parent = stub.frame("Frame")
	local bar = _G.CreateFrame("StatusBar", nil, parent)
	bar.bg = bar:CreateTexture()
	bar:SetMinMaxValues(0, 100)
	if prep then prep(bar) end
	local trail = HUI:AddTrail(bar)
	return bar, trail
end

trailWow("AddTrail: hija de la barra, un nivel por debajo y con su bg", {}, function(HUI, timers)
	local bar, trail = trailBar(HUI)
	eq(HUI:AddTrail(bar), trail, "idempotente")
	eq(bar.huiTrail, trail, "guardado")
	eq(trail.kind, "StatusBar", "es una barra")
	eq(rawequal(trail.parent, bar), true, "hija de la barra")
	eq(bar.level, 3, "la barra sube uno")
	eq(trail.level, 2, "el rastro ocupa su sitio")
	eq(rawequal(bar.bg.parent, trail), true, "bg pasa al rastro")
	eq(rawequal(bar.bg.allPoints, bar), true, "bg sigue cubriendo la barra")
	eq(trail.colorAlpha, 0.62, "blanco MEDIA")
	eq(#timers.list, 0, "sin temporizadores")
	HUI:AnimCfg().level = 1
	HUI:AnimChanged()
	eq(trail.colorAlpha, 0.42, "SUAVE")
	HUI:AnimCfg().trail = false
	HUI:AnimChanged()
	eq(trail.colorAlpha, 0, "relleno invisible")
	eq(trail.shown, true, "el marco sigue (lleva el fondo)")
end)

trailWow("AddTrail: el filo de dentro (huiInset) también pasa al rastro", {}, function(HUI)
	local inset
	local bar, trail = trailBar(HUI, function(b)
		inset = b:CreateTexture()
		b.huiInset = inset
	end)
	eq(rawequal(inset.parent, trail), true, "huiInset pasa al rastro")
	eq(rawequal(inset.allPoints, bar), true, "y sigue cubriendo la barra")
end)

trailWow("sin ZEN ni POP no hay rastro", {}, function(HUI)
	HUI.isMinimal = false
	local bar, trail = trailBar(HUI)
	eq(trail, nil, "sin rastro")
	eq(rawequal(bar.bg.parent, bar), true, "bg donde estaba")
end)

trailWow("máscara de POP en el relleno y en el fondo del rastro", {}, function(HUI)
	HUI.isMinimal, HUI.isAlegre = false, true
	local old
	local bar, trail = trailBar(HUI, function(bar)
		bar.huiMaskFile = "pill.tga"
		old = bar:CreateMaskTexture()
		bar.bg:AddMaskTexture(old)
	end)
	local m = trail:GetStatusBarTexture().masks[1]
	eq(m.texture, "pill.tga", "textura de la cápsula")
	eq(rawequal(m.parent, trail), true, "máscara propia del rastro")
	eq(#bar.bg.masks, 1, "solo una")
	eq(rawequal(bar.bg.masks[1], m), true, "la del rastro")
end)

trailWow("SetBar programa 0,5 s y el rastro recibe el mismo valor", {}, function(HUI, timers)
	local bar, trail = trailBar(HUI)
	HUI:SetBar(bar, 90, "target") -- unidad nueva: salta
	eq(trail.value, 90, "unidad nueva sin demora")
	eq(#timers.list, 0, "sin temporizador")
	HUI:SetBar(bar, 60, "target")
	eq(#timers.list, 1, "uno")
	eq(timers.list[1].delay, 0.5, "medio segundo")
	eq(trail.value, 90, "aún arriba")
	timers.fire()
	eq(trail.value, 60, "alcanza")
	eq(trail.mode, 1, "suave")
	eq(trail.max, 100, "mismo rango")
	eq(#timers.list, 0, "no sigue")
end)

trailWow("un solo temporizador pendiente por barra", {}, function(HUI, timers)
	local bar, trail = trailBar(HUI)
	HUI:SetBar(bar, 90)
	HUI:SetBar(bar, 70)
	HUI:SetBar(bar, 50)
	eq(#timers.list, 1, "uno")
	timers.fire()
	eq(trail.value, 90, "el valor de cuando se programó")
	eq(#timers.list, 1, "otro para lo que llegó después")
	timers.fire()
	eq(trail.value, 50, "el último")
	eq(#timers.list, 0, "fin")
end)

trailWow("cambiar de unidad anula el valor pendiente", {
	UnitGUID = function(u) return u end }, function(HUI, timers)
	local bar, trail = trailBar(HUI)
	HUI:SetBar(bar, 90, "a")
	HUI:SetBar(bar, 70, "a")
	HUI:SetBar(bar, 20, "b")
	eq(trail.value, 20, "salta")
	timers.fire()
	eq(trail.value, 20, "el temporizador viejo no lo sube")
end)

trailWow("cambio de objetivo con GUID secreto: el rastro salta", {
	UnitGUID = function() return stub.secret() end,
	issecretvalue = function() return true end }, function(HUI, timers, frames)
	local bar, trail = trailBar(HUI)
	local max = stub.secret()
	bar:SetMinMaxValues(0, max)
	local a, b = stub.secret(), stub.secret()
	HUI:SetBar(bar, a, "target")
	timers.fire()
	local watcher = frames[#frames]
	watcher.scripts.OnEvent(watcher, "PLAYER_TARGET_CHANGED")
	HUI:SetBar(bar, b, "target")
	eq(rawequal(trail.value, b), true, "sin demora")
	eq(#timers.list, 0, "sin temporizador")
end)

trailWow("trail apagado: copia al instante, sin temporizador e invisible", {}, function(HUI, timers)
	HUI.db.style.anim = { trail = false }
	local bar, trail = trailBar(HUI)
	HUI:SetBar(bar, 90)
	HUI:SetBar(bar, 40)
	eq(#timers.list, 0, "nada programado")
	eq(trail.value, 40, "copiado")
	eq(trail.colorAlpha, 0, "invisible")
end)

trailWow("SetValue directo (vistas previas) y relleno invertido", {}, function(HUI)
	local bar, trail = trailBar(HUI)
	bar:SetReverseFill(true)
	eq(trail.reverse, true, "sigue el sentido")
	bar:SetMinMaxValues(0, 1)
	bar:SetValue(0.7)
	eq(trail.value, 0.7, "copiado al instante")
	eq(trail.max, 1, "rango")
end)

trailWow("sin BARRAS SUAVES el rastro sigue funcionando", {}, function(HUI, timers)
	HUI.db.style.smooth = false
	local bar, trail = trailBar(HUI)
	HUI:SetBar(bar, 80)
	eq(bar.mode, nil, "barra sin interpolar")
	timers.fire()
	eq(trail.value, 80, "llega")
end)

trailWow("sin Enum de interpolación (Forever)", { Enum = {} }, function(HUI, timers)
	local bar, trail = trailBar(HUI)
	HUI:SetBar(bar, 80)
	timers.fire()
	eq(trail.value, 80, "llega")
	eq(trail.mode, nil, "sin modo")
end)

trailWow("secretos: SetBar + temporizador + refresco sin operar", {
	UnitGUID = function() return stub.secret() end,
	issecretvalue = function() return true end }, function(HUI, timers)
	local bar, trail = trailBar(HUI)
	local max = stub.secret()
	bar:SetMinMaxValues(0, max)
	local a, b = stub.secret(), stub.secret()
	HUI:SetBar(bar, a, "target")
	HUI:SetBar(bar, b, "target")
	timers.fire()
	timers.fire()
	eq(rawequal(trail.value, b), true, "llega tal cual")
	eq(rawequal(trail.max, max), true, "rango tal cual")
	HUI:AnimChanged()
end)

---------------------------------------------------------------------------
-- Onda y fundido
---------------------------------------------------------------------------
local function anims(g)
	local out = {}
	for _, c in ipairs(g.children) do out[c.kind] = c end
	return out
end

wow("PlayRipple: se crea una vez y se repite", {}, function()
	local HUI = load()
	local f = stub.CreateFrame("Frame")
	eq(HUI:PlayRipple(f, 140), true, "suena")
	local r = f.huiRipple
	eq(#byKind(f, "Texture"), 1, "una textura")
	eq(r.tex.texture, HUI.media.agua.ripple, "ripple.tga")
	eq(r.tex.shown, true, "visible mientras suena")
	eq(r.tex.alpha, 0.85, "alfa de la onda (MEDIA)")
	eq(r.g.plays, 1, "una vez")
	eq(anims(r.g).Alpha.duration, 0.6, "0,6 s")
	-- golpes seguidos: no corta la que suena
	eq(HUI:PlayRipple(f, 140), false, "sonando: espera")
	eq(r.g.plays, 1, "sin repetir")
	eq(HUI:PlayRipple(f, 140, { restart = true }), true, "restart")
	eq(r.g.plays, 2, "repite")
	r.g.playing = false
	HUI:PlayRipple(f, 140)
	eq(#byKind(f, "Texture"), 1, "sigue siendo una textura")
	eq(r.g.plays, 3, "y se repite")
end)

wow("PlayRipple: con su interruptor apagado no hace nada", {}, function()
	local HUI = load()
	HUI:AnimCfg().fade = false
	local f = stub.CreateFrame("Frame")
	eq(HUI:PlayRipple(f, 140), false, "fade apagado")
	eq(f.huiRipple, nil, "ni se crea")
	-- los botones usan el suyo
	eq(HUI:PlayRipple(f, 36, { key = "press" }), true, "press encendido")
	HUI:AnimCfg().press = false
	f.huiRipple.g.playing = false
	eq(HUI:PlayRipple(f, 36), false, "recuerda su interruptor")
	HUI = load({ isMinimal = false, isAlegre = false })
	eq(HUI:PlayRipple(stub.CreateFrame("Frame"), 140), false, "otro estilo")
end)

wow("FadeIn: se crea una vez, se repite y respeta las opts", {}, function()
	local HUI = load()
	local f = stub.CreateFrame("Frame")
	eq(HUI:FadeIn(f), true, "suena")
	local g = f.huiFade.g
	eq(#byKind(f, "AnimationGroup"), 1, "un grupo")
	eq(anims(g).Alpha.duration, 0.45, "0,45 s")
	eq(anims(g).Scale.duration, 0.45, "con escala")
	HUI:FadeIn(f)
	eq(#byKind(f, "AnimationGroup"), 1, "sigue siendo uno")
	eq(g.plays, 2, "repite")
	eq(g.stops, 2, "cada vez desde el principio")

	local t = stub.CreateFrame("Frame")
	HUI:FadeIn(t, { dur = 0.25, alpha = 0.4, scale = 1, key = "fade" })
	local a = anims(t.huiFade.g)
	eq(a.Alpha.duration, 0.25, "duración propia")
	eq(a.Scale, nil, "sin escala")

	HUI:AnimCfg().fade = false
	eq(HUI:FadeIn(f), false, "apagado")
	eq(g.plays, 2, "no suena")
	eq(HUI:FadeIn(stub.CreateFrame("Frame")), false, "apagado: ni se crea")
end)

wow("FadeOnShow: grupo al crear y suena en cada OnShow", {}, function()
	local HUI = load()
	local f = stub.CreateFrame("Frame")
	HUI:FadeOnShow(f)
	local g = f.huiFade.g
	eq(g.plays, nil, "al crear no suena")
	f.scripts.OnShow(f)
	f.scripts.OnShow(f)
	eq(g.plays, 2, "una por OnShow")
	HUI:AnimCfg().fade = false
	f.scripts.OnShow(f)
	eq(g.plays, 2, "apagado")
end)

wow("AnimChanged para las ondas y fundidos de un interruptor apagado", {}, function()
	local HUI = load()
	local f, b = stub.CreateFrame("Frame"), stub.CreateFrame("Frame")
	HUI:PlayRipple(f, 140)
	HUI:PlayRipple(b, 36, { key = "press" })
	HUI:FadeIn(f)
	HUI:AnimCfg().fade = false
	HUI:AnimCfg().level = 5
	HUI:AnimChanged()
	eq(f.huiRipple.g.playing, false, "onda parada")
	eq(f.huiFade.g.playing, false, "fundido parado")
	eq(b.huiRipple.g.playing, true, "press sigue")
	eq(b.huiRipple.tex.alpha, 1.0, "intensidad nueva")
end)

---------------------------------------------------------------------------
-- Botones y reutilizaciones: trazo, tinta, onda al pulsar
---------------------------------------------------------------------------
local function newEdges()
	local f, e = stub.CreateFrame("Frame"), {}
	for i = 1, 4 do e[i] = f:CreateTexture() end
	return e
end

local function finish(g) g.playing = false g.scripts.OnFinished() end

wow("StrokeIn: se crea una vez y traza los 4 lados en secuencia (0,35 s)", {}, function()
	local HUI = load()
	local e, done = newEdges(), 0
	eq(HUI:StrokeIn(e, function() done = done + 1 end), true, "suena")
	local st, total = e.huiStroke, 0
	for i = 1, 4 do
		total = total + byKind(st.groups[i], "Scale")[1].duration
	end
	eq(math.abs(total - 0.35) < 1e-9, true, "0,35 s en total")
	for i = 1, 4 do
		eq(st.groups[i]:IsPlaying(), true, "lado " .. i)
		eq(e[i].shown, true, "lado visible " .. i)
		for j = i + 1, 4 do eq(e[j].shown, false, "aún oculto " .. j) end
		eq(done, 0, "aún sin cerrar")
		eq(HUI:Stroking(e), true, "trazando")
		finish(st.groups[i])
	end
	eq(done, 1, "cierra una vez")
	eq(HUI:Stroking(e), false, "terminado")
	HUI:StrokeIn(e)
	for i = 1, 4 do eq(#byKind(e[i], "AnimationGroup"), 1, "un grupo por lado") end
end)

wow("StrokeIn: con «proc» apagado no hace nada; apagar a medias cierra el filo", {}, function()
	local HUI = load()
	HUI:AnimCfg().proc = false
	local e, done = newEdges(), 0
	eq(HUI:StrokeIn(e), false, "apagado")
	eq(e.huiStroke, nil, "ni se crea")
	HUI:AnimCfg().proc = true
	HUI:StrokeIn(e, function() done = done + 1 end)
	HUI:AnimCfg().proc = false
	HUI:AnimChanged()
	eq(e.huiStroke.groups[1]:IsPlaying(), false, "parado")
	eq(done, 1, "filo entero")
end)

local function newCooldown()
	local cd = { draw = false, tex = [[Interface\Cooldown\edge]], calls = 0 }
	function cd:GetDrawEdge() return self.draw end
	function cd:SetDrawEdge(v) self.draw, self.calls = v and true or false, self.calls + 1 end
	function cd:SetEdgeTexture(t) self.tex, self.calls = t, self.calls + 1 end
	return cd
end

wow("InkCooldown: pone la tinta, aguanta a Blizzard y devuelve lo suyo", { hooksecurefunc = stub.hooksecurefunc }, function()
	local HUI = load()
	local cd = newCooldown()
	HUI:InkCooldown(cd)
	eq(cd.draw, true, "filo")
	eq(cd.tex, HUI.media.agua.inkedge, "tinta")
	cd:SetDrawEdge(false)
	eq(cd.draw, true, "Blizzard lo quita y se repone")
	cd:SetEdgeTexture([[Interface\Cooldown\edge-LoC]])
	eq(cd.tex, [[Interface\Cooldown\edge-LoC]], "pérdida de control se respeta")
	cd:SetEdgeTexture("suya")
	eq(cd.tex, HUI.media.agua.inkedge, "tinta otra vez")

	HUI:AnimCfg().ink = false
	HUI:AnimChanged()
	eq(cd.draw, false, "como lo pidió Blizzard")
	eq(cd.tex, "suya", "su textura")
	cd:SetDrawEdge(true)
	eq(cd.draw, true, "apagado: no se toca")

	local off = newCooldown()
	HUI:InkCooldown(off)
	eq(off.calls, 0, "apagado desde el principio: ni una llamada")
	HUI:AnimCfg().ink = true
	HUI:AnimChanged()
	eq(off.draw, true, "se enciende en vivo")
end)

wow("PressRipple: se crea al vestir, suena al pulsar y no en combate", {
	hooksecurefunc = stub.hooksecurefunc,
	InCombatLockdown = function() return false end,
}, function()
	local HUI = load()
	local function newButton()
		local b = stub.CreateFrame("Button")
		b.scripts = {}
		function b:GetWidth() return 36 end
		function b:IsProtected() return true end
		function b:SetButtonState() end
		function b:HookScript(e, fn) self.scripts[e] = fn end
		return b
	end
	local b = newButton()
	HUI:PressRipple(b)
	local r = b.huiRipple
	eq(r.g.plays, nil, "aún sin sonar")
	b:SetButtonState("NORMAL")
	eq(r.g.plays, nil, "soltar no suena")
	b:SetButtonState("PUSHED")
	b.scripts.OnMouseDown(b)
	eq(r.g.plays, 2, "tecla y ratón (reinicia)")
	eq(#byKind(b, "Texture"), 1, "una textura")
	HUI:AnimCfg().press = false
	b:SetButtonState("PUSHED")
	eq(r.g.plays, 2, "apagado")

	_G.InCombatLockdown = function() return true end
	local late = newButton()
	HUI:PressRipple(late)
	eq(late.huiRipple, nil, "en combate no se crea")
end)

wow("InkCooldown: si Blizzard ya pide el filo, no se repone", { hooksecurefunc = stub.hooksecurefunc }, function()
	local HUI = load()
	local cd = newCooldown()
	HUI:InkCooldown(cd)
	local n = cd.calls
	cd:SetDrawEdge(true)
	eq(cd.calls, n + 1, "solo la llamada de Blizzard")
	cd:SetDrawEdge(false)
	eq(cd.calls, n + 3, "lo quita: se repone")
	eq(cd.draw, true, "con filo")
end)

wow("vida baja con el agua apagada: ni se lee la vida", {}, function()
	local HUI = flowLoad()
	local bar = newBar()
	HUI:AddFlow(bar)
	local reads = 0
	_G.UnitHealth = function() reads = reads + 1 return 30 end
	_G.UnitHealthMax = function() return 100 end
	HUI:AnimCfg().flow = false
	HUI:UpdateFlowLow(bar, "player")
	eq(reads, 0, "sin UnitHealth")
	HUI:AnimCfg().flow = true
	HUI:UpdateFlowLow(bar, "player")
	eq(reads, 1, "encendida: se lee")
end)

---------------------------------------------------------------------------
-- Ajustes (tanda 1)
---------------------------------------------------------------------------
wow("AddFlow: barra fina (<= 5 px) con la superficie a media luz", {}, function()
	local HUI = flowLoad()
	local thin, normal, unknown = newBar(), newBar(), newBar()
	thin:SetHeight(5)
	normal:SetHeight(6)
	HUI:AddFlow(thin)
	HUI:AddFlow(normal)
	HUI:AddFlow(unknown) -- sin alto aún (0): como normal
	eq(select(4, parts(thin)).alpha, 0.45 / 2, "fina: la mitad")
	eq(select(4, parts(normal)).alpha, 0.45, "normal: entera")
	eq(select(4, parts(unknown)).alpha, 0.45, "sin medida: entera")
	HUI:AnimCfg().level = 5
	HUI:RefreshFlows()
	eq(select(4, parts(thin)).alpha, 0.60 / 2, "sigue a la intensidad")
end)

wow("AddFlow: alto secreto no se compara", { issecretvalue = stub.issecret }, function()
	local HUI = flowLoad()
	local bar = newBar()
	function bar:GetHeight() return stub.secret() end
	HUI:AddFlow(bar)
	eq(bar.huiFlow.thin, false, "secreto = normal")
end)

wow("ApplyFlow: la capa se ve antes de arrancar la corriente", {}, function()
	local HUI = flowLoad()
	HUI.db.style.anim = { flow = false }
	local bar = newBar()
	HUI:AddFlow(bar)
	local clip, _, _, _, group = parts(bar)
	clip.scripts.OnShow = nil -- sin la red de OnShow
	local seen
	function group:Play() seen = clip.shown self.playing = true end
	HUI:AnimCfg().flow = true
	HUI:RefreshFlows()
	eq(seen, true, "visible al llamar a Play")
end)

wow("ReleaseAnim: la piel tirada sale de los registros", {
	Enum = { StatusBarInterpolation = { ExponentialEaseOut = 1 } },
	C_Timer = { After = function() end },
	hooksecurefunc = stub.hooksecurefunc,
}, function()
	local HUI = flowLoad()
	HUI.SafeRegister = function() end
	local old, keep = stub.CreateFrame("Frame"), stub.CreateFrame("Frame")
	local a = _G.CreateFrame("StatusBar", nil, old)
	local b = _G.CreateFrame("StatusBar", nil, keep)
	a:SetMinMaxValues(0, 1) b:SetMinMaxValues(0, 1)
	HUI:AddTrail(a) HUI:AddFlow(a)
	HUI:AddTrail(b) HUI:AddFlow(b)
	HUI:ReleaseAnim(old)
	local clipA, _, _, _, groupA = parts(a)
	local clipB, _, _, _, groupB = parts(b)
	eq(groupA.playing, false, "su agua, parada")
	eq(clipA.shown, false, "y oculta")
	local plays = groupA.plays
	HUI:AnimCfg().level = 1
	HUI:AnimChanged()
	eq(groupA.plays, plays, "ya no se refresca")
	eq(a.huiTrail.colorAlpha, 0.62, "su rastro ya no se recorre")
	eq(b.huiTrail.colorAlpha, 0.42, "la otra sí")
	eq(groupB.playing, true, "la otra sigue")
	eq(clipB.shown, true, "visible")
end)

wow("PressRipple: vestido en combate, la onda llega al salir", {
	hooksecurefunc = stub.hooksecurefunc,
	InCombatLockdown = function() return true end,
}, function()
	local made = {}
	_G.CreateFrame = function(...)
		local f = stub.CreateFrame(...)
		made[#made + 1] = f
		return f
	end
	local HUI = load()
	local b = stub.CreateFrame("Button")
	function b:GetWidth() return 36 end
	function b:IsProtected() return true end
	function b:SetButtonState() end
	HUI:PressRipple(b)
	HUI:PressRipple(b) -- otra vez en combate: una sola en la cola
	eq(b.huiRipple, nil, "en combate no se crea")
	eq(#made, 1, "un marco para la cola")
	local ev = made[1]
	eq(ev.events and ev.events.PLAYER_REGEN_ENABLED, true, "espera a PLAYER_REGEN_ENABLED")
	_G.InCombatLockdown = function() return false end
	ev.scripts.OnEvent(ev, "PLAYER_REGEN_ENABLED")
	eq(b.huiRipple ~= nil, true, "creada al salir")
	b:SetButtonState("PUSHED")
	eq(b.huiRipple.g.plays, 1, "y suena")
	ev.scripts.OnEvent(ev, "PLAYER_REGEN_ENABLED")
	eq(#byKind(b, "Texture"), 1, "sin duplicar")
end)

wow("InkCooldown: al apagar devuelve el color que pidió Blizzard", { hooksecurefunc = stub.hooksecurefunc }, function()
	local HUI = load()
	local cd = newCooldown()
	function cd:SetEdgeTexture(t, r, g, b, a)
		self.tex, self.col, self.calls = t, r and { r, g, b, a }, self.calls + 1
	end
	HUI:InkCooldown(cd)
	cd:SetEdgeTexture("suya", 1, 0.5, 0.25, 0.8)
	eq(cd.tex, HUI.media.agua.inkedge, "tinta")
	HUI:AnimCfg().ink = false
	HUI:AnimChanged()
	eq(cd.tex, "suya", "su textura")
	eq(cd.col and cd.col[2], 0.5, "con su color")
	eq(cd.col and cd.col[4], 0.8, "y su alfa")
	-- sin color: se devuelve sin color
	HUI:AnimCfg().ink = true
	HUI:AnimChanged()
	cd:SetEdgeTexture("otra")
	HUI:AnimCfg().ink = false
	HUI:AnimChanged()
	eq(cd.tex, "otra", "textura")
	eq(cd.col, nil, "sin color")
end)

wow("InkCooldown: el filo de pérdida de control por número de archivo", {
	hooksecurefunc = stub.hooksecurefunc,
	GetFileIDFromPath = function(p) return p:find("edge%-LoC") and 4567 or nil end,
}, function()
	local HUI = load()
	eq(HUI.LOC_IDS[4567], true, "número de la ruta conocida")
	local cd = newCooldown()
	HUI:InkCooldown(cd)
	cd:SetEdgeTexture(4567)
	eq(cd.tex, 4567, "se respeta")
	cd:SetEdgeTexture(1234)
	eq(cd.tex, HUI.media.agua.inkedge, "otro número: tinta")
end)

wow("InkCooldown: textura secreta, sin mirarla", {
	hooksecurefunc = stub.hooksecurefunc,
	issecretvalue = stub.issecret,
}, function()
	local HUI = load()
	local cd = newCooldown()
	HUI:InkCooldown(cd)
	local s = stub.secret()
	cd:SetEdgeTexture(s)
	eq(cd.tex, HUI.media.agua.inkedge, "tinta")
	HUI:AnimCfg().ink = false
	HUI:AnimChanged()
	eq(rawequal(cd.tex, s), true, "devuelta tal cual")
end)
