-- HardwareUI · DR-1 Drawer (gadgets) + hub de opciones
--
--  ● DR-1 DRAWER                                              [×]
--  [CALENDAR] [TIMER] [VOLUME] [CPU / MEM]
--  ...contenido de la pestaña...
--
-- Se abre con la tecla DRAWER de la consola o con /hui drawer.
--   CALENDAR: fecha, mes y recordatorios (aviso con sonido a la hora)
--   TIMER:    cuenta atrás
--   VOLUME:   volumen general, música y efectos
--   CPU:      FPS, latencia, CPU y memoria de los addons
--   (los ajustes están en la ventana HUB-1: /hui o el engranaje)

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local DR = HUI:NewModule("Drawer")

local W, H = 440, 300
local GREEN = { 0.2, 0.55, 0.28, 1 }

---------------------------------------------------------------------------
-- Piezas
---------------------------------------------------------------------------
local function Button(parent, text, w, h, onClick)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(w, h or 20)
	b.bg = HUI:CreateBackground(b, C.bgHi)
	HUI:CreateBorder(b)
	b.text = HUI:CreateText(b, 9, C.text, true)
	b.text:SetPoint("CENTER")
	b.text:SetText(text)
	b:SetScript("OnClick", onClick)
	function b:SetColor(col) self.col = col self.bg:SetVertexColor(unpack(col or C.bgHi)) end
	b:SetScript("OnEnter", function(self) self.bg:SetVertexColor(0.24, 0.24, 0.22, 1) end)
	b:SetScript("OnLeave", function(self) self.bg:SetVertexColor(unpack(self.col or C.bgHi)) end)
	return b
end

local function LCD(parent, w, h)
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(w, h)
	local bg = HUI:CreateBackground(f)
	bg:SetVertexColor(0.06, 0.07, 0.06, 1)
	HUI:CreateBorder(f)
	return f
end

local function EditBox(parent, w, numeric)
	local e = CreateFrame("EditBox", nil, parent)
	e:SetSize(w, 20)
	e:SetAutoFocus(false)
	e:SetFont(M.fontBold, HUI:FS(10), "")
	e:SetTextInsets(6, 6, 0, 0)
	if numeric then e:SetNumeric(true) e:SetMaxLetters(2) end
	HUI:CreateBackground(e, C.bgHi)
	HUI:CreateBorder(e)
	e:SetScript("OnEscapePressed", e.ClearFocus)
	e:SetScript("OnEnterPressed", e.ClearFocus)
	return e
end

-- Barra deslizante simple (0..1)
local function Slider(parent, w, onChange)
	local s = CreateFrame("StatusBar", nil, parent)
	s:SetSize(w, 8)
	s:SetStatusBarTexture(M.white)
	s:SetStatusBarColor(0.33, 0.62, 0.36)
	s:SetMinMaxValues(0, 1)
	local bg = s:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetTexture(M.white)
	bg:SetVertexColor(unpack(C.bgHi))
	HUI:CreateBorder(s)
	s:EnableMouse(true)
	local function set(self)
		local x = GetCursorPosition() / self:GetEffectiveScale()
		local v = math.max(0, math.min(1, (x - self:GetLeft()) / self:GetWidth()))
		v = math.floor(v * 20 + 0.5) / 20
		self:SetValue(v)
		onChange(v)
	end
	s:SetScript("OnMouseDown", function(self) self.drag = true set(self) end)
	s:SetScript("OnMouseUp", function(self) self.drag = false end)
	s:SetScript("OnUpdate", function(self) if self.drag then set(self) end end)
	return s
end

