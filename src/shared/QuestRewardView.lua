-- Illustrated quest/reward content. Claims are sent through the existing server intents.
local V={}
local Style=require(script.Parent.UIStyle)
local L=require(script.Parent.Locale)
local Icons=require(script.Parent.Icons)
local Rules=require(script.Parent.QuestRules)
local RC=require(script.Parent.Config.RewardConfig)
local Ink=Style.ModalColors.Ink
local Cream=Style.ModalColors.Cream
local Gold=Style.ModalColors.Gold
local Purple=Style.ModalColors.Purple
local Green=Style.ModalColors.Green
local function rect(o,x,y,w,h) o.Position=UDim2.fromOffset(x,y);o.Size=UDim2.fromOffset(w,h);return o end
local function rounded(o,r) local c=Instance.new('UICorner');c.CornerRadius=UDim.new(0,r);c.Parent=o end
local function stroke(o,color,width) local s=Instance.new('UIStroke');s.Color=color;s.Thickness=width;s.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;s.Parent=o;return s end
local function frame(parent,name,x,y,w,h,color)
 local f=Instance.new('Frame');f.Name=name;f.BorderSizePixel=0;f.BackgroundColor3=color or Cream;f.ZIndex=2;rect(f,x,y,w,h);f.Parent=parent;return f
end
local function text(parent,name,value,x,y,w,h,max,light)
 local t=Style.ModalText(Style.Text(parent,value,UDim2.fromOffset(w,h),UDim2.fromOffset(x,y)),light);t.Name=name;t.ZIndex=6;t.UITextSizeConstraint.MaxTextSize=max or 28;t.UITextSizeConstraint.MinTextSize=8;return t
end
local function card(parent,name,x,y,w,h)
 local f=Style.ModalSurface(Instance.new('Frame'));f.Name=name;rect(f,x,y,w,h);f.ZIndex=2;f.MarketSkin.ZIndex=3;f.Parent=parent;return f
end
local function art(parent,kind,id,x,y,w,h)
 local a=Style.ModalArt(parent,kind,id,UDim2.fromOffset(w,h),UDim2.fromOffset(x,y));a.ZIndex=5;return a
end
local function icon(parent,key,x,y,w,h)
 local a=Instance.new('ImageLabel');a.Name='Illustration';a.BackgroundTransparency=1;a.ScaleType=Enum.ScaleType.Fit;Style.SetIcon(a,key);a.ZIndex=5;rect(a,x,y,w,h);a.Parent=parent;return a
