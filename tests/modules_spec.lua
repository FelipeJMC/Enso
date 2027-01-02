local T = ...
local stub, test, eq = T.stub, T.test, T.eq

---------------------------------------------------------------------------
-- Módulos con Anim.lua de verdad: ActionBars (procs de Retail, cargas),
-- Cooldowns (trazo del proc), Tooltip, Data bar y Stance. Cada archivo se
-- carga en un entorno propio; lo que no se define aquí es nil, salvo en HUI,
-- donde cualquier método que falte acepta la llamada.
---------------------------------------------------------------------------
local magic
do
	local mmt = {}
	mmt.__index = function() return magic end
	mmt.__call = function() return magic end
	mmt.__concat = function() return "x" end
	magic = setmetatable({}, mmt)
end

-- hooksecurefunc de WoW: (tabla, método, fn) o (nombre global, fn)
local function hookIn(env)
	return function(t, name, fn)
		if type(t) == "string" then t, name, fn = env, t, name end
		local orig = t[name]
		t[name] = function(...)
			orig(...)
			fn(...)
		end
	end
end

local function new(opts)
	opts = opts or {}
	local env = setmetatable({}, { __index = _G })
	env._G = env -- como en WoW: _G es el entorno global
	env.CreateFrame = stub.CreateFrame
	env.hooksecurefunc = hookIn(env)
	env.InCombatLockdown = function() return false end
	env.GetTime = function() return env.now or 100 end
	env.C_Timer = stub.timers()
	env.StaticPopupDialogs = {}
	env.UIParent = stub.CreateFrame("Frame")
	for k, v in pairs(opts.globals or {}) do env[k] = v end
	local modules = {}
	local HUI = setmetatable({
		db = { style = {} },
		media = { path = "P\\", white = "W" },
		colors = setmetatable({}, { __index = function() return { 0.5, 0.5, 0.5, 1 } end }),
		modules = modules,
		IS_FOREVER = opts.forever and true or false,
		isMinimal = opts.look == nil or opts.look == "ZEN",
		isAlegre = opts.look == "POP",
		isEstelar = opts.look == "ESTELAR",
	}, { __index = function() return magic end })
	function HUI:NewModule(name) local m = { name = name } modules[name] = m return m end
	function HUI:CreateText(parent) return parent:CreateFontString() end
	local ns = { HUI = HUI, L = setmetatable({}, { __index = function(_, k) return k end }) }
	local function load(path)
		local chunk = assert(loadfile(stub.root .. path))
		setfenv(chunk, env)
		chunk("Enso", ns)
	end
	load("Anim.lua")
	for _, path in ipairs(opts.files or {}) do load(path) end
	return HUI, env, modules
end

-- Los marcos falsos responden a cualquier campo en mayúscula con una
-- función: los campos de Blizzard que se leen como datos van a false
local FIELDS = { "Border", "NewActionTexture", "NormalTexture", "SlotArt", "SlotBackground", "IconMask",
	"TextOverlayContainer", "UpdateButtonArt", "SpellActivationAlert", "HotKey", "Count", "Name", "Flash",
	"DebuffBorder", "Cooldown", "ChargeCount", "Applications", "Bar", "Icon" }
local function frame(kind, parent)
	local f = stub.CreateFrame(kind or "Frame", nil, parent)
	for _, k in ipairs(FIELDS) do f[k] = false end
	return f
end

-- gestor de brillos de Blizzard: un marco por botón, hijo suyo
local function newSAM()
	local SAM = {}
	function SAM:ShowAlert(btn)
		local a = btn.SpellActivationAlert or stub.CreateFrame("Frame", nil, btn)
		btn.SpellActivationAlert = a
		a:Show()
	end
	function SAM:HideAlert(btn)
		if btn.SpellActivationAlert then btn.SpellActivationAlert:Hide() end
	end
	return SAM
end

local function finish(g) g.playing = false g.scripts.OnFinished() end

---------------------------------------------------------------------------
-- A · Procs de Retail con el filo de Enso (ZEN / POP)
---------------------------------------------------------------------------
local function bars(look, forever)
	local SAM = newSAM()
	local HUI, env, modules = new({ look = look, forever = forever, files = { "Modules/ActionBars.lua" },
		globals = { ActionButtonSpellAlertManager = SAM } })
	return HUI, modules.ActionBars, SAM, env
end

test("procs ZEN: el brillo de Blizzard a alfa 0 y el filo se traza", function()
	local HUI, AB, SAM = bars("ZEN")
	local btn = frame("Button")
	AB.SkinButton(btn)
	local f = btn.huiReactive
	eq(f ~= nil, true, "filo creado al vestir")
	eq(f.shown, false, "apagado")
	SAM:ShowAlert(btn)
	local a = btn.SpellActivationAlert
	eq(a.alphaV, 0, "brillo de Blizzard invisible")
	eq(a.shown, true, "pero no se oculta (es suyo)")
	eq(f.shown, true, "filo encendido")
	eq(HUI:Stroking(f.sides), true, "trazándose")
	eq(f.rest.shown, false, "el velo llega al cerrar")
	for i = 1, 4 do finish(f.sides.huiStroke.groups[i]) end
	eq(f.rest.shown, true, "cerrado: velo")
	for i = 1, 4 do eq(f.sides[i].shown, true, "lado " .. i) end
	SAM:ShowAlert(btn) -- Blizzard lo repite al actualizar: no se reinicia
	eq(HUI:Stroking(f.sides), false, "sin volver a trazar")
	SAM:HideAlert(btn)
	eq(f.shown, false, "apagado con el proc")
	eq(a.alphaV, 0, "su marco (de este botón) sigue a 0: sin destello la vez siguiente")
end)

