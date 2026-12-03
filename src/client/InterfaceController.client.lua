local Players=game:GetService('Players');local Run=game:GetService('RunService');local Tween=game:GetService('TweenService')
local p=Players.LocalPlayer;local RS=game.ReplicatedStorage;local S=RS:WaitForChild('Shared');local rem=RS:WaitForChild('Remotes')
local C=require(S.Config.InterfaceConfig);local U=require(S.UIStyle);local L=require(S.Locale);local Pal=require(S.Palette)
local gui=p.PlayerGui:WaitForChild('DigUI');local bridge=gui:WaitForChild('ZoneMenu');local menu=gui:WaitForChild('Menu')
local function t(key,args) return L.text(key,L.lang(),args) end
local layer=Instance.new('ScreenGui');layer.Name='WorldInterface';layer.ResetOnSpawn=false;layer.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets;layer.DisplayOrder=5;layer.Parent=p.PlayerGui
local boards={};local zones={};local overhead={};local activeZone;local candidate;local enteredAt=0;local zonesFolder=Instance.new('Folder',workspace);zonesFolder.Name='LocalZoneRings'
-- Prestige asks first: what goes, what stays, what you get. Laid out as the kit's Rebirth screen (owner, 2026-11-28:
-- "can we take this into our game?" - "yes, carry them over"): the pink bar with the level it takes you to, the
-- income multiplier now and after as two plates with an arrow between, a card with what goes and what stays and the
-- price in a bar, the green and the red button. Every word on it was here already (the kit's "OR" and its Robux
-- "Skip Rebirth" are not ours).
-- (a screen of its own over the windows' shade and the hotbar: the boards' layer lies under both)
local confirm
local top=Instance.new('ScreenGui');top.Name='PrestigeLayer';top.ResetOnSpawn=false;top.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets;top.DisplayOrder=25;top.Parent=p.PlayerGui
local function prestigeConfirm(part)
 if confirm then confirm:Destroy() end
 local PR=require(game.ReplicatedStorage.Shared.PrestigeRules);local n=part:GetAttribute('level') or 0;local K=U.Kit
 local W,H=600,424
 local f=Instance.new('Frame');f.Name='PrestigeConfirm';f.AnchorPoint=Vector2.new(.5,.5);f.Position=UDim2.fromScale(.5,.5);f.Size=UDim2.fromOffset(W,H);f.ZIndex=30;U.ModalWindow(f);f.Parent=top;confirm=f
 local scale=Instance.new('UIScale',f)
 -- (fitted when it opens and whenever the screen changes: it was sized once, and never below half)
 local function fit() scale.Scale=(U.FitModal(top,W,H,{fixed=true,max=1,top=0})) end
 -- (the HUD and the hotbar step aside while it is open, as for any window: it is taller than the old question)
 p.PlayerGui:SetAttribute('PrestigeOpen',true)
 fit();local resized=top:GetPropertyChangedSignal('AbsoluteSize'):Connect(fit)
 f.Destroying:Connect(function() resized:Disconnect();if confirm==f or confirm==nil then p.PlayerGui:SetAttribute('PrestigeOpen',nil) end end)
 local function close() confirm=nil;f:Destroy() end
 local a,b=L.number(PR.MultAt(n),L.lang(),1),L.number(PR.MultAt(n+1),L.lang(),1)
 -- the bar
 local bar=Instance.new('Frame');bar.Name='ModalHeader';bar.Size=UDim2.new(1,0,0,58);U.ModalHeader(bar,true);U.HeaderColor(bar,K.P.pink);bar.Parent=f
 K.Icon(bar,'rebirth',46,{Position=UDim2.fromOffset(10,5),Rotation=-8})
 local title=U.Text(bar,t('boardPrestigeLevel',{n=n,next=n+1}),UDim2.new(1,-128,1,-8),UDim2.fromOffset(64,4));title.TextXAlignment=Enum.TextXAlignment.Left;title.UITextSizeConstraint.MaxTextSize=30
 local x=U.Button(bar,'CloseModal',UDim2.fromOffset(42,42),UDim2.new(1,-50,0,8),close);x.TextScaled=true;x.Font=U.Font()
 Instance.new('UITextSizeConstraint',x).MaxTextSize=30;U.ModalClose(x)
 -- the multiplier now, and after
 local function plate(left,value,pair)
  local q=Instance.new('Frame');q.Name='Multiplier';q.Size=UDim2.fromOffset(206,56);q.Position=UDim2.fromOffset(left,74);K.Panel(q,pair,{studs=.6});q.Parent=f
  U.ModalArt(q,'cash',nil,UDim2.fromOffset(46,46),UDim2.fromOffset(10,5))
  local l=U.Text(q,'×'..value,UDim2.new(1,-70,1,-8),UDim2.fromOffset(62,4));l.UITextSizeConstraint.MaxTextSize=34
  return l
 end
 plate(40,a,K.P.green).Name='Now';plate(W-246,b,K.P.blue).Name='After'
 K.Icon(f,'upgrade',44,{Name='Arrow',AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,80),Rotation=90})
 local gain=U.Text(f,t('boardPrestigeGain',{a=a,b=b}),UDim2.new(1,-40,0,30),UDim2.fromOffset(20,138));gain.Name='Gain';gain.UITextSizeConstraint.MaxTextSize=22
 -- what goes, what stays (the first two lines of the question as it was; its third - the income and the price - is
 -- the plates above and the bar below)
 local card=Instance.new('Frame');card.Name='Card';card.Size=UDim2.new(1,-28,0,150);card.Position=UDim2.fromOffset(14,176);K.Panel(card,'card',{studs=.85});card.Parent=f
 local price=L.compact(part:GetAttribute('price') or 0,L.lang())
 local lines=string.split(t('prestigeBody',{a=a,b=b,price=price}),'\n')
 local body=U.Text(card,(lines[1] or '')..'\n'..(lines[2] or ''),UDim2.new(1,-24,0,94),UDim2.fromOffset(12,6));body.Name='Body';body.UITextSizeConstraint.MaxTextSize=20
 local track=Instance.new('Frame');track.Name='Price';track.BackgroundColor3=Color3.fromRGB(18,44,96);track.BorderSizePixel=0;track.Size=UDim2.new(1,-40,0,30);track.Position=UDim2.fromOffset(20,108);track.Parent=card
 Instance.new('UICorner',track).CornerRadius=UDim.new(0,6);local edge=Instance.new('UIStroke',track);edge.Color=Color3.new(0,0,0);edge.Thickness=2
 local fill=Instance.new('Frame');fill.Name='Fill';fill.BackgroundColor3=Color3.new(1,1,1);fill.BorderSizePixel=0;fill.Size=UDim2.fromScale(1,1);fill.Parent=track
 Instance.new('UICorner',fill).CornerRadius=UDim.new(0,6)
 local shine=Instance.new('UIGradient',fill);shine.Rotation=90;shine.Color=ColorSequence.new(Color3.fromRGB(150,255,110),Color3.fromRGB(30,175,60))
 local cost=U.Text(track,price..' $');cost.Name='Cost';cost.ZIndex=5;cost.UITextSizeConstraint.MaxTextSize=20
 -- yes and no
 local yes=U.ModalButton(U.Button(f,'PrestigeYes',UDim2.fromOffset(250,62),UDim2.new(.5,-262,1,-78),function() rem.InterfaceAction:FireServer('prestige');close() end),U.ModalColors.Green)
 U.ModalText(U.Text(yes,t('prestigeYes'),UDim2.new(1,-16,1,-12),UDim2.fromOffset(8,4)),true)
 local no=U.ModalButton(U.Button(f,'PrestigeNo',UDim2.fromOffset(250,62),UDim2.new(.5,12,1,-78),close),U.ModalColors.Red)
 U.ModalText(U.Text(no,t('prestigeNo'),UDim2.new(1,-16,1,-12),UDim2.fromOffset(8,4)),true)
 for _,q in f:GetDescendants() do if q:IsA('GuiObject') then q.ZIndex=math.max(q.ZIndex,31) end end
