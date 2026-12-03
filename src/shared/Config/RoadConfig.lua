-- Six progressively longer biomes. Recommendations are progression points, not studs/second.
-- Locations v4 (owner, 2026-11-12): each location = a regular stretch with graves and its two monster kinds, then an
-- arena with the location's boss asleep on its hoard of graves (Boss, below).
local Progression=require(script.Parent.RoadProgression);local Zone=require(script.Parent.ZoneConfig)
local MonsterRules=require(script.Parent.Parent.RoadMonsterRules)
local config={
 Width=140,Length=Progression.Length,Dir=Vector3.new(0,0,1),Rim=Zone.Island.Radius-Zone.Boundary.Inset-.5, -- the island wall (208 until 2026-11-14, when the island grew for the cemeteries)
 GateLine=5,
 Hold=1.5,Respawn=40,DropBelow=-8,Hearts=5,
 -- The treadmill trains hearts too (owner, 2026-11-20: "let the treadmill train the player's HP besides the speed -
 -- playing became hard at once, the mobs one-shot"). Every step on it adds to d.healthPoints what it adds to the
 -- speed (a profile from before starts with its speed points), and the hearts a runner has on the road are
 -- Hearts + HeartLog * log10(1 + points / HeartDivisor), whole ones, at most MaxHearts (RoadRules.Hearts): 5 at the
 -- start, 8 at the second location's speed (10K), 11 at the fourth's, 15 at the cave's (2.5M), 20 at the twelfth's
 -- (160M). A bite still takes what it took: with two hearts a bite, that is six bites at the fourth location where
 -- it was three, ten at the twelfth.
 HeartLog=3,HeartDivisor=900,MaxHearts=25,
 -- The most hearts one blow may take (owner, 2026-11-17: "Slendrina one-shots the player at any distance"). From
 -- the fourth location a blow is doubled by BiomeDamage and again by Boss.DamageMult: her charge took 6 hearts of 5,
 -- and at night her scream too. Now a full-hearted runner always survives one hit, whatever the multipliers.
 MaxBlow=3,
 -- Hits a runner takes are at least HitGrace apart (owner, 2026-11-18: "the damage registration problem again -
 -- bosses from Granny on hit from some unreal range"). Measured at Granny's: a boss and its summoned pack biting in
 -- the same instant took 7 to 9 hearts in one moment, some 13 a second; now those are one hit. (The other half was the
 -- picture: a charging boss was drawn up to 27 studs behind where it really was - MutantVisuals.) A boss's own bite
 -- reaches BossBite of what its size would give (it reached 10 studs from Granny's middle, 12 at the last boss's).
 HitGrace=.5,BossBite=.75,
 -- Where a runner is taken to be (owner, 2026-11-18: "at high speed the mobs eat as if from afar"). The server
 -- learns of a runner's place late, and the runner sees the hit later still: measured in Studio, with no ping at
 -- all, a bite that needs 6 to 7 studs landed while the monster was 13 to 26 studs behind a runner going 72 studs a
 -- second (and was drawn 16 to 36 behind: MutantVisuals follows fast monsters closer now too). So the monsters
 -- aim at where the runner will have got to: their place plus their speed over Base + Ping x their ping seconds
 -- (at most Max seconds and Studs studs; nothing under MinSpeed).
 Lead={Base=.1,Ping=1,Max=.35,Studs=40,MinSpeed=20},
 -- Who says whether a blow landed (owner, 2026-11-23: "the mobs seem to attack the air and the damage comes to
 -- me", "they hit you when you are on the other side of the arena", "very strong desyncs"). The guess above is
 -- right only for a runner who keeps straight on: with the first Lead (up to .4 s, 45 studs) a runner going 107
 -- studs a second was taken to be up to 43 studs from where they were the moment they turned or slowed, and the
 -- blow landed there - a bite from a monster 30 studs away, a slam across the arena. No guess on the server can be
 -- right at these speeds, so a moving runner (MinSpeed studs a second and more) is asked: the server offers the
 -- blow when they may be in it - within its radius plus their speed over Window + their ping seconds (at most
 -- MaxWindow) plus Margin studs - and their own client answers that it landed if, within Watch seconds, they are
 -- within the radius plus Slack studs of the monster as it is drawn on their screen (a bite, a catch, a charge, a
 -- scream) or plus GroundSlack of the marked ground (a slam). No answer within Answer seconds is a miss; a bite
 -- that missed is offered again every Again seconds while the monster is on them. A runner standing still is
 -- judged by the server as before - but a charge that hits them lands when their own screen shows it reach them,
 -- or Sure seconds on at the latest (a charging monster is drawn a tenth of a second behind: the heart went while
 -- it was still 8 to 14 studs off). (A cheat that never answers is not hurt while it keeps moving: the price of
 -- hits that are fair to everyone else.)
 Judge={MinSpeed=8,Window=.3,MaxWindow=.6,Margin=4,Watch=.25,Slack=3,GroundSlack=1,Answer=1.5,Again=.2,Sure=.35},
 -- A far move waits up to StreamWait seconds for the place it leads to to reach the client (RoadService send).
 StreamWait=3,
 Bat={Range=8,Cooldown=1.2},
 -- Traps catch only someone else carrying a grave: Stun s, and the grave drops (monsters walk over them; the owner
 -- tried traps on monsters on 2026-11-13 and took it back).
 Trap={Price=100,MaxStock=10,MaxPlaced=3,Arm=1.25,Lifetime=60,Radius=2.6,Stun=1.5,Spacing=7},
 DropLifetime=180,MaxDrops=32,
 Carry={Wooden=.9,Stone=.85,Marble=.8,Golden=.75,Emo=.74,Military=.73,Ghost=.72,Lunar=.7},
 Spots={},Imps={},NightOnly={Lunar=true},
 -- the locations' mini cemeteries (filled in below): centre X studs off the road's middle, Radius to the fence, the
 -- graves in a ring of radius Ring, Gap studs short of where the boss arena opens onto the road
 Graveyard={X=38,Radius=15,Ring=8.5,Gap=6},Graveyards={},
 -- Locations 7-12, balanced on 2026-11-18 (owner: "balance of locations 7-12") to carry on the curve of the first
 -- six, measured as the time the gun earned in a location needs there without upgrades: a plain monster 1.5 s in
 -- the cave, 1.8 to 2.8 s in 7-12 (it came out 2 to 5 s at first); a slammer 4.6 s, then 5.2 to 8.2 (was 6 to 15);
 -- a boss 75 s, then 83 to 142 (was 94 to 258). A bite takes two hearts there as in 4-6 (three at first: two bites
 -- sent a runner back to the gate, ten thousand studs away). Wind-ups stay as long as the cave's, .31 s for a charge
 -- (Pace and Boss.Level.Windup; they had come down to .22 s).
 BiomeScale={1,1.12,1.25,1.4,1.55,1.75,1.2,1.25,1.3,1.35,1.4,1.45}, -- (7-12: the five new families are tall as they come)
 BiomeHealth={1,1.5,2.2,3.2,4.5,6,7,8,10,13,14,16.5},
 BiomeDamage={1,1,1,2,2,2,2,2,2,2,2,2},
 Announce={Marble=true,Golden=true,Emo=true,Military=true,Ghost=true,Lunar=true},
 -- Boss of every arena: Respawn s after a defeat it is back (asleep) and its main grave locks again.
 -- Kind is kept for the final boss (the Chief), whose grave hatches the DeerChief.
 -- Harder since 2026-11-13: HealthMult and DamageMult on top of the location's; below Enrage.At of its health a boss
 -- turns red, moves Enrage.Speed times faster and attacks Enrage.Rate times as often. After a win a portal home stands
 -- in the pocket for PortalSeconds, for everyone who hit the boss.
 -- Sleeping bosses (owner, 2026-11-13: "like Steal the Egg"): a boss sleeps in the middle of its arena on a hoard of
 -- Hoard.Count graves in a ring Hoard.Radius round it. Dig one up and it wakes (Chase.Wake s of roaring) and runs
 -- after the thief at Chase.Speed times its location's monster speed, all the way to the ruins gate; if it gets within
 -- Chase.Catch of them they die and the grave goes back. It gives up Chase.GiveUp s after the chase ends and is back
 -- asleep in its bed. Hit it instead and its arena shuts on everyone inside: the fight goes on until it or they fall.
 -- The main grave (Main[i]) stands caged Hoard.MainBehind behind its bed (at the back of the arena), locked until it
 -- falls and then only for its winners.
 Boss={Kind="Chief",Respawn=15,AfterWin=15, -- back 15 s after a win, winners left in the arena go home (2026-11-14; was 90)
 Leash=6,RegenAfter=4,RegenRate=.12,
  -- Harder again on 2026-11-15 (owner: "the boss fights are too easy and don't match their level"): HealthMult 5
  -- (was 2.4), and by location (Level) a boss attacks more often (Rate divides its cooldowns), telegraphs for less
  -- (Windup), moves faster (Speed) and calls in its location's monsters (Summon of them at a time, up to Minions).
  -- An enraged boss is 1.25x as fast (was 1.35x: it is faster to begin with now).
  -- The summoned monsters are most of the danger, and meant to be (owner, 2026-11-16, when they had been taken out
  -- for a few hours: "don't remove the summon, it was a very cool feature; and don't lower the damage, that is the
  -- point of the difficulty"). Measured that day with a runner circling the arena: the boss's own attacks never
  -- reach him from afar; the hearts he loses far from the boss are the summoned monsters' bites (two hearts every
  -- half second at the fourth boss, of five). "Damage from the other end of the arena" is them, not the boss's hit
  -- registration.
  -- HealthMult 3.5 since the finisher became one a fight (below): it was 5 with three finishers taking .45 of it,
  -- so there is as much to shoot off as before.
  HealthMult=3.5,DamageMult=1.5,Enrage={At=.5,Speed=1.25,Rate=1.6},PortalSeconds=15,
  Level={Rate={1.15,1.3,1.45,1.6,1.8,2,2.05,2.1,2.15,2.2,2.25,2.3},Windup={1,.95,.9,.85,.8,.75,.77,.79,.8,.82,.84,.86},Speed={1.05,1.08,1.1,1.12,1.15,1.18,1.2,1.2,1.22,1.22,1.25,1.25},Summon={0,1,2,2,3,3,3,3,3,3,3,3},Minions={0,2,3,4,5,6,6,6,6,6,6,6},SummonEvery=16},
  -- A summoned monster's bite is seen coming (owner, 2026-11-16: "add a visible wind-up before the bite, the damage
  -- as it is"): for Windup s before it bites it flares red and rears, still coming on; the bite lands if its prey is
  -- then within Reach times its usual reach, and misses otherwise. What a bite costs and how often it comes are the
  -- road's own (BiteEvery, the location's damage).
  MinionBite={Windup=.45,Reach=1.25},
  -- Stagger and finisher (owner, 2026-11-15: "at some point the boss is stunned and you finish it like in an AAA
  -- game, for big damage"): when its health falls to each of At (parts of the whole) the boss drops to its knees for
  -- Window s with a pulsing target on it; a fighter within Reach studs who taps it plays the finisher - the shovel
  -- drawn from behind the back and driven into its head - Finisher.Seconds long, the blow landing Impact s in for
  -- Damage of its whole health (the last one kills). Nobody hurts the finisher meanwhile. Left alone, the boss gets
  -- up after Window; either way the next stagger is at least Gap s away, and every time it gets up it is Phase
  -- quicker to attack.
  -- The same day (owner: "not cinematic; I'd like it like a Dead by Daylight kill; and nobody should go on shooting
  -- once the monster is down"): a staggered boss can't be shot, only finished, from within Reach. Then (owner: "I've
  -- put animations in the project folder, let's try them", with The Legion's memento mori for the look) the finisher
  -- became real animation clips (shared/Clips, from the owner's files): the player walks up to the boss's front
  -- (Walk s), stands Stand studs off its bulk and plays Clips in turn (each starts At s in) with the shovel held as a
  -- blade. Hits are the moments the blade lands (the boss shudders, sparks fly); the one at Impact does the Damage.
  -- Once a fight since the evening of 2026-11-15 (owner: "make the finisher less frequent"; it was at .7, .4 and
  -- .12): the boss goes down once, at a fifth of its health, and the finisher is the kill.
  -- 2026-11-16 (owner: "the Finish button must show from further away - now only from a certain distance; and let
  -- the boss still be killable by shots, the damage just registering smaller"): the target shows, and works, from
  -- Reach studs (was 28) - from further than Run.Free the finisher begins with a run-up, (distance - Free) / Speed s
  -- of it, Max at most, before the usual walk; and a boss on its knees takes Shots of any damage (it took none),
  -- except while someone is finishing it.
  Stagger={At={.2},Window=8,Gap=5,Reach=90,Phase=.15,Shots=.35,Run={Free=16,Speed=50,Max=1.5}},
  -- Heavy (owner, the same day: "I found an animation pack: a heavy 4-hit combo") is Sword_Heavy_Combo of Quaternius'
  -- Universal Animation Library 2 (CC0): four heavy blows .47, 1.18, 1.85 and 2.63 s in, the last an overhead chop,
  -- stepping in at each (its eleven studs of travel are scaled to four: finisher_clips.py). The two clips tried
  -- before it ("Thrust Slash", "Sword slicing another person") are no longer used.
  -- Kinds (owner, that evening: "add other finishers; the most important - one of them must be with a chainsaw"):
  -- the server picks one each time - a player's first is First, after that any but the one they did last - and
  -- names it in the player's and the boss's FinisherKind attribute (Finisher.Of reads it, at the foot of this file).
  -- Each has its own Seconds, Walk, Stand (and Side: studs to the boss's right of its head, for one that would
  -- pass beside it - none does now), Hits and Impact; Damage is the same for all.
  --   Heavy     the four-hit combo above
  --   Flurry    Sword_Dash - a rush of four studs with a cut .33 s in - from further off, then on the spot
  --             Sword_Regular_Combo: four quick cuts .23, .73, 1.2 and 1.57 s in, the last the Impact (its travel
  --             scaled to one stud). The other way round, the dash ran through the boss's arm.
  --   Chainsaw  not clips: a coded two-hand pose (ShovelMotion, CombatPose.SawPose) with the saw of ChainsawModel.
  --             Saw times: Draw it comes into the hand, Pull the starter cord (it catches on the last), Raise,
  --             Plunge, Cut it is in the head and grinding (a hit every .35 s), Rip it is torn out (the Impact),
  --             Hold raised, Lower.
  -- 2026-11-16 (owner: the shovels became seven melee weapons, "each must have finisher animations of its own, two
  -- each"): fourteen Kinds, two a weapon (ShovelConfig.<weapon>.Finishers; Tool names the weapon back). The server
  -- takes the equipped weapon's first, then its other, turn about. What a kind is made of (ShovelMotion plays it):
  --   Saw     the chainsaw's coded two-hand poses: SawPlunge (the 2026-11-15 one: started, raised, driven down into
  --           the head, ground in, torn out) and SawSweep (Style="Sweep": drawn back flat and cut across the head
  --           from the side)
  --   Clips   entries in turn, each from its At: a clip of shared/Clips (Rate, From, Hold={clip time, seconds},
  --           Grip: "Reverse" the blade point down from the fist, "Point" straight on from the forearm - a stab),
  --           or Code - "spin" (the swing's spin, Turns in Seconds), "flourish" (the butterfly knife flipped in
  --           front of the chest)
  --   Moves   carry the body besides: Forward/Side studs from From to To, Up the top of a jump
  --   Engine  {from, to}: the chainsword's engine runs; Soft {from, to}: hits in it are the grinding's, a thud each
  -- The clips are the animation pack's (Quaternius' Universal Animation Library 1 and 2, CC0; finisher_clips.py):
  --   Heavy the four-hit combo; Dash a rush with a cut; Combo four quick cuts; SlashA, SlashB its first two cuts
  --   alone; Reap a wide cut with a step in; Chop an overhead chop (a loop); Overhand a throw's wind-up and slam;
  --   Lunge a low rush (the pack's shield dash, mirrored to the right hand); Cross a straight punch - a
  --   stab, the weapon held point on; Hook an uppercut (HookRec: back up from it); Leap, Jump a crouch
  --   and spring (the pack has no height in them: Moves lift the body), LeapLand the landing; Roll a dive roll.
  -- Hits are worked out from the clips (the right hand at its fastest); the one at Impact kills.
  Finisher={Damage=.25,Kinds={
   SawPlunge={Tool="Chainsaw",Seconds=5.7,Walk=.8,Stand=4.5,Saw={Draw=.3,Pull={.98,1.3},Raise=1.6,Plunge=2.15,Cut=2.4,Rip=4.25,Hold=4.65,Lower=5.25},Soft={2.4,4.45},Hits={2.4,2.75,3.1,3.45,3.8,4.15,4.5},Impact=4.5},
   SawSweep={Tool="Chainsaw",Seconds=5.2,Walk=.8,Stand=4.4,Saw={Style="Sweep",Draw=.3,Pull={.95},Raise=1.3,Plunge=1.85,Cut=2.1,Rip=3.6,Hold=4,Lower=4.6},Soft={2.1,3.55},Hits={2.1,2.4,2.7,3,3.3,3.6},Impact=3.6},
   ScytheWhirl={Tool="Scythe",Seconds=5,Walk=.8,Stand=5.5,Clips={{Code="spin",At=.8,Seconds=2.1,Turns=3},{Name="Reap",At=3}},Hits={1.03,1.7,2.31,3.42},Impact=3.42},
   ScytheDescend={Tool="Scythe",Seconds=4.6,Walk=.8,Stand=6.8,Clips={{Name="Reap",At=.8},{Name="Leap",At=1.95},{Name="LeapLand",At=3.05}},Moves={{From=2.35,To=3.1,Up=6,Forward=.3}},Hits={1.22,3.1},Impact=3.1},
   KatanaFlurry={Tool="Katana",Seconds=4.2,Walk=.8,Stand=8,Clips={{Name="Dash",At=.8},{Name="Combo",At=1.6}},Hits={1.13,1.83,2.33,2.8,3.17},Impact=3.17},
   KatanaIai={Tool="Katana",Seconds=4.6,Walk=.8,Stand=4.6,Side=3.2,Clips={{Name="SlashA",At=.8},{Name="SlashB",At=1.3},{Name="Lunge",At=1.95,Hold={.02,1.25}}},Moves={{From=1.95,To=2.2,Forward=9}},Hits={1.03,1.57,2.08,3.2},Impact=3.2},
   SwordHeavy={Tool="Chainsword",Seconds=4.7,Walk=.8,Stand=6,Clips={{Name="Heavy",At=.8}},Engine={.5,4.2},Hits={1.27,1.98,2.65,3.43},Impact=3.43},
   SwordImpale={Tool="Chainsword",Seconds=5,Walk=.8,Stand=5.6,Clips={{Name="Reap",At=.8},{Name="Cross",At=2,Grip="Point",Hold={.3,1.6}}},Engine={.5,4.3},Soft={2.3,3.85},Hits={1.22,2.3,2.6,2.9,3.2,3.5,3.9},Impact=3.9},
   DaggerStabs={Tool="Dagger",Seconds=4.1,Walk=.8,Stand=4.6,Clips={{Name="Cross",At=.8,Rate=1.5,Grip="Point"},{Name="Cross",At=1.4,Rate=1.6,Grip="Point"},{Name="Cross",At=1.95,Rate=1.8,Grip="Point"},{Name="Hook",At=2.5,Grip="Point"},{Name="HookRec",At=3.05,Grip="Point"}},Hits={1,1.59,2.12,2.77},Impact=2.77},
   DaggerPlunge={Tool="Dagger",Seconds=4.2,Walk=.8,Stand=4.5,Clips={{Name="Jump",At=.8},{Name="Overhand",At=1.65,Grip="Reverse",Hold={.42,.9}}},Moves={{From=1.2,To=2.05,Up=5,Forward=1.2}},Hits={2.05,2.4,2.75},Impact=2.75},
   ButterflyFlourish={Tool="Butterfly",Seconds=4.3,Walk=.8,Stand=5.4,Clips={{Code="flourish",At=.8,Seconds=1,Flips=2},{Name="SlashA",At=1.8},{Name="SlashB",At=2.25},{Name="Hook",At=2.85,Grip="Point"},{Name="HookRec",At=3.4,Grip="Point"}},Hits={2.03,2.52,3.12},Impact=3.12},
   ButterflyRoll={Tool="Butterfly",Seconds=4.6,Walk=.8,Stand=9.4,Clips={{Name="Roll",At=.8},{Name="Hook",At=2.2,Grip="Point"},{Name="Cross",At=2.75,Rate=1.6,Grip="Point"},{Name="Cross",At=3.3,Rate=1.6,Grip="Point"}},Hits={2.47,2.94,3.49},Impact=3.49},
   PickMining={Tool="Pickaxe",Seconds=4.9,Walk=.8,Stand=5.2,Clips={{Name="Chop",At=.8,From=.45},{Name="Chop",At=1.28},{Name="Chop",At=2.2},{Name="Chop",At=3.12,Hold={.27,.8}}},Hits={1.53,2.45,3.37},Impact=3.37},
   PickSpike={Tool="Pickaxe",Seconds=4.5,Walk=.8,Stand=5.6,Clips={{Name="Reap",At=.8},{Name="Overhand",At=2.05,Hold={.42,.9}}},Hits={1.22,2.45},Impact=2.45},
  }},
  Hoard={Count=3,Radius=30,Respawn=60,MainBehind=84}, -- the main grave's cage stands at the back of the arena (2026-11-14; was 18)
  -- Faster since 2026-11-14 (owner: "at speed 240 I simply outrun it"): 1.1x the location's monster speed (was .95),
  -- so only a runner trained well past the location's recommended speed gets away; a shorter roar (1 s, was 1.6).
  -- Caught with one of its graves (owner, 2026-11-18: "it should not kill - it takes 1 HP and hits; as with the
  -- players' melee weapons, the player flies off; the stronger the monster, the further"; and "the grave must fall -
  -- the boss knocks it out, it stays where the boss hit the player"): Hit - one heart, the grave dropped on the spot,
  -- a knock-down of Seconds and a flight of Distance[location] studs away from the boss; the boss goes back to bed,
  -- and cannot hit the same player again for Again seconds (the knock-down and the immunity after it).
  Chase={Wake=1,Speed=1.1,Catch=4,GiveUp=4,Stuck=1.2,Hop=16,Hit={Seconds=1,Again=4,Distance={16,20,24,28,34,40,44,48,52,56,60,64}}},
  Main={{Kind="Marble"},{Kind="Golden"},{Kind="Golden"},{Kind="Lunar"},{Kind="Lunar"},{Kind="Lunar",Chief=.15},{Kind="Lunar"},{Kind="Lunar"},{Kind="Lunar"},{Kind="Lunar"},{Kind="Lunar"},{Kind="Lunar"}}},
 Night={GraveRolls=2,KillReward=2,Speed=1.12,AttackRate=1.2,Health=1.5,Damage=2},
 -- (RespawnMin, RespawnMax: 12 and 22 until 2026-11-29 - a third fewer monsters stand on the road and each is back
 -- half as soon again: RoadMonsterRules.Count)
 Population={MaxLive=64,SpawnBudget=2,ActiveDistance=430,SpawnJitter=18,RespawnMin=8,RespawnMax=15},
 -- Shoving another player on the road (owner, 2026-11-13): for HitPenalty.Seconds the bully lifts graves HitPenalty.Hold
 -- times slower, and the road's monsters within Provoke.Radius turn on them for Provoke.Seconds. A monster hit by
 -- a shovel turns on whoever hit it the same way.
 HitPenalty={Seconds=30,Hold=2.5},Provoke={Seconds=8,Radius=70},
 ImpRespawn=18,Aggro=100,AggroCarrier=145,BiteRange=4.5,BiteEvery=1.2,ImpsIdleAfter=30,
 -- No slime pools since the road reskin (2026-11-15: the concepts took the green patches out); the slowing stays
 -- ready for any that come back.
 Slime={},SlimeSpeed=.6,
 -- Obstructions, dressed by location (RoadService): logs in the dark forest, wall in the backrooms, wrecked cars in
 -- the city, a broken fence in the village, rubble in Parasitown, timber and rocks in the cave.
 -- (L the location, F how far along it, 0 to 1: S is worked out below, so they keep their places when a location
 -- changes length - the road grew on 2026-11-17)
 Walls={{L=1,F=.33,X=-32,W=26,D=4,Look="Log"},{L=1,F=.56,X=30,W=28,D=5,Look="Log"},{L=2,F=.27,X=30,W=28,D=5,Look="Panel"},{L=2,F=.56,X=-32,W=32,D=4,Look="Panel"},
  {L=3,F=.38,X=-32,W=30,D=4,Look="Cars"},{L=4,F=.2,X=30,W=30,D=4,Look="Fence"},{L=5,F=.21,X=-30,W=28,D=6,Look="Rubble"},{L=5,F=.57,X=30,W=30,D=5,Look="Rubble"},{L=6,F=.18,X=30,W=32,D=5,Look="Timber"},{L=6,F=.56,X=-30,W=30,D=5,Look="Rocks"}},
 -- Hiding bushes: filled in below along every location's regular stretch (never in an arena). BushRadius is the
 -- hiding spot round a clump's middle; a shot or a swing from it gives the runner away for BushReveal seconds.
 Bushes={},BushRadius=4.6,BushReveal=2,BushSpacing=64,
 -- Speed rebalance (owner, 2026-11-17: "with a big speed I still run like a turtle"): the number on screen went
 -- from 900 to millions while the run itself only doubled (25 to 55 studs a second). Now 900 gives 29, 10K 51,
 -- 170K 82, 1M 101, 2.5M 111, up to 160 (it was 16 + 8.8*log10(1+points/100), at most 75). The locations' monsters
 -- run by the same formula (RoadProgression.EnemySpeed), so they keep pace. Pace is how much faster a location
 -- runs than it did: everything a monster does on a clock goes that much quicker with it - its lunge, the wind-up
 -- of every attack, the pause after a blow, the wait between a boss's attacks (owner, the same day: "have you
 -- adapted the monsters and bosses to the speed? their animations take very long now" - at first only the walk and
 -- the lunge were). MaxSpeed 190 and Pace 7-12 since 2026-11-18: the twelfth location runs at 156.
 -- What a location's recommended speed is worth (owner, 2026-11-23: "you need 3 to 4 times the speed the
 -- recommendation says - in the abandoned city it says 40K, I have 233K and they are on me, biting as fast as they
 -- can"; "the backrooms cannot be passed with four times the recommended speed"). The plain monsters ran exactly as
 -- fast as a runner with the recommended points, the points count by logarithm - 233K against 40K is 85 studs a
 -- second against 66 - and a bite slowed the runner by 35% for 2.5 s: 55 against 66, so the monster that bit was on
 -- them again before the slow wore off, and so on to the gate. Measured in the city, running without a shot for
 -- 30 s: 20 bites at 40K, 12 at 233K. Now a location's plain monsters run at MonsterSpeed of that speed (bosses and
 -- their chase keep theirs: RoadService spawnAgent), and a monster that has bitten stands over its bite for
 -- BitePause seconds before it gives chase again. And the slow is not renewed: a bite within HitSlowRest
 -- seconds of the last slow's end costs its hearts but slows nobody (a pack of three kept a runner at the
 -- recommended speed slowed for good - each came back before the others' slow wore off: 20 bites in 30 s in the
 -- backrooms at 10K, with the monsters already at .85).
 -- Measured the same way after: the city at 40K 2 bites, at 233K 2; the backrooms at 40K none.
 MonsterSpeed=.85,BitePause=.8,HitSlowRest=2.5,
 -- 2026-11-28 (owner: "a friend who is playing now has 20M speed, and still the mobs of a location that recommends
 -- 2M catch him. The speed configuration must be reworked so that this does not happen - as in Steal an Egg. The
 -- speed limit must be taken off altogether"). In that map (ServerStorage.UnGroup: Config.WalkSpeedFor,
 -- Steal.spawnGuard) the run grows by the logarithm of the points with no ceiling, a zone's guard runs at .97 of a
 -- runner with the recommended points, and what you carry does not slow you: with the recommended speed you get
 -- away. Here the run grows the same way (steeper: 25 a tenfold against 14), but the grave on the back took 10 to 30%
 -- off the runner and nothing off the monsters: 20M points with a Lunar grave is 93 studs a second, the cave's
 -- monsters (2.5M) run 94 by day and 106 by night. Measured, 30 s for the gate from the cave at night without a
 -- shot: 4 bites. And under the ceiling of 190 nobody could ever have carried a heavy grave out of the last
 -- locations.
 --  * No ceiling: MaxSpeed is gone (RoadRules.Speed).
 --  * CarryFair: whoever chases a runner with a grave is slowed by that grave's share as well (Carry, above) - the
 --    recommended speed is honest with any grave, and a pet that lightens the load is a real head start.
 --  * HitSlowEase: a bite slows a runner the less the further they have outgrown the location - HitSlow at From
 --    times its recommended points and below, up to Slow at To times and above, by the logarithm in between.
 CarryFair=true,HitSlowEase={From=1,To=10,Slow=.92},
 BaseSpeed=16,SlowSpeed=10,SpeedLog=25,SpeedDivisor=400,Pace={1.15,1.5,1.7,1.85,1.95,2.05,2.1,2.15,2.2,2.25,2.3,2.35},StepSeconds=.5,HitSlow=.65,HitSlowDuration=2.5,
 -- Levels 6-7 (2026-11-12) reuse the level-5 model with glowing rails (HouseService.RefreshTreadmill).
 Treadmill={{Rate=3},{Rate=15,Price=5000},{Rate=60,Price=50000},{Rate=300,Price=500000},{Rate=1500,Price=5000000},{Rate=6000,Price=25000000},{Rate=24000,Price=100000000}},
 -- (2026-11-28: by the side fence between the workbench and the cemetery, turned a quarter - Yaw; its console, the
 -- model's -Z end, to the fence. It stood behind the heap at -7, 46, pointing at the gate, since 2026-11-23.)
 TreadmillSpot={X=-46,Z=-10,W=6.4,D=12,Y=-.5,Yaw=90},
}
for _,w in config.Walls do local d=Progression.Districts[w.L];w.S=math.floor(d.From+(d.To-d.From)*w.F) end
local pools={
 {Wooden=90,Stone=10},{Wooden=25,Stone=75},{Stone=65,Marble=35},
 -- Emo, Military and Ghost (2026-11-14) turn up from the village on, more of them further along
 {Stone=15,Marble=60,Golden=20,Emo=5},{Marble=35,Golden=35,Emo=10,Military=7,Ghost=3,Lunar=10},{Golden=45,Emo=10,Military=10,Ghost=8,Lunar=27},
 -- the six locations of 2026-11-18: the same kinds, the rare ones more and more often
 {Golden=42,Emo=10,Military=10,Ghost=8,Lunar=30},{Golden=38,Emo=10,Military=10,Ghost=9,Lunar=33},{Golden=34,Emo=10,Military=10,Ghost=10,Lunar=36},
 {Golden=30,Emo=10,Military=10,Ghost=11,Lunar=39},{Golden=26,Emo=10,Military=10,Ghost=12,Lunar=42},{Golden=22,Emo=10,Military=10,Ghost=13,Lunar=45},
}
-- The hoard round a sleeping boss: the location's best graves.
local arenaPools={
 {Stone=70,Marble=30},{Stone=20,Marble=80},{Marble=60,Golden=40},
 {Marble=20,Golden=70,Emo=10},{Golden=50,Emo=15,Military=10,Ghost=5,Lunar=20},{Golden=30,Emo=12,Military=12,Ghost=11,Lunar=35},
 {Golden=30,Emo=12,Military=12,Ghost=11,Lunar=35},{Golden=28,Emo=12,Military=12,Ghost=12,Lunar=36},{Golden=26,Emo=12,Military=12,Ghost=13,Lunar=37},
 {Golden=24,Emo=12,Military=12,Ghost=14,Lunar=38},{Golden=22,Emo=12,Military=12,Ghost=15,Lunar=39},{Golden=20,Emo=12,Military=12,Ghost=16,Lunar=40},
}
for i,d in Progression.Districts do
 -- The regular stretch: from the location's start to a little before its arena.
 local from,to=d.From,d.ArenaFrom-8
 local length=to-from
 -- One mini cemetery per location (owner, 2026-11-15: "one zone on each location where graves appear, mini cemeteries
 -- like the players' farms; graves appear on the road only there"; they stood one per 180 studs along it that day):
 -- a round purple patch fenced like a farm's, open towards the road's middle, its graves in a ring inside - one per
 -- 180 studs of the location (at least four), from its pool, each back Respawn s after it is taken. The dark
 -- forest's are nearly all wooden, and the tutorial sends a newcomer to the nearest. It stands at the location's end,
 -- just short of the boss, on the side across from its arena (owner, the same day; it stood mid-way before), stepped
 -- back if an obstruction is in the way (RoadArt dresses it).
 -- No mini cemeteries since 2026-11-28 (owner, with a picture of one: "take this off the roads, please; let us go
 -- back to graves simply lying at random on the road, not in these places"): the same number of graves - one per
 -- 180 studs of the location, at least four - each at a place of its own anywhere across the road's width, clear of
 -- the boss arenas, of the obstructions and of each other. The places come from a fixed seed, so the server and
 -- every client agree on them. (config.Graveyards stays empty: RoadArt builds none.)
 local count=math.max(4,math.ceil(length/180))
 local rng=Random.new(9100+i);local taken={}
 for n=1,count do
  local s,x
  for try=1,80 do
   s,x=rng:NextNumber(from+14,to-10),rng:NextNumber(-(config.Width/2-12),config.Width/2-12)
   local free=not Progression.PocketAt(s,x,10)
   for _,w in config.Walls do if math.abs(w.S-s)<w.D/2+8 and math.abs(w.X-x)<w.W/2+8 then free=false end end
   for _,q in taken do if math.abs(q.S-s)<20 and math.abs(q.X-x)<20 then free=false end end
   if free then break end
  end
  table.insert(taken,{S=s,X=x})
  table.insert(config.Spots,{S=s,X=x,Pool=pools[i]})
 end
 -- The sleeping boss's hoard: a ring of graves round its bed (free to steal, if you can outrun it), and behind the
 -- bed the main grave, locked until the boss falls (RoadService).
 local hoard=config.Boss.Hoard
 -- at most three, and never as rare as the boss's own main grave (owner, 2026-11-14)
 local main=config.Boss.Main[i];local order=require(script.Parent.GraveConfig).Order
 local cap=table.find(order,main.Kind);local pool={}
 for kind,w in arenaPools[i] do if table.find(order,kind)<cap then pool[kind]=w end end
 if next(pool)==nil then pool={[order[math.max(1,cap-1)]]=100} end
 -- every one of the location's arenas has its hoard and its main grave (Guard and Arena are the arena's number in
 -- Progression.Arenas, Location the location's); only the last boss's main grave may hold the Chief
 for _,k in d.Arenas do
  local pa=Progression.Arenas[k]
  for n=1,hoard.Count do
   local t=(n-.5)/hoard.Count*math.pi*2
   table.insert(config.Spots,{S=pa.PocketS+math.sin(t)*hoard.Radius,X=pa.PocketX+math.cos(t)*hoard.Radius,Pool=pool,Guard=k,Location=i,Respawn=hoard.Respawn})
  end
  table.insert(config.Spots,{S=pa.PocketS+pa.DirS*hoard.MainBehind,X=pa.PocketX+pa.DirX*hoard.MainBehind,Pool={[main.Kind]=100},Arena=k,Location=i,Main=true,Chief=pa.Slot==#d.Arenas and main.Chief or nil})
 end
 local enemies=MonsterRules.Count(length)
 for n=1,enemies do
  table.insert(config.Imps,{S=from+length*(n-.3)/(enemies+.5),X=n%2==0 and 24 or -24,Kind="Imp",Speed=14,Biome=i,RandomVariant=true,MinS=from+12,MaxS=to-4})
 end
 -- a boss in each arena (Boss is the arena's number, Biome the location's)
 for _,k in d.Arenas do
  local pa=Progression.Arenas[k];local boss=MonsterRules.Bosses[k]
  table.insert(config.Imps,1,{S=pa.PocketS,X=pa.PocketX,Kind=boss.Kind,Speed=14,Biome=i,Boss=k,Variant=boss})
 end
end
-- Bushes: every BushSpacing studs, on the first of four lanes that keeps clear of graves, logs and slime.
local function clear(s,x)
 if Progression.PocketAt(s,x,8) then return false end -- not on a boss arena's part of the road (2026-11-15)
 for _,q in config.Spots do if math.abs(q.S-s)<16 and math.abs(q.X-x)<14 then return false end end
 for _,g in config.Graveyards do if Vector2.new(g.S-s,g.X-x).Magnitude<g.Radius+8 then return false end end
 for _,q in config.Walls do if math.abs(q.S-s)<q.D/2+10 and math.abs(q.X-x)<q.W/2+8 then return false end end
 for _,q in config.Slime do if s>q.From-10 and s<q.To+10 and math.abs(q.X-x)<q.Width/2+8 then return false end end
 return true
end
local lanes={-48,20,-16,50}
for i,d in Progression.Districts do
 local n,s=0,d.From+48
 while s<d.ArenaFrom-34 do
  n+=1
  for k=0,#lanes-1 do local x=lanes[(n+k-1)%#lanes+1];if clear(s,x) then table.insert(config.Bushes,{S=s,X=x,District=i});break end end
  s+=config.BushSpacing
 end
end
-- The finisher a player or a boss is in: the kind named by their FinisherKind attribute (SawPlunge without one).
local finisher=config.Boss.Finisher
function finisher.Of(holder) return finisher.Kinds[holder and holder:GetAttribute("FinisherKind") or ""] or finisher.Kinds.SawPlunge end
return config
