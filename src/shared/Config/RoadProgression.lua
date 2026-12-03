-- Points shown on signs; actual movement derives from RoadRules.Speed.
-- Mutants of a location run exactly as fast as a runner with that location's recommended speed (900, 10K, 40K,
-- 170K, 700K, 2.5M): the lower threshold. Slower than that, they catch you; carrying a grave, you need more (owner, 2026-11-09).
-- Locations v4 (owner, 2026-11-12): every location ends in an amphitheatre, the arena of its own boss, and spawns
-- only its own two kinds of monsters (RoadMonsterRules.Districts). The first locations are longer so the regular
-- stretch before the arena keeps its length.
-- Three boss arenas a location since 2026-11-17 (owner: "three bosses a location, not one"; "three arenas a
-- location; lengthen the short locations"): the road grew from 3900 to 5500 studs (the locations were 420, 440, 520,
-- 600, 820 and 1100 long), and every location has three pockets beside it - P.Arenas, below.
-- Twelve locations since 2026-11-18 (owner: "new location concepts - not a replacement, a continuation; twelve in
-- all"): six more after the cave, 1200 studs each (the last 1300), the road 12800 long.
local P={Length=12800,EnemySpeedRatio=1,ArenaRadius=62,ArenaExit=18,Districts={
-- The owner's order since 2026-11-15 (road reskin, art/road-reskin-screenshot-concepts-v5): dark forest, backrooms,
-- abandoned city, abandoned village, Parasitown, abandoned cave (the blood mine). Lengths and speeds stay by place.
{Id="DarkForest",From=0,To=780,RecommendedSpeed=900},
{Id="Backrooms",From=780,To=1580,RecommendedSpeed=10000},
{Id="City",From=1580,To=2440,RecommendedSpeed=40000},
{Id="Village",From=2440,To=3340,RecommendedSpeed=170000},
{Id="Parasitown",From=3340,To=4340,RecommendedSpeed=700000},
{Id="Cave",From=4340,To=5500,RecommendedSpeed=2500000},
-- (speeds doubling, 5M to 160M - 118 to 156 studs a second: the best treadmill, 24000 points a second, trains the
-- twelfth in under two hours; at 600M, the first draft, it took seven)
{Id="Prison",From=5500,To=6700,RecommendedSpeed=5000000},
{Id="Mall",From=6700,To=7900,RecommendedSpeed=10000000},
{Id="Pizzeria",From=7900,To=9100,RecommendedSpeed=20000000},
{Id="Zoo",From=9100,To=10300,RecommendedSpeed=40000000},
{Id="Rift",From=10300,To=11500,RecommendedSpeed=80000000},
{Id="Space",From=11500,To=12800,RecommendedSpeed=160000000},
}}
-- The old amphitheatre marks across the road (the boss arena until 2026-11-13; now a pocket beside it, below). The
-- regular stretch of graves and monsters still ends before ArenaFrom.
for _,d in P.Districts do
 d.Arena=d.To-P.ArenaExit-P.ArenaRadius -- centre, in studs along the road
 d.ArenaFrom=d.Arena-P.ArenaRadius;d.ArenaTo=d.Arena+P.ArenaRadius
end
-- Boss arenas v5 (owner, 2026-11-13: "the boss arena should go off to the side, not stand on the road"): a round pocket
-- beside the road near the location's end, left and right in turn, reached through an opening in the road wall.
-- The old marks (Arena, ArenaFrom, ArenaTo) stay: the regular stretch still ends before them.
P.RoadHalf=70 -- half the road's width (RoadConfig.Width / 2)
-- As big as the Blood Moon arena since 2026-11-13 (owner: "make the boss fight as big as the Blood Moon arena"):
-- radius 100, its middle PocketRadius before the location's end so the round stays beside its own location.
P.PocketRadius=100
-- Boss arenas v6 (owner, 2026-11-15, a circle drawn on a screenshot: "so the boss and its arena can be seen; where it
-- meets the road it should just be an arc of the circle"): no corridor any more. The round stands right against the
-- road, PocketOverlap studs of it reaching into the road, its middle PocketBeforeEnd studs before the location's end.
-- Where the circle crosses the road it is open: the road wall stops at the circle and the boundary between road and
-- arena is the circle's arc (a barrier stands along that arc while a fight is on). Seen from the road, the arena and
-- its sleeping boss are in plain view.
-- The old corridor frame is kept for the code that speaks in it: "along" runs straight across the road into the arena
-- (DirS 0, DirX the side), from the road's edge at DoorS (the opening's middle); DoorWidth is the opening's length
-- along the road wall's line; PocketGap is the same, for code that checks "in line with the way in".
P.PocketOverlap=20;P.PocketBeforeEnd=55
P.PocketNeck=0;P.PocketAngle=90
P.DoorWidth=2*math.sqrt(P.PocketRadius^2-(P.PocketRadius-P.PocketOverlap-2)^2) -- at the road wall (2 studs out)
P.PocketGap=P.DoorWidth
-- The arenas: P.Arenas[k], three a location in road order (k = 3*(location-1)+slot), on alternate sides of the road,
-- so two on one side are two thirds of a location apart. The third stands where the location's one arena stood
-- (PocketBeforeEnd before its end) and holds its old boss; the first two hold bosses of the location's other
-- families (RoadMonsterRules.Bosses, in the same order). An arena's number is NOT its location's: P.Arenas[k].Location
-- is. d.Arenas lists a location's three.
P.Arenas={}
for i,d in P.Districts do
 d.Arenas={}
 for slot=1,3 do
  local k=#P.Arenas+1;local side=k%2==1 and 1 or -1
  local s=math.min(d.From+(d.To-d.From)*slot/3-P.PocketBeforeEnd,P.Length-60)
  P.Arenas[k]={Index=k,Location=i,Slot=slot,PocketSide=side,DirS=0,DirX=side,PocketS=s,DoorS=s,PocketX=side*(P.RoadHalf+P.PocketRadius-P.PocketOverlap)}
  d.Arenas[slot]=k
 end
end
-- The location an arena belongs to (nil for no arena).
function P.Location(k) local a=k and P.Arenas[k];return a and a.Location or nil end
-- A point in the arena's frame: "along" from the road's edge straight into the arena (negative: out on the road) and
-- "across" along the road. Returns road s, x. DoorFrame is the way back.
function P.DoorPoint(i,along,across)
 local d=P.Arenas[i];across=across or 0;local c,n=d.DirS,math.abs(d.DirX)
 return d.DoorS+along*c-across*n,d.PocketSide*(P.RoadHalf+along*n+across*c)
end
-- Where the road-local point s, x lies in that frame (along, across), as DoorPoint takes them.
function P.DoorFrame(i,s,x)
 local d=P.Arenas[i];local rs,ro=s-d.DoorS,x*d.PocketSide-P.RoadHalf
 local c,n=d.DirS,math.abs(d.DirX)
 return rs*c+ro*n,-rs*n+ro*c
end
-- A spot on the road just clear of the arena's arc, `across` studs along the road from its middle.
function P.OutsidePoint(i,across,clear)
 return P.DoorPoint(i,-P.PocketOverlap-(clear or 10),across)
end
-- Is a point given relative to the round's middle (ds along the road, dx across) on the road's side of the arena: on
-- the road, or within margin of its wall? That part of the circle is open.
function P.FacesDoor(i,ds,dx,margin)
 local d=P.Arenas[i]
 return (d.PocketX+dx)*d.PocketSide<P.RoadHalf+(margin or 0)
end
-- Which arena (its number in P.Arenas) the road-local point s, x is in (with an optional margin), or nil.
function P.PocketAt(s,x,margin)
 margin=margin or 0
 for i,d in P.Arenas do
  local ds,dx=s-d.PocketS,x-d.PocketX
  if ds*ds+dx*dx<=(P.PocketRadius+margin)^2 then return i end
 end
 return nil
end
function P.Index(s)
 for i,d in P.Districts do if s<d.To then return i end end
 return #P.Districts
end
-- Which location's arena covers s (with an optional margin), or nil.
function P.ArenaAt(s,margin)
 margin=margin or 0
 for i,d in P.Districts do if s>=d.ArenaFrom-margin and s<=d.ArenaTo+margin then return i end end
 return nil
end
function P.EnemySpeed(i,roadRules)
 return roadRules.Speed({speedPoints=P.Districts[i].RecommendedSpeed})*P.EnemySpeedRatio
end
return P
