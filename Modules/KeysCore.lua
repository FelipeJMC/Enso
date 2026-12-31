-- Enso · Teclas: lógica de la página (2026-12-31), sin nada de pantalla.
--
-- Una «orden» es el nombre de atajo del juego: el de un botón de barra
-- (ACTIONBUTTON5, MULTIACTIONBAR1BUTTON3...) o uno de Enso (ENSO_CONFIG...).
--   KC.New() → sesión: orden elegida, si espera una tecla, tecla en disputa
--   (S.clash = { key, action }) y lo que hay para deshacer.
-- Nunca le quita la tecla a otra orden sin preguntar (S:Use la acepta) y en
-- combate no cambia nada.

local _, ns = ...
local KC = {}
ns.KeysCore = KC

-- n de barra → { orden de sus botones, nombre de sus marcos }. El primer
-- espacio de acción de cada una está en BarCensus (BC.SLOTS)
KC.BARS = {
	{ "ACTIONBUTTON", "ActionButton" },
	{ "MULTIACTIONBAR1BUTTON", "MultiBarBottomLeftButton" },
	{ "MULTIACTIONBAR2BUTTON", "MultiBarBottomRightButton" },
	{ "MULTIACTIONBAR3BUTTON", "MultiBarRightButton" },
	{ "MULTIACTIONBAR4BUTTON", "MultiBarLeftButton" },
	{ "MULTIACTIONBAR5BUTTON", "MultiBar5Button" },
	{ "MULTIACTIONBAR6BUTTON", "MultiBar6Button" },
	{ "MULTIACTIONBAR7BUTTON", "MultiBar7Button" },
}
function KC.Command(bar, i) return KC.BARS[bar][1] .. i end
-- orden → barra, botón (nil si no es de una barra)
function KC.BarOf(cmd)
	local prefix, i = tostring(cmd):match("^(.-BUTTON)(%d+)$")
	for n, b in ipairs(KC.BARS) do
		if b[1] == prefix and tonumber(i) <= 12 then return n, tonumber(i) end
	end
end

---------------------------------------------------------------------------
-- Teclas
---------------------------------------------------------------------------
local MODIFIERS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true,
	LMETA = true, RMETA = true, UNKNOWN = true }

-- Tecla pulsada + modificadores → nombre del juego ("CTRL-SHIFT-Q"); nil si
-- solo es un modificador
function KC.Combo(key)
	if not key or MODIFIERS[key] then return end
	return (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "")
		.. (IsShiftKeyDown() and "SHIFT-" or "") .. (IsMetaKeyDown and IsMetaKeyDown() and "META-" or "") .. key
end
-- Botón del ratón → tecla. Izquierdo y derecho no: son para usar la página
function KC.Mouse(button)
	if button == "MiddleButton" then return "BUTTON3" end
	local n = tostring(button):match("^Button(%d+)$")
	return n and "BUTTON" .. n or nil
end

-- Tecla → texto corto para el botón, igual que en las barras ("SQ", "C1", "M4")
local SHORT = { BUTTON3 = "M3", MOUSEWHEELUP = "WU", MOUSEWHEELDOWN = "WD", SPACE = "Spc", PAGEUP = "PU", PAGEDOWN = "PD",
	INSERT = "Ins", DELETE = "Del", HOME = "Hm", END = "End", BACKSPACE = "BS", CAPSLOCK = "Caps", ENTER = "Ent",
	UP = "Up", DOWN = "Dn", LEFT = "Lt", RIGHT = "Rt", TAB = "Tab" }
local MODS = { SHIFT = "S", CTRL = "C", ALT = "A", META = "M" }
function KC.Short(key)
	local mods, base = "", key
	while true do
		local m, rest = base:match("^(%u+)%-(.+)$")
		if not (m and MODS[m]) then break end
		mods, base = mods .. MODS[m], rest
	end
	local n = base:match("^BUTTON(%d+)$")
	if n then return mods .. "M" .. n end
	return mods .. (SHORT[base] or base:gsub("^NUMPAD", "N"))
end

local function Keys(cmd) return { GetBindingKey(cmd) } end
KC.Keys = Keys
-- Quién usa una tecla (nil = nadie)
function KC.ActionOf(key)
	local a = GetBindingAction(key)
	return a and a ~= "" and a or nil
end

-- Teclas cómodas que no usa nadie
KC.HANDY = { "Q", "E", "R", "F", "T", "G", "V", "X", "Z", "SHIFT-Q", "SHIFT-E", "SHIFT-R", "SHIFT-F", "BUTTON4",
	"BUTTON5", "SHIFT-T", "SHIFT-G", "SHIFT-V", "SHIFT-X", "SHIFT-Z", "SHIFT-C", "F1", "F2", "F3", "F4", "F5",
	"SHIFT-1", "SHIFT-2", "SHIFT-3", "SHIFT-4", "CTRL-Q", "CTRL-E", "CTRL-R", "CTRL-F" }
