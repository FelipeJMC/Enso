-- Enso · Buffs y debuffs del jugador en su propio panel
--
--  [ico][ico][ico][ico] ...      ← clic derecho = cancelar (buffs)
--   59m  29m   8s  1h
--
-- Cada grupo va donde elija el usuario (BF:Where): EN EL MARCO del jugador
-- (UnitFrames.lua, pieza BUFFS o DEBUFFS), en su PANEL (este archivo: se mueve
-- y se agranda como cualquier otro) o, los debuffs, en el de BLIZZARD.
-- Se guarda en db.unitframes.auraPanel[grupo] = { on, per, rows, growH, growV,
-- timer }, solo lo que cambia; el tamaño es la escala del panel (modo MOVE).
--
-- Retail: contenedor de auras del juego (tiempo, cancelar y orden, también en
-- combate). Las "auras privadas" de las bandas (mecánicas de jefe) solo las
-- dibuja el juego: el panel de debuffs les reserva una fila.
-- Sin contenedor (Forever):
--   · buffs: botones seguros propios con la acción "cancelaura": el botón N
--     muestra el buff N y su atributo "index" es siempre N, de modo que lo que
--     se ve y lo que se cancela coinciden siempre sin tocar atributos durante
--     la pelea. Las casillas vacías se ocultan con alpha (mostrar u ocultar
--     botones protegidos no se puede en combate).
--   · debuffs: fila propia, y en combate el marco de Blizzard encima
--     (UF:BlizzDebuffs).

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local BF = HUI:NewModule("Buffs")

local SIZE, GAP = 30, 4
local MAX = HUI.AURA_ROW_CAP or 40
local TIME_H = 12     -- alto del tiempo debajo del icono
local PRIVATE = 2     -- huecos para mecánicas de jefe
BF.SIZE, BF.GAP = SIZE, GAP
BF.PARTS = { "buffs", "debuffs" }
local DEFAULT = {
	buffs = { per = 12, rows = 2, growH = "LEFT", growV = "DOWN", timer = true },
	debuffs = { per = 8, rows = 2, growH = "LEFT", growV = "DOWN", timer = true },
}
local RANGE = { per = { 1, 20 }, rows = { 1, 6 } }
BF.RANGE = RANGE

---------------------------------------------------------------------------
-- Opciones
---------------------------------------------------------------------------
local function Slot(part, create)
	local u = HUI.db.unitframes
	if not u then
		if not create then return end
		u = {}
		HUI.db.unitframes = u
	end
	if type(u.auraPanel) ~= "table" then
		if not create then return end
		u.auraPanel = {}
	end
	if type(u.auraPanel[part]) ~= "table" then
		if not create then return end
		u.auraPanel[part] = {}
	end
	return u.auraPanel[part]
end
function BF:Opt(part, field)
	local d, def = Slot(part), DEFAULT[part][field]
	local v = d and d[field]
	if type(v) ~= type(def) then return def end
	local r = RANGE[field]
	return r and math.max(r[1], math.min(r[2], math.floor(v))) or v
end
function BF:SetOpt(part, field, v)
	local def = DEFAULT[part][field]
	if v == def then v = nil end
	Slot(part, true)[field] = v
	self:Apply()
end

local function ModuleOn(key) return not (HUI.db[key] and HUI.db[key].enabled == false) end
-- "FRAME" · "PANEL" · "BLIZZARD"
function BF:Where(part)
	local GD = HUI.GroupDesign
	if GD and ModuleOn("unitframes") and GD:Get("uf1", part) then return "FRAME" end
	if not ModuleOn("buffs") then return "BLIZZARD" end
	if part == "debuffs" then
		local d = Slot(part)
		return d and d.on == true and "PANEL" or "BLIZZARD"
	end
	return "PANEL"
