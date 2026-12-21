-- HardwareUI · Páginas de CP-1: SETS · TITLES · CURRENCY · REP · ALTS  (CODEX va en Codex.lua)
--
-- Cada página se construye la primera vez que se abre. Las que dependen de
-- una API que no exista en el cliente (Forever) no muestran su pestaña.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media
local CP = HUI.Character
if not CP then return end

local FOREVER = HUI.IS_FOREVER
local Safe, Key, Plain = CP.Safe, CP.Key, CP.Plain
local GREEN = { 0.40, 0.85, 0.48, 1 }
local PAGE_W, PAGE_H = 980, 482

---------------------------------------------------------------------------
-- Piezas comunes
---------------------------------------------------------------------------
local function NewPage(parent, y, h)
	local p = CreateFrame("Frame", nil, parent)
	p:SetPoint("TOPLEFT", 10, y or -68)
	p:SetSize(PAGE_W, h or PAGE_H)
	-- ESTELAR: cabecera de 26 y ventana de 720 → la página sube y crece
	if HUI.isEstelar and not y then
		p:SetPoint("TOPLEFT", 10, -36)
		p:SetSize(PAGE_W, (h or PAGE_H) + 96)
	end
	-- ALEGRE v3: ventana más grande con las pestañas abajo → la página se
	-- agranda (escala) hasta llenar el hueco entre la cabecera y las pestañas
	local A3 = CP.A3
	if A3 and HUI.isAlegre and not y and parent == CP.frame then
		local top = 76 -- debajo de la x de cerrar
		local sc = math.min((A3.W - 2 * A3.PAD) / PAGE_W, (A3.CONTENT_B - top) / (h or PAGE_H))
		p:SetScale(sc)
		p:ClearAllPoints()
		p:SetPoint("TOPLEFT", A3.PAD / sc, -top / sc)
	end
	-- MINIMAL (2026-12-20): CP-1 de 1200 de ancho → la página se agranda
	-- hasta llenar el hueco entre la cabecera y los accesos
	if HUI.isMinimal and not y and parent == CP.frame then
		local top, pad = 72, 16
		local sc = math.min((parent:GetWidth() - 2 * pad) / PAGE_W, (parent:GetHeight() - top - 74) / (h or PAGE_H)) -- 74: deja libre la fila de accesos
		p:SetScale(sc)
		p:ClearAllPoints()
		p:SetPoint("TOPLEFT", pad / sc, -top / sc)
	end
	return p
end

local function NewSearch(parent, w, onChange, placeholder)
	local e = CreateFrame("EditBox", nil, parent)
	e:SetSize(w, 20)
	e:SetAutoFocus(false)
	e:SetFont(M.font, HUI:FS(10), "")
	e:SetTextColor(unpack(C.text))
	e:SetTextInsets(6, 6, 0, 0)
	HUI:CreateBackground(e, C.bgHi)
	HUI:CreateBorder(e)
	local ph = HUI:CreateText(e, 9, C.dim)
	ph:SetPoint("LEFT", 6, 0)
	ph:SetText(placeholder or L["BUSCAR..."])
	e:SetScript("OnTextChanged", function(self)
		ph:SetShown(self:GetText() == "")
		onChange(self:GetText():lower())
	end)
	e:SetScript("OnEscapePressed", function(self) self:SetText("") self:ClearFocus() end)
	e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	return e
end

