-- Daily quest rules. Pure data in, data out, so migration and claims can be tested without a player.
local C=require(script.Parent.Config.QuestConfig)
local R={Version=4}
local function number(v) return type(v)=="number" and v==v and v~=math.huge and v~=-math.huge end
function R.Day(now) return math.floor((now or os.time())/C.DaySeconds) end
function R.SecondsLeft(now) return C.DaySeconds-((now or os.time())%C.DaySeconds) end
local function goalFor(q,income,stage)
 if q.Goal then return math.floor(q.Goal+(q.PerStage or 0)*(stage-1)) end
 return math.clamp(math.floor(income*q.IncomeSeconds),q.GoalMin,q.GoalMax)
end
local function rewardFor(slot,income)
 local r=C.Rewards[slot];return math.clamp(math.floor(income*r.Seconds),r.Min,C.RewardMax)
end
-- The same player gets the same quests all day, on any server. ctx holds income, the Needs flags and the stage -
-- how far along the ruins the player is (RewardConfig.Stage): the goals and the bonus go by it.
function R.Generate(day,userId,ctx)
 ctx=ctx or {};local income=number(ctx.income) and math.max(ctx.income,0) or 0
 local Reward=require(script.Parent.Config.RewardConfig);local stage=math.clamp(math.floor(number(ctx.stage) and ctx.stage or 1),1,#C.Bonus.Counts)
 local rng=Random.new(day*1000003+userId%1000003);local items={}
 for slot,pool in ipairs(C.Slots) do
  local open={};for _,id in ipairs(pool) do local need=C.Quests[id].Needs;if not need or ctx[need] then table.insert(open,id) end end
  if #open==0 then open=pool end
  local id=open[rng:NextInteger(1,#open)]
  local item={id=id,goal=goalFor(C.Quests[id],income,stage),progress=0,reward=rewardFor(slot,income),claimed=false}
  if C.Quests[id].StageTier then item.arg=C.Quests[id].StageTier[stage] end -- (the rarity a "tier" quest asks for)
  table.insert(items,item)
 end
 return {day=day,rev=C.Rev,items=items,bonus={grave=Reward.Grave(stage),count=C.Bonus.Counts[stage],mutagen=C.Bonus.Mutagen+Reward.Mutagen(stage,C.Bonus.Kills)},bonusClaimed=false}
end
local function valid(q)
 if type(q)~="table" or not number(q.day) or type(q.items)~="table" or #q.items~=#C.Slots or type(q.bonusClaimed)~="boolean" then return false end
 if q.rev~=C.Rev then return false end -- (picked under older rewards)
 if type(q.bonus)=="table" and q.bonus.mutagen~=nil and not number(q.bonus.mutagen) then return false end
 if type(q.bonus)~="table" or type(q.bonus.grave)~="string" or not number(q.bonus.count) then return false end
 for _,item in ipairs(q.items) do
  if type(item)~="table" or not C.Quests[item.id] or not number(item.goal) or item.goal<=0 or not number(item.progress) or not number(item.reward) or type(item.claimed)~="boolean" then return false end
  if item.arg~=nil and not number(item.arg) then return false end
 end
 return true
end
-- Idempotent. Broken quest data is dropped and regenerated; it never blocks loading a profile.
function R.Migrate(d)
 d.peakIncome=number(d.peakIncome) and math.max(d.peakIncome,0) or 0
 if not number(d.referredBy) then d.referredBy=nil end
 d.referralPaid=d.referralPaid==true
 if not valid(d.quests) then d.quests=nil end
 d.version=math.max(number(d.version) and d.version or 1,R.Version);return d
end
-- Returns the quests this event just finished, so each one announces itself exactly once.
-- arg: what the event was about, for a quest that asks for more than a count (item.arg - a dug monster's rarity
-- must be at least the one the quest names).
function R.Advance(q,event,n,arg)
 local done={};if not number(n) or n<=0 then return done end
 for _,item in ipairs(q.items) do
  if C.Quests[item.id].Event==event and item.progress<item.goal and (item.arg==nil or (number(arg) and arg>=item.arg)) then
   item.progress=math.min(item.goal,item.progress+n)
   if item.progress>=item.goal then table.insert(done,item) end
  end
 end
 return done
end
function R.Claim(q,id)
 for _,item in ipairs(q.items) do
  if item.id==id then
   if item.claimed or item.progress<item.goal then return nil end
   item.claimed=true;return item.reward
  end
 end
end
function R.ClaimBonus(q)
 if q.bonusClaimed then return nil end
 for _,item in ipairs(q.items) do if not item.claimed then return nil end end
 q.bonusClaimed=true;return q.bonus
end
function R.Claimable(q)
 local n,all=0,true
 for _,item in ipairs(q.items) do
  if not item.claimed then all=false;if item.progress>=item.goal then n+=1 end end
 end
 if all and not q.bonusClaimed then n+=1 end
 return n
end
function R.Show(item,value)
 local div=C.Quests[item.id].Display or 1;return math.floor(value/div)
end
return R
