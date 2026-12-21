-- HardwareUI · CP-1 Personaje  ·  CP-2 Inspección
--
--  ■ CP-1 CHARACTER                                                     [×]
--  ELDRIGAN                          [GEAR][SETS][TITLES][CURRENCY][ALTS][BIS][REP][BLIZZ]
--  LV 80 · TAUREN · BEAST MASTERY
--  ┌ ITEM LEVEL ┬ TIER SET ┬ STAT PRIORITY [AUTO][M+][RAID][PVP] ┬ INT  CRIT  HASTE ... ┐
--  │ 642.5      │ 4/5 ■■■■□ │ VERS > MAST > HASTE > CRIT          │ 3199 24%   19%      │
--  └────────────┴──────────┴─────────────────────────────────────┴──────────────────────┘
--  ▌[ico] CASCO          645   ┌──────────┐   ▌[ico] GUANTES        639
--  ▌      HERO 3/6 ■■■□□□ BIS │  modelo  │   ▌      MYTH 6/6 ■■■■■■
--  ▌      +encantamiento  ◆◆  │    3D    │   ▌      ! SIN ENCANTAR
--                             [<][RESET][>][-][+]
--  ┌ EQUIPO ──────────┐ ┌ MÍTICA+ 2786 · +12 AF · +10 RLP ... ┐ ┌ PVP 2V2 3V3 SOLO ┐
--  (diseño inspirado en las capturas de Advanced Character Panel; código propio)
--
-- Implementación propia (ideas tomadas de Advanced Character Panel, sin su
-- código ni su arte). Todo dato que pueda ser secreto pasa por Safe().
--
-- Clic en una pieza = elegir otra de las bolsas · arrastrar = coger/soltar ·
-- Mayús+clic = enlazar · Ctrl+clic = probador · Mayús+clic derecho = engarzar.
-- La tecla del personaje (C) abre CP-1; el botón BLIZZ abre el de Blizzard.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local CP = HUI:NewModule("Character")
HUI.Character = CP

local FOREVER = HUI.IS_FOREVER
local IsSecret = issecretvalue or function() return false end

local W, H = 1000, 656
local HEAD_H = 64
local STRIP_Y, STRIP_H = -(HEAD_H + 4), 52   -- franja de datos (ilvl, tier, stats)
local TOP_Y = STRIP_Y - STRIP_H - 6          -- primera fila de equipo
local ROW_W, ROW_H = 320, 48
local LEFT_X, MODEL_X, RIGHT_X = 10, 338, 670
local MODEL_W = 324
local NAME_W = ROW_W - 50 - 42               -- texto de la fila (sin icono ni ilvl)
local FOOT_H = 50
local FOOT_Y = TOP_Y - 9 * ROW_H - 2         -- pie: equipo · mítica+ · pvp
local HUB_Y, HUB_H = FOOT_Y - FOOT_H - 6, 26  -- barra de accesos (talentos, hechizos...)
local GREEN = { 0.40, 0.85, 0.48, 1 }
local BLUE = { 0.55, 0.72, 1.00, 1 }

local function Opt(k, default)
	local db = HUI.db and HUI.db.character
	local v = db and db[k]
	if v == nil then return default end
	return v
end

-- Llamada protegida: nil si falla o si algún resultado es secreto
local function Safe(fn, ...)
	if type(fn) ~= "function" then return end
	local r = { pcall(fn, ...) }
	if not r[1] then return end
	for i = 2, #r do if IsSecret(r[i]) then return end end
	return unpack(r, 2)
end
CP.Safe = Safe

local function Plain(s)
	if type(s) ~= "string" or IsSecret(s) then return "" end
	return (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[%w_]+:", ""):gsub("|r", ""):gsub("|T.-|t", "")
		:gsub("|A.-|a", ""):gsub("\194\160", " "):gsub("\226\128\175", " "):gsub("^%s+", ""):gsub("%s+$", ""))
end
CP.Plain = Plain

---------------------------------------------------------------------------
-- Casillas
---------------------------------------------------------------------------
local SLOT_KEY = {
	[1] = "HeadSlot", [2] = "NeckSlot", [3] = "ShoulderSlot", [15] = "BackSlot", [5] = "ChestSlot",
	[4] = "ShirtSlot", [19] = "TabardSlot", [9] = "WristSlot", [10] = "HandsSlot", [6] = "WaistSlot",
	[7] = "LegsSlot", [8] = "FeetSlot", [11] = "Finger0Slot", [12] = "Finger1Slot", [13] = "Trinket0Slot",
	[14] = "Trinket1Slot", [16] = "MainHandSlot", [17] = "SecondaryHandSlot", [18] = "RangedSlot",
}
local SLOT_LABEL = {
	[1] = "HEAD", [2] = "NECK", [3] = "SHOULDERS", [15] = "BACK", [5] = "CHEST", [4] = "SHIRT", [19] = "TABARD",
	[9] = "WRIST", [10] = "HANDS", [6] = "WAIST", [7] = "LEGS", [8] = "FEET", [11] = "RING 1", [12] = "RING 2",
	[13] = "TRINKET 1", [14] = "TRINKET 2", [16] = "MAIN HAND", [17] = "OFF HAND", [18] = "RANGED",
}
CP.SLOT_LABEL = SLOT_LABEL
local LEFT_SLOTS = { 1, 2, 3, 15, 5, 4, 19, 9, 16 }
local RIGHT_SLOTS = { 10, 6, 7, 8, 11, 12, 13, 14, 17 }

-- Tipo de objeto → casillas donde va
local EQUIP_SLOTS = {
	INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CLOAK = { 15 },
	INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 }, INVTYPE_BODY = { 4 }, INVTYPE_TABARD = { 19 },
	INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 }, INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 },
	INVTYPE_FEET = { 8 }, INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 },
	INVTYPE_WEAPON = { 16, 17 }, INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 },
	INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 },
	INVTYPE_RANGED = FOREVER and { 18 } or { 16 }, INVTYPE_RANGEDRIGHT = FOREVER and { 18 } or { 16 },
	INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 },
}

-- Casillas encantables en la expansión actual (solo Retail)
local ENCHANT_SLOTS = { [1] = true, [3] = true, [5] = true, [7] = true, [8] = true, [11] = true, [12] = true,
	[16] = true, [17] = true }

local SOCKET_NAMES = {}
for _, k in ipairs({ "EMPTY_SOCKET_RED", "EMPTY_SOCKET_YELLOW", "EMPTY_SOCKET_BLUE", "EMPTY_SOCKET_META",
	"EMPTY_SOCKET_PRISMATIC", "EMPTY_SOCKET_COGWHEEL", "EMPTY_SOCKET_HYDRAULIC", "EMPTY_SOCKET_PUNCHCARDS",
	"EMPTY_SOCKET_DOMINATION", "EMPTY_SOCKET_TINKER", "EMPTY_SOCKET_SINGINGSEA", "EMPTY_SOCKET_SINGINGTHUNDER",
	"EMPTY_SOCKET_SINGINGWIND", "EMPTY_SOCKET_FIBER", "EMPTY_SOCKET_FRAGRANCE" }) do
	if type(_G[k]) == "string" then SOCKET_NAMES[Plain(_G[k])] = true end
end

-- Línea "Nivel de mejora: Héroe 4/6" → patrón a partir del formato localizado
local upgradePattern
local function UpgradePattern()
	if upgradePattern ~= nil then return upgradePattern end
	local f = ITEM_UPGRADE_TOOLTIP_FORMAT_STRING or ITEM_UPGRADE_TOOLTIP_FORMAT
	if type(f) ~= "string" then upgradePattern = false return false end
	f = Plain(f):gsub("%%%d*%$?([sd])", "\1%1")
	f = f:gsub("([%^%$%(%)%.%[%]%*%+%-%?%%])", "%%%1")
	f = f:gsub("\1s", "(.-)"):gsub("\1d", "(%%d+)"):gsub("%s+", "%%s*")
	upgradePattern = "^" .. f .. "$"
	return upgradePattern
end

-- Color por pista de mejora (nombres en inglés y español)
local TRACKS = {
	{ { "explorer", "explorador" }, { 0.62, 0.62, 0.62 } },
	{ { "adventurer", "aventurer" }, { 0.95, 0.95, 0.95 } },
	{ { "veteran", "veteran" }, { 0.12, 1.00, 0.00 } },
	{ { "champion", "campe" }, { 0.00, 0.44, 0.87 } },
	{ { "hero", "héroe", "heroe" }, { 0.64, 0.21, 0.93 } },
	{ { "myth", "mito", "mític" }, { 1.00, 0.50, 0.00 } },
}
local function TrackColor(track)
	local t = tostring(track or ""):lower()
	for _, e in ipairs(TRACKS) do
		for _, k in ipairs(e[1]) do
			if t:find(k, 1, true) then return e[2] end
		end
	end
	return C.dim
end

local enchantPrefix = type(ENCHANTED_TOOLTIP_LINE) == "string" and Plain(ENCHANTED_TOOLTIP_LINE):match("^(.-)%%s") or nil
local maxLevel = (GetMaxLevelForPlayerExpansion and Safe(GetMaxLevelForPlayerExpansion)) or 80
local requested = {}

---------------------------------------------------------------------------
-- Lectura de una pieza
---------------------------------------------------------------------------
-- unit: "player" o la unidad inspeccionada · link: enlace guardado (opcional)
function CP:ReadSlot(unit, slot, link)
	link = link or Safe(GetInventoryItemLink, unit, slot)
	if type(link) ~= "string" then return { empty = true } end
	local d = { link = link }
	local name, _, quality, _, reqLevel, _, _, _, _, icon = Safe(C_Item.GetItemInfo, link)
	d.name, d.quality = name, quality
	d.icon = icon or Safe(GetInventoryItemTexture, unit, slot) or Safe(C_Item.GetItemIconByID, link) or 134400
	d.level = Safe(C_Item.GetDetailedItemLevelInfo, link)
	local id, enchantID = link:match("item:(%d+):(%d*)")
	d.itemID = tonumber(id)
	if not name and d.itemID and not requested[d.itemID] then
		requested[d.itemID] = true
		Safe(C_Item.RequestLoadItemDataByID, d.itemID)
	end
	d.enchantID = tonumber(enchantID) or 0

	-- Gemas puestas
	d.gems = {}
	for i = 1, 4 do
		local gemName, gemLink = Safe(C_Item.GetItemGem, link, i)
		if gemName then
			d.gems[#d.gems + 1] = { name = gemName, link = gemLink,
				icon = gemLink and Safe(C_Item.GetItemIconByID, gemLink) or 134400 }
		end
	end
	d.emptySockets = 0

	-- Tooltip: encantamiento, pista de mejora, huecos vacíos, set
	local tip
	if C_TooltipInfo then
		if unit == "player" or not UnitExists(unit) then
			tip = (unit == "player" and Safe(C_TooltipInfo.GetInventoryItem, unit, slot)) or Safe(C_TooltipInfo.GetHyperlink, link)
		else
			tip = Safe(C_TooltipInfo.GetInventoryItem, unit, slot) or Safe(C_TooltipInfo.GetHyperlink, link)
		end
	end
	local pattern = UpgradePattern()
	for _, line in ipairs(tip and tip.lines or {}) do
		local text = Plain(line.leftText)
		if text ~= "" then
			if enchantPrefix and enchantPrefix ~= "" and text:sub(1, #enchantPrefix) == enchantPrefix then
				d.enchant = text:sub(#enchantPrefix + 1):gsub("^%s+", "")
			elseif SOCKET_NAMES[text] then
				d.emptySockets = d.emptySockets + 1
			elseif pattern and not d.rank then
				local a, b, c = text:match(pattern)
				if c then d.track, d.rank, d.maxRank = a, tonumber(b), tonumber(c)
				elseif b and tonumber(a) then d.rank, d.maxRank = tonumber(a), tonumber(b) end
			end
			if not d.setName then
				local set, have, total = text:match("^(.-)%s*%((%d+)/(%d+)%)$")
				if set and set ~= "" and tonumber(total) and tonumber(total) >= 2 and tonumber(total) <= 9 then
					d.setName, d.setHave, d.setTotal = set, tonumber(have), tonumber(total)
				end
			end
		end
	end
	if not d.enchant and d.enchantID > 0 then d.enchant = "ENCHANTED" end

	-- ¿Falta el encantamiento? (Retail, objetos de la expansión actual)
	if not FOREVER and ENCHANT_SLOTS[slot] and type(reqLevel) == "number" and reqLevel >= maxLevel - 9 then
		local eligible = true
		if slot == 17 then
			local _, _, _, _, _, classID = Safe(C_Item.GetItemInfoInstant, link)
			eligible = classID == 2
		end
		d.missingEnchant = eligible and d.enchantID == 0
		d.enchantable = eligible
	end
	if unit == "player" then
		local cur, max = Safe(GetInventoryItemDurability, slot)
		if cur and max and max > 0 then d.dur, d.durMax = cur, max end
	end
	return d
end

---------------------------------------------------------------------------
-- Piezas de interfaz
---------------------------------------------------------------------------
local AlegreKeyHook -- (ALEGRE: se define más abajo)
local function Key(parent, w, text, onClick, tip)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(w, 18)
	b.bg = HUI:CreateBackground(b, C.bgHi)
	HUI:CreateBorder(b)
	b:SetHeight(20)
	b.text = HUI:CreateText(b, 9, C.text, true)
	b.text:SetPoint("CENTER")
	b.text:SetText(text or "")
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:SetScript("OnClick", function(self, button) HUI:Sound("click") if onClick then onClick(self, button) end end)
	if tip then
		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:AddLine(tip, 1, 1, 1, true)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", GameTooltip_Hide)
	end
	function b:SetActive(on)
		self.active = on
		self.text:SetTextColor(unpack(on and C.accent or C.text))
	end
	if HUI.isAlegre and AlegreKeyHook then AlegreKeyHook(b) end
	-- ESTELAR (tablero EstelarPaneles2): las pestañas (isTab, se marca tras
	-- crearlas) con esquinas arriba-der. y abajo-izq. cortadas y filete de
	-- 2 px arriba: la elegida en ámbar con texto blanco, las demás en cian
	if HUI.isEstelar then
		local plain = b.SetActive
		function b:SetActive(on)
			if not self.isTab then return plain(self, on) end
			self.active = on
			if not self.esTab then
				if self.bg then self.bg:SetAlpha(0) end
				for _, l in ipairs(self.huiBorder or {}) do l:SetAlpha(0) end
				local fill = self:CreateTexture(nil, "BACKGROUND", nil, 1)
				fill:SetAllPoints()
				HUI:Slice(fill, "Estelar\\tab_grad.tga", 8)
				local top = self:CreateTexture(nil, "BORDER")
				top:SetTexture(M.white)
				top:SetHeight(2)
				top:SetPoint("TOPLEFT")
				top:SetPoint("TOPRIGHT", -8, 0)
				self.esTab = { fill = fill, top = top }
			end
			local c = on and C.accent or C.border
			self.esTab.fill:SetVertexColor(c[1], c[2], c[3], on and 0.45 or 0.14)
			self.esTab.top:SetVertexColor(c[1], c[2], c[3], 1)
			self.text:SetTextColor(unpack(on and { 1, 1, 1, 1 } or { 0.62, 0.85, 0.97, 1 }))
		end
	end
	return b
end
CP.Key = Key

---------------------------------------------------------------------------
-- ALEGRE (2026-12-10): la piel de la propuesta «ALEGRE · CP-1». Textos en
-- minúscula con mayúscula inicial, chapitas de color y tarjetas redondeadas.
---------------------------------------------------------------------------
local AL_TEX = [[Interface\AddOns\HardwareUI\Media\Textures\]]
local AL_LABEL = { 0.62, 0.60, 0.76, 1 }       -- rótulos (lavanda apagado)
local AL_GOLD = { 1.00, 0.85, 0.44, 1 }
local AL_VIOLET = { 0.64, 0.55, 1.00, 1 }
local AL_CORAL = { 1.00, 0.60, 0.54, 1 }
local AL_MINT = { 0.53, 0.94, 0.66, 1 }
local AL_STAT = { { 1, 1, 1, 1 }, AL_CORAL, AL_GOLD, AL_MINT, { 0.50, 0.82, 1.00, 1 }, { 1.00, 0.60, 0.84, 1 }, AL_VIOLET }

---------------------------------------------------------------------------
-- ALEGRE v3 (2026-12-11, tablero AlegreCP1v3): CP-1 como la captura del
-- usuario. Modelo alto a la izquierda, cabecera y stats en fichas, equipo en
-- 2 columnas con el icono de la RANURA (arte propio, tools/gen_alegre_gear.py)
-- en una burbuja del color de la calidad y pestañas abajo con glifo. Solo
-- CP-1; CP-2 conserva su tamaño pero también lleva las burbujas.
-- Todo en una tabla (el archivo va justo de variables locales).
---------------------------------------------------------------------------
local A3 = { W = 1240, H = 820, PAD = 12, TAB_H = 46, STAGE_W = 420, HEAD_H = 76, STATS_H = 104, ROW_H = 56, GAP = 5 }
A3.CONTENT_B = A3.H - A3.PAD - A3.TAB_H - 10            -- fin del contenido (752)
A3.RX = A3.PAD + A3.STAGE_W + A3.PAD                    -- columna derecha
A3.RW = A3.W - A3.RX - A3.PAD
A3.COL_W = math.floor((A3.RW - 8) / 2)
A3.GEAR_Y = -(A3.PAD + A3.HEAD_H + 8 + A3.STATS_H + 8)
A3.LEFT = { 1, 2, 3, 15, 5, 9, 10, 6, 19 }
A3.RIGHT = FOREVER and { 7, 8, 11, 12, 13, 14, 16, 17, 18 } or { 7, 8, 11, 12, 13, 14, 16, 17, 4 }
A3.TEX = AL_TEX .. "Alegre\\Gear\\"
A3.SLOT_GLYPH = { [1] = "head", [2] = "neck", [3] = "shoulder", [15] = "back", [5] = "chest", [4] = "shirt",
	[19] = "tabard", [9] = "wrist", [10] = "hands", [6] = "waist", [7] = "legs", [8] = "feet", [11] = "finger",
	[12] = "finger", [13] = "trinket", [14] = "trinket", [16] = "sword", [17] = "shield", [18] = "bow" }
-- Armas (clase 2) por subclase
A3.WEAPON_GLYPH = { [0] = "axe", [1] = "axe", [2] = "bow", [3] = "gun", [4] = "mace", [5] = "mace", [6] = "polearm",
	[7] = "sword", [8] = "sword", [9] = "glaive", [10] = "staff", [13] = "fist", [15] = "dagger", [16] = "dagger",
	[18] = "crossbow", [19] = "wand" }
-- Burbuja por calidad: tonos más hondos que los de Blizzard para que el
-- glifo blanco se lea (común y pobre en pizarra índigo)
A3.BUBBLE_Q = { [0] = { 0.30, 0.31, 0.40 }, [1] = { 0.32, 0.33, 0.48 }, [2] = { 0.18, 0.60, 0.30 },
	[3] = { 0.22, 0.46, 0.86 }, [4] = { 0.55, 0.30, 0.88 }, [5] = { 0.88, 0.46, 0.10 }, [6] = { 0.74, 0.58, 0.30 },
	[7] = { 0.10, 0.58, 0.74 }, [8] = { 0.10, 0.58, 0.74 } }
A3.BUBBLE_EMPTY = { 0.20, 0.21, 0.29 }
CP.A3 = A3

-- Glifo de una casilla: el arma según su tipo; si no, el de la ranura
function CP:GlyphFor(slot, d)
	if d and not d.empty and d.link and (slot == 16 or slot == 17 or slot == 18) then
		local _, _, _, equipLoc, _, classID, subID = Safe(C_Item.GetItemInfoInstant, d.link)
		if classID == 2 and A3.WEAPON_GLYPH[subID] then return A3.WEAPON_GLYPH[subID] end
		if equipLoc == "INVTYPE_SHIELD" or (classID == 4 and subID == 6) then return "shield" end
		if equipLoc == "INVTYPE_HOLDABLE" then return "orb" end
		if equipLoc == "INVTYPE_RELIC" then return "tome" end
	end
	return A3.SLOT_GLYPH[slot] or "empty"
end

-- Burbuja dentro del marco del icono: relleno teñido + brillo/sombra +
-- glifo blanco + acento (más oscuro) + aro dorado de BiS
function CP:MakeBubble(ib, size)
	local b = {}
	b.fill = ib:CreateTexture(nil, "BACKGROUND", nil, 3)
	b.fill:SetTexture(A3.TEX .. "bubble.tga")
	b.fill:SetAllPoints()
	b.fx = ib:CreateTexture(nil, "BORDER", nil, 2)
	b.fx:SetTexture(A3.TEX .. "bubble_fx.tga")
	b.fx:SetAllPoints()
	b.glyph = ib:CreateTexture(nil, "ARTWORK", nil, 1)
	b.glyph:SetPoint("CENTER")
	b.acc = ib:CreateTexture(nil, "ARTWORK", nil, 2)
	b.acc:SetPoint("CENTER")
	b.ring = ib:CreateTexture(nil, "OVERLAY", nil, 1)
	b.ring:SetTexture(A3.TEX .. "bubble_ring.tga")
	b.ring:SetPoint("TOPLEFT", -3, 3)
	b.ring:SetPoint("BOTTOMRIGHT", 3, -3)
	b.ring:SetVertexColor(AL_GOLD[1], AL_GOLD[2], AL_GOLD[3], 1)
	b.ring:Hide()
	function b:Resize(s)
		self.glyph:SetSize(s * 0.72, s * 0.72)
		self.acc:SetSize(s * 0.72, s * 0.72)
	end
	b:Resize(size)
	return b
end

function CP:PaintBubble(r, d)
	local b = r.bub
	if not b then return end
	local g = self:GlyphFor(r.slot, d)
	b.glyph:SetTexture(A3.TEX .. "gear_" .. g .. ".tga")
	local c = d.empty and A3.BUBBLE_EMPTY or A3.BUBBLE_Q[d.quality or 1] or A3.BUBBLE_Q[1]
	b.fill:SetVertexColor(c[1], c[2], c[3], 1)
	b.glyph:SetVertexColor(1, 1, 1, d.empty and 0.35 or 1)
	if d.empty or g == "empty" then
		b.acc:Hide()
	else
		b.acc:SetTexture(A3.TEX .. "gear_" .. g .. "_acc.tga")
		b.acc:SetVertexColor(c[1] * 0.42, c[2] * 0.42, c[3] * 0.42, 1)
		b.acc:Show()
	end
	b.ring:SetShown(r.bis:IsShown())
	-- 2026-12-19: con pieza puesta se ve siempre el icono real del objeto
	-- (aro fino del color de calidad); el glifo de la ranura queda solo
	-- para las casillas vacías
	r.hoverIcon = false
	r.icon:ClearAllPoints()
	if d.empty then
		r.icon:SetAllPoints()
		r.icon:SetAlpha(0)
		b.fx:Show()
		b.glyph:Show()
		b.glyph:SetAlpha(1)
		b.acc:SetAlpha(1)
	else
		r.icon:SetPoint("TOPLEFT", 2, -2)
		r.icon:SetPoint("BOTTOMRIGHT", -2, 2)
		r.icon:SetAlpha(1)
		local qr, qg, qb = CP.QualityColor(d.quality)
		b.fill:SetVertexColor(qr, qg, qb, 1)
		b.fx:Hide()
		b.glyph:Hide()
		b.acc:Hide()
	end
	if r.al3 then
		r.name:SetTextColor(unpack(d.empty and C.dim or { 1, 1, 1, 1 }))
		HUI:FitText(r.name, r.nameW, 9)
		HUI:FitText(r.extra, r.nameW - 20, 9)
		local ok = not d.empty and d.enchant and not d.missingEnchant and (d.emptySockets or 0) == 0
		r.extraStar:SetShown(ok and true or false)
	end
end

function CP:RowLeave(r)
	GameTooltip:Hide()
	if r.minHl then r.minHl:Hide() end
	if r.bub and r.hoverIcon then
		r.icon:SetAlpha(0)
		r.bub.glyph:SetAlpha(1)
		r.bub.acc:SetAlpha(1)
	end
end
local ACC = { ["Á"] = "á", ["É"] = "é", ["Í"] = "í", ["Ó"] = "ó", ["Ú"] = "ú", ["Ñ"] = "ñ" }
local KEEP = { BIS = "BiS", PVP = "PvP", ["M+"] = "M+", ["2V2"] = "2v2", ["3V3"] = "3v3", AUTO = "Auto", RAID = "Raid" }
-- "ITEM LEVEL" → "Item level" (solo en ALEGRE y solo si viene en mayúsculas)
local function Cap(t)
	if not HUI.isAlegre or type(t) ~= "string" or t ~= t:upper() or not t:find("%a") then return t end
	if KEEP[t] then return KEEP[t] end
	local low = t:lower():gsub("\195[\128-\159]", function(c) return ACC[c] or c end)
	return (low:gsub("^(%a)", string.upper))
end
CP.Cap = Cap
-- Fondo redondeado de color suave detrás de un texto (chapita)
local function Chip(owner, fs, col, alpha, padX, padY)
	local t = owner:CreateTexture(nil, "BORDER")
	HUI:Slice(t, "round_s_fill.tga", 8)
	t:SetPoint("TOPLEFT", fs, "TOPLEFT", -(padX or 6), padY or 3)
	t:SetPoint("BOTTOMRIGHT", fs, "BOTTOMRIGHT", padX or 6, -(padY or 3))
	t.huiAlpha = alpha or 0.2
	if col then t:SetVertexColor(col[1], col[2], col[3], t.huiAlpha) end
	-- se ve solo si el texto tiene algo
	hooksecurefunc(fs, "SetText", function(_, v) t:SetShown(v ~= nil and v ~= "") end)
	return t
end
CP.Chip = Chip
local function ChipColor(t, r, g, b) t:SetVertexColor(r, g, b, t.huiAlpha or 0.2) end
-- Pestañas y botones: píldora; la elegida, rellena del violeta
local function AlegreKey(b)
	if not HUI.isAlegre then return end
	b.text:SetText(Cap(b.text:GetText()))
	for _, l in ipairs(b.huiBorder or {}) do l:SetAlpha(0) end
	function b:SetActive(on)
		self.active = on
		if self.bg then
			if on then self.bg:SetVertexColor(AL_VIOLET[1] * 0.85, AL_VIOLET[2] * 0.75, AL_VIOLET[3], 1)
			-- pestaña sin elegir: sin fondo (se ve el carril)
			elseif self.isTab then self.bg:SetVertexColor(0, 0, 0, 0)
			else self.bg:SetVertexColor(C.bgHi[1], C.bgHi[2], C.bgHi[3], C.bgHi[4] or 1) end
		end
		self.text:SetTextColor(unpack(on and { 1, 1, 1, 1 } or { 0.80, 0.78, 0.90, 1 }))
	end
	b:SetActive(false)
end
AlegreKeyHook = AlegreKey

local function SetBorderColor(frame, r, g, b)
	for _, t in ipairs(frame.huiBorder or {}) do t:SetVertexColor(r, g, b, 1) end
end
CP.SetBorderColor = SetBorderColor

local function QualityColor(q)
	local c = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
	if c then return c.r, c.g, c.b end
	return C.text[1], C.text[2], C.text[3]
end
CP.QualityColor = QualityColor

---------------------------------------------------------------------------
-- Fila de equipo (side = "L" icono a la izquierda / "R" a la derecha)
---------------------------------------------------------------------------
-- ALEGRE (2026-12-10): la pieza en su tarjeta redondeada. Icono con aro
-- grueso del color de la calidad, nivel en chapita, pista de mejora en
-- chapita de su color y la columna derecha en espejo (icono a la derecha).
function CP:AlegreRow(r, ib, hl, sep)
	local R = r.side == "R"
	local card = r:CreateTexture(nil, "BACKGROUND")
	HUI:Slice(card, "round_fill.tga", 16)
	card:SetVertexColor(C.bgHi[1], C.bgHi[2], C.bgHi[3], 1)
	card:SetAllPoints()
	HUI:Slice(hl, "round_fill.tga", 16)
	hl:SetVertexColor(1, 1, 1, 0.05)
	r.edge:SetTexture(nil) -- sin filete (el color va en el aro del icono)
	r.edge:SetAlpha(0)
	r.edge:Hide()
	sep:Hide()
	-- icono: el fondo hace de aro (color de calidad), icono redondeado dentro
	for _, t in ipairs(ib.huiBorder or {}) do t:SetAlpha(0) end
	ib:SetSize(36, 36)
	ib:ClearAllPoints()
	if R then ib:SetPoint("RIGHT", -5, 0) else ib:SetPoint("LEFT", 5, 0) end
	r.icon:ClearAllPoints()
	r.icon:SetPoint("TOPLEFT", 3, -3)
	r.icon:SetPoint("BOTTOMRIGHT", -3, 3)
	-- v3 (2026-12-11): burbuja del color de la calidad con el glifo de la
	-- ranura; el icono real del objeto (recortado con la forma de la burbuja)
	-- sale encima solo al pasar el ratón
	if ib.huiBg then ib.huiBg:SetAlpha(0) end
	r.bub = CP:MakeBubble(ib, 36)
	r.icon:SetDrawLayer("ARTWORK", 4)
	r.icon:ClearAllPoints()
	r.icon:SetAllPoints()
	r.icon:SetAlpha(0)
	local im = ib:CreateMaskTexture()
	im:SetTexture(A3.TEX .. "bubble.tga", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	im:SetAllPoints(r.icon)
	r.icon:AddMaskTexture(im)
	hooksecurefunc(r.edge, "SetVertexColor", function(_, cr, cg, cb)
		if r.al3 then return end
		r.ilvl:SetTextColor(cr, cg, cb, 1)
		if r.ilvlChip then ChipColor(r.ilvlChip, cr, cg, cb) end
	end)
	-- nivel de objeto en chapita, centrado en vertical, del lado opuesto
	r.ilvl:ClearAllPoints()
	if R then r.ilvl:SetPoint("LEFT", 14, 0) else r.ilvl:SetPoint("RIGHT", -14, 0) end
	r.ilvl:SetFont(HUI.media.fontBold, HUI:FS(13), "")
	r.ilvlChip = Chip(r, r.ilvl, nil, 0.18, 8, 4)
	r.bis:ClearAllPoints()
	if R then r.bis:SetPoint("BOTTOMLEFT", 10, 3) else r.bis:SetPoint("BOTTOMRIGHT", -10, 3) end
	-- nombre arriba; en la línea de abajo: pista · encantamiento · gemas
	r.name:ClearAllPoints()
	r.name:SetFont(HUI.media.fontBold, HUI:FS(12), "")
	r.track:ClearAllPoints()
	r.extra:ClearAllPoints()
	r.extra:SetWidth(0)
	if R then
		r.name:SetPoint("TOPRIGHT", ib, "TOPLEFT", -9, -1)
		r.name:SetJustifyH("RIGHT")
		r.track:SetPoint("TOPRIGHT", r.name, "BOTTOMRIGHT", -6, -6)
		r.extra:SetPoint("RIGHT", r.track, "LEFT", -14, 0)
		r.extra:SetJustifyH("RIGHT")
	else
		r.name:SetPoint("TOPLEFT", ib, "TOPRIGHT", 9, -1)
		r.track:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 6, -6)
		r.extra:SetPoint("LEFT", r.track, "RIGHT", 14, 0)
	end
	r.track:SetShadowOffset(0, 0)
	r.trackChip = Chip(r, r.track, nil, 0.2, 6, 2)
	r.extra:SetShadowOffset(0, 0)
	r.extraChip = Chip(r, r.extra, AL_CORAL, 0.2, 6, 2)
	r.name:SetWidth(NAME_W - 16) -- deja sitio a la chapita del nivel
	for i, g in ipairs(r.gems) do
		g:ClearAllPoints()
		g:SetSize(11, 11)
		if R then g:SetPoint("RIGHT", i == 1 and r.extra or r.gems[i - 1], "LEFT", i == 1 and -8 or -3, 0)
		else g:SetPoint("LEFT", i == 1 and r.extra or r.gems[i - 1], "RIGHT", i == 1 and 8 or 3, 0) end
	end
	r.alegre = true
end

---------------------------------------------------------------------------
-- ESTELAR (2026-12-10): CP-1 «radical» de la propuesta ESTELAR v2 (arte
-- propio). Banda de tres tarjetas arriba (STATS · nombre · rating/ilvl),
-- filas altas con el icono SIEMPRE a la izquierda, escenario con retícula,
-- MYTHIC+ (o A DISTANCIA y profesiones en Forever) bajo el modelo y el cajón
-- EXTRAS aparte, a la derecha. Cian = C.border, ámbar = C.accent.
---------------------------------------------------------------------------
local ES_TEX = AL_TEX .. "Estelar\\"
local ES_DIM = { 0.50, 0.65, 0.78, 1 }
local ES_SOFT = { 0.77, 0.85, 0.92, 1 }
local ES_RED = { 1.00, 0.35, 0.29, 1 }
local ES_ORANGE = { 1.00, 0.54, 0.35, 1 }
local ES_ENCH = { 0.62, 0.89, 1.00, 1 }
local ES_GREEN = { 0.17, 0.82, 0.36, 1 }
local ES_VIOLET = { 0.70, 0.42, 1.00, 1 }
local ES_BLUE = { 0.24, 0.55, 1.00, 1 }
local ES_GREY = { 0.79, 0.84, 0.89, 1 }

-- Medidas de ESTELAR (sustituyen a las de arriba al construir CP-1 / CP-2)
local function EstelarLayout()
	if not HUI.isEstelar then return end
	W, H = 1000, 720
	HEAD_H = 26
	STRIP_Y, STRIP_H = -30, 118
	TOP_Y = -162
	ROW_W, ROW_H = 316, 58
	LEFT_X, MODEL_X, RIGHT_X = 14, 344, 670
	MODEL_W = 312
	NAME_W = ROW_W - 64 - 58
	FOOT_Y = TOP_Y - 9 * ROW_H - 2
	HUB_Y = FOOT_Y - FOOT_H - 6
end

-- Pestaña sobre el marco (CHARACTER, STATS, EXTRAS...): esquinas cortadas,
-- tinte cian y texto ámbar
local function EstTab(parent, text, x, y)
	local t = CreateFrame("Frame", nil, parent)
	t:SetFrameLevel(parent:GetFrameLevel() + 6)
	t:SetHeight(20)
	t:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	local b = C.border
	local bg = t:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	HUI:Slice(bg, "cham_s_fill.tga", 8)
	bg:SetVertexColor(C.bg[1], C.bg[2], C.bg[3], 1)
	local tint = t:CreateTexture(nil, "BORDER")
	tint:SetAllPoints()
	HUI:Slice(tint, "cham_s_fill.tga", 8)
	tint:SetVertexColor(b[1], b[2], b[3], 0.24)
	local edge = t:CreateTexture(nil, "ARTWORK")
	edge:SetAllPoints()
	HUI:Slice(edge, "cham_s_edge.tga", 8)
	edge:SetVertexColor(b[1], b[2], b[3], 0.9)
	t.text = HUI:CreateText(t, 11, C.accent, true)
	t.text:SetPoint("CENTER", 0, 0)
	function t:SetLabel(s)
		self.text:SetText(s)
		self:SetWidth(math.max(40, self.text:GetStringWidth() + 28))
	end
	t:SetLabel(text)
	return t
end

-- Tarjeta (bloque con borde cian) y su pestaña opcional
local function ESCard(parent, x, y, w, h, title)
	local c = CreateFrame("Frame", nil, parent)
	c:SetPoint("TOPLEFT", x, y)
	c:SetSize(w, h)
	HUI:CreateBackground(c, C.bgHi)
	HUI:CreateBorder(c)
	if title then c.tab = EstTab(c, title, 12, 10) end
	return c
end

-- Fila ESTELAR: filete de calidad de 3 px con degradado, icono de 40 con
-- borde de su calidad, nombre · pista con pasos · encantamiento (cian) o
-- aviso (rojo) y el nivel de objeto grande a la derecha con «ILVL» debajo
function CP:EstelarRow(r, ib, hl, sep)
	r:SetHeight(ROW_H - 2)
	local base = r:CreateTexture(nil, "BACKGROUND", nil, 1)
	base:SetAllPoints()
	base:SetColorTexture(0.04, 0.09, 0.15, 0.60)
	local tint = r:CreateTexture(nil, "BACKGROUND", nil, 2)
	tint:SetTexture(M.white)
	tint:SetPoint("TOPLEFT", 0, 0)
	tint:SetPoint("BOTTOMLEFT", 0, 0)
	tint:SetWidth(math.floor(ROW_W * 0.45))
	r.esTint = tint
	hl:SetColorTexture(C.border[1], C.border[2], C.border[3], 0.06)
	r.edge:SetWidth(3)
	r.edge:ClearAllPoints()
	r.edge:SetPoint("TOPLEFT", 0, 0)
	r.edge:SetPoint("BOTTOMLEFT", 0, 0)
	sep:ClearAllPoints()
	sep:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 3, 0)
	sep:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", 0, 0)
	sep:SetAlpha(0.35)
	ib:ClearAllPoints()
	ib:SetPoint("LEFT", 12, 0)

	HUI:SetFont(r.name, 13, true)
	r.name:ClearAllPoints()
	r.name:SetPoint("TOPLEFT", ib, "TOPRIGHT", 9, 2)
	r.name:SetWidth(NAME_W)
	HUI:SetFont(r.track, 10, true)
	r.track:ClearAllPoints()
	r.track:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -3)
	for _, pip in ipairs(r.pips) do pip:SetSize(7, 4) end
	HUI:SetFont(r.extra, 10, true)
	r.extra:ClearAllPoints()
	r.extra:SetPoint("TOPLEFT", r.track, "BOTTOMLEFT", 0, -3)
	r.extra:SetWidth(NAME_W)

	HUI:SetFont(r.ilvl, 22, true)
	r.ilvl:ClearAllPoints()
	r.ilvl:SetPoint("RIGHT", -10, 5)
	r.ilvlLbl = HUI:CreateText(r, 7, ES_DIM, true)
	r.ilvlLbl:SetPoint("TOPRIGHT", r.ilvl, "BOTTOMRIGHT", 0, -1)
	r.ilvlLbl:SetText("ILVL")
	r.bis:ClearAllPoints()
	r.bis:SetPoint("RIGHT", r.ilvl, "LEFT", -6, 0)
	for i, g in ipairs(r.gems) do
		g:ClearAllPoints()
		g:SetSize(11, 11)
		g:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -54 - (i - 1) * 13, 5)
	end
	-- El color de calidad tiñe también el degradado y el nivel
	hooksecurefunc(r.edge, "SetVertexColor", function(_, cr, cg, cb)
		r.ilvl:SetTextColor(cr, cg, cb, 1)
		if tint.SetGradient and CreateColor then
			tint:SetGradient("HORIZONTAL", CreateColor(cr, cg, cb, 0.16), CreateColor(cr, cg, cb, 0))
		else
			tint:SetVertexColor(cr, cg, cb, 0.08)
		end
	end)
	r.estelar = true
