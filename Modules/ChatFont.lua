-- Enso · La letra del chat: fuente, tamaño, negrita, cursiva, contorno, sombra
-- y espacio entre líneas (configuración, CHAT).
--
-- db.chat (solo lo que cambia):
--   font = false            la de Blizzard (con cirílico y asiático)
--   face = "OSWALD"         una de HUI.FONTS; sin ella, la de la interfaz
--   textSize = 15           sin él, el que tenga cada ventana en el juego
--   bold, italic = true     la cursiva es otro archivo (tools/gen_cursiva.py)
--   outline = "THIN" · "THICK"
--   shadow = "NONE" · "STRONG"   sin él, la suave de siempre
--   spacing = 3             píxeles de más entre líneas

local _, ns = ...
local HUI = ns.HUI
local L = ns.L

local Chat = HUI.modules.Chat
if not Chat then return end

local CURSIVA = HUI.media.path .. [[Fonts\Cursiva\]]
local OUTLINE = { THIN = "OUTLINE", THICK = "THICKOUTLINE" }
local SHADOW = { SOFT = { 0.8, 1 }, STRONG = { 1, 2 }, NONE = { 0, 0 } } -- opacidad, distancia
Chat.TEXT_MIN, Chat.TEXT_MAX, Chat.SPACING_MAX = 8, 28, 8

local function DB() return HUI.db.chat end

-- Archivo de una letra. Sin negrita propia (bold = regular) vale la misma
local function File(font, bold, italic)
	if not italic then return bold and font.bold or font.regular end
	return CURSIVA .. font.key:lower() .. ((bold and font.bold ~= font.regular) and "_b" or "_r") .. ".ttf"
end

-- La letra elegida: archivo, contorno, opacidad y distancia de la sombra.
-- Con la de Blizzard, el archivo es nil (cada ventana tiene la suya)
function Chat:TextStyle()
	local c = DB()
	local file
	if c.font ~= false then
		file = File(c.face and HUI:FontByKey(c.face) or HUI.activeFont or HUI.FONTS[1], c.bold, c.italic)
	end
	local s = SHADOW[c.shadow or "SOFT"] or SHADOW.SOFT
	return file, OUTLINE[c.outline] or "", s[1], s[2]
end

-- El tamaño que el juego tiene guardado para esa ventana
local function GameSize(cf)
	local ok, _, size = pcall(GetChatWindowInfo, cf:GetID())
	return ok and type(size) == "number" and size > 0 and size or nil
end

local function Paint(fs, file, size, flags, alpha, dist)
	-- un archivo nuevo no existe hasta reiniciar el juego: sin texto no se queda
	if not fs:SetFont(file, size, flags) and not fs:GetFont() then fs:SetFont(HUI.media.font, size, flags) end
	fs:SetShadowColor(0, 0, 0, alpha)
	fs:SetShadowOffset(dist, -dist)
end

function Chat:ApplyFont(cf)
	local orig = cf.huiOrigFont
	if not orig then return end
	local c = DB()
	local file, flags, alpha, dist = self:TextStyle()
	local _, now = cf:GetFont()
	local size = c.textSize or (cf.huiSized and GameSize(cf)) or now or orig[2] or 13
	cf.huiSized = c.textSize ~= nil
	if file then
		Paint(cf, file, size, flags, alpha, dist)
	elseif orig[1] then
		Paint(cf, orig[1], size, c.outline and flags or orig[3] or "", alpha, dist)
		if not c.shadow then -- la sombra que traía
			local sh = cf.huiOrigShadow or {}
			cf:SetShadowColor(sh[1] or 0, sh[2] or 0, sh[3] or 0, sh[4] or 1)
		end
	end
	if cf.SetSpacing and (c.spacing or cf.huiSpaced) then
		cf.huiSpaced = true
		pcall(cf.SetSpacing, cf, c.spacing or 0)
	end
	self:ApplyEditFont(cf.editBox or _G[(cf:GetName() or "") .. "EditBox"])
end

-- Donde se escribe: la misma letra; el tamaño, hasta donde cabe en la caja
function Chat:ApplyEditFont(eb)
	if not eb then return end
	local c = DB()
	local file, flags, alpha, dist = self:TextStyle()
	local size = c.textSize and math.max(10, math.min(18, c.textSize)) or HUI:FS(12)
	Paint(eb, file or HUI.media.font, size, flags, alpha, dist)
end

function Chat:ApplyFonts()
	for cf in pairs(self.frames or {}) do self:ApplyFont(cf) end
end

function Chat:ResetFont()
	local c = DB()
	c.font, c.face, c.textSize, c.bold, c.italic, c.outline, c.shadow, c.spacing = true, nil, nil, nil, nil, nil, nil, nil
	self:ApplyFonts()
end

-- El juego vuelve a poner su tamaño al cargar las ventanas y desde su menú
if FCF_SetChatWindowFontSize then
	hooksecurefunc("FCF_SetChatWindowFontSize", function()
		if Chat.frames and DB().textSize then Chat:ApplyFonts() end
	end)
end
-- Al cambiar la letra de la interfaz, el chat la sigue (o conserva la suya)
if HUI.SetFontLive then
	hooksecurefunc(HUI, "SetFontLive", function() Chat:ApplyFonts() end)
end

---------------------------------------------------------------------------
-- Sección LETRA de la página CHAT
---------------------------------------------------------------------------
local SAMPLE = {
	{ 1, 0.75, 0.75, L["[1. General] [Thralldor]: ¿Alguien para la mazmorra?"] },
	{ 0.67, 0.67, 1, L["[Grupo] [Lumina]: Lista, 25 de maná y 62 de prisa"] },
	{ 1, 0.5, 1, L["[Kaelis] te susurra: gracias por la ayuda ÁÉÍ ñ ¡!"] },
	{ 0.25, 1, 0.25, L["[Hermandad] [Mirelle]: hoy hay banda a las 21:30"] },
}

