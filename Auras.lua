-- HardwareUI · Fila de auras reutilizable (placas, etc.)
--
--   local row = HUI:CreateAuraRow(parent, { size = 18, max = 6, filter = "HARMFUL|PLAYER" })
--   row:Update(unit)
--
-- Midnight: los datos de un aura pueden ser SECRETOS. El icono siempre se
-- muestra (SetTexture acepta secretos); acumulaciones y temporizador solo
-- cuando el dato no es secreto (las funciones de cooldown no aceptan secretos
-- de addons). Cada aura va en pcall: nunca rompe.

local _, ns = ...
local HUI = ns.HUI
local C, M = HUI.colors, HUI.media

local IsSecret = issecretvalue or function() return false end

local function CreateIcon(row, size)
	local b = CreateFrame("Frame", nil, row)
	b:SetSize(size, size)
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
	if b.cd.SetCountdownFont and _G.HardwareUI_CooldownFont then
		b.cd:SetCountdownFont("HardwareUI_CooldownFont")
	end
	b.count = b:CreateFontString(nil, "OVERLAY")
	b.count:SetFont(M.fontBold, math.max(8, math.floor(size * 0.5)), "OUTLINE")
	b.count:SetPoint("BOTTOMRIGHT", 1, 0)
	b:Hide()
	return b
end

-- Borde por tipo de disipación (magia, maldición, enfermedad, veneno)
local DISPEL = { Magic = { 0.2, 0.6, 1, 1 }, Curse = { 0.6, 0, 1, 1 }, Disease = { 0.6, 0.4, 0, 1 },
	Poison = { 0, 0.6, 0, 1 }, [""] = { 1, 0.5, 0.1, 1 } }

local function Apply(b, unit, aura, debuff, dispel)
	b.icon:SetTexture(aura.icon)
	local n = aura.applications
	if not IsSecret(n) then
		b.count:SetText((n and n > 1) and n or "")
	else
		b.count:SetText("")
	end
	local dur, exp = aura.duration, aura.expirationTime
	if not IsSecret(dur) and not IsSecret(exp) and dur and exp and dur > 0 then
		b.cd:SetCooldown(exp - dur, dur)
	else
		b.cd:Clear()
	end
	local col = debuff and C.accent or C.border
	local dn = dispel and aura.dispelName
	if dn and not IsSecret(dn) and DISPEL[dn] then col = DISPEL[dn] end
	for _, line in ipairs(b.huiBorder) do
		line:SetVertexColor(unpack(col))
	end
	b:Show()
end

local RowMixin = {}

