local C=require(script.Parent.Config.PetConfig)
local R={}
local function isStarter(pet) return pet.species==C.Starter end
R.IsStarter=isStarter
function R.Migrate(d)
 d.pets=type(d.pets)=="table" and d.pets or {};d.petSlots=math.clamp(math.floor(tonumber(d.petSlots) or 0),0,C.MaxSlots-C.StartSlots);d.petStarterGiven=d.petStarterGiven==true
 local seen,clean,equipped,refund,hasStarter={}, {},0,0,false
 for _,pet in ipairs(d.pets) do
  if type(pet)=="table" and C.Removed[pet.species] and type(pet.tier)=="number" and C.Release[pet.tier] then
   refund+=C.Release[pet.tier] -- pets v3: the old kinds are gone, paid back at their release price
  elseif type(pet)=="table" and type(pet.id)=="string" and not seen[pet.id] and C.Power[pet.species] and type(pet.tier)=="number" and pet.tier%1==0 and C.Tiers[pet.tier] and not (isStarter(pet) and hasStarter) then
   seen[pet.id]=true;pet.equipped=pet.equipped==true
   if isStarter(pet) then hasStarter=true;pet.equipped=true -- the farm cat is always out and takes no slot
   elseif pet.equipped then equipped+=1;if equipped>C.StartSlots+d.petSlots then pet.equipped=false;warn("Pet migration: excess equipped",pet.id) end end
   -- its place on the farm (2026-11-29): kept while it is out and the spot is still one a pet may stand on
   local Place=require(script.Parent.PlacementRules);local q=pet.equipped and type(pet.pos)=="table" and Place.Point(pet.pos.x,pet.pos.z)
   pet.pos=q and not Place.Check(d,"Pet",q) and q or nil
   table.insert(clean,pet)
  else warn("Pet migration: duplicate or invalid pet removed") end
 end
 if not hasStarter then table.insert(clean,1,{id=game:GetService("HttpService"):GenerateGUID(false),species=C.Starter,tier=1,equipped=true}) end
 if refund>0 then d.coins=(d.coins or 0)+refund;d.petRefundNotice=(d.petRefundNotice or 0)+refund end
 d.pets=clean;d.version=math.max(d.version or 1,C.Version);return d
end
-- What the pets out on the farm give together, by each kind's Effect (PetConfig): incomeMult multiplies the
-- farm's income; dragons breathe fire and autoDiggers open graves (PetService.Tick); the rest is read where it
-- acts. guardPct and incomePct stay neutral: nothing feeds them since the old pets went.
function R.Calculate(d)
 local b={incomePct=0,incomeMult=1,graveSpeedPct=0,guardPct=0,luckMult=1,carryPenaltyReduction=0,autoDiggers={},hasAlarm=false,dragons={},
  stunSeconds=0,trainPct=0,hearts=0,damagePct=0,mutagenPct=0}
 for _,p in ipairs(d.pets or {}) do if p.equipped and C.Power[p.species] then local n=C.Power[p.species][p.tier];local e=C.Effect[p.species]
  if e=="fighter" then table.insert(b.dragons,{id=p.id,damage=n})
  elseif e=="income" then b.incomeMult*=n
  elseif e=="stun" then b.hasAlarm=true;b.stunSeconds=math.max(b.stunSeconds,n)
  elseif e=="dig" then table.insert(b.autoDiggers,{id=p.id,interval=n})
  elseif e=="train" then b.trainPct+=n
  elseif e=="carry" then b.carryPenaltyReduction+=n
  elseif e=="hearts" then b.hearts+=n
  elseif e=="damage" then b.damagePct+=n
  elseif e=="graves" then b.graveSpeedPct+=n
  elseif e=="luck" then b.luckMult*=n
  elseif e=="mutagen" then b.mutagenPct+=n end
 end end
 b.luckMult=math.min(C.LuckCap,b.luckMult);b.trainPct=math.min(C.Caps.train,b.trainPct);b.hearts=math.min(C.Caps.hearts,b.hearts)
 b.damagePct=math.min(C.Caps.damage,b.damagePct);b.mutagenPct=math.min(C.Caps.mutagen,b.mutagenPct)
 return b
end
-- One Effect's sum alone, capped - for the rules that are asked many times a second (RoadRules: hearts, training).
function R.Sum(d,effect)
 local n=0
 for _,p in ipairs(d.pets or {}) do if p.equipped and C.Effect[p.species]==effect and C.Power[p.species] then n+=C.Power[p.species][p.tier] or 0 end end
 return math.min(C.Caps[effect] or math.huge,n)
end
-- A pet's number as its card writes it: the number alone (for the line that says what the pet does) and the
-- badge on its picture (nil for a kind that has none - the cat). PetConfig.Show.
function R.Shown(pet,lang)
 local L=require(script.Parent.Locale)
 local n=C.Power[pet.species] and C.Power[pet.species][pet.tier] or 0
 local show=C.Show[pet.species];if not show then return tostring(n),nil end
 local form=show[2];local text
 if form=="x" then text=L.number(n,lang,2)
 else
  if form=="pct" then n=math.floor(n*1000+.5)/10 end
  text=n%1==0 and tostring(n) or L.number(n,lang,1)
 end
 return text,show[1]..(form=="x" and "×"..text or form=="pct" and "+"..text.."%" or form=="plus" and "+"..text or text)
end
return R
