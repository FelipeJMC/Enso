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
local L = ns.L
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
	-- Forever en combate: se ven los buffs de Blizzard (ver SwapCombat)
	if self.inCombat then return end
	for i, b in ipairs(self.buttons) do
		local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, "HELPFUL")
		-- En combate (Forever) leer auras puede dar ERROR: entonces no se sabe
		-- nada y se deja todo como estaba (antes se ocultaban todos los buffs
		-- en cuanto llegaba un debuff). Al salir de combate se repasa.
		if not ok then
			self.stale = true
			return
		end
		if aura then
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
	self.stale = false
end

-- /hui bf: qué sistema usa BF-1 y qué ve ahora (para revisar en combate)
function BF:Diag()
	local secret = C_Secrets and C_Secrets.ShouldAurasBeSecret and select(2, pcall(C_Secrets.ShouldAurasBeSecret))
	HUI:Print(string.format(L["BF-1: %s · combate %s · auras secretas %s"],
		self.container and L["CONTENEDOR DE BLIZZARD"] or L["RESPALDO (botones propios)"],
		InCombatLockdown() and L["SÍ"] or "NO", tostring(secret)))
	if not self.container and HUI.auraContainerErr then
		HUI:Print(L["  contenedor no disponible: "] .. HUI.auraContainerErr)
	end
	local okA, a1 = pcall(C_UnitAuras.GetAuraDataByIndex, "player", 1, "HELPFUL")
	HUI:Print(L["  lectura aura 1: "] .. (okA and (a1 and "OK" or L["vacía"]) or ("ERROR " .. tostring(a1))))
	if self.container then
		local shown, total = 0, 0
		for _, ch in ipairs({ self.container:GetChildren() }) do
			total = total + 1
			if ch:IsShown() then shown = shown + 1 end
		end
		HUI:Print(string.format(L["  botones del contenedor: %d visibles de %d · contenedor visible %s · alfa %.2f"],
			shown, total, tostring(self.container:IsVisible()), self.container:GetEffectiveAlpha()))
	elseif self.buttons then
		local vis = 0
		for _, b in ipairs(self.buttons) do if b.hasAura then vis = vis + 1 end end
		HUI:Print(string.format(L["  botones con buff: %d · pendiente de repasar %s"], vis, tostring(self.stale)))
		if self.blizzCombat then
			HUI:Print(string.format(L["  en combate: marco de Blizzard (alfa %.2f, visible %s)"],
				BuffFrame:GetAlpha(), tostring(BuffFrame:IsVisible())))
			local pt, rel, rp, x, y = BuffFrame:GetPoint(1)
			local rn = rel and (rel.GetName and rel:GetName() or "?") or "nil"
			HUI:Print(string.format(L["  BuffFrame: %s → %s %s (%.0f, %.0f) · %d puntos · protegido %s"],
				tostring(pt), rn, tostring(rp), x or 0, y or 0, BuffFrame:GetNumPoints(), tostring(BuffFrame:IsProtected())))
			local l, b, w, h = BuffFrame:GetRect()
			local hl, hb, hw, hh = self.holder:GetRect()
			HUI:Print(string.format(L["  rect BuffFrame %.0f,%.0f %.0fx%.0f · BF-1 %.0f,%.0f %.0fx%.0f"],
				l or 0, b or 0, w or 0, h or 0, hl or 0, hb or 0, hw or 0, hh or 0))
		end
	end
