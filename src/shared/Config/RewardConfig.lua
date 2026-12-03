-- The daily gifts, a week of them (a missed day starts the week again). A day gives one thing:
--   Seconds, Coins  zombucks: that many seconds of the farm's income as it is when the gift is taken, at least Coins
--   Grave, Count    grave vouchers
--   Mutagen         mutagen for the workshop
-- Owner, 2026-11-24: "the daily rewards are very weak too, there is no point in coming in" - they were 500, 3,000
-- and 20,000 zombucks whatever the farm earned, and stone and marble graves. Now the zombucks grow with the farm
-- (ten minutes of income, half an hour, two hours on the seventh day), the graves are marble and golden, and two
-- days bring mutagen.
-- 2026-11-29 (owner: "the quests and the daily rewards must be redone. They are not interesting now and do not
-- match the player's progress"): a gift is as good as its taker is far along. How far - Stage: the last location of
-- the ruins the player's speed is enough for (RoadProgression: 1 the dark forest ... 12 space). The graves are the
-- good ones of that location (StageGrave - it was marble and golden for everybody, nothing to a player who digs
-- lunar ones and too much for a newcomer); the mutagen is what so many kills there would drop (Kills times the
-- location's drop, WeaponUpgrades - it was 3 and 6 for everybody: one kill's worth in the far locations); the
-- zombucks, by income as before, are a quarter of an hour, three quarters and three hours of it (10, 30, 120 min).
-- Week is the list as it is written; DailyFor(stage) gives the seven gifts in the form the windows and the payout
-- read ({Seconds, Coins}, {Grave, Count}, {Mutagen}); the server sends a player theirs with the state.
local C={DexBonus=.01,OfflineRate=.5,OfflineCap=10800,DaySeconds=86400,
 Week={{Seconds=900,Coins=2000},{Graves=1},{Kills=8},{Seconds=2700,Coins=10000},{Graves=2},{Kills=16},{Seconds=10800,Coins=75000}},
 StageGrave={"Stone","Stone","Marble","Golden","Golden","Emo","Military","Military","Ghost","Ghost","Lunar","Lunar"}}
function C.Stage(speedPoints)
 local n=type(speedPoints)=="number" and speedPoints==speedPoints and speedPoints or 0;local stage=1
 for i,district in ipairs(require(script.Parent.RoadProgression).Districts) do if n>=district.RecommendedSpeed then stage=i end end
 return stage
end
function C.Grave(stage) return C.StageGrave[math.clamp(math.floor(tonumber(stage) or 1),1,#C.StageGrave)] end
function C.Mutagen(stage,kills)
 local amount=require(script.Parent.Parent.WeaponUpgrades).Drop.Amount
 return kills*(amount[math.clamp(math.floor(tonumber(stage) or 1),1,#amount)] or 1)
end
function C.DailyFor(stage)
 local list={}
 for i,day in ipairs(C.Week) do
  if day.Graves then list[i]={Grave=C.Grave(stage),Count=day.Graves}
  elseif day.Kills then list[i]={Mutagen=C.Mutagen(stage,day.Kills)}
  else list[i]={Seconds=day.Seconds,Coins=day.Coins} end
 end
 return list
end
C.Daily=C.DailyFor(1) -- (a newcomer's week: what a window shows before the server has sent the player's own)
-- The zombucks a day gives at this income (nil for a day that gives something else): the server's payout and the
-- number the window shows.
function C.Coins(prize,income)
 if not prize.Coins and not prize.Seconds then return nil end
 income=type(income)=="number" and income==income and math.max(income,0) or 0
 return math.max(prize.Coins or 0,math.floor(income*(prize.Seconds or 0)))
end
return C