end

---------------------------------------------------------------------------
-- MINIMAL (2026-12-20): CP-1 de la propuesta «CP-1 en MINIMAL». Un solo
-- velo negro, sin marcos ni separadores; filas sin caja con el icono
-- redondeado (filo del color de calidad), espejadas hacia el modelo; nivel
-- de objeto y conjunto sobre el modelo; avisos juntos en una píldora
-- naranja; estadísticas y prioridad bajo el equipo; pie con mítica+, JcJ,
-- durabilidad y los accesos en botones redondos.
---------------------------------------------------------------------------
local MIN_CYAN = { 0.25, 0.82, 0.90, 1 }
local MIN_DIM = { 0.72, 0.76, 0.80, 1 }
local MIN_ORANGE = { 1.00, 0.54, 0.24, 1 }
local MIN_GREEN = { 0.49, 0.88, 0.63, 1 }
local MIN_DISC = AL_TEX .. "Minimal\\disc.tga"
local MIN_ROUND = AL_TEX .. "round_s_fill.tga"
local MIN_HUB_W, MIN_HUB_GAP = 52, 2

local function MinimalLayout()
	if not HUI.isMinimal then return end
	W = 1200
	HEAD_H = 64
	TOP_Y = -72
	ROW_W, ROW_H = 340, 58
	LEFT_X, MODEL_X, RIGHT_X = 16, 372, 844
	MODEL_W = 456
	NAME_W = ROW_W - 16 - 44 - 12 - 54
	STRIP_Y, STRIP_H = TOP_Y - 9 * ROW_H - 6, 54
	FOOT_Y, FOOT_H = STRIP_Y - STRIP_H - 12, 50
	HUB_Y, HUB_H = FOOT_Y, FOOT_H
	H = -FOOT_Y + FOOT_H + 14
end

-- Letra blanca con borde (MINIMAL); bold = false → la normal
local function MinFont(fs, n, bold)
	fs:SetFont(bold == false and M.font or M.fontBold, HUI:FS(n), "OUTLINE")
	fs:SetShadowColor(0, 0, 0, 0.6)
	fs:SetShadowOffset(1, -1)
	fs.huiFitBase = nil
end

-- «RING 2» → «Ring 2» (también las mayúsculas con tilde: «CÁMARA» → «Cámara»)
local function MinCase(s)
	s = tostring(s or "")
	if s ~= s:upper() then return s end
	s = s:lower():gsub("\195([\128-\158])", function(c) return "\195" .. string.char(c:byte() + 32) end)
	s = s:gsub("^%l", string.upper):gsub("^\195([\160-\190])", function(c) return "\195" .. string.char(c:byte() - 32) end)
	return s
end

-- Relleno redondeado
local function MinFill(parent, layer, sub, col, a)
	local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub or 0)
	HUI:Slice(t, "round_s_fill.tga", 8)
	t:SetVertexColor(col[1], col[2], col[3], a or col[4] or 1)
	return t
end

-- Quita fondo, borde y resalte de un marco nuestro
local function MinBare(f)
	if f.huiBg then f.huiBg:SetAlpha(0) end
	for _, l in ipairs(f.huiBorder or {}) do l:SetAlpha(0) end
	for _, t in ipairs({ f:GetRegions() }) do
		if t:IsObjectType("Texture") and t:GetDrawLayer() == "HIGHLIGHT" then t:SetAlpha(0) end
	end
end

-- Botón redondo: disco tenue con un icono (o un signo) dentro
local function MinRound(parent, size, icon, label, onClick, tip, rot)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(size, size)
	b.disc = b:CreateTexture(nil, "BACKGROUND")
	b.disc:SetTexture(MIN_DISC)
	b.disc:SetSize(size, size)
	b.disc:SetPoint("TOP")
	b.disc:SetVertexColor(1, 1, 1, 0.07)
	if icon then
		b.icon = HUI:CreateIcon(b, icon, math.floor(size * 0.5), { 1, 1, 1, 1 })
		b.icon:SetPoint("CENTER", b.disc)
		if rot then b.icon:SetRotation(rot) end
	end
	if label then
		b.text = HUI:CreateText(b, 15, C.text, true)
		MinFont(b.text, 15)
		b.text:SetPoint("CENTER", b.disc, 0, 1)
		b.text:SetText(label)
	end
	b:RegisterForClicks("LeftButtonUp")
	b:SetScript("OnClick", function(self, button) HUI:Sound("click") if onClick then onClick(self, button) end end)
	b:SetScript("OnEnter", function(self)
		self.disc:SetVertexColor(1, 1, 1, 0.16)
		if tip then
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:AddLine(tip, 1, 1, 1, true)
			GameTooltip:Show()
		end
	end)
	b:SetScript("OnLeave", function(self)
		self.disc:SetVertexColor(1, 1, 1, 0.07)
		GameTooltip_Hide()
	end)
	return b
end

-- Pestaña de texto: blanco y raya cian debajo si está elegida
local function MinTabify(b, size, onCol)
	MinBare(b)
	MinFont(b.text, size or 14)
	b.line = b:CreateTexture(nil, "ARTWORK")
	b.line:SetTexture(M.white)
	b.line:SetHeight(2)
	b.line:SetPoint("BOTTOMLEFT", 4, 0)
	b.line:SetPoint("BOTTOMRIGHT", -4, 0)
	function b:SetActive(on)
		self.active = on
		self.text:SetTextColor(unpack(on and (onCol or { 1, 1, 1, 1 }) or MIN_DIM))
		self.line:SetVertexColor(MIN_CYAN[1], MIN_CYAN[2], MIN_CYAN[3], on and 1 or 0)
	end
	b:SetActive(b.active or false)
end

