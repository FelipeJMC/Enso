-- HardwareUI · NV-1 Minimapa
--
--  ● NV-1  EVERSONG WOODS                 [APPS]
--  ┌──────────────────────────────────────────┐
--  │                 (cuadrado)               │
--  └──────────────────────────────────────────┘
--   44.6  40.2                           14:48
--
-- El minimapa sigue donde lo pone el Edit Mode; nuestro panel lo envuelve.
-- Con el diseño A / B de CX-1 (HUB-1 > BARS, en vivo) NV-1 se oculta: el
-- minimapa va dentro de CX-1, al centro, y APPS es una tecla de CX-1.
-- Rueda del ratón = zoom · clic derecho = menú de rastreo.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local NV = HUI:NewModule("Minimap")

local hidden = CreateFrame("Frame")
hidden:Hide()

-- Otros addons (iconos de minimapa) preguntan la forma con esta función global
-- (ESTELAR v2, 2026-12-10: también cuadrado, como los demás paneles)
function GetMinimapShape() return "SQUARE" end

local HEAD_H, FOOT_H, PAD = 20, 0, 4 -- sin pie: la hora ya está en IP-1

---------------------------------------------------------------------------
-- Recolocar piezas de Blizzard y mantenerlas en su sitio
---------------------------------------------------------------------------
local function Pin(frame, place)
	if not frame then return end
	local busy = false
	local function apply()
		busy = true
		frame:ClearAllPoints()
		place(frame)
		busy = false
	end
	apply()
	hooksecurefunc(frame, "SetPoint", function() if not busy then apply() end end)
end

local function PvPColor()
	local pvp = C_PvP and C_PvP.GetZonePVPInfo and C_PvP.GetZonePVPInfo()
	if pvp == "sanctuary" then return 0.41, 0.8, 0.94
	elseif pvp == "friendly" then return 0.33, 0.62, 0.36
	elseif pvp == "hostile" or pvp == "combat" then return C.accent[1], C.accent[2], C.accent[3]
	elseif pvp == "contested" then return C.warn[1], C.warn[2], C.warn[3] end
	return unpack(C.text)
end

function NV:Build()
	local mm = Minimap
	-- Cuadrado en todos los estilos (ESTELAR fue redondo hasta ESTELAR v2)
	mm:SetMaskTexture(M.white)
	if MinimapCompassTexture then HUI:KillTexture(MinimapCompassTexture) end

	-- Lo que sustituimos con nuestro panel
	local cluster = MinimapCluster
	for _, f in ipairs({ cluster and cluster.BorderTop, cluster and cluster.ZoneTextButton,
		mm.ZoomIn, mm.ZoomOut, GameTimeFrame }) do
		if f then f:SetParent(hidden) end
	end
	-- Forever / clásico: barra de zona y hora, zoom, botón del mapa del mundo
	-- (la zona ya la dice el panel y la hora IP-1). El reloj carga más tarde.
	local function HideNamed()
		for _, n in ipairs({ "MinimapBorderTop", "MinimapZoneTextButton", "MinimapZoomIn", "MinimapZoomOut",
			"MiniMapWorldMapButton", "MinimapToggleButton", "TimeManagerClockButton" }) do
			local f = _G[n]
			if f and f.SetParent and f:GetParent() ~= hidden then f:SetParent(hidden) end
		end
	end
	HideNamed()
	local tm = CreateFrame("Frame")
	tm:RegisterEvent("ADDON_LOADED")
	tm:SetScript("OnEvent", function(_, _, name) if name == "Blizzard_TimeManager" then HideNamed() end end)

	-- Panel envolvente
	local p = CreateFrame("Frame", "HardwareUI_Minimap", UIParent)
	p:SetFrameStrata("BACKGROUND")
	p:SetPoint("TOPLEFT", mm, "TOPLEFT", -PAD, PAD + HEAD_H)
	p:SetPoint("BOTTOMRIGHT", mm, "BOTTOMRIGHT", PAD, -(PAD + FOOT_H))
	HUI:CreateBackground(p)
	HUI:CreateBorder(p)
	self.panel = p

	-- Borde fino alrededor del propio mapa (ESTELAR: cian, del color del borde)
	do
		local frame = CreateFrame("Frame", nil, mm)
		frame:SetAllPoints()
		frame:SetFrameLevel(mm:GetFrameLevel() + 5)
		HUI:CreateBorder(frame)
	end

	-- Cabecera
	local led = HUI:CreateLED(p)
	led:SetPoint("TOPLEFT", 8, -8)
	local code = HUI:CreateText(p, 9, C.text, true)
	code:SetPoint("LEFT", led, "RIGHT", 5, 0)
	code:SetText(HUI:ShowCode("NV-1"))
	HUI:LedToGlyph(led, "NV-1", code)
	self.zone = HUI:CreateText(p, 9, C.text, true)
	self.zone:SetPoint("LEFT", code, "RIGHT", 6, 0)
	self.zone:SetJustifyH("LEFT")
	-- Ancho según el tamaño del panel (deja sitio para APPS)
	p:SetScript("OnSizeChanged", function(self, w) NV.zone:SetWidth(math.max(40, w - 140)) end)

	self:Common()
	self:BuildButtonBin()
	self.built = true
	-- Diseño A / B de CX-1: el minimapa va dentro de CX-1
	local cx = HUI.modules.Console
	self:SetDocked(cx and cx.layout ~= nil and not cx.layout.thin)