end
-- (Studio's test scripts open the question on the player's own Prestige board, affordable or not)
if Run:IsStudio() then
 local open=Instance.new('BindableEvent');open.Name='DebugPrestige';open.Parent=layer
 open.Event:Connect(function()
  for _,q in workspace:GetDescendants() do
   if q:IsA('BasePart') and q:GetAttribute('UpgradeKey')=='Prestige' and q:GetAttribute('Owner')==p.UserId then prestigeConfirm(q);return end
  end
 end)
end
local function board(part)
 if boards[part] or part:GetAttribute('Owner')~=p.UserId then return end
 local key=part:GetAttribute('UpgradeKey');if not key then return end
 local g=Instance.new('SurfaceGui');g.Name='Upgrade_'..key;g.Adornee=part;g.Face=Enum.NormalId.Front;g.CanvasSize=Vector2.new(600,345);g.LightInfluence=0;g.MaxDistance=70;g.Active=true;g.Parent=layer
 local frame=U.Panel(Instance.new('Frame'),Pal.Panel);frame.Size=UDim2.fromScale(1,1);frame.Parent=g
 local title=U.Text(frame,'',UDim2.new(1,-24,0,72),UDim2.fromOffset(12,6));local level=U.Text(frame,'',UDim2.new(1,-24,0,50),UDim2.fromOffset(12,78))
 -- what the next level gives, in green
 local gain=U.Text(frame,'',UDim2.new(1,-24,0,62),UDim2.fromOffset(12,130));gain.TextColor3=Color3.fromRGB(40,140,60);gain.UITextSizeConstraint.MaxTextSize=40
 local buy=U.Button(frame,'Buy',UDim2.new(1,-28,0,125),UDim2.fromOffset(14,198),function()
  if key=='Prestige' then if part:GetAttribute('afford') then prestigeConfirm(part) end else rem.InterfaceAction:FireServer('upgrade',key) end
 end)
 local price=U.Text(buy,'');price.TextColor3=Pal.Text;price.TextStrokeColor3=Pal.Stroke;price.TextStrokeTransparency=0
 title.UITextSizeConstraint.MaxTextSize=56;level.UITextSizeConstraint.MaxTextSize=40;price.UITextSizeConstraint.MaxTextSize=58
 local product=C.Products[key];if product and product.Id>0 then
  buy.Size=UDim2.new(.66,-22,0,125)
  local robux=U.Button(frame,'Robux',UDim2.new(.34,-14,0,125),UDim2.new(.66,0,0,198),function() rem.InterfaceAction:FireServer('product',key) end,Pal.Violet);U.Text(robux,'R$ '..product.Price).TextColor3=Pal.Text
 end
 local function update()
  title.Text=t('board'..key);level.Text=t('boardLevel',{n=part:GetAttribute('level') or 1,next=part:GetAttribute('next') or 2})
  local n=part:GetAttribute('level') or 1;local max=part:GetAttribute('max')
  if key=='House' then
   local HC=require(game.ReplicatedStorage.Shared.Config.HouseConfig);local now,after=HC.Levels[n],HC.Levels[n+1]
   gain.Text=t(max and 'boardHouseMax' or 'boardHouseGain',{used=p:GetAttribute('FieldUsed') or 0,a=now and now.Limits.Field or 0,b=after and after.Limits.Field or 0})
  elseif key=='Treadmill' then
   local RC=require(game.ReplicatedStorage.Shared.Config.RoadConfig);local now,after=RC.Treadmill[n],RC.Treadmill[n+1]
   gain.Text=t(max and 'boardTreadmillMax' or 'boardTreadmillGain',{a=L.compact(now and now.Rate or 0,L.lang()),b=L.compact(after and after.Rate or 0,L.lang())})
  elseif key=='PetSlots' then gain.Text=t(max and 'boardPetMax' or 'boardPetGain',{a=n,b=n+1})
  elseif key=='Fence' then
   local FC=require(game.ReplicatedStorage.Shared.Config.FenceConfig);local now,after=FC.Levels[n],FC.Levels[n+1]
   gain.Text=t(max and 'boardFenceMax' or 'boardFenceGain',{a=now and now.Hp or 0,b=after and after.Hp or 0})
  elseif key=='Prestige' then
   local PR=require(game.ReplicatedStorage.Shared.PrestigeRules)
   level.Text=t('boardPrestigeLevel',{n=n,next=n+1});gain.Text=t('boardPrestigeGain',{a=L.number(PR.MultAt(n),L.lang(),1),b=L.number(PR.MultAt(n+1),L.lang(),1)})
  else gain.Text='' end
  local reason=part:GetAttribute('reason');local value=part:GetAttribute('price') or 0
  price.Text=part:GetAttribute('max') and t('boardMax') or reason=='prestigeHouse' and t('boardPrestigeHouse',{n=require(game.ReplicatedStorage.Shared.PrestigeRules).House}) or reason=='houseLimit' and t('boardNeedHouse') or reason=='houseBuilding' and t('boardBusy',{n=value}) or reason=='lockWait' and t('lockWait',{n=value}) or key=='Lock' and t('boardReady') or part:GetAttribute('credit') and t('boardCredit') or L.compact(value,L.lang())..' $'
  buy.BackgroundColor3=part:GetAttribute('afford') and Pal.Mint or Pal.Red
 end
 local connection=part.AttributeChanged:Connect(update);p:GetAttributeChangedSignal('FieldUsed'):Connect(update);boards[part]={gui=g,update=update,connection=connection};update()
