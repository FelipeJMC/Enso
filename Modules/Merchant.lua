-- HardwareUI · Vendedor ancho: 20 objetos por página (dos páginas lado a lado)
--
--   ┌ VENDEDOR ───────────────────────────────────────────────┐
--   │  1   2  │ 11  12        un vendedor de 40 objetos pasa  │
--   │  3   4  │ 13  14        de 4 páginas a 2                 │
--   │  5   6  │ 15  16                                         │
--   │  7   8  │ 17  18                                         │
--   │  9  10  │ 19  20                                         │
--   └─────────────────────────────────────────────────────────┘
--
-- La ventana del vendedor de Blizzard (Retail y Forever) lista 10 objetos por
-- página (MERCHANT_ITEMS_PER_PAGE) en 2 columnas. Aquí se sube a 20: las
-- casillas 1-10 se quedan donde las pone Blizzard y las 11-20 forman otro
-- bloque igual a su derecha; la ventana se ensancha lo justo. Blizzard sigue
-- rellenando todas las casillas (precio, existencias, clic para comprar...).
-- En RECOMPRA (12 objetos) vuelve a su ancho y a su disposición de siempre.
-- HUB-1 > MÓDULOS: desactivarlo devuelve los 10 por página (al recargar).

local _, ns = ...
local HUI = ns.HUI

local VD = HUI:NewModule("Merchant")

local PER = 20
local COL_GAP, ROW_GAP = 12, 8
local blockGap = 16 -- separación entre las dos "páginas" (se ajusta abajo)

-- Retail tiene en 11 y 12 las casillas extra de recompra; Forever igual
local function Item(i) return _G["MerchantItem" .. i] end

function VD:CreateSlots()
	for i = 13, PER do
		if not Item(i) then
			CreateFrame("Frame", "MerchantItem" .. i, MerchantFrame, "MerchantItemTemplate")
		end
	end
	-- Bloque de la derecha: 11 junto a 2; cada par impar/par en su fila
	for i = 13, PER, 2 do
		local f = Item(i)
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", Item(i - 2), "BOTTOMLEFT", 0, -ROW_GAP)
	end
	for i = 14, PER, 2 do
		local f = Item(i)
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", Item(i - 1), "TOPRIGHT", COL_GAP, 0)
	end
	-- Barra de abajo (repara, recompra): se repite el arte de Blizzard a
	-- continuación, en la mitad nueva, para que la ventana no quede "cortada"
	-- (Retail: una pieza de 334 · Forever: dos de 256 + 76)
	self.bottom = {}
	local barW, prev = 0, nil
	local srcs = {}
	for _, name in ipairs({ "MerchantFrameBottomLeftBorder", "MerchantFrameBottomRightBorder" }) do
		if _G[name] then srcs[#srcs + 1] = _G[name] end
	end
	prev = srcs[#srcs]
	for _, src in ipairs(srcs) do
		barW = barW + (src:GetWidth() or 0)
		local layer, sub = src:GetDrawLayer()
		local t = MerchantFrame:CreateTexture(nil, layer, nil, sub)
		local atlas = src.GetAtlas and src:GetAtlas()
		if atlas then t:SetAtlas(atlas) else
			t:SetTexture(src:GetTexture())
			t:SetTexCoord(src:GetTexCoord())
		end
		t:SetSize(src:GetSize())
		t:SetPoint("LEFT", prev, "RIGHT", 0, 0)
		t:Hide()
		self.bottom[#self.bottom + 1] = t
		prev = t
	end

	-- Ancho extra = un bloque de 2 columnas + la separación; si la barra de
	-- abajo es algo más ancha, la separación crece hasta igualarla
	local w = Item(1):GetWidth() or 153
	local need = 2 * w + COL_GAP + blockGap
	self.extra = math.max(need, barW)
	blockGap = self.extra - 2 * w - COL_GAP
	self.baseW = MerchantFrame:GetWidth()
	-- "Siguiente" va al borde derecho de la ventana ancha (si no, choca con
	-- "Página 1 de 2", que se centra en la ventana)
	local nb = MerchantNextPageButton
	if nb then self.nextPt = { nb:GetPoint(1) } end
end

local function PlaceNext(extra)
	local pt = VD.nextPt
	if not (pt and pt[1]) then return end
	MerchantNextPageButton:ClearAllPoints()
	MerchantNextPageButton:SetPoint(pt[1], pt[2], pt[3], (pt[4] or 0) + extra, pt[5] or 0)
end

-- Pestaña del vendedor: ventana ancha y las 20 casillas
function VD:Wide()
	if not self.extra then return end
	MerchantFrame:SetWidth(self.baseW + self.extra)
	PlaceNext(self.extra)
	local i11 = Item(11)
	i11:ClearAllPoints()
	i11:SetPoint("TOPLEFT", Item(2), "TOPRIGHT", blockGap, 0)
	-- 12 sigue anclada a la derecha de 11 (como en el XML de Blizzard)
	for i = 11, PER do Item(i):Show() end
	local barOn = MerchantFrameBottomLeftBorder and MerchantFrameBottomLeftBorder:IsShown()
	for _, t in ipairs(self.bottom) do t:SetShown(barOn) end
end

-- Pestaña de recompra: como Blizzard (2 columnas × 6, casillas 1-12)
function VD:Narrow()
	if not self.extra then return end
	MerchantFrame:SetWidth(self.baseW)
	PlaceNext(0)
	local i11 = Item(11)
	i11:ClearAllPoints()
	i11:SetPoint("TOPLEFT", Item(9), "BOTTOMLEFT", 0, -15)
	for i = 13, PER do Item(i):Hide() end
	for _, t in ipairs(self.bottom) do t:Hide() end
end

function VD:Enable()
	if not (MerchantFrame and Item(12) and MerchantFrame_UpdateMerchantInfo
		and MerchantFrame_UpdateBuybackInfo and MERCHANT_ITEMS_PER_PAGE) then return end
	MERCHANT_ITEMS_PER_PAGE = PER
	self:CreateSlots()
	hooksecurefunc("MerchantFrame_UpdateMerchantInfo", function() VD:Wide() end)
	hooksecurefunc("MerchantFrame_UpdateBuybackInfo", function() VD:Narrow() end)
end
