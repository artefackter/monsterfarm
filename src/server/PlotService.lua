-- World layout. Gameplay still runs on the same invisible parts and coordinates as before;
-- everything visible is decoration spawned from the art library.
-- Guests: the profiles of owners that are not players (BotService) - they are not in DataService.Profiles, and
-- P.Position reads where their things stand from here.
local P = { Assigned = {}, Plots = {}, Lights = {}, Guests = {} }
local S = game.ReplicatedStorage.Shared
local CollectionService = game:GetService("CollectionService")
local C = require(S.Config.ZoneConfig)
local Color = require(S.Palette)
local Art = require(S.ArtKit)
local Garden = require(S.GardenEnvironment)

local LAWN_TOP = -0.5
local ISLAND_TOP = -0.5
local PLAZA_TOP = 0.5
local SEA_LEVEL = -14

function P.Part(parent, name, size, cf, color, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end

local function solid(parent, name, size, cf)
	local p = P.Part(parent, name, size, cf, Color3.new(1, 1, 1))
	p.Transparency = 1
	p.CastShadow = false
	return p
end

local function solidDisc(parent, name, radius, height, cf)
	-- Roblox cylinders run along X, hence the roll.
	local disc = solid(parent, name, Vector3.new(height, radius * 2, radius * 2), cf * CFrame.Angles(0, 0, math.pi / 2))
	disc.Shape = Enum.PartType.Cylinder
	return disc
end

-- Text on a sign. The client fills it in the player's language from the LocKey attribute.
local function signText(parent, cf, size, key, color)
	local carrier = Instance.new("Part")
	carrier.Name = "SignText"
	carrier.Size = size
	carrier.CFrame = cf
	carrier.Transparency = 1
	carrier.Anchored, carrier.CanCollide, carrier.CanTouch, carrier.CanQuery = true, false, false, false
	carrier.CastShadow = false
	carrier.Parent = parent
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 42
	gui.LightInfluence = 0.3
	gui.Parent = carrier
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = color or Color.Ink
	label.TextScaled = true
	label.TextWrapped = true
	label.AutoLocalize = false
	label.Font = Enum.Font.GothamBlack
	label.Text = ""
	if key then
		label:SetAttribute("LocKey", key)
	end
	label.Parent = gui
	return label, carrier
end

P.SignText = signText
P.Solid = solid
P.PlazaTop = PLAZA_TOP


-- Toggled by the day/night loop in Main.
function P.SetNight(night)
	workspace:SetAttribute("IsNight", night)
	for _, light in ipairs(CollectionService:GetTagged("NightLight")) do
		light.Enabled = night
	end
	for _, part in ipairs(CollectionService:GetTagged("NightGlow")) do
		part.Material = night and Enum.Material.Neon or Enum.Material.SmoothPlastic
	end
end

-- A closed outline around the island and the road extension. The opening in
-- the island wall is cut at the road edges, not by skipping approximate segments.
local function buildBoundary(w)
 local road = require(S.Config.RoadConfig)
 local cfg = C.Boundary
 -- The wall runs round the island, Boundary.Inset inside its edge - open towards the ruins as wide as the road, and
 -- across from it for the bridge to the Blood Moon arena. (Round again since 2026-11-27 - owner: "making the world
 -- square was a mistake, let us bring the round centre back"; from 2026-11-23 it ran along the four sides of a
 -- square island, longer along the road from 2026-11-24.)
 local radius = C.Island.Radius - cfg.Inset
 local half = road.Width / 2 + cfg.Thickness / 2
 local dir = road.Dir.Unit
 local right = Vector3.new(-dir.Z, 0, dir.X)
 local opening = math.asin(half / radius)
 local bottom = -4
 local wall = Instance.new("Model")
 wall.Name = "MapBoundary"
 wall:SetAttribute("Radius", radius)
 wall:SetAttribute("WallTop", bottom + cfg.Height)
 wall.Parent = w
 -- Every stretch has one invisible collider as tall as the old wall, so nobody jumps out.
 local function collider(a, b, cf, length)
  local body = P.Part(wall, "BoundaryWall", Vector3.new(cfg.Thickness, cfg.Height, length + .4), cf * CFrame.new(0, bottom + cfg.Height / 2, 0), Color3.fromHex("625474"))
  body.Transparency = 1
  body.CanTouch = false
  body.CastShadow = false
  return body
 end
 -- The wall's look. It was laid like bricks in four greys with a coping, battlements and green tufts on top (lilac
 -- at first; dark stone since 2026-11-15, the ruins gate's; eight courses since 2026-11-23). Owner, 2026-11-24:
 -- "make the wall one colour, without the teeth" - each stretch is now its own collider shown: one smooth block of
 -- the old stone's middle grey, cfg.Height tall, flat on top. (Some 1,500 parts fewer.)
 -- Earth-brown in the stud checker with grass along its top since the evening of 2026-11-28 (owner, with pictures:
 -- "attached what colour I want the walls and the gate"; the checker is StudStyle's, by the part's name). That day it
 -- had gone from the dark stone 5B5760 to sand E0C48A, of nine colours shown on the live island.
 -- (965C34 is that map's wall; its texture and the slab along the top are its numbers too: StudStyle)
 local STONE = Color3.fromHex("965C34")
 local function segment(a, b, visible)
  local length = (b - a).Magnitude
  local cf = CFrame.lookAt((a + b) / 2, b)
  local body = collider(a, b, cf, length)
  if not visible then
   return -- along the road the road's own walls are what you see; a second face there flickers
  end
  body.Transparency = 0
  body.Color = STONE
  body.Material = Enum.Material.SmoothPlastic
  body.CastShadow = true
  local top = P.Part(wall, "BoundaryTop", Vector3.new(cfg.Thickness, 4, length + .4), cf * CFrame.new(0, bottom + cfg.Height + 2, 0), require(S.GardenEnvironment).Green)
  top.Material = Enum.Material.SmoothPlastic
  top.CanCollide, top.CanTouch, top.CanQuery, top.CastShadow = false, false, false, false
 end
 local function point(angle)
  return (dir * math.cos(angle) + right * math.sin(angle)) * radius
 end
 -- A second opening right across from the road (2026-11-13): the walled bridge to the Blood Moon arena.
 local BM = require(S.Config.BloodMoonConfig)
 local g = BM.Arena.Gap + cfg.Thickness / 2
 local gapA = math.asin(g / radius)
 for _, range in { { opening, math.pi - gapA }, { math.pi + gapA, 2 * math.pi - opening } } do
  local n = math.max(1, math.round(cfg.Segments * (range[2] - range[1]) / (2 * math.pi)))
  for i = 1, n do
   segment(point(range[1] + (range[2] - range[1]) * (i - 1) / n), point(range[1] + (range[2] - range[1]) * i / n), true)
  end
 end
 -- the bridge's walls and the arena's round wall, open only towards the island
 local center = BM.ArenaCenter()
 local ring = BM.Arena.Radius + cfg.Thickness / 2
 local reach = center.Magnitude - math.sqrt(ring * ring - g * g)
 for _, side in ipairs({ -1, 1 }) do
  segment(-dir * math.sqrt(radius * radius - g * g) + right * g * side, -dir * reach + right * g * side, true)
 end
 local gb = math.asin(g / ring)
 local arenaSegments = 40
 for i = 1, arenaSegments do
  local a = gb + (2 * math.pi - 2 * gb) * (i - 1) / arenaSegments
  local b = gb + (2 * math.pi - 2 * gb) * i / arenaSegments
  -- colliders only: the arena's look is its amphitheatre of stands (buildBloodArena)
  segment(center + (dir * math.cos(a) + right * math.sin(a)) * ring, center + (dir * math.cos(b) + right * math.sin(b)) * ring, false)
 end
 wall:SetAttribute("BloodArena", center)
 local join = math.sqrt(radius * radius - half * half)
 local finish = road.Rim + road.Length + cfg.Thickness / 2
 for _, side in ipairs({-1, 1}) do
  -- Visible from the round wall up to the road's first buildings, so there is no gap; past them the road's own
  -- walls show
  segment(dir * join + right * half * side, dir * road.Rim + right * half * side, true)
  -- Along the road: colliders in pieces. One 3900-stud part was clipped by Roblox to 2048 and, lying across the
  -- middle locations, shut the boss pockets there (owner, 2026-11-13: "you can't get to Patient Zero"); now each
  -- piece stays short, and there is a gap at every pocket on this side.
  local Pr = require(S.Config.RoadProgression)
  local cuts = {}
  for _, d in Pr.Arenas do -- (three arenas a location since 2026-11-17)
   if d.PocketSide == side then table.insert(cuts, { d.DoorS - Pr.DoorWidth / 2, d.DoorS + Pr.DoorWidth / 2 }) end
  end
  table.sort(cuts, function(a, b) return a[1] < b[1] end)
  local s0 = 0
  local function run(a, b)
   local pieces = math.max(1, math.ceil((b - a) / 600))
   for k = 0, pieces - 1 do
    local p0, p1 = a + (b - a) * k / pieces, a + (b - a) * (k + 1) / pieces
    segment(dir * (road.Rim + p0) + right * half * side, dir * (road.Rim + p1) + right * half * side, false)
   end
  end
  for _, cut in cuts do
   if cut[1] > s0 then run(s0, cut[1]) end
   s0 = cut[2]
  end
  run(s0, finish - road.Rim)
 end
 segment(dir * finish - right * half, dir * finish + right * half, false)
end

-- The Blood Moon arena (owner, 2026-11-13): an amphitheatre of dark stone beyond the island wall, across from the
-- ruins road, reached over a cobbled bridge through a slot in its stands. A blood-red sand floor with the seal and
-- bone spikes round its edge, six tiers of stands rising all round, pale columns on top, and an arch over the
-- opening in the island wall with the arena's name. No lamps: the Blood Moon's own light is enough. Its colliders are
-- buildBoundary's; the giant appears in the middle and never leaves.
local function buildBloodArena(w)
 local BM = require(S.Config.BloodMoonConfig)
 local center = BM.ArenaCenter()
 local road = require(S.Config.RoadConfig)
 local dir = road.Dir.Unit
 local R, gap, tiers = BM.Arena.Radius, BM.Arena.Gap, BM.Arena.Tiers or 6
 local m = Instance.new("Model")
 m.Name = "BloodArena"
 m.Parent = w
 local function deco(name, size, cf, color, material, shape)
  local q = P.Part(m, name, size, cf, color, shape)
  q.Material = material or Enum.Material.SmoothPlastic
  q.CanCollide, q.CanQuery, q.CanTouch = false, false, false
  return q
 end
 local facing = CFrame.lookAt(center, center + dir) -- -Z looks back at the island
 local function at(x, y, z) return facing * CFrame.new(x, y, z) end
 -- The floors you walk on (solid, so navigation and grave drops find them). The bridge sits a little above the
 -- island's lawn surface: level with it, the two flickered against each other.
 local wallR = C.Island.Radius - C.Boundary.Inset
 local from, to = wallR - 6, center.Magnitude - R + 4
 local bridge = P.Part(m, "BloodBridge", Vector3.new(gap * 2 + 4, 4, to - from), CFrame.lookAt(-dir * (from + to) / 2 + Vector3.new(0, ISLAND_TOP - 1.92, 0), -dir * to + Vector3.new(0, ISLAND_TOP - 1.92, 0)), Color3.fromHex("4A3F52"))
 bridge.Material = Enum.Material.Cobblestone
 local floor = solidDisc(m, "BloodFloor", R + 4, 4, CFrame.new(center.X, ISLAND_TOP - 1.92, center.Z))
 floor.Transparency = 0
 floor.Color = Color3.fromHex("3E2A33")
 floor.Material = Enum.Material.Slate
 local top = ISLAND_TOP + 0.08
 local function disc(name, radius, y, color, material)
  return deco(name, Vector3.new(0.06, radius * 2, radius * 2), CFrame.new(center.X, top + y, center.Z) * CFrame.Angles(0, 0, math.pi / 2), color, material, Enum.PartType.Cylinder)
 end
 disc("BloodRim", R + 2, 0.03, Color3.fromHex("2A1A22"))
 disc("BloodSand", R - 1, 0.05, Color3.fromHex("6B2A33"), Enum.Material.Sand)
 disc("BloodLine", R * 0.55, 0.06, Color3.fromHex("2A1A22"))
 disc("BloodSandInner", R * 0.55 - 1, 0.07, Color3.fromHex("7A303A"), Enum.Material.Sand)
 Art.Spawn("MR_ArenaSeal", m, CFrame.new(center.X, top + 0.08, center.Z), { scale = Vector3.new(6.5, 0.4, 6.5), tints = { Main = Color3.fromRGB(190, 60, 70) } })
 -- the way in faces the island (local -Z); stands and props keep out of it
 local function wayIn(x, z, margin)
  return z < 0 and math.abs(x) < gap + (margin or 4)
 end
 -- bone spikes in little clumps round the edge of the floor
 for k = 0, 13 do
  local a = (k + 0.5) / 14 * math.pi * 2
  local sx, sz = math.sin(a) * (R - 3), math.cos(a) * (R - 3)
  if not wayIn(sx, sz, 8) then
   for n = 0, 2 do
    deco("BoneSpike", Vector3.new(1.4, 8 - n * 1.8, 1.4), at(sx + (n - 1) * 1.8, top + (8 - n * 1.8) / 2, sz) * CFrame.Angles(0, 0, (n - 1) * 0.25), Color3.fromHex("E6DCC4"))
   end
  end
 end
 -- The stands: tiers of a round bowl, each a ring of blocks from below the floor up to its seat
 local stoneA, stoneB, cap = Color3.fromHex("4B3A55"), Color3.fromHex("3E2F48"), Color3.fromHex("6E2233")
 local segments = 32 -- was 64 (2026-11-14, performance)
 for k = 0, tiers - 1 do
  local r = R + 7 + k * 8
  local seat = 6 + k * 4
  local height = seat + 6
  for n = 0, segments - 1 do
   local t0, t1 = n / segments * math.pi * 2, (n + 1) / segments * math.pi * 2
   local tm = (t0 + t1) / 2
   local x, z = math.sin(tm) * r, math.cos(tm) * r
   local function clear(t) return not wayIn(math.sin(t) * r, math.cos(t) * r, 3 + k * 1.5) end -- ends too: long segments
   if clear(t0) and clear(tm) and clear(t1) then
    local p0, p1 = at(math.sin(t0) * r, 0, math.cos(t0) * r).Position, at(math.sin(t1) * r, 0, math.cos(t1) * r).Position
    local mid = at(x, top + seat - height / 2, z).Position
    deco("Stand", Vector3.new(8.6, height, (p1 - p0).Magnitude + 0.6), CFrame.lookAt(mid, mid + (p1 - p0)), k % 2 == 0 and stoneA or stoneB, Enum.Material.Slate)
    do
     local edge = at(math.sin(tm) * (r - 4.1), top + seat + 0.15, math.cos(tm) * (r - 4.1)).Position
     deco("StandEdge", Vector3.new(0.5, 0.3, (p1 - p0).Magnitude + 0.6), CFrame.lookAt(edge, edge + (p1 - p0)), cap)
    end
   end
  end
 end
 -- pale columns along the top row, a dark cap on each
 local rTop = R + 7 + tiers * 8
 local seatTop = 6 + (tiers - 1) * 4
 for n = 0, 15 do -- 16 columns, was 32 (2026-11-14)
  local t = (n + 0.5) / 16 * math.pi * 2
  local x, z = math.sin(t) * rTop, math.cos(t) * rTop
  if not wayIn(x, z, 14) then
   deco("Column", Vector3.new(3, 14, 3), at(x, top + seatTop + 7, z), Color3.fromHex("D9CFC0"), Enum.Material.Slate)
   deco("ColumnCap", Vector3.new(4.4, 1.2, 4.4), at(x, top + seatTop + 14.6, z), cap)
  end
 end
 -- the arch over the opening in the island wall, its name facing the island; set back from the wall so no face
 -- lies on a wall face (those flickered)
 local archAt = -dir * (wallR - 4.3)
 local archCF = CFrame.lookAt(archAt + Vector3.new(0, ISLAND_TOP, 0), archAt + dir + Vector3.new(0, ISLAND_TOP, 0)) -- -Z faces the island
 local stone, red = Color3.fromHex("4B3A55"), Color3.fromHex("8E1F35")
 for _, e in ipairs({ -1, 1 }) do
  -- (as high as the wall beside it, which grew on 2026-11-23: the towers stood 40 and the beam at 34)
  local rise = C.Boundary.Height
  deco("ArchTower", Vector3.new(8, rise, 8), archCF * CFrame.new(e * (gap + 6.3), rise / 2, 0), stone, Enum.Material.Slate)
  deco("ArchTowerCap", Vector3.new(9.6, 1.6, 9.6), archCF * CFrame.new(e * (gap + 6.3), rise + .8, 0), red)
  -- (below the beam: at rise - 16 they hung over the two ends of the arena's name on it)
  deco("ArchBanner", Vector3.new(5, 14, 0.3), archCF * CFrame.new(e * (gap + 6.3), rise - 22, -4.2), red)
 end
 local beam = C.Boundary.Height - 10
 deco("ArchBeam", Vector3.new(gap * 2 + 20.6, 6, 8), archCF * CFrame.new(0, beam, 0), stone, Enum.Material.Slate)
 local label = signText(m, archCF * CFrame.new(0, beam, -4.06), Vector3.new(gap * 2 + 16, 4.4, 0.1), "bloodArenaSign", Color3.fromHex("FFD2D8"))
 label.Parent.PixelsPerStud = 16
 local stroke = Instance.new("UIStroke")
 stroke.Color, stroke.Thickness = Color3.fromHex("3A0010"), 3
 stroke.Parent = label
end

-- Voxel bump overlay on a face of a part (works on invisible parts too). The owner wants the play area
-- to keep its smooth cartoon grass, so nothing on the island uses it; it is here for the ruins.
local function studs(part, face, transparency)
	local W = require(S.Config.WorldConfig)
	local t = Instance.new("Texture")
	t.Name = "Studs"
	t.Texture = W.StudTexture
	t.Face = face or Enum.NormalId.Top
	t.StudsPerTileU, t.StudsPerTileV = W.StudTile, W.StudTile
	t.Transparency = transparency or 0.1
	t.Parent = part
	return t
end
local function studLayer(parent, name, size, cf)
	local q = P.Part(parent, name, size, cf, Color3.new(1, 1, 1))
	q.Transparency, q.CanCollide, q.CanQuery, q.CanTouch, q.CastShadow = 1, false, false, false, false
	studs(q)
	return q
end

-- The plaza: a low stone promenade round an open lawn with the slime fountain, a kerb of stones, festival poles with
-- garlands of bulbs and flags all round. (As it was until 2026-11-23, when it became a square of lilac paving with
-- the island; back with the round island on 2026-11-27 - owner: "let us bring the round centre back".)
-- Garden V4 tiles share the original promenade footprint and collider.
local function decoratePlaza(w)
	-- Rebuilt on 2026-11-28 after the owner's picture of a block-built plaza ("redo the centre fully after the
	-- reference"): peach paving under the stud checker with a purple ten-sided ring, a statue in the middle where the
	-- slime fountain was (a golden monster climbing out by its gravestone), and round the edge a low wooden fence -
	-- purple-capped posts, lanterns, bunting - open wherever a path arrives. All of it plain blocks. (Before: a stone
	-- promenade of modelled tiles round a lawn, a kerb of stones, tall festival poles with garlands, the fountain.)
	-- The stalls and boards are InterfaceService's and stand where they stood.
	local folder=Instance.new('Model');folder.Name='PlazaDecor';folder.Parent=w
	local function deco(name,size,cf,color,shape,material)
		local q=P.Part(folder,name,size,cf,Color3.fromHex(color),shape)
		q.Material=material or Enum.Material.SmoothPlastic
		q.CanCollide,q.CanTouch,q.CanQuery,q.CastShadow=false,false,false,false
		return q
	end
	local function disc(name,radius,height,y,color)
		return deco(name,Vector3.new(height,radius*2,radius*2),CFrame.new(0,y,0)*CFrame.Angles(0,0,math.pi/2),color,Enum.PartType.Cylinder)
	end
	-- The paving, the fence and the lanterns are the owner's models since the night of 2026-11-28 (art/center-review-v2,
	-- in ArtModels: PlazaPaving - 52 studs to its edge, FenceBunting - a stretch 9.3 long, LanternPost): the paving
	-- scaled to the plaza, a lantern post either side of each path's mouth, fence stretches between. Blocks laid here
	-- (a peach disc, a purple ring, posts and rails) stood in for them for an afternoon.
	local PZ=C.Plaza.Radius
	local k=PZ/52
	for _,q in Art.Spawn('PlazaPaving',folder,CFrame.new(0,PLAZA_TOP-.63*k+.02,0),{scale=Vector3.new(k,k,k)}) do q.CastShadow=false end
	local RoadC=require(S.Config.RoadConfig);local dir=RoadC.Dir.Unit;local right=Vector3.new(-dir.Z,0,dir.X)
	local FENCE=PZ-1.6
	local function mouth(width) return math.deg(math.asin((width/2+2.8)/FENCE)) end -- (half a path's opening, in degrees)
	local gaps={{0,mouth(18)},{180,mouth(18)}}
	for _,degrees in C.Farms.Angles do table.insert(gaps,{degrees%360,mouth(12)}) end
	table.sort(gaps,function(x,y) return x[1]<y[1] end)
	local function onRing(degrees)
		local a=math.rad(degrees);return (dir*math.cos(a)+right*math.sin(a))*FENCE+Vector3.new(0,PLAZA_TOP,0)
	end
	local function facing(point) return CFrame.lookAt(point,Vector3.new(0,point.Y,0)) end
	for i,gap in ipairs(gaps) do
		local nextGap=gaps[i%#gaps+1]
		local from,to=gap[1]+gap[2],nextGap[1]-nextGap[2]
		if to<from then to+=360 end
		Art.Spawn('LanternPost',folder,facing(onRing(from)),{})
		Art.Spawn('LanternPost',folder,facing(onRing(to)),{})
		-- between the two posts: stretches of fence, each drawn out a little to close the row
		local inner=math.deg(1.2/FENCE)
		local a0,a1=from+inner,to-inner
		local count=math.max(1,math.round(math.rad(a1-a0)*FENCE/9.3))
		for n=0,count-1 do
			local d0,d1=a0+(a1-a0)*n/count,a0+(a1-a0)*(n+1)/count
			local p0,p1=onRing(d0),onRing(d1)
			Art.Spawn('FenceBunting',folder,facing((p0+p1)/2),{scale=Vector3.new((p1-p0).Magnitude/9.32,1,1)})
		end
	end
	-- The middle is the top player's statue (LeaderboardService builds it on SocialConfig.Statue.At): only a low
	-- stone step round its plinth is laid here. (A golden antlered monster by a gravestone stood here for a few hours
	-- of 2026-11-28 - owner: "in the centre, in place of the deer, the top player now stands".)
	disc('StatueStep',8.4,.5,PLAZA_TOP+.25,'6C6C78')
end

-- Where farm i stands and where its gate looks (ZoneConfig.Farms): on a ring round the plaza, Farms.Radius from the
-- island's middle at Farms.Angles[i] degrees from the road's line, its gate looking at the middle. (Three either side
-- of an avenue while the island was a square, 2026-11-23 to 2026-11-27.) Returns the farm's frame (-Z to its gate)
-- and its middle.
local function farmFrame(i)
	local f=C.Farms;local a=math.rad(f.Angles[i])
	local dir=require(S.Config.RoadConfig).Dir.Unit;local right=Vector3.new(-dir.Z,0,dir.X)
	local pos=(dir*math.cos(a)+right*math.sin(a))*f.Radius
	return CFrame.lookAt(pos,Vector3.zero),pos
end
P.FarmFrame=farmFrame

local function buildWorld(w)
	-- Sea, island, plaza
	for gridX = -1, 1 do
		for gridZ = -1, 1 do
			local sea = P.Part(w, "Sea", Vector3.new(2048, 1, 2048), CFrame.new(gridX * 2048, SEA_LEVEL - 0.5, gridZ * 2048), Color.Sea)
			sea.Material = Enum.Material.SmoothPlastic
			sea.CanCollide, sea.CanQuery, sea.CanTouch, sea.CastShadow = false, false, false, false
		end
	end
	-- The island: the round island's mesh with its foam, a flat collider under the grass, the grass on top. (Round
	-- again since 2026-11-27; a square block of earth from 2026-11-23.) The mesh is 170 studs to its edge.
	local R = C.Island.Radius
	local grow = R / 170
	Art.Spawn("W_Foam", w, CFrame.new(0, SEA_LEVEL + 0.05, 0), { scale = Vector3.new(grow, 1, grow) })
	Art.Spawn("W_Island", w, CFrame.new(0, ISLAND_TOP, 0), { scale = Vector3.new(grow, 1, grow) })
	solidDisc(w, "Island", R, 4, CFrame.new(0, ISLAND_TOP - 2, 0))
	Garden.Lawn(w, R - 2, ISLAND_TOP + .015)
	decoratePlaza(w)
	local PZ = C.Plaza.Radius
	solidDisc(w, "Plaza", PZ, 2, CFrame.new(0, PLAZA_TOP - 1, 0))
	buildBoundary(w)
	buildBloodArena(w)

	-- (the slime fountain stood in the middle till 2026-11-28; the top player's statue has its own solid plinth)

	-- Scenery between the farms, placed from a fixed seed so every server looks the same
	local rng = Random.new(1729)
	local RoadC = require(S.Config.RoadConfig)
	local L = R - C.Boundary.Inset
	local farms = C.Farms
	local roadDir = RoadC.Dir.Unit
	local roadRight = Vector3.new(-roadDir.Z, 0, roadDir.X)
	local function insidePlot(pos)
		if pos.Magnitude < PZ + 8 then
			return true -- the plaza
		end
		local roadAlong = pos:Dot(roadDir)
		local lateral = (pos - roadDir * roadAlong).Magnitude
		if lateral < 13 then
			return true -- the walkways from the plaza to the ruins gate and, the other way, to the Blood Moon arena's bridge
		end
		if roadAlong > L - 44 and lateral < RoadC.Width / 2 + 8 then
			return true -- the clearing in front of the gate
		end
		for i = 1, #farms.Angles do
			local base, c = farmFrame(i)
			local v = base:PointToObjectSpace(pos)
			if math.abs(v.X) < C.FarmHalf + 4 and math.abs(v.Z) < C.FarmHalf + 4 then
				return true -- a farm
			end
			-- keep the walkway from the plaza to its gate clear
			local toGate = c.Unit
			local along = pos:Dot(toGate)
			if along > 0 and along < farms.Radius and (pos - toGate * along).Magnitude < 9 then
				return true
			end
		end
		return false
	end
	-- (spread evenly over the ring's area: by the square root, or most would stand round the plaza)
	local function scatter(name, count, minR, maxR, minScale, maxScale, tint)
		local placed, tries = 0, 0
		while placed < count and tries < count * 40 do
			tries += 1
			local a, r = rng:NextNumber(0, math.pi * 2), math.sqrt(rng:NextNumber(minR * minR, maxR * maxR))
			local pos = Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			if not insidePlot(pos) then
				local scale = rng:NextNumber(minScale, maxScale)
				Art.Spawn(name, w, CFrame.new(pos.X, ISLAND_TOP - 0.05, pos.Z) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0), { scale = scale, tints = tint and { Main = tint } or nil })
				placed += 1
			end
		end
	end
	local edge = L - 12
	-- Gloomier since 2026-11-13 (owner: the island looked "too childish" next to the ruins): darker greens, dead
	-- trees among the live ones. Thinned on 2026-11-14 (owner: too much detail, phones run hot): about half the trees
	-- and bushes, no mushrooms, rocks, pumpkins or fallen leaves.
	scatter("W_TreeA", 12, 60, edge, 0.85, 1.25, Color3.fromRGB(120, 138, 112))
	scatter("W_TreeB", 7, 60, edge, 0.85, 1.2, Color3.fromRGB(120, 132, 112))
	scatter("MR_TwistedTree", 6, 60, edge, 0.55, 0.85)
	task.wait()
	-- (no small bushes or tufts since 2026-11-27 - owner: "take the mini bushes out of the centre too")
	scatter("W_Flowers", 6, 46, edge, 1.3, 2)
	-- Friendly spooky trees: placed by hand in the gaps between the farms, a little in front of their gates, their
	-- faces to the plaza (none in the road's gap or the bridge's).
	for _, degrees in { 60, 120, -60, -120 } do
		local a = math.rad(degrees)
		local pos = (roadDir * math.cos(a) + roadRight * math.sin(a)) * (farms.Radius - C.FarmHalf - 30) + Vector3.new(0, ISLAND_TOP - 0.05, 0)
		Art.Spawn("W_TreeC", w, CFrame.lookAt(pos, Vector3.new(0, pos.Y, 0)), { scale = 1.25 })
	end

	-- Clouds, drifted slowly by the client
	for i = 1, 10 do
		local a = i / 10 * math.pi * 2 + rng:NextNumber(0, 0.4)
		local r = rng:NextNumber(210, 380)
		local parts = Art.Spawn("W_Cloud", w, CFrame.new(math.cos(a) * r, rng:NextNumber(55, 105), math.sin(a) * r) * CFrame.Angles(0, a, 0), { scale = rng:NextNumber(0.9, 1.7) })
		CollectionService:AddTag(parts.Main, "ArtCloud")
	end

	-- The paths (owner, 2026-11-28: "take away the tiles that lead towards the ruins and the players' farms -
	-- delete them altogether", and "all the roads inside the centre, to the players' farms and so on, are to be the
	-- one that lies in the ruins' first location"): that road's own earth path - its colour, its darker edges - from
	-- the plaza to the ruins gate, to the Blood Moon arena's bridge and to every farm's gate. (Pale modelled tiles
	-- ran to the gate and the bridge before; the ones to the farms had gone on 2026-11-27.) A third of a stud tall
	-- and solid: thinner, the lawn's texture shows through it from afar.
	local PATH = Color3.fromHex(require(S.Config.WorldConfig).Districts[1].Path)
	local PATH_EDGE = PATH:Lerp(Color3.new(0, 0, 0), 0.18)
	local function walk(from, to, width)
		local v = to - from
		local n = math.max(1, math.ceil(v.Magnitude / 40))
		for k = 0, n - 1 do
			local p0, p1 = from + v * (k / n), from + v * ((k + 1) / n)
			local mid = (p0 + p1) / 2 + Vector3.new(0, ISLAND_TOP + 0.15, 0)
			local cf = CFrame.lookAt(mid, mid + v.Unit)
			local length = (p1 - p0).Magnitude + 0.05
			local slab = P.Part(w, "HubPath", Vector3.new(width, 0.3, length), cf, PATH)
			slab.Material, slab.CastShadow, slab.CanTouch, slab.CanQuery = Enum.Material.SmoothPlastic, false, false, false
			for _, side in { -1, 1 } do
				local edge = P.Part(w, "HubPathEdge", Vector3.new(1.4, 0.34, length), cf * CFrame.new(side * (width / 2 + 0.7), 0.02, 0), PATH_EDGE)
				edge.Material, edge.CastShadow, edge.CanTouch, edge.CanQuery = Enum.Material.SmoothPlastic, false, false, false
			end
		end
	end
	walk(roadDir * PZ, roadDir * RoadC.Rim, 18)
	walk(-roadDir * PZ, -roadDir * (L - 8), 18)
	for i = 1, #farms.Angles do
		local _, middle = farmFrame(i)
		walk(middle.Unit * PZ, middle.Unit * (farms.Radius - C.FarmHalf), 12)
	end
end

-- The farm's own things besides the house, the cemetery and the fence: the soil beds (2026-11-23, owner's picture:
-- beds either side of a grass path - PlacementConfig.Soil; monsters stand on them), the scarecrow and the workbench
-- in the front corners, a cart at the back, lamps on the fence. None of it is solid.
-- (A ring of planted beds with crops, a well, crates and a night mist came on 2026-11-13 and went the next day:
-- too much detail, phones ran hot.)
local function buildGarden(m,at,index,F)
 local PC=require(S.Config.PlacementConfig);local WA=require(S.WorldArt)
 local garden=Instance.new('Model');garden.Name='Garden';garden.Parent=m
 local WOOD_DARK=Color3.fromHex('3B2B21')
 local function piece(name,size,cf,color,material,shape)
  local q=P.Part(garden,name,size,cf,color,shape);q.Material=material or Enum.Material.SmoothPlastic
  q.CanCollide,q.CanQuery,q.CanTouch=false,false,false;return q
 end
 local function prop(asset,x,z,scale,yaw,tints)
  local parts=Art.Spawn(asset,garden,at(x,z)*CFrame.Angles(0,math.rad(yaw or 0),0),{scale=scale or 1,tints=tints})
  for _,q in parts do if typeof(q)=='Instance' and q:IsA('BasePart') then q.CanCollide,q.CanQuery,q.CanTouch=false,false,false end end
  return parts
 end
 local function ball(name,size,cf,color) return piece(name,size,cf,color,Enum.Material.SmoothPlastic,Enum.PartType.Ball) end
 -- the beds: a slab of soil in a darker border, a hand above the grass; a row of furrows along each
 local SOIL,BORDER,FURROW=Color3.fromHex('7B4F33'),Color3.fromHex('553524'),Color3.fromHex('6B432B')
 for k,b in ipairs(PC.Soil) do
  -- (raised and solid: PlacementConfig.SoilHeight; no rays stop on them, so placing and the raiders' paths go by the lawn)
  local h=PC.SoilHeight
  local soil=piece('Soil',Vector3.new(b.W,h,b.D),at(b.X,b.Z,LAWN_TOP+h/2),SOIL);soil.CastShadow=false;soil.CanCollide=true;soil:SetAttribute('Bed',k)
  for _,e in {{0,b.D/2+.5,b.W+2,1},{0,-b.D/2-.5,b.W+2,1},{b.W/2+.5,0,1,b.D},{-b.W/2-.5,0,1,b.D}} do
   local border=piece('SoilBorder',Vector3.new(e[3],h+.25,e[4]),at(b.X+e[1],b.Z+e[2],LAWN_TOP+(h+.25)/2),BORDER);border.CastShadow=false;border.CanCollide=true
  end
  for row=-1,1 do piece('Furrow',Vector3.new(b.W-3,.06,.7),at(b.X,b.Z+row*(b.D/3.4),LAWN_TOP+h+.02),FURROW).CastShadow=false end
 end
 -- a scarecrow in the front corner, a cart at the back
 prop('W_Scarecrow',PC.Scarecrow.X,PC.Scarecrow.Z,.9,200,{Main=Color3.fromRGB(170,150,135)})
 -- The workbench (owner, 2026-11-13: "a bench on the farm to upgrade guns"). The approved bench (WorkbenchModel,
 -- 2026-11-13): a heavy oak table with a vice, a rifle on a mat, mutagen bottles, a lantern and a tool rack; its
 -- spinning circle opens the weapon upgrades. It stood in a front corner till 2026-11-24 (owner: "move the
 -- workbench"), then at the back fence between the treadmill and the cemetery; since the night of 2026-11-28 at the
 -- side fence under the house's corner (PlacementConfig.Workbench), its back to the fence and its front (its
 -- frame's -Z) to the farm.
 local bench=Instance.new('Model');bench.Name='Workbench';bench.Parent=garden
 local corner=at(PC.Workbench.X,PC.Workbench.Z)*CFrame.Angles(0,math.rad(PC.Workbench.Yaw),0)
 -- the approved model (WorkbenchModel) faces +Z: turned round so its front faces the path like the corner's -Z
 local art=require(S.WorkbenchModel).Build(bench,corner*CFrame.Angles(0,math.pi,0))
 for _,q in art:GetDescendants() do
  -- (the workbench's lantern shines on nothing since 2026-11-29 - owner: "take the light out of the house and from
  -- round it too. There are very many light elements"; the mutagen bottles lost theirs on 2026-11-15, performance)
 end
 local title=P.SignText(bench,corner*CFrame.new(0,6.6,1.35),Vector3.new(5,1.1,.1),'workbench',Color3.fromHex('FFE7A3'))
 title.Parent.PixelsPerStud=30;local st=Instance.new('UIStroke');st.Color=Color3.fromHex('2A1240');st.Thickness=2;st.Parent=title
 local benchZone=P.Part(bench,'WorkbenchZone',Vector3.one,corner*CFrame.new(0,.15,-3.8),Color3.fromHex('8CFF6A'))
 benchZone.Transparency,benchZone.CanCollide,benchZone.CanQuery,benchZone.CanTouch=1,false,false,false
 benchZone:SetAttribute('MenuZone','upgrades');benchZone:SetAttribute('Radius',3.4);benchZone:SetAttribute('Owner',-1)
 prop('MR_Cart',PC.Cart.X,PC.Cart.Z,.9,80)
 -- lamps on the fence: a glowing bulb on a dark post every so often, real light only by the gate (2026-11-15,
 -- performance); the others just glow
 local function lamp(x,z,light)
  local post=piece('LampPost',Vector3.new(.45,4.6,.45),at(x,z,LAWN_TOP+2.3),WOOD_DARK,Enum.Material.Wood)
  piece('LampCap',Vector3.new(1,.25,1),post.CFrame*CFrame.new(0,2.4,0),Color3.fromHex('2B2420'),Enum.Material.Metal)
  local bulb=WA.NightGlow(ball('LampBulb',Vector3.new(.75,.75,.75),post.CFrame*CFrame.new(0,2.05,0),Color3.fromHex('FFB45C')))
  if light then local l=Instance.new('PointLight');l.Color=Color3.fromHex('FFB45C');l.Range=13;l.Brightness=.6;l.Parent=bulb;WA.NightLight(l) end
 end
 -- (the two by the house - on the side fence at z 10 and on the back one at x 2 - went on 2026-11-29 with the house's
 -- own lights)
 for _,q in {{-8.6,-F-.6,true},{8.6,-F-.6,true},{F-.6,-F+.6},{-F+.6,-F+.6},{F-.6,-20},{F-.6,10},{-F+.6,-20},{-F+30,-F+.6},{F-30,-F+.6},{F-.6,F-.6}} do lamp(q[1],q[2],q[3]) end
 return garden,benchZone
end

local function buildPlot(w,i)
 local H=C.FarmHalf;local F=H-1
 local PC=require(S.Config.PlacementConfig)
 local base=farmFrame(i) -- (on the ring round the plaza: ZoneConfig.Farms)
 local m=Instance.new('Model');m.Name='Plot'..i;m.Parent=w
 local plot={Model=m,Base=base,Index=i};P.Plots[i]=plot
 local function at(x,z,y) return base*CFrame.new(x,y or LAWN_TOP,z) end
 local function deco(asset,x,z,scale) return Art.Spawn(asset,m,at(x,z),{scale=scale or 1}) end
 solid(m,'Lawn',Vector3.new(2*H,1,2*H),at(0,0,LAWN_TOP-.5))
 -- Cemetery (owner's picture, 2026-11-14: "a round yard, a continuation of the farm"): a circle with the crypt in its
 -- middle and the owner's graves all round. 2026-11-15 (owner: "you lost the purple ground and changed the fence
 -- against the farm's"): the ground is the old purple patch made round (ArtModels.Cemetery_Round,
 -- art/roblox-import-v1/tools/cemetery_round.py: W_Graveyard's tiles, rim stones and colours under the same tint) and
 -- the ring is the farm's own fence (fence() below, so FenceService dresses it with the upgrades too). The same day
 -- (owner: it stuck out beside the farm and took too much room; then "it goes out past the farm, the farm bulges") it
 -- moved over the farm's back-left corner (PlacementConfig.Cemetery): the farm's fence stops where it meets the ring
 -- and the ring's outer half is the farm's edge there. Its opening faces the farm centre; a hanging lantern either
 -- side of the opening and one outside behind it.
 -- 2026-11-24 (owner: "the crypt on the player's farm has stayed round. Adapt" - said while the island and the
 -- plaza were squares): a square yard in the farm's back-right corner. Its two outer sides are the farm's own
 -- fence; the two inner ones are fenced the same way, with the opening in the one that faces the heap and the path's
 -- end. The ground was plain slabs in two lilacs then; since 2026-11-27 (owner: "you changed the ground at the
 -- crypt - bring the previous ground back") it is the old purple patch again, laid out as a square
 -- (ArtModels.Cemetery_Square, art/roblox-import-v1/tools/cemetery_square.py: the same checker tiles, pale rim
 -- stones, bones and tufts under the same tint; the round one still lies under the locations' mini cemeteries).
 -- (A place without that model gets the round patch itself in the yard, the lawn showing in its corners.)
 local cb=PC.Cemetery
 local cc=at(cb.X,cb.Z)*CFrame.Angles(0,math.rad(cb.Yaw),0) -- the cemetery's frame: -Z to the opening
 local cemetery=Instance.new('Model');cemetery.Name='Cemetery';cemetery.Parent=m
 do
  local WA=require(S.WorldArt)
  local half=cb.Half
  -- (lifted a little: lying right on the lawn, its tiles are painted over by the lawn's texture from a distance)
  local TINT=Color3.fromRGB(173,145,204)
  local patch=true
  if Art.Has('Cemetery_Square') then
   -- made 44 studs across (the fence at 22 from its middle) with its entrance on its -X side
   local k=half/22
   Art.Spawn('Cemetery_Square',cemetery,cc*CFrame.new(0,.16,0)*CFrame.Angles(0,-math.pi/2,0),{scale=Vector3.new(k,1,k),tints={Main=TINT}})
  elseif Art.Has('Cemetery_Round') then
   -- made 24 studs round with its entrance on its -X side
   local k=half/24
   Art.Spawn('Cemetery_Round',cemetery,cc*CFrame.new(0,.16,0)*CFrame.Angles(0,-math.pi/2,0),{scale=Vector3.new(k,1,k),tints={Main=TINT}})
  else
   patch=false
  end
  -- a flat slab under the tiles for the placing ray (the patch takes no queries); seen only if the patch is missing
  local ground=P.Part(cemetery,'CemeteryGround',Vector3.new(half*2-.4,.2,half*2-.4),cc*CFrame.new(0,.1,0),Color3.fromRGB(84,61,127))
  ground.Material=Enum.Material.SmoothPlastic
  ground.CanCollide,ground.CanTouch,ground.CastShadow=false,false,false;ground.Transparency=patch and 1 or 0
  local function lantern(lx,lz,lit) -- in the yard's own frame; lit: carries a real light (one of the three, performance)
   local parts=Art.Spawn('MR_HangingLantern',cemetery,cc*CFrame.new(lx,0,lz),{scale=.8})
   for _,q in parts do if typeof(q)=='Instance' and q:IsA('BasePart') then q.CanCollide=false;q.CanQuery=false;q.CanTouch=false end end
   local main=parts and (parts.Main or parts.Bulb or select(2,next(parts)));if not main or not lit then return end
   local anchor=P.Part(cemetery,'LampLight',Vector3.one*.1,CFrame.new(main.Position+Vector3.new(0,2.4,0)),Color3.fromHex('CDEBFF'))
   anchor.Transparency=1;anchor.CanCollide=false;anchor.CanQuery=false;anchor.CanTouch=false;anchor.CastShadow=false
   local l=Instance.new('PointLight');l.Color=Color3.fromHex('CDEBFF');l.Range=10;l.Brightness=.55;l.Parent=anchor;WA.NightLight(l)
  end
  -- one either side of the opening, outside, and one at the yard's inner corner
  lantern(-cb.Gate/2-1.6,-half-1.6,true);lantern(cb.Gate/2+1.6,-half-1.6);lantern(half+1.6,-half-1.6)
 end
 -- The crypt (art/crypt-optimized-v1 as ArtModels.Crypt_V2, 2026-11-14) in the cemetery's middle, its steps (-Z) to
 -- the opening. One invisible block keeps players out of the vault; its steps stay walkable. The menu ring lies on
 -- the walk in front of the steps.
 do
  local pc=PC.Crypt;local s=pc.Scale
  local cryptCf=at(pc.X,pc.Z)*CFrame.Angles(0,math.rad(pc.Yaw),0)
  local crypt=Instance.new('Model');crypt.Name='Crypt';crypt.Parent=cemetery
  if Art.Has('Crypt_V2') then Art.Spawn('Crypt_V2',crypt,cryptCf,{scale=s}) end
  solid(crypt,'CryptBlock',Vector3.new(10.4*s,8*s,6.6*s),cryptCf*CFrame.new(0,4*s,1.25*s))
  local glow=P.Part(crypt,'CryptGlow',Vector3.one*.1,cryptCf*CFrame.new(0,3*s,-6*s),Color3.fromHex('CDB8FF'))
  glow.Transparency,glow.CanCollide,glow.CanQuery,glow.CanTouch,glow.CastShadow=1,false,false,false,false
  local l=Instance.new('PointLight');l.Color=Color3.fromHex('CDB8FF');l.Range=16;l.Brightness=.9;l.Parent=glow;require(S.WorldArt).NightLight(l)
  local zone=P.Part(crypt,'CryptZone',Vector3.one,at(pc.Menu.X,pc.Menu.Z,LAWN_TOP+.15),Color3.fromHex('8CFF6A'))
  zone.Transparency,zone.CanCollide,zone.CanQuery,zone.CanTouch=1,false,false,false
  zone:SetAttribute('MenuZone','crypt');zone:SetAttribute('Radius',4);zone:SetAttribute('Owner',-1)
  plot.Crypt={Model=crypt,Zone=zone,Door=cryptCf*CFrame.new(0,1.65,-5*s)}
 end
 -- Weathered rails and posts (owner, 2026-11-13: the farm looked "too childish" next to the ruins): the fence mesh is
 -- tinted old grey wood. FenceService adds the upgrade looks along the same lines (plot.FenceLines, farm-local).
 local FENCE_TINT=Color3.fromRGB(150,126,108)
 plot.FenceLines={}
 local function fence(a,b)
  local v=b-a;local length=v.Magnitude;local center=(a+b)/2
  if length<.5 then return end
  table.insert(plot.FenceLines,{a,b})
  local n=math.max(1,math.ceil(length/8))
  for j=1,n do local q=a:Lerp(b,(j-.5)/n);Art.Spawn('W_Fence',m,base*CFrame.lookAt(q+Vector3.new(0,LAWN_TOP,0),q+Vector3.new(v.Z,LAWN_TOP,-v.X)),{scale=Vector3.new(length/n/8,1,1),tints={Main=FENCE_TINT}}) end
  solid(m,'Fence',Vector3.new(.6,3,length),base*CFrame.lookAt(center+Vector3.new(0,LAWN_TOP+1.5,0),b+Vector3.new(0,LAWN_TOP+1.5,0)))
 end
 local function seg(x1,z1,x2,z2) fence(Vector3.new(x1,0,z1),Vector3.new(x2,0,z2)) end
 local HC=require(S.Config.HouseConfig)
 -- The house closes the back-right corner at 45 degrees: both fences stop where its back corners touch them
 local cut=(HC.Looks[1].W+2)/math.sqrt(2)
 seg(7,-F,F,-F);seg(F,-F,F,F);seg(F,F,-F+cut,F);seg(-F,F-cut,-F,-F);seg(-F,-F,-7,-F)
 -- the cemetery's two inner sides (2026-11-24): from the farm's side fence along the yard's front to its inner
 -- corner, on from there to the opening, and from the back fence down to the opening's other post
 -- (2026-11-28: the yard moved to the front corner on the house's side; the lines are counted from whichever corner
 -- it fills - sx, sz - and the opening is in the side that looks along x)
 local sx,sz=cb.X<0 and -1 or 1,cb.Z<0 and -1 or 1
 local cx,cz=cb.X-sx*cb.Half,cb.Z-sz*cb.Half
 seg(sx*F,cz,cx,cz);seg(cx,cz,cx,cb.Z-sz*cb.Gate/2);seg(cx,sz*F,cx,cb.Z+sz*cb.Gate/2)
 -- Each rail mesh includes its end post. Cap the open starts only.
 for _,q in {{7,-F},{-F,F-cut},{-7,-F},{sx*F,cz},{cx,sz*F}} do Art.Spawn('W_FencePost',m,at(q[1],q[2]),{tints={Main=FENCE_TINT}}) end
 -- Gate arch with the owner's name; its leaves are FenceService's (raiders break them at night)
 plot.Gate=P.Part(m,'Gate',Vector3.new(12,.1,5),at(0,-F+2,LAWN_TOP+.05),Color.Grass or Color3.fromHex('86CF4B'));plot.Gate.Transparency=1
 plot.Barrier=P.Part(m,'Barrier',Vector3.new(14,7,1),at(0,-F-1,3),Color.Pink);plot.Barrier.Material=Enum.Material.ForceField;plot.Barrier.Transparency=1;plot.Barrier.CanCollide=false
 plot.GateFrame=at(0,-F);plot.FenceF=F
 Art.Spawn('W_GateArch',m,at(0,-F),{scale=.85,tints={Main=Color3.fromRGB(128,98,90)}})
 plot.Label=signText(m,at(0,-F-.6,6.4),Vector3.new(8,1.5,.1),nil)
 plot.LabelBack=signText(m,at(0,-F+.6,6.4)*CFrame.Angles(0,math.pi,0),Vector3.new(8,1.5,.1),nil)
 plot.Label:SetAttribute('OwnerPlate',true);plot.LabelBack:SetAttribute('OwnerPlate',true)
 -- (No stepping stones since 2026-11-23 - owner: "remove the stone tile on the player's farm": a grass path runs
 -- between the beds, and the ground behind them is open.)
 local guideCemetery=P.Part(m,'GuideCemetery',Vector3.one,cc*CFrame.new(0,1.5,-14),Color.Panel);guideCemetery.Transparency=1;guideCemetery.CanCollide=false;guideCemetery.CanQuery=false
 plot.BenchZone=select(2,buildGarden(m,at,i,F))
 local first=PC.Soil[1] -- (the tutorial points at the inner end of the bed nearest the gate)
 local field=P.Part(m,'GuideField',Vector3.one,at(first.X-(first.X<0 and -1 or 1)*(first.W/2-8),first.Z,1),Color.Panel);field.Transparency=1;field.CanCollide=false;field.CanQuery=false
 local guard=P.Part(m,'GuideGuard',Vector3.one,at(PC.Guards[1].X,PC.Guards[1].Z,1),Color.Panel);guard.Transparency=1;guard.CanCollide=false;guard.CanQuery=false
 m:SetAttribute('BasePosition',base.Position);m:SetAttribute('BaseYaw',math.atan2(-base.LookVector.X,-base.LookVector.Z))
end

function P.Build()
	local old = workspace:FindFirstChild("DigAZombie")
	if old then
		old:Destroy()
	end
	Art.Preload()
	local w = Instance.new("Folder")
	w.Name = "DigAZombie"
	w.Parent = workspace
	P.World = w
	buildWorld(w)
	for i = 1, 6 do
		buildPlot(w, i)
		task.wait()
	end
	-- Everyone is teleported home on spawn; the pad itself and its force-field bubble should not show.
	local spawn = workspace:FindFirstChildWhichIsA("SpawnLocation")
	if spawn then
		spawn.Position = Vector3.new(0, 3, 30)
		spawn.Neutral = true
		spawn.Duration = 0
		spawn.Transparency = 1
		spawn.CanCollide = false
		spawn.CastShadow = false
		for _, child in ipairs(spawn:GetChildren()) do
			if child:IsA("Decal") then
				child:Destroy()
			end
		end
	end
end

function P.Assign(p)
	for _, plot in ipairs(P.Plots) do
		if not plot.Owner then
			plot.Owner = p
			P.Assigned[p] = plot
			plot.Model:SetAttribute("Owner", p.UserId)
			if plot.Crypt then plot.Crypt.Zone:SetAttribute("Owner", p.UserId) end
			if plot.BenchZone then plot.BenchZone:SetAttribute("Owner", p.UserId) end
			plot.Label:SetAttribute("OwnerName", p.DisplayName)
			plot.LabelBack:SetAttribute("OwnerName", p.DisplayName)
			return plot
		end
	end
end

function P.Release(p)
	local plot = P.Assigned[p]
	if plot then
		plot.Owner = nil
		plot.Model:SetAttribute("Owner", nil)
		if plot.Crypt then plot.Crypt.Zone:SetAttribute("Owner", -1) end
		if plot.BenchZone then plot.BenchZone:SetAttribute("Owner", -1) end
		plot.Label:SetAttribute("OwnerName", nil)
		plot.LabelBack:SetAttribute("OwnerName", nil)
		for _, x in ipairs(plot.Model:GetChildren()) do
			if x.Name == "Grave" or x.Name == "Zombie" or x.Name == "Slots" then
				x:Destroy()
			end
		end
	end
	P.Assigned[p] = nil
end

function P.Position(p, zone, slot)
	local q = P.Assigned[p]
	if not q then
		return CFrame.new()
	end
	local Place = require(S.PlacementRules)
	local PC = require(S.Config.PlacementConfig)
	local x, z = 0, 0
	if zone == "Field" or zone == "Graves" or zone == "Guards" then
		-- Free placement: the profile holds each spot; the old cell is only a fallback.
		local d = require(script.Parent.DataService).Profiles[p] or P.Guests[p]
		local spot
		for _, item in d and (zone == "Graves" and d.graves or d.zombies) or {} do
			if item.slot == slot and item.pos and (zone == "Graves" or item.zone == zone) then
				spot = item.pos
				break
			end
		end
		spot = spot or (zone=="Guards" and {x=PC.Guards[math.clamp(slot,1,#PC.Guards)].X,z=PC.Guards[math.clamp(slot,1,#PC.Guards)].Z}) or (zone=="Graves" and PC.GraveSpots[slot]) or Place.Legacy(zone, slot)
		x, z = spot.x, spot.z
	elseif zone == "Guards" then
		local post = PC.Guards[math.clamp(slot, 1, #PC.Guards)]
		x, z = post.X, post.Z
	else
		-- Crypt zombies are invisible stand-ins inside the crypt building.
		x, z = PC.Crypt.X, PC.Crypt.Z
	end
	-- (monsters stand on the raised beds: PlacementConfig.SoilHeight)
	return q.Base * CFrame.new(x, .6 + ((zone == "Field" or zone == "Guards") and PC.SoilHeight or 0), z)
end

function P.Near(p, position, distance)
	local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	return r and (r.Position - position).Magnitude <= distance
end

function P.Inside(p, plot)
	local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	if not r then
		return false
	end
	local v = plot.Base:PointToObjectSpace(r.Position)
	if math.abs(v.X) <= C.FarmHalf + 1 and v.Z >= -C.FarmHalf - 1 and v.Z <= C.FarmHalf + 1 then
		return true
	end
	return false -- (the cemetery stuck out past the fence till 2026-11-23 and was counted too; it lies inside now)
end

-- Players arrive on the path in front of their gate (owner, 2026-11-12), facing the arch and the farm behind it.
function P.Home(p)
	local q = P.Assigned[p]
	if q and p.Character then
		local spot = q.Base * CFrame.new(0, 5, -(C.FarmHalf + 8)) * CFrame.Angles(0, math.pi, 0)
		-- with streaming on, the farm may not be on the client yet (coming home from far down the road): load it first
		if typeof(p) == "Instance" then
			pcall(p.RequestStreamAroundAsync, p, spot.Position, 4)
		end
		if not p.Character then
			return
		end
		p.Character:PivotTo(spot)
		if typeof(p) == "Instance" then
			p:SetAttribute("InHouse", false)
		end
	end
end

-- Set only by the server, when a player goes through their own door.
function P.InHouse(p)
	local plot=P.Assigned[p];local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
 if not plot or not root then return false end
 local v=plot.Base:PointToObjectSpace(root.Position)
 local hc=require(S.Config.HouseConfig);local scale=hc.Scale
 local hv=(CFrame.new(hc.RoomX,0,hc.RoomZ)*CFrame.Angles(0,math.rad(hc.RoomYaw or 0),0)):PointToObjectSpace(v)
 -- (the room is the house's main block, off the footprint's middle since the house became a model: HouseConfig)
 return math.abs(hv.X-(hc.RoomOffX or 0))<hc.RoomWidth*scale/2 and math.abs(hv.Z-(hc.RoomOffZ or 0))<hc.RoomDepth*scale/2 and v.Y>hc.RoomY and v.Y<hc.RoomY+hc.Looks[plot.Look or 1].Tall*scale
end

return P
