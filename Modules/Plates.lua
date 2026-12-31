-- Enso · Placas de nombre (2026-12-27): eventos y ciclo de vida.
--
--   PlateCore   diseño de serie de ZEN y POP, cambios del usuario, colores
--   PlateBase   retira la placa de Blizzard; zonas de clic y apilado; ajustes
--   PlateParts  dibuja las piezas
--   Plates      este archivo: junta los datos de cada unidad y los pinta
--
-- Las placas que el juego reserva (aliados en mazmorras y bandas) no llegan a
-- los addons: siguen siendo las de Blizzard.
-- Los datos pueden ser SECRETOS (Retail en combate): se leen con PB.Safe (nil
-- si es secreto) o se pasan tal cual al juego.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local PC, PB, PP = ns.PlateCore, ns.PlateBase, ns.PlateParts
local Safe = PB.Safe

local PL = HUI:NewModule("Plates")

local IsSecret = issecretvalue or function() return false end

PL.active = {}                                         -- unidad -> nuestro marco
local frames = setmetatable({}, { __mode = "k" })      -- placa -> nuestro marco
local revision = 0                                     -- sube con cada cambio de diseño

-- Transparencia y escala las pone Enso: las del juego, a 1
local CVARS = { nameplateNotSelectedAlpha = 1, nameplateSelectedAlpha = 1, nameplateSelectedScale = 1,
	nameplateMinScale = 1, nameplateMaxScale = 1 }

---------------------------------------------------------------------------
-- Encendido
---------------------------------------------------------------------------
local function Loaded(name)
	if C_AddOns and C_AddOns.IsAddOnLoaded then return C_AddOns.IsAddOnLoaded(name) and true or false end
	return IsAddOnLoaded and IsAddOnLoaded(name) and true or false
end
function PL:Blocker()
	local elv = Safe(function() return ElvUI[1].private.nameplates.enable end)
	return PC.OtherPlates(Loaded, elv)
end
-- ¿Las placas a la vista son las de Enso?
function PL:Active()
	return HUI.db.plates.enabled == true and self:Blocker() == nil
end

---------------------------------------------------------------------------
-- Opciones
---------------------------------------------------------------------------
function PL:Get(ut, part, key) return PC.Get(HUI.db.plates.looks, HUI.look, ut, part, key) end
function PL:Set(ut, part, key, value)
	PC.Set(HUI.db.plates.looks, HUI.look, ut, part, key, value)
	self:RefreshAll()
end
local getters = {}
local function Getter(ut)
	getters[ut] = getters[ut] or function(part, key) return PL:Get(ut, part, key) end
	return getters[ut]
end

---------------------------------------------------------------------------
-- Datos de la unidad
---------------------------------------------------------------------------
local function UTypeOf(u)
	local enemy = Safe(UnitCanAttack, "player", u)
	-- secreto: enemigo, salvo que el juego diga que es amigo
	if enemy == nil then enemy = Safe(UnitIsFriend, "player", u) ~= true end
	if Safe(UnitIsPlayer, u) then return enemy and "ENEMY_PLAYER" or "FRIEND_PLAYER" end
	return enemy and "ENEMY_NPC" or "FRIEND_NPC"
end

-- Color del nivel según la dificultad, como el juego. Devuelve color y si es
-- gris (no da experiencia)
local RED, ORANGE, YELLOW, GREEN, GRAY = { 1, 0.1, 0.1 }, { 1, 0.5, 0.25 }, { 1, 0.82, 0 }, { 0.25, 0.75, 0.25 }, { 0.6, 0.6, 0.6 }
local function GrayLevel(p)
	local range = Safe(GetQuestGreenRange or nil)
	if type(range) == "number" then return p - range - 1 end
	if p <= 5 then return 0 end
	if p <= 39 then return p - math.floor(p / 10) - 5 end
	if p <= 59 then return p - math.floor(p / 5) - 1 end
	return p - 9
end
local function LevelColor(u, lvl)
	if type(lvl) ~= "number" or lvl <= 0 then return RED, false end
	-- Retail escala niveles: el efectivo. Forever: el real
	local p = Safe(UnitLevel, "player")
	if not HUI.IS_FOREVER then p = Safe(UnitEffectiveLevel, "player") or p end
	if type(p) ~= "number" then return YELLOW, false end
	local gray = Safe(UnitIsTrivial or nil, u)
	if type(gray) ~= "boolean" then gray = lvl <= GrayLevel(p) end
	if gray then return GRAY, true end
	local d = lvl - p
	return (d >= 5 and RED) or (d >= 3 and ORANGE) or (d >= -2 and YELLOW) or GREEN, false
