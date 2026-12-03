-- How the world is "lego" (the owner's word).
--
-- Third look, the evening of 2026-11-28. The owner, with pictures of another of his places and then that place's
-- map imported into this one (the model UnGroup): "honestly, the lego wrapping makes the eyes ripple; look at the
-- picture again, it is a little different there ... attached what colour I want the walls, the gate, how the
-- decorations should look ... I have imported it into the place, those components are already there."
-- What that map does, and what this module now does after it: ONLY THE GROUND AND THE WALLS carry studs - one dark,
-- mostly clear texture (a soft checker of two shades with small studs in it) laid over the part's own colour - and
-- everything that stands on the ground is plain smooth plastic: blocks, no studs. The numbers are that map's own:
-- ground - the texture 8 studs to a tile, 82% clear; a wall - 16 to a tile on its sides, 75% clear, with a green
-- slab along its top, 8 to a tile, 80% clear.
--
-- Before it, the same day: a MaterialVariant of studs standing in for every solid material (Studs.Everything).
-- Round, lit studs with a normal map first - they shimmered, and with a colour map that had alpha the whole world
-- came out WHITE at graphics levels of 5 and below; then flat pale studs. Those variants are still in the place
-- (MaterialService: Studs, Studs<Material>, StudsCheck - art/roblox-import-v1/tools/stud_variants.lua; a game script
-- cannot make one, writing MaterialVariant.BaseMaterial needs Studio's rights). Studs.Everything = true puts the
-- flat studs back on every solid thing; the ground and walls keep the texture either way.
--
-- Fourth look, the same evening. The owner, with close pictures of that other game RUNNING: "we have lost the lego
-- effect on the tiles ... look how the mobs and everything round them look. This we have lost, and it is very, very
-- much needed." The imported map's texture turned out to be a plain grid in a checker - no studs in it; the running
-- game has studs on the ground, the walls and the mobs: a rounded square with a dark outline, flat. So:
--  * EVERYTHING solid carries studs again (Studs.Everything): the stud MaterialVariant, redrawn in that style - a
--    grey colour map without alpha, white but for the studs' dark outlines, which the engine multiplies by the
--    part's colour on every graphics level. Meshes take it too: mobs, pets, guns, houses.
--  * The ground and the walls carry the same studs on the checker as a texture of our own drawing (black with
--    alpha), in place of the imported grid - a texture, because its tile can be cut to fit a stretch of the round
--    wall. Under it such a part has the plain variant (StudsPlain), or it would show two sets of studs.
--  * The money heap has none (owner, that day: "there must be no lego effect on the money heap"): its parts are
--    Plastic, the one material nothing stands in for.
--
-- Fifth, 2026-11-28 night. Owner: "take the lego effect off everything except the surfaces (the floor, the beds, the
-- roads and so on)". So the stud material stands in for nothing again (Studs.Everything = false): monsters, pets,
-- guns, houses, stalls, fences, trees and statues are smooth plastic. Studs stay on what you walk on and on the
-- walls round it: the parts under the checker texture (LOOK) as before, and the other surfaces - beds, paths and
-- roads, house and stall floors, the plaza's kerb and ring, the arenas' rims - ask for the stud variant by name
-- (SURFACE). A farm cemetery's floor is a painted model: it takes the checker texture on its top.
--
-- Sixth and last, 2026-11-28 night. Owner: "all in all, take this lego effect out completely, we did not manage to
-- make it. Let there be none of these lego bumps then." NO STUDS ANYWHERE NOW. The ground and the walls are back to
-- what the owner had agreed that afternoon as matching his imported map ("yes, it matches"): that map's own texture -
-- a soft checker with a fine grid, no studs in it - with that map's numbers; everything else is smooth plastic. The
-- stud variants stay in the place unused, and nothing here asks for them.
local MaterialService = game:GetService("MaterialService")
local Players = game:GetService("Players")

local Studs = {}
Studs.On = true          -- the texture on the ground and the walls (false: nothing is touched here)
Studs.Everything = false -- the stud material on every solid thing (it was, for some hours of 2026-11-28)
Studs.Plain = "StudsPlain" -- the variant without studs, for the parts under the checker texture
Studs.Name = "Studs"
Studs.Texture = "rbxassetid://6372755229" -- the imported map's own checker grid (our studs-on-a-checker drawing was 89813529946742)
Studs.Ground = Color3.fromRGB(106, 222, 92)  -- that map's ground, 6ADE5C
Studs.Wall = Color3.fromRGB(150, 92, 52)     -- and its walls, 965C34

local N = Enum.NormalId
local SIDES = { N.Left, N.Right, N.Front, N.Back }
-- which parts carry the texture, by name: the faces, studs to a tile, how clear
local LOOK = {
	GardenGrassSurface = { { N.Right }, 8, 0.82 }, -- (a cylinder lying on its side: +X is its top)
	HubLawn = { { N.Right }, 8, 0.82 },
	PlazaFloor = { { N.Right }, 8, 0.82 },
	Lawn = { { N.Top }, 8, 0.82 },
	RoadFloor = { { N.Top }, 8, 0.82 },
	RoadApron = { { N.Top }, 8, 0.82 },
	BoundaryWall = { SIDES, 16, 0.75 },
	BoundaryTop = { { N.Top, N.Left, N.Right, N.Front, N.Back }, 8, 0.8 },
	-- The ruins, the boss arenas and the Blood Moon's bridge and arena (owner, 2026-11-28: "bring the bridge and the
	-- ruins' walls and the boss arenas to the same look"): as that map's own zones are - each in its own colours,
	-- the same texture on the floor and on the walls, a slab along a wall's top.
	RoadWall = { SIDES, 16, 0.75 },
	RoadEndWall = { SIDES, 16, 0.75 },
	RoadWallTop = { { N.Top, N.Left, N.Right, N.Front, N.Back }, 8, 0.8 },
	Stand = { { N.Left, N.Right }, 16, 0.75 }, -- (an arena's ring of stands is its wall)
	ArenaSand = { { N.Right }, 8, 0.82 },
	ArenaSandInner = { { N.Right }, 8, 0.82 },
	BloodSand = { { N.Right }, 8, 0.82 },
	BloodSandInner = { { N.Right }, 8, 0.82 },
	BloodBridge = { { N.Top }, 8, 0.82 },
}
-- the surfaces that are not under the checker: they carry the stud variant itself
local SURFACE = { Soil = true, SoilBorder = true, Floor = true, FloorSlab = true, HubPath = true, HubPathEdge = true, Path = true,
	PathEdge = true, Tile = true, PlazaKerb = true, PlazaRing = true, Threshold = true, ThresholdKerb = true, ArenaRim = true,
	ArenaLine = true, BloodRim = true, BloodLine = true, PocketFloor = true }
-- (the flat one of a cemetery's models: its crypt and lamps are called Main too)
local function cemeteryFloor(part)
	return part.Name == "Main" and part.Parent ~= nil and part.Parent.Name == "Cemetery" and part.Size.Y <= 2.2 and math.min(part.Size.X, part.Size.Z) >= 14
end
-- walls made of stretches end to end: along a stretch the tile is cut to fit it a whole number of times, so the
-- checker runs on across the joins as on one long wall
local FIT = { BoundaryWall = true, RoadWall = true, Stand = true }
-- the engine's own rough stone and sand have no place in this look: such parts of the world are smooth plastic
local M = Enum.Material
local ROUGH = { [M.Slate] = true, [M.Cobblestone] = true, [M.Concrete] = true, [M.Sand] = true, [M.Brick] = true, [M.Granite] = true,
	[M.Pebble] = true, [M.Marble] = true }
local SOLID = { "SmoothPlastic", "Metal", "Wood", "WoodPlanks", "Slate", "Cobblestone", "Concrete", "Sand", "Fabric", "Brick",
	"Granite", "Marble", "Pebble", "Grass", "DiamondPlate", "CorrodedMetal", "Foil", "Ice" }

-- The server, once, before the world is built: with Studs.Everything each solid material is drawn as its stud
-- variant; without it, as itself (the place may have been saved with the stand-ins on).
function Studs.Install()
	local every = Studs.On and Studs.Everything
	local missing = 0
	for _, name in SOLID do
		local base = Enum.Material[name]
		local id = Studs.Name .. (name == "SmoothPlastic" and "" or name)
		if every and not MaterialService:FindFirstChild(id) then missing += 1 end
		local ok, why = pcall(function() MaterialService:SetBaseMaterialOverride(base, every and id or "") end)
		if not ok then warn("StudStyle: " .. name .. ": " .. tostring(why)) end
	end
	if missing > 0 then warn("StudStyle: " .. missing .. " stud variants are not in this place - run art/roblox-import-v1/tools/stud_variants.lua in Studio") end
end

-- a player's own body and what they wear (a tool in the hands is a thing of the world)
local function worn(part)
	local a = part.Parent
	while a and a ~= workspace do
		if a:IsA("Accoutrement") then return true end
		if a:IsA("Model") and Players:GetPlayerFromCharacter(a) then return part.Parent == a end
		a = a.Parent
	end
	return false
end
local function turn(part)
	local look = LOOK[part.Name]
	if look and part.Transparency < 1 and not part:FindFirstChild("StudChecker") then
		part.Material = Enum.Material.SmoothPlastic
		part.MaterialVariant = ""
		for _, face in look[1] do
			local t = Instance.new("Texture")
			t.Name = "StudChecker"
			t.Texture, t.Face, t.Color3 = Studs.Texture, face, Color3.new(0, 0, 0)
			t.StudsPerTileU, t.StudsPerTileV, t.Transparency = look[2], look[2], look[3]
			if FIT[part.Name] and (face == N.Left or face == N.Right) then
				t.StudsPerTileU = part.Size.Z / math.max(1, math.round(part.Size.Z / look[2]))
			end
			t.Parent = part
		end
	elseif (part.Material == Enum.Material.Plastic or ROUGH[part.Material]) and not part:IsA("Terrain") and not worn(part) then
		-- (Plastic is what a part is made of when nobody says, and it has a grain: the world is smooth)
		part.Material = Enum.Material.SmoothPlastic
	end
end

-- The server watches what it builds; a client, what it draws itself. (A tick later: a part is often put in its
-- place first and given its look after.)
function Studs.Watch(root)
	if not Studs.On then return end
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then turn(d) end
	end
	root.DescendantAdded:Connect(function(d)
		if d:IsA("BasePart") and (d.Material ~= Enum.Material.SmoothPlastic or LOOK[d.Name]) then task.defer(turn, d) end
	end)
end

return Studs