end

-- Lo que comparten NV-1 y el minimapa dentro de CX-1
function NV:Common()
	local mm, cluster = Minimap, MinimapCluster
	-- Coordenadas propias del minimapa de Blizzard (12.x): fuera, ya están en IP-1
	for _, holder in ipairs({ cluster, mm, cluster and cluster.MinimapContainer }) do
		if holder and holder.PlayerCoords then HUI:HideInPlace(holder.PlayerCoords) end
	end

	-- Piezas útiles de Blizzard, dentro del mapa
	local ind = cluster and cluster.IndicatorFrame
	Pin(ind, function(f) f:SetPoint("TOPLEFT", mm, "TOPLEFT", 2, -2) end)
	Pin(cluster and cluster.InstanceDifficulty, function(f) f:SetPoint("TOPRIGHT", mm, "TOPRIGHT", -2, -2) end)
	-- (abajo a la derecha: la esquina izquierda es de la tecla APPS)
	Pin(ExpansionLandingPageMinimapButton, function(f) f:SetPoint("BOTTOMRIGHT", mm, "BOTTOMRIGHT", -2, 2) end)
	if ExpansionLandingPageMinimapButton then ExpansionLandingPageMinimapButton:SetScale(0.7) end

	-- "APPS": el compartimento de Blizzard se oculta; nuestra tecla APPS abre
	-- MB-1 con TODO junto (compartimento + LibDataBroker + botones sueltos)
	if AddonCompartmentFrame then AddonCompartmentFrame:SetParent(hidden) end

	-- Rueda = zoom · clic derecho = rastreo
	mm:EnableMouseWheel(true)
	mm:SetScript("OnMouseWheel", function(self, delta)
		local z = self:GetZoom() + (delta > 0 and 1 or -1)
		self:SetZoom(math.max(0, math.min(self:GetZoomLevels() - 1, z)))
	end)
	mm:HookScript("OnMouseUp", function(_, button)
		local tb = cluster and cluster.Tracking and cluster.Tracking.Button
		if button == "RightButton" and tb and tb.OpenMenu then tb:OpenMenu() end
	end)

	-- Actualización
	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD")
	ev:SetScript("OnEvent", function() NV:UpdateZone() end)
	self:UpdateZone()
end

