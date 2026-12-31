-- Enso · SK-1 Skins de ventanas de Blizzard
--
-- Aplica el aspecto de Enso (fondo plano, borde de 1px, cabecera con LED
-- y código, pestañas y botones planos) a:
--   GM-1 menú del juego (GameMenuFrame)
--   MP-1 mapa del mundo (WorldMapFrame)
--   SP-1 hechizos y talentos (PlayerSpellsFrame; en Forever también, más los
--        marcos antiguos SpellBookFrame / PlayerTalentFrame si existieran)
--   GV-1 Gran Cámara (arte propio) y las ventanas de WINDOWS (social, grupos,
--        correo, vendedor, colecciones, diario, profesiones, subasta, engarce,
--        comercio, hermandad, pedidos, probador, interacción de objetos)
--
-- Solo se toca el "marco" (arte, bordes, retrato, pestañas, botón de cerrar):
-- el contenido (mapa, árbol de talentos, hechizos) lo sigue pintando Blizzard.
-- Nada de esto mueve ni redimensiona marcos: sin riesgo de taint en combate.
-- Los textos de Blizzard son claros, así que estas ventanas son siempre
-- oscuras (en temas claros se usa la "pantalla" oscura del tema).

local _, ns = ...
local HUI = ns.HUI
local C, M = HUI.colors, HUI.media

local SK = HUI:NewModule("Skins")

local done = setmetatable({}, { __mode = "k" })

-- Paleta del tema (se actualiza en vivo al cambiarlo)
local P = {}
local function Palette()
	P.bg, P.hi, P.text, P.dim, P.border = C.bg, C.bgHi, C.text, C.dim, C.border
end

---------------------------------------------------------------------------
-- Piezas
---------------------------------------------------------------------------
local function Fade(obj)
	if obj and obj.SetAlpha then pcall(HUI.KillTexture, HUI, obj) end
end

local function Strip(frame, keep)
	if not frame or not frame.GetRegions then return end
	for _, r in ipairs({ frame:GetRegions() }) do
		if r:IsObjectType("Texture") and not (keep and keep[r]) then Fade(r) end
	end
end

local function Font(fs, size, bold, color)
	if not fs or not fs.SetFont then return end
	local _, cur = fs:GetFont()
	fs:SetFont(bold and M.fontBold or M.font, HUI:FS(size or cur or 11), "")
	fs:SetShadowColor(0, 0, 0, 0.8)
	fs:SetShadowOffset(1, -1)
	if color then fs:SetTextColor(unpack(color)) end
end

-- Fondo de la ventana (en la propia ventana, capa BACKGROUND) + borde y
-- cabecera en una capa por encima del contenido (sin ratón).
local function Plate(f, code, title, noBg)
	if not noBg then
		local bg = HUI:CreateBackground(f)
		bg:SetVertexColor(P.bg[1], P.bg[2], P.bg[3], 0.97)
	end

	local edge = CreateFrame("Frame", nil, f)
	edge:SetAllPoints()
	edge:SetFrameLevel(f:GetFrameLevel() + 40)
	edge.huiIsPanel = true
	HUI:CreateBorder(edge, P.border)
	if code then
		local led = HUI:CreateLED(edge)
		led:SetPoint("TOPLEFT", 9, -8)
		local c = HUI:CreateText(edge, 10, P.text, true)
		c:SetPoint("LEFT", led, "RIGHT", 6, 0)
		c:SetText(code)
		local t = HUI:CreateText(edge, 10, P.dim)
		t:SetText(title or "")
		HUI:HudSep(edge, c, t)
		edge.led, edge.code, edge.title = led, c, t
	end
	return edge
end

-- Quita el arte típico de PortraitFrameTemplate / ButtonFrameTemplate
local function Chrome(f)
	local name = f:GetName()
	Strip(f)
	for _, k in ipairs({ "NineSlice", "PortraitContainer", "TopTileStreaks", "Bg", "TitleBg", "Border", "portrait" }) do
		Fade(f[k])
	end
	if name then
		for _, s in ipairs({ "Portrait", "Bg", "TitleBg", "TopTileStreaks" }) do Fade(_G[name .. s]) end
	end
	if f.TitleContainer then Strip(f.TitleContainer) end
	if f.Inset then
		Strip(f.Inset)
		Fade(f.Inset.NineSlice)
		Fade(f.Inset.Bg)
	end
	local title = (f.TitleContainer and f.TitleContainer.TitleText) or f.TitleText or (name and _G[name .. "TitleText"])
	Font(title, 11, true, P.text)
end

-- Botón pequeño con icono propio (cerrar, maximizar, minimizar)
local function IconButton(b, icon, text)
	if not b or done[b] then return end
	done[b] = true
	for _, g in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetDisabledTexture" }) do
		local t = b[g] and b[g](b)
		if t then Fade(t) end
	end
	Strip(b)
	local box = CreateFrame("Frame", nil, b)
	box:SetSize(18, 18)
	box:SetPoint("CENTER")
	HUI:CreateBackground(box, P.hi)
	HUI:CreateBorder(box, P.border)
	local glyph
	if icon then
		glyph = HUI:CreateIcon(box, icon, 11, P.text, "OVERLAY")
		glyph:SetPoint("CENTER")
	else
		glyph = HUI:CreateText(box, 11, P.text, true)
		glyph:SetPoint("CENTER", 0, 1)
		glyph:SetText(text or "×")
	end
	b:HookScript("OnEnter", function() glyph:SetVertexColor(unpack(C.accent)) end)
	b:HookScript("OnLeave", function() glyph:SetVertexColor(unpack(P.text)) end)
