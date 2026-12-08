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
