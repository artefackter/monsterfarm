local C=require(script.Parent.Config.WeaponConfig)
local R={}
function R.Migrate(d)
 local old=type(d.weapons)=="table" and d.weapons or {};local clean={Deagle=true};local legacy={Pistol="Deagle",Rifle="AK",Shotgun="M4"};for oldId,newId in legacy do if old[oldId]==true then clean[newId]=true end end;d.equippedWeapon=legacy[d.equippedWeapon] or d.equippedWeapon
 for _,id in ipairs(C.Order) do if old[id]==true then clean[id]=true end end
 d.weapons=clean;require(script.Parent.WeaponSkins).Migrate(d);R.MigrateKills(d);R.MigrateDual(d);if type(d.equippedWeapon)~="string" or not clean[d.equippedWeapon] then d.equippedWeapon="Deagle" end
 d.version=math.max(type(d.version)=="number" and d.version or 1,C.Version);return d
end
-- Monsters killed in each ruins location (the guns unlock with them, WeaponConfig.Unlock).
function R.MigrateKills(d)
 local old=type(d.ruinKills)=="table" and d.ruinKills or {};local clean={}
 for i=1,#require(script.Parent.Config.RoadProgression).Districts do local n=old[i];clean[i]=type(n)=="number" and n==n and math.max(0,math.floor(n)) or 0 end
 d.ruinKills=clean;return d
end
-- The guns this player has earned but does not have yet.
function R.Earned(d)
 local out={}
 for _,id in ipairs(C.Order) do local u=C.Unlock[id];if u and not (d.weapons and d.weapons[id]) and ((d.ruinKills or {})[u.Location] or 0)>=u.Kills then table.insert(out,id) end end
 return out
end
-- Paired guns (WeaponConfig.Dual): d.dualWeapons = {Id=true}, d.dualKills = kills per location since the main list
-- was completed, d.dualEquipped = the gun in hand is held as a pair.
function R.MigrateDual(d)
 local old=type(d.dualWeapons)=="table" and d.dualWeapons or {};local clean={}
 for _,id in ipairs(C.Order) do if old[id]==true and d.weapons[id] then clean[id]=true end end
 d.dualWeapons=clean
 local kills=type(d.dualKills)=="table" and d.dualKills or {};local k={}
 for i=1,#require(script.Parent.Config.RoadProgression).Districts do local n=kills[i];k[i]=type(n)=="number" and n==n and math.max(0,math.floor(n)) or 0 end
 d.dualKills=k;d.dualEquipped=d.dualEquipped==true and clean[d.equippedWeapon]==true
 return d
end
-- Every gun of the main list is owned: the second lap is on.
function R.MainComplete(d)
 for _,id in ipairs(C.Order) do if not (d.weapons and d.weapons[id]) then return false end end
 return true
end
-- What a gun's pair takes (WeaponConfig.Dual, 2026-11-23). For a gun that has another Ahead places further down
-- the list: that later gun's own unlock - the pair comes with it. For the last guns of the list: the second lap,
-- their own unlock counted anew once every gun is owned. Returns the Unlock row to count by, whether it is counted
-- on the second lap (d.dualKills, not d.ruinKills), and the later gun.
function R.DualNeed(id)
 local i=table.find(C.Order,id);if not i then return nil end
 local later=C.Order[i+C.Dual.Ahead]
 if later then return C.Unlock[later],false,later end
 return C.Unlock[id],true
end
-- The pairs this player has earned but does not have yet (only of guns they own).
function R.EarnedDual(d)
 local out={};local complete=R.MainComplete(d)
 for _,id in ipairs(C.Order) do
  if d.weapons and d.weapons[id] and not (d.dualWeapons and d.dualWeapons[id]) then
   local need,second,later=R.DualNeed(id)
   if second then
    if complete and (not need or ((d.dualKills or {})[need.Location] or 0)>=need.Kills) then table.insert(out,id) end
   elseif d.weapons[later] or (need and ((d.ruinKills or {})[need.Location] or 0)>=need.Kills) then table.insert(out,id) end
  end
 end
 return out
end
function R.ValidAim(v)
 return typeof(v)=="Vector3" and v.X==v.X and v.Y==v.Y and v.Z==v.Z and math.abs(v.X)<C.AimLimit and math.abs(v.Y)<C.AimLimit and math.abs(v.Z)<C.AimLimit
end
return R
