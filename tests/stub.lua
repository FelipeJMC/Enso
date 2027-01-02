-- Entorno falso de WoW para las pruebas offline (no está en el TOC).
local stub = {}

-- ns y HUI como los ve un archivo del addon; opts pisa campos de HUI
function stub.new(opts)
	local ns = { L = setmetatable({}, { __index = function(_, k) return k end }) }
	local HUI = { db = { style = {} }, media = {}, Waiting = function() return false end,
		ZoneRect = function() return 0, UIParent and UIParent.GetWidth and UIParent:GetWidth() or 1920 end }
	for k, v in pairs(opts or {}) do HUI[k] = v end
	ns.HUI = HUI
	return ns, HUI
end

-- Carga un archivo del addon como lo hace WoW: chunk(ADDON, ns)
function stub.load(path, ns)
	assert(loadfile(stub.root .. path))("Enso", ns)
end

-- Marcos falsos: registran lo que se les pide. Cualquier método (nombre en
-- mayúscula) que no esté aquí no hace nada.
local W = {}
local function noop() end
local mt = { __index = function(_, k)
	if W[k] then return W[k] end
	if type(k) == "string" and k:match("^%u") then return noop end
end }
local function obj(kind, parent)
	return setmetatable({ kind = kind, parent = parent, shown = true, level = 1,
		children = {}, points = {}, scripts = {}, masks = {} }, mt)
