-- The commands that hand out resources, guns and the rest, and set a test up. In Studio anyone playing may use them,
-- as before. Since 2026-11-23 (owner: "an admin panel, or teach me the console commands, so that a player can be
-- given resources, weapons and so on") the admins have them in the live game too (Config.AdminConfig):
--   in the chat   /a coins 1000000            for yourself
--                 /a @nick coins 1000000      for a player on this server (the start of the name is enough)
--                 /a help                     the list of commands
--   in the developer console's server tab (F9, the owner only)
--                 game.ServerStorage.PetDebugCommand:Invoke(game.Players.Nick,"coins","1000000")
-- The answer comes back as a system line in the admin's chat. Nobody else's message is looked at.
local STUDIO=game:GetService("RunService"):IsStudio()
local Pet=require(script.Parent.PetService);local D=require(script.Parent.DataService);local C=require(game.ReplicatedStorage.Shared.Config.PetConfig)
local function execute(p,command,arg,value)
 local d=D.Profiles[p];if not d then return false end
 if command=="pet" and C.Power[arg] then local tier=tonumber(value) or 1;if tier%1==0 and tier>=1 and tier<=#C.Tiers then Pet.Grant(p,arg,tier) else return false end
 elseif command=="dex" then
  -- /dex DeerFarmer,DeerPunk: those monsters count as found (the Monsterdex, their rewards waiting)
  -- (only the monsters there are: a made-up name stayed in the dex and counted for the income bonus)
  local Col=require(game.ReplicatedStorage.Shared.MonsterCollection)
  d.zombiedex=d.zombiedex or {};for id in string.gmatch(arg or "","[^,]+") do if not Col.Models[id] then return false end end
  for id in string.gmatch(arg or "","[^,]+") do d.zombiedex[id..":None"]=true end
  require(script.Parent.ActionService).Push(p)
 elseif command=="speed" then
  -- /speed n: speed points (the number on screen); the run follows at once
  local n=tonumber(arg);if not n or n~=n then return false end;d.speedPoints=math.clamp(math.floor(n),0,1e12)
 elseif command=="pass" then
  -- /pass Key [off]: own (or lose) a store pass - DoubleCoins, DoubleTraining, DoubleGrowth (StoreConfig); nothing is bought
  local S=require(game.ReplicatedStorage.Shared.Config.StoreConfig);if not S.Passes[arg] then return false end
  d.passes[arg]=value~="off" or nil;require(script.Parent.StoreService).Refresh(p)
  if arg=="DoubleGrowth" then require(script.Parent.GraveService).Render(p,d) end
 elseif command=="buy" then
  -- /buy Key: what a paid receipt for that store product gives - CoinsS, CoinsM, CoinsL, Revive, GrowAll,
  -- StarterPack, WeekendPack (nothing is charged, and a pack's offer is not asked about). Returns what it gave, as JSON.
  local St=require(script.Parent.StoreService)
  local got=St.Give(p,d,"debug-"..tostring(os.clock()),arg)
  if got and arg=="Revive" then require(script.Parent.RoadService).ReviveBought(p) end
  St.Refresh(p)
  return got and game:GetService("HttpService"):JSONEncode(got) or false
 elseif command=="storetime" then
  -- /storetime hours: the store's clock runs that many hours ahead (0: the real time) - to see a weekend's offer
  local n=tonumber(arg);if not n or n~=n then return false end
  local St=require(script.Parent.StoreService);St.Shift=math.floor(math.clamp(n,-9000,9000)*3600);St.Refresh(p)
 elseif command=="firstjoin" then
  -- /firstjoin hours: the profile was first seen that many hours ago (the Starter Pack's 48 hours run from it);
  -- /firstjoin reset: no pack has been bought yet
  local St=require(script.Parent.StoreService)
  if arg=="reset" then d.offers={} else local n=tonumber(arg);if not n or n~=n then return false end;d.firstJoin=St.Now()-math.floor(math.clamp(n,0,90000)*3600) end
  St.Refresh(p)
 elseif command=="health" then
  -- /health n: health points (the hearts trained on the treadmill: RoadRules.Hearts)
  local n=tonumber(arg);if not n or n~=n then return false end;d.healthPoints=math.clamp(math.floor(n),0,1e12)
 elseif command=="bank" then
  -- /bank n: that much offline income on the farm heap, to look at its size
  local n=tonumber(arg);if not n or n~=n then return false end;d.farmBank=math.clamp(n,0,1e15);require(script.Parent.BankService).Add(p,d,0)
 elseif command=="coins" then local n=tonumber(arg);if n and n==n then d.coins+=math.clamp(n,0,C.DebugMaxCoins) else return false end
 elseif command=="ripe" then local GC=require(game.ReplicatedStorage.Shared.Config.GraveConfig);for _,g in ipairs(d.graves) do if GC[g.type] then g.plantedAt=os.time()-GC[g.type].Seconds end end
 elseif command=="phase" and (arg=="day" or arg=="night") then workspace:SetAttribute("DebugPhase",arg)
 -- played N: the profile has N seconds of play behind it (the newcomer's hour - NewbieConfig - is over at 3600:
 -- a newcomer neither hits anybody nor is hit, so melee between people cannot be tried in a fresh profile)
 elseif command=="played" and tonumber(arg) then local d=require(script.Parent.DataService).Profiles[p];local n=tonumber(arg);if not d or n~=n then return false end;d.playTime=math.clamp(math.floor(n),0,1e9)
 elseif command=="bloodmoon" then
  -- /bloodmoon: night now, and the giant breaks out at once
  workspace:SetAttribute("DebugPhase","night");return require(script.Parent.BloodMoonService).Start()
 elseif command=="giant" then
  -- /giant n: hit the Blood Moon giant for n as this player
  local A=require(script.Parent.BloodMoonService).Active;local n=tonumber(arg);if not A or not n or n~=n or n<=0 then return false end
  return require(script.Parent.MutantService).Damage(A.a,math.min(n,1e12),p)
 elseif command=="house" then
  -- /house n: build the house at level n at once (to look at every level)
  local n=tonumber(arg);local HC=require(game.ReplicatedStorage.Shared.Config.HouseConfig);if not n or not HC.Levels[n] then return false end
  d.houseLevel=n;d.houseEnds=nil;require(script.Parent.HouseService).Refresh(p,d);require(script.Parent.InterfaceService).Refresh(p)
 elseif command=="treadmill" then
  local n=tonumber(arg);local RC=require(game.ReplicatedStorage.Shared.Config.RoadConfig);if not n or not RC.Treadmill[n] then return false end
  d.treadmill=n;require(script.Parent.HouseService).RefreshTreadmill(p,d);require(script.Parent.InterfaceService).Refresh(p)
 elseif command=="raid" then
  -- /raid [n]: send n night raiders at your farm now (needs /farm first)
  local n=math.clamp(tonumber(arg) or 3,1,8);local M=require(script.Parent.MutantService);local ok=false
  for _=1,n do if M.Spawn(p) then ok=true end end
  return ok
 elseif command=="fence" then
  -- /fence n: the fence and gate at level n
  local FC=require(game.ReplicatedStorage.Shared.Config.FenceConfig);local n=tonumber(arg);if not n or not FC.Levels[n] then return false end
  d.fenceLevel=n;require(script.Parent.FenceService).Join(p,d);require(script.Parent.InterfaceService).Refresh(p)
 elseif command=="kills" then
  -- /kills i n: count n monsters killed in location i (guns unlock with them)
  local i,n=tonumber(arg),tonumber(value);if not i or not n or n~=n or not d.ruinKills or not d.ruinKills[i] then return false end
  n=math.clamp(math.floor(n),0,1e6)
  -- (once the main list of guns is complete these count for the pairs too, as real kills do)
  if d.dualKills and d.dualKills[i] and require(game.ReplicatedStorage.Shared.WeaponRules).MainComplete(d) then d.dualKills[i]+=n end
  d.ruinKills[i]+=n;require(script.Parent.WeaponService).Join(p)
 elseif command=="mutagen" then
  -- /mutagen n: that much mutagen more (the guns' upgrades cost it)
  local n=tonumber(arg);if not n or n~=n then return false end
  d.mutagen=math.clamp(math.floor((d.mutagen or 0)+n),0,1e9);require(script.Parent.WeaponService).Push(p)
 elseif command=="revives" then
  -- /revives n: that many risings more in stock (the boss fights)
  local n=tonumber(arg);if not n or n~=n then return false end
  d.revives=math.clamp(math.floor((d.revives or 0)+n),0,999);require(script.Parent.StoreService).Refresh(p)
 elseif command=="gun" then
  -- /gun Id [pair]: that gun (Deagle, Uzi, AK, MP5, M4, Pump, M249, AWP, Double, Magnum, Groza, SCAR, Minigun);
  -- with "pair", its pair as well
  local WC=require(game.ReplicatedStorage.Shared.Config.WeaponConfig);if not table.find(WC.Order,arg) then return false end
  local W=require(script.Parent.WeaponService);W.Grant(p,d,arg);if value=="pair" then W.GrantDual(p,d,arg) end;W.Push(p)
 elseif command=="guns" then
  -- /guns: every gun of the main list (the second lap, the pairs, starts); /guns all: every pair as well
  local W=require(script.Parent.WeaponService)
  for _,id in require(game.ReplicatedStorage.Shared.Config.WeaponConfig).Order do W.Grant(p,d,id);if arg=="all" then W.GrantDual(p,d,id) end end
  W.Join(p)
 elseif command=="skins" then
  -- /skins: every skin is yours
  local S=require(game.ReplicatedStorage.Shared.WeaponSkins);local owned=S.Init(d)
  for skin in S.Styles do owned[skin]=true end
  require(script.Parent.WeaponService).Push(p)
 elseif command=="boss" then
  -- /boss n: finish off the boss of location n as this player (to see the win and the portal home)
  local Road=require(script.Parent.RoadService);local cfg=Road.BossCfg[tonumber(arg) or 0];local a=cfg and cfg.Live
  if not a then return false end
  a.canHurt=nil -- from anywhere, asleep or not
  return require(script.Parent.MutantService).Damage(a,a.hp,p)
 elseif command=="poke" then
  -- /poke n [part]: hit boss n by the usual rules for 1, or for that part of its whole health (/poke 1 0.31 to see a
  -- stagger); false: it can't be hurt now - asleep, or a theft is on. /finish [kind]: the finisher, as the target
  -- does; kind (RoadConfig.Boss.Finisher.Kinds: SawPlunge ... PickSpike) picks which, whatever the weapon.
  -- /melee id: own and hold that melee weapon (ShovelConfig.Order).
  local Road=require(script.Parent.RoadService);local cfg=Road.BossCfg[tonumber(arg) or 0];local a=cfg and cfg.Live
  if not a then return false end
  local part=tonumber(value);if part and (part~=part or part<=0) then return false end
  return require(script.Parent.MutantService).Damage(a,part and (a.maxHp or a.hp)*math.min(part,1) or 1,p),a.mode,a.hp
 elseif command=="finish" then return require(script.Parent.RoadService).Finish(p,arg)
 elseif command=="melee" then
  local Melee=require(game.ReplicatedStorage.Shared.Config.ShovelConfig);if not Melee[arg or ""] or not table.find(Melee.Order,arg) then return false end
  d.shovels[arg]=true;d.equippedShovel=arg;require(script.Parent.ActionService).Push(p);return true
 elseif command=="hold" then
  -- /hold n [seconds]: keep boss n, already on its knees, down for that long (to look at a finisher's poses)
  local Road=require(script.Parent.RoadService);local cfg=Road.BossCfg[tonumber(arg) or 0];local a=cfg and cfg.Live
  if not a or not a.staggerUntil then return false end
  local seconds=tonumber(value) or 120;if seconds~=seconds then return false end;seconds=math.clamp(seconds,1,600);a.staggerUntil=os.clock()+seconds;a.model:SetAttribute("StaggeredUntil",workspace:GetServerTimeNow()+seconds)
 elseif command=="graves" then
  -- /graves Wooden,Stone,Marble,Golden,Lunar: plant those graves in the first grave spots (to look at the art); the
  -- grave slot is taken the way the hotbar does (planting needs it). /graves Stone,Marble growing: planted this
  -- second, still to grow (the store's x2 Grave Growth and Grow All Now)
  -- (2026-11-29: every word is checked first - a kind GraveConfig knows, a family MonsterCollection knows - and a
  -- wrong one gives nothing at all. "graves Diamond" and "bag stone" used to make a grave no rule could read:
  -- ProfileRepair tells what that did.)
  local G=require(script.Parent.GraveService);local Repair=require(game.ReplicatedStorage.Shared.ProfileRepair)
  for _,kind in string.split(arg or "",",") do
   local k,family=string.match(kind,"^(%a+):?(%a*)$");if not Repair.GraveKind(k) or (family~="" and not Repair.Family(family)) then return false end
  end
  d.tutorialDone=true
  for i,kind in string.split(arg or "",",") do
   local k,family=string.match(kind,"^(%a+):?(%a*)$") -- Stone:Deer plants a deer's grave (GraveService.Family)
   -- planted straight into the first free spot of the cemetery (no walking up to it), already ripe
   local g=G.New(k or kind);if family and family~="" then g.family=family end
   local slot=G.Slot(d);local point=require(game.ReplicatedStorage.Shared.PlacementRules).FindFree(d,"Grave")
   if slot and point then g.slot=slot;g.pos=point;g.plantedAt=value=="growing" and os.time() or 0;g.progress=nil;table.insert(d.graves,g) end
  end
  G.Render(p,d)
 elseif command=="bag" then
  -- /bag Stone:Deer,Marble: graves into the bag, unplanted (the crypt's icon flashes for them)
  local G=require(script.Parent.GraveService);local Repair=require(game.ReplicatedStorage.Shared.ProfileRepair)
  for _,kind in string.split(arg or "",",") do -- (every word checked first, as in "graves")
   local k,family=string.match(kind,"^(%a+):?(%a*)$");if not Repair.GraveKind(k) or (family~="" and not Repair.Family(family)) then return false end
  end
  for _,kind in string.split(arg or "",",") do
   local k,family=string.match(kind,"^(%a+):?(%a*)$");local g=G.New(k or kind);if family and family~="" then g.family=family end;table.insert(d.graveInventory,g)
  end
 elseif command=="tutorial" then
  -- /tutorial n: put the tutorial on step n (0-8; 9 = done), to check a step
  local n=tonumber(arg);if not n or n~=n or n%1~=0 or n<0 or n>9 then return false end
  d.tutorialStep=n;d.tutorialDone=n>=9;require(script.Parent.InterfaceService).Refresh(p);require(script.Parent.WeaponService).Push(p)
 elseif command=="traps" then
  -- /traps n: n traps in the bag
  local n=tonumber(arg);if not n or n~=n then return false end
  d.traps=math.clamp(math.floor(n),0,999);require(script.Parent.RoadGearService).Push(p)
 elseif command=="carry" then
  -- /carry Stone: a grave of that kind on your back, as if dug on the road
  if arg and not require(game.ReplicatedStorage.Shared.ProfileRepair).GraveKind(arg) then return false end
  require(script.Parent.RoadService).Carry(p,arg or "Stone")
 elseif command=="trapself" then
  -- /trapself on|off: your own traps catch you too (a trap only ever catches someone else carrying a grave)
  require(script.Parent.RoadGearService).CatchOwner=arg~="off"
 elseif command=="hearts" then
  -- /hearts n: n hearts on the road (to test without the road's monsters getting in the way)
  local n=tonumber(arg);if not n or n~=n then return false end
  n=math.clamp(math.floor(n),0,99)
  require(script.Parent.RoadService).Hearts[p]=n;p:SetAttribute("RoadHearts",n)
 elseif command=="faint" then
  -- /faint: the hearts run out (the road sends you back to its gate)
  require(script.Parent.RoadService).Faint(p)
 elseif command=="steal" then
  -- /steal n: dig a grave out of boss n's hoard at once (it wakes and gives chase)
  local Road=require(script.Parent.RoadService);local i=tonumber(arg) or 1
  for _,spot in Road.Spots do
   if spot.Guard==i and spot.Model and p.Character then
    p.Character:PivotTo(CFrame.new(Road.SpotPosition(spot,4)));task.wait(.3)
    return Road.Take(p,spot)
   end
  end
  return false
 elseif command=="grab" then
  -- /grab: pick up the nearest grave lying on the road (a dropped one too) as if the prompt were held
  local Road=require(script.Parent.RoadService);local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart");if not root then return false end
  local best,bestD
  for spot in pairs(Road.Drops) do if spot.Model then local dd=(Road.SpotPosition(spot,2)-root.Position).Magnitude;if not bestD or dd<bestD then best,bestD=spot,dd end end end
  if not best then return false end
  p.Character:PivotTo(CFrame.new(Road.SpotPosition(best,4)));task.wait(.3)
  return Road.Take(p,best)
 elseif command=="hitboss" then
  -- /hitboss n: step into arena n and hit its boss once (the arena shuts: the fight starts). n is the arena's number
  -- in RoadProgression.Arenas: three a location, so 12 is the fourth location's last
  local Road=require(script.Parent.RoadService);local cfg=Road.BossCfg[tonumber(arg) or 0];local a=cfg and cfg.Live
  local d=require(game.ReplicatedStorage.Shared.Config.RoadProgression).Arenas[tonumber(arg) or 0]
  if not a or not d or not p.Character then return false end
  p.Character:PivotTo(Road.At(d.PocketS,d.PocketX-d.PocketSide*40,4));task.wait(.3)
  return Road.Challenge(p) -- as the target button over the boss does
 elseif command=="reset" then
  -- /reset yes: this player's progress, all of it, back to a new player's (owner, 2026-11-29: "a full reset of a
  -- player's progress from the admin panel. Right down to 0"). The profile is made new and saved (DataService.Reset),
  -- their line in the top is removed, and a moment later they are sent out of the game to come back as a new
  -- player does - with no words of ours on the way out (Roblox's own). Who may ask, and the "yes": admin(), below.
  if arg~="yes" then return false end
  if not D.Reset(p) then return false end
  pcall(function() require(script.Parent.LeaderboardService).Remove(p.UserId) end)
  task.delay(1.5,function() if p.Parent then p:Kick() end end)
  return true
 elseif command=="farm" then
  -- /farm [n]: skip the tutorial and put n first-tier monsters out in the yard (night raids need a target)
  local Z=require(script.Parent.ZombieService);local Place=require(game.ReplicatedStorage.Shared.PlacementRules)
  d.tutorialDone=true;local n=math.clamp(tonumber(arg) or 4,1,16);local placed=0
  for gz=-4,32,7 do for gx=-34,34,7 do
   if placed<n then local z=Z.Roll({100},false,false,1);local point=Place.Point(gx,gz)
    if Place.InYard(point,Place.Radius("Zombie",z)) then z.zone="Field";z.slot=placed+1;z.pos=point;table.insert(d.zombies,z);placed+=1 end
   end
  end end
  Z.Render(p,d)
 elseif command=="give" then
  -- /give DeerMiner,RingMawKing: put those monsters out in the yard, at their catalog rarity (to look at the art)
  local Z=require(script.Parent.ZombieService);local Place=require(game.ReplicatedStorage.Shared.PlacementRules);local Col=require(game.ReplicatedStorage.Shared.MonsterCollection)
  local tierOf={};for _,e in Col.Catalog do tierOf[e.Id]=e.Tier end
  -- (each on the beds' freest seat, as "Place best" does - PlacementRules.FindFree; a fixed grid of the yard until
  -- 2026-11-27, which the beds have not covered since a row of them went)
  d.tutorialDone=true
  for _,id in string.split(arg or "",",") do
   if tierOf[id] then
    local z=Z.Roll({100},false,false,1);z.type=id;z.tier=tierOf[id]
    local point=Place.FindFree(d,"Worker",z)
    if point then z.zone="Field";z.slot=#d.zombies+1;z.pos=point;table.insert(d.zombies,z) end
   end
  end
  Z.Render(p,d)
 else return false end
 Pet.Push(p);return true
end
local Players=game:GetService("Players");local Admin=require(game.ReplicatedStorage.Shared.Config.AdminConfig)
local COMMANDS="coins speed health mutagen revives gun guns skins pet give graves bag traps kills pass buy house farm treadmill fence melee hearts phase played tutorial reset pvp hide show admin unadmin admins"
-- What only an owner may ask (2026-11-29, after a given admin's commands broke a server): the switches that change
-- the game for everybody on it - the store's clock, which decides what is on sale, and the traps' test switch.
local OWNER_ONLY={storetime=true,trapself=true}
local reply=Instance.new("RemoteEvent");reply.Name="AdminReply";reply.Parent=game.ReplicatedStorage:WaitForChild("Remotes")
-- Hiding (owner, 2026-11-29: "add a way to hide the admin logs, and that there is an admin panel at all"):
--   /a hide   the panel's button goes from the top row, the panel shuts, and no answer to a command is shown any
--             more - not in the chat, not as a toast; the commands themselves go on working
--   /a show   everything is back
-- Kept with the profile (adminHidden), so it holds over the next visit; told to the client by the player's attribute
-- AdminHidden. On a keyboard F2 still opens the hidden panel.
local function answer(p,text) if p:GetAttribute("AdminHidden")==true then return end;reply:FireClient(p,text) end
local function find(name)
 name=string.lower(name);if name=="" then return nil end
 for _,q in Players:GetPlayers() do if string.lower(q.Name):sub(1,#name)==name or string.lower(q.DisplayName):sub(1,#name)==name then return q end end
end
-- Giving the commands to somebody else (owner, 2026-11-29: "add a way to give admin to another player"):
--   /a admin nick      - nick: somebody in this server (the start of the name is enough), or a user id for one who is not
--   /a unadmin nick    - takes them back (the panel goes with them)
--   /a admins          - the user ids that have them
-- Only an owner may give and take (AdminConfig.Owner); an admin made this way cannot make another. The list lies in
-- the DataStore "GrowAMonsterAdmins_v1" - read as the server starts and again when somebody who is not an admin comes
-- in, so what was given in one server holds in the next one that player joins. (In Studio's memory mode nothing is
-- stored: a grant there lasts the session.)
local AdminStore=nil
if not (STUDIO and require(game.ReplicatedStorage.Shared.Config.ShopConfig).StudioMemory) then
 local ok,store=pcall(function() return game:GetService("DataStoreService"):GetDataStore("GrowAMonsterAdmins_v1") end)
 AdminStore=ok and store or nil
end
local handPanel=nil -- (set where the panel is handed out, below)
local function loadGranted()
 if not AdminStore then return end
 local ok,list=pcall(function() return AdminStore:GetAsync("list") end)
 if ok and type(list)=="table" then
  for id in Admin.Granted do Admin.Granted[id]=nil end
  for _,id in list do if type(id)=="number" then Admin.Granted[id]=true end end
 end
end
task.spawn(loadGranted)
local function saveGranted(id,on)
 if not AdminStore then return true end
 return (pcall(function() AdminStore:UpdateAsync("list",function(old)
  local list=type(old)=="table" and old or {};local at=table.find(list,id)
  if on and not at then table.insert(list,id) elseif not on and at then table.remove(list,at) end
  return list
 end) end))
end
local function grant(p,words)
 if words[1]=="admins" then
  local ids={};for id in Admin.Granted do table.insert(ids,tostring(id)) end;table.sort(ids)
  answer(p,"admins: "..(#ids>0 and table.concat(ids,", ") or "-"));return
 end
 if not (STUDIO or Admin.Owner(p)) then answer(p,"✖ "..words[1]);return end
 local on=words[1]=="admin";local who=(words[2] or ""):gsub("^@","")
 local target=find(who);local id=target and target.UserId or tonumber(who)
 if not id or id<=0 then answer(p,"✖ "..words[1].." "..who);return end
 target=target or Players:GetPlayerByUserId(id) -- (given by id while they are here: the panel comes at once all the same)
 Admin.Granted[id]=on or nil
 local saved=saveGranted(id,on)
 if target then
  if on then if handPanel then task.spawn(handPanel,target) end
  elseif not Admin.Is(target) then
   local gui=target:FindFirstChild("PlayerGui");local panel=gui and gui:FindFirstChild("AdminPanel");if panel then panel:Destroy() end
  end
 end
 answer(p,(saved and "✔ " or "✖ ")..words[1].." → "..(target and target.Name or tostring(id)))
end
-- words: what follows "/a". The command runs on the admin, or on the player named first with an "@".
local function admin(p,words)
 if words[1]=="help" or not words[1] then answer(p,"/a [@nick] "..(COMMANDS:gsub(" "," | ")));return end
 if words[1]=="admin" or words[1]=="unadmin" or words[1]=="admins" then grant(p,words);return end
 if words[1]=="hide" or words[1]=="show" then
  local hidden=words[1]=="hide";local d=D.Profiles[p]
  if d then d.adminHidden=hidden or nil end
  p:SetAttribute("AdminHidden",hidden or nil)
  answer(p,"✔ "..words[1]);return
 end
 local target=p
 if words[1]:sub(1,1)=="@" then
  target=find(words[1]:sub(2));if not target then answer(p,"✖ "..words[1]);return end
  table.remove(words,1)
  -- ("@nick admin", as the panel writes it with a player picked: the same as "admin nick")
  if words[1]=="admin" or words[1]=="unadmin" then grant(p,{words[1],tostring(target.UserId)});return end
 end
 if OWNER_ONLY[words[1]] and not (STUDIO or Admin.Owner(p)) then answer(p,"✖ "..words[1]);return end
 -- pvp (2026-12-02): would a melee blow of the admin's land on the player named, and if not, why - the rule's own
 -- answer (RoadGearService.CanHitPlayer) and what it is made of: both on the road, neither in the newcomer's first
 -- hour of play (minutes left of it), neither in a house, how far apart. Changes nothing. A blow that does not land
 -- says nothing to anybody, and the owner could not tell which rule had stopped his.
 if words[1]=="pvp" then
  local Gear=require(script.Parent.RoadGearService);local Road=require(script.Parent.RoadService)
  local stages=require(game.ReplicatedStorage.Shared.Config.NewbieConfig).Stages;local hour=stages[#stages].Until
  local function newcomer(q) local d=D.Profiles[q];return d and math.max(0,math.ceil((hour-(d.playTime or 0))/60)) or 0 end
  local a=p.Character and p.Character:FindFirstChild("HumanoidRootPart");local b=target.Character and target.Character:FindFirstChild("HumanoidRootPart")
  answer(p,string.format("pvp → %s: blow lands %s | on road: me %s, %s %s | newcomer min left: me %d, %s %d | apart %s",target.Name,tostring(Gear.CanHitPlayer(p,target)),
   tostring(Road.IsOnRoad(p)),target.Name,tostring(Road.IsOnRoad(target)),newcomer(p),target.Name,newcomer(target),a and b and string.format("%.0f",(a.Position-b.Position).Magnitude) or "?"))
  return
 end
 -- reset: an owner resets anybody, a given admin only themself; and nothing happens without the "yes" - the first
 -- answer shows the line to send.
 if words[1]=="reset" then
  if not (STUDIO or Admin.Owner(p) or target==p) then answer(p,"✖ reset → "..target.Name);return end
  if words[2]~="yes" then answer(p,"⚠ reset → "..target.Name..":  /a "..(target~=p and "@"..target.Name.." " or "").."reset yes");return end
 end
 local ok,result=pcall(execute,target,words[1],words[2],words[3])
 answer(p,(ok and result~=false and "✔ " or "✖ ")..table.concat(words," ",1,math.min(#words,3)).." → "..target.Name..((type(result)=="string" or not ok) and "  "..tostring(result) or ""))
end
local last={}
local function heard(p,message)
 if type(message)~="string" or #message>200 then return end
 -- (the chat's own command and the player's Chatted may both bring one message)
 local now=os.clock();local was=last[p];if was and was[1]==message and now-was[2]<.5 then return end;last[p]={message,now}
 local a=string.split(message," ");local first=a[1] or ""
 if first=="/a" or first=="/admin" then
  if not (STUDIO or Admin.Is(p)) then return end
  table.remove(a,1);admin(p,a)
 elseif STUDIO and first:sub(1,1)=="/" then execute(p,first:sub(2),a[2],a[3]) end
end
local function connect(p) p.Chatted:Connect(function(message) heard(p,message) end) end
Players.PlayerAdded:Connect(connect);for _,p in ipairs(Players:GetPlayers()) do connect(p) end
Players.PlayerRemoving:Connect(function(p) last[p]=nil end)
-- (the new chat does not pass an unknown "/word" on: "/a" is registered as its command)
do
 local chat=game:GetService("TextChatService")
 local c=Instance.new("TextChatCommand");c.Name="AdminCommand";c.PrimaryAlias="/a";c.SecondaryAlias="/admin";c.Parent=chat
 c.Triggered:Connect(function(source,text) local p=source and Players:GetPlayerByUserId(source.UserId);if p then heard(p,text) end end)
end
-- The admin panel (owner, 2026-11-28: "let us make an Admin Panel - I have put an admin kit into the project's folder -
-- so that one can test in the game"). The kit's interface, without its scripts and without its command engine
-- (HD Admin), lies in ServerStorage.AdminPanelKit (art/ui/admin-kit); a copy goes into the PlayerGui of those who may
-- use these commands and of nobody else, and the client's AdminPanel script brings it to life. What the panel sends
-- is the same line as the chat's "/a ...": it is checked here the same way and answered the same way.
do
 local run=Instance.new("RemoteEvent");run.Name="AdminRun";run.Parent=game.ReplicatedStorage:WaitForChild("Remotes")
 local lastRun={}
 run.OnServerEvent:Connect(function(p,text)
  if not (STUDIO or Admin.Is(p)) then return end
  if type(text)~="string" or #text>200 then return end
  local now=os.clock();if lastRun[p] and now-lastRun[p]<.2 then return end;lastRun[p]=now
  local words={};for w in string.gmatch(text,"%S+") do table.insert(words,w) end
  if words[1]=="/a" or words[1]=="/admin" then table.remove(words,1) end
  if #words==0 then return end
  admin(p,words)
 end)
 local function hand(p)
  if not (STUDIO or Admin.Is(p)) then loadGranted() end -- (given the commands in another server, maybe)
  if not (STUDIO or Admin.Is(p)) then return end
  local kit=game.ServerStorage:FindFirstChild("AdminPanelKit");if not kit then return end
  local gui=p:WaitForChild("PlayerGui",15);if not gui or gui:FindFirstChild("AdminPanel") then return end
  -- (whoever hid the panel last time gets it hidden: the profile says so, and is waited for - or the button would
  -- show for the moment before it loads)
  local since=os.clock();while p.Parent and not D.Profiles[p] and os.clock()-since<20 do task.wait(.2) end
  local d=D.Profiles[p];if d and d.adminHidden==true then p:SetAttribute("AdminHidden",true) end
  if not p.Parent or gui:FindFirstChild("AdminPanel") then return end
  local panel=kit:Clone();panel.Name="AdminPanel"
  -- (the badge in the panel's corner, in the kit's own words)
  panel:SetAttribute("Role",(game.CreatorType==Enum.CreatorType.User and p.UserId==game.CreatorId) and "OWNER" or Admin.Is(p) and "ADMIN" or "DEV")
  panel.Parent=gui
 end
 handPanel=hand
 Players.PlayerAdded:Connect(hand);for _,p in ipairs(Players:GetPlayers()) do task.spawn(hand,p) end
 Players.PlayerRemoving:Connect(function(p) lastRun[p]=nil end)
end
-- The server-side entry point (Studio's command bar; the live game's developer console, which only the owner has):
-- it lies in ServerStorage, out of the clients' reach.
local command=Instance.new("BindableFunction");command.Name="PetDebugCommand";command.OnInvoke=execute;command.Parent=game.ServerStorage
if STUDIO then local say=Instance.new("BindableFunction");say.Name="AdminSay";say.OnInvoke=function(p,message) heard(p,message);return true end;say.Parent=game.ServerStorage end -- (a test types "/a ..." as a player)
