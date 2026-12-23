-- HardwareUI · AM-1 Munición (solo WoW Forever)
--
--  ● AM-1  AMMO
--  [ico]  1,240        ← flechas/balas en las bolsas (o la pila arrojadiza)
--         JAGGED ARROW
--  ████████████░░░░░░  ← respecto al máximo visto
--
-- Avisos al bajar de los umbrales (una vez por cruce):
--   ámbar  (db.ammo.warn,  200 por defecto) · rojo (db.ammo.alert, 50)
-- con mensaje en pantalla + sonido. Clases: cazador, guerrero, pícaro.
-- Se muestra solo con arco/fusil/ballesta (munición) o arma arrojadiza.
-- Al gastar la última flecha el juego VACÍA la casilla de munición: si no
-- hay nada equipado (o se acabó) se buscan flechas/balas compatibles en las
-- bolsas, se muestra su total en rojo "SIN EQUIPAR" y un clic las equipa.

local _, ns = ...
local HUI = ns.HUI
local L = ns.L
local C, M = HUI.colors, HUI.media

local AM = HUI:NewModule("Ammo")

local W, H = 170, 58
-- ALEGRE (2026-12-10): más grande y la barra debajo de todo (no pisa el nombre)
local AL_W, AL_H = 210, 80
local function NameText(n)
	n = tostring(n or "")
	return (HUI.isAlegre or HUI.isEstelar) and n or n:upper()
end
local CLASSES = { HUNTER = true, WARRIOR = true, ROGUE = true }

local function Opt(k, default)
	local v = HUI.db.ammo and HUI.db.ammo[k]
	if v == nil then return default end
	return v
end

---------------------------------------------------------------------------
-- Lectura
---------------------------------------------------------------------------
local PROJECTILE = (Enum.ItemClass and Enum.ItemClass.Projectile) or 6
local ARROW, BULLET = 2, 3 -- subclases de proyectil

-- Munición del tipo "sub" en las bolsas (también carcaj / cartuchera):
-- devuelve el itemID con más cantidad, esa cantidad y una bolsa/casilla donde está
local function SpareAmmo(sub)
	if not (C_Container and C_Container.GetContainerNumSlots) then return end
	local totals, where = {}, {}
	for bag = 0, NUM_BAG_SLOTS or 4 do
		for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			local id = info and info.itemID
			if id then
				local _, _, _, _, _, cls, subc = C_Item.GetItemInfoInstant(id)
				if cls == PROJECTILE and subc == sub then
					totals[id] = (totals[id] or 0) + (info.stackCount or 1)
					where[id] = where[id] or { bag, slot }
				end
			end
		end
	end
	local best, most
	for id, n in pairs(totals) do
		if not most or n > most then best, most = id, n end
	end
	if not best then return end
	return best, most, where[best][1], where[best][2]
end

-- Devuelve: tipo ("ammo"/"thrown"/nil), cantidad, icono, nombre y, si la
-- munición está en las bolsas sin equipar, su itemID, bolsa y casilla
function AM:Read()
	local rangedSlot = GetInventorySlotInfo("RangedSlot")
	local rangedID = GetInventoryItemID("player", rangedSlot)
	if not rangedID then return end
	local _, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(rangedID)
	local W_ = Enum.ItemWeaponSubclass
	if classID ~= Enum.ItemClass.Weapon or not W_ then return end

	if subclassID == W_.Thrown then
		local count = GetInventoryItemCount("player", rangedSlot) or 0
		local tex, name = GetInventoryItemTexture("player", rangedSlot), C_Item.GetItemNameByID(rangedID)
		-- Arma arrojadiza de UNA pieza (no se gasta, tiene durabilidad): no
		-- es munición. Se mira el máximo de la pila (si aún no está en caché,
		-- basta con que haya una sola)
		local maxStack = select(8, C_Item.GetItemInfo(rangedID))
		if (maxStack and maxStack <= 1) or (not maxStack and count <= 1) then
			return "durable", count, tex, name
		end
		return "thrown", count, tex, name
	end
	if subclassID == W_.Bows or subclassID == W_.Guns or subclassID == W_.Crossbow then
		local okSlot, ammoSlot = pcall(GetInventorySlotInfo, "AmmoSlot")
		local ammoID = okSlot and ammoSlot and GetInventoryItemID("player", ammoSlot)
		local count = ammoID and C_Item.GetItemCount(ammoID) or 0
		if count > 0 then
			return "ammo", count, C_Item.GetItemIconByID(ammoID), C_Item.GetItemNameByID(ammoID)
		end
		-- Nada equipado (o se acabó): ¿hay flechas/balas en las bolsas?
		local spare, n, bag, slot = SpareAmmo(subclassID == W_.Guns and BULLET or ARROW)
		if spare then
			-- La misma que está en la casilla: está equipada (el recuento del
			-- juego aún no estaba listo, p. ej. al entrar)
			local unequipped = spare ~= ammoID and spare or nil
			return "ammo", n, C_Item.GetItemIconByID(spare), C_Item.GetItemNameByID(spare), unequipped, bag, slot
		end
		if not ammoID then return "ammo", 0, 132382, L["SIN MUNICIÓN EQUIPADA"] end
		return "ammo", 0, C_Item.GetItemIconByID(ammoID), C_Item.GetItemNameByID(ammoID)
	end