end
-- (2026-11-27: the pieces are the UI kit's - UIKit: stud faces in a black outline)
local function pill(parent,name,value,x,y,w,h,color)
 local f=frame(parent,name,x,y,w,h,color or Purple)
 Style.Kit.Panel(f,Style.Pair(color or Purple,false),{stroke=2.5,ring=false,studs=.75})
 return text(f,'Caption',value,5,1,w-10,h-2,29,true),f
end
local function button(parent,name,value,x,y,w,h,enabled,callback)
 local b=Instance.new('TextButton');b.Name=name;b.Text=value;b.Font=Style.Font();b.TextScaled=true;b.AutoLocalize=false;b.ZIndex=6;rect(b,x,y,w,h);b.Parent=parent
 Style.ModalButton(b,enabled and Green or Color3.fromRGB(162,155,146));b.AutoButtonColor=enabled;b.Selectable=enabled;b:SetAttribute('Available',enabled)
 local pending=false
 b.Activated:Connect(function()
  if not enabled or pending then return end
  pending=true;b.Text='…';b.AutoButtonColor=false;callback()
  task.delay(2,function() if b.Parent then pending=false;b.Text=value;b.AutoButtonColor=enabled end end)
 end)
 return b
end
local function progress(parent,x,y,w,h)
 local track=frame(parent,'Progress',x,y,w,h,Purple)
 Style.Kit.Panel(track,'dark',{stroke=2.5,ring=false,radius=true,studs=1})
 local fill=frame(track,'Fill',3,3,w-6,h-6,Color3.new(1,1,1));rounded(fill,h/2)
 local g=Instance.new('UIGradient');g.Rotation=90;g.Color=ColorSequence.new(Color3.fromRGB(150,255,110),Color3.fromRGB(30,175,60));g.Parent=fill
 local count=text(track,'Count','',6,0,w-12,h,29,true)
 return {fill=fill,count=count,width=w-6}
end
local function setProgress(bar,n,total,caption)
 bar.fill.Size=UDim2.fromOffset(bar.width*math.clamp(n/math.max(total,1),0,1),bar.fill.Size.Y.Offset)
 bar.fill.Visible=n>0;bar.count.Text=caption
end
function V.Create(panel,kind,state,send,locale)
 local lang=locale or L.lang();local function t(k,a) return L.text(k,lang,a) end
 -- (2026-11-23: the cards lie on a sheet that scrolls when the window is made shorter than it - UIStyle.FitModal;
 -- on a phone the whole window used to shrink to .38 instead)
 local holder=Instance.new('ScrollingFrame');holder.Name='ReferenceContent';holder.BackgroundTransparency=1;holder.BorderSizePixel=0;holder.Position=UDim2.fromOffset(36,86);holder.Size=UDim2.new(1,-60,1,-102)
 holder.CanvasSize=UDim2.fromOffset(0,614);holder.ScrollBarThickness=8;holder.ScrollBarImageColor3=Color3.fromRGB(105,33,101);holder.ScrollingDirection=Enum.ScrollingDirection.Y;holder.ZIndex=12;holder.Parent=panel
 local root=frame(holder,'Sheet',0,0,778,614);root.BackgroundTransparency=1;root.ZIndex=12
 local view={Root=root,bars={}}
 if kind=='quests' then
  local q=state.quests
  if not q then return view end
  for i,item in q.items do
   local f=card(root,'Quest_'..item.id,0,(i-1)*144,778,134)
   local id=(item.id or ''):match('^%a+')
   if id=='upgrade' then icon(f,'house',8,10,205,112)
   elseif id=='hatch' then art(f,'pumpkin','Pumpkin',8,10,205,112)
   elseif id=='kill' or id=='rare' then
    art(f,'grave','Stone',65,10,135,112);art(f,'shovel','Chainsaw',4,10,95,112)
   elseif id=='time' or id=='dawn' then icon(f,'sun',24,14,165,105)
   elseif id=='earn' then art(f,'cash',nil,18,15,185,100)
   -- (the kinds of 2026-11-29, with pictures the game has: a gun, the boss fight, a monster, the speed shoe, a
   -- golden grave under the saw)
   elseif id=='ruins' then art(f,'weapon','AK',18,10,185,112)
   elseif id=='boss' then icon(f,'heist_fight',24,14,165,105)
   elseif id=='merge' then art(f,'monster','DeerKing',40,6,140,122)
   elseif id=='train' then art(f,'shoe',nil,30,14,160,105)
   elseif id=='tier' then
    art(f,'grave','Golden',65,10,135,112);art(f,'shovel','Chainsaw',4,10,95,112)
   else art(f,'grave','Stone',15,6,192,120) end
   local rarity=item.arg and t(require(script.Parent.Config.ZombieConfig).Tiers[item.arg] or '')
   local heading=text(f,'Description',t((id=='road' or id=='rare') and 'referenceQuest_'..id or 'quest_'..item.id,{n=L.compact(Rules.Show(item,item.goal),lang),rarity=rarity}),237,12,320,57,30)
   heading.TextXAlignment=Enum.TextXAlignment.Left;heading.TextSize=28;heading.TextScaled=false;heading:SetAttribute('FixedTypography',true)
   -- (a line too long for two rows of that size shrinks to fit instead: the rarity quest's)
   if (utf8.len(heading.Text) or 0)>34 then heading.TextScaled=true;heading:SetAttribute('FixedTypography',nil) end
   local bar=progress(f,238,83,314,33);view.bars[item.id]=bar
   frame(f,'Divider',574,17,2,100,Style.Kit.BodyEdge)
   art(f,'cash',nil,617,4,117,58)
   pill(f,'Reward','$'..L.compact(item.reward,lang),612,item.progress>=item.goal and 57 or 78,128,32)
   if item.progress>=item.goal or item.claimed then
    button(f,'Claim',t(item.claimed and 'referenceClaimed' or 'claim'),598,95,156,32,not item.claimed,function() send('quest',item.id) end)
   end
  end
  local f=card(root,'QuestBonus',0,440,778,144)
  local banner=frame(f,'PurpleBanner',10,10,758,124,Purple);Style.Kit.Panel(banner,'purple',{stroke=3})
  icon(banner,'gift',50,10,104,104)
  text(banner,'Heading',t('referenceAllQuests'),220,6,343,46,38,true)
  local bar=progress(banner,224,70,305,34);view.bonusBar=bar
  frame(banner,'Divider',548,18,2,90,Color3.new(0,0,0))
  -- the graves, and since 2026-11-24 mutagen beside them
  if (q.bonus.mutagen or 0)>0 then
   art(banner,'grave',q.bonus.grave,552,6,120,108)
   text(banner,'Prize','×'..q.bonus.count,622,88,50,28,24,true)
   icon(banner,'modal_mutagen',680,14,64,64)
   text(banner,'PrizeMutagen','×'..q.bonus.mutagen,676,82,72,30,24,true)
  else
   art(banner,'grave',q.bonus.grave,570,1,173,115)
   text(banner,'Prize','×'..q.bonus.count,672,87,64,28,24,true)
  end
  local ready=not q.bonusClaimed
  for _,item in q.items do ready=ready and item.claimed end
  if ready or q.bonusClaimed then
   bar.fill.Parent.Visible=false
   button(banner,'Claim',t(q.bonusClaimed and 'referenceClaimed' or 'claim'),224,67,305,39,ready,function() send('quest','bonus') end)
  end
  view.timer=text(root,'ResetTimer','',120,592,538,24,19,true) -- (on the window's dark: light)
  function view:Update(s)
   local data=s.quests;if not data then return end
   local completed=0
   for _,item in data.items do
    local bar=self.bars[item.id]
    if bar then setProgress(bar,item.progress,item.goal,L.compact(Rules.Show(item,item.progress),lang)..' / '..L.compact(Rules.Show(item,item.goal),lang)) end
    if item.progress>=item.goal then completed+=1 end
   end
   setProgress(self.bonusBar,completed,#data.items,completed..' / '..#data.items)
   local left=Rules.SecondsLeft();self.timer.Text=t('questReset',{h=math.floor(left/3600),m=math.floor(left%3600/60)})
  end
  view:Update(state)
 else
  pill(root,'DailyHeading',t('referenceDailyRewards'),155,0,468,46,Cream)
  frame(root,'LineLeft',20,22,121,3,Style.Kit.BodyEdge);frame(root,'LineRight',637,22,121,3,Style.Kit.BodyEdge)
  local today=state.dailyNext or state.dailyStreak or 1
  local week=state.daily or RC.Daily -- (the player's own week, by their progress: RewardConfig)
  for i,prize in week do
   local special=i==#week
   local x,y=(i<=4 and i-1 or i-5)*195,i<=4 and 73 or 318
   local w,h=special and 388 or 183,225
   local f=card(root,'Day'..i,x,y,w,h)
   local claimable=i==today and state.dailyReady==true
   local claimed=i<today or i==today and not state.dailyReady
   -- the kit's daily slots: blue, a day already taken green, the seventh a rainbow
   Style.Kit.Panel(f,claimed and 'green' or special and 'purple' or 'blue')
   if special then
    f.UIGradient.Rotation=40
    f.UIGradient.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(255,120,120)),ColorSequenceKeypoint.new(.25,Color3.fromRGB(255,200,90)),ColorSequenceKeypoint.new(.5,Color3.fromRGB(130,230,120)),
     ColorSequenceKeypoint.new(.75,Color3.fromRGB(100,170,255)),ColorSequenceKeypoint.new(1,Color3.fromRGB(190,120,255))})
    local banner=frame(f,'SpecialBanner',8,8,w-16,h-16,Purple);banner.BackgroundTransparency=1
    pill(banner,'Day',t('daily',{n=i}),0,0,151,39,Gold)
    text(banner,'Special',t('referenceSpecialReward'),15,53,159,77,30,true)
    local coins=RC.Coins(prize,state.income)
    if prize.Mutagen then icon(banner,'modal_mutagen',196,34,146,146) else art(banner,coins and 'cash' or 'grave',prize.Grave,171,27,195,160) end
    local name=coins and '$'..L.compact(coins,lang) or prize.Mutagen and '×'..prize.Mutagen or t('referenceGravePrize',{name=t('grave_'..prize.Grave)})
    text(banner,'Prize',name,14,134,160,40,23,true)
    local b=button(banner,'Claim',claimable and t('claim') or claimed and t('referenceClaimed') or '',13,174,w-42,30,claimable,function() send('daily') end)
    if not claimable and not claimed then icon(b,'lock',145,3,25,24) end
   else
    text(f,'Day',t('daily',{n=i}),6,10,w-12,34,29)
    local coins=RC.Coins(prize,state.income)
    if prize.Mutagen then icon(f,'modal_mutagen',(w-84)/2,51,84,84) else art(f,coins and 'cash' or 'grave',prize.Grave,31,50,w-62,87) end
    local value=coins and '$'..L.compact(coins,lang) or prize.Mutagen and '×'..prize.Mutagen or '×'..prize.Count..' '..t('grave_'..prize.Grave) -- (the grave's own name: "Golden" alone is the rarity's word, of another gender in Russian)
    pill(f,'Prize',value,20,139,w-40,32)
    local b=button(f,'Claim',claimable and t('claim') or claimed and '✓ '..t('referenceClaimed') or '',12,180,w-24,35,claimable,function() send('daily') end)
    if not claimable and not claimed then icon(b,'lock',(w-49)/2,3,25,29) end
   end
   if claimable then
    f.UIStroke.Color=Color3.fromRGB(255,230,57);f.UIStroke.Thickness=5;f.UIStroke.Transparency=0
   end
  end
  function view:Update() end
 end
 -- Keep all painted children above the modal background.
 local function lift(container)
  for _,o in container:GetChildren() do
   if o:IsA('GuiObject') then
    o.ZIndex=container.ZIndex+(o.Name=='MarketSkin' and 1 or 2+o.ZIndex)
    lift(o)
   end
  end
 end
 lift(root)
 task.defer(function()
  if root.Parent then for _,o in root:GetDescendants() do if (o:IsA('TextLabel') or o:IsA('TextButton')) and not o:GetAttribute('FixedTypography') then o.TextScaled=true end end end
 end)
 return view
end
return V
