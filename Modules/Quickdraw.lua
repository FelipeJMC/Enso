-- HardwareUI · QD-1 Quickdraw (anillo de acciones)
--
--            ◆
--        ◆       ◆
--      ◆   HOGAR   ◆        mantén la tecla · apunta a un rombo · suelta
--        ◆       ◆          = se usa. Soltar sin apuntar = nada.
--            ◆
--
-- Atajo: Opciones > Atajos > AddOns > "QUICKDRAW (MANTENER)" (o HUB-1 > KEYBINDS).
-- Es un botón SEGURO: funciona en combate. El atajo hace clic al pulsar
-- (abre el anillo) y al soltar (copia la acción del rombo bajo el ratón y la
-- usa); todo en código restringido de Blizzard (SecureHandlerWrapScript).
-- Rellenar: /hui qd → anillo fijo; arrastra hechizos, objetos, macros,
-- monturas o juguetes a los rombos · clic derecho = vaciar · ESC = cerrar.
-- Se guarda por personaje (HUI.char.quickdraw). Fuera de combate.
-- Implementación propia (idea estudiada en EllesmereUI; sin copiar código).

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local QD = HUI:NewModule("Quickdraw")

local TEX = M.path .. [[Textures\]]
local N, R, S = 8, 96, 46
local DARK = { 0.045, 0.05, 0.058, 1 }
local ATTRS = { "type", "spell", "item", "macro", "macrotext" }

---------------------------------------------------------------------------
-- Contenido de cada rombo
---------------------------------------------------------------------------
local function SpellName(id) return C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id) or GetSpellInfo(id) end
local function SpellIcon(id) return C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(id) or GetSpellTexture(id) end

-- { kind, id } → atributos, icono y nombre
local function Resolve(e)
	if not e then return nil end
	if e.kind == "spell" then
		local name = SpellName(e.id)
		return { type = "spell", spell = name or e.id }, SpellIcon(e.id), name
	elseif e.kind == "item" then
		local name = C_Item.GetItemNameByID(e.id)
		return { type = "item", item = "item:" .. e.id }, C_Item.GetItemIconByID(e.id), name
	elseif e.kind == "macro" then
		local name, icon = GetMacroInfo(e.id)
		if not name then return nil end
		return { type = "macro", macro = e.id }, icon, name
	elseif e.kind == "mount" and C_MountJournal then
		local name, spellID, icon = C_MountJournal.GetMountInfoByID(e.id)
		if not name then return nil end
		return { type = "spell", spell = SpellName(spellID) or name }, icon, name
	end
end