-- Recorre las auras de la unidad con varias API (Forever cambió en 1.60):
-- un aura que da error ya no corta la lista; los errores quedan en row.errs
local function Collect(unit, filter, errs)
	local list = {}
	local GA = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
	if GA then
		local bad = 0
		for i = 1, 40 do
			local ok, aura = pcall(GA, unit, i, filter)
			if not ok then
				errs[#errs + 1] = "GADBI " .. i .. ": " .. tostring(aura)
				bad = bad + 1
				if bad >= 3 then break end
			elseif not aura then
				break
			else
				list[#list + 1] = aura
			end
		end
	end
	local CU = C_UnitAuras
	if #list == 0 and CU and CU.GetAuraSlots and CU.GetAuraDataBySlot then
		local ok, err = pcall(function()
			local slots = { select(2, CU.GetAuraSlots(unit, filter)) }
			for _, slot in ipairs(slots) do
				local okA, aura = pcall(CU.GetAuraDataBySlot, unit, slot)
				if okA and aura then list[#list + 1] = aura
				elseif not okA then errs[#errs + 1] = "Slot " .. tostring(slot) .. ": " .. tostring(aura) end
			end
		end)
		if not ok then errs[#errs + 1] = "GetAuraSlots: " .. tostring(err) end
	end
	return list
end

local function IsMine(aura)
	local mine = aura.isFromPlayerOrPlayerPet
	if IsSecret(mine) then mine = nil end
	if mine == nil then
		local src = aura.sourceUnit
		if src and not IsSecret(src) then mine = (src == "player" or src == "pet" or src == "vehicle") end
	end
	return mine
end

function RowMixin:Update(unit)
	local shown, errs = 0, {}
	if unit and UnitExists(unit) then
		local list = Collect(unit, self.filter, errs)
		-- Respaldo: si el filtro PLAYER no devuelve nada, todos los debuffs y
		-- quedarse con los tuyos (cuando el dato no es secreto)
		if #list == 0 and self.filter:find("PLAYER") then
			local all = Collect(unit, (self.filter:gsub("|?PLAYER", "")), errs)
			for _, aura in ipairs(all) do
				if IsMine(aura) then list[#list + 1] = aura end
			end
		end
		-- Filtro propio (p. ej. solo control de masas o solo purgables): un aura
		-- con datos secretos da error en el filtro y se queda fuera
		if self.pred then
			local keep = {}
			for _, aura in ipairs(list) do
				local ok, yes = pcall(self.pred, aura)
				if ok and yes then keep[#keep + 1] = aura end
			end
			list = keep
		end
		for _, aura in ipairs(list) do
			if shown >= self.max then break end
			local b = self.icons[shown + 1]
			local ok, e = pcall(Apply, b, unit, aura, self.debuff, self.dispel)
			if ok then shown = shown + 1 else errs[#errs + 1] = "Apply: " .. tostring(e) end
		end
	end
	for i = shown + 1, self.max do self.icons[i]:Hide() end
	self.shown, self.errs = shown, errs
end

function RowMixin:Clear()
	for _, b in ipairs(self.icons) do b:Hide() end
	self.shown = 0
end

-- opts: size, max, filter, gap, growLeft, pred (función aura → incluir),
-- dispel (borde del color del tipo de disipación)
function HUI:CreateAuraRow(parent, opts)
	local size, max, gap = opts.size or 18, opts.max or 6, opts.gap or 2
	local row = CreateFrame("Frame", nil, parent)
	row:SetSize(max * (size + gap) - gap, size)
	row.max, row.filter = max, opts.filter or "HARMFUL|PLAYER"
	row.pred, row.dispel = opts.pred, opts.dispel
	row.debuff = row.filter:find("HARMFUL") ~= nil
	row.icons = {}
	for i = 1, max do
		local b = CreateIcon(row, size)
		if opts.growLeft then
			b:SetPoint("RIGHT", row, "RIGHT", -(i - 1) * (size + gap), 0)
		else
			b:SetPoint("LEFT", row, "LEFT", (i - 1) * (size + gap), 0)
		end
		row.icons[i] = b
	end
	Mixin(row, RowMixin)
	return row
end

---------------------------------------------------------------------------
-- CONTENEDOR DE AURAS DE BLIZZARD (12.1) con nuestro estilo
--
-- El juego decide qué auras mostrar, las ordena, pone el icono, el barrido,
-- el TIEMPO RESTANTE y las acumulaciones, incluso en combate y con datos
-- secretos. Nosotros solo creamos las piezas visuales de cada botón.
--
--   local c = HUI:CreateAuraContainer(parent, {
--       unit = "target", filter = "HARMFUL|PLAYER", size = 24, max = 8,
--       perLine = 8, growLeft = true, debuff = true, cancel = false, enchants = false,
--   })
--   c:SetUnit("target")          -- (o el que toque)
--
-- Devuelve nil si el sistema no está disponible (y el módulo usa su respaldo).
-- IMPORTANTE: no se pueden anclar otros marcos AL contenedor (Blizzard lo
-- prohíbe al añadir grupos); siempre anclar el contenedor a nuestros marcos.
---------------------------------------------------------------------------
local function StyleAuraButton(button, opts)
	local size = opts.size
	button:SetSize(size, size)
	button.huiNoPress = true -- sin ganchos de script (ver Relief, Widgets.lua)
	HUI:CreateBackground(button, C.bgHi)
	HUI:CreateBorder(button)

	local icon = button:CreateTexture(nil, "ARTWORK")
	icon:SetPoint("TOPLEFT", 1, -1)
	icon:SetPoint("BOTTOMRIGHT", -1, 1)
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	pcall(button.SetIcon, button, icon)

	local cd = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
	cd:SetAllPoints(icon)
	cd:SetSwipeTexture(M.white)
	cd:SetSwipeColor(0, 0, 0, 0.6)
	cd:SetDrawEdge(false)
	cd:SetHideCountdownNumbers(true) -- el texto lo ponemos nosotros (más legible)
	pcall(button.SetDurationCooldown, button, cd)

	local holder = CreateFrame("Frame", nil, button)
	holder:SetAllPoints()
	holder:SetFrameLevel(cd:GetFrameLevel() + 2)
	local time = holder:CreateFontString(nil, "OVERLAY")
	time:SetFont(M.fontBold, math.max(8, math.floor(size * 0.42)), "OUTLINE")
	if opts.timeBelow then
		time:SetPoint("TOP", button, "BOTTOM", 0, -1)
	else
		time:SetPoint("CENTER", 0, 0)
	end
	pcall(button.SetDurationText, button, time, {})

	local count = holder:CreateFontString(nil, "OVERLAY")
	count:SetFont(M.fontBold, math.max(8, math.floor(size * 0.45)), "OUTLINE")
	count:SetPoint("BOTTOMRIGHT", 1, 0)
	pcall(button.SetApplicationCount, button, count, {})

	-- Debuffs: nuestro borde coloreado por Blizzard según el tipo
	-- (magia, maldición, veneno, enfermedad; rojo si no tiene tipo)
	if opts.debuff and Enum.CustomAuraButtonDispelTypeTextureStyle then
		for _, line in ipairs(button.huiBorder or {}) do
			pcall(button.AddDispelTypeTexture, button, line, {
				style = Enum.CustomAuraButtonDispelTypeTextureStyle.PreserveAsset,
				showWhenHarmful = true, showWithoutDispelType = true,
			})
		end
	end
	if opts.cancel and button.SetCancelAuraButtons then
		pcall(button.SetCancelAuraButtons, button, "RightButtonUp")
	end
	if button.SetTooltipAnchorPoint then
		pcall(button.SetTooltipAnchorPoint, button, opts.growLeft and "BOTTOMLEFT" or "BOTTOMRIGHT", 0, 0)
	end
	button.huiTime = time
	if opts.onButton then opts.onButton(button) end
end

function HUI:CreateAuraContainer(parent, opts)
	if C_AddOns and not C_AddOns.IsAddOnLoaded("Blizzard_AuraContainer") then
		pcall(C_AddOns.LoadAddOn, "Blizzard_AuraContainer")
	end
	local ok, c = pcall(CreateFrame, "AuraContainer", nil, parent, "CustomAuraContainerTemplate")
	if not ok or not c or not c.AddAuraGroup then
		HUI.auraContainerErr = "CreateFrame: " .. tostring(ok and "sin AddAuraGroup" or c)
		return nil
	end

	local size, gap = opts.size or 22, opts.gap or 3
	opts.size = size
	local F = AnchorUtil and AnchorUtil.FlowDirection
	pcall(function()
		c:SetFlowLayoutAnchorPoint(opts.growLeft and "TOPRIGHT" or "TOPLEFT")
		if F then c:SetFlowLayoutGrowthDirection(opts.growLeft and F.Left or F.Right, F.Down) end
		c:SetFlowLayoutMaximumLineSize((opts.perLine or opts.max or 8) * (size + gap))
	end)

	local okGroup, gErr = pcall(c.AddAuraGroup, c, "main", opts.filter or "HELPFUL", {
		maxFrameCount = opts.max or 8,
		sortMethod = opts.sort or (AuraContainerSortMethod and AuraContainerSortMethod.Default) or 0,
		sortDirection = (AuraContainerSortDirection and AuraContainerSortDirection.Normal) or 0,
		initializeFrame = function(button) pcall(StyleAuraButton, button, opts) end,
		-- Tamaño de cada icono: sin él, algunos clientes (Forever) rechazan el
		-- grupo y el módulo caía al respaldo (sin auras en combate)
		layout = { elementSpacing = gap, lineSpacing = opts.timeBelow and (gap + 12) or gap,
			elementWidth = size, elementHeight = size },
	})
	if not okGroup then
		HUI.auraContainerErr = "AddAuraGroup: " .. tostring(gErr)
		return nil
	end

	-- Encantamientos temporales de arma (veneno, aceites...)
	if opts.enchants and AuraContainerItemEnchantmentSlot then
		for _, slot in pairs(AuraContainerItemEnchantmentSlot) do
			pcall(c.AddItemEnchantment, c, slot, { initializeFrame = function(b) pcall(StyleAuraButton, b, opts) end })
		end
	end
	if opts.unit then pcall(c.SetUnit, c, opts.unit) end
	-- ¡Importante! El contenedor nace DESACTIVADO (enabled == nil): sin esto
	-- no registra UNIT_AURA ni muestra nada.
	if opts.unit and c.SetEnabled then pcall(c.SetEnabled, c, true) end
	return c
end

---------------------------------------------------------------------------
-- BLOQUE DE BUFFS pegado a un marco (UF-1, PF-1, RD-1/RD-2), del diseñador:
--   local b = HUI:CreateBuffBlock(frame, { unit = "player", size = 24, max = 12,
--       perLine = 12, cancel = true, enchants = true })
--   b:Place("BOTTOM", 1.0, dx, dy)   -- TOP · BOTTOM · LEFT · RIGHT
--   b:SetTimer(false)                -- sin tiempo restante
--   b:SetFilter("HELPFUL|PLAYER")    -- solo los tuyos
-- Contenedor de Blizzard (tiempo y cancelar en combate); si no existe, una
-- fila propia que se lee con UNIT_AURA (si en combate no deja leer, se queda
-- como estaba). Colocar y cambiar: solo fuera de combate.
---------------------------------------------------------------------------
local BlockMixin = {}

local FLOW = {
	-- punto del bloque, punto del marco, x, y, esquina del flujo, crece a la izquierda, hacia arriba
	BOTTOM = { "TOPLEFT", "BOTTOMLEFT", 0, -4, "TOPLEFT", false, false },
	TOP = { "BOTTOMLEFT", "TOPLEFT", 0, 4, "BOTTOMLEFT", false, true },
	LEFT = { "BOTTOMRIGHT", "BOTTOMLEFT", -4, 0, "BOTTOMRIGHT", true, true },
	RIGHT = { "BOTTOMLEFT", "BOTTOMRIGHT", 4, 0, "BOTTOMLEFT", false, true },
	BOTTOM_RIGHT = { "TOPRIGHT", "BOTTOMRIGHT", 0, -4, "TOPRIGHT", true, false },
	TOP_RIGHT = { "BOTTOMRIGHT", "TOPRIGHT", 0, 4, "BOTTOMRIGHT", true, true },
	-- dentro del marco, abajo a la izquierda (banda)
	INSIDE = { "BOTTOMLEFT", "BOTTOMLEFT", 3, 3, "BOTTOMLEFT", false, true },
}
HUI.BUFF_ANCHORS = { "TOP", "BOTTOM", "TOP_RIGHT", "BOTTOM_RIGHT", "LEFT", "RIGHT", "INSIDE" }

function BlockMixin:Place(anchor, scale, dx, dy)
	local fl = FLOW[anchor] or FLOW.BOTTOM
	scale = scale or 1
	self.anchor, self.scale, self.dx, self.dy = anchor, scale, dx, dy
	local o, size, gap = self.opts, self.opts.size, self.opts.gap
	local per = (anchor == "LEFT" or anchor == "RIGHT") and (o.sidePerLine or o.perLine) or o.perLine
	local frame = self.c or self.row
	frame:SetScale(scale)
	frame:ClearAllPoints()
	local F = AnchorUtil and AnchorUtil.FlowDirection
	local point, corner, up = fl[1], fl[5], fl[7]
	local y = fl[4]
	-- encima con el tiempo debajo de cada icono: dejar sitio al texto
	if (anchor == "TOP" or anchor == "TOP_RIGHT") and self.timer ~= false then y = y + 12 end
	-- Sin dirección «arriba» en el contenedor: se reserva el alto de todas las líneas
	if up and self.c and not (F and F.Up) then
		local lines = math.ceil(o.max / per)
		y = y + lines * (size + gap + (self.timer ~= false and 12 or 0)) - gap
		point, corner, up = point:gsub("BOTTOM", "TOP"), corner:gsub("BOTTOM", "TOP"), false
	end
	frame:SetPoint(point, self.parent, fl[2], (fl[3] + (dx or 0)) / scale, (y + (dy or 0)) / scale)
	if self.c then
		pcall(function()
			self.c:SetFlowLayoutAnchorPoint(corner)
			if F then self.c:SetFlowLayoutGrowthDirection(fl[6] and F.Left or F.Right, up and F.Up or F.Down) end
			self.c:SetFlowLayoutMaximumLineSize(per * (size + gap))
		end)
		if self.c.UpdateAllAuras then pcall(self.c.UpdateAllAuras, self.c) end
	else
		-- fila propia: una o varias líneas desde la esquina
		local row = self.row
		local lines = math.ceil(row.max / per)
		local lh = size + gap + (self.timer ~= false and 11 or 0)
		row:SetSize(per * (size + gap) - gap, lines * lh - gap)
		for i, b in ipairs(row.icons) do
			local col, line = (i - 1) % per, math.floor((i - 1) / per)
			local x = col * (size + gap) * (fl[6] and -1 or 1)
			local yy = line * lh * (fl[7] and 1 or -1)
			b:ClearAllPoints()
			b:SetPoint(fl[5], row, fl[5], x, yy)
		end
	end
end

function BlockMixin:SetTimer(on)
	self.timer = on and true or false
	if self.c then
		for _, b in ipairs(self.buttons) do
			if b.huiTime then b.huiTime:SetAlpha(on and 1 or 0) end
		end
	else
		-- fila propia: el tiempo va debajo de cada icono (como en la vista previa)
		for _, b in ipairs(self.row.icons) do
			pcall(b.cd.SetHideCountdownNumbers, b.cd, true)
			if b.huiTime then b.huiTime:SetShown(on) end
		end
		if self.anchor then self:Place(self.anchor, self.scale, self.dx, self.dy) end
	end
end

function BlockMixin:SetFilter(filter)
	if filter == self.filter then return end
	self.filter = filter
	if self.c then
		HUI:SetAuraFilter(self.c, filter)
		if self.c.UpdateAllAuras then pcall(self.c.UpdateAllAuras, self.c) end
	else
		self.row.filter = filter
		self:Update()
	end
end

function BlockMixin:SetUnit(unit)
	self.unit = unit
	if self.c then
		pcall(self.c.SetUnit, self.c, unit)
		pcall(self.c.SetEnabled, self.c, true)
		if self.c.UpdateAllAuras then pcall(self.c.UpdateAllAuras, self.c) end
	else
		self:Update()
	end
end

function BlockMixin:Update()
	if self.c or not self.unit then return end
	-- Forever en combate: si no se puede leer, se queda como estaba
	local ok = pcall(C_UnitAuras.GetAuraDataByIndex, self.unit, 1, "HELPFUL")
	if not ok then return end
	self.row:Update(self.unit)
end

function BlockMixin:SetShown(on)
	local f = self.c or self.row
	f:SetShown(on)
	if on then
		if self.c and self.c.UpdateAllAuras then pcall(self.c.UpdateAllAuras, self.c) else self:Update() end
	end
end

function HUI:CreateBuffBlock(parent, opts)
	opts.size, opts.gap = opts.size or 22, opts.gap or 3
	opts.max, opts.perLine = opts.max or 8, opts.perLine or opts.max or 8
	opts.filter = opts.filter or "HELPFUL"
	opts.timeBelow = true
	local o = Mixin({ parent = parent, opts = opts, buttons = {}, filter = opts.filter, unit = opts.unit }, BlockMixin)
	opts.onButton = function(b)
		o.buttons[#o.buttons + 1] = b
		if b.huiTime and o.timer == false then b.huiTime:SetAlpha(0) end
	end
	o.c = self:CreateAuraContainer(parent, opts)
	if not o.c then
		o.row = self:CreateAuraRow(parent, { size = opts.size, max = opts.max, gap = opts.gap, filter = opts.filter })
		-- Tiempo restante debajo de cada icono (los números del enfriamiento,
		-- dentro del icono, se ocultan). Se lee del propio enfriamiento.
		for _, b in ipairs(o.row.icons) do
			pcall(b.cd.SetHideCountdownNumbers, b.cd, true)
			local t = b:CreateFontString(nil, "OVERLAY")
			t:SetFont(M.fontBold, math.max(8, math.floor(opts.size * 0.42)), "OUTLINE")
			t:SetPoint("TOP", b, "BOTTOM", 0, -1)
			b.huiTime = t
		end
		local acc = 0
		o.row:HookScript("OnUpdate", function(_, dt)
			acc = acc + dt
			if acc < 0.2 then return end
			acc = 0
			if o.timer == false then return end
			local now = GetTime()
			for _, b in ipairs(o.row.icons) do
				if b:IsShown() then
					local ok, start, dur = pcall(b.cd.GetCooldownTimes, b.cd)
					local txt = ""
					if ok and start and dur and not IsSecret(start) and not IsSecret(dur) and dur > 0 then
						local left = (start + dur) / 1000 - now
						if left >= 3600 then txt = math.floor(left / 3600) .. "h"
						elseif left >= 60 then txt = math.ceil(left / 60) .. "m"
						elseif left > 0 then txt = math.floor(left) .. "s" end
					end
					b.huiTime:SetText(txt)
				end
			end
		end)
		local ev = CreateFrame("Frame", nil, o.row)
		ev:RegisterEvent("UNIT_AURA")
		ev:RegisterEvent("PLAYER_ENTERING_WORLD")
		ev:RegisterEvent("PLAYER_REGEN_ENABLED")
		ev:RegisterEvent("GROUP_ROSTER_UPDATE")
		ev:SetScript("OnEvent", function(_, event, unit)
			if not o.unit or (event == "UNIT_AURA" and unit ~= o.unit) then return end
			if o.row:IsVisible() then o:Update() end
		end)
	end
	o:Place("BOTTOM", 1, 0, 0)
	o:Update()
	return o
end

-- Bloque de MUESTRA (vistas previas de HUB-1): iconos fijos con su tiempo
local FAKE_BUFFS = {
	{ [[Interface\Icons\Spell_Holy_WordFortitude]], "59m" }, { [[Interface\Icons\Spell_Nature_Rejuvenation]], "12s" },
	{ [[Interface\Icons\Spell_Holy_PowerWordShield]], "8s" }, { [[Interface\Icons\Spell_Nature_Regeneration]], "1h" },
	{ [[Interface\Icons\Spell_Holy_MagicalSentry]], "45m" }, { [[Interface\Icons\Ability_Warrior_BattleShout]], "2m" },
	{ [[Interface\Icons\Spell_Holy_Renew]], "9s" }, { [[Interface\Icons\Spell_Nature_LightningShield]], "6m" },
	{ [[Interface\Icons\Spell_Holy_GreaterBlessingofKings]], "1h" }, { [[Interface\Icons\Spell_Frost_FrostArmor02]], "30m" },
}
function HUI:CreateFakeBuffBlock(parent, opts)
	opts.size, opts.gap = opts.size or 22, opts.gap or 3
	opts.max, opts.perLine = opts.max or 8, opts.perLine or opts.max or 8
	local o = Mixin({ parent = parent, opts = opts, buttons = {}, fake = true }, BlockMixin)
	o.row = self:CreateAuraRow(parent, { size = opts.size, max = opts.max, gap = opts.gap, filter = "HELPFUL" })
	o.times = {}
	for i, b in ipairs(o.row.icons) do
		local fb = FAKE_BUFFS[(i - 1) % #FAKE_BUFFS + 1]
		b.icon:SetTexture(fb[1])
		local t = b:CreateFontString(nil, "OVERLAY")
		t:SetFont(M.fontBold, math.max(8, math.floor(opts.size * 0.42)), "OUTLINE")
		t:SetPoint("TOP", b, "BOTTOM", 0, -1)
		t:SetText(fb[2])
		o.times[i] = t
		b:Show()
	end
	o.Update = function() end
	o.SetTimer = function(self, on)
		self.timer = on and true or false
		for _, t in ipairs(self.times) do t:SetShown(on) end
	end
	o.SetFilter = function() end
	o:Place("BOTTOM", 1, 0, 0)
	return o
end

-- Cambiar el filtro (p. ej. objetivo amistoso u hostil)
function HUI:SetAuraFilter(c, filter)
	if c and c.SetAuraGroupFilterString then pcall(c.SetAuraGroupFilterString, c, "main", filter) end
end

---------------------------------------------------------------------------
-- PREDICCIÓN: sanación entrante y absorciones sobre una barra de vida
-- Los valores son SECRETOS: barras superpuestas ancladas al final del relleno
-- de la vida; el juego hace la geometría, nosotros nunca operamos con ellos.
---------------------------------------------------------------------------
local function HasValue(v) return IsSecret(v) or v ~= nil end

function HUI:AttachPrediction(hp, reverse)
	-- Recorte: lo que sobrepasa la barra no se dibuja
	local clip = CreateFrame("Frame", nil, hp)
	clip:SetAllPoints()
	clip:SetClipsChildren(true)
	clip:SetFrameLevel(hp:GetFrameLevel() + 1)
	local fill = hp:GetStatusBarTexture()

	local function Bar(r, g, b, a)
		local s = CreateFrame("StatusBar", nil, clip)
		s:SetStatusBarTexture(M.white)
		s:SetStatusBarColor(r, g, b, a)
		s:SetMinMaxValues(0, 1)
		s:SetValue(0)
		if reverse then
			s:SetReverseFill(true)
			s:SetPoint("TOPRIGHT", fill, "TOPLEFT")
			s:SetPoint("BOTTOMRIGHT", fill, "BOTTOMLEFT")
		else
			s:SetPoint("TOPLEFT", fill, "TOPRIGHT")
			s:SetPoint("BOTTOMLEFT", fill, "BOTTOMRIGHT")
		end
		return s
	end
	local pred = {
		heal = Bar(0.4, 0.95, 0.5, 0.45),   -- sanación entrante
		absorb = Bar(0.85, 0.92, 1, 0.55),  -- escudos / absorciones
	}
	local function Resize()
		local w = hp:GetWidth()
		pred.heal:SetWidth(w)
		pred.absorb:SetWidth(w)
	end
	hp:HookScript("OnSizeChanged", Resize)
	Resize()
	hp.huiPrediction = pred
	return pred
end

function HUI:UpdatePrediction(hp, unit)
	local pred = hp and hp.huiPrediction
	if not pred or not unit or not UnitExists(unit) then return end
	local max = UnitHealthMax(unit)
	local heal = UnitGetIncomingHeals and UnitGetIncomingHeals(unit)
	local absorb = UnitGetTotalAbsorbs and UnitGetTotalAbsorbs(unit)
	pred.heal:SetMinMaxValues(0, max)
	pred.absorb:SetMinMaxValues(0, max)
	if HasValue(heal) then pred.heal:SetValue(heal) else pred.heal:SetValue(0) end
	if HasValue(absorb) then pred.absorb:SetValue(absorb) else pred.absorb:SetValue(0) end
end

HUI.PREDICTION_EVENTS = { "UNIT_HEAL_PREDICTION", "UNIT_ABSORB_AMOUNT_CHANGED", "UNIT_HEAL_ABSORB_AMOUNT_CHANGED" }
