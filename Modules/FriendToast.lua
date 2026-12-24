-- Enso · FT-1 Aviso de amigos conectados (propio, no depende del de Blizzard)
--
--   ┌──────────────────────────────────┐
--   │ ■ FT-1  AMIGO CONECTADO           │   · amigos de Battle.net y del juego
--   │ ELDRIGAN                          │   · nombre con color de clase
--   │ Nv 60 Mago · Elwynn Forest        │   · nivel, clase y zona (o el juego)
--   └──────────────────────────────────┘   · clic = susurrar · se apila (máx. 3)
--
-- Un diseño por estilo (2026-12-12): TÁCTICO (LED y código, franja de
-- clase), ALEGRE (etiqueta rosa, burbuja redonda con el icono de clase) y
-- ESTELAR (pestaña ámbar, icono con filete cian, franja de clase).
-- Tamaño: db.friendtoast.scale (UTILIDADES).
-- Va encima del chat (ChatAlertFrame, que Chat.lua coloca sobre CH-1).
-- Mientras está activo, el aviso de Blizzard de amigos que se conectan o
-- se desconectan se apaga (CVars showToastOnline/Offline y sus eventos);
-- se devuelve como estaba al desactivar FT-1. Invitaciones y solicitudes
-- siguen siendo de Blizzard.
-- /enso toast        prueba · /enso toast on|off   activar / desactivar

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local FT = HUI:NewModule("FriendToast")

local SHOW_TIME, FADE = 6, 0.4
local MAX_SHOWN = 3

local IsSecret = issecretvalue or function() return false end
local function Plain(v) return v ~= nil and not IsSecret(v) end

local function On()
	local db = HUI.db.friendtoast
	return not (db and db.show == false)
end

local function Look()
	if HUI.isAlegre then return "ALEGRE" end
	if HUI.isEstelar then return "ESTELAR" end
	return "TACTICAL"
end

-- Medidas de cada estilo. lift = lo que la etiqueta sobresale por arriba
local DIMS = {
	TACTICAL = { w = 250, h = 50, lift = 0 },
	ALEGRE   = { w = 260, h = 60, lift = 5 },
	ESTELAR  = { w = 260, h = 58, lift = 9 },
}

function FT:Scale()
	local db = HUI.db.friendtoast
	return (db and db.scale) or 1
end

---------------------------------------------------------------------------
-- Aviso de Blizzard (Battle.net): apagado mientras FT-1 está activo
---------------------------------------------------------------------------
local CVARS = { "showToastOnline", "showToastOffline" }
local EVENTS = { "BN_FRIEND_ACCOUNT_ONLINE", "BN_FRIEND_ACCOUNT_OFFLINE" }
local GetCV = (C_CVar and C_CVar.GetCVar) or GetCVar
local SetCV = (C_CVar and C_CVar.SetCVar) or SetCVar

-- Los valores originales van en db.friendBlizz (común a los 3 estilos:
-- db.friendtoast es de cada estilo y al cambiar de estilo se perderían)
function FT:SyncBlizzard()
	local on = On()
	for _, cv in ipairs(CVARS) do
		local ok, cur = pcall(GetCV, cv)
		if ok and cur ~= nil then
			local saved = HUI.db.friendBlizz
			if on then
				if cur ~= "0" then
					HUI.db.friendBlizz = saved or {}
					HUI.db.friendBlizz[cv] = cur
					pcall(SetCV, cv, "0")
				end
			elseif saved and saved[cv] then
				pcall(SetCV, cv, saved[cv])
				saved[cv] = nil
			end
		end
	end
	-- por si el cliente no mira las CVars: sin los eventos no hay aviso
	local tf = _G.BNToastFrame
	if tf then
		for _, ev in ipairs(EVENTS) do
			if on then pcall(tf.UnregisterEvent, tf, ev) else pcall(tf.RegisterEvent, tf, ev) end
		end
	end
end

---------------------------------------------------------------------------
-- Avisos
---------------------------------------------------------------------------
local pool, shown = {}, {}

-- Soporte movible (MOVE UI, clave "friendtoast"): los avisos son hijos
-- suyos y se apilan hacia arriba desde su esquina inferior izquierda.
-- Su tamaño es el de un aviso; la rueda en MOVE UI escala todo el grupo.
local holder

local function SizeHolder()
	if not holder then return end
	local dm, s = DIMS[Look()], FT:Scale()
	holder:SetSize(dm.w * s, dm.h * s)
end

local function Layout()
	local prev
	local lift = DIMS[Look()].lift
	for _, t in ipairs(shown) do
		t:ClearAllPoints()
		if prev then
			t:SetPoint("BOTTOMLEFT", prev, "TOPLEFT", 0, 4 + lift)
		elseif holder then
			t:SetPoint("BOTTOMLEFT", holder, "BOTTOMLEFT", 0, 0)
		else
			t:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 20, 260)
		end
		prev = t
	end
