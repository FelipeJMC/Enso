-- HardwareUI · QA-1 Misiones automáticas
--
-- Al hablar con un PNJ:
--   · acepta las misiones que ofrece y entrega las que ya están completas
--   · en el saludo / diálogo elige primero las completas y luego las nuevas
--   · una sola recompensa (o ninguna): entrega sola
--   · varias recompensas: NO elige por ti (puede que quieras la pieza de
--     equipo); marca con una moneda la que más vale en el vendedor y espera
--     tu clic
-- Mantén MAYÚS al hablar con el PNJ para hacerlo a mano.
-- No acepta misiones de nivel bajo (grises) y nunca entrega si la misión pide
-- oro. Configuración > UTILITIES.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L

local QA = HUI:NewModule("Quests")

local function On(k)
	local db = HUI.db.quests
	return not (db and db[k] == false)
end

local function Paused() return IsShiftKeyDown() end

---------------------------------------------------------------------------
-- Saludo de misiones (PNJ antiguos) y diálogo (gossip)
---------------------------------------------------------------------------
function QA:Greeting()
	if Paused() then return end
	if On("turnIn") then
		for i = 1, (GetNumActiveQuests and GetNumActiveQuests() or 0) do
			local _, complete = GetActiveTitle(i)
			if complete then return SelectActiveQuest(i) end
		end
	end
	if On("accept") then
		for i = 1, (GetNumAvailableQuests and GetNumAvailableQuests() or 0) do
			local trivial = GetAvailableQuestInfo and select(1, GetAvailableQuestInfo(i))
			if not trivial then return SelectAvailableQuest(i) end
		end
	end
end

function QA:Gossip()
	if Paused() or not C_GossipInfo then return end
	if On("turnIn") then
		for _, q in ipairs(C_GossipInfo.GetActiveQuests() or {}) do
			if q.isComplete and q.questID then return C_GossipInfo.SelectActiveQuest(q.questID) end
		end
	end
	if On("accept") then
		for _, q in ipairs(C_GossipInfo.GetAvailableQuests() or {}) do
			if not q.isTrivial and q.questID then return C_GossipInfo.SelectAvailableQuest(q.questID) end
		end
	end
end

---------------------------------------------------------------------------
-- Detalle (aceptar), progreso (continuar) y recompensa (entregar)
---------------------------------------------------------------------------
function QA:Detail()
	if Paused() or not On("accept") then return end
	if QuestGetAutoAccept and QuestGetAutoAccept() then
		if AcknowledgeAutoAcceptQuest then AcknowledgeAutoAcceptQuest() end
	else
		AcceptQuest()
	end
end

function QA:Progress()
	if Paused() or not On("turnIn") then return end
	if IsQuestCompletable() then CompleteQuest() end
end

-- La recompensa a elegir que más vale en el vendedor (nil si falta info)
local function BestChoice(n)
	local best, bestValue = nil, -1
	for i = 1, n do
		local link = GetQuestItemLink("choice", i)
		if not link then return nil end
		local price = select(11, C_Item.GetItemInfo(link))
		if not price then return nil end
		local count = select(3, GetQuestItemInfo("choice", i)) or 1
		if price * count > bestValue then best, bestValue = i, price * count end
	end
	return best
end

function QA:MarkBest(i)
	local b = QuestInfo_GetRewardButton and QuestInfo_GetRewardButton(QuestInfoFrame.rewardsFrame, i)
	if not b then return end
	if not self.coin then
		self.coin = UIParent:CreateTexture(nil, "OVERLAY")
		self.coin:SetSize(14, 14)
		self.coin:SetTexture([[Interface\MoneyFrame\UI-GoldIcon]])
	end
	self.coin:SetParent(b)
	self.coin:SetDrawLayer("OVERLAY", 7)
	self.coin:ClearAllPoints()
	self.coin:SetPoint("TOPRIGHT", b.Icon or b, "TOPRIGHT", 2, 2)
	self.coin:Show()
end

function QA:Complete()
	if self.coin then self.coin:Hide() end
	local n = GetNumQuestChoices() or 0
	if n > 1 then
		local best = BestChoice(n)
		if best then self:MarkBest(best) end
		return
	end
	if Paused() or not On("turnIn") then return end
	if (GetQuestMoneyToGet and GetQuestMoneyToGet() or 0) > 0 then return end
	GetQuestReward(n)
end

function QA:Enable()
	HUI.db.quests = HUI.db.quests or {}
	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "QUEST_GREETING", "GOSSIP_SHOW", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE")
	ev:SetScript("OnEvent", function(_, event)
		if event == "QUEST_GREETING" then QA:Greeting()
		elseif event == "GOSSIP_SHOW" then QA:Gossip()
		elseif event == "QUEST_DETAIL" then QA:Detail()
		elseif event == "QUEST_PROGRESS" then QA:Progress()
		elseif event == "QUEST_COMPLETE" then QA:Complete() end
	end)
end
