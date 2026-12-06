-- HardwareUI · FD-1 Registro de botín
--
--   ◆ ORO/HORA  12g 40s · SESIÓN 31g 05s     ← fila fija (opcional)
--   [ico] Linen Cloth  x6
--   [ico] 1g 20s
--   [ico] +250  Stormwind
--
-- Filas cortas con lo que ganas: objetos, dinero, reputación, monedas y
-- subidas de habilidad. Cada fila se desvanece a los pocos segundos; si
-- vuelves a ganar lo mismo, se suma en su fila. Los mensajes del chat se
-- leen con los textos del propio cliente (vale en cualquier idioma).
-- El dinero se mide con PLAYER_MONEY (no cuenta correo, comercio ni subasta).
-- Implementación propia (idea estudiada en EllesmereUI; sin copiar código).

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local FD = HUI:NewModule("LootFeed")

local W, ROW_H, MAX_ROWS = 230, 20, 7
local LIFE, FADE = 5, 1.2
local IsSecret = issecretvalue or function() return false end

local function Opt(k, default)
	local v = HUI.db.lootfeed and HUI.db.lootfeed[k]
	if v == nil then return default end
	return v
end

-- "Recibes botín: %s." → patrón de Lua con capturas
local function ToPattern(fmt)
	if not fmt then return nil end
	fmt = fmt:gsub("%%%d%$", "%%")              -- %1$s → %s
	fmt = fmt:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1")
	fmt = fmt:gsub("%%s", "(.+)"):gsub("%%d", "(%%d+)")
	return "^" .. fmt .. "$"
end

