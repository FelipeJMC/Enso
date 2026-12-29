-- Enso · Análisis de las barras de la persona y plan para no quitarle ninguna.
--
-- Lee las barras de Blizzard mientras siguen siendo suyas (Enso en espera,
-- Before.lua): cuántos hechizos hay en cada una, si está encendida y, si se ve,
-- dónde y de qué tamaño. Con eso el instalador propone y Arrange.lua coloca.
--
--   Census = { other = nombre de otro addon de barras activo,
--     bars = { [1..8] = { on, spells, last (último botón con hechizo), icons, rows,
--       orient = "H" | "V", rect = { cx, cy, btn } } },   -- fracciones de la pantalla
--     cdm = { on, ess, uti, buff } }                      -- iconos por fila
--   Plan (db.barPlan) = { mode = "ENSO" | "SAME", on = { [n] = true },
--     bars = { barN = ajustes de AB:FreeCfg }, rects = { barN = { cx, cy, btn } },
--     toggles = { [2..8] = bool } }
local _, ns = ...
local HUI = ns.HUI
local L = ns.L

local BC = {}
ns.BarCensus = BC

-- primer espacio de acción de cada barra
BC.SLOTS = { 1, 61, 49, 25, 37, 145, 157, 169 }
-- otros addons de barras: las de Blizzard no se ven, así que no hay sitios
BC.OTHERS = { "Bartender4", "Dominos", "ElvUI", "EllesmereUI" }

local FRAMES = { "MainActionBar", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarRight", "MultiBarLeft",
	"MultiBar5", "MultiBar6", "MultiBar7" }
local BUTTONS = { "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton", "MultiBarRightButton",
	"MultiBarLeftButton", "MultiBar5Button", "MultiBar6Button", "MultiBar7Button" }

-- número normal (ni secreto ni otra cosa), o nil
local function Num(v)
	if issecretvalue and issecretvalue(v) then return nil end
	return type(v) == "number" and v or nil
end

-- Centro y tamaño de botón, en fracciones de la pantalla. Se miden los botones
-- (el marco de la barra 1 lleva adornos a los lados)
local function RectOf(n, icons)
	local sw = UIParent:GetWidth() * UIParent:GetEffectiveScale()
	local sh = UIParent:GetHeight() * UIParent:GetEffectiveScale()
	local l, b, r, t, size
	for i = 1, icons do
		local btn = _G[BUTTONS[n] .. i]
		local x, y = btn and Num(btn:GetLeft()), btn and Num(btn:GetBottom())
		if x and y then
			local s = btn:GetEffectiveScale()
			local w, h = btn:GetWidth() * s, btn:GetHeight() * s
			x, y, size = x * s, y * s, size or w
			l, b = math.min(l or x, x), math.min(b or y, y)
			r, t = math.max(r or x + w, x + w), math.max(t or y + h, y + h)
		end
	end
	if l and size > 1 and sw > 0 and sh > 0 then
		return { cx = (l + r) / 2 / sw, cy = (b + t) / 2 / sh, btn = size / sh }
	end
end

local function ReadCooldowns()
	if HUI.IS_FOREVER then return end
	local get = (C_CVar and C_CVar.GetCVar) or GetCVar
	local ok, on = pcall(get, "cooldownViewerEnabled")
	if not ok or on == nil then return end
	local limit = Enum and Enum.EditModeCooldownViewerSetting and Enum.EditModeCooldownViewerSetting.IconLimit
	local function PerRow(name)
		local f = _G[name]
		if not (limit and f and f.GetSettingValue) then return end
		local okV, v = pcall(f.GetSettingValue, f, limit)
		v = okV and Num(v)
		return v and v >= 1 and math.min(20, v) or nil
	end
	return { on = on == "1", ess = PerRow("EssentialCooldownViewer"), uti = PerRow("UtilityCooldownViewer"),
		buff = PerRow("BuffIconCooldownViewer") }
end

function BC.Read()
	local c = { bars = {}, cdm = ReadCooldowns() }
	local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
	for _, name in ipairs(BC.OTHERS) do
		if not c.other and loaded and loaded(name) then c.other = name end
	end
	local toggles = GetActionBarToggles and { GetActionBarToggles() } or {}
	for n = 1, 8 do
		local b = { on = n == 1 or toggles[n - 1] == true, spells = 0, last = 0, icons = 12, rows = 1, orient = "H" }
		for i = 1, 12 do
			if HasAction(BC.SLOTS[n] + i - 1) then b.spells, b.last = b.spells + 1, i end
		end
		local f = _G[FRAMES[n]] or n == 1 and _G.MainMenuBar
		if f and not c.other and f:IsVisible() then
			b.icons = math.max(1, math.min(12, Num(f.numButtonsShowable) or 12))
			b.rows = math.max(1, Num(f.numRows) or 1)
			if f.isHorizontal == false then b.orient = "V" end
			b.rect = RectOf(n, b.icons)
		end
		c.bars[n] = b
	end
	return c
end

-- Con otro addon no se sabe cuáles ve: basta con que tengan hechizos
function BC.InUse(census, n)
	local b = census.bars[n]
	return n == 1 or b.spells > 0 and (b.on or census.other ~= nil)
end

---------------------------------------------------------------------------
-- Elegir
---------------------------------------------------------------------------
local function CopySet(on)
	local t = { [1] = true }
	for n = 2, 8 do if on[n] then t[n] = true end end
	return t
end

BC.Copy = CopySet

function BC.Default(census)
	local on = {}
	for n = 1, 8 do if BC.InUse(census, n) then on[n] = true end end
	return CopySet(on)
end
function BC.Add(on)
	local t = CopySet(on)
	for n = 2, 8 do if not t[n] then t[n] = true break end end
	return t
