-- HardwareUI · CODEX (pestaña de CP-1) — guía de clase con los datos de ClassCodex
--
--  [GUÍA][TALENTOS][EQUIPO][MEJORAS][ABALORIOS]          [ICY VEINS][U.GG]
--  [AUTO][GENERAL][M+][BANDA][PVP][PROFUNDIDADES]   BEAST MASTERY · PACK LEADER · M+
--
-- Los datos son los de ClassCodex (licencia MIT), que los trae de Icy Veins y
-- u.gg con permiso de esas webs. Aquí solo se leen ClassCodexSource y
-- ClassCodexSource.*.reference en tiempo de ejecución: nada de su código.
-- Si ClassCodex no está instalado, la pestaña no aparece.
--
-- Los talentos se aplican con nuestro propio lector del formato de códigos
-- de Blizzard (documentado por Blizzard para que webs y terceros los creen).

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media
local CP = HUI.Character
if not CP or HUI.IS_FOREVER then return end

local CX = {}
HUI.Codex = CX -- RM-1 (recordatorios) lee los consumibles recomendados
CP.Codex = CX
local Safe, Key, Plain = CP.Safe, CP.Key, CP.Plain
local UI = CP.UI
local GREEN = { 0.40, 0.85, 0.48, 1 }
local W = 980
local TOP = -50              -- contenido debajo de las dos filas de teclas
local H = 482 + TOP

local function Opt(k, default)
	local db = HUI.db.character
	local v = db and db[k]
	if v == nil then return default end
	return v
end

local function OtherSrc(src) return src == "ugg" and "icyveins" or "ugg" end
local SRC_LABEL = { icyveins = "ICY VEINS", ugg = "U.GG" }

-- Una sección de datos (gear, talents...) en la fuente elegida o en la otra
function CX:Section(key, raw)
	local ctx = CP:CodexContext()
	local first = Opt("codexSrc", "icyveins")
	for _, src in ipairs({ first, OtherSrc(first) }) do
		local d = CP:CodexData(src, true)
		if d and d[key] ~= nil then
			if raw then return d[key], src end
			local v, hero, c = CP:Pick(d[key], ctx)
			if v ~= nil then return v, src, hero, c end
		end
	end
end

local function HeroName(slug)
	for _, src in pairs(ClassCodexSource or {}) do
		local n = type(src) == "table" and src.reference and src.reference.heroNames and src.reference.heroNames[slug]
		if n then return n end
	end
	return slug == "all" and L["TODOS"] or slug
end

-- Nombre/icono de un objeto o hechizo (con petición de carga si falta)
local function ItemName(id)
	local name, _, quality = Safe(C_Item.GetItemInfo, id)
	if not name then Safe(C_Item.RequestLoadItemDataByID, id) end
	return name, quality, Safe(C_Item.GetItemIconByID, id) or 134400
end
local function SpellName(id)
	local name = C_Spell and Safe(C_Spell.GetSpellName, id)
	local icon = C_Spell and Safe(C_Spell.GetSpellTexture, id)
	return name, icon or 134400
end

local function Count(id) return Safe(C_Item.GetItemCount, id, true) or 0 end

local function IsEquipped(id)
	for slot = 1, 19 do
		if GetInventoryItemID("player", slot) == id then return true end
	end
end

local function Known(id)
	if IsPlayerSpell and IsPlayerSpell(id) then return true end
	if C_SpellBook and C_SpellBook.IsSpellKnown then return Safe(C_SpellBook.IsSpellKnown, id) == true end
	return false
end

-- "{19574}" → icono + nombre del hechizo
local function SpellText(text)
	return (tostring(text or ""):gsub("{(%d+)}", function(id)
		local name, icon = SpellName(tonumber(id))
		return string.format("|T%s:16:16:0:0:64:64:5:59:5:59|t |cffffd11a%s|r", icon, name or id)
	end))
end

---------------------------------------------------------------------------
-- Talentos: lector del código de Blizzard → entradas para ImportLoadout
---------------------------------------------------------------------------
local function CurrentSpecID()
	return (PlayerUtil and PlayerUtil.GetCurrentSpecID and Safe(PlayerUtil.GetCurrentSpecID)) or (CP:SpecInfo())
end