end

local function MaxMin(mm)
	if not mm then return end
	Strip(mm)
	IconButton(mm.MaximizeButton, "chevron_up")
	IconButton(mm.MinimizeButton, "chevron_down")
end

-- Fondo + borde de 1px dibujados EN el propio marco (capas BACKGROUND/BORDER),
-- por debajo de su texto. Un marco hijo aparte quedaba a veces por encima del
-- texto (mismo nivel de marco) y lo tapaba.
local function Box(f, l, t, r, b, color)
	local bg = f:CreateTexture(nil, "BACKGROUND", nil, -7)
	bg:SetTexture(M.white)
	bg:SetVertexColor(unpack(color or P.hi))
	bg:SetPoint("TOPLEFT", l or 0, -(t or 0))
	bg:SetPoint("BOTTOMRIGHT", -(r or 0), b or 0)
	local lines = {}
	for i, sp in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" },
		{ "TOPLEFT", "BOTTOMLEFT", true }, { "TOPRIGHT", "BOTTOMRIGHT", true } }) do
		local ln = HUI:CreateLine(f, P.border, sp[3])
		ln:SetPoint(sp[1], bg, sp[1])
		ln:SetPoint(sp[2], bg, sp[2])
		lines[i] = ln
	end
	return bg, lines
end

-- Pestañas (TabSystem de Blizzard y PanelTemplates)
local function TabSelected(tab)
	if tab.isSelected ~= nil then return tab.isSelected end
	if tab.selected ~= nil then return tab.selected end
	return tab.IsEnabled and not tab:IsEnabled() -- PanelTemplates desactiva la seleccionada
end

local function PaintTab(tab)
	local s = tab.huiSkin
	if not s then return end
	local on = TabSelected(tab)
	s.line:SetShown(on and true or false)
	s.bg:SetVertexColor(unpack(on and P.hi or P.bg))
	local fs = tab.Text or (tab.GetFontString and tab:GetFontString())
	if fs then
		Font(fs, 10, true)
		fs:SetTextColor(unpack(on and P.text or P.dim))
	end
end

local function SkinTab(tab)
	if not tab or done[tab] then return end
	done[tab] = true
	Strip(tab)
	for _, g in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetDisabledTexture" }) do
		local t = tab[g] and tab[g](tab)
		if t then Fade(t) end
	end
	local bg = Box(tab, 3, 4, 3, 4)
	local line = tab:CreateTexture(nil, "BACKGROUND", nil, -6)
	line:SetTexture(M.white)
	line:SetVertexColor(unpack(C.accent))
	line:SetPoint("BOTTOMLEFT", bg, "BOTTOMLEFT", 2, 1)
	line:SetPoint("BOTTOMRIGHT", bg, "BOTTOMRIGHT", -2, 1)
	line:SetHeight(2)
	local hl = tab:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints(bg)
	hl:SetColorTexture(1, 1, 1, 0.06)
	tab.huiSkin = { bg = bg, line = line }
	Font(tab.Text or (tab.GetFontString and tab:GetFontString()), 10, true)
	if tab.SetTabSelected then hooksecurefunc(tab, "SetTabSelected", PaintTab) end
	tab:HookScript("OnShow", PaintTab)
	PaintTab(tab)
end

local function SkinTabSystem(ts)
	if not ts then return end
	for _, tab in ipairs(ts.tabs or {}) do SkinTab(tab) end
	if not done[ts] then
		done[ts] = true
		if ts.AddTab then hooksecurefunc(ts, "AddTab", function(self) SkinTabSystem(self) end) end
		if ts.SetTab then
			hooksecurefunc(ts, "SetTab", function(self)
				for _, tab in ipairs(self.tabs or {}) do PaintTab(tab) end
			end)
		end
	end
end

-- Cuadro de búsqueda
local function SkinEditBox(eb)
	if not eb or done[eb] then return end
	done[eb] = true
	local keep = {}
	if eb.searchIcon then keep[eb.searchIcon] = true end
	if eb.SearchIcon then keep[eb.SearchIcon] = true end
	Strip(eb, keep)
	for _, k in ipairs({ "Left", "Middle", "Right", "Mid" }) do Fade(eb[k]) end
	Box(eb, -4, 0, 0, 0)
	Font(eb, 11)
	if eb.Instructions then Font(eb.Instructions, 10, false, P.dim) end
end

