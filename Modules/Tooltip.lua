-- Enso · TT-1 Tooltips (ideas de TipTac, código y estilo propios)
--
--  ┌───────────────────────────────┐   · fondo/borde de la UI (redondeado + sombra)
--  │ BRINGCOOKIES                  │   · nombre y borde por color de clase / reacción
--  │ <Guild>                       │   · hermandad resaltada
--  │ Nivel 90 Humano Guerrero      │   · OBJETIVO: a quién apunta
--  │ OBJETIVO: TÚ                  │   · puntuación M+ con su color
--  │ M+ SCORE              2450    │   · objetos: borde por calidad + ID / nivel de objeto
--  └───────────────────────────────┘   · hechizos/auras: ID
--   ████████████████████░░░░░░░░░      · barra de vida fina debajo
--                                      · materiales: PROFESIÓN que los usa
--
-- Anclaje: todo en el soporte TT-1 (movible con MOVE); unidades del mundo
-- junto al cursor solo con TOOLTIP: CURSOR. Midnight: todo lo que lee datos va protegido contra
-- valores SECRETOS (nunca se comparan ni se opera con ellos).

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local TT = HUI:NewModule("Tooltip")

local IsSecret = issecretvalue or function() return false end
local function Plain(v) return v ~= nil and not IsSecret(v) end

local TOOLTIPS = { "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2",
	"ItemRefShoppingTooltip1", "ItemRefShoppingTooltip2", "EmbeddedItemTooltip", "GameTooltipTooltip",
	"FriendsTooltip", "QuickKeybindTooltip", "SettingsTooltip" }

local styled = {}

-- El juego usa a ratos estos tooltips dentro de marcos PROHIBIDOS (widgets del
-- mapa y de las placas): mientras tanto, tocarlos a ellos o a sus piezas da error
local function Forbidden(o) return o.IsForbidden and o:IsForbidden() end

local function Opt(k)
	local db = HUI.db.tooltip
	return db and db[k]
end

---------------------------------------------------------------------------
-- Estilo
---------------------------------------------------------------------------
local function SetBorder(tt, r, g, b)
	for _, line in ipairs(tt.huiBorder or {}) do
		if not Forbidden(line) then line:SetVertexColor(r, g, b, 1) end
	end
end

local function ResetBorder(tt)
	SetBorder(tt, C.border[1], C.border[2], C.border[3])
end

local function HideNineSlice(tt)
	local nine = tt.NineSlice
	if Forbidden(tt) or (nine and Forbidden(nine)) then return end
	if nine then nine:SetAlpha(0) end
	if tt.SetBackdrop then pcall(tt.SetBackdrop, tt, nil) end
end

-- Animación al aparecer (HUB-1 > GENERAL > TOOLTIP: ANIMADO): fundido
-- rápido y un deslizamiento corto hacia arriba. Sin brillo ni rebote. Solo
-- en los tooltips "sueltos" (los incrustados se mueven con su padre).
local ANIMATED = { GameTooltip = true, ItemRefTooltip = true, ShoppingTooltip1 = true, ShoppingTooltip2 = true,
	ItemRefShoppingTooltip1 = true, ItemRefShoppingTooltip2 = true, FriendsTooltip = true }
local ANIM_T, ANIM_DY = 0.14, 6
-- ZEN / POP con FUNDIDOS: algo más lento y además crece de 0,96 a 1
local FADE_T, FADE_SCALE = 0.22, 0.96

-- Algunas ventanas (la casa de subastas, p. ej.) rehacen el tooltip a cada
-- rato: SetOwner lo oculta y vuelve a mostrarlo. Si reaparece al momento
-- (o pasas de una fila a otra) no se anima otra vez: el fundido repetido
-- parpadeaba
local function NoteHide(tt) tt.huiHideT = GetTime() end

-- El mismo grupo para las dos entradas: solo cambian la duración y la escala
-- (sin FUNDIDOS la escala va de 1 a 1: como siempre)
local function Tune(tt, fade)
	if tt.huiFadeOn == fade then return end
	tt.huiFadeOn = fade
	local p = tt.huiAnimParts
	p.alpha:SetDuration(fade and FADE_T or ANIM_T)
	p.move:SetDuration(fade and FADE_T or ANIM_T)
	local s, from = p.scale, fade and FADE_SCALE or 1
	s:SetDuration(fade and FADE_T or ANIM_T)
	HUI.ScaleFromTo(s, from, 1)
