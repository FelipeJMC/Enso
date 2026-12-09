-- HardwareUI · DM-1 Medidor de daño propio (API C_DamageMeter de Blizzard)
--
--  ● DM-1  [DAMAGE ▾]  [CURRENT]                       [↺]
--  [ico] 1. BRINGCOOKIES        53.3M (77.6K)
--  [ico] 2. DENEIGH             42.4M (61.9K)
--  ...
--
-- Los datos los registra el propio juego (los mismos que su medidor). En
-- combate pueden ser SECRETOS: barras con SetValue y textos con
-- AbbreviateNumbers / SetFormattedText, que los aceptan. Nunca operamos con
-- ellos (por eso no hay porcentajes: requerirían dividir valores secretos).
--
-- Clic en el tipo = siguiente (clic derecho = anterior) · clic en la sesión =
-- actual/total · Mayús + clic en el botón de reinicio = reiniciar los datos.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local DMM = HUI:NewModule("Meter")

-- Medidas por defecto; HUB-1 > UTILITIES > DM-1 las cambia
-- (db.meter.width / rowH / rows / font / fontSize / barTex / icons)
local W, ROW_H, ROWS, HEAD = 340, 26, 8, 30
local MAX_ROWS = 25
DMM.DEF = { width = W, rowH = ROW_H, rows = ROWS, fontSize = 11 }
local function Cfg() return HUI.db.meter or {} end
local function Dim(k) local v = Cfg()[k] return v or DMM.DEF[k] end
local IsSecret = issecretvalue or function() return false end

-- Valor o respaldo SIN evaluar la verdad del valor (un secreto daría error con "or")
local function V(v, fallback)
	if IsSecret(v) or v ~= nil then return v end
	return fallback
end

local TYPES = {
	{ "DamageDone", "DAMAGE" }, { "Dps", "DPS" }, { "HealingDone", "HEALING" }, { "Hps", "HPS" },
	{ "Absorbs", "ABSORBS" }, { "DamageTaken", "DMG TAKEN" }, { "Interrupts", "INTERRUPTS" },
	{ "Dispels", "DISPELS" }, { "Deaths", "DEATHS" },
}

local hidden = CreateFrame("Frame")
hidden:Hide()

---------------------------------------------------------------------------
-- Piezas
---------------------------------------------------------------------------
-- (las flechas/símbolos Unicode no existen en nuestras fuentes: iconos TGA)
local function Key(parent, w, text, icon)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(w, 18)
	HUI:CreateBackground(b, C.bgHi)
	HUI:CreateBorder(b)
	b.text = HUI:CreateText(b, 9, C.text, true)
	b.text:SetText(text or "")
	if icon then
		b.icon = HUI:CreateIcon(b, icon, 10, C.text, "OVERLAY")
		if text then
			b.icon:SetPoint("RIGHT", -4, 0)
			b.text:SetPoint("CENTER", -5, 0)
		else
			b.icon:SetPoint("CENTER")
		end
	else
		b.text:SetPoint("CENTER")
	end
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	return b
end

local function CreateRow(parent, i)
	local r = CreateFrame("Frame", nil, parent)
	r.icon = r:CreateTexture(nil, "ARTWORK")
	r.icon:SetPoint("LEFT")
	r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	r.bar = CreateFrame("StatusBar", nil, r)
	r.bar:SetPoint("BOTTOMRIGHT")
	local bg = r.bar:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetTexture(M.white)
	bg:SetVertexColor(unpack(C.bgHi))
	-- textura de STYLE (y cápsula en ALEGRE); ApplyLook pone la propia
	HUI:UseBarTex(r.bar)
	r.name = HUI:CreateText(r.bar, 11, C.text, true)
	r.name:SetPoint("LEFT", 5, 0)
	r.name:SetJustifyH("LEFT")
	r.name:SetWordWrap(false)
	r.value = HUI:CreateText(r.bar, 11, C.text, true)
	r.value:SetPoint("RIGHT", -5, 0)
	r:Hide()
	DMM:LayoutRow(r, i)
	return r
