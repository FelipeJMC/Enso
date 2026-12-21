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

-- Número corto. AbbreviateNumbers a secas deja bajo 1000 todos los decimales
-- («12.777777777778»). Con cortes propios (los acepta también con valores
-- SECRETOS, que no se pueden redondear a mano): valor = piso(v / sig) / frac
--   ≥ 1000 millones → «1.2B» · ≥ 1 millón → «53.3M» · ≥ 1000 → «77.6K»
--   menos → hasta 2 decimales («12.77», «230»)
local ABBR = { breakpointData = {
	{ breakpoint = 1e9, abbreviation = "B", significandDivisor = 1e8, fractionDivisor = 10, abbreviationIsGlobal = false },
	{ breakpoint = 1e6, abbreviation = "M", significandDivisor = 1e5, fractionDivisor = 10, abbreviationIsGlobal = false },
	{ breakpoint = 1e3, abbreviation = "K", significandDivisor = 100, fractionDivisor = 10, abbreviationIsGlobal = false },
	{ breakpoint = 0, abbreviation = "", significandDivisor = 0.01, fractionDivisor = 100, abbreviationIsGlobal = false },
} }
local function Num(v)
	local ok, txt = pcall(AbbreviateNumbers, v, ABBR)
	if ok and (IsSecret(txt) or txt ~= nil) then return txt end -- (sin comparar un secreto)
	if IsSecret(v) then return AbbreviateNumbers(v) end
	v = tonumber(v) or 0
	if v < 1000 then return (string.format("%.2f", v):gsub("%.?0+$", "")) end
	return AbbreviateNumbers(v)
end

-- ALEGRE (2026-12-10): colores de las teclas y relleno más vivo
local AL_VIOLET = { 0.56, 0.45, 0.96 }
local AL_BLUE = { 0.30, 0.64, 0.95 }
local function BarAlpha() return (HUI.isAlegre and 0.95) or (HUI.isMinimal and 0.85) or 0.6 end
local KEEP = { DPS = true, HPS = true }
local function Cap(t)
	if not HUI.isAlegre or not t or KEEP[t] then return t end
	return t:sub(1, 1) .. t:sub(2):lower()
end
local function AlegreKey(b, col)
	if not HUI.isAlegre then return end
	for _, l in ipairs(b.huiBorder or {}) do l:SetAlpha(0) end
	if b.huiBg and col then b.huiBg:SetVertexColor(col[1] * 0.85, col[2] * 0.85, col[3] * 0.85, 1) end
	b:SetHeight(20)
	b.text:SetTextColor(1, 1, 1, 1)
	b.text:SetShadowColor(0, 0, 0, 0.45)
	b.text:SetShadowOffset(0, -1)
	b.text:SetFont(M.fontBold, HUI:FS(10), "")
	if b.icon then b.icon:SetVertexColor(1, 1, 1, 1) end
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
	-- el puesto aparte: el nombre puede ser un valor secreto (Midnight /
	-- Forever en combate) y con SetFormattedText quedaba en blanco; SetText
	-- sí lo muestra
	r.rank = HUI:CreateText(r.bar, 11, C.text, true)
	r.rank:SetPoint("LEFT", 5, 0)
	r.name = HUI:CreateText(r.bar, 11, C.text, true)
	r.name:SetPoint("LEFT", r.rank, "RIGHT", 3, 0)
	r.name:SetJustifyH("LEFT")
	r.name:SetWordWrap(false)
	r.value = HUI:CreateText(r.bar, 11, C.text, true)
	r.value:SetPoint("RIGHT", -5, 0)
	if HUI.isAlegre then
		-- icono redondo y carril oscuro bajo el color de clase
		local mk = r:CreateMaskTexture()
		mk:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		mk:SetAllPoints(r.icon)
		r.icon:AddMaskTexture(mk)
		bg:SetVertexColor(0, 0, 0, 0.55)
	end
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
	for _, fs in ipairs({ r.rank, r.name, r.value }) do
		fs:SetFont(F and F.bold or M.fontBold, size, (HUI.isAlegre or HUI.isMinimal) and "OUTLINE" or "")
		fs.huiTac = F and true or nil
	end
	r.name:SetWidth(math.max(40, w - 12 - (icons and rh or 0) - 10 - math.floor(size * 9) - math.floor(size * 1.6)))
end

-- DOS VENTANAS (2026-12-19): DM-1 (daño) y DM-2 (sanación, al lado). Cada
-- una recuerda su tipo y su sesión; medidas, letra y textura son comunes.
-- db.meter (ventana 1: typeIndex, overall) · db.meter.w2 (ventana 2) ·
-- db.meter.second = false apaga la segunda.
DMM.wins = {}
local function Wins() return DMM.wins end
local function TypeIndexOf(key)
	for i, t in ipairs(TYPES) do if t[1] == key then return i end end
	return 1
