-- HardwareUI · Piel TACTICAL de los marcos de unidad (UF-1, UF-2, ToT, mascota)
--
--   ▄▄▄▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔┓      pestaña arriba en la esquina del código y
--   ▏ UF-1  NOMBRE      ▕      escuadra abajo en la contraria (color del
--   ┗▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▁▟      marco de la sección)
--
-- Rectangular con el acabado TÁCTIL: relleno y borde de esquinas suaves
-- (9-slice), material (grano, degradado, filo de luz) y sombra suave, como
-- los paneles. Hasta el 2026-11-29 también podía ir en diagonal
-- (paralelogramo); se retiró al quedar TACTICAL como único aspecto.
-- (El nombre del archivo y de las funciones viene de esa época.)

local _, ns = ...
local HUI = ns.HUI
local C, M = HUI.colors, HUI.media
local TEX = M.path .. [[Textures\]]

local Slant = {}
Slant.__index = Slant

-- Piel sobre "sk" (w × h). flip = UF-2 / ToT (la pestaña va a la derecha).
-- opts (todo opcional): inset = margen de las barras · tab = "LEFT" /
-- "RIGHT" · tabLen, brLen = largos de la pestaña y la escuadra · noTabs
-- Devuelve un objeto con: inset, border (lista) y
--   Bounds(d) · Span(bar, top, alto) · CutTag(tex, fs) · Gaps(bar) · Rule(d, alpha)
function HUI:SlantSkin(sk, w, h, flip, opts)
	opts = opts or {}
	local sl = setmetatable({ sk = sk, w = w, h = h, flip = flip, inset = opts.inset or 6, slant = 0 }, Slant)

	-- Sombra suave, relleno y material
	local sh = sk:CreateTexture(nil, "BACKGROUND", nil, -8)
	sh:SetPoint("TOPLEFT", -7, 6)
	sh:SetPoint("BOTTOMRIGHT", 7, -9)
	HUI:Slice(sh, "shadow.tga", 20)
	sh:SetVertexColor(0, 0, 0, 0.55)
	local fill = sk:CreateTexture(nil, "BACKGROUND", nil, -7)
	fill:SetAllPoints(sk)
	HUI:Slice(fill, "soft_fill.tga", 8)
	fill:SetVertexColor(unpack(C.bg))
	sl.bg = { fill }
	sl.tactile = HUI:TactileSurface(sk)

	-- Borde y adornos por encima del contenido
	local ef = CreateFrame("Frame", nil, sk)
	ef:SetAllPoints(sk)
	ef:SetFrameLevel(sk:GetFrameLevel() + 8)
	sl.edge = ef
	local e = ef:CreateTexture(nil, "ARTWORK", nil, 1)
	e:SetAllPoints(ef)
	HUI:Slice(e, "soft_edge.tga", 8)
	e:SetVertexColor(unpack(C.border))
	sl.border = { e } -- élite / raro: el borde toma su color
	if opts.noTabs then return sl end

	-- Pestaña arriba en la esquina del código y escuadra abajo en la contraria
	-- (color del marco; se repinta con HUB-1 > STYLE)
	local TAB, BRL = opts.tabLen or 30, opts.brLen or 12
	local tabSide = opts.tab or (flip and "RIGHT" or "LEFT")
	local brSide = tabSide == "LEFT" and "RIGHT" or "LEFT"
	local tab = HUI:Deco(ef, "ARTWORK", 3, 1)
	tab:SetSize(TAB, 2)
	tab:SetPoint("TOP" .. tabSide)
	local bh = HUI:Deco(ef, "ARTWORK", 3, 0.9)
	bh:SetSize(BRL, 2)
	bh:SetPoint("BOTTOM" .. brSide)
	local bv = HUI:Deco(ef, "ARTWORK", 3, 0.9)
	bv:SetSize(2, BRL)
	bv:SetPoint("BOTTOM" .. brSide)
	return sl
end

-- Distancia (px) de los bordes izquierdo / derecho al contenido a "d" px
-- desde arriba (rectangular: 0 · se mantiene para no cambiar las llamadas)
function Slant:Bounds()
	return 0, 0
end

-- Coloca una barra a la altura "top" de borde a borde (menos el margen).
-- Devuelve el ancho de la barra.
function Slant:Span(bar, top)
	bar:SetPoint("TOPLEFT", self.sk, "TOPLEFT", self.inset, -top)
	bar:SetPoint("TOPRIGHT", self.sk, "TOPRIGHT", -self.inset, -top)
	return self.w - 2 * self.inset
end

-- Etiqueta rellena del código (HUI:CodeTag) un poco más holgada
function Slant:CutTag(tag, fs)
	tag:ClearAllPoints()
	tag:SetPoint("TOPLEFT", fs, "TOPLEFT", -9, 3)
	tag:SetPoint("BOTTOMRIGHT", fs, "BOTTOMRIGHT", 9, -2)
end

-- Barra en bloques con cortes rectos  ▮▮▮▮  (gaps.tga mide 4 px)
function Slant:Gaps(bar)
	local g = bar:CreateTexture(nil, "OVERLAY")
	g:SetTexture(TEX .. "gaps.tga", "REPEAT", "CLAMP")
	g:SetVertexColor(unpack(C.bg))
	g:SetAllPoints(bar)
	local function Fit()
		local bw = bar:GetWidth() or 0
		if bw > 0 then g:SetTexCoord(0, bw / 4, 0, 1) end
	end
	bar:HookScript("OnSizeChanged", Fit)
	Fit()
	return g
end

-- Regla fina horizontal (color del marco) de borde a borde
function Slant:Rule(d, alpha)
	local t = HUI:Deco(self.sk, "BORDER", 2, alpha)
	t:SetPoint("TOPLEFT", self.sk, "TOPLEFT", 8, -d)
	t:SetPoint("TOPRIGHT", self.sk, "TOPRIGHT", -8, -d)
	HUI:Px(t, false, 1)
	return t
end