end
-- Devuelve true si hace falta recargar (el módulo estaba apagado)
function BF:SetWhere(part, where)
	local reload
	if where == "PANEL" and not ModuleOn("buffs") then HUI.db.buffs.enabled, reload = true, true end
	if part == "debuffs" then Slot(part, true).on = where == "PANEL" or nil end
	local GD = HUI.GroupDesign
	if GD then GD:Set("uf1", part, "show", where == "FRAME") end
	self:Apply()
	if HUI.UF and HUI.UF.BlizzDebuffs then HUI.UF:BlizzDebuffs() end
	return reload
end

-- Medidas del panel sin su escala, y alto de la fila de mecánicas de jefe
function BF:Measure(part)
	local per, rows, timer = self:Opt(part, "per"), self:Opt(part, "rows"), self:Opt(part, "timer")
	local lh = SIZE + GAP + (timer and TIME_H or 0)
	rows = math.min(rows, math.ceil(MAX / per))
	local private = part == "debuffs" and self.private and SIZE + GAP or 0
	return per * (SIZE + GAP) - GAP, rows * lh - GAP + private, private
end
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
	local b = CreateFrame("Button", "Enso_Buff" .. i, parent, "SecureActionButtonTemplate")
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
	if self.inCombat or not self.limit then return end
	for i, b in ipairs(self.buttons) do
		if i > self.limit then break end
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

