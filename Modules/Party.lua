-- HardwareUI · PF-1 Party (marcos de grupo compactos)
--
--   25 JIBERISH       ♛ ⛨      ← nivel (amarillo si no es el tuyo)
--   ███████████████████████     ← vida (color de clase)
--   JOHNNY              ⚔
--   ███████████████████░░░░
--
-- Tú + party1-4, cada uno un botón SEGURO (clic = seleccionar, derecho = menú).
-- Visible solo en grupo (no en banda: ahí siguen los marcos de Blizzard).
-- Tamaño (ancho, alto, alto de la vida, separación) en HUB-1 > UNIT FRAMES;
-- se aplica en vivo (si estás en combate, al salir).
--
-- Midnight: UnitInRange devuelve un booleano SECRETO. No se puede usar en un
-- `if`, pero sí con Region:SetAlphaFromBoolean, que lo acepta directamente.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local PF = HUI:NewModule("Party")

-- Medidas por defecto (HUI.db.party.width/height/hpHeight/gap/pwHeight)
local DEF_W, DEF_H, DEF_HP, DEF_GAP, DEF_PW = 130, 34, 7, 5, 3
local function Dims()
	local c = HUI.db.party or {}
	return c.width or DEF_W, c.height or DEF_H, c.hpHeight or DEF_HP, c.gap or DEF_GAP, c.pwHeight or DEF_PW
end


---------------------------------------------------------------------------
-- DISEÑO de los miembros de grupo y banda (HUB-1 > UNIT FRAMES > GRUPO Y
-- BANDA): cada pieza se muestra u oculta, cambia de tamaño y se desplaza.
-- PF-1, RD-1 y RD-2 tienen cada uno el suyo: db.party.design,
-- db.raid.design20 y db.raid.design40 = { [pieza] = { show, size, dx, dy } }.
-- Raid.lua lo usa también (HUI.GroupDesign). Se aplica fuera de combate.
---------------------------------------------------------------------------
local GD = {}
HUI.GroupDesign = GD
-- Tipos de marco y sus piezas. tot/pet/focus/boss: UnitFrames.lua
-- (HUB-1 > UNIT FRAMES > OTROS MARCOS); se guardan en db.unitframes.gd_<tipo>.
GD.KINDS = { "party", "20", "40" }
GD.KIND_LABEL = { party = "PF-1", ["20"] = "RD-1", ["40"] = "RD-2", tot = "TOT", pet = L["MASCOTA"],
	focus = L["FOCO"], boss = L["JEFES"], cast_player = "UF-1", cast_target = "UF-2", cast_focus = "UF-3", uf1 = "UF-1", uf2 = "UF-2" }
GD.KIND_PARTS = {
	party = { "name", "level", "role", "leader", "status", "hp", "power", "dispel", "buffs" },
	["20"] = { "name", "role", "status", "hp", "power", "dispel", "buffs" },
	["40"] = { "name", "role", "status", "hp", "power", "dispel", "buffs" },
	-- barras de lanzamiento (UnitFrames.lua) y buffs en UF-1 (diseñador de UF)
	cast_player = { "icon", "text", "time", "shield", "bar" },
	cast_target = { "icon", "text", "time", "shield", "bar" },
	cast_focus = { "icon", "text", "time", "shield", "bar" },
	-- buffs y debuffs de UF-1 / UF-2, piezas aparte (diseñador de UF)
	uf1 = { "buffs", "debuffs" },
	uf2 = { "debuffs", "buffs" },
	tot = { "portrait", "name", "hpText", "led" },
	pet = { "portrait", "name", "hpText", "led" },
	focus = { "portrait", "name", "hpText", "led" },
	boss = { "led", "code", "name", "pct", "hp", "cast" },
}
-- Unidad de los marcos con retrato (su rombo usa los ajustes de UnitFrames)
GD.KIND_UNIT = { tot = "targettarget", pet = "pet", focus = "focus",
	cast_player = "cast_player", cast_target = "cast_target", cast_focus = "cast_focus" }