test("procs: con TRAZO EN LOS PROCS apagado, el filo de golpe y sin brillo", function()
	local HUI, AB, SAM = bars("ZEN")
	HUI.db.style.anim = { proc = false }
	local btn = frame("Button")
	AB.SkinButton(btn)
	SAM:ShowAlert(btn)
	local f = btn.huiReactive
	eq(btn.SpellActivationAlert.alphaV, 0, "sin brillo")
	eq(f.shown, true, "filo")
	eq(HUI:Stroking(f.sides), false, "sin trazo")
	eq(f.rest.shown, true, "entero al momento")
	for i = 1, 4 do eq(f.sides[i].shown, true, "lado " .. i) end
end)

test("procs POP: el aro aparece al cerrar el trazo", function()
	local HUI, AB, SAM = bars("POP")
	local btn = frame("Button")
	AB.SkinButton(btn)
	SAM:ShowAlert(btn)
	local f = btn.huiReactive
	eq(HUI:Stroking(f.sides), true, "trazándose")
	eq(f.rest.shown, false, "aro aún oculto")
	for i = 1, 4 do finish(f.sides.huiStroke.groups[i]) end
	eq(f.rest.shown, true, "aro")
	for i = 1, 4 do eq(f.sides[i].shown, false, "lado de paso " .. i) end
end)

test("procs: TÁCTICO, ESTELAR y Forever no cambian (brillo de Blizzard)", function()
	for _, case in ipairs({ { "TACTICAL" }, { "ESTELAR" }, { "ZEN", true } }) do
		local _, AB, SAM = bars(case[1], case[2])
		local btn = frame("Button")
		AB.SkinButton(btn)
		SAM:ShowAlert(btn)
		local what = case[1] .. (case[2] and " Forever" or "")
		eq(btn.huiReactive, nil, what .. ": sin filo")
		eq(btn.SpellActivationAlert.alphaV, nil, what .. ": brillo intacto")
	end
end)

test("procs: un botón que no vestimos no se toca", function()
	local _, AB, SAM = bars("ZEN")
	AB.SkinButton(frame("Button")) -- (engancha el gestor)
	local other = frame("Button")
	SAM:ShowAlert(other)
	eq(other.SpellActivationAlert.alphaV, nil, "su brillo")
	eq(other.huiReactive, nil, "sin filo")
end)

test("procs: vestido con el marco ya creado o el proc ya encendido", function()
	local _, AB, SAM = bars("ZEN")
	local idle = frame("Button")
	idle.SpellActivationAlert = stub.CreateFrame("Frame", nil, idle)
	idle.SpellActivationAlert:Hide()
	AB.SkinButton(idle)
	eq(idle.SpellActivationAlert.alphaV, 0, "a 0 desde que se viste")
	eq(idle.huiReactive.shown, false, "sin proc, sin filo")
	local lit = frame("Button")
	SAM:ShowAlert(lit) -- encendido antes de vestirlo
	AB.SkinButton(lit)
	eq(lit.SpellActivationAlert.alphaV, 0, "sin brillo")
	eq(lit.huiReactive.shown, true, "filo encendido al vestir")
end)

test("procs: un brillo de reserva (de otro marco) vuelve a 1 al apagarse", function()
	local _, AB, SAM = bars("ZEN")
	local btn = frame("Button")
	AB.SkinButton(btn)
	local pooled = stub.CreateFrame("Frame", nil, stub.CreateFrame("Frame"))
	btn.SpellActivationAlert = pooled
	SAM:ShowAlert(btn)
	eq(pooled.alphaV, 0, "invisible mientras dura")
	SAM:HideAlert(btn)
	eq(pooled.alphaV, 1, "devuelto")
end)

