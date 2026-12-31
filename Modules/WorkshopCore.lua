-- Enso · Taller: la lógica (sin marcos ni llamadas al juego, se prueba offline)
--   · qué se desencanta y en qué orden
--   · cola de recetas, materiales que faltan y qué sacar del banco
--   · avisos: tope de habilidad, pendientes de la semana, reutilizaciones
-- Los datos los trae Workshop.lua; la ventana está en WorkshopUI.lua.

local _, ns = ...

local WK = {}
ns.WorkCore = WK

---------------------------------------------------------------------------
-- Desencantar
---------------------------------------------------------------------------
-- Motivo por el que una pieza no entra (nil = entra). o = opciones: quality
-- (calidad máxima, 2 de serie), level (nivel máximo, 0 = sin límite), bind
-- (ALL / BOUND / FREE), keepBetter (false = incluir posibles mejoras)
function WK.Check(it, o, skip)
	if it.protected or it.pinned then return "protected" end
	if it.set then return "set" end
	if it.locked then return "locked" end
	if (it.quality or 0) < 2 or it.quality > 4 then return "never" end
	if skip[it.guid] then return "skipped" end
	if it.quality > (o.quality or 2) then return "filter" end
	if (o.level or 0) > 0 and (it.level or 0) > o.level then return "filter" end
	if o.bind == "BOUND" and not it.bound or o.bind == "FREE" and it.bound then return "filter" end
	if it.better and o.keepBetter ~= false then return "better" end
end

