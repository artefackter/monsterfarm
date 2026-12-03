-- Road enemies come in their family's plain form, independently of the farm collection's looks.
-- Locations v4 (owner, 2026-11-12): each location spawns only its own kinds of monster, and its boss waits in the
-- arena at the end of it. Kind picks the behaviour (MutantConfig.Types), Family the way it moves.
-- The road reskin (owner, 2026-11-15): three kinds of monster per location and a new boss line-up; the same day,
-- "no looks on the road": every monster and boss is in its plain form (ArtModels Granny, Longmaw, ... converted from
-- the art packs' base models), save the dark forest's boss, which is the Chief Physician (owner: "replace the Horned
-- Alpha with the Chief Physician").
local R={Districts={
 -- 1. Dark forest: deer that bite, twitching Verity, stalkers that leap from afar
 {{Id="Deer",Asset="Deer_Root_Aggressive",Family="Deer",Kind="Imp"},
  {Id="Verity",Asset="Verity_Root_Aggressive",Family="Verity",Kind="Imp"},
  {Id="Stalker",Asset="Stalker_Root_Aggressive",Family="Stalker",Kind="Leaper"}},
 -- 2. Backrooms: Longmaws that run you down, RingMaw pouncers, Siren Head stamping down the corridor
 {{Id="Longmaw",Asset="Longmaw",Family="Longmaw",Kind="Imp"},
  {Id="RingMaw",Asset="RingMaw_Aggressive",Family="RingMaw",Kind="Leaper"},
  {Id="SirenHead",Asset="SirenHead_Aggressive",Family="SirenHead",Kind="Bubble"}},
 -- 3. Abandoned city: the Stranger, a leaping Slenderman, Mimics that slam
 {{Id="HoodedStranger",Asset="HoodedStranger",Family="HoodedStranger",Kind="Imp"},
  {Id="Slenderman",Asset="Slenderman",Family="Slenderman",Kind="Leaper"},
  {Id="Mimic",Asset="Mimic",Family="Mimic",Kind="Bubble"}},
 -- 4. Abandoned village: Granny, Grandpa throwing what he finds, Slendrina's Mom leaping on her spider legs
 {{Id="Granny",Asset="Granny",Family="Granny",Kind="Imp"},
  {Id="Grandfather",Asset="Grandfather",Family="Grandfather",Kind="Thrower"},
  {Id="SpiderMom",Asset="SpiderMom",Family="SpiderMom",Kind="Leaper"}},
 -- 5. Parasitown: the Assimilant, the heavy Dredge, the spitting Viscera
 {{Id="AssimilatedAdventurer",Asset="AssimilatedAdventurer",Family="AssimilatedAdventurer",Kind="Imp"},
  {Id="Dredge",Asset="Dredge",Family="Dredge",Kind="Bubble"},
  {Id="AdaptedViscera",Asset="AdaptedViscera",Family="AdaptedViscera",Kind="Spitter"}},
 -- 6. Abandoned cave: cave dwellers, the Summoner hurling rocks, the Dealer with his shotgun
 {{Id="CaveDweller",Asset="CaveDweller_Aggressive",Family="CaveDweller",Kind="Imp"},
  {Id="PrimitiveSummoner",Asset="PrimitiveSummoner",Family="PrimitiveSummoner",Kind="Thrower"},
  {Id="BuckshotDealer",Asset="BuckshotDealer_Aggressive",Family="BuckshotDealer",Kind="Spitter",Floating=true}},
 -- The six locations of 2026-11-18 (owner: "only the new families": one or two kinds a location, the five families
 -- between them; three in the last). Their road forms are the packs' aggressive poses (ArtModels <Family>_Aggressive).
 -- Since 2026-11-23 (owner: "there are not enough monsters on the locations, some repeat") each of the six has a
 -- family of its own beside one of those five, and none is met in two places (art/roblox-import-v1/monsters-v3).
 -- 7. SCP prison: Pale Watchers that run you down, Shacklers that slam their iron ball
 {{Id="PaleWatcher",Asset="PaleWatcher_Aggressive",Family="PaleWatcher",Kind="Imp"},
  {Id="Shackler",Asset="Shackler_Aggressive",Family="Shackler",Kind="Bubble"}},
 -- 8. Shopping mall: Longfingers that lunge, Mannequins that walk at you
 {{Id="Longfinger",Asset="Longfinger_Aggressive",Family="Longfinger",Kind="Leaper"},
  {Id="Mannequin",Asset="Mannequin_Aggressive",Family="Mannequin",Kind="Imp"}},
 -- 9. Pizzeria: Pale Grinners, Doughboys spitting hot cheese
 {{Id="PaleGrinner",Asset="PaleGrinner_Aggressive",Family="PaleGrinner",Kind="Bubble"},
  {Id="Doughboy",Asset="Doughboy_Aggressive",Family="Doughboy",Kind="Spitter"}},
 -- 10. Zoo: Blind Crawlers that pounce, Twinfangs that run you down
 {{Id="BlindCrawler",Asset="BlindCrawler_Aggressive",Family="BlindCrawler",Kind="Leaper"},
  {Id="Twinfang",Asset="Twinfang_Aggressive",Family="Twinfang",Kind="Imp"}},
 -- 11. Distorted reality: Floating Grins spitting from the air, Riftlings drifting after you
 {{Id="FloatingGrin",Asset="FloatingGrin_Aggressive",Family="FloatingGrin",Kind="Spitter",Floating=true},
  {Id="Riftling",Asset="Riftling_Aggressive",Family="Riftling",Kind="Imp",Floating=true}},
 -- 12. Dark space: Hollownauts, Starmites that leap
 {{Id="Hollownaut",Asset="Hollownaut_Aggressive",Family="Hollownaut",Kind="Imp"},
  {Id="Starmite",Asset="Starmite_Aggressive",Family="Starmite",Kind="Leaper"}},
},
-- Three bosses a location since 2026-11-17 (owner: "three bosses a location"; who the new ones are - "the families
-- of the same location"), one per arena, in the arenas' order (RoadProgression.Arenas): a location's first two are
-- bosses of its other families, in their plain road forms and named as their families are; its third is the boss
-- it always had. Kind holds its health and attacks (MutantConfig.Types), Name its locale key.
Bosses={
 -- 1. Dark forest
 {Id="BossVerity",Kind="BossVerity",Asset="Verity_Root_Aggressive",Family="Verity",Name="roadName_Verity"},
 {Id="BossStalker",Kind="BossStalker",Asset="Stalker_Root_Aggressive",Family="Stalker",Name="roadName_Stalker"},
 -- the Chief Physician with the first boss's strength and attacks (it was the Horned Alpha until 2026-11-15)
 -- Skinned (2026-11-15): the boss is built from its skinned model in ReplicatedStorage.ArtSkinned (one mesh on a
 -- skeleton: MutantModel, MutantAnimation) when it is there; Asset still gives its size, and stands in without it.
 -- The Stranger and Slendrina came with skeletons; the other four were rigid pieces and got theirs that evening
 -- (owner: "make skeletons for the other four bosses"; art/roblox-import-v1/tools/rig_bosses.py).
 {Id="DeerChief",Kind="BossHorned",Asset="Deer_Chief_Aggressive",Skinned="DeerChief_Skinned",Family="Deer",Name="Chief"},
 -- FinisherOff: studs further off its head a finisher is done from (FinisherController) - the RingMaw's maw is a
 -- dish six studs across, lifted at whoever stands over it
 -- 2. Backrooms
 {Id="BossLongmaw",Kind="BossLongmaw",Asset="Longmaw",Family="Longmaw",Name="roadName_Longmaw"},
 {Id="BossSiren",Kind="BossSiren",Asset="SirenHead_Aggressive",Family="SirenHead",Name="roadName_SirenHead"},
 {Id="BossRingMaw",Kind="BossRingMaw",Asset="RingMaw_Aggressive",Skinned="RingMaw_Skinned",Family="RingMaw",Name="bossRingMaw",FinisherOff=3}, -- was Siren Head until 2026-11-13
 -- 3. Abandoned city
 {Id="BossSlenderman",Kind="BossSlenderman",Asset="Slenderman",Family="Slenderman",Name="roadName_Slenderman"},
 {Id="BossMimic",Kind="BossMimic",Asset="Mimic",Family="Mimic",Name="roadName_Mimic"},
 {Id="BossStranger",Kind="BossStranger",Asset="HoodedStranger",Skinned="HoodedStranger_Skinned",Family="HoodedStranger",Name="bossStranger"},
 -- 4. Abandoned village
 {Id="BossGranny",Kind="BossGranny",Asset="Granny",Family="Granny",Name="roadName_Granny"},
 {Id="BossSpiderMom",Kind="BossSpiderMom",Asset="SpiderMom",Family="SpiderMom",Name="roadName_SpiderMom"},
 {Id="BossSlendrina",Kind="BossSlendrina",Asset="Slendrina",Skinned="Slendrina_Skinned",Family="Slendrina",Name="bossSlendrina"},
 -- 5. Parasitown
 {Id="BossDredge",Kind="BossDredge",Asset="Dredge",Family="Dredge",Name="roadName_Dredge"},
 {Id="BossViscera",Kind="BossViscera",Asset="AdaptedViscera",Family="AdaptedViscera",Name="roadName_AdaptedViscera"},
 {Id="BossPatient",Kind="BossPatient",Asset="Parasite_Root_Aggressive",Skinned="Parasite_Skinned",Family="Parasite",Name="bossPatient"},
 -- 6. Abandoned cave
 {Id="BossSummoner",Kind="BossSummoner",Asset="PrimitiveSummoner",Family="PrimitiveSummoner",Name="roadName_PrimitiveSummoner"},
 {Id="BossDealer",Kind="BossDealer",Asset="BuckshotDealer_Aggressive",Family="BuckshotDealer",Name="roadName_BuckshotDealer",Floating=true},
 -- the last boss's main grave may still hatch the Chief Physician (RoadConfig.Boss.Main)
 {Id="BossCaveDweller",Kind="BossCaveDweller",Asset="CaveDweller_Aggressive",Skinned="CaveDweller_Skinned",Family="CaveDweller",Name="bossCaveDweller"},
}}
-- Arenas 19-36 (the six locations of 2026-11-18): bosses of the location's own families - there are five families
-- for eighteen arenas, so a family's boss comes back from one location to the next, stronger with the location
-- (RoadConfig.BiomeHealth, Boss.Level). They are named as their families are.
do
 local kinds={PaleWatcher="BossWatcher",PaleGrinner="BossGrinner",Longfinger="BossLongfinger",BlindCrawler="BossCrawler",FloatingGrin="BossFloatingGrin",
  Shackler="BossShackler",Mannequin="BossMannequin",Doughboy="BossDoughboy",Twinfang="BossTwinfang",Riftling="BossRiftling",Hollownaut="BossHollownaut",Starmite="BossStarmite"}
 for _,row in {
  {"PaleWatcher","Shackler","PaleWatcher"}, -- 7. SCP prison
  {"Longfinger","Mannequin","Longfinger"}, -- 8. Shopping mall
  {"PaleGrinner","Doughboy","PaleGrinner"}, -- 9. Pizzeria
  {"BlindCrawler","Twinfang","BlindCrawler"}, -- 10. Zoo
  {"FloatingGrin","Riftling","FloatingGrin"}, -- 11. Distorted reality
  {"Hollownaut","Starmite","Hollownaut"}, -- 12. Dark space
 } do
  for _,family in row do
   local k=#R.Bosses+1
   table.insert(R.Bosses,{Id="Boss"..family..k,Kind=kinds[family],Asset=family.."_Aggressive",Family=family,Name="roadName_"..family,Floating=(family=="FloatingGrin" or family=="Riftling") or nil})
  end
 end
end
-- A flat list of every road variant, for code that needs to look one up by id.
R.Pool={}
for _,pair in R.Districts do for _,v in pair do table.insert(R.Pool,v) end end
-- Picks one of the location's kinds, never the same twice in a row, so every kind shows up.
function R.Roll(rng,last,district)
 local pool=R.Districts[math.clamp(district or 1,1,#R.Districts)]
 local n=rng:NextInteger(1,#pool)
 if pool[n].Id==last and #pool>1 then n=n%#pool+1 end
 return pool[n]
end
-- How many ordinary monsters a location's stretch of road keeps: one every Every studs, four at the least.
-- 2026-11-29 (owner: "let us try cutting the number of enemies in the ruins 1.3 times. But speed their coming back
-- up"): one every 71.5 studs - it was 55 - and a killed one is back in 8 to 15 seconds, not 12 to 22
-- (RoadConfig.Population): fewer on the road at once, about as many to kill in a minute as there were.
R.Every=55*1.3
function R.Count(length) return math.max(4,math.ceil(length/R.Every)) end
function R.Near(s,runners,toRoad,radius)
 for _,r in runners do local distance=toRoad(r.pos);if math.abs(distance-s)<=radius then return true end end
 return false
end
return R