end
-- Menu circles, alive: a glowing ring that breathes, dashes running round it, a wave that rolls outward
-- every couple of seconds and sparkles rising from the floor. Standing inside makes it all brighter and faster.
local DASHES=16
local function zone(q)
 if zones[q] or (not q:GetAttribute('MenuZone') and not q:GetAttribute('DisplayRing')) or q:GetAttribute('Owner') and q:GetAttribute('Owner')~=p.UserId then return end
 local radius=q:GetAttribute('Radius') or C.ZoneRadius;local ring=Instance.new('Folder',zonesFolder);local color=q.Color
 local anchor=Instance.new('Part');anchor.Name='ZoneAnchor';anchor.Size=Vector3.new(radius*2,.05,radius*2);anchor.CFrame=CFrame.new(q.Position);anchor.Transparency=1
 anchor.Anchored,anchor.CanCollide,anchor.CanTouch,anchor.CanQuery=true,false,false,false;anchor.Parent=ring
 local function band(name,inner,outer,height)
  local a=Instance.new('CylinderHandleAdornment');a.Name=name;a.Adornee=anchor;a.Radius=outer;a.InnerRadius=inner;a.Height=height or .08
  a.CFrame=CFrame.new(0,.04,0)*CFrame.Angles(math.pi/2,0,0);a.Color3=color;a.ZIndex=1;a.AlwaysOnTop=false;a.Parent=anchor;return a
 end
 local rim=band('Rim',radius-.32,radius,.1)
 local inner=band('Inner',radius*.62-.08,radius*.62,.06)
 local wave=band('Wave',radius-.2,radius,.05)
 local fill=Instance.new('Part');fill.Name='ZoneFill';fill.Shape=Enum.PartType.Cylinder;fill.Size=Vector3.new(.03,radius*2,radius*2);fill.CFrame=CFrame.new(q.Position)*CFrame.Angles(0,0,math.pi/2);fill.Color=color;fill.Transparency=.88;fill.Material=Enum.Material.Neon;fill.Anchored=true;fill.CanCollide=false;fill.CanTouch=false;fill.CanQuery=false;fill.Parent=ring
 local parts={}
 for i=1,DASHES do local v=Instance.new('Part');v.Name='ZoneDash';v.Size=Vector3.new(.22,.08,2*math.pi*radius/DASHES*.45);v.Color=color:Lerp(Color3.new(1,1,1),.35);v.Material=Enum.Material.Neon;v.Anchored=true;v.CanCollide=false;v.CanTouch=false;v.CanQuery=false;v.Parent=ring;parts[i]=v end
 local sparkle=Instance.new('ParticleEmitter');sparkle.Name='ZoneSparkles';sparkle.Shape=Enum.ParticleEmitterShape.Box;sparkle.Color=ColorSequence.new(color:Lerp(Color3.new(1,1,1),.4));sparkle.LightEmission=1
 sparkle.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.2,.28),NumberSequenceKeypoint.new(1,0)});sparkle.Transparency=NumberSequence.new(.1,1)
 sparkle.Lifetime=NumberRange.new(1.2,2);sparkle.Speed=NumberRange.new(1.5,3);sparkle.EmissionDirection=Enum.NormalId.Top;sparkle.SpreadAngle=Vector2.new(8,8);sparkle.Rate=5;sparkle.Parent=anchor
 zones[q]={ring=ring,parts=parts,fill=fill,rim=rim,inner=inner,wave=wave,sparkle=sparkle,key=q:GetAttribute('MenuZone'),radius=radius,center=q.Position,spin=math.random()*6,heat=0}
