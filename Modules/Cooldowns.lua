-- HardwareUI · Integración con el Cooldown Manager de Blizzard
--
-- Retail ya trae su gestor de cooldowns (Essential, Utility, Buff Icons y
-- Buff Bars). No lo sustituimos: solo le damos el aspecto de la UI.
--
--   · iconos cuadrados (sin la máscara redondeada) con borde de 1px
--   · barrido del cooldown cuadrado y números con la fuente de la UI
--   · barras de buffs planas, con fondo oscuro y borde
--
-- MUY IMPORTANTE: el Cooldown Manager maneja datos secretos de Midnight y
-- usa tablas que prohíben el acceso desde addons. Por eso aquí:
--   · nunca llamamos a funciones del gestor ni escribimos campos en sus marcos
--   · solo cambiamos texturas, fuentes y anclajes visuales
--   · cada icono se reestiliza dentro de un pcall: si algo falla, el icono
--     queda como lo dibuja Blizzard pero el gestor sigue funcionando
--
-- La posición, el tamaño y el espaciado se siguen ajustando en el Edit Mode.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local CD = HUI:NewModule("Cooldowns")

local VIEWERS = {
	EssentialCooldownViewer = "icon",
	UtilityCooldownViewer   = "icon",
	BuffIconCooldownViewer  = "icon",
	BuffBarCooldownViewer   = "bar",
}

local BAR_COLOR = { 0.33, 0.62, 0.36 } -- el verde de la UI
local skinned = setmetatable({}, { __mode = "k" })

-- Fuente para la cuenta atrás (Blizzard la asigna una vez al crear el icono)
local countdownFont = CreateFont("HardwareUI_CooldownFont")
countdownFont:SetFont(M.fontBold, HUI:FS(16), "OUTLINE")

---------------------------------------------------------------------------
-- Piezas comunes
---------------------------------------------------------------------------
local function SquareIcon(icon)
	for i = icon:GetNumMaskTextures(), 1, -1 do
		icon:RemoveMaskTexture(icon:GetMaskTexture(i))
	end
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
end

-- El marco redondeado de Blizzard no tiene nombre: lo buscamos por su atlas
local function KillAtlas(frame, atlas)
	for _, r in ipairs({ frame:GetRegions() }) do
		if r:IsObjectType("Texture") and r.GetAtlas and r:GetAtlas() == atlas then
			HUI:KillTexture(r)
		end
	end
end

-- Blizzard resta 4px al espaciado del Edit Mode para que sus iconos
-- redondeados se toquen: con el valor por defecto se solapan ~2px y cada
-- icono taparía el borde del vecino. Dibujamos fondo y borde INSET px hacia
-- dentro de la casilla, así siempre queda una separación visible.
local INSET = 2

local function InsetBox(item, inset)
	local bg = item:CreateTexture(nil, "BACKGROUND")
	bg:SetTexture(M.white)
	bg:SetVertexColor(unpack(C.bgHi))
	bg:SetPoint("TOPLEFT", inset, -inset)
	bg:SetPoint("BOTTOMRIGHT", -inset, inset)

	local function Line(p1, p2, vertical)
		local t = HUI:CreateLine(item, nil, vertical)
		t:SetPoint(p1, bg, p1)
		t:SetPoint(p2, bg, p2)
	end
	Line("TOPLEFT", "TOPRIGHT")
	Line("BOTTOMLEFT", "BOTTOMRIGHT")
	Line("TOPLEFT", "BOTTOMLEFT", true)
	Line("TOPRIGHT", "BOTTOMRIGHT", true)
	return bg
end

-- Borde de debuff: Blizzard usa un atlas redondeado (siempre el rojo básico).
-- Lo ocultamos y dibujamos un borde cuadrado de 2px DENTRO de su propio marco
-- DebuffBorder: así se muestra y oculta exactamente cuando Blizzard decide.
local function SquareDebuffBorder(item, target)
	local db = item.DebuffBorder
	if not (db and db.Texture) then return end
	HUI:KillTexture(db.Texture)
	local r, g, b = C.accent[1], C.accent[2], C.accent[3]
	local function Edge(p1, p2, vertical)
		local t = db:CreateTexture(nil, "OVERLAY")
		t:SetColorTexture(r, g, b, 1)
		t:SetPoint(p1, target, p1)
		t:SetPoint(p2, target, p2)
		if vertical then HUI:Px(t, true, 2) else HUI:Px(t, false, 2) end
	end
	Edge("TOPLEFT", "TOPRIGHT")
	Edge("BOTTOMLEFT", "BOTTOMRIGHT")
	Edge("TOPLEFT", "BOTTOMLEFT", true)
	Edge("TOPRIGHT", "BOTTOMRIGHT", true)
