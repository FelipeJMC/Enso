-- Enso · IP-1 DataBar
-- Barra superior: ● IP-1 | ● TIME 20:20 | ● 76 FPS 60 MS | ● FR 28 | ● GLD 1 | ● SPEC PALADIN | ● POS 49.9 77.9

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local DataBar = HUI:NewModule("DataBar")

local BAR_H = 34 -- más alta: profesiones con barra y el micromenú caben sin apretar
local floor, format = math.floor, string.format

-- ALEGRE (2026-12-10): sin LED; cada dato con su color (burbuja + icono +
-- etiqueta), barra más alta y letra más grande. El estado (aviso/alerta)
-- pasa al color del valor.
local AL_BAR_H = 40
-- MINIMAL (2026-12-22): más alta y con letra más grande (referencia: la barra
-- de EllesmereUI, ~30 px de alto con letra 13 a su escala de píxel exacto)
local MIN_BAR_H, MIN_FONT, MIN_ICON = 42, 15, 17
local AL_BUBBLE = M.path .. [[Textures\Alegre\bubble.tga]]
local AL_COL = {
	time = { 0.56, 0.45, 0.96 }, perf = { 0.30, 0.78, 0.47 }, friends = { 0.94, 0.45, 0.74 },
	guild = { 0.40, 0.82, 0.62 }, gold = { 0.96, 0.72, 0.20 }, crests = { 0.97, 0.56, 0.24 },
	ilvl = { 0.66, 0.52, 1.00 }, dur = { 0.97, 0.56, 0.24 }, vol = { 0.30, 0.64, 0.95 },
	spec = { 0.95, 0.42, 0.36 }, pos = { 0.30, 0.64, 0.95 }, xp = { 0.64, 0.55, 1.00 },
	hearth = { 0.30, 0.64, 0.95 },
}
local AL_LABEL = {
	time = "Time", perf = "", friends = "Friends", guild = "Guild", gold = "Gold", crests = "Crests", xp = "XP",
	ilvl = "iLvl", dur = "Dur", vol = "Vol", spec = "Spec", pos = "Pos", hearth = "",
}
-- Retail (2026-12-22): oro y monedas en una sola celda, CURRENCY (el valor
-- es el oro; al pasar el ratón, oro de todos, crestas y demás monedas)
local CUR = not HUI.IS_FOREVER
if CUR then AL_LABEL.gold = L["MONEDAS"] end
local AL_STATE = { alert = { 0.95, 0.42, 0.36, 1 }, warn = { 0.96, 0.72, 0.20, 1 } }
-- ESTELAR (2026-12-10): sin LED; franja vertical del color del dato,
-- etiqueta con palabras en ese color y el valor en blanco (alerta en rojo)
local ES_COL = {
	time = { 0.235, 0.784, 1.00 }, perf = { 0.17, 0.82, 0.36 }, friends = { 1.00, 0.48, 0.72 },
	guild = { 0.17, 0.82, 0.36 }, gold = { 1.00, 0.71, 0.24 }, crests = { 1.00, 0.54, 0.24 },
	ilvl = { 0.70, 0.42, 1.00 }, dur = { 1.00, 0.54, 0.24 }, vol = { 0.24, 0.55, 1.00 },
	spec = { 1.00, 0.35, 0.29 }, pos = { 0.235, 0.784, 1.00 }, xp = { 0.235, 0.784, 1.00 },
	hearth = { 0.235, 0.784, 1.00 },
}
local ES_LABEL = {
	time = L["HORA"], perf = "", friends = L["AMIGOS"], guild = L["HERMANDAD"], gold = L["ORO"],
	crests = L["CRESTAS"], hearth = "", -- ilvl, dur, vol, spec y pos: las de siempre
}
if CUR then ES_LABEL.gold = L["MONEDAS"] end
local ES_STATE = { alert = { 1.00, 0.35, 0.29, 1 }, warn = { 1.00, 0.71, 0.24, 1 } }
local AL_PROF = { 0.56, 0.45, 0.96 }
local AL_PROF_MAX = { 0.30, 0.78, 0.47 }

---------------------------------------------------------------------------
-- Lectores de datos
---------------------------------------------------------------------------

local function SpecName()
	-- HUI:PlayerSpecName (Style.lua): en Forever, la rama de talentos con más puntos
	local name = HUI.PlayerSpecName and HUI:PlayerSpecName()
	return (name or UnitClass("player") or "?"):upper()
end

local function FriendsOnline()
	local wow = C_FriendList and C_FriendList.GetNumOnlineFriends() or 0
	local bnet = BNGetNumFriends and select(2, BNGetNumFriends()) or 0
	return (wow or 0) + (bnet or 0)
end

local function PlayerPos()
	local map = C_Map.GetBestMapForUnit("player")
	local pos = map and C_Map.GetPlayerMapPosition(map, "player")
	if not pos then return nil end
	local x, y = pos:GetXY()
	return x * 100, y * 100
end

---------------------------------------------------------------------------
-- Hermandad: conectados y lista en el tooltip
---------------------------------------------------------------------------
local function RequestGuildRoster()
	if IsInGuild() then
		if C_GuildInfo and C_GuildInfo.GuildRoster then C_GuildInfo.GuildRoster()
		elseif GuildRoster then GuildRoster() end
	end
end

local function GuildText()
	if not IsInGuild() then return "--", "off" end
	local _, online = GetNumGuildMembers()
	online = online or 0
	return tostring(online), online > 1 and "on" or "off"
end

local GUILD_MAX_LINES = 30

-- Mensaje del día: en combate o con el chat bloqueado (encuentros, M+)
-- leerlo da ADDON_ACTION_BLOCKED; ahí se usa el último leído
local guildMOTD
local function GuildMOTD()
	local locked = InCombatLockdown()
		or (C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown())
	if not locked and GetGuildRosterMOTD then
		local ok, m = pcall(GetGuildRosterMOTD)
		if ok and type(m) == "string" then guildMOTD = m end
	end
	return guildMOTD
end

