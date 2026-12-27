-- Enso · Mejoras en la subasta (solo WoW Forever): estado del personaje,
-- evaluación de cada pieza del escaneo y reserva del entrenador. La lógica
-- pura está en UpgradesCore.lua; el escaneo, en AuctionScan.lua. La ventana
-- va aparte. Implementación propia de Enso; nunca compra nada.
local _, ns = ...
local HUI = ns.HUI
local C = ns.UpCore
local L = ns.L

local UP = HUI:NewModule("Upgrades")

-- respaldo si falta la clave en EnsoDB (los mismos valores que Core.lua)
local SERIE = { enabled = true, tooltip = true, column = true, warn = true, autoOpen = true, scanOnOpen = true, nextLevels = false,
	minGain = 0.5, trainLevels = 2, mount = true, mountGold = 50 }

-- ranuras de equipo que se comparan (sin camisa ni tabardo)
local WORN_SLOTS = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18 }
-- la otra ranura del par (dedos y abalorios)
local OTHER = { [11] = 12, [12] = 11, [13] = 14, [14] = 13 }
local TWO_HAND = "INVTYPE_2HWEAPON"

local BATCH = 200 -- piezas evaluadas por cuadro
local RETRY = 1 -- segundos para agrupar GET_ITEM_INFO_RECEIVED
local MAX_RETRIES = 20 -- recalculados como mucho tras la primera pasada
local WARN_WAIT = 3 -- el aviso espera este silencio si aún faltan datos

local state -- caché de UP:State()
local usable = {} -- enlace -> { usable, levelOnly }; se borra con Invalidate
local levelUp -- nivel que trae PLAYER_LEVEL_UP (UnitLevel puede tardar)
local revision = 0 -- cambia con Invalidate (equipo, talentos, pesos)

function UP:Cfg(key)
	local db = HUI.db and HUI.db.upgrades
	local v = db and db[key]
	if v == nil then v = SERIE[key] end
	return v
end

function UP:Invalidate()
	revision = revision + 1
	state = nil
	usable = {}
end

local function itemID(link)
	return link and tonumber(link:match("item:(%d+)"))
end

local function request(link)
	local id = itemID(link)
	if id and C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
end
UP.Request = request

-- Forever (como Retail 11+) ya no tiene el GetItemInfo global: C_Item primero
local function itemInfo(item)
	local get = (C_Item and C_Item.GetItemInfo) or GetItemInfo
	if get and item then return get(item) end
end
UP.ItemInfo = itemInfo

local function stats(link)
	local get = (C_Item and C_Item.GetItemStats) or GetItemStats
	return get and get(link) or nil
end

-- Datos de cada objeto, apuntados en cuanto el juego los tiene. El juego
-- descarta los de objetos que nadie mira: con miles de piezas pedidas a la
-- vez, las primeras se perdían antes de llegar las últimas y las filas
-- aparecían y desaparecían. Un objeto no cambia: no se borran en la sesión.
local known = {}
local function info(link)
	local k = known[link]
	if k then return k end
	local name, _, quality, _, req, _, _, _, equipLoc, icon, sell = itemInfo(link)
	if not name then return nil end
	local s = stats(link)
	if not s then return nil end
	k = { name = name, quality = quality, req = req, equipLoc = equipLoc, icon = icon, sell = sell, stats = s }
	known[link] = k
	return k
end
UP.Info = info
function UP.ForgetInfo() known = {} end

-- puntos gastados en el árbol i: en el orden clásico (nombre, icono, puntos)
-- es el 3.º; en el moderno (id, nombre, descripción, icono, puntos), el 5.º
local function pointsSpent(i)
	local r = { GetTalentTabInfo(i) }
	if type(r[3]) == "number" then return r[3] end
	if type(r[5]) == "number" then return r[5] end
	return 0
end

-- nombre del árbol i (1.º en el orden clásico, 2.º en el moderno), o nil
function UP.TreeName(i)
	if not (i and GetTalentTabInfo) then return nil end
	local a, b = GetTalentTabInfo(i)
	if type(a) == "string" then return a end
	if type(b) == "string" then return b end
