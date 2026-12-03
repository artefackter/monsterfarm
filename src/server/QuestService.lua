-- Daily quests: picks them, counts events from the rest of the game, pays out on claim.
local S=game.ReplicatedStorage.Shared
local R=require(S.QuestRules)
local QC=require(S.Config.QuestConfig);local ZoneC=require(S.Config.ZoneConfig);local PetC=require(S.Config.PetConfig)
local D=require(script.Parent.DataService);local Z=require(script.Parent.ZombieService)
local Q={}
local ZONES={"Field","Graves","Guards","Crypt"}
local function context(d)
 local canUpgrade=false
 for _,zone in ipairs(ZONES) do if Z.Cap(d,zone)<math.min(ZoneC[zone].Max,require(S.HouseRules).Limit(d,zone)) then canUpgrade=true end end
 local income=Z.Income(d,true)
 -- (three of a kind and of the same stars, not yet three-starred: something to merge - the "merge" quest needs it)
 local Merge=require(S.MergeRules);local canMerge,counts=false,{}
 for _,z in ipairs(d.zombies) do
  if Merge.Free(z) and Merge.Stars(z)<3 then local key=tostring(z.type).."|"..Merge.Stars(z);counts[key]=(counts[key] or 0)+1;if counts[key]>=3 then canMerge=true end end
 end
 return {stage=require(S.Config.RewardConfig).Stage(d.speedPoints),canMerge=canMerge,income=income,canUpgrade=canUpgrade,canHatch=income>=QC.HatchMinIncome and #(d.pets or {})<PetC.Inventory,hasField=income>0}
end
-- Also handles the midnight rollover for a player who stays online through it.
function Q.Ensure(p,d)
 local today=R.Day()
 if type(d.quests)=="table" and d.quests.day==today and d.quests.rev==QC.Rev then return false end
 d.quests=R.Generate(today,p.UserId,context(d));return true
end
function Q.Track(p,event,n,arg)
 local d=D.Profiles[p];if not d then return end
 Q.Ensure(p,d)
 for _,item in ipairs(R.Advance(d.quests,event,n or 1,arg)) do
  game.ReplicatedStorage.Remotes.Notice:FireClient(p,"questDone",{id=item.id,goal=R.Show(item,item.goal),arg=item.arg})
 end
end
function Q.Claim(p,d,id)
 Q.Ensure(p,d)
 if id=="bonus" then
  local bonus=R.ClaimBonus(d.quests);if not bonus then return false end
  d.vouchers[bonus.grave]=(d.vouchers[bonus.grave] or 0)+bonus.count
  -- (mutagen with the graves since 2026-11-24; the workshop's counter follows the player's attribute)
  if (bonus.mutagen or 0)>0 then d.mutagen=(d.mutagen or 0)+bonus.mutagen;p:SetAttribute("Mutagen",d.mutagen);require(script.Parent.WeaponService).Push(p) end
  return true
 end
 local reward=R.Claim(d.quests,id);if not reward then return false end
 d.coins+=reward;return true
end
return Q
