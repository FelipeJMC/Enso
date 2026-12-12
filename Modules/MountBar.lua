-- HardwareUI · MT-1 Monturas de utilidad
--
--  ● MT-1 MOUNT
--  [AH][VEN]
--
-- Barra pequeña y movible con 2 accesos directos: la montura con subasta y la
-- de vendedor/reparar. Se rellenan solas con la primera montura de utilidad que
-- tengas (Brutosaurio, Yak, Mamut...). Para cambiarlas:
--   · arrastra una montura (diario de monturas), un objeto o un hechizo encima
--   · clic derecho = menú: tus monturas de utilidad, "la montura actual", vaciar
-- Clic izquierdo = montar (si ya vas montado, desmonta; nunca en pleno vuelo).
-- Botones SEGUROS: se reconfiguran solo fuera de combate.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

-- Forever (contenido clásico): no hay monturas de subasta ni de vendedor
if HUI.IS_FOREVER then return end

local MT = HUI:NewModule("MountBar")

local SIZE, GAP = 36, 4

-- Monturas de utilidad por hechizo (el ID de montura se obtiene en el juego;
-- si alguna no existe en un cliente simplemente se ignora)
local AH_MOUNTS     = { 465235, 264058 }                        -- Brutosaurio dorado del comerciante, Brutosaurio de caravana poderoso
local VENDOR_MOUNTS = { 122708, 61425, 61447, 264058, 465235 }  -- Yak de expedición, Mamut de tundra (A/H), Brutosaurios
local ROLES = {
	{ key = "AH",  label = "AH",  title = L["SUBASTA"],          presets = AH_MOUNTS },
	{ key = "VEN", label = "VEN", title = L["VENDEDOR / REPARAR"], presets = VENDOR_MOUNTS },
}

---------------------------------------------------------------------------
-- Datos
---------------------------------------------------------------------------
local function DB()
	HUI.db.mountbar = HUI.db.mountbar or {}
	HUI.db.mountbar.slots = HUI.db.mountbar.slots or {}
	return HUI.db.mountbar
end

local function SpellName(id)
	if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(id) end
	return GetSpellInfo and (GetSpellInfo(id))
end

local function SpellIcon(id)
	if C_Spell and C_Spell.GetSpellTexture then return C_Spell.GetSpellTexture(id) end
	return GetSpellTexture and GetSpellTexture(id)
end

local function MountInfo(mountID)
	if not (C_MountJournal and C_MountJournal.GetMountInfoByID and mountID) then return end
	local name, spellID, icon, isActive, isUsable, _, _, _, _, _, isCollected = C_MountJournal.GetMountInfoByID(mountID)
	if not name then return end
	return { name = name, spellID = spellID, icon = icon, active = isActive, usable = isUsable, collected = isCollected }
end

local function MountFromSpell(spellID)
	if C_MountJournal and C_MountJournal.GetMountFromSpell then
		return C_MountJournal.GetMountFromSpell(spellID)
	end
end

