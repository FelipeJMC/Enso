-- Enso · TH-1 Amenaza (solo WoW Forever)
--
--  ● TH-1 THREAT              Defias Thug
--  ▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬▬ Tanque      100%
--  ▬▬▬▬▬▬▬▬▬▬▬▬▬    Tú           82%   ← en acento si te acercas a quitarle el aggro
--  ▬▬▬▬▬▬▬          Mascota      40%
--
-- Amenaza de todo el grupo (y mascotas) sobre tu objetivo; si tu objetivo es
-- amistoso, sobre lo que él ataca (un sanador mirando al tanque). En Forever
-- la API de amenaza es legible; si algún valor llega secreto se salta.
-- Se ve en combate con datos; fuera de combate se oculta.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

if not HUI.IS_FOREVER then return end

local TH = HUI:NewModule("Threat")

local W, ROW, MAXROWS = 230, 16, 8
local IsSecret = issecretvalue or function() return false end
local function Readable(v) return v ~= nil and not IsSecret(v) end

local function Source()
	if UnitExists("target") and UnitCanAttack("player", "target") then return "target" end
	if UnitExists("targettarget") and UnitCanAttack("player", "targettarget") then return "targettarget" end
end

local function Units()
	local out = { "player", "pet" }
	if IsInRaid() then
		out = {}
		for i = 1, GetNumGroupMembers() do out[#out + 1] = "raid" .. i out[#out + 1] = "raidpet" .. i end
	else
		for i = 1, GetNumSubgroupMembers() do out[#out + 1] = "party" .. i out[#out + 1] = "partypet" .. i end
	end
	return out
end

function TH:Collect(mob)
	local list = {}
	for _, u in ipairs(Units()) do
		if UnitExists(u) then
			local ok, tanking, _, scaled, rawPct, raw = pcall(UnitDetailedThreatSituation, u, mob)
			if ok and Readable(raw) and Readable(scaled) and raw > 0 then
				local owner = u:gsub("pet", "")
				if owner == "" then owner = "player" end
				local isPet = u:find("pet") ~= nil
				local _, class = UnitClass(isPet and owner or u)
				if not Readable(class) then class = nil end -- (nunca clave secreta)
				local me = UnitIsUnit(u, "player")
				if not Readable(me) then me = (u == "player") end
				list[#list + 1] = {
					unit = u, name = UnitName(u) or "?", raw = raw, scaled = scaled,
					pct = (Readable(tanking) and tanking) and 100 or (Readable(rawPct) and rawPct or 0),
					tanking = Readable(tanking) and tanking, me = me, class = class, pet = isPet,
				}
			end
		end
	end
	table.sort(list, function(a, b) return a.raw > b.raw end)
	return list
end

---------------------------------------------------------------------------
-- Panel
---------------------------------------------------------------------------
local function NewRow(p, i)
	local r = CreateFrame("Frame", nil, p)
	r:SetSize(W - 12, ROW - 2)
	r:SetPoint("TOPLEFT", 6, -22 - (i - 1) * ROW)
	local bg = r:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetTexture(M.white)
	bg:SetVertexColor(unpack(C.bgHi))
	r.bar = r:CreateTexture(nil, "ARTWORK")
	r.bar:SetPoint("TOPLEFT")
	r.bar:SetPoint("BOTTOMLEFT")
	r.bar:SetTexture(M.white)
	r.name = HUI:CreateText(r, 9, C.text, true)
	r.name:SetPoint("LEFT", 4, 0)
	r.name:SetWidth(W - 70)
	r.name:SetJustifyH("LEFT")
	r.val = HUI:CreateText(r, 9, C.text, true)
	r.val:SetPoint("RIGHT", -4, 0)
	r:Hide()
	return r
end

function TH:Update()
	local p = self.panel
	-- MINIMAL: la amenaza va en el círculo central; TH-1 solo si se pide
	-- (HUB-1 > CIRCLE > MANTENER TH-1)
	-- self.tank (Setup.lua): al tanque se le muestra igual
	local cc = HUI.CircleOn and HUI:CircleOn() and HUI:CircleCfg()
	if not self.tank and cc and cc.threat ~= false and not cc.keepTH then
		p:Hide()
		return
	end
	local mob = Source()
	local list = mob and self:Collect(mob) or {}
	local preview = not HUI.db.locked and #list == 0
	if preview then
		list = { { name = L["TANQUE"], pct = 100, tanking = true, class = "WARRIOR" },
			{ name = UnitName("player"), pct = 82, me = true, scaled = 92, class = select(2, UnitClass("player")) },
			{ name = L["MASCOTA"], pct = 40, class = "HUNTER", pet = true } }
	end
	if #list == 0 and not (InCombatLockdown() and mob) then
		p:Hide()
		return
	end
	-- (el nombre del PNJ puede ser secreto: SafeUpper no lo toca y SetText lo acepta)
	p.target:SetText(mob and HUI:SafeUpper(UnitName(mob) or "") or (preview and L["OBJETIVO"] or ""))
	local n = math.min(#list, MAXROWS)
	for i, r in ipairs(self.rows) do
		local e = list[i]
		if e and i <= n then
			local c = e.class and RAID_CLASS_COLORS[e.class]
			local cr, cg, cb = 0.6, 0.6, 0.6
			if c then cr, cg, cb = c.r, c.g, c.b end
			if e.pet then cr, cg, cb = cr * 0.7, cg * 0.7, cb * 0.7 end
			local danger = e.me and not e.tanking and (e.scaled or 0) >= 90
			r.bar:SetVertexColor(cr, cg, cb, 0.85)
			r.bar:SetWidth(math.max(1, (W - 12) * math.min(1, (e.pct or 0) / 100)))
			r.name:SetText((e.tanking and "◆ " or "") .. e.name)
			r.name:SetTextColor(unpack(danger and C.accent or C.text))
			r.val:SetText(string.format("%d%%", math.floor((e.pct or 0) + 0.5)))
			r.val:SetTextColor(unpack(danger and C.accent or C.text))
			r:Show()
		else
			r:Hide()
		end
	end
	-- Aviso: estás a punto de quitarle el aggro al tanque
	local me
	for _, e in ipairs(list) do if e.me then me = e end end
	local warn = me and not me.tanking and (me.scaled or 0) >= 90
	p.warn:SetShown(warn and true or false)
	if warn and not self.warned and HUI.db.threat and HUI.db.threat.sound ~= false then HUI:Sound("alert") end
	self.warned = warn
	p:SetHeight(28 + math.max(1, n) * ROW)
	p:Show()
end

function TH:OnLockChanged() self:Update() end

function TH:Enable()
	local p = HUI:CreatePanel("Enso_Threat", UIParent, { code = "TH-1", title = "Threat", width = W, height = 60 })
	p:SetFrameStrata("LOW")
	self.panel = p
	p.target = HUI:CreateText(p, 9, C.dim, true)
	p.target:SetPoint("TOPRIGHT", -8, -7)
	p.target:SetWidth(110)
	p.target:SetJustifyH("RIGHT")
	p.warn = HUI:CreateText(p, 9, C.accent, true)
	p.warn:SetPoint("BOTTOM", p, "TOP", 0, 3)
	p.warn:SetText(L["¡CUIDADO: CASI LE QUITAS EL AGGRO!"])
	p.warn:Hide()
	self.rows = {}
	for i = 1, MAXROWS do self.rows[i] = NewRow(p, i) end
	HUI:MakeMovable(p, "threat", { "BOTTOMRIGHT", "BOTTOMRIGHT", -330, 240 }, { label = "TH-1  ·  THREAT" })
	p:Hide()

	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "UNIT_THREAT_LIST_UPDATE", "UNIT_THREAT_SITUATION_UPDATE", "PLAYER_TARGET_CHANGED",
		"GROUP_ROSTER_UPDATE", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "UNIT_PET")
	ev:SetScript("OnEvent", function(_, event)
		if event == "PLAYER_REGEN_DISABLED" then
			if TH.ticker then TH.ticker:Cancel() end
			TH.ticker = C_Timer.NewTicker(0.3, function() TH:Update() end)
		elseif event == "PLAYER_REGEN_ENABLED" then
			if TH.ticker then TH.ticker:Cancel() TH.ticker = nil end
			C_Timer.After(1.5, function() if not InCombatLockdown() then TH:Update() end end)
		end
		TH:Update()
	end)
end