end
-- Every frame: run the dashes round, breathe the glow, roll the wave. Far circles are skipped.
Run.RenderStepped:Connect(function(dt)
 local now=os.clock();local cam=workspace.CurrentCamera.CFrame.Position;local look=workspace.CurrentCamera.CFrame.LookVector;local parts,frames={},{}
 for q,z in zones do
  -- (2026-11-28, performance: a circle behind the camera is not turned - farther than 25 studs and more than about
  -- 75 degrees off where the camera looks)
  local away=(z.center-cam).Magnitude
  if away<160 and (away<25 or (z.center-cam):Dot(look)>away*.26) then
   local hot=activeZone==q or candidate==q
   z.heat+=((hot and 1 or 0)-z.heat)*math.min(1,dt*6)
   z.spin+=dt*(.35+z.heat*1.4)
   for i,v in z.parts do
    local angle=z.spin+i*math.pi*2/DASHES;local pos=z.center+Vector3.new(math.cos(angle)*(z.radius+.32),.06,math.sin(angle)*(z.radius+.32))
    table.insert(parts,v);table.insert(frames,CFrame.lookAt(pos,pos+Vector3.new(-math.sin(angle),0,math.cos(angle))))
   end
   local breathe=.5+.5*math.sin(now*2.2+z.spin*.1)
   z.rim.Transparency=.35-.25*breathe-.25*z.heat;z.inner.Transparency=.55-.2*breathe-.3*z.heat
   z.inner.CFrame=CFrame.new(0,.04,0)*CFrame.Angles(math.pi/2,0,0)
   z.fill.Transparency=.9-.05*breathe-.08*z.heat
   local phase=(now*.55+z.spin*.05)%1
   z.wave.Radius=z.radius*(.35+.85*phase);z.wave.InnerRadius=math.max(0,z.wave.Radius-.22);z.wave.Transparency=.15+.85*phase
   z.sparkle.Rate=5+z.heat*20
  end
 end
 if #parts>0 then workspace:BulkMoveTo(parts,frames,Enum.BulkMoveMode.FireCFrameChanged) end
end)
-- A farm's circles get their owner only once the farm is handed out, which can be after this script first saw them:
-- watch the Owner attribute so the circle shows up (or goes) when it changes.
local watchedOwner={}
local function track(q)
 if not q:IsA('BasePart') then return end
 board(q);zone(q)
 if q:GetAttribute('MenuZone') and not watchedOwner[q] then
  watchedOwner[q]=true
  q:GetAttributeChangedSignal('Owner'):Connect(function()
   local z=zones[q];if z and q:GetAttribute('Owner')~=p.UserId then z.ring:Destroy();zones[q]=nil end
   zone(q)
  end)
 end
