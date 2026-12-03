local C=require(game.ReplicatedStorage.Shared.Config.RewardConfig)
local R={}
-- `income`: the farm's income a second now (the zombucks days are worth so many seconds of it). Returns true and
-- the prize taken.
function R.Claim(d,income)
 local today=math.floor(os.time()/C.DaySeconds);local prev=math.floor(d.lastDailyAt/C.DaySeconds);if today==prev then return false end
 d.dailyStreak=prev==today-1 and d.dailyStreak%#C.Daily+1 or 1;d.lastDailyAt=os.time();local prize=C.DailyFor(C.Stage(d.speedPoints))[d.dailyStreak] -- (by how far the player is along: RewardConfig)
 local coins=C.Coins(prize,income)
 if coins then d.coins+=coins
 elseif prize.Grave then d.vouchers[prize.Grave]=(d.vouchers[prize.Grave] or 0)+prize.Count
 elseif prize.Mutagen then d.mutagen=(d.mutagen or 0)+prize.Mutagen end
 return true,prize
end
-- For the menu and the button on the screen: can today's gift be taken, and which day of the week it is.
function R.Status(d)
 local today=math.floor(os.time()/C.DaySeconds);local prev=math.floor((d.lastDailyAt or 0)/C.DaySeconds)
 if today==prev then return false,d.dailyStreak or 1 end
 return true,prev==today-1 and (d.dailyStreak or 0)%#C.Daily+1 or 1
end
return R
