local T = ...
local stub, test, eq = T.stub, T.test, T.eq

---------------------------------------------------------------------------
-- Data/StatWeights.lua y Modules/UpgradesCore.lua de verdad en un entorno
-- propio (lógica pura: sin marcos ni API del juego).
---------------------------------------------------------------------------
local env = setmetatable({}, { __index = _G })
env._G = env
env.GOLD_AMOUNT_SYMBOL, env.SILVER_AMOUNT_SYMBOL, env.COPPER_AMOUNT_SYMBOL = "o", "p", "c"

local ns = { L = setmetatable({}, { __index = function(_, k) return k end }) }
for _, path in ipairs({ "Data/StatWeights.lua", "Modules/UpgradesCore.lua" }) do
	local chunk = assert(loadfile(stub.root .. path))
	setfenv(chunk, env)
	chunk("Enso", ns)
end
local C = ns.UpCore

test("mejoras: árbol activo = el de más puntos; sin puntos = nil", function()
	eq(C.ActiveTree({ 0, 11, 3 }), 2, "más puntos")
	eq(C.ActiveTree({ 0, 0, 0 }), nil, "sin talentos")
	eq(C.ActiveTree({ 5, 5, 0 }), 1, "empate: el primero")
end)
test("mejoras: pesos por clase/árbol, generales sin árbol, personalizados encima", function()
	local W = ns.STAT_WEIGHTS
	eq(C.WeightsFor("ROGUE", 2, nil), W.arch[W.trees.ROGUE[2]], "árbol")
	eq(C.WeightsFor("ROGUE", nil, nil), W.arch[W.general.ROGUE], "general")
	eq(C.WeightsFor("NOEXISTE", nil, nil), W.arch[W.fallback], "clase desconocida")
	local w = C.WeightsFor("ROGUE", 2, { ITEM_MOD_STAMINA_SHORT = 2 })
	eq(w.ITEM_MOD_STAMINA_SHORT, 2, "personalizado")
	eq(w.ITEM_MOD_AGILITY_SHORT, W.arch[W.trees.ROGUE[2]].ITEM_MOD_AGILITY_SHORT, "el resto, de serie")
	eq(W.arch[W.trees.ROGUE[2]].ITEM_MOD_STAMINA_SHORT, 0.3, "no toca los de serie")
end)
test("mejoras: puntaje = suma de estadística × peso; DPS según ranura; claves desconocidas no suman", function()
	local w = { ITEM_MOD_AGILITY_SHORT = 1, ITEM_MOD_STAMINA_SHORT = 0.5, DPS_MELEE = 2, DPS_RANGED = 1 }
	eq(C.Score({ ITEM_MOD_AGILITY_SHORT = 6, ITEM_MOD_STAMINA_SHORT = 4, RARO = 99 }, w, "INVTYPE_CHEST"), 8, "pecho")
	eq(C.Score({ ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 10 }, w, "INVTYPE_WEAPON"), 20, "cuerpo a cuerpo")
	eq(C.Score({ ITEM_MOD_DAMAGE_PER_SECOND_SHORT = 10 }, w, "INVTYPE_RANGED"), 10, "a distancia")
	eq(C.Score(nil, w, "INVTYPE_CHEST"), 0, "sin estadísticas")
end)
test("mejoras: comparar pecho, anillo contra el más débil, ranura vacía", function()
	local worn = { [5] = { score = 10, sell = 120, name = "Viejo", equipLoc = "INVTYPE_CHEST" },
		[11] = { score = 6, sell = 0, name = "A" }, [12] = { score = 4, sell = 0, name = "B" } }
	local r = C.Compare({ equipLoc = "INVTYPE_CHEST", score = 15 }, worn, { total = 50 })
	eq(r.delta, 5, "delta") eq(r.gain, 10, "5/50") eq(r.replaced, 5, "ranura") eq(r.oldSell, 120, "venta del viejo")
	eq(r.from, 50, "antes") eq(r.to, 55, "después")
	eq(C.Compare({ equipLoc = "INVTYPE_FINGER", score = 7 }, worn, { total = 50 }).replaced, 12, "el más débil")
	local e = C.Compare({ equipLoc = "INVTYPE_HEAD", score = 3 }, worn, { total = 50 })
	eq(e.delta, 3, "vacía") eq(e.oldName, nil, "sin pieza")
	eq(C.Compare({ equipLoc = "INVTYPE_CHEST", score = 9 }, worn, { total = 50 }), nil, "peor = nil")
	eq(C.Compare({ equipLoc = "INVTYPE_TABARD", score = 99 }, worn, { total = 50 }), nil, "no se evalúa")
end)
test("mejoras: armas — dos manos contra MP+MS; con dos manos puesta no se sugiere mano izquierda", function()
	local w1 = { [16] = { score = 8, equipLoc = "INVTYPE_WEAPON" }, [17] = { score = 5, equipLoc = "INVTYPE_SHIELD" } }
	eq(C.Compare({ equipLoc = "INVTYPE_2HWEAPON", score = 12 }, w1, { total = 40 }), nil, "12 < 8+5")
	eq(C.Compare({ equipLoc = "INVTYPE_2HWEAPON", score = 14 }, w1, { total = 40 }).delta, 1, "14 − 13")
	local w2 = { [16] = { score = 12, equipLoc = "INVTYPE_2HWEAPON" } }
	eq(C.Compare({ equipLoc = "INVTYPE_SHIELD", score = 30 }, w2, { total = 40 }), nil, "escudo con 2M puesta")
	eq(C.Compare({ equipLoc = "INVTYPE_HOLDABLE", score = 30 }, w2, { total = 40 }), nil, "mano izq. con 2M puesta")
	eq(C.Compare({ equipLoc = "INVTYPE_WEAPONOFFHAND", score = 30 }, w2, { total = 40, dualWield = true }), nil, "secundaria con 2M puesta")
	eq(C.Compare({ equipLoc = "INVTYPE_WEAPON", score = 10 }, w2, { total = 40 }), nil, "1M contra la 2M: pierde")
	eq(C.Compare({ equipLoc = "INVTYPE_WEAPON", score = 10 }, w2, { total = 40, dualWield = true }), nil, "con doble arma: tampoco se ofrece contra la secundaria")
	local w3 = { [16] = { score = 8, equipLoc = "INVTYPE_WEAPON" }, [17] = { score = 3, equipLoc = "INVTYPE_WEAPON" } }
	eq(C.Compare({ equipLoc = "INVTYPE_WEAPON", score = 6 }, w3, { total = 40, dualWield = true }).replaced, 17, "doble arma: la mejor ganancia")
	eq(C.Compare({ equipLoc = "INVTYPE_WEAPON", score = 6 }, w3, { total = 40, dualWield = false }), nil, "sin doble arma: solo MP")
	eq(C.Compare({ equipLoc = "INVTYPE_WEAPONOFFHAND", score = 6 }, w3, { total = 40 }), nil, "sin doble arma: nada de secundaria")
end)
test("mejoras: dos manos suma la venta de las dos piezas que reemplaza", function()
	local worn = { [16] = { score = 8, sell = 100, name = "Espada" }, [17] = { score = 5, sell = 30, name = "Escudo" } }
	local r = C.Compare({ equipLoc = "INVTYPE_2HWEAPON", score = 20 }, worn, { total = 40 })
	eq(r.replaced, 16, "ranura") eq(r.oldName, "Espada", "nombre") eq(r.oldSell, 130, "venta")
end)
test("mejoras: equipo vacío (total 0) → mejora en puntos", function()
	eq(C.Compare({ equipLoc = "INVTYPE_CHEST", score = 4 }, {}, { total = 0 }).gain, 4, "puntos")
end)
test("mejoras: diferencia por estadística ordenada por peso × cambio", function()
	local d = C.StatDiff({ ITEM_MOD_AGILITY_SHORT = 6, ITEM_MOD_STAMINA_SHORT = 4 },
		{ ITEM_MOD_STAMINA_SHORT = 1, ITEM_MOD_SPIRIT_SHORT = 3 },
		{ ITEM_MOD_AGILITY_SHORT = 1, ITEM_MOD_STAMINA_SHORT = 0.5, ITEM_MOD_SPIRIT_SHORT = 0.1 })
	eq(d[1].key, "ITEM_MOD_AGILITY_SHORT", "primero") eq(d[1].delta, 6, "+6")
	eq(d[2].key, "ITEM_MOD_STAMINA_SHORT", "segundo") eq(d[2].delta, 3, "+3")
	eq(d[3].key, "ITEM_MOD_SPIRIT_SHORT", "tercero") eq(d[3].delta, -3, "−3")
end)
test("mejoras: dinero con símbolos de Blizzard", function()
	eq(C.Money(841200), "84o 12p", "oro y plata") eq(C.Money(840000), "84o", "solo oro")
	eq(C.Money(1250), "12p 50c", "plata y cobre") eq(C.Money(0), "0c", "cero") eq(C.Money(-5000), "-50p", "negativo")
end)
test("mejoras: entrenamiento hasta nivel + N, presupuesto y disponible", function()
	local list = { { cost = 3000, req = 26 }, { cost = 2000, req = 28 }, { cost = 9000, req = 30 } }
	eq(C.TrainCost(list, 26, 2), 5000, "26 y 28") eq(C.TrainCost(list, 26, 0), 3000, "solo lo de ahora")
	local b = C.Budget(841200, 60000, true, 50)
	eq(b.reserve, 560000, "6o + 50o") eq(b.avail, 281200, "84o12p − 56o")
	eq(C.Budget(841200, 60000, false, 50).avail, 781200, "sin montura")
	eq(C.Budget(100000, 60000, true, 50).avail, -460000, "por debajo de la reserva")
end)
test("mejoras: neto nunca negativo y valor por oro", function()
	eq(C.Net(64000, 1200), 62800, "precio − venta") eq(C.Net(500, 1200), 0, "mínimo 0")
	eq(C.PerGold(12, 50000), 2.4, "12% / 5 oro") eq(C.PerGold(3, 0), math.huge, "gratis")
end)
test("mejoras: veredictos", function()
	local ctx = { level = 26, avail = 240000, minGain = 0.5, nextLevels = true }
	eq(C.Verdict({ gain = 12, net = 52000, req = 25, usable = true }, ctx), "BUY", "cabe")
	eq(C.Verdict({ gain = 18, net = 289000, req = 26, usable = true }, ctx), "PRICEY", "no cabe")
	eq(C.Verdict({ gain = 7, net = 9000, req = 27, usable = true }, ctx), "LEVEL", "nivel 27")
	eq(C.Verdict({ gain = 7, net = 9000, req = 29, usable = true }, ctx), nil, "más de 2 niveles")
	eq(C.Verdict({ gain = 0.4, net = 100, req = 20, usable = true }, ctx), nil, "bajo la mínima")
	eq(C.Verdict({ gain = 9, net = 100, req = 20, usable = false }, ctx), nil, "no la puede usar")
	eq(C.Verdict({ gain = 7, net = 9000, req = 27, usable = true }, { level = 26, avail = 1, minGain = 0.5, nextLevels = false }), nil, "sin próximos niveles")
	eq(C.Verdict({ gain = 12, net = 100, req = 25, usable = true }, { level = 26, avail = -5, minGain = 0.5, nextLevels = true }), "PRICEY", "disponible negativo")
end)
test("mejoras: ordenar por valor, mejora y precio", function()
	local rows = { { name = "a", gain = 12, net = 52000, per = 2.3 }, { name = "b", gain = 9, net = 104000, per = 0.87 }, { name = "c", gain = 5, net = 16500, per = 3.03 } }
	C.Sort(rows, "value") eq(rows[1].name, "c", "valor")
	C.Sort(rows, "gain") eq(rows[1].name, "a", "mejora")
	C.Sort(rows, "cheap") eq(rows[1].name, "c", "barato")
end)
test("mejoras: mejor combinación exacta (no codiciosa), una por ranura, dos anillos", function()
	local p, net, gain = C.BestCombo({ { replaced = 5, gain = 7, net = 60000 }, { replaced = 6, gain = 5, net = 50000 },
		{ replaced = 7, gain = 5, net = 50000 } }, 100000)
	eq(#p, 2, "dos piezas") eq(gain, 10, "5+5 gana a 7") eq(net, 100000, "neto")
	local _, _, g2 = C.BestCombo({ { replaced = 5, gain = 4, net = 1000 }, { replaced = 5, gain = 6, net = 1000 } }, 100000)
	eq(g2, 6, "una por ranura")
	local p3 = C.BestCombo({ { replaced = 11, gain = 3, net = 1000 }, { replaced = 12, gain = 2, net = 1000 } }, 100000)
	eq(#p3, 2, "dos anillos")
	local p4 = C.BestCombo({ { replaced = 16, gain = 9, net = 1000, twoHand = true }, { replaced = 17, gain = 4, net = 1000 } }, 100000)
	eq(#p4, 1, "dos manos ocupa también la secundaria")
	eq(#C.BestCombo({ { replaced = 5, gain = 4, net = 1000 } }, -10), 0, "disponible negativo")
end)
test("mejoras: combinación agrupa por tipo de ranura, no por replaced", function()
	local function ring(slot, gain) return { replaced = slot, gain = gain, net = 1000, gain2 = gain / 2, net2 = 1000 } end
	local p, net, gain = C.BestCombo({ ring(12, 3), ring(12, 2), ring(12, 1) }, 100000)
	eq(#p, 2, "dos anillos contra el mismo dedo, nunca tres")
	eq(gain, 4, "3 + la segunda contra el otro dedo (1)") eq(net, 2000, "neto")
	eq(#C.BestCombo({ ring(13, 3), ring(13, 2) }, 100000), 2, "dos abalorios")
	eq(#C.BestCombo({ { replaced = 12, gain = 3, net = 1000 }, { replaced = 12, gain = 2, net = 1000 } }, 100000), 1, "sin gain2 no hay segunda")
	local _, _, g = C.BestCombo({ { replaced = 16, gain = 9, net = 1000, twoHand = true },
		{ replaced = 16, gain = 6, net = 1000 }, { replaced = 17, gain = 4, net = 1000 } }, 100000)
	eq(g, 10, "MP + MS gana a las dos manos")
end)
test("mejoras: comparar contra una ranura concreta (only)", function()
	local worn = { [11] = { score = 10, sell = 500 }, [12] = { score = 2, sell = 100 } }
	local cand = { equipLoc = "INVTYPE_FINGER", score = 15 }
	local r = C.Compare(cand, worn, { total = 100, only = 11 })
	eq(r.replaced, 11, "ranura") eq(r.delta, 5, "delta") eq(r.oldSell, 500, "venta")
	eq(C.Compare({ equipLoc = "INVTYPE_FINGER", score = 9 }, worn, { total = 100, only = 11 }), nil, "peor que ese dedo")
	eq(C.Compare(cand, worn, { total = 100, only = 5 }), nil, "ranura que no es suya")
end)
test("mejoras: el segundo anillo nunca empeora el dedo fuerte", function()
	local worn = { [11] = { score = 10, sell = 0 }, [12] = { score = 2, sell = 0 } }
	local rows = {}
	for i = 1, 2 do
		local cand = { equipLoc = "INVTYPE_FINGER", score = 9 }
		local first = C.Compare(cand, worn, { total = 100 })
		local second = C.Compare(cand, worn, { total = 100, only = 11 })
		rows[i] = { replaced = first.replaced, gain = first.gain, net = 1000, gain2 = second and second.gain, net2 = second and 1000 }
	end
	local p, _, gain = C.BestCombo(rows, 100000)
	eq(#p, 1, "solo uno") eq(math.floor(gain + 0.5), 7, "9 − 2 sobre 100")
	rows[1].gain2, rows[2].gain2 = -1, -1
	eq(#C.BestCombo(rows, 100000), 1, "gain2 <= 0 tampoco")
end)
test("mejoras: combinación — no pierde la pieza barata ni la que cabe justa; a igual mejora, la barata", function()
	local rows = {}
	for i = 1, 5 do rows[i] = { replaced = 5, gain = 10, net = 100000, name = "caro" .. i } end
	rows[6] = { replaced = 5, gain = 9, net = 1, name = "barato" }
	rows[7] = { replaced = 7, gain = 5, net = 50000, name = "piernas" }
	local _, net, gain = C.BestCombo(rows, 100000)
	eq(gain, 14, "9 + 5") eq(net, 50001, "neto")
	eq(#C.BestCombo({ { replaced = 5, gain = 4, net = 100050 } }, 100050), 1, "cabe justa")
	local p = C.BestCombo({ { replaced = 5, gain = 4, net = 2000, name = "a" }, { replaced = 5, gain = 4, net = 1000, name = "b" } }, 100000)
	eq(p[1].name, "b", "la barata")
end)
test("mejoras: veredicto nil sin mejora aunque la mínima sea 0", function()
	eq(C.Verdict({ gain = 0, net = 100, req = 1, usable = true }, { level = 26, avail = 1000, minGain = 0 }), nil, "gain 0")
end)

test("mejoras: COMPRAR también exige que el precio quepa en el oro que llevas", function()
	local ctx = { level = 26, avail = 240000, money = 500000, minGain = 0.5, nextLevels = true }
	eq(C.Verdict({ gain = 12, net = 0, price = 900000, req = 25, usable = true }, ctx), "PRICEY", "precio > oro")
	eq(C.Verdict({ gain = 12, net = 0, price = 500000, req = 25, usable = true }, ctx), "BUY", "justo")
	eq(C.Verdict({ gain = 12, net = 300000, price = 400000, req = 25, usable = true }, ctx), "PRICEY", "el neto manda igual")
	ctx.money = nil
	eq(C.Verdict({ gain = 12, net = 0, price = 900000, req = 25, usable = true }, ctx), "BUY", "sin oro en ctx: como antes")
end)

---------------------------------------------------------------------------
-- Modules/AuctionScan.lua con una subasta falsa
---------------------------------------------------------------------------
ns.HUI = {
	IS_FOREVER = true, db = {},
	SafeRegister = function(_, f, ...)
		for i = 1, select("#", ...) do f:RegisterEvent((select(i, ...))) end
	end,
}

local frames, timers, now = {}, stub.timers(), 100000
env.CreateFrame = function(...)
	local f = stub.CreateFrame(...)
	frames[#frames + 1] = f
	return f
end
env.C_Timer = timers
env.time = function() return now end
env.GetRealmName = function() return "Reino" end
env.UnitFactionGroup = function() return "Horde", "Horda" end

local function fire(event, ...)
	for _, f in ipairs(frames) do
		if f.events and f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
	end
end
local function runTimers()
	while #timers.list > 0 do timers.fire() end
end

-- itemID -> { equipLoc, classID }
local ITEMS = {
	[1234] = { "INVTYPE_CHEST", 4 }, [2222] = { "INVTYPE_WEAPON", 2 }, [3333] = { "INVTYPE_HEAD", 4 },
	[7777] = { "", 7 }, [5555] = { "INVTYPE_BODY", 4 },
}
-- subasta falsa: pages = páginas de la búsqueda; delivered = páginas ya llegadas
local pages, delivered, calls, ready, requested = {}, 0, { send = 0, more = 0 }, true, {}
local lastQuery
-- fila falsa de la búsqueda: minPrice = compra más barata por unidad
local function result(id, price, suffix)
	return { itemKey = { itemID = id, itemLevel = 20, itemSuffix = suffix or 0 }, minPrice = price, totalQuantity = 1 }
end
env.C_AuctionHouse = {
	SendBrowseQuery = function(q) calls.send = calls.send + 1 lastQuery = q delivered = 0 end,
	RequestMoreBrowseResults = function() calls.more = calls.more + 1 end,
	HasFullBrowseResults = function() return delivered >= #pages end,
	IsThrottledMessageSystemReady = function() return ready end,
	GetBrowseResults = function()
		local all = {}
		for p = 1, delivered do for _, r in ipairs(pages[p]) do all[#all + 1] = r end end
		return all
	end,
	SearchForFavorites = function() end,
}
env.hooksecurefunc = stub.hooksecurefunc
-- llega la página siguiente (la primera: UPDATED; las demás: ADDED)
local function page()
	delivered = delivered + 1
	fire(delivered == 1 and "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" or "AUCTION_HOUSE_BROWSE_RESULTS_ADDED")
end
env.C_Item = {
	GetItemInfoInstant = function(id)
		local it = ITEMS[id]
		if it then return id, "t", "s", it[1], 1, it[2], 0 end
	end,
	RequestLoadItemDataByID = function(id) requested[id] = true end,
}

local chunk = assert(loadfile(stub.root .. "Modules/AuctionScan.lua"))
setfenv(chunk, env)
chunk("Enso", ns)
local S = ns.UpScan

test("subasta: clave por variante (sufijo aleatorio)", function()
	eq(S.Key("|cff1eff00|Hitem:1234:0:0:0:0:0:-17:12345:26|h[x]|h|r"), "1234:-17", "con sufijo")
	eq(S.Key("|Hitem:1234::::::::26|h[x]|h"), "1234:0", "sin sufijo")
	eq(S.Key("|Hitem:1234|h[x]|h"), "1234:0", "solo id")
	eq(S.Key(nil), nil, "nil")
	eq(S.Key("|Hspell:5|h[x]|h"), nil, "no es objeto")
end)
test("subasta: en Retail Init no registra nada", function()
	ns.HUI.IS_FOREVER = false
	S.Init()
	ns.HUI.IS_FOREVER = true
	eq(#frames, 0, "sin marcos")
end)
test("subasta: Init registra los eventos una sola vez y olvida la espera vieja", function()
	ns.HUI.db.ahscanStart = now
	S.Init() S.Init()
	eq(#frames, 1, "un marco")
	for _, e in ipairs({ "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED",
		"AUCTION_HOUSE_BROWSE_RESULTS_ADDED", "AUCTION_HOUSE_BROWSE_FAILURE", "AUCTION_HOUSE_THROTTLED_SYSTEM_READY" }) do
		eq(frames[1].events[e], true, e)
	end
	eq(ns.HUI.db.ahscanStart, nil, "sin espera de 15 min")
	eq(S.RealmKey(), "Reino-Horde", "reino y facción")
	eq(S.Data(), nil, "sin escaneo")
end)
test("subasta: con la subasta cerrada no escanea", function()
	local ok, why = S.Start()
	eq(ok, false, "cerrada") eq(why, "closed", "motivo") eq(calls.send, 0, "nada pedido")
end)
test("subasta: busca armas y armaduras página por página y guarda la más barata por variante", function()
	fire("AUCTION_HOUSE_SHOW")
	pages = { {}, {}, {} }
	for i = 1, 2500 do pages[1 + (i % 3)][#pages[1 + (i % 3)] + 1] = result(7777, 10) end -- tela
	table.insert(pages[1], 1, result(1234, 900, -17))
	table.insert(pages[3], result(1234, 640, -17))
	table.insert(pages[2], result(1234, 700, 14332)) -- otra variante, más cara
	table.insert(pages[2], result(2222, 0)) -- sin compra
	table.insert(pages[2], result(5555, 100)) -- camisa
	table.insert(pages[3], result(3333, 500))
	table.insert(pages[3], { itemKey = { itemID = 3333 }, minPrice = 450 }) -- sin sufijo en la fila
	local done, gen = 0, S.gen
	S.OnDone = function() done = done + 1 end
	eq(S.Start(), true, "arranca")
	eq(calls.send, 1, "una búsqueda") eq(lastQuery.searchString, "", "sin texto")
	eq(lastQuery.itemClassFilters[1].classID, 2, "armas") eq(lastQuery.itemClassFilters[2].classID, 4, "armaduras")
	local ok, why = S.Start()
	eq(ok, false, "otra vez no") eq(why, "busy", "en marcha")
	page() eq(calls.more, 1, "pide la 2.ª") page() eq(calls.more, 2, "pide la 3.ª")
	page() eq(calls.more, 2, "entera: no pide más")
	timers.fire()
	eq(S.reading, true, "lee por partes, no de golpe") eq(S.Data(), nil, "nada a medias")
	runTimers()
	local d = S.Data()
	local it = d.items["1234:0"]
	eq(it.price, 640, "la más barata de todas sus variantes") eq(it.link, "item:1234:0:0:0:0:0:0", "el objeto, en forma completa")
	eq(it.sfx, -17, "con el sufijo de la más barata") eq(it.lv, 20, "y su nivel")
	eq(d.items["1234:-17"], nil, "una entrada por objeto")
	eq(d.items["3333:0"].price, 450, "sin sufijo en la fila, igual")
	eq(d.items["7777:0"], nil, "no es equipo") eq(d.items["5555:0"], nil, "camisa fuera") eq(d.items["2222:0"], nil, "sin compra")
	eq(d.n, 2, "cuenta") eq(d.t, now, "hora") eq(S.reading, false, "terminó")
	eq(S.gen, gen + 1, "gen") eq(done, 1, "aviso")
	-- otra búsqueda que llega después no se lee como nuestra
	page() runTimers()
	eq(S.gen, gen + 1, "sin releer")
	S.OnDone = nil
	-- sin espera: se puede volver a escanear enseguida
	eq(S.Start(), true, "otra vez, al momento")
	page() page() page() runTimers()
	eq(S.gen, gen + 2, "segundo escaneo")
end)
test("subasta: espera su turno cuando el servidor pide frenar", function()
	pages = { { result(1234, 700) }, { result(3333, 50) } }
	ready = false
	local sent = calls.send
	S.Start()
	eq(calls.send, sent, "aún no pide") eq(S.reading, true, "en marcha")
	ready = true fire("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
	eq(calls.send, sent + 1, "pide al tener turno")
	local more = calls.more
	ready = false page()
	eq(calls.more, more, "la página siguiente espera")
	ready = true fire("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
	eq(calls.more, more + 1, "y luego la pide")
	page() runTimers()
	eq(S.Data().items["3333:0"].price, 50, "guardado")
end)
test("subasta: otra búsqueda, cerrar, un fallo o tardar demasiado cortan sin borrar lo anterior", function()
	local before, gen = S.Data(), S.gen
	pages = { { result(1234, 1) }, { result(1234, 2) } }
	S.Start() page()
	env.C_AuctionHouse.SendBrowseQuery({ searchString = "espada" })
	eq(S.reading, false, "cortado") eq(S.lastAbort, "other", "otra búsqueda")
	page() runTimers()
	eq(S.Data(), before, "intactos") eq(S.gen, gen, "gen")
	env.C_AuctionHouse.SearchForFavorites({})
	eq(S.lastAbort, "other", "sin escaneo, nada que cortar")
	S.Start() eq(S.lastAbort, nil, "se olvida al empezar")
	fire("AUCTION_HOUSE_BROWSE_FAILURE")
	eq(S.reading, false, "fallo") eq(S.lastAbort, "failure", "motivo")
	S.Start()
	now = now + S.TIMEOUT
	runTimers()
	eq(S.reading, false, "tiempo agotado") eq(S.lastAbort, "timeout", "motivo")
	S.Start() fire("AUCTION_HOUSE_CLOSED")
	eq(S.reading, false, "subasta cerrada") eq(S.lastAbort, "closed", "motivo")
	runTimers()
	eq(S.Data(), before, "todo intacto") eq(S.gen, gen, "gen")
	fire("AUCTION_HOUSE_SHOW")
end)
test("subasta: el escaneo al abrir se reintenta si otra búsqueda lo corta (como mucho 2 veces)", function()
	pages = { { result(1234, 5) } }
	local sends = calls.send
	S.Start(2)
	for i = 1, 3 do
		env.C_AuctionHouse.SendBrowseQuery({ searchString = "otro" }) -- otro addon pide su búsqueda
		eq(S.reading, false, "cortado " .. i)
		runTimers()
	end
	eq(calls.send, sends + 3 + 3, "el suyo y 2 reintentos, más las 3 búsquedas ajenas")
	eq(S.reading, false, "sin más reintentos") eq(S.lastAbort, "other", "motivo")
	-- ESCANEAR a mano no reintenta
	S.Start()
	env.C_AuctionHouse.SendBrowseQuery({ searchString = "otro" })
	local before = calls.send
	runTimers()
	eq(calls.send, before, "sin reintento")
	-- cerrar la subasta cancela el reintento pendiente
	S.Start(2)
	env.C_AuctionHouse.SendBrowseQuery({ searchString = "otro" })
	fire("AUCTION_HOUSE_CLOSED")
	before = calls.send
	runTimers()
	eq(calls.send, before, "cerrada: no reintenta")
	fire("AUCTION_HOUSE_SHOW")
end)
test("subasta: en pausa (vendiendo) no pide nada y luego sigue donde iba", function()
	pages = { { result(1234, 700) }, { result(3333, 60) } }
	local hold = false
	S.Hold = function() return hold end
	S.Start()
	local sent, more = calls.send, calls.more
	hold = true
	page()
	eq(calls.more, more, "vendiendo: no pide la 2.ª página")
	fire("AUCTION_HOUSE_THROTTLED_SYSTEM_READY") -- el turno es para la venta
	eq(calls.more, more, "ni con turno libre")
	for _ = 1, 4 do now = now + 50 timers.fire() end
	eq(S.reading, true, "la pausa no cuenta como tardanza") eq(calls.more, more, "sigue esperando")
	hold = false
	timers.fire()
	eq(calls.more, more + 1, "al volver pide la 2.ª") eq(calls.send, sent, "sin empezar de nuevo")
	page() runTimers()
	eq(S.reading, false, "terminó") eq(S.Data().items["3333:0"].price, 60, "guardado")
	-- en pausa desde el principio, y cerrar la subasta la termina
	hold = true
	S.Start()
	eq(calls.send, sent, "no arranca mientras vendes") eq(S.reading, true, "queda esperando")
	fire("AUCTION_HOUSE_CLOSED")
	hold = false
	runTimers()
	eq(calls.send, sent, "cerrada: nada")
	S.Hold = nil
	fire("AUCTION_HOUSE_SHOW")
end)
test("subasta: el tiempo de espera de un escaneo viejo no corta el nuevo", function()
	-- solo los pasos de lectura (delay 0); los temporizadores largos quedan pendientes
	local function steps()
		local again = true
		while again do
			again = false
			local keep = {}
			for _, t in ipairs(timers.list) do
				if t.delay == 0 then again = true end
				keep[#keep + 1] = t
			end
			timers.list = {}
			for _, t in ipairs(keep) do
				if t.delay == 0 then t.fn() else timers.list[#timers.list + 1] = t end
			end
		end
	end
	pages = { { result(1234, 1) } }
	S.Start() page() steps()
	eq(S.reading, false, "el primero terminó")
	now = now + 60
	S.Start()
	now = now + 30 -- el temporizador del primero vence; el segundo lleva 30 s
	page() runTimers()
	eq(S.lastAbort, nil, "sin corte") eq(S.Data().items["1234:0"].price, 1, "guardado")
end)
test("subasta: una subasta sin equipo se guarda vacía", function()
	pages = { { result(7777, 5) } }
	S.Start() page() runTimers()
	eq(S.Data().n, 0, "vacía de verdad")
end)
test("subasta: Lookup encuentra el objeto también desde un enlace con sufijo", function()
	pages = { { result(1234, 77, 14332) } }
	S.Start() page() runTimers()
	eq(S.Lookup("|cff1eff00|Hitem:1234:0:0:0:0:0:-9:1:26|h[x]|h|r").price, 77, "enlace real con sufijo")
	eq(S.Lookup("item:1234:0:0:0:0:0:0").price, 77, "el objeto pelado")
	eq(S.Lookup("item:4242"), nil, "otro objeto") eq(S.ItemID("item:1234:0"), 1234, "itemID")
end)
test("subasta: Init borra los escaneos de más de 30 días", function()
	pages = { { result(1234, 3) } }
	S.Start() page() runTimers()
	local DAY, keep = 86400, S.Data()
	ns.HUI.db.ahscan["Viejo-Alliance"] = { t = now - 31 * DAY, n = 0, items = {} }
	ns.HUI.db.ahscan["Reciente-Alliance"] = { t = now - 29 * DAY, n = 1, items = { ["55:0"] = { link = "item:55", price = 1 } } }
	local ns3 = { L = ns.L, HUI = ns.HUI, UpCore = C }
	local fresh = assert(loadfile(stub.root .. "Modules/AuctionScan.lua"))
	setfenv(fresh, env)
	fresh("Enso", ns3)
	local realCF, realHook = env.CreateFrame, env.hooksecurefunc
	env.CreateFrame, env.hooksecurefunc = stub.CreateFrame, nil -- un marco que fire no ve, sin ganchos
	ns3.UpScan.Init()
	env.CreateFrame, env.hooksecurefunc = realCF, realHook
	eq(ns.HUI.db.ahscan["Viejo-Alliance"], nil, "el viejo fuera")
	assert(ns.HUI.db.ahscan["Reciente-Alliance"], "el reciente queda")
	eq(ns.HUI.db.ahscan["Reciente-Alliance"].items["55:0"].link, "item:55:0:0:0:0:0:0", "enlace corto pasado a la forma completa")
	eq(S.Data(), keep, "el de este reino queda")
	ns.HUI.db.ahscan["Reciente-Alliance"] = nil
end)

---------------------------------------------------------------------------
-- Modules/Upgrades.lua con un personaje y un equipo falsos
---------------------------------------------------------------------------
test("mejoras: líneas rojas del tooltip — la de nivel aparte", function()
	local pat = "^Requiere nivel (%d+)$"
	local b, lv = C.RedLines({ { "Mallas", 1, 0.1, 0.1 }, { "Requiere nivel 20", 1, 1, 1 } }, pat)
	eq(b, true, "mallas en rojo") eq(lv, false, "nivel bien")
	b, lv = C.RedLines({ { "Requiere nivel 27", 1, 0.1, 0.1 } }, pat)
	eq(b, false, "solo nivel") eq(lv, true, "nivel en rojo")
	b, lv = C.RedLines({ { "Pecho", 1, 1, 1 }, { "Cuero", 1, 1, 1 } }, pat)
	eq(b, false, "nada rojo") eq(lv, false, "nada rojo")
	eq((C.RedLines({ { nil, 1, 0.1, 0.1 } }, pat)), false, "línea vacía")
end)

local HUI = ns.HUI
HUI.modules, HUI.char = {}, {}
HUI.colors = { accent = { 0.9, 0.2, 0.1, 1 } }
local commands, printed = {}, {}
function HUI:RegisterCommand(cmd, help, func) commands[cmd] = { help = help, func = func } end
function HUI:Print(...)
	local t = { ... }
	for i = 1, select("#", ...) do t[i] = tostring(t[i]) end
	printed[#printed + 1] = table.concat(t, " ")
end
-- GameTooltip visible falso (sin TooltipDataProcessor: gancho OnTooltipSetItem)
local function itemTooltip()
	local t = { added = {}, hooks = {} }
	function t:HookScript(e, fn) self.hooks[e] = fn end
	function t:GetItem() if self.link then return "x", self.link end end
	function t:AddLine(text, r, g, b) self.added[#self.added + 1] = { text, r, g, b } end
	function t:IsForbidden() return false end
	function t:Show() end
	return t
end
env.GameTooltip, env.ItemRefTooltip = itemTooltip(), itemTooltip()
env.date = os.date
function HUI:NewModule(name)
	local mod = { name = name }
	self.modules[name] = mod
	return mod
end

env.ITEM_MIN_LEVEL = "Requiere nivel %d"
env.UnitLevel = function() return 26 end
env.UnitClass = function() return "Pícaro", "ROGUE" end
env.GetNumTalentTabs = function() return 3 end
local POINTS = { 0, 11, 3 }
env.GetTalentTabInfo = function(i) return "Árbol" .. i, "icono", POINTS[i], "fondo" end
env.GetMoney = function() return 1000000 end
env.WorldFrame = {}

-- itemID = largo del nombre; el sufijo distingue nombres del mismo largo (UpScan.Key)
local function link(name)
	local suffix = 0
	for i = 1, #name do suffix = (suffix * 31 + name:byte(i)) % 100000 end
	return "|cff1eff00|Hitem:" .. #name .. ":0:0:0:0:0:" .. suffix .. ":0:26|h[" .. name .. "]|h|r"
end
local LINK_PECHO_VIEJO, LINK_PIERNAS = link("Pecho viejo"), link("Piernas puestas")
local LINK_ANILLO_A, LINK_ANILLO_B = link("Anillo A"), link("Anillo B")
local LINK_PECHO, LINK_SIN_DATOS, LINK_ANILLO = link("Pecho nuevo"), link("Sin datos"), link("Anillo nuevo")
local LINK_MALLAS, LINK_NIVEL, LINK_PEOR = link("Pecho de mallas"), link("Pecho de nivel"), link("Pecho peor")
local AGI, STA = "ITEM_MOD_AGILITY_SHORT", "ITEM_MOD_STAMINA_SHORT"
-- enlace -> { equipLoc, nivel requerido, venta, estadísticas }; MELEE_AGI: agilidad 1, aguante 0,3
local GEAR = {
	[LINK_PECHO_VIEJO] = { "INVTYPE_CHEST", 20, 300, { [AGI] = 2 } },
	[LINK_PIERNAS] = { "INVTYPE_LEGS", 20, 0, { [AGI] = 8 } },
	[LINK_ANILLO_A] = { "INVTYPE_FINGER", 20, 0, { [AGI] = 6 } },
	[LINK_ANILLO_B] = { "INVTYPE_FINGER", 20, 50, { [AGI] = 4 } },
	[LINK_PECHO] = { "INVTYPE_CHEST", 25, 100, { [AGI] = 6, [STA] = 0 } },
	[LINK_ANILLO] = { "INVTYPE_FINGER", 24, 0, { [AGI] = 7 } },
	[LINK_MALLAS] = { "INVTYPE_CHEST", 20, 0, { [AGI] = 9 } },
	[LINK_NIVEL] = { "INVTYPE_CHEST", 27, 0, { [AGI] = 5 } },
	[LINK_PEOR] = { "INVTYPE_CHEST", 20, 0, { [AGI] = 1 } },
}
local missing = { [LINK_SIN_DATOS] = true }
GEAR[LINK_SIN_DATOS] = { "INVTYPE_HEAD", 20, 0, { [AGI] = 3 } }
local WORN = { [5] = LINK_PECHO_VIEJO, [7] = LINK_PIERNAS, [11] = LINK_ANILLO_A, [12] = LINK_ANILLO_B }
-- líneas rojas del tooltip: enlace -> { { texto, r, g, b } }
local TIPS = {
	[LINK_MALLAS] = { { "Pecho de mallas", 1, 1, 1 }, { "Mallas", 1, 0.125, 0.125, right = true } },
	[LINK_NIVEL] = { { "Pecho de nivel", 1, 1, 1 }, { "Requiere nivel 27", 1, 0.125, 0.125 } },
}
local tipLoads = 0

env.GetInventoryItemLink = function(_, slot) return WORN[slot] end
env.GetItemInfo = function(l)
	local g = GEAR[l]
	if not g or missing[l] then return nil end
	return l:match("%[(.-)%]") or l, l, 2, 30, g[2], "Armadura", "Cuero", 1, g[1], 132000, g[3]
end
env.GetItemStats = function(l)
	if missing[l] or not GEAR[l] then return nil end
	return GEAR[l][4]
end
env.C_Item.GetItemStats = nil

-- GameTooltip oculto falso: SetHyperlink rellena NombreTextLeftN / TextRightN
local function fontString()
	local fs = { text = nil, r = 1, g = 1, b = 1 }
	function fs:GetText() return self.text end
	function fs:GetTextColor() return self.r, self.g, self.b, 1 end
	return fs
end
local baseCreateFrame = env.CreateFrame
env.CreateFrame = function(kind, name, ...)
	if kind ~= "GameTooltip" then return baseCreateFrame(kind, name, ...) end
	local tip = { lines = 0 }
	for i = 1, 30 do
		env[name .. "TextLeft" .. i], env[name .. "TextRight" .. i] = fontString(), fontString()
	end
	function tip:SetOwner() end
	function tip:Hide() end
	function tip:ClearLines()
		for i = 1, 30 do env[name .. "TextLeft" .. i].text, env[name .. "TextRight" .. i].text = nil, nil end
		self.lines = 0
	end
	function tip:SetHyperlink(l)
		tipLoads = tipLoads + 1
		self:ClearLines()
		if missing[l] then return end
		local lines = TIPS[l] or { { l:match("%[(.-)%]") or l, 1, 1, 1 } }
		for i, line in ipairs(lines) do
			local fs = env[name .. (line.right and "TextRight" or "TextLeft") .. i]
			fs.text, fs.r, fs.g, fs.b = line[1], line[2], line[3], line[4]
		end
		self.lines = #lines
	end
	function tip:NumLines() return self.lines end
	return tip
end

local scanInits = 0
local realInit = S.Init
S.Init = function() scanInits = scanInits + 1 return realInit() end

local up = assert(loadfile(stub.root .. "Modules/Upgrades.lua"))
setfenv(up, env)
up("Enso", ns)
local UP = HUI.modules.Upgrades
-- Las pruebas simulan «datos que aún no llegan» quitando objetos ya leídos:
-- al invalidar se olvida también lo que Enso apuntó de cada objeto.
do
	local realInvalidate = UP.Invalidate
	UP.Invalidate = function(self, ...)
		UP.ForgetInfo()
		return realInvalidate(self, ...)
	end
end

test("mejoras: en Retail no hace nada", function()
	local before = #frames
	HUI.IS_FOREVER = false
	UP:Enable()
	HUI.IS_FOREVER = true
	eq(#frames, before, "sin marcos") eq(scanInits, 0, "no arranca el escaneo")
	eq(commands.mejoras, nil, "sin comando") eq(env.GameTooltip.hooks.OnTooltipSetItem, nil, "sin gancho")
end)
test("mejoras: Enable arranca el escaneo y escucha los eventos", function()
	local before = #frames
	UP:Enable() UP:Enable()
	eq(scanInits, 1, "UpScan.Init") eq(#frames, before + 1, "un marco")
	local ev = frames[#frames].events
	for _, e in ipairs({ "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP", "CHARACTER_POINTS_CHANGED",
		"TRAINER_SHOW", "GET_ITEM_INFO_RECEIVED" }) do
		eq(ev[e], true, e)
	end
end)
test("mejoras: niveles futuros apagados una vez en lo ya guardado", function()
	HUI.db.upgrades = { nextLevels = true }
	UP:MigrateNext()
	eq(HUI.db.upgrades.nextLevels, false, "apagado") eq(HUI.db.upgrades.nextOff, true, "hecho una vez")
	HUI.db.upgrades.nextLevels = true -- el jugador lo vuelve a encender
	UP:MigrateNext()
	eq(HUI.db.upgrades.nextLevels, true, "su elección se respeta")
	HUI.db.upgrades = nil
end)
test("mejoras: valores de serie y respaldo", function()
	HUI.db.upgrades = { minGain = 2 }
	eq(UP:Cfg("minGain"), 2, "guardado") eq(UP:Cfg("trainLevels"), 2, "serie")
	eq(UP:Cfg("mountGold"), 50, "montura") eq(UP:Cfg("nextLevels"), false, "próximos niveles: apagado de serie")
	HUI.db.upgrades = nil
	eq(UP:Cfg("minGain"), 0.5, "sin tabla")
	local src = assert(io.open(stub.root .. "Core.lua")):read("*a")
	assert(src:find("upgrades = { enabled = true, tooltip = true, column = true, warn = true, autoOpen = true, scanOnOpen = true, nextLevels = false, minGain = 0.5, trainLevels = 2, mount = true, mountGold = 50 }", 1, true),
		"valores de serie en Core.lua")
	local toc = assert(io.open(stub.root .. "Enso.toc")):read("*a")
	assert(toc:find("Modules\\AuctionScan.lua\r?\nModules\\Upgrades.lua"), "TOC: Upgrades tras AuctionScan")
end)
test("mejoras: estado del personaje", function()
	local st = UP:State()
	eq(st.level, 26, "nivel") eq(st.class, "ROGUE", "clase") eq(st.tree, 2, "árbol")
	eq(st.weights[AGI], 1, "pesos del árbol") eq(st.total, 20, "2 + 8 + 6 + 4")
	eq(st.worn[5].link, LINK_PECHO_VIEJO, "enlace") eq(st.worn[5].sell, 300, "venta")
	eq(st.worn[5].name, "Pecho viejo", "nombre") eq(st.worn[5].equipLoc, "INVTYPE_CHEST", "ranura")
	eq(st.worn[5].score, 2, "puntaje") eq(st.dualWield, false, "sin CanDualWield")
	eq(UP:State(), st, "en caché")
	fire("PLAYER_EQUIPMENT_CHANGED", 5)
	local st2 = UP:State()
	assert(st2 ~= st, "el cambio de equipo invalida")
	HUI.char.upWeights = { ["ROGUE:2"] = { [AGI] = 2 } }
	eq(UP:State(), st2, "sigue en caché hasta Invalidate")
	UP:Invalidate()
	eq(UP:State().total, 40, "pesos personalizados")
	HUI.char.upWeights = nil
	UP:Invalidate()
	POINTS = { 0, 0, 0 }
	fire("CHARACTER_POINTS_CHANGED")
	eq(UP:State().tree, nil, "sin talentos")
	POINTS = { 0, 11, 3 }
	fire("CHARACTER_POINTS_CHANGED")
	eq(UP:State().tree, 2, "vuelve el árbol")
end)
test("mejoras: puntos de talento con el orden moderno de GetTalentTabInfo", function()
	local classic = env.GetTalentTabInfo
	env.GetTalentTabInfo = function(i) return 100 + i, "Árbol" .. i, "descripción", 132000 + i, POINTS[i], "fondo" end
	UP:Invalidate()
	eq(UP:State().tree, 2, "pointsSpent en la 5.ª posición")
	env.GetTalentTabInfo = classic
	UP:Invalidate()
end)
test("mejoras: sin GetItemInfo global (Forever) usa C_Item.GetItemInfo", function()
	local global = env.GetItemInfo
	env.C_Item.GetItemInfo, env.GetItemInfo = global, nil
	UP:Invalidate()
	local ok, st = pcall(UP.State, UP)
	assert(ok, "State sin el global: " .. tostring(st))
	eq(st.worn[5].score, 2, "lee lo puesto con C_Item")
	eq(UP.ItemInfo(LINK_PECHO) ~= nil, true, "ItemInfo con C_Item")
	env.GetItemInfo, env.C_Item.GetItemInfo = global, nil
	UP:Invalidate()
end)
test("mejoras: Evaluate con equipo falso", function()
	local r = UP:Evaluate(LINK_PECHO, UP:State())
	eq(r.replaced, 5, "pecho") eq(r.req, 25, "nivel") eq(r.usable, true, "usable")
	eq(r.delta, 4, "6 − 2") eq(r.gain, 20, "4 / 20") eq(r.oldName, "Pecho viejo", "reemplaza")
	eq(r.oldSell, 300, "venta") eq(r.name, "Pecho nuevo", "nombre") eq(r.quality, 2, "calidad")
	eq(r.icon, 132000, "icono") eq(r.group, "chest", "grupo") eq(r.twoHand, false, "no es 2M")
	eq(r.diff[1].key, AGI, "diferencia") eq(r.diff[1].delta, 4, "+4 agilidad")
	eq(r.gain2, nil, "sin par")
	eq(UP:Evaluate(LINK_SIN_DATOS, UP:State()), nil, "datos aún no cargados")
	eq(UP:Evaluate(LINK_PEOR, UP:State()), nil, "no mejora")
end)
test("mejoras: anillo trae la comparación contra el otro dedo (gain2)", function()
	local r = UP:Evaluate(LINK_ANILLO, UP:State())
	eq(r.replaced, 12, "el más débil") eq(r.gain, 15, "3 / 20")
	eq(r.gain2, 5, "contra el dedo fuerte: 1 / 20") eq(r.oldSell2, 0, "venta del otro")
end)
test("mejoras: usable lee el tooltip; el nivel no bloquea (va por req)", function()
	local st = UP:State()
	eq(UP:Evaluate(LINK_MALLAS, st).usable, false, "mallas en rojo")
	local r = UP:Evaluate(LINK_NIVEL, st)
	eq(r.usable, true, "solo el nivel en rojo") eq(r.levelOnly, true, "levelOnly") eq(r.req, 27, "req")
	local u, lv = UP:Usable(LINK_PECHO)
	eq(u, true, "usable") eq(lv, false, "sin nivel rojo")
	local loads = tipLoads
	UP:Usable(LINK_PECHO)
	eq(tipLoads, loads, "en caché por enlace")
	eq((UP:Usable(LINK_SIN_DATOS)), nil, "tooltip vacío: aún sin datos (nil)")
end)
test("mejoras: entrenador guarda lo no aprendido y la reserva lo suma", function()
	eq(UP:Budget().hasTrainer, false, "sin datos del entrenador")
	eq(UP:Budget().train, 0, "reserva 0")
	local SERVICES = { { "Golpe", "Rango 3", "available", 3000, 26 }, { "Patada", "Rango 2", "unavailable", 2000, 28 },
		{ "Sigilo", "Rango 1", "used", 900, 10 } }
	env.GetNumTrainerServices = function() return #SERVICES end
	env.GetTrainerServiceInfo = function(i) return SERVICES[i][1], SERVICES[i][2], SERVICES[i][3] end
	env.GetTrainerServiceCost = function(i) return SERVICES[i][4] end
	env.GetTrainerServiceLevelReq = function(i) return SERVICES[i][5] end
	env.IsTradeskillTrainer = function() return true end
	fire("TRAINER_SHOW")
	eq(HUI.char.upTrainer, nil, "entrenador de profesión: nada")
	env.IsTradeskillTrainer = nil
	fire("TRAINER_SHOW")
	eq(#HUI.char.upTrainer.list, 2, "sin lo ya aprendido")
	eq(HUI.char.upTrainer.t, now, "hora")
	local b = UP:Budget()
	eq(b.train, 5000, "nivel 26 + 2") eq(b.trainFrom, 26, "desde") eq(b.trainTo, 28, "hasta")
	eq(b.hasTrainer, true, "con datos") eq(b.mount, 500000, "montura 50 oro")
	eq(b.avail, 1000000 - 5000 - 500000, "disponible")
	HUI.db.upgrades = { trainLevels = 0, mount = false }
	b = UP:Budget()
	eq(b.train, 3000, "solo nivel 26") eq(b.mount, 0, "sin montura")
	HUI.db.upgrades = nil
	UP:ReadTrainer()
	eq(#HUI.char.upTrainer.list, 2, "ReadTrainer directo")
end)
test("mejoras: Rows recorre el escaneo por partes y pone precio, neto y veredicto", function()
	local savedUp = HUI.db.upgrades
	HUI.db.upgrades = { nextLevels = true }
	local items = {
		["a"] = { link = LINK_PECHO, price = 50000 },
		["b"] = { link = LINK_ANILLO, price = 600000 },
		["c"] = { link = LINK_NIVEL, price = 9000 },
		["d"] = { link = LINK_MALLAS, price = 100 },
		["e"] = { link = LINK_SIN_DATOS, price = 700 },
	}
	for i = 1, 400 do items["p" .. i] = { link = LINK_PEOR, price = 10 } end
	HUI.db.ahscan = { ["Reino-Horde"] = { t = now, n = 405, items = items } }
	local got, calls = nil, 0
	requested = {}
	UP:Rows(function(rows) got, calls = rows, calls + 1 end)
	eq(calls, 0, "no de golpe")
	timers.fire() timers.fire()
	eq(calls, 0, "200 por cuadro: faltan")
	timers.fire()
	eq(calls, 1, "terminó")
	local by = {}
	for _, r in ipairs(got) do by[r.link] = r end
	eq(#got, 3, "pecho, anillo y nivel")
	eq(by[LINK_PECHO].verdict, "BUY", "cabe") eq(by[LINK_PECHO].price, 50000, "precio")
	eq(by[LINK_PECHO].net, 49700, "precio − venta del viejo") eq(by[LINK_PECHO].per, 20 / 4.97, "valor por oro")
	eq(by[LINK_ANILLO].verdict, "PRICEY", "no cabe") eq(by[LINK_ANILLO].net2, 600000, "neto contra el otro dedo")
	eq(by[LINK_ANILLO].net, 600000 - 50, "neto contra el dedo débil")
	eq(by[LINK_NIVEL].verdict, "LEVEL", "nivel 27")
	eq(by[LINK_MALLAS], nil, "no la puede usar")
	eq(requested[9], true, "pide los datos que faltan (itemID de «Sin datos»)")
	-- llegan los datos: se recalcula una vez, agrupado
	missing[LINK_SIN_DATOS] = nil
	fire("GET_ITEM_INFO_RECEIVED", 1) fire("GET_ITEM_INFO_RECEIVED", 2)
	eq(#timers.list, 1, "agrupado") eq(timers.list[1].delay, 1, "a 1 s")
	runTimers()
	eq(calls, 2, "recalculado")
	eq(#got, 4, "con la pieza que faltaba")
	fire("GET_ITEM_INFO_RECEIVED", 3)
	runTimers()
	eq(calls, 2, "solo una vez")
	HUI.db.upgrades = savedUp
end)

test("mejoras: Rows sin escaneo devuelve una lista vacía", function()
	HUI.db.ahscan = nil
	local got
	UP:Rows(function(rows) got = rows end)
	runTimers()
	eq(#got, 0, "vacía")
end)
test("mejoras: pieza puesta sin datos — nada se recomienda y se recalcula al llegar", function()
	HUI.db.ahscan = { ["Reino-Horde"] = { t = now, n = 1, items = { a = { link = LINK_PECHO, price = 50000 } } } }
	missing[LINK_PIERNAS] = true
	requested = {}
	UP:Invalidate()
	eq(UP:State().partial, true, "estado a medias")
	eq(UP:Evaluate(LINK_PECHO, UP:State()), nil, "sin recomendar con datos a medias")
	local got, calls = nil, 0
	UP:Rows(function(rows) got, calls = rows, calls + 1 end)
	eq(calls, 1, "respuesta") eq(#got, 0, "vacía")
	eq(requested[#"Piernas puestas"], true, "pide la pieza puesta") eq(requested[#"Pecho nuevo"], nil, "no pide el escaneo")
	missing[LINK_PIERNAS] = nil
	fire("GET_ITEM_INFO_RECEIVED", 15)
	runTimers()
	eq(calls, 2, "recalculado") eq(#got, 1, "ahora sí") eq(got[1].from, 20, "equipo completo")
end)
test("mejoras: los datos que llegan en varias olas acaban todos en las filas", function()
	local waves = { link("Casco ola 1"), link("Botas de la ola 2"), link("Guantes de la ola tres") }
	local items = {}
	for i, l in ipairs(waves) do
		GEAR[l] = { ({ "INVTYPE_HEAD", "INVTYPE_FEET", "INVTYPE_HAND" })[i], 20, 0, { [AGI] = 3 } }
		missing[l] = true
		items["w" .. i] = { link = l, price = 100 }
	end
	HUI.db.ahscan = { ["Reino-Horde"] = { t = now, n = 3, items = items } }
	UP:Invalidate()
	local got, left, calls = nil, nil, 0
	UP:Rows(function(rows, n) got, left, calls = rows, n, calls + 1 end)
	runTimers()
	eq(calls, 1, "primera pasada") eq(#got, 0, "nada aún") eq(left, 3, "faltan 3")
	for i, l in ipairs(waves) do
		missing[l] = nil
		fire("GET_ITEM_INFO_RECEIVED", i) fire("GET_ITEM_INFO_RECEIVED", i)
		eq(#timers.list, 1, "agrupado, ola " .. i)
		runTimers()
		eq(calls, i + 1, "recalculado, ola " .. i) eq(#got, i, "filas, ola " .. i) eq(left, 3 - i, "faltan, ola " .. i)
	end
	fire("GET_ITEM_INFO_RECEIVED", 9) runTimers()
	eq(calls, 4, "sin faltantes: no recalcula más")
end)
test("mejoras: lo leído de un objeto se conserva aunque el juego lo olvide después", function()
	local l = link("Peto olvidadizo")
	GEAR[l] = { "INVTYPE_CHEST", 20, 0, { [AGI] = 50 } }
	HUI.db.ahscan = { ["Reino-Horde"] = { t = now, n = 1, items = { a = { link = l, price = 100 } } } }
	UP:Invalidate()
	local got
	UP:Rows(function(rows) got = rows end)
	runTimers()
	eq(#got, 1, "fila con los datos a mano")
	missing[l] = true -- el juego ya no tiene sus datos
	UP:Rows(function(rows) got = rows end)
	runTimers()
	eq(#got, 1, "la fila sigue: Enso los apuntó")
	missing[l], GEAR[l], HUI.db.ahscan = nil, nil, nil
	UP.ForgetInfo()
end)
test("mejoras: reintentos solo mientras bajan los faltantes, y como mucho 20", function()
	local items, links = {}, {}
	for i = 1, 22 do
		links[i] = link("Pieza lenta " .. i)
		GEAR[links[i]] = { "INVTYPE_CHEST", 20, 0, { [AGI] = 1 } }
		missing[links[i]] = true
		items["s" .. i] = { link = links[i], price = 100 }
	end
	HUI.db.ahscan = { ["Reino-Horde"] = { t = now, n = 22, items = items } }
	local left, calls = nil, 0
	UP:Rows(function(_, n) left, calls = n, calls + 1 end)
	runTimers()
	eq(left, 22, "faltan 22")
	-- un aviso sin datos nuevos: la cuenta no baja y se deja de esperar
	fire("GET_ITEM_INFO_RECEIVED", 1) runTimers()
	eq(calls, 2, "una pasada más") eq(left, 22, "igual")
	fire("GET_ITEM_INFO_RECEIVED", 1) runTimers()
	eq(calls, 2, "no baja: se detiene")
	-- de nuevo, llegando de a una: tope de 20 reintentos
	UP:Rows(function(_, n) left, calls = n, calls + 1 end)
	runTimers()
	calls = 0
	for i = 1, 22 do
		missing[links[i]] = nil
		fire("GET_ITEM_INFO_RECEIVED", i) runTimers()
	end
	eq(calls, 20, "20 reintentos") eq(left, 2, "quedan 2 sin datos")
	for i = 1, 22 do GEAR[links[i]] = nil end
end)
test("mejoras: el entrenador no pisa la reserva con una lista menor", function()
	local saved = HUI.char.upTrainer
	eq(#saved.list, 2, "lista previa")
	local SERVICES
	env.GetNumTrainerServices = function() return #SERVICES end
	env.GetTrainerServiceInfo = function(i) local s = SERVICES[i] return s[1], s[2], s[3], s.expanded end
	env.GetTrainerServiceCost = function(i) return SERVICES[i][4] end
	env.GetTrainerServiceLevelReq = function(i) return SERVICES[i][5] end
	-- (c) sin servicios
	SERVICES = {}
	fire("TRAINER_SHOW")
	eq(HUI.char.upTrainer, saved, "0 servicios: no pisa")
	-- (a) entrenador que no es de clase (montar): su línea no es un árbol de talentos
	env.GetTrainerServiceSkillLine = function(i) return SERVICES[i].line end
	SERVICES = { { "Montar", "Aprendiz", "available", 9000, 20, line = "Equitación" } }
	fire("TRAINER_SHOW")
	eq(HUI.char.upTrainer, saved, "montar: no pisa")
	SERVICES = { { "Combate", nil, "header", 0, 0, expanded = true },
		{ "Golpe", "Rango 4", "available", 4000, 26, line = "Árbol2" },
		{ "Sigilo", "Rango 1", "used", 900, 10, line = "Árbol3" } }
	fire("TRAINER_SHOW")
	eq(#HUI.char.upTrainer.list, 1, "de clase: se lee") eq(HUI.char.upTrainer.list[1].cost, 4000, "costo")
	saved = HUI.char.upTrainer
	-- (b) filtros de Blizzard o categorías plegadas
	local FILTER = { available = true, unavailable = false, used = false }
	env.GetTrainerServiceTypeFilter = function(kind) return FILTER[kind] end
	fire("TRAINER_UPDATE")
	eq(HUI.char.upTrainer, saved, "«no disponibles» oculto: no pisa")
	FILTER.unavailable = true
	SERVICES[1].expanded = false
	fire("TRAINER_UPDATE")
	eq(HUI.char.upTrainer, saved, "categoría plegada: no pisa")
	SERVICES[1].expanded = true
	fire("TRAINER_UPDATE")
	assert(HUI.char.upTrainer ~= saved, "todo a la vista: se lee")
	env.GetTrainerServiceSkillLine, env.GetTrainerServiceTypeFilter = nil, nil
end)
test("mejoras: equipo a medias y luego todo el escaneo sin datos — acaba en las filas", function()
	local cand = link("Yelmo frío")
	GEAR[cand] = { "INVTYPE_HEAD", 20, 0, { [AGI] = 3 } }
	missing[cand], missing[LINK_PIERNAS] = true, true
	HUI.db.ahscan = { ["Reino-Horde"] = { t = now, n = 1, items = { a = { link = cand, price = 100 } } } }
	UP:Invalidate()
	local got, left, calls = nil, nil, 0
	UP:Rows(function(rows, n) got, left, calls = rows, n, calls + 1 end)
	runTimers()
	eq(calls, 1, "a medias") eq(left, 1, "faltan")
	missing[LINK_PIERNAS] = nil -- llega el equipo; el escaneo sigue sin datos
	fire("GET_ITEM_INFO_RECEIVED", 15) runTimers()
	eq(calls, 2, "primera pasada completa") eq(left, 1, "el yelmo falta") eq(#got, 0, "nada aún")
	missing[cand] = nil
	fire("GET_ITEM_INFO_RECEIVED", #"Yelmo frío") runTimers()
	eq(calls, 3, "sigue esperando") eq(left, 0, "sin faltantes") eq(#got, 1, "el yelmo en las filas")
	GEAR[cand] = nil
end)
test("mejoras: dos piezas puestas que llegan en olas distintas", function()
	HUI.db.ahscan = { ["Reino-Horde"] = { t = now, n = 1, items = { a = { link = LINK_PECHO, price = 50000 } } } }
	missing[LINK_PIERNAS], missing[LINK_ANILLO_A] = true, true
	UP:Invalidate()
	local got, left, calls = nil, nil, 0
	UP:Rows(function(rows, n) got, left, calls = rows, n, calls + 1 end)
	runTimers()
	eq(calls, 1, "a medias")
	missing[LINK_PIERNAS] = nil
	fire("GET_ITEM_INFO_RECEIVED", 15) runTimers()
	eq(calls, 2, "aún a medias") eq(#got, 0, "nada")
	missing[LINK_ANILLO_A] = nil
	fire("GET_ITEM_INFO_RECEIVED", 8) runTimers()
	eq(calls, 3, "no dejó de esperar") eq(left, 0, "sin faltantes")
	eq(#got, 1, "el pecho") eq(got[1].from, 20, "equipo completo")
end)
test("mejoras: dos Rows seguidas comparten la pasada y sus reintentos", function()
	HUI.db.ahscan = { ["Reino-Horde"] = { t = now, n = 2, items = {
		a = { link = LINK_PECHO, price = 50000 }, b = { link = LINK_SIN_DATOS, price = 700 } } } }
	missing[LINK_SIN_DATOS] = true
	UP:Invalidate()
	local a, b = {}, {}
	UP:Rows(function(rows, n) a[#a + 1] = { rows, n } end)
	UP:Rows(function(rows, n) b[#b + 1] = { rows, n } end)
	runTimers()
	eq(#a, 1, "la primera recibe") eq(#b, 1, "la segunda también")
	eq(a[1][1] == b[1][1], true, "las mismas filas") eq(b[1][2], 1, "y los mismos faltantes")
	missing[LINK_SIN_DATOS] = nil
	fire("GET_ITEM_INFO_RECEIVED", 9) runTimers()
	eq(#a, 2, "reintento a la primera") eq(#b, 2, "reintento a la segunda")
	eq(#b[2][1], 2, "con la pieza que faltaba") eq(a[2][1] == b[2][1], true, "las mismas filas")
	-- sin nada en marcha, una llamada nueva arranca su propia pasada
	local c = 0
	UP:Rows(function() c = c + 1 end)
	runTimers()
	eq(c, 1, "la nueva recibe") eq(#a, 2, "las anteriores no")
end)

test("mejoras: Rows pasa el oro: neto que cabe con un precio que no = CARO", function()
	local old = GEAR[LINK_PECHO_VIEJO][3]
	GEAR[LINK_PECHO_VIEJO][3] = 2000000 -- el viejo se vende por 200 oro
	HUI.db.ahscan = { ["Reino-Horde"] = { t = now, n = 1, items = { a = { link = LINK_PECHO, price = 1500000 } } } }
	UP:Invalidate()
	local got
	UP:Rows(function(rows) got = rows end)
	runTimers()
	GEAR[LINK_PECHO_VIEJO][3] = old
	UP:Invalidate()
	HUI.db.ahscan = nil
	eq(#got, 1, "una fila") eq(got[1].net, 0, "neto 0") eq(got[1].verdict, "PRICEY", "150 oro > 100 oro encima")
end)
test("mejoras: cerrar la subasta suelta la pasada en marcha y sus reintentos", function()
	HUI.db.ahscan = { ["Reino-Horde"] = { t = now, n = 2, items = { a = { link = LINK_PECHO, price = 100 },
		b = { link = LINK_SIN_DATOS, price = 100 } } } }
	missing[LINK_SIN_DATOS] = true
	UP:Invalidate()
	local calls = 0
	UP:Rows(function() calls = calls + 1 end)
	runTimers()
	eq(calls, 1, "primera respuesta, con faltantes")
	fire("AUCTION_HOUSE_CLOSED")
	missing[LINK_SIN_DATOS] = nil
	fire("GET_ITEM_INFO_RECEIVED", 1)
	runTimers()
	eq(calls, 1, "sin reintento tras cerrar")
	missing[LINK_SIN_DATOS] = true
	UP:Rows(function() calls = calls + 1 end)
	fire("AUCTION_HOUSE_CLOSED")
	missing[LINK_SIN_DATOS] = nil
	fire("GET_ITEM_INFO_RECEIVED", 1)
	runTimers()
	eq(calls, 1, "la pasada cortada no responde ni reintenta")
	UP:Rows(function() calls = calls + 1 end)
	runTimers()
	eq(calls, 2, "una nueva sí")
	HUI.db.ahscan = nil
end)

---------------------------------------------------------------------------
-- Tooltip, aviso al abrir la subasta y /enso mejoras
---------------------------------------------------------------------------
env.INVTYPE_CHEST = "Pecho"

local function scan(items)
	local n = 0
	for _ in pairs(items) do n = n + 1 end
	HUI.db.ahscan = { ["Reino-Horde"] = { t = now, n = n, items = items } }
	UP:Invalidate()
end
local function entry(l, price) return S.Key(l), { link = l, price = price } end
local function scanOf(...)
	local items = {}
	for i = 1, select("#", ...), 2 do
		local k, v = entry(select(i, ...), (select(i + 1, ...)))
		items[k] = v
	end
	scan(items)
end

test("tooltip: mejora con precio del escaneo", function()
	HUI.db.upgrades = nil
	scanOf(LINK_PECHO, 64000)
	local t = UP:TooltipLines(LINK_PECHO)
	eq(#t, 2, "dos líneas")
	eq(t[1][1], "Enso · mejora +20% (Pecho)", "mejora")
	eq(t[2][1], "En la subasta desde 6o 40p · neto 6o 37p", "precio y neto")
	eq(t[1][2], 0.9, "color de acento") eq(t[2][4], 0.1, "color de acento")
	scanOf()
	eq(#UP:TooltipLines(LINK_PECHO), 1, "sin precio en el escaneo: una línea")
	HUI.db.ahscan = nil
	eq(#UP:TooltipLines(LINK_PECHO), 1, "sin escaneo: una línea")
end)
test("tooltip: decimal con coma en español y punto en inglés", function()
	local l = link("Pecho apenas mejor")
	GEAR[l] = { "INVTYPE_CHEST", 20, 0, { [AGI] = 2.16 } }
	eq(UP:TooltipLines(l)[1][1], "Enso · mejora +0,8% (Pecho)", "coma")
	ns.LANG = "en"
	eq(UP:TooltipLines(l)[1][1], "Enso · mejora +0.8% (Pecho)", "punto")
	ns.LANG = nil
	HUI.db.upgrades = { minGain = 1 }
	eq(UP:TooltipLines(l), nil, "bajo la mejora mínima")
	HUI.db.upgrades = nil
	GEAR[l] = nil
end)
test("mejoras: porcentaje con los decimales que hacen falta", function()
	local P = UP.Percent
	eq(P(12), "12", "entero") eq(P(12.34), "12,3", "un decimal desde 1") eq(P(1), "1", "uno")
	eq(P(0.8), "0,8", "sin ceros de más") eq(P(0.25), "0,25", "dos decimales bajo 1")
	eq(P(0.0333), "0,033", "tres bajo 0,1") eq(P(0.05), "0,05", "ceros fuera") eq(P(0), "0", "cero")
	eq(P(-0.25), "-0,25", "negativo")
	ns.LANG = "en"
	eq(P(0.0333), "0.033", "punto en inglés") eq(P(12.34), "12.3", "punto")
	ns.LANG = nil
end)
test("tooltip: nivel futuro, no mejora, sin datos y apagado", function()
	HUI.db.upgrades = { nextLevels = true }
	eq(UP:TooltipLines(LINK_NIVEL)[1][1], "Enso · mejora +15% al nivel 27", "al nivel 27")
	HUI.db.upgrades = { nextLevels = false }
	eq(UP:TooltipLines(LINK_NIVEL), nil, "sin próximos niveles")
	HUI.db.upgrades = nil
	local far = link("Pecho muy lejano")
	GEAR[far] = { "INVTYPE_CHEST", 29, 0, { [AGI] = 5 } }
	eq(UP:TooltipLines(far), nil, "más de 2 niveles")
	GEAR[far] = nil
	eq(UP:TooltipLines(LINK_PEOR), nil, "no mejora: nada")
	eq(UP:TooltipLines(LINK_MALLAS), nil, "no la puede usar")
	missing[LINK_SIN_DATOS] = true
	eq(UP:TooltipLines(LINK_SIN_DATOS), nil, "sin datos")
	missing[LINK_SIN_DATOS] = nil
	HUI.db.upgrades = { tooltip = false }
	eq(UP:TooltipLines(LINK_PECHO), nil, "apagado")
	HUI.db.upgrades = nil
end)
test("tooltip: el gancho añade separador y líneas", function()
	local tt = env.GameTooltip
	assert(env.ItemRefTooltip.hooks.OnTooltipSetItem, "también ItemRefTooltip")
	tt.link, tt.added = LINK_PECHO, {}
	tt.hooks.OnTooltipSetItem(tt)
	eq(#tt.added, 2, "separador y mejora") eq(tt.added[1][1], " ", "separador")
	tt.link, tt.added = LINK_PEOR, {}
	tt.hooks.OnTooltipSetItem(tt)
	eq(#tt.added, 0, "tooltip intacto")
	tt.link = nil
end)

local function openAH()
	printed = {}
	fire("AUCTION_HOUSE_SHOW")
	runTimers()
end
test("aviso: una línea por apertura, solo con filas COMPRAR", function()
	scanOf(LINK_PECHO, 50000, LINK_ANILLO, 100)
	openAH()
	eq(#printed, 1, "una línea") eq(printed[1], "Mejoras: 2 caben en lo disponible.", "cuenta")
	openAH()
	eq(#printed, 0, "ya avisado en esta apertura")
	fire("AUCTION_HOUSE_CLOSED")
	openAH()
	eq(#printed, 1, "otra apertura")
	fire("AUCTION_HOUSE_CLOSED")
	HUI.db.upgrades = { warn = false }
	openAH()
	eq(#printed, 0, "apagado")
	HUI.db.upgrades = nil
	scanOf(LINK_PECHO, 900000000)
	openAH()
	eq(#printed, 0, "nada que comprar")
	fire("AUCTION_HOUSE_CLOSED")
	HUI.db.ahscan = nil
	openAH()
	eq(#printed, 0, "sin escaneo")
	fire("AUCTION_HOUSE_CLOSED")
end)
test("aviso: con datos que faltan espera a tenerlos todos", function()
	scanOf(LINK_PECHO, 50000, LINK_SIN_DATOS, 100)
	missing[LINK_SIN_DATOS] = true
	printed = {}
	fire("AUCTION_HOUSE_SHOW")
	timers.fire() -- primera pasada, con faltantes
	eq(#printed, 0, "aún no") eq(timers.list[1].delay, 3, "espera antes de avisar")
	missing[LINK_SIN_DATOS] = nil
	local settle = table.remove(timers.list, 1) -- 3 s: en el juego, después del reintento (1 s)
	fire("GET_ITEM_INFO_RECEIVED", 1)
	runTimers()
	eq(#printed, 1, "una línea") eq(printed[1], "Mejoras: 2 caben en lo disponible.", "con todas")
	settle.fn()
	eq(#printed, 1, "la respuesta vieja no repite")
	fire("AUCTION_HOUSE_CLOSED")
end)
test("aviso: si los datos nunca llegan, avisa con lo que hay; cerrar lo cancela", function()
	scanOf(LINK_PECHO, 50000, LINK_SIN_DATOS, 100)
	missing[LINK_SIN_DATOS] = true
	openAH()
	eq(#printed, 1, "una línea") eq(printed[1], "Mejoras: 1 caben en lo disponible.", "lo que hay")
	fire("AUCTION_HOUSE_CLOSED")
	printed = {}
	fire("AUCTION_HOUSE_SHOW")
	fire("AUCTION_HOUSE_CLOSED")
	runTimers()
	eq(#printed, 0, "cerrada: sin aviso")
	missing[LINK_SIN_DATOS] = nil
end)

local function cmd(arg)
	printed = {}
	commands.mejoras.func(arg)
	return table.concat(printed, "\n")
end
test("comando: sin argumento abre la pestaña o pide abrir la subasta", function()
	eq(commands.mejoras.help, "mejoras en la subasta (Forever)", "ayuda")
	eq(cmd(""), "Abre la casa de subastas para ver las mejoras.", "sin pestaña")
	local shown = 0
	UP.UI = { Show = function() shown = shown + 1 end }
	env.AuctionHouseFrame = { IsShown = function() return false end }
	eq(cmd(""), "Abre la casa de subastas para ver las mejoras.", "cerrada")
	env.AuctionHouseFrame = { IsShown = function() return true end }
	eq(cmd(""), "", "nada impreso") eq(shown, 1, "UP.UI.Show")
	UP.UI, env.AuctionHouseFrame = nil, nil
end)
test("comando: escaneo imprime hora, cantidad y 3 ejemplos", function()
	HUI.db.ahscan = nil
	eq(cmd("escaneo"), "Todavía no hay escaneo de la subasta.", "sin escaneo")
	scanOf(LINK_PECHO, 50000, LINK_ANILLO, 100, LINK_NIVEL, 20, LINK_PEOR, 7)
	local out = cmd("escaneo")
	eq(#printed, 4, "cabecera y 3")
	eq(printed[1], "Escaneo del " .. os.date("%Y-%m-%d %H:%M", now) .. " · 4 piezas", "cabecera")
	assert(out:find(S.Key(LINK_PECHO) .. " · ", 1, true), "clave")
	assert(out:find(LINK_PECHO .. " · 5o", 1, true), "enlace y precio")
end)
test("comando: stats imprime las claves ordenadas del objeto bajo el ratón", function()
	env.GameTooltip.link = nil
	eq(cmd("stats"), "Pon el ratón sobre un objeto y repite el comando (una macro ayuda).", "sin objeto")
	env.GameTooltip.link = LINK_PECHO
	cmd("stats")
	eq(#printed, 3, "enlace y dos claves") eq(printed[1], LINK_PECHO, "enlace")
	eq(printed[2], "  " .. AGI .. " = 6", "orden") eq(printed[3], "  " .. STA .. " = 0", "orden")
	env.GameTooltip.link = nil
end)
test("tooltip: lo que llevas puesto no es mejora (el anillo fuerte no se mide contra el débil)", function()
	UP:Invalidate()
	eq(UP:TooltipLines(LINK_ANILLO_A), nil, "anillo fuerte puesto")
	-- el enlace del tooltip puede no ser idéntico al del equipo
	local other = LINK_ANILLO_A:gsub(":26|h", ":27|h")
	assert(other ~= LINK_ANILLO_A, "enlace distinto")
	GEAR[other] = GEAR[LINK_ANILLO_A]
	eq(UP:TooltipLines(other), nil, "misma pieza, otro enlace")
	GEAR[other] = nil
end)
test("tooltip: con dos armas, la principal puesta no es mejora", function()
	local main, off = link("Espada principal puesta"), link("Daga en la otra mano")
	GEAR[main] = { "INVTYPE_WEAPON", 20, 0, { [AGI] = 6 } }
	GEAR[off] = { "INVTYPE_WEAPON", 20, 0, { [AGI] = 2 } }
	WORN[16], WORN[17] = main, off
	env.CanDualWield = function() return true end
	UP:Invalidate()
	eq(UP:TooltipLines(main), nil, "principal puesta")
	WORN[16], WORN[17], env.CanDualWield = nil, nil, nil
	GEAR[main], GEAR[off] = nil, nil
	UP:Invalidate()
end)

---------------------------------------------------------------------------
-- Rows: pasadas compartidas con datos nuevos y errores a mitad
---------------------------------------------------------------------------
test("mejoras: sumarse a una pasada con otros datos recalcula con los nuevos", function()
	local savedTrainer, savedMoney = HUI.char.upTrainer, env.GetMoney
	HUI.char.upTrainer = nil
	HUI.db.upgrades = { mount = true }
	scanOf(LINK_PECHO, 700300) -- neto 7000o: con la montura (disponible 5000o) no cabe
	local a, b = {}, {}
	UP:Rows(function(rows) a[#a + 1] = rows[1].verdict end)
	HUI.db.upgrades.mount = false -- disponible 10000o
	UP:Rows(function(rows) b[#b + 1] = rows[1].verdict end)
	runTimers()
	eq(a[#a], "BUY", "la primera acaba con el disponible nuevo")
	eq(b[#b], "BUY", "la segunda también") eq(#b, 2, "respuesta vieja y luego la nueva")
	-- el oro cambia a mitad de la pasada
	HUI.db.upgrades.mount = true
	a = {}
	UP:Rows(function(rows) a[#a + 1] = rows[1].verdict end)
	env.GetMoney = function() return 2000000 end
	UP:Rows(function() end)
	runTimers()
	eq(a[#a], "BUY", "con el oro nuevo")
	HUI.char.upTrainer, env.GetMoney, HUI.db.upgrades = savedTrainer, savedMoney, nil
end)
test("mejoras: un objeto que falla no corta la pasada ni bloquea Rows", function()
	local errs = {}
	env.geterrorhandler = function() return function(e) errs[#errs + 1] = e end end
	scanOf(LINK_PECHO, 50000, LINK_ANILLO, 100)
	local realEval = UP.Evaluate
	UP.Evaluate = function(self, l, st)
		if l == LINK_ANILLO then error("objeto roto") end
		return realEval(self, l, st)
	end
	local got
	UP:Rows(function(rows) got = rows end)
	runTimers()
	UP.Evaluate = realEval
	eq(#got, 1, "el pecho, sin el anillo roto")
	got = nil
	UP:Rows(function(rows) got = rows end)
	runTimers()
	eq(#got, 2, "la siguiente funciona")
	-- un callback que falla no deja sin respuesta a los demás
	local second
	UP:Rows(function() error("callback roto") end)
	UP:Rows(function(rows) second = rows end)
	runTimers()
	eq(#second, 2, "el segundo recibe") eq(#errs >= 1, true, "el error se muestra")
	assert(tostring(errs[#errs]):find("callback roto"), "el del callback")
	env.geterrorhandler = nil
end)
test("mejoras: una pasada que dejó de avanzar no atrapa a las siguientes", function()
	scanOf(LINK_PECHO, 50000)
	local first, second = 0, 0
	UP:Rows(function() first = first + 1 end)
	timers.list = {} -- la pasada muere: su próximo cuadro nunca llega
	now = now + 10
	UP:Rows(function() second = second + 1 end)
	runTimers()
	eq(second, 1, "la nueva responde") eq(first, 1, "y se lleva a la que quedó colgada")
	now = now - 10
end)

---------------------------------------------------------------------------
-- Modules/UpgradesUI.lua: la pestaña en una subasta falsa
---------------------------------------------------------------------------
local selectedTab
env.hooksecurefunc = stub.hooksecurefunc
env.PanelTemplates_SetNumTabs = function(f, n) f.numTabs = n end
env.PanelTemplates_SetTab = function(_, i) selectedTab = i end
HUI.media = { path = "", white = "w", font = "f", fontBold = "fb" }
HUI.Slice = function() end
HUI.Sound = function() end
local ah = stub.CreateFrame("Frame")
ah.Tabs = {}
for i = 1, 3 do
	local tab = stub.CreateFrame("Button", nil, ah)
	tab.displayMode = "modo" .. i
	if i > 1 then tab:SetPoint("LEFT", ah.Tabs[i - 1], "RIGHT", 3, 0) end
	ah.Tabs[i] = tab
end
env.AuctionHouseFrame = ah

local uiChunk = assert(loadfile(stub.root .. "Modules/UpgradesUI.lua"))
setfenv(uiChunk, env)
uiChunk("Enso", ns)
local UI = UP.UI
UI.Init()

-- filas falsas: valor por oro → pecho; más barato → pies; mayor mejora → arma
local function fakeRow(name, group, replaced, gain, net, per, verdict, req)
	return { link = "|Hitem:" .. #name .. "|h[" .. name .. "]|h", name = name, quality = 2, icon = 1,
		equipLoc = "INVTYPE_CHEST", group = group, replaced = replaced, gain = gain, net = net, price = net,
		per = per, verdict = verdict, req = req or 20, diff = {}, from = 40, to = 44, oldSell = 0 }
end
local FAKE = {
	fakeRow("Pecho", "chest", 5, 10, 50000, 5, "BUY"),
	fakeRow("Pies", "feet", 8, 4, 1000, 4, "BUY"),
	fakeRow("Arma", "weapon", 16, 20, 900000000, 0.2, "PRICEY"),
}
local realRows = UP.Rows
local function withRows(rows, missingN, fn)
	local asked = 0
	UP.Rows = function(_, done) asked = asked + 1 done(rows, missingN or 0) end
	local ok, err = pcall(fn, function() return asked end)
	UP.Rows = realRows
	UI.Hide()
	if not ok then error(err, 0) end
end

test("pestaña: se crea una vez al abrir la subasta, al final de las de Blizzard", function()
	HUI.db.upgrades = { autoOpen = false }
	fire("AUCTION_HOUSE_SHOW") fire("AUCTION_HOUSE_SHOW")
	runTimers()
	eq(#ah.Tabs, 4, "una sola pestaña nueva")
	eq(UI.tab, ah.Tabs[4], "la de Enso, al final") eq(ah.numTabs, 4, "PanelTemplates_SetNumTabs")
	eq(select(2, UI.tab:GetPoint(1)), ah.Tabs[3], "a la derecha de la última")
	eq(select(4, UI.tab:GetPoint(1)), 3, "con la misma separación")
	eq(UI.tab:GetText(), "Enso · Mejoras", "texto en ASCII")
	eq(UI.panel:IsShown(), false, "el panel empieza oculto")
	eq(UI.panel:GetParent(), ah, "hijo de la subasta")
	fire("AUCTION_HOUSE_CLOSED")
	HUI.db.upgrades = nil
end)
test("pestaña: se abre sola al llegar a la subasta (y se puede apagar)", function()
	eq(UP:Cfg("autoOpen"), true, "encendido de serie")
	fire("AUCTION_HOUSE_SHOW")
	eq(UI.panel:IsShown(), false, "aún no: espera a que Blizzard y otros addons elijan pestaña")
	local sends = calls.send
	runTimers()
	eq(UI.panel:IsShown(), true, "abierta sola") eq(selectedTab, 4, "con su pestaña elegida")
	eq(calls.send, sends + 1, "y escanea sola")
	fire("AUCTION_HOUSE_CLOSED")
	HUI.db.upgrades = { scanOnOpen = false }
	fire("AUCTION_HOUSE_SHOW") runTimers()
	eq(UI.panel:IsShown(), true, "se abre") eq(calls.send, sends + 1, "sin escanear: apagado")
	fire("AUCTION_HOUSE_CLOSED")
	HUI.db.upgrades = nil
	local pending = function() fire("AUCTION_HOUSE_SHOW") fire("AUCTION_HOUSE_CLOSED") runTimers() end
	pending() eq(UI.panel:IsShown(), false, "subasta cerrada antes de tiempo: no se abre")
	HUI.db.upgrades = { autoOpen = false }
	fire("AUCTION_HOUSE_SHOW") runTimers()
	eq(UI.panel:IsShown(), false, "apagado: no se abre")
	fire("AUCTION_HOUSE_CLOSED")
	HUI.db.upgrades = nil
end)
test("pestaña: se pone después de las pestañas de otros addons", function()
	-- otro addon agrega su pestaña después de la de Enso, en el mismo sitio
	local other = stub.CreateFrame("Button", nil, ah)
	other:SetPoint("LEFT", ah.Tabs[3], "RIGHT", 3, 0)
	ah.Tabs[5] = other
	HUI.db.upgrades = { autoOpen = false }
	fire("AUCTION_HOUSE_SHOW") runTimers()
	eq(select(2, UI.tab:GetPoint(1)), other, "a la derecha de la otra")
	eq(select(4, UI.tab:GetPoint(1)), 3, "con la misma separación")
	other:Hide() fire("AUCTION_HOUSE_CLOSED") fire("AUCTION_HOUSE_SHOW") runTimers()
	eq(select(2, UI.tab:GetPoint(1)), ah.Tabs[3], "si la otra está oculta, tras la última visible")
	-- una pestaña anclada a la nuestra no sirve de ancla (se anclarían en círculo)
	local after = stub.CreateFrame("Button", nil, ah)
	after:SetPoint("LEFT", UI.tab, "RIGHT", 3, 0)
	ah.Tabs[5] = after
	fire("AUCTION_HOUSE_CLOSED") fire("AUCTION_HOUSE_SHOW") runTimers()
	eq(select(2, UI.tab:GetPoint(1)), ah.Tabs[3], "sin anclas en círculo")
	ah.Tabs[5] = nil after:Hide()
	fire("AUCTION_HOUSE_CLOSED")
	HUI.db.upgrades = nil
end)
test("ventana: va dentro de la subasta, que se agranda solo con la página de Enso", function()
	local p = UI.panel
	ah:SetSize(800, 538)
	eq(p:GetParent(), ah, "dentro de la subasta")
	eq(select(2, p:GetPoint(1)), ah, "anclada a la subasta")
	UI.Show()
	eq(ah:GetWidth(), 1050, "subasta más ancha") eq(ah:GetHeight(), 668, "y más alta")
	local fit = UI.fit
	assert(fit > 13, "caben más filas: " .. fit)
	eq(select(1, UI.grip:GetPoint(1)), "BOTTOMRIGHT", "agarradera abajo a la derecha")
	UI.grip.scripts.OnMouseDown(UI.grip, "LeftButton")
	eq(ah.sizing, "BOTTOMRIGHT", "la esquina agranda la subasta") eq(ah.resizable, true, "redimensionable")
	ah:SetSize(1200, 900)
	UI.grip.scripts.OnMouseUp(UI.grip, "LeftButton")
	eq(HUI.db.upgrades.win.w, 1200, "ancho guardado") eq(HUI.db.upgrades.win.h, 900, "alto guardado")
	assert(UI.fit > fit, "más alta: más filas")
	UI.Hide()
	eq(ah:GetWidth(), 800, "otra pestaña: la subasta vuelve a su ancho") eq(ah:GetHeight(), 538, "y a su alto")
	eq(ah.resizable, false, "y deja de cambiar de tamaño")
	UI.Show()
	eq(ah:GetWidth(), 1200, "vuelve con lo guardado")
	HUI.db.upgrades.win = { w = 99999, h = 5 }
	UI.Grow()
	eq(ah:GetWidth(), 1600, "con tope") eq(ah:GetHeight(), 538, "y nunca más chica que la subasta")
	UI.grip.scripts.OnMouseUp(UI.grip, "RightButton")
	eq(HUI.db.upgrades.win, nil, "clic derecho: de serie") eq(ah:GetWidth(), 1050, "ancho de serie")
	fire("AUCTION_HOUSE_CLOSED")
	eq(ah:GetWidth(), 800, "cerrar la subasta también la devuelve")
	runTimers()
	HUI.db.upgrades = nil
end)
test("ventana: el botón × la cierra y vuelve a la pestaña de Blizzard", function()
	UI.Show() eq(UI.panel:IsShown(), true, "abierta")
	UI.closeBtn.scripts.OnClick(UI.closeBtn)
	eq(UI.panel:IsShown(), false, "cerrada")
end)
test("pestaña: elegir otra pestaña de Blizzard oculta el panel", function()
	UI.Show() eq(UI.panel:IsShown(), true, "visible")
	eq(selectedTab, 4, "la pestaña de Enso elegida")
	assert(UI.panel:GetFrameLevel() > ah:GetFrameLevel(), "por encima del contenido de Blizzard")
	ah:SetDisplayMode("modo2") eq(UI.panel:IsShown(), false, "oculto")
	eq(selectedTab, 2, "vuelve la pestaña de Blizzard")
	UI.tab.scripts.OnClick(UI.tab) eq(UI.panel:IsShown(), true, "clic en la pestaña")
	fire("AUCTION_HOUSE_CLOSED") eq(UI.panel:IsShown(), false, "cerrar la subasta lo oculta")
	runTimers()
end)
test("pestaña: filtros y orden aplicados a las filas", function()
	withRows(FAKE, 0, function()
		UI.Show()
		eq(#UI.visible, 3, "todas") eq(UI.visible[1].name, "Pecho", "valor por oro de serie")
		eq(UI.lines[1].name:GetText(), "Pecho", "fila dibujada") eq(UI.lines[1].verdict:GetText(), "COMPRAR", "veredicto")
		eq(UI.lines[3].verdict:GetText(), "CARO", "caro") eq(UI.lines[4]:IsShown(), false, "sin cuarta fila")
		eq(UI.lines[3].bar:GetWidth(), 60, "la mayor mejora llena la barra")
		eq(UI.lines[1].bar:GetWidth(), 30, "la mitad, media barra")
		UI.SetFilter("chest")
		eq(#UI.visible, 1, "solo pecho") eq(UI.visible[1].name, "Pecho", "pecho")
		eq(UI.lines[2]:IsShown(), false, "una fila visible")
		UI.SetFilter("all") UI.SetSort("cheap")
		eq(UI.visible[1].name, "Pies", "la más barata primero")
		UI.SetSort("gain")
		eq(UI.visible[1].name, "Arma", "la mayor mejora primero")
		UI.SetFilter("neck")
		eq(#UI.visible, 0, "ranura sin mejoras") eq(UI.note:GetText(), "Ninguna mejora en esta ranura", "aviso")
		UI.SetFilter("all") UI.SetSort("value")
	end)
end)
test("pestaña: textos vacíos y «cargando»", function()
	local saved = HUI.db.ahscan
	HUI.db.ahscan = nil
	withRows({}, 0, function()
		UI.Show()
		eq(UI.note:GetText(), "Pulsa ESCANEAR para leer la subasta", "sin escaneo")
		eq(UI.note:IsShown(), true, "visible")
	end)
	scanOf(LINK_PECHO, 900)
	withRows({}, 0, function()
		UI.Show()
		eq(UI.note:GetText(), "Nada en la subasta mejora tu equipo ahora", "escaneo sin filas")
	end)
	withRows(FAKE, 3, function()
		UI.Show()
		eq(UI.note:IsShown(), false, "con filas no hay aviso")
		eq(UI.loading:GetText(), "cargando… 3 piezas", "faltan datos") eq(UI.loading:IsShown(), true, "visible")
	end)
	withRows(FAKE, 0, function()
		UI.Show()
		eq(UI.loading:IsShown(), false, "sin faltantes")
	end)
	HUI.db.ahscan = saved
end)
test("pestaña: detalle de la fila elegida y mejor combinación sin piezas de nivel", function()
	local rows = { FAKE[1], FAKE[2], FAKE[3], fakeRow("Casco futuro", "head", 1, 50, 1, 0.1, "LEVEL", 27) }
	withRows(rows, 0, function()
		UI.Show()
		eq(UI.detail.name:GetText(), "Pecho", "la primera fila, de serie")
		eq(UI.detail.old:GetText(), "en vez de (vacío)", "ranura vacía")
		local gt, saved = env.GameTooltip, {}
		for _, m in ipairs({ "SetOwner", "SetHyperlink", "Show", "Hide" }) do
			saved[m] = rawget(gt, m)
			gt[m] = gt[m] or function() end
		end
		UI.lines[2].scripts.OnEnter(UI.lines[2])
		eq(UI.detail.name:GetText(), "Pies", "el ratón sobre otra fila")
		UI.lines[2].scripts.OnLeave(UI.lines[2])
		for m, f in pairs(saved) do gt[m] = f end
		for _, m in ipairs({ "SetOwner", "SetHyperlink", "Show", "Hide" }) do if saved[m] == nil then gt[m] = nil end end
		local today = {}
		for _, r in ipairs(rows) do if r.verdict ~= "LEVEL" then today[#today + 1] = r end end
		local picks = C.BestCombo(today, UP:Budget().avail)
		eq(#UI.picks, #picks, "la combinación de UpCore")
		for _, p in ipairs(UI.picks) do assert(p.verdict ~= "LEVEL", "sin piezas de nivel") end
		eq(UI.lines[4].verdict:GetText(), "NIVEL 27", "veredicto de nivel")
	end)
end)
test("pestaña: el interruptor de montura guarda y recalcula", function()
	local saved = HUI.db.upgrades
	HUI.db.upgrades = { mount = true }
	withRows(FAKE, 0, function(asked)
		UI.Show()
		local before = asked()
		eq(UI.mountText:GetText(), "Ahorro para la montura 50o", "texto")
		UI.mountBtn.scripts.OnClick(UI.mountBtn)
		eq(HUI.db.upgrades.mount, false, "guardado")
		eq(asked(), before + 1, "pide las filas otra vez")
		UI.mountBtn.scripts.OnClick(UI.mountBtn)
		eq(HUI.db.upgrades.mount, true, "y vuelta")
	end)
	HUI.db.upgrades = saved
end)
test("pestaña: ESCANEAR siempre disponible, salvo con un escaneo en marcha", function()
	local started = 0
	local realStart = S.Start
	S.Start = function() started = started + 1 return true end
	withRows(FAKE, 0, function()
		UI.Show()
		eq(UI.scanBtn.disabled, false, "activo") eq(UI.scanBtn.text:GetText(), "ESCANEAR", "texto")
		UI.scanBtn.scripts.OnClick(UI.scanBtn)
		eq(started, 1, "escanea")
		UI.scanBtn.scripts.OnClick(UI.scanBtn)
		eq(started, 2, "y otra vez, sin esperar 15 min")
	end)
	S.Start = realStart
end)
test("pestaña: al terminar el escaneo se recalcula", function()
	withRows(FAKE, 0, function(asked)
		UI.Show()
		local before = asked()
		S.OnDone()
		eq(asked(), before + 1, "nuevas filas")
	end)
end)
test("pestaña: clic en una fila abre la pieza en la vista de compra de Blizzard", function()
	local picked, searched
	local realSel = rawget(ah, "SelectBrowseResult")
	ah.SelectBrowseResult = function(_, r) picked = r end
	env.C_AuctionHouse.GetItemKeyInfo = function(k) if k.itemID == 4455 then return { itemName = "Capa" } end end
	env.AuctionHouseFrameDisplayMode = { Buy = "modo1" }
	ah.SearchBar = { SetSearchText = function(_, t) searched = t end, StartSearch = function() end }
	local row = fakeRow("Capa", "back", 15, 5, 1000, 5, "BUY")
	row.link, row.lv, row.sfx, row.price = "item:4455:0:0:0:0:0:0", 24, 14332, 1500
	local other = fakeRow("Otra", "back", 15, 5, 1000, 5, "BUY")
	other.link = "item:9999:0:0:0:0:0:0"
	local ok, err = pcall(withRows, { row, other }, 0, function()
		UI.Show()
		UI.lines[1].scripts.OnClick(UI.lines[1])
		eq(picked and picked.itemKey.itemID, 4455, "la pieza") eq(picked.itemKey.itemLevel, 24, "su nivel")
		eq(picked.itemKey.itemSuffix, 14332, "su variante") eq(picked.minPrice, 1500, "su precio")
		eq(UI.panel:IsShown(), false, "el panel se aparta") eq(searched, nil, "sin búsqueda por nombre")
		UI.Show()
		UI.lines[2].scripts.OnClick(UI.lines[2])
		eq(searched, "Otra", "sin datos de la variante: busca por nombre")
	end)
	ah.SelectBrowseResult, env.C_AuctionHouse.GetItemKeyInfo = realSel, nil
	ah.SearchBar, env.AuctionHouseFrameDisplayMode = nil, nil
	if not ok then error(err, 0) end
end)
test("pestaña: recuadros pintados con el estilo (nada blanco) y flecha que la fuente tiene", function()
	withRows(FAKE, 0, function()
		UI.Show()
		eq(UI.detail.scoreBox.bgT.alpha, 0.04, "fondo del puntaje apenas marcado")
		assert(UI.closeBtn.bgT.alpha ~= nil, "× pintado")
		assert(not UI.detail.score:GetText():find("→", 1, true), "sin flecha →")
		assert(UI.detail.score:GetText():find("»", 1, true), "con »")
	end)
end)
test("pestaña: con Auctionator, la pestaña va por LibAHTab sin tocar las de Blizzard", function()
	local made, selected = {}, nil
	local lib = {
		DoesIDExist = function(_, id) return made[id] ~= nil end,
		CreateTab = function(_, id, frame, text, header)
			made[id] = { frame = frame, text = text, header = header, button = stub.CreateFrame("Button") }
			frame:Hide()
		end,
		GetButton = function(_, id) return made[id] and made[id].button end,
		SetSelected = function(_, id) selected = id made[id].frame:Show() end,
	}
	local saveUI, saveAH, saveCF, saveLS = UP.UI, env.AuctionHouseFrame, env.CreateFrame, env.LibStub
	local ah2 = stub.CreateFrame("Frame")
	ah2.Tabs = { stub.CreateFrame("Button"), stub.CreateFrame("Button"), stub.CreateFrame("Button") }
	env.AuctionHouseFrame, env.CreateFrame = ah2, stub.CreateFrame
	env.LibStub = function(name) if name == "LibAHTab-1-0" then return lib end end
	local ok, err = pcall(function()
		local again = assert(loadfile(stub.root .. "Modules/UpgradesUI.lua"))
		setfenv(again, env)
		again("Enso", ns)
		local UI2 = UP.UI
		UI2.Build()
		eq(made.Enso.frame, UI2.panel, "la página es el panel") eq(made.Enso.text, "Enso · Mejoras", "texto")
		eq(UI2.tab, made.Enso.button, "su botón") eq(#ah2.Tabs, 3, "las de Blizzard intactas")
		UI2.Show()
		eq(selected, "Enso", "elegida por la biblioteca") eq(UI2.panel:IsShown(), true, "visible")
	end)
	UP.UI, env.AuctionHouseFrame, env.CreateFrame, env.LibStub = saveUI, saveAH, saveCF, saveLS
	if not ok then error(err, 0) end
end)
test("pestaña: buscar en la subasta lleva a Comprar sin comprar nada", function()
	local searched, started, mode = nil, 0, nil
	env.AuctionHouseFrameDisplayMode = { Buy = "modo1" }
	ah.SearchBar = { SetSearchText = function(_, t) searched = t end, StartSearch = function() started = started + 1 end }
	local realSet = ah.SetDisplayMode
	ah.SetDisplayMode = function(self, m) mode = m realSet(self, m) end
	withRows(FAKE, 0, function()
		UI.Show()
		UI.SearchInAH("Pecho")
		eq(mode, "modo1", "pestaña Comprar") eq(searched, "Pecho", "texto") eq(started, 1, "búsqueda")
		eq(UI.panel:IsShown(), false, "el panel se aparta")
	end)
	ah.SetDisplayMode, ah.SearchBar, env.AuctionHouseFrameDisplayMode = realSet, nil, nil
	printed = {}
	UI.SearchInAH("Pies")
	eq(printed[1], "Busca en la subasta: Pies", "sin buscador: solo el nombre")
end)

test("pestaña: buscar usa el nombre base del objeto (sin el sufijo «del Mono»)", function()
	local searched
	env.AuctionHouseFrameDisplayMode = { Buy = "modo1" }
	ah.SearchBar = { SetSearchText = function(_, t) searched = t end, StartSearch = function() end }
	local row = fakeRow("Capa del Mono", "back", 15, 5, 1000, 5, "BUY")
	row.link = "|cff1eff00|Hitem:4455:0:0:0:0:0:-17:0:26|h[Capa del Mono]|h|r"
	local realInfo = env.GetItemInfo
	local ok, err = pcall(withRows, { row }, 0, function()
		env.C_Item.GetItemNameByID = function(id) if id == 4455 then return "Capa" end end
		UI.Show()
		UI.detail.search.scripts.OnClick(UI.detail.search)
		eq(searched, "Capa", "C_Item.GetItemNameByID")
		env.C_Item.GetItemNameByID = nil
		env.GetItemInfo = function(x) if x == 4455 then return "Capa sin sufijo" end return realInfo(x) end
		UI.Show()
		UI.detail.search.scripts.OnClick(UI.detail.search)
		eq(searched, "Capa sin sufijo", "GetItemInfo(id)")
		env.GetItemInfo = realInfo
		UI.Show()
		UI.detail.search.scripts.OnClick(UI.detail.search)
		eq(searched, "Capa del Mono", "sin datos: el nombre de la fila")
	end)
	env.C_Item.GetItemNameByID, env.GetItemInfo = nil, realInfo
	ah.SearchBar, env.AuctionHouseFrameDisplayMode = nil, nil
	if not ok then error(err, 0) end
end)
test("pestaña: un valor por oro pequeño no sale como +0%", function()
	withRows({ fakeRow("Capa cara", "back", 15, 1, 300000, 0.0333, "PRICEY") }, 0, function()
		UI.Show()
		eq(UI.detail.per:GetText(), "+0,033% por cada oro gastado", "tres decimales")
	end)
end)
test("pestaña: cambiar equipo, nivel o talentos con la pestaña abierta la recalcula", function()
	withRows(FAKE, 0, function(asked)
		UI.Show()
		for _, ev in ipairs({ "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP", "CHARACTER_POINTS_CHANGED" }) do
			local before = asked()
			fire(ev, ev == "PLAYER_LEVEL_UP" and 26 or nil)
			runTimers()
			eq(asked(), before + 1, ev)
		end
		UI.Hide()
		local before = asked()
		fire("PLAYER_EQUIPMENT_CHANGED") runTimers()
		eq(asked(), before, "oculta: nada")
	end)
end)
test("pestaña: el veredicto sigue al disponible al dibujar (montura y oro)", function()
	local saved, realMoney = HUI.db.upgrades, env.GetMoney
	HUI.db.upgrades = { mount = true }
	local row = fakeRow("Pecho justo", "chest", 5, 10, 600000, 1, "PRICEY")
	row.usable = true
	local ok, err = pcall(withRows, { row }, 0, function()
		UI.Show()
		eq(UI.lines[1].verdict:GetText(), "CARO", "con la montura no cabe")
		UI.mountBtn.scripts.OnClick(UI.mountBtn)
		eq(UI.lines[1].verdict:GetText(), "COMPRAR", "sin la montura cabe, al instante")
		env.GetMoney = function() return 500000 end
		fire("PLAYER_MONEY")
		eq(UI.lines[1].verdict:GetText(), "CARO", "con menos oro")
	end)
	env.GetMoney, HUI.db.upgrades = realMoney, saved
	if not ok then error(err, 0) end
end)
test("pestaña: el escaneo espera fuera de la compra y de la pestaña de Enso", function()
	local mode = ah.displayMode
	env.AuctionHouseFrameDisplayMode = { Buy = "compra" }
	withRows(FAKE, 0, function()
		UI.Show()
		ah.displayMode = "venta" eq(ns.UpScan.Hold(), false, "nuestra pestaña a la vista")
		UI.panel:Hide()
		eq(ns.UpScan.Hold(), true, "vendiendo")
		ah.displayMode = "compra" eq(ns.UpScan.Hold(), false, "comprando")
		ah.displayMode = nil eq(ns.UpScan.Hold(), false, "sin modo")
	end)
	ah.displayMode, env.AuctionHouseFrameDisplayMode = mode, nil
end)
test("pestaña: ESCANEAR dice «escaneando…» hasta que termina el escaneo", function()
	withRows(FAKE, 0, function()
		fire("AUCTION_HOUSE_SHOW")
		UI.Show()
		pages = { { result(1234, 700) } }
		UI.scanBtn.scripts.OnClick(UI.scanBtn)
		eq(UI.scanBtn.text:GetText(), "escaneando…", "pedido") eq(UI.scanBtn.disabled, true, "desactivado")
		page() runTimers()
		eq(UI.scanBtn.text:GetText(), "ESCANEAR", "terminado: libre otra vez") eq(UI.scanBtn.disabled, false, "activo")
		UI.scanBtn.scripts.OnClick(UI.scanBtn)
		env.C_AuctionHouse.SendBrowseQuery({ searchString = "espada" })
		eq(UI.scanNote:GetText(), "se cortó · pulsa ESCANEAR", "cortado por otra búsqueda")
		eq(UI.scanBtn.disabled, false, "se puede repetir")
	end)
	fire("AUCTION_HOUSE_CLOSED") runTimers()
end)

---------------------------------------------------------------------------
-- Columna «Enso» en la búsqueda de Blizzard
---------------------------------------------------------------------------
-- enlaces pelados, como los arma la columna a partir de itemKey
-- la pieza como la guarda el escaneo: el objeto pelado (el sufijo de la búsqueda no cuenta)
local function bare(id) return "item:" .. id .. ":0:0:0:0:0:0" end
-- peto puesto 2 de 20 puntos: +2,4 de agilidad = +12%
GEAR[bare(1234, -17)] = { "INVTYPE_CHEST", 20, 0, { [AGI] = 4.4 } }
GEAR[bare(4321)] = { "INVTYPE_CHEST", 20, 0, { [AGI] = 9 } }
TIPS[bare(4321)] = { { "Mallas", 1, 0.125, 0.125 } }
GEAR[bare(2727)] = { "INVTYPE_CHEST", 27, 0, { [AGI] = 9 } }
TIPS[bare(2727)] = { { "Requiere nivel 27", 1, 0.125, 0.125 } }
GEAR[bare(2929)] = { "INVTYPE_CHEST", 29, 0, { [AGI] = 9 } }
GEAR[bare(1111)] = { "INVTYPE_CHEST", 20, 0, { [AGI] = 1 } }
GEAR[bare(7777)] = { "", 0, 0, {} } -- consumible

local function browse(fn)
	local saved = HUI.db.upgrades
	HUI.db.upgrades = { nextLevels = true }
	UP:Invalidate()
	local ok, err = pcall(fn)
	HUI.db.upgrades = saved
	if not ok then error(err, 0) end
end

test("columna: texto por resultado", function()
	browse(function()
		local text, r = UI.BrowseText({ itemID = 1234, itemSuffix = -17 })
		eq(text, "+12%", "mejora") eq(r, HUI.colors.accent[1], "acento")
		text, r = UI.BrowseText({ itemID = 4321 })
		eq(text, "—", "no sirve") eq(r ~= HUI.colors.accent[1], true, "gris")
		eq((UI.BrowseText({ itemID = 2727 })), "niv. 27", "nivel futuro")
		eq((UI.BrowseText({ itemID = 2929 })), "—", "más allá de nivel + 2")
		eq((UI.BrowseText({ itemID = 1111 })), "—", "no mejora")
		eq(UI.BrowseText({ itemID = 7777 }), nil, "no es equipo")
		HUI.db.upgrades.nextLevels = false
		eq((UI.BrowseText({ itemID = 2727 })), "—", "sin próximos niveles")
		HUI.db.upgrades.minGain = 13
		eq((UI.BrowseText({ itemID = 1234, itemSuffix = -17 })), "—", "bajo la mejora mínima")
		HUI.db.upgrades = { column = false }
		eq(UI.BrowseText({ itemID = 1234, itemSuffix = -17 }), nil, "apagada")
		HUI.db.upgrades = { enabled = false }
		eq(UI.BrowseText({ itemID = 1234, itemSuffix = -17 }), nil, "módulo apagado")
	end)
end)
test("mejoras: otra copia de lo que llevas puesto no sale en ninguna vista", function()
	browse(function()
		local key = S.Key(LINK_ANILLO_A)
		local id, suffix = key:match("^(%d+):(-?%d+)$")
		local copy = bare(id, suffix) -- el anillo fuerte, a la venta
		GEAR[copy] = GEAR[LINK_ANILLO_A]
		scan({ [key] = { link = copy, price = 100 } })
		local got
		UP:Rows(function(rows) got = rows end)
		runTimers()
		local res = UP:Evaluate(copy, UP:State())
		local text = UI.BrowseText({ itemID = tonumber(id), itemSuffix = tonumber(suffix) })
		local tip = UP:TooltipLines(copy)
		GEAR[copy], HUI.db.ahscan = nil, nil
		eq(res, nil, "Evaluate: nil")
		eq(#got, 0, "ni en la pestaña ni en la combinación")
		eq(text, "—", "columna: equipo que no mejora")
		eq(tip, nil, "tooltip callado")
	end)
end)
test("mejoras: /enso mejoras diag cuenta dónde quedan las piezas", function()
	browse(function()
		scan({ ["1234:0"] = { link = bare(1234), price = 1 }, ["4321:0"] = { link = bare(4321), price = 1 },
			["5151:0"] = { link = bare(5151), price = 1 } })
		local out = cmd("diag")
		HUI.db.ahscan = nil
		assert(out:find("Diagnóstico: 3 piezas · 1 mejoran · 1 sin datos · 1 no mejoran o no te sirven", 1, true), out)
	end)
end)
test("mejoras: el escaneo con item strings pelados sirve a filas, tooltip y comando", function()
	browse(function()
		local s = bare(1234, -17)
		scan({ ["1234:0"] = { link = s, price = 64000 } })
		local got
		UP:Rows(function(rows) got = rows end)
		runTimers()
		eq(#got, 1, "fila") eq(got[1].link, s, "con su item string") eq(got[1].price, 64000, "precio")
		eq(#UP:TooltipLines(s), 2, "tooltip con el precio, por clave")
		local realInfo = env.GetItemInfo
		local pretty = "|cff1eff00|H" .. s .. "|h[Peto del Mono]|h|r"
		env.GetItemInfo = function(x) if x == s then return "Peto del Mono", pretty end return realInfo(x) end
		local out = cmd("escaneo")
		env.GetItemInfo = realInfo
		HUI.db.ahscan = nil
		assert(out:find("1234:0 · " .. pretty .. " · ", 1, true), "el comando muestra el enlace completo: " .. out)
	end)
end)
test("columna: sin datos no dice nada y los pide una sola vez", function()
	local asked, real = {}, env.C_Item.RequestLoadItemDataByID
	env.C_Item.RequestLoadItemDataByID = function(id) asked[#asked + 1] = id end
	browse(function()
		UP:State() asked = {}
		eq(UI.BrowseText({ itemID = 8888 }), nil) eq(UI.BrowseText({ itemID = 8888 }), nil)
		eq(#asked, 1, "una petición") eq(asked[1], 8888, "el objeto")
	end)
	env.C_Item.RequestLoadItemDataByID = real
end)

-- fila de la lista de Blizzard: TableBuilder le pone rowData
local function browseRow(id, suffix)
	local row = stub.CreateFrame("Button")
	if id then row.rowData = { itemKey = { itemID = id, itemSuffix = suffix } } end
	return row
end
local function label(row)
	for _, c in ipairs(row.children) do
		if c.kind == "FontString" then return c end
	end
end
local function shownText(row)
	local fs = label(row)
	return fs and fs:IsShown() and fs:GetText() or nil
end

test("columna: sin la estructura de Blizzard no engancha ni da error", function()
	fire("AUCTION_HOUSE_SHOW")
	for _, frame in ipairs({ {}, { ItemList = {} }, { ItemList = { ScrollBox = {} } } }) do
		ah.BrowseResultsFrame = frame
		fire("AUCTION_HOUSE_SHOW")
	end
	eq(UI.browseHooked, nil, "nada enganchado")
	fire("GET_ITEM_INFO_RECEIVED")
	fire("AUCTION_HOUSE_CLOSED")
	runTimers()
	ah.BrowseResultsFrame = nil
end)
test("columna: las filas visibles llevan su texto, también al desplazar", function()
	browse(function()
		local rows = { browseRow(1234, -17), browseRow(4321), browseRow(7777), browseRow() }
		rows[2].GetElementData = function() return { index = 2 } end -- sin itemKey: vale rowData
		local broken = browseRow(1234, -17)
		broken.GetElementData = function() error("fila rota") end
		table.insert(rows, 1, broken)
		env.geterrorhandler = function() return function() end end
		local callbacks, passes, refreshed = {}, 0, 0
		local box = {
			ForEachFrame = function(_, f) passes = passes + 1 for _, r in ipairs(rows) do f(r) end end,
			RegisterCallback = function(_, event, fn, owner) callbacks[event] = function() fn(owner) end end,
		}
		local list = { ScrollBox = box, RefreshScrollFrame = function() refreshed = refreshed + 1 end }
		ah.BrowseResultsFrame = { ItemList = list }
		fire("AUCTION_HOUSE_SHOW") fire("AUCTION_HOUSE_SHOW")
		list:RefreshScrollFrame()
		eq(refreshed, 1, "el de Blizzard sigue corriendo") eq(passes, 1, "enganchado una vez")
		eq(shownText(rows[2]), "+12%", "mejora") eq(shownText(rows[3]), "—", "no sirve")
		eq(shownText(rows[4]), nil, "consumible") eq(shownText(rows[5]), nil, "fila vacía")
		eq(select(2, label(rows[2]):GetPoint(1)), rows[2], "anclado a la fila")
		for k in pairs(rows[2]) do
			assert(k ~= "enso" and k ~= "label", "sin campos en el marco de Blizzard")
		end

		-- desplazar reutiliza la fila: el texto se rehace
		rows[2].rowData = { itemKey = { itemID = 2727 } }
		assert(callbacks.OnDataRangeChanged, "callback de desplazamiento")
		callbacks.OnDataRangeChanged()
		eq(shownText(rows[2]), "niv. 27", "al desplazar")
		local fs = label(rows[2])
		rows[2].rowData = nil
		callbacks.OnDataRangeChanged()
		eq(shownText(rows[2]), nil, "sin itemKey se oculta") eq(label(rows[2]), fs, "un solo texto por fila")

		-- datos que llegan: refresco agrupado
		runTimers()
		passes = 0
		fire("GET_ITEM_INFO_RECEIVED") fire("GET_ITEM_INFO_RECEIVED") fire("GET_ITEM_INFO_RECEIVED")
		eq(passes, 0, "no al instante")
		runTimers()
		eq(passes, 1, "una pasada")

		HUI.db.upgrades.column = false
		list:RefreshScrollFrame()
		eq(shownText(rows[3]), nil, "columna apagada")

		fire("AUCTION_HOUSE_CLOSED")
		ah.shown = false
		passes = 0
		fire("GET_ITEM_INFO_RECEIVED")
		runTimers()
		eq(passes, 0, "con la subasta cerrada no")
		ah.shown = true
	end)
	ah.BrowseResultsFrame, env.geterrorhandler = nil, nil
end)

test("columna y tooltip: el veredicto lo decide solo UpCore.Verdict", function()
	browse(function()
		local real = C.Verdict
		local verdict
		C.Verdict = function() return verdict end
		local ok, err = pcall(function()
			local key = { itemID = 1234, itemSuffix = -17 }
			local link = bare(1234, -17)
			for _, v in ipairs({ "BUY", "PRICEY" }) do
				verdict = v
				eq((UI.BrowseText(key)), "+12%", v)
				assert(UP:TooltipLines(link)[1][1]:find("mejora +%s%% (%s)", 1, true) or
					UP:TooltipLines(link)[1][1]:find("mejora +12%", 1, true), v .. " en el tooltip")
			end
			verdict = "LEVEL"
			eq((UI.BrowseText(key)), "niv. 20", "columna de nivel")
			assert(UP:TooltipLines(link)[1][1]:find("al nivel 20", 1, true), "tooltip de nivel")
			verdict = nil
			eq((UI.BrowseText(key)), "—", "sin veredicto")
			eq(UP:TooltipLines(link), nil, "tooltip sin línea")
		end)
		C.Verdict = real
		if not ok then error(err, 0) end
	end)
end)

test("columna: el error de una fila se avisa una vez por visita y las demás siguen", function()
	browse(function()
		local reported = {}
		env.geterrorhandler = function() return function(err) reported[#reported + 1] = err end end
		local real = UI.BrowseText
		UI.BrowseText = function(key)
			if key and key.itemID == 666 then error("fila mala") end
			return real(key)
		end
		local ok, err = pcall(function()
			local rows = { browseRow(666), browseRow(1234, -17), browseRow(666), browseRow(4321) }
			local list = { ScrollBox = { ForEachFrame = function(_, f) for _, r in ipairs(rows) do f(r) end end },
				RefreshScrollFrame = function() end }
			ah.BrowseResultsFrame = { ItemList = list }
			UI.browseHooked = nil
			fire("AUCTION_HOUSE_SHOW")
			list:RefreshScrollFrame() list:RefreshScrollFrame()
			eq(#reported, 1, "una sola vez")
			assert(tostring(reported[1]):find("fila mala", 1, true), "con el error")
			eq(shownText(rows[2]), "+12%", "la siguiente") eq(shownText(rows[4]), "—", "y la otra")
			fire("AUCTION_HOUSE_CLOSED") fire("AUCTION_HOUSE_SHOW")
			list:RefreshScrollFrame()
			eq(#reported, 2, "en la visita siguiente, otra vez")
			fire("AUCTION_HOUSE_CLOSED")
			runTimers()
		end)
		UI.BrowseText, env.geterrorhandler, ah.BrowseResultsFrame = real, nil, nil
		if not ok then error(err, 0) end
	end)
end)

test("configuración: estadísticas que se muestran para el pícaro", function()
	UP:Invalidate()
	local st = UP:State()
	local keys = UP:WeightKeys(st)
	eq(keys[1], AGI, "agilidad primero")
	eq(keys[#keys], "DPS_MELEE", "DPS al final")
	local series = C.WeightsFor(st.class, st.tree, nil)
	local n = 0
	for _, w in pairs(series) do if w > 0 then n = n + 1 end end
	eq(#keys, n, "todas las de peso de serie > 0")
	for _, k in ipairs(keys) do assert((series[k] or 0) > 0, "peso 0: " .. k) end
end)
test("configuración: las estadísticas salen de los pesos de serie, no de los personalizados", function()
	HUI.char.upWeights = { ["ROGUE:2"] = { [AGI] = 0, ITEM_MOD_SPIRIT_SHORT = 3 } }
	UP:Invalidate()
	local keys = UP:WeightKeys(UP:State())
	eq(keys[1], AGI, "en 0 sigue en la página")
	for _, k in ipairs(keys) do assert(k ~= "ITEM_MOD_SPIRIT_SHORT", "espíritu no es de serie") end
	HUI.char.upWeights = nil
	UP:Invalidate()
end)
test("configuración: toda estadística de serie tiene sitio en el orden", function()
	for class, trees in pairs(ns.STAT_WEIGHTS.trees) do
		for tree = 0, #trees do
			local st = { class = class, tree = tree > 0 and tree or nil }
			local n = 0
			for _, w in pairs(C.WeightsFor(st.class, st.tree, nil)) do if w > 0 then n = n + 1 end end
			eq(#UP:WeightKeys(st), n, class .. " " .. tree)
		end
	end
end)
test("configuración: cambiar un peso a mitad de una pasada recalcula para quien se suma", function()
	local items = { a = { link = LINK_PECHO, price = 50000 } }
	for i = 1, 400 do items["p" .. i] = { link = LINK_PEOR, price = 10 } end
	HUI.db.ahscan = { ["Reino-Horde"] = { t = now, n = 401, items = items } }
	UP:Invalidate()
	local first, second
	UP:Rows(function(rows) first = first or rows end)
	timers.fire()
	HUI.char.upWeights = { ["ROGUE:2"] = { [AGI] = 0, [STA] = 0 } }
	UP:Invalidate()
	UP:Rows(function(rows) second = rows end)
	runTimers()
	eq(#first, 1, "con los pesos de antes")
	eq(#second, 0, "con los pesos nuevos no mejora nada")
	HUI.char.upWeights, HUI.db.ahscan = nil, nil
	UP:Invalidate()
end)

---------------------------------------------------------------------------
-- Página de Config.lua: el archivo entero no se puede cargar aquí, así que se
-- ejecutan trozos suyos (Slider, la página UPGRADES y FilterNav) con marcos
-- falsos.
---------------------------------------------------------------------------
local CONFIG = assert(io.open(stub.root .. "Modules/Config.lua")):read("*a")
local function slice(from, to)
	local a = assert(CONFIG:find(from, 1, true), from)
	local b = assert(CONFIG:find(to, a, true), to)
	return CONFIG:sub(a, b - 1)
end

-- marco falso: guarda scripts y texto; el resto de métodos no hace nada
local function widget()
	local w = { scripts = {}, shown = true, text = "" }
	return setmetatable(w, { __index = function(_, k)
		if k == "SetScript" then return function(self, e, f) self.scripts[e] = f end end
		if k == "SetText" then return function(self, t) self.text = t end end
		if k == "GetText" then return function(self) return self.text end end
		if k == "SetShown" then return function(self, v) self.shown = v and true or false end end
		if k == "SetHeight" then return function(self, h) self.height = h end end
		if k == "SetPoint" then return function(self, ...) self.point = { ... } end end
		if k == "IsShown" then return function(self) return self.shown end end
		if k == "HasFocus" then return function() return false end end
		if k == "GetEffectiveScale" then return function() return 1 end end
		if k == "GetLeft" then return function() return 0 end end
		if k == "GetWidth" then return function() return 100 end end
		if k == "CreateTexture" then return function() return widget() end end
		if k:match("^%u") then return function() end end
	end })
end

local function sliderEnv()
	local made = {}
	local e = setmetatable({
		CreateFrame = function(kind) local w = widget() w.kind = kind made[#made + 1] = w return w end,
		M = {}, C = setmetatable({}, { __index = function() return {} end }),
		HB = setmetatable({}, { __index = function() return {} end }), HUI = { FS = function() return 10 end },
		BG = function() end, BD = function() end, C_Timer = { After = function() end },
		cursor = 0,
	}, { __index = _G })
	e.GetCursorPosition = function() return e.cursor end
	local chunk = assert(loadstring(slice("local function Slider(", "\n-- Etiqueta:") .. "\nreturn Slider"))
	setfenv(chunk, e)
	local Slider = chunk()
	return function(...)
		made = {}
		local holder = Slider({}, ...)
		local bar, box
		for _, w in ipairs(made) do
			if w.kind == "StatusBar" then bar = w elseif w.kind == "EditBox" then box = w end
		end
		return holder, bar, box
	end, e
end

local function upgradesPage()
	local newSlider, se = sliderEnv()
	local page = { sliders = {}, applied = 0, saved = {} }
	local up = { UI = { Refresh = function() page.applied = page.applied + 1 end } }
	local weights = ns.STAT_WEIGHTS.arch.TANK
	function up:State()
		local custom = page.HUI.char.upWeights and page.HUI.char.upWeights["WARRIOR:3"]
		return { class = "WARRIOR", tree = 3, weights = C.WeightsFor("WARRIOR", 3, custom) }
	end
	function up:WeightKeys(st) return UP:WeightKeys(st) end
	function up:Cfg(k)
		local v = page.HUI.db.upgrades[k]
		if v == nil then return ({ minGain = 0.5, trainLevels = 2, mountGold = 50, mount = true })[k] end
		return v
	end
	function up:Invalidate() end
	up.TreeName = function() return "Protección" end
	page.HUI = { db = {}, char = {}, modules = { Upgrades = up } }
	local e = setmetatable({
		L = ns.L, CW = 640, CF = {}, HUI = page.HUI,
		Label = function() return widget() end, Section = function() end, Button = function() return widget() end,
		Choice = function() return widget() end,
		Slider = function(_, ...)
			local holder, bar, box = newSlider(...)
			page.sliders[#page.sliders + 1] = { holder = holder, bar = bar, box = box }
			return holder
		end,
		UnitClass = function() return "Guerrero", "WARRIOR" end,
	}, { __index = _G })
	local chunk = assert(loadstring(slice("local PSEUDO_STATS", "-- OBJECTIVES: la piel"):gsub("%-%-%-+%s*$", "")))
	setfenv(chunk, e)
	chunk()
	e.CF:BuildUpgrades({})
	page.CF, page.env = e.CF, se
	-- soltar el ratón en la posición del valor v (carril falso de 100 px de 0 a max)
	function page:release(s, v, max) se.cursor = v / max * 100 s.bar.scripts.OnMouseUp(s.bar) end
	function page:weight(key)
		for _, row in ipairs(self.CF.upRows) do
			if row.key == key then
				for _, s in ipairs(self.sliders) do if s.holder == row.slider then return s end end
			end
		end
		error("sin fila " .. key)
	end
	return page
end

test("configuración: la casilla de un peso muestra exactamente lo que guarda", function()
	local page = upgradesPage()
	for _, row in ipairs(page.CF.upRows) do
		if row.key then
			local s = page:weight(row.key)
			local series = ns.STAT_WEIGHTS.arch.TANK[row.key]
			eq(tonumber(s.box.text), series, row.key .. " en la casilla")
			s.box.scripts.OnEditFocusLost(setmetatable({ HighlightText = function() end }, { __index = s.box }))
			s.box.scripts.OnEnterPressed(s.box)
		end
	end
	eq(page.HUI.char.upWeights, nil, "sin cambios no escribe")
	eq(page.applied, 0, "ni recalcula")
end)
test("configuración: soltar el deslizador sin moverlo no escribe; moverlo sí", function()
	local page = upgradesPage()
	local armor = page:weight("RESISTANCE0_NAME")
	page:release(armor, 0.05, 3) -- encima del tirador: el paso más cercano es el de siempre
	eq(page.HUI.char.upWeights, nil, "sin cambio real")
	eq(tonumber(armor.box.text), 0.05, "sigue mostrando 0,05")
	page:release(armor, 0.5, 3)
	eq(page.HUI.char.upWeights["WARRIOR:3"].RESISTANCE0_NAME, 0.5, "movido")
	eq(page.applied, 1, "recalcula")
	armor.box.text = "0"
	armor.box.scripts.OnEnterPressed(armor.box)
	eq(page.HUI.char.upWeights["WARRIOR:3"].RESISTANCE0_NAME, 0, "escrito a mano")
end)
test("configuración: un ajuste que no cambia no se escribe ni recalcula", function()
	local page = upgradesPage()
	local train
	for _, s in ipairs(page.sliders) do if s.box.text == "2" then train = s end end
	page:release(train, 2, 5)
	eq(page.HUI.db.upgrades.trainLevels, nil, "sin escribir") eq(page.applied, 0, "sin recalcular")
	page:release(train, 4, 5)
	eq(page.HUI.db.upgrades.trainLevels, 4, "cambiado") eq(page.applied, 1, "recalcula")
end)
test("configuración: nombre del árbol en un solo sitio (orden clásico y moderno)", function()
	eq(UP.TreeName(2), "Árbol2", "clásico")
	local classic = env.GetTalentTabInfo
	env.GetTalentTabInfo = function(i) return 100 + i, "Árbol" .. i end
	eq(UP.TreeName(3), "Árbol3", "moderno")
	env.GetTalentTabInfo = classic
	for _, path in ipairs({ "Modules/UpgradesUI.lua", "Modules/Config.lua" }) do
		local src = assert(io.open(stub.root .. path)):read("*a")
		assert(src:find("UP.TreeName(", 1, true), path .. " no usa UP.TreeName")
	end
end)

-- barra lateral: devuelve el borde inferior de la última fila y sus filas
local function sidebar(sizes)
	local groups, items = {}, {}
	for g, n in ipairs(sizes) do
		local gb = widget()
		gb.items = {}
		for i = 1, n do
			local it = widget()
			it.name, it.hit = "P" .. g .. "_" .. i, widget()
			gb.items[i] = it
			items[#items + 1] = it
		end
		groups[g] = gb
	end
	local e = setmetatable({ CF = { navGroups = groups, pages = setmetatable({}, { __index = function() return {} end }) },
		H = 760, HEADER_H = 58, Norm = string.lower }, { __index = _G })
	local chunk = assert(loadstring(slice("function CF:FilterNav(q)", "function CF:UpdateScrollbar")))
	setfenv(chunk, e)
	chunk()
	e.CF:FilterNav("")
	local last = items[#items]
	return -last.point[3] + (last.height or 24), items
end

test("configuración: la barra lateral solo se junta si la última fila pisaría el pie", function()
	-- la barra mide 684 px y el pie ocupa los 32 de abajo
	local bottom, items = sidebar({ 6, 4, 5, 5 }) -- 20 páginas: ya cabían
	eq(bottom, 645, "como antes")
	eq(-items[2].point[3] + items[1].point[3], 27, "paso de siempre")
	eq(items[1].height or 24, 24, "alto de siempre")
	for _, sizes in ipairs({ { 6, 4, 6, 5 }, { 6, 5, 6, 5 }, { 6, 5, 7, 5 } }) do
		local low = sidebar(sizes)
		assert(low <= 652, "pisa el pie: " .. low)
	end
end)
