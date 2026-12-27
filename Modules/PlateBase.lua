-- Enso · Placas de nombre: la base sobre la placa del juego.
--
--  · La placa de Blizzard se GUARDA dentro de un marco oculto. No basta con
--    ponerla transparente: algunas de sus piezas ignoran la transparencia del
--    marco y se seguían viendo (el recuadro gris de las placas antiguas).
--  · Zona de clic y zona de apilado del tamaño de lo que se ve.
--  · Ajustes del juego (CVars): se guarda el valor anterior y se devuelve.
--  · Nada protegido ni ajustes en combate: queda para al salir.

local _, ns = ...
local HUI = ns.HUI

local PB = {}
ns.PlateBase = PB

local IsSecret = issecretvalue or function() return false end

-- Valor no secreto, o nil si falla o es secreto
function PB.Safe(fn, ...)
	if not fn then return nil end
	local ok, v = pcall(fn, ...)
	if ok and not IsSecret(v) then return v end
end
local Safe = PB.Safe

---------------------------------------------------------------------------
-- Pendiente para al salir de combate
---------------------------------------------------------------------------
local later = {} -- clave -> función (la última gana)
local watcher = CreateFrame("Frame")
watcher:RegisterEvent("PLAYER_REGEN_ENABLED")
watcher:SetScript("OnEvent", function()
	local due = later
	later = {}
	-- (si uno falla, los demás se hacen igual)
	for _, fn in pairs(due) do
		local ok, err = pcall(fn)
		if not ok then geterrorhandler()(err) end
	end
end)
local function OutOfCombat(key, fn)
	if InCombatLockdown() then later[key] = fn else later[key] = nil fn() end
end
PB.OutOfCombat = OutOfCombat

---------------------------------------------------------------------------
-- Placa de Blizzard
---------------------------------------------------------------------------
local parks = setmetatable({}, { __mode = "k" })  -- placa -> marco oculto
local owner = setmetatable({}, { __mode = "k" })  -- placa -> nuestro marco (nil = es de Blizzard)
local spots = setmetatable({}, { __mode = "k" })   -- pieza de Blizzard movida -> sus anclajes de antes
local ours = setmetatable({}, { __mode = "k" })    -- marcos nuestros a los que se anclan esas piezas

local function Usable(f) return f and not (f.IsForbidden and f:IsForbidden()) end
-- Las piezas de Blizzard pasan de una placa a otra, y él las ancla de nuevo
-- con cada unidad: solo se anota o se repone la que sigue donde la pusimos
local function Moved(r)
	local ok, is = pcall(function()
		local _, rel = r:GetPoint(1)
		return rel and ours[rel]
	end)
	return ok and is or false
end
-- Anota todos los anclajes de una pieza de Blizzard antes de moverla
local function Note(r)
	if spots[r] and Moved(r) then return end
	local s = {}
	pcall(function()
		for i = 1, r:GetNumPoints() do s[i] = { r:GetPoint(i) } end
	end)
	spots[r] = s
end
local function PutBack(r)
	local s = spots[r]
	spots[r] = nil
	if not s or not Moved(r) then return end
	r:ClearAllPoints()
	for _, p in ipairs(s) do r:SetPoint(unpack(p, 1, 5)) end
end
-- Caja del tamaño de lo que se ve (la mide PB.Fit)
local function Box(f)
	if not f.huiBox then
		f.huiBox = CreateFrame("Frame", nil, f)
		ours[f], ours[f.huiBox] = true, true
	end
	return f.huiBox
end
local function Locked(f) return InCombatLockdown() and f.IsProtected and f:IsProtected() end

local function Rescue(r, f, ...)
	if type(r) ~= "table" or not Usable(r) then return end
	Note(r)
	if r:GetParent() ~= f then r:SetParent(f) end
	r:ClearAllPoints()
	r:SetPoint(...)
end
local function Return(r, uf)
	if type(r) ~= "table" or not spots[r] then return end
	r:SetParent(uf)
	PutBack(r)
end

local function Park(plate)
	local f, uf = owner[plate], plate.UnitFrame
	if not f or not Usable(uf) then return end
	if Locked(uf) then
		later[plate] = function() Park(plate) end
		return
	end
	-- (Blizzard vuelve a registrar los eventos cada vez que asigna unidad)
	uf:UnregisterAllEvents()
	local cast = uf.castBar or uf.CastBar
	if type(cast) == "table" and cast.UnregisterAllEvents then cast:UnregisterAllEvents() end
	-- Se rescatan las barras de progreso y avisos de misión u objeto, y el
	-- icono de la tecla de interactuar
	local box = Box(f)
	Rescue(uf.WidgetContainer, f, "TOP", f, "BOTTOM", 0, -4)
	Rescue(uf.SoftTargetFrame, f, "BOTTOM", box, "TOP", 0, 2)
	if uf:GetParent() ~= parks[plate] then uf:SetParent(parks[plate]) end
end

function PB.Take(plate, f)
	if not plate then return end
	owner[plate] = f
	if not parks[plate] then
		local park = CreateFrame("Frame", nil, plate)
		park:SetAllPoints(plate)
		park:Hide()
		parks[plate] = park
		-- Blizzard puede poner otro marco en la misma placa
		if type(plate.AcquireUnitFrame) == "function" then
			hooksecurefunc(plate, "AcquireUnitFrame", function(p) Park(p or plate) end)
		end
	end
	Park(plate)
end

