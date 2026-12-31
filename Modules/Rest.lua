-- Enso · Pantalla de descanso (2026-12-31)
--
-- Al quedarte ausente: tu personaje dentro de un círculo de tinta que se pinta
-- solo, la hora y lo que tienes pendiente. Se quita al moverte, con cualquier
-- tecla o clic y siempre al entrar en combate. No sale dentro de mazmorras,
-- bandas ni campos de batalla. Se apaga en MODULES.
--
-- Va en la capa HIGH: tapa los paneles, pero los avisos del juego (listo para
-- la mazmorra, comprobación, desconexión) salen por encima.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local RS = HUI:NewModule("Rest")
ns.Rest = RS

local PAINT, FADE = 1.8, 0.6      -- segundos: pincelada y fundido
local GAP = 30 / 360              -- hueco del trazo, arriba a la derecha
local LOW_DUR, LOW_BAGS = 0.30, 4 -- durabilidad y huecos libres que avisan
local ENSO = M.path .. [[Textures\Agua\enso.tga]]
local TEXT_W = 460

local function Plain(v)
	if issecretvalue and issecretvalue(v) then return nil end
	return v
end

---------------------------------------------------------------------------
-- Lo pendiente
---------------------------------------------------------------------------
RS.whispers = { n = 0, names = {} }

