-- HardwareUI · DM-1 Integración con el medidor de daño de Blizzard (Midnight)
--
-- No lo sustituimos: le damos el aspecto de la UI.
--   · ventanas con fondo oscuro y borde de 1px (sin la barra de cabecera)
--   · barras planas (se mantiene el color de clase de Blizzard)
--   · textos con la fuente de la UI
-- Posición y tamaño: Edit Mode, como siempre.
--
-- Igual que con el Cooldown Manager: nunca llamamos a funciones del medidor
-- ni leemos sus datos (pueden ser secretos); solo texturas y fuentes, y cada
-- elemento dentro de un pcall.

local _, ns = ...
local HUI = ns.HUI
local C, M = HUI.colors, HUI.media

local DM = HUI:NewModule("DamageMeter")

local skinned = setmetatable({}, { __mode = "k" })

local function Font(fs, bold)
	if not fs or not fs.GetFont then return end
	local _, size = fs:GetFont()
	fs:SetFont(bold and M.fontBold or M.font, size or 12, "")
	fs:SetShadowOffset(1, -1)
end

local function SkinEntry(entry)
	if not entry or skinned[entry] then return end
	skinned[entry] = true
	pcall(function()
		local bar = entry.StatusBar
		if bar then
			bar:SetStatusBarTexture(M.white)
			-- Relleno de color de clase más apagado (el texto se lee mejor)
			local fill = bar:GetStatusBarTexture()
			if fill then fill:SetAlpha(0.6) end
			if bar.Background then HUI:KillTexture(bar.Background) end
			if bar.BackgroundEdge then HUI:KillTexture(bar.BackgroundEdge) end
			local bg = bar:CreateTexture(nil, "BACKGROUND", nil, -8)
			bg:SetAllPoints()
			bg:SetTexture(M.white)
			bg:SetVertexColor(unpack(C.bgHi))
			Font(bar.Name, true)
			Font(bar.Value, true)
		end
		Font(entry.Name, true)
		Font(entry.Value, true)
	end)
end

-- Botón de la cabecera de Blizzard → tecla plana con icono propio
local function SkinHeaderButton(btn, icon)
	if not btn or skinned[btn] then return end
	skinned[btn] = true
	pcall(function()
		HUI:StripTextures(btn)
		for _, k in ipairs({ "Background", "Arrow", "Icon" }) do
			if btn[k] and btn[k].SetAlpha then HUI:KillTexture(btn[k]) end
		end
		HUI:CreateBackground(btn, C.bgHi)
		HUI:CreateBorder(btn)
		if icon then
			local i = HUI:CreateIcon(btn, icon, 11, C.text, "OVERLAY")
			i:SetPoint("CENTER")
		end
	end)
end

local function SkinWindow(w)
	if not w or skinned[w] then return end
	skinned[w] = true
	pcall(function()
		if w.Header then HUI:KillTexture(w.Header) end
		local mc = w.MinimizeContainer
		if mc and mc.Background then HUI:KillTexture(mc.Background) end
		HUI:CreateBackground(w) -- panel: redondeado + sombra (según Configuración > Style)
		HUI:CreateBorder(w)
		Font(w.SessionTimer, true)
		if w.SessionDropdown then
			SkinHeaderButton(w.SessionDropdown)
			Font(w.SessionDropdown.SessionName, true)
		end
		if w.DamageMeterTypeDropdown then
			SkinHeaderButton(w.DamageMeterTypeDropdown, nil)
			local tn = w.DamageMeterTypeDropdown.TypeName
			Font(tn, true)
			if tn then tn:SetTextColor(unpack(C.text)) end
			local arrow = HUI:CreateIcon(w.DamageMeterTypeDropdown, "chevron_down", 10, C.dim, "OVERLAY")
			arrow:SetPoint("LEFT", 4, 0)
		end
		SkinHeaderButton(w.SettingsDropdown, "settings")
		SkinHeaderButton(w.MinimizeButton, "chevron_up")

		-- Pestaña "● DM-1 DAMAGE" encima de la ventana (como en el video)
		if HUI.noCodes then
			-- ALEGRE: etiqueta de color en vez de la pestaña con LED · ESTELAR:
			-- pestaña que sobresale, montada sobre el borde de arriba
			local tag = HUI:StyleTag(w, "DM-1", "Damage")
			tag:ClearAllPoints()
			if HUI.isEstelar then tag:SetPoint("BOTTOMLEFT", w, "TOPLEFT", 12, -2)
			else tag:SetPoint("BOTTOMLEFT", w, "TOPLEFT", 0, 2) end
			if mc then SkinEntry(mc.LocalPlayerEntry) end
			return
		end
		local tab = CreateFrame("Frame", nil, w)
		tab:SetSize(110, 18)
		tab:SetPoint("BOTTOMLEFT", w, "TOPLEFT", 0, 2)
		HUI:CreateBackground(tab)
		HUI:CreateBorder(tab)
		local led = HUI:CreateLED(tab)
		led:SetPoint("LEFT", 7, 0)
		local code = HUI:CreateText(tab, 9, C.text, true)
		code:SetPoint("LEFT", led, "RIGHT", 5, 0)
		code:SetText(HUI:ShowCode("DM-1"))
		local title = HUI:CreateText(tab, 9, C.dim)
		title:SetPoint("LEFT", code, "RIGHT", 5, 0)
		title:SetText(HUI.noCodes and "" or "DAMAGE") -- ALEGRE: el nombre ya lo dice
		if mc then SkinEntry(mc.LocalPlayerEntry) end
	end)
end

-- Recorre ventanas y filas visibles (las nuevas también se enganchan abajo)
function DM:Scan()
	local root = DamageMeter
	if not root then return end
	for _, w in ipairs({ root:GetChildren() }) do
		if w.MinimizeContainer or w.Header then
			SkinWindow(w)
			local sb = w.MinimizeContainer and w.MinimizeContainer.ScrollBox
			if sb and sb.ForEachFrame then
				pcall(sb.ForEachFrame, sb, SkinEntry)
			end
		end
	end
end

function DM:Hook()
	if self.hooked or not DamageMeter then return end
	self.hooked = true
	-- Filas creadas a partir de ahora: se estilizan al actualizar su barra
	for _, mixin in ipairs({ DamageMeterEntryMixin, DamageMeterSourceEntryMixin, DamageMeterSpellEntryMixin }) do
		if type(mixin) == "table" and type(mixin.UpdateStatusBar) == "function" then
			hooksecurefunc(mixin, "UpdateStatusBar", SkinEntry)
		end
	end
	self:Scan()
	-- Ventanas nuevas o filas que se nos escapen: repaso suave cada segundo
	C_Timer.NewTicker(1, function() DM:Scan() end)
end

function DM:Enable()
	self:Hook()
	if not self.hooked then
		local f = CreateFrame("Frame")
		f:RegisterEvent("ADDON_LOADED")
		f:SetScript("OnEvent", function(self, _, addon)
			if addon == "Blizzard_DamageMeter" then
				self:UnregisterAllEvents()
				DM:Hook()
			end
		end)
	end
end