function CX:ParseTalents(text)
	if not (ExportUtil and ExportUtil.MakeImportDataStream and C_Traits and C_ClassTalents) then
		return nil, L["API de talentos no disponible"]
	end
	local stream = ExportUtil.MakeImportDataStream(text)
	if not stream or stream:GetNumberOfBits() < 8 + 16 + 128 then return nil, L["código no válido"] end
	local version = stream:ExtractValue(8)
	local specID = stream:ExtractValue(16)
	local hash, empty = {}, true
	for i = 1, 16 do
		hash[i] = stream:ExtractValue(8)
		if hash[i] ~= 0 then empty = false end
	end
	if version ~= Safe(C_Traits.GetLoadoutSerializationVersion) then
		return nil, L["la build está desactualizada (formato distinto)"]
	end
	if specID ~= CurrentSpecID() then return nil, L["la build es de otra especialización"] end
	local configID = Safe(C_ClassTalents.GetActiveConfigID)
	local cfg = configID and Safe(C_Traits.GetConfigInfo, configID)
	local treeID = cfg and cfg.treeIDs and cfg.treeIDs[1]
	if not treeID then return nil, L["no se encontró tu árbol de talentos"] end
	if not empty then
		local cur = Safe(C_Traits.GetTreeHash, treeID)
		if type(cur) == "table" then
			for i = 1, 16 do
				if cur[i] ~= hash[i] then return nil, L["la build es de otra versión del árbol"] end
			end
		end
	end

	local entries = {}
	for _, nodeID in ipairs(Safe(C_Traits.GetTreeNodes, treeID) or {}) do
		local selected = stream:ExtractValue(1) == 1
		local purchased, partial, ranks, choice, choiceIdx = false, false, 0, false, 0
		if selected then
			purchased = stream:ExtractValue(1) == 1
			if purchased then
				partial = stream:ExtractValue(1) == 1
				if partial then ranks = stream:ExtractValue(6) end
				choice = stream:ExtractValue(1) == 1
				if choice then choiceIdx = stream:ExtractValue(2) end
			end
		end
		if selected then
			local info = Safe(C_Traits.GetNodeInfo, configID, nodeID)
			if info and info.entryIDs then
				local granted = not purchased
				local total = granted and 0 or (partial and ranks or info.maxRanks or 1)
				if Enum.TraitNodeType and info.type == Enum.TraitNodeType.Tiered then
					-- Nodo por niveles: los rangos se reparten en orden entre sus entradas
					local left = total
					for idx, entryID in ipairs(info.entryIDs) do
						local e = Safe(C_Traits.GetEntryInfo, configID, entryID)
						if e then
							local r = math.min(left, e.maxRanks or 0)
							local g = granted and idx == 1
							if r > 0 or g then
								entries[#entries + 1] = { nodeID = nodeID, ranksGranted = g and 1 or 0,
									ranksPurchased = r, selectionEntryID = entryID }
							end
							left = left - r
						end
					end
				else
					local entryID = (choice and info.entryIDs[choiceIdx + 1])
						or (info.activeEntry and info.activeEntry.entryID) or info.entryIDs[1]
					if entryID then
						entries[#entries + 1] = { nodeID = nodeID, ranksGranted = granted and 1 or 0,
							ranksPurchased = total, selectionEntryID = entryID }
					end
				end
			end
		end
	end
	return entries, configID, specID
end

-- Guarda la build como configuración "HUI ..." y la carga
function CX:ApplyTalents(text, label)
	if InCombatLockdown() then HUI:Print(L["No se pueden cambiar talentos en combate."]) return end
	if self.pendingName then HUI:Print(L["Ya se está aplicando una build; espera un momento."]) return end
	local entries, configID, specID = self:ParseTalents(text)
	if not entries then HUI:Print(L["|cffff2a1aNo se pudo aplicar:|r "] .. tostring(configID)) return end
	if Safe(C_Traits.ConfigHasStagedChanges, configID) then
		HUI:Print(L["Tienes cambios de talentos sin guardar: aplícalos o descártalos primero."])
		return
	end
	local name = ("HUI " .. Plain(label or "BUILD")):sub(1, 24)
	-- Si ya existe una con ese nombre, se sustituye
	for _, id in ipairs(Safe(C_ClassTalents.GetConfigIDsBySpecID, specID) or {}) do
		local ci = Safe(C_Traits.GetConfigInfo, id)
		if ci and ci.name == name then pcall(C_ClassTalents.DeleteConfig, id) end
	end
	if C_ClassTalents.CanCreateNewConfig and Safe(C_ClassTalents.CanCreateNewConfig) == false then
		HUI:Print(L["No quedan huecos para configuraciones: borra una en el panel de talentos."])
		return
	end
	local ok, res, err = pcall(C_ClassTalents.ImportLoadout, configID, entries, name, text)
	if not ok or not res then
		HUI:Print(L["|cffff2a1aNo se pudo importar:|r "] .. tostring(err or res or ""))
		return
	end
	self.pendingName, self.pendingSpec = name, specID
	HUI:Print(L["Guardando la build como \""] .. name .. "\"...")
	C_Timer.After(15, function()
		if CX.pendingName == name then CX.pendingName = nil HUI:Print(L["La build se guardó; cárgala desde el panel de talentos."]) end
	end)
end

function CX:OnConfigCreated(info)
	if not (self.pendingName and info and info.name == self.pendingName) then return end
	local name, specID = self.pendingName, self.pendingSpec
	self.pendingName = nil
	C_Timer.After(0.2, function()
		if InCombatLockdown() then HUI:Print("\"" .. name .. L["\" guardada; cárgala fuera de combate."]) return end
		local ok, result = pcall(C_ClassTalents.LoadConfig, info.ID, true)
		if ok then
			if C_ClassTalents.UpdateLastSelectedSavedConfigID then
				pcall(C_ClassTalents.UpdateLastSelectedSavedConfigID, specID, info.ID)
			end
			HUI:Print(L["|cff66d97aBuild aplicada:|r "] .. name)
		else
			HUI:Print("\"" .. name .. L["\" guardada; cárgala desde el panel de talentos. ("] .. tostring(result) .. ")")
		end
	end)
end

---------------------------------------------------------------------------
-- Página CODEX
---------------------------------------------------------------------------
local SUBS = { { "guide", L["GUÍA"] }, { "talents", L["TALENTOS"] }, { "gear", L["EQUIPO"] }, { "enh", L["MEJORAS"] },
	{ "trinkets", L["ABALORIOS"] } }
