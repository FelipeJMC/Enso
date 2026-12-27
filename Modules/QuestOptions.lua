-- Enso · Seguimiento de misiones: su página en la configuración (2026-12-27).
--
--   MISIONES          quién las muestra, vista previa y las opciones de la lista
--   DEMÁS SECCIONES   la piel del seguimiento de Blizzard (mazmorras, logros...)
--
-- Los controles salen de QC.SCHEMA (QuestCore.lua): una opción nueva allí
-- aparece aquí sola. Todo se guarda con QC.Set: solo queda lo que cambiaste.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local QC, QD, QW, QL = ns.QuestCore, ns.QuestData, ns.QuestDraw, ns.QuestList
local C = HUI.colors

local CF = HUI.modules.Config
local U = CF.ui

local OPT = {}
ns.QuestOptions = OPT

local VALUE = {
	who = { ENSO = "ENSO", SKIN = L["BLIZZARD, CON ESTILO ENSO"], BLIZZARD = L["BLIZZARD, SIN TOCAR"] },
	focus = { LAST = L["LA ÚLTIMA"], PIN = L["LA QUE FIJE"], NONE = L["NINGUNA"] },
	ready = { BOTTOM = L["AL FINAL"], TOP = L["AL PRINCIPIO"], HIDE = L["OCULTAR"] },
	combat = { ALL = L["TODO"], ZONE = L["TU ZONA"], NONE = L["NADA"] },
	align = { RIGHT = L["DERECHA"], LEFT = L["IZQUIERDA"] },
}
function OPT.ValueName(key, v) return VALUE[key] and VALUE[key][v] end

local function DB()
	if type(HUI.db.objectives) ~= "table" then HUI.db.objectives = {} end
	return HUI.db.objectives
end
function OPT.Get(key) return QC.Get(DB(), HUI.look, key) end

-- Se ve al momento en la muestra y, si la lista está encendida, en ella
local function Changed()
	-- (cambiar quién las muestra y arrepentirse no deja nada pendiente)
	if QL.view then QL:Queue() end
	CF:RefreshObjectives()
end
function OPT.Set(key, v)
	QC.Set(DB(), HUI.look, key, v)
	if key == "who" then CF:NeedReload() end
	Changed()
end
function OPT.Reset()
	local who = OPT.Get("who")
	QC.Reset(DB())
	if OPT.Get("who") ~= who then CF:NeedReload() end
	Changed()
end
-- 18 misiones de muestra en la lista de verdad, para probar tamaños
function OPT.Long()
	if QL.view then QL:SetSample(not QL.sample) end
end
QL.onSample = function() if OPT.long then U.Pick(OPT.long, QL.sample) end end
function OPT.Move()
	CF.frame:Hide()
	HUI:SetLocked(false)
end

---------------------------------------------------------------------------
-- Página
---------------------------------------------------------------------------
local rows
function OPT.Rows() return rows end

local RW, HALF, GAP = 278, 378, 24
-- Dónde va cada opción; las que no estén aquí, al final de la columna derecha
local LEFT = { { "focus", "ready" }, { "combat", "align" } }

