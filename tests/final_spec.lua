local T = ...
local stub, test, eq = T.stub, T.test, T.eq

---------------------------------------------------------------------------
-- 1.7.0 y siguientes: página de teclas, compartir perfil, pantalla de descanso y novedades,
-- construidas de verdad sobre Config.lua y usadas como en el juego
---------------------------------------------------------------------------
local FILES = { "Modules/BarCensus.lua", "Modules/Config.lua", "Modules/KeysCore.lua", "Modules/KeysPage.lua",
	"Modules/Share.lua", "Modules/SharePage.lua", "Modules/Rest.lua", "Modules/News.lua" }

local function new(o)
	o = o or {}
	local W = { now = 1000, combat = false, binds = {}, set = 1, sounds = {}, popups = {}, afk = false, actions = {}, propagate = {} }
	for _, b in ipairs(o.binds or {}) do W.binds[#W.binds + 1] = { b[1], b[2] } end
	for _, s in ipairs(o.actions or {}) do W.actions[s] = true end
	local env = setmetatable({}, { __index = _G })
	env._G = env
	env.CreateFrame = function(kind, name, parent)
		local f = stub.CreateFrame(kind, name, parent)
		if name then env[name] = f end
		return f
	end
	env.UIParent = stub.CreateFrame("Frame")
	env.UIParent:SetSize(1920, 1080)
	env.C_Timer = stub.timers()
	env.StaticPopupDialogs, env.UISpecialFrames, env.tinsert = {}, {}, table.insert
	env.StaticPopup_Show = function(n) W.popups[#W.popups + 1] = n end
	env.InCombatLockdown = function() return W.combat end
	env.GetTime = function() return W.now end
	env.date = function(f) return f == "%I:%M %p" and "09:47 PM" or "21:47" end
	env.GameTooltip = stub.CreateFrame("Frame")
	env.IsAltKeyDown, env.IsControlKeyDown = function() end, function() end
	env.IsShiftKeyDown = function() return W.shift end
	env.GetBindingKey = function(cmd)
		local r = {}
		for _, e in ipairs(W.binds) do if e[2] == cmd then r[#r + 1] = e[1] end end
		return unpack(r)
	end
	env.GetBindingAction = function(k) for _, e in ipairs(W.binds) do if e[1] == k then return e[2] end end return "" end
	env.SetBinding = function(k, cmd)
		for i, e in ipairs(W.binds) do if e[1] == k then table.remove(W.binds, i) break end end
		if cmd then W.binds[#W.binds + 1] = { k, cmd } end
		return true
	end
	env.GetBindingText = function(k) return k end
	env.GetCurrentBindingSet = function() return W.set end
	env.SaveBindings, env.LoadBindings = function(n) W.set = n end, function() end
	env.GetActionBarToggles = function() return o.bar2 ~= false, false, true, false, false, false, false end
	env.HasAction = function(s) return W.actions[s] or false end
	env.GetActionTexture, env.GetActionText = function() return 1 end, function() end
	env.GetActionInfo = function(s) return "spell", s end
	env.C_Spell = { GetSpellName = function(id) return "Hechizo" .. id end }
	env.BINDING_NAME_TOGGLEBAG = "Abrir bolsa"
	env.UnitName, env.GetRealmName = function() return "Brumo" end, function() return "Skyfury" end
	env.UnitIsAFK = function() return W.afk end
	env.IsInInstance = function() return W.instance or false end
	env.GetInventoryItemDurability = function(s) if s == 5 then return W.dur or 100, 100 end end
	env.C_Container = { GetContainerNumFreeSlots = function(b) return b == 0 and (W.free or 16) or 0, 0 end, GetContainerNumSlots = function() return 16 end }
	env.HasNewMail = function() return W.mail end
	env.GetRealZoneText = function() return "Ventormenta" end
	env.GetPhysicalScreenSize = function() return 1920, 1080 end
	env.issecretvalue = stub.issecret
	for k, v in pairs(o.env or {}) do env[k] = v end

	local ns, HUI = stub.new({ IS_FOREVER = o.forever ~= false, isAlegre = o.look ~= "ZEN", isMinimal = o.look == "ZEN", noConsole = true, noCodes = true,
		look = o.look == "ZEN" and "MINIMAL" or "ALEGRE", modules = {}, moduleOrder = {}, commands = {}, char = {}, layoutName = "A",
		db = o.db or { locked = true, style = { look = "ALEGRE", uiScale = 1 }, layouts = { A = { positions = {} } } } })
	HUI.colors = setmetatable({}, { __index = function(t, k) local c = { 0.5, 0.5, 0.5, 1 } t[k] = c return c end })
	HUI.media = { white = "w", path = "P\\", font = "f", fontBold = "fb" }
	function HUI:NewModule(n) local m = { name = n } self.modules[n] = m self.moduleOrder[#self.moduleOrder + 1] = n return m end
	function HUI:CreateText(p, size) local t = p:CreateFontString() t:SetFont("f", size or 9, "") return t end
	function HUI:CreateBackground(f, c) f.huiBg = f:CreateTexture() f.huiBg:SetVertexColor(unpack(c or { 0, 0, 0, 1 })) return f.huiBg end
	function HUI:CreateBorder(f) f.huiBorder = { f:CreateTexture() } end
	function HUI:CreateLED(p) return p:CreateTexture() end
	function HUI:CreateIcon(p) return p:CreateTexture() end
	function HUI:ShowLabel(s) return s end
	function HUI:FS(n) return n end
	function HUI:Sound(s) W.sounds[#W.sounds + 1] = s end
	function HUI:Print(s) W.said = s end
	function HUI:Anim() return true end
	function HUI:Reload() W.reloaded = true end
	function HUI:LookKey(v) return v or "MINIMAL" end
	function HUI:SetLook(look) self.db.style.look = look end
	function HUI:SaveLookProfile() end
	function HUI:SaveNamedProfile(why) W.copy = why return { name = why .. " - Brumo" } end
	function HUI:ModulesOn() return { rest = true } end
	function HUI:SetModulesOn(on) W.on = on end
	function HUI:RegisterCommand(c, h, fn) self.commands[c] = fn end
	function HUI:SafeRegister(f, ...) for i = 1, select("#", ...) do f:RegisterEvent((select(i, ...))) end end
	setmetatable(HUI, { __index = function(_, k) if type(k) == "string" and k:match("^%u%l") then return function() end end end })
	for _, path in ipairs(FILES) do
		local chunk = assert(loadfile(stub.root .. path))
		setfenv(chunk, env)
		chunk("Enso", ns)
	end
	W.env, W.ns, W.HUI, W.CF = env, ns, HUI, HUI.modules.Config
	W.CF.frame = stub.CreateFrame("Frame")
	return W
end
local function page(W)
	local p = stub.CreateFrame("Frame")
	p.words, p.sections, p.cardHost = {}, {}, stub.CreateFrame("Frame")
	p.IsVisible = function() return true end
	return p
end
local function strict(fn)
	stub.strictFont = true
	local ok, err = pcall(fn)
	stub.strictFont = nil
	if not ok then error(err, 0) end
end

---------------------------------------------------------------------------
-- Teclas
---------------------------------------------------------------------------
local function keysPage(o)
	local W = new(o)
	local KP = W.ns.KeysPage
	W.CF:BuildKeybinds(page(W))
	W.CF:RefreshKeybinds()
	W.KP = KP
	function W.cell(r, i) return KP.rows[r].cells[i] end
	function W.click(b, button) b.scripts.OnClick(b, button or "LeftButton") end
	function W.key(k) KP.ear.scripts.OnKeyDown(KP.ear, k) end
	return W, KP
end
local BINDS = { { "1", "ACTIONBUTTON1" }, { "Q", "TOGGLEBAG" }, { "SHIFT-1", "MULTIACTIONBAR1BUTTON1" } }
local ACTIONS = { 1, 2, 61, 62 }

test("página de teclas: barras encendidas, tecla corta, + sin tecla y cuenta", function()
	strict(function()
		for _, look in ipairs({ "POP", "ZEN" }) do
			local W, KP = keysPage({ look = look, binds = BINDS, actions = ACTIONS })
			eq(table.concat(KP.Bars(), " "), "1 2 4", "las que están encendidas")
			eq(KP.rows[3].name.text, "Barra 4", "su nombre") eq(KP.rows[4].cells[1].shown, false, "las demás no se ven")
			eq(W.cell(1, 1).key.text, "1", "tecla") eq(W.cell(1, 2).key.text, "+", "hechizo sin tecla") eq(W.cell(1, 3).key.text, "", "vacío")
			eq(W.cell(2, 1).key.text, "S1", "corta") eq(KP.rows[1].count.text, "1 de 2", "cuenta") eq(KP.rows[3].count.text, "vacía", "sin hechizos")
			eq(KP.name.text, "Elige un botón", "nada elegido") eq(KP.box.shown, false, "sin recuadro") eq(KP.clear.shown, false, "nada que quitar")
		end
	end)
end)
test("página de teclas: clic, tecla y listo; el teclado se suelta", function()
	strict(function()
		local W, KP = keysPage({ binds = BINDS, actions = ACTIONS })
		local listening
		KP.ear.EnableKeyboard = function(_, v) listening = v end
		W.click(W.cell(1, 2))
		eq(listening, true, "escucha") eq(KP.box.text.text, "Pulsa una tecla", "lo dice") eq(KP.name.text, "Hechizo2", "hechizo") eq(KP.where.text, "Barra 1 · botón 2", "dónde")
		W.key("LSHIFT") eq(listening, true, "Mayús sola no cuenta")
		W.shift = true W.key("R") W.shift = nil
		eq(W.env.GetBindingKey("ACTIONBUTTON2"), "SHIFT-R", "asignada") eq(listening, false, "suelta el teclado") eq(W.cell(1, 2).key.text, "SR", "se ve")
		eq(KP.rows[1].count.text, "2 de 2", "cuenta al día")
		W.key("W") eq(W.env.GetBindingKey("ACTIONBUTTON2"), "SHIFT-R", "andar después no cambia nada")
		W.click(KP.undo) eq(W.env.GetBindingKey("ACTIONBUTTON2"), nil, "deshacer")
		W.click(W.cell(1, 2)) W.key("ESCAPE") eq(listening, false, "ESC también lo suelta") eq(W.env.GetBindingKey("ACTIONBUTTON2"), nil, "sin cambios")
	end)
end)
test("página de teclas: tecla ocupada, ratón, rueda, sugeridas y borrar", function()
	strict(function()
		local W, KP = keysPage({ binds = BINDS, actions = ACTIONS })
		W.click(W.cell(1, 2)) W.key("Q")
		eq(KP.use.shown, true, "pregunta") eq(KP.freeTitle.shown, false, "sin sugerencias a la vez") eq(KP.msg.text:find("Abrir bolsa", 1, true) ~= nil, true, "dice de quién es")
		W.click(KP.leave) eq(W.env.GetBindingKey("TOGGLEBAG"), "Q", "dejarla") eq(KP.use.shown, false, "sin pregunta")
		W.click(W.cell(1, 2)) W.key("Q") W.click(KP.use)
		eq(W.env.GetBindingKey("ACTIONBUTTON2"), "Q", "usarla") eq(W.env.GetBindingKey("TOGGLEBAG"), nil, "la otra se queda sin ella")
		W.click(W.cell(1, 2)) W.click(W.cell(2, 2), "Button4") eq(W.env.GetBindingKey("ACTIONBUTTON2"), "BUTTON4", "ratón: para el elegido, no para el de debajo")
		W.click(W.cell(2, 2)) KP.box.scripts.OnMouseWheel(KP.box, 1) eq(W.env.GetBindingKey("MULTIACTIONBAR1BUTTON2"), "MOUSEWHEELUP", "rueda")
		W.click(W.cell(2, 2), "RightButton") eq(W.env.GetBindingKey("MULTIACTIONBAR1BUTTON2"), nil, "clic derecho borra")
		eq(KP.free[1].combo, "Q", "la primera libre") W.click(KP.free[1]) eq(W.env.GetBindingKey("MULTIACTIONBAR1BUTTON2"), "Q", "con un clic")
	end)
end)
test("página de teclas: atajos de Enso y juego de teclas por personaje", function()
	strict(function()
		local W, KP = keysPage({ binds = BINDS })
		local own
		for _, e in ipairs(KP.own) do if e.key and e.key.cmd == "ENSO_CONFIG" then own = e.key end end
		eq(own.text.text, "Sin tecla", "sin tecla") W.click(own) eq(own.text.text, "Pulsa una tecla", "la pide") W.key("F9")
		eq(W.env.GetBindingKey("ENSO_CONFIG"), "F9", "asignada") eq(own.text.text, "F9", "se ve")
		KP.SetScope(true) eq(W.set, 2, "solo este, sin preguntar") KP.SetScope(false)
		eq(W.popups[1], "ENSO_KEYS_ACCOUNT", "volver borra las suyas: pregunta") eq(W.set, 2, "y no cambia hasta aceptar")
		W.env.StaticPopupDialogs.ENSO_KEYS_ACCOUNT.OnAccept() eq(W.set, 1, "aceptado")
	end)
end)
test("página de teclas: el combate la deja en solo mirar y suelta el teclado", function()
	strict(function()
		local W, KP = keysPage({ binds = BINDS, actions = ACTIONS })
		local listening
		KP.ear.EnableKeyboard = function(_, v) listening = v end
		W.click(W.cell(1, 2)) W.combat = true KP.ear.scripts.OnEvent(KP.ear, "PLAYER_REGEN_DISABLED")
		eq(listening, false, "se puede andar") eq(KP.combat.shown, true, "avisa") eq(KP.freeTitle.shown, false, "sin sugerencias")
		W.click(W.cell(1, 1), "RightButton") eq(W.env.GetBindingKey("ACTIONBUTTON1"), "1", "no borra")
		W.combat = false KP.ear.scripts.OnEvent(KP.ear, "PLAYER_REGEN_ENABLED") eq(KP.combat.shown, false, "y vuelve")
	end)
end)

---------------------------------------------------------------------------
-- Compartir
---------------------------------------------------------------------------
test("página de compartir: exportar, pegar, elegir y aplicar", function()
	strict(function()
		local W = new()
		local SP = W.ns.SharePage
		W.CF:BuildShare(page(W))
		SP.edit.IsVisible = function() return true end
		SP.Refresh()
		local text = SP.edit.text
		eq(text:match("^ENSO2T:") ~= nil, true, "texto listo") eq(SP.act.text.text, "Seleccionar texto", "botón")
		SP.edit.scripts.OnTextChanged(SP.edit, true) eq(SP.edit.text, text, "no se puede estropear al copiar")
		SP.SetMode("IN") eq(SP.edit.text, "", "vacío") eq(SP.Any(), false, "nada que aplicar") SP.Act() eq(W.reloaded, nil, "el botón no hace nada")
		SP.edit:SetText("hola") SP.edit.scripts.OnTextChanged(SP.edit, true) W.env.C_Timer.fire()
		eq(SP.lead.text, "Ese texto no es un perfil de Enso.", "lo dice")
		SP.edit:SetText(text) SP.edit.scripts.OnTextChanged(SP.edit, true) SP.edit.scripts.OnTextChanged(SP.edit, true) W.env.C_Timer.fire()
		eq(SP.lead.text:find("Perfil POP hecho en 1920 × 1080", 1, true), 1, "de dónde sale") eq(SP.act.text.text, "Aplicar y recargar", "botón")
		W.combat = true SP.Act() eq(W.reloaded, nil, "en combate no") W.combat = false
		SP.off.PANELS = false SP.Act()
		eq(W.copy, "Antes de importar", "con copia") eq(W.reloaded, true, "recarga") eq(W.on, nil, "la parte apagada no entra")
	end)
end)

---------------------------------------------------------------------------
-- Pantalla de descanso
---------------------------------------------------------------------------
local function rest(o)
	local W = new(o)
	local RS = W.ns.Rest
	RS:Enable()
	function W.fire(e, a, b) RS.ev.scripts.OnEvent(RS.ev, e, a, b) end
	function W.away(v) W.afk = v W.fire("PLAYER_FLAGS_CHANGED", "player") end
	function W.up() return RS.frame ~= nil and RS.frame.shown end
	return W, RS
end
test("descanso: sale al ausentarse, se quita al volver y no insiste", function()
	strict(function()
		for _, look in ipairs({ "POP", "ZEN" }) do
			local W, RS = rest({ look = look })
			eq(W.up(), false, "no sale sola") W.away(true) eq(W.up(), true, "ausente")
			RS.frame.scripts.OnKeyDown(RS.frame, "PRINTSCREEN") eq(W.up(), true, "una captura no la quita")
			RS.frame.scripts.OnKeyDown(RS.frame, "W") eq(W.up(), false, "cualquier tecla")
			W.fire("PLAYER_FLAGS_CHANGED", "player") eq(W.up(), false, "no vuelve en la misma ausencia")
			W.away(false) W.away(true) eq(W.up(), true, "sí en la siguiente")
			W.fire("PLAYER_REGEN_DISABLED") eq(W.up(), false, "combate la quita")
			W.away(false) W.away(true) W.away(false) eq(W.up(), false, "dejar de estar ausente")
		end
	end)
end)
test("descanso: ni en combate, ni en mazmorra, ni moviendo paneles, ni apagada", function()
	local W, RS = rest()
	W.combat = true W.away(true) eq(W.up(), false, "combate") W.away(false) W.combat = false
	W.instance = true W.away(true) eq(W.up(), false, "mazmorra") W.away(false) W.instance = false
	W.HUI.db.locked = false W.away(true) eq(W.up(), false, "moviendo") W.away(false) W.HUI.db.locked = true
	W.afk = stub.secret() W.fire("PLAYER_FLAGS_CHANGED", "player") eq(W.up(), false, "dato secreto: nada")
	W.away(true) eq(W.up(), true, "normal") RS:SetLive(false) eq(W.up(), false, "apagada se quita")
	eq(next(RS.ev.events), nil, "y no escucha nada")
end)
test("descanso: lo pendiente, con nombres y sin inventar", function()
	strict(function()
		local W, RS = rest()
		W.fire("CHAT_MSG_WHISPER", "hola", "Antes") W.away(true)
		eq(#RS:Notes(), 0, "nada pendiente; lo de antes no cuenta") eq(RS.rows[1].shown, false, "sin filas")
		W.fire("CHAT_MSG_WHISPER", "hola", "Kaelis") W.fire("CHAT_MSG_WHISPER", "?", "Kaelis") W.fire("CHAT_MSG_BN_WHISPER", "x", stub.secret())
		W.mail, W.dur, W.free = true, 34, 3
		RS:Refresh()
		local n = RS:Notes()
		eq(n[1][1], "3 susurros sin leer", "cuántos") eq(n[1][2], "Kaelis", "de quién, sin repetir") eq(n[2][1], "Correo nuevo", "correo")
		eq(n[3][1], "Bolsas casi llenas", "34 % aún no avisa") eq(n[3][2], "3 huecos libres", "huecos")
		W.dur, W.free = 12, 0 n = RS:Notes() eq(n[3][2], "12 %", "durabilidad") eq(n[4][1], "Bolsas llenas", "llenas")
		W.now = W.now + 250 eq(RS:Since(W.now), "Ausente desde hace 4 min  ·  Ventormenta", "tiempo y zona")
		W.now = W.now + 3600 eq(RS:Since(W.now):find("1 h 4 min", 1, true) ~= nil, true, "horas")
	end)
end)

---------------------------------------------------------------------------
-- Novedades
---------------------------------------------------------------------------
local function news(db, o)
	o = o or {}
	local W = new(o)
	for k, v in pairs(db or {}) do W.HUI.db[k] = v end
	local NW = W.ns.News
	local made = {}
	local create = W.env.CreateFrame
	W.env.CreateFrame = function(...) local f = create(...) made[#made + 1] = f return f end
	NW:Enable()
	local ev = made[1]
	function W.enter(e) if ev then ev.scripts.OnEvent(ev, e or "PLAYER_ENTERING_WORLD") W.env.C_Timer.fire() end end
	function W.up() return NW.frame ~= nil and NW.frame.shown end
	return W, NW, ev
end
test("novedades: una vez por versión y nunca en una instalación nueva", function()
	strict(function()
		local W, NW, ev = news()
		eq(W.up(), false, "espera") W.enter() eq(W.up(), true, "tras actualizar") eq(W.HUI.db.news.seen, NW.VERSION, "vista")
		eq(next(ev.events), nil, "deja de escuchar")
		NW.frame:Hide()
		local W2, _, ev2 = news({ news = { seen = NW.VERSION } }) eq(ev2, nil, "ya vista: ni escucha") eq(W2.up(), false, "no sale")
		local _, _, ev3 = news({ news = { notify = false } }) eq(ev3, nil, "avisos apagados")
	end)
	-- el instalador la da por vista
	local src = assert(io.open(stub.root .. "Modules/Installer.lua")):read("*a")
	assert(src:find("if first and ns.News then ns.News.MarkSeen() end", 1, true), "instalación nueva")
end)
test("novedades: espera al combate, a la mazmorra y al instalador", function()
	local W = news()
	W.combat = true W.enter() eq(W.up(), false, "combate") W.combat = false W.instance = true W.enter("PLAYER_REGEN_ENABLED") eq(W.up(), false, "mazmorra")
	W.instance = false W.enter() eq(W.up(), true, "fuera, sí")
	local W2 = news({ installPending = {} }) W2.enter() eq(W2.up(), false, "instalador a medias")
	W2.HUI.db.installPending = nil W2.enter() eq(W2.up(), false, "ni en esa sesión") eq(W2.HUI.db.news.seen, nil, "queda para la próxima")
end)
test("novedades: los botones llevan a cada cosa y la lista completa va y vuelve", function()
	strict(function()
		local W, NW = news()
		local went, tab = nil, "?"
		W.HUI.ToggleConfig = function(_, s) went = s end
		W.ns.Workshop = { Open = function(_, t) tab = t end }
		NW:Open() NW:ShowAll(true) eq(NW.list.shown, false, "lista completa") NW:ShowAll(false) eq(NW.list.shown, true, "volver")
		local game
		W.HUI.modules.Arcade = { Open = function(_, g) game = g return true end }
		NW.ITEMS[1].run() eq(game, "grifo", "el juego")
		W.HUI.modules.Arcade = nil
		NW.ITEMS[1].run() eq(went, "MODULES", "con los minijuegos apagados, a encenderlos")
		NW.ITEMS[2].run() eq(NW.frame.shown ~= nil and tab, nil, "el taller, por su pestaña de siempre")
	end)
end)

test("página de teclas: los atajos de Enso caben en el ancho y no se pisan", function()
	local W, KP = keysPage({ look = "ZEN" })
	local U, seen = W.CF.ui, {}
	for _, e in ipairs(KP.own) do
		if e.key then
			assert(e.x + 134 <= U.COL_RX + U.COL_RW, "se sale: " .. e.key.cmd)
			local at = e.x .. ":" .. e.dy
			eq(seen[at], nil, "dos en el mismo sitio " .. at)
			seen[at] = e.key.cmd
			assert(-e.dy + 26 <= 42 + KP.ownRows * 32, "por debajo del recuadro: " .. e.key.cmd)
		end
	end
end)
