-- Enso · LT-1 Botín
--
--  ● LT-1 LOOT                               [x]
--  [ico] 2 Gold, 14 Silver
--  [ico] Edge of the Vigil                        (color de calidad)
--  [ico] Linen Cloth                         x7
--  5 ITEMS                            [TAKE ALL]
--
-- Sustituye a la ventana de botín de Blizzard. Con botín automático no se abre.
-- Clic = recoger · Mayús+clic = enlazar en el chat · ratón encima = tooltip.

local _, ns = ...
local HUI = ns.HUI
local C, M = HUI.colors, HUI.media

local LT = HUI:NewModule("Loot")

local W, ROW_H, HEAD_H, FOOT_H, PAD = 260, 30, 24, 30, 6

---------------------------------------------------------------------------
-- Filas
---------------------------------------------------------------------------
local function CreateRow(parent)
	local r = CreateFrame("Button", nil, parent)
	r:SetSize(W - PAD * 2, ROW_H - 4)
	r.bg = HUI:CreateBackground(r, C.bgHi)
	r.icon = r:CreateTexture(nil, "ARTWORK")
	r.icon:SetSize(ROW_H - 8, ROW_H - 8)
	r.icon:SetPoint("LEFT", 2, 0)
	r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	r.name = HUI:CreateText(r, 10, C.text, true)
	r.name:SetPoint("LEFT", r.icon, "RIGHT", 8, 0)
	r.name:SetWidth(W - 100)
	r.name:SetJustifyH("LEFT")
	r.qty = HUI:CreateText(r, 10, C.dim, true)
	r.qty:SetPoint("RIGHT", -6, 0)
	r.led = HUI:CreateLED(r, 4)
	r.led:SetPoint("RIGHT", r.qty, "LEFT", -6, 0)
	r.led:SetState("warn")

	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	r:SetScript("OnClick", function(self)
		if IsModifiedClick() and HandleModifiedItemClick(GetLootSlotLink(self.slot)) then return end
		LootSlot(self.slot)
	end)
	r:SetScript("OnEnter", function(self)
		self.bg:SetVertexColor(0.2, 0.2, 0.19, 1)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		local t = GetLootSlotType and GetLootSlotType(self.slot)
		if t == Enum.LootSlotType.Item then
			GameTooltip:SetLootItem(self.slot)
		elseif t == Enum.LootSlotType.Currency then
			GameTooltip:SetLootCurrency(self.slot)
		end
		GameTooltip:Show()
	end)
	r:SetScript("OnLeave", function(self)
		self.bg:SetVertexColor(unpack(C.bgHi))
		GameTooltip_Hide()
	end)
	return r
end

---------------------------------------------------------------------------
-- Ventana
---------------------------------------------------------------------------
function LT:Build()
	local f = HUI:CreatePanel("Enso_Loot", UIParent, { code = "LT-1", title = "Loot", width = W, height = 120 })
	f:SetFrameStrata("HIGH")
	f:Hide()
	self.frame = f

	local close = CreateFrame("Button", nil, f)
	close:SetSize(16, 16)
	close:SetPoint("TOPRIGHT", -5, -4)
	HUI:CreateBackground(close, C.bgHi)
	HUI:CreateBorder(close)
	local x = HUI:CreateText(close, 10, C.text, true)
	x:SetPoint("CENTER", 0, 1)
	x:SetText("×")
	close:SetScript("OnClick", function() CloseLoot() end)

	self.count = HUI:CreateText(f, 8, C.dim)
	self.count:SetPoint("BOTTOMLEFT", PAD + 2, 11)

	local all = CreateFrame("Button", nil, f)
	all:SetSize(84, 20)
	all:SetPoint("BOTTOMRIGHT", -PAD, 6)
	local abg = HUI:CreateBackground(all)
	abg:SetVertexColor(0.2, 0.55, 0.28, 1)
	HUI:CreateBorder(all)
	local at = HUI:CreateText(all, 9, C.text, true)
	at:SetPoint("CENTER")
	at:SetText("TAKE ALL")
	all:SetScript("OnClick", function()
		for i = GetNumLootItems(), 1, -1 do LootSlot(i) end
	end)

	self.rows = {}
	HUI:MakeMovable(f, "loot", { "RIGHT", "RIGHT", -360, 60 }, { label = "LT-1  ·  LOOT WINDOW" })
	HUI:FadeOnShow(f)
end

function LT:Fill()
	local n = GetNumLootItems()
	local shown = 0
	for i = 1, n do
		local icon, name, qty, _, quality, locked = GetLootSlotInfo(i)
		if icon then
			shown = shown + 1
			local r = self.rows[shown] or CreateRow(self.frame)
			self.rows[shown] = r
			r.slot = i
			r:ClearAllPoints()
			r:SetPoint("TOPLEFT", self.frame, "TOPLEFT", PAD, -(HEAD_H + (shown - 1) * ROW_H))
			r.icon:SetTexture(icon)
			r.name:SetText(name and name:gsub("\n", ", ") or "")
			local col = quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
			if col then r.name:SetTextColor(col.r, col.g, col.b) else r.name:SetTextColor(unpack(C.text)) end
			r.qty:SetText((qty and qty > 1) and ("x" .. qty) or "")
			r.icon:SetDesaturated(locked and true or false)
			r.led:SetShown(GetLootSlotType and GetLootSlotType(i) == Enum.LootSlotType.Item
				and select(7, GetLootSlotInfo(i)) and true or false) -- objeto de misión
			r:Show()
		end
	end
	for i = shown + 1, #self.rows do self.rows[i]:Hide() end
	self.count:SetText(shown .. (shown == 1 and " ITEM" or " ITEMS"))
	self.frame:SetHeight(HEAD_H + math.max(1, shown) * ROW_H + FOOT_H)
	return shown
end

function LT:Enable()
	self:Build()

	-- La ventana de Blizzard deja de abrirse
	if LootFrame then LootFrame:UnregisterAllEvents() end

	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "LOOT_OPENED", "LOOT_SLOT_CLEARED", "LOOT_SLOT_CHANGED", "LOOT_CLOSED")
	ev:SetScript("OnEvent", function(_, event, arg1)
		if event == "LOOT_OPENED" then
			if arg1 then return end -- botín automático
			if LT:Fill() > 0 then LT.frame:Show() end
		elseif event == "LOOT_CLOSED" then
			LT.frame:Hide()
		elseif LT.frame:IsShown() then
			if LT:Fill() == 0 then CloseLoot() end
		end
	end)
	-- Cerrar la ventana = cerrar el botín (como la de Blizzard)
	self.frame:SetScript("OnHide", function() if HUI.db.locked then CloseLoot() end end)
end

-- En modo desbloqueado se muestra vacía para poder colocarla
function LT:OnLockChanged(locked)
	if not self.frame then return end
	if not locked then
		self:Fill()
		self.frame:Show()
	elseif GetNumLootItems() == 0 then
		self.frame:Hide()
	end
end
