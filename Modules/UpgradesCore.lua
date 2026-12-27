-- Enso · Mejoras en la subasta: lógica pura (puntaje y comparación de piezas).
-- Sin marcos ni estado del juego, para probarla fuera de él. Implementación
-- propia de Enso. Los pesos de serie están en Data/StatWeights.lua.
local _, ns = ...
local L = ns.L

local C = {}
ns.UpCore = C

C.SLOTS = {
	INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CLOAK = { 15 },
	INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 },
	INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 },
	INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 },
	INVTYPE_WEAPON = { 16, 17 }, INVTYPE_WEAPONMAINHAND = { 16 }, INVTYPE_2HWEAPON = { 16 },
	INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 },
	INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 },
}

C.GROUP = {
	INVTYPE_HEAD = "head", INVTYPE_NECK = "neck", INVTYPE_SHOULDER = "shoulder", INVTYPE_CLOAK = "back",
	INVTYPE_CHEST = "chest", INVTYPE_ROBE = "chest", INVTYPE_WRIST = "wrist", INVTYPE_HAND = "hands",
	INVTYPE_WAIST = "waist", INVTYPE_LEGS = "legs", INVTYPE_FEET = "feet",
	INVTYPE_FINGER = "finger", INVTYPE_TRINKET = "trinket",
	INVTYPE_WEAPON = "weapon", INVTYPE_WEAPONMAINHAND = "weapon", INVTYPE_2HWEAPON = "weapon",
	INVTYPE_WEAPONOFFHAND = "weapon", INVTYPE_SHIELD = "weapon", INVTYPE_HOLDABLE = "weapon",
	INVTYPE_RANGED = "ranged", INVTYPE_RANGEDRIGHT = "ranged", INVTYPE_THROWN = "ranged", INVTYPE_RELIC = "ranged",
}

-- filtros por ranura, en orden
C.GROUPS = {
	{ key = "all", label = L["Todas"] },
	{ key = "head", label = L["Cabeza"] },
	{ key = "neck", label = L["Cuello"] },
	{ key = "shoulder", label = L["Hombros"] },
	{ key = "back", label = L["Espalda"] },
	{ key = "chest", label = L["Pecho"] },
	{ key = "wrist", label = L["Muñecas"] },
	{ key = "hands", label = L["Manos"] },
	{ key = "waist", label = L["Cintura"] },
	{ key = "legs", label = L["Piernas"] },
	{ key = "feet", label = L["Pies"] },
	{ key = "finger", label = L["Dedos"] },
	{ key = "trinket", label = L["Abalorios"] },
	{ key = "weapon", label = L["Armas"] },
	{ key = "ranged", label = L["A distancia"] },
}

-- índice del árbol con más puntos (empate: el primero); nil sin talentos
function C.ActiveTree(points)
	local best, most = nil, 0
	for i, n in ipairs(points or {}) do
		if n > most then best, most = i, n end
	end
	return best
end

-- Sin pesos personalizados devuelve la tabla de serie (no modificarla).
function C.WeightsFor(class, tree, custom)
	local W = ns.STAT_WEIGHTS
	local trees = W.trees[class]
	local base = W.arch[tree and trees and trees[tree] or W.general[class] or W.fallback]
	if not (custom and next(custom)) then return base end
	local w = {}
	for k, v in pairs(base) do w[k] = v end
	for k, v in pairs(custom) do w[k] = v end
	return w
end

local DPS = "ITEM_MOD_DAMAGE_PER_SECOND_SHORT"
local RANGED_DPS = { INVTYPE_RANGED = true, INVTYPE_RANGEDRIGHT = true, INVTYPE_THROWN = true }

function C.Score(stats, weights, equipLoc)
	local score = 0
	for k, v in pairs(stats or {}) do
		if k == DPS then k = RANGED_DPS[equipLoc] and "DPS_RANGED" or "DPS_MELEE" end
		score = score + v * (weights[k] or 0)
	end
	return score
end

local TWO_HAND = "INVTYPE_2HWEAPON"
-- piezas que solo van en la mano secundaria
local OFF_HAND = { INVTYPE_WEAPONOFFHAND = true, INVTYPE_SHIELD = true, INVTYPE_HOLDABLE = true }