end

-- Medidas, letra y textura de una fila (HUB-1 > UTILITIES > DM-1)
function DMM:LayoutRow(r, i)
	local w, rh = Dim("width"), Dim("rowH")
	local icons = Cfg().icons ~= false
	r:SetSize(w - 12, rh - 2)
	r:ClearAllPoints()
	r:SetPoint("TOPLEFT", 6, -(HEAD + (i - 1) * rh))
	r.icon:SetSize(rh - 2, rh - 2)
	r.icon:SetShown(icons)
	r.bar:ClearAllPoints()
	if icons then r.bar:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 2, 0)
	else r.bar:SetPoint("TOPLEFT", r, "TOPLEFT", 0, 0) end
	r.bar:SetPoint("BOTTOMRIGHT")
	-- Textura: la propia (huiTexOwn: STYLE no la cambia) o la de STYLE
	local key = Cfg().barTex
	local file = key and HUI:BarTexFile(key)
	r.bar.huiTexOwn = file
	local t = r.bar:GetStatusBarTexture()
	if t then t:SetTexture(file or HUI:BarTex()) else r.bar:SetStatusBarTexture(file or HUI:BarTex()) end
	-- Letra: la propia (la letra en vivo de STYLE no la toca) o la de la UI
	local F = Cfg().font and HUI:FontByKey(Cfg().font)
	local size = HUI:FS(Dim("fontSize"))
	for _, fs in ipairs({ r.name, r.value }) do
		fs:SetFont(F and F.bold or M.fontBold, size, "")
		fs.huiTac = F and true or nil
	end
	r.name:SetWidth(math.max(40, w - 12 - (icons and rh or 0) - 10 - math.floor(size * 9)))
end

function DMM:ApplyLook()
	local f = self.frame
	if not f then return end
	f:SetWidth(Dim("width"))
	local n = math.max(3, math.min(MAX_ROWS, Dim("rows")))
	for i = #self.rows + 1, n do self.rows[i] = CreateRow(f, i) end
	for i, r in ipairs(self.rows) do
		self:LayoutRow(r, i)
		if i > n then r:Hide() end
	end
	if self.previewOn then self:PaintPreview() else self:Refresh() end
end

-- Muestra con datos de ejemplo para ajustar el tamaño (HUB-1: VER PRUEBA)
local FAKE = { { "WARRIOR", "Masakari", 9.8e6, 41.2e3 }, { "MAGE", "Johnny", 8.1e6, 35.0e3 },
	{ "HUNTER", "Drywall", 7.4e6, 31.9e3 }, { "PRIEST", "Thrax", 5.2e6, 22.4e3 }, { "ROGUE", "Vamph", 4.6e6, 19.8e3 },
	{ "PALADIN", "Midas", 3.9e6, 16.7e3 }, { "DRUID", "Cassius", 2.7e6, 11.6e3 }, { "SHAMAN", "Ze", 1.9e6, 8.2e3 } }
