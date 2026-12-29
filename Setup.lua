-- Lógica del instalador, sin ventana: escala y base de plantilla según la
-- pantalla, rol según la especialización y copia del diseño anterior.
-- (Las etiquetas son claves en español: se traducen al pintar.)
local _, ns = ...
local HUI = ns.HUI
local L = ns.L

-- Alto físico → escala del juego. En 4K se usa el doble de píxeles por unidad.
function HUI.RecommendedScale(physH)
	local s = (physH >= 2000 and 1536 or 768) / physH
	return math.min(HUI.GAME_SCALE_MAX, math.max(HUI.GAME_SCALE_MIN, s))
end

-- Alto de UIParent (ya escalado) → plantilla de la que se parte
function HUI.TemplateBase(uiParentH)
	return uiParentH < 1260 and "1080" or "1440"
end

HUI.RESOLUTIONS = {
	{ id = "1080", w = 1920, h = 1080, name = "1920 × 1080", tag = "La más usada" },
	{ id = "1440", w = 2560, h = 1440, name = "2560 × 1440", tag = "QHD" },
	{ id = "4k", w = 3840, h = 2160, name = "3840 × 2160", tag = "4K" },
	{ id = "uw", w = 3440, h = 1440, name = "3440 × 1440", tag = "Ultrapanorámica 21:9" },
	{ id = "suw", w = 5120, h = 1440, name = "5120 × 1440", tag = "Superpanorámica 32:9" },
}