---------------------------------------------------------------------------
-- Pestaña CALENDAR
---------------------------------------------------------------------------
function DR:BuildCalendar(p)
	local lcd = LCD(p, 220, 56)
	lcd:SetPoint("TOPLEFT", 0, 0)
	self.calDate = HUI:CreateText(lcd, 18, C.text, true)
	self.calDate:SetPoint("TOPLEFT", 8, -8)
	self.calDay = HUI:CreateText(lcd, 8, C.dim, true)
	self.calDay:SetPoint("TOPRIGHT", -8, -8)
	self.calTime = HUI:CreateText(lcd, 20, { 0.33, 0.62, 0.36, 1 }, true)
	self.calTime:SetPoint("BOTTOMRIGHT", -8, 6)

	-- Mes (7 x 6)
	local grid = CreateFrame("Frame", nil, p)
	grid:SetPoint("TOPLEFT", lcd, "TOPRIGHT", 10, 0)
	grid:SetSize(7 * 18, 6 * 12 + 12)
	local heads = { "M", "T", "W", "T", "F", "S", "S" }
	for i, d in ipairs(heads) do
		local t = HUI:CreateText(grid, 7, C.dim, true)
		t:SetPoint("TOPLEFT", (i - 1) * 18 + 5, 0)
		t:SetText(d)
	end
	self.calCells = {}
	for i = 1, 42 do
		local c = HUI:CreateText(grid, 8, C.dim, true)
		c:SetPoint("TOPLEFT", ((i - 1) % 7) * 18 + 2, -12 - math.floor((i - 1) / 7) * 12)
		c:SetWidth(16)
		c:SetJustifyH("CENTER")
		self.calCells[i] = c
	end

	-- Recordatorios
	local rl = HUI:CreateText(p, 8, C.dim, true)
	rl:SetPoint("TOPLEFT", lcd, "BOTTOMLEFT", 0, -12)
	rl:SetText("REMINDERS")
	self.remLines = {}
	for i = 1, 5 do
		local line = CreateFrame("Button", nil, p)
		line:SetSize(W - 24, 14)
		line:SetPoint("TOPLEFT", rl, "BOTTOMLEFT", 0, -4 - (i - 1) * 16)
		line.text = HUI:CreateText(line, 9, C.text, true)
		line.text:SetPoint("LEFT")
		line.text:SetWidth(W - 60)
		line.text:SetJustifyH("LEFT")
		line.del = HUI:CreateText(line, 9, C.accent, true)
		line.del:SetPoint("RIGHT")
		line.del:SetText("×")
		line:SetScript("OnClick", function(self)
			if self.index then table.remove(HUI.db.reminders, self.index) DR:RefreshCalendar() end
		end)
		self.remLines[i] = line
	end

	local title = EditBox(p, 170)
	title:SetPoint("BOTTOMLEFT", 0, 0)
	local hh = EditBox(p, 30, true)
	hh:SetPoint("LEFT", title, "RIGHT", 6, 0)
	local mm = EditBox(p, 30, true)
	mm:SetPoint("LEFT", hh, "RIGHT", 4, 0)
	local rep = Button(p, "ONCE", 52, 20, function(self)
		self.daily = not self.daily
		self.text:SetText(self.daily and "DAILY" or "ONCE")
	end)
	rep:SetPoint("LEFT", mm, "RIGHT", 6, 0)
	local add = Button(p, "ADD", 50, 20, function()
		local t = title:GetText()
		local h, m = tonumber(hh:GetText()), tonumber(mm:GetText())
		if t == "" or not h or not m or h > 23 or m > 59 then
			return HUI:Print(L["Recordatorio: escribe un título y una hora HH MM válida."])
		end
		table.insert(HUI.db.reminders, { title = t, h = h, m = m, daily = rep.daily or nil, date = date("%Y-%m-%d") })
		title:SetText("") hh:SetText("") mm:SetText("")
		DR:RefreshCalendar()
	end)
	add:SetPoint("LEFT", rep, "RIGHT", 6, 0)
	add:SetColor(GREEN)
	local hint = HUI:CreateText(p, 7, C.dim)
	hint:SetPoint("BOTTOMLEFT", title, "TOPLEFT", 0, 3)
	hint:SetText(L["TÍTULO · HORA · MINUTOS"])