-- cand = { equipLoc, score }; worn[slotId] = { score, sell, name, equipLoc };
-- opts = { total = puntaje del equipo puesto, dualWield, only = slotId para
-- comparar solo contra esa ranura (el otro dedo o abalorio) }.
-- Devuelve { gain (%; en puntos si total = 0), delta, from, to, replaced,
-- oldName, oldSell } o nil si no mejora o no se puede comparar.
function C.Compare(cand, worn, opts)
	local loc = cand.equipLoc
	local slots = C.SLOTS[loc]
	if not slots then return nil end
	local mh = worn[16]
	local twoHanded = mh and mh.equipLoc == TWO_HAND
	-- poner solo una mano secundaria obliga a quitarse el arma de dos manos
	if twoHanded and OFF_HAND[loc] then return nil end
	if loc == "INVTYPE_WEAPONOFFHAND" and not opts.dualWield then return nil end
	if loc == "INVTYPE_WEAPON" and (twoHanded or not opts.dualWield) then slots = { 16 } end

	if opts.only then
		local fits
		for _, id in ipairs(slots) do fits = fits or id == opts.only end
		if not fits then return nil end
		slots = { opts.only }
	end

	local slot, old, oldScore, oldName, oldSell
	if loc == TWO_HAND then
		local oh = worn[17]
		slot = 16
		oldScore = (mh and mh.score or 0) + (oh and oh.score or 0)
		oldName = mh and mh.name or oh and oh.name
		oldSell = (mh and mh.sell or 0) + (oh and oh.sell or 0)
	else
		-- la ranura más débil es la de mayor ganancia
		for _, id in ipairs(slots) do
			local score = worn[id] and worn[id].score or 0
			if not slot or score < oldScore then slot, oldScore = id, score end
		end
		old = worn[slot]
		oldName = old and old.name
		oldSell = old and old.sell or 0
	end

	local delta = cand.score - oldScore
	if delta <= 0 then return nil end
	local total = opts.total or 0
	return {
		gain = total > 0 and delta / total * 100 or delta,
		delta = delta, from = total, to = total + delta,
		replaced = slot, oldName = oldName, oldSell = oldSell,
	}
end

