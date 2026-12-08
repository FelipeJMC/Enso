-- HardwareUI · Placas de nombre "nav tape"
--
--              28 YD
--   |  |  |  |  ┃  |  |  |  |  |  |      ← regla (solo en tu objetivo)
--  ● LV 21  ROTTING SLIME          HP
--  ••••••••••••••••••••••••••·········     ← vida punteada
--
-- Aggro: a la derecha de la placa, a quién ataca el enemigo; a la izquierda,
-- una franja con TU amenaza (ver NP:UpdateAggro).
--
-- Ponemos un marco propio en cada placa y dejamos invisible el de Blizzard.
-- Las placas "forbidden" (aliados dentro de instancias) no son accesibles
-- para addons y se quedan como las dibuja Blizzard.
--
-- Distancia: escalones con los hechizos de TU libro (C_Spell.IsSpellInRange
-- no devuelve valores secretos en 12.x). Solo hechizos dañinos sin alcance
-- mínimo, para que el escalón sea fiable.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local NP = HUI:NewModule("Nameplates")

local W, BAR_H = 180, 3
local TICKS = 21

local IsSecret = issecretvalue or function() return false end

-- Colores de la franja de amenaza (CreateColor: valen para *FromBoolean)
local RED    = CreateColor(C.accent[1], C.accent[2], C.accent[3], 1)
local ORANGE = CreateColor(1, 0.55, 0.1, 1)
local YELLOW = CreateColor(C.warn[1], C.warn[2], C.warn[3], 1)
local GREEN  = CreateColor(C.led[1], C.led[2], C.led[3], 1)
local NONE   = CreateColor(0, 0, 0, 0)

local plateFrames = setmetatable({}, { __mode = "k" }) -- placa -> nuestro marco
local active = {}                                      -- unidad -> nuestro marco
local killed = setmetatable({}, { __mode = "k" })

---------------------------------------------------------------------------
-- Ayudas seguras
---------------------------------------------------------------------------
local function SafeUpper(s)
	local ok, r = pcall(string.upper, s)
	return ok and r or s
end

local function SafeBool(fn, ...)
	local ok, r = pcall(fn, ...)
	if not ok then return false end
	local ok2, b = pcall(function() return r and true or false end)
	return ok2 and b
end

local function Reaction(unit)
	if SafeBool(UnitIsTapDenied, unit) then return { 0.5, 0.5, 0.5, 1 } end
	-- UNIT FRAMES > BARRAS DE VIDA = CLASE / REACCIÓN: los jugadores con su color de clase
	if HUI.db.style and HUI.db.style.health == "CLASS" and SafeBool(UnitIsPlayer, unit) then
		local ok, c = pcall(function()
			local _, class = UnitClass(unit)
			local col = class and RAID_CLASS_COLORS[class]
			return col and { col.r, col.g, col.b, 1 }
		end)
		if ok and c then return c end
	end
	if SafeBool(UnitIsFriend, "player", unit) then return C.led end
	local ok, r = pcall(UnitReaction, unit, "player")
	local ok2, kind = pcall(function()
		if not r then return "warn" end
		if r <= 3 then return "alert" elseif r == 4 then return "warn" end
		return "on"
	end)
	kind = (ok and ok2) and kind or "warn"
	return (kind == "alert" and C.accent) or (kind == "warn" and C.warn) or C.led
end

---------------------------------------------------------------------------
-- Distancia por escalones (libro de hechizos)
---------------------------------------------------------------------------
local steps = {} -- { { range = yardas (0 = cuerpo a cuerpo), spells = {ids} }, ... }

function NP:BuildRangeSteps()
	wipe(steps)
	if not (C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines) then return end
	local byRange = {}
	local bank = Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
	for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
		local info = C_SpellBook.GetSpellBookSkillLineInfo(line)
		if info and not info.shouldHide then
			for i = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
				local item = C_SpellBook.GetSpellBookItemInfo(i, bank)
				local id = item and item.spellID
				local isSpell = not Enum.SpellBookItemType or item.itemType == Enum.SpellBookItemType.Spell
				if id and isSpell and not item.isPassive
					and C_Spell.IsSpellHarmful and C_Spell.IsSpellHarmful(id)
					and C_Spell.SpellHasRange and C_Spell.SpellHasRange(id) then
					local si = C_Spell.GetSpellInfo(id)
					local r
					if si and (si.minRange or 0) == 0 then
						r = math.floor(si.maxRange or 0)
						if r <= 5 then r = 0 end -- alcance de cuerpo a cuerpo
						if r > 50 then r = nil end -- alcances enormes (100 yd) estropean la regla
					end
					if r then
						byRange[r] = byRange[r] or {}
						if #byRange[r] < 3 then table.insert(byRange[r], id) end
					end
				end
			end
		end
	end
	for r, ids in pairs(byRange) do table.insert(steps, { range = r, spells = ids }) end
	table.sort(steps, function(a, b) return a.range < b.range end)
end