end

function DMM:ApplyLook()
	for _, w in ipairs(Wins()) do self:ApplyLookWin(w) end
end
function DMM:ApplyLookWin(w)
	local f = w.frame
	f:SetWidth(Dim("width"))
	local n = math.max(3, math.min(MAX_ROWS, Dim("rows")))
	for i = #w.rows + 1, n do w.rows[i] = CreateRow(f, i) end
	for i, r in ipairs(w.rows) do
		self:LayoutRow(r, i)
		if i > n then r:Hide() end
	end
	if self.previewOn then self:PaintPreview(w) else self:RefreshWin(w) end
end

-- Muestra con datos de ejemplo para ajustar el tamaño (HUB-1: VER PRUEBA)
local FAKE = { { "WARRIOR", "Masakari", 9.8e6, 41.2e3 }, { "MAGE", "Johnny", 8.1e6, 35.0e3 },
	{ "HUNTER", "Drywall", 7.4e6, 31.9e3 }, { "PRIEST", "Thrax", 5.2e6, 22.4e3 }, { "ROGUE", "Vamph", 4.6e6, 19.8e3 },
	{ "PALADIN", "Midas", 3.9e6, 16.7e3 }, { "DRUID", "Cassius", 2.7e6, 11.6e3 }, { "SHAMAN", "Ze", 1.9e6, 8.2e3 } }
