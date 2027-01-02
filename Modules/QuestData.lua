-- Enso · Seguimiento de misiones: lee el registro del juego (2026-12-27).
-- Devuelve misiones con la forma descrita en QuestCore.lua. Lo que el juego no
-- diga, falle o sea secreto se queda en nil: nunca se inventa.

local _, ns = ...
local L = ns.L
local QC = ns.QuestCore
local QD = {}
ns.QuestData = QD

local IsSecret = issecretvalue or function() return false end

-- Llama a una función del juego; nil por lo que falte, falle o sea secreto
local function Clean(ok, ...)
	if not ok then return nil end
	local out, n = { ... }, select("#", ...)
	for i = 1, n do if IsSecret(out[i]) then out[i] = nil end end
	return unpack(out, 1, n)
end
local function Call(fn, ...)
	if not fn then return nil end
	return Clean(pcall(fn, ...))
end
local function Log(name, ...) return Call(C_QuestLog and C_QuestLog[name], ...) end
local function Str(v) if type(v) == "string" and not IsSecret(v) and v ~= "" then return v end end
local function Num(v) if type(v) == "number" and not IsSecret(v) then return v end end

---------------------------------------------------------------------------
-- «3/10 Kodo Bone» o «Kodo Bone: 3/10» → «Kodo Bone», 3, 10
---------------------------------------------------------------------------
function QD.Split(text)
	text = Str(text)
	if not text then return "" end
	text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	local before, a, b, after = text:match("^(.-)(%d[%d%.,]*)%s*/%s*(%d[%d%.,]*)(.*)$")
	if not a then return text end
	local name = (before .. after):gsub("^[%s:%-]+", ""):gsub("[%s:%-]+$", "")
	return name, tonumber((a:gsub("[%.,]", ""))), tonumber((b:gsub("[%.,]", "")))
end

---------------------------------------------------------------------------
-- De qué zona es. isOnMap del registro habla del mapa ABIERTO: se pregunta por
-- el mapa donde está el personaje, y además vale el encabezado de la zona.
---------------------------------------------------------------------------
local function ZoneTest()
	local here = {}
	local map = Call(C_Map and C_Map.GetBestMapForUnit, "player")
	for _, e in ipairs(map and Log("GetQuestsOnMap", map) or {}) do
		local id = Num(e.questID)
		if id then here[id] = true end
	end
	local zone = Str(Call(GetRealZoneText))
	return function(id)
		if here[id] then return true end
		local hi = zone and Log("GetHeaderIndexForQuest", id)
		local info = hi and Log("GetInfo", hi)
		return info ~= nil and Str(info.title) == zone
	end
end

local function MapName(map)
	map = Num(map)
	if not map or map <= 0 then return nil end
	local info = Call(C_Map and C_Map.GetMapInfo, map)
	return info and Str(info.name)
end

local KIND = { monster = "kill", player = "kill", item = "loot", object = "loot" }

