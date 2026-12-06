-- HardwareUI · CT-1 Texto de combate propio
--
--        -1.240        ← daño recibido (rojo; crítico más grande)
--      +860            ← curas recibidas (verde)
--   ESQUIVAR           ← evitados (gris)
--  +COMBATE            ← entrar / salir de combate (acento)
--
-- Lo que te pasa a TI, junto a UF-1, en lugar del texto flotante de Blizzard
-- (que se oculta; no se toca nada más). Usa los eventos del texto de combate
-- del juego (COMBAT_TEXT_UPDATE): necesita "Scrolling Combat Text for Self"
-- (Retail; "Texto de combate flotante" en Forever) activo, o /hui ct on. En Midnight las cantidades son SECRETAS: solo van
-- a SetFormattedText / SetText.
-- Implementación propia (idea estudiada en EllesmereUI; sin copiar código).

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C = HUI.colors

local CT = HUI:NewModule("CombatText")

local LIFE, RISE = 1.6, 46
local GetInfo = (C_CombatText and C_CombatText.GetCurrentEventInfo) or GetCurrentCombatTextEventInfo

local DAMAGE = { DAMAGE = true, SPELL_DAMAGE = true, DAMAGE_CRIT = true, SPELL_DAMAGE_CRIT = true,
	PERIODIC_DAMAGE = true, SPLIT_DAMAGE = true, DAMAGE_SHIELD = false }
local HEAL = { HEAL = true, HEAL_CRIT = true, PERIODIC_HEAL = true, PERIODIC_HEAL_CRIT = true, HEAL_ABSORB = false }
local AVOID = { DODGE = "DODGE", PARRY = "PARRY", MISS = "MISS", BLOCK = "BLOCK", ABSORB = "ABSORB",
	RESIST = "RESIST", IMMUNE = "IMMUNE", EVADE = "EVADE", DEFLECT = "DEFLECT", REFLECT = "REFLECT",
	SPELL_MISS = "MISS", SPELL_DODGE = "DODGE", SPELL_PARRY = "PARRY", SPELL_BLOCK = "BLOCK",
	SPELL_ABSORBED = "ABSORB", SPELL_RESISTED = "RESIST", SPELL_IMMUNE = "IMMUNE", SPELL_EVADED = "EVADE",
	SPELL_DEFLECTED = "DEFLECT", SPELL_REFLECT = "REFLECT" }

---------------------------------------------------------------------------
function CT:Get()
	local fs = table.remove(self.pool)
	if not fs then
		fs = HUI:CreateText(self.frame, 14, C.text, true)
	end
	return fs
end

-- lane alterna izquierda / derecha para que no se tapen
function CT:Spawn(setText, r, g, b, size)
	local fs = self:Get()
	HUI:TacFont(fs, size or 16)
	fs:SetTextColor(r, g, b, 1)
	local ok = pcall(setText, fs)
	if not ok then self.pool[#self.pool + 1] = fs return end
	self.lane = (self.lane or 0) % 3 + 1
	fs.x = (self.lane - 2) * 26
	fs.t0 = GetTime()
	fs:Show()
	self.live[#self.live + 1] = fs
end

function CT:OnEvent(kind)
	if not kind then return end
	local data, a3 = GetInfo()
	local crit = kind:find("CRIT") ~= nil
	if DAMAGE[kind] then
		self:Spawn(function(fs) fs:SetFormattedText("-%s", data) end, 1, 0.32, 0.25, crit and 22 or 16)
	elseif HEAL[kind] then
		self:Spawn(function(fs) fs:SetFormattedText("+%s", a3) end, 0.35, 0.9, 0.4, crit and 20 or 15)
	elseif AVOID[kind] then
		local txt = _G[AVOID[kind]] or AVOID[kind]
		self:Spawn(function(fs) fs:SetText(tostring(txt):upper()) end, 0.7, 0.7, 0.7, 13)
	elseif kind == "ENTERING_COMBAT" or kind == "LEAVING_COMBAT" then
		local A = C.accent
		local txt = kind == "ENTERING_COMBAT" and L["+COMBATE"] or L["-COMBATE"]
		self:Spawn(function(fs) fs:SetText(txt) end, A[1], A[2], A[3], 14)
	end
end

function CT:HideBlizzard()
	local f = _G.CombatText
	if not f or self.hooked then return end
	self.hooked = true
	f:Hide()
	f:HookScript("OnShow", function(s) s:Hide() end)
end

function CT:Build()
	local f = CreateFrame("Frame", "HardwareUI_CombatText", UIParent)
	f:SetSize(140, 90)
	f:SetFrameStrata("MEDIUM")
	f:EnableMouse(false)
	self.frame = f
	self.pool, self.live = {}, {}
	HUI:MakeMovable(f, "combattext", { "BOTTOM", "BOTTOM", -306, 380 }, { mouseOnlyUnlocked = true, label = "CT-1  ·  COMBAT TEXT" })
	f:SetScript("OnUpdate", function()
		local now = GetTime()
		for i = #CT.live, 1, -1 do
			local fs = CT.live[i]
			local t = (now - fs.t0) / LIFE
			if t >= 1 then
				fs:Hide()
				table.remove(CT.live, i)
				CT.pool[#CT.pool + 1] = fs
			else
				fs:ClearAllPoints()
				fs:SetPoint("BOTTOM", f, "BOTTOM", fs.x, t * RISE)
				fs:SetAlpha(t < 0.6 and 1 or (1 - (t - 0.6) / 0.4))
			end
		end
	end)
end

function CT:Enable()
	if not GetInfo then return end
	self:Build()
	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "COMBAT_TEXT_UPDATE", "ADDON_LOADED", "PLAYER_ENTERING_WORLD")
	ev:SetScript("OnEvent", function(_, event, arg)
		if event == "COMBAT_TEXT_UPDATE" then
			pcall(CT.OnEvent, CT, arg)
		elseif event == "ADDON_LOADED" and arg == "Blizzard_CombatText" then
			CT:HideBlizzard()
		elseif event == "PLAYER_ENTERING_WORLD" then
			CT:HideBlizzard()
			if not CT.warned and GetCVar and GetCVar("enableFloatingCombatText") == "0" then
				CT.warned = true
				HUI:Print(HUI.IS_FOREVER
					and L["CT-1: activa \"Texto de combate flotante\" en las opciones del juego para ver el daño y las curas."]
					or L["CT-1: activa \"Scrolling Combat Text for Self\" (Opciones > Combate) o escribe /hui ct on para ver el daño y las curas."])
			end
		end
	end)
	HUI:RegisterCommand("ct", L["CT-1: /hui ct (prueba del texto de combate) · /hui ct on (activa el texto de combate del juego, que CT-1 necesita)"], function(arg)
		if arg == "on" then
			-- La opción "Scrolling Combat Text for Self": el texto de Blizzard
			-- sigue oculto, CT-1 solo usa sus eventos
			if SetCVar then SetCVar("enableFloatingCombatText", "1") end
			return HUI:Print(L["CT-1: texto de combate del juego activado (el de Blizzard sigue oculto)."])
		end
		CT:Spawn(function(fs) fs:SetText("-1240") end, 1, 0.32, 0.25, 22)
		C_Timer.After(0.3, function() CT:Spawn(function(fs) fs:SetText("+860") end, 0.35, 0.9, 0.4, 15) end)
		C_Timer.After(0.6, function() CT:Spawn(function(fs) fs:SetText((DODGE or "DODGE"):upper()) end, 0.7, 0.7, 0.7, 13) end)
	end)
end