local ITEM_PATTERNS, REP_PATTERNS, SKILL_PATTERNS, CUR_PATTERNS = {}, {}, {}, {}
local function Add(list, g)
	local p = ToPattern(_G[g])
	if p then list[#list + 1] = { p = p, multi = g:find("MULTIPLE") ~= nil } end
end
for _, g in ipairs({ "LOOT_ITEM_SELF_MULTIPLE", "LOOT_ITEM_SELF", "LOOT_ITEM_PUSHED_SELF_MULTIPLE",
	"LOOT_ITEM_PUSHED_SELF", "LOOT_ITEM_CREATED_SELF_MULTIPLE", "LOOT_ITEM_CREATED_SELF" }) do Add(ITEM_PATTERNS, g) end
for _, g in ipairs({ "FACTION_STANDING_INCREASED", "FACTION_STANDING_INCREASED_ACH_BONUS" }) do Add(REP_PATTERNS, g) end
Add(SKILL_PATTERNS, "SKILL_RANK_UP")
for _, g in ipairs({ "CURRENCY_GAINED_MULTIPLE", "CURRENCY_GAINED" }) do Add(CUR_PATTERNS, g) end

local function MoneyText(m)
	local g, s, c = math.floor(m / 10000), math.floor(m / 100) % 100, m % 100
	if g > 0 then return string.format("%s|cffffd100g|r %02d|cffc7c7cfs|r", BreakUpLargeNumbers and BreakUpLargeNumbers(g) or g, s) end
	if s > 0 then return string.format("%d|cffc7c7cfs|r %02d|cffeda55fc|r", s, c) end
	return c .. "|cffeda55fc|r"
end

---------------------------------------------------------------------------
-- Filas
---------------------------------------------------------------------------
function FD:CreateRow()
	local r = CreateFrame("Frame", nil, self.frame)
	r:SetSize(W, ROW_H)
	r.icon = r:CreateTexture(nil, "ARTWORK")
	r.icon:SetSize(ROW_H - 4, ROW_H - 4)
	r.icon:SetPoint("LEFT", 2, 0)
	r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local bd = r:CreateTexture(nil, "BACKGROUND")
	bd:SetPoint("TOPLEFT", r.icon, -1, 1)
	bd:SetPoint("BOTTOMRIGHT", r.icon, 1, -1)
	bd:SetColorTexture(0, 0, 0, 0.8)
	r.text = HUI:CreateText(r, 11, C.text, true)
	r.text:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
	r.text:SetPoint("RIGHT", r, "RIGHT", -2, 0)
	r.text:SetJustifyH("LEFT")
	r.text:SetWordWrap(false)
	r:Hide()
	return r
end

function FD:Layout()
	local y = 0
	if self.gph:IsShown() then y = ROW_H + 2 end
	table.sort(self.active, function(a, b) return a.born > b.born end)
	for _, r in ipairs(self.active) do
		r:ClearAllPoints()
		r:SetPoint("TOPLEFT", self.frame, "TOPLEFT", 0, -y)
		y = y + ROW_H
	end
end

-- key: lo que se suma en la misma fila (objeto, moneda, facción…)
function FD:Push(key, icon, makeText, amount)
	local r = self.byKey[key]
	if r and r:IsShown() then
		r.amount = r.amount + (amount or 0)
	else
		r = table.remove(self.pool) or self:CreateRow()
		if #self.active >= MAX_ROWS then
			local oldest = self.active[#self.active]
			self:Release(oldest)
		end
		r.key, r.amount = key, amount or 0
		self.byKey[key] = r
		self.active[#self.active + 1] = r
	end
	r.icon:SetTexture(icon or 134400)
	r.makeText = makeText
	r.text:SetText(makeText(r.amount))
	r.born = GetTime()
	r:SetAlpha(1)
	r:Show()
	self:Layout()
end

function FD:Release(r)
	r:Hide()
	for i, a in ipairs(self.active) do
		if a == r then table.remove(self.active, i) break end
	end
	if self.byKey[r.key] == r then self.byKey[r.key] = nil end
	self.pool[#self.pool + 1] = r
end

---------------------------------------------------------------------------
-- Fuentes
---------------------------------------------------------------------------
function FD:OnLoot(msg)
	if not msg or IsSecret(msg) then return end
	for _, pt in ipairs(ITEM_PATTERNS) do
		local link, n = msg:match(pt.p)
		if link then
			n = tonumber(n) or 1
			local id = C_Item.GetItemInfoInstant(link)
			local icon = id and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id) or select(5, C_Item.GetItemInfoInstant(link))
			local q = id and C_Item.GetItemQualityByID and C_Item.GetItemQualityByID(id)
			if Opt("minQuality", 0) > (q or 1) then return end
			self:Push("i" .. (id or link), icon, function(a)
				return a > 1 and (link .. "  |cffaaaaaax" .. a .. "|r") or link
			end, n)
			return
		end
	end
end

function FD:OnFaction(msg)
	if not msg or IsSecret(msg) then return end
	for _, pt in ipairs(REP_PATTERNS) do
		local a, b = msg:match(pt.p)
		if a then
			-- (el orden de nombre y cantidad cambia según el texto)
			local name, n = a, tonumber(b)
			if not n then name, n = b, tonumber(a) end
			if name and n then
				self:Push("f" .. name, 236681, function(t)
					return string.format("|cff7fbfff+%d|r  %s", t, name)
				end, n)
			end
			return
		end
	end
end

function FD:OnSkill(msg)
	if not msg or IsSecret(msg) then return end
	for _, pt in ipairs(SKILL_PATTERNS) do
		local name, n = msg:match(pt.p)
		if name then
			self:Push("s" .. name, 136243, function()
				return string.format("%s  |cffffd100%s|r", name, n or "")
			end, 0)
			return
		end
	end
end

function FD:OnCurrency(msg)
	if not msg or IsSecret(msg) then return end
	for _, pt in ipairs(CUR_PATTERNS) do
		local link, n = msg:match(pt.p)
		if link then
			n = tonumber(n) or 1
			local id = C_CurrencyInfo and C_CurrencyInfo.GetCurrencyIDFromLink and C_CurrencyInfo.GetCurrencyIDFromLink(link)
			local info = id and C_CurrencyInfo.GetCurrencyInfo(id)
			self:Push("c" .. (id or link), info and info.iconFileID, function(a)
				return a > 1 and (link .. "  |cffaaaaaax" .. a .. "|r") or link
			end, n)
			return
		end
	end
end

-- Dinero: diferencia de PLAYER_MONEY (fuera de correo, comercio y subasta)
function FD:OnMoney()
	local now = GetMoney()
	local d = now - (self.money or now)
	self.money = now
	if d <= 0 or self.blockMoney then return end
	self.earned = self.earned + d
	self:Push("money", 133784, MoneyText, d)
	self:UpdateGPH()
end

function FD:UpdateGPH()
	local show = Opt("gph", true)
	self.gph:SetShown(show)
	if not show then return end
	local hours = math.max((GetTime() - self.start) / 3600, 1 / 60)
	local per = math.floor(self.earned / hours)
	self.gph.text:SetText(string.format("|cff%02x%02x%02x%s|r  %s/h  ·  %s  %s",
		C.accent[1] * 255, C.accent[2] * 255, C.accent[3] * 255, L["ORO"],
		MoneyText(per), L["SESIÓN"], MoneyText(self.earned)))
end

---------------------------------------------------------------------------
function FD:Build()
	local f = CreateFrame("Frame", "HardwareUI_LootFeed", UIParent)
	f:SetSize(W, ROW_H * (MAX_ROWS + 1))
	f:SetFrameStrata("MEDIUM")
	self.frame = f
	self.active, self.pool, self.byKey = {}, {}, {}
	self.start, self.earned = GetTime(), 0
	-- Fila fija de oro/hora (con su pequeño rombo de acento)
	local g = CreateFrame("Frame", nil, f)
	g:SetSize(W, ROW_H)
	g:SetPoint("TOPLEFT")
	local gem = g:CreateTexture(nil, "ARTWORK")
	gem:SetTexture(M.path .. [[Textures\diamond.tga]])
	gem:SetSize(9, 9)
	gem:SetPoint("LEFT", 5, 0)
	gem:SetVertexColor(unpack(C.accent))
	g.gem = gem
	g.text = HUI:CreateText(g, 10, C.text, true)
	g.text:SetPoint("LEFT", gem, "RIGHT", 9, 0)
	g:EnableMouse(true)
	g:SetScript("OnMouseUp", function(_, button)
		if button == "RightButton" and IsShiftKeyDown() then
			FD.start, FD.earned = GetTime(), 0
			FD:UpdateGPH()
		end
	end)
	g:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(L["Oro por hora"], 1, 1, 1)
		GameTooltip:AddLine(L["Dinero ganado esta sesión (botín, ventas, misiones)."], 0.6, 0.6, 0.6, true)
		GameTooltip:AddLine(L["Mayús + clic derecho: reiniciar"], 0.6, 0.6, 0.6)
		GameTooltip:Show()
	end)
	g:SetScript("OnLeave", GameTooltip_Hide)
	self.gph = g
	HUI:MakeMovable(f, "lootfeed", { "RIGHT", "RIGHT", -340, -140 }, { mouseOnlyUnlocked = true, label = "FD-1  ·  LOOT" })

	-- Desvanecer y reciclar filas
	f:SetScript("OnUpdate", function()
		local now = GetTime()
		for i = #FD.active, 1, -1 do
			local r = FD.active[i]
			local age = now - r.born
			if age > LIFE + FADE then
				FD:Release(r)
				FD:Layout()
			elseif age > LIFE then
				r:SetAlpha(1 - (age - LIFE) / FADE)
			end
		end
	end)
	C_Timer.NewTicker(30, function() FD:UpdateGPH() end)
	self:UpdateGPH()
end

function FD:Enable()
	HUI.db.lootfeed = HUI.db.lootfeed or {}
	self:Build()
	self.money = GetMoney()
	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "CHAT_MSG_LOOT", "CHAT_MSG_COMBAT_FACTION_CHANGE", "CHAT_MSG_SKILL", "CHAT_MSG_CURRENCY",
		"PLAYER_MONEY", "MAIL_SHOW", "MAIL_CLOSED", "TRADE_SHOW", "TRADE_CLOSED", "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED")
	ev:SetScript("OnEvent", function(_, event, msg)
		if event == "CHAT_MSG_LOOT" then pcall(FD.OnLoot, FD, msg)
		elseif event == "CHAT_MSG_COMBAT_FACTION_CHANGE" then pcall(FD.OnFaction, FD, msg)
		elseif event == "CHAT_MSG_SKILL" then pcall(FD.OnSkill, FD, msg)
		elseif event == "CHAT_MSG_CURRENCY" then pcall(FD.OnCurrency, FD, msg)
		elseif event == "PLAYER_MONEY" then FD:OnMoney()
		elseif event == "MAIL_SHOW" or event == "TRADE_SHOW" or event == "AUCTION_HOUSE_SHOW" then
			FD.blockMoney = true
		else
			FD.blockMoney = false
			FD.money = GetMoney()
		end
	end)
	HUI:RegisterCommand("loot", L["FD-1: /hui loot test · gph (oro/hora sí/no) · reset"], function(arg)
		arg = (arg or ""):lower()
		if arg == "gph" then
			HUI.db.lootfeed.gph = not Opt("gph", true)
			FD:UpdateGPH()
		elseif arg == "reset" then
			FD.start, FD.earned = GetTime(), 0
			FD:UpdateGPH()
		else
			FD:Push("test1", 134400, function(a) return "|cff1eff00[Item]|r  |cffaaaaaax" .. a .. "|r" end, 3)
			FD:Push("money", 133784, MoneyText, 12345)
		end
	end)
end