-- Forma del retrato que sigue cada tipo (APARIENCIA): la barra de lanzamiento, la de su marco
GD.KIND_SHAPE = { cast_player = "player", cast_target = "target", cast_focus = "focus" }
GD.PARTS = GD.KIND_PARTS.party
GD.LABEL = {
	name = L["NOMBRE"], level = L["NIVEL"], role = L["ROL"], leader = L["LÍDER"], status = L["ESTADO"],
	hp = L["VIDA"], power = L["RECURSO"], dispel = L["DISIPABLES"],
	portrait = L["RETRATO"], hpText = L["TEXTO DE VIDA"], led = "LED", code = L["CÓDIGO"],
	pct = L["PORCENTAJE"], cast = L["LANZAMIENTO"], buffs = L["BUFFS"], debuffs = L["DEBUFFS"],
	icon = L["ICONO"], text = L["HECHIZO"], time = L["TIEMPO"], shield = L["ESCUDO"], bar = L["BARRA"],
}
GD.DESC = {
	name = L["Nombre del miembro."],
	level = L["Nivel: gris si es el tuyo, amarillo si no."],
	role = L["Icono de rol: tanque, sanador o daño."],
	leader = L["Corona del líder del grupo."],
	status = L["DEAD u OFF cuando está muerto o desconectado."],
	hp = L["Barra de vida con sanación entrante y absorciones. El alto se cambia en TAMAÑO."],
	power = L["Barra de recurso. El alto se cambia en TAMAÑO (0 = sin ella)."],
	dispel = L["Debuffs que tú puedes disipar, con borde del color del tipo."],
	portrait = L["Retrato con la forma elegida en APARIENCIA. Tamaño y posición son los mismos que en ROMBO."],
	hpText = L["Vida en número o porcentaje."],
	led = L["Luz de estado: verde amistoso, roja hostil."],
	code = L["Código del marco (BS-1...)."],
	pct = L["Porcentaje de vida del jefe."],
	cast = L["Barra de lanzamiento del jefe, pegada debajo."],
	buffs = L["Buffs del miembro (apagados de serie). Elige dónde van, si se ve el tiempo y si solo los tuyos."],
	icon = L["Icono del hechizo. Con DIAMOND, tamaño y posición son los de ROMBO (CAST)."],
	text = L["Nombre del hechizo."],
	time = L["Tiempo que falta."],
	shield = L["Escudo: el lanzamiento no se puede interrumpir."],
	bar = L["La barra de progreso (las demás piezas no la siguen). El alto se cambia en TAMAÑO."],
}
GD.NOSIZE = { hp = true, power = true, bar = true }
GD.RANGE = { -80, 80, -40, 40 }
GD.KIND_RANGE = { boss = { -150, 150, -60, 60 }, tot = { -120, 120, -50, 50 }, pet = { -120, 120, -50, 50 },
	focus = { -120, 120, -50, 50 }, cast_player = { -150, 150, -60, 60 }, cast_target = { -150, 150, -60, 60 },
	cast_focus = { -150, 150, -60, 60 }, uf1 = { -200, 200, -150, 150 }, uf2 = { -200, 200, -150, 150 } }
-- Piezas apagadas de serie y sus opciones de más (POSICIÓN, TIEMPO, SOLO TUYOS)
GD.DEFAULT_OFF = { buffs = true, debuffs = true }
-- ...salvo en UF-2 (encendidos con AURAS EN UF-2)
GD.KIND_DEFAULT_ON = { uf2 = { buffs = true, debuffs = true } }
local AURA_EXTRA = { "anchor", "timer", "mine", "perLine", "rows", "growH", "growV" }
GD.EXTRA = { buffs = AURA_EXTRA, debuffs = AURA_EXTRA }
-- Distribución (POR FILA, FILAS, CRECE): solo UF-1 y UF-2
local LAYOUT_FIELD = { perLine = true, rows = true, growH = true, growV = true }
local LAYOUT_KIND = {
	uf1 = { buffs = { perLine = 10, rows = 2 }, debuffs = { perLine = 8, rows = 1 } },
	uf2 = { buffs = { perLine = 8, rows = 1 }, debuffs = { perLine = 8, rows = 1 } },
}
-- Posición de serie de una pieza concreta (si no, la del tipo)
GD.PART_ANCHOR = { uf1 = { debuffs = "TOP" }, uf2 = { buffs = "TOP_RIGHT" } }
function GD:OffByDefault(kind, part)
	local on = self.KIND_DEFAULT_ON[kind]
	if on and on[part] then return false end
	return self.DEFAULT_OFF[part] and true or false
end
GD.KIND_ANCHOR = { party = "RIGHT", ["20"] = "INSIDE", ["40"] = "INSIDE", uf1 = "BOTTOM", uf2 = "BOTTOM_RIGHT" }
GD.BUFF_OPTS = {
	party = { size = 16, max = 6, perLine = 6, sidePerLine = 6 },
	["20"] = { size = 12, max = 3, perLine = 3, sidePerLine = 3 },
	["40"] = { size = 10, max = 3, perLine = 3, sidePerLine = 3 },
}
function GD:HasExtra(kind, part, field)
	-- SOLO TUYOS: grupo, banda y debuffs de UF-2 (en enemigos)
	if field == "mine" and (kind == "uf1" or (kind == "uf2" and part == "buffs")) then return false end
	if LAYOUT_FIELD[field] and not LAYOUT_KIND[kind] then return false end
	for _, f in ipairs(self.EXTRA[part] or {}) do if f == field then return true end end
	return false
end
local EXTRA_DEFAULT = { timer = true, growH = "AUTO", growV = "OUT" }
function GD:Opt(kind, part, field)
	local d = self:Slot(kind, part)
	local v = d and d[field]
	if v ~= nil then return v end
	if field == "anchor" then
		local pa = self.PART_ANCHOR[kind]
		return (pa and pa[part]) or self.KIND_ANCHOR[kind] or "BOTTOM"
	end
	if field == "mine" then return kind ~= "uf1" and not (kind == "uf2" and part == "buffs") end
	local lk = LAYOUT_KIND[kind] and LAYOUT_KIND[kind][part]
	if lk and lk[field] then return lk[field] end
	return EXTRA_DEFAULT[field]
end
function GD:Range(kind) return self.KIND_RANGE[kind] or self.RANGE end
function GD:HasPart(kind, part)
	for _, p in ipairs(self.KIND_PARTS[kind] or {}) do if p == part then return true end end
	return false
