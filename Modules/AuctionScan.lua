-- Enso · Mejoras en la subasta: escaneo propio (WoW Forever). Usa la búsqueda
-- normal de la subasta (la del botón Buscar) filtrada a armas y armaduras y
-- pide páginas hasta tenerla entera: no tiene la espera de 15 min de la lista
-- completa (ReplicateItems). Guarda por reino-facción el precio más bajo de
-- cada pieza de equipo, una entrada por objeto: el sufijo de la búsqueda de
-- Forever no es el del enlace (las variantes salían iguales, con precios
-- distintos). Del más barato se guardan nivel y sufijo, para abrirlo en la
-- vista de compra de Blizzard. Nunca compra nada.
local _, ns = ...

local S = {}
ns.UpScan = S

S.KEEP = 30 * 86400 -- los escaneos de otros reinos se olvidan tras 30 días
S.TIMEOUT = 90 -- segundos: un escaneo que no termina se corta (lo anterior queda)
S.RETRY_WAIT = 4 -- segundos antes de reintentar un escaneo que otra búsqueda cortó
S.gen = 0 -- sube con cada escaneo terminado
S.reading = false -- en marcha: desde pedir la búsqueda hasta guardarla
S.HOLD_POLL = 0.5 -- segundos entre miradas mientras el escaneo está en pausa
S.Hold = nil -- función (UpgradesUI): true = ahora no se pide nada (estás vendiendo)
S.lastAbort = nil -- por qué se cortó el último ("closed", "other", "failure", "timeout")

local BATCH = 1000 -- filas leídas por cuadro
local CLASS_WEAPON, CLASS_ARMOR = 2, 4

local frame, open
local token = 0 -- cambia con cada escaneo y al cortarlo: lo viejo no hace nada
local phase -- "send" (esperando turno para pedir), "page" (pidiendo páginas), "rows" (leyendo)
local waiting -- "send" o "more": se espera AUCTION_HOUSE_THROTTLED_SYSTEM_READY
local ours = false -- la SendBrowseQuery en curso es la nuestra
local held = 0 -- segundos en pausa del escaneo en marcha: no cuentan como tardanza
local polling = false -- ya hay una mirada pendiente de la pausa
local retries = 0 -- reintentos que le quedan al escaneo en marcha si otra búsqueda lo corta

