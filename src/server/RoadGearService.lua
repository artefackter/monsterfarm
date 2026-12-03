-- All prices, targets, placement and trap contacts are decided on the server.
local Players=game:GetService("Players")
local RS=game.ReplicatedStorage
local C=require(RS.Shared.Config.RoadConfig)
local SC=require(RS.Shared.Config.ShopConfig)
local D=require(script.Parent.DataService)
local P=require(script.Parent.PlotService)
local Road=require(script.Parent.RoadService)
local Raid=require(script.Parent.RaidService)
local W=require(script.Parent.WeaponService)
local A=require(script.Parent.AnalyticsTracker)
local Models=require(RS.Shared.RoadGearModel)
local Actions=require(script.Parent.ActionService);local Shovels=require(RS.Shared.Config.ShovelConfig);local ActionRules=require(RS.Shared.ActionRules)
local Gear={Traps={},NextBat={},Requests={},Previous={}}
-- Gear.CatchOwner: Studio only (PetDebug /trapself), so a lone tester can be caught by their own trap.
local rem
local function root(p) return p.Character and p.Character:FindFirstChild("HumanoidRootPart") end
local function notice(p,key) rem.Notice:FireClient(p,key) end
function Gear.Push(p)
 local d=D.Profiles[p];if d then p:SetAttribute("RoadTraps",d.traps or 0) end
end
function Gear.Buy(p)
 local d=D.Profiles[p];local r=root(p);local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
 if not Actions.CanAct(p) or not d or not r or not h or h.Health<=0 or P.InHouse(p) or not require(script.Parent.InterfaceService).NearZone(p,"traps") then return false,"trapVisitShop" end
 if (d.traps or 0)>=C.Trap.MaxStock then return false,"trapStockFull" end
 if d.coins<C.Trap.Price then return false,"trapNoCoins" end
 d.coins-=C.Trap.Price;d.traps=(d.traps or 0)+1
 Gear.Push(p);A.Economy(p,-C.Trap.Price,d.coins,"TrapPurchase");notice(p,"trapBought");return true
end
local function insideHouse(p)
 local r=root(p);if not r then return false end
 for _,plot in P.Plots do local v=plot.Base:PointToObjectSpace(r.Position);if math.abs(v.X)<24 and v.Z>26 and v.Z<62 and v.Y>0 and v.Y<14 then return true end end
 return false
end
function Gear.CanHitPlayer(p,other)
 if p==other or insideHouse(p) or insideHouse(other) then return false end
 -- a newcomer under the boost can neither be shoved nor shove anyone (owner, 2026-11-13)
 local I=require(script.Parent.IncomeService);if I.IsNewbie(D.Profiles[other]) or I.IsNewbie(D.Profiles[p]) then return false end
 if Road.IsOnRoad(p) and Road.IsOnRoad(other) then return true end
 if not require(script.Parent.DayNightService).State() then return false end
 local r=Raid.Carriers[other] or Raid.Pending[other]
 return r and P.Assigned[r.owner] and P.Inside(p,P.Assigned[r.owner]) and P.Inside(other,P.Assigned[r.owner]) or false
