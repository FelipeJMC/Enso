-- Enso · La interfaz de antes.
--
--  · EN ESPERA: con Enso recién instalado (o dormido) no se crea ningún módulo
--    salvo el instalador. La interfaz de Blizzard sigue igual detrás.
--  · COPIA: antes de crear nada se guarda lo que Enso puede cambiar del juego.
--  · VUELTA ATRÁS: lo repone y deja a Enso dormido.
--
-- Un addon no puede crear archivos: la copia vive en EnsoDB / EnsoCharDB
-- (carpeta WTF), que siguen ahí aunque se borre la carpeta del addon.
local _, ns = ...
local HUI = ns.HUI
local L = ns.L

local Before = {}
ns.Before = Before

-- Dormido, o recién instalado y sin elegir nada todavía
function HUI:Waiting()
	local db = self.db
	if db.off then return true end
	return not ((db.style and db.style.look) or db.installDone)
end

-- Lo único que se puede abrir en espera
function HUI:OpenWaiting()
	if self.db.off then return Before.Open() end
	local IN = self.modules.Installer
	if IN and IN.Open then IN:Open() end
end

function HUI:WaitingNotice()
	self:Print(self.db.off and L["Enso está dormido: escribe /enso para despertarlo."]
		or L["Enso espera a que termines el instalador: escribe /enso."])
end

---------------------------------------------------------------------------
-- La copia
--
--   EnsoDB.before     = { at, partial, cvars, layouts = { [nombre] = copia },
--                         chars = { ["Nombre-Reino"] = "ready" | "done" } }
--   EnsoCharDB.before = { at, partial, layout = { preset = n } | { name = s },
--                         toggles, cvars, chat = { nombres } }
--
-- Se rehace en cada entrada mientras Enso siga en espera (aún no cambió nada);
-- desde que se acepta el instalador ya no se toca. partial = quien ya usaba
-- Enso cuando llegó esta versión: hay datos de antes que no se saben.
---------------------------------------------------------------------------
-- Todo lo que Enso cambia de los ajustes del juego (los de placas los guarda
-- PlateBase.lua en db.plates.before)
Before.CVARS = { "useUiScale", "uiScale", "cooldownViewerEnabled", "chatClassColorOverride", "enableFloatingCombatText",
	"nameplateShowClassColor", "nameplateShowFriendlyClassColor", "nameplateUseClassColorForFriendlyPlayerUnitNames",
	"showTutorials", "showNPETutorials", "showToastOnline", "showToastOffline" }

local function Copy(v)
	if type(v) ~= "table" then return v end
	local t = {}
	for k, x in pairs(v) do t[k] = Copy(x) end
	return t
end

function Before.Me()
	return (UnitName("player") or "?") .. "-" .. (GetRealmName and GetRealmName() or "?")
end

-- valor y si el juego lo guarda por personaje (nil: este cliente no lo tiene)
local function CVarInfo(name)
	local info = C_CVar and C_CVar.GetCVarInfo
	if not info then
		local ok, v = pcall(GetCVar, name)
		return ok and v or nil, false
	end
	local ok, v, _, _, perChar = pcall(info, name)
	if ok and v ~= nil then return v, perChar and true or false end
end
local function SetVar(name, value)
	local set = (C_CVar and C_CVar.SetCVar) or SetCVar
	pcall(set, name, value)
end

-- Los ajustes de la cuenta (perChar = false) o los del personaje
local function ReadCVars(perChar)
	local t = {}
	for _, name in ipairs(Before.CVARS) do
		local v, mine = CVarInfo(name)
		if v ~= nil and mine == perChar then t[name] = v end
	end
	return t
end

-- Copia parcial: lo que no se sabe vuelve a como viene de fábrica
local function WriteCVars(saved, perChar, partial)
	for _, name in ipairs(Before.CVARS) do
		local now, mine = CVarInfo(name)
		if now ~= nil and mine == perChar then
			local v = saved and saved[name]
			if v == nil and partial then
				local friend = HUI.db.friendBlizz
				v = friend and friend[name] or C_CVar and C_CVar.GetCVarDefault and C_CVar.GetCVarDefault(name)
			end
			if v ~= nil and v ~= now then SetVar(name, v) end
		end
	end
end

-- Diseños del Modo Edición: datos del juego y cuántos predefinidos cuentan antes
local function Layouts()
	local get = C_EditMode and C_EditMode.GetLayouts
	local m = EditModePresetLayoutManager
	if not (get and m and m.GetCopyOfPresetLayouts) then return end
	local ok, info = pcall(get)
	local okP, presets = pcall(m.GetCopyOfPresetLayouts, m)
	if ok and okP and type(info) == "table" and type(info.layouts) == "table" and (info.activeLayout or 0) > 0 then
		return info, presets
	end
