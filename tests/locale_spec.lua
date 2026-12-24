local T = ...
local stub, test, eq = T.stub, T.test, T.eq

-- ns con Locale.lua cargado como en un cliente con ese idioma
local function locale(client, db)
	local env = setmetatable({ GetLocale = function() return client end, EnsoDB = db }, { __index = _G })
	local ns = {}
	local chunk = assert(loadfile(stub.root .. "Locale.lua"))
	setfenv(chunk, env)
	chunk("Enso", ns)
	return ns
end

test("idioma: esES y esMX en español, el resto en inglés", function()
	local ns = locale("esES")
	for loc, want in pairs({ esES = "es", esMX = "es", enUS = "en", enGB = "en",
		deDE = "en", ptBR = "en", koKR = "en" }) do
		eq(ns.LangFor(loc), want, loc)
		local other = locale(loc)
		eq(other.LANG, want, "LANG en " .. loc)
		eq(other.AUTO_LANG, want, "AUTO_LANG en " .. loc)
		eq(other.L["ANIMACIONES"], want == "en" and "ANIMATIONS" or "ANIMACIONES", "texto en " .. loc)
	end
end)

test("idioma: elección manual en vivo y vuelta al automático", function()
	for _, client in ipairs({ "esES", "deDE" }) do
		local ns = locale(client)
		local L = ns.L -- los módulos guardan la tabla al cargar
		ns.SetLang("en")
		eq(ns.LANG, "en", "LANG")
		eq(L["ANIMACIONES"], "ANIMATIONS", "en")
		ns.SetLang("es")
		eq(ns.LANG, "es", "LANG")
		eq(L["ANIMACIONES"], "ANIMACIONES", "es")
		ns.SetLang(nil)
		eq(ns.LANG, ns.AUTO_LANG, "automático")
		eq(L["ANIMACIONES"], client == "esES" and "ANIMACIONES" or "ANIMATIONS", "automático en " .. client)
	end
end)

test("idioma: la elección guardada rige ya al cargar Locale.lua", function()
	local ns = locale("esES", { lang = "en" })
	eq(ns.LANG, "en", "LANG")
	eq(ns.AUTO_LANG, "es", "AUTO_LANG")
	eq(ns.L["ANIMACIONES"], "ANIMATIONS", "texto")
	ns = locale("deDE", { lang = "es" })
	eq(ns.LANG, "es", "LANG")
	eq(ns.L["ANIMACIONES"], "ANIMACIONES", "texto")
end)

test("idioma: sin EnsoDB (primera vez) rige el del cliente", function()
	eq(locale("esES", nil).LANG, "es", "esES")
	eq(locale("deDE", nil).LANG, "en", "deDE")
end)

test("idioma: un EnsoDB.lang no válido rige como automático", function()
	eq(locale("esES", { lang = "xx" }).LANG, "es", "esES")
	eq(locale("deDE", { lang = "xx" }).LANG, "en", "deDE")
end)

test("idioma: el TOC pide las SavedVariables antes que los archivos", function()
	local toc = assert(io.open(stub.root .. "Enso.toc")):read("*a")
	assert(toc:find("\n## LoadSavedVariablesFirst: 1\r?\n"), "falta la directiva en Enso.toc")
end)
