-- HardwareUI · FT-1 Aviso de amigos conectados (propio, no depende del de Blizzard)
--
--   ┌──────────────────────────────────┐
--   │ ■ FT-1  AMIGO CONECTADO           │   · amigos de Battle.net y del juego
--   │ ELDRIGAN                          │   · nombre con color de clase
--   │ Nv 60 Mago · Elwynn Forest        │   · nivel, clase y zona (o el juego)
--   └──────────────────────────────────┘   · clic = susurrar · se apila (máx. 3)
--
-- Va encima del chat (ChatAlertFrame, que Chat.lua coloca sobre CH-1).
-- El aviso de Blizzard sonaba pero no se veía; este no depende de él (el de
-- Blizzard no se toca: invitaciones, etc. siguen siendo suyos).
-- /hui toast        prueba · /hui toast on|off   activar / desactivar

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C = HUI.colors

local FT = HUI:NewModule("FriendToast")

local W, H = 250, 50
local SHOW_TIME, FADE = 6, 0.4
local MAX_SHOWN = 3

local IsSecret = issecretvalue or function() return false end
local function Plain(v) return v ~= nil and not IsSecret(v) end

local function On()
	local db = HUI.db.friendtoast
	return not (db and db.show == false)
end

---------------------------------------------------------------------------
-- Avisos
---------------------------------------------------------------------------
local pool, shown = {}, {}

local function Anchor()
	return ChatAlertFrame or UIParent
end

local function Layout()
	local prev
	for _, t in ipairs(shown) do
		t:ClearAllPoints()
		if prev then
			t:SetPoint("BOTTOMLEFT", prev, "TOPLEFT", 0, 4)
		elseif Anchor() == UIParent then
			t:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 20, 260)
		else
			t:SetPoint("BOTTOMLEFT", Anchor(), "BOTTOMLEFT", 0, 0)
		end
		prev = t
	end
end

