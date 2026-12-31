-- Enso · Taller: la ventana (2026-12-31). Datos y acciones en Workshop.lua.
--
--  Taller                                                        [×]
--  [DESENCANTAR] [MOLER Y PROSPECTAR] [COLA] [AVISOS]
--  ┌ lista ───────────────────┐ ┌ opciones / materiales ┐
--  │ ico  Nombre      ilv  ×  │ │ …                     │
--  └──────────────────────────┘ └───────────────────────┘
--  estado                                     [ SIGUIENTE ]
--
-- SIGUIENTE es el botón seguro de Workshop.lua, colocado encima de la ventana.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media
local WK, WS = ns.WorkCore, ns.Workshop

local CF = HUI.modules.Config
local U = CF.ui
local HB = U.HB

local W, H, PAD = 760, 560, 18
local LIST_W, SIDE_W = 456, W - 456 - 3 * 18
local TOP, BODY_H = -84, H - 84 - 78
local ROW_H, ROWS = 36, 10

local FOREVER = HUI.IS_FOREVER and true or false
local GRAY = { 0.6, 0.6, 0.6, 1 }

---------------------------------------------------------------------------
-- Piezas
---------------------------------------------------------------------------
local function Text(p, size, color, w)
	local t = HUI:CreateText(p, size, color, true)
	t:SetJustifyH("LEFT")
	if w then
		t:SetWidth(w)
		t:SetWordWrap(true)
	end
	return t
end

local function QualityColor(q)
	local c = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
	if c then return c.r, c.g, c.b end
	return unpack(C.text)
end
local function ClassColor(class)
	local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
	if c then return c.r, c.g, c.b end
	return unpack(C.text)
end

local function ItemName(id)
	return C_Item.GetItemNameByID and C_Item.GetItemNameByID(id) or "#" .. id
end

-- «3 h 20 min» / «12 min»
local function Span(sec)
	local d, h, m = math.floor(sec / 86400), math.floor(sec % 86400 / 3600), math.floor(sec % 3600 / 60)
	if d > 0 then return L["%d d %d h"]:format(d, h) end
	if h > 0 then return L["%d h %d min"]:format(h, m) end
	return L["%d min"]:format(math.max(1, m))
end
WS.Span = Span

local function Small(parent, text, w, tip, onClick)
	local b = U.Button(parent, text, w, 20, onClick)
	if tip then
		b:HookScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:AddLine(tip, 1, 1, 1, true)
			GameTooltip:Show()
		end)
		b:HookScript("OnLeave", GameTooltip_Hide)
	end
	return b
end

