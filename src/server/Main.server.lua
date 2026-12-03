game.StarterGui.ScreenOrientation=Enum.ScreenOrientation.LandscapeSensor
local spawnPad=workspace:FindFirstChildWhichIsA("SpawnLocation");if spawnPad then spawnPad.Duration=0 end
local Players=game:GetService("Players");local RS=game:GetService("ReplicatedStorage");local S=RS.Shared
local SC=require(S.Config.ShopConfig);local GC=require(S.Config.GraveConfig);local UC=require(S.Config.UpgradeConfig);local NC=require(S.Config.NightConfig)
local D=require(script.Parent.DataService);local P=require(script.Parent.PlotService);local Z=require(script.Parent.ZombieService);local G=require(script.Parent.GraveService);local Shop=require(script.Parent.ShopService);local I=require(script.Parent.IncomeService);local Day=require(script.Parent.DayNightService);local Raid=require(script.Parent.RaidService);local Reward=require(script.Parent.RewardService);local A=require(script.Parent.AnalyticsTracker)
local Pets=require(script.Parent.PetService)
local Bank=require(script.Parent.BankService)
local Q=require(script.Parent.QuestService);local Board=require(script.Parent.LeaderboardService);local Ref=require(script.Parent.ReferralService);local Slots=require(script.Parent.SlotService);local House=require(script.Parent.HouseService);local HouseRules=require(S.HouseRules);local Road=require(script.Parent.RoadService);local RoadRules=require(S.RoadRules)
require(S.Locale).install()
-- Streaming (owner, 2026-11-14: phones run hot; the place has StreamingEnabled on). Models that move or animate arrive
-- and leave the client whole, never part by part: monsters, mutants, graves, gates, the zombucks heap, portals and
-- arena barriers.
do
 local WHOLE={Grave=true,FarmGate=true,RoadGrave=true,DroppedGrave=true,BloodMoonGrave=true,MoneyPile=true,HomePortal=true,ArenaBarrier=true,BloodBarrier=true,House=true}
 local function whole(m)
  if m:IsA("Model") and (WHOLE[m.Name] or m:GetAttribute("ZombieId") or m:GetAttribute("MutantId")) then m.ModelStreamingMode=Enum.ModelStreamingMode.Atomic end
 end
 workspace.DescendantAdded:Connect(function(m) if m:IsA("Model") then whole(m);task.defer(function() if m.Parent then whole(m) end end) end end)