-- Fuentes de los botones de texto: como objetos de fuente, porque Blizzard
-- cambia el objeto al pasar el ratón / desactivar y pisaría un SetFont suelto
local fonts
local function ButtonFonts()
	if fonts then return fonts end
	local function F(name, color)
		local fo = CreateFont(name)
		fo:SetFont(M.fontBold, HUI:FS(11), "")
		fo:SetShadowColor(0, 0, 0, 0.8)
		fo:SetShadowOffset(1, -1)
		fo:SetTextColor(unpack(color))
		return fo
	end
	fonts = { normal = F("Enso_SkinButtonFont", P.text), hi = F("Enso_SkinButtonFontHi", { 1, 1, 1, 1 }),
		off = F("Enso_SkinButtonFontOff", P.dim) }
	return fonts
end

-- Botón de texto (menú del juego)
local function SkinTextButton(b)
	if not b then return end
	if not done[b] then
		done[b] = true
		Strip(b)
		for _, k in ipairs({ "Left", "Middle", "Right", "Center" }) do Fade(b[k]) end
		for _, g in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetDisabledTexture" }) do
			local t = b[g] and b[g](b)
			if t then Fade(t) end
		end
		local bg = Box(b, 1, 1, 1, 1)
		local bar = b:CreateTexture(nil, "HIGHLIGHT")
		bar:SetTexture(M.white)
		bar:SetVertexColor(unpack(C.accent))
		bar:SetPoint("TOPLEFT", bg, "TOPLEFT", 3, -4)
		bar:SetPoint("BOTTOMLEFT", bg, "BOTTOMLEFT", 3, 4)
		bar:SetWidth(2)
		local hl = b:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints(bg)
		hl:SetColorTexture(1, 1, 1, 0.07)
	end
	if b.SetNormalFontObject then
		local fo = ButtonFonts()
		b:SetNormalFontObject(fo.normal)
		b:SetHighlightFontObject(fo.hi)
		b:SetDisabledFontObject(fo.off)
	end
end

---------------------------------------------------------------------------
-- GM-1 · menú del juego
---------------------------------------------------------------------------
-- El fondo va en un marco propio que baja más que el menú: así el botón ENSO
-- (nuestro, fuera de la lista de Blizzard) queda dentro como una sección más
local menuHost
local function GameMenuButtons()
	local gm = GameMenuFrame
	local btn = HUI.menuButton
	if btn and menuHost and not menuHost.placed then
		menuHost.placed = true
		btn:ClearAllPoints()
		btn:SetPoint("TOP", gm, "BOTTOM", 0, 14)
		menuHost:SetPoint("BOTTOMRIGHT", gm, "BOTTOMRIGHT", 0, -56)
	end
	if gm.buttonPool and gm.buttonPool.EnumerateActive then
		for b in gm.buttonPool:EnumerateActive() do SkinTextButton(b) end
	end
	for _, c in ipairs({ gm:GetChildren() }) do
		if c:IsObjectType("Button") and c ~= gm.CloseButton then SkinTextButton(c) end
	end
end

function SK:GameMenu()
	local gm = GameMenuFrame
	if not gm or done[gm] then return end
	done[gm] = true
	Chrome(gm)
	if gm.Header then Fade(gm.Header) end
	if GameMenuFrameHeader then Fade(GameMenuFrameHeader) end
	menuHost = CreateFrame("Frame", nil, gm)
	menuHost:SetFrameLevel(gm:GetFrameLevel())
	menuHost:SetPoint("TOPLEFT", gm, "TOPLEFT")
	menuHost:SetPoint("BOTTOMRIGHT", gm, "BOTTOMRIGHT")
	Plate(menuHost, "GM-1", "MENU")
	pcall(GameMenuButtons)
	gm:HookScript("OnShow", function() pcall(GameMenuButtons) end)
	if gm.InitButtons then hooksecurefunc(gm, "InitButtons", function() pcall(GameMenuButtons) end) end
end