end

local function Animate(tt)
	if Forbidden(tt) then return end
	if Opt("anim") == false or tt.huiAnim == false then return end
	if tt.huiHideT and GetTime() - tt.huiHideT < 0.3 then
		if tt.huiAnim then tt.huiAnim:Stop() end
		return
	end
	if not tt.huiAnim then
		local ok, ag = pcall(function()
			local g = tt:CreateAnimationGroup()
			-- 1) al instante: transparente y unos px más abajo
			local a0 = g:CreateAnimation("Alpha")
			a0:SetFromAlpha(0) a0:SetToAlpha(0) a0:SetDuration(0.001) a0:SetOrder(1)
			local t0 = g:CreateAnimation("Translation")
			t0:SetOffset(0, -ANIM_DY) t0:SetDuration(0.001) t0:SetOrder(1)
			-- 2) aparece subiendo a su sitio
			local a1 = g:CreateAnimation("Alpha")
			a1:SetFromAlpha(0) a1:SetToAlpha(1) a1:SetDuration(ANIM_T) a1:SetOrder(2) a1:SetSmoothing("OUT")
			local t1 = g:CreateAnimation("Translation")
			t1:SetOffset(0, ANIM_DY) t1:SetDuration(ANIM_T) t1:SetOrder(2) t1:SetSmoothing("OUT")
			-- la escala (solo con FUNDIDOS) crece desde abajo, por donde sube
			local s = g:CreateAnimation("Scale")
			s:SetOrder(2) s:SetSmoothing("OUT") s:SetOrigin("BOTTOM", 0, 0)
			tt.huiAnimParts = { alpha = a1, move = t1, scale = s }
			return g
		end)
		tt.huiAnim = ok and ag or false
		if not tt.huiAnim then return end
	end
	tt.huiAnim:Stop()
	Tune(tt, HUI:Anim("fade"))
	tt.huiAnim:Play()
end
TT.Animate = Animate -- (pruebas)

-- Apagar FUNDIDOS a media entrada: se corta y queda entero
HUI:OnAnimChanged(function()
	if HUI:Anim("fade") then return end
	for name in pairs(ANIMATED) do
		local tt = _G[name]
		if tt and tt.huiAnim and tt.huiFadeOn then tt.huiAnim:Stop() end
	end
end)

-- ESTELAR (tablero EstelarPaneles2): título en ámbar y rótulos en cian
-- apagado. Solo se tocan los blancos del título (no los colores de calidad
-- de los objetos ni los de clase o reacción) y los grises de las demás líneas
local ES_LABEL = { 0.50, 0.65, 0.78 }
local function EstelarTint(tt)
	if Forbidden(tt) then return end
	local name = tt.GetName and tt:GetName()
	if not name then return end
	local okN, n = pcall(tt.NumLines, tt)
	if not okN or not Plain(n) then return end
	local isItem = false
	if tt.GetItem then
		local okI, itemName = pcall(tt.GetItem, tt)
		isItem = okI and Plain(itemName) and itemName ~= nil
	end
	for i = 1, math.min(n, 30) do
		local fs = _G[name .. "TextLeft" .. i]
		if fs then
			local ok, r, g, b = pcall(fs.GetTextColor, fs)
			if ok and Plain(r) and Plain(g) and Plain(b) then
				if i == 1 then
					if not isItem and r > 0.95 and g > 0.95 and b > 0.95 then
						fs:SetTextColor(C.accent[1], C.accent[2], C.accent[3])
					end
				elseif math.abs(r - g) < 0.04 and math.abs(g - b) < 0.04 and r > 0.45 and r < 0.75 then
					fs:SetTextColor(ES_LABEL[1], ES_LABEL[2], ES_LABEL[3])
				end
			end
		end
	end
end

-- TAMAÑO (HUB-1 > GENERAL, 2026-12-22): escala de los tooltips sueltos
-- (los incrustados heredan la de su padre). Se repite al mostrarse por si
-- otro addon o Blizzard la cambia.
local function TipScale() return math.max(0.7, math.min(2, Opt("scale") or 1)) end
local function ApplyScaleTo(tt)
	if not tt or (tt.IsForbidden and tt:IsForbidden()) then return end
	local s = TipScale()
	if math.abs((tt:GetScale() or 1) - s) > 0.001 then tt:SetScale(s) end