end

---------------------------------------------------------------------------
-- Avisos
---------------------------------------------------------------------------
function AM:Warn(level, count, kind)
	local text = kind == "thrown" and L["ARMA ARROJADIZA"] or L["MUNICIÓN"]
	local msg
	if level == "spare" then
		-- Hay munición en las bolsas, pero no equipada
		msg = string.format(L["|cffff2a1a%s SIN EQUIPAR (%d) · CLIC EN AM-1|r"], text, count)
	elseif count == 0 then
		msg = L["|cffff2a1a¡SIN "] .. text .. "!|r"
	elseif level == "alert" then
		msg = string.format(L["|cffff2a1a%s CRÍTICA: %d|r"], text, count)
	else
		msg = string.format(L["|cffffb000%s BAJA: %d|r"], text, count)
	end
	if RaidNotice_AddMessage and RaidWarningFrame then
		RaidNotice_AddMessage(RaidWarningFrame, msg, ChatTypeInfo and ChatTypeInfo.RAID_WARNING or { r = 1, g = 1, b = 1 })
	end
	HUI:Print(msg)
	HUI:Sound("alert")
	-- El panel parpadea unos segundos
	self.flashUntil = GetTime() + 4
end

---------------------------------------------------------------------------
-- Actualización
---------------------------------------------------------------------------
function AM:Update()
	local f = self.frame
	local kind, count, icon, name, spare, bag, slot = self:Read()
	self.kind, self.spare = kind, spare
	self:SetEquip(nil) -- se vuelve a poner abajo si hay munición sin equipar
	if not kind then
		self.state = nil
		f:SetShown(not HUI.db.locked) -- en MOVE se ve para poder colocarlo
		f.count:SetText("--")
		f.name:SetText(L["SIN ARMA A DISTANCIA"])
		f.icon:SetTexture(134400)
		f.bar:SetValue(0)
		f.led:SetState("off")
		return
	end
	f:Show()
	f.icon:SetTexture(icon or 134400)
	-- Arma arrojadiza de una pieza: durabilidad en lugar de cantidad y sin
	-- avisos de munición (siempre hay una)
	if kind == "durable" then
		local cur, mx = GetInventoryItemDurability(GetInventorySlotInfo("RangedSlot"))
		local pct = (cur and mx and mx > 0) and math.floor(cur / mx * 100 + 0.5) or 100
		f.count:SetText(pct .. "%")
		f.name:SetText(NameText(name))
		f.bar:SetMinMaxValues(0, 100)
		f.bar:SetValue(pct)
		local st = (pct <= 10 and "alert") or (pct <= 30 and "warn") or "on"
		f.led:SetState(st)
		local col = (st == "alert" and C.accent) or (st == "warn" and C.warn) or { 0.33, 0.62, 0.36, 1 }
		f.bar:SetStatusBarColor(col[1], col[2], col[3])
		f.count:SetTextColor(unpack(st == "on" and C.text or col))
		self.state = "on"
		return
	end
	f.count:SetText(BreakUpLargeNumbers and BreakUpLargeNumbers(count) or tostring(count))
	f.name:SetText(NameText(name))

	-- En las bolsas pero sin equipar: rojo y "clic para equipar". Un aviso
	-- propio al pasar a este estado (no "crítica" con el total de la bolsa);
	-- al equiparla vuelve a la normalidad sin avisar.
	if spare then
		if self.state and self.state ~= "spare" then self:Warn("spare", count, kind) end
		f.name:SetText(L["SIN EQUIPAR · CLIC"] .. "  " .. NameText(name))
		f.led:SetState("alert")
		f.bar:SetMinMaxValues(0, 1)
		f.bar:SetValue(0)
		f.count:SetTextColor(unpack(C.accent))
		self:SetEquip(bag, slot) -- (el panel ya está visible)
		self.state = "spare"
		return
	end

	-- Barra respecto al máximo visto (se guarda por personaje)
	HUI.char.ammoMax = math.max(HUI.char.ammoMax or 0, count)
	local max = math.max(HUI.char.ammoMax, Opt("warn", 200))
	f.bar:SetMinMaxValues(0, max)
	f.bar:SetValue(count)

	local warn, alert = Opt("warn", 200), Opt("alert", 50)
	local state = (count <= alert and "alert") or (count <= warn and "warn") or "on"
	f.led:SetState(state)
	local col = (state == "alert" and C.accent) or (state == "warn" and C.warn) or { 0.33, 0.62, 0.36, 1 }
	f.bar:SetStatusBarColor(col[1], col[2], col[3])
	f.count:SetTextColor(unpack(state == "on" and (HUI.isMinimal and { 1, 1, 1, 1 } or C.text) or col))
	if f.zenRing then f.zenRing:SetVertexColor(unpack(state == "on" and { 1, 1, 1, 0.85 } or col)) end

	-- Aviso solo al CRUZAR un umbral hacia abajo (no en cada disparo)
	local rank = { on = 0, warn = 1, alert = 2, spare = 2 }
	if self.state and rank[state] > rank[self.state] then self:Warn(state, count, kind) end
	self.state = state
