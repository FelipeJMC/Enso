-- Enso · Página KEYBINDS de la configuración (2026-12-31)
--
--   Tus barras        una fila por barra encendida: icono y tecla de cada botón
--   Botón elegido     tecla de ahora, teclas libres a mano y, si la que pulsas
--                     la usa otra cosa, qué es y qué hacer
--   Atajos de Enso    ventanas, combate, viaje y chat
--
-- La lógica está en KeysCore.lua (ns.KeysCore). En combate solo se mira.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local KC, BC = ns.KeysCore, ns.BarCensus
local C = HUI.colors

local CF = HUI.modules.Config
local U = CF.ui
local HB = U.HB

local KP = {}
ns.KeysPage = KP

local S = KC.New()
KP.session = S

local CELL, PITCH, ROW_H, NAME_W = 48, 58, 56, 78
local FULL = U.COL_RX + U.COL_RW
local FREE = 6
local INK = "OUTLINE"

local GROUPS = {
	{ L["Ventanas"], { { "ENSO_CONFIG", L["Abrir la configuración"] }, { "ENSO_MOVE", L["Mover los paneles"] },
		{ "ENSO_DRAWER", L["Abrir el Drawer"] }, { "ENSO_APPS", L["Iconos del minimapa"] } } },
	{ L["En combate"], { { "CLICK Enso_Quickdraw:LeftButton", L["Quickdraw (mantener pulsada)"] },
		{ "ENSO_QUICKBIND", L["Asignar sobre las barras"] } } },
	{ L["Viaje y chat"], { { "ENSO_TELEPORTS", HUI.IS_FOREVER and L["Piedras y hechizos de viaje"] or L["Teletransportes de Mítica+"] },
		{ "ENSO_CHATCOPY", L["Copiar el chat"] } } },
	{ L["Profesiones"], { { "CLICK Enso_WorkshopNext:LeftButton", L["Taller: siguiente paso"] } }, col = 2 }, -- debajo de «En combate»
}
if HUI.IS_FOREVER then table.insert(GROUPS[3][2], 2, { "CLICK Enso_CampButton:LeftButton", L["Campamento: siguiente paso"] }) end
local OWN = {}
for _, g in ipairs(GROUPS) do for _, r in ipairs(g[2]) do OWN[r[1]] = r[2] end end

---------------------------------------------------------------------------
-- Nombres
---------------------------------------------------------------------------
local function Plain(v)
	if issecretvalue and issecretvalue(v) then return nil end
	return v
end

-- Espacio de acción de un botón. La barra 1 cambia con formas y posturas: vale
-- el que tenga puesto ahora
function KP.Slot(bar, i)
	local b = bar == 1 and _G["ActionButton" .. i]
	local a = b and Plain(b.action)
	return type(a) == "number" and a > 0 and a or BC.SLOTS[bar] + i - 1
end

function KP.SpellName(slot)
	if not HasAction(slot) then return L["Botón vacío"] end
	local ok, name = pcall(function()
		local kind, id = GetActionInfo(slot)
		kind, id = Plain(kind), Plain(id)
		local text = Plain(GetActionText(slot))
		if kind == "macro" and text and text ~= "" then return text end
		if kind == "spell" and id then return Plain(C_Spell.GetSpellName(id)) end
		if kind == "item" and id then return Plain(C_Item.GetItemNameByID(id)) end
		if kind == "summonmount" and id and C_MountJournal then return Plain((C_MountJournal.GetMountInfoByID(id))) end
		if kind == "flyout" and id and GetFlyoutInfo then return Plain((GetFlyoutInfo(id))) end
		return text
	end)
	return ok and name and name ~= "" and name or L["Acción sin nombre"]
end

local function Place(bar, i) return L["Barra %d · botón %d"]:format(bar, i) end

-- orden → nombre, dónde está (nil si no es de una barra ni de Enso)
function KP.NameOf(cmd)
	local bar, i = KC.BarOf(cmd)
	if bar then return KP.SpellName(KP.Slot(bar, i)), Place(bar, i) end
	if OWN[cmd] then return OWN[cmd], L["Atajo de Enso"] end
	local name = _G["BINDING_NAME_" .. cmd]
	if type(name) ~= "string" or name == "" then name = GetBindingName and GetBindingName(cmd) end
	return type(name) == "string" and name ~= "" and name or cmd
end

local function KeyText(key)
	local t = GetBindingText and GetBindingText(key)
	return t and t ~= "" and t or key
end
KP.KeyText = KeyText

