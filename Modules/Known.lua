-- HardwareUI · YC-1 "Ya lo conoces" en el vendedor
--
-- En la ventana del vendedor, las recetas, monturas, juguetes, mascotas y
-- apariencias que ya aprendiste se ven con el icono teñido de verde (sin
-- brillo). Se lee la línea "Ya conocido" del tooltip del objeto
-- (C_TooltipInfo), así que vale para cualquier tipo de objeto que la tenga.
-- Configuración > UTILITIES.

local _, ns = ...
local HUI = ns.HUI

local YC = HUI:NewModule("Known")

local KNOWN = ITEM_SPELL_KNOWN or "Already known"
local cache = {} -- link → true/false (se vacía al aprender algo)

local function IsKnown(index)
	local link = GetMerchantItemLink(index)
	if not link then return false end
	if cache[link] ~= nil then return cache[link] end
	if not (C_TooltipInfo and C_TooltipInfo.GetMerchantItem) then return false end
	local ok, data = pcall(C_TooltipInfo.GetMerchantItem, index)
	local known = false
	if ok and data and data.lines then
		for _, line in ipairs(data.lines) do
			local t = line.leftText
			if type(t) == "string" and not (issecretvalue and issecretvalue(t)) and t == KNOWN then
				known = true
				break
			end
		end
		cache[link] = known
	end
	return known
end

function YC:Paint()
	if not MerchantFrame or not MerchantFrame:IsShown() then return end
	if MerchantFrame.selectedTab and MerchantFrame.selectedTab ~= 1 then return end -- recompra: nada
	local per = MERCHANT_ITEMS_PER_PAGE or 10
	local page = MerchantFrame.page or 1
	for i = 1, per do
		local index = (page - 1) * per + i
		local btn = _G["MerchantItem" .. i .. "ItemButton"]
		if btn and btn:IsShown() and index <= (GetMerchantNumItems() or 0) and IsKnown(index) then
			if SetItemButtonTextureVertexColor then SetItemButtonTextureVertexColor(btn, 0.35, 0.85, 0.45) end
			if SetItemButtonNormalTextureVertexColor then SetItemButtonNormalTextureVertexColor(btn, 0.35, 0.85, 0.45) end
		end
	end
end

function YC:Enable()
	if not MerchantFrame_UpdateMerchantInfo then return end
	hooksecurefunc("MerchantFrame_UpdateMerchantInfo", function() YC:Paint() end)
	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "NEW_RECIPE_LEARNED", "NEW_MOUNT_ADDED", "NEW_PET_ADDED", "NEW_TOY_ADDED",
		"TRANSMOG_COLLECTION_UPDATED", "LEARNED_SPELL_IN_TAB", "SPELLS_CHANGED")
	ev:SetScript("OnEvent", function() wipe(cache) end)
end
