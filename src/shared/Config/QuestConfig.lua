-- Daily quests. Each player gets one quest from each slot per UTC day: easy, middling, tough.
-- Goal and reward are fixed when picked, so earning more during the day never moves the goalposts.
-- Needs names a context flag from QuestService: a quest the player cannot do today is never offered.
return {
 DaySeconds=86400,
 -- 2026-11-29 (owner: "the quests ... are not interesting now" - five new kinds, their texts agreed the same day):
 --   ruins  kill monsters in the ruins, 15 - 125 by stage      train  five minutes of training on the treadmill
 --   boss   beat a boss                                         tier   dig up a monster of a named rarity or
 --   merge  merge monsters, 1 - 2 (offered only while three            better - the rarity by stage (StageTier)
 --          of a kind are there to merge)
 -- and the three that asked for nothing but waiting are no longer offered: time, dawn, and rare - which tier
 -- replaces. (They stay in Quests below: a quest of the day already picked is read by them until the day ends.)
 -- The treadmill one is five minutes, not the three first thought of: its agreed words end in "минут".
 Slots={{"dig","road","train"},{"earn","merge","upgrade","tier"},{"ruins","boss","kill","hatch"}},
 -- Seconds of the farm's income, per slot. Owner, 2026-11-24: "the quests are very weak (in rewards)" - they paid
 -- one, three and five minutes of income and never more than 5M, which a grown farm earns in a few minutes. Now
 -- five, ten and twenty minutes (the store's smallest bag of zombucks is thirty), with no ceiling a farm can reach;
 -- and all three done bring more graves, better ones sooner, and mutagen with them (Bonus).
 Rewards={{Seconds=300,Min=1000},{Seconds=600,Min=3000},{Seconds=1200,Min=8000}},
 RewardMax=1e15,
 Rev=4, -- quests picked under older rewards are picked again (QuestRules.valid)
 HatchMinIncome=10,
 Quests={
  dig={Event="dig",Goal=3,PerStage=1},
  plant={Event="plant",Goal=3},
  road={Event="road",Goal=2,PerStage=.5},
  time={Event="time",Goal=600,Display=60}, -- counted in seconds, shown in minutes
  earn={Event="earn",IncomeSeconds=300,GoalMin=500,GoalMax=50000000},
  dawn={Event="dawn",Goal=1},
  upgrade={Event="upgrade",Goal=1,Needs="canUpgrade"},
  kill={Event="kill",Goal=6,PerStage=2,Needs="hasField"},
  rare={Event="rare",Goal=1},
  hatch={Event="hatch",Goal=1,Needs="canHatch"},
  ruins={Event="ruinKill",Goal=15,PerStage=10},
  boss={Event="boss",Goal=1},
  merge={Event="merge",Goal=1,PerStage=.1,Needs="canMerge"},
  train={Event="train",Goal=300,Display=60}, -- counted in seconds on the treadmill, shown in minutes
  -- StageTier: the rarity asked for, by the player's stage - what that location's graves give now and then, not always
  tier={Event="digTier",Goal=1,StageTier={2,3,4,4,5,5,5,5,6,6,6,6}},
 },
 -- 2026-11-29 (owner: "the quests ... do not match the player's progress"): what a quest asks and what all three
 -- bring go by the player's stage - the last location their speed is enough for, 1 to 12 (RewardConfig.Stage).
 -- PerStage: that much more of the goal for every stage after the first (dig 3 - 14 monsters, bring 2 - 7 graves,
 -- shoot 6 - 28 raiders; they were 3, 3 and 6 for everybody). The goals in zombucks and the rewards go by income,
 -- as before. New kinds of quest wait for the owner's word on their texts.
 -- All three done: graves of the stage's good kind (RewardConfig.StageGrave; Counts of them by stage) and mutagen -
 -- Mutagen and what Kills kills in that location would drop (10 for a newcomer, 35 in space). It went by income:
 -- stone, marble, golden or one lunar grave and 2 to 8 mutagen.
 Bonus={Counts={3,3,2,2,2,2,2,2,2,2,1,1},Mutagen=5,Kills=5},
}