end
workspace.DescendantAdded:Connect(function(q) if q:IsA('BasePart') then task.defer(track,q) end end) -- (no thread for what is not a part)
workspace.DescendantRemoving:Connect(function(q)
 local b=boards[q];if b then b.connection:Disconnect();b.gui:Destroy();boards[q]=nil end
 local z=zones[q];if z then z.ring:Destroy();zones[q]=nil;if activeZone==q then if z.key then bridge:Fire(z.key,false) end;activeZone=nil end end
end)
for _,q in workspace:GetDescendants() do track(q) end
p:GetAttributeChangedSignal('Language'):Connect(function() for _,b in boards do b.update() end;for _,x in layer:GetDescendants() do if x:IsA('TextLabel') or x:IsA('TextButton') then x.Font=U.Font() end end end)
local Crowd=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Crowd"))
local function overheadFor(who)
 local head=who.Character and who.Character:FindFirstChild('Head');local old=overhead[who]
 if old and old.head==head then return old end
 if old then old.gui:Destroy();overhead[who]=nil end;if not head then return end
 local g=Instance.new('BillboardGui');g.Name='FarmerStats';g.Adornee=head;g.Size=UDim2.fromOffset(200,52);g.StudsOffsetWorldSpace=Vector3.new(0,3.5,0);g.MaxDistance=90;g.Parent=layer
 local title=U.Text(g,'');title.TextColor3=Pal.Text;title.TextStrokeTransparency=0;title.TextStrokeColor3=Pal.Stroke
 old={gui=g,head=head,text=title};overhead[who]=old;return old
