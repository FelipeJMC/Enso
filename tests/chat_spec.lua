local T = ...
local stub, test, eq = T.stub, T.test, T.eq

---------------------------------------------------------------------------
-- La letra del chat (Modules/ChatFont.lua) y su sección, con los controles
-- de verdad de Config.lua
---------------------------------------------------------------------------
local function loadIn(env, ns, path)
	local chunk = assert(loadfile(stub.root .. path))
	setfenv(chunk, env)
	chunk("Enso", ns)
end
-- marco con letra, como los del juego
local function fontFrame(file, size)
	local f = stub.frame("Frame")
	f.font = { file, size, "" }
	f.SetFont = function(s, a, b, c) s.font = { a, b, c } return true end
	f.GetFont = function(s) return unpack(s.font) end
	f.SetShadowColor = function(s, _, _, _, a) s.shadow = a end
	f.SetShadowOffset = function(s, x, y) s.off = x .. " " .. y end
	f.GetShadowColor = function() return 0, 0, 0, 1 end
	f.SetSpacing = function(s, v) s.spacing = v end
	f.GetID = function() return 1 end
	f.GetName = function() return "ChatFrame1" end
	return f
end
local function new()
	local env = setmetatable({}, { __index = _G })
	env._G, env.unpack = env, unpack
	local ns, HUI = stub.new({})
	env.CreateFrame, env.hooksecurefunc = stub.CreateFrame, function(t, k, fn)
		if type(t) == "string" then t, k, fn = env, t, k end
		local old = t[k]
		t[k] = function(...) old(...) fn(...) end
	end
	env.StaticPopupDialogs, env.GameTooltip, env.UIParent = {}, stub.frame("Frame"), stub.frame("Frame")
	env.C_Timer = { After = function(_, fn) fn() end }
	env.GetChatWindowInfo = function() return "General", 14 end
	env.FCF_SetChatWindowFontSize = function(_, cf, n) local a, _, c = cf:GetFont() cf:SetFont(a, n, c) end
	HUI.db = { chat = { font = true }, style = {} }
	HUI.colors = setmetatable({}, { __index = function() return { 1, 1, 1, 1 } end })
	HUI.media = { path = "M/", font = "M/barlow.ttf", fontBold = "M/barlowb.ttf", white = "w" }
	HUI.modules, HUI.BAR_TEXTURES, HUI.FRAME_COLOR_KEYS = {}, { "FLAT" }, {}
	HUI.FONTS = { { key = "BARLOW", name = "Barlow", regular = "M/barlow.ttf", bold = "M/barlowb.ttf" },
		{ key = "NUNITO", name = "Nunito", regular = "M/nunito.ttf", bold = "M/nunitob.ttf" },
		{ key = "ARCHIVO", name = "Archivo", regular = "M/archivo.ttf", bold = "M/archivo.ttf" } }
	HUI.activeFont = HUI.FONTS[1]
	function HUI:FontByKey(k) for _, f in ipairs(self.FONTS) do if f.key == k then return f end end return self.FONTS[1] end
	function HUI:NewModule(n) local m = {} self.modules[n] = m return m end
	function HUI:SetFontLive(k) self.activeFont = self:FontByKey(k) end
	function HUI:CreateText(p) return p:CreateFontString() end
	function HUI:CreateLED(p) return p:CreateTexture() end
	HUI.CreateLine = HUI.CreateLED
	function HUI:CreateBackground(f) return f:CreateTexture() end
	function HUI:CreateBorder(f) f.huiBorder = { f:CreateTexture() } end
	function HUI:ShowLabel(s) return s end
	function HUI:FS(n) return n end
	function HUI:TacFont(fs) return fs end
	setmetatable(HUI, { __index = function(_, k) if type(k) == "string" and k:match("^%u%l") then return function() end end end })
	local CH = HUI:NewModule("Chat")
	local cf = fontFrame("Fonts/FRIZQT.ttf", 14)
	cf.editBox = fontFrame("Fonts/FRIZQT.ttf", 14)
	cf.huiOrigFont, cf.huiOrigShadow = { "Fonts/FRIZQT.ttf", 14, "" }, { 0, 0, 0, 1 }
	CH.frames, env.ChatFrame1 = { [cf] = true }, cf
	loadIn(env, ns, "Modules/ChatFont.lua")
	CH:ApplyFonts()
	return { HUI = HUI, CH = CH, cf = cf, env = env, ns = ns, db = HUI.db.chat }
