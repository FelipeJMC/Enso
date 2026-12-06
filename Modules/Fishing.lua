-- HardwareUI · Pesca con doble clic (solo WoW Forever)
--
-- Con una caña en la mano, un doble clic derecho rápido sobre el mundo lanza
-- Pescar. Cómo: al detectar el segundo clic se ata, solo para esa pulsación,
-- el botón derecho del ratón a un botón SEGURO que lanza Pescar; al soltar se
-- desata. Nunca en combate, ni con el ratón sobre una unidad, ni canalizando.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L

if not HUI.IS_FOREVER then return end

local FI = HUI:NewModule("Fishing")

local DOUBLE = 0.4   -- segundos máximos entre los dos clics
local DISARM = 1     -- si no llega el soltar, se desata igual
local FISHING_RANKS = { 18248, 7732, 7731, 7620 } -- de mayor a menor
local POLE_SUBCLASS = (Enum.ItemWeaponSubclass and Enum.ItemWeaponSubclass.Fishingpole) or 20

local function PoleInHand()
	local id = GetInventoryItemID("player", 16)
	if not id then return false end
	local _, _, _, _, _, classID, subID = C_Item.GetItemInfoInstant(id)
	return classID == 2 and subID == POLE_SUBCLASS
end

local function FishingName()
	for _, id in ipairs(FISHING_RANKS) do
		local known = (IsPlayerSpell and IsPlayerSpell(id)) or (IsSpellKnown and IsSpellKnown(id))
		if known then
			return (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)) or (GetSpellInfo and GetSpellInfo(id))
		end
	end
end

function FI:Enable()
	local owner = CreateFrame("Frame")
	local b = CreateFrame("Button", "HardwareUI_FishingButton", UIParent, "SecureActionButtonTemplate")
	b:SetSize(1, 1)
	b:SetPoint("TOPLEFT", UIParent, "BOTTOMRIGHT", 10, -10) -- fuera de la pantalla
	b:RegisterForClicks("AnyUp", "AnyDown")
	b:SetAttribute("useOnKeyDown", false)
	b:SetAttribute("type", "spell")

	local armed, armedAt, last = false, 0, 0
	local function Disarm()
		if not armed or InCombatLockdown() then return end
		armed = false
		ClearOverrideBindings(owner)
	end
	b:SetScript("PostClick", function(_, _, down) if not down then Disarm() end end)

	WorldFrame:HookScript("OnMouseDown", function(_, button)
		if button ~= "RightButton" or (HUI.db.fishing and HUI.db.fishing.doubleClick == false) then return end
		local now = GetTime()
		local double = now - last < DOUBLE
		last = double and 0 or now
		if not double or InCombatLockdown() or UnitExists("mouseover") or UnitChannelInfo("player") or not PoleInHand() then
			return
		end
		local name = FishingName()
		if not name then return end
		b:SetAttribute("spell", name)
		SetOverrideBindingClick(owner, true, "BUTTON2", "HardwareUI_FishingButton")
		armed, armedAt = true, now
		C_Timer.After(DISARM, function() if armed and GetTime() - armedAt >= DISARM - 0.05 then Disarm() end end)
	end)

	local ev = CreateFrame("Frame")
	ev:RegisterEvent("PLAYER_REGEN_ENABLED")
	ev:SetScript("OnEvent", Disarm) -- si el combate empezó justo armado, se desata al salir

	HUI:RegisterCommand("pesca", L["pesca: activa / desactiva el doble clic derecho para pescar"], function()
		HUI.db.fishing = HUI.db.fishing or {}
		HUI.db.fishing.doubleClick = HUI.db.fishing.doubleClick == false
		HUI:Print(L["Pesca con doble clic: "] .. (HUI.db.fishing.doubleClick and L["activada"] or L["desactivada"]))
	end)
end