-- → lista (peor calidad y menor nivel primero), { motivo = cuántas fuera }
function WK.List(items, o, skip)
	local list, out = {}, {}
	for _, it in ipairs(items) do
		local why = WK.Check(it, o, skip)
		if why then out[why] = (out[why] or 0) + 1 else list[#list + 1] = it end
	end
	table.sort(list, function(a, b)
		if a.quality ~= b.quality then return a.quality < b.quality end
		if a.level ~= b.level then return a.level < b.level end
		if a.name ~= b.name then return a.name < b.name end
		return a.bag * 100 + a.slot < b.bag * 100 + b.slot
	end)
	return list, out
end

-- Suma a acc lo que creció entre dos recuentos { id = cantidad }
function WK.Gains(before, after, acc)
	for id, n in pairs(after) do
		local d = n - (before[id] or 0)
		if d > 0 then acc[id] = (acc[id] or 0) + d end
	end
	return acc
end

---------------------------------------------------------------------------
-- Moler y prospectar: montones de los que sale al menos una tanda
---------------------------------------------------------------------------
-- recipe = { per = por tanda, items = { id = true } }; skip = { id = true }
function WK.Stacks(slots, recipe, skip)
	local list = {}
	local per = math.max(1, recipe.per or 1)
	for _, s in ipairs(slots) do
		if recipe.items[s.id] and not (skip[s.id] or s.protected or s.pinned or s.locked) and s.count >= per then
			s.casts = math.floor(s.count / per)
			list[#list + 1] = s
		end
	end
	return list
end

---------------------------------------------------------------------------
-- Cola de recetas: { { id, name, left, ... }, ... }
---------------------------------------------------------------------------
local MAX = 999

function WK.SetLeft(q, i, n)
	if q[i] then q[i].left = math.max(1, math.min(MAX, math.floor(n))) end
end

function WK.Add(q, recipe, n)
	for i, e in ipairs(q) do
		if e.id == recipe.id then return WK.SetLeft(q, i, e.left + n) end
	end
	q[#q + 1] = recipe
	WK.SetLeft(q, #q, n)
end

function WK.Move(q, i, dir)
	local j = i + dir
	if q[i] and q[j] then q[i], q[j] = q[j], q[i] end
end

-- Una fabricación terminada de esa receta. → true si estaba en la cola
function WK.Done(q, id)
	for i, e in ipairs(q) do
		if e.id == id then
			e.left = e.left - 1
			if e.left <= 0 then table.remove(q, i) end
			return true
		end
	end
	return false
end

---------------------------------------------------------------------------
-- Materiales. receta = { slots = { { ids, need, pick, index }, ... }, out, made }
-- ids = calidades del mismo material, de la más baja a la más alta
-- pick = hay que decirle al juego qué calidad se usa
---------------------------------------------------------------------------
-- Cuántas de n salen con lo que hay, y los componentes elegidos para CraftRecipe
function WK.Possible(r, n, have)
	local function best(slot, casts)
		local top, topN
		for _, id in ipairs(slot.ids) do
			local c = math.floor(have(id) / slot.need)
			if c >= casts then return id, c end
			if not topN or c > topN then top, topN = id, c end
		end
		return top, topN or 0
	end
	local can = n
	for _, s in ipairs(r.slots) do
		local c
		if s.pick then
			_, c = best(s, can)
		else
			c = 0
			for _, id in ipairs(s.ids) do c = c + have(id) end
			c = math.floor(c / s.need)
		end
		can = math.min(can, c)
	end
	local reagents = {}
	if can > 0 then
		for _, s in ipairs(r.slots) do
			if s.pick then
				reagents[#reagents + 1] = { reagent = { itemID = (best(s, can)) }, dataSlotIndex = s.index, quantity = s.need }
			end
		end
	end
	return can, reagents
end

-- Total de la cola: { { ids, need }, ... } en orden de aparición. Lo que
-- fabrica una entrada se descuenta en las siguientes.
function WK.Need(q, recipeOf)
	local list, byKey, made = {}, {}, {}
	for _, e in ipairs(q) do
		local r = recipeOf(e.id)
		for _, s in ipairs(r and r.slots or {}) do
			local need = s.need * e.left
			for _, id in ipairs(s.ids) do
				local use = math.min(made[id] or 0, need)
				if use > 0 then made[id], need = made[id] - use, need - use end
			end
			if need > 0 then
				local key = table.concat(s.ids, ":")
				local m = byKey[key]
				if not m then
					m = { ids = s.ids, need = 0 }
					byKey[key] = m
					list[#list + 1] = m
				end
				m.need = m.need + need
			end
		end
		if r and r.out then made[r.out] = (made[r.out] or 0) + (r.made or 1) * e.left end
	end
	return list
end

function WK.Missing(need, have)
	for _, m in ipairs(need) do
		m.have = 0
		for _, id in ipairs(m.ids) do m.have = m.have + have(id) end
		m.miss = math.max(0, m.need - m.have)
	end
	return need
end

-- Qué sacar del banco: { { bag, slot, id, count, whole }, ... }
function WK.Withdraw(need, slots)
	local moves = {}
	for _, m in ipairs(need) do
		local left = m.miss
		for _, id in ipairs(m.ids) do
			for _, s in ipairs(slots) do
				if left > 0 and s.id == id and not s.locked then
					local n = math.min(left, s.count)
					moves[#moves + 1] = { bag = s.bag, slot = s.slot, id = id, count = n, whole = n == s.count }
					left = left - n
				end
			end
		end
	end
	return moves
end

---------------------------------------------------------------------------
-- Avisos
---------------------------------------------------------------------------
-- WoW Forever: cada tope pide volver al entrenador. El nivel de personaje solo
-- se dice en las profesiones que fabrican (en recolección no está confirmado)
local RANKS = { [75] = { max = 150, level = 10 }, [150] = { max = 225, level = 20 }, [225] = { max = 300, level = 35 } }
local CRAFTS = { [171] = true, [164] = true, [333] = true, [202] = true, [165] = true, [197] = true }

function WK.NextRank(level, max, skillLine)
	local r = RANKS[max]
	if not r or level < max then return end
	return { max = r.max, level = CRAFTS[skillLine] and r.level or nil }
end

-- Midnight: conocimiento de cada semana, por profesión. Son las misiones ocultas
-- que se marcan al conseguirlo (foro de Blizzard «macros for midnight
-- professions» y guía de Method). quest = vale cualquiera de la lista.
local WEEKLY = {
	[171] = { quest = { 93690 }, treatise = 95127, treasure = { 93528, 93529 } }, -- alquimia
	[164] = { quest = { 93691 }, treatise = 95128, treasure = { 93530, 93531 } }, -- herrería
	[333] = { quest = { 93697, 93698, 93699 }, treatise = 95129, treasure = { 93532, 93533 }, samples = 95053 }, -- encantamiento
	[202] = { quest = { 93692 }, treatise = 95138, treasure = { 93534, 93535 } }, -- ingeniería
	[773] = { quest = { 93693 }, treatise = 95131, treasure = { 93536, 93537 } }, -- inscripción
	[755] = { quest = { 93694 }, treatise = 95133, treasure = { 93538, 93539 } }, -- joyería
	[165] = { quest = { 93695 }, treatise = 95134, treasure = { 93540, 93541 } }, -- peletería
	[197] = { quest = { 93696 }, treatise = 95137, treasure = { 93542, 93543 } }, -- sastrería
	[182] = { quest = { 93700, 93701, 93702, 93703, 93704 }, treatise = 95130, samples = 81430 }, -- herboristería
	[186] = { quest = { 93705, 93706, 93707, 93708, 93709 }, treatise = 95135, samples = 88678 }, -- minería
	[393] = { quest = { 93710, 93711, 93712, 93713, 93714 }, treatise = 95136, samples = 88529 }, -- desuello
}

-- → { quest, treatise, samples (true = pendiente), treasure = cuántos, count }
function WK.Weekly(skillLine, done)
	local w = WEEKLY[skillLine]
	if not w then return end
	local p = { quest = true, treatise = not done(w.treatise), samples = false, treasure = 0 }
	for _, id in ipairs(w.quest) do if done(id) then p.quest = false end end
	if w.samples then p.samples = not done(w.samples) end
	for _, id in ipairs(w.treasure or {}) do if not done(id) then p.treasure = p.treasure + 1 end end
	p.count = (p.quest and 1 or 0) + (p.treatise and 1 or 0) + (p.samples and 1 or 0) + p.treasure
	return p
end

-- chars[reino][nombre] = { class, cds = { [receta] = { name, at } } }
function WK.Cooldowns(chars, now)
	local rows = {}
	for realm, list in pairs(chars) do
		for char, e in pairs(list) do
			for id, cd in pairs(e.cds or {}) do
				local left = math.max(0, cd.at - now)
				rows[#rows + 1] = { id = id, name = cd.name, char = char, realm = realm, class = e.class, left = left, ready = left == 0, cd = cd }
			end
		end
	end
	table.sort(rows, function(a, b)
		if a.left ~= b.left then return a.left < b.left end
		if a.char ~= b.char then return a.char < b.char end
		return a.name < b.name
	end)
	return rows
end
