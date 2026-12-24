-- Enso · AS-1 Aspecto / forma y armas (solo WoW Forever)
--
--      ◆   ASPECT OF THE HAWK
--     ◆◆◆  MH  Instant Poison · 24m
--      ◆   OH  Sharpened · 12m
--
-- Un rombo con el icono del aspecto (cazador), aura (paladín), actitud
-- (guerrero) o forma (druida) activos; vacío y en rojo si no llevas ninguno
-- (cazador / paladín / guerrero). Debajo, lo que llevan las armas: venenos,
-- imbuciones, aceites y piedras con su tiempo. El cliente solo informa de UNA
-- mejora por arma (GetWeaponEnchantInfo), así que se leen las líneas verdes
-- con tiempo del tooltip del arma: salen las dos (imbución + aceite).
-- Formas: GetShapeshiftFormInfo · aspectos y auras: por nombre en tus bufos
-- (en combate los bufos son secretos en Forever: se queda el último visto).
-- Implementación propia (idea estudiada en EllesmereUI; sin copiar código).

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local AS = HUI:NewModule("Stance")

local TEX = M.path .. [[Textures\]]
local P = 40 -- rombo

-- Hechizo base de cada aspecto / aura (el nombre del bufo no cambia con el rango)
local BUFF_SPELLS = {
	HUNTER = { 13165, 13163, 5118, 13159, 13161, 20043 },
	PALADIN = { 465, 7294, 19746, 19876, 19888, 19891, 20218 },
}
local WANTS = { HUNTER = true, PALADIN = true, WARRIOR = true, DRUID = false }

local GetName = (C_Spell and C_Spell.GetSpellName) or function(id) return (GetSpellInfo(id)) end
local GetIcon = (C_Spell and C_Spell.GetSpellTexture) or GetSpellTexture

---------------------------------------------------------------------------
-- Lectura
---------------------------------------------------------------------------
local buffNames
local function BuffNames(class)
	if buffNames then return buffNames end
	buffNames = {}
	for _, id in ipairs(BUFF_SPELLS[class] or {}) do
		local n = GetName(id)
		if n then buffNames[n] = id end
	end
	return buffNames
end

-- Devuelve icono y nombre de lo activo, o nil
function AS:Active()
	-- Actitudes y formas (barra de formas)
	local n = GetNumShapeshiftForms and GetNumShapeshiftForms() or 0
	for i = 1, n do
		local icon, active, _, spellID = GetShapeshiftFormInfo(i)
		if active then return icon, spellID and GetName(spellID) or "" end
	end
	-- Aspectos y auras: por nombre en los bufos (fuera de combate)
	local names = BuffNames(self.class)
	if not next(names) then return nil end
	local ok, icon, name = pcall(function()
		for i = 1, 40 do
			local a = C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL")
			if not a then break end
			if names[a.name] then return a.icon, a.name end
		end
	end)
	if ok then
		self.lastBuff = icon and { icon, name } or false
		return icon, name
	end
	-- secreto (en combate): lo último que se vio
	if self.lastBuff then return self.lastBuff[1], self.lastBuff[2] end
end