test("procs: reserva de verdad (suelta el marco antes del gancho): vuelve a 1", function()
	-- gestor con reserva: al encender presta un marco al botón; al apagar lo
	-- devuelve (otro padre, campo vacío) y LUEGO corre nuestro gancho
	local poolParent = stub.CreateFrame("Frame")
	local free = { stub.CreateFrame("Frame", nil, poolParent) }
	local SAM = {}
	function SAM:ShowAlert(btn)
		local a = btn.SpellActivationAlert or table.remove(free) or stub.CreateFrame("Frame", nil, poolParent)
		a:SetParent(btn)
		btn.SpellActivationAlert = a
		a:Show()
	end
	function SAM:HideAlert(btn)
		local a = btn.SpellActivationAlert
		if not a then return end
		a:Hide()
		a:SetParent(poolParent)
		btn.SpellActivationAlert = false -- (nil en WoW; el marco falso daría una función)
		free[#free + 1] = a
	end
	local _, _, modules = new({ look = "ZEN", files = { "Modules/ActionBars.lua" },
		globals = { ActionButtonSpellAlertManager = SAM } })
	local btn, other = frame("Button"), frame("Button")
	modules.ActionBars.SkinButton(btn)
	SAM:ShowAlert(btn)
	local a = btn.SpellActivationAlert
	eq(a.alphaV, 0, "prestado: invisible")
	SAM:HideAlert(btn)
	eq(btn.huiReactive.shown, false, "filo apagado")
	eq(a.alphaV, 1, "devuelto a la reserva con su alfa")
	eq(btn.huiReactive.alert, nil, "sin referencia guardada")
	-- otro botón (no vestido) recibe el mismo marco: se ve
	SAM:ShowAlert(other)
	eq(other.SpellActivationAlert, a, "el mismo marco")
	eq(other.SpellActivationAlert.alphaV, 1, "a la vista en el botón ajeno")
end)

test("procs: la reserva cambia el marco sin apagarse: el de antes vuelve a 1", function()
	local _, AB, SAM = bars("ZEN")
	local btn = frame("Button")
	AB.SkinButton(btn)
	local pool = stub.CreateFrame("Frame")
	local first = stub.CreateFrame("Frame", nil, btn)
	btn.SpellActivationAlert = first
	SAM:ShowAlert(btn)
	eq(first.alphaV, 0, "primero: invisible")
	-- la reserva se lo lleva y presta otro, sin HideAlert de por medio
	first:SetParent(pool)
	local second = stub.CreateFrame("Frame", nil, btn)
	btn.SpellActivationAlert = second
	SAM:ShowAlert(btn)
	eq(second.alphaV, 0, "segundo: invisible")
	eq(first.alphaV, 1, "el primero, ya de otro, devuelto")
	eq(btn.huiReactive.alert, second, "se guarda el nuevo")
	-- el mismo marco otra vez, o uno que sigue siendo del botón: nada
	local third = stub.CreateFrame("Frame", nil, btn)
	btn.SpellActivationAlert = third
	SAM:ShowAlert(btn)
	eq(second.alphaV, 0, "el de este botón sigue a 0")
end)

test("procs ZEN / POP: el filo queda quieto (sin respirar); TÁCTICO sigue latiendo", function()
	for _, look in ipairs({ "ZEN", "POP" }) do
		for _, proc in ipairs({ true, false }) do
			local HUI, AB, SAM = bars(look)
			HUI.db.style.anim = { proc = proc }
			local btn = frame("Button")
			AB.SkinButton(btn)
			SAM:ShowAlert(btn)
			local f = btn.huiReactive
			local what = look .. (proc and " con trazo" or " sin trazo")
			eq(f.shown, true, what .. ": encendido")
			eq(#f.anims, 0, what .. ": sin animaciones de latido")
			eq(f.anim.playing or false, false, what .. ": el latido no corre")
			if proc then for i = 1, 4 do finish(f.sides.huiStroke.groups[i]) end end
			eq(f.anim.playing or false, false, what .. ": tampoco al cerrar el trazo")
		end
	end
	-- Forever ZEN (RS-1 por reacción): igual de quieto
	local _, _, modules = new({ look = "ZEN", forever = true, files = { "Modules/ActionBars.lua" } })
	local f = modules.Reactive:Overlay(frame("Button"))
	eq(#f.anims, 0, "Forever ZEN: sin latido")
	-- TÁCTICO / ESTELAR (RS-1): como siempre
	for _, look in ipairs({ "TACTICAL", "ESTELAR" }) do
		local _, _, mods = new({ look = look, forever = true, files = { "Modules/ActionBars.lua" } })
		local g = mods.Reactive:Overlay(frame("Button"))
		eq(#g.anims > 0, true, look .. ": con su animación")
	end
end)

test("procs: sin el gestor de Blizzard no se engancha nada", function()
	local _, _, modules = new({ files = { "Modules/ActionBars.lua" } })
	local btn = frame("Button")
	modules.ActionBars.SkinButton(btn)
	eq(modules.ActionBars.procHooked, nil, "sin enganche")
	eq(btn.huiReactive ~= nil, true, "el filo existe igual (sin uso)")
end)

---------------------------------------------------------------------------
-- B7 · Tinta en la reutilización de las cargas
---------------------------------------------------------------------------
local function newCooldown()
	local cd = { draw = false, tex = "edge" }
	function cd:GetDrawEdge() return self.draw end
	function cd:SetDrawEdge(v) self.draw = v and true or false end
	function cd:SetEdgeTexture(t) self.tex = t end
	return cd
end

local function chargeEnv(look)
	local globals = { StartChargeCooldown = function(parent)
		parent.chargeCooldown = parent.chargeCooldown or newCooldown()
	end }
	local HUI, env, modules = new({ look = look, files = { "Modules/ActionBars.lua" }, globals = globals })
	return HUI, env, modules.ActionBars
end

test("cargas: tinta en chargeCooldown de los botones vestidos (ZEN / POP)", function()
	for _, look in ipairs({ "ZEN", "POP" }) do
		local HUI, env, AB = chargeEnv(look)
		local btn, other = frame("Button"), frame("Button")
		AB.SkinButton(btn)
		env.StartChargeCooldown(btn)
		env.StartChargeCooldown(other)
		eq(btn.chargeCooldown.tex, HUI.media.agua.inkedge, look .. ": tinta")
		eq(btn.chargeCooldown.draw, true, look .. ": con filo")
		eq(other.chargeCooldown.tex, "edge", look .. ": botón ajeno sin tocar")
	end
end)

test("cargas: también por ActionButton_ApplyCooldown (12.x, sin StartChargeCooldown)", function()
	for _, form in ipairs({ "button", "frame" }) do
		for _, look in ipairs({ "ZEN", "POP" }) do
			-- (cooldown normal, su info, el botón o el marco de cargas, su info)
			local apply = function(normal, _, third)
				local btn = normal:GetParent()
				btn.chargeCooldown = btn.chargeCooldown or newCooldown()
				btn.chargeCooldown.GetParent = function() return btn end
			end
			local HUI, env, modules = new({ look = look, files = { "Modules/ActionBars.lua" },
				globals = { ActionButton_ApplyCooldown = apply } })
			local AB = modules.ActionBars
			local function call(btn)
				local normal = stub.CreateFrame("Cooldown", nil, btn)
				apply(normal) -- (las cargas ya existen al llegar al tercer argumento)
				local third = form == "button" and btn or btn.chargeCooldown
				-- secreto en la info: no se mira
				env.ActionButton_ApplyCooldown(normal, stub.secret(), third, stub.secret())
			end
			local btn, other = frame("Button"), frame("Button")
			AB.SkinButton(btn)
			eq(AB.chargeHooked, true, look .. " " .. form .. ": enganchado")
			call(btn)
			call(other)
			local what = look .. " " .. form
			eq(btn.chargeCooldown.tex, HUI.media.agua.inkedge, what .. ": tinta")
			eq(btn.chargeCooldown.draw, true, what .. ": con filo")
			eq(other.chargeCooldown.tex, "edge", what .. ": botón ajeno sin tocar")
		end
	end
	-- el cooldown normal no es del botón (otro padre o ninguno): solo el
	-- tercero (las cargas) puede llevar la tinta
	for _, form in ipairs({ "button", "frame" }) do
		for _, parent in ipairs({ "other", "none" }) do
			local HUI, env, modules = new({ look = "ZEN", files = { "Modules/ActionBars.lua" },
				globals = { ActionButton_ApplyCooldown = function() end } })
			local btn = frame("Button")
			modules.ActionBars.SkinButton(btn)
			btn.chargeCooldown = newCooldown()
			btn.chargeCooldown.GetParent = function() return btn end
			local normal = stub.CreateFrame("Cooldown", nil, parent == "other" and stub.CreateFrame("Frame") or nil)
			env.ActionButton_ApplyCooldown(normal, nil, form == "button" and btn or btn.chargeCooldown)
			eq(btn.chargeCooldown.tex, HUI.media.agua.inkedge, form .. " / " .. parent .. ": tinta por el tercero")
		end
	end
	-- TÁCTICO: sin enganche
	local _, env, modules = new({ look = "TACTICAL", files = { "Modules/ActionBars.lua" },
		globals = { ActionButton_ApplyCooldown = function() end } })
	modules.ActionBars.SkinButton(frame("Button"))
	eq(modules.ActionBars.chargeHooked, nil, "TÁCTICO: sin enganche")
end)

test("cargas: TÁCTICO sin enganche; sin la función no pasa nada", function()
	local _, env, AB = chargeEnv("TACTICAL")
	local btn = frame("Button")
	AB.SkinButton(btn)
	env.StartChargeCooldown(btn)
	eq(btn.chargeCooldown.tex, "edge", "sin tinta")
	eq(AB.chargeHooked, nil, "sin enganche")
	local _, _, modules = new({ files = { "Modules/ActionBars.lua" } })
	modules.ActionBars.SkinButton(frame("Button"))
	eq(modules.ActionBars.chargeHooked, nil, "sin StartChargeCooldown")
end)

---------------------------------------------------------------------------
-- B8 · Cooldowns: el trazo del proc acaba como el filo final
---------------------------------------------------------------------------
local function cdItem()
	local item = frame("Frame")
	item:SetSize(40, 40)
	item.Icon = item:CreateTexture()
	function item.Icon:IsObjectType(k) return k == "Texture" end
	return item
end

-- vestido de un icono de Esenciales con la forma pedida
local function cdSkin(look, shape, cdLook)
	local SAM, viewer = newSAM(), stub.CreateFrame("Frame")
	function viewer:OnAcquireItemFrame() end
	local HUI, env, modules = new({ look = look, files = { "Modules/Cooldowns.lua" },
		globals = { ActionButtonSpellAlertManager = SAM, EssentialCooldownViewer = viewer } })
	HUI.db.cooldowns = { look = cdLook, rows = shape and { ess = { shape = shape } } or nil }
	local CD = modules.Cooldowns
	CD.hooked = {} -- (lo pone CD:Enable)
	CD:HookViewer("EssentialCooldownViewer", "icon")
	CD:HookProcs()
	local item = cdItem()
	viewer:OnAcquireItemFrame(item)
	eq(CD.lastError, nil, "vestido sin errores")
	-- los cuatro lados: las texturas de la capa 6 que nacen ocultas
	local sides = {}
	for _, c in ipairs(item.children) do
		if c.kind == "Texture" and c.colorTex and not c.shown then sides[#sides + 1] = c end
	end
	return HUI, SAM, item, sides, CD
end

test("Cooldowns ZEN: ShowAlert traza (StrokeIn) y HideAlert apaga", function()
	local _, SAM, item, sides = cdSkin("ZEN")
	eq(#sides, 4, "cuatro lados")
	SAM:ShowAlert(item)
	eq(item.SpellActivationAlert.alphaV, 0, "sin brillo")
	eq(sides[1].shown, true, "primer lado trazándose")
	eq(sides[2].shown, false, "el resto, después")
	SAM:HideAlert(item)
	for i = 1, 4 do eq(sides[i].shown, false, "apagado " .. i) end
	eq(item.SpellActivationAlert.alphaV, 1, "su brillo, devuelto")
end)

test("Cooldowns: forma del estilo = media casilla por lado (filo entero al cerrar)", function()
	local _, SAM, item, sides = cdSkin("ZEN")
	SAM:ShowAlert(item)
	eq(sides[1].h, 20, "arriba: media casilla")
	eq(sides[2].w, 20, "derecha: media casilla")
	eq(#sides[1].masks, 1, "con la máscara del filo")
	eq(sides[1].colorTex[4], 1, "alfa del filo final")
end)

test("Cooldowns: CUADRADA traza con el alfa del filo final", function()
	local _, SAM, item, sides = cdSkin("ZEN", "SQUARE")
	SAM:ShowAlert(item)
	eq(sides[1].colorTex[4], 0.35, "alfa 0.35")
	eq(sides[1].h, 2, "línea de 2 px")
	eq(#sides[1].masks, 0, "sin máscara")
end)

test("Cooldowns: piel recortada (ESTELAR) sin pasar de las esquinas", function()
	local _, SAM, item, sides, CD = cdSkin("ZEN", nil, "ESTELAR")
	SAM:ShowAlert(item)
	local k = CD.PROC_SLICE_INSET
	eq(sides[1].points[1][4], k, "arriba empieza dentro")
	eq(sides[1].points[2][4], -k, "y acaba dentro")
	eq(sides[2].points[1][5], -k, "derecha empieza dentro")
	eq(sides[1].colorTex[4], 1, "alfa entero")
end)

test("Cooldowns: con «proc» apagado, el filo de golpe", function()
	local HUI, SAM, item, sides = cdSkin("ZEN")
	HUI.db.style.anim = { proc = false }
	SAM:ShowAlert(item)
	for i = 1, 4 do eq(sides[i].shown, false, "sin lados " .. i) end
end)

---------------------------------------------------------------------------
-- Tooltip: entrada con y sin FUNDIDOS
---------------------------------------------------------------------------
local function tipAnim(look, anim)
	local HUI, _, modules = new({ look = look, files = { "Modules/Tooltip.lua" } })
	HUI.db.style.anim = anim
	local tt = stub.CreateFrame("Frame")
	modules.Tooltip.Animate(tt)
	return tt, HUI, modules.Tooltip
end

test("tooltip: con FUNDIDOS más lento y crece de 0,96", function()
	local tt = tipAnim("ZEN")
	local p = tt.huiAnimParts
	eq(p.alpha.duration, 0.22, "alfa")
	eq(p.move.duration, 0.22, "subida")
	eq(p.scale.duration, 0.22, "escala")
	eq(p.scale.scaleFrom[1], 0.96, "desde 0,96")
	eq(tt.huiAnim.plays, 1, "suena")
end)

test("tooltip: sin FUNDIDOS (u otro estilo) como siempre", function()
	for _, case in ipairs({ { "ZEN", { fade = false } }, { "ZEN", { on = false } }, { "TACTICAL" } }) do
		local tt = tipAnim(case[1], case[2])
		local p = tt.huiAnimParts
		eq(p.alpha.duration, 0.14, "alfa")
		eq(p.scale.scaleFrom[1], 1, "sin crecer")
	end
end)

test("tooltip: cambiar FUNDIDOS reajusta el mismo grupo", function()
	local tt, HUI, TT = tipAnim("ZEN")
	HUI.db.style.anim.fade = false
	TT.Animate(tt)
	eq(tt.huiAnimParts.alpha.duration, 0.14, "vuelve a lo de siempre")
	eq(#tt.children, 1, "un solo grupo")
end)

test("tooltip: apagar FUNDIDOS a media entrada la corta", function()
	local HUI, env, modules = new({ files = { "Modules/Tooltip.lua" } })
	local tt = stub.CreateFrame("Frame")
	env.GameTooltip = tt
	modules.Tooltip.Animate(tt)
	HUI.db.style.anim.fade = false
	HUI:AnimChanged()
	eq(tt.huiAnim.playing, false, "parada")
end)

---------------------------------------------------------------------------
-- Data bar: fundido de las celdas que cambian solas
---------------------------------------------------------------------------
local function dataCell(key)
	local HUI, env, modules = new({ files = { "Modules/DataBar.lua" } })
	local fades = 0
	HUI.FadeIn = function() fades = fades + 1 end
	local out = { text = "a", state = "ok" }
	local cell = { def = { key = key, update = function() return out.text, out.state end },
		value = stub.CreateFrame("Frame"), led = { SetState = function() end } }
	cell.value.SetTextColor = function() end
	return function() modules.DataBar.UpdateCell(cell) return fades end, out, env
end

test("Data bar: la primera vez no cuenta", function()
	local update = dataCell("time")
	eq(update(), 0, "primera pintura")
	eq(update(), 0, "sin cambios")
end)

test("Data bar: FPS / latencia solo al cambiar de nivel", function()
	local update, out = dataCell("perf")
	update()
	out.text = "b"
	eq(update(), 0, "cifra nueva, mismo nivel")
	out.state = "warn"
	eq(update(), 1, "nivel nuevo")
	eq(update(), 1, "igual: nada")
	out.state = "ok"
	eq(update(), 2, "otra vez (sin espera)")
end)

test("Data bar: la hora como mucho cada 10 s", function()
	local update, out, env = dataCell("time")
	env.now = 100
	update()
	out.text = "b"
	eq(update(), 1, "texto nuevo")
	env.now = 105
	out.text = "c"
	eq(update(), 1, "a los 5 s: no")
	env.now = 110
	out.text = "d"
	eq(update(), 2, "a los 10 s: sí")
end)

test("Data bar: las demás celdas no se funden", function()
	local update, out = dataCell("gold")
	update()
	out.text, out.state = "b", "warn"
	eq(update(), 0, "oro")
end)

---------------------------------------------------------------------------
-- B11 · Stance (Forever): onda al pulsar y tinta en sus botones
---------------------------------------------------------------------------
local function stance(look)
	local HUI, env, modules = new({ look = look, forever = true, files = { "Modules/Stance.lua" } })
	return HUI, modules.ClassPanel.K
end

test("Stance ZEN / POP: Slot y BigKey con onda y tinta", function()
	for _, look in ipairs({ "ZEN", "POP" }) do
		local _, K = stance(look)
		for _, kind in ipairs({ "Slot", "BigKey" }) do
			local b = K[kind](stub.CreateFrame("Frame"), false)
			eq(b.huiRipple ~= nil, true, look .. " " .. kind .. ": onda")
			eq(type(rawget(b.cd, "SetEdgeTexture")), "function", look .. " " .. kind .. ": tinta enganchada")
		end
	end
end)

test("Stance TÁCTICO: sin onda ni tinta", function()
	local _, K = stance("TACTICAL")
	local b = K.Slot(stub.CreateFrame("Frame"), false)
	eq(b.huiRipple, nil, "sin onda")
	eq(rawget(b.cd, "SetEdgeTexture"), nil, "sin tinta")
end)

---------------------------------------------------------------------------
-- Teclas para diálogos: el teclado nunca queda atrapado en combate
---------------------------------------------------------------------------
test("diálogos: si empieza un combate con la ventana del PNJ abierta, el teclado no queda atrapado", function()
	local gossip = stub.CreateFrame("Frame")
	gossip.IsVisible = function(s) return s.shown end
	gossip.shown = false
	local quest = stub.CreateFrame("Frame")
	quest.IsVisible, quest.shown = gossip.IsVisible, false
	local HUI, env, modules = new({ files = { "Modules/DialogKeys.lua" },
		globals = { GossipFrame = gossip, QuestFrame = quest } })
	function HUI:SafeRegister(f, ...) for i = 1, select("#", ...) do f:RegisterEvent((select(i, ...))) end end
	local combat = false
	env.InCombatLockdown = function() return combat end
	local made = {}
	env.CreateFrame = function(...) local f = stub.CreateFrame(...) made[#made + 1] = f return f end
	local DK = modules.DialogKeys
	DK:Enable()
	local kb = DK.kb
	local ev = made[#made]
	-- en WoW, cambiar la propagación en combate está prohibido
	function kb:EnableKeyboard(v) self.kbd = v end
	function kb:SetPropagateKeyboardInput(v) assert(not combat, "propagación en combate") self.prop = v end
	-- se abre el diálogo y se pulsa «1» (lo usa Enso: no pasa al juego)
	gossip.shown = true
	gossip.scripts.OnShow(gossip)
	eq(kb.kbd, true, "teclado con el diálogo abierto")
	DK.OnKey = function() return true end
	kb.scripts.OnKeyDown(kb, "1")
	eq(kb.prop, false, "la tecla usada no pasa")
	-- el PNJ ataca: entra el combate y se cierra la ventana ya en combate
	if ev.events and ev.events.PLAYER_REGEN_DISABLED then ev.scripts.OnEvent(ev, "PLAYER_REGEN_DISABLED") end
	combat = true
	gossip.shown = false
	gossip.scripts.OnHide(gossip)
	eq(not kb.kbd or kb.prop == true, true, "las teclas llegan al juego durante el combate")
end)

-- Un /run cuenta como código del addon aunque salga de un botón seguro. La
-- ventana de talentos y hechizos toca las barras de acción al abrirse: abierta
-- así, quedaban contaminadas y el juego las bloqueaba en combate (2026-12-27)
T.test("talentos y hechizos nunca se abren con /run ni desde nuestro código", function()
	local toc = assert(io.open(T.stub.root .. "Enso.toc")):read("*a")
	local seen = 0
	for path in toc:gmatch("[^\r\n]+%.lua") do
		local src = assert(io.open(T.stub.root .. path:gsub("\\", "/"))):read("*a")
		seen = seen + 1
		for _, fn in ipairs({ "OpenToClassTalentsTab", "ToggleSpellBookFrame", "TogglePlayerSpellsFrame", "ToggleClassTalentOrSpecFrame",
			"ToggleTalentFrame", "OpenToSpellBookTab", "ToggleSpellBook%(" }) do
			T.eq(src:find(fn), nil, path .. ": " .. fn)
		end
	end
	T.eq(seen > 50, true, "se leyeron los archivos")
end)

---------------------------------------------------------------------------
-- Subir de nivel (2026-12-27): marco de mascota de Blizzard y barras
---------------------------------------------------------------------------
test("marco de Blizzard aparcado: si vuelve en combate no se ve, y al salir se aparca", function()
	local combat, made = true, {}
	local HUI, env = new({ files = { "Widgets.lua" },
		globals = { wipe = function(t) for k in pairs(t) do t[k] = nil end return t end,
			Enum = { StatusBarInterpolation = { ExponentialEaseOut = 1, Immediate = 0 } } } })
	env.InCombatLockdown = function() return combat end
	env.CreateFrame = function(...) local f = stub.CreateFrame(...) made[#made + 1] = f return f end
	local hidden, container = stub.CreateFrame("Frame"), stub.CreateFrame("Frame")
	local pet = stub.CreateFrame("Button")
	combat = false
	HUI:KeepParked(pet, hidden)
	eq(pet:GetParent(), hidden, "aparcado al entrar")
	-- Blizzard reaplica sus marcos en pleno combate
	combat = true
	pet:SetParent(container)
	eq(pet:GetParent(), container, "en combate no se le puede cambiar el padre")
	eq(pet.alphaV, 0, "pero no se ve")
	combat = false
	local w = made[#made]
	w.scripts.OnEvent(w, "PLAYER_REGEN_ENABLED")
	eq(pet:GetParent(), hidden, "aparcado al salir")
	-- fuera de combate, al momento
	pet:SetParent(container)
	eq(pet:GetParent(), hidden, "fuera de combate vuelve enseguida")
end)

---------------------------------------------------------------------------
-- Lo que el juego bloquea: celdas en combate y tooltips prohibidos (1.7.1)
---------------------------------------------------------------------------
test("Data bar: en combate la celda no se ensancha; al salir, sí", function()
	local _, env, modules = new({ files = { "Modules/DataBar.lua" } })
	local DB, fight, docks = modules.DataBar, true, 0
	env.InCombatLockdown = function() return fight end
	DB.bar, DB.ApplyDock = stub.CreateFrame("Frame"), function() docks = docks + 1 end
	local cell = { minUsed = 60, w = 100, value = { GetStringWidth = function() return 90 end } }
	cell.GetWidth = function(s) return s.w end
	cell.SetWidth = function(s, w) if fight then error("bloqueado") end s.w = w end
	DB.cells = { gold = cell }
	DB.GrowCell(cell)
	eq(cell.w, 100, "en combate, quieta")
	fight = false
	DB:GrowPending()
	eq(cell.w, 150, "al salir cabe el valor")
	env.C_Timer.fire()
	eq(docks, 1, "y la barra se recoloca una vez")
	-- el combate empieza entre ensanchar y recolocar: no se pierde
	cell.value.GetStringWidth = function() return 140 end
	DB.GrowCell(cell)
	fight = true env.C_Timer.fire()
	eq(docks, 1, "en combate no se recoloca")
	fight = false DB:GrowPending() env.C_Timer.fire()
	eq(docks, 2, "al salir, sí")
	DB:GrowPending() env.C_Timer.fire()
	eq(docks, 2, "sin nada pendiente no hace nada")
end)

-- Marco que el juego puede volver prohibido: tocarlo (él o sus piezas) da error
local function forbiddable()
	local state = { off = false }
	local function guard(o)
		return setmetatable({ IsForbidden = function() return state.off end }, { __index = function(_, k)
			local v = o[k]
			if type(v) ~= "function" then return v end
			return function(_, ...)
				if state.off then error("objeto prohibido: " .. k) end
				return v(o, ...)
			end
		end, __newindex = function(_, k, v) o[k] = v end })
	end
	return state, guard
end
test("tooltip: si el juego lo vuelve prohibido no se toca", function()
	local HUI, _, modules = new({ files = { "Modules/Tooltip.lua" } })
	local state, guard = forbiddable()
	local raw = stub.CreateFrame("Frame")
	raw.HasScript = function() return true end
	raw.GetName = function() return "EmbeddedItemTooltip" end
	raw.SetBackdrop = false
	local alpha, painted = 0, 0
	raw.NineSlice = guard({ SetAlpha = function() alpha = alpha + 1 end })
	local tt = guard(raw)
	HUI.CreateBackground = function() end
	HUI.CreateBorder = function(_, f) f.huiBorder = { guard({ SetVertexColor = function() painted = painted + 1 end }) } end
	modules.Tooltip.Style(tt)
	eq(alpha, 1, "normal: se le quita el marco") eq(painted, 1, "y se pinta el borde")
	state.off = true
	raw.scripts.OnShow(tt) raw.scripts.OnTooltipCleared(tt)
	eq(alpha, 1, "prohibido: marco sin tocar") eq(painted, 1, "borde sin tocar")
	state.off = false
	raw.scripts.OnShow(tt) raw.scripts.OnTooltipCleared(tt)
	eq(alpha, 2, "vuelve a ser normal") eq(painted, 2, "y se pinta otra vez")
end)
test("adornos: un marco prohibido que cambia de tamaño no da error", function()
	local HUI = new({ look = "TACTICAL", files = { "Widgets.lua" }, globals = { Enum = {} } })
	local state, guard = forbiddable()
	local raw, sized = stub.CreateFrame("Frame"), 0
	raw.CreateTexture = function()
		local t = guard({ IsShown = function() return true end, SetShown = function() end, SetVertexColor = function() end,
			SetTexture = function() end, SetPoint = function() end, SetSize = function() end, SetWidth = function() sized = sized + 1 end })
		return t
	end
	raw.GetWidth, raw.GetHeight = function() return 200 end, function() return 100 end
	local f = guard(raw)
	HUI.FrameColor = function() end
	f.huiIsPanel = true
	pcall(HUI.CreateBorder, HUI, f) -- (basta con los adornos: el borde usa más cosas del juego)
	eq(sized, 1, "adornos puestos")
	state.off = true
	raw.scripts.OnSizeChanged(f, 150, 48)
	eq(sized, 1, "prohibido: sin tocar")
	state.off = false
	raw.scripts.OnSizeChanged(f, 150, 48)
	eq(sized, 2, "normal: se ajusta")
end)

---------------------------------------------------------------------------
-- Data bar: el martillo del taller junto a las profesiones
---------------------------------------------------------------------------
local function profBar(list)
	local HUI, env, modules = new({ files = { "Modules/DataBar.lua" } })
	local DB, opened = modules.DataBar, {}
	env.GameTooltip_Hide = function() end
	HUI.db.workshop = {}
	modules.Professions = { Scan = function() return list end }
	modules.Workshop = { Toggle = function(_, tab) opened[#opened + 1] = tab or "abrir" end }
	DB:BuildProfs(stub.CreateFrame("Frame"))
	DB:RebuildProfs()
	return DB, HUI, opened, env
end
local function prof(name, primary)
	return { name = name, primary = primary, level = 10, max = 75, mod = 0, spells = {}, icon = 1 }
end

test("Data bar: el martillo del taller va tras las profesiones y lo abre", function()
	local without = { prof("Herrería", true), prof("Cocina", false) }
	local DB, HUI, opened = profBar(without)
	local k = DB.profShop
	eq(k.shown, true, "a la vista")
	local w = DB.profW
	k.scripts.OnClick(k, "LeftButton")
	k.scripts.OnClick(k, "RightButton")
	eq(table.concat(opened, " "), "abrir queue", "clic y clic derecho")
	HUI.db.workshop.barButton = false
	DB:RebuildProfs()
	eq(k.shown, false, "se puede quitar")
	eq(w - DB.profW, DB.SHOP_W, "y no deja hueco")
	HUI.db.workshop = { enabled = false }
	DB:RebuildProfs()
	eq(k.shown, false, "con el taller apagado no sale")
end)
test("Data bar: sin profesiones no hay martillo; con solo secundarias, sí", function()
	local DB = profBar({})
	eq(DB.profShop.shown, false, "sin profesiones")
	eq(DB.profW <= 1, true, "sin hueco")
	DB = profBar({ prof("Cocina", false) })
	eq(DB.profShop.shown, true, "solo secundarias")
end)

---------------------------------------------------------------------------
-- Globos de ayuda: cerrarlos llamando a HelpTip:Hide hacía correr el código de
-- Blizzard a nombre de Enso; el aviso «talentos sin gastar» (al subir de nivel)
-- dejaba marcadas las barras al abrir talentos (bloqueos en combate, 2027-01-01)
---------------------------------------------------------------------------
test("globos de ayuda: se ocultan sin ejecutar funciones de Blizzard", function()
	local called, active = {}, {}
	local function tip(parent, text)
		local f = { info = { text = text }, shown = true }
		function f:GetParent() return parent end
		function f:Hide() self.shown = false end
		function f:Close() called[#called + 1] = "Close" end
		function f:Matches() called[#called + 1] = "Matches" return true end
		active[#active + 1] = f
		return f
	end
	local HelpTip = { framePool = { EnumerateActive = function()
		local i = 0
		return function() i = i + 1 return active[i] end
	end } }
	function HelpTip:Show() return true end
	function HelpTip:Hide() called[#called + 1] = "Hide" end
	local HUI, env, modules = new({ files = { "Modules/QoL.lua" }, globals = { HelpTip = HelpTip, SetCVar = function() end } })
	HUI.db.qol = { tutorials = true }
	modules.QoL:ApplyTutorials()
	local mine, other = tip(env.UIParent, "Talentos sin gastar"), tip(env.UIParent, "otro")
	HelpTip:Show(env.UIParent, { text = "Talentos sin gastar" })
	env.C_Timer.fire()
	eq(mine.shown, false, "el globo se va")
	eq(other.shown, true, "los demás no se tocan")
	eq(table.concat(called, " "), "", "ninguna función de Blizzard")
	-- el juego lo cerró antes: sin datos ya no se toca
	mine.shown, mine.info = true, nil
	HelpTip:Show(env.UIParent, { text = "Talentos sin gastar" })
	env.C_Timer.fire()
	eq(mine.shown, true, "ya cerrado")
end)

-- Equipar, usar y reemplazar encantamiento solo los puede confirmar la ventana del
-- juego (2027-01-01): hacerlo desde Enso se bloqueaba, y cerrarla lo cancelaba
test("comodidades: solo se acepta sola la confirmación del botín", function()
	local did, events, timers = {}, {}, {}
	local function note(n) return function(...) did[#did + 1] = n .. ":" .. tostring((...)) end end
	local G = { C_Item = {}, StaticPopup_Hide = note("cierra"), C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end } }
	for _, n in ipairs({ "ConfirmLootSlot", "ConfirmLootRoll", "EquipPendingItem", "ConfirmBindOnUse", "ReplaceEnchant", "ReplaceTradeskillEnchant" }) do
		G[n], G.C_Item[n] = note(n), note(n)
	end
	local HUI, env, modules = new({ files = { "Modules/QoL.lua" }, globals = G })
	HUI.db.qol = { confirmBoE = true, confirmEnchant = true } -- guardado de antes
	modules.QoL:ApplyConfirms()
	local f = modules.QoL.confirmEv
	for _, e in ipairs({ "LOOT_BIND_CONFIRM", "EQUIP_BIND_CONFIRM", "EQUIP_BIND_TRADEABLE_CONFIRM", "USE_BIND_CONFIRM", "REPLACE_ENCHANT", "REPLACE_TRADESKILL_ENCHANT" }) do
		if f.events[e] then f.scripts.OnEvent(f, e, 3) end
	end
	for _, fn in ipairs(timers) do fn() end
	eq(table.concat(did, " "), "ConfirmLootSlot:3 cierra:LOOT_BIND")
end)

-- El panel de recordatorios se queda visible y transparente cuando no falta
-- nada: bloqueado, el ratón (girar la cámara) tiene que pasar a través
test("Recordatorios: el panel bloqueado no se queda con el ratón", function()
	local HUI, _, modules = new({ files = { "Modules/Reminders.lua" }, globals = { RegisterStateDriver = function() end } })
	local got
	rawset(HUI, "MakeMovable", function(_, _, key, _, o) if key == "reminders" then got = o end end)
	rawset(HUI, "CreatePanel", function() return stub.CreateFrame("Frame") end)
	local RM = modules.Reminders
	RM.Update = function() end
	RM:Enable()
	eq(got and got.mouseOnlyUnlocked, true, "solo recibe el ratón en MOVE UI")
end)