end
function BF:Build()
	local holder = CreateFrame("Frame", "HardwareUI_BuffsHolder", UIParent)
	self.holder = holder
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
		if self.suppressed then self:SetSuppressed(true) end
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
	ev:RegisterEvent("PLAYER_REGEN_ENABLED") -- repasar lo que no se pudo leer en combate
	ev:RegisterEvent("PLAYER_REGEN_DISABLED")
	ev:SetScript("OnEvent", function(_, event)
		if BF.blizzCombat and (event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED") then
			BF:SwapCombat(event == "PLAYER_REGEN_DISABLED")
		end
		BF:Update()
	end)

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

	-- Forever: en combate el juego no deja leer las auras a los addons, pero
	-- el marco de Blizzard sí. Se queda en su sitio (el layout «HardwareUI»
	-- del Edit Mode lo pone en BF-1) invisible, y en combate se cambia: el de
	-- Blizzard a la vista (encima, recibe el ratón) y los nuestros ocultos.
	if HUI.IS_FOREVER and BuffFrame then
		self.blizzCombat = true
		pcall(BuffFrame.SetFrameStrata, BuffFrame, "HIGH")
		hooksecurefunc(BuffFrame, "SetAlpha", function(f, a)
			if BF.wantAlpha and a ~= BF.wantAlpha then f:SetAlpha(BF.wantAlpha) end
		end)
		self:PinBlizzard()
		-- El Edit Mode lo vuelve a colocar al aplicar un layout (al entrar, al
		-- cambiar de diseño...): se ancla de nuevo justo después. Anclado a
		-- BF-1, si mueves BF-1 lo sigue solo.
		if BuffFrame.ApplySystemAnchor then
			hooksecurefunc(BuffFrame, "ApplySystemAnchor", function() C_Timer.After(0, function() BF:PinBlizzard() end) end)
		end
		local pin = CreateFrame("Frame")
		HUI:SafeRegister(pin, "EDIT_MODE_LAYOUTS_UPDATED", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED")
		pin:SetScript("OnEvent", function() C_Timer.After(0.2, function() BF:PinBlizzard() end) end)
		self:SwapCombat(InCombatLockdown())
	elseif BuffFrame then
		BuffFrame:SetParent(hidden)
	end
	self:Update()
	if self.suppressed then self:SetSuppressed(true) end
end

-- El de Blizzard justo en el sitio de BF-1 (sin depender del Edit Mode).
-- PLAYER_REGEN_DISABLED llega antes del bloqueo de combate: aún se puede.
function BF:PinBlizzard()
	local h = self.holder
	if not (h and BuffFrame) or (InCombatLockdown() and BuffFrame:IsProtected()) then return end
	pcall(function()
		BuffFrame:ClearAllPoints()
		BuffFrame:SetPoint("TOPRIGHT", h, "TOPRIGHT", 0, 0)
	end)
end

-- Buffs en UF-1 (HUB-1 > UNIT FRAMES > DISEÑADOR > BUFFS): BF-1 se oculta.
-- El soporte puede tener botones seguros: solo fuera de combate.
function BF:SetSuppressed(on)
	self.suppressed = on and true or nil
	local h = self.holder
	if not h then return end
	if InCombatLockdown() then
		self.pendingSuppress = true
		if not self.suppressWait then
			self.suppressWait = CreateFrame("Frame")
			self.suppressWait:RegisterEvent("PLAYER_REGEN_ENABLED")
			self.suppressWait:SetScript("OnEvent", function()
				if BF.pendingSuppress then BF.pendingSuppress = nil BF:SetSuppressed(BF.suppressed) end
			end)
		end
		return
	end
	if on then
		UnregisterStateDriver(h, "visibility")
		h:Hide()
	else
		RegisterStateDriver(h, "visibility", "[petbattle] hide; show")
	end
	if self.container and self.container.SetEnabled then pcall(self.container.SetEnabled, self.container, not on) end
	if self.blizzCombat then self:SwapCombat(self.inCombat) end
end

function BF:SwapCombat(on)
	self.inCombat = on or nil
	self.wantAlpha = (on and not self.suppressed) and 1 or 0
	if on then self:PinBlizzard() end
	BuffFrame:SetAlpha(self.wantAlpha)
	if on then
		for _, b in ipairs(self.buttons) do b:SetAlpha(0) end
	end
end

function BF:Enable()
	HUI:RegisterCommand("bf", L["BF-1: diagnóstico de buffs"], function() BF:Diag() end)
	if InCombatLockdown() then
		local f = CreateFrame("Frame")
		f:RegisterEvent("PLAYER_REGEN_ENABLED")
		f:SetScript("OnEvent", function(self) self:UnregisterAllEvents() BF:Build() end)
		return
	end
	self:Build()
end