function RS:AddWhisper(sender)
	local w = self.whispers
	w.n = w.n + 1
	local name = Plain(sender)
	if type(name) ~= "string" or name == "" then return end
	name = Ambiguate and Ambiguate(name, "short") or name
	for _, x in ipairs(w.names) do if x == name then return end end
	w.names[#w.names + 1] = name
end

local function Durability()
	local low
	for slot = 1, 19 do
		local cur, max = GetInventoryItemDurability(slot)
		cur, max = Plain(cur), Plain(max)
		if cur and max and max > 0 and (not low or cur / max < low) then low = cur / max end
	end
	return low
end

local function FreeSlots()
	local free, total = 0, 0
	for bag = 0, NUM_BAG_SLOTS or 4 do
		local n, family = C_Container.GetContainerNumFreeSlots(bag)
		if (family or 0) == 0 then -- (carcaj, bolsa de almas... no cuentan)
			free, total = free + (n or 0), total + (C_Container.GetContainerNumSlots(bag) or 0)
		end
	end
	return total > 0 and free or nil
end

-- → { { texto, detalle }, ... }
function RS:Notes()
	local out, w = {}, self.whispers
	if w.n > 0 then
		local names = table.concat(w.names, ", ", 1, math.min(3, #w.names))
		if #w.names > 3 then names = names .. "…" end
		out[#out + 1] = { w.n == 1 and L["1 susurro sin leer"] or L["%d susurros sin leer"]:format(w.n), names }
	end
	if HasNewMail and Plain(HasNewMail()) then out[#out + 1] = { L["Correo nuevo"], "" } end
	local dur = Durability()
	if dur and dur < LOW_DUR then out[#out + 1] = { L["Durabilidad baja"], ("%d %%"):format(math.floor(dur * 100 + 0.5)) } end
	local free = FreeSlots()
	if free and free <= LOW_BAGS then
		out[#out + 1] = { free == 0 and L["Bolsas llenas"] or L["Bolsas casi llenas"],
			free == 1 and L["1 hueco libre"] or L["%d huecos libres"]:format(free) }
	end
	return out
end

function RS:Since(now)
	local min = math.floor((now - (self.t0 or now)) / 60)
	local zone = Plain(GetRealZoneText and GetRealZoneText())
	local text = min < 1 and L["Ausente desde hace un momento"]
		or min < 60 and L["Ausente desde hace %d min"]:format(min)
		or L["Ausente desde hace %d h %d min"]:format(math.floor(min / 60), min % 60)
	return zone and zone ~= "" and text .. "  ·  " .. zone or text
end

---------------------------------------------------------------------------
-- Pantalla
---------------------------------------------------------------------------
local function BuildRing(f, size)
	local ring = CreateFrame("Frame", nil, f)
	ring:SetSize(size, size)
	local col = HUI.isAlegre and C.accent or C.text
	ring.full = ring:CreateTexture(nil, "ARTWORK")
	ring.full:SetTexture(ENSO)
	ring.full:SetAllPoints()
	ring.full:SetVertexColor(col[1], col[2], col[3], 1)
	local cd = CreateFrame("Cooldown", nil, ring)
	cd:SetAllPoints()
	cd:SetSwipeTexture(ENSO)
	cd:SetSwipeColor(col[1], col[2], col[3], 1)
	cd:SetReverse(true)
	cd:SetDrawEdge(false)
	cd:SetDrawBling(false)
	cd:SetHideCountdownNumbers(true)
	cd.noCooldownCount = true
	cd:SetScript("OnCooldownDone", function() ring.full:Show() end)
	ring.cd = cd
	function ring:Paint()
		if not HUI:Anim("brush") then
			cd:Hide()
			self.full:Show()
			return
		end
		self.full:Hide()
		cd:Show()
		cd:SetCooldown(GetTime() - PAINT * GAP, PAINT)
	end
	return ring
end

function RS:Build()
	local f = CreateFrame("Frame", "Enso_Rest", UIParent)
	f:Hide()
	f:SetFrameStrata("HIGH")
	f:SetFrameLevel(500)
	f:SetAllPoints(UIParent)
	local bg = f:CreateTexture(nil, "BACKGROUND")
	bg:SetPoint("TOPLEFT", -4, 4)
	bg:SetPoint("BOTTOMRIGHT", 4, -4)
	bg:SetTexture(M.white)
	bg:SetVertexColor(C.bg[1] * 0.7, C.bg[2] * 0.7, C.bg[3] * 0.7, 0.95)
	local size = math.floor(math.min(UIParent:GetHeight() * 0.60, UIParent:GetWidth() * 0.36))
	local gap = 70
	local ring = BuildRing(f, size)
	ring:SetPoint("CENTER", -(TEXT_W + gap) / 2, 0)
	self.ring = ring
	-- el personaje, por delante del trazo
	local m = CreateFrame("PlayerModel", nil, ring)
	m:SetSize(size * 0.62, size * 0.78)
	m:SetPoint("CENTER", 0, -size * 0.02)
	m:EnableMouse(false)
	self.model = m

	local box = CreateFrame("Frame", nil, f)
	box:SetSize(TEXT_W, 10)
	box:SetPoint("LEFT", ring, "RIGHT", gap, 0)
	self.box = box
	self.clock = HUI:CreateText(box, 64, C.text, true)
	self.clock:SetPoint("TOPLEFT")
	self.since = HUI:CreateText(box, 13, C.dim, true)
	self.since:SetPoint("TOPLEFT", 2, -78)
	self.since:SetWidth(TEXT_W)
	self.since:SetJustifyH("LEFT")
	self.rows = {}
	for i = 1, 4 do
		local r = CreateFrame("Frame", nil, box)
		r:SetSize(TEXT_W, 36)
		r:SetPoint("TOPLEFT", 0, -118 - (i - 1) * 36)
		local line = r:CreateTexture(nil, "ARTWORK")
		line:SetTexture(M.white)
		line:SetVertexColor(C.text[1], C.text[2], C.text[3], 0.16)
		line:SetPoint("TOPLEFT")
		line:SetPoint("TOPRIGHT")
		line:SetHeight(1)
		r.left = HUI:CreateText(r, 13, C.text, true)
		r.left:SetPoint("LEFT", 2, 0)
		r.right = HUI:CreateText(r, 13, C.dim, true)
		r.right:SetPoint("RIGHT", -2, 0)
		self.rows[i] = r
	end
	self.help = HUI:CreateText(box, 11, C.dim, true)
	self.help:SetText(L["Muévete o pulsa cualquier tecla para volver"])

	-- cualquier tecla cierra y sigue su camino (andar, hablar...), menos ESC:
	-- abriría además el menú del juego
	f:EnableKeyboard(true)
	f:SetScript("OnKeyDown", function(self, key)
		if not InCombatLockdown() then self:SetPropagateKeyboardInput(key ~= "ESCAPE") end
		if key ~= "PRINTSCREEN" then RS:Close() end
	end)
	f:EnableMouse(true)
	f:SetScript("OnMouseDown", function() RS:Close() end)
	f:SetScript("OnUpdate", function(self, dt)
		local a = math.min(1, (GetTime() - RS.shownAt) / FADE)
		if self:GetAlpha() ~= a then self:SetAlpha(a) end
		RS.wait = (RS.wait or 0) - dt
		if RS.wait <= 0 then
			RS.wait = 1
			RS:Refresh()
		end
	end)
	self.frame = f
end

function RS:Refresh()
	-- (12 horas si así está el reloj de la Data bar)
	local bar = HUI.modules.DataBar
	local h12 = bar and bar.Opt and bar:Opt("time", "fmt") == "12"
	self.clock:SetText(h12 and (date("%I:%M %p"):gsub("^0", "")) or date("%H:%M"))
	self.since:SetText(self:Since(GetTime()))
	local notes = self:Notes()
	for i, r in ipairs(self.rows) do
		local n = notes[i]
		r:SetShown(n ~= nil)
		if n then
			r.left:SetText(n[1])
			r.right:SetText(n[2])
			HUI:FitText(r.right, TEXT_W - r.left:GetStringWidth() - 24, 8)
		end
	end
	local y = 118 + #notes * 36
	self.help:ClearAllPoints()
	self.help:SetPoint("TOPLEFT", 2, -y - 12)
	self.box:SetHeight(y + 30)
end

function RS:CanShow()
	if InCombatLockdown() or not HUI.db.locked then return false end
	if IsInInstance and Plain((IsInInstance())) then return false end
	if CinematicFrame and CinematicFrame:IsShown() or MovieFrame and MovieFrame:IsShown() then return false end
	return true
end

-- sample: verla sin estar ausente. after: al cerrarse
function RS:Open(sample, after)
	if InCombatLockdown() then return HUI:Print(L["No disponible en combate."]) end
	if not self.frame then self:Build() end
	self.sample, self.after = sample, after
	if sample then self.t0 = GetTime() end
	self.shownAt, self.wait = GetTime(), 1
	self:Refresh()
	self.frame:SetAlpha(0)
	self.frame:Show()
	self.model:SetUnit("player")
	self.model:SetPortraitZoom(0)
	self.model:SetFacing(0.25)
	self.ring:Paint()
end

function RS:Close()
	if not (self.frame and self.frame:IsShown()) then return end
	self.frame:Hide()
	self.closed = true -- hasta la próxima ausencia
	local after = self.after
	self.sample, self.after = nil, nil
	if after then after() end
end

-- Ausente sí / no (PLAYER_FLAGS_CHANGED)
function RS:Check()
	local away = UnitIsAFK and Plain(UnitIsAFK("player")) == true
	if away and not self.away then
		self.away, self.closed, self.t0 = true, nil, GetTime()
		self.whispers = { n = 0, names = {} }
	elseif not away and self.away then
		self.away = nil
		if not self.sample then self:Close() end
	end
	if self.away and not self.closed and not (self.frame and self.frame:IsShown()) and self:CanShow() then self:Open() end
end

function RS:OnEvent(event, _, sender)
	if event == "PLAYER_FLAGS_CHANGED" then return self:Check() end
	if event == "CHAT_MSG_WHISPER" or event == "CHAT_MSG_BN_WHISPER" then
		if self.away then self:AddWhisper(sender) end
		return
	end
	self:Close() -- combate, moverse, comprobación o mazmorra lista
end

function RS:SetLive(on)
	if on then return self:Start() end
	self:Close()
	self.away = nil
	if self.ev then self.ev:UnregisterAllEvents() end
end

function RS:Start()
	self.ev = self.ev or CreateFrame("Frame")
	self.ev:SetScript("OnEvent", function(_, event, a1, a2) RS:OnEvent(event, a1, a2) end)
	self.ev:RegisterUnitEvent("PLAYER_FLAGS_CHANGED", "player")
	HUI:SafeRegister(self.ev, "PLAYER_REGEN_DISABLED", "PLAYER_STARTED_MOVING", "CHAT_MSG_WHISPER", "CHAT_MSG_BN_WHISPER",
		"READY_CHECK", "LFG_PROPOSAL_SHOW", "PLAYER_LEAVING_WORLD")
end

function RS:Enable() self:Start() end

HUI:RegisterCommand("descanso", L["ver la pantalla de descanso"], function() RS:Open(true) end)