end
local rem=RS:FindFirstChild("Remotes") or Instance.new("Folder",RS);rem.Name="Remotes"
for _,name in ipairs({"Intent","State","Notice","Merge"}) do if not rem:FindFirstChild(name) then local r=Instance.new("RemoteEvent");r.Name=name;r.Parent=rem end end
local sounds=RS:FindFirstChild("Sounds") or Instance.new("Folder",RS);sounds.Name="Sounds"
for name,cfg in pairs(require(S.Config.SoundConfig)) do local x=sounds:FindFirstChild(name) or Instance.new("Sound");x.Name=name;x.SoundId="rbxassetid://"..cfg.Id;x.Volume=cfg.Volume;x.PlaybackSpeed=cfg.Speed or 1;x.Parent=sounds end
-- (the world is lego: the stud material stands in before anything is built - StudStyle)
do local Studs=require(S.StudStyle);Studs.Install();Studs.Watch(workspace) end
require(script.Parent.ActionService).Init();Pets.Init();P.Build();require(script.Parent.FenceService).Init();Bank.Init();require(script.Parent.InviteSpots).Init();require(script.Parent.MutantService).Init();require(script.Parent.WeaponService).Init();Board.Init();House.Init();Road.Init();require(script.Parent.RoadGearService).Init();require(script.Parent.BloodMoonService).Init();require(script.Parent.MutantService).OnKill=function(p) Q.Track(p,"kill",1) end;Pets.OnHatch=function(p) Q.Track(p,"hatch",1) end;local lanternState=nil;local nightParticipants={};local accumulated={};local wasNight=Day.State();local last={};local joining={}
local function allowed(p) local now=os.clock();if now-(last[p] or -1)<SC.RemoteInterval then return false end;last[p]=now;return true end
local function notice(p,k,args) rem.Notice:FireClient(p,k,args) end
-- "x,z" in farm-local studs, as sent by the placement preview
local function spot(arg) if type(arg)~="string" then return end;local x,z=arg:match("^(%-?[%d%.]+),(%-?[%d%.]+)$");return tonumber(x),tonumber(z) end
local function push(p)
 local d=D.Profiles[p];if not d then return end;local night,left=Day.State();local stock,refresh=Shop.Stock(d,night);local graves={}
 for _,g in ipairs(d.graves) do table.insert(graves,{type=g.type,slot=g.slot,remaining=G.Remaining(d,g),family=G.Family(g)}) end
 for _,g in ipairs(d.graveInventory) do G.Family(g) end -- (every grave in the bag knows whose it is: GraveService.Family)
 rem.State:FireClient(p,{settings=d.settings,dexClaims=d.dexClaims,freeGiftClaimed=d.freeGiftClaimed,upgradeCredits=d.upgradeCredits,coins=d.coins,income=Z.Income(d),zombies=d.zombies,graves=graves,graveCap=Z.Cap(d,"Graves"),graveInventory=d.graveInventory,selectedGrave=d.selectedGrave,tutorialDone=d.tutorialDone,dex=d.zombiedex,upgrades=d.upgrades,stock=stock,refresh=refresh,night=night,left=left,offline=d.offlinePending or 0,daily=require(S.Config.RewardConfig).DailyFor(require(S.Config.RewardConfig).Stage(d.speedPoints)),dailyStreak=d.dailyStreak,lastDailyAt=d.lastDailyAt,dailyReady=(Reward.Status(d)),dailyNext=select(2,Reward.Status(d)),step=d.tutorialStep,vouchers=d.vouchers,protection=math.max(0,NC.Newbie-d.playTime),quests=d.quests,peak=math.floor(d.peakIncome or 0),language=d.language,house=HouseRules.Level(d),houseLeft=HouseRules.Remaining(d),speed=d.speedPoints,slowMode=d.slowMode,showRanges=d.showRanges,shovels=d.shovels,equippedShovel=d.equippedShovel,treadmill=RoadRules.Level(d)})