end
function TT:ApplyScale()
	for name in pairs(ANIMATED) do ApplyScaleTo(_G[name]) end
end

local function StyleTooltip(tt)
	if not tt or styled[tt] then return end
	styled[tt] = true
	HideNineSlice(tt)
	HUI:CreateBackground(tt)
	HUI:CreateBorder(tt)
	ResetBorder(tt)
	tt:HookScript("OnShow", HideNineSlice)
	if ANIMATED[tt:GetName() or ""] then
		ApplyScaleTo(tt)
		tt:HookScript("OnShow", ApplyScaleTo)
		tt:HookScript("OnShow", Animate)
		tt:HookScript("OnHide", NoteHide)
	end
	if tt.HasScript and tt:HasScript("OnTooltipCleared") then
		tt:HookScript("OnTooltipCleared", ResetBorder)
	end
	if HUI.isEstelar and tt.Show then hooksecurefunc(tt, "Show", EstelarTint) end
end
TT.Style = StyleTooltip -- (pruebas)

local function StyleFonts()
	for _, name in ipairs({ "GameTooltipHeaderText", "GameTooltipText", "GameTooltipTextSmall",
		"Tooltip_Med", "Tooltip_Small" }) do
		local fo = _G[name]
		if fo and fo.GetFont then
			local _, size = fo:GetFont()
			fo:SetFont(name == "GameTooltipHeaderText" and M.fontBold or M.font, size or 12, "")
		end
	end
end

local function StyleStatusBar()
	local sb = GameTooltipStatusBar or (GameTooltip and GameTooltip.StatusBar)
	if not sb or sb.huiStyled then return end
	sb.huiStyled = true
	sb:SetStatusBarTexture(M.white)
	sb:ClearAllPoints()
	sb:SetPoint("TOPLEFT", GameTooltip, "BOTTOMLEFT", 2, -3)
	sb:SetPoint("TOPRIGHT", GameTooltip, "BOTTOMRIGHT", -2, -3)
	sb:SetHeight(4)
	local bg = sb:CreateTexture(nil, "BACKGROUND")
	bg:SetPoint("TOPLEFT", -1, 1)
	bg:SetPoint("BOTTOMRIGHT", 1, -1)
	bg:SetTexture(M.white)
	bg:SetVertexColor(0, 0, 0, 0.8)
	if HUI.isEstelar then
		-- ESTELAR: carril oscuro con filete cian de 1 px
		bg:SetVertexColor(C.border[1], C.border[2], C.border[3], 0.45)
		local well = sb:CreateTexture(nil, "BACKGROUND", nil, 1)
		well:SetAllPoints()
		well:SetTexture(M.white)
		well:SetVertexColor(0.024, 0.063, 0.11, 1)
	end
	-- Texto de vida que algunas versiones añaden: fuera
	if sb.TextString then sb.TextString:SetAlpha(0) end
	TT.statusBar = sb
end

---------------------------------------------------------------------------
-- Colores
---------------------------------------------------------------------------
local function ClassColor(unit)
	local ok, _, class = pcall(UnitClass, unit)
	if ok and Plain(class) then
		local c = (CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS)[class]
		if c then return c.r, c.g, c.b end
	end
end

local function ReactionColor(unit)
	local ok, reaction = pcall(UnitReaction, unit, "player")
	if ok and Plain(reaction) and FACTION_BAR_COLORS and FACTION_BAR_COLORS[reaction] then
		local c = FACTION_BAR_COLORS[reaction]
		return c.r, c.g, c.b
	end
end

local function SafeBool(fn, ...)
	local ok, v = pcall(fn, ...)
	if ok and Plain(v) then return v and true or false end
	return false
end

---------------------------------------------------------------------------
-- Unidades
---------------------------------------------------------------------------
-- Experiencia de la mascota del cazador (Forever): "XP 1.234 / 5.600 (22 %)"
-- y lo que falta. nil si no hay datos (sin mascota, nivel máximo, Retail).
function HUI:AddPetXP(tt)
	if not GetPetExperience or not UnitExists("pet") then return end
	local ok, cur, nxt = pcall(GetPetExperience)
	if not ok or type(cur) ~= "number" or type(nxt) ~= "number" or nxt <= 0 then return end
	local pct = cur / nxt * 100
	local function N(v) return BreakUpLargeNumbers and BreakUpLargeNumbers(v) or tostring(v) end
	tt:AddDoubleLine(L["XP MASCOTA"], string.format("%s / %s  (%.0f%%)", N(cur), N(nxt), pct),
		0.6, 0.6, 0.6, 1, 1, 1)
	tt:AddDoubleLine(L["FALTA PARA SUBIR"], N(nxt - cur), 0.6, 0.6, 0.6, C.accent[1], C.accent[2], C.accent[3])
	return true
