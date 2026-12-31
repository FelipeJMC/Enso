-- Enso · Compartir el perfil (2026-12-31): un texto con el aspecto y la
-- colocación, por partes, para pasarlo a otra persona.
--
--   SH.Export(parts) → texto        SH.Read(texto) → perfil (o nil, motivo)
--   SH.Apply(perfil, parts)         guarda antes una copia de lo tuyo
--
-- El texto NUNCA se ejecuta: lo lee SH.Parse, que solo entiende tablas, textos,
-- números y sí / no. De lo leído solo entra lo que está en SH.PARTS y es del
-- mismo tipo que lo que ya hay. No viajan nombre, oro, personajes, teclas ni
-- hechizos: esos datos no están en ninguna parte (y Clean quita los sueltos).
--
--   ENSO2:<base64 de texto comprimido>   ENSO2T:<texto sin comprimir>
--   HUI1:<texto>                         el formato de antes (estilo y diseño)

local _, ns = ...
local HUI = ns.HUI
local L = ns.L

local SH = {}
ns.Share = SH

-- keys: tablas de EnsoDB enteras · style: campos de db.style · on: solo si cada
-- módulo está encendido. Lo que no esté aquí no sale ni entra.
SH.PARTS = {
	{ key = "STYLE", label = L["Estilo y colores"],
		style = { "look", "theme", "accent", "font", "fontScale", "barTex", "health", "frameColor", "frameColors", "per",
			"smooth", "shadowMode", "monoA" } },
	{ key = "PLACE", label = L["Posiciones y tamaños"], keys = { "layout", "layouts", "arrangePreset", "zone", "roleAuto" },
		style = { "uiScale" } },
	{ key = "FRAMES", label = L["Marcos de unidad"], keys = { "unitframes", "party", "raid" } },
	{ key = "PLATES", label = L["Placas de nombre"], keys = { "plates" } },
	{ key = "QUESTS", label = L["Lista de misiones"], keys = { "objectives", "quests" } },
	{ key = "BARS", label = L["Barras y reutilizaciones"], keys = { "actionbars", "console", "cooldowns", "cdmCenter", "consumables", "classpanel" } },
	{ key = "CIRCLE", label = L["Círculo y animaciones"], keys = { "circle", "combat" }, style = { "anim" } },
	{ key = "PANELS", label = L["Paneles y módulos"], keys = { "databar", "tooltip", "chat", "inventory", "character", "skins", "meter",
		"lootfeed", "raidcds", "reminders", "threat", "swing", "skyriding", "camp", "rest" }, on = true },
}
-- Dentro de esas tablas, lo que es de cada uno (o de cada pantalla)
local MINE = {
	plates = { before = true, asked = true },
	console = { emUser = true },
	inventory = { protected = true, junkMark = true, pinned = true, pos = true },
	character = { pos = true },
	objectives = { saved = true, last = true, pin = true },
	quests = { saved = true },
}
SH.MINE = MINE

local MAX_DEPTH, MAX_NODES, MAX_TEXT, MAX_STRING = 14, 30000, 400000, 120

---------------------------------------------------------------------------
-- Escribir y leer
---------------------------------------------------------------------------
local function Num(v)
	if v ~= v or v == math.huge or v == -math.huge then return "0" end
	local s = v == math.floor(v) and math.abs(v) < 1e15 and string.format("%d", v) or string.format("%.6g", v)
	return (s:gsub(",", "."))
end
local function Quote(s)
	return '"' .. s:gsub('[%c"\\]', function(c) return string.format("\\%03d", c:byte()) end) .. '"'
end
local function SortKey(a, b)
	if type(a) == type(b) then return a < b end
	return type(a) == "number"
