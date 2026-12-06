-- HardwareUI · Recolección en el tooltip (solo WoW Forever)
--
-- Hierbas y minerales: la línea "Requiere Herboristería / Minería" del juego
-- gana la habilidad que pide el nodo, "(125)", con el color de tu
-- probabilidad de subir habilidad ahí (como las recetas):
--   naranja < +25 · amarillo < +50 · verde < +100 · gris (rojo si no llegas)
-- Desollar: la línea "Desollable" gana la habilidad que pide la criatura,
-- calculada con la regla clásica por nivel (1 hasta nivel 10; (nivel-10)·10
-- hasta 20; nivel·5 después).
-- Los nodos se reconocen por su nombre (cliente en inglés).
-- Implementación propia (idea estudiada en EllesmereUI; datos del juego).

local _, ns = ...
local HUI = ns.HUI
local L = ns.L

local GA = HUI:NewModule("Gather")

-- Habilidad mínima de cada nodo (clásico)
local NODES = {
	-- Minería
	["Copper Vein"] = 1, ["Tin Vein"] = 65, ["Incendicite Mineral Vein"] = 65, ["Silver Vein"] = 75,
	["Ooze Covered Silver Vein"] = 75, ["Lesser Bloodstone Deposit"] = 75, ["Iron Deposit"] = 125,
	["Indurium Mineral Vein"] = 150, ["Gold Vein"] = 155, ["Ooze Covered Gold Vein"] = 155,
	["Mithril Deposit"] = 175, ["Ooze Covered Mithril Deposit"] = 175, ["Truesilver Deposit"] = 230,
	["Ooze Covered Truesilver Deposit"] = 230, ["Dark Iron Deposit"] = 230, ["Small Thorium Vein"] = 245,
	["Ooze Covered Thorium Vein"] = 245, ["Rich Thorium Vein"] = 275, ["Ooze Covered Rich Thorium Vein"] = 275,
	["Hakkari Thorium Vein"] = 275,
	-- Herboristería
	["Peacebloom"] = 1, ["Silverleaf"] = 1, ["Earthroot"] = 15, ["Mageroyal"] = 50, ["Briarthorn"] = 70,
	["Stranglekelp"] = 85, ["Bruiseweed"] = 100, ["Wild Steelbloom"] = 115, ["Grave Moss"] = 120,
	["Kingsblood"] = 125, ["Liferoot"] = 150, ["Fadeleaf"] = 160, ["Goldthorn"] = 170,
	["Khadgar's Whisker"] = 185, ["Wintersbite"] = 195, ["Firebloom"] = 205, ["Purple Lotus"] = 210,
	["Arthas' Tears"] = 220, ["Sungrass"] = 230, ["Blindweed"] = 235, ["Ghost Mushroom"] = 245,
	["Gromsblood"] = 250, ["Golden Sansam"] = 260, ["Dreamfoil"] = 270, ["Mountain Silversage"] = 280,
	["Plaguebloom"] = 285, ["Icecap"] = 290, ["Black Lotus"] = 300, ["Bloodvine"] = 300,
}

local SKILL = { HERB = 182, MINING = 186, SKINNING = 393 }

-- Nivel de una profesión del jugador (por id de línea de habilidad)
local function SkillLevel(lineID)
	if GetProfessions and GetProfessionInfo then
		local ok, a, b, c, d, e, f = pcall(GetProfessions)
		if ok then
			for _, idx in ipairs({ a, b, c, d, e, f }) do
				local _, _, rank, _, _, _, line = GetProfessionInfo(idx)
				if line == lineID then return rank end
			end
		end
	end
	if GetNumSkillLines and GetSkillLineInfo then
		local want = (C_TradeSkillUI and C_TradeSkillUI.GetTradeSkillDisplayName and C_TradeSkillUI.GetTradeSkillDisplayName(lineID))
		for i = 1, GetNumSkillLines() do
			local name, header, _, rank = GetSkillLineInfo(i)
			if not header and name and want and name == want then return rank end
		end
	end
	return nil
end

-- Color según la diferencia con lo que pide
local function Hex(have, need)
	if not have or have < need then return "ff2020" end
	local d = have - need
	if d < 25 then return "ff8040" elseif d < 50 then return "ffff00" elseif d < 100 then return "40c040" end
	return "808080"
end

local function SkinNeed(level)
	if not level or level < 1 then return nil end
	if level <= 10 then return 1 end
	if level <= 20 then return (level - 10) * 10 end
	return level * 5
end

local function Decorate(tt)
	if tt:IsForbidden() then return end
	local n = tt:NumLines()
	if n < 2 then return end
	local name = _G[tt:GetName() .. "TextLeft1"]
	local title = name and name:GetText()
	if not title or (issecretvalue and issecretvalue(title)) then return end
	for i = 2, n do
		local fs = _G[tt:GetName() .. "TextLeft" .. i]
		local txt = fs and fs:GetText()
		if txt and not (issecretvalue and issecretvalue(txt)) and not txt:find("%(%d+%)") then
			local need, line
			local lower = txt:lower()
			if NODES[title] and (lower:find("herb") or lower:find("hierb") or lower:find("mining") or lower:find("miner")) then
				need = NODES[title]
				line = (lower:find("herb") or lower:find("hierb")) and SKILL.HERB or SKILL.MINING
			elseif UNIT_SKINNABLE_LEATHER and txt == UNIT_SKINNABLE_LEATHER then
				local _, unit = tt:GetUnit()
				local ok, lvl = pcall(UnitLevel, unit or "mouseover")
				need = ok and SkinNeed(lvl) or nil
				line = SKILL.SKINNING
			end
			if need then
				local have = SkillLevel(line)
				fs:SetText(string.format("%s |cff%s(%d)|r", txt, Hex(have, need), need))
				tt:Show()
				return
			end
		end
	end
end

function GA:Enable()
	if not HUI.IS_FOREVER then return end
	GameTooltip:HookScript("OnShow", Decorate)
	if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum.TooltipDataType then
		TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tt)
			if tt == GameTooltip then pcall(Decorate, tt) end
		end)
	end
end
