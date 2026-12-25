-- Enso · Teclas para diálogos
--
-- Con la ventana de un PNJ abierta:
--   ESPACIO  → el botón principal: Aceptar · Continuar · Completar misión, o en
--              un diálogo la primera opción (una misión lista para entregar,
--              si no una nueva, si no la primera opción)
--   1-9, 0   → las opciones numeradas (diálogo, saludo de misiones y
--              recompensas a elegir); cada una muestra su número
-- No hace nada en combate, con Mayús/Ctrl/Alt ni escribiendo en el chat.
-- Fuera de esas ventanas el ESPACIO sigue siendo saltar.
-- Implementación propia (idea estudiada en EllesmereUI; sin copiar código).

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C = HUI.colors

local DK = HUI:NewModule("DialogKeys")

local labels = setmetatable({}, { __mode = "k" })

local function Shown(f) return f and f:IsShown() and f:IsVisible() end

local KEYNUM = {}
for i = 1, 9 do KEYNUM[tostring(i)] = i KEYNUM["NUMPAD" .. i] = i end
KEYNUM["0"], KEYNUM["NUMPAD0"] = 10, 10

---------------------------------------------------------------------------
-- Botones de cada ventana, en orden de arriba abajo
---------------------------------------------------------------------------
local function GossipButtons()
	local out = {}
	local gp = GossipFrame and GossipFrame.GreetingPanel
	local sb = gp and gp.ScrollBox
	if sb and sb.ForEachFrame then
		sb:ForEachFrame(function(fr)
			if fr:IsShown() and fr.IsObjectType and fr:IsObjectType("Button") and fr:IsEnabled() then
				local data = fr.GetElementData and fr:GetElementData()
				local t = data and data.buttonType
				-- (los títulos y separadores no son opciones)
				if t == nil or (GOSSIP_BUTTON_TYPE_TITLE == nil or t ~= GOSSIP_BUTTON_TYPE_TITLE)
					and (GOSSIP_BUTTON_TYPE_DIVIDER == nil or t ~= GOSSIP_BUTTON_TYPE_DIVIDER) then
					out[#out + 1] = fr
				end
			end
		end)
	else
		for i = 1, 32 do
			local b = _G["GossipTitleButton" .. i]
			if b and b:IsShown() then out[#out + 1] = b end
		end
	end
	table.sort(out, function(a, b) return (a:GetTop() or 0) > (b:GetTop() or 0) end)
	return out
end

local function GreetingButtons()
	local out = {}
	for i = 1, 32 do
		local b = _G["QuestTitleButton" .. i]
		if b and b:IsShown() then out[#out + 1] = b end
	end
	return out
end

local function RewardButtons()
	local out = {}
	local rf = QuestInfoRewardsFrame
	for _, b in ipairs(rf and rf.RewardButtons or {}) do
		if b:IsShown() and b.type == "choice" then out[#out + 1] = b end
	end
	table.sort(out, function(a, b)
		local at, bt = a:GetTop() or 0, b:GetTop() or 0
		if math.abs(at - bt) > 4 then return at > bt end
		return (a:GetLeft() or 0) < (b:GetLeft() or 0)
	end)
	return out
end

-- Lista numerada y botón principal de la ventana abierta
local function Current()
	if Shown(QuestFrame) then
		if Shown(QuestFrameDetailPanel) then return {}, QuestFrameAcceptButton end
		if Shown(QuestFrameProgressPanel) then return {}, QuestFrameCompleteButton end
		if Shown(QuestFrameRewardPanel) then return RewardButtons(), QuestFrameCompleteQuestButton end
		if Shown(QuestFrameGreetingPanel) then
			local list = GreetingButtons()
			return list, list[1]
		end
	end
	if Shown(GossipFrame) then
		local list = GossipButtons()
		-- primera: lista para entregar > nueva > la primera opción
		local main
		for _, b in ipairs(list) do
			local d = b.GetElementData and b:GetElementData()
			local info = d and d.info
			if info and info.isComplete then main = b break end
		end
		return list, main or list[1]
	end
	return nil
end

---------------------------------------------------------------------------
-- Números junto a cada opción
---------------------------------------------------------------------------
local function Label(b, n)
	local fs = labels[b]
	if not fs then
		fs = HUI:TacFont(HUI:CreateText(b, 11, C.accent, true), 12)
		fs:SetPoint("RIGHT", b, "LEFT", -1, 0)
		labels[b] = fs
	end
	if n then
		fs:SetText(n == 10 and "0" or tostring(n))
		fs:SetTextColor(unpack(C.accent))
		fs:Show()
	else
		fs:Hide()
	end
end

function DK:Refresh()
	for b, fs in pairs(labels) do fs:Hide() end
	local list = Current()
	if not list then return end
	for i, b in ipairs(list) do
		if i <= 10 then Label(b, i) end
	end
end

function DK:QueueRefresh()
	C_Timer.After(0.05, function() DK:Refresh() end)
	C_Timer.After(0.3, function() DK:Refresh() end)
end

---------------------------------------------------------------------------
-- Teclado
---------------------------------------------------------------------------
function DK:OnKey(key)
	if InCombatLockdown() or IsModifierKeyDown() then return false end
	local list, main = Current()
	if not list then return false end
	local n = KEYNUM[key]
	local target
	if key == "SPACE" then target = main
	elseif n then target = list[n] end
	if not (target and target:IsShown()) then return false end
	if target.IsEnabled and not target:IsEnabled() then return false end
	target:Click()
	self:QueueRefresh()
	return true
end

function DK:Enable()
	local kb = CreateFrame("Frame", "Enso_DialogKeys", UIParent)
	kb:SetFrameStrata("DIALOG")
	kb:EnableKeyboard(false)
	kb:SetScript("OnKeyDown", function(self, key)
		local handled = false
		local ok, res = pcall(DK.OnKey, DK, key)
		handled = ok and res
		if not InCombatLockdown() then self:SetPropagateKeyboardInput(not handled) end
	end)
	self.kb = kb
	-- Al entrar en combate (último momento en que se puede tocar) se suelta el
	-- teclado: si la ventana se cerraba ya en combate, la última tecla usada
	-- dejaba la propagación apagada y el juego no recibía ninguna hasta salir.
	local function Sync(_, event)
		local open = event ~= "PLAYER_REGEN_DISABLED" and (Shown(QuestFrame) or Shown(GossipFrame))
		if not InCombatLockdown() then
			kb:EnableKeyboard(open and true or false)
			kb:SetPropagateKeyboardInput(true)
		end
		if open then DK:QueueRefresh() end
	end
	for _, f in ipairs({ QuestFrame, GossipFrame }) do
		if f then
			f:HookScript("OnShow", Sync)
			f:HookScript("OnHide", Sync)
		end
	end
	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "GOSSIP_SHOW", "QUEST_GREETING", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE",
		"GOSSIP_CLOSED", "QUEST_FINISHED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED")
	ev:SetScript("OnEvent", Sync)
end
