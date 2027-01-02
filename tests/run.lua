-- Pruebas offline: lua5.1 tests/run.lua
-- Cada spec recibe T: T.stub, T.test(nombre, fn), T.eq(obtenido, esperado, qué)
local SPECS = { "anim_spec.lua", "resources_spec.lua", "modules_spec.lua", "locale_spec.lua", "setup_spec.lua", "templates_spec.lua", "installer_spec.lua", "upgrades_spec.lua", "plates_spec.lua", "menu_spec.lua", "objectives_spec.lua", "quests_spec.lua", "before_spec.lua", "bars_spec.lua", "zone_spec.lua", "keys_spec.lua", "share_spec.lua", "final_spec.lua", "auras_spec.lua", "members_spec.lua", "chat_spec.lua", "lootroll_spec.lua", "workshop_spec.lua", "grifo_spec.lua", "serpiente_spec.lua", "pila_spec.lua", "arcade_spec.lua", "globals_spec.lua" }

local dir = arg[0]:match("^(.*/)") or "./"
local stub = dofile(dir .. "stub.lua")
stub.root = dir .. "../"

local passed, failed = 0, 0
local T = { stub = stub }

function T.eq(got, want, what)
	if got ~= want then
		error(("%s: esperaba %s, llegó %s"):format(what or "valor", tostring(want), tostring(got)), 2)
	end
end

function T.test(name, fn)
	local ok, err = pcall(fn)
	if ok then
		passed = passed + 1
	else
		failed = failed + 1
		print("FALLA " .. name .. "\n  " .. tostring(err))
	end
end

for _, spec in ipairs(SPECS) do
	-- un spec que no carga o revienta fuera de un T.test cuenta como fallo
	local ok, err = pcall(function() assert(loadfile(dir .. spec))(T) end)
	if not ok then
		failed = failed + 1
		print("FALLA " .. spec .. "\n  " .. tostring(err))
	end
end

print(("%d pasan, %d fallan"):format(passed, failed))
os.exit(failed == 0 and 0 or 1)