-- Devuelve: texto, fracción 0..1 para la regla
local function RangeTo(unit)
	if #steps == 0 then return nil end
	for _, s in ipairs(steps) do
		local inRange = false
		for _, id in ipairs(s.spells) do
			if C_Spell.IsSpellInRange(id, unit) == true then inRange = true break end
		end
		if inRange then
			local maxR = steps[#steps].range
			if s.range == 0 then return "MELEE", 0 end
			return s.range .. " YD", maxR > 0 and (s.range / maxR) or 0
		end
	end
	return steps[#steps].range .. "+ YD", 1
end

---------------------------------------------------------------------------
-- Marco propio
---------------------------------------------------------------------------
---------------------------------------------------------------------------
-- Flechas del objetivo, dibujadas con líneas y texturas (sin archivos).
-- dir = 1 apunta a la derecha (va a la izquierda de la placa), -1 al revés.
-- Estilos (HUB-1 > NAMEPLATES): CHEVRON ">", DOUBLE ">>", ARROW "-->",
-- TRIANGLE (relleno). Colores: blanco, acento, amarillo, verde, tu clase.
---------------------------------------------------------------------------
local ARROW_W, ARROW_H = 24, 18

-- Segmentos { x1, y1, x2, y2, grosor } con la punta hacia la derecha
local SHAPES = {
	CHEVRON = { { -4, 8, 6, 0, 3 }, { -4, -8, 6, 0, 3 } },
	DOUBLE  = { { -10, 7, -2, 0, 2.5 }, { -10, -7, -2, 0, 2.5 }, { 1, 7, 9, 0, 2.5 }, { 1, -7, 9, 0, 2.5 } },
	ARROW   = { { -11, 0, 8, 0, 2.5 }, { 1, 6, 9, 0, 2.5 }, { 1, -6, 9, 0, 2.5 } },
}

local function ArrowColor(key)
	if key == "ACCENT" then return C.accent end
	if key == "YELLOW" then return C.warn end
	if key == "GREEN" then return C.led end
	if key == "CLASS" then
		local _, cls = UnitClass("player")
		local cc = cls and RAID_CLASS_COLORS[cls]
		if cc then return { cc.r, cc.g, cc.b, 1 } end
	end
	return { 1, 1, 1, 1 }
end

local function DrawArrow(a, style, colorKey)
	if a.style == style and a.colorKey == colorKey then return end
	a.style, a.colorKey = style, colorKey
	local col, dir = ArrowColor(colorKey), a.dir
	for _, ln in ipairs(a.lines) do ln:Hide() end
	for _, t in ipairs(a.cols) do t:Hide() end
	if style == "TRIANGLE" then
		-- Columnas de 2 px cada vez más bajas hasta la punta
		local i = 0
		for x = -7, 7, 2 do
			i = i + 1
			local t = a.cols[i]
			if not t then
				t = a:CreateTexture(nil, "OVERLAY")
				t:SetTexture(M.white)
				a.cols[i] = t
			end
			local h = math.max(1, 16 * (7 - x) / 14)
			t:ClearAllPoints()
			t:SetSize(2, h)
			t:SetPoint("CENTER", a, "CENTER", x * dir, 0)
			t:SetVertexColor(col[1], col[2], col[3], 1)
			t:Show()
		end
		return
	end
	for i, seg in ipairs(SHAPES[style] or SHAPES.CHEVRON) do
		local ln = a.lines[i]
		if not ln then
			ln = a:CreateLine(nil, "OVERLAY")
			a.lines[i] = ln
		end
		ln:SetColorTexture(col[1], col[2], col[3], 1)
		ln:SetThickness(seg[5])
		ln:SetStartPoint("CENTER", a, seg[1] * dir, seg[2])
		ln:SetEndPoint("CENTER", a, seg[3] * dir, seg[4])
		ln:Show()
	end
end

local function NewArrow(parent, dir)
	local a = CreateFrame("Frame", nil, parent)
	a:SetSize(ARROW_W, ARROW_H)
	a.dir, a.lines, a.cols = dir, {}, {}
	local ag = a:CreateAnimationGroup()
	ag:SetLooping("BOUNCE")
	local t = ag:CreateAnimation("Translation")
	t:SetOffset(4 * dir, 0)
	t:SetDuration(0.45)
	t:SetSmoothing("IN_OUT")
	a.anim = ag
	a:SetScript("OnShow", function(self) if self.animate then ag:Play() end end)
	a:SetScript("OnHide", function() ag:Stop() end)
	a:Hide()
	return a
end

-- ¿Auras secretas ahora mismo? (Forever/Midnight en combate)
local function AurasSecret()
	if C_Secrets and C_Secrets.ShouldAurasBeSecret then
		local ok, v = pcall(C_Secrets.ShouldAurasBeSecret)
		return ok and v == true
	end
	return false
end

-- Fila de debuffs de la placa de Blizzard (oculta con alfa 0): visible o no
-- ignorando el alfa de su marco. Devuelve el nombre del campo si existe.
local BLIZZ_AURA_KEYS = { "AurasFrame", "BuffFrame", "DebuffFrame" }
local function BlizzAuras(f, on)
	local plate = f:GetParent()
	local uf = plate and plate.UnitFrame
	if not uf then return end
	for _, k in ipairs(BLIZZ_AURA_KEYS) do
		local bf = uf[k]
		if bf and not (bf.IsForbidden and bf:IsForbidden()) then
			pcall(bf.SetIgnoreParentAlpha, bf, on and true or false)
			if on then pcall(bf.SetAlpha, bf, 1) end
			return on and k or nil
		end
	end
end

local function CreatePlateFrame(plate)
	local f = CreateFrame("Frame", nil, plate)
	f:SetSize(W, 24)
	f:SetPoint("CENTER", plate, "CENTER", 0, 0)
	HUI:CreateBackground(f)
	HUI:CreateBorder(f)

	f.led = HUI:CreateLED(f)
	f.led:SetPoint("TOPLEFT", 6, -6)
	f.lvl = HUI:CreateText(f, 8, C.dim)
	f.lvl:SetPoint("LEFT", f.led, "RIGHT", 4, 0)
	f.name = HUI:CreateText(f, 10, C.text, true)
	f.name:SetPoint("LEFT", f.lvl, "RIGHT", 5, 0)
	f.name:SetWidth(W - 70)
	f.name:SetJustifyH("LEFT")
	local hp = HUI:CreateText(f, 7, C.dim)
	hp:SetPoint("TOPRIGHT", -6, -5)
	hp:SetText("HP")
	f.hpLabel = hp

	-- Aggro: a quién ataca (a la derecha de la placa) y franja con TU amenaza
	f.aggro = HUI:CreateText(f, 9, C.text, true)
	f.aggro:SetPoint("LEFT", f, "RIGHT", 5, 0)
	f.aggro:SetWidth(90)
	f.aggro:SetJustifyH("LEFT")
	f.aggro:Hide()
	f.threat = f:CreateTexture(nil, "OVERLAY")
	f.threat:SetTexture(M.white)
	f.threat:SetPoint("TOPRIGHT", f, "TOPLEFT", -1, 0)
	f.threat:SetPoint("BOTTOMRIGHT", f, "BOTTOMLEFT", -1, 0)
	f.threat:SetWidth(3)
	f.threat:Hide()

	-- Vida punteada: barra + separadores repetidos del color del fondo
	f.hp = CreateFrame("StatusBar", nil, f)
	f.hp:SetPoint("BOTTOMLEFT", 6, 5)
	f.hp:SetPoint("BOTTOMRIGHT", -6, 5)
	f.hp:SetHeight(BAR_H)
	f.hp:SetStatusBarTexture(M.white)
	local bg = f.hp:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetTexture(M.white)
	bg:SetVertexColor(C.ink[1], C.ink[2], C.ink[3], 0.08)
	local gaps = f.hp:CreateTexture(nil, "OVERLAY")
	gaps:SetTexture(M.path .. [[Textures\gaps.tga]], "REPEAT", "CLAMP")
	gaps:SetHorizTile(true)
	gaps:SetVertexColor(unpack(C.bg))
	gaps:SetAllPoints()
	-- Franja de aviso: mob muy por encima de tu nivel (naranja/rojo)
	f.danger = f:CreateTexture(nil, "OVERLAY")
	f.danger:SetTexture(M.white)
	f.danger:SetPoint("TOPLEFT", f.hp, "BOTTOMLEFT", 0, -1)
	f.danger:SetPoint("TOPRIGHT", f.hp, "BOTTOMRIGHT", 0, -1)
	f.danger:SetHeight(2)
	f.danger:Hide()

	-- Tus debuffs sobre la placa
	-- 12.1: contenedor de Blizzard (temporizador en combate). Si no está
	-- disponible, nuestra fila anterior como respaldo. Misma interfaz: Update/Clear.
	-- Va dentro de un marco intermedio a propósito: sus botones son de Blizzard
	-- y están vetados a los addons. Otros addons (p. ej. OneForAll) recorren
	-- los hijos de la placa hasta 3 niveles buscando la barra de vida y, si
	-- llegaban a esos botones, fallaban ("forbidden object"). Así quedan en el
	-- 4.º nivel, fuera de su alcance, y lo primero que encuentran es f.hp.
	local deep = CreateFrame("Frame", nil, f)
	deep:SetAllPoints(f)
	local c = HUI:CreateAuraContainer(deep, { filter = "HARMFUL|PLAYER", size = 18, max = 7, perLine = 7, debuff = true })
	if c then
		f.auras = {
			managed = true,
			container = c,
			Update = function(self, unit)
				-- El token de placa se reutiliza (nameplate3 = otro bicho): siempre
				-- apagar, cambiar de unidad y volver a encender para que el
				-- contenedor registre UNIT_AURA de la unidad nueva y se rellene.
				-- Los fallos se guardan para /hui np auras.
				self.unit = unit
				local errs = {}
				local function Try(name, fn, ...)
					if not fn then errs[#errs + 1] = name .. "=nil" return end
					local ok, e = pcall(fn, c, ...)
					if not ok then errs[#errs + 1] = name .. ": " .. tostring(e) end
				end
				Try("SetEnabled(false)", c.SetEnabled, false)
				Try("SetUnit", c.SetUnit, unit)
				Try("SetEnabled(true)", c.SetEnabled, true)
				if c.UpdateAllAuras then Try("UpdateAllAuras", c.UpdateAllAuras) end
				c:Show()
				self.errs = errs
			end,
			Clear = function(self)
				self.unit = nil
				pcall(c.SetEnabled, c, false)
			end,
		}
		c:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 0, 3)
	else
		-- Forever 1.60: sin contenedor de Blizzard y con auras SECRETAS en
		-- combate (consultarlas da error). Fuera de combate, nuestra fila; en
		-- combate se deja ver solo la fila de debuffs de la placa de Blizzard
		-- (su código sí puede leerlas), aunque el resto siga invisible.
		local row = HUI:CreateAuraRow(f, { size = 18, max = 7, filter = "HARMFUL|PLAYER" })
		row:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 0, 3)
		local rowUpdate, rowClear = row.Update, row.Clear
		row.Update = function(self, unit)
			local secret = AurasSecret()
			if not secret then
				rowUpdate(self, unit)
				for _, e in ipairs(self.errs or {}) do
					if tostring(e):find("secret") then secret = true break end
				end
			end
			if secret then rowClear(self) end
			self.blizz = BlizzAuras(f, secret)
		end
		row.Clear = function(self)
			rowClear(self)
			BlizzAuras(f, false)
		end
		f.auras = row
	end

	-- Regla "nav tape" encima de las auras (solo objetivo)
	local tape = CreateFrame("Frame", nil, f)
	tape:SetSize(W - 12, 10)
	tape:SetPoint("BOTTOM", f, "TOP", 0, 26)
	tape.ticks = {}
	for i = 0, TICKS - 1 do
		local t = tape:CreateTexture(nil, "ARTWORK")
		t:SetTexture(M.white)
		t:SetVertexColor(C.ink[1], C.ink[2], C.ink[3], 0.45)
		local major = (i % 5 == 0)
		t:SetSize(1, major and 6 or 3)
		t:SetPoint("BOTTOMLEFT", (W - 12) * i / (TICKS - 1), 0)
		tape.ticks[i + 1] = t
	end
	tape.pointer = tape:CreateTexture(nil, "OVERLAY")
	tape.pointer:SetTexture(M.white)
	tape.pointer:SetVertexColor(unpack(C.led))
	tape.pointer:SetSize(2, 10)
	tape.label = HUI:CreateText(tape, 10, C.text, true)
	tape.label:SetPoint("BOTTOM", tape.pointer, "TOP", 0, 2)
	tape:Hide()
	f.tape = tape

	-- Flechas a los costados del objetivo
	f.arrowL = NewArrow(f, 1)
	f.arrowL:SetPoint("RIGHT", f, "LEFT", -7, 0)
	f.arrowR = NewArrow(f, -1)
	f.arrowR:SetPoint("LEFT", f, "RIGHT", 7, 0)

	-- Barra de lanzamiento bajo la placa
	f.cast = HUI:CreateCastBar(f, W, 22, 8)
	f.cast:SetPoint("TOP", f, "BOTTOM", 0, -2)
	-- KICK: interrumpible en naranja con marco y pestaña; si no, rayas y escudo
	f.cast:EnableKickStyle()

	f.sizeW, f.sizeH = W, 24
	return f
end

-- Ancho y alto de la placa (HUB-1 > NAMEPLATES; en vivo). El alto engorda
-- la barra de vida; la regla, el nombre y el lanzamiento siguen al ancho.
local function SizePlate(f)
	local cfg = HUI.db.nameplates
	local w, h = cfg.width or W, cfg.height or 24
	if f.sizeW == w and f.sizeH == h then return end
	f.sizeW, f.sizeH = w, h
	f:SetSize(w, h)
	f.name:SetWidth(w - 70)
	f.hp:SetHeight(math.max(2, BAR_H + h - 24))
	local tw = w - 12
	f.tape:SetWidth(tw)
	for i, t in ipairs(f.tape.ticks) do
		t:SetPoint("BOTTOMLEFT", tw * (i - 1) / (TICKS - 1), 0)
	end
	f.cast:Resize(w)
end

-- El marco de Blizzard de cada placa sale de un pool: lo dejamos invisible
-- (salvo en las placas de objetos "solo widgets": esas las deja a Blizzard)
local function HideBlizzard(plate)
	local uf = plate and plate.UnitFrame
	if not uf then return end
	uf.huiAllow = plate.huiWidgetsOnly or nil
	if not killed[uf] then
		killed[uf] = true
		hooksecurefunc(uf, "SetAlpha", function(frame, a)
			if a ~= 0 and killed[frame] and not frame.huiAllow then frame:SetAlpha(0) end
		end)
	end
	uf:SetAlpha(uf.huiAllow and 1 or 0)
end

-- Piezas de la placa de Blizzard que IGNORAN el alfa de su marco: con el
-- marco a alfa 0 se siguen viendo (el recuadro translúcido bajo algunas
-- placas). En Forever se salta la fila de debuffs de Blizzard (se usa a
-- propósito en combate). Se respeta la marca de banda (no tenemos otra).
local unescaped = setmetatable({}, { __mode = "k" })
local function Contain(frame)
	if unescaped[frame] then return end
	unescaped[frame] = true
	pcall(frame.SetIgnoreParentAlpha, frame, false)
	hooksecurefunc(frame, "SetIgnoreParentAlpha", function(s, v)
		if v == true then pcall(s.SetIgnoreParentAlpha, s, false) end
	end)
end

-- ¿true de verdad? (en instancias puede llegar un secreto: no se evalúa)
local IsSecretV = issecretvalue or function() return false end
local function IsTrue(ok, v) return ok and not IsSecretV(v) and v == true end

-- Valor no secreto o nil
local function SafeVal(fn, ...)
	if not fn then return nil end
	local ok, v = pcall(fn, ...)
	if ok and not IsSecretV(v) then return v end
end

-- ¿Objeto con placa (silla, asiento, objeto del escenario)? No se puede
-- atacar, no es un jugador y: es objeto del juego, tiene asientos (las
-- sillas donde te sientas son "vehículos") o no tiene nivel ni tipo.
local function IsObjectUnit(unit)
	if SafeBool(UnitIsPlayer, unit) or SafeBool(UnitCanAttack, "player", unit) then return false end
	if UnitIsGameObject and SafeBool(UnitIsGameObject, unit) then return true end
	local seats = SafeVal(UnitVehicleSeatCount, unit)
	if type(seats) == "number" and seats > 0 then return true end
	local lvl = SafeVal(UnitLevel, unit)
	local ct = SafeVal(UnitCreatureType, unit)
	if lvl == -1 and (ct == nil or ct == "") then return true end
	return false
end
NP.IsObjectUnit = IsObjectUnit

-- Forever: la fila de auras de Blizzard se deja ver A PROPÓSITO en combate
-- (BlizzAuras); esa no se contiene ni se recorre
local function IsBlizzAuraFrame(uf, ch)
	if not HUI.IS_FOREVER then return false end
	for _, k in ipairs(BLIZZ_AURA_KEYS) do
		if uf[k] == ch then return true end
	end
	return false
end

local function SweepEscapes(uf, depth, out)
	if not uf or depth > 3 then return end
	if uf.IsForbidden and uf:IsForbidden() then return end
	for _, ch in ipairs({ uf:GetChildren() }) do
		if not (ch.IsForbidden and ch:IsForbidden()) and ch ~= uf.RaidTargetFrame and not IsBlizzAuraFrame(uf, ch) then
			local ok, ign = pcall(ch.IsIgnoringParentAlpha, ch)
			if IsTrue(ok, ign) then
				Contain(ch)
				if out then out[#out + 1] = ch end
			end
			SweepEscapes(ch, depth + 1, out)
		end
	end
	for _, r in ipairs({ uf:GetRegions() }) do
		local ok, ign = pcall(r.IsIgnoringParentAlpha, r)
		if IsTrue(ok, ign) and not unescaped[r] then
			unescaped[r] = true
			pcall(r.SetIgnoreParentAlpha, r, false)
			if out then out[#out + 1] = r end
		end
	end
end

---------------------------------------------------------------------------
-- Actualización
---------------------------------------------------------------------------
function NP:UpdateHealth(f)
	local u = f.unit
	f.hp:SetMinMaxValues(0, UnitHealthMax(u))
	f.hp:SetValue(UnitHealth(u))
end

-- Color del nivel según la dificultad (como el juego): gris = no da
-- experiencia, verde, amarillo, naranja, rojo = muy por encima de ti.
-- "LV ??" (calavera) va siempre en rojo. Devuelve r, g, b y si es gris.
local function GrayLevel(p)
	if GetQuestGreenRange then
		local ok, range = pcall(GetQuestGreenRange)
		if ok and type(range) == "number" then return p - range - 1 end
	end
	-- Fórmula clásica de "no da experiencia"
	if p <= 5 then return 0 end
	if p <= 39 then return p - math.floor(p / 10) - 5 end
	if p <= 59 then return p - math.floor(p / 5) - 1 end
	return p - 9
end

local function LevelColor(u, lvl)
	if lvl <= 0 then return 1, 0.1, 0.1, "red" end
	-- Retail escala niveles (Chromie, etc.): nivel efectivo; Forever: el real
	local p = UnitLevel("player")
	if not HUI.IS_FOREVER and UnitEffectiveLevel then p = UnitEffectiveLevel("player") or p end
	-- Sin experiencia: lo decide el juego si puede (retail escala niveles)
	local gray
	if UnitIsTrivial then
		local ok, t = pcall(UnitIsTrivial, u)
		if ok and type(t) == "boolean" then gray = t end
	end
	if gray == nil then gray = lvl <= GrayLevel(p) end
	if gray then return 0.55, 0.55, 0.55, "gray" end
	-- Reglas del juego (no usamos GetCreatureDifficultyColor: en Forever da
	-- colores que no cuadran, p. ej. naranja para un mob 3 niveles por debajo)
	local d = lvl - p
	if d >= 5 then return 1, 0.1, 0.1, "red"
	elseif d >= 3 then return 1, 0.5, 0.25, "orange"
	elseif d >= -2 then return 1, 0.82, 0, "yellow" end
	return 0.25, 0.75, 0.25, "green"
end

function NP:UpdateInfo(f)
	local u = f.unit
	f.name:SetText(SafeUpper(UnitName(u)))
	local lvl = UnitLevel(u)
	local ok, txt = pcall(function() return (lvl and lvl > 0) and ("LV " .. lvl) or "LV ??" end)
	-- Rare / élite / jefe: sufijo de color (LV 62+, LV 62 R, LV ?? B) y borde
	local cl = HUI:GetClassification(u)
	f.classif = cl
	if ok and cl then txt = txt .. " |cff" .. cl.hex .. cl.short .. "|r" end
	f.lvl:SetText(ok and txt or "")
	-- Dificultad (solo PNJ/mobs, no jugadores):
	--  · nivel y LED con el color de dificultad
	--  · gris (no da experiencia): nombre y barra de vida en gris
	--  · naranja/rojo (peligroso): franja de aviso bajo la barra
	-- La barra conserva el color de reacción (rojo = hostil) en lo demás.
	local cok, r, g, b, cat = pcall(LevelColor, u, lvl)
	local diff = cok and r and not SafeBool(UnitIsPlayer, u)
	local foe = diff and not SafeBool(UnitIsFriend, "player", u)
	if diff then
		f.lvl:SetTextColor(r, g, b)
		f.name:SetTextColor(unpack(cat == "gray" and { 0.55, 0.55, 0.55 } or C.text))
	else
		f.lvl:SetTextColor(unpack(C.dim))
		f.name:SetTextColor(unpack(C.text))
	end
	self:UpdateTarget(f)
	local col = Reaction(u)
	if foe and cat == "gray" then col = { 0.42, 0.42, 0.42 } end
	f.hp:SetStatusBarColor(col[1], col[2], col[3])
	if diff then f.led:SetVertexColor(r, g, b) else f.led:SetVertexColor(col[1], col[2], col[3]) end
	if foe and (cat == "orange" or cat == "red") then
		f.danger:SetVertexColor(r, g, b)
		f.danger:Show()
	else
		f.danger:Hide()
	end
end

function NP:UpdateTarget(f)
	local isTarget = SafeBool(UnitIsUnit, f.unit, "target")
	f.isTarget = isTarget
	local cl = f.classif
	for _, line in ipairs(f.huiBorder) do
		if isTarget then line:SetVertexColor(unpack(C.accent))
		elseif cl then line:SetVertexColor(cl.r, cl.g, cl.b, 1)
		else line:SetVertexColor(unpack(C.border)) end
	end
	f.tape:SetShown(isTarget and #steps > 0)
	f:SetFrameLevel(isTarget and 20 or 5)
	self:ApplyLook(f)
	if isTarget then self:UpdateRange(f) end
end

---------------------------------------------------------------------------
-- Aggro
--  · texto: el objetivo del enemigo (quien tiene el aggro), color de clase;
--    "TÚ" si eres tú.
--  · franja izquierda: tu amenaza sobre ese enemigo. Si no eres tanque:
--    rojo = te pega a ti, naranja = a punto de quitárselo, amarillo = alta.
--    Si eres tanque, al revés: verde = lo tienes, naranja/rojo = se te escapa.
-- Midnight: si el juego da valores secretos se pinta con *FromBoolean
-- (el juego decide el color) y el nombre se pasa tal cual a SetText.
---------------------------------------------------------------------------
local function IAmTank()
	if UnitGroupRolesAssigned then
		local ok, r = pcall(UnitGroupRolesAssigned, "player")
		if ok and r == "TANK" then return true end
	end
	if GetSpecialization and GetSpecializationRole then
		local spec = GetSpecialization()
		if spec and GetSpecializationRole(spec) == "TANK" then return true end
	end
	return false
end

local tank = false

local function HideAggro(f)
	f.aggro:Hide()
	f.threat:Hide()
end

function NP:UpdateAggro(f)
	local u = f.unit
	if not u or (HUI.db.nameplates and HUI.db.nameplates.aggro == false)
		or not SafeBool(UnitCanAttack, "player", u) or not SafeBool(UnitAffectingCombat, u) then
		return HideAggro(f)
	end
	local tu = u .. "target"
	if not SafeBool(UnitExists, tu) then return HideAggro(f) end

	-- ¿A quién ataca?
	local okMe, me = pcall(UnitIsUnit, tu, "player")
	local secretMe = okMe and IsSecret(me)
	local isMe = okMe and not secretMe and me == true
	if isMe then
		f.aggro:SetText(L["TÚ"])
		local col = tank and C.led or C.accent
		f.aggro:SetTextColor(col[1], col[2], col[3])
	else
		local ok, name = pcall(UnitName, tu)
		if not ok then return HideAggro(f) end
		f.aggro:SetText(SafeUpper(name))
		local okC, _, cls = pcall(UnitClass, tu)
		local cc = okC and cls and not IsSecret(cls) and RAID_CLASS_COLORS[cls]
		if cc then f.aggro:SetTextColor(cc.r, cc.g, cc.b) else f.aggro:SetTextColor(unpack(C.text)) end
	end
	f.aggro:Show()

	-- Tu amenaza
	local ok, status = pcall(UnitThreatSituation, "player", u)
	if ok and not IsSecret(status) and status ~= nil then
		local col
		if tank then
			col = (status == 3 and GREEN) or (status == 2 and ORANGE) or RED
		else
			col = (status == 3 and RED) or (status == 2 and ORANGE) or (status == 1 and YELLOW) or nil
		end
		if col then
			f.threat:SetVertexColor(col:GetRGBA())
			f.threat:Show()
		else
			f.threat:Hide()
		end
	elseif secretMe and f.threat.SetVertexColorFromBoolean then
		-- Sin nivel de amenaza: al menos "te ataca a ti / a otro"
		if tank then f.threat:SetVertexColorFromBoolean(me, GREEN, RED)
		else f.threat:SetVertexColorFromBoolean(me, RED, NONE) end
		f.threat:Show()
	elseif okMe and not secretMe then
		local col = tank and (isMe and GREEN or RED) or (isMe and RED or nil)
		if col then f.threat:SetVertexColor(col:GetRGBA()) f.threat:Show() else f.threat:Hide() end
	else
		f.threat:Hide()
	end
end

-- Tamaño, flechas y atenuado (HUB-1 > NAMEPLATES; en vivo)
function NP:ApplyLook(f)
	local cfg = HUI.db.nameplates
	local isTarget = f.isTarget
	local scale = cfg.scale or 1
	if isTarget then scale = scale * (cfg.targetScale or 1.1) end
	f:SetScale(scale)
	SizePlate(f)
	local arrows = isTarget and cfg.arrows ~= false
	for _, a in ipairs({ f.arrowL, f.arrowR }) do
		if arrows then
			DrawArrow(a, cfg.arrowStyle or "CHEVRON", cfg.arrowColor or "WHITE")
			local animate = cfg.arrowAnim ~= false
			if a.animate ~= animate then
				a.animate = animate
				if animate and a:IsShown() then a.anim:Play() elseif not animate then a.anim:Stop() end
			end
		end
		a:SetShown(arrows)
	end
	f.aggro:ClearAllPoints()
	f.aggro:SetPoint("LEFT", f, "RIGHT", arrows and (ARROW_W + 12) or 5, 0)
	local dim = cfg.dimOthers and not isTarget and UnitExists("target")
	f:SetAlpha(dim and 0.45 or 1)
end

function NP:RefreshColors()
	for _, f in pairs(active) do self:UpdateInfo(f) end
end

function NP:ApplySettings()
	for _, f in pairs(active) do self:UpdateTarget(f) self:UpdateAggro(f) end
end

function NP:UpdateRange(f)
	local txt, frac = RangeTo(f.unit)
	if not txt then f.tape:Hide() return end
	f.tape.label:SetText(txt)
	f.tape.pointer:ClearAllPoints()
	f.tape.pointer:SetPoint("BOTTOM", f.tape, "BOTTOMLEFT", ((f.sizeW or W) - 12) * frac, 0)
	f.tape.pointer:SetVertexColor(unpack(frac == 0 and C.led or frac >= 1 and C.accent or C.warn))
end

function NP:OnAdded(unit)
	if SafeBool(UnitIsUnit, unit, "player") then return end -- barra personal: no tocar
	local plate = C_NamePlate.GetNamePlateForUnit(unit)
	if not plate then return end
	-- Objetos con "placa" (sillas, objetos interactivos, barras de progreso):
	-- el juego los marca como SOLO WIDGETS. Ni nombre ni vida: no ponemos la
	-- nuestra y la de Blizzard enseña solo su widget, como sin addons.
	plate.huiWidgetsOnly = (UnitNameplateShowsWidgetsOnly and SafeBool(UnitNameplateShowsWidgetsOnly, unit))
		or IsObjectUnit(unit) or nil

	if not plateFrames[plate] then
		plateFrames[plate] = CreatePlateFrame(plate)
		if plate.AcquireUnitFrame then
			hooksecurefunc(plate, "AcquireUnitFrame", HideBlizzard)
		end
	end
	HideBlizzard(plate)

	local f = plateFrames[plate]
	if plate.huiWidgetsOnly then
		f:Hide()
		return
	end
	f.unit = unit
	active[unit] = f
	f:Show()
	-- DESPUÉS de mostrar la nuestra y protegido: en instancias la placa de
	-- Blizzard está restringida y un fallo aquí dejaba la placa sin mostrar
	-- (también en Forever: ahí salvo la fila de auras de Blizzard)
	pcall(SweepEscapes, plate.UnitFrame, 0)
	-- Blizzard termina de montar la placa después de este evento
	C_Timer.After(0.2, function() pcall(SweepEscapes, plate.UnitFrame, 0) end)
	self:UpdateInfo(f)
	self:UpdateHealth(f)
	self:UpdateTarget(f)
	f.cast:SetUnit(unit)
	f.auras:Update(unit)
	self:UpdateAggro(f)
end

function NP:OnRemoved(unit)
	local f = active[unit]
	if f then
		f.cast:Clear()
		f.auras:Clear()
		HideAggro(f)
		f:Hide()
		f.unit = nil
		active[unit] = nil
	end
end

---------------------------------------------------------------------------
-- Arranque
---------------------------------------------------------------------------
function NP:Enable()
	self:BuildRangeSteps()

	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "PLAYER_TARGET_CHANGED",
		"UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_NAME_UPDATE", "UNIT_LEVEL", "UNIT_FACTION",
		"UNIT_FLAGS", "SPELLS_CHANGED", "PLAYER_ENTERING_WORLD", "UNIT_AURA",
		"UNIT_TARGET", "UNIT_THREAT_LIST_UPDATE", "UNIT_THREAT_SITUATION_UPDATE", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED",
		"PLAYER_ROLES_ASSIGNED", "PLAYER_SPECIALIZATION_CHANGED", "GROUP_ROSTER_UPDATE", "PLAYER_LEVEL_UP")
	for e in pairs(HUI.CAST_EVENTS) do HUI:SafeRegister(ev, e) end
	ev:SetScript("OnEvent", function(_, event, unit)
		if HUI.CAST_EVENTS[event] then
			local f = unit and active[unit]
			if f then f.cast:HandleEvent(event) end
			return
		end
		if event == "PLAYER_REGEN_ENABLED" or event == "PLAYER_REGEN_DISABLED" then
			-- Forever: al entrar/salir de combate cambia si las auras son secretas
			local function Refresh()
				for u, pf in pairs(active) do
					if not pf.auras.managed then pf.auras:Update(u) end
				end
			end
			Refresh()
			C_Timer.After(0.3, Refresh)
			if event == "PLAYER_REGEN_DISABLED" then return end
		end
		if event == "NAME_PLATE_UNIT_ADDED" then
			NP:OnAdded(unit)
		elseif event == "NAME_PLATE_UNIT_REMOVED" then
			NP:OnRemoved(unit)
		elseif event == "PLAYER_LEVEL_UP" then
			-- Los colores de dificultad dependen de tu nivel (llega un instante después)
			C_Timer.After(0.5, function() for _, f in pairs(active) do NP:UpdateInfo(f) end end)
		elseif event == "PLAYER_TARGET_CHANGED" then
			for _, f in pairs(active) do NP:UpdateTarget(f) end
		elseif event == "SPELLS_CHANGED" or event == "PLAYER_ENTERING_WORLD" then
			NP:BuildRangeSteps()
			tank = IAmTank()
		elseif event == "PLAYER_ROLES_ASSIGNED" or event == "PLAYER_SPECIALIZATION_CHANGED" or event == "GROUP_ROSTER_UPDATE" then
			tank = IAmTank()
			for _, f in pairs(active) do NP:UpdateAggro(f) end
		elseif event == "PLAYER_REGEN_ENABLED" or (event == "UNIT_THREAT_SITUATION_UPDATE" and not (unit and active[unit])) then
			for _, f in pairs(active) do NP:UpdateAggro(f) end
		else
			local f = unit and active[unit]
			if not f then return end
			if event == "UNIT_TARGET" or event == "UNIT_THREAT_LIST_UPDATE" or event == "UNIT_THREAT_SITUATION_UPDATE" then
				NP:UpdateAggro(f)
			elseif event == "UNIT_AURA" then
				if not f.auras.managed then f.auras:Update(unit) end
			elseif event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then
				NP:UpdateHealth(f)
			else
				NP:UpdateInfo(f)
			end
		end
	end)

	-- Distancia del objetivo: 5 veces por segundo. Aggro: por si falta algún
	-- evento (cambios de objetivo del enemigo), cada 0.4 s
	local tick = 0
	C_Timer.NewTicker(0.2, function()
		tick = tick + 1
		for _, f in pairs(active) do
			if f.isTarget then NP:UpdateRange(f) end
			if tick % 2 == 0 then NP:UpdateAggro(f) end
		end
	end)
	tank = IAmTank()

	-- Placas ya visibles (p. ej. tras /reload)
	for i = 1, 40 do
		local u = "nameplate" .. i
		if UnitExists(u) then self:OnAdded(u) end
	end
end

-- /hui np: activar o desactivar estas placas (vuelven las de Blizzard tras /reload)
-- Placa del objetivo para los diagnósticos (busca también entre las activas:
-- en Midnight GetNamePlateForUnit("target") puede no devolverla)
local function TargetPlateFrame()
	if not UnitExists("target") then HUI:Print(L["NP: no tienes objetivo"]) return end
	for u, f in pairs(active) do
		if SafeBool(UnitIsUnit, u, "target") then return f, f:GetParent() end
	end
	local ok, plate = pcall(C_NamePlate.GetNamePlateForUnit, "target")
	if ok and plate then
		if plateFrames[plate] then return plateFrames[plate], plate end
		HUI:Print(L["NP: el objetivo tiene placa pero no es de HardwareUI (¿otro addon de placas?)"])
	else
		HUI:Print(L["NP: tu objetivo no tiene placa visible (acércate o activa las placas enemigas)"])
	end
end

-- Diagnóstico (/hui np auras): estado de los debuffs de la placa del objetivo
function NP:AuraDiag()
	local f, plate = TargetPlateFrame()
	if not f then return end
	local a = f.auras
	local c = a.container or a
	HUI:Print(string.format(L["NP auras: modo %s · unidad %s (placa %s)"], a.managed and L["BLIZZARD"] or L["RESPALDO"],
		tostring(a.unit), tostring(f.unit)))
	local okV, vis = pcall(c.IsVisible, c)
	local w, h = c:GetSize()
	local okA, alpha = pcall(c.GetEffectiveAlpha, c)
	local shown = 0
	for _, ch in ipairs({ c:GetChildren() }) do
		local ok, v = pcall(ch.IsShown, ch)
		if ok and v then shown = shown + 1 end
	end
	HUI:Print(string.format(L["NP auras: visible %s · %dx%d · alfa %.2f · botones visibles %d"], tostring(okV and vis),
		math.floor((w or 0) + 0.5), math.floor((h or 0) + 0.5), (okA and alpha) or -1, shown))
	local n, secret = 0, false
	for i = 1, 40 do
		local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "target", i, "HARMFUL|PLAYER")
		if not ok or not aura then break end
		n = n + 1
		if IsSecret(aura.icon) or IsSecret(aura.spellId) then secret = true end
	end
	HUI:Print(string.format(L["NP auras: el juego dice %d debuffs tuyos en el objetivo%s"], n, secret and L[" (secretos)"] or ""))
	-- Variantes para ver qué API responde (Forever no tiene contenedor de Blizzard)
	local function Count(label, fn)
		local cnt, err = 0, nil
		for i = 1, 40 do
			local ok, r = pcall(fn, i)
			if not ok then err = tostring(r) break end
			if not r then break end
			cnt = cnt + 1
		end
		HUI:Print(label .. " = " .. cnt .. (err and (" |cffff5555" .. err:sub(1, 120) .. "|r") or ""))
	end
	local GA = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
	HUI:Print("C_UnitAuras.GetAuraDataByIndex: " .. tostring(GA ~= nil) .. " · UnitAura: " .. tostring(UnitAura ~= nil)
		.. " · UnitDebuff: " .. tostring(UnitDebuff ~= nil))
	if GA then
		Count("GADBI target HARMFUL", function(i) return GA("target", i, "HARMFUL") end)
		Count("GADBI " .. f.unit .. " HARMFUL|PLAYER", function(i) return GA(f.unit, i, "HARMFUL|PLAYER") end)
		local ok, a1 = pcall(GA, "target", 1, "HARMFUL")
		if ok and a1 then
			local function S(v) return IsSecret(v) and "secret" or tostring(v) end
			HUI:Print("1: " .. S(a1.name) .. " · src " .. S(a1.sourceUnit) .. " · fromPlayer " .. S(a1.isFromPlayerOrPlayerPet))
		end
	end
	if GA then
		Count("GADBI player HELPFUL", function(i) return GA("player", i, "HELPFUL") end)
		Count("GADBI target HELPFUL", function(i) return GA("target", i, "HELPFUL") end)
	end
	local CU = C_UnitAuras
	if CU and CU.GetDebuffDataByIndex then Count("GetDebuffDataByIndex target", function(i) return CU.GetDebuffDataByIndex("target", i) end) end
	if CU and CU.GetAuraSlots then
		local ok, r = pcall(function() return select("#", CU.GetAuraSlots("target", "HARMFUL")) end)
		HUI:Print("GetAuraSlots target HARMFUL = " .. tostring(ok and (r - 1) or r))
	end
	if CU and CU.GetUnitAuras then
		local ok, r = pcall(CU.GetUnitAuras, "target", "HARMFUL")
		HUI:Print("GetUnitAuras target HARMFUL = " .. tostring(ok and type(r) == "table" and #r or r))
	end
	if UnitAura then Count("UnitAura target HARMFUL|PLAYER", function(i) return UnitAura("target", i, "HARMFUL|PLAYER") end) end
	if UnitDebuff then Count("UnitDebuff target", function(i) return UnitDebuff("target", i) end) end
	if C_Secrets and C_Secrets.ShouldAurasBeSecret then
		local ok, v = pcall(C_Secrets.ShouldAurasBeSecret)
		HUI:Print("ShouldAurasBeSecret: " .. tostring(ok and v))
	end
	if not a.managed then
		a:Update(f.unit)
		HUI:Print("Row: " .. tostring(a.shown) .. " · errores " .. #(a.errs or {}) .. " · Blizzard: " .. tostring(a.blizz))
		local uf = f:GetParent().UnitFrame
		if uf then
			local keys = {}
			for k, v in pairs(uf) do
				if type(k) == "string" and type(v) == "table" and (k:find("Aura") or k:find("Buff") or k:find("Debuff")) then
					keys[#keys + 1] = k
				end
			end
			HUI:Print("UnitFrame: " .. (#keys > 0 and table.concat(keys, ", ") or L["(sin marcos de auras)"]))
		end
	end
	for _, e in ipairs(a.errs or {}) do HUI:Print("|cffff5555" .. tostring(e):sub(1, 160) .. "|r") end
	if a.managed and c.GetUnit then
		local ok, u = pcall(c.GetUnit, c)
		HUI:Print("GetUnit: " .. tostring(ok and u))
	end
end

-- Diagnóstico (/hui np who): qué se dibuja DEBAJO de la placa del objetivo
-- (piezas nuestras o de Blizzard que se hayan quedado visibles)
function NP:Who()
	local f, plate = TargetPlateFrame()
	if not f then return end
	local okM, fb, fl, fr = pcall(function() return f:GetBottom(), f:GetLeft(), f:GetRight() end)
	if not okM or not fb then
		-- Sin medidas: lo visible de la placa que NO es de HardwareUI
		HUI:Print(L["NP who: el juego no deja medir las placas aquí (protegidas)"])
		local n = 0
		local function Walk(o, depth, path)
			if depth > 6 or n >= 20 or o == f then return end
			if o.IsForbidden and o:IsForbidden() then return end
			-- Cada valor puede ser SECRETO aquí: se muestra "?" sin evaluarlo
			pcall(function()
				local okV, vis = pcall(o.IsVisible, o)
				if not IsTrue(okV, vis) or depth == 0 then return end
				local okA, alpha = pcall(o.GetEffectiveAlpha, o)
				local aTxt = "?"
				if okA and not IsSecretV(alpha) and alpha then
					if alpha <= 0.02 then return end
					aTxt = string.format("%.2f", alpha)
				end
				n = n + 1
				local okI, ign = pcall(o.IsIgnoringParentAlpha, o)
				local okN, nm = pcall(o.GetName, o)
				if not okN or IsSecretV(nm) then nm = nil end
				HUI:Print(string.format("%s%s · %s · alfa %s%s", path, tostring(nm or "?"),
					o:GetObjectType(), aTxt, IsTrue(okI, ign) and " · IGNORA ALFA" or ""))
			end)
			if o.GetChildren then
				local okC, kids = pcall(function() return { o:GetChildren() } end)
				for _, c in ipairs(okC and kids or {}) do Walk(c, depth + 1, path .. ">") end
				local okR, regs = pcall(function() return { o:GetRegions() } end)
				for _, r in ipairs(okR and regs or {}) do Walk(r, depth + 1, path .. ">") end
			end
		end
		Walk(plate, 0, "")
		return HUI:Print(string.format(L["NP who: %d piezas bajo la placa (cast visible: %s)"], n, tostring(f.cast:IsShown())))
	end
	local n = 0
	local function Name(o)
		local nm = o.GetName and o:GetName()
		if nm then return nm end
		local par = o.GetParent and o:GetParent()
		local pn = par and par.GetName and par:GetName()
		return (pn or "?") .. "." .. (o.GetObjectType and o:GetObjectType() or "?") .. (o == f.cast and "[cast]" or "")
	end
	local function Check(o, path)
		if n >= 20 then return end
		local okV, vis = pcall(o.IsVisible, o)
		if not (okV and vis) then return end
		local okA, alpha = pcall(o.GetEffectiveAlpha, o)
		local okP, top, bottom, left, right = pcall(function() return o:GetTop(), o:GetBottom(), o:GetLeft(), o:GetRight() end)
		if not okP then return end
		if not (okA and alpha and alpha > 0.02 and top and bottom) then return end
		if top <= fb + 3 and bottom < fb and right > fl and left < fr then
			n = n + 1
			local tex = o.GetTexture and o:GetTexture()
			HUI:Print(string.format(L["%s · %dx%d · alfa %.2f%s"], path .. Name(o), math.floor(right - left + 0.5),
				math.floor(top - bottom + 0.5), alpha, tex and (" · " .. tostring(tex)) or ""))
		end
	end
	local function Scan(frame, depth, path)
		if depth > 7 or n >= 20 then return end
		if frame.IsForbidden and frame:IsForbidden() then return end
		Check(frame, path)
		for _, r in ipairs({ frame:GetRegions() }) do Check(r, path) end
		for _, c in ipairs({ frame:GetChildren() }) do Scan(c, depth + 1, path .. ">") end
	end
	Scan(plate, 0, "")
	HUI:Print(string.format(L["NP who: %d piezas bajo la placa (cast visible: %s)"], n, tostring(f.cast:IsShown())))
end

-- Diagnóstico (/hui np info): qué dice el juego de la unidad bajo el ratón
-- (o del objetivo). Para afinar qué placas son de objetos.
function NP:UnitInfo()
	local u = UnitExists("mouseover") and "mouseover" or UnitExists("target") and "target"
	if not u then return HUI:Print(L["NP info: pasa el ratón por la unidad o ponla de objetivo"]) end
	local function V(fn, ...)
		if not fn then return "n/a" end
		local ok, v = pcall(fn, ...)
		if not ok then return "error" end
		if IsSecretV(v) then return "secreto" end
		return tostring(v)
	end
	HUI:Print(string.format("NP info [%s] %s · nivel %s · tipo %s · clasif. %s", u, V(UnitName, u), V(UnitLevel, u),
		V(UnitCreatureType, u), V(UnitClassification, u)))
	HUI:Print(string.format("atacable %s · reacción %s · jugador %s · asientos %s · objeto %s · solo widgets %s · vida máx %s",
		V(UnitCanAttack, "player", u), V(UnitReaction, u, "player"), V(UnitIsPlayer, u), V(UnitVehicleSeatCount, u),
		V(UnitIsGameObject, u), V(UnitNameplateShowsWidgetsOnly, u), V(UnitHealthMax, u)))
	HUI:Print(L["NP info: ¿se trata como objeto? "] .. tostring(IsObjectUnit(u)))
end

HUI:RegisterCommand("np", L["activar/desactivar las placas de nombre (requiere /reload) · 'aggro' muestra/oculta quién tiene el aggro"], function(arg)
	local cfg = HUI.db.nameplates
	if arg == "who" then return NP:Who() end
	if arg == "info" then return NP:UnitInfo() end
	if arg == "auras" then return NP:AuraDiag() end
	if arg == "aggro" then
		cfg.aggro = cfg.aggro == false
		for _, f in pairs(active) do NP:UpdateAggro(f) end
		return HUI:Print(L["Aggro en las placas: "] .. (cfg.aggro and L["activado"] or L["desactivado"]))
	end
	cfg.enabled = not cfg.enabled
	HUI:Print(L["Placas de nombre "] .. (cfg.enabled and L["ACTIVADAS"] or L["DESACTIVADAS"]) .. L[". Haz /reload."])
end)
