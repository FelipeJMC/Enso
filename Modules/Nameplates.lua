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
			if on then
				pcall(bf.SetAlpha, bf, 1)
				-- Solo los iconos (sus listas hijas): las piezas propias del marco
				-- (fondo y texto) eran el recuadro gris bajo la placa
				pcall(function()
					for _, r in ipairs({ bf:GetRegions() }) do r:SetAlpha(0) end
				end)
			end
			return on and k or nil
		end
	end
end

---------------------------------------------------------------------------
-- PIEL DIAMOND y DISEÑO POR PIEZAS (HUB-1 > NAMEPLATES)
--
--         ★                          ← marca de banda
--   [CC] ▣▣▣ debuffs          ▣▣ buffs (purgables)
--    ◆  [LV 21> NOMBRE         ◆3/10 ⚔
--   ◆◆◆ ████████ 512K  64% ████▙     ← vida en cuña, raya de ejecución
--    ◆   ◆KICK [ico] LANZAMIENTO  0.8
--        ATURD ½           > TÚ
--
-- Estilos: DIAMOND (A: rombo grande y barra en cuña, como UF-1/UF-2),
-- BLOCK (B: recuadro TACTICAL con el rombo) y THIN (C: línea fina).
-- Cada pieza se muestra u oculta, cambia de tamaño y se desplaza POR TIPO DE
-- UNIDAD (enemigo PNJ, enemigo jugador, aliado jugador, aliado PNJ) en
-- db.nameplates.design[tipo][pieza] = { show, size, dx, dy, o = {opciones} }.
-- Arte propio (Media\Textures: diamond, wedge_r, chev_r, gaps).
---------------------------------------------------------------------------
local TEX = M.path .. [[Textures\]]
local DARK = { 0.045, 0.05, 0.058, 1 }
local CLASS_ICONS = [[Interface\WorldStateFrame\Icons-Classes]]

NP.STYLES = { "DIAMOND", "BLOCK", "THIN" }
local STYLE = {
	DIAMOND = { bar = 12, rombo = 30, inset = 3, text = true },
	BLOCK   = { bar = 10, rombo = 26, inset = 2, text = true, panel = true },
	THIN    = { bar = 4,  rombo = 18, inset = 1 },
}

NP.UTYPES = { "ENEMY_NPC", "ENEMY_PLAYER", "FRIEND_PLAYER", "FRIEND_NPC" }
NP.UTYPE_LABEL = {
	ENEMY_NPC = L["ENEMIGO PNJ"], ENEMY_PLAYER = L["ENEMIGO JUGADOR"],
	FRIEND_PLAYER = L["ALIADO JUGADOR"], FRIEND_NPC = L["ALIADO PNJ"],
}
NP.PARTS = { "hp", "rombo", "name", "level", "cast", "ctgt", "debuffs", "buffs", "cc", "marker", "threat", "quest", "icons", "dr",
	"tape" }
NP.PART_LABEL = {
	hp = L["VIDA"], rombo = L["ROMBO"], name = L["NOMBRE"], level = L["NIVEL"], cast = L["LANZAMIENTO"],
	ctgt = L["A QUIÉN APUNTA"], debuffs = L["DEBUFFS"], buffs = L["BUFFS"], cc = L["CONTROL"],
	marker = L["MARCA"], threat = L["AMENAZA"], quest = L["MISIÓN"], icons = L["ICONOS"], dr = L["DR"],
	tape = L["REGLA"],
}
NP.PART_DESC = {
	hp = L["Barra de vida en cuña con cifra y %, absorción y raya de ejecución. Sin ella la placa queda en solo nombre."],
	rombo = L["Icono de clase (jugadores) o retrato (PNJ). Borde por rango: dorado élite, azul raro, rojo jefe."],
	name = L["Nombre de la unidad. En solo nombre va centrado, con el color de clase y la hermandad."],
	level = L["Nivel con el color de dificultad y el sufijo de rango (+, R, B)."],
	cast = L["Lanzamiento: naranja con pestaña KICK si se puede cortar; gris con rayas y escudo si no."],
	ctgt = L["A quién va el lanzamiento: > TÚ en naranja; aviso si va a por tu mascota."],
	debuffs = L["Tus perjuicios (o todos) con el borde del color del tipo: magia, maldición, veneno, enfermedad."],
	buffs = L["Beneficios del enemigo que puedes purgar o robar (o los importantes que marca el juego)."],
	cc = L["Hueco grande para el control de masas (aturdir, miedo, polimorfia...) con su tiempo."],
	marker = L["Marca de banda (estrella, calavera...) encima de la placa."],
	threat = L["Franja junto al rombo con tu amenaza (tanque: verde = lo tienes)."],
	quest = L["Progreso de misión del bicho (3/10 o %)."],
	icons = L["Iconos pequeños: facción del jugador y en combate."],
	dr = L["Rendimientos decrecientes del control sobre jugadores enemigos (necesita el registro de combate)."],
	tape = L["Regla de distancia sobre tu objetivo (MELEE, 30 YD...), según el alcance de tus hechizos."],
}
-- { clave, etiqueta, por defecto }
NP.PART_OPTS = {
	hp = { { "num", L["CIFRA"], true }, { "pct", L["PORCENTAJE"], true }, { "absorb", L["ABSORCIÓN"], true },
		{ "exec", L["RAYA DE EJECUCIÓN"], true } },
	rombo = { { "classIcon", L["ICONO DE CLASE EN JUGADORES"], true }, { "portrait", L["RETRATO EN PNJ"], true },
		{ "rank", L["BORDE POR RANGO"], true } },
	name = { { "classColor", L["COLOR DE CLASE"], true }, { "guild", L["HERMANDAD (SOLO NOMBRE)"], true } },
	ctgt = { { "onlyMe", L["SOLO SI SOY YO"], false }, { "pet", L["AVISAR SI ES TU MASCOTA"], true } },
	debuffs = { { "mine", L["SOLO MÍOS"], true } },
	buffs = { { "purge", L["SOLO PURGABLES"], true } },
	icons = { { "faction", L["FACCIÓN"], true }, { "combat", L["EN COMBATE"], true } },
}
-- Piezas ocultas de serie. Aliados: solo nombre (y marca).
local NAME_ONLY = { hp = true, rombo = true, level = true, cast = true, ctgt = true, debuffs = true, buffs = true,
	cc = true, threat = true, quest = true, icons = true, dr = true, tape = true }
local HIDDEN = {
	ENEMY_NPC = { icons = true, dr = true },
	ENEMY_PLAYER = { quest = true },
	FRIEND_PLAYER = NAME_ONLY,
	FRIEND_NPC = NAME_ONLY,
}
local EMPTY = {}

local function Design(ut)
	local d = HUI.db.nameplates.design
	return d and d[ut] or EMPTY
end

-- show, tamaño, dx, dy de una pieza
function NP:Part(ut, part)
	local d = Design(ut)[part]
	local show
	if d and d.show ~= nil then show = d.show else show = not (HIDDEN[ut] or EMPTY)[part] end
	return show, (d and d.size) or 1, (d and d.dx) or 0, (d and d.dy) or 0
end

function NP:Opt(ut, part, key)
	local d = Design(ut)[part]
	local v = d and d.o and d.o[key]
	if v ~= nil then return v end
	for _, o in ipairs(NP.PART_OPTS[part] or EMPTY) do
		if o[1] == key then return o[3] end
	end
end

local function Slot(ut, part)
	local np = HUI.db.nameplates
	np.design = np.design or {}
	np.design[ut] = np.design[ut] or {}
	if not part then return np.design[ut] end
	np.design[ut][part] = np.design[ut][part] or {}
	return np.design[ut][part]
end

function NP:SetPart(ut, part, field, value) Slot(ut, part)[field] = value end
function NP:SetOpt(ut, part, key, value)
	local s = Slot(ut, part)
	s.o = s.o or {}
	s.o[key] = value
end
-- Color de la barra: AUTO (UNIT FRAMES > BARRAS DE VIDA), REACTION, CLASS, THREAT
function NP:ColorMode(ut) return Design(ut).color or "AUTO" end
function NP:SetColorMode(ut, v) Slot(ut).color = v end
function NP:CopyDesign(from, to)
	local np = HUI.db.nameplates
	np.design = np.design or {}
	np.design[to] = np.design[from] and CopyTable(np.design[from]) or nil
end
function NP:ResetDesign(ut)
	local np = HUI.db.nameplates
	if np.design then np.design[ut] = nil end
end

---------------------------------------------------------------------------
-- Piezas
---------------------------------------------------------------------------
local function Mask(owner, tex, file)
	local m = owner:CreateMaskTexture()
	m:SetTexture(TEX .. file, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	m:SetAllPoints(tex)
	tex:AddMaskTexture(m)
	return m
end

-- Degradado: oscuro a la izquierda, el color pleno al final del relleno
local function PaintBar(bar, col)
	local r, g, b = col[1], col[2], col[3]
	bar:SetStatusBarColor(r, g, b)
	local tex = bar:GetStatusBarTexture()
	if tex and tex.SetGradient and CreateColor then
		pcall(tex.SetGradient, tex, "HORIZONTAL", CreateColor(r * 0.4, g * 0.4, b * 0.4, 1),
			CreateColor(math.min(1, r * 0.85 + 0.15), math.min(1, g * 0.85 + 0.15), math.min(1, b * 0.85 + 0.15), 1))
	end
end

-- ¿El cliente tiene este filtro de auras (12.x)?
local function HasFilter(name)
	local AF = AuraUtil and AuraUtil.AuraFilters
	if type(AF) ~= "table" then return false end
	for _, v in pairs(AF) do
		if v == name then return true end
	end
	return false
end

-- Control de masas y rendimientos decrecientes (DR): hechizos por categoría.
-- Se comparan por id y por NOMBRE (localizado al cargar): así valen los
-- rangos de Forever y los de retail.
local DR_SPELLS = {
	STUN = { 853, 408, 1833, 5211, 20549, 19577, 30283, 46968, 179057, 119381, 9005, 12809, 20253, 89766 },
	INCAP = { 118, 6770, 1776, 2637, 20066, 3355, 19386, 51514, 115078, 99, 710, 9484, 217832 },
	FEAR = { 5782, 8122, 5484, 5246, 6358, 2094, 31661, 105421, 1513, 10326, 6789, 207167 },
	SILENCE = { 15487, 1330, 18469, 47476, 34490, 18498, 24259, 204490 },
	ROOT = { 339, 122, 33395, 64695, 19185, 102359, 116706, 19975, 12494 },
}
NP.DR_LABEL = { STUN = L["ATURD"], INCAP = L["INCAP"], FEAR = L["MIEDO"], SILENCE = L["SILEN"], ROOT = L["RAÍZ"] }
local DR_ORDER = { "STUN", "INCAP", "FEAR", "SILENCE", "ROOT" }
local DR_ID, DR_NAME = {}, {}
local function BuildDR()
	for cat, ids in pairs(DR_SPELLS) do
		for _, id in ipairs(ids) do
			DR_ID[id] = cat
			local name
			if C_Spell and C_Spell.GetSpellName then
				local ok, n = pcall(C_Spell.GetSpellName, id)
				name = ok and n
			end
			if not name and GetSpellInfo then
				local ok, n = pcall(GetSpellInfo, id)
				name = ok and n
			end
			if type(name) == "string" and name ~= "" then DR_NAME[name] = cat end
		end
	end
end

local function IsCC(aura)
	local id, name = aura.spellId, aura.name
	if (id and not IsSecret(id) and DR_ID[id] and DR_ID[id] ~= "ROOT")
		or (name and not IsSecret(name) and DR_NAME[name] and DR_NAME[name] ~= "ROOT") then
		return true
	end
	return false
end

-- Debuffs, buffs o control: contenedor de Blizzard (12.1, temporizador en
-- combate) o nuestra fila como respaldo. Misma interfaz: Update/Clear/SetFilter.
-- El contenedor va dentro del marco de la pieza a propósito: sus botones son
-- de Blizzard y están vetados a los addons; otros addons (p. ej. OneForAll)
-- recorren los hijos de la placa hasta 3 niveles buscando la barra de vida y
-- fallaban al llegar a ellos. Así quedan en el 4.º nivel, fuera de su alcance.
local function MakeAuraSet(f, holder, o)
	local corner = o.growLeft and "BOTTOMRIGHT" or "BOTTOMLEFT"
	local c = (not o.noContainer) and HUI:CreateAuraContainer(holder, { filter = o.filter, size = o.size,
		max = o.max, perLine = o.max, debuff = o.debuff, growLeft = o.growLeft })
	if c then
		c:SetPoint(corner, holder, corner, 0, 0)
		return {
			managed = true, container = c, filter = o.filter,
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
			SetFilter = function(self, flt)
				if self.filter ~= flt then
					self.filter = flt
					HUI:SetAuraFilter(c, flt)
				end
			end,
		}
	end
	-- Forever 1.60: sin contenedor de Blizzard y con auras SECRETAS en combate
	-- (consultarlas da error). Fuera de combate, nuestra fila; en combate, en
	-- los debuffs se deja ver la fila de Blizzard (su código sí puede leerlas).
	local row = HUI:CreateAuraRow(holder, { size = o.size, max = o.max, filter = o.rowFilter or o.filter,
		growLeft = o.growLeft, pred = o.pred, dispel = true })
	row:SetPoint(corner, holder, corner, 0, 0)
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
		if o.blizz then self.blizz = BlizzAuras(f, secret) end
	end
	row.Clear = function(self)
		rowClear(self)
		if o.blizz then BlizzAuras(f, false) end
	end
	row.SetFilter = function(self, flt) self.filter = flt end
	return row
end

-- Filtros de los buffs: purgables (si el cliente sabe) o los que el juego
-- marca para las placas
local BUFF_ALL = "HELPFUL|INCLUDE_NAME_PLATE_ONLY"
local BUFF_PURGE

local function NewPart(f, key, level)
	local p = CreateFrame("Frame", nil, f)
	p:SetSize(1, 1)
	if level then p:SetFrameLevel(f:GetFrameLevel() + level) end
	f.P[key] = p
	return p
end

-- Iconos de muestra para la vista previa de HUB-1
local PREVIEW_ICON = {
	debuffs = { { [[Interface\Icons\Spell_Shadow_ShadowWordPain]], { 0.2, 0.6, 1, 1 } },
		{ [[Interface\Icons\Ability_Rogue_DualWeild]], { 0, 0.6, 0, 1 } },
		{ [[Interface\Icons\Spell_Shadow_CurseOfTounges]], { 0.6, 0, 1, 1 } } },
	buffs = { { [[Interface\Icons\Spell_Holy_PowerWordShield]], { 0.2, 0.6, 1, 1 } },
		{ [[Interface\Icons\Ability_Druid_Enrage]], { 1, 0.5, 0.1, 1 } } },
	cc = { { [[Interface\Icons\Spell_Nature_Polymorph]], { 1, 0.5, 0.1, 1 } } },
}

local function FakeIcons(holder, key, size, growLeft)
	local list = {}
	for i, it in ipairs(PREVIEW_ICON[key]) do
		local b = CreateFrame("Frame", nil, holder)
		b:SetSize(size, size)
		HUI:CreateBackground(b, C.bgHi)
		HUI:CreateBorder(b, it[2])
		local t = b:CreateTexture(nil, "ARTWORK")
		t:SetPoint("TOPLEFT", 1, -1)
		t:SetPoint("BOTTOMRIGHT", -1, 1)
		t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		t:SetTexture(it[1])
		if key == "cc" then
			local s = HUI:TacFont(HUI:CreateText(b, 10, C.accent, true), 11)
			s:SetPoint("TOP", b, "BOTTOM", 0, -1)
			s:SetText("4s")
		end
		local corner = growLeft and "BOTTOMRIGHT" or "BOTTOMLEFT"
		b:SetPoint(corner, holder, corner, (growLeft and -1 or 1) * (i - 1) * (size + 3), 0)
		list[i] = b
	end
	return list
end

local function CreatePlateFrame(plate, preview)
	local f = CreateFrame("Frame", nil, plate)
	f:SetSize(W, 18)
	f:SetPoint("CENTER", plate, "CENTER", 0, 0)
	f.P, f.on, f.preview = {}, {}, preview

	-- B · BLOQUE: recuadro TACTICAL detrás del nombre y la barra
	local panel = CreateFrame("Frame", nil, f)
	panel:SetFrameLevel(f:GetFrameLevel())
	HUI:CreateBackground(panel)
	HUI:CreateBorder(panel)
	panel:Hide()
	f.panel = panel

	-- Vida en cuña: borde · fondo oscuro · barra (con su máscara)
	local hpF = NewPart(f, "hp", 1)
	-- Sitio fijo de la barra: las demás piezas se anclan aquí, no a la barra,
	-- así mover la VIDA no arrastra al resto
	f.hpBase = CreateFrame("Frame", nil, f)
	hpF.outer = hpF:CreateTexture(nil, "BACKGROUND", nil, 2)
	hpF.outer:SetTexture(M.white)
	hpF.outer:SetAllPoints()
	hpF.outer:SetVertexColor(unpack(C.border))
	Mask(hpF, hpF.outer, "wedge_r.tga")
	hpF.ink = hpF:CreateTexture(nil, "BACKGROUND", nil, 3)
	hpF.ink:SetTexture(M.white)
	hpF.ink:SetVertexColor(unpack(DARK))
	Mask(hpF, hpF.ink, "wedge_r.tga")
	f.hp = CreateFrame("StatusBar", nil, hpF)
	f.hp:SetStatusBarTexture(M.white)
	f.hp:SetMinMaxValues(0, 1)
	f.hp:SetValue(1)
	local bm = f.hp:CreateMaskTexture()
	bm:SetTexture(TEX .. "wedge_r.tga", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	bm:SetAllPoints(f.hp)
	f.hp:GetStatusBarTexture():AddMaskTexture(bm)
	local gaps = f.hp:CreateTexture(nil, "OVERLAY")
	gaps:SetTexture(TEX .. "gaps.tga", "REPEAT", "CLAMP")
	gaps:SetHorizTile(true)
	gaps:SetVertexColor(unpack(DARK))
	gaps:SetAllPoints()
	gaps:AddMaskTexture(bm)
	f.gaps = gaps
	HUI:AttachPrediction(f.hp)
	-- Textos y raya de ejecución, por encima de la predicción
	local tf = CreateFrame("Frame", nil, hpF)
	tf:SetAllPoints(f.hp)
	tf:SetFrameLevel(f.hp:GetFrameLevel() + 4)
	f.hpText = HUI:TacFont(HUI:CreateText(tf, 11, C.text, true), 11)
	f.hpText:SetShadowOffset(1, -1)
	f.exec = tf:CreateTexture(nil, "OVERLAY")
	f.exec:SetTexture(M.white)
	f.exec:SetVertexColor(unpack(C.accent))
	f.exec:SetWidth(2)
	f.exec:Hide()
	-- Franja de aviso: mob muy por encima de tu nivel (naranja/rojo)
	f.danger = hpF:CreateTexture(nil, "OVERLAY")
	f.danger:SetTexture(M.white)
	f.danger:SetPoint("TOPLEFT", hpF, "BOTTOMLEFT", 2, -1)
	f.danger:SetPoint("TOPRIGHT", hpF, "BOTTOMRIGHT", -10, -1)
	f.danger:SetHeight(2)
	f.danger:Hide()

	-- Rombo: anillo oscuro · borde (rango) · fondo teñido · icono / retrato
	local rf = NewPart(f, "rombo", 6)
	local function D(layer, sub, col)
		local t = rf:CreateTexture(nil, layer, nil, sub)
		t:SetTexture(TEX .. "diamond.tga")
		t:SetPoint("CENTER")
		t:SetVertexColor(unpack(col))
		return t
	end
	rf.ring = D("BACKGROUND", 1, DARK)
	rf.border = D("BACKGROUND", 2, C.border)
	rf.bg = D("BACKGROUND", 3, C.bgHi)
	rf.pic = rf:CreateTexture(nil, "ARTWORK")
	rf.pic:SetPoint("CENTER")
	local pm = rf:CreateMaskTexture()
	pm:SetTexture(TEX .. "diamond.tga", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	pm:SetAllPoints(rf.bg)
	rf.pic:AddMaskTexture(pm)

	-- [LV 21>  y  NOMBRE
	local lvF = NewPart(f, "level", 3)
	lvF.bg = lvF:CreateTexture(nil, "BACKGROUND")
	lvF.bg:SetAllPoints()
	lvF.bg:SetTexture(TEX .. "chev_r.tga")
	lvF.bg:SetVertexColor(unpack(C.bgHi))
	f.lvl = HUI:TacFont(HUI:CreateText(lvF, 10, C.dim, true), 10)
	f.lvl:SetPoint("LEFT", lvF, "LEFT", 4, 0)
	local nF = NewPart(f, "name", 3)
	f.name = HUI:TacFont(HUI:CreateText(nF, 12, C.text, true), 12)
	f.name:SetWordWrap(false)
	f.guild = HUI:CreateText(nF, 8, C.dim)
	f.guild:SetPoint("TOP", f.name, "BOTTOM", 0, -1)
	f.guild:Hide()

	-- Aggro: a quién ataca (a la derecha) y franja con TU amenaza
	f.aggro = HUI:CreateText(f, 9, C.text, true)
	f.aggro:SetWidth(90)
	f.aggro:SetJustifyH("LEFT")
	f.aggro:Hide()
	local thF = NewPart(f, "threat", 2)
	f.threat = thF:CreateTexture(nil, "OVERLAY")
	f.threat:SetTexture(M.white)
	f.threat:SetAllPoints()
	f.threat:Hide()

	-- Debuffs, buffs y control
	if BUFF_PURGE == nil then
		BUFF_PURGE = HasFilter("RAID_PLAYER_DISPELLABLE") and "HELPFUL|RAID_PLAYER_DISPELLABLE" or BUFF_ALL
	end
	local dF = NewPart(f, "debuffs", 4)
	f.auras = MakeAuraSet(f, dF, { filter = "HARMFUL|PLAYER", size = 18, max = 6, debuff = true, blizz = true })
	local bF = NewPart(f, "buffs", 4)
	f.buffs = MakeAuraSet(f, bF, { filter = BUFF_PURGE, rowFilter = "HELPFUL", size = 16, max = 4, growLeft = true,
		pred = function(a)
			if not NP:Opt(f.utype, "buffs", "purge") then return true end
			return a.isStealable == true or a.dispelName == "Magic" or a.dispelName == ""
		end })
	local ccF = NewPart(f, "cc", 5)
	local ccContainer = HasFilter("CROWD_CONTROL")
	f.ccs = MakeAuraSet(f, ccF, { filter = "HARMFUL|CROWD_CONTROL", rowFilter = "HARMFUL", size = 24, max = 1,
		debuff = true, noContainer = not ccContainer, pred = IsCC })
	f.sets = { debuffs = f.auras, buffs = f.buffs, cc = f.ccs }

	-- Marca de banda
	local mF = NewPart(f, "marker", 7)
	f.mark = mF:CreateTexture(nil, "OVERLAY")
	f.mark:SetAllPoints()
	f.mark:SetTexture([[Interface\TargetingFrame\UI-RaidTargetingIcons]])
	f.mark:Hide()

	-- Misión (◆ 3/10) e iconos (facción, combate)
	local qF = NewPart(f, "quest", 3)
	qF.gem = qF:CreateTexture(nil, "ARTWORK")
	qF.gem:SetTexture(TEX .. "diamond.tga")
	qF.gem:SetSize(8, 8)
	qF.gem:SetPoint("LEFT", qF, "LEFT", 0, 0)
	qF.gem:SetVertexColor(unpack(C.warn))
	f.quest = HUI:TacFont(HUI:CreateText(qF, 11, C.warn, true), 11)
	f.quest:SetPoint("LEFT", qF.gem, "RIGHT", 3, 0)
	local iF = NewPart(f, "icons", 3)
	f.faction = iF:CreateTexture(nil, "ARTWORK")
	f.faction:SetSize(16, 16)
	f.faction:SetPoint("RIGHT", iF, "RIGHT", 0, -1)
	f.faction:Hide()
	f.combat = HUI:CreateIcon(iF, "swords", 11, C.accent, "ARTWORK")
	f.combat:Hide()

	-- Lanzamiento (estilo KICK) y a quién apunta
	local cF = NewPart(f, "cast", 5)
	f.cast = HUI:CreateCastBar(cF, W - 40, 20, 8)
	f.cast:SetPoint("TOPLEFT", cF, "TOPLEFT")
	-- KICK: interrumpible en naranja con marco y pestaña; si no, rayas y escudo
	f.cast:EnableKickStyle()
	local ctF = NewPart(f, "ctgt", 5)
	f.ctgt = HUI:TacFont(HUI:CreateText(ctF, 11, C.text, true), 11)
	f.ctgt:SetPoint("RIGHT", ctF, "RIGHT")
	f.ctgt:SetJustifyH("RIGHT")
	local drF = NewPart(f, "dr", 5)
	f.drText = HUI:TacFont(HUI:CreateText(drF, 10, C.text, true), 10)
	f.drText:SetPoint("LEFT", drF, "LEFT")

	-- Regla "nav tape" (solo objetivo)
	local tape = CreateFrame("Frame", nil, f)
	tape:SetSize(W - 12, 10)
	tape.ticks = {}
	for i = 0, TICKS - 1 do
		local t = tape:CreateTexture(nil, "ARTWORK")
		t:SetTexture(M.white)
		t:SetVertexColor(C.ink[1], C.ink[2], C.ink[3], 0.45)
		t:SetSize(1, (i % 5 == 0) and 6 or 3)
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
	f.P.tape = tape

	-- Flechas a los costados del objetivo
	f.arrowL = NewArrow(f, 1)
	f.arrowR = NewArrow(f, -1)

	if preview then
		f.fake = { debuffs = FakeIcons(dF, "debuffs", 18), buffs = FakeIcons(bF, "buffs", 16, true), cc = FakeIcons(ccF, "cc", 24) }
	end
	return f
end

-- Regla: encima de la fila de auras (y de la marca si la hay)
local function PlaceTape(f)
	local _, s, dx, dy = NP:Part(f.utype or "ENEMY_NPC", "tape")
	f.tape:SetScale(s)
	f.tape:ClearAllPoints()
	f.tape:SetPoint("BOTTOM", f.hpBase or f.P.hp, "TOP", dx / s, ((f.topY or 20) + (f.mark:IsShown() and 24 or 0) + 2 + dy) / s)
end

-- Coloca todas las piezas según el estilo y el diseño del tipo de unidad
function NP:Layout(f)
	local np = HUI.db.nameplates
	local sname = STYLE[np.style or "DIAMOND"] and (np.style or "DIAMOND") or "DIAMOND"
	local st = STYLE[sname]
	local ut = f.utype or "ENEMY_NPC"
	local P, on = f.P, f.on
	local w = np.width or W
	local hm = (np.height or 24) / 24
	local function G(k) return NP:Part(ut, k) end

	local hpOn, hpS, hpX, hpY = G("hp")
	local rOn, rS, rX, rY = G("rombo")
	rOn = rOn and hpOn -- sin barra, sin rombo: solo nombre
	local ins = st.inset
	local barH = math.max(2, math.floor(st.bar * hm * hpS + 0.5))
	local oh = barH + ins * 2
	local rBase = st.rombo * math.sqrt(hm)
	local R = math.max(10, math.floor(rBase * rS + 0.5))
	local half = rOn and math.floor(rBase * 0.5 + 0.5) or 0
	f:SetSize(w, oh)
	f.style, f.hpOn, f.rOn = sname, hpOn, rOn
	f.innerW = w - half - ins * 2
	f.portGUID = nil

	-- Barra
	P.hp:ClearAllPoints()
	P.hp:SetSize(w - half, oh)
	P.hp:SetPoint("LEFT", f, "LEFT", half + hpX, hpY)
	P.hp:SetShown(hpOn)
	local B = f.hpBase
	B:ClearAllPoints()
	B:SetSize(w - half, oh)
	B:SetPoint("LEFT", f, "LEFT", half, 0)
	local ii = math.max(1, ins - 1)
	P.hp.ink:ClearAllPoints()
	P.hp.ink:SetPoint("TOPLEFT", ii, -ii)
	P.hp.ink:SetPoint("BOTTOMRIGHT", -ii, ii)
	f.hp:ClearAllPoints()
	f.hp:SetPoint("TOPLEFT", ins, -ins)
	f.hp:SetPoint("BOTTOMRIGHT", -ins, ins)
	f.gaps:SetShown(barH >= 6)
	f.panel:SetShown(st.panel and hpOn or false)
	if st.panel then
		f.panel:ClearAllPoints()
		f.panel:SetPoint("TOPLEFT", P.hp, "TOPLEFT", -4, 20)
		f.panel:SetPoint("BOTTOMRIGHT", P.hp, "BOTTOMRIGHT", 4, -4)
	end

	-- Rombo: centro sobre el principio de la barra
	local rr = P.rombo
	rr:ClearAllPoints()
	rr:SetSize(R, R)
	rr:SetPoint("CENTER", B, "LEFT", rX, rY)
	rr:SetShown(rOn)
	local rw = math.max(1, math.floor(R * 0.06 + 0.5))
	rr.ring:SetSize(R, R)
	rr.border:SetSize(R - 2 * rw, R - 2 * rw)
	rr.bg:SetSize(R - 4 * rw, R - 4 * rw)
	f.romboIn = R - 4 * rw

	-- Línea del nombre: [LV> NOMBRE ............ ◆3/10 ⚔
	local nameOn, nS, nX, nY = G("name")
	local lvOn, lS, lX, lY = G("level")
	lvOn = lvOn and hpOn
	local x0 = rOn and (math.floor(R / 2) + 3) or 2
	local lift = 2
	P.level:ClearAllPoints()
	P.level:SetScale(lS)
	P.level:SetPoint("BOTTOMLEFT", B, "TOPLEFT", (x0 + lX) / lS, (lift + lY) / lS)
	P.level:SetShown(lvOn)
	P.level.bg:SetShown(sname == "DIAMOND")
	P.level:SetSize(math.max(20, f.lvl:GetStringWidth() + 14), 14)
	P.name:ClearAllPoints()
	P.name:SetScale(nS)
	f.name:ClearAllPoints()
	if hpOn then
		HUI:TacFont(f.name, 12)
		P.name:SetSize(math.max(40, w - half - x0 - 70), 14)
		if lvOn then
			-- Sigue al ANCHO del nivel (cambia con el texto) pero no a su
			-- desplazamiento: mover el nivel ya no arrastra el nombre
			local dy = nY - lY + 7 - 7 * lS
			P.name:SetPoint("LEFT", P.level, "RIGHT", (4 + nX - lX) / nS, dy / nS)
		else
			P.name:SetPoint("BOTTOMLEFT", B, "TOPLEFT", (x0 + nX) / nS, (lift + nY) / nS)
		end
		f.name:SetPoint("LEFT", P.name, "LEFT")
		f.name:SetPoint("RIGHT", P.name, "RIGHT")
		f.name:SetJustifyH("LEFT")
		f.guild:Hide()
	else
		HUI:TacFont(f.name, 14)
		P.name:SetSize(w, 16)
		P.name:SetPoint("CENTER", f, "CENTER", nX / nS, nY / nS)
		f.name:SetPoint("CENTER", P.name, "CENTER")
		f.name:SetWidth(w)
		f.name:SetJustifyH("CENTER")
	end
	P.name:SetShown(nameOn)

	-- Texto de vida: dentro de la barra (A, B) o en la línea del nombre (C)
	f.hpText:ClearAllPoints()
	if st.text then
		HUI:TacFont(f.hpText, math.max(9, math.min(13, barH)))
		f.hpText:SetPoint("CENTER", f.hp, "CENTER", -4, 0)
	else
		HUI:TacFont(f.hpText, 10)
		f.hpText:SetPoint("BOTTOMRIGHT", B, "TOPRIGHT", -4, lift)
	end

	-- Iconos y misión, de derecha a izquierda en la línea del nombre
	local qOn, qS, qX, qY = G("quest")
	local iOn, iS, iX, iY = G("icons")
	P.icons:ClearAllPoints()
	P.icons:SetScale(iS)
	if st.text then
		P.icons:SetPoint("BOTTOMRIGHT", B, "TOPRIGHT", (-10 + iX) / iS, (lift + iY) / iS)
	else
		P.icons:SetPoint("BOTTOMRIGHT", f.hpText, "BOTTOMLEFT", (-4 + iX) / iS, iY / iS)
	end
	P.icons:SetShown(iOn and hpOn)
	P.quest:ClearAllPoints()
	P.quest:SetScale(qS)
	-- sigue al ANCHO de los iconos, no a su desplazamiento
	P.quest:SetPoint("BOTTOMRIGHT", P.icons, "BOTTOMLEFT", (-4 + qX - iX) / qS, (qY - iY) / qS)
	P.quest:SetShown(qOn and hpOn)

	-- Auras encima de la línea del nombre: control · debuffs ...... buffs
	local nameLine = (nameOn or lvOn or qOn) and 16 or 0
	local ay = lift + nameLine + 2
	local dOn, dS, dX, dY = G("debuffs")
	P.debuffs:ClearAllPoints()
	P.debuffs:SetScale(dS)
	P.debuffs:SetSize(6 * 21, 18)
	P.debuffs:SetPoint("BOTTOMLEFT", B, "TOPLEFT", (x0 + dX) / dS, (ay + dY) / dS)
	P.debuffs:SetShown(dOn and hpOn)
	local bOn, bS, bX, bY = G("buffs")
	P.buffs:ClearAllPoints()
	P.buffs:SetScale(bS)
	P.buffs:SetSize(4 * 19, 16)
	P.buffs:SetPoint("BOTTOMRIGHT", B, "TOPRIGHT", (-10 + bX) / bS, (ay + bY) / bS)
	P.buffs:SetShown(bOn and hpOn)
	local cOn, cS, cX, cY = G("cc")
	P.cc:ClearAllPoints()
	P.cc:SetScale(cS)
	P.cc:SetSize(24, 24)
	-- a la izquierda del sitio de los debuffs (moverlos no lo arrastra)
	P.cc:SetPoint("BOTTOMRIGHT", B, "TOPLEFT", (x0 - 4 + cX) / cS, (ay + cY) / cS)
	P.cc:SetShown(cOn and hpOn)
	f.topY = ay + ((dOn or bOn or cOn) and hpOn and 24 or 0)

	-- Marca encima de todo
	local mOn, mS, mX, mY = G("marker")
	P.marker:ClearAllPoints()
	P.marker:SetScale(mS)
	P.marker:SetSize(20, 20)
	if hpOn then
		P.marker:SetPoint("BOTTOM", B, "TOP", (-half / 2 + mX) / mS, (f.topY + 2 + mY) / mS)
	else
		P.marker:SetPoint("BOTTOM", f.name, "TOP", mX / mS, (4 + mY) / mS)
	end
	P.marker:SetShown(mOn)

	-- Lanzamiento debajo de la barra (la pestaña KICK cae bajo el rombo)
	local caOn, caS, caX, caY = G("cast")
	local cw = math.max(60, w - half - 26)
	f.cast:Resize(cw)
	P.cast:ClearAllPoints()
	P.cast:SetScale(caS)
	P.cast:SetSize(cw, 20)
	P.cast:SetPoint("TOPRIGHT", B, "BOTTOMRIGHT", (-6 + caX) / caS, (-5 + caY) / caS)
	P.cast:SetShown(caOn and hpOn)
	local tOn, tS, tX, tY = G("ctgt")
	P.ctgt:ClearAllPoints()
	P.ctgt:SetScale(tS)
	P.ctgt:SetSize(110, 13)
	-- bajo el lanzamiento: sigue su tamaño, no su desplazamiento
	P.ctgt:SetPoint("TOPRIGHT", P.cast, "BOTTOMRIGHT", (tX - caX) / tS, (-2 + tY - caY) / tS)
	P.ctgt:SetShown(tOn and caOn and hpOn)
	local drOn, drS, drX, drY = G("dr")
	P.dr:ClearAllPoints()
	P.dr:SetScale(drS)
	P.dr:SetSize(150, 13)
	P.dr:SetPoint("TOPLEFT", P.cast, "BOTTOMLEFT", (drX - caX) / drS, (-2 + drY - caY) / drS)
	P.dr:SetShown(drOn and hpOn)

	-- Amenaza: franja vertical a la izquierda del rombo
	local thOn, thS, thX, thY = G("threat")
	P.threat:ClearAllPoints()
	P.threat:SetScale(1)
	P.threat:SetSize(math.max(2, math.floor(3 * thS + 0.5)), oh + 4)
	P.threat:SetPoint("RIGHT", B, "LEFT", -(rOn and math.floor(R / 2) or 0) - 3 + thX, thY)
	P.threat:SetShown(thOn and hpOn)

	-- Regla (solo objetivo)
	local tw = w - half - 12
	f.tape:SetWidth(tw)
	for i, t in ipairs(f.tape.ticks) do
		t:ClearAllPoints()
		t:SetPoint("BOTTOMLEFT", tw * (i - 1) / (TICKS - 1), 0)
	end
	PlaceTape(f)

	on.hp, on.rombo, on.name, on.level = hpOn, rOn, nameOn, lvOn
	on.cast, on.ctgt, on.dr, on.threat = caOn and hpOn, tOn and caOn and hpOn, drOn and hpOn, thOn and hpOn
	on.debuffs, on.buffs, on.cc = dOn and hpOn, bOn and hpOn, cOn and hpOn
	on.marker, on.quest, on.icons = mOn, qOn and hpOn, iOn and hpOn
	on.tape = G("tape") and hpOn

	-- Filtros
	f.auras:SetFilter(NP:Opt(ut, "debuffs", "mine") and "HARMFUL|PLAYER" or "HARMFUL")
	f.buffs:SetFilter(NP:Opt(ut, "buffs", "purge") and BUFF_PURGE or BUFF_ALL)
	f.danger:SetShown(false)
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
local pctCurve
local function PercentCurve()
	if not pctCurve and C_CurveUtil and C_CurveUtil.CreateCurve then
		pctCurve = C_CurveUtil.CreateCurve()
		pctCurve:AddPoint(0, 0)
		pctCurve:AddPoint(1, 100)
	end
	return pctCurve
end

-- "512K  64%" (cifra y/o %). Midnight: vida SECRETA → AbbreviateNumbers y
-- UnitHealthPercent con curva, que la aceptan; nunca operamos con ella.
local function HealthText(f, u)
	local fs, ut = f.hpText, f.utype
	local num, pct = NP:Opt(ut, "hp", "num"), NP:Opt(ut, "hp", "pct")
	if f.style == "THIN" then num = false end
	if not (num or pct) then fs:SetText("") return end
	local okN, n = false, nil
	if num and AbbreviateNumbers then okN, n = pcall(AbbreviateNumbers, UnitHealth(u)) end
	local okP, p = false, nil
	if pct then
		if UnitHealthPercent and PercentCurve() then
			okP, p = pcall(UnitHealthPercent, u, true, PercentCurve())
		else
			okP, p = pcall(function()
				local m = UnitHealthMax(u)
				return (m and m > 0) and (UnitHealth(u) / m * 100) or 0
			end)
		end
	end
	local ok
	if okN and okP then ok = pcall(fs.SetFormattedText, fs, "%s  %.0f%%", n, p)
	elseif okN then ok = pcall(fs.SetText, fs, n)
	elseif okP then ok = pcall(fs.SetFormattedText, fs, "%.0f%%", p) end
	if not ok then fs:SetText("") end
end

-- Raya de ejecución (HUB-1 > NAMEPLATES > EJECUCIÓN %), solo en hostiles
local function PlaceExec(f)
	local pct = HUI.db.nameplates.execPct or 20
	local on = f.on.hp and pct > 0 and f.hostile and NP:Opt(f.utype, "hp", "exec")
	if on then
		local x = math.floor((f.innerW or 100) * pct / 100 + 0.5)
		f.exec:ClearAllPoints()
		f.exec:SetPoint("TOPLEFT", f.hp, "TOPLEFT", x, 0)
		f.exec:SetPoint("BOTTOMLEFT", f.hp, "BOTTOMLEFT", x, 0)
	end
	f.exec:SetShown(on and true or false)
end

function NP:UpdateHealth(f)
	local u = f.unit
	f.hp:SetMinMaxValues(0, UnitHealthMax(u))
	f.hp:SetValue(UnitHealth(u))
	local pred = f.hp.huiPrediction
	if pred then
		if NP:Opt(f.utype, "hp", "absorb") then
			HUI:UpdatePrediction(f.hp, u)
		else
			pred.heal:SetValue(0)
			pred.absorb:SetValue(0)
		end
	end
	HealthText(f, u)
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

-- Tipo de unidad para el diseño
local function UTypeOf(u)
	local enemy = SafeBool(UnitCanAttack, "player", u)
	if SafeBool(UnitIsPlayer, u) then return enemy and "ENEMY_PLAYER" or "FRIEND_PLAYER" end
	return enemy and "ENEMY_NPC" or "FRIEND_NPC"
end
NP.UTypeOf = UTypeOf

local function ClassOf(u)
	local ok, _, class = pcall(UnitClass, u)
	if ok and class and not IsSecret(class) then return class end
end

local function ClassColor(class)
	local cc = class and RAID_CLASS_COLORS[class]
	return cc and { cc.r, cc.g, cc.b, 1 }
end

-- Color de la barra según HUB-1 > NAMEPLATES > COLOR DE BARRA
local function BaseColor(f, u, isPlayer, gray)
	local mode = NP:ColorMode(f.utype)
	if (mode == "CLASS" or mode == "THREAT") and isPlayer then
		local c = ClassColor(ClassOf(u))
		if c then return c end
	end
	if mode == "REACTION" or mode == "CLASS" or mode == "THREAT" then
		if SafeBool(UnitIsTapDenied, u) then return { 0.5, 0.5, 0.5, 1 } end
		if gray then return { 0.42, 0.42, 0.42, 1 } end
		if SafeBool(UnitIsFriend, "player", u) then return C.led end
		local ok, r = pcall(UnitReaction, u, "player")
		if ok and type(r) == "number" and not IsSecret(r) and r == 4 then return C.warn end
		return C.accent
	end
	if gray then return { 0.42, 0.42, 0.42, 1 } end
	return Reaction(u)
end

function NP:PaintHp(f)
	local col = (NP:ColorMode(f.utype) == "THREAT" and f.threatCol) or f.baseCol or C.accent
	PaintBar(f.hp, col)
end

-- Rombo: icono de clase o retrato, fondo teñido, borde por rango
local function PaintRombo(f, u, isPlayer, cl, previewTex)
	if not f.on.rombo then return end
	local rf, ut = f.P.rombo, f.utype
	local size = f.romboIn or 20
	local class = previewTex == nil and isPlayer and ClassOf(u) or f.previewClass
	local coords = isPlayer and class and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
	local cc = isPlayer and ClassColor(class)
	local tint = cc or f.baseCol or C.bgHi
	rf.bg:SetVertexColor(tint[1] * 0.32 + 0.04, tint[2] * 0.32 + 0.04, tint[3] * 0.32 + 0.04, 1)
	local bc = (cl and NP:Opt(ut, "rombo", "rank")) and { cl.r, cl.g, cl.b, 1 } or C.border
	rf.border:SetVertexColor(bc[1], bc[2], bc[3], 1)
	-- El retrato solo se vuelve a pintar si cambia la unidad
	local okG, guid = pcall(UnitGUID, u or "none")
	local key = previewTex or (okG and guid and not IsSecret(guid) and guid) or nil
	if key and f.portGUID == key then return end
	f.portGUID = key
	if coords and NP:Opt(ut, "rombo", "classIcon") then
		if not HUI:CustomClassIcon(rf.pic, class, previewTex == nil and u or nil, previewTex ~= nil) then
			rf.pic:SetTexture(CLASS_ICONS)
			rf.pic:SetTexCoord(unpack(coords))
		end
		rf.pic:SetSize(size * 0.8, size * 0.8)
		rf.pic:Show()
	elseif not isPlayer and NP:Opt(ut, "rombo", "portrait") then
		if previewTex then
			rf.pic:SetTexture(previewTex)
		else
			SetPortraitTexture(rf.pic, u)
		end
		rf.pic:SetTexCoord(0.12, 0.88, 0.12, 0.88)
		rf.pic:SetSize(size, size)
		rf.pic:Show()
	else
		rf.pic:Hide()
	end
end

-- Progreso de misión del bicho (líneas de objetivo de su tooltip)
local function QuestProgress(unit)
	if not (C_TooltipInfo and C_TooltipInfo.GetUnit) then return end
	local QO = Enum.TooltipDataLineType and Enum.TooltipDataLineType.QuestObjective
	if not QO then return end
	local ok, res = pcall(function()
		local data = C_TooltipInfo.GetUnit(unit)
		if not (data and data.lines) then return end
		for _, line in ipairs(data.lines) do
			local txt = line.leftText
			if line.type == QO and type(txt) == "string" and not IsSecret(txt) then
				local a, b = txt:match("(%d+)%s*/%s*(%d+)")
				a, b = tonumber(a), tonumber(b)
				if a and b and a < b then return a .. "/" .. b end
				local p = tonumber(txt:match("(%d+)%%"))
				if p and p < 100 then return p .. "%" end
			end
		end
	end)
	if ok then return res end
end

function NP:UpdateQuest(f)
	local txt = f.on.quest and not SafeBool(UnitIsPlayer, f.unit) and QuestProgress(f.unit)
	f.quest:SetText(txt or "")
	f.P.quest.gem:SetShown(txt and true or false)
	f.P.quest:SetSize(txt and (f.quest:GetStringWidth() + 12) or 1, 14)
end

function NP:UpdateIcons(f)
	local u, ut, P = f.unit, f.utype, f.P
	local w = 0
	local fac = f.on.icons and NP:Opt(ut, "icons", "faction") and SafeBool(UnitIsPlayer, u) and SafeVal(UnitFactionGroup, u)
	if fac == "Alliance" or fac == "Horde" then
		f.faction:SetTexture([[Interface\TargetingFrame\UI-PVP-]] .. fac)
		f.faction:SetTexCoord(0, 0.62, 0, 0.62)
		f.faction:Show()
		w = 16
	else
		f.faction:Hide()
	end
	local comb = f.on.icons and NP:Opt(ut, "icons", "combat") and SafeBool(UnitAffectingCombat, u)
	f.combat:ClearAllPoints()
	f.combat:SetPoint("RIGHT", P.icons, "RIGHT", -(w > 0 and w + 2 or 0), 0)
	f.combat:SetShown(comb and true or false)
	if comb then w = w + (w > 0 and 13 or 11) end
	P.icons:SetSize(math.max(1, w), 14)
end

-- Marca de banda propia. Si el dato llega secreto, se deja la de Blizzard.
function NP:UpdateMarker(f)
	local uf = f:GetParent() and f:GetParent().UnitFrame
	local blizz = uf and uf.RaidTargetFrame
	local idx = f.on.marker and SafeVal(GetRaidTargetIndex, f.unit)
	if type(idx) == "number" and idx > 0 then
		SetRaidTargetIconTexture(f.mark, idx)
		f.mark:Show()
		if blizz then pcall(blizz.SetAlpha, blizz, 0) end
	else
		f.mark:Hide()
		if blizz then pcall(blizz.SetAlpha, blizz, f.on.marker and 1 or 0) end
	end
	PlaceTape(f)
end

-- A quién va el lanzamiento (el objetivo del bicho mientras lanza)
function NP:UpdateCastTarget(f)
	local fs = f.ctgt
	if not (f.on.ctgt and f.cast.casting) then fs:SetText("") return end
	local tu = f.unit .. "target"
	if not SafeBool(UnitExists, tu) then fs:SetText("") return end
	local onlyMe = NP:Opt(f.utype, "ctgt", "onlyMe")
	local okMe, me = pcall(UnitIsUnit, tu, "player")
	if okMe and not IsSecret(me) then
		if me then
			fs:SetText(L["> TÚ"])
			fs:SetTextColor(unpack(C.accent))
			return
		end
		if onlyMe then fs:SetText("") return end
		local okP, pet = pcall(UnitIsUnit, tu, "pet")
		if okP and not IsSecret(pet) and pet and NP:Opt(f.utype, "ctgt", "pet") then
			fs:SetText(L["> TU MASCOTA"])
			fs:SetTextColor(unpack(C.warn))
			return
		end
	elseif onlyMe then
		fs:SetText("")
		return
	end
	local ok, name = pcall(UnitName, tu)
	if not ok or not pcall(fs.SetFormattedText, fs, "> %s", SafeUpper(name)) then fs:SetText("") return end
	local cc = ClassColor(ClassOf(tu))
	if cc then fs:SetTextColor(cc[1], cc[2], cc[3]) else fs:SetTextColor(unpack(C.text)) end
end

---------------------------------------------------------------------------
-- Rendimientos decrecientes (DR) sobre jugadores enemigos, por el registro
-- de combate (Forever; en Midnight los addons ya no lo reciben y la pieza
-- se queda vacía). Tras quitarse el control, 18 s para volver a cero.
---------------------------------------------------------------------------
local DR_RESET = 18
local drState = {} -- guid -> { categoría -> { n = aplicaciones, reset = hora } }

function NP:OnCombatLog()
	if not CombatLogGetCurrentEventInfo then return end
	local _, sub, _, _, _, _, _, dst, _, dstFlags, _, spellId, spellName = CombatLogGetCurrentEventInfo()
	if sub ~= "SPELL_AURA_APPLIED" and sub ~= "SPELL_AURA_REMOVED" and sub ~= "SPELL_AURA_REFRESH" then return end
	local cat = DR_ID[spellId] or DR_NAME[spellName]
	if not cat or not dst then return end
	if not (dstFlags and COMBATLOG_OBJECT_TYPE_PLAYER and bit.band(dstFlags, COMBATLOG_OBJECT_TYPE_PLAYER) > 0) then return end
	local g = drState[dst] or {}
	drState[dst] = g
	local s, now = g[cat], GetTime()
	if sub == "SPELL_AURA_REMOVED" then
		if s then s.reset = now + DR_RESET end
	else
		if not s or (s.reset and now > s.reset) then
			s = { n = 0 }
			g[cat] = s
		end
		if sub == "SPELL_AURA_APPLIED" then s.n = s.n + 1 end
		s.reset = nil
	end
end

local DR_STEP = { [1] = { "1/2", "4fd16a" }, [2] = { "1/4", "e8b23a" } }
function NP:UpdateDR(f)
	if not (f.on.dr and f.utype == "ENEMY_PLAYER") then f.drText:SetText("") return end
	local guid = SafeVal(UnitGUID, f.unit)
	local g = guid and drState[guid]
	if not g then f.drText:SetText("") return end
	local now, out = GetTime(), {}
	for _, cat in ipairs(DR_ORDER) do
		local s = g[cat]
		if s and s.n > 0 and not (s.reset and now > s.reset) then
			local step = DR_STEP[s.n] or { L["INM"], "ff4040" }
			out[#out + 1] = "|cff" .. step[2] .. NP.DR_LABEL[cat] .. " " .. step[1] .. "|r"
		end
	end
	f.drText:SetText(table.concat(out, "  "))
end

function NP:UpdateInfo(f)
	local u = f.unit
	local isPlayer = SafeBool(UnitIsPlayer, u)
	f.name:SetText(SafeUpper(UnitName(u)))
	local lvl = UnitLevel(u)
	local ok, txt = pcall(function() return (lvl and lvl > 0) and ("LV " .. lvl) or "LV ??" end)
	-- Rare / élite / jefe: sufijo de color (LV 62+, LV 62 R, LV ?? B) y borde
	local cl = HUI:GetClassification(u)
	f.classif = cl
	if ok and cl then txt = txt .. " |cff" .. cl.hex .. cl.short .. "|r" end
	f.lvl:SetText(ok and txt or "")
	f.P.level:SetSize(math.max(20, f.lvl:GetStringWidth() + 14), 14)
	-- Dificultad (solo PNJ/mobs, no jugadores):
	--  · nivel con el color de dificultad
	--  · gris (no da experiencia): nombre y barra de vida en gris
	--  · naranja/rojo (peligroso): franja de aviso bajo la barra
	local cok, r, g, b, cat = pcall(LevelColor, u, lvl)
	local diff = cok and r and not isPlayer
	f.hostile = SafeBool(UnitCanAttack, "player", u) and not SafeBool(UnitIsFriend, "player", u)
	local foe = diff and f.hostile
	if diff then f.lvl:SetTextColor(r, g, b) else f.lvl:SetTextColor(unpack(C.dim)) end
	local gray = foe and cat == "gray"
	f.baseCol = BaseColor(f, u, isPlayer, gray)
	-- Nombre: color de clase (jugadores) o del tipo en solo nombre
	local ncol = C.text
	if gray then
		ncol = { 0.55, 0.55, 0.55 }
	elseif isPlayer and NP:Opt(f.utype, "name", "classColor") then
		ncol = ClassColor(ClassOf(u)) or ncol
	elseif not f.on.hp then
		ncol = f.baseCol
	end
	f.name:SetTextColor(ncol[1], ncol[2], ncol[3])
	-- Hermandad bajo el nombre (solo nombre)
	local guild = (not f.on.hp) and isPlayer and NP:Opt(f.utype, "name", "guild") and GetGuildInfo and SafeVal(GetGuildInfo, u)
	if type(guild) == "string" and guild ~= "" then
		f.guild:SetFormattedText("<%s>", guild)
		f.guild:Show()
	else
		f.guild:Hide()
	end
	if f.on.hp and foe and (cat == "orange" or cat == "red") then
		f.danger:SetVertexColor(r, g, b)
		f.danger:Show()
	else
		f.danger:Hide()
	end
	PaintRombo(f, u, isPlayer, cl)
	PlaceExec(f)
	self:UpdateIcons(f)
	self:UpdateQuest(f)
	self:UpdateMarker(f)
	self:UpdateTarget(f)
	self:PaintHp(f)
end

function NP:UpdateTarget(f)
	local isTarget
	if f.preview then isTarget = f.previewTarget else isTarget = SafeBool(UnitIsUnit, f.unit, "target") end
	f.isTarget = isTarget
	local cl = f.classif
	f.P.hp.outer:SetVertexColor(unpack(isTarget and C.accent or C.border))
	for _, line in ipairs(f.panel.huiBorder or EMPTY) do
		if isTarget then line:SetVertexColor(unpack(C.accent))
		elseif cl then line:SetVertexColor(cl.r, cl.g, cl.b, 1)
		else line:SetVertexColor(unpack(C.border)) end
	end
	f.tape:SetShown(isTarget and f.on.tape and (f.preview or #steps > 0) or false)
	if f.preview and f.tape:IsShown() then
		-- muestra: cuerpo a cuerpo
		f.tape.label:SetText("MELEE")
		f.tape.pointer:ClearAllPoints()
		f.tape.pointer:SetPoint("BOTTOM", f.tape, "BOTTOMLEFT", 0, 0)
		f.tape.pointer:SetVertexColor(unpack(C.led))
	end
	if not f.preview then f:SetFrameLevel(isTarget and 20 or 5) end
	self:ApplyLook(f)
	if isTarget and not f.preview then self:UpdateRange(f) end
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

-- Devuelve el color de la amenaza (para COLOR DE BARRA = AMENAZA) o nil
local function Aggro(f)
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
		return col
	elseif secretMe and f.threat.SetVertexColorFromBoolean then
		-- Sin nivel de amenaza: al menos "te ataca a ti / a otro"
		if tank then f.threat:SetVertexColorFromBoolean(me, GREEN, RED)
		else f.threat:SetVertexColorFromBoolean(me, RED, NONE) end
		f.threat:Show()
	elseif okMe and not secretMe then
		local col = tank and (isMe and GREEN or RED) or (isMe and RED or nil)
		if col then f.threat:SetVertexColor(col:GetRGBA()) f.threat:Show() else f.threat:Hide() end
		return col
	else
		f.threat:Hide()
	end
end

function NP:UpdateAggro(f)
	local col = Aggro(f)
	local tc = col and { col:GetRGB() } or nil
	local old = f.threatCol
	f.threatCol = tc
	local changed = (tc and tc[1]) ~= (old and old[1]) or (tc and tc[2]) ~= (old and old[2])
	if changed and NP:ColorMode(f.utype) == "THREAT" then
		NP:PaintHp(f)
	end
end

-- Tamaño, flechas y atenuado (HUB-1 > NAMEPLATES; en vivo)
function NP:ApplyLook(f)
	local cfg = HUI.db.nameplates
	local isTarget = f.isTarget
	if not f.preview then
		local scale = cfg.scale or 1
		if isTarget then scale = scale * (cfg.targetScale or 1.1) end
		f:SetScale(scale)
	end
	local arrows = isTarget and cfg.arrows ~= false and f.on.hp
	f.arrowL:ClearAllPoints()
	f.arrowL:SetPoint("RIGHT", f.on.rombo and f.P.rombo or f.P.hp, "LEFT", -8, 0)
	f.arrowR:ClearAllPoints()
	f.arrowR:SetPoint("LEFT", f.P.hp, "RIGHT", 7, 0)
	for _, a in ipairs({ f.arrowL, f.arrowR }) do
		if arrows then
			DrawArrow(a, cfg.arrowStyle or "CHEVRON", cfg.arrowColor or "WHITE")
			local animate = cfg.arrowAnim ~= false and not f.preview
			if a.animate ~= animate then
				a.animate = animate
				if animate and a:IsShown() then a.anim:Play() elseif not animate then a.anim:Stop() end
			end
		end
		a:SetShown(arrows and true or false)
	end
	f.aggro:ClearAllPoints()
	f.aggro:SetPoint("LEFT", f.P.hp, "RIGHT", arrows and (ARROW_W + 12) or 5, 0)
	local alpha = 1
	if f.preview then
		if f.previewRange then alpha = 0.45 end
	else
		if cfg.dimOthers and not isTarget and UnitExists("target") then alpha = 0.45 end
		if f.far and cfg.fadeRange ~= false then alpha = math.min(alpha, 0.5) end
	end
	f:SetAlpha(alpha)
end

function NP:RefreshColors()
	for _, f in pairs(active) do self:UpdateInfo(f) end
end

-- Apilar o superponer placas y su separación (CVars de Blizzard; solo si
-- se tocaron en HUB-1, fuera de combate)
local cvarPending
function NP:ApplyCVars()
	local np = HUI.db.nameplates
	if InCombatLockdown() then cvarPending = true return end
	cvarPending = nil
	if np.stack ~= nil then pcall(SetCVar, "nameplateMotion", np.stack and 1 or 0) end
	if np.overlapV then pcall(SetCVar, "nameplateOverlapV", np.overlapV) end
end

-- ¿Fuera del alcance de tu hechizo más largo? (solo si llega a 25 yd o más:
-- un guerrero no tiene nada útil y no se atenúa nada)
local function FarAway(unit)
	local s = steps[#steps]
	if not s or s.range < 25 then return false end
	for _, id in ipairs(s.spells) do
		local r = C_Spell.IsSpellInRange(id, unit)
		if r ~= false then return false end
	end
	return true
end

function NP:UpdateRange(f)
	local txt, frac = RangeTo(f.unit)
	if not txt then f.tape:Hide() return end
	f.tape.label:SetText(txt)
	f.tape.pointer:ClearAllPoints()
	f.tape.pointer:SetPoint("BOTTOM", f.tape, "BOTTOMLEFT", (f.tape:GetWidth() or (W - 12)) * frac, 0)
	f.tape.pointer:SetVertexColor(unpack(frac == 0 and C.led or frac >= 1 and C.accent or C.warn))
end

local function UpdateAuras(f, unit, onlyRows)
	for k, set in pairs(f.sets) do
		if f.on[k] then
			if not (onlyRows and set.managed) then set:Update(unit) end
		elseif not onlyRows then
			set:Clear()
		end
	end
end

-- Repintado completo de una placa (al aparecer o al cambiar el diseño)
function NP:Refresh(f)
	local u = f.unit
	f.utype = UTypeOf(u)
	self:Layout(f)
	self:UpdateInfo(f)
	self:UpdateHealth(f)
	if f.on.cast then f.cast:SetUnit(u) else f.cast:Clear() end
	UpdateAuras(f, u)
	self:UpdateAggro(f)
	self:UpdateDR(f)
	self:UpdateCastTarget(f)
end

function NP:ApplySettings()
	for _, f in pairs(active) do self:Refresh(f) end
	self:ApplyCVars()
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
	f.far = nil
	active[unit] = f
	f:Show()
	-- DESPUÉS de mostrar la nuestra y protegido: en instancias la placa de
	-- Blizzard está restringida y un fallo aquí dejaba la placa sin mostrar
	-- (también en Forever: ahí salvo la fila de auras de Blizzard)
	pcall(SweepEscapes, plate.UnitFrame, 0)
	-- Blizzard termina de montar la placa después de este evento
	C_Timer.After(0.2, function() pcall(SweepEscapes, plate.UnitFrame, 0) end)
	self:Refresh(f)
end

function NP:OnRemoved(unit)
	local f = active[unit]
	if f then
		f.cast:Clear()
		for _, set in pairs(f.sets) do set:Clear() end
		HideAggro(f)
		f.ctgt:SetText("")
		f:Hide()
		f.unit = nil
		active[unit] = nil
	end
end

---------------------------------------------------------------------------
-- Vista previa de HUB-1 > NAMEPLATES: una placa de verdad con datos de muestra
---------------------------------------------------------------------------
function NP:CreatePreview(parent)
	if not next(DR_ID) then BuildDR() end
	local f = CreatePlateFrame(parent, true)
	f.utype = "ENEMY_NPC"
	return f
end

-- s: target, cast, locked, quest, shield, exec, range, marker, rank (NORMAL/ELITE/RARE/BOSS/NEUTRAL)
local PREVIEW_PORTRAIT = { ENEMY_NPC = [[Interface\Icons\Ability_Hunter_Pet_Raptor]], FRIEND_NPC = [[Interface\Icons\INV_Drink_05]] }
function NP:PaintPreview(f, ut, s)
	f.utype = ut
	f.previewTarget, f.previewRange = s.target, s.range
	self:Layout(f)
	local isPlayer = ut == "ENEMY_PLAYER" or ut == "FRIEND_PLAYER"
	local enemy = ut == "ENEMY_NPC" or ut == "ENEMY_PLAYER"
	f.hostile = enemy and s.rank ~= "NEUTRAL"
	local CL = HUI.CLASSIF or EMPTY
	local cl = ut == "ENEMY_NPC" and ({ ELITE = CL.elite, RARE = CL.rare, BOSS = CL.boss })[s.rank] or nil
	f.classif = cl
	local _, myClass = UnitClass("player")
	f.previewClass = (ut == "ENEMY_PLAYER") and (myClass == "MAGE" and "ROGUE" or "MAGE") or myClass

	-- Nombre y nivel
	local names = { ENEMY_NPC = "RAZORMANE BATTLEGUARD", ENEMY_PLAYER = "CHEESANATOR",
		FRIEND_PLAYER = SafeUpper(UnitName("player")), FRIEND_NPC = "INNKEEPER ALLISON" }
	f.name:SetText(names[ut])
	local lv = UnitLevel("player")
	local txt = (cl == CL.boss) and "LV ??" or ("LV " .. lv)
	if cl then txt = txt .. " |cff" .. cl.hex .. cl.short .. "|r" end
	f.lvl:SetText(txt)
	if cl == CL.boss then f.lvl:SetTextColor(1, 0.1, 0.1) else f.lvl:SetTextColor(1, 0.82, 0) end
	f.P.level:SetSize(math.max(20, f.lvl:GetStringWidth() + 14), 14)

	-- Color de la barra
	local mode = NP:ColorMode(ut)
	local col
	if isPlayer and (mode == "CLASS" or mode == "THREAT" or (mode == "AUTO" and HUI.db.style and HUI.db.style.health == "CLASS")) then
		col = ClassColor(f.previewClass)
	end
	if not col then
		if not enemy then col = C.led
		elseif s.rank == "NEUTRAL" then col = C.warn
		else col = C.accent end
	end
	f.baseCol = col
	f.threatCol = (mode == "THREAT" and enemy) and { RED:GetRGB() } or nil
	self:PaintHp(f)
	local ncol = C.text
	if isPlayer and NP:Opt(ut, "name", "classColor") then ncol = ClassColor(f.previewClass) or ncol
	elseif not f.on.hp then ncol = col end
	f.name:SetTextColor(ncol[1], ncol[2], ncol[3])
	if not f.on.hp and isPlayer and NP:Opt(ut, "name", "guild") then
		f.guild:SetText("<HARDWARE>")
		f.guild:Show()
	else
		f.guild:Hide()
	end

	-- Vida, absorción y textos
	local hp = s.exec and 16 or 64
	f.hp:SetMinMaxValues(0, 100)
	f.hp:SetValue(hp)
	local pred = f.hp.huiPrediction
	if pred then
		pred.heal:SetMinMaxValues(0, 100)
		pred.heal:SetValue(0)
		pred.absorb:SetMinMaxValues(0, 100)
		pred.absorb:SetValue((s.shield and NP:Opt(ut, "hp", "absorb")) and 12 or 0)
	end
	local num = NP:Opt(ut, "hp", "num") and f.style ~= "THIN"
	local pct = NP:Opt(ut, "hp", "pct")
	local n = s.exec and "142K" or "512K"
	if num and pct then f.hpText:SetFormattedText("%s  %d%%", n, hp)
	elseif num then f.hpText:SetText(n)
	elseif pct then f.hpText:SetFormattedText("%d%%", hp)
	else f.hpText:SetText("") end
	f.danger:Hide()
	PlaceExec(f)
	PaintRombo(f, nil, isPlayer, cl, isPlayer and ("class-" .. tostring(f.previewClass)) or PREVIEW_PORTRAIT[ut] or PREVIEW_PORTRAIT.ENEMY_NPC)

	-- Auras de muestra
	for k, list in pairs(f.fake) do
		for _, b in ipairs(list) do b:SetShown(f.on[k] and (k ~= "cc" or s.cast) or false) end
	end
	for _, set in pairs(f.sets) do set:Clear() end

	-- Misión, iconos, marca, amenaza
	local q = f.on.quest and s.quest and ut == "ENEMY_NPC"
	f.quest:SetText(q and "3/10" or "")
	f.P.quest.gem:SetShown(q and true or false)
	f.P.quest:SetSize(q and (f.quest:GetStringWidth() + 12) or 1, 14)
	local w = 0
	local fac = UnitFactionGroup("player")
	if enemy and isPlayer then fac = (fac == "Horde") and "Alliance" or "Horde" end
	if f.on.icons and isPlayer and NP:Opt(ut, "icons", "faction") and (fac == "Alliance" or fac == "Horde") then
		f.faction:SetTexture([[Interface\TargetingFrame\UI-PVP-]] .. fac)
		f.faction:SetTexCoord(0, 0.62, 0, 0.62)
		f.faction:Show()
		w = 16
	else
		f.faction:Hide()
	end
	local comb = f.on.icons and NP:Opt(ut, "icons", "combat") and enemy
	f.combat:ClearAllPoints()
	f.combat:SetPoint("RIGHT", f.P.icons, "RIGHT", -(w > 0 and w + 2 or 0), 0)
	f.combat:SetShown(comb and true or false)
	if comb then w = w + (w > 0 and 13 or 11) end
	f.P.icons:SetSize(math.max(1, w), 14)
	if f.on.marker and s.marker then
		SetRaidTargetIconTexture(f.mark, 1)
		f.mark:Show()
	else
		f.mark:Hide()
	end
	f.threat:SetVertexColor(RED:GetRGBA())
	f.threat:SetShown(enemy)
	f.aggro:SetText(L["TÚ"])
	f.aggro:SetTextColor(unpack(C.accent))
	f.aggro:SetShown(enemy and HUI.db.nameplates.aggro ~= false)

	-- Lanzamiento quieto (sin unidad: la barra no se mueve)
	local cb = f.cast
	cb.unit, cb.casting, cb.holdUntil, cb.durObj = nil, nil, nil, nil
	if f.on.cast and s.cast then
		cb.flash:Hide()
		cb.icon:SetTexture([[Interface\Icons\Spell_Nature_CorrosiveBreath]])
		cb.text:SetText(isPlayer and "POLYMORPH" or "VENOM SPIT")
		cb.text:SetTextColor(unpack(C.text))
		cb.time:SetText("0.8")
		cb.bar:SetMinMaxValues(0, 1)
		cb.bar:SetValue(0.62)
		cb.barBG:SetVertexColor(unpack(C.bgHi))
		cb:PaintKick(s.locked and true or false, false)
		cb.shield:SetAlpha(0)
		cb:Show()
	else
		cb:Hide()
	end
	if f.on.ctgt and s.cast then
		f.ctgt:SetText(L["> TÚ"])
		f.ctgt:SetTextColor(unpack(C.accent))
	else
		f.ctgt:SetText("")
	end
	if f.on.dr and ut == "ENEMY_PLAYER" then
		f.drText:SetText("|cff4fd16a" .. NP.DR_LABEL.STUN .. " 1/2|r  |cffe8b23a" .. NP.DR_LABEL.FEAR .. " 1/4|r")
	else
		f.drText:SetText("")
	end
	PlaceTape(f)
	self:UpdateTarget(f)
end

---------------------------------------------------------------------------
-- Arranque
---------------------------------------------------------------------------
function NP:Enable()
	self:BuildRangeSteps()
	BuildDR()

	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "PLAYER_TARGET_CHANGED",
		"UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_NAME_UPDATE", "UNIT_LEVEL", "UNIT_FACTION",
		"UNIT_FLAGS", "SPELLS_CHANGED", "PLAYER_ENTERING_WORLD", "UNIT_AURA",
		"UNIT_TARGET", "UNIT_THREAT_LIST_UPDATE", "UNIT_THREAT_SITUATION_UPDATE", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED",
		"PLAYER_ROLES_ASSIGNED", "PLAYER_SPECIALIZATION_CHANGED", "GROUP_ROSTER_UPDATE", "PLAYER_LEVEL_UP",
		"RAID_TARGET_UPDATE", "QUEST_LOG_UPDATE", "UNIT_PORTRAIT_UPDATE")
	-- Registro de combate (DR): en Forever ya es una función protegida
	-- (ADDON_ACTION_FORBIDDEN): allí no se registra y el DR no se muestra
	if not HUI.IS_FOREVER then HUI:SafeRegister(ev, "COMBAT_LOG_EVENT_UNFILTERED") end
	for _, e in ipairs(HUI.PREDICTION_EVENTS or EMPTY) do HUI:SafeRegister(ev, e) end
	for e in pairs(HUI.CAST_EVENTS) do HUI:SafeRegister(ev, e) end
	local PRED = {}
	for _, e in ipairs(HUI.PREDICTION_EVENTS or EMPTY) do PRED[e] = true end
	local questPending
	ev:SetScript("OnEvent", function(_, event, unit)
		if event == "COMBAT_LOG_EVENT_UNFILTERED" then return NP:OnCombatLog() end
		if HUI.CAST_EVENTS[event] then
			local f = unit and active[unit]
			if f and f.on.cast then
				f.cast:HandleEvent(event)
				NP:UpdateCastTarget(f)
			end
			return
		end
		if event == "PLAYER_REGEN_ENABLED" or event == "PLAYER_REGEN_DISABLED" then
			-- Forever: al entrar/salir de combate cambia si las auras son secretas
			local function Refresh()
				for u, pf in pairs(active) do UpdateAuras(pf, u, true) end
			end
			Refresh()
			C_Timer.After(0.3, Refresh)
			if event == "PLAYER_REGEN_DISABLED" then return end
			if cvarPending then NP:ApplyCVars() end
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
		elseif event == "RAID_TARGET_UPDATE" then
			for _, f in pairs(active) do NP:UpdateMarker(f) end
		elseif event == "QUEST_LOG_UPDATE" then
			-- Llega muchas veces seguidas: una pasada como mucho cada medio segundo
			if questPending then return end
			questPending = true
			C_Timer.After(0.5, function()
				questPending = nil
				for _, f in pairs(active) do NP:UpdateQuest(f) end
			end)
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
				if event == "UNIT_TARGET" then NP:UpdateCastTarget(f) end
			elseif event == "UNIT_AURA" then
				UpdateAuras(f, unit, true)
			elseif event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" or PRED[event] then
				NP:UpdateHealth(f)
			elseif event == "UNIT_PORTRAIT_UPDATE" then
				f.portGUID = nil
				NP:UpdateInfo(f)
			elseif event == "UNIT_FACTION" or event == "UNIT_NAME_UPDATE" then
				-- Puede cambiar de tipo (un aliado que se vuelve hostil): repintado completo
				local ut = UTypeOf(unit)
				if ut ~= f.utype then NP:Refresh(f) else NP:UpdateInfo(f) end
			else
				NP:UpdateInfo(f)
			end
		end
	end)

	-- Distancia del objetivo: 5 veces por segundo. Aggro, iconos, alcance,
	-- DR y a quién apunta: cada 0.4 s (por si falta algún evento)
	local tick = 0
	C_Timer.NewTicker(0.2, function()
		tick = tick + 1
		local cfg = HUI.db.nameplates
		for _, f in pairs(active) do
			if f.isTarget then NP:UpdateRange(f) end
			if tick % 2 == 0 then
				NP:UpdateAggro(f)
				if f.on.icons then NP:UpdateIcons(f) end
				if f.on.dr then NP:UpdateDR(f) end
				if f.cast.casting then NP:UpdateCastTarget(f) end
				local far = cfg.fadeRange ~= false and f.hostile and FarAway(f.unit) or false
				if far ~= (f.far or false) then
					f.far = far
					NP:ApplyLook(f)
				end
			end
		end
	end)
	tank = IAmTank()
	self:ApplyCVars()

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