end

function TT:DecorateUnit(tt)
	local _, unit = tt:GetUnit()
	local tname = tt:GetName()
	if not Plain(unit) or not tname then return end
	local isPlayer = SafeBool(UnitIsPlayer, unit)
	if SafeBool(UnitIsUnit, unit, "pet") then
		local a = HUI.AddPetHappiness and HUI:AddPetHappiness(tt)
		local b = HUI:AddPetXP(tt)
		if a or b then tt:Show() end
	end

	local r, g, b
	if isPlayer then r, g, b = ClassColor(unit) end
	if not r then r, g, b = ReactionColor(unit) end
	if SafeBool(UnitIsTapDenied, unit) then r, g, b = 0.55, 0.55, 0.55 end
	local classif = not isPlayer and HUI:GetClassification(unit)
	if r then
		SetBorder(tt, r, g, b)
		local first = _G[tname .. "TextLeft1"]
		if first then first:SetTextColor(r, g, b) end
		if classif and first then
			local t = first:GetText()
			if Plain(t) then first:SetText(t .. "  |cff" .. classif.hex .. "[" .. classif.label .. "]|r") end
			SetBorder(tt, classif.r, classif.g, classif.b)
		end
		if tt == GameTooltip and self.statusBar then self.statusBar:SetStatusBarColor(r, g, b) end
	end

	-- Hermandad (línea 2 de los jugadores)
	if isPlayer then
		local ok, guild = pcall(GetGuildInfo, unit)
		local line = _G[tname .. "TextLeft2"]
		if ok and Plain(guild) and line then
			local text = line:GetText()
			if Plain(text) and text:find(guild, 1, true) then
				line:SetText("<" .. guild .. ">")
				line:SetTextColor(0.45, 0.85, 1)
			end
		end
	end

	-- OBJETIVO
	local target = unit .. "target"
	if SafeBool(UnitExists, target) then
		local ok, name = pcall(UnitName, target)
		if ok and Plain(name) then
			local tr, tg, tb = 1, 1, 1
			if SafeBool(UnitIsPlayer, target) then
				local cr, cg, cb = ClassColor(target)
				if cr then tr, tg, tb = cr, cg, cb end
			end
			if SafeBool(UnitIsUnit, target, "player") then
				tt:AddDoubleLine(L["OBJETIVO"], L[">> TÚ <<"], C.dim[1], C.dim[2], C.dim[3], C.accent[1], C.accent[2], C.accent[3])
			else
				tt:AddDoubleLine(L["OBJETIVO"], name:upper(), C.dim[1], C.dim[2], C.dim[3], tr, tg, tb)
			end
		end
	end

	-- Puntuación de Mítica+
	if isPlayer and C_PlayerInfo and C_PlayerInfo.GetPlayerMythicPlusRatingSummary then
		local ok, summary = pcall(C_PlayerInfo.GetPlayerMythicPlusRatingSummary, unit)
		local score = ok and summary and summary.currentSeasonScore
		if Plain(score) and type(score) == "number" and score > 0 then
			local col = C_ChallengeMode.GetDungeonScoreRarityColor and C_ChallengeMode.GetDungeonScoreRarityColor(score)
			local sr, sg, sb = 1, 1, 1
			if col then sr, sg, sb = col.r, col.g, col.b end
			tt:AddDoubleLine("M+ SCORE", tostring(score), C.dim[1], C.dim[2], C.dim[3], sr, sg, sb)
		end
	end
	tt:Show()
end

