-- HardwareUI · CLICK CAST
-- Asignar hechizos, macros o acciones (objetivo, foco, menú) a un botón del
-- ratón o a una tecla, dentro de HUB-1 (página CLICK CAST). Mismo código en
-- Retail y Forever.
--
-- Dos alcances por asignación:
--   UNIT   (MARCOS): al pasar el ratón por un marco de unidad (jugador,
--          objetivo, grupo, banda...) el hechizo va a ESA unidad. Los botones
--          del ratón 1-5 se ponen como atributos del botón seguro; la rueda y
--          las teclas se activan solo mientras el ratón está encima (enlaces
--          de prioridad dentro de un manejador seguro: valen en combate).
--   GLOBAL (SIEMPRE): un atajo normal (SetOverrideBindingSpell/Macro) que no
--          toca tus atajos guardados de Blizzard.
--
-- Los marcos se registran con la tabla estándar ClickCastFrames (la misma que
-- usa Clique). Si Clique está cargado, HardwareUI no aplica nada (no se pisan).
-- Todo se aplica fuera de combate; en combate queda pendiente.
local ADDON, ns = ...
local HUI = ns.HUI
local L = ns.L

local CC = HUI:NewModule("ClickCast")
HUI.ClickCast = CC

local registered = {}    -- [frame] = true
local state = {}         -- [frame] = { orig = {}, touched = {}, wrapped = bool }
local pending = false

---------------------------------------------------------------------------
-- Otro addon de click cast (Clique) manda
---------------------------------------------------------------------------
local function AddonLoaded(name)
	if C_AddOns and C_AddOns.IsAddOnLoaded then return C_AddOns.IsAddOnLoaded(name) end
	return IsAddOnLoaded and IsAddOnLoaded(name)
end
CC.foreign = (AddonLoaded("Clique") or (ClickCastFrames and getmetatable(ClickCastFrames) ~= nil)) and true or false

local header = CreateFrame("Frame", "HardwareUI_ClickCastHeader", UIParent, "SecureHandlerBaseTemplate")
local globalOwner = CreateFrame("Frame", "HardwareUI_ClickCastGlobal", UIParent)

---------------------------------------------------------------------------
-- Datos guardados (por personaje: los hechizos son de la clase)
---------------------------------------------------------------------------
function CC:Binds()
	local c = HUI.char
	if not c then return {} end
	c.clickcast = c.clickcast or {}
	c.clickcast.binds = c.clickcast.binds or {}
	return c.clickcast.binds
end

function CC:Active()
	if self.foreign then return false end
	local cfg = HUI.db and HUI.db.clickcast
	return not (cfg and cfg.enabled == false)
end

---------------------------------------------------------------------------
-- Teclas
---------------------------------------------------------------------------
local MOUSE_KEY = { LeftButton = "BUTTON1", RightButton = "BUTTON2", MiddleButton = "BUTTON3",
	Button4 = "BUTTON4", Button5 = "BUTTON5" }
CC.MOUSE_KEY = MOUSE_KEY

local KEY_TEXT = {
	BUTTON1 = L["CLIC IZQUIERDO"], BUTTON2 = L["CLIC DERECHO"], BUTTON3 = L["CLIC CENTRAL"],
	BUTTON4 = L["BOTÓN 4"], BUTTON5 = L["BOTÓN 5"],
	MOUSEWHEELUP = L["RUEDA ARRIBA"], MOUSEWHEELDOWN = L["RUEDA ABAJO"],
}
local MOD_TEXT = { ALT = "ALT", CTRL = "CTRL", SHIFT = L["MAYÚS"] }

-- Modificadores pulsados en orden canónico de WoW: ALT-CTRL-SHIFT-
function CC:Mods()
	return (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "")
		.. (IsShiftKeyDown() and "SHIFT-" or "")
end

-- "ALT-SHIFT-BUTTON2" → "alt-shift-", "BUTTON2"
local function Split(key)
	local mods, rest = "", key
	while true do
		local m, r = rest:match("^(%u+)%-(.+)$")
		if m and MOD_TEXT[m] then mods = mods .. m .. "-" rest = r else break end
	end
	return mods, rest
end
CC.Split = Split