end
local function font(f) return ("%s %s %s"):format(f.font[1], f.font[2], f.font[3]) end

test("chat: de serie, la letra de la interfaz con el tamaño y la sombra de siempre", function()
	local G = new()
	eq(font(G.cf), "M/barlow.ttf 14 ", "letra") eq(G.cf.shadow, 0.8, "sombra") eq(G.cf.off, "1 -1", "a un píxel")
	eq(G.cf.spacing, nil, "sin tocar el espacio") eq(font(G.cf.editBox), "M/barlow.ttf 12 ", "donde se escribe")
end)
test("chat: fuente, negrita, cursiva, contorno, sombra y espacio", function()
	local G = new()
	local c = G.db
	c.face, c.bold = "NUNITO", true
	G.CH:ApplyFonts()
	eq(font(G.cf), "M/nunitob.ttf 14 ", "negrita")
	c.italic = true G.CH:ApplyFonts()
	eq(font(G.cf), "M/Fonts\\Cursiva\\nunito_b.ttf 14 ", "negrita y cursiva")
	c.bold, c.outline, c.shadow, c.spacing, c.textSize = nil, "THICK", "STRONG", 3, 22
	G.CH:ApplyFonts()
	eq(font(G.cf), "M/Fonts\\Cursiva\\nunito_r.ttf 22 THICKOUTLINE", "cursiva, grande y con contorno")
	eq(G.cf.off, "2 -2", "sombra fuerte") eq(G.cf.spacing, 3, "espacio")
	eq(G.cf.editBox.font[2], 18, "la caja de escribir tiene tope")
	c.face, c.bold = "ARCHIVO", true G.CH:ApplyFonts()
	eq(G.cf.font[1], "M/Fonts\\Cursiva\\archivo_r.ttf", "sin negrita propia, la misma")
end)
test("chat: cada cursiva que se puede pedir existe", function()
	local src = assert(io.open(stub.root .. "Style.lua")):read("*a")
	local n = 0
	for key, rest in src:gmatch('{ key = "(%u+)", fit = [%d%.]+, name = [^\n]*(.-)},\n') do
		local r, b = rest:match('regular = FONT_PATH %.%. "([^"]+)"'), rest:match('bold = FONT_PATH %.%. "([^"]+)"')
		if r then
			n = n + 1
			for _, s in ipairs(r == b and { "_r" } or { "_r", "_b" }) do
				local f = io.open(stub.root .. "Media/Fonts/Cursiva/" .. key:lower() .. s .. ".ttf")
				eq(f ~= nil, true, key .. s)
				f:close()
			end
		end
	end
	eq(n, 11, "todas las letras")
end)
test("chat: el tamaño elegido aguanta cuando el juego vuelve a poner el suyo", function()
	local G = new()
	G.db.textSize = 18 G.CH:ApplyFonts()
	G.env.FCF_SetChatWindowFontSize(nil, G.cf, 12)
	eq(G.cf.font[2], 18, "manda el nuestro")
	G.CH:ResetFont()
	eq(font(G.cf), "M/barlow.ttf 14 ", "de serie: el que guarda el juego")
	G.env.FCF_SetChatWindowFontSize(nil, G.cf, 12)
	eq(G.cf.font[2], 12, "y el menú del juego vuelve a mandar")
end)
test("chat: BLIZZARD devuelve su letra, y cambiar la de la interfaz se nota", function()
	local G = new()
	G.HUI:SetFontLive("NUNITO")
	eq(G.cf.font[1], "M/nunito.ttf", "sigue a la interfaz")
	G.db.face = "ARCHIVO" G.HUI:SetFontLive("BARLOW")
	eq(G.cf.font[1], "M/archivo.ttf", "con la suya, no")
	G.db.font, G.db.bold, G.db.italic = false, true, true
	G.CH:ApplyFonts()
	eq(font(G.cf), "Fonts/FRIZQT.ttf 14 ", "la del juego, sin inventar cursiva") eq(G.cf.shadow, 1, "con su sombra")
end)
test("chat: la sección cambia el chat y la muestra al momento, y LETRA DE SERIE lo deshace", function()
	local G = new()
	loadIn(G.env, G.ns, "Modules/Config.lua")
	local page = stub.CreateFrame("Frame", nil, stub.frame("Frame"))
	page.cardHost, page.sections, page.words = page, {}, {}
	local ctl = {}
	local y = G.CH:BuildFontSection(page, 0, ctl)
	eq(y < -300, true, "deja sitio a lo siguiente")
	local cycler = ctl[2]
	cycler.scripts.OnMouseWheel(cycler, -1)
	cycler.scripts.OnMouseWheel(cycler, -1)
	eq(G.db.face, "NUNITO", "de LA DE LA UI a la segunda") eq(G.cf.font[1], "M/nunito.ttf", "y el chat cambia")
	cycler.scripts.OnMouseWheel(cycler, 1) cycler.scripts.OnMouseWheel(cycler, 1) cycler.scripts.OnMouseWheel(cycler, 1)
	eq(G.db.font, false, "hacia atrás, BLIZZARD") eq(G.db.face, nil, "sin restos")
	local function Find(o, text)
		for _, k in ipairs(o.children) do
			if k.scripts.OnClick and k.text and type(k.text) == "table" and k.text.text == text then return k end
			local r = Find(k, text)
			if r then return r end
		end
	end
	local b = Find(page, "GRUESO")
	b.scripts.OnClick(b)
	eq(G.db.outline, "THICK", "contorno")
	b = Find(page, "LETRA DE SERIE")
	b.scripts.OnClick(b)
	local left = {}
	for k in pairs(G.db) do left[#left + 1] = k end
	eq(table.concat(left), "font", "solo queda lo de serie") eq(G.db.font, true, "la de la interfaz")
end)
test("chat: la muestra no pisa su rótulo y cabe entera, de la letra más pequeña a la más grande", function()
	local G = new()
	loadIn(G.env, G.ns, "Modules/Config.lua")
	local U = G.HUI.modules.Config.ui
	local make, box = U.PreviewBox
	U.PreviewBox = function(...) box = make(...) return box end
	local page = stub.CreateFrame("Frame", nil, stub.frame("Frame"))
	page.cardHost, page.sections, page.words = page, {}, {}
	local ctl = {}
	G.CH:BuildFontSection(page, 0, ctl)
	eq(box.tag.text, "ASÍ SE VE", "aquí no se pulsa ni se arrastra nada")
	for _, size in ipairs({ G.CH.TEXT_MIN, 14, G.CH.TEXT_MAX }) do
		for _, gap in ipairs({ 0, G.CH.SPACING_MAX }) do
			G.db.textSize, G.db.spacing = size, gap
			ctl[1].Refresh()
			local n, last = 0, nil
			for _, k in ipairs(box.children) do
				if k ~= box.tag and type(k.text) == "string" then
					local y = -select(5, k:GetPoint(1))
					n = n + 1
					eq(y >= 20, true, "debajo del rótulo (" .. size .. ")")
					eq(y + size <= box:GetHeight() - 4, true, "dentro del recuadro (" .. size .. ")")
					eq(not last or y - last >= size, true, "sin pisarse (" .. size .. ")")
					last = y
				end
			end
			eq(n, 4, "las cuatro líneas")
		end
	end
end)
