-- The player's house, as in Clash of Clans: its level sets how far everything else on the farm can be upgraded.
-- Building takes real time and carries on while the player is away.
-- Field: how many monsters may stand out on the farm (owner, 2026-11-12: "limit the monsters you can place, the
-- house upgrade raises it"). Crypt and Guards keep their own upgrades up to these caps; graves are unlimited.
return {
 Levels={
  -- (Field, 2026-11-29 - owner: "the number of monsters possible on the farm must be cut, there are many now. 28.
  -- Cut the multiplier": 5, 6, 8, 10, 12, 14, 16; it was 8, 11, 14, 17, 20, 24, 28. A farm that holds more keeps its
  -- best earners out and the rest go to the crypt - HouseRules.Migrate. Each monster earns more: ZombieConfig.)
  {Look=1,Limits={Field=5,Graves=5,Guards=2,Crypt=30}},
  {Look=2,Price=5000,Seconds=60,Limits={Field=6,Graves=7,Guards=3,Crypt=40}},
  {Look=3,Price=50000,Seconds=300,Limits={Field=8,Graves=9,Guards=3,Crypt=50}},
  {Look=4,Price=500000,Seconds=1200,Limits={Field=10,Graves=11,Guards=4,Crypt=60}},
  {Look=5,Price=5000000,Seconds=3600,Limits={Field=12,Graves=12,Guards=4,Crypt=60}},
  {Look=6,Price=25000000,Seconds=7200,Limits={Field=14,Graves=12,Guards=4,Crypt=60}},
  {Look=7,Price=100000000,Seconds=14400,Limits={Field=16,Graves=12,Guards=4,Crypt=60}},
 },
 Zones={"Guards"}, -- the upgradeable zones the house caps; Field is the house's own limit (HouseRules.FieldCap). The crypt
 -- has no limit since 2026-11-14 (ZombieService.Slot), so its upgrade left the house menu.
 -- A monster base after the owner's reference (2026-11-12): graphite walls, cream corner pillars, a glass storefront.
 -- Each level adds to it: awning and neon, a showroom floor with your best monsters, a rooftop billboard with your
 -- name, gold and a beacon, a third floor, a crown. Tall bounds the room for "is the player inside".
 Looks={
  -- (W: 32 until 2026-11-29 - the house was made wider, Art.Wide below; the fence stops by it, PlotService)
  {W=42.6,D=27,Wall=12,Floors=1,FloorHeight=10,Tall=17},
  {W=42.6,D=27,Wall=12,Floors=1,FloorHeight=10,Tall=17,Awning=true,Neon=true,Planters=true},
  {W=42.6,D=27,Wall=12,Floors=2,FloorHeight=10,Tall=27,Awning=true,Neon=true,Planters=true},
  {W=42.6,D=27,Wall=12,Floors=2,FloorHeight=10,Tall=27,Awning=true,Neon=true,Planters=true,Billboard=true},
  {W=42.6,D=27,Wall=12,Floors=2,FloorHeight=10,Tall=27,Awning=true,Neon=true,Planters=true,Billboard=true,Gold=true,Beacon=true},
  {W=42.6,D=27,Wall=12,Floors=3,FloorHeight=10,Tall=37,Awning=true,Neon=true,Planters=true,Billboard=true,Gold=true,Beacon=true},
  {W=42.6,D=27,Wall=12,Floors=3,FloorHeight=10,Tall=37,Awning=true,Neon=true,Planters=true,Billboard=true,Gold=true,Beacon=true,Crown=true},
 },
 Spot={X=11,Z=14},Depth=17,Width=20, -- where it stands on the plot; the door looks at the farm's central path
 -- The house stands across the back-right corner at 45 degrees: its back corners touch both fences, so it
 -- closes the corner like a piece of the fence, and its door looks at the farm centre.
 -- 2026-11-29 (owner: "I have added new assets for the players' house to the folder. Update the house"): the house
 -- is one of seven models now (art/research-house-levels-optimized-v1 - "the farm house's upgrades": the first
 -- house with an open terrace; a glass laboratory with a podium; a gallery of three showcases over the door; the
 -- owner's name on the roof; a beacon and a gold cornice; a second gallery on a third floor; a gold crown), the
 -- same seven steps the house built of parts had, on the same 32 x 27 footprint with the door the same way. They
 -- lie ready in the place (ServerStorage.HouseModels - HouseService tells how they were prepared); without them
 -- the house of parts is built as before. Art: the model's name by level; Ground: where its foot stands (the
 -- lawn); Floor: its floor above its foot; the room one walks into is its main block - RoomOffX, RoomOffZ from
 -- the footprint's middle (the laboratory beside it is glass and shut), RoomWidth by RoomDepth.
 -- 2026-11-29, later (owner: "can you make the house itself wider, and put the two boards - prestige and the house's
 -- upgrade - left and right of the entrance?"): the model is drawn Wide times as wide (HouseService: every part
 -- moved and grown along the house's width; the round things of Rigid only moved), 42.6 by 27 - the door's wall has
 -- room for a board either side now (InterfaceConfig.Boards), and the name plaque goes PlaqueLift up the wall, over
 -- the board on its side. A wider house across the corner stands further out of it: RoomX, RoomZ moved 3.73 in, so
 -- its back corners touch the fences as before; the room (RoomWidth, RoomOffX) is wider by the same Wide.
 -- The same day ("there is only one floor in the house and nothing else"): stairs and the floors upstairs are back
 -- (HouseService).
 Art={Store="HouseModels",Name="Farmhouse_L%02d",Ground=-.5,Floor=1.4,Wide=1.33,PlaqueLift=3.3,Rigid={Beacon=true,PorchLight=true,SampleFlask=true,SpecimenPlinth=true}},
 Scale=1,FloorY=.7,RoomX=-33,RoomY=-.5,RoomZ=33,RoomYaw=-45,RoomWidth=26.9,RoomDepth=23,RoomOffX=6.92,RoomOffZ=1.3,RoomHeight=38, -- the room is directly under the plot, so it still counts as being on the farm
}