end
function SH.Serialize(v)
	local t = type(v)
	if t == "table" then
		local keys, out = {}, {}
		for k in pairs(v) do if type(k) == "number" or type(k) == "string" then keys[#keys + 1] = k end end
		table.sort(keys, SortKey)
		for _, k in ipairs(keys) do
			local val = SH.Serialize(v[k])
			if val then out[#out + 1] = "[" .. (type(k) == "number" and Num(k) or Quote(k)) .. "]=" .. val end
		end
		return "{" .. table.concat(out, ",") .. "}"
	elseif t == "string" then return Quote(v)
	elseif t == "number" then return Num(v)
	elseif t == "boolean" then return v and "true" or "false" end
end

-- Lector: { [clave]=valor,... }. Cualquier otra cosa es un texto dañado
local ESC = { n = "\n", r = "\r", t = "\t", a = "\a", b = "\b", f = "\f", v = "\v" }
function SH.Parse(text)
	if type(text) ~= "string" or #text > MAX_TEXT then return end
	local pos, nodes = 1, 0
	local bad = {}
	local function Fail() error(bad, 0) end
	local function Skip() pos = text:match("^%s*()", pos) end
	local function Str()
		local out = {}
		pos = pos + 1
		while true do
			local chunk, p = text:match('^([^"\\]*)()', pos)
			out[#out + 1] = chunk
			local c = text:sub(p, p)
			if c == '"' then pos = p + 1 break end
			if c ~= "\\" then Fail() end
			local digits = text:match("^%d%d?%d?", p + 1)
			if digits then
				local n = tonumber(digits)
				if n > 255 then Fail() end
				out[#out + 1] = string.char(n)
				pos = p + 1 + #digits
			else -- (los perfiles de antes traen los de %q)
				local e = text:sub(p + 1, p + 1)
				if e == "" then Fail() end
				out[#out + 1] = ESC[e] or e
				pos = p + 2
			end
		end
		return table.concat(out)
	end
	local function Number()
		local s = text:match("^%-?%d+%.?%d*[eE]?[%+%-]?%d*", pos)
		local n = s and tonumber(s)
		if not n or n ~= n or math.abs(n) > 1e15 then Fail() end
		pos = pos + #s
		return n
	end
	local Value
	local function Table(depth)
		if depth > MAX_DEPTH then Fail() end
		local t = {}
		pos = pos + 1
		Skip()
		while text:sub(pos, pos) ~= "}" do
			if text:sub(pos, pos) ~= "[" then Fail() end
			pos = pos + 1
			local k
			if text:sub(pos, pos) == '"' then k = Str() else k = Number() end
			pos = text:match("^%s*%]%s*=%s*()", pos)
			if not pos then Fail() end
			t[k] = Value(depth + 1)
			Skip()
			local c = text:sub(pos, pos)
			if c == "," then pos = pos + 1 Skip() elseif c ~= "}" then Fail() end
		end
		pos = pos + 1
		return t
	end
	function Value(depth)
		nodes = nodes + 1
		if nodes > MAX_NODES then Fail() end
		local c = text:sub(pos, pos)
		if c == "{" then return Table(depth)
		elseif c == '"' then return Str()
		elseif c:match("[%d%-]") then return Number() end
		local word = text:match("^%a+", pos)
		pos = pos + #(word or "")
		if word == "true" then return true elseif word == "false" then return false elseif word == "nil" then return nil end
		Fail()
	end
	Skip()
	local ok, v = pcall(function()
		local v = Value(1)
		Skip()
		if pos <= #text then Fail() end
		return v
	end)
	if ok and type(v) == "table" then return v end
end

---------------------------------------------------------------------------
-- Limpiar: nada con tu nombre ni con el de tus personajes
---------------------------------------------------------------------------
local function MyNames()
	local names = {}
	local function Add(n)
		-- (los nombres llevan solo la inicial en mayúscula; las opciones, no)
		if type(n) == "string" and #n >= 3 then names[#names + 1] = n end
	end
	Add(UnitName and UnitName("player"))
	Add(GetRealmName and GetRealmName())
	Add(GetGuildInfo and (GetGuildInfo("player")))
	for k, v in pairs(type(HUI.db.alts) == "table" and HUI.db.alts or {}) do
		if type(k) == "string" then for part in k:gmatch("[^%-]+") do Add(strtrim and strtrim(part) or part) end end
		if type(v) == "table" then Add(v.name) end
	end
	return names
end
local function Personal(s, names)
	if type(s) ~= "string" then return false end
	-- (las opciones son claves cortas: un enlace o un texto largo no es una opción)
	if #s > MAX_STRING or s:find("[|%c]") then return true end
	for _, n in ipairs(names) do if s:find(n, 1, true) then return true end end
	return false
end
local function Clean(v, names)
	if type(v) ~= "table" then return v end
	local t = {}
	for k, x in pairs(v) do
		local plain = type(x) == "table" or type(x) == "number" or type(x) == "boolean" or type(x) == "string"
		if plain and not Personal(k, names) and not Personal(x, names) then t[k] = Clean(x, names) end
	end
	return t
end
local function Without(v, drop)
	if type(v) ~= "table" or not drop then return v end
	local t = {}
	for k, x in pairs(v) do if not drop[k] then t[k] = x end end
	return t
end

---------------------------------------------------------------------------
-- Exportar
---------------------------------------------------------------------------
-- parts[clave] == false: esa parte no va (sin tabla, van todas)
function SH.Collect(parts)
	local db, names = HUI.db, MyNames()
	local p = { v = 2, look = HUI:LookKey(db.style.look), style = {}, data = {}, on = nil }
	local w, h = 0, 0
	if GetPhysicalScreenSize then w, h = GetPhysicalScreenSize() end
	p.w, p.h = w, h
	p.forever = HUI.IS_FOREVER and true or false
	p.parts = {}
	for _, part in ipairs(SH.PARTS) do
		if not (parts and parts[part.key] == false) then
			p.parts[part.key] = true
			for _, k in ipairs(part.style or {}) do p.style[k] = Clean(db.style[k], names) end
			for _, k in ipairs(part.keys or {}) do p.data[k] = Clean(Without(db[k], MINE[k]), names) end
			if part.on then p.on = HUI:ModulesOn() end
		end
	end
	if p.parts.STYLE then p.style.look = p.look end
	if type(p.data.layouts) == "table" then -- (sitios de los estilos retirados)
		for _, l in pairs(p.data.layouts) do if type(l) == "table" then l.byConsole = nil end end
	end
	return p
end
function SH.Export(parts)
	local text = SH.Serialize(SH.Collect(parts))
	local E = C_EncodingUtil
	if E and E.CompressString and E.EncodeBase64 then
		local ok, out = pcall(function() return E.EncodeBase64(E.CompressString(text)) end)
		if ok and type(out) == "string" and out ~= "" then return "ENSO2:" .. out end
	end
	return "ENSO2T:" .. text
end

---------------------------------------------------------------------------
-- Leer un texto pegado
---------------------------------------------------------------------------
local BROKEN = L["El texto está incompleto o dañado. Cópialo otra vez entero."]

local function Old(body)
	local d = SH.Parse(body)
	if not d or type(d.style) ~= "table" and type(d.layout) ~= "table" then return end
	local p = { v = 1, style = type(d.style) == "table" and d.style or {}, data = {}, parts = {} }
	p.look = type(p.style.look) == "string" and p.style.look or nil
	if type(d.style) == "table" then p.parts.STYLE = true end
	if type(d.layout) == "table" then p.parts.PLACE, p.active = true, d.layout end
	return p
end

function SH.Read(text)
	text = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if text == "" then return nil end
	if #text > MAX_TEXT then return nil, BROKEN end
	local kind, body = text:match("^(%u+%d%u?):(.+)$")
	if kind == "HUI1" then
		local p = Old(body)
		if p then return p end
		return nil, BROKEN
	elseif kind == "ENSO2" then
		local E = C_EncodingUtil
		if not (E and E.DecompressString and E.DecodeBase64) then return nil, L["Este cliente no puede leer ese texto."] end
		local ok, out = pcall(function() return E.DecompressString(E.DecodeBase64((body:gsub("%s", "")))) end)
		if not ok or type(out) ~= "string" then return nil, BROKEN end
		body = out
	elseif kind ~= "ENSO2T" then
		return nil, L["Ese texto no es un perfil de Enso."]
	end
	local p = SH.Parse(body)
	if not p or p.v ~= 2 or type(p.style) ~= "table" or type(p.data) ~= "table" or type(p.parts) ~= "table" then return nil, BROKEN end
	return p
end

-- Una línea sobre el perfil leído: estilo y pantalla de donde sale
function SH.About(p)
	local look = p.look == "ALEGRE" and "POP" or p.look == "MINIMAL" and "ZEN" or nil
	local w, h = tonumber(p.w), tonumber(p.h)
	local from = w and h and w > 0 and h > 0 and string.format("%d × %d", w, h) or nil
	if look and from then return L["Perfil %s hecho en %s. Elige qué partes quieres usar."]:format(look, from) end
	if look then return L["Perfil %s. Elige qué partes quieres usar."]:format(look) end
	return L["Elige qué partes quieres usar."]
end

---------------------------------------------------------------------------
-- Aplicar
---------------------------------------------------------------------------
-- Lo nuevo sobre lo de ahora: mismo tipo, o no entra. have = lo que hay ahora
local function Fit(new, have, depth)
	if have ~= nil and type(new) ~= type(have) then return have end
	if type(new) ~= "table" then
		if type(new) == "string" and (#new > MAX_STRING or new:find("[|%c]")) then return have end
		return new
	end
	if depth > MAX_DEPTH then return have end
	local t = {}
	for k, v in pairs(new) do t[k] = Fit(v, type(have) == "table" and have[k] or nil, depth + 1) end
	return t
end

local LOOKS = { MINIMAL = true, ALEGRE = true }
local GEOMETRY = { "positions", "scales", "alphas", "hidden" }

-- Cambia HUI.db con las partes elegidas del perfil. No recarga
function SH.Merge(p, parts)
	local db = HUI.db
	local function Has(part) return p.parts[part.key] and not (parts and parts[part.key] == false) end
	-- otro estilo: primero se cambia a él, con lo que tuvieras allí
	if Has(SH.PARTS[1]) and LOOKS[p.style.look or ""] then HUI:SetLook(p.style.look, true) end
	for _, part in ipairs(SH.PARTS) do
		if Has(part) then
			for _, k in ipairs(part.style or {}) do
				local v = p.style[k]
				if v ~= nil and k ~= "look" then db.style[k] = Fit(v, db.style[k], 1) end
			end
			for _, k in ipairs(part.keys or {}) do
				if p.data[k] ~= nil then
					local have = db[k]
					local new = Fit(p.data[k], have, 1)
					if type(new) == "table" and new ~= have then
						-- lo que es de cada uno se queda; encendido o no lo dice PANELS
						local mine = type(have) == "table" and have or {}
						for m in pairs(MINE[k] or {}) do new[m] = mine[m] end
						new.enabled = mine.enabled
					end
					db[k] = new
				end
			end
			local layout = part.key == "PLACE" and type(p.active) == "table" and db.layouts and db.layouts[HUI.layoutName]
			if layout then
				for _, g in ipairs(GEOMETRY) do
					if type(p.active[g]) == "table" then layout[g] = Fit(p.active[g], nil, 1) end
				end
			end
			if part.on and type(p.on) == "table" then HUI:SetModulesOn(p.on) end
		end
	end
end

-- Con copia de lo tuyo antes. Después hay que recargar (HUI:Reload)
function SH.Apply(p, parts)
	local copy = HUI:SaveNamedProfile(L["Antes de importar"])
	SH.Merge(p, parts)
	HUI:SaveLookProfile(HUI:LookKey(HUI.db.style.look))
	return copy
end
