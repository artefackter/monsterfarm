-- Graves can be placed freely within the cemetery, clear of the crypt; a monster anywhere on the farm. Nothing gets in
-- anything's way (Check). Every placed monster earns income wherever it stands.
-- Positions are farm-local (x, z) in studs: -z faces the plaza, +z the house. The server checks every
-- placement with these rules; the client uses the same rules to colour the preview.
local C = require(script.Parent.Config.PlacementConfig)
local R = {}

local function number(v)
	return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

function R.Point(x, z)
	if not number(x) or not number(z) then
		return nil
	end
	return { x = math.floor(x / C.Snap + 0.5) * C.Snap, z = math.floor(z / C.Snap + 0.5) * C.Snap }
end

-- How much room something needs around its centre.
function R.Radius(kind,object)
 if kind=="Grave" then return C.GraveRadius end
 local asset=object and require(script.Parent.MonsterCollection).Asset(object.type)
 if asset then
  local Art=require(script.Parent.ArtKit);local scale,lo,hi=Art.MonsterScale(asset)
  return math.max(hi.X-lo.X,hi.Z-lo.Z)*scale*.42*require(script.Parent.MergeRules).Size(object)
 end
 return C.ZombieRadius
end

-- The bed a point lies on, if any (PlacementConfig.Soil); `inset` studs in from its edge.
function R.Bed(point, inset)
	inset = inset or 0
	for _, b in C.Soil do
		if math.abs(point.x - b.X) <= b.W / 2 - inset and math.abs(point.z - b.Z) <= b.D / 2 - inset then
			return b
		end
	end
	return nil
end