end

function DR:RefreshCalendar()
	local now = date("*t")
	self.calDate:SetFormattedText("%d · %02d · %02d", now.year, now.month, now.day)
	self.calDay:SetText(date("%A"):upper())
	self.calTime:SetText(date("%H:%M"))

	-- Primer día del mes (lunes = 1)
	local first = date("*t", time({ year = now.year, month = now.month, day = 1, hour = 12 }))
	local offset = (first.wday + 5) % 7
	local days = date("*t", time({ year = now.year, month = now.month + 1, day = 0, hour = 12 })).day
	for i, c in ipairs(self.calCells) do
		local d = i - offset
		if d >= 1 and d <= days then
			c:SetText(d)
			c:SetTextColor(unpack(d == now.day and { 0.33, 0.62, 0.36, 1 } or C.dim))
		else
			c:SetText("")
		end
	end

	local list = HUI.db.reminders
	for i, line in ipairs(self.remLines) do
		local r = list[i]
		if r then
			line.index = i
			line.text:SetFormattedText("%02d:%02d  %s%s", r.h, r.m, r.title, r.daily and "  · DAILY" or "")
			line:Show()
		else
			line.index = nil
			line:Hide()
		end
	end
	if #list == 0 then
		self.remLines[1].index = nil
		self.remLines[1].text:SetText(L["Nada programado"])
		self.remLines[1]:Show()
	end
end

-- Comprueba recordatorios cada 15 s
function DR:CheckReminders()
	local now = date("*t")
	local today = date("%Y-%m-%d")
	local list = HUI.db.reminders
	for i = #list, 1, -1 do
		local r = list[i]
		if r.h == now.hour and r.m == now.min and r.fired ~= today then
			r.fired = today
			HUI:Sound("alert")
			RaidNotice_AddMessage(RaidWarningFrame, "HUI · " .. r.title, ChatTypeInfo.RAID_WARNING)
			HUI:Print(L["Recordatorio: "] .. r.title)
			if not r.daily then table.remove(list, i) end
		end
	end
	if self.frame and self.frame:IsShown() and self.tab == "CALENDAR" then self:RefreshCalendar() end
end

---------------------------------------------------------------------------
-- Pestaña TIMER
---------------------------------------------------------------------------
function DR:BuildTimer(p)
	local lcd = LCD(p, W - 24, 80)
	lcd:SetPoint("TOP", 0, 0)
	self.tState = HUI:CreateText(lcd, 8, C.dim, true)
	self.tState:SetPoint("TOPLEFT", 8, -8)
	self.tText = HUI:CreateText(lcd, 40, C.text, true)
	self.tText:SetPoint("CENTER", 0, -4)

	local t = HUI.db.timer
	local function Adjust(min)
		if t.running then return end
		t.total = math.max(60, math.min(99 * 60, (t.total or 300) + min * 60))
		t.left = t.total
		DR:RefreshTimer()
	end
	local x = 0
	for _, v in ipairs({ -5, -1, 1, 5 }) do
		local b = Button(p, (v > 0 and "+" or "") .. v .. "M", 54, 20, function() Adjust(v) end)
		b:SetPoint("TOPLEFT", lcd, "BOTTOMLEFT", x, -10)
		x = x + 58
	end
	x = 0
	for _, v in ipairs({ 5, 15, 25, 45 }) do
		local b = Button(p, v .. " MIN", 54, 20, function()
			if t.running then return end
			t.total, t.left = v * 60, v * 60
			DR:RefreshTimer()
		end)
		b:SetPoint("TOPLEFT", lcd, "BOTTOMLEFT", x, -36)
		x = x + 58
	end
	self.tStart = Button(p, "START", 110, 26, function()
		if t.running then
			t.left = math.max(0, t.endsAt - GetTime()) -- pausa: guardar lo que queda
			t.running = false
		else
			t.running = true
			t.endsAt = GetTime() + (t.left or t.total)
		end
		DR:RefreshTimer()
	end)
	self.tStart:SetPoint("BOTTOMLEFT", 0, 0)
	self.tStart:SetColor(GREEN)
	local reset = Button(p, "RESET", 80, 26, function()
		t.running = false
		t.left = t.total
		DR:RefreshTimer()
	end)
	reset:SetPoint("LEFT", self.tStart, "RIGHT", 8, 0)
