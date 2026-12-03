-- Stage 4: no community or paid product is enabled until the owner supplies its ID.
return {
 GroupId=0,FreeGift={Speed=10000,Grave="Marble"},
 HomeCooldown=5,BoardDistance=16,ZoneRadius=7,ZoneDelay=.2,RemoteInterval=.2,
 -- SmallMonsters (2026-11-16): off by default; the player's own farm monsters are drawn pet-sized on their own screen
 -- only (ZombieVisuals).
 -- CameraShake (2026-11-29, owner: "let the camera shake be off by default"): off until the player turns it on
 -- (InterfaceRules.Migrate turns it off once for those who played before).
 Settings={ShowNightInfo=true,ShowHeistInfo=true,AutoFire=true,ShowRanges=true,GuideArrows=true,ShiftSlow=true,CameraShake=false,SmallMonsters=false,MusicVolume=.7,SfxVolume=1},
 Pages={"None","Golden","Lunar","Rainbow"},Thresholds={1,3,4},
 DexCoins={5000,50000,500000,5000000},DexSpeed={5000,50000,500000,5000000},DexShovels={"Chainsword","Dagger","Butterfly","Pickaxe"},
 -- Each product buys one persistent upgrade credit. A credit waits safely if a house limit blocks use.
 -- (49 Robux each, agreed 2026-11-23; Id is the developer product's, 0 until it is created - then the board shows
 -- its R$ button. The store's other products are Config.StoreConfig.)
 Products={House={Id=3735058249,Price=49},Field={Id=3735058300,Price=49},Graves={Id=3735058344,Price=49},Guards={Id=3735058380,Price=49},Crypt={Id=3735058423,Price=49},PetSlots={Id=3735058464,Price=49},Treadmill={Id=3735058510,Price=49}},
 -- Positions are the actual entry circles. Props sit slightly toward the outer edge.
 Zones={
  -- (the plaza is round - again since 2026-11-27, a square from 2026-11-23: the stalls and boards stand in a ring on
  -- its paving, each looking at the middle - InterfaceService)
  -- 2026-11-28 (owner: "not one of the centre's things may stand in a road's way"): eight paths leave the plaza
  -- 45 degrees apart, and a stand is in the middle of each gap between two of them - 22.5 degrees off a path, 40
  -- from the middle (its entry circle; the stand itself stands behind it: InterfaceService). The boards and the chest by the ruins' side, the four stalls at the sides, the information
  -- board and the gift by the bridge's. (The skins stall is new that day, from the owner's picture of the plaza: it
  -- opens the skins page the HUD's case tile opens.)
  quests={Position=Vector3.new(-15.3,0,37),Color="CA7AFF",Title="quests",Radius=6.4},
  rewards={Position=Vector3.new(15.3,0,37),Color="FF8DB6",Title="rewards",Radius=6.4},
  weapons={Position=Vector3.new(-37,0,15.3),Color="53C7FF",Title="weapons",Radius=6.4},
  traps={Position=Vector3.new(37,0,15.3),Color="FFD85A",Title="traps",Radius=6.4},
  pumpkins={Position=Vector3.new(-37,0,-15.3),Color="C58AFF",Title="pumpkins",Radius=6.4},
  weaponSkins={Position=Vector3.new(37,0,-15.3),Color="FF7AC8",Title="weaponSkins",Radius=6.4},
  -- the merge table lives in every player's house now (HouseService)
  info={Position=Vector3.new(-15.3,0,-37),Color="FFD85A",Title="info",Radius=6},
  freeGift={Position=Vector3.new(15.3,0,-37),Color="6DF095",Title="freeGift",Radius=6},
 },
 -- Upgrade boards, spread out: the four place boards stand in a row along the right fence facing the yard.
 -- Prestige stands across the house's doorway from the House board (2026-11-12). The farm grew on 2026-11-13: the house
 -- moved 6 studs into the corner and its two boards with it; the Fence board stands by the gate (the Lock board went with grave theft, 2026-11-13).
 -- (2026-11-23: the farm is 144 x 144 and laid out anew - PlacementConfig; the boards moved with what they belong to)
 -- (2026-11-27: the farm is 120 x 120; the boards moved in with what they belong to)
 -- (2026-11-28: the treadmill moved to the side fence - PlacementConfig; its board stands beside its near end, facing the farm)
 -- (2026-11-29, owner: "put the two boards - prestige and the house's upgrade - left and right of the entrance": they
 -- stand before the house's front wall either side of its door, facing as it does - the house's upgrade on the
 -- left as one comes up, prestige on the right; in the house's own frame, HouseConfig, they are 16.3 and -2.2
 -- along its width, 13.4 before its middle. The pets' board: 9 along the back fence, clear of the wider house.)
 Boards={House={X=-12,Z=35.05,Yaw=-45},Prestige={X=-25.1,Z=21.95,Yaw=-45},Treadmill={X=-35,Z=-2,Yaw=-90},PetSlots={X=-9,Z=57},Fence={X=14,Z=-56.5}}, -- no place boards: graves and pen zombies are unlimited
}