---------------------------------------------------------------------------
-- MP-1 · mapa del mundo
---------------------------------------------------------------------------
function SK:WorldMap()
	local f = WorldMapFrame
	if not f or done[f] then return end
	done[f] = true
	local bf = f.BorderFrame or f
	Chrome(bf)
	Fade(_G.WorldMapFramePortrait)
	Fade(_G.WorldMapFrameBg)
	if bf ~= f then
		HUI:CreateBackground(f):SetVertexColor(P.bg[1], P.bg[2], P.bg[3], 0.97) -- detrás del mapa
		Plate(bf, "MP-1", "MAP", true) -- borde y cabecera por encima del mapa (sin fondo: lo taparía)
	else
		Plate(f, "MP-1", "MAP")
	end
	IconButton(bf.CloseButton or _G.WorldMapFrameCloseButton)
	MaxMin(bf.MaximizeMinimizeFrame or f.MaximizeMinimizeFrame)

	-- Barra de navegación (migas): solo el arte del contenedor
	local nav = f.NavBar
	if nav then
		Strip(nav)
		if nav.overlay then Strip(nav.overlay) end
		for _, k in ipairs({ "InsetBorderBottomLeft", "InsetBorderBottomRight", "InsetBorderBottom",
			"InsetBorderLeft", "InsetBorderRight" }) do Fade(nav[k]) end
		local box = CreateFrame("Frame", nil, nav)
		box:SetAllPoints()
		box:SetFrameLevel(math.max(0, nav:GetFrameLevel() - 1))
		HUI:CreateBackground(box, P.hi)
		HUI:CreateBorder(box, P.border)
	end

	-- Botones de la esquina del mapa (filtros, fijar, etc.): fondo plano
	for _, b in ipairs(f.overlayFrames or {}) do
		if b.Background then Fade(b.Background) end
		if b.Border and b.Border.SetAlpha then Fade(b.Border) end
	end

	-- Registro de misiones lateral: su marco, no el contenido
	local q = QuestMapFrame
	if q then
		for _, k in ipairs({ "VerticalSeparator", "Border", "BorderFrame" }) do Fade(q[k]) end
		if q.DetailsFrame then
			local d = q.DetailsFrame
			Fade(d.Bg)
			if d.BackFrame then Strip(d.BackFrame) end
			-- Detalles de la misión: Blizzard escribe en marrón (para pergamino) y
			-- sobre nuestro fondo oscuro no se lee. Tras cada dibujado se aclara
			-- el texto y se quitan los fondos de pergamino (como en SP-1).
			local function Run() if d:IsVisible() and SK.Lighten then SK.Lighten(d) end end
			local function Soon() C_Timer.After(0, Run) C_Timer.After(0.2, Run) end
			d:HookScript("OnShow", Soon)
			if QuestInfo_Display then
				hooksecurefunc("QuestInfo_Display", function() if d:IsVisible() then Soon() end end)
			end
			if QuestMapFrame_ShowQuestDetails then hooksecurefunc("QuestMapFrame_ShowQuestDetails", Soon) end
		end
		for _, k in ipairs({ "QuestsTab", "EventsTab", "MapLegendTab" }) do
			local t = q[k]
			if t and t.Background then
				Fade(t.Background)
				local box = CreateFrame("Frame", nil, t)
				box:SetPoint("TOPLEFT", 2, -2)
				box:SetPoint("BOTTOMRIGHT", -2, 2)
				box:SetFrameLevel(math.max(0, t:GetFrameLevel() - 1))
				HUI:CreateBackground(box, P.hi)
				HUI:CreateBorder(box, P.border)
			end
		end
	end
end

---------------------------------------------------------------------------
-- SP-1 · hechizos y talentos
---------------------------------------------------------------------------
-- Libro de hechizos: Blizzard pinta los nombres en marrón (para el pergamino).
-- Sin pergamino hay que aclararlos y quitar las "manchas" de cada hechizo y de
-- las cabeceras. Blizzard recolorea al pasar página / actualizar: se repasa
-- con los ganchos de página y un repaso ligero mientras está abierto.
local IsSecret = issecretvalue or function() return false end
local BOOK_ATLAS = { "backplate", "divider", "header", "parchment", "textbg", "text-bg", "smudge", "brush" }
local KEEP_ATLAS = { "icon", "border", "frame", "glow", "highlight", "arrow", "button", "lock" }

local function MatchAny(a, list)
	for _, w in ipairs(list) do if a:find(w, 1, true) then return true end end
end

local function LightenBook(frame, depth)
	if not frame or depth > 7 or frame:IsForbidden() then return end
	for _, r in ipairs({ frame:GetRegions() }) do
		if r:IsObjectType("FontString") then
			local cr, cg, cb = r:GetTextColor()
			if cr and not IsSecret(cr) and (cr + cg + cb) < 1.35 then
				local _, size = r:GetFont()
				r:SetTextColor(unpack((size or 12) >= 13 and P.text or P.dim))
			end
		elseif r:IsObjectType("Texture") and not done[r] then
			local a = r.GetAtlas and r:GetAtlas()
			if a and not IsSecret(a) then
				a = a:lower()
				if MatchAny(a, BOOK_ATLAS) and not MatchAny(a, KEEP_ATLAS) then
					done[r] = true
					Fade(r)
				end
			end
		end
	end
	for _, k in ipairs({ "Backplate", "BackgroundPlate", "Divider", "TextBackground" }) do
		local t = frame[k]
		if t and t.IsObjectType and t:IsObjectType("Texture") and not done[t] then
			done[t] = true
			Fade(t)
		end
	end
	for _, c in ipairs({ frame:GetChildren() }) do LightenBook(c, depth + 1) end
end

SK.Lighten = function(frame) pcall(LightenBook, frame, 0) end

local function HookBook(sb)
	local paged = sb.PagedSpellsFrame or sb
	local function Run() pcall(LightenBook, paged, 0) end
	for _, m in ipairs({ "DisplayViewsForCurrentPage", "SetCurrentPage", "UpdateAllSpellData" }) do
		if paged[m] then hooksecurefunc(paged, m, function() C_Timer.After(0, Run) end) end
		if sb[m] and sb ~= paged then hooksecurefunc(sb, m, function() C_Timer.After(0, Run) end) end
	end
	local ticker
	sb:HookScript("OnShow", function()
		Run()
		if ticker then ticker:Cancel() end
		ticker = C_Timer.NewTicker(0.4, Run)
	end)
	sb:HookScript("OnHide", function()
		if ticker then ticker:Cancel() ticker = nil end
	end)
	if sb:IsVisible() then Run() end