end

function DR:RefreshTimer()
	local t = HUI.db.timer
	local left = t.running and math.max(0, t.endsAt - GetTime()) or (t.left or t.total)
	if not t.running then t.left = left end
	self.tText:SetFormattedText("%02d:%02d", left / 60, left % 60)
	self.tState:SetText(t.running and "RUN" or "SET")
	self.tStart.text:SetText(t.running and "PAUSE" or "START")
end

function DR:TickTimer()
	local t = HUI.db.timer
	if not t.running then return end
	if GetTime() >= t.endsAt then
		t.running = false
		t.left = t.total
		HUI:Sound("done")
		RaidNotice_AddMessage(RaidWarningFrame, "HUI · TIMER", ChatTypeInfo.RAID_WARNING)
		HUI:Print(L["Temporizador terminado."])
	end
	if self.frame and self.frame:IsShown() and self.tab == "TIMER" then self:RefreshTimer() end
end

---------------------------------------------------------------------------
-- Pestaña VOLUME
---------------------------------------------------------------------------
local VOLUMES = { { "MASTER", "Sound_MasterVolume" }, { "MUSIC", "Sound_MusicVolume" },
	{ "EFFECTS", "Sound_SFXVolume" }, { "AMBIENCE", "Sound_AmbienceVolume" }, { "DIALOG", "Sound_DialogVolume" } }

function DR:BuildVolume(p)
	self.vol = {}
	for i, v in ipairs(VOLUMES) do
		local l = HUI:CreateText(p, 9, C.dim, true)
		l:SetPoint("TOPLEFT", 0, -(i - 1) * 34)
		l:SetText(v[1])
		local val = HUI:CreateText(p, 9, C.text, true)
		val:SetPoint("TOPRIGHT", 0, -(i - 1) * 34)
		local s = Slider(p, W - 24, function(x)
			SetCVar(v[2], x)
			val:SetFormattedText("%d%%", x * 100)
		end)
		s:SetPoint("TOPLEFT", l, "BOTTOMLEFT", 0, -6)
		self.vol[i] = { slider = s, label = val, cvar = v[2] }
	end
end

function DR:RefreshVolume()
	for _, v in ipairs(self.vol) do
		local x = tonumber(GetCVar(v.cvar)) or 0
		v.slider:SetValue(x)
		v.label:SetFormattedText("%d%%", x * 100)
	end
end

---------------------------------------------------------------------------
-- Pestaña CPU
---------------------------------------------------------------------------
--  FPS 60                         HOME / WORLD  23 / 45 MS
--  CPU (MEDIA RECIENTE)            MEMORY
--  HARDWAREUI        0.120 MS      HARDWAREUI        5.2 MB
--  ALL ADDONS        1.840 MS      ALL ADDONS       96.4 MB
--  FRAME TIME        6.90 MS
--  TOP ADDONS                      TOP ADDONS
--    DETAILS         0.640 MS        DETAILS        22.1 MB  ...
local ROWS = 10

local function Mem(kb)
	if kb >= 1024 then return string.format("%.1f MB", kb / 1024) end
	return string.format("%.0f KB", kb)
end

