-- Visual-only garden surfaces; gameplay colliders and placement bounds stay in PlotService.
local Garden = {}
-- The ground is lego (owner, 2026-11-27, with a picture of a bright green studded baseplate: "I want the ground as in
-- the reference; the open kits have it already; it must be lego ground"): a plain green part under the stud tile of
-- the UI kit (kits/, UI by UIverse - UIKit.STUDS), four studs to a tile, a stud a stud. Until then it was a painted
-- grass texture (rbxassetid://132213762657371).
Garden.StudImage = "rbxassetid://6927295847"
-- (106, 222, 92 since the evening of 2026-11-28: the ground of the map the owner imported as the look he wants -
-- StudStyle; it was 70, 205, 58)
Garden.Green = Color3.fromRGB(106, 222, 92)
function Garden.ApplyGrass(part)
 part.Color = Garden.Green
 -- (since 2026-11-28 the studs are the material's, on everything: StudStyle. The tile is laid only without it.)
 if require(script.Parent.StudStyle).On then return part end
 local texture = Instance.new("Texture")
 texture.Name = "GardenLawnTexture"
 texture.Texture = Garden.StudImage
 -- Cylinders use their local X axis; PlotService turns +X upward.
 texture.Face = Enum.NormalId.Right
 texture.StudsPerTileU, texture.StudsPerTileV = 4, 4
 texture.Transparency = .35
 texture.Parent = part
 return part
end
function Garden.Lawn(parent, radius, top)
 local part = Instance.new("Part")
 part.Name = "GardenGrassSurface"
 part.Shape = Enum.PartType.Cylinder
 part.Size = Vector3.new(.04, radius*2, radius*2)
 part.CFrame = CFrame.new(0,top-.02,0)*CFrame.Angles(0,0,math.pi/2)
 part.Anchored = true
 part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false,false,false,false
 part.Material = Enum.Material.SmoothPlastic
 Garden.ApplyGrass(part)
 part.Parent = parent
 return part
end
function Garden.Promenade(Art, parent, top)
 for row=0,3 do
  local radius=26.45+row*4.1
  local count=math.ceil(2*math.pi*radius/4)
  local width=2*math.pi*radius/count*.98
  for i=0,count-1 do
   local angle=(i+row*.5)*2*math.pi/count
   local pos=Vector3.new(math.sin(angle)*radius,top+.05,math.cos(angle)*radius)
   local parts=Art.Spawn("ENV_Tile"..(1+(i+row)%3),parent,CFrame.lookAt(pos,Vector3.new(0,pos.Y,0)),{
    scale=Vector3.new(width/3.8,.55,4/3.8),prefix="Promenade_"})
   for _,part in parts do part.CastShadow=false end
  end
 end
end
return Garden