end

-- Papel del enemigo: jefe o teniente, lanzador o ninguno
local dungeon, instance = false, false
local function RoleOf(u, rank)
	return PC.Role({ rank = rank, boss = Safe(UnitIsBossMob or nil, u) == true, lieutenant = Safe(UnitIsLieutenant or nil, u) == true,
		level = Safe(UnitEffectiveLevel or UnitLevel, u), me = Safe(UnitEffectiveLevel or UnitLevel, "player"),
		dungeon = dungeon, power = Safe(UnitPowerType or nil, u) })
end

local function Info(_, f, u)
	local d = f.d
	local isPlayer = Safe(UnitIsPlayer, u) and true or false
	local enemy = f.ut == "ENEMY_NPC" or f.ut == "ENEMY_PLAYER"
	local class
	if isPlayer then
		local ok, _, c = pcall(UnitClass, u)
		if ok and not IsSecret(c) then class = c end
	end
	d.name = UnitName(u)
	d.classColor = PC.ClassColor(class)
	local guild = isPlayer and GetGuildInfo and Safe(GetGuildInfo, u)
	d.guild = type(guild) == "string" and guild ~= "" and guild or nil
	local lvl = UnitLevel(u)
	local gray
	if IsSecret(lvl) then
		d.level, d.levelColor = lvl, nil
	else
		d.level = (lvl and lvl > 0) and tostring(lvl) or "??"
		d.levelColor, gray = LevelColor(u, lvl)
	end
	gray = gray and enemy and not isPlayer or false
	local cl = not isPlayer and HUI:GetClassification(u)
	d.rank = cl and cl.key or nil
	d.role = f.ut == "ENEMY_NPC" and not isPlayer and RoleOf(u, d.rank) or nil
	d.info = { player = isPlayer, class = class, friend = not enemy, gray = gray,
		reaction = Safe(UnitReaction, u, "player"), tapped = Safe(UnitIsTapDenied, u) and true or false }
	d.nameColor = (gray and GRAY) or (f.ut == "FRIEND_NPC" and PC.COLORS.FRIEND) or nil
	d.faction = isPlayer and Safe(UnitFactionGroup, u) or nil
	if d.faction ~= "Alliance" and d.faction ~= "Horde" then d.faction = nil end
	d.fighting = Safe(UnitAffectingCombat, u) and true or false
end

---------------------------------------------------------------------------
-- Color de la barra, con la amenaza (solo en grupo)
---------------------------------------------------------------------------
local tank, grouped = false, false
local function ReadRole()
	grouped = IsInGroup() and true or false
	local inside, kind = IsInInstance()
	instance = inside and (kind == "party" or kind == "raid" or kind == "scenario") or false
	-- (el nivel del enemigo solo dice algo a nivel máximo y en Retail)
	dungeon = instance and kind == "party" and not HUI.IS_FOREVER and Safe(IsPlayerAtEffectiveMaxLevel or nil) == true
	tank = Safe(UnitGroupRolesAssigned, "player") == "TANK"
	if not tank and HUI.CurrentSpecRole then
		local ok, role = pcall(HUI.CurrentSpecRole, HUI)
		tank = ok and role == "TANK"
	end
end

local function BarColor(_, f, u)
	local d, get = f.d, f.get
	local mode, own, K = get("health", "colorMode"), get("health", "color"), PC.COLORS
	d.info.threat, d.ask = nil, nil
	local prio = get("health", "prio")
	local role = d.role and (prio == "ALWAYS" or (prio == "INSTANCE" and instance)) and get("health", PC.ROLE_COLOR[d.role]) or nil
	d.info.role = role
	d.bar = PC.BarColor(d.info, mode, own)
	if not (grouped and f.ut == "ENEMY_NPC" and get("health", "threat")) or d.info.tapped or mode == "CUSTOM" then return end
	-- (en combate, o no se sabe porque es secreto)
	local okC, fighting = pcall(UnitAffectingCombat, u)
	if not okC or not (IsSecret(fighting) or fighting) then return end
	local tu = u .. "target"
	local ok, status = pcall(UnitThreatSituation, "player", u)
	if not ok then return end
	if IsSecret(status) then
		-- Sin nivel de amenaza: al menos si te ataca a ti o a otro
		local okM, me = pcall(UnitIsUnit, tu, "player")
		if not okM then return end
		if IsSecret(me) then
			d.ask = { me, tank and (mode ~= "REACTION" and role or K.HAS) or K.LOST, tank and K.LOST or d.bar }
			return
		end
		status = me and 3 or 0
	elseif status == nil and tank then
		-- Pelea con gente de fuera del grupo: no es asunto tuyo
		if not (Safe(UnitPlayerOrPetInParty, tu) or Safe(UnitPlayerOrPetInRaid, tu)) then return end
	end
	d.info.threat = PC.Threat(status, tank, grouped)
	d.bar = PC.BarColor(d.info, mode, own)