function DR:BuildCPU(p)
	local cw = (W - 24 - 16) / 2
	local function Pair(parent, x, y, w)
		local l = HUI:CreateText(parent, 9, C.dim, true)
		l:SetPoint("TOPLEFT", x, y)
		l:SetWidth(w - 70)
		l:SetJustifyH("LEFT")
		local v = HUI:CreateText(parent, 9, C.text, true)
		v:SetPoint("TOPRIGHT", parent, "TOPLEFT", x + w, y)
		return { l, v }
	end
	self.netLine = { Pair(p, 0, 0, cw), Pair(p, cw + 16, 0, cw) }
	local hc = HUI:CreateText(p, 9, C.text, true)
	hc:SetPoint("TOPLEFT", 0, -24)
	hc:SetText("CPU  ·  RECENT AVG")
	local hm = HUI:CreateText(p, 9, C.text, true)
	hm:SetPoint("TOPLEFT", cw + 16, -24)
	hm:SetText("MEMORY")
	local sep = HUI:CreateLine(p)
	sep:SetPoint("TOPLEFT", 0, -37)
	sep:SetWidth(W - 24)
	self.cpuLines, self.memLines = {}, {}
	for i = 1, ROWS do
		local y = -44 - (i - 1) * 16
		self.cpuLines[i] = Pair(p, 0, y, cw)
		self.memLines[i] = Pair(p, cw + 16, y, cw)
	end
end

local function Fill(pairs_, lines)
	for i, pair in ipairs(pairs_) do
		local d = lines[i]
		pair[1]:SetText(d and d[1] or "")
		pair[2]:SetText(d and d[2] or "")
	end
end

