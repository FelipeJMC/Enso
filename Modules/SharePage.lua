-- Enso · PROFILES > COMPARTIR (2026-12-31): elegir partes, copiar el texto o
-- pegar el de otra persona. La lógica está en Share.lua (ns.Share).

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local SH = ns.Share
local C = HUI.colors

local CF = HUI.modules.Config
local U = CF.ui
local HB = U.HB

local SP = { mode = "OUT", off = {} }
ns.SharePage = SP

local W = U.COL_L
local BOX_H = 120

local function Text(p, size, color)
	local t = U.Label(p, "", size, color)
	t:SetWidth(W)
	t:SetJustifyH("LEFT")
	t:SetWordWrap(true)
	return t
end

local function MyScreen()
	if GetPhysicalScreenSize then return GetPhysicalScreenSize() end
end

-- Lo pegado → SP.got (perfil) o SP.err (motivo)
function SP.ReadBox()
	SP.got, SP.err = SH.Read(SP.edit:GetText())
	SP.off = {}
	SP.Refresh()
end

function SP.SetMode(mode)
	SP.mode, SP.got, SP.err, SP.off = mode, nil, nil, {}
	SP.text = nil
	SP.edit:SetText("")
	SP.Refresh()
	if mode == "IN" then SP.edit:SetFocus() end
end

function SP.Act()
	if SP.mode == "OUT" then
		SP.edit:SetFocus()
		SP.edit:HighlightText()
		return
	end
	if not SP.got then return end
	if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
	local copy = SH.Apply(SP.got, SP.off)
	HUI:Print(L["Lo tuyo quedó guardado: "] .. copy.name)
	HUI:Reload()
end

function SP.Any()
	for _, part in ipairs(SH.PARTS) do
		if SP.off[part.key] ~= false and (SP.mode == "OUT" or SP.got and SP.got.parts[part.key]) then return true end
	end
	return false
end

function SP.Refresh()
	if not SP.edit then return end
	local out = SP.mode == "OUT"
	SP.choice:Refresh()
	for _, r in ipairs(SP.rows) do
		r.toggle:Refresh()
		local on = out or (SP.got and SP.got.parts[r.key]) and true or false
		r.toggle.buttons[1]:SetEnabled(on)
		r.toggle.buttons[1]:SetAlpha(on and 1 or 0.3)
		r.label:SetAlpha(on and 1 or 0.4)
	end
	local lead, warn
	if out then
		lead = L["Elige qué quieres compartir. No se incluyen tu nombre, tu oro ni tus personajes."]
	elseif SP.got then
		lead = SH.About(SP.got)
		local w, h = MyScreen()
		if w and SP.got.parts.PLACE and tonumber(SP.got.w) and (SP.got.w ~= w or SP.got.h ~= h) then
			lead = lead .. " " .. L["Tu pantalla tiene otro tamaño: quizá tengas que mover algo."]
		end
	elseif SP.err then lead, warn = SP.err, true
	else lead = L["Pega aquí abajo el texto que te pasaron (Ctrl+V)."] end
	SP.lead:SetText(lead)
	SP.lead:SetTextColor(unpack(warn and C.warn or C.text))
	SP.boxTitle:SetText(out and L["Copia este texto con Ctrl+C"] or L["Texto pegado"])
	if out and SP.edit:IsVisible() then
		SP.text = SP.Any() and SH.Export(SP.off) or ""
		SP.edit:SetText(SP.text)
		SP.edit:SetCursorPosition(0)
	end
	SP.foot:SetText(out and L["Tus teclas y hechizos tampoco se comparten."]
		or L["Antes de aplicar se guarda una copia de lo tuyo en MIS PERFILES, para poder volver."])
	SP.act.text:SetText(out and L["Seleccionar texto"] or L["Aplicar y recargar"])
	SP.act:SetAlpha(SP.Any() and 1 or 0.4)
	SP.act:SetEnabled(SP.Any())
end

local function BuildBox(p, y)
	local holder = CreateFrame("Frame", nil, p)
	holder:SetSize(W, BOX_H)
	holder:SetPoint("TOPLEFT", 0, y)
	U.BG(holder, HB.input)
	U.BD(holder, HB.edge)
	local scroll = CreateFrame("ScrollFrame", nil, holder)
	scroll:SetPoint("TOPLEFT", 8, -8)
	scroll:SetPoint("BOTTOMRIGHT", -8, 8)
	local e = CreateFrame("EditBox", nil, scroll)
	e:SetMultiLine(true)
	e:SetAutoFocus(false)
	e:SetFont(HUI.media.font, HUI:FS(9), "")
	e:SetTextColor(unpack(C.dim))
	e:SetMaxLetters(0)
	e:SetWidth(W - 16)
	scroll:SetScrollChild(e)
	holder:EnableMouse(true)
	holder:SetScript("OnMouseDown", function() e:SetFocus() end)
	e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	e:SetScript("OnTextChanged", function(self, user)
		if not user then return end
		-- al exportar no se edita: se repone
		if SP.mode == "OUT" then
			self:SetText(SP.text or "")
			self:HighlightText()
			return
		end
		-- (pegar un texto largo avisa muchas veces: se lee una, al terminar)
		SP.tick = (SP.tick or 0) + 1
		local tick = SP.tick
		C_Timer.After(0.2, function() if tick == SP.tick and SP.mode == "IN" then SP.ReadBox() end end)
	end)
	SP.edit = e
end

function CF:BuildShare(p)
	U.ColCard(p, L["Compartir perfil"], 0, 0, W, 470)
	SP.choice = U.Choice(p, { { "OUT", L["Exportar"] }, { "IN", L["Importar"] } }, 130,
		function() return SP.mode end, function(v) SP.SetMode(v) end)
	SP.choice:SetPoint("TOPLEFT", p, "TOPLEFT", 2, -28)
	SP.lead = Text(p, 10, C.text)
	SP.lead:SetPoint("TOPLEFT", 0, -64)
	SP.rows = {}
	local cw = (W - 40) / 2
	for i, part in ipairs(SH.PARTS) do
		local x, y = ((i - 1) % 2) * (cw + 40), -104 - math.floor((i - 1) / 2) * 32
		local label = U.Label(p, part.label, 10, C.text)
		label:SetPoint("TOPLEFT", x, y - 4)
		local toggle = U.Choice(p, { { true, L["SÍ"] }, { false, "NO" } }, 70,
			function()
				return SP.off[part.key] ~= false and (SP.mode == "OUT" or SP.got ~= nil and SP.got.parts[part.key] == true)
			end,
			function(v)
				SP.off[part.key] = v
				SP.Refresh()
			end)
		toggle:SetPoint("TOPLEFT", p, "TOPLEFT", x + cw - 46, y)
		SP.rows[i] = { key = part.key, label = label, toggle = toggle }
	end
	SP.boxTitle = U.Label(p, "", 9, C.dim)
	SP.boxTitle:SetPoint("TOPLEFT", 0, -244)
	BuildBox(p, -262)
	SP.foot = Text(p, 9, C.dim)
	SP.foot:SetPoint("TOPLEFT", 0, -262 - BOX_H - 20)
	SP.foot:SetWidth(W - 220)
	SP.act = U.Button(p, "", 200, 30, function() SP.Act() end)
	SP.act:SetPoint("TOPLEFT", W - 200, -262 - BOX_H - 14)
	SP.act:SetPrimary()
	p:HookScript("OnShow", function() SP.Refresh() end)
end