-- Lista con rueda: makeRow(list) crea una fila; render(row, item) la rellena
local function NewList(parent, x, y, w, h, rowH, makeRow)
	local l = CreateFrame("Frame", nil, parent)
	l:SetPoint("TOPLEFT", x, y)
	l:SetSize(w, h)
	HUI:CreateBackground(l, C.bgHi)
	HUI:CreateBorder(l)
	l.offset, l.items, l.rows = 0, {}, {}
	l.visible = math.floor((h - 8) / rowH)
	for i = 1, l.visible do
		local r = makeRow(l)
		r:SetSize(w - 16, rowH - 2)
		r:SetPoint("TOPLEFT", 5, -4 - (i - 1) * rowH)
		r:Hide()
		l.rows[i] = r
	end
	l.thumb = l:CreateTexture(nil, "OVERLAY")
	l.thumb:SetTexture(M.white)
	l.thumb:SetVertexColor(unpack(C.dim))
	l.thumb:SetWidth(3)
	l.empty = HUI:CreateText(l, 9, C.dim)
	l.empty:SetPoint("TOPLEFT", 10, -10)
	l:EnableMouseWheel(true)
	l:SetScript("OnMouseWheel", function(self, d) self:Scroll(-d * 3) end)
	function l:SetItems(items, render, emptyText)
		self.items, self.render = items, render
		self.empty:SetText(emptyText or L["SIN RESULTADOS"])
		self:Scroll(0)
	end
	function l:Scroll(n)
		local max = math.max(0, #self.items - self.visible)
		self.offset = math.max(0, math.min(max, self.offset + n))
		for i, r in ipairs(self.rows) do
			local it = self.items[i + self.offset]
			if it then self.render(r, it) r:Show() else r:Hide() end
		end
		self.empty:SetShown(#self.items == 0)
		if max > 0 then
			local hh = self:GetHeight() - 8
			local th = math.max(16, hh * self.visible / #self.items)
			self.thumb:SetHeight(th)
			self.thumb:ClearAllPoints()
			self.thumb:SetPoint("TOPRIGHT", -3, -4 - (hh - th) * self.offset / max)
			self.thumb:Show()
		else
			self.thumb:Hide()
		end
	end
	return l
end

local function RowBase(list, clickable)
	local r = CreateFrame("Button", nil, list)
	if clickable ~= false then
		local hl = r:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		hl:SetColorTexture(C.ink[1], C.ink[2], C.ink[3], 0.06)
	end
	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	return r
end

local function Icon(r, size)
	local t = r:CreateTexture(nil, "ARTWORK")
	t:SetSize(size, size)
	t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	return t
end

local function Fmt(n) return BreakUpLargeNumbers and BreakUpLargeNumbers(n) or tostring(n) end

---------------------------------------------------------------------------
-- SETS (gestor de equipo)
---------------------------------------------------------------------------
local ES = C_EquipmentSet
local function HasSets() return ES and ES.GetEquipmentSetIDs and ES.GetEquipmentSetInfo and true end

local function SpecName(index)
	if not index or FOREVER then return end
	local _, name = Safe(C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo or GetSpecializationInfo, index)
	return name
end

local function BuildSets(parent)
	local p = NewPage(parent)
	local title = HUI:CreateText(p, 9, C.dim, true)
	title:SetPoint("TOPLEFT", 0, -4)
	title:SetText(L["SETS DE EQUIPO"])
	local nameBox = NewSearch(p, 200, function() end, L["NOMBRE DEL SET NUEVO..."])
	nameBox:SetPoint("TOPRIGHT", -110, 0)
	local create = Key(p, 104, L["GUARDAR NUEVO"], function()
		local name = Plain(nameBox:GetText())
		if name == "" then HUI:Print(L["Escribe un nombre para el set."]) return end
		if InCombatLockdown() then HUI:Print(L["No disponible en combate."]) return end
		local icon = GetInventoryItemTexture("player", 5) or 134400
		local ok = pcall(ES.CreateEquipmentSet, name, icon)
		if ok then
			HUI:Print("Set \"" .. name .. L["\" guardado con el equipo actual."])
			nameBox:SetText("")
			nameBox:ClearFocus()
		else
			HUI:Print(L["No se pudo crear el set (¿nombre repetido?)."])
		end
	end, L["Crea un set con lo que llevas puesto"])
	create:SetPoint("TOPRIGHT", 0, -1)

	p.list = NewList(p, 0, -28, PAGE_W, PAGE_H - 52, 40, function(l)
		local r = RowBase(l)
		r.icon = Icon(r, 32)
		r.icon:SetPoint("LEFT", 4, 0)
		r.led = HUI:CreateLED(r, 6)
		r.led:SetPoint("LEFT", r.icon, "RIGHT", 8, 8)
		r.name = HUI:CreateText(r, 12, C.text, true)
		r.name:SetPoint("LEFT", r.led, "RIGHT", 6, 0)
		r.sub = HUI:CreateText(r, 9, C.dim, true)
		r.sub:SetPoint("TOPLEFT", r.led, "BOTTOMLEFT", 0, -6)
		r.del = Key(r, 60, L["BORRAR"], function(b)
			if not IsShiftKeyDown() then HUI:Print(L["Mayús + clic en BORRAR para borrar el set."]) return end
			pcall(ES.DeleteEquipmentSet, b:GetParent().setID)
		end, L["Mayús + clic para borrar"])
		r.del:SetPoint("RIGHT", -6, 0)
		r.save = Key(r, 70, L["ACTUALIZAR"], function(b)
			if InCombatLockdown() then HUI:Print(L["No disponible en combate."]) return end
			pcall(ES.SaveEquipmentSet, b:GetParent().setID)
			HUI:Print(L["Set actualizado con el equipo actual."])
		end, L["Guarda en el set lo que llevas puesto ahora"])
		r.save:SetPoint("RIGHT", r.del, "LEFT", -4, 0)
		r.spec = Key(r, 130, "", function(b, button)
			local id = b:GetParent().setID
			if button == "RightButton" then
				pcall(ES.UnassignEquipmentSetSpec, id)
			else
				local cur = Safe(ES.GetEquipmentSetAssignedSpec, id) or 0
				local n = GetNumSpecializations and GetNumSpecializations() or 0
				if n > 0 then pcall(ES.AssignSpecToEquipmentSet, id, cur % n + 1) end
			end
			CP:QueuePage("SETS")
		end, L["Clic: asignar a la siguiente especialización (se equipa al cambiar) · Clic derecho: quitar"])
		r.spec:SetPoint("RIGHT", r.save, "LEFT", -4, 0)
		r.spec:SetShown(not FOREVER and ES.AssignSpecToEquipmentSet ~= nil)
		r.equip = Key(r, 70, L["EQUIPAR"], function(b)
			if InCombatLockdown() then HUI:Print(L["No disponible en combate."]) return end
			pcall(ES.UseEquipmentSet, b:GetParent().setID)
		end)
		r.equip:SetPoint("RIGHT", r.spec:IsShown() and r.spec or r.save, "LEFT", -4, 0)
		r:SetScript("OnEnter", function(self)
			if GameTooltip.SetEquipmentSet then
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				pcall(GameTooltip.SetEquipmentSet, GameTooltip, self.setID)
				GameTooltip:Show()
			end
		end)
		r:SetScript("OnLeave", GameTooltip_Hide)
		return r
	end)
	return p
end

local function RefreshSets(p)
	local items = {}
	for _, id in ipairs(Safe(ES.GetEquipmentSetIDs) or {}) do
		local name, icon, setID, isEquipped, numItems, numEquipped, numInInventory, numLost =
			Safe(ES.GetEquipmentSetInfo, id)
		if name then
			items[#items + 1] = { id = setID or id, name = name, icon = icon, equipped = isEquipped,
				num = numItems or 0, have = numEquipped or 0, bags = numInInventory or 0, lost = numLost or 0,
				spec = Safe(ES.GetEquipmentSetAssignedSpec, setID or id) }
		end
	end
	table.sort(items, function(a, b) return a.name:lower() < b.name:lower() end)
	p.list:SetItems(items, function(r, e)
		r.setID = e.id
		r.icon:SetTexture(e.icon or 134400)
		r.name:SetText(e.name:upper())
		r.led:SetState(e.equipped and "on" or "off")
		local parts = { e.num .. L[" PIEZAS"] }
		if e.equipped then parts[#parts + 1] = L["|cff66d97aPUESTO|r"]
		else parts[#parts + 1] = e.have .. L[" PUESTAS"] end
		if e.bags > 0 then parts[#parts + 1] = e.bags .. L[" EN BOLSAS"] end
		if e.lost > 0 then parts[#parts + 1] = "|cffff2a1a" .. e.lost .. L[" FALTAN|r"] end
		r.sub:SetText(table.concat(parts, "  ·  "))
		local spec = SpecName(e.spec)
		r.spec.text:SetText(spec and ("SPEC: " .. spec:upper()) or L["SIN SPEC"])
	end, L["NO HAY SETS · ESCRIBE UN NOMBRE Y PULSA GUARDAR NUEVO"])
end

---------------------------------------------------------------------------
-- TITLES
---------------------------------------------------------------------------
local function HasTitles() return GetNumTitles and IsTitleKnown and GetTitleName and SetCurrentTitle and true end

local function BuildTitles(parent)
	local p = NewPage(parent)
	local title = HUI:CreateText(p, 9, C.dim, true)
	title:SetPoint("TOPLEFT", 0, -4)
	p.count = title
	p.search = NewSearch(p, 220, function(q) p.query = q CP:QueuePage("TITLES") end)
	p.search:SetPoint("TOPRIGHT", 0, 0)
	p.list = NewList(p, 0, -28, PAGE_W, PAGE_H - 52, 24, function(l)
		local r = RowBase(l)
		r.led = HUI:CreateLED(r, 6)
		r.led:SetPoint("LEFT", 6, 0)
		r.name = HUI:CreateText(r, 11, C.text, true)
		r.name:SetPoint("LEFT", r.led, "RIGHT", 8, 0)
		r:SetScript("OnClick", function(self)
			SetCurrentTitle(self.titleID)
			HUI:Sound("click")
			C_Timer.After(0.3, function() CP:QueuePage("TITLES") end)
		end)
		return r
	end)
	return p
end

local function RefreshTitles(p)
	local q = p.query or ""
	local cur = Safe(GetCurrentTitle) or -1
	local items = {}
	local known = 0
	for i = 1, (Safe(GetNumTitles) or 0) do
		if Safe(IsTitleKnown, i) then
			known = known + 1
			local name = Plain(Safe(GetTitleName, i) or "")
			if name ~= "" and (q == "" or name:lower():find(q, 1, true)) then
				items[#items + 1] = { id = i, name = name }
			end
		end
	end
	table.sort(items, function(a, b) return a.name:lower() < b.name:lower() end)
	if q == "" then table.insert(items, 1, { id = -1, name = L["SIN TÍTULO"] }) end
	p.count:SetText(L["TÍTULOS CONOCIDOS · "] .. known)
	p.list:SetItems(items, function(r, e)
		r.titleID = e.id
		local on = (e.id == cur) or (e.id == -1 and cur <= 0)
		r.led:SetState(on and "on" or "off")
		r.name:SetText(e.name:upper())
		r.name:SetTextColor(unpack(on and C.accent or C.text))
	end)
end

---------------------------------------------------------------------------
-- CURRENCY
---------------------------------------------------------------------------
local CI = C_CurrencyInfo
local function HasCurrency() return CI and CI.GetCurrencyListSize and CI.GetCurrencyListInfo and true end

local function BuildCurrency(parent)
	local p = NewPage(parent)
	p.money = HUI:CreateText(p, 11, C.text, true)
	p.money:SetPoint("TOPLEFT", 0, -3)
	p.search = NewSearch(p, 220, function(q) p.query = q CP:QueuePage("CURRENCY") end)
	p.search:SetPoint("TOPRIGHT", 0, 0)
	p.list = NewList(p, 0, -28, PAGE_W, PAGE_H - 52, 24, function(l)
		local r = RowBase(l)
		r.icon = Icon(r, 18)
		r.icon:SetPoint("LEFT", 6, 0)
		r.chev = HUI:CreateIcon(r, "chevron_down", 10, C.dim, "OVERLAY")
		r.chev:SetPoint("LEFT", 8, 0)
		r.name = HUI:CreateText(r, 11, C.text, true)
		r.name:SetPoint("LEFT", r.icon, "RIGHT", 8, 0)
		r.qty = HUI:CreateText(r, 11, C.text, true)
		r.qty:SetPoint("RIGHT", -8, 0)
		r.line = HUI:CreateLine(r)
		r.line:SetPoint("BOTTOMLEFT", 0, 0)
		r.line:SetPoint("BOTTOMRIGHT", 0, 0)
		r:SetScript("OnClick", function(self)
			local e = self.e
			if not e then return end
			if e.header then
				pcall(CI.ExpandCurrencyList, e.index, not e.expanded)
				CP:QueuePage("CURRENCY")
			elseif IsModifiedClick("CHATLINK") and CI.GetCurrencyListLink then
				local link = Safe(CI.GetCurrencyListLink, e.index)
				if link then ChatEdit_InsertLink(link) end
			end
		end)
		r:SetScript("OnEnter", function(self)
			if self.e and not self.e.header then
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:SetCurrencyToken(self.e.index)
				GameTooltip:Show()
			end
		end)
		r:SetScript("OnLeave", GameTooltip_Hide)
		return r
	end)
	return p
end

local function RefreshCurrency(p)
	p.money:SetText(L["ORO  "] .. GetMoneyString(GetMoney(), true))
	local q = p.query or ""
	local items = {}
	for i = 1, (Safe(CI.GetCurrencyListSize) or 0) do
		local info = Safe(CI.GetCurrencyListInfo, i)
		if info and info.name then
			if info.isHeader then
				if q == "" then
					items[#items + 1] = { index = i, header = true, name = info.name, expanded = info.isHeaderExpanded }
				end
			elseif q == "" or info.name:lower():find(q, 1, true) then
				items[#items + 1] = { index = i, name = info.name, icon = info.iconFileID,
					qty = info.quantity or 0, max = info.maxQuantity or 0 }
			end
		end
	end
	p.list:SetItems(items, function(r, e)
		r.e = e
		if e.header then
			r.icon:Hide()
			r.chev:Show()
			r.chev:SetTexture(HUI:IconPath(e.expanded and "chevron_down" or "chevron_up"))
			r.name:SetText(e.name:upper())
			r.name:SetTextColor(unpack(C.dim))
			r.qty:SetText("")
			r.line:Show()
		else
			r.icon:Show()
			r.icon:SetTexture(e.icon or 134400)
			r.chev:Hide()
			r.name:SetText(e.name)
			r.name:SetTextColor(unpack(C.text))
			local full = e.max > 0 and e.qty >= e.max
			r.qty:SetText(e.max > 0 and (Fmt(e.qty) .. " |cff8a8a87/ " .. Fmt(e.max) .. "|r") or Fmt(e.qty))
			r.qty:SetTextColor(unpack(full and C.warn or C.text))
			r.line:Hide()
		end
	end)
end

---------------------------------------------------------------------------
-- ALTS (se guardan al entrar y al cambiar algo)
---------------------------------------------------------------------------
local function AltDB()
	HUI.db.alts = HUI.db.alts or {}
	return HUI.db.alts
end

local function CaptureAlt()
	local realm, name = GetRealmName(), UnitName("player")
	if not realm or not name then return end
	local db = AltDB()
	db[realm] = db[realm] or {}
	local e = db[realm][name] or {}
	local _, class = UnitClass("player")
	e.class, e.level, e.race = class, UnitLevel("player"), UnitRace("player")
	local _, equipped = Safe(GetAverageItemLevel)
	if equipped then e.ilvl = math.floor(equipped * 10 + 0.5) / 10 end
	local _, specName = CP:SpecInfo()
	e.spec = specName
	e.money = GetMoney()
	e.at = time()
	if not FOREVER then
		local s = C_PlayerInfo and C_PlayerInfo.GetPlayerMythicPlusRatingSummary and Safe(C_PlayerInfo.GetPlayerMythicPlusRatingSummary, "player")
		e.score = s and s.currentSeasonScore
		local lvl = C_MythicPlus and Safe(C_MythicPlus.GetOwnedKeystoneLevel)
		local map = C_MythicPlus and Safe(C_MythicPlus.GetOwnedKeystoneChallengeMapID)
		local mapName = map and C_ChallengeMode and Safe(C_ChallengeMode.GetMapUIInfo, map)
		e.key = (lvl and lvl > 0 and mapName) and ("+" .. lvl .. " " .. mapName) or nil
	end
	db[realm][name] = e
end

local function Age(t)
	local d = time() - (t or 0)
	if d < 3600 then return L["AHORA"] end
	if d < 86400 then return math.floor(d / 3600) .. "H" end
	return math.floor(d / 86400) .. "D"
end

local COLS = { { L["PERSONAJE"], 0, 200 }, { "LV", 210, 40 }, { "ILVL", 260, 60 }, { "SPEC", 330, 150 },
	{ "M+", 490, 60 }, { L["LLAVE"], 560, 170 }, { L["ORO"], 740, 150 }, { L["VISTO"], 900, 60 } }

local function BuildAlts(parent)
	local p = NewPage(parent)
	p.total = HUI:CreateText(p, 9, C.dim, true)
	p.total:SetPoint("TOPLEFT", 0, -4)
	local hint = HUI:CreateText(p, 8, C.dim)
	hint:SetPoint("TOPRIGHT", 0, -4)
	hint:SetText(L["MAYÚS + CLIC DERECHO: OLVIDAR PERSONAJE"])
	for _, c in ipairs(COLS) do
		if not (FOREVER and (c[1] == "M+" or c[1] == L["LLAVE"] or c[1] == "SPEC")) then
			local t = HUI:CreateText(p, 8, C.dim, true)
			t:SetPoint("TOPLEFT", 10 + c[2], -22)
			t:SetText(c[1])
		end
	end
	p.list = NewList(p, 0, -36, PAGE_W, PAGE_H - 60, 24, function(l)
		local r = RowBase(l)
		r.cells = {}
		for i, c in ipairs(COLS) do
			local t = HUI:CreateText(r, i == 1 and 11 or 10, C.text, true)
			t:SetPoint("LEFT", 5 + c[2], 0)
			t:SetWidth(c[3])
			t:SetJustifyH("LEFT")
			r.cells[i] = t
		end
		r:SetScript("OnClick", function(self, button)
			if button == "RightButton" and IsShiftKeyDown() and self.e and not self.e.me then
				local db = AltDB()
				if db[self.e.realm] then db[self.e.realm][self.e.name] = nil end
				if HUI.db.gold and HUI.db.gold[self.e.realm] then HUI.db.gold[self.e.realm][self.e.name] = nil end
				local st = HUI.db.stock and HUI.db.stock.chars and HUI.db.stock.chars[self.e.realm]
				if st then st[self.e.name] = nil end
				HUI:Print(self.e.name .. L[" olvidado."])
				CP:QueuePage("ALTS")
			end
		end)
		return r
	end)
	return p
end

local function RefreshAlts(p)
	CaptureAlt()
	local myRealm, me = GetRealmName(), UnitName("player")
	local items, total = {}, 0
	for realm, chars in pairs(AltDB()) do
		for name, e in pairs(chars) do
			items[#items + 1] = { realm = realm, name = name, d = e, me = (realm == myRealm and name == me) }
			total = total + (e.money or 0)
		end
	end
	table.sort(items, function(a, b)
		if a.me ~= b.me then return a.me end
		local la, lb = a.d.level or 0, b.d.level or 0
		if la ~= lb then return la > lb end
		return (a.d.ilvl or 0) > (b.d.ilvl or 0)
	end)
	p.total:SetText(string.format(L["%d PERSONAJES  ·  ORO TOTAL  %s"], #items, GetMoneyString(total, true)))
	p.list:SetItems(items, function(r, it)
		r.e = it
		local e, c = it.d, it.d.class and RAID_CLASS_COLORS[it.d.class]
		local cells = r.cells
		cells[1]:SetText((it.me and "> " or "") .. it.name .. " |cff8a8a87" .. it.realm .. "|r")
		if c then cells[1]:SetTextColor(c.r, c.g, c.b) else cells[1]:SetTextColor(unpack(C.text)) end
		cells[2]:SetText(e.level or "")
		cells[3]:SetText(e.ilvl and string.format("%.1f", e.ilvl) or "")
		cells[4]:SetText(not FOREVER and (e.spec or ""):upper() or "")
		cells[5]:SetText(not FOREVER and e.score and e.score > 0 and Fmt(math.floor(e.score)) or "")
		cells[6]:SetText(not FOREVER and (e.key or ""):upper() or "")
		cells[7]:SetText(e.money and GetMoneyString(e.money, true) or "")
		cells[8]:SetText(it.me and L["AHORA"] or Age(e.at))
		for i = 2, #cells do cells[i]:SetTextColor(unpack(i == 8 and C.dim or C.text)) end
	end)
end

do
	local w = CreateFrame("Frame")
	HUI:SafeRegister(w, "PLAYER_ENTERING_WORLD", "PLAYER_LOGOUT", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP",
		"PLAYER_SPECIALIZATION_CHANGED", "CHALLENGE_MODE_COMPLETED", "MYTHIC_PLUS_CURRENT_AFFIX_UPDATE")
	w:SetScript("OnEvent", function(_, event)
		if not HUI.db then return end
		if event == "PLAYER_ENTERING_WORLD" then
			C_Timer.After(4, CaptureAlt)
		elseif event == "PLAYER_LOGOUT" then
			pcall(CaptureAlt)
		elseif not w.queued then
			w.queued = true
			C_Timer.After(2, function() w.queued = false CaptureAlt() end)
		end
	end)
end

---------------------------------------------------------------------------
-- REP (reputaciones: normales, renombre, amistad y paragón)
---------------------------------------------------------------------------
local REP = C_Reputation
local function HasRep()
	return (REP and REP.GetNumFactions and REP.GetFactionDataByIndex) or (GetNumFactions and GetFactionInfo) and true
end

-- Facción i → tabla común (API moderna o clásica según el cliente)
local function FactionAt(i)
	if REP and REP.GetFactionDataByIndex then
		local d = Safe(REP.GetFactionDataByIndex, i)
		if not d then return end
		return { index = i, id = d.factionID, name = d.name, desc = d.description, header = d.isHeader,
			hasRep = d.isHeaderWithRep, collapsed = d.isCollapsed, child = d.isChild, watched = d.isWatched,
			reaction = d.reaction, min = d.currentReactionThreshold, max = d.nextReactionThreshold,
			value = d.currentStanding, war = d.atWarWith }
	end
	local name, desc, standing, barMin, barMax, value, war, _, header, collapsed, hasRep, watched, child, id =
		Safe(GetFactionInfo, i)
	if not name then return end
	return { index = i, id = id, name = name, desc = desc, header = header, hasRep = hasRep, collapsed = collapsed,
		child = child, watched = watched, reaction = standing, min = barMin, max = barMax, value = value, war = war }
end

-- Texto de rango + progreso (renombre / amistad / paragón si aplican)
local function Standing(f)
	local label = _G["FACTION_STANDING_LABEL" .. tostring(f.reaction)] or ""
	local cur, max = (f.value or 0) - (f.min or 0), (f.max or 0) - (f.min or 0)
	local c = FACTION_BAR_COLORS and FACTION_BAR_COLORS[f.reaction]
	local color = c and { c.r, c.g, c.b } or { 0.5, 0.5, 0.5 }
	if not FOREVER and f.id then
		if REP.IsMajorFaction and Safe(REP.IsMajorFaction, f.id) and C_MajorFactions then
			local m = Safe(C_MajorFactions.GetMajorFactionData, f.id)
			if m then
				label = "RENOWN " .. (m.renownLevel or 0)
				cur, max = m.renownReputationEarned or 0, m.renownLevelThreshold or 0
				color = { 0.0, 0.6, 1.0 }
				if Safe(C_MajorFactions.HasMaximumRenown, f.id) then cur, max = 1, 1 end
			end
		elseif C_GossipInfo and C_GossipInfo.GetFriendshipReputation then
			local fr = Safe(C_GossipInfo.GetFriendshipReputation, f.id)
			if fr and fr.friendshipFactionID and fr.friendshipFactionID > 0 then
				label = fr.reaction or label
				if fr.nextThreshold then
					cur, max = (fr.standing or 0) - (fr.reactionThreshold or 0), fr.nextThreshold - (fr.reactionThreshold or 0)
				else
					cur, max = 1, 1
				end
			end
		end
		if REP.IsFactionParagon and Safe(REP.IsFactionParagon, f.id) then
			local value, threshold, _, pending = Safe(REP.GetFactionParagonInfo, f.id)
			if value and threshold and threshold > 0 then
				label = pending and L["PARAGON  ·  RECOMPENSA"] or "PARAGON"
				cur, max = value % threshold, threshold
				color = { 0.85, 0.55, 1.0 }
			end
		end
	end
	return tostring(label):upper(), cur, max, color
end

local function BuildRep(parent)
	local p = NewPage(parent)
	p.title = HUI:CreateText(p, 9, C.dim, true)
	p.title:SetPoint("TOPLEFT", 0, -4)
	p.title:SetText(L["REPUTACIÓN  ·  CLIC: VIGILAR EN LA BARRA"])
	local native = Key(p, 120, L["VER EN BLIZZARD"], function() CP:OpenNative("ReputationFrame") end,
		L["Ventana de reputación de Blizzard (guerra, inactivas, detalles)"])
	native:SetPoint("TOPRIGHT", -228, -1)
	CP:NativeButton(native, "ReputationFrame")
	p.search = NewSearch(p, 220, function(q) p.query = q CP:QueuePage("REP") end)
	p.search:SetPoint("TOPRIGHT", 0, 0)
	p.list = NewList(p, 0, -28, PAGE_W, PAGE_H - 52, 26, function(l)
		local r = RowBase(l)
		r.chev = HUI:CreateIcon(r, "chevron_down", 10, C.dim, "OVERLAY")
		r.led = HUI:CreateLED(r, 5)
		r.name = HUI:CreateText(r, 11, C.text, true)
		r.name:SetWidth(330)
		r.name:SetJustifyH("LEFT")
		r.std = HUI:CreateText(r, 9, C.text, true)
		r.std:SetPoint("LEFT", 400, 0)
		r.std:SetWidth(170)
		r.std:SetJustifyH("LEFT")
		r.bar = CreateFrame("StatusBar", nil, r)
		r.bar:SetPoint("LEFT", 580, 0)
		r.bar:SetSize(250, 6)
		r.bar:SetStatusBarTexture(M.white)
		local bg = r.bar:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints()
		bg:SetTexture(M.white)
		bg:SetVertexColor(unpack(C.border))
		r.val = HUI:CreateText(r, 9, C.dim, true)
		r.val:SetPoint("RIGHT", -8, 0)
		r.line = HUI:CreateLine(r)
		r.line:SetPoint("BOTTOMLEFT", 0, 0)
		r.line:SetPoint("BOTTOMRIGHT", 0, 0)
		r:SetScript("OnClick", function(self)
			local f = self.f
			if not f then return end
			if f.header and not (f.hasRep and IsShiftKeyDown()) then
				if REP and REP.ExpandFactionHeader then
					pcall(f.collapsed and REP.ExpandFactionHeader or REP.CollapseFactionHeader, f.index)
				else
					pcall(f.collapsed and ExpandFactionHeader or CollapseFactionHeader, f.index)
				end
			elseif REP and REP.SetWatchedFactionByIndex then
				pcall(REP.SetWatchedFactionByIndex, f.watched and 0 or f.index)
			elseif SetWatchedFactionIndex then
				pcall(SetWatchedFactionIndex, f.watched and 0 or f.index)
			end
			CP:QueuePage("REP")
		end)
		r:SetScript("OnEnter", function(self)
			local f = self.f
			if f and not (f.header and not f.hasRep) then
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:AddLine(f.name, 1, 1, 1)
				if f.desc and f.desc ~= "" then GameTooltip:AddLine(f.desc, 0.7, 0.7, 0.7, true) end
				if f.war then GameTooltip:AddLine(L["EN GUERRA"], 1, 0.2, 0.1) end
				GameTooltip:Show()
			end
		end)
		r:SetScript("OnLeave", GameTooltip_Hide)
		return r
	end)
	return p
end

local function RefreshRep(p)
	local q = p.query or ""
	local n = (REP and REP.GetNumFactions and Safe(REP.GetNumFactions)) or Safe(GetNumFactions) or 0
	local items = {}
	for i = 1, n do
		local f = FactionAt(i)
		if f and f.name then
			if q == "" then
				items[#items + 1] = f
			elseif not f.header or f.hasRep then
				if f.name:lower():find(q, 1, true) then items[#items + 1] = f end
			end
		end
	end
	p.list:SetItems(items, function(r, f)
		r.f = f
		local indent = (f.child and 16 or 0)
		r.chev:ClearAllPoints()
		r.chev:SetPoint("LEFT", 6 + indent, 0)
		r.led:ClearAllPoints()
		r.led:SetPoint("LEFT", 8 + indent, 0)
		r.name:ClearAllPoints()
		r.name:SetPoint("LEFT", 24 + indent, 0)
		local showRep = not f.header or f.hasRep
		r.chev:SetShown(f.header)
		if f.header then r.chev:SetTexture(HUI:IconPath(f.collapsed and "chevron_up" or "chevron_down")) end
		r.led:SetShown(not f.header and f.watched)
		r.line:SetShown(f.header and not f.child)
		if f.header then
			r.name:SetText(f.name:upper())
			r.name:SetTextColor(unpack(f.child and C.text or C.dim))
		else
			r.name:SetText(f.name)
			r.name:SetTextColor(unpack(f.war and C.accent or C.text))
		end
		r.std:SetShown(showRep)
		r.bar:SetShown(showRep)
		r.val:SetShown(showRep)
		if showRep then
			local label, cur, max, color = Standing(f)
			r.std:SetText(label)
			r.std:SetTextColor(color[1], color[2], color[3])
			r.bar:SetMinMaxValues(0, math.max(1, max))
			r.bar:SetValue(math.max(0, cur))
			r.bar:SetStatusBarColor(color[1], color[2], color[3], 0.85)
			r.val:SetText(max > 1 and (Fmt(cur) .. " / " .. Fmt(max)) or L["MÁX"])
		end
	end)
end

---------------------------------------------------------------------------
-- Registro
---------------------------------------------------------------------------
-- Piezas para otros archivos (Codex.lua)
CP.UI = { NewPage = NewPage, NewSearch = NewSearch, NewList = NewList, RowBase = RowBase, Icon = Icon, Fmt = Fmt,
	PAGE_W = PAGE_W, PAGE_H = PAGE_H, GREEN = GREEN }

function CP:QueuePage(key)
	if self.page ~= key then return end
	if self.pqueued then return end
	self.pqueued = true
	C_Timer.After(0.1, function()
		CP.pqueued = false
		local p = CP.pages[key]
		if p and p.frame and p.frame:IsShown() then p.refresh(p.frame) end
	end)
end

CP:RegisterPage("SETS", "SETS", BuildSets, RefreshSets, HasSets)
CP:RegisterPage("TITLES", "TITLES", BuildTitles, RefreshTitles, HasTitles)
CP:RegisterPage("CURRENCY", "CURRENCY", BuildCurrency, RefreshCurrency, HasCurrency)
CP:RegisterPage("REP", "REP", BuildRep, RefreshRep, HasRep)
CP:RegisterPage("ALTS", "ALTS", BuildAlts, RefreshAlts)

-- Refrescos de las páginas abiertas
do
	local w = CreateFrame("Frame")
	HUI:SafeRegister(w, "EQUIPMENT_SETS_CHANGED", "PLAYER_EQUIPMENT_CHANGED", "KNOWN_TITLES_UPDATE",
		"UNIT_NAME_UPDATE", "CURRENCY_DISPLAY_UPDATE", "PLAYER_MONEY", "GET_ITEM_INFO_RECEIVED",
		"PLAYER_SPECIALIZATION_CHANGED", "BAG_UPDATE_DELAYED", "UPDATE_FACTION", "MAJOR_FACTION_RENOWN_LEVEL_CHANGED")
	w:SetScript("OnEvent", function(_, event)
		if not (CP.frame and CP.frame:IsShown()) or CP.page == "GEAR" then return end
		if event == "PLAYER_SPECIALIZATION_CHANGED" then
			CP:UpdateBiS()
			CP:LayoutTabs()
		end
		CP:QueuePage(CP.page)
	end)
end