function DR:RefreshCPU()
	local _, _, home, world = GetNetStats()
	Fill(self.netLine, { { "FPS", math.floor(GetFramerate() + 0.5) },
		{ "HOME / WORLD", home .. " / " .. world .. " MS" } })

	-- CPU (perfilador de Blizzard)
	local cpu = {}
	local P, E = C_AddOnProfiler, Enum.AddOnProfilerMetric
	if P and E and P.IsEnabled and P.IsEnabled() then
		table.insert(cpu, { "HARDWAREUI", string.format("%.3f MS", P.GetAddOnMetric("HardwareUI", E.RecentAverageTime)) })
		table.insert(cpu, { "ALL ADDONS", string.format("%.3f MS", P.GetOverallMetric(E.RecentAverageTime)) })
		table.insert(cpu, { "FRAME TIME", string.format("%.2f MS", P.GetApplicationMetric(E.RecentAverageTime)) })
		table.insert(cpu, { "", "" })
		table.insert(cpu, { "TOP ADDONS", "" })
		for _, r in ipairs(P.GetTopKAddOnsForMetric(E.RecentAverageTime, 5) or {}) do
			table.insert(cpu, { "  " .. r.addOnName:upper(), string.format("%.3f MS", r.metricValue) })
		end
	else
		table.insert(cpu, { "PROFILER OFF", "—" })
	end
	Fill(self.cpuLines, cpu)

	-- Memoria (se mide cada 5 s: UpdateAddOnMemoryUsage es costosa)
	if self.memAt == nil or GetTime() - self.memAt > 5 then
		UpdateAddOnMemoryUsage()
		self.memAt = GetTime()
		local total, list = 0, {}
		local n = C_AddOns and C_AddOns.GetNumAddOns and C_AddOns.GetNumAddOns() or 0
		for i = 1, n do
			if C_AddOns.IsAddOnLoaded(i) then
				local kb = GetAddOnMemoryUsage(i) or 0
				total = total + kb
				list[#list + 1] = { name = (C_AddOns.GetAddOnInfo(i)) or "?", kb = kb }
			end
		end
		table.sort(list, function(x, y) return x.kb > y.kb end)
		local mem = {
			{ "HARDWAREUI", Mem(GetAddOnMemoryUsage("HardwareUI") or 0) },
			{ "ALL ADDONS", Mem(total) },
			{ "", "" },
			{ "", "" },
			{ "TOP ADDONS", "" },
		}
		for i = 1, math.min(5, #list) do
			table.insert(mem, { "  " .. list[i].name:upper(), Mem(list[i].kb) })
		end
		Fill(self.memLines, mem)
	end
end

---------------------------------------------------------------------------
-- Ventana
---------------------------------------------------------------------------
local EndAnim -- animación de apertura (más abajo)

local TABS = { "CALENDAR", "TIMER", "VOLUME", "CPU" } -- los ajustes viven en HUB-1 (Config.lua)

function DR:Build()
	local f = HUI:CreatePanel("HardwareUI_Drawer", UIParent, { code = "DR-1", title = "Drawer", width = W, height = H })
	f:SetFrameStrata("DIALOG")
	f:SetToplevel(true)
	f:SetPoint("CENTER")
	f:EnableMouse(true)
	f:SetMovable(true)
	f:RegisterForDrag("LeftButton")
	-- Arrastrar a mitad de la animación: la termina en su sitio primero
	f:SetScript("OnDragStart", function(self)
		if DR.anim then EndAnim(self, DR.anim) end
		self:StartMoving()
	end)
	f:SetScript("OnDragStop", f.StopMovingOrSizing)
	f:SetClampedToScreen(true)
	f:Hide()
	-- ESC (u otra ventana) la oculta de golpe: dejarla en su sitio
	f:HookScript("OnHide", function(self) if DR.anim then EndAnim(self, DR.anim) end end)
	tinsert(UISpecialFrames, "HardwareUI_Drawer") -- ESC la cierra
	self.frame = f

	local close = Button(f, "×", 18, 18, function() DR:Close() end)
	close:SetPoint("TOPRIGHT", -5, -4)
	-- Engranaje: abre la configuración completa
	local gear = Button(f, "", 18, 18, function() if HUI.ToggleConfig then HUI:ToggleConfig() end end)
	gear:SetPoint("RIGHT", close, "LEFT", -4, 0)
	local gi = HUI:CreateIcon(gear, "settings", 12, C.text, "OVERLAY")
	gi:SetPoint("CENTER")

	self.pages, self.tabButtons = {}, {}
	local x = 8
	for _, name in ipairs(TABS) do
		local b = Button(f, name == "CPU" and "CPU / MEM" or name, 0, 20, function() DR:SelectTab(name) end)
		b:SetWidth(b.text:GetStringWidth() + 16)
		b:SetPoint("TOPLEFT", x, -26)
		x = x + b:GetWidth() + 4
		self.tabButtons[name] = b
		local page = CreateFrame("Frame", nil, f)
		page:SetPoint("TOPLEFT", 12, -56)
		page:SetPoint("BOTTOMRIGHT", -12, 10)
		page:Hide()
		self.pages[name] = page
	end
	self:BuildCalendar(self.pages.CALENDAR)
	self:BuildTimer(self.pages.TIMER)
	self:BuildVolume(self.pages.VOLUME)
	self:BuildCPU(self.pages.CPU)

	f:SetScript("OnUpdate", function(self, dt)
		self.acc = (self.acc or 0) + dt
		if self.acc < 1 then return end
		self.acc = 0
		if DR.tab == "CPU" then DR:RefreshCPU()
		elseif DR.tab == "CALENDAR" then DR.calTime:SetText(date("%H:%M")) end
	end)
	self:SelectTab("CALENDAR")
end

function DR:SelectTab(name)
	if self.tab and self.tab ~= name then HUI:Sound("click") end
	self.tab = name
	for n, page in pairs(self.pages) do page:SetShown(n == name) end
	for n, b in pairs(self.tabButtons) do b:SetColor(n == name and GREEN or nil) end
	if name == "CALENDAR" then self:RefreshCalendar()
	elseif name == "TIMER" then self:RefreshTimer()
	elseif name == "VOLUME" then self:RefreshVolume()
	elseif name == "CPU" then self:RefreshCPU() end
end

---------------------------------------------------------------------------
-- Animación: baja desde el borde superior de la pantalla hasta su sitio
-- (y sube al cerrarse con × o el atajo; ESC la cierra al instante).
-- Solo movimiento + fundido, sin brillos ni rebote.
---------------------------------------------------------------------------
local SLIDE_IN, SLIDE_OUT = 0.30, 0.20
local animDriver = CreateFrame("Frame")
animDriver:Hide()

function EndAnim(f, a)
	f:ClearAllPoints()
	f:SetPoint(unpack(a.home))
	f:SetClampedToScreen(true)
	f:SetAlpha(1)
	DR.anim = nil
	animDriver:Hide()
end

animDriver:SetScript("OnUpdate", function(_, dt)
	local f, a = DR.frame, DR.anim
	if not (f and a) then animDriver:Hide() return end
	a.t = a.t + dt
	local p = math.min(1, a.t / a.dur)
	local off, alpha
	if a.open then
		local e = 1 - (1 - p) ^ 3 -- frena al llegar
		off, alpha = (1 - e) * a.dist, math.min(1, e * 1.5)
	else
		local e = p ^ 2 -- arranca suave y acelera hacia arriba
		off, alpha = e * a.dist, 1 - e
	end
	local h = a.home
	f:ClearAllPoints()
	f:SetPoint(h[1], h[2], h[3], h[4], h[5] + off)
	f:SetAlpha(alpha)
	if p >= 1 then
		local closing = not a.open
		EndAnim(f, a)
		if closing then f:Hide() end
	end
end)

function DR:Animate(open)
	local f = self.frame
	-- Si había una animación a medias, volver primero a su sitio
	if self.anim then EndAnim(f, self.anim) end
	local pt, rel, rp, x, y = f:GetPoint(1)
	local home = { pt or "CENTER", rel or UIParent, rp or pt or "CENTER", x or 0, y or 0 }
	if open then
		f:SetAlpha(0)
		f:Show()
	end
	-- Distancia hasta quedar por encima de la pantalla (en la escala del panel)
	local top = UIParent:GetTop() * UIParent:GetEffectiveScale() / f:GetEffectiveScale()
	local bottom = f:GetBottom() or (top - f:GetHeight())
	f:SetClampedToScreen(false)
	self.anim = { home = home, dist = math.max(40, top - bottom + 8), t = 0,
		open = open, dur = open and SLIDE_IN or SLIDE_OUT }
	animDriver:Show()
end

function DR:Close()
	if self.frame:IsShown() and not (self.anim and not self.anim.open) then self:Animate(false) end
end

function HUI:ToggleDrawer(tab)
	local f = DR.frame
	if not f then return end
	local closing = DR.anim and not DR.anim.open
	if f:IsShown() and not closing then
		if not tab or DR.tab == tab then DR:Close() return end
		DR:SelectTab(tab) -- ya abierta: solo cambia de pestaña
		return
	end
	-- Una ventana a la vez: abrir el Drawer cierra HUB-1 (si no, se mezclaban)
	if HardwareUI_Config and HardwareUI_Config:IsShown() then HardwareUI_Config:Hide() end
	DR:Animate(true)
	f:Raise()
	HUI:Sound("open")
	DR:SelectTab(tab or DR.tab or "CALENDAR")
end

function DR:Enable()
	HUI.db.reminders = HUI.db.reminders or {}
	HUI.db.timer = HUI.db.timer or { total = 300, left = 300 }
	HUI.db.timer.running = false
	self:Build()
	C_Timer.NewTicker(15, function() DR:CheckReminders() end)
	C_Timer.NewTicker(0.2, function() DR:TickTimer() end)
	HUI:RegisterCommand("drawer", L["abrir el Drawer (calendario, temporizador, volumen, CPU, ajustes)"],
		function(arg) HUI:ToggleDrawer(arg ~= "" and arg:upper() or nil) end)
end
