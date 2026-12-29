local T = ...
local test = T.test

---------------------------------------------------------------------------
-- Un nombre local usado ANTES de su «local» es, para Lua, una global vacía:
-- compila bien y falla en el juego. Se mira en todos los archivos del TOC.
---------------------------------------------------------------------------
-- Local de nivel superior que se toma de la global del mismo nombre: a propósito
local function FromGlobal(line, name)
	local rhs = line:match("=(.*)$")
	return rhs and (" " .. rhs .. " "):find("[^%w_%.]" .. name .. "[^%w_]") ~= nil
end

-- Nombres sueltos de una línea, sin cadenas ni comentarios
local function Clean(line)
	return (line:gsub("\\.", ""):gsub('"[^"]*"', '""'):gsub("'[^']*'", "''"):gsub("%[%[.-%]%]", "''"):gsub("%-%-.*$", ""))
end

local function Early(src)
	local lines, declared, found = {}, {}, {}
	for line in (src .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = Clean(line) end
	for i, line in ipairs(lines) do
		local fn = line:match("^local%s+function%s+([%w_]+)")
		local list = not fn and line:match("^local%s+([%w_,%s]+)")
		for name in (fn or list or ""):gmatch("[%a_][%w_]*") do
			if not declared[name] and not FromGlobal(line, name) then declared[name] = i end
		end
	end
	for i, line in ipairs(lines) do
		-- llamadas sueltas: Nombre( sin punto ni dos puntos delante
		for before, name in (" " .. line):gmatch("([^%w_])([%a_][%w_]*)%s*%(") do
			local at = declared[name]
			if at and i < at and before ~= "." and before ~= ":" and not line:find("function%s+" .. name) then
				-- (salvo que haya otro local con ese nombre más arriba, dentro de una función)
				local inner
				for j = 1, i do
					local l = lines[j]
					if l:find("local%s+function%s+" .. name .. "%f[^%w_]") or l:find("local%s+[%w_,%s]*%f[%w_]" .. name .. "%f[^%w_]")
						or l:find("function[^%(]*%([^%)]*%f[%w_]" .. name .. "%f[^%w_]") then inner = true end
				end
				if not inner then found[#found + 1] = name .. " (línea " .. i .. ", definido en la " .. at .. ")" end
			end
		end
	end
	return found
end

test("locales: ninguno se llama antes de definirse", function()
	T.eq(#Early("function A()\n\treturn Uno(1)\nend\nlocal function Uno() end\n"), 1, "lo detecta")
	T.eq(#Early("local Uno\nfunction A()\n\treturn Uno(1)\nend\nUno = print\n"), 0, "declarado antes")
	local out = {}
	for line in io.lines(T.stub.root .. "Enso.toc") do
		local path = line:gsub("\r", ""):match("^([%w_\\/]+%.lua)$")
		if path then
			path = path:gsub("\\", "/")
			local f = assert(io.open(T.stub.root .. path))
			for _, e in ipairs(Early(f:read("*a"))) do out[#out + 1] = path .. ": " .. e end
			f:close()
		end
	end
	T.eq(table.concat(out, "\n"), "", "archivos")
end)
