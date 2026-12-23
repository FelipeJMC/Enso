-- HardwareUI · CX-1 Console
--
--  ● CX-1 CONSOLE                                        PAGE ●○○○○○ 01   LV 27 78.0%
--  [MOUNT][HEARTH]   BANK B  [ ][ ][ ][ ][ ][ ][ ][ ][ ][ ][ ][ ]   [DRAWER][MOVE]
--  [ MAP ][ BAGS ]   BANK A  [ ][ ][ ][ ][ ][ ][ ][ ][ ][ ][ ][ ]   [ CAL  ][MENU]
--  XP/HR --  · TO LEVEL --  · THIS LEVEL 6H 46M · SESSION 15S · RESTED 0% · KILLS TO LV --
--  XP ██████████████████████████████████████████████████████░░░░░░░░░░░|
--
-- Esta versión es la carcasa: las ranuras son marcadores y se llenarán con
-- las barras de acción en la fase 2. Las estadísticas y la XP ya funcionan.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local Console = HUI:NewModule("Console")

local PAD    = 10
local HEAD_H = 26
local KEY    = 32 -- teclas (antes 26)
local KEY_ICON = 18
local KGAP   = 6
local KEYS_W = KEY * 3 + KGAP * 2 -- clásico: 3 × 2 a cada lado
local SLOT   = 37 -- botones sin marco: más grandes, con menos separación
local SGAP   = 3
local COLS   = 12
local BANK_W = COLS * SLOT + (COLS - 1) * SGAP
local LABEL_H = 13
local GAP    = 16
local WIDTH  = PAD + KEYS_W + GAP + BANK_W + GAP + KEYS_W + PAD
local BANKS_TOP = HEAD_H
local BANKS_H = (LABEL_H + SLOT) * 2 + 4
local HEIGHT = BANKS_TOP + BANKS_H + 8 + 22 + 2 -- tira de estadísticas (sin barra de XP)

-- DISEÑO de CX-1 (HUB-1 > BARS > DISEÑO DE CX-1; en vivo, fuera de combate):
--   CLASSIC  · bancos de 12 en una fila, 4 teclas a cada lado (NV-1 aparte)
--   A / B    · BANK A · MAIN (2 × 6) a la izquierda, minimapa al centro,
--              BANK B (2 × 6) a la derecha; teclas en fila debajo de cada banco
--              (APPS pasa aquí desde NV-1). A compacta, B más grande.
--   ┌ CX-1 CONSOLE ─────────────────────────────── LV 29 · 57.8% ┐
--   │ BANK A · MAIN ──   TARREN MILL      ──────────── BANK B │
--   │ ▣▣▣▣▣▣           ┌──────────────┐          ▣▣▣▣▣▣ │
--   │ ▣▣▣▣▣▣           │   minimapa   │          ▣▣▣▣▣▣ │
--   │ ⌂ ⌂ ⌂ ⌂          └──────────────┘       ⌂ ⌂ ⌂ ⌂ ⌂ │
--   │ XP/HR …  TO LEVEL …                               │
--   └────────────────────────────────────────────────────┘
--   2026-12-19 (maquetas «A · centro compacto» y «B · alas»):
--   B        · las teclas van justo debajo de los bancos (sin el hueco) y el
--              minimapa baja a 160: CX-1 queda unos 36 px más baja.
--   WINGS    · ALAS: CX-1 fina, solo las teclas en una fila y la tira de XP;
--              las barras 1 y 2 salen a sus paneles (AB-1 / AB-2, a los lados
--              bajo UF-1 / UF-2) y el minimapa vuelve a su sitio (NV-1).
local LAYOUTS = {
	A = { slot = 37, map = 156 },
	B = { slot = 42, map = 160, keysUnder = true },
	WINGS = { slot = 42, thin = true },
	-- SIN CX-1 (2026-12-22, el de serie de MINIMAL): la consola no se ve; las
	-- barras 1 y 2 van a sus paneles y el minimapa (con APPS dentro) a un
	-- soporte propio que se mueve en MOVE (NV-1 · MINIMAPA)
	NONE = { slot = 42, map = 156, none = true },
}
local MAP_GAP, MAP_TOP = 14, 42
function HUI:ConsoleLayout()
	-- MINIMAL: siempre SIN CX-1 (una vez hecho el paso que conserva posiciones)
	if self.noConsole and self.db and self.db.console and self.db.console.noneAuto then return "NONE" end
	local k = self.db and self.db.console and self.db.console.layout
	return LAYOUTS[k] and k or "CLASSIC"
end

-- ¿CX-1 en ALAS (sin bancos)? Las barras 1 y 2 van entonces a su panel
-- Diseños A / B: solo la tecla APPS junto al minimapa (2026-12-22); lo demás
-- ya está en el micromenú de IP-1. HUB-1 > BARS > TECLAS DE CX-1 = TODAS lo devuelve.
function Console:KeysOff(LY)
	LY = LY or LAYOUTS[HUI:ConsoleLayout()]
	local c = HUI.db and HUI.db.console
	if LY and LY.none then return true end
	return LY ~= nil and not LY.thin and not (c and c.keys == "ALL")
end

function HUI:ConsoleThin()
	local LY = LAYOUTS[self:ConsoleLayout()]
	return LY ~= nil and (LY.thin == true or LY.none == true)
end

local floor, format = math.floor, string.format
local IsSecret = issecretvalue or function() return false end

---------------------------------------------------------------------------
-- Teclas laterales
---------------------------------------------------------------------------
-- ALEGRE: color del nombre de cada tecla (el de arriba de su caramelo)
local ALEGRE_TEX = [[Interface\AddOns\HardwareUI\Media\Textures\Alegre\]]
local ALEGRE_KEY = {
	mount = { 0.50, 0.82, 1.00 }, hearth = { 1.00, 0.85, 0.44 }, map = { 0.53, 0.94, 0.66 },
	bags = { 1.00, 0.72, 0.47 }, hub = { 0.64, 0.55, 1.00 }, drawer = { 1.00, 0.60, 0.84 },
	move = { 0.50, 0.91, 0.88 }, cal = { 1.00, 0.60, 0.54 }, apps = { 0.78, 0.66, 1.00 },
	click = { 1.00, 0.89, 0.48 },
}

-- ESTELAR: el marco de una tecla (base oscura con esquinas cortadas, brillo
-- interior y filo). Devuelve base, brillo y filo
local function EstelarKeyFrame(b)
	local base = b:CreateTexture(nil, "BACKGROUND")
	base:SetAllPoints()
	HUI:Slice(base, "cham_s_fill.tga", 8)
	base:SetVertexColor(0.024, 0.063, 0.11, 0.95)
	local glow = b:CreateTexture(nil, "BORDER")
	glow:SetTexture([[Interface\AddOns\HardwareUI\Media\Textures\Estelar\halo.tga]])
	glow:SetSize(KEY - 4, KEY - 4)
	glow:SetPoint("CENTER", 0, 3)
	glow:SetBlendMode("ADD")
	local edge = b:CreateTexture(nil, "ARTWORK")
	edge:SetAllPoints()
	HUI:Slice(edge, "cham_s_edge.tga", 8)
	local c = C.border
	glow:SetVertexColor(c[1], c[2], c[3], 0.30)
	edge:SetVertexColor(c[1], c[2], c[3], 1)
	return base, glow, edge
end

-- onClick: función (botón normal) · secure: tabla de atributos (botón seguro)
-- ALAS: teclas más grandes y su nombre legible (CX-1 fina tiene sitio)
local THIN_KEY, THIN_GAP, THIN_LABEL = 44, 10, 11
local function SizeKey(b, sz, lsz)
	b:SetSize(sz, sz)
	if b.huiTile then
		b.huiTile:SetSize(sz, sz)
	else
		local isz = math.floor(sz * KEY_ICON / KEY + 0.5)
		if b.huiIcon then b.huiIcon:SetSize(isz, isz) end
		if b.huiAcc then b.huiAcc:SetSize(isz, isz) end
	end
	local t = b.huiLabel
	if t then
		local f, cur, fl = t:GetFont()
		t.huiBaseSize = t.huiBaseSize or cur
		if f then t:SetFont(f, lsz and HUI:FS(lsz) or t.huiBaseSize, fl) end
		t.huiFitBase = nil
		HUI:FitText(t, sz + KGAP + (lsz and 8 or -2))
	end
end

