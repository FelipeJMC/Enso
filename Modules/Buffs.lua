-- HardwareUI · BF-1 Buffs del jugador (arriba a la derecha)
--
--  [ico][ico][ico][ico] ...      ← clic derecho = cancelar
--   59m  29m   8s  1h
--
-- En Retail (Midnight):
--   · los botones de buffs de Blizzard (AuraButton) están cerrados a addons
--   · SecureAuraHeaderTemplate solo existe en Classic
-- Así que usamos botones seguros propios con la acción "cancelaura":
--   el botón N muestra el buff N y su atributo "index" es siempre N, de modo
--   que lo que se ve y lo que se cancela coinciden siempre (también en combate)
--   sin tocar atributos durante la pelea. Las casillas vacías se ocultan con
--   alpha (mostrar/ocultar botones protegidos no se puede en combate).
--
-- Los DEBUFFS se quedan en el marco de Blizzard: ahí viven las "auras
-- privadas" de las bandas (mecánicas de jefes), que no se pueden replicar.

local _, ns = ...
local HUI = ns.HUI
local C, M = HUI.colors, HUI.media

local BF = HUI:NewModule("Buffs")

local SIZE, GAP, PER_ROW, ROWS = 30, 4, 12, 2
local MAX = PER_ROW * ROWS
local IsSecret = issecretvalue or function() return false end

local hidden = CreateFrame("Frame")
hidden:Hide()

local function FormatLeft(sec)
	if sec >= 3600 then return string.format("%dh", math.ceil(sec / 3600)) end
	if sec >= 60 then return string.format("%dm", math.ceil(sec / 60)) end
	return string.format("%ds", math.floor(sec))
end

---------------------------------------------------------------------------
-- Botón
---------------------------------------------------------------------------
local function CreateButton(parent, i)
	local b = CreateFrame("Button", "HardwareUI_Buff" .. i, parent, "SecureActionButtonTemplate")
	b:SetSize(SIZE, SIZE)
	b:RegisterForClicks("RightButtonUp")
	b:SetAttribute("useOnKeyDown", false) -- actuar al soltar (ver nota en Console.lua)
	b:SetAttribute("type2", "cancelaura")
	b:SetAttribute("index", i)
	b:SetAttribute("filter", "HELPFUL")
	b.index = i

	HUI:CreateBackground(b, C.bgHi)
	HUI:CreateBorder(b)
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetPoint("TOPLEFT", 1, -1)
	b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
	b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.count = b:CreateFontString(nil, "OVERLAY")
	b.count:SetFont(M.fontBold, HUI:FS(11), "OUTLINE")
	b.count:SetPoint("BOTTOMRIGHT", 1, 1)
	b.time = HUI:CreateText(b, 9, C.text, true)
	b.time:SetPoint("TOP", b, "BOTTOM", 0, -2)

	b:SetScript("OnEnter", function(self)
		if not self.hasAura then return end
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
		pcall(GameTooltip.SetUnitAura, GameTooltip, "player", self.index, "HELPFUL")
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", GameTooltip_Hide)
	b:SetAlpha(0)
	return b
end

---------------------------------------------------------------------------
-- Actualización (solo visual: se puede hacer en combate)
---------------------------------------------------------------------------
function BF:Update()
	for i, b in ipairs(self.buttons) do
		local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
		if ok and aura then
			b.hasAura = true
			b.icon:SetTexture(aura.icon)
			local n, exp, dur = aura.applications, aura.expirationTime, aura.duration
			if not IsSecret(n) then b.count:SetText((n and n > 1) and n or "") else b.count:SetText("") end
			if not IsSecret(exp) and not IsSecret(dur) and exp and dur and dur > 0 then
				b.expires = exp
			else
				b.expires = nil
				b.time:SetText("")
			end
			b:SetAlpha(1)
		else
			b.hasAura, b.expires = false, nil
			b:SetAlpha(0)
		end
	end
end

function BF:Build()
	local holder = CreateFrame("Frame", "HardwareUI_BuffsHolder", UIParent)
	holder:SetSize(PER_ROW * (SIZE + GAP) - GAP, ROWS * (SIZE + 16) - 4)
	HUI:MakeMovable(holder, "buffs", { "TOPRIGHT", "TOPRIGHT", -300, -8 },
		{ mouseOnlyUnlocked = true, label = "BF-1  ·  BUFFS" })
	RegisterStateDriver(holder, "visibility", "[petbattle] hide; show")

	-- 12.1: contenedor de auras de Blizzard → temporizador, cancelar con clic
	-- derecho y encantamientos de arma, todo gestionado por el juego.
	local c = HUI:CreateAuraContainer(holder, {
		unit = "player", filter = "HELPFUL", size = SIZE, gap = GAP, max = MAX, perLine = PER_ROW,
		growLeft = true, cancel = true, enchants = true, timeBelow = true,
	})
	if c then
		c:SetPoint("TOPRIGHT", holder, "TOPRIGHT")
		self.container = c
		if BuffFrame then BuffFrame:SetParent(hidden) end
		return
	end

	-- Respaldo: botones seguros propios (cancelaura por índice)
	self.buttons = {}
	for i = 1, MAX do
		local b = CreateButton(holder, i)
		local col, row = (i - 1) % PER_ROW, math.floor((i - 1) / PER_ROW)
		b:SetPoint("TOPRIGHT", holder, "TOPRIGHT", -col * (SIZE + GAP), -row * (SIZE + 16))
		self.buttons[i] = b
	end

	local ev = CreateFrame("Frame")
	ev:RegisterUnitEvent("UNIT_AURA", "player")
	ev:RegisterEvent("PLAYER_ENTERING_WORLD")
	ev:SetScript("OnEvent", function() BF:Update() end)

	-- Tiempo restante (4 veces por segundo)
	C_Timer.NewTicker(0.25, function()
		local now = GetTime()
		for _, b in ipairs(BF.buttons) do
			if b.expires then
				local left = b.expires - now
				b.time:SetText(left > 0 and FormatLeft(left) or "")
			end
		end
	end)

	if BuffFrame then BuffFrame:SetParent(hidden) end
	self:Update()
end

function BF:Enable()
	if InCombatLockdown() then
		local f = CreateFrame("Frame")
		f:RegisterEvent("PLAYER_REGEN_ENABLED")
		f:SetScript("OnEvent", function(self) self:UnregisterAllEvents() BF:Build() end)
		return
	end
	self:Build()
end
