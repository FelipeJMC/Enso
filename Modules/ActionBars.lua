-- Enso · Barras de acción (dentro de CX-1) + STANCE
--
-- Igual que el menú: no creamos botones nuevos, usamos los REALES de
-- Blizzard y los colocamos en las ranuras de la consola. Así se conservan
-- atajos de teclado, arrastrar/soltar, cooldowns, brillos de procs, etc.
--
-- El cambio de página (formas, vehículos, vuelo...) no se ve afectado:
-- el código seguro busca la página en `button.bar` (la barra original de
-- Blizzard) antes que en el padre. Verificado en SecureTemplates.lua 12.1.5.
--
--   BANK A · MAIN  = ActionButton1-12             (barra principal)
--   BANK B         = MultiBarBottomLeftButton1-12  (barra 2)
--
-- Los botones son PROTEGIDOS: solo se mueven fuera de combate. Si Blizzard
-- los recoloca en combate, lo corregimos al salir.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local AB = HUI:NewModule("ActionBars")

local STANCE_SIZE, STANCE_GAP = 24, 4
-- Panel de mascota: solo con mascota (y no en vehículos ni duelos de mascotas)
local PET_VISIBILITY = "[petbattle][vehicleui][overridebar][possessbar] hide; [@pet,exists] show; hide"
local hidden = CreateFrame("Frame")
hidden:Hide()

---------------------------------------------------------------------------
-- Aspecto de un botón de acción
---------------------------------------------------------------------------
local function Region(btn, key)
	local name = btn:GetName() or ""
	return btn[key] or (btn.TextOverlayContainer and btn.TextOverlayContainer[key]) or _G[name .. key]
end

-- MINIMAL: cuadrado de esquinas redondeadas (icono, filo, brillo, pulsado)
local MIN_ROUND = [[Interface\AddOns\Enso\Media\Textures\round_s_fill.tga]]

-- Blizzard vuelve a poner su arte en UpdateButtonArt: lo reaplicamos después
local function Restyle(btn)
	if btn.NormalTexture then HUI:KillTexture(btn.NormalTexture) end
	if btn.SlotArt then HUI:KillTexture(btn.SlotArt) end
	if btn.SlotBackground then HUI:KillTexture(btn.SlotBackground) end
	local pushed = btn:GetPushedTexture()
	if pushed and HUI.isMinimal then
		-- MINIMAL: al pulsar se oscurece, con las esquinas redondeadas del icono
		pushed:SetTexture(MIN_ROUND)
		pushed:SetVertexColor(0, 0, 0, 0.40)
		pushed:ClearAllPoints()
		pushed:SetPoint("TOPLEFT", 1, -1)
		pushed:SetPoint("BOTTOMRIGHT", -1, 1)
	elseif pushed and HUI.isEstelar then
		-- ESTELAR: al pulsar, relleno ámbar con esquinas cortadas
		HUI:Slice(pushed, "cham_s_fill.tga", 8)
		pushed:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.40)
		pushed:SetAllPoints(btn)
	elseif pushed then
		pushed:SetColorTexture(C.ink[1], C.ink[2], C.ink[3], 0.22)
		pushed:SetAllPoints(btn)
		-- al pulsar, la tecla se hunde (sombra interior arriba)
		HUI:VGrad(pushed, { 0, 0, 0, 0.55 }, { 0, 0, 0, 0.15 })
	end
end

local skinned = setmetatable({}, { __mode = "k" })

-- Tecla corta para la esquina del botón (el texto de Blizzard viene largo)
local KEY_SUBS = {
	{ "Middle Mouse", "M3" }, { "Mouse Button (%d+)", "M%1" }, { "Mouse Wheel Up", "WU" },
	{ "Mouse Wheel Down", "WD" }, { "Num Pad ", "N" }, { "Spacebar", "Spc" }, { "Page Up", "PU" },
	{ "Page Down", "PD" }, { "Insert", "Ins" }, { "Delete", "Del" }, { "Home", "Hm" },
	{ "Backspace", "BS" }, { "Capslock", "Caps" }, { "Up Arrow", "Up" }, { "Down Arrow", "Dn" },
	{ "Left Arrow", "Lt" }, { "Right Arrow", "Rt" },
}
local function ShortKey(t)
	if t == "" or t == RANGE_INDICATOR then return t end
	-- modificadores al principio: Shift-/s- → S, Ctrl-/c- → C, Alt-/a- → A
	local mods = ""
	while true do
		local m, rest = t:match("^(%a+)%-(.+)$")
		if not m then break end
		local l = m:lower()
		local k = (l == "shift" or l == "s") and "S" or (l == "ctrl" or l == "c") and "C"
			or (l == "alt" or l == "a") and "A" or (l == "meta" or l == "m") and "M" or nil
		if not k then break end
		mods, t = mods .. k, rest
	end
	for _, s in ipairs(KEY_SUBS) do t = t:gsub(s[1], s[2]) end
	return mods .. t
end
AB.ShortKey = ShortKey

-- ● de alcance (botón sin tecla, con objetivo): las letras del addon no lo
-- tienen y sale como un rectángulo. Se vuelve invisible sin cambiar el
-- texto, así la lógica de alcance de Blizzard sigue igual. (huiKeyOff =
-- teclas apagadas en la barra)
local function KeyAlpha(hk)
	local t = hk:GetText()
	hk:SetAlpha((hk.huiKeyOff or t == RANGE_INDICATOR) and 0 or 1)
end

-- Tecla y cargas proporcionales al tamaño real del botón (TAMAÑO DE BOTÓN
-- en HUB-1 > BARS); antes iban fijas a 8 y 11 aunque el botón creciera
local function ScaleTexts(btn, w)
	if not w or w <= 0 then return end
	local hk = Region(btn, "HotKey")
	if hk then
		hk:SetFont(M.fontBold, HUI:FS(math.max(8, math.min(18, math.floor(w * 0.31 + 0.5)))), "OUTLINE")
		hk:SetWidth(w - 4)
	end
	local count = Region(btn, "Count")
	if count then
		count:SetFont(M.fontBold, HUI:FS(math.max(10, math.min(20, math.floor(w * 0.34 + 0.5)))), "OUTLINE")
	end
end

-- Cargas (ZEN / POP): la reutilización de cada carga (chargeCooldown, que
-- Blizzard crea o saca de su reserva al empezar) también lleva tinta. La
-- tinta va por marco, así que da igual que el marco cambie de botón.
-- 12.x puede aplicar las reutilizaciones por ActionButton_ApplyCooldown
-- (reutilización normal, su info, la de cargas / el botón, ...) sin pasar
-- por StartChargeCooldown: se enganchan las dos que haya. Solo se miran
-- marcos (nunca los tiempos, que pueden ser secretos).
local function InkCharge(btn)
	local cd = btn and skinned[btn] and btn.chargeCooldown
	if cd then HUI:InkCooldown(cd) end
end
local function Frame(f)
	return type(f) == "table" and not (issecretvalue and issecretvalue(f))
end
local function OwnerOf(f)
	if not Frame(f) or not f.GetParent then return nil end
	local ok, p = pcall(f.GetParent, f)
	return ok and p or nil
end
function AB.HookChargeInk()
	if AB.chargeHooked or not (HUI.isMinimal or HUI.isAlegre) then return end
	local start, apply = type(StartChargeCooldown) == "function", type(ActionButton_ApplyCooldown) == "function"
	if not (start or apply) then return end
	AB.chargeHooked = true
	if start then hooksecurefunc("StartChargeCooldown", InkCharge) end
	if apply then
		hooksecurefunc("ActionButton_ApplyCooldown", function(normal, _, charge)
			-- el tercero: el botón (padre de las cargas) o el propio marco
			if Frame(charge) then
				if skinned[charge] then
					InkCharge(charge)
				else
					local p = OwnerOf(charge)
					if p and skinned[p] then HUI:InkCooldown(charge) end
				end
			end
			-- y el botón de la reutilización normal (por si las cargas ya existen)
			InkCharge(OwnerOf(normal))
		end)
	end
end

