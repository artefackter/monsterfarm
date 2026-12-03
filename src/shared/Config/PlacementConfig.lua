-- Farm layout, farm-local studs (-z toward the gate and the plaza). The farm is 100 x 100 (ZoneConfig.FarmHalf 50;
-- 96 x 96 until 2026-11-15, 84 x 84 until 2026-11-13). The house across the back-right corner (-x, +z) with its door to
-- the farm centre, the round cemetery over the back-left one (+x, +z), zombie pen front-right (-x), treadmill front-left,
-- free yard between the house and the cemetery for guards. Graves and pen zombies have no count limit.
--
-- The cemetery (owner, 2026-11-15: it stuck out beside the farm and took too much room; a red circle on a screenshot
-- put it over the back-left corner, "the cemetery goes out past the farm and the farm bulges"): a circle 16 studs in
-- from the +x fence and 11 in from the back one, so it sticks out past both. The farm's fence stops where it meets
-- the circle (BackCut on the back fence, SideCut on the +x one) and the cemetery's own fence carries on round the
-- outside: the farm bulges there. Its opening faces the farm centre (its frame's -Z), the crypt in its middle with the
-- steps to the opening. Graves may stand anywhere inside its fence but on the crypt (Crypt.Keep) and the walk up to
-- the steps (Walk); monsters never stand in it (PlacementRules.InYard).
-- 2026-11-23 (owner, with a picture of a fenced plot of soil beds either side of a grass path: "garden beds must
-- appear on the players' farms, the farms must become bigger, remove the stone tile"): the farm is 144 x 144
-- (FarmHalf 72) and laid out anew. From the gate a grass path runs up the middle; either side of it lie four soil
-- beds (Soil) - monsters stand on the beds and nowhere else. Behind the beds: the house across the back-left
-- corner, the round cemetery inside the back-right one (it no longer sticks out past the fence), and between them
-- the zombucks heap and the treadmill. The workbench and the scarecrow keep the front corners.
-- 2026-11-24 (owner: "the crypt on the player's farm has stayed round. Adapt"): the cemetery is a square yard,
-- Half from its middle to each side, filling the back-right corner - its two outer sides are the farm's fence, the
-- opening is in the side that faces the heap (Yaw 90: its frame's -Z is the farm's -X). The same day ("move the
-- workbench" - it stood in a front corner, wedged between a bed and the fence, behind whatever grew on that bed):
-- the workbench stands at the back fence, between the treadmill and the cemetery, facing the farm; the cart is on
-- the treadmill's other side.
-- 2026-11-27 (owner: "reduce the number of beds by one"): three beds either side of the path, not four - the row
-- nearest the house and the cemetery is gone, and the ground in front of them is open.
-- The same evening (owner: "the centre does have to be made smaller", which six farms of 144 do not allow): the farm
-- is 120 x 120 (FarmHalf 60). The same things in the same places, closer together: beds 44 by 15, the cemetery a
-- yard of 40, the house in its corner, between them the heap with the treadmill and the workbench behind it at the
-- back fence.
-- 2026-11-28, night (owner, with a picture of a farm seen from above its gate: "can you change where things stand
-- on the farm like this?"): one column of four beds down the left half (+x), 52 by 19 - the same soil as the six of
-- 44 by 15; the right half (-x) from the back to the gate: the house in its corner as before, the workbench at the
-- side fence under the house's corner, the treadmill lying across (its console to the fence), and the cemetery in the
-- front corner by the gate. The heap, the cart, the scarecrow and the boards of the house stay where they were.
-- The cemetery is the same yard turned half round about the farm's middle: its two outer sides are the farm's side
-- and front fences, its opening looks at the farm's middle (Yaw -90: its frame's -Z is the farm's +X). (In the
-- picture the crypt's door looked at the side fence; the yard is turned so that one can walk in.)
local F=require(script.Parent.ZoneConfig).FarmHalf-1 -- the farm's fence lines
local Cemetery={X=-(F-20),Z=-(F-20),Half=20,Wall=1.6,Gate=12,Yaw=-90}
local function spot(lx,lz) -- the cemetery's own frame -> farm-local
 local a=math.rad(Cemetery.Yaw);return Cemetery.X+lx*math.cos(a)+lz*math.sin(a),Cemetery.Z-lx*math.sin(a)+lz*math.cos(a)
end
local function turned(lx,lz,halfX,halfZ) local x,z=spot(lx,lz);return {X=x,Z=z,Yaw=Cemetery.Yaw,HalfX=halfX,HalfZ=halfZ} end
local cryptX,cryptZ=spot(0,3)
local menuX,menuZ=spot(0,-9)
-- the old default spots, a ring round the crypt clear of the walk (used when a profile has graves with no spot yet)
local graveSpots={}
for _,deg in {0,30,-30,60,-60,90,-90,120,-120,150,-150} do
 local x,z=spot(14.5*math.sin(math.rad(deg)),14.5*math.cos(math.rad(deg)));table.insert(graveSpots,{x=x,z=z})
end
-- The soil beds: one column of four since the night of 2026-11-28 (two columns of three before, of four until
-- 2026-11-27), W wide (along x) and D deep, their middles at X and Z; the first is the one nearest the gate.
-- 2026-11-29 (owner: "let us make the beds on the players' farms bigger. They must be bigger"): 54 by 23, a quarter
-- more soil than 52 by 19. Each bed keeps its edge on the gate's side and grows 4 towards the back fence and 2
-- towards the farm's middle: it covers the ground of the old one, so whatever stood on a bed still stands on it and
-- nothing is moved; the lawn between two beds is 3 wide, not 7. (Tried first: grown both ways and to the gate's
-- middle line - the first bed then lay under the open gate leaf.) More than this needs room that is taken: the
-- way in from the gate, the heap, the fence.
local soil={}
for _,z in {-37,-11,15,41} do table.insert(soil,{X=29,Z=z,W=54,D=23}) end
return {
 Snap=.5,GraveRadius=2.2,ZombieRadius=1.7,Overlap=.9,PlaceDistance=64,
 -- Where the server puts a monster by itself (PlacementRules.FindFree). Every bed has seats: Rows rows of them along
 -- it, about Seat studs apart, Inset in from its ends. A monster takes the seat furthest from everything already
 -- standing, so the beds fill evenly (owner, 2026-11-23: "the monsters put on the beds are spread unevenly, close
 -- to the centre" - they were packed outward from Middle). The first one takes the seat nearest Middle.
 Auto={Seat=6,Rows=2,Inset=4,Middle={X=4,Z=-26}},
 Yard={MinX=-F+1,MaxX=F-1,MinZ=-F+1,MaxZ=F-1},
 Soil=soil,SoilEdge=1.5, -- (a monster the server places keeps that far inside its bed, or its own size if smaller)
 -- The beds are raised SoilHeight above the lawn and can be walked on. (Laid a hand above the grass they vanished
 -- from any distance: the lawn's texture is drawn over what lies that close to it.) Monsters stand that much higher.
 SoilHeight=.6,
 Path={HalfWidth=7,To=4}, -- the grass path from the gate up the middle, to the open ground behind the beds
 Cemetery=Cemetery,
 -- The crypt (art/crypt-optimized-v1, 2026-11-14) 3 studs behind the cemetery's middle; Keep is the ground it covers
 -- (turned with it), Menu the spot in front of its steps that opens the crypt menu.
 Crypt={X=cryptX,Z=cryptZ,Yaw=Cemetery.Yaw,Scale=1.4,Keep=turned(0,1.4,8.6,9),Menu={X=menuX,Z=menuZ}},
 Walk=turned(0,-14.1,3,6.5),
 Workbench={X=-32.4,Z=15.5,Yaw=-45},Scarecrow={X=F-3.5,Z=-F+3.5},Cart={X=-19,Z=F-3}, -- (the cart: 9 along since the house grew wider, 2026-11-29)
 -- (the workbench, 2026-11-29 - owner, with a picture of his character standing before the house's terrace: "move the
 -- workbench to where the player stands": before the terrace, right of the prestige board as one comes up, its back
 -- to the house and its front the way the door looks - in the house's frame, HouseConfig, -12 along its width and
 -- 12.8 before its middle. It stood at the side fence under the house's corner, X -F+4.5, Z 10, its back to the fence.)
 Bank={X=-3,Z=27}, -- where income piles up until the owner collects it
 GraveSpots=graveSpots,
 LegacyField={X=-13,Z=-46,Columns=5,DX=-5,DZ=5},
 -- The house across the back-left corner (HouseConfig): one turned block covering walls, porch and bushes.
 -- (2026-11-29: the house is 42.6 wide and stands 3.73 further out of the corner - HouseConfig)
 Rotated={{X=-F+27.77,Z=F-27.77,Yaw=-45,HalfX=23.8,HalfZ=17}},
 Guards={{X=8,Z=-44},{X=8,Z=-34},{X=8,Z=-18},{X=8,Z=-8}}, -- on the inner ends of the two beds nearest the gate
}