-- Cambios por estadística, de lo que más suma (peso × cambio) a lo que más resta.
function C.StatDiff(newStats, oldStats, weights)
	newStats, oldStats = newStats or {}, oldStats or {}
	local keys = {}
	for k in pairs(newStats) do keys[k] = true end
	for k in pairs(oldStats) do keys[k] = true end
	local diff, value = {}, {}
	for k in pairs(keys) do
		local delta = (newStats[k] or 0) - (oldStats[k] or 0)
		if delta ~= 0 then
			local w = weights[k]
			if k == DPS then w = math.max(weights.DPS_MELEE or 0, weights.DPS_RANGED or 0) end
			value[k] = delta * (w or 0)
			diff[#diff + 1] = { key = k, delta = delta }
		end
	end
	table.sort(diff, function(a, b)
		if value[a.key] ~= value[b.key] then return value[a.key] > value[b.key] end
		return a.key < b.key
	end)
	return diff
end

-- Líneas del tooltip { {text, r, g, b}, ... }: ¿alguna en rojo impide usar la
-- pieza? La de nivel requerido (levelPattern) va aparte: el nivel se juzga con
-- el nivel requerido, no aquí. Devuelve blocked, levelBlocked.
function C.RedLines(lines, levelPattern)
	local blocked, levelBlocked = false, false
	for _, line in ipairs(lines or {}) do
		local text, r, g, b = line[1], line[2] or 1, line[3] or 1, line[4] or 1
		if text and text ~= "" and r > 0.9 and g < 0.2 and b < 0.2 then
			if levelPattern and text:match(levelPattern) then
				levelBlocked = true
			else
				blocked = true
			end
		end
	end
	return blocked, levelBlocked
end

---------------------------------------------------------------------------
-- Dinero (todo en cobre), presupuesto, veredicto, orden y combinación
---------------------------------------------------------------------------
function C.Money(copper)
	local sign = copper < 0 and "-" or ""
	copper = math.floor(math.abs(copper))
	local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
	local gs, ss, cs = GOLD_AMOUNT_SYMBOL or "g", SILVER_AMOUNT_SYMBOL or "s", COPPER_AMOUNT_SYMBOL or "c"
	if g > 0 then return sign .. g .. gs .. (s > 0 and " " .. s .. ss or "") end
	if s > 0 then return sign .. s .. ss .. (c > 0 and " " .. c .. cs or "") end
	return sign .. c .. cs
end

-- list: hechizos sin aprender { cost, req }; suma los de nivel <= level + n
function C.TrainCost(list, level, n)
	local total = 0
	for _, spell in ipairs(list or {}) do
		if spell.req <= level + n then total = total + spell.cost end
	end
	return total
end

function C.Budget(money, trainCopper, mountOn, mountGold)
	local train = trainCopper or 0
	local mount = mountOn and (mountGold or 0) * 10000 or 0
	local reserve = train + mount
	return { money = money, train = train, mount = mount, reserve = reserve, avail = money - reserve }
end

-- costo real: precio menos lo que da el vendedor por la pieza reemplazada
function C.Net(price, oldSell)
	return math.max(0, price - (oldSell or 0))
end

-- % de mejora por cada oro
function C.PerGold(gain, net)
	if net <= 0 then return math.huge end
	return gain / (net / 10000)
end

local NEXT_LEVELS = 2

function C.Verdict(row, ctx)
	if not row.usable or row.gain <= 0 or row.gain < ctx.minGain then return nil end
	local req = row.req or 0
	if req > ctx.level then
		if ctx.nextLevels and req <= ctx.level + NEXT_LEVELS then return "LEVEL" end
		return nil
	end
	-- con ctx.money, además el precio entero tiene que caber en el oro que llevas
	-- (el neto puede caber y el precio no si la venta del viejo pasa la reserva)
	local fits = row.net <= ctx.avail and not (ctx.money and (row.price or 0) > ctx.money)
	return fits and "BUY" or "PRICEY"
end

local SORTS = { value = { "per", true }, gain = { "gain", true }, cheap = { "net", false } }

function C.Sort(rows, mode)
	local key, desc = unpack(SORTS[mode] or SORTS.value)
	table.sort(rows, function(a, b)
		if a[key] ~= b[key] then
			if desc then return a[key] > b[key] end
			return a[key] < b[key]
		end
		return (a.name or "") < (b.name or "")
	end)
end

-- Compare marca como reemplazada la ranura más débil, así que dos anillos pueden
-- decir 12: se agrupa por tipo (dedos, abalorios, manos), no por replaced.
local COMBO_GROUP = { [11] = "finger", [12] = "finger", [13] = "trinket", [14] = "trinket",
	[16] = "hands", [17] = "hands" }
local PAIRED = { finger = true, trinket = true }
-- tope de estados guardados; si se pasa, el resultado es aproximado
local MAX_STATES = 5000
local EPS = 1e-9 -- sumas de porcentajes: diferencias menores son la misma mejora

-- a hace innecesaria a b: al menos la misma mejora por no más dinero. En dedos
-- y abalorios también como segunda pieza (gain2/net2) y contra la misma ranura.
local function dominates(a, b, paired)
	if a.gain < b.gain or a.net > b.net then return false end
	if not paired then return true end
	if a.replaced ~= b.replaced then return false end
	if not (b.gain2 and b.gain2 > 0) then return true end
	return a.gain2 ~= nil and a.gain2 >= b.gain2 and (a.net2 or a.net) <= (b.net2 or b.net)
end

-- Quita las filas dominadas; en dedos y abalorios hacen falta dos dominadoras,
-- porque se pueden comprar dos.
local function prune(list, paired)
	table.sort(list, function(a, b)
		if a.gain ~= b.gain then return a.gain > b.gain end
		if a.net ~= b.net then return a.net < b.net end
		return (a.name or "") < (b.name or "")
	end)
	local kept, need = {}, paired and 2 or 1
	for _, row in ipairs(list) do
		local n = 0
		for _, other in ipairs(kept) do
			if dominates(other, row, paired) then n = n + 1 end
			if n == need then break end
		end
		if n < need then kept[#kept + 1] = row end
	end
	return kept
end

-- Lo que se puede comprar de un grupo: { rows, net, gain }.
local function comboOptions(group, lists)
	local options = {}
	local function add(net, gain, ...)
		options[#options + 1] = { rows = { ... }, net = net, gain = gain }
	end
	if group == "hands" then
		local main, off = prune(lists[16] or {}), prune(lists[17] or {})
		for _, row in ipairs(main) do add(row.net, row.gain, row) end
		for _, row in ipairs(off) do add(row.net, row.gain, row) end
		for _, row in ipairs(prune(lists.twoHand or {})) do add(row.net, row.gain, row) end
		for _, mh in ipairs(main) do
			for _, oh in ipairs(off) do add(mh.net + oh.net, mh.gain + oh.gain, mh, oh) end
		end
		return options
	end
	local paired = PAIRED[group]
	local list = prune(lists[group], paired)
	for i, a in ipairs(list) do
		add(a.net, a.gain, a)
		if paired then
			-- los dos órdenes: cuál va en cada ranura
			for j, b in ipairs(list) do
				if i ~= j then
					if a.replaced ~= b.replaced then
						if i < j then add(a.net + b.net, a.gain + b.gain, a, b) end
					elseif b.gain2 and b.gain2 > 0 then
						add(a.net + (b.net2 or b.net), a.gain + b.gain2, a, b)
					end
				end
			end
		end
	end
	return options
end

-- Une dos fronteras: la primera y la segunda desplazada por option. Ambas van
-- de menor a mayor neto y mejora; solo queda lo que mejora al pagar más.
local function merge(front, states, option, avail)
	local out, i, j, last = {}, 1, 1, -1
	while true do
		local a, b = front[i], states[j]
		local net = b and b.net + option.net
		if net and net > avail then b, net = nil, nil end
		if not (a or b) then break end
		local gain = b and b.gain + option.gain
		if a and (not b or a.net < net or (a.net == net and a.gain >= gain)) then
			if a.gain > last + EPS then
				out[#out + 1], last = a, a.gain
			end
			i = i + 1
		else
			if gain > last + EPS then
				out[#out + 1], last = { net = net, gain = gain, rows = option.rows, prev = b }, gain
			end
			j = j + 1
		end
	end
	return out
end

-- La combinación de más mejora que cabe en avail (a igual mejora, la más
-- barata), exacta en cobre: frontera de Pareto (neto, mejora) grupo a grupo.
-- Una fila de dedo o abalorio puede traer gain2/net2 (contra el otro puesto);
-- sin gain2 > 0 no puede ser la segunda pieza de la misma ranura.
-- Devuelve picks, totalNet, totalGain.
function C.BestCombo(rows, avail)
	if avail < 0 then return {}, 0, 0 end
	local groups, order = {}, {}
	for _, row in ipairs(rows) do
		local group = COMBO_GROUP[row.replaced] or row.replaced
		local key = group
		if row.twoHand then
			group, key = "hands", "twoHand"
		elseif group == "hands" then
			key = row.replaced
		end
		if not groups[group] then
			groups[group] = {}
			order[#order + 1] = group
		end
		local list = groups[group][key] or {}
		groups[group][key] = list
		list[#list + 1] = row
	end

	local states = { { net = 0, gain = 0 } }
	for _, group in ipairs(order) do
		local front = states
		for _, option in ipairs(comboOptions(group, groups[group])) do
			front = merge(front, states, option, avail)
			-- Demasiados estados: se quedan los de más mejora (aproximado).
			local extra = #front - MAX_STATES
			if extra > 0 then
				local trimmed = {}
				for k = extra + 1, #front do trimmed[#trimmed + 1] = front[k] end
				front = trimmed
			end
		end
		states = front
	end

	local node = states[#states]
	local net, gain, picks = node.net, node.gain, {}
	while node.rows do
		for _, row in ipairs(node.rows) do picks[#picks + 1] = row end
		node = node.prev
	end
	return picks, net, gain
end
