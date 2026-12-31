local T = ...
local stub, test, eq = T.stub, T.test, T.eq

---------------------------------------------------------------------------
-- Teclas: Modules/KeysCore.lua con un juego de atajos de mentira
---------------------------------------------------------------------------
local function loadIn(env, ns, path)
	local chunk = assert(loadfile(stub.root .. path))
	setfenv(chunk, env)
	chunk("Enso", ns)
end
-- keys = { { tecla, orden }, ... } en orden de asignación
local function new(keys, o)
	o = o or {}
	local list, W = {}, { saves = {}, set = 1, combat = false, mods = {} }
	for _, k in ipairs(keys or {}) do list[#list + 1] = { k[1], k[2] } end
	local env = setmetatable({
		InCombatLockdown = function() return W.combat end,
		IsAltKeyDown = function() return W.mods.alt end,
		IsControlKeyDown = function() return W.mods.ctrl end,
		IsShiftKeyDown = function() return W.mods.shift end,
		GetBindingKey = function(cmd)
			local r = {}
			for _, e in ipairs(list) do if e[2] == cmd then r[#r + 1] = e[1] end end
			return unpack(r)
		end,
		GetBindingAction = function(key)
			for _, e in ipairs(list) do if e[1] == key then return e[2] end end
			return ""
		end,
		SetBinding = function(key, cmd)
			if key == "MALA" then return nil end
			for i, e in ipairs(list) do if e[1] == key then table.remove(list, i) break end end
			if cmd then list[#list + 1] = { key, cmd } end
			return true
		end,
		GetCurrentBindingSet = function() return W.set end,
		SaveBindings = function(n) W.saves[#W.saves + 1] = n W.set = n end,
		LoadBindings = function(n) W.loaded = n end,
	}, { __index = _G })
	local ns = stub.new()
	loadIn(env, ns, "Modules/KeysCore.lua")
	function W.keys(cmd) return table.concat({ env.GetBindingKey(cmd) }, " ") end
	return ns.KeysCore, W
end

test("teclas: la orden de cada botón y su barra", function()
	local KC = new()
	eq(KC.Command(1, 5), "ACTIONBUTTON5", "barra 1") eq(KC.Command(3, 12), "MULTIACTIONBAR2BUTTON12", "barra 3")
	local n, i = KC.BarOf("MULTIACTIONBAR7BUTTON2") eq(n, 8, "barra 8") eq(i, 2, "botón 2")
	eq(KC.BarOf("ENSO_CONFIG"), nil, "no es de una barra") eq(KC.BarOf("BONUSACTIONBUTTON1"), nil, "la mascota tampoco")
end)
test("teclas: combinación con modificadores y ratón", function()
	local KC, W = new()
	W.mods = { shift = true, ctrl = true, alt = true }
	eq(KC.Combo("Q"), "ALT-CTRL-SHIFT-Q", "en el orden del juego")
	eq(KC.Combo("LSHIFT"), nil, "un modificador solo no es una tecla")
	eq(KC.Mouse("Button4"), "BUTTON4", "ratón 4") eq(KC.Mouse("MiddleButton"), "BUTTON3", "rueda")
	eq(KC.Mouse("LeftButton"), nil, "clic normal") eq(KC.Mouse("RightButton"), nil, "clic derecho")
end)
test("teclas: texto corto como en las barras", function()
	local KC = new()
	for k, v in pairs({ Q = "Q", ["SHIFT-Q"] = "SQ", ["ALT-CTRL-SHIFT-1"] = "ACS1", BUTTON4 = "M4", ["SHIFT-MOUSEWHEELUP"] = "SWU",
		NUMPAD5 = "N5", ["CTRL--"] = "C-", ["-"] = "-", F12 = "F12" }) do eq(KC.Short(k), v, k) end
end)
test("teclas: asignar una libre, conservando la segunda", function()
	local KC, W = new({ { "1", "ACTIONBUTTON1" }, { "BUTTON4", "ACTIONBUTTON1" } })
	local S = KC.New() S:Pick("ACTIONBUTTON1")
	eq(S.wait, true, "espera la tecla")
	eq(S:Press("Q"), "OK", "asignada")
	eq(W.keys("ACTIONBUTTON1"), "Q BUTTON4", "la nueva primero, la segunda sigue")
	eq(#W.saves, 1, "guardada") eq(S.wait, nil, "y deja de escuchar") eq(S.sel, "ACTIONBUTTON1", "sigue elegida")
	eq(S:Undo(), "OK", "deshacer") eq(W.keys("ACTIONBUTTON1"), "1 BUTTON4", "como estaba, en su orden")
	eq(KC.ActionOf("Q"), nil, "Q vuelve a estar libre") eq(S:Undo(), "SAME", "nada más que deshacer")
end)
test("teclas: poner la segunda como principal no la pierde", function()
	local KC, W = new({ { "1", "ACTIONBUTTON1" }, { "Q", "ACTIONBUTTON1" } })
	local S = KC.New() S:Pick("ACTIONBUTTON1") eq(S:Press("Q"), "OK", "cambia")
	eq(W.keys("ACTIONBUTTON1"), "Q", "una sola vez")
end)
test("teclas: si la usa otra, pregunta; nunca la quita sola", function()
	local KC, W = new({ { "Q", "TOGGLEBAG" }, { "SHIFT-B", "TOGGLEBAG" }, { "1", "ACTIONBUTTON1" } })
	local S = KC.New() S:Pick("ACTIONBUTTON1")
	eq(S:Press("Q"), "CLASH", "en disputa") eq(S.clash.action, "TOGGLEBAG", "de quién es") eq(#W.saves, 0, "sin tocar nada")
	eq(S.wait, true, "se puede probar otra")
	S:Stop() eq(W.keys("TOGGLEBAG"), "Q SHIFT-B", "dejarla")
	S:Pick("ACTIONBUTTON1") S:Press("Q") eq(S:Use(), "OK", "usarla aquí")
	eq(W.keys("ACTIONBUTTON1"), "Q", "aquí") eq(W.keys("TOGGLEBAG"), "SHIFT-B", "la otra conserva su segunda")
	S:Undo() eq(W.keys("TOGGLEBAG"), "Q SHIFT-B", "deshacer se la devuelve en su sitio") eq(W.keys("ACTIONBUTTON1"), "1", "y la de aquí")
end)
test("teclas: borrar, tecla que el juego no admite y combate", function()
	local KC, W = new({ { "1", "ACTIONBUTTON1" }, { "2", "ACTIONBUTTON1" } })
	local S = KC.New() S:Pick("ACTIONBUTTON1")
	eq(S:Press("MALA"), "FAIL", "no admitida") eq(W.keys("ACTIONBUTTON1"), "1 2", "las de antes siguen") eq(S:CanUndo(), false, "nada que deshacer")
	eq(S:Clear("ACTIONBUTTON1"), "OK", "borrar") eq(W.keys("ACTIONBUTTON1"), "", "sin teclas")
	eq(S:Clear("ACTIONBUTTON1"), "SAME", "ya no tenía")
	W.combat = true
	eq(S:Undo(), "COMBAT", "en combate no") eq(S:Press("Q"), "COMBAT", "ni asignar") eq(S:Clear("X"), "COMBAT", "ni borrar")
	S:Pick("ACTIONBUTTON1") eq(S.wait, false, "ni escucha")
	W.combat = false S:Undo() eq(W.keys("ACTIONBUTTON1"), "1 2", "al salir, sí")
end)
test("teclas: solo se sugieren las que no usa nadie", function()
	local KC = new({ { "Q", "STRAFELEFT" }, { "E", "STRAFERIGHT" }, { "R", "REPLY" }, { "T", "ATTACKTARGET" } })
	eq(table.concat(KC.Free(4), " "), "F G V X", "las cuatro primeras libres")
end)
test("teclas: de la cuenta o solo de este personaje", function()
	local KC, W = new({ { "1", "ACTIONBUTTON1" } })
	local S = KC.New() S:Pick("ACTIONBUTTON1") S:Press("Q")
	eq(S:SetPerCharacter(true), "OK", "solo este") eq(W.set, 2, "su juego") eq(table.concat(W.saves, " "), "1 1 2", "guarda las de la cuenta y luego las suyas") eq(W.loaded, 2, "lee las suyas")
	eq(S:CanUndo(), false, "lo de antes era de la cuenta: no se mezcla")
	eq(S:SetPerCharacter(false), "OK", "todos") eq(W.loaded, 1, "lee las de la cuenta antes de guardar") eq(W.set, 1, "cuenta")
	W.combat = true eq(S:SetPerCharacter(true), "COMBAT", "en combate no")
end)