-- Room for something the server places by itself: on a bed, a little in from its edge (2026-11-23; it was "inside
-- the yard and clear of the buildings").
function R.InYard(point, radius)
	return R.Bed(point, math.min(radius or 0, C.SoilEdge)) ~= nil
end

-- Whether a circle of `radius` at `point` touches a box turned by Yaw degrees ({X, Z, Yaw, HalfX, HalfZ}).
function R.InTurned(box,point,radius)
 local yaw=math.rad(box.Yaw or 0)
 local dx,dz=point.x-box.X,point.z-box.Z
 local x=math.cos(yaw)*dx-math.sin(yaw)*dz
 local z=math.sin(yaw)*dx+math.cos(yaw)*dz
 local nearX=math.max(math.abs(x)-box.HalfX,0)
 local nearZ=math.max(math.abs(z)-box.HalfZ,0)
 return nearX*nearX+nearZ*nearZ<=radius*radius
end
-- Inside the cemetery's fence (a square yard since 2026-11-24; round before), off the crypt and the walk up to its
-- steps (PlacementConfig).
function R.InCemetery(p,r)
 local c=C.Cemetery;local reach=c.Half-c.Wall-r
 if math.abs(p.x-c.X)>reach or math.abs(p.z-c.Z)>reach then return false end
 return not R.InTurned(C.Crypt.Keep,p,r) and not R.InTurned(C.Walk,p,r)
end
function R.Role(point) return "Field" end
function R.GravePoint(x,z)
 if not number(x) or not number(z) then return nil end
 return {x=x,z=z}
end

-- Everything already standing on the farm, as {point, radius}; `skip` is the id being moved.
function R.Occupied(d, skip)
	local list = {}
	for _, g in d.graves or {} do
		if g.pos and (skip == nil or g.id ~= skip) and not g.carriedBy then
			table.insert(list, { g.pos, C.GraveRadius, "Grave" })
		end
	end
	for _, z in d.zombies or {} do
		if (z.zone == "Field" or z.zone == "Guards") and z.pos and (skip == nil or z.id ~= skip) and not z.carriedBy then
			table.insert(list, { z.pos, R.Radius("Zombie",z), "Zombie" })
		end
	end
	return list
end

-- Where a monster may stand: any point of a soil bed (2026-11-23, owner: "garden beds must appear on the farms";
-- until then anywhere in the yard but the cemetery - owner, 2026-11-15: "graves only in the cemetery, monsters only
-- on the farm").
function R.OnFarm(point)
	return R.Bed(point) ~= nil
end

-- nil when the spot is fine, otherwise a reason key for the player.
-- Nothing collides when you place by hand (owner, 2026-11-15: "a monster must go anywhere at all, a grave too, even
-- into one another - no collision whatever; and where it may go must not depend on the monster's size"): a monster
-- may stand at any point of the farm's yard - in a building, in another monster, but not in the cemetery - and a
-- grave anywhere in the cemetery clear of the crypt and the walk up to it, in another grave if you like. (Monsters kept clear of one
-- another until 2026-11-14, and of the buildings and the yard's edge by their own size until now; graves kept
-- clear of one another.) `spaced` asks for the old room round it as well - the yard's buildings and whatever stands
-- there: what the server places by itself (FindFree) still goes where there is room.
function R.Check(d, kind, point, object, spaced)
	if not point or not number(point.x) or not number(point.z) then
		return "placeBad"
	end
	if kind == "Pet" then
		-- a pet (owner, 2026-11-29: "anywhere on the farm at will, but not on the beds; in the cemetery one may"):
		-- inside the fence, off every bed, and not inside the house or the crypt's building, where it could not be seen
		local r = require(script.Parent.Config.PetConfig).Place.Radius
		local y = C.Yard
		if point.x < y.MinX + r or point.x > y.MaxX - r or point.z < y.MinZ + r or point.z > y.MaxZ - r then
			return "placeOutside"
		end
		if R.Bed(point, -r) or R.InTurned(C.Crypt.Keep, point, r) then
			return "placeOutside"
		end
		for _, box in C.Rotated do
			if R.InTurned(box, point, r) then
				return "placeOutside"
			end
		end
		return nil
	end
	if kind == "Grave" then -- graves: only in the cemetery (2026-11-14)
		if not R.InCemetery(point, C.GraveRadius) then
			return "placeCemetery"
		end
	elseif not R.OnFarm(point) then
		return "placeOutside"
	end
	if spaced then
		local radius = R.Radius(kind, object)
		if kind ~= "Grave" and not R.InYard(point, radius) then
			return "placeOutside"
		end
		for _, other in R.Occupied(d, object and object.id) do
			local dx, dz = point.x - other[1].x, point.z - other[1].z
			if math.sqrt(dx * dx + dz * dz) < (radius + other[2]) * C.Overlap then
				return "placeCrowded"
			end
		end
	end
	return nil
end

-- The old cell layout, used once to give existing graves and zombies a spot of their own.
function R.Legacy(zone, slot)
	slot = math.max(1, slot or 1)
	if zone == "Field" then
		local cell = C.LegacyField
		return R.Point(cell.X + ((slot - 1) % cell.Columns) * cell.DX, cell.Z + math.floor((slot - 1) / cell.Columns) * cell.DZ)
	end
	local q=C.GraveSpots[math.clamp(slot,1,#C.GraveSpots)]
	return {x=q.x,z=q.z}
end

-- Every planted grave and field zombie gets a spot; ones that no longer fit move to a free one.
function R.Migrate(d)
 if d.farmLayoutVersion==54 then return d end
 -- 54 (2026-11-28): one column of four beds; the cemetery moved to the front corner, turned half round about the
 -- farm's middle - so every grave keeps its place about the crypt (x, z -> -x, -z); monsters take seats anew.
 if d.farmLayoutVersion==53 then
  for _,g in d.graves or {} do
   if g.pos then g.pos={x=-g.pos.x,z=-g.pos.z};if R.Check(d,"Grave",g.pos,g) then g.pos=nil end end
  end
  for _,g in d.graves or {} do if not g.pos then g.pos=R.FindFree(d,"Grave",g) end end
  for _,z in d.zombies or {} do if z.zone=="Field" or z.zone=="Guards" then z.pos=nil end end
  for _,z in d.zombies or {} do
   if z.zone=="Field" or z.zone=="Guards" then
    z.pos=R.FindFree(d,z.zone=="Field" and "Worker" or "Defender",z)
    if not z.pos then z.zone="Crypt";z.slot=0 end
   end
  end
  d.farmLayoutVersion=54
  return d
 end
 -- 51 (2026-11-24): the cemetery became a square yard; 52 (2026-11-27): a row of beds fewer; 53 (the same day): the
 -- farm is 120 x 120 - everything gets a spot anew, as it did at 50 (below: the plain branch).
 -- 50 (2026-11-23): the farm is 144 x 144 with soil beds; everything gets a spot anew (below: the plain branch).
 if d.farmLayoutVersion==49 then d.farmLayoutVersion=nil end
 -- 46 (2026-11-14): the cemetery moved out to its own yard beside the farm; 47 (the same day): it turned round, with
 -- the crypt in its middle; 48 (2026-11-15): it moved into the farm's back corner and the farm grew to 100 x 100;
 -- 49 (the same day): it sits over that corner, sticking out past the fences. Graves and monsters that no longer fit
 -- move to a free spot.
 local graves=d.graves or {};local zombies=d.zombies or {};local v=d.farmLayoutVersion
 if type(v)=="number" and v>=43 and v<=48 then
  for _,g in graves do if not g.pos or R.Check(d,"Grave",g.pos,g) then g.pos=nil end end
  for _,g in graves do if not g.pos then g.pos=R.FindFree(d,"Grave",g) end end
 else
 for _,g in graves do g.pos=nil end
 for _,z in zombies do z.pos=nil end
 for i,g in graves do local q=C.GraveSpots[i];if q then g.pos={x=q.x,z=q.z} end end
 for _,g in graves do if not g.pos then g.pos=R.FindFree(d,"Grave",g) end end
 for _,z in zombies do
  if z.zone=="Field" then z.pos=R.FindFree(d,"Worker",z)
  elseif z.zone=="Guards" then z.pos=R.FindFree(d,"Defender",z) end
  if (z.zone=="Field" or z.zone=="Guards") and not z.pos then z.zone="Crypt";z.slot=0 end
 end
 end
 for _,z in zombies do
  if (z.zone=="Field" or z.zone=="Guards") and (not z.pos or R.Check(d,"Zombie",z.pos,z)) then
   z.pos=R.FindFree(d,z.zone=="Field" and "Worker" or "Defender",z)
   if not z.pos then z.zone="Crypt";z.slot=0 end
  end
 end
 d.farmLayoutVersion=54
 return d
end

-- A free spot for something the server places itself (the crypt's "Place best", migration).
-- A monster goes as near the middle of the farm as there is room (owner, 2026-11-15: "let it place them nearer the
-- farm's centre"; it was the first free cell of a 4.4-stud grid from the front corner, in rows): the yard's points
-- in rings outward from the middle (every Auto.Step studs), the first that is in the yard and clear of what stands
-- there. When the yard has no such room left the spacing is eased step by step (Auto.Ease, down to none: monsters
-- may stand in one another, as they may when placed by hand), so a monster that fits the yard always gets a spot -
-- "Place best" used to stop at the first one that found none and leave the rest in the crypt.
local seats
local function seatPoints()
 if not seats then
  seats={}
  local A=C.Auto
  for _,b in ipairs(C.Soil) do
   local n=math.max(1,math.floor((b.W-A.Inset*2)/A.Seat+.5))
   for row=1,A.Rows do
    local z=b.Z-b.D/2+b.D*(row-.5)/A.Rows
    for k=0,n do table.insert(seats,R.Point(b.X-b.W/2+A.Inset+(b.W-A.Inset*2)*k/n,z)) end
   end
  end
 end
 return seats
end
function R.FindFree(d,kind,object)
 if kind=="Grave" then
  local c=C.Cemetery;local reach=c.Half-c.Wall-C.GraveRadius
  for z=c.Z-reach,c.Z+reach,1 do for x=c.X-reach,c.X+reach,1 do
   local p={x=x,z=z};if not R.Check(d,"Grave",p,object,true) then return p end
  end end
  return nil
 end
 -- a monster: the seat with the most room round it (the gap to the nearest thing standing, their sizes taken off);
 -- of equal ones, the nearer the middle
 local radius=R.Radius("Zombie",object);local others=R.Occupied(d,object and object.id)
 local mid=C.Auto.Middle;local best,score
 for _,q in ipairs(seatPoints()) do
  if R.InYard(q,radius) then
   local room=math.huge
   for _,other in ipairs(others) do
    if other[3]~="Grave" then
     local dx,dz=q.x-other[1].x,q.z-other[1].z
     room=math.min(room,math.sqrt(dx*dx+dz*dz)-other[2]-radius)
    end
   end
   local toMiddle=math.sqrt((q.x-mid.X)^2+(q.z-mid.Z)^2)
   local value=(room==math.huge and 1000 or room)-toMiddle*.001
   if not best or value>score then best,score=q,value end
  end
 end
 return best and {x=best.x,z=best.z} or nil
end
return R