end
-- claims: the user ids of those the swinger's own screen had inside the reach at the press (ShovelConfig.Lag);
-- nil from a bot, whose picture is the server's own.
function Gear.Bat(p,claims)
 -- (p may be a bot - BotService: its profile is among PlotService.Guests. A bot is hit as a player is, on the road:
 -- knocked down, its grave on the ground for whoever picks it up; and it hits a player the same way.)
 local d=D.Profiles[p] or P.Guests[p];if not d or d.activeSlot~=1 or not Actions.CanAct(p) or os.clock()<(Actions.State(p).switch or 0) then return false,'actionBlocked' end
 local now=os.clock();if now<(Gear.NextBat[p] or 0) then return false end
 local cfg=table.clone(Shovels[d.equippedShovel or ''] or Shovels[Shovels.Order[1]]);if Road.Carriers[p] then cfg.Damage*=Shovels.CarryDamage;cfg.Knockout*=Shovels.CarryKnockout;cfg.Distance*=Shovels.CarryDistance end;Gear.NextBat[p]=now+cfg.Cooldown;Road.CancelPickup(p);Road.Reveal(p)
 p:SetAttribute('RoadBatUntil',workspace:GetServerTimeNow()+Shovels.Swing);p:SetAttribute('RoadBatReadyAt',workspace:GetServerTimeNow()+cfg.Cooldown)
 local character=p.Character;local swingAt=workspace:GetServerTimeNow()
 p:SetAttribute('ShovelSwingAt',swingAt)
 -- Those the swinger's screen had inside the reach at the press are weighed now, as the press comes in, and not
 -- after the windup: is each no further off, by the server's picture, than the pace they run at explains
 -- (ShovelConfig.Lag)? Whoever is, is held for the blow, which falls after the windup as it always did.
 local K=Shovels.Lag;local held={};local r0=root(p)
 if type(claims)=="table" and r0 then
  local function pace(who,part)
   local v=part.AssemblyLinearVelocity;local h=who.Character and who.Character:FindFirstChildOfClass("Humanoid")
   return math.min(Vector3.new(v.X,0,v.Z).Magnitude,(h and h.WalkSpeed or 0)*K.Over)
  end
  local own=pace(p,r0)*K.Own
  local function weigh(other)
   local rr=root(other)
   if rr and (rr.Position-r0.Position).Magnitude<=cfg.Range+K.Base+math.min(K.Max,pace(other,rr)*K.Seconds+own) then held[other]=true end
  end
  for i=1,math.min(#claims,K.Claims) do
   local id=claims[i]
   if type(id)=="number" and id==id and id%1==0 and math.abs(id)<2^53 then
    local other=Players:GetPlayerByUserId(id)
    if other then if other~=p then weigh(other) end
    else for guest in pairs(Road.Guests) do if guest.UserId==id then weigh(guest);break end end end -- (a bot)
   end
  end
 end
 task.delay(Shovels.Windup,function()
  local r=root(p);if not r or p.Character~=character or p:GetAttribute('ShovelSwingAt')~=swingAt or not Actions.CanAct(p) or d.activeSlot~=1 then return end
  local targets={}
  local blockers={}
  for part in W.Colliders do if part.Parent and part.CanCollide and part.CanQuery then table.insert(blockers,part) end end
  local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Include;ray.FilterDescendantsInstances=blockers
  -- (reach: endless for one held at the press - their distance was weighed then)
  local function consider(who,pos,mutant,reach)
   if not ActionRules.InRadius(r.Position,pos,reach or cfg.Range) then return end
   local hit=workspace:Raycast(r.Position,pos-r.Position,ray)
   if not hit then
    table.insert(targets,{who=who,mutant=mutant})
   end
  end
  for _,other in Players:GetPlayers() do
   if Gear.CanHitPlayer(p,other) and Actions.CanAct(other) and os.clock()>=(Actions.State(other).immune or 0) then
    local rr=root(other);if rr then consider(other,rr.Position,false,held[other] and math.huge) end
   end
  end
  -- the bots out on the road (a bot does not hit another bot)
  if typeof(p)=="Instance" then
   for other in pairs(Road.Guests) do
    if Gear.CanHitPlayer(p,other) and Actions.CanAct(other) and os.clock()>=(Actions.State(other).immune or 0) then
     local rr=root(other);if rr then consider(other,rr.Position,false,held[other] and math.huge) end
    end
   end
  end
  local M=require(script.Parent.MutantService)
  for _,enemy in M.Live do
   if enemy.state~='Spawning' and enemy.hp>0 and enemy.model.PrimaryPart then consider(enemy,enemy.model.PrimaryPart.Position,true) end
  end
  -- Snapshot first: damage/removal must not mutate the enumeration. Each target is hit once.
  for _,entry in targets do
   local target=entry.who
   if entry.mutant and target.boss then
    M.Damage(target,cfg.Damage,p) -- bosses shrug off the knockout: no stun-locking an arena fight
   elseif entry.mutant then
    -- a monster is knocked out where it stands (only players are sent flying)
    target.attack=nil;target.stunnedUntil=os.clock()+cfg.Knockout;target.model:SetAttribute('StunnedUntil',workspace:GetServerTimeNow()+cfg.Knockout);M.State(target,'Stunned');M.Damage(target,math.floor(cfg.Damage*(1+require(script.Parent.PetService).GetBonuses(p).damagePct)+.5),p) -- (the zip shark: PetConfig)
    if target.road then target.provokedBy=p;target.provokedUntil=os.clock()+cfg.Knockout+C.Provoke.Seconds end -- it comes for whoever hit it
   else
    local rr=root(target)
    if rr then
     local direction=rr.Position-r.Position
     local farm=not Road.IsOnRoad(target);if farm then Raid.Return(target) else Road.Drop(target) end
     if not farm then Road.Punish(p) end -- shoving people on the road: slow lifting, and the monsters turn on you
     Road.CancelPickup(target);target:SetAttribute('RoadPickupInterruptedAt',workspace:GetServerTimeNow());Actions.Knockout(target,cfg.Knockout,direction,cfg.Distance)
     if typeof(target)~="Instance" and Gear.OnGuestHit then Gear.OnGuestHit(target,p) end -- (a bot remembers who hit it)
    end
   end
  end
 end)
 return true
end
local function removeTrap(t)
 Gear.Traps[t]=nil;if t.model then t.model:Destroy() end
end
function Gear.Place(p,target)
 local d=D.Profiles[p]
 if not d or not Actions.CanAct(p) or (not Road.IsOnRoad(p) and (not P.Assigned[p] or not P.Inside(p,P.Assigned[p]) or P.InHouse(p))) or Road.Carriers[p] then return false,"roadGearDenied" end
 if (d.traps or 0)<=0 then return false,"trapEmpty" end
 local count=0;for t in pairs(Gear.Traps) do if t.owner==p then count+=1 end end
 if count>=C.Trap.MaxPlaced then return false,"trapPlacedFull" end
 local r=root(p);local ahead=target or (r.Position+r.CFrame.LookVector*4)
 if typeof(ahead)~="Vector3" or ahead.X~=ahead.X or ahead.Y~=ahead.Y or ahead.Z~=ahead.Z or (ahead-r.Position).Magnitude>12 then return false,"trapBadSpot" end
 local s,x=Road.ToRoad(ahead)
 local onRoad=Road.IsOnRoad(p)
 if onRoad and (s<C.GateLine+12 or s>C.Length-5 or math.abs(x)>C.Width/2-4) then return false,"trapBadSpot" end
 local floors={};local area=onRoad and P.World.Road or P.Assigned[p].Model
 for _,part in area:GetDescendants() do if part:IsA('BasePart') and part.CanCollide and part.CanQuery then table.insert(floors,part) end end
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances=floors
 local hit=workspace:Raycast(Vector3.new(ahead.X,P.PlazaTop+3,ahead.Z),Vector3.new(0,-5,0),params)
 if not hit then return false,"trapBadSpot" end
 local pos=hit.Position
 if not onRoad then local localPos=P.Assigned[p].Base:PointToObjectSpace(pos);local half=require(RS.Shared.Config.ZoneConfig).FarmHalf-2;if math.abs(localPos.X)>half or math.abs(localPos.Z)>half or math.abs(pos.Y-P.PlazaTop)>2 then return false,"trapBadSpot" end end
 -- Must be reachable on the ground; no throwing through walls or placing while jumping. Only walls block the way:
 -- a monster standing in between (on the road there nearly always is one) did too, and no trap could be set
 -- (owner, 2026-11-13: "traps don't work").
 if math.abs(r.Position.Y-pos.Y)>5 or W.Raycast(r.Position,Vector3.new(pos.X,r.Position.Y,pos.Z)-r.Position,true) then return false,"trapBadSpot" end
 local overlap=OverlapParams.new();overlap.FilterType=Enum.RaycastFilterType.Include;overlap.FilterDescendantsInstances={P.World};overlap.RespectCanCollide=true
 if #workspace:GetPartBoundsInBox(CFrame.new(pos+Vector3.new(0,1.6,0)),Vector3.new(5,3,5),overlap)>0 then return false,"trapBadSpot" end
 for t in pairs(Gear.Traps) do if (t.pos-pos).Magnitude<C.Trap.Spacing then return false,"trapBadSpot" end end
 local now=os.clock();local model=Models.Trap(area,CFrame.new(pos))
 model:SetAttribute("Owner",p.UserId);model:SetAttribute("Armed",false)
 local t={owner=p,pos=pos,model=model,farm=not onRoad and p or nil,armedAt=now+C.Trap.Arm,expires=now+C.Trap.Lifetime}
 d.traps-=1;Gear.Traps[t]=true;Gear.Push(p);Road.CancelPickup(p);notice(p,"trapPlaced");return true,t
end
function Gear.Trigger(t,p)
 if not Gear.Traps[t] or os.clock()<t.armedAt or os.clock()>=t.expires or (t.owner==p and not Gear.CatchOwner) or not Road.Carriers[p] or not Actions.CanAct(p) or os.clock()<(Actions.State(p).immune or 0) then return false end
 local r=root(p);local pos=r and r.Position
 if not pos then return false end
 -- Contact is checked in Tick; this function has no remote entry point.
 Gear.Traps[t]=nil
 Models.CloseTrap(t.model);game.Debris:AddItem(t.model,.6)
 local dropped=Road.Drop(p);Road.Stun(p,C.Trap.Stun);notice(p,dropped and "trapCaughtDrop" or "trapCaught")
 return true
end
function Gear.Tick()
 local now=os.clock()
 for t in pairs(Gear.Traps) do
  if now>=t.expires or not t.owner.Parent then removeTrap(t)
  elseif now>=t.armedAt then
   if not t.model:GetAttribute("Armed") then t.model:SetAttribute("Armed",true);Models.ArmTrap(t.model) end
   for _,p in ipairs(Players:GetPlayers()) do
    local r=root(p)
    if r and (p~=t.owner or Gear.CatchOwner) and Road.Carriers[p] and Actions.CanAct(p) then
     local pos=r.Position;local prev=Gear.Previous[p] or pos
     if (pos-prev).Magnitude>24 then prev=pos end -- do not sweep teleports
     local delta=Vector3.new(pos.X-prev.X,0,pos.Z-prev.Z)
     local offset=Vector3.new(t.pos.X-prev.X,0,t.pos.Z-prev.Z)
     local alpha=delta:Dot(delta)>.001 and math.clamp(offset:Dot(delta)/delta:Dot(delta),0,1) or 1
     local nearest=prev:Lerp(pos,alpha)
     if math.abs(nearest.Y-t.pos.Y)<=4.2 and (Vector3.new(nearest.X,0,nearest.Z)-Vector3.new(t.pos.X,0,t.pos.Z)).Magnitude<=C.Trap.Radius then Gear.Trigger(t,p);break end
    end
   end
  end
 end
 for _,p in ipairs(Players:GetPlayers()) do local r=root(p);Gear.Previous[p]=r and r.Position;Gear.Push(p) end
end
-- The player puts the carried grave down (button or G): it lies there for anyone, like one dropped on a faint.
-- Only on the road or inside a farm; on the plaza it would just vanish, so there the player keeps carrying it.
function Gear.DropGrave(p)
 if not Road.Carriers[p] then return false end
 local inFarm=false
 for _,plot in P.Assigned do if P.Inside(p,plot) then inFarm=true;break end end
 if not Road.IsOnRoad(p) and not inFarm then return false,"roadDropHere" end
 return Road.Drop(p,false)~=false
end
function Gear.Forget(p)
 for t in pairs(Gear.Traps) do if t.owner==p then removeTrap(t) end end
 Gear.NextBat[p]=nil;Gear.Requests[p]=nil;Gear.Previous[p]=nil
end
function Gear.Init()
 rem=RS.Remotes
 local action=Instance.new("RemoteEvent");action.Name="RoadAction";action.Parent=rem
 action.OnServerEvent:Connect(function(p,op,target,...)
  if select('#',...)~=0 or type(op)~="string" or (op~="bat" and op~="placeTrap" and op~="buyTrap" and op~="dropGrave" and op~="bossFight" and op~="finisher") then return end
  -- (a trap comes with the place for it, a swing with the list of those seen inside the reach - Gear.Bat)
  if target~=nil and not (op=="placeTrap" and typeof(target)=="Vector3" or op=="bat" and type(target)=="table") then return end
  local now=os.clock();if now-(Gear.Requests[p] or -math.huge)<.2 then return end;Gear.Requests[p]=now
  if op=="placeTrap" then local d=D.Profiles[p];if not d or d.activeSlot~=4 then return end end
  local ok,reason
  if op=="bossFight" then ok=Road.Challenge(p);return end
  if op=="finisher" then ok=Road.Finish(p);return end -- the target over a staggered boss (2026-11-15)
  if op=="dropGrave" then ok,reason=Gear.DropGrave(p) elseif op=="bat" then ok,reason=Gear.Bat(p,target) elseif op=="placeTrap" then ok,reason=Gear.Place(p,target) else ok,reason=Gear.Buy(p) end
  if not ok and type(reason)=="string" then notice(p,reason) end
 end)
 Players.PlayerRemoving:Connect(Gear.Forget)
 task.spawn(function() while task.wait(.05) do local ok,err=pcall(Gear.Tick);if not ok then warn("Road gear tick failed",err) end end end)
end
return Gear