---------------------------------------------------------------------------
-- Objetos y hechizos
---------------------------------------------------------------------------
function TT:DecorateItem(tt, data)
	if not tt.GetItem then return end -- tooltips sin objeto (comparación, incrustados)
	local _, link = tt:GetItem()
	local quality
	if Plain(link) then
		local ok, q = pcall(C_Item.GetItemQualityByID, link)
		if ok then quality = q end
	end
	if not quality and data and Plain(data.id) then
		local ok, q = pcall(C_Item.GetItemQualityByID, data.id)
		if ok then quality = q end
	end
	if Plain(quality) and quality > 1 then
		local r, g, b = C_Item.GetItemQualityColor(quality)
		if r then SetBorder(tt, r, g, b) end
	end
	if Opt("ids") ~= false and data and Plain(data.id) then
		local ilvl
		if Plain(link) then
			local ok, lvl = pcall(C_Item.GetDetailedItemLevelInfo, link)
			if ok and Plain(lvl) and lvl > 1 then ilvl = lvl end
		end
		local text = ilvl and string.format("ID %d  ·  ILVL %d", data.id, ilvl) or string.format("ID %d", data.id)
		tt:AddLine(text, C.dim[1], C.dim[2], C.dim[3])
		tt:Show()
	end
	if data and Plain(data.id) then self:DecorateReagent(tt, data.id) end
end

---------------------------------------------------------------------------
-- Materiales de profesión: "USADO EN" con una fila por profesión/clase y
-- debajo las recetas (o hechizos) que lo piden. Fuentes, en este orden:
--   · Forever: base de datos del cliente (Data/ReagentsForever.lua)
--   · recetas leídas al abrir cada profesión en cualquier personaje
--     (EnsoDB.reagentUse[item][profesión] = { receta, ... }, por cuenta)
--   · sin nada de lo anterior: estimación por tipo de material
---------------------------------------------------------------------------
local TRADEGOODS = 7 -- Enum.ItemClass.Tradegoods
local P = {
	alch = L["Alquimia"], bs = L["Herrería"], ench = L["Encantamiento"], eng = L["Ingeniería"],
	insc = L["Inscripción"], jc = L["Joyería"], lw = L["Peletería"], tail = L["Sastrería"],
	cook = L["Cocina"], fa = L["Primeros auxilios"], mine = L["Minería"], poison = L["Venenos"],
}
-- subclase → profesiones (Forever: contenido clásico, sin Joyería/Inscripción)
local BY_SUBCLASS = HUI.IS_FOREVER and {
	[1] = { P.eng }, [5] = { P.tail, P.fa }, [6] = { P.lw }, [7] = { P.bs, P.eng },
	[8] = { P.cook }, [9] = { P.alch }, [10] = { P.alch, P.bs, P.lw, P.tail, P.ench, P.eng },
	[12] = { P.ench },
} or {
	[1] = { P.eng }, [4] = { P.jc }, [5] = { P.tail }, [6] = { P.lw }, [7] = { P.bs, P.eng, P.jc },
	[8] = { P.cook }, [9] = { P.alch, P.insc }, [10] = { P.alch, P.bs, P.lw, P.tail, P.ench, P.eng },
	[12] = { P.ench }, [16] = { P.insc },
}

-- Forever: base de datos sacada del cliente (Data/ReagentsForever.lua,
-- ns.REAGENTS[itemID] = { alch = { hechizo, ... }, MAGE = { ... } }).
-- Una receta es un número (hechizo) o un nombre (escaneo del cliente clásico).
local MAX_RECIPES = 5
local function RecipeName(r)
	if type(r) ~= "number" then return r end
	local ok, name = pcall(C_Spell and C_Spell.GetSpellName or GetSpellInfo, r)
	return ok and name or ("#" .. r)
end
local function ClassLabel(cls)
	local name = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[cls]) or cls
	local cc = (C_ClassColor and C_ClassColor.GetClassColor and C_ClassColor.GetClassColor(cls))
		or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[cls])
	return name, cc
end