end

---------------------------------------------------------------------------
-- Estado del personaje
---------------------------------------------------------------------------
function UP:State()
	if state then return state end
	local _, class = UnitClass("player")
	local points = {}
	for i = 1, (GetNumTalentTabs and GetNumTalentTabs() or 0) do points[i] = pointsSpent(i) end
	local tree = C.ActiveTree(points)
	local custom = HUI.char and HUI.char.upWeights and HUI.char.upWeights[class .. ":" .. (tree or 0)]
	local weights = C.WeightsFor(class, tree, custom)

	local st = { level = math.max(UnitLevel("player") or 0, levelUp or 0), class = class, tree = tree,
		weights = weights, total = 0, worn = {}, dualWield = CanDualWield and CanDualWield() and true or false }
	for _, slot in ipairs(WORN_SLOTS) do
		local link = GetInventoryItemLink("player", slot)
		if link then
			local k = info(link)
			if k then
				local score = C.Score(k.stats, weights, k.equipLoc)
				st.worn[slot] = { score = score, sell = k.sell or 0, link = link, name = k.name,
					equipLoc = k.equipLoc, stats = k.stats }
				st.total = st.total + score
			else
				-- pieza puesta sin datos: nada se recomienda hasta que lleguen
				st.partial = true
				request(link)
			end
		end
	end
	if not st.partial then state = st end
	return st
end

-- orden fijo de las estadísticas en la página de configuración
local KEY_ORDER = {
	"ITEM_MOD_AGILITY_SHORT", "ITEM_MOD_STRENGTH_SHORT", "ITEM_MOD_INTELLECT_SHORT", "ITEM_MOD_SPIRIT_SHORT",
	"ITEM_MOD_STAMINA_SHORT", "ITEM_MOD_ATTACK_POWER_SHORT", "ITEM_MOD_RANGED_ATTACK_POWER_SHORT",
	"ITEM_MOD_SPELL_POWER_SHORT", "ITEM_MOD_SPELL_HEALING_DONE_SHORT", "ITEM_MOD_MANA_REGENERATION_SHORT",
	"ITEM_MOD_HIT_RATING_SHORT", "ITEM_MOD_CRIT_RATING_SHORT", "RESISTANCE0_NAME",
	"ITEM_MOD_DEFENSE_SKILL_RATING_SHORT", "ITEM_MOD_DODGE_RATING_SHORT", "ITEM_MOD_PARRY_RATING_SHORT",
	"ITEM_MOD_BLOCK_RATING_SHORT", "DPS_MELEE", "DPS_RANGED",
}