-- Minimapa dentro de CX-1 (diseño A / B), EN VIVO: entra y sale del hueco.
-- Al entrar se guarda dónde estaba (padre, anclajes, tamaño) para devolverlo.
-- Todo lo demás del MinimapCluster de Blizzard (barra de zona y hora,
-- calendario, rastreo, iconos...) se quedaría flotando donde estaba el mapa:
-- se apaga (invisible y sin ratón) y se devuelve al salir.
local DOCK_PINS = {} -- piezas ancladas al mapa que deben ir por encima de CX-1
function NV:PlaceDock()
	local mm, hole = Minimap, self.dockHole
	if self.placing or not (self.docked and hole) then return end
	self.placing = true
	if mm:GetParent() ~= hole then mm:SetParent(hole) end
	mm:ClearAllPoints()
	mm:SetPoint("CENTER", hole, "CENTER", 0, 0)
	mm:SetSize(hole:GetWidth() - 2, hole:GetHeight() - 2)
	mm:SetFrameStrata(hole:GetFrameStrata())
	mm:SetFrameLevel(hole:GetFrameLevel() + 2)
	self.placing = false
end

local function RefreshZoom()
	C_Timer.After(0.3, function()
		local mm = Minimap
		local z = mm:GetZoom()
		mm:SetZoom(z > 0 and z - 1 or z + 1)
		mm:SetZoom(z)
	end)
end

-- Apagar / devolver las piezas sueltas del MinimapCluster
function NV:QuietCluster(on)
	local cluster = MinimapCluster
	if not cluster then return end
	self.quiet = self.quiet or {}
	if on then
		local keep = { [Minimap] = true }
		for _, f in pairs(DOCK_PINS) do if f then keep[f] = true end end
		for _, c in ipairs({ cluster:GetChildren() }) do
			if not keep[c] and not (c.IsForbidden and c:IsForbidden()) and not self.quiet[c] then
				self.quiet[c] = { a = c:GetAlpha(), m = c.IsMouseEnabled and c:IsMouseEnabled() }
				c:SetAlpha(0)
				if c.EnableMouse then pcall(c.EnableMouse, c, false) end
			end
		end
		for _, r in ipairs({ cluster:GetRegions() }) do
			if not self.quiet[r] then self.quiet[r] = { a = r:GetAlpha() } r:SetAlpha(0) end
		end
	else
		for f, st in pairs(self.quiet) do
			f:SetAlpha(st.a or 1)
			if st.m ~= nil and f.EnableMouse then pcall(f.EnableMouse, f, st.m) end
		end
		wipe(self.quiet)
	end
end

function NV:SetDocked(on)
	local mm, cluster = Minimap, MinimapCluster
	local cx = HUI.modules.Console
	local hole = cx and cx.mapHole
	on = (on and hole) and true or false
	if not self.dockHooked then
		self.dockHooked = true
		-- Blizzard (Edit Mode, cambios de tamaño) lo vuelve a colocar: de vuelta
		local function Back() if NV.docked then NV:PlaceDock() end end
		hooksecurefunc(mm, "SetPoint", Back)
		hooksecurefunc(mm, "SetSize", Back)
		hooksecurefunc(mm, "SetParent", Back)
		DOCK_PINS = { cluster and cluster.IndicatorFrame, cluster and cluster.InstanceDifficulty,
			ExpansionLandingPageMinimapButton }
	end
	if on then
		if not self.docked then
			-- dónde estaba, para devolverlo
			local home = { parent = mm:GetParent(), w = mm:GetWidth(), h = mm:GetHeight(),
				strata = mm:GetFrameStrata(), level = mm:GetFrameLevel(), points = {},
				clusterMouse = cluster and cluster:IsMouseEnabled(), pins = {} }
			for i = 1, mm:GetNumPoints() do home.points[i] = { mm:GetPoint(i) } end
			for i, f in pairs(DOCK_PINS) do if f then home.pins[i] = f:GetFrameStrata() end end
			self.home = home
		end
		self.docked, self.dockHole = true, hole
		self:PlaceDock()
		if self.panel then self.panel:Hide() end
		-- El MinimapCluster (vacío) se queda arriba a la derecha: sin ratón y
		-- sus piezas apagadas. El rastreo sigue en el clic derecho del mapa.
		if cluster then pcall(cluster.EnableMouse, cluster, false) end
		self:QuietCluster(true)
		for _, f in pairs(DOCK_PINS) do if f and f.SetFrameStrata then f:SetFrameStrata("MEDIUM") end end
	elseif self.docked then
		self.docked = false
		local home = self.home
		self:QuietCluster(false)
		if home then
			self.placing = true
			mm:SetParent(home.parent)
			mm:ClearAllPoints()
			for _, pt in ipairs(home.points) do mm:SetPoint(unpack(pt)) end
			mm:SetSize(home.w, home.h)
			mm:SetFrameStrata(home.strata)
			mm:SetFrameLevel(home.level)
			self.placing = false
			if cluster and home.clusterMouse ~= nil then pcall(cluster.EnableMouse, cluster, home.clusterMouse) end
			for i, f in pairs(DOCK_PINS) do if f and home.pins[i] then f:SetFrameStrata(home.pins[i]) end end
		end
		if self.panel then self.panel:Show() end
	end
	-- APPS: en NV-1 o en CX-1; MB-1 se abre junto a la que se ve
	if self.appsKeyNV then self.appsKeyNV:SetShown(not on) end
	self.binOnCX = on
	self:AnchorBin()
	self:UpdateZone()
	RefreshZoom()
