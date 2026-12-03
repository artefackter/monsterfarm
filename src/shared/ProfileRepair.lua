-- What no rule of the game can read is taken out of a profile as it loads (DataService.Load).
-- 2026-11-29: a player who had been given the admin commands typed a grave kind that does not exist ("bag ..." and
-- "graves ..." took any word). From then on the state could not be sent to them (Main: push asks every grave whose
-- family it is and threw), and that error stopped the server's once-a-second loop for everybody: no income, no
-- change of day and night, no fresh state. The grave was saved with the profile, so every server they joined broke
-- the same way; a boss's arena would not open for them either.
-- The commands check their words now (PetDebug), the loop runs every player apart (Main), and this takes care of the
-- profiles already spoiled - and of whatever may spoil one later:
--   * a grave, planted or in the bag, whose kind GraveConfig does not know is removed; a family on a shop grave that
--     MonsterCollection does not know is forgotten (GraveService.Family gives it one anew);
--   * a number that is not a number any more (NaN, infinity - a command's "nan" or "inf") goes back to its start;
--     the traps and the tutorial's step are whole and in their bounds.
-- Repair returns what it did, a word a thing, for the server's log; an untouched profile gives an empty list.
local R={}
local function finite(v) return type(v)=="number" and v==v and v~=math.huge and v~=-math.huge end
R.Finite=finite
function R.GraveKind(kind)
 local c=type(kind)=="string" and require(script.Parent.Config.GraveConfig)[kind]
 return type(c)=="table" and type(c.Weights)=="table" and type(c.Seconds)=="number"
end
function R.Family(name)
 return type(name)=="string" and table.find(require(script.Parent.MonsterCollection).Families,name)~=nil
end
-- (what a fresh profile has, or what the game takes a missing one for)
local NUMBERS={coins=0,mutagen=0,revives=0,traps=0,speedPoints=0,healthPoints=0,farmBank=0,offlinePending=0,playTime=0,peakIncome=0,growCredit=0}
function R.Repair(d)
 local notes={}
 if type(d)~="table" then return notes end
 for _,key in {"graves","graveInventory"} do
  local list=d[key]
  if type(list)=="table" then
   local kept,gone={},0
   for _,g in ipairs(list) do
    if type(g)=="table" and R.GraveKind(g.type) then
     if g.family~=nil and not g.monsterType and not R.Family(g.family) then g.family=nil;table.insert(notes,key.." family") end
     table.insert(kept,g)
    else
     gone+=1
     if type(g)=="table" and d.selectedGrave==g.id then d.selectedGrave=nil end
    end
   end
   if gone>0 then d[key]=kept;table.insert(notes,key.." -"..gone) end
  end
 end
 for key,start in pairs(NUMBERS) do
  if d[key]~=nil and not finite(d[key]) then d[key]=start;table.insert(notes,key) end
 end
 if finite(d.traps) and (d.traps<0 or d.traps%1~=0) then d.traps=math.max(0,math.floor(d.traps));table.insert(notes,"traps") end
 if d.tutorialStep~=nil and (not finite(d.tutorialStep) or d.tutorialStep%1~=0 or d.tutorialStep<0 or d.tutorialStep>9) then
  d.tutorialStep=d.tutorialDone and 9 or 0;table.insert(notes,"tutorialStep")
 end
 if d.firstJoin~=nil and not finite(d.firstJoin) then d.firstJoin=nil;table.insert(notes,"firstJoin") end
 for _,key in {"ruinKills","dualKills"} do
  if type(d[key])=="table" then
   for i,n in pairs(d[key]) do
    if not finite(n) or n<0 or n%1~=0 then d[key][i]=finite(n) and math.max(0,math.floor(n)) or 0;table.insert(notes,key) end
   end
  end
 end
 return notes
end
return R