end

function SK:PlayerSpells()
	local f = PlayerSpellsFrame
	if not f or done[f] then return end
	done[f] = true
	Chrome(f)
	Plate(f, "SP-1", "SPELLS · TALENTS")
	IconButton(f.CloseButton or _G.PlayerSpellsFrameCloseButton)
	MaxMin(f.MaximizeMinimizeButton or f.MaxMinButtonFrame)
	SkinTabSystem(f.TabSystem)

	local sb = f.SpellBookFrame
	if sb then
		SkinTabSystem(sb.CategoryTabSystem)
		for _, k in ipairs({ "BookBGLeft", "BookBGRight", "BookBGHalved", "TopBar", "BookCornerFlipbook", "Bookmark" }) do
			Fade(sb[k])
		end
		SkinEditBox(sb.SearchBox)
		HookBook(sb)
		-- Separador de la ayuda de rotación: solo su arte
		if sb.AssistedCombatRotationSpellFrame then Strip(sb.AssistedCombatRotationSpellFrame) end
		-- Números de página
		local pc = sb.PagedSpellsFrame and sb.PagedSpellsFrame.PagingControls
		if pc and pc.PageText then Font(pc.PageText, 11, true, P.text) end
	end

	local tf = f.TalentsFrame
	if tf then
		SkinTabSystem(tf.TabSystem) -- Forever: talentos principal / secundario
		SkinEditBox(tf.SearchBox)
		-- Barra inferior: oscurecer el arte (deja ver el árbol y el fondo de clase)
		if tf.BottomBar then tf.BottomBar:SetAlpha(0.35) end
		if tf.Background then tf.Background:SetAlpha(0.75) end
	end

	local spec = f.SpecFrame
	if spec then
		Fade(spec.Background)
		Fade(spec.BlackBG)
	end
end

---------------------------------------------------------------------------
-- GB-1 · banco de hermandad (ventana de Blizzard, solo el aspecto)
---------------------------------------------------------------------------
-- Pestañas de PanelTemplates (abajo: Banco / Registro / Dinero / Info)
local panelHooked
local function HookPanelTabs()
	if panelHooked then return end
	panelHooked = true
	local function Repaint(tab) if tab and tab.huiSkin then PaintTab(tab) end end
	if PanelTemplates_SelectTab then hooksecurefunc("PanelTemplates_SelectTab", Repaint) end
	if PanelTemplates_DeselectTab then hooksecurefunc("PanelTemplates_DeselectTab", Repaint) end
end

-- Casilla del banco: plana, con borde de calidad
local function SkinGuildSlot(b)
	if not b or done[b] then return end
	done[b] = true
	local icon = b.icon or b.Icon or (b.GetName and b:GetName() and _G[b:GetName() .. "IconTexture"])
	if icon then
		for i = icon:GetNumMaskTextures(), 1, -1 do icon:RemoveMaskTexture(icon:GetMaskTexture(i)) end
		icon:ClearAllPoints()
		icon:SetPoint("TOPLEFT", 1, -1)
		icon:SetPoint("BOTTOMRIGHT", -1, 1)
		icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	end
	local nt = b.GetNormalTexture and b:GetNormalTexture()
	if nt then Fade(nt) end
	if b.IconBorder then Fade(b.IconBorder) end
	local hl = b.GetHighlightTexture and b:GetHighlightTexture()
	if hl then hl:SetColorTexture(1, 1, 1, 0.14) hl:SetAllPoints(b) end
	local bg = b:CreateTexture(nil, "BACKGROUND", nil, -8)
	bg:SetAllPoints()
	bg:SetTexture(M.white)
	bg:SetVertexColor(unpack(P.hi))
	HUI:CreateBorder(b, P.border)
	local count = b.Count or (b.GetName and b:GetName() and _G[b:GetName() .. "Count"])
	if count then
		count:SetFont(M.fontBold, HUI:FS(11), "OUTLINE")
		count:ClearAllPoints()
		count:SetPoint("BOTTOMRIGHT", -2, 2)
	end
end