local function CreateKey(parent, icon, label, onClick, tooltip, secure)
	local b
	if secure then
		b = CreateFrame("Button", "HardwareUI_Key" .. label, parent, "SecureActionButtonTemplate")
		b:RegisterForClicks("AnyUp")
		-- Actuar al SOLTAR el clic. Si no, con "ActionButtonUseKeyDown" activo
		-- (por defecto) el botón esperaría el clic "abajo" y nunca respondería.
		b:SetAttribute("useOnKeyDown", false)
		for k, v in pairs(secure) do b:SetAttribute(k, v) end
	else
		b = CreateFrame("Button", nil, parent)
	end
	b:SetSize(KEY, KEY)
	local active = onClick or secure
	-- ALEGRE v2 (2026-12-10): teclas «caramelo» ya pintadas, cada una de su
	-- color (Media\Textures\Alegre\key_*.tga); el nombre debajo, en ese color
	if HUI.isAlegre then
		local k = icon:gsub("^tac_", "")
		local col = ALEGRE_KEY[k] or { 1, 1, 1 }
		local tile = b:CreateTexture(nil, "ARTWORK")
		tile:SetTexture(ALEGRE_TEX .. "key_" .. k .. ".tga")
		tile:SetSize(KEY, KEY)
		tile:SetPoint("CENTER")
		if not active then tile:SetDesaturated(true) tile:SetAlpha(0.6) end
		b.huiIcon, b.huiTile = tile, tile
		local t = HUI:CreateText(parent, 8, { col[1], col[2], col[3], 1 }, true)
		t:SetPoint("TOP", b, "BOTTOM", 0, -2)
		t:SetText(label == "HUB-1" and "Hub" or (label:sub(1, 1) .. label:sub(2):lower()))
		HUI:FitText(t, KEY + KGAP - 2)
		b.huiLabel = t
		if onClick then b:SetScript("OnClick", onClick) end
		if active then
			-- sube un poco bajo el ratón y se hunde al pulsar
			b:HookScript("OnMouseDown", function() tile:SetPoint("CENTER", 0, -1) HUI:Sound("click") end)
			b:HookScript("OnMouseUp", function() tile:SetPoint("CENTER", 0, b:IsMouseOver() and 2 or 0) end)
		end
		b:SetScript("OnEnter", function(self)
			if active then tile:SetPoint("CENTER", 0, 2) end
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			if type(tooltip) == "function" then tooltip(self) else GameTooltip:AddLine(tooltip or label, 1, 1, 1) end
			if not active then GameTooltip:AddLine(L["Próximamente"], 0.6, 0.6, 0.6) end
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() tile:SetPoint("CENTER", 0, 0) GameTooltip_Hide() end)
		return b
	end
	-- ESTELAR (2026-12-10): tecla de esquinas cortadas con filo cian, brillo
	-- interior y glifo de trazo fino en blanco; el nombre debajo, sin códigos.
	-- Encima: filo y brillo más claros · pulsada: en ámbar · inactiva: gris
	if HUI.isEstelar then
		local k = icon:gsub("^tac_", "")
		local cy, am = C.border, C.accent
		local _, glow, edge = EstelarKeyFrame(b)
		-- iconos propios de las teclas (Estelar\k_*.tga, angulares)
		local g = b:CreateTexture(nil, "OVERLAY")
		g:SetTexture([[Interface\AddOns\HardwareUI\Media\Textures\Estelar\k_]] .. k .. ".tga")
		g:SetSize(KEY_ICON, KEY_ICON)
		g:SetPoint("CENTER")
		local t = HUI:CreateText(parent, 8, { 0.62, 0.85, 0.97, 1 }, true)
		t:SetPoint("TOP", b, "BOTTOM", 0, -2)
		t:SetText(label == "HUB-1" and "HUB" or label:upper())
		HUI:FitText(t, KEY + KGAP - 2)
		b.huiIcon, b.huiLabel = g, t
		local function Paint(state)
			if not active then
				edge:SetVertexColor(0.23, 0.29, 0.35, 1)
				glow:SetVertexColor(1, 1, 1, 0.03)
				g:SetVertexColor(0.34, 0.41, 0.48, 1)
				t:SetTextColor(0.34, 0.41, 0.48, 1)
				return
			end
			local c = state == "down" and am or cy
			if state == "over" then edge:SetVertexColor(0.61, 0.90, 1, 1)
			else edge:SetVertexColor(c[1], c[2], c[3], 1) end
			glow:SetVertexColor(c[1], c[2], c[3], (state == "down" and 0.55) or (state == "over" and 0.50) or 0.30)
			g:SetVertexColor(0.91, 0.965, 1, 1)
			t:SetTextColor(unpack(state == "down" and { am[1], am[2], am[3], 1 } or { 0.62, 0.85, 0.97, 1 }))
		end
		Paint()
		if onClick then b:SetScript("OnClick", onClick) end
		if active then
			b:HookScript("OnMouseDown", function() Paint("down") g:SetPoint("CENTER", 0, -1) HUI:Sound("click") end)
			b:HookScript("OnMouseUp", function() Paint(b:IsMouseOver() and "over" or nil) g:SetPoint("CENTER", 0, 0) end)
		end
		b:SetScript("OnEnter", function(self)
			if active then Paint("over") end
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			if type(tooltip) == "function" then tooltip(self) else GameTooltip:AddLine(tooltip or label, 1, 1, 1) end
			if not active then GameTooltip:AddLine(L["Próximamente"], 0.6, 0.6, 0.6) end
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() Paint() GameTooltip_Hide() end)
		return b
	end
	-- MINIMAL (2026-12-19): solo el glifo de trazo fino en blanco, sin tecla
	-- ni fondo; encima se tiñe del acento y al pulsar se hunde
	if HUI.isMinimal then
		local k = icon:gsub("^tac_", "")
		local g = b:CreateTexture(nil, "OVERLAY")
		g:SetTexture([[Interface\AddOns\HardwareUI\Media\Textures\Estelar\k_]] .. k .. ".tga")
		g:SetSize(KEY_ICON + 4, KEY_ICON + 4)
		g:SetPoint("CENTER")
		local t = HUI:CreateText(parent, 9, C.text, true)
		t:SetPoint("TOP", b, "BOTTOM", 0, -1)
		t:SetText(label == "HUB-1" and "HUB" or label:upper())
		HUI:FitText(t, KEY + KGAP - 2)
		b.huiIcon, b.huiLabel = g, t
		local function Paint(state)
			if not active then g:SetVertexColor(0.45, 0.47, 0.50, 0.8) t:SetTextColor(0.45, 0.47, 0.50, 1) return end
			local c = state and C.accent or C.text
			g:SetVertexColor(c[1], c[2], c[3], 1)
			t:SetTextColor(c[1], c[2], c[3], state and 1 or 0.85)
		end
		Paint()
		if onClick then b:SetScript("OnClick", onClick) end
		if active then
			b:HookScript("OnMouseDown", function() g:SetPoint("CENTER", 0, -1) HUI:Sound("click") end)
			b:HookScript("OnMouseUp", function() g:SetPoint("CENTER", 0, 0) end)
		end
		b:SetScript("OnEnter", function(self)
			if active then Paint("over") end
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			if type(tooltip) == "function" then tooltip(self) else GameTooltip:AddLine(tooltip or label, 1, 1, 1) end
			if not active then GameTooltip:AddLine(L["Próximamente"], 0.6, 0.6, 0.6) end
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() Paint() GameTooltip_Hide() end)
		return b
	end
	HUI:SlotBack(b) -- sin marco, como las ranuras de BANK A/B

	-- Iconos tácticos (Media\Icons\tac_*.tga): parte gris + detalle en acento
	local i = HUI:CreateIcon(b, icon, KEY_ICON, active and C.text or C.dim, "OVERLAY")
	i:SetPoint("CENTER")
	local acc = HUI:CreateIcon(b, icon .. "_acc", KEY_ICON, active and C.accent or C.dim, "OVERLAY")
	acc:SetPoint("CENTER", i)
	b.huiIcon, b.huiAcc = i, acc
	local t = HUI:CreateText(parent, 7, C.dim)
	t:SetPoint("TOP", b, "BOTTOM", 0, -2)
	t:SetText(label)
	HUI:FitText(t, KEY + KGAP - 2) -- con fuentes anchas "MOUNT"+"HEARTH" se pisaban
	b.huiLabel = t

	if onClick then b:SetScript("OnClick", onClick) end
	if active then
		b:HookScript("OnMouseDown", function() i:SetPoint("CENTER", 0, -1) HUI:Sound("click") end)
		b:HookScript("OnMouseUp", function() i:SetPoint("CENTER", 0, 0) end)
	end
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		if type(tooltip) == "function" then tooltip(self) else GameTooltip:AddLine(tooltip or label, 1, 1, 1) end
		if not active then GameTooltip:AddLine(L["Próximamente"], 0.6, 0.6, 0.6) end
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", GameTooltip_Hide)
	return b
end

---------------------------------------------------------------------------
-- MOUNT: montura o forma de viaje (chamán / druida)
---------------------------------------------------------------------------
local GHOST_WOLF, TRAVEL_FORM, CAT_FORM = 2645, 783, 768

local function KnownName(id)
	local known = (IsPlayerSpell and IsPlayerSpell(id)) or (IsSpellKnown and IsSpellKnown(id))
	if not known then return nil end
	return (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)) or (GetSpellInfo and GetSpellInfo(id))
end