-- Devuelve la y siguiente. ctl = lista de controles a refrescar
function Chat:BuildFontSection(p, y, ctl)
	local CF = HUI.modules.Config
	local U = CF.ui
	local X = 150
	U.Section(p, L["LETRA"], y)
	y = y - 22

	-- La muestra va debajo del rótulo y cabe entera con la letra más grande y el
	-- espacio máximo: los controles de abajo no se mueven al cambiarla
	local BOX, TOP, PAD = 640, 24, 8
	local H = TOP + PAD + #SAMPLE * (Chat.TEXT_MAX + 2 + Chat.SPACING_MAX)
	local box = U.PreviewBox(p, BOX, H, L["ASÍ SE VE"])
	box:SetPoint("TOPLEFT", 0, y)
	box.grid:Hide() -- aquí no hay nada que colocar
	local lines = {}
	for i, s in ipairs(SAMPLE) do
		local fs = box:CreateFontString(nil, "OVERLAY")
		fs:SetFont(HUI.media.font, 13, "")
		fs:SetTextColor(s[1], s[2], s[3])
		fs:SetJustifyH("LEFT")
		fs:SetWordWrap(false)
		fs:SetWidth(BOX - 24)
		lines[i] = fs
	end
	local function Sample()
		local c = DB()
		local file, flags, alpha, dist = Chat:TextStyle()
		local cf = ChatFrame1
		local _, now = cf:GetFont()
		local size = c.textSize or now or 13
		local step = size + 2 + (c.spacing or 0)
		local top = TOP + math.floor((H - TOP - PAD - #lines * step) / 2)
		for i, fs in ipairs(lines) do
			Paint(fs, file or (cf.huiOrigFont and cf.huiOrigFont[1]) or HUI.media.font, size, flags, alpha, dist)
			fs:SetText(SAMPLE[i][4])
			fs:ClearAllPoints()
			fs:SetPoint("TOPLEFT", box, "TOPLEFT", 12, -top - (i - 1) * step)
		end
	end
	ctl[#ctl + 1] = { Refresh = Sample }
	y = y - H - 12

	local rows = {}
	local function Changed()
		Chat:ApplyFonts()
		for _, r in ipairs(rows) do r:Refresh() end
		Sample()
	end
	local function Add(label, c, x)
		U.Label(p, label):SetPoint("TOPLEFT", x or 0, y - 4)
		c:SetPoint("TOPLEFT", p, "TOPLEFT", (x or 0) + X, y)
		rows[#rows + 1], ctl[#ctl + 1] = c, c
	end
	-- v == def: sin guardar
	local function Opt(key, def)
		return function() local v = DB()[key] if v == nil then return def end return v end,
			function(v) if v == def then v = nil end DB()[key] = v Changed() end
	end

	local faces = { { "UI", L["LA DE LA UI"] } }
	for _, it in ipairs(CF.FontItems()) do faces[#faces + 1] = it end
	faces[#faces + 1] = { "BLIZZARD", "BLIZZARD" }
	Add(L["FUENTE"], U.Cycler(p, 200, faces, function()
		local c = DB()
		return c.font == false and "BLIZZARD" or c.face or "UI"
	end, function(v)
		local c = DB()
		c.font = v ~= "BLIZZARD"
		c.face = v ~= "BLIZZARD" and v ~= "UI" and v or nil
		Changed()
	end))
	y = y - 28
	Add(L["TAMAÑO"], U.Slider(p, 300, Chat.TEXT_MIN, Chat.TEXT_MAX, 1, function()
		local _, now = ChatFrame1:GetFont()
		return DB().textSize or math.floor((now or 13) + 0.5)
	end, function(v) DB().textSize = math.floor(v + 0.5) Changed() end, "%d"))
	y = y - 28
	Add(L["ESPACIO ENTRE LÍNEAS"], U.Slider(p, 300, 0, Chat.SPACING_MAX, 1, function() return DB().spacing or 0 end, function(v)
		v = math.floor(v + 0.5)
		DB().spacing = v > 0 and v or nil
		Changed()
	end, "%d"))
	y = y - 28
	local YN = { { true, L["SÍ"] }, { false, "NO" } }
	Add(L["NEGRITA"], U.Choice(p, YN, 70, Opt("bold", false)))
	Add(L["CURSIVA"], U.Choice(p, YN, 70, Opt("italic", false)), 240)
	y = y - 28
	Add(L["CONTORNO"], U.Choice(p, { { "NONE", L["SIN"] }, { "THIN", L["FINO"] }, { "THICK", L["GRUESO"] } }, 90, Opt("outline", "NONE")))
	y = y - 28
	Add(L["SOMBRA"], U.Choice(p, { { "NONE", L["SIN"] }, { "SOFT", L["SUAVE"] }, { "STRONG", L["FUERTE"] } }, 90, Opt("shadow", "SOFT")))
	y = y - 30
	local reset = U.Button(p, L["LETRA DE SERIE"], 140, 20, function()
		Chat:ResetFont()
		Changed()
	end)
	reset:SetPoint("TOPLEFT", X, y)
	y = y - 26
	local note = U.Label(p, L["Vale para todas las pestañas y para donde escribes. Negrita y cursiva, con nuestras letras. Si ves cuadros en nombres rusos o asiáticos, elige BLIZZARD."], 8)
	note:SetPoint("TOPLEFT", 0, y)
	note:SetWidth(640)
	note:SetJustifyH("LEFT")
	Sample()
	return y - 34
end