end

local function Root(kind)
	if kind == "party" then
		HUI.db.party = HUI.db.party or {}
		return HUI.db.party, "design"
	elseif kind == "20" or kind == "40" then
		HUI.db.raid = HUI.db.raid or {}
		return HUI.db.raid, "design" .. kind
	end
	HUI.db.unitframes = HUI.db.unitframes or {}
	return HUI.db.unitframes, "gd_" .. kind
end

function GD:Slot(kind, part, create)
	local db, key = Root(kind)
	if not db[key] then
		if not create then return nil end
		db[key] = {}
	end
	if create and not db[key][part] then db[key][part] = {} end
	return db[key][part]
end

-- Retrato de los marcos pequeños: tamaño y posición = ROMBO de UnitFrames
local function PortraitGeom(kind, part)
	return (part == "portrait" or part == "icon") and GD.KIND_UNIT[kind] and HUI.UF and HUI.UF.PartGeom
end

-- show, tamaño, dx, dy
function GD:Get(kind, part)
	local d = self:Slot(kind, part)
	local show = not (d and d.show == false)
	if self:OffByDefault(kind, part) then show = (d and d.show) == true end
	if PortraitGeom(kind, part) then
		local size, dx, dy = HUI.UF:PartGeom(self.KIND_UNIT[kind], "portrait")
		return show, size, dx, dy
	end
	return show, (d and d.size) or 1, (d and d.dx) or 0, (d and d.dy) or 0
end

-- quiet: solo la vista previa (mientras se arrastra; al soltar, Refresh)
function GD:Set(kind, part, field, v, quiet)
	if field ~= "show" and PortraitGeom(kind, part) then
		HUI.UF:SetPartGeom(self.KIND_UNIT[kind], "portrait", field, v)
	else
		local d = self:Slot(kind, part, true)
		if field == "show" and self:OffByDefault(kind, part) then d.show = v and true or nil
		elseif field == "show" then if v == false then d.show = false else d.show = nil end
		elseif field == "anchor" or field == "timer" or field == "mine" or LAYOUT_FIELD[field] then
			d[field] = nil
			if v ~= self:Opt(kind, part, field) then d[field] = v end
		elseif field == "size" then d.size = (v ~= 1) and v or nil
		else d[field] = (v ~= 0) and v or nil end
		if not next(d) then
			local db, key = Root(kind)
			db[key][part] = nil
		end
	end
	if quiet then return self:RefreshPreview(kind) end
	self:Refresh(kind)
end

function GD:Reset(kind)
	local db, key = Root(kind)
	db[key] = nil
	local unit = self.KIND_UNIT[kind]
	if unit and HUI.UF then
		for _, k in ipairs({ "portScale_", "portX_", "portY_" }) do HUI.db.unitframes[k .. unit] = nil end
		if HUI.UF.LayoutPorts then HUI.UF:LayoutPorts() end
	end
	self:Refresh(kind)
end

function GD:Refresh(kind)
	if kind == "party" then
		local m = HUI.modules.Party
		if m and m.ApplyDesign then m:ApplyDesign() end
	elseif kind == "20" or kind == "40" then
		local m = HUI.modules.Raid
		if m and m.ApplyDesign then m:ApplyDesign() end
	elseif HUI.UF and HUI.UF.ApplyGDDesign then
		HUI.UF:ApplyGDDesign(kind)
	end
end

function GD:RefreshPreview(kind)
	if kind == "party" then
		local pf = HUI.modules.Party
		if pf and pf.dpreview then pf:PaintDesignPreview() end
	elseif kind == "20" or kind == "40" then
		local rd = HUI.modules.Raid
		if rd and rd.dpreviews and rd.dpreviews[kind] then rd:PaintDesignPreview(kind) end
	elseif HUI.UF and HUI.UF.gdPreviews and HUI.UF.gdPreviews[kind] then
		HUI.UF:PaintGDPreview(kind)
	end
end

-- Pieza de un marco (el retrato de los marcos pequeños vive en su piel)
function GD:Region(f, kind, part)
	if f.isCastBar then return HUI.UF:CastRegion(f, part) end
	if part == "buffs" then
		local o = f.buffBlock
		return o and (o.c or o.row)
	end
	if part == "portrait" then
		local sk = f.skins and f.skins[f.shape]
		return sk and sk.pf
	end
	return f[part]
end

-- Desplazamiento de las barras (lo leen los PlaceBars de cada módulo)
function GD:BarOffsets(kind)
	local _, _, hx, hy = self:Get(kind, "hp")
	local _, _, px, py = self:Get(kind, "power")
	return hx, hy, px, py
end

local function ScaleText(fs, s)
	if fs.SetTextScale then
		pcall(fs.SetTextScale, fs, s)
		return
	end
	local font, size, flags = fs:GetFont()
	if not font then return end
	fs.huiGDBase = fs.huiGDBase or fs.huiFitBase or size
	fs:SetFont(font, fs.huiGDBase * s, flags)
end