end

local function FindLayout(info, name)
	for i, l in ipairs(info.layouts) do if l.layoutName == name then return i, l end end
end

-- false si el juego aún no tiene los diseños
local function TakeLayout(c)
	if not (C_EditMode and C_EditMode.GetLayouts) then c.noLayout = true return true end
	local info, presets = Layouts()
	if not info then return false end
	local l = info.layouts[info.activeLayout - #presets]
	if not l then
		c.layout = { preset = info.activeLayout }
	elseif not HUI.IsHUILayout(l.layoutName) then
		c.layout = { name = l.layoutName }
	else
		-- ya estaba el de Enso: vale el que se recordó al ponerlo, si lo hay
		c.layout = Copy(HUI.char.emPrev)
		if not c.layout then c.partial, c.noLayout = true, true end
	end
	if c.layout and c.layout.name then
		local _, src = FindLayout(info, c.layout.name)
		if src then HUI.db.before.layouts[src.layoutName] = Copy(src) end
	end
	return true
end

local function ChatNames()
	local t = {}
	for i = 1, (NUM_CHAT_WINDOWS or 10) do
		local name, _, _, _, _, _, shown, _, docked = GetChatWindowInfo(i)
		if name and name ~= "" and (shown or docked) then t[#t + 1] = name end
	end
	return t
end

-- ¿Está todo leído? (el instalador no deja terminar antes)
function Before.Ready()
	local c = HUI.char and HUI.char.before
	return c ~= nil and (c.layout ~= nil or c.noLayout == true)
end

local watch = CreateFrame("Frame")

-- Antes de crear ningún módulo (Core.lua, PLAYER_LOGIN)
function Before.Take()
	local db, char = HUI.db, HUI.char
	if db.off then return end
	local waiting = HUI:Waiting()
	local acc = db.before
	if not acc then
		acc = { layouts = {}, chars = {}, partial = not waiting or nil }
		db.before = acc
	end
	if waiting or not acc.at then
		acc.at, acc.cvars = time(), acc.partial and {} or ReadCVars(false)
	end
	local c = char.before
	if c and not waiting then return end
	-- (un personaje con datos de Enso ya lo usaba)
	local used = c and c.used or not c and next(char) ~= nil or nil
	c = { at = time(), used = used, partial = used, cvars = used and {} or ReadCVars(true) }
	char.before, Before.fresh = c, c
	-- las barras y el diseño activo se saben siempre
	if GetActionBarToggles then c.toggles = { GetActionBarToggles() } end
	if not used and GetChatWindowInfo then c.chat = ChatNames() end
	acc.chars[Before.Me()] = "ready"
	if TakeLayout(c) then return end
	-- el Modo Edición aún no ha llegado
	HUI:SafeRegister(watch, "EDIT_MODE_LAYOUTS_UPDATED")
	C_Timer.After(10, function()
		if Before.Ready() then return end
		c.partial, c.noLayout = true, true
		if Before.OnReady then Before.OnReady() end
	end)
end

-- El diseño de antes, en el texto que importa el Modo Edición (nil: era uno
-- de los predefinidos o no se conoce)
function Before.LayoutText()
	local c = HUI.char and HUI.char.before
	local name = c and c.layout and c.layout.name
	local l = name and HUI.db.before and HUI.db.before.layouts[name]
	if not (l and C_EditMode and C_EditMode.ConvertLayoutInfoToString) then return end
	local ok, text = pcall(C_EditMode.ConvertLayoutInfoToString, l)
	return ok and type(text) == "string" and text or nil
end

---------------------------------------------------------------------------
-- Recargar. El juego solo deja hacerlo con un clic, y el que toca las barras de
-- Blizzard ya no sirve («acción bloqueada», 2026-12-29): entonces se pide otro.
---------------------------------------------------------------------------
StaticPopupDialogs.ENSO_RELOAD = {
	text = L["|cff3fd0e0Enso|r\n\nListo. Falta recargar la interfaz para verlo."],
	button1 = L["RECARGAR"],
	OnAccept = function() ReloadUI() end,
	OnShow = function(self) -- por delante de las ventanas de Enso
		self.ensoStrata = self:GetFrameStrata()
		self:SetFrameStrata("FULLSCREEN_DIALOG")
	end,
	OnHide = function(self) if self.ensoStrata then self:SetFrameStrata(self.ensoStrata) end end,
	timeout = 0, whileDead = true, preferredIndex = 3,
}
function HUI:Reload()
	if Before.touched then StaticPopup_Show("ENSO_RELOAD") else ReloadUI() end
end
-- y si lo bloquea por otra causa, también
local blocked = CreateFrame("Frame")
blocked:RegisterEvent("ADDON_ACTION_BLOCKED")
blocked:SetScript("OnEvent", function(_, _, addon, func)
	if addon == "Enso" and type(func) == "string" and func:find("Reload", 1, true) then StaticPopup_Show("ENSO_RELOAD") end
end)

---------------------------------------------------------------------------
-- Dejar todo como estaba
---------------------------------------------------------------------------
-- Solo si cambian: SetActionBarToggles puede contaminar las barras de Blizzard
-- hasta recargar, así que quien llama recarga (o pide hacerlo) justo después
function Before.SetToggles(want)
	if not (want and SetActionBarToggles and GetActionBarToggles) then return want == nil end
	local now, diff = { GetActionBarToggles() }, false
	for i = 1, math.max(#now, #want) do
		if (now[i] and true or false) ~= (want[i] and true or false) then diff = true end
	end
	if not diff then return true end
	Before.touched = true
	return (pcall(SetActionBarToggles, unpack(want, 1, #want)))
end

local function RestoreChat(c)
	local char = HUI.char
	local had = {}
	for _, n in ipairs(c.chat or {}) do had[n] = true end
	for name in pairs(char.madeTabs or {}) do
		local cf = not had[name] and HUI.ChatWindow(name)
		if cf and FCF_Close then pcall(FCF_Close, cf) end
	end
	for _, g in ipairs(char.lostGroups or {}) do pcall(HUI.ChatGroup, ChatFrame1, "AddMessageGroup", g) end
	for _, kind in ipairs(char.classColorOff or {}) do
		if SetChatColorNameByClass then pcall(SetChatColorNameByClass, kind, false) end
	end
	char.madeTabs, char.lostGroups, char.classColorOff = nil, nil, nil
end

-- Vuelve a crear el diseño borrado. Índice, o nil y el motivo
local function Recreate(info, presets, name)
	local src = HUI.db.before.layouts[name]
	if not src then return nil, L["Modo Edición: tu diseño «%s» ya no existe y no hay copia."]:format(name) end
	local max = Constants and Constants.EditModeConsts and Constants.EditModeConsts.EditModeMaxLayoutsPerType or 5
	local count, last = 0, 0
	for i, l in ipairs(info.layouts) do
		if l.layoutType == src.layoutType then count, last = count + 1, i end
	end
	local full = L["Modo Edición: no hay hueco para volver a crear «%s». Borra un diseño e importa el texto de /enso volver."]:format(name)
	if count >= max then return nil, full end
	if last == 0 then last = #info.layouts end
	local payload = { activeLayout = info.activeLayout, layouts = presets }
	local np = #presets
	table.insert(info.layouts, last + 1, Copy(src))
	if info.activeLayout > np + last then payload.activeLayout = info.activeLayout + 1 end
	for _, l in ipairs(info.layouts) do table.insert(payload.layouts, l) end
	if not pcall(C_EditMode.SaveLayouts, payload) then return nil, full end
	return last + 1 + np
end

local function RestoreLayout(c, notes)
	local info, presets = Layouts()
	if not info then
		if C_EditMode and C_EditMode.GetLayouts then
			notes[#notes + 1] = L["Modo Edición: no se pudo leer. Elige tu diseño a mano en Esc › Modo Edición."]
		end
		return
	end
	local np = #presets
	local cur = info.layouts[info.activeLayout - np]
	local ours = cur and HUI.IsHUILayout(cur.layoutName)
	-- al despertar, Enso vuelve al suyo (Core.lua lo repone al entrar)
	if ours then HUI.char.editModeLayout = cur.layoutName end
	if not c.layout then
		if ours then notes[#notes + 1] = L["No se sabe qué diseño del Modo Edición usabas: elígelo en Esc › Modo Edición."] end
		return
	end
	local target, why = c.layout.preset, nil
	if c.layout.name then
		local i = FindLayout(info, c.layout.name)
		if i then target = i + np else target, why = Recreate(info, presets, c.layout.name) end
	end
	if target and target ~= info.activeLayout then
		if not pcall(C_EditMode.SetActiveLayout, target) then why = L["Modo Edición: no se pudo leer. Elige tu diseño a mano en Esc › Modo Edición."] end
	end
	if why then notes[#notes + 1] = why end
end

-- Lo del personaje que está dentro. false si no hay copia suya
function Before.RestoreChar()
	local char, notes = HUI.char, {}
	local c = char.before
	if not c or InCombatLockdown() then return false, notes end
	char.offState = { cvars = ReadCVars(true), toggles = GetActionBarToggles and { GetActionBarToggles() } or nil }
	WriteCVars(c.cvars, true, c.partial)
	if not Before.SetToggles(c.toggles) then
		notes[#notes + 1] = L["Barras: el juego no dejó cambiarlas. Enciéndelas en Opciones › Barras de acción."]
	end
	RestoreChat(c)
	RestoreLayout(c, notes)
	HUI.db.before.chars[Before.Me()] = "done"
	return true, notes
end

function Before.Restore()
	if InCombatLockdown() then
		HUI:Print(L["No disponible en combate."])
		return false, {}
	end
	local db = HUI.db
	local acc = db.before
	if not acc then return false, {} end
	if ns.PlateBase and db.plates and db.plates.before then ns.PlateBase.RestoreCVars() end
	-- la escala propia primero: con ella puesta, Style.lua pelea por el ajuste
	db.offState = { cvars = ReadCVars(false), gameScale = db.style.gameScale }
	db.style.gameScale = nil
	WriteCVars(acc.cvars, false, acc.partial)
	db.friendBlizz = nil
	local _, notes = Before.RestoreChar()
	db.off, db.offNotes = true, notes
	HUI:Reload()
	return true, notes
end

-- Enso vuelve como lo dejaste; la copia se queda para poder volver otra vez
function Before.Wake()
	if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
	local db, char = HUI.db, HUI.char
	local acc, mine = db.offState, char.offState
	if acc then
		WriteCVars(acc.cvars, false)
		db.style.gameScale = acc.gameScale
	end
	if mine then
		WriteCVars(mine.cvars, true)
		Before.SetToggles(mine.toggles)
	end
	db.off, db.offState, db.offNotes, char.offState = nil, nil, nil, nil
	for who, st in pairs(db.before and db.before.chars or {}) do
		if st == "done" then db.before.chars[who] = "ready" end
	end
	HUI:Reload()
end

-- Al entrar: dormido, este personaje repone lo suyo si aún falta; despierto,
-- recupera lo que se guardó al dormir
local function OutOfCombat(fn)
	if InCombatLockdown() then return C_Timer.After(3, function() OutOfCombat(fn) end) end
	fn()
end
function Before.Enter()
	local db, char = HUI.db, HUI.char
	if not (db and char) then return end
	if not db.off then
		if char.offState then
			WriteCVars(char.offState.cvars, true)
			char.offState = nil
		end
		return
	end
	-- lo que quedó por decir antes de recargar
	for _, n in ipairs(db.offNotes or {}) do HUI:Print(n) end
	db.offNotes = nil
	if not (char.before and db.before and db.before.chars[Before.Me()] == "ready") then return end
	C_Timer.After(3, function()
		OutOfCombat(function()
			local ok, notes = Before.RestoreChar()
			if not ok then return end
			for _, n in ipairs(notes) do HUI:Print(n) end
			StaticPopup_Show("ENSO_BEFORE_DONE")
		end)
	end)
end

StaticPopupDialogs.ENSO_BEFORE_DONE = {
	text = L["|cff3fd0e0Enso|r\n\nEnso está dormido y ya repuso la interfaz que tenía este personaje. Recarga para verla."],
	button1 = L["RECARGAR"], button2 = L["LUEGO"],
	OnAccept = function() ReloadUI() end,
	timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

watch:RegisterEvent("PLAYER_ENTERING_WORLD")
watch:SetScript("OnEvent", function(self, event)
	if event == "EDIT_MODE_LAYOUTS_UPDATED" then
		local c = HUI.char and HUI.char.before
		if c and not Before.Ready() and TakeLayout(c) and Before.OnReady then Before.OnReady() end
		if Before.Ready() then self:UnregisterEvent(event) end
		return
	end
	self:UnregisterEvent(event)
	-- (al entrar en el mundo barras y chat ya están seguro; Enso aún no los tocó)
	local c = Before.fresh
	if c then
		if GetActionBarToggles then c.toggles = { GetActionBarToggles() } end
		if c.chat then c.chat = ChatNames() end
	end
	Before.Enter()
end)

-- (la ventana, en Modules/BeforeUI.lua)
function Before.Open() if HUI.OpenBefore then HUI:OpenBefore() end end
HUI:RegisterCommand("volver", L["dejar la interfaz como estaba antes de Enso"], function() Before.Open() end)