function CC:KeyText(key)
	if not key then return "—" end
	local mods, base = Split(key)
	local parts = {}
	for m in mods:gmatch("(%u+)%-") do parts[#parts + 1] = MOD_TEXT[m] end
	parts[#parts + 1] = KEY_TEXT[base] or (GetBindingText and GetBindingText(base)) or base
	return table.concat(parts, " + ")
end

function CC:IsMouseButton(key)
	local _, base = Split(key or "")
	return base:match("^BUTTON(%d)$") and tonumber(base:match("%d")) or nil
end

---------------------------------------------------------------------------
-- Hechizos, macros y acciones
---------------------------------------------------------------------------
local function SpellName(id)
	if not id then return nil end
	if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(id) end
	return GetSpellInfo and (GetSpellInfo(id))
end
local function SpellIcon(id)
	if C_Spell and C_Spell.GetSpellTexture then return C_Spell.GetSpellTexture(id) end
	return GetSpellTexture and GetSpellTexture(id)
end
CC.SpellName = SpellName

-- Libro de hechizos (activos, sin pasivos ni los de otra especialización).
-- Retail: C_SpellBook (con los desplegables, p. ej. portales). Forever /
-- clásico: API antigua, una entrada por hechizo (el nombre lanza el rango
-- más alto).
function CC:Spells()
	local out, seen = {}, {}
	local function add(id, name, icon, sub)
		name = name or SpellName(id)
		if not (id and name) then return end
		-- Forever: el libro lista cada rango; el nombre lanza el más alto y
		-- el último que aparece es ese (para el icono y el tooltip)
		if seen[name] then seen[name].id = id return end
		local e = { kind = "spell", id = id, name = name, icon = icon or SpellIcon(id), sub = sub }
		seen[name] = e
		out[#out + 1] = e
	end
	local BANK = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
	if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines and C_SpellBook.GetSpellBookItemInfo and BANK then
		local T = Enum.SpellBookItemType or {}
		for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
			local info = C_SpellBook.GetSpellBookSkillLineInfo(line)
			local offSpec = info and info.offSpecID and info.offSpecID ~= 0
			if info and not info.shouldHide and not offSpec then
				for i = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
					local it = C_SpellBook.GetSpellBookItemInfo(i, BANK)
					if it and not it.isPassive and not it.isOffSpec then
						if it.itemType == T.Flyout and GetFlyoutInfo then
							local _, _, slots, known = GetFlyoutInfo(it.actionID)
							if known then
								for s = 1, slots or 0 do
									local sid, _, sknown, sname = GetFlyoutSlotInfo(it.actionID, s)
									if sknown and sid then add(sid, sname, nil, info.name) end
								end
							end
						elseif it.itemType == T.Spell or (not T.Spell and it.spellID) then
							add(it.spellID, it.name, it.iconID, info.name)
						end
					end
				end
			end
		end
	elseif GetNumSpellTabs and GetSpellTabInfo then
		local book = BOOKTYPE_SPELL or "spell"
		for tab = 1, GetNumSpellTabs() do
			local tabName, _, offset, num = GetSpellTabInfo(tab)
			for slot = offset + 1, offset + num do
				local stype, id = GetSpellBookItemInfo(slot, book)
				local passive = IsPassiveSpell and IsPassiveSpell(slot, book)
				if id and stype ~= "FUTURESPELL" and stype ~= "FLYOUT" and not passive then
					local name = GetSpellBookItemName and GetSpellBookItemName(slot, book)
					local icon = GetSpellBookItemTexture and GetSpellBookItemTexture(slot, book)
					add(id, name, icon, tabName)
				end
			end
		end
	end
	return out
end

function CC:Macros()
	local out = {}
	if not (GetNumMacros and GetMacroInfo) then return out end
	local global, char = GetNumMacros()
	local MAXG = MAX_ACCOUNT_MACROS or 120
	for i = 1, global or 0 do
		local name, icon = GetMacroInfo(i)
		if name then out[#out + 1] = { kind = "macro", name = name, icon = icon, sub = L["GENERAL"] } end
	end
	for i = MAXG + 1, MAXG + (char or 0) do
		local name, icon = GetMacroInfo(i)
		if name then out[#out + 1] = { kind = "macro", name = name, icon = icon, sub = L["PERSONAJE"] } end
	end
	return out
end

CC.SPECIALS = {
	{ kind = "target", name = L["SELECCIONAR OBJETIVO"], icon = HUI:IconPath("circle_dot"), sub = L["ACCIÓN"] },
	{ kind = "focus",  name = L["PONER DE FOCO"],        icon = HUI:IconPath("magnet"),     sub = L["ACCIÓN"] },
	{ kind = "menu",   name = L["MENÚ DE LA UNIDAD"],    icon = HUI:IconPath("menu"),       sub = L["ACCIÓN"] },
}
function CC:Specials() return self.SPECIALS end

-- Clics de WoW en los marcos: izquierdo = seleccionar · derecho = menú
-- (sustituye lo que tuvieran esos dos clics SIN modificador en MARCOS)
function CC:AddDefaults()
	self:Add(self.SPECIALS[1], "BUTTON1", "UNIT")
	self:Add(self.SPECIALS[3], "BUTTON2", "UNIT")
end

---------------------------------------------------------------------------
-- Añadir / quitar
---------------------------------------------------------------------------
-- entry: { kind, id, name, icon }. Devuelve true o false, motivo.
function CC:Add(entry, key, scope)
	if not (entry and key) then return false end
	scope = scope == "GLOBAL" and "GLOBAL" or "UNIT"
	local isSpecial = entry.kind == "target" or entry.kind == "focus" or entry.kind == "menu"
	if scope == "GLOBAL" then
		if isSpecial then return false, L["Las acciones de unidad solo van en MARCOS."] end
		local n = self:IsMouseButton(key)
		if n == 1 or n == 2 then return false, L["Clic izquierdo y derecho no se pueden usar en SIEMPRE (moverías la cámara)."] end
	end
	local binds = self:Binds()
	local replaced
	for i = #binds, 1, -1 do
		if binds[i].key == key and binds[i].scope == scope then
			replaced = binds[i].name
			table.remove(binds, i)
		end
	end
	binds[#binds + 1] = { kind = entry.kind, id = entry.id, name = entry.name, icon = entry.icon, key = key, scope = scope }
	self:ApplyAll()
	return true, replaced
end

function CC:Remove(index)
	local binds = self:Binds()
	if binds[index] then table.remove(binds, index) self:ApplyAll() end
end

-- Quitar todas las asignaciones de una entrada (HUB-1 > CLICK CAST > QUITAR)
function CC:RemoveFor(entry)
	local binds, n = self:Binds(), 0
	for i = #binds, 1, -1 do
		local b = binds[i]
		if b.kind == entry.kind and ((b.id and b.id == entry.id) or (not b.id and b.name == entry.name)) then
			table.remove(binds, i)
			n = n + 1
		end
	end
	if n > 0 then self:ApplyAll() end
	return n
end

function CC:Clear()
	wipe(self:Binds())
	self:ApplyAll()
end

-- Asignaciones de una entrada (para marcarla en la lista)
function CC:KeysFor(entry)
	local keys = {}
	for _, b in ipairs(self:Binds()) do
		if b.kind == entry.kind and ((b.id and b.id == entry.id) or (not b.id and b.name == entry.name)) then
			keys[#keys + 1] = b
		end
	end
	return keys
end

---------------------------------------------------------------------------
-- Aplicar a un marco
---------------------------------------------------------------------------
local function St(f)
	local st = state[f]
	if not st then st = { orig = {}, touched = {} } state[f] = st end
	return st
end

local function SetAttr(f, st, name, value)
	if not st.touched[name] then
		st.touched[name] = true
		st.orig[name] = f:GetAttribute(name)
	end
	f:SetAttribute(name, value)
end

-- Deja el marco como estaba (atributos originales, sin envolturas)
local function Reset(f)
	local st = state[f]
	if not st then return end
	for name in pairs(st.touched) do f:SetAttribute(name, st.orig[name]) end
	wipe(st.touched) wipe(st.orig)
	if st.wrapped then
		header:UnwrapScript(f, "OnHide")
		header:UnwrapScript(f, "OnLeave")
		header:UnwrapScript(f, "OnEnter")
		st.wrapped = nil
	end
	ClearOverrideBindings(f)
end

local ACTION_TYPE = { spell = "spell", macro = "macro", target = "target", focus = "focus", menu = "togglemenu" }

local function SetAction(f, st, prefix, suffix, b)
	local t = ACTION_TYPE[b.kind]
	if not t then return false end
	if b.kind == "spell" then
		local name = SpellName(b.id) or b.name
		if not name then return false end
		SetAttr(f, st, prefix .. "spell" .. suffix, name)
	elseif b.kind == "macro" then
		SetAttr(f, st, prefix .. "macro" .. suffix, b.name)
	end
	SetAttr(f, st, prefix .. "type" .. suffix, t)
	return true
end

local function CanTouch(f)
	return type(f) == "table" and f.SetAttribute and f.IsProtected and f:IsProtected()
		and not (f.IsForbidden and f:IsForbidden())
end

function CC:Apply(f)
	if not CanTouch(f) then return end
	if InCombatLockdown() then pending = true return end
	Reset(f)
	if not self:Active() then return end
	local st = St(f)
	local fname = f:GetName()
	local hover = {}
	for i, b in ipairs(self:Binds()) do
		if b.scope ~= "GLOBAL" then
			local mods, base = Split(b.key)
			local n = base:match("^BUTTON([1-5])$")
			if n then
				SetAction(f, st, mods:lower(), n, b)
			elseif fname then
				local vb = "huicc" .. i
				if SetAction(f, st, "*", "-" .. vb, b) then
					hover[#hover + 1] = string.format("self:SetBindingClick(true, %q, %q, %q)", b.key, fname, vb)
				end
			end
		end
	end
	if #hover > 0 then
		-- Botones seguros: con ActionButtonUseKeyDown (Retail) el clic de una
		-- tecla se ejecutaría solo al bajar; los marcos escuchan al soltar.
		SetAttr(f, st, "useOnKeyDown", false)
		header:WrapScript(f, "OnEnter", "self:ClearBindings()\n" .. table.concat(hover, "\n"))
		header:WrapScript(f, "OnLeave", "self:ClearBindings()")
		header:WrapScript(f, "OnHide", "self:ClearBindings()")
		st.wrapped = true
	end
end
function CC:ApplyGlobal()
	if InCombatLockdown() then pending = true return end
	ClearOverrideBindings(globalOwner)
	if not self:Active() then return end
	for _, b in ipairs(self:Binds()) do
		if b.scope == "GLOBAL" then
			if b.kind == "spell" then
				local name = SpellName(b.id) or b.name
				if name then SetOverrideBindingSpell(globalOwner, false, b.key, name) end
			elseif b.kind == "macro" then
				SetOverrideBindingMacro(globalOwner, false, b.key, b.name)
			end
		end
	end
end

function CC:ApplyAll()
	if InCombatLockdown() then
		if not pending then HUI:Print(L["Click cast: se aplicará al salir de combate."]) end
		pending = true
		return
	end
	pending = false
	for f in pairs(registered) do self:Apply(f) end
	self:ApplyGlobal()
	if self.onChange then self.onChange() end
end

function CC:Register(f)
	if registered[f] or not CanTouch(f) then return end
	registered[f] = true
	if InCombatLockdown() then pending = true return end
	if HUI.char then self:Apply(f) end
end

function CC:Unregister(f)
	if not registered[f] then return end
	registered[f] = nil
	if InCombatLockdown() then pending = true return end
	Reset(f)
end

function CC:Count()
	local n = 0
	for _ in pairs(registered) do n = n + 1 end
	return n
end

---------------------------------------------------------------------------
-- Eventos
---------------------------------------------------------------------------
function CC:Enable()
	if self.foreign then return end
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("PLAYER_REGEN_ENABLED")
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	ev:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_ENTERING_WORLD" or pending then CC:ApplyAll() end
	end)
	self:ApplyAll()
end

---------------------------------------------------------------------------
-- Registro de marcos
---------------------------------------------------------------------------
-- Tabla ClickCastFrames con aviso: cada marco que se añade se registra aquí.
-- La tabla visible siempre está vacía para que toda escritura pase por __newindex.
if not CC.foreign then
	local old = ClickCastFrames
	ClickCastFrames = setmetatable({}, {
		__newindex = function(_, f, v)
			if v then CC:Register(f) else CC:Unregister(f) end
		end,
		__index = function(_, f) return registered[f] end,
	})
	if type(old) == "table" then
		for f, v in pairs(old) do if v then CC:Register(f) end end
	end
end
