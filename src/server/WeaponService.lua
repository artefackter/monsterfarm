local RS=game.ReplicatedStorage;local C=require(RS.Shared.Config.WeaponConfig);local Rules=require(RS.Shared.WeaponRules)
local Up=require(RS.Shared.WeaponUpgrades)
local Skins=require(RS.Shared.WeaponSkins)
local SC=require(RS.Shared.Config.ShopConfig);local D=require(script.Parent.DataService);local P=require(script.Parent.PlotService)
local R=require(script.Parent.RaidService);local M=require(script.Parent.MutantService);local A=require(script.Parent.AnalyticsTracker)
local W={Sessions={},ActionTimes={},Colliders={}};local rng=Random.new();local rem
-- Magazine size with the player's upgrades (WeaponUpgrades); the plain config until the profile is there.
-- What the gun does for this player now: its upgrades, and - held as a pair (WeaponConfig.Dual) - twice the rate
-- and the magazine, a longer reload.
local function statsOf(d,id)
 local s=Up.Stats_(d,id)
 if d.dualEquipped and d.equippedWeapon==id and d.dualWeapons and d.dualWeapons[id] then
  s.FireRate*=C.Dual.FireRate;s.Magazine=math.ceil(s.Magazine*C.Dual.Magazine);s.Reload=math.floor(s.Reload*C.Dual.Reload*100+.5)/100;s.Dual=true
 end
 return s
end
local function magazine(p,id) local d=D.Profiles[p];return d and statsOf(d,id).Magazine or C[id].Magazine end
function W.Session(p)
 local s=W.Sessions[p];if not s then s={ammo={},reload={},nextShot=0,requestAt=0};W.Sessions[p]=s;for _,id in ipairs(C.Order) do s.ammo[id]=magazine(p,id) end end
 for id,finish in pairs(s.reload) do if os.clock()>=finish then s.reload[id]=nil;s.ammo[id]=magazine(p,id) end end;return s
end
function W.Push(p,lazy)
 local d=D.Profiles[p];if not d or not rem then return end;local s=W.Session(p)
 s.holstered=d.activeSlot~=2;p:SetAttribute("EquippedWeapon",d.equippedWeapon);p:SetAttribute("EquippedWeaponSkin",d.weaponSkins and d.weaponSkins[d.equippedWeapon] or "Default");p:SetAttribute("EquippedWeaponDual",d.dualEquipped==true);p:SetAttribute("CarryingZombie",false)
 local ends=s.reload[d.equippedWeapon];p:SetAttribute("WeaponHolstered",s.holstered==true);p:SetAttribute("WeaponReloadUntil",ends and workspace:GetServerTimeNow()+math.max(0,ends-os.clock()) or 0);if p:GetAttribute('Mutagen')~=d.mutagen then p:SetAttribute('Mutagen',d.mutagen or 0) end;local stats=statsOf(d,d.equippedWeapon);if p:GetAttribute("WeaponDamage")~=stats.Damage then p:SetAttribute("WeaponDamage",stats.Damage) end
 if p:GetAttribute("WeaponRange")~=stats.Range then p:SetAttribute("WeaponRange",stats.Range) end;if p:GetAttribute("WeaponReloadTime")~=stats.Reload then p:SetAttribute("WeaponReloadTime",stats.Reload) end
 -- lazy (the four-times-a-second loop): sent only when something it shows has changed - it was sent whole every
 -- quarter of a second to everyone, gun in hand or not (2026-11-23, performance)
 if lazy then
  local kills=0;for _,n in pairs(d.ruinKills or {}) do kills+=n end
  local sig=table.concat({d.equippedWeapon,tostring(s.ammo[d.equippedWeapon]),ends and 1 or 0,s.holstered and 1 or 0,math.floor(d.coins or 0),d.mutagen or 0,kills,d.dualEquipped and 1 or 0},"|")
  if s.pushed==sig then return end
  s.pushed=sig
 else s.pushed=nil end
 rem.WeaponState:FireClient(p,{freeUpgrade=require(script.Parent.TutorialService).FreeWeaponUpgrade(d),holstered=s.holstered==true,owned=d.weapons,dual=d.dualEquipped==true,dualOwned=d.dualWeapons,dualKills=d.dualKills,mainComplete=Rules.MainComplete(d),skins=table.clone(d.weaponSkins or {}),skinsOwned=table.clone(Skins.Init(d)),equipped=d.equippedWeapon,skin=d.weaponSkins and d.weaponSkins[d.equippedWeapon] or "Default",ammo=s.ammo[d.equippedWeapon],reloadLeft=ends and math.max(0,ends-os.clock()) or 0,magazine=stats.Magazine,fireRate=stats.FireRate,range=stats.Range,reload=stats.Reload,kills=d.ruinKills,upgrades=d.weaponUpgrades,mutagen=d.mutagen or 0,coins=d.coins})
