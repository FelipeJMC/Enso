-- Enso · MK-1 Temporizador de Mítica+ (solo Retail)
--
--  ● MK-1 MYTHIC+                    +12 ARAKARA
--  21:34 / 30:00
--  +3 03:34   +2 02:34   +1 08:26          ← lo que queda para cada cofre
--  ENEMIGOS ▬▬▬▬▬▬▬▬▬▬▬▬▬▬ 72.4%
--  ✓ Avanoxx                         06:12
--  ✓ Anub'zekt                       14:40
--    Ki'katal la Segadora
--  MUERTES 3 · -15s          FORTIFICADA · ...
--
-- Datos: C_ChallengeMode (mapa, límite, muertes), GetWorldElapsedTime (tiempo)
-- y los criterios del escenario (jefes y fuerzas enemigas).
-- Opciones (HUB-1 > MYTHIC+): db.mythic = { width, font, timer, chests,
-- chestMode, forces, forcesMode, bosses, bossTimes, deaths, affixes }

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

if HUI.IS_FOREVER then return end

local MK = HUI:NewModule("Mythic")

local CM = C_ChallengeMode
local IsSecret = issecretvalue or function() return false end

MK.W_MIN, MK.W_MAX, MK.W_DEF = 200, 420, 250
MK.F_MIN, MK.F_MAX = 0.8, 1.6

-- Valores por defecto de cada opción (nil en la base de datos = esto)
MK.DEFAULTS = {
	width = 250, font = 1,
	timer = "UP",        -- UP = transcurrido · DOWN = lo que queda
	chests = true, chestMode = "LEFT", -- LEFT = lo que queda · AT = minuto límite
	forces = true, forcesMode = "PCT", -- PCT · COUNT · BOTH · NEED (lo que falta)
	bosses = true, bossTimes = true,
	deaths = true, affixes = true,
	hideBlizz = true,    -- en una llave, ocultar el seguimiento de objetivos de Blizzard
}

function MK:Cfg(key)
	local db = HUI.db.mythic
	local v = db and db[key]
	if v == nil then return self.DEFAULTS[key] end
	return v
end

local function Clock(s)
	if not s then return "--:--" end
	local neg = s < 0
	s = math.abs(math.floor(s))
	local t = string.format("%d:%02d", math.floor(s / 60), s % 60)
	return neg and ("-" .. t) or t
end

local function Elapsed()
	local _, t = GetWorldElapsedTime(1)
	return t or 0
end

function MK:Active()
	return CM and CM.GetActiveChallengeMapID and CM.GetActiveChallengeMapID() ~= nil
end