end

-- Por defecto donde iba antes: encima del chat (ChatAlertFrame)
local function DefaultPos()
	local caf = _G.ChatAlertFrame
	local l, b = caf and caf:GetLeft(), caf and caf:GetBottom()
	if l and b then
		local k = caf:GetEffectiveScale() / (UIParent:GetEffectiveScale() * ((HUI.db.style and HUI.db.style.uiScale) or 1))
		return { "BOTTOMLEFT", "BOTTOMLEFT", math.floor(l * k + 0.5), math.floor(b * k + 0.5) }
	end
	return { "BOTTOMLEFT", "BOTTOMLEFT", 20, 260 }
end

function FT:BuildHolder()
	if holder then return end
	holder = CreateFrame("Frame", "Enso_FriendToast", UIParent)
	holder:SetFrameStrata("MEDIUM")
	SizeHolder()
	HUI:MakeMovable(holder, "friendtoast", DefaultPos(),
		{ mouseOnlyUnlocked = true, label = "FT-1  ·  " .. L["AVISO DE AMIGOS"] })
	for _, t in ipairs(pool) do t:SetParent(holder) end
	for _, t in ipairs(shown) do t:SetParent(holder) end
	Layout()
end

local function Release(t)
	t:Hide()
	for i, s in ipairs(shown) do if s == t then table.remove(shown, i) break end end
	pool[#pool + 1] = t
	Layout()
end

-- Icono de clase (o el glifo de amigos si no hay clase)
local CLASS_TEX = [[Interface\TargetingFrame\UI-Classes-Circles]]
local function SetClassIcon(tex, token, glyph)
	if token and HUI:CustomClassIcon(tex, token) then return true end
	local tc = token and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[token]
	if tc then
		tex:SetTexture(CLASS_TEX)
		tex:SetTexCoord(tc[1], tc[2], tc[3], tc[4])
		tex:SetVertexColor(1, 1, 1, 1)
		return true
	end
	tex:SetTexture(glyph)
	tex:SetTexCoord(0, 1, 0, 1)
	return false
end

local Builders = {}

-- TÁCTICO: LED + código, nombre, datos; franja fina del color de clase
function Builders.TACTICAL(t, d)
	t.led = HUI:CreateLED(t)
	t.led:SetPoint("TOPLEFT", 10, -8)
	t.head = HUI:CreateText(t, 9, C.dim, true)
	t.head:SetPoint("LEFT", t.led, "RIGHT", 6, 0)
	t.name = HUI:CreateText(t, 12, C.text, true)
	t.name:SetPoint("TOPLEFT", 10, -19)
	t.info = HUI:CreateText(t, 9, C.dim)
	t.info:SetPoint("TOPLEFT", 10, -35)
	t.stripe = t:CreateTexture(nil, "ARTWORK")
	t.stripe:SetTexture(M.white)
	t.stripe:SetPoint("TOPLEFT", 2, -2)
	t.stripe:SetPoint("BOTTOMLEFT", 2, 2)
	t.stripe:SetWidth(2)
	function t:SetHead(online)
		self.head:SetText(HUI:ShowCode("FT-1") .. "  " .. (online and L["AMIGO CONECTADO"] or L["AMIGO DESCONECTADO"]))
	end
end

-- ALEGRE: etiqueta rosa arriba, burbuja redonda con aro de clase
function Builders.ALEGRE(t, d)
	local tag, fs = HUI:AlegreTag(t, "FT-1")
	t.tag, t.head = tag, fs
	local bub = CreateFrame("Frame", nil, t)
	bub:SetSize(32, 32)
	bub:SetPoint("TOPLEFT", 10, -21)
	t.ring = bub:CreateTexture(nil, "BACKGROUND")
	t.ring:SetTexture(M.path .. [[Textures\port_circle.tga]])
	t.ring:SetAllPoints()
	t.icon = bub:CreateTexture(nil, "ARTWORK")
	t.icon:SetPoint("TOPLEFT", 2, -2)
	t.icon:SetPoint("BOTTOMRIGHT", -2, 2)
	local im = bub:CreateMaskTexture()
	im:SetTexture(M.circleMask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	im:SetAllPoints(t.icon)
	t.icon:AddMaskTexture(im)
	t.glyph = M.path .. [[Textures\Alegre\g_users.tga]]
	t.led = HUI:CreateLED(t, 7)
	t.led:SetPoint("TOPRIGHT", -10, -10)
	t.name = HUI:CreateText(t, 13, C.text, true)
	t.name:SetPoint("TOPLEFT", bub, "TOPRIGHT", 9, -1)
	t.info = HUI:CreateText(t, 10, { 0.86, 0.84, 0.95, 1 })
	t.info:SetPoint("BOTTOMLEFT", bub, "BOTTOMRIGHT", 9, 2)
	function t:SetHead(online)
		self.head:SetText(online and L["Amigo conectado"] or L["Amigo desconectado"])
	end
end

-- ESTELAR: pestaña ámbar, franja de clase, icono cuadrado con filete cian
function Builders.ESTELAR(t, d)
	local tag, fs = HUI:EstelarTag(t, "FT-1")
	t.tag, t.head = tag, fs
	t.stripe = t:CreateTexture(nil, "ARTWORK")
	t.stripe:SetTexture(M.white)
	t.stripe:SetPoint("TOPLEFT", 3, -14)
	t.stripe:SetPoint("BOTTOMLEFT", 3, 6)
	t.stripe:SetWidth(2)
	local ih = CreateFrame("Frame", nil, t)
	ih:SetSize(30, 30)
	ih:SetPoint("TOPLEFT", 12, -18)
	local edge = ih:CreateTexture(nil, "BACKGROUND")
	edge:SetAllPoints()
	edge:SetTexture(M.white)
	edge:SetVertexColor(C.border[1], C.border[2], C.border[3], 0.7)
	local inner = ih:CreateTexture(nil, "BORDER")
	inner:SetPoint("TOPLEFT", 1, -1)
	inner:SetPoint("BOTTOMRIGHT", -1, 1)
	inner:SetTexture(M.white)
	inner:SetVertexColor(0.024, 0.063, 0.11, 1)
	t.icon = ih:CreateTexture(nil, "ARTWORK")
	t.icon:SetPoint("TOPLEFT", 2, -2)
	t.icon:SetPoint("BOTTOMRIGHT", -2, 2)
	t.glyph = M.path .. [[Textures\Estelar\g_users.tga]]
	t.glyphCol = C.border
	t.led = HUI:CreateLED(t)
	t.led:SetPoint("TOPRIGHT", -10, -12)
	t.name = HUI:CreateText(t, 12, C.text, true)
	t.name:SetPoint("TOPLEFT", ih, "TOPRIGHT", 9, -1)
	t.info = HUI:CreateText(t, 10, { 0.62, 0.85, 0.97, 1 })
	t.info:SetPoint("BOTTOMLEFT", ih, "BOTTOMRIGHT", 9, 2)
	t.upper = true
	function t:SetHead(online)
		self.head:SetText(online and L["AMIGO CONECTADO"] or L["AMIGO DESCONECTADO"])
	end
end

local function Create()
	local look = Look()
	local dm = DIMS[look]
	local t = CreateFrame("Button", nil, holder or UIParent)
	t:SetSize(dm.w, dm.h)
	t:SetFrameStrata("DIALOG")
	t:SetClampedToScreen(true)
	HUI:CreateBackground(t)
	HUI:CreateBorder(t)
	Builders[look](t)
	t:Hide() -- recién creado está visible: sin esto el primero no haría OnShow
	HUI:FadeOnShow(t)
	t.name:SetPoint("RIGHT", t, "RIGHT", -22, 0)
	t.name:SetJustifyH("LEFT")
	t.info:SetPoint("RIGHT", t, "RIGHT", -10, 0)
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

-- d = { online, name, color, token, info, whisper }
-- Avisos de chat (CH-1, 2026-12-12): head (texto de cabecera), headCol
-- (color de la etiqueta), led, key (mismo remitente = se actualiza el
-- aviso), time, force (aunque FT-1 esté apagado), silent, noUpper
function FT:Show(d)
	if not d.force and not On() then return end
	local t
	if d.key then
		for i, s in ipairs(shown) do
			if s.key == d.key then t = table.remove(shown, i) break end
		end
	end
	t = t or table.remove(pool) or Create()
	t.key = d.key
	t:SetScale(self:Scale())
	t.led:SetState(d.led or (d.online and "on" or "off"))
	if d.head then t.head:SetText(d.head) else t:SetHead(d.online) end
	if t.tag then
		local hc = d.headCol or HUI.TAG_FAMILY.social
		if t.tag.bg and HUI.isAlegre then t.tag.bg:SetVertexColor(hc[1], hc[2], hc[3], 1) end
		if t.tag.top then local tc = d.headCol or C.border t.tag.top:SetVertexColor(tc[1], tc[2], tc[3], 1) end
	end
	local name = d.name or "?"
	t.name:SetText((t.upper and not d.noUpper) and HUI:SafeUpper(name) or name)
	local col = d.color or C.text
	local a = d.online and 1 or 0.6
	t.name:SetTextColor(col[1], col[2], col[3], a)
	if t.stripe then
		local sc = d.color or C.dim
		t.stripe:SetVertexColor(sc[1], sc[2], sc[3], a)
	end
	if t.ring then
		local rc = d.color or HUI.TAG_FAMILY.social
		t.ring:SetVertexColor(rc[1], rc[2], rc[3], 1)
	end
	if t.icon then
		local isClass = SetClassIcon(t.icon, d.token, t.glyph)
		if not isClass then
			local gc = t.glyphCol or { 1, 1, 1 }
			t.icon:SetVertexColor(gc[1], gc[2], gc[3], 1)
		end
		t.icon:SetDesaturated(not d.online)
		t.icon:SetAlpha(d.online and 1 or 0.6)
	end
	t.info:SetText(d.info or "")
	t.whisper = d.whisper
	t.left, t.hold = d.time or SHOW_TIME, false
	t:SetAlpha(1)
	table.insert(shown, 1, t)
	while #shown > MAX_SHOWN do Release(shown[#shown]) end
	Layout()
	t:Show()
	if not d.silent then HUI:Sound("click") end
end

-- Tamaño en vivo (UTILIDADES)
function FT:ApplyScale()
	local s = self:Scale()
	for _, t in ipairs(shown) do t:SetScale(s) end
	for _, t in ipairs(pool) do t:SetScale(s) end
	SizeHolder()
end

---------------------------------------------------------------------------
-- Datos de cada tipo de amigo
---------------------------------------------------------------------------
-- Nombre de clase (traducido) → token en inglés
local function ClassToken(className)
	if not Plain(className) or not LOCALIZED_CLASS_NAMES_MALE then return end
	for token, loc in pairs(LOCALIZED_CLASS_NAMES_MALE) do
		if loc == className or (LOCALIZED_CLASS_NAMES_FEMALE and LOCALIZED_CLASS_NAMES_FEMALE[token] == className) then
			return token
		end
	end
end

local function TokenColor(token)
	local c = token and RAID_CLASS_COLORS and RAID_CLASS_COLORS[token]
	if c then return { c.r, c.g, c.b } end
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
	local color, info, token
	if online and g.clientProgram == "WoW" and Plain(g.characterName) and g.characterName ~= "" then
		token = ClassToken(g.className)
		color = TokenColor(token)
		local lvl = Plain(g.characterLevel) and g.characterLevel and g.characterLevel > 0 and (L["Nv "] .. g.characterLevel) or nil
		info = Join(g.characterName, lvl, g.className, g.areaName)
	elseif online and Plain(g.clientProgram) and g.clientProgram ~= "" and g.clientProgram ~= "App" and g.clientProgram ~= "BSAp" then
		info = Plain(g.richPresence) and g.richPresence ~= "" and g.richPresence or g.clientProgram
	elseif online then
		info = "Battle.net"
	end
	self:Show({
		online = online, name = name, color = color, token = token, info = info,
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
	local token = ClassToken(f.className)
	self:Show({
		online = online, name = HUI.isAlegre and name or name:upper(), token = token,
		color = online and TokenColor(token),
		info = online and Join(lvl, f.className, f.area) or nil,
		whisper = ChatFrame_SendTell and function() ChatFrame_SendTell(name) end,
	})
end

---------------------------------------------------------------------------
-- Arranque
---------------------------------------------------------------------------
function FT:Enable()
	HUI.db.friendtoast = HUI.db.friendtoast or {}
	self:SyncBlizzard()
	self:BuildHolder()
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

-- /enso toast [on|off]: prueba / activar / desactivar
HUI:RegisterCommand("toast", L["aviso de amigos: /enso toast [on|off]"], function(arg)
	HUI.db.friendtoast = HUI.db.friendtoast or {}
	if arg == "off" or arg == "on" then
		FT:SetOn(arg == "on")
		if arg == "off" then return HUI:Print(L["FT-1: aviso de amigos desactivado."]) end
		HUI:Print(L["FT-1: aviso de amigos activado."])
	end
	if not On() then return HUI:Print(L["FT-1 está desactivado: /enso toast on"]) end
	FT:Test()
end)

-- Activar / desactivar (también desde UTILIDADES): el aviso de Blizzard
-- vuelve como estaba al desactivarlo
function FT:SetOn(v)
	HUI.db.friendtoast = HUI.db.friendtoast or {}
	HUI.db.friendtoast.show = v and true or false
	self:SyncBlizzard()
end
function FT:IsOn() return On() end

-- Aviso de prueba con tu personaje
function FT:Test()
	if not On() then return HUI:Print(L["FT-1 está desactivado: /enso toast on"]) end
	local _, cls = UnitClass("player")
	local name = UnitName("player") or "?"
	self:Show({
		online = true, name = HUI.isAlegre and name or name:upper(), token = cls, color = TokenColor(cls),
		info = Join(L["Nv "] .. (UnitLevel("player") or 0), UnitClass("player"), GetZoneText and GetZoneText()),
	})
end