local function GuildSlots(gb)
	local out = {}
	for _, col in ipairs(gb.Columns or {}) do
		for _, b in ipairs(col.Buttons or {}) do out[#out + 1] = b end
	end
	if #out == 0 then -- cliente antiguo: GuildBankColumnXButtonY
		for c = 1, 7 do
			for i = 1, 14 do
				local b = _G["GuildBankColumn" .. c .. "Button" .. i]
				if b then out[#out + 1] = b end
			end
		end
	end
	return out
end

local function GuildQuality()
	local gb = GuildBankFrame
	if not (gb and gb:IsShown() and GetCurrentGuildBankTab) then return end
	local tab = GetCurrentGuildBankTab()
	for i, b in ipairs(GuildSlots(gb)) do
		local slot = (b.GetID and b:GetID() and b:GetID() > 0) and b:GetID() or i
		local link = GetGuildBankItemLink and GetGuildBankItemLink(tab, slot)
		local q = link and select(3, C_Item.GetItemInfo(link))
		local c = q and q >= 2 and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
		for _, line in ipairs(b.huiBorder or {}) do
			if c then line:SetVertexColor(c.r, c.g, c.b, 1) else line:SetVertexColor(unpack(P.border)) end
		end
	end
end

function SK:GuildBank()
	local gb = GuildBankFrame
	if not gb or done[gb] then return end
	done[gb] = true
	Chrome(gb)
	for _, k in ipairs({ "Emblem", "BlackBG", "TitleBg", "MoneyFrameBG", "TabLimitBG", "TabLimitBGLeft",
		"TabLimitBGRight", "TabTitleBG", "TabTitleBGLeft", "TabTitleBGRight", "TopLeftInner", "TopRightInner",
		"BottomLeftInner", "BottomRightInner", "LeftInner", "RightInner", "TopInner", "BottomInner" }) do
		Fade(gb[k])
	end
	Plate(gb, "GB-1", "GUILD BANK")
	IconButton(gb.CloseButton or _G.GuildBankFrameCloseButton)
	if gb.TabTitle then Font(gb.TabTitle, 12, true, P.text) end

	for _, col in ipairs(gb.Columns or {}) do Fade(col.Background) end
	for c = 1, 7 do Fade(_G["GuildBankColumn" .. c .. "Background"]) end
	for _, b in ipairs(GuildSlots(gb)) do SkinGuildSlot(b) end

	-- Pestañas laterales (las del banco): icono cuadrado con borde
	for i = 1, (MAX_GUILDBANK_TABS or 8) do
		local tab = _G["GuildBankTab" .. i]
		if tab then
			Strip(tab)
			local b = tab.Button or _G["GuildBankTab" .. i .. "Button"]
			if b then SkinGuildSlot(b) end
		end
	end

	-- Pestañas inferiores y botones
	HookPanelTabs()
	for i = 1, 4 do SkinTab(_G["GuildBankFrameTab" .. i]) end
	for _, k in ipairs({ "DepositButton", "WithdrawButton", "BuyInfo" }) do
		local b = gb[k] or _G["GuildBankFrame" .. k]
		if b and b.IsObjectType and b:IsObjectType("Button") then SkinTextButton(b) end
	end
	SkinEditBox(_G.GuildItemSearchBox or gb.SearchBox)

	if gb.Update then hooksecurefunc(gb, "Update", GuildQuality) end
	if GuildBankFrame_Update then hooksecurefunc("GuildBankFrame_Update", GuildQuality) end
	gb:HookScript("OnShow", GuildQuality)
	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "GUILDBANKBAGSLOTS_CHANGED", "GET_ITEM_INFO_RECEIVED")
	ev:SetScript("OnEvent", function() C_Timer.After(0, GuildQuality) end)
end

-- Pestañas que otros addons añaden después (p. ej. "Reagents" de
-- SkillUpForever en el vendedor): botones con la plantilla de pestaña
-- (Left/Middle/Right) hijos de la ventana. Se miran cada vez que se abre.
local function SkinLateTabs(f)
	for _, c in ipairs({ f:GetChildren() }) do
		-- algunas ventanas (comercio) tienen hijos prohibidos: ni se miran
		if not done[c] and not (c.IsForbidden and c:IsForbidden()) then
			local ok, n = pcall(c.GetName, c)
			if ok and type(n) == "string" and n:find("Tab") and c:IsObjectType("Button")
				and (c.Left or c.LeftActive or _G[n .. "Left"]) and c.GetFontString then
				SkinTab(c)
			end
		end
	end
end

---------------------------------------------------------------------------
-- Ventanas genéricas (PortraitFrame / ButtonFrame): marco, pestañas, cerrar
---------------------------------------------------------------------------
-- opts.lite = true: solo borde, cabecera y cerrar (ventanas con arte propio
-- dentro, que se vería roto sin su fondo: cámara del tesoro, logros)
function SK:Window(f, code, title, opts)
	if not f or done[f] then return end
	opts = opts or {}
	if opts.lite then
		self:Legacy(f, code, title)
		return
	end
	done[f] = true
	Chrome(f)
	Plate(f, code, title)
	local name = f:GetName()
	IconButton(f.CloseButton or (name and _G[name .. "CloseButton"]))
	MaxMin(f.MaximizeMinimizeFrame or f.MaxMinButtonFrame)
	SkinTabSystem(f.TabSystem)
	HookPanelTabs()
	local tabs = f.Tabs or {}
	if #tabs == 0 and name then
		for i = 1, 12 do
			local t = _G[name .. "Tab" .. i]
			if not t then break end
			tabs[#tabs + 1] = t
		end
	end
	for _, t in ipairs(tabs) do SkinTab(t) end
	SkinLateTabs(f)
	f:HookScript("OnShow", function(self) C_Timer.After(0, function() SkinLateTabs(self) end) end)
	for _, k in ipairs(opts.insets or {}) do
		local ins = type(k) == "string" and _G[k] or k
		if ins then
			Strip(ins)
			Fade(ins.NineSlice)
			Fade(ins.Bg)
		end
	end
	for _, k in ipairs(opts.buttons or {}) do
		local b = type(k) == "string" and _G[k] or k
		if b and b.IsObjectType and b:IsObjectType("Button") then SkinTextButton(b) end
	end
	for _, k in ipairs(opts.edits or {}) do
		local e = type(k) == "string" and _G[k] or k
		if e then SkinEditBox(e) end
	end
end

local WINDOWS = {
	{ key = "friends", frame = "FriendsFrame", code = "FR-1", title = "SOCIAL",
		opts = { insets = { "FriendsFrameInset" }, buttons = { "FriendsFrameAddFriendButton", "FriendsFrameSendMessageButton" } } },
	{ key = "groupfinder", frame = "PVEFrame", code = "LF-1", title = "GROUP FINDER",
		opts = { insets = { "PVEFrameLeftInset" } } },
	{ key = "mail", frame = "MailFrame", code = "ML-1", title = "MAIL",
		opts = { insets = { "MailFrameInset" }, buttons = { "OpenAllMail", "SendMailMailButton", "SendMailCancelButton" },
			edits = { "SendMailNameEditBox", "SendMailSubjectEditBox" } } },
	{ key = "merchant", frame = "MerchantFrame", code = "VN-1", title = "MERCHANT",
		opts = { insets = { "MerchantFrameInset" } } },
	{ key = "vault", frame = "WeeklyRewardsFrame", code = "GV-1", title = "GREAT VAULT", fn = "Vault" },
	{ key = "collections", frame = "CollectionsJournal", code = "CL-2", title = "COLLECTIONS" },
	{ key = "achievements", frame = "AchievementFrame", code = "AC-1", title = "ACHIEVEMENTS", opts = { lite = true } },
	{ key = "journal", frame = "EncounterJournal", code = "EJ-1", title = "ADVENTURE GUIDE",
		opts = { insets = { "EncounterJournalInset" } } },
	{ key = "professions", frame = "ProfessionsFrame", code = "PF-1", title = "PROFESSIONS" },
	-- Ventanas con plantilla estándar (solo se cambia el marco). Misiones y
	-- diálogos NO: su texto es oscuro sobre pergamino.
	{ key = "auction", frame = "AuctionHouseFrame", code = "AH-1", title = "AUCTION HOUSE" },
	{ key = "socket", frame = "ItemSocketingFrame", code = "SO-1", title = "SOCKETS" },
	{ key = "trade", frame = "TradeFrame", code = "TR-1", title = "TRADE" },
	{ key = "communities", frame = "CommunitiesFrame", code = "GU-1", title = "GUILD & COMMUNITIES" },
	{ key = "orders", frame = "ProfessionsCustomerOrdersFrame", code = "CO-1", title = "CRAFTING ORDERS" },
	{ key = "dressup", frame = "DressUpFrame", code = "DR-1", title = "DRESSING ROOM" },
	{ key = "iteminteraction", frame = "ItemInteractionFrame", code = "II-1", title = "ITEM INTERACTION" },
}

---------------------------------------------------------------------------
-- GV-1 Gran Cámara: arte propio en vez del marco dorado. Las categorías
-- (banda, mazmorras, mundo) conservan su ilustración, atenuada; cada
-- recompensa es una tarjeta plana con candado (abierto/cerrado) y progreso.
-- Los objetos ya generados, brillos y efectos siguen siendo de Blizzard.
---------------------------------------------------------------------------
local GREEN = { 0.40, 0.85, 0.48, 1 }

local function VaultCard(act)
	if done[act] then return end
	done[act] = true
	Fade(act.Background)
	Fade(act.Border)
	if act.UnselectedFrame then Strip(act.UnselectedFrame) end
	local card = CreateFrame("Frame", nil, act)
	card:SetAllPoints()
	card:SetFrameLevel(math.max(0, act:GetFrameLevel() - 1))
	HUI:CreateBackground(card, P.hi)
	HUI:CreateBorder(card, P.border)
	act.huiCard = card
	if act.Threshold then Font(act.Threshold, 9, false) end
	if act.Progress then Font(act.Progress, 11, true) end
	if act.ItemFrame then
		local keep = { [act.ItemFrame.Icon or 0] = true, [act.ItemFrame.IconOverlay or 0] = true }
		Strip(act.ItemFrame, keep)
		if act.ItemFrame.Name then Font(act.ItemFrame.Name, 10, true) end
	end
	-- Candado propio (se oculta cuando ya hay objeto)
	local lock = card:CreateTexture(nil, "ARTWORK")
	lock:SetSize(26, 26)
	lock:SetPoint("CENTER", 0, -4)
	act.huiLock = lock
	local function Paint()
		local open = act.unlocked or act.hasRewards
		lock:SetTexture(HUI:IconPath(open and "lock_open" or "lock"))
		lock:SetVertexColor(unpack(open and GREEN or P.dim))
		lock:SetShown(not (act.hasRewards and act.ItemFrame and act.ItemFrame:IsShown()))
		for _, t in ipairs(card.huiBorder or {}) do
			t:SetVertexColor(unpack(open and GREEN or P.border))
		end
	end
	if act.Refresh then hooksecurefunc(act, "Refresh", Paint) end
	if act.info then Paint() end
end

local function VaultCategory(row)
	if not row or done[row] then return end
	done[row] = true
	Fade(row.Border)
	if row.Background then
		row.Background:SetAlpha(0.28)
		row.Background:SetDesaturated(true)
	end
	if row.Name then Font(row.Name, 15, true, C.accent) end
end

function SK:Vault(f, code, title)
	if not f or done[f] then return end
	done[f] = true
	for _, k in ipairs({ "Background", "BorderShadow", "Divider1", "Divider2" }) do Fade(f[k]) end
	if f.BorderContainer then Strip(f.BorderContainer) end
	Plate(f, code, title)
	local hf = f.HeaderFrame
	if hf then
		Fade(hf.HeaderDivider)
		if hf.Text then Font(hf.Text, 12, false, P.text) end
		-- Regla fina bajo el texto, en lugar del adorno dorado
		local rule = HUI:CreateLine(hf, P.border)
		rule:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 60, -112)
		rule:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", -60, -112)
	end
	for _, k in ipairs({ "RaidFrame", "MythicFrame", "PVPFrame", "WorldFrame" }) do VaultCategory(f[k]) end
	local function Cards()
		for _, act in ipairs(f.Activities or {}) do
			if act.Threshold or act.Progress then VaultCard(act) end
		end
		local cf = f.ConcessionsFrame
		if cf then
			if cf.HeaderText then Font(cf.HeaderText, 13, true, C.accent) end
			local r = cf.Rewards
			for _, k in ipairs({ "ConcessionFrame1", "ConcessionFrame2" }) do
				local cc = r and r[k]
				if cc and not done[cc] then
					done[cc] = true
					Fade(cc.Background)
					if cc.UnselectedFrame then Strip(cc.UnselectedFrame) end
					local card = CreateFrame("Frame", nil, cc)
					card:SetAllPoints()
					card:SetFrameLevel(math.max(0, cc:GetFrameLevel() - 1))
					HUI:CreateBackground(card, P.hi)
					HUI:CreateBorder(card, P.border)
				end
			end
		end
	end
	Cards()
	f:HookScript("OnShow", Cards) -- tarjetas creadas más tarde (actividades condicionales)
	local sel = f.SelectRewardButton
	if sel then
		Fade(sel.Background)
		SkinTextButton(sel)
	end
	IconButton(f.CloseButton)
end

-- Marcos antiguos (por si el cliente los usa): solo borde, cabecera y cerrar
function SK:Legacy(f, code, title)
	if not f or done[f] then return end
	done[f] = true
	Fade(f.NineSlice)
	Fade(f.PortraitContainer)
	local name = f:GetName()
	if name then Fade(_G[name .. "Portrait"]) end
	local edge = CreateFrame("Frame", nil, f)
	edge:SetAllPoints()
	edge:SetFrameLevel(f:GetFrameLevel() + 40)
	edge.huiIsPanel = true
	HUI:CreateBorder(edge, P.border)
	local led = HUI:CreateLED(edge)
	led:SetPoint("TOPLEFT", 9, -8)
	local c = HUI:CreateText(edge, 10, P.text, true)
	c:SetPoint("LEFT", led, "RIGHT", 6, 0)
	c:SetText(code)
	local t = HUI:CreateText(edge, 10, P.dim)
	t:SetText(title)
	HUI:HudSep(edge, c, t)
	IconButton(f.CloseButton or (name and _G[name .. "CloseButton"]))
end

---------------------------------------------------------------------------
-- Arranque: muchos de estos marcos se cargan bajo demanda
---------------------------------------------------------------------------
function SK:Try()
	local cfg = HUI.db.skins or {}
	local function Run(key, fn)
		if cfg[key] == false then return end
		local ok, err = pcall(fn)
		if not ok then geterrorhandler()(err) end
	end
	Run("gamemenu", function() SK:GameMenu() end)
	Run("worldmap", function() SK:WorldMap() end)
	Run("guildbank", function() SK:GuildBank() end)
	for _, w in ipairs(WINDOWS) do
		if _G[w.frame] then
			Run(w.key, function()
				if w.fn then SK[w.fn](SK, _G[w.frame], w.code, w.title)
				else SK:Window(_G[w.frame], w.code, w.title, w.opts) end
			end)
		end
	end
	Run("spells", function()
		SK:PlayerSpells()
		if SpellBookFrame and not PlayerSpellsFrame then SK:Legacy(SpellBookFrame, "SP-1", "SPELLBOOK") end
		if PlayerTalentFrame then SK:Legacy(PlayerTalentFrame, "TL-1", "TALENTS") end
		if TalentFrame and TalentFrame.GetObjectType then SK:Legacy(TalentFrame, "TL-1", "TALENTS") end
	end)
end

function SK:Enable()
	Palette()
	HUI:OnRestyle(Palette) -- las ventanas que se abran después, con la paleta nueva
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("ADDON_LOADED")
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	ev:SetScript("OnEvent", function() SK:Try() end)
	self:Try()
end