-- Puntos originales de una pieza (la primera vez) y desplazarla desde ahí
-- moved: lo que se movió cada pieza; si esta va anclada a otra (líder al
-- rol, estado al líder...) se descuenta, así mover una no arrastra a la otra
local function Place(r, dx, dy, div, moved)
	if not r.huiGDPts then r.huiGDPts = HUI:ReadPoints(r) end
	if not r.huiGDPts or #r.huiGDPts == 0 then return end
	r:ClearAllPoints()
	for _, pt in ipairs(r.huiGDPts) do
		local a = moved and moved[pt[2]]
		local ax, ay = a and a[1] or 0, a and a[2] or 0
		r:SetPoint(pt[1], pt[2], pt[3], (pt[4] or 0) + (dx - ax) / div, (pt[5] or 0) + (dy - ay) / div)
	end
end

-- Aplicar el diseño a un miembro (las barras las coloca PlaceBars).
-- preview: vista previa de HUB-1 (lo apagado no se ve; se elige por su ficha).
function GD:Apply(f, kind, preview)
	if HUI.UF and HUI.UF.CAST_KINDS and HUI.UF.CAST_KINDS[kind] then
		return HUI.UF:ApplyCastDesign(f, kind, preview)
	end
	local off = 0 -- apagado = invisible también en la vista previa (se elige por su ficha)
	local moved = {}
	for _, part in ipairs(self.KIND_PARTS[kind] or self.PARTS) do
		local r = part ~= "buffs" and self:Region(f, kind, part)
		if r and not PortraitGeom(kind, part) and not self.NOSIZE[part] then
			local _, _, dx, dy = self:Get(kind, part)
			moved[r] = { dx, dy }
		end
	end
	for _, part in ipairs(self.KIND_PARTS[kind] or self.PARTS) do
		local r = part ~= "buffs" and self:Region(f, kind, part)
		if part == "buffs" then
			self:ApplyBuffs(f, kind, preview)
		elseif r then
			local show, size, dx, dy = self:Get(kind, part)
			if r.SetAlpha then r:SetAlpha(show and 1 or off) end
			if part == "portrait" and r.SetShown then r:SetShown(show) end -- el rombo, oculto del todo
			if PortraitGeom(kind, part) then
				-- tamaño y posición: UF:LayoutPort (ajustes de ROMBO)
			elseif part == "dispel" or part == "cast" then
				r:SetScale(size)
				Place(r, dx, dy, size, moved)
			elseif not self.NOSIZE[part] then
				if r.GetObjectType and r:GetObjectType() == "FontString" then
					ScaleText(r, size)
				else
					r.huiGDSize = r.huiGDSize or { r:GetSize() }
					r:SetSize(r.huiGDSize[1] * size, r.huiGDSize[2] * size)
				end
				Place(r, dx, dy, 1, moved)
			end
		end
	end
	HUI:ApplyFrameLook(f, kind) -- letra y textura propias de este tipo de marco
end

-- BUFFS de un miembro: bloque de auras (o de muestra en la vista previa),
-- creado la primera vez que se enciende
function GD:ApplyBuffs(f, kind, preview)
	local show, size, dx, dy = self:Get(kind, "buffs")
	local o = f.buffBlock
	if not o and (show or preview) then
		local opts = CopyTable(self.BUFF_OPTS[kind] or self.BUFF_OPTS.party)
		if preview then
			o = HUI:CreateFakeBuffBlock(f, opts)
		else
			opts.unit = f.buffUnit or f.unit or (f.GetAttribute and f:GetAttribute("unit"))
			o = HUI:CreateBuffBlock(f, opts)
		end
		f.buffBlock = o
	end
	if not o then return end
	if preview then
		o.row:Show()
		o.row:SetAlpha(show and 1 or 0)
	else
		o:SetShown(show)
		if not show then return end
	end
	o:SetTimer(self:Opt(kind, "buffs", "timer"))
	o:SetFilter(self:Opt(kind, "buffs", "mine") and "HELPFUL|PLAYER" or "HELPFUL")
	o:Place(self:Opt(kind, "buffs", "anchor"), size, dx, dy)
end

-- Debuffs de muestra (vista previa: magia, maldición, enfermedad)
local FAKE_DEBUFFS = {
	{ [[Interface\Icons\Spell_Frost_FrostNova]], { 0.2, 0.6, 1, 1 } },
	{ [[Interface\Icons\Spell_Shadow_CurseOfTounges]], { 0.6, 0, 1, 1 } },
	{ [[Interface\Icons\Spell_Nature_NullifyDisease]], { 0.6, 0.4, 0, 1 } },
}
function GD:FakeDispel(parent, size, growLeft)
	local d = CreateFrame("Frame", nil, parent)
	d:SetSize(3 * (size + 3) - 3, size)
	for i, fd in ipairs(FAKE_DEBUFFS) do
		local b = CreateFrame("Frame", nil, d)
		b:SetSize(size, size)
		local x = (i - 1) * (size + 3)
		if growLeft then b:SetPoint("TOPRIGHT", -x, 0) else b:SetPoint("TOPLEFT", x, 0) end
		local ic = b:CreateTexture(nil, "ARTWORK")
		ic:SetPoint("TOPLEFT", 1, -1)
		ic:SetPoint("BOTTOMRIGHT", -1, 1)
		ic:SetTexture(fd[1])
		ic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		HUI:CreateBorder(b, fd[2])
	end
	return d
