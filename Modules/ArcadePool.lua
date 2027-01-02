-- Enso · Listas de tamaño fijo para los minijuegos, sin nada de WoW: los
-- primeros n están en juego y el resto espera. No se crea nada durante la partida.

local _, ns = ...
local P = {}
ns.ArcadePool = P

local min, sin, cos = math.min, math.sin, math.cos

function P.New(size)
	local p = { n = 0, size = size }
	for i = 1, size do p[i] = {} end
	return p
end

-- → el hueco, o nil si no queda sitio
function P.Add(p, x, y)
	if p.n >= p.size then return nil end
	p.n = p.n + 1
	local o = p[p.n]
	o.x, o.y, o.px, o.py = x, y, x, y
	return o
end

function P.Drop(p, i)
	p[i], p[p.n] = p[p.n], p[i]
	p.n = p.n - 1
end

-- Adorno (chispa, resto, humo): dura len segundos y cae con g
function P.Part(p, kind, x, y, vx, vy, len, g)
	local o = P.Add(p, x, y)
	if o then o.kind, o.vx, o.vy, o.len, o.g, o.age = kind, vx or 0, vy or 0, len, g or 0, 0 end
	return o
end

-- n adornos que salen en todas direcciones
function P.Burst(p, rnd, kind, n, x, y, v, len, g)
	for i = 1, n do
		local a, s = (i + rnd()) / n * 6.283, v * (0.5 + rnd())
		P.Part(p, kind, x, y, cos(a) * s, sin(a) * s, len * (0.7 + rnd() * 0.5), g)
	end
end

-- Mueve los adornos y los rótulos de puntos, y retira los que acaban
function P.Age(p, dt)
	for i = p.n, 1, -1 do
		local o = p[i]
		o.age = o.age + dt
		o.vy = o.vy + o.g * dt
		o.x, o.y = o.x + o.vx * dt, o.y + o.vy * dt
		if o.age >= o.len then P.Drop(p, i) end
	end
end

-- Qué dibujo toca de n, según su edad
function P.Frame(o, n) return min(n, math.floor(o.age / o.len * n) + 1) end