-- /enso bf: qué sistema usa el panel y qué ve ahora (para revisar en combate)
function BF:Diag()
	local secret = C_Secrets and C_Secrets.ShouldAurasBeSecret and select(2, pcall(C_Secrets.ShouldAurasBeSecret))
	HUI:Print(string.format(L["Buffs: %s · combate %s · auras secretas %s"],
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
			HUI:Print(string.format(L["  rect BuffFrame %.0f,%.0f %.0fx%.0f · panel %.0f,%.0f %.0fx%.0f"],
				l or 0, b or 0, w or 0, h or 0, hl or 0, hb or 0, hw or 0, hh or 0))
		end
	end
end

---------------------------------------------------------------------------
-- Paneles
---------------------------------------------------------------------------
-- Soporte movible de un grupo. Los debuffs, debajo de los buffs
local HOME = { buffs = { "TOPRIGHT", "TOPRIGHT", -300, -8 }, debuffs = { "TOPRIGHT", "TOPRIGHT", -300, -104 } }
local LABEL = { buffs = L["BUFFS"], debuffs = L["DEBUFFS"] }
local function NewHolder(part)
	local h = CreateFrame("Frame", part == "buffs" and "Enso_BuffsHolder" or "Enso_DebuffsHolder", UIParent)
	h:SetSize(BF:Measure(part))
	HUI:MakeMovable(h, part, HOME[part], { mouseOnlyUnlocked = true, label = LABEL[part] })
	-- los iconos (y los de las mecánicas de jefe) los crea el juego a su altura:
	-- la capa de mover, siempre por encima, o se quedarían ellos con el ratón
	if h.huiOverlay then h.huiOverlay:SetFrameLevel(h:GetFrameLevel() + 200) end
	return h
end
local function NewBlock(holder, part, containerOnly)
	local per, rows = BF:Opt(part, "per"), BF:Opt(part, "rows")
	local buffs = part == "buffs"
	return HUI:CreateBuffBlock(holder, { unit = "player", filter = buffs and "HELPFUL" or "HARMFUL", size = SIZE, gap = GAP,
		max = math.min(per * rows, MAX), cap = MAX, perLine = per, growLeft = BF:Opt(part, "growH") == "LEFT",
		cancel = buffs, enchants = buffs, debuff = not buffs, containerOnly = containerOnly })
end

-- Colocar los iconos de un bloque (de verdad o de muestra) según las opciones
function BF:LayBlock(block, part, private)
	local up = self:Opt(part, "growV") == "UP"
	block:SetTimer(self:Opt(part, "timer"))
	block:SetLayout(self:Opt(part, "per"), self:Opt(part, "rows"), self:Opt(part, "growH"), up and "IN" or "OUT")
	-- la fila de mecánicas de jefe va al final: abajo, o arriba si crece hacia arriba
	block:Place("PANEL", 1, 0, up and -(private or 0) or 0)
end
function BF:LayButtons()
	local per, rows, timer = self:Opt("buffs", "per"), self:Opt("buffs", "rows"), self:Opt("buffs", "timer")
	local left, up = self:Opt("buffs", "growH") == "LEFT", self:Opt("buffs", "growV") == "UP"
	local corner = (up and "BOTTOM" or "TOP") .. (left and "RIGHT" or "LEFT")
	local lh = SIZE + GAP + (timer and TIME_H or 0)
	self.limit = math.min(per * rows, MAX)
	for i, b in ipairs(self.buttons) do
		local col, row = (i - 1) % per, math.floor((i - 1) / per)
		b:ClearAllPoints()
		b:SetPoint(corner, self.holder, corner, col * (SIZE + GAP) * (left and -1 or 1),
			up and row * lh + (timer and TIME_H or 0) or -row * lh)
		b:SetShown(i <= self.limit)
		b.time:SetShown(timer)
	end
end

local function Show(holder, block, on)
	if on then
		RegisterStateDriver(holder, "visibility", "[petbattle] hide; show")
	else
		UnregisterStateDriver(holder, "visibility")
		holder:Hide()
	end
	if block and block.c and block.c.SetEnabled then pcall(block.c.SetEnabled, block.c, on) end
end

-- Todo a su sitio según las opciones. Los soportes pueden tener botones
-- seguros: solo fuera de combate
function BF:Apply()
	if not self.holder then return end -- (aún no se ha creado, o módulo apagado)
	if InCombatLockdown() then
		self.pending = true
		if not self.wait then
			self.wait = CreateFrame("Frame")
			self.wait:RegisterEvent("PLAYER_REGEN_ENABLED")
			self.wait:SetScript("OnEvent", function()
				if not BF.pending then return end
				BF.pending = nil
				BF:Apply()
				if HUI.UF and HUI.UF.BlizzDebuffs then HUI.UF:BlizzDebuffs() end
			end)
		end
		return
	end
	-- Buffs
	local on = self:Where("buffs") == "PANEL"
	self.suppressed = not on or nil
	if on then
		self.holder:SetSize(self:Measure("buffs"))
		if self.block then self:LayBlock(self.block, "buffs") else self:LayButtons() self:Update() end
	end
	Show(self.holder, self.block, on)
	if self.blizzCombat then self:SwapCombat(self.inCombat) end
	-- Debuffs: se crea la primera vez que se pide
	on = self:Where("debuffs") == "PANEL"
	local h = self.debHolder
	if on and not h then
		local first = HUI.db.positions.debuffs == nil
		h = NewHolder("debuffs")
		self.debHolder, self.debBlock = h, NewBlock(h, "debuffs")
		if self.debBlock.c then self.private = HUI:CreatePrivateAuras(h, SIZE, GAP, PRIVATE) end
		h:SetSize(self:Measure("debuffs"))
		if first then self:ByMinimap("debuffs") end
	end
	if not h then return end
	if on then
		local w, hh, private = self:Measure("debuffs")
		h:SetSize(w, hh)
		self:LayBlock(self.debBlock, "debuffs", private)
		if self.private then
			local corner = (self:Opt("debuffs", "growV") == "UP" and "TOP" or "BOTTOM")
				.. (self:Opt("debuffs", "growH") == "LEFT" and "RIGHT" or "LEFT")
			self.private:ClearAllPoints()
			self.private:SetPoint(corner, h, corner, 0, 0)
		end
	end
	Show(h, self.debBlock, on)
end

-- Para UF:BlizzDebuffs: el bloque del panel de debuffs, si está en uso, y la
-- esquina en la que empieza
function BF:DebuffPanel()
	if not self.debBlock or self:Where("debuffs") ~= "PANEL" then return end
	return self.debBlock, "TOP" .. (self:Opt("debuffs", "growH") == "LEFT" and "RIGHT" or "LEFT")
end

-- Panel pegado al minimapa, por el lado de dentro de la pantalla; los debuffs
-- dejan sitio al panel de buffs. Sin minimapa a la vista, su sitio de serie
function BF:ByMinimap(part)
	local h = part == "buffs" and self.holder or self.debHolder
	if not h or InCombatLockdown() then return end
	local l, b, w, hh
	if _G.Minimap and _G.Minimap:IsVisible() then l, b, w, hh = HUI:ScreenRect(_G.Minimap) end
	if not l then
		HUI.db.positions[part] = nil
		return HUI:RestorePosition(h)
	end
	local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
	local right, top = l + w / 2 > sw / 2, b + hh / 2 > sh / 2
	local x = right and l - 16 or l + w + 16  -- borde pegado al minimapa
	local y = top and b + hh or b             -- borde de fuera
	if part == "debuffs" and self:Where("buffs") == "PANEL" then
		local bl, bb, bw, bh = HUI:ScreenRect(self.holder)
		local s = HUI.RelScale(h)
		local pw, ph = h:GetWidth() * s, h:GetHeight() * s
		local x1, y1 = right and x - pw or x, top and y - ph or y
		if bl and x1 < bl + bw and bl < x1 + pw and y1 < bb + bh and bb < y1 + ph then
			y = top and bb - 8 or bb + bh + 8
		end
	end
	HUI:PlaceFrame(h, (top and "TOP" or "BOTTOM") .. (right and "RIGHT" or "LEFT"), right and x - sw or x, top and y - sh or y)
	HUI:NotifyUnlockUI()
end

function BF:Holder(part) return part == "buffs" and self.holder or part == "debuffs" and self.debHolder or nil end
-- Botones de la configuración: mover el panel, o ponerlo junto al minimapa
function BF:Move(part)
	if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
	local CF = HUI.modules.Config
	if CF and CF.frame then CF.frame:Hide() end
	HUI:SetLocked(false)
	if self:Holder(part) then HUI:Select(self:Holder(part)) end
end
function BF:Near(part)
	if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
	if self:Holder(part) then HUI:CaptureUndo(self:Holder(part)) end
	self:ByMinimap(part)
end

function BF:Build()
	self.holder = NewHolder("buffs")
	-- Contenedor de auras de Blizzard → temporizador, cancelar con clic derecho
	-- y encantamientos de arma, todo gestionado por el juego.
	self.block = NewBlock(self.holder, "buffs", true)
	if self.block then
		self.container = self.block.c
		if BuffFrame then BuffFrame:SetParent(hidden) end
		return self:Ready()
	end

	-- Respaldo: botones seguros propios (cancelaura por índice)
	self.buttons = {}
	for i = 1, MAX do self.buttons[i] = CreateButton(self.holder, i) end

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
	-- el marco de Blizzard sí. Se queda en su sitio (el layout «Enso»
	-- del Edit Mode lo pone en el panel) invisible, y en combate se cambia: el de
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
		-- al panel, si lo mueves lo sigue solo.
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
	self:Ready()
end
function BF:Ready()
	self:Apply()
	if HUI.UF and HUI.UF.BlizzDebuffs then HUI.UF:BlizzDebuffs() end
end

-- El de Blizzard justo en el sitio del panel (sin depender del Edit Mode).
-- PLAYER_REGEN_DISABLED llega antes del bloqueo de combate: aún se puede.
function BF:PinBlizzard()
	local h = self.holder
	if not (h and BuffFrame) or (InCombatLockdown() and BuffFrame:IsProtected()) then return end
	pcall(function()
		BuffFrame:ClearAllPoints()
		BuffFrame:SetPoint("TOPRIGHT", h, "TOPRIGHT", 0, 0)
	end)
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
	HUI:RegisterCommand("bf", L["diagnóstico de buffs"], function() BF:Diag() end)
	if InCombatLockdown() then
		local f = CreateFrame("Frame")
		f:RegisterEvent("PLAYER_REGEN_ENABLED")
		f:SetScript("OnEvent", function(self) self:UnregisterAllEvents() BF:Build() end)
		return
	end
	self:Build()
end