end

local function StyleCooldown(cd, icon)
	if not cd then return end
	cd:SetSwipeTexture(M.white)
	cd:ClearAllPoints()
	cd:SetAllPoints(icon)
	if cd.SetCountdownFont then cd:SetCountdownFont("HardwareUI_CooldownFont") end
end

---------------------------------------------------------------------------
-- Iconos (Essential, Utility, Buff Icons)
---------------------------------------------------------------------------
local function SkinIcon(item)
	local icon = item.Icon
	if not icon or not icon.IsObjectType or not icon:IsObjectType("Texture") then return end

	SquareIcon(icon)
	KillAtlas(item, "UI-HUD-CoolDownManager-IconOverlay")

	-- Marco hacia dentro de la casilla y el icono 1px dentro del marco
	local box = InsetBox(item, INSET)
	SquareDebuffBorder(item, box)
	icon:ClearAllPoints()
	icon:SetPoint("TOPLEFT", item, "TOPLEFT", INSET + 1, -(INSET + 1))
	icon:SetPoint("BOTTOMRIGHT", item, "BOTTOMRIGHT", -(INSET + 1), INSET + 1)

	StyleCooldown(item.Cooldown, icon)

	local charges = item.ChargeCount and item.ChargeCount.Current
	if charges then
		charges:SetFont(M.fontBold, HUI:FS(12), "OUTLINE")
		charges:ClearAllPoints()
		charges:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", -1, 1)
	end
	local stacks = item.Applications and item.Applications.Applications
	if stacks then
		stacks:SetFont(M.fontBold, HUI:FS(12), "OUTLINE")
		stacks:ClearAllPoints()
		stacks:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", -1, 1)
	end
end

---------------------------------------------------------------------------
-- Barras de buffs (Buff Bars)
---------------------------------------------------------------------------
local function SkinBar(item)
	local holder = item.Icon
	local icon = holder and holder.Icon
	if icon then
		SquareIcon(icon)
		KillAtlas(holder, "UI-HUD-CoolDownManager-IconOverlay")
		HUI:CreateBorder(holder)
		SquareDebuffBorder(item, holder)
	end
	local stacks = holder and holder.Applications
	if stacks and stacks.SetFont then stacks:SetFont(M.fontBold, HUI:FS(10), "OUTLINE") end

	local bar = item.Bar
	if bar then
		bar:SetStatusBarTexture(M.white)
		bar:SetStatusBarColor(unpack(BAR_COLOR))
		if bar.BarBG then HUI:KillTexture(bar.BarBG) end
		if bar.Pip then HUI:KillTexture(bar.Pip) end
		HUI:CreateBackground(bar, C.bg)
		HUI:CreateBorder(bar)
		if bar.Name then bar.Name:SetFont(M.fontBold, HUI:FS(11), "") end
		if bar.Duration then bar.Duration:SetFont(M.font, HUI:FS(11), "") end
	end
end

---------------------------------------------------------------------------
-- Enganche con los visores
---------------------------------------------------------------------------
local function Skin(item, kind)
	if skinned[item] then return end
	skinned[item] = true
	local ok, err = pcall(kind == "bar" and SkinBar or SkinIcon, item)
	if not ok then
		-- No rompemos nada: el icono se queda con el aspecto de Blizzard.
		-- Guardamos el primer error de cada tipo (se escribe en disco con /reload)
		CD.lastError = err
		HUI.db.debug = HUI.db.debug or {}
		HUI.db.debug.cooldownErrors = HUI.db.debug.cooldownErrors or {}
		local key = kind .. ":" .. tostring(item:GetParent() and item:GetParent():GetName())
		HUI.db.debug.cooldownErrors[key] = HUI.db.debug.cooldownErrors[key] or tostring(err)
	end
end

