-- Enso · UF-1 / UF-2 Unit Frames
--
--   ● UF-1 JIBERISH            ⚠ LV 27        LV 21 ⚠       ROTTING… UF-2 ●
--   [▣] PALADIN ·········· 93   ●──────────────●   NOT SPECIFIED ····· 43 [▣]
--       ████████████████░░░                        ██████░░░░░░░░░░░░
--       ▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬|                         |
--
-- Cada unit frame es un botón SEGURO (clic = seleccionar, derecho = menú)
-- dentro de un soporte invisible que es lo que se mueve con /enso unlock.
--
-- Midnight (12.x): UnitHealth/UnitPower son "valores secretos" para addons.
-- Solo se pasan a StatusBar:SetValue/SetMinMaxValues y FontString:SetText/
-- SetFormattedText; todo lo demás va protegido con pcall.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local UF = HUI:NewModule("UnitFrames")
HUI.UF = UF

local W        = 232
local HP_H, PW_H, CP_H = 6, 3, 3
local H        = 60

local GROUP_GAP = 380 -- separación entre UF-1 y UF-2 (donde va la línea roja)
local TOT_W, TOT_H = 120, 30

local HEALTH = { 0.33, 0.62, 0.36 } -- verde del video

local hidden = CreateFrame("Frame")
hidden:Hide()

---------------------------------------------------------------------------
-- Ayudas seguras
---------------------------------------------------------------------------
local function SafeUpper(s)
	if HUI.isAlegre or HUI.isMinimal then return s end -- ALEGRE / MINIMAL: nombres tal cual (Thralldor)
	local ok, r = pcall(string.upper, s)
	return ok and r or s
end

local function SafeBool(fn, ...)
	local ok, r = pcall(fn, ...)
	if not ok then return false end
	local ok2, b = pcall(function() return r and true or false end)
	return ok2 and b
end

local pctCurve
local function PercentCurve()
	if not pctCurve and C_CurveUtil and C_CurveUtil.CreateCurve then
		pctCurve = C_CurveUtil.CreateCurve()
		pctCurve:AddPoint(0, 0)
		pctCurve:AddPoint(1, 100)
	end
	return pctCurve
end
HUI.PercentCurve = PercentCurve -- (también grupo y banda en ALEGRE)

-- ¿AbbreviateNumbers acepta secretos? Se comprueba una sola vez.
local canAbbreviate
local function Opt(key)
	local cfg = HUI.db and HUI.db.unitframes
	if not cfg then return nil end
	return cfg[key]
end

-- Barra de lanzamiento de UF-1 ("player") o UF-2 ("target"), cada una por
-- separado; si no hay ajuste propio vale el antiguo común ("cast").
local function CastOn(which)
	local v = Opt("cast_" .. which)
	if v == nil then v = Opt("cast") end
	return v ~= false
end

local function SetHealthText(fs, unit)
	-- Configuración > Unit Frames > TEXTO DE VIDA = porcentaje
	if Opt("healthText") == "PERCENT" and UnitHealthPercent and PercentCurve() then
		fs:SetFormattedText("%.0f%%", UnitHealthPercent(unit, true, PercentCurve()))
		return
	end
	local hp = UnitHealth(unit)
	if canAbbreviate == nil then canAbbreviate = pcall(AbbreviateNumbers, hp) end
	if canAbbreviate then
		fs:SetText(AbbreviateNumbers(hp))
	elseif UnitHealthPercent and PercentCurve() then
		fs:SetFormattedText("%.0f%%", UnitHealthPercent(unit, true, PercentCurve()))
	else
		fs:SetText("")
	end
end

-- Estado para el LED de presencia
local function ReactionState(unit)
	if SafeBool(UnitIsDeadOrGhost, unit) then return "off" end
	if SafeBool(UnitIsPlayer, unit) or SafeBool(UnitIsFriend, "player", unit) then return "on" end
	local ok, reaction = pcall(UnitReaction, unit, "player")
	local ok2, kind = pcall(function()
		if not reaction then return "warn" end
		if reaction <= 3 then return "alert" elseif reaction == 4 then return "warn" end
		return "on"
	end)
	return (ok and ok2) and kind or "warn"
end

---------------------------------------------------------------------------
-- Piezas
---------------------------------------------------------------------------
local function CreateBar(parent, height, color)
	local bar = CreateFrame("StatusBar", nil, parent)
	bar:SetHeight(height)
	HUI:UseBarTex(bar)
	bar:SetStatusBarColor(unpack(color or HEALTH))
	bar:SetMinMaxValues(0, 1)
	bar:SetValue(0)
	local bg = bar:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetTexture(M.white)
	bg:SetVertexColor(unpack(C.bgHi))
	bar.bg = bg
	HUI:InsetTrack(bar)
	return bar
end

-- Marcador blanco al final del relleno (sigue al valor aunque sea secreto)
local function AddEndMarker(bar, mirror)
	local m = bar:CreateTexture(nil, "OVERLAY")
	m:SetTexture(M.white)
	m:SetVertexColor(C.ink[1], C.ink[2], C.ink[3], 0.9)
	m:SetSize(2, bar:GetHeight() + 4)
	m:SetPoint("CENTER", bar:GetStatusBarTexture(), mirror and "LEFT" or "RIGHT", 0, 0)
	return m
end

---------------------------------------------------------------------------
-- FORMA: TACTICAL (la única desde 2026-11-29) · rectángulo con el acabado
-- TÁCTIL (Slant.lua): código en etiqueta rellena, vida en número grande
-- condensado y barra de bloques; UF-2 al revés. El recurso de clase va
-- DENTRO del marco (sin franja extra debajo).
---------------------------------------------------------------------------
local LINE_Y               -- altura de la línea UF-1 ── UF-2

-- Piel por forma (f.skins[shape]). UF-1 y UF-2: DIAMOND (estilo B, rombo y
-- cuña, por defecto desde 2026-12-01) o TACTICAL (HUB-1 > UNIT FRAMES >
-- ESTILO). db.unitframes.ufStyle; la clave antigua "shape" se fuerza a
-- TACTICAL al cargar (Style.lua) y ya no decide nada.
local function Shape()
	if HUI.isMinimal then return "MINIMAL" end -- MINIMAL: nombre fuera, barras finas
	if HUI.isAlegre or HUI.isEstelar then return "DIAMOND" end -- ALEGRE / ESTELAR: esta piel (retrato redondo)
	local v = HUI.db.unitframes.ufStyle
	return v == "TACTICAL" and "TACTICAL" or "DIAMOND"
end
local function IsDiamond() return Shape() == "DIAMOND" end
UF.Shape = Shape

local CLASS_POWER = {
	PALADIN = "HolyPower", ROGUE = "ComboPoints", DRUID = "ComboPoints",
	MONK = "Chi", WARLOCK = "SoulShards", MAGE = "ArcaneCharges", EVOKER = "Essence",
}
local SPEC_ONLY = { MAGE = 62, MONK = 269 }

-- Qué recurso de clase tiene el personaje ahora (lo comparten la barra de
-- Player, los puntos del círculo y Modules/Resources.lua):
--   "RUNES", Enum.PowerType.Runes, 6       caballero de la muerte
--   "POINTS", ptype, max[, classic]        puntos (combo, chi, esencia...)
--   nil                                    sin recurso de clase
-- max puede ser SECRETO (se devuelve tal cual: no comparar ni operar).
-- classic (solo Forever): los puntos de combo son del OBJETIVO
-- (GetComboPoints("player", "target")); si el juego no da un máximo, 5.
function UF.ClassResource()
	local _, class = UnitClass("player")
	if class == "DEATHKNIGHT" then return "RUNES", Enum.PowerType.Runes, 6 end
	local key = CLASS_POWER[class]
	local ptype = key and Enum.PowerType[key]
	local show = ptype ~= nil
	if show and SPEC_ONLY[class] then
		local GetSpec = (C_SpecializationInfo and C_SpecializationInfo.GetSpecialization) or GetSpecialization
		local GetInfo = (C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo) or GetSpecializationInfo
		local idx = GetSpec and GetSpec()
		show = idx and GetInfo and GetInfo(idx) == SPEC_ONLY[class]
	end
	if show and class == "DRUID" then
		show = UnitPowerType("player") == Enum.PowerType.Energy
	end
	local max = show and UnitPowerMax("player", ptype)
	if show then
		local ok, has = pcall(function() return max > 0 end)
		show = (not ok) or has -- (máximo secreto: se muestra)
	end
	local classic = HUI.IS_FOREVER and ptype == Enum.PowerType.ComboPoints and GetComboPoints and true or nil
	if classic and not show and (class == "ROGUE" or (class == "DRUID"
		and UnitPowerType("player") == Enum.PowerType.Energy)) then
		show, max = true, 5
	end
	if not show then return nil end
	return "POINTS", ptype, max, classic
end

---------------------------------------------------------------------------
-- Piel visual de un marco para una forma (se crea al usarla por primera vez)
---------------------------------------------------------------------------
local SKIN_FIELDS = { "led", "code", "name", "level", "combat", "label",
	"hpText", "hp", "power", "huiBorder", "placeCP" }

-- TOPCUT: píxeles que se le quitan a la cabecera (textos sobre la vida)
-- cuando el ALTO pedido es menor que el mínimo de la forma (ver Dims)
local TOPCUT = 0
local TOPCUT_MAX = 24
local TAC_BASE = 54                             -- y de la barra de vida
local function TacTop() return TAC_BASE - TOPCUT end
-- Filas de la cabecera comprimida: primero se encoge la del número de vida
-- (32 → 14), luego la del nombre (row1Base → lo que quede)
local function HeadRows(top, row1Base)
	local row2 = math.max(14, math.min(32, top - row1Base))
	return top - row2, row2
end

-- Devuelve alto, altura de la línea UF-1 ── UF-2 y ancho del marco
-- Medidas de cada marco (UF-1 = player, UF-2 = target). Sin valor propio usa
-- la medida común antigua. Dims() deja W/HP_H/PW_H listos para construir.
local function UnitDim(unit, key, def)
	local u = HUI.db.unitframes
	local v = u[key .. "_" .. unit]
	if v == nil then v = u[key] end
	return v or def
end
local function UnitW(unit) return UnitDim(unit, "width", 232) end
local Dims -- tras Metrics
-- DIAMOND: el rombo va fuera, a la izquierda de las barras (UF-2: derecha)
local B_PORT, B_X = 66, 48
local function FrameW(unit) return UnitW(unit) + (IsDiamond() and B_X or 0) end
-- MINIMAL: el círculo central va en el hueco; nunca menos que su ancho
-- (con los puntos del recurso) más aire, para que no tape vida ni nombres
-- (con el tamaño del círculo de HUB-1 > CIRCLE: 140 → 240)
local function MinCircleGap()
	local s = HUI.db and HUI.db.circle and HUI.db.circle.size or 140
	return math.floor(math.max(100, math.min(200, s)) + 100)
end
local function GroupW(gap)
	gap = gap or Opt("gap") or GROUP_GAP
	if HUI:CircleOn() then gap = math.max(gap, MinCircleGap()) end
	return FrameW("player") + FrameW("target") + gap
end
UF.UnitDim = UnitDim

-- DIAMOND: nombre · vida (cuña) · recurso más corto · etiqueta de nivel.
-- Las barras son más gruesas que en TACTICAL (ALTO VIDA / PODER se suman).
local B_TOP = 20
local function BHp() return math.max(12, HP_H + 14) end
local function BPw() return math.max(5, PW_H + 6) end
local function BMetrics()
	local hpO, pwO = BHp() + 6, BPw() + 6
	local pwTop = B_TOP + hpO + 2
	local lvTop = pwTop + pwO + 3
	local h = math.max(lvTop + 24, 8 + B_PORT + 8) -- + línea de experiencia
	return h, -(B_TOP + hpO / 2), W + B_X, pwTop, lvTop
end

-- MINIMAL (2026-12-19): nombre · nivel ········ vida · %   (fuera de la barra)
--                       ██████████████████████████  vida fina
--                       ▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬  poder más fino
--                       clase                 poder
local M_NAME = 22
local function MHp() return math.max(6, HP_H + 4) end
local function MPw() return math.max(3, PW_H + 1) end
local function MMetrics()
	local hpTop = M_NAME + 4
	local pwTop = hpTop + MHp() + 3
	local txTop = pwTop + MPw() + 3
	local h = txTop + 13 + CP_H + 6
	return h, -(hpTop + MHp() / 2), W, hpTop, pwTop, txTop
end

local function Metrics()
	if Shape() == "MINIMAL" then return MMetrics() end
	if IsDiamond() then return BMetrics() end
	local h = TacTop() + (HP_H + 3) + 3 + math.max(2, PW_H) + 3 + CP_H + 8
	local lineY = -(TacTop() + (HP_H + 3) / 2)
	return h, lineY, W
end

-- ALTO del marco (frameH_<unit>): si está fijado, la barra de vida crece o
-- encoge hasta que el marco mida eso
local HP_MIN, HP_MAX = 3, 60
function Dims(unit)
	W = UnitW(unit)
	TOPCUT = 0
	HP_H = UnitDim(unit, "hpHeight", 6)
	PW_H = UnitDim(unit, "powerHeight", 3)
	local want = HUI.db.unitframes["frameH_" .. unit]
	if want then
		local h = Metrics()
		HP_H = HP_H + 1
		local h2 = Metrics()
		HP_H = HP_H - 1
		if h2 > h then
			HP_H = math.max(HP_MIN, math.min(HP_MAX, HP_H + math.floor((want - h) / (h2 - h) + 0.5)))
		end
		-- con la vida al mínimo y aún sobra: se comprime la cabecera
		if HP_H == HP_MIN then
			local hm = math.floor(Metrics() + 0.5)
			if want < hm then TOPCUT = math.min(TOPCUT_MAX, hm - want) end
		end
	end
end

-- Para Configuración: alto actual del marco y de su barra de vida
function UF:FrameHeight(unit)
	Dims(unit)
	return math.floor(Metrics() + 0.5)
end
function UF:HpHeight(unit)
	Dims(unit)
	return HP_H
end

local function BuildSkin(f)
	local sk = CreateFrame("Frame", nil, f)
	sk:SetAllPoints(f)
	-- UF-2 al revés
	local flip = f.mirror
	local side, other = flip and "RIGHT" or "LEFT", flip and "LEFT" or "RIGHT"
	local dir = flip and -1 or 1

	-- ■ [UF-1] NOMBRE                LV 27
	-- ─────────────────────────────────────
	-- 412K                          PALADIN
	-- ▮▮▮▮▮▮▮▮▮▮▮▮▮▮▮▮▮▮▮▮▯▯▯▯▯▯▯▯▯▯
	-- ▬▬▬▬▬▬▬▬▬▬▬▬ (poder)
	local h = Metrics()
	local sl = HUI:SlantSkin(sk, W, h, flip)
	sk.huiBorder = sl.border -- élite / raro: el borde toma su color
	local isTarget = f.unit == "target" or f == UF.target
	-- cabecera: fila 1 (nombre · nivel, 22) y fila 2 (vida en número, 32)
	local r1, r2 = HeadRows(TacTop(), 22)
	local k1, k2 = r1 / 22, r2 / 32
	local f1 = math.max(9, math.floor(12 * k1 + 0.5))
	sk.led = HUI:CreateLED(sk)
	sk.led:SetPoint("TOP" .. side, sk, "TOP" .. side, 8 * dir, -8 * k1)
	sk.code = HUI:TacFont(HUI:CreateText(sk, 10, C.text, true), f1)
	sk.code:SetText(f.code_text)
	sk.code:SetPoint(side, sk.led, other, 14 * dir, 0)
	sl:CutTag(HUI:CodeTag(sk, sk.code, isTarget and C.accent or nil), sk.code)
	sk.name = HUI:TacFont(HUI:CreateText(sk, 10, C.text, true), f1)
	sk.name:SetJustifyH(side)
	sk.name:SetPoint(side, sk.code, other, 14 * dir, 0)
	sk.name:SetWidth(W - 130)
	HUI:AutoFit(sk.name, W - 130, 8)
	sk.level = HUI:TacFont(HUI:CreateText(sk, 10, C.dim), math.max(8, f1 - 1))
	sk.level:SetPoint("TOP" .. other, sk, "TOP" .. other, -8 * dir, -6 * k1)
	sk.combat = HUI:CreateIcon(sk, "triangle_alert", 10, C.warn, "OVERLAY")
	sk.combat:SetPoint(other, sk.level, side, -5 * dir, 0)
	sk.combat:Hide()
	sl:Rule(r1, 0.35)
	local hpF = math.max(12, math.floor(30 * k2 + 0.5))
	sk.hpText = HUI:TacFont(HUI:CreateText(sk, hpF, C.text), hpF)
	sk.hpText:SetPoint("TOP" .. side, sk, "TOP" .. side, 8 * dir, -(r1 + 1))
	local lbF = r2 < 24 and 9 or 11
	sk.label = HUI:TacFont(HUI:CreateText(sk, lbF, C.dim), lbF)
	sk.label:SetPoint("TOP" .. other, sk, "TOP" .. other, -8 * dir, -(r1 + 8 * k2))

	-- Vida en bloques, con marcas al 25 · 50 · 75 %
	sk.hp = CreateBar(sk, HP_H + 3, HEALTH)
	local bw = sl:Span(sk.hp, TacTop())
	sl:Gaps(sk.hp)
	for _, frac in ipairs({ 0.25, 0.5, 0.75 }) do
		local t = sk:CreateTexture(nil, "ARTWORK")
		t:SetTexture(M.white)
		t:SetVertexColor(unpack(C.dim))
		t:SetSize(1, 3)
		t:SetPoint("BOTTOM", sk.hp, "TOPLEFT", bw * frac, 2)
	end
	local pwTop = TacTop() + HP_H + 3 + 3
	sk.power = CreateBar(sk, math.max(2, PW_H))
	sl:Span(sk.power, pwTop)
	local cpTop = pwTop + math.max(2, PW_H) + 3
	sk.placeCP = function(cp)
		cp:SetPoint("TOPLEFT", sk, "TOPLEFT", sl.inset + 2, -cpTop)
		cp:SetPoint("TOPRIGHT", sk, "TOPRIGHT", -(sl.inset + 2), -cpTop)
	end

	HUI:AttachPrediction(sk.hp, flip) -- sanación entrante y absorciones
	if flip then
		sk.hp:SetReverseFill(true)
		sk.power:SetReverseFill(true)
	end
	return sk
end

---------------------------------------------------------------------------
-- Piel MINIMAL (2026-12-19): sin caja; nombre, nivel y números fuera de las
-- barras, en blanco con borde negro; vida y poder finos con filo negro.
-- UF-2 al revés (y su vida se vacía hacia fuera).
---------------------------------------------------------------------------
local function Outline(owner, bar)
	local o = owner:CreateTexture(nil, "BACKGROUND")
	o:SetTexture(M.white)
	o:SetVertexColor(0, 0, 0, 0.9)
	o:SetPoint("TOPLEFT", bar, "TOPLEFT", -1, 1)
	o:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 1, -1)
	if bar.bg then bar.bg:SetVertexColor(0, 0, 0, 0.5) end
	return o
end

local function BuildSkinMin(f)
	local sk = CreateFrame("Frame", nil, f)
	sk:SetAllPoints(f)
	local flip = f.mirror
	local side, other = flip and "RIGHT" or "LEFT", flip and "LEFT" or "RIGHT"
	local dir = flip and -1 or 1
	sk.side = side
	local _, _, _, hpTop, pwTop, txTop = MMetrics()
	sk.name = HUI:CreateText(sk, 15, C.text, true)
	sk.name:SetPoint("BOTTOM" .. side, sk, "TOP" .. side, 0, -(M_NAME - 2))
	sk.name:SetJustifyH(side)
	HUI:AutoFit(sk.name, math.floor(W * 0.55), 9)
	sk.level = HUI:CreateText(sk, 11, C.dim, true)
	sk.level:SetPoint("BOTTOM" .. side, sk.name, "BOTTOM" .. other, 6 * dir, 1)
	sk.combat = HUI:CreateIcon(sk, "swords", 11, C.warn, "OVERLAY")
	sk.combat:SetPoint(side, sk.level, other, 5 * dir, 0)
	sk.combat:Hide()
	sk.hpText = HUI:CreateText(sk, 14, C.text, true)
	sk.hpText:SetPoint("BOTTOM" .. other, sk, "TOP" .. other, 0, -(M_NAME - 2))
	sk.pct = HUI:CreateText(sk, 11, C.dim, true)
	sk.pct:SetPoint("BOTTOM" .. other, sk.hpText, "BOTTOM" .. side, -6 * dir, 1)
	sk.hp = CreateBar(sk, MHp(), HEALTH)
	sk.hp:SetPoint("TOPLEFT", sk, "TOPLEFT", 0, -hpTop)
	sk.hp:SetPoint("TOPRIGHT", sk, "TOPRIGHT", 0, -hpTop)
	sk.power = CreateBar(sk, MPw())
	sk.power:SetPoint("TOPLEFT", sk, "TOPLEFT", 0, -pwTop)
	sk.power:SetPoint("TOPRIGHT", sk, "TOPRIGHT", 0, -pwTop)
	sk.hpOuter = Outline(sk, sk.hp)
	sk.powerOuter = Outline(sk, sk.power)
	HUI:AddTrail(sk.hp)
	HUI:AddFlow(sk.hp)
	HUI:AddFlow(sk.power)
	sk.label = HUI:CreateText(sk, 10, C.dim)
	sk.label:SetPoint("TOP" .. side, sk, "TOP" .. side, 0, -txTop)
	sk.pwText = HUI:CreateText(sk, 10, C.dim, true)
	sk.pwText:SetPoint("TOP" .. other, sk, "TOP" .. other, 0, -txTop)
	-- piezas que esperan las demás pieles (aquí no se ven)
	sk.led = HUI:CreateLED(sk)
	sk.led:SetPoint("TOPLEFT")
	sk.led:SetAlpha(0)
	sk.code = HUI:CreateText(sk, 8, C.dim)
	sk.code:SetPoint("TOPLEFT")
	sk.code:SetText("")
	sk.huiBorder = {}
	-- PODER fuera de Player (sk.powerShift, ver UF:ApplyResSkin): lo de
	-- debajo sube lo que ocupaba la barra
	local pwGap = MPw() + 3
	sk.placeBelow = function()
		local y = txTop - (sk.powerShift and pwGap or 0)
		sk.label:ClearAllPoints()
		sk.label:SetPoint("TOP" .. side, sk, "TOP" .. side, 0, -y)
		sk.label.huiPts = nil -- (ApplyTextOffsets vuelve a leer su sitio)
		-- (el texto del poder no se mueve: sin barra va oculto, ApplyResSkin)
	end
	sk.placeCP = function(cp)
		local y = txTop + 14 - (sk.powerShift and pwGap or 0)
		cp:SetPoint("TOPLEFT", sk, "TOPLEFT", 0, -y)
		cp:SetPoint("TOPRIGHT", sk, "TOPRIGHT", 0, -y)
	end
	HUI:AttachPrediction(sk.hp, flip)
	if flip then
		sk.hp:SetReverseFill(true)
		sk.power:SetReverseFill(true)
	end
	return sk
end