end

---------------------------------------------------------------------------
-- Lanzamiento, auras, marca y misión
---------------------------------------------------------------------------
local function CastTarget(_, f, u)
	local fs = f.ctgt
	if not (f.on.casttarget and f.cast and f.cast.casting and f.cast:IsShown()) then return fs:SetText("") end
	local tu = u .. "target"
	if Safe(UnitExists, tu) == false then return fs:SetText("") end
	local onlyMe = f.get("casttarget", "onlyMe")
	fs:SetTextColor(1, 1, 1)
	local me = Safe(UnitIsUnit, tu, "player")
	if me then return fs:SetText(L["> Tú"]) end
	if onlyMe then return fs:SetText("") end
	if f.get("casttarget", "pet") and Safe(UnitIsUnit, tu, "pet") then return fs:SetText(L["> Tu mascota"]) end
	-- (el nombre puede ser secreto: lo escribe el juego)
	if not pcall(fs.SetFormattedText, fs, "> %s", (UnitName(tu))) then fs:SetText("") end
	local ok, _, class = pcall(UnitClass, tu)
	local c = Safe(UnitIsPlayer, tu) and ok and not IsSecret(class) and PC.ClassColor(class)
	if c then fs:SetTextColor(c[1], c[2], c[3]) end
end
local function Cast(PL_, f, u)
	if f.on.cast then f.cast:SetUnit(u) elseif f.cast then f.cast:Clear() end
	CastTarget(PL_, f, u)
end

local function Auras(_, f, u)
	for key, set in pairs(f.sets) do if f.on[key] then set:Update(u) end end
end
-- Las filas de respaldo se leen a mano; el contenedor del juego va solo
local function Rows(f)
	for key, set in pairs(f.sets) do if f.on[key] and not set.managed then set:Update(f.unit) end end
end

local function Mark(_, f, u)
	local ok, i = pcall(GetRaidTargetIndex, u)
	-- (puede ser secreta: ni siquiera se pregunta si hay)
	if not ok then i = nil end
	PP.PaintMark(f, i)
end

-- Progreso de misión del bicho: las líneas de objetivo de su tooltip
local function QuestProgress(u)
	local kind = Enum.TooltipDataLineType and Enum.TooltipDataLineType.QuestObjective
	if not (kind and C_TooltipInfo and C_TooltipInfo.GetUnit) then return end
	local ok, res = pcall(function()
		local data = C_TooltipInfo.GetUnit(u)
		for _, line in ipairs(data and data.lines or {}) do
			local txt = line.leftText
			if line.type == kind and not IsSecret(txt) and type(txt) == "string" then
				local a, b = txt:match("(%d+)%s*/%s*(%d+)")
				a, b = tonumber(a), tonumber(b)
				if a and b and a < b then return a .. "/" .. b end
				local p = tonumber(txt:match("(%d+)%%"))
				if p and p < 100 then return p .. "%" end
			end
		end
	end)
	return ok and res or nil
end
local function Quest(_, f, u)
	local on = f.ut == "ENEMY_NPC" and f.hasBar and f.get("quest", "show")
	f.d.quest = on and QuestProgress(u) or nil
end

-- Vida en % sin operar con ella si es secreta: el juego la calcula
local curve
local function Percent(u)
	if UnitHealthPercent then
		if not curve and C_CurveUtil and C_CurveUtil.CreateCurve then
			curve = C_CurveUtil.CreateCurve()
			curve:AddPoint(0, 0)
			curve:AddPoint(1, 100)
		end
		if curve then
			local ok, p = pcall(UnitHealthPercent, u, true, curve)
			if ok then return p end
		end
	end
	local h, m = Safe(UnitHealth, u), Safe(UnitHealthMax, u)
	return h and m and m > 0 and h / m * 100 or nil
