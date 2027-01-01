local T = ...
local stub, test, eq = T.stub, T.test, T.eq

---------------------------------------------------------------------------
-- Taller: la lógica (Modules/WorkshopCore.lua)
---------------------------------------------------------------------------
local function core()
	local ns = stub.new()
	stub.load("Modules/WorkshopCore.lua", ns)
	return ns.WorkCore
end
local function item(o)
	local it = { guid = "g" .. tostring(o.id or 1), id = 1, bag = 0, slot = 1, name = "Pieza", quality = 2, level = 20 }
	for k, v in pairs(o) do it[k] = v end
	return it
end
local function names(list)
	local t = {}
	for _, it in ipairs(list) do t[#t + 1] = it.name end
	return table.concat(t, " ")
end

test("taller: de serie solo verdes, de menor a mayor nivel", function()
	local WK = core()
	local list = WK.List({ item({ id = 1, name = "B", level = 30 }), item({ id = 2, name = "A", level = 10 }),
		item({ id = 3, name = "azul", quality = 3 }), item({ id = 4, name = "gris", quality = 0 }),
		item({ id = 5, name = "naranja", quality = 5 }) }, {}, {})
	eq(names(list), "A B", "lista")
end)
test("taller: nunca protegidos, fijados, de un conjunto, bloqueados ni mejoras", function()
	local WK = core()
	local list, out = WK.List({ item({ id = 1, protected = true }), item({ id = 2, pinned = true }), item({ id = 3, set = true }),
		item({ id = 4, better = true }), item({ id = 5, locked = true }), item({ id = 6, name = "sí" }) }, { quality = 4 }, {})
	eq(names(list), "sí", "lista")
	eq(out.protected, 2, "protegidos y fijados") eq(out.set, 1, "conjunto") eq(out.better, 1, "mejora")
	-- las mejoras se pueden incluir a propósito; lo protegido no
	list = WK.List({ item({ id = 4, name = "m", better = true }), item({ id = 1, protected = true }) }, { keepBetter = false }, {})
	eq(names(list), "m", "mejoras incluidas")
end)
test("taller: filtros de calidad, nivel y ligado; lo quitado a mano no vuelve", function()
	local WK = core()
	local all = { item({ id = 1, name = "v10", level = 10 }), item({ id = 2, name = "v40", level = 40, bound = true }),
		item({ id = 3, name = "a20", quality = 3, level = 20 }), item({ id = 4, name = "e20", quality = 4, level = 20 }) }
	eq(names(WK.List(all, { quality = 3 }, {})), "v10 v40 a20", "hasta raros")
	eq(names(WK.List(all, { quality = 4, level = 20 }, {})), "v10 a20 e20", "hasta nivel 20")
	eq(names(WK.List(all, { bind = "BOUND" }, {})), "v40", "solo ligados")
	eq(names(WK.List(all, { bind = "FREE" }, {})), "v10", "solo sin ligar")
	local list, out = WK.List(all, {}, { g1 = true })
	eq(names(list), "v40", "quitado") eq(out.skipped, 1, "cuenta de quitados")
end)
test("taller: lo obtenido se suma y lo gastado no resta", function()
	local WK = core()
	local acc = {}
	WK.Gains({ [10] = 5, [11] = 2 }, { [10] = 8, [11] = 1, [12] = 1 }, acc)
	WK.Gains({ [10] = 8 }, { [10] = 9 }, acc)
	eq(acc[10], 4, "polvo") eq(acc[11], nil, "gastado") eq(acc[12], 1, "nuevo")
end)

test("cola: añadir junta la misma receta; lo hecho descuenta y vacía", function()
	local WK = core()
	local q = {}
	WK.Add(q, { id = 7, name = "Venda" }, 20) WK.Add(q, { id = 8, name = "Poción" }, 10) WK.Add(q, { id = 7, name = "Venda" }, 5)
	eq(#q, 2, "dos entradas") eq(q[1].left, 25, "sumadas")
	WK.Done(q, 8) eq(q[2].left, 9, "una poción menos")
	WK.Done(q, 99) eq(#q, 2, "otra receta no toca la cola")
	for _ = 1, 9 do WK.Done(q, 8) end
	eq(#q, 1, "terminada fuera")
	WK.SetLeft(q, 1, 0) eq(q[1].left, 1, "mínimo una") WK.SetLeft(q, 1, 5000) eq(q[1].left, 999, "máximo")
end)
test("cola: subir y bajar", function()
	local WK = core()
	local q = {}
	for i = 1, 3 do WK.Add(q, { id = i, name = "r" .. i }, 1) end
	WK.Move(q, 3, -1) eq(names(q), "r1 r3 r2", "sube") WK.Move(q, 1, -1) eq(names(q), "r1 r3 r2", "ya es la primera")
end)

-- receta: slots = { { ids, cantidad, porCalidad } }, sale = objeto que hace, n = cuántos
local function recipe(slots, out, n)
	local r = { slots = {}, out = out, made = n or 1 }
	for i, s in ipairs(slots) do r.slots[i] = { ids = s[1], need = s[2], pick = s[3], index = i } end
	return r
end
local function haver(t) return function(id) return t[id] or 0 end end

test("materiales: cuántas salen y con qué calidad", function()
	local WK = core()
	local r = recipe({ { { 100 }, 2 }, { { 201, 202 }, 3, true } })
	eq((WK.Possible(r, 10, haver({ [100] = 7, [201] = 30 }))), 3, "limita el componente normal")
	local n, reagents = WK.Possible(r, 2, haver({ [100] = 10, [201] = 5, [202] = 60 }))
	eq(n, 2, "alcanza con la otra calidad")
	eq(#reagents, 1, "solo se elige lo que tiene calidades")
	eq(reagents[1].reagent.itemID, 202, "calidad") eq(reagents[1].quantity, 3, "por pieza") eq(reagents[1].dataSlotIndex, 2, "casilla")
	n, reagents = WK.Possible(r, 1, haver({ [100] = 10, [201] = 5, [202] = 60 }))
	eq(reagents[1].reagent.itemID, 201, "la más baja que alcance")
	eq((WK.Possible(r, 5, haver({}))), 0, "sin nada")
end)
test("materiales: la suma de la cola descuenta lo que la propia cola fabrica", function()
	local WK = core()
	local recipes = { [1] = recipe({ { { 50 }, 2 } }, 60), [2] = recipe({ { { 60 }, 3 }, { { 70 }, 1 } }, 80) }
	local q = {}
	WK.Add(q, { id = 1, name = "Rollo" }, 5) WK.Add(q, { id = 2, name = "Camisa" }, 2)
	local need = WK.Need(q, function(id) return recipes[id] end)
	eq(#need, 3, "tres materiales")
	local by = {}
	for _, m in ipairs(need) do by[m.ids[1]] = m.need end
	eq(by[50], 10, "tela") eq(by[60], 1, "6 rollos menos los 5 que salen") eq(by[70], 2, "hilo")
	WK.Missing(need, haver({ [50] = 4, [70] = 9 }))
	for _, m in ipairs(need) do by[m.ids[1]] = m.miss end
	eq(by[50], 6, "faltan 6") eq(by[70], 0, "sobra")
end)
test("materiales: sacar del banco solo lo que falta", function()
	local WK = core()
	local moves = WK.Withdraw({ { ids = { 50 }, miss = 6 }, { ids = { 70 }, miss = 0 } }, {
		{ bag = 5, slot = 1, id = 50, count = 4 }, { bag = 5, slot = 2, id = 70, count = 9 },
		{ bag = 5, slot = 3, id = 50, count = 20 }, { bag = 5, slot = 4, id = 50, count = 20 } })
	eq(#moves, 2, "dos movimientos")
	eq(moves[1].count, 4, "el montón entero") eq(moves[1].whole, true, "entero")
	eq(moves[2].count, 2, "el resto partido") eq(moves[2].whole, false, "partido")
end)
test("moler: montones que alcanzan, sin lo protegido ni lo quitado", function()
	local WK = core()
	local list = WK.Stacks({ { bag = 0, slot = 1, id = 5, count = 23 }, { bag = 0, slot = 2, id = 5, count = 4 },
		{ bag = 0, slot = 3, id = 6, count = 20 }, { bag = 0, slot = 4, id = 9, count = 20 }, { bag = 0, slot = 5, id = 8, count = 20, protected = true } },
		{ per = 5, items = { [5] = true, [6] = true, [8] = true } }, { [6] = true })
	eq(#list, 1, "solo uno") eq(list[1].casts, 4, "cuatro tandas de cinco")
end)

test("avisos: tope de habilidad en Forever", function()
	local WK = core()
	local r = WK.NextRank(75, 75, 171) eq(r.max, 150, "sube a 150") eq(r.level, 10, "nivel de personaje")
	r = WK.NextRank(225, 225, 164) eq(r.max, 300, "sube a 300") eq(r.level, 35, "nivel")
	eq(WK.NextRank(74, 75, 171), nil, "aún no") eq(WK.NextRank(300, 300, 171), nil, "ya es el máximo")
	eq(WK.NextRank(150, 150, 182).level, nil, "recolección: sin nivel que asegurar")
end)
test("avisos: lo pendiente de la semana", function()
	local WK = core()
	local done = { [95127] = true, [93528] = true }
	local p = WK.Weekly(171, function(id) return done[id] or false end)
	eq(p.treatise, false, "tratado hecho") eq(p.quest, true, "falta la misión") eq(p.treasure, 1, "falta un tesoro") eq(p.count, 2, "dos cosas")
	-- las de recolección tienen varias misiones posibles: vale cualquiera
	p = WK.Weekly(182, function(id) return id == 93703 end)
	eq(p.quest, false, "una de las cinco") eq(p.samples, true, "faltan muestras")
	eq(WK.Weekly(185, function() return false end), nil, "cocina no tiene")
end)
test("avisos: reutilizaciones de todos los personajes, las listas primero", function()
	local WK = core()
	local rows = WK.Cooldowns({ Reino = { Ana = { class = "MAGE", cds = { [1] = { name = "Transmutar", at = 500 }, [2] = { name = "Tela", at = 90 } } },
		Beto = { class = "ROGUE", cds = { [3] = { name = "Sal", at = 200 } } } } }, 100)
	eq(names(rows), "Tela Sal Transmutar", "orden") eq(rows[1].ready, true, "lista") eq(rows[2].left, 100, "falta") eq(rows[2].char, "Beto", "de quién")
end)

---------------------------------------------------------------------------
-- Taller: el botón y sus datos (Modules/Workshop.lua) con un juego de mentira
---------------------------------------------------------------------------
local function loadIn(env, ns, path)
	local chunk = assert(loadfile(stub.root .. path))
	setfenv(chunk, env)
	chunk("Enso", ns)
end
-- bags[bolsa][casilla] = { id, guid, q, n, set, bound, name }
local GEAR = { [1001] = true, [1002] = true, [1003] = true }
local function world(o)
	o = o or {}
	local G = { bags = o.bags or { [0] = {} }, combat = false, now = 100, server = 10000, crafts = {}, salvages = {}, opened = {}, said = {},
		line = nil, have = {}, cooldowns = {}, levels = {}, worn = {}, profs = {}, done = {}, looted = 0 }
	local env = setmetatable({}, { __index = _G })
	env._G = env
	env.CreateFrame = function(kind, name, parent)
		local f = stub.CreateFrame(kind, name, parent)
		if name then env[name] = f end
		return f
	end
	env.UIParent = stub.frame("Frame")
	env.InCombatLockdown = function() return G.combat end
	env.GetTime = function() return G.now end
	env.GetServerTime = function() return G.server end
	env.date = os.date
	env.GetRealmName, env.UnitName, env.UnitLevel = function() return "Reino" end, function() return "Ana" end, function() return o.level or 9 end
	env.IsPlayerSpell = function(id) return id == 13262 and o.enchanter ~= false end
	env.Enum = { BagIndex = { ReagentBag = 5 }, CraftingReagentType = { Basic = 1 }, TradeskillSlotDataType = { ModifiedReagent = 2 } }
	env.ItemLocation = { CreateFromBagAndSlot = function(_, b, s) return { b = b, s = s } end }
	local function At(b, s) return G.bags[b] and G.bags[b][s] end
	env.C_Container = {
		GetContainerNumSlots = function(b) return G.bags[b] and 8 or 0 end,
		GetContainerNumFreeSlots = function() return 1, 0 end,
		GetContainerItemInfo = function(b, s)
			local i = At(b, s)
			return i and { itemID = i.id, quality = i.q or 2, stackCount = i.n or 1, hyperlink = "[" .. (i.name or "x") .. "]", itemName = i.name or "x",
				isBound = i.bound, isLocked = i.lock } or nil
		end,
		GetContainerItemEquipmentSetInfo = function(b, s) return At(b, s).set or false end,
		PickupContainerItem = function(b, s) G.moves = (G.moves or "") .. b .. ":" .. s .. " " end,
		SplitContainerItem = function(b, s, n) G.moves = (G.moves or "") .. b .. ":" .. s .. "/" .. n .. " " end,
	}
	env.CursorHasItem = function() return false end
	env.C_Item = {
		GetItemInfoInstant = function(id) if GEAR[id] then return id, "", "", "INVTYPE_HEAD", 1, 4, 1 end return id, "", "", "", 1, 7, 12 end,
		GetItemGUID = function(l) return At(l.b, l.s) and At(l.b, l.s).guid end,
		GetCurrentItemLevel = function(l) return At(l.b, l.s).lv or 10 end,
		GetDetailedItemLevelInfo = function(link) return G.levels[link] end,
		GetItemCount = function(id) return G.have[id] or 0 end,
		GetItemNameByID = function(id) return "objeto" .. id end,
	}
	env.GetInventoryItemLink = function(_, inv) return G.worn[inv] end
	G.levels.casco, G.worn[1] = 50, "casco"
	env.C_TradeSkillUI = {
		IsTradeSkillReady = function() return G.line ~= nil end,
		GetBaseProfessionInfo = function() return { professionID = G.line } end,
		OpenTradeSkill = function(l) G.opened[#G.opened + 1] = l G.line = l end,
		CraftRecipe = function(...) G.crafts[#G.crafts + 1] = { ... } end,
		CraftSalvage = function(...) G.salvages[#G.salvages + 1] = { ... } end,
		GetRecipeInfo = function(id) return G.recipes and G.recipes[id] end,
		GetRecipeSchematic = function(id) return G.recipes and G.recipes[id] and G.recipes[id].schematic end,
		GetAllRecipeIDs = function() local t = {} for id in pairs(G.recipes or {}) do t[#t + 1] = id end return t end,
		GetSalvagableItemIDs = function(id) return G.recipes[id].items end,
		GetRecipeCooldown = function(id) return G.cooldowns[id] end,
	}
	env.C_QuestLog = { IsQuestFlaggedCompleted = function(id) return G.done[id] or false end }
	env.C_Timer = { After = function(_, fn) G.after = G.after or {} G.after[#G.after + 1] = fn end, NewTicker = function() end }
	env.GetNumLootItems = function() return 2 end
	env.LootSlot = function() G.looted = G.looted + 1 end
	env.SPELL_FAILED_CANT_BE_DISENCHANTED = "Item cannot be disenchanted"
	function G.fire() local t = G.after or {} G.after = nil for _, fn in ipairs(t) do fn() end end
	local ns, HUI = stub.new({ IS_FOREVER = o.forever, char = {} })
	HUI.modules = { Inventory = { IsProtected = function(_, id) return id == o.protect end, IsPinned = function() return false end },
		Professions = { Scan = function() return G.profs end } }
	function HUI:NewModule(n) local m = {} self.modules[n] = m return m end
	function HUI:Print(t) G.said[#G.said + 1] = t end
	function HUI:Sound() end
	function HUI:RegisterCommand(n, _, fn) G.cmd = fn end
	function HUI:SafeRegister(f, ...) for i = 1, select("#", ...) do f:RegisterEvent((select(i, ...))) end end
	function HUI:UnitClassToken() return "MAGE" end
	ns.UpCore = { SLOTS = { INVTYPE_HEAD = { 1 } } }
	loadIn(env, ns, "Modules/WorkshopCore.lua")
	loadIn(env, ns, "Modules/Workshop.lua")
	local WS = ns.Workshop
	if o.look then
		-- la ventana de verdad, con las piezas de Config.lua
		env.UIParent:SetSize(1920, 1080)
		env.UISpecialFrames, env.StaticPopupDialogs, env.tinsert = {}, {}, table.insert
		env.GameTooltip = stub.frame("Frame")
		env.IsShiftKeyDown = function() return G.shift end
		env.GetBindingKey = function() return G.key end
		env.SetOverrideBindingClick = function(_, _, k) G.wheel = (G.wheel or "") .. k .. " " end
		env.ClearOverrideBindings = function() G.wheel = nil end
		HUI.isAlegre, HUI.isMinimal, HUI.noCodes, HUI.moduleOrder, HUI.commands = o.look == "POP", o.look == "ZEN", true, {}, {}
		HUI.colors = setmetatable({}, { __index = function(t, k) local c = { 0.5, 0.5, 0.5, 1 } t[k] = c return c end })
		HUI.media = { white = "w", path = "P\\", font = "f", fontBold = "fb" }
		function HUI:CreateText(p, size) local t = p:CreateFontString() t:SetFont("f", size or 9, "") return t end
		function HUI:CreateBackground(f, c) f.huiBg = f:CreateTexture() f.huiBg:SetVertexColor(unpack(c or { 0, 0, 0, 1 })) return f.huiBg end
		function HUI:CreateBorder(f) f.huiBorder = { f:CreateTexture() } end
		function HUI:CreateLED(p) return p:CreateTexture() end
		function HUI:ShowLabel(t) return t end
		function HUI:FS(n) return n end
		setmetatable(HUI, { __index = function(_, k) if type(k) == "string" and k:match("^%u%l") then return function() end end end })
		loadIn(env, ns, "Modules/Config.lua")
		loadIn(env, ns, "Modules/WorkshopUI.lua")
	else
		function WS:Build() self.frame = stub.frame("Frame") self.frame:Hide() end
	end
	WS:Enable()
	G.env, G.HUI, G.WS, G.b = env, HUI, WS, WS.button
	-- una pulsación completa; devuelve lo que haría el botón seguro
	function G.press()
		G.now = G.now + 1
		G.b.scripts.PreClick()
		local t = G.b:GetAttribute("type")
		local r = t and (t .. " " .. G.b:GetAttribute("spell") .. " " .. G.b:GetAttribute("target-bag") .. ":" .. G.b:GetAttribute("target-slot")) or nil
		G.b.scripts.PostClick()
		return r
	end
	function G.event(...) WS.OnEvent(nil, ...) end
	return WS, G
end
local function two()
	return { [0] = { [1] = { id = 1001, guid = "a", name = "Uno", lv = 10 }, [3] = { id = 1002, guid = "b", name = "Dos", lv = 20 } } }
end

test("taller: la primera pulsación solo abre; la siguiente desencanta la primera", function()
	local WS, G = world({ bags = two() })
	eq(G.press(), nil, "abrir no lanza nada") eq(WS:IsOpen(), true, "abierta")
	eq(G.press(), "spell 13262 0:1", "pieza de menor nivel")
end)
test("taller: al irse la pieza se prepara la siguiente", function()
	local WS, G = world({ bags = two() })
	WS:Open("dis")
	G.press()
	G.event("UNIT_SPELLCAST_START", "player", "c", 13262)
	eq(G.press(), nil, "lanzando: no repite")
	G.event("UNIT_SPELLCAST_SUCCEEDED", "player", "c", 13262) G.event("UNIT_SPELLCAST_STOP", "player", "c", 13262)
	eq(G.press(), nil, "aún con el botín")
	G.event("LOOT_OPENED") eq(G.looted, 2, "recoge el botín")
	G.bags[0][1] = nil
	G.bags[0][2] = { id = 500, guid = "p", name = "Polvo", n = 3 }
	G.event("BAG_UPDATE_DELAYED")
	eq(WS.gains[500], 3, "lo obtenido")
	eq(G.press(), "spell 13262 0:3", "la siguiente")
	G.event("LOOT_OPENED") eq(G.looted, 2, "otro botín no se toca")
end)
test("taller: si en la casilla hay otra pieza, no pasa nada", function()
	local WS, G = world({ bags = two() })
	WS:Open("dis")
	G.bags[0][1] = { id = 1003, guid = "z", name = "Épica", q = 4 }
	eq(G.press(), nil, "nada") eq(WS.armed.guid, "b", "lista rehecha")
	G.bags[0][3] = nil
	G.event("BAG_UPDATE", 0) eq(G.b:GetAttribute("type"), nil, "sin acción en cuanto cambia")
end)
test("taller: en combate queda cerrado y sin acción, y vuelve después", function()
	local WS, G = world({ bags = two() })
	WS:Open("dis")
	G.event("PLAYER_REGEN_DISABLED")
	eq(G.b:GetAttribute("type"), nil, "sin acción") eq(WS:IsOpen(), false, "cerrada")
	G.combat = true
	eq(G.press(), nil, "nada en combate") eq(WS:IsOpen(), false, "no se abre")
	G.combat = false
	G.event("PLAYER_REGEN_ENABLED") eq(WS:IsOpen(), true, "vuelve")
end)
test("taller: con el vendedor o el banco abiertos no hace nada", function()
	local WS, G = world({ bags = two() })
	WS:Open("dis")
	G.HUI.Vendor = { open = true } eq(G.press(), nil, "vendedor")
	G.HUI.Vendor.open = false
	G.event("BANKFRAME_OPENED") eq(G.press(), nil, "banco")
	G.event("BANKFRAME_CLOSED") eq(G.press(), "spell 13262 0:1", "cerrado: sigue")
end)
test("taller: protegidos, conjuntos y mejor equipo quedan fuera", function()
	local bags = two()
	bags[0][5] = { id = 1003, guid = "c", name = "Tres", lv = 90 }
	bags[0][3].set = true
	local WS = world({ bags = bags, protect = 1001 })
	WS:Open("dis")
	eq(#WS.items, 0, "lista vacía") eq(WS.out.better, 1, "nivel 90 contra 50") eq(WS.out.set, 1, "conjunto") eq(WS.out.protected, 1, "protegida")
	eq(WS.armed, nil, "sin acción")
end)
test("taller: lo que no se puede desencantar sale de la lista", function()
	local WS, G = world({ bags = two() })
	WS:Open("dis")
	G.press()
	G.event("UI_ERROR_MESSAGE", 1, "Item cannot be disenchanted")
	eq(#WS.items, 1, "queda una") eq(WS.armed.guid, "b", "la otra")
	G.press() G.event("UI_ERROR_MESSAGE", 1, "Interrupted")
	eq(#WS.items, 1, "otro error no la quita") eq(WS.status, "Interrupted", "se dice")
end)
test("taller: sin la profesión no apunta a nada", function()
	local WS, G = world({ bags = two(), enchanter = false })
	WS:Open("dis") eq(G.press(), nil, "nada")
end)

test("taller: sin pestaña pedida, quien no desencanta va a la cola; un lanzamiento a medias no lo bloquea", function()
	local WS = world({ enchanter = false })
	WS:Open() eq(WS.tab, "queue", "sin encantamiento")
	local W2, G = world({ bags = two() })
	G.event("UNIT_SPELLCAST_START", "player", "c", 1)
	W2:Open() eq(W2.tab, "dis", "encantador") eq(G.press(), "spell 13262 0:1", "al abrir se empieza de cero")
end)

local function potion(G)
	G.recipes = { [77] = { name = "Poción", learned = true, icon = 1, schematic = { quantityMin = 1, quantityMax = 1, outputItemID = 900, reagentSlotSchematics = {
		{ reagentType = 1, required = true, quantityRequired = 2, dataSlotIndex = 1, dataSlotType = 1, reagents = { { itemID = 50 } } },
		{ reagentType = 1, required = true, quantityRequired = 1, dataSlotIndex = 2, dataSlotType = 2, reagents = { { itemID = 60 }, { itemID = 61 } } },
		{ reagentType = 0, required = false, quantityRequired = 1, dataSlotIndex = 3, dataSlotType = 2, reagents = { { itemID = 70 } } } } } },
		[78] = { name = "Encantar guantes", learned = true, isEnchantingRecipe = true } }
end
test("cola: abre la profesión, lanza la serie y descuenta lo hecho", function()
	local WS, G = world({})
	potion(G)
	G.line = 171
	eq(WS:Enqueue(77, 5), true, "a la cola") eq(WS:Enqueue(78, 1), false, "encantamientos no")
	G.line = nil
	G.have = { [50] = 6, [61] = 10 }
	WS:Open("queue")
	eq(G.press(), nil, "el botón seguro no lanza nada")
	eq(G.opened[1], 171, "abre alquimia") eq(#G.crafts, 0, "aún no fabrica")
	G.press()
	eq(G.crafts[1][1], 77, "receta") eq(G.crafts[1][2], 3, "las que alcanzan")
	eq(#G.crafts[1][3], 1, "solo la calidad elegida") eq(G.crafts[1][3][1].reagent.itemID, 61, "la que hay")
	G.event("UNIT_SPELLCAST_SUCCEEDED", "player", "c", 77)
	eq(WS.Char().queue[1].left, 4, "una menos")
end)
test("moler: un montón entero por pulsación", function()
	local WS, G = world({ bags = { [0] = { [2] = { id = 40, guid = "h", name = "Hierba", n = 23 } } } })
	G.recipes = { [300] = { name = "Moler", learned = true, isSalvageRecipe = true, items = { 40, 41 }, schematic = { quantityMin = 1, quantityMax = 5 } } }
	G.line = 773
	WS:LearnRecipes()
	WS:Open("mill")
	eq(G.press(), nil, "nada por el botón seguro")
	eq(G.salvages[1][1], 300, "receta") eq(G.salvages[1][2], 4, "tandas") eq(G.salvages[1][3].s, 2, "casilla")
end)
test("materiales: en Forever saca del banco lo que falta", function()
	local WS, G = world({ forever = true, bags = { [0] = {}, [6] = { [1] = { id = 50, guid = "x", n = 20 } } } })
	potion(G)
	G.HUI.BANK_BAGS = { char = { 6 } }
	G.line = 171
	WS:Enqueue(77, 3)
	WS:Open("queue")
	WS:Withdraw() eq(G.moves, nil, "banco cerrado")
	G.event("BANKFRAME_OPENED")
	WS:Withdraw() eq(G.moves, "6:1/6 0:1 ", "seis a la primera casilla libre")
end)
test("avisos: reutilización guardada y dicha una sola vez", function()
	local WS, G = world({})
	G.recipes = { [90] = { name = "Transmutar", learned = true } }
	G.line, G.cooldowns[90] = 171, 80000
	WS:LearnRecipes()
	eq(G.HUI.db.workshop.chars.Reino.Ana.cds[90].at, 90000, "cuándo")
	WS:Tell() eq(#G.said, 0, "aún no")
	G.server = 95000
	WS:Tell() WS:Tell() eq(#G.said, 1, "una vez")
end)
test("avisos: tope de habilidad en Forever, una vez", function()
	local WS, G = world({ forever = true })
	G.profs = { { name = "Alquimia", skillLine = 171, level = 75, max = 75 } }
	eq(#WS:Notices(), 1, "aviso")
	WS:Tell() WS:Tell() eq(#G.said, 1, "una vez")
	G.HUI.db.workshop.notify = false
	G.profs[1].level, G.profs[1].max = 150, 150
	WS:Tell() eq(#G.said, 1, "apagado")
end)

---------------------------------------------------------------------------
-- La ventana de verdad, en los dos estilos
---------------------------------------------------------------------------
local function strict(fn)
	stub.strictFont = true
	local ok, err = pcall(fn)
	stub.strictFont = nil
	if not ok then error(err, 0) end
end
test("ventana: lista, quitar una pieza, botón y rueda", function()
	strict(function()
		for _, look in ipairs({ "POP", "ZEN" }) do
			local WS, G = world({ bags = two(), look = look })
			G.press()
			local rows = WS.pages.dis.list.rows
			eq(WS.frame.shown, true, "abierta") eq(WS.button.shown, true, "con su botón")
			eq(rows[1].name.text, "Uno", "primera") eq(rows[2].name.text, "Dos", "segunda") eq(rows[3].shown, false, "nada más")
			eq(WS.button.sub.text, "Uno", "el botón dice cuál")
			rows[1].x.scripts.OnClick(rows[1].x)
			eq(rows[1].name.text, "Dos", "quitada") eq(WS.armed.guid, "b", "apunta a la otra")
			WS.button.scripts.OnEnter(WS.button) eq(G.wheel, "MOUSEWHEELUP MOUSEWHEELDOWN ", "rueda encima")
			WS.button.scripts.OnLeave(WS.button) eq(G.wheel, nil, "fuera, la rueda vuelve a la cámara")
			WS:SetTab("notes") eq(WS.button.shown, false, "avisos: sin botón")
			WS.frame:Hide() WS.frame.scripts.OnHide(WS.frame) eq(WS.button.shown, false, "cerrada: sin botón")
		end
	end)
end)
test("ventana: cola con materiales, cantidades y recetas de la ventana de profesión", function()
	strict(function()
		local WS, G = world({ look = "POP", forever = true })
		potion(G)
		G.line, G.have = 171, { [50] = 1 }
		G.env.ProfessionsFrame = stub.frame("Frame")
		G.env.ProfessionsFrame.CraftingPage = { SchematicForm = { GetRecipeInfo = function() return { recipeID = 77, name = "Poción" } end },
			CreateMultipleInputBox = { GetValue = function() return 3 end } }
		G.event("TRADE_SKILL_SHOW")
		local kids = G.env.ProfessionsFrame.children
		eq(#kids, 2, "dos botones debajo")
		kids[2].scripts.OnClick(kids[2])
		eq(WS.Char().queue[1].left, 3, "con la cantidad escrita")
		WS:Open("queue")
		local r = WS.pages.queue.list.rows[1]
		eq(r.name.text, "Poción", "en la lista") eq(r.info.text, "0 de 3", "sin materiales")
		eq(WS.pages.queue.mats.rows[1].info.text, "1/6", "lo que falta primero")
		G.HUI.modules.Stock = { Lookup = function(_, id) return id == 50 and { { label = "Ana", me = true, total = 9, parts = { { "Bolsa", 1 }, { "Banco", 8 } } }, { label = "Beto", total = 4, parts = {} } } or {} end }
		WS:Refresh() eq(WS.pages.queue.mats.rows[1].where.text, "Banco 8 · Beto 4", "dónde hay")
	end)
end)
test("ventana: avisos y otros personajes", function()
	strict(function()
		local WS, G = world({ look = "ZEN" })
		G.HUI.db.workshop = { chars = { Reino = { Beto = { class = "ROGUE", cds = { [9] = { name = "Transmutar", at = 13600 } },
			conc = { [171] = { name = "Alquimia", have = 900, max = 1000, at = 9000, rate = 1 } } } } } }
		WS:Open("notes")
		local rows = WS.pages.notes.list.rows
		eq(rows[1].name.text, "Transmutar", "reutilización") eq(rows[1].info.text, "1 h 0 min", "cuánto falta")
		eq(rows[2].info.text, "1000/1000", "concentración recargada")
		rows[1].x.scripts.OnClick(rows[1].x) eq(rows[1].info.text, "1000/1000", "olvidada")
	end)
end)
test("taller: el martillo abre, cambia de pestaña y cierra", function()
	local WS = world({})
	WS:Toggle("queue")
	eq(WS:IsOpen(), true, "abre") eq(WS.tab, "queue", "en la cola")
	WS:Toggle("notes")
	eq(WS:IsOpen(), true, "otra pestaña: no cierra") eq(WS.tab, "notes", "cambia")
	WS:Toggle()
	eq(WS:IsOpen(), false, "otra vez: cierra")
end)