function DMM:PaintPreview()
	local n = math.max(3, math.min(MAX_ROWS, Dim("rows")))
	for i, r in ipairs(self.rows) do
		local d = FAKE[(i - 1) % #FAKE + 1]
		if i <= n then
			pcall(r.icon.SetAtlas, r.icon, "classicon-" .. d[1]:lower())
			r.bar:SetMinMaxValues(0, FAKE[1][3])
			r.bar:SetValue(d[3] * (1 - math.floor((i - 1) / #FAKE) * 0.5))
			local c = RAID_CLASS_COLORS[d[1]]
			r.bar:SetStatusBarColor(c.r, c.g, c.b, 0.6)
			r.name:SetFormattedText("%d. %s", i, d[2])
			r.value:SetFormattedText("%s (%s)", AbbreviateNumbers(d[3]), AbbreviateNumbers(d[4]))
			r:Show()
		else
			r:Hide()
		end
	end
	self.empty:Hide()
	self.frame:SetHeight(HEAD + n * Dim("rowH") + 8)
end
function DMM:TogglePreview()
	if not self.frame then return end
	self.previewOn = not self.previewOn
	if self.previewOn then self.frame:Show() self:PaintPreview() else self:Refresh() end
	return self.previewOn
end

---------------------------------------------------------------------------
-- Datos
---------------------------------------------------------------------------
function DMM:Refresh()
	if self.previewOn or not self.frame:IsVisible() then return end
	local db = HUI.db.meter
	local typeKey = TYPES[db.typeIndex or 1][1]
	local meterType = Enum.DamageMeterType and Enum.DamageMeterType[typeKey]
	local sessionType = Enum.DamageMeterSessionType and
		(db.overall and Enum.DamageMeterSessionType.Overall or Enum.DamageMeterSessionType.Current)

	local session
	if meterType and sessionType then
		local ok, s = pcall(C_DamageMeter.GetCombatSessionFromType, sessionType, meterType)
		if ok then session = s end
	end
	local sources = (session and session.combatSources) or {}
	local max = session and session.maxAmount
	local shown = 0
	local limit = math.max(3, math.min(MAX_ROWS, Dim("rows")))
	for i, r in ipairs(self.rows) do
		local src = i <= limit and sources[i]
		if src then
			shown = shown + 1
			-- Forever no tiene especializaciones: icono de clase como respaldo
			if IsSecret(src.specIconID) or (src.specIconID and src.specIconID ~= 0) then
				r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				r.icon:SetTexture(src.specIconID)
			elseif not pcall(function() r.icon:SetAtlas("classicon-" .. src.classFilename:lower()) end) then
				r.icon:SetTexture(134400)
			end
			if IsSecret(max) or max ~= nil then r.bar:SetMinMaxValues(0, max) end
			r.bar:SetValue(V(src.totalAmount, 0))
			-- Color de clase (si el dato no es secreto)
			local ok, c = pcall(function() return RAID_CLASS_COLORS[src.classFilename] end)
			if ok and c then r.bar:SetStatusBarColor(c.r, c.g, c.b, 0.6) else r.bar:SetStatusBarColor(0.5, 0.5, 0.5, 0.6) end
			r.name:SetFormattedText("%d. %s", i, V(src.name, "?"))
			local okV = pcall(function()
				r.value:SetFormattedText("%s (%s)", AbbreviateNumbers(V(src.totalAmount, 0)),
					AbbreviateNumbers(V(src.amountPerSecond, 0)))
			end)
			if not okV then pcall(function() r.value:SetText(AbbreviateNumbers(V(src.totalAmount, 0))) end) end
			r:Show()
		else
			r:Hide()
		end
	end
	self.empty:SetShown(shown == 0)
	self.frame:SetHeight(HEAD + math.max(1, shown) * Dim("rowH") + 8)
end

function DMM:UpdateHeader()
	local db = HUI.db.meter
	self.typeKey.text:SetText(TYPES[db.typeIndex or 1][2])
	self.sessionKey.text:SetText(db.overall and "OVERALL" or "CURRENT")
end

---------------------------------------------------------------------------
-- Construcción
---------------------------------------------------------------------------
function DMM:Enable()
	HUI.db.meter = HUI.db.meter or { typeIndex = 1, overall = false, replaceBlizzard = true }
	local db = HUI.db.meter
	if not C_DamageMeter then return end
	-- Solo los tipos que existen en este cliente (Forever tiene menos)
	if Enum.DamageMeterType then
		for i = #TYPES, 1, -1 do
			if Enum.DamageMeterType[TYPES[i][1]] == nil then table.remove(TYPES, i) end
		end
	end
	if (db.typeIndex or 1) > #TYPES then db.typeIndex = 1 end

	local f = HUI:CreatePanel("HardwareUI_Meter", UIParent, { width = Dim("width"), height = HEAD + Dim("rowH") + 8 })
	f:SetFrameStrata("LOW")
	self.frame = f

	local led = HUI:CreateLED(f)
	led:SetPoint("TOPLEFT", 8, -11)
	local code = HUI:CreateText(f, 10, C.text, true)
	code:SetPoint("LEFT", led, "RIGHT", 5, 0)
	code:SetText("DM-1")

	self.typeKey = Key(f, 110, "", "chevron_down")
	self.typeKey:SetPoint("LEFT", code, "RIGHT", 8, 0)
	self.typeKey:SetScript("OnClick", function(_, button)
		local n = #TYPES
		db.typeIndex = ((db.typeIndex or 1) - 1 + (button == "RightButton" and -1 or 1)) % n + 1
		HUI:Sound("click")
		DMM:UpdateHeader()
		DMM:Refresh()
	end)
	self.sessionKey = Key(f, 76)
	self.sessionKey:SetPoint("LEFT", self.typeKey, "RIGHT", 4, 0)
	self.sessionKey:SetScript("OnClick", function()
		db.overall = not db.overall
		HUI:Sound("click")
		DMM:UpdateHeader()
		DMM:Refresh()
	end)
	local reset = Key(f, 20, nil, "rotate_ccw")
	reset:SetPoint("TOPRIGHT", -6, -7)
	reset:SetScript("OnClick", function()
		if IsShiftKeyDown() then
			pcall(C_DamageMeter.ResetAllCombatSessions)
			HUI:Print(L["Medidor reiniciado."])
		else
			HUI:Print(L["Mayús + clic para reiniciar el medidor."])
		end
	end)

	self.rows = {}
	for i = 1, math.max(3, math.min(MAX_ROWS, Dim("rows"))) do self.rows[i] = CreateRow(f, i) end
	self.empty = HUI:CreateText(f, 8, C.dim)
	self.empty:SetPoint("TOPLEFT", 10, -(HEAD + 4))
	local ok, available, reason = pcall(C_DamageMeter.IsDamageMeterAvailable)
	self.empty:SetText((ok and available == false) and (L["NO DISPONIBLE: "] .. tostring(reason or "")):upper()
		or L["SIN DATOS TODAVÍA"])

	HUI:MakeMovable(f, "meter", { "BOTTOMRIGHT", "BOTTOMRIGHT", -8, 180 }, { label = "DM-1  ·  DAMAGE METER" })
	RegisterStateDriver(f, "visibility", "[petbattle] hide; show")

	-- Nuestra ventana sustituye a la de Blizzard (los datos siguen registrándose)
	-- (si el medidor de Blizzard aún no ha cargado, se oculta al cargar)
	local function HideBlizzard()
		if db.replaceBlizzard ~= false and DamageMeter and DamageMeter:GetParent() ~= hidden then
			if InCombatLockdown() then return end
			DamageMeter:SetParent(hidden)
		end
	end
	HideBlizzard()

	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "DAMAGE_METER_COMBAT_SESSION_UPDATED", "DAMAGE_METER_CURRENT_SESSION_UPDATED",
		"DAMAGE_METER_RESET", "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE", "ADDON_LOADED", "PLAYER_REGEN_ENABLED")
	ev:SetScript("OnEvent", function(_, event)
		if event == "ADDON_LOADED" or event == "PLAYER_REGEN_ENABLED" or event == "PLAYER_ENTERING_WORLD" then
			HideBlizzard()
			if event ~= "PLAYER_ENTERING_WORLD" then return end
		end
		if not DMM.queued then
			DMM.queued = true
			C_Timer.After(0.2, function() DMM.queued = false DMM:Refresh() end)
		end
	end)
	C_Timer.NewTicker(1, function() if InCombatLockdown() then DMM:Refresh() end end)

	self:UpdateHeader()
	self:Refresh()
end