end
local function child(self, kind)
	local c = obj(kind, self)
	self.children[#self.children + 1] = c
	return c
end
function W:CreateTexture() return child(self, "Texture") end
function W:CreateMaskTexture() return child(self, "MaskTexture") end
function W:CreateAnimationGroup() return child(self, "AnimationGroup") end
function W:CreateAnimation(kind) return child(self, kind) end
function W:GetStatusBarTexture()
	if self.kind ~= "StatusBar" then return nil end
	self.fill = self.fill or obj("Texture", self)
	return self.fill
end
function W:GetParent() return self.parent end
function W:SetMovable(v) self.movable = v and true or false end
function W:SetResizable(v) self.resizable = v and true or false end
function W:StartSizing(point) self.sizing = point or "BOTTOMRIGHT" end
function W:StopMovingOrSizing() self.sizing = nil end
function W:GetFrameLevel() return self.level end
function W:SetFrameLevel(n) self.level = n end
-- como WoW: anclar a una región que ya cuelga de esta es un error
local function dependsOn(f, target, seen)
	local pts = type(f) == "table" and rawget(f, "points")
	if not pts or seen[f] then return false end
	seen[f] = true
	for _, p in ipairs(pts) do
		local rel = p[2]
		if rawequal(rel, target) or dependsOn(rel, target, seen) then return true end
	end
	return false
end
function W:SetPoint(...)
	local rel = select(2, ...)
	if rawequal(rel, self) or dependsOn(rel, self, {}) then
		error("Cannot anchor to a region dependent on it", 2)
	end
	self.points[#self.points + 1] = { ... }
end
function W:GetNumPoints() return #self.points end
function W:GetPoint(i) return unpack(self.points[i or 1] or {}) end
function W:SetClipsChildren(v) self.clips = v end
function W:SetScript(e, fn) self.scripts[e] = fn end
function W:HookScript(e, fn)
	local old = self.scripts[e]
	self.scripts[e] = old and function(...) old(...) fn(...) end or fn
end
function W:SetTexture(path, h, v) self.texture, self.wrapH, self.wrapV = path, h, v end
function W:SetHorizTile(v) self.horizTile = v end
function W:SetVertexColor(r, g, b, a) self.alpha, self.vc = a, { r, g, b } end
-- booleano del juego que puede ser secreto: el juego elige
function W:SetVertexColorFromBoolean(v, yes, no)
	if stub.issecret(v) then self.fromBool = { v, yes, no } return end
	local c = v and yes or no
	self.fromBool, self.vc, self.fromColor = nil, { c.r, c.g, c.b }, c
end
function W:SetAlphaFromBoolean(v, yes, no)
	if stub.issecret(v) then self.alphaFromBool = { v, yes, no } return end
	self.alphaV = v and yes or no
end
function W:AddMaskTexture(m) self.masks[#self.masks + 1] = m end
function W:Show() self.shown = true end
function W:Hide() self.shown = false end
function W:Play() self.playing, self.plays = true, (self.plays or 0) + 1 end
function W:Stop() self.playing, self.stops = false, (self.stops or 0) + 1 end
function W:IsPlaying() return self.playing and true or false end
function W:SetLooping(v) self.looping = v end
function W:SetDuration(v) self.duration = v end
function W:SetDegrees(v) self.degrees = v end
function W:SetOffset(x, y) self.x, self.y = x, y end
function W:SetValue(v, mode) self.value, self.mode = v, mode end
function W:GetValue() return self.value end
function W:SetMinMaxValues(a, b) self.min, self.max = a, b end
function W:GetMinMaxValues() return self.min, self.max end
function W:SetReverseFill(v) self.reverse = v end
function W:GetReverseFill() return self.reverse and true or false end
function W:SetStatusBarColor(r, g, b, a) self.colorAlpha, self.color = a, { r, g, b } end
function W:SetParent(p) self.parent = p end
function W:SetAllPoints(to) self.allPoints = to or self.parent end
function W:RemoveMaskTexture(m)
	for i = #self.masks, 1, -1 do
		if rawequal(self.masks[i], m) then table.remove(self.masks, i) end
	end
end
function W:GetNumMaskTextures() return #self.masks end
function W:CreateFontString() return child(self, "FontString") end
-- como WoW: un texto sin letra es un error. Solo con stub.strictFont (hay specs
-- cuyos HUI falsos crean textos sin letra)
local function needFont(self)
	if stub.strictFont and self.kind == "FontString" and not self.fontFile then error("FontString:SetText(): Font not set", 3) end
end
function W:SetText(t) needFont(self) self.text = t end
function W:SetFormattedText(fmt, ...) needFont(self) self.text = fmt:format(...) end
function W:GetText() return self.text end
function W:IsShown() return self.shown end
function W:SetShown(v) self.shown = v and true or false end
function W:SetSize(w, h) self.w, self.h = w, h end
function W:SetWidth(w) self.w = w end
function W:SetHeight(h) self.h = h end
function W:GetWidth() return self.w or 0 end
function W:GetSize() return self.w or 0, self.h or 0 end
function W:GetHeight() return self.h or 0 end
function W:SetAlpha(a) self.alphaV = a end
function W:SetScale(v) self.scaleV = v end
function W:GetScale() return self.scaleV or 1 end
function W:GetAlpha() return self.alphaV or 1 end
function W:ClearAllPoints() self.points = {} end
function W:RegisterEvent(e) self.events = self.events or {} self.events[e] = true end
function W:RegisterUnitEvent(e) self.events = self.events or {} self.events[e] = true end
function W:UnregisterEvent(e) if self.events then self.events[e] = nil end end
function W:UnregisterAllEvents() self.events = {} end
function W:SetWordWrap(v) self.wordWrap = v end
function W:GetMaskTexture(i) return self.masks[i] end
function W:SetColorTexture(r, g, b, a) self.colorTex = { r, g, b, a } end
function W:SetScaleFrom(x, y) self.scaleFrom = { x, y } end
function W:SetScaleTo(x, y) self.scaleTo = { x, y } end

-- letra: guarda archivo, tamaño y contorno; un texto mide media letra por carácter
function W:SetFont(file, size, flags) self.fontFile, self.fontSize, self.fontFlags = file, size, flags end
function W:GetFont() return self.fontFile, self.fontSize, self.fontFlags end
function W:GetStringWidth() return #(type(self.text) == "string" and self.text or "") * (self.fontSize or 10) * 0.5 end
function W:SetScrollChild(c) self.scrollChild = c end
function W:SetVerticalScroll(v) self.scrollY = v end
function W:GetVerticalScroll() return self.scrollY or 0 end
function W:EnableMouse(v) self.mouse = v and true or false end
function W:EnableMouseWheel(v) self.wheel = v and true or false end
function W:SetTextColor(r, g, b, a) self.tc = { r, g, b, a } end
function W:SetHitRectInsets(l, r, t, b) self.hit = { l, r, t, b } end
function W:GetScript(e) return self.scripts[e] end
function W:SetAttribute(k, v) self.attrs = self.attrs or {} self.attrs[k] = v end
function W:GetAttribute(k) return self.attrs and self.attrs[k] end
function W:SetCooldown(start, duration) self.cooldown = { start, duration } end

function stub.frame(kind, parent)
	local f = obj(kind or "Frame", parent)
	if parent then parent.children[#parent.children + 1] = f end
	return f
end
function stub.CreateFrame(kind, _, parent)
	local f = stub.frame(kind, parent)
	-- (una piel guarda su texto de nivel en .level: entonces, nivel 1)
	if parent then f.level = (type(parent.level) == "number" and parent.level or 0) + 1 end
	return f
end

-- hooksecurefunc(tabla, método, fn): fn corre después, con los mismos argumentos
function stub.hooksecurefunc(t, name, fn)
	local orig = t[name]
	t[name] = function(...)
		orig(...)
		fn(...)
	end
end

-- C_Timer que guarda las llamadas; fire() ejecuta las pendientes
function stub.timers()
	local T = { list = {} }
	function T.After(delay, fn) T.list[#T.list + 1] = { delay = delay, fn = fn } end
	function T.fire()
		local due = T.list
		T.list = {}
		for _, t in ipairs(due) do t.fn() end
	end
	return T
end

-- Valor secreto de Midnight: operar o comparar con él es un error
local function boom() error("operación con un valor secreto", 2) end
local secretMT = { __add = boom, __sub = boom, __mul = boom, __div = boom, __mod = boom,
	__unm = boom, __lt = boom, __le = boom, __eq = boom, __concat = boom, __len = boom }
function stub.secret() return setmetatable({}, secretMT) end
function stub.issecret(v) return getmetatable(v) == secretMT end

return stub