function CD:HookViewer(name, kind)
	local viewer = _G[name]
	if not viewer or self.hooked[viewer] then return end
	self.hooked[viewer] = true

	-- Iconos que se creen a partir de ahora
	if viewer.OnAcquireItemFrame then
		hooksecurefunc(viewer, "OnAcquireItemFrame", function(_, item) Skin(item, kind) end)
	end
	-- Iconos que ya existen (hijos directos del visor)
	for _, child in ipairs({ viewer:GetChildren() }) do
		if child.Icon or child.Bar then Skin(child, kind) end
	end
end

function CD:HookAll()
	for name, kind in pairs(VIEWERS) do self:HookViewer(name, kind) end
	self:HookCenter()
end

---------------------------------------------------------------------------
-- Centrado horizontal (UM-1 > ALINEAR TODO · /hui cdm centrar|off):
-- los visores Essential y Utility se centran sobre el grupo UF-1/UF-2 (o
-- la pantalla), conservando la altura que les da el Edit Mode. Cada vez que
-- Blizzard los vuelve a anclar (Edit Mode, cambio de iconos) se recentran.
-- Solo anclajes visuales; fuera de combate.
---------------------------------------------------------------------------
local CENTERED = { "EssentialCooldownViewer", "UtilityCooldownViewer" }

function HUI:CenterCooldowns()
	if not self.db.cdmCenter then return end
	if InCombatLockdown() then CD.pendingCenter = true return end
	CD.pendingCenter = false
	local SW = UIParent:GetWidth()
	local tx = 0
	local uf = self.movables and self.movables.unitframes
	if uf and uf:IsShown() then
		local l, _, w = self:ScreenRect(uf)
		if l then tx = l + w / 2 - SW / 2 end
	end
	for _, name in ipairs(CENTERED) do
		local v = _G[name]
		if v and v:IsShown() then
			local l, b, w = self:ScreenRect(v)
			if l and math.abs(l + w / 2 - SW / 2 - tx) > 0.5 then
				local s = self.RelScale(v)
				CD.guard = true
				pcall(function()
					v:ClearAllPoints()
					v:SetPoint("BOTTOM", UIParent, "BOTTOM", tx / s, b / s)
				end)
				CD.guard = false
			end
		end
	end
end

function CD:HookCenter()
	self.centerHooked = self.centerHooked or {}
	for _, name in ipairs(CENTERED) do
		local v = _G[name]
		if v and not self.centerHooked[v] then
			self.centerHooked[v] = true
			hooksecurefunc(v, "SetPoint", function()
				if CD.guard or not HUI.db.cdmCenter then return end
				C_Timer.After(0, function() HUI:CenterCooldowns() end)
			end)
			v:HookScript("OnSizeChanged", function()
				if HUI.db.cdmCenter then C_Timer.After(0, function() HUI:CenterCooldowns() end) end
			end)
			v:HookScript("OnShow", function()
				if HUI.db.cdmCenter then C_Timer.After(0, function() HUI:CenterCooldowns() end) end
			end)
		end
	end
end

function CD:Enable()
	self.hooked = setmetatable({}, { __mode = "k" })
	self:HookAll()
	-- Por si el gestor se carga más tarde
	local f = CreateFrame("Frame")
	f:RegisterEvent("ADDON_LOADED")
	f:SetScript("OnEvent", function(_, event, addon)
		if event == "ADDON_LOADED" then
			if addon == "Blizzard_CooldownViewer" then CD:HookAll() end
		elseif event == "PLAYER_REGEN_ENABLED" then
			if CD.pendingCenter then HUI:CenterCooldowns() end
		else
			C_Timer.After(0.5, function() HUI:CenterCooldowns() end)
		end
	end)
	HUI:SafeRegister(f, "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD", "EDIT_MODE_LAYOUTS_UPDATED")
	HUI:RegisterCommand("cdm", L["Cooldown Manager: /hui cdm centrar (centrado sobre UF-1/UF-2) · off"], function(arg)
		arg = (arg or ""):lower()
		HUI.db.cdmCenter = not (arg == "off" or arg == "no")
		if HUI.db.cdmCenter then HUI:CenterCooldowns() end
		HUI:Print(HUI.db.cdmCenter and L["CDM: centrado activado."] or L["CDM: centrado desactivado (vale lo del Edit Mode tras /reload)."])
	end)
end