-- Estadísticas que se muestran para la clase y árbol del estado: las que
-- tienen peso de serie (aunque el jugador las haya puesto en 0).
function UP:WeightKeys(st)
	local series = C.WeightsFor(st.class, st.tree, nil)
	local keys = {}
	for _, key in ipairs(KEY_ORDER) do
		if (series[key] or 0) > 0 then keys[#keys + 1] = key end
	end
	return keys
end

---------------------------------------------------------------------------
-- ¿La puede usar? Líneas rojas del tooltip (tipo de armadura o arma, clase…)
---------------------------------------------------------------------------
local TIP = "EnsoUpgradesScanTip"
local tip, levelPattern

local function buildLevelPattern()
	local fmt = ITEM_MIN_LEVEL or "Requires Level %d"
	fmt = fmt:gsub("%%%d*%$?d", "\001")
	fmt = fmt:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
	return "^" .. fmt:gsub("\001", "(%%d+)") .. "$"
end

function UP:Usable(link)
	local hit = usable[link]
	if hit then return hit[1], hit[2] end
	if not tip then
		tip = CreateFrame("GameTooltip", TIP, nil, "GameTooltipTemplate")
		levelPattern = buildLevelPattern()
	end
	tip:SetOwner(WorldFrame, "ANCHOR_NONE")
	tip:ClearLines()
	tip:SetHyperlink(link)
	local lines = {}
	for i = 1, tip:NumLines() or 0 do
		for _, side in ipairs({ "TextLeft", "TextRight" }) do
			local fs = _G[TIP .. side .. i]
			local text = fs and fs:GetText()
			if text then
				local r, g, b = fs:GetTextColor()
				lines[#lines + 1] = { text, r, g, b }
			end
		end
	end
	tip:Hide()
	-- tooltip vacío: el juego aún no tiene (o ya olvidó) el objeto: nil, sin
	-- caché; quien pregunta lo cuenta como pieza sin datos y espera
	if #lines == 0 then return nil, false end
	local blocked, levelBlocked = C.RedLines(lines, levelPattern)
	local ok, levelOnly = not blocked, not blocked and levelBlocked
	usable[link] = { ok, levelOnly }
	return ok, levelOnly
end

---------------------------------------------------------------------------
-- Evaluar una pieza contra lo puesto
---------------------------------------------------------------------------
-- estadísticas de lo que se quita (dos manos: principal + secundaria)
local function oldStats(worn, slot, twoHand)
	if not twoHand then return worn[slot] and worn[slot].stats end
	local sum = {}
	for _, id in ipairs({ 16, 17 }) do
		for k, v in pairs(worn[id] and worn[id].stats or {}) do sum[k] = (sum[k] or 0) + v end
	end
	return sum
end

-- Devuelve res, o nil (y true si faltan datos del objeto o del equipo puesto).
-- Lo que ya se lleva puesto no es mejora (en un par se mediría contra la otra
-- ranura): por clave, que el enlace puede no ser idéntico. Así la pestaña, la
-- combinación, la columna y el tooltip coinciden.
function UP:Evaluate(link, st)
	if st.partial then return nil, true end
	local key = ns.UpScan.Key(link)
	-- la pieza del escaneo no trae variante: cualquier copia del objeto puesto cuenta
	local bare = tonumber(type(link) == "string" and link:match("^item:(%d+):0:0:0:0:0:0$"))
	for _, worn in pairs(st.worn) do
		if ns.UpScan.Key(worn.link) == key or (bare and ns.UpScan.ItemID(worn.link) == bare) then return nil end
	end
	local k = info(link)
	if not k then return nil, true end
	local name, quality, req, equipLoc, icon, s = k.name, k.quality, k.req, k.equipLoc, k.icon, k.stats
	if not C.SLOTS[equipLoc] then return nil end
	local cand = { equipLoc = equipLoc, score = C.Score(s, st.weights, equipLoc) }
	local cmp = C.Compare(cand, st.worn, { total = st.total, dualWield = st.dualWield })
	if not cmp then return nil end
	local ok, levelOnly = self:Usable(link)
	if ok == nil then return nil, true end
	local twoHand = equipLoc == TWO_HAND
	local res = {
		link = link, name = name, quality = quality, icon = icon, equipLoc = equipLoc,
		group = C.GROUP[equipLoc], req = req or 0,
		gain = cmp.gain, delta = cmp.delta, from = cmp.from, to = cmp.to,
		replaced = cmp.replaced, oldName = cmp.oldName, oldSell = cmp.oldSell,
		usable = ok, levelOnly = levelOnly, twoHand = twoHand,
		diff = C.StatDiff(s, oldStats(st.worn, cmp.replaced, twoHand), st.weights),
	}
	-- dedos y abalorios: también contra la otra ranura del par (BestCombo)
	local other = OTHER[cmp.replaced]
	if other then
		local c2 = C.Compare(cand, st.worn, { total = st.total, dualWield = st.dualWield, only = other })
		if c2 then res.gain2, res.oldSell2 = c2.gain, c2.oldSell end
	end
	return res
end

---------------------------------------------------------------------------
-- Presupuesto y entrenador
---------------------------------------------------------------------------
function UP:Budget()
	local level = self:State().level
	local n = self:Cfg("trainLevels")
	local tr = HUI.char and HUI.char.upTrainer
	local b = C.Budget(GetMoney(), tr and C.TrainCost(tr.list, level, n) or 0, self:Cfg("mount"), self:Cfg("mountGold"))
	b.trainFrom, b.trainTo, b.hasTrainer = level, level + n, tr ~= nil
	return b
end

local function filterOff(kind)
	local on = GetTrainerServiceTypeFilter(kind)
	return not on or on == 0
end

-- Solo entrenador de clase: lo aún no aprendido, con su costo y nivel. La
-- lista guardada solo se reemplaza con una lectura completa: nunca con la de
-- otro entrenador, con filtros de Blizzard que ocultan hechizos, con una
-- categoría plegada ni con una lista vacía.
function UP:ReadTrainer()
	if IsTradeskillTrainer and IsTradeskillTrainer() then return end
	if not (GetNumTrainerServices and HUI.char) then return end
	local count = GetNumTrainerServices() or 0
	if count == 0 then return end
	if GetTrainerServiceTypeFilter and (filterOff("available") or filterOff("unavailable")) then return end
	-- De clase: algún servicio es de un árbol de talentos del personaje.
	-- Sin GetTrainerServiceSkillLine no se puede saber: se acepta cualquiera
	-- que no sea de profesión (maestro de armas, montar o mascotas pisarían
	-- la lista).
	local trees, isClass
	if GetTrainerServiceSkillLine then
		trees = {}
		for i = 1, (GetNumTalentTabs and GetNumTalentTabs() or 0) do
			local name = UP.TreeName(i)
			if name then trees[name] = true end
		end
	else
		isClass = true
	end
	local list = {}
	for i = 1, count do
		local name, _, category, expanded = GetTrainerServiceInfo(i)
		if category == "header" then
			-- "header" es un título de categoría; plegada oculta sus hechizos
			if expanded == false or expanded == 0 then return end
		elseif name then
			if trees and trees[GetTrainerServiceSkillLine(i) or false] then isClass = true end
			if category ~= "used" then
				list[#list + 1] = { cost = GetTrainerServiceCost(i) or 0, req = GetTrainerServiceLevelReq(i) or 0 }
			end
		end
	end
	if not isClass then return end
	HUI.char.upTrainer = { t = time(), list = list }
end

---------------------------------------------------------------------------
-- Filas para la ventana: el escaneo evaluado, por partes
---------------------------------------------------------------------------
local STALL = 5 -- segundos sin avanzar: la pasada en marcha se da por muerta
-- pasada en marcha: { dones, sig = datos con que empezó, stale, seen = último avance }
local flying
local waiting -- { dones, pass, missing } de una recorrida a la que le faltaron datos
local retryQueued, infoSeen
local runPass

local function clock() return (GetTime or time)() end

-- un error no se traga en silencio, pero tampoco corta lo demás
local function report(err)
	local handler = geterrorhandler and geterrorhandler()
	if handler then handler(err) else print(err) end
end
UP.Report = report

-- Lo que cambia los veredictos: el escaneo, el disponible, los ajustes y el
-- personaje (revision).
local function signature()
	local data = ns.UpScan.Data()
	return table.concat({ tostring(data), tostring(data and data.t), tostring(ns.UpScan.gen),
		tostring(UP:Budget().avail), tostring(UP:Cfg("minGain")), tostring(UP:Cfg("nextLevels")), tostring(revision) }, "|")
end

local function retry()
	if retryQueued or not waiting then return end
	retryQueued = true
	C_Timer.After(RETRY, function()
		retryQueued = false
		local w = waiting
		waiting = nil
		if w then runPass(w.dones, w.pass, w.missing) end
	end)
end

local function answer(dones, rows, missing)
	for _, done in ipairs(dones) do
		local ok, err = pcall(done, rows, missing)
		if not ok then report(err) end
	end
end

-- Pasada nueva para estos dones, o se suman a la que ya corre.
local function start(dones)
	if flying then
		for _, done in ipairs(dones) do flying.dones[#flying.dones + 1] = done end
		if signature() ~= flying.sig then flying.stale = true end
		return
	end
	waiting = nil
	runPass(dones, 0)
end

-- Al terminar una pasada con faltantes: se espera a que lleguen datos si la
-- cuenta bajó (o es la primera) y no se pasó el tope de recalculados.
-- noCount: la cuenta no es real (equipo puesto a medias), así que la pasada
-- siguiente cuenta como primera. stale: alguien se sumó con otros datos;
-- se responde y se recalcula una vez para todos.
local function finish(dones, rows, missing, pass, before, noCount, stale)
	flying = nil
	if noCount then before = nil end
	if #dones > 0 and not stale and missing > 0 and pass < MAX_RETRIES and (not before or missing < before) then
		waiting = { dones = dones, pass = pass + 1, missing = not noCount and missing or nil }
		if infoSeen then retry() end
	end
	answer(dones, rows, missing)
	if stale then start(dones) end
end

-- Una pieza del escaneo evaluada; un error cuenta como pieza saltada.
local function evaluate(item, st, ctx)
	local res, lacking = UP:Evaluate(item.link, st)
	if res then
		res.price, res.lv, res.sfx = item.price, item.lv, item.sfx
		res.net = C.Net(item.price, res.oldSell)
		res.per = C.PerGold(res.gain, res.net)
		if res.gain2 then res.net2 = C.Net(item.price, res.oldSell2) end
		res.verdict = C.Verdict(res, ctx)
	end
	return res, lacking
end

-- Una pasada para todos los dones (los que se suman mientras corre, también).
function runPass(dones, pass, before)
	local data = ns.UpScan.Data()
	if not (data and data.items) then return answer(dones, {}, 0) end

	local list = {}
	for _, item in pairs(data.items) do list[#list + 1] = item end
	local st, budget = UP:State(), UP:Budget()
	local ctx = { level = st.level, avail = budget.avail, money = budget.money, minGain = UP:Cfg("minGain"),
		nextLevels = UP:Cfg("nextLevels") }
	local rows, missing, at = {}, 0, 0
	infoSeen = false
	-- equipo puesto sin datos (ya pedidos en State): nada que comparar aún
	if st.partial then return finish(dones, rows, #list, pass, before, true) end

	local me = { dones = dones, sig = signature(), seen = clock() }
	flying = me
	local reported
	local function step()
		if flying ~= me then return end -- se dio por muerta y otra tomó su lugar
		me.seen = clock()
		for i = at + 1, math.min(at + BATCH, #list) do
			local item = list[i]
			local ok, res, lacking = pcall(evaluate, item, st, ctx)
			if not ok then
				if not reported then reported = true report(res) end
			elseif res then
				if res.verdict then rows[#rows + 1] = res end
			elseif lacking then
				missing = missing + 1
				request(item.link)
			end
		end
		at = at + BATCH
		if at < #list then return C_Timer.After(0, step) end
		finish(dones, rows, missing, pass, before, nil, me.stale)
	end
	C_Timer.After(0, step)
end

-- done(rows, missing): missing = piezas aún sin datos (la ventana puede decir
-- «cargando…»). Se vuelve a llamar cada vez que llegan datos, agrupado y como
-- mucho una vez por segundo, mientras los faltantes bajen (hasta 10 veces).
-- Una llamada mientras corre una pasada se suma a ella (y a sus reintentos):
-- el aviso y la pestaña piden filas a la vez al abrir la subasta. Si se suma
-- con otros datos (escaneo, oro, montura, ajustes), al terminar se recalcula
-- para todos. Sin nada en marcha, arranca una pasada nueva y deja de esperar
-- a la anterior. Una pasada que no avanza en STALL segundos se abandona y sus
-- dones pasan a la nueva.
function UP:Rows(done)
	local dones = {}
	if flying and clock() - flying.seen > STALL then
		for _, d in ipairs(flying.dones) do dones[#dones + 1] = d end
		flying = nil
	end
	dones[#dones + 1] = done
	start(dones)
end

---------------------------------------------------------------------------
-- Tooltip
---------------------------------------------------------------------------
-- 12 · 12,3 · 0,25 · 0,033 (punto en inglés): los decimales que hacen falta
-- para que un valor pequeño no salga como 0, sin ceros de más
local function percent(n)
	local a = math.abs(n)
	local fmt = a >= 1 and "%.1f" or a >= 0.1 and "%.2f" or "%.3f"
	local s = string.format(fmt, n):gsub("0+$", ""):gsub("%.$", "")
	if s == "-0" then s = "0" end
	if ns.LANG ~= "en" then s = s:gsub("%.", ",") end
	return s
end
UP.Percent = percent

-- líneas { texto, r, g, b } para el objeto, o nil (tooltip como el de Blizzard)
function UP:TooltipLines(link)
	if not (link and self:Cfg("enabled") and self:Cfg("tooltip")) then return nil end
	local st = self:State()
	local res = self:Evaluate(link, st)
	if not res then return nil end
	-- la misma regla que la ventana; el precio aquí no cuenta
	local verdict = C.Verdict({ usable = res.usable, gain = res.gain, req = res.req, net = 0 },
		{ level = st.level, avail = 0, minGain = self:Cfg("minGain"), nextLevels = self:Cfg("nextLevels") })
	if not verdict then return nil end
	local text
	if verdict ~= "LEVEL" then
		text = string.format(L["Enso · mejora +%s%% (%s)"], percent(res.gain), _G[res.equipLoc] or res.equipLoc)
	else
		text = string.format(L["Enso · mejora +%s%% al nivel %d"], percent(res.gain), res.req)
	end
	local c = HUI.colors.accent
	local lines = { { text, c[1], c[2], c[3] } }
	local item = ns.UpScan.Lookup(link)
	if item then
		lines[2] = { string.format(L["En la subasta desde %s · neto %s"], C.Money(item.price),
			C.Money(C.Net(item.price, res.oldSell))), c[1], c[2], c[3] }
	end
	return lines
end

local function addLines(tt, data)
	local ok, _, link = pcall(tt.GetItem, tt)
	link = ok and link or data and data.hyperlink
	local lines = UP:TooltipLines(link)
	if not lines then return end
	tt:AddLine(" ")
	for _, l in ipairs(lines) do tt:AddLine(l[1], l[2], l[3], l[4]) end
	tt:Show()
end

function UP:HookTooltips()
	pcall(function()
		local wanted = { [GameTooltip] = true }
		if ItemRefTooltip then wanted[ItemRefTooltip] = true end
		if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum.TooltipDataType then
			TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt, data)
				if not wanted[tt] or tt:IsForbidden() then return end
				pcall(addLines, tt, data)
			end)
		else
			for tt in pairs(wanted) do
				tt:HookScript("OnTooltipSetItem", function(self) pcall(addLines, self) end)
			end
		end
	end)
end

---------------------------------------------------------------------------
-- Aviso al abrir la subasta: una línea por apertura
---------------------------------------------------------------------------
local visit, warned, calls = 0, false, 0 -- visit cambia al cerrar la subasta

function UP:WarnAH()
	if warned or not (self:Cfg("enabled") and self:Cfg("warn") and ns.UpScan.Data()) then return end
	local mine = visit
	self:Rows(function(rows, missing)
		if mine ~= visit or warned then return end
		calls = calls + 1
		local call, buy = calls, 0
		for _, r in ipairs(rows) do
			if r.verdict == "BUY" then buy = buy + 1 end
		end
		local function say()
			-- solo la última respuesta: una más nueva deja sin efecto a esta
			if mine ~= visit or warned or call ~= calls or buy == 0 then return end
			warned = true
			HUI:Print(string.format(L["Mejoras: %d caben en lo disponible."], buy))
		end
		-- con faltantes puede llegar otra respuesta; si no llega, vale esta
		if missing == 0 then say() else C_Timer.After(WARN_WAIT, say) end
	end)
end

---------------------------------------------------------------------------
-- /enso mejoras [escaneo|stats]
---------------------------------------------------------------------------
local function printScan()
	local data = ns.UpScan.Data()
	if not data then return HUI:Print(L["Todavía no hay escaneo de la subasta."]) end
	HUI:Print(string.format(L["Escaneo del %s · %d piezas"], date("%Y-%m-%d %H:%M", data.t), data.n))
	local keys = {}
	for key in pairs(data.items) do keys[#keys + 1] = key end
	table.sort(keys)
	for i = 1, math.min(3, #keys) do
		local item = data.items[keys[i]]
		-- se guarda el item string pelado: el enlace con color y nombre, si ya está
		local shown = select(2, itemInfo(item.link)) or item.link
		HUI:Print("  " .. keys[i] .. " · " .. shown .. " · " .. C.Money(item.price))
	end
end

-- claves reales de GetItemStats en este cliente
local function printStats()
	local ok, _, link = pcall(GameTooltip.GetItem, GameTooltip)
	if not (ok and link) then
		return HUI:Print(L["Pon el ratón sobre un objeto y repite el comando (una macro ayuda)."])
	end
	local s = stats(link) or {}
	local keys = {}
	for key in pairs(s) do keys[#keys + 1] = key end
	table.sort(keys)
	HUI:Print(link)
	for _, key in ipairs(keys) do HUI:Print("  " .. key .. " = " .. tostring(s[key])) end
end

-- Dónde se quedan las piezas del escaneo (para avisar de un problema)
local function printDiag()
	local data = ns.UpScan.Data()
	if not (data and data.items) then return HUI:Print(L["Todavía no hay escaneo de la subasta."]) end
	local st = UP:State()
	local n, better, lacking, other = 0, 0, 0, 0
	for _, item in pairs(data.items) do
		n = n + 1
		local ok, res, miss = pcall(UP.Evaluate, UP, item.link, st)
		if ok and res and res.usable then
			better = better + 1
		elseif ok and miss then
			lacking = lacking + 1
			request(item.link)
		else
			other = other + 1
		end
	end
	HUI:Print(string.format(L["Diagnóstico: %d piezas · %d mejoran · %d sin datos · %d no mejoran o no te sirven"], n, better, lacking, other))
	if st.partial then HUI:Print(L["Tu equipo puesto aún no tiene datos: nada se puede comparar todavía."]) end
end

function UP:Command(arg)
	if arg == "escaneo" then
		printScan()
	elseif arg == "diag" then
		printDiag()
	elseif arg == "stats" then
		printStats()
	elseif self.UI and self.UI.Show and AuctionHouseFrame and AuctionHouseFrame:IsShown() then
		self.UI.Show()
	else
		HUI:Print(L["Abre la casa de subastas para ver las mejoras."])
	end
end

---------------------------------------------------------------------------
-- Eventos
---------------------------------------------------------------------------
local function onEvent(_, event, arg1)
	if event == "GET_ITEM_INFO_RECEIVED" then
		infoSeen = true
		retry()
	elseif event == "AUCTION_HOUSE_SHOW" then
		UP:WarnAH()
	elseif event == "AUCTION_HOUSE_CLOSED" then
		visit, warned = visit + 1, false
		-- nadie espera ya filas: la pasada en marcha se corta (su paso ve que
		-- ya no es la de turno) y los reintentos se olvidan
		flying, waiting = nil, nil
	elseif event == "TRAINER_SHOW" or event == "TRAINER_UPDATE" then
		UP:ReadTrainer()
	else
		if event == "PLAYER_LEVEL_UP" then levelUp = tonumber(arg1) end
		UP:Invalidate()
	end
end

-- 2026-12-27: lo de niveles futuros pasa a apagado de serie; como los valores
-- de serie se guardan todos, se apaga una sola vez en lo ya guardado.
function UP:MigrateNext()
	local db = HUI.db.upgrades
	if type(db) == "table" and not db.nextOff then db.nextLevels, db.nextOff = false, true end
end

function UP:Enable()
	if not HUI.IS_FOREVER or self.frame then return end
	self:MigrateNext()
	ns.UpScan.Init()
	self.frame = CreateFrame("Frame")
	self.frame:SetScript("OnEvent", onEvent)
	HUI:SafeRegister(self.frame, "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP", "CHARACTER_POINTS_CHANGED",
		"SKILL_LINES_CHANGED", "TRAINER_SHOW", "TRAINER_UPDATE", "GET_ITEM_INFO_RECEIVED",
		"AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED")
	self:HookTooltips()
	HUI:RegisterCommand("mejoras", L["mejoras en la subasta (Forever)"], function(arg) UP:Command(arg) end)
end
