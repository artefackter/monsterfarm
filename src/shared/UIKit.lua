-- The interface's look, taken from the free UI kit the owner put in kits/ (2026-11-27: "let us replace our UI with
-- what is there - everything, the windows and the icons"): "UIverse Ready to Use HUD Kit Free" - UI by UIverse,
-- icons by @gvesster; free to use in games, not to be resold, its icons not to be repacked.
-- The kit builds its own screens; this game has its own, so what is taken is the kit's recipe, applied to the
-- frames this game's code already makes (UIStyle calls it):
--   Panel   a stud face: a gradient of two colours under the kit's stud tile, a black outline, a white inner ring
--   Button  the 3D button: a dark lip under a stud face
--   Window  the tiled body (sky blue here, the kit's is dark grey) with a lighter line inside its black outline;
--           Header - the coloured stud bar on it
--   Text    heavy white letters in a black outline
--   Icon    the kit's icons: an 8 x 8 sheet of 128-pixel pictures, and a few single ones (K.Images)
-- A TextButton or TextLabel that is given a face keeps its Text property, but shows it through a label of its own
-- over the face (a gradient on a text object colours its letters too): KitText follows the Text.
local K = {}
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

K.STUDS = "rbxassetid://6927295847"
K.BODY_TILE = "rbxassetid://112234904981076"
K.STRIPES = "rbxassetid://107162305967952"
K.GLOW = "rbxassetid://131090264316783"
K.SHEET = "rbxassetid://80802791043649"
K.HEAVY = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
K.BOLD = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold)
-- two colours a face: its top and its bottom
K.P = {
	red = { rgb(255, 110, 110), rgb(200, 20, 30) },
	green = { rgb(150, 255, 110), rgb(30, 175, 60) },
	lime = { rgb(220, 255, 90), rgb(90, 200, 40) },
	blue = { rgb(104, 218, 255), rgb(20, 90, 210) },
	purple = { rgb(200, 150, 255), rgb(110, 40, 200) },
	gold = { rgb(255, 240, 150), rgb(255, 160, 0) },
	orange = { rgb(255, 190, 120), rgb(225, 95, 35) },
	pink = { rgb(255, 140, 230), rgb(200, 30, 150) },
	grey = { rgb(200, 205, 215), rgb(110, 115, 130) },
	steel = { rgb(150, 175, 230), rgb(60, 80, 150) },
	-- (dark and card are wells in a window's body: deeper shades of K.Body)
	dark = { rgb(40, 100, 184), rgb(26, 70, 140) },
	card = { rgb(52, 120, 204), rgb(34, 88, 164) },
	navy = { rgb(60, 66, 104), rgb(30, 33, 58) },
	close = { rgb(255, 90, 120), rgb(225, 25, 60) },
}
K.Rarity = { Common = K.P.grey, Uncommon = K.P.green, Rare = K.P.blue, Epic = K.P.purple, Legendary = K.P.gold, Mythic = K.P.pink }
-- A window's body and the line inside its outline. Sky blue since 2026-11-28: the owner asked to "change the dark
-- grey background of the windows" (the kit's own body is a dark grey, (50, 50, 65) with a (82, 82, 107) line),
-- was shown nine colours on the pets and store windows, took "pumpkin" (156, 86, 38) first and then - "after all,
-- let us choose the sky blue for the windows" - this one.
K.Body = rgb(84, 160, 236)
K.BodyStuds = false
K.BodyEdge = rgb(196, 232, 255)

-- the sheet's pictures, row by row (named by what they show)
local SHEET = {
	"gift", "rebirth", "book", "backpack", "wheel", "calendar", "gear", "teleport",
	"potion_purple", "potion_green", "potion_orange", "star", "crown", "magnet", "cash", "coin",
	"sword", "gem", "lock", "question", "tree", "crystal", "bomb", "fire",
	"heart", "cloud", "crate", "trash", "trade", "upgrade", "bag", "home",
	"shovel", "trophy", "face", "key", "check", "cross", "plus", "search",
	"egg_basic", "egg_golden", "egg_spotted", "egg_ice", "egg_party", "egg_coconut", "egg_dragon", "egg_demon",
	"egg_angel", "egg_royal", "egg_legendary", "egg_mythical", "egg_rainbow", "egg_secret", "egg_blackhole", "egg_dominus",
	"cross_white",
}
K.Sheet = {}
for i, name in SHEET do K.Sheet[name] = i - 1 end
-- single pictures of the kit
K.Images = {
	basket = "rbxassetid://98532188147612", present = "rbxassetid://134147866725145", checkmark = "rbxassetid://72746667823453",
	target = "rbxassetid://94589357010909", sneaker = "rbxassetid://102941837332955", bolt = "rbxassetid://136019315299605",
	chest = "rbxassetid://86118589128633", cog = "rbxassetid://18801194936", bills = "rbxassetid://114670692310127",
	clock = "rbxassetid://129449151240797", double = "rbxassetid://110043304971921", moneybag = "rbxassetid://90436117785893",
	lucky = "rbxassetid://85979321646554", amethyst = "rbxassetid://137332432026017",
}

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local function one(f, class, name)
	local o = name and f:FindFirstChild(name) or (not name and f:FindFirstChildOfClass(class))
	if o and o.ClassName ~= class then o = nil end
	if not o then
		o = Instance.new(class)
		if name then o.Name = name end
		o.Parent = f
	end
	return o
end

-- The two colours of a face: a pair as it is, a palette name, or a single colour - then a lighter top and a deeper
-- bottom of its own hue.
function K.Pair(c)
	if type(c) == "string" then return K.P[c] or K.P.card end
	if type(c) == "table" then return c end
	if typeof(c) ~= "Color3" then return K.P.card end
	local h, s, v = c:ToHSV()
	return { Color3.fromHSV(h, s * 0.6, math.min(1, v * 1.05 + 0.12)), Color3.fromHSV(h, math.min(1, s * 1.1 + 0.06), v * 0.74) }
end
local function dull(c) return c == K.P.dark or c == K.P.card or c == K.P.navy end
-- K.Map (UIStyle sets it): the kit's pair for one of the game's own colours - a button coloured "cream" by old code
-- is the kit's steel, not a cream of its own.
local function asked(f, c)
	if K.Map then return K.Map(c, f:GetAttribute("KitSurface") == true) end
	return K.Pair(c)
end

-- ---- text ---------------------------------------------------------------------------------------------------
-- Heavy white letters in a black outline, the outline as thick as the letters are big.
function K.Text(l, color)
	-- (a text object with a face shows its letters through KitText: that is what is dressed)
	local mirror = l:FindFirstChild("KitText")
	if mirror then return K.Text(mirror, color) end
	l.FontFace = K.HEAVY
	if color ~= false then l.TextColor3 = color or WHITE end
	l.TextStrokeTransparency = 1
	local st = one(l, "UIStroke", "KitOutline")
	local size = l.TextScaled and (l:FindFirstChildOfClass("UITextSizeConstraint") and l:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize or 24) or l.TextSize
	st.Color, st.LineJoinMode, st.ApplyStrokeMode = BLACK, Enum.LineJoinMode.Round, Enum.ApplyStrokeMode.Contextual
	st.Thickness = size >= 30 and 3 or size >= 20 and 2.4 or size >= 14 and 1.8 or 1.3
	st.Transparency = 0
	return l
end

-- The label that shows a text object's Text over its face.
local MIRROR = { "Text", "TextSize", "TextScaled", "TextWrapped", "RichText", "TextXAlignment", "TextYAlignment", "TextTruncate", "LineHeight", "MaxVisibleGraphemes" }
function K.Mirror(inst, again)
	local l = inst:FindFirstChild("KitText")
	-- (a copy made by Clone has the label but not the wiring: `again` makes it anew)
	if l and again then l:Destroy();l = nil end
	if l then return l end
	local outline = inst:FindFirstChild("KitOutline")
	if outline then outline:Destroy() end
	l = new("TextLabel", { Name = "KitText", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), AutoLocalize = false, Active = false, ZIndex = inst.ZIndex + 1 }, inst)
	for _, prop in MIRROR do
		l[prop] = inst[prop]
		inst:GetPropertyChangedSignal(prop):Connect(function() l[prop] = inst[prop] end)
	end
	-- (a size limit put on the button is the label's: one is made for it and follows)
	local function limit()
		local c = inst:FindFirstChildOfClass("UITextSizeConstraint")
		if not c then return end
		local mine = one(l, "UITextSizeConstraint")
		mine.MinTextSize, mine.MaxTextSize = c.MinTextSize, c.MaxTextSize
		c:GetPropertyChangedSignal("MaxTextSize"):Connect(function() mine.MaxTextSize = c.MaxTextSize;K.Text(l, false) end)
		c:GetPropertyChangedSignal("MinTextSize"):Connect(function() mine.MinTextSize = c.MinTextSize end)
	end
	limit()
	inst.ChildAdded:Connect(function(c) if c:IsA("UITextSizeConstraint") then limit() end end)
	-- the letters' colour is the caller's to change (a price in red); anything dark would not read on a face
	l.TextColor3 = WHITE
	inst:GetPropertyChangedSignal("TextColor3"):Connect(function()
		local c = inst.TextColor3
		local _, _, v = c:ToHSV()
		l.TextColor3 = v > 0.55 and c or WHITE
	end)
	inst.TextTransparency = 1
	inst.TextStrokeTransparency = 1
	inst:GetPropertyChangedSignal("TextTransparency"):Connect(function() if inst.TextTransparency ~= 1 then inst.TextTransparency = 1 end end)
	K.Text(l, false)
	return l
end

-- ---- faces --------------------------------------------------------------------------------------------------
-- The kit's pieces lie under whatever else a frame holds, and its letters over the face. A screen orders its
-- children among themselves (Sibling: the pieces take 0, under the usual 1) or all by one number (Global, what
-- Instance.new gives: a child under its parent's number is drawn behind the parent - the pieces take the frame's
-- own). A frame is dressed before it is put anywhere, so this is set again when it lands, and when its number changes.
local PIECES = { "KitStuds", "KitRing", "KitFace", "KitStripes" }
-- A UIPadding on a dressed frame is for what the frame holds, not for its face: the pieces reach back out over it.
-- (Till 2026-11-28 the window buttons' padding - 8 pixels at the sides - squeezed every button's face, and the dark
-- lip showed round it as a frame; on the HUD's square buttons the owner saw "a lego background with a darkening".)
local function fit(f)
	local pad = f:FindFirstChildOfClass("UIPadding")
	local l, r, t, b = 0, 0, 0, 0
	if pad then l, r, t, b = pad.PaddingLeft.Offset, pad.PaddingRight.Offset, pad.PaddingTop.Offset, pad.PaddingBottom.Offset end
	for _, name in PIECES do
		local o = f:FindFirstChild(name)
		local size, pos = o and o:GetAttribute("KitSize"), o and o:GetAttribute("KitPos")
		if size and pos then
			o.Size = UDim2.new(size.X.Scale, size.X.Offset + size.X.Scale * (l + r), size.Y.Scale, size.Y.Offset + size.Y.Scale * (t + b))
			o.Position = UDim2.new(pos.X.Scale, pos.X.Offset + pos.X.Scale * (l + r) - l, pos.Y.Scale, pos.Y.Offset + pos.Y.Scale * (t + b) - t)
			o:SetAttribute("KitFitSize", o.Size);o:SetAttribute("KitFitPos", o.Position)
		end
	end
end
local function layer(f)
	-- (a piece the dresser has just put in its place - not where `fit` left it - lies where it belongs in a frame
	-- without padding: that is remembered)
	for _, name in PIECES do
		local o = f:FindFirstChild(name)
		if o and (o:GetAttribute("KitFitSize") ~= o.Size or o:GetAttribute("KitFitPos") ~= o.Position) then
			o:SetAttribute("KitSize", o.Size);o:SetAttribute("KitPos", o.Position)
		end
	end
	fit(f)
	local function apply()
		local g = f:FindFirstAncestorWhichIsA("LayerCollector")
		local sibling = g == nil or g.ZIndexBehavior == Enum.ZIndexBehavior.Sibling
		for _, name in PIECES do
			local o = f:FindFirstChild(name)
			if o then o.ZIndex = sibling and 0 or f.ZIndex end
		end
		local t = f:FindFirstChild("KitText")
		if t then t.ZIndex = sibling and 2 or f.ZIndex + 1 end
	end
	apply()
	if not f:GetAttribute("KitLayered") then
		f:SetAttribute("KitLayered", true)
		f.AncestryChanged:Connect(apply)
		f:GetPropertyChangedSignal("ZIndex"):Connect(apply)
		local function padded(c)
			if not c:IsA("UIPadding") then return end
			c.Changed:Connect(function() fit(f) end)
			fit(f)
		end
		f.ChildAdded:Connect(padded)
		f.ChildRemoved:Connect(function(c) if c:IsA("UIPadding") then fit(f) end end)
		local pad = f:FindFirstChildOfClass("UIPadding")
		if pad then pad.Changed:Connect(function() fit(f) end) end
	end
end
-- A corner given to the frame afterwards (a round button) is the face's too.
local function follow(f)
	if f:GetAttribute("KitCorner") then return end
	f:SetAttribute("KitCorner", true)
	local corner = f:FindFirstChildOfClass("UICorner")
	if not corner then return end
	corner:GetPropertyChangedSignal("CornerRadius"):Connect(function()
		local r = corner.CornerRadius
		for _, d in f:GetDescendants() do
			if d:IsA("UICorner") and d ~= corner and (d.Parent.Name == "KitStuds" or d.Parent.Name == "KitFace" or d.Parent.Name == "KitRing") then d.CornerRadius = r end
		end
	end)
end
local function studs(f, o, radius)
	local s = one(f, "ImageLabel", "KitStuds")
	s.BackgroundTransparency, s.BorderSizePixel, s.Active = 1, 0, false
	s.Image, s.ScaleType, s.TileSize = K.STUDS, Enum.ScaleType.Tile, UDim2.fromOffset(o.tile or 36, o.tile or 36)
	s.ImageTransparency = o.studs or 0.62
	s.Size, s.Position, s.ZIndex = UDim2.fromScale(1, 1), UDim2.new(), f.ZIndex
	one(s, "UICorner").CornerRadius = radius
	return s
end
-- the white line just inside the black outline, fading to the face's own tint
local function ring(f, color, thick, radius)
	local r = one(f, "Frame", "KitRing")
	r.BackgroundTransparency, r.Active, r.ZIndex = 1, false, f.ZIndex
	r.AnchorPoint, r.Position, r.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.new(1, -thick * 2, 1, -thick * 2)
	one(r, "UICorner").CornerRadius = radius.Scale > 0 and radius or UDim.new(0, math.max(0, radius.Offset - thick))
	local st = one(r, "UIStroke")
	st.Color, st.Thickness, st.ApplyStrokeMode = WHITE, thick, Enum.ApplyStrokeMode.Border
	local g = one(st, "UIGradient")
	g.Rotation, g.Color = 90, ColorSequence.new(WHITE, color:Lerp(WHITE, 0.55))
	return r
end

-- A stud face on a frame that is already there. o: radius (a number, or true for a round one), stroke, studs (the
-- tile's transparency), tile, ring (false for none).
function K.Panel(f, colors, o)
	o = o or {}
	local c = K.Pair(colors)
	local textual = f:IsA("TextLabel") or f:IsA("TextButton") or f:IsA("TextBox")
	local radius = o.radius == true and UDim.new(1, 0) or UDim.new(0, o.radius or 6)
	f:SetAttribute("KitFace", true)
	f.BackgroundTransparency, f.BorderSizePixel = 0, 0
	f.BackgroundColor3 = WHITE
	local g = one(f, "UIGradient")
	g.Enabled, g.Rotation, g.Color = true, 90, ColorSequence.new(c[1], c[2])
	local st = one(f, "UIStroke", "UIStroke")
	st.Color, st.Thickness, st.Transparency = BLACK, o.stroke or 3, 0
	st.LineJoinMode, st.ApplyStrokeMode = Enum.LineJoinMode.Round, Enum.ApplyStrokeMode.Border
	one(f, "UICorner").CornerRadius = radius
	-- (a frame that lays its children out - a scrolling strip, a list - gets no pieces of its own among them: o.flat)
	local flat = o.flat or f:IsA("ScrollingFrame") or f:FindFirstChildWhichIsA("UIGridStyleLayout") ~= nil
	-- (the wells of a window - the dull pairs - are plain since 2026-11-28, with the window's body: owner, "take the
	-- lego effect off the windows' background and off the icons")
	if not flat and not dull(c) and not f:GetAttribute("KitPlain") then studs(f, { tile = o.tile, studs = o.studs or 0.62 }, radius)
	else local old = f:FindFirstChild("KitStuds");if old then old:Destroy() end end
	local small = f.Size.Y.Scale == 0 and f.Size.Y.Offset > 0 and f.Size.Y.Offset < 34
	if o.ring ~= false and not small and not dull(c) and not flat then ring(f, c[2], type(o.ring) == "number" and o.ring or 2.5, radius)
	else local old = f:FindFirstChild("KitRing");if old then old:Destroy() end end
	if textual then K.Mirror(f) end
	follow(f)
	layer(f)
	-- a colour written straight into the frame afterwards is a new colour for the face
	if not f:GetAttribute("KitWatched") then
		f:SetAttribute("KitWatched", true)
		f:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
			local asked = f.BackgroundColor3
			if asked == WHITE or not f:GetAttribute("KitFace") then return end
			-- (the same colour written again, as some code does every frame, changes nothing)
			if asked == f:GetAttribute("KitAsked") then f.BackgroundColor3 = WHITE return end
			f:SetAttribute("KitAsked", asked)
			K.Panel(f, K.Map and K.Map(asked, f:GetAttribute("KitSurface") == true) or asked, o)
		end)
	end
	return f
end

-- The 3D button: the button itself is the dark lip, a stud face lies on it `lip` pixels short of its foot.
function K.Button(b, colors, o)
	o = o or {}
	local c = K.Pair(colors)
	local radius = o.radius == true and UDim.new(1, 0) or UDim.new(0, o.radius or 6)
	local lip = c[2]:Lerp(BLACK, 0.5)
	b:SetAttribute("KitFace", nil)
	b:SetAttribute("KitLip", lip)
	b.AutoButtonColor, b.BorderSizePixel, b.BackgroundTransparency = false, 0, 0
	b.BackgroundColor3 = lip
	local own = b:FindFirstChildOfClass("UIGradient")
	if own then own.Enabled = false end
	local st = one(b, "UIStroke", "UIStroke")
	st.Color, st.Thickness, st.Transparency = BLACK, o.stroke or 2.5, 0
	st.LineJoinMode, st.ApplyStrokeMode = Enum.LineJoinMode.Round, Enum.ApplyStrokeMode.Border
	one(b, "UICorner").CornerRadius = radius
	local face = one(b, "Frame", "KitFace")
	face.Active, face.BorderSizePixel, face.BackgroundColor3, face.ZIndex = false, 0, WHITE, b.ZIndex
	face.Size, face.Position = UDim2.new(1, 0, 1, -(o.lip or 4)), UDim2.new()
	one(face, "UICorner").CornerRadius = radius
	local g = one(face, "UIGradient")
	g.Rotation, g.Color = 90, ColorSequence.new(c[1], c[2])
	-- (a button that only holds a picture - the HUD's, the hotbar's - has a plain face: o.studs == false, or K.Plain)
	if o.studs ~= false and not b:GetAttribute("KitPlain") then studs(face, { tile = o.tile or 30, studs = o.studs or 0.5 }, radius)
	else local old = face:FindFirstChild("KitStuds");if old then old:Destroy() end end
	if o.ring ~= false then ring(face, c[2], 2, radius) end
	if b:IsA("TextButton") then K.Mirror(b) end
	follow(b)
	layer(face)
	layer(b)
	local shadow = b:FindFirstChild("BottomShadow")
	if shadow then shadow.Visible = false end
	if not b:GetAttribute("KitWatched") then
		b:SetAttribute("KitWatched", true)
		b:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
			local asked = b.BackgroundColor3
			if asked == b:GetAttribute("KitLip") then return end
			if asked == b:GetAttribute("KitAsked") then b.BackgroundColor3 = b:GetAttribute("KitLip") return end
			b:SetAttribute("KitAsked", asked)
			K.Button(b, K.Map and K.Map(asked, false) or asked, o)
		end)
	end
	return b
end

-- Takes the studs off a dressed button or panel, for good (it stays plain when its colour is changed).
function K.Plain(f)
	f:SetAttribute("KitPlain", true)
	local face = f:FindFirstChild("KitFace") or f
	local s = face:FindFirstChild("KitStuds")
	if s then s:Destroy() end
	return f
end

-- A button that cannot be used just now: seen through by `alpha` (0 - as it is).
function K.Fade(b, alpha)
	if b:GetAttribute("KitFade") == alpha then return end
	b:SetAttribute("KitFade", alpha)
	b.BackgroundTransparency = alpha
	local st = b:FindFirstChild("UIStroke")
	if st then st.Transparency = alpha end
	local face = b:FindFirstChild("KitFace")
	if face then
		face.BackgroundTransparency = alpha
		local s = face:FindFirstChild("KitStuds")
		if s then s.ImageTransparency = 0.5 + alpha / 2 end
		local r = face:FindFirstChild("KitRing")
		if r then r.UIStroke.Transparency = alpha end
	end
end

-- ---- windows ------------------------------------------------------------------------------------------------
-- The body: K.Body under the kit's tile, a lighter line (K.BodyEdge) inside its black outline.
function K.Window(f)
	f:SetAttribute("KitFace", nil)
	f.BackgroundTransparency, f.BorderSizePixel, f.BackgroundColor3 = 0, 0, K.Body
	local g = f:FindFirstChildOfClass("UIGradient")
	if g then g.Enabled = false end
	local st = one(f, "UIStroke", "UIStroke")
	st.Color, st.Thickness, st.Transparency = BLACK, 4.5, 0
	st.LineJoinMode, st.ApplyStrokeMode = Enum.LineJoinMode.Round, Enum.ApplyStrokeMode.Border
	one(f, "UICorner").CornerRadius = UDim.new(0, 6)
	-- (the kit's tile lay over the body till 2026-11-28: K.BodyStuds brings it back)
	if K.BodyStuds then
		local tile = one(f, "ImageLabel", "KitStuds")
		tile.BackgroundTransparency, tile.BorderSizePixel, tile.Active = 1, 0, false
		tile.Image, tile.ScaleType, tile.TileSize, tile.ImageTransparency = K.BODY_TILE, Enum.ScaleType.Tile, UDim2.fromOffset(75, 75), 0.75
		tile.Size, tile.Position, tile.ZIndex = UDim2.fromScale(1, 1), UDim2.new(), f.ZIndex
		one(tile, "UICorner").CornerRadius = UDim.new(0, 6)
	else
		local old = f:FindFirstChild("KitStuds")
		if old then old:Destroy() end
	end
	local edge = one(f, "Frame", "KitRing")
	edge.BackgroundTransparency, edge.Active, edge.ZIndex = 1, false, f.ZIndex
	edge.AnchorPoint, edge.Position, edge.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.new(1, -8, 1, -8)
	one(edge, "UICorner").CornerRadius = UDim.new(0, 4)
	local es = one(edge, "UIStroke")
	es.Color, es.Thickness = K.BodyEdge, 3
	layer(f)
	return f
end

-- The title bar: a stud face in the window's colour with the kit's stripes across it.
function K.Header(f, colors)
	K.Panel(f, colors or K.P.purple, { studs = 0.5, tile = 52, stroke = 4, ring = 3.5 })
	local s = one(f, "ImageLabel", "KitStripes")
	s.BackgroundTransparency, s.Active, s.Image = 1, false, K.STRIPES
	s.AnchorPoint, s.Position, s.Size, s.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.6, 0.5), UDim2.new(0.44, 0, 1, 0), f.ZIndex
	layer(f)
	return f
end

-- ---- pictures -----------------------------------------------------------------------------------------------
-- Puts one of the kit's pictures into an ImageLabel. Returns whether it has one of that name.
function K.SetIcon(image, name)
	local cell = K.Sheet[name]
	if cell then
		image.Image = K.SHEET
		image.ImageRectOffset = Vector2.new((cell % 8) * 128, math.floor(cell / 8) * 128)
		image.ImageRectSize = Vector2.new(128, 128)
		return true
	end
	image.ImageRectOffset, image.ImageRectSize = Vector2.zero, Vector2.zero
	if K.Images[name] then
		image.Image = K.Images[name]
		return true
	end
	return false
end
function K.Icon(parent, name, size, props)
	local l = new("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, Active = false,
		Size = typeof(size) == "UDim2" and size or UDim2.fromOffset(size, size) }, nil)
	K.SetIcon(l, name)
	for k, v in props or {} do l[k] = v end
	l.Parent = parent
	return l
end
-- the soft rays behind a thing on show
function K.Rays(parent, color, scale)
	return new("ImageLabel", { Name = "KitRays", BackgroundTransparency = 1, Active = false, Image = K.GLOW, ImageTransparency = 0.45, ImageColor3 = color or WHITE,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(scale or 1.15, scale or 1.15),
		SizeConstraint = Enum.SizeConstraint.RelativeYY, ZIndex = 0 }, parent)
end

-- ---- switches and sliders (the kit's settings rows) -----------------------------------------------------------
local TRACK = rgb(18, 44, 96)
local function groove(class, name, parent, size, pos)
	local f = new(class, { Name = name, Size = size, Position = pos or UDim2.new(), BackgroundColor3 = TRACK, BorderSizePixel = 0 }, parent)
	new("UICorner", { CornerRadius = UDim.new(0, 8) }, f)
	new("UIStroke", { Color = BLACK, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round }, f)
	return f
end
local function knob(parent, props)
	props.Name, props.BackgroundColor3, props.BorderSizePixel, props.Active = "Knob", WHITE, 0, false
	local k = new("Frame", props, parent)
	new("UICorner", { CornerRadius = UDim.new(0, 6) }, k)
	new("UIStroke", { Color = BLACK, Thickness = 2, LineJoinMode = Enum.LineJoinMode.Round }, k)
	return k, new("UIGradient", { Rotation = 90 }, k)
end
-- A switch: a dark track with a knob in it - green and to the right for on, red and to the left for off (the kit
-- writes ON / OFF beside it; this game's rows say what they switch and no more). Returns the track - a button, press
-- it - and a function that shows a state.
local ON = ColorSequence.new(rgb(212, 255, 0), rgb(0, 255, 8))
local OFF = ColorSequence.new(rgb(255, 120, 60), rgb(230, 30, 30))
function K.Switch(parent, on, size, pos)
	local track = groove("TextButton", "Switch", parent, size or UDim2.fromOffset(104, 40), pos)
	track.Text, track.AutoButtonColor = "", false
	local k, g = knob(track, { Size = UDim2.fromScale(0.436, 0.78) })
	local function show(value, animate)
		local goal = UDim2.fromScale(value and 0.52 or 0.044, 0.11)
		if animate then game:GetService("TweenService"):Create(k, TweenInfo.new(0.15, Enum.EasingStyle.Quad), { Position = goal }):Play() else k.Position = goal end
		g.Color = value and ON or OFF
	end
	show(on, false)
	return track, show
end
-- A slider: a dark track, a yellow fill, a knob to drag (or press the track). `steps` snaps it: 20 is every 5%.
-- released(fraction) is called once, when the finger lets go of a new value; moved(fraction), if given, at every
-- value it passes on the way.
function K.Slider(parent, value, steps, released, size, pos, moved)
	local UIS = game:GetService("UserInputService")
	local bar = groove("TextButton", "Slider", parent, size, pos)
	bar.Text, bar.AutoButtonColor = "", false
	local fill = new("Frame", { Name = "Fill", BackgroundColor3 = rgb(255, 234, 126), BorderSizePixel = 0, Active = false }, bar)
	new("UICorner", { CornerRadius = UDim.new(0, 8) }, fill)
	local k, g = knob(bar, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, 22, 1.3, 0) })
	g.Color = ColorSequence.new(rgb(245, 255, 178), rgb(255, 225, 0))
	local shown, start = value, value
	local function show(v)
		shown = v
		fill.Size = UDim2.fromScale(v, 1)
		k.Position = UDim2.fromScale(v, 0.5)
	end
	show(value)
	local function at(x)
		local f = math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
		if steps then f = math.round(f * steps) / steps end
		if f == shown then return end
		show(f)
		if moved then moved(f) end
	end
	local dragging = false
	local function pointer(input) return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch end
	bar.InputBegan:Connect(function(input)
		if pointer(input) then dragging = true;at(input.Position.X) end
	end)
	local drag = UIS.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then at(input.Position.X) end
	end)
	local function let(f)
		dragging = false
		if f then
			show(f)
			if moved then moved(f) end
		end
		if shown ~= start then start = shown;released(shown) end
	end
	local ended = UIS.InputEnded:Connect(function(input)
		if dragging and pointer(input) then let() end
	end)
	bar.Destroying:Connect(function() drag:Disconnect();ended:Disconnect() end)
	-- (let: set a value as a finger would - a test's way in, its mouse does not reach the interface)
	return bar, show, let
end

-- ---- the roll -------------------------------------------------------------------------------------------------
-- The kit's second file, "Roll Animation & Reward Reveal Kit": a strip of cards rolls under two pointers, slows and
-- stops on the prize. Its pieces, for this game's own case windows (UIController's caseSpin runs them; the kit's own
-- screen - a ROLL button over a blurred world and a "YOU GOT ..." line - is not used).
K.ROLL_ART = "rbxassetid://121283687308405" -- the pointers and the arrows, one sheet
K.ROLL_DIVIDER = "rbxassetid://78120143794376"
K.ROLL_FX = "rbxassetid://103192850798425" -- the bursts
local GLINTS = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.13, 1), NumberSequenceKeypoint.new(0.131, 0.6),
	NumberSequenceKeypoint.new(0.24, 0.6), NumberSequenceKeypoint.new(0.241, 1), NumberSequenceKeypoint.new(0.56, 1), NumberSequenceKeypoint.new(0.561, 0.72),
	NumberSequenceKeypoint.new(0.8, 0.72), NumberSequenceKeypoint.new(0.801, 1), NumberSequenceKeypoint.new(1, 1) })