local function SkinButton(btn, small)
	if skinned[btn] then return end
	skinned[btn] = true

	local icon = btn.icon or _G[(btn:GetName() or "") .. "Icon"]
	if icon then
		if btn.IconMask then icon:RemoveMaskTexture(btn.IconMask) end
		icon:ClearAllPoints()
		icon:SetPoint("TOPLEFT", 1, -1)
		icon:SetPoint("BOTTOMRIGHT", -1, 1)
		icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		icon:SetAlpha(1)
		icon:Show()
	end

	local hl = btn:GetHighlightTexture()
	if hl then
		hl:SetColorTexture(C.ink[1], C.ink[2], C.ink[3], 0.14)
		hl:SetAllPoints(btn)
	end
	-- la tecla en relieve (filo de luz arriba, sombra abajo)
	if not btn.huiKeyLip then
		local lip = btn:CreateTexture(nil, "OVERLAY", nil, -2)
		lip:SetColorTexture(1, 1, 1, 0.16)
		lip:SetPoint("TOPLEFT", 1, -1)
		lip:SetPoint("TOPRIGHT", -1, -1)
		HUI:Px(lip, false, 1)
		local low = btn:CreateTexture(nil, "OVERLAY", nil, -2)
		low:SetColorTexture(0, 0, 0, 0.45)
		low:SetPoint("BOTTOMLEFT", 1, 1)
		low:SetPoint("BOTTOMRIGHT", -1, 1)
		HUI:Px(low, false, 1)
		btn.huiKeyLip, btn.huiKeyLow = lip, low
	end
	local checked = btn.GetCheckedTexture and btn:GetCheckedTexture()
	if checked then
		checked:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 0.35)
		checked:SetAllPoints(btn)
	end
	-- Objeto equipado (abalorio, etc.): Blizzard pinta un borde verde con su
	-- propio tamaño y queda descentrado en nuestras casillas. Se vacía y se
	-- usa un contorno verde de 1px ajustado al botón.
	if btn.Border then
		local border = btn.Border
		HUI:ClearTexture(border)
		local eq = CreateFrame("Frame", nil, btn)
		eq:SetAllPoints(btn)
		eq:SetFrameLevel(btn:GetFrameLevel() + 3)
		for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT", 0, 1 }, { "BOTTOMLEFT", "BOTTOMRIGHT", 0, 1 },
			{ "TOPLEFT", "BOTTOMLEFT", 1, 0 }, { "TOPRIGHT", "BOTTOMRIGHT", 1, 0 } }) do
			local t = eq:CreateTexture(nil, "OVERLAY")
			t:SetColorTexture(0.33, 0.85, 0.4, 0.9)
			t:SetPoint(side[1])
			t:SetPoint(side[2])
			if side[3] == 1 then HUI:Px(t, true, 1) else HUI:Px(t, false, 1) end
		end
		local function Sync()
			HUI:ClearTexture(border)
			eq:SetShown(border:IsShown())
		end
		hooksecurefunc(border, "Show", Sync)
		hooksecurefunc(border, "Hide", Sync)
		hooksecurefunc(border, "SetShown", Sync)
		Sync()
	end
	if btn.NewActionTexture then HUI:KillTexture(btn.NewActionTexture) end
	-- Parpadeo rojo de Blizzard (ataque automático / disparo automático en
	-- combate): su textura venía a su tamaño y quedaba como un rectángulo
	-- suelto dentro del icono. Ahora cubre el botón con la forma del estilo.
	local flash = Region(btn, "Flash")
	if flash and flash.SetTexture then
		flash:ClearAllPoints()
		flash:SetPoint("TOPLEFT", 1, -1)
		flash:SetPoint("BOTTOMRIGHT", -1, 1)
		flash:SetTexCoord(0, 1, 0, 1)
		if HUI.isMinimal then
			flash:SetTexture(MIN_ROUND)
		elseif HUI.isEstelar then
			HUI:Slice(flash, "cham_s_fill.tga", 8)
		else
			flash:SetTexture(M.white)
		end
		flash:SetVertexColor(1, 0.25, 0.2, 0.35)
	end

	-- Tecla asignada arriba a la izquierda, como en el video
	local ins = 2
	local hk = Region(btn, "HotKey")
	if hk then
		hk:SetFont(M.fontBold, HUI:FS(small and 7 or 8), "OUTLINE")
		hk:ClearAllPoints()
		hk:SetPoint("TOPLEFT", ins, -ins)
		hk:SetJustifyH("LEFT")
		hk:SetWordWrap(false)
		-- 2026-12-19: tecla abreviada (Mouse Button 4 → M4, Shift-1 → S1...)
		-- para que no salga cortada con «...»
		local busy
		hooksecurefunc(hk, "SetText", function(fs, t)
			if busy or type(t) ~= "string" then return end
			KeyAlpha(fs)
			local sh = ShortKey(t)
			if sh ~= t then busy = true fs:SetText(sh) busy = false end
		end)
		local cur = hk:GetText()
		if type(cur) == "string" then hk:SetText(cur) end
	end
	local count = Region(btn, "Count")
	if count then
		count:SetFont(M.fontBold, HUI:FS(small and 9 or 11), "OUTLINE")
		count:ClearAllPoints()
		count:SetPoint("BOTTOMRIGHT", -ins, ins)
	end
	local macro = Region(btn, "Name")
	if macro then macro:SetAlpha(0) end

	-- MINIMAL (2026-12-19): botón propio. Icono de esquinas redondeadas sobre
	-- un filo negro, sin relieve; encima un velo blanco suave, al pulsar se
	-- oscurece, activo con filo del acento; la tecla arriba a la derecha y la
	-- reutilización también redondeada
	if HUI.isMinimal then
		if btn.huiKeyLip then btn.huiKeyLip:Hide() end
		if btn.huiKeyLow then btn.huiKeyLow:Hide() end
		-- (el icono de Blizzard también va en BACKGROUND: el filo, al fondo de todo)
		local back = btn:CreateTexture(nil, "BACKGROUND", nil, -8)
		back:SetTexture(MIN_ROUND)
		back:SetVertexColor(0, 0, 0, 0.9)
		back:SetAllPoints(btn)
		btn.huiMinBack = back
		if icon then
			icon:ClearAllPoints()
			icon:SetPoint("TOPLEFT", 1, -1)
			icon:SetPoint("BOTTOMRIGHT", -1, 1)
			local layer, sub = icon:GetDrawLayer()
			if layer == "BACKGROUND" and (sub or 0) <= -8 then icon:SetDrawLayer("BACKGROUND", 0) end
			local mk = btn:CreateMaskTexture()
			mk:SetTexture(MIN_ROUND, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
			mk:SetAllPoints(icon)
			icon:AddMaskTexture(mk)
		end
		if hl then
			hl:SetTexture(MIN_ROUND)
			hl:SetVertexColor(1, 1, 1, 0.14)
			hl:ClearAllPoints()
			hl:SetPoint("TOPLEFT", 1, -1)
			hl:SetPoint("BOTTOMRIGHT", -1, 1)
		end
		if checked then
			checked:SetTexture(MIN_ROUND)
			checked:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 0.35)
			checked:SetAllPoints(btn)
		end
		local cd = btn.cooldown or _G[(btn:GetName() or "") .. "Cooldown"]
		if cd and cd.SetSwipeTexture then
			pcall(cd.SetSwipeTexture, cd, MIN_ROUND)
			pcall(cd.SetSwipeColor, cd, 0, 0, 0, 0.75)
		end
		if hk then
			hk:ClearAllPoints()
			hk:SetPoint("TOPRIGHT", -3, -3)
			hk:SetJustifyH("RIGHT")
		end
		if count then
			count:ClearAllPoints()
			count:SetPoint("BOTTOMRIGHT", -3, 3)
		end
		Restyle(btn)
	end
	-- ESTELAR (2026-12-10): icono con esquinas cortadas, filo cian, brillo cian
	-- al pasar el ratón, ámbar si está activo y la tecla en cian claro
	if HUI.isEstelar then
		local cy, am = C.border, C.accent
		if icon then
			local mk = btn:CreateMaskTexture()
			mk:SetTexture([[Interface\AddOns\Enso\Media\Textures\cham_s_fill.tga]], "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
			mk:SetAllPoints(icon)
			icon:AddMaskTexture(mk)
		end
		if btn.huiKeyLip then btn.huiKeyLip:Hide() end
		if btn.huiKeyLow then btn.huiKeyLow:Hide() end
		local edge = btn:CreateTexture(nil, "OVERLAY", nil, -1)
		edge:SetAllPoints(btn)
		HUI:Slice(edge, "cham_s_edge.tga", 8)
		edge:SetVertexColor(cy[1], cy[2], cy[3], 0.55)
		btn.huiEdge = edge
		if hl then
			HUI:Slice(hl, "cham_s_fill.tga", 8)
			hl:SetVertexColor(cy[1], cy[2], cy[3], 0.22)
			hl:SetBlendMode("ADD")
		end
		if checked then
			HUI:Slice(checked, "cham_s_fill.tga", 8)
			checked:SetVertexColor(am[1], am[2], am[3], 0.35)
		end
		if hk then
			-- Blizzard la pinta blanca (en alcance) o roja/gris: el blanco pasa a cian claro
			local busy
			local function Tint(fs, r, g, b)
				if busy or not (r and r > 0.9 and g > 0.9 and b > 0.9) then return end
				busy = true
				fs:SetVertexColor(0.62, 0.85, 0.97)
				busy = false
			end
			hooksecurefunc(hk, "SetVertexColor", Tint)
			hk:SetVertexColor(1, 1, 1)
		end
	end

	Restyle(btn)
	if btn.UpdateButtonArt then hooksecurefunc(btn, "UpdateButtonArt", Restyle) end
	-- ZEN / POP: onda al pulsar, filo de tinta en la reutilización y filo
	-- de Enso en los procs de Retail
	HUI:PressRipple(btn)
	HUI:InkCooldown(btn.cooldown or _G[(btn:GetName() or "") .. "Cooldown"])
	AB.ProcSkin(btn)
	AB.HookChargeInk()
	if btn.chargeCooldown then HUI:InkCooldown(btn.chargeCooldown) end
end
AB.SkinButton = SkinButton -- (pruebas)

---------------------------------------------------------------------------
-- Colocación (fuera de combate)
---------------------------------------------------------------------------
-- Configuración de cada barra: { shown = bool, count = nº de botones o filas }
-- grupos: bankA, bankB, side, side2, stance, pet
-- PT-1 oculta: apagada en BARS
function AB:PetHidden()
	return self:BarCfg("pet").shown == false
end

function AB:BarCfg(group)
	local db = HUI.db.actionbars
	db.bars = db.bars or {}
	db.bars[group] = db.bars[group] or {}
	return db.bars[group]
end

function AB:Layout()
	if InCombatLockdown() then self.pending = true return end
	self.busy = true
	for _, panel in pairs(self.free or {}) do self:LayoutFreeBar(panel) end
	local console = HUI.modules.Console
	local exA, exB
	if console and console.ExtraBars then exA, exB = console:ExtraBars() end
	for _, e in ipairs(self.placed) do
		local btn, slot, parent = e.button, e.slot, e.parent
		local cfg = e.group and self:BarCfg(e.group) or {}
		-- Barra EX en una fila extra de CX-1: sus botones van a esas ranuras
		local side = e.group and ((e.group == exA and "A") or (e.group == exB and "B"))
		if side and e.index and console.extraSlots[side][e.index] then
			slot, parent = console.extraSlots[side][e.index], self.cxExtra
		end
		-- Barras 1 y 2: en CX-1 o en su panel propio (UBICACIÓN)
		if e.alt then
			-- CX-1 en ALAS (sin bancos): siempre en su panel
			if cfg.where == "PANEL" or (HUI.ConsoleThin and HUI:ConsoleThin()) then
				e.slot:Hide()
				slot, parent = e.alt, e.altParent
			else
				e.alt:Hide()
			end
		end
		local limit = cfg.buttons or cfg.count
		local visible = cfg.shown ~= false and (not limit or not e.index or e.index <= limit)
		e.want = visible
		if visible then
			if btn:GetParent() ~= parent then btn:SetParent(parent) end
			btn:ClearAllPoints()
			btn:SetScale(1)
			btn:SetSize(slot:GetWidth() - 2, slot:GetHeight() - 2)
			ScaleTexts(btn, slot:GetWidth() - 2)
			btn:SetPoint("CENTER", slot, "CENTER", 0, 0)
			-- Siempre por encima de su ranura (la ranura es opaca)
			btn:SetFrameLevel(slot:GetFrameLevel() + 2)
			-- Blizzard oculta los botones que pasan del "número de iconos" de su
			-- Modo Edición (p. ej. barra 2 con 9). Aquí manda HUB-1 > BARS: se
			-- vuelven a mostrar (fuera de combate; sin tocar sus datos → sin taint)
			if e.group and e.group:find("^bar%d") and not btn:IsShown() then btn:Show() end
			slot:Show()
		else
			-- Configuración > Bars: botón apartado (oculto) junto con su ranura
			if btn:GetParent() ~= hidden then btn:SetParent(hidden) end
			slot:Hide()
			if e.alt then e.alt:Hide() end
		end
	end
	self:LayoutStance()
	self:ApplyPanels()
	self.busy = false
	-- Repaso final: ningún botón que deba verse queda oculto
	for _, e in ipairs(self.placed) do
		if e.want and e.group and e.group:find("^bar%d") and not e.button:IsShown() then e.button:Show() end
	end
end

-- Paneles propios: ocultos o recortados según la configuración
function AB:ApplyPanels()
	if InCombatLockdown() then return end
	self:UpdateFreeVisibility()
	for _, key in ipairs({ "pet", "stance" }) do
		local panel = (key == "stance") and self.stance or self[key]
		if panel then
			local cfg = self:BarCfg(key)
			local g = panel.grid
			if g then
				local rows = math.max(1, math.min(cfg.count or g.rows, g.rows))
				panel:SetHeight(g.top + rows * (g.size + g.gap) - g.gap + g.pad)
			end
			if cfg.shown == false or (key == "pet" and self:PetHidden()) then
				UnregisterStateDriver(panel, "visibility")
				panel:Hide()
			elseif key == "pet" then
				if HUI.db.locked then RegisterStateDriver(panel, "visibility", PET_VISIBILITY) end
			else
				RegisterStateDriver(panel, "visibility", "[petbattle] hide; show")
			end
		end
	end
end

-- Barras de Blizzard vaciadas: siguen en el marco oculto y sus contenedores
-- de botones (vacíos) sin ratón
function AB:KeepBlizzHidden()
	if InCombatLockdown() then self.pendingHide = true return end
	self.pendingHide = false
	for _, bar in ipairs({ StanceBar, PetActionBar }) do
		if bar and bar:GetParent() ~= hidden then pcall(bar.SetParent, bar, hidden) end
	end
	for i = 1, 12 do
		local c = _G["StanceBarButtonContainer" .. i]
		if c and c.EnableMouse then pcall(c.EnableMouse, c, false) end
	end
end

function AB:QueueLayout()
	if self.queued then return end
	self.queued = true
	C_Timer.After(0, function()
		self.queued = false
		self:Layout()
	end)
end

-- alt / altParent: segunda ranura posible (barras 1 y 2: CX-1 o panel propio)
function AB:Adopt(btn, slot, parent, group, index, alt, altParent)
	local e = { button = btn, slot = slot, parent = parent, group = group, index = index,
		alt = alt, altParent = altParent }
	table.insert(self.placed, e)
	-- Barras 1 a 8: Blizzard oculta los botones VACÍOS (sin hechizo y sin
	-- cuadrícula) y los que pasan de su "número de iconos" del Modo Edición,
	-- cada vez que cambia un espacio. Aquí manda HUB-1 > BARS: si lo oculta y
	-- lo queremos visible, se vuelve a mostrar (en combate, al salir).
	if group and group:find("^bar%d") then
		local function Keep()
			if not e.want or btn:IsShown() then return end
			if InCombatLockdown() then AB.pending = true return end
			btn:Show()
		end
		hooksecurefunc(btn, "Hide", Keep)
		hooksecurefunc(btn, "SetShown", Keep)
	end
	-- Si Blizzard lo recoloca o lo reasigna (Edit Mode, vehículos...), volvemos
	hooksecurefunc(btn, "SetPoint", function() if not AB.busy then AB:QueueLayout() end end)
	hooksecurefunc(btn, "SetParent", function() if not AB.busy then AB:QueueLayout() end end)
end

---------------------------------------------------------------------------
-- STANCE: mini panel con las formas / posturas / auras
---------------------------------------------------------------------------
function AB:BuildStance()
	local panel = CreateFrame("Frame", "Enso_Stance", UIParent)
	panel:SetFrameStrata("LOW")
	HUI:CreateBackground(panel)
	HUI:CreateBorder(panel)
	local t = HUI:CreateText(panel, 8, C.dim, true)
	t:SetPoint("TOPLEFT", 6, -5)
	t:SetText("STANCE")
	local line = HUI:CreateLine(panel)
	line:SetPoint("LEFT", t, "RIGHT", 6, 0)
	self.stance, self.stanceText, self.stanceLine = panel, t, line

	self.stanceButtons = {}
	local holder = CreateFrame("Frame", nil, panel) -- los botones van por encima de las ranuras
	holder:SetAllPoints()
	for i = 1, (NUM_STANCE_SLOTS or 10) do
		local b = _G["StanceButton" .. i]
		if b then
			SkinButton(b, true)
			local slot = CreateFrame("Frame", nil, panel)
			slot:SetSize(STANCE_SIZE, STANCE_SIZE)
			slot:SetPoint("TOPLEFT", 6 + (i - 1) * (STANCE_SIZE + STANCE_GAP), -18)
			HUI:CreateBackground(slot, C.bgHi)
			HUI:CreateBorder(slot)
			self:Adopt(b, slot, holder, "stance", i)
			self.stanceButtons[i] = { button = b, slot = slot }
		end
	end

	local default = { "BOTTOM", "BOTTOM", -280, 176 } -- sobre la esquina izquierda de CX-1
	HUI:MakeMovable(panel, "stance", default, { mouseOnlyUnlocked = true, label = "STANCE" })
	RegisterStateDriver(panel, "visibility", "[petbattle] hide; show")
end

function AB:LayoutStance()
	if not self.stance then return end
	local n = GetNumShapeshiftForms and GetNumShapeshiftForms() or 0
	for i, e in ipairs(self.stanceButtons) do e.slot:SetShown(i <= n) end
	local w = math.max(1, n) * (STANCE_SIZE + STANCE_GAP) - STANCE_GAP + 12
	self.stance:SetSize(w, STANCE_SIZE + 24)
	self.stanceLine:SetWidth(math.max(1, w - self.stanceText:GetStringWidth() - 18))
	-- Sin posturas: invisible. Con posturas: la opacidad del perfil de diseño
	self.stance:SetAlpha(n > 0 and (self.stance.huiAlpha or 1) or (HUI.db.locked and 0 or 0.3))
end

---------------------------------------------------------------------------
-- Paneles con cuadrícula de botones (PT-1 PET)
-- def = { name, code, title, buttons = {nombres}, cols, size, gap, key,
--         default, visibility, small }
---------------------------------------------------------------------------
function AB:BuildGrid(def)
	local panel = CreateFrame("Frame", def.name, UIParent)
	panel:SetFrameStrata("LOW")
	HUI:CreateBackground(panel)
	HUI:CreateBorder(panel)
	HUI:CreateHeader(panel, def.code, def.title)

	local TOP, PADX = 22, 6
	local holder = CreateFrame("Frame", nil, panel) -- botones por encima de las ranuras
	holder:SetAllPoints()

	local n = #def.buttons
	local rows = math.ceil(n / def.cols)
	-- Ancho: el de la cuadrícula, o el de la cabecera si es mayor (botones centrados)
	local gridW = PADX * 2 + def.cols * (def.size + def.gap) - def.gap
	local width = math.max(gridW, HUI:HeaderWidth(panel))
	local x0 = PADX + math.floor((width - gridW) / 2)
	for i, name in ipairs(def.buttons) do
		local col, row = (i - 1) % def.cols, math.floor((i - 1) / def.cols)
		local slot = CreateFrame("Frame", nil, panel)
		slot:SetSize(def.size, def.size)
		slot:SetPoint("TOPLEFT", x0 + col * (def.size + def.gap), -(TOP + row * (def.size + def.gap)))
		HUI:CreateBackground(slot, C.bgHi)
		HUI:CreateBorder(slot)
		local b = _G[name]
		if b then
			SkinButton(b, def.small)
			-- En paneles verticales "count" son filas; en el de mascota, botones
			local index = (def.cols > 1 and #def.buttons > def.cols) and (row + 1) or i
			self:Adopt(b, slot, holder, def.key, index)
		end
	end

	panel:SetSize(width,
		TOP + rows * (def.size + def.gap) - def.gap + PADX)
	if def.cols > 1 and #def.buttons > def.cols then
		panel.grid = { top = TOP, size = def.size, gap = def.gap, pad = PADX, rows = rows }
	end
	HUI:MakeMovable(panel, def.key, def.default,
		{ mouseOnlyUnlocked = true, label = def.code .. "  ·  " .. def.title })
	RegisterStateDriver(panel, "visibility", def.visibility or "[petbattle] hide; show")
	return panel
end

-- En modo desbloqueado el panel de mascota se muestra siempre (para moverlo)

function AB:OnLockChanged(locked)
	if not self.pet or InCombatLockdown() then return end
	self:LayoutStance() -- STANCE vacío (clases sin posturas) vuelve a ocultarse
	self:UpdateFreeVisibility()
	if self:PetHidden() then
		UnregisterStateDriver(self.pet, "visibility")
		self.pet:Hide()
	elseif locked then
		RegisterStateDriver(self.pet, "visibility", PET_VISIBILITY)
	else
		UnregisterStateDriver(self.pet, "visibility")
		self.pet:Show()
	end
end

---------------------------------------------------------------------------
-- BARRAS LIBRES 3 a 8 (estilo EllesmereUI: cada barra con su panel y sus
-- ajustes en HUB-1 > BARS): botones, líneas, orientación, tamaño, espacio,
-- orden, cabecera, fondo, visibilidad, aparecer con el ratón, textos.
-- Antes: SX-1 = barras 4+5 y SX-2 = barras 6+7 en cuadrículas fijas.
-- Las barras 4 y 6 heredan la posición guardada de SX-1 y SX-2.
---------------------------------------------------------------------------
local FREE_BARS = {
	-- 1 y 2 viven en CX-1 (BANK A / BANK B) salvo que UBICACIÓN = PANEL PROPIO
	{ key = "bar1", n = 1, prefix = "ActionButton", layout = "bar1", console = true,
		default = { "BOTTOM", "BOTTOM", 0, 330 } },
	{ key = "bar2", n = 2, prefix = "MultiBarBottomLeftButton", layout = "bar2", console = true,
		default = { "BOTTOM", "BOTTOM", 0, 370 } },
	{ key = "bar3", n = 3, prefix = "MultiBarBottomRightButton", layout = "bar3",
		default = { "BOTTOM", "BOTTOM", 0, 250 } },
	{ key = "bar4", n = 4, prefix = "MultiBarRightButton", layout = "side",
		default = { "BOTTOMRIGHT", "BOTTOMRIGHT", -8, 110 } },
	{ key = "bar5", n = 5, prefix = "MultiBarLeftButton", layout = "bar5",
		default = { "BOTTOMRIGHT", "BOTTOMRIGHT", -58, 110 } },
	{ key = "bar6", n = 6, prefix = "MultiBar5Button", layout = "side2",
		default = { "BOTTOMRIGHT", "BOTTOMRIGHT", -108, 110 } },
	{ key = "bar7", n = 7, prefix = "MultiBar6Button", layout = "bar7",
		default = { "BOTTOMRIGHT", "BOTTOMRIGHT", -158, 110 } },
	{ key = "bar8", n = 8, prefix = "MultiBar7Button", layout = "bar8",
		default = { "BOTTOM", "BOTTOM", 0, 290 } },
}
AB.FREE_BARS = FREE_BARS

-- Valores por defecto de cada barra libre
local FREE_DEFAULTS = {
	shown = true, buttons = 12, lines = 1, orient = "V", size = 36, gap = 3, reverse = false,
	header = true, bg = true, vis = "ALWAYS", hideEmpty = false, mouseover = false,
	keybind = true, macro = false,
}
local FREE_OVERRIDES = {
	bar1 = { where = "CONSOLE", orient = "H", header = true },
	bar2 = { where = "CONSOLE", orient = "H", header = true },
	bar3 = { shown = false, orient = "H", header = true, hideEmpty = true },
	bar6 = { hideEmpty = true }, bar7 = { hideEmpty = true },
	bar8 = { orient = "H", header = true, hideEmpty = true },
}

function AB:FreeCfg(key)
	local cfg = self:BarCfg(key)
	if not cfg.huiInit then
		cfg.huiInit = true
		-- Ajustes antiguos de SX-1 (barras 4 y 5) y SX-2 (barras 6 y 7)
		local db = HUI.db.actionbars.bars
		local old = (key == "bar4" or key == "bar5") and db.side or (key == "bar6" or key == "bar7") and db.side2
			or key == "bar1" and db.bankA or key == "bar2" and db.bankB
		if old then
			if old.shown ~= nil then cfg.shown = old.shown end
			if old.count then cfg.buttons = old.count end
		end
	end
	-- Marcos con cabecera para todas (como los antiguos SX); una sola vez
	if not cfg.huiHead then cfg.huiHead = true cfg.header = true end
	for k, v in pairs(FREE_OVERRIDES[key] or {}) do if cfg[k] == nil then cfg[k] = v end end
	for k, v in pairs(FREE_DEFAULTS) do if cfg[k] == nil then cfg[k] = v end end
	return cfg
end

-- El plan del instalador (Modules/BarCensus.lua): qué barras, cómo y cuáles
-- quedan preparadas u ocultas. El sitio lo pone HUI:PlaceBars (Arrange.lua)
function AB:ApplyPlan(plan)
	for _, def in ipairs(FREE_BARS) do
		local cfg = self:FreeCfg(def.key)
		for k, v in pairs(plan.bars[def.key] or {}) do cfg[k] = v end
		-- donde las tenía: el mismo tamaño físico de botón, sea cual sea la escala
		local r, f = plan.rects[def.key], HUI.movables[def.layout]
		if r and r.btn then
			local size = r.btn * UIParent:GetHeight() / (f and HUI.RelScale(f) or 1)
			cfg.size = math.max(20, math.min(60, math.floor(size + 0.5)))
		end
	end
	self:ApplyFree()
end

local PAD, HEAD = 6, 22

function AB:BuildFreeBar(def)
	local panel = CreateFrame("Frame", "Enso_Bar" .. def.n, UIParent)
	panel:SetFrameStrata("LOW")
	panel:SetSize(80, 80)
	-- 1 y 2: barras principales (AB-1/AB-2). 3 a 8: barras extra EX-1 … EX-6
	local code, title
	if def.console then code, title = "AB-" .. def.n, "BAR " .. def.n
	else code, title = "EX-" .. (def.n - 2), "EXTRA" end
	def.code = code
	HUI:RegisterSection(panel, code, title)
	-- Fondo y cabecera en marcos propios (se pueden apagar por separado)
	local chrome = CreateFrame("Frame", nil, panel)
	chrome:SetAllPoints()
	chrome:SetFrameLevel(panel:GetFrameLevel())
	HUI:CreateBackground(chrome)
	HUI:CreateBorder(chrome)
	local head = CreateFrame("Frame", nil, panel)
	head:SetAllPoints()
	HUI:CreateHeader(head, code, title)
	local holder = CreateFrame("Frame", nil, panel) -- botones por encima de las ranuras
	holder:SetAllPoints()
	holder:SetFrameLevel(panel:GetFrameLevel() + 4)

	panel.def, panel.chrome, panel.head, panel.slots, panel.buttons = def, chrome, head, {}, {}
	panel.holder = holder
	for i = 1, 12 do
		local slot = CreateFrame("Frame", nil, panel)
		slot:SetFrameLevel(panel:GetFrameLevel() + 1)
		HUI:SlotBack(slot) -- sin marco (como CX-1)
		panel.slots[i] = slot
		local b = _G[def.prefix .. i]
		if b then
			SkinButton(b)
			-- Las de CX-1 se adoptan en Build con las dos ranuras
			if not def.console then self:Adopt(b, slot, holder, def.key, i) end
			panel.buttons[i] = b
		end
	end

	-- Aparecer con el ratón: el panel se desvanece cuando no está debajo
	-- (también con un hechizo en el cursor, para poder soltarlo)
	local elapsed = 0
	panel:SetScript("OnUpdate", function(self, dt)
		elapsed = elapsed + dt
		if elapsed < 0.1 then return end
		elapsed = 0
		local cfg = AB:FreeCfg(def.key)
		local fade = 1
		if cfg.mouseover and HUI.db.locked and not self:IsMouseOver() and not GetCursorInfo() then fade = 0 end
		local a = (self.huiAlpha or 1) * fade
		if math.abs(self:GetAlpha() - a) > 0.01 then self:SetAlpha(a) end
	end)

	HUI:MakeMovable(panel, def.layout, def.default, { mouseOnlyUnlocked = true, label = code .. "  ·  " .. title })
	-- MINIMAL: solo los botones, sin fondo ni cabecera (el nombre lo pone MOVE UI)
	if HUI.isMinimal then
		chrome:SetAlpha(0)
		head:SetAlpha(0)
	end
	-- Al reaparecer (p. ej. tras "ocultar si está vacía"), revisar sus botones
	panel:HookScript("OnShow", function() if not InCombatLockdown() then AB:QueueLayout() end end)
	self.free[def.key] = panel
	return panel
end

-- Medidas y posiciones de las ranuras según la configuración
function AB:LayoutFreeBar(panel)
	local cfg = self:FreeCfg(panel.def.key)
	local n = math.max(1, math.min(12, cfg.buttons or 12))
	local lines = math.max(1, math.min(n, cfg.lines or 1))
	local per = math.ceil(n / lines)
	local size, gap = cfg.size or 36, cfg.gap or 3
	local vertical = cfg.orient == "V"
	local cols, rows = vertical and lines or per, vertical and per or lines
	local top = (cfg.header and not HUI.isMinimal) and HEAD or PAD
	local gridW = PAD * 2 + cols * (size + gap) - gap
	-- La cabecera se adapta: completa (● EX-1 // EXTRA) si el panel puede
	-- ensancharse un poco para ella; si la barra es muy angosta, solo el código.
	local w = gridW
	local hd = panel.head.header
	if cfg.header and hd then
		local full = HUI:HeaderWidth(panel.head)
		local short = math.ceil(8 + 5 + 6 + hd.code:GetStringWidth() + 16)
		local compact = gridW + 40 < full
		hd.title:SetShown(not compact)
		if hd.sep then hd.sep:SetShown(not compact) end
		w = math.max(gridW, compact and short or full)
	end
	local x0 = PAD + math.floor((w - gridW) / 2)
	for i, slot in ipairs(panel.slots) do
		if i <= n then
			local k = cfg.reverse and (n - i) or (i - 1)
			local c, r
			if vertical then c, r = math.floor(k / per), k % per else c, r = k % per, math.floor(k / per) end
			slot:SetSize(size, size)
			slot:ClearAllPoints()
			slot:SetPoint("TOPLEFT", panel, "TOPLEFT", x0 + c * (size + gap), -(top + r * (size + gap)))
		end
	end
	panel:SetSize(w, top + rows * (size + gap) - gap + PAD)
	panel.chrome:SetShown(cfg.bg)
	panel.head:SetShown(cfg.header)
	-- Textos de los botones: tecla y nombre de macro
	for _, b in pairs(panel.buttons) do
		local hk, macro = Region(b, "HotKey"), Region(b, "Name")
		if hk then
			hk.huiKeyOff = not cfg.keybind
			KeyAlpha(hk)
		end
		if macro then macro:SetAlpha(cfg.macro and 1 or 0) end
	end
end

-- ¿Tiene algo puesto? (fuera de combate: botones protegidos)
local function BarUsed(panel)
	for _, b in pairs(panel.buttons) do
		if b.HasAction and b:HasAction() then return true end
	end
end

local VIS = {
	ALWAYS = "[petbattle] hide; show",
	COMBAT = "[petbattle] hide; [combat] show; hide",
	NOCOMBAT = "[petbattle] hide; [combat] hide; show",
}

function AB:UpdateFreeVisibility()
	if InCombatLockdown() then return end
	for _, panel in pairs(self.free or {}) do
		local cfg = self:FreeCfg(panel.def.key)
		local show = cfg.shown ~= false
		if panel.def.console and cfg.where ~= "PANEL" and not (HUI.ConsoleThin and HUI:ConsoleThin()) then show = false end -- está en CX-1
		local console = HUI.modules.Console
		if console and console.IsExtra and console:IsExtra(panel.def.key) then show = false end -- fila extra de CX-1
		-- Vacía y con "ocultar si está vacía": fuera (en modo edición, siempre)
		if show and cfg.hideEmpty and HUI.db.locked and not BarUsed(panel) then show = false end
		if show then
			RegisterStateDriver(panel, "visibility", HUI.db.locked and (VIS[cfg.vis] or VIS.ALWAYS) or VIS.ALWAYS)
		else
			UnregisterStateDriver(panel, "visibility")
			panel:Hide()
		end
	end
end

-- Aplicar una barra (o todas) desde HUB-1
function AB:ApplyFree()
	if InCombatLockdown() then self.pending = true return end
	self:Layout()
end

function AB:BuildPet()
	local list = {}
	for i = 1, (NUM_PET_ACTION_SLOTS or 10) do table.insert(list, "PetActionButton" .. i) end
	self.pet = self:BuildGrid({
		name = "Enso_Pet", code = "PT-1", title = "PET", buttons = list,
		cols = #list, size = 24, gap = 4, key = "pet", small = true,
		default = { "BOTTOMRIGHT", "BOTTOM", 321, 176 }, -- sobre la esquina derecha de CX-1
		-- Solo con mascota (y no en vehículos ni duelos de mascotas)
		visibility = PET_VISIBILITY,
	})
end

---------------------------------------------------------------------------
-- Indicador de página
---------------------------------------------------------------------------
function AB:UpdatePage()
	local console = HUI.modules.Console
	if not console.pageLeds then return end
	local page = (C_ActionBar and C_ActionBar.GetActionBarPage and C_ActionBar.GetActionBarPage()) or 1
	for i, led in pairs(console.pageLeds) do led:SetState(i == page and "on" or "off") end
	console.pageNum:SetFormattedText("%02d", page)
end

---------------------------------------------------------------------------
-- Modo Edición de Blizzard: "número de iconos" a 12 en las barras 1 a 8.
-- Blizzard no acepta hechizos en los botones que pasan de ese número aunque
-- estén en nuestros paneles, y no se puede cambiar a mano (sus barras están
-- ocultas). Escribir numButtonsShowable provocaría taint; en cambio se edita
-- la disposición guardada con C_EditMode.SaveLayouts y Blizzard la aplica con
-- su propio código al recargar. Cuántos se ven lo decide HUB-1 > BARS.
---------------------------------------------------------------------------
local EDIT_BARS = { "MainActionBar", "MainMenuBar", "MultiBarBottomLeft", "MultiBarBottomRight",
	"MultiBarRight", "MultiBarLeft", "MultiBar5", "MultiBar6", "MultiBar7" }

function AB:SyncEditModeIcons()
	if InCombatLockdown() or not (C_EditMode and C_EditMode.GetLayouts and C_EditMode.SaveLayouts) then return end
	if EditModeManagerFrame and EditModeManagerFrame:IsShown() then return end -- no pisar una edición abierta
	local E = Enum or {}
	local NUM = E.EditModeActionBarSetting and E.EditModeActionBarSetting.NumIcons
	local SYS = E.EditModeSystem and E.EditModeSystem.ActionBar
	local presetMgr = EditModePresetLayoutManager
	if not (NUM and SYS and presetMgr and presetMgr.GetCopyOfPresetLayouts) then return end

	local want = {}
	for _, name in ipairs(EDIT_BARS) do
		local bar = _G[name]
		if bar and bar.system == SYS and bar.systemIndex then want[bar.systemIndex] = true end
	end
	local info = C_EditMode.GetLayouts()
	local presets = presetMgr:GetCopyOfPresetLayouts()
	if not (info and info.layouts and info.activeLayout and presets) then return end
	-- activeLayout cuenta primero las predefinidas (Moderna, Clásica)
	local layout = info.layouts[info.activeLayout - #presets]
	if not layout then return "PRESET" end

	-- el diseño propio de la persona se mira, pero no se escribe nunca
	local own = not HUI.IsHUILayout(layout.layoutName)
	local changed = false
	for _, sys in ipairs(layout.systems or {}) do
		if sys.system == SYS and want[sys.systemIndex] then
			for _, st in ipairs(sys.settings or {}) do
				if st.setting == NUM and (st.value or 12) < 12 then
					if own then return "OWN" end
					st.value = 12
					changed = true
				end
			end
		end
	end
	if not changed then return end
	-- SaveLayouts reemplaza TODO el juego de disposiciones: predefinidas + guardadas
	local payload = { activeLayout = info.activeLayout, layouts = presets }
	for _, l in ipairs(info.layouts) do table.insert(payload.layouts, l) end
	C_EditMode.SaveLayouts(payload)
	return "SAVED"
end

---------------------------------------------------------------------------
-- VIGILANTE (temporal, 2026-12-27): al pasar el ratón por un botón o abrir los
-- talentos, Blizzard repasa la barra entera; si uno de los datos que lee lo
-- escribió código de un addon, en combate el juego lo bloquea («MultiBar...:
-- SetShown»). Anota en db.taint qué dato se contaminó primero, de quién es la
-- marca y los últimos eventos. Solo mira: no escribe nada en sus marcos.
---------------------------------------------------------------------------
local TW = {}
AB.TaintWatch = TW
local TW_FIELDS = { "numButtonsShowable", "noSpacers", "showAllButtons", "actionButtons", "shownButtonContainers",
	"UpdateShownButtons", "UpdateDividers", "UpdateAction", "HasAction", "GetShowGrid", "CalculateAction",
	"SetShown", "NewActionTexture", "action", "bar", "index", "container", "buttonType" }
local TW_SESSIONS, TW_EVENTS, TW_FOUND = 4, 12, 40

-- targets = { { nombre, marco }, ... }
function TW:Start(targets)
	HUI.db.taint = HUI.db.taint or {}
	self.session = { start = date("%Y-%m-%d %H:%M:%S"), found = {} }
	table.insert(HUI.db.taint, 1, self.session)
	while #HUI.db.taint > TW_SESSIONS do table.remove(HUI.db.taint) end
	self.targets, self.seen, self.recent = targets, {}, {}
end

function TW:Note(text)
	if not self.recent then return end
	table.insert(self.recent, 1, string.format("%.1f %s", GetTime(), text))
	self.recent[TW_EVENTS + 1] = nil
end

function TW:Check()
	local found = self.session and self.session.found
	if not found or not issecurevariable or #found >= TW_FOUND then return end
	for _, t in ipairs(self.targets) do
		for _, k in ipairs(TW_FIELDS) do
			local what = t[1] .. "." .. k
			if not self.seen[what] then
				local ok, by = issecurevariable(t[2], k)
				if not ok and #found < TW_FOUND then
					self.seen[what] = true
					found[#found + 1] = { what = what, by = tostring(by), at = string.format("%.1f", GetTime()),
						combat = InCombatLockdown() and true or false, events = table.concat(self.recent, " < ") }
				end
			end
		end
	end
end

function TW:Enable()
	if not issecurevariable then return end
	local targets = {}
	for _, prefix in ipairs({ "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton", "MultiBarRightButton" }) do
		for _, i in ipairs({ 1, 12 }) do
			local b = _G[prefix .. i]
			if b then
				targets[#targets + 1] = { prefix .. i, b }
				if i == 1 and b.bar then targets[#targets + 1] = { prefix .. " (barra)", b.bar } end
			end
		end
	end
	self:Start(targets)
	self:Note("antes de montar las barras")
	self:Check()
	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "PLAYER_LEVEL_UP", "PLAYER_LEVEL_CHANGED", "PLAYER_SPECIALIZATION_CHANGED", "SPELLS_CHANGED",
		"EDIT_MODE_LAYOUTS_UPDATED", "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR",
		"ACTIONBAR_SHOWGRID", "ACTIONBAR_HIDEGRID", "CVAR_UPDATE", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
		"PLAYER_ENTERING_WORLD", "PET_UI_UPDATE", "ADDON_ACTION_BLOCKED")
	local blocked = 0
	ev:SetScript("OnEvent", function(_, event, a1)
		if event == "ADDON_ACTION_BLOCKED" then
			blocked = blocked + 1
			TW.session.blocked = blocked
			if blocked > 1 then return end -- (llegan a ráfagas)
			TW.session.firstBlock = string.format("%.1f %s", GetTime(), tostring(a1))
		end
		local detail = (event == "CVAR_UPDATE" or event == "ACTIONBAR_SLOT_CHANGED" or event == "ADDON_ACTION_BLOCKED") and a1
		TW:Note(detail and (event .. ":" .. tostring(detail)) or event)
		TW:Check()
	end)
	C_Timer.NewTicker(1, function() TW:Check() end)
end

---------------------------------------------------------------------------
-- Construcción
---------------------------------------------------------------------------
function AB:Build()
	TW:Enable()
	local console = HUI.modules.Console
	self.placed = {}

	-- Contenedores por banco (hijos del panel de la consola)
	local bankA = CreateFrame("Frame", nil, console.panel)
	bankA:SetAllPoints(console.panel)
	local bankB = CreateFrame("Frame", nil, console.panel)
	bankB:SetAllPoints(console.panel)
	-- 3.ª fila de CX-1 (una barra EX prestada, diseño A / B)
	self.cxExtra = CreateFrame("Frame", nil, console.panel)
	self.cxExtra:SetAllPoints(console.panel)

	self.free = {}
	for _, def in ipairs(FREE_BARS) do self:BuildFreeBar(def) end
	local f1, f2 = self.free.bar1, self.free.bar2
	for i = 1, 12 do
		local a = _G["ActionButton" .. i]
		if a then
			SkinButton(a)
			self:Adopt(a, console.bankSlots[2][i], bankA, "bar1", i, f1.slots[i], f1.holder)
		end
		local b = _G["MultiBarBottomLeftButton" .. i]
		if b then
			SkinButton(b)
			self:Adopt(b, console.bankSlots[1][i], bankB, "bar2", i, f2.slots[i], f2.holder)
		end
	end

	self:BuildStance()
	self:BuildPet()

	-- Si Blizzard vuelve a aplicar su número de iconos, recolocar (y mostrar)
	for _, bar in ipairs({ MainActionBar, MainMenuBar, MultiBarBottomLeft, MultiBarBottomRight,
		MultiBarRight, MultiBarLeft, MultiBar5, MultiBar6, MultiBar7 }) do
		if bar and bar.UpdateShownButtons then
			hooksecurefunc(bar, "UpdateShownButtons", function() if not AB.busy then AB:QueueLayout() end end)
		end
	end

	-- Las barras originales quedan vacías: fuera (su arte, grifos, etc.)
	for _, bar in ipairs({ MainActionBar, MainMenuBar, MultiBarBottomLeft, MultiBarBottomRight, StanceBar,
		MultiBarRight, MultiBarLeft, PetActionBar, MultiBar5, MultiBar6, MultiBar7 }) do
		if bar then bar:SetParent(hidden) end
	end
	-- 2026-12-19: al activar otro layout del Edit Mode Blizzard volvía a sacar
	-- la StanceBar (estrato MEDIUM) y sus StanceBarButtonContainerN, vacíos
	-- pero con ratón, tapaban las teclas de CX-1 (solo respondían en un punto)
	if StanceBar then
		hooksecurefunc(StanceBar, "SetParent", function(_, p)
			if p ~= hidden then C_Timer.After(0, function() AB:KeepBlizzHidden() end) end
		end)
		StanceBar:HookScript("OnShow", function() C_Timer.After(0, function() AB:KeepBlizzHidden() end) end)
	end
	self:KeepBlizzHidden()
	-- Barras de experiencia/reputación de Blizzard (ya tenemos la nuestra)
	-- El Edit Mode llama a métodos de su PADRE (contenedor → GetParent():
	-- CheckForLayoutChange): se ocultan sin moverlas (invisibles y sin ratón)
	-- en vez de pasarlas al marco oculto. Antes solo en Forever; en Retail
	-- daba «StatusTrackingManager.lua:239: attempt to call a nil value».
	for _, f in ipairs({ MainStatusTrackingBarContainer, SecondaryStatusTrackingBarContainer, StatusTrackingBarManager }) do
		if type(f) == "table" and f.SetParent then HUI:HideInPlace(f) end
	end

	self:Layout()
	self:UpdatePage()
	TW:Note("barras montadas")
	TW:Check()

	-- Una vez por sesión, con el Modo Edición ya cargado
	C_Timer.After(3, function()
		if HUI.db.installPending then return end -- (lo hace el instalador, Setup.lua: CheckBars)
		local ok, res = pcall(AB.SyncEditModeIcons, AB)
		if not ok then return end
		if res == "SAVED" then
			HUI:Print(L["Barras: el Modo Edición de Blizzard limitaba los iconos. Ya quedó en 12; haz /reload para poder poner hechizos en todos los botones."])
		elseif res == "PRESET" and not AB.presetWarned then
			AB.presetWarned = true
			HUI:Print(L["Barras: usas una disposición predefinida del Modo Edición; si una barra no acepta hechizos en sus últimos botones, crea una disposición propia en el Modo Edición."])
		elseif res == "OWN" and not AB.ownWarned then
			AB.ownWarned = true
			HUI:Print(L["Barras: tu diseño del Modo Edición muestra menos de 12 iconos en alguna barra. Si un botón no acepta hechizos, súbelos a 12 en el Modo Edición."])
		end
	end)

	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "PLAYER_REGEN_ENABLED", "ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR",
		"UPDATE_SHAPESHIFT_FORMS", "PLAYER_ENTERING_WORLD", "ACTIONBAR_SLOT_CHANGED", "EDIT_MODE_LAYOUTS_UPDATED")
	ev:SetScript("OnEvent", function(_, event)
		if event == "EDIT_MODE_LAYOUTS_UPDATED" then
			C_Timer.After(0.2, function() AB:KeepBlizzHidden() end)
			return
		end
		if event == "ACTIONBAR_SLOT_CHANGED" then
			AB:UpdateFreeVisibility()
			return
		end
		if event == "PLAYER_REGEN_ENABLED" then
			if AB.pending then AB.pending = false AB:Layout() end
			if AB.pendingHide then AB:KeepBlizzHidden() end
			AB:UpdateFreeVisibility()
		elseif event == "UPDATE_SHAPESHIFT_FORMS" or event == "PLAYER_ENTERING_WORLD" then
			AB:Layout()
			AB:KeepBlizzHidden()
		end
		AB:UpdatePage()
	end)
end

-- /enso debug: guarda el estado real de algunos botones en EnsoDB.debug
-- (se escribe en disco al hacer /reload, así se puede revisar fuera del juego)
local function DescribeButton(b)
	if not b then return "nil" end
	local icon = b.icon
	local slotLevel = nil
	for _, e in ipairs(AB.placed or {}) do if e.button == b then slotLevel = e.slot:GetFrameLevel() end end
	return {
		shown = b:IsShown(), visible = b:IsVisible(), level = b:GetFrameLevel(), slotLevel = slotLevel,
		parent = b:GetParent() and b:GetParent():GetName() or tostring(b:GetParent()),
		w = b:GetWidth(), h = b:GetHeight(),
		icon = icon and {
			texture = tostring(icon:GetTexture()), alpha = icon:GetAlpha(), shown = icon:IsShown(),
			layer = (select(1, icon:GetDrawLayer())), w = icon:GetWidth(), h = icon:GetHeight(),
			masks = icon:GetNumMaskTextures(),
		} or L["sin icono"],
	}
end

-- Estado de los botones de las barras 1 a 8 (cuántos se ven, cuáles no y por qué)
function AB:DebugBars()
	local out = {}
	for _, def in ipairs(FREE_BARS) do
		local cfg = self:FreeCfg(def.key)
		local first = _G[def.prefix .. 1]
		local bar = first and first.bar
		local info = { want = cfg.buttons, where = cfg.where, blizzShowable = bar and bar.numButtonsShowable, missing = {} }
		local shown = 0
		for i = 1, 12 do
			local b = _G[def.prefix .. i]
			if b and b:IsShown() then shown = shown + 1
			elseif b then
				info.missing[#info.missing + 1] = string.format("%d: action=%s grid=%s statehidden=%s parent=%s",
					i, tostring(b.HasAction and b:HasAction()), tostring(b.GetShowGrid and b:GetShowGrid()),
					tostring(b:GetAttribute("statehidden")), tostring(b:GetParent() and b:GetParent():GetName()))
			end
		end
		info.shown = shown
		out[def.key] = info
	end
	return out
end

HUI:RegisterCommand("debug", L["guardar diagnóstico de botones (luego /reload)"], function()
	HUI.db.debug = {
		time = date("%H:%M:%S"),
		forms = GetNumShapeshiftForms and GetNumShapeshiftForms(),
		stance1 = DescribeButton(_G.StanceButton1),
		stance2 = DescribeButton(_G.StanceButton2),
		action1 = DescribeButton(_G.ActionButton1),
		bars = AB:DebugBars(),
		cooldownError = HUI.modules.Cooldowns and HUI.modules.Cooldowns.lastError,
	}
	HUI:Print(L["Diagnóstico guardado. Haz /reload para escribirlo en disco."])
end)

function AB:Enable()
	local console = HUI.modules.Console
	if console and console.panel then
		self:Build()
	elseif console then
		-- La consola se construirá al salir de combate: nos enganchamos
		console.OnBuilt = function() AB:Build() end
	end
end

---------------------------------------------------------------------------
-- Migración: barra 3 de Blizzard (MultiBarBottomRight · espacios 49-60 ·
-- atajos MULTIACTIONBAR2BUTTONn) → BANK B (barra 2, MultiBarBottomLeft ·
-- espacios 61-72 · MULTIACTIONBAR1BUTTONn).
--   · hechizos: se INTERCAMBIAN (nada se pierde); si el espacio de la barra 3
--     está vacío, el de BANK B no se toca
--   · teclas: todas las de la barra 3 pasan al botón equivalente de BANK B
-- Teclas y acciones son por personaje (servidor): una vez en cada uno.
---------------------------------------------------------------------------
local BAR3_FIRST, BANKB_FIRST = 49, 61

function AB:MigrateBar3()
	if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
	ClearCursor()
	local moved, keys = 0, 0
	for i = 1, 12 do
		local src, dst = BAR3_FIRST + i - 1, BANKB_FIRST + i - 1
		if HasAction(src) then
			PickupAction(src)
			PlaceAction(dst)             -- lo que hubiera en BANK B queda en el cursor...
			if GetCursorInfo() then PlaceAction(src) end -- ...y vuelve a la barra 3
			ClearCursor()
			moved = moved + 1
		end
		local from, to = "MULTIACTIONBAR2BUTTON" .. i, "MULTIACTIONBAR1BUTTON" .. i
		for _, key in ipairs({ GetBindingKey(from) }) do
			if SetBinding(key, to) then keys = keys + 1 end
		end
	end
	SaveBindings(GetCurrentBindingSet())
	HUI.char.bar3Migrated = true
	HUI:Sound("done")
	HUI:Print(string.format(L["Barra 3 → BANK B: %d hechizos y %d teclas movidos."], moved, keys))
end

StaticPopupDialogs.ENSO_MIGRATE_BAR3 = {
	text = L["|cff3fd0e0Enso|r\n\n¿Pasar tu |cffffffffbarra 3|r (hechizos y teclas) a |cffffffffBANK B|r de la consola?\n\nLos hechizos se intercambian: nada se pierde."],
	button1 = YES,
	button2 = NO,
	OnAccept = function() AB:MigrateBar3() end,
	OnCancel = function() HUI.char.bar3Migrated = true end,
	timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

HUI:RegisterCommand("bar3", L["pasar la barra 3 (hechizos y teclas) a BANK B"], function()
	StaticPopup_Show("ENSO_MIGRATE_BAR3")
end)

-- (PA-1 · menú de mascota: quitado el 2026-12-12; en Forever lo hace CL-1)

-- Tecla cuadrada con icono (TM-1 la usa; venía de PA-1)
local function SkinKey(b, size)
	b:SetSize(size, size)
	HUI:CreateBackground(b, C.bgHi)
	HUI:CreateBorder(b)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetPoint("TOPLEFT", 1, -1)
	b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(C.ink[1], C.ink[2], C.ink[3], 0.14)
end

---------------------------------------------------------------------------
-- TM-1 · MARCAS: marcar al objetivo con un clic (tanque)
--
--  ● TM-1 MARCAS
--  [☠][✕][■][☾][▲][◆][●][★][CLR]
--
--  · clic izquierdo: pone la marca a tu objetivo (si ya la tiene, la quita)
--  · clic derecho: marca de suelo del mismo color (donde exista)
--  · CLR: izquierdo quita la marca del objetivo, derecho todas las de suelo
-- Botones SEGUROS (acciones "raidtarget" / "worldmarker"): valen en combate.
-- Solo se ve en grupo o dentro de una mazmorra / banda (y en modo mover).
---------------------------------------------------------------------------
local TM = HUI:NewModule("Markers")

local TM_KEY, TM_GAP = 28, 3
-- Orden de tanque: calavera primero
local TM_ORDER = { 8, 7, 6, 5, 4, 3, 2, 1 }
-- Marca de objetivo → marca de suelo del mismo color
local TM_WORLD = { [1] = 5, [2] = 6, [3] = 3, [4] = 2, [5] = 7, [6] = 1, [7] = 4, [8] = 8 }
local TM_NAMES = { L["Estrella"], L["Círculo"], L["Rombo"], L["Triángulo"], L["Luna"], L["Cuadrado"], L["Cruz"], L["Calavera"] }
local IsSecretTM = issecretvalue or function() return false end

local function TMTip(b)
	GameTooltip:SetOwner(b, "ANCHOR_TOP")
	if b.marker then
		GameTooltip:AddLine(TM_NAMES[b.marker], 1, 1, 1)
		GameTooltip:AddLine(L["Clic: marcar tu objetivo (otra vez: quitar)"], 0.8, 0.8, 0.8)
		if b.world then GameTooltip:AddLine(L["Clic derecho: marca de suelo"], 0.8, 0.8, 0.8) end
	else
		GameTooltip:AddLine(L["Quitar marcas"], 1, 1, 1)
		GameTooltip:AddLine(L["Clic: quitar la marca de tu objetivo"], 0.8, 0.8, 0.8)
		if b.world then GameTooltip:AddLine(L["Clic derecho: quitar las marcas de suelo"], 0.8, 0.8, 0.8) end
	end
	GameTooltip:Show()
end

function TM:Build()
	local n = #TM_ORDER + 1
	local w = n * TM_KEY + (n - 1) * TM_GAP + 12
	local p = HUI:CreatePanel("Enso_Markers", UIParent, { code = "TM-1", title = L["MARCAS"], width = w, height = TM_KEY + 30 })
	p:SetFrameStrata("MEDIUM")
	self.panel = p
	local world = PlaceRaidMarker ~= nil
	self.keys = {}
	for i = 1, n do
		local m = TM_ORDER[i]
		local b = CreateFrame("Button", "Enso_MarkerKey" .. i, p, "SecureActionButtonTemplate")
		SkinKey(b, TM_KEY)
		b:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", 6 + (i - 1) * (TM_KEY + TM_GAP), 6)
		b:RegisterForClicks("AnyUp")
		b:SetAttribute("useOnKeyDown", false)
		b:SetAttribute("unit", "target")
		b:SetAttribute("type1", "raidtarget")
		b.marker, b.world = m, world
		if m then
			b:SetAttribute("action1", "toggle")
			b:SetAttribute("marker1", m)
			b.icon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_" .. m)
			b.icon:SetTexCoord(0, 1, 0, 1)
			if world then
				b:SetAttribute("type2", "worldmarker")
				b:SetAttribute("action2", "toggle")
				b:SetAttribute("marker2", TM_WORLD[m])
			end
		else
			b:SetAttribute("action1", "clear")
			b.icon:SetTexture(nil)
			local t = HUI:CreateText(b, 8, C.text, true)
			t:SetPoint("CENTER")
			t:SetText("CLR")
			if world then
				b:SetAttribute("type2", "worldmarker")
				b:SetAttribute("action2", "clear")
			end
		end
		-- Marca que lleva ahora tu objetivo: borde en el acento
		b.on = b:CreateTexture(nil, "OVERLAY")
		b.on:SetPoint("BOTTOMLEFT", 1, 1)
		b.on:SetPoint("BOTTOMRIGHT", -1, 1)
		b.on:SetHeight(2)
		b.on:SetColorTexture(C.accent[1], C.accent[2], C.accent[3], 1)
		b.on:Hide()
		b:SetScript("OnEnter", TMTip)
		b:SetScript("OnLeave", GameTooltip_Hide)
		b:HookScript("PostClick", function() C_Timer.After(0.1, function() TM:UpdateActive() end) end)
		self.keys[i] = b
	end
	HUI:MakeMovable(p, "markers", { "BOTTOM", "BOTTOM", 420, 260 }, { label = "TM-1  ·  " .. L["MARCAS"] })
end

function TM:UpdateActive()
	local idx = GetRaidTargetIndex and UnitExists("target") and GetRaidTargetIndex("target")
	if IsSecretTM(idx) then idx = nil end
	for _, b in ipairs(self.keys or {}) do
		b.on:SetShown(b.marker ~= nil and b.marker == idx)
	end
end

-- Grupo (estado seguro: vale en combate) o dentro de mazmorra / banda
function TM:ApplyVisibility()
	if not self.panel then return end
	if InCombatLockdown() then self.pending = true return end
	self.pending = false
	local inInst, t = IsInInstance()
	local drv = "[petbattle] hide; [group] show; hide"
	if not HUI.db.locked or (inInst and (t == "party" or t == "raid")) then drv = "[petbattle] hide; show" end
	RegisterStateDriver(self.panel, "visibility", drv)
end

function TM:OnLockChanged() self:ApplyVisibility() end

function TM:Enable()
	if InCombatLockdown() then
		local f = CreateFrame("Frame")
		f:RegisterEvent("PLAYER_REGEN_ENABLED")
		f:SetScript("OnEvent", function(s) s:UnregisterAllEvents() TM:Enable() end)
		return
	end
	self:Build()
	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_REGEN_ENABLED",
		"RAID_TARGET_UPDATE", "PLAYER_TARGET_CHANGED", "GROUP_ROSTER_UPDATE")
	ev:SetScript("OnEvent", function(_, event)
		if event == "RAID_TARGET_UPDATE" or event == "PLAYER_TARGET_CHANGED" then
			return TM:UpdateActive()
		end
		if event ~= "PLAYER_REGEN_ENABLED" or TM.pending then TM:ApplyVisibility() end
		TM:UpdateActive()
	end)
	self:ApplyVisibility()
	self:UpdateActive()
end

---------------------------------------------------------------------------
-- RS-1 · Resalte de habilidades reactivas (solo Forever, 2026-12-12)
--
-- En vanilla, Revenge, Overpower, Execute, Riposte, Counterattack, Mongoose
-- Bite y Hammer of Wrath solo se pueden usar en un momento concreto (tras
-- bloquear/esquivar/desviar o con el objetivo bajo el 20 %). Blizzard solo
-- les quita el gris; aquí se resalta el botón mientras dure la ventana
-- (y la habilidad no esté en reutilización). Sin brillos:
--   TÁCTICO  marco ámbar de 2 px que parpadea
--   ALEGRE   aro redondeado amarillo que late (crece y vuelve)
--   ESTELAR  cuatro esquinas cian que se cierran sobre el botón
-- Sobre los botones REALES de Blizzard (todas las barras). db.reactive.
---------------------------------------------------------------------------
local RS = HUI:NewModule("Reactive")

-- Las de serie, por clase. Solo habilidades que Blizzard deja en gris hasta
-- que pasa algo (una de siempre brillaría todo el rato). Se comparan por
-- NOMBRE, así sirven todos los rangos. Forever trae algunas de SoD con ids
-- propios (Victory Rush 402927). Las demás reactivas de Forever se buscan
-- solas en el libro de hechizos (RS:Detect) y el jugador puede añadir o
-- apagar las que quiera (HUB-1 > BARS > RS-1). db.reactive = { enabled,
-- off = { [nombre] = true }, extra = { [spellID] = true } }
local REACTIVE_BY_CLASS = {
	WARRIOR = { 6572, 7384, 5308, 402927 }, -- Revenge, Overpower, Execute, Victory Rush
	PALADIN = { 24275 },                    -- Hammer of Wrath
	HUNTER  = { 1495, 19306 },              -- Mongoose Bite, Counterattack
	ROGUE   = { 14251 },                    -- Riposte
}
-- Lectura de descripciones (enUS): frase con alguna de YES y ninguna de NO
local DETECT_YES = { "only usable", "only useable", "usable only", "useable only", "can only be used",
	"usable after", "useable after", "becomes active after", "becomes usable", "killing blow",
	"after you kill", "after killing" }
local DETECT_NO = { "stance", " form", "stealth", "combat", "outdoors", "indoors", "mount", "pet",
	"dead", "corpse", "battleground", "arena", "resting", "yourself", "party", "raid", "swimming",
	"underwater", "flying" }
local BUTTON_SETS = { "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton",
	"MultiBarRightButton", "MultiBarLeftButton", "MultiBar5Button", "MultiBar6Button", "MultiBar7Button" }
local IsSecretRS = issecretvalue or function() return false end

local function RSOn()
	local db = HUI.db.reactive
	return not (db and db.enabled == false)
end

local function SpellNameRS(id)
	if not id or IsSecretRS(id) then return end
	if C_Spell and C_Spell.GetSpellName then
		local ok, n = pcall(C_Spell.GetSpellName, id)
		if ok and n then return n end
	end
	if GetSpellInfo then
		local ok, n = pcall(GetSpellInfo, id)
		if ok then return n end
	end
end

-- Hechizo de un espacio de acción (también macros con #showtooltip)
local function SlotSpell(slot)
	if not slot or not GetActionInfo then return end
	local ok, kind, id, sub = pcall(GetActionInfo, slot)
	if not ok or IsSecretRS(kind) or IsSecretRS(id) then return end
	if kind == "spell" then return id end
	if kind == "macro" then
		if sub == "spell" and id then return id end
		if GetMacroSpell then
			local ok2, sid = pcall(GetMacroSpell, id)
			if ok2 and not IsSecretRS(sid) then return sid end
		end
	end
end

local function ButtonSlot(btn)
	local a = btn.action
	if (not a or IsSecretRS(a)) and btn.CalculateAction then
		local ok, v = pcall(btn.CalculateAction, btn)
		if ok then a = v end
	end
	if a and not IsSecretRS(a) and a > 0 then return a end
end

local function Usable(slot)
	local fn = (C_ActionBar and C_ActionBar.IsUsableAction) or IsUsableAction
	if not fn then return false end
	local ok, u = pcall(fn, slot)
	return ok and u == true
end

-- En reutilización de verdad (no el tiempo global)
local function OnCooldown(slot)
	local start, dur
	if GetActionCooldown then
		local ok, s, d = pcall(GetActionCooldown, slot)
		if ok then start, dur = s, d end
	elseif C_ActionBar and C_ActionBar.GetActionCooldown then
		local ok, info = pcall(C_ActionBar.GetActionCooldown, slot)
		if ok and type(info) == "table" then start, dur = info.startTime, info.duration end
	end
	if not start or IsSecretRS(start) or IsSecretRS(dur) then return false end
	return dur > 1.6 and (start + dur - GetTime()) > 0.1
end

---------------------------------------------------------------------------
-- El resalte de cada estilo (un marco hijo del botón, encima del icono)
---------------------------------------------------------------------------
local Looks = {}

local function Edge(f, col, p1, p2, horiz, th)
	local t = f:CreateTexture(nil, "OVERLAY", nil, 6)
	t:SetColorTexture(col[1], col[2], col[3], 1)
	t:SetPoint(p1)
	t:SetPoint(p2)
	if horiz then t:SetHeight(th) else t:SetWidth(th) end
	return t
end

function Looks.TACTICAL(f)
	local col = { 0.98, 0.70, 0.20 }
	local top = Edge(f, col, "TOPLEFT", "TOPRIGHT", true, 2)
	local bottom = Edge(f, col, "BOTTOMLEFT", "BOTTOMRIGHT", true, 2)
	local left = Edge(f, col, "TOPLEFT", "BOTTOMLEFT", false, 2)
	local right = Edge(f, col, "TOPRIGHT", "BOTTOMRIGHT", false, 2)
	local wash = f:CreateTexture(nil, "OVERLAY", nil, 5)
	wash:SetAllPoints()
	wash:SetColorTexture(col[1], col[2], col[3], 0.12)
	local ag = f:CreateAnimationGroup()
	ag:SetLooping("BOUNCE")
	local a = ag:CreateAnimation("Alpha")
	a:SetFromAlpha(1) a:SetToAlpha(0.3) a:SetDuration(0.4)
	f.anim = ag
	-- (ZEN) se traza con sus propios lados; el velo llega al cerrar
	if HUI.isMinimal then f.sides, f.rest = { top, right, bottom, left }, wash end
end

function Looks.ALEGRE(f)
	local ring = CreateFrame("Frame", nil, f)
	ring:SetPoint("TOPLEFT", -3, 3)
	ring:SetPoint("BOTTOMRIGHT", 3, -3)
	local t = ring:CreateTexture(nil, "OVERLAY", nil, 6)
	t:SetAllPoints()
	HUI:Slice(t, "round_s_edge.tga", 8)
	t:SetVertexColor(1.00, 0.84, 0.25, 1)
	local t2 = ring:CreateTexture(nil, "OVERLAY", nil, 5) -- segundo trazo: más grueso
	t2:SetPoint("TOPLEFT", 1, -1)
	t2:SetPoint("BOTTOMRIGHT", -1, 1)
	HUI:Slice(t2, "round_s_edge.tga", 8)
	t2:SetVertexColor(1.00, 0.55, 0.35, 1)
	local ag = ring:CreateAnimationGroup()
	ag:SetLooping("BOUNCE")
	local s = ag:CreateAnimation("Scale")
	if s.SetScaleFrom then s:SetScaleFrom(1, 1) s:SetScaleTo(1.12, 1.12)
	else s:SetScale(1.12, 1.12) end
	s:SetDuration(0.35)
	s:SetSmoothing("IN_OUT")
	local a = ag:CreateAnimation("Alpha")
	a:SetFromAlpha(1) a:SetToAlpha(0.6) a:SetDuration(0.35)
	f.anim = ag
	-- (POP) el aro es de una pieza: se trazan cuatro lados de paso y, al
	-- cerrar, aparece el aro
	if not HUI.isAlegre then return end
	local function Side(p1, x1, y1, p2, x2, y2, horiz)
		local side = f:CreateTexture(nil, "OVERLAY", nil, 6)
		side:SetColorTexture(1.00, 0.84, 0.25, 1)
		side:SetPoint(p1, x1, y1)
		side:SetPoint(p2, x2, y2)
		if horiz then side:SetHeight(2) else side:SetWidth(2) end
		side:Hide()
		return side
	end
	f.sides = {
		Side("TOPLEFT", 3, 3, "TOPRIGHT", -3, 3, true),
		Side("TOPRIGHT", 3, -3, "BOTTOMRIGHT", 3, 3, false),
		Side("BOTTOMLEFT", 3, -3, "BOTTOMRIGHT", -3, -3, true),
		Side("TOPLEFT", -3, -3, "BOTTOMLEFT", -3, 3, false),
	}
	f.rest, f.passing = ring, true
end

function Looks.ESTELAR(f)
	local col, len, th, out = C.border, 8, 2, 4
	f.anims = {}
	-- { punto, dx, dy } : cada esquina empieza fuera y se acerca al botón
	for _, c in ipairs({ { "TOPLEFT", -1, 1 }, { "TOPRIGHT", 1, 1 }, { "BOTTOMLEFT", -1, -1 }, { "BOTTOMRIGHT", 1, -1 } }) do
		local pt, sx, sy = c[1], c[2], c[3]
		local k = CreateFrame("Frame", nil, f)
		k:SetSize(len, len)
		k:SetPoint(pt, f, pt, sx * out, sy * out)
		local h = k:CreateTexture(nil, "OVERLAY", nil, 6)
		h:SetColorTexture(col[1], col[2], col[3], 1)
		h:SetHeight(th)
		h:SetPoint(sy > 0 and "TOPLEFT" or "BOTTOMLEFT")
		h:SetPoint(sy > 0 and "TOPRIGHT" or "BOTTOMRIGHT")
		local v = k:CreateTexture(nil, "OVERLAY", nil, 6)
		v:SetColorTexture(col[1], col[2], col[3], 1)
		v:SetWidth(th)
		v:SetPoint(sx < 0 and "TOPLEFT" or "TOPRIGHT")
		v:SetPoint(sx < 0 and "BOTTOMLEFT" or "BOTTOMRIGHT")
		-- un grupo por esquina (cada una se mueve hacia el centro)
		local ag = k:CreateAnimationGroup()
		ag:SetLooping("BOUNCE")
		local tr = ag:CreateAnimation("Translation")
		tr:SetOffset(-sx * out, -sy * out)
		tr:SetDuration(0.4)
		tr:SetSmoothing("IN_OUT")
		f.anims[#f.anims + 1] = ag
	end
	local wash = f:CreateTexture(nil, "OVERLAY", nil, 5)
	wash:SetAllPoints()
	HUI:Slice(wash, "cham_s_fill.tga", 8)
	wash:SetVertexColor(col[1], col[2], col[3], 0.14)
end

function RS:Overlay(btn)
	local f = btn.huiReactive
	if f then return f end
	f = CreateFrame("Frame", nil, btn)
	f:SetAllPoints(btn)
	f:SetFrameLevel(btn:GetFrameLevel() + 6)
	local look = (HUI.isAlegre and "ALEGRE") or (HUI.isEstelar and "ESTELAR") or "TACTICAL"
	Looks[look](f)
	f.anims = f.anims or { f.anim }
	-- ZEN / POP (Retail y Forever): el filo queda quieto, sin respirar; solo
	-- se traza al encenderse (TRAZO EN LOS PROCS)
	if HUI.isMinimal or HUI.isAlegre then f.anims = {} end
	if f.sides then
		HUI:MakeStroke(f.sides)
		-- el filo entero, como sin trazo
		f.done = function()
			f.rest:Show()
			for _, side in ipairs(f.sides) do side:SetShown(not f.passing) end
		end
	end
	f:Hide()
	btn.huiReactive = f
	return f
end

local function SetLit(btn, on)
	local f = btn.huiReactive
	if not f or (f:IsShown() == on) then return end
	f:SetShown(on)
	for _, ag in ipairs(f.anims) do
		if on then ag:Play() else ag:Stop() end
	end
	if not f.sides then return end
	if not on then
		HUI:StopStroke(f.sides)
	elseif HUI:StrokeIn(f.sides, f.done) then
		f.rest:Hide()
	else
		f.done()
	end
end

---------------------------------------------------------------------------
-- Procs de Retail en ZEN / POP (2026-12-24): el filo de Enso (el mismo de
-- RS-1, trazado con TRAZO EN LOS PROCS; de golpe sin él) en vez del brillo de
-- Blizzard. Solo visual y seguro en combate: su brillo sigue ahí con alfa 0
-- (no se oculta ni se escribe nada que Blizzard lea) y el filo es nuestro.
-- Los enganches corren justo después de los de Blizzard, en la misma
-- llamada: el brillo no llega a pintarse ni un fotograma.
---------------------------------------------------------------------------
local procBtns = setmetatable({}, { __mode = "k" })

-- (marco de otro botón, si Blizzard los reparte de una reserva: se devuelve
-- al apagarse)
local function MuteAlert(btn)
	local a = btn.SpellActivationAlert
	if a and a.SetAlpha then a:SetAlpha(0) end
	return a
end

-- Guarda el marco del brillo en el filo; si había otro (la reserva lo
-- cambió sin apagarse) y ya no es de este botón, se le devuelve el alfa
local function KeepAlert(btn, f, a)
	if not (f and a) then return end
	local old = f.alert
	if old and not rawequal(old, a) and old.GetParent and old.SetAlpha
		and not rawequal(old:GetParent(), btn) then
		old:SetAlpha(1)
	end
	f.alert = a
end

function AB.HookProcAlerts()
	if AB.procHooked then return end
	local SAM = ActionButtonSpellAlertManager
	if not (SAM and SAM.ShowAlert and SAM.HideAlert) then return end
	AB.procHooked = true
	-- El marco del brillo se guarda al encenderse: al apagarse, una reserva
	-- puede haberlo soltado (campo vacío o de otro padre) antes de este gancho
	hooksecurefunc(SAM, "ShowAlert", function(_, btn)
		if not (btn and procBtns[btn]) then return end
		KeepAlert(btn, btn.huiReactive, MuteAlert(btn))
		SetLit(btn, true)
	end)
	hooksecurefunc(SAM, "HideAlert", function(_, btn)
		if not (btn and procBtns[btn]) then return end
		SetLit(btn, false)
		local f = btn.huiReactive
		local a = (f and f.alert) or btn.SpellActivationAlert
		if f then f.alert = nil end
		if a and a.GetParent and a.SetAlpha and not rawequal(a:GetParent(), btn) then a:SetAlpha(1) end
	end)
end

-- Al vestir el botón (SkinButton). TÁCTICO / ESTELAR y Forever: nada (el
-- brillo de Blizzard, o RS-1 en Forever).
function AB.ProcSkin(btn)
	if HUI.IS_FOREVER or not (HUI.isMinimal or HUI.isAlegre) or procBtns[btn] then return end
	local ok = pcall(RS.Overlay, RS, btn)
	if not ok then return end
	procBtns[btn] = true
	AB.HookProcAlerts()
	local a = MuteAlert(btn)
	-- vestido con el proc ya encendido
	if a and a.IsShown and a:IsShown() then
		KeepAlert(btn, btn.huiReactive, a)
		SetLit(btn, true)
	end
end

---------------------------------------------------------------------------
-- Estado
---------------------------------------------------------------------------
-- Botones con una habilidad reactiva (se rehace al cambiar espacios/página)
local function RSDB()
	HUI.db.reactive = HUI.db.reactive or {}
	local db = HUI.db.reactive
	db.off = db.off or {}
	db.extra = db.extra or {}
	return db
end

local function SpellIconRS(id)
	if C_Spell and C_Spell.GetSpellTexture then
		local ok, t = pcall(C_Spell.GetSpellTexture, id)
		if ok and t then return t end
	end
	return 134400
end

-- ¿La descripción dice que solo se puede usar tras algo?
local function DescReactive(desc)
	if not desc or desc == "" or IsSecretRS(desc) then return false end
	desc = desc:lower()
	for sentence in (desc .. "."):gmatch("([^%.]+)%.") do
		local yes = false
		for _, w in ipairs(DETECT_YES) do if sentence:find(w, 1, true) then yes = true break end end
		if yes then
			local no = false
			for _, w in ipairs(DETECT_NO) do if sentence:find(w, 1, true) then no = true break end end
			if not no then return true end
		end
	end
	return false
end

local function SpellDesc(id)
	if C_Spell and C_Spell.GetSpellDescription then
		local ok, d = pcall(C_Spell.GetSpellDescription, id)
		if ok then return d end
	end
end

-- Hechizos activos del libro (C_SpellBook del motor 12)
local function SpellbookSpells()
	local out = {}
	local SB = C_SpellBook
	if not (SB and SB.GetNumSpellBookSkillLines and SB.GetSpellBookSkillLineInfo and SB.GetSpellBookItemInfo) then return out end
	local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
	local spellType = Enum and Enum.SpellBookItemType and Enum.SpellBookItemType.Spell
	local okN, nLines = pcall(SB.GetNumSpellBookSkillLines)
	for l = 1, (okN and nLines or 0) do
		local ok, info = pcall(SB.GetSpellBookSkillLineInfo, l)
		if ok and info and not info.shouldHide then
			local first = (info.itemIndexOffset or 0) + 1
			for i = first, first + (info.numSpellBookItems or 0) - 1 do
				local ok2, it = pcall(SB.GetSpellBookItemInfo, i, bank)
				if ok2 and it and it.spellID and not it.isPassive and (not spellType or it.itemType == spellType) then
					out[#out + 1] = it.spellID
				end
			end
		end
	end
	return out
end

-- Busca en el libro las reactivas que no están en la lista de serie
function RS:Detect()
	self.detected = {}
	local pending = false
	for _, id in ipairs(SpellbookSpells()) do
		local d = SpellDesc(id)
		if d == "" then pending = true end
		if DescReactive(d) then self.detected[#self.detected + 1] = id end
	end
	-- descripciones aún sin cargar: se vuelve a mirar en un rato (3 veces)
	self.detectTries = (self.detectTries or 0) + 1
	if pending and self.detectTries <= 3 then
		C_Timer.After(4, function() RS:Detect() RS:Reload() end)
	end
end

-- Lista completa de tu clase: { id, name, icon, src = BASE | AUTO | USER, on }
function RS:Entries()
	local db, out, seen = RSDB(), {}, {}
	local function Add(id, src)
		local n = SpellNameRS(id)
		if not n or seen[n] then return end
		seen[n] = true
		out[#out + 1] = { id = id, name = n, icon = SpellIconRS(id), src = src, on = not db.off[n] }
	end
	local _, class = UnitClass("player")
	for _, id in ipairs(REACTIVE_BY_CLASS[class or ""] or {}) do Add(id, "BASE") end
	for _, id in ipairs(self.detected or {}) do Add(id, "AUTO") end
	local extra = {}
	for id in pairs(db.extra) do extra[#extra + 1] = id end
	table.sort(extra)
	for _, id in ipairs(extra) do Add(id, "USER") end
	return out
end

local function LoadNames(self)
	self.names = {}
	for _, e in ipairs(self:Entries()) do
		if e.on then self.names[e.name] = true end
	end
end

-- Tras cambiar la lista (UI): nombres de nuevo y repaso de los botones
function RS:Reload()
	if not self.buttons then return end
	LoadNames(self)
	self:Rescan()
end

function RS:SetSpellOn(name, on)
	RSDB().off[name] = (not on) or nil
	self:Reload()
end

-- Añadir por id o por nombre (de tu libro); devuelve el nombre o nil
function RS:AddSpell(v)
	local id = tonumber(v)
	if not id and type(v) == "string" and v ~= "" and C_Spell and C_Spell.GetSpellInfo then
		local ok, info = pcall(C_Spell.GetSpellInfo, v)
		if ok and info then id = info.spellID end
	end
	local n = id and SpellNameRS(id)
	if not n then return nil end
	local db = RSDB()
	db.extra[id] = true
	db.off[n] = nil
	self:Reload()
	return n
end

function RS:RemoveSpell(id)
	local db = RSDB()
	db.extra[id] = nil
	local n = SpellNameRS(id)
	if n then db.off[n] = nil end
	self:Reload()
end

function RS:ResetList()
	local db = RSDB()
	db.off, db.extra = {}, {}
	self:Reload()
end

-- /enso rs: cada hechizo de las barras con usable / sin recurso (para ver
-- qué habilidades de Forever se quedan en gris hasta que pasa algo)
function RS:Diag()
	HUI:Print(L["RS-1: hechizos en las barras (usable · sin recurso · en la lista · lo dice su texto)"])
	local seen = {}
	for _, btn in ipairs(self.buttons or {}) do
		local slot = ButtonSlot(btn)
		local sid = slot and SlotSpell(slot)
		local n = sid and SpellNameRS(sid)
		if n and not seen[n] then
			seen[n] = true
			local fn = (C_ActionBar and C_ActionBar.IsUsableAction) or IsUsableAction
			local ok, u, noMana = pcall(fn, slot)
			HUI:Print(string.format("  %s (%d) · %s · %s · %s · %s", n, sid,
				tostring(ok and u), tostring(ok and noMana), (self.names or {})[n] and "RS-1" or "-",
				DescReactive(SpellDesc(sid)) and L["SÍ"] or "NO"))
		end
	end
end

function RS:Rescan()
	if not next(self.names) then LoadNames(self) end -- por si al cargar aún no había nombres
	self.watch = {}
	for _, btn in ipairs(self.buttons) do
		local slot = ButtonSlot(btn)
		local sid = slot and SlotSpell(slot)
		local n = sid and SpellNameRS(sid)
		if n and self.names[n] then
			self.watch[#self.watch + 1] = btn
		else
			SetLit(btn, false)
		end
	end
	self:Update()
end

function RS:Update()
	if not self.watch then return end
	local on = RSOn()
	for _, btn in ipairs(self.watch) do
		local slot = ButtonSlot(btn)
		local lit = on and slot and btn:IsVisible() and Usable(slot) and not OnCooldown(slot)
		SetLit(btn, lit and true or false)
	end
end

function RS:SetLive(on)
	HUI.db.reactive = HUI.db.reactive or {}
	HUI.db.reactive.enabled = on and true or false
	if self.buttons then self:Rescan()
	elseif on then self:Enable() end -- estaba apagado al cargar
end

function RS:Enable()
	if not HUI.IS_FOREVER or self.buttons then return end -- en Retail los procs ya brillan solos
	RSDB()
	self:Detect()
	LoadNames(self)
	HUI:RegisterCommand("rs", L["rs: hechizos de las barras para el resalte"], function() RS:Diag() end)
	self.buttons = {}
	local first = true
	for _, set in ipairs(BUTTON_SETS) do
		for i = 1, 12 do
			local b = _G[set .. i]
			if b then
				self.buttons[#self.buttons + 1] = b
				-- el primero sin pcall: si algo falla, BugSack lo enseña
				if first then first = false RS:Overlay(b) else pcall(RS.Overlay, RS, b) end
			end
		end
	end

	local dirty, rescan, relist = true, true, false
	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "PLAYER_ENTERING_WORLD", "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED",
		"UPDATE_BONUS_ACTIONBAR", "UPDATE_SHAPESHIFT_FORM", "SPELLS_CHANGED", "UPDATE_MACROS",
		"ACTIONBAR_UPDATE_USABLE", "ACTIONBAR_UPDATE_COOLDOWN", "SPELL_UPDATE_USABLE",
		"PLAYER_TARGET_CHANGED", "UNIT_HEALTH", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED")
	ev:SetScript("OnEvent", function(_, event, unit)
		if event == "UNIT_HEALTH" and unit ~= "target" then return end
		if event == "ACTIONBAR_SLOT_CHANGED" or event == "ACTIONBAR_PAGE_CHANGED" or event == "UPDATE_BONUS_ACTIONBAR"
			or event == "UPDATE_SHAPESHIFT_FORM" or event == "SPELLS_CHANGED" or event == "UPDATE_MACROS"
			or event == "PLAYER_ENTERING_WORLD" then
			rescan = true
		end
		-- habilidades nuevas (subir de nivel, entrenador): se vuelve a buscar
		if event == "SPELLS_CHANGED" or event == "PLAYER_ENTERING_WORLD" then relist = true end
		dirty = true
	end)
	-- Como mucho 10 veces por segundo, y un repaso cada 0,25 s (la ventana
	-- de Revenge/Overpower se cierra sola sin avisar siempre)
	local acc, poll = 0, 0
	ev:SetScript("OnUpdate", function(_, el)
		acc, poll = acc + el, poll + el
		if acc < 0.1 then return end
		acc = 0
		-- (SPELLS_CHANGED llega a ráfagas: como mucho una búsqueda cada 2 s)
		if relist and GetTime() - (RS.lastDetect or 0) > 2 then
			relist, RS.lastDetect, RS.detectTries = false, GetTime(), 0
			RS:Detect()
			LoadNames(RS)
		end
		if rescan then rescan, dirty = false, false RS:Rescan() return end
		if dirty or poll >= 0.25 then dirty, poll = false, 0 RS:Update() end
	end)
end