end
local accumulated=0
Run.Heartbeat:Connect(function(dt)
 accumulated+=dt;if accumulated<.1 then return end;accumulated=0
 local root=p.Character and p.Character:FindFirstChild('HumanoidRootPart');local nearest;local distance=math.huge
 for q,b in boards do if q.Parent then b.gui.Face=q.CFrame:PointToObjectSpace(workspace.CurrentCamera.CFrame.Position).Z>0 and Enum.NormalId.Back or Enum.NormalId.Front end end
 for q,z in zones do
  local n=root and (Vector3.new(root.Position.X,q.Position.Y,root.Position.Z)-q.Position).Magnitude or math.huge
  if z.key and n<z.radius and root and math.abs(root.Position.Y-q.Position.Y)<7 and n<distance then nearest=q;distance=n end
 end
 if activeZone and nearest~=activeZone then local z=zones[activeZone];if z then bridge:Fire(z.key,false) end;activeZone=nil end
 if candidate~=nearest then candidate=nearest;enteredAt=os.clock() end
 if nearest and not activeZone and os.clock()-enteredAt>=C.ZoneDelay then activeZone=nearest;bridge:Fire(zones[nearest].key,true) end
 -- A manually closed window stays closed while activeZone remains the same.
 for _,who in Crowd.All() do -- (players and bots)
  local h=overheadFor(who);if h then
   local slow=math.max(0,(who:GetAttribute('MutantSlowUntil') or 0)-workspace:GetServerTimeNow());local ko=math.max(0,(who:GetAttribute('KnockedOutUntil') or 0)-workspace:GetServerTimeNow())
   -- nobody sees the tag of someone hiding in a bush (RoadService HiddenInBush)
   h.gui.Enabled=(who~=p and not who:GetAttribute("HiddenInBush")) or (who==p and slow>0)
   h.text.Text=(who~=p and (((who:GetAttribute('NewbieBoost') or 1)>1 and '🛡 ' or '')..((who:GetAttribute('Prestige') or 0)>0 and ('⭐'..who:GetAttribute('Prestige')..'  ') or '')..t('incomeShort',{n=L.compact(who:GetAttribute('IncomeRate') or 0,L.lang())})..'  ·  '..L.compact(who:GetAttribute('SpeedPoints') or 0,L.lang())..' 👟') or '')..(slow>0 and string.format('\n◷ %.1f',slow) or ko>0 and '  ★' or '')
   h.text.TextColor3=slow>0 and Pal.Red or Pal.Text
  end
 end
end)
Players.PlayerRemoving:Connect(function(who) local h=overhead[who];if h then h.gui:Destroy();overhead[who]=nil end end)
Crowd.OnRemoving(function(who) local h=overhead[who];if h then h.gui:Destroy();overhead[who]=nil end end)
local fade=Instance.new('Frame',layer);fade.Name='HomeFade';fade.Size=UDim2.fromScale(1,1);fade.BackgroundColor3=Color3.new();fade.BackgroundTransparency=1;fade.Visible=false;fade.ZIndex=40
rem:WaitForChild('InterfaceFX').OnClientEvent:Connect(function(kind) if kind~='home' then return end;fade.Visible=true;fade.BackgroundTransparency=1;Tween:Create(fade,TweenInfo.new(.13),{BackgroundTransparency=0}):Play();task.delay(.2,function() local tw=Tween:Create(fade,TweenInfo.new(.2),{BackgroundTransparency=1});tw:Play();tw.Completed:Once(function() fade.Visible=false end) end) end)
rem:WaitForChild('EconomyFX').OnClientEvent:Connect(function(delta,source,origin)
 local metrics=gui:FindFirstChild('Metrics');local counter=metrics and metrics:FindFirstChild('Coins');if not counter or delta==0 then return end
 local target=counter.AbsolutePosition+counter.AbsoluteSize*.5
 local start=Vector2.new(layer.AbsoluteSize.X*.5,layer.AbsoluteSize.Y*.5)
 if typeof(origin)=='Vector3' then local point,on=workspace.CurrentCamera:WorldToViewportPoint(origin);if on then start=Vector2.new(point.X,point.Y)-game.GuiService:GetGuiInset() end end
 local n=source=='income' and 1 or math.clamp(math.floor(math.log10(math.abs(delta)+1))+1,1,8)
 if delta>0 then for i=1,n do
  local icon=U.ModalArt(layer,'cash',nil,UDim2.fromOffset(44,35),UDim2.fromOffset(start.X+math.random(-25,25),start.Y+math.random(-20,20)));icon.ZIndex=12
  local tw=Tween:Create(icon,TweenInfo.new(.55+i*.035,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{Position=UDim2.fromOffset(target.X-22,target.Y-17),Size=UDim2.fromOffset(23,18)});tw:Play();tw.Completed:Once(function() icon:Destroy() end)
 end end
 local number=U.Text(layer,(delta>0 and '+' or '−')..L.compact(math.abs(delta),L.lang()),UDim2.fromOffset(130,30),UDim2.fromOffset(target.X,target.Y-25));number.TextColor3=delta>0 and Pal.Mint or Pal.Red;number.TextStrokeTransparency=0;number.ZIndex=13
 Tween:Create(number,TweenInfo.new(.9),{Position=number.Position-UDim2.fromOffset(0,30),TextTransparency=1}):Play();game.Debris:AddItem(number,1)
 local sc=counter:FindFirstChildOfClass('UIScale') or Instance.new('UIScale',counter);U.Pop(sc,1)
 if delta<0 then counter.TextColor3=Pal.Red;local pos=counter.Position;Tween:Create(counter,TweenInfo.new(.05,Enum.EasingStyle.Linear,Enum.EasingDirection.InOut,4,true),{Position=pos+UDim2.fromOffset(4,0)}):Play();task.delay(.55,function() counter.Position=pos;counter.TextColor3=Pal.Mint end) end
end)
-- The current benefit is visible on the object itself, independently of its upgrade price.
local effects={}
local function effect(q)
 if effects[q] or not q:IsA('BasePart') or (q.Name~='Treadmill' and q.Name~='CryptSpot') or (q.Name=='Treadmill' and not q:GetAttribute('TreadmillBelt')) then return end
 -- HouseRoom is nested directly under a plot; find ownership without assuming its rebuild order.
 local ancestor=q.Parent;while ancestor and ancestor~=workspace and not ancestor:GetAttribute('Owner') do ancestor=ancestor.Parent end
 local uid=ancestor and ancestor:GetAttribute('Owner');if not uid then return end
 local g=Instance.new('BillboardGui');g.Name='ObjectEffect';g.Adornee=q;g.Size=UDim2.fromOffset(210,45);g.StudsOffsetWorldSpace=q.Name=='CryptSpot' and (Vector3.new(0,4.6,0)+q.CFrame.LookVector*4) or Vector3.new(0,6,0);g.MaxDistance=55;g.ResetOnSpawn=false;g.Parent=p.PlayerGui
 local label=U.Text(g,'',UDim2.new(1,-45,1,0),UDim2.fromOffset(45,0));label.TextColor3=Pal.Mint;label.TextStrokeTransparency=0;label.TextStrokeColor3=Pal.Stroke
 U.ModalArt(g,q.Name=='Treadmill' and 'shoe' or 'crypt',nil,UDim2.fromOffset(45,45));effects[q]={gui=g,text=label,uid=uid}
end
for _,q in workspace:GetDescendants() do effect(q) end
workspace.DescendantAdded:Connect(function(q) if q.Name=='Treadmill' or q.Name=='CryptSpot' then task.defer(effect,q) end end)
task.spawn(function() while task.wait(.5) do for q,e in effects do
 if not q.Parent then e.gui:Destroy();effects[q]=nil else local who=Crowd.ByUserId(e.uid);e.gui.Enabled=q.Name~='CryptSpot' or e.uid==p.UserId and p:GetAttribute('InHouse')==true;if who then e.text.Text=q.Name=='Treadmill' and t('boardStep',{n=L.compact(who:GetAttribute('TreadmillRate') or 3,L.lang())}) or t('roomCrypt')..' '..tostring(who:GetAttribute('CryptUsed') or 0)..'/'..tostring(who:GetAttribute('CryptCapacity') or 20) end end
end end end)
-- The answer to an admin command (PetDebug.server, "/a ..."): a system line in the admin's own chat.
task.spawn(function()
 local reply=game.ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("AdminReply",60);if not reply then return end
 reply.OnClientEvent:Connect(function(text)
  if game.Players.LocalPlayer:GetAttribute("AdminHidden")==true then return end -- ("/a hide": nothing is shown, PetDebug)
  local channels=game:GetService("TextChatService"):FindFirstChild("TextChannels");local general=channels and channels:FindFirstChild("RBXGeneral")
  if general then general:DisplaySystemMessage(tostring(text)) end
  print("[admin] "..tostring(text))
 end)
end)