-- Lista con filas reutilizadas; la rueda la desplaza. make(fila) la viste,
-- fill(fila, dato, i) la pinta
local function List(parent, w, rows, rowH, make, fill)
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(w, rows * rowH)
	f.rows, f.offset, f.data = {}, 0, {}
	for i = 1, rows do
		local r = CreateFrame("Button", nil, f)
		r:SetSize(w, rowH - 2)
		r:SetPoint("TOPLEFT", 0, -(i - 1) * rowH)
		make(r)
		r:Hide()
		f.rows[i] = r
	end
	f.empty = Text(f, 11, C.dim, w - 24)
	f.empty:SetPoint("TOPLEFT", 12, -14)
	f.more = Text(f, 9, C.dim)
	f.more:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", -4, -2)
	function f:Paint(data, empty)
		if data then self.data = data end
		self.offset = math.max(0, math.min(self.offset, #self.data - rows))
		for i, r in ipairs(self.rows) do
			local d = self.data[i + self.offset]
			r.d = d
			if d then fill(r, d, i + self.offset) end
			r:SetShown(d ~= nil)
		end
		if empty then self.empty:SetText(empty) end
		self.empty:SetShown(#self.data == 0)
		self.more:SetText(#self.data > rows and L["%d a %d de %d"]:format(self.offset + 1, math.min(#self.data, self.offset + rows), #self.data) or "")
	end
	f:EnableMouseWheel(true)
	f:SetScript("OnMouseWheel", function(self, d)
		self.offset = self.offset - d
		self:Paint()
	end)
	return f
end

local function Card(parent, x, w, h)
	local c = CreateFrame("Frame", nil, parent)
	c:SetSize(w, h)
	c:SetPoint("TOPLEFT", x, 0)
	U.BG(c, HB.panel)
	U.BD(c, HB.line)
	return c
end

local function BagTip(r)
	local d = r.d
	if not d then return end
	GameTooltip:SetOwner(r, "ANCHOR_RIGHT")
	if d.bag then pcall(GameTooltip.SetBagItem, GameTooltip, d.bag, d.slot)
	elseif d.ids then pcall(GameTooltip.SetItemByID, GameTooltip, d.ids[1]) end
	GameTooltip:Show()
end

local function ItemRow(r)
	r.icon = r:CreateTexture(nil, "ARTWORK")
	r.icon:SetSize(26, 26)
	r.icon:SetPoint("LEFT", 8, 0)
	r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	r.name = Text(r, 11, C.text, 270)
	r.name:SetWordWrap(false)
	r.name:SetPoint("LEFT", 44, 0)
	r.info = Text(r, 10, C.dim)
	r.info:SetPoint("RIGHT", -38, 0)
	r.x = Small(r, "×", 22, L["Quitar de la lista"], function() WS:Skip(r.d) end)
	r.x:SetPoint("RIGHT", -8, 0)
	r:SetScript("OnEnter", BagTip)
	r:SetScript("OnLeave", GameTooltip_Hide)
end

---------------------------------------------------------------------------
-- Lo obtenido: en el recuadro de la derecha de DESENCANTAR y MOLER
---------------------------------------------------------------------------
local function GainsBox(card, y)
	local t = Text(card, 11, HB.secondLt)
	t:SetPoint("TOPLEFT", 12, y)
	t:SetText(L["Obtenido"])
	local body = Text(card, 10, C.text, SIDE_W - 24)
	body:SetPoint("TOPLEFT", 12, y - 20)
	function card:PaintGains()
		local ids, lines = {}, {}
		for id in pairs(WS.gains) do ids[#ids + 1] = id end
		table.sort(ids, function(a, b) return WS.gains[a] > WS.gains[b] or WS.gains[a] == WS.gains[b] and a < b end)
		for i = 1, math.min(6, #ids) do lines[i] = WS.gains[ids[i]] .. " × " .. ItemName(ids[i]) end
		if #ids > 6 then lines[7] = L["y %d más"]:format(#ids - 6) end
		body:SetText(#ids > 0 and table.concat(lines, "\n") or L["Todavía nada."])
		body:SetTextColor(unpack(#ids > 0 and C.text or C.dim))
	end
end

---------------------------------------------------------------------------
-- DESENCANTAR
---------------------------------------------------------------------------
local pages = {}

function pages.dis(p)
	local box = Card(p, 0, LIST_W, BODY_H)
	local list = List(box, LIST_W, ROWS, ROW_H, ItemRow, function(r, d, i)
		r.icon:SetTexture(d.icon)
		r.name:SetText(d.name)
		r.name:SetTextColor(QualityColor(d.quality))
		r.info:SetText((d.bound and L["ligado"] .. " · " or "") .. d.level)
		r.info:SetTextColor(unpack(i == 1 and C.accent or C.dim)) -- la siguiente
	end)
	list:SetPoint("TOPLEFT", 0, -6)

	local side = Card(p, LIST_W + PAD, SIDE_W, BODY_H)
	local db, ctl, y = WS.DB(), {}, -12
	local function Row(label, c, h)
		local t = Text(side, 10, C.dim)
		t:SetPoint("TOPLEFT", 12, y)
		t:SetText(label)
		c:SetPoint("TOPLEFT", side, "TOPLEFT", 14, y - 18)
		ctl[#ctl + 1] = c
		y = y - (h or 48)
	end
	local function Get(k, def) return function() local v = db[k] if v == nil then return def end return v end end
	local function Set(k) return function(v) db[k] = v WS:Refresh() end end
	Row(L["Calidad: hasta"], U.Choice(side, { { 2, L["VERDE"] }, { 3, L["AZUL"] }, { 4, L["MORADO"] } }, 68, Get("quality", 2), Set("quality")))
	Row(L["Ligado a ti"], U.Choice(side, { { "ALL", L["TODO"] }, { "BOUND", L["LIGADO"] }, { "FREE", L["SIN LIGAR"] } }, 68, Get("bind", "ALL"), Set("bind")))
	Row(L["Nivel de objeto máximo (0 = sin límite)"], U.Slider(side, SIDE_W - 32, 0, FOREVER and 100 or 400, FOREVER and 1 or 5, Get("level", 0), Set("level"), "%d"))
	Row(L["Dejar fuera lo que podría servirte"], U.Choice(side, { { true, L["SÍ"] }, { false, "NO" } }, 70, Get("keepBetter", true), Set("keepBetter")))
	local out = Text(side, 9, C.dim, SIDE_W - 24)
	out:SetPoint("TOPLEFT", 12, y - 2)
	local back = Small(side, L["Volver a poner lo quitado"], SIDE_W - 24, nil, function() WS:ClearSkips() end)
	back:SetPoint("TOPLEFT", 12, y - 42)
	GainsBox(side, y - 76)

	function p:Paint()
		local empty = not WS:CanDisenchant() and L["Este personaje no sabe desencantar."] or L["Nada que desencantar con estas opciones."]
		list:Paint(WS:CanDisenchant() and WS.items or {}, empty)
		for _, c in ipairs(ctl) do c:Refresh() end
		local t, o = {}, WS.out
		if o.protected then t[#t + 1] = L["%d protegidos"]:format(o.protected) end
		if o.set then t[#t + 1] = L["%d de un conjunto"]:format(o.set) end
		if o.better then t[#t + 1] = L["%d que podrían servirte"]:format(o.better) end
		if o.filter then t[#t + 1] = L["%d por las opciones"]:format(o.filter) end
		if o.skipped then t[#t + 1] = L["%d quitados"]:format(o.skipped) end
		out:SetText(#t > 0 and L["Fuera de la lista: %s."]:format(table.concat(t, ", ")) or "")
		back:SetShown(o.skipped ~= nil)
		side:PaintGains()
	end
	p.list = list
end

---------------------------------------------------------------------------
-- MOLER Y PROSPECTAR (Retail)
---------------------------------------------------------------------------
function pages.mill(p)
	local box = Card(p, 0, LIST_W, BODY_H)
	local list = List(box, LIST_W, ROWS, ROW_H, ItemRow, function(r, d, i)
		r.icon:SetTexture(d.icon)
		r.name:SetText(d.name)
		r.name:SetTextColor(QualityColor(d.quality))
		r.info:SetText(L["%d · %d tandas"]:format(d.count, d.casts))
		r.info:SetTextColor(unpack(i == 1 and C.accent or C.dim))
	end)
	list:SetPoint("TOPLEFT", 0, -6)
	local side = Card(p, LIST_W + PAD, SIDE_W, BODY_H)
	local t = Text(side, 10, C.dim)
	t:SetPoint("TOPLEFT", 12, -12)
	t:SetText(L["Qué hacer"])
	local pick = U.Button(side, "", SIDE_W - 24, 26, function()
		local ids = {}
		for id in pairs(WS.Char().salvage) do ids[#ids + 1] = id end
		table.sort(ids)
		local _, cur = WS:MillRecipe()
		for i, id in ipairs(ids) do
			if id == cur then WS.DB().mill = ids[i % #ids + 1] break end
		end
		WS:Refresh()
	end)
	pick:SetPoint("TOPLEFT", 12, -30)
	local note = Text(side, 9, C.dim, SIDE_W - 24)
	note:SetPoint("TOPLEFT", 12, -68)
	note:SetText(L["Cada pulsación hace un montón entero. Los montones demasiado pequeños no salen: júntalos antes. Clic en el botón para cambiar de receta."])
	local back = Small(side, L["Volver a poner lo quitado"], SIDE_W - 24, nil, function() WS:ClearSkips() end)
	back:SetPoint("TOPLEFT", 12, -140)
	GainsBox(side, -176)
	function p:Paint()
		local r = WS:MillRecipe()
		pick.text:SetText(r and r.name or "—")
		HUI:FitText(pick.text, SIDE_W - 34, 7)
		list:Paint(WS.stacks, r and L["No hay montones suficientes en las bolsas."]
			or L["Abre una vez Inscripción, Joyería o la profesión que muela: Enso aprende sus recetas y aparecen aquí."])
		back:SetShown(next(WS.skipMill) ~= nil)
		side:PaintGains()
	end
	p.list = list
end

---------------------------------------------------------------------------
-- COLA Y MATERIALES
---------------------------------------------------------------------------
function pages.queue(p)
	local function Step(r, sign)
		local q = WS.Char().queue
		WK.SetLeft(q, r.at, r.d.left + sign * (IsShiftKeyDown() and 10 or 1))
		WS:Refresh()
	end
	local box = Card(p, 0, LIST_W, BODY_H)
	local list = List(box, LIST_W, ROWS, ROW_H, function(r)
		ItemRow(r)
		r.name:SetWidth(210)
		r.info:ClearAllPoints()
		r.info:SetPoint("RIGHT", -122, 0)
		r.x:SetScript("OnClick", function()
			table.remove(WS.Char().queue, r.at)
			WS:Refresh()
		end)
		local plus = Small(r, "+", 22, L["Una más. Con Mayús, diez."], function() Step(r, 1) end)
		plus:SetPoint("RIGHT", r.x, "LEFT", -4, 0)
		local minus = Small(r, "-", 22, L["Una menos. Con Mayús, diez."], function() Step(r, -1) end)
		minus:SetPoint("RIGHT", plus, "LEFT", -4, 0)
		local up = Small(r, "^", 22, L["Hacer antes"], function() WK.Move(WS.Char().queue, r.at, -1) WS:Refresh() end)
		up:SetPoint("RIGHT", minus, "LEFT", -4, 0)
	end, function(r, d, i)
		r.at = i
		r.icon:SetTexture(d.icon)
		local can = WK.Possible(d, d.left, WS.Have)
		r.name:SetText(d.name)
		r.name:SetTextColor(unpack(can > 0 and C.text or C.dim))
		r.info:SetText(can < d.left and L["%d de %d"]:format(can, d.left) or "× " .. d.left)
	end)
	list:SetPoint("TOPLEFT", 0, -6)

	local side = Card(p, LIST_W + PAD, SIDE_W, BODY_H)
	local t = Text(side, 11, HB.secondLt)
	t:SetPoint("TOPLEFT", 12, -12)
	t:SetText(L["Materiales"])
	local mats = List(side, SIDE_W, 8, 40, function(r)
		r.name = Text(r, 10, C.text, SIDE_W - 80)
		r.name:SetWordWrap(false)
		r.name:SetPoint("TOPLEFT", 12, -5)
		r.info = Text(r, 10, C.text)
		r.info:SetPoint("TOPRIGHT", -12, -5)
		r.where = Text(r, 9, C.dim, SIDE_W - 24)
		r.where:SetWordWrap(false)
		r.where:SetPoint("TOPLEFT", 12, -20)
		r:SetScript("OnEnter", BagTip)
		r:SetScript("OnLeave", GameTooltip_Hide)
		r:SetScript("OnClick", function(self) if self.d then WS:SearchAH(self.d.ids[1]) end end)
	end, function(r, d)
		r.name:SetText(ItemName(d.ids[1]))
		r.info:SetText(d.have .. "/" .. d.need)
		local ok = d.miss == 0
		r.info:SetTextColor(unpack(ok and C.dim or C.accent))
		r.where:SetText(ok and "" or WS:Where(d.ids))
	end)
	mats:SetPoint("TOPLEFT", 0, -32)
	local note = Text(side, 9, C.dim, SIDE_W - 24)
	note:SetPoint("BOTTOMLEFT", 12, FOREVER and 44 or 12)
	note:SetText(L["Clic en un material: lo busca en la subasta si está abierta. Nunca compra."])
	local take = U.Button(side, L["SACAR DEL BANCO"], SIDE_W - 24, 24, function() WS:Withdraw() end)
	take:SetPoint("BOTTOMLEFT", 12, 12)
	take:SetShown(FOREVER)
	function p:Paint()
		list:Paint(WS.Char().queue, L["Abre una profesión, elige una receta y pulsa «Añadir a la cola» debajo de la ventana."])
		local need = WS:Materials()
		table.sort(need, function(a, b) return a.miss > b.miss end)
		mats:Paint(need, L["Aquí sale lo que hace falta y dónde lo tienes."])
	end
	p.list, p.mats = list, mats
end

---------------------------------------------------------------------------
-- AVISOS
---------------------------------------------------------------------------
-- Concentración de los demás personajes, calculada con lo que recargan
function WS:NoteRows()
	local now = GetServerTime and GetServerTime() or time()
	local rows = {}
	for _, n in ipairs(self:Notices()) do rows[#rows + 1] = { text = n.text, hot = true } end
	local chars, me, myRealm = self.DB().chars or {}, UnitName("player"), GetRealmName()
	for _, r in ipairs(WK.Cooldowns(chars, now)) do
		rows[#rows + 1] = { text = r.name, who = r.char, class = r.class, hot = r.ready, info = r.ready and L["lista"] or Span(r.left),
			forget = function() chars[r.realm][r.char].cds[r.id] = nil end }
	end
	for realm, list in pairs(chars) do
		for name, e in pairs(list) do
			if not (realm == myRealm and name == me) then
				for _, c in pairs(e.conc or {}) do
					local have = math.min(c.max, c.have + math.floor((now - c.at) * (c.rate or 0)))
					rows[#rows + 1] = { text = L["%s: concentración"]:format(c.name), who = name, class = e.class, hot = have >= c.max, info = have .. "/" .. c.max }
				end
			end
		end
	end
	return rows
end

function pages.notes(p)
	local full = W - 2 * PAD
	local box = Card(p, 0, full, BODY_H - 40)
	local list = List(box, full, ROWS - 1, ROW_H, function(r)
		r.dot = r:CreateTexture(nil, "ARTWORK")
		r.dot:SetTexture(M.white)
		r.dot:SetSize(5, 5)
		r.dot:SetPoint("LEFT", 14, 0)
		r.name = Text(r, 11, C.text, 430)
		r.name:SetPoint("LEFT", 30, 0)
		r.who = Text(r, 10, C.text)
		r.who:SetPoint("RIGHT", -150, 0)
		r.info = Text(r, 10, C.dim)
		r.info:SetPoint("RIGHT", -40, 0)
		r.x = Small(r, "×", 22, L["Olvidar esta reutilización"], function()
			r.d.forget()
			WS:Refresh()
		end)
		r.x:SetPoint("RIGHT", -8, 0)
	end, function(r, d)
		r.dot:SetVertexColor(unpack(d.hot and C.accent or GRAY))
		-- las frases largas usan el ancho entero
		r.name:SetWidth(d.who and 430 or full - 60)
		r.name:SetText(d.text)
		r.name:SetTextColor(unpack(d.hot and C.text or C.dim))
		r.who:SetText(d.who or "")
		r.who:SetTextColor(ClassColor(d.class))
		r.info:SetText(d.info or "")
		r.x:SetShown(d.forget ~= nil)
	end)
	list:SetPoint("TOPLEFT", 0, -6)
	local say = U.Choice(p, { { true, L["SÍ"] }, { false, "NO" } }, 70, function() return WS.DB().notify ~= false end, function(v) WS.DB().notify = v end)
	say:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", 2, 4)
	local t = Text(p, 10, C.dim)
	t:SetPoint("BOTTOMLEFT", 60, 8)
	t:SetText(L["Avisarme también en el chat"])
	function p:Paint()
		say:Refresh()
		list:Paint(WS:NoteRows(), FOREVER and L["Nada pendiente. Aquí salen los topes de habilidad y las recetas con reutilización."]
			or L["Nada pendiente. Aquí salen la concentración, el conocimiento de la semana y las recetas con reutilización."])
	end
	p.list = list
end

---------------------------------------------------------------------------
-- Ventana
---------------------------------------------------------------------------
local TABS = { { "dis", L["DESENCANTAR"] }, { "mill", L["MOLER Y PROSPECTAR"] }, { "queue", L["COLA"] }, { "notes", L["AVISOS"] } }
if FOREVER then table.remove(TABS, 2) end

local function WheelOff(b)
	if ClearOverrideBindings and not InCombatLockdown() then ClearOverrideBindings(b) end
end

function WS:DressButton()
	local b, f = self.button, self.frame
	b:SetSize(SIDE_W, 42)
	b:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -PAD, 18)
	b:SetScale(f:GetScale())
	b:SetFrameLevel(f:GetFrameLevel() + 40)
	b.bg = U.BG(b, HB.second)
	U.BD(b, HB.second)
	b.text = HUI:CreateText(b, 12, { 1, 1, 1, 1 }, true)
	b.text:SetPoint("CENTER", 0, 6)
	b.sub = HUI:CreateText(b, 9, { 1, 1, 1, 0.8 }, true)
	b.sub:SetPoint("CENTER", 0, -10)
	b:HookScript("OnEnter", function(self)
		self.bg:SetAlpha(0.85)
		if WS.DB().wheel ~= false and SetOverrideBindingClick and not InCombatLockdown() then
			SetOverrideBindingClick(self, true, "MOUSEWHEELUP", "Enso_WorkshopNext")
			SetOverrideBindingClick(self, true, "MOUSEWHEELDOWN", "Enso_WorkshopNext")
		end
	end)
	b:HookScript("OnLeave", function(self) self.bg:SetAlpha(1) WheelOff(self) end)
	b:HookScript("OnHide", WheelOff)
end

function WS:Build()
	local f = CreateFrame("Frame", "Enso_Workshop", UIParent)
	f:Hide()
	f:SetSize(W, H)
	f:SetPoint("CENTER", 0, 40)
	f:SetFrameStrata("DIALOG")
	f:SetScale(math.min(1.1, (UIParent:GetHeight() - 80) / H, (UIParent:GetWidth() - 80) / W))
	f:EnableMouse(true)
	f:SetMovable(true)
	f:SetClampedToScreen(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	U.BG(f, HB.win)
	U.BD(f, HB.line)
	tinsert(UISpecialFrames, "Enso_Workshop")
	self.frame = f

	local title = Text(f, 16, C.text)
	title:SetPoint("TOPLEFT", PAD, -16)
	title:SetText(L["Taller"])
	local close = U.Button(f, "×", 24, 22, function() f:Hide() end)
	close:SetPoint("TOPRIGHT", -12, -12)
	self.tabs, self.pages = {}, {}
	local x = PAD
	for _, t in ipairs(TABS) do
		local w = t[1] == "mill" and 170 or 130
		local b = U.Button(f, t[2], w, 26, function() WS:SetTab(t[1]) end)
		b:SetPoint("TOPLEFT", x, -46)
		x = x + w + 6
		self.tabs[t[1]] = b
		local p = CreateFrame("Frame", nil, f)
		p:SetPoint("TOPLEFT", PAD, TOP)
		p:SetSize(W - 2 * PAD, BODY_H)
		pages[t[1]](p)
		self.pages[t[1]] = p
	end
	self.statusText = Text(f, 10, C.dim, LIST_W)
	self.statusText:SetPoint("BOTTOMLEFT", PAD, 32)
	self:DressButton()
	-- la ventana y el botón seguro van juntos; en combate ya están los dos cerrados
	f:SetScript("OnShow", function() if not InCombatLockdown() then WS.button:Show() end end)
	f:SetScript("OnHide", function()
		WS:Disarm()
		if not InCombatLockdown() then WS.button:Hide() end
	end)
end

local VERB = { dis = L["DESENCANTAR"], mill = L["EMPEZAR EL MONTÓN"], queue = L["FABRICAR"] }

function WS:Paint()
	for key, p in pairs(self.pages) do
		p:SetShown(key == self.tab)
		U.Pick(self.tabs[key], key == self.tab)
	end
	self.pages[self.tab]:Paint()
	local first
	if self.tab == "dis" then first = self:CanDisenchant() and self.items[1]
	elseif self.tab == "mill" then first = self.stacks[1]
	elseif self.tab == "queue" then first = self.Char().queue[1] end
	local b = self.button
	if not InCombatLockdown() then b:SetShown(self.tab ~= "notes") end
	b.text:SetText(self.casting and L["EN CURSO…"] or VERB[self.tab] or "")
	b.sub:SetText(first and first.name or L["Nada que hacer"])
	HUI:FitText(b.sub, SIDE_W - 16, 7)
	b.bg:SetVertexColor(unpack(first and HB.second or HB.ctl))
	local key = GetBindingKey and GetBindingKey(self.BINDING)
	self.statusText:SetText(self.status or (key and L["Pulsa el botón o %s para el siguiente. También con la rueda encima del botón."]:format(key))
		or L["Pulsa el botón para el siguiente. También con la rueda encima, o ponle una tecla en KEYBINDS."])
end

---------------------------------------------------------------------------
-- Debajo de la ventana de profesión de Blizzard: a la cola y abrir el taller
---------------------------------------------------------------------------
function WS:HookProfession()
	local pf = ProfessionsFrame
	local page = pf and pf.CraftingPage
	if self.hooked or not (page and page.SchematicForm) then return end
	self.hooked = true
	local open = U.Button(pf, L["Taller"], 90, 24, function() WS:Open("queue") end)
	open:SetPoint("TOPRIGHT", pf, "BOTTOMRIGHT", -8, -4)
	local add = U.Button(pf, L["Añadir a la cola"], 150, 24, function()
		local form, box = page.SchematicForm, page.CreateMultipleInputBox
		local info = form.GetRecipeInfo and form:GetRecipeInfo() or form.currentRecipeInfo
		if not info then return HUI:Print(L["Elige antes una receta."]) end
		local n = box and box.GetValue and box:GetValue() or 1
		local ok, why = WS:Enqueue(info.recipeID, math.max(1, tonumber(n) or 1))
		HUI:Print(ok and L["A la cola: %s"]:format(info.name) or why)
	end)
	add:SetPoint("RIGHT", open, "LEFT", -6, 0)
	add:SetPrimary()
end