end

-- Vida encima de la barra de recurso (alto 0 = sin recurso)
local function PlaceBars(f, H, HP, PW)
	local hx, hy, px, py = GD:BarOffsets("party")
	local up = PW > 0 and (PW + 2) or 0
	f.power:SetShown(PW > 0)
	f.power:SetHeight(math.max(1, PW))
	f.power:ClearAllPoints()
	f.power:SetPoint("BOTTOMLEFT", 6 + px, 6 + py)
	f.power:SetPoint("BOTTOMRIGHT", -6 + px, 6 + py)
	f.hp:ClearAllPoints()
	f.hp:SetPoint("BOTTOMLEFT", 6 + hx, 6 + up + hy)
	f.hp:SetPoint("BOTTOMRIGHT", -6 + hx, 6 + up + hy)
	f.hp:SetHeight(math.max(2, math.min(HP, H - 14 - up)))
end
local UNITS = { "player", "party1", "party2", "party3", "party4" }
-- Banda de 5 o menos (convertida, o mazmorra que el juego cuenta como banda):
-- también PF-1 (party1-4 = los de tu subgrupo); desde 6, RD-1 / RD-2
local VISIBILITY = "[petbattle] hide; [@raid6,exists] hide; [group] show; hide"
local OUT_OF_RANGE_ALPHA = 0.45

local hidden = CreateFrame("Frame")
hidden:Hide()

local ROLE_ICON = { TANK = "shield", HEALER = "heart_pulse", DAMAGER = "swords" }

---------------------------------------------------------------------------
-- Marco de un miembro
---------------------------------------------------------------------------
local function CreateMember(container, unit, index)
	local W, H, HP, GAP, PW = Dims()
	local f = CreateFrame("Button", "HardwareUI_Party_" .. unit, container, "SecureUnitButtonTemplate")
	f:SetSize(W, H)
	f:SetPoint("TOPLEFT", container, "TOPLEFT", 0, -(index - 1) * (H + GAP))
	f:SetAttribute("unit", unit)
	f:SetAttribute("type1", "target")
	f:SetAttribute("type2", "togglemenu")
	f:RegisterForClicks("AnyUp")
	f.unit = unit
	ClickCastFrames = ClickCastFrames or {}
	ClickCastFrames[f] = true

	f:SetScript("OnEnter", function(self)
		GameTooltip_SetDefaultAnchor(GameTooltip, self)
		GameTooltip:SetUnit(self.unit)
		GameTooltip:Show()
	end)
	f:SetScript("OnLeave", GameTooltip_Hide)
	PF.Skin(f, W, H, HP, PW)
	HUI:AttachRaidMark(f, 16, 0)
	f.huiMarkAt = function() return f.port or f end
	-- Debuffs que TÚ puedes disipar (borde del color del tipo), a la derecha
	f.dispel = HUI:CreateAuraContainer(f, { unit = unit, filter = "HARMFUL|RAID",
		size = 18, max = 3, perLine = 3, debuff = true })
	if f.dispel then f.dispel:SetPoint("TOPLEFT", f, "TOPRIGHT", 4, -6) end

	if unit == "player" then
		-- Tú: solo mientras estés en grupo
		RegisterStateDriver(f, "visibility", "[group] show; hide")
	else
		RegisterUnitWatch(f)
	end
	GD:Apply(f, "party")
	return f
end