function KP.ClashText(clash)
	local name, place = KP.NameOf(clash.action)
	if place then name = name .. " (" .. place .. ")" end
	-- (con dos teclas, la otra se queda como estaba)
	if #KC.Keys(clash.action) > 1 then return L["%s ya la usa: %s. Le queda su otra tecla."]:format(KeyText(clash.key), name) end
	return L["%s ya la usa: %s. Si la usas aquí, se queda sin tecla."]:format(KeyText(clash.key), name)
end

-- Barras que se enseñan: las encendidas en el juego
function KP.Bars()
	local toggles, out = GetActionBarToggles and { GetActionBarToggles() } or {}, {}
	for n = 1, 8 do if n == 1 or toggles[n - 1] == true then out[#out + 1] = n end end
	return out
end

---------------------------------------------------------------------------
-- Órdenes de la página
---------------------------------------------------------------------------
local SAY = {
	COMBAT = L["En combate no se pueden cambiar las teclas."],
	FAIL = L["El juego no admite esa tecla."],
}
local function Done(result)
	KP.note = SAY[result]
	HUI:Sound(result == "OK" and "done" or "click")
	KP.Listen()
	CF:RefreshKeybinds()
end

function KP.Pick(cmd)
	S:Pick(cmd)
	Done(InCombatLockdown() and "COMBAT" or nil)
end
function KP.Clear(cmd) Done(S:Clear(cmd)) end
function KP.Press(key)
	if S.wait and key then Done(S:Press(key)) end
end
function KP.Stop()
	if not (S.wait or S.clash) then return end
	S:Stop()
	KP.note = nil
	KP.Listen()
	CF:RefreshKeybinds()
end

-- El teclado solo se escucha mientras se espera una tecla (si no, no se
-- podría andar con la ventana abierta)
function KP.Listen()
	local on = S.wait and true or false
	if KP.ear then KP.ear:EnableKeyboard(on) end
	if KP.box then KP.box:EnableMouseWheel(on) end
end

function KP.OnKey(_, key)
	if not S.wait then return end
	if key == "ESCAPE" then return KP.Stop() end
	if key == "PRINTSCREEN" then return end
	KP.Press(KC.Combo(key))
end

-- Clic en un botón de la página: izquierdo = elegir, derecho = borrar; los
-- demás botones del ratón son la tecla que se está asignando
local function OnClick(self, button)
	if button == "LeftButton" then
		KP.Pick(self.cmd)
	elseif button == "RightButton" then
		KP.Clear(self.cmd)
	else
		KP.Press(KC.Combo(KC.Mouse(button)))
	end
end

function KP.SetScope(own)
	if own == KC.PerCharacter() then return end
	if InCombatLockdown() then return Done("COMBAT") end
	if own then return Done(S:SetPerCharacter(true)) end
	StaticPopup_Show("ENSO_KEYS_ACCOUNT")
end
StaticPopupDialogs.ENSO_KEYS_ACCOUNT = {
	text = L["|cff3fd0e0Enso|r\n\nEste personaje usará las teclas de todos. Las suyas se borran y no se pueden recuperar."],
	button1 = L["Usar las de todos"], button2 = L["Cancelar"],
	OnAccept = function() Done(S:SetPerCharacter(false)) end,
	OnCancel = function() CF:RefreshKeybinds() end,
	OnShow = function(self) -- por delante de la configuración
		self.ensoStrata = self:GetFrameStrata()
		self:SetFrameStrata("FULLSCREEN_DIALOG")
	end,
	OnHide = function(self) if self.ensoStrata then self:SetFrameStrata(self.ensoStrata) end end,
	timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

---------------------------------------------------------------------------
-- Construcción
---------------------------------------------------------------------------
local function Wrapped(p, size, color, w)
	local t = U.Label(p, "", size, color)
	t:SetWidth(w)
	t:SetJustifyH("LEFT")
	t:SetJustifyV("TOP")
	t:SetWordWrap(true)
	return t
end

local function Cell(p)
	local b = CreateFrame("Button", nil, p)
	b:SetSize(CELL, CELL)
	U.BG(b, HB.input)
	U.BD(b, HB.edge)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetPoint("TOPLEFT", 3, -3)
	b.icon:SetPoint("BOTTOMRIGHT", -3, 3)
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.key = HUI:CreateText(b, 12, C.text, true)
	b.key:SetFont(HUI.media.fontBold or HUI.media.font, HUI:FS(12), INK)
	b.key:SetPoint("TOPRIGHT", -3, -3)
	b.key:SetWidth(CELL - 6)
	b.key:SetJustifyH("RIGHT")
	b:RegisterForClicks("AnyUp")
	b:SetScript("OnClick", OnClick)
	b:SetScript("OnEnter", function(self)
		if S.sel ~= self.cmd then U.Edge(self, C.dim) end
		local name, place = KP.NameOf(self.cmd)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(name, 1, 1, 1)
		GameTooltip:AddLine(place, 0.7, 0.7, 0.7)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function(self)
		U.Edge(self, S.sel == self.cmd and C.accent or HB.edge)
		GameTooltip:Hide()
	end)
	return b
end

local function BuildBars(p)
	KP.barCard = U.ColCard(p, L["Tus barras"], 0, KP.top, U.COL_L, 10)
	KP.hint = U.Label(p, L["Clic en un botón y pulsa la tecla · clic derecho la borra"], 9, C.dim)
	KP.hint:SetPoint("TOPLEFT", 0, KP.top - 22)
	KP.rows = {}
	for r = 1, 8 do
		local row = { cells = {} }
		row.name = U.Label(p, "", 11, C.text)
		row.count = U.Label(p, "", 9, C.dim)
		for i = 1, 12 do row.cells[i] = Cell(p) end
		KP.rows[r] = row
	end
end

local function BuildSide(p)
	local x, w = U.COL_RX, U.COL_RW
	KP.sideCard = U.ColCard(p, L["Botón elegido"], x, KP.top, w, 10)
	local y = KP.top - 24
	KP.where = U.Label(p, "", 9, C.dim)
	KP.where:SetPoint("TOPLEFT", x, y)
	KP.name = Wrapped(p, 13, C.text, w)
	KP.name:SetPoint("TOPLEFT", x, y - 16)
	KP.name:SetHeight(34)
	local box = CreateFrame("Button", nil, p)
	box:SetSize(w, 52)
	box:SetPoint("TOPLEFT", x, y - 54)
	U.BG(box, HB.input)
	U.BD(box, HB.edge)
	box.text = HUI:CreateText(box, 14, C.text, true)
	box.text:SetPoint("CENTER")
	box:RegisterForClicks("AnyUp")
	box:SetScript("OnClick", function(_, button)
		if not S.sel then return end
		if button == "LeftButton" then KP.Pick(S.sel)
		elseif button == "RightButton" then KP.Clear(S.sel)
		else KP.Press(KC.Combo(KC.Mouse(button))) end
	end)
	box:SetScript("OnMouseWheel", function(_, d) KP.Press(KC.Combo(d > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN")) end)
	box:EnableMouseWheel(false)
	KP.box = box
	KP.msg = Wrapped(p, 9, C.dim, w)
	KP.msg:SetPoint("TOPLEFT", x, y - 114)
	-- la usa otra cosa
	local half = (w - 8) / 2
	KP.use = U.Button(p, L["Usarla aquí"], half, 26, function() Done(S:Use()) end)
	KP.use:SetPoint("TOPLEFT", x, y - 176)
	KP.use:SetPrimary()
	KP.leave = U.Button(p, L["Dejarla"], half, 26, function() KP.Stop() end)
	KP.leave:SetPoint("TOPLEFT", x + half + 8, y - 176)
	-- teclas libres
	KP.freeTitle = U.Label(p, L["Teclas libres a mano"], 9, C.dim)
	KP.freeTitle:SetPoint("TOPLEFT", x, y - 156)
	KP.free = {}
	local cw = (w - 16) / 3
	for i = 1, FREE do
		local b = U.Button(p, "", cw, 26, function(self)
			if not S.wait then S:Pick(S.sel) end
			Done(S:Press(self.combo))
		end)
		b:SetPoint("TOPLEFT", x + ((i - 1) % 3) * (cw + 8), y - 174 - math.floor((i - 1) / 3) * 32)
		KP.free[i] = b
	end
	KP.clear = U.Button(p, L["Quitar la tecla"], w, 24, function() if S.sel then KP.Clear(S.sel) end end)
	KP.clear:SetPoint("TOPLEFT", x, y - 246)
	KP.sideH = 24 + 246 + 24 + 12
end

local function BuildOwn(p)
	KP.ownCard = U.ColCard(p, L["Atajos de Enso"], 0, 0, FULL, 10)
	KP.own = {}
	local gap = 32
	local cw = (FULL - 2 * gap) / 3
	KP.ownRows = 0
	local used = {} -- alto ya ocupado en cada columna
	for g, def in ipairs(GROUPS) do
		local col = def.col or g
		local x, top = (col - 1) * (cw + gap), used[col] or 0
		local t = U.Label(p, def[1], 9, C.dim)
		KP.own[#KP.own + 1] = { frame = t, x = x, dy = -24 - top }
		used[col] = top + #def[2] * 32 + 26
		KP.ownRows = math.max(KP.ownRows, math.ceil((top + #def[2] * 32) / 32))
		for i, r in ipairs(def[2]) do
			local dy = -42 - top - (i - 1) * 32
			local l = U.Label(p, r[2], 10, C.text)
			l:SetWidth(cw - 142)
			l:SetJustifyH("LEFT")
			KP.own[#KP.own + 1] = { frame = l, x = x, dy = dy - 6 }
			local b = U.Button(p, "", 134, 26, function() end)
			b.cmd = r[1]
			b:RegisterForClicks("AnyUp")
			b:SetScript("OnClick", OnClick)
			KP.own[#KP.own + 1] = { frame = b, x = x + cw - 134, dy = dy, key = b }
		end
	end
end

local function BuildFoot(p)
	local on = U.Button(p, L["Asignar sobre las barras"], 210, 28, function() HUI:QuickKeybind() end)
	on:SetPrimary()
	KP.undo = U.Button(p, L["Deshacer"], 120, 28, function() Done(S:Undo()) end)
	local all = U.Button(p, L["Todos los atajos del juego"], 220, 28, function()
		if InCombatLockdown() then return Done("COMBAT") end
		CF.frame:Hide()
		if Settings and Settings.OpenToCategory and Settings.KEYBINDINGS_CATEGORY_ID then
			pcall(Settings.OpenToCategory, Settings.KEYBINDINGS_CATEGORY_ID)
		end
	end)
	KP.foot = { { on, 0 }, { KP.undo, 218 }, { all, 346 } }
end

function CF:BuildKeybinds(p)
	KP.page = p
	local l = U.Label(p, L["Estas teclas son de"], 10, C.text)
	l:SetPoint("TOPLEFT", 0, -5)
	KP.scope = U.Choice(p, { { false, L["Todos mis personajes"] }, { true, L["Solo este personaje"] } }, 170,
		function() return KC.PerCharacter() end, function(v) KP.SetScope(v) end)
	KP.scope:SetPoint("TOPLEFT", p, "TOPLEFT", 150, 0)
	KP.combat = U.Label(p, L["En combate solo puedes mirar."], 10, C.warn)
	KP.combat:SetPoint("TOPLEFT", 520, -5)
	KP.top = -46
	BuildBars(p)
	BuildSide(p)
	BuildOwn(p)
	BuildFoot(p)
	local ear = CreateFrame("Frame", nil, p)
	ear:SetSize(1, 1)
	ear:SetPoint("TOPLEFT")
	ear:SetScript("OnKeyDown", KP.OnKey)
	ear:EnableKeyboard(false)
	KP.ear = ear
	ear:RegisterEvent("PLAYER_REGEN_DISABLED")
	ear:RegisterEvent("PLAYER_REGEN_ENABLED")
	ear:SetScript("OnEvent", function(_, event)
		-- al entrar en combate se suelta el teclado antes que nada
		if event == "PLAYER_REGEN_DISABLED" then S:Stop() KP.Listen() end
		if p:IsVisible() then CF:RefreshKeybinds() end
	end)
	p:HookScript("OnHide", function() KP.Stop() end)
end

---------------------------------------------------------------------------
-- Pintar
---------------------------------------------------------------------------
local function PaintCell(b, bar, i)
	local slot, key = KP.Slot(bar, i), KC.Keys(KC.Command(bar, i))[1]
	b.cmd = KC.Command(bar, i)
	local has = HasAction(slot) and true or false
	b.icon:SetShown(has)
	if has then b.icon:SetTexture(GetActionTexture(slot)) end
	b.icon:SetAlpha(key and 1 or 0.55)
	b.key:SetText(key and KC.Short(key) or has and "+" or "")
	b.key:SetTextColor(unpack(key and C.text or C.accent))
	U.Edge(b, S.sel == b.cmd and C.accent or HB.edge)
	b:Show()
	return has, key ~= nil
end

local function PaintBars()
	local bars = KP.Bars()
	for r, row in ipairs(KP.rows) do
		local n = bars[r]
		local y = KP.top - 44 - (r - 1) * ROW_H
		row.name:SetShown(n ~= nil)
		row.count:SetShown(n ~= nil)
		if n then
			local spells, bound = 0, 0
			for i, b in ipairs(row.cells) do
				b:ClearAllPoints()
				b:SetPoint("TOPLEFT", NAME_W + (i - 1) * PITCH, y)
				local has, key = PaintCell(b, n, i)
				if has then
					spells = spells + 1
					if key then bound = bound + 1 end
				end
			end
			row.name:ClearAllPoints()
			row.name:SetPoint("TOPLEFT", 0, y - 9)
			row.name:SetText(L["Barra %d"]:format(n))
			row.count:ClearAllPoints()
			row.count:SetPoint("TOPLEFT", 0, y - 26)
			row.count:SetText(spells > 0 and L["%d de %d"]:format(bound, spells) or L["vacía"])
		else
			for _, b in ipairs(row.cells) do b:Hide() end
		end
	end
	return 44 + #bars * ROW_H + 4
end

local function PaintSide()
	local sel, clash = S.sel, S.clash
	local name, place
	if sel then name, place = KP.NameOf(sel) end
	KP.where:SetText(place or "")
	KP.name:SetText(name or L["Elige un botón"])
	KP.box:SetShown(sel ~= nil)
	local text
	if clash then text = KeyText(clash.key)
	elseif S.wait then text = L["Pulsa una tecla"]
	elseif sel then
		local keys = KC.Keys(sel)
		for i, k in ipairs(keys) do keys[i] = KeyText(k) end
		text = #keys > 0 and table.concat(keys, "  ·  ") or L["Sin tecla"]
	end
	KP.box.text:SetText(text or "")
	HUI:FitText(KP.box.text, U.COL_RW - 20, 8)
	U.Edge(KP.box, S.wait and C.accent or HB.edge)
	local msg, warn
	if clash then msg, warn = KP.ClashText(clash), true
	elseif KP.note then msg, warn = KP.note, true
	elseif S.wait then msg = L["También valen los botones y la rueda del ratón sobre este recuadro. ESC para salir."]
	elseif sel then msg = L["Clic en el recuadro para cambiarla."]
	else msg = L["El signo + marca los botones con hechizo que aún no tienen tecla."] end
	KP.msg:SetText(msg)
	KP.msg:SetTextColor(unpack(warn and C.warn or C.dim))
	KP.msg:ClearAllPoints()
	KP.msg:SetPoint("TOPLEFT", U.COL_RX, KP.top - 24 - (sel and 114 or 40))
	KP.use:SetShown(clash ~= nil)
	KP.leave:SetShown(clash ~= nil)
	local free = sel and not clash and not InCombatLockdown() and KC.Free(FREE) or {}
	KP.freeTitle:SetShown(#free > 0)
	for i, b in ipairs(KP.free) do
		b.combo = free[i]
		b:SetShown(free[i] ~= nil)
		if free[i] then
			b.text:SetText(KeyText(free[i]))
			HUI:FitText(b.text, b:GetWidth() - 8, 6)
		end
	end
	KP.clear:SetShown(sel ~= nil and not clash and #KC.Keys(sel) > 0)
end

function CF:RefreshKeybinds()
	if not KP.page then return end
	KP.scope:Refresh()
	KP.combat:SetShown(InCombatLockdown() and true or false)
	local h = math.max(PaintBars(), KP.sideH)
	PaintSide()
	KP.barCard:SetHeight(h + 10)
	KP.sideCard:SetHeight(h + 10)
	local y = KP.top - h - 24
	KP.ownCard:ClearAllPoints()
	KP.ownCard:SetPoint("TOPLEFT", KP.page, "TOPLEFT", -12, y + 10)
	for _, e in ipairs(KP.own) do
		e.frame:ClearAllPoints()
		e.frame:SetPoint("TOPLEFT", KP.page, "TOPLEFT", e.x, y + e.dy)
		if e.key then
			local key, sel = KC.Keys(e.key.cmd)[1], S.sel == e.key.cmd
			e.key.text:SetText(sel and S.wait and L["Pulsa una tecla"] or key and KeyText(key) or L["Sin tecla"])
			HUI:FitText(e.key.text, 126, 7)
			U.Pick(e.key, sel, key == nil)
		end
	end
	local oh = 42 + KP.ownRows * 32 + 2
	KP.ownCard:SetHeight(oh + 10)
	for _, f in ipairs(KP.foot) do
		f[1]:ClearAllPoints()
		f[1]:SetPoint("TOPLEFT", KP.page, "TOPLEFT", f[2], y - oh - 14)
	end
	KP.undo:SetAlpha(S:CanUndo() and 1 or 0.4)
end

function CF:StopCapture() KP.Stop() end
