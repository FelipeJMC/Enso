-- HardwareUI · BG-1 Bolsas (y marco del banco)
--
-- Las bolsas siguen siendo las de Blizzard (buscar, ordenar, dinero, bolsa
-- combinada o separadas). Solo cambiamos el aspecto:
--   · marco oscuro con borde de 1px, sin retrato ni arte
--   · casillas cuadradas con fondo, icono recortado
--   · borde de 1px del COLOR DE CALIDAD del objeto (en vez del marco redondeado)
-- Los botones de objeto son protegidos: solo tocamos texturas y fuentes.

local _, ns = ...
local HUI = ns.HUI
local C, M = HUI.colors, HUI.media

local BG = HUI:NewModule("Bags")

local skinnedFrame = setmetatable({}, { __mode = "k" })
local skinnedItem = setmetatable({}, { __mode = "k" })

---------------------------------------------------------------------------
-- Marco (PortraitFrameFlatTemplate)
---------------------------------------------------------------------------
local function SkinFrame(f)
	if not f or skinnedFrame[f] then return end
	skinnedFrame[f] = true
	pcall(function()
		if f.NineSlice then HUI:StripTextures(f.NineSlice) end
		if f.Bg then HUI:KillTexture(f.Bg) end
		if f.Background then HUI:KillTexture(f.Background) end
		if f.PortraitContainer then f.PortraitContainer:SetAlpha(0) end
		if f.portrait then f.portrait:SetAlpha(0) end
		local bg = f:CreateTexture(nil, "BACKGROUND", nil, -8)
		bg:SetAllPoints()
		bg:SetTexture(M.white)
		bg:SetVertexColor(unpack(C.bg))
		HUI:CreateBorder(f)
		local title = f.TitleContainer and f.TitleContainer.TitleText
		if title then HUI:SetFont(title, 11, true) end
	end)
end

---------------------------------------------------------------------------
-- Casillas
---------------------------------------------------------------------------
local function SkinItem(b)
	if not b or skinnedItem[b] then return end
	skinnedItem[b] = true
	pcall(function()
		local icon = b.icon or b.Icon
		if icon then
			for i = icon:GetNumMaskTextures(), 1, -1 do icon:RemoveMaskTexture(icon:GetMaskTexture(i)) end
			icon:ClearAllPoints()
			icon:SetPoint("TOPLEFT", 1, -1)
			icon:SetPoint("BOTTOMRIGHT", -1, 1)
			icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		end
		local nt = b.GetNormalTexture and b:GetNormalTexture()
		if nt then HUI:KillTexture(nt) end
		if b.ItemSlotBackground then HUI:KillTexture(b.ItemSlotBackground) end
		if b.IconBorder then HUI:KillTexture(b.IconBorder) end -- lo sustituye nuestro borde
		local hl = b.GetHighlightTexture and b:GetHighlightTexture()
		if hl then hl:SetColorTexture(C.ink[1], C.ink[2], C.ink[3], 0.14) hl:SetAllPoints(b) end
		local pushed = b.GetPushedTexture and b:GetPushedTexture()
		if pushed then pushed:SetColorTexture(C.ink[1], C.ink[2], C.ink[3], 0.2) pushed:SetAllPoints(b) end

		local bg = b:CreateTexture(nil, "BACKGROUND", nil, -8)
		bg:SetAllPoints()
		bg:SetTexture(M.white)
		bg:SetVertexColor(unpack(C.bgHi))
		HUI:CreateBorder(b)

		local count = b.Count
		if count then count:SetFont(M.fontBold, HUI:FS(11), "OUTLINE") end
	end)
end

-- Borde del color de la calidad (Blizzard llama a esto en cada actualización)
local function ColorQuality(b, quality)
	if not skinnedItem[b] or not b.huiBorder then return end
	local col = C.border
	if quality and quality >= 2 and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality] then
		local q = ITEM_QUALITY_COLORS[quality]
		col = { q.r, q.g, q.b, 1 }
	end
	for _, line in ipairs(b.huiBorder) do line:SetVertexColor(unpack(col)) end
end

local function SkinContainer(f)
	SkinFrame(f)
	if f.EnumerateValidItems then
		for _, item in f:EnumerateValidItems() do
			SkinItem(item)
			-- Calidad actual (por si Blizzard ya la asignó antes del estilo)
			local ok, info = pcall(C_Container.GetContainerItemInfo, item:GetBagID(), item:GetID())
			ColorQuality(item, ok and info and info.quality or nil)
		end
	end
end

---------------------------------------------------------------------------
-- Arranque
---------------------------------------------------------------------------
function BG:Enable()
	local frames = { ContainerFrameCombinedBags }
	for i = 1, 13 do
		local f = _G["ContainerFrame" .. i]
		if f then table.insert(frames, f) end
	end
	for _, f in ipairs(frames) do
		f:HookScript("OnShow", function(self) SkinContainer(self) end)
		if f.UpdateItems then
			hooksecurefunc(f, "UpdateItems", function(self) SkinContainer(self) end)
		end
	end

	-- Color de calidad: función global y método de los botones
	if SetItemButtonQuality then
		hooksecurefunc("SetItemButtonQuality", function(b, quality) ColorQuality(b, quality) end)
	end
	if ItemButtonMixin and ItemButtonMixin.SetItemButtonQuality then
		hooksecurefunc(ItemButtonMixin, "SetItemButtonQuality", function(b, quality) ColorQuality(b, quality) end)
	end

	-- Marco del banco (las casillas del banco usan su propio sistema)
	if BankFrame then
		BankFrame:HookScript("OnShow", function(self) SkinFrame(self) end)
	end
end