function DMM:PaintPreview(w)
	if not w then
		for _, x in ipairs(Wins()) do self:PaintPreview(x) end
		return
	end
	local n = math.max(3, math.min(MAX_ROWS, Dim("rows")))
	for i, r in ipairs(w.rows) do
		local d = FAKE[(i - 1) % #FAKE + 1]
		if i <= n then
			if not HUI:CustomClassIcon(r.icon, d[1]) then pcall(r.icon.SetAtlas, r.icon, "classicon-" .. d[1]:lower()) end
			r.bar:SetMinMaxValues(0, FAKE[1][3])
			r.bar:SetValue(d[3] * (1 - math.floor((i - 1) / #FAKE) * 0.5))
			local c = RAID_CLASS_COLORS[d[1]]
			r.bar:SetStatusBarColor(c.r, c.g, c.b, BarAlpha())
			r.rank:SetText(i .. ".")
			r.name:SetText(d[2])
			r.value:SetFormattedText("%s (%s)", Num(d[3]), Num(d[4]))
			r:Show()
		else
			r:Hide()
		end
	end
	w.empty:Hide()
	w.frame:SetHeight(HEAD + n * Dim("rowH") + 8)
end
function DMM:TogglePreview()
	if not self.frame then return end
	self.previewOn = not self.previewOn
	for _, w in ipairs(Wins()) do
		if self.previewOn then
			if w.on then w.frame:Show() end
			self:PaintPreview(w)
		else
			self:RefreshWin(w)
		end
	end
	return self.previewOn
end

---------------------------------------------------------------------------
-- Datos
---------------------------------------------------------------------------
function DMM:Refresh()
	for _, w in ipairs(Wins()) do self:RefreshWin(w) end
end

function DMM:RefreshWin(w)
	if self.previewOn or not w.frame:IsVisible() then return end
	local st = w.state
	local typeKey = TYPES[st.typeIndex or 1][1]
	local meterType = Enum.DamageMeterType and Enum.DamageMeterType[typeKey]
	local sessionType = Enum.DamageMeterSessionType and
		(st.overall and Enum.DamageMeterSessionType.Overall or Enum.DamageMeterSessionType.Current)

	local session
	if meterType and sessionType then
		local ok, s = pcall(C_DamageMeter.GetCombatSessionFromType, sessionType, meterType)
		if ok then session = s end
	end
	local sources = (session and session.combatSources) or {}
	local max = session and session.maxAmount
	local shown = 0
	local limit = math.max(3, math.min(MAX_ROWS, Dim("rows")))
	for i, r in ipairs(w.rows) do
		local src = i <= limit and sources[i]
		if src then
			shown = shown + 1
			-- Forever no tiene especializaciones: icono de clase como respaldo.
			-- Con un paquete de clase elegido en HUB-1 > STYLE, manda ese.
			local pk = HUI:IconPack()
			if pk.kind == "class" and pk.id ~= "BLIZZARD" and not IsSecret(src.classFilename)
				and HUI:CustomClassIcon(r.icon, src.classFilename) then
				-- icono del paquete
			elseif IsSecret(src.specIconID) or (src.specIconID and src.specIconID ~= 0) then
				r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
				r.icon:SetTexture(src.specIconID)
			elseif not pcall(function() r.icon:SetAtlas("classicon-" .. src.classFilename:lower()) end) then
				r.icon:SetTexture(134400)
			end
			if IsSecret(max) or max ~= nil then r.bar:SetMinMaxValues(0, max) end
			r.bar:SetValue(V(src.totalAmount, 0))
			-- Color de clase (si el dato no es secreto)
			local ok, c = pcall(function() return RAID_CLASS_COLORS[src.classFilename] end)
			local a = BarAlpha()
			if ok and c then r.bar:SetStatusBarColor(c.r, c.g, c.b, a) else r.bar:SetStatusBarColor(0.5, 0.5, 0.5, a) end
			r.rank:SetText(i .. ".")
			r.name:SetText(V(src.name, "?"))
			local okV = pcall(function()
				r.value:SetFormattedText("%s (%s)", Num(V(src.totalAmount, 0)), Num(V(src.amountPerSecond, 0)))
			end)
			if not okV then pcall(function() r.value:SetText(Num(V(src.totalAmount, 0))) end) end
			r:Show()
		else
			r:Hide()
		end
	end
	w.empty:SetShown(shown == 0)
	w.frame:SetHeight(HEAD + math.max(1, shown) * Dim("rowH") + 8)
end

function DMM:UpdateHeader(w)
	if not w then
		for _, x in ipairs(Wins()) do self:UpdateHeader(x) end
		return
	end
	local st = w.state
	w.typeKey.text:SetText(Cap(TYPES[st.typeIndex or 1][2]))
	w.sessionKey.text:SetText(Cap(st.overall and "OVERALL" or "CURRENT"))
end

---------------------------------------------------------------------------
-- Construcción de una ventana
---------------------------------------------------------------------------
function DMM:BuildWindow(idx, state)
	local gname = idx == 1 and "HardwareUI_Meter" or ("HardwareUI_Meter" .. idx)
	local codeKey = idx == 1 and "DM-1" or "DM-2"
	local f = HUI:CreatePanel(gname, UIParent, { width = Dim("width"), height = HEAD + Dim("rowH") + 8 })
	f:SetFrameStrata("LOW")
	local w = { frame = f, state = state, idx = idx, on = true }

	local code
	if HUI.noCodes then
		-- ALEGRE: etiqueta de color «[⚡ Meter]» dentro de la cabecera
		-- (ESTELAR: su pestaña, también dentro: a su lado va el selector)
		code = HUI:StyleTag(f, codeKey, idx == 1 and "Damage" or "Healing")
		code:ClearAllPoints()
		if HUI.isEstelar then
			code:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 14, -1)
		else
			code:SetPoint("TOPLEFT", 6, -4)
		end
	else
		local led = HUI:CreateLED(f)
		led:SetPoint("TOPLEFT", 8, -11)
		code = HUI:CreateText(f, 10, C.text, true)
		code:SetPoint("LEFT", led, "RIGHT", 5, 0)
		code:SetText(HUI:ShowCode(codeKey))
	end

	w.typeKey = Key(f, 110, "", "chevron_down")
	w.typeKey:SetPoint("LEFT", code, "RIGHT", 8, 0)
	AlegreKey(w.typeKey, AL_VIOLET)
	w.typeKey:SetScript("OnClick", function(_, button)
		local n = #TYPES
		state.typeIndex = ((state.typeIndex or 1) - 1 + (button == "RightButton" and -1 or 1)) % n + 1
		HUI:Sound("click")
		DMM:UpdateHeader(w)
		DMM:RefreshWin(w)
	end)
	w.sessionKey = Key(f, 76)
	w.sessionKey:SetPoint("LEFT", w.typeKey, "RIGHT", 4, 0)
	AlegreKey(w.sessionKey, AL_BLUE)
	w.sessionKey:SetScript("OnClick", function()
		state.overall = not state.overall
		HUI:Sound("click")
		DMM:UpdateHeader(w)
		DMM:RefreshWin(w)
	end)
	local reset = Key(f, 20, nil, "rotate_ccw")
	reset:SetPoint("TOPRIGHT", -6, -7)
	if HUI.isAlegre then
		for _, l in ipairs(reset.huiBorder or {}) do l:SetAlpha(0) end
		reset:SetSize(20, 20)
		reset:ClearAllPoints()
		reset:SetPoint("TOPRIGHT", -6, -5)
	end
	if HUI.noCodes then
		if HUI.isEstelar then
			w.typeKey:ClearAllPoints()
			w.typeKey:SetPoint("TOPLEFT", 8, -6)
		end
		local function FitKeys(width)
			local start = HUI.isEstelar and 8 or (6 + math.ceil(code:GetWidth()) + 8)
			local avail = math.max(80, (width or f:GetWidth()) - start - 4 - 8 - 20 - 6)
			w.typeKey:SetWidth(math.floor(avail * 0.56))
			w.sessionKey:SetWidth(math.floor(avail * 0.44))
		end
		f:HookScript("OnSizeChanged", function(_, width) FitKeys(width) end)
		if code.HookScript then code:HookScript("OnSizeChanged", function() FitKeys() end) end
		FitKeys()
	end
	reset:SetScript("OnClick", function()
		if IsShiftKeyDown() then
			pcall(C_DamageMeter.ResetAllCombatSessions)
			HUI:Print(L["Medidor reiniciado."])
		else
			HUI:Print(L["Mayús + clic para reiniciar el medidor."])
		end
	end)

	w.rows = {}
	for i = 1, math.max(3, math.min(MAX_ROWS, Dim("rows"))) do w.rows[i] = CreateRow(f, i) end
	w.empty = HUI:CreateText(f, 8, C.dim)
	w.empty:SetPoint("TOPLEFT", 10, -(HEAD + 4))
	local ok, available, reason = pcall(C_DamageMeter.IsDamageMeterAvailable)
	w.empty:SetText((ok and available == false) and (L["NO DISPONIBLE: "] .. tostring(reason or "")):upper()
		or L["SIN DATOS TODAVÍA"])

	f.huiMinKeepTag = true -- MINIMAL: el título (Damage / Healing) siempre a la vista
	if idx == 1 then
		HUI:MakeMovable(f, "meter", { "BOTTOMRIGHT", "BOTTOMRIGHT", -8, 180 }, { label = "DM-1  ·  DAMAGE METER" })
	else
		local first = not (HUI.db.positions and HUI.db.positions.meter2)
		-- del mismo tamaño que DM-1 (la escala de MOVE UI va enlazada)
		local lay = HUI.layout
		if lay and lay.scales then lay.scales.meter2 = lay.scales.meter end
		HUI:MakeMovable(f, "meter2", { "BOTTOMRIGHT", "BOTTOMRIGHT", -8 - Dim("width") - 8, 180 },
			{ label = "DM-2  ·  HEALING METER" })
		-- La primera vez: a la izquierda de DM-1, a su altura
		if first and self.frame then
			C_Timer.After(0, function()
				if InCombatLockdown() then return end
				local l, b = HUI:ScreenRect(self.frame)
				local _, _, w2 = HUI:ScreenRect(f)
				if l and w2 then HUI:PlaceFrame(f, "BOTTOMLEFT", l - w2 - 8, b) end
			end)
		end
	end
	RegisterStateDriver(f, "visibility", "[petbattle] hide; show")
	self:UpdateHeader(w)
	return w
end

-- Segunda ventana encendida o apagada (HUB-1 > UTILITIES > DM-1)
function DMM:SecondOn() return Cfg().second ~= false end
function DMM:ApplySecond()
	if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
	local on = self:SecondOn()
	local w = self.wins[2]
	if on and not w then
		local db = HUI.db.meter
		db.w2 = db.w2 or { typeIndex = TypeIndexOf("HealingDone"), overall = false }
		if (db.w2.typeIndex or 1) > #TYPES then db.w2.typeIndex = 1 end
		w = self:BuildWindow(2, db.w2)
		self.wins[2] = w
		self:ApplyLookWin(w)
	end
	if w then
		w.on = on
		if on then
			RegisterStateDriver(w.frame, "visibility", "[petbattle] hide; show")
			HUI.movables.meter2 = w.frame
			self:RefreshWin(w)
		else
			UnregisterStateDriver(w.frame, "visibility")
			w.frame:Hide()
			HUI.movables.meter2 = nil
			if w.frame.huiOverlay then w.frame.huiOverlay:Hide() end
		end
	end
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

	local w1 = self:BuildWindow(1, db)
	self.wins[1] = w1
	self.frame = w1.frame
	self:ApplySecond()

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

	self:Refresh()
end

-- HUB-1 > STYLE > ICONOS DE CLASE: repintar al cambiar de paquete
HUI:OnIconPack(function()
	if not DMM.wins then return end
	if DMM.previewOn then DMM:PaintPreview() else DMM:Refresh() end
end)