function KC.Free(max)
	local out = {}
	for _, k in ipairs(KC.HANDY) do
		if #out >= max then break end
		if not KC.ActionOf(k) then out[#out + 1] = k end
	end
	return out
end

---------------------------------------------------------------------------
-- Cambiar
---------------------------------------------------------------------------
local function Save() SaveBindings(GetCurrentBindingSet()) end

-- Cómo estaban las teclas de esas órdenes, y la nueva, para deshacer. El orden
-- importa: la primera tecla de una orden es la que se ve en su botón.
local function Snapshot(key, ...)
	local snap, seen = {}, {}
	for i = 1, select("#", ...) do
		local cmd = select(i, ...)
		if cmd then
			for _, k in ipairs(Keys(cmd)) do
				if not seen[k] then
					seen[k] = true
					snap[#snap + 1] = { k, cmd }
				end
			end
		end
	end
	if key and not seen[key] then snap[#snap + 1] = { key, KC.ActionOf(key) } end
	return snap
end

-- La nueva pasa a ser la principal; la segunda tecla, si había, se conserva
local function Put(cmd, key)
	local old = Keys(cmd)
	for _, k in ipairs(old) do SetBinding(k) end
	local ok = SetBinding(key, cmd)
	if not ok then
		for _, k in ipairs(old) do SetBinding(k, cmd) end
		return false
	end
	for i = 2, #old do if old[i] ~= key then SetBinding(old[i], cmd) end end
	return true
end

local S = {}
S.__index = S
local UNDO_MAX = 30

function KC.New() return setmetatable({ undo = {} }, S) end

local function Push(self, snap)
	self.undo[#self.undo + 1] = snap
	if #self.undo > UNDO_MAX then table.remove(self.undo, 1) end
end

-- Elegir una orden y esperar su tecla
function S:Pick(cmd)
	self.clash = nil
	self.sel = cmd
	self.wait = not InCombatLockdown()
end
-- Dejar de esperar (ESC): la orden sigue elegida
function S:Stop() self.wait, self.clash = nil, nil end

-- Tecla para la elegida → "OK", "CLASH" (la usa otra: decide la persona),
-- "SAME", "FAIL" (el juego no la admite), "COMBAT"
function S:Press(key)
	if not (self.sel and key) then return end
	if InCombatLockdown() then self:Stop() return "COMBAT" end
	local owner = KC.ActionOf(key)
	if owner and owner ~= self.sel then
		self.clash = { key = key, action = owner }
		return "CLASH"
	end
	if Keys(self.sel)[1] == key then self:Stop() return "SAME" end
	return self:Force(key)
end
-- Usarla aquí aunque la tuviera otra
function S:Use()
	if not self.clash then return end
	if InCombatLockdown() then self:Stop() return "COMBAT" end
	return self:Force(self.clash.key)
end
function S:Force(key)
	local snap = Snapshot(key, self.sel, KC.ActionOf(key))
	local ok = Put(self.sel, key)
	if ok then
		Push(self, snap)
		Save()
	end
	self:Stop()
	return ok and "OK" or "FAIL"
end
function S:Clear(cmd)
	if InCombatLockdown() then self:Stop() return "COMBAT" end
	self:Stop()
	self.sel = cmd
	local snap = Snapshot(nil, cmd)
	if #snap == 0 then return "SAME" end
	for _, e in ipairs(snap) do SetBinding(e[1]) end
	Push(self, snap)
	Save()
	return "OK"
end
function S:CanUndo() return #self.undo > 0 end
function S:Undo()
	if InCombatLockdown() then self:Stop() return "COMBAT" end
	local snap = table.remove(self.undo)
	if not snap then return "SAME" end
	self:Stop()
	for _, e in ipairs(snap) do SetBinding(e[1]) end
	for _, e in ipairs(snap) do if e[2] then SetBinding(e[1], e[2]) end end
	Save()
	return "OK"
end

---------------------------------------------------------------------------
-- De toda la cuenta o solo de este personaje (los dos juegos de teclas de WoW)
---------------------------------------------------------------------------
local ACCOUNT, CHARACTER = 1, 2
function KC.PerCharacter() return GetCurrentBindingSet() == CHARACTER end
-- Solo este: empieza con las de ahora. Todos: vuelve a las de la cuenta y el
-- juego borra las propias de este personaje (la página pregunta antes)
function S:SetPerCharacter(on)
	if InCombatLockdown() then return "COMBAT" end
	if on == KC.PerCharacter() then return "SAME" end
	self:Stop()
	self.undo = {}
	if on then -- (en el mismo orden que Blizzard: así copia las de la cuenta)
		SaveBindings(ACCOUNT)
		LoadBindings(CHARACTER)
		SaveBindings(CHARACTER)
	else
		LoadBindings(ACCOUNT)
		SaveBindings(ACCOUNT)
	end
	return "OK"
end