-- One card of the strip: a dark lip, a stud face in the two colours, a ring that turns, two slanted glints and a
-- place for the picture. Returns { card, picture, scale, ring } - scale and ring are the caller's to drive.
function K.RollCard(parent, colors, side)
	local c = K.Pair(colors)
	local radius = UDim.new(0, 14)
	local card = new("Frame", { Name = "RollCard", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(side, side), BackgroundColor3 = c[2]:Lerp(BLACK, 0.5), BorderSizePixel = 0 }, parent)
	new("UICorner", { CornerRadius = radius }, card)
	new("UIStroke", { Color = BLACK, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round }, card)
	local face = new("ImageLabel", { Name = "Face", Size = UDim2.new(1, 0, 1, -6), BackgroundColor3 = WHITE, BorderSizePixel = 0, Image = K.STUDS,
		ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(60, 60), ImageTransparency = 0.46 }, card)
	new("UICorner", { CornerRadius = radius }, face)
	new("UIGradient", { Rotation = 90, Color = ColorSequence.new(c[1], c[2]) }, face)
	-- (the kit's two slanted bars, drawn as one gradient so that the face's round corners cut them)
	local glints = new("Frame", { Name = "Glints", Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, face)
	new("UICorner", { CornerRadius = radius }, glints)
	new("UIGradient", { Rotation = 17, Transparency = GLINTS }, glints)
	local ring = new("Frame", { Name = "Ring", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -6, 1, -6) }, face)
	new("UICorner", { CornerRadius = UDim.new(0, 11) }, ring)
	local line = new("UIStroke", { Color = WHITE, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, ring)
	local turn = new("UIGradient", { Rotation = -90, Color = ColorSequence.new(c[1]:Lerp(c[2], 0.55), WHITE) }, line)
	local picture = new("Frame", { Name = "Picture", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -3), Size = UDim2.fromScale(0.86, 0.86) }, card)
	return { card = card, picture = picture, scale = new("UIScale", {}, card), ring = turn }