local CTXS = { { "auto", "AUTO" }, { "all", "GENERAL" }, { "mplus", "M+" }, { "raid", L["BANDA"] }, { "pvp", "PVP" },
	{ "delve", L["PROFUNDIDADES"] } }

function CX:Build(parent)
	local p = UI.NewPage(parent)
	self.page = p
	self.subs, self.subFrames, self.ctxKeys, self.srcKeys = {}, {}, {}, {}
	local x = 0
	for _, s in ipairs(SUBS) do
		local b = Key(p, 84, s[2], function() CX:Select(s[1]) end)
		b:SetPoint("TOPLEFT", x, 0)
		x = x + 88
		self.subs[s[1]] = b
	end
	local sx = 0
	for _, src in ipairs({ "ugg", "icyveins" }) do
		local b = Key(p, 80, SRC_LABEL[src], function()
			HUI.db.character.codexSrc = src
			CX:Refresh()
		end, L["Fuente de las recomendaciones (si no tiene algo, se usa la otra)"])
		b:SetPoint("TOPRIGHT", sx, 0)
		sx = sx - 84
		self.srcKeys[src] = b
	end
	x = 0
	for _, c in ipairs(CTXS) do
		local b = Key(p, c[1] == "delve" and 112 or 66, c[2], function()
			HUI.db.character.codexCtx = c[1]
			CX:Refresh()
		end, c[1] == "auto" and L["Según dónde estés: mazmorra = M+, banda, arena/campo = PvP, profundidad"] or nil)
		b:SetPoint("TOPLEFT", x, -24)
		x = x + b:GetWidth() + 4
		self.ctxKeys[c[1]] = b
	end
	self.info = HUI:CreateText(p, 9, C.dim, true)
	self.info:SetPoint("TOPRIGHT", 0, -28)
	return p
end

function CX:Select(key)
	self.sub = key
	HUI.db.character.codexSub = key
	for k, b in pairs(self.subs) do b:SetActive(k == key) end
	for k, f in pairs(self.subFrames) do f:SetShown(k == key) end
	if not self.subFrames[key] then
		local f = self["Build_" .. key](self, self.page)
		self.subFrames[key] = f
		f:Show()
	end
	self["Refresh_" .. key](self, self.subFrames[key])
end