end
-- A gun earned in the ruins (WeaponConfig.Unlock): it is yours, and everyone hears about it.
function W.Grant(p,d,id)
 if d.weapons[id] then return end
 d.weapons[id]=true
 local Loc=require(RS.Shared.Locale);rem.Notice:FireClient(p,"weaponUnlocked",{weapon=Loc.text(id,Loc.lang(p))})
 W.Push(p)
end
-- A pair earned on the second lap (WeaponConfig.Dual, WeaponRules.EarnedDual).
function W.GrantDual(p,d,id)
 if not d.weapons[id] or d.dualWeapons[id] then return end
 d.dualWeapons[id]=true
 local Loc=require(RS.Shared.Locale);local lang=Loc.lang(p)
 rem.Notice:FireClient(p,"weaponUnlocked",{weapon=Loc.text("weaponDual",lang,{name=Loc.text(id,lang)})})
 W.Push(p)
end
-- Everything the kills so far have earned: guns first; the last of them opens the second lap, whose first pair
-- (the starting gun's) comes with it.
function W.Earn(p,d)
 for _,id in ipairs(Rules.Earned(d)) do W.Grant(p,d,id) end
 for _,id in ipairs(Rules.EarnedDual(d)) do W.GrantDual(p,d,id) end
end
-- Taking a gun in hand, alone or as a pair: a fresh magazine either way (the two differ in size).
local function hold(p,d,id,dual)
 local was=d.equippedWeapon==id and d.dualEquipped==true
 d.equippedWeapon=id;d.dualEquipped=dual==true
 if was~=d.dualEquipped then local s=W.Session(p);s.reload[id]=nil;s.ammo[id]=magazine(p,id) end
end
-- Guns earned before this rule existed (or while the server was down) are handed over on join.
function W.Join(p)
 local d=D.Profiles[p];if not d then return end
 W.Earn(p,d)
end
function W.Reload(p)
 local d=D.Profiles[p];if not d then return false end;local id=d.equippedWeapon;local s=W.Session(p);if not require(script.Parent.ActionService).Ready(p) or d.activeSlot~=2 then return false end
 -- a reload is never "denied" (owner, 2026-11-14): a full magazine reloads anyway; holstered or busy just does nothing
 if s.holstered or os.clock()<(s.drawUntil or 0) or s.reload[id] then return true end
 s.reload[id]=os.clock()+statsOf(d,id).Reload;W.Push(p);return true -- upgraded guns reload faster
end
function W.Action(p,op,id)
 local d=D.Profiles[p];if not d then return false end
 if op=="sync" then W.Push(p);return true end
 if op=="reload" then return W.Reload(p) end
 if op=='holster' then return false end
 if op=="skin" then
  if not require(script.Parent.ActionService).CanAct(p) then return false end
  local weapon,skin=string.match(type(id)=="string" and id or "","^(%a+%d*):(%a+)$")
  if not weapon or not Skins.Select(d,weapon,skin) then return false end
  W.Push(p);return true
 end
 if op=="skinCase" then
  -- a skin case, at the weapon stall: one of its skins by weight; one already owned pays part of the price back
  local case=require(RS.Shared.Config.SkinCaseConfig)[id];if type(case)~="table" or not case.Price then return false end
  -- (from anywhere since 2026-11-23: the skins page opens from its button on the screen, not only at the stall)
  if not require(script.Parent.ActionService).CanAct(p) then return false end
  if d.coins<case.Price then return false end
  local owned=Skins.Init(d);local total=0;for _,e in case.Skins do total+=e.Weight end
  local r=rng:NextNumber()*total;local won=case.Skins[#case.Skins]
  for _,e in case.Skins do r-=e.Weight;if r<=0 then won=e;break end end
  local duplicate=owned[won.Skin]==true;local refund=duplicate and math.floor(case.Price*case.Refund) or 0
  d.coins-=case.Price-refund;owned[won.Skin]=true
  A.Economy(p,-(case.Price-refund),d.coins,"SkinCase");W.Push(p)
  rem.SkinCaseOpened:FireClient(p,{case=id,skin=won.Skin,tier=won.Tier,duplicate=duplicate,refund=refund})
  return true
 end
 if op=="upgrade" then
  -- id is "<weapon>:<stat>"; the rules decide, the server pays
  local weapon,stat=string.match(type(id)=="string" and id or "","^(%a+%d*):(%a+)$")
  if not weapon or not C[weapon] then return false end
  -- the tutorial's workbench step: one upgrade free (TutorialService)
  local T=require(script.Parent.TutorialService);local free=T.FreeWeaponUpgrade(d)
  d.freeUpgrade=free or nil;local ok,coins=Up.Buy(d,weapon,stat);d.freeUpgrade=nil;if not ok then return false end
  if free then T.Advance(p,d,T.Weapon) end
  if stat=="Magazine" then local s=W.Session(p);if not s.reload[weapon] then s.ammo[weapon]=magazine(p,weapon) end end
  A.Economy(p,-coins,d.coins,"WeaponUpgrade");W.Push(p);return true
 end
 if not require(script.Parent.ActionService).CanAct(p) then return false end
 if type(id)~="string" or not table.find(C.Order,id) then return false end
 if op=="buy" then
  -- no money any more: a gun is yours once you have hunted enough in its location (WeaponConfig.Unlock); the
  -- tutorial's gun is free on its last step
  if d.weapons[id] or not (table.find(Rules.Earned(d),id) or W.TutorialGun(d)==id) then return false end
  W.Grant(p,d,id)
  if W.TutorialGun(d)==id then hold(p,d,id,false);W.FinishTutorial(p,d) end
 elseif op=="equip" then if not d.weapons[id] then return false end;hold(p,d,id,false);if W.TutorialGun(d)==id then W.FinishTutorial(p,d) end
 elseif op=="buyDual" then
  if d.dualWeapons[id] or not table.find(Rules.EarnedDual(d),id) then return false end
  W.GrantDual(p,d,id)
 elseif op=="equipDual" then if not d.weapons[id] or not d.dualWeapons[id] then return false end;hold(p,d,id,true)
 else return false end
 W.Push(p);return true
end
-- The tutorial's gunsmith step (owner, 2026-11-15; TutorialService): after the first road grave is planted, go to
-- the gunsmith and take the Double barrel (WeaponConfig.TutorialGun), free. Taking it - or picking it, if the kills
-- already won it - moves on to the workbench step.
function W.TutorialGun(d)
 local T=require(script.Parent.TutorialService)
 return d and not d.tutorialDone and d.tutorialStep==T.Gunsmith and C.TutorialGun or nil
end
function W.FinishTutorial(p,d)
 local T=require(script.Parent.TutorialService);T.Advance(p,d,T.Gunsmith)
end
-- On reaching the gunsmith step: one who already holds the gun (won with kills on the way) is done at once.
function W.TutorialStep(p,d)
 local id=W.TutorialGun(d)
 if id and d.weapons[id] and d.equippedWeapon==id then W.FinishTutorial(p,d) end
end
-- What a shot (or a line of sight) hits first: the map's solid parts and, unless wallsOnly, the monsters' hitboxes.
-- 2026-11-23 (performance): the list of the map's solid parts - about 28,000 are looked through - was built anew
-- for every pellet of every shot. Now it is kept: looked through again a quarter of a second after parts came or
-- went, and every few seconds anyway (a door that opened). The monsters are a second, short list and a second ray;
-- the nearer of the two hits is the answer, as one ray among them all gave it.
local wallParams,wallsAt
function W.Walls()
 local now=os.clock()
 if not wallParams or (W.WallsDirty and now-wallsAt>.25) or now-wallsAt>3 then
  local include={}
  for part in pairs(W.Colliders) do if part.Parent and part.CanCollide and part.CanQuery then table.insert(include,part) end end
  wallParams=RaycastParams.new();wallParams.FilterType=Enum.RaycastFilterType.Include;wallParams.FilterDescendantsInstances=include;wallParams.RespectCanCollide=false
  wallsAt=now;W.WallsDirty=false
 end
 return wallParams
end
function W.Raycast(origin,delta,wallsOnly)
 local hit=workspace:Raycast(origin,delta,W.Walls())
 if wallsOnly then return hit end
 local bodies={}
 for _,a in pairs(M.Live) do if a.model.PrimaryPart then table.insert(bodies,a.model.PrimaryPart) end end
 if #bodies==0 then return hit end
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances=bodies;params.RespectCanCollide=false
 local body=workspace:Raycast(origin,delta,params)
 if body and (not hit or (body.Position-origin).Magnitude<(hit.Position-origin).Magnitude) then return body end
 return hit
end
-- Where a ray enters a box (cf, half its size), in studs from origin along direction (a unit vector); 0 from
-- inside it, nil if it misses.
local function boxHit(origin,direction,cf,half)
 local o,d=cf:PointToObjectSpace(origin),cf:VectorToObjectSpace(direction)
 local near,far=0,math.huge
 for _,axis in ipairs({"X","Y","Z"}) do
  local oa,da,ha=o[axis],d[axis],half[axis]
  if math.abs(da)<1e-6 then
   if math.abs(oa)>ha then return nil end
  else
   local t1,t2=(-ha-oa)/da,(ha-oa)/da;if t1>t2 then t1,t2=t2,t1 end
   near=math.max(near,t1);far=math.min(far,t2)
   if near>far then return nil end
  end
 end
 return near
end
-- target, origin: the monster the client shot at and where its own head was (WeaponConfig.Lag); both may be nil.
function W.Fire(p,id,aim,target,origin)
 if type(id)~="string" or not table.find(C.Order,id) or not Rules.ValidAim(aim) then return false end
 if workspace:GetServerTimeNow()<(p:GetAttribute("RoadBatUntil") or 0) or workspace:GetServerTimeNow()<(p:GetAttribute("RoadStunnedUntil") or 0) then return false end
 local d=D.Profiles[p];if not require(script.Parent.ActionService).Ready(p) or not d or d.activeSlot~=2 or not d.weapons[id] or d.equippedWeapon~=id or p:GetAttribute("InHouse") then return false end -- nobody shoots through the floor
 local ch=p.Character;local head=ch and ch:FindFirstChild("Head");local h=ch and ch:FindFirstChildOfClass("Humanoid")
 if not head or not h or h.Health<=0 then return false end
 local stats=statsOf(d,id) -- range, rate and damage with the player's upgrades (and the pair's rate)
 -- the shot as the shooter saw it, if that is near enough the server's own picture (WeaponConfig.Lag)
 local seen
 if type(target)=="string" and #target<=12 and Rules.ValidAim(origin) then
  local a=M.Live[target];local part=a and a.model.PrimaryPart;local K=C.Lag
  if part and (origin-head.Position).Magnitude<=K.Origin+math.max(h.WalkSpeed,30)*K.Seconds
   and (aim-part.Position).Magnitude<=K.Target+(a.attack and a.attack.dashing and K.Dash or (a.speed or 30)*1.3)*K.Seconds then
   seen={a=a,cf=part.CFrame.Rotation+aim,half=part.Size/2+Vector3.one*K.Pad}
  end
 end
 local from=seen and origin or head.Position
 local delta=aim-from;if delta.Magnitude<.01 or delta.Magnitude>stats.Range then return false end
 require(script.Parent.RoadService).Reveal(p) -- a shot from a bush gives the shooter away
 local s=W.Session(p);local cfg=C[id];local now=os.clock()
 if s.holstered or now<(s.drawUntil or 0) or p:GetAttribute("Training") or now+C.RateSlack<s.nextShot or s.reload[id] or s.ammo[id]<=0 then return false end
 local crit=rng:NextNumber()<stats.CritChance
 s.nextShot=math.max(now-C.RateSlack,s.nextShot)+1/stats.FireRate;s.ammo[id]-=1 -- (shots arrive in bunches: WeaponConfig.RateSlack)
 local look=CFrame.lookAt(Vector3.zero,delta.Unit);local hits={};local ends={}
 -- Shot from inside the hitbox of the monster aimed at (owner, 2026-11-22: "in a boss fight it may simply stop
 -- taking damage"): a ray that starts inside a part does not find it, so with a big boss standing over the shooter
 -- every pellet flew through it - measured, a fifth to a quarter of a fight with the late bosses. Those pellets
 -- land on it outright.
 local inside
 for _,a in pairs(seen and {} or M.Live) do -- (a shot taken as its shooter saw it counts the same thing itself, below)
  local part=a.model.PrimaryPart
  if part then
   local half=part.Size/2+Vector3.one;local v,w=part.CFrame:PointToObjectSpace(head.Position),part.CFrame:PointToObjectSpace(aim)
   if math.abs(v.X)<=half.X and math.abs(v.Y)<=half.Y and math.abs(v.Z)<=half.Z and math.abs(w.X)<=half.X and math.abs(w.Y)<=half.Y and math.abs(w.Z)<=half.Z then inside=a;break end
  end
 end
 for _=1,inside and cfg.Pellets or 0 do hits[inside.id]=(hits[inside.id] or 0)+stats.Damage*(crit and stats.CritMult or 1);table.insert(ends,aim) end
 for _=1,inside and 0 or cfg.Pellets do
  local angle=rng:NextNumber(0,math.pi*2);local radius=math.tan(math.rad(cfg.Spread))*math.sqrt(rng:NextNumber())
  local direction=look:VectorToWorldSpace(Vector3.new(math.cos(angle)*radius,math.sin(angle)*radius,-1).Unit)
  local t=seen and boxHit(from,direction,seen.cf,seen.half)
  if t and t<=stats.Range+1 and not W.Raycast(from,direction*math.max(t,.05),true) then
   hits[seen.a.id]=(hits[seen.a.id] or 0)+stats.Damage*(crit and stats.CritMult or 1);table.insert(ends,from+direction*t)
  else
   local hit=W.Raycast(head.Position,direction*stats.Range);table.insert(ends,hit and hit.Position or head.Position+direction*stats.Range)
   local model=hit and hit.Instance.Parent;local mid=model and model:GetAttribute("MutantId");if mid and M.Live[mid] and (hit.Position-head.Position).Magnitude<=stats.Range+1 then hits[mid]=(hits[mid] or 0)+stats.Damage*(crit and stats.CritMult or 1) end
  end
 end
 local petBoost=1+require(script.Parent.PetService).GetBonuses(p).damagePct -- (the zip shark: PetConfig, 2026-11-29)
 for mid,damage in pairs(hits) do M.Damage(M.Live[mid],math.floor(damage*petBoost+.5),p,crit) end
 p:SetAttribute("CombatAim",aim);p:SetAttribute("CombatAimUntil",workspace:GetServerTimeNow()+C.PoseHold)
 local left=false;if stats.Dual then s.left=not s.left;left=s.left end -- a pair fires in turn: right, left
 rem.WeaponFX:FireAllClients(p.UserId,id,head.Position,ends,aim,next(hits)~=nil,left);W.Push(p);return true
end
function W.Init()
 rem=RS.Remotes
 for _,name in ipairs({"WeaponFire","WeaponAction","WeaponState","WeaponFX","SkinCaseOpened"}) do local r=Instance.new("RemoteEvent");r.Name=name;r.Parent=rem end
 local function track(part)
  if part:IsA("BasePart") and not part:FindFirstAncestorOfClass("Tool") then
   local world=workspace:FindFirstChild("DigAZombie")
   if world and part:IsDescendantOf(world) and not part:FindFirstAncestor("Zombie") and not part:FindFirstAncestor("Shopkeeper") then W.Colliders[part]=true;W.WallsDirty=true end
  end
 end
 for _,part in ipairs(workspace:GetDescendants()) do track(part) end
 workspace.DescendantAdded:Connect(track);workspace.DescendantRemoving:Connect(function(p) if W.Colliders[p] then W.Colliders[p]=nil;W.WallsDirty=true end end)
 rem.WeaponFire.OnServerEvent:Connect(function(p,...)
  local n=select("#",...);if n~=2 and n~=4 then return end -- (the gun and the aim; and the monster shot at and the shooter's own place)
  local s=W.Session(p);local now=os.clock()
  if now-s.requestAt>=1 then s.requestAt=now;s.requests=0 end
  s.requests=(s.requests or 0)+1;if s.requests>C.RequestsPerSecond then return end -- a flood (WeaponConfig)
  W.Fire(p,...)
 end)
 rem.WeaponAction.OnServerEvent:Connect(function(p,op,id,...)
  if select("#",...)>0 or type(op)~="string" or #op>20 or (id~=nil and (type(id)~="string" or #id>20)) then return end
  local now=os.clock();if now-(W.ActionTimes[p] or -math.huge)<C.ActionInterval then return end;W.ActionTimes[p]=now
  if not W.Action(p,op,id) and op~="reload" then rem.Notice:FireClient(p,"weaponDenied") end -- a reload never complains
 end)
 game.Players.PlayerRemoving:Connect(function(p) W.Sessions[p]=nil;W.ActionTimes[p]=nil end)
 -- Mutagen: a chance drop from every monster killed in the ruins (WeaponUpgrades.Drop)
 M.OnRoadKill=function(killer,a,pos)
  local d=D.Profiles[killer];if not d then return end
  if a.road then require(script.Parent.QuestService).Track(killer,"ruinKill",1) end -- (the "ruins" quest, 2026-11-29)
  -- the hunt that earns guns: every monster killed out on the road counts for its location
  if a.road and a.biome and d.ruinKills and d.ruinKills[a.biome] then
   -- (the second lap counts its own kills, from the moment the main list was complete: WeaponConfig.Dual)
   if d.dualKills and d.dualKills[a.biome] and Rules.MainComplete(d) then d.dualKills[a.biome]+=1 end
   d.ruinKills[a.biome]+=1
   W.Earn(killer,d)
  end
  local amount=Up.DropFor(a.biome,a.boss==true,a.night==true,rng:NextNumber())
  if amount<=0 then return end
  -- (the gift mimic: PetConfig, 2026-11-29 - its share more; what is left of a whole vial is the chance of one)
  local more=amount*require(script.Parent.PetService).GetBonuses(killer).mutagenPct
  amount+=math.floor(more);if rng:NextNumber()<more%1 then amount+=1 end
  d.mutagen=(d.mutagen or 0)+amount;killer:SetAttribute("Mutagen",d.mutagen)
  rem.Notice:FireClient(killer,"mutagenDrop",{n=amount,pos=pos}) -- the client flies vials from pos to the counter;W.Push(killer)
 end
 task.spawn(function() while task.wait(.25) do for p in pairs(W.Sessions) do W.Push(p,true) end end end)
end
return W