end
local function piece(parent, name, image, rect, size, pos, glow, gs, ga)
	local f = new("Frame", { Name = name, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size[1], size[2]), Position = UDim2.fromOffset(pos[1], pos[2]), ZIndex = 4 }, parent)
	local g = new("ImageLabel", { Name = "Glow", BackgroundTransparency = 1, Active = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(gs[1], gs[2]),
		Image = "rbxassetid://" .. glow, ImageTransparency = ga }, f)
	new("ImageLabel", { Name = "Art", BackgroundTransparency = 1, Active = false, Size = UDim2.fromScale(1, 1), Image = image, ImageRectOffset = Vector2.new(rect[1], rect[2]), ImageRectSize = Vector2.new(rect[3], rect[4]), ZIndex = 2 }, f)
	return f, { image = g, x = gs[1], y = gs[2], base = ga, phase = math.random() * math.pi * 2 }
end
-- The reel's furniture on a panel `width` wide and 200 high whose cards stand `step` apart: a pointer over and under
-- the middle, a glowing divider each side of the middle card, an arrow at each end. Returns { top, bottom, glows }.
function K.RollFrame(panel, width, step)
	local mid = width / 2
	local out = { glows = {} }
	local function add(...)
		local f, g = piece(panel, ...)
		table.insert(out.glows, g)
		return f
	end
	add("ArrowLeft", K.ROLL_ART, { 27, 46, 153, 243 }, { 34, 54 }, { 20, 100 }, "73260206723945", { 1.7015, 1.4419 }, 0.2)
	add("ArrowRight", K.ROLL_ART, { 305, 46, 155, 243 }, { 34, 54 }, { width - 20, 100 }, "124737739323908", { 1.693, 1.4419 }, 0.2)
	add("DividerLeft", K.ROLL_DIVIDER, { 190, 5, 134, 1014 }, { 30, 176 }, { mid - step / 2 - 9, 100 }, "115732891880758", { 4.3362, 1.4405 }, 0)
	add("DividerRight", K.ROLL_DIVIDER, { 190, 5, 134, 1014 }, { 30, 176 }, { mid + step / 2 + 9, 100 }, "115732891880758", { 4.3362, 1.4405 }, 0)
	out.top = add("PointerTop", K.ROLL_ART, { 750, 90, 246, 172 }, { 40, 28 }, { mid, 14 }, "120181140656859", { 1.4406, 1.6301 }, 0.05)
	out.bottom = add("PointerBottom", K.ROLL_ART, { 487, 76, 247, 184 }, { 40, 30 }, { mid, 186 }, "125292925981430", { 1.4389, 1.5882 }, 0.05)
	return out