-- Objetivos y porcentaje de una misión o un evento
local function ReadObjs(quest)
	for _, o in ipairs(Log("GetQuestObjectives", quest.id) or {}) do
		local name, a, b = QD.Split(o.text)
		local have, need = Num(o.numFulfilled) or a, Num(o.numRequired) or b
		local kind = Str(o.type)
		if kind == "progressbar" then
			quest.pct = Num(Call(GetQuestProgressBarPercent, quest.id))
			have, need = nil, nil
		end
		local done = not IsSecret(o.finished) and o.finished and true or false
		quest.objs[#quest.objs + 1] = { text = name, have = have, need = need, done = done }
		if #quest.objs == 1 then quest.kind = KIND[kind] or (not a and "talk") or "other" end
	end
end
local function ReadItem(quest, index)
	if not index then return end
	local link, icon, charges, whenDone = Call(GetQuestLogSpecialItemInfo, index)
	local item = Str(link) and tonumber(link:match("item:(%d+)"))
	if item then quest.item = { link = link, id = item, icon = icon, charges = Num(charges), whenDone = whenDone or nil } end
end

-- Segundos que quedan, por misión: { [id] = s }, y los id en el orden del juego.
-- Forever los da todos juntos, los sigas o no, y los pinta en un marco aparte.
local function Timers()
	local left, ids = {}, {}
	for _, t in ipairs(Log("GetQuestTimers") or {}) do
		local id, s = Num(t.questID), Num(t.questTimer)
		if id and s then left[id], ids[#ids + 1] = s, id end
	end
	return left, ids
end

local function ReadOne(id, inZone, left)
	local index = Num(Log("GetLogIndexForQuestID", id))
	local info = index and Log("GetInfo", index)
	if not info or info.isHeader or info.isTask or info.isBounty or info.isHidden then return nil end
	local quest = { id = id, title = Str(info.title) or Str(Log("GetTitleForQuestID", id)) or "", objs = {}, kind = "other" }
	local level = Num(info.level)
	quest.level = level and level > 0 and level or Num(info.difficultyLevel)
	quest.zone = inZone(id)
	quest.auto = not IsSecret(info.isAutoComplete) and info.isAutoComplete or nil -- se entrega a distancia
	quest.state = Log("IsFailed", id) and "failed"
		or (Log("IsComplete", id) or Log("ReadyForTurnIn", id)) and "ready" or "active"

	ReadObjs(quest)
	if #quest.objs == 0 then quest.kind = "talk" end

	if quest.state == "ready" then
		quest.place = MapName(Call(GetQuestUiMapID, id, true)) or MapName(Log("GetNextWaypoint", id))
	end
	local total, elapsed = Log("GetTimeAllowed", id)
	total, elapsed = Num(total), Num(elapsed)
	if left[id] then quest.ends = GetTime() + left[id]
	elseif total and elapsed and total > 0 then quest.ends = GetTime() + total - elapsed end
	ReadItem(quest, index)
	return quest
end

---------------------------------------------------------------------------
-- Eventos de zona y misiones del mundo
---------------------------------------------------------------------------
local WORLD_SOON = 75 * 60 -- el reloj de una misión del mundo, solo cuando acaba pronto (como el juego)

-- watched: misión del mundo que sigues; las demás, solo si estás en su sitio
local function ReadTask(id, watched)
	local here, _, n, name = Call(GetTaskInfo, id)
	if not Num(n) or not (here or watched) then return nil end
	local quest = { id = id, title = Str(name) or Str(Log("GetTitleForQuestID", id)) or "", objs = {}, kind = "other", state = "active",
		zone = here and true or false, task = true, extra = true, world = Log("IsWorldQuest", id) and true or nil }
	ReadObjs(quest)
	local s = Num(Call(C_TaskQuest and C_TaskQuest.GetQuestTimeLeftSeconds, id))
	if s and s > 0 and s < WORLD_SOON then quest.ends = GetTime() + s end
	ReadItem(quest, Num(Log("GetLogIndexForQuestID", id)))
	return quest
end

---------------------------------------------------------------------------
-- La etapa en curso de un evento o una mazmorra. nil si no hay, o si lleva algo
-- que aquí no se pinta (paneles del evento, hechizos, llaves, profundidades…):
-- esa la sigue enseñando Blizzard.
---------------------------------------------------------------------------
function QD.OwnPanel()
	local m = ScenarioObjectiveTracker
	if not m then return false end
	for _, k in ipairs({ "ChallengeModeBlock", "ProvingGroundsBlock", "MawBuffsBlock", "TieredEntranceTraitsBlock" }) do
		if m[k] and m[k]:IsShown() then return true end
	end
	for _, k in ipairs({ "TopWidgetContainerBlock", "BottomWidgetContainerBlock" }) do
		local w = m[k] and m[k].WidgetContainer
		if w and w.GetNumWidgetsShowing and (Num(Call(w.GetNumWidgetsShowing, w)) or 0) > 0 then return true end
	end
	return false
end

local function ReadScenario()
	local S, I = C_Scenario, C_ScenarioInfo
	if not (S and I) then return nil end
	local name, at, of, flags, _, _, _, _, _, kind = Call(S.GetInfo)
	at, of, kind, name = Num(at), Num(of), Num(kind), Str(name)
	if not (at and of and kind) or of < 1 or at > of then return nil end
	if kind == LE_SCENARIO_TYPE_CHALLENGE_MODE or kind == LE_SCENARIO_TYPE_PROVING_GROUNDS or Call(I.IsTieredEntranceScenario) then return nil end
	local title, text, n, _, _, _, _, _, spells, weight, _, widgets = Call(S.GetStepInfo)
	title, text, weight = Str(title), Str(text), Num(weight)
	if not title or widgets or (spells and #spells > 0) or QD.OwnPanel() then return nil end

	local quest = { id = QC.SCENARIO, title = title, objs = {}, kind = "other", state = "active", zone = true, scenario = true, extra = true }
	flags = Num(flags) or 0
	local plain = of == 1 or kind == LE_SCENARIO_TYPE_USE_DUNGEON_DISPLAY
		or SCENARIO_FLAG_SUPRESS_STAGE_TEXT and bit.band(flags, SCENARIO_FLAG_SUPRESS_STAGE_TEXT) ~= 0
	local stage = not plain and L["Etapa %d de %d"]:format(at, of) or nil
	if name ~= title then stage = stage and name and stage .. " · " .. name or stage or name end
	quest.stage = stage

	if Call(S.ShouldShowCriteria) ~= false and not weight then
		for i = 1, Num(n) or 0 do
			local c = Call(I.GetCriteriaInfo, i)
			if c then
				local o = { text = Str(c.description) or "", done = not IsSecret(c.completed) and c.completed and true or false }
				if not IsSecret(c.isWeightedProgress) and c.isWeightedProgress then o.pct = Num(c.quantity)
				elseif not IsSecret(c.isFormatted) and c.isFormatted then o.text, o.have, o.need = QD.Split(c.description)
				else o.have, o.need = Num(c.quantity), Num(c.totalQuantity) end
				quest.objs[#quest.objs + 1] = o
				local all, gone = Num(c.duration), Num(c.elapsed)
				if not o.done and all and gone and all > 0 and gone <= all then
					local ends = GetTime() + all - gone
					if not quest.ends or ends < quest.ends then quest.ends = ends end
				end
			end
		end
	end
	quest.pct = weight
	if #quest.objs == 0 and text then quest.objs[1] = { text = text, done = false } end
	return quest
end

-- La etapa en curso, las misiones que sigues en el orden del juego, las que tienen
-- tiempo aunque no las sigas y los eventos. Detrás, qué secciones de Blizzard
-- quedan así cubiertas: { [nombre] = true }
function QD.Read()
	local out, seen, taken, inZone = {}, {}, {}, ZoneTest()
	local left, timed = Timers()
	local function Add(quest, extra)
		if not quest or seen[quest.id] then return end
		if extra then quest.extra = true end
		seen[quest.id], out[#out + 1] = true, quest
	end
	local scenario = ReadScenario()
	Add(scenario)
	taken.ScenarioObjectiveTracker = scenario and true or nil
	for i = 1, Num(Log("GetNumQuestWatches")) or 0 do
		local id = Num(Log("GetQuestIDForQuestWatchIndex", i))
		Add(id and ReadOne(id, inZone, left))
	end
	for _, id in ipairs(timed) do if not seen[id] then Add(ReadOne(id, inZone, left), true) end end

	if GetTasksTable and GetTaskInfo then
		-- (esa sección lleva también los objetivos extra de una etapa: entonces se queda)
		local bonus = C_Scenario and Call(C_Scenario.GetBonusSteps)
		taken.WorldQuestObjectiveTracker = true
		taken.BonusObjectiveTracker = not (bonus and #bonus > 0) or nil
		for _, id in ipairs(Call(GetTasksTable) or {}) do
			if Num(id) and not seen[id] and (taken.BonusObjectiveTracker or Log("IsWorldQuest", id)) then Add(ReadTask(id)) end
		end
		for i = 1, Num(Log("GetNumWorldQuestWatches")) or 0 do
			local id = Num(Log("GetQuestIDForWorldQuestWatchIndex", i))
			if id and not seen[id] then Add(ReadTask(id, true)) end
			for _, quest in ipairs(out) do if quest.id == id and quest.task then quest.watched = true end end
		end
	end
	return out, taken
end

-- Misiones descubiertas o completadas a distancia que esperan un clic
function QD.Popups()
	local out = {}
	for i = 1, Num(Call(GetNumAutoQuestPopUps)) or 0 do
		local id, kind = Call(GetAutoQuestPopUp, i)
		if Num(id) and (kind == "OFFER" or kind == "COMPLETE") then
			out[#out + 1] = { id = id, kind = kind, title = Str(Log("GetTitleForQuestID", id)) or "" }
		end
	end
	return out
end

---------------------------------------------------------------------------
-- Datos de muestra (vista previa y prueba de lista larga). Ids negativos: no
-- son misiones del juego.
---------------------------------------------------------------------------
local ACTIVE = {
	{ "Catch of the Day", 37, "loot", true, { "Bloodbelly Fish", 1, 2 } },
	{ "Bone Collector", 39, "loot", true, { "Kodo Bone", 3, 10 } },
	{ "Some Assembly Required", 36, "loot", true, { "Turtle Scale", 4, 5 } },
	{ "Deadmire", 38, "kill", true, { "Deadmire's Tooth", 0, 1 }, { "Mire Lord Fungus", 2, 3 }, { "Withervine Creeper", 8, 8 } },
	{ "The Theramore Docks", 35, "other", false, { "Marked Crate", 0, 1 } },
	{ "Jarl Needs a Blade", 35, "loot", true, { "Razorspine's Sword", 0, 1 } },
	{ "Hungry!", 37, "loot", true, { "Mirefin Head", 6, 8 } },
	{ "Stinky's Escape", 38, "talk", false, { "Help Stinky find Bogbean Leaves", 0, 1 } },
	{ "Centaur Bounty", 34, "loot", false, { "Centaur Ear", 9, 15 } },
	{ "Khan Dez'hepah", 37, "kill", false, { "Head of Khan Dez'hepah", 0, 1 } },
	{ "Vyletongue Corruption", 41, "other", false, { "Filled Cerulean Vial", 2, 8 } },
	{ "Sceptre of Light", 38, "loot", false, { "Sceptre of Light", 0, 1 } },
	{ "Hypercapacitor Gizmo", 30, "loot", false, { "Hypercapacitor Gizmo", 0, 1 } },
}
local READY = { { "Trollbane", "Hammerfall" }, { "The Rumormonger", "Booty Bay" }, { "The Troll Witchdoctor", "Booty Bay" },
	{ "Martek the Exiled", "Badlands" }, { "Hammer Time" } }
-- timed: hora en que acaba la misión con tiempo; sin ella no salen las de «Ahora»
function QD.Sample(n, timed)
	local nr = math.min(#READY, math.max(1, math.floor(n / 3.5)))
	local out = {}
	for i = 1, math.min(#ACTIVE, n - nr) do
		local a = ACTIVE[i]
		local quest = { id = -i, title = a[1], level = a[2], kind = a[3], zone = a[4], state = "active", objs = {} }
		for k = 5, #a do quest.objs[k - 4] = { text = a[k][1], have = a[k][2], need = a[k][3], done = a[k][2] >= a[k][3] } end
		out[i] = quest
	end
	if timed then -- una con tiempo sin seguirla y un evento, para verlos sin buscarlos
		out[#out + 1] = { id = -201, title = "Fresh Delivery", level = 36, kind = "talk", zone = false, state = "ready", ends = timed, place = "Booty Bay", objs = {}, extra = true }
		out[#out + 1] = { id = -202, title = "Hold the Bridge", kind = "kill", zone = true, state = "active", task = true, extra = true, objs = { { text = "Ogre Raider", have = 2, need = 8, done = false } } }
	end
	for i = 1, nr do
		out[#out + 1] = { id = -100 - i, title = READY[i][1], level = 36, kind = "loot", zone = i == 1, state = "ready",
			place = READY[i][2], objs = { { text = "", have = 1, need = 1, done = true } } }
	end
	return out
end
