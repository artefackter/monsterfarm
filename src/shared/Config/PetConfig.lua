-- Pets v3 (owner, 2026-11-12): the old pets are gone, and pets no longer follow the player — each lives on the farm
-- its own way (PetVisuals):
--   DragonHead  patrols the farm and breathes fire on whatever attacks it (PetService; Power = damage a breath)
--   BedBanker   sits by the zombucks heap and multiplies the farm's income (Power = multiplier)
--   FacepalmCat everyone's starter: walks along the top of the fence and is cute. Takes no slot, can't be released.
-- Pumpkins hatch the Order species with Weights; Removed species are refunded at their Release price on load.
--
-- 2026-11-29 (owner: "we have added the pets' models and icons to the sources. Add this to the game. Think up their
-- effects and bonuses yourself. It must be possible to place pets anywhere on the farm at will, but not on the beds
-- (in the cemetery one may)"). Nine kinds more, their models the owner's own (art/new-pets-optimized-v1; they lie
-- ready in ReplicatedStorage.PetModels - Art) and a painted icon each (Icons.modal_pet_*). What a kind does is its
-- Effect, how much - its Power by rarity:
--   HonkTwins    "stun"    a raider that steps onto the farm is stunned for Power seconds (MutantService)
--   TendrilHound "dig"     opens one ripe grave every Power seconds, into the crypt (PetService.Tick)
--   RulerGiraffe "train"   the treadmill's steps come Power faster (RoadRules.Train)
--   FishCabin    "carry"   a carried grave slows its owner Power less (RoadService setSpeed; a share of full speed)
--   BurgerKnight "hearts"  Power hearts more (RoadRules.Hearts; never over RoadConfig.MaxHearts)
--   ZipShark     "damage"  guns and melee weapons hit Power harder (WeaponService, RoadGearService)
--   SpiderGran   "graves"  graves ripen Power faster (GraveService.Boost)
--   WingedMolar  "luck"    the chance of a mutation in an opened grave, times Power (Main: dig)
--   RibbonMimic  "mutagen" Power more mutagen from the ruins' monsters (WeaponService; a fraction is a chance of one more)
-- Two of a kind add up (luck and income multiply, the longest stun counts), up to Caps.
-- Four more models came with them and were NOT put in: each is a well-known character of somebody else's game or
-- author under another name (see DesignNotes, 2026-11-29).
-- Every pet out on the farm has a place of its own now (pet.pos, farm-local like a monster's): the owner presses the
-- pet and then the ground (FarmInteraction, PetService "PetPlace"; PlacementRules kind "Pet": anywhere in the yard
-- but a bed, the house and the crypt's building). A new kind gets the first free of Place.Spots when it is put out;
-- the three old kinds (Roam) keep their own ways until their owner gives them a place.
return {
 Version=3,StartSlots=2,MaxSlots=4,Inventory=30,
 IncomeCap=.6,GraveCap=.7,GuardCap=.9,LuckCap=2,MinCarryPenalty=.05,
 Caps={train=1,hearts=6,damage=.75,mutagen=1}, -- the most pets of one Effect give together (graves, luck, carry: above)
 Poll=.2,RemoteInterval=.2,ViewDistance=220,
 Release={500,2000,8000,30000,120000},
 -- (the weights are percents: PetService.Roll throws 0..100)
 Order={"DragonHead","BedBanker","HonkTwins","TendrilHound","RulerGiraffe","FishCabin","BurgerKnight","ZipShark","SpiderGran","WingedMolar","RibbonMimic"},
 Weights={14,14,8,8,8,8,8,8,8,8,8},
 Starter="FacepalmCat",
 -- "Equip best": the rarer first, then by this order
 Priority={DragonHead=1,BedBanker=2,ZipShark=3,RulerGiraffe=4,WingedMolar=5,SpiderGran=6,RibbonMimic=7,BurgerKnight=8,FishCabin=9,TendrilHound=10,HonkTwins=11,FacepalmCat=12},
 Tiers={"Common","Uncommon","Rare","Epic","Legendary"},
 Power={DragonHead={14,22,34,52,80},BedBanker={1.1,1.13,1.17,1.22,1.3},FacepalmCat={0,0,0,0,0},
  HonkTwins={1.5,2,2.5,3.2,4},TendrilHound={50,38,28,18,10},RulerGiraffe={.1,.15,.22,.32,.45},FishCabin={.03,.045,.06,.08,.11},
  BurgerKnight={1,2,2,3,4},ZipShark={.06,.09,.13,.18,.25},SpiderGran={.06,.09,.13,.18,.25},WingedMolar={1.1,1.15,1.22,1.32,1.45},
  RibbonMimic={.1,.15,.22,.32,.45}},
 Effect={DragonHead="fighter",BedBanker="income",HonkTwins="stun",TendrilHound="dig",RulerGiraffe="train",FishCabin="carry",
  BurgerKnight="hearts",ZipShark="damage",SpiderGran="graves",WingedMolar="luck",RibbonMimic="mutagen"},
 -- How a pet's number is written on its card (PetRules.Shown): the sign before it and its form - "n" as it is,
 -- "x" a multiplier, "pct" a share shown as +N%, "plus" +N.
 Show={DragonHead={"⚔ ","n"},BedBanker={"💰 ","x"},HonkTwins={"🔔 ","n"},TendrilHound={"⛏ ","n"},RulerGiraffe={"👟 ","pct"},
  FishCabin={"⚰ ","pct"},BurgerKnight={"❤ ","plus"},ZipShark={"🔫 ","pct"},SpiderGran={"🌱 ","pct"},WingedMolar={"🍀 ","x"},
  RibbonMimic={"🧪 ","pct"}},
 -- The models of the new kinds: ReplicatedStorage.<Store>.<Name % kind>, one MeshPart "Body" standing on y = 0 over
 -- the origin and facing -Z; drawn Scale times their size (they came 2 to 3.7 studs tall).
 Art={Store="PetModels",Name="Pet%s",Scale=1.3},
 Roam={DragonHead=true,BedBanker=true,FacepalmCat=true},
 -- Radius: how near a bed, the house or the crypt a pet may stand (PlacementRules); Spots: where a pet stands until
 -- its owner moves it - the open ground between the cemetery, the treadmill and the heap; Apart: two pets' spots.
 Place={Radius=1.2,Apart=3,Spots={{X=-12,Z=-10},{X=-12,Z=-4},{X=-12,Z=2},{X=-12,Z=8},{X=-18,Z=-10},{X=-18,Z=-4},{X=-18,Z=2},{X=-18,Z=8}}},
 DragonCooldown=2,DragonReach=14, -- seconds between breaths; how far beyond the fence it still reaches
 Removed={FarmerCat=true,DiggerMole=true,CoinHen=true,LuckyOwl=true,GuardDog=true,BanditBat=true},
 DebugMaxCoins=100000000,SoundVolume=.4,
}
