-- Enso · COPIA DE SEGURIDAD: ventana de la interfaz de antes (Before.lua).
-- Qué se guardó, de qué personajes, el diseño del Modo Edición en texto para
-- importarlo aunque Enso ya no esté, y DEJAR TODO COMO ESTABA. Con Enso
-- dormido, el mismo sitio lo despierta.
local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local Before = ns.Before

local BU = {}
ns.BeforeUI = BU

local W, H = 900, 610
local ROWS, CHARS = 6, 7

local function OnOff(v) return v == "1" and L["Encendido"] or L["Apagado"] end

-- Lo guardado, en filas { título, texto }
function BU.Rows()
	local db, c = HUI.db, HUI.char.before
	local acc = db.before
	local function CV(name)
		local v = c and c.cvars[name]
		if v == nil then v = acc and acc.cvars[name] end
		return v
	end
	local unknown = L["No se sabe: vuelve a lo de fábrica"]
	local mode
	if c and c.layout and c.layout.name then
		mode = L["Tu diseño «%s», intacto: Enso trabaja en otro aparte"]:format(c.layout.name)
	elseif c and c.layout then
		mode = L["El predefinido del juego que tenías puesto"]
	else
		mode = L["No se sabe cuál usabas: tendrás que elegirlo"]
	end
	local n = 1 -- (la 1 no se apaga)
	for i = 1, 7 do if c and c.toggles and c.toggles[i] then n = n + 1 end end
	local scale = CV("useUiScale")
	if scale == nil then scale = unknown
	elseif scale == "1" then
		local v = string.format("%.2f", tonumber(CV("uiScale")) or 1)
		scale = ns.LANG == "es" and (v:gsub("%.", ",")) or v
	else scale = L["La automática del juego"] end
	local rows = {
		{ L["Modo Edición"], mode },
		{ L["Barras"], c and c.toggles and L["%d encendidas"]:format(n) or L["No se sabe: se dejan como están"] },
		{ L["Escala del juego"], scale },
	}
	if not HUI.IS_FOREVER then
		local cdm = CV("cooldownViewerEnabled")
		rows[#rows + 1] = { L["Reutilizaciones"], cdm and OnOff(cdm) or unknown }
	end
	rows[#rows + 1] = { L["Placas y combate"], c and c.partial and unknown or L["Colores de clase y texto flotante"] }
	rows[#rows + 1] = { L["Chat"], c and c.chat and L["%d pestañas"]:format(#c.chat) or L["No se sabe: se dejan como están"] }
	return rows
end

-- Personajes con copia: { nombre, estado, ¿listo? }
function BU.Chars()
	local db, list = HUI.db, {}
	for who, st in pairs(db.before and db.before.chars or {}) do
		local ready = not db.off or st == "done"
		list[#list + 1] = { who, not db.off and L["listo para volver"] or ready and L["ya está como antes"]
			or L["falta entrar con él"], ready }
	end
	table.sort(list, function(a, b) return a[1] < b[1] end)
	return list
end

local function Ask()
	if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
	ns.InstallerUI.Popup("ENSO_BEFORE", {
		text = "|cff3fd0e0Enso|r\n\n" .. L["¿Dejar todo como estaba antes de Enso? Tu configuración de Enso se guarda y se recarga la interfaz."],
		button1 = L["DEJAR TODO COMO ESTABA"], button2 = L["CANCELAR"],
		OnAccept = function() Before.Restore() end,
	})
end

function BU:Build()
	local U = ns.InstallerUI
	local C = U.colors
	local f = CreateFrame("Frame", "Enso_Before", UIParent)
	f:SetSize(W, H)
	f:SetPoint("CENTER")
	f:SetFrameStrata("DIALOG")
	f:SetToplevel(true)
	f:EnableMouse(true)
	f:SetClampedToScreen(true)
	f:Hide()
	U.Box(f, false)
	self.win = f
	if UISpecialFrames then table.insert(UISpecialFrames, "Enso_Before") end

	self.title = U.Text(f, "head", 30)
	self.title:SetPoint("TOPLEFT", 34, -26)
	self.sub = U.Wrap(U.Text(f, "body", 15, C.DIM), W - 68)
	self.sub:SetPoint("TOPLEFT", self.title, "BOTTOMLEFT", 0, -6)

	-- izquierda: qué se guarda
	local LW, RX = 480, 548
	local RW = W - RX - 34
	self.whatLbl = U.Text(f, "head", 18)
	self.whatLbl:SetPoint("TOPLEFT", 34, -114)
	self.rows = {}
	for i = 1, ROWS do
		local y = -114 - 30 - (i - 1) * 46
		local line = U.Line(f)
		line:SetHeight(1)
		line:SetWidth(LW)
		line:SetPoint("TOPLEFT", 34, y)
		local k = U.Text(f, "head", 15)
		k:SetPoint("TOPLEFT", 34, y - 14)
		local v = U.Wrap(U.Text(f, "body", 14, C.SUB), LW - 150)
		v:SetPoint("TOPLEFT", 184, y - 14)
		self.rows[i] = { line, k, v }
	end
	-- derecha: personajes y copia en texto
	self.charLbl = U.Text(f, "head", 18)
	self.charLbl:SetPoint("TOPLEFT", RX, -114)
	self.chars = {}
	for i = 1, CHARS do
		local n = U.Text(f, "body", 14)
		n:SetPoint("TOPLEFT", RX, -114 - 32 - (i - 1) * 22)
		local s = U.Text(f, "body", 14, C.DIM)
		s:SetPoint("TOPRIGHT", f, "TOPRIGHT", -34, -114 - 32 - (i - 1) * 22)
		self.chars[i] = { n, s }
	end
	self.copyLbl = U.Text(f, "head", 18)
	self.copyLbl:SetPoint("TOPLEFT", RX, -308)
	self.copyTxt = U.Wrap(U.Text(f, "body", 13, C.DIM), RW)
	self.copyTxt:SetPoint("TOPLEFT", RX, -334)
	local box = CreateFrame("Frame", nil, f)
	box:SetSize(RW - 132, 34)
	box:SetPoint("TOPLEFT", RX, -390)
	U.Box(box, true)
	local e = CreateFrame("EditBox", nil, box)
	e:SetPoint("TOPLEFT", 10, 0)
	e:SetPoint("BOTTOMRIGHT", -10, 0)
	e:SetAutoFocus(false)
	e:SetFont(HUI.media.font, 12, "")
	e:SetTextColor(C.SUB[1], C.SUB[2], C.SUB[3])
	-- solo para copiar: lo que se escriba encima se deshace
	e:SetScript("OnTextChanged", function(s, user)
		if user and BU.text then
			s:SetText(BU.text)
			s:HighlightText()
		end
	end)
	e:SetScript("OnEscapePressed", function(s) s:ClearFocus() end)
	self.box, self.edit = box, e
	self.copy = U.Btn(f, 122, 34, function()
		e:SetFocus()
		e:HighlightText()
		BU.copy.text:SetText(L["Pulsa Ctrl+C"])
	end, true, 13)
	self.copy.Paint = U.PaintOutline
	self.copy:SetPoint("LEFT", box, "RIGHT", 10, 0)

	local foot = U.Line(f)
	foot:SetHeight(1)
	foot:SetPoint("BOTTOMLEFT", 0, 132)
	foot:SetPoint("BOTTOMRIGHT", 0, 132)
	self.note = U.Wrap(U.Text(f, "body", 14, C.DIM), W - 68)
	self.note:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 34, 118)
	self.main = U.Btn(f, 280, 44, function() if HUI.db.off then Before.Wake() else Ask() end end, true, 16)
	self.main.Paint = U.PaintPrimary
	self.main:SetPoint("BOTTOMRIGHT", -26, 16)
	self.close = U.Btn(f, 130, 44, function() f:Hide() end, true, 16)
	self.close.Paint = U.PaintOutline
	self.close:SetPoint("RIGHT", self.main, "LEFT", -12, 0)
	-- el diseño de Enso guardado por el instalador (otra cosa: no apaga Enso)
	self.design = U.Btn(f, 280, 44, function() HUI.modules.Installer:Restore() end, true, 14)
	self.design.Paint = U.PaintOutline
	self.design:SetPoint("BOTTOMLEFT", 26, 16)
end

function BU:Refresh()
	local U, db = ns.InstallerUI, HUI.db
	local C = U.colors
	U.Dress(db.style.look)
	U.Paint(self.win, U.WinColor(), C.LINE)
	local c = HUI.char.before
	self.title:SetText(db.off and L["Enso está dormido"] or L["Tu interfaz de antes"])
	local at = (c or db.before or {}).at
	local sub
	if not at then sub = L["Este personaje no tiene copia: aún no entró con Enso despierto."]
	elseif c and c.partial then
		sub = L["Copia del %s. Ya usabas Enso: lo que no se sabe volverá a los valores de fábrica del juego."]:format(date("%d/%m %H:%M", at))
	else sub = L["Guardada el %s, antes de que Enso cambiara nada."]:format(date("%d/%m %H:%M", at)) end
	self.sub:SetText(sub)
	self.whatLbl:SetText(L["Qué se guarda"])
	local rows = BU.Rows()
	for i, r in ipairs(self.rows) do
		local d = rows[i]
		for _, o in ipairs(r) do o:SetShown(d ~= nil) end
		if d then
			r[2]:SetText(d[1])
			r[3]:SetText(d[2])
		end
	end
	self.charLbl:SetText(L["Personajes"])
	local list = BU.Chars()
	for i, r in ipairs(self.chars) do
		local d = list[i]
		if i == CHARS and #list > CHARS then d = { L["y %d más"]:format(#list - CHARS + 1), "", true } end
		r[1]:SetText(d and d[1] or "")
		r[2]:SetText(d and d[2] or "")
		U.TColor(r[2], d and d[3] and { 0.561, 0.851, 0.659 } or { 1, 0.769, 0.420 })
	end
	self.copyLbl:SetText(L["Copia fuera de Enso"])
	self.text = Before.LayoutText()
	self.copyTxt:SetText(self.text and L["Pega este texto en Modo Edición › Importar y recuperas tu diseño aunque Enso ya no esté instalado."]
		or L["No hace falta: no usabas un diseño propio del Modo Edición, o no se conoce."])
	self.box:SetShown(self.text ~= nil)
	self.copy:SetShown(self.text ~= nil)
	self.edit:SetText(self.text or "")
	U.Paint(self.box, { 1, 1, 1, 0.04 }, C.LINE)
	self.copy.text:SetText(L["COPIAR TEXTO"])
	self.copy:Paint()
	-- recién instalado no hay nada que deshacer todavía
	local idle = HUI:Waiting() and not db.off
	self.note:SetText(db.off and L["La interfaz es la que tenías. Tu configuración de Enso sigue guardada: despiértalo cuando quieras. Si vas a borrar el addon, entra antes con los personajes que faltan."]
		or idle and L["Enso aún no ha cambiado nada: no hay nada que deshacer."]
		or L["Se repone todo, Enso se queda dormido y se recarga la interfaz. Después puedes borrarlo sin que quede nada cambiado. Tu configuración de Enso se conserva por si regresas."])
	self.main:SetShown(not idle)
	self.main.text:SetText(db.off and L["DESPERTAR ENSO"] or L["DEJAR TODO COMO ESTABA"])
	self.main:Paint()
	self.close.text:SetText(L["CERRAR"])
	self.close:Paint()
	self.design:SetShown(db.installBackup ~= nil and not db.off)
	self.design.text:SetText(L["RESTAURAR DISEÑO ANTERIOR"])
	self.design:Paint()
end

function HUI:OpenBefore()
	if not BU.win then BU:Build() end
	BU:Refresh()
	BU.win:SetScale(math.min(1, (UIParent:GetWidth() - 80) / W, (UIParent:GetHeight() - 80) / H))
	BU.win:Show()
	BU.win:Raise()
end
