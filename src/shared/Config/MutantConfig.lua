-- Four waves deliberately capped: 15, 50, 85, 120 seconds (the uncapped formula also gives 155).
-- Attacks (road): Shape says how it lands.
--   Self    a slam around the monster itself          Target  a blast where the runner stood at the wind-up
--   Volley  Count blasts scattered round the runner   Dash    a leap/charge along a line, hits what it touches
--   Scream  a wide shock round the monster, slows     Summon  calls Count of its location's monsters
-- Damage is in hearts before the location multiplier (RoadConfig.BiomeDamage). Fx is the client effect.
return {
 DefaultType="Imp", ServerLimit=14, FirstWave=15, WaveInterval=35, WavesPerNight=4,
 FieldPerExtra=4, MaxPerFarmWave=3, Poll=.1, SpawnMin=45, SpawnMax=60, SpawnSide=12,
 SpawnSeconds=1, JumpSeconds=.35, JumpDistance=4, BiteSeconds=8, StunSeconds=40,
 -- (RewardMin, RewardMax: 25 and 5,000 until 2026-11-29 - the monsters' income grew five times, ZombieConfig)
 TheftFraction=.05, TheftIncomeSeconds=60, RewardIncomeSeconds=10, RewardMin=125, RewardMax=25000,
 GuardInterval=2, GuardDamagePerTier=8, FleeSeconds=3, AnimateDistance=130,
 RootHeight=6, HitboxSize=Vector3.new(5,12,5), AlarmGap=10,
 -- Who raids the farms at night (owner, 2026-11-12: "not only cultists"): every raider bites the same way; Kind sets
 -- its health and speed (Types), Weight how often it comes.
 FarmRaiders={
  {Id="CultistNormal",Asset="Cultist_Normal",Family="Cultist",Kind="Imp",Weight=3},
  {Id="Deer",Asset="Deer_Root_Aggressive",Family="Deer",Kind="Imp",Weight=2},
  {Id="Stalker",Asset="Stalker_Root_Aggressive",Family="Stalker",Kind="Leaper",Weight=2},
  {Id="Verity",Asset="Verity_Root_Aggressive",Family="Verity",Kind="Imp",Weight=2},
  {Id="CaveDweller",Asset="CaveDweller_Aggressive",Family="CaveDweller",Kind="Imp",Weight=1},
  {Id="Parasite",Asset="Parasite_Root_Aggressive",Family="Parasite",Kind="Bubble",Weight=1},
 },
 Types={
  Imp={Health=30,Speed=14,Model="Cultist_Normal",Color=Color3.fromHex("B3123F")},
  Spitter={Health=55,Speed=12,Model="Cultist_Hunter",Color=Color3.fromHex("7D448E"),Range=40,Windup=.65,Cooldown=2.8,Radius=3,
   Attacks={{Name="Shot",Shape="Target",Range=40,Windup=.65,Cooldown=2.8,Radius=3,Fx="HunterShot"}}},
  Bubble={Health=90,Speed=11,Model="Cultist_Parasite",Color=Color3.fromHex("C95B90"),Range=8,Windup=1,Cooldown=3.5,Radius=8,
   Attacks={{Name="Slam",Shape="Self",Range=8,Windup=1,Cooldown=3.5,Radius=8,Fx="Slam"}}},
  Leaper={Health=40,Speed=14,Model="Stalker_Root_Aggressive",Color=Color3.fromHex("5F6B8C"),
   Attacks={{Name="Leap",Shape="Dash",Range=24,MinRange=7,Windup=.55,Cooldown=3.4,Radius=4.5,Speed=58,Distance=26,Fx="Leap"}}},
  Thrower={Health=45,Speed=12,Model="Stalker_Farmer_Aggressive",Color=Color3.fromHex("8C6A3F"),
   Attacks={{Name="Throw",Shape="Target",Range=34,MinRange=6,Windup=.8,Cooldown=3,Radius=4,Fx="Throw"}}},
  -- Bosses: one per location, kept inside its amphitheatre (RoadService). Scale multiplies the location's size,
  -- SpeedFactor the location's enemy speed; RewardMult multiplies the usual kill reward, paid to everyone who hit it.
  BossHorned={Boss=true,Health=420,Speed=12,Scale=1.55,SpeedFactor=.78,RewardMult=12,Model="Deer_Assassin_Aggressive",Color=Color3.fromHex("6B4A33"),
   Attacks={
    {Name="Charge",Shape="Dash",Range=46,MinRange=12,Windup=1,Cooldown=5,Radius=6,Speed=62,Distance=56,Damage=2,Fx="Charge"},
    {Name="Slam",Shape="Self",Range=12,Windup=1,Cooldown=4,Radius=13,Damage=2,Fx="Slam"},
   }},
  -- The first two bosses of every location (2026-11-17): the location's other families, a little weaker than its
  -- last one, with attacks put together from the same shapes. (BossSiren, BossDealer and BossPriest's ways, written
  -- for earlier line-ups, serve the Siren Head, the Dealer and the Summoner.)
  BossVerity={Boss=true,Health=300,Speed=12,Scale=1.5,SpeedFactor=.8,RewardMult=8,Model="Verity_Root_Aggressive",Color=Color3.fromHex("C9B8D6"),
   Attacks={
    {Name="Curse",Shape="Volley",Count=3,Spread=9,Range=38,MinRange=6,Windup=1,Cooldown=4.5,Radius=5,Damage=1,Fx="Acid"},
    {Name="Scream",Shape="Scream",Range=14,Windup=1.2,Cooldown=7,Radius=16,Damage=1,Fx="Scream"},
   }},
  BossStalker={Boss=true,Health=360,Speed=12,Scale=1.55,SpeedFactor=.82,RewardMult=10,Model="Stalker_Root_Aggressive",Color=Color3.fromHex("5F6B8C"),
   Attacks={
    {Name="Leap",Shape="Dash",Range=44,MinRange=10,Windup=.9,Cooldown=4.5,Radius=6,Speed=66,Distance=46,Damage=2,Fx="Leap"},
    {Name="Slam",Shape="Self",Range=12,Windup=1,Cooldown=4,Radius=12,Damage=2,Fx="Slam"},
   }},
  BossLongmaw={Boss=true,Health=300,Speed=12,Scale=1.6,SpeedFactor=.82,RewardMult=8,Model="Longmaw",Color=Color3.fromHex("8C8478"),
   Attacks={
    {Name="Charge",Shape="Dash",Range=46,MinRange=10,Windup=.9,Cooldown=5,Radius=6,Speed=66,Distance=52,Damage=2,Fx="Charge"},
    {Name="Spit",Shape="Volley",Count=3,Spread=9,Range=36,MinRange=8,Windup=1,Cooldown=5,Radius=5,Damage=1,Fx="Acid"},
   }},
  BossSlenderman={Boss=true,Health=330,Speed=12,Scale=1.5,SpeedFactor=.8,RewardMult=8,Model="Slenderman",Color=Color3.fromHex("2E2C33"),
   Attacks={
    {Name="Leap",Shape="Dash",Range=46,MinRange=10,Windup=.9,Cooldown=5,Radius=6,Speed=68,Distance=48,Damage=2,Fx="Leap"},
    {Name="Curse",Shape="Volley",Count=3,Spread=9,Range=40,MinRange=6,Windup=1,Cooldown=4.5,Radius=5,Damage=1,Fx="Acid"},
   }},
  BossMimic={Boss=true,Health=390,Speed=11,Scale=1.6,SpeedFactor=.75,RewardMult=10,Model="Mimic",Color=Color3.fromHex("9A6B4A"),
   Attacks={
    {Name="Slam",Shape="Self",Range=12,Windup=1.1,Cooldown=4,Radius=13,Damage=2,Fx="Slam"},
    {Name="Spit",Shape="Volley",Count=4,Spread=10,Range=36,MinRange=6,Windup=1,Cooldown=5,Radius=5,Damage=1,Fx="Acid"},
   }},
  BossGranny={Boss=true,Health=340,Speed=12,Scale=1.6,SpeedFactor=.78,RewardMult=8,Model="Granny",Color=Color3.fromHex("B9A89A"),
   Attacks={
    {Name="Charge",Shape="Dash",Range=44,MinRange=10,Windup=.9,Cooldown=5,Radius=6,Speed=66,Distance=48,Damage=2,Fx="Charge"},
    {Name="Slam",Shape="Self",Range=12,Windup=1.1,Cooldown=4,Radius=13,Damage=2,Fx="Slam"},
   }},
  BossSpiderMom={Boss=true,Health=410,Speed=12,Scale=1.15,SpeedFactor=.8,RewardMult=10,Model="SpiderMom",Color=Color3.fromHex("6A5A66"),
   Attacks={
    {Name="Leap",Shape="Dash",Range=46,MinRange=10,Windup=.85,Cooldown=4.5,Radius=7,Speed=70,Distance=48,Damage=2,Fx="Leap"},
    {Name="Spit",Shape="Volley",Count=4,Spread=10,Range=38,MinRange=8,Windup=1,Cooldown=5,Radius=5,Damage=1,Fx="Acid"},
   }},
  BossDredge={Boss=true,Health=330,Speed=10,Scale=1.5,SpeedFactor=.7,RewardMult=8,Model="Dredge",Color=Color3.fromHex("7A6A72"),
   Attacks={
    {Name="Slam",Shape="Self",Range=13,Windup=1.2,Cooldown=4,Radius=14,Damage=2,Fx="Slam"},
    {Name="Stomp",Shape="Target",Range=40,MinRange=8,Windup=.9,Cooldown=3.5,Radius=7.5,Damage=2,Fx="Slam"},
   }},
  BossViscera={Boss=true,Health=390,Speed=11,Scale=1.5,SpeedFactor=.78,RewardMult=10,Model="AdaptedViscera",Color=Color3.fromHex("A0586A"),
   Attacks={
    {Name="Spit",Shape="Volley",Count=4,Spread=10,Range=38,MinRange=6,Windup=1,Cooldown=4.5,Radius=5.5,Damage=1,Fx="Acid"},
    {Name="Leap",Shape="Dash",Range=44,MinRange=10,Windup=.9,Cooldown=5,Radius=6,Speed=68,Distance=46,Damage=2,Fx="Leap"},
   }},
  BossSummoner={Boss=true,Health=400,Speed=10,Scale=1.1,SpeedFactor=.72,RewardMult=8,Model="PrimitiveSummoner",Color=Color3.fromHex("8E6A4A"),
   Attacks={
    {Name="Summon",Shape="Summon",Count=2,MaxMinions=4,Range=60,Windup=1.4,Cooldown=14,Fx="Summon"},
    {Name="Throw",Shape="Volley",Count=3,Spread=8,Range=40,MinRange=6,Windup=1,Cooldown=4,Radius=6,Damage=2,Fx="Throw"},
   }},
  -- The bosses of the five families of 2026-11-18 (arenas 19-36; RoadMonsterRules): the Watcher charges and screams,
  -- the Grinner slams and curses, the Longfinger leaps and slams, the Crawler pounces and roars, the Grin spits a fan
  -- and drops a hand on you.
  BossWatcher={Boss=true,Health=520,Speed=12,Scale=1.3,SpeedFactor=.8,RewardMult=12,Model="PaleWatcher_Aggressive",Color=Color3.fromHex("B8B8B8"),
   Attacks={
    {Name="Charge",Shape="Dash",Range=46,MinRange=10,Windup=.85,Cooldown=4.5,Radius=6,Speed=70,Distance=50,Damage=2,Fx="Charge"},
    {Name="Scream",Shape="Scream",Range=18,Windup=1.2,Cooldown=7,Radius=20,Damage=1,Fx="Scream"},
   }},
  BossGrinner={Boss=true,Health=560,Speed=11,Scale=1.3,SpeedFactor=.76,RewardMult=12,Model="PaleGrinner_Aggressive",Color=Color3.fromHex("D8D2C4"),
   Attacks={
    {Name="Slam",Shape="Self",Range=12,Windup=1.05,Cooldown=4,Radius=13,Damage=2,Fx="Slam"},
    {Name="Curse",Shape="Volley",Count=4,Spread=10,Range=38,MinRange=6,Windup=1,Cooldown=4.5,Radius=5,Damage=1,Fx="Acid"},
   }},
  BossLongfinger={Boss=true,Health=540,Speed=12,Scale=1.3,SpeedFactor=.82,RewardMult=12,Model="Longfinger_Aggressive",Color=Color3.fromHex("C9B48A"),
   Attacks={
    {Name="Leap",Shape="Dash",Range=46,MinRange=10,Windup=.85,Cooldown=4.5,Radius=7,Speed=70,Distance=48,Damage=2,Fx="Leap"},
    {Name="Slam",Shape="Self",Range=12,Windup=1,Cooldown=4,Radius=12,Damage=2,Fx="Slam"},
   }},
  BossCrawler={Boss=true,Health=600,Speed=12,Scale=1.5,SpeedFactor=.82,RewardMult=14,Model="BlindCrawler_Aggressive",Color=Color3.fromHex("4A4A52"),
   Attacks={
    {Name="Leap",Shape="Dash",Range=48,MinRange=10,Windup=.8,Cooldown=4.2,Radius=8,Speed=72,Distance=50,Damage=2,Fx="Leap"},
    {Name="Scream",Shape="Scream",Range=16,Windup=1.2,Cooldown=7,Radius=18,Damage=1,Fx="Scream"},
   }},
  BossFloatingGrin={Boss=true,Health=560,Speed=11,Scale=1.6,SpeedFactor=.76,RewardMult=14,Model="FloatingGrin_Aggressive",Color=Color3.fromHex("3A1E22"),
   Attacks={
    {Name="Spit",Shape="Volley",Count=5,Spread=10,Range=40,MinRange=8,Windup=1,Cooldown=4.5,Radius=5,Damage=1,Fx="Acid"},
    {Name="Stomp",Shape="Target",Range=40,MinRange=8,Windup=.9,Cooldown=3.5,Radius=7.5,Damage=2,Fx="Slam"},
   }},
  -- The bosses of the seven families of 2026-11-23: the Shackler slams and throws its ball, the Mannequin charges
  -- and screams, the Doughboy spits cheese and slams, the Twinfang pounces and howls, the Riftling curses and
  -- drops on you, the Hollownaut charges and slams, the Starmite leaps and throws crystals.
  BossShackler={Boss=true,Health=600,Speed=11,Scale=1.4,SpeedFactor=.76,RewardMult=12,Model="Shackler_Aggressive",Color=Color3.fromHex("6F7D6B"),
   Attacks={
    {Name="Slam",Shape="Self",Range=12,Windup=1.05,Cooldown=4,Radius=13,Damage=2,Fx="Slam"},
    {Name="Throw",Shape="Volley",Count=3,Spread=8,Range=40,MinRange=6,Windup=1,Cooldown=4,Radius=6,Damage=2,Fx="Throw"},
   }},
  BossMannequin={Boss=true,Health=520,Speed=12,Scale=1.3,SpeedFactor=.82,RewardMult=12,Model="Mannequin_Aggressive",Color=Color3.fromHex("E9DCC6"),
   Attacks={
    {Name="Charge",Shape="Dash",Range=46,MinRange=10,Windup=.85,Cooldown=4.5,Radius=6,Speed=70,Distance=50,Damage=2,Fx="Charge"},
    {Name="Scream",Shape="Scream",Range=18,Windup=1.2,Cooldown=7,Radius=20,Damage=1,Fx="Scream"},
   }},
  BossDoughboy={Boss=true,Health=600,Speed=11,Scale=1.5,SpeedFactor=.76,RewardMult=12,Model="Doughboy_Aggressive",Color=Color3.fromHex("F1DBAA"),
   Attacks={
    {Name="Spit",Shape="Volley",Count=5,Spread=10,Range=40,MinRange=8,Windup=1,Cooldown=4.5,Radius=5,Damage=1,Fx="Acid"},
    {Name="Slam",Shape="Self",Range=12,Windup=1.05,Cooldown=4,Radius=13,Damage=2,Fx="Slam"},
   }},
  BossTwinfang={Boss=true,Health=580,Speed=12,Scale=1.5,SpeedFactor=.84,RewardMult=14,Model="Twinfang_Aggressive",Color=Color3.fromHex("B27C46"),
   Attacks={
    {Name="Leap",Shape="Dash",Range=48,MinRange=10,Windup=.8,Cooldown=4.2,Radius=8,Speed=72,Distance=50,Damage=2,Fx="Leap"},
    {Name="Scream",Shape="Scream",Range=16,Windup=1.2,Cooldown=7,Radius=18,Damage=1,Fx="Scream"},
   }},
  BossRiftling={Boss=true,Health=560,Speed=11,Scale=1.5,SpeedFactor=.76,RewardMult=14,Model="Riftling_Aggressive",Color=Color3.fromHex("2C2456"),
   Attacks={
    {Name="Curse",Shape="Volley",Count=4,Spread=10,Range=38,MinRange=6,Windup=1,Cooldown=4.5,Radius=5,Damage=1,Fx="Acid"},
    {Name="Stomp",Shape="Target",Range=40,MinRange=8,Windup=.9,Cooldown=3.5,Radius=7.5,Damage=2,Fx="Slam"},
   }},
  BossHollownaut={Boss=true,Health=600,Speed=12,Scale=1.35,SpeedFactor=.8,RewardMult=14,Model="Hollownaut_Aggressive",Color=Color3.fromHex("DCDFE5"),
   Attacks={
    {Name="Charge",Shape="Dash",Range=46,MinRange=10,Windup=.85,Cooldown=4.5,Radius=6,Speed=70,Distance=50,Damage=2,Fx="Charge"},
    {Name="Slam",Shape="Self",Range=12,Windup=1,Cooldown=4,Radius=12,Damage=2,Fx="Slam"},
   }},
  BossStarmite={Boss=true,Health=620,Speed=12,Scale=1.6,SpeedFactor=.82,RewardMult=14,Model="Starmite_Aggressive",Color=Color3.fromHex("2D3760"),
   Attacks={
    {Name="Leap",Shape="Dash",Range=48,MinRange=10,Windup=.8,Cooldown=4.2,Radius=8,Speed=72,Distance=50,Damage=2,Fx="Leap"},
    {Name="Throw",Shape="Volley",Count=4,Spread=9,Range=40,MinRange=6,Windup=1,Cooldown=4,Radius=5,Damage=2,Fx="Throw"},
   }},
  BossSiren={Boss=true,Health=380,Speed=11,Scale=1.85,SpeedFactor=.7,RewardMult=12,Model="SirenHead_Aggressive",Color=Color3.fromHex("8F9488"),
   Attacks={
    {Name="Scream",Shape="Scream",Range=30,Windup=1.3,Cooldown=7,Radius=30,Damage=1,Fx="Scream"},
    {Name="Stomp",Shape="Target",Range=40,MinRange=8,Windup=.9,Cooldown=3.5,Radius=7.5,Damage=2,Fx="Slam"},
   }},
  -- The second boss (owner, 2026-11-13): the RingMaw, in its own painted mesh (the part-built one was taken back the
  -- same day). It pounces across the arena, roars, and spits a fan of its seeds.
  BossRingMaw={Boss=true,Health=400,Speed=12,Scale=1.8,SpeedFactor=.8,RewardMult=12,Model="RingMaw_Aggressive",Color=Color3.fromHex("967A83"),
   Attacks={
    {Name="Leap",Shape="Dash",Range=44,MinRange=10,Windup=.8,Cooldown=4.5,Radius=7,Speed=70,Distance=46,Damage=2,Fx="Leap"},
    {Name="Scream",Shape="Scream",Range=26,Windup=1.2,Cooldown=7,Radius=26,Damage=1,Fx="Scream"},
    {Name="Spit",Shape="Volley",Count=4,Spread=10,Range=36,MinRange=8,Windup=1,Cooldown=5,Radius=5,Damage=1,Fx="Acid"},
   }},
  BossPatient={Boss=true,Health=450,Speed=11,Scale=1.6,SpeedFactor=.75,RewardMult=12,Model="Parasite_Assassin_Aggressive",Color=Color3.fromHex("9C5A7A"),
   Attacks={
    {Name="Spit",Shape="Volley",Count=3,Spread=9,Range=38,MinRange=6,Windup=1,Cooldown=4.5,Radius=5.5,Damage=1,Fx="Acid"},
    {Name="Slam",Shape="Self",Range=12,Windup=1.1,Cooldown=4,Radius=14,Damage=2,Fx="Slam"},
   }},
  BossDealer={Boss=true,Health=480,Speed=12,Scale=1.25,SpeedFactor=.75,RewardMult=12,Model="BuckshotDealer_Aggressive",Color=Color3.fromHex("DDD9D0"),
   Attacks={
    {Name="Buckshot",Shape="Volley",Count=5,Spread=12,Range=40,MinRange=6,Windup=.9,Cooldown=4,Radius=4,Damage=1,Fx="HunterShot"},
    {Name="Smash",Shape="Self",Range=14,Windup=1,Cooldown=4.5,Radius=15,Damage=2,Fx="Slam"},
   }},
  BossPriest={Boss=true,Health=520,Speed=10,Scale=1.6,SpeedFactor=.7,RewardMult=12,Model="Cultist_Parasite",Color=Color3.fromHex("8E1F35"),
   Attacks={
    {Name="Summon",Shape="Summon",Count=2,MaxMinions=4,Range=60,Windup=1.4,Cooldown=14,Fx="Summon"},
    {Name="Curse",Shape="Volley",Count=2,Spread=7,Range=40,MinRange=5,Windup=1,Cooldown=3.5,Radius=7,Damage=2,Fx="Acid"},
   }},
  -- The new bosses of the road reskin (owner, 2026-11-15): the city's Stranger dashes in and throws a fan of shadow;
  -- the village's Slendrina flies at you and screams; the cave's Cave Dweller slams and leaps. As strong as the
  -- bosses they replaced (the location's multipliers do the rest).
  BossStranger={Boss=true,Health=450,Speed=12,Scale=1.6,SpeedFactor=.78,RewardMult=12,Model="HoodedStranger",Color=Color3.fromHex("3A3440"),
   Attacks={
    {Name="Charge",Shape="Dash",Range=46,MinRange=10,Windup=.9,Cooldown=5,Radius=6,Speed=66,Distance=52,Damage=2,Fx="Charge"},
    {Name="Curse",Shape="Volley",Count=4,Spread=10,Range=40,MinRange=6,Windup=1,Cooldown=4.5,Radius=5,Damage=1,Fx="Acid"},
   }},
  BossSlendrina={Boss=true,Health=480,Speed=12,Scale=1.7,SpeedFactor=.78,RewardMult=12,Model="Slendrina",Color=Color3.fromHex("D8D2CC"),
   Attacks={
    {Name="Charge",Shape="Dash",Range=46,MinRange=10,Windup=.8,Cooldown=4.5,Radius=6,Speed=70,Distance=50,Damage=2,Fx="Charge"},
    {Name="Scream",Shape="Scream",Range=18,Windup=1.2,Cooldown=7,Radius=20,Damage=1,Fx="Scream"}, -- (it was 28: most of the arena)
   }},
  BossCaveDweller={Boss=true,Health=560,Speed=10,Scale=1.55,SpeedFactor=.75,RewardMult=15,Model="CaveDweller_Aggressive",Color=Color3.fromHex("6E6A74"),
   Attacks={
    {Name="Slam",Shape="Self",Range=13,Windup=1.2,Cooldown=4,Radius=14,Damage=2,Fx="Slam"},
    {Name="Leap",Shape="Dash",Range=50,MinRange=12,Windup=.9,Cooldown=6,Radius=7,Speed=70,Distance=58,Damage=2,Fx="Leap"},
   }},
  Chief={Boss=true,Health=560,Speed=10,Scale=1.45,SpeedFactor=.75,RewardMult=15,Model="Deer_Chief_Aggressive",Color=Color3.fromHex("699C87"),Range=10,Windup=1.2,Cooldown=4,Radius=11,
   Attacks={
    {Name="Slam",Shape="Self",Range=13,Windup=1.2,Cooldown=4,Radius=14,Damage=2,Fx="Slam"},
    {Name="Charge",Shape="Dash",Range=50,MinRange=12,Windup=1,Cooldown=6,Radius=7,Speed=70,Distance=60,Damage=2,Fx="Charge"},
   }},
 },
}