end

---------------------------------------------------------------------------
-- Construcción
---------------------------------------------------------------------------
function AM:Build()
	local AL = HUI.isAlegre or HUI.isEstelar -- ESTELAR: la misma disposición que ALEGRE
	local f = HUI:CreatePanel("HardwareUI_Ammo", UIParent,
		{ code = "AM-1", title = "Ammo", width = AL and AL_W or W, height = AL and AL_H or H })
	f:SetFrameStrata("LOW")
	self.frame = f
	f.led = HUI:CreateLED(f)
	f.led:SetPoint("TOPRIGHT", -8, -8)

	local ih = CreateFrame("Frame", nil, f)
	ih:SetSize(26, 26)
	ih:SetPoint("TOPLEFT", 8, -24)
	HUI:CreateBackground(ih, C.bgHi)
	HUI:CreateBorder(ih)
	f.icon = ih:CreateTexture(nil, "ARTWORK")
	f.icon:SetPoint("TOPLEFT", 1, -1)
	f.icon:SetPoint("BOTTOMRIGHT", -1, 1)
	f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

	f.count = HUI:CreateText(f, 16, C.text, true)
	f.count:SetPoint("TOPLEFT", ih, "TOPRIGHT", 8, 1)
	f.name = HUI:CreateText(f, 8, C.dim)
	f.name:SetPoint("BOTTOMLEFT", ih, "BOTTOMRIGHT", 8, 1)
	f.name:SetPoint("RIGHT", -8, 0)
	f.name:SetJustifyH("LEFT")

	f.bar = CreateFrame("StatusBar", nil, f)
	f.bar:SetPoint("BOTTOMLEFT", 8, 6)
	f.bar:SetPoint("BOTTOMRIGHT", -8, 6)
	f.bar:SetHeight(3)
	f.bar:SetStatusBarTexture(M.white)
	local bg = f.bar:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetTexture(M.white)
	bg:SetVertexColor(unpack(C.bgHi))

	if AL then
		-- [icono 36]  90%          (sin LED: el estado va en el color)
		--             Rezlak's Spare Knife
		-- [==========barra==========]
		f.led:Hide()
		ih:SetSize(36, 36)
		ih:ClearAllPoints()
		ih:SetPoint("TOPLEFT", 10, -22)
		f.count:SetFont(M.fontBold, HUI:FS(22), "")
		f.count:ClearAllPoints()
		f.count:SetPoint("TOPLEFT", ih, "TOPRIGHT", 10, 0)
		f.name:SetFont(M.fontBold, HUI:FS(11), "")
		if HUI.isEstelar then f.name:SetTextColor(0.62, 0.85, 0.97, 1)
		else f.name:SetTextColor(0.86, 0.84, 0.95, 1) end
		f.name:ClearAllPoints()
		f.name:SetPoint("BOTTOMLEFT", ih, "BOTTOMRIGHT", 10, 1)
		f.name:SetPoint("RIGHT", -10, 0)
		f.bar:ClearAllPoints()
		f.bar:SetPoint("BOTTOMLEFT", 10, 9)
		f.bar:SetPoint("BOTTOMRIGHT", -10, 9)
		f.bar:SetHeight(8)
		bg:SetVertexColor(0, 0, 0, 0.6)
		if HUI.isEstelar then
			-- ESTELAR: carril oscuro con filete cian de 1 px
			bg:SetVertexColor(0.024, 0.063, 0.11, 1)
			local edge = f.bar:CreateTexture(nil, "BACKGROUND", nil, -1)
			edge:SetPoint("TOPLEFT", -1, 1)
			edge:SetPoint("BOTTOMRIGHT", 1, -1)
			edge:SetTexture(M.white)
			edge:SetVertexColor(C.border[1], C.border[2], C.border[3], 0.45)
		else
			HUI:PillBar(f.bar)
		end
	end

	if HUI.isMinimal then
		-- ZEN (2026-12-22): sin caja ni LED, como el resto del HUD
		--  (icono)  2,580       ← blanco con borde (ámbar / rojo al bajar)
		--   redondo SOLID SHOT
		--  ──────────────────  ← barra fina del color del estado
		f.led:Hide()
		f:SetSize(176, 52)
		for _, r in ipairs({ ih:GetRegions() }) do if r ~= f.icon then r:SetAlpha(0) end end
		for _, t in ipairs(ih.huiBorder or {}) do t:SetAlpha(0) end
		ih:SetSize(34, 34)
		ih:ClearAllPoints()
		ih:SetPoint("TOPLEFT", 4, -4)
		f.icon:ClearAllPoints()
		f.icon:SetAllPoints(ih)
		local mask = ih:CreateMaskTexture()
		mask:SetTexture(M.path .. [[Textures\port_circle.tga]], "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		mask:SetAllPoints(ih)
		f.icon:AddMaskTexture(mask)
		local ring = ih:CreateTexture(nil, "OVERLAY")
		ring:SetTexture(M.path .. [[Textures\Minimal\ring.tga]])
		ring:SetPoint("TOPLEFT", -2, 2)
		ring:SetPoint("BOTTOMRIGHT", 2, -2)
		ring:SetVertexColor(1, 1, 1, 0.85)
		f.zenRing = ring
		f.count:SetFont(M.fontBold, HUI:FS(20), "OUTLINE")
		f.count:ClearAllPoints()
		f.count:SetPoint("TOPLEFT", ih, "TOPRIGHT", 8, 1)
		f.name:SetFont(M.fontBold, HUI:FS(9), "OUTLINE")
		f.name:SetTextColor(1, 1, 1, 0.7)
		f.name:ClearAllPoints()
		f.name:SetPoint("BOTTOMLEFT", ih, "BOTTOMRIGHT", 8, 2)
		f.name:SetPoint("RIGHT", -4, 0)
		f.bar:ClearAllPoints()
		f.bar:SetPoint("BOTTOMLEFT", 4, 4)
		f.bar:SetPoint("BOTTOMRIGHT", -4, 4)
		f.bar:SetHeight(2)
		bg:SetVertexColor(1, 1, 1, 0.12)
	end

	f:EnableMouse(true)
	f:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(L["Munición"], 1, 1, 1)
		if AM.spare then
			GameTooltip:AddLine(string.format(L["Clic: equipar %s"], C_Item.GetItemNameByID(AM.spare) or ""), 1, 0.3, 0.2)
		end
		GameTooltip:AddDoubleLine(L["Aviso ámbar"], "<= " .. Opt("warn", 200), 0.6, 0.6, 0.6, 1, 0.7, 0.15)
		GameTooltip:AddDoubleLine(L["Aviso rojo"], "<= " .. Opt("alert", 50), 0.6, 0.6, 0.6, 1, 0.16, 0.1)
		GameTooltip:AddLine(L["/hui ammo <ámbar> <rojo> para cambiarlos"], 0.6, 0.6, 0.6)
		GameTooltip:Show()
	end)
	f:SetScript("OnLeave", GameTooltip_Hide)
	-- Clic con munición sin equipar: botón SEGURO encima del panel que hace
	-- "/use bolsa casilla" (lo mismo que clic derecho en la bolsa). Solo se
	-- muestra con munición sin equipar y el panel bloqueado (no estorba al
	-- moverlo); fuera de combate (si no, al salir).
	-- NO es hijo del panel ni se ancla a él: un hijo/ancla seguro vuelve
	-- protegido a AM-1 y su Show/Hide quedaría bloqueado en combate. Se
	-- coloca copiando la posición del panel (AM:SetEquip).
	local sb = CreateFrame("Button", "HardwareUI_AmmoEquip", UIParent, "SecureActionButtonTemplate")
	sb:RegisterForClicks("AnyUp", "AnyDown")
	sb:SetAttribute("type1", "macro")
	sb:SetScript("OnEnter", function() f:GetScript("OnEnter")(f) end)
	sb:SetScript("OnLeave", GameTooltip_Hide)
	sb:HookScript("OnClick", function() C_Timer.After(0.4, function() AM:Update() end) end)
	sb:Hide()
	f.equip = sb

	HUI:MakeMovable(f, "ammo", { "BOTTOM", "BOTTOM", 420, 200 }, { label = "AM-1  ·  AMMO" })

	-- Parpadeo tras un aviso
	f:SetScript("OnUpdate", function(self)
		if AM.flashUntil and GetTime() < AM.flashUntil then
			self:SetAlpha(0.45 + 0.55 * math.abs(math.sin(GetTime() * 6)))
		elseif AM.flashUntil then
			AM.flashUntil = nil
			self:SetAlpha(self.huiAlpha or 1)
		end
	end)

	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "BAG_UPDATE_DELAYED", "BAG_UPDATE", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_ENTERING_WORLD",
		"UPDATE_INVENTORY_DURABILITY", "MERCHANT_CLOSED", "GET_ITEM_INFO_RECEIVED", "PLAYER_REGEN_ENABLED")
	ev:RegisterUnitEvent("UNIT_INVENTORY_CHANGED", "player")
	ev:SetScript("OnEvent", function()
		if not AM.queued then
			AM.queued = true
			C_Timer.After(0.1, function() AM.queued = false AM:Update() end)
		end
	end)
	self:Update()
	-- Al entrar: si ya vienes con poca munición, avisar una vez
	C_Timer.After(5, function()
		AM:Update()
		if AM.kind and AM.state and AM.state ~= "on" then
			local _, count = AM:Read()
			AM:Warn(AM.state, count or 0, AM.kind)
		end
	end)