end
-- The roll's pictures, fetched ahead (a case's window calls it as it opens): the first spin began before its
-- pointers had arrived. They are asked for through labels: a list of ids answers "failed" for good pictures.
local fetched
function K.RollPreload()
	if fetched then return end
	fetched = {}
	for _, image in { K.ROLL_ART, K.ROLL_DIVIDER, K.ROLL_FX, "rbxassetid://73260206723945", "rbxassetid://124737739323908", "rbxassetid://115732891880758",
		"rbxassetid://120181140656859", "rbxassetid://125292925981430" } do
		table.insert(fetched, new("ImageLabel", { Image = image }, nil))
	end
	task.spawn(function() pcall(function() game:GetService("ContentProvider"):PreloadAsync(fetched) end) end)
end
-- the furniture's glows breathe: call it every frame with the seconds gone
function K.RollPulse(glows, clock)
	for _, g in glows do
		local wave = (math.sin(clock * math.pi * 2 / 1.6 + g.phase) + 1) / 2
		local grow = 1 + 0.08 * wave
		g.image.Size = UDim2.fromScale(g.x * grow, g.y * grow)
		g.image.ImageTransparency = g.base + 0.3 * (1 - wave)
	end
end
-- the burst over the card that won, in its colour
function K.RollBurst(panel, x, y, color)
	local fx = new("ImageLabel", { Name = "WinFX", BackgroundTransparency = 1, Active = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(140, 110),
		Image = K.ROLL_FX, ImageRectOffset = Vector2.new(842, 558), ImageRectSize = Vector2.new(145, 96), ImageColor3 = color or WHITE, ScaleType = Enum.ScaleType.Fit, ZIndex = 5 }, panel)
	game:GetService("TweenService"):Create(fx, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(300, 230), ImageTransparency = 1, Rotation = 12 }):Play()
	game:GetService("Debris"):AddItem(fx, 1.5)
	return fx
end
return K
