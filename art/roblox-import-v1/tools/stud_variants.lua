-- stud_variants.lua: run in Studio in Edit mode (the command bar, or Studio's MCP execute_luau in the Edit model).
-- Puts the game's stud ("lego") material into the place: one MaterialVariant of studs for every solid material,
-- each standing in for its base material, and StudsPlain - a variant without studs, asked for by name by the parts
-- that carry the checker texture instead. A game script cannot do this itself - writing MaterialVariant.BaseMaterial
-- needs Studio's rights - so the variants live in the place file (MaterialService), as the art models do.
-- The maps are drawn by stud_material.py; the names and ids are the same as in src/shared/StudStyle.lua.
local MaterialService = game:GetService("MaterialService")
local COLOR, PLAIN, ROUGH = "rbxassetid://137129053173022", "rbxassetid://107106456860039", "rbxassetid://110277077103592"
local SOLID = { "SmoothPlastic", "Metal", "Wood", "WoodPlanks", "Slate", "Cobblestone", "Concrete", "Sand", "Fabric", "Brick",
	"Granite", "Marble", "Pebble", "Grass", "DiamondPlate", "CorrodedMetal", "Foil", "Ice" }
local function variant(id, base, color, perTile)
	local v = MaterialService:FindFirstChild(id) or Instance.new("MaterialVariant")
	v.Name, v.BaseMaterial, v.StudsPerTile = id, base, perTile
	v.ColorMap, v.NormalMap, v.RoughnessMap = color, "", ROUGH
	v.Parent = MaterialService
end
local made = 0
for _, name in SOLID do
	local id = "Studs" .. (name == "SmoothPlastic" and "" or name)
	variant(id, Enum.Material[name], COLOR, 2)
	MaterialService:SetBaseMaterialOverride(Enum.Material[name], id)
	made += 1
end
variant("StudsPlain", Enum.Material.SmoothPlastic, PLAIN, 2)
return "stud variants in the place: " .. made .. " and StudsPlain"