-- Línea /cast con la forma: "moving" = sin condiciones de interior / combate
local function FormCast(moving)
	local _, class = UnitClass("player")
	local when = moving and "[nomounted]" or "[nomounted,indoors][nomounted,combat]"
	if class == "SHAMAN" then
		local gw = KnownName(GHOST_WOLF)
		if gw then return "/cast " .. when .. " " .. gw, gw end
	elseif class == "DRUID" then
		local travel, cat = KnownName(TRAVEL_FORM), KnownName(CAT_FORM)
		if not (travel or cat) then return nil end
		-- Forma de viaje no funciona en interiores: ahí, Forma felina
		local parts = {}
		if cat then parts[#parts + 1] = "[nomounted,indoors] " .. cat end
		if travel then parts[#parts + 1] = (moving and "[nomounted]" or "[nomounted,combat]") .. " " .. travel end
		local shown = travel and cat and (travel .. " / " .. cat) or travel or cat
		return "/cast " .. table.concat(parts, "; "), shown
	end
end

function Console:MountForm()
	local _, name = FormCast(false)
	return name
end

---------------------------------------------------------------------------
-- MOUNT: tu selección por tipo (HUB-1 > MOUNTS)
---------------------------------------------------------------------------
-- mountTypeID (GetMountInfoExtraByID) → TERRESTRE / VOLADORA / ACUÁTICA. Un
-- tipo que no está en ninguna lista cuenta como terrestre y voladora.
local GROUND_T = { [230] = true, [231] = true, [241] = true, [269] = true, [284] = true, [408] = true, [412] = true }
local FLYING_T = { [242] = true, [247] = true, [248] = true, [398] = true, [402] = true, [407] = true,
	[424] = true, [436] = true, [437] = true, [444] = true, [445] = true }
local WATER_T  = { [231] = true, [232] = true, [254] = true, [407] = true, [412] = true }

function Console:MountCfg()
	local db = HUI.db
	db.mounts = db.mounts or {}
	local m = db.mounts
	m.ground, m.fly, m.water = m.ground or {}, m.fly or {}, m.water or {}
	return m
end

function Console:MountType(id)
	local mt
	if C_MountJournal.GetMountInfoExtraByID then
		mt = select(5, C_MountJournal.GetMountInfoExtraByID(id))
	end
	local g, f, w = GROUND_T[mt], FLYING_T[mt], WATER_T[mt]
	if not (g or f or w) then g, f = true, true end
	return g and true or false, f and true or false, w and true or false
end

-- Tus monturas (conseguidas y de tu facción), por nombre:
-- { id, spell, name, icon, fav, ground, fly, water }
function Console:OwnedMounts()
	local out = {}
	if not (C_MountJournal and C_MountJournal.GetMountIDs) then return out end
	for _, id in ipairs(C_MountJournal.GetMountIDs()) do
		local name, spell, icon, _, _, _, fav, _, _, hide, collected = C_MountJournal.GetMountInfoByID(id)
		if name and collected and not hide then
			local g, f, w = self:MountType(id)
			out[#out + 1] = { id = id, spell = spell, name = name, icon = icon, fav = fav, ground = g, fly = f, water = w }
		end
	end
	table.sort(out, function(a, b) return a.name < b.name end)
	return out
end

-- Cuántas hay marcadas de cada tipo (solo las que existen en este cliente)
function Console:MountCounts()
	local m, n = self:MountCfg(), { ground = 0, fly = 0, water = 0 }
	if not (C_MountJournal and C_MountJournal.GetMountInfoByID) then return n end
	for k in pairs(n) do
		for id in pairs(m[k]) do
			if C_MountJournal.GetMountInfoByID(id) then n[k] = n[k] + 1 end
		end
	end
	return n
end

local function PickFrom(set)
	local pool = {}
	for id in pairs(set) do
		local name, _, _, _, usable, _, _, _, _, _, collected = C_MountJournal.GetMountInfoByID(id)
		if name and usable and collected then pool[#pool + 1] = id end
	end
	if #pool > 0 then return pool[math.random(#pool)] end
end

-- Nadando: acuática · donde se vuela: voladora · si no: terrestre. Si un tipo
-- no tiene ninguna marcada (o ninguna sirve aquí) prueba los otros; sin
-- ninguna, la favorita al azar de Blizzard. Montado: desmonta (no en vuelo).
function Console:SummonMount()
	if not (C_MountJournal and C_MountJournal.SummonByID) then return end
	if IsMounted() then
		if not (IsFlying and IsFlying()) then Dismount() end
		return
	end
	local m, id = self:MountCfg(), nil
	if m.mode ~= "FAV" then
		local canFly = (IsFlyableArea and IsFlyableArea()) or (IsAdvancedFlyableArea and IsAdvancedFlyableArea())
		local order
		if IsSwimming and IsSwimming() then
			order = canFly and { "water", "fly", "ground" } or { "water", "ground", "fly" }
		elseif canFly then
			order = { "fly", "ground" }
		else
			order = { "ground", "fly" }
		end
		for _, k in ipairs(order) do
			id = PickFrom(m[k])
			if id then break end
		end
	end
	C_MountJournal.SummonByID(id or 0)
end
function HardwareUI_Mount() Console:SummonMount() end

function Console:MountMacro(moving)
	local mount = "/run HardwareUI_Mount()"
	local cast = FormCast(moving)
	if not cast then return mount end
	local stop = moving and "/stopmacro [nomounted]" or "/stopmacro [nomounted,indoors][nomounted,combat]"
	return cast .. "\n" .. stop .. "\n" .. mount
end

---------------------------------------------------------------------------
-- Estadísticas de experiencia
---------------------------------------------------------------------------
local stats = {
	sessionStart = GetTime(),
	xpGained = 0,
	lastXP = nil,
	lastMax = nil,
	kills = 0, killXP = 0,      -- media de XP por muerte (heurística)
	levelPlayed = nil,           -- segundos jugados en este nivel (servidor)
	levelPlayedAt = nil,         -- GetTime() en el que se recibió
}
HUI.sessionStats = stats -- también lo lee EXTRAS de CP-1 (ESTELAR)

local function FormatTime(sec)
	if not sec or sec ~= sec or sec == math.huge then return "--" end
	sec = floor(sec)
	if sec >= 3600 then return format("%dH %02dM", sec / 3600, (sec % 3600) / 60) end
	if sec >= 60 then return format("%dM %02dS", sec / 60, sec % 60) end
	return sec .. "S"
end

local function FormatNumber(n)
	if n >= 1e6 then return format("%.1fM", n / 1e6) end
	if n >= 1e3 then return format("%.1fK", n / 1e3) end
	return tostring(floor(n))
end

-- Pide el tiempo jugado sin que Blizzard lo escriba en el chat
local function RequestPlayedSilently()
	local frames = {}
	for i = 1, (NUM_CHAT_WINDOWS or 10) do
		local cf = _G["ChatFrame" .. i]
		if cf and cf:IsEventRegistered("TIME_PLAYED_MSG") then
			cf:UnregisterEvent("TIME_PLAYED_MSG")
			table.insert(frames, cf)
		end
	end
	stats.restoreFrames = frames
	RequestTimePlayed()
end

local function OnPlayed(_, levelSeconds)
	stats.levelPlayed, stats.levelPlayedAt = levelSeconds, GetTime()
	-- (copia local: si llegan dos mensajes seguidos, el segundo temporizador
	-- ya no encuentra la lista y fallaba con ipairs(nil))
	local frames = stats.restoreFrames
	stats.restoreFrames = nil
	if frames then
		C_Timer.After(0.5, function()
			for _, cf in ipairs(frames) do cf:RegisterEvent("TIME_PLAYED_MSG") end
		end)
	end
end

local function OnXPChanged()
	local cur, max = UnitXP("player"), UnitXPMax("player")
	if stats.lastXP then
		local delta
		if max ~= stats.lastMax then
			delta = (stats.lastMax - stats.lastXP) + cur -- subió de nivel
		else
			delta = cur - stats.lastXP
		end
		if delta > 0 then
			stats.xpGained = stats.xpGained + delta
			-- Ganancias pequeñas (<3% del nivel) se cuentan como muertes
			if delta < max * 0.03 then
				stats.kills = stats.kills + 1
				stats.killXP = stats.killXP + delta
			end
		end
	end
	stats.lastXP, stats.lastMax = cur, max
end

---------------------------------------------------------------------------
-- Construcción
---------------------------------------------------------------------------
function Console:Build()
	local panel = HUI:CreatePanel("HardwareUI_Console", UIParent, { code = "CX-1", title = "Console" })
	panel:SetSize(WIDTH, HEIGHT) -- el tamaño real lo pone ApplyLayout
	panel:SetFrameStrata("LOW")
	self.panel = panel

	-- Cabecera derecha: PAGE ●○○○○○ 01 · LV 27 78.0%
	self.lvText = HUI:CreateText(panel, 10, C.text, true)
	-- apoyado desde abajo: con letra más grande crece hacia arriba y su
	-- subrayado nunca toca la regla de la cabecera (y = -20)
	self.lvText:SetPoint("BOTTOMRIGHT", panel, "TOPRIGHT", -PAD, -15)
	local ul = HUI:CreateLine(panel, { C.ink[1], C.ink[2], C.ink[3], 0.5 })
	ul:SetPoint("TOPLEFT", self.lvText, "BOTTOMLEFT", -8, -2)
	ul:SetPoint("TOPRIGHT", self.lvText, "BOTTOMRIGHT", 0, -2)
	self.lvLine = ul

	local pageNum = HUI:CreateText(panel, 10, C.text, true)
	pageNum:SetPoint("RIGHT", self.lvText, "LEFT", -24, 0)
	pageNum:SetText("01")
	self.pageNum = pageNum
	self.pageLeds = {}
	local prev = pageNum
	for i = 6, 1, -1 do
		local led = HUI:CreateLED(panel, 4)
		led:SetPoint("RIGHT", prev, "LEFT", i == 6 and -8 or -3, 0)
		led:SetState(i == 1 and "on" or "off")
		self.pageLeds[i] = led
		prev = led
	end
	local pageLabel = HUI:CreateText(panel, 9, C.dim)
	pageLabel:SetPoint("RIGHT", prev, "LEFT", -5, 0)
	pageLabel:SetText("PAGE")
	-- PAGE no se usa: se oculta (ActionBars sigue actualizándolo sin verse)
	pageLabel:Hide()
	pageNum:Hide()
	for _, led in pairs(self.pageLeds) do led:Hide() end

	-- Teclas izquierdas
	local left = CreateFrame("Frame", nil, panel)
	left:SetSize(KEYS_W, BANKS_H)
	left:SetPoint("TOPLEFT", PAD, -(BANKS_TOP + LABEL_H))
	-- MOUNT: botón seguro con macro. Chamán / druida: donde no se puede montar
	-- (interior, combate o en movimiento) usa Lobo fantasma / Forma de viaje
	-- (Forma felina en interiores); si no, la montura favorita aleatoria.
	local k1 = CreateKey(left, "tac_mount", "MOUNT", nil, function()
		local n = Console:MountCounts()
		if Console:MountCfg().mode ~= "FAV" and n.ground + n.fly + n.water > 0 then
			GameTooltip:AddLine(L["Tu selección: acuática nadando, voladora donde se vuela, terrestre en el resto"], 1, 1, 1, true)
			GameTooltip:AddLine(string.format(L["Marcadas: %d terrestres · %d voladoras · %d acuáticas"], n.ground, n.fly, n.water), 0.6, 0.6, 0.6)
		else
			GameTooltip:AddLine(L["Montura favorita aleatoria"], 1, 1, 1)
		end
		GameTooltip:AddLine(L["Elige las monturas en HUB-1 > MOUNTS"], 0.6, 0.6, 0.6)
		local form = Console:MountForm()
		if form then
			GameTooltip:AddLine(L["Donde no se puede montar (interior, combate o en movimiento): "] .. form, 0.6, 0.6, 0.6, true)
		end
	end, { type = "macro", macrotext = Console:MountMacro(false) })
	k1:SetPoint("TOPLEFT")
	-- Al hacer clic (fuera de combate) se elige la versión "en movimiento"
	-- si corres o caes: montar fallaría, la forma es instantánea.
	k1:SetScript("PreClick", function(self)
		if InCombatLockdown() then return end
		local moving = (GetUnitSpeed("player") or 0) > 0 or (IsFalling and IsFalling())
		self:SetAttribute("macrotext", Console:MountMacro(moving))
	end)
	self.mountKey = k1
	-- Para el clic EN combate (ahí PreClick no puede cambiarlo): al día con
	-- los hechizos aprendidos
	local mev = CreateFrame("Frame")
	HUI:SafeRegister(mev, "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED", "PLAYER_REGEN_ENABLED")
	mev:SetScript("OnEvent", function()
		if not InCombatLockdown() then k1:SetAttribute("macrotext", Console:MountMacro(false)) end
	end)
	-- HEARTH pasó a IP-1 (2026-12-22): celda segura a la derecha del micromenú.
	-- La lógica (piedra al azar o fijada, menú de teletransportes) sigue aquí.
	if HUI.modules.DataBar and HUI.modules.DataBar.hearthBtn then
		self.hearthKey = HUI.modules.DataBar.hearthBtn
	end
	local k3 = CreateKey(left, "tac_map", "MAP", function() ToggleWorldMap() end, L["Mapa del mundo"])
	k3:SetPoint("TOPLEFT", 0, -(KEY + 16))
	local k4 = CreateKey(left, "tac_bags", "BAGS", function() ToggleAllBags() end, L["Bolsas"])
	k4:SetPoint("TOPRIGHT", 0, -(KEY + 16))

	-- Teclas derechas
	local right = CreateFrame("Frame", nil, panel)
	right:SetSize(KEYS_W, BANKS_H)
	right:SetPoint("TOPRIGHT", -PAD, -(BANKS_TOP + LABEL_H))
	local k5 = CreateKey(right, "tac_drawer", "DRAWER", function()
		if HUI.ToggleDrawer then HUI:ToggleDrawer() end
	end, L["Drawer: calendario, temporizador, volumen, CPU y ajustes"])
	k5:SetPoint("TOPLEFT")
	local k6 = CreateKey(right, "tac_move", "MOVE", function()
		HUI:SetLocked(not HUI.db.locked)
	end, L["Mover paneles (desbloquear/bloquear)"])
	k6:SetPoint("TOPRIGHT")
	local k7 = CreateKey(right, "tac_cal", "CAL", function()
		if ToggleCalendar then ToggleCalendar() end
	end, L["Calendario"])
	k7:SetPoint("TOPLEFT", 0, -(KEY + 16))
	-- MENU: ranura donde el módulo MN-1 coloca el botón REAL del menú del
	-- juego (Midnight no deja que un addon "haga clic" en él por código).
	local k8 = CreateFrame("Frame", nil, right)
	k8:SetSize(KEY, KEY)
	k8:SetPoint("TOPRIGHT", 0, -(KEY + 16))
	local k8label = HUI:CreateText(right, 7, C.dim)
	k8label:SetPoint("TOP", k8, "BOTTOM", 0, -2)
	k8label:SetText("MENU")
	if HUI.isEstelar then
		-- ESTELAR: la ranura con el marco de las demás teclas (el botón real va encima)
		EstelarKeyFrame(k8)
		HUI:SetFont(k8label, 8, true)
		k8label:SetTextColor(0.62, 0.85, 0.97, 1)
	end
	HUI:FitText(k8label, KEY + KGAP - 2)
	k8.huiLabel = k8label
	self.menuSlot = k8
	local menuMod = HUI.modules.Menu
	if menuMod and menuMod.SetExternalSlot and MainMenuMicroButton then
		menuMod:SetExternalSlot(MainMenuMicroButton, k8)
	end

	-- APPS (accesos de addons): tecla de CX-1 solo con el diseño A / B
	local apps = CreateKey(right, "tac_apps", "APPS", function()
		if HUI.BindingAction then HUI:BindingAction("APPS") end
	end, function()
		GameTooltip:AddLine(L["Accesos de addons"], 1, 1, 1)
		GameTooltip:AddLine(L["Compartimento, LibDataBroker y botones del minimapa"], 0.6, 0.6, 0.6)
	end)
	self.appsKey = apps
	-- HUB-1 (configuración; antes el engranaje de MN-1) y CLICK CAST
	local hub = CreateKey(left, "tac_hub", "HUB-1", function()
		if HUI.ToggleConfig then HUI:ToggleConfig() end
	end, function()
		GameTooltip:AddLine(L["HardwareUI · configuración"], 1, 1, 1)
		GameTooltip:AddLine(L["Clic derecho sobre un panel = sus ajustes"], 0.6, 0.6, 0.6)
	end)
	local click = CreateKey(right, "tac_click", "CLICK", function()
		if HUI.ToggleConfig then HUI:ToggleConfig("CLICK CAST") end
	end, function()
		GameTooltip:AddLine("Click cast", 1, 1, 1)
		GameTooltip:AddLine(L["Hechizos y macros a botones del ratón o teclas"], 0.6, 0.6, 0.6)
	end)
	self.hubKey, self.clickKey = hub, click
	self.keys = { left = left, right = right, l = { k1, k3, k4, hub }, r = { k5, k6, k7, k8, click },
		apps = apps, click = click }

	-- Hueco del minimapa (diseño A / B: el módulo NV-1 mete aquí el minimapa)
	local zone = HUI:TacFont(HUI:CreateText(panel, 11, C.text, true), 11)
	zone:SetJustifyH("LEFT")
	self.mapZone = zone
	local hole = CreateFrame("Frame", "HardwareUI_ConsoleMap", panel)
	HUI:SlotBack(hole) -- hundido mientras el mapa no esté
	self.mapHole = hole

	-- Bancos de ranuras: [1] = BANK B · [2] = BANK A · MAIN
	self.slots = {}
	self.bankSlots = { {}, {} }
	self.bankHead = {}
	for row, label in ipairs({ "BANK B", "BANK A  ·  MAIN" }) do
		local t = HUI:CreateText(panel, 8, C.dim)
		t:SetText(label)
		local line = HUI:CreateLine(panel)
		self.bankHead[row] = { t = t, line = line }
		for _ = 1, COLS do
			local s = CreateFrame("Frame", nil, panel)
			HUI:SlotBack(s)
			table.insert(self.slots, s)
			table.insert(self.bankSlots[row], s)
		end
	end

	-- Filas extra (diseño A / B): bajo cada banco, una barra EX propia
	-- (HUB-1 > BARS > DISEÑO DE CX-1 > 3.ª FILA BANK A / BANK B). Hasta 12
	-- ranuras por lado: 6 por fila (3.ª y, si hace falta, 4.ª)
	self.extraSlots = { A = {}, B = {} }
	for _, side in ipairs({ "A", "B" }) do
		for i = 1, COLS do
			local s = CreateFrame("Frame", nil, panel)
			HUI:SlotBack(s)
			s:Hide()
			self.extraSlots[side][i] = s
		end
	end

	-- Tira de estadísticas
	local strip = CreateFrame("Frame", nil, panel)
	strip:SetPoint("BOTTOMLEFT", PAD, PAD)
	strip:SetPoint("BOTTOMRIGHT", -PAD, PAD)
	strip:SetHeight(18)
	self.stat = {}
	-- Ancho de cada celda según lo que necesita (etiqueta + valor más largo
	-- esperado): THIS LEVEL / SESSION llevan tiempos largos, RESTED solo "100%"
	local defs = { { "xphr", "XP/HR", "888.8K" }, { "tolevel", "TO LEVEL", "88H 88M" },
		{ "thislevel", "THIS LEVEL", "88H 88M" }, { "session", "SESSION", "88H 88M" },
		{ "rested", "RESTED", "150%" }, { "kills", "KILLS TO LV", "8888" } }
	local need, total = {}, 0
	-- ALEGRE: rótulos en español y cada valor de su color
	-- ESTELAR: los mismos rótulos en mayúsculas y cada valor de su color
	local ES = HUI.isEstelar and {
		xphr = { L["XP/h"]:upper(), { 0.235, 0.784, 1.00 } }, tolevel = { L["Al nivel"]:upper(), { 0.24, 0.55, 1.00 } },
		thislevel = { L["Este nivel"]:upper(), { 0.17, 0.82, 0.36 } }, session = { L["Sesión"]:upper(), { 1.00, 0.71, 0.24 } },
		rested = { L["Descanso"]:upper(), { 1.00, 0.48, 0.72 } }, kills = { L["Muertes al nivel"]:upper(), { 1.00, 0.35, 0.29 } },
	}
	local AL = ES or HUI.isAlegre and {
		xphr = { L["XP/h"], { 0.64, 0.55, 1.00 } }, tolevel = { L["Al nivel"], { 0.50, 0.82, 1.00 } },
		thislevel = { L["Este nivel"], { 0.53, 0.94, 0.66 } }, session = { L["Sesión"], { 1.00, 0.85, 0.44 } },
		rested = { L["Descanso"], { 1.00, 0.60, 0.84 } }, kills = { L["Muertes al nivel"], { 1.00, 0.60, 0.54 } },
	}
	for i, d in ipairs(defs) do
		local al = AL and AL[d[1]]
		local l = HUI:CreateText(strip, 9, C.dim, al and true)
		l:SetText(al and al[1] or d[2])
		local v = HUI:CreateText(strip, 13, al and al[2] or C.text, true)
		v:SetText(d[3])
		need[i] = { l = l, v = v, w = l:GetStringWidth() + v:GetStringWidth() + 22 }
		total = total + need[i].w
	end
	self.strip = { frame = strip, cells = need, dots = {} }
	-- 2026-12-19: la experiencia (nivel, % y la tira XP/H, AL NIVEL, ESTE
	-- NIVEL, SESIÓN, DESCANSO, MUERTES) pasó a la celda XP de IP-1 con todo
	-- en su tooltip; aquí se sigue calculando (HUI:AddXPTooltip) sin mostrarse
	strip:Hide()
	for i = 2, #defs do
		local dot = strip:CreateTexture(nil, "ARTWORK")
		dot:SetTexture(M.white)
		dot:SetVertexColor(unpack(C.dim))
		dot:SetSize(2, 2)
		self.strip.dots[i] = dot
	end
	for i, d in ipairs(defs) do
		need[i].v:SetJustifyH("RIGHT")
		need[i].v:SetText("--")
		self.stat[d[1]] = need[i].v
	end
	self:ApplyLayout()

	-- (la barra de XP pasó a UF-1: línea bajo la etiqueta de nivel, con su tooltip)

	HUI:MakeMovable(panel, "console", { "BOTTOM", "BOTTOM", 0, 12 }, { label = "CX-1  ·  CONSOLE" })
	-- MOVE queda por encima de la capa de desbloqueo para poder volver a pulsarla
	k6:SetFrameLevel(panel:GetFrameLevel() + 30)
	-- Fuera durante los duelos de mascotas (Blizzard muestra su propia interfaz)
	-- (SIN CX-1: oculta del todo)
	self.panelBuilt = true
	if self.layout and self.layout.none then
		panel:Hide()
	else
		RegisterStateDriver(panel, "visibility", "[petbattle] hide; show")
	end

	self:UpdateHearth(true)
	local hev = CreateFrame("Frame")
	HUI:SafeRegister(hev, "BAG_UPDATE_DELAYED", "TOYS_UPDATED", "NEW_TOY_ADDED", "PLAYER_REGEN_ENABLED")
	hev:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
	hev:SetScript("OnEvent", function(_, event, _, _, spellID)
		if event == "UNIT_SPELLCAST_SUCCEEDED" then
			-- ¿Se usó la piedra elegida? → otra al azar para la próxima vez
			local pick = Console.hearthPick
			if pick and not IsSecret(spellID) then
				local used
				local _, sid = C_Item.GetItemSpell(pick.toy or pick.item)
				used = (sid and sid == spellID) or (pick.item == 6948 and spellID == 8690)
				if used then C_Timer.After(1, function() Console:UpdateHearth(true) end) end
			end
			return
		end
		Console:UpdateHearth()
	end)

	-- Eventos
	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "PLAYER_ENTERING_WORLD", "PLAYER_XP_UPDATE", "PLAYER_LEVEL_UP",
		"UPDATE_EXHAUSTION", "TIME_PLAYED_MSG")
	ev:SetScript("OnEvent", function(_, event, ...)
		if event == "TIME_PLAYED_MSG" then
			OnPlayed(...)
		elseif event == "PLAYER_LEVEL_UP" then
			stats.levelPlayed, stats.levelPlayedAt = 0, GetTime()
		elseif event == "PLAYER_XP_UPDATE" then
			OnXPChanged()
		elseif event == "PLAYER_ENTERING_WORLD" then
			local isLogin, isReload = ...
			if (isLogin or isReload) and not stats.levelPlayed then
				C_Timer.After(3, RequestPlayedSilently)
			end
			OnXPChanged()
		end
		Console:UpdateXP()
	end)

	C_Timer.NewTicker(1, function() Console:UpdateStats() end)
	self:UpdateXP()
end

---------------------------------------------------------------------------
-- Diseño EN VIVO (HUB-1 > BARS > DISEÑO DE CX-1). Mueve ranuras, teclas y el
-- hueco del minimapa y cambia el tamaño del panel. CX-1 contiene botones de
-- acción (seguros): solo fuera de combate; en combate espera a salir.
---------------------------------------------------------------------------
local function Place(f, ...) f:ClearAllPoints() f:SetPoint(...) end

function Console:LayoutStrip(width)
	local st = self.strip
	if not st then return end
	local total = 0
	for _, c in ipairs(st.cells) do total = total + c.w end
	local avail, x = width - PAD * 2, 0
	for i, c in ipairs(st.cells) do
		local cellW = c.w * avail / total
		-- Celda: ETIQUETA a la izquierda · VALOR pegado al borde derecho; solo
		-- se achican si de verdad no caben
		Place(c.l, "LEFT", st.frame, "LEFT", x + 4, 0)
		HUI:FitText(c.l, cellW * 0.55)
		Place(c.v, "RIGHT", st.frame, "LEFT", x + cellW - 10, 0)
		HUI:AutoFit(c.v, cellW - c.l:GetStringWidth() - 18)
		if st.dots[i] then Place(st.dots[i], "CENTER", st.frame, "LEFT", x - 4, 0) end
		x = x + cellW
	end
end

-- Tamaño y espacio de las ranuras de un banco (row 1 = BANK B · barra 2,
-- row 2 = BANK A · MAIN · barra 1). HUB-1 > BARS > BARRA 1 / 2 con
-- UBICACIÓN EN CX-1: TAMAÑO DE BOTÓN y ESPACIO (cxSize / cxGap); sin
-- ajuste, el del diseño (37 · A 37 · B 42) y 3 de espacio.
function Console:BankSize(row)
	local LY = LAYOUTS[HUI:ConsoleLayout()]
	local ab = HUI.modules.ActionBars
	local ok, cfg = pcall(function() return ab:FreeCfg(row == 1 and "bar2" or "bar1") end)
	cfg = ok and cfg or {}
	-- BANK B sin ajuste propio sigue a BANK A (si no, al dar tamaño solo a
	-- MAIN los dos bancos quedan desparejos)
	local base = {}
	if row == 1 then
		local okA, cA = pcall(function() return ab:FreeCfg("bar1") end)
		base = okA and cA or {}
	end
	local sz = tonumber(cfg.cxSize) or tonumber(base.cxSize) or (LY and LY.slot or SLOT)
	local g = tonumber(cfg.cxGap) or tonumber(base.cxGap) or SGAP
	return math.max(20, math.min(56, sz)), math.max(0, math.min(12, g))
end

-- Barras EX bajo BANK A y bajo BANK B (solo con el diseño A / B), o nil
local function ValidBar(k) return (type(k) == "string" and k:match("^bar[3-8]$")) and k or nil end
function Console:ExtraBars()
	local c = HUI.db.console
	local LY = LAYOUTS[HUI:ConsoleLayout()]
	if not (c and LY) or LY.thin or LY.none then return end
	-- antes era una sola barra repartida entre los dos bancos
	if c.extraBar then c.extraA, c.extraBar = c.extraA or c.extraBar, nil end
	local a, b = ValidBar(c.extraA), ValidBar(c.extraB)
	if a and a == b then b = nil end
	return a, b
end

-- ¿Cuántos botones de la barra EX van a CX-1? (su ajuste BOTONES)
local function ExtraCount(key)
	if not key then return 0 end
	local ab = HUI.modules.ActionBars
	local ok, cfg = pcall(function() return ab:FreeCfg(key) end)
	cfg = ok and cfg or {}
	if cfg.shown == false then return 0 end
	return math.max(0, math.min(COLS, tonumber(cfg.buttons) or COLS))
end

-- ¿Esta barra está en CX-1 (fila extra)? Para HUB-1 (BOTONES rehace el alto)
function Console:IsExtra(key)
	local a, b = self:ExtraBars()
	return key ~= nil and (key == a or key == b)
end

function Console:ApplyLayout()
	local panel = self.panel
	if not panel then return end
	if InCombatLockdown() then
		if not self.layoutWait then
			self.layoutWait = CreateFrame("Frame")
			self.layoutWait:SetScript("OnEvent", function(f)
				f:UnregisterAllEvents()
				Console:ApplyLayout()
			end)
		end
		self.layoutWait:RegisterEvent("PLAYER_REGEN_ENABLED")
		return HUI:Print(L["Se aplicará al salir de combate."])
	end
	local LY = LAYOUTS[HUI:ConsoleLayout()]
	self.layout = LY
	-- Tamaño y espacio de cada banco: HUB-1 > BARS > BARRA 1 / 2 (en CX-1)
	local sB, gB = self:BankSize(1) -- BANK B (barra 2)
	local sA, gA = self:BankSize(2) -- BANK A · MAIN (barra 1)
	local function BW(sz, g, cols) return cols * sz + (cols - 1) * g end
	local width, height, keyY, mapX
	-- Arriba de los bancos (A / B): pegados a las teclas, no al techo; el
	-- rótulo BANK A / B solo ocupa sitio en TÁCTICO (2026-12-21)
	local tac = not (HUI.isAlegre or HUI.isEstelar or HUI.isMinimal)
	local bankTop, lab = BANKS_TOP, (tac or not LY) and LABEL_H or 0
	local exA, exB = self:ExtraBars()
	local nA, nB = ExtraCount(exA), ExtraCount(exB)
	local rowsA, rowsB = 2 + math.ceil(nA / 6), 2 + math.ceil(nB / 6)
	local nKeys = #self.keys.l + 6
	local thin = LY ~= nil and (LY.thin or LY.none)
	local TK, TG = thin and THIN_KEY or KEY, thin and THIN_GAP or KGAP
	local thinKeysW = nKeys * TK + (nKeys - 1) * TG + TG * 2
	do
		local K0 = self.keys
		for _, k in ipairs(K0.l) do SizeKey(k, TK, thin and THIN_LABEL) end
		for _, k in ipairs({ K0.apps, K0.click, K0.r[1], K0.r[2], K0.r[3], K0.r[4] }) do SizeKey(k, TK, thin and THIN_LABEL) end
	end
	if thin then
		-- ALAS: una fila de teclas grandes centrada y la tira de XP
		width = math.max(600, PAD * 2 + thinKeysW)
		keyY = HEAD_H + 8
		height = keyY + TK + 18 + 8 + 8 -- (sin la tira de XP: pasó a IP-1)
	elseif LY then
		local wA, wB = BW(sA, gA, 6), BW(sB, gB, 6)
		local bankH = math.max(rowsA * sA + (rowsA - 1) * gA, rowsB * sB + (rowsB - 1) * gB)
		local bankBottom = BANKS_TOP + lab + bankH
		local bottom = math.max(MAP_TOP + LY.map, bankBottom + 8 + KEY + 9)
		-- B: teclas pegadas a los bancos (sin el hueco hasta el fondo del mapa)
		keyY = LY.keysUnder and (bankBottom + 8) or (bottom - (KEY + 9))
		bankTop = math.max(BANKS_TOP, keyY - 8 - bankH - lab)
		mapX = PAD + wA + MAP_GAP
		width = mapX + LY.map + MAP_GAP + wB + PAD
		height = bottom + 8 + 8
	else
		local bw = math.max(BW(sB, gB, 12), BW(sA, gA, 12))
		width = PAD + KEYS_W + GAP + bw + GAP + KEYS_W + PAD
		height = BANKS_TOP + (LABEL_H + sB) + 4 + (LABEL_H + sA) + 8 + 2
	end
	panel:SetSize(width, height)

	-- Teclas
	local K = self.keys
	-- Siempre por encima de lo demás de CX-1 (y de marcos invisibles de otros
	-- que caigan encima): si no, solo respondían en un punto muy fino
	local pst = panel:GetFrameStrata()
	local kst = (pst == "BACKGROUND" or pst == "LOW") and "MEDIUM" or pst
	for _, side in ipairs({ K.left, K.right }) do
		side:SetFrameStrata(kst)
		side:SetFrameLevel(panel:GetFrameLevel() + 30)
	end
	K.apps:SetShown(LY ~= nil)
	K.apps.huiLabel:SetShown(LY ~= nil)
	if LY then
		-- en fila bajo cada banco; APPS la primera de la derecha
		-- (ALAS: las dos mitades juntas y centradas)
		K.left:SetSize(#K.l * TK + (#K.l - 1) * TG, TK + 12)
		local x0 = LY.thin and math.floor((width - thinKeysW) / 2) or PAD
		Place(K.left, "TOPLEFT", panel, "TOPLEFT", x0, -keyY)
		for i, k in ipairs(K.l) do Place(k, "TOPLEFT", K.left, "TOPLEFT", (i - 1) * (TK + TG), 0) end
		K.right:SetSize(6 * TK + 5 * TG, TK + 12)
		if LY.thin then
			Place(K.right, "TOPRIGHT", panel, "TOPLEFT", x0 + thinKeysW, -keyY)
		else
			Place(K.right, "TOPRIGHT", panel, "TOPRIGHT", -PAD, -keyY)
		end
		for i, k in ipairs({ K.apps, K.click, K.r[1], K.r[2], K.r[3], K.r[4] }) do
			Place(k, "TOPLEFT", K.right, "TOPLEFT", (i - 1) * (TK + TG), 0)
		end
	end
	-- Solo APPS (A / B): fuera las demás teclas y sus nombres; el botón MENU
	-- del juego vuelve al micromenú
	local off = self:KeysOff(LY)
	K.left:SetShown(not off)
	for _, k in ipairs({ K.click, K.r[1], K.r[2], K.r[3], K.r[4] }) do
		k:SetShown(not off)
		if k.huiLabel then k.huiLabel:SetShown(not off) end
	end
	-- Solo APPS: la tecla va DENTRO del minimapa (esquina inferior izquierda;
	-- el botón de la expansión pasa a la derecha), pequeña, sin nombre y sobre
	-- un círculo oscuro (2026-12-22)
	local apps = K.apps
	local inMap = off and LY ~= nil and not LY.thin and self.mapHole
	-- SIN CX-1: la tecla vive en el hueco del mapa (la consola está oculta)
	local appsParent = (inMap and LY.none) and self.mapHole or K.right
	if apps:GetParent() ~= appsParent then apps:SetParent(appsParent) end
	if inMap then
		if not apps.huiMapBack then
			local bk = apps:CreateTexture(nil, "BACKGROUND", nil, -7)
			bk:SetTexture(M.path .. [[Textures\port_circle.tga]])
			bk:SetVertexColor(0, 0, 0, 0.75)
			bk:SetPoint("CENTER")
			apps.huiMapBack = bk
		end
		local sz = 26
		SizeKey(apps, sz)
		apps.huiMapBack:SetSize(sz + 4, sz + 4)
		apps.huiMapBack:Show()
		apps.huiLabel:Hide()
		Place(apps, "BOTTOMLEFT", self.mapHole, "BOTTOMLEFT", 5, 5)
		apps:SetFrameStrata(Minimap:GetFrameStrata() == "BACKGROUND" and "LOW" or Minimap:GetFrameStrata())
		apps:SetFrameLevel(Minimap:GetFrameLevel() + 20)
	elseif apps.huiMapBack then
		apps.huiMapBack:Hide()
		apps:SetFrameStrata(K.right:GetFrameStrata())
		apps:SetFrameLevel(K.right:GetFrameLevel() + 1)
	end
	local menuMod = HUI.modules.Menu
	if menuMod and menuMod.SetExternalSlot and MainMenuMicroButton and self.menuSlot then
		menuMod:SetExternalSlot(MainMenuMicroButton, (not off) and self.menuSlot or nil)
	end
	if not LY then
		-- 3 × 2 a cada lado (clásico)
		for _, side in ipairs({ { K.left, K.l, "TOPLEFT", PAD }, { K.right, K.r, "TOPRIGHT", -PAD } }) do
			local f, list = side[1], side[2]
			f:SetSize(KEYS_W, BANKS_H)
			Place(f, side[3], panel, side[3], side[4], -(BANKS_TOP + LABEL_H))
			for i, k in ipairs(list) do
				local c, r = (i - 1) % 3, math.floor((i - 1) / 3)
				Place(k, "TOPLEFT", f, "TOPLEFT", c * (KEY + KGAP), -r * (KEY + 12))
			end
		end
	end

	-- Bancos
	for row = 1, 2 do
		local head, list = self.bankHead[row], self.bankSlots[row]
		local t, line = head.t, head.line
		local sz, g = sB, gB
		if row == 2 then sz, g = sA, gA end
		local bankW
		-- ALAS: sin bancos (las barras 1 y 2 están en sus paneles)
		local thin = LY ~= nil and (LY.thin or LY.none)
		-- el rótulo BANK A / BANK B solo en TÁCTICO (2026-12-21)
		local tac = not (HUI.isAlegre or HUI.isEstelar or HUI.isMinimal)
		t:SetShown(tac and not thin)
		line:SetShown(tac and not thin)
		for _, sl in ipairs(list) do if thin then sl:Hide() end end
		if thin then
			bankW = 1
		elseif LY then
			-- BANK A · MAIN a la izquierda, BANK B a la derecha, 2 filas de 6
			bankW = BW(sz, g, 6)
			local onLeft = row == 2
			local x, y = onLeft and PAD or (width - PAD - bankW), -bankTop
			if onLeft then
				Place(t, "TOPLEFT", panel, "TOPLEFT", x, y - 1)
				Place(line, "LEFT", t, "RIGHT", 6, 0)
			else
				Place(t, "TOPRIGHT", panel, "TOPLEFT", x + bankW, y - 1)
				Place(line, "RIGHT", t, "LEFT", -6, 0)
			end
			for i, sl in ipairs(list) do
				local c, r = (i - 1) % 6, math.floor((i - 1) / 6)
				sl:SetSize(sz, sz)
				Place(sl, "TOPLEFT", panel, "TOPLEFT", x + c * (sz + g), y - lab - r * (sz + g))
			end
		else
			-- una fila de 12 cada uno, BANK B arriba
			bankW = BW(sz, g, 12)
			local x = PAD + KEYS_W + GAP
			local y = (row == 1) and -BANKS_TOP or -(BANKS_TOP + LABEL_H + sB + 4)
			Place(t, "TOPLEFT", panel, "TOPLEFT", x, y - 1)
			Place(line, "LEFT", t, "RIGHT", 6, 0)
			for c, sl in ipairs(list) do
				sl:SetSize(sz, sz)
				Place(sl, "TOPLEFT", panel, "TOPLEFT", x + (c - 1) * (sz + g), y - LABEL_H)
			end
		end
		if not thin then line:SetWidth(math.max(1, bankW - t:GetStringWidth() - 6)) end
	end

	-- Filas extra: bajo BANK A (izquierda) y bajo BANK B (derecha)
	for _, side in ipairs({ { "A", nA, sA, gA, PAD }, { "B", nB, sB, gB, width - PAD - BW(sB, gB, 6) } }) do
		local n, sz, g, x0 = side[2], side[3], side[4], side[5]
		for i, sl in ipairs(self.extraSlots[side[1]]) do
			local on = LY ~= nil and i <= n
			sl:SetShown(on)
			if on then
				local c, r = (i - 1) % 6, math.floor((i - 1) / 6)
				sl:SetSize(sz, sz)
				Place(sl, "TOPLEFT", panel, "TOPLEFT", x0 + c * (sz + g), -(bankTop + lab + (2 + r) * (sz + g)))
			end
		end
	end

	-- Hueco del minimapa
	local hole, zone = self.mapHole, self.mapZone
	local docked = LY ~= nil and not LY.thin
	hole:SetShown(docked)
	zone:SetShown(docked)
	local none = LY ~= nil and LY.none
	local dock = none and self:MapDock() or self.mapDock
	if none then
		-- tamaño: HUB-1 > BARS > MINIMAPA (120-400)
		local ms = math.max(120, math.min(400, tonumber(HUI.db.console.mapSize) or LY.map))
		hole:SetParent(dock)
		zone:SetParent(dock)
		dock:SetSize(ms, ms)
		hole:SetSize(ms, ms)
		Place(hole, "CENTER", dock, "CENTER", 0, 0)
		zone:SetWidth(ms)
		Place(zone, "BOTTOMLEFT", hole, "TOPLEFT", 0, 4)
		RegisterStateDriver(dock, "visibility", "[petbattle] hide; show")
	else
		if hole:GetParent() ~= panel then hole:SetParent(panel) zone:SetParent(panel) end
		if dock then
			UnregisterStateDriver(dock, "visibility")
			dock:Hide()
		end
	end
	if docked and not none then
		hole:SetSize(LY.map, LY.map)
		Place(hole, "TOPLEFT", panel, "TOPLEFT", mapX, -MAP_TOP)
		zone:SetWidth(LY.map)
		Place(zone, "BOTTOMLEFT", panel, "TOPLEFT", mapX, -(MAP_TOP - 4))
	end
	-- SIN CX-1: la consola fuera (vuelve con cualquier otro diseño)
	if self.panelBuilt then
		if none then
			UnregisterStateDriver(panel, "visibility")
			panel:Hide()
		else
			RegisterStateDriver(panel, "visibility", "[petbattle] hide; show")
		end
	end

	self:LayoutStrip(width)

	-- Los botones de acción toman el tamaño de su ranura; el minimapa entra
	-- o sale de CX-1 (al construir, cada módulo lo hace por su cuenta)
	local ab = HUI.modules.ActionBars
	if ab and ab.placed and ab.Layout then ab:Layout() end
	local nv = HUI.modules.Minimap
	if nv and nv.SetDocked and nv.built then nv:SetDocked(docked) end
	if HUI.RefreshPixels then HUI:RefreshPixels() end
end

---------------------------------------------------------------------------
-- SIN CX-1: soporte propio del minimapa (se mueve en MOVE)
---------------------------------------------------------------------------
function Console:MapDock()
	if self.mapDock then return self.mapDock end
	local d = CreateFrame("Frame", "HardwareUI_MapDock", UIParent)
	d:SetFrameStrata(self.panel and self.panel:GetFrameStrata() or "LOW")
	d:SetSize(156, 156)
	self.mapDock = d
	HUI:MakeMovable(d, "cxmap", { "BOTTOM", "BOTTOM", 0, 40 },
		{ mouseOnlyUnlocked = true, label = "NV-1  ·  " .. L["MINIMAPA"] })
	return d
end

-- Pasar a SIN CX-1 sin mover nada de la pantalla: las barras 1 y 2 (y las
-- filas extra) a sus paneles justo donde estaban sus botones, y el minimapa
-- a su soporte en el mismo sitio
function Console:GoNone(quiet)
	if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
	if not self.panel then return end
	local function Box(list)
		local l, t
		for _, sl in ipairs(list or {}) do
			if sl:IsVisible() then
				local x, y, _, h = HUI:ScreenRect(sl)
				if x then l, t = math.min(l or x, x), math.max(t or (y + h), y + h) end
			end
		end
		return l and { l = l, t = t } or nil
	end
	local old = { bar1 = Box(self.bankSlots[2]), bar2 = Box(self.bankSlots[1]) }
	local exA, exB = self:ExtraBars()
	if exA then old[exA] = Box(self.extraSlots.A) end
	if exB then old[exB] = Box(self.extraSlots.B) end
	local mapSrc = (self.mapHole:IsVisible() and self.mapHole) or (Minimap:IsVisible() and Minimap) or nil
	local mcx, mcy
	if mapSrc then
		local x, y, w, h = HUI:ScreenRect(mapSrc)
		if x then mcx, mcy = x + w / 2, y + h / 2 end
	end

	HUI.db.console = HUI.db.console or {}
	HUI.db.console.layout = "NONE"
	if HUI.noConsole then HUI.db.console.noneAuto = true end -- ZEN y POP: ya para siempre
	self:ApplyLayout()
	local ab = HUI.modules.ActionBars
	if ab and ab.ApplyFree then ab:ApplyFree() end
	local cf = HUI.modules.Config
	if cf and cf.RefreshBars then pcall(cf.RefreshBars, cf) end

	C_Timer.After(0.3, function()
		if InCombatLockdown() then return end
		-- esquina de arriba a la izquierda de los botones de cada panel
		local function BtnTopLeft(p)
			local l, t
			local function Scan(f, depth)
				for _, c in ipairs({ f:GetChildren() }) do
					if c:GetObjectType() == "CheckButton" and c:IsVisible() then
						local x, y, _, h = HUI:ScreenRect(c)
						if x then l, t = math.min(l or x, x), math.max(t or (y + h), y + h) end
					elseif depth < 2 then
						Scan(c, depth + 1)
					end
				end
			end
			Scan(p, 0)
			if not l then
				local x, y, _, h = HUI:ScreenRect(p)
				if x then l, t = x, y + h end
			end
			return l, t
		end
		for key, box in pairs(old) do
			local p = ab and ab.free and ab.free[key]
			if p and p:IsShown() then
				local nl, nt = BtnTopLeft(p)
				local pl, pb = HUI:ScreenRect(p)
				if nl and pl then HUI:PlaceFrame(p, "BOTTOMLEFT", pl + box.l - nl, pb + box.t - nt) end
			end
		end
		local d = self.mapDock
		if d and mcx then
			local _, _, w, h = HUI:ScreenRect(d)
			if w then HUI:PlaceFrame(d, "BOTTOMLEFT", mcx - w / 2, mcy - h / 2) end
		end
		if not quiet then HUI:Print(L["CX-1 fuera: barras y minimapa quedan donde estaban (MOVE los mueve; HUB-1 > BARS > DISEÑO DE CX-1 la devuelve)."]) end
	end)
end

---------------------------------------------------------------------------
-- Actualización
---------------------------------------------------------------------------
local function IsMaxLevel()
	if IsXPUserDisabled and IsXPUserDisabled() then return true end
	if IsPlayerAtEffectiveMaxLevel and IsPlayerAtEffectiveMaxLevel() then return true end
	local cap = (GetMaxLevelForPlayerExpansion and GetMaxLevelForPlayerExpansion())
		or (GetMaxPlayerLevel and GetMaxPlayerLevel())
	if cap and UnitLevel("player") >= cap then return true end
	return UnitXPMax("player") == 0
end

function Console:UpdateXP()
	-- (LV y % ya no van en la cabecera: están en la celda XP de IP-1)
	self.lvText:SetText("")
	self.lvText:Hide()
	if self.lvLine then self.lvLine:Hide() end
	if IsMaxLevel() then
		for _, v in pairs(self.stat) do v:SetText("--") end
		return self:FitHeaderRule()
	end
	self:FitHeaderRule()
	self:UpdateStats()
	local db = HUI.modules.DataBar
	if db and db.cells then db:Refresh("xp") end
end
HUI.IsMaxLevel = IsMaxLevel

-- La regla de la cabecera termina antes de LV / % (y de su subrayado)
function Console:FitHeaderRule()
	local panel, t = self.panel, self.lvText
	if not (panel and t) then return end
	panel.huiRuleReserve = PAD + (t:IsShown() and (math.ceil(t:GetStringWidth()) + 8) or 0) + 10
	if panel.huiRuleFit then panel.huiRuleFit() end
end

-- Tooltip de experiencia (lo usa UF-1 al pasar el ratón por su nivel / XP):
-- los mismos cálculos que la tira de CX-1
function HUI:AddXPTooltip(tt)
	local lvl = UnitLevel("player")
	local cur, max = UnitXP("player"), UnitXPMax("player")
	if not max or max <= 0 then return false end
	local remaining = math.max(0, max - cur)
	local rest = GetXPExhaustion() or 0
	local A = HUI.colors.accent
	local function N(n) return BreakUpLargeNumbers and BreakUpLargeNumbers(floor(n)) or tostring(floor(n)) end
	tt:AddLine(L["EXPERIENCIA"], 1, 1, 1)
	tt:AddDoubleLine(L["NIVEL"], format("%d  >  %d", lvl, lvl + 1), 0.6, 0.6, 0.6, 1, 1, 1)
	tt:AddDoubleLine("XP", format("%s / %s  (%.1f%%)", N(cur), N(max), cur / max * 100), 0.6, 0.6, 0.6, 1, 1, 1)
	tt:AddDoubleLine(L["FALTA PARA SUBIR"], N(remaining), 0.6, 0.6, 0.6, A[1], A[2], A[3])
	if rest > 0 then
		tt:AddDoubleLine(L["DESCANSO"], format("%s  (%d%%)", N(rest), floor(rest / max * 100)), 0.6, 0.6, 0.6, 0.55, 0.75, 1)
	end
	local now = GetTime()
	local session = now - stats.sessionStart
	local hours = session / 3600
	local perHour = (hours > 0.01 and stats.xpGained > 0) and (stats.xpGained / hours) or nil
	tt:AddLine(" ")
	tt:AddDoubleLine(L["XP / HORA"], perHour and N(perHour) or "--", 0.6, 0.6, 0.6, 1, 1, 1)
	tt:AddDoubleLine(L["PARA SUBIR"], perHour and FormatTime(remaining / perHour * 3600) or "--", 0.6, 0.6, 0.6, 1, 1, 1)
	if stats.levelPlayed then
		tt:AddDoubleLine(L["EN ESTE NIVEL"], FormatTime(stats.levelPlayed + (now - stats.levelPlayedAt)), 0.6, 0.6, 0.6, 1, 1, 1)
	end
	tt:AddDoubleLine(L["SESIÓN"], FormatTime(session) .. (stats.xpGained > 0 and ("  ·  " .. N(stats.xpGained) .. " XP") or ""),
		0.6, 0.6, 0.6, 1, 1, 1)
	local avg = stats.kills > 0 and (stats.killXP / stats.kills) or nil
	if avg then
		tt:AddDoubleLine(L["MUERTES PARA SUBIR"], "~" .. math.ceil(remaining / avg), 0.6, 0.6, 0.6, 1, 1, 1)
	end
	return true
end

function Console:UpdateStats()
	local s = self.stat
	local now = GetTime()
	local session = now - stats.sessionStart
	s.session:SetText(FormatTime(session))
	if IsMaxLevel() then return end

	if stats.levelPlayed then
		s.thislevel:SetText(FormatTime(stats.levelPlayed + (now - stats.levelPlayedAt)))
	end

	local cur, max = UnitXP("player"), UnitXPMax("player")
	local remaining = math.max(0, max - cur)
	local rest = GetXPExhaustion() or 0
	s.rested:SetText(max > 0 and format("%d%%", floor(rest / max * 100)) or "--")

	local hours = session / 3600
	local perHour = (hours > 0.01 and stats.xpGained > 0) and (stats.xpGained / hours) or nil
	s.xphr:SetText(perHour and FormatNumber(perHour) or "--")
	s.tolevel:SetText(perHour and FormatTime(remaining / perHour * 3600) or "--")

	local avg = stats.kills > 0 and (stats.killXP / stats.kills) or nil
	s.kills:SetText(avg and tostring(math.ceil(remaining / avg)) or "--")
end

---------------------------------------------------------------------------
-- Piedra de hogar ALEATORIA entre las que tengas (juguetes + la normal).
-- Los atributos de un botón seguro no se pueden cambiar en combate: se elige
-- al salir de combate y tras cada uso.
---------------------------------------------------------------------------
local HEARTH_TOYS = {
	54452, 64488, 93672, 142542, 162973, 163045, 165669, 165670, 165802, 166746, 166747,
	168907, 172179, 180290, 182773, 183716, 184353, 188952, 190196, 190237, 193588,
	200630, 206195, 208704, 209035, 210455, 212337, 228940, 235016, 236687, 245970,
	246565, 250411, 257736, 263489, 263933, 264430,
	253629, -- Personal Key to the Arcantina (Midnight; lleva a Silvermoon/Arcantina, 15 min)
}

-- Piedras que NO son juguetes (Forever tiene las suyas): se cuentan en bolsas
local HEARTH_ITEMS = { 6948, 284163, 282006, 243229 }

local function HasItem(id)
	local n = C_Item and C_Item.GetItemCount and C_Item.GetItemCount(id) or 0
	if n > 0 then return true end
	return C_Item and C_Item.IsEquippedItem and C_Item.IsEquippedItem(id) or false
end

function Console:BuildHearthPool()
	local pool = {}
	if PlayerHasToy and C_ToyBox then
		for _, id in ipairs(HEARTH_TOYS) do
			if PlayerHasToy(id) and C_ToyBox.IsToyUsable(id) then pool[#pool + 1] = { toy = id } end
		end
	end
	for _, id in ipairs(HEARTH_ITEMS) do
		if HasItem(id) then pool[#pool + 1] = { item = id } end
	end
	self.hearthPool = pool
	return pool
end

-- Piedra FIJADA desde el menú (clic derecho): { toy = id } o { item = id }
function Console:HearthPin()
	local c = HUI.db.console
	return c and c.hearthPin
end
function Console:SetHearthPin(e)
	HUI.db.console = HUI.db.console or {}
	local cur = HUI.db.console.hearthPin
	if e and cur and cur.toy == e.toy and cur.item == e.item then e = nil end -- otra vez = quitar
	HUI.db.console.hearthPin = e and { toy = e.toy, item = e.item } or nil
	self.hearthPick = nil
	self:UpdateHearth(true)
	HUI:Print(e and (L["HEARTH fijada: "] .. (self.hearthName or "?")) or L["HEARTH vuelve a elegir al azar."])
end

-- La celda HEARTH de IP-1 entrega su botón seguro (DataBar.lua)
function Console:AdoptHearth(btn)
	self.hearthKey = btn
	self:UpdateHearth(true)
end

-- Tooltip de la piedra (lo usa la celda de IP-1)
function Console:HearthTooltip()
	GameTooltip:AddLine(L["Piedra de hogar"], 1, 1, 1)
	GameTooltip:AddLine(self.hearthName or L["No encontrada"], 0.6, 0.6, 0.6)
	local bind = GetBindLocation and GetBindLocation()
	if bind and bind ~= "" then GameTooltip:AddDoubleLine(L["Hogar"], bind, 0.6, 0.6, 0.6, 1, 1, 1) end
	local n = self.hearthPool and #self.hearthPool or 0
	if self:HearthPin() then
		GameTooltip:AddLine(L["Fijada (clic derecho en el menú para volver al azar)"], 0.6, 0.6, 0.6)
	elseif n > 1 then
		GameTooltip:AddLine(n .. L[" piedras · cambia al azar tras cada uso"], 0.6, 0.6, 0.6)
	end
	GameTooltip:AddLine(HUI.IS_FOREVER and L["Clic derecho: piedras, objetos y hechizos de viaje"]
		or L["Clic derecho: piedras y teletransportes de M+"], 0.6, 0.6, 0.6)
end

-- Reutilización de la piedra elegida: segundos que faltan (0 = lista)
function Console:HearthCooldown()
	local pick = self.hearthPick
	local id = pick and (pick.toy or pick.item) or 6948
	local getCD = (C_Container and C_Container.GetItemCooldown) or GetItemCooldown
	if not getCD then return 0 end
	local ok, start, dur = pcall(getCD, id)
	if not ok or not start or not dur or IsSecret(start) or IsSecret(dur) or dur <= 1.5 then return 0 end
	return math.max(0, start + dur - GetTime())
end

function Console:UpdateHearth(reroll)
	local b = self.hearthKey
	if not b or InCombatLockdown() then return end
	local pool = self:BuildHearthPool()
	if #pool == 0 then self.hearthName = nil return end
	-- Fijada y disponible: siempre esa
	local pin, pick = self:HearthPin(), nil
	if pin then
		for _, e in ipairs(pool) do
			if e.toy == pin.toy and e.item == pin.item then pick = e end
		end
	end
	if not pick then
		-- Mantener la elegida si sigue disponible (salvo que toque cambiar)
		pick = self.hearthPick
		local valid = false
		for _, e in ipairs(pool) do
			if pick and e.toy == pick.toy and e.item == pick.item then valid = true end
		end
		if reroll or not valid then
			local choice = pool[math.random(#pool)]
			if #pool > 1 and pick then
				for _ = 1, 5 do
					if choice.toy ~= pick.toy or choice.item ~= pick.item then break end
					choice = pool[math.random(#pool)]
				end
			end
			pick = choice
		end
	end
	self.hearthPick = pick
	if pick.toy then
		b:SetAttribute("type1", "toy")
		b:SetAttribute("toy", pick.toy)
		local _, name = C_ToyBox.GetToyInfo(pick.toy)
		self.hearthName = name
	else
		b:SetAttribute("type1", "item")
		b:SetAttribute("item", "item:" .. pick.item)
		self.hearthName = C_Item.GetItemNameByID and C_Item.GetItemNameByID(pick.item) or "Hearthstone"
	end
	b:SetAttribute("type", nil)
end

---------------------------------------------------------------------------
-- TP-1 · Teletransportes de Mítica+ desbloqueados ("Senda del héroe")
-- Se buscan en los desplegables del libro de hechizos que contienen alguno
-- de los teletransportes conocidos (así salen también los de expansiones
-- nuevas) + la lista fija por si acaso. Arriba van las PIEDRAS DE HOGAR
-- (clic derecho = fijarla en HEARTH) y, en Forever, los OBJETOS y HECHIZOS
-- DE VIAJE (ingeniería, Alterac, Atiesh, magos, druidas, chamanes).
---------------------------------------------------------------------------
local TP_SEED = {
	-- MoP
	131204, 131205, 131206, 131222, 131225, 131228, 131229, 131231, 131232,
	-- WoD
	159895, 159896, 159897, 159898, 159899, 159900, 159901, 159902,
	-- Legion
	393764, 393766, 410078, 424153, 424163, 373262, 1254551,
	-- BfA
	410071, 410074, 424167, 424187, 445418, 464256, 467553, 467555, 373274, 1286828, 1286831,
	-- Shadowlands
	354462, 354463, 354464, 354465, 354466, 354467, 354468, 354469, 367416, 373190, 373191, 373192,
	-- Dragonflight
	393222, 393256, 393262, 393267, 393273, 393276, 393279, 393283, 424197, 432254, 432257, 432258,
	-- The War Within
	445269, 445414, 445416, 445417, 445424, 445440, 445441, 445443, 445444, 1216786, 1237215,
	1226482, 1239155,
	-- Midnight
	1254400, 1254555, 1254559, 1254563, 1254572, 1286801, 1286804, 1286807, 1286809, 1286812,
}

-- Forever: objetos que llevan a algún sitio (ingeniería, Alterac, Atiesh...)
-- y hechizos de viaje de clase. Sacados de las tablas del cliente (wowf).
local TRAVEL_ITEMS = {
	18984, 18986, 260819, 260820, 260821, 238781, 241128, 229906,
	17690, 17905, 17906, 17907, 17908, 17909, 18149, 17691, 17900, 17901, 17902, 17903, 17904, 18150,
	22589, 22630, 22631, 22632, 236398, 236399, 236400, 236401, 12585, 17191,
}
local TRAVEL_SPELLS = {
	3561, 3562, 3565, 1297659, 3567, 3563, 3566, 10059, 11416, 11419, 11417, 11418, 11420, 18960, 556,
}

local function Known(id)
	if C_SpellBook and C_SpellBook.IsSpellKnown then
		local ok, v = pcall(C_SpellBook.IsSpellKnown, id)
		if ok and v then return true end
	end
	return IsSpellKnown and IsSpellKnown(id) or false
end

function Console:CollectTeleports()
	local seed = {}
	for _, id in ipairs(TP_SEED) do seed[id] = true end
	local groups, used = {}, {}
	-- Desplegables (flyouts) del libro de hechizos
	if GetFlyoutInfo and GetFlyoutSlotInfo then
		for fid = 1, 400 do
			local ok, name, _, numSlots = pcall(GetFlyoutInfo, fid)
			if ok and name and numSlots and numSlots > 0 then
				local spells, isTP = {}, false
				for slot = 1, numSlots do
					local okS, spellID, _, isKnown = pcall(GetFlyoutSlotInfo, fid, slot)
					if okS and spellID then
						if seed[spellID] then isTP = true end
						if isKnown or Known(spellID) then spells[#spells + 1] = spellID end
					end
				end
				if isTP and #spells > 0 then
					local list = {}
					for _, id in ipairs(spells) do
						if not used[id] then used[id] = true list[#list + 1] = { kind = "spell", id = id } end
					end
					if #list > 0 then groups[#groups + 1] = { name = name, spells = list, order = fid } end
				end
			end
		end
	end
	-- Lo conocido que no estuviera en ningún desplegable
	local rest = {}
	for _, id in ipairs(TP_SEED) do
		if not used[id] and Known(id) then used[id] = true rest[#rest + 1] = { kind = "spell", id = id } end
	end
	if #rest > 0 then groups[#groups + 1] = { name = L["OTROS"], spells = rest, order = 9999 } end
	table.sort(groups, function(a, b) return a.order > b.order end) -- lo más nuevo arriba

	-- Arriba de todo: piedras de hogar (clic derecho = fijarla en HEARTH)
	local hearths = {}
	for _, e in ipairs(self:BuildHearthPool()) do
		hearths[#hearths + 1] = { kind = e.toy and "toy" or "item", id = e.toy or e.item, hearth = true }
	end
	local top = {}
	if #hearths > 0 then top[#top + 1] = { name = L["PIEDRAS DE HOGAR"], spells = hearths } end
	if HUI.IS_FOREVER then
		local items, spells = {}, {}
		for _, id in ipairs(TRAVEL_ITEMS) do
			if HasItem(id) then items[#items + 1] = { kind = "item", id = id } end
		end
		for _, id in ipairs(TRAVEL_SPELLS) do
			if Known(id) then spells[#spells + 1] = { kind = "spell", id = id } end
		end
		if #items > 0 then top[#top + 1] = { name = L["OBJETOS DE VIAJE"], spells = items } end
		if #spells > 0 then top[#top + 1] = { name = L["HECHIZOS DE VIAJE"], spells = spells } end
	end
	for i = #top, 1, -1 do table.insert(groups, 1, top[i]) end
	return groups
end

local TP_SIZE, TP_GAP, TP_COLS = 32, 4, 8

function Console:BuildTeleportMenu()
	local f = HUI:CreatePanel("HardwareUI_Teleports", UIParent, { code = "TP-1", title = "Teleports", width = 300, height = 80 })
	f:SetFrameStrata("DIALOG")
	f:SetClampedToScreen(true)
	f:Hide()
	self.tpFrame = f
	self.tpButtons, self.tpHeaders = {}, {}
	self.tpEmpty = HUI:CreateText(f, 8, C.dim)
	self.tpEmpty:SetPoint("TOPLEFT", 10, -30)
	self.tpEmpty:SetText(L["NO TIENES PIEDRAS NI TELETRANSPORTES"])
	-- Entrar en combate: los botones seguros no se pueden ocultar luego
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("PLAYER_REGEN_DISABLED")
	ev:SetScript("OnEvent", function() f:Hide() end)
end

function Console:TeleportButton(i)
	local b = self.tpButtons[i]
	if b then return b end
	b = CreateFrame("Button", "HardwareUI_TP" .. i, self.tpFrame, "SecureActionButtonTemplate")
	b:SetSize(TP_SIZE, TP_SIZE)
	b:RegisterForClicks("AnyUp")
	b:SetAttribute("useOnKeyDown", false)
	HUI:CreateBackground(b, C.bgHi)
	HUI:CreateBorder(b)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetPoint("TOPLEFT", 1, -1)
	b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
	b.cd:SetAllPoints(b.icon)
	b.cd:SetDrawEdge(false)
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints(b.icon)
	hl:SetTexture(M.white)
	hl:SetVertexColor(C.ink[1], C.ink[2], C.ink[3], 0.15)
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		local e = self.entry
		if e.kind == "toy" and GameTooltip.SetToyByItemID then GameTooltip:SetToyByItemID(e.id)
		elseif e.kind == "item" then GameTooltip:SetItemByID(e.id)
		else GameTooltip:SetSpellByID(e.id) end
		if e.hearth then
			local pin = Console:HearthPin()
			local pinned = pin and (pin.toy == (e.kind == "toy" and e.id or nil)) and (pin.item == (e.kind == "item" and e.id or nil))
			GameTooltip:AddLine(" ")
			GameTooltip:AddLine(pinned and L["Clic derecho: volver al azar"] or L["Clic derecho: fijarla en HEARTH"], 0.6, 0.6, 0.6)
		end
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", GameTooltip_Hide)
	b:HookScript("OnClick", function(self, button)
		HUI:Sound("click")
		if button == "RightButton" then
			if self.entry.hearth then
				local e = self.entry
				Console:SetHearthPin({ toy = e.kind == "toy" and e.id or nil, item = e.kind == "item" and e.id or nil })
				Console:LayoutTeleports()
			end
			return
		end
		C_Timer.After(0.1, function() if not InCombatLockdown() then Console.tpFrame:Hide() end end)
	end)
	self.tpButtons[i] = b
	return b
end

function Console:LayoutTeleports()
	local f = self.tpFrame
	local groups = self:CollectTeleports()
	local y, n, h = -28, 0, 1
	for _, hdr in ipairs(self.tpHeaders) do hdr:Hide() end
	for gi, g in ipairs(groups) do
		local hdr = self.tpHeaders[gi]
		if not hdr then
			hdr = HUI:CreateText(f, 8, C.dim, true)
			self.tpHeaders[gi] = hdr
		end
		hdr:ClearAllPoints()
		hdr:SetPoint("TOPLEFT", 10, y)
		hdr:SetText(tostring(g.name):upper())
		hdr:Show()
		y = y - 13
		local pin = self:HearthPin()
		for i, e in ipairs(g.spells) do
			n = n + 1
			local b = self:TeleportButton(n)
			local col, row = (i - 1) % TP_COLS, math.floor((i - 1) / TP_COLS)
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", 10 + col * (TP_SIZE + TP_GAP), y - row * (TP_SIZE + TP_GAP))
			b.entry = e
			-- Solo el clic izquierdo es seguro (el derecho fija la piedra)
			for _, k in ipairs({ "type", "type1", "spell", "item", "toy" }) do b:SetAttribute(k, nil) end
			local icon, start, dur
			if e.kind == "spell" then
				b:SetAttribute("type1", "spell")
				b:SetAttribute("spell", e.id)
				local info = C_Spell.GetSpellInfo(e.id)
				icon = info and info.iconID
				local okCd, cd = pcall(C_Spell.GetSpellCooldown, e.id)
				if okCd and cd and not IsSecret(cd.startTime) then start, dur = cd.startTime, cd.duration end
			else
				if e.kind == "toy" then
					b:SetAttribute("type1", "toy")
					b:SetAttribute("toy", e.id)
					local _, _, tIcon = C_ToyBox.GetToyInfo(e.id)
					icon = tIcon
				else
					b:SetAttribute("type1", "item")
					b:SetAttribute("item", "item:" .. e.id)
					icon = C_Item.GetItemIconByID and C_Item.GetItemIconByID(e.id)
				end
				local getCd = C_Container and C_Container.GetItemCooldown or GetItemCooldown
				local okCd, s0, d0 = pcall(getCd, e.id)
				if okCd and not IsSecret(s0) then start, dur = s0, d0 end
			end
			b.icon:SetTexture(icon or 134400)
			if start and dur and dur > 1.5 then b.cd:SetCooldown(start, dur) else b.cd:Clear() end
			-- La fijada en HEARTH con el borde del color de acento
			local pinned = e.hearth and pin and pin.toy == (e.kind == "toy" and e.id or nil)
				and pin.item == (e.kind == "item" and e.id or nil)
			for _, t in ipairs(b.huiBorder or {}) do t:SetVertexColor(unpack(pinned and C.accent or C.border)) end
			b:Show()
		end
		local rows = math.ceil(#g.spells / TP_COLS)
		y = y - rows * (TP_SIZE + TP_GAP) - 6
	end
	for i = n + 1, #self.tpButtons do self.tpButtons[i]:Hide() end
	self.tpEmpty:SetShown(n == 0)
	f:SetSize(20 + TP_COLS * (TP_SIZE + TP_GAP) - TP_GAP, math.max(60, -y + 6))
end

function Console:ToggleTeleports()
	if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
	if not self.tpFrame then self:BuildTeleportMenu() end
	if self.tpFrame:IsShown() then self.tpFrame:Hide() return end
	self:LayoutTeleports()
	-- Junto a la celda HEARTH de IP-1: hacia arriba con IP-1 abajo, hacia abajo arriba
	local f, k = self.tpFrame, self.hearthKey
	f:ClearAllPoints()
	local dbm = HUI.modules.DataBar
	if not k then f:SetPoint("CENTER")
	elseif dbm and dbm.bar and not dbm.docked then f:SetPoint("TOPRIGHT", k, "BOTTOMRIGHT", 0, -6)
	else f:SetPoint("BOTTOMRIGHT", k, "TOPRIGHT", 0, 6) end
	self.tpFrame:Show()
	HUI:Sound("open")
end

function Console:Enable()
	-- La consola contiene botones seguros: se crea fuera de combate
	if InCombatLockdown() then
		local f = CreateFrame("Frame")
		f:RegisterEvent("PLAYER_REGEN_ENABLED")
		f:SetScript("OnEvent", function(self)
			self:UnregisterAllEvents()
			Console:Enable()
		end)
		return
	end
	self:Build()
	if self.OnBuilt then self:OnBuilt() end
	-- MINIMAL: SIN CX-1 es su diseño de serie. Una vez, se pasa conservando
	-- dónde está cada cosa (luego cada uno elige en HUB-1 > BARS)
	if HUI.noConsole and not HUI.db.console.noneAuto then
		local ev = CreateFrame("Frame")
		ev:RegisterEvent("PLAYER_ENTERING_WORLD")
		ev:SetScript("OnEvent", function(f)
			f:UnregisterAllEvents()
			local function Go()
				if InCombatLockdown() then return C_Timer.After(5, Go) end
				if HUI.db.console.layout ~= "NONE" then Console:GoNone() else HUI.db.console.noneAuto = true end
			end
			C_Timer.After(6, Go) -- después del arreglo inicial de MINIMAL (4 s)
		end)
	end
end