end


-- MB-1 se abre junto a la tecla APPS que se ve: hacia abajo si la tecla está
-- en la mitad de arriba de la pantalla (el minimapa arriba), si no hacia arriba
function NV:AnchorBin()
	local bin = self.bin
	if not bin then return end
	local cx = HUI.modules.Console
	local key = self.binOnCX and cx and cx.appsKey
	bin:ClearAllPoints()
	if key and key:IsVisible() then
		local _, cy = key:GetCenter()
		local up = not cy or (cy * key:GetEffectiveScale() < UIParent:GetHeight() * UIParent:GetEffectiveScale() / 2)
		if up then bin:SetPoint("BOTTOMLEFT", key, "TOPLEFT", 0, 8)
		else bin:SetPoint("TOPLEFT", key, "BOTTOMLEFT", 0, -8) end
	else
		bin:SetPoint("TOPRIGHT", self.panel, "TOPLEFT", -6, 0)
	end
end

---------------------------------------------------------------------------
-- MB-1 · APPS: todos los accesos de addons en un solo panel
--   1) addons del compartimento de Blizzard (## AddonCompartmentFunc)
--   2) lanzadores LibDataBroker (BugSack, DBM, etc.), aunque su icono de
--      minimapa esté oculto
--   3) botones sueltos alrededor del minimapa que no sean de LDB
-- Los iconos LibDBIcon de un objeto ya listado se esconden (sin duplicados).
---------------------------------------------------------------------------
-- Cuadrícula de iconos (2026-12-22): el nombre sale al pasar el ratón
local CELL, CGAP, ICON, MAXCOLS = 34, 4, 26, 6
-- Prefijos de piezas de Blizzard (y nuestras) que NO son botones de addons
local EXCLUDE = { "Minimap", "MiniMap", "GameTime", "TimeManager", "QueueStatus", "ExpansionLandingPage",
	"AddonCompartment", "HardwareUI", "Garrison", "MinimapCluster" }