end
local UI=require(script.Parent.InterfaceService);UI.Init(push)
require(script.Parent.StoreService).Init(push) -- the Robux store (2026-11-23)
local function dig(p,slot,source,petId)
 -- source: "pet" (a pet digs), "menu" (the crypt's Graves tab: anywhere, already rate-limited by the Intent), or the
 -- dig prompt beside the grave
 local d=D.Profiles[p];if source~="pet" and not require(script.Parent.ActionService).CanAct(p) then return end;if not d or (source~="pet" and source~="menu" and not allowed(p)) then return end
 for i,g in ipairs(d.graves) do if g.slot==slot and not g.carriedBy and G.Remaining(d,g)==0 and (source=="pet" and not G.IsHeld(p,slot) or source=="menu" or source~="pet" and source~="menu" and P.Near(p,P.Position(p,"Graves",slot).Position,SC.DigDistance)) then
 local free=Z.Slot(d,"Crypt");if not free then notice(p,"error");return end
 local z=Z.Roll(GC[g.type].Weights,Day.State(),g.starter,Pets.GetBonuses(p).luckMult,GC[g.type].MinTier,g.location,G.Family(g));if g.monsterType=="DeerChief" then z.type="DeerChief";z.tier=6 end;z.slot=free;table.remove(d.graves,i);table.insert(d.zombies,z);D.Claims[z.id]=p.UserId;d.zombiedex[z.type..":"..z.mutation]=true;Q.Track(p,"dig",1);if z.tier>=2 then Q.Track(p,"rare",1) end;Q.Track(p,"digTier",1,z.tier)
 if d.tutorialStep==0 then d.tutorialStep=1;A.Step(p,1) end
 G.Render(p,d);Z.Render(p,d);if source=="pet" then rem.Notice:FireClient(p,"petDug",{rarity=require(S.Config.ZombieConfig).Tiers[z.tier],type=z.type}) else rem.Notice:FireClient(p,"reveal",z) end
 if z.tier>=3 then rem.Notice:FireAllClients("rare",{name=p.DisplayName,rarity=require(S.Config.ZombieConfig).Tiers[z.tier],type=z.type}) end;push(p);return z end end
 notice(p,"error")
end
G.OnDig=dig;G.Dig=dig
-- No stealing graves from other players' farms any more (owner, 2026-11-13): graves get no "Steal" prompt.
local function action(p,op,arg,zone)
 -- (sellMany carries up to 60 monster ids, 36 characters each and a comma)
 if type(op)~="string" or (arg~=nil and type(arg)~="string") or (zone~=nil and type(zone)~="string") or (arg and #arg>(op=="sellMany" and 2300 or 100)) or not allowed(p) then return end
 local d=D.Profiles[p];if not d then return end;local before=d.coins;local ok,reason=false,nil
 if op=="sync" then push(p);return
 elseif not require(script.Parent.ActionService).CanAct(p) then return
 elseif op=="selectGrave" then ok=G.Select(p,arg)
 elseif op=="plantGrave" then ok=G.Plant(p,tonumber(arg))
 elseif op=="plantAt" then local x,z=spot(arg);ok,reason=G.PlantAt(p,x,z)
 elseif op=="holdZombie" then ok=Z.Hold(p,d,arg)
 elseif op=="placeZombie" then local x,z=spot(arg);ok,reason=Z.Place(p,d,x,z);if ok and d.tutorialStep==1 then d.tutorialStep=2;A.Step(p,2) end
 elseif op=="dropZombie" then Z.Drop(p);ok=true
 elseif op=="placeBest" then Z.PlaceBest(p,d);ok=true -- the crypt's buttons (2026-11-14): nothing to do is not an error
  -- (2026-11-24: the tutorial's "put a monster out" leads to the Plot list, whose Place best does it)
  if d.tutorialStep==1 then for _,z in ipairs(d.zombies) do if z.zone=="Field" then d.tutorialStep=2;A.Step(p,2);break end end end
 elseif op=="storeAll" then Z.StoreAll(p,d);ok=true
 -- the crypt's Graves tab digs a ripe grave from anywhere, the reward at once (owner, 2026-11-15)
 elseif op=="digGrave" then dig(p,tonumber(arg),"menu");return
 -- its Dig all button: every ripe grave at once, each monster to the crypt (the last one's card stays on screen)
 elseif op=="digAll" then
  local slots={};for _,g in ipairs(d.graves) do if not g.carriedBy and G.Remaining(d,g)==0 then table.insert(slots,g.slot) end end
  if #slots==0 then notice(p,"error");return end
  for _,slot in slots do dig(p,slot,"menu") end;return
 -- the crypt's Sell button (owner, 2026-11-16: "a Sell button in the crypt, showing the sum of the monsters chosen"):
 -- the monsters marked there at once, their ids joined by commas (60 at most). Each is checked and paid like a single
 -- sale below; the one in your arms is left alone.
 elseif op=="sellMany" then
  local sold=0
  for _,id in string.split(arg or "",",") do
   if sold>=60 then break end
   local z,i=Z.Find(d,id)
   if z and not z.carriedBy and not z.pendingTransfer and not Raid.Carriers[p] and not (Z.Holding[p] and Z.Holding[p].id==z.id) then
    d.coins+=Z.Rate(z)*require(S.Config.ZombieConfig).SaleSeconds;table.remove(d.zombies,i);Z.Remove(z.id);D.Claims[z.id]=nil;sold+=1
   end
  end
  ok=sold>0
 -- the crypt works from anywhere (owner, 2026-11-15): a monster taken out away from the farm stays in your arms until
 -- you put it down at home (it said "take monsters out on your own farm" before)
 elseif op=="move" or op=="sell" then
 local z,i=Z.Find(d,arg);if z and not z.carriedBy and not z.pendingTransfer and not Raid.Carriers[p] then
 if op=="sell" then d.coins+=Z.Rate(z)*require(S.Config.ZombieConfig).SaleSeconds;table.remove(d.zombies,i);Z.Remove(z.id);D.Claims[z.id]=nil;ok=true
 elseif zone=="Field" then ok=Z.Hold(p,d,z.id)
 elseif zone=="Crypt" then
  local slot=Z.Slot(d,zone);local point
  if zone=="Guards" then point=require(S.PlacementRules).FindFree(d,"Defender",z) end
  if slot and (zone=="Crypt" or point) then
   if Z.Holding[p] and Z.Holding[p].id==z.id then Z.Drop(p) end
   z.zone=zone;z.slot=slot;z.pos=point;Z.Remove(z.id);ok=true
  end
 end end
 elseif op=="upgrade" then ok=UI.Buy(p,arg)
 -- the daily gift and the quests can be claimed from anywhere: there are buttons on the screen (2026-11-13)
 elseif op=="daily" then
  local prize;ok,prize=Reward.Claim(d,Z.Income(d))
  -- (a day of mutagen, 2026-11-24: the workshop's counter follows the player's attribute)
  if ok and prize.Mutagen then p:SetAttribute("Mutagen",d.mutagen);require(script.Parent.WeaponService).Push(p) end
 elseif op=="quest" and arg then ok=Q.Claim(p,d,arg)
 elseif op=="houseUpgrade" then ok=UI.Buy(p,"House")
 elseif op=="treadmill" then ok=UI.Buy(p,"Treadmill")
 elseif op=="plantVoucher" then ok=G.Select(p,arg)
 elseif op=="enterHouse" then if not House.Enter(p) then notice(p,"error") end;push(p);return
 elseif op=="leaveHouse" then if not House.Leave(p) then notice(p,"error") end;push(p);return
 elseif op=="language" and (arg=="auto" or arg=="en" or arg=="ru") then d.language=arg~="auto" and arg or nil;p:SetAttribute("Language",d.language);ok=true
 end
 if d.coins~=before and op~="upgrade" and op~="houseUpgrade" and op~="treadmill" then A.Economy(p,d.coins-before,d.coins,op) end
 if ok then G.Render(p,d);Z.Render(p,d);Slots.Render(p,d) end;notice(p,ok and "ok" or reason or "error");push(p)
end
-- Clicking a placed zombie uses the same validated pickup as the inventory button.
Z.OnModel=function(owner,z,m)
 if z.zone~="Field" and z.zone~="Guards" then return end
 -- (one detector on the model serves all its parts - there was one on every part, dozens a monster: 2026-11-23)
 for _,part in m:GetDescendants() do if part:IsA("BasePart") and part.Name~="Ring" then part.CanQuery=true end end
 local cd=Instance.new("ClickDetector");cd.MaxActivationDistance=80;cd.Parent=m
 cd.MouseClick:Connect(function(who) if who==owner and P.Inside(who,P.Assigned[owner]) then action(who,"holdZombie",z.id) end end)
end
rem.Intent.OnServerEvent:Connect(action)
Slots.OnExpand=function(p,zone) action(p,"upgrade",zone) end
Slots.OnPlant=function(p,slot) action(p,"plantGrave",tostring(slot)) end
rem.Merge.OnServerEvent:Connect(function(p,a,b,c)
 local d=D.Profiles[p];if not d or not require(script.Parent.ActionService).CanAct(p) or not allowed(p) then return end
 local plot=P.Assigned[p]
 local z=plot and House.NearMerge(p) and not Raid.Carriers[p] and require(script.Parent.MergeService).Try(d,{a,b,c})
 if not z then notice(p,"error");return end
 Q.Track(p,"merge",1)
 G.Render(p,d);Z.Render(p,d);Slots.Render(p,d)
 local shown=table.clone(z);shown.merged=true;rem.Notice:FireClient(p,"reveal",shown)
 if shown.stars>=3 then rem.Notice:FireAllClients("starRare",{name=p.DisplayName,type=z.type}) end
 push(p)
end)
local function join(p)
 if joining[p] then return end;joining[p]=true
 if #Players:GetPlayers()>SC.MaxPlayers then p:Kick(require(S.Locale).text("serverFull",require(S.Locale).lang(p)));return end
 local d=D.Load(p);if not d then return end;require(script.Parent.BotService).MakeRoom();local plot=P.Assign(p);if not plot then D.Release(p);p:Kick(require(S.Locale).text("serverFull",require(S.Locale).lang(p)));return end
 require(script.Parent.ActionService).Push(p);Pets.Refresh(p);Pets.Starter(p);local away=I.Offline(d);if d.selectedGrave then G.Select(p,d.selectedGrave:gsub("^voucher:","")) end;p:SetAttribute("Language",d.language);Q.Ensure(p,d);Ref.Join(p,d);Board.Push(p);local stats=Instance.new("Folder");stats.Name="leaderstats";stats.Parent=p;for _,key in {"Income/s","Speed"} do local value=Instance.new("StringValue");value.Name=key;value.Parent=stats end
 p.CharacterAdded:Connect(function(c) task.wait(.2);P.Home(p);local h=c:WaitForChild("Humanoid");h.Died:Connect(function() if Road.Carriers[p] then Road.Drop(p,true) else Raid.Return(p) end end) end)
 if p.Character then P.Home(p) end

 House.Join(p,d);Bank.Join(p,d);require(script.Parent.FenceService).Join(p,d);UI.Join(p)
 -- Offline income already lies on the heap; say so once the HUD is up.
 if away>=1 then task.delay(4,function() if p.Parent then local Loc=require(S.Locale);notice(p,"offlineHeap",{n=Loc.compact(away,Loc.lang(p))}) end end) end
 G.Render(p,d);Z.Render(p,d);Slots.Render(p,d);push(p);Pets.Push(p);require(script.Parent.WeaponService).Join(p);require(script.Parent.WeaponService).Push(p);require(script.Parent.StoreService).Join(p)
end
Players.PlayerAdded:Connect(join);for _,p in ipairs(Players:GetPlayers()) do task.spawn(join,p) end
-- The farms nobody has taken are lived in by bots (BotService, BotConfig): farms minus players of them.
require(script.Parent.BotService).Init()
Players.PlayerRemoving:Connect(function(p) Z.Drop(p);Raid.Leave(p);Board.Flush(p);Board.Forget(p.UserId);Ref.Forget(p);Slots.Forget(p);Road.Forget(p);UI.Forget(p);local departing=D.Profiles[p];if departing then for _,z in ipairs(departing.zombies) do Z.Remove(z.id) end end;D.Release(p);local plot=P.Assigned[p];if plot then local prompt=plot.Gate:FindFirstChild("LockPrompt");if prompt then prompt:Destroy() end end;House.Forget(p);require(script.Parent.FenceService).Reset(P.Assigned[p]);P.Release(p);G.Models[p]=nil;joining[p]=nil;last[p]=nil;accumulated[p]=nil;nightParticipants[p]=nil end)
-- (2026-11-29: the second is run under a guard, and every player's part of it under its own. One profile that made
-- push throw - a grave of an unknown kind, given by an admin command - used to end this loop for good: no income, no
-- change of day and night and no fresh state for anybody on the server.)
D.SecondWarned=setmetatable({},{__mode="k"})
task.spawn(function() while task.wait(1) do local fine,trouble=pcall(function() for holder in pairs(Z.Holding) do local h=holder.Character and holder.Character:FindFirstChildOfClass('Humanoid');if not holder.Parent or not h or h.Health<=0 or holder:GetAttribute("CarryingGrave") then Z.Drop(holder);if holder.Parent then notice(holder,'placeReturned') end end end;local night=Day.Update();if lanternState~=night then lanternState=night;P.SetNight(night) end;if wasNight and not night then for p in pairs(nightParticipants) do if p.Parent and D.Profiles[p] then A.Step(p,4);Q.Track(p,"dawn",1) end end;nightParticipants={} end;wasNight=night;for p,d in pairs(D.Profiles) do if P.Assigned[p] then local ok,err=pcall(function() local n=I.Tick(d);Bank.Add(p,d,0);UI.Refresh(p);House.Tick(p,d);Board.Observe(d,n);Q.Track(p,"earn",n);Q.Track(p,"time",1);Ref.Tick(p,d);if night then nightParticipants[p]=true end;accumulated[p]=(accumulated[p] or 0)+n;if p:FindFirstChild("leaderstats") then p.leaderstats["Income/s"].Value=require(S.Locale).compact(n,require(S.Locale).lang(p));p.leaderstats.Speed.Value=require(S.Locale).compact(d.speedPoints,require(S.Locale).lang(p)) end;G.Render(p,d);Z.Render(p,d);Slots.Render(p,d);push(p);Pets.Push(p) end);if not ok and os.clock()-(D.SecondWarned[p] or -60)>=60 then D.SecondWarned[p]=os.clock();warn("The second failed for",p.Name,err) end end end end);if not fine then warn("The second failed",trouble) end end end)
task.spawn(function() while task.wait(NC.Poll) do local ok,err=pcall(Raid.Tick);if not ok then warn("Raid tick failed",err) end end end)
task.spawn(function() while task.wait(SC.Autosave) do for p in pairs(D.Profiles) do task.spawn(function() local gain=accumulated[p] or 0;if gain>0 then A.Economy(p,gain,D.Profiles[p].coins,"FarmIncome");accumulated[p]=0 end;if not D.Save(p) then p:Kick(require(S.Locale).text("savingError",require(S.Locale).lang(p))) end end) end end end)
game:BindToClose(function() local pending=0;for p in pairs(D.Profiles) do pending+=1;task.spawn(function() Raid.Leave(p);Board.Flush(p);D.Save(p,true);pending-=1 end) end;while pending>0 do task.wait(.1) end end)
workspace:SetAttribute("GameBuild","v3-stage6-motion-2026-11-07")
-- Performance (owner, 2026-11-14: phones run hot): small scenery and anything invisible casts no shadow. The world had
-- about 20,000 shadow casters; shadows from props smaller than a person add nothing you notice.
-- Since 2026-11-15 (phones ran hot again) only the houses, the trees and the farm monsters cast shadows: walls,
-- facades, fences, stands and props no longer do, and the rule holds for parts built later too (the road, arenas).
do local n=0
 local TREES={W_TreeA=true,W_TreeB=true,W_TreeC=true,MR_ForestTree=true,MR_TwistedTree=true,AV_DeadTree=true,AC_PlanterTree=true}
 local function keeps(q)
  if q.Transparency<.95 and TREES[q:GetAttribute("ArtAsset") or ""] then return true end
  local m=q:FindFirstAncestorWhichIsA("Model")
  while m do
   if m.Name=="House" or m.Name=="Zombie" then return q.Transparency<.95 end
   m=m.Parent and m.Parent:FindFirstAncestorWhichIsA("Model")
  end
  return false
 end
 local function trim(q) if q:IsA("BasePart") and q.CastShadow and not keeps(q) then q.CastShadow=false;n+=1 end end
 for _,q in workspace.DigAZombie:GetDescendants() do trim(q) end
 workspace.DigAZombie.DescendantAdded:Connect(trim)
 print("Shadows off for",n,"parts")
end
print("DigAZombie ready; Studio memory:",D.Memory)