---------------------------------------------------------------------------
-- Construcción
---------------------------------------------------------------------------
function QD:Build()
	local header = CreateFrame("Frame", "HardwareUI_QuickdrawHeader", UIParent, "SecureHandlerBaseTemplate")
	self.header = header

	-- Anillo (protegido: se muestra/oculta desde el código restringido)
	local ring = CreateFrame("Frame", "HardwareUI_QuickdrawRing", UIParent, "SecureHandlerBaseTemplate")
	ring:SetSize(R * 2 + S, R * 2 + S)
	ring:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	ring:SetFrameStrata("DIALOG")
	ring:Hide()
	self.ring = ring
	header:SetFrameRef("ring", ring)

	local center = HUI:TacFont(HUI:CreateText(ring, 12, C.text, true), 13)
	center:SetPoint("CENTER")
	self.center = center
	local hint = HUI:CreateText(ring, 9, C.dim)
	hint:SetPoint("TOP", center, "BOTTOM", 0, -4)
	self.hint = hint

	self.slots = {}
	for i = 1, N do
		local a = math.rad(90 - (i - 1) * 360 / N)
		local b = CreateFrame("Button", "HardwareUI_QuickdrawSlot" .. i, ring, "SecureActionButtonTemplate")
		b:SetSize(S, S)
		b:SetPoint("CENTER", ring, "CENTER", math.cos(a) * R, math.sin(a) * R)
		b:RegisterForClicks("LeftButtonUp") -- (el derecho vacía en el modo de rellenar)
		b:RegisterForDrag("LeftButton")
		b.index = i
		local function D(size, sub, col)
			local t = b:CreateTexture(nil, "BACKGROUND", nil, sub)
			t:SetTexture(TEX .. "diamond.tga")
			t:SetSize(size, size)
			t:SetPoint("CENTER")
			t:SetVertexColor(unpack(col))
			return t
		end
		D(S, 1, DARK)
		b.border = D(S - 4, 2, C.border)
		b.inner = D(S - 8, 3, C.bgHi)
		b.icon = b:CreateTexture(nil, "ARTWORK")
		b.icon:SetSize(S - 8, S - 8)
		b.icon:SetPoint("CENTER")
		local m = b:CreateMaskTexture()
		m:SetTexture(TEX .. "diamond.tga", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		m:SetAllPoints(b.inner)
		b.icon:AddMaskTexture(m)
		b:SetScript("OnEnter", function(self)
			self.border:SetVertexColor(unpack(C.accent))
			QD.center:SetText(self.label or "")
		end)
		b:SetScript("OnLeave", function(self)
			self.border:SetVertexColor(unpack(C.border))
			QD.center:SetText("")
		end)
		-- Rellenar (modo /hui qd, fuera de combate)
		b:SetScript("OnReceiveDrag", function(self) QD:Drop(self.index) end)
		b:HookScript("OnMouseUp", function(self, button)
			if QD.editing and GetCursorInfo() then QD:Drop(self.index) return end
			if QD.editing and button == "RightButton" then QD:Set(self.index, nil) end
		end)
		header:SetFrameRef("slot" .. i, b)
		self.slots[i] = b
	end

	-- Botón del atajo: clic al pulsar (abre) y al soltar (usa el rombo apuntado)
	local btn = CreateFrame("Button", "HardwareUI_Quickdraw", UIParent, "SecureActionButtonTemplate")
	btn:RegisterForClicks("AnyDown", "AnyUp")
	btn:SetAttribute("useOnKeyDown", false)
	btn:SetAttribute("_n", N)
	self.btn = btn
	SecureHandlerWrapScript(btn, "OnClick", header, [[
		local ring = owner:GetFrameRef("ring")
		if down then
			self:SetAttribute("type", nil)
			ring:Show()
			return false
		end
		local pick
		for i = 1, self:GetAttribute("_n") do
			local s = owner:GetFrameRef("slot" .. i)
			if s and s:IsVisible() and s:IsUnderMouse(true) and s:GetAttribute("type") then
				pick = s
				break
			end
		end
		ring:Hide()
		if not pick then return false end
		self:SetAttribute("type", pick:GetAttribute("type"))
		self:SetAttribute("spell", pick:GetAttribute("spell"))
		self:SetAttribute("item", pick:GetAttribute("item"))
		self:SetAttribute("macro", pick:GetAttribute("macro"))
		self:SetAttribute("macrotext", pick:GetAttribute("macrotext"))
	]])

	-- ESC cierra el modo de rellenar
	ring:SetScript("OnHide", function()
		if QD.editing then QD:SetEditing(false) end
	end)
end

function QD:Apply()
	if InCombatLockdown() then self.pending = true return end
	self.pending = false
	local list = HUI.char.quickdraw or {}
	for i, b in ipairs(self.slots) do
		local attrs, icon, name = Resolve(list[i])
		for _, k in ipairs(ATTRS) do b:SetAttribute(k, attrs and attrs[k] or nil) end
		b.icon:SetTexture(icon)
		b.icon:SetShown(icon ~= nil)
		b.label = name and name:upper() or nil
	end
end

function QD:Set(i, entry)
	if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
	HUI.char.quickdraw = HUI.char.quickdraw or {}
	HUI.char.quickdraw[i] = entry
	self:Apply()
end

function QD:Drop(i)
	if InCombatLockdown() then return end
	local kind, a, b, c = GetCursorInfo()
	local entry
	if kind == "spell" then
		entry = { kind = "spell", id = c or (b and select(2, GetSpellBookItemInfo and GetSpellBookItemInfo(a, b))) }
		if not entry.id then entry = nil end
	elseif kind == "item" then entry = { kind = "item", id = a }
	elseif kind == "macro" then entry = { kind = "macro", id = a }
	elseif kind == "mount" then entry = { kind = "mount", id = a }
	elseif kind == "companion" then entry = nil
	end
	ClearCursor()
	if entry then self:Set(i, entry) end
end

function QD:SetEditing(on)
	if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
	self.editing = on
	self.hint:SetText(on and L["arrastra aquí · clic derecho: vaciar · ESC"] or "")
	if on then
		self.ring:Show()
		tinsert(UISpecialFrames, "HardwareUI_QuickdrawRing")
	else
		for i = #UISpecialFrames, 1, -1 do
			if UISpecialFrames[i] == "HardwareUI_QuickdrawRing" then table.remove(UISpecialFrames, i) end
		end
		if self.ring:IsShown() then self.ring:Hide() end
	end
end

function QD:Enable()
	self:Build()
	self:Apply()
	_G["BINDING_NAME_CLICK HardwareUI_Quickdraw:LeftButton"] = L["QUICKDRAW (MANTENER)"]
	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD", "UPDATE_MACROS", "GET_ITEM_INFO_RECEIVED")
	ev:SetScript("OnEvent", function(_, event)
		if event ~= "PLAYER_REGEN_ENABLED" or QD.pending then QD:Apply() end
	end)
	HUI:RegisterCommand("qd", L["QD-1: rellenar el anillo de acciones (arrastra a los rombos)"], function()
		QD:SetEditing(not QD.editing)
	end)
end