-- ALEGRE: retrato redondo con aro del color de clase, a la izquierda del
-- marco (fuera, así no mueve nada de dentro)
local PORT_CIRCLE = M.path .. [[Textures\port_circle.tga]]
local function PartyPort(f, H)
	if not HUI.isAlegre then return end
	local p = CreateFrame("Frame", nil, f)
	p:SetPoint("RIGHT", f, "LEFT", -4, 0)
	p:SetSize(H, H)
	local ring = p:CreateTexture(nil, "BACKGROUND")
	ring:SetTexture(PORT_CIRCLE)
	ring:SetAllPoints()
	local ink = p:CreateTexture(nil, "BORDER")
	ink:SetTexture(PORT_CIRCLE)
	ink:SetPoint("TOPLEFT", 2, -2)
	ink:SetPoint("BOTTOMRIGHT", -2, 2)
	ink:SetVertexColor(0.055, 0.058, 0.085, 1)
	local face = p:CreateTexture(nil, "ARTWORK")
	face:SetPoint("TOPLEFT", 3, -3)
	face:SetPoint("BOTTOMRIGHT", -3, 3)
	local m = p:CreateMaskTexture()
	m:SetTexture(M.circleMask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	m:SetAllPoints(face)
	face:AddMaskTexture(m)
	f.port, f.portRing, f.portFace = p, ring, face
end
-- Aro de clase (gris si está muerto o desconectado). unit = retrato real;
-- sin unidad, el icono de la clase (prueba y vista previa)
function PF.PaintPort(f, unit, class, gray)
	if not f.port then return end
	if class and issecretvalue and issecretvalue(class) then class = nil end
	local c = class and RAID_CLASS_COLORS[class]
	if gray or not c then f.portRing:SetVertexColor(0.40, 0.40, 0.44, 1)
	else f.portRing:SetVertexColor(c.r, c.g, c.b, 1) end
	if unit then
		SetPortraitTexture(f.portFace, unit)
		f.portFace:SetTexCoord(0, 1, 0, 1)
	elseif class then
		f.portFace:SetTexture("Interface\\Icons\\ClassIcon_" .. class)
		f.portFace:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	end
	f.portFace:SetDesaturated(gray and true or false)
end

-- Aspecto de un miembro (también para la vista previa de HUB-1)
function PF.Skin(f, W, H, HP, PW)
	HUI:CreateBackground(f)
	HUI:CreateBorder(f)

	f.level = HUI:CreateText(f, 8, C.dim, true)
	f.level:SetPoint("TOPLEFT", 6, -6)
	f.name = HUI:CreateText(f, 10, C.text, true)
	f.name:SetPoint("TOPLEFT", 26, -5)
	f.name:SetWidth(W - 64)
	f.name:SetJustifyH("LEFT")

	f.role = HUI:CreateIcon(f, "swords", 10, C.dim, "OVERLAY")
	f.role:SetPoint("TOPRIGHT", -6, -5)
	f.leader = HUI:CreateIcon(f, "crown", 10, C.warn, "OVERLAY")
	f.leader:SetPoint("RIGHT", f.role, "LEFT", -3, 0)
	f.leader:Hide()

	f.status = HUI:CreateText(f, 8, C.dim, true)
	f.status:SetPoint("RIGHT", f.leader, "LEFT", -4, 0)

	f.hp = CreateFrame("StatusBar", nil, f)
	HUI:UseBarTex(f.hp)
	-- Recurso (maná, ira, energía...) bajo la vida
	f.power = HUI:CreatePowerBar(f)
	f.power:SetPoint("BOTTOMLEFT", 6, 6)
	f.power:SetPoint("BOTTOMRIGHT", -6, 6)
	PlaceBars(f, H, HP, PW)
	local bg = f.hp:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetTexture(M.white)
	bg:SetVertexColor(unpack(C.bgHi))
	HUI:InsetTrack(f.hp)

	-- Sanación entrante y absorciones
	HUI:AttachPrediction(f.hp)
	PartyPort(f, H)
end

---------------------------------------------------------------------------
-- Actualización
---------------------------------------------------------------------------
function PF:UpdateHealth(f)
	if self.test then return end
	local u = f.unit
	if not UnitExists(u) then return end
	f.hp:SetMinMaxValues(0, UnitHealthMax(u))
	HUI:SetBar(f.hp, UnitHealth(u), u)
	HUI:UpdatePrediction(f.hp, u)

	local dead = HUI:SafeBool(UnitIsDeadOrGhost, u)
	local offline = not HUI:SafeBool(UnitIsConnected, u)
	f.status:SetText(dead and "DEAD" or offline and "OFF" or "")
	local class = HUI:UnitClassToken(u)
	if dead or offline then
		f.hp:SetStatusBarColor(0.4, 0.4, 0.4)
	else
		local c = class and RAID_CLASS_COLORS[class]
		if c then f.hp:SetStatusBarColor(c.r, c.g, c.b) else f.hp:SetStatusBarColor(unpack(C.led)) end
	end
	if f.port and f.portGray ~= (dead or offline) then
		f.portGray = dead or offline
		PF.PaintPort(f, u, class, f.portGray)
	end
end

function PF:UpdateInfo(f)
	if self.test then return end
	local u = f.unit
	if not UnitExists(u) then return end
	f.name:SetText(HUI:SafeUpper(UnitName(u)))
	-- Nivel: gris si es el tuyo, amarillo si no (de un vistazo quién va atrás)
	local okL, txt, same = pcall(function()
		local l = UnitLevel(u)
		return (l and l > 0) and tostring(l) or "??", l == UnitLevel("player")
	end)
	if okL then
		f.level:SetText(txt)
		f.level:SetTextColor(unpack(same and C.dim or (C.warn or C.text)))
	else
		f.level:SetText("")
	end

	local ok, role = pcall(UnitGroupRolesAssigned, u)
	local okIcon, icon = pcall(function() return ROLE_ICON[role] end)
	icon = ok and okIcon and icon or nil
	f.role:SetShown(icon ~= nil)
	if icon then f.role:SetTexture(HUI:IconPath(icon)) end

	f.leader:SetShown(HUI:SafeBool(UnitIsGroupLeader, u))
	if f.port then
		f.portGray = nil -- (UpdateHealth lo repinta con el retrato nuevo)
	end
	self:UpdateHealth(f)
	self:UpdatePower(f)
end

function PF:UpdatePower(f)
	if self.test or not f.power:IsShown() then return end
	HUI:UpdatePowerBar(f.power, f.unit)
end

function PF:UpdateRange(f)
	if self.test then return end
	if f.unit == "player" or not UnitExists(f.unit) then
		f:SetAlpha(1)
		return
	end
	-- UnitInRange es secreto: se aplica directamente al alpha
	local inRange = UnitInRange(f.unit)
	if f.SetAlphaFromBoolean then
		f:SetAlphaFromBoolean(inRange, 1, OUT_OF_RANGE_ALPHA)
	end
end

function PF:UpdateAll()
	for _, f in ipairs(self.frames) do self:UpdateInfo(f) end
end

---------------------------------------------------------------------------
-- Modo desbloqueado: mostrar el contenedor aunque no estés en grupo
---------------------------------------------------------------------------
function PF:OnLockChanged(locked)
	if not self.container or InCombatLockdown() or self.test then return end
	if locked then
		RegisterStateDriver(self.container, "visibility", VISIBILITY)
	else
		UnregisterStateDriver(self.container, "visibility")
		self.container:Show()
	end
end

---------------------------------------------------------------------------
-- Modo de prueba: /hui test party
-- Muestra los 5 marcos con datos ficticios. Los botones seguros apuntan a
-- "player" mientras dura la prueba (clic = seleccionarte a ti).
---------------------------------------------------------------------------
local FAKE = {
	{ name = "MASAKARI", class = "WARRIOR", role = "TANK",    hp = 0.92, leader = true, level = 25 },
	{ name = "JOHNNY",   class = "PALADIN", role = "HEALER",  hp = 0.64, level = 25 },
	{ name = "DRYWALL",  class = "HUNTER",  role = "DAMAGER", hp = 0.35, far = true, level = 22 },
	{ name = "ELUNARA",  class = "PRIEST",  role = "DAMAGER", hp = 0, dead = true, level = 24 },
	{ name = "THRAX",    class = "MAGE",    role = "DAMAGER", hp = 0.80, offline = true, level = 25 },
}

function PF:SetTestMode(on)
	if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
	self.test = on
	local c = self.container
	if on then
		UnregisterStateDriver(c, "visibility")
		c:Show()
		for i, f in ipairs(self.frames) do
			local d = FAKE[i]
			if f.unit == "player" then UnregisterStateDriver(f, "visibility") else UnregisterUnitWatch(f) end
			f:SetAttribute("unit", "player")
			f:Show()
			f.name:SetText(d.name)
			f.level:SetText(d.level)
			f.level:SetTextColor(unpack(d.level == 25 and C.dim or (C.warn or C.text)))
			f.role:SetTexture(HUI:IconPath(ROLE_ICON[d.role]))
			f.role:Show()
			f.leader:SetShown(d.leader or false)
			f.hp:SetMinMaxValues(0, 1)
			f.hp:SetValue(d.hp)
			local pc = PowerBarColor[d.class == "WARRIOR" and "RAGE" or "MANA"]
			f.power:SetMinMaxValues(0, 1)
			f.power:SetValue(d.dead and 0 or (d.class == "WARRIOR" and 0.3 or 0.75))
			if pc then f.power:SetStatusBarColor(pc.r, pc.g, pc.b) end
			f.status:SetText(d.dead and "DEAD" or d.offline and "OFF" or "")
			local col = RAID_CLASS_COLORS[d.class]
			if d.dead or d.offline then f.hp:SetStatusBarColor(0.4, 0.4, 0.4)
			else f.hp:SetStatusBarColor(col.r, col.g, col.b) end
			f:SetAlpha(d.far and OUT_OF_RANGE_ALPHA or 1)
			PF.PaintPort(f, nil, d.class, d.dead or d.offline)
		end
		HUI:Print(L["Prueba de grupo ACTIVADA. Escribe /hui test party otra vez para salir."])
	else
		for _, f in ipairs(self.frames) do
			f:SetAttribute("unit", f.unit)
			f:SetAlpha(1)
			if f.unit == "player" then
				RegisterStateDriver(f, "visibility", "[group] show; hide")
			else
				RegisterUnitWatch(f)
			end
		end
		if HUI.db.locked then RegisterStateDriver(c, "visibility", VISIBILITY) end
		self:UpdateAll()
		HUI:Print(L["Prueba de grupo desactivada."])
	end
end

HUI:RegisterTest("party", function() PF:SetTestMode(not PF.test) end)

---------------------------------------------------------------------------
-- Diseño (HUB-1): aplicar a los marcos y a la vista previa del diseñador
---------------------------------------------------------------------------
function PF:ApplyDesign()
	if self.dpreview then self:PaintDesignPreview() end
	if not self.frames then return end
	if InCombatLockdown() then self.pendingSize = true return end
	self:ApplySize()
end

-- Un miembro de muestra (marco normal, no seguro) para el diseñador
function PF:CreateDesignPreview(parent)
	local W, H, HP, _, PW = Dims()
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(W, H)
	PF.Skin(f, W, H, HP, PW)
	f.dispel = GD:FakeDispel(f, 18)
	f.dispel:SetPoint("TOPLEFT", f, "TOPRIGHT", 4, -6)
	local d = FAKE[1]
	f.name:SetText(d.name)
	f.level:SetText(tostring((UnitLevel("player") or 1) + 1))
	f.level:SetTextColor(unpack(C.warn or C.text))
	f.role:SetTexture(HUI:IconPath(ROLE_ICON[d.role]))
	f.leader:Show()
	f.status:SetText("OFF")
	f.hp:SetMinMaxValues(0, 1)
	f.hp:SetValue(0.72)
	local col = RAID_CLASS_COLORS[d.class]
	f.hp:SetStatusBarColor(col.r, col.g, col.b)
	local pc = PowerBarColor and PowerBarColor.RAGE
	f.power:SetMinMaxValues(0, 1)
	f.power:SetValue(0.45)
	if pc then f.power:SetStatusBarColor(pc.r, pc.g, pc.b) end
	PF.PaintPort(f, nil, d.class)
	self.dpreview = f
	self:PaintDesignPreview()
	return f
end

function PF:PaintDesignPreview()
	local f = self.dpreview
	local W, H, HP, _, PW = Dims()
	f:SetSize(W, H)
	f.name:SetWidth(math.max(20, W - 64))
	if f.port then f.port:SetSize(H, H) end
	PlaceBars(f, H, HP, PW)
	GD:Apply(f, "party", true)
	HUI:ApplyFontScale(f, HUI.db.party and HUI.db.party.font or 1)
end

---------------------------------------------------------------------------
-- Arranque
---------------------------------------------------------------------------
local function HideBlizzard()
	for _, f in ipairs({ PartyFrame, CompactPartyFrame }) do
		if type(f) == "table" and f.SetParent then f:SetParent(hidden) end
	end
end

-- Aplicar el tamaño de HUB-1 (marcos seguros: solo fuera de combate)
function PF:ApplySize()
	if not self.container then return end
	if InCombatLockdown() then self.pendingSize = true return end
	self.pendingSize = false
	local W, H, HP, GAP, PW = Dims()
	for i, f in ipairs(self.frames) do
		f:SetSize(W, H)
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", self.container, "TOPLEFT", 0, -(i - 1) * (H + GAP))
		f.name:SetWidth(math.max(20, W - 64))
		if f.port then f.port:SetSize(H, H) end
		PlaceBars(f, H, HP, PW)
		GD:Apply(f, "party")
		if not self.test then self:UpdatePower(f) end
	end
	if self.dpreview then self:PaintDesignPreview() end
	self.container:SetSize(W, #UNITS * (H + GAP) - GAP)
	self:ApplyFonts()
end

-- LETRA GRUPO (HUB-1): solo texto, vale también en combate
function PF:ApplyFonts()
	if self.container then HUI:ApplyFontScale(self.container, HUI.db.party and HUI.db.party.font or 1) end
end

function PF:Build()
	local W, H, _, GAP = Dims()
	local c = CreateFrame("Frame", "HardwareUI_Party", UIParent)
	c:SetSize(W, #UNITS * (H + GAP) - GAP)
	c:SetFrameStrata("LOW")
	self.container = c

	self.frames, self.byUnit = {}, {}
	for i, u in ipairs(UNITS) do
		local f = CreateMember(c, u, i)
		self.frames[i] = f
		self.byUnit[u] = f
	end

	HUI:MakeMovable(c, "party", { "LEFT", "LEFT", 24, 80 },
		{ mouseOnlyUnlocked = true, label = "PF-1  ·  PARTY" })
	self:ApplyFonts()
	RegisterStateDriver(c, "visibility", VISIBILITY)

	local ev = CreateFrame("Frame")
	-- RegisterUnitEvent admite solo 2 unidades: eventos generales filtrados abajo
	HUI:SafeRegister(ev, "UNIT_HEAL_PREDICTION", "UNIT_ABSORB_AMOUNT_CHANGED", "UNIT_HEAL_ABSORB_AMOUNT_CHANGED")
	HUI:SafeRegister(ev, "UNIT_POWER_UPDATE", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER")
	HUI:SafeRegister(ev, "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_CONNECTION", "UNIT_FLAGS",
		"UNIT_NAME_UPDATE", "GROUP_ROSTER_UPDATE", "PLAYER_ROLES_ASSIGNED", "PARTY_LEADER_CHANGED",
		"PLAYER_ENTERING_WORLD", "UNIT_LEVEL", "PLAYER_LEVEL_UP", "PLAYER_REGEN_ENABLED", "UNIT_PORTRAIT_UPDATE")
	ev:SetScript("OnEvent", function(_, event, unit)
		if event:sub(1, 5) == "UNIT_" then
			local f = unit and PF.byUnit[unit]
			if not f then return end -- otra unidad (banda, placas...): ignorar
			if event == "UNIT_NAME_UPDATE" or event == "UNIT_LEVEL" or event == "UNIT_PORTRAIT_UPDATE" then PF:UpdateInfo(f)
			elseif event == "UNIT_POWER_UPDATE" or event == "UNIT_MAXPOWER" or event == "UNIT_DISPLAYPOWER" then PF:UpdatePower(f)
			else PF:UpdateHealth(f) end
		elseif event == "PLAYER_REGEN_ENABLED" then
			if PF.pendingSize then PF:ApplySize() end
		else
			PF:UpdateAll()
		end
	end)

	-- Alcance: 2 veces por segundo
	C_Timer.NewTicker(0.5, function()
		for _, f in ipairs(PF.frames) do PF:UpdateRange(f) end
	end)

	if HUI.db.party.hideBlizzard then HideBlizzard() end
	self:UpdateAll()
end

function PF:Enable()
	if InCombatLockdown() then
		local f = CreateFrame("Frame")
		f:RegisterEvent("PLAYER_REGEN_ENABLED")
		f:SetScript("OnEvent", function(self)
			self:UnregisterAllEvents()
			PF:Enable()
		end)
		return
	end
	self:Build()
end