function CX:Refresh()
	if not (self.page and self.page:IsVisible()) then return end
	local ctx, auto = CP:CodexContext()
	local src = Opt("codexSrc", "icyveins")
	for k, b in pairs(self.ctxKeys) do b:SetActive(k == Opt("codexCtx", "auto")) end
	for k, b in pairs(self.srcKeys) do b:SetActive(k == src) end
	local _, specName = CP:SpecInfo()
	local _, heroName = CP:HeroSlug()
	local parts = { (specName or ""):upper() }
	if heroName then parts[#parts + 1] = tostring(heroName):upper() end
	parts[#parts + 1] = (CP.CTX_LABEL[ctx] or ctx:upper()) .. (auto and " (AUTO)" or "")
	self.info:SetText(table.concat(parts, "  ·  "))
	CP:UpdateBiS()
	self:Select(self.sub or Opt("codexSub", "guide"))
end

-- Fila con cabecera de sección (texto atenuado + línea)
local function Header(r, on)
	if not r.hdr then
		r.hdr = HUI:CreateText(r, 9, C.dim, true)
		r.hdr:SetPoint("LEFT", 6, 0)
		r.hline = HUI:CreateLine(r)
		r.hline:SetPoint("LEFT", r.hdr, "RIGHT", 8, 0)
		r.hline:SetPoint("RIGHT", -6, 0)
	end
	r.hdr:SetShown(on)
	r.hline:SetShown(on)
end

---------------------------------------------------------------------------
-- GUÍA: prioridad + objetivos (izq.) · rotación (der.)
---------------------------------------------------------------------------
local STATS = { { "crit", "CRIT", CR_CRIT_MELEE }, { "haste", "HASTE", CR_HASTE_MELEE },
	{ "mastery", "MASTERY", CR_MASTERY }, { "versatility", "VERSATILITY", CR_VERSATILITY_DAMAGE_DONE } }
local STAT_LABEL = { crit = "CRIT", haste = "HASTE", mastery = "MASTERY", versatility = "VERS" }
local VARIANT_LABEL = { ["single-target"] = L["1 OBJETIVO"], aoe = L["ÁREA"], ["single-target-opener"] = L["APERTURA 1 OBJ."],
	["aoe-opener"] = L["APERTURA ÁREA"], pvp = "PVP" }

function CX:Build_guide(parent)
	local f = CreateFrame("Frame", nil, parent)
	f:SetPoint("TOPLEFT", 0, TOP)
	f:SetSize(W, H)
	-- Izquierda
	local left = CreateFrame("Frame", nil, f)
	left:SetPoint("TOPLEFT")
	left:SetSize(470, H)
	HUI:CreateBackground(left, C.bgHi)
	HUI:CreateBorder(left)
	local t = HUI:CreateText(left, 10, C.dim, true)
	t:SetPoint("TOPLEFT", 12, -12)
	t:SetText(L["PRIORIDAD DE SECUNDARIAS"])
	f.prio = HUI:CreateText(left, 18, C.text, true)
	f.prio:SetPoint("TOPLEFT", 12, -30)
	f.prio:SetWidth(450)
	f.prio:SetJustifyH("LEFT")
	local t2 = HUI:CreateText(left, 10, C.dim, true)
	t2:SetPoint("TOPLEFT", 12, -76)
	t2:SetText(L["TU EQUIPO FRENTE A LOS MEJORES JUGADORES (U.GG)"])
	local cols = { { L["ATRIBUTO"], 12 }, { L["ACTUAL"], 150 }, { L["OBJETIVO"], 240 }, { L["DIFERENCIA"], 340 } }
	for _, c in ipairs(cols) do
		local l = HUI:CreateText(left, 9, C.dim, true)
		l:SetPoint("TOPLEFT", c[2], -98)
		l:SetText(c[1])
	end
	f.rows = {}
	for i = 1, 4 do
		local y = -118 - (i - 1) * 50
		local r = {}
		r.rank = HUI:CreateText(left, 11, C.accent, true)
		r.rank:SetPoint("TOPLEFT", 12, y)
		r.label = HUI:CreateText(left, 14, C.text, true)
		r.label:SetPoint("TOPLEFT", 28, y)
		r.pct = HUI:CreateText(left, 10, C.dim, true)
		r.pct:SetPoint("TOPLEFT", 28, y - 18)
		r.cur = HUI:CreateText(left, 14, C.text, true)
		r.cur:SetPoint("TOPLEFT", 150, y)
		r.target = HUI:CreateText(left, 14, C.text, true)
		r.target:SetPoint("TOPLEFT", 240, y)
		r.diff = HUI:CreateText(left, 14, C.text, true)
		r.diff:SetPoint("TOPLEFT", 340, y)
		r.bar = left:CreateTexture(nil, "ARTWORK")
		r.bar:SetTexture(M.white)
		r.bar:SetHeight(4)
		r.bar:SetPoint("TOPLEFT", 150, y - 22)
		r.bg = left:CreateTexture(nil, "BACKGROUND")
		r.bg:SetTexture(M.white)
		r.bg:SetVertexColor(unpack(C.border))
		r.bg:SetSize(305, 4)
		r.bg:SetPoint("TOPLEFT", 150, y - 22)
		f.rows[i] = r
	end
	f.note = HUI:CreateText(left, 9, C.dim)
	f.note:SetPoint("BOTTOMLEFT", 12, 10)
	f.note:SetWidth(450)
	f.note:SetJustifyH("LEFT")
	f.note:SetWordWrap(true)

	-- Derecha: rotación
	local rt = HUI:CreateText(f, 10, C.dim, true)
	rt:SetPoint("TOPLEFT", 482, -2)
	rt:SetText(L["ROTACIÓN"])
	f.variants = {}
	f.list = UI.NewList(f, 480, -42, 500, H - 42, 48, function(l)
		local r = UI.RowBase(l, false)
		r.num = HUI:CreateText(r, 12, C.accent, true)
		r.num:SetPoint("TOPLEFT", 4, -5)
		r.text = HUI:CreateText(r, 12, C.text)
		r.text:SetPoint("TOPLEFT", 26, -5)
		r.text:SetWidth(455)
		r.text:SetJustifyH("LEFT")
		r.text:SetWordWrap(true)
		if r.text.SetMaxLines then r.text:SetMaxLines(2) end
		r:EnableMouse(true)
		r:SetScript("OnEnter", function(self)
			if self.full then
				GameTooltip:SetOwner(self, "ANCHOR_LEFT")
				GameTooltip:AddLine(self.full, 1, 1, 1, true)
				if self.note then GameTooltip:AddLine(self.note, 0.7, 0.7, 0.7, true) end
				GameTooltip:Show()
			end
		end)
		r:SetScript("OnLeave", GameTooltip_Hide)
		return r
	end)
	return f
end

function CX:Refresh_guide(f)
	local ctx = CP:CodexContext()
	local rank, tiers = CP:StatPriority()
	if tiers then
		local out = {}
		for _, tier in ipairs(tiers) do
			local names = {}
			for _, e in ipairs(type(tier) == "table" and tier or { tier }) do
				local k = type(e) == "table" and e.stat or e
				names[#names + 1] = STAT_LABEL[k] or tostring(k):upper()
			end
			out[#out + 1] = table.concat(names, " = ")
		end
		f.prio:SetText(table.concat(out, "  >  "))
	else
		f.prio:SetText(L["SIN DATOS"])
	end

	-- Objetivos (solo u.gg los tiene)
	local dU = CP:CodexData("ugg", true)
	local tgt = dU and CP:Pick(dU.statTargets, ctx)
	tgt = type(tgt) == "table" and (tgt.top or tgt.average or tgt.top20 or tgt.top50) or nil
	local order = {}
	for _, s in ipairs(STATS) do order[#order + 1] = s end
	if rank then table.sort(order, function(a, b) return (rank[a[1]] or 9) < (rank[b[1]] or 9) end) end
	for i, s in ipairs(order) do
		local r = f.rows[i]
		local rating = s[3] and Safe(GetCombatRating, s[3])
		local pct
		if s[1] == "crit" then pct = Safe(GetCritChance)
		elseif s[1] == "haste" then pct = Safe(GetHaste)
		elseif s[1] == "mastery" then pct = Safe(GetMasteryEffect)
		else
			local a = Safe(GetCombatRatingBonus, s[3])
			local b = Safe(GetVersatilityBonus, s[3])
			pct = a and (a + (b or 0))
		end
		r.rank:SetText(rank and rank[s[1]] or "")
		r.label:SetText(s[2])
		r.pct:SetText(pct and string.format("%.1f%%", pct) or "")
		r.cur:SetText(rating and UI.Fmt(rating) or "--")
		local target = tgt and tgt[s[1]]
		if target and rating then
			r.target:SetText(UI.Fmt(target))
			local d = rating - target
			r.diff:SetText((d >= 0 and "+" or "") .. UI.Fmt(d))
			r.diff:SetTextColor(unpack(math.abs(d) <= target * 0.1 and GREEN or d < 0 and C.warn or C.text))
			local ratio = target > 0 and math.min(1.5, rating / target) / 1.5 or 0
			r.bar:SetWidth(math.max(1, 305 * ratio))
			r.bar:SetVertexColor(unpack(math.abs(d) <= target * 0.1 and GREEN or C.warn))
			r.bar:Show()
			r.bg:Show()
		else
			r.target:SetText("--")
			r.diff:SetText("")
			r.bar:Hide()
			r.bg:Hide()
		end
	end
	f.note:SetText(tgt and L["Objetivo = media de los mejores jugadores de tu spec en u.gg para este contexto. Verde = a menos de un 10%."]
		or L["u.gg no tiene objetivos de atributos para esta spec / contexto."])

	-- Rotación
	local rot = self:Section("rotation", true)
	local hero, heroName = CP:HeroSlug()
	local block = type(rot) == "table" and ((hero and rot[hero]) or rot.all)
	local variants = {}
	for k, v in pairs(type(block) == "table" and block or {}) do
		if type(v) == "table" and type(v.steps) == "table" then variants[#variants + 1] = k end
	end
	local pref = { ["single-target"] = 1, aoe = 2, ["single-target-opener"] = 3, ["aoe-opener"] = 4 }
	table.sort(variants, function(a, b) return (pref[a] or 9) < (pref[b] or 9) or ((pref[a] or 9) == (pref[b] or 9) and a < b) end)
	if not f.variant or not (block and block[f.variant]) then f.variant = variants[1] end
	for _, b in ipairs(f.variants) do b:Hide() end
	local vx = 0
	for i, v in ipairs(variants) do
		local b = f.variants[i]
		if not b then
			b = Key(f, 96, "", function(self) f.variant = self.v CX:Refresh_guide(f) end)
			f.variants[i] = b
		end
		b.v = v
		b.text:SetText(VARIANT_LABEL[v] or (v:upper():gsub("%-", " ")))
		b:SetWidth(math.max(56, #b.text:GetText() * 7 + 10))
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", f, "TOPLEFT", 480 + vx, -18)
		vx = vx + b:GetWidth() + 4
		b:SetActive(v == f.variant)
		b:Show()
	end
	local steps = {}
	for _, st in ipairs(f.variant and block[f.variant].steps or {}) do
		local ok = true
		if type(st.heroRequired) == "table" and #st.heroRequired > 0 then
			ok = false
			for _, h in ipairs(st.heroRequired) do if h == heroName then ok = true end end
		end
		for _, id in ipairs(type(st.spellRequired) == "table" and st.spellRequired or {}) do
			if not Known(id) then ok = false end
		end
		for _, id in ipairs(type(st.spellExcluded) == "table" and st.spellExcluded or {}) do
			if Known(id) then ok = false end
		end
		if ok then steps[#steps + 1] = st end
	end
	f.list:SetItems(steps, function(r, st)
		local i
		for n, s in ipairs(steps) do if s == st then i = n break end end
		r.num:SetText(i or "")
		local txt = SpellText(st.text)
		r.text:SetText(txt)
		r.full = txt
		r.note = st.note and SpellText(st.note) or nil
	end, L["SIN ROTACIÓN EN LA FUENTE PARA ESTA SPEC"])
end

---------------------------------------------------------------------------
-- TALENTOS
---------------------------------------------------------------------------
function CX:Build_talents(parent)
	local f = CreateFrame("Frame", nil, parent)
	f:SetPoint("TOPLEFT", 0, TOP)
	f:SetSize(W, H)
	local t = HUI:CreateText(f, 8, C.dim)
	t:SetPoint("TOPLEFT", 0, -4)
	t:SetText(L["APLICAR = SE GUARDA COMO CONFIGURACIÓN \"HUI ...\" Y SE CARGA  ·  FUERA DE COMBATE  ·  COPIAR = PARA PEGAR DONDE QUIERAS"])
	f.copy = CreateFrame("EditBox", nil, f)
	f.copy:SetSize(360, 18)
	f.copy:SetPoint("TOPRIGHT", 0, -1)
	f.copy:SetAutoFocus(false)
	f.copy:SetFont(M.font, 9, "")
	f.copy:SetTextColor(unpack(C.text))
	f.copy:SetTextInsets(4, 4, 0, 0)
	HUI:CreateBackground(f.copy, C.bgHi)
	HUI:CreateBorder(f.copy)
	f.copy:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
	f.copy:SetScript("OnEditFocusGained", function(s) s:HighlightText() end)
	f.list = UI.NewList(f, 0, -24, W, H - 24, 40, function(l)
		local r = UI.RowBase(l, false)
		r.star = HUI:CreateText(r, 10, { 1, 0.82, 0.1, 1 }, true)
		r.star:SetPoint("TOPLEFT", 6, -5)
		r.name = HUI:CreateText(r, 12, C.text, true)
		r.name:SetPoint("TOPLEFT", 22, -4)
		r.sub = HUI:CreateText(r, 9, C.dim, true)
		r.sub:SetPoint("TOPLEFT", 22, -21)
		r.apply = Key(r, 74, L["APLICAR"], function(b) CX:ApplyTalents(b:GetParent().e.export, b:GetParent().e.label) end,
			L["Guarda la build como configuración y la carga"])
		r.apply:SetPoint("RIGHT", -6, 0)
		r.copyB = Key(r, 64, L["COPIAR"], function(b)
			f.copy:SetText(b:GetParent().e.export)
			f.copy:SetFocus()
			f.copy:HighlightText()
			HUI:Print(L["Código en la casilla de arriba a la derecha: Ctrl+C para copiar."])
		end)
		r.copyB:SetPoint("RIGHT", r.apply, "LEFT", -4, 0)
		return r
	end)
	return f
end

local CTX_ORDER = { "mplus", "raid", "delve", "all", "pvp", "leveling" }

function CX:Refresh_talents(f)
	local ctx = CP:CodexContext()
	local tal, src = self:Section("talents", true)
	local hero = CP:HeroSlug()
	local items = {}
	local ctxRank = {}
	for i, c in ipairs(CTX_ORDER) do ctxRank[c] = i + 1 end
	ctxRank[ctx] = 0
	for h, byCtx in pairs(type(tal) == "table" and tal or {}) do
		for c, list in pairs(type(byCtx) == "table" and byCtx or {}) do
			for _, b in ipairs(type(list) == "table" and list or {}) do
				if type(b) == "table" and type(b.export) == "string" then
					local baseCtx = c:match("^([^:]+)") or c
					items[#items + 1] = { export = b.export, hero = h, ctx = c, baseCtx = baseCtx,
						label = b.label or (CP.CTX_LABEL[baseCtx] or c:upper()), tags = b.tags,
						recommended = b.recommended, pick = b.pickrate,
						score = (h == hero and 0 or 10) + (ctxRank[baseCtx] or 9) + (b.recommended and 0 or 0.5) }
				end
			end
		end
	end
	table.sort(items, function(a, b) if a.score ~= b.score then return a.score < b.score end return a.label < b.label end)
	f.list:SetItems(items, function(r, e)
		r.e = e
		local match = e.hero == hero and e.baseCtx == ctx
		r.star:SetText(e.recommended and "*" or "")
		r.name:SetText(tostring(e.label):upper())
		r.name:SetTextColor(unpack(match and C.accent or C.text))
		local parts = { tostring(HeroName(e.hero)):upper(), (CP.CTX_LABEL[e.baseCtx] or e.ctx:upper()) }
		if e.tags and #e.tags > 0 then parts[#parts + 1] = table.concat(e.tags, ", "):upper() end
		if e.pick then parts[#parts + 1] = L["ELEGIDA POR "] .. math.floor(e.pick) .. "%" end
		if e.recommended then parts[#parts + 1] = L["RECOMENDADA"] end
		parts[#parts + 1] = SRC_LABEL[src] or ""
		r.sub:SetText(table.concat(parts, "  ·  "))
	end, L["SIN BUILDS PARA ESTA ESPECIALIZACIÓN"])
end

---------------------------------------------------------------------------
-- EQUIPO (BiS)
---------------------------------------------------------------------------
local SLOT_ORDER = { "Head", "Neck", "Shoulders", "Back", "Chest", "Wrist", "Hands", "Waist", "Legs", "Feet",
	"Finger 1", "Finger 2", "Finger", "Trinket 1", "Trinket 2", "Trinket", "Main Hand", "Two Hand", "Off Hand" }
local SLOT_RANK = {}
for i, s in ipairs(SLOT_ORDER) do SLOT_RANK[s] = i end

local function ItemRow(l)
	local r = UI.RowBase(l)
	r.slot = HUI:CreateText(r, 8, C.dim, true)
	r.slot:SetPoint("LEFT", 6, 0)
	r.slot:SetWidth(84)
	r.slot:SetJustifyH("LEFT")
	r.icon = UI.Icon(r, 26)
	r.icon:SetPoint("LEFT", 92, 0)
	r.name = HUI:CreateText(r, 11, C.text, true)
	r.name:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 8, -1)
	r.name:SetWidth(400)
	r.name:SetJustifyH("LEFT")
	r.src = HUI:CreateText(r, 9, C.dim)
	r.src:SetPoint("BOTTOMLEFT", r.icon, "BOTTOMRIGHT", 8, 1)
	r.src:SetWidth(400)
	r.src:SetJustifyH("LEFT")
	r.mid = HUI:CreateText(r, 9, GREEN)
	r.mid:SetPoint("LEFT", 540, 0)
	r.mid:SetWidth(260)
	r.mid:SetJustifyH("LEFT")
	r.state = HUI:CreateText(r, 9, C.dim, true)
	r.state:SetPoint("RIGHT", -8, 0)
	r:SetScript("OnEnter", function(self)
		if not self.e or self.e.header then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		if self.e.spell then GameTooltip:SetSpellByID(self.e.spell) else GameTooltip:SetItemByID(self.e.id) end
		GameTooltip:Show()
	end)
	r:SetScript("OnLeave", GameTooltip_Hide)
	r:SetScript("OnClick", function(self)
		if self.e and self.e.id and IsModifiedClick("CHATLINK") then
			local _, link = Safe(C_Item.GetItemInfo, self.e.id)
			if link then ChatEdit_InsertLink(link) end
		end
	end)
	return r
end

local function FillItem(r, e)
	r.e = e
	Header(r, e.header and true or false)
	local show = not e.header
	r.slot:SetShown(show)
	r.icon:SetShown(show)
	r.name:SetShown(show)
	r.src:SetShown(show)
	r.mid:SetShown(show)
	r.state:SetShown(show)
	if e.header then r.hdr:SetText(e.header) return end
	r.slot:SetText(e.slot or "")
	if e.spell then
		local name, icon = SpellName(e.spell)
		r.icon:SetTexture(icon)
		r.name:SetText(name or ("SPELL " .. e.spell))
		r.name:SetTextColor(unpack(C.text))
	else
		local name, quality, icon = ItemName(e.id)
		r.icon:SetTexture(icon)
		r.name:SetText(name or ("ITEM " .. e.id))
		r.name:SetTextColor(CP.QualityColor(quality))
	end
	r.src:SetText(e.source or "")
	r.mid:SetText(e.mid or "")
	r.mid:SetTextColor(unpack(e.midColor or GREEN))
	r.state:SetText(e.state or "")
	r.state:SetTextColor(unpack(e.stateColor or C.dim))
end

local function ItemState(id, consumable)
	if IsEquipped(id) then return L["EQUIPADO"], GREEN end
	local n = Count(id)
	if consumable then
		if n > 0 then return "x" .. n, C.text end
		return L["NO TIENES"], C.warn
	end
	if n > 0 then return L["EN BOLSAS / BANCO"], C.warn end
end

function CX:Build_gear(parent)
	local f = CreateFrame("Frame", nil, parent)
	f:SetPoint("TOPLEFT", 0, TOP)
	f:SetSize(W, H)
	f.list = UI.NewList(f, 0, 0, W, H, 32, ItemRow)
	return f
end

function CX:Refresh_gear(f)
	local list, src = self:Section("gear")
	local ench = self:Section("enchants")
	local items = {}
	for _, e in ipairs(type(list) == "table" and list or {}) do
		if type(e) == "table" and e.itemId then
			local st, stc = ItemState(e.itemId)
			local en = type(ench) == "table" and type(ench[e.slot]) == "table" and ench[e.slot][1]
			local enName = en and (en.spellId and SpellName(en.spellId) or ItemName(en.id))
			local extra = {}
			if e.pop then extra[#extra + 1] = string.format(L["%d%% LO LLEVAN"], e.pop) end
			if e.ilvl then extra[#extra + 1] = "ILVL " .. e.ilvl end
			items[#items + 1] = { id = e.itemId, slot = tostring(e.slot or ""):upper(),
				source = (e.source or "") .. (#extra > 0 and ((e.source and "  ·  " or "") .. table.concat(extra, "  ·  ")) or ""),
				mid = enName and ("ENC: " .. enName) or nil, state = st, stateColor = stc,
				rank = SLOT_RANK[e.slot] or 99 }
		end
	end
	table.sort(items, function(a, b) return a.rank < b.rank end)
	f.list:SetItems(items, FillItem, L["SIN BIS EN "] .. (SRC_LABEL[src] or L["LA FUENTE"]) .. L[" PARA ESTA SPEC"])
end

---------------------------------------------------------------------------
-- MEJORAS: encantamientos · gemas · consumibles · artesanía
---------------------------------------------------------------------------
local CONS = { { "flask", L["FRASCO"] }, { "potions", L["POCIÓN"] }, { "healthPotion", L["POCIÓN DE VIDA"] },
	{ "food", L["COMIDA"] }, { "augmentRune", L["RUNA"] }, { "weaponBuff", L["ACEITE / PIEDRA"] } }

function CX:Build_enh(parent)
	local f = CreateFrame("Frame", nil, parent)
	f:SetPoint("TOPLEFT", 0, TOP)
	f:SetSize(W, H)
	f.list = UI.NewList(f, 0, 0, W, H, 30, ItemRow)
	return f
end

local function IdOf(v) return type(v) == "table" and (v.itemId or v.id) or v end

function CX:Refresh_enh(f)
	local items = {}
	local ench = self:Section("enchants")
	if type(ench) == "table" then
		items[#items + 1] = { header = L["ENCANTAMIENTOS"] }
		local slots = {}
		for slot in pairs(ench) do slots[#slots + 1] = slot end
		table.sort(slots, function(a, b) return (SLOT_RANK[a] or 99) < (SLOT_RANK[b] or 99) end)
		for _, slot in ipairs(slots) do
			for i, e in ipairs(type(ench[slot]) == "table" and ench[slot] or {}) do
				if type(e) == "table" and (e.id or e.spellId) then
					local st, stc
					if not e.spellId then st, stc = ItemState(e.id, true) end
					if st == L["NO TIENES"] then st = "" end
					items[#items + 1] = { id = not e.spellId and e.id or nil, spell = e.spellId, slot = i == 1 and slot:upper() or "",
						state = st, stateColor = stc }
				end
			end
		end
	end
	local gems = self:Section("gems")
	if type(gems) == "table" and #gems > 0 then
		items[#items + 1] = { header = L["GEMAS"] }
		for _, g in ipairs(gems) do
			if type(g) == "table" then
				if g.primary then
					local st, stc = ItemState(g.primary, true)
					items[#items + 1] = { id = g.primary, slot = L["PRINCIPAL"], state = st, stateColor = stc }
				end
				for _, id in ipairs(type(g.secondary) == "table" and g.secondary or {}) do
					local st, stc = ItemState(id, true)
					items[#items + 1] = { id = id, slot = L["SECUNDARIA"], state = st, stateColor = stc }
				end
			elseif type(g) == "number" then
				local st, stc = ItemState(g, true)
				items[#items + 1] = { id = g, slot = L["GEMA"], state = st, stateColor = stc }
			end
		end
	end
	local cons = self:Section("consumables")
	if type(cons) == "table" then
		items[#items + 1] = { header = L["CONSUMIBLES"] }
		for _, c in ipairs(CONS) do
			for i, id in ipairs(type(cons[c[1]]) == "table" and cons[c[1]] or {}) do
				id = IdOf(id)
				if id then
					local st, stc = ItemState(id, true)
					items[#items + 1] = { id = id, slot = i == 1 and c[2] or "", state = st, stateColor = stc }
				end
			end
		end
	end
	local craft = self:Section("crafting")
	if type(craft) == "table" then
		local any = false
		for _, k in ipairs({ { "crafts", L["FABRICADO"] }, { "embellishments", L["ADORNO"] } }) do
			for i, v in ipairs(type(craft[k[1]]) == "table" and craft[k[1]] or {}) do
				local id = IdOf(v)
				if id then
					if not any then items[#items + 1] = { header = L["ARTESANÍA"] } any = true end
					local st, stc = ItemState(id)
					items[#items + 1] = { id = id, slot = i == 1 and k[2] or "", state = st, stateColor = stc }
				end
			end
		end
	end
	f.list:SetItems(items, FillItem, L["SIN DATOS DE MEJORAS PARA ESTA SPEC"])
end

---------------------------------------------------------------------------
-- ABALORIOS (tier list)
---------------------------------------------------------------------------
local TIER_COLOR = { S = { 1, 0.5, 0 }, A = { 0.64, 0.21, 0.93 }, B = { 0, 0.44, 0.87 }, C = { 0.12, 1, 0 },
	D = { 0.62, 0.62, 0.62 } }

function CX:Build_trinkets(parent)
	local f = CreateFrame("Frame", nil, parent)
	f:SetPoint("TOPLEFT", 0, TOP)
	f:SetSize(W, H)
	f.list = UI.NewList(f, 0, 0, W, H, 32, ItemRow)
	return f
end

function CX:Refresh_trinkets(f)
	local list, src = self:Section("trinkets")
	local order = { S = 1, A = 2, B = 3, C = 4, D = 5, F = 6 }
	local items = {}
	for _, e in ipairs(type(list) == "table" and list or {}) do
		if type(e) == "table" and e.itemId then
			local st, stc = ItemState(e.itemId)
			local tier = tostring(e.tier or "?")
			local c = TIER_COLOR[tier] or C.dim
			items[#items + 1] = { id = e.itemId, slot = string.format("|cff%02x%02x%02xTIER %s|r", c[1] * 255, c[2] * 255, c[3] * 255, tier),
				state = st, stateColor = stc, rank = order[tier] or 9 }
		end
	end
	table.sort(items, function(a, b) return a.rank < b.rank end)
	f.list:SetItems(items, FillItem, L["SIN TIER LIST DE ABALORIOS EN "] .. (SRC_LABEL[src] or L["LA FUENTE"]))
end

---------------------------------------------------------------------------
-- Registro en CP-1
---------------------------------------------------------------------------
local function HasCodex() return CP:CodexData() ~= nil end

CP:RegisterPage("CODEX", "CODEX", function(parent) return CX:Build(parent) end, function() CX:Refresh() end, HasCodex)

do
	local w = CreateFrame("Frame")
	HUI:SafeRegister(w, "TRAIT_CONFIG_CREATED", "TRAIT_CONFIG_UPDATED", "PLAYER_SPECIALIZATION_CHANGED",
		"ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD", "GET_ITEM_INFO_RECEIVED", "BAG_UPDATE_DELAYED",
		"COMBAT_RATING_UPDATE", "CONFIG_COMMIT_FAILED")
	w:SetScript("OnEvent", function(_, event, arg1)
		if event == "TRAIT_CONFIG_CREATED" then
			CX:OnConfigCreated(arg1)
			return
		elseif event == "CONFIG_COMMIT_FAILED" then
			if CX.pendingName then HUI:Print(L["|cffff2a1aBlizzard rechazó el cambio de talentos.|r"]) CX.pendingName = nil end
			return
		end
		if not (CP.frame and CP.frame:IsShown() and CP.page == "CODEX") then return end
		if w.queued then return end
		w.queued = true
		C_Timer.After(event == "GET_ITEM_INFO_RECEIVED" and 0.4 or 0.15, function() w.queued = false CX:Refresh() end)
	end)
end