local function GuildTooltip()
	if not IsInGuild() then
		GameTooltip:AddLine(L["Sin hermandad"], 1, 1, 1)
		return
	end
	local gname = GetGuildInfo("player")
	local total, online = GetNumGuildMembers()
	GameTooltip:AddDoubleLine(gname or L["Hermandad"], string.format("%d / %d", online or 0, total or 0), 0.45, 0.85, 1, 1, 1, 1)
	local motd = GuildMOTD()
	if motd and motd ~= "" then GameTooltip:AddLine(motd, 0.6, 0.6, 0.6, true) end
	GameTooltip:AddLine(" ")
	local list = {}
	for i = 1, total or 0 do
		local name, rank, _, level, _, zone, _, _, isOnline, status, class = GetGuildRosterInfo(i)
		if name and isOnline then
			list[#list + 1] = { name = Ambiguate(name, "guild"), rank = rank, level = level, zone = zone,
				status = status, class = class }
		end
	end
	table.sort(list, function(a, b) return a.name < b.name end)
	for i, m in ipairs(list) do
		if i > GUILD_MAX_LINES then
			GameTooltip:AddLine(string.format(L["... y %d más"], #list - GUILD_MAX_LINES), 0.6, 0.6, 0.6)
			break
		end
		local c = m.class and (CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS)[m.class]
		local flag = (m.status == 1 and " |cffffb000<AFK>|r") or (m.status == 2 and " |cffff2a1a<DND>|r") or ""
		GameTooltip:AddDoubleLine(string.format("|cffaaaaaa%d|r  %s%s", m.level or 0, m.name, flag),
			(m.zone or "") .. "  |cff808080" .. (m.rank or "") .. "|r",
			c and c.r or 1, c and c.g or 1, c and c.b or 1, 0.8, 0.8, 0.8)
	end
	GameTooltip:AddLine(L["Clic: hermandad"], 0.6, 0.6, 0.6)
end

---------------------------------------------------------------------------
-- Oro de todos los personajes (se guarda al entrar y al cambiar el dinero)
---------------------------------------------------------------------------
-- Oro, plata y cobre: "1.234g 05s 09c" (letras con el color de cada moneda;
-- con 0 de oro se omite, y lo mismo la plata si tampoco hay)
local function MoneyText(m)
	m = m or 0
	local g, sv, c = floor(m / 10000), floor(m / 100) % 100, m % 100
	local G, S, K = "|cffffd100g|r", "|cffc7c7cfs|r", "|cffeda55fc|r"
	if g > 0 then return string.format("%s%s %02d%s %02d%s", BreakUpLargeNumbers(g), G, sv, S, c, K) end
	if sv > 0 then return string.format("%d%s %02d%s", sv, S, c, K) end
	return c .. K
end

local function SaveGold()
	local realm, name = GetRealmName(), UnitName("player")
	if not realm or not name then return end
	HUI.db.gold = HUI.db.gold or {}
	HUI.db.gold[realm] = HUI.db.gold[realm] or {}
	local _, class = UnitClass("player")
	HUI.db.gold[realm][name] = { money = GetMoney(), class = class, at = time() }
end

local function GoldTooltip(noHint)
	GameTooltip:AddLine(L["Oro"], 1, 1, 1)
	local list, total = {}, 0
	for realm, chars in pairs(HUI.db.gold or {}) do
		for name, d in pairs(chars) do
			list[#list + 1] = { name = name, realm = realm, money = d.money or 0, class = d.class }
			total = total + (d.money or 0)
		end
	end
	table.sort(list, function(a, b) return a.money > b.money end)
	local me, myRealm = UnitName("player"), GetRealmName()
	for _, e in ipairs(list) do
		local c = e.class and (CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS)[e.class]
		local label = e.name .. " |cff808080- " .. e.realm .. "|r"
		if e.name == me and e.realm == myRealm then label = "> " .. label end
		GameTooltip:AddDoubleLine(label, GetMoneyString(e.money, true),
			c and c.r or 1, c and c.g or 1, c and c.b or 1, 1, 1, 1)
	end
	if C_Bank and C_Bank.FetchDepositedMoney and Enum.BankType and Enum.BankType.Account then
		local ok, warband = pcall(C_Bank.FetchDepositedMoney, Enum.BankType.Account)
		if ok and warband and warband > 0 then
			GameTooltip:AddLine(" ")
			GameTooltip:AddDoubleLine(L["Banco de banda guerrera"], GetMoneyString(warband, true), 0.45, 0.85, 1, 1, 1, 1)
			total = total + warband
		end
	end
	GameTooltip:AddLine(" ")
	GameTooltip:AddDoubleLine("TOTAL", GetMoneyString(total, true), 1, 0.82, 0.1, 1, 1, 1)
	if not noHint then GameTooltip:AddLine(L["Clic: bolsas"], 0.6, 0.6, 0.6) end
end

---------------------------------------------------------------------------
-- Crestas de la temporada (Midnight T1: 3442-3446, colores de calidad) y
-- otras monedas útiles de la expansión actual (leídas de la pestaña Monedas)
-- TEMPORADA NUEVA: actualizar los IDs.
---------------------------------------------------------------------------
local CRESTS = {
	{ id = 3442, hex = "1eff00" }, { id = 3443, hex = "0070dd" }, { id = 3444, hex = "a335ee" },
	{ id = 3445, hex = "ff8000" }, { id = 3446, hex = "ffd100" },
}
HUI.CRESTS = CRESTS -- también lo lee EXTRAS de CP-1 (ESTELAR)
local CREST_SET = {}
for _, c in ipairs(CRESTS) do CREST_SET[c.id] = true end

local function Currency(id)
	local ok, info = pcall(C_CurrencyInfo.GetCurrencyInfo, id)
	if ok and info and info.name and info.name ~= "" then return info end
end

local function CrestText()
	local parts = {}
	for _, c in ipairs(CRESTS) do
		local info = Currency(c.id)
		if info then parts[#parts + 1] = "|cff" .. c.hex .. (info.quantity or 0) .. "|r" end
	end
	if #parts == 0 then return "--", "off" end
	return table.concat(parts, " "), "on"
end

-- Monedas (no crestas) bajo la primera categoría de la pestaña Monedas
-- (la expansión actual), con cantidad > 0
local function SeasonCurrencies()
	local out, collapsed = {}, false
	local n = C_CurrencyInfo.GetCurrencyListSize and C_CurrencyInfo.GetCurrencyListSize() or 0
	local inFirst = false
	for i = 1, n do
		local info = C_CurrencyInfo.GetCurrencyListInfo(i)
		if info then
			if info.isHeader and (info.currencyListDepth or 0) == 0 then
				if inFirst then break end
				inFirst = true
				if info.isHeaderExpanded == false then collapsed = true break end
			elseif inFirst and not info.isHeader then
				local link = C_CurrencyInfo.GetCurrencyListLink and C_CurrencyInfo.GetCurrencyListLink(i)
				local id = link and C_CurrencyInfo.GetCurrencyIDFromLink and C_CurrencyInfo.GetCurrencyIDFromLink(link)
				if not (id and CREST_SET[id]) and (info.quantity or 0) > 0 then out[#out + 1] = info end
			end
		end
	end
	return out, collapsed
end

local function CrestTooltip(noHint)
	GameTooltip:AddLine(L["Crestas de la temporada"], 1, 1, 1)
	for _, c in ipairs(CRESTS) do
		local info = Currency(c.id)
		if info then
			local r, g, b = tonumber(c.hex:sub(1, 2), 16) / 255, tonumber(c.hex:sub(3, 4), 16) / 255, tonumber(c.hex:sub(5, 6), 16) / 255
			local right = tostring(info.quantity or 0)
			if (info.maxQuantity or 0) > 0 then
				right = string.format("%d  |cffaaaaaa(%d / %d)|r", info.quantity or 0, info.totalEarned or 0, info.maxQuantity)
			end
			GameTooltip:AddDoubleLine("|T" .. (info.iconFileID or 134400) .. ":14:14|t " .. info.name, right, r, g, b, 1, 1, 1)
		end
	end
	local list, collapsed = SeasonCurrencies()
	if #list > 0 or collapsed then
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine(L["Otros tokens de la temporada"], 1, 1, 1)
		for _, info in ipairs(list) do
			local right = tostring(info.quantity or 0)
			if (info.maxQuantity or 0) > 0 then right = right .. " / " .. info.maxQuantity end
			GameTooltip:AddDoubleLine("|T" .. (info.iconFileID or 134400) .. ":14:14|t " .. (info.name or "?"), right, 0.9, 0.9, 0.9, 1, 1, 1)
		end
		if collapsed then
			GameTooltip:AddLine(L["(despliega la categoría en la pestaña Monedas para verlos)"], 0.6, 0.6, 0.6)
		end
	end
	if not noHint then GameTooltip:AddLine(L["Clic: pestaña Monedas"], 0.6, 0.6, 0.6) end
end

---------------------------------------------------------------------------
-- Volumen: la rueda sube/baja el canal elegido; clic cambia de canal
---------------------------------------------------------------------------
local GetCV = (C_CVar and C_CVar.GetCVar) or GetCVar
local SetCV = (C_CVar and C_CVar.SetCVar) or SetCVar

local VOL_CHANNELS = {
	{ code = "MST", cvar = "Sound_MasterVolume",   name = "General" },
	{ code = "SFX", cvar = "Sound_SFXVolume",      name = "Efectos" },
	{ code = "MUS", cvar = "Sound_MusicVolume",    name = "Música" },
	{ code = "AMB", cvar = "Sound_AmbienceVolume", name = "Ambiente" },
	{ code = "DLG", cvar = "Sound_DialogVolume",   name = "Diálogo" },
}

-- Solo los canales que este cliente tiene
local function VolChannels()
	local out = {}
	for _, ch in ipairs(VOL_CHANNELS) do
		if GetCV(ch.cvar) then out[#out + 1] = ch end
	end
	return out
end

local function VolIndex(list)
	local i = HUI.db.volChannel or 1
	if i < 1 or i > #list then i = 1 end
	return i
end

local function VolGet(ch) return tonumber(GetCV(ch.cvar)) or 0 end
local function Muted() return GetCV("Sound_EnableAllSound") == "0" end

local function VolText()
	local list = VolChannels()
	if #list == 0 then return "--", "off" end
	if Muted() then return L["SILENCIO"], "off" end
	local ch = list[VolIndex(list)]
	local v = VolGet(ch)
	return string.format("%s %d%%", ch.code, floor(v * 100 + 0.5)), v > 0 and "on" or "off"
end

local function VolWheel(delta)
	local list = VolChannels()
	if #list == 0 then return end
	local ch = list[VolIndex(list)]
	local step = IsShiftKeyDown() and 0.01 or 0.05
	local v = math.max(0, math.min(1, VolGet(ch) + delta * step))
	SetCV(ch.cvar, string.format("%.2f", v))
end

local function VolClick(button)
	if button == "RightButton" then
		SetCV("Sound_EnableAllSound", Muted() and "1" or "0")
		return
	end
	local list = VolChannels()
	if #list == 0 then return end
	local i = VolIndex(list) + (IsShiftKeyDown() and -1 or 1)
	if i > #list then i = 1 elseif i < 1 then i = #list end
	HUI.db.volChannel = i
end

local function VolTooltip()
	GameTooltip:AddLine(L["Volumen"], 1, 1, 1)
	local list = VolChannels()
	local sel = VolIndex(list)
	local acc = C.accent
	for i, ch in ipairs(list) do
		local pct = string.format("%d%%", floor(VolGet(ch) * 100 + 0.5))
		if i == sel then
			GameTooltip:AddDoubleLine("> " .. L[ch.name], pct, acc[1], acc[2], acc[3], acc[1], acc[2], acc[3])
		else
			GameTooltip:AddDoubleLine("   " .. L[ch.name], pct, 0.8, 0.8, 0.8, 1, 1, 1)
		end
	end
	if Muted() then GameTooltip:AddLine(L["SILENCIO"], acc[1], acc[2], acc[3]) end
	GameTooltip:AddLine(" ")
	GameTooltip:AddLine(L["Rueda: subir / bajar (Mayús: de 1 en 1)"], 0.6, 0.6, 0.6)
	GameTooltip:AddLine(L["Clic: siguiente canal (Mayús: anterior)"], 0.6, 0.6, 0.6)
	GameTooltip:AddLine(L["Clic derecho: silenciar / activar sonido"], 0.6, 0.6, 0.6)
end

---------------------------------------------------------------------------
-- Definición de celdas
-- update(cell) devuelve: texto, estadoLED
---------------------------------------------------------------------------
local CELLS = {
	{ key = "time", label = "TIME", icon = "clock", width = 118,
		update = function()
			local f = DataBar:Opt("time", "fmt")
			if f == "12" then return (date("%I:%M %p"):gsub("^0", "")), "on" end
			if f == "24S" then return date("%H:%M:%S"), "on" end
			return date("%H:%M"), "on"
		end },

	{ key = "perf", label = "", icon = "gauge", width = 140,
		update = function()
			local fps = floor(GetFramerate() + 0.5)
			local _, _, home, world = GetNetStats()
			local ms = math.max(home, world)
			local state = (fps < 30 or ms > 250) and "alert" or (fps < 50 or ms > 120) and "warn" or "on"
			local f = DataBar:Opt("perf", "fmt")
			if f == "FPS" then return format("%d FPS", fps), state end
			if f == "MS" then return format("%d MS", ms), state end
			return format("%d FPS  %d MS", fps, ms), state
		end,
		tooltip = function()
			local _, _, home, world = GetNetStats()
			GameTooltip:AddLine(L["Rendimiento"], 1, 1, 1)
			GameTooltip:AddDoubleLine(L["Latencia (home)"], home .. " ms")
			GameTooltip:AddDoubleLine(L["Latencia (world)"], world .. " ms")
		end },

	{ key = "friends", label = "FR", icon = "users", width = 98,
		update = function()
			local n = FriendsOnline()
			return tostring(n), n > 0 and "on" or "off"
		end,
		-- Clic seguro (abrir la lista desde nuestro código queda bloqueado)
		secureMacro = "/run ToggleFriendsFrame(1)" },

	{ key = "guild", label = "GU", icon = "shield", width = 92,
		update = GuildText,
		secureMacro = "/run if IsInGuild() then if ToggleGuildFrame then ToggleGuildFrame() else ToggleFriendsFrame(3) end end",
		tooltip = GuildTooltip },

	{ key = "gold", label = CUR and L["MONEDAS"] or "GLD", icon = "coins", width = 190,
		update = function()
			local m = GetMoney()
			if DataBar:Opt("gold", "fmt") == "GOLD" then
				return BreakUpLargeNumbers(floor(m / 10000)) .. "|cffffd100g|r", "on"
			end
			return MoneyText(m), "on"
		end,
		onClick = function() ToggleAllBags() end,
		tooltip = function()
			if not CUR then return GoldTooltip() end
			GoldTooltip(true)
			GameTooltip:AddLine(" ")
			CrestTooltip(true)
			GameTooltip:AddLine(L["Clic: bolsas"], 0.6, 0.6, 0.6)
		end },

	-- (en Retail va dentro de CURRENCY: la celda ya no se crea)
	{ key = "crests", label = "CRST", icon = "crown", width = 190, retailOnly = true, merged = true,
		update = CrestText,
		-- Clic seguro (abrirla desde nuestro código contamina la ventana de Blizzard)
		secureMacro = '/run ToggleCharacter("TokenFrame")',
		tooltip = CrestTooltip },

	-- 2026-12-19: la experiencia (antes en CX-1): nivel y %; al pasar el
	-- ratón, XP, descanso, XP/h, tiempo para subir, en este nivel, sesión y
	-- muertes para subir. Solo mientras subes de nivel.
	{ key = "xp", label = "XP", icon = "chevron_up", width = 182, barW = 46, levelingOnly = true,
		update = function()
			local lvl = UnitLevel("player")
			local cur, max = UnitXP("player"), UnitXPMax("player")
			if not max or max <= 0 then return format("%d  MAX", lvl), "off" end
			local rest = GetXPExhaustion() or 0
			return format("%d · %.1f%%", lvl, cur / max * 100), rest > 0 and "on" or "off"
		end,
		tooltip = function()
			if not (HUI.AddXPTooltip and HUI:AddXPTooltip(GameTooltip)) then
				GameTooltip:AddLine(L["Nivel máximo alcanzado"], 1, 1, 1)
			end
		end },

	{ key = "ilvl", label = "ILVL", icon = "gem", width = 106,
		update = function()
			local _, equipped = GetAverageItemLevel()
			return equipped and string.format("%.0f", equipped) or "--", "on"
		end,
		tooltip = function()
			local overall, equipped = GetAverageItemLevel()
			GameTooltip:AddLine(L["Nivel de objeto"], 1, 1, 1)
			GameTooltip:AddDoubleLine(L["Equipado"], string.format("%.1f", equipped or 0))
			GameTooltip:AddDoubleLine(L["Total (bolsas)"], string.format("%.1f", overall or 0))
		end },

	{ key = "dur", label = "DUR", icon = "hammer", width = 116,
		update = function()
			-- La pieza MÁS dañada manda (como el aviso de reparación)
			local low
			for slot = 1, 19 do
				local cur, max = GetInventoryItemDurability(slot)
				if cur and max and max > 0 then
					local pct = cur / max
					if not low or pct < low then low = pct end
				end
			end
			if not low then return "--", "off" end
			local state = (low < 0.1 and "alert") or (low < 0.3 and "warn") or "on"
			return string.format("%d%%", math.floor(low * 100 + 0.5)), state
		end },

	{ key = "vol", label = "VOL", icon = "volume", width = 128,
		update = VolText,
		onClick = VolClick, rightClick = true,
		onWheel = VolWheel,
		tooltip = VolTooltip },

	{ key = "spec", label = "SPEC", icon = "sparkles", width = 164, offByDefault = true, -- (2026-12-22: apagada de serie)
		update = function() return SpecName(), "on" end },

	{ key = "pos", label = "POS", icon = "map_pin", width = 134, offByDefault = true, -- (2026-12-22: apagada de serie; HUB-1 la enciende)
		update = function()
			local x, y = PlayerPos()
			if not x then return "--.- --.-", "off" end
			return format("%.1f %.1f", x, y), "on"
		end },

	-- 2026-12-22: la piedra de hogar (antes tecla HEARTH de CX-1). Botón
	-- seguro: clic = usar la piedra (al azar o la fijada), clic derecho = menú
	-- de piedras y teletransportes. Muestra el hogar o lo que le falta.
	-- Sin rótulo: el nombre del hogar hace de etiqueta (2026-12-22); en
	-- reutilización, el tiempo al lado y en ámbar
	{ key = "hearth", label = "", icon = "tac_hearth", width = 150, hearth = true,
		update = function()
			local cx = HUI.modules.Console
			local left = cx and cx.HearthCooldown and cx:HearthCooldown() or 0
			local bind = GetBindLocation and GetBindLocation()
			bind = (bind and bind ~= "") and bind:upper() or L["HOGAR"]
			if left > 0 then
				local t = left >= 60 and format("%d:%02d", floor(left / 60), floor(left % 60)) or format("%ds", floor(left))
				-- 2026-12-23: fuera de MINIMAL (que ensancha la celda) el tiempo va en
				-- una segunda línea: el nombre del hogar ya no se achica tanto
				if HUI.isMinimal then return bind .. "  " .. t, "warn" end
				return bind, "warn", t
			end
			return bind, "on"
		end,
		tooltip = function()
			local cx = HUI.modules.Console
			if cx and cx.HearthTooltip then cx:HearthTooltip()
			else GameTooltip:AddLine(L["Piedra de hogar"], 1, 1, 1) end
		end },
}

-- Qué celdas refrescar en cada evento ("*" = todas)
local EVENT_MAP = {
	PLAYER_ENTERING_WORLD          = "*",
	PLAYER_MONEY                   = "gold",
	FRIENDLIST_UPDATE              = "friends",
	BN_FRIEND_ACCOUNT_ONLINE       = "friends",
	BN_FRIEND_ACCOUNT_OFFLINE      = "friends",
	PLAYER_SPECIALIZATION_CHANGED  = "spec",
	TRAIT_CONFIG_UPDATED           = "spec", -- Forever: talentos
	ZONE_CHANGED_NEW_AREA          = "pos",
	HEARTHSTONE_BOUND              = "hearth",
	PLAYER_EQUIPMENT_CHANGED       = "*",
	UPDATE_INVENTORY_DURABILITY    = "dur",
	CVAR_UPDATE                    = "vol",
	PLAYER_AVG_ITEM_LEVEL_UPDATE   = "ilvl",
	CURRENCY_DISPLAY_UPDATE        = "crests",
	GUILD_ROSTER_UPDATE            = "guild",
	PLAYER_XP_UPDATE               = "xp",
	PLAYER_LEVEL_UP                = "xp",
	UPDATE_EXHAUSTION              = "xp",
	PLAYER_GUILD_UPDATE            = "guild",
}

-- Celdas que se refrescan con el temporizador (cada 0.5 s)
local TICKED = { time = true, perf = true, pos = true, hearth = true }

---------------------------------------------------------------------------
-- Construcción
---------------------------------------------------------------------------
-- FPS, latencia y hora cambian solas: fundido corto. FPS / latencia, solo al
-- cambiar de nivel (bien / aviso / alerta); la hora, al cambiar el texto y
-- como mucho cada FLASH_GAP s (con segundos parpadeaba sin parar)
local FLASH_GAP = 10
local FLASHED = { time = true, perf = true }
local FLASH = { alpha = 0.4, scale = 1, dur = 0.25 }

local function UpdateCell(cell)
	local text, state, sub = cell.def.update()
	if cell.sub then
		-- segunda línea (HOGAR en reutilización): nombre arriba, tiempo abajo
		local on = sub ~= nil
		if on ~= cell.subOn then
			cell.subOn = on
			cell.value:ClearAllPoints()
			cell.value:SetPoint("RIGHT", -10, on and math.floor(cell.vSize * 0.5 + 0.5) or 0)
			cell.sub:SetShown(on)
		end
		cell.sub:SetText(sub or "")
	end
	cell.value:SetText(text)
	-- (texto y nivel nuestros, nunca secretos; la primera vez no cuenta)
	if FLASHED[cell.def.key] then
		local perf = cell.def.key == "perf"
		local seen = text
		if perf then seen = state end
		if seen ~= cell.flashSeen then
			if cell.flashSeen then
				local now = not perf and GetTime()
				if perf then
					HUI:FadeIn(cell.value, FLASH)
				elseif not cell.flashT or now - cell.flashT >= FLASH_GAP then
					cell.flashT = now
					HUI:FadeIn(cell.value, FLASH)
				end
			end
			cell.flashSeen = seen
		end
	end
	cell.led:SetState(state)
	if cell.huiXP then cell.huiXP() end
	if cell.minUsed then DataBar.GrowCell(cell) end
	if HUI.isAlegre then
		cell.value:SetTextColor(unpack(AL_STATE[state] or (state == "off" and C.dim) or { 1, 1, 1, 1 }))
		return
	end
	if HUI.isEstelar then
		cell.value:SetTextColor(unpack(ES_STATE[state] or (state == "off" and C.dim) or C.text))
		return
	end
	-- Valor en rojo cuando el estado es de alerta (acento SPEC)
	cell.value:SetTextColor(unpack(state == "alert" and C.accent or C.text))
end
DataBar.UpdateCell = UpdateCell -- (pruebas)

-- Ancho de una celda (HUB-1 > GENERAL > IP-1 lo cambia). Con fuentes anchas
-- etiqueta y valor se pisaban: la etiqueta se achica a un 40% de la celda
-- como mucho y el valor al espacio que queda.
function DataBar.FitCell(cell, w)
	cell.w = w
	cell:SetWidth(w)
	if not HUI.isMinimal then HUI:FitText(cell.label, w * (HUI.noCodes and 0.5 or 0.4)) end
	-- ESTELAR: sin icono (franja de 4 px)
	local used = 10 + 6 + 6 + ((cell.icon and cell.icon:IsShown()) and (HUI.isMinimal and MIN_ICON + 5 or 16) or 0) + cell.label:GetStringWidth()
		+ (cell.def.key == "xp" and ((cell.def.barW or 46) + 6) or 0) -- la barrita de XP
	if HUI.isMinimal then
		-- MINIMAL: toda la letra pareja (sin achicar): la celda crece si el
		-- valor no cabe (DataBar.GrowCell)
		cell.minUsed = used + 16
		DataBar.GrowCell(cell)
		return
	end
	HUI:AutoFit(cell.value, math.max(10, w - used - 16))
end

-- MINIMAL: ensancha la celda hasta que quepa su valor (solo crece, así no
-- baila con cada segundo); recoloca la barra fuera de combate. En combate no
-- se toca: hay celdas con botón seguro y el juego bloquea cambiarles el ancho
function DataBar.GrowCell(cell)
	if not cell.minUsed then return end
	if InCombatLockdown() then DataBar.growLater = true return end
	local vw = cell.value:GetStringWidth() or 0
	if issecretvalue and issecretvalue(vw) then return end
	local need = math.ceil(cell.minUsed + vw)
	if need > (cell:GetWidth() or 0) + 0.5 then
		cell:SetWidth(need)
		if DataBar.bar and not DataBar.growPending then
			DataBar.growPending = true
			C_Timer.After(0.2, function()
				DataBar.growPending = nil
				if InCombatLockdown() then DataBar.growLater, DataBar.dockLater = true, true return end
				if DataBar.ApplyDock then DataBar:ApplyDock() end
			end)
		end
	end
end

-- Al salir de combate: lo que quedó por ensanchar y recolocar
function DataBar:GrowPending()
	if not self.growLater then return end
	local dock = self.dockLater
	self.growLater, self.dockLater = nil, nil
	for _, cell in pairs(self.cells or {}) do self.GrowCell(cell) end
	if dock and not self.growPending then self:ApplyDock() end
end

local function CreateCell(bar, def, prev)
	local cell = CreateFrame("Button", nil, bar)
	cell:SetSize(def.width, BAR_H)
	cell:SetPoint("LEFT", prev or bar, prev and "RIGHT" or "LEFT", 0, 0)
	cell.def = def

	local sep = HUI:CreateLine(cell, nil, true)
	sep:SetPoint("TOPLEFT", 0, -6)
	sep:SetPoint("BOTTOMLEFT", 0, 6)

	cell.led = HUI:CreateLED(cell)
	cell.led:SetPoint("LEFT", 10, 0)

	local anchor = cell.led
	if def.icon then
		cell.icon = HUI:CreateIcon(cell, def.icon, 11)
		cell.icon:SetPoint("LEFT", cell.led, "RIGHT", 6, 0)
		anchor = cell.icon
	end

	local AL = HUI.isAlegre
	local ES = HUI.isEstelar
	cell.lSize, cell.lBold = (AL or ES) and 12 or 9, (AL or ES) and true or false
	cell.label = HUI:CreateText(cell, cell.lSize, C.dim, cell.lBold)
	cell.label:SetPoint("LEFT", anchor, "RIGHT", 5, 0)
	cell.label:SetText(def.label)

	-- ALEGRE / ESTELAR: el oro, un punto más grande (se leía muy chico)
	cell.vSize = (AL or ES) and (def.key == "gold" and 15 or 14) or 12
	cell.value = HUI:CreateText(cell, cell.vSize, C.text, true)
	cell.value:SetPoint("RIGHT", -10, 0)
	cell.value:SetJustifyH("RIGHT")
	if FLASHED[def.key] then HUI:MakeFade(cell.value, FLASH) end

	-- MINIMAL: sin LED ni separadores; icono de línea blanco, rótulo tenue
	-- y valor blanco con borde negro
	if HUI.isMinimal then
		cell.led:Hide()
		cell.led:SetWidth(0.1)
		sep:Hide()
		if cell.icon then
			cell.icon:SetSize(MIN_ICON, MIN_ICON)
			cell.icon:SetVertexColor(1, 1, 1, 0.9)
		end
		-- (rótulo y valor al mismo tamaño: se lee parejo)
		HUI:SetFont(cell.label, MIN_FONT, true)
		HUI:SetFont(cell.value, MIN_FONT, true)
		cell.lSize, cell.lBold, cell.vSize = MIN_FONT, true, MIN_FONT
	end

	if AL then
		local col = AL_COL[def.key] or AL_COL.time
		cell.led:Hide()
		sep:SetAlpha(0.35)
		if cell.icon then
			local bub = cell:CreateTexture(nil, "BORDER")
			bub:SetTexture(AL_BUBBLE)
			bub:SetSize(24, 24)
			bub:SetPoint("LEFT", 8, 0)
			bub:SetVertexColor(col[1], col[2], col[3], 0.30)
			cell.bub = bub
			cell.icon:ClearAllPoints()
			cell.icon:SetPoint("CENTER", bub)
			cell.icon:SetSize(13, 13)
			cell.icon:SetVertexColor(col[1], col[2], col[3], 1)
			cell.label:ClearAllPoints()
			cell.label:SetPoint("LEFT", bub, "RIGHT", 6, 0)
		end
		cell.label:SetText(AL_LABEL[def.key] or def.label)
		cell.label:SetTextColor(col[1], col[2], col[3], 1)
	end
	if ES then
		local col = ES_COL[def.key] or ES_COL.time
		cell.led:Hide()
		if cell.icon then cell.icon:Hide() end
		local strip = cell:CreateTexture(nil, "ARTWORK")
		strip:SetTexture(M.white)
		strip:SetSize(4, 18)
		strip:SetPoint("LEFT", 10, 0)
		strip:SetVertexColor(col[1], col[2], col[3], 1)
		cell.strip = strip
		cell.label:ClearAllPoints()
		cell.label:SetPoint("LEFT", strip, "RIGHT", 7, 0)
		cell.label:SetText(ES_LABEL[def.key] or def.label)
		cell.label:SetTextColor(col[1], col[2], col[3], 1)
	end

	-- HOGAR: el tiempo de reutilización en una línea propia, bajo el nombre
	if def.hearth and not HUI.isMinimal then
		local wc = (AL and AL_STATE.warn) or (ES and ES_STATE.warn) or C.accent
		cell.sub = HUI:CreateText(cell, math.max(10, cell.vSize - 2), wc, true)
		cell.sub:SetPoint("RIGHT", -10, -math.floor(cell.vSize * 0.55 + 0.5))
		cell.sub:SetJustifyH("RIGHT")
		cell.sub:Hide()
	end

	cell.labelText = cell.label:GetText() or ""
	DataBar.FitCell(cell, def.width)

	if def.secureMacro then
		cell.secure = HUI:SecureOverlay(cell, def.secureMacro)
		cell.secure:SetShown(HUI.db.locked) -- desbloqueado: el clic es para mover la barra
		DataBar.secureCells = DataBar.secureCells or {}
		table.insert(DataBar.secureCells, cell.secure)
	end
	if def.hearth then
		local s = CreateFrame("Button", "Enso_IPHearth", cell, "SecureActionButtonTemplate")
		s:SetAllPoints(cell)
		s:SetFrameLevel(cell:GetFrameLevel() + 5)
		s:RegisterForClicks("AnyUp")
		s:SetAttribute("useOnKeyDown", false)
		s:SetAttribute("type1", "item")
		s:SetAttribute("item", "item:6948")
		s:SetAttribute("type2", "huiteleports") -- tipo inexistente: el menú lo abrimos nosotros
		s:HookScript("OnClick", function(_, button)
			local cx = HUI.modules.Console
			if button == "RightButton" and cx and cx.ToggleTeleports then cx:ToggleTeleports() end
		end)
		s:HookScript("PreClick", function() HUI:Sound("click") end)
		s:SetScript("OnEnter", function() local fn = cell:GetScript("OnEnter") if fn then fn(cell) end end)
		s:SetScript("OnLeave", GameTooltip_Hide)
		s:SetShown(HUI.db.locked)
		DataBar.secureCells = DataBar.secureCells or {}
		table.insert(DataBar.secureCells, s)
		DataBar.hearthBtn = s
		local cx = HUI.modules.Console
		if cx and cx.panel and cx.AdoptHearth then cx:AdoptHearth(s) end
	end
	-- Tras rueda o clic: refrescar la celda y, si el tooltip es suyo, también
	local function Touched(self)
		UpdateCell(self)
		if def.tooltip and GameTooltip:IsOwned(self) then self:GetScript("OnEnter")(self) end
	end
	if def.onClick then
		cell:RegisterForClicks(def.rightClick and "AnyUp" or "LeftButtonUp")
		cell:SetScript("OnClick", function(self, button)
			if HUI.db.locked then def.onClick(button) Touched(self) end
		end)
	end
	if def.onWheel then
		cell:EnableMouseWheel(true)
		cell:SetScript("OnMouseWheel", function(self, delta) def.onWheel(delta) Touched(self) end)
	end
	if def.tooltip then
		cell:SetScript("OnEnter", function(self)
			-- Abajo (IP-1 a todo el ancho) el tooltip sale hacia arriba
			if DataBar.docked then GameTooltip:SetOwner(self, "ANCHOR_TOP", 0, 4)
			else GameTooltip:SetOwner(self, "ANCHOR_BOTTOM", 0, -4) end
			def.tooltip()
			GameTooltip:Show()
		end)
		cell:SetScript("OnLeave", GameTooltip_Hide)
	end

	-- XP: barrita de progreso a la derecha del %, con el descanso detrás
	if def.key == "xp" then
		local BW = def.barW or 46
		local track = cell:CreateTexture(nil, "ARTWORK")
		track:SetTexture(M.white)
		track:SetVertexColor(0, 0, 0, 0.55)
		track:SetSize(BW, 5)
		track:SetPoint("RIGHT", -10, 0)
		local rest = CreateFrame("StatusBar", nil, cell)
		rest:SetStatusBarTexture(M.white)
		rest:SetStatusBarColor(0.30, 0.55, 1.00, 0.45)
		rest:SetMinMaxValues(0, 1)
		rest:SetPoint("TOPLEFT", track, "TOPLEFT", 1, -1)
		rest:SetPoint("BOTTOMRIGHT", track, "BOTTOMRIGHT", -1, 1)
		local fill = CreateFrame("StatusBar", nil, cell)
		fill:SetStatusBarTexture(M.white)
		local col = (HUI.isAlegre and AL_COL.xp) or (HUI.isEstelar and ES_COL.xp) or C.accent
		fill:SetStatusBarColor(col[1], col[2], col[3], 1)
		fill:SetMinMaxValues(0, 1)
		fill:SetAllPoints(rest)
		fill:SetFrameLevel(rest:GetFrameLevel() + 1)
		HUI:AddFlow(fill, { slow = true })
		cell.value:ClearAllPoints()
		cell.value:SetPoint("RIGHT", track, "LEFT", -6, 0)
		cell.huiXP = function()
			local cur, max = UnitXP("player"), UnitXPMax("player")
			local on = max and max > 0
			track:SetShown(on) rest:SetShown(on) fill:SetShown(on)
			if not on then return end
			fill:SetValue(cur / max)
			rest:SetValue(math.min(1, (cur + (GetXPExhaustion() or 0)) / max))
		end
	end

	HUI:ForwardDrag(cell, bar)
	return cell
end


---------------------------------------------------------------------------
-- PROFESIONES (antes el panel PR-1): las principales con su barra de
-- progreso; al pasar el ratón, las secundarias en un menú desplegable (hacia
-- arriba con IP-1 abajo). Botones SEGUROS que lanzan el hechizo de la
-- profesión: clic = abrir su panel (pesca: pescar), clic derecho = su 2.ª
-- habilidad (fundir, buscar hierbas...). Los datos vienen de Professions.lua.
-- En combate: el desplegable no se abre (botones protegidos) y la lista solo
-- se reorganiza al salir; textos y barras se actualizan siempre.
---------------------------------------------------------------------------
local PROF_W, PROF_ICON, CHEV_W = 172, 20, 18
local FLY_ROW, FLY_W = 32, 212
DataBar.SHOP_W = 28 -- martillo del taller (Workshop.lua), tras las profesiones

local function ProfTip(b)
	local e = b.entry
	if not e then return end
	local AL = HUI.isAlegre or HUI.isEstelar
	-- ALEGRE / ESTELAR: las filas del desplegable sacan el tooltip a un lado (no tapa las demás)
	if AL and not b.main then GameTooltip:SetOwner(b, "ANCHOR_RIGHT", 6, 0)
	elseif DataBar.docked then GameTooltip:SetOwner(b, "ANCHOR_TOP", 0, 4)
	else GameTooltip:SetOwner(b, "ANCHOR_BOTTOM", 0, -4) end
	GameTooltip:AddLine(e.name, 1, 1, 1)
	if e.lineName and e.lineName ~= "" and e.lineName ~= e.name then
		GameTooltip:AddLine(e.lineName, 0.7, 0.7, 0.7)
	end
	local lvl = e.level .. " / " .. e.max
	if e.mod > 0 then lvl = lvl .. "  (+" .. e.mod .. ")" end
	GameTooltip:AddDoubleLine(L["Nivel"], lvl, 0.6, 0.6, 0.6, 1, 1, 1)
	if e.max > 0 and e.level < e.max then
		GameTooltip:AddDoubleLine(L["Faltan"], e.max - e.level, 0.6, 0.6, 0.6, 1, 1, 1)
	end
	local SN = C_Spell and C_Spell.GetSpellName or function(id) return GetSpellInfo and (GetSpellInfo(id)) end
	if e.spells[1] then GameTooltip:AddLine(L["Clic: "] .. (SN(e.spells[1]) or "?"), 0.6, 0.6, 0.6) end
	if e.spells[2] then GameTooltip:AddLine(L["Clic derecho: "] .. (SN(e.spells[2]) or "?"), 0.6, 0.6, 0.6) end
	-- En combate el desplegable no se abre: las secundarias van en el tooltip
	if InCombatLockdown() and b.main and DataBar.profSecondary and #DataBar.profSecondary > 0 then
		GameTooltip:AddLine(" ")
		for _, s2 in ipairs(DataBar.profSecondary) do
			GameTooltip:AddDoubleLine(s2.name, s2.level .. " / " .. s2.max, 0.8, 0.8, 0.8, 1, 1, 1)
		end
	end
	GameTooltip:Show()
end

local function MakeProfButton(parent, name, w, h, main)
	local b = CreateFrame("Button", name, parent, "SecureActionButtonTemplate")
	b:SetSize(w, h)
	b:RegisterForClicks("AnyUp")
	b:SetAttribute("useOnKeyDown", false)
	b.main = main
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetSize(PROF_ICON, PROF_ICON)
	b.icon:SetPoint("LEFT", 10, 0)
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local AL = HUI.isAlegre or HUI.isEstelar -- ESTELAR: la misma disposición
	b.name = HUI:CreateText(b, AL and 13 or HUI.isMinimal and MIN_FONT or 9, C.text, true)
	b.name:SetPoint("TOPLEFT", b.icon, "TOPRIGHT", 7, 1)
	b.name:SetJustifyH("LEFT")
	b.lvl = HUI:CreateText(b, AL and 12 or HUI.isMinimal and MIN_FONT or 9, C.dim, true)
	b.lvl:SetPoint("TOPRIGHT", b, "TOPRIGHT", -10, -(h - PROF_ICON) / 2 - 1)
	b.lvl:SetJustifyH("RIGHT")
	b.trackW = w - 10 - PROF_ICON - 7 - 10
	local track = b:CreateTexture(nil, "BACKGROUND", nil, 2)
	track:SetPoint("BOTTOMLEFT", b.icon, "BOTTOMRIGHT", 7, 1)
	track:SetSize(b.trackW, 5)
	track:SetTexture(M.white)
	track:SetVertexColor(unpack(C.ledOff))
	b.fill = b:CreateTexture(nil, "ARTWORK")
	b.fill:SetPoint("TOPLEFT", track, "TOPLEFT")
	b.fill:SetPoint("BOTTOMLEFT", track, "BOTTOMLEFT")
	b.fill:SetTexture(M.white)
	HUI:AddFlow(b.fill, { slow = true })
	if AL then
		-- ALEGRE: icono redondo (ESTELAR: cuadrado), carril oscuro algo más grueso
		if HUI.isAlegre then
			local mk = b:CreateMaskTexture()
			mk:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
			mk:SetAllPoints(b.icon)
			b.icon:AddMaskTexture(mk)
		end
		b.icon:SetSize(PROF_ICON + 4, PROF_ICON + 4)
		track:SetVertexColor(0, 0, 0, 0.6)
		-- [icono] Nombre grande al lado ········ 36/75 sobre una barra corta
		b.trackW = main and 84 or 70
		track:ClearAllPoints()
		track:SetPoint("BOTTOMRIGHT", b, "RIGHT", -10, -8)
		track:SetSize(b.trackW, 6)
		b.lvl:ClearAllPoints()
		b.lvl:SetPoint("BOTTOMRIGHT", track, "TOPRIGHT", 0, 3)
		b.name:ClearAllPoints()
		b.name:SetPoint("LEFT", b.icon, "RIGHT", 8, 0)
		b.nameW = w - 10 - (PROF_ICON + 4) - 8 - b.trackW - 20
	end
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(C.ink[1], C.ink[2], C.ink[3], 0.10)
	-- 2026-12-22: las principales sin nada al pasar el ratón (solo el resalte);
	-- las secundarias se abren con clic en la flecha. Las filas del desplegable
	-- sí muestran su tooltip.
	if not main then
		b:SetScript("OnEnter", ProfTip)
		b:SetScript("OnLeave", GameTooltip_Hide)
	end
	return b
end

local function PaintProf(b, e)
	local pct = (e.max > 0) and math.min(1, e.level / e.max) or 0
	local full = e.max > 0 and e.level >= e.max
	b.entry = e
	b.icon:SetTexture(e.icon)
	b.name:SetText(e.name)
	HUI:FitText(b.name, b.nameW or (b.trackW - 46))
	b.lvl:SetText(full and "MAX" or (e.level .. "/" .. e.max))
	b.fill:SetWidth(math.max(0.01, b.trackW * pct))
	if HUI.isEstelar then -- ESTELAR: cian; al máximo, verde
		local col = full and ES_COL.perf or C.border
		b.lvl:SetTextColor(col[1], col[2], col[3], 1)
		b.fill:SetVertexColor(col[1], col[2], col[3], 1)
		return
	end
	if HUI.isAlegre then
		local col = full and AL_PROF_MAX or AL_PROF
		b.lvl:SetTextColor(col[1], col[2], col[3], 1)
		b.fill:SetVertexColor(col[1], col[2], col[3], 1)
		return
	end
	b.lvl:SetTextColor(unpack(full and C.led or C.text))
	b.fill:SetVertexColor(unpack(full and C.led or C.accent))
end

local function SetProfSpells(b, e)
	b:SetAttribute("type1", e and e.spells[1] and "spell" or nil)
	b:SetAttribute("spell1", e and e.spells[1] or nil)
	b:SetAttribute("type2", e and e.spells[2] and "spell" or nil)
	b:SetAttribute("spell2", e and e.spells[2] or nil)
end

function DataBar:BuildProfs(bar)
	local blk = CreateFrame("Frame", nil, bar)
	blk:SetSize(1, BAR_H)
	self.profBlock = blk
	self.profMain = {}
	for i = 1, 2 do
		local b = MakeProfButton(blk, "Enso_IPProf" .. i, PROF_W, BAR_H, true)
		b:SetPoint("LEFT", blk, "LEFT", (i - 1) * PROF_W, 0)
		local sep = HUI:CreateLine(b, nil, true)
		sep:SetPoint("TOPLEFT", 0, -6)
		sep:SetPoint("BOTTOMLEFT", 0, 6)
		b:Hide()
		self.profMain[i] = b
	end
	-- Flecha: hay secundarias (también abre el desplegable)
	local chev = CreateFrame("Button", nil, blk)
	chev:SetSize(CHEV_W, BAR_H)
	chev.icon = HUI:CreateIcon(chev, "chevron_up", (HUI.isAlegre or HUI.isEstelar) and 14 or 12,
		(HUI.isAlegre and AL_PROF) or (HUI.isEstelar and C.border) or nil)
	chev.icon:SetPoint("CENTER")
	chev:SetScript("OnClick", function()
		if DataBar.profFly:IsShown() then DataBar.profFly:Hide() else DataBar:OpenProfFly() end
	end)
	chev:Hide()
	self.profChev = chev

	-- Martillo: el taller, sin escribir /enso taller
	local shop = CreateFrame("Button", nil, blk)
	shop:SetSize(self.SHOP_W, BAR_H)
	shop:RegisterForClicks("AnyUp")
	shop.icon = HUI:CreateIcon(shop, "hammer", 15, C.text)
	shop.icon:SetPoint("CENTER")
	local hl = shop:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(C.ink[1], C.ink[2], C.ink[3], 0.10)
	shop:SetScript("OnClick", function(_, button)
		GameTooltip_Hide()
		HUI.modules.Workshop:Toggle(button == "RightButton" and "queue" or nil)
	end)
	shop:SetScript("OnEnter", function(b)
		if DataBar.docked then GameTooltip:SetOwner(b, "ANCHOR_TOP", 0, 4)
		else GameTooltip:SetOwner(b, "ANCHOR_BOTTOM", 0, -4) end
		GameTooltip:AddLine(L["Taller de profesiones"], 1, 1, 1)
		GameTooltip:AddLine(L["Clic: abrir o cerrar"], 0.6, 0.6, 0.6)
		GameTooltip:AddLine(L["Clic derecho: cola de recetas"], 0.6, 0.6, 0.6)
		GameTooltip:Show()
	end)
	shop:SetScript("OnLeave", GameTooltip_Hide)
	shop:Hide()
	self.profShop = shop

	local fly = CreateFrame("Frame", "Enso_IPProfFly", UIParent)
	fly:SetFrameStrata("DIALOG")
	fly:SetSize(FLY_W, FLY_ROW + 8)
	HUI:CreateBackground(fly, C.bg)
	HUI:CreateBorder(fly)
	fly:Hide()
	self.profFly = fly
	self.profRows = {}
	for i = 1, 4 do
		local r = MakeProfButton(fly, "Enso_IPProfS" .. i, FLY_W - 8, FLY_ROW, false)
		r:SetPoint("TOPLEFT", fly, "TOPLEFT", 4, -4 - (i - 1) * FLY_ROW)
		r:Hide()
		self.profRows[i] = r
	end
	local idle = 0
	fly:SetScript("OnUpdate", function(f, dt)
		if f:IsMouseOver() or blk:IsMouseOver() then idle = 0 return end
		idle = idle + dt
		if idle > 0.3 and not InCombatLockdown() then f:Hide() end
	end)
	fly:SetScript("OnShow", function() idle = 0 end)
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("PLAYER_REGEN_DISABLED") -- último momento para tocar botones protegidos
	ev:RegisterEvent("PLAYER_REGEN_ENABLED")
	ev:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_DISABLED" then fly:Hide()
		elseif DataBar.profPending then DataBar:RebuildProfs() end
	end)
end

function DataBar:ProfsOn()
	local cfg = HUI.db.professions
	return self.profBlock and HUI.modules.Professions and not (cfg and cfg.enabled == false)
end

function DataBar:ShopOn()
	local cfg = HUI.db.workshop
	return HUI.modules.Workshop ~= nil and not (cfg and (cfg.enabled == false or cfg.barButton == false))
end

function DataBar:RebuildProfs()
	if not self.profBlock then return end
	if InCombatLockdown() then self.profPending = true self:RefreshProfs() return end
	self.profPending = false
	local PR = HUI.modules.Professions
	local list = (self:ProfsOn() and PR.Scan) and PR:Scan() or {}
	local main, second = {}, {}
	for _, e in ipairs(list) do
		if e.primary and #main < 2 then main[#main + 1] = e else second[#second + 1] = e end
	end
	self.profSecondary = second
	for i, b in ipairs(self.profMain) do
		local e = main[i]
		SetProfSpells(b, e)
		if e then PaintProf(b, e) b:Show() else b.entry = nil b:Hide() end
	end
	for i, r in ipairs(self.profRows) do
		local e = second[i]
		SetProfSpells(r, e)
		if e then PaintProf(r, e) r:Show() else r.entry = nil r:Hide() end
	end
	local n2 = math.min(#second, #self.profRows)
	self.profFly:SetHeight(n2 * FLY_ROW + 8)
	if n2 == 0 then self.profFly:Hide() end
	local w = #main * PROF_W
	self.profChev:ClearAllPoints()
	self.profChev:SetPoint("LEFT", self.profBlock, "LEFT", w, 0)
	self.profChev:SetShown(n2 > 0)
	if n2 > 0 then w = w + CHEV_W end
	local shop = #list > 0 and self:ShopOn()
	self.profShop:ClearAllPoints()
	self.profShop:SetPoint("LEFT", self.profBlock, "LEFT", w, 0)
	self.profShop:SetShown(shop)
	if shop then w = w + self.SHOP_W end
	self.profBlock:SetWidth(math.max(1, w))
	self.profW = w
	self.profBlock:SetShown(w > 1 and self:ItemShown("profs"))
	if self.bar then self.AnchorCells(self, self.docked) end
end

-- Solo textos y barras (vale en combate)
function DataBar:RefreshProfs()
	local PR = HUI.modules.Professions
	if not (self.profBlock and PR and PR.Scan) then return end
	local byName = {}
	for _, e in ipairs(PR:Scan()) do byName[e.name] = e end
	for _, b in ipairs(self.profMain) do
		local e = b.entry and byName[b.entry.name]
		if e and b:IsShown() then PaintProf(b, e) end
	end
	for _, r in ipairs(self.profRows) do
		local e = r.entry and byName[r.entry.name]
		if e and r:IsShown() then PaintProf(r, e) end
	end
end

function DataBar:OpenProfFly()
	local fly = self.profFly
	if not fly or InCombatLockdown() or not HUI.db.locked then return end
	if not (self.profSecondary and #self.profSecondary > 0) then return end
	fly:ClearAllPoints()
	if self.docked then fly:SetPoint("BOTTOMLEFT", self.profBlock, "TOPLEFT", 0, 3)
	else fly:SetPoint("TOPLEFT", self.profBlock, "BOTTOMLEFT", 0, -3) end
	fly:SetScale(self.bar:GetEffectiveScale() / UIParent:GetEffectiveScale())
	fly:Show()
end

---------------------------------------------------------------------------
-- POSICIÓN (HUB-1 > BARS > AL CAMBIAR DE DISEÑO > IP-1):
--   BOTTOM (por defecto) · pegada al borde inferior, de lado a lado; celdas
--                          en dos grupos (sistema a la izquierda, desde GLD a
--                          la derecha) y el centro libre bajo CX-1
--   TOP                  · como antes: arriba al centro, movible
-- Todo lo de abajo se apoya encima (HUI:BottomInset, Arrange.lua).
---------------------------------------------------------------------------
local RIGHT_FROM = "ilvl"

function DataBar:IsDocked()
	local db = HUI.db.databar
	return not (db and db.dock == "TOP")
end

function DataBar:PlaceDocked()
	local bar = self.bar
	bar:ClearAllPoints()
	bar:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 0, 0)
	bar:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", 0, 0)
end

---------------------------------------------------------------------------
-- DISEÑO de IP-1 (HUB-1 > GENERAL > IP-1): cada celda se muestra u oculta,
-- cambia de ancho, va a un lado (con IP-1 abajo: IZQUIERDA, CENTRO o
-- DERECHA) y se ordena. db.databar.cells[clave] = { show, w, side };
-- db.databar.order = { claves }. "profs" es el bloque de profesiones.
-- Arriba (IP-1 movible) todo va en fila en el orden de la lista.
---------------------------------------------------------------------------
DataBar.SIDES = { "LEFT", "CENTER", "RIGHT" }
DataBar.ITEM_LABEL = {
	profs = L["PROFESIONES"], time = L["HORA"], perf = L["RENDIMIENTO"], friends = L["AMIGOS"],
	guild = L["HERMANDAD"], gold = CUR and L["MONEDAS"] or L["ORO"], crests = L["CRESTAS"], ilvl = L["NIVEL DE OBJETO"],
	dur = L["DURABILIDAD"], vol = L["VOLUMEN"], spec = L["ESPECIALIZACIÓN"], pos = L["POSICIÓN"],
	hearth = L["PIEDRA DE HOGAR"],
}
DataBar.ITEM_CODE = { profs = "PROF", perf = "FPS" }
DataBar.ITEM_DESC = {
	profs = L["Profesiones principales con su barra; las secundarias al pasar el ratón por la flecha."],
	time = L["Hora local."],
	perf = L["Imágenes por segundo y latencia."],
	friends = L["Amigos conectados. Clic: lista de amigos."],
	guild = L["Miembros de la hermandad conectados. Clic: hermandad."],
	gold = CUR and L["Oro de este personaje; al pasar el ratón, el oro de todos, las crestas y las demás monedas. Clic: bolsas."]
		or L["Oro de este personaje; en el tooltip, el de todos. Clic: bolsas."],
	crests = L["Crestas de la temporada. Clic: pestaña Monedas."],
	ilvl = L["Nivel de objeto equipado."],
	dur = L["Durabilidad de la pieza más dañada."],
	vol = L["Volumen: rueda para subir o bajar, clic para cambiar de canal."],
	spec = L["Especialización actual."],
	pos = L["Coordenadas en el mapa."],
	hearth = L["Piedra de hogar (al azar o la fijada) y su reutilización. Clic derecho: piedras y teletransportes."],
}

local function Cfg()
	HUI.db.databar = HUI.db.databar or {}
	return HUI.db.databar
end

-- Orden por defecto: hora, profesiones y el resto como en CELLS
function DataBar:DefaultOrder()
	local out = { "time", "profs" }
	for _, c in ipairs(self.cellList or {}) do
		if c.def.key ~= "time" then out[#out + 1] = c.def.key end
	end
	return out
end

function DataBar:DefaultSide(key)
	if key == "time" then return "CENTER" end
	local right = false
	for _, k in ipairs(self:DefaultOrder()) do
		if k == RIGHT_FROM then right = true end
		if k == key then return right and "RIGHT" or "LEFT" end
	end
	return "LEFT"
end

function DataBar:HasItem(key)
	if key == "profs" then return self.profBlock ~= nil end
	return self.cells and self.cells[key] ~= nil
end

-- Orden guardado (sin claves que ya no existan) + las nuevas en su sitio
function DataBar:Order()
	local saved = Cfg().order
	local def = self:DefaultOrder()
	if not saved then return def end
	local out, seen = {}, {}
	for _, k in ipairs(saved) do
		if self:HasItem(k) and not seen[k] then out[#out + 1] = k seen[k] = true end
	end
	for i, k in ipairs(def) do
		if not seen[k] and self:HasItem(k) then table.insert(out, math.min(i, #out + 1), k) seen[k] = true end
	end
	return out
end

function DataBar:Item(key)
	local c = Cfg().cells
	local d = c and c[key]
	local cell = self.cells and self.cells[key]
	local defW = cell and cell.def.width or 0
	local w = (d and d.w) or defW
	-- ALEGRE / ESTELAR: el oro no baja del 85 % de su ancho (un ancho guardado
	-- en TÁCTICO, con «GLD» y letra 12, lo dejaba diminuto tras la burbuja y
	-- la palabra «Gold»)
	if key == "gold" and HUI.noCodes then w = math.max(w, math.floor(defW * 0.85)) end
	-- Lo mismo con «Friends»: un ancho guardado de 106 achicaba palabra y número
	if key == "friends" and HUI.noCodes then w = math.max(w, defW) end
	-- celdas apagadas de serie (POS): solo salen si el usuario las enciende
	local shown
	if d and d.show ~= nil then shown = d.show
	else shown = not (cell and cell.def.offByDefault) end
	return shown, w, (d and d.side) or self:DefaultSide(key), defW
end

function DataBar:ItemShown(key) return (self:Item(key)) end

function DataBar:SetItem(key, field, v)
	local db = Cfg()
	db.cells = db.cells or {}
	db.cells[key] = db.cells[key] or {}
	local d = db.cells[key]
	if field == "show" then
		local cell = self.cells and self.cells[key]
		local def = not (cell and cell.def.offByDefault)
		if (v and true or false) == def then d.show = nil else d.show = v and true or false end
	elseif field == "w" then
		local cell = self.cells and self.cells[key]
		d.w = (not cell or v ~= cell.def.width) and v or nil
	elseif field == "side" then d.side = (v ~= self:DefaultSide(key)) and v or nil end
	if not next(d) then db.cells[key] = nil end
	self:ApplyDesign()
end

-- Celdas por lado, en orden (visible = solo las que se ven)
function DataBar:Lanes(visible)
	local lanes = { LEFT = {}, CENTER = {}, RIGHT = {} }
	for _, k in ipairs(self:Order()) do
		local show, _, side = self:Item(k)
		if not visible or (show and (k ~= "profs" or (self.profW or 0) > 1)) then
			table.insert(lanes[side] or lanes.LEFT, k)
		end
	end
	return lanes
end

-- Mover una celda a un lado y posición (index dentro de ese lado, sin ella)
function DataBar:MoveItem(key, side, index)
	local db = Cfg()
	local order = self:Order()
	for i = #order, 1, -1 do if order[i] == key then table.remove(order, i) end end
	db.cells = db.cells or {}
	db.cells[key] = db.cells[key] or {}
	db.cells[key].side = (side ~= self:DefaultSide(key)) and side or nil
	if not next(db.cells[key]) then db.cells[key] = nil end
	-- posición global: antes del index-ésimo de ese lado, o tras el último
	local lane = {}
	for i, k in ipairs(order) do
		local _, _, s = self:Item(k)
		if s == side then lane[#lane + 1] = i end
	end
	local at
	if lane[index] then at = lane[index]
	elseif #lane > 0 then at = lane[#lane] + 1
	else at = #order + 1 end
	table.insert(order, at, key)
	db.order = order
	self:ApplyDesign()
end

function DataBar:ResetDesign()
	local db = Cfg()
	db.cells, db.order = nil, nil
	db.vis, db.bg, db.font = nil, nil, nil
	for _, cell in pairs(self.cells or {}) do self:ApplyCellLook(cell) end
	self:ApplyBarLook()
	self:ApplyDesign()
end

---------------------------------------------------------------------------
-- DISEÑADOR v2 (2026-12-22; ideas tomadas de cómo organiza EllesmereUI su
-- barra de datos, código propio): opciones por celda (icono, rótulo,
-- formato), plantillas, visibilidad de la barra, fondo, letra y el
-- resaltado de la celda real al pasar por ella en HUB-1.
---------------------------------------------------------------------------
function DataBar:Opt(key, opt)
	local c = Cfg().cells
	return c and c[key] and c[key][opt]
end

function DataBar:SetOpt(key, opt, v)
	local db = Cfg()
	db.cells = db.cells or {}
	db.cells[key] = db.cells[key] or {}
	db.cells[key][opt] = v
	if not next(db.cells[key]) then db.cells[key] = nil end
	local cell = self.cells and self.cells[key]
	if cell then self:ApplyCellLook(cell) UpdateCell(cell) end
	self:ApplyDesign()
end

-- Formatos que ofrece cada celda (HUB-1 los enseña como opciones)
DataBar.FORMATS = {
	time = { { nil, "24 H" }, { "12", "12 H" }, { "24S", L["CON SEGUNDOS"] } },
	perf = { { nil, "FPS + MS" }, { "FPS", "FPS" }, { "MS", "MS" } },
	gold = { { nil, L["COMPLETO"] }, { "GOLD", L["SOLO ORO"] } },
}

-- Icono, rótulo y letra de una celda
function DataBar:ApplyCellLook(cell)
	local key = cell.def.key
	local showIcon = self:Opt(key, "icon") ~= false
	local showLabel = self:Opt(key, "label") ~= false
	if cell.icon and not HUI.isEstelar then
		cell.icon:SetShown(showIcon)
		if cell.bub then cell.bub:SetShown(showIcon) end
	end
	cell.label:ClearAllPoints()
	if HUI.isEstelar and cell.strip then
		cell.label:SetPoint("LEFT", cell.strip, "RIGHT", 7, 0)
	elseif showIcon and cell.bub then
		cell.label:SetPoint("LEFT", cell.bub, "RIGHT", 6, 0)
	elseif showIcon and cell.icon then
		cell.label:SetPoint("LEFT", cell.icon, "RIGHT", 5, 0)
	else
		cell.label:SetPoint("LEFT", cell, "LEFT", 10, 0)
	end
	cell.label:SetText(showLabel and (cell.labelText or "") or "")
	local d = Cfg().font or 0
	if cell.vSize then HUI:SetFont(cell.value, cell.vSize + d, true) end
	if cell.lSize then HUI:SetFont(cell.label, cell.lSize + d, cell.lBold) end
	DataBar.FitCell(cell, cell.w or cell.def.width)
end

-- Plantillas: qué celdas se ven (el orden y los anchos no se tocan)
DataBar.TEMPLATES = {
	{ id = "FULL", label = L["COMPLETA"] },
	{ id = "ESSENTIAL", label = L["ESENCIAL"],
		keys = { time = true, perf = true, profs = true, gold = true, xp = true, dur = true, hearth = true } },
	{ id = "LIGHT", label = L["MÍNIMA"], keys = { time = true, gold = true, hearth = true } },
}
function DataBar:ApplyTemplate(id)
	local tpl
	for _, t in ipairs(self.TEMPLATES) do if t.id == id then tpl = t end end
	if not tpl then return end
	local db = Cfg()
	db.cells = db.cells or {}
	for _, k in ipairs(self:Order()) do
		local d = db.cells[k] or {}
		if not tpl.keys then
			d.show = nil
		else
			local cell = self.cells and self.cells[k]
			local def = not (cell and cell.def.offByDefault)
			local want = tpl.keys[k] and true or false
			if want == def then d.show = nil else d.show = want end
		end
		db.cells[k] = next(d) and d or nil
	end
	self:ApplyDesign()
end

-- Fondo (nil = el del estilo) y visibilidad (nil = siempre · COMBAT = se
-- oculta en combate · MOUSE = solo al pasar el ratón). Con alfa: la barra
-- lleva botones seguros y no se puede ocultar en combate.
function DataBar:ApplyBarLook()
	local bar = self.bar
	if not (bar and bar.huiBg) then return end
	local a = Cfg().bg
	if a then
		bar.huiBg:SetAlpha(1)
		if HUI.isMinimal then bar.huiBg:SetVertexColor(0, 0, 0, a / 100)
		else bar.huiBg:SetVertexColor(C.bg[1], C.bg[2], C.bg[3], a / 100) end
		self.bgTouched = true
	elseif self.bgTouched then
		self.bgTouched = nil
		if HUI.isMinimal then bar.huiBg:SetAlpha(0)
		else bar.huiBg:SetVertexColor(unpack(C.bg)) end
	end
	if not self.visDriver then
		local drv = CreateFrame("Frame", nil, UIParent)
		local acc = 0
		drv:SetScript("OnUpdate", function(_, dt)
			acc = acc + dt
			if acc < 0.05 then return end
			acc = 0
			local b = DataBar.bar
			if not b then return end
			local vis, want = Cfg().vis, 1
			if not HUI.db.locked or DataBar.forceShow then want = 1
			elseif vis == "COMBAT" then want = InCombatLockdown() and 0 or 1
			elseif vis == "MOUSE" then
				local fly = DataBar.profFly
				want = (b:IsMouseOver(6, -2, -2, 2) or (fly and fly:IsShown())) and 1 or 0
			end
			local cur = b:GetAlpha()
			if math.abs(cur - want) < 0.02 then
				if cur ~= want then b:SetAlpha(want) end
				return
			end
			b:SetAlpha(cur + (want - cur) * 0.35)
		end)
		self.visDriver = drv
	end
end

-- HUB-1: al pasar por una celda del diseñador se marca la de la barra real
function DataBar:Highlight(key)
	local f = key and (key == "profs" and self.profBlock or (self.cells and self.cells[key]))
	local hl = self.hl
	if not hl then
		if not self.bar then return end
		hl = CreateFrame("Frame", nil, self.bar)
		hl:SetFrameLevel(self.bar:GetFrameLevel() + 40)
		local t = hl:CreateTexture(nil, "OVERLAY")
		t:SetAllPoints()
		t:SetTexture(M.white)
		t:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.22)
		local line = hl:CreateTexture(nil, "OVERLAY", nil, 1)
		line:SetTexture(M.white)
		line:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 1)
		line:SetHeight(2)
		line:SetPoint("BOTTOMLEFT")
		line:SetPoint("BOTTOMRIGHT")
		self.hl = hl
	end
	if f and f:IsShown() then
		hl:ClearAllPoints()
		hl:SetAllPoints(f)
		hl:Show()
		self.forceShow = true
	else
		hl:Hide()
		self.forceShow = nil
	end
end

-- Aplicar anchos, visibilidad y orden (fuera de combate: hay botones seguros)
function DataBar:ApplyDesign()
	if not self.bar then return end
	if InCombatLockdown() then self.designPending = true return end
	self.designPending = false
	self:ApplyBarLook()
	for key, cell in pairs(self.cells) do
		local _, w = self:Item(key)
		if cell.w ~= w then DataBar.FitCell(cell, w) UpdateCell(cell) end
	end
	self:ApplyDock()
end

-- Ancho de IP-1 arriba: código + lo que se ve
function DataBar:TopWidth()
	local w = self.codeCell and self.codeCell:GetWidth() or 0
	for _, k in ipairs(self:Order()) do
		local show, cw = self:Item(k)
		if show then
			if k == "profs" then w = w + ((self.profW or 0) > 1 and self.profW or 0)
			else w = w + cw end
		end
	end
	return w
end

-- Colocar las celdas. Abajo: izquierda tras el código, centro alrededor del
-- centro de la barra, derecha hasta el micromenú. Arriba: en fila.
local function AnchorCells(self, docked)
	if InCombatLockdown() then self.designPending = true return end
	local items = {}
	for k, c in pairs(self.cells or {}) do items[k] = c end
	items.profs = self.profBlock
	local lanes = self:Lanes(true)
	local vis = {}
	for _, side in ipairs(self.SIDES) do for _, k in ipairs(lanes[side]) do vis[k] = true end end
	for k, f in pairs(items) do
		f:ClearAllPoints()
		f:SetShown(vis[k] or false)
	end
	-- Abajo la barra va a todo el ancho, pero lo de dentro se queda en la zona
	-- de juego (pantallas anchas; en las demás x0 = 0)
	local k = UIParent:GetEffectiveScale() / self.bar:GetEffectiveScale()
	local x0 = docked and (HUI:ZoneRect()) * k or 0
	local prev = self.codeCell
	prev:ClearAllPoints()
	prev:SetPoint("LEFT", self.bar, "LEFT", x0, 0)
	local function Chain(f)
		f:SetPoint("LEFT", prev, "RIGHT", 0, 0)
		prev = f
	end
	local host = self.menuHost
	if docked then
		local leftEnd = x0 + self.codeCell:GetWidth()
		for _, k in ipairs(lanes.LEFT) do Chain(items[k]) leftEnd = leftEnd + items[k]:GetWidth() end
		-- El centro va centrado, pero si la izquierda ya llega hasta ahí
		-- (profesiones + crestas en retail) se corre a la derecha en vez de
		-- montarse; y si choca con la derecha, se arrima a ella
		local total, rightW = 0, (host and host:IsShown()) and host:GetWidth() or 0
		for _, k in ipairs(lanes.CENTER) do total = total + items[k]:GetWidth() end
		for _, k in ipairs(lanes.RIGHT) do rightW = rightW + items[k]:GetWidth() end
		local barW = self.bar:GetWidth()
		if not barW or barW < 1 then barW = UIParent:GetWidth() * k end
		local x = math.max(barW / 2 - total / 2, leftEnd)
		if x + total > barW - x0 - rightW then x = math.max(leftEnd, barW - x0 - rightW - total) end
		for _, k in ipairs(lanes.CENTER) do
			items[k]:SetPoint("LEFT", self.bar, "LEFT", x, 0)
			x = x + items[k]:GetWidth()
		end
		local nextCell = (host and host:IsShown()) and host or nil
		if host then
			host:ClearAllPoints()
			host:SetPoint("RIGHT", self.bar, "RIGHT", -x0, 0)
		end
		for i = #lanes.RIGHT, 1, -1 do
			local c = items[lanes.RIGHT[i]]
			if nextCell then c:SetPoint("RIGHT", nextCell, "LEFT", 0, 0)
			else c:SetPoint("RIGHT", self.bar, "RIGHT", -x0, 0) end
			nextCell = c
		end
	else
		for _, k in ipairs(self:Order()) do
			if vis[k] then Chain(items[k]) end
		end
		if self.bar then self.bar:SetWidth(self:TopWidth()) end
	end
end
DataBar.AnchorCells = AnchorCells

function DataBar:ApplyDock()
	local bar = self.bar
	if not bar or InCombatLockdown() then return end
	local docked = self:IsDocked()
	self.docked = docked
	bar.huiDock = docked and function() DataBar:PlaceDocked() end or nil
	-- Micromenú (MN-1) dentro de IP-1 cuando va abajo
	local mn = HUI.modules.Menu
	if self.menuHost then
		self.menuHost:SetShown(docked)
		if mn and mn.SetHost and mn.panel then mn:SetHost(docked and self.menuHost or nil) end
	end
	AnchorCells(self, docked)
	if docked then
		self:PlaceDocked()
	else
		bar:SetWidth(self:TopWidth())
		HUI:RestorePosition(bar)
	end
end

function DataBar:SetDock(where)
	HUI.db.databar = HUI.db.databar or {}
	HUI.db.databar.dock = (where == "TOP") and "TOP" or nil
	self:ApplyDock()
end

function DataBar:OnLockChanged(locked)
	if InCombatLockdown() then return end
	for _, s in ipairs(self.secureCells or {}) do s:SetShown(locked) end
end

function DataBar:Refresh(which)
	for key, cell in pairs(self.cells) do
		if which == "*" or which == key or (which == "tick" and TICKED[key]) then
			UpdateCell(cell)
		end
	end
end

function DataBar:Enable()
	if HUI.isAlegre or HUI.isEstelar then -- ESTELAR: los mismos tamaños que ALEGRE
		BAR_H = AL_BAR_H
		PROF_W, FLY_W = 260, 250 -- nombre de la profesión al lado del icono
		FLY_ROW = 38
		-- etiquetas con palabras y letra más grande: celdas algo más anchas
		for _, def in ipairs(CELLS) do def.width = math.floor(def.width * 1.2 + 0.5) end
		-- «Friends» es la palabra más larga para su celda: el número quedaba pegado
		for _, def in ipairs(CELLS) do if def.key == "friends" then def.width = def.width + 24 end end
	end
	if HUI.isMinimal then
		BAR_H = MIN_BAR_H
		PROF_W, PROF_ICON = 236, 24 -- (2026-12-22: más larga; «Leatherworking 44/150» no cabía)
		FLY_W = 252
		-- letra 15: celdas algo más anchas (igual crecen si el valor no cabe)
		for _, def in ipairs(CELLS) do def.width = math.floor(def.width * 1.12 + 0.5) end
	end
	-- ALTO elegido en HUB-1 (se aplica al recargar)
	local hcfg = HUI.db.databar and HUI.db.databar.h
	if hcfg then BAR_H = math.max(26, math.min(60, hcfg)) end
	local bar = HUI:CreatePanel("Enso_DataBar", UIParent)
	bar:SetHeight(BAR_H)
	bar:SetFrameStrata("MEDIUM")
	-- Abajo, el centro se calcula con el ancho de la barra: al cambiar de
	-- resolución o escala se vuelve a colocar
	bar:HookScript("OnSizeChanged", function()
		if DataBar.docked and DataBar.cells then AnchorCells(DataBar, true) end
	end)

	-- Bloque de código "■ [IP-1]" a la izquierda (código en etiqueta rellena)
	local codeCell = CreateFrame("Frame", nil, bar)
	codeCell:SetSize(66, BAR_H)
	codeCell:SetPoint("LEFT", 0, 0)
	if HUI.noCodes then
		-- 2026-12-22: sin el rótulo «Data bar» (solo un margen); el nombre sale
		-- al mover la interfaz (MakeMovable)
		codeCell:SetWidth(HUI.isMinimal and 6 or 8)
	else
	local led = HUI:CreateLED(codeCell)
	led:SetPoint("LEFT", 10, 0)
	led:SetState("off")
	local code = HUI:CreateText(codeCell, 10, C.text, true)
	code:SetPoint("LEFT", led, "RIGHT", 14, 0)
	code:SetText(HUI:ShowCode("IP-1"))
	HUI:TacFont(code, 12)
	local tag = HUI:CodeTag(codeCell, code)
	tag:ClearAllPoints()
	tag:SetPoint("TOPLEFT", code, "TOPLEFT", -9, 3)
	tag:SetPoint("BOTTOMRIGHT", code, "BOTTOMRIGHT", 9, -2)
	end

	self.cells = {}
	self.cellList = {}
	local prev, width = codeCell, codeCell:GetWidth()
	for _, def in ipairs(CELLS) do
		if def.retailOnly and HUI.IS_FOREVER then def = nil end
		if def and def.merged then def = nil end
		-- XP: no sale si ya estás al nivel máximo (o con la XP desactivada)
		if def and def.levelingOnly and (UnitXPMax("player") == 0
			or (IsPlayerAtEffectiveMaxLevel and IsPlayerAtEffectiveMaxLevel())
			or (IsXPUserDisabled and IsXPUserDisabled())) then def = nil end
		if def then
		local cell = CreateCell(bar, def, prev)
		self.cells[def.key] = cell
		self.cellList[#self.cellList + 1] = cell
		prev, width = cell, width + def.width
		end
	end
	bar:SetWidth(width)
	self.codeCell, self.width = codeCell, width
	self.bar = bar
	self:BuildProfs(bar)
	-- Hueco del micromenú (Menu.lua lo rellena con los botones de Blizzard)
	local host = CreateFrame("Frame", nil, bar)
	host:SetSize(1, BAR_H)
	local hsep = HUI:CreateLine(host, nil, true)
	hsep:SetPoint("TOPLEFT", 0, -6)
	hsep:SetPoint("BOTTOMLEFT", 0, 6)
	self.menuHost = host
	-- ABAJO A TODO EL ANCHO: fija al borde inferior (no se arrastra; la
	-- recoloca HUI:RestorePosition llamando a huiDock)
	bar.huiDock = DataBar:IsDocked() and function() DataBar:PlaceDocked() end or nil

	HUI:MakeMovable(bar, "databar", { "TOP", "TOP", 0, -8 }, { label = "IP-1  ·  DATA" })
	for _, cell in pairs(self.cells) do self:ApplyCellLook(cell) end
	self:ApplyDesign()
	-- (el estilo MINIMAL quita el fondo al crear el panel: el elegido va después)
	C_Timer.After(1, function() DataBar:ApplyBarLook() end)
	local regen = CreateFrame("Frame")
	regen:RegisterEvent("PLAYER_REGEN_ENABLED")
	regen:SetScript("OnEvent", function()
		if DataBar.designPending then DataBar:ApplyDesign() end
		DataBar:GrowPending()
	end)

	-- Eventos
	local ev = CreateFrame("Frame")
	for event in pairs(EVENT_MAP) do HUI:SafeRegister(ev, event) end
	ev:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_MONEY" or event == "PLAYER_ENTERING_WORLD" then SaveGold() end
		DataBar:Refresh(EVENT_MAP[event])
	end)

	C_Timer.NewTicker(0.5, function() DataBar:Refresh("tick") end)
	-- Lista de la hermandad: pedirla al entrar y cada minuto (el juego la limita)
	C_Timer.After(3, RequestGuildRoster)
	C_Timer.NewTicker(60, RequestGuildRoster)
	self:Refresh("*")
end