-- Monturas de utilidad que tienes para un papel
local function OwnedPresets(role)
	local out = {}
	for _, sid in ipairs(role.presets) do
		local id = MountFromSpell(sid)
		local info = MountInfo(id)
		if info and info.collected then out[#out + 1] = { kind = "mount", id = id, name = info.name } end
	end
	return out
end

local function ActiveMount()
	if not (C_MountJournal and C_MountJournal.GetMountIDs) then return end
	for _, id in ipairs(C_MountJournal.GetMountIDs()) do
		local info = MountInfo(id)
		if info and info.active then return id, info end
	end
end

-- { name, icon, active } de lo asignado
local function Resolve(slot)
	if not slot then return end
	if slot.kind == "mount" then
		local info = MountInfo(slot.id)
		if info then return info.name, info.icon, info.active, info.spellID end
	elseif slot.kind == "spell" then
		local name = SpellName(slot.id)
		if name then return name, SpellIcon(slot.id) end
	elseif slot.kind == "item" then
		local name = C_Item.GetItemNameByID and C_Item.GetItemNameByID(slot.id) or ("item:" .. slot.id)
		return name, C_Item.GetItemIconByID and C_Item.GetItemIconByID(slot.id)
	end
end

---------------------------------------------------------------------------
-- Botones
---------------------------------------------------------------------------
local function Assign(i, slot)
	if InCombatLockdown() then HUI:Print(L["MT-1: no se puede cambiar en combate."]) return end
	DB().slots[i] = slot or false
	MT:Rebuild()
end

-- Lo que hay en el cursor → { kind, id }
local function FromCursor()
	local kind, a, b, c = GetCursorInfo()
	if kind == "mount" then
		-- Según el cliente llega el ID de montura o el índice del diario
		if MountInfo(a) then return { kind = "mount", id = a } end
		if MountInfo(b) then return { kind = "mount", id = b } end
	elseif kind == "item" then
		return { kind = "item", id = a }
	elseif kind == "spell" then
		local sid = c or b
		if type(sid) == "number" then
			local mid = MountFromSpell(sid)
			if mid and MountInfo(mid) then return { kind = "mount", id = mid } end
			return { kind = "spell", id = sid }
		end
	end
end

local function OpenMenu(b)
	local role, i = b.role, b.index
	if not (MenuUtil and MenuUtil.CreateContextMenu) then
		HUI:Print(L["MT-1: arrastra una montura, objeto o hechizo encima del botón para asignarlo."])
		return
	end
	MenuUtil.CreateContextMenu(b, function(_, root)
		root:CreateTitle(HUI:ShowCode("MT-1") .. " · " .. role.title)
		for _, p in ipairs(OwnedPresets(role)) do
			root:CreateButton(p.name, function() Assign(i, { kind = "mount", id = p.id }) end)
		end
		local aid, ainfo = ActiveMount()
		if aid then
			root:CreateButton(L["Montura actual: "] .. ainfo.name, function() Assign(i, { kind = "mount", id = aid }) end)
		end
		root:CreateDivider()
		root:CreateButton(L["Vaciar"], function() Assign(i, false) end)
		root:CreateTitle(L["Arrastra una montura, objeto o hechizo al botón"])
	end)
end

local function ShowTip(b)
	GameTooltip:SetOwner(b, "ANCHOR_TOP")
	local slot = DB().slots[b.index]
	local sid = slot and slot.kind == "mount" and select(4, Resolve(slot))
	if sid then
		GameTooltip:SetSpellByID(sid)
	elseif slot and slot.kind == "spell" then
		GameTooltip:SetSpellByID(slot.id)
	elseif slot and slot.kind == "item" then
		GameTooltip:SetItemByID(slot.id)
	else
		GameTooltip:AddLine(L["Vacío"], 0.6, 0.6, 0.6)
	end
	GameTooltip:AddLine(HUI:ShowCode("MT-1") .. " · " .. b.role.title, 1, 0.82, 0.1)
	GameTooltip:AddLine(L["Clic derecho: elegir · Arrastra una montura encima para cambiarla"], 0.6, 0.6, 0.6, true)
	GameTooltip:Show()
end

local function CreateButton(parent, i)
	local b = CreateFrame("Button", "HardwareUI_MountBar" .. i, parent, "SecureActionButtonTemplate")
	b:SetSize(SIZE, SIZE)
	b:RegisterForClicks("AnyUp")
	b:SetAttribute("useOnKeyDown", false)
	b.index, b.role = i, ROLES[i]
	HUI:CreateBackground(b, C.bgHi)
	HUI:CreateBorder(b)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetPoint("TOPLEFT", 1, -1)
	b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(C.ink[1], C.ink[2], C.ink[3], 0.14)
	b.label = b:CreateFontString(nil, "OVERLAY")
	b.label:SetFont(M.fontBold, HUI:FS(9), "OUTLINE")
	b.label:SetPoint("BOTTOMLEFT", 3, 3)
	b.label:SetText(b.role.label)
	b.plus = HUI:CreateText(b, 16, C.dim, true)
	b.plus:SetPoint("CENTER", 0, 3)
	b.plus:SetText("+")

	b:SetScript("OnEnter", ShowTip)
	b:SetScript("OnLeave", GameTooltip_Hide)
	b:SetScript("PostClick", function(self, button)
		if button == "RightButton" then OpenMenu(self) end
	end)
	local function Drop(self)
		local slot = FromCursor()
		if slot then
			ClearCursor()
			Assign(self.index, slot)
		end
	end
	b:SetScript("OnReceiveDrag", Drop)
	return b
end

---------------------------------------------------------------------------
-- Construcción
---------------------------------------------------------------------------
function MT:AutoFill()
	local slots = DB().slots
	for i, role in ipairs(ROLES) do
		if slots[i] == nil then
			local first = OwnedPresets(role)[1]
			-- Si una montura vale para los dos papeles, no repetirla
			if first and i > 1 and slots[1] and slots[1].id == first.id then first = OwnedPresets(role)[2] or first end
			if first then slots[i] = { kind = "mount", id = first.id } end
		end
	end
end

function MT:Rebuild()
	if InCombatLockdown() then self.pending = true return end
	self.pending = false
	self:AutoFill()
	local slots = DB().slots
	for i, b in ipairs(self.buttons) do
		local slot = slots[i]
		local name, icon = Resolve(slot)
		if slot and name then
			if slot.kind == "mount" then
				local sid = select(4, Resolve(slot))
				local sname = (sid and SpellName(sid)) or name
				b:SetAttribute("type1", "macro")
				b:SetAttribute("macrotext1", "/cast [nomounted] " .. sname .. "\n/dismount [mounted,noflying]")
			elseif slot.kind == "spell" then
				b:SetAttribute("type1", "spell")
				b:SetAttribute("spell1", slot.id)
			else
				b:SetAttribute("type1", "item")
				b:SetAttribute("item1", "item:" .. slot.id)
			end
			b.icon:SetTexture(icon)
			b.icon:Show()
			b.plus:Hide()
		else
			b:SetAttribute("type1", nil)
			b.icon:Hide()
			b.plus:Show()
		end
	end
	self:Paint()
end

-- Borde verde en la montura que llevas
function MT:Paint()
	local slots = DB().slots
	for i, b in ipairs(self.buttons) do
		local _, _, active = Resolve(slots[i])
		for _, t in ipairs(b.huiBorder or {}) do t:SetVertexColor(unpack(active and C.led or C.border)) end
	end
end

function MT:Enable()
	local w = #ROLES * (SIZE + GAP) - GAP + 12
	local p = HUI:CreatePanel("HardwareUI_MountBar", UIParent, { code = "MT-1", title = "Mount", width = math.max(w, 96), height = SIZE + 30 })
	p:SetFrameStrata("LOW")
	self.panel = p

	self.buttons = {}
	for i = 1, #ROLES do
		local b = CreateButton(p, i)
		local x0 = math.floor((p:GetWidth() - (w - 12)) / 2) -- centrados si la cabecera ensanchó el panel
		b:SetPoint("TOPLEFT", p, "TOPLEFT", x0 + (i - 1) * (SIZE + GAP), -22)
		self.buttons[i] = b
	end

	HUI:MakeMovable(p, "mountbar", { "BOTTOMLEFT", "BOTTOMLEFT", 20, 480 }, { label = "MT-1  ·  MOUNT" })
	RegisterStateDriver(p, "visibility", "[petbattle] hide; show")

	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "PLAYER_ENTERING_WORLD", "NEW_MOUNT_ADDED", "COMPANION_LEARNED", "PLAYER_REGEN_ENABLED",
		"PLAYER_MOUNT_DISPLAY_CHANGED", "COMPANION_UPDATE", "GET_ITEM_INFO_RECEIVED")
	ev:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_MOUNT_DISPLAY_CHANGED" or event == "COMPANION_UPDATE" then
			MT:Paint()
		elseif event == "PLAYER_REGEN_ENABLED" then
			if MT.pending then MT:Rebuild() end
		else
			MT:Rebuild()
		end
	end)

	HUI:RegisterCommand("monturas", L["monturas: 'reset' vuelve a elegir las monturas de MT-1"], function(arg)
		if arg == "reset" then
			DB().slots = {}
			MT:Rebuild()
			HUI:Print(L["MT-1: monturas elegidas de nuevo."])
		end
	end)
	self:Rebuild()
end
