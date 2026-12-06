-- HardwareUI · Cinemáticas y cabeza parlante
--
-- Cinemáticas (Configuración > UTILITIES):
--   VER          como siempre
--   SALTAR VISTAS los videos que ya viste (se recuerdan por su número) y las
--                escenas del juego que ya viste en ese mismo lugar
--   SALTAR TODAS  todas las que se pueden saltar
-- Cabeza parlante (el retrato con voz que sale arriba): VER u OCULTAR.
-- Al ocultarla también se corta su voz.

local _, ns = ...
local HUI = ns.HUI

local SC = HUI:NewModule("Scenes")

local function DB()
	HUI.db.scenes = HUI.db.scenes or {}
	local db = HUI.db.scenes
	db.mode = db.mode or "SEEN"
	db.movies = db.movies or {}
	db.places = db.places or {}
	return db
end

-- Lugar de una escena del juego (no traen número): mapa + subzona
local function Place()
	local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player") or 0
	return tostring(map) .. ":" .. (GetSubZoneText() or "")
end

local function Skip(seen)
	local mode = DB().mode
	return mode == "ALL" or (mode == "SEEN" and seen)
end

function SC:Movie(id)
	local db = DB()
	if not id then return end
	local seen = db.movies[id]
	db.movies[id] = true
	if Skip(seen) then
		C_Timer.After(0, function()
			if MovieFrame and MovieFrame:IsShown() and MovieFrame.StopMovie then MovieFrame:StopMovie() end
		end)
	end
end

function SC:Cinematic(canCancel)
	if canCancel == false then return end
	local db, key = DB(), Place()
	local seen = db.places[key]
	db.places[key] = true
	if Skip(seen) then
		C_Timer.After(0, function()
			if CinematicFrame_CancelCinematic then CinematicFrame_CancelCinematic()
			elseif StopCinematic then StopCinematic() end
		end)
	end
end

function SC:HookTalkingHead()
	local th = _G.TalkingHeadFrame
	if not th or self.thHooked or not th.PlayCurrent then return end
	self.thHooked = true
	hooksecurefunc(th, "PlayCurrent", function(f)
		if DB().talkingHead == false and f.CloseImmediately then f:CloseImmediately() end
	end)
end

function SC:Enable()
	DB()
	local ev = CreateFrame("Frame")
	HUI:SafeRegister(ev, "PLAY_MOVIE", "CINEMATIC_START", "ADDON_LOADED", "PLAYER_LOGIN")
	ev:SetScript("OnEvent", function(_, event, a1)
		if event == "PLAY_MOVIE" then SC:Movie(a1)
		elseif event == "CINEMATIC_START" then SC:Cinematic(a1)
		else SC:HookTalkingHead() end
	end)
	self:HookTalkingHead()
end