local function Release(t)
	t:Hide()
	for i, s in ipairs(shown) do if s == t then table.remove(shown, i) break end end
	pool[#pool + 1] = t
	Layout()
end

local function Create()
	local t = CreateFrame("Button", nil, UIParent)
	t:SetSize(W, H)
	t:SetFrameStrata("DIALOG")
	t:SetClampedToScreen(true)
	HUI:CreateBackground(t)
	HUI:CreateBorder(t)
	t.led = HUI:CreateLED(t)
	t.led:SetPoint("TOPLEFT", 8, -8)
	t.head = HUI:CreateText(t, 9, C.dim, true)
	t.head:SetPoint("LEFT", t.led, "RIGHT", 6, 0)
	t.name = HUI:CreateText(t, 12, C.text, true)
	t.name:SetPoint("TOPLEFT", 8, -19)
	t.name:SetPoint("RIGHT", t, "RIGHT", -8, 0)
	t.name:SetJustifyH("LEFT")
	t.info = HUI:CreateText(t, 9, C.dim)
	t.info:SetPoint("TOPLEFT", 8, -35)
	t.info:SetPoint("RIGHT", t, "RIGHT", -8, 0)
	t.info:SetJustifyH("LEFT")
	t:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	t:SetScript("OnClick", function(self, button)
		if button == "LeftButton" and self.whisper then pcall(self.whisper) end
		Release(self)
	end)
	t:SetScript("OnEnter", function(self) self.hold = true self:SetAlpha(1) end)
	t:SetScript("OnLeave", function(self) self.hold = false self.left = math.max(self.left, 1.5) end)
	t:SetScript("OnUpdate", function(self, el)
		if self.hold then return end
		self.left = self.left - el
		if self.left <= 0 then
			Release(self)
		elseif self.left < FADE then
			self:SetAlpha(self.left / FADE)
		end
	end)
	return t
end

-- d = { online, name, color, info, whisper }
function FT:Show(d)
	if not On() then return end
	local t = table.remove(pool) or Create()
	t.led:SetState(d.online and "on" or "off")
	t.head:SetText(HUI:ShowCode("FT-1") .. "  " .. (d.online and L["AMIGO CONECTADO"] or L["AMIGO DESCONECTADO"]))
	t.name:SetText(d.name or "?")
	local col = d.color or C.text
	t.name:SetTextColor(col[1], col[2], col[3], d.online and 1 or 0.6)
	t.info:SetText(d.info or "")
	t.whisper = d.whisper
	t.left, t.hold = SHOW_TIME, false
	t:SetAlpha(1)
	table.insert(shown, 1, t)
	while #shown > MAX_SHOWN do Release(shown[#shown]) end
	Layout()
	t:Show()
	HUI:Sound("click")
end

---------------------------------------------------------------------------
-- Datos de cada tipo de amigo
---------------------------------------------------------------------------
local function ClassColor(className)
	if not Plain(className) or not LOCALIZED_CLASS_NAMES_MALE then return end
	for token, loc in pairs(LOCALIZED_CLASS_NAMES_MALE) do
		if loc == className or (LOCALIZED_CLASS_NAMES_FEMALE and LOCALIZED_CLASS_NAMES_FEMALE[token] == className) then
			local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[token]
			if c then return { c.r, c.g, c.b } end
		end
	end
end

local function Join(...)
	local out = {}
	for i = 1, select("#", ...) do
		local v = select(i, ...)
		if Plain(v) and v ~= "" then out[#out + 1] = v end
	end
	return table.concat(out, "  ·  ")
end

-- Battle.net
function FT:OnBNet(id, online)
	if not (C_BattleNet and C_BattleNet.GetAccountInfoByID) or not Plain(id) then return end
	local ok, acc = pcall(C_BattleNet.GetAccountInfoByID, id)
	if not ok or not acc then return end
	local g = acc.gameAccountInfo or {}
	local name = acc.accountName
	if not Plain(name) or name == "" then name = acc.battleTag end
	local color, info
	if online and g.clientProgram == "WoW" and Plain(g.characterName) and g.characterName ~= "" then
		color = ClassColor(g.className)
		local lvl = Plain(g.characterLevel) and g.characterLevel and g.characterLevel > 0 and (L["Nv "] .. g.characterLevel) or nil
		info = Join(g.characterName, lvl, g.className, g.areaName)
	elseif online and Plain(g.clientProgram) and g.clientProgram ~= "" and g.clientProgram ~= "App" and g.clientProgram ~= "BSAp" then
		info = Plain(g.richPresence) and g.richPresence ~= "" and g.richPresence or g.clientProgram
	elseif online then
		info = "Battle.net"
	end
	self:Show({
		online = online, name = name, color = color, info = info,
		whisper = acc.accountName and ChatFrame_SendBNetTell and function() ChatFrame_SendBNetTell(acc.accountName) end,
	})
end

-- Amigos del juego: se reconocen por el mensaje del sistema
local function Pattern(fmt)
	if type(fmt) ~= "string" then return end
	fmt = fmt:gsub("%%%d%$", "%%")                       -- %1$s → %s
	fmt = fmt:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1") -- caracteres mágicos
	fmt = fmt:gsub("%%s", "(.-)"):gsub("%%d", "%%d+")
	return "^" .. fmt .. "$"
end
local P_ONLINE, P_OFFLINE = Pattern(ERR_FRIEND_ONLINE_SS), Pattern(ERR_FRIEND_OFFLINE_S)

local function FriendInfo(name)
	if not (C_FriendList and C_FriendList.GetFriendInfo) then return end
	local ok, f = pcall(C_FriendList.GetFriendInfo, name)
	if ok then return f end
end

function FT:OnSystem(msg)
	if not Plain(msg) then return end
	local online, name = true, nil
	if P_ONLINE then
		local a, b = msg:match(P_ONLINE)
		name = b or a
	end
	if not name and P_OFFLINE then
		name = msg:match(P_OFFLINE)
		online = false
	end
	if not name or name == "" then return end
	local f = FriendInfo(name)
	if not f then return end -- solo amigos (no la hermandad)
	local lvl = f.level and f.level > 0 and (L["Nv "] .. f.level) or nil
	self:Show({
		online = online, name = name:upper(), color = online and ClassColor(f.className),
		info = online and Join(lvl, f.className, f.area) or nil,
		whisper = ChatFrame_SendTell and function() ChatFrame_SendTell(name) end,
	})
end

---------------------------------------------------------------------------
-- Arranque
---------------------------------------------------------------------------
function FT:Enable()
	HUI.db.friendtoast = HUI.db.friendtoast or {}
	local f = CreateFrame("Frame")
	for _, ev in ipairs({ "BN_FRIEND_ACCOUNT_ONLINE", "BN_FRIEND_ACCOUNT_OFFLINE", "CHAT_MSG_SYSTEM" }) do
		pcall(f.RegisterEvent, f, ev)
	end
	local ready = false -- al entrar llegan avisos de todos los que ya estaban
	C_Timer.After(10, function() ready = true end)
	f:SetScript("OnEvent", function(_, event, a1)
		if not ready then return end
		if event == "CHAT_MSG_SYSTEM" then
			pcall(FT.OnSystem, FT, a1)
		else
			pcall(FT.OnBNet, FT, a1, event == "BN_FRIEND_ACCOUNT_ONLINE")
		end
	end)
end

-- /hui toast [on|off]: prueba / activar / desactivar
HUI:RegisterCommand("toast", L["aviso de amigos: /hui toast [on|off]"], function(arg)
	HUI.db.friendtoast = HUI.db.friendtoast or {}
	if arg == "off" then
		HUI.db.friendtoast.show = false
		return HUI:Print(L["FT-1: aviso de amigos desactivado."])
	elseif arg == "on" then
		HUI.db.friendtoast.show = true
		HUI:Print(L["FT-1: aviso de amigos activado."])
	end
	if not On() then return HUI:Print(L["FT-1 está desactivado: /hui toast on"]) end
	local _, cls = UnitClass("player")
	local c = cls and RAID_CLASS_COLORS and RAID_CLASS_COLORS[cls]
	FT:Show({
		online = true, name = (UnitName("player") or "?"):upper(), color = c and { c.r, c.g, c.b },
		info = Join(L["Nv "] .. (UnitLevel("player") or 0), UnitClass("player"), GetZoneText and GetZoneText()),
	})
end)