-- Fila MINIMAL: sin caja; icono de 44 redondeado con el filo de su calidad;
-- nombre blanco · pista con segmentos y gemas · encantamiento o aviso; nivel
-- grande del lado del modelo con BIS / CONJUNTO encima
function CP:MinimalRow(r, ib, hl, sep)
	local R = r.side == "R"
	r:SetHeight(ROW_H - 6)
	r.edge:SetAlpha(0)
	sep:Hide()
	hl:SetAlpha(0)
	r.minHl = MinFill(r, "BACKGROUND", 1, { 1, 1, 1 }, 0.06)
	r.minHl:SetAllPoints()
	r.minHl:Hide()
	r.minFlash = MinFill(r, "BACKGROUND", 2, MIN_ORANGE, 0.22)
	r.minFlash:SetAllPoints()
	r.minFlash:Hide()

	MinBare(ib)
	ib:SetSize(44, 44)
	ib:ClearAllPoints()
	if R then ib:SetPoint("RIGHT", -8, 0) else ib:SetPoint("LEFT", 8, 0) end
	local tint = MinFill(ib, "BACKGROUND", 1, C.border, 0.22)
	tint:SetAllPoints()
	r.minTint = tint
	local ring = ib:CreateTexture(nil, "OVERLAY", nil, 1)
	ring:SetAllPoints()
	HUI:Slice(ring, "round_s_edge.tga", 8)
	ib.huiBorder = { ring } -- SetBorderColor (calidad) tiñe el filo
	r.minRing = ring
	r.icon:ClearAllPoints()
	r.icon:SetPoint("TOPLEFT", 3, -3)
	r.icon:SetPoint("BOTTOMRIGHT", -3, 3)
	local mk = ib:CreateMaskTexture()
	mk:SetTexture(MIN_ROUND, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mk:SetAllPoints(r.icon)
	r.icon:AddMaskTexture(mk)
	hooksecurefunc(r.edge, "SetVertexColor", function(_, cr, cg, cb) tint:SetVertexColor(cr, cg, cb, 0.22) end)

	MinFont(r.name, 13)
	MinFont(r.track, 11, false)
	MinFont(r.extra, 11)
	r.name:ClearAllPoints()
	r.track:ClearAllPoints()
	r.extra:ClearAllPoints()
	r.name:SetWidth(NAME_W)
	r.extra:SetWidth(NAME_W)
	if R then
		r.name:SetPoint("TOPRIGHT", ib, "TOPLEFT", -12, 1)
		r.name:SetJustifyH("RIGHT")
		r.track:SetPoint("TOPRIGHT", r.name, "BOTTOMRIGHT", 0, -2)
		r.extra:SetPoint("TOPRIGHT", r.track, "BOTTOMRIGHT", 0, -2)
		r.extra:SetJustifyH("RIGHT")
	else
		r.name:SetPoint("TOPLEFT", ib, "TOPRIGHT", 12, 1)
		r.track:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -2)
		r.extra:SetPoint("TOPLEFT", r.track, "BOTTOMLEFT", 0, -2)
	end
	for i, pip in ipairs(r.pips) do
		pip:SetSize(9, 3)
		pip:ClearAllPoints()
		if R then
			if i == 1 then pip:SetPoint("RIGHT", r.track, "LEFT", -6, 0) else pip:SetPoint("RIGHT", r.pips[i - 1], "LEFT", -2, 0) end
		else
			if i == 1 then pip:SetPoint("LEFT", r.track, "RIGHT", 6, 0) else pip:SetPoint("LEFT", r.pips[i - 1], "RIGHT", 2, 0) end
		end
	end
	for _, g in ipairs(r.gems) do
		g:SetSize(10, 10)
		local gm = r:CreateMaskTexture()
		gm:SetTexture(M.circleMask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		gm:SetAllPoints(g)
		g:AddMaskTexture(gm)
	end

	MinFont(r.ilvl, 20)
	r.ilvl:ClearAllPoints()
	r.minTag = HUI:CreateText(r, 9, MIN_CYAN, true)
	MinFont(r.minTag, 9)
	r.minTag:SetTextColor(unpack(MIN_CYAN))
	if R then
		r.ilvl:SetPoint("LEFT", 10, -5)
		r.minTag:SetPoint("BOTTOMLEFT", r.ilvl, "TOPLEFT", 0, 0)
	else
		r.ilvl:SetPoint("RIGHT", -10, -5)
		r.minTag:SetPoint("BOTTOMRIGHT", r.ilvl, "TOPRIGHT", 0, 0)
	end
	r.minimal = true
end

-- Retoques de la fila tras UpdateRowBase
function CP:MinimalPaint(r, d)
	r.bis:Hide()
	r.minTag:SetText("")
	if d.empty then
		r.name:SetTextColor(0.56, 0.60, 0.65, 1)
		r.track:SetTextColor(unpack(MIN_DIM))
		r.minTint:SetVertexColor(1, 1, 1, 0.03)
		r.minRing:SetVertexColor(1, 1, 1, 0.14)
		return
	end
	local R = r.side == "R"
	r.name:SetTextColor(1, 1, 1, 1)
	r.ilvl:SetTextColor(1, 1, 1, 1)
	r.track:SetTextColor(unpack(MIN_DIM))
	if d.rank and d.maxRank then
		r.track:SetText(string.format("%s %d/%d", MinCase(d.track or "Upgrade"), d.rank, d.maxRank))
		for i = 1, math.min(#r.pips, d.maxRank) do
			if i <= d.rank then r.pips[i]:SetVertexColor(MIN_CYAN[1], MIN_CYAN[2], MIN_CYAN[3], 1)
			else r.pips[i]:SetVertexColor(1, 1, 1, 0.16) end
		end
	else
		r.track:SetText(MinCase(SLOT_LABEL[r.slot]))
	end
	-- Tercera línea: aviso en naranja o el encantamiento en gris
	local warn = {}
	if d.missingEnchant then warn[#warn + 1] = L["Sin encantar"] end
	if (d.emptySockets or 0) > 0 then warn[#warn + 1] = L["Hueco vacío"] end
	if #warn > 0 then
		r.extra:SetText(table.concat(warn, " · "))
		r.extra:SetTextColor(unpack(MIN_ORANGE))
	elseif d.enchant then
		r.extra:SetText(d.enchant == "ENCHANTED" and L["Encantado"] or d.enchant)
		r.extra:SetTextColor(unpack(MIN_DIM))
	else
		r.extra:SetText("")
	end
	HUI:FitText(r.extra, NAME_W, 8)
	-- Gemas: puntos tras los segmentos; hueco vacío = aro naranja
	local anchor = r.track
	for i = #r.pips, 1, -1 do
		if r.pips[i]:IsShown() then anchor = r.pips[i] break end
	end
	local filled = #(d.gems or {})
	local prev = anchor
	for i, g in ipairs(r.gems) do
		if g:IsShown() then
			if i > filled then
				g:SetTexture(AL_TEX .. "port_circle.tga")
				g:SetTexCoord(0, 1, 0, 1)
				g:SetVertexColor(MIN_ORANGE[1], MIN_ORANGE[2], MIN_ORANGE[3], 1)
			else
				g:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				g:SetVertexColor(1, 1, 1, 1)
			end
			g:ClearAllPoints()
			local off = prev == anchor and 6 or 3
			if R then g:SetPoint("RIGHT", prev, "LEFT", -off, 0) else g:SetPoint("LEFT", prev, "RIGHT", off, 0) end
			prev = g
		end
	end
	local bis = r.view.mode == "player" and self.bisItems and d.itemID and self.bisItems[d.itemID]
	r.minTag:SetText(bis and "BIS" or (d.setName and L["CONJUNTO"]) or "")
end

-- Píldora de avisos sobre el modelo: «2 avisos · Ring 2 sin encantar · ...»
function CP:MinimalWarn(view)
	local p = view.minWarn
	if not p then return end
	local list = view.attention or {}
	if #list == 0 then p:Hide() return end
	local parts = { #list == 1 and L["1 aviso"] or string.format(L["%d avisos"], #list) }
	for i = 1, math.min(2, #list) do
		local a = list[i]
		parts[#parts + 1] = MinCase(SLOT_LABEL[a.slot]) .. " " .. tostring(a.why or ""):lower()
	end
	p.text:SetText(table.concat(parts, "  ·  "))
	HUI:FitText(p.text, MODEL_W - 70, 8)
	p:SetWidth(math.min(MODEL_W - 20, math.ceil(p.text:GetStringWidth()) + 42))
	p:Show()
end

-- Clic en la píldora: las piezas con aviso se encienden un momento
function CP:MinimalFlash(view)
	for _, a in ipairs(view.attention or {}) do
		local r = view.rows[a.slot]
		if r and r.minFlash then
			r.minFlash:Show()
			C_Timer.After(2.5, function() r.minFlash:Hide() end)
		end
	end
end

local function NewRow(view, parent, slot, side)
	local r = CreateFrame("Button", nil, parent)
	r:SetSize(ROW_W, ROW_H - 4)
	r.slot, r.side, r.view = slot, side, view
	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	r:RegisterForDrag("LeftButton")
	local hl = r:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(C.ink[1], C.ink[2], C.ink[3], 0.06)

	-- Filete del color de calidad y separador bajo la fila
	r.edge = r:CreateTexture(nil, "BORDER")
	r.edge:SetTexture(M.white)
	r.edge:SetWidth(2)
	r.edge:SetPoint("TOPLEFT", 0, -1)
	r.edge:SetPoint("BOTTOMLEFT", 0, 1)
	local sep = HUI:CreateLine(r)
	sep:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 6, -2)
	sep:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", 0, -2)
	sep:SetAlpha(0.6)

	local ib = CreateFrame("Frame", nil, r)
	ib:SetSize(40, 40)
	ib:SetPoint("LEFT", 6, 0)
	HUI:CreateBackground(ib, C.bgHi)
	HUI:CreateBorder(ib)
	r.iconBox = ib
	r.icon = ib:CreateTexture(nil, "ARTWORK")
	r.icon:SetPoint("TOPLEFT", 1, -1)
	r.icon:SetPoint("BOTTOMRIGHT", -1, 1)
	r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	r.dur = HUI:CreateText(ib, 8, C.accent, true)
	r.dur:SetPoint("BOTTOM", 0, 2)
	-- Resalte al encantar (objeto compatible con el hechizo en el cursor)
	r.glow = ib:CreateTexture(nil, "OVERLAY")
	r.glow:SetPoint("TOPLEFT", -2, 2)
	r.glow:SetPoint("BOTTOMRIGHT", 2, -2)
	r.glow:SetColorTexture(GREEN[1], GREEN[2], GREEN[3], 0.35)
	r.glow:Hide()
	-- Al aplicar algo (piedra, aceite, veneno, kit...): marco verde sobre toda
	-- la fila y etiqueta «APLICAR AQUÍ»; las demás filas se atenúan
	local ap = CreateFrame("Frame", nil, r)
	ap:SetAllPoints()
	ap:SetFrameLevel(r:GetFrameLevel() + 3)
	ap:EnableMouse(false)
	local apFill = ap:CreateTexture(nil, "BACKGROUND")
	apFill:SetAllPoints()
	apFill:SetColorTexture(GREEN[1], GREEN[2], GREEN[3], 0.10)
	HUI:CreateBorder(ap, GREEN)
	local tag = CreateFrame("Frame", nil, ap)
	tag:SetSize(78, 14)
	tag:SetPoint("BOTTOMRIGHT", -3, 3)
	HUI:CreateBackground(tag, GREEN)
	local tt = HUI:CreateText(tag, 8, { 0.05, 0.08, 0.05, 1 }, true)
	tt:SetShadowOffset(0, 0)
	tt:SetPoint("CENTER", 0, 0)
	tt:SetText(L["APLICAR AQUÍ"])
	ap:Hide()
	r.applyMark = ap

	-- Nivel de objeto arriba a la derecha; debajo, la marca BIS (ClassCodex)
	r.ilvl = HUI:CreateText(r, 15, C.text, true)
	r.ilvl:SetPoint("TOPRIGHT", -4, -2)
	r.bis = CreateFrame("Frame", nil, r)
	r.bis:SetSize(30, 12)
	r.bis:SetPoint("TOPRIGHT", r, "TOPRIGHT", -4, -21)
	HUI:CreateBackground(r.bis, { 1, 0.82, 0.1, 1 })
	local bt = HUI:CreateText(r.bis, 7, { 0.07, 0.07, 0.07, 1 }, true)
	bt:SetShadowOffset(0, 0)
	bt:SetPoint("CENTER", 0, 0)
	bt:SetText("BIS")
	r.bis:Hide()

	-- Nombre · pista de mejora con sus pasos · encantamiento / avisos
	r.name = HUI:CreateText(r, 11, C.text, true)
	r.name:SetPoint("TOPLEFT", ib, "TOPRIGHT", 8, 1)
	r.name:SetWidth(NAME_W)
	r.name:SetJustifyH("LEFT")
	r.track = HUI:CreateText(r, 8, C.dim, true)
	r.track:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -3)
	r.pips = {}
	for i = 1, 8 do
		local pip = r:CreateTexture(nil, "ARTWORK")
		pip:SetTexture(M.white)
		pip:SetSize(6, 4)
		if i == 1 then pip:SetPoint("LEFT", r.track, "RIGHT", 6, 0)
		else pip:SetPoint("LEFT", r.pips[i - 1], "RIGHT", 2, 0) end
		pip:Hide()
		r.pips[i] = pip
	end
	r.extra = HUI:CreateText(r, 9, GREEN)
	r.extra:SetPoint("TOPLEFT", r.track, "BOTTOMLEFT", 0, -3)
	r.extra:SetWidth(NAME_W - 30)
	r.extra:SetJustifyH("LEFT")
	-- Gemas (y huecos vacíos) abajo a la derecha
	r.gems = {}
	for i = 1, 3 do
		local g = r:CreateTexture(nil, "ARTWORK")
		g:SetSize(12, 12)
		g:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		g:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -(i - 1) * 14 - 4, 2)
		g:Hide()
		r.gems[i] = g
	end

	if HUI.isAlegre then CP:AlegreRow(r, ib, hl, sep) end
	if HUI.isEstelar then CP:EstelarRow(r, ib, hl, sep) end
	if HUI.isMinimal then CP:MinimalRow(r, ib, hl, sep) end

	r:SetScript("OnEnter", function(self) CP:RowEnter(self) end)
	r:SetScript("OnLeave", function(self) CP:RowLeave(self) end)
	r:SetScript("OnClick", function(self, button) CP:RowClick(self, button) end)
	r:SetScript("OnDragStart", function(self)
		if self.view.mode ~= "player" or InCombatLockdown() then return end
		PickupInventoryItem(self.slot)
	end)
	r:SetScript("OnReceiveDrag", function(self)
		if self.view.mode ~= "player" or InCombatLockdown() then return end
		if CursorHasItem() then PickupInventoryItem(self.slot) end
	end)

	-- Aplicar a la pieza algo que espera objetivo (kits de armadura, piedras,
	-- encantamientos...): ahí PickupInventoryItem es PROTEGIDO para addons.
	-- Capa segura: con el cursor en modo "aplicar" hace "/use <casilla>" (lo
	-- mismo que el panel de Blizzard); en cualquier otro caso no hace nada
	-- seguro y pasa el clic a la fila como siempre.
	local sec = CreateFrame("Button", nil, r, "SecureActionButtonTemplate")
	sec:SetAllPoints(r)
	sec:SetFrameLevel(r:GetFrameLevel() + 5)
	sec:RegisterForClicks("AnyUp")
	sec:RegisterForDrag("LeftButton")
	sec:SetAttribute("useOnKeyDown", false)
	sec:SetScript("PreClick", function(self)
		if InCombatLockdown() then return end
		if SpellIsTargeting and SpellIsTargeting() and r.view.mode == "player" then
			self:SetAttribute("type", "macro")
			self:SetAttribute("macrotext", "/use " .. r.slot)
		else
			self:SetAttribute("type", nil)
		end
	end)
	sec:SetScript("PostClick", function(self, button)
		if self:GetAttribute("type") then
			-- Ya lo aplicó el macro; volver a "sin acción" (que en combate un
			-- clic nunca use la pieza)
			if not InCombatLockdown() then self:SetAttribute("type", nil) end
			return
		end
		CP:RowClick(r, button)
	end)
	sec:SetScript("OnEnter", function() local f = r:GetScript("OnEnter") if f then f(r) end end)
	sec:SetScript("OnLeave", function() local f = r:GetScript("OnLeave") if f then f(r) end end)
	sec:SetScript("OnDragStart", function() local f = r:GetScript("OnDragStart") if f then f(r) end end)
	sec:SetScript("OnReceiveDrag", function() local f = r:GetScript("OnReceiveDrag") if f then f(r) end end)
	r.secure = sec
	return r
end

function CP:UpdateRow(r, d)
	self:UpdateRowBase(r, d)
	if r.bub then self:PaintBubble(r, d) end
end

function CP:UpdateRowBase(r, d)
	r.data = d
	for _, g in ipairs(r.gems) do g:Hide() end
	for _, p in ipairs(r.pips) do p:Hide() end
	r.bis:Hide()
	if d.empty then
		local _, tex = Safe(GetInventorySlotInfo, SLOT_KEY[r.slot])
		r.icon:SetTexture(tex or 134400)
		r.icon:SetDesaturated(true)
		r.icon:SetAlpha(0.35)
		SetBorderColor(r.iconBox, unpack(C.border))
		r.edge:SetVertexColor(C.border[1], C.border[2], C.border[3], 0.6)
		r.name:SetText(Cap(SLOT_LABEL[r.slot]))
		r.name:SetTextColor(unpack(C.dim))
		r.track:SetText(Cap(L["— VACÍO —"]))
		r.track:SetTextColor(unpack(C.dim))
		if r.trackChip then r.trackChip:SetAlpha(0) end
		r.ilvl:SetText("")
		r.extra:SetText("")
		r.dur:SetText("")
		if r.ilvlLbl then r.ilvlLbl:Hide() end
		if r.minimal then self:MinimalPaint(r, d) end
		return
	end
	r.icon:SetTexture(d.icon)
	r.icon:SetDesaturated(false)
	r.icon:SetAlpha(1)
	local qr, qg, qb = QualityColor(d.quality)
	SetBorderColor(r.iconBox, qr, qg, qb)
	r.edge:SetVertexColor(qr, qg, qb, 0.9)
	r.name:SetText(d.name or "...")
	r.name:SetTextColor(qr, qg, qb)
	HUI:FitText(r.name, NAME_W, 9)
	r.ilvl:SetText(d.level or "")
	if r.ilvlLbl then r.ilvlLbl:SetShown(d.level ~= nil) end

	-- Pista de mejora: HERO 3/6 ■■■□□□ (o el nombre de la casilla)
	if d.rank and d.maxRank then
		local c = TrackColor(d.track)
		if r.alegre then
			-- ALEGRE: «Héroe 3/6» en su chapita de color (sin los cuadraditos)
			r.track:SetText(string.format("%s %d/%d", tostring(d.track or "Upgrade"), d.rank, d.maxRank))
			r.track:SetTextColor(c[1], c[2], c[3])
			r.trackChip:SetAlpha(1)
			ChipColor(r.trackChip, c[1], c[2], c[3])
		elseif r.estelar then
			r.track:SetText(string.format("%s %d/%d", tostring(d.track or "Upgrade"), d.rank, d.maxRank))
			r.track:SetTextColor(c[1], c[2], c[3])
		else
		r.track:SetText(string.format("%s %d/%d", tostring(d.track or "UPGRADE"):upper(), d.rank, d.maxRank))
		r.track:SetTextColor(c[1], c[2], c[3])
		end
		for i = 1, (r.alegre and 0 or math.min(#r.pips, d.maxRank)) do
			local pip = r.pips[i]
			if i <= d.rank then pip:SetVertexColor(c[1], c[2], c[3], 1)
			elseif r.estelar then pip:SetVertexColor(1, 1, 1, 0.14)
			else pip:SetVertexColor(C.border[1], C.border[2], C.border[3], 1) end
			pip:Show()
		end
	else
		r.track:SetText(Cap(SLOT_LABEL[r.slot]))
		r.track:SetTextColor(unpack(C.dim))
		if r.trackChip then r.trackChip:SetAlpha(0) end
	end

	-- Encantamiento / avisos
	local warn = {}
	local soft = r.alegre or r.estelar
	if d.missingEnchant then warn[#warn + 1] = soft and L["¡Sin encantar!"] or L["! SIN ENCANTAR"] end
	if d.emptySockets and d.emptySockets > 0 then warn[#warn + 1] = soft and L["¡Hueco vacío!"] or L["! HUECO VACÍO"] end
	if #warn > 0 then
		r.extra:SetText(table.concat(warn, "  "))
		r.extra:SetTextColor(unpack(r.alegre and AL_CORAL or r.estelar and ES_RED or C.warn))
		if r.extraChip then r.extraChip:SetAlpha(1) end
		-- 2026-12-19 ALEGRE: aviso en píldora roja oscura con letra blanca
		-- (antes coral sobre coral, no se leía)
		if r.alegre then
			r.extra:SetTextColor(1, 1, 1, 1)
			if r.extraChip then r.extraChip:SetVertexColor(0.66, 0.20, 0.24, 0.95) end
		end
	elseif d.enchant then
		r.extra:SetText(d.enchant == "ENCHANTED" and (r.estelar and L["Encantado"] or Cap(L["ENCANTADO"])) or d.enchant)
		r.extra:SetTextColor(unpack(r.alegre and AL_MINT or r.estelar and ES_ENCH or GREEN))
		if r.extraChip then r.extraChip:SetAlpha(0) end
	else
		r.extra:SetText("")
	end
	HUI:FitText(r.extra, r.estelar and NAME_W or (NAME_W - 30), 7)

	-- Gemas (y huecos vacíos)
	local n = 0
	for _, g in ipairs(d.gems or {}) do
		n = n + 1
		if r.gems[n] then r.gems[n]:SetTexture(g.icon) r.gems[n]:SetDesaturated(false) r.gems[n]:Show() end
	end
	for _ = 1, (d.emptySockets or 0) do
		n = n + 1
		if r.gems[n] then
			r.gems[n]:SetTexture("Interface\\ItemSocketingFrame\\UI-EmptySocket-Prismatic")
			r.gems[n]:Show()
		end
	end

	-- Durabilidad baja
	if d.dur and d.durMax and d.dur / d.durMax < 0.35 then
		r.dur:SetText(math.floor(d.dur / d.durMax * 100) .. "%")
	else
		r.dur:SetText("")
	end
	if r.view.mode == "player" and self.bisItems and d.itemID and self.bisItems[d.itemID] then r.bis:Show() end
	if r.minimal then self:MinimalPaint(r, d) end
end

function CP:RowEnter(r)
	if r.minHl then r.minHl:Show() end
	GameTooltip:SetOwner(r, r.tipAnchor or (r.side == "L" and "ANCHOR_RIGHT" or "ANCHOR_LEFT"))
	local d = r.data
	if r.bub and r.hoverIcon then
		r.icon:SetAlpha(1)
		r.bub.glyph:SetAlpha(0)
		r.bub.acc:SetAlpha(0)
	end
	if not d or d.empty then
		GameTooltip:AddLine(SLOT_LABEL[r.slot], 1, 1, 1)
		if r.view.mode == "player" then GameTooltip:AddLine(L["Clic: elegir pieza de las bolsas"], 0.6, 0.6, 0.6) end
	elseif r.view.mode == "player" then
		GameTooltip:SetInventoryItem("player", r.slot)
	else
		local unit = r.view.unit
		if not (unit and UnitExists(unit) and GameTooltip:SetInventoryItem(unit, r.slot)) then
			GameTooltip:SetHyperlink(d.link)
		end
	end
	if r.view.mode == "player" and d and not d.empty then
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine(L["Clic: cambiar · Arrastrar: coger · Mayús+clic: enlazar"], 0.6, 0.6, 0.6)
		if not FOREVER then GameTooltip:AddLine(L["Mayús+clic derecho: engarzar gemas · Ctrl+clic: probador"], 0.6, 0.6, 0.6) end
	end
	GameTooltip:Show()
end

function CP:RowClick(r, button)
	local d = r.data
	local link = d and d.link
	if link and IsModifiedClick("CHATLINK") and button == "LeftButton" then
		if HandleModifiedItemClick then HandleModifiedItemClick(link) else ChatEdit_InsertLink(link) end
		return
	end
	if link and IsModifiedClick("DRESSUP") then
		if DressUpItemLink then DressUpItemLink(link) end
		return
	end
	if r.view.mode ~= "player" then return end
	if button == "RightButton" and IsShiftKeyDown() and link and SocketInventoryItem then
		SocketInventoryItem(r.slot)
		return
	end
	-- Encantando / aplicando algo desde el cursor
	if SpellIsTargeting and SpellIsTargeting() or CursorHasItem() then
		if not InCombatLockdown() then PickupInventoryItem(r.slot) end
		return
	end
	if button == "LeftButton" then self:ToggleChooser(r) end
end

---------------------------------------------------------------------------
-- Selector de pieza (bolsas → casilla)
---------------------------------------------------------------------------
function CP:Candidates(slot)
	local list = {}
	for bag = 0, 4 do
		for s = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
			local info = C_Container.GetContainerItemInfo(bag, s)
			if info and info.hyperlink then
				local _, _, _, equipLoc = C_Item.GetItemInfoInstant(info.hyperlink)
				local slots = equipLoc and EQUIP_SLOTS[equipLoc]
				local fits = false
				for _, x in ipairs(slots or {}) do if x == slot then fits = true end end
				if fits and slot == 17 and equipLoc == "INVTYPE_WEAPON" and CanDualWield and not CanDualWield() then fits = false end
				if fits then
					local usable = true
					if C_PlayerInfo and C_PlayerInfo.CanUseItem and info.itemID then
						usable = Safe(C_PlayerInfo.CanUseItem, info.itemID) ~= false
					end
					if usable then
						list[#list + 1] = { bag = bag, slot = s, link = info.hyperlink, icon = info.iconFileID,
							quality = info.quality, level = Safe(C_Item.GetDetailedItemLevelInfo, info.hyperlink) or 0 }
					end
				end
			end
		end
	end
	table.sort(list, function(a, b) return a.level > b.level end)
	return list
end

---------------------------------------------------------------------------
-- % de mejora (estilo GearMatic, implementación propia): suma de las stats
-- de la pieza × un peso. Retail: primaria de la spec = 1 y secundarias según
-- la prioridad de ClassCodex; Forever: pesos clásicos por clase.
---------------------------------------------------------------------------
local PRIMARY_KEY = { [1] = "ITEM_MOD_STRENGTH_SHORT", [2] = "ITEM_MOD_AGILITY_SHORT", [4] = "ITEM_MOD_INTELLECT_SHORT" }
local SECONDARY_KEY = { crit = "ITEM_MOD_CRIT_RATING_SHORT", haste = "ITEM_MOD_HASTE_RATING_SHORT",
	mastery = "ITEM_MOD_MASTERY_RATING_SHORT", versatility = "ITEM_MOD_VERSATILITY" }
local RANK_WEIGHT = { 0.6, 0.5, 0.42, 0.36 }
local F_PHYS = { STR = "ITEM_MOD_STRENGTH_SHORT", AGI = "ITEM_MOD_AGILITY_SHORT", STA = "ITEM_MOD_STAMINA_SHORT",
	INT = "ITEM_MOD_INTELLECT_SHORT", SPI = "ITEM_MOD_SPIRIT_SHORT", AP = "ITEM_MOD_ATTACK_POWER_SHORT",
	RAP = "ITEM_MOD_RANGED_ATTACK_POWER_SHORT", SP = "ITEM_MOD_SPELL_POWER_SHORT", HEAL = "ITEM_MOD_SPELL_HEALING_DONE_SHORT",
	CRIT = "ITEM_MOD_CRIT_RATING_SHORT", HIT = "ITEM_MOD_HIT_RATING_SHORT", DPS = "ITEM_MOD_DAMAGE_PER_SECOND_SHORT",
	ARMOR = "RESISTANCE0_NAME" }
local FOREVER_WEIGHTS = {
	WARRIOR = { STR = 1, AGI = 0.6, STA = 0.5, AP = 0.5, CRIT = 10, HIT = 10, DPS = 3, ARMOR = 0.02 },
	PALADIN = { STR = 1, AGI = 0.4, STA = 0.5, INT = 0.3, AP = 0.5, SP = 0.4, CRIT = 8, HIT = 8, DPS = 3, ARMOR = 0.02 },
	ROGUE   = { AGI = 1, STR = 0.5, STA = 0.4, AP = 0.5, CRIT = 10, HIT = 10, DPS = 3, ARMOR = 0.01 },
	HUNTER  = { AGI = 1, INT = 0.2, STA = 0.4, AP = 0.4, RAP = 0.5, CRIT = 10, HIT = 10, DPS = 2, ARMOR = 0.01 },
	MAGE    = { INT = 1, SP = 0.9, STA = 0.5, SPI = 0.3, CRIT = 10, HIT = 10, ARMOR = 0.005 },
	WARLOCK = { INT = 0.8, SP = 0.9, STA = 0.6, SPI = 0.3, CRIT = 8, HIT = 10, ARMOR = 0.005 },
	PRIEST  = { INT = 1, SP = 0.9, HEAL = 0.6, SPI = 0.6, STA = 0.4, CRIT = 8, ARMOR = 0.005 },
	DRUID   = { INT = 0.8, AGI = 0.6, STR = 0.5, SP = 0.7, HEAL = 0.5, SPI = 0.4, STA = 0.5, AP = 0.3, ARMOR = 0.01 },
	SHAMAN  = { INT = 0.8, STR = 0.5, AGI = 0.4, SP = 0.7, HEAL = 0.5, STA = 0.5, AP = 0.3, CRIT = 8, DPS = 2, ARMOR = 0.01 },
}

function CP:Weights()
	if self.weightCache then return self.weightCache end
	local w = {}
	if FOREVER then
		local _, class = UnitClass("player")
		for k, v in pairs(FOREVER_WEIGHTS[class] or FOREVER_WEIGHTS.WARRIOR) do w[F_PHYS[k]] = v end
	else
		local _, _, _, _, primary = self:SpecInfo()
		w[PRIMARY_KEY[primary] or PRIMARY_KEY[1]] = 1
		w.ITEM_MOD_STAMINA_SHORT = 0.05
		local rank = self:StatPriority()
		for stat, key in pairs(SECONDARY_KEY) do
			w[key] = rank and rank[stat] and (RANK_WEIGHT[rank[stat]] or 0.3) or 0.45
		end
	end
	self.weightCache = w
	return w
end

function CP:ItemScore(link)
	if not link then return end
	local fn = (C_Item and C_Item.GetItemStats) or GetItemStats
	local ok, stats = pcall(fn, link)
	if not ok or type(stats) ~= "table" then return end
	local w, sum = self:Weights(), 0
	for k, v in pairs(stats) do
		if w[k] and type(v) == "number" and not (issecretvalue and issecretvalue(v)) then sum = sum + v * w[k] end
	end
	return sum
end

-- "+4.2%" / "-3.0%" / "NUEVO" (casilla vacía) / nil (sin stats comparables)
function CP:UpgradeText(link, invSlot)
	local new = self:ItemScore(link)
	if not new or new <= 0 then return end
	local curLink = GetInventoryItemLink("player", invSlot)
	if not curLink then return L["NUEVO"], GREEN end
	local cur = self:ItemScore(curLink)
	if not cur or cur <= 0 then return end
	local pct = (new - cur) / cur * 100
	if math.abs(pct) < 0.05 then return "=", C.dim end
	return string.format("%+.1f%%", pct), pct > 0 and GREEN or C.accent
end

do -- la prioridad cambia con la spec / el héroe / el contexto
	local w = CreateFrame("Frame")
	HUI:SafeRegister(w, "PLAYER_SPECIALIZATION_CHANGED", "TRAIT_CONFIG_UPDATED", "PLAYER_ENTERING_WORLD")
	w:SetScript("OnEvent", function() CP.weightCache = nil end)
end

function CP:BuildChooser()
	local f = CreateFrame("Frame", "HardwareUI_CharChooser", UIParent)
	f:SetFrameStrata("DIALOG")
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	HUI:CreateBackground(f)
	HUI:CreateBorder(f)
	f.title = HUI:CreateText(f, 9, C.dim, true)
	f.title:SetPoint("TOPLEFT", 8, -7)
	f.empty = HUI:CreateText(f, 9, C.dim)
	f.empty:SetPoint("TOPLEFT", 8, -26)
	f.empty:SetText(L["NADA EN LAS BOLSAS PARA ESTA CASILLA"])
	f.rows = {}
	f:Hide()
	tinsert(UISpecialFrames, "HardwareUI_CharChooser")
	-- Clic fuera = cerrar
	f:RegisterEvent("GLOBAL_MOUSE_DOWN")
	f:SetScript("OnEvent", function(self)
		if self:IsShown() and not self:IsMouseOver() and not (self.owner and self.owner:IsMouseOver()) then self:Hide() end
	end)
	self.chooser = f
	return f
end

function CP:ToggleChooser(r)
	local f = self.chooser or self:BuildChooser()
	if f:IsShown() and f.owner == r then f:Hide() return end
	if InCombatLockdown() then HUI:Print(L["No se puede cambiar equipo en combate."]) return end
	f.owner = r
	local list = self:Candidates(r.slot)
	local cur = r.data and r.data.level
	f.title:SetText(SLOT_LABEL[r.slot] .. L["  ·  DESDE LAS BOLSAS"])
	local n = math.min(#list, 12)
	for i = 1, n do
		local e = list[i]
		local row = f.rows[i]
		if not row then
			row = CreateFrame("Button", nil, f)
			row:SetSize(300, 26)
			local hl = row:CreateTexture(nil, "HIGHLIGHT")
			hl:SetAllPoints()
			hl:SetColorTexture(C.ink[1], C.ink[2], C.ink[3], 0.08)
			row.icon = row:CreateTexture(nil, "ARTWORK")
			row.icon:SetSize(22, 22)
			row.icon:SetPoint("LEFT", 2, 0)
			row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			row.name = HUI:CreateText(row, 10, C.text, true)
			row.name:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
			row.name:SetWidth(150)
			row.name:SetJustifyH("LEFT")
			row.lvl = HUI:CreateText(row, 10, C.text, true)
			row.lvl:SetPoint("RIGHT", -36, 0)
			row.delta = HUI:CreateText(row, 9, C.dim, true)
			row.delta:SetPoint("RIGHT", -4, 0)
			row.pct = HUI:CreateText(row, 10, C.dim, true)
			row.pct:SetPoint("RIGHT", -70, 0)
			row:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:SetBagItem(self.e.bag, self.e.slot)
				GameTooltip:Show()
			end)
			row:SetScript("OnLeave", GameTooltip_Hide)
			row:SetScript("OnClick", function(self) CP:EquipFromBag(self.e, f.owner.slot) f:Hide() end)
			f.rows[i] = row
		end
		row.e = e
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", 6, -22 - (i - 1) * 27)
		row.icon:SetTexture(e.icon)
		row.name:SetText(Safe(C_Item.GetItemNameByID, e.link) or e.link:match("%[(.-)%]") or "?")
		row.name:SetTextColor(QualityColor(e.quality))
		row.lvl:SetText(e.level > 0 and e.level or "")
		if cur and e.level > 0 then
			local dlt = e.level - cur
			row.delta:SetText(dlt > 0 and ("+" .. dlt) or dlt < 0 and tostring(dlt) or "=")
			row.delta:SetTextColor(unpack(dlt > 0 and GREEN or dlt < 0 and C.accent or C.dim))
		else
			row.delta:SetText("")
		end
		local up, upColor = CP:UpgradeText(e.link, r.slot)
		row.pct:SetText(up or "")
		if up then row.pct:SetTextColor(unpack(upColor)) end
		row:Show()
	end
	for i = n + 1, #f.rows do f.rows[i]:Hide() end
	f.empty:SetShown(n == 0)
	f:SetSize(312, 28 + math.max(1, n) * 27)
	f:SetScale(self.frame and self.frame:GetEffectiveScale() / UIParent:GetEffectiveScale() or 1)
	f:ClearAllPoints()
	if r.side == "L" then
		f:SetPoint("TOPLEFT", r, "TOPRIGHT", 6, 0)
	else
		f:SetPoint("TOPRIGHT", r, "TOPLEFT", -6, 0)
	end
	f:Show()
end

function CP:EquipFromBag(e, invSlot)
	if InCombatLockdown() then HUI:Print(L["No se puede cambiar equipo en combate."]) return end
	ClearCursor()
	C_Container.PickupContainerItem(e.bag, e.slot)
	EquipCursorItem(invSlot)
	if CursorHasItem() then ClearCursor() end
end

---------------------------------------------------------------------------
-- Modelo 3D
---------------------------------------------------------------------------
local function BuildModel(view, parent, x, y, w, h)
	local box = CreateFrame("Frame", nil, parent)
	box:SetPoint("TOPLEFT", x, y)
	box:SetSize(w, h)
	local bg = HUI:CreateBackground(box, C.bgHi)
	HUI:CreateBorder(box)
	if HUI.isAlegre then for _, l in ipairs(box.huiBorder or {}) do l:SetAlpha(0) end end -- ALEGRE: escenario sin contorno
	local minimal = HUI.isMinimal
	if minimal then MinBare(box) end -- MINIMAL: el modelo sobre el velo, sin caja
	if HUI.isEstelar then
		-- ESTELAR: escenario con retícula cian (casillas de 22) y halo detrás
		local b = C.border
		local gr = box:CreateTexture(nil, "BACKGROUND", nil, 4)
		gr:SetTexture(ES_TEX .. "grid.tga", "REPEAT", "REPEAT")
		gr:SetPoint("TOPLEFT", 1, -1)
		gr:SetPoint("BOTTOMRIGHT", -1, 1)
		gr:SetTexCoord(0, (w - 2) / 22, 0, (h - 2) / 22)
		gr:SetVertexColor(b[1], b[2], b[3], 0.10)
		local halo = box:CreateTexture(nil, "BACKGROUND", nil, 5)
		halo:SetTexture(ES_TEX .. "halo.tga")
		halo:SetSize(w * 1.1, h * 0.75)
		halo:SetPoint("CENTER", 0, h * 0.12)
		halo:SetVertexColor(b[1], b[2], b[3], 0.30)
		halo:SetBlendMode("ADD")
	end
	-- DressUpModel (hereda de PlayerModel) para poder sacar las armas
	local m = CreateFrame("DressUpModel", nil, box)
	m:SetPoint("TOPLEFT", 1, -1)
	m:SetPoint("BOTTOMRIGHT", -1, 1)
	m.facing, m.zoom = 0, 0
	m:EnableMouse(true)
	m:EnableMouseWheel(true)
	m:SetScript("OnMouseDown", function(self, button)
		if button == "LeftButton" then self.dragX = GetCursorPosition() end
	end)
	m:SetScript("OnMouseUp", function(self) self.dragX = nil end)
	-- Las armas se enganchan al terminar de cargar el modelo: si se toca la
	-- funda antes (justo tras SetUnit) el cliente las deja sin dibujar
	m:SetScript("OnModelLoaded", function(self)
		if self.SetSheathed then pcall(self.SetSheathed, self, false) end
		self:SetPortraitZoom(self.zoom or 0)
		self:SetFacing(self.facing or 0)
	end)
	m:SetScript("OnUpdate", function(self)
		if self.dragX then
			local x2 = GetCursorPosition()
			self.facing = self.facing + (x2 - self.dragX) / 80
			self.dragX = x2
			self:SetFacing(self.facing)
		end
	end)
	local function Zoom(z)
		m.zoom = math.max(0, math.min(0.9, z))
		m:SetPortraitZoom(m.zoom)
	end
	local function Turn(a)
		m.facing = a
		m:SetFacing(a)
	end
	m:SetScript("OnMouseWheel", function(self, delta) Zoom(self.zoom + delta * 0.1) end)
	-- ALEGRE v3: cuatro botones anchos abajo: « Girar · Girar » · - Zoom · Zoom +
	if view.al3 then
		local defs = {
			{ "« " .. L["Girar"], function() Turn(m.facing - 0.5) end, L["Girar a la izquierda"] },
			{ L["Girar"] .. " »", function() Turn(m.facing + 0.5) end, L["Girar a la derecha"] },
			{ "- Zoom", function() Zoom(m.zoom - 0.1) end, L["Alejar"] },
			{ "Zoom +", function() Zoom(m.zoom + 0.1) end, L["Acercar"] },
		}
		local gap = 8
		local kw = math.floor((w - 24 - gap * 3) / 4)
		for i, k in ipairs(defs) do
			local b = Key(box, kw, k[1], k[2], k[3])
			b:SetHeight(30)
			b:SetPoint("BOTTOMLEFT", 12 + (i - 1) * (kw + gap), 12)
			b:SetFrameLevel(m:GetFrameLevel() + 2)
			b.text:SetFont(HUI.media.fontBold, HUI:FS(11), "")
			b.text:SetShadowOffset(0, 0)
		end
		local hint = HUI:CreateText(box, 8, AL_LABEL)
		hint:SetPoint("BOTTOM", 0, 50)
		hint:SetText(Cap(L["ARRASTRAR: GIRAR  ·  RUEDA: ZOOM"]))
	end
	-- Teclas del visor:  [<] [RESET] [>]  [-] [+]
	local keys = (view.al3 or minimal) and {} or {
		{ 26, "<", function() Turn(m.facing - 0.5) end, L["Girar a la izquierda"] },
		{ 52, "RESET", function() Turn(0) Zoom(0) end, L["Vista inicial"] },
		{ 26, ">", function() Turn(m.facing + 0.5) end, L["Girar a la derecha"] },
		{ 26, "-", function() Zoom(m.zoom - 0.1) end, L["Alejar"] },
		{ 26, "+", function() Zoom(m.zoom + 0.1) end, L["Acercar"] },
	}
	local total = -4
	for _, k in ipairs(keys) do total = total + k[1] + 4 end
	local x = -total / 2
	for _, k in ipairs(keys) do
		local b = Key(box, k[1], k[2], k[3], k[4])
		b:SetPoint("BOTTOMLEFT", box, "BOTTOM", x, 8)
		b:SetFrameLevel(m:GetFrameLevel() + 2)
		x = x + k[1] + 4
	end
	if not view.al3 and not minimal then
		local hint = HUI:CreateText(box, 7, C.dim)
		hint:SetPoint("BOTTOM", 0, 32)
		hint:SetText(L["ARRASTRAR: GIRAR  ·  RUEDA: ZOOM"])
	end
	-- MINIMAL: cámara en botones redondos, capa encima del modelo (nivel de
	-- objeto, conjunto) y la píldora de avisos
	if minimal then
		local defs = {
			{ "chevron_up", nil, function() Turn(m.facing - 0.5) end, L["Girar a la izquierda"], math.pi / 2 },
			{ "rotate_ccw", nil, function() Turn(0) Zoom(0) end, L["Vista inicial"] },
			{ "chevron_up", nil, function() Turn(m.facing + 0.5) end, L["Girar a la derecha"], -math.pi / 2 },
			{ nil, "-", function() Zoom(m.zoom - 0.1) end, L["Alejar"] },
			{ nil, "+", function() Zoom(m.zoom + 0.1) end, L["Acercar"] },
		}
		local sz, gap = 34, 6
		local x = -(#defs * sz + (#defs - 1) * gap) / 2
		for _, k in ipairs(defs) do
			local b = MinRound(box, sz, k[1], k[2], k[3], k[4], k[5])
			b:SetPoint("BOTTOMLEFT", box, "BOTTOM", x, 2)
			b:SetFrameLevel(m:GetFrameLevel() + 3)
			x = x + sz + gap
		end
		local ov = CreateFrame("Frame", nil, box)
		ov:SetAllPoints()
		ov:SetFrameLevel(m:GetFrameLevel() + 2)
		ov:EnableMouse(false)
		view.minOver = ov
		local pill = CreateFrame("Button", nil, box)
		pill:SetHeight(30)
		pill:SetPoint("BOTTOM", 0, 46)
		pill:SetFrameLevel(m:GetFrameLevel() + 3)
		local pf = MinFill(pill, "BACKGROUND", 0, MIN_ORANGE, 0.16)
		pf:SetAllPoints()
		local dot = pill:CreateTexture(nil, "ARTWORK")
		dot:SetTexture(MIN_DISC)
		dot:SetSize(8, 8)
		dot:SetPoint("LEFT", 14, 0)
		dot:SetVertexColor(unpack(MIN_ORANGE))
		pill.text = HUI:CreateText(pill, 12, C.text, true)
		MinFont(pill.text, 12)
		pill.text:SetTextColor(1, 0.70, 0.48, 1)
		pill.text:SetPoint("LEFT", dot, "RIGHT", 8, 0)
		pill:SetScript("OnClick", function() HUI:Sound("click") CP:MinimalFlash(view) end)
		pill:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			for _, a in ipairs(view.attention or {}) do
				GameTooltip:AddDoubleLine(a.name or MinCase(SLOT_LABEL[a.slot]), a.why or "", 1, 1, 1, MIN_ORANGE[1], MIN_ORANGE[2], MIN_ORANGE[3])
			end
			GameTooltip:AddLine(L["Clic: resaltar las piezas"], 0.6, 0.6, 0.6)
			GameTooltip:Show()
		end)
		pill:SetScript("OnLeave", GameTooltip_Hide)
		pill:Hide()
		view.minWarn = pill
	end
	-- Fondo del visor (FONDO: ESTRELLAS · CLASE · RAZA · PROPIO · NADA)
	view.bgTex = {}
	for i = 1, 4 do
		local t = box:CreateTexture(nil, "BACKGROUND", nil, 2)
		t:Hide()
		view.bgTex[i] = t
	end
	view.bgShade = box:CreateTexture(nil, "BACKGROUND", nil, 3)
	view.bgShade:SetPoint("TOPLEFT", 1, -1)
	view.bgShade:SetPoint("BOTTOMRIGHT", -1, 1)
	view.bgShade:SetColorTexture(0, 0, 0, 0.18)
	view.bgKey = Key(box, 104, "", function() CP:CycleBackdrop() end, L["Cambiar el fondo del visor"])
	view.bgKey:SetPoint("TOPRIGHT", -6, -6)
	view.bgKey:SetFrameLevel(m:GetFrameLevel() + 2)
	if minimal then view.bgKey:Hide() end
	view.model, view.modelBox = m, box
	return m
end

local function SetModelUnit(view, unit)
	local m = view.model
	if not m then return end
	if unit and UnitExists(unit) and (UnitIsVisible(unit) or unit == "player") then
		m:SetUnit(unit)
		m:SetPortraitZoom(m.zoom or 0)
		m:SetFacing(m.facing or 0)
		-- armas en la mano (main hand / off hand a la vista); se repite en OnModelLoaded
		if m.SetSheathed then pcall(m.SetSheathed, m, false) end
	end
end

-- Fondos del visor. ESTRELLAS = arte propio (tools/gen_backdrop.py) · CLASE =
-- fondo del probador de Blizzard por clase (si el cliente lo tiene; si no,
-- el de la raza) · RAZA = fondo clásico del probador (4 piezas) · PROPIO =
-- Media/Backgrounds/custom.tga puesto por ti · NADA = solo el color del panel
local BACKDROPS = { "SPACE", "CLASS", "RACE", "CUSTOM", "NONE" }
local BACKDROP_LABEL = { SPACE = L["ESTRELLAS"], CLASS = L["CLASE"], RACE = L["RAZA"], CUSTOM = L["PROPIO"], NONE = L["NADA"] }
local BG_PATH = [[Interface\AddOns\HardwareUI\Media\Backgrounds\]]

function CP:PaintBackdrop(view, unit)
	if not view.bgTex then return end
	if view.minOver then -- MINIMAL: sin fondo detrás del modelo
		for _, t in ipairs(view.bgTex) do t:Hide() end
		view.bgShade:Hide()
		return
	end
	local mode = Opt("backdrop", "SPACE")
	view.bgKey.text:SetText(L["FONDO"] .. ": " .. (BACKDROP_LABEL[mode] or mode))
	local box, tex = view.modelBox, view.bgTex
	for _, t in ipairs(tex) do t:Hide() t:ClearAllPoints() t:SetTexCoord(0, 1, 0, 1) end
	local w, h = box:GetWidth() - 2, box:GetHeight() - 2
	local function Full(t)
		t:SetPoint("TOPLEFT", box, "TOPLEFT", 1, -1)
		t:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -1, 1)
		t:Show()
	end
	unit = unit and UnitExists(unit) and unit or "player"
	local class = HUI:UnitClassToken(unit)
	local _, race = UnitRace(unit)
	if mode == "CLASS" then
		local atlas = class and ("dressingroom-background-" .. class:lower())
		if atlas and C_Texture and C_Texture.GetAtlasInfo and Safe(C_Texture.GetAtlasInfo, atlas) then
			tex[1]:SetAtlas(atlas)
			Full(tex[1])
		else
			mode = "RACE"
		end
	end
	if mode == "RACE" and race then
		-- 256+64 de ancho, 256+128 de alto (como el probador clásico)
		local path = "Interface\\DressUpFrame\\DressUpBackground-" .. race
		for i = 1, 4 do tex[i]:SetTexture(path .. i) tex[i]:Show() end
		tex[1]:SetPoint("TOPLEFT", box, "TOPLEFT", 1, -1)
		tex[1]:SetSize(w * 0.8, h * 2 / 3)
		tex[2]:SetPoint("TOPLEFT", tex[1], "TOPRIGHT")
		tex[2]:SetSize(w * 0.2, h * 2 / 3)
		tex[3]:SetPoint("TOPLEFT", tex[1], "BOTTOMLEFT")
		tex[3]:SetSize(w * 0.8, h / 3)
		tex[4]:SetPoint("TOPLEFT", tex[3], "TOPRIGHT")
		tex[4]:SetSize(w * 0.2, h / 3)
	elseif mode == "SPACE" then
		-- 512×1024: se recorta en alto para no deformarlo; horizonte al 70 %
		tex[1]:SetTexture(BG_PATH .. "space")
		local len = math.min(1, 0.5 * h / math.max(w, 1))
		local v0 = math.max(0, math.min(1 - len, 0.74 - 0.70 * len))
		tex[1]:SetTexCoord(0, 1, v0, v0 + len)
		Full(tex[1])
	elseif mode == "CUSTOM" then
		tex[1]:SetTexture(BG_PATH .. "custom")
		Full(tex[1])
	end
	view.bgShade:SetShown(mode ~= "NONE")
end

function CP:CycleBackdrop()
	local cur, nextKey = Opt("backdrop", "SPACE"), BACKDROPS[1]
	for i, k in ipairs(BACKDROPS) do
		if k == cur then nextKey = BACKDROPS[i % #BACKDROPS + 1] break end
	end
	HUI.db.character.backdrop = nextKey
	if self.view then self:PaintBackdrop(self.view, "player") end
	if self.iview then self:PaintBackdrop(self.iview, self.inspectUnit) end
	if nextKey == "CUSTOM" then
		HUI:Print(L["FONDO PROPIO: pon tu imagen en HardwareUI/Media/Backgrounds/custom.tga (TGA, p. ej. 512×1024) y reinicia el juego."])
	end
end

---------------------------------------------------------------------------
-- Vista de equipo (la usan CP-1 y CP-2)
---------------------------------------------------------------------------
-- Bloque con título (franja de datos y pie)
local function Block(parent, x, y, w, h, title)
	local b = CreateFrame("Frame", nil, parent)
	b:SetPoint("TOPLEFT", x, y)
	b:SetSize(w, h)
	HUI:CreateBackground(b, C.bgHi)
	HUI:CreateBorder(b)
	if title then
		b.title = HUI:CreateText(b, 8, HUI.isAlegre and AL_LABEL or C.dim, true)
		b.title:SetPoint("TOP", 0, -5)
		b.title:SetText(Cap(title))
	end
	return b
end
CP.Block = Block

-- Celda: VALOR grande y su rótulo debajo (pie: mazmorras, pvp)
local function Cell(parent, w)
	local c = CreateFrame("Frame", nil, parent)
	c:SetSize(w, 30)
	c.value = HUI:CreateText(c, 13, C.text, true)
	c.value:SetPoint("TOP", 0, 0)
	c.label = HUI:CreateText(c, 7, HUI.isAlegre and AL_LABEL or C.dim, true)
	c.label:SetPoint("TOP", c.value, "BOTTOM", 0, -2)
	c.sub = HUI:CreateText(c, 7, C.dim)
	c.sub:SetPoint("TOP", c.label, "BOTTOM", 0, -1)
	c:EnableMouse(true)
	c:SetScript("OnEnter", function(self)
		if not self.tip then return end
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		for i, line in ipairs(self.tip) do
			if i == 1 then GameTooltip:AddLine(line, 1, 1, 1) else GameTooltip:AddLine(line, 0.7, 0.7, 0.7) end
		end
		GameTooltip:Show()
	end)
	c:SetScript("OnLeave", GameTooltip_Hide)
	return c
end

function CP:CreateGearView(parent, mode)
	if HUI.isAlegre and mode == "player" then return self:CreateAl3View(parent, mode) end
	local view = { mode = mode, rows = {} }
	for i, slot in ipairs(LEFT_SLOTS) do
		local r = NewRow(view, parent, slot, "L")
		r:SetPoint("TOPLEFT", LEFT_X, TOP_Y - (i - 1) * ROW_H)
		view.rows[slot] = r
	end
	for i, slot in ipairs(RIGHT_SLOTS) do
		local r = NewRow(view, parent, slot, "R")
		r:SetPoint("TOPLEFT", RIGHT_X, TOP_Y - (i - 1) * ROW_H)
		view.rows[slot] = r
	end
	if HUI.isEstelar then
		-- ESTELAR: modelo de 400 y debajo MYTHIC+ (Retail) o A DISTANCIA y las
		-- profesiones (Forever); encantamientos, gemas, PvP... van a EXTRAS
		local modelH = FOREVER and 396 or 400
		local by = TOP_Y - modelH - 12
		if FOREVER then
			local r = NewRow(view, parent, 18, "L")
			r:SetWidth(MODEL_W)
			r:SetPoint("TOPLEFT", MODEL_X, by)
			view.rows[18] = r
			if mode == "player" then view.profs = CP:EstelarProfs(parent, MODEL_X, by - 62, MODEL_W) end
		else
			local mp = ESCard(parent, MODEL_X, by, MODEL_W, 108, L["MAZMORRAS MÍTICA+"])
			mp.score = HUI:CreateText(mp, 10, C.text, true)
			mp.score:Hide()
			mp.best = HUI:CreateText(mp, 10, C.text, true)
			mp.best:Hide()
			mp.cells = {}
			view.mplus = mp
		end
		BuildModel(view, parent, MODEL_X, TOP_Y, MODEL_W, modelH)
		return view
	end
	local modelH = #LEFT_SLOTS * ROW_H - 4
	if FOREVER then
		-- A distancia: debajo del modelo
		modelH = modelH - ROW_H
		local r = NewRow(view, parent, 18, "L")
		r:SetPoint("TOPLEFT", MODEL_X + (HUI.isMinimal and math.floor((MODEL_W - ROW_W) / 2) or 2), TOP_Y - (#LEFT_SLOTS - 1) * ROW_H)
		view.rows[18] = r
	end
	BuildModel(view, parent, MODEL_X, TOP_Y, MODEL_W, modelH)
	if HUI.isMinimal then
		self:MinimalFoot(view, parent, mode)
		return view
	end

	-- Pie: EQUIPO (encantamientos, gemas, durabilidad, set) · MÍTICA+ · PVP
	local fullW = W - 20
	local gearW = FOREVER and fullW or 250
	local gear = Block(parent, LEFT_X, FOOT_Y, gearW, FOOT_H)
	local gl = HUI:CreateText(gear, 8, C.dim, true)
	gl:SetPoint("TOPLEFT", 10, -6)
	gl:SetText(Cap(L["EQUIPO"]))
	if HUI.isAlegre then gl:SetTextColor(unpack(AL_LABEL)) end
	view.gearCells = {}
	local cw = math.floor((gearW - 12) / 4)
	for i, label in ipairs({ L["ENCANT."], L["GEMAS"], L["DURAB."], "SET" }) do
		local c = Cell(gear, cw)
		c:SetPoint("TOPLEFT", 6 + (i - 1) * cw, -17)
		c.label:SetText(Cap(label))
		if HUI.isAlegre then c.value:SetTextColor(unpack(AL_STAT[i + 2] or AL_STAT[1])) end
		view.gearCells[i] = c
	end
	if not FOREVER then
		view.mplus = Block(parent, LEFT_X + gearW + 6, FOOT_Y, fullW - gearW - 6 - 220 - 6, FOOT_H)
		local mp = view.mplus
		mp.label = HUI:CreateText(mp, 8, C.dim, true)
		mp.label:SetPoint("TOPLEFT", 10, -6)
		mp.label:SetText(Cap(L["MÍTICA+"]))
		if HUI.isAlegre then mp.label:SetTextColor(unpack(AL_LABEL)) end
		mp.score = HUI:CreateText(mp, 20, C.text, true)
		mp.score:SetPoint("TOPLEFT", 10, -17)
		mp.best = HUI:CreateText(mp, 7, C.dim, true)
		mp.best:SetPoint("TOPLEFT", mp.score, "BOTTOMLEFT", 0, -1)
		mp.cells = {}
		view.pvp = Block(parent, W - 10 - 220, FOOT_Y, 220, FOOT_H, "PVP")
		view.pvp.cells = {}
		for i, label in ipairs({ "2V2", "3V3", "SOLO" }) do
			local c = Cell(view.pvp, 70)
			c:SetPoint("TOPLEFT", (i - 1) * 72 + 3, -17)
			c.label:SetText(Cap(label))
			view.pvp.cells[i] = c
		end
	end
	return view
end

-- Abreviatura de una mazmorra: iniciales de lo que va antes de la coma
local STOP = { the = true, of = true, de = true, la = true, el = true, ["del"] = true, los = true, las = true }
local function Abbrev(name)
	name = tostring(name or ""):match("^[^,:]+") or ""
	local out = {}
	for w in name:gmatch("[^%s%-]+") do
		if not STOP[w:lower()] then out[#out + 1] = w:sub(1, 1):upper() end
	end
	if #out == 1 then return name:gsub("^[Tt]he%s+", ""):sub(1, 3):upper() end
	return table.concat(out):sub(1, 3)
end

-- Mítica+ y PvP del pie (Retail). unit = "player" o la unidad inspeccionada
function CP:UpdateFooter(view, unit)
	local mp = view.mplus
	if not mp then return end
	local summary = C_PlayerInfo and C_PlayerInfo.GetPlayerMythicPlusRatingSummary
		and Safe(C_PlayerInfo.GetPlayerMythicPlusRatingSummary, unit)
	local score = summary and summary.currentSeasonScore or 0
	mp.score:SetText(score > 0 and BreakUpLargeNumbers(math.floor(score)) or "—")
	local col = score > 0 and C_ChallengeMode and Safe(C_ChallengeMode.GetDungeonScoreRarityColor, score)
	if col then mp.score:SetTextColor(col.r, col.g, col.b) else mp.score:SetTextColor(unpack(C.text)) end
	view.mscore, view.mscoreCol = score, col
	-- Mejor llave de cada mazmorra de la temporada
	local runs = {}
	for _, r in ipairs(summary and summary.runs or {}) do
		if r.challengeModeID then runs[r.challengeModeID] = r end
	end
	local maps = C_ChallengeMode and C_ChallengeMode.GetMapTable and Safe(C_ChallengeMode.GetMapTable) or {}
	if #maps == 0 then for id in pairs(runs) do maps[#maps + 1] = id end end
	local best = 0
	local x0, avail = 110, mp:GetWidth() - 116
	local cw = math.floor(avail / math.max(1, #maps))
	local gap, cy = 0, -8
	if HUI.isEstelar then
		-- ESTELAR: casillas con borde, centradas bajo la pestaña
		gap, cy = 3, -28
		cw = math.min(40, math.floor((mp:GetWidth() - 16 - gap * (#maps - 1)) / math.max(1, #maps)))
		x0 = math.floor((mp:GetWidth() - (#maps * cw + gap * (#maps - 1))) / 2)
	end
	if mp.minimal then
		-- MINIMAL: chapitas redondeadas a la derecha de la puntuación
		gap, cy, x0 = 3, -17, 104
		cw = math.min(38, math.floor((mp:GetWidth() - x0 - gap * (#maps - 1)) / math.max(1, #maps)))
	end
	for i, id in ipairs(maps) do
		local c = mp.cells[i] or Cell(mp, 50)
		mp.cells[i] = c
		if HUI.isEstelar and not c.esBox then CP:EstelarKeyCell(c) end
		if mp.minimal and not c.minChip then CP:MinimalKeyCell(c) end
		c:SetWidth(cw)
		c:ClearAllPoints()
		c:SetPoint("TOPLEFT", x0 + (i - 1) * (cw + gap), cy)
		local name = C_ChallengeMode.GetMapUIInfo and Safe(C_ChallengeMode.GetMapUIInfo, id)
		local r = runs[id]
		local lvl = r and r.bestRunLevel or 0
		if lvl > best then best = lvl end
		c.value:SetText(lvl > 0 and ("+" .. lvl) or "—")
		local rc = r and r.mapScore and r.mapScore > 0 and C_ChallengeMode.GetSpecificDungeonOverallScoreRarityColor
			and Safe(C_ChallengeMode.GetSpecificDungeonOverallScoreRarityColor, r.mapScore)
		if rc then c.value:SetTextColor(rc.r, rc.g, rc.b)
		elseif lvl > 0 and r.finishedSuccess == false then c.value:SetTextColor(unpack(C.dim))
		else c.value:SetTextColor(unpack(HUI.isEstelar and C.accent or C.text)) end
		c.label:SetText(Abbrev(name))
		c.sub:SetText(r and r.mapScore and r.mapScore > 0 and math.floor(r.mapScore) or "")
		c.tip = { name or "?", lvl > 0 and ("+" .. lvl .. (r.finishedSuccess == false and L[" (fuera de tiempo)"] or "")) or L["Sin llaves"],
			r and r.mapScore and r.mapScore > 0 and ("SCORE " .. math.floor(r.mapScore)) or nil }
		c:Show()
	end
	for i = #maps + 1, #mp.cells do mp.cells[i]:Hide() end
	mp.best:SetText(best > 0 and (L["MEJOR +"] .. best) or "")
	view.mbest = best

	-- PvP: 2v2 · 3v3 · Solo Shuffle
	local ratings = {}
	if unit == "player" then
		ratings[1] = GetPersonalRatedInfo and Safe(GetPersonalRatedInfo, 1)
		ratings[2] = GetPersonalRatedInfo and Safe(GetPersonalRatedInfo, 2)
		ratings[3] = GetPersonalRatedInfo and Safe(GetPersonalRatedInfo, 7)
	else
		ratings[1] = GetInspectArenaData and Safe(GetInspectArenaData, 1)
		ratings[2] = GetInspectArenaData and Safe(GetInspectArenaData, 2)
		local solo = C_PaperDollInfo and C_PaperDollInfo.GetInspectRatedSoloShuffleData
			and Safe(C_PaperDollInfo.GetInspectRatedSoloShuffleData)
		ratings[3] = type(solo) == "table" and solo.rating or nil
	end
	view.pvpRatings = ratings
	for i, c in ipairs(view.pvp and view.pvp.cells or {}) do
		local v = ratings[i]
		c.value:SetText(type(v) == "number" and v > 0 and v or "—")
	end
end

-- MINIMAL: celda del pie con el rótulo arriba y el valor grande debajo
local function MinCell(parent, w, label)
	local c = Cell(parent, w)
	c:SetHeight(FOOT_H)
	c.label:ClearAllPoints()
	c.label:SetPoint("TOPLEFT", 0, -3)
	c.label:SetJustifyH("LEFT")
	MinFont(c.label, 11, false)
	c.label:SetTextColor(unpack(MIN_DIM))
	c.label:SetText(label or "")
	HUI:FitText(c.label, w - 4, 7)
	c.value:ClearAllPoints()
	c.value:SetPoint("TOPLEFT", c.label, "BOTTOMLEFT", 0, -3)
	MinFont(c.value, 20)
	c.sub:ClearAllPoints()
	c.sub:SetPoint("BOTTOMLEFT", c.value, "BOTTOMRIGHT", 4, 2)
	return c
end

-- Pie MINIMAL (sin cajas): Retail = puntuación M+ y llaves · JcJ ·
-- durabilidad; Forever = encantamientos · gemas · durabilidad · munición ·
-- puntos de talento · honor. En CP-1 los accesos van a la derecha.
function CP:MinimalFoot(view, parent, mode)
	local hubW = mode == "player" and self:MinimalHubWidth() or 0
	local fw = W - 2 * LEFT_X - (hubW > 0 and hubW + 16 or 0)
	local foot = CreateFrame("Frame", nil, parent)
	foot:SetPoint("TOPLEFT", LEFT_X, FOOT_Y)
	foot:SetSize(fw, FOOT_H)
	view.foot = foot
	local list, x0 = {}, 0
	if not FOREVER then
		local mp = CreateFrame("Frame", nil, foot)
		mp:SetPoint("TOPLEFT", 0, 0)
		mp:SetSize(math.max(220, fw - 4 * 70), FOOT_H)
		mp.label = HUI:CreateText(mp, 11, MIN_DIM)
		MinFont(mp.label, 11, false)
		mp.label:SetTextColor(unpack(MIN_DIM))
		mp.label:SetPoint("TOPLEFT", 0, -3)
		mp.label:SetText(L["Puntuación M+"])
		mp.score = HUI:CreateText(mp, 20, C.text, true)
		MinFont(mp.score, 20)
		mp.score:SetPoint("TOPLEFT", mp.label, "BOTTOMLEFT", 0, -3)
		mp.best = HUI:CreateText(mp, 9, MIN_DIM)
		mp.best:Hide()
		mp.cells = {}
		mp.minimal = true
		view.mplus = mp
		x0 = mp:GetWidth() + 12
		view.pvp = { cells = {} }
		for i, lab in ipairs({ "2v2", "3v3", "Solo" }) do
			local c = MinCell(foot, 66, string.format(L["JcJ %s"], lab))
			view.pvp.cells[i] = c
			list[#list + 1] = c
		end
	end
	view.gearCells = {}
	local show = FOREVER and { true, true, true, false } or { false, false, true, false }
	for i, lab in ipairs({ L["Encantamientos"], L["Gemas"], L["Durabilidad"], "SET" }) do
		local c = MinCell(foot, 84, lab)
		view.gearCells[i] = c
		if show[i] then list[#list + 1] = c else c:Hide() end
	end
	if FOREVER and mode == "player" then
		view.minExtra = {}
		for i, lab in ipairs({ L["Munición"], L["Puntos de talento"], L["Honor"] }) do
			local c = MinCell(foot, 84, lab)
			view.minExtra[i] = c
			list[#list + 1] = c
		end
	end
	local step = math.min(110, math.floor((fw - x0) / math.max(1, #list)))
	for i, c in ipairs(list) do
		c:SetWidth(step - 4)
		HUI:FitText(c.label, step - 8, 7)
		c:SetPoint("TOPLEFT", x0 + (i - 1) * step, 0)
	end
end

-- Llave de mítica+ en chapita: «+12» y la abreviatura debajo
function CP:MinimalKeyCell(c)
	c.minChip = MinFill(c, "BACKGROUND", 0, { 1, 1, 1 }, 0.07)
	c.minChip:SetPoint("TOPLEFT", 0, 0)
	c.minChip:SetPoint("TOPRIGHT", 0, 0)
	c.minChip:SetHeight(20)
	c.value:ClearAllPoints()
	c.value:SetPoint("CENTER", c.minChip, 0, 0)
	MinFont(c.value, 12)
	c.label:ClearAllPoints()
	c.label:SetPoint("TOP", c.minChip, "BOTTOM", 0, -2)
	MinFont(c.label, 8, false)
	c.label:SetTextColor(unpack(MIN_DIM))
	c.sub:Hide()
end

-- Forever: munición, puntos de talento sin gastar y honor
function CP:MinimalExtras(view)
	local e = view.minExtra
	local slot = Safe(GetInventorySlotInfo, "AmmoSlot")
	local ammo = slot and Safe(GetInventoryItemCount, "player", slot)
	e[1].value:SetText(type(ammo) == "number" and ammo > 0 and BreakUpLargeNumbers(ammo) or "—")
	local tp = UnitCharacterPoints and Safe(UnitCharacterPoints, "player")
	e[2].value:SetText(type(tp) == "number" and tostring(tp) or "—")
	e[2].value:SetTextColor(unpack(type(tp) == "number" and tp > 0 and MIN_GREEN or C.text))
	local honor
	if C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo then
		local ci = Safe(C_CurrencyInfo.GetCurrencyInfo, 1901)
		honor = type(ci) == "table" and ci.quantity or nil
	end
	if not honor and GetHonorCurrency then honor = Safe(GetHonorCurrency) end
	e[3].value:SetText(type(honor) == "number" and BreakUpLargeNumbers(honor) or "—")
end

-- links: { [slot] = enlace } para inspección; nil = equipo del jugador
function CP:UpdateGearView(view, unit, links)
	view.unit = unit
	local ench, enchMax, gems, gemsMax, dur, durMax = 0, 0, 0, 0, 0, 0
	local sets = {}
	local attention, upg, sockets = {}, 0, 0
	for slot, r in pairs(view.rows) do
		local d = self:ReadSlot(unit, slot, links and links[slot])
		self:UpdateRow(r, d)
		if not d.empty then
			-- Piezas que piden atención (cabecera de ESTELAR y EXTRAS)
			local why = {}
			if d.missingEnchant then why[#why + 1] = L["Sin encantar"] end
			if (d.emptySockets or 0) > 0 then why[#why + 1] = L["Hueco vacío"] end
			if d.dur and d.durMax and d.durMax > 0 and d.dur / d.durMax < 0.35 then why[#why + 1] = L["Durabilidad baja"] end
			if #why > 0 then attention[#attention + 1] = { slot = slot, name = d.name, quality = d.quality, why = table.concat(why, " · ") } end
			if d.rank and d.maxRank and d.rank < d.maxRank then upg = upg + 1 end
			sockets = sockets + (d.emptySockets or 0)
			if d.enchantable then
				enchMax = enchMax + 1
				if not d.missingEnchant then ench = ench + 1 end
			end
			gems = gems + #(d.gems or {})
			gemsMax = gemsMax + #(d.gems or {}) + (d.emptySockets or 0)
			if d.dur then dur, durMax = dur + d.dur, durMax + d.durMax end
			if d.setName then
				local s = sets[d.setName]
				if not s or d.setHave > s.have then sets[d.setName] = { have = d.setHave, total = d.setTotal } end
			end
		end
	end
	-- El set con más piezas puestas (franja: TIER SET)
	view.tier = nil
	for _, st in pairs(sets) do
		if not view.tier or st.have > view.tier.have then view.tier = st end
	end
	-- Pie EQUIPO: verde = completo, ámbar = falta algo, rojo = durabilidad baja
	local OK, WARN, BAD = GREEN, { 1, 0.70, 0.15, 1 }, { 1, 0.17, 0.10, 1 }
	local function Put(c, text, col)
		c.value:SetText(text)
		c.value:SetTextColor(unpack(col or C.text))
	end
	table.sort(attention, function(a, b) return a.slot < b.slot end)
	view.attention = attention
	view.summary = { ench = ench, enchMax = enchMax, gems = gems, gemsMax = gemsMax, dur = dur, durMax = durMax,
		upgradeable = upg, sockets = sockets }
	if view.minWarn then self:MinimalWarn(view) end
	local gc = view.gearCells
	if view.al3 then self:UpdateAl3Info(view) end
	if not gc then
		self:UpdateFooter(view, unit)
		SetModelUnit(view, unit)
		self:PaintBackdrop(view, unit)
		return
	end
	if enchMax > 0 then Put(gc[1], ench .. "/" .. enchMax, ench < enchMax and WARN or OK) else Put(gc[1], "—", C.dim) end
	if gemsMax > 0 then Put(gc[2], gems .. "/" .. gemsMax, gems < gemsMax and WARN or OK) else Put(gc[2], "—", C.dim) end
	if durMax > 0 then
		local pct = math.floor(dur / durMax * 100 + 0.5)
		Put(gc[3], pct .. "%", pct < 35 and BAD or pct < 70 and WARN or C.text)
	else
		Put(gc[3], "—", C.dim)
	end
	if view.tier then Put(gc[4], view.tier.have .. "/" .. view.tier.total, C.text) else Put(gc[4], "—", C.dim) end
	self:UpdateFooter(view, unit)
	if view.minExtra then self:MinimalExtras(view) end
	SetModelUnit(view, unit)
	self:PaintBackdrop(view, unit)
end

---------------------------------------------------------------------------
-- Estadísticas (columna derecha de CP-1)
---------------------------------------------------------------------------
local function Num(fn, ...)
	local v = Safe(fn, ...)
	return type(v) == "number" and v or nil
end

local SPEC_SLUG = {
	[62] = "arcane", [63] = "fire", [64] = "frost", [65] = "holy", [66] = "protection", [70] = "retribution",
	[71] = "arms", [72] = "fury", [73] = "protection", [102] = "balance", [103] = "feral", [104] = "guardian",
	[105] = "restoration", [250] = "blood", [251] = "frost", [252] = "unholy", [253] = "beast-mastery",
	[254] = "marksmanship", [255] = "survival", [256] = "discipline", [257] = "holy", [258] = "shadow",
	[259] = "assassination", [260] = "outlaw", [261] = "subtlety", [262] = "elemental", [263] = "enhancement",
	[264] = "restoration", [265] = "affliction", [266] = "demonology", [267] = "destruction",
	[268] = "brewmaster", [269] = "windwalker", [270] = "mistweaver", [577] = "havoc", [581] = "vengeance",
	[1480] = "devourer", [1467] = "devastation", [1468] = "preservation", [1473] = "augmentation",
}

function CP:SpecInfo()
	if FOREVER then return end
	local idx = Num(C_SpecializationInfo and C_SpecializationInfo.GetSpecialization or GetSpecialization)
	if not idx then return end
	local id, name, _, icon, role, primary = Safe(C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo
		or GetSpecializationInfo, idx)
	return id, name, icon, role, primary
end

-- Datos de ClassCodex para la especialización actual (o nil)
-- Datos de ClassCodex para la especialización actual. Primero la fuente
-- elegida en CODEX (Icy Veins / u.gg) y, si no tiene esa spec, la otra.
function CP:CodexData(want, exact)
	if FOREVER or type(ClassCodexSource) ~= "table" then return end
	local id = self:SpecInfo()
	local slug = id and SPEC_SLUG[id]
	local _, class = UnitClass("player")
	if not slug then return end
	local first = want or Opt("codexSrc", "icyveins")
	local list = exact and { first } or { first, first == "ugg" and "icyveins" or "ugg" }
	for _, src in ipairs(list) do
		local s = ClassCodexSource[src]
		local d = s and s.data and s.data[class] and s.data[class][slug]
		if d then return d, src end
	end
end

-- Héroe activo → clave de ClassCodex ("pack-leader") y su nombre en inglés.
-- Se deduce del atlas del icono, así no depende del idioma del cliente.
function CP:HeroSlug()
	if FOREVER or not (C_ClassTalents and C_ClassTalents.GetActiveHeroTalentSpec and C_Traits) then return end
	local id = Safe(C_ClassTalents.GetActiveHeroTalentSpec)
	if not id or id == 0 then return end
	local info = Safe(C_Traits.GetSubTreeInfo, Safe(C_ClassTalents.GetActiveConfigID), id) or Safe(C_Traits.GetSubTreeInfo, id)
	if not info then return end
	local suffix = info.iconAtlas and info.iconAtlas:match("talents%-heroclass%-[^%-]+%-(.+)$")
	if suffix == "felscarred2" then suffix = "voidscarred" end
	local norm = suffix or tostring(info.name or ""):lower():gsub("[^%a]", "")
	for _, src in pairs(type(ClassCodexSource) == "table" and ClassCodexSource or {}) do
		local names = type(src) == "table" and src.reference and src.reference.heroNames
		for slug, name in pairs(names or {}) do
			if slug:gsub("[^%a]", "") == norm then return slug, name end
		end
	end
	return norm, info.name
end

-- Contexto de las recomendaciones: elegido o, en AUTO, según dónde estás
CP.CTX_LABEL = { all = "GENERAL", mplus = L["MÍTICA+"], raid = L["BANDA"], pvp = "PVP", delve = L["PROFUNDIDADES"],
	leveling = L["SUBIR NIVEL"] }
function CP:CodexContext()
	local c = Opt("codexCtx", "auto")
	if c ~= "auto" then return c, false end
	local _, t = IsInInstance()
	if t == "raid" then return "raid", true end
	if t == "party" then return "mplus", true end
	if t == "arena" or t == "pvp" then return "pvp", true end
	if t == "scenario" and C_PartyInfo and C_PartyInfo.IsDelveInProgress and Safe(C_PartyInfo.IsDelveInProgress) then
		return "delve", true
	end
	return "all", true
end

-- tbl = { [héroe | "all"] = { [contexto] = valor } } → valor, héroe, contexto
-- (con respaldos: tu héroe → "all"; tu contexto → parecido → "all" → el primero)
function CP:Pick(tbl, ctx)
	if type(tbl) ~= "table" then return end
	local hero = self:HeroSlug()
	local heroes = {}
	if hero then heroes[#heroes + 1] = hero end
	heroes[#heroes + 1] = "all"
	local ctxs = { ctx }
	if ctx == "delve" then ctxs[#ctxs + 1] = "mplus" end
	if ctx == "pvp" then ctxs[#ctxs + 1] = "pvp:shuffle" end
	ctxs[#ctxs + 1] = "all"
	for _, c in ipairs(ctxs) do
		for _, h in ipairs(heroes) do
			local b = tbl[h]
			if type(b) == "table" and b[c] ~= nil then return b[c], h, c end
		end
	end
	for _, h in ipairs(heroes) do
		local b = tbl[h]
		if type(b) == "table" then
			for c, v in pairs(b) do return v, h, c end
		end
	end
end

-- Prioridad de secundarias → { crit = 1, haste = 2, ... }, tiers
function CP:StatPriority()
	local d = self:CodexData()
	local p = d and self:Pick(d.statPriority, (self:CodexContext()))
	local tiers = type(p) == "table" and p.secondary
	if type(tiers) ~= "table" then
		-- La otra fuente puede tenerla (u.gg casi siempre)
		local d2 = self:CodexData(Opt("codexSrc", "icyveins") == "ugg" and "icyveins" or "ugg", true)
		p = d2 and self:Pick(d2.statPriority, (self:CodexContext()))
		tiers = type(p) == "table" and p.secondary
	end
	if type(tiers) ~= "table" then return end
	local rank, n = {}, 0
	for _, tier in ipairs(tiers) do
		n = n + 1
		for _, e in ipairs(type(tier) == "table" and tier or { tier }) do
			local key = type(e) == "table" and e.stat or e
			if type(key) == "string" and not rank[key] then rank[key] = n end
		end
	end
	return rank, tiers
end

-- Lista de estadísticas a mostrar: { label, valor, extra, barra(0-1), clave }
function CP:CollectStats()
	local out = {}
	local function add(section, label, value, extra, bar, key)
		out[#out + 1] = { section = section, label = label, value = value, extra = extra, bar = bar, key = key }
	end
	local function pct(v) return v and string.format("%.1f%%", v) or "--" end
	local function rating(cr) local v = cr and Num(GetCombatRating, cr) return v and BreakUpLargeNumbers(v) or nil end
	local statNames = { "STR", "AGI", "STA", "INT", "SPI" }
	if FOREVER then
		for i = 1, 5 do
			local _, eff = Safe(UnitStat, "player", i)
			if eff then add(L["ATRIBUTOS"], statNames[i], BreakUpLargeNumbers(eff)) end
		end
		local _, armor = Safe(UnitArmor, "player")
		if armor then add(L["DEFENSA"], "ARMOR", BreakUpLargeNumbers(armor)) end
		local dodge, parry, block = Num(GetDodgeChance), Num(GetParryChance), Num(GetBlockChance)
		if dodge and dodge > 0 then add(L["DEFENSA"], "DODGE", pct(dodge)) end
		if parry and parry > 0 then add(L["DEFENSA"], "PARRY", pct(parry)) end
		if block and block > 0 then add(L["DEFENSA"], "BLOCK", pct(block)) end
		local base, pos, neg = Safe(UnitAttackPower, "player")
		if base then add(L["ATAQUE"], "ATTACK POWER", BreakUpLargeNumbers(base + (pos or 0) + (neg or 0))) end
		local rb, rp, rn = Safe(UnitRangedAttackPower, "player")
		if rb and rb > 0 then add(L["ATAQUE"], "RANGED AP", BreakUpLargeNumbers(rb + (rp or 0) + (rn or 0))) end
		local crit = Num(GetCritChance)
		if crit then add(L["ATAQUE"], "CRIT", pct(crit)) end
		local rcrit = Num(GetRangedCritChance)
		if rcrit and rcrit > 0 then add(L["ATAQUE"], "RANGED CRIT", pct(rcrit)) end
		local hit = Num(GetHitModifier)
		if hit and hit > 0 then add(L["ATAQUE"], "HIT", pct(hit)) end
		local sp = Num(GetSpellBonusDamage, 2)
		if sp and sp > 0 then add(L["HECHIZOS"], "SPELL POWER", BreakUpLargeNumbers(sp)) end
		local scrit = Num(GetSpellCritChance, 2)
		if scrit and scrit > 0 then add(L["HECHIZOS"], "SPELL CRIT", pct(scrit)) end
		return out
	end

	local _, _, _, _, primary = self:SpecInfo()
	primary = (primary == 1 or primary == 2 or primary == 4) and primary or 1
	local _, eff = Safe(UnitStat, "player", primary)
	add(L["ATRIBUTOS"], statNames[primary], eff and BreakUpLargeNumbers(eff) or "--")
	local _, sta = Safe(UnitStat, "player", 3)
	add(L["ATRIBUTOS"], "STAMINA", sta and BreakUpLargeNumbers(sta) or "--")
	local _, armor = Safe(UnitArmor, "player")
	add(L["ATRIBUTOS"], "ARMOR", armor and BreakUpLargeNumbers(armor) or "--")

	local crit = math.max(Num(GetCritChance) or 0, Num(GetRangedCritChance) or 0, Num(GetSpellCritChance, 2) or 0)
	local vers = Num(GetCombatRatingBonus, CR_VERSATILITY_DAMAGE_DONE or 29)
	local versB = Num(GetVersatilityBonus, CR_VERSATILITY_DAMAGE_DONE or 29)
	local secs = {
		{ "crit", "CRIT", crit, CR_CRIT_MELEE },
		{ "haste", "HASTE", Num(GetHaste), CR_HASTE_MELEE },
		{ "mastery", "MASTERY", Num(GetMasteryEffect), CR_MASTERY },
		{ "versatility", "VERSATILITY", vers and versB and vers + versB or vers, CR_VERSATILITY_DAMAGE_DONE },
	}
	local prio = self:StatPriority()
	if prio then table.sort(secs, function(a, b) return (prio[a[1]] or 9) < (prio[b[1]] or 9) end) end
	for _, s in ipairs(secs) do
		add(L["SECUNDARIAS"], s[2], pct(s[3]), rating(s[4]), s[3] and math.min(1, s[3] / 50) or 0, prio and prio[s[1]])
	end
	local leech, avoid, speed = Num(GetLifesteal), Num(GetAvoidance), Num(GetSpeed)
	if leech and leech > 0 then add(L["TERCIARIAS"], "LEECH", pct(leech)) end
	if avoid and avoid > 0 then add(L["TERCIARIAS"], "AVOIDANCE", pct(avoid)) end
	if speed and speed > 0 then add(L["TERCIARIAS"], "SPEED", pct(speed)) end
	return out
end

-- Franja de datos:  ITEM LEVEL │ TIER SET │ STAT PRIORITY │ INT  CRIT  HASTE ...
-- (también la usa CP-2 con sus propios bloques a la derecha)
local function Divider(parent, x)
	local d = HUI:CreateLine(parent, nil, true)
	d:SetPoint("TOPLEFT", x, -8)
	d:SetPoint("BOTTOMLEFT", x, 8)
	if HUI.isMinimal then d:SetAlpha(0) end -- MINIMAL: sin separadores
	return d
end

function CP:BuildStrip(parent)
	local s = Block(parent, LEFT_X, STRIP_Y, W - 20, STRIP_H)
	if HUI.isMinimal then
		s:SetWidth(W - 2 * LEFT_X)
		MinBare(s)
	end
	local l = HUI:CreateText(s, 8, C.dim, true)
	l:SetPoint("TOPLEFT", 10, -7)
	l:SetText("ITEM LEVEL")
	s.ilvl = HUI:CreateText(s, 22, C.text, true)
	s.ilvl:SetPoint("TOPLEFT", 10, -18)
	s.ilvlMax = HUI:CreateText(s, 9, C.dim, true)
	s.ilvlMax:SetPoint("BOTTOMLEFT", s.ilvl, "BOTTOMRIGHT", 5, 3)
	Divider(s, 150)
	local t = HUI:CreateText(s, 8, C.dim, true)
	t:SetPoint("TOPLEFT", 162, -7)
	t:SetText("TIER SET")
	s.tier = HUI:CreateText(s, 16, C.text, true)
	s.tier:SetPoint("TOPLEFT", 162, -18)
	s.tierPips = {}
	for i = 1, 8 do
		local pip = s:CreateTexture(nil, "ARTWORK")
		pip:SetTexture(M.white)
		pip:SetSize(9, 5)
		pip:SetPoint("TOPLEFT", 162 + (i - 1) * 11, -39)
		s.tierPips[i] = pip
	end
	local d2 = Divider(s, 270)
	if HUI.isAlegre then
		-- ALEGRE: una tarjeta por dato (sin el bloque ni los separadores)
		if s.huiBg then s.huiBg:Hide() end
		for _, b in ipairs(s.huiBorder or {}) do b:SetAlpha(0) end
		d2:Hide()
		for _, r in ipairs({ s:GetRegions() }) do
			if r ~= s.huiBg and r:IsObjectType("Texture") and r:GetWidth() <= 2 then r:Hide() end
		end
		local function Card(x, w)
			local t = s:CreateTexture(nil, "BACKGROUND")
			HUI:Slice(t, "round_fill.tga", 16)
			t:SetVertexColor(C.bgHi[1], C.bgHi[2], C.bgHi[3], 1)
			t:SetPoint("TOPLEFT", x, 0)
			t:SetSize(w, STRIP_H)
			return t
		end
		Card(0, 142)
		Card(150, 112)
		s.statCard = Card(270, W - 20 - 270)
		l:SetText(Cap("ITEM LEVEL"))
		t:SetText(Cap("TIER SET"))
		l:SetTextColor(unpack(AL_LABEL))
		t:SetTextColor(unpack(AL_LABEL))
		for i, pip in ipairs(s.tierPips) do
			pip:SetTexture(AL_TEX .. "Alegre\\bubble.tga")
			pip:SetSize(10, 10)
			pip:ClearAllPoints()
			pip:SetPoint("LEFT", s.tier, "RIGHT", 6 + (i - 1) * 13, 0)
		end
	end
	return s
end

-- Puntos del set (have/total; el tier de Retail se cuenta sobre 5)
function CP:PaintTier(s, tier)
	local have, total = tier and tier.have or 0, tier and tier.total or 5
	if s.minimal then
		-- MINIMAL: «Conjunto 4 / 5» y una píldora por pieza, arriba a la derecha del modelo
		s.tier:SetText(tier and string.format(L["Conjunto %d / %d"], have, total) or "")
		for i, pip in ipairs(s.tierPips) do
			local on = tier ~= nil and i <= total
			pip:SetShown(on)
			if on then
				pip:ClearAllPoints()
				pip:SetPoint("TOPRIGHT", s.tier, "BOTTOMRIGHT", -(total - i) * 20, -6)
				if i <= have then pip:SetVertexColor(MIN_CYAN[1], MIN_CYAN[2], MIN_CYAN[3], 1)
				else pip:SetVertexColor(1, 1, 1, 0.18) end
			end
		end
		return
	end
	s.tier:SetText(tier and (have .. "/" .. total) or "—")
	local acc = HUI.isAlegre and AL_VIOLET or C.accent
	s.tier:SetTextColor(unpack(tier and (HUI.isAlegre or have >= math.min(4, total)) and acc or C.text))
	for i, pip in ipairs(s.tierPips) do
		pip:SetShown(i <= total)
		local c = i <= have and acc or (HUI.isAlegre and { 0.22, 0.23, 0.32 } or C.border)
		pip:SetVertexColor(c[1], c[2], c[3], 1)
	end
end

local STAT_SHORT = { crit = "CRIT", haste = "HASTE", mastery = "MAST", versatility = "VERS" }

function CP:BuildStats(parent)
	if HUI.isEstelar then
		self.band = self:EstelarBand(parent, "player")
		return
	end
	local s = self:BuildStrip(parent)
	self.strip = s
	-- Prioridad de stats (ClassCodex) con su contexto: AUTO · M+ · RAID · PVP
	local pb = CreateFrame("Frame", nil, s)
	pb:SetPoint("TOPLEFT", 270, 0)
	pb:SetSize(250, STRIP_H)
	s.prio = pb
	local pl = HUI:CreateText(pb, 8, C.dim, true)
	pl:SetPoint("TOPLEFT", 12, -7)
	pl:SetText(Cap("STAT PRIORITY"))
	if HUI.isAlegre then
		pl:SetTextColor(unpack(AL_LABEL))
		local t = pb:CreateTexture(nil, "BACKGROUND")
		HUI:Slice(t, "round_fill.tga", 16)
		t:SetVertexColor(C.bgHi[1], C.bgHi[2], C.bgHi[3], 1)
		t:SetPoint("TOPLEFT", 8, 0)
		t:SetPoint("BOTTOMRIGHT", -8, 0)
	end
	pb.keys = {}
	local x = -6
	for i = 4, 1, -1 do
		local def = ({ { "auto", "AUTO" }, { "mplus", "M+" }, { "raid", "RAID" }, { "pvp", "PVP" } })[i]
		local w = def[1] == "auto" and 38 or (def[1] == "raid" and 36 or 28)
		local b = Key(pb, w, def[2], function()
			HUI.db.character.codexCtx = def[1]
			CP:Refresh()
		end)
		b:SetHeight(16)
		b:SetPoint("TOPRIGHT", x, -4)
		x = x - w - 3
		pb.keys[def[1]] = b
	end
	pb.text = HUI:CreateText(pb, 11, C.text, true)
	pb.text:SetPoint("TOPLEFT", 12, -24)
	pb.text:SetWidth(230)
	pb.text:SetJustifyH("LEFT")
	pb.src = HUI:CreateText(pb, 7, C.dim)
	pb.src:SetPoint("TOPLEFT", pb.text, "BOTTOMLEFT", 0, -2)
	pb.div = Divider(s, 520)
	if HUI.isAlegre then pb.div:SetAlpha(0) end
	s.cells = {}
	if HUI.isMinimal then self:MinimalStrip(s, pl) end
	-- Pasar el ratón por las stats: la lista completa
	s:EnableMouse(true)
	s:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
		local section
		for _, st in ipairs(CP:CollectStats()) do
			if st.section ~= section then
				section = st.section
				GameTooltip:AddLine(section, C.accent[1], C.accent[2], C.accent[3])
			end
			GameTooltip:AddDoubleLine(st.label .. (st.extra and ("  |cff888888" .. st.extra .. "|r") or ""), st.value or "--",
				0.8, 0.8, 0.8, 1, 1, 1)
		end
		GameTooltip:Show()
	end)
	s:SetScript("OnLeave", GameTooltip_Hide)
end

-- MINIMAL: la franja va bajo el equipo, sin caja; el nivel de objeto y el
-- conjunto pasan a la capa del modelo (arriba a la izq. / der.) y la
-- prioridad queda a la derecha con sus contextos como pestañas de texto
function CP:MinimalStrip(s, pl)
	local ov = self.view and self.view.minOver
	if not ov then return end
	for _, r in ipairs({ s:GetRegions() }) do r:Hide() end
	s.ilvl = HUI:CreateText(ov, 46, MIN_CYAN, true)
	MinFont(s.ilvl, 46)
	s.ilvl:SetPoint("TOPLEFT", 8, -2)
	local lbl = HUI:CreateText(ov, 12, MIN_DIM)
	MinFont(lbl, 12, false)
	lbl:SetTextColor(unpack(MIN_DIM))
	lbl:SetPoint("TOPLEFT", s.ilvl, "BOTTOMLEFT", 2, 0)
	lbl:SetText(L["nivel de objeto"])
	s.ilvlMax = HUI:CreateText(ov, 12, MIN_GREEN, true)
	MinFont(s.ilvlMax, 12)
	s.ilvlMax:SetTextColor(unpack(MIN_GREEN))
	s.ilvlMax:SetPoint("TOPLEFT", lbl, "BOTTOMLEFT", 0, -2)
	s.tier = HUI:CreateText(ov, 12, MIN_DIM)
	MinFont(s.tier, 12, false)
	s.tier:SetTextColor(unpack(MIN_DIM))
	s.tier:SetPoint("TOPRIGHT", -8, -8)
	s.tierPips = {}
	for i = 1, 8 do
		local pip = ov:CreateTexture(nil, "ARTWORK")
		pip:SetTexture(M.white)
		pip:SetSize(16, 5)
		pip:Hide()
		s.tierPips[i] = pip
	end
	local pb = s.prio
	pb:ClearAllPoints()
	pb:SetPoint("TOPRIGHT", s, "TOPRIGHT", 0, 0)
	pb:SetSize(440, STRIP_H)
	MinFont(pl, 11, false)
	pl:SetTextColor(unpack(MIN_DIM))
	pl:ClearAllPoints()
	pl:SetPoint("TOPLEFT", 8, -5)
	pl:SetText(L["Prioridad"])
	local prev
	for _, def in ipairs({ { "auto", "Auto" }, { "mplus", "M+" }, { "raid", L["Bandas"] }, { "pvp", L["JcJ"] } }) do
		local b = pb.keys[def[1]]
		if b then
			MinTabify(b, 11, MIN_CYAN)
			b.text:SetText(def[2])
			b:SetSize(math.ceil(b.text:GetStringWidth()) + 12, 17)
			b:ClearAllPoints()
			if prev then b:SetPoint("LEFT", prev, "RIGHT", 4, 0) else b:SetPoint("LEFT", pl, "RIGHT", 8, 0) end
			prev = b
		end
	end
	MinFont(pb.text, 14)
	pb.text:ClearAllPoints()
	pb.text:SetPoint("TOPLEFT", 8, -24)
	pb.text:SetWidth(424)
	MinFont(pb.src, 9, false)
	pb.src:SetTextColor(unpack(MIN_DIM))
	s.minimal = true
end

-- Celda de stat: rótulo (con su puesto en la prioridad), valor y barra
local function StatCell(parent)
	local c = CreateFrame("Frame", nil, parent)
	c:SetSize(90, STRIP_H)
	c.label = HUI:CreateText(c, 8, C.dim, true)
	c.label:SetPoint("TOPLEFT", 8, -7)
	c.value = HUI:CreateText(c, 16, C.text, true)
	c.value:SetPoint("TOPLEFT", 8, -18)
	c.extra = HUI:CreateText(c, 7, C.dim)
	c.extra:SetPoint("BOTTOMLEFT", c.value, "BOTTOMRIGHT", 4, 2)
	c.bar = c:CreateTexture(nil, "ARTWORK")
	c.bar:SetTexture(M.white)
	c.bar:SetHeight(2)
	c.bar:SetPoint("BOTTOMLEFT", 8, 7)
	c.barBg = c:CreateTexture(nil, "BACKGROUND")
	c.barBg:SetTexture(M.white)
	c.barBg:SetVertexColor(unpack(C.border))
	c.barBg:SetHeight(2)
	c.barBg:SetPoint("BOTTOMLEFT", 8, 7)
	c.barBg:SetPoint("BOTTOMRIGHT", -8, 7)
	if HUI.isAlegre then
		c.label:SetTextColor(unpack(AL_LABEL))
		c.bar:SetAlpha(0)
		c.barBg:SetAlpha(0)
	end
	if HUI.isMinimal then
		-- MINIMAL: rótulo gris, número grande y barra fina de 3 px
		MinFont(c.label, 11, false)
		c.label:SetTextColor(unpack(MIN_DIM))
		c.label:ClearAllPoints()
		c.label:SetPoint("TOPLEFT", 0, -5)
		MinFont(c.value, 22)
		c.value:ClearAllPoints()
		c.value:SetPoint("TOPLEFT", c.label, "BOTTOMLEFT", 0, -3)
		c.bar:SetHeight(3)
		c.bar:ClearAllPoints()
		c.bar:SetPoint("BOTTOMLEFT", 0, 4)
		c.barBg:SetHeight(3)
		c.barBg:ClearAllPoints()
		c.barBg:SetPoint("BOTTOMLEFT", 0, 4)
		c.barBg:SetPoint("BOTTOMRIGHT", -16, 4)
		c.barBg:SetVertexColor(1, 1, 1, 0.12)
		c.minimal = true
	end
	return c
end

-- Forever: las más útiles primero (no hay prioridad de ClassCodex)
local FOREVER_CELLS = { "ATTACK POWER", "SPELL POWER", "CRIT", "SPELL CRIT", "HIT", "ARMOR", "STA", "STR", "AGI",
	"INT", "SPI" }

function CP:UpdateStats()
	if self.al3s then return self:UpdateAl3Stats() end
	if self.band then
		self:UpdateBand(self.band, "player", self.view)
		self:UpdateDrawer()
		return
	end
	local s = self.strip
	if not s then return end
	local overall, equipped = Safe(GetAverageItemLevel)
	if equipped then
		s.ilvl:SetText(string.format("%.1f", equipped))
		s.ilvlMax:SetText(overall and overall - equipped >= 0.5 and string.format("/ %.1f", overall) or "")
		local r, g, b = Safe(GetItemLevelColor)
		if HUI.isAlegre then s.ilvl:SetTextColor(unpack(AL_GOLD))
		elseif r then s.ilvl:SetTextColor(r, g, b) else s.ilvl:SetTextColor(unpack(C.text)) end
		if s.minimal then
			s.ilvl:SetTextColor(unpack(MIN_CYAN))
			s.ilvlMax:SetText(overall and overall - equipped >= 0.05 and string.format(L["%.1f con tus bolsas"], overall) or "")
		end
	else
		s.ilvl:SetText("--")
		s.ilvlMax:SetText("")
	end
	self:PaintTier(s, self.view and self.view.tier)

	-- Prioridad (solo con ClassCodex y su spec)
	local rank, tiers = self:StatPriority()
	local pb = s.prio
	pb:SetShown(tiers ~= nil)
	pb.div:SetShown(tiers ~= nil)
	if tiers then
		local parts = {}
		for _, tier in ipairs(tiers) do
			local names = {}
			for _, e in ipairs(type(tier) == "table" and tier or { tier }) do
				local key = type(e) == "table" and e.stat or e
				names[#names + 1] = STAT_SHORT[key] or tostring(key):upper()
			end
			parts[#parts + 1] = table.concat(names, " = ")
		end
		pb.text:SetText(table.concat(parts, "  >  "))
		HUI:FitText(pb.text, s.minimal and 424 or 230, 8)
		local ctx, auto = self:CodexContext()
		local _, src = self:CodexData()
		pb.src:SetText((auto and "AUTO · " or "") .. (self.CTX_LABEL[ctx] or ctx):upper() .. "  ·  CLASSCODEX " .. tostring(src or ""):upper())
		local cur = Opt("codexCtx", "auto")
		for k, b in pairs(pb.keys) do b:SetActive(k == cur) end
	end

	-- Celdas: atributo principal + secundarias (Retail) · las más útiles (Forever)
	local list = {}
	for _, st in ipairs(self:CollectStats()) do
		if FOREVER then
			list[#list + 1] = st
		elseif st.section == L["SECUNDARIAS"] or (st.section == L["ATRIBUTOS"] and #list == 0) then
			list[#list + 1] = st
		end
	end
	if FOREVER then
		local order = {}
		for i, k in ipairs(FOREVER_CELLS) do order[k] = i end
		table.sort(list, function(a, b) return (order[a.label] or 99) < (order[b.label] or 99) end)
	end
	local x0 = tiers and 520 or 270
	local n = math.min(#list, tiers and 5 or 7)
	local availW = W - 20 - x0
	if s.minimal then x0, availW = 0, W - 2 * LEFT_X - (tiers and 460 or 0) end
	if s.statCard then
		s.statCard:ClearAllPoints()
		s.statCard:SetPoint("TOPLEFT", x0, 0)
		s.statCard:SetSize(W - 20 - x0, STRIP_H)
	end
	local cw = math.floor(availW / math.max(1, n))
	for i = 1, n do
		local st = list[i]
		local c = s.cells[i] or StatCell(s)
		s.cells[i] = c
		c:SetWidth(cw)
		c:ClearAllPoints()
		c:SetPoint("TOPLEFT", x0 + (i - 1) * cw, 0)
		c.label:SetText((st.key and ("|cff" .. string.format("%02x%02x%02x", C.accent[1] * 255, C.accent[2] * 255, C.accent[3] * 255)
			.. st.key .. "|r  ") or "") .. st.label)
		c.value:SetText(st.value or "--")
		if HUI.isAlegre then
			c.label:SetText(Cap(st.label))
			c.value:SetTextColor(unpack(AL_STAT[(i - 1) % #AL_STAT + 1]))
		end
		if c.minimal then
			c.label:SetText((st.key and ("|cff40d1e6" .. st.key .. "|r  ") or "") .. MinCase(st.label))
			c.value:SetTextColor(unpack(st.key == 1 and MIN_CYAN or C.text))
		end
		c.extra:SetText(st.extra or "")
		HUI:FitText(c.value, cw - 16, 10)
		if st.bar then
			c.bar:SetWidth(math.max(1, (cw - 16) * st.bar))
			local col = (st.key == 1) and (c.minimal and MIN_CYAN or C.accent) or C.text
			c.bar:SetVertexColor(col[1], col[2], col[3], 0.8)
			c.bar:Show()
			c.barBg:Show()
		else
			c.bar:Hide()
			c.barBg:Hide()
		end
		c:Show()
	end
	for i = n + 1, #s.cells do s.cells[i]:Hide() end
end

---------------------------------------------------------------------------
-- ESTELAR: banda de tres tarjetas, casillas de MYTHIC+, profesiones bajo el
-- modelo (Forever) y el cajón EXTRAS
---------------------------------------------------------------------------
-- Casilla de llave (MYTHIC+ DUNGEONS): marco cian con +nivel, sigla y puntos
function CP:EstelarKeyCell(c)
	local b = C.border
	c:SetHeight(52)
	c.esBox = c:CreateTexture(nil, "BACKGROUND")
	c.esBox:SetAllPoints()
	HUI:Slice(c.esBox, "cham_s_fill.tga", 8)
	c.esBox:SetVertexColor(b[1], b[2], b[3], 0.12)
	local e = c:CreateTexture(nil, "BORDER")
	e:SetAllPoints()
	HUI:Slice(e, "cham_s_edge.tga", 8)
	e:SetVertexColor(b[1], b[2], b[3], 0.40)
	HUI:SetFont(c.value, 13, true)
	c.value:ClearAllPoints()
	c.value:SetPoint("TOP", 0, -5)
	HUI:SetFont(c.label, 9, true)
	c.label:SetTextColor(unpack(C.text))
	HUI:SetFont(c.sub, 9, false)
	c.sub:SetTextColor(unpack(ES_DIM))
end

-- Forever: las dos profesiones principales con su barra (bajo A DISTANCIA)
function CP:EstelarProfs(parent, x, y, w)
	local card = ESCard(parent, x, y, w, 50)
	card.slots = {}
	local sw = math.floor((w - 32) / 2)
	for i = 1, 2 do
		local s = CreateFrame("Frame", nil, card)
		s:SetSize(sw, 30)
		s:SetPoint("LEFT", 10 + (i - 1) * (sw + 12), 0)
		s.icon = s:CreateTexture(nil, "ARTWORK")
		s.icon:SetSize(24, 24)
		s.icon:SetPoint("LEFT", 0, 0)
		s.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		s.name = HUI:CreateText(s, 11, C.text, true)
		s.name:SetPoint("TOPLEFT", s.icon, "TOPRIGHT", 6, 1)
		s.name:SetJustifyH("LEFT")
		s.lvl = HUI:CreateText(s, 11, C.accent, true)
		s.lvl:SetPoint("TOPRIGHT", 0, 1)
		s.track = s:CreateTexture(nil, "BORDER")
		s.track:SetTexture(M.white)
		s.track:SetVertexColor(1, 1, 1, 0.08)
		s.track:SetHeight(5)
		s.track:SetPoint("BOTTOMLEFT", s.icon, "BOTTOMRIGHT", 6, 1)
		s.track:SetPoint("RIGHT", 0, 0)
		s.fill = s:CreateTexture(nil, "ARTWORK")
		s.fill:SetTexture(M.white)
		s.fill:SetVertexColor(C.border[1], C.border[2], C.border[3], 1)
		s.fill:SetHeight(5)
		s.fill:SetPoint("LEFT", s.track, "LEFT", 0, 0)
		s:Hide()
		card.slots[i] = s
	end
	card.none = HUI:CreateText(card, 10, ES_DIM, true)
	card.none:SetPoint("CENTER")
	card.none:SetText(L["Sin profesiones"])
	return card
end

function CP:UpdateEstProfs(card)
	if not card then return end
	local PR = HUI.modules and HUI.modules.Professions
	local list = {}
	if PR and PR.Scan then
		local ok, all = pcall(PR.Scan, PR)
		for _, e in ipairs(ok and all or {}) do
			if e.primary then list[#list + 1] = e end
		end
	end
	-- Sin GetProfessions: las líneas de habilidad (las «abandonables» del
	-- primer grupo que las tenga son las profesiones principales)
	if #list == 0 and GetNumSkillLines and GetSkillLineInfo then
		local group, found = 0, nil
		for i = 1, (Safe(GetNumSkillLines) or 0) do
			local name, header, _, rank, _, _, maxRank, abandon = Safe(GetSkillLineInfo, i)
			if header then
				group = group + 1
				if found then break end
			elseif name and abandon and (maxRank or 0) > 1 then
				found = found or group
				if group == found then
					local tex = GetSpellTexture and Safe(GetSpellTexture, name)
					list[#list + 1] = { name = name, level = rank or 0, max = maxRank or 0, icon = tex }
				end
			end
		end
	end
	for i, s in ipairs(card.slots) do
		local e = list[i]
		s:SetShown(e ~= nil)
		if e then
			s.icon:SetTexture(e.icon or 134400)
			s.name:SetText(e.name)
			s.lvl:SetText(e.level .. "/" .. e.max)
			HUI:FitText(s.name, s:GetWidth() - 30 - s.lvl:GetStringWidth() - 6, 8)
			local tw = s:GetWidth() - 30
			s.fill:SetWidth(math.max(1, tw * (e.max > 0 and math.min(1, e.level / e.max) or 0)))
		end
	end
	card.none:SetShown(#list == 0)
end

-- Barras de stats (Retail: secundarias en orden de prioridad + terciarias ·
-- Forever: las de defensa y ataque). pct = valor en %
local function EstStatList()
	local out = {}
	if FOREVER then
		local lvl = UnitLevel("player") or 1
		local _, armor = Safe(UnitArmor, "player")
		local k = lvl < 60 and (400 + 85 * lvl) or (467.5 * lvl - 22167.5)
		local red = armor and armor > 0 and armor / (armor + k) * 100 or nil
		out = { { "Crit", Num(GetCritChance), C.accent }, { "Dodge", Num(GetDodgeChance), C.border },
			{ "Parry", Num(GetParryChance), ES_VIOLET }, { "Block", Num(GetBlockChance), ES_BLUE },
			{ "Hit", Num(GetHitModifier), ES_GREEN }, { "Armor", red, ES_GREY } }
		return out
	end
	local crit = math.max(Num(GetCritChance) or 0, Num(GetRangedCritChance) or 0, Num(GetSpellCritChance, 2) or 0)
	local vers = Num(GetCombatRatingBonus, CR_VERSATILITY_DAMAGE_DONE or 29)
	local versB = Num(GetVersatilityBonus, CR_VERSATILITY_DAMAGE_DONE or 29)
	local secs = {
		{ "Haste", Num(GetHaste), C.border, key = "haste" },
		{ "Crit", crit, C.accent, key = "crit" },
		{ "Mastery", Num(GetMasteryEffect), ES_VIOLET, key = "mastery" },
		{ "Versa", vers and versB and vers + versB or vers, ES_BLUE, key = "versatility" },
	}
	local prio = CP:StatPriority()
	if prio then
		table.sort(secs, function(a, b) return (prio[a.key] or 9) < (prio[b.key] or 9) end)
		for _, s in ipairs(secs) do s.rank = prio[s.key] end
	end
	for _, s in ipairs(secs) do out[#out + 1] = s end
	out[#out + 1] = { "Leech", Num(GetLifesteal), ES_GREEN }
	out[#out + 1] = { "Avoid", Num(GetAvoidance), ES_GREY }
	return out
end

-- Lista completa de stats al pasar el ratón por la tarjeta STATS
local function StatsTip(owner)
	GameTooltip:SetOwner(owner, "ANCHOR_BOTTOM")
	local section
	for _, st in ipairs(CP:CollectStats()) do
		if st.section ~= section then
			section = st.section
			GameTooltip:AddLine(section, C.accent[1], C.accent[2], C.accent[3])
		end
		GameTooltip:AddDoubleLine(st.label .. (st.extra and ("  |cff888888" .. st.extra .. "|r") or ""), st.value or "--",
			0.8, 0.8, 0.8, 1, 1, 1)
	end
	GameTooltip:Show()
end

-- mode = "player" (con STATS) o "inspect" (la tarjeta izquierda la llena CP-2)
function CP:EstelarBand(parent, mode)
	local b = {}
	local y, h = STRIP_Y, STRIP_H
	b.left = ESCard(parent, LEFT_X, y, 250, h, mode == "player" and "STATS" or L["ESPECIALIZACIÓN"])
	b.center = ESCard(parent, LEFT_X + 264, y, 444, h)
	b.right = ESCard(parent, LEFT_X + 722, y, 250, h)

	if mode == "player" then
		local sc = b.left
		b.stats = {}
		for i = 1, 6 do
			local ry = -16 - (i - 1) * 16
			local s = {}
			s.label = HUI:CreateText(sc, 11, C.text, true)
			s.label:SetPoint("TOPLEFT", 12, ry)
			s.track = sc:CreateTexture(nil, "ARTWORK")
			s.track:SetTexture(M.white)
			s.track:SetVertexColor(1, 1, 1, 0.08)
			s.track:SetPoint("TOPLEFT", 84, ry - 4)
			s.track:SetSize(250 - 84 - 54, 6)
			s.fill = sc:CreateTexture(nil, "OVERLAY")
			s.fill:SetTexture(M.white)
			s.fill:SetHeight(6)
			s.fill:SetPoint("LEFT", s.track, "LEFT", 0, 0)
			s.value = HUI:CreateText(sc, 11, C.text, true)
			s.value:SetPoint("TOPRIGHT", -12, ry)
			b.stats[i] = s
		end
		sc:EnableMouse(true)
		sc:SetScript("OnEnter", StatsTip)
		sc:SetScript("OnLeave", GameTooltip_Hide)
	end

	-- Centro: NOMBRE · nivel, spec/raza y clase · título · set · avisos · hermandad
	local cc = b.center
	b.name = HUI:CreateText(cc, 26, C.border, true)
	b.sub = HUI:CreateText(cc, 13, C.text, true)
	b.title = HUI:CreateText(cc, 12, C.accent, true)
	b.tier = HUI:CreateText(cc, 11, ES_DIM, true)
	b.attn = HUI:CreateText(cc, 12, ES_ORANGE, true)
	b.guild = HUI:CreateText(cc, 10, ES_DIM, true)
	local hit = CreateFrame("Button", nil, cc)
	hit:SetPoint("TOPLEFT", b.attn, "TOPLEFT", -6, 3)
	hit:SetPoint("BOTTOMRIGHT", b.attn, "BOTTOMRIGHT", 6, -3)
	hit:SetScript("OnEnter", function(self)
		local list = b.view and b.view.attention or {}
		if #list == 0 then return end
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
		GameTooltip:AddLine(b.attn:GetText() or "", 1, 1, 1)
		for _, a in ipairs(list) do
			local qr, qg, qb = QualityColor(a.quality)
			GameTooltip:AddDoubleLine(a.name or SLOT_LABEL[a.slot] or "?", a.why, qr, qg, qb, ES_RED[1], ES_RED[2], ES_RED[3])
		end
		if mode == "player" then GameTooltip:AddLine(L["Clic: abrir EXTRAS"], 0.6, 0.6, 0.6) end
		GameTooltip:Show()
	end)
	hit:SetScript("OnLeave", GameTooltip_Hide)
	hit:SetScript("OnClick", function()
		if mode ~= "player" then return end
		HUI.db.character.extras = true
		CP:ShowDrawer()
	end)
	b.attnHit = hit

	-- Derecha: tres datos con su rótulo y separadores
	b.rows = {}
	for i = 1, 3 do
		local ry = -10 - (i - 1) * 34
		local k = HUI:CreateText(b.right, 9, ES_DIM, true)
		k:SetPoint("TOPLEFT", 14, ry - 8)
		local v = HUI:CreateText(b.right, i == 1 and 17 or 14, C.text, true)
		v:SetPoint("RIGHT", b.right, "TOPRIGHT", -14, ry - 13)
		if i < 3 then
			local ln = HUI:CreateLine(b.right)
			ln:SetPoint("TOPLEFT", 12, ry - 30)
			ln:SetPoint("TOPRIGHT", -12, ry - 30)
		end
		b.rows[i] = { k = k, v = v }
	end
	return b
end

-- Cámara: "¡Recompensas listas!" · n/total desbloqueadas · sin recompensas
local VAULT_TYPES = { { 3, "Bandas" }, { 1, "Mítica+" }, { 6, "Mundo" } }
local function VaultInfo()
	if not (C_WeeklyRewards and C_WeeklyRewards.GetActivities) then return end
	local acts = Safe(C_WeeklyRewards.GetActivities) or {}
	local per, n, tot = {}, 0, 0
	for _, a in ipairs(acts) do
		local t = a.type or 0
		per[t] = per[t] or { have = 0, total = 0 }
		per[t].total = per[t].total + 1
		tot = tot + 1
		if (a.progress or 0) >= (a.threshold or 1) and (a.threshold or 0) > 0 then
			per[t].have = per[t].have + 1
			n = n + 1
		end
	end
	return { ready = Safe(C_WeeklyRewards.HasAvailableRewards), have = n, total = tot, per = per }
end

local function Pct(v)
	if not v then return "--" end
	return (v < 10 and string.format("%.1f%%", v) or string.format("%d%%", math.floor(v + 0.5)))
end

local function Hex(c)
	return string.format("%02x%02x%02x", math.floor(c[1] * 255), math.floor(c[2] * 255), math.floor(c[3] * 255))
end

-- Coloca las líneas visibles del centro, centradas en vertical
local function StackCenter(b)
	local list = { { b.name, 30 }, { b.sub, 17 } }
	for _, e in ipairs({ { b.title, 16 }, { b.tier, 15 }, { b.attn, 17 }, { b.guild, 14 } }) do
		local t = e[1]:GetText()
		if t and t ~= "" then e[1]:Show() list[#list + 1] = e else e[1]:Hide() end
	end
	local total = 0
	for _, e in ipairs(list) do total = total + e[2] end
	local y = -math.floor((STRIP_H - total) / 2)
	for _, e in ipairs(list) do
		e[1]:ClearAllPoints()
		e[1]:SetPoint("TOP", b.center, "TOP", 0, y)
		y = y - e[2]
	end
	b.attnHit:SetShown(b.attn:IsShown())
end

function CP:UpdateBand(b, unit, view)
	b.view = view
	local isPlayer = unit == "player"
	local sm = view.summary or {}

	-- STATS
	if b.stats then
		local list = EstStatList()
		for i, s in ipairs(b.stats) do
			local st = list[i]
			if st then
				s.label:SetText((st.rank and ("|cff" .. Hex(C.accent) .. st.rank .. "|r ") or "") .. st[1])
				s.value:SetText(Pct(st[2]))
				local tw = s.track:GetWidth()
				s.fill:SetWidth(math.max(1, tw * math.min(1, (st[2] or 0) * 0.022)))
				local c = st[3]
				s.fill:SetVertexColor(c[1], c[2], c[3], 1)
			end
		end
	end

	-- Centro
	local name = UnitName(unit)
	b.name:SetText(name or "?")
	local cls = Safe(UnitClass, unit)
	local token = HUI:UnitClassToken(unit)
	local cc = token and RAID_CLASS_COLORS[token]
	local lvl = Safe(UnitLevel, unit)
	local mid
	if FOREVER then
		mid = Safe(UnitRace, unit)
	elseif isPlayer then
		mid = select(2, self:SpecInfo()) or Safe(UnitRace, unit)
	else
		local specID = GetInspectSpecialization and Safe(GetInspectSpecialization, unit)
		mid = specID and specID > 0 and GetSpecializationInfoByID and select(2, Safe(GetSpecializationInfoByID, specID))
		mid = mid or Safe(UnitRace, unit)
	end
	local parts = { L["Nivel"] .. " " .. tostring(lvl or "?") }
	if mid then parts[#parts + 1] = mid end
	if cls then
		parts[#parts + 1] = cc and ("|cff" .. Hex({ cc.r, cc.g, cc.b }) .. cls .. "|r") or cls
	end
	b.sub:SetText(table.concat(parts, "  ·  "))
	local title
	if isPlayer and GetCurrentTitle and GetTitleName then
		local id = Safe(GetCurrentTitle)
		local t = id and id > 0 and Safe(GetTitleName, id)
		if type(t) == "string" then title = t:gsub("^%s+", ""):gsub("%s+$", "") end
	end
	b.title:SetText(title and title ~= "" and ("—  " .. title:upper() .. "  —") or "")
	b.tier:SetText((not FOREVER and view.tier) and (string.format("Tier set %d/%d", view.tier.have, view.tier.total)) or "")
	local n = #(view.attention or {})
	if n > 0 then
		b.attn:SetText(string.format(n == 1 and L["%d pieza necesita atención"] or L["%d piezas necesitan atención"], n))
		b.attn:SetTextColor(unpack(ES_ORANGE))
	else
		b.attn:SetText(L["Equipo en orden"])
		b.attn:SetTextColor(unpack(ES_GREEN))
	end
	local guild = Safe(GetGuildInfo, unit)
	b.guild:SetText(type(guild) == "string" and ("<" .. guild .. ">") or "")
	StackCenter(b)

	-- Derecha
	local rows = {}
	local ilvlText, ilvlCol = "--", ES_VIOLET
	if isPlayer then
		local overall, equipped = Safe(GetAverageItemLevel)
		if equipped then
			ilvlText = (overall and overall - equipped >= 0.05) and string.format("%.1f / %.1f", equipped, overall)
				or string.format("%.1f", equipped)
		end
	else
		local il = C_PaperDollInfo and C_PaperDollInfo.GetInspectItemLevel and Safe(C_PaperDollInfo.GetInspectItemLevel, unit)
		if il and il > 0 then ilvlText = string.format("%.1f", il) end
	end
	local function Frac(a, m) return m and m > 0 and (a .. " / " .. m) or "—" end
	if FOREVER then
		if isPlayer then
			local honor, hk = nil, false
			if GetHonorCurrency then honor = Safe(GetHonorCurrency) end
			if not honor and C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo then
				local info = Safe(C_CurrencyInfo.GetCurrencyInfo, 1901)
				honor = info and info.quantity
			end
			if not honor and GetPVPLifetimeStats then honor, hk = Safe(GetPVPLifetimeStats), true end
			rows[1] = { "HONOR", honor and (BreakUpLargeNumbers(honor) .. (hk and " HK" or "")) or "—", C.accent }
			rows[2] = { "ITEM LEVEL", ilvlText, ES_GREEN }
			local pct = sm.durMax and sm.durMax > 0 and math.floor(sm.dur / sm.durMax * 100 + 0.5)
			rows[3] = { L["DURABILIDAD"], pct and (pct .. "%") or "—", pct and (pct < 35 and ES_RED or pct < 70 and C.accent or ES_GREEN) or ES_DIM }
		else
			rows[1] = { "ITEM LEVEL", ilvlText, ES_GREEN }
			rows[2] = { L["ENCANT."], Frac(sm.ench, sm.enchMax), C.text }
			rows[3] = { L["GEMAS"], Frac(sm.gems, sm.gemsMax), C.text }
		end
	else
		local sc, col = view.mscore or 0, view.mscoreCol
		rows[1] = { L["PUNTUACIÓN MÍTICA+"], sc > 0 and BreakUpLargeNumbers(math.floor(sc)) or "—",
			col and { col.r, col.g, col.b } or C.accent }
		rows[2] = { "ITEM LEVEL", ilvlText, ES_VIOLET }
		if isPlayer then
			local v = VaultInfo()
			if v and v.ready then rows[3] = { L["GRAN CÁMARA"], L["¡Recompensas listas!"], C.accent }
			elseif v and v.have > 0 then rows[3] = { L["GRAN CÁMARA"], v.have .. " / " .. v.total, ES_GREEN }
			else rows[3] = { L["GRAN CÁMARA"], L["Sin recompensas"], ES_DIM } end
		else
			rows[3] = { L["ENCANT."], Frac(sm.ench, sm.enchMax), C.text }
		end
	end
	for i, r in ipairs(b.rows) do
		local d = rows[i]
		r.k:SetText(d and d[1] or "")
		r.v:SetText(d and d[2] or "")
		if d then r.v:SetTextColor(unpack(d[3] or C.text)) end
	end

	if view.profs then self:UpdateEstProfs(view.profs) end
end

-- EXTRAS: cajón aparte, pegado a la derecha de CP-1, con su lengüeta para
-- plegarlo (HUI.db.character.extras, abierto de serie)
function CP:BuildDrawer(parent, f)
	local b = C.border
	local d = CreateFrame("Frame", nil, parent)
	d:SetSize(210, H)
	d:SetPoint("TOPLEFT", f, "TOPRIGHT", 22, 0)
	HUI:CreateBackground(d)
	HUI:CreateBorder(d)
	d:EnableMouse(true)
	d.tab = EstTab(d, "EXTRAS", 18, 10)
	d.pool = {}
	self.drawer = d

	local tog = CreateFrame("Button", nil, parent)
	tog:SetSize(18, 110)
	tog:SetPoint("LEFT", f, "RIGHT", 2, 0)
	local bg = tog:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	HUI:Slice(bg, "cham_s_fill.tga", 8)
	bg:SetVertexColor(b[1], b[2], b[3], 0.25)
	local e = tog:CreateTexture(nil, "BORDER")
	e:SetAllPoints()
	HUI:Slice(e, "cham_s_edge.tga", 8)
	e:SetVertexColor(b[1], b[2], b[3], 0.9)
	tog.text = HUI:CreateText(tog, 9, C.text, true)
	tog.text:SetPoint("CENTER", 1, 0)
	tog.text:SetText("E\nX\nT\nR\nA\nS")
	tog.text:SetSpacing(1)
	tog:SetScript("OnClick", function()
		HUI:Sound("click")
		HUI.db.character.extras = not Opt("extras", true)
		CP:ShowDrawer()
	end)
	tog:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(L["Mostrar u ocultar EXTRAS"], 1, 1, 1)
		GameTooltip:Show()
	end)
	tog:SetScript("OnLeave", GameTooltip_Hide)
	self.drawerTog = tog
	self:ShowDrawer()
end

function CP:ShowDrawer()
	local d = self.drawer
	if not d then return end
	local on = Opt("extras", true)
	d:SetShown(on)
	self.drawerTog.text:SetTextColor(unpack(on and C.accent or C.text))
	if on then self:UpdateDrawer() end
end

local function DrawerRender(d, spec)
	local y = -20
	local used = 0
	for i, it in ipairs(spec) do
		local e = d.pool[i]
		if not e then
			e = {}
			e.l = HUI:CreateText(d, 11, C.text, true)
			e.r = HUI:CreateText(d, 11, C.text, true)
			e.barBg = d:CreateTexture(nil, "BORDER")
			e.barBg:SetTexture(M.white)
			e.barBg:SetVertexColor(1, 1, 1, 0.08)
			e.bar = d:CreateTexture(nil, "ARTWORK")
			e.bar:SetTexture(M.white)
			d.pool[i] = e
		end
		used = i
		e.l:ClearAllPoints()
		e.r:ClearAllPoints()
		e.bar:Hide()
		e.barBg:Hide()
		e.l:Show()
		e.r:Show()
		if it.head then
			if i > 1 then y = y - 8 end
			HUI:SetFont(e.l, 11, true)
			e.l:SetTextColor(unpack(C.accent))
			e.l:SetText(it.head)
			e.r:SetText("")
			e.l:SetPoint("TOPLEFT", 14, y)
			y = y - 17
		elseif it.bar then
			e.l:Hide()
			e.r:Hide()
			e.barBg:ClearAllPoints()
			e.barBg:SetPoint("TOPLEFT", 14, y - 2)
			e.barBg:SetSize(182, 6)
			e.barBg:Show()
			e.bar:ClearAllPoints()
			e.bar:SetPoint("TOPLEFT", e.barBg, "TOPLEFT", 0, 0)
			e.bar:SetSize(math.max(1, 182 * math.min(1, it.bar)), 6)
			e.bar:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 1)
			e.bar:Show()
			y = y - 13
		elseif it.text then
			HUI:SetFont(e.l, 13, true)
			e.l:SetTextColor(unpack(C.text))
			e.l:SetText(it.text)
			e.r:SetText("")
			e.l:SetPoint("TOPLEFT", 14, y)
			y = y - 17
		else
			HUI:SetFont(e.l, 11, false)
			e.l:SetTextColor(unpack(ES_SOFT))
			e.l:SetText(it[1])
			HUI:SetFont(e.r, 11, true)
			e.r:SetTextColor(unpack(it[3] or C.text))
			e.r:SetText(it[2])
			e.l:SetPoint("TOPLEFT", 14, y)
			e.r:SetPoint("TOPRIGHT", -14, y)
			y = y - 15
		end
	end
	for i = used + 1, #d.pool do
		local e = d.pool[i]
		e.l:Hide() e.r:Hide() e.bar:Hide() e.barBg:Hide()
	end
end

local function Clock(sec)
	if not sec or sec ~= sec or sec == math.huge or sec < 0 then return "--" end
	local h = math.floor(sec / 3600)
	local m = math.floor((sec % 3600) / 60)
	if h > 0 then return h .. "h " .. m .. "m" end
	return m .. "m"
end

function CP:UpdateDrawer()
	local d = self.drawer
	if not (d and d:IsShown() and self.view) then return end
	local view = self.view
	local sm = view.summary or {}
	local spec = {}
	local function Head(t) spec[#spec + 1] = { head = t } end
	local function KV(a, v, c) spec[#spec + 1] = { a, v, c } end
	local function Count(n, warn)
		return tostring(n or 0), (n or 0) > 0 and (warn or ES_RED) or ES_GREEN
	end

	if FOREVER then
		-- Sesión: XP por hora, tiempo para subir y descanso
		local st = HUI.sessionStats
		local cur, max = UnitXP("player") or 0, UnitXPMax("player") or 0
		if max > 0 then
			Head(L["SESIÓN"])
			local perHour
			if st and st.sessionStart then
				local hours = (GetTime() - st.sessionStart) / 3600
				if hours > 0.01 and (st.xpGained or 0) > 0 then perHour = st.xpGained / hours end
			end
			KV("XP/h", perHour and AbbreviateNumbers and AbbreviateNumbers(perHour) or (perHour and BreakUpLargeNumbers(math.floor(perHour))) or "--", C.border)
			KV(L["Para subir"], perHour and Clock((max - cur) / perHour * 3600) or "--", C.text)
			local rest = GetXPExhaustion and GetXPExhaustion() or 0
			KV(L["Descanso"], math.floor(rest / max * 100) .. "%", ES_BLUE)
		end
	else
		-- Crestas de la temporada (IP-1 tiene la lista)
		local parts = {}
		for _, c in ipairs(HUI.CRESTS or {}) do
			local info = C_CurrencyInfo and Safe(C_CurrencyInfo.GetCurrencyInfo, c.id)
			if info and info.name and info.name ~= "" then parts[#parts + 1] = "|cff" .. c.hex .. (info.quantity or 0) .. "|r" end
		end
		if #parts > 0 then
			Head(L["CRESTAS"])
			spec[#spec + 1] = { text = table.concat(parts, "  |cff4a6a8a|||r  ") }
		end
	end

	Head(L["MEJORAS"])
	KV(L["Faltan encantamientos"], Count((sm.enchMax or 0) - (sm.ench or 0)))
	KV(L["Huecos vacíos"], Count(sm.sockets))
	if not FOREVER then KV(L["Mejorables"], Count(sm.upgradeable, C.accent)) end

	Head(L["EQUIPO COMPLETO"])
	local function Frac(a, m) return (m or 0) > 0 and (a .. " / " .. m) or "—" end
	KV(L["Encantamientos"], Frac(sm.ench, sm.enchMax))
	KV(L["Gemas"], Frac(sm.gems, sm.gemsMax))
	if not FOREVER and view.tier then KV("Tier set", view.tier.have .. " / " .. view.tier.total) end
	local tot = (sm.enchMax or 0) + (sm.gemsMax or 0)
	spec[#spec + 1] = { bar = tot > 0 and ((sm.ench or 0) + (sm.gems or 0)) / tot or 1 }

	if not FOREVER then
		local v = VaultInfo()
		if v then
			Head(L["GRAN CÁMARA"])
			for _, t in ipairs(VAULT_TYPES) do
				local p = v.per[t[1]]
				if p then KV(L[t[2]], p.have .. " / " .. p.total, p.have > 0 and ES_GREEN or C.text) end
			end
			if v.ready then KV(L["¡Recompensas listas!"], "", C.accent) end
		end
		Head(L["MÍTICA+"])
		KV(L["Llave más alta"], (view.mbest or 0) > 0 and ("+" .. view.mbest) or "—", (view.mbest or 0) > 0 and C.accent or ES_DIM)
		local sc, col = view.mscore or 0, view.mscoreCol
		KV(L["Puntuación"], sc > 0 and BreakUpLargeNumbers(math.floor(sc)) or "—", col and { col.r, col.g, col.b } or C.accent)
		local pr = view.pvpRatings
		if pr then
			Head("PVP")
			for i, lbl in ipairs({ "2v2", "3v3", "Solo" }) do
				local val = pr[i]
				KV(lbl, type(val) == "number" and val > 0 and tostring(val) or "—", C.text)
			end
		end
	end

	Head(L["ORO"])
	KV(L["Oro"], GetMoneyString and GetMoneyString(GetMoney(), true) or tostring(GetMoney()), C.accent)
	local pct = (sm.durMax or 0) > 0 and math.floor(sm.dur / sm.durMax * 100 + 0.5)
	KV(L["Durabilidad"], pct and (pct .. "%") or "—", pct and (pct < 35 and ES_RED or pct < 70 and C.accent or ES_GREEN) or ES_DIM)
	DrawerRender(d, spec)
end

---------------------------------------------------------------------------
-- BiS (ClassCodex): itemIDs recomendados para marcar en las filas
---------------------------------------------------------------------------
function CP:UpdateBiS()
	self.bisItems = nil
	local d = self:CodexData()
	local list = d and self:Pick(d.gear, (self:CodexContext()))
	if type(list) ~= "table" then return end
	self.bisItems = {}
	for _, e in ipairs(list) do
		if type(e) == "table" and e.itemId then self.bisItems[e.itemId] = e end
	end
end

---------------------------------------------------------------------------
-- Ventana CP-1
---------------------------------------------------------------------------
---------------------------------------------------------------------------
-- ALEGRE v3: CP-1 (constantes en A3, arriba)
---------------------------------------------------------------------------
local function A3Card(parent, x, y, w, h, col)
	local t = parent:CreateTexture(nil, "BACKGROUND")
	HUI:Slice(t, "round_fill.tga", 16)
	col = col or C.bgHi
	t:SetVertexColor(col[1], col[2], col[3], 1)
	t:SetPoint("TOPLEFT", x, y)
	t:SetSize(w, h)
	return t
end

-- Fila de equipo de CP-1: icono siempre a la izquierda; nombre · pista y
-- gemas · encantamiento; nivel a la derecha con BiS encima
function CP:Al3Row(r)
	r.al3 = true
	r:SetSize(A3.COL_W, A3.ROW_H)
	local ib = r.iconBox
	local bs = A3.ROW_H - 10
	ib:SetSize(bs, bs)
	ib:ClearAllPoints()
	ib:SetPoint("LEFT", 6, 0)
	r.bub:Resize(bs)
	local tx = 6 + bs + 11
	local nameW = A3.COL_W - tx - 54
	r.nameW = nameW
	r.ilvl:ClearAllPoints()
	r.ilvl:SetPoint("RIGHT", -14, -2)
	r.ilvl:SetFont(HUI.media.fontBold, HUI:FS(16), "")
	r.ilvl:SetTextColor(1, 1, 1, 1)
	if r.ilvlChip then r.ilvlChip:SetAlpha(0) end
	r.bis:ClearAllPoints()
	r.bis:SetPoint("BOTTOM", r.ilvl, "TOP", 0, 3)
	r.name:ClearAllPoints()
	r.name:SetPoint("TOPLEFT", tx, -6)
	r.name:SetFont(HUI.media.fontBold, HUI:FS(13), "")
	r.name:SetJustifyH("LEFT")
	r.name:SetWidth(nameW)
	r.track:ClearAllPoints()
	r.track:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 6, -4)
	r.track:SetJustifyH("LEFT")
	-- 2026-12-19: pista y encantamiento más grandes (antes 8 y 9)
	HUI:SetFont(r.track, 11, true)
	r.extra:ClearAllPoints()
	r.extra:SetPoint("TOPLEFT", r.track, "BOTTOMLEFT", 8, -4)
	r.extra:SetJustifyH("LEFT")
	-- sin ancho fijo: la píldora del aviso abraza el texto (FitText lo limita)
	r.extra:SetWidth(0)
	HUI:SetFont(r.extra, 11, true)
	r.extra.huiFitBase = nil
	r.extraStar = HUI:AlegreGlyph(r, "spark", 10, "ARTWORK")
	r.extraStar:SetPoint("RIGHT", r.extra, "LEFT", -4, 0)
	r.extraStar:SetVertexColor(AL_GOLD[1], AL_GOLD[2], AL_GOLD[3], 1)
	r.extraStar:Hide()
	for i, g in ipairs(r.gems) do
		g:ClearAllPoints()
		g:SetSize(14, 14)
		g:SetPoint("LEFT", i == 1 and r.track or r.gems[i - 1], "RIGHT", i == 1 and 12 or 3, 0)
	end
end

function CP:CreateAl3View(parent, mode)
	local view = { mode = mode, rows = {}, al3 = true }
	for col, list in ipairs({ A3.LEFT, A3.RIGHT }) do
		for i, slot in ipairs(list) do
			local r = NewRow(view, parent, slot, "L")
			self:Al3Row(r)
			r.tipAnchor = col == 1 and "ANCHOR_LEFT" or "ANCHOR_RIGHT"
			r:ClearAllPoints()
			r:SetPoint("TOPLEFT", A3.RX + (col - 1) * (A3.COL_W + 8), A3.GEAR_Y - (i - 1) * (A3.ROW_H + A3.GAP))
			view.rows[slot] = r
		end
	end
	BuildModel(view, parent, A3.PAD, -A3.PAD, A3.STAGE_W, A3.CONTENT_B - A3.PAD)
	-- Fichas arriba a la izquierda del escenario: mítica+ · encant. · gemas · durab.
	local box = view.modelBox
	view.info = {}
	local prev
	for i = 1, 4 do
		local t = HUI:CreateText(box, 10, { 1, 1, 1, 1 }, true)
		t:SetShadowOffset(0, 0)
		if prev then t:SetPoint("LEFT", prev, "RIGHT", 16, 0) else t:SetPoint("TOPLEFT", 20, -18) end
		t.chip = Chip(box, t, { 0.05, 0.05, 0.09, 1 }, 0.55, 8, 4)
		view.info[i] = t
		prev = t
	end
	return view
end

function CP:UpdateAl3Info(view)
	local sm = view.summary or {}
	local items = {}
	if not FOREVER then
		local summary = C_PlayerInfo and C_PlayerInfo.GetPlayerMythicPlusRatingSummary
			and Safe(C_PlayerInfo.GetPlayerMythicPlusRatingSummary, "player")
		local score = summary and summary.currentSeasonScore or 0
		if score > 0 then
			local col = C_ChallengeMode and Safe(C_ChallengeMode.GetDungeonScoreRarityColor, score)
			local hex = col and string.format("%02x%02x%02x", col.r * 255, col.g * 255, col.b * 255) or "ffffff"
			items[#items + 1] = Cap(L["MÍTICA+"]) .. "  |cff" .. hex .. BreakUpLargeNumbers(math.floor(score)) .. "|r"
		end
	end
	local function Frac(label, a, b)
		if not b or b <= 0 then return end
		local hex = a < b and "ffb35a" or "88f0a8"
		items[#items + 1] = Cap(label) .. "  |cff" .. hex .. a .. "/" .. b .. "|r"
	end
	Frac(L["ENCANT."], sm.ench or 0, sm.enchMax)
	Frac(L["GEMAS"], sm.gems or 0, sm.gemsMax)
	if sm.durMax and sm.durMax > 0 then
		local pct = math.floor(sm.dur / sm.durMax * 100 + 0.5)
		local hex = pct < 35 and "ff6a5a" or pct < 70 and "ffb35a" or "ffffff"
		items[#items + 1] = Cap(L["DURAB."]) .. "  |cff" .. hex .. pct .. "%|r"
	end
	for i, t in ipairs(view.info or {}) do t:SetText(items[i] or "") end
end

-- Cabecera (nombre, nivel, spec · clase, hermandad · nivel de objeto ·
-- conjunto) y tarjeta de stats con glifos, prioridad y Auto · M+ · Raid · PvP
function CP:BuildAl3Stats(parent, f)
	local s = CreateFrame("Frame", nil, parent)
	s:SetPoint("TOPLEFT", A3.RX, -A3.PAD)
	s:SetSize(A3.RW, A3.HEAD_H + 8 + A3.STATS_H)
	A3Card(s, 0, 0, A3.RW, A3.HEAD_H)
	local sy = -(A3.HEAD_H + 8)
	A3Card(s, 0, sy, A3.RW, A3.STATS_H)

	s.name = HUI:CreateText(s, 22, C.text, true)
	s.name:SetFont(HUI.media.fontBold, HUI:FS(22), "")
	s.name:SetPoint("TOPLEFT", 18, -13)
	local function NewChip(prev, col, ink)
		local t = HUI:CreateText(s, 10, ink or { 1, 1, 1, 1 }, true)
		if prev then t:SetPoint("LEFT", prev, "RIGHT", 16, 0) else t:SetPoint("TOPLEFT", s.name, "BOTTOMLEFT", 8, -9) end
		t:SetShadowOffset(0, 0)
		t.chip = Chip(s, t, col, col and col[4] or 0.2, 8, 3)
		return t
	end
	s.lv = NewChip(nil, { 0.96, 0.77, 0.26, 1 }, { 0.16, 0.10, 0.0, 1 })
	s.cls = NewChip(s.lv, { 0.06, 0.06, 0.10, 0.55 })
	s.guild = NewChip(s.cls, { 0.06, 0.06, 0.10, 0.55 }, AL_LABEL)

	-- Derecha: [nivel de objeto] [Conjunto 2/5 ●●○○○] [x]
	s.pips = {}
	for i = 1, 8 do
		local p = s:CreateTexture(nil, "ARTWORK")
		p:SetTexture(AL_TEX .. "Alegre\\bubble.tga")
		p:SetSize(12, 12)
		s.pips[i] = p
	end
	s.tierL = HUI:CreateText(s, 10, AL_LABEL, true)
	s.tierL:SetPoint("RIGHT", s.pips[1], "LEFT", -9, 0)
	s.ilvlL = HUI:CreateText(s, 9, AL_LABEL, true)
	s.ilvlL:SetText(L["Nivel de objeto"])
	s.ilvl = HUI:CreateText(s, 30, AL_GOLD, true)
	s.ilvl:SetFont(HUI.media.fontBold, HUI:FS(30), "")
	s.ilvl:SetPoint("RIGHT", s.tierL, "LEFT", -34, 5)
	s.ilvlL:SetPoint("TOP", s.ilvl, "BOTTOM", 0, -1)
	if f and f.closeKey then
		f.closeKey:ClearAllPoints()
		f.closeKey:SetPoint("RIGHT", s, "TOPRIGHT", -16, -A3.HEAD_H / 2)
		f.closeKey:SetSize(26, 26)
		f.closeKey:SetFrameLevel(s:GetFrameLevel() + 5)
	end

	-- Stats: 5 fichas
	s.cells = {}
	local n, gap = 5, 8
	local cw = math.floor((A3.RW - 24 - gap * (n - 1)) / n)
	for i = 1, n do
		local c = CreateFrame("Frame", nil, s)
		c:SetSize(cw, 56)
		c:SetPoint("TOPLEFT", 12 + (i - 1) * (cw + gap), sy - 10)
		local bg = c:CreateTexture(nil, "BACKGROUND", nil, 1)
		HUI:Slice(bg, "round_fill.tga", 16)
		bg:SetAllPoints()
		bg:SetVertexColor(C.bg[1], C.bg[2], C.bg[3], 1)
		c.chip = c:CreateTexture(nil, "BORDER")
		HUI:Slice(c.chip, "round_s_fill.tga", 8)
		c.chip:SetSize(36, 36)
		c.chip:SetPoint("LEFT", 10, 0)
		c.glyph = HUI:AlegreGlyph(c, "gem", 20, "ARTWORK")
		c.glyph:SetPoint("CENTER", c.chip, "CENTER")
		c.label = HUI:CreateText(c, 9, AL_LABEL, true)
		c.label:SetPoint("TOPLEFT", c.chip, "TOPRIGHT", 10, -1)
		c.value = HUI:CreateText(c, 18, C.text, true)
		c.value:SetFont(HUI.media.fontBold, HUI:FS(18), "")
		c.value:SetPoint("BOTTOMLEFT", c.chip, "BOTTOMRIGHT", 10, -1)
		c.cw = cw
		s.cells[i] = c
	end
	-- Toda la lista al pasar el ratón por las fichas
	local hit = CreateFrame("Frame", nil, s)
	hit:SetPoint("TOPLEFT", 0, sy)
	hit:SetSize(A3.RW, 76)
	hit:EnableMouse(true)
	hit:SetScript("OnEnter", function(self) StatsTip(self) end)
	hit:SetScript("OnLeave", GameTooltip_Hide)

	-- Prioridad + contexto
	s.prio = HUI:CreateText(s, 11, C.text, true)
	s.prio:SetPoint("TOPLEFT", 16, sy - 76)
	s.prio:SetJustifyH("LEFT")
	s.keys = {}
	local x = -12
	for i = 4, 1, -1 do
		local def = ({ { "auto", "AUTO" }, { "mplus", "M+" }, { "raid", "RAID" }, { "pvp", "PVP" } })[i]
		local w = def[1] == "auto" and 46 or 40
		local b = Key(s, w, def[2], function()
			HUI.db.character.codexCtx = def[1]
			CP:Refresh()
		end)
		b:SetHeight(22)
		b:SetPoint("TOPRIGHT", x, sy - 72)
		x = x - w - 4
		s.keys[def[1]] = b
	end
	return s
end

A3.STAT_GLYPH = { STR = "sword", AGI = "wing", INT = "scroll", STA = "heart", STAMINA = "heart", SPI = "eye",
	CRIT = "spark", HASTE = "bolt", MASTERY = "star", VERSATILITY = "shield", ARMOR = "shield",
	["ATTACK POWER"] = "sword", ["RANGED AP"] = "target", HIT = "target", ["SPELL POWER"] = "spark",
	["SPELL CRIT"] = "spark", ["RANGED CRIT"] = "target", DODGE = "wing", PARRY = "sword", BLOCK = "shield",
	LEECH = "heart", AVOIDANCE = "wing", SPEED = "bolt" }
A3.STAT_COL = { CRIT = AL_CORAL, HASTE = AL_GOLD, MASTERY = AL_MINT, VERSATILITY = { 0.50, 0.82, 1.00, 1 },
	crit = AL_CORAL, haste = AL_GOLD, mastery = AL_MINT, versatility = { 0.50, 0.82, 1.00, 1 } }
A3.PRIO_NAME = { crit = "Crit", haste = "Haste", mastery = "Mastery", versatility = "Vers" }

function CP:UpdateAl3Stats()
	local s = self.al3s
	-- Nivel de objeto y conjunto
	local overall, equipped = Safe(GetAverageItemLevel)
	if equipped then
		s.ilvl:SetText(string.format("%.1f", equipped))
	else
		s.ilvl:SetText("--")
	end
	local tier = self.view and self.view.tier
	local have, total = tier and tier.have or 0, tier and tier.total or 5
	s.tierL:SetText(Cap("TIER SET") .. "  " .. (tier and (have .. "/" .. total) or "—"))
	-- bolitas alineadas a la derecha (5 en Retail, hasta 8 en Forever)
	total = math.min(total, #s.pips)
	for i, p in ipairs(s.pips) do
		p:SetShown(i <= total)
		p:ClearAllPoints()
		p:SetPoint("RIGHT", s, "TOPRIGHT", -62 - (total - i) * 15, -A3.HEAD_H / 2)
		if i <= have then p:SetVertexColor(AL_GOLD[1], AL_GOLD[2], AL_GOLD[3], 1)
		else p:SetVertexColor(0.22, 0.23, 0.32, 1) end
	end

	-- Prioridad (ClassCodex)
	local _, tiers = self:StatPriority()
	if tiers then
		local parts = {}
		for _, t in ipairs(tiers) do
			local names = {}
			for _, e in ipairs(type(t) == "table" and t or { t }) do
				local key = type(e) == "table" and e.stat or e
				local col = A3.STAT_COL[key] or { 1, 1, 1, 1 }
				names[#names + 1] = string.format("|cff%02x%02x%02x%s|r", col[1] * 255, col[2] * 255, col[3] * 255,
					A3.PRIO_NAME[key] or Cap(tostring(key):upper()))
			end
			parts[#parts + 1] = table.concat(names, " = ")
		end
		s.prio:SetText(Cap("STAT PRIORITY") .. ":  " .. table.concat(parts, "  ›  "))
		local cur = Opt("codexCtx", "auto")
		for k, b in pairs(s.keys) do b:SetActive(k == cur) b:Show() end
	else
		s.prio:SetText("")
		for _, b in pairs(s.keys) do b:Hide() end
	end
	HUI:FitText(s.prio, A3.RW - 230, 8)

	-- Fichas: atributo principal + secundarias (Retail) · las más útiles (Forever)
	local list = {}
	for _, st in ipairs(self:CollectStats()) do
		if FOREVER then
			list[#list + 1] = st
		elseif st.section == L["SECUNDARIAS"] or (st.section == L["ATRIBUTOS"] and #list == 0) then
			list[#list + 1] = st
		end
	end
	if FOREVER then
		local order = {}
		for i, k in ipairs(FOREVER_CELLS) do order[k] = i end
		table.sort(list, function(a, b) return (order[a.label] or 99) < (order[b.label] or 99) end)
	end
	for i, c in ipairs(s.cells) do
		local st = list[i]
		if st then
			local col = A3.STAT_COL[st.label] or (i == 1 and { 1, 1, 1, 1 }) or AL_STAT[(i - 1) % #AL_STAT + 1]
			c.glyph:SetTexture(AL_TEX .. "Alegre\\g_" .. (A3.STAT_GLYPH[st.label] or "gem") .. ".tga")
			c.glyph:SetVertexColor(col[1], col[2], col[3], 1)
			c.chip:SetVertexColor(col[1], col[2], col[3], 0.16)
			c.label:SetText(Cap(st.label))
			c.value:SetText(st.value or "--")
			c.value:SetTextColor(col[1], col[2], col[3], 1)
			HUI:FitText(c.value, c.cw - 62, 11)
			HUI:FitText(c.label, c.cw - 62, 7)
			c:Show()
		else
			c:Hide()
		end
	end
end

function CP:UpdateAl3Header()
	local s = self.al3s
	if not s then return end
	local name = UnitName("player")
	local _, class = UnitClass("player")
	local c = class and RAID_CLASS_COLORS[class]
	s.name:SetText(name or "?")
	s.lv:SetText(tostring(UnitLevel("player") or "?"))
	local _, spec = self:SpecInfo()
	s.cls:SetText(((spec and (spec .. " · ")) or "") .. (UnitClass("player") or ""))
	if c then s.cls:SetTextColor(c.r, c.g, c.b, 1) end
	local guild = GetGuildInfo("player")
	s.guild:SetText(guild and ("<" .. guild .. ">") or "")
end

-- Pestañas abajo, a todo el ancho, con glifo encima del nombre
A3.TAB_GLYPH = { GEAR = "user", SETS = "shield", TITLES = "flag", CURRENCY = "coin", REP = "star", ALTS = "users",
	CODEX = "trophy", ITEMS = "bags", BLIZZ = "hub" }
function CP:LayoutAl3Tabs()
	local f = self.frame
	local shown = {}
	for _, key in ipairs(self.pageOrder) do
		local page = self.pages[key]
		local tab = self.tabs[key]
		if not tab then
			tab = Key(f, 80, page.label, function()
				if page.onClick then page.onClick() else CP:SelectPage(key) end
			end)
			tab.isTab = true
			tab:SetHeight(A3.TAB_H)
			tab.text:ClearAllPoints()
			tab.text:SetPoint("BOTTOM", 0, 7)
			tab.text:SetFont(HUI.media.fontBold, HUI:FS(10), "")
			tab.glyph = HUI:AlegreGlyph(tab, A3.TAB_GLYPH[key] or "apps", 18, "OVERLAY")
			tab.glyph:SetPoint("TOP", 0, -7)
			local base = tab.SetActive
			function tab:SetActive(on)
				base(self, on)
				if on then self.glyph:SetVertexColor(1, 1, 1, 1)
				else self.glyph:SetVertexColor(0.72, 0.70, 0.86, 1) end
			end
			tab:SetActive(false)
			self.tabs[key] = tab
		end
		local ok = not page.cond or page.cond()
		tab:SetShown(ok)
		if ok then shown[#shown + 1] = tab end
	end
	local n = #shown
	if n == 0 then return end
	local gap = 8
	local tw = math.floor((A3.W - 2 * A3.PAD - gap * (n - 1)) / n)
	for i, tab in ipairs(shown) do
		tab:SetWidth(tw)
		tab:ClearAllPoints()
		tab:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", A3.PAD + (i - 1) * (tw + gap), A3.PAD)
		tab:SetActive(tab.active or false)
	end
	if not f.tabTrack then
		f.tabTrack = f:CreateTexture(nil, "BORDER")
		HUI:Slice(f.tabTrack, "round_fill.tga", 16)
		f.tabTrack:SetVertexColor(0, 0, 0, 0.30)
	end
	f.tabTrack:ClearAllPoints()
	f.tabTrack:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", A3.PAD - 4, A3.PAD - 4)
	f.tabTrack:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", -(A3.PAD - 4), A3.PAD + A3.TAB_H + 4)
end

local function MakeWindow(name, code, title, noHub, al3)
	-- ALEGRE (2026-12-10): CP-1 sin la barra de accesos de abajo → más baja
	local h = noHub and (H - HUB_H - 6) or H
	local w = W
	if al3 then w, h = A3.W, A3.H end
	local est = HUI.isEstelar
	-- ESTELAR: sin la cabecera de código; pestaña «CHARACTER» sobre el marco
	local f = HUI:CreatePanel(name, UIParent, { code = (not est) and code or nil, title = title, width = w, height = h })
	f.al3 = al3
	if est then HUI:RegisterSection(f, code, title and title:upper()) end
	f:SetFrameStrata("HIGH")
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:Hide()
	tinsert(UISpecialFrames, name)
	local close = Key(f, 18, "x", function() f:Hide() end, L["Cerrar"])
	close:SetPoint("TOPRIGHT", -6, -6)
	f.closeKey = close
	-- Las filas de equipo llevan capas seguras: en combate la ventana queda
	-- PROTEGIDA y un Hide() normal da ADDON_ACTION_BLOCKED. La x cierra con
	-- un clic seguro (vale también en combate) y ESC sale de UISpecialFrames
	-- mientras dura el combate (ver PLAYER_REGEN_DISABLED)
	local sc = CreateFrame("Button", nil, close, "SecureHandlerClickTemplate")
	sc:SetAllPoints(close)
	sc:SetFrameLevel(close:GetFrameLevel() + 5)
	sc:RegisterForClicks("AnyUp")
	sc:SetFrameRef("win", f)
	sc:SetAttribute("_onclick", [=[ local w = self:GetFrameRef("win") if w then w:Hide() end ]=])
	sc:HookScript("OnClick", function() HUI:Sound("click") end)
	sc:SetScript("OnEnter", function() local fn = close:GetScript("OnEnter") if fn then fn(close) end end)
	sc:SetScript("OnLeave", function() local fn = close:GetScript("OnLeave") if fn then fn(close) end end)
	f.escName = name
	f.name = HUI:CreateText(f, 17, C.text, true)
	f.name:SetPoint("TOPLEFT", 10, -22)
	f.sub = HUI:CreateText(f, 9, C.dim, true)
	f.sub:SetPoint("TOPLEFT", f.name, "BOTTOMLEFT", 0, -3)
	local line = HUI:CreateLine(f)
	line:SetPoint("TOPLEFT", 8, -(HEAD_H - 2))
	line:SetPoint("TOPRIGHT", -8, -(HEAD_H - 2))
	if HUI.isMinimal then
		-- MINIMAL: un velo negro sin borde; nombre grande en blanco y la x suelta
		if f.huiBg then f.huiBg:SetVertexColor(0.024, 0.031, 0.043, 0.82) end
		for _, t in ipairs(f.huiBorder or {}) do t:SetAlpha(0) end
		for _, t in ipairs(f.huiTactile or {}) do t:SetAlpha(0) end
		if f.header and f.header.tag then f.header.tag:Hide() end
		line:Hide()
		MinFont(f.name, 28)
		f.name:ClearAllPoints()
		f.name:SetPoint("TOPLEFT", 20, -12)
		MinFont(f.sub, 12, false)
		f.sub:SetTextColor(unpack(MIN_DIM))
		f.sub:ClearAllPoints()
		f.sub:SetPoint("TOPLEFT", f.name, "BOTTOMLEFT", 1, -3)
		MinBare(close)
		close:SetSize(30, 30)
		close:ClearAllPoints()
		close:SetPoint("TOPRIGHT", -10, -12)
		MinFont(close.text, 16)
		close.text:SetTextColor(unpack(MIN_DIM))
	end
	if est then
		line:Hide()
		f.name:Hide()
		f.sub:Hide()
		f.estTab = HUI:EstelarTag(f, code, title)
		f.estTab:ClearAllPoints()
		f.estTab:SetPoint("TOPLEFT", f, "TOPLEFT", 22, 10)
	end
	if HUI.isAlegre then
		line:Hide()
		-- La etiqueta más arriba: que no tape el avatar ni el nombre
		if f.header and f.header.pill then
			f.header.pill:ClearAllPoints()
			f.header.pill:SetPoint("TOPLEFT", 6, 16)
		end
		-- v3: el nombre y las chapitas van en la tarjeta de cabecera de GEAR
		if al3 then
			f.name:Hide()
			f.sub:Hide()
			return f
		end
		-- Avatar redondo con aro del color de clase; nombre grande en blanco y
		-- debajo chapitas: nivel (dorada) · raza y clase · hermandad
		local av = CreateFrame("Frame", nil, f)
		av:SetSize(44, 44)
		av:SetPoint("TOPLEFT", 12, -14)
		av.ring = av:CreateTexture(nil, "BACKGROUND")
		av.ring:SetTexture(AL_TEX .. "port_circle.tga")
		av.ring:SetAllPoints()
		av.face = av:CreateTexture(nil, "ARTWORK")
		av.face:SetPoint("TOPLEFT", 3, -3)
		av.face:SetPoint("BOTTOMRIGHT", -3, 3)
		local mk = av:CreateMaskTexture()
		mk:SetTexture(M.circleMask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		mk:SetAllPoints(av.face)
		av.face:AddMaskTexture(mk)
		f.avatar = av
		f.name:ClearAllPoints()
		f.name:SetPoint("TOPLEFT", av, "TOPRIGHT", 10, -1)
		f.name:SetFont(HUI.media.fontBold, HUI:FS(19), "")
		f.sub:Hide()
		local function NewChip(prev, col, ink)
			local t = HUI:CreateText(f, 9, ink or { 1, 1, 1, 1 }, true)
			if prev then t:SetPoint("LEFT", prev, "RIGHT", 14, 0) else t:SetPoint("TOPLEFT", f.name, "BOTTOMLEFT", 6, -7) end
			t:SetShadowOffset(0, 0)
			t.chip = Chip(f, t, col, col and col[4] or 0.2, 7, 3)
			return t
		end
		f.lvChip = NewChip(nil, { 0.96, 0.77, 0.26, 1 }, { 0.16, 0.10, 0.0, 1 })
		f.clsChip = NewChip(f.lvChip, { 0.15, 0.16, 0.22, 1 })
		f.guildChip = NewChip(f.clsChip, { 0.15, 0.16, 0.22, 1 }, AL_LABEL)
	end
	return f
end

-- ALEGRE: avatar, nombre y chapitas de la cabecera
local function AlegreHeader(f, unit, name, c)
	if not f.avatar then return end
	f.name:SetText(name or "?")
	f.name:SetTextColor(1, 1, 1, 1)
	if c then f.avatar.ring:SetVertexColor(c.r, c.g, c.b, 1) else f.avatar.ring:SetVertexColor(0.6, 0.6, 0.7, 1) end
	SetPortraitTexture(f.avatar.face, unit)
	f.lvChip:SetText(tostring(UnitLevel(unit) or "?"))
	local race = UnitRace(unit)
	local cls = UnitClass(unit)
	local spec = unit == "player" and select(2, CP:SpecInfo()) or nil
	local txt = (race and (race .. " · ") or "") .. (spec and (spec .. " ") or "") .. (cls or "")
	f.clsChip:SetText(txt)
	if c then f.clsChip:SetTextColor(c.r, c.g, c.b, 1) end
	local guild = GetGuildInfo(unit)
	f.guildChip:SetText(guild and ("<" .. guild .. ">") or "")
end

---------------------------------------------------------------------------
-- Hub: accesos a las ventanas del personaje (abajo de CP-1). Se abren con un
-- clic SEGURO (HUI:SecureOverlay): si las abriera nuestro código quedarían
-- "contaminadas". Solo salen las que existen en este cliente.
--   buttons = botones del micromenú (/click) · macro = /run · tab = pestaña
--   de la ventana de personaje de Blizzard (Forever: habilidades, honor)
---------------------------------------------------------------------------
local HUB = {
	{ L["TALENTOS"], "sparkles", macro = "/run if PlayerSpellsUtil and PlayerSpellsUtil.OpenToClassTalentsTab then "
		.. "PlayerSpellsUtil.OpenToClassTalentsTab() elseif ToggleTalentFrame then ToggleTalentFrame() end",
		buttons = { "PlayerSpellsMicroButton", "TalentMicroButton" } },
	{ L["HECHIZOS"], "book_open", macro = "/run if PlayerSpellsUtil and PlayerSpellsUtil.ToggleSpellBookFrame then "
		.. "PlayerSpellsUtil.ToggleSpellBookFrame() end", buttons = { "SpellbookMicroButton" } },
	{ L["PROFESIONES"], "hammer", buttons = { "ProfessionMicroButton" } },
	{ L["HABILIDADES"], "layers", tab = "SkillFrame" },
	{ "HONOR", "shield", tab = "HonorFrame" },
	{ L["MISIONES"], "scroll_text", buttons = { "QuestLogMicroButton" }, foreverOnly = true },
	{ L["LOGROS"], "trophy", buttons = { "AchievementMicroButton" } },
	{ L["COLECCIONES"], "gem", buttons = { "CollectionsMicroButton" } },
	{ L["GRUPOS"], "swords", buttons = { "LFDMicroButton", "LFGMicroButton" } },
	{ L["DIARIO"], "map", buttons = { "EJMicroButton" } },
	{ L["CÁMARA"], "archive", macro = "/run C_AddOns.LoadAddOn(\"Blizzard_WeeklyRewards\") "
		.. "if WeeklyRewardsFrame then ShowUIPanel(WeeklyRewardsFrame) end", retailOnly = true },
	{ L["SOCIAL"], "users", buttons = { "SocialsMicroButton", "GuildMicroButton" }, foreverOnly = true },
	{ L["CALENDARIO"], "calendar", macro = "/run if ToggleCalendar then ToggleCalendar() end", global = "ToggleCalendar" },
}

-- Cómo se abre cada acceso en este cliente (nil = no existe aquí)
local function HubAction(e)
	if e.tab then return _G[e.tab] and { tab = e.tab } or nil end
	if (e.retailOnly and FOREVER) or (e.foreverOnly and not FOREVER) then return end
	if e.global and not _G[e.global] then return end
	-- TALENTOS / HECHIZOS: con PlayerSpellsUtil el /run abre la pestaña justa
	if e.macro and (not e.buttons or PlayerSpellsUtil) then return { macro = e.macro } end
	for _, b in ipairs(e.buttons or {}) do
		if _G[b] then return { macro = "/click " .. b } end
	end
end

-- MINIMAL: ancho de la fila de accesos (el pie de CP-1 deja ese hueco)
function CP:MinimalHubWidth()
	local n = 0
	for _, e in ipairs(HUB) do
		if HubAction(e) then n = n + 1 end
	end
	if n == 0 then return 0 end
	return n * MIN_HUB_W + (n - 1) * MIN_HUB_GAP
end

function CP:BuildHub(f)
	local list = {}
	for _, e in ipairs(HUB) do
		local action = HubAction(e)
		if action then list[#list + 1] = { e = e, action = action } end
	end
	if #list == 0 then return end
	if HUI.isMinimal then
		-- MINIMAL: botones redondos con su nombre debajo, a la derecha del pie
		local x = W - LEFT_X - self:MinimalHubWidth()
		for i, it in ipairs(list) do
			local b = MinRound(f, 34, it.e[2], nil, nil, it.e[1])
			b:SetSize(MIN_HUB_W, HUB_H)
			b:SetPoint("TOPLEFT", x + (i - 1) * (MIN_HUB_W + MIN_HUB_GAP), HUB_Y)
			b.cap = HUI:CreateText(b, 10, MIN_DIM)
			MinFont(b.cap, 10, false)
			b.cap:SetTextColor(unpack(MIN_DIM))
			b.cap:SetPoint("TOP", b.disc, "BOTTOM", 0, -3)
			b.cap:SetText(MinCase(it.e[1]))
			HUI:FitText(b.cap, MIN_HUB_W - 2, 7)
			if it.action.tab then
				self:NativeButton(b, it.action.tab)
			else
				HUI:SecureOverlay(b, it.action.macro, nil, function() if CP.frame then CP.frame:Hide() end end)
			end
		end
		return
	end
	local gap = 4
	local kw = math.floor((W - 20 - gap * (#list - 1)) / #list)
	for i, it in ipairs(list) do
		local b = Key(f, kw, "", nil, it.e[1])
		b:SetHeight(HUB_H)
		b:SetPoint("TOPLEFT", LEFT_X + (i - 1) * (kw + gap), HUB_Y)
		b.text:SetText(it.e[1])
		b.text:ClearAllPoints()
		b.text:SetPoint("CENTER", 8, 0)
		HUI:FitText(b.text, kw - 30, 7)
		local ic = HUI:CreateIcon(b, it.e[2], 12, C.dim)
		ic:SetPoint("RIGHT", b.text, "LEFT", -5, 0)
		if it.action.tab then
			self:NativeButton(b, it.action.tab)
		else
			HUI:SecureOverlay(b, it.action.macro, nil, function() if CP.frame then CP.frame:Hide() end end)
		end
	end
end

function CP:Build()
	EstelarLayout()
	MinimalLayout()
	local f = MakeWindow("HardwareUI_Character", "CP-1", "Character", HUI.isAlegre, HUI.isAlegre)
	self.frame = f
	f:SetMovable(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", function(s)
		s:StopMovingOrSizing()
		local p, _, rp, x, y = s:GetPoint(1)
		HUI.db.character.pos = { p, rp, x, y }
	end)
	local pos = HUI.db.character.pos
	if type(pos) == "table" and pos[1] then
		f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
	else
		f:SetPoint("CENTER", 0, 40)
	end
	local uis = (HUI.db.style and HUI.db.style.uiScale) or 1
	if f.al3 then
		-- ALEGRE v3 es grande: si no cabe en la pantalla, se encoge lo justo
		local fit = math.min(1, (UIParent:GetHeight() - 70) / (A3.H * uis), (UIParent:GetWidth() - 40) / (A3.W * uis))
		f:SetScale(uis * fit)
	else
		f:SetScale(uis)
	end

	-- Páginas: GEAR es la vista principal; el resto las añade CharacterPages.lua
	self.pages, self.tabs = {}, {}
	local gear = CreateFrame("Frame", nil, f)
	gear:SetAllPoints()
	self.gearPage = gear
	self.view = self:CreateGearView(gear, "player")
	if f.al3 then self.al3s = self:BuildAl3Stats(gear, f) else self:BuildStats(gear) end
	self:AddPage("GEAR", "GEAR", function() return gear end, function() CP:Refresh() end)
	if HUI.isEstelar then
		self:BuildDrawer(gear, f)
		f:SetClampRectInsets(0, 232, 0, 0) -- que EXTRAS no quede fuera de la pantalla
	elseif not HUI.isAlegre then self:BuildHub(f) end

	f:SetScript("OnShow", function()
		HUI:Sound("open")
		if InCombatLockdown() then
			-- Abierta en combate (tecla C segura): las páginas llevan capas
			-- seguras y no se pueden mostrar/ocultar; solo se refresca la actual
			CP:UpdateHeader()
			local page = CP.pages[CP.page or "GEAR"]
			if page and page.frame and page.refresh then page.refresh(page.frame) end
			return
		end
		CP:SelectPage(CP.page or "GEAR")
	end)
	CP:BindSecureToggle()
	f:SetScript("OnHide", function()
		if CP.chooser then CP.chooser:Hide() end
	end)
end

-- Pestañas: key = identificador, builder() → frame (se crea al abrirla)
-- cond() opcional: si devuelve false, la pestaña no aparece
-- Registro desde otros archivos antes de que exista la ventana
function CP:RegisterPage(...)
	self.pending = self.pending or {}
	self.pending[#self.pending + 1] = { ... }
end

function CP:AddPage(key, label, builder, refresh, cond, onClick)
	self.pages = self.pages or {}
	self.tabs = self.tabs or {}
	local page = { key = key, label = label, builder = builder, refresh = refresh, cond = cond, onClick = onClick }
	self.pages[key] = page
	self.pageOrder = self.pageOrder or {}
	table.insert(self.pageOrder, key)
	if self.frame then self:LayoutTabs() end
	return page
end

-- MINIMAL: nombres de las pestañas
local MIN_TAB = { GEAR = L["Equipo"], SETS = L["Conjuntos"], TITLES = L["Títulos"], CURRENCY = L["Monedas"],
	REP = L["Reputación"], ALTS = "Alts", CODEX = "Codex", ITEMS = L["Objetos"], BLIZZ = "Blizzard" }

function CP:LayoutTabs()
	local f = self.frame
	if f.al3 then return self:LayoutAl3Tabs() end
	local x = HUI.isEstelar and -30 or HUI.isMinimal and -46 or -6
	local ty = HUI.isEstelar and -5 or HUI.isMinimal and -12 or -34
	local first, last
	for i = #self.pageOrder, 1, -1 do
		local key = self.pageOrder[i]
		local page = self.pages[key]
		local tab = self.tabs[key]
		if not tab then
			local w = math.max(40, #page.label * 7 + 14)
			tab = Key(f, w, page.label, function()
				if page.onClick then page.onClick() else CP:SelectPage(key) end
			end)
			self.tabs[key] = tab
			tab.isTab = true
			if HUI.isMinimal then
				-- MINIMAL: pestañas de texto con raya cian bajo la elegida
				MinTabify(tab, 14)
				tab.text:SetText(MIN_TAB[key] or MinCase(page.label))
				tab:SetSize(math.ceil(tab.text:GetStringWidth()) + 22, 30)
			end
			tab:SetActive(tab.active or false)
		end
		local ok = not page.cond or page.cond()
		tab:SetShown(ok)
		if ok then
			tab:ClearAllPoints()
			tab:SetPoint("TOPRIGHT", f, "TOPRIGHT", x, ty)
			x = x - tab:GetWidth() - 4
			first = first or tab
			last = tab
		end
	end
	-- ALEGRE: carril oscuro redondeado detrás de las pestañas
	if HUI.isAlegre and first then
		if not f.tabTrack then
			f.tabTrack = f:CreateTexture(nil, "BORDER")
			HUI:Slice(f.tabTrack, "round_fill.tga", 16)
			f.tabTrack:SetVertexColor(0, 0, 0, 0.35)
		end
		f.tabTrack:ClearAllPoints()
		f.tabTrack:SetPoint("TOPLEFT", last, "TOPLEFT", -4, 4)
		f.tabTrack:SetPoint("BOTTOMRIGHT", first, "BOTTOMRIGHT", 4, -4)
	end
end

function CP:SelectPage(key)
	local page = self.pages[key] or self.pages.GEAR
	self.page = page.key
	for k, p in pairs(self.pages) do
		if p.frame then p.frame:SetShown(k == page.key) end
		if self.tabs[k] then self.tabs[k]:SetActive(k == page.key) end
	end
	if not page.frame then
		page.frame = page.builder(self.frame)
		page.frame:Show()
	end
	self:UpdateHeader()
	if page.refresh then page.refresh(page.frame) end
end

function CP:UpdateHeader()
	local f = self.frame
	local name = UnitName("player")
	local _, class = UnitClass("player")
	local c = class and RAID_CLASS_COLORS[class]
	if f.al3 then return self:UpdateAl3Header() end
	if f.avatar then return AlegreHeader(f, "player", name, c) end
	if self.band then return end
	if HUI.isMinimal then
		-- MINIMAL: «Raikenshi» en blanco y «80 · Paladin · Retribution · <hermandad>»
		f.name:SetText(name or "")
		f.name:SetTextColor(1, 1, 1, 1)
		local _, specName = self:SpecInfo()
		local parts = { tostring(UnitLevel("player") or "?"), UnitClass("player") or "" }
		if specName then parts[#parts + 1] = specName end
		local guild = GetGuildInfo("player")
		if guild then parts[#parts + 1] = "<" .. guild .. ">" end
		f.sub:SetText(table.concat(parts, " · "))
		return
	end
	f.name:SetText((name or ""):upper())
	if c then f.name:SetTextColor(c.r, c.g, c.b) end
	local parts = { "LV " .. (UnitLevel("player") or "?") }
	local race = UnitRace("player")
	if race then parts[#parts + 1] = race:upper() end
	local _, specName = self:SpecInfo()
	parts[#parts + 1] = ((specName and specName .. " " or "") .. (UnitClass("player") or "")):upper()
	local guild = GetGuildInfo("player")
	if guild then parts[#parts + 1] = "<" .. guild:upper() .. ">" end
	f.sub:SetText(table.concat(parts, "  ·  "))
end

function CP:Refresh()
	if not (self.frame and self.frame:IsShown()) then self.dirty = true return end
	self.dirty = false
	if self.page == "GEAR" or not self.page then
		self:UpdateBiS()
		self:UpdateGearView(self.view, "player")
		self:UpdateStats()
		self:UpdateEnchantGlow()
	else
		local p = self.pages[self.page]
		if p and p.refresh and p.frame then p.refresh(p.frame) end
	end
	self:UpdateHeader()
end

function CP:QueueRefresh(delay)
	if self.queued then return end
	self.queued = true
	C_Timer.After(delay or 0.15, function() CP.queued = false CP:Refresh() end)
end

-- ¿A qué piezas se aplica un objeto? (piedras de afilar, aceites, venenos,
-- kits de armadura...). Se lee el texto de «Uso:» del objeto (inglés o
-- español). Devuelve una lista de casillas o nil. Con caché.
local APPLY_SLOTS = {
	weapon = { 16, 17, 18 },
	armor = { 5, 7, 8, 10 },
}
local applyCache = {}
-- Devuelve el texto y si está completo (llegó la línea «Uso:» o la
-- descripción del hechizo): sin eso un «no se aplica» puede ser falso
local function ApplyText(id)
	local parts, complete = {}, false
	if C_TooltipInfo and C_TooltipInfo.GetItemByID then
		local ok, data = pcall(C_TooltipInfo.GetItemByID, id)
		if ok and data and data.lines then
			for _, line in ipairs(data.lines) do
				local t = line.leftText
				if type(t) == "string" and not (issecretvalue and issecretvalue(t)) then
					parts[#parts + 1] = t
					local lt = t:lower()
					if lt:find("^use:") or lt:find("^uso:") then complete = true end
				end
			end
		end
	end
	local spellID = select(2, C_Item.GetItemSpell(id))
	if spellID and C_Spell and C_Spell.GetSpellDescription then
		local ok, d = pcall(C_Spell.GetSpellDescription, spellID)
		if ok and type(d) == "string" and d ~= "" then
			parts[#parts + 1] = d
			complete = true
		end
	end
	return table.concat(parts, " "):lower(), complete
end
-- Solo se guardan en caché los «sí» y los «no» con datos completos: un «no»
-- leído antes de tiempo (al entrar, en Forever) dejaba las piedras de afilar
-- como objeto normal hasta recargar (2026-12-10)
function CP:ApplyKind(id)
	if not id then return nil end
	if applyCache[id] ~= nil then return applyCache[id] or nil end
	local _, spellID = C_Item.GetItemSpell(id)
	if not spellID then return nil end -- sin hechizo (o aún sin datos): sin caché
	local t, complete = ApplyText(id)
	if t == "" then return nil end
	local kind = false
	if t:find("weapon") or t:find("%f[%a]armas?%f[%A]") then
		kind = "weapon"
	elseif t:find("chest, legs") or t:find("worn on the chest") or t:find("pecho, piernas")
		or t:find("piernas, manos") then
		kind = "armor"
	end
	if kind or complete then applyCache[id] = kind end
	return kind or nil
end
function CP:ApplySlots(id)
	local k = self:ApplyKind(id)
	return k and APPLY_SLOTS[k]
end

-- Último objeto usado desde las bolsas o CN-1 (para saber qué hay en el cursor
-- cuando el juego no dice qué piezas valen)
function CP:NoteUsed(id)
	self.lastUsed, self.lastUsedAt = id, GetTime()
end
if C_Container and C_Container.UseContainerItem then
	hooksecurefunc(C_Container, "UseContainerItem", function(bag, slot)
		local id = C_Container.GetContainerItemID(bag, slot)
		if id then CP:NoteUsed(id) end
	end)
end

-- Encantando / aplicando: resaltar las piezas compatibles con el hechizo del
-- cursor (marco verde + «APLICAR AQUÍ») y atenuar las demás
function CP:UpdateEnchantGlow()
	if not self.view then return end
	local targeting = SpellIsTargeting and SpellIsTargeting()
	local can = targeting and C_Item.DoesItemMatchTargetEnchantingSpell and ItemLocation
	local match, any = {}, false
	if targeting then
		for slot, r in pairs(self.view.rows) do
			if can and r.data and not r.data.empty then
				local loc = ItemLocation:CreateFromEquipmentSlot(slot)
				if Safe(C_Item.DoesItemMatchTargetEnchantingSpell, loc) == true then
					match[slot], any = true, true
				end
			end
		end
		-- Respaldo: el juego no lo dice → por el texto del último objeto usado
		if not any and self.lastUsed and GetTime() - (self.lastUsedAt or 0) < 30 then
			for _, slot in ipairs(self:ApplySlots(self.lastUsed) or {}) do
				local r = self.view.rows[slot]
				if r and r.data and not r.data.empty then match[slot], any = true, true end
			end
		end
	end
	for slot, r in pairs(self.view.rows) do
		local on = match[slot] == true
		r.glow:Hide()
		if r.applyMark then r.applyMark:SetShown(on) end
		r:SetAlpha((any and not on) and 0.35 or 1)
	end
end

-- CN-1: usar un objeto «para aplicar» abre CP-1 en el equipo con las piezas
-- marcadas (fuera de combate: CP-1 es protegida)
function CP:OpenForApply(id)
	if id then self:NoteUsed(id) end
	if not self.frame or InCombatLockdown() then return end
	if not self.frame:IsShown() then self.frame:Show() end
	if self.page ~= "GEAR" and self.SelectPage then self:SelectPage("GEAR") end
	C_Timer.After(0.05, function() CP:UpdateEnchantGlow() end)
	C_Timer.After(0.3, function() CP:UpdateEnchantGlow() end)
end

-- CP-1 tiene capas seguras (aplicar a una pieza, abrir pestañas de Blizzard):
-- la ventana es protegida y en combate solo se abre/cierra con el botón
-- seguro de la tecla C (HardwareUI_CharacterToggle).
function CP:Toggle()
	if not self.frame then return end
	if InCombatLockdown() and self.frame:IsProtected() then
		return HUI:Print(L["En combate: abre CP-1 con la tecla del personaje (C)."])
	end
	if self.frame:IsShown() then self.frame:Hide() else self.frame:Show() end
end

function CP:OpenNative(tab)
	self.native = true
	if self.frame then self.frame:Hide() end
	if ToggleCharacter then ToggleCharacter(tab or "PaperDollFrame") end
	self.native = false
end

-- Botón que abre una pestaña de la ventana de Blizzard con un clic SEGURO
-- (ver HUI:SecureOverlay). El personaje va por el botón del micromenú.
function CP:NativeButton(btn, tab)
	tab = tab or "PaperDollFrame"
	local macro
	if tab == "PaperDollFrame" and CharacterMicroButton then
		macro = "/click CharacterMicroButton"
	else
		macro = '/run ToggleCharacter("' .. tab .. '")'
	end
	return HUI:SecureOverlay(btn, macro,
		function() CP.native = true end,
		function()
			CP.native = false
			if CP.frame then CP.frame:Hide() end
		end)
end

---------------------------------------------------------------------------
-- Tecla del personaje (C) → CP-1 (sin tocar los atajos guardados)
---------------------------------------------------------------------------
local keyOwner = CreateFrame("Frame")
-- Botón SEGURO: muestra/oculta CP-1 en el entorno restringido (vale en combate)
local toggleButton = CreateFrame("Button", "HardwareUI_CharacterToggle", UIParent, "SecureHandlerClickTemplate")
toggleButton:SetAttribute("_onclick", [[
	local f = self:GetFrameRef("cp")
	if not f then return end
	if f:IsShown() then f:Hide() else f:Show() end
]])

function CP:BindSecureToggle()
	if not self.frame then return end
	if InCombatLockdown() then self.togglePending = true return end
	self.togglePending = false
	toggleButton:SetFrameRef("cp", self.frame)
end

function CP:UpdateKey()
	if InCombatLockdown() then self.keyPending = true return end
	self.keyPending = false
	ClearOverrideBindings(keyOwner)
	if not Opt("replaceKey", true) then return end
	for _, key in ipairs({ GetBindingKey("TOGGLECHARACTER0") }) do
		SetOverrideBindingClick(keyOwner, false, key, "HardwareUI_CharacterToggle")
	end
end

---------------------------------------------------------------------------
-- CP-2 Inspección
---------------------------------------------------------------------------
function CP:BuildInspect()
	EstelarLayout()
	MinimalLayout()
	local f = MakeWindow("HardwareUI_Inspect", "CP-2", "Inspect")
	self.inspectFrame = f
	self.iview = self:CreateGearView(f, "inspect")
	if HUI.isEstelar then
		self:EstelarInspectBand(f)
	else
	-- Franja: ITEM LEVEL │ TIER SET │ [spec] ESPECIALIZACIÓN │ teclas · código
	local st = self:BuildStrip(f)
	f.strip = st
	f.specIcon = st:CreateTexture(nil, "ARTWORK")
	f.specIcon:SetSize(32, 32)
	f.specIcon:SetPoint("TOPLEFT", 282, -10)
	f.specIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	f.spec = HUI:CreateText(st, 13, C.text, true)
	f.spec:SetPoint("TOPLEFT", 322, -12)
	f.spec:SetWidth(190)
	f.spec:SetJustifyH("LEFT")
	f.specSub = HUI:CreateText(st, 8, C.dim, true)
	f.specSub:SetPoint("TOPLEFT", f.spec, "BOTTOMLEFT", 0, -3)
	Divider(st, 520)
	local y = -7
	if not FOREVER and C_Traits and C_Traits.GenerateInspectImportString then
		local talents = Key(st, 140, L["COPIAR TALENTOS"], function() CP:CopyInspectTalents() end,
			L["Código de talentos del jugador inspeccionado, para pegarlo en tu panel de talentos"])
		talents:SetPoint("TOPLEFT", 532, y)
		y = y - 22
	end
	local native = Key(st, 140, L["VER EN BLIZZARD"], function() CP:ShowNativeInspect() end,
		L["Muestra la ventana de inspección de Blizzard (talentos, PvP...)"])
	native:SetPoint("TOPLEFT", 532, y)
	f.copy = CreateFrame("EditBox", nil, st)
	f.copy:SetSize(290, 18)
	f.copy:SetPoint("TOPLEFT", 684, -8)
	f.copy:SetAutoFocus(false)
	f.copy:SetFont(M.font, 9, "")
	f.copy:SetTextColor(unpack(C.text))
	f.copy:SetTextInsets(4, 4, 0, 0)
	HUI:CreateBackground(f.copy, C.bg)
	HUI:CreateBorder(f.copy)
	f.copy:SetScript("OnEscapePressed", function(s2) s2:ClearFocus() s2:Hide() end)
	f.copy:Hide()
	f.copyHint = HUI:CreateText(st, 7, C.dim)
	f.copyHint:SetPoint("TOPLEFT", f.copy, "BOTTOMLEFT", 0, -3)
	f.copyHint:SetText(L["CTRL+C PARA COPIAR"])
	f.copyHint:Hide()
	end

	f:SetScript("OnHide", function()
		f.copy:Hide()
		f.copyHint:Hide()
		-- Cerrar también la de Blizzard (oculta debajo)
		if InspectFrame and InspectFrame:IsShown() and not CP.showingNative and not InCombatLockdown() then
			HideUIPanel(InspectFrame)
		end
	end)
end

function CP:CopyInspectTalents()
	local f = self.inspectFrame
	local unit = self.inspectUnit
	if not (unit and C_Traits and Safe(C_Traits.HasValidInspectData)) then
		HUI:Print(L["Los talentos del jugador aún no han llegado; vuelve a intentarlo."])
		return
	end
	local code = Safe(C_Traits.GenerateInspectImportString, unit)
	if not code or code == "" then HUI:Print(L["No se pudo leer el código de talentos."]) return end
	f.copy:SetText(code)
	f.copy:Show()
	f.copyHint:Show()
	f.copy:SetFocus()
	f.copy:HighlightText()
end

function CP:ShowNativeInspect()
	if not InspectFrame then return end
	self.showingNative = true
	InspectFrame:SetAlpha(1)
	self.inspectFrame:Hide()
	self.showingNative = false
end

function CP:UpdateInspect()
	local f, unit = self.inspectFrame, self.inspectUnit
	if not (f and f:IsShown() and unit) then return end
	if self.inspectGUID and UnitGUID(unit) ~= self.inspectGUID then return end
	-- Guardar los enlaces mientras los datos de inspección existen
	self.inspectLinks = self.inspectLinks or {}
	for slot in pairs(SLOT_KEY) do
		local link = Safe(GetInventoryItemLink, unit, slot)
		if link then self.inspectLinks[slot] = link end
	end
	self:UpdateGearView(self.iview, unit, self.inspectLinks)
	local name = UnitName(unit)
	local class = HUI:UnitClassToken(unit)
	local c = class and RAID_CLASS_COLORS[class]
	if f.band then
		self:UpdateBand(f.band, unit, self.iview)
		self:UpdateInspectSpec(f, unit, c)
		return
	end
	if f.avatar then
		AlegreHeader(f, unit, name, c)
	else
		f.name:SetText(HUI:SafeUpper(name or "?"))
		if c then f.name:SetTextColor(c.r, c.g, c.b) end
		local parts = { "LV " .. (UnitLevel(unit) or "?") }
		local race = UnitRace(unit)
		if race then parts[#parts + 1] = race:upper() end
		parts[#parts + 1] = HUI:SafeUpper(UnitClass(unit) or "")
		local guild = GetGuildInfo(unit)
		if guild then parts[#parts + 1] = "<" .. guild:upper() .. ">" end
		f.sub:SetText(table.concat(parts, "  ·  "))
	end
	local st = f.strip
	local ilvl = C_PaperDollInfo and C_PaperDollInfo.GetInspectItemLevel and Safe(C_PaperDollInfo.GetInspectItemLevel, unit)
	st.ilvl:SetText(ilvl and ilvl > 0 and string.format("%.1f", ilvl) or "--")
	st.ilvlMax:SetText("")
	self:PaintTier(st, self.iview.tier)
	self:UpdateInspectSpec(f, unit, c)
end

-- Especialización de CP-2: icono, nombre y clase · rol
function CP:UpdateInspectSpec(f, unit, c)
	local specID = GetInspectSpecialization and Safe(GetInspectSpecialization, unit)
	local cls = Safe(UnitClass, unit)
	if specID and specID > 0 and GetSpecializationInfoByID then
		local _, specName, _, icon, role = Safe(GetSpecializationInfoByID, specID)
		f.spec:SetText((specName or ""):upper())
		if c then f.spec:SetTextColor(c.r, c.g, c.b) end
		f.specSub:SetText(((cls or "") .. (role and _G[role] and ("  ·  " .. _G[role]) or "")):upper())
		f.specIcon:SetTexture(icon)
		f.specIcon:Show()
	else
		f.spec:SetText((cls or ""):upper())
		if c then f.spec:SetTextColor(c.r, c.g, c.b) end
		f.specSub:SetText("")
		f.specIcon:Hide()
	end
end

-- ESTELAR: CP-2 con la misma banda; la tarjeta izquierda lleva la
-- especialización y las teclas (copiar talentos · ver en Blizzard)
function CP:EstelarInspectBand(f)
	local b = self:EstelarBand(f, "inspect")
	f.band = b
	local lc = b.left
	f.specIcon = lc:CreateTexture(nil, "ARTWORK")
	f.specIcon:SetSize(34, 34)
	f.specIcon:SetPoint("TOPLEFT", 14, -18)
	f.specIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	f.spec = HUI:CreateText(lc, 14, C.text, true)
	f.spec:SetPoint("TOPLEFT", 56, -20)
	f.spec:SetWidth(180)
	f.spec:SetJustifyH("LEFT")
	f.specSub = HUI:CreateText(lc, 9, ES_DIM, true)
	f.specSub:SetPoint("TOPLEFT", f.spec, "BOTTOMLEFT", 0, -3)
	f.specSub:SetWidth(180)
	f.specSub:SetJustifyH("LEFT")
	local native = Key(lc, 108, L["VER EN BLIZZARD"], function() CP:ShowNativeInspect() end,
		L["Muestra la ventana de inspección de Blizzard (talentos, PvP...)"])
	native:SetPoint("BOTTOMRIGHT", -10, 12)
	if not FOREVER and C_Traits and C_Traits.GenerateInspectImportString then
		local talents = Key(lc, 108, L["COPIAR TALENTOS"], function() CP:CopyInspectTalents() end,
			L["Código de talentos del jugador inspeccionado, para pegarlo en tu panel de talentos"])
		talents:SetPoint("BOTTOMLEFT", 10, 12)
		HUI:FitText(talents.text, 100, 7)
	else
		native:ClearAllPoints()
		native:SetPoint("BOTTOM", 0, 12)
	end
	HUI:FitText(native.text, 100, 7)
	-- Código de talentos: sobre la tarjeta central, abajo
	f.copy = CreateFrame("EditBox", nil, b.center)
	f.copy:SetSize(300, 18)
	f.copy:SetPoint("BOTTOM", 0, 20)
	f.copy:SetFrameLevel(b.center:GetFrameLevel() + 8)
	f.copy:SetAutoFocus(false)
	f.copy:SetFont(M.font, 9, "")
	f.copy:SetTextColor(unpack(C.text))
	f.copy:SetTextInsets(4, 4, 0, 0)
	HUI:CreateBackground(f.copy, C.bg)
	HUI:CreateBorder(f.copy)
	f.copy:SetScript("OnEscapePressed", function(s2) s2:ClearFocus() s2:Hide() if f.copyHint then f.copyHint:Hide() end end)
	f.copy:Hide()
	f.copyHint = HUI:CreateText(b.center, 7, C.dim)
	f.copyHint:SetPoint("TOP", f.copy, "BOTTOM", 0, -3)
	f.copyHint:SetText(L["CTRL+C PARA COPIAR"])
	f.copyHint:Hide()
end

-- La ventana de Blizzard se abre (invisible) y CP-2 se pone encima: así sus
-- datos de inspección siguen vivos y ESC/cerrar funcionan como siempre.
function CP:HookInspect()
	if self.inspectHooked or not InspectFrame then return end
	self.inspectHooked = true
	InspectFrame:HookScript("OnShow", function(frame)
		if not Opt("inspect", true) then frame:SetAlpha(1) return end
		local unit = frame.unit or CP.inspectUnit
		if not unit then return end
		frame:SetAlpha(0)
		CP.inspectUnit = unit
		if CP.inspectGUID ~= UnitGUID(unit) then CP.inspectLinks = {} end
		CP.inspectGUID = UnitGUID(unit)
		if not CP.inspectFrame then CP:BuildInspect() end
		local ip = CP.inspectFrame
		ip:SetScale((HUI.db.style and HUI.db.style.uiScale) or 1)
		ip:ClearAllPoints()
		ip:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
		ip:Show()
		CP:UpdateInspect()
		-- Los enlaces pueden llegar incompletos: repasos cortos
		for _, t in ipairs({ 0.4, 1.2, 2.5 }) do C_Timer.After(t, function() CP:UpdateInspect() end) end
	end)
	InspectFrame:HookScript("OnHide", function(frame)
		frame:SetAlpha(1)
		if CP.inspectFrame and CP.inspectFrame:IsShown() then CP.inspectFrame:Hide() end
	end)
end

---------------------------------------------------------------------------
-- Activación
---------------------------------------------------------------------------
function CP:Enable()
	HUI.db.character = HUI.db.character or {}
	self:Build()
	self:LayoutTabs()

	-- Páginas de CharacterPages.lua (SETS, TITLES, CURRENCY, ALTS, BIS)
	for _, p in ipairs(self.pending or {}) do self:AddPage(unpack(p, 1, 6)) end
	-- Pestañas que abren las ventanas de Blizzard
	self:AddPage("BLIZZ", "BLIZZ", nil, nil, nil, function() CP:OpenNative("PaperDollFrame") end)
	if self.tabs.BLIZZ then self:NativeButton(self.tabs.BLIZZ, "PaperDollFrame") end

	-- Botón del micromenú / ToggleCharacter: CP-1 en lugar del de Blizzard
	if ToggleCharacter then
		hooksecurefunc("ToggleCharacter", function(tab)
			if CP.native or not Opt("replaceKey", true) or InCombatLockdown() then return end
			if (tab == "PaperDollFrame" or tab == nil) and CharacterFrame and CharacterFrame:IsShown() then
				HideUIPanel(CharacterFrame)
				CP:Toggle()
			end
		end)
	end

	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "PLAYER_EQUIPMENT_CHANGED", "UPDATE_INVENTORY_DURABILITY", "GET_ITEM_INFO_RECEIVED",
		"PLAYER_AVG_ITEM_LEVEL_UPDATE", "UNIT_STATS", "COMBAT_RATING_UPDATE", "MASTERY_UPDATE", "SPEED_UPDATE",
		"LIFESTEAL_UPDATE", "AVOIDANCE_UPDATE", "PLAYER_SPECIALIZATION_CHANGED", "TRAIT_CONFIG_UPDATED",
		"SOCKET_INFO_UPDATE", "ENCHANT_SPELL_COMPLETED", "PLAYER_LEVEL_UP", "UPDATE_BINDINGS", "PLAYER_REGEN_ENABLED",
		"CURRENT_SPELL_CAST_CHANGED", "INSPECT_READY", "ADDON_LOADED", "UNIT_INVENTORY_CHANGED", "PLAYER_GUILD_UPDATE",
		"PLAYER_REGEN_DISABLED")
	-- ESC en combate: CP-1/CP-2 fuera de UISpecialFrames (protegidas por sus
	-- capas seguras; CloseWindows daría ADDON_ACTION_BLOCKED). Se cierran con
	-- la x o con la tecla de personaje
	local function EscList(on)
		for _, f in ipairs({ CP.frame, CP.inspectFrame }) do
			local n = f and f.escName
			if n then
				for i = #UISpecialFrames, 1, -1 do
					if UISpecialFrames[i] == n then table.remove(UISpecialFrames, i) end
				end
				if on then tinsert(UISpecialFrames, n) end
			end
		end
	end
	ev:SetScript("OnEvent", function(_, event, arg1)
		if event == "UPDATE_BINDINGS" then
			CP:UpdateKey()
		elseif event == "PLAYER_REGEN_DISABLED" then
			EscList(false)
		elseif event == "PLAYER_REGEN_ENABLED" then
			EscList(true)
			if CP.keyPending then CP:UpdateKey() end
			if CP.togglePending then CP:BindSecureToggle() end
		elseif event == "ADDON_LOADED" then
			if arg1 == "Blizzard_InspectUI" then CP:HookInspect() end
		elseif event == "CURRENT_SPELL_CAST_CHANGED" then
			if CP.frame:IsShown() then CP:UpdateEnchantGlow() end
		elseif event == "INSPECT_READY" or (event == "UNIT_INVENTORY_CHANGED" and arg1 ~= "player") then
			if CP.inspectFrame and CP.inspectFrame:IsShown() then
				C_Timer.After(0.1, function() CP:UpdateInspect() end)
			end
		elseif event == "GET_ITEM_INFO_RECEIVED" then
			if CP.frame:IsShown() then CP:QueueRefresh(0.3) end
			if CP.inspectFrame and CP.inspectFrame:IsShown() then
				if not CP.iqueued then
					CP.iqueued = true
					C_Timer.After(0.3, function() CP.iqueued = false CP:UpdateInspect() end)
				end
			end
		elseif event == "UNIT_STATS" or event == "UNIT_INVENTORY_CHANGED" then
			if arg1 == "player" then CP:QueueRefresh() end
		else
			CP:QueueRefresh()
		end
	end)
	if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Blizzard_InspectUI") then self:HookInspect() end
	self:UpdateKey()

	HUI:RegisterCommand("char", L["abrir/cerrar CP-1 (panel de personaje)"], function() CP:Toggle() end)
end