-- "itemID:suffixID" (el sufijo aleatorio es el 8.º campo del item string)
function S.Key(link)
	local str = link and link:match("item:([-%d:]*)")
	if not str then return nil end
	local fields = {}
	for field in (str .. ":"):gmatch("([^:]*):") do fields[#fields + 1] = field end
	local id = tonumber(fields[1])
	if not id then return nil end
	return id .. ":" .. (tonumber(fields[7]) or 0)
end

-- El enlace con que se guarda una pieza: el item string completo, sin
-- variante. La forma corta "item:ID" no le sirve al juego para todo (con ella
-- casi ninguna pieza llegaba a tener datos).
function S.Bare(id)
	return "item:" .. id .. ":0:0:0:0:0:0"
end

function S.ItemID(link)
	return tonumber(link and link:match("item:(%-?%d+)"))
end

-- La pieza del escaneo de un enlace: por variante y, si no está, por objeto
-- (un enlace real con sufijo aleatorio también encuentra su objeto).
function S.Lookup(link)
	local data = S.Data()
	local items = data and data.items
	if not items then return nil end
	local key = S.Key(link)
	local item = key and items[key]
	if item then return item end
	local id = S.ItemID(link)
	return id and items[id .. ":0"] or nil
end

function S.RealmKey()
	return GetRealmName() .. "-" .. (UnitFactionGroup("player"))
end

function S.Data()
	local all = ns.HUI.db.ahscan
	return all and all[S.RealmKey()] or nil
end

local function isGear(itemID)
	local _, _, _, equipLoc, _, classID = C_Item.GetItemInfoInstant(itemID)
	return (classID == CLASS_WEAPON or classID == CLASS_ARMOR) and ns.UpCore.SLOTS[equipLoc] ~= nil
end

local function ready()
	local f = C_AuctionHouse.IsThrottledMessageSystemReady
	return not f or f()
end

local function query()
	local E = Enum and Enum.AuctionHouseSortOrder
	return {
		searchString = "",
		sorts = { { sortOrder = E and E.Price or 0, reverseSort = false } },
		filters = {},
		itemClassFilters = { { classID = CLASS_WEAPON }, { classID = CLASS_ARMOR } },
	}
end

local function stop()
	token = token + 1
	S.reading, phase, waiting, polling = false, nil, nil, false
end

local function finish(items)
	local n = 0
	for _ in pairs(items) do n = n + 1 end
	stop()
	local db = ns.HUI.db
	db.ahscan = db.ahscan or {}
	db.ahscan[S.RealmKey()] = { t = time(), n = n, items = items }
	S.gen = S.gen + 1
	if S.OnDone then S.OnDone() end
end

-- Cortado: los datos anteriores quedan como estaban. Si lo cortó otra
-- búsqueda (Blizzard u otro addon al abrir la subasta) y le quedan
-- reintentos, vuelve a empezar al rato.
local function abort(why)
	if not S.reading then return end
	stop()
	S.lastAbort = why
	if (why == "other" or why == "failure") and retries > 0 then
		local left, mine = retries - 1, token
		C_Timer.After(S.RETRY_WAIT, function()
			if mine == token and open and not S.reading then S.Start(left) end
		end)
	end
	if S.OnDone then S.OnDone() end
end

-- Lee todas las filas por partes (sin trabar el juego) y guarda.
local function readAll()
	phase = "rows"
	local mine = token
	local results = C_AuctionHouse.GetBrowseResults() or {}
	local items, at = {}, 0
	local function step()
		if mine ~= token then return end
		for i = at + 1, math.min(at + BATCH, #results) do
			local r = results[i]
			local key, price = r and r.itemKey, r and r.minPrice
			if key and key.itemID and price and price > 0 and isGear(key.itemID) then
				local k = key.itemID .. ":0"
				if not items[k] or price < items[k].price then
					items[k] = { link = S.Bare(key.itemID), price = price,
						lv = tonumber(key.itemLevel), sfx = tonumber(key.itemSuffix) }
				end
			end
		end
		at = at + BATCH
		if at < #results then C_Timer.After(0, step) else finish(items) end
	end
	C_Timer.After(0, step)
end

-- El juego da un solo cupo de mensajes para toda la subasta: pedir páginas
-- mientras vendes hacía salir «You're doing that too fast» al publicar. En
-- pausa no se pide nada; al volver, el escaneo sigue donde iba.
local resume
local function paused(what)
	if not (S.Hold and S.Hold()) then return false end
	waiting = what
	if not polling then
		polling = true
		local mine, since = token, time()
		C_Timer.After(S.HOLD_POLL, function()
			if mine ~= token then return end
			polling = false
			held = held + (time() - since)
			resume()
		end)
	end
	return true
end

-- Llegó una página: la siguiente, o leer si ya está entera.
local function more()
	if C_AuctionHouse.HasFullBrowseResults() then return readAll() end
	if paused("more") then return end
	if not ready() then
		waiting = "more"
		return
	end
	waiting = nil
	C_AuctionHouse.RequestMoreBrowseResults()
end

local function send()
	if paused("send") then return end
	if not ready() then
		waiting = "send"
		return
	end
	waiting, phase = nil, "page"
	ours = true
	local ok = pcall(C_AuctionHouse.SendBrowseQuery, query())
	ours = false
	if not ok then abort("failure") end
end

function resume()
	if waiting == "send" then send() elseif waiting == "more" then more() end
end

-- again = reintentos si otra búsqueda lo corta (el escaneo al abrir pone 2)
function S.Start(again)
	if not open then return false, "closed" end
	if S.reading then return false, "busy" end
	retries = tonumber(again) or 0
	token = token + 1
	S.reading, S.lastAbort, phase = true, nil, "send"
	held = 0
	local mine, started = token, time()
	local function expire()
		if mine ~= token then return end
		local left = S.TIMEOUT + held - (time() - started)
		if left <= 0 then
			abort("timeout")
		elseif held > 0 then
			C_Timer.After(left, expire)
		end
	end
	C_Timer.After(S.TIMEOUT, expire)
	send()
	return true
end

-- Otra búsqueda (Blizzard, otro addon o un clic en la lista) reemplaza las
-- filas de la nuestra: el escaneo se corta.
local function foreign()
	if not ours then abort("other") end
end

local function onEvent(_, event)
	if event == "AUCTION_HOUSE_SHOW" then
		open = true
	elseif event == "AUCTION_HOUSE_CLOSED" then
		open = false
		abort("closed")
	elseif not S.reading then
		return
	elseif event == "AUCTION_HOUSE_BROWSE_FAILURE" then
		abort("failure")
	elseif event == "AUCTION_HOUSE_THROTTLED_SYSTEM_READY" then
		if not polling then resume() end
	elseif phase == "page" then
		-- AUCTION_HOUSE_BROWSE_RESULTS_UPDATED / _ADDED
		more()
	end
end

-- Olvida los escaneos de reino-facción de hace más de S.KEEP y pasa los
-- enlaces cortos ("item:ID", de una versión anterior) a la forma completa.
local function prune()
	local all = ns.HUI.db.ahscan
	if type(all) ~= "table" then return end
	local oldest = time() - S.KEEP
	for key, data in pairs(all) do
		if type(data) ~= "table" or type(data.t) ~= "number" or data.t < oldest then
			all[key] = nil
		elseif type(data.items) == "table" then
			for _, item in pairs(data.items) do
				local id = type(item) == "table" and type(item.link) == "string" and item.link:match("^item:(%d+)$")
				if id then item.link = S.Bare(id) end
			end
		end
	end
end

function S.Init()
	if frame or not ns.HUI.IS_FOREVER then return end
	prune()
	ns.HUI.db.ahscanStart = nil -- la espera de 15 min del escaneo anterior ya no existe
	frame = CreateFrame("Frame")
	frame:SetScript("OnEvent", onEvent)
	ns.HUI:SafeRegister(frame, "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED",
		"AUCTION_HOUSE_BROWSE_RESULTS_ADDED", "AUCTION_HOUSE_BROWSE_FAILURE", "AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
	if hooksecurefunc and C_AuctionHouse then
		for _, name in ipairs({ "SendBrowseQuery", "SearchForFavorites", "SearchForItemKeys" }) do
			if C_AuctionHouse[name] then hooksecurefunc(C_AuctionHouse, name, foreign) end
		end
	end
end