-- Tarjetas del paso Pantalla: las fijas y, si la tuya no está, una con su medida
function HUI.ResolutionCards(physW, physH)
	local list, found = {}, false
	for i, r in ipairs(HUI.RESOLUTIONS) do
		local hit = r.w == physW and r.h == physH
		found = found or hit
		list[i] = { id = r.id, w = r.w, h = r.h, name = r.name, tag = r.tag, detected = hit or nil }
	end
	if not found then
		list[#list + 1] = { id = "custom", w = physW, h = physH, name = physW .. " × " .. physH, detected = true }
	end
	return list
end

-- ZONA DE JUEGO (db.zone): en pantallas más anchas que 2:1, la parte central
-- donde se colocan los paneles, como fracción del ancho. Devuelve la que mide
-- lo mismo que una pantalla 16:9 y la más estrecha que se puede elegir; nil en
-- las demás pantallas.
function HUI.ZoneFor(w, h)
	if not (w and h) or h <= 0 or w / h <= 2 then return end
	local centre = (16 / 9) * h / w
	return centre, math.min(0.6, centre)
end

-- Izquierda y ancho de la zona, en unidades de UIParent (sin zona, todo)
function HUI:ZoneRect()
	local w, h = UIParent:GetWidth(), UIParent:GetHeight()
	local z = self.db and self.db.zone
	local _, least = HUI.ZoneFor(w, h)
	if type(z) ~= "number" or not least or z >= 1 then return 0, w end
	z = math.max(z, least)
	return w * (1 - z) / 2, w * z
end

---------------------------------------------------------------------------
-- Rol
---------------------------------------------------------------------------
HUI.LAYOUT_FOR_ROLE = { DPS = "A", HEAL = "B" }

-- Árboles sanadores de Forever: nombre en español e inglés y el id de la
-- especialidad equivalente, para pedir al juego el nombre en otros idiomas
local HEALING_TREES = {
	PALADIN = { { id = 65, "Sagrado", "Holy" } },
	PRIEST = { { id = 257, "Sagrado", "Holy" }, { id = 256, "Disciplina", "Discipline" } },
	DRUID = { { id = 105, "Restauración", "Restoration" } },
	SHAMAN = { { id = 264, "Restauración", "Restoration" } },
}
-- Árboles de tanque de Forever (druida feral fuera: también es de daño)
local TANK_TREES = {
	WARRIOR = { { id = 73, "Protección", "Protection" } },
	PALADIN = { { id = 66, "Protección", "Protection" } },
}
local TABLE_LANGS = { esES = true, esMX = true, enUS = true, enGB = true }

-- true / false si el árbol está o no en la lista; nil si no hay cómo saberlo
local function TreeIn(list, tree)
	local inTable = TABLE_LANGS[GetLocale()]
	local known = inTable
	for _, t in ipairs(list) do
		local name
		if GetSpecializationInfoByID then
			local ok, _, n = pcall(GetSpecializationInfoByID, t.id)
			if ok and type(n) == "string" and n ~= "" then name, known = n, true end
		end
		if tree == name then return true end
		if inTable and (tree == t[1] or tree == t[2]) then return true end
	end
	-- idioma sin nombres con que comparar: mejor no adivinar
	if known then return false end
end

local function ForeverRole(class, tree)
	if not HEALING_TREES[class] then return "DPS" end
	local heals = TreeIn(HEALING_TREES[class], tree)
	if heals ~= nil then return heals and "HEAL" or "DPS" end
end

-- info = { role = rol de la especialidad (Retail), class, tree (Forever) }
function HUI.RoleForSpec(info)
	if not info then return end
	if HUI.IS_FOREVER then
		if info.class and info.tree then return ForeverRole(info.class, info.tree) end
		return
	end
	if info.role == "HEALER" then return "HEAL" end
	if info.role == "TANK" or info.role == "DAMAGER" then return "DPS" end
end

-- Rol que dice el juego. Forever no lo da: sale del árbol con más puntos.
function HUI:CurrentSpecRole()
	-- (sin especialidad, o con la de relleno, no hay nombre)
	local tree = self:PlayerSpecName()
	if not tree then return end
	if self.IS_FOREVER then
		local class = select(2, UnitClass("player"))
		local role = HUI.RoleForSpec({ class = class, tree = tree })
		if role == "HEAL" then return "HEALER" end
		if TANK_TREES[class] and TreeIn(TANK_TREES[class], tree) then return "TANK" end
		if role then return "DAMAGER" end
		return
	end
	local GetSpec = (C_SpecializationInfo and C_SpecializationInfo.GetSpecialization) or GetSpecialization
	local GetInfo = (C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo) or GetSpecializationInfo
	local _, _, _, _, role = GetInfo(GetSpec())
	return role
end

function HUI:CurrentRole()
	local role = self:CurrentSpecRole()
	if role then return role == "HEALER" and "HEAL" or "DPS" end
end

-- Automático (db.roleAuto): el perfil de diseño del rol manda
function HUI:CheckRoleLayout()
	self.rolePending = nil
	if not (self.db and self.db.roleAuto) then return end
	local name = HUI.LAYOUT_FOR_ROLE[self:CurrentRole() or ""]
	if not name or name == self.layoutName then return end
	-- un perfil sin nada colocado mandaría los paneles a su sitio de serie
	local target = self.db.layouts and self.db.layouts[name]
	if not (target and target.positions and next(target.positions)) then return end
	if InCombatLockdown() then
		self.rolePending = true
		return
	end
	self:SetLayout(name, true)
end

-- Extras de tanque: la lista de amenaza (con o sin automático), solo si su
-- módulo está encendido. En Retail no hace nada: no hay panel (Threat.lua es
-- solo de Forever) y la amenaza ya va en el círculo de ZEN. Nunca oculta el
-- panel: a quien no tanquea se le deja como siempre.
function HUI:UpdateTankExtras()
	self.tankPending = nil
	if not self.IS_FOREVER then return end
	local th = self.modules and self.modules.Threat
	local cfg = self.db and self.db.threat
	if not (th and th.panel) or (cfg and cfg.enabled == false) then return end
	if InCombatLockdown() then
		self.tankPending = true
		return
	end
	th.tank = self:CurrentSpecRole() == "TANK" or nil
	th:Update()
end

local roleEvents = CreateFrame("Frame")
local EVENTS = { "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED",
	HUI.IS_FOREVER and "TRAIT_CONFIG_UPDATED" or "PLAYER_SPECIALIZATION_CHANGED" }
-- (Retail y Forever no tienen los mismos eventos)
for _, event in ipairs(EVENTS) do pcall(roleEvents.RegisterEvent, roleEvents, event) end
roleEvents:SetScript("OnEvent", function(_, event, unit)
	if event == "PLAYER_REGEN_ENABLED" then
		if HUI.rolePending then HUI:CheckRoleLayout() end
		if HUI.tankPending then HUI:UpdateTankExtras() end
		return
	end
	if event == "PLAYER_SPECIALIZATION_CHANGED" and unit and unit ~= "player" then return end
	HUI:CheckRoleLayout()
	HUI:UpdateTankExtras()
end)

---------------------------------------------------------------------------
-- Copia de lo que el instalador va a pisar (solo la última)
---------------------------------------------------------------------------
local function Copy(v)
	if type(v) ~= "table" then return v end
	local t = {}
	for k, x in pairs(v) do t[k] = Copy(x) end
	return t
end

-- targetLook: el estilo que se va a poner; si es otro y ya tiene perfil, sus
-- diseños también se van a pisar y entran en la copia
function HUI:InstallBackup(targetLook)
	local db = self.db
	local look = self.LookKey and self:LookKey(db.style.look)
	local p = targetLook and targetLook ~= look and db.lookProfiles and db.lookProfiles[targetLook]
	local target = p and p.layouts and { look = targetLook, layout = p.layout,
		layouts = { A = Copy(p.layouts.A), B = Copy(p.layouts.B) } }
	db.installBackup = {
		at = time(),
		layouts = { A = Copy(db.layouts.A), B = Copy(db.layouts.B) },
		gameScale = self:GetGameScale(),
		useUiScale = GetCVar("useUiScale"),
		override = db.style.gameScale ~= nil,
		uiScale = db.style.uiScale,
		look = look,
		target = target or nil,
		layout = self.layoutName,
		roleAuto = db.roleAuto,
		-- barras y zona de juego (el instalador también las cambia)
		bars = { plan = Copy(db.barPlan), zone = db.zone, cfg = Copy(db.actionbars and db.actionbars.bars) },
	}
end

-- false si no hay copia o en combate (no se puede cambiar la escala)
function HUI:InstallRestore()
	local db = self.db
	local b = db.installBackup
	if not b or InCombatLockdown() then return false end
	-- primero el estilo de la copia: cada uno guarda sus propios diseños
	if b.look and self:LookKey(db.style.look) ~= b.look then self:SetLook(b.look, true) end
	db.roleAuto = b.roleAuto
	-- el perfil del estilo que puso el instalador (ya guardado, con las plantillas)
	local t = b.target
	local p = t and db.lookProfiles and db.lookProfiles[t.look]
	if p and p.layouts then
		for name, layout in pairs(t.layouts) do p.layouts[name] = Copy(layout) end
		p.layout = t.layout
		p.positions = p.layouts[t.layout or "A"] and Copy(p.layouts[t.layout or "A"].positions)
	end
	for name, layout in pairs(b.layouts) do db.layouts[name] = Copy(layout) end
	db.style.uiScale = b.uiScale
	if b.bars then
		db.barPlan, db.zone = Copy(b.bars.plan), b.bars.zone
		if b.bars.cfg and db.actionbars then db.actionbars.bars = Copy(b.bars.cfg) end
	end
	-- db.positions y el perfil activo apuntan a las tablas repuestas
	if self.InitLayouts then self:InitLayouts() end
	if b.layout and self.SetLayout then self:SetLayout(b.layout, true) end
	if b.useUiScale ~= "1" and not b.override then
		-- no usaba escala propia: se apaga sin aplicar el número del CVar
		-- (se ve al recargar)
		db.style.gameScale = nil
		SetCVar("useUiScale", "0")
	else
		self:SetGameScale(b.gameScale)
	end
	return true
end

---------------------------------------------------------------------------
-- Ajustes del juego (paso Ajustes)
---------------------------------------------------------------------------
HUI.GAME_OPTS = {
	{ key = "cdm", retailOnly = true, title = "Gestor de reutilizaciones de Blizzard",
		desc = "Lo necesitan Cooldowns y Recursos. Si lo apagas, los recursos vuelven al marco del jugador." },
	{ key = "chat", title = "Preparar el chat",
		desc = "Pestañas General, Registro de combate y Botín, y nombres con colores de clase." },
	{ key = "anim", title = "Animaciones agua y tinta",
		desc = "Intensidad 3 de 5 y velocidad lenta. Se ajustan o se apagan en Estilo › Animaciones." },
	{ key = "combat", title = "Opciones de combate recomendadas",
		desc = "Placas de nombre con colores de clase y, con el texto de combate de Enso, sin el texto flotante de Blizzard." },
	-- (se decide en IN.onFinish, antes de recargar; aquí solo se cuenta)
	{ key = "plates", title = "Placas de nombre de Enso",
		desc = "Ya diseñadas para tu estilo. Si usas otro addon de placas, déjalas sin marcar." },
}

function HUI:VisibleGameOpts()
	local list = {}
	for _, o in ipairs(self.GAME_OPTS) do
		if not (o.retailOnly and self.IS_FOREVER) then list[#list + 1] = o end
	end
	return list
end

-- (pcall: no todas las CVars existen en los dos juegos)
local function SetVar(name, value)
	local set = (C_CVar and C_CVar.SetCVar) or SetCVar
	if set then pcall(set, name, value) end
end

local function ChatWindow(name)
	for i = 1, (NUM_CHAT_WINDOWS or 10) do
		local n, _, _, _, _, _, shown, _, docked = GetChatWindowInfo(i)
		if n == name and (shown or docked) then return _G["ChatFrame" .. i] end
	end
end

-- (funciones globales o métodos, según el cliente)
local function ChatGroup(cf, verb, group)
	local fn = _G["ChatFrame_" .. verb]
	if fn then return fn(cf, group) end
	if cf[verb] then cf[verb](cf, group) end
end
HUI.ChatWindow, HUI.ChatGroup = ChatWindow, ChatGroup -- (Before.lua)

-- Pestañas que crea Enso y mensajes que quita de General: se apuntan para
-- poder dejar el chat como estaba (Before.lua)
function HUI:NoteTab(name, groups)
	local char = self.char
	if not char then return end
	if name then
		char.madeTabs = char.madeTabs or {}
		char.madeTabs[name] = true
	end
	if not groups then return end
	local lost, have = char.lostGroups or {}, {}
	for _, g in ipairs(lost) do have[g] = true end
	for _, g in ipairs(groups) do if not have[g] then lost[#lost + 1] = g end end
	char.lostGroups = lost
end

local CLASS_COLOR_CHATS = { "SAY", "EMOTE", "YELL", "WHISPER", "PARTY", "PARTY_LEADER", "RAID",
	"RAID_LEADER", "RAID_WARNING", "INSTANCE_CHAT", "INSTANCE_CHAT_LEADER", "GUILD", "OFFICER" }
for i = 1, 10 do CLASS_COLOR_CHATS[#CLASS_COLOR_CHATS + 1] = "CHANNEL" .. i end

-- Para lo que va en pcall: que el error se vea igual (BugSack)
function HUI:ReportError(err)
	if geterrorhandler then geterrorhandler()(err) end
end

-- ¿Alguna barra que Enso usa está apagada en Blizzard? (leer no contamina).
-- Sin cómo saberlo, se da por que sí.
local function BarsOff(ab)
	if not GetActionBarToggles then return true end
	local on = { GetActionBarToggles() } -- barras 2 a 8
	for i = 1, 7 do
		local used
		if ab and ab.FreeCfg then
			local c = ab:FreeCfg("bar" .. (i + 1))
			used = c.shown ~= false and not c.hideEmpty -- (vacías no se ven igualmente)
		else used = i <= 4 end
		if used and not on[i] then return true end
	end
	return false
end

local ActionFor = {}

-- Tras el instalador: 12 iconos en el diseño «Enso» y, si alguna barra sigue
-- apagada en Blizzard, los pasos a mano (encenderlas aquí contaminaría sus
-- barras: el instalador lo hace justo antes de recargar)
function HUI:CheckBars(notes)
	local ab = self.modules and self.modules.ActionBars
	local saved, failed
	if ab and ab.SyncEditModeIcons then
		local ok, res = pcall(ab.SyncEditModeIcons, ab)
		saved, failed = ok and res == "SAVED", not ok
		if failed then self:ReportError(res) end
	end
	if failed or BarsOff(ab) then
		notes[#notes + 1] = L["Barras: actívalas en Opciones › Barras de acción y, en el Edit Mode, ponlas con 12 iconos."]
	end
	if saved then
		notes[#notes + 1] = L["Barras: el Modo Edición de Blizzard limitaba los iconos. Ya quedó en 12; haz /reload para poder poner hechizos en todos los botones."]
	end
	return saved
end

function ActionFor.cdm()
	SetVar("cooldownViewerEnabled", "1")
	return true
end

-- General ya existe; se acoplan el Registro de combate y Botín. Si ya hay una
-- pestaña de botín (también la "Loot" de CH-1) se reutiliza sin vaciarla.
function ActionFor.chat(self, notes)
	SetVar("chatClassColorOverride", "0")
	if SetChatColorNameByClass then
		-- se apuntan los que no lo tenían, para poder devolverlo (Before.lua)
		local off = {}
		for _, kind in ipairs(CLASS_COLOR_CHATS) do
			local info = ChatTypeInfo and ChatTypeInfo[kind]
			if info and not info.colorNameByClass then off[#off + 1] = kind end
			pcall(SetChatColorNameByClass, kind, true)
		end
		if self.char and not self.char.classColorOff then self.char.classColorOff = off end
	end
	if not (GetChatWindowInfo and FCF_OpenNewWindow and FCF_DockFrame) then return end
	if ChatFrame2 and not ChatWindow((GetChatWindowInfo(2))) then pcall(FCF_DockFrame, ChatFrame2, nil, false) end
	local cf = ChatWindow("Botín") or ChatWindow("Loot")
	if not cf then
		local name = L["Botín"]
		cf = FCF_OpenNewWindow(name, true) or ChatWindow(name)
		if not cf then
			notes[#notes + 1] = L["No se pudo crear la pestaña "] .. name .. L[" (¿límite de ventanas de chat?)."]
			return
		end
		ChatGroup(cf, "RemoveAllMessageGroups")
		HUI:NoteTab(name)
	end
	if not cf.isDocked then pcall(FCF_DockFrame, cf, nil, false) end
	local have = {}
	for _, g in ipairs(cf.messageTypeList or {}) do have[g] = true end
	HUI:NoteTab(nil, { "LOOT", "MONEY" })
	for _, g in ipairs({ "LOOT", "MONEY" }) do
		if not have[g] then ChatGroup(cf, "AddMessageGroup", g) end
		if cf ~= ChatFrame1 then ChatGroup(ChatFrame1, "RemoveMessageGroup", g) end
	end
	if FCF_SelectDockFrame then pcall(FCF_SelectDockFrame, ChatFrame1) end
	local chat = self.modules and self.modules.Chat
	if chat and chat.panel then pcall(chat.SkinAll, chat) end
	-- que CH-1 no ofrezca después crear sus pestañas (saldría otra de botín)
	if self.char then self.char.chatTabsDone = true end
	return true
end

-- Solo ZEN y POP las usan (db.style.anim es de cada estilo)
function ActionFor.anim(self, _, on)
	local a = self:AnimCfg()
	a.on = on and true or false
	if on then a.level, a.speed = self.ANIM_DEF.level, self.ANIM_DEF.speed end
	self:AnimChanged()
	return true
end

-- El texto de combate de Enso se alimenta del texto flotante del juego y ya
-- oculta el de Blizzard: apagar la CVar lo dejaría mudo, así que va a "1".
-- Con el de Enso apagado no se toca.
function ActionFor.combat(self)
	local ct = self.db.combattext
	if not (ct and ct.enabled == false) then SetVar("enableFloatingCombatText", "1") end
	SetVar("nameplateShowClassColor", "1")
	SetVar("nameplateShowFriendlyClassColor", "1")
	SetVar("nameplateUseClassColorForFriendlyPlayerUnitNames", "1")
	return true
end

function ActionFor.plates(self) return self.db.plates ~= nil and self.db.plates.enabled == true end

-- opts[clave] = true aplica; false o ausente no toca (anim = false apaga)
function HUI:ApplyGameOpts(opts)
	local result = { applied = {}, notes = {} }
	if InCombatLockdown() then
		result.notes[1] = L["No disponible en combate."]
		return result
	end
	for _, o in ipairs(self:VisibleGameOpts()) do
		local v = opts[o.key]
		if v or (o.key == "anim" and v == false) then
			-- uno que falle no se lleva por delante a los demás
			local ok, done = pcall(ActionFor[o.key], self, result.notes, v)
			if not ok then
				self:ReportError(done)
				result.notes[#result.notes + 1] = L["No se pudo aplicar el ajuste: %s."]:format(L[o.title])
			elseif done then
				result.applied[#result.applied + 1] = o.key
			end
		end
	end
	return result
end