-- Mejoras de un arma: líneas verdes con "(N min)" / "(N sec)" / "(N h)" del tooltip
local scan
local function WeaponBuffs(slot)
	if not scan then
		scan = CreateFrame("GameTooltip", "Enso_StanceScan", nil, "GameTooltipTemplate")
	end
	scan:SetOwner(WorldFrame, "ANCHOR_NONE")
	scan:ClearLines()
	local ok = pcall(scan.SetInventoryItem, scan, "player", slot)
	local out = {}
	if not ok then return out end
	for i = 2, scan:NumLines() do
		local fs = _G["Enso_StanceScanTextLeft" .. i]
		local txt = fs and fs:GetText()
		if txt and not (issecretvalue and issecretvalue(txt)) then
			local r, g, b = fs:GetTextColor()
			local name, t = txt:match("^(.-)%s*%((%d+%s*%a+)%)%s*$")
			if name and g > 0.8 and r < 0.3 and b < 0.3 then
				out[#out + 1] = { name = name:gsub("%s*%(.-%)$", ""), time = t }
			end
		end
	end
	scan:Hide()
	return out
end

---------------------------------------------------------------------------
-- Panel
---------------------------------------------------------------------------
function AS:Build()
	local f = CreateFrame("Frame", "Enso_Stance", UIParent)
	f:SetSize(220, P + 4)
	f:SetFrameStrata("MEDIUM")
	self.frame = f
	local function D(size, sub, col)
		local t = f:CreateTexture(nil, "BACKGROUND", nil, sub)
		t:SetTexture(TEX .. "diamond.tga")
		t:SetSize(size, size)
		t:SetPoint("CENTER", f, "LEFT", P / 2 + 2, 0)
		t:SetVertexColor(unpack(col))
		return t
	end
	D(P, 1, { 0.045, 0.05, 0.058, 1 })
	self.border = D(P - 4, 2, C.border)
	self.inner = D(P - 8, 3, C.bgHi)
	local icon = f:CreateTexture(nil, "ARTWORK")
	icon:SetSize(P - 8, P - 8)
	icon:SetPoint("CENTER", self.inner, "CENTER")
	local m = f:CreateMaskTexture()
	m:SetTexture(TEX .. "diamond.tga", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	m:SetAllPoints(self.inner)
	icon:AddMaskTexture(m)
	self.icon = icon
	self.name = HUI:TacFont(HUI:CreateText(f, 11, C.accent, true), 12)
	self.name:SetPoint("TOPLEFT", f, "TOPLEFT", P + 8, -2)
	self.lines = {}
	for i = 1, 3 do
		local l = HUI:CreateText(f, 10, C.text)
		l:SetPoint("TOPLEFT", self.name, "BOTTOMLEFT", 0, -2 - (i - 1) * 12)
		l:SetJustifyH("LEFT")
		self.lines[i] = l
	end
	HUI:MakeMovable(f, "aspect", { "BOTTOM", "BOTTOM", -420, 200 }, { mouseOnlyUnlocked = true, label = "AS-1  ·  ASPECT" })
end

function AS:Update()
	local icon, name = self:Active()
	local A = C.accent
	if icon then
		self.icon:SetTexture(icon)
		self.icon:Show()
		self.name:SetText(name and name:upper() or "")
		self.name:SetTextColor(A[1], A[2], A[3])
		self.border:SetVertexColor(unpack(C.border))
	else
		self.icon:Hide()
		local want = WANTS[self.class]
		self.name:SetText(want and L["SIN ASPECTO / AURA"] or "")
		self.name:SetTextColor(1, 0.25, 0.2)
		self.border:SetVertexColor(want and 1 or C.border[1], want and 0.25 or C.border[2], want and 0.2 or C.border[3])
	end
	-- Armas
	local n = 0
	for _, slot in ipairs({ 16, 17 }) do
		if GetInventoryItemID("player", slot) then
			for _, b in ipairs(WeaponBuffs(slot)) do
				n = n + 1
				if n <= #self.lines then
					self.lines[n]:SetText(string.format("|cff%s%s|r  %s  |cffaaaaaa%s|r",
						"8e98a2", slot == 16 and "MH" or "OH", b.name, b.time))
				end
			end
		end
	end
	for i = n + 1, #self.lines do self.lines[i]:SetText("") end
	local show = icon or WANTS[self.class] or n > 0
	self.frame:SetAlpha(show and 1 or 0)
end

function AS:Enable()
	if not HUI.IS_FOREVER then return end
	local _, class = UnitClass("player")
	self.class = class
	self:Build()
	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "PLAYER_ENTERING_WORLD", "UPDATE_SHAPESHIFT_FORM", "UPDATE_SHAPESHIFT_FORMS",
		"PLAYER_REGEN_ENABLED", "UNIT_INVENTORY_CHANGED", "PLAYER_EQUIPMENT_CHANGED")
	ev:RegisterUnitEvent("UNIT_AURA", "player")
	-- 2026-12-23: en combate los bufos son secretos y se quedaba el aspecto
	-- / aura de antes. Lo que lanzas pasa a ser «lo último visto» al momento.
	ev:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
	ev:SetScript("OnEvent", function(_, event, _, _, spellID)
		if event == "UNIT_SPELLCAST_SUCCEEDED" then
			pcall(function()
				if not spellID or (issecretvalue and issecretvalue(spellID)) then return end
				local n = GetName(spellID)
				if n and BuffNames(AS.class)[n] then
					AS.lastBuff = { GetIcon(spellID), n }
					AS:Update()
				end
			end)
		end
		if AS.queued then return end
		AS.queued = true
		C_Timer.After(0.2, function() AS.queued = false AS:Update() end)
	end)
	-- el tiempo de las armas baja solo: refresco lento
	C_Timer.NewTicker(15, function() AS:Update() end)
	self:Update()
end

---------------------------------------------------------------------------
-- Enso · CL-1 Panel de clase (solo WoW Forever) · 2026-12-12
--
--  Un panel para cada clase con lo que usa todo el rato, en los 4 estilos
--  (TÁCTICO, ALEGRE, ESTELAR, MINIMAL). Maqueta: canvas «HUB-1 moderno · propuestas»,
--  tableros CL-1 · Cazador / Brujo / Guerrero.
--   · Cazador: cuidar la mascota, aspectos, rastreos
--   · Brujo: fragmentos, invocar, piedras, avisos, utilidad
--     (la mascota va en su UF y en PT-1 de siempre; 2026-12-21)
--   · Guerrero: actitudes grandes, ira que conservas, habilidades de la
--     actitud (cambian solas), gritos y objetivo
--   · Paladín: auras, sellos + Juicio, bendiciones, utilidad
--   · Chamán: tótems por elemento (el activo con su tiempo), armas, escudo
--   · Druida: formas grandes, maná siempre, puntos de combo, bufos
--   · Pícaro: puntos de combo, energía con su tic, Hacer picadillo, venenos
--   · Mago: armaduras, conjurar (usar / crear), teletransportes y portales
--   · Sacerdote: bufos, Forma de las Sombras, Alma debilitada, utilidad
--
--  Cada clase es una lista de SECCIONES. HUB-1 > CLASS PANEL (diseñador):
--  mostrar / rótulo / tamaño / por fila / orden de cada sección, botones
--  sueltos ocultos, ancho y letra del panel. Ajustes en db.classpanel
--  (comunes a los estilos).
--
--  Combate: los botones (seguros) funcionan siempre; lo que cambia de sitio
--  (hechizos nuevos, formas, ajustes) se rehace al salir de combate. Las
--  filas de la actitud del guerrero cambian con un controlador seguro
--  ([stance:n]). Los bufos son secretos en combate en Forever: se queda lo
--  último visto y lo que acabas de lanzar.
--  Las piezas se reutilizan (no se pueden borrar marcos): rehacer el panel
--  no deja marcos sueltos.
---------------------------------------------------------------------------
local CL = HUI:NewModule("ClassPanel")
local K = { PAD = 10, castMemo = {}, groupOf = {} }
CL.K = K

---------------------------------------------------------------------------
-- Ajustes
---------------------------------------------------------------------------
function K.DB()
	local d = HUI.db.classpanel or {}
	HUI.db.classpanel = d
	d.sec = d.sec or {}
	d.hide = d.hide or {}
	d.order = d.order or {}
	return d
end
function K.Width()
	local w = K.DB().width
	return (type(w) == "number" and w >= 240 and w <= 560) and w or 360
end
function K.CW() return K.Width() - 2 * K.PAD end
-- Alto de serie de las teclas de formas (más bajas si hay más de 4)
function K.FormsH()
	local n = GetNumShapeshiftForms and GetNumShapeshiftForms() or 0
	return n > 4 and 64 or 78
end
-- Botones ocultos de tu clase: [spellID] = true
function K.Hidden()
	local d = K.DB()
	local c = CL.class or "?"
	if type(d.hide[c]) ~= "table" then d.hide[c] = {} end
	return d.hide[c]
end
function K.FS(n)
	local f = K.DB().font
	f = (type(f) == "number" and f >= 0.6 and f <= 2) and f or 1
	return math.max(6, math.floor(n * f + 0.5))
end
-- Ajustes de una sección de tu clase
function K.Sec(key)
	local d = K.DB()
	local c = CL.class or "?"
	d.sec[c] = d.sec[c] or {}
	d.sec[c][key] = d.sec[c][key] or {}
	return d.sec[c][key]
end
-- Texto con la letra del panel (TÁCTICO / ESTELAR: condensada)
function K.Font(fs, n, bold, tac)
	if tac and not HUI.isAlegre then HUI:TacFont(fs, K.FS(n)) else HUI:SetFont(fs, K.FS(n), bold) end
end

---------------------------------------------------------------------------
-- Ayudas
---------------------------------------------------------------------------
function K.Name(id)
	local ok, n = pcall(GetName, id)
	return ok and n or nil
end
function K.Icon(id)
	local ok, t = pcall(GetIcon, id)
	return ok and t or nil
end
function K.Secret(v) return issecretvalue and issecretvalue(v) or false end
function K.RawKnown(id)
	if IsPlayerSpell and IsPlayerSpell(id) then return true end
	if IsSpellKnown and (IsSpellKnown(id) or IsSpellKnown(id, true)) then return true end
	if C_SpellBook and C_SpellBook.IsSpellKnown then
		local ok, v = pcall(C_SpellBook.IsSpellKnown, id)
		if ok and v == true then return true end
	end
	return false
end
-- Mientras se arma el panel se apunta cada hechizo consultado: así solo se
-- rehace si cambia lo que conoces (SPELLS_CHANGED salta muy a menudo)
function K.Known(id)
	local k = K.RawKnown(id)
	if K.recording then K.rec[id] = k end
	return k
end
function K.Signature()
	local ids = {}
	for id in pairs(K.rec or {}) do ids[#ids + 1] = id end
	table.sort(ids)
	local out = {}
	for _, id in ipairs(ids) do out[#out + 1] = K.RawKnown(id) and "1" or "0" end
	local n = GetNumShapeshiftForms and GetNumShapeshiftForms() or 0
	out[#out + 1] = "|" .. n
	for i = 1, n do
		local ok, _, _, _, sid = pcall(GetShapeshiftFormInfo, i)
		out[#out + 1] = ok and tostring(sid) or "?"
	end
	return table.concat(out)
end
-- El rango más alto que conoces de una lista (hechizos con nombre distinto
-- por rango: Crear piedra de salud (menor)...)
function K.Best(ids)
	local best
	for _, id in ipairs(ids) do if K.Known(id) then best = id end end
	return best
end
function K.Count(id)
	local f = (C_Item and C_Item.GetItemCount) or GetItemCount
	local ok, n = pcall(f, id)
	if ok and type(n) == "number" and not K.Secret(n) then return n end
	return 0
end
function K.Time(sec)
	if not sec or sec <= 0 then return "" end
	if sec >= 3600 then return string.format("%dh", math.floor(sec / 3600)) end
	if sec >= 60 then return string.format("%d:%02d", math.floor(sec / 60), math.floor(sec % 60)) end
	return string.format("%ds", math.floor(sec))
end
function K.ClassCol()
	local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[CL.class or ""]
	return c and { c.r, c.g, c.b, 1 } or C.accent
end

---------------------------------------------------------------------------
-- Lectura: bufos, formas, rastreo, enfriamientos
---------------------------------------------------------------------------
-- Bufos del jugador por nombre. En combate (secretos) se queda lo último
-- Auras secretas (combate en Forever): ni se intentan leer (aunque sea con
-- pcall, el juego anota un error de contaminación)
function K.AurasSecret()
	if C_Secrets and C_Secrets.ShouldAurasBeSecret then
		local ok, v = pcall(C_Secrets.ShouldAurasBeSecret)
		if ok and v then return true end
	end
	return false
end
function K.ScanBuffs()
	if K.AurasSecret() then K.buffsLive = false return K.buffs or {} end
	local ok, set = pcall(function()
		local s = {}
		for i = 1, 40 do
			local a = C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL")
			if not a then break end
			if K.Secret(a.name) then error("secret") end
			s[a.name] = { exp = a.expirationTime, count = a.applications, icon = a.icon }
		end
		return s
	end)
	if ok and set then K.buffs = set K.buffsLive = true else K.buffsLive = false end
	return K.buffs or {}
end
-- Aura en otra unidad (objetivo): nil si es secreta
function K.UnitAura(unit, name, filter)
	if not UnitExists(unit) then return false end
	if K.AurasSecret() then return nil end
	local ok, r = pcall(function()
		for i = 1, 40 do
			local a = C_UnitAuras.GetAuraDataByIndex(unit, i, filter)
			if not a then return false end
			if K.Secret(a.name) then error("secret") end
			if a.name == name then return { exp = a.expirationTime, count = a.applications } end
		end
		return false
	end)
	if ok then return r end
	return nil
end
function K.HasBuff(name, loose)
	local b = K.buffs or {}
	if b[name] then return b[name] end
	if loose then
		for n, v in pairs(b) do if n:find(name, 1, true) then return v end end
	end
	-- lanzado en combate: lo damos por puesto
	if not K.buffsLive and K.castMemo[name] then return { exp = 0 } end
	return nil
end
function K.ActiveForm()
	local n = GetNumShapeshiftForms and GetNumShapeshiftForms() or 0
	for i = 1, n do
		local _, active, _, spellID = GetShapeshiftFormInfo(i)
		if active then return spellID and K.Name(spellID), i end
	end
end
function K.ActiveTracking()
	local set = {}
	pcall(function()
		if C_Minimap and C_Minimap.GetNumTrackingTypes then
			for i = 1, C_Minimap.GetNumTrackingTypes() do
				local info = C_Minimap.GetTrackingInfo(i)
				if type(info) == "table" then
					if info.active and info.name then set[info.name] = true end
				else
					local name, _, active = C_Minimap.GetTrackingInfo(i)
					if active and name then set[name] = true end
				end
			end
		end
	end)
	pcall(function()
		if GetTrackingTexture then
			local t = GetTrackingTexture()
			if t then set["#" .. tostring(t)] = true end
		end
	end)
	return set
end
-- start, duration de un hechizo (nil si es secreto)
function K.SpellCD(spell)
	if C_Spell and C_Spell.GetSpellCooldown then
		local ok, cd = pcall(C_Spell.GetSpellCooldown, spell)
		if ok and type(cd) == "table" and not K.Secret(cd.startTime) then return cd.startTime, cd.duration end
		return nil
	end
	if GetSpellCooldown then
		local ok, s, d = pcall(GetSpellCooldown, spell)
		if ok and not K.Secret(s) then return s, d end
	end
end
function K.Usable(spell)
	local f = (C_Spell and C_Spell.IsSpellUsable) or IsUsableSpell
	if not f then return true, false end
	local ok, u, nomana = pcall(f, spell)
	if not ok or K.Secret(u) then return true, false end
	return u and true or false, nomana and true or false
end
function K.ItemCD(id)
	local f = (C_Container and C_Container.GetItemCooldown) or GetItemCooldown
	if not f then return nil end
	local ok, s, d = pcall(f, id)
	if ok and not K.Secret(s) then return s, d end
end
function K.SetCD(cd, s, d)
	if s and d and d > 1.6 then cd:SetCooldown(s, d) else cd:Clear() end
end

---------------------------------------------------------------------------
-- Piezas con los 3 estilos (se crean una vez y se reutilizan)
---------------------------------------------------------------------------
local GOLD, GOLD_LIT, RED = { 1, 0.80, 0.28, 1 }, { 1, 0.90, 0.50, 1 }, { 1, 0.30, 0.24, 1 }
local LIT_CYAN = { 0.61, 0.90, 1, 1 }

-- Texto encima de todo (sobre el barrido del enfriamiento)
local function TopLayer(b, level)
	local top = CreateFrame("Frame", nil, b)
	top:SetAllPoints()
	top:SetFrameLevel(b:GetFrameLevel() + (level or 3))
	return top
end
function K.CircleMask(owner, tex)
	local m = owner:CreateMaskTexture()
	m:SetTexture(M.circleMask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	m:SetAllPoints(tex)
	tex:AddMaskTexture(m)
end

-- MINIMAL: esquinas redondeadas (las de los botones de las barras)
local MIN_ROUND = TEX .. "round_s_fill.tga"
function K.RoundMask(owner, tex)
	local m = owner:CreateMaskTexture()
	m:SetTexture(MIN_ROUND, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	m:SetAllPoints(tex)
	tex:AddMaskTexture(m)
end
-- MINIMAL: velo negro redondeado de fondo (sin borde)
function K.MinVeil(f, a)
	local bg = f:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	HUI:Slice(bg, "round_s_fill.tga", 8)
	bg:SetVertexColor(0, 0, 0, a or 0.35)
	f.huiBg, f.huiBorder = bg, {}
	return bg
end
-- Icono: ALEGRE redondo, MINIMAL esquinas redondeadas, el resto recortado
function K.IconShape(owner, ic)
	if HUI.isAlegre then K.CircleMask(owner, ic) return end
	ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	if HUI.isMinimal then K.RoundMask(owner, ic) end
end

local function Tip(self)
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	local ok = false
	if self.tipItem then ok = pcall(GameTooltip.SetItemByID, GameTooltip, self.tipItem)
	elseif self.tipSpell then ok = pcall(GameTooltip.SetSpellByID, GameTooltip, self.tipSpell) end
	if not ok and self.tipText then GameTooltip:AddLine(self.tipText, 1, 1, 1) end
	if self.tipHint then GameTooltip:AddLine(self.tipHint, 0.6, 0.6, 0.6) end
	GameTooltip:Show()
end

local ATTRS = { "type", "type1", "type2", "spell", "spell1", "spell2", "item", "item1", "action", "macrotext2" }
local function ResetButton(b)
	b.tipSpell, b.tipItem, b.tipText, b.tipHint = nil, nil, nil, nil
	for _, a in ipairs(ATTRS) do b:SetAttribute(a, nil) end
	b.cd:Clear()
end

-- Botón (seguro en el panel; normal en la vista previa): icono,
-- enfriamiento, tecla arriba a la derecha, insignia abajo a la izquierda.
-- b:SetState("on"|"off"|"lit"|"dis"|"warn")
function K.Slot(parent, secure)
	local b = CreateFrame("Button", nil, parent, secure and "SecureActionButtonTemplate" or nil)
	b:RegisterForClicks("AnyUp")
	b:SetAttribute("useOnKeyDown", false)
	b:SetSize(30, 30)
	local inset = 2
	if HUI.isAlegre then
		local disc = b:CreateTexture(nil, "BACKGROUND")
		disc:SetTexture(TEX .. "port_circle.tga")
		disc:SetAllPoints()
		b.ring = disc
		inset = 3
	elseif HUI.isMinimal then
		-- MINIMAL: filo negro redondeado que se tiñe con el estado
		local back = b:CreateTexture(nil, "BACKGROUND")
		back:SetTexture(MIN_ROUND)
		back:SetAllPoints()
		b.ring = back
	else
		HUI:CreateBackground(b, C.bgHi)
		HUI:CreateBorder(b)
		if HUI.isEstelar then inset = 3 end
	end
	local ic = b:CreateTexture(nil, "ARTWORK")
	ic:SetPoint("TOPLEFT", inset, -inset)
	ic:SetPoint("BOTTOMRIGHT", -inset, inset)
	K.IconShape(b, ic)
	b.icon = ic
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints(ic)
	hl:SetColorTexture(1, 1, 1, 0.14)
	if HUI.isAlegre then K.CircleMask(b, hl) elseif HUI.isMinimal then K.RoundMask(b, hl) end
	local cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
	cd:SetAllPoints(ic)
	cd:SetDrawEdge(false)
	if HUI.isAlegre and cd.SetSwipeTexture then
		cd:SetSwipeTexture(M.circleMask)
		if cd.SetUseCircularEdge then cd:SetUseCircularEdge(true) end
	elseif HUI.isMinimal and cd.SetSwipeTexture then
		pcall(cd.SetSwipeTexture, cd, MIN_ROUND)
		pcall(cd.SetSwipeColor, cd, 0, 0, 0, 0.75)
	end
	b.cd = cd
	local top = TopLayer(b, 4)
	-- TÁCTICO: lo activo lleva una franja de cobre abajo
	local under = top:CreateTexture(nil, "OVERLAY")
	under:SetTexture(M.white)
	under:SetHeight(3)
	under:SetPoint("BOTTOMLEFT", ic, "BOTTOMLEFT", 0, 0)
	under:SetPoint("BOTTOMRIGHT", ic, "BOTTOMRIGHT", 0, 0)
	under:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 1)
	under:Hide()
	b.under = under
	b.key = HUI:CreateText(top, 9, C.text, true)
	b.key:SetPoint("TOPRIGHT", -1, -1)
	b.badge = HUI:CreateText(top, 9, HUI.isAlegre and { 1, 0.88, 0.45, 1 } or C.accent, true)
	b.badge:SetPoint("BOTTOMLEFT", 1, 1)
	b.SetState = K.PaintSlot
	b:SetScript("OnEnter", Tip)
	b:SetScript("OnLeave", GameTooltip_Hide)
	-- ZEN / POP: onda al pulsar y tinta en la reutilización (como las barras;
	-- el botón seguro creado en combate recibe su onda al salir)
	HUI:PressRipple(b)
	HUI:InkCooldown(cd)
	function b:Setup(size)
		self:SetSize(size, size)
		ResetButton(self)
		K.Font(self.key, size >= 30 and 9 or 8, true)
		K.Font(self.badge, size >= 30 and 9 or 8, true)
		self.key:SetText("")
		self.badge:SetText("")
		self.icon:SetTexture(nil)
		self.state = nil
		self:SetState("off")
	end
	return b
end

function K.PaintSlot(b, state)
	if b.state == state then return end
	b.state = state
	local col
	if HUI.isAlegre then
		col = (state == "on" and GOLD) or (state == "lit" and GOLD_LIT) or (state == "warn" and RED) or { 0.07, 0.06, 0.09, 1 }
		b.ring:SetVertexColor(col[1], col[2], col[3], 1)
	elseif HUI.isMinimal then
		col = (state == "on" and C.accent) or (state == "lit" and GOLD_LIT) or (state == "warn" and RED) or { 0, 0, 0, 0.9 }
		b.ring:SetVertexColor(col[1], col[2], col[3], col[4] or 1)
	else
		if HUI.isEstelar then
			col = (state == "on" and C.accent) or (state == "lit" and LIT_CYAN) or (state == "warn" and RED) or C.border
		else
			col = (state == "on" and C.accent) or (state == "lit" and GOLD_LIT) or (state == "warn" and RED) or C.border
		end
		for _, t in ipairs(b.huiBorder or {}) do t:SetVertexColor(col[1], col[2], col[3], 1) end
		if b.huiBg then
			if HUI.isEstelar and state == "on" then
				b.huiBg:SetVertexColor(C.accent[1] * 0.4, C.accent[2] * 0.4, C.accent[3] * 0.4, 1)
			else
				b.huiBg:SetVertexColor(C.bgHi[1], C.bgHi[2], C.bgHi[3], 1)
			end
		end
		b.under:SetShown(state == "on" and not HUI.isEstelar)
	end
	b.icon:SetDesaturated(state == "dis")
	b.icon:SetAlpha(state == "dis" and 0.45 or 1)
end

-- Tecla grande (actitudes / formas): icono, nombre y atajo
function K.BigKey(parent, secure)
	local b = CreateFrame("Button", nil, parent, secure and "SecureActionButtonTemplate" or nil)
	b:RegisterForClicks("AnyUp")
	b:SetAttribute("useOnKeyDown", false)
	if HUI.isMinimal then K.MinVeil(b) else
		HUI:CreateBackground(b, C.bgHi)
		HUI:CreateBorder(b)
	end
	local ic = b:CreateTexture(nil, "ARTWORK")
	ic:SetPoint("TOP", 0, -8)
	K.IconShape(b, ic)
	b.icon = ic
	local cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
	cd:SetAllPoints(ic)
	cd:SetDrawEdge(false)
	b.cd = cd
	local top = TopLayer(b, 4)
	b.name = HUI:CreateText(top, 12, C.text, true)
	b.name:SetPoint("BOTTOM", 0, 6)
	b.key = HUI:CreateText(top, 9, C.dim, true)
	b.key:SetPoint("TOPLEFT", 4, -3)
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(1, 1, 1, 0.07)
	-- se hunde al pulsar
	b:HookScript("OnMouseDown", function() ic:SetPoint("TOP", 0, -9) end)
	b:HookScript("OnMouseUp", function() ic:SetPoint("TOP", 0, -8) end)
	b:SetScript("OnEnter", Tip)
	b:SetScript("OnLeave", GameTooltip_Hide)
	HUI:PressRipple(b)
	HUI:InkCooldown(cd)
	function b:Setup(w, h)
		self:SetSize(w, h)
		ResetButton(self)
		local isz = math.max(16, math.min(40, h - 32))
		self.icon:SetSize(isz, isz)
		K.Font(self.name, HUI.isAlegre and 12 or 14, true, true)
		K.Font(self.key, 9, true)
		self.on = nil
		self:SetOn(false)
	end
	function b:SetOn(on)
		if self.on == on then return end
		self.on = on
		local bg, edge, txt
		if HUI.isAlegre then
			bg = on and GOLD or { 0.27, 0.25, 0.38, 1 }
			edge = on and { 1, 1, 1, 1 } or { 0.07, 0.06, 0.09, 1 }
			txt = on and { 0.23, 0.14, 0, 1 } or { 1, 1, 1, 1 }
		elseif HUI.isMinimal then
			-- MINIMAL: velo negro; la activa, velo del acento
			bg = on and { C.accent[1], C.accent[2], C.accent[3], 0.55 } or { 0, 0, 0, 0.35 }
			edge = C.border
			txt = { 1, 1, 1, 1 }
		elseif HUI.isEstelar then
			bg = on and { C.accent[1] * 0.45, C.accent[2] * 0.45, C.accent[3] * 0.45, 1 } or { 0.024, 0.063, 0.11, 1 }
			edge = on and C.accent or C.border
			txt = on and { 1, 1, 1, 1 } or { 0.62, 0.85, 0.97, 1 }
		else
			bg = on and C.accent or C.bgHi
			edge = on and C.accent or C.border
			txt = on and { 0.08, 0.04, 0.01, 1 } or C.text
		end
		self.huiBg:SetVertexColor(bg[1], bg[2], bg[3], bg[4] or 1)
		for _, t in ipairs(self.huiBorder or {}) do t:SetVertexColor(edge[1], edge[2], edge[3], 1) end
		self.name:SetTextColor(txt[1], txt[2], txt[3], 1)
		self.key:SetTextColor(txt[1], txt[2], txt[3], 0.75)
	end
	return b
end

-- Barra con texto a izquierda y derecha
function K.Bar(parent)
	local holder = CreateFrame("Frame", nil, parent)
	holder:SetSize(100, 12)
	local bar = HUI:CreatePowerBar(holder)
	bar:SetAllPoints()
	if HUI.isAlegre then HUI:RoundPill(bar)
	elseif HUI.isMinimal then
		-- MINIMAL: fina, fondo negro y filo negro (como MR-1)
		bar.bg:SetVertexColor(0, 0, 0, 0.5)
		if bar.huiInset then bar.huiInset:Hide() end
		local edge = bar:CreateTexture(nil, "BACKGROUND", nil, -1)
		edge:SetPoint("TOPLEFT", -1, 1)
		edge:SetPoint("BOTTOMRIGHT", 1, -1)
		edge:SetTexture(M.white)
		edge:SetVertexColor(0, 0, 0, 0.9)
	else HUI:CreateBorder(holder) end
	local top = TopLayer(holder, 6)
	holder.bar = bar
	holder.left = HUI:CreateText(top, 10, C.text, true)
	holder.left:SetPoint("LEFT", 5, 0)
	holder.right = HUI:CreateText(top, 10, C.text, true)
	holder.right:SetPoint("RIGHT", -5, 0)
	function holder:Setup(w, h)
		self:SetSize(w, h)
		local fs = h >= 14 and 10 or 9
		K.Font(self.left, fs, true)
		K.Font(self.right, fs, true)
		self.left:SetShown(h >= 9)
		self.right:SetShown(h >= 9)
		self.left:SetText("")
		self.right:SetText("")
		self.right:SetTextColor(C.text[1], C.text[2], C.text[3], 1)
		self:SetScript("OnUpdate", nil)
	end
	return holder
end

-- Ficha pequeña: icono, título y dato (tiempo / falta / acumulaciones)
function K.Chip(parent)
	local f = CreateFrame("Frame", nil, parent)
	if HUI.isMinimal then K.MinVeil(f) else
		HUI:CreateBackground(f, C.bgHi)
		HUI:CreateBorder(f)
	end
	local ic = f:CreateTexture(nil, "ARTWORK")
	ic:SetPoint("LEFT", HUI.isEstelar and 7 or 4, 0)
	K.IconShape(f, ic)
	f.icon = ic
	if HUI.isEstelar then
		local s = f:CreateTexture(nil, "ARTWORK")
		s:SetTexture(M.white)
		s:SetWidth(2)
		s:SetPoint("TOPLEFT", 2, -4)
		s:SetPoint("BOTTOMLEFT", 2, 4)
		f.strip = s
	end
	f.title = HUI:CreateText(f, 11, C.text, true)
	f.title:SetPoint("TOPLEFT", ic, "TOPRIGHT", 5, 1)
	f.title:SetPoint("RIGHT", -4, 0)
	f.title:SetJustifyH("LEFT")
	f.sub = HUI:CreateText(f, 10, C.dim)
	f.sub:SetPoint("BOTTOMLEFT", ic, "BOTTOMRIGHT", 5, -1)
	f.sub:SetPoint("RIGHT", -4, 0)
	f.sub:SetJustifyH("LEFT")
	function f:SetWarn(on)
		if self.warn == on then return end
		self.warn = on
		local c = on and RED or C.border
		for _, t in ipairs(self.huiBorder or {}) do t:SetVertexColor(c[1], c[2], c[3], 1) end
		self.title:SetTextColor(unpack(on and { 1, 0.55, 0.5, 1 } or (HUI.isMinimal and { 1, 1, 1, 1 }) or C.text))
	end
	function f:Setup(w, h)
		self:SetSize(w, h)
		self.icon:SetSize(h - 8, h - 8)
		K.Font(self.title, h >= 30 and 11 or 10, true)
		K.Font(self.sub, h >= 30 and 10 or 9)
		if self.strip then local c = K.ClassCol() self.strip:SetVertexColor(c[1], c[2], c[3], 1) end
		self.sub:SetText("")
		self.warn = nil
		self:SetWarn(false)
	end
	return f
end

-- Rótulo de sección:  ■ ASPECTOS ········ HALCÓN
function K.Label(parent)
	local f = CreateFrame("Frame", nil, parent)
	f:SetHeight(14)
	local t = HUI:CreateText(f, 11, C.dim, true)
	if HUI.isEstelar then
		t:SetPoint("LEFT")
		t:SetTextColor(0.55, 0.82, 1, 0.65)
		local r = f:CreateTexture(nil, "ARTWORK")
		r:SetTexture(M.white)
		r:SetHeight(1)
		r:SetPoint("LEFT", t, "RIGHT", 6, 0)
		r:SetPoint("RIGHT", -60, 0)
		r:SetVertexColor(C.border[1], C.border[2], C.border[3], 0.3)
	elseif HUI.isAlegre then
		t:SetPoint("LEFT")
	elseif HUI.isMinimal then
		-- MINIMAL: solo el texto, blanco con borde
		t:SetPoint("LEFT")
		t:SetTextColor(1, 1, 1, 0.9)
	else
		local sq = f:CreateTexture(nil, "ARTWORK")
		sq:SetTexture(M.white)
		sq:SetSize(4, 4)
		sq:SetPoint("LEFT", 0, 0)
		sq:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 1)
		t:SetPoint("LEFT", 8, 0)
	end
	f.text = t
	f.right = HUI:CreateText(f, 11, HUI.isMinimal and { 1, 1, 1, 0.75 } or C.accent, true)
	f.right:SetPoint("RIGHT")
	function f:Setup(text)
		local h = K.FS(14)
		self:SetHeight(h)
		if HUI.isAlegre then K.Font(self.text, 11, true) self.text:SetText(text)
		else
			K.Font(self.text, HUI.isEstelar and 13 or 12, true, true)
			self.text:SetText(HUI:SafeUpper(text))
		end
		K.Font(self.right, HUI.isAlegre and 11 or 12, true, true)
		self.right:SetText("")
	end
	return f
end

-- Marcas (puntos de combo, fragmentos): TÁCTICO cuadradas, ALEGRE
-- redondas, ESTELAR rombos
function K.Pips(parent, n)
	local f = CreateFrame("Frame", nil, parent)
	f.pips = {}
	for i = 1, n do
		local t = f:CreateTexture(nil, "ARTWORK")
		if HUI.isAlegre or HUI.isMinimal then t:SetTexture(TEX .. "port_circle.tga")
		elseif HUI.isEstelar then t:SetTexture(TEX .. "diamond.tga")
		else t:SetTexture(M.white) end
		f.pips[i] = t
	end
	f.num = HUI:CreateText(f, 24, { 0.77, 0.55, 1, 1 }, true)
	f.num:Hide()
	-- per = marcas por fila
	function f:Setup(size, gap, per)
		per = per or #self.pips
		for i, t in ipairs(self.pips) do
			t:SetSize(size, size)
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", ((i - 1) % per) * (size + gap), -math.floor((i - 1) / per) * (size + gap))
		end
		local rows = math.ceil(#self.pips / per)
		self:SetSize(per * size + (per - 1) * gap, rows * size + (rows - 1) * gap)
	end
	function f:SetCount(c, col)
		for i, t in ipairs(self.pips) do
			if i <= c then t:SetVertexColor(col[1], col[2], col[3], 1)
			elseif HUI.isMinimal then t:SetVertexColor(0, 0, 0, 0.55)
			else t:SetVertexColor(1, 1, 1, 0.12) end
		end
	end
	return f
end

---------------------------------------------------------------------------
-- Reutilizar piezas
---------------------------------------------------------------------------
local CTORS = {
	slot = function(o) return K.Slot(o.frame, not o.preview) end,
	bigkey = function(o) return K.BigKey(o.frame, not o.preview) end,
	bar = function(o) return K.Bar(o.frame) end,
	chip = function(o) return K.Chip(o.frame) end,
	label = function(o) return K.Label(o.frame) end,
	pips5 = function(o) return K.Pips(o.frame, 5) end,
	pips20 = function(o) return K.Pips(o.frame, 20) end,
	row = function(o) return CreateFrame("Frame", nil, o.frame) end,
}
function CL:Get(kind, parent)
	local pool = self.pool[kind] or {}
	self.pool[kind] = pool
	local n = (self.used[kind] or 0) + 1
	self.used[kind] = n
	local w = pool[n]
	if not w then
		w = CTORS[kind](self)
		pool[n] = w
	end
	w:SetParent(parent or self.frame)
	w:ClearAllPoints()
	w:Show()
	return w
end
function CL:ReleaseAll()
	for _, pool in pairs(self.pool) do
		for _, w in ipairs(pool) do w:Hide() w:ClearAllPoints() end
	end
	self.used = {}
end

---------------------------------------------------------------------------
-- Colocación (de arriba abajo) y secciones
---------------------------------------------------------------------------
-- Ajuste de la sección que se está armando (o su valor por defecto)
function CL:Opt(key, def)
	local v = self.sc and self.sc[key]
	if v == nil and self.secDef then v = self.secDef[key] end
	if v == nil then return def end
	return v
end
function CL:Put(h)
	local y = self.y
	self.y = self.y - h - 6
	return K.PAD, y, K.CW()
end
function CL:Updater(fn) self.updaters[#self.updaters + 1] = fn end

function CL:AddLabel(text, rightFn)
	if self:Opt("label", true) == false then return end
	local l = self:Get("label")
	l:Setup(text)
	local x, y, cw = self:Put(l:GetHeight())
	l:SetWidth(cw)
	l:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x, y)
	if rightFn then self:Updater(function() l.right:SetText(rightFn() or "") end) end
	return l
end

-- Fila de hechizos conocidos. opts = { mode = form|buff|aura|track|totem,
-- slot (tótem 1-4), lit = { [id] = true }, label, right, exclusive, parent }
-- Tamaño y por fila: los de la sección (diseñador)
function CL:AddSpells(ids, opts)
	opts = opts or {}
	local list, all = {}, {}
	local hide = K.Hidden()
	for _, id in ipairs(ids) do
		local name = K.Known(id) and K.Name(id)
		if name then
			all[#all + 1] = id
			if not hide[id] then list[#list + 1] = { id = id, name = name } end
		end
	end
	-- (para el diseñador: todos los que conoces, también los ocultos)
	if self.sec then
		local t = self.secSpells[self.sec.key] or {}
		for _, id in ipairs(all) do t[#t + 1] = id end
		self.secSpells[self.sec.key] = t
	end
	if opts.exclusive then
		local names = {}
		for _, id in ipairs(opts.exclusive) do local n = K.Name(id) if n then names[#names + 1] = n end end
		for _, n in ipairs(names) do K.groupOf[n] = names end
	end
	if #list == 0 then return end
	if opts.label then self:AddLabel(opts.label, opts.right) end
	local size, gap = self:Opt("size", 30), opts.gap or 5
	local cw = K.CW()
	local cols = self:Opt("cols", 0)
	local per
	if cols and cols > 0 then
		per = cols
		size = math.min(size, math.floor((cw - (per - 1) * gap) / per))
	else
		per = math.max(1, math.floor((cw + gap) / (size + gap)))
	end
	local rows = math.ceil(#list / per)
	local parent = opts.parent or self.frame
	local baseY = self.y
	for i, e in ipairs(list) do
		local b = self:Get("slot", parent)
		b:Setup(size)
		local col, row = (i - 1) % per, math.floor((i - 1) / per)
		local inRow = math.min(per, #list - row * per)
		local spread = not (cols and cols > 0) and inRow == per and per > 1
		local step = spread and (cw - size) / (per - 1) or (size + gap)
		b:SetPoint("TOPLEFT", self.frame, "TOPLEFT", K.PAD + col * step, baseY - row * (size + gap))
		b:SetAttribute("type", "spell")
		b:SetAttribute("spell", e.name)
		b.icon:SetTexture(K.Icon(e.id) or 134400)
		b.tipSpell = e.id
		local isLit = opts.lit and opts.lit[e.id]
		self:Updater(function(ctx)
			local s, d = K.SpellCD(e.name)
			K.SetCD(b.cd, s, d)
			local usable, nomana = K.Usable(e.name)
			local on = false
			local m = opts.mode
			if m == "form" then on = ctx.form == e.name
			elseif m == "buff" then on = K.HasBuff(e.name) ~= nil
			elseif m == "aura" then on = ctx.form == e.name or K.HasBuff(e.name) ~= nil
			elseif m == "debuff" then on = K.HasTarget() and K.TargetLeft(e.name) ~= nil
			elseif m == "track" then
				on = ctx.track[e.name] or ctx.track["#" .. tostring(K.Icon(e.id))] or false
			elseif m == "totem" then
				local okT, have, tname, start, dur = pcall(GetTotemInfo, opts.slot)
				if okT and have and type(tname) == "string" and not K.Secret(tname) and tname:find(e.name, 1, true) then
					on = true
					if start and dur and not K.Secret(start) then b.cd:SetCooldown(start, dur) end
				end
			end
			local onCD = s and d and d > 1.6
			if on then b:SetState("on")
			elseif isLit and usable and not onCD then b:SetState("lit")
			elseif not usable or nomana then b:SetState("dis")
			else b:SetState("off") end
		end)
	end
	self.y = baseY - rows * (size + gap) - 2
end

function K.KeyText(b)
	local key = GetBindingKey and GetBindingKey("SHAPESHIFTBUTTON" .. b.formIndex)
	b.key:SetText(key and GetBindingText and GetBindingText(key, true) or "")
end

-- Formas / actitudes en teclas grandes (barra de formas del juego).
-- Sección: h1 = alto de las teclas
function CL:AddForms(label)
	local n = GetNumShapeshiftForms and GetNumShapeshiftForms() or 0
	if n == 0 then return end
	self:AddLabel(label, function() return L["también en combate"] end)
	local cw = K.CW()
	local gap = 6
	local h = self:Opt("h1", K.FormsH())
	local w = math.floor((cw - (n - 1) * gap) / n)
	local x, y = self:Put(h)
	for i = 1, n do
		local okF, icon, _, _, spellID = pcall(GetShapeshiftFormInfo, i)
		local name = okF and spellID and K.Name(spellID)
		local b = self:Get("bigkey")
		b:Setup(w, h)
		b:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x + (i - 1) * (w + gap), y)
		if name then
			b:SetAttribute("type", "spell")
			b:SetAttribute("spell", name)
		end
		b.icon:SetTexture(icon or (spellID and K.Icon(spellID)) or 134400)
		b.tipSpell = spellID
		b.name:SetText(HUI.isAlegre and (name or "") or HUI:SafeUpper(name or ""))
		HUI:FitText(b.name, w - 6)
		b.formIndex = i
		self.bigKeys[#self.bigKeys + 1] = b
		K.KeyText(b)
		self:Updater(function(ctx)
			b:SetOn(ctx.formIndex == i)
			if name then
				local s, d = K.SpellCD(name)
				K.SetCD(b.cd, s, d)
			end
		end)
	end
	self.y = y - h - 4
end

-- Barra de recurso del jugador. ptype = 0 maná, 1 ira, 3 energía.
-- Sección: h1 = alto de la barra
function CL:AddPower(ptype, label, col, rightFn, tick)
	local h = self:Opt("h1", 16)
	local x, y, cw = self:Put(h)
	local b = self:Get("bar")
	b:Setup(cw, h)
	b:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x, y)
	b.bar:SetStatusBarColor(col[1], col[2], col[3])
	local tk
	if tick then
		tk = self:Get("bar")
		tk:Setup(cw, 4)
		tk:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -3)
		tk.bar:SetStatusBarColor(1, 0.9, 0.4)
		tk.bar:SetMinMaxValues(0, 2)
		self.y = self.y - 7
	end
	self:Updater(function(ctx)
		local v, m = UnitPower("player", ptype), UnitPowerMax("player", ptype)
		b.bar:SetMinMaxValues(0, m)
		b.bar:SetValue(v)
		if K.Secret(v) then b.left:SetText(label) b.right:SetText("") return end
		b.left:SetText(label .. " " .. v)
		b.right:SetText(rightFn and rightFn(v) or "")
		if tk then
			-- tic de energía: cada 2 s sube ~20
			if ctx.lastEnergy and v - ctx.lastEnergy >= 15 then K.tickAt = GetTime() end
			ctx.lastEnergy = v
			local t = K.tickAt and ((GetTime() - K.tickAt) % 2) or 0
			tk.bar:SetValue(t)
		end
	end)
end

-- Puntos de combo (en el objetivo). Sección: size = tamaño de las marcas
function CL:AddCombo()
	self:AddLabel(L["Puntos de combo"])
	local size = self:Opt("size", 20)
	local gap = math.max(4, math.floor(size * 0.4))
	local p = self:Get("pips5")
	p:Setup(size, gap)
	local x, y, cw = self:Put(size)
	p:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x + (cw - p:GetWidth()) / 2, y)
	self:Updater(function()
		local ok, c = pcall(UnitPower, "player", 4)
		if not ok or K.Secret(c) or c == nil then
			ok, c = pcall(GetComboPoints, "player", "target")
		end
		if not ok or K.Secret(c) then return end
		c = c or 0
		p:SetCount(c, c >= 5 and { 1, 0.35, 0.25 } or { 1, 0.85, 0.3 })
	end)
end

-- Fragmentos de alma: número grande + una marca por fragmento (hasta 20,
-- en dos filas). Sección: size = tamaño de las marcas
function CL:AddShards()
	local size = self:Opt("size", 12)
	local gap = 3
	local p = self:Get("pips20")
	p:Setup(size, gap, 10)
	local lab = self:Get("label")
	lab:Setup(L["Fragmentos"])
	lab:SetWidth(90)
	local h = math.max(p:GetHeight(), lab:GetHeight() + K.FS(26))
	local x, y, cw = self:Put(h)
	lab:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x, y)
	p.num:ClearAllPoints()
	p.num:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x, y - lab:GetHeight() - 2)
	K.Font(p.num, HUI.isAlegre and 24 or 26, true, true)
	p.num:Show()
	p:SetPoint("TOPRIGHT", self.frame, "TOPLEFT", x + cw, y - 2)
	self:Updater(function()
		local n = K.Count(6265)
		p.num:SetText(n)
		p.num:SetTextColor(unpack(n == 0 and RED or { 0.77, 0.55, 1, 1 }))
		p:SetCount(math.min(20, n), { 0.77, 0.55, 1 })
	end)
end

-- Fichas. spec = { id, kind = buff|debuff|stacks|execute|weapon, slot,
-- loose, warn = avisar si falta, ids = alternativas, any = vale cualquiera }
-- Sección: h1 = alto, cols = fichas por fila (1-3)
function CL:AddChips(specs)
	local list = {}
	for _, s in ipairs(specs) do
		local ids = s.ids or { s.id }
		local id = s.kind == "weapon" and s.id or K.Best(ids) or (s.always and ids[1])
		if id then
			local e = { s = s, id = id, name = K.Name(id) }
			if s.any then
				e.names = {}
				for _, x in ipairs(ids) do
					local n = K.Known(x) and K.Name(x)
					if n then e.names[#e.names + 1] = { n, x } end
				end
			end
			list[#list + 1] = e
		end
	end
	if #list == 0 then return end
	local cw = K.CW()
	local cols = math.max(1, math.min(3, self:Opt("cols", 2)))
	local h = self:Opt("h1", 32)
	local w = math.floor((cw - (cols - 1) * 6) / cols)
	local rowY
	for i, e in ipairs(list) do
		local col = (i - 1) % cols
		if col == 0 then rowY = self.y self.y = self.y - h - 5 end
		local f = self:Get("chip")
		f:Setup(w, h)
		f:SetPoint("TOPLEFT", self.frame, "TOPLEFT", K.PAD + col * (w + 6), rowY)
		f.icon:SetTexture(e.s.icon or K.Icon(e.id) or 134400)
		f.title:SetText(e.s.title or e.name or "")
		local s = e.s
		self:Updater(function()
			local now = GetTime()
			if s.kind == "debuff" or s.kind == "stacks" then
				if not UnitExists("target") then f.sub:SetText(L["sin objetivo"]) f:SetWarn(false) return end
				local a = K.UnitAura("target", e.name, "HARMFUL")
				if a == nil then return end -- secreto: se queda como estaba
				if a then
					local left = a.exp and a.exp > 0 and (a.exp - now) or 0
					if s.kind == "stacks" then f.sub:SetText(L["objetivo"] .. " · " .. (a.count or 1) .. " / " .. (s.max or 5))
					else f.sub:SetText(L["objetivo"] .. " · " .. K.Time(left)) end
				else
					f.sub:SetText(L["objetivo"] .. " · " .. L["falta"])
				end
				f:SetWarn(false)
			elseif s.kind == "execute" then
				if not UnitExists("target") or UnitIsDead("target") then f.sub:SetText(L["sin objetivo"]) f:SetWarn(false) return end
				local h0, hm = UnitHealth("target"), UnitHealthMax("target")
				if K.Secret(h0) or K.Secret(hm) or not hm or hm == 0 then return end
				local pct = h0 / hm * 100
				f.sub:SetText(L["objetivo"] .. " " .. math.floor(pct + 0.5) .. "%")
				f:SetWarn(pct <= 20 and UnitCanAttack("player", "target"))
			elseif s.kind == "weapon" then
				local ok, hasMH, mhExp, _, _, hasOH, ohExp = pcall(GetWeaponEnchantInfo)
				if not ok then return end
				local has, exp
				if s.slot == 17 then has, exp = hasOH, ohExp else has, exp = hasMH, mhExp end
				if K.Secret(has) then return end
				if not GetInventoryItemID("player", s.slot or 16) then f.sub:SetText("—") f:SetWarn(false) return end
				if has then f.sub:SetText(K.Time((exp or 0) / 1000)) f:SetWarn(false)
				else f.sub:SetText(L["falta"]) f:SetWarn(s.warn and true or false) end
			elseif e.names then
				local hit
				for _, nx in ipairs(e.names) do
					local b = K.HasBuff(nx[1], s.loose)
					if b then hit = { b, nx } break end
				end
				if hit then
					f.title:SetText(hit[2][1])
					f.icon:SetTexture(K.Icon(hit[2][2]) or 134400)
					f.sub:SetText(hit[1].exp and hit[1].exp > 0 and K.Time(hit[1].exp - now) or L["activo"])
					f:SetWarn(false)
				else
					f.title:SetText(s.title or e.name or "")
					f.sub:SetText(L["falta"])
					f:SetWarn(s.warn and true or false)
				end
			else
				local b = K.HasBuff(e.name, s.loose)
				if b then
					f.sub:SetText(b.exp and b.exp > 0 and K.Time(b.exp - now) or L["activo"])
					f:SetWarn(false)
				else
					f.sub:SetText(L["falta"])
					f:SetWarn(s.warn and true or false)
				end
			end
		end)
	end
	self.y = self.y - 1
end

-- Existencias: clic = usar lo que tienes (el mejor rango) · clic derecho
-- = crearlo. Cantidad en la insignia; rojo si no tienes y puedes crearlo.
-- spec = { items = {...}, create = { ids }, title }. Sección: size
function CL:AddStock(specs, label)
	local list = {}
	for _, s in ipairs(specs) do
		local cr = s.create and K.Best(s.create)
		if cr then list[#list + 1] = { s = s, create = cr, cname = K.Name(cr) } end
	end
	if #list == 0 then return end
	if label then self:AddLabel(label, function() return L["clic usar · derecho crear"] end) end
	local size = self:Opt("size", 40)
	local gap = math.max(6, math.floor(size / 4))
	local x, y = self:Put(size)
	for i, e in ipairs(list) do
		local b = self:Get("slot")
		b:Setup(size)
		b:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x + (i - 1) * (size + gap), y)
		b.tipText = e.s.title or e.cname
		b.tipHint = L["Clic: usar · Clic derecho: crear"]
		b:SetAttribute("type2", "spell")
		b:SetAttribute("spell2", e.cname)
		e.button = b
		self.stocks[#self.stocks + 1] = e
		self:Updater(function()
			local total, best = 0, nil
			for _, id in ipairs(e.s.items) do
				local c = K.Count(id)
				if c > 0 then total = total + c best = id end
			end
			b.badge:SetText(total > 0 and total or "")
			b.icon:SetTexture((best and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(best)) or K.Icon(e.create) or 134400)
			b.tipItem = best
			if best then
				local s, d = K.ItemCD(best)
				K.SetCD(b.cd, s, d)
				b:SetState("off")
			else
				b.cd:Clear()
				b:SetState("warn")
			end
		end)
	end
	self.y = y - size - 4
end

-- Atributos de las existencias (fuera de combate)
function CL:RefreshStock()
	if self.preview then return end
	if InCombatLockdown() then self.stockDirty = true return end
	self.stockDirty = false
	for _, e in ipairs(self.stocks or {}) do
		local best
		for _, id in ipairs(e.s.items) do if K.Count(id) > 0 then best = id end end
		if best then
			e.button:SetAttribute("type1", "item")
			e.button:SetAttribute("item1", "item:" .. best)
			e.button:SetAttribute("spell1", nil)
		else
			e.button:SetAttribute("type1", "spell")
			e.button:SetAttribute("spell1", e.cname)
			e.button:SetAttribute("item1", nil)
		end
	end
end

-- Habilidades de cada actitud del guerrero: una fila por actitud en el
-- mismo sitio; se ve la de la actitud activa (controlador seguro)
function CL:AddStanceRows(map, lit)
	local n = GetNumShapeshiftForms and GetNumShapeshiftForms() or 0
	if n == 0 then return end
	self:AddLabel(L["Habilidades de esta actitud"], function()
		local f = K.ActiveForm()
		return f and HUI:SafeUpper(f) or ""
	end)
	local startY, maxY = self.y, self.y
	local any = false
	for i = 1, n do
		local okF, _, _, _, spellID = pcall(GetShapeshiftFormInfo, i)
		local ids = okF and spellID and map[spellID]
		if ids then
			local row = self:Get("row")
			row:SetAllPoints(self.frame)
			self.y = startY
			self:AddSpells(ids, { lit = lit, parent = row })
			if self.y < maxY then maxY = self.y end
			if self.preview then
				-- vista previa: botones normales, sin controlador seguro
				self:Updater(function(ctx) row:SetShown(ctx.formIndex == i) end)
			else
				RegisterStateDriver(row, "visibility", "[stance:" .. i .. "] show; hide")
				self.drivers[#self.drivers + 1] = row
			end
			any = true
		end
	end
	self.y = maxY
	return any
end

---------------------------------------------------------------------------
-- Secciones nuevas (2026-12-21, maqueta «CL-1 · nuevas secciones»):
-- cazador = marca y disparo, trampas, munición · brujo = maldiciones,
-- tus daños en el objetivo, Drenar alma, piedra de alma, maná + Transfusión
---------------------------------------------------------------------------
-- Duración de serie (para contar en combate, con las auras secretas)
local DUR_OF = { [172] = 18, [348] = 15, [980] = 24, [18265] = 30, [702] = 120, [704] = 120, [1714] = 30,
	[1490] = 300, [17862] = 300, [18223] = 12, [603] = 60, [1130] = 120 }
local CURSE_IDS = { 702, 980, 704, 1714, 1490, 17862, 18223, 603 }
local SS_BUFF = { [20707] = true, [20762] = true, [20763] = true, [20764] = true, [20765] = true }
K.tcast, K.tdeb = {}, {}
function K.DurOf(name)
	if not K.durByName then
		K.durByName, K.curseByName = {}, {}
		for id, d in pairs(DUR_OF) do local n = K.Name(id) if n then K.durByName[n] = d end end
		for _, id in ipairs(CURSE_IDS) do local n = K.Name(id) if n then K.curseByName[n] = true end end
	end
	return K.durByName[name]
end
function K.TargetGUID()
	local ok, g = pcall(UnitGUID, "target")
	if ok and g and not K.Secret(g) then return g end
end
-- Tus debuffs en el objetivo (por nombre). Con auras secretas no se leen
function K.ScanTarget()
	if not UnitExists("target") then K.tdeb, K.tdebLive = {}, true return end
	if K.AurasSecret() then K.tdebLive = false return end
	local ok, set = pcall(function()
		local s = {}
		for i = 1, 40 do
			local a = C_UnitAuras.GetAuraDataByIndex("target", i, "HARMFUL|PLAYER")
			if not a then break end
			if K.Secret(a.name) then error("secret") end
			s[a.name] = { exp = a.expirationTime, dur = a.duration }
		end
		return s
	end)
	if ok and set then K.tdeb, K.tdebLive = set, true else K.tdebLive = false end
end
-- Lo que le queda a tu debuff en el objetivo: segundos (0 = sin tiempo) y
-- duración; nil = no está. Secreto: lo último visto o lo que le lanzaste
function K.TargetLeft(name)
	local now = GetTime()
	if K.tdebLive then
		local a = K.tdeb[name]
		if not a then return nil end
		if a.exp and a.exp > 0 then return math.max(0, a.exp - now), a.dur end
		return 0
	end
	local c = K.tcast[name]
	local g = K.TargetGUID()
	if c and (not g or not c.guid or c.guid == g) and c.t + c.dur > now then return c.t + c.dur - now, c.dur end
	local a = K.tdeb[name]
	if a and a.exp and a.exp > now then return a.exp - now, a.dur end
	return nil
end
-- Al lanzar: apuntar lo que pusiste en el objetivo (una maldición quita la otra)
function K.OnCast(name, spellID)
	local d = K.DurOf(name)
	if d then
		if K.curseByName[name] then for n in pairs(K.curseByName) do K.tcast[n] = nil end end
		K.tcast[name] = { t = GetTime(), dur = d, guid = K.TargetGUID() }
	end
	local okS, ss = pcall(function() return SS_BUFF[spellID] end)
	if okS and ss then
		local who = K.ssWho
		if not who or who == "" then who = UnitName("player") end
		K.DB().soulstone = { at = time(), who = who }
	end
end
function K.HasTarget()
	return UnitExists("target") and not UnitIsDead("target") and UnitCanAttack("player", "target")
end

-- Fila de acción: un botón (seguro) sobre una ficha con título y dato
function CL:ActionRow(id, h)
	local x, y, cw = self:Put(h)
	local f = self:Get("chip")
	f:Setup(cw, h)
	f:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x, y)
	f.icon:SetTexture(nil)
	local b = self:Get("slot")
	b:Setup(h - 8)
	b:SetPoint("CENTER", f.icon, "CENTER")
	b:SetFrameLevel(f:GetFrameLevel() + 3)
	if id then b.icon:SetTexture(K.Icon(id) or 134400) b.tipSpell = id end
	return f, b
end

-- Cazador: Marca del cazador en el objetivo + barra del disparo automático
-- (PLAYER_SWING del tipo a distancia). Sección: h1 = alto
function CL:AddMarkShot()
	local mark = K.Best({ 1130, 14323, 14324, 14325 })
	self:AddLabel(L["Marca y disparo"])
	local h = self:Opt("h1", 32)
	local x, y, cw = self:Put(h)
	local w = mark and math.floor((cw - 8) / 2) or 0
	if mark then
		local name = K.Name(mark)
		local f = self:Get("chip")
		f:Setup(w, h)
		f:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x, y)
		f.icon:SetTexture(K.Icon(mark) or 134400)
		f.title:SetText(name or "")
		self:Updater(function()
			if not K.HasTarget() then f.sub:SetText(L["sin objetivo"]) f:SetWarn(false) return end
			local left = K.TargetLeft(name)
			if left then
				f.sub:SetText(L["objetivo"] .. " · " .. (left > 0 and K.Time(left) or L["activo"]))
				f:SetWarn(false)
			else
				f.sub:SetText(L["objetivo"] .. " · " .. L["falta"])
				f:SetWarn(true)
			end
		end)
	end
	local off = mark and (w + 8) or 0
	local b = self:Get("bar")
	b:Setup(cw - off, math.min(h, 14))
	b:SetPoint("LEFT", self.frame, "TOPLEFT", x + off, y - h / 2)
	b.bar:SetStatusBarColor(0.91, 0.76, 0.35)
	b.bar:SetMinMaxValues(0, 1)
	b.left:SetText(L["DISPARO"])
	-- fluida: se pinta en cada fotograma (no con el tic de 0,25 s)
	b:SetScript("OnUpdate", function()
		local s, now = K.shot, GetTime()
		if s and now - s.t < s.dur + 0.3 then
			b.bar:SetValue(math.min(1, (now - s.t) / s.dur))
			b.right:SetFormattedText("%.1f s", math.max(0, s.t + s.dur - now))
		else
			b.bar:SetValue(0)
			b.right:SetText("")
		end
	end)
end

-- Cazador: munición (lo mismo que AM-1). Sección: h1 = alto de la barra
function CL:AddAmmo()
	local am = HUI.modules.Ammo
	if not (am and am.Read) then return end
	self:AddLabel(L["Munición"], function() return K.ammoTxt end)
	local h = self:Opt("h1", 6)
	local x, y, cw = self:Put(h)
	local b = self:Get("bar")
	b:Setup(cw, h)
	b:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x, y)
	self:Updater(function()
		local ok, kind, n = pcall(am.Read, am)
		if not ok or not kind or kind == "durable" then
			K.ammoTxt = "—"
			b.bar:SetMinMaxValues(0, 1) b.bar:SetValue(0)
			return
		end
		n = n or 0
		K.ammoMax = math.max(K.ammoMax or 0, n, 200)
		b.bar:SetMinMaxValues(0, K.ammoMax)
		b.bar:SetValue(n)
		local warn = (HUI.db.ammo and HUI.db.ammo.warn) or 200
		local c = n < warn and RED or { 0.81, 0.84, 0.86 }
		b.bar:SetStatusBarColor(c[1], c[2], c[3])
		local num = BreakUpLargeNumbers and BreakUpLargeNumbers(n) or tostring(n)
		K.ammoTxt = num .. " " .. HUI:SafeUpper(kind == "thrown" and L["arrojadizas"] or L["flechas / balas"])
	end)
end

-- Trampas: lo que dice el rótulo (comparten reutilización)
function K.TrapRight()
	local now = GetTime()
	for _, id in ipairs({ 1499, 13809, 13795, 13813 }) do
		local n = K.RawKnown(id) and K.Name(id)
		if n then
			local s, d = K.SpellCD(n)
			if s and d and d > 1.6 then return HUI:SafeUpper(L["reutilización"]) .. " " .. K.Time(s + d - now) end
		end
	end
end

-- Brujo: tus daños en el tiempo sobre el objetivo, uno por fila: botón
-- para lanzarlo y barra con lo que le queda (FALTA en rojo).
-- Sección: size = botones, h1 = alto de la barra
function CL:AddDots(ids, label)
	local list, all = {}, {}
	local hide = K.Hidden()
	for _, id in ipairs(ids) do
		local n = K.Known(id) and K.Name(id)
		if n then
			all[#all + 1] = id
			if not hide[id] then list[#list + 1] = { id = id, name = n } end
		end
	end
	if self.sec then
		local t = self.secSpells[self.sec.key] or {}
		for _, id in ipairs(all) do t[#t + 1] = id end
		self.secSpells[self.sec.key] = t
	end
	if #list == 0 then return end
	self:AddLabel(label)
	local size = self:Opt("size", 24)
	local bh = math.min(size, self:Opt("h1", 14))
	for _, e in ipairs(list) do
		local x, y, cw = self:Put(size)
		local b = self:Get("slot")
		b:Setup(size)
		b:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x, y)
		b:SetAttribute("type", "spell")
		b:SetAttribute("spell", e.name)
		b.icon:SetTexture(K.Icon(e.id) or 134400)
		b.tipSpell = e.id
		local bar = self:Get("bar")
		bar:Setup(cw - size - 6, bh)
		bar:SetPoint("LEFT", b, "RIGHT", 6, 0)
		bar.bar:SetStatusBarColor(0.6, 0.42, 0.88)
		bar.left:SetText(e.name)
		self:Updater(function()
			local s, d = K.SpellCD(e.name)
			K.SetCD(b.cd, s, d)
			local usable = K.Usable(e.name)
			if not K.HasTarget() then
				bar.bar:SetMinMaxValues(0, 1) bar.bar:SetValue(0)
				bar.right:SetText("")
				b:SetState(usable and "off" or "dis")
				return
			end
			local left, dur = K.TargetLeft(e.name)
			if left then
				bar.bar:SetMinMaxValues(0, (dur and dur > 0) and dur or math.max(left, 1))
				bar.bar:SetValue(left)
				bar.right:SetText(left > 0 and K.Time(left) or "")
				bar.right:SetTextColor(1, 1, 1, 1)
				b:SetState("on")
			else
				bar.bar:SetMinMaxValues(0, 1) bar.bar:SetValue(0)
				bar.right:SetText(HUI:SafeUpper(L["falta"]))
				bar.right:SetTextColor(RED[1], RED[2], RED[3], 1)
				b:SetState(usable and "off" or "dis")
			end
		end)
	end
	self.y = self.y + 2
end

-- Brujo: Drenar alma, se ilumina con el objetivo por debajo del 25 %
-- (con la vida secreta se queda como estaba). Sección: h1 = alto
function CL:AddDrainSoul()
	local id = K.Best({ 1120, 8288, 8289, 11675 })
	if not id then return end
	local name = K.Name(id)
	local f, b = self:ActionRow(id, self:Opt("h1", 40))
	b:SetAttribute("type", "spell")
	b:SetAttribute("spell", name)
	f.title:SetText(name or "")
	local lit = false
	self:Updater(function()
		local s, d = K.SpellCD(name)
		K.SetCD(b.cd, s, d)
		if not K.HasTarget() then
			lit = false
			f.sub:SetText(L["sin objetivo"])
		else
			local h0, hm = UnitHealth("target"), UnitHealthMax("target")
			if not (K.Secret(h0) or K.Secret(hm)) and hm and hm > 0 then
				local pct = h0 / hm * 100
				lit = pct <= 25
				f.sub:SetText(L["objetivo"] .. " " .. math.floor(pct + 0.5) .. "%")
			end
		end
		f.title:SetText(lit and L["¡AHORA!"] or (name or ""))
		b:SetState(lit and "lit" or "off")
	end)
end

-- Brujo: piedra de alma puesta (en quién y cuánto le queda; 30 min) o
-- aviso si no. Clic = usar la piedra · clic derecho = crearla
function CL:AddSoulstone()
	local cr = K.Best({ 693, 20752, 20755, 20756, 20757 })
	if not cr then return end
	local f, b = self:ActionRow(cr, self:Opt("h1", 40))
	local e = { s = { items = { 5232, 16892, 16893, 16895, 16896 } }, create = cr, cname = K.Name(cr), button = b }
	b.tipText = L["Piedra de alma"]
	b.tipHint = L["Clic: usar · Clic derecho: crear"]
	b:SetAttribute("type2", "spell")
	b:SetAttribute("spell2", e.cname)
	self.stocks[#self.stocks + 1] = e
	local buff = K.Name(20707)
	f.title:SetText(L["Piedra de alma"])
	self:Updater(function()
		local best
		for _, id in ipairs(e.s.items) do if K.Count(id) > 0 then best = id end end
		b.icon:SetTexture((best and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(best)) or K.Icon(cr) or 134400)
		b.tipItem = best
		if best then K.SetCD(b.cd, K.ItemCD(best)) else b.cd:Clear() end
		local ss = K.DB().soulstone
		local left = (type(ss) == "table" and ss.at) and (ss.at + 1800 - time()) or 0
		local mine = buff and K.HasBuff(buff)
		if mine then
			f.sub:SetText(L["en ti"] .. ((mine.exp and mine.exp > 0) and (" · " .. K.Time(mine.exp - GetTime())) or ""))
			f:SetWarn(false) b:SetState("on")
		elseif left > 0 then
			f.sub:SetText(tostring(ss.who or "?") .. " · " .. K.Time(left))
			f:SetWarn(false) b:SetState("on")
		else
			f.sub:SetText(HUI:SafeUpper(L["sin poner"]))
			f:SetWarn(true) b:SetState(best and "off" or "warn")
		end
	end)
end

-- Brujo: maná con Transfusión de vida al lado (se ilumina con poco maná y
-- vida de sobra). Sección: size = botón, h1 = alto de la barra
function CL:AddManaTap()
	local tap = K.Best({ 1454, 1455, 1456, 11687, 11688, 11689 })
	local h = self:Opt("h1", 16)
	local size = tap and math.max(h, self:Opt("size", 28)) or h
	local x, y, cw = self:Put(size)
	local bw = cw - (tap and (size + 6) or 0)
	local b = self:Get("bar")
	b:Setup(bw, h)
	b:SetPoint("LEFT", self.frame, "TOPLEFT", x, y - size / 2)
	b.bar:SetStatusBarColor(0.31, 0.56, 0.94)
	local s
	if tap then
		local name = K.Name(tap)
		s = self:Get("slot")
		s:Setup(size)
		s:SetPoint("TOPLEFT", self.frame, "TOPLEFT", x + bw + 6, y)
		s:SetAttribute("type", "spell")
		s:SetAttribute("spell", name)
		s.icon:SetTexture(K.Icon(tap) or 134400)
		s.tipSpell = tap
	end
	self:Updater(function()
		local v, m = UnitPower("player", 0), UnitPowerMax("player", 0)
		b.bar:SetMinMaxValues(0, m)
		b.bar:SetValue(v)
		b.left:SetText(L["MANÁ"])
		if K.Secret(v) or K.Secret(m) then b.right:SetText("") return end
		b.right:SetText(v .. " / " .. m)
		if s then
			local h0, hm = UnitHealth("player"), UnitHealthMax("player")
			local lit = m > 0 and v / m < 0.35 and not (K.Secret(h0) or K.Secret(hm)) and hm > 0 and h0 / hm > 0.6
			s:SetState(lit and "lit" or "off")
		end
	end)
end

---------------------------------------------------------------------------
-- Clases: listas de secciones
--   key, name (diseñador), kind (qué se puede ajustar), def (por defecto),
--   label = tiene rótulo, fn = cómo se arma
---------------------------------------------------------------------------
local REACT = { [7384] = true, [6572] = true, [5308] = true, [14251] = true, [19306] = true, [1495] = true, [24275] = true }
-- Qué ajustes tiene cada tipo de sección (HUB-1 > CLASS PANEL)
--   size / h1 / h2 = { mín, máx, rótulo } · cols = { mín, máx } · happy
CL.KINDS = {
	spells = { size = { 18, 64, "TAMAÑO DE LOS BOTONES" }, cols = { 0, 12 }, spells = true },
	stance = { size = { 18, 64, "TAMAÑO DE LOS BOTONES" }, cols = { 0, 12 }, spells = true },
	forms = { h1 = { 36, 120, "ALTO DE LAS TECLAS" } },
	power = { h1 = { 6, 32, "ALTO DE LA BARRA" } },
	combo = { size = { 8, 40, "TAMAÑO DE LAS MARCAS" } },
	shards = { size = { 6, 22, "TAMAÑO DE LAS MARCAS" } },
	chips = { h1 = { 20, 48, "ALTO DE LAS FICHAS" }, cols = { 1, 3 } },
	stock = { size = { 20, 64, "TAMAÑO DE LOS BOTONES" } },
	mark = { h1 = { 20, 48, "ALTO DE LAS FICHAS" } },
	dots = { size = { 16, 40, "TAMAÑO DE LOS BOTONES" }, h1 = { 4, 24, "ALTO DE LA BARRA" }, spells = true },
	action = { h1 = { 28, 56, "ALTO DE LA FICHA" } },
	mana = { size = { 16, 40, "TAMAÑO DEL BOTÓN" }, h1 = { 6, 32, "ALTO DE LA BARRA" } },
}
local function Sec(key, name, kind, def, fn, label)
	return { key = key, name = name, kind = kind, def = def or {}, fn = fn, label = label }
end
K.Classes = {}

K.Classes.HUNTER = {
	Sec("care", L["Cuidar la mascota"], "spells", { size = 32 },
		function(s) s:AddSpells({ 883, 2641, 982, 136, 6991, 5149, 1515, 1002, 1462 }) end),
	Sec("aspects", L["Aspectos"], "spells", { size = 40 }, function(s)
		s:AddSpells({ 13165, 13163, 5118, 13159, 20043, 13161, 19506 }, { mode = "buff", label = L["Aspectos"],
			exclusive = { 13165, 13163, 5118, 13159, 20043, 13161 },
			right = function()
				for _, id in ipairs({ 13165, 13163, 5118, 13159, 20043, 13161 }) do
					local n = K.Name(id)
					if n and K.HasBuff(n) then return HUI:SafeUpper(n) end
				end
			end })
	end, true),
	Sec("mark", L["Marca y disparo"], "mark", { h1 = 32 }, function(s) s:AddMarkShot() end, true),
	Sec("traps", L["Trampas"], "spells", { size = 40 }, function(s)
		s:AddSpells({ 1499, 13809, 13795, 13813 }, { label = L["Trampas"], right = K.TrapRight })
	end, true),
	Sec("track", L["Rastrear"], "spells", { size = 36 }, function(s)
		s:AddSpells({ 1494, 19883, 19884, 19885, 19880, 19878, 19882, 19879 }, { mode = "track", label = L["Rastrear"] })
	end, true),
	Sec("ammo", L["Munición"], "power", { h1 = 6 }, function(s) s:AddAmmo() end, true),
}

K.Classes.WARLOCK = {
	Sec("shards", L["Fragmentos"], "shards", { size = 12 }, function(s) s:AddShards() end),
	Sec("curses", L["Maldiciones"], "spells", { size = 38 }, function(s)
		s:AddSpells(CURSE_IDS, { mode = "debuff", label = L["Maldiciones"], right = function()
			if not K.HasTarget() then return end
			for _, id in ipairs(CURSE_IDS) do
				local n = K.RawKnown(id) and K.Name(id)
				if n and K.TargetLeft(n) then return HUI:SafeUpper(n) end
			end
		end })
	end, true),
	Sec("dots", L["Tus daños en el objetivo"], "dots", { size = 24, h1 = 14 }, function(s)
		s:AddDots({ 172, 348, 980, 18265 }, L["Tus daños en el objetivo"])
	end, true),
	Sec("drain", L["Drenar alma"], "action", { h1 = 40 }, function(s) s:AddDrainSoul() end),
	Sec("soulstone", L["Piedra de alma"], "action", { h1 = 40 }, function(s) s:AddSoulstone() end),
	Sec("mana", L["Maná y Transfusión de vida"], "mana", { size = 28, h1 = 16 }, function(s) s:AddManaTap() end),
	Sec("summon", L["Invocar"], "spells", { size = 36 }, function(s)
		s:AddSpells({ 688, 697, 712, 691, 126, 1098, 1122, 698 }, { label = L["Invocar"] })
	end, true),
	Sec("stones", L["Piedras"], "stock", { size = 40 }, function(s)
		s:AddStock({
			{ title = L["Piedra de salud"], items = { 5512, 19004, 19005, 5511, 19006, 19007, 5509, 19008, 19009, 5510, 19010, 19011, 9421, 19012, 19013 }, create = { 6201, 6202, 5699, 11729, 11730 } },
			{ title = L["Piedra de alma"], items = { 5232, 16892, 16893, 16895, 16896 }, create = { 693, 20752, 20755, 20756, 20757 } },
			{ title = L["Piedra de fuego"], items = { 1254, 13699, 13700, 13701 }, create = { 6366, 17951, 17952, 17953 } },
			{ title = L["Piedra de hechizo"], items = { 5522, 13602, 13603 }, create = { 2362, 17727, 17728 } },
		}, L["Piedras"])
	end, true),
	Sec("chips", L["Avisos"], "chips", { h1 = 32, cols = 2 }, function(s)
		s:AddChips({ { ids = { 687, 706 }, warn = true }, { id = 19028 } })
	end),
	Sec("util", L["Utilidad"], "spells", { size = 34 }, function(s)
		s:AddSpells({ 1454, 18220, 755, 6229, 5782, 710 }, { label = L["Utilidad"] })
	end, true),
}

K.Classes.WARRIOR = {
	Sec("forms", L["Actitudes"], "forms", {}, function(s) s:AddForms(L["Actitud"]) end, true),
	Sec("rage", L["Ira"], "power", { h1 = 16 }, function(s)
		-- ira que conservas al cambiar (Maestría táctica: 5 por rango)
		local keep = 0
		pcall(function()
			local tm = K.Name(12295)
			for t = 1, (GetNumTalentTabs and GetNumTalentTabs() or 0) do
				for i = 1, (GetNumTalents(t) or 0) do
					local name, _, _, _, rank = GetTalentInfo(t, i)
					if tm and name == tm then keep = (rank or 0) * 5 end
				end
			end
		end)
		s:AddPower(1, L["IRA"], { 0.91, 0.26, 0.23 }, function(v)
			return string.format(L["al cambiar te quedan %d"], math.min(v, keep))
		end)
	end),
	Sec("stance", L["Habilidades de esta actitud"], "stance", { size = 40 }, function(s)
		s:AddStanceRows({
			[2457] = { 7384, 100, 6343, 694, 12294, 20230, 12292 },  -- Batalla
			[71] = { 6572, 355, 2565, 23922, 676, 871, 72 },        -- Defensa
			[2458] = { 5308, 1680, 20252, 18499, 6552, 1719, 1160 }, -- Rabia
		}, REACT)
	end, true),
	Sec("chips", L["Gritos y objetivo"], "chips", { h1 = 32, cols = 2 }, function(s)
		s:AddLabel(L["Gritos y objetivo"])
		s:AddChips({
			{ id = 6673, warn = true }, { id = 1160, kind = "debuff" },
			{ id = 7386, kind = "stacks", max = 5 }, { id = 5308, kind = "execute" },
		})
	end, true),
}

K.Classes.PALADIN = {
	Sec("auras", L["Auras"], "spells", { size = 38 }, function(s)
		s:AddSpells({ 465, 7294, 19746, 19876, 19888, 19891, 20218 }, { mode = "aura", label = L["Auras"],
			exclusive = { 465, 7294, 19746, 19876, 19888, 19891, 20218 } })
	end, true),
	Sec("seals", L["Sellos y Juicio"], "spells", { size = 36 }, function(s)
		s:AddSpells({ 21084, 20154, 21082, 20165, 20166, 20164, 20375, 20271 }, { mode = "buff", label = L["Sellos y Juicio"],
			exclusive = { 21084, 20154, 21082, 20165, 20166, 20164, 20375, 20271 } })
	end, true),
	Sec("blessings", L["Bendiciones"], "spells", { size = 36 }, function(s)
		s:AddSpells({ 19740, 19742, 20217, 1038, 19977, 20911, 25780 }, { mode = "buff", label = L["Bendiciones"] })
	end, true),
	Sec("chips", L["Avisos"], "chips", { h1 = 32, cols = 2 }, function(s)
		s:AddChips({ { ids = { 19740, 19742, 20217, 1038, 19977, 20911 }, title = L["Bendición"], loose = true, warn = true, always = true, any = true }, { id = 25780 } })
	end),
	Sec("util", L["Utilidad"], "spells", { size = 34 }, function(s)
		s:AddSpells({ 642, 498, 633, 1022, 853, 4987, 1152, 19752 }, { label = L["Utilidad"] })
	end, true),
}

K.Classes.SHAMAN = {
	Sec("earth", L["Tótems de tierra"], "spells", { size = 38 }, function(s)
		s:AddSpells({ 8071, 2484, 5730, 8075, 8143 }, { mode = "totem", slot = 2, label = L["Tótems de tierra"] })
	end, true),
	Sec("fire", L["Tótems de fuego"], "spells", { size = 38 }, function(s)
		s:AddSpells({ 3599, 1535, 8190, 8181, 8227 }, { mode = "totem", slot = 1, label = L["Tótems de fuego"] })
	end, true),
	Sec("water", L["Tótems de agua"], "spells", { size = 38 }, function(s)
		s:AddSpells({ 5394, 5675, 8166, 8170, 8184, 16190 }, { mode = "totem", slot = 3, label = L["Tótems de agua"] })
	end, true),
	Sec("air", L["Tótems de aire"], "spells", { size = 38 }, function(s)
		s:AddSpells({ 8177, 10595, 8512, 8835, 15107, 25908, 6495 }, { mode = "totem", slot = 4, label = L["Tótems de aire"] })
	end, true),
	Sec("weapons", L["Armas y escudo"], "spells", { size = 36 }, function(s)
		s:AddSpells({ 8017, 8024, 8033, 8232, 324, 2645 }, { label = L["Armas y escudo"] })
	end, true),
	Sec("chips", L["Avisos"], "chips", { h1 = 32, cols = 2 }, function(s)
		s:AddChips({ { id = 16, kind = "weapon", slot = 16, warn = true, title = L["Arma"], icon = 135372 }, { id = 324, warn = true } })
	end),
}

K.Classes.DRUID = {
	Sec("forms", L["Formas"], "forms", {}, function(s) s:AddForms(L["Formas"]) end, true),
	Sec("mana", L["Maná"], "power", { h1 = 16 }, function(s) s:AddPower(0, L["MANÁ"], { 0.31, 0.56, 0.94 }) end),
	Sec("energy", L["Energía"], "power", { h1 = 16 }, function(s) s:AddPower(3, L["ENERGÍA"], { 1, 0.85, 0.2 }, nil, true) end),
	Sec("combo", L["Puntos de combo"], "combo", { size = 20 }, function(s) s:AddCombo() end, true),
	Sec("chips", L["Avisos"], "chips", { h1 = 32, cols = 2 }, function(s)
		s:AddChips({ { id = 1126, warn = true }, { id = 467 } })
	end),
	Sec("util", L["Utilidad"], "spells", { size = 34 }, function(s)
		s:AddSpells({ 29166, 20484, 22812, 339, 2637, 770, 8936, 774 }, { label = L["Utilidad"] })
	end, true),
}

K.Classes.ROGUE = {
	Sec("combo", L["Puntos de combo"], "combo", { size = 20 }, function(s) s:AddCombo() end, true),
	Sec("energy", L["Energía"], "power", { h1 = 16 }, function(s) s:AddPower(3, L["ENERGÍA"], { 1, 0.85, 0.2 }, nil, true) end),
	Sec("chips", L["Avisos"], "chips", { h1 = 32, cols = 2 }, function(s)
		s:AddChips({
			{ id = 5171 }, { id = 1784 },
			{ id = 16, kind = "weapon", slot = 16, warn = true, title = L["Veneno MH"], icon = 132273 },
			{ id = 17, kind = "weapon", slot = 17, warn = true, title = L["Veneno OH"], icon = 132290 },
		})
	end),
	Sec("abilities", L["Habilidades"], "spells", { size = 36 }, function(s)
		s:AddSpells({ 1784, 2983, 5277, 1856, 1766, 1776, 2094, 408 }, { mode = "form", label = L["Habilidades"] })
	end, true),
}

K.Classes.MAGE = {
	Sec("armor", L["Armadura e intelecto"], "spells", { size = 40 }, function(s)
		s:AddSpells({ 168, 7302, 6117, 1459, 604, 1008 }, { mode = "buff", label = L["Armadura e intelecto"],
			exclusive = { 168, 7302, 6117 } })
	end, true),
	Sec("conjure", L["Conjurar"], "stock", { size = 40 }, function(s)
		s:AddStock({
			{ title = L["Agua"], items = { 5350, 2288, 2136, 3772, 8077, 8078, 8079 }, create = { 5504 } },
			{ title = L["Comida"], items = { 5349, 1113, 1114, 1487, 8075, 8076, 22895 }, create = { 587 } },
			{ title = L["Gema de maná"], items = { 5514, 5513, 8007, 8008 }, create = { 759, 3552, 10053, 10054 } },
		}, L["Conjurar"])
	end, true),
	Sec("chips", L["Avisos"], "chips", { h1 = 32, cols = 2 }, function(s)
		s:AddChips({ { ids = { 168, 7302, 6117 }, warn = true, any = true }, { id = 1459, warn = true } })
	end),
	Sec("teleports", L["Teletransportes"], "spells", { size = 36 }, function(s)
		s:AddSpells({ 3561, 3562, 3565, 3567, 3563, 3566 }, { label = L["Teletransportes"] })
	end, true),
	Sec("portals", L["Portales"], "spells", { size = 36 }, function(s)
		s:AddSpells({ 10059, 11416, 11419, 11417, 11418, 11420 }, { label = L["Portales"] })
	end, true),
}

K.Classes.PRIEST = {
	Sec("buffs", L["Bufos"], "spells", { size = 40 }, function(s)
		s:AddSpells({ 588, 1243, 976, 14752, 6346, 15473 }, { mode = "aura", label = L["Bufos"] })
	end, true),
	Sec("chips", L["Avisos"], "chips", { h1 = 32, cols = 2 }, function(s)
		s:AddChips({ { id = 588, warn = true }, { id = 1243, warn = true }, { id = 6788, kind = "debuff", always = true } })
	end),
	Sec("util", L["Utilidad"], "spells", { size = 34 }, function(s)
		s:AddSpells({ 8122, 586, 527, 528, 2006, 453, 9484, 1706 }, { label = L["Utilidad"] })
	end, true),
}

-- Secciones de tu clase en el orden elegido (las nuevas, al final)
function CL:Sections()
	local list = K.Classes[self.class or ""] or {}
	local byKey = {}
	for _, s in ipairs(list) do byKey[s.key] = s end
	local saved = K.DB().order[self.class or ""]
	local out, seen = {}, {}
	if type(saved) == "table" then
		for _, k in ipairs(saved) do
			if byKey[k] and not seen[k] then out[#out + 1] = byKey[k] seen[k] = true end
		end
	end
	for _, s in ipairs(list) do if not seen[s.key] then out[#out + 1] = s end end
	return out
end
-- Subir (-1) / bajar (+1) una sección
function CL:MoveSection(key, dir)
	local keys = {}
	for _, s in ipairs(self:Sections()) do keys[#keys + 1] = s.key end
	for i, k in ipairs(keys) do
		if k == key then
			local j = i + dir
			if j >= 1 and j <= #keys then keys[i], keys[j] = keys[j], keys[i] end
			break
		end
	end
	K.DB().order[CL.class or "?"] = keys
	CL:Changed()
end
function CL:SectionInfo(key)
	for _, s in ipairs(K.Classes[self.class or ""] or {}) do if s.key == key then return s end end
end

---------------------------------------------------------------------------
-- Construcción, actualización y eventos
---------------------------------------------------------------------------
local CLASS_GLYPH = { HUNTER = "paw", WARLOCK = "spark", WARRIOR = "sword", PALADIN = "shield", SHAMAN = "bolt",
	DRUID = "paw", ROGUE = "target", MAGE = "star", PRIEST = "heart" }

-- El marco del panel (también el de la vista previa del diseñador)
function CL:MakePanel(name, parent)
	local loc = UnitClass("player")
	local f = HUI:CreatePanel(name, parent or UIParent, { code = "CL-1", title = loc, width = K.Width(), height = 120 })
	f:SetFrameStrata(parent and parent:GetFrameStrata() or "MEDIUM")
	if f.header and f.header.tag and f.header.tag.glyph then
		local g = CLASS_GLYPH[self.class] or "star"
		f.header.tag.glyph:SetTexture(TEX .. ((HUI.isEstelar or HUI.isMinimal) and "Estelar\\g_" or "Alegre\\g_") .. g .. ".tga")
	end
	if f.header and f.header.tag and f.header.tag.bg and HUI.isAlegre then
		local c = K.ClassCol()
		f.header.tag.bg:SetVertexColor(c[1], c[2], c[3], 1)
	end
	-- franja del color de la clase arriba (TÁCTICO y ESTELAR; MINIMAL sin caja)
	if not (HUI.isAlegre or HUI.isMinimal) then
		local s = f:CreateTexture(nil, "ARTWORK")
		s:SetTexture(M.white)
		s:SetHeight(2)
		s:SetPoint("TOPRIGHT", -10, HUI.isEstelar and -2 or -9)
		s:SetWidth(HUI.isEstelar and 120 or 26)
		local c = K.ClassCol()
		s:SetVertexColor(c[1], c[2], c[3], 1)
	end
	return f
end

function CL:Build()
	self.frame = self:MakePanel("Enso_ClassPanel")
	HUI:MakeMovable(self.frame, "classpanel", { "BOTTOM", "BOTTOM", 400, 230 },
		{ mouseOnlyUnlocked = true, label = "CL-1  ·  " .. L["PANEL DE CLASE"] })
end

-- Vista previa para el diseñador (botones normales, no seguros)
function CL:NewPreview(parent)
	if not self.class then
		local _, class = UnitClass("player")
		self.class = class
	end
	if not K.Classes[self.class or ""] then return end
	local P = setmetatable({ preview = true, pool = {}, used = {}, updaters = {}, drivers = {}, bigKeys = {},
		ranges = {}, secSpells = {}, stocks = {} }, { __index = CL })
	P.frame = self:MakePanel(nil, parent)
	self.previews = self.previews or {}
	self.previews[#self.previews + 1] = P
	return P
end

-- Rehace el contenido (el panel de verdad, solo fuera de combate)
function CL:Rebuild(force)
	if not self.frame then return end
	if not self.preview then
		if InCombatLockdown() then
			self.pending = true
			if force then self.pendingForce = true end
			return
		end
		force = force or self.pendingForce
		self.pending, self.pendingForce = false, false
		-- nada cambió: no se rehace
		if not force and self.sig and self.sig == K.Signature() then return end
	end
	for _, d in ipairs(self.drivers or {}) do UnregisterStateDriver(d, "visibility") end
	self:ReleaseAll()
	self.updaters, self.drivers, self.stocks, self.bigKeys = {}, {}, {}, {}
	self.ranges, self.secSpells, self.updErr = {}, {}, false
	self.y = HUI.isAlegre and -24 or ((HUI.isEstelar or HUI.isMinimal) and -20 or -26)
	if not self.preview then K.rec, K.recording, K.groupOf = {}, true, {} end
	for _, sec in ipairs(self:Sections()) do
		local sc = K.Sec(sec.key)
		if sc.show ~= false then
			self.sec, self.sc, self.secDef = sec, sc, sec.def
			local y0 = self.y
			local ok, err = pcall(sec.fn, self)
			if not ok and not self.warned then
				self.warned = true
				HUI:Print("CL-1: " .. tostring(err))
			end
			if self.y ~= y0 then self.ranges[sec.key] = { y0 + 3, self.y + 3 } end
		end
	end
	self.sec, self.sc, self.secDef = nil, nil, nil
	if not self.preview then
		K.recording = false
		self.sig = K.Signature()
	end
	self.frame:SetWidth(math.max(K.Width(), HUI:HeaderWidth(self.frame)))
	self.frame:SetHeight(math.max(60, -self.y + K.PAD - 4))
	self:RefreshStock()
	self:Update(true)
	if self.onRebuilt then pcall(self.onRebuilt) end
end

function CL:Update(force)
	if not self.frame then return end
	if not (force or (self.preview and self.frame:IsVisible()) or (not self.preview and self.frame:IsShown())) then return end
	local form, idx = K.ActiveForm()
	local ctx = self.ctx or {}
	self.ctx = ctx
	ctx.form, ctx.formIndex = form, idx
	ctx.track = K.ActiveTracking()
	K.ScanBuffs()
	if K.buffsLive then wipe(K.castMemo) end
	K.ScanTarget()
	for _, fn in ipairs(self.updaters or {}) do
		local ok, err = pcall(fn, ctx)
		if not ok and not self.updErr then
			self.updErr = true
			HUI:Print("CL-1: " .. tostring(err))
		end
	end
end

function CL:RequestRebuild(force)
	if force then self.forceNext = true end
	if self.rebuildQueued then return end
	self.rebuildQueued = true
	C_Timer.After(0.5, function()
		CL.rebuildQueued = false
		local f = CL.forceNext
		CL.forceNext = false
		CL:Rebuild(f)
	end)
end

-- Un ajuste del diseñador cambió: rehacer panel y vistas previas (agrupado)
function CL:Changed()
	if CL.chgQueued then return end
	CL.chgQueued = true
	C_Timer.After(0.1, function()
		CL.chgQueued = false
		if CL.frame then CL:Rebuild(true) end
		for _, P in ipairs(CL.previews or {}) do P:Rebuild(true) end
	end)
end

function CL:Enable()
	if not HUI.IS_FOREVER or self.frame then return end
	local _, class = UnitClass("player")
	self.class = class
	if not K.Classes[class] then return end
	self.pool, self.used, self.updaters, self.drivers, self.bigKeys = {}, {}, {}, {}, {}
	self:Build()
	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB", "UPDATE_SHAPESHIFT_FORMS",
		"PLAYER_LEVEL_UP", "CHARACTER_POINTS_CHANGED", "PLAYER_REGEN_ENABLED", "BAG_UPDATE_DELAYED",
		"UPDATE_BINDINGS", "PLAYER_SWING", "PLAYER_TARGET_CHANGED")
	ev:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
	pcall(ev.RegisterUnitEvent, ev, "UNIT_SPELLCAST_SENT", "player")
	ev:SetScript("OnEvent", function(_, event, a1, a2, a3)
		if event == "PLAYER_REGEN_ENABLED" then
			if CL.pending then CL:Rebuild() end
			if CL.stockDirty then CL:RefreshStock() end
		elseif event == "BAG_UPDATE_DELAYED" then
			CL:RefreshStock()
		elseif event == "PLAYER_SWING" then
			-- disparo automático (tipo a distancia = 2, como SW-1)
			if a2 == 2 and type(a1) == "number" and not K.Secret(a1) and a1 > 0 then K.shot = { t = GetTime(), dur = a1 } end
		elseif event == "PLAYER_TARGET_CHANGED" then
			K.tdeb, K.tdebLive = {}, false
			CL:Update()
		elseif event == "UNIT_SPELLCAST_SENT" then
			-- (a quién va la piedra de alma)
			if not K.Secret(a2) then K.ssWho = a2 end
		elseif event == "UPDATE_BINDINGS" then
			for _, b in ipairs(CL.bigKeys or {}) do K.KeyText(b) end
		elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
			-- en combate los bufos son secretos: lo que lanzas cuenta como puesto
			local n = a3 and K.Name(a3)
			if n then pcall(K.OnCast, n, a3) end
			if n then
				-- Juicio gasta el sello: quita los sellos pero no queda «puesto»
				if n ~= K.Name(20271) then K.castMemo[n] = true end
				-- aspectos, auras, sellos, armaduras: el nuevo quita al anterior
				local g = K.groupOf and K.groupOf[n]
				if g then
					for _, o in ipairs(g) do
						if o ~= n then
							K.castMemo[o] = nil
							if K.buffs and not K.buffsLive then K.buffs[o] = nil end
						end
					end
				end
			end
		elseif event == "CHARACTER_POINTS_CHANGED" or event == "PLAYER_LEVEL_UP" then
			CL:RequestRebuild(true)
		else
			CL:RequestRebuild(false)
		end
	end)
	C_Timer.NewTicker(0.25, function() CL:Update() end)
	self:Rebuild()
end

-- Encender/apagar en vivo desde MODULES
function CL:SetLive(on)
	HUI.db.classpanel = HUI.db.classpanel or {}
	HUI.db.classpanel.enabled = on and true or false
	if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
	if on then
		self.off = false
		if not self.frame then self:Enable() elseif self.frame then self.frame:Show() self:Rebuild(true) end
	else
		self.off = true
		if self.frame then self.frame:Hide() end
	end
end

-- Volver a los valores de serie: una sección o todo el panel
-- Hechizos que conoces de una sección (también los ocultos)
function CL:KnownOf(key)
	local t = CL.frame and CL.secSpells and CL.secSpells[key]
	if t then return t end
	for _, P in ipairs(CL.previews or {}) do
		if P.secSpells and P.secSpells[key] then return P.secSpells[key] end
	end
	return {}
end
function CL:ResetSection(key)
	local d = K.DB()
	if d.sec[CL.class or "?"] then d.sec[CL.class][key] = nil end
	local hide = K.Hidden()
	for _, id in ipairs(CL:KnownOf(key)) do hide[id] = nil end
	CL:Changed()
end
function CL:ResetAll()
	local d = K.DB()
	d.sec[CL.class or "?"] = nil
	d.order[CL.class or "?"] = nil
	d.hide[CL.class or "?"] = nil
	d.width, d.font = nil, nil
	CL:Changed()
end