end

-- Botón de equipar: apunta a la bolsa/casilla de la munición sin equipar
function AM:SetEquip(bag, slot)
	local sb = self.frame and self.frame.equip
	if not sb or InCombatLockdown() then return end -- al salir de combate se repite
	local f = self.frame
	if bag and slot and HUI.db.locked and f:IsShown() and f:GetLeft() then
		sb:SetAttribute("macrotext", string.format("/use %d %d", bag, slot))
		-- Mismo sitio, tamaño y capa que el panel (sin anclarse a él)
		sb:SetScale(f:GetEffectiveScale() / UIParent:GetEffectiveScale())
		sb:ClearAllPoints()
		sb:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", f:GetLeft(), f:GetTop())
		sb:SetSize(f:GetWidth(), f:GetHeight())
		sb:SetFrameStrata(f:GetFrameStrata())
		sb:SetFrameLevel(f:GetFrameLevel() + 10)
		sb:Show()
	else
		sb:Hide()
	end
end

function AM:OnLockChanged()
	if self.frame then self:Update() end
end

function AM:Enable()
	local _, class = UnitClass("player")
	if not HUI.IS_FOREVER or not CLASSES[class] then return end -- Retail no usa munición
	HUI.db.ammo = HUI.db.ammo or {}
	self:Build()
	HUI:RegisterCommand("ammo", L["umbrales de aviso de munición: /hui ammo <ámbar> <rojo>"], function(args)
		local a, b = tostring(args or ""):match("(%d+)%s+(%d+)")
		if a then
			HUI.db.ammo.warn, HUI.db.ammo.alert = tonumber(a), tonumber(b)
			AM.state = nil
			AM:Update()
			HUI:Print(string.format(L["Munición: aviso ámbar <= %s · rojo <= %s"], a, b))
		else
			HUI:Print(string.format(L["Uso: /hui ammo <ámbar> <rojo>  (ahora %d y %d)"], Opt("warn", 200), Opt("alert", 50)))
		end
	end)
end