-- Devuelve la de Blizzard (objetos, barras de progreso)
function PB.Give(plate)
	if not plate then return end
	owner[plate] = nil
	local uf = plate.UnitFrame
	if not Usable(uf) then return end
	if Locked(uf) then
		later[plate] = function() if not owner[plate] then PB.Give(plate) end end
		return
	end
	later[plate] = nil
	Return(uf.WidgetContainer, uf)
	Return(uf.SoftTargetFrame, uf)
	local hc = uf.HealthBarsContainer
	if type(hc) == "table" then PutBack(hc) end
	if parks[plate] and uf:GetParent() == parks[plate] then uf:SetParent(plate) end
end

---------------------------------------------------------------------------
-- Zona de clic y de apilado: w × h, `dy` por encima del centro de f
---------------------------------------------------------------------------
function PB.Fit(plate, f, w, h, dy)
	local box = Box(f)
	f.huiFit = { w, h, dy }
	box:ClearAllPoints()
	box:SetPoint("CENTER", f, "CENTER", 0, dy or 0)
	box:SetSize(w, h)
	if type(plate.CanChangeHitTestPoints) == "function" and Safe(plate.CanChangeHitTestPoints, plate) then
		pcall(function()
			plate:ClearAllHitTestPoints()
			plate:SetAllHitTestPoints(box)
		end)
	end
	-- Blizzard usa su contenedor de vida como zona de clic: que siga a la nuestra
	local uf = plate.UnitFrame
	local hc = Usable(uf) and uf.HealthBarsContainer
	if type(hc) == "table" and Usable(hc) and not Locked(hc) then
		pcall(function()
			Note(hc)
			hc:ClearAllPoints()
			hc:SetPoint("TOPLEFT", box, "TOPLEFT", 0, 0)
			hc:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", 0, 0)
		end)
	end
	if type(plate.SetStackingBoundsFrame) == "function" then pcall(plate.SetStackingBoundsFrame, plate, box) end
end

-- Tamaño que el juego reserva para cada placa. Al cambiar sus opciones, el
-- juego pone el suyo y rehace sus placas: se vuelve a poner lo nuestro
local size
local function PutSize()
	if size and C_NamePlate and C_NamePlate.SetNamePlateSize then
		pcall(C_NamePlate.SetNamePlateSize, size[1], size[2])
	end
end
local function Again()
	PutSize()
	for plate, f in pairs(owner) do
		local fit = f.huiFit
		if fit and f:IsShown() then
			Park(plate)
			PB.Fit(plate, f, fit[1], fit[2], fit[3])
		end
	end
end
function PB.SetSize(w, h)
	if not size and NamePlateDriverFrame and NamePlateDriverFrame.UpdateNamePlateOptions then
		hooksecurefunc(NamePlateDriverFrame, "UpdateNamePlateOptions", function() OutOfCombat("again", Again) end)
	end
	size = { w, h }
	OutOfCombat("size", PutSize)
end

---------------------------------------------------------------------------
-- Ajustes del juego
---------------------------------------------------------------------------
function PB.ApplyCVars(want, key)
	OutOfCombat(key or "cvars", function()
		local db = HUI.db.plates
		for name, value in pairs(want) do
			local cur = Safe(GetCVar, name)
			if cur ~= nil and tonumber(cur) ~= tonumber(value) then
				db.before = db.before or {}
				if db.before[name] == nil then db.before[name] = cur end
				pcall(SetCVar, name, value)
			end
		end
	end)
end

-- Apilar: por bits (enemigos, aliados) o, en clientes sin eso, el clásico
local STACK, MOTION = "nameplateStackingTypes", "nameplateMotion"
local function StackBits()
	local T = Enum.NamePlateStackType
	if T and C_CVar and C_CVar.SetCVarBitfield and Safe(GetCVar, STACK) ~= nil then return { T.Enemy, T.Friendly } end
end
function PB.Stacked()
	local bits = StackBits()
	if bits then return Safe(C_CVar.GetCVarBitfield, STACK, bits[1]) == true end
	return tonumber(Safe(GetCVar, MOTION) or 0) == 1
end
function PB.SetStack(on)
	if not StackBits() then return PB.ApplyCVars({ [MOTION] = on and 1 or 0 }, "motion") end
	OutOfCombat("stack", function()
		local db, was = HUI.db.plates, {}
		for _, b in ipairs(StackBits()) do
			was[b] = Safe(C_CVar.GetCVarBitfield, STACK, b) and true or false
			pcall(C_CVar.SetCVarBitfield, STACK, b, on)
		end
		db.before = db.before or {}
		if db.before[STACK] == nil then db.before[STACK] = was end
	end)
end

function PB.RestoreCVars()
	OutOfCombat("cvars", function()
		local db = HUI.db.plates
		for name, value in pairs(db.before or {}) do
			if type(value) == "table" then
				for b, v in pairs(value) do pcall(C_CVar and C_CVar.SetCVarBitfield, name, b, v) end
			else
				pcall(SetCVar, name, value)
			end
		end
		db.before = nil
	end)
end

---------------------------------------------------------------------------
-- ¿Objeto con placa (silla, objeto del escenario, solo barra de progreso)?
-- No se puede atacar, no es un jugador y: es objeto del juego, tiene asientos
-- (las sillas son «vehículos») o no tiene ni nivel ni tipo.
---------------------------------------------------------------------------
function PB.IsObject(unit)
	if Safe(UnitNameplateShowsWidgetsOnly, unit) then return true end
	if Safe(UnitIsPlayer, unit) or Safe(UnitCanAttack, "player", unit) then return false end
	if Safe(UnitIsGameObject, unit) then return true end
	local seats = Safe(UnitVehicleSeatCount, unit)
	if type(seats) == "number" and seats > 0 then return true end
	local ctype = Safe(UnitCreatureType, unit)
	return Safe(UnitLevel, unit) == -1 and (ctype == nil or ctype == "")
end