-- Criterios: jefes y fuerzas enemigas.
-- Fuerzas (criterio de progreso ponderado): quantityString = cuenta actual
-- con un "%" al final ("287%"), totalQuantity = cuenta total, quantity = %.
function MK:Criteria()
	local bosses, forces = {}, nil
	if not (C_Scenario and C_Scenario.GetStepInfo and C_ScenarioInfo and C_ScenarioInfo.GetCriteriaInfo) then return bosses end
	local _, _, num = C_Scenario.GetStepInfo()
	for i = 1, (num or 0) do
		local ok, c = pcall(C_ScenarioInfo.GetCriteriaInfo, i)
		if ok and c and not IsSecret(c.description) then
			if c.isWeightedProgress then
				local count = c.quantityString and tonumber((c.quantityString:gsub("%%", ""))) or nil
				local total = c.totalQuantity
				local pct
				if count and total and total > 0 then pct = count / total * 100 else pct = c.quantity end
				forces = { pct = math.min(100, pct or 0), count = count, total = total, done = c.completed }
			else
				bosses[#bosses + 1] = { name = c.description, done = c.completed }
			end
		end
	end
	return bosses, forces
end

-- Datos de muestra para ajustar el panel fuera de una llave (VISTA PREVIA)
local PREVIEW = {
	name = "ARA-KARA", level = 12, limit = 1800, t = 754, deaths = 2, lost = 10,
	bosses = { { name = "Avanoxx", done = true, time = 312 }, { name = "Anub'zekt", done = true, time = 700 },
		{ name = "Ki'katal", done = false } },
	forces = { pct = 62.4, count = 287, total = 460 },
}

---------------------------------------------------------------------------
-- Panel
---------------------------------------------------------------------------
-- Cada texto guarda su tamaño base para poder cambiar la letra (LETRA)
function MK:Text(parent, size, color)
	local fs = HUI:CreateText(parent, size * self:Cfg("font"), color, true)
	self.texts[#self.texts + 1] = { fs, size }
	return fs
end

function MK:ApplyFonts()
	local k = self:Cfg("font")
	for _, t in ipairs(self.texts) do HUI:SetFont(t[1], t[2] * k, true) end
end

function MK:Build()
	self.texts = {}
	local W = self:Cfg("width")
	local p = HUI:CreatePanel("Enso_Mythic", UIParent, { code = "MK-1", title = "Mythic+", width = W, height = 180 })
	p:SetFrameStrata("LOW")
	self.panel = p
	p.dungeon = self:Text(p, 9, C.text)
	p.dungeon:SetPoint("TOPRIGHT", -8, -7)
	p.dungeon:SetJustifyH("RIGHT")

	p.timer = self:Text(p, 22, C.text)
	p.limit = self:Text(p, 11, C.dim)
	p.limit:SetPoint("BOTTOMLEFT", p.timer, "BOTTOMRIGHT", 6, 2)

	p.chests = {}
	for i = 1, 3 do p.chests[i] = self:Text(p, 9, C.text) end

	-- Fuerzas enemigas
	-- StatusBar con la TEXTURA DE BARRAS del estilo (ALEGRE: con brillo y
	-- esquinas redondeadas; el resto: en relieve)
	local bar = CreateFrame("StatusBar", nil, p)
	bar:SetMinMaxValues(0, 100)
	local track = bar:CreateTexture(nil, "BACKGROUND")
	track:SetAllPoints()
	track:SetTexture(M.white)
	track:SetVertexColor(unpack(C.bgHi))
	HUI:UseBarTex(bar)
	local tx = CreateFrame("Frame", nil, bar)
	tx:SetAllPoints()
	tx:SetFrameLevel(bar:GetFrameLevel() + 2)
	bar.label = self:Text(tx, 9, C.text)
	bar.label:SetPoint("LEFT", 4, 0)
	bar.label:SetText(L["ENEMIGOS"])
	bar.pct = self:Text(tx, 9, C.text)
	bar.pct:SetPoint("RIGHT", -4, 0)
	p.forces = bar

	p.bosses = {}
	p.foot = self:Text(p, 8, C.dim)
	p.foot:SetJustifyH("LEFT")
	-- Afijos en su propia línea y con salto de línea (antes se cortaban)
	p.affix = self:Text(p, 8, C.dim)
	p.affix:SetJustifyH("LEFT")
	p.affix:SetWordWrap(true)
	p:Hide()
end

local function BossRow(p, i)
	local r = p.bosses[i]
	if r then return r end
	r = CreateFrame("Frame", nil, p)
	-- Jefe muerto = visto bueno de Blizzard; pendiente = punto redondo apagado
	r.check = r:CreateTexture(nil, "ARTWORK")
	r.check:SetPoint("LEFT", 0, 0)
	r.dot = r:CreateTexture(nil, "ARTWORK")
	r.dot:SetTexture(M.path .. [[Textures\pill.tga]])
	r.dot:SetPoint("CENTER", r.check, "CENTER")
	r.name = MK:Text(r, 9, C.text)
	r.name:SetPoint("LEFT", r.check, "RIGHT", 5, 0)
	r.name:SetJustifyH("LEFT")
	r.time = MK:Text(r, 9, C.dim)
	r.time:SetPoint("RIGHT", 0, 0)
	p.bosses[i] = r
	return r
end

-- Datos de la llave en curso (o de la vista previa)
function MK:Data()
	if self.preview and not self:Active() then
		local d = PREVIEW
		local affixes = {}
		if C_MythicPlus and C_MythicPlus.GetCurrentAffixes then
			for _, a in ipairs(C_MythicPlus.GetCurrentAffixes() or {}) do affixes[#affixes + 1] = a.id end
		end
		local bosses = {}
		for i, b in ipairs(d.bosses) do bosses[i] = { name = b.name, done = b.done } end
		local times = {}
		for _, b in ipairs(d.bosses) do if b.time then times[b.name] = b.time end end
		return { name = d.name, level = d.level, limit = d.limit, t = d.t, deaths = d.deaths, lost = d.lost,
			affixes = affixes, bosses = bosses, forces = d.forces, times = times }
	end

	local active = self:Active()
	local mapID = active and CM.GetActiveChallengeMapID() or self.lastMap
	local name, _, limit
	if mapID then name, _, limit = CM.GetMapUIInfo(mapID) end
	local level, affixes = 0, {}
	if CM.GetActiveKeystoneInfo then
		local l, a = CM.GetActiveKeystoneInfo()
		level, affixes = l or self.lastLevel or 0, a or {}
	end
	self.lastMap, self.lastLevel = mapID, level
	local t = self.finished and self.finalTime or Elapsed()
	local deaths, lost = 0, 0
	if CM.GetDeathCount then deaths, lost = CM.GetDeathCount() end
	local bosses, forces = self:Criteria()
	self.killTimes = self.killTimes or {}
	for _, b in ipairs(bosses) do
		if b.done and not self.killTimes[b.name] then self.killTimes[b.name] = t end
	end
	return { name = name, level = level, limit = limit or 1800, t = t, deaths = deaths or 0, lost = lost or 0,
		affixes = affixes, bosses = bosses, forces = forces, times = self.killTimes }
end

function MK:ForcesText(f)
	local mode = self:Cfg("forcesMode")
	local pct = f and f.pct or 0
	local count, total = f and f.count, f and f.total
	if mode == "NEED" then
		if count and total then return string.format(L["FALTAN %d (%.1f%%)"], math.max(0, total - count), math.max(0, 100 - pct)) end
		return string.format(L["FALTA %.1f%%"], math.max(0, 100 - pct))
	elseif (mode == "COUNT" or mode == "BOTH") and count and total then
		if mode == "COUNT" then return string.format("%d / %d", count, total) end
		return string.format("%d / %d · %.1f%%", count, total, pct)
	end
	return string.format("%.1f%%", pct)
end

function MK:Update()
	local p = self.panel
	if not p then return end
	local show = self:Active() or self.finished or self.preview or not HUI.db.locked
	-- En modo MOVE sin llave el panel también se ve, para poder moverlo
	if not show then p:Hide() return end

	local W, k = self:Cfg("width"), self:Cfg("font")
	local d = self:Data()
	p:SetWidth(W)
	p.dungeon:SetWidth(W * 0.55)
	p.dungeon:SetText(((d.level and d.level > 0) and ("+" .. d.level .. " ") or "") .. (d.name or L["MÍTICA+"]):upper())

	local t, limit = d.t, d.limit
	local remain = limit - t
	local y = -24
	p.timer:ClearAllPoints()
	p.timer:SetPoint("TOPLEFT", 8, y)
	p.timer:SetText(Clock(self:Cfg("timer") == "DOWN" and remain or t))
	p.timer:SetTextColor(unpack(remain < 0 and C.accent or (remain < limit * 0.2 and C.warn or C.text)))
	p.limit:SetText("/ " .. Clock(limit))
	y = y - math.floor(22 * k + 8)

	-- Cofres: +3 = 60% del tiempo, +2 = 80%, +1 = 100%
	local chests = self:Cfg("chests")
	local at = self:Cfg("chestMode") == "AT"
	local marks = { { 3, 0.6 }, { 2, 0.8 }, { 1, 1 } }
	local colW = (W - 16) / 3
	for i, m in ipairs(marks) do
		local c = p.chests[i]
		c:SetShown(chests)
		if chests then
			local left = limit * m[2] - t
			local ok = left >= 0
			c:ClearAllPoints()
			c:SetPoint("TOPLEFT", 8 + (i - 1) * colW, y)
			c:SetText(string.format("+%d %s", m[1], at and Clock(limit * m[2]) or (ok and Clock(left) or "—")))
			c:SetTextColor(unpack(ok and (i == 1 and C.led or C.text) or C.dim))
		end
	end
	if chests then y = y - math.floor(9 * k + 9) end

	local f = p.forces
	f:SetShown(self:Cfg("forces"))
	if self:Cfg("forces") then
		local barH = math.floor((HUI.isAlegre and 16 or 14) * k + 0.5)
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", 8, y)
		f:SetSize(W - 16, barH)
		local pct = d.forces and d.forces.pct or 0
		f:SetValue(math.min(100, pct))
		f:SetStatusBarColor(unpack((d.forces and (d.forces.done or pct >= 100)) and C.led or C.accent))
		f.pct:SetText(self:ForcesText(d.forces))
		y = y - barH - 6
	end

	local rowH = math.floor(15 * k + 0.5)
	local n = 0
	if self:Cfg("bosses") then
		local times = self:Cfg("bossTimes")
		local ic = math.floor(11 * k + 0.5)
		for i, b in ipairs(d.bosses) do
			local r = BossRow(p, i)
			r:ClearAllPoints()
			r:SetPoint("TOPLEFT", 8, y)
			r:SetSize(W - 16, rowH)
			r.check:SetSize(ic, ic)
			r.dot:SetSize(math.floor(ic * 0.45 + 0.5), math.floor(ic * 0.45 + 0.5))
			r.name:SetWidth(W - 16 - ic - 5 - 44 * k)
			if b.done then
				r.check:SetTexture([[Interface\RaidFrame\ReadyCheck-Ready]])
				r.check:SetAlpha(1)
				r.dot:Hide()
			else
				r.check:SetTexture(nil)
				r.dot:SetVertexColor(C.dim[1], C.dim[2], C.dim[3], 0.9)
				r.dot:Show()
			end
			-- "Kystia Manaheart defeated" -> "Kystia Manaheart" (enUS)
			r.name:SetText((b.name:gsub("%s+[Dd]efeated$", "")))
			r.name:SetTextColor(unpack(b.done and C.dim or C.text))
			r.time:SetText((times and b.done and d.times[b.name]) and Clock(d.times[b.name]) or "")
			r:Show()
			y = y - rowH
		end
		n = #d.bosses
	end
	for i = n + 1, #p.bosses do p.bosses[i]:Hide() end

	local parts = {}
	if self.finished then
		parts[#parts + 1] = self.onTime and L["|cff3ddb59EN TIEMPO|r"] or L["|cffff2a1aFUERA DE TIEMPO|r"]
	end
	if self:Cfg("deaths") then
		local dc = (d.deaths or 0) > 0 and "|cffff6b6b" or ""
		parts[#parts + 1] = dc .. string.format(L["MUERTES %d · -%ds"], d.deaths, d.lost) .. (dc ~= "" and "|r" or "")
	end
	y = y - 3
	if #parts > 0 then
		p.foot:SetText(table.concat(parts, "   "))
		p.foot:SetWidth(W - 16)
		p.foot:ClearAllPoints()
		p.foot:SetPoint("TOPLEFT", 8, y - 3)
		p.foot:Show()
		y = y - 3 - math.ceil(p.foot:GetStringHeight())
	else
		p.foot:Hide()
	end
	local names = {}
	if self:Cfg("affixes") then
		for _, id in ipairs(d.affixes or {}) do
			local an = C_ChallengeMode.GetAffixInfo and C_ChallengeMode.GetAffixInfo(id)
			if an then names[#names + 1] = an:upper() end
		end
	end
	if #names > 0 then
		p.affix:SetWidth(W - 16)
		p.affix:SetText(table.concat(names, " · "))
		p.affix:ClearAllPoints()
		p.affix:SetPoint("TOPLEFT", 8, y - 3)
		p.affix:Show()
		y = y - 3 - math.ceil(p.affix:GetStringHeight())
	else
		p.affix:Hide()
	end
	p:SetHeight(-y + 10)
	p:Show()
end

-- Tras cambiar una opción en HUB-1
function MK:Refresh()
	if not self.panel then return end
	if self:Active() or self.finished then self:HideBlizzard(true) end
	if not self:Cfg("hideBlizz") then self:HideBlizzard(false) end
	self:ApplyFonts()
	self:Update()
end

function MK:SetPreview(on)
	self.preview = on and true or nil
	self:Update()
end

-- En una llave el seguimiento de objetivos de Blizzard repite lo de MK-1
-- (nivel, reloj, jefes, enemigos): lo dejamos invisible hasta salir.
-- Solo alfa y Show/Hide del marco raíz fuera de combate: no tocamos tablas
-- ni funciones de Blizzard (el tracker lleva botones seguros de misión).
local blizzHidden, blizzHook, blizzPending, weHid
local function ApplyBlizz()
	local t = ObjectiveTrackerFrame
	if not t then return end
	if not blizzHook then
		blizzHook = true
		hooksecurefunc(t, "SetAlpha", function(f, a)
			if blizzHidden and a ~= 0 then f:SetAlpha(0) end
		end)
		t:HookScript("OnShow", function(f)
			if blizzHidden and not InCombatLockdown() then weHid = true f:Hide() end
		end)
	end
	t:SetAlpha(blizzHidden and 0 or 1)
	if InCombatLockdown() then
		blizzPending = true
		return
	end
	blizzPending = nil
	if blizzHidden then
		if t:IsShown() then weHid = true t:Hide() end
	elseif weHid then
		weHid = nil
		if not t:IsShown() then t:Show() end
	end
end

function MK:HideBlizzard(on)
	on = on and self:Cfg("hideBlizz") and true or false
	if ns.QuestList then ns.QuestList:SetHidden("mythic", on) end -- y la lista propia
	if on == (blizzHidden or false) and not blizzPending then return end
	blizzHidden = on or nil
	ApplyBlizz()
end

function MK:BlizzPending() return blizzPending end
function MK:ApplyBlizz() ApplyBlizz() end

function MK:Start()
	self.finished, self.killTimes, self.preview = false, {}, nil
	if self.ticker then self.ticker:Cancel() end
	self.ticker = C_Timer.NewTicker(0.5, function() MK:Update() end)
	self:HideBlizzard(true)
	self:Update()
end

function MK:Stop()
	if self.ticker then self.ticker:Cancel() self.ticker = nil end
end

function MK:OnLockChanged() if self.panel then self:Update() end end

function MK:Enable()
	if not CM then return end
	HUI.db.mythic = HUI.db.mythic or {}
	self:Build()
	HUI:MakeMovable(self.panel, "mythic", { "TOPRIGHT", "TOPRIGHT", -20, -260 }, { label = "MK-1  ·  MYTHIC+" })
	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "CHALLENGE_MODE_START", "CHALLENGE_MODE_COMPLETED", "CHALLENGE_MODE_RESET",
		"PLAYER_ENTERING_WORLD", "SCENARIO_CRITERIA_UPDATE", "CHALLENGE_MODE_DEATH_COUNT_UPDATED", "WORLD_STATE_TIMER_START",
		"PLAYER_REGEN_ENABLED")
	ev:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_ENABLED" then
			if MK:BlizzPending() then MK:ApplyBlizz() end
		elseif event == "CHALLENGE_MODE_START" or event == "WORLD_STATE_TIMER_START" then
			if MK:Active() then MK:Start() end
		elseif event == "CHALLENGE_MODE_COMPLETED" then
			MK.finished = true
			MK.finalTime = Elapsed()
			local ok, info = pcall(CM.GetChallengeCompletionInfo)
			MK.onTime = ok and type(info) == "table" and info.onTime
			if MK.onTime == nil and MK.lastMap then
				local _, _, limit = CM.GetMapUIInfo(MK.lastMap)
				MK.onTime = limit and MK.finalTime <= limit
			end
			MK:Stop()
			MK:Update()
		elseif event == "CHALLENGE_MODE_RESET" then
			MK:Stop()
			MK:HideBlizzard(false)
			MK.finished, MK.lastMap = false, nil
			MK:Update()
		elseif event == "PLAYER_ENTERING_WORLD" then
			if MK:Active() then MK:Start() else
				MK:Stop()
				MK:HideBlizzard(false)
				MK.finished, MK.lastMap = false, nil
				MK:Update()
			end
		else
			if MK:Active() then MK:Update() end
		end
	end)
end