end
local function Health(_, f, u)
	local d = f.d
	d.health, d.healthMax = UnitHealth(u), UnitHealthMax(u)
	d.pct = Percent(u)
	local ok, n = pcall(AbbreviateNumbers, d.health)
	if ok then d.num = n else d.num = nil end
end
local function Predict(_, f, u)
	if f.hasBar and f.get("health", "absorb") then return HUI:UpdatePrediction(f.hp, u) end
	local p = f.hp.huiPrediction
	if p then p.heal:SetValue(0) p.absorb:SetValue(0) end
end

---------------------------------------------------------------------------
-- Distancia: fuera del alcance de tu hechizo dañino más largo (si llega a
-- 25 yd o más; quien no tiene ninguno no ve nada atenuado)
---------------------------------------------------------------------------
local reach = {}
function PL:ReadSpells()
	reach = {}
	if not (C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines and C_Spell and C_Spell.SpellHasRange) then return end
	local best, bank = 25, Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
	for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
		local info = C_SpellBook.GetSpellBookSkillLineInfo(line)
		if info and not info.shouldHide then
			for i = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
				local item = C_SpellBook.GetSpellBookItemInfo(i, bank)
				local id = item and item.spellID
				local spell = not Enum.SpellBookItemType or (item and item.itemType == Enum.SpellBookItemType.Spell)
				if id and spell and not item.isPassive and C_Spell.IsSpellHarmful(id) and C_Spell.SpellHasRange(id) then
					local si = C_Spell.GetSpellInfo(id)
					local r = si and (si.minRange or 0) == 0 and si.maxRange or 0
					if r >= best and r <= 50 then
						if r > best then best, reach = r, {} end
						if #reach < 3 then reach[#reach + 1] = id end
					end
				end
			end
		end
	end
end
local function IsFar(u)
	if #reach == 0 then return false end
	for _, id in ipairs(reach) do
		-- (nil o secreto = no se sabe: no se atenúa)
		if Safe(C_Spell.IsSpellInRange, id, u) ~= false then return false end
	end
	return true
end