--  ■ USADO EN
--  Engineering                 10 recetas
--     Coarse Dynamite
--     …  y 5 más (Mayús: ver todas)
function TT:DecorateReagent(tt, id)
	if Opt("reagents") == false or not Plain(id) then return end
	local groups = {} -- etiqueta → { names = {nombre = true}, color, spell }
	local function Add(label, list, color, spell)
		local g = groups[label] or { names = {}, color = color, spell = spell, count = 0 }
		groups[label] = g
		if type(list) == "number" then g.count = math.max(g.count, list) return end
		for _, r in ipairs(list or {}) do
			local n = RecipeName(r)
			if n and not g.names[n] then g.names[n] = true g.count = g.count + 1 end
		end
	end
	local db = ns.REAGENTS and ns.REAGENTS[id]
	for key, list in pairs(db or {}) do
		if P[key] then
			Add(P[key], list)
		else
			local name, cc = ClassLabel(key)
			Add(name, list, cc and { cc.r, cc.g, cc.b }, true)
		end
	end
	-- Recetas vistas al abrir profesiones (lista, o un número en datos antiguos)
	for prof, list in pairs(HUI.db.reagentUse and HUI.db.reagentUse[id] or {}) do Add(prof, list) end
	-- Sin datos de recetas: estimación por tipo de material
	if not next(groups) then
		local ok, _, _, _, _, _, classID, subID = pcall(C_Item.GetItemInfoInstant or GetItemInfoInstant, id)
		if ok and classID == TRADEGOODS and BY_SUBCLASS[subID] then
			for _, prof in ipairs(BY_SUBCLASS[subID]) do Add(prof, {}) end
		end
	end
	if not next(groups) then return end

	local order = {}
	for label, g in pairs(groups) do order[#order + 1] = { label = label, g = g } end
	table.sort(order, function(x, y)
		if (x.g.spell or false) ~= (y.g.spell or false) then return not x.g.spell end
		if x.g.count ~= y.g.count then return x.g.count > y.g.count end
		return x.label < y.label
	end)
	local a, d, t = C.accent, C.dim, C.text
	local all = IsShiftKeyDown()
	tt:AddLine(" ")
	tt:AddLine(HUI:Dot() .. " " .. L["USADO EN"], d[1], d[2], d[3])
	for _, e in ipairs(order) do
		local g, col = e.g, e.g.color or a
		local right = ""
		if g.count > 0 then
			right = g.count .. " " .. (g.spell and (g.count == 1 and L["hechizo"] or L["hechizos"])
				or (g.count == 1 and L["receta"] or L["recetas"]))
		end
		tt:AddDoubleLine(e.label, right, col[1], col[2], col[3], d[1], d[2], d[3])
		local names = {}
		for n in pairs(g.names) do names[#names + 1] = n end
		table.sort(names)
		for i, n in ipairs(names) do
			if i > MAX_RECIPES and not all then
				tt:AddLine("    " .. L["… y "] .. (#names - MAX_RECIPES) .. L[" más"] .. L[" (Mayús: ver todas)"],
					d[1], d[2], d[3])
				break
			end
			tt:AddLine("    " .. n, t[1], t[2], t[3])
		end
	end
	tt:Show()
end

-- Recetas de la profesión abierta → qué materiales usan
local function ItemID(link)
	return link and tonumber(link:match("item:(%d+)"))
end
local function Store(prof, found)
	if not prof or prof == "" or not next(found) then return end
	local db = HUI.db
	db.reagentUse = db.reagentUse or {}
	local use = db.reagentUse
	-- Solo se suma (una ventana puede mostrar solo parte de las recetas)
	for id, recipes in pairs(found) do
		use[id] = use[id] or {}
		local old = use[id][prof]
		local list, has = {}, {}
		for _, r in ipairs(type(old) == "table" and old or {}) do list[#list + 1] = r has[r] = true end
		for r in pairs(recipes) do if not has[r] then list[#list + 1] = r end end
		use[id][prof] = list
	end
end

local scanning
local lastScan = {} -- profesión → nº de recetas ya leídas esta sesión
function TT:ScanProfession()
	if scanning then return end
	local TS = C_TradeSkillUI
	-- Retail: todas las recetas (aprendidas o no) con su esquema de materiales
	if TS and TS.GetAllRecipeIDs and TS.GetRecipeSchematic then
		local okI, info = pcall(TS.GetBaseProfessionInfo)
		local prof = okI and info and info.professionName
		local okR, ids = pcall(TS.GetAllRecipeIDs)
		if prof and prof ~= "" and okR and ids and #ids > 0 then
			if lastScan[prof] == #ids then return end
			lastScan[prof] = #ids
			scanning = true
			local found, i = {}, 1
			local function Step() -- de 150 en 150 para no trabar el juego
				local last = math.min(#ids, i + 149)
				for k = i, last do
					local ok, sch = pcall(TS.GetRecipeSchematic, ids[k], false)
					for _, slot in ipairs(ok and sch and sch.reagentSlotSchematics or {}) do
						for _, r in ipairs(slot.reagents or {}) do
							if r.itemID then
								found[r.itemID] = found[r.itemID] or {}
								found[r.itemID][ids[k]] = true
							end
						end
					end
				end
				i = last + 1
				if i <= #ids then C_Timer.After(0, Step) else Store(prof, found) scanning = nil end
			end
			Step()
			return
		end
	end
	-- Clásico (Forever): ventana de oficios y la de encantamiento (Craft)
	local found = {}
	if GetNumTradeSkills and GetTradeSkillLine then
		local prof = GetTradeSkillLine()
		for i = 1, GetNumTradeSkills() or 0 do
			local name, kind = GetTradeSkillInfo(i)
			if name and kind and kind ~= "header" and kind ~= "subheader" then
				for r = 1, GetTradeSkillNumReagents(i) or 0 do
					local id = ItemID(GetTradeSkillReagentItemLink(i, r))
					if id then found[id] = found[id] or {} found[id][name] = true end
				end
			end
		end
		if prof ~= "UNKNOWN" then Store(prof, found) end
	end
	if GetNumCrafts and GetCraftDisplaySkillLine and (CraftFrame and CraftFrame:IsShown()) then
		found = {}
		local prof = GetCraftDisplaySkillLine()
		for i = 1, GetNumCrafts() or 0 do
			local name = GetCraftInfo and GetCraftInfo(i)
			for r = 1, (name and GetCraftNumReagents and GetCraftNumReagents(i)) or 0 do
				local id = ItemID(GetCraftReagentItemLink(i, r))
				if id then found[id] = found[id] or {} found[id][name] = true end
			end
		end
		Store(prof, found)
	end
end

function TT:WatchProfessions()
	local f = CreateFrame("Frame")
	for _, ev in ipairs({ "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_UPDATE", "CRAFT_SHOW", "CRAFT_UPDATE" }) do
		pcall(f.RegisterEvent, f, ev) -- no todos existen en los dos clientes
	end
	local pending
	f:SetScript("OnEvent", function()
		if pending then return end
		pending = true
		C_Timer.After(1, function() pending = nil pcall(TT.ScanProfession, TT) end)
	end)
end

function TT:DecorateSpell(tt, data)
	if Opt("ids") == false or not data or not Plain(data.id) then return end
	tt:AddLine(string.format("SPELL ID %d", data.id), C.dim[1], C.dim[2], C.dim[3])
	tt:Show()
end

---------------------------------------------------------------------------
-- Atajo de teclado del botón bajo el ratón (barras 1 a 8, posturas,
-- mascota y cualquier botón con nombre atado por CLICK, p. ej. GSE)
---------------------------------------------------------------------------
local BIND_PREFIX = {
	ActionButton = "ACTIONBUTTON", MultiBarBottomLeftButton = "MULTIACTIONBAR1BUTTON",
	MultiBarBottomRightButton = "MULTIACTIONBAR2BUTTON", MultiBarRightButton = "MULTIACTIONBAR3BUTTON",
	MultiBarLeftButton = "MULTIACTIONBAR4BUTTON", MultiBar5Button = "MULTIACTIONBAR5BUTTON",
	MultiBar6Button = "MULTIACTIONBAR6BUTTON", MultiBar7Button = "MULTIACTIONBAR7BUTTON",
	StanceButton = "SHAPESHIFTBUTTON", PetActionButton = "BONUSACTIONBUTTON",
}

local function KeysOf(cmd, out, seen)
	if not cmd then return end
	local ok, a, b, c = pcall(GetBindingKey, cmd, true)
	if not ok then return end
	for _, k in ipairs({ a, b, c }) do
		if Plain(k) and k ~= "" and not seen[k] then
			seen[k] = true
			local okT, txt = pcall(GetBindingText, k)
			out[#out + 1] = (okT and txt and txt ~= "") and txt or k
		end
	end
end

function TT:DecorateKeybind(tt)
	if Opt("keys") == false or tt ~= GameTooltip then return end
	local owner = tt:GetOwner()
	local name = owner and owner.GetName and owner:GetName()
	if not Plain(name) then return end
	local out, seen = {}, {}
	local prefix, n = name:match("^(.-)(%d+)$")
	if prefix and BIND_PREFIX[prefix] then KeysOf(BIND_PREFIX[prefix] .. n, out, seen) end
	if type(owner.commandName) == "string" then KeysOf(owner.commandName, out, seen) end
	KeysOf("CLICK " .. name .. ":LeftButton", out, seen)
	if #out == 0 then return end
	tt:AddDoubleLine(L["TECLA"], table.concat(out, "  ·  "), C.dim[1], C.dim[2], C.dim[3],
		C.accent[1], C.accent[2], C.accent[3])
	tt:Show()
end

---------------------------------------------------------------------------
-- Anclaje
---------------------------------------------------------------------------
function TT:CreateAnchor()
	local a = CreateFrame("Frame", "Enso_TooltipAnchor", UIParent)
	a:SetSize(220, 70)
	a:SetFrameStrata("TOOLTIP")
	HUI:MakeMovable(a, "tooltip", { "BOTTOMRIGHT", "BOTTOMRIGHT", -12, 230 },
		{ mouseOnlyUnlocked = true, label = "TT-1  ·  TOOLTIP" })
	self.anchor = a

	hooksecurefunc("GameTooltip_SetDefaultAnchor", function(tt, parent)
		if tt ~= GameTooltip or tt:IsForbidden() then return end
		-- Unidades del mundo y placas (sin marco propietario): en TT-1 como
		-- todo; junto al cursor solo con TOOLTIP: CURSOR (si no, parecía un
		-- recuadro colgando bajo la placa)
		if Opt("cursor") == true and (parent == UIParent or parent == WorldFrame) then
			tt:SetOwner(parent, "ANCHOR_CURSOR_RIGHT", 24, -24)
		else
			tt:ClearAllPoints()
			tt:SetPoint("BOTTOMRIGHT", a, "BOTTOMRIGHT", 0, 0)
		end
	end)
end

---------------------------------------------------------------------------
-- Arranque
---------------------------------------------------------------------------
function TT:Enable()
	HUI.db.tooltip = HUI.db.tooltip or {}
	-- Con TipTac activo se pelearían por los mismos tooltips
	if C_AddOns.IsAddOnLoaded("TipTac") or C_AddOns.IsAddOnLoaded("TiptapForever") then
		HUI:Print(L["TT-1: TipTac está activo; desactívalo para usar los tooltips de Enso."])
		return
	end
	self:WatchProfessions()
	StyleFonts()
	for _, name in ipairs(TOOLTIPS) do StyleTooltip(_G[name]) end
	StyleStatusBar()
	self:CreateAnchor()

	-- Tooltips que Blizzard crea más tarde
	if SharedTooltip_SetBackdropStyle then
		hooksecurefunc("SharedTooltip_SetBackdropStyle", function(tt)
			if tt and not tt:IsForbidden() then
				if styled[tt] then HideNineSlice(tt) end
			end
		end)
	end

	if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum.TooltipDataType then
		local T = Enum.TooltipDataType
		TooltipDataProcessor.AddTooltipPostCall(T.Unit, function(tt)
			if styled[tt] and not tt:IsForbidden() then pcall(TT.DecorateUnit, TT, tt) end
		end)
		TooltipDataProcessor.AddTooltipPostCall(T.Item, function(tt, data)
			if styled[tt] and not tt:IsForbidden() then pcall(TT.DecorateItem, TT, tt, data) end
		end)
		for _, kind in ipairs({ "Spell", "UnitAura", "Mount", "Toy" }) do
			if T[kind] then
				TooltipDataProcessor.AddTooltipPostCall(T[kind], function(tt, data)
					if styled[tt] and not tt:IsForbidden() then
						if kind == "Toy" then pcall(TT.DecorateItem, TT, tt, data)
						else pcall(TT.DecorateSpell, TT, tt, data) end
					end
				end)
			end
		end
		-- La tecla del botón: con cualquier tipo de contenido (hechizo, objeto, macro...)
		local function KeyPost(tt)
			if not tt:IsForbidden() then pcall(TT.DecorateKeybind, TT, tt) end
		end
		if TooltipDataProcessor.AllTypes then
			TooltipDataProcessor.AddTooltipPostCall(TooltipDataProcessor.AllTypes, KeyPost)
		else
			for _, kind in ipairs({ "Spell", "Item", "Macro", "Mount", "Toy", "PetAction" }) do
				if T[kind] then TooltipDataProcessor.AddTooltipPostCall(T[kind], KeyPost) end
			end
		end
	end

	-- Ocultar los de unidades del mundo en combate (Mayús los muestra)
	GameTooltip:HookScript("OnShow", function(tt)
		if Opt("hideInCombat") and InCombatLockdown() and not IsShiftKeyDown()
			and tt:GetOwner() == UIParent and Plain(select(2, tt:GetUnit())) then
			tt:Hide()
		end
	end)
end