local function IsAddonButton(child)
	if not child:IsObjectType("Button") then return false end
	local name = child:GetName()
	if not name then return false end
	if name:match("^LibDBIcon10_") then return true end
	for _, prefix in ipairs(EXCLUDE) do
		if name:sub(1, #prefix) == prefix then return false end
	end
	if name:match("%d+$") then return false end -- piezas numeradas (pines, etc.)
	local w = child:GetWidth() or 0
	return w >= 14 and w <= 44
end

local function Norm(s)
	s = tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")
	return s:lower():gsub("[^%w]", "")
end

local function BinLabel(btn)
	local name = btn:GetName() or ""
	return (name:gsub("^LibDBIcon10_", ""):gsub("_MinimapButton$", ""):gsub("MinimapButton$", ""))
end

local function GetLDB()
	return LibStub and LibStub("LibDataBroker-1.1", true)
end

-- Nombre del acceso si su addon no enseña tooltip propio
local function NameTip(owner, name)
	if GameTooltip:IsShown() and GameTooltip:GetOwner() == owner then return end
	GameTooltip:SetOwner(owner, "ANCHOR_LEFT")
	GameTooltip:SetText(tostring(name or "?"), 1, 1, 1)
	GameTooltip:Show()
end

-- Casilla: solo el icono
function NV:CreateRow()
	local r = CreateFrame("Button", nil, self.bin)
	r:SetSize(CELL, CELL)
	r:RegisterForClicks("AnyUp")
	local hl = r:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetTexture(M.white)
	hl:SetVertexColor(C.ink[1], C.ink[2], C.ink[3], 0.08)
	-- Mismo resaltado para los botones sueltos (el ratón está sobre el botón)
	r.hl = r:CreateTexture(nil, "ARTWORK")
	r.hl:SetAllPoints()
	r.hl:SetTexture(M.white)
	r.hl:SetVertexColor(C.ink[1], C.ink[2], C.ink[3], 0.08)
	r.hl:Hide()
	r.icon = r:CreateTexture(nil, "ARTWORK")
	r.icon:SetSize(ICON, ICON)
	r.icon:SetPoint("CENTER")
	r:SetScript("OnClick", function(self, button)
		HUI:Sound("click")
		local e = self.entry
		if e and e.click then
			local ok, err = pcall(e.click, self, button)
			if not ok then geterrorhandler()(err) end
		end
	end)
	r:SetScript("OnEnter", function(self)
		local e = self.entry
		if e and e.enter then pcall(e.enter, self) end
		NameTip(self, self.name)
	end)
	r:SetScript("OnLeave", function(self)
		local e = self.entry
		if e and e.leave then pcall(e.leave, self) else GameTooltip:Hide() end
	end)
	return r
end

local function SetIcon(tex, icon, coords)
	tex:SetTexCoord(0, 1, 0, 1)
	if type(icon) == "string" and C_Texture.GetAtlasInfo(icon) then
		tex:SetAtlas(icon)
	else
		tex:SetTexture(icon or 134400)
		if coords then tex:SetTexCoord(unpack(coords)) end
	end
end

-- Reúne las entradas (compartimento + LDB)
function NV:CollectEntries()
	local list, seen = {}, {}
	local acf = AddonCompartmentFrame
	for _, data in ipairs(acf and acf.registeredAddons or {}) do
		local key = Norm(data.text)
		if not seen[key] then
			seen[key] = true
			list[#list + 1] = {
				name = data.text, icon = data.icon,
				click = function(_, button) data.func(data, { buttonName = button }, nil) end,
				enter = data.funcOnEnter, leave = data.funcOnLeave,
			}
		end
	end
	local ldb = GetLDB()
	self.ldbNames = {}
	if ldb then
		for name, obj in ldb:DataObjectIterator() do
			if (obj.type == "launcher" or obj.OnClick) and obj.icon then
				local key = Norm(obj.label or name)
				self.ldbNames[name] = true
				if not seen[key] and not seen[Norm(name)] then
					seen[key] = true
					list[#list + 1] = {
						name = obj.label or name, icon = obj.icon, coords = obj.iconCoords,
						click = function(btn, button) if obj.OnClick then obj.OnClick(btn, button) end end,
						enter = function(btn)
							if obj.OnTooltipShow then
								GameTooltip:SetOwner(btn, "ANCHOR_LEFT")
								obj.OnTooltipShow(GameTooltip)
								GameTooltip:Show()
							elseif obj.OnEnter then
								obj.OnEnter(btn)
							end
						end,
						leave = function(btn)
							if obj.OnLeave then obj.OnLeave(btn) end
							GameTooltip:Hide()
						end,
					}
				end
			end
		end
	end
	table.sort(list, function(x, y) return Norm(x.name) < Norm(y.name) end)
	return list
end

-- Nombre de un botón suelto: el título del addon cuya carpeta empieza su
-- nombre (MapzerothRebuildMinimapButton → "Mapzeroth"); si no, el del botón
local GetNumAddOns = C_AddOns and C_AddOns.GetNumAddOns or GetNumAddOns
local GetAddOnInfo = C_AddOns and C_AddOns.GetAddOnInfo or GetAddOnInfo
local function LooseName(btn)
	if btn.huiAppName then return btn.huiAppName end
	local name, best, bestLen = (btn:GetName() or ""):lower(), nil, 0
	for i = 1, (GetNumAddOns and GetNumAddOns() or 0) do
		local folder, title = GetAddOnInfo(i)
		if folder and #folder >= 3 and #folder > bestLen and name:sub(1, #folder) == folder:lower() then
			best, bestLen = title or folder, #folder
		end
	end
	best = best and best:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")
	btn.huiAppName = (best and best ~= "") and best or BinLabel(btn)
	return btn.huiAppName
end

-- Todo en filas [icono] NOMBRE, por orden alfabético. Los botones sueltos
-- (sin LDB ni compartimento, p. ej. Mapzeroth) son el botón real del addon
-- puesto en el sitio del icono, con la zona de clic ampliada a toda la fila:
-- sus clics, menú y tooltip siguen siendo los suyos.
function NV:LayoutBin()
	local entries = self:CollectEntries()
	local listed = {}
	for _, e in ipairs(entries) do listed[Norm(e.name)] = true end
	local items = {}
	for _, e in ipairs(entries) do items[#items + 1] = { name = e.name, entry = e } end
	self.binBusy = true
	for btn in pairs(self.binButtons) do
		local ldbName = (btn:GetName() or ""):match("^LibDBIcon10_(.+)$")
		if (ldbName and self.ldbNames[ldbName]) or listed[Norm(BinLabel(btn))] or listed[Norm(LooseName(btn))] then
			btn:SetParent(hidden) -- ya está en la lista (sin duplicados)
		else
			items[#items + 1] = { name = LooseName(btn), btn = btn }
		end
	end
	table.sort(items, function(x, y) return Norm(x.name) < Norm(y.name) end)

	self.rows = self.rows or {}
	local cols = math.min(MAXCOLS, math.max(4, #items))
	for i, it in ipairs(items) do
		local r = self.rows[i] or self:CreateRow()
		self.rows[i] = r
		r.entry = it.entry
		r.name = it.name
		local col, row = (i - 1) % cols, math.floor((i - 1) / cols)
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", self.bin, "TOPLEFT", 8 + col * (CELL + CGAP), -26 - row * (CELL + CGAP))
		r:Show()
		r.hl:Hide()
		r.icon:SetShown(it.entry ~= nil)
		r:EnableMouse(it.entry ~= nil)
		if it.entry then SetIcon(r.icon, it.entry.icon, it.entry.coords) end
		local btn = it.btn
		if btn then
			btn.huiRow = r
			btn.huiAppTip = it.name
			btn:SetParent(self.bin)
			btn:ClearAllPoints()
			btn:SetSize(ICON, ICON)
			btn:SetPoint("CENTER", r.icon, "CENTER")
			btn:SetFrameStrata(self.bin:GetFrameStrata())
			btn:SetFrameLevel(r:GetFrameLevel() + 2)
			local pad = (CELL - ICON) / 2
			btn:SetHitRectInsets(-pad, -pad, -pad, -pad)
			btn:Show()
		end
	end
	for i = #items + 1, #self.rows do self.rows[i]:Hide() end
	self.binBusy = false

	local rows = math.max(1, math.ceil(#items / cols))
	self.bin:SetSize(16 + cols * (CELL + CGAP) - CGAP, math.max(60, 26 + rows * (CELL + CGAP) - CGAP + 10))
	self.binCount:SetText(#items > 0 and #items or "")
	if self.binCountCX then self.binCountCX:SetText(#items > 0 and #items or "") end
	self.binEmpty:SetShown(#items == 0)
end

function NV:AdoptButton(btn)
	if self.binButtons[btn] then return end
	self.binButtons[btn] = true
	-- Solo queda su icono: fuera el aro, el disco de fondo y el brillo de
	-- LibDBIcon / del minimapa (el resaltado es el de nuestra fila)
	local icon = btn.icon or btn.Icon
	if not (icon and icon.SetTexCoord) then
		-- Sin campo icon: la textura de ARTWORK más grande
		local area = 0
		for _, r in ipairs({ btn:GetRegions() }) do
			if r:IsObjectType("Texture") and r:GetDrawLayer() == "ARTWORK" then
				local a = (r:GetWidth() or 0) * (r:GetHeight() or 0)
				if a > area then icon, area = r, a end
			end
		end
	end
	if icon then
		for _, r in ipairs({ btn:GetRegions() }) do
			if r ~= icon and r:IsObjectType("Texture") then r:SetAlpha(0) end
		end
		icon:ClearAllPoints()
		icon:SetAllPoints(btn)
		icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	end
	-- En el panel no se arrastran (lo moverían alrededor del minimapa)
	if btn.RegisterForDrag then btn:RegisterForDrag() end
	local hlTex = btn.GetHighlightTexture and btn:GetHighlightTexture()
	if hlTex then hlTex:SetAlpha(0) end
	btn:HookScript("OnEnter", function(b)
		if b.huiRow and b.huiRow.hl then b.huiRow.hl:Show() end
		-- (tras el tooltip del propio addon: si no puso ninguno, su nombre)
		if b.huiAppTip and b:GetParent() == NV.bin then NameTip(b, b.huiAppTip) end
	end)
	btn:HookScript("OnLeave", function(b) if b.huiRow and b.huiRow.hl then b.huiRow.hl:Hide() end end)
	-- La librería intenta recolocarlos alrededor del mapa: los devolvemos al panel
	hooksecurefunc(btn, "SetPoint", function() if not NV.binBusy then NV:QueueBin() end end)
	hooksecurefunc(btn, "SetParent", function(_, parent)
		if parent ~= NV.bin and parent ~= hidden and not NV.binBusy then NV:QueueBin() end
	end)
end

function NV:QueueBin()
	if self.binQueued then return end
	self.binQueued = true
	C_Timer.After(0, function() NV.binQueued = false NV:LayoutBin() end)
end

function NV:ScanButtons()
	for _, source in ipairs({ Minimap, MinimapBackdrop, MinimapCluster }) do
		if source then
			for _, child in ipairs({ source:GetChildren() }) do
				if not self.binButtons[child] and IsAddonButton(child) then
					self:AdoptButton(child)
				end
			end
		end
	end
	self:LayoutBin()
end

function NV:BuildButtonBin()
	self.binButtons = {}
	local bin = HUI:CreatePanel("HardwareUI_MinimapButtons", UIParent, { code = "MB-1", title = "Apps", width = 216, height = 70 })
	bin:SetFrameStrata("DIALOG")
	bin:SetPoint("TOPRIGHT", self.panel, "TOPLEFT", -6, 0)
	bin:Hide()
	self.bin = bin
	self.binEmpty = HUI:CreateText(bin, 8, C.dim)
	self.binEmpty:SetPoint("BOTTOMLEFT", 8, 10)
	self.binEmpty:SetText(L["NINGÚN ADDON CON ACCESO"])

	-- Tecla APPS en la cabecera de NV-1 (con el minimapa en CX-1 se usa la
	-- tecla APPS de CX-1, con su propio contador)
	local cx = HUI.modules.Console
	if cx and cx.appsKey then
		self.binCountCX = HUI:CreateText(cx.appsKey, 7, C.text, true)
		self.binCountCX:SetPoint("TOPRIGHT", 1, 1)
	end
	local key = CreateFrame("Button", nil, self.panel)
	self.appsKeyNV = key
	key:SetSize(52, 14)
	-- El panel está en BACKGROUND y el MinimapCluster (invisible) le queda
	-- encima comiéndose los clics: la tecla va en una capa superior
	key:SetFrameStrata("MEDIUM")
	key:SetFrameLevel(20)
	key:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	key:SetPoint("TOPRIGHT", self.panel, "TOPRIGHT", -6, -4)
	HUI:CreateBackground(key, C.bgHi)
	HUI:CreateBorder(key)
	local label = HUI:CreateText(key, 8, C.text, true)
	label:SetPoint("LEFT", 6, 0)
	label:SetText("APPS")
	self.binCount = HUI:CreateText(key, 8, C.dim, true)
	self.binCount:SetPoint("RIGHT", -5, 0)
	key:SetScript("OnClick", function()
		HUI:Sound("click")
		NV:ScanButtons()
		bin:SetShown(not bin:IsShown())
	end)
	key:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
		GameTooltip:AddLine(L["Accesos de addons"], 1, 1, 1)
		GameTooltip:AddLine(L["Compartimento, LibDataBroker y botones del minimapa"], 0.6, 0.6, 0.6)
		GameTooltip:Show()
	end)
	key:SetScript("OnLeave", GameTooltip_Hide)
	tinsert(UISpecialFrames, "HardwareUI_MinimapButtons") -- ESC lo cierra

	-- Los addons crean sus botones a distintos tiempos: varias pasadas al entrar
	for _, delay in ipairs({ 1, 3, 6, 12, 25 }) do
		C_Timer.After(delay, function() NV:ScanButtons() end)
	end
	local ev = CreateFrame("Frame")
	ev:RegisterEvent("ADDON_LOADED")
	ev:SetScript("OnEvent", function() C_Timer.After(1, function() NV:ScanButtons() end) end)
	local ldb = GetLDB()
	if ldb and ldb.RegisterCallback then
		ldb.RegisterCallback(NV, "LibDataBroker_DataObjectCreated", function() NV:QueueBin() end)
	end
	self:LayoutBin()
end

function NV:UpdateZone()
	local text = (GetMinimapZoneText() or ""):upper()
	local cx = HUI.modules.Console
	for _, fs in ipairs({ self.zone, cx and cx.mapZone }) do
		if fs then
			fs:SetText(text)
			fs:SetTextColor(PvPColor())
		end
	end
end

-- RASTREO (2026-12-10): en Forever el cliente apaga «Buscar minerales» /
-- «Buscar hierbas» al recargar la interfaz. Se recuerda qué rastreo estaba
-- activo (por personaje) y tras /reload se vuelve a encender, fuera de
-- combate. Mientras se restaura no se guarda (el cliente lo da por apagado).
local function TrackInfo(i)
	local ok, a, b, c = pcall(C_Minimap.GetTrackingInfo, i)
	if not ok then return end
	if type(a) == "table" then return a.name, a.active end
	return a, c -- forma antigua: nombre, textura, activo...
end
function NV:SaveTracking()
	if self.restoringTrack or not (C_Minimap and C_Minimap.GetNumTrackingTypes) then return end
	local on = {}
	for i = 1, C_Minimap.GetNumTrackingTypes() or 0 do
		local name, active = TrackInfo(i)
		if name and active then on[name] = true end
	end
	HUI.char.tracking = on
end
function NV:RestoreTracking()
	local want = HUI.char.tracking
	if not (want and next(want) and C_Minimap and C_Minimap.SetTracking) then
		self.restoringTrack = false
		return
	end
	if InCombatLockdown() then self.trackPending = true return end
	for i = 1, C_Minimap.GetNumTrackingTypes() or 0 do
		local name, active = TrackInfo(i)
		if name and want[name] and not active then pcall(C_Minimap.SetTracking, i, true) end
	end
	-- deja que el cliente lo aplique antes de volver a guardar cambios
	C_Timer.After(2, function() NV.restoringTrack = false NV:SaveTracking() end)
end
function NV:WatchTracking()
	if not (C_Minimap and C_Minimap.GetNumTrackingTypes) then return end
	self.restoringTrack = true
	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "MINIMAP_UPDATE_TRACKING", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED")
	ev:SetScript("OnEvent", function(_, event, isLogin, isReload)
		if event == "MINIMAP_UPDATE_TRACKING" then
			NV:SaveTracking()
		elseif event == "PLAYER_REGEN_ENABLED" then
			if NV.trackPending then NV.trackPending = false NV:RestoreTracking() end
		elseif isLogin or isReload then
			NV.restoringTrack = true
			C_Timer.After(3, function() NV:RestoreTracking() end)
		end
	end)
end

function NV:Enable()
	if Minimap then self:Build() end
	self:WatchTracking()
end