---------------------------------------------------------------------------
-- Pintar. Cada pintor va protegido: si uno falla, los demás siguen, y el
-- error se informa una sola vez
---------------------------------------------------------------------------
local told = {}
local function Guard(name, fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok and not told[name] then
		told[name] = true
		geterrorhandler()("Enso placas (" .. name .. "): " .. tostring(err))
	end
	return ok
end

local function Target(_, f, u)
	local d = f.d
	local is = Safe(UnitIsUnit, u, "target")
	-- secreto: por la placa que el juego da para tu objetivo
	if is == nil then is = Safe(C_NamePlate.GetNamePlateForUnit, "target") == f:GetParent() end
	d.isTarget = is and true or false
	d.hasTarget = UnitExists("target") and true or false
	d.far = (f.ut == "ENEMY_NPC" or f.ut == "ENEMY_PLAYER") and IsFar(u) or false
end
local function Scale(_, f)
	f:SetScale(PC.Scale(HUI.db.plates) * (f.d.isTarget and f.get("target", "scale") or 1))
	f:SetFrameLevel(f.d.isTarget and 20 or 5)
end

-- { nombre, función(PL, marco, unidad), solo al aparecer o cambiar de diseño },
-- en orden
PL.PAINTERS = {
	{ "datos", Info },
	{ "amenaza", BarColor },
	{ "misión", Quest, true },
	{ "vida", Health },
	{ "objetivo", Target },
	{ "piezas", function(_, f) PP.Paint(f, f.d) end },
	{ "escudos", Predict },
	{ "iconos", function(_, f) PP.PaintIcons(f, f.d) end },
	{ "marca", Mark },
	{ "lanzamiento", Cast, true },
	{ "auras", Auras, true },
	{ "tamaño", Scale },
}

-- fit: poner también la zona de clic (Blizzard la repone al asignar unidad)
function PL:Refresh(f, fit)
	local u = f.unit
	if not u then return end
	local ut = UTypeOf(u)
	local laid = ut .. revision
	if f.laid ~= laid then
		f.ut = ut
		f.laid = Guard("diseño", PP.Layout, f, HUI.look, ut, Getter(ut)) and laid or nil
		fit = true
	end
	if fit and f.bounds then
		Guard("zonas", PB.Fit, f:GetParent(), f, f.bounds[1], f.bounds[2], f.bounds[3])
	end
	for _, p in ipairs(self.PAINTERS) do
		if fit or not p[3] then Guard(p[1], p[2], self, f, u) end
	end
end

function PL:RefreshAll()
	revision = revision + 1
	if not self.on then return end -- (apagadas: no se toca nada del juego)
	self:ApplySize()
	for _, f in pairs(self.active) do self:Refresh(f) end
end

-- nil = como lo tenga el juego
function PL:ApplyStack()
	if self.on and HUI.db.plates.stack ~= nil then PB.SetStack(HUI.db.plates.stack) end
end

-- Sitio que el juego reserva por placa: el del enemigo normal
function PL:ApplySize()
	local s = PC.Scale(HUI.db.plates)
	local w, h = PP.Bounds(HUI.look, Getter("ENEMY_NPC"))
	PB.SetSize(w * s, h * s)
end

---------------------------------------------------------------------------
-- Aparecer y desaparecer
---------------------------------------------------------------------------
function PL:OnAdded(unit)
	if Safe(UnitIsUnit, unit, "player") then return end -- barra personal: de Blizzard
	local plate = C_NamePlate.GetNamePlateForUnit(unit)
	if not plate or (plate.IsForbidden and plate:IsForbidden()) then return end
	local f = frames[plate]
	if PB.IsObject(unit) then
		Guard("devolver", PB.Give, plate)
		if f then f:Hide() end
		return
	end
	if not f then
		f = PP.Create(plate)
		frames[plate] = f
	end
	Guard("base", PB.Take, plate, f)
	f.unit, f.d = unit, {}
	self.active[unit] = f
	f:Show()
	self:Refresh(f, true)
end

function PL:OnRemoved(unit)
	local f = self.active[unit]
	if not f then return end
	self.active[unit] = nil
	f.unit = nil
	if f.cast then f.cast:Clear() end
	f.ctgt:SetText("")
	for _, set in pairs(f.sets) do set:Clear() end
	f:Hide()
end

local function Repaint(f, ...)
	for i = 1, select("#", ...) do
		local name = select(i, ...)
		for _, p in ipairs(PL.PAINTERS) do
			if p[1] == name then Guard(name, p[2], PL, f, f.unit) end
		end
	end
end
local function RepaintTarget(f)
	Repaint(f, "objetivo")
	Guard("piezas", PP.PaintTarget, f, f.d)
	Repaint(f, "tamaño")
end

local function RepaintBar(f)
	Repaint(f, "amenaza")
	Guard("piezas", PP.PaintBar, f, f.d)
end

function PL:Enable()
	self.blockedBy = self:Blocker()
	local db = HUI.db.plates
	if self.blockedBy then
		if db.toldOther ~= self.blockedBy then
			db.toldOther = self.blockedBy
			HUI:Print(string.format(L["Placas de nombre: %s está activo, así que las de Enso no se encienden. Desactívalo y recarga si quieres usar las de Enso."],
				self.blockedBy))
		end
		return
	end
	db.toldOther = nil
	db.asked = true -- ya las conoce: si las apaga, no se le pregunta

	local PREDICT = {}
	for _, e in ipairs(HUI.PREDICTION_EVENTS or {}) do PREDICT[e] = true end
	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "PLAYER_TARGET_CHANGED",
		"UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_NAME_UPDATE", "UNIT_LEVEL", "UNIT_FACTION", "UNIT_FLAGS",
		"UNIT_CLASSIFICATION_CHANGED", "UNIT_DISPLAYPOWER", "PLAYER_LEVEL_UP", "SPELLS_CHANGED", "PLAYER_ENTERING_WORLD",
		"UNIT_THREAT_LIST_UPDATE", "UNIT_THREAT_SITUATION_UPDATE", "UNIT_TARGET", "GROUP_ROSTER_UPDATE",
		"PLAYER_ROLES_ASSIGNED", "PLAYER_SPECIALIZATION_CHANGED", "RAID_TARGET_UPDATE", "QUEST_LOG_UPDATE",
		"UNIT_AURA", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED")
	for e in pairs(PREDICT) do HUI:SafeRegister(ev, e) end
	for e in pairs(HUI.CAST_EVENTS) do HUI:SafeRegister(ev, e) end
	local ROLE = { GROUP_ROSTER_UPDATE = true, PLAYER_ROLES_ASSIGNED = true, PLAYER_SPECIALIZATION_CHANGED = true,
		SPELLS_CHANGED = true, PLAYER_ENTERING_WORLD = true }
	local questSoon
	ev:SetScript("OnEvent", function(_, event, unit)
		if event == "NAME_PLATE_UNIT_ADDED" then return PL:OnAdded(unit) end
		if event == "NAME_PLATE_UNIT_REMOVED" then return PL:OnRemoved(unit) end
		if event == "PLAYER_TARGET_CHANGED" then
			for _, f in pairs(PL.active) do RepaintTarget(f) end
			return
		end
		if ROLE[event] then
			ReadRole()
			for _, f in pairs(PL.active) do RepaintBar(f) end
			if event == "SPELLS_CHANGED" or event == "PLAYER_ENTERING_WORLD" then Guard("hechizos", PL.ReadSpells, PL) end
			return
		end
		if event == "RAID_TARGET_UPDATE" then
			for _, f in pairs(PL.active) do Repaint(f, "marca") end
			return
		end
		if event == "QUEST_LOG_UPDATE" then
			-- llega muchas veces seguidas: una pasada cada medio segundo
			if questSoon then return end
			questSoon = true
			return C_Timer.After(0.5, function()
				questSoon = nil
				for _, f in pairs(PL.active) do
					Repaint(f, "misión")
					Guard("piezas", PP.PaintQuest, f, f.d)
				end
			end)
		end
		if event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
			-- cambia si las auras se pueden leer
			for _, f in pairs(PL.active) do
				Guard("auras", Rows, f)
				RepaintBar(f)
			end
			return
		end
		if event == "PLAYER_LEVEL_UP" then
			-- los colores dependen de tu nivel, que llega un instante después
			return C_Timer.After(0.5, function() for _, f in pairs(PL.active) do PL:Refresh(f) end end)
		end
		local f = unit and PL.active[unit]
		if not f then return end
		if event == "UNIT_AURA" then return Guard("auras", Rows, f) end
		if HUI.CAST_EVENTS[event] then
			if f.on.cast then
				Guard("lanzamiento", f.cast.HandleEvent, f.cast, event)
				Guard("lanzamiento", CastTarget, PL, f, unit)
			end
			return
		end
		if event == "UNIT_THREAT_LIST_UPDATE" or event == "UNIT_THREAT_SITUATION_UPDATE" then return RepaintBar(f) end
		if event == "UNIT_TARGET" then
			RepaintBar(f)
			return Guard("lanzamiento", CastTarget, PL, f, unit)
		end
		if PREDICT[event] then return Repaint(f, "escudos") end
		if event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then
			Repaint(f, "vida")
			Guard("piezas", PP.SetHealth, f, f.d.health, f.d.healthMax, f.d.pct, f.d.num)
			return Repaint(f, "escudos")
		end
		PL:Refresh(f)
	end)

	-- Distancia: no tiene evento
	C_Timer.NewTicker(0.4, function()
		for _, f in pairs(PL.active) do
			local was = f.d.far
			Repaint(f, "objetivo")
			if grouped then RepaintBar(f) end -- (por si falta algún evento de amenaza)
			if f.d.far ~= was then Guard("piezas", PP.PaintTarget, f, f.d) end
		end
	end)

	Guard("hechizos", self.ReadSpells, self)
	ReadRole()
	self.on = true
	PB.ApplyCVars(CVARS)
	self:ApplyStack()
	self:ApplySize()
	-- Placas que ya estaban a la vista (tras /reload)
	for i = 1, 40 do
		local u = "nameplate" .. i
		if UnitExists(u) then self:OnAdded(u) end
	end
end

-- Encenderlas ya, sin recargar (la pregunta y el instalador)
function PL:TurnOn()
	local db = HUI.db.plates
	db.enabled, db.asked = true, true
	if not self.on then self:Enable() end
end

-- A quien ya usaba Enso se le pregunta una sola vez. (Quien lo estrena lo
-- decide en el instalador.)
local function Ask()
	local db = HUI.db
	if not (db.style and db.style.look) or db.installPending then return end
	if PC.FirstRun(db, false, PL:Blocker()) ~= "ASK" then return end
	StaticPopupDialogs.ENSO_PLATES = {
		text = L["|cff3fd0e0Enso|r\n\nEnso ahora trae sus propias placas de nombre. ¿Quieres usarlas?"],
		button1 = L["USARLAS"], button2 = L["AHORA NO"],
		OnAccept = function() PL:TurnOn() end,
		OnCancel = function()
			HUI.db.plates.asked = true
			HUI:Print(L["Placas de nombre: puedes encenderlas cuando quieras en /enso > NAMEPLATES."])
		end,
		timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
	}
	StaticPopup_Show("ENSO_PLATES")
end

local login = CreateFrame("Frame")
login:RegisterEvent("PLAYER_LOGIN")
login:SetScript("OnEvent", function()
	if HUI:Waiting() then return end
	-- Apagadas (o con otro addon de placas): se devuelven los ajustes del juego
	if HUI.db.plates.before and not PL:Active() then PB.RestoreCVars() end
	-- (con la pantalla de carga y los demás avisos ya pasados)
	C_Timer.After(8, function() PB.OutOfCombat("ask", Ask) end)
end)

---------------------------------------------------------------------------
-- /enso np · /enso np who · /enso np info
---------------------------------------------------------------------------
-- Lo que se ve en la placa del objetivo y NO es de Enso
function PL:Who()
	local plate = Safe(C_NamePlate.GetNamePlateForUnit, "target")
	if not plate then return HUI:Print(L["NP: tu objetivo no tiene placa visible (acércate o activa las placas enemigas)"]) end
	local mine, n = frames[plate], 0
	local function Walk(o, depth, path)
		if o == mine or depth > 6 or n >= 20 or (o.IsForbidden and o:IsForbidden()) then return end
		if not Safe(o.IsVisible, o) then return end
		local alpha = Safe(o.GetEffectiveAlpha, o)
		if depth > 0 and not (alpha and alpha <= 0.02) then
			n = n + 1
			HUI:Print(string.format("%s%s · %s · alfa %s", path, tostring(Safe(o.GetDebugName or o.GetName, o) or "?"),
				o:GetObjectType(), alpha and string.format("%.2f", alpha) or "?"))
		end
		if o.GetChildren then
			for _, c in ipairs({ o:GetChildren() }) do Walk(c, depth + 1, path .. ">") end
			for _, r in ipairs({ o:GetRegions() }) do Walk(r, depth + 1, path .. ">") end
		end
	end
	pcall(Walk, plate, 0, "")
	HUI:Print(string.format(L["NP who: %d piezas a la vista que no son de Enso"], n))
end

function PL:UnitInfo()
	local u = UnitExists("mouseover") and "mouseover" or UnitExists("target") and "target"
	if not u then return HUI:Print(L["NP info: pasa el ratón por la unidad o ponla de objetivo"]) end
	local function V(fn, ...)
		if not fn then return "n/a" end
		local ok, v = pcall(fn, ...)
		if not ok then return "error" end
		return IsSecret(v) and "secreto" or tostring(v)
	end
	HUI:Print(string.format("NP info [%s] %s · nivel %s · tipo %s · clasif. %s", u, V(UnitName, u), V(UnitLevel, u),
		V(UnitCreatureType, u), V(UnitClassification, u)))
	HUI:Print(string.format("atacable %s · reacción %s · jugador %s · asientos %s · objeto %s · solo widgets %s · vida máx %s",
		V(UnitCanAttack, "player", u), V(UnitReaction, u, "player"), V(UnitIsPlayer, u), V(UnitVehicleSeatCount, u),
		V(UnitIsGameObject, u), V(UnitNameplateShowsWidgetsOnly, u), V(UnitHealthMax, u)))
	HUI:Print(L["NP info: ¿se trata como objeto? "] .. tostring(PB.IsObject(u)))
	local cl = HUI:GetClassification(u)
	HUI:Print(string.format(L["papel %s · recurso %s · teniente %s · jefe %s · nivel efectivo %s (tú %s)"], tostring(RoleOf(u, cl and cl.key)),
		V(UnitPowerType, u), V(UnitIsLieutenant, u), V(UnitIsBossMob, u), V(UnitEffectiveLevel, u), V(UnitEffectiveLevel, "player")))
end

HUI:RegisterCommand("np", L["activar/desactivar las placas de nombre (requiere /reload)"], function(arg)
	if arg == "who" then return PL:Who() end
	if arg == "info" then return PL:UnitInfo() end
	local db = HUI.db.plates
	db.enabled = not db.enabled
	HUI:Print(L["Placas de nombre "] .. (db.enabled and L["ACTIVADAS"] or L["DESACTIVADAS"]) .. L[". Haz /reload."])
end)