end
function BC.Remove(on)
	local t = CopySet(on)
	for n = 8, 2, -1 do if t[n] then t[n] = nil break end end
	return t
end
function BC.Count(on)
	local k = 0
	for n = 1, 8 do if on[n] then k = k + 1 end end
	return k
end

-- Las que usaba y dejarían de verse
function BC.Lost(census, on)
	local out = {}
	for n = 2, 8 do
		if not on[n] and BC.InUse(census, n) then out[#out + 1] = { n = n, spells = census.bars[n].spells } end
	end
	return out
end

-- Fila de 12 (1, 2, 3 y 8) o bloque de 6 × 2 (4 a 7)
local LINES = { 1, 1, 1, 2, 2, 2, 2, 1 }

function BC.Plan(census, on, mode)
	local p = { mode = "ENSO", on = CopySet(on), bars = {}, rects = {}, toggles = {} }
	if mode == "SAME" then
		for n = 1, 8 do if p.on[n] and census.bars[n].rect then p.mode = "SAME" end end
	end
	for n = 1, 8 do
		local b, key = census.bars[n], "bar" .. n
		local marked = p.on[n] == true
		local cfg = { size = 35, gap = 1, orient = "H", lines = LINES[n], buttons = 12,
			shown = marked or b.spells == 0,   -- con hechizos y sin marcar: la quitó la persona
			hideEmpty = not marked }           -- vacía: preparada, aparece sola si se usa
		if b.spells > 0 then cfg.buttons = math.max(b.icons, b.last) end
		if p.mode == "SAME" and b.rect then
			cfg.orient, cfg.lines = b.orient, math.min(cfg.buttons, b.rows)
			p.rects[key] = { cx = b.rect.cx, cy = b.rect.cy, btn = b.rect.btn }
		end
		p.bars[key] = cfg
		if n > 1 then p.toggles[n] = marked or b.on end
	end
	return p
end

-- «barra 6 (4 hechizos), barra 7 (2 hechizos)»
function BC.Names(list)
	local t = {}
	for i, b in ipairs(list) do t[i] = L["barra %d (%d hechizos)"]:format(b.n, b.spells) end
	return table.concat(t, ", ")
end

---------------------------------------------------------------------------
-- Otro personaje de la cuenta: el plan se hizo con las barras de quien instaló
---------------------------------------------------------------------------
local function List(list)
	local t = {}
	for i, n in ipairs(list) do t[i] = L["barra %d"]:format(n) end
	return table.concat(t, ", ")
end

-- La primera vez que entra: aparecen las que usa y no estaban (salvo las que se
-- ocultaron a mano) y se ofrece encender las que tenga apagadas en Blizzard
function BC.CheckCharacter()
	local db, char, ab = HUI.db, HUI.char, HUI.modules.ActionBars
	local plan = db.barPlan
	if not plan or char.barsSeen or db.installPending or HUI:Waiting() or not (ab and ab.FreeCfg) or InCombatLockdown() then return end
	char.barsSeen = true
	local census, added, off = BC.Read(), {}, {}
	for n = 2, 8 do
		local b, key = census.bars[n], "bar" .. n
		local cfg = ab:FreeCfg(key)
		if not plan.on[n] and b.on and b.spells > 0 and cfg.shown ~= false then
			added[#added + 1] = n
			plan.on[n], plan.toggles[n] = true, true
			cfg.hideEmpty = false
			if plan.bars[key] then plan.bars[key].hideEmpty = false end
		end
		if plan.on[n] and cfg.shown ~= false and not b.on then off[#off + 1] = n end
	end
	if #added > 0 then
		ab:ApplyFree()
		-- el otro diseño (DPS / Sanador) y, al final, el que está puesto, que es
		-- el que se puede deshacer
		local mine = HUI.layoutName
		for _, name in pairs(HUI.LAYOUT_FOR_ROLE) do
			if name ~= mine then
				HUI:SetLayout(name, true)
				HUI:PlaceBars(plan)
			end
		end
		HUI:SetLayout(mine, true)
		local all = {}
		for _, f in pairs(HUI.movables) do all[#all + 1] = f end
		HUI:CaptureUndoBatch(all)
		HUI:PlaceBars(plan)
		HUI:Print(L["Este personaje usa más barras: se añadieron %s. Ctrl+Z en el modo mover lo deshace."]:format(List(added)))
	end
	if #off > 0 and SetActionBarToggles then
		BC.offPlan = plan
		StaticPopup_Show("ENSO_BARS_OFF", List(off))
	end
end

StaticPopupDialogs.ENSO_BARS_OFF = {
	text = L["|cff3fd0e0Enso|r\n\nEste personaje tiene apagadas barras que Enso muestra: %s. ¿Encenderlas? Se recarga la interfaz."],
	button1 = L["ENCENDER"], button2 = L["AHORA NO"],
	OnAccept = function()
		if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
		if not HUI.modules.Installer.TurnOnBars(BC.offPlan) then
			return HUI:Print(L["Barras: el juego no dejó cambiarlas. Enciéndelas en Opciones › Barras de acción."])
		end
		HUI:Reload()
	end,
	timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

do
	local f = CreateFrame("Frame")
	f:RegisterEvent("PLAYER_ENTERING_WORLD")
	f:SetScript("OnEvent", function(self)
		self:UnregisterAllEvents()
		if not HUI.db.barPlan then return end
		C_Timer.After(6, function()
			if not InCombatLockdown() then return BC.CheckCharacter() end
			self:RegisterEvent("PLAYER_REGEN_ENABLED")
			self:SetScript("OnEvent", function(s)
				s:UnregisterAllEvents()
				BC.CheckCharacter()
			end)
		end)
	end)
end