local function BuildList(p)
	local W, RX = U.COL_L, U.COL_RX
	rows = {}
	local H = 596
	-- lo que se apaga cuando la lista no es la de Enso
	local body = CreateFrame("Frame", nil, p)
	body:SetPoint("TOPLEFT")
	body:SetSize(RX + U.COL_RW, H)
	OPT.body = body
	local byKey, placed = {}, {}
	for _, o in ipairs(QC.SCHEMA) do byKey[o.key] = o end
	local function Add(host, key, x, y, w)
		local o = byKey[key]
		placed[key] = true
		local control, h = U.Option(host, x, y, w, o, function() return OPT.Get(key) end, function(v) OPT.Set(key, v) end, VALUE[key])
		rows[#rows + 1] = { option = o, control = control }
		return h
	end

	U.ColCard(p, L["MISIONES"], 0, 0, W, H)
	local y = -24
	y = y - Add(p, "who", 0, y, W)
	OPT.status = U.Label(p, "", 9, C.dim)
	OPT.status:SetPoint("TOPLEFT", 0, y - 4)
	OPT.reload = U.Button(p, L["RECARGAR LA INTERFAZ"], 200, 22, function() ReloadUI() end)
	OPT.reload:SetPoint("TOPLEFT", W - 200, y)
	OPT.reload:SetPrimary()
	y = y - 32
	local BOX = 330
	local box = U.PreviewBox(body, W, BOX, L["ASÍ SE VEN"])
	box:SetPoint("TOPLEFT", 0, y)
	OPT.box, OPT.boxH = box, BOX
	OPT.view = QW.New(box, HUI.look)
	y = y - BOX - 12
	for _, pair in ipairs(LEFT) do
		local h = 0
		for i, key in ipairs(pair) do h = math.max(h, Add(body, key, (i - 1) * (HALF + GAP), y, HALF)) end
		y = y - h
	end
	local function Btn(i, text, fn)
		local b = U.Button(body, text, 180, 24, fn)
		b:SetPoint("TOPLEFT", (i - 1) * 188, y - 4)
		return b
	end
	Btn(1, L["MOVER"], function() OPT.Move() end)
	OPT.long = Btn(2, L["VER LISTA LARGA"], function() OPT.Long() end)
	Btn(3, L["RESTABLECER"], function() OPT.Reset() end)

	U.ColCard(p, L["TAMAÑO Y CONTENIDO"], RX, 0, U.COL_RW, H)
	y = -24
	for _, o in ipairs(QC.SCHEMA) do
		if not placed[o.key] then y = y - Add(body, o.key, RX, y, RW) end
	end

	-- apagadas: se ven, pero no se pueden pulsar
	local cover = CreateFrame("Frame", nil, p)
	cover:SetAllPoints(body)
	cover:SetFrameLevel(body:GetFrameLevel() + 60)
	cover:EnableMouse(true)
	-- (la parte de arriba, quién las muestra y recargar, queda libre)
	cover:ClearAllPoints()
	cover:SetPoint("TOPLEFT", p, "TOPLEFT", 0, -104)
	cover:SetSize(W, H - 104)
	local side = CreateFrame("Frame", nil, cover)
	side:SetPoint("TOPLEFT", p, "TOPLEFT", RX, 0)
	side:SetSize(U.COL_RW, H)
	side:EnableMouse(true)
	OPT.cover = cover
end

-- Qué pasa con la lista ahora mismo → texto, aviso, hay que recargar
function OPT.Status()
	local OB, want = HUI.modules.Objectives, OPT.Get("who")
	if OB and OB.other then
		return string.format(L["%s está activo: Enso no muestra misiones mientras lo tengas. Desactívalo y recarga."], OB.other), true
	elseif not (OB and OB.who) then
		return L["El seguimiento de misiones no está activo (módulo desactivado o este cliente no lo tiene)."], true
	elseif want ~= OB.who then
		return L["Recarga para aplicar el cambio."], false, true
	elseif want ~= "ENSO" then
		return L["Las opciones de abajo son de la lista de Enso."]
	end
	return L["Clic en una misión: fijarla arriba · clic derecho: menú · clic en la cabecera: plegar."]
end

function OPT.Repaint()
	local view, quests = OPT.view, QD.Sample(7)
	local ready = 0
	for _, quest in ipairs(quests) do if quest.state == "ready" then ready = ready + 1 end end
	local focus = OPT.Get("focus") ~= "NONE" and -1 or nil
	view:Paint({ groups = QC.Groups(quests, focus, { ready = OPT.Get("ready"), combat = "ALL" }), total = #quests, ready = ready }, OPT.Get)
	-- al tamaño real si cabe
	local k = math.min(OPT.Get("scale"), (U.COL_L - 60) / view:GetWidth(), (OPT.boxH - 40) / view:GetHeight())
	view:SetScale(k)
	view:ClearAllPoints()
	view:SetPoint("CENTER", OPT.box, "CENTER", 0, -6 / k)
end

function CF:BuildObjectives(p)
	DB()
	OPT.page = p
	local subs = U.PageTabs(p, { L["MISIONES"], L["DEMÁS SECCIONES"] })
	BuildList(subs[1])
	self:BuildObjectiveSkin(subs[2])
	for _, sub in ipairs(subs) do sub:HookScript("OnShow", function() CF:RefreshObjectives() end) end
	p:HookScript("OnHide", function() if QL.sample then QL:SetSample(false) end end)
end

function CF:RefreshObjectives()
	if not OPT.page then return end
	if OPT.page.tabIndex == 2 then return self:RefreshObjectiveSkin() end
	for _, r in ipairs(rows) do r.control:Refresh() end
	local text, warn, reload = OPT.Status()
	OPT.status:SetText(text)
	OPT.status:SetTextColor(unpack(warn and C.warn or C.dim))
	OPT.reload:SetShown(reload or false)
	local OB = HUI.modules.Objectives
	local on = OPT.Get("who") == "ENSO" and not (OB and OB.other)
	OPT.cover:SetShown(not on)
	OPT.body:SetAlpha(on and 1 or 0.35)
	QL.onSample()
	OPT.Repaint()
end