---------------------------------------------------------------------------
-- Piel DIAMOND (estilo B): rombo con retrato o icono de clase, vida y
-- recurso en cuña (corte en diagonal en el extremo) con degradado, etiqueta
-- de nivel con punta. UF-2 al revés. Arte propio (Media\Textures).
--
--      ◆  ■ [UF-1] NOMBRE
--     ◆◆◆ ████████████████████████▙
--      ◆  ███████████████▙
--         [LV 40>  ▬▬▬▬ (recurso de clase)
---------------------------------------------------------------------------
local TEX = M.path .. [[Textures\]]
local DARK = { 0.045, 0.05, 0.058, 1 }

-- Textura recortada con su propia máscara (la máscara va en el mismo marco)
local function Masked(owner, tex, layer, sub, maskFile)
	local m = owner:CreateMaskTexture()
	m:SetTexture(TEX .. maskFile, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	m:SetAllPoints(tex)
	tex:AddMaskTexture(m)
	return m
end

-- ALEGRE v2 (2026-12-10): barras rectas (esquinas apenas redondeadas) con
-- borde negro fino, como las de la captura que eligió el usuario
local ALEGRE_TRACK = { 0.0, 0.0, 0.0, 1 }
local ALEGRE_BAR = "Alegre\\rbar.tga"

-- ALEGRE: textos de los marcos con contorno negro (blancos y gordos)
local function AlegreOutline(sk)
	if not HUI.isAlegre then return end
	for _, k in ipairs({ "name", "hpText", "label" }) do
		local fs = sk[k]
		if fs and fs.GetFont then
			local file, size = fs:GetFont()
			if file then fs:SetFont(file, size, "OUTLINE") end
			fs:SetShadowOffset(1, -1)
			fs:SetShadowColor(0, 0, 0, 0.6)
		end
	end
end

-- RETRATO: ICONO DE CLASE o PERSONAJE. ALEGRE lo guarda aparte y viene con
-- el personaje de serie; TÁCTICO / ESTELAR, el de siempre (icono)
function UF:PortMode()
	local u = HUI.db and HUI.db.unitframes or {}
	if HUI.isAlegre then return u.portraitAlegre or "PORTRAIT" end
	return u.portrait or "ICON"
end

-- Ranura en cuña: borde (color del marco) · fondo oscuro · barra
local function WedgeSlot(sk, flip, x, top, w, h, color)
	local side = flip and "RIGHT" or "LEFT"
	local dir = flip and -1 or 1
	local maskFile = flip and "wedge_l.tga" or "wedge_r.tga"
	if HUI.isAlegre then maskFile = ALEGRE_BAR end -- ALEGRE: barra recta
	if HUI.isEstelar then maskFile = "Estelar\\pill.tga" end -- ESTELAR v2: píldora dentro de la bandeja
	local outer = sk:CreateTexture(nil, "BACKGROUND", nil, 2)
	outer:SetTexture(M.white)
	outer:SetVertexColor(unpack(HUI.isAlegre and ALEGRE_TRACK or C.border))
	outer:SetPoint("TOP" .. side, sk, "TOP" .. side, x * dir, -top)
	outer:SetSize(w + 6, h + 6)
	Masked(sk, outer, nil, nil, maskFile)
	local ink = sk:CreateTexture(nil, "BACKGROUND", nil, 3)
	ink:SetTexture(M.white)
	ink:SetVertexColor(unpack(DARK))
	ink:SetPoint("TOP" .. side, outer, "TOP" .. side, 2 * dir, -2)
	ink:SetSize(w + 2, h + 2)
	Masked(sk, ink, nil, nil, maskFile)
	local bar = CreateBar(sk, h, color)
	bar:SetPoint("TOP" .. side, outer, "TOP" .. side, 3 * dir, -3)
	bar:SetWidth(w)
	local bm = bar:CreateMaskTexture()
	bm:SetTexture(TEX .. maskFile, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	bm:SetAllPoints(bar)
	bar:GetStatusBarTexture():AddMaskTexture(bm)
	if bar.bg then bar.bg:AddMaskTexture(bm) end
	if bar.huiInset then bar.huiInset:AddMaskTexture(bm) end
	bar.wedgeMask = bm
	bar.wedgeInk = ink -- (fondo oscuro: se oculta con la barra, ver ApplyResSkin)
	bar.huiMaskFile = TEX .. maskFile
	if bar.huiOutline then bar.huiOutline:SetAlpha(0) end -- ya tiene su marco
	if flip then bar:SetReverseFill(true) end
	return bar, outer
end

-- FORMA DEL RETRATO (2026-12-08): rombo de siempre u otras formas propias
-- (Media/Textures/port_*.tga). Una general (db.unitframes.portShape) y, si se
-- quiere, una por marco (portShape_<unidad>: player, target, targettarget,
-- pet, focus; las barras de lanzamiento siguen a su marco).
UF.PORT_SHAPES = { "DIAMOND", "CIRCLE", "SQUARE", "CHAMFER", "HEX", "SHIELD", "SLANT" }
local PORT_FILE = { DIAMOND = "diamond.tga", CIRCLE = "port_circle.tga", SQUARE = "port_square.tga",
	CHAMFER = "port_chamfer.tga", HEX = "port_hex.tga", SHIELD = "port_shield.tga", SLANT = "port_slant.tga" }
local portSkins = setmetatable({}, { __mode = "k" })

function UF:PortShape(key)
	local u = HUI.db.unitframes
	local v = (key and u["portShape_" .. key]) or u.portShape
	return PORT_FILE[v or ""] and v or ((HUI.isAlegre or HUI.isEstelar) and "CIRCLE" or "DIAMOND")
end
local function PortFile(key) return TEX .. PORT_FILE[UF:PortShape(key)] end

-- key = nil: forma general (y quita las de cada marco)
function UF:SetPortShape(key, shape)
	local u = HUI.db.unitframes
	if not key then
		u.portShape = (shape ~= "DIAMOND") and shape or nil
		for k in pairs(u) do if type(k) == "string" and k:match("^portShape_") then u[k] = nil end end
	else
		u["portShape_" .. key] = (shape ~= (u.portShape or "DIAMOND")) and shape or nil
	end
	self:ApplyPortShapes()
end

function UF:ApplyPortShapes()
	for sk in pairs(portSkins) do
		local file = PortFile(sk.portKey)
		for _, t in ipairs(sk.portTex) do t:SetTexture(file) end
		sk.portMask:SetTexture(file, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	end
end

-- Rombo de retrato (UF-1/UF-2 y marcos pequeños): anillo oscuro · borde ·
-- fondo teñido · retrato o icono recortado · gema de acento. Deja en sk:
-- portBg, portrait, portSize, gem. Devuelve el borde (para élite / raro).
-- key: unidad cuya FORMA DEL RETRATO sigue.
local function DiamondPort(sk, size, side, x, y, gemSize, key)
	local pf = CreateFrame("Frame", nil, sk)
	pf:SetFrameLevel(sk:GetFrameLevel() + 6)
	sk.portKey = key
	local file = PortFile(key)
	local function D(layer, sub, col)
		local t = pf:CreateTexture(nil, layer, nil, sub)
		t:SetTexture(file)
		t:SetPoint("CENTER")
		t:SetVertexColor(unpack(col))
		return t
	end
	local ring = D("BACKGROUND", 1, DARK)
	local border = D("BACKGROUND", 2, C.border)
	sk.portBg = D("BACKGROUND", 3, C.bgHi)
	local pic = pf:CreateTexture(nil, "ARTWORK")
	pic:SetPoint("CENTER")
	local pm = pf:CreateMaskTexture()
	pm:SetTexture(file, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	pm:SetAllPoints(sk.portBg)
	pic:AddMaskTexture(pm)
	sk.portTex, sk.portMask = { ring, border, sk.portBg }, pm
	portSkins[sk] = true
	sk.portrait = pic
	sk.gem = pf:CreateTexture(nil, "OVERLAY")
	sk.gem:SetTexture(TEX .. "diamond.tga")
	sk.gem:SetVertexColor(unpack(C.accent))
	if HUI.isAlegre or HUI.isEstelar then sk.gem:SetAlpha(0) end -- ALEGRE / ESTELAR: sin gema
	sk.portRing = border -- ALEGRE: aro del color de clase / reacción
	sk.pf = pf
	-- Tamaño y posición en vivo (HUB-1 > UNIT FRAMES > ROMBO):
	-- scale × tamaño base · dx > 0 = hacia las barras · dy > 0 = arriba
	local dir = side == "LEFT" and 1 or -1
	sk.portDir = dir -- el diseñador de HUB-1 lo usa al arrastrar el rombo
	gemSize = gemSize or 11
	function sk.LayoutPort(scale, dx, dy)
		local sz = math.max(16, math.floor(size * (scale or 1) + 0.5))
		sk.portDX = dx or 0
		local rw = math.max(2, math.floor(sz * (HUI.isAlegre and 0.06 or 0.045) + 0.5)) -- 3 px con 66 (ALEGRE: aro de 4)
		pf:SetSize(sz, sz)
		pf:ClearAllPoints()
		pf:SetPoint("TOP" .. side, sk, "TOP" .. side, x + (dx or 0) * dir, y + (dy or 0))
		ring:SetSize(sz, sz)
		border:SetSize(sz - 2 * rw, sz - 2 * rw)
		sk.portSize = sz - 4 * rw
		sk.portBg:SetSize(sk.portSize, sk.portSize)
		pic:SetSize(sk.portSize, sk.portSize)
		local g = math.max(6, math.floor(gemSize * (scale or 1) + 0.5))
		sk.gem:SetSize(g, g)
		sk.gem:ClearAllPoints()
		sk.gem:SetPoint("CENTER", pf, "BOTTOM", 0, math.floor(g * 0.36 + 0.5))
	end
	sk.LayoutPort(1, 0, 0)
	return border
end

local EstelarSkin -- (más abajo) ESTELAR v2
local function BuildSkinB(f)
	local sk = CreateFrame("Frame", nil, f)
	sk:SetAllPoints(f)
	local flip = f.mirror
	local side, other = flip and "RIGHT" or "LEFT", flip and "LEFT" or "RIGHT"
	local dir = flip and -1 or 1
	local isTarget = f.unit == "target" or f == UF.target
	local _, _, _, pwTop, lvTop = BMetrics()
	local hpH, pwH = BHp(), BPw()

	-- Barras (debajo del rombo)
	local hpW = W - 6
	local pwW = HUI.isEstelar and W or math.floor(W * 0.70) -- ESTELAR: las dos barras iguales
	local outer2
	sk.hp, sk.hpOuter = WedgeSlot(sk, flip, B_X, B_TOP, hpW, hpH, HEALTH)
	sk.power, outer2 = WedgeSlot(sk, flip, B_X, pwTop, pwW - 6, pwH)
	sk.powerOuter = outer2
	sk.huiBorder = { sk.hpOuter, outer2 }
	HUI:AddTrail(sk.hp)
	HUI:AttachPrediction(sk.hp, flip) -- sanación entrante y absorciones
	HUI:AddFlow(sk.hp)
	HUI:AddFlow(sk.power)

	-- ■ [UF-1] NOMBRE (sobre la vida, empezando junto al rombo)
	sk.led = HUI:CreateLED(sk)
	-- pad: hueco extra cuando la cabeza del dragón de rango cae sobre el nombre
	function sk.PlaceLED(pad)
		sk.led:ClearAllPoints()
		sk.led:SetPoint(side, sk, "TOP" .. side, (B_X + 10 + (pad or 0)) * dir, -B_TOP / 2)
	end
	sk.PlaceLED(0)
	sk.code = HUI:TacFont(HUI:CreateText(sk, 10, C.text, true), 11)
	sk.code:SetText(f.code_text)
	sk.code:SetPoint(side, sk.led, other, 12 * dir, 0)
	local tag = HUI:CodeTag(sk, sk.code, isTarget and C.accent or nil)
	tag:ClearAllPoints()
	tag:SetPoint("TOPLEFT", sk.code, "TOPLEFT", -6, 2)
	tag:SetPoint("BOTTOMRIGHT", sk.code, "BOTTOMRIGHT", 6, -1)
	sk.name = HUI:TacFont(HUI:CreateText(sk, 14, C.accent, true), 15)
	sk.name:SetJustifyH(side)
	sk.name:SetPoint(side, sk.code, other, 12 * dir, 0)
	HUI:AutoFit(sk.name, W - 110, 9)

	-- Vida en número, centrada en la barra
	local hpF = math.max(10, math.min(18, math.floor(hpH * 0.72 + 0.5)))
	-- (en su propio marco, por encima de la sanación entrante)
	local tf = CreateFrame("Frame", nil, sk)
	tf:SetAllPoints(sk.hp)
	tf:SetFrameLevel(sk.hp:GetFrameLevel() + 4)
	sk.hpText = HUI:TacFont(HUI:CreateText(tf, hpF, C.text), hpF)
	sk.hpText:SetPoint("CENTER", tf, "CENTER", -8 * dir, 0)
	-- (la clase / tipo no se muestra en esta piel)
	sk.label = HUI:CreateText(sk, 9, C.dim)
	sk.label:Hide()

	-- Etiqueta de nivel con punta  [LV 40>
	local lv = CreateFrame("Frame", nil, sk)
	sk.lv = lv
	lv:SetSize(54, 16)
	lv:SetPoint("TOP" .. side, sk, "TOP" .. side, (B_X + 6) * dir, -lvTop)
	local lbg = lv:CreateTexture(nil, "BACKGROUND")
	lbg:SetAllPoints()
	lbg:SetTexture(TEX .. (flip and "chev_l.tga" or "chev_r.tga"))
	lbg:SetVertexColor(unpack(C.bgHi))
	sk.level = HUI:TacFont(HUI:CreateText(lv, 10, C.text, true), 12)
	sk.level:SetPoint("CENTER", lv, "CENTER", -3 * dir, 0)
	sk.combat = HUI:CreateIcon(sk, "triangle_alert", 10, C.warn, "OVERLAY")
	sk.combat:SetPoint(side, lv, other, 6 * dir, 0)
	sk.combat:Hide()
	-- Experiencia (solo UF-1, mientras no estés al nivel máximo): línea fina
	-- en el acento bajo la etiqueta de nivel; el descanso, más suave
	if not isTarget then
		local xw = math.floor(pwW * 0.78)
		local function XBar(layer, a)
			local b = CreateFrame("StatusBar", nil, sk)
			b:SetSize(xw, 3)
			b:SetPoint("TOP" .. side, sk, "TOP" .. side, (B_X + 6) * dir, -(lvTop + 19))
			b:SetStatusBarTexture(M.white)
			b:SetStatusBarColor(C.accent[1], C.accent[2], C.accent[3], a)
			b:SetMinMaxValues(0, 1)
			b:SetValue(0)
			if flip then b:SetReverseFill(true) end
			return b
		end
		sk.xpRest = XBar(nil, 0.35)
		local tr = sk.xpRest:CreateTexture(nil, "BACKGROUND")
		tr:SetAllPoints()
		tr:SetTexture(M.white)
		tr:SetVertexColor(unpack(C.bgHi))
		sk.xp = XBar(nil, 1)
		sk.xp:SetFrameLevel(sk.xpRest:GetFrameLevel() + 1)
		sk.xpRest:Hide()
		sk.xp:Hide()
		-- Ratón sobre el nivel o la línea: tooltip de experiencia. Los clics
		-- pasan al marco (seleccionar / menú) si el cliente lo permite.
		local hz = CreateFrame("Frame", nil, sk)
		hz:SetPoint("TOPLEFT", lv, "TOPLEFT", -2, 2)
		hz:SetPoint("BOTTOMRIGHT", sk.xpRest, "BOTTOMRIGHT", 2, -3)
		hz:SetFrameLevel(sk:GetFrameLevel() + 8)
		if hz.SetMouseClickEnabled and hz.SetMouseMotionEnabled then
			hz:SetMouseMotionEnabled(true)
			hz:SetMouseClickEnabled(false)
		else
			hz:EnableMouse(true)
		end
		hz:SetScript("OnEnter", function(self)
			if not HUI.AddXPTooltip then return end
			GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT", 0, -4)
			if HUI:AddXPTooltip(GameTooltip) then GameTooltip:Show() else GameTooltip:Hide() end
		end)
		hz:SetScript("OnLeave", GameTooltip_Hide)
		hz:Hide()
		sk.xpZone = hz
	end
	local cpX = B_X + 6 + 54 + 22
	-- POP, PODER fuera de Player (sk.powerShift): nivel, experiencia y
	-- recurso de clase suben lo que ocupaba la barra
	local pwGap = pwH + 9 -- (lvTop - pwTop en BMetrics: BPw() + 6 + 3)
	local function Up() return sk.powerShift and pwGap or 0 end
	sk.placeCP = function(cp)
		local w = math.max(40, pwW - cpX + B_X - 4)
		cp:SetPoint("TOP" .. side, sk, "TOP" .. side, cpX * dir, -(lvTop + 6 - Up()))
		cp:SetWidth(w)
	end
	if HUI.isAlegre then
		sk.placeBelow = function()
			lv:ClearAllPoints()
			lv:SetPoint("TOP" .. side, sk, "TOP" .. side, (B_X + 6) * dir, -(lvTop - Up()))
			lv.huiPts = nil -- (ApplyTextOffsets vuelve a leer su sitio)
			for _, b in ipairs({ sk.xpRest or false, sk.xp or false }) do
				if b then
					b:ClearAllPoints()
					b:SetPoint("TOP" .. side, sk, "TOP" .. side, (B_X + 6) * dir, -(lvTop + 19 - Up()))
				end
			end
		end
	end

	-- Rombo: anillo oscuro · borde · fondo teñido · retrato / icono · gema
	local pBorder = DiamondPort(sk, B_PORT, side, 0, -8, nil, f.unit)
	table.insert(sk.huiBorder, pBorder)
	-- Adorno del rombo (arte propio, Media\Textures\Crests y \Dragons):
	-- blasón de clase (jugadores) o dragón de rango (raro / élite / jefe).
	-- Por debajo de la piel: barras, textos y anillo del rombo quedan encima.
	local of = CreateFrame("Frame", nil, sk)
	sk.ornFrame = of
	of:SetFrameLevel(math.max(0, sk:GetFrameLevel() - 1))
	of:SetAllPoints(sk.pf)
	sk.orn = of:CreateTexture(nil, "ARTWORK")
	sk.orn:SetPoint("CENTER", sk.pf, "CENTER")
	sk.orn:Hide()
	sk.side = side

	-- ALEGRE: sin LED ni código; el nombre empieza junto al retrato, en
	-- blanco; el nivel en una píldora dorada
	if HUI.isAlegre then
		sk.led:Hide()
		sk.code:Hide()
		tag:Hide()
		sk.name:ClearAllPoints()
		sk.name:SetPoint(side, sk, "TOP" .. side, (B_X + 10) * dir, -B_TOP / 2)
		sk.name:SetTextColor(unpack(C.text))
		HUI:Slice(lbg, "round_s_fill.tga", 8)
		lbg:SetVertexColor(0.96, 0.77, 0.26, 1)
		sk.level:SetTextColor(0.16, 0.10, 0.0, 1)
		sk.level:SetShadowOffset(0, 0)
		sk.level:ClearAllPoints()
		sk.level:SetPoint("CENTER", lv, "CENTER", 0, 0)
		AlegreOutline(sk)
	end
	if HUI.isEstelar then EstelarSkin(sk, f, side, other, dir, tag, lbg, hpW, pwTop, pwH) end

	return sk
end

-- ESTELAR v2 (2026-12-10, maqueta «unit frames v2» del lienzo): bandeja
-- redondeada con borde cian y las dos barras en píldora (vida / recurso), la
-- XP en una banda fina debajo, el nivel en una caja junto al dial, el nombre
-- en el extremo de fuera, sin LED ni código. Dial: retrato redondo con bisel
-- dentado; élite / raro / jefe suman el medallón con el dragón del juego
-- (el mismo que en ALEGRE; ver ClassDragon).
local EST_NAME = { 0.50, 0.85, 1.00, 1 }
local EST_XP = { 0.70, 0.42, 1.00 }
function EstelarSkin(sk, f, side, other, dir, tag, lbg, hpW, pwTop, pwH)
	sk.led:Hide()
	sk.code:Hide()
	tag:Hide()
	sk.PlaceLED = nil
	-- sin el marco propio de cada barra: las rodea la bandeja
	-- (Hide: ApplyDesign vuelve a poner el alfa de la pieza RECURSO)
	sk.hpOuter:Hide()
	sk.powerOuter:Hide()
	sk.huiBorder = {}
	-- Bandeja: borde cian (relleno redondeado) y fondo oscuro 2 px dentro
	local x0 = B_X - 5
	local top, bottom = B_TOP - 5, pwTop + pwH + 6 + 5
	local w = hpW + 6 + 10
	local function Slab(sub, col, inset)
		local t = sk:CreateTexture(nil, "BACKGROUND", nil, sub)
		HUI:Slice(t, "round_fill.tga", 12)
		t:SetVertexColor(unpack(col))
		t:SetPoint("TOP" .. side, sk, "TOP" .. side, (x0 + inset) * dir, -(top + inset))
		t:SetSize(w - 2 * inset, bottom - top - 2 * inset)
		return t
	end
	sk.tray = Slab(0, C.border, 0)
	sk.trayFill = Slab(1, { 0.035, 0.075, 0.13, 0.96 }, 2)
	-- Nombre en el extremo de fuera, sobre la bandeja
	sk.name:ClearAllPoints()
	sk.name:SetPoint("BOTTOM" .. other, sk, "TOP" .. other, -6 * dir, -(top - 1))
	sk.name:SetJustifyH(other)
	sk.name:SetTextColor(unpack(EST_NAME))
	-- Nivel: caja con borde cian junto al dial, encima de la bandeja
	local lv = sk.lv
	lv:ClearAllPoints()
	lv:SetSize(50, 17)
	lv:SetPoint("BOTTOM" .. side, sk, "TOP" .. side, (B_X + 24) * dir, -(top + 1)) -- pasado el dial
	HUI:Slice(lbg, "round_s_fill.tga", 6)
	lbg:SetVertexColor(0.02, 0.04, 0.07, 1)
	local le = lv:CreateTexture(nil, "BACKGROUND", nil, -1)
	HUI:Slice(le, "round_s_fill.tga", 6)
	le:SetVertexColor(unpack(C.border))
	le:SetPoint("TOPLEFT", -2, 2)
	le:SetPoint("BOTTOMRIGHT", 2, -2)
	sk.level:ClearAllPoints()
	sk.level:SetPoint("CENTER", lv, "CENTER", 0, 0)
	sk.level:SetTextColor(unpack(C.accent))
	sk.combat:ClearAllPoints()
	sk.combat:SetPoint(other, lv, side, -6 * dir, 0)
	-- XP: banda fina bajo la bandeja, con borde cian
	if sk.xp then
		local xw = hpW - 24
		for _, b in ipairs({ sk.xpRest, sk.xp }) do
			b:ClearAllPoints()
			b:SetSize(xw, 4)
			b:SetPoint("TOP" .. side, sk, "TOP" .. side, (B_X + 18) * dir, -(bottom + 4))
		end
		local xe = sk:CreateTexture(nil, "BACKGROUND", nil, 0)
		HUI:Slice(xe, "round_s_fill.tga", 4)
		xe:SetVertexColor(unpack(C.border))
		xe:SetPoint("TOPLEFT", sk.xpRest, "TOPLEFT", -2, 2)
		xe:SetPoint("BOTTOMRIGHT", sk.xpRest, "BOTTOMRIGHT", 2, -2)
		sk.xpRest:HookScript("OnShow", function() xe:Show() end)
		sk.xpRest:HookScript("OnHide", function() xe:Hide() end)
		xe:SetShown(sk.xpRest:IsShown())
		sk.estXP = EST_XP
	end
	-- Dial: bisel dentado alrededor del retrato (toma el color del rango)
	local pf = sk.pf
	local bz = pf:CreateTexture(nil, "BACKGROUND", nil, 0)
	bz:SetTexture(TEX .. "Estelar\\bezel.tga")
	bz:SetPoint("CENTER")
	bz:SetVertexColor(unpack(C.border))
	local function Bez() local s = pf:GetWidth() bz:SetSize(s * 1.24, s * 1.24) end
	hooksecurefunc(pf, "SetSize", Bez)
	Bez()
	sk.bezel = bz
	table.insert(sk.huiBorder, bz)
	if sk.portTex and sk.portTex[2] then table.insert(sk.huiBorder, sk.portTex[2]) end
	-- Medallón (abajo, del lado de la bandeja): aro del color del rango,
	-- fondo oscuro y el dragón del juego dentro (lo coloca ClassDragon)
	local md = CreateFrame("Frame", nil, pf)
	md:SetFrameLevel(pf:GetFrameLevel() + 4)
	md:SetSize(28, 28)
	md:SetPoint("CENTER", pf, "BOTTOM" .. other, -6 * dir, 6)
	md.ring = md:CreateTexture(nil, "BACKGROUND")
	md.ring:SetTexture(TEX .. "port_circle.tga")
	md.ring:SetAllPoints()
	md.fill = md:CreateTexture(nil, "BORDER")
	md.fill:SetTexture(TEX .. "port_circle.tga")
	md.fill:SetPoint("TOPLEFT", 3, -3)
	md.fill:SetPoint("BOTTOMRIGHT", -3, 3)
	md.fill:SetVertexColor(0.08, 0.05, 0.01, 1)
	md:Hide()
	sk.medal = md
end

-- Degradado en una barra de la piel DIAMOND: oscuro junto al rombo, el color
-- pleno hacia el final del relleno. Va después de SetStatusBarColor.
local function Gradient(bar, reverse)
	if HUI.isAlegre then return end -- ALEGRE: el brillo lo pone la textura
	local tex = bar and bar:GetStatusBarTexture()
	if not (tex and tex.SetGradient) then return end
	pcall(function()
		local r, g, b = tex:GetVertexColor()
		local dr, dg, db = r * 0.38, g * 0.38, b * 0.38
		local lr, lg, lb = math.min(1, r * 0.85 + 0.15), math.min(1, g * 0.85 + 0.15), math.min(1, b * 0.85 + 0.15)
		if reverse then dr, dg, db, lr, lg, lb = lr, lg, lb, dr, dg, db end
		if CreateColor then
			tex:SetGradient("HORIZONTAL", CreateColor(dr, dg, db, 1), CreateColor(lr, lg, lb, 1))
		else
			tex:SetGradient("HORIZONTAL", dr, dg, db, lr, lg, lb)
		end
	end)
end

-- Adorno del rombo de UF-1 / UF-2 (HUB-1 > UNIT FRAMES > BLASÓN / DRAGÓN).
-- Texturas cuadradas centradas en el rombo; ORN_H = semilado en unidades del
-- arte, donde 80 = medio rombo (tools/gen_crests.py + export_crests_tga.py).
-- El dragón mira hacia las barras: tal cual en UF-2, en espejo en UF-1.
local CRESTS = { WARRIOR = 1, PALADIN = 1, HUNTER = 1, ROGUE = 1, PRIEST = 1, DEATHKNIGHT = 1, SHAMAN = 1,
	MAGE = 1, WARLOCK = 1, MONK = 1, DRUID = 1, DEMONHUNTER = 1, EVOKER = 1 }
local CREST_H, DRAG_H = 160, 215
local function PaintOrnament(sk, u, isPlayer)
	local o = sk.orn
	if not o then return end
	if HUI.isAlegre then o:Hide() return end -- ALEGRE: sin blasón ni dragón
	local file, h, mirror
	if HUI.isEstelar then
		-- ESTELAR (2026-12-10): sin blasón; los PNJ de rango llevan un aro
		-- metálico por fuera del retrato: élite y jefes en oro, raros en
		-- plata, raros élite en plata con filo y sello de oro. RANGO > NO
		-- lo quita. Arte propio (tools/gen_estelar.py), 128 = semilado.
		local cl = not isPlayer and (Opt("rankDragon") or "WING") ~= "OFF" and HUI:GetClassification(u)
		local k = cl and cl.key
		if k == "boss" then k = "elite" end
		if k == "elite" or k == "rare" or k == "rareelite" then
			local sz = sk.pf:GetWidth()
			o:SetTexture(TEX .. "Estelar\\arc_" .. k .. ".tga")
			o:SetSize(sz * 128 / 80, sz * 128 / 80)
			if sk.side == "LEFT" then o:SetTexCoord(1, 0, 0, 1) else o:SetTexCoord(0, 1, 0, 1) end
			o:Show()
		else
			o:Hide()
		end
		if sk.PlaceLED and sk.ledPad ~= 0 then sk.ledPad = 0 sk.PlaceLED(0) end
		return
	end
	if isPlayer then
		local _, class = UnitClass(u)
		if class and issecretvalue and issecretvalue(class) then class = nil end
		if Opt("crest") ~= "OFF" and class and CRESTS[class] then
			file, h, mirror = "Crests\\crest_" .. class, CREST_H, sk.side == "RIGHT"
		end
	else
		local mode = Opt("rankDragon") or "WING"
		local cl = mode ~= "OFF" and HUI:GetClassification(u)
		if cl and cl.key then
			file, h, mirror = "Dragons\\drag_" .. cl.key .. (mode == "NOWING" and "_nw" or ""), DRAG_H, sk.side == "LEFT"
		end
	end
	local pad = 0
	if file then
		local sz = sk.pf:GetWidth()
		o:SetTexture(TEX .. file .. ".tga")
		o:SetSize(sz * h / 80, sz * h / 80)
		if mirror then o:SetTexCoord(1, 0, 0, 1) else o:SetTexCoord(0, 1, 0, 1) end
		o:Show()
		-- La cabeza del dragón sobresale ~0.53 rombos hacia las barras
		if h == DRAG_H then
			pad = math.max(0, math.floor((sk.portDX or 0) + sz * 1.03 - (B_X + 10) + 6))
		end
	else
		o:Hide()
	end
	if sk.PlaceLED and sk.ledPad ~= pad then
		sk.ledPad = pad
		sk.PlaceLED(pad)
	end
end

-- Rombo: icono de clase (jugadores) o retrato (HUB-1 > UNIT FRAMES > RETRATO)
local CLASS_ICONS = [[Interface\WorldStateFrame\Icons-Classes]]
local function PaintPortrait(sk, u)
	local pic, size = sk.portrait, sk.portSize
	local isPlayer = SafeBool(UnitIsPlayer, u)
	local _, class = UnitClass(u)
	-- (la clase puede ser SECRETA: nunca se usa como clave de tabla)
	if class and issecretvalue and issecretvalue(class) then class = nil end
	local cc = isPlayer and class and RAID_CLASS_COLORS[class]
	-- Fondo del rombo teñido con el color de clase (PNJ y mascotas: el normal)
	if cc then
		sk.portBg:SetVertexColor(cc.r * 0.35 + 0.05, cc.g * 0.35 + 0.05, cc.b * 0.35 + 0.05, 1)
	else
		sk.portBg:SetVertexColor(unpack(C.bgHi))
	end
	if sk.gem then sk.gem:SetVertexColor(unpack(C.accent)) end
	-- ALEGRE: aro del color de clase (jugadores) o de reacción (PNJ)
	if HUI.isAlegre and sk.portRing then
		local r, g, b = 0.35, 0.85, 0.45
		if cc then
			r, g, b = cc.r, cc.g, cc.b
		else
			local okR, react = pcall(UnitReaction, u, "player")
			if okR and type(react) == "number" and not (issecretvalue and issecretvalue(react)) then
				if react <= 3 then r, g, b = 1.0, 0.36, 0.36
				elseif react == 4 then r, g, b = 1.0, 0.82, 0.30 end
			end
		end
		sk.portRing:SetVertexColor(r, g, b, 1)
	end
	local coords = isPlayer and class and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
	-- Paquete de iconos elegido en HUB-1 > STYLE (Widgets.lua: CustomClassIcon)
	if UF:PortMode() == "ICON" and isPlayer and class and HUI:CustomClassIcon(pic, class, u) then
		pic:SetSize(size * 0.86, size * 0.86)
	elseif UF:PortMode() == "ICON" and isPlayer and coords then
		pic:SetTexture(CLASS_ICONS)
		pic:SetTexCoord(unpack(coords))
		pic:SetSize(size * 0.86, size * 0.86)
	else
		SetPortraitTexture(pic, u)
		pic:SetTexCoord(0.12, 0.88, 0.12, 0.88)
		pic:SetSize(size, size)
	end
	PaintOrnament(sk, u, isPlayer)
end

-- Ajuste del rombo de cada marco (db.unitframes.portScale_/portX_/portY_<unidad>)
function UF:LayoutPort(f)
	local sk = f and f.skins and f.skins.DIAMOND
	if not (sk and sk.LayoutPort) then return end
	local u, key = HUI.db.unitframes, f.unit
	sk.LayoutPort(u["portScale_" .. key] or 1, u["portX_" .. key] or 0, u["portY_" .. key] or 0)
	f.portAt = nil
	if UnitExists(key) then PaintPortrait(sk, key) end
end

function UF:LayoutPorts()
	for _, f in ipairs({ self.player, self.target, self.tot, self.pet, self.focus }) do
		if f then self:LayoutPort(f) end
	end
	-- Rombos de las barras de lanzamiento
	for _, cb in pairs(self:CastBars()) do
		if cb.bOn then self:LayoutCast(cb) end
	end
end

function UF:UpdatePortrait(f)
	local sk = f.skins and f.skins.DIAMOND
	if not (sk and f.shape == "DIAMOND") then return end
	if not UnitExists(f.unit) then return end
	PaintPortrait(sk, f.unit)
end

-- Experiencia de UF-1 (piel DIAMOND)
local function MaxLevel()
	return (GetMaxLevelForPlayerExpansion and GetMaxLevelForPlayerExpansion())
		or (GetMaxPlayerLevel and GetMaxPlayerLevel()) or MAX_PLAYER_LEVEL or 60
end
function UF:UpdateXP()
	local f = self.player
	local sk = f and f.skins and f.skins.DIAMOND
	if not (sk and sk.xp) then return end
	local ok, show, cur, max, rest = pcall(function()
		local lvl, top = UnitLevel("player"), MaxLevel()
		local disabled = IsXPUserDisabled and IsXPUserDisabled()
		local m = UnitXPMax("player") or 0
		return lvl < top and not disabled and m > 0, UnitXP("player") or 0, m, GetXPExhaustion() or 0
	end)
	show = ok and show and f.shape == "DIAMOND"
	sk.xp:SetShown(show and true or false)
	sk.xpRest:SetShown(show and true or false)
	if sk.xpZone then sk.xpZone:SetShown(show and true or false) end
	if not show then return end
	sk.xp:SetMinMaxValues(0, max)
	sk.xp:SetValue(cur)
	sk.xpRest:SetMinMaxValues(0, max)
	sk.xpRest:SetValue(math.min(max, cur + rest))
	local xc = sk.estXP or C.accent -- ESTELAR v2: violeta
	sk.xp:SetStatusBarColor(xc[1], xc[2], xc[3], 1)
	sk.xpRest:SetStatusBarColor(xc[1], xc[2], xc[3], 0.35)
end

-- Marcos pequeños (se refrescan cada 0.2 s): el retrato solo se vuelve a
-- pintar si cambia la unidad o la opción, o como mucho cada 2 s
local function MiniPortrait(t, u)
	local sk = t.skins and t.skins.DIAMOND
	if not (sk and t.shape == "DIAMOND") then return end
	local mode = UF:PortMode()
	local now = GetTime()
	local okG, g = pcall(UnitGUID, u)
	local okS, same = pcall(function() return okG and g ~= nil and g == t.portGUID end)
	if okS and same and t.portMode == mode and now - (t.portAt or 0) < 2 then return end
	if not okS and now - (t.portAt or 0) < 2 then return end
	t.portGUID = (okS and okG) and g or nil
	t.portMode, t.portAt = mode, now
	PaintPortrait(sk, u)
end

---------------------------------------------------------------------------
-- Unit frame
---------------------------------------------------------------------------
local function CreateUnitFrame(group, unit, code, mirror)
	-- Soporte (invisible) dentro del grupo: el grupo es lo que se mueve
	local holder = CreateFrame("Frame", "Enso_" .. unit .. "Holder", group)
	Dims(unit)
	local fh, _, fw = Metrics()
	holder:SetSize(fw, fh)

	-- Botón seguro con todo el contenido
	local f = CreateFrame("Button", "Enso_" .. unit, holder, "SecureUnitButtonTemplate")
	f:SetAllPoints(holder)
	f:SetAttribute("unit", unit)
	f:SetAttribute("type1", "target")
	f:SetAttribute("type2", "togglemenu")
	f:RegisterForClicks("AnyUp")
	f.unit, f.holder, f.mirror = unit, holder, mirror

	-- Marca de objetivo sobre el retrato (o el centro de arriba)
	HUI:AttachRaidMark(f, 22, 2)
	f.huiMarkAt = function()
		local sk = f.skins and f.skins[f.shape]
		return (sk and sk.pf and sk.pf:IsShown() and sk.pf) or f
	end

	f:SetScript("OnEnter", function(self)
		GameTooltip_SetDefaultAnchor(GameTooltip, self)
		GameTooltip:SetUnit(self.unit)
		GameTooltip:Show()
	end)
	f:SetScript("OnLeave", GameTooltip_Hide)
	ClickCastFrames = ClickCastFrames or {}
	ClickCastFrames[f] = true

	-- La parte visual va en una "piel" por forma (UF:ApplyShape): cambiar de
	-- forma en vivo solo cambia qué piel se ve; el botón seguro no se toca.
	f.code_text = code
	f.skins = {}

	-- Etiqueta de clasificación (solo objetivo): pestaña ENCIMA del marco, a la
	-- izquierda (lado del nivel). Fuera de la cabecera: nunca tapa el nombre.
	if unit == "target" then
		local tag = CreateFrame("Frame", nil, f)
		tag:SetSize(50, 14)
		tag:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 8, -1)
		tag:SetFrameLevel(f:GetFrameLevel() + 10)
		tag.bg = HUI:CreateBackground(tag, { 1, 0.82, 0.1, 1 })
		tag.text = HUI:CreateText(tag, 8, { 0.07, 0.07, 0.07, 1 }, true)
		tag.text:SetShadowOffset(0, 0)
		tag.text:SetPoint("CENTER", 0, 0)
		tag:Hide()
		f.classTag = tag
	end

	if unit == "player" then
		f.cp = CreateBar(f, CP_H, C.text)
		f.cp:SetFrameLevel(f:GetFrameLevel() + 5)
		f.cp.dividers = {}
		f.cp:Hide()
	end

	UF:ApplyShape(f)
	return f
end

-- Posición de los textos de UF-1 / UF-2 (HUB-1 > UNIT FRAMES > TEXTOS):
-- desplazamiento X / Y sobre donde los deja cada forma. Se guardan los
-- puntos originales de cada texto (por piel) y se vuelven a poner sumando.
-- db.unitframes.textOff = { player = { name = { x, y }, ... }, target = {...} }
-- ZEN, Target: el nivel, las espadas y el dragón cuelgan del principio del nombre,
-- que cambia de sitio con cada objetivo. Junto al nombre tienen que correrse con
-- él; si el usuario los lleva a otro lado o a otra línea, no: entonces cuelgan de
-- un nombre de referencia invisible, el tuyo, que es el que enseña el diseñador.
-- nil donde no hace falta.
function UF:NameRefs(f, sk)
	if f.shape ~= "MINIMAL" or not f.mirror or not (sk.name and sk.level) then return nil end
	if not sk.nameRef then
		local n, l = HUI:CreateText(sk, 15, C.text, true), HUI:CreateText(sk, 11, C.dim, true)
		n:SetPoint("BOTTOMRIGHT", sk, "TOPRIGHT", 0, -(M_NAME - 2))
		n:SetJustifyH("RIGHT")
		HUI:AutoFit(n, math.floor(W * 0.55), 9)
		l:SetPoint("BOTTOMRIGHT", n, "BOTTOMLEFT", -6, 1)
		l:SetText("00")
		n:SetAlpha(0)
		l:SetAlpha(0)
		sk.nameRef, sk.levelRef = n, l
	end
	sk.nameRef:SetText(SafeUpper(UnitName("player")) or "")
	return { [sk.name] = sk.nameRef, [sk.level] = sk.levelRef }
end
-- gap: cuánto puede ir a la derecha antes de pisar el nombre
function UF:AwayFromName(dx, dy, gap) return dx > gap or math.abs(dy) >= 12 end

UF.TEXT_KEYS = { "name", "level", "hpText", "label", "combat" }
function UF:ApplyTextOffsets(f)
	if not f then
		for _, fr in ipairs({ self.player, self.target }) do if fr then self:ApplyTextOffsets(fr) end end
		return
	end
	local sk = f.skins and f.skins[f.shape]
	if not sk then return end
	local all = HUI.db.unitframes.textOff
	local mine = all and all[f.unit] or {}
	-- Región que se mueve por cada pieza (en DIAMOND B el nivel es la
	-- etiqueta entera, no solo su texto)
	local reg, off = {}, {}
	for _, key in ipairs(self.TEXT_KEYS) do
		local r = (key == "level" and sk.lv) or sk[key]
		if r and r.GetNumPoints then
			reg[key] = r
			local o = mine[key]
			off[r] = { o and o[1] or 0, o and o[2] or 0 }
		end
	end
	local refs = self:NameRefs(f, sk)
	local function Away(key, gap)
		local o = refs and mine[key]
		return o and self:AwayFromName(o[1] or 0, o[2] or 0, gap) or false
	end
	local away = { level = Away("level", 6), combat = Away("combat", 25) }
	for _, key in ipairs(self.TEXT_KEYS) do
		local fs = reg[key]
		if fs then
			if not fs.huiPts then fs.huiPts = HUI:ReadPoints(fs) end
			local dx, dy = off[fs][1], off[fs][2]
			-- La etiqueta escalada guarda su esquina en el sitio
			local s = (fs == sk.lv) and (fs:GetScale() or 1) or 1
			if fs.huiPts and #fs.huiPts > 0 then
				fs:ClearAllPoints()
				for _, pt in ipairs(fs.huiPts) do
					-- Anclada a otra pieza: se descuenta lo que esa se movió,
					-- así mover una no arrastra a la otra
					local to, x = pt[2], pt[4] or 0
					if away[key] then to = refs[to] or to
					elseif key == "combat" and away.level then to, x = sk.name, -6 end -- el nivel dejó el hueco
					local a = off[to]
					local ax, ay = a and a[1] or 0, a and a[2] or 0
					fs:SetPoint(pt[1], to, pt[3], (x + dx - ax) / s, ((pt[5] or 0) + dy - ay) / s)
				end
			end
		end
	end
end

function UF:ApplyShape(f)
	if not f.huiCode then HUI:RegisterSection(f, "UF", "UNIT FRAMES") end
	local shape = Shape()
	local sk = f.skins[shape]
	if not sk then
		Dims(f.unit)
		sk = ((shape == "DIAMOND" and BuildSkinB) or (shape == "MINIMAL" and BuildSkinMin) or BuildSkin)(f)
		f.skins[shape] = sk
	end
	for _, other in pairs(f.skins) do other:SetShown(other == sk) end
	for _, k in ipairs(SKIN_FIELDS) do f[k] = sk[k] end
	f.shape = shape
	if shape == "DIAMOND" then self:LayoutPort(f) end
	if f.unit == "player" then self:UpdateXP() end
	if f.classTag then
		-- La etiqueta de élite / raro, por encima del rombo en DIAMOND
		f.classTag:ClearAllPoints()
		f.classTag:SetPoint("BOTTOMLEFT", f, "TOPLEFT", shape == "DIAMOND" and B_X or 8, -1)
	end
	self:ApplyTextOffsets(f)
	if f.cp then
		f.cp:ClearAllPoints()
		sk.placeCP(f.cp)
	end
	self:ApplyDesign(f)
	if f == self.player then self:ApplyResSkin(f) end
end

-- RECURSOS (Modules/Resources.lua, ZEN y POP): sitio de PODER y de RECURSO
-- DE CLASE; nil = como siempre (otros estilos)
local function ResSite(kind)
	local s = HUI.ResSite and HUI:ResSite(kind)
	return type(s) == "string" and s or nil
end

-- PODER fuera de Player: se ocultan su barra, su filo y su texto y lo de
-- debajo sube. Ocultar vale en combate (marcos sin plantilla segura, como
-- cp); recolocar, al salir de combate.
function UF:ApplyResSkin(f)
	local sk = f and f.skins and f.skins[f.shape]
	if not (sk and sk.placeBelow) then return end
	local s = ResSite("power")
	local off = (s ~= nil and s ~= "PLAYER") and true or false
	if (sk.powerOff or false) ~= off then
		sk.powerOff = off
		local ink = sk.power and sk.power.wedgeInk
		for _, r in ipairs({ sk.power or false, sk.powerOuter or false, ink or false, sk.pwText or false }) do
			if r then r:SetShown(not off) end
		end
	end
	if (sk.powerShift or false) ~= off then
		if InCombatLockdown() then
			self.pendingRes = true
			return
		end
		sk.powerShift = off
		sk.placeBelow()
		if f.cp then
			f.cp:ClearAllPoints()
			sk.placeCP(f.cp)
		end
		self:ApplyTextOffsets(f)
	end
end

-- Lo llama Resources (RS:Apply) cuando cambia algún sitio
function UF:ApplyResSites()
	if not self.player then return end
	self:ApplyResSkin(self.player)
	if self.player.cp then self:UpdateClassPower() end
	self:CirclePips()
end

function UF:OnRegenRes()
	self.pendingRes = false
	self:ApplyResSites()
end

-- Medidas en vivo (ANCHO, ALTO VIDA, ALTO PODER): se descartan las pieles de
-- UF-1/UF-2 y se vuelve a crear la activa con las medidas nuevas. El botón
-- seguro no cambia; solo su tamaño (fuera de combate).
function UF:Rebuild()
	if not (self.player and self.target) then return end
	if InCombatLockdown() then
		self.pendingRebuild = true
		return HUI:Print(L["Se aplicará al salir de combate."])
	end
	for _, f in ipairs({ self.player, self.target }) do
		for _, sk in pairs(f.skins) do
			sk:Hide()
			HUI:ReleaseAnim(sk) -- su agua y su rastro, fuera de los registros
		end
		wipe(f.skins)
	end
	if self.group then self.group:SetWidth(GroupW()) end
	self:SetShape()
end

-- Refrescar los datos (opciones que se leen al actualizar, p. ej. TEXTO DE VIDA)
function UF:RefreshAll()
	for _, f in ipairs({ self.player, self.target }) do
		if f and UnitExists(f.unit) then self:UpdateUnit(f) end
	end
	if self.tot then self:UpdateToT() end
end

-- Barras de lanzamiento de UF-1 y UF-2, cada una encendida o apagada por
-- separado (soportes movibles normales: se puede hacer también en combate).
function UF:ApplyCastParts()
	if not (self.player and self.target) then return end
	local anyOn = CastOn("player") or CastOn("target")
	if anyOn and not (self.player.cast or self.player.castOff) then
		self:CreateCasts()
		self:ApplySizes()
	end
	for _, which in ipairs({ "player", "target" }) do
		local castOn = CastOn(which)
		local f = self[which]
		local cb = f.cast or f.castOff
		if cb then
			local h = cb:GetParent()
			if castOn then
				f.cast, f.castOff = cb, nil
				HUI.movables[h.huiKey] = h
				h:Show()
				cb:SetUnit(which)
			else
				f.cast, f.castOff = nil, cb
				HUI.movables[h.huiKey] = nil
				if h.huiOverlay then h.huiOverlay:Hide() end
				cb:Clear()
				h:Hide()
			end
		end
	end
	if self.castPreview and not anyOn then self:PreviewCast(false) end
	self:ApplyCastStyle()
end

-- PIEZAS en vivo (HUB-1 > UNIT FRAMES > PIEZAS): cada pieza se crea la
-- primera vez que se enciende y se oculta al apagarla. ToT, mascota y los
-- soportes movibles son marcos seguros o movibles: solo fuera de combate.
function UF:ApplyParts()
	if not (self.player and self.target) then return end
	if InCombatLockdown() then
		self.pendingParts = true
		return HUI:Print(L["Se aplicará al salir de combate."])
	end
	-- ToT y mascota
	for key, create in pairs({ tot = "CreateToT", pet = "CreatePet" }) do
		local on = Opt(key) ~= false
		local f = self[key]
		if on and not f then
			self[create](self)
			self:ApplyScales()
			if key == "tot" then self:UpdateToT() end
		elseif f and on ~= (f.huiPartOn ~= false) then
			if on then RegisterUnitWatch(f) else UnregisterUnitWatch(f) f:Hide() end
		end
		if self[key] then self[key].huiPartOn = on end
	end
	-- Barras de lanzamiento (soportes movibles)
	self:ApplyCastParts()
	-- Auras del objetivo
	local aurasOn = Opt("auras") ~= false
	if aurasOn and not self.targetBlocks then self:CreateTargetAuras() end
	for part, b in pairs(self.targetBlocks or {}) do b:SetShown(self:TargetAuraOn(part)) end
	if aurasOn then self:UpdateAuras(self.target) end
	-- Recurso de clase
	self:UpdateClassPower()
	self:ApplyFonts()
end

-- Volver a montar las pieles con las medidas actuales. Cambia el tamaño de
-- los marcos seguros: fuera de combate (si no, al salir).
function UF:SetShape()
	if not (self.player and self.target) then return end
	if InCombatLockdown() then
		self.pendingShape = true
		return HUI:Print(L["Se aplicará al salir de combate."])
	end
	-- cada marco con sus medidas; la línea sigue la altura de UF-1
	local maxH = 0
	for _, f in ipairs({ self.player, self.target }) do
		Dims(f.unit)
		local fh, ly, fw = Metrics()
		if f.unit == "player" then LINE_Y = ly end
		if fh > maxH then maxH = fh end
		self:ApplyShape(f)
		f.holder:SetSize(fw, fh)
		if UnitExists(f.unit) then self:UpdateUnit(f) end
	end
	H = maxH
	if self.group then self.group:SetHeight(H + CP_H + 3) end
	self:ApplyMiniShape(self.tot)
	self:ApplyMiniShape(self.pet)
	self:ApplyMiniShape(self.focus)
	self:ApplySizes()
	if self.tot then self:UpdateToT() end
	self:PlaceConnector()
	self:UpdateClassPower()
	self:ApplyFonts()
	self:ApplyCastStyle()
end

---------------------------------------------------------------------------
-- Actualización
---------------------------------------------------------------------------
-- Color de la vida: verde (como el video) o color de clase/reacción (Configuración > Style)
-- ROJA (2026-12-10, estilo ESTELAR): rojo intenso liso
local RED_HP = { 0.84, 0.16, 0.13 }
local function HealthColor(u)
	if HUI.db.style and HUI.db.style.health == "RED" then return RED_HP[1], RED_HP[2], RED_HP[3] end
	if HUI.db.style and HUI.db.style.health == "CLASS" then
		if SafeBool(UnitIsPlayer, u) then
			local class = HUI:UnitClassToken(u)
			local c = class and RAID_CLASS_COLORS[class]
			if c then return c.r, c.g, c.b end
		end
		local st = ReactionState(u)
		local col = (st == "alert" and C.accent) or (st == "warn" and C.warn) or HEALTH
		return col[1], col[2], col[3]
	end
	return HEALTH[1], HEALTH[2], HEALTH[3]
end

-- ARENA (UNIT FRAMES > BARRAS DE VIDA): un tono arena liso
local SAND = { 0.86, 0.72, 0.47 }
local function IsSand() return HUI.db.style and HUI.db.style.health == "SAND" end

-- BLANCO / NARANJA (UNIT FRAMES > BARRAS DE VIDA): vida blanca, naranja (acento)
-- bajo el 30 %; el recurso en gris claro. Sin brillo ni parpadeo.
local MONO_HP, MONO_PW, LOW = { 0.90, 0.90, 0.90 }, { 0.62, 0.62, 0.62 }, 0.30
local function IsMono() return HUI.db.style and HUI.db.style.health == "MONO" end
local monoCurve
local function MonoColor(u)
	-- Forever (y Retail fuera de instancias): valores normales
	local ok, low = pcall(function()
		local m = UnitHealthMax(u)
		return m > 0 and UnitHealth(u) / m < LOW
	end)
	if ok then
		if low then return C.accent[1], C.accent[2], C.accent[3] end
		return MONO_HP[1], MONO_HP[2], MONO_HP[3]
	end
	-- Valores secretos (Midnight): curva de color en escalón que evalúa el juego
	if C_CurveUtil and C_CurveUtil.CreateColorCurve and UnitHealthPercent and CreateColor then
		-- (C.accent cambia en el sitio: se compara el color, no la tabla)
		local key = string.format("%.3f%.3f%.3f", C.accent[1], C.accent[2], C.accent[3])
		if monoCurve == nil or (monoCurve and monoCurve.huiKey ~= key) then
			local okC, cv = pcall(function()
				local c = C_CurveUtil.CreateColorCurve()
				if c.SetType and Enum.LuaCurveType then c:SetType(Enum.LuaCurveType.Step) end
				c:AddPoint(0, CreateColor(C.accent[1], C.accent[2], C.accent[3], 1))
				c:AddPoint(LOW, CreateColor(MONO_HP[1], MONO_HP[2], MONO_HP[3], 1))
				return c
			end)
			monoCurve = okC and cv or false
			if monoCurve then monoCurve.huiKey = key end
		end
		if monoCurve then
			local okP, col = pcall(UnitHealthPercent, u, true, monoCurve)
			if okP and col and col.GetRGB then return col:GetRGB() end
		end
	end
	return MONO_HP[1], MONO_HP[2], MONO_HP[3]
end

-- UF-1, UF-2, ToT y mascota siguen UNIT FRAMES > BARRAS DE VIDA
local function PaintHealth(f, u)
	if IsSand() then return f.hp:SetStatusBarColor(SAND[1], SAND[2], SAND[3]) end
	if IsMono() then return f.hp:SetStatusBarColor(MonoColor(u)) end
	f.hp:SetStatusBarColor(HealthColor(u))
end

function UF:UpdateHealth(f)
	local u = f.unit
	if not UnitExists(u) then return end
	PaintHealth(f, u)
	if f.shape == "DIAMOND" then Gradient(f.hp, f.mirror) end
	HUI:UpdatePrediction(f.hp, u)
	f.hp:SetMinMaxValues(0, UnitHealthMax(u))
	HUI:SetBar(f.hp, UnitHealth(u), u)
	HUI:UpdateFlowLow(f.hp, u)
	if SafeBool(UnitIsDeadOrGhost, u) then
		f.hpText:SetText("DEAD")
		f.hpText:SetTextColor(unpack(C.accent))
	elseif not SafeBool(UnitIsConnected, u) then
		f.hpText:SetText("OFF")
		f.hpText:SetTextColor(unpack(C.dim))
	else
		SetHealthText(f.hpText, u)
		f.hpText:SetTextColor(unpack(C.text))
	end
	-- MINIMAL: % junto al número
	local sk = f.skins and f.skins[f.shape]
	if sk and sk.pct then
		local alive = SafeBool(UnitIsConnected, u) and not SafeBool(UnitIsDeadOrGhost, u)
		if alive and UnitHealthPercent and PercentCurve() then
			if not pcall(sk.pct.SetFormattedText, sk.pct, "%.0f%%", UnitHealthPercent(u, true, PercentCurve())) then
				sk.pct:SetText("")
			end
		else
			sk.pct:SetText("")
		end
	end
end

function UF:UpdatePower(f)
	local u = f.unit
	if not UnitExists(u) then return end
	local ptype, token = UnitPowerType(u)
	f.power:SetMinMaxValues(0, UnitPowerMax(u, ptype))
	HUI:SetBar(f.power, UnitPower(u, ptype), u)
	if IsMono() then
		f.power:SetStatusBarColor(MONO_PW[1], MONO_PW[2], MONO_PW[3])
	else
		local c = (token and PowerBarColor[token]) or PowerBarColor[ptype] or { r = 0.3, g = 0.5, b = 1 }
		f.power:SetStatusBarColor(c.r, c.g, c.b)
	end
	if f.shape == "DIAMOND" then Gradient(f.power, f.mirror) end
	-- MINIMAL: valor del poder bajo la barra
	local sk = f.skins and f.skins[f.shape]
	if sk and sk.pwText then
		if not pcall(function() sk.pwText:SetText(AbbreviateNumbers(UnitPower(u, ptype))) end) then sk.pwText:SetText("") end
	end
end

function UF:UpdateCombat(f)
	f.combat:SetShown(UnitExists(f.unit) and SafeBool(UnitAffectingCombat, f.unit))
end

---------------------------------------------------------------------------
-- Clasificación de UF-2 (élite / raro / raro élite / jefe): etiqueta con
-- franjas de advertencia encima del marco y el borde del color.
---------------------------------------------------------------------------
local function StyleTag(f, cl)
	local tag = f.classTag
	if not tag.stripes then
		local function Line(inset, vertical, a, b)
			local t = tag:CreateTexture(nil, "BORDER")
			t:SetTexture(M.white)
			t:SetPoint(a, inset * (a:find("LEFT") and 1 or -1), inset * (a:find("TOP") and -1 or 1))
			t:SetPoint(b, inset * (b:find("LEFT") and 1 or -1), inset * (b:find("TOP") and -1 or 1))
			HUI:Px(t, vertical, 1)
			return t
		end
		tag.edges = { Line(0, false, "TOPLEFT", "TOPRIGHT"), Line(0, false, "BOTTOMLEFT", "BOTTOMRIGHT"),
			Line(0, true, "TOPLEFT", "BOTTOMLEFT"), Line(0, true, "TOPRIGHT", "BOTTOMRIGHT") }
		-- franjas de advertencia: barras giradas recortadas
		local clip = CreateFrame("Frame", nil, tag)
		if clip.SetClipsChildren then clip:SetClipsChildren(true) end
		clip:SetPoint("TOPLEFT", 1, -1)
		clip:SetPoint("BOTTOMLEFT", 1, 1)
		clip:SetWidth(14)
		clip.bars = {}
		for i = 0, (clip.SetClipsChildren and 4 or -1) do
			local b = clip:CreateTexture(nil, "ARTWORK")
			b:SetTexture(M.white)
			b:SetSize(3, 40)
			b:SetPoint("CENTER", clip, "LEFT", -4 + i * 6, 0)
			b:SetRotation(math.rad(35))
			clip.bars[#clip.bars + 1] = b
		end
		tag.stripes = clip
		HUI:TacFont(tag.text, 10)
		tag.text:SetShadowOffset(0, 0)
	end
	local r, g, b = cl.r, cl.g, cl.b
	for _, e in ipairs(tag.edges) do e:SetVertexColor(r, g, b, 1) end
	for _, bar in ipairs(tag.stripes.bars) do bar:SetVertexColor(r, g, b, 1) end
	tag.bg:SetVertexColor(0.05, 0.05, 0.055, 0.92)
	tag.text:SetTextColor(r, g, b, 1)
	local left = 19
	tag:SetHeight(14)
	tag.text:ClearAllPoints()
	tag.text:SetPoint("LEFT", tag, "LEFT", left, 0)
	tag.text:SetText(cl.label)
	tag:SetWidth(tag.text:GetStringWidth() + left + 7)
	tag:ClearAllPoints()
	tag:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 0, 4)
end

function UF:ClassDeco(f, cl)
	-- borde del marco del color (o normal)
	local ring = HUI.isAlegre and f.skins and f.skins.DIAMOND and f.skins.DIAMOND.portRing
	for _, line in ipairs(f.huiBorder or {}) do
		if line == ring then -- ALEGRE: el aro lo pinta el retrato
		elseif cl then line:SetVertexColor(cl.r, cl.g, cl.b, 1)
		else line:SetVertexColor(unpack(HUI.isAlegre and ALEGRE_TRACK or C.border)) end
	end
	-- (2026-12-09) En vez de la etiqueta con franjas: el dragón de élite del
	-- propio juego (atlas de Blizzard, como sus placas) en la esquina de
	-- fuera del retrato. StyleTag queda por si se vuelve a la etiqueta.
	f.classTag:Hide()
	self:ClassDragon(f, cl)
end

-- (el dibujo de cada rango: HUI:SetRankIcon, Widgets.lua)
function UF:ClassDragon(f, cl)
	f.huiClassif = cl or false
	local d = cl and HUI:RankIconSize(cl.key)
	local esk = HUI.isEstelar and f.skins and f.skins.DIAMOND
	local medal = esk and esk.medal
	if not d or not self:PartShown("target", "elite") then
		if f.classDragon then f.classDragon:Hide() end
		if medal then medal:Hide() end
		return
	end
	local h = f.classDragon
	if not h then
		h = CreateFrame("Frame", nil, f)
		h:SetFrameLevel(f:GetFrameLevel() + 25)
		h.tex = h:CreateTexture(nil, "OVERLAY", nil, 6)
		h.tex:SetAllPoints()
		f.classDragon = h
	end
	HUI:SetRankIcon(h.tex, cl.key)
	local size, dx, dy = self:PartGeom("target", "elite")
	h:SetSize(d * size, d * size)
	-- ESTELAR v2: dentro del medallón del dial (aro oro / plata; jefe en rojo)
	-- (tamaño propio: no sigue la pieza ÉLITE del diseñador, que es de los
	-- otros estilos; el atlas trae aire alrededor, así que va algo más chico)
	if medal and esk.pf and esk.pf:IsShown() then
		local col = (cl.key == "boss" and { 1.0, 0.42, 0.24 }) or ((cl.key == "rare") and { 0.81, 0.85, 0.89 })
			or { 1.0, 0.79, 0.29 }
		medal.ring:SetVertexColor(col[1], col[2], col[3], 1)
		medal:SetSize(26, 26)
		medal:Show()
		h:SetSize(17, 17)
		h:SetFrameLevel(medal:GetFrameLevel() + 2)
		h:ClearAllPoints()
		h:SetPoint("CENTER", medal, "CENTER", 0, 0)
		h:Show()
		return
	end
	-- Esquina de fuera del retrato; mira hacia el marco (el arte mira a la
	-- izquierda: en el lado izquierdo se da la vuelta)
	local sk = f.skins and f.skins[f.shape]
	if sk and f.shape == "MINIMAL" and sk.level then
		h:ClearAllPoints()
		h:SetSize(18 * size, 18 * size)
		-- (va con el nivel, también con lo que lo hayas movido)
		local _, lx, ly = self:PartGeom("target", "level")
		if sk.levelRef and self:AwayFromName(lx + dx, ly + dy, 22) then
			h:SetPoint("RIGHT", sk.levelRef, "LEFT", -2 + lx + dx, ly + dy)
		else
			h:SetPoint("RIGHT", sk.level, "LEFT", -2 + dx, dy)
		end
		h:Show()
		return
	end
	local pf = sk and sk.pf and sk.pf:IsShown() and sk.pf
	local side = (sk and sk.side) or "RIGHT"
	h:ClearAllPoints()
	if pf then
		h:SetPoint("CENTER", pf, "TOP" .. side, (side == "RIGHT" and -2 or 2) + dx, -4 + dy)
	else
		h:SetPoint("CENTER", f, "TOPRIGHT", -4 + dx, dy)
	end
	if side == "LEFT" then
		HUI:FlipIcon(h.tex)
	end
	h:Show()
end

function UF:UpdateInfo(f)
	local u = f.unit
	if not UnitExists(u) then return end
	f.name:SetText(SafeUpper(UnitName(u)))

	local lvl = UnitLevel(u)
	local ok, txt = pcall(function() return (lvl and lvl > 0) and ("LV " .. lvl) or "LV ??" end)
	f.level:SetText(ok and txt or "")
	if f.shape == "MINIMAL" then
		local okM, t2 = pcall(function() return (lvl and lvl > 0) and tostring(lvl) or "??" end)
		f.level:SetText(okM and t2 or "")
	end

	-- Rare / élite / jefe: etiqueta y borde del color
	if f.classTag then self:ClassDeco(f, HUI:GetClassification(u)) end

	-- Etiqueta: clase para jugadores, tipo de criatura para PNJ
	local label
	if SafeBool(UnitIsPlayer, u) then
		label = UnitClass(u)
	else
		local okT, ctype = pcall(UnitCreatureType, u)
		label = okT and ctype or nil
	end
	f.label:SetText(label and SafeUpper(label) or "NOT SPECIFIED")
	-- MINIMAL: UF-1 sin la clase debajo (2026-12-22, no hace falta: es la tuya)
	if f.shape == "MINIMAL" and f.unit == "player" then f.label:SetText("") end

	f.led:SetState("on")
	self:UpdateCombat(f)
	if f.shape == "DIAMOND" then
		local nc = (HUI.isEstelar and { 0.50, 0.85, 1.00, 1 }) or (HUI.isAlegre and C.text) or C.accent
		f.name:SetTextColor(unpack(nc))
		self:UpdatePortrait(f)
	end
end

---------------------------------------------------------------------------
-- Runas del Caballero de la Muerte: 6 barras con su recarga (GetRuneCooldown)
---------------------------------------------------------------------------
local RUNE_COLORS = {
	[250] = { 0.85, 0.2, 0.2 },  -- Sangre
	[251] = { 0.35, 0.65, 1 },   -- Escarcha
	[252] = { 0.4, 0.8, 0.3 },   -- Profano
}
UF.RUNE_COLORS = RUNE_COLORS -- (también Modules/Resources.lua)

function UF:CreateRunes()
	local cp = self.player.cp
	local holder = CreateFrame("Frame", nil, self.player)
	holder:SetFrameLevel(self.player:GetFrameLevel() + 6)
	holder:SetAllPoints(cp)
	holder:Hide()
	holder.bars = {}
	for i = 1, 6 do
		local b = CreateBar(holder, CP_H, C.text)
		holder.bars[i] = b
	end
	holder:SetScript("OnSizeChanged", function(self, w)
		local bw = (w - 5 * 2) / 6
		for i, b in ipairs(self.bars) do
			b:ClearAllPoints()
			b:SetSize(bw, CP_H)
			b:SetPoint("LEFT", self, "LEFT", (i - 1) * (bw + 2), 0)
		end
	end)
	local elapsed = 0
	holder:SetScript("OnUpdate", function(self, dt)
		elapsed = elapsed + dt
		if elapsed < 0.1 then return end
		elapsed = 0
		local now = GetTime()
		for i, b in ipairs(self.bars) do
			local start, duration, ready = GetRuneCooldown(i)
			local ok, v = pcall(function()
				if ready or not start or not duration or duration == 0 then return 1 end
				return math.min(1, (now - start) / duration)
			end)
			b:SetMinMaxValues(0, 1)
			b:SetValue(ok and v or 1)
			b:SetAlpha((ok and v >= 1) and 1 or 0.55)
		end
	end)
	self.runes = holder
end

function UF:UpdateRunes()
	if not self.runes then return end
	local GetSpec = (C_SpecializationInfo and C_SpecializationInfo.GetSpecialization) or GetSpecialization
	local GetInfo = (C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo) or GetSpecializationInfo
	local idx = GetSpec and GetSpec()
	local id = idx and GetInfo and GetInfo(idx)
	local col = RUNE_COLORS[id] or C.text
	for _, b in ipairs(self.runes.bars) do b:SetStatusBarColor(col[1], col[2], col[3]) end
	self.runes:Show()
end

function UF:UpdateClassPower()
	local cp = self.player.cp
	-- Configuración > Unit Frames > RECURSO DE CLASE desactivado
	-- (o el recurso de clase va en Cooldowns / el círculo: RECURSOS)
	local site = ResSite("class")
	if Opt("classPower") == false or (site and site ~= "PLAYER") then
		cp:Hide()
		if self.runes then self.runes:Hide() end
		return
	end
	local kind, ptype, max, classicCombo = UF.ClassResource()
	-- Caballero de la Muerte: runas en lugar de la barra segmentada
	if kind == "RUNES" then
		if not self.runes then self:CreateRunes() end
		self.player.cp:Hide()
		self:UpdateRunes()
		return
	end
	local show = kind == "POINTS"
	cp:SetShown(show)
	if not show then return end
	cp:SetMinMaxValues(0, max)
	local val
	-- Forever: los puntos de combo son del OBJETIVO (estilo clásico)
	if classicCombo then
		val = GetComboPoints("player", "target") or 0
	else
		val = UnitPower("player", ptype)
	end
	cp:SetValue(val)

	local ok, n = pcall(function() return max + 0 end)
	for _, d in ipairs(cp.dividers) do d:Hide() end
	if ok and n and n > 1 then
		local w = cp:GetWidth()
		for i = 1, n - 1 do
			local d = cp.dividers[i]
			if not d then
				d = cp:CreateTexture(nil, "OVERLAY")
				d:SetTexture(M.white)
				d:SetVertexColor(unpack(C.bg))
				d:SetWidth(2)
				cp.dividers[i] = d
			end
			d:ClearAllPoints()
			d:SetPoint("TOP", cp, "TOPLEFT", w * i / n, 0)
			d:SetPoint("BOTTOM", cp, "BOTTOMLEFT", w * i / n, 0)
			d:Show()
		end
	end
	if HUI.isAlegre then self:ClassPips(cp, ok and n, val) end
end

-- ALEGRE: cargas en bolitas doradas. Cada bolita es una barra de un punto
-- (mín. i-1, máx. i) con el mismo valor: vale aunque el valor sea secreto.
local PIP_ON = { 0.96, 0.77, 0.26 }
UF.PIP_ON = PIP_ON
function UF:ClassPips(cp, n, val)
	cp.pips = cp.pips or {}
	local fill = cp:GetStatusBarTexture()
	local pipsOn = n and n >= 2 and n <= 10
	if fill then fill:SetAlpha(pipsOn and 0 or 1) end
	if cp.bg then cp.bg:SetAlpha(pipsOn and 0 or 1) end
	if cp.huiInset then cp.huiInset:SetAlpha(pipsOn and 0 or 1) end
	if not pipsOn then
		for _, p in ipairs(cp.pips) do p:Hide() end
		return
	end
	for _, d in ipairs(cp.dividers) do d:Hide() end
	local w = cp:GetWidth() or 0
	local d = math.floor(math.max(7, math.min(11, w / n - 3)))
	for i = 1, n do
		local p = cp.pips[i]
		if not p then
			p = CreateFrame("StatusBar", nil, cp)
			p:SetStatusBarTexture(TEX .. "port_circle.tga")
			p:SetStatusBarColor(unpack(PIP_ON))
			local bg = p:CreateTexture(nil, "BACKGROUND")
			bg:SetTexture(TEX .. "port_circle.tga")
			bg:SetAllPoints()
			bg:SetVertexColor(unpack(ALEGRE_TRACK))
			cp.pips[i] = p
		end
		p:SetSize(d, d)
		p:ClearAllPoints()
		p:SetPoint("CENTER", cp, "LEFT", w * (i - 0.5) / n, 0)
		p:SetMinMaxValues(i - 1, i)
		p:SetValue(val or 0)
		p:Show()
	end
	for i = n + 1, #cp.pips do cp.pips[i]:Hide() end
end

function UF:UpdateUnit(f)
	self:UpdateInfo(f)
	self:UpdateHealth(f)
	self:UpdatePower(f)
end

---------------------------------------------------------------------------
-- Línea entre UF-1 y UF-2 (solo visible con objetivo)
---------------------------------------------------------------------------
-- Línea entre UF-1 y UF-2 (HUB-1 > UNIT FRAMES > LÍNEA), en vivo: se crean
-- las dos variantes una vez y ApplyConnector elige estilo y color.
function UF:CreateConnector()
	local t = self.target
	-- Se crea dentro del marco del objetivo: se oculta junto con él
	local solid = t:CreateTexture(nil, "BACKGROUND")
	solid:SetTexture(M.white)
	HUI:Px(solid, false, 1)
	local dotted = t:CreateTexture(nil, "BACKGROUND")
	dotted:SetTexture(M.path .. [[Textures\gaps.tga]], "REPEAT", "CLAMP")
	dotted:SetHorizTile(true)
	dotted:SetHeight(2)
	local dots = {}
	for i = 1, 2 do dots[i] = HUI:CreateLED(t, 5) end
	self.conn = { SOLID = solid, DOTTED = dotted, dots = dots }
	self:ApplyConnector()
end

function UF:ApplyConnector()
	local c = self.conn
	if not c then return end
	local style = HUI.isMinimal and "OFF" or (Opt("line") or "SOLID")
	local colors = { ACCENT = C.accent, WHITE = C.ink, DIM = C.dim }
	local col = colors[Opt("lineColor") or "ACCENT"] or C.accent
	local on = style ~= "OFF"
	c.SOLID:SetShown(style == "SOLID")
	c.DOTTED:SetShown(style == "DOTTED")
	local line = c[style] or c.SOLID
	line:SetVertexColor(col[1], col[2], col[3], 0.7)
	self.connector = line
	self:PlaceConnector()
	for i, pt in ipairs({ "LEFT", "RIGHT" }) do
		local dot = c.dots[i]
		dot:ClearAllPoints()
		dot:SetPoint("CENTER", line, pt, 0, 0)
		dot:SetVertexColor(col[1], col[2], col[3], 0.9)
		dot:SetShown(on)
	end
end

function UF:PlaceConnector()
	local line = self.connector
	if not line then return end
	local y = LINE_Y or -30
	line:ClearAllPoints()
	line:SetPoint("LEFT", self.player.holder, "TOPRIGHT", 8, y)
	line:SetPoint("RIGHT", self.target.holder, "TOPLEFT", -8, y)
end

---------------------------------------------------------------------------
-- Piel de los marcos pequeños (ToT y mascota). El tamaño lo da HUB-1
-- (ANCHO/ALTO TOT · PET): todo se ancla a los bordes.
--   ■ NOMBRE             87      ToT (junto a UF-2) con la pestaña a la
--   ▮▮▮▮▮▮▮▮▮▮▮▮▮▮▯▯▯▯▯          derecha; mascota (bajo UF-1) a la izquierda
---------------------------------------------------------------------------
local function BuildMiniSkin(t)
	local sk = CreateFrame("Frame", nil, t)
	sk:SetAllPoints(t)
	local w, h = t:GetWidth(), t:GetHeight()
	HUI:SlantSkin(sk, w, h, t.unit == "targettarget", { inset = 4, tabLen = 16, brLen = 7 })
	sk.led = HUI:CreateLED(sk)
	sk.led:SetPoint("TOPLEFT", 6, -7)
	sk.hpText = HUI:TacFont(HUI:CreateText(sk, 13, C.text), 13)
	sk.hpText:SetPoint("TOPRIGHT", -6, -2)
	sk.name = HUI:TacFont(HUI:CreateText(sk, 9, C.text, true), 11)
	sk.name:SetJustifyH("LEFT")
	sk.name:SetPoint("LEFT", sk.led, "RIGHT", 5, 0)
	sk.name:SetPoint("RIGHT", sk.hpText, "LEFT", -4, 0)
	sk.hp = CreateBar(sk, 4, HEALTH)
	sk.hp:SetPoint("BOTTOMLEFT", 4, 6)
	sk.hp:SetPoint("BOTTOMRIGHT", -4, 6)
	local g = sk.hp:CreateTexture(nil, "OVERLAY")
	g:SetTexture(M.path .. [[Textures\gaps.tga]], "REPEAT", "CLAMP")
	g:SetVertexColor(unpack(C.bg))
	g:SetAllPoints(sk.hp)
	local function Fit()
		local bw = sk.hp:GetWidth() or 0
		if bw > 0 then g:SetTexCoord(0, bw / 4, 0, 1) end
	end
	sk.hp:HookScript("OnSizeChanged", Fit)
	Fit()
	return sk
end

-- Piel pequeña DIAMOND (ToT y mascota), en el mismo rectángulo que la
-- TACTICAL: rombo en el extremo (ToT a la derecha, como UF-2), nombre en
-- acento y vida en cuña con degradado.
--   ◆ ■ NOMBRE        87
--   ◆ ███████████████▙
local function BuildMiniSkinB(t)
	local sk = CreateFrame("Frame", nil, t)
	sk:SetAllPoints(t)
	local w, h = t:GetWidth(), t:GetHeight()
	sk.builtW, sk.builtH = w, h
	local flip = t.unit == "targettarget"
	local side, other = flip and "RIGHT" or "LEFT", flip and "LEFT" or "RIGHT"
	local dir = flip and -1 or 1
	local P = math.max(22, math.floor(h + 6))
	local x0 = math.floor(P * 0.70)
	local top = math.max(10, math.floor(h * 0.42))
	local hpH = math.max(4, h - top - 6)
	sk.hp = WedgeSlot(sk, flip, x0, top, math.max(24, w - x0 - 6), hpH, HEALTH)
	if t.unit == "focus" then HUI:AddTrail(sk.hp) end -- ToT y mascota, sin rastro
	HUI:AddFlow(sk.hp)
	sk.led = HUI:CreateLED(sk)
	sk.led:SetPoint(side, sk, "TOP" .. side, (x0 + 6) * dir, -top / 2)
	sk.hpText = HUI:TacFont(HUI:CreateText(sk, 11, C.text), 12)
	sk.hpText:SetPoint(other, sk, "TOP" .. other, -4 * dir, -top / 2)
	sk.name = HUI:TacFont(HUI:CreateText(sk, 9, C.accent, true), 11)
	sk.name:SetJustifyH(side)
	sk.name:SetPoint(side, sk.led, other, 5 * dir, 0)
	sk.name:SetPoint(other, sk.hpText, side, -4 * dir, 0)
	if HUI.isAlegre then
		sk.led:SetAlpha(0) -- ALEGRE: sin LED, nombre en blanco
		sk.name:SetTextColor(unpack(C.text))
		AlegreOutline(sk)
	end
	DiamondPort(sk, P, side, 0, 3, 8, t.unit)
	-- Mascota del cazador (Forever): experiencia en una línea bajo la vida
	if t.unit == "pet" and GetPetExperience then
		sk.xp = CreateFrame("StatusBar", nil, sk)
		sk.xp:SetHeight(2)
		sk.xp:SetPoint("TOPLEFT", sk.hp, "BOTTOMLEFT", 0, -5)
		sk.xp:SetPoint("TOPRIGHT", sk.hp, "BOTTOMRIGHT", -8, -5)
		sk.xp:SetStatusBarTexture(M.white)
		sk.xp:SetMinMaxValues(0, 1)
		local tr = sk.xp:CreateTexture(nil, "BACKGROUND")
		tr:SetAllPoints()
		tr:SetTexture(M.white)
		tr:SetVertexColor(unpack(C.bgHi))
		sk.xp:Hide()
	end
	return sk
end

-- Piel pequeña MINIMAL (ToT, mascota, foco): nombre y vida en texto, barra fina
local function BuildMiniSkinMin(t)
	local sk = CreateFrame("Frame", nil, t)
	sk:SetAllPoints(t)
	local flip = t.unit == "targettarget"
	local side, other = flip and "RIGHT" or "LEFT", flip and "LEFT" or "RIGHT"
	local dir = flip and -1 or 1
	sk.led = HUI:CreateLED(sk)
	sk.led:SetPoint("TOPLEFT")
	sk.led:SetAlpha(0)
	sk.hpText = HUI:CreateText(sk, 11, C.dim, true)
	sk.hpText:SetPoint("TOP" .. other, sk, "TOP" .. other, 0, -2)
	sk.name = HUI:CreateText(sk, 11, C.text, true)
	sk.name:SetJustifyH(side)
	sk.name:SetPoint("TOP" .. side, sk, "TOP" .. side, 0, -2)
	sk.name:SetPoint(other, sk.hpText, side, -4 * dir, 0)
	sk.hp = CreateBar(sk, 4, HEALTH)
	sk.hp:SetPoint("BOTTOMLEFT", sk, "BOTTOMLEFT", 0, 4)
	sk.hp:SetPoint("BOTTOMRIGHT", sk, "BOTTOMRIGHT", 0, 4)
	Outline(sk, sk.hp)
	if flip then sk.hp:SetReverseFill(true) end
	if t.unit == "focus" then HUI:AddTrail(sk.hp) end -- ToT y mascota, sin rastro
	HUI:AddFlow(sk.hp)
	return sk
end

local MINI_FIELDS = { "led", "name", "hpText", "hp", "power" }
UF.MINI_KIND = { targettarget = "tot", pet = "pet", focus = "focus" }

function UF:ApplyMiniShape(t)
	if not t then return end
	if not t.huiCode then HUI:RegisterSection(t, "UF", "UNIT FRAMES") end
	local shape = Shape()
	t.skins = t.skins or {}
	local sk = t.skins[shape]
	-- DIAMOND se construye con medidas fijas: si el marco cambió de tamaño,
	-- se vuelve a hacer
	if sk and shape == "DIAMOND" and (sk.builtW ~= t:GetWidth() or sk.builtH ~= t:GetHeight()) then
		sk:Hide()
		HUI:ReleaseAnim(sk)
		sk, t.skins[shape] = nil, nil
	end
	if not sk then
		sk = ((shape == "DIAMOND" and BuildMiniSkinB) or (shape == "MINIMAL" and BuildMiniSkinMin) or BuildMiniSkin)(t)
		t.skins[shape] = sk
	end
	for _, other in pairs(t.skins) do other:SetShown(other == sk) end
	for _, k in ipairs(MINI_FIELDS) do t[k] = sk[k] end
	t.shape = shape
	t.portAt = nil -- volver a pintar el rombo
	if shape == "DIAMOND" then self:LayoutPort(t) end
	-- Diseño de HUB-1 (OTROS MARCOS); la vista previa lo aplica ella misma
	local kind = UF.MINI_KIND[t.unit]
	if kind and not t.isGDPreview and HUI.GroupDesign then
		if InCombatLockdown() then self.gdPending = true else HUI.GroupDesign:Apply(t, kind) end
	end
end

-- Poder de los marcos pequeños (si la piel lo tiene; hoy no lo muestra)
local function MiniPower(t, u)
	local bar = t.power
	if not bar then return end
	local ptype, token = UnitPowerType(u)
	bar:SetMinMaxValues(0, UnitPowerMax(u, ptype))
	HUI:SetBar(bar, UnitPower(u, ptype), u)
	local ok, c = pcall(function() return (token and PowerBarColor[token]) or PowerBarColor[ptype] end)
	c = ok and c or nil
	if c then bar:SetStatusBarColor(c.r, c.g, c.b) else bar:SetStatusBarColor(0.3, 0.5, 1) end
end

---------------------------------------------------------------------------
-- ToT: objetivo del objetivo (mini marco a la derecha de UF-2)
-- "targettarget" no recibe eventos UNIT_*, así que se refresca por tiempo.
---------------------------------------------------------------------------
-- ToT y mascota en su propio soporte movible (/enso unlock): por defecto
-- donde estaban (junto a UF-2 / bajo UF-1) hasta que los muevas.
function UF:Detach(t, key, label)
	local h = CreateFrame("Frame", "Enso_" .. key .. "Holder", UIParent)
	h:SetFrameStrata("LOW")
	h:SetSize(t:GetWidth(), t:GetHeight())
	local l, top = t:GetLeft(), t:GetTop()
	local def
	if l and top then
		local r = t:GetEffectiveScale() / UIParent:GetEffectiveScale()
		local hs = ((HUI.layout and HUI.layout.scales[key]) or 1) * ((HUI.db.style and HUI.db.style.uiScale) or 1)
		def = { "TOPLEFT", "BOTTOMLEFT", l * r / hs, top * r / hs }
	else
		def = { "CENTER", "CENTER", key == "unittot" and 300 or -300, -150 }
	end
	t:SetParent(h)
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", h, "TOPLEFT")
	t.huiMover = h
	HUI:MakeMovable(h, key, def, { mouseOnlyUnlocked = true, label = label })
end

function UF:CreateToT()
	local t = CreateFrame("Button", "Enso_targettarget", self.group, "SecureUnitButtonTemplate")
	t:SetSize(TOT_W, TOT_H)
	t:SetPoint("TOPLEFT", self.target.holder, "TOPRIGHT", 8, 0)
	self:Detach(t, "unittot", "TOT  ·  TARGET OF TARGET")
	t:SetAttribute("unit", "targettarget")
	t:SetAttribute("type1", "target")
	t:SetAttribute("type2", "togglemenu")
	t:RegisterForClicks("AnyUp")
	-- Marca de objetivo sobre el retrato (o el centro de arriba)
	HUI:AttachRaidMark(t, 16, 0)
	t.huiMarkAt = function()
		local sk = t.skins and t.skins[t.shape]
		return (sk and sk.pf and sk.pf:IsShown() and sk.pf) or t
	end
	t.unit = "targettarget"
	RegisterUnitWatch(t)
	ClickCastFrames = ClickCastFrames or {}
	ClickCastFrames[t] = true

	self:ApplyMiniShape(t)

	t:SetScript("OnEnter", function(self)
		GameTooltip_SetDefaultAnchor(GameTooltip, self)
		GameTooltip:SetUnit(self.unit)
		GameTooltip:Show()
	end)
	t:SetScript("OnLeave", GameTooltip_Hide)

	local elapsed = 0
	t:SetScript("OnUpdate", function(self, dt)
		elapsed = elapsed + dt
		if elapsed < 0.2 then return end
		elapsed = 0
		UF:UpdateToT()
	end)
	self.tot = t
end

-- Muestra de UF-2 y ToT sin objetivo (instalación asistida): los dos
-- muestran al jugador mientras dura. Marcos seguros: solo fuera de combate.
function UF:SetPreview(on)
	if not (self.target) or InCombatLockdown() then return end
	on = on and true or false
	if (self.previewOn or false) == on then return end
	self.previewOn = on
	for _, f in ipairs({ self.target, self.tot }) do
		if f then
			if on then
				UnregisterUnitWatch(f)
				f:SetAttribute("unit", "player")
				if f == self.target then f.unit = "player" else f.previewUnit = "player" end
				f:Show()
			else
				if f == self.target then f.unit = "target" else f.previewUnit = nil end
				f:SetAttribute("unit", f == self.target and "target" or "targettarget")
				if f.huiPartOn ~= false then RegisterUnitWatch(f) end
			end
		end
	end
	if self.target then self:UpdateUnit(self.target) end
	self:UpdateToT()
end

function UF:UpdateToT()
	local t = self.tot
	local u = t and t.previewUnit or "targettarget"
	if t and UnitExists(u) then PaintHealth(t, u) end
	if not t or not UnitExists(u) then return end
	if t.shape == "DIAMOND" then
		Gradient(t.hp, true)
		MiniPortrait(t, u)
	end
	t.name:SetText(SafeUpper(UnitName(u)))
	t.hp:SetMinMaxValues(0, UnitHealthMax(u))
	HUI:SetBar(t.hp, UnitHealth(u), u)
	if SafeBool(UnitIsDeadOrGhost, u) then
		t.hpText:SetText("DEAD")
	else
		SetHealthText(t.hpText, u)
	end
	MiniPower(t, u)
	t.led:SetState(ReactionState(u))
end

---------------------------------------------------------------------------
-- Barras de lanzamiento en soportes MOVIBLES (por defecto encima de cada
-- unit frame). El soporte es invisible; en modo desbloqueado muestra su capa.
---------------------------------------------------------------------------
local CAST_H = 32

function UF:CreateCasts()
	self.player.cast = self:CreateCastHolder("player", "UF-1  ·  CAST", { "BOTTOM", "BOTTOM", -306, 336 })
	self.target.cast = self:CreateCastHolder("target", "UF-2  ·  CAST", { "BOTTOM", "BOTTOM", 306, 336 })
end

-- Barras de lanzamiento con la piel DIAMOND: icono del hechizo en un rombo,
-- barra en cuña con el nombre y el tiempo encima, sin el panel rectangular.
--   ◆ NOMBRE DEL HECHIZO           1.5
--   ◆ ██████████████████░░░░░░░░░░▙
-- Al volver a TACTICAL se deshace todo (piezas originales intactas).
function UF:StyleCast(cb, flip, on)
	if not cb then return end
	local side, other = flip and "RIGHT" or "LEFT", flip and "LEFT" or "RIGHT"
	local dir = flip and -1 or 1
	if on and not cb.bParts then
		local maskFile = flip and "wedge_l.tga" or "wedge_r.tga"
		if HUI.isAlegre then maskFile = ALEGRE_BAR end -- ALEGRE: barra recta
		if HUI.isEstelar then maskFile = flip and "cham_bar_l.tga" or "cham_bar_r.tga" end -- ESTELAR: esquinas cortadas
		local P = {}
		-- Piezas propias del panel (fondo, material, borde): se apagan
		P.panel, P.alpha = {}, {}
		for _, r in ipairs({ cb:GetRegions() }) do
			if r ~= cb.text and r ~= cb.time and r ~= cb.shield and r.GetObjectType
				and r:GetObjectType() == "Texture" then
				P.panel[#P.panel + 1] = r
				P.alpha[r] = r:IsShown()
			end
		end
		P.outer = cb:CreateTexture(nil, "BACKGROUND", nil, 2)
		P.outer:SetTexture(M.white)
		P.outer:SetVertexColor(unpack(HUI.isAlegre and ALEGRE_TRACK or C.border))
		Masked(cb, P.outer, nil, nil, maskFile)
		P.ink = cb:CreateTexture(nil, "BACKGROUND", nil, 3)
		P.ink:SetTexture(M.white)
		P.ink:SetVertexColor(unpack(DARK))
		P.ink:SetPoint("TOPLEFT", P.outer, "TOPLEFT", 2, -2)
		P.ink:SetPoint("BOTTOMRIGHT", P.outer, "BOTTOMRIGHT", -2, 2)
		Masked(cb, P.ink, nil, nil, maskFile)
		P.mask = cb.bar:CreateMaskTexture()
		P.mask:SetTexture(TEX .. maskFile, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		P.mask:SetAllPoints(cb.bar)
		P.masked = { cb.bar:GetStatusBarTexture(), cb.barBG, cb.bar.huiInset, cb.flash, cb.cream }
		-- Rombo del icono
		P.port = CreateFrame("Frame", nil, cb)
		P.port:SetAllPoints(cb)
		P.pborder = DiamondPort(P.port, 30, side, 0, 0, 7, cb.bWhichFixed or cb.bWhich or (flip and "target" or "player"))
		P.port.gem:Hide()
		P.port.portBg:SetVertexColor(unpack(C.bgHi))
		cb.bParts = P
		-- Al cambiar el alto se recoloca
		local resize = cb.Resize
		function cb:Resize(w, h)
			resize(self, w, h)
			if self.bOn then UF:LayoutCast(self) end
		end
	end
	local P = cb.bParts
	if not P then return self:ApplyCastDesign(cb) end
	cb.bOn, cb.bFlip = on, flip
	cb.bWhich = cb.bWhichFixed or (flip and "target" or "player")
	-- Fondo del panel: OCULTO (no alfa 0: al recolorear la paleta el color
	-- trae su alfa y el fondo volvía a verse detrás del texto). La sombra de
	-- STYLE también respeta huiNoPanel.
	cb.huiNoPanel = on or nil
	for _, r in ipairs(P.panel) do r:SetShown(not on and P.alpha[r] ~= false) end
	for _, t in ipairs(cb.huiShadowParts or {}) do
		if on then t:Hide() else HUI:ApplyFrameShape(cb) break end
	end
	P.outer:SetShown(on)
	P.ink:SetShown(on)
	P.port.pf:SetShown(on)
	cb.iconHolder:SetShown(not on)
	for _, t in ipairs(P.masked) do
		if t then
			if on then t:AddMaskTexture(P.mask) else t:RemoveMaskTexture(P.mask) end
		end
	end
	cb.icon:ClearAllPoints()
	if cb.iconMask and cb.iconMaskOff ~= on then
		cb.iconMaskOff = on
		if on then cb.icon:RemoveMaskTexture(cb.iconMask) else cb.icon:AddMaskTexture(cb.iconMask) end
	end
	if on then
		cb.icon:SetParent(P.port.pf)
		cb.icon:SetDrawLayer("ARTWORK", 2)
		cb.icon:AddMaskTexture(P.port.portrait:GetMaskTexture(1))
		self:LayoutCast(cb)
	else
		cb.icon:RemoveMaskTexture(P.port.portrait:GetMaskTexture(1))
		cb.icon:SetParent(cb.iconHolder)
		cb.icon:SetPoint("TOPLEFT", 1, -1)
		cb.icon:SetPoint("BOTTOMRIGHT", -1, 1)
		-- Posiciones originales (HUI:CreateCastBar)
		cb.bar:ClearAllPoints()
		cb.bar:SetPoint("BOTTOMLEFT", cb.iconHolder, "BOTTOMRIGHT", 7, 1)
		cb.bar:SetPoint("BOTTOMRIGHT", cb, "BOTTOMRIGHT", -7, 5)
		cb.bar:SetHeight(math.max(3, math.floor(cb:GetHeight() * 0.16)))
		cb.time:ClearAllPoints()
		cb.time:SetPoint("BOTTOMRIGHT", cb.bar, "TOPRIGHT", 0, 3)
		cb.text:ClearAllPoints()
		cb.text:SetPoint("BOTTOMLEFT", cb.bar, "TOPLEFT", 0, 3)
		cb.text:SetPoint("RIGHT", cb.shield, "LEFT", -4, 0)
		cb.text:SetJustifyH("LEFT")
		cb.shield:ClearAllPoints()
		cb.shield:SetPoint("RIGHT", cb.time, "LEFT", -4, 0)
		self:ApplyCastDesign(cb, nil, nil, true)
	end
end

function UF:LayoutCast(cb)
	local P = cb.bParts
	if not P then return end
	local flip = cb.bFlip
	local side, other = flip and "RIGHT" or "LEFT", flip and "LEFT" or "RIGHT"
	local dir = flip and -1 or 1
	local h = math.max(16, cb:GetHeight() or 32)
	-- La barra (y su sitio) no cambia con el ajuste del rombo
	local ps = math.floor(h + 4)
	local x0 = math.floor(ps * 0.70)
	local top = math.floor(h * 0.46)
	P.outer:ClearAllPoints()
	P.outer:SetPoint("TOP" .. side, cb, "TOP" .. side, x0 * dir, -top)
	P.outer:SetPoint("BOTTOM" .. other, cb, "BOTTOM" .. other, -2 * dir, 1)
	cb.bar:ClearAllPoints()
	cb.bar:SetPoint("TOPLEFT", P.outer, "TOPLEFT", 3, -3)
	cb.bar:SetPoint("BOTTOMRIGHT", P.outer, "BOTTOMRIGHT", -3, 3)
	-- Rombo centrado en la ALTURA DE LA BARRA, con el ajuste de HUB-1 >
	-- UNIT FRAMES > ROMBO (CAST UF-1 / CAST UF-2)
	local u, key = HUI.db.unitframes, "cast_" .. (cb.bWhich or "player")
	local scale = u["portScale_" .. key] or 1
	local dx, dy = u["portX_" .. key] or 0, u["portY_" .. key] or 0
	P.port.LayoutPort(ps * scale / 30, 0, 0)
	local barMid = (top + (h - 1)) / 2
	P.port.pf:ClearAllPoints()
	P.port.pf:SetPoint("CENTER", cb, "TOP" .. side, (ps / 2 + dx) * dir, -barMid + dy)
	cb.icon:ClearAllPoints()
	cb.icon:SetPoint("CENTER", P.port.pf, "CENTER")
	cb.icon:SetSize(P.port.portSize * 0.9, P.port.portSize * 0.9)
	-- nombre junto al rombo, tiempo (y escudo) al otro lado
	cb.text:ClearAllPoints()
	cb.time:ClearAllPoints()
	cb.text:SetPoint("BOTTOM" .. side, P.outer, "TOP" .. side, 6 * dir, 2)
	cb.text:SetPoint(other, cb.shield, side, -4 * dir, 0)
	cb.text:SetJustifyH(side)
	cb.time:SetPoint("BOTTOM" .. other, P.outer, "TOP" .. other, -4 * dir, 2)
	cb.shield:ClearAllPoints()
	cb.shield:SetPoint(other, cb.time, side, -4 * dir, 0)
	self:ApplyCastDesign(cb, nil, nil, true)
end

---------------------------------------------------------------------------
-- DISEÑADOR de las barras de lanzamiento (HUB-1 > UNIT FRAMES >
-- LANZAMIENTO): icono, hechizo, tiempo, escudo y barra de UF-1, UF-2 y UF-3
-- con el motor de Party.lua (kinds cast_player / cast_target / cast_focus).
-- El icono usa los ajustes de ROMBO (portScale_cast_<marco>...); el resto se
-- desplaza desde su sitio de siempre (que se vuelve a tomar tras cada
-- LayoutCast o al volver a TACTICAL).
---------------------------------------------------------------------------
UF.CAST_KINDS = { cast_player = "player", cast_target = "target", cast_focus = "focus" }

function UF:CastRegion(cb, part)
	local P = cb.bOn and cb.bParts
	if part == "icon" then return P and P.port.pf or cb.iconHolder end
	if part == "bar" then return P and P.outer or cb.bar end
	return cb[part]
end

-- moved: cuánto se movió cada pieza (en el marco); si esta va anclada a
-- otra (hechizo y tiempo a la barra, escudo al tiempo...) se descuenta: así
-- mover una pieza no arrastra a las demás. div: escala propia de la pieza.
local function CastPlace(r, dx, dy, fresh, moved, div)
	div = div or 1
	if fresh or not r.huiCastPts then
		-- Anclajes secretos (el texto ya mostró un hechizo secreto): se quedan
		-- los últimos legibles; sin ninguno, la pieza no se mueve
		r.huiCastPts = HUI:ReadPoints(r) or r.huiCastPts
	end
	if not r.huiCastPts or #r.huiCastPts == 0 then return end
	r:ClearAllPoints()
	for _, pt in ipairs(r.huiCastPts) do
		local a = moved and moved[pt[2]]
		local ax, ay = a and a[1] or 0, a and a[2] or 0
		r:SetPoint(pt[1], pt[2], pt[3], (pt[4] or 0) + (dx - ax) / div, (pt[5] or 0) + (dy - ay) / div)
	end
end

local function CastTextScale(fs, s)
	if fs.SetTextScale then pcall(fs.SetTextScale, fs, s) return end
	local font, size, flags = fs:GetFont()
	if not font then return end
	fs.huiCastBase = fs.huiCastBase or size
	fs:SetFont(font, fs.huiCastBase * s, flags)
end

-- fresh: las piezas acaban de volver a su sitio (LayoutCast / TACTICAL)
function UF:ApplyCastDesign(cb, kind, preview, fresh)
	local GD = HUI.GroupDesign
	kind = kind or (cb and cb.castKind)
	if not (cb and GD and kind and GD.KIND_PARTS[kind]) then return end
	preview = preview or cb.isPreview
	local off = 0 -- apagado = invisible, también en la vista previa
	local P = cb.bOn and cb.bParts
	local moved = {}
	for _, part in ipairs(GD.KIND_PARTS[kind]) do
		local r = not (part == "icon" and P) and self:CastRegion(cb, part)
		if r then
			local _, _, dx, dy = GD:Get(kind, part)
			moved[r] = { dx, dy }
		end
	end
	for _, part in ipairs(GD.KIND_PARTS[kind]) do
		local show, size, dx, dy = GD:Get(kind, part)
		local a = show and 1 or off
		if part == "icon" then
			if P then
				P.port.pf:SetAlpha(a) -- tamaño y sitio: LayoutCast (ROMBO)
			else
				local ih = cb.iconHolder
				ih:SetAlpha(a)
				ih:SetScale(size)
				CastPlace(ih, dx, dy, nil, moved, size) -- nada más lo mueve: su sitio se toma una vez
			end
		elseif part == "bar" then
			cb.bar:SetAlpha(a)
			if P then P.outer:SetAlpha(a) P.ink:SetAlpha(a) end
			CastPlace(P and P.outer or cb.bar, dx, dy, fresh, moved)
		elseif part == "shield" then
			-- el lanzamiento cambia su alfa (interrumpible): se oculta del todo
			local r = cb.shield
			if preview then r:Show() r:SetAlpha(a) else r:SetShown(show) end
			r.huiCastSize = r.huiCastSize or { r:GetSize() }
			r:SetSize(r.huiCastSize[1] * size, r.huiCastSize[2] * size)
			CastPlace(r, dx, dy, fresh, moved)
		else
			local r = cb[part]
			if r then
				r:SetAlpha(a)
				CastTextScale(r, size)
				CastPlace(r, dx, dy, fresh, moved)
			end
		end
	end
	HUI:ApplyFrameLook(cb, kind) -- letra y textura propias de este lanzamiento
end

function UF:CastBars()
	local out = {}
	for kind, which in pairs(self.CAST_KINDS) do
		local f = which == "focus" and { cast = self.focusCast } or self[which]
		local cb = f and (f.cast or f.castOff)
		if cb then out[kind] = cb end
	end
	return out
end

-- Piel de las barras de lanzamiento de UF-1 / UF-2 según el ESTILO
function UF:ApplyCastStyle()
	local on = IsDiamond()
	if self.focusCast then self:StyleCast(self.focusCast, false, on) end
	for _, which in ipairs({ "player", "target" }) do
		local f = self[which]
		local cb = f and (f.cast or f.castOff)
		if cb then self:StyleCast(cb, which == "target", on) end
	end
	for _, cb in pairs(self:CastBars()) do self:ApplyCastDesign(cb) end
end

function UF:CreateCastHolder(key, label, default)
	local h = CreateFrame("Frame", "Enso_Cast_" .. key, UIParent)
	local W = UnitW(key)
	h:SetSize(W, CAST_H)
	-- Por encima del gestor de cooldowns y la consola (si no, puede quedar tapada)
	h:SetFrameStrata("MEDIUM")
	h:SetFrameLevel(50)
	local cb = HUI:CreateCastBar(h, W, CAST_H, 10)
	cb:SetAllPoints(h)
	cb.castKind = "cast_" .. key
	if key == "focus" then cb.bWhichFixed = "focus" end
	HUI:MakeMovable(h, "cast_" .. key, default, { mouseOnlyUnlocked = true, label = label })
	return cb
end

---------------------------------------------------------------------------
-- Auras del objetivo, debajo de UF-2 (fila 1: debuffs · fila 2: buffs)
--
-- Midnight: los datos de un aura pueden ser SECRETOS. El icono siempre se
-- puede mostrar (SetTexture acepta secretos). Las funciones de cooldown NO
-- aceptan secretos de addons: el temporizador solo aparece cuando los datos
-- no son secretos. Todo va protegido para no romper nunca.
---------------------------------------------------------------------------
local AURA_SIZE, AURA_GAP, AURA_MAX = 24, 3, 8
local IsSecret = issecretvalue or function() return false end

local function CreateAuraButton(parent)
	local b = CreateFrame("Frame", nil, parent)
	b:SetSize(AURA_SIZE, AURA_SIZE)
	b:EnableMouse(true)
	HUI:CreateBackground(b, C.bgHi)
	HUI:CreateBorder(b)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetPoint("TOPLEFT", 1, -1)
	b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
	b.cd:SetAllPoints(b.icon)
	b.cd:SetSwipeTexture(M.white)
	b.cd:SetSwipeColor(0, 0, 0, 0.6)
	b.cd:SetDrawEdge(false)
	b.cd:SetHideCountdownNumbers(false)
	if b.cd.SetCountdownFont and _G.Enso_CooldownFont then
		b.cd:SetCountdownFont("Enso_CooldownFont")
	end
	b.count = HUI:CreateText(b, 10, C.text, true)
	b.count:SetFont(M.fontBold, HUI:FS(10), "OUTLINE")
	b.count:SetPoint("BOTTOMRIGHT", 1, 1)
	b:SetScript("OnEnter", function(self)
		if not self.index then return end
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
		pcall(GameTooltip.SetUnitAura, GameTooltip, self.unit, self.index, self.filter)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", GameTooltip_Hide)
	b:Hide()
	return b
end

-- BUFFS y DEBUFFS de UF-1 / UF-2: cada uno es una pieza aparte del
-- diseñador de UF (motor GroupDesign, tipos "uf1" / "uf2") con su posición,
-- tamaño, desplazamiento, tiempo, POR FILA, FILAS y CRECE. Bloques de
-- Auras.lua (contenedor de Blizzard o fila propia con el tiempo debajo).
local TBUFF = { size = 24, max = 8, perLine = 8, sidePerLine = 4, gap = 3 }
-- Distribución elegida (POR FILA, FILAS, CRECE) de una pieza
local function AuraLayout(kind, part)
	local GD = HUI.GroupDesign
	return GD:Opt(kind, part, "perLine"), GD:Opt(kind, part, "rows"), GD:Opt(kind, part, "growH"), GD:Opt(kind, part, "growV")
end
local function AuraLayoutMax(kind, part)
	local per, rows = AuraLayout(kind, part)
	return math.min(per * rows, HUI.AURA_ROW_CAP or 40)
end
UF.AuraLayout = AuraLayout
-- Colocar un bloque (de verdad o de muestra) según su pieza
local function PlaceAuraBlock(b, kind, part)
	local GD = HUI.GroupDesign
	local _, size, dx, dy = GD:Get(kind, part)
	b:SetTimer(GD:Opt(kind, part, "timer"))
	b:SetLayout(AuraLayout(kind, part))
	b:Place(GD:Opt(kind, part, "anchor"), size, dx, dy)
end
UF.PlaceAuraBlock = PlaceAuraBlock

-- La antigua pieza AURAS de UF-2 (debuffs y buffs juntos) pasa a DEBUFFS y
-- BUFFS, con los buffs donde se veían (a continuación de los debuffs)
local UP_ANCHOR = { TOP = true, TOP_RIGHT = true, LEFT = true, RIGHT = true, INSIDE = true }
function UF:MigrateAuraParts()
	local g = HUI.db.unitframes and HUI.db.unitframes.gd_uf2
	if not (g and g.auras) then return end
	local a = g.auras
	if not g.debuffs then
		g.debuffs = CopyTable(a)
		g.debuffs.show = nil
	end
	if not g.buffs then
		local bf = CopyTable(a)
		bf.show, bf.mine = nil, nil
		local anchor = a.anchor or "BOTTOM_RIGHT"
		local ext = (TBUFF.size + TBUFF.gap + (a.timer == false and 0 or 12)) * (a.size or 1)
		bf.anchor = anchor
		bf.dy = (a.dy or 0) + (UP_ANCHOR[anchor] and ext or -ext)
		if bf.dy == 0 then bf.dy = nil end
		g.buffs = bf
	end
	g.auras = nil
end

-- ¿Se ve esta pieza de UF-2? (AURAS EN UF-2 manda sobre las dos)
function UF:TargetAuraOn(part)
	return Opt("auras") ~= false and (HUI.GroupDesign:Get("uf2", part)) and true or false
end

function UF:CreateTargetAuras()
	local t = self.target
	local function Block(part, filter, debuff)
		return HUI:CreateBuffBlock(t, { unit = "target", filter = filter, size = TBUFF.size,
			max = AuraLayoutMax("uf2", part), cap = HUI.AURA_ROW_CAP,
			perLine = TBUFF.perLine, sidePerLine = TBUFF.sidePerLine, gap = TBUFF.gap, growLeft = true, debuff = debuff })
	end
	self.targetBlocks = { debuffs = Block("debuffs", "HARMFUL|PLAYER", true), buffs = Block("buffs", "HELPFUL") }
	self:PlaceTargetAuras()
end

function UF:PlaceTargetAuras()
	local B, GD = self.targetBlocks, HUI.GroupDesign
	if not (B and GD) then return end
	if InCombatLockdown() then self.gdPending = true return end
	for part, b in pairs(B) do
		local on = self:TargetAuraOn(part)
		b:SetShown(on)
		if on then PlaceAuraBlock(b, "uf2", part) end
	end
	self:UpdateAuras(self.target)
end

function UF:CreateAuras(f)
	local holder = CreateFrame("Frame", nil, f) -- hijo del marco: se oculta con él
	f.auraHolder = holder
	holder:SetSize(UnitW(f.unit or "target"), AURA_SIZE * 2 + AURA_GAP)
	holder:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 0, -4)
	f.auraRows = {}
	for row, filter in ipairs({ "HARMFUL", "HELPFUL" }) do
		local list = {}
		for i = 1, AURA_MAX do
			local b = CreateAuraButton(holder)
			-- Crecen hacia la izquierda desde la esquina derecha (espejo de UF-2)
			b:SetPoint("TOPRIGHT", holder, "TOPRIGHT", -(i - 1) * (AURA_SIZE + AURA_GAP),
				-(row - 1) * (AURA_SIZE + AURA_GAP))
			b.baseFilter, b.filter = filter, filter
			list[i] = b
		end
		f.auraRows[row] = list
	end
end

local function ApplyAura(b, unit, index, aura)
	b.unit, b.index = unit, index
	b.icon:SetTexture(aura.icon)

	-- Acumulaciones
	local n = aura.applications
	if not IsSecret(n) then
		b.count:SetText((n and n > 1) and n or "")
	elseif not IsSecret(aura.auraInstanceID) and C_UnitAuras.GetAuraApplicationDisplayCount then
		local ok, txt = pcall(C_UnitAuras.GetAuraApplicationDisplayCount, unit, aura.auraInstanceID)
		b.count:SetText(ok and txt or "")
	else
		b.count:SetText("")
	end

	-- Temporizador (solo con datos no secretos)
	local dur, exp = aura.duration, aura.expirationTime
	if not IsSecret(dur) and not IsSecret(exp) and dur and exp and dur > 0 then
		b.cd:SetCooldown(exp - dur, dur)
		b.cd:Show()
	else
		b.cd:Clear()
	end

	-- Debuffs: borde rojo
	local isDebuff = b.baseFilter == "HARMFUL"
	for _, line in ipairs(b.huiBorder) do
		line:SetVertexColor(unpack(isDebuff and C.accent or C.border))
	end
	b:Show()
end

function UF:UpdateAuras(f)
	-- Con contenedores de Blizzard: solo cambiar el filtro según el objetivo
	-- (aliado: todos sus debuffs · enemigo: solo los tuyos) y refrescar
	local B = self.targetBlocks
	if B and f == self.target then
		-- aliado: todos sus debuffs · enemigo: solo los tuyos (SOLO TUYOS)
		local friendly = HUI:SafeBool(UnitIsFriend, "player", "target")
		local mine = HUI.GroupDesign and HUI.GroupDesign:Opt("uf2", "debuffs", "mine")
		B.debuffs:SetFilter((friendly or not mine) and "HARMFUL" or "HARMFUL|PLAYER")
		for _, b in pairs(B) do b:SetUnit("target") end
		return
	end
	if not f.auraRows then return end
	local unit = f.unit
	local exists = UnitExists(unit)
	for _, list in ipairs(f.auraRows) do
		local shown = 0
		if exists then
			local filter = list[1].baseFilter
			-- En enemigos, solo TUS debuffs (los que te interesa vigilar)
			if filter == "HARMFUL" and not HUI:SafeBool(UnitIsFriend, "player", unit) then
				filter = "HARMFUL|PLAYER"
			end
			for i = 1, 40 do
				if shown >= AURA_MAX then break end
				local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, filter)
				if not ok or not aura then break end
				shown = shown + 1
				local b = list[shown]
				b.filter = filter -- el filtro real (para el tooltip)
				local okApply = pcall(ApplyAura, b, unit, i, aura)
				if not okApply then b:Hide() shown = shown - 1 end
			end
		end
		for i = shown + 1, AURA_MAX do list[i]:Hide() end
	end
end

---------------------------------------------------------------------------
-- PET: marco compacto de la mascota, debajo de UF-1 (se mueve con el grupo)
---------------------------------------------------------------------------
local MINI_W, MINI_H = 140, 30

local function CreateMini(name, unit, parent)
	local t = CreateFrame("Button", name, parent, "SecureUnitButtonTemplate")
	t:SetSize(MINI_W, MINI_H)
	t:SetAttribute("unit", unit)
	t:SetAttribute("type1", "target")
	t:SetAttribute("type2", "togglemenu")
	t:RegisterForClicks("AnyUp")
	t.unit = unit
	-- Marca de objetivo sobre el retrato (o el centro de arriba)
	HUI:AttachRaidMark(t, 16, 0)
	t.huiMarkAt = function()
		local sk = t.skins and t.skins[t.shape]
		return (sk and sk.pf and sk.pf:IsShown() and sk.pf) or t
	end
	ClickCastFrames = ClickCastFrames or {}
	ClickCastFrames[t] = true

	UF:ApplyMiniShape(t)

	t:SetScript("OnEnter", function(self)
		GameTooltip_SetDefaultAnchor(GameTooltip, self)
		GameTooltip:SetUnit(self.unit)
		GameTooltip:Show()
	end)
	t:SetScript("OnLeave", GameTooltip_Hide)
	RegisterUnitWatch(t)
	return t
end

-- Felicidad de la mascota del cazador (WoW Forever): 3 feliz · 2 contenta · 1 infeliz
-- Forever usa C_PetInfo.GetPetHappiness (la global clásica no existe allí)
local GetHappiness = (C_PetInfo and C_PetInfo.GetPetHappiness) or GetPetHappiness

local HAPPINESS = {
	[3] = { "HAPPY",   "on",    L["Feliz"],    "125%" },
	[2] = { "CONTENT", "warn",  L["Contenta"], "100%" },
	[1] = { "UNHAPPY", "alert", L["Infeliz"],  "75%" },
}

local function UpdateHappiness(t)
	local badge = t.happy
	if not badge then return end
	local h = UnitExists("pet") and GetHappiness and GetHappiness()
	local info = h and HAPPINESS[h]
	t.happyLevel = info and h or nil
	if not info then badge:Hide() return end
	-- DIAMOND: la gema del rombo dice la felicidad (la insignia sobra)
	badge:SetShown(t.shape ~= "DIAMOND")
	badge.text:SetText(info[1])
	badge.led:SetState(info[2])
	badge:SetWidth(badge.text:GetStringWidth() + 26)
	-- Aviso al volverse infeliz (se escapa si sigue así)
	if h == 1 and badge.last and badge.last > 1 then
		HUI:Print(L["|cffff2a1aTu mascota está INFELIZ:|r dale de comer o se escapará."])
		HUI:Sound("alert")
		if RaidNotice_AddMessage and RaidWarningFrame then
			RaidNotice_AddMessage(RaidWarningFrame, L["|cffff2a1aMASCOTA INFELIZ|r"], ChatTypeInfo.RAID_WARNING)
		end
	end
	badge.last = h
end

-- Tooltip de la mascota: estado de felicidad (Forever, cazador)
function HUI:AddPetHappiness(tt)
	local h, damage, loyalty = GetHappiness and GetHappiness()
	local info = h and HAPPINESS[h]
	if not info then return false end
	local col = (h == 3 and C.led) or (h == 2 and C.warn) or { 1, 0.16, 0.1, 1 }
	tt:AddDoubleLine(L["Felicidad de la mascota"], info[3], 0.6, 0.6, 0.6, col[1], col[2], col[3])
	tt:AddDoubleLine(L["Daño"], (damage and damage .. "%") or info[4], 0.6, 0.6, 0.6, 1, 1, 1)
	if loyalty then
		tt:AddDoubleLine(L["Lealtad"], (loyalty > 0 and "+" or "") .. loyalty, 0.6, 0.6, 0.6, 1, 1, 1)
	end
	return true
end

local function UpdateMini(t)
	local u = t.unit
	if not UnitExists(u) then return end
	if t.happy then UpdateHappiness(t) end
	PaintHealth(t, u)
	if t.shape == "DIAMOND" then
		Gradient(t.hp, false)
		MiniPortrait(t, u)
		local sk = t.skins.DIAMOND
		-- Gema = felicidad de la mascota: verde · amarilla · roja
		if t.happyLevel and sk.gem then
			local col = (t.happyLevel == 3 and C.led) or (t.happyLevel == 2 and C.warn) or { 1, 0.16, 0.1, 1 }
			sk.gem:SetVertexColor(col[1], col[2], col[3], 1)
		end
		if sk.xp then
			local cur, nxt = GetPetExperience()
			local okX, has = pcall(function() return nxt and nxt > 0 end)
			sk.xp:SetShown(okX and has and true or false)
			if okX and has then
				sk.xp:SetMinMaxValues(0, nxt)
				sk.xp:SetValue(cur or 0)
				sk.xp:SetStatusBarColor(C.accent[1], C.accent[2], C.accent[3], 1)
			end
		end
	end
	t.name:SetText(SafeUpper(UnitName(u)))
	t.hp:SetMinMaxValues(0, UnitHealthMax(u))
	HUI:SetBar(t.hp, UnitHealth(u), u)
	HUI:UpdateFlowLow(t.hp, u) -- foco, ToT y mascota
	if SafeBool(UnitIsDeadOrGhost, u) then t.hpText:SetText("DEAD") else SetHealthText(t.hpText, u) end
	MiniPower(t, u)
	t.led:SetState(ReactionState(u))
end

function UF:CreatePet()
	local t = CreateMini("Enso_pet", "pet", self.group)
	t:SetPoint("TOPLEFT", self.player.holder, "BOTTOMLEFT", 0, -6)
	self:Detach(t, "unitpet", "PET  ·  MASCOTA")
	local elapsed = 0
	t:SetScript("OnUpdate", function(self, dt)
		elapsed = elapsed + dt
		if elapsed < 0.2 then return end
		elapsed = 0
		UpdateMini(self)
	end)
	self.pet = t

	-- Forever + cazador: insignia de felicidad a la derecha del marco
	local _, class = UnitClass("player")
	if HUI.IS_FOREVER and class == "HUNTER" and GetHappiness then
		local b = CreateFrame("Frame", nil, t)
		b:SetSize(70, 18)
		b:SetPoint("LEFT", t, "RIGHT", 4, 0)
		HUI:CreateBackground(b, C.bgHi)
		HUI:CreateBorder(b)
		b.led = HUI:CreateLED(b)
		b.led:SetPoint("LEFT", 7, 0)
		b.text = HUI:CreateText(b, 8, C.text, true)
		b.text:SetPoint("LEFT", b.led, "RIGHT", 5, 0)
		b:EnableMouse(true)
		b:SetScript("OnEnter", function(self)
			local h, damage, loyalty = GetHappiness()
			local info = h and HAPPINESS[h]
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:AddLine(L["Felicidad de la mascota"], 1, 1, 1)
			if info then
				GameTooltip:AddDoubleLine(L["Estado"], info[3], 0.6, 0.6, 0.6, 1, 1, 1)
				GameTooltip:AddDoubleLine(L["Daño"], (damage and damage .. "%") or info[4], 0.6, 0.6, 0.6, 1, 1, 1)
				if loyalty then
					GameTooltip:AddDoubleLine(L["Lealtad"], (loyalty > 0 and "+" or "") .. loyalty, 0.6, 0.6, 0.6, 1, 1, 1)
				end
			end
			if HUI.AddPetXP then HUI:AddPetXP(GameTooltip) end
			GameTooltip:AddLine(L["Dale de comer para mantenerla feliz."], 0.6, 0.6, 0.6)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", GameTooltip_Hide)
		b:Hide()
		t.happy = b
	end
end

---------------------------------------------------------------------------
-- UF-3 · FOCO: marco pequeño (como la mascota; DIAMOND con su rombo) y su
-- barra de lanzamiento, cada uno en su soporte movible (por defecto encima
-- de UF-1). /focus en un objetivo (o Mayús + clic en un marco, si lo tienes).
---------------------------------------------------------------------------
function UF:CreateFocus()
	local t = CreateMini("Enso_focus", "focus", self.group)
	t:SetPoint("BOTTOMLEFT", self.player.holder, "TOPLEFT", 0, 70)
	self:Detach(t, "unitfocus", "UF-3  ·  FOCUS")
	local elapsed = 0
	t:SetScript("OnUpdate", function(self, dt)
		elapsed = elapsed + dt
		if elapsed < 0.2 then return end
		elapsed = 0
		UpdateMini(self)
	end)
	self.focus = t
	-- Barra de lanzamiento del foco
	local cb = self:CreateCastHolder("focus", "UF-3  ·  CAST", { "BOTTOM", "BOTTOM", -306, 470 })
	cb:SetUnit("focus")
	self.focusCast = cb
	local ev = CreateFrame("Frame")
	for e in pairs(HUI.CAST_EVENTS) do
		if not C_EventUtils or C_EventUtils.IsEventValid(e) then ev:RegisterUnitEvent(e, "focus") end
	end
	HUI:SafeRegister(ev, "PLAYER_FOCUS_CHANGED")
	ev:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_FOCUS_CHANGED" then
			cb:Refresh()
			t.portAt = nil
			UpdateMini(t)
		else
			cb:HandleEvent(event)
		end
	end)
end

---------------------------------------------------------------------------
-- BS-1 · BOSS 1-5 (con su barra de lanzamiento)
--
--  ● BS-1  NOMBRE DEL JEFE                  88
--  ██████████████████████████████░░░░░░░
--  [ico] CASTING ················· 1.5
---------------------------------------------------------------------------
local BOSS_W, BOSS_H, BOSS_CAST_H, BOSS_GAP = 220, 30, 20, 8
local MAX_BOSS = 5

local function CreateBoss(container, i)
	local unit = "boss" .. i
	local f = CreateFrame("Button", "Enso_" .. unit, container, "SecureUnitButtonTemplate")
	f:SetSize(BOSS_W, BOSS_H)
	f:SetPoint("TOPLEFT", container, "TOPLEFT", 0, -(i - 1) * (BOSS_H + BOSS_CAST_H + BOSS_GAP + 2))
	f:SetAttribute("unit", unit)
	f:SetAttribute("type1", "target")
	f:SetAttribute("type2", "togglemenu")
	f:RegisterForClicks("AnyUp")
	f.unit = unit
	ClickCastFrames = ClickCastFrames or {}
	ClickCastFrames[f] = true
	f:SetScript("OnEnter", function(self)
		GameTooltip_SetDefaultAnchor(GameTooltip, self)
		GameTooltip:SetUnit(self.unit)
		GameTooltip:Show()
	end)
	f:SetScript("OnLeave", GameTooltip_Hide)
	UF.SkinBoss(f, i)
	f.cast:SetUnit(unit)
	HUI:AttachRaidMark(f, 18, 0)
	f.huiMarkAt = function() return f.port or f end
	RegisterUnitWatch(f)
	if HUI.GroupDesign then HUI.GroupDesign:Apply(f, "boss") end
	return f
end

-- Aspecto de un jefe (también para la vista previa de HUB-1)
function UF.SkinBoss(f, i)
	HUI:CreateBackground(f)
	HUI:CreateBorder(f)
	f.led = HUI:CreateLED(f)
	f.led:SetPoint("TOPLEFT", 7, -7)
	local code = HUI:CreateText(f, 9, C.text, true)
	code:SetPoint("LEFT", f.led, "RIGHT", 5, 0)
	code:SetText("BS-" .. i)
	f.code = code
	f.name = HUI:CreateText(f, 10, C.text, true)
	f.name:SetPoint("LEFT", code, "RIGHT", 6, 0)
	f.name:SetWidth(BOSS_W - 100)
	f.name:SetJustifyH("LEFT")
	f.pct = HUI:CreateText(f, 12, C.text, true)
	f.pct:SetPoint("TOPRIGHT", -7, -4)
	f.hp = CreateBar(f, 5, { C.accent[1] * 0.85, C.accent[2] * 0.85, C.accent[3] * 0.85 })
	f.hp:SetPoint("BOTTOMLEFT", 7, 6)
	f.hp:SetPoint("BOTTOMRIGHT", -7, 6)

	-- Barra de lanzamiento propia, pegada debajo (se oculta con el jefe)
	f.cast = HUI:CreateCastBar(f, BOSS_W, BOSS_CAST_H, 8)
	f.cast:SetPoint("TOP", f, "BOTTOM", 0, -2)
	if HUI.isAlegre then UF.AlegreBoss(f, i)
	elseif HUI.isEstelar then UF.EstelarBoss(f, i)
	elseif HUI.isMinimal then UF.MinimalBoss(f, i) end
	HUI:AddTrail(f.hp)
	HUI:AddFlow(f.hp)
end

-- ESTELAR: sin LED ni código (como el resto del estilo); nombre en cian
-- claro y porcentaje en ámbar
function UF.EstelarBoss(f, i)
	f.led:Hide()
	f.code:Hide()
	f.name:ClearAllPoints()
	f.name:SetPoint("TOPLEFT", 9, -5)
	f.name:SetWidth(BOSS_W - 60)
	f.name:SetTextColor(0.62, 0.85, 0.97, 1)
	f.pct:SetTextColor(C.accent[1], C.accent[2], C.accent[3], 1)
end

-- MINIMAL: sin caja; nombre (tal cual) y porcentaje en blanco con borde
-- encima de una barra fina con filo negro, y el lanzamiento debajo
function UF.MinimalBoss(f, i)
	if f.huiBg then f.huiBg:SetAlpha(0) end
	for _, t in ipairs(f.huiBorder or {}) do t:SetAlpha(0) end
	for _, t in ipairs(f.huiTactile or {}) do t:SetAlpha(0) end
	f.led:Hide()
	f.code:Hide()
	HUI:SetFont(f.name, 13, true)
	f.name:ClearAllPoints()
	f.name:SetPoint("TOPLEFT", 0, -2)
	f.name:SetWidth(BOSS_W - 50)
	HUI:SetFont(f.pct, 13, true)
	f.pct:ClearAllPoints()
	f.pct:SetPoint("TOPRIGHT", 0, -2)
	f.hp:ClearAllPoints()
	f.hp:SetPoint("BOTTOMLEFT", 1, 4)
	f.hp:SetPoint("BOTTOMRIGHT", -1, 4)
	f.hp:SetHeight(6)
	Outline(f, f.hp)
end

-- ALEGRE: como UF-1/UF-2 — retrato redondo con aro (color de reacción)
-- medio fuera del borde izquierdo, insignia dorada con el número, nombre en
-- blanco y vida en cápsula más alta; sin LED ni código
local BOSS_PORT = 40
function UF.AlegreBoss(f, i)
	f.led:Hide()
	f.code:Hide()
	local p = CreateFrame("Frame", nil, f)
	p:SetSize(BOSS_PORT, BOSS_PORT)
	p:SetPoint("CENTER", f, "LEFT", 2, 0)
	p:SetFrameLevel(f:GetFrameLevel() + 4)
	local ring = p:CreateTexture(nil, "BACKGROUND")
	ring:SetTexture(TEX .. "port_circle.tga")
	ring:SetAllPoints()
	ring:SetVertexColor(1, 0.36, 0.36, 1)
	local ink = p:CreateTexture(nil, "BORDER")
	ink:SetTexture(TEX .. "port_circle.tga")
	ink:SetPoint("TOPLEFT", 2, -2)
	ink:SetPoint("BOTTOMRIGHT", -2, 2)
	ink:SetVertexColor(unpack(ALEGRE_TRACK))
	local face = p:CreateTexture(nil, "ARTWORK")
	face:SetPoint("TOPLEFT", 3, -3)
	face:SetPoint("BOTTOMRIGHT", -3, 3)
	local m = p:CreateMaskTexture()
	m:SetTexture(M.circleMask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	m:SetAllPoints(face)
	face:AddMaskTexture(m)
	face:SetTexture([[Interface\Icons\INV_Misc_Head_Dragon_01]])
	local badge = CreateFrame("Frame", nil, p)
	badge:SetSize(20, 13)
	badge:SetPoint("CENTER", p, "BOTTOM", 0, 2)
	badge:SetFrameLevel(p:GetFrameLevel() + 2)
	local bt = badge:CreateTexture(nil, "ARTWORK")
	bt:SetAllPoints()
	HUI:Slice(bt, "round_s_fill.tga", 6)
	bt:SetVertexColor(0.96, 0.77, 0.26, 1)
	local bn = HUI:CreateText(badge, 8, { 0.15, 0.10, 0.02, 1 }, true)
	bn:SetShadowOffset(0, 0)
	bn:SetPoint("CENTER", 0, 0)
	bn:SetText(tostring(i or 1))
	f.port, f.portRing, f.portFace = p, ring, face
	-- textos y vida a la derecha del retrato
	local x0 = BOSS_PORT / 2 + 8
	f.name:ClearAllPoints()
	f.name:SetPoint("TOPLEFT", x0, -4)
	f.name:SetWidth(BOSS_W - x0 - 40)
	f.pct:ClearAllPoints()
	f.pct:SetPoint("TOPRIGHT", -9, -3)
	f.hp:ClearAllPoints()
	f.hp:SetPoint("BOTTOMLEFT", x0, 5)
	f.hp:SetPoint("BOTTOMRIGHT", -9, 5)
	f.hp:SetHeight(9)
	-- lanzamiento alineado con la barra de vida (el retrato queda a la izquierda)
	f.cast:ClearAllPoints()
	f.cast:SetPoint("TOPLEFT", f, "BOTTOMLEFT", x0 - 6, -2)
	f.cast:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 0, -2)
end

function UF:UpdateBoss(f)
	local u = f.unit
	if self.bossTest or not UnitExists(u) then return end
	f.name:SetText(SafeUpper(UnitName(u)))
	f.hp:SetMinMaxValues(0, UnitHealthMax(u))
	HUI:SetBar(f.hp, UnitHealth(u), u)
	HUI:UpdateFlowLow(f.hp, u)
	if f.port then
		SetPortraitTexture(f.portFace, u)
		local st = ReactionState(u)
		local col = (st == "alert" and { 1, 0.36, 0.36 }) or (st == "warn" and { 1, 0.82, 0.30 }) or { 0.35, 0.85, 0.45 }
		f.portRing:SetVertexColor(col[1], col[2], col[3], 1)
		f.hp:SetStatusBarColor(HealthColor(u))
	end
	-- Porcentaje sin hacer cálculos (curva 0..1 → 0..100 de Blizzard)
	if UnitHealthPercent and PercentCurve() then
		f.pct:SetFormattedText("%.0f", UnitHealthPercent(u, true, PercentCurve()))
	else
		SetHealthText(f.pct, u)
	end
end

function UF:CreateBosses()
	local c = CreateFrame("Frame", "Enso_Bosses", UIParent)
	c:SetSize(BOSS_W, MAX_BOSS * (BOSS_H + BOSS_CAST_H + BOSS_GAP + 2) - BOSS_GAP)
	c:SetFrameStrata("LOW")
	self.bossContainer = c
	self.bosses, self.bossByUnit = {}, {}
	for i = 1, MAX_BOSS do
		local f = CreateBoss(c, i)
		self.bosses[i] = f
		self.bossByUnit[f.unit] = f
	end
	HUI:MakeMovable(c, "bosses", { "RIGHT", "RIGHT", -110, 120 },
		{ mouseOnlyUnlocked = true, label = "BS-1  ·  BOSS FRAMES" })

	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_NAME_UPDATE", "UNIT_TARGETABLE_CHANGED",
		"INSTANCE_ENCOUNTER_ENGAGE_UNIT", "PLAYER_ENTERING_WORLD")
	for e in pairs(HUI.CAST_EVENTS) do HUI:SafeRegister(ev, e) end
	ev:SetScript("OnEvent", function(_, event, unit)
		if event == "INSTANCE_ENCOUNTER_ENGAGE_UNIT" or event == "PLAYER_ENTERING_WORLD" then
			for _, f in ipairs(UF.bosses) do UF:UpdateBoss(f) f.cast:Refresh() end
			return
		end
		local f = unit and UF.bossByUnit[unit]
		if not f then return end
		if HUI.CAST_EVENTS[event] then
			if not UF.bossTest then f.cast:HandleEvent(event) end
		else
			UF:UpdateBoss(f)
		end
	end)
end

-- /enso test boss: 5 jefes ficticios para ver y colocar los marcos
local BOSS_FAKE = { { "ARGUS THE UNMAKER", 88 }, { "AMAN'THUL", 76 }, { "KHAZ'GOROTH", 64 },
	{ "NORGANNON", 52 }, { "GOLGANNETH", 40 } }

function UF:SetBossTest(on)
	if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
	self.bossTest = on
	for i, f in ipairs(self.bosses) do
		if on then
			UnregisterUnitWatch(f)
			f:SetAttribute("unit", "player")
			f:Show()
			f.name:SetText(BOSS_FAKE[i][1])
			f.hp:SetMinMaxValues(0, 100)
			f.hp:SetValue(BOSS_FAKE[i][2])
			f.pct:SetText(BOSS_FAKE[i][2])
			if f.port then SetPortraitTexture(f.portFace, "player") end
			-- Barra de lanzamiento de muestra
			f.cast.casting = nil
			f.cast.holdUntil = nil
			f.cast.icon:SetTexture(136197)
			f.cast.text:SetText("CASTING")
			f.cast.time:SetText("1.5")
			f.cast.bar:SetMinMaxValues(0, 1)
			f.cast.bar:SetValue(0.35 + i * 0.1)
			f.cast.barBG:SetVertexColor(unpack(C.bgHi))
			f.cast.bar:GetStatusBarTexture():SetVertexColor(0.33, 0.62, 0.36)
			if f.cast.cream then f.cast.cream:SetAlpha(1) end
			f.cast.shield:SetAlpha(i == 3 and 1 or 0)
			f.cast:Show()
		else
			f:SetAttribute("unit", f.unit)
			f.cast:Clear()
			RegisterUnitWatch(f)
		end
	end
	if not on then for _, f in ipairs(self.bosses) do self:UpdateBoss(f) end end
	HUI:Print(L["Prueba de jefes "] .. (on and L["ACTIVADA (repite el comando para salir)."] or L["desactivada."]))
end

HUI:RegisterTest("boss", function() UF:SetBossTest(not UF.bossTest) end)

-- /enso test cast → barras de lanzamiento de muestra durante 4 s (para ubicarlas)
HUI:RegisterTest("cast", function()
	for _, f in ipairs({ UF.player, UF.target }) do
		local cb = f and f.cast
		if cb then
			local now = GetTime()
			cb.casting, cb.durObj, cb.holdUntil, cb.endMs = true, nil, nil, (now + 4) * 1000
			cb.bar:SetMinMaxValues(now * 1000, cb.endMs)
			cb.icon:SetTexture(136243)
			cb.text:SetText(HUI:ShowCode(f == UF.player and "UF-1" or "UF-2") .. " · TEST CAST")
			cb.flash:Hide()
			cb.shield:SetAlpha(0)
			cb.bar:GetStatusBarTexture():SetVertexColor(0.33, 0.62, 0.36)
			if cb.cream then cb.cream:SetAlpha(1) end
			cb.barBG:SetVertexColor(unpack(C.bgHi))
			cb:Show()
			C_Timer.After(4, function() if cb.casting and not cb.durObj then cb:Clear() end end)
		end
	end
end)

-- Vista previa fija de las barras de lanzamiento de UF-1 y UF-2 (HUB-1 >
-- UNIT FRAMES > VER CAST): un lanzamiento de muestra que se repite, para
-- ver el tamaño mientras se ajusta. Un lanzamiento real la sustituye.
local function FakeCast(cb, label, dur)
	local now = GetTime()
	cb.casting, cb.durObj, cb.holdUntil, cb.endMs = true, nil, nil, (now + dur) * 1000
	cb.bar:SetMinMaxValues(now * 1000, cb.endMs)
	cb.bar:SetValue(now * 1000)
	cb.icon:SetTexture(136243)
	cb.text:SetText(label)
	cb.text:SetTextColor(unpack(C.text))
	cb.flash:Hide()
	cb.shield:SetAlpha(0)
	cb.bar:GetStatusBarTexture():SetVertexColor(0.33, 0.62, 0.36)
	if cb.cream then cb.cream:SetAlpha(1) end
	cb.barBG:SetVertexColor(unpack(C.bgHi))
	cb:Show()
end

function UF:PreviewCast(on)
	if self.castPreview then self.castPreview:Cancel() self.castPreview = nil end
	local bars = {
		{ self.player and self.player.cast, "UF-1 · PREVIEW" },
		{ self.target and self.target.cast, "UF-2 · PREVIEW" },
	}
	if on then
		local function Loop()
			for _, b in ipairs(bars) do
				local cb = b[1]
				-- No pisar un lanzamiento de verdad (el de UF-1 o el del objetivo)
				if cb and not (cb.unit and UnitExists(cb.unit) and (UnitCastingInfo(cb.unit) or UnitChannelInfo(cb.unit))) then
					FakeCast(cb, b[2], 2.5)
				end
			end
		end
		Loop()
		self.castPreview = C_Timer.NewTicker(2.5, Loop)
	else
		for _, b in ipairs(bars) do
			local cb = b[1]
			if cb then cb:Clear() cb:Refresh() end
		end
	end
end

function UF:IsPreviewingCast() return self.castPreview ~= nil end

---------------------------------------------------------------------------
-- Arranque
---------------------------------------------------------------------------
local function HideBlizzard()
	for _, f in ipairs({ PlayerFrame, TargetFrame, PlayerCastingBarFrame, PetFrame, BossTargetFrameContainer }) do
		-- KeepParked: si Blizzard lo devuelve a su sitio (el de mascota en
		-- Forever lo hace), vuelve al marco oculto
		if f then HUI:KeepParked(f, hidden) end
	end
end

-- Escala individual (en vivo, fuera de combate): UF-1, UF-2, ToT y mascota
function UF:ApplyScales()
	if InCombatLockdown() then self.pendingScale = true return end
	local u = HUI.db.unitframes
	if self.player then self.player.holder:SetScale(u.scalePlayer or 1) end
	if self.target then self.target.holder:SetScale(u.scaleTarget or 1) end
	for _, m in pairs(self.movers or {}) do UF.FitMover(m) end
	if self.tot then self.tot:SetScale(u.scaleTot or 1) end
	if self.pet then self.pet:SetScale(u.scalePet or 1) end
	self:ApplySizes()
	self:ApplyFonts()
end

-- Tamaño de letra de cada elemento (HUB-1 > UNIT FRAMES > TAMAÑO: LETRA ...)
-- (solo texto: vale también en combate)
function UF:ApplyFonts()
	local u = HUI.db.unitframes
	if self.player then HUI:ApplyFontScale(self.player, u.fontPlayer) end
	if self.target then HUI:ApplyFontScale(self.target, u.fontTarget) end
	if self.tot then HUI:ApplyFontScale(self.tot, u.fontTot) end
	if self.pet then HUI:ApplyFontScale(self.pet, u.fontPet) end
	if self.focus then HUI:ApplyFontScale(self.focus, u.fontFocus) end
	for kind, cb in pairs(self:CastBars()) do
		HUI:ApplyFontScale(cb:GetParent(), u["fontCast_" .. self.CAST_KINDS[kind]])
	end
end

-- Ancho y alto en vivo (HUB-1 > UNIT FRAMES > TAMAÑO): barras de
-- lanzamiento, ToT y mascota. ToT y mascota son botones seguros: solo fuera
-- de combate (ApplyScales ya lo aplaza al salir).
function UF:CastSize(which)
	local u = HUI.db.unitframes
	return u["castW_" .. which] or UnitW(which), u["castH_" .. which] or CAST_H
end

-- Alto por defecto de ToT / mascota
function UF:MiniDefaultH(which)
	return which == "tot" and TOT_H or MINI_H
end

function UF:ApplySizes()
	local u = HUI.db.unitframes
	for _, which in ipairs({ "player", "target", "focus" }) do
		local owner = which == "focus" and { cast = self.focusCast } or self[which]
		local cb = owner and owner.cast
		if cb then
			local w, h = self:CastSize(which)
			cb:GetParent():SetSize(w, h)
			cb:Resize(nil, h)
		end
	end
	local extra = 0
	local function Mini(t, w, h)
		t:SetSize(w, h)
		if t.huiMover then t.huiMover:SetSize(w * t:GetScale(), h * t:GetScale()) end
		if t.shape == "DIAMOND" then self:ApplyMiniShape(t) end
	end
	if self.tot then Mini(self.tot, u.totW or TOT_W, (u.totH or self:MiniDefaultH("tot")) + extra) end
	if self.pet then Mini(self.pet, u.petW or MINI_W, (u.petH or self:MiniDefaultH("pet")) + extra) end
	if self.focus then Mini(self.focus, u.focusW or MINI_W, (u.focusH or MINI_H) + extra) end
end

function UF:Build()
	-- MINIMAL, la primera vez (su perfil es aparte): UF juntos y separados por
	-- el círculo central, que hace de barra de lanzamiento y lleva el recurso
	-- de clase; barras finas de 300 de ancho
	local u = HUI.db.unitframes
	-- MINIMAL: medidas de la maqueta al entrar (versión 2: también si ya
	-- se había entrado antes); luego se ajustan a gusto en HUB-1
	-- POP (2026-12-23): con el círculo, la barra de lanzamiento de UF-1 se
	-- apaga una vez (el círculo hace de barra); UF-1 SÍ o quitar el círculo
	-- la devuelven
	if HUI.isAlegre and not u.popCircleInit then
		u.popCircleInit = true
		if HUI:CircleOn() then u.cast_player = false end
	end
	if HUI.isMinimal and u.minimalInit ~= 2 then
		u.minimalInit = 2
		u.gap = 240
		u.cast_player = false
		u.classPower = false
		u.width_player, u.width_target = 220, 220
		u.hpHeight_player, u.hpHeight_target, u.powerHeight_player, u.powerHeight_target = 6, 6, 3, 3
		u.frameH_player, u.frameH_target = nil, nil
		u.textOff = nil
	end
	-- Medidas (Configuración > Unit Frames > TAMAÑO; requieren recargar).
	-- El retrato crece con las barras para que todo quede alineado.
	Dims("target")
	local hT = Metrics()
	Dims("player")
	H, LINE_Y = Metrics()
	H = math.max(H, hT)
	-- Grupo movible: UF-1 · línea roja · UF-2 (+ ToT a la derecha).
	-- Se mueven juntos para que la línea siempre quede alineada.
	local group = CreateFrame("Frame", "Enso_UnitGroup", UIParent)
	group:SetSize(GroupW(), H + CP_H + 3)
	group:SetFrameStrata("LOW")
	self.group = group

	self.player = CreateUnitFrame(group, "player", "UF-1", false)
	self.player.holder:SetPoint("TOPLEFT", group, "TOPLEFT", 0, 0)
	self.target = CreateUnitFrame(group, "target", "UF-2", true)
	self.target.holder:SetPoint("TOPRIGHT", group, "TOPRIGHT", 0, 0)
	RegisterUnitWatch(self.target)
	self:CreateConnector()
	if HUI:CircleOn() then self:CreateCircle() end
	if Opt("tot") ~= false then self:CreateToT() end
	if Opt("pet") ~= false then self:CreatePet() end
	if Opt("focus") ~= false then self:CreateFocus() end
	self:CreateBosses()
	self:MigrateAuraParts()
	if Opt("auras") ~= false then self:CreateTargetAuras() end

	-- Barras de lanzamiento movibles, por defecto encima de UF-1 y UF-2
	if CastOn("player") or CastOn("target") then self:CreateCasts() end

	-- UF-1, UF-2 y el círculo se mueven cada uno por su cuenta (2026-12-22);
	-- el grupo queda como referencia invisible de su sitio de serie
	self:SplitMovers()
	self:ApplyScales()
	self:ApplyPlayerBuffs()
	local sw = CreateFrame("Frame")
	sw:RegisterEvent("PLAYER_REGEN_ENABLED")
	sw:SetScript("OnEvent", function()
		if UF.pendingScale then UF.pendingScale = false UF:ApplyScales() end
		if UF.pendingShape then UF.pendingShape = false UF:SetShape() end
		if UF.pendingRebuild then UF.pendingRebuild = false UF:Rebuild() end
		if UF.pendingParts then UF.pendingParts = false UF:ApplyParts() end
		if UF.pendingRes then UF:OnRegenRes() end
	end)

	-- Cambio de tema/acento en vivo (HUB-1 > STYLE): línea y colores de vida
	HUI:OnRestyle(function()
		UF:ApplyConnector()
		UF:RefreshAll()
		UF:ApplyCastStyle() -- (el repintado devuelve el panel de las barras)
		-- Vida de los jefes: tono del acento
		for _, b in ipairs(UF.bosses or {}) do
			if b.hp then b.hp:SetStatusBarColor(C.accent[1] * 0.85, C.accent[2] * 0.85, C.accent[3] * 0.85) end
		end
	end)

	self.player.cp:SetScript("OnSizeChanged", function() UF:UpdateClassPower() end)
	if self.player.cast then self.player.cast:SetUnit("player") end
	if self.target.cast then self.target.cast:SetUnit("target") end
	self:ApplyCastParts()
	self:ApplyCastStyle()

	local ev = CreateFrame("Frame")
	for _, e in ipairs({ "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_CONNECTION", "UNIT_FLAGS",
		"UNIT_POWER_UPDATE", "UNIT_POWER_FREQUENT", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER",
		"UNIT_NAME_UPDATE", "UNIT_LEVEL", "UNIT_FACTION", "UNIT_AURA",
		"UNIT_HEAL_PREDICTION", "UNIT_ABSORB_AMOUNT_CHANGED", "UNIT_HEAL_ABSORB_AMOUNT_CHANGED",
		"UNIT_CLASSIFICATION_CHANGED", "PLAYER_FLAGS_CHANGED" }) do
		ev:RegisterUnitEvent(e, "player", "target")
	end
	-- Rombo DIAMOND: el retrato cambia (UpdateInfo lo vuelve a pintar)
	for _, e in ipairs({ "UNIT_PORTRAIT_UPDATE", "UNIT_MODEL_CHANGED" }) do
		if not C_EventUtils or C_EventUtils.IsEventValid(e) then ev:RegisterUnitEvent(e, "player", "target") end
	end
	for e in pairs(HUI.CAST_EVENTS) do
		if not C_EventUtils or C_EventUtils.IsEventValid(e) then ev:RegisterUnitEvent(e, "player", "target") end
	end
	HUI:SafeRegister(ev, "PLAYER_XP_UPDATE", "UPDATE_EXHAUSTION", "PLAYER_UPDATE_RESTING")
	HUI:SafeRegister(ev, "PLAYER_ENTERING_WORLD", "PLAYER_TARGET_CHANGED", "PLAYER_LEVEL_UP",
		"PLAYER_SPECIALIZATION_CHANGED", "UPDATE_SHAPESHIFT_FORM",
		"PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "GROUP_ROSTER_UPDATE", "PARTY_LEADER_CHANGED")

	local frames = { player = self.player, target = self.target }
	ev:SetScript("OnEvent", function(_, event, unit)
		if HUI.CAST_EVENTS[event] then
			local f = frames[unit]
			if f and f.cast then f.cast:HandleEvent(event) end
			return
		end
		if event == "PLAYER_XP_UPDATE" or event == "UPDATE_EXHAUSTION" or event == "PLAYER_UPDATE_RESTING" then
			return UF:UpdateXP()
		end
		if event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_LEVEL_UP" then UF:UpdateXP() end
		if event == "PLAYER_ENTERING_WORLD" then
			UF:UpdateUnit(UF.player)
			UF:UpdateUnit(UF.target)
			UF:UpdateClassPower()
		elseif event == "PLAYER_TARGET_CHANGED" then
			UF:UpdateUnit(UF.target)
			UF:UpdateToT()
			if HUI.IS_FOREVER then UF:UpdateClassPower() end -- combo en el objetivo
			if UF.target.cast then UF.target.cast:Refresh() end
			if Opt("auras") ~= false then UF:UpdateAuras(UF.target) end
		elseif event == "PLAYER_LEVEL_UP" then
			UF:UpdateInfo(UF.player)
		elseif event == "PLAYER_SPECIALIZATION_CHANGED" or event == "UPDATE_SHAPESHIFT_FORM" then
			UF:UpdateClassPower()
		elseif event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED"
			or event == "GROUP_ROSTER_UPDATE" or event == "PARTY_LEADER_CHANGED" then
			UF:UpdateCombat(UF.player)
			UF:UpdateCombat(UF.target)
		else
			local f = frames[unit]
			if not f then return end
			if event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" or event == "UNIT_CONNECTION" then
				UF:UpdateHealth(f)
			elseif event == "UNIT_HEAL_PREDICTION" or event == "UNIT_ABSORB_AMOUNT_CHANGED"
				or event == "UNIT_HEAL_ABSORB_AMOUNT_CHANGED" then
				HUI:UpdatePrediction(f.hp, unit)
			elseif event == "UNIT_AURA" then
				-- (los contenedores de Blizzard se actualizan solos)
				-- (los bloques de auras de UF-2 se actualizan solos)
			elseif event == "UNIT_FLAGS" then
				UF:UpdateHealth(f)
				UF:UpdateCombat(f)
			elseif event:find("POWER") then
				UF:UpdatePower(f)
				if unit == "player" then UF:UpdateClassPower() end
			else
				UF:UpdateInfo(f)
			end
		end
	end)

	if HUI.db.unitframes.hideBlizzard then HideBlizzard() end
	self:UpdateUnit(self.player)
	self:UpdateClassPower()
end

---------------------------------------------------------------------------
-- MINIMAL · CÍRCULO CENTRAL v2 (2026-12-20), entre UF-1 y UF-2. Hace de
-- barra de lanzamiento del jugador y cambia según lo que pase (prioridad):
--   interrumpido > lanzando / canalizando > objetivo lanzando > vida baja
--   > montado > en combate > descansando > en reposo
-- Cada dato tiene su sitio (HUB-1 > CIRCLE los enciende):
--   arriba, fuera ........ recurso de clase en puntos (montado: el vigor) y avisos
--   aro exterior ......... tu lanzamiento / GCD
--   aro de amenaza ....... tu amenaza sobre el objetivo (lleno = le quitas el aggro)
--   línea lila ........... amenaza de la mascota
--   aro interior ......... lanzamiento del objetivo (naranja = se puede cortar)
--   centro ............... % de amenaza en combate (o icono / símbolo del estado)
--   arriba / abajo ....... vida del objetivo · reloj o tiempo de lanzamiento
--   izquierda / derecha .. enemigos sobre ti · vida de la mascota
--   debajo ............... quién tiene el aggro y tu margen
--   halo ................. rojo con vida baja, naranja cerca del aggro
-- Los arcos son Cooldown con el aro como barrido: el juego anima los de
-- tiempo (también secretos, vía objetos de duración); los fijos (amenaza)
-- se pausan en su fracción. La vista previa de HUB-1 usa la misma cara.
---------------------------------------------------------------------------
local MRING = TEX .. [[Minimal\ring.tga]]
local MDISC = TEX .. [[Minimal\disc.tga]]
local ESG = TEX .. [[Estelar\g_]]
local CAST_COL, CHAN_COL, KICK_COL = { 0.95, 0.76, 0.31 }, { 0.37, 0.83, 0.77 }, { 1.0, 0.60, 0.24 }
local TH_SAFE, TH_HIGH, TH_CRIT = { 0.50, 0.84, 0.91 }, { 0.95, 0.79, 0.30 }, { 1.0, 0.54, 0.24 }
local TH_AGGRO, TH_TANK, PET_COL = { 1.0, 0.30, 0.30 }, { 0.30, 0.85, 0.48 }, { 0.72, 0.64, 1.0 }
local LOW_PCT = 35
local IsSecretC = issecretvalue or function() return false end
local function Readable(v) return v ~= nil and not IsSecretC(v) end
local SKYWARD = 372610

local CIRCLE_DEF = { size = 140, pips = true, gcd = true, threat = true, pet = true, tcast = true, center = true,
	targetHP = true, enemies = true, petHP = true, below = true, halo = true, mail = true, warnAt = 90, sound = true,
	tank = "AUTO", keepTH = false, idleIcon = "CLASS", iconPack = "STYLE", enabled = true, iconSize = 100 }
UF.CIRCLE_DEF = CIRCLE_DEF
function HUI:CircleCfg()
	self.db.circle = self.db.circle or {}
	local t = self.db.circle
	for k, v in pairs(CIRCLE_DEF) do if t[k] == nil then t[k] = v end end
	return t
end
-- ¿Hay círculo? Estilo con círculo (ZEN / POP) y no apagado en HUB-1 > CIRCLE
function HUI:CircleOn()
	return self.hasCircle and self:CircleCfg().enabled ~= false or false
end
local function CC() return HUI:CircleCfg() end
local function CircleS() return math.floor(math.max(100, math.min(200, CC().size or 140))) end
UF.CircleS = CircleS

local function AlphaIfC(region, cond, whenTrue, whenFalse)
	if region.SetAlphaFromBoolean and pcall(region.SetAlphaFromBoolean, region, cond, whenTrue, whenFalse) then return end
	if not IsSecretC(cond) then region:SetAlpha(cond and whenTrue or whenFalse) end
end

local lowCurve
local function LowCurve()
	if not lowCurve and C_CurveUtil and C_CurveUtil.CreateCurve then
		lowCurve = C_CurveUtil.CreateCurve()
		lowCurve:AddPoint(0, 1)
		lowCurve:AddPoint(LOW_PCT / 100, 1)
		lowCurve:AddPoint(LOW_PCT / 100 + 0.001, 0)
		lowCurve:AddPoint(1, 0)
	end
	return lowCurve
end

local function SpecIcon()
	local GetSpec = (C_SpecializationInfo and C_SpecializationInfo.GetSpecialization) or GetSpecialization
	local GetInfo = (C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo) or GetSpecializationInfo
	local ok, idx = pcall(function() return GetSpec and GetSpec() end)
	if ok and idx and idx > 0 and GetInfo then
		local ok2, _, name, _, icon = pcall(GetInfo, idx)
		if ok2 then return icon, name end
	end
end

-- Vida en % de una unidad en un texto (con secretos: el juego lo formatea)
local function SetPct(fs, fmt, unit)
	if UnitHealthPercent and PercentCurve() then
		local ok, v = pcall(UnitHealthPercent, unit, true, PercentCurve())
		if ok and v ~= nil and pcall(fs.SetFormattedText, fs, fmt, v) then return true end
	end
	local ok, h, m = pcall(function() return UnitHealth(unit), UnitHealthMax(unit) end)
	if ok and Readable(h) and Readable(m) and m > 0 then
		fs:SetFormattedText(fmt, h / m * 100)
		return true
	end
	fs:SetText("")
	return false
end

-- Arcos (2026-12-20): la misma textura del aro guía, recortada en cuñas.
-- Cada cuña (hasta 90°) es una textura con sus esquinas movidas
-- (SetVertexOffset) a centro · borde inicial · punta · borde final, y las
-- coordenadas de textura que corresponden a esos puntos: el aro sale
-- exacto y liso, sin trocitos. Hasta 4 cuñas por capa; dos capas = arco
-- más grueso (lanzamientos). Los arcos con Cooldown no se dibujaban en el
-- cliente; el Cooldown queda solo de respaldo si los tiempos son secretos.
-- (Técnica de cuñas conocida; código propio.)
local WHITE_C, GREY_C = { 1, 1, 1 }, { 0.55, 0.55, 0.58 }
local HALF_PI = math.pi / 2
-- agua y tinta del círculo (una sola local: el archivo va justo de locales)
local Ink = { RING_R = 0.961 } -- centro del trazo de ring.tga, en radios de la textura
local function NewSegRing(c, fracs, sub, layer)
	local r = { fracs = fracs, q = {}, S = 140 }
	for li = 1, #fracs do
		r.q[li] = {}
		for k = 1, 4 do
			local t = c:CreateTexture(nil, layer or "ARTWORK", nil, sub or 0)
			t:SetTexture(MRING, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
			if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) end
			if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
			t:SetPoint("CENTER", c, "CENTER")
			t:Hide()
			r.q[li][k] = t
		end
	end
	return r
end
local function LayoutSegRing(c, r, S)
	r.S = S
	r.f = nil -- (repintar)
	for li, fr in ipairs(r.fracs) do
		for _, t in ipairs(r.q[li]) do t:SetSize(S * fr, S * fr) end
	end
end
-- Cuña de a0 a a1 (radianes desde arriba, en el sentido del reloj) en una
-- textura de lado D centrada
local function Wedge(t, D, a0, a1)
	local h = D / 2
	local am, half = (a0 + a1) / 2, (a1 - a0) / 2
	local rm = h / math.max(0.05, math.cos(half))
	local x0, y0 = h * math.sin(a0), h * math.cos(a0)
	local x1, y1 = h * math.sin(a1), h * math.cos(a1)
	local xm, ym = rm * math.sin(am), rm * math.cos(am)
	-- esquinas: arriba-izq = centro · arriba-der = final · abajo-der = punta · abajo-izq = inicio
	t:SetVertexOffset(1, 0 + h, 0 - h)
	t:SetVertexOffset(3, x1 - h, y1 - h)
	t:SetVertexOffset(4, xm - h, ym + h)
	t:SetVertexOffset(2, x0 + h, y0 + h)
	local function U(x) return 0.5 + x / D end
	local function V(y) return 0.5 - y / D end
	t:SetTexCoord(U(0), V(0), U(x0), V(y0), U(x1), V(y1), U(xm), V(ym))
end
local function SetSegRing(r, f, col, a)
	col, a = col or WHITE_C, a or 1
	f = (f and f > 0.002) and math.min(f, 1) or 0
	if r.f and math.abs(r.f - f) < 0.0008 and col == r.col and a == r.a then return end
	r.f, r.col, r.a = f, col, a
	local theta = f * 2 * math.pi
	local n = f > 0 and math.max(1, math.ceil(theta / HALF_PI - 0.0001)) or 0
	for li, fr in ipairs(r.fracs) do
		local D = r.S * fr
		for k, t in ipairs(r.q[li]) do
			if k <= n then
				Wedge(t, D, theta * (k - 1) / n, theta * k / n)
				t:SetVertexColor(col[1], col[2], col[3], a)
				t:Show()
			else
				t:Hide()
			end
		end
	end
end

---------------------------------------------------------------------------
-- La cara: todo lo que se dibuja
---------------------------------------------------------------------------
local function FaceTex(c, layer, sub, file, col, a)
	local t = c:CreateTexture(nil, layer, nil, sub)
	t:SetTexture(file)
	t:SetPoint("CENTER")
	t:SetVertexColor(col[1], col[2], col[3], a or 1)
	return t
end
-- POP (2026-12-22, diseño ANILLO): carril grueso y oscuro (tres capas del
-- aro), disco grande del color de pantalla y el lanzamiento en el acento.
-- El carril «normal» (blanco tenue) pasa a ser el gris de POP, lleno.
function UF.CTrack(c, r, g, b, a)
	if c.pop and r == 1 and g == 1 and b == 1 then
		local t = C.bgHi or { 0.150, 0.157, 0.220 }
		r, g, b, a = t[1], t[2], t[3], 1
	end
	c.track:SetVertexColor(r, g, b, a)
	if c.track2 then
		c.track2:SetVertexColor(r, g, b, a)
		c.track3:SetVertexColor(r, g, b, a)
	end
	-- (el trazado al entrar en combate dibuja el carril con este color)
	local tc = c.trackCol
	if tc then
		tc[1], tc[2], tc[3], c.trackA = r, g, b, a
		c.sTrack.f = nil
	end
end
function UF.CastCol(c) return c.pop and C.accent or CAST_COL end
UF.POP_FR = { 1, 0.955, 0.91 } -- (en UF: el archivo está al tope de locales)
local function FaceArc(c, level, col, a)
	local cd = CreateFrame("Cooldown", nil, c, "CooldownFrameTemplate")
	cd:SetPoint("CENTER")
	cd:SetFrameLevel(c:GetFrameLevel() + level)
	cd:SetSwipeTexture(MRING)
	cd:SetSwipeColor(col[1], col[2], col[3], a or 1)
	cd:SetDrawEdge(false)
	cd:SetDrawBling(false)
	cd:SetHideCountdownNumbers(true)
	if cd.SetUseCircularEdge then cd:SetUseCircularEdge(true) end
	cd.noCooldownCount = true -- (OmniCC y similares: sin números)
	cd:Hide()
	return cd
end
local function FaceBadge(c, col)
	local b = CreateFrame("Frame", nil, c.top)
	b:SetSize(30, 30)
	local bg = b:CreateTexture(nil, "BACKGROUND")
	bg:SetTexture(MDISC)
	bg:SetAllPoints()
	bg:SetVertexColor(0.04, 0.05, 0.06, 0.9)
	local ring = b:CreateTexture(nil, "BORDER")
	ring:SetTexture(MRING)
	ring:SetPoint("TOPLEFT", -1, 1)
	ring:SetPoint("BOTTOMRIGHT", 1, -1)
	ring:SetVertexColor(col[1], col[2], col[3], 1)
	-- (número y nombre a lo ancho de la insignia y centrados: «100» no se corre)
	b.num = HUI:CreateText(b, 10, C.text, true)
	b.num:ClearAllPoints()
	b.num:SetPoint("LEFT", -4, 0)
	b.num:SetPoint("RIGHT", 4, 0)
	b.num:SetJustifyH("CENTER")
	b.num:SetJustifyV("MIDDLE")
	b.num:SetWordWrap(false)
	b.cap = HUI:CreateText(b, 8, C.dim, true)
	b.cap:ClearAllPoints()
	b.cap:SetPoint("TOP", b, "BOTTOM", 0, -2)
	b.cap:SetWidth(70)
	b.cap:SetJustifyH("CENTER")
	b.cap:SetWordWrap(false)
	b:Hide()
	return b
end

function UF:CircleFace(parent, level, name)
	local c = CreateFrame("Frame", name, parent)
	c:SetFrameLevel(level or (parent:GetFrameLevel() + 8))
	c.halo = FaceTex(c, "BACKGROUND", 0, MRING, { 1, 0.28, 0.28 }, 0)
	c.track = FaceTex(c, "BACKGROUND", 1, MRING, { 1, 1, 1 }, 0.16)
	c.thTrack = FaceTex(c, "BACKGROUND", 2, MRING, { 1, 1, 1 }, 0.07)
	c.thTrack:Hide()
	c.disc = FaceTex(c, "BORDER", 0, MDISC, { 0.05, 0.055, 0.07 }, 0.86)
	c.edge = FaceTex(c, "BORDER", 1, MRING, { 1, 1, 1 }, 0.45)
	c.pop = HUI.isAlegre or nil
	if c.pop then
		c.track2 = FaceTex(c, "BACKGROUND", 1, MRING, { 1, 1, 1 }, 1)
		c.track3 = FaceTex(c, "BACKGROUND", 1, MRING, { 1, 1, 1 }, 1)
		UF.CTrack(c, 1, 1, 1, 0.16)
		local scr = C.screen or { 0.070, 0.072, 0.100 }
		c.disc:SetVertexColor(scr[1], scr[2], scr[3], 0.94)
		c.edge:SetAlpha(0)
		c.thTrack:SetDrawLayer("BORDER", 2) -- (encima del disco grande)
	end
	c.gcd = FaceArc(c, 1, { 1, 1, 1 }, 0.55)
	c.arc = FaceArc(c, 2, CAST_COL)
	c.sGcd = NewSegRing(c, { 1 }, 0)
	c.sArc = NewSegRing(c, c.pop and UF.POP_FR or { 1, 0.962 }, 1) -- (dos capas: más grueso; POP: tres)
	c.sTh = NewSegRing(c, { 0.855 }, 2)
	c.sPet = NewSegRing(c, { 0.78 }, 3)
	c.sT = NewSegRing(c, { 0.70, 0.674 }, 4)
	c.tarc = FaceArc(c, 5, KICK_COL)
	c.tlock = FaceArc(c, 6, { 0.55, 0.55, 0.58 })
	local top = CreateFrame("Frame", nil, c)
	top:SetAllPoints()
	top:SetFrameLevel(c:GetFrameLevel() + 10)
	c.top = top
	-- el centro (icono, símbolo y textos del disco) en su propio marco: se
	-- funde al cambiar de modo sin arrastrar puntos, insignias ni rótulos
	local mid = CreateFrame("Frame", nil, top)
	mid:SetAllPoints()
	-- por encima de los puntos y las insignias (hijos de top, un nivel más):
	-- el orden del centro no queda al azar. Los rótulos de top quedan debajo
	-- como hasta ahora.
	mid:SetFrameLevel(top:GetFrameLevel() + 2)
	c.mid = mid
	c.icon = mid:CreateTexture(nil, "ARTWORK")
	c.icon:SetPoint("CENTER")
	local mk = mid:CreateMaskTexture()
	mk:SetTexture(M.circleMask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mk:SetAllPoints(c.icon)
	c.icon:AddMaskTexture(mk)
	c.iconMask = mk
	-- (sin aro alrededor: el icono va limpio, recortado y redondo; 2026-12-22)
	c.glyph = mid:CreateTexture(nil, "ARTWORK", nil, 2)
	c.glyph:SetPoint("CENTER")
	c.mark = HUI:CreateIcon(mid, "triangle_alert", 30, { 1, 0.35, 0.35, 1 }, "OVERLAY")
	c.mark:SetPoint("CENTER")
	c.mark:Hide()
	c.big = HUI:CreateText(mid, 20, C.text, true)
	c.big:Hide()
	c.tgt = HUI:CreateText(mid, 9, C.dim, true)
	c.tgt:Hide()
	c.time = HUI:CreateText(mid, 12, C.text, true)
	c.label = HUI:CreateText(top, 12, C.text, true)
	-- POP: el nombre del hechizo dentro del disco, bajo el tiempo grande
	c.pname = HUI:CreateText(mid, 10, C.dim, true)
	c.pname:SetWordWrap(false)
	c.pname:SetJustifyH("CENTER")
	c.pname:Hide()
	c.kick = HUI:CreateText(top, 11, { KICK_COL[1], KICK_COL[2], KICK_COL[3], 1 }, true)
	c.kick:Hide()
	c.lb = FaceBadge(c, TH_CRIT)
	c.lb.cap:SetText(L["sobre ti"])
	c.rb = FaceBadge(c, PET_COL)
	c.pips = {}
	c.st = {}
	self:CircleLayout(c, CircleS())
	return c
end

-- Medidas proporcionales al tamaño del aro (S = diámetro)
function UF:CircleLayout(c, S)
	c.S = S
	c:SetSize(S, S)
	c.halo:SetSize(S + 12, S + 12)
	c.track:SetSize(S, S)
	if c.track2 then
		c.track2:SetSize(S * UF.POP_FR[2], S * UF.POP_FR[2])
		c.track3:SetSize(S * UF.POP_FR[3], S * UF.POP_FR[3])
	end
	local thS = math.floor(S * 0.855)
	c.thTrack:SetSize(thS, thS)
	local disc = math.floor(S * (c.pop and 0.84 or 0.61))
	c.disc:SetSize(disc, disc)
	c.edge:SetSize(disc, disc)
	local function Sz(cd, f)
		local v = math.floor(S * f)
		cd:SetSize(v, v)
	end
	Sz(c.gcd, 1) Sz(c.arc, 1) Sz(c.tarc, 0.70) Sz(c.tlock, 0.70)
	for _, r in ipairs({ c.sGcd, c.sArc, c.sTh, c.sPet, c.sT }) do LayoutSegRing(c, r, S) end
	-- agua y tinta (solo el círculo en vivo): ensō, punta y carril que se traza
	if c.sTrack then
		LayoutSegRing(c, c.sTrack, S)
		if c.enso then c.enso:SetSize(S, S) end
		local tip = math.floor(S * 0.12 + 0.5)
		c.tip:SetSize(tip, tip)
		-- radio del trazo del lanzamiento: el del aro en ring.tga (0.961) por
		-- el tamaño medio de sus capas
		local fr, sum = c.sArc.fracs, 0
		for _, v in ipairs(fr) do sum = sum + v end
		c.tipR = S / 2 * Ink.RING_R * sum / #fr
		c.tipF = nil
	end
	-- Una sola columna dentro del disco (2026-12-22): rótulo arriba, icono
	-- al centro y el valor abajo, con aire entre ellos (antes el tiempo
	-- pisaba el icono y el rótulo lo rozaba)
	c.glyph:SetSize(math.floor(S * 0.2), math.floor(S * 0.2))
	c.mark:SetSize(math.floor(S * 0.2), math.floor(S * 0.2))
	c.big:ClearAllPoints()
	c.big:SetPoint("CENTER", 0, 0)
	c.tgt:ClearAllPoints()
	c.tgt:SetPoint("CENTER", 0, math.floor(S * 0.19))
	c.time:ClearAllPoints()
	c.time:SetPoint("CENTER", 0, -math.floor(S * 0.19))
	c.label:ClearAllPoints()
	c.label:SetPoint("TOP", c, "BOTTOM", 0, -4)
	c.pname:ClearAllPoints()
	c.pname:SetPoint("CENTER", 0, -math.floor(S * 0.18))
	c.pname:SetWidth(math.floor(S * 0.62))
	c.kick:ClearAllPoints()
	c.kick:SetPoint("BOTTOM", c, "TOP", 0, 14)
	c.lb:ClearAllPoints()
	c.lb:SetPoint("CENTER", c, "CENTER", -(S / 2 + 24), 0)
	c.rb:ClearAllPoints()
	c.rb:SetPoint("CENTER", c, "CENTER", S / 2 + 24, 0)
end

local function Glyph(c, file, col)
	c.icon:Hide()
	c.glyph:SetTexture(file)
	c.glyph:SetVertexColor(col[1], col[2], col[3], col[4] or 1)
	c.glyph:Show()
end
-- big = icono grande (en reposo); si no, chico para dejar sitio a los textos
local function Icon(c, tex, desat, big)
	c.glyph:Hide()
	local s = math.floor((c.S or 140) * (big and 0.40 or 0.24))
	c.icon:SetSize(s, s)
	if c.unmasked then c.icon:AddMaskTexture(c.iconMask) c.unmasked = nil end
	c.icon:SetTexture(tex)
	-- fuera el marco pintado de los iconos de Blizzard (y un poco de zoom
	-- para que el círculo no corte esquinas oscuras)
	c.icon:SetTexCoord(0.1, 0.9, 0.1, 0.9)
	c.icon:SetDesaturated(desat and true or false)
	c.icon:SetAlpha(desat and 0.6 or 1)
	c.icon:Show()
end

-- POP lanzando (diseño ANILLO): sin icono, el tiempo grande al centro y el
-- nombre debajo, dentro del disco. name = nil: todo a su sitio normal.
function UF.PopCast(c, name)
	if not c.pop then return false end
	local S = c.S or 140
	c.time:ClearAllPoints()
	if name then
		c.icon:Hide()
		c.glyph:Hide()
		-- 2026-12-23: letra más grande (tiempo 0.16 → 0.20 S, nombre 10 → 0.085 S)
		HUI:SetFont(c.time, math.floor(S * 0.20), true)
		c.time:SetPoint("CENTER", 0, math.floor(S * 0.03))
		HUI:SetFont(c.pname, math.max(10, math.floor(S * 0.085)), true)
		c.pname:SetText(name)
		c.pname:Show()
	else
		HUI:SetFont(c.time, 12, true)
		c.time:SetPoint("CENTER", 0, -math.floor(S * 0.19))
		c.pname:SetText("")
		c.pname:Hide()
	end
	return true
end

-- En reposo: icono de clase del estilo elegido en HUB-1 > CIRCLE (COMO STYLE =
-- el de HUB-1 > STYLE > ICONOS DE CLASE). Los paquetes de otros addons traen
-- su propia silueta: van sin la máscara redonda y un poco más grandes.
local function CirclePack()
	local id = CC().iconPack
	if id and id ~= "STYLE" then
		for _, p in ipairs(HUI:IconPacks()) do if p.id == id then return p end end
	end
	return HUI:IconPack()
end
function UF.IdleMul()
	return math.max(0.5, math.min(1.5, (tonumber(CC().iconSize) or 100) / 100))
end
local function ClassIconC(c)
	local class = HUI:UnitClassToken("player")
	if not class then return false end
	local pk = CirclePack()
	if not HUI:CustomClassIcon(c.icon, class, "player", true, pk) then return false end
	c.glyph:Hide()
	local own = pk.group ~= nil
	if own and not c.unmasked then c.icon:RemoveMaskTexture(c.iconMask) c.unmasked = true
	elseif not own and c.unmasked then c.icon:AddMaskTexture(c.iconMask) c.unmasked = nil end
	local s = math.floor((c.S or 140) * (own and 0.50 or 0.40) * UF.IdleMul())
	c.icon:SetSize(s, s)
	c.icon:SetDesaturated(false)
	c.icon:SetAlpha(1)
	c.icon:Show()
	return true
end
local function IdleIcon(c)
	-- 2026-12-23: NADA = sin icono en reposo; TAMAÑO DEL ICONO (50-150 %)
	if CC().idleIcon == "NONE" then
		c.icon:Hide()
		c.glyph:Hide()
		c.label:SetText("")
		return
	end
	local icon = SpecIcon()
	if CC().idleIcon == "SPEC" or not ClassIconC(c) then
		if icon then
			Icon(c, icon, false, true)
			local s = math.floor((c.S or 140) * 0.40 * UF.IdleMul())
			c.icon:SetSize(s, s)
		else Glyph(c, HUI:IconPath("user"), { 1, 1, 1 }) end
	end
	-- (sin el nombre de la clase / spec debajo: 2026-12-22)
	c.label:SetText("")
end
UF.CircleIdleIcon = IdleIcon

-- Puntos del recurso de clase (y del vigor montado) arriba del aro
local function Pip(c, i)
	local p = c.pips[i]
	if p then return p end
	p = CreateFrame("StatusBar", nil, c.top)
	p:SetSize(8, 8)
	p:SetStatusBarTexture(MDISC)
	local bg = p:CreateTexture(nil, "BACKGROUND")
	bg:SetTexture(MDISC)
	bg:SetPoint("TOPLEFT", -1, 1)
	bg:SetPoint("BOTTOMRIGHT", 1, -1)
	bg:SetVertexColor(0, 0, 0, 0.85)
	p.bg = bg
	-- gota: el relleno cae a su sitio (15 px desde arriba) mientras crece
	local fill = p:GetStatusBarTexture()
	local g = fill:CreateAnimationGroup()
	local up = g:CreateAnimation("Translation")
	up:SetOffset(0, 15) up:SetDuration(0) up:SetOrder(1)
	local down = g:CreateAnimation("Translation")
	down:SetOffset(0, -15) down:SetDuration(0.45) down:SetOrder(2) down:SetSmoothing("OUT")
	local grow = g:CreateAnimation("Scale")
	grow:SetDuration(0.45) grow:SetOrder(2) grow:SetSmoothing("OUT")
	if grow.SetScaleFrom then grow:SetScaleFrom(0.3, 0.3) grow:SetScaleTo(1, 1)
	elseif grow.SetFromScale then grow:SetFromScale(0.3, 0.3) grow:SetToScale(1, 1)
	else grow:SetDuration(0) end
	p.drop = g
	c.pips[i] = p
	return p
end
-- val legible y el mismo número de puntos que la vez anterior: los que
-- pasan de apagado a encendido caen (GOTAS DE RECURSO). Secreto: sin gota,
-- y la vez siguiente tampoco (no hay con qué comparar).
local function PaintPips(c, n, val, col, span)
	n = math.min(n or 0, 10)
	local R = (c.S or 140) / 2 + 8
	span = span or math.min(150, 18 * math.max(n - 1, 1))
	local readable = not IsSecretC(val)
	if readable then val = val or 0 end
	local prev = c.pipN == n and c.pipVal or nil
	c.pipN, c.pipVal = n, readable and val or nil
	local drops = readable and prev and val > prev and HUI:Anim("drops")
	for i = 1, n do
		local p = Pip(c, i)
		local ang = math.rad(90 + span / 2 - (n > 1 and span * (i - 1) / (n - 1) or span / 2))
		p:ClearAllPoints()
		p:SetPoint("CENTER", c, "CENTER", R * math.cos(ang), R * math.sin(ang))
		p:SetStatusBarColor(col[1], col[2], col[3], 1)
		p:SetMinMaxValues(i - 1, i)
		p:SetValue(val or 0)
		p:Show()
		if drops and i > prev and i <= val then
			p.drop:Stop()
			p.drop:Play()
		end
	end
	for i = n + 1, #c.pips do c.pips[i]:Hide() end
end

---------------------------------------------------------------------------
-- Datos: amenaza, vida, insignias y avisos. d = lo que se pinta:
--   thF/thCol/thDim · petF · big/bigCol/bigSmall · tgt o tgtUnit · below/
--   belowCol · above/aboveCol · left · right o petUnit + rcap · halo · warn
---------------------------------------------------------------------------
function UF:CirclePaint(c, d, mode)
	local cfg = CC()
	local combat = mode == "combat"
	-- (thF siempre es un número legible: CircleThreat descarta los secretos;
	-- mientras se traza el aro, CircleArcs lo sigue pintando con su fracción)
	local st = c.st
	st.thF, st.thCol, st.thA = cfg.threat and d.thF or nil, d.thCol, d.thDim and 0.5 or 1
	local thF = st.thF
	if thF and st.drawT and not c.pop then thF = thF * UF.DrawEase(st, GetTime()) end
	SetSegRing(c.sTh, thF, st.thCol, st.thA)
	c.thTrack:SetShown((cfg.threat and d.inCombat) and true or false)
	SetSegRing(c.sPet, cfg.threat and cfg.pet and d.petF, PET_COL)
	-- centro: % de amenaza (en combate, sin otra cosa que mostrar)
	local big = combat and cfg.center and cfg.threat and d.big
	if big then
		HUI:SetFont(c.big, d.bigSmall and 15 or 20, true)
		c.big:SetText(big)
		local bc = d.bigCol or C.text
		c.big:SetTextColor(bc[1], bc[2], bc[3], 1)
		c.icon:Hide()
		c.glyph:Hide()
	elseif combat then
		c.glyph:Show()
	end
	c.big:SetShown(big and true or false)
	-- arriba del centro: vida del objetivo
	local tgt = cfg.targetHP and (combat or mode == "cast" or mode == "channel" or mode == "target" or mode == "low")
	if tgt and d.tgtUnit then
		tgt = SetPct(c.tgt, L["OBJ"] .. " %.0f%%", d.tgtUnit)
	elseif tgt and d.tgt then
		c.tgt:SetText(d.tgt)
	elseif mode == "mount" and (c.st.speed or 0) > 0 then
		-- montado: el valor de abajo es la velocidad; arriba, su rótulo
		c.tgt:SetText(L["VELOCIDAD"])
		tgt = true
	else
		tgt = false
	end
	c.tgt:SetShown(tgt and true or false)
	-- debajo: quién tiene el aggro (los otros estados usan esa línea)
	if combat then
		if cfg.below and cfg.threat and d.below then
			c.label:SetText(d.below)
			local bc = d.belowCol or C.text
			c.label:SetTextColor(bc[1], bc[2], bc[3], 1)
		else
			c.label:SetText("")
		end
	end
	-- arriba, fuera: aviso de amenaza (¡CORTAR! manda)
	if mode ~= "target" then
		if cfg.threat and d.above then
			c.kick:SetText(d.above)
			local ac = d.aboveCol or TH_CRIT
			c.kick:SetTextColor(ac[1], ac[2], ac[3], 1)
			c.kick:SetAlpha(1)
			c.kick:Show()
		else
			c.kick:Hide()
		end
	end
	-- insignias: enemigos sobre ti · vida de la mascota
	if cfg.enemies and d.left and d.left > 0 then
		c.lb.num:SetText(d.left)
		c.lb:Show()
	else
		c.lb:Hide()
	end
	local r = cfg.petHP and mode ~= "mount" and (d.petUnit or d.right) and true or false
	if r then
		if d.petUnit then r = SetPct(c.rb.num, "%.0f", d.petUnit) else c.rb.num:SetText(d.right) end
		c.rb.cap:SetText(d.rcap or "")
	end
	c.rb:SetShown(r and true or false)
	c.st.thHalo = (cfg.halo and cfg.threat and d.halo) or nil
end

-- ¿Eres tanque? (HUB-1: AUTO = rol del grupo o de la especialización)
local function IAmTank()
	local m = CC().tank
	if m == "YES" then return true elseif m == "NO" then return false end
	if UnitGroupRolesAssigned then
		local ok, r = pcall(UnitGroupRolesAssigned, "player")
		if ok and r == "TANK" then return true end
	end
	local GetSpec = (C_SpecializationInfo and C_SpecializationInfo.GetSpecialization) or GetSpecialization
	if GetSpec and GetSpecializationRole then
		local ok, role = pcall(function() return GetSpecializationRole(GetSpec()) end)
		if ok and role == "TANK" then return true end
	end
	return false
end

local function ThreatUnits()
	local out = { "player", "pet" }
	if IsInRaid() then
		for i = 1, GetNumGroupMembers() do out[#out + 1] = "raid" .. i out[#out + 1] = "raidpet" .. i end
	else
		for i = 1, GetNumSubgroupMembers() do out[#out + 1] = "party" .. i out[#out + 1] = "partypet" .. i end
	end
	return out
end

-- Amenaza sobre tu objetivo. Solo, sin mascota, no hay a quién quitarle
-- el aggro: nada. Con valores secretos (Retail), solo el estado.
function UF:CircleThreat()
	local mob = "target"
	if not (UnitExists(mob) and SafeBool(UnitCanAttack, "player", mob) and SafeBool(UnitAffectingCombat, mob)) then return end
	if not IsInGroup() and not UnitExists("pet") then return end
	local t = { tank = IAmTank() }
	local n = UnitName(mob)
	t.mobName = Readable(n) and n or L["OBJETIVO"]
	local ok, tanking, status, scaled = pcall(UnitDetailedThreatSituation, "player", mob)
	if not ok then return end
	if IsSecretC(tanking) or IsSecretC(status) or IsSecretC(scaled) then
		local ok2, s = pcall(UnitThreatSituation, "player", mob)
		if ok2 and Readable(s) then
			t.coarse, t.status = true, s
			return t
		end
		return
	end
	t.me, t.meTank = scaled or 0, tanking and true or false
	for _, u in ipairs(ThreatUnits()) do
		local own = u == "player" or u == "pet"
		if UnitExists(u) and (own or not (SafeBool(UnitIsUnit, u, "player") or SafeBool(UnitIsUnit, u, "pet"))) then
			local okU, tk, _, sc = pcall(UnitDetailedThreatSituation, u, mob)
			if okU and not IsSecretC(tk) and not IsSecretC(sc) and sc then
				if u == "pet" then t.pet, t.petTank = sc, tk and true or false end
				if tk and not t.tankName then
					local tn = UnitName(u)
					t.tankName, t.tankUnit = Readable(tn) and tn or "?", u
				end
				if u ~= "player" and (not t.secondPct or sc > t.secondPct) then
					local sn = UnitName(u)
					t.second, t.secondPct = Readable(sn) and sn or "?", sc
				end
			end
		end
	end
	return t
end

-- Amenaza → lo que se pinta (también la vista previa de HUB-1)
function UF:CircleThreatView(t, d)
	local warnAt = CC().warnAt or 90
	if t.coarse then
		local s = t.status or 0
		if s >= 2 then
			d.thF = 1
			d.thCol = t.tank and TH_TANK or TH_AGGRO
			d.big, d.bigSmall, d.bigCol = t.tank and L["TANQUE"] or L["AGGRO"], true, d.thCol
			if not t.tank then d.above, d.aboveCol, d.halo = L["TE ATACA"], TH_AGGRO, { col = TH_AGGRO } end
		elseif s == 1 then
			d.thF, d.thCol = 0.95, TH_CRIT
			d.above, d.aboveCol, d.warn = L["¡BAJA AMENAZA!"], TH_CRIT, true
			d.halo = { col = TH_CRIT, pulse = true }
		end
		return
	end
	local me = math.max(0, t.me or 0)
	if t.meTank then
		d.thF = 1
		if t.tank then
			d.thCol, d.big = TH_TANK, L["TANQUE"]
			if t.second and t.secondPct then
				d.below = string.format(L["2º %s · %d%%"], t.second, math.floor(t.secondPct + 0.5))
				d.belowCol = t.secondPct >= warnAt and TH_CRIT or nil
			end
		else
			d.thCol, d.big = TH_AGGRO, L["AGGRO"]
			d.above, d.aboveCol = L["TE ATACA"], TH_AGGRO
			d.below, d.belowCol = string.format(L["%s va por ti"], t.mobName or L["OBJETIVO"]), TH_AGGRO
			d.halo = { col = TH_AGGRO }
		end
		d.bigSmall, d.bigCol = true, d.thCol
	else
		d.thF = me / 100
		d.thCol = (me >= warnAt and TH_CRIT) or (me >= 70 and TH_HIGH) or TH_SAFE
		d.big, d.bigCol = string.format("%d%%", math.floor(me + 0.5)), d.thCol
		if me >= warnAt then
			d.above, d.aboveCol, d.warn = L["¡BAJA AMENAZA!"], TH_CRIT, true
			d.halo = { col = TH_CRIT, pulse = true }
		end
		if t.tankName then
			if t.tankUnit == "pet" then
				d.below = string.format(L["%s tanquea · tú %d%%"], t.tankName, math.floor(me + 0.5))
			elseif me >= warnAt then
				d.below = string.format(L["%s · te falta %d%%"], t.tankName, math.max(0, math.floor(100 - me + 0.5)))
				d.belowCol = TH_CRIT
			else
				d.below = string.format(L["%s tanquea · margen %d%%"], t.tankName, math.floor(100 - me + 0.5))
			end
		end
	end
	if t.pet then d.petF = t.petTank and 1 or (t.pet / 100) end
end

-- Enemigos que te están pegando (placas con amenaza tuya de tanque)
local function EnemiesOnMe()
	if not (C_NamePlate and C_NamePlate.GetNamePlates) then return 0 end
	local n = 0
	local ok, plates = pcall(C_NamePlate.GetNamePlates)
	if not ok or type(plates) ~= "table" then return 0 end
	for _, p in ipairs(plates) do
		local u = p.namePlateUnitToken or (p.UnitFrame and p.UnitFrame.unit)
		if u then
			local okS, s = pcall(UnitThreatSituation, "player", u)
			if okS and Readable(s) and s >= 2 then n = n + 1 end
		end
	end
	return n
end

-- Cada 0,2 s (y al cambiar de estado): datos del juego → cara
function UF:CircleData()
	local c = self.circle
	if not c then return end
	local st = c.st
	local cfg = CC()
	local d = { inCombat = InCombatLockdown() or SafeBool(UnitAffectingCombat, "player") }
	if UnitExists("target") then d.tgtUnit = "target" end
	if UnitExists("pet") then
		d.petUnit = "pet"
		local n = UnitName("pet")
		d.rcap = Readable(n) and n or L["MASCOTA"]
	end
	if d.inCombat then
		if cfg.enemies then d.left = EnemiesOnMe() end
		local t = cfg.threat and self:CircleThreat()
		if t then self:CircleThreatView(t, d) end
	end
	local warn = d.warn and true or false
	if warn and not st.warned and cfg.sound then HUI:Sound("alert") end
	st.warned = warn
	st.lastD = d
	self:CirclePaint(c, d, st.mode)
end

---------------------------------------------------------------------------
-- Agua y tinta en el círculo (HUB-1 > STYLE > ANIMACIONES)
--   ensō ......... ZEN en reposo: aro de pincel que gira (32 s) en lugar del
--                  aro guía · PINCELADA
--   trazado ...... al entrar en combate el carril (y en ZEN el aro de
--                  amenaza) se dibuja de 0 a lleno en 0,6 s · PINCELADA
--   punta ........ gota en la punta del lanzamiento propio · PUNTA DE PINCEL
--   fundido/onda . el centro al cambiar de modo; un aro al recibir daño ·
--                  FUNDIDOS
--   gotas ........ los puntos que se llenan caen (PaintPips) · GOTAS
-- Todo se crea aquí una vez; con su interruptor apagado no hay nada visible
-- ni animándose.
---------------------------------------------------------------------------
Ink.DRAW_T = 0.6
-- 0 → 1 en Ink.DRAW_T s desde st.drawT, con salida suave: 1 - (1 - x)^3
function UF.DrawEase(st, now)
	local t0 = st.drawT
	if not t0 then return 1 end
	local x = (now - t0) / Ink.DRAW_T
	if x >= 1 then return 1 end
	if x <= 0 then return 0 end
	x = 1 - x
	return 1 - x * x * x
end

-- El aro guía se ve salvo mientras lo sustituyen el ensō o el trazado
function Ink.TrackVis(c)
	local on = not (c.st.drawT or c.ensoOn)
	c.track:SetShown(on)
	if c.track2 then
		c.track2:SetShown(on)
		c.track3:SetShown(on)
	end
end

function Ink.EndDraw(c)
	local st = c.st
	st.drawT = nil
	SetSegRing(c.sTrack, 0)
	Ink.TrackVis(c)
	SetSegRing(c.sTh, st.thF, st.thCol, st.thA)
end

-- Ensō: solo ZEN y en reposo. Se aplica al cambiar (no cada evento);
-- force = ajustes cambiados (intensidad)
function Ink.EnsoSync(c, force)
	local e = c.enso
	if not e then return end
	local want = (c.st.mode == "idle" and HUI:Anim("brush")) and true or false
	if want == (c.ensoOn or false) and not force then return end
	c.ensoOn = want or nil
	if want then
		e:SetVertexColor(1, 1, 1, HUI:AnimLevel().surf)
		e:Show()
		if not e.spin:IsPlaying() then e.spin:Play() end
	else
		e.spin:Stop()
		e:Hide()
	end
	Ink.TrackVis(c)
end

-- Gota en la punta del lanzamiento (f legible: solo con tiempos legibles)
function Ink.TipAt(c, f, col)
	local tip = c.tip
	if not (f > 0.002 and f < 0.998 and HUI:Anim("tip")) then
		if c.tipOn then tip:Hide() c.tipOn = nil end
		return
	end
	if c.tipF ~= f then
		c.tipF = f
		local a, R = f * 2 * math.pi, c.tipR
		tip:ClearAllPoints()
		tip:SetPoint("CENTER", c, "CENTER", R * math.sin(a), R * math.cos(a))
	end
	if c.tipCol ~= col then
		c.tipCol = col
		tip:SetVertexColor(col[1], col[2], col[3], 1)
	end
	if not c.tipOn then tip:Show() c.tipOn = true end
end

function UF:CircleInk(c)
	local A = HUI.media.agua
	-- carril que se traza: las capas del aro guía (POP: las tres del ANILLO)
	c.trackCol, c.trackA = { 1, 1, 1 }, 0.16
	c.sTrack = NewSegRing(c, c.pop and UF.POP_FR or { 1 }, 1, "BACKGROUND")
	UF.CTrack(c, 1, 1, 1, 0.16)
	if not c.pop then
		local e = c:CreateTexture(nil, "BACKGROUND", nil, 1)
		e:SetTexture(A.enso)
		e:SetPoint("CENTER")
		e:Hide()
		local spin = e:CreateAnimationGroup()
		spin:SetLooping("REPEAT")
		local rot = spin:CreateAnimation("Rotation")
		rot:SetDegrees(-360) -- en el sentido del reloj
		rot:SetDuration(32)
		e.spin = spin
		c.enso = e
	end
	-- encima de los arcos (nivel 2 del Cooldown del lanzamiento) y bajo el centro
	local tipF = CreateFrame("Frame", nil, c)
	tipF:SetAllPoints()
	tipF:SetFrameLevel(c:GetFrameLevel() + 7)
	c.tip = tipF:CreateTexture(nil, "OVERLAY")
	c.tip:SetTexture(A.drop)
	c.tip:SetPoint("CENTER")
	c.tip:Hide()
	HUI:MakeRipple(c)
	HUI:MakeFade(c.mid)
	self:CircleLayout(c, c.S or CircleS())
	-- onda al recibir daño: UNIT_COMBAT del jugador, si el cliente lo da. La
	-- cifra no se lee nunca; la acción, solo si es legible (secreta: onda igual)
	if not (C_EventUtils and C_EventUtils.IsEventValid) or C_EventUtils.IsEventValid("UNIT_COMBAT") then
		pcall(c.RegisterUnitEvent, c, "UNIT_COMBAT", "player")
	end
	c:SetScript("OnEvent", function(_, event, _, action)
		if event ~= "UNIT_COMBAT" then return end
		if not IsSecretC(action) and action ~= "WOUND" then return end
		if not UF.RippleDue(c, GetTime()) then return end
		HUI:PlayRipple(c, c.S or 140)
	end)
	HUI:OnAnimChanged(function()
		Ink.EnsoSync(c, true)
		if c.st.drawT and not HUI:Anim("brush") then Ink.EndDraw(c) end
		if c.tipOn and not HUI:Anim("tip") then c.tip:Hide() c.tipOn = nil end
		-- gotas a medio caer: se paran con su interruptor (o el general)
		if not HUI:Anim("drops") then
			for _, p in ipairs(c.pips) do p.drop:Stop() end
		end
	end)
end

-- Onda al recibir daño: como mucho una cada 1,5 s (no distrae en combate).
-- (sin locales nuevos a nivel de archivo: el archivo va al límite de 200)
function UF.RippleDue(c, now)
	if c.rippleAt and now - c.rippleAt < 1.5 then return false end
	c.rippleAt = now
	return true
end

-- Fundido del centro al cambiar de modo: al entrar en combate y entre
-- reposo / descanso / montura y combate, sí; entre modos de combate
-- (lanzar, canalizar, objetivo, interrumpido, vida baja) con el combate en
-- marcha, no (distrae)
UF.FIGHT_MODES = { combat = true, cast = true, channel = true, target = true, fail = true, low = true }
function UF.CircleFades(was, mode, fight, wasFight)
	if not was or was == mode then return false end
	local fm = UF.FIGHT_MODES
	if fight and wasFight and fm[was] and fm[mode] then return false end
	return true
end

---------------------------------------------------------------------------
-- El círculo en vivo
---------------------------------------------------------------------------
function UF:CreateCircle()
	local g = self.group
	local c = self:CircleFace(g, g:GetFrameLevel() + 8, "Enso_Circle")
	c:SetPoint("CENTER", g, "TOP", 0, LINE_Y or -31)
	self.circle = c
	self:CircleInk(c)

	local ev = CreateFrame("Frame")
	for e in pairs(HUI.CAST_EVENTS) do
		if not C_EventUtils or C_EventUtils.IsEventValid(e) then ev:RegisterUnitEvent(e, "player", "target") end
	end
	ev:RegisterUnitEvent("UNIT_HEALTH", "player")
	ev:RegisterUnitEvent("UNIT_MAXHEALTH", "player")
	for _, e in ipairs({ "UNIT_POWER_FREQUENT", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER" }) do ev:RegisterUnitEvent(e, "player") end
	HUI:SafeRegister(ev, "PLAYER_ENTERING_WORLD", "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_DISABLED",
		"PLAYER_REGEN_ENABLED", "PLAYER_UPDATE_RESTING", "PLAYER_MOUNT_DISPLAY_CHANGED", "SPELL_UPDATE_COOLDOWN",
		"PLAYER_SPECIALIZATION_CHANGED", "RUNE_POWER_UPDATE", "UPDATE_SHAPESHIFT_FORM", "UPDATE_PENDING_MAIL",
		"MAIL_INBOX_UPDATE", "MAIL_CLOSED")
	ev:SetScript("OnEvent", function(_, event, unit)
		local what = HUI.CAST_EVENTS[event]
		if what then
			if unit == "player" then
				if what == "refresh" then UF:CircleCast()
				elseif what == "interrupted" then
					c.st.casting = nil
					c.st.failUntil = GetTime() + 0.6
					c.arc:Hide()
				elseif what == "done" or (what == "failed" and c.st.casting) then
					c.st.casting = nil
					c.arc:Hide()
				end
			elseif unit == "target" then
				UF:CircleTargetCast()
			end
		elseif event == "PLAYER_TARGET_CHANGED" then
			UF:CircleTargetCast()
			UF:CircleData()
		elseif event == "PLAYER_REGEN_DISABLED" then
			c.st.combatStart = GetTime()
		elseif event == "SPELL_UPDATE_COOLDOWN" then
			UF:CircleGCD()
		elseif event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_SPECIALIZATION_CHANGED"
			or event:find("POWER") or event == "RUNE_POWER_UPDATE" or event == "UPDATE_SHAPESHIFT_FORM" then
			UF:CirclePips()
			if event == "PLAYER_ENTERING_WORLD" then UF:CircleCast() UF:CircleTargetCast() end
		end
		UF:CircleUpdate()
	end)
	local acc = 0
	c:SetScript("OnUpdate", function(_, el)
		UF:CircleArcs()
		acc = acc + el
		if acc < 0.05 then return end
		acc = 0
		UF:CircleTick()
	end)
	self:CirclePips()
	self:CircleUpdate()
end

-- Cada fotograma: lanzamiento (se llena; canalizar se vacía), lanzamiento
-- del objetivo (naranja / gris si no se corta) y GCD en combate
local function Frac(now, a, b, drain)
	local f = (now - a) / math.max(0.01, b - a)
	if drain then f = 1 - f end
	return math.max(0, math.min(1, f))
end
function UF:CircleArcs()
	local c = self.circle
	local st = c.st
	local now = GetTime()
	if st.casting and st.segCast then
		local f, col = Frac(now, st.cs, st.ce, st.channel), st.channel and CHAN_COL or UF.CastCol(c)
		SetSegRing(c.sArc, f, col)
		Ink.TipAt(c, f, col)
	else
		SetSegRing(c.sArc, 0)
		if c.tipOn then c.tip:Hide() c.tipOn = nil end
	end
	-- trazado al entrar en combate (fracciones legibles: el carril es fijo y
	-- la amenaza no se pinta con secretos)
	if st.drawT then
		local e = UF.DrawEase(st, now)
		if e >= 1 then Ink.EndDraw(c)
		else
			SetSegRing(c.sTrack, e, c.trackCol, c.trackA)
			if not c.pop then SetSegRing(c.sTh, st.thF and st.thF * e, st.thCol, st.thA) end
		end
	end
	if st.tcast and st.tSeg then
		SetSegRing(c.sT, Frac(now, st.ts, st.te, st.tchan), st.tGrey and GREY_C or KICK_COL)
	else
		SetSegRing(c.sT, 0)
	end
	if st.gcdS and st.mode == "combat" and not st.casting and CC().gcd and now < st.gcdS + st.gcdD then
		SetSegRing(c.sGcd, Frac(now, st.gcdS, st.gcdS + st.gcdD), WHITE_C, 0.55)
	else
		SetSegRing(c.sGcd, 0)
	end
end

-- Tamaño o piezas cambiados en HUB-1: al momento
function UF:CircleApply()
	-- PUNTOS DE CLASE apagados / encendidos: RECURSO DE CLASE = CÍRCULO pasa a
	-- Player o vuelve (RECURSOS)
	if HUI.RS and HUI.RS.Refresh then HUI.RS:Refresh() end
	local c = self.circle
	if c then
		self:CircleLayout(c, CircleS())
		self:CirclePips()
		self:CircleTargetCast()
		c.st.mode = nil
		self:CircleUpdate()
	end
	if self.group and not InCombatLockdown() then self.group:SetWidth(GroupW()) end
end

-- Lanzamiento del jugador (lanzar o canalizar)
function UF:CircleCast()
	local c = self.circle
	if not c then return end
	local st = c.st
	local name, display, tex, startMs, endMs = UnitCastingInfo("player")
	local channel = false
	if not (IsSecretC(name) or name ~= nil) then
		local empowered
		name, display, tex, startMs, endMs, _, _, _, empowered = UnitChannelInfo("player")
		channel = not empowered
		if not (IsSecretC(name) or name ~= nil) then
			st.casting = nil
			c.arc:Hide()
			return
		end
	end
	st.casting, st.channel, st.failUntil = true, channel, nil
	st.name = (IsSecretC(display) or display ~= nil) and display or name
	st.tex, st.endMs = tex, endMs
	-- tiempos legibles: el aro de segmentos (CircleArcs); si no, el Cooldown
	if Readable(startMs) and Readable(endMs) and endMs > startMs then
		st.cs, st.ce, st.segCast = startMs / 1000, endMs / 1000, true
		c.arc:Hide()
		return
	end
	st.segCast = nil
	local col = channel and CHAN_COL or UF.CastCol(c)
	c.arc:SetSwipeColor(col[1], col[2], col[3], 1)
	c.arc:SetReverse(not channel) -- lanzar: el aro se llena · canalizar: se vacía
	st.dur = nil
	local dur
	if channel then dur = UnitChannelDuration and UnitChannelDuration("player")
	else dur = UnitCastingDuration and UnitCastingDuration("player") end
	if not dur and UnitEmpoweredChannelDuration then dur = UnitEmpoweredChannelDuration("player", true) end
	if dur and c.arc.SetCooldownFromDurationObject and pcall(c.arc.SetCooldownFromDurationObject, c.arc, dur) then
		st.dur = dur
	elseif not IsSecretC(startMs) and startMs and endMs then
		c.arc:SetCooldown(startMs / 1000, (endMs - startMs) / 1000)
	end
	c.arc:Show()
end

-- Lanzamiento del objetivo: aro interior (naranja = se puede cortar)
function UF:CircleTargetCast()
	local c = self.circle
	if not c then return end
	local st = c.st
	local u = "target"
	if not CC().tcast or not UnitExists(u) or SafeBool(UnitIsFriend, "player", u) then
		st.tcast = nil
		c.tarc:Hide() c.tlock:Hide()
		return
	end
	local name, _, tex, startMs, endMs, _, _, notInt = UnitCastingInfo(u)
	local channel = false
	if not (IsSecretC(name) or name ~= nil) then
		name, _, tex, startMs, endMs, _, notInt = UnitChannelInfo(u)
		channel = true
		if not (IsSecretC(name) or name ~= nil) then
			st.tcast = nil
			c.tarc:Hide() c.tlock:Hide()
			return
		end
	end
	st.tcast, st.ttex, st.tnotInt = true, tex, notInt
	if Readable(startMs) and Readable(endMs) and endMs > startMs then
		st.ts, st.te, st.tchan, st.tSeg = startMs / 1000, endMs / 1000, channel, true
		st.tGrey = Readable(notInt) and notInt or false
		c.tarc:Hide() c.tlock:Hide()
		return
	end
	st.tSeg = nil
	local dur
	if channel then dur = UnitChannelDuration and UnitChannelDuration(u)
	else dur = UnitCastingDuration and UnitCastingDuration(u) end
	for _, cd in ipairs({ c.tarc, c.tlock }) do
		if cd.Resume then pcall(cd.Resume, cd) end
		cd:SetReverse(not channel)
		if not (dur and cd.SetCooldownFromDurationObject and pcall(cd.SetCooldownFromDurationObject, cd, dur))
			and not IsSecretC(startMs) and startMs and endMs then
			cd:SetCooldown(startMs / 1000, (endMs - startMs) / 1000)
		end
		cd:Show()
	end
	-- gris encima si NO se puede cortar (el dato puede ser secreto)
	AlphaIfC(c.tlock, notInt, 1, 0)
end

-- Barrido del GCD (en combate, sin lanzar)
function UF:CircleGCD()
	local c = self.circle
	if not c then return end
	local cd = c.gcd
	if C_Spell and C_Spell.GetSpellCooldown then
		local ok, info = pcall(C_Spell.GetSpellCooldown, 61304)
		if ok and info and Readable(info.startTime) and Readable(info.duration) then
			if info.duration > 0 then c.st.gcdS, c.st.gcdD = info.startTime, info.duration end
			cd:Hide()
			return
		end
	end
	if C_Spell and C_Spell.GetSpellCooldownDuration and cd.SetCooldownFromDurationObject then
		local ok, d = pcall(C_Spell.GetSpellCooldownDuration, 61304)
		if ok and d and pcall(cd.SetCooldownFromDurationObject, cd, d) then return end
	end
	if C_Spell and C_Spell.GetSpellCooldown then
		local ok, info = pcall(C_Spell.GetSpellCooldown, 61304)
		if ok and info and not IsSecretC(info.startTime) and info.startTime and info.duration then
			cd:SetCooldown(info.startTime, info.duration)
		end
	end
end

function UF:CirclePips()
	local c = self.circle
	if not c then return end
	if c.st.mode == "mount" then return end -- montado: el vigor (CircleTick)
	if not CC().pips then return PaintPips(c, 0) end
	-- ZEN / POP: solo con RECURSO DE CLASE = CIRCLE (RECURSOS)
	local site = ResSite("class")
	if site and site ~= "CIRCLE" then return PaintPips(c, 0) end
	local kind, ptype, max, classic = UF.ClassResource()
	if kind == "RUNES" then
		local ready = 0
		for i = 1, 6 do
			local ok, _, _, r = pcall(GetRuneCooldown, i)
			if ok and r then ready = ready + 1 end
		end
		return PaintPips(c, 6, ready, { 0.85, 0.25, 0.25 })
	end
	-- (el círculo no sigue el combo clásico de Forever: el máximo y el valor
	-- son los del jugador; con máximo secreto, sin puntos)
	if classic then max = UnitPowerMax("player", ptype) end
	local okM, n = pcall(function() return kind and (max + 0) or 0 end)
	if not okM or n < 1 then return PaintPips(c, 0) end
	PaintPips(c, n, UnitPower("player", ptype), { 0.96, 0.77, 0.30 })
end

-- Estado que manda (ver la cabecera de la sección)
function UF:CircleMode()
	local c = self.circle
	local st = c.st
	if st.failUntil and GetTime() < st.failUntil then return "fail" end
	if st.casting then return st.channel and "channel" or "cast" end
	if st.tcast then return "target" end
	if st.low then return "low" end
	if IsMounted and IsMounted() then return "mount" end
	if InCombatLockdown() or SafeBool(UnitAffectingCombat, "player") then return "combat" end
	-- correo nuevo (el icono del minimapa ya no está): manda sobre descansar
	if CC().mail and HasNewMail and HasNewMail() then return "mail" end
	if IsResting and IsResting() then return "rest" end
	return "idle"
end

function UF:CircleUpdate()
	local c = self.circle
	if not c then return end
	local st = c.st
	local mode = self:CircleMode()
	local was = st.mode
	st.mode = mode
	-- al entrar en combate (no a cada cambio de modo: lanzar en combate no
	-- vuelve a trazar) los aros se trazan
	local fight = (InCombatLockdown() or SafeBool(UnitAffectingCombat, "player")) and true or false
	local wasFight = st.fight
	if fight and not st.fight and c.sTrack and HUI:Anim("brush") then
		st.drawT = GetTime()
		c.sTrack.f, c.sTh.f = nil, nil
		Ink.TrackVis(c)
	end
	st.fight = fight
	Ink.EnsoSync(c)
	if UF.CircleFades(was, mode, fight, wasFight) then HUI:FadeIn(c.mid) end
	if (was == "mount") ~= (mode == "mount") then c.pipN = nil end -- (vigor ↔ recurso: sin gotas)
	c.mark:Hide()
	c.kick:Hide()
	c.big:Hide()
	UF.PopCast(c, nil)
	c.label:SetTextColor(unpack(C.text))
	UF.CTrack(c, 1, 1, 1, 0.16)
	c.gcd:SetShown(mode == "combat" and CC().gcd)
	if mode == "fail" then
		Icon(c, st.tex, true)
		c.mark:Show()
		UF.CTrack(c, 1, 0.27, 0.27, 0.9)
		c.label:SetText(L["INTERRUMPIDO"])
		c.label:SetTextColor(1, 0.35, 0.35, 1)
		c.time:SetText("")
	elseif mode == "cast" or mode == "channel" then
		if UF.PopCast(c, st.name or "") then c.label:SetText("")
		else
			Icon(c, st.tex)
			c.label:SetText(st.name or "")
		end
	elseif mode == "target" then
		Icon(c, st.ttex)
		c.label:SetText("")
		c.kick:SetText(L["¡CORTAR!"])
		c.kick:SetTextColor(KICK_COL[1], KICK_COL[2], KICK_COL[3], 1)
		c.kick:Show()
		AlphaIfC(c.kick, st.tnotInt, 0, 1)
		c.time:SetText("")
	elseif mode == "low" then
		Glyph(c, HUI:IconPath("heart_pulse"), { 1, 0.42, 0.42 })
		c.label:SetText(L["VIDA BAJA"])
		c.label:SetTextColor(1, 0.42, 0.42, 1)
		UF.CTrack(c, 1, 0.27, 0.27, 0.9)
	elseif mode == "mount" then
		Glyph(c, HUI:IconPath("gauge"), { 1, 1, 1 })
		c.label:SetText("")
	elseif mode == "combat" then
		Glyph(c, HUI:IconPath("swords"), { 1, 1, 1 })
		UF.CTrack(c, 0.85, 0.36, 0.36, 0.45)
		c.label:SetText("")
		self:CircleGCD()
	elseif mode == "mail" then
		Icon(c, [[Interface\Icons\INV_Letter_15]], false, true)
		c.label:SetText(L["¡TIENES CORREO!"])
		c.label:SetTextColor(unpack(C.accent))
		UF.CTrack(c, C.accent[1], C.accent[2], C.accent[3], 0.6)
		c.time:SetText("")
	elseif mode == "rest" then
		Glyph(c, HUI:IconPath("house"), { 1, 1, 1, 0.9 })
		c.label:SetText(L["DESCANSANDO"])
		c.label:SetTextColor(unpack(C.dim))
		c.time:SetText("")
	else
		IdleIcon(c)
		c.time:SetText("")
	end
	if was == "mount" and mode ~= "mount" then self:CirclePips() end
	-- (los datos se repintan al momento: CircleUpdate corre con cada evento)
	if was ~= mode or not st.lastD then self:CircleData() else self:CirclePaint(c, st.lastD, mode) end
end

-- Cada 0,05 s: tiempo restante, reloj de combate, vida baja, vigor, halo;
-- cada 0,2 s: amenaza y demás datos
function UF:CircleTick()
	local c = self.circle
	local st = c.st
	if st.failUntil and GetTime() >= st.failUntil then
		st.failUntil = nil
		self:CircleUpdate()
	end
	-- vida baja (si el valor es secreto, solo el halo sigue la curva)
	local low = false
	local secretLow = false
	if UnitHealthPercent and LowCurve() then
		local ok, v = pcall(UnitHealthPercent, "player", true, LowCurve())
		if ok and v ~= nil then
			if IsSecretC(v) then
				secretLow = true
				c.halo:SetVertexColor(1, 0.28, 0.28)
				pcall(c.halo.SetAlpha, c.halo, v)
			else
				low = v > 0.5 and not SafeBool(UnitIsDeadOrGhost, "player")
			end
		end
	end
	if low ~= (st.low or false) then
		st.low = low or nil
		self:CircleUpdate()
	end
	st.dataAcc = (st.dataAcc or 0) + 1
	if st.dataAcc >= 4 then
		st.dataAcc = 0
		self:CircleData()
	end
	local mode = st.mode
	if mode == "low" then
		c.halo:SetVertexColor(1, 0.28, 0.28)
		c.halo:SetAlpha(0.35 + 0.35 * math.sin(GetTime() * 6))
		if UnitHealthPercent and PercentCurve() then
			pcall(c.time.SetFormattedText, c.time, "%.0f%%", UnitHealthPercent("player", true, PercentCurve()))
		end
	elseif not secretLow and not IsSecretC(c.halo:GetAlpha()) then
		local h = st.thHalo
		if h then
			c.halo:SetVertexColor(h.col[1], h.col[2], h.col[3])
			c.halo:SetAlpha(h.pulse and (0.3 + 0.3 * math.sin(GetTime() * 6)) or 0.5)
		else
			c.halo:SetAlpha(0)
		end
	end
	if mode == "cast" or mode == "channel" then
		local d = st.dur
		if d and d.GetRemainingDuration then
			if not pcall(c.time.SetFormattedText, c.time, "%.1f", d:GetRemainingDuration()) then c.time:SetText("") end
		elseif st.endMs and not IsSecretC(st.endMs) then
			local left = (st.endMs - GetTime() * 1000) / 1000
			c.time:SetFormattedText(left > 0 and "%.1f" or "", left)
		else
			c.time:SetText("")
		end
	elseif mode == "combat" then
		local t = GetTime() - (st.combatStart or GetTime())
		c.time:SetFormattedText("%d:%02d", math.floor(t / 60), math.floor(t % 60))
	elseif mode == "mount" then
		local speed = 0
		local canGlide = false
		if C_PlayerInfo and C_PlayerInfo.GetGlidingInfo then
			local ok, _, cg, sp = pcall(C_PlayerInfo.GetGlidingInfo)
			if ok then
				canGlide = (not IsSecretC(cg)) and cg or false
				speed = (not IsSecretC(sp)) and sp or 0
			end
		end
		if speed == 0 then
			local ok, sp = pcall(GetUnitSpeed, "player")
			if ok and not IsSecretC(sp) then speed = sp or 0 end
		end
		c.time:SetText(speed > 0 and string.format("%d%%", math.floor(speed / 7 * 100 + 0.5)) or "")
		local moving = speed > 0
		if moving ~= ((st.speed or 0) > 0) then
			st.speed = speed
			c.tgt:SetText(moving and L["VELOCIDAD"] or "")
			c.tgt:SetShown(moving)
		end
		st.speed = speed
		local cur, max
		if canGlide and C_Spell and C_Spell.GetSpellCharges then
			local ok, info = pcall(C_Spell.GetSpellCharges, SKYWARD)
			if ok and info and not IsSecretC(info.currentCharges) then cur, max = info.currentCharges, info.maxCharges end
		end
		if cur and max and max > 0 and CC().pips then
			PaintPips(c, max, cur, C.accent)
			c.label:SetText(string.format(L["VIGOR %d / %d"], cur, max))
		else
			PaintPips(c, 0)
			c.label:SetText("")
		end
	end
	-- montarse / bajarse o entrar en combate sin evento propio
	local now = self:CircleMode()
	if now ~= mode then self:CircleUpdate() end
end

---------------------------------------------------------------------------
-- Vista previa de HUB-1 (CIRCLE): otra cara, pintada con un
-- momento de muestra; respeta lo encendido y el tamaño
---------------------------------------------------------------------------
UF.CIRCLE_SAMPLES = { "safe", "warn", "aggro", "tank", "pet", "cast" }
function UF:CirclePreview(parent)
	local c = self:CircleFace(parent, parent:GetFrameLevel() + 5)
	c:SetPoint("CENTER")
	return c
end

function UF:CirclePaintSample(c, key)
	local cfg = CC()
	self:CircleLayout(c, CircleS())
	for _, cd in ipairs({ c.gcd, c.arc, c.tarc, c.tlock }) do cd:Hide() end
	for _, r in ipairs({ c.sGcd, c.sArc, c.sT }) do SetSegRing(r, 0) end
	c.icon:Hide()
	c.glyph:Hide()
	c.mark:Hide()
	c.kick:Hide()
	UF.CTrack(c, 1, 1, 1, 0.16)
	UF.PopCast(c, nil)
	c.time:SetText("")
	c.label:SetText("")
	c.label:SetTextColor(unpack(C.text))
	-- REPOSO: el icono de clase (o de spec) y el nombre de la spec debajo
	if key == "idle" then
		IdleIcon(c)
		c.st.mode = "idle"
		PaintPips(c, cfg.pips and 5 or 0, 3, { 0.96, 0.77, 0.30 })
		self:CirclePaint(c, {}, "idle")
		c.halo:SetAlpha(0)
		return
	end
	local pn = UnitExists("pet") and UnitName("pet")
	local petName = Readable(pn) and pn or L["MASCOTA"]
	local d = { inCombat = true, tgt = L["OBJ"] .. " 72%", right = "74", rcap = petName }
	local mode, t = "combat", nil
	if key == "safe" then
		t = { me = 46, tankName = "Brann", tankUnit = "party1" }
		if cfg.gcd then SetSegRing(c.sGcd, 0.35, WHITE_C, 0.55) end
		c.time:SetText("0:42")
	elseif key == "warn" then
		t = { me = 93, tankName = "Brann", tankUnit = "party1" }
		c.time:SetText("1:10")
	elseif key == "aggro" then
		t = { me = 100, meTank = true, mobName = L["OBJETIVO"] }
		d.left = 2
		c.time:SetText("1:18")
	elseif key == "tank" then
		t = { me = 100, meTank = true, tank = true, second = "Brann", secondPct = 84 }
		d.left = 4
		c.time:SetText("2:05")
	elseif key == "pet" then
		t = { me = 58, tankName = petName, tankUnit = "pet", pet = 100, petTank = true }
		c.time:SetText("0:31")
	else
		mode = "cast"
		t = { me = 55 }
		SetSegRing(c.sArc, 0.65, UF.CastCol(c))
		if cfg.tcast then SetSegRing(c.sT, 0.4, KICK_COL) end
		if UF.PopCast(c, L["Tu hechizo"]) then c.label:SetText("")
		else
			Icon(c, SpecIcon() or 134400)
			c.label:SetText(L["Tu hechizo"])
		end
		c.time:SetText("1.2")
	end
	if t and t.tank == nil then t.tank = false end
	self:CircleThreatView(t, d)
	if mode == "cast" then d.thDim = true end
	if mode == "combat" then
		Glyph(c, HUI:IconPath("swords"), { 1, 1, 1 })
		UF.CTrack(c, 0.85, 0.36, 0.36, 0.45)
	end
	c.st.mode = mode
	PaintPips(c, cfg.pips and 5 or 0, 3, { 0.96, 0.77, 0.30 })
	self:CirclePaint(c, d, mode)
	if mode == "cast" and cfg.tcast then
		c.kick:SetText(L["¡CORTAR!"])
		c.kick:SetTextColor(KICK_COL[1], KICK_COL[2], KICK_COL[3], 1)
		c.kick:SetAlpha(1)
		c.kick:Show()
	end
	local h = c.st.thHalo
	if h then
		c.halo:SetVertexColor(h.col[1], h.col[2], h.col[3])
		c.halo:SetAlpha(0.5)
	else
		c.halo:SetAlpha(0)
	end
end

-- Separación UF-1 ↔ UF-2 en vivo (Configuración > Unit Frames)
UF.GAP_MIN, UF.GAP_MAX = 40, 1600
function UF:SetGap(v)
	v = math.floor(math.max(HUI:CircleOn() and MinCircleGap() or self.GAP_MIN, math.min(self.GAP_MAX, v)) + 0.5)
	HUI.db.unitframes.gap = v
	if not self.group or InCombatLockdown() then return end
	self.group:SetWidth(GroupW(v))
	-- UF-1 y UF-2 sueltos: se separan a partir de su punto medio, cada uno a
	-- su altura (el círculo no se toca)
	local P, T = self.movers and self.movers.ufplayer, self.movers and self.movers.uftarget
	if not (P and T) then return end
	local pl, pb, pw = HUI:ScreenRect(P)
	local tl, tb = HUI:ScreenRect(T)
	if not (pl and tl) then return end
	local mid = (pl + pw + tl) / 2
	local half = v * HUI.RelScale(self.group) / 2
	HUI:PlaceFrame(P, "BOTTOMLEFT", mid - half - pw, pb)
	HUI:PlaceFrame(T, "BOTTOMLEFT", mid + half, tb)
end

---------------------------------------------------------------------------
-- Soportes propios (2026-12-22): UF-1, UF-2 y el círculo de MINIMAL se
-- mueven, escalan y ocultan cada uno por su cuenta en MOVE UI. El grupo
-- (antes el panel "unitframes") queda invisible en su sitio guardado y da
-- el sitio de SERIE de los tres: UF-1 a su izquierda, UF-2 a su derecha y
-- el círculo en medio. Las distribuciones (Arrange) colocan el grupo y
-- devuelven los tres a él (UF:PlaceTrio).
---------------------------------------------------------------------------
local GROUP_DEFAULT = { "BOTTOM", "BOTTOM", 0, 256 }
UF.TRIO_KEYS = { "ufplayer", "uftarget", "ufcircle" }

-- El grupo, donde lo dejó el perfil activo (con su escala de siempre)
function UF:PlaceGroup()
	local g = self.group
	if not g or InCombatLockdown() then return end
	local l = HUI.layout
	g:SetScale(((l and l.scales and l.scales.unitframes) or 1) * ((HUI.db.style and HUI.db.style.uiScale) or 1))
	local pos = HUI.db.positions and HUI.db.positions.unitframes
	if not (type(pos) == "table" and type(pos[1]) == "string" and type(pos[2]) == "string"
		and type(pos[3]) == "number" and type(pos[4]) == "number") then pos = GROUP_DEFAULT end
	g:ClearAllPoints()
	if not pcall(g.SetPoint, g, pos[1], UIParent, pos[2], pos[3], pos[4]) then
		g:ClearAllPoints()
		g:SetPoint(GROUP_DEFAULT[1], UIParent, GROUP_DEFAULT[2], GROUP_DEFAULT[3], GROUP_DEFAULT[4])
	end
end

-- Sitio de serie de un soporte (en sus unidades, contra UIParent abajo a la
-- izquierda). Se calcula con números (punto guardado del grupo, su tamaño y
-- su escala), sin leer rectángulos que el juego aún no haya recolocado.
local function PtFrac(pt)
	pt = pt or "CENTER"
	return (pt:find("LEFT") and 0) or (pt:find("RIGHT") and 1) or 0.5,
		(pt:find("BOTTOM") and 0) or (pt:find("TOP") and 1) or 0.5
end
function UF:GroupRect()
	local g = self.group
	local l = HUI.layout
	local gs = ((l and l.scales and l.scales.unitframes) or 1) * ((HUI.db.style and HUI.db.style.uiScale) or 1)
	local pos = HUI.db.positions and HUI.db.positions.unitframes
	if not (type(pos) == "table" and type(pos[1]) == "string" and type(pos[2]) == "string"
		and type(pos[3]) == "number" and type(pos[4]) == "number") then pos = GROUP_DEFAULT end
	local gw, gh = g:GetWidth() * gs, g:GetHeight() * gs
	local ax, ay = PtFrac(pos[1])
	local bx, by = PtFrac(pos[2])
	local left = UIParent:GetWidth() * bx + pos[3] * gs - gw * ax
	local bottom = UIParent:GetHeight() * by + pos[4] * gs - gh * ay
	return left, bottom, gw, gh, gs
end
function UF:TrioDefault(key)
	local l = HUI.layout
	local hs = ((l and l.scales and l.scales[key]) or 1) * ((HUI.db.style and HUI.db.style.uiScale) or 1)
	local gl, gb, gw, gh, gs = self:GroupRect()
	if key == "ufplayer" then
		return { "TOPLEFT", "BOTTOMLEFT", gl / hs, (gb + gh) / hs }
	elseif key == "uftarget" then
		return { "TOPRIGHT", "BOTTOMLEFT", (gl + gw) / hs, (gb + gh) / hs }
	end
	return { "CENTER", "BOTTOMLEFT", (gl + gw / 2) / hs, (gb + gh + (LINE_Y or -31) * gs) / hs }
end

-- Un soporte que sigue el tamaño (y la escala) de lo que lleva dentro
local function FitMover(m)
	local c = m.huiChild
	if not c then return end
	local w, h = (c:GetWidth() or 0) * c:GetScale(), (c:GetHeight() or 0) * c:GetScale()
	if w > 1 and h > 1 then m:SetSize(w, h) end
end
UF.FitMover = FitMover

function UF:MakeMover(child, key, label, point)
	local m = CreateFrame("Frame", "Enso_" .. key, UIParent)
	m:SetFrameStrata("LOW")
	m:SetFrameLevel(self.group:GetFrameLevel())
	local lvl = child:GetFrameLevel() - self.group:GetFrameLevel()
	child:SetParent(m)
	child:SetFrameLevel(m:GetFrameLevel() + math.max(1, lvl))
	child:ClearAllPoints()
	child:SetPoint(point, m, point)
	m.huiChild = child
	FitMover(m)
	child:HookScript("OnSizeChanged", function() if not InCombatLockdown() then FitMover(m) end end)
	-- sitio de serie: lo calcula el grupo cada vez que hace falta
	local def = setmetatable({}, { __index = function(_, i) return UF:TrioDefault(key)[i] end })
	m.huiTrio = true
	m.huiManualDrag = true -- el arrastre del juego dejaba a UF-2 sin anclaje
	HUI:MakeMovable(m, key, def, { mouseOnlyUnlocked = true, label = label })
	self.movers[key] = m
	return m
end

-- La primera vez, cada perfil hereda la escala, opacidad y "oculto" del grupo
local function MigrateTrio()
	for _, l in pairs(HUI.db.layouts or {}) do
		if type(l) == "table" and not l.ufSplit then
			l.ufSplit = true
			for _, k in ipairs(UF.TRIO_KEYS) do
				for _, t in ipairs({ l.scales, l.alphas, l.hidden }) do
					if type(t) == "table" and t.unitframes ~= nil and t[k] == nil then t[k] = t.unitframes end
				end
			end
		end
	end
end

function UF:SplitMovers()
	MigrateTrio()
	self.movers = {}
	self:PlaceGroup()
	self:MakeMover(self.player.holder, "ufplayer", "UF-1  ·  PLAYER", "TOPLEFT")
	self:MakeMover(self.target.holder, "uftarget", "UF-2  ·  TARGET", "TOPRIGHT")
	if self.circle then self:MakeMover(self.circle, "ufcircle", L["CÍRCULO"], "CENTER") end
	-- el grupo termina de medirse después (anchos, separación, escala): los
	-- que siguen en su sitio de serie se recolocan entonces (UF-2 quedaba
	-- detrás del círculo)
	C_Timer.After(1, function() UF:FixTrio() end)
end

-- Soportes sin posición guardada (o sin anclaje) → a su sitio de serie
function UF:FixTrio()
	if InCombatLockdown() or not self.movers then return end
	self:PlaceGroup()
	for key, m in pairs(self.movers) do
		if not HUI.db.positions[key] or m:GetNumPoints() == 0 or not m:GetLeft() then
			HUI:RestorePosition(m)
		end
	end
end

-- Distribuciones (Arrange): el grupo a (point, x, y) en unidades de UIParent
-- y los tres de vuelta a su sitio de serie alrededor de él
function UF:PlaceTrio(point, x, y)
	local g = self.group
	if not g or InCombatLockdown() then return end
	self:PlaceGroup()
	local s = HUI.RelScale(g)
	HUI.db.positions.unitframes = { point, point, x / s, y / s }
	self:PlaceGroup()
	self:ResetTrio()
end

function UF:ResetTrio()
	for key, m in pairs(self.movers or {}) do
		HUI.db.positions[key] = nil
		HUI:RestorePosition(m)
	end
end

-- /enso uf · dónde están UF-1, UF-2 y el círculo (diagnóstico)
-- /enso uf juntar · los tres de vuelta a su sitio de serie
HUI:RegisterCommand("uf", L["UF-1 / UF-2 / círculo: /enso uf (dónde están) · /enso uf juntar"], function(arg)
	if (arg or ""):lower():match("^jun") or (arg or ""):lower():match("^reset") then
		if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
		UF:ResetTrio()
		for _, m in pairs(UF.movers or {}) do HUI:ApplyLayout(m) end
		return HUI:Print(L["UF-1, UF-2 y el círculo, de vuelta a su sitio."])
	end
	for _, line in ipairs(UF:Diag()) do HUI:Print(line) end
end)

-- Foto de UF-1 / UF-2 / círculo (la usa /enso uf)
function UF:Diag()
	local out = {}
	local function N(f) return f and (f:GetName() or tostring(f)) or "nil" end
	local function R(f)
		if not f then return "nil" end
		local l, b, w, h = HUI:ScreenRect(f)
		local pts = {}
		for i = 1, f:GetNumPoints() do
			local p, rel, rp, x, y = f:GetPoint(i)
			pts[#pts + 1] = string.format("%s>%s:%s(%.0f,%.0f)", tostring(p), N(rel), tostring(rp), x or 0, y or 0)
		end
		local okE, ea = pcall(f.GetEffectiveAlpha, f)
		return string.format("%s par=%s shown=%s vis=%s a=%.2f ea=%s s=%.2f st=%s lv=%d rect=%s pts=%s", N(f), N(f:GetParent()),
			tostring(f:IsShown()), tostring(f:IsVisible()), f:GetAlpha() or -1, okE and string.format("%.2f", ea) or "?",
			f:GetScale() or -1, f:GetFrameStrata() or "?", f:GetFrameLevel() or -1,
			l and string.format("%.0f,%.0f %.0fx%.0f", l, b, w, h) or "nil", table.concat(pts, " "))
	end
	out[#out + 1] = "UIParent " .. string.format("%.0fx%.0f", UIParent:GetWidth(), UIParent:GetHeight())
		.. " target=" .. tostring(UnitExists("target")) .. " locked=" .. tostring(HUI.db.locked)
	out[#out + 1] = "group " .. R(self.group)
	for _, k in ipairs(self.TRIO_KEYS) do
		local m = self.movers and self.movers[k]
		local pos = HUI.db.positions[k]
		local okD, d = pcall(self.TrioDefault, self, k)
		out[#out + 1] = k .. " " .. R(m)
		out[#out + 1] = "   child " .. R(m and m.huiChild)
		out[#out + 1] = "   pos=" .. (pos and table.concat({ tostring(pos[1]), tostring(pos[2]), tostring(pos[3]), tostring(pos[4]) }, " ") or "-")
			.. " def=" .. (okD and table.concat({ tostring(d[1]), tostring(d[2]), string.format("%.0f", d[3]), string.format("%.0f", d[4]) }, " ") or tostring(d))
			.. " sc=" .. tostring(HUI.layout and HUI.layout.scales[k]) .. " al=" .. tostring(HUI.layout and HUI.layout.alphas[k])
			.. " hid=" .. tostring(HUI.layout and HUI.layout.hidden[k])
	end
	out[#out + 1] = "targetBtn " .. R(self.target)
	return out
end

-- (las fotos de diagnóstico de UF-2 ya no se guardan: se borran las viejas)
do
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("PLAYER_LOGIN")
	ev:SetScript("OnEvent", function()
		if HUI.db then HUI.db.ufDiag, HUI.db.ufDiagSel, HUI.db.ufDiagOut, HUI.db.ufDiagLock = nil, nil, nil, nil end
	end)
end

function UF:OnLockChanged(locked)
	if not locked then self:FixTrio() end -- rescatar un soporte que se quedó sin anclaje
end

function UF:Enable()
	if InCombatLockdown() then
		local f = CreateFrame("Frame")
		f:RegisterEvent("PLAYER_REGEN_ENABLED")
		f:SetScript("OnEvent", function(self)
			self:UnregisterAllEvents()
			UF:Enable()
		end)
		return
	end
	self:Build()
end

---------------------------------------------------------------------------
-- DISEÑADOR de UF-1 / UF-2 (HUB-1 > UNIT FRAMES > DISEÑADOR)
-- Cada pieza: mostrar (alfa 0, así nada la vuelve a enseñar), tamaño y
-- desplazamiento. Reutiliza lo que ya había: el rombo es portScale/portX/
-- portY_<unidad> y los textos, textOff[unidad][texto]. Lanzamiento, auras y
-- recurso de clase son piezas aparte (se encienden y apagan; se mueven en MOVE).
-- db.unitframes.design[unidad][pieza] = { show = false, size = 1.2 }
---------------------------------------------------------------------------
-- Buffs del jugador en UF-1 (pieza BUFFS): medidas del bloque
local PBUFF = { size = 26, max = 20, perLine = 10, sidePerLine = 5 }

-- (el LANZAMIENTO de UF-1 / UF-2 no va aquí: tiene su propio diseñador)
UF.DESIGN_PARTS = { "portrait", "name", "level", "hpText", "power", "xp", "combat", "elite", "classPower", "buffs", "debuffs" }
UF.DESIGN_LABEL = { portrait = L["RETRATO"], name = L["NOMBRE"], level = L["NIVEL"], hpText = L["TEXTO DE VIDA"],
	power = L["PODER"], xp = L["EXPERIENCIA"], combat = L["EN COMBATE"], cast = L["LANZAMIENTO"], auras = L["AURAS"],
	classPower = L["RECURSO DE CLASE"], buffs = L["BUFFS"], debuffs = L["DEBUFFS"], elite = L["ÉLITE"] }
UF.DESIGN_DESC = {
	portrait = L["Rombo con icono de clase o retrato (estilo DIAMOND). TAMAÑO y DESPLAZAMIENTO son los de ROMBO."],
	name = L["Nombre."],
	level = L["Etiqueta de nivel."],
	hpText = L["Vida en número o porcentaje (UNIT FRAMES > TEXTO DE VIDA)."],
	power = L["Barra de maná, ira, energía..."],
	xp = L["Línea de experiencia bajo el nivel (solo UF-1 y DIAMOND, hasta el nivel máximo)."],
	combat = L["Aviso de combate junto al nivel."],
	elite = L["Dragón de élite / jefe (dorado), raro élite (plateado) o estrella de raro (solo UF-2). Aquí se ve uno de muestra para colocarlo."],
	cast = L["Barra de lanzamiento del marco (pieza aparte: se mueve con MOVE; sus piezas, en LANZAMIENTO)."],
	debuffs = L["Debuffs del marco, con el tiempo debajo: posición, tamaño, cuántos por fila y hacia dónde crecen. Los tuyos pueden ir también en un panel aparte: pestaña BUFFS Y DEBUFFS."],
	classPower = L["Combos, runas, chi... (solo UF-1; pieza aparte)."],
	buffs = L["Buffs del marco, con el tiempo debajo (los tuyos se cancelan con clic derecho). Los tuyos pueden ir también en un panel aparte: pestaña BUFFS Y DEBUFFS."],
}
-- Qué piezas admiten tamaño / desplazamiento y en qué marco existen
UF.DESIGN_MOVE = { portrait = true, name = true, level = true, hpText = true, combat = true, buffs = true, debuffs = true,
	elite = true }
UF.DESIGN_ONLY = { xp = "player", classPower = "player", elite = "target" }
-- Piezas de auras: tipo del motor GroupDesign según el marco
UF.AURA_PART = { buffs = true, debuffs = true }
local function AuraKind(unit) return unit == "target" and "uf2" or "uf1" end
UF.AuraKind = AuraKind

local function DSlot(unit, part, create)
	local u = HUI.db.unitframes
	if create then
		u.design = u.design or {}
		u.design[unit] = u.design[unit] or {}
		u.design[unit][part] = u.design[unit][part] or {}
	end
	return u.design and u.design[unit] and u.design[unit][part]
end

function UF:PartShown(unit, part)
	if UF.AURA_PART[part] then
		if unit == "target" then return self:TargetAuraOn(part) end
		return (HUI.GroupDesign:Get("uf1", part))
	end
	if part == "cast" then return CastOn(unit) end
	if part == "classPower" then return Opt("classPower") ~= false end
	local d = DSlot(unit, part)
	return not (d and d.show == false)
end

function UF:SetPartShown(unit, part, on)
	local u = HUI.db.unitframes
	if UF.AURA_PART[part] then
		-- encender una en UF-2 enciende también AURAS EN UF-2
		if unit == "target" and on and Opt("auras") == false then
			u.auras = true
			HUI.GroupDesign:Set("uf2", part, "show", on, true)
			return self:ApplyParts()
		end
		return HUI.GroupDesign:Set(AuraKind(unit), part, "show", on)
	end
	if part == "cast" then u["cast_" .. unit] = on and true or false return self:ApplyParts() end
	if part == "classPower" then u.classPower = on and true or false return self:ApplyParts() end
	-- (ojo: «x and false or nil» siempre da nil en Lua)
	if on then DSlot(unit, part, true).show = nil else DSlot(unit, part, true).show = false end
	self:ApplyDesignAll()
end

-- Tamaño y desplazamiento (el rombo usa sus claves de siempre)
function UF:PartGeom(unit, part)
	if UF.AURA_PART[part] then return select(2, HUI.GroupDesign:Get(AuraKind(unit), part)) end
	local u = HUI.db.unitframes
	if part == "portrait" then
		return u["portScale_" .. unit] or 1, u["portX_" .. unit] or 0, u["portY_" .. unit] or 0
	end
	local d = DSlot(unit, part)
	local o = u.textOff and u.textOff[unit] and u.textOff[unit][part]
	return (d and d.size) or 1, o and o[1] or 0, o and o[2] or 0
end

function UF:SetPartGeom(unit, part, field, v)
	if UF.AURA_PART[part] then return HUI.GroupDesign:Set(AuraKind(unit), part, field, v) end
	local u = HUI.db.unitframes
	if part == "portrait" then
		local key = ({ size = "portScale_", dx = "portX_", dy = "portY_" })[field] .. unit
		u[key] = (v ~= (field == "size" and 1 or 0)) and v or nil
		return self:LayoutPorts()
	end
	if field == "size" then
		DSlot(unit, part, true).size = (v ~= 1) and v or nil
		return self:ApplyDesignAll()
	end
	u.textOff = u.textOff or {}
	u.textOff[unit] = u.textOff[unit] or {}
	local o = u.textOff[unit][part] or { 0, 0 }
	o[field == "dx" and 1 or 2] = v
	u.textOff[unit][part] = o
	if part == "elite" then return self:ApplyDesignAll() end
	self:ApplyTextOffsets()
	if self.preview then self:ApplyTextOffsets(self.preview) end
end

function UF:ResetDesign(unit)
	local u = HUI.db.unitframes
	if u.design then u.design[unit] = nil end
	if u.textOff then u.textOff[unit] = nil end
	for _, k in ipairs({ "portScale_", "portX_", "portY_" }) do u[k .. unit] = nil end
	u["cast_" .. unit] = nil
	if unit == "target" then u.auras = nil else u.classPower = nil end
	if unit == "player" then HUI.GroupDesign:Reset("uf1") else HUI.GroupDesign:Reset("uf2") end
	self:ApplyParts()
	self:LayoutPorts()
	self:ApplyTextOffsets()
	self:ApplyDesignAll()
end

-- Texto más grande o más pequeño sin pelearse con AutoFit
local function ScaleText(fs, s)
	if not fs then return end
	if fs.SetTextScale then
		pcall(fs.SetTextScale, fs, s)
		return
	end
	local font, size, flags = fs:GetFont()
	if not font then return end
	fs.huiDesignBase = fs.huiDesignBase or fs.huiFitBase or size
	local want = fs.huiDesignBase * s
	if fs.huiFitBase then fs.huiFitBase = want end
	fs:SetFont(font, want, flags)
end

function UF:ApplyDesign(f)
	local sk = f and f.skins and f.skins[f.shape]
	if not sk then return end
	local unit = f.designUnit or f.unit
	-- Apagado = invisible, también en la vista previa (se vuelve a elegir por su ficha)
	local off = 0
	local function A(region, part)
		if region and region.SetAlpha then region:SetAlpha(self:PartShown(unit, part) and 1 or off) end
	end
	A(sk.pf, "portrait")
	if sk.orn then A(sk.orn, "portrait") end
	-- El rombo apagado se oculta del todo (su zona clicable sigue anclada)
	local portOn = self:PartShown(unit, "portrait")
	if sk.pf then sk.pf:SetShown(portOn) end
	if sk.ornFrame then sk.ornFrame:SetShown(portOn) end
	A(sk.name, "name")
	A(sk.code, "name")
	A(sk.led, "name")
	A(sk.lv or sk.level, "level")
	A(sk.hpText, "hpText")
	A(sk.power, "power")
	A(sk.powerOuter, "power")
	A(sk.xp, "xp")
	A(sk.xpRest, "xp")
	A(sk.combat, "combat")
	local function Size(part) local d = DSlot(unit, part) return (d and d.size) or 1 end
	ScaleText(sk.name, Size("name"))
	ScaleText(sk.hpText, Size("hpText"))
	if sk.lv then sk.lv:SetScale(Size("level")) else ScaleText(sk.level, Size("level")) end
	ScaleText(sk.nameRef, Size("name"))
	ScaleText(sk.levelRef, Size("level"))
	if sk.combat then
		local c = 10 * Size("combat")
		sk.combat:SetSize(c, c)
	end
	-- La etiqueta de nivel escalada recoloca su esquina
	if sk.lv then self:ApplyTextOffsets(f) end
	-- Dragón de élite (pieza ÉLITE de UF-2): tamaño, sitio y si se ve
	if unit == "target" and f.huiClassif ~= nil then self:ClassDragon(f, f.huiClassif) end
	-- Letra y textura propias de este marco (APARIENCIA del diseñador)
	HUI:ApplyFrameLook(f, unit)
end

function UF:ApplyDesignAll()
	for _, f in ipairs({ self.player, self.target, self.preview }) do
		if f then self:ApplyDesign(f) end
	end
end

-- Vista previa: una piel de verdad (la misma función que UF-1 / UF-2) en un
-- marco normal, con los datos del jugador (o del objetivo si lo hay)
function UF:CreatePreview(parent)
	local f = CreateFrame("Frame", nil, parent)
	f.skins = {}
	self.preview = f
	return f
end

function UF:PaintPreview(f, unit)
	local shape = Shape()
	Dims(unit)
	local fh, _, fw = Metrics()
	local key = shape .. unit .. W .. "/" .. HP_H .. "/" .. PW_H
	f.unit, f.designUnit, f.mirror = unit, unit, unit == "target"
	f.code_text = unit == "target" and "UF-2" or "UF-1"
	if f.builtKey ~= key then
		for _, old in pairs(f.skins) do
			old:Hide()
			HUI:ReleaseAnim(old)
		end
		wipe(f.skins)
		-- (MINIMAL: la misma piel que en pantalla)
		f.skins[shape] = (shape == "DIAMOND" and BuildSkinB or shape == "MINIMAL" and BuildSkinMin or BuildSkin)(f)
		f.builtKey = key
	end
	local sk = f.skins[shape]
	sk:Show()
	f:SetSize(fw, fh)
	for _, k in ipairs(SKIN_FIELDS) do f[k] = sk[k] end
	f.shape = shape
	if shape == "DIAMOND" then self:LayoutPort(f) end
	self:ApplyTextOffsets(f)
	-- Datos: los de la unidad si existe; si no, los tuyos
	local data = UnitExists(unit) and unit or "player"
	f.unit = data
	self:UpdateInfo(f)
	self:UpdateHealth(f)
	self:UpdatePower(f)
	f.unit = unit
	-- ÉLITE: el del objetivo si lo tiene; si no, uno de muestra para colocarlo
	if unit == "target" then
		f.huiClassif = (UnitExists("target") and HUI:GetClassification("target")) or HUI.CLASSIF.elite
	else
		f.huiClassif = nil
		if f.classDragon then f.classDragon:Hide() end
	end
	if sk.combat then sk.combat:Show() end
	if sk.xp and unit == "player" then
		sk.xp:SetMinMaxValues(0, 1)
		sk.xp:SetValue(0.38)
		sk.xpRest:SetMinMaxValues(0, 1)
		sk.xpRest:SetValue(0.55)
		sk.xp:Show()
		sk.xpRest:Show()
	end
	self:ApplyDesign(f)
	self:PaintPreviewBuffs(f, unit)
	self:PaintPreviewExtras(f, unit, sk)
	return sk
end

-- Piezas aparte en la vista previa del diseñador de UF: barra de lanzamiento
-- (encima, como en pantalla), auras del objetivo y recurso de clase de
-- muestra. Lo apagado no se ve, como las demás piezas.
local function Dim(on) return on and 1 or 0 end
local FAKE_DEBUFFS = {
	{ [[Interface\Icons\Spell_Shadow_ShadowWordPain]], "14s" }, { [[Interface\Icons\Spell_Fire_Immolation]], "9s" },
	{ [[Interface\Icons\Spell_Shadow_CurseOfSargeras]], "1m" }, { [[Interface\Icons\Spell_Nature_Slow]], "6s" },
	{ [[Interface\Icons\Ability_Warrior_Sunder]], "25s" }, { [[Interface\Icons\Spell_Shadow_UnholyStrength]], "18s" },
}
function UF:PaintPreviewExtras(f, unit, sk)
	-- (la barra de lanzamiento se diseña en su pestaña, no aquí)
	for _, cb in pairs(f.castPrev or {}) do cb:Hide() end
	-- (buffs y debuffs de muestra: PaintPreviewBuffs)
	-- Recurso de clase (UF-1): cinco segmentos en su sitio de la piel
	if not f.fakeCP then
		local cp = CreateFrame("Frame", nil, f)
		cp:SetHeight(6)
		cp.segs = {}
		for i = 1, 5 do
			local t = cp:CreateTexture(nil, "ARTWORK")
			if HUI.isAlegre then
				t:SetTexture(TEX .. "port_circle.tga")
				t:SetVertexColor(unpack(i <= 3 and PIP_ON or ALEGRE_TRACK))
			else
				t:SetTexture(M.white)
				t:SetVertexColor(unpack(i <= 3 and C.accent or C.bgHi))
			end
			cp.segs[i] = t
		end
		cp:SetScript("OnSizeChanged", function(self, w)
			local sw = (w - 8) / 5
			for i, t in ipairs(self.segs) do
				t:ClearAllPoints()
				if HUI.isAlegre then
					local d = math.floor(math.max(7, math.min(11, w / 5 - 3)))
					t:SetPoint("CENTER", self, "LEFT", w * (i - 0.5) / 5, 0)
					t:SetSize(d, d)
				else
					t:SetPoint("TOPLEFT", (i - 1) * (sw + 2), 0)
					t:SetSize(math.max(1, sw), 6)
				end
			end
		end)
		f.fakeCP = cp
	end
	local cp = f.fakeCP
	cp:SetParent(sk or f)
	cp:SetFrameLevel((sk or f):GetFrameLevel() + 8)
	cp:ClearAllPoints()
	if sk and sk.placeCP then
		sk.placeCP(cp)
	else
		cp:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, -4)
		cp:SetWidth(f:GetWidth() * 0.5)
	end
	cp:GetScript("OnSizeChanged")(cp, cp:GetWidth())
	cp:SetShown(unit == "player")
	cp:SetAlpha(Dim(self:PartShown(unit, "classPower")))
end

-- Buffs y debuffs de muestra junto a la vista previa (piezas BUFFS y
-- DEBUFFS de UF-1 / UF-2), colocados igual que los de verdad.
-- f.fakeAura[unidad][pieza] = bloque de muestra
function UF:PaintPreviewBuffs(f, unit)
	local cap = HUI.AURA_ROW_CAP or 40
	if not f.fakeAura then
		f.fakeAura = {}
		for _, u in ipairs({ "player", "target" }) do
			local size = u == "target" and TBUFF.size or PBUFF.size
			f.fakeAura[u] = {
				buffs = HUI:CreateFakeBuffBlock(f, { size = size, gap = 3, max = 8, cap = cap }),
				debuffs = HUI:CreateFakeBuffBlock(f, { size = size, gap = 3, max = 8, cap = cap, icons = FAKE_DEBUFFS }),
			}
		end
	end
	for u, set in pairs(f.fakeAura) do
		for part, fb in pairs(set) do
			fb.row:SetShown(u == unit)
			if u == unit then
				PlaceAuraBlock(fb, AuraKind(u), part)
				fb.row:SetAlpha(self:PartShown(u, part) and 1 or 0)
			end
		end
	end
end

---------------------------------------------------------------------------
-- DISEÑADOR de OTROS MARCOS (HUB-1 > UNIT FRAMES): ToT, mascota, foco y
-- jefes con el motor de Party.lua (HUI.GroupDesign). Vistas previas no
-- seguras; los marcos de verdad se cambian fuera de combate.
---------------------------------------------------------------------------
function UF:GDFrames(kind)
	if kind == "boss" then return self.bosses or {} end
	if self.CAST_KINDS[kind] then
		local cb = self:CastBars()[kind]
		return cb and { cb } or {}
	end
	local f = (kind == "tot" and self.tot) or (kind == "pet" and self.pet) or (kind == "focus" and self.focus)
	return f and { f } or {}
end

local gdWait
function UF:ApplyGDDesign(kind)
	local GD = HUI.GroupDesign
	if not GD then return end
	if self.gdPreviews and self.gdPreviews[kind] then self:PaintGDPreview(kind) end
	if InCombatLockdown() then
		self.gdPending = true
		if not gdWait then
			gdWait = CreateFrame("Frame")
			gdWait:RegisterEvent("PLAYER_REGEN_ENABLED")
			gdWait:SetScript("OnEvent", function()
				if not UF.gdPending then return end
				UF.gdPending = false
				for _, k in ipairs({ "tot", "pet", "focus", "boss", "cast_player", "cast_target", "cast_focus", "uf1", "uf2" }) do
					UF:ApplyGDDesign(k)
				end
			end)
		end
		return
	end
	if kind == "uf1" then return self:ApplyPlayerBuffs() end
	if kind == "uf2" then return self:PlaceTargetAuras() end
	for _, f in ipairs(self:GDFrames(kind)) do GD:Apply(f, kind) end
end

-- BUFFS en UF-1 (en vez de su panel): bloque de auras del jugador pegado al
-- marco; se crea la primera vez que se enciende. Fuera de combate.
function UF:ApplyPlayerBuffs()
	local GD, f = HUI.GroupDesign, self.player
	if not (GD and f) then return end
	if self.preview then self:PaintPreviewBuffs(self.preview, self.preview.designUnit or "player") end
	if InCombatLockdown() then self.gdPending = true return end
	local show = GD:Get("uf1", "buffs")
	if show and not f.buffBlock then
		f.buffBlock = HUI:CreateBuffBlock(f, { unit = "player", filter = "HELPFUL", size = PBUFF.size,
			max = AuraLayoutMax("uf1", "buffs"), cap = HUI.AURA_ROW_CAP,
			perLine = PBUFF.perLine, sidePerLine = PBUFF.sidePerLine, cancel = true, enchants = true })
	end
	-- DEBUFFS de UF-1 (apagados de serie)
	local dshow = GD:Get("uf1", "debuffs")
	if dshow and not f.debuffBlock then
		f.debuffBlock = HUI:CreateBuffBlock(f, { unit = "player", filter = "HARMFUL", size = PBUFF.size,
			max = AuraLayoutMax("uf1", "debuffs"), cap = HUI.AURA_ROW_CAP,
			perLine = PBUFF.perLine, sidePerLine = PBUFF.sidePerLine, debuff = true })
	end
	for part, b in pairs({ buffs = f.buffBlock, debuffs = f.debuffBlock }) do
		local on = GD:Get("uf1", part)
		b:SetShown(on)
		if on then PlaceAuraBlock(b, "uf1", part) end
	end
	-- (lo que no va en el marco, a su panel)
	local BF = HUI.modules.Buffs
	if BF and BF.Apply then BF:Apply() end
	self:BlizzDebuffs()
end

-- Debuffs de Blizzard (arriba a la derecha): si los pone Enso (en el marco o
-- en su panel, Buffs.lua) se esconden, para no verlos dos veces.
--  · Bloque con el contenedor del juego (Retail): fuera siempre. Las auras
--    privadas de las bandas (mecánicas de jefe) solo las dibuja el juego: van
--    en dos huecos propios junto al bloque.
--  · Bloque de respaldo (Forever: en combate no se leen las auras): fuera de
--    combate, invisible; en combate se ve el de Blizzard encima del bloque.
local dfHidden
-- Bloque que manda ahora y esquina en la que se coloca el de Blizzard (nil = ninguno)
function UF:DebuffHost()
	local GD, f = HUI.GroupDesign, self.player
	if f and f.debuffBlock and GD and GD:Get("uf1", "debuffs") then return f.debuffBlock, "TOPLEFT" end
	local BF = HUI.modules.Buffs
	if BF and BF.DebuffPanel then return BF:DebuffPanel() end
end
local function DebuffFrameAlpha(on)
	UF.dfWant = on and 1 or 0
	_G.DebuffFrame:SetAlpha(UF.dfWant)
	local b = UF:DebuffHost()
	if b and b.row then b.row:SetAlpha(on and 0 or 1) end
end
function UF:BlizzDebuffs()
	local DF = _G.DebuffFrame
	if not DF or (InCombatLockdown() and DF:IsProtected()) then return end
	local blk = self:DebuffHost()
	local own = self.player and self.player.debuffBlock
	if self.privHolder then self.privHolder:SetShown(blk ~= nil and blk == own) end
	if not (blk and blk.c) and self.dfParent then DF:SetParent(self.dfParent) self.dfParent = nil end
	if not blk then
		if self.dfWant then self.dfWant = nil DF:SetAlpha(1) end
		return
	end
	if blk.c then
		if not dfHidden then dfHidden = CreateFrame("Frame") dfHidden:Hide() end
		self.dfParent = self.dfParent or DF:GetParent()
		DF:SetParent(dfHidden)
		if blk ~= own then return end -- (el panel lleva sus propios huecos)
		-- (que nunca tumbe UF-1 / UF-2 si el juego cambia las reglas)
		local ok, err = pcall(self.PrivateDebuffs, self, blk.c)
		if not ok then HUI.db.debug = HUI.db.debug or {} HUI.db.debug.privateAuras = tostring(err) end
		return
	end
	-- respaldo (Forever)
	if not self.dfSwap then
		self.dfSwap = CreateFrame("Frame")
		self.dfSwap:RegisterEvent("PLAYER_REGEN_DISABLED")
		self.dfSwap:RegisterEvent("PLAYER_REGEN_ENABLED")
		self.dfSwap:SetScript("OnEvent", function(_, ev)
			if UF.dfWant == nil then return end
			if ev == "PLAYER_REGEN_DISABLED" then UF:PinDebuffFrame() end
			DebuffFrameAlpha(ev == "PLAYER_REGEN_DISABLED")
		end)
		hooksecurefunc(DF, "SetAlpha", function(fr, a)
			if UF.dfWant and a ~= UF.dfWant then fr:SetAlpha(UF.dfWant) end
		end)
	end
	self:PinDebuffFrame()
	DebuffFrameAlpha(InCombatLockdown() and true or false)
end
-- El de Blizzard justo sobre el bloque (antes del bloqueo de combate)
function UF:PinDebuffFrame()
	local DF = _G.DebuffFrame
	local blk, corner = self:DebuffHost()
	local host = blk and (blk.c or blk.row)
	if not (DF and host) or (InCombatLockdown() and DF:IsProtected()) then return end
	pcall(function()
		DF:ClearAllPoints()
		DF:SetPoint(corner, host, corner, 0, 0)
	end)
end
-- Auras privadas (Retail): dos huecos a la derecha del bloque del marco
function UF:PrivateDebuffs(host)
	local h = self.privHolder or HUI:CreatePrivateAuras(self.player, PBUFF.size, 4, 2)
	if not h then return end
	self.privHolder = h
	-- (Retail no deja anclar las auras privadas al contenedor de auras del
	-- juego: «would inherit forbidden aspects». Entonces van en la pantalla,
	-- en el mismo sitio, a la derecha del bloque)
	h:ClearAllPoints()
	if not pcall(h.SetPoint, h, "TOPLEFT", host, "TOPRIGHT", 6, 0) then
		h:ClearAllPoints()
		local l, b, w, hh = HUI:ScreenRect(host)
		if l then
			local sc = HUI.RelScale(h)
			pcall(h.SetPoint, h, "TOPLEFT", UIParent, "BOTTOMLEFT", (l + w + 6) / sc, (b + hh) / sc)
		end
	end
	h:Show()
end

local GD_NAMES = { tot = "TARGET", pet = "WOLF", focus = "FOCUS" }
local CAST_FAKE = { cast_player = { 136243, "FROSTBOLT", "1.4" }, cast_target = { 136197, "SHADOW BOLT", "2.1" },
	cast_focus = { 135808, "PYROBLAST", "3.0" } }
-- Barra de lanzamiento de muestra (diseñadores LANZAMIENTO y UF)
function UF:NewCastPreview(parent, kind)
	local w, h = self:CastSize(self.CAST_KINDS[kind])
	local cb = HUI:CreateCastBar(parent, w, h, 10)
	cb.isPreview, cb.isCastBar, cb.castKind = true, true, kind
	if kind == "cast_focus" then cb.bWhichFixed = "focus" end
	cb:SetScript("OnUpdate", nil)
	cb.Clear = function() end
	local fk = CAST_FAKE[kind]
	cb.icon:SetTexture(fk[1])
	cb.text:SetText(fk[2])
	cb.time:SetText(fk[3])
	cb.bar:SetMinMaxValues(0, 1)
	cb.bar:SetValue(0.6)
	cb.barBG:SetVertexColor(unpack(C.bgHi))
	cb.bar:GetStatusBarTexture():SetVertexColor(0.33, 0.62, 0.36)
	if cb.cream then cb.cream:SetAlpha(1) end
	cb.shield:SetAlpha(1)
	cb:Show()
	self:PaintCastPreview(cb, kind)
	return cb
end

function UF:PaintCastPreview(f, kind)
	local which = self.CAST_KINDS[kind]
	local w, h = self:CastSize(which)
	if which == "focus" and self.focusCast then w, h = self.focusCast:GetSize() end
	if math.abs(f:GetWidth() - w) > 0.5 or math.abs(f:GetHeight() - h) > 0.5 then
		f:SetSize(w, h)
		f:Resize(nil, h)
	end
	local on = IsDiamond()
	if f.bOn ~= on and (on or f.bParts) then
		self:StyleCast(f, which == "target", on)
	elseif f.bOn then
		self:LayoutCast(f)
	else
		self:ApplyCastDesign(f, kind, true)
	end
	HUI:ApplyFontScale(f, HUI.db.unitframes["fontCast_" .. which] or 1)
end

function UF:CreateGDPreview(parent, kind)
	self.gdPreviews = self.gdPreviews or {}
	if self.CAST_KINDS[kind] then
		local cb = self:NewCastPreview(parent, kind)
		self.gdPreviews[kind] = cb
		return cb
	end
	local f = CreateFrame("Frame", nil, parent)
	f.isGDPreview, f.huiCode = true, "PREVIEW"
	if kind == "boss" then
		f:SetSize(BOSS_W, BOSS_H)
		UF.SkinBoss(f, 1)
		f.name:SetText(BOSS_FAKE[1][1])
		f.hp:SetMinMaxValues(0, 100)
		f.hp:SetValue(BOSS_FAKE[1][2])
		f.pct:SetText(BOSS_FAKE[1][2])
		f.led:SetState("alert")
		local cb = f.cast
		cb.icon:SetTexture(136197)
		cb.text:SetText("CASTING")
		cb.time:SetText("1.5")
		cb.bar:SetMinMaxValues(0, 1)
		cb.bar:SetValue(0.55)
		cb.barBG:SetVertexColor(unpack(C.bgHi))
		cb.bar:GetStatusBarTexture():SetVertexColor(0.33, 0.62, 0.36)
		if cb.cream then cb.cream:SetAlpha(1) end
		cb.shield:SetAlpha(0)
		cb:Show()
		-- la barra de muestra no se apaga sola
		cb.Clear = function() end
	else
		f.unit = ({ tot = "targettarget", pet = "pet", focus = "focus" })[kind]
		f:SetSize(kind == "tot" and TOT_W or MINI_W, kind == "tot" and TOT_H or MINI_H)
	end
	self.gdPreviews[kind] = f
	self:PaintGDPreview(kind)
	return f
end

function UF:PaintGDPreview(kind)
	local f = self.gdPreviews and self.gdPreviews[kind]
	if not f then return end
	if self.CAST_KINDS[kind] then return self:PaintCastPreview(f, kind) end
	if kind ~= "boss" then
		local real = self:GDFrames(kind)[1]
		if real then f:SetSize(real:GetWidth(), real:GetHeight()) end
		self:ApplyMiniShape(f)
		f.name:SetText(GD_NAMES[kind])
		f.hp:SetMinMaxValues(0, 1)
		f.hp:SetValue(0.7)
		f.hp:SetStatusBarColor(unpack(HEALTH))
		f.hpText:SetText("70%")
		f.led:SetState(kind == "tot" and "alert" or "on")
		local sk = f.skins and f.skins.DIAMOND
		if f.shape == "DIAMOND" and sk then
			Gradient(f.hp, false)
			PaintPortrait(sk, "player")
		end
	end
	HUI.GroupDesign:Apply(f, kind, true)
end

-- HUB-1 > STYLE > ICONOS DE CLASE: repintar los rombos al cambiar de paquete
HUI:OnIconPack(function() if UF.LayoutPorts and UF.player then UF:LayoutPorts() end end)

-- Círculo: repintar el icono de reposo al cambiar el paquete de STYLE
HUI:OnIconPack(function() if UF.circle and UF.CircleApply then UF:CircleApply() end end)
