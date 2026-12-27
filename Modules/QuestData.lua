-- Enso · Seguimiento de misiones: lee el registro del juego (2026-12-27).
-- Devuelve misiones con la forma descrita en QuestCore.lua. Lo que el juego no
-- diga, falle o sea secreto se queda en nil: nunca se inventa.

local _, ns = ...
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

local function ReadOne(id, inZone)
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

	for _, o in ipairs(Log("GetQuestObjectives", id) or {}) do
		local name, a, b = QD.Split(o.text)
		local have, need = Num(o.numFulfilled) or a, Num(o.numRequired) or b
		local kind = Str(o.type)
		if kind == "progressbar" then
			quest.pct = Num(Call(GetQuestProgressBarPercent, id))
			have, need = nil, nil
		end
		local done = not IsSecret(o.finished) and o.finished and true or false
		quest.objs[#quest.objs + 1] = { text = name, have = have, need = need, done = done }
		if #quest.objs == 1 then quest.kind = KIND[kind] or (not a and "talk") or "other" end
	end
	if #quest.objs == 0 then quest.kind = "talk" end

	if quest.state == "ready" then
		quest.place = MapName(Call(GetQuestUiMapID, id, true)) or MapName(Log("GetNextWaypoint", id))
	end
	local total, elapsed = Log("GetTimeAllowed", id)
	total, elapsed = Num(total), Num(elapsed)
	if total and elapsed and total > 0 then quest.ends = GetTime() + total - elapsed end
	local link, icon, charges, whenDone = Call(GetQuestLogSpecialItemInfo, index)
	local item = Str(link) and tonumber(link:match("item:(%d+)"))
	if item then quest.item = { link = link, id = item, icon = icon, charges = Num(charges), whenDone = whenDone or nil } end
	return quest
end

-- Las que sigues, en el orden del juego
function QD.Read()
	local out, inZone = {}, ZoneTest()
	for i = 1, Num(Log("GetNumQuestWatches")) or 0 do
		local id = Num(Log("GetQuestIDForQuestWatchIndex", i))
		local quest = id and ReadOne(id, inZone)
		if quest then out[#out + 1] = quest end
	end
	return out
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
function QD.Sample(n)
	local nr = math.min(#READY, math.max(1, math.floor(n / 3.5)))
	local out = {}
	for i = 1, math.min(#ACTIVE, n - nr) do
		local a = ACTIVE[i]
		local quest = { id = -i, title = a[1], level = a[2], kind = a[3], zone = a[4], state = "active", objs = {} }
		for k = 5, #a do quest.objs[k - 4] = { text = a[k][1], have = a[k][2], need = a[k][3], done = a[k][2] >= a[k][3] } end
		out[i] = quest
	end
	for i = 1, nr do
		out[#out + 1] = { id = -100 - i, title = READY[i][1], level = 36, kind = "loot", zone = i == 1, state = "ready",
			place = READY[i][2], objs = { { text = "", have = 1, need = 1, done = true } } }
	end
	return out
end
