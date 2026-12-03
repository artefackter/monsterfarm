local U={};local Pal=require(script.Parent.Palette);local L=require(script.Parent.Locale)
-- The look of everything in the interface is the free UI kit's (kits/, UI by UIverse - UIKit, 2026-11-27, owner:
-- "replace our UI with what is there, all of it: the windows and the icons"): stud faces with a black outline,
-- 3D buttons, dark tiled windows under a coloured stud title bar, heavy white letters in a black outline. Until
-- then: a flat dark-violet panel with cream cards (2026-11-24), and before that a painted market stall. The names
-- of the functions are from those days (Market..., ModalColors.Blue for a card): every window is built through them,
-- so all of them change at once.
local K=require(script.Parent.UIKit)
U.Kit=K
function U.Font() return L.lang():sub(1,2)=='ru' and Enum.Font.GothamBlack or Enum.Font.FredokaOne end
U.ModalColors={Blue=Color3.fromRGB(255,244,222),Purple=Color3.fromRGB(105,33,101),Green=Color3.fromRGB(132,221,0),Red=Color3.fromRGB(217,51,72),Gold=Color3.fromRGB(255,190,23),Ink=Color3.fromRGB(81,28,65),Cream=Color3.fromRGB(255,238,200),Wood=Color3.fromRGB(176,91,28),
 Panel=Color3.fromRGB(47,34,86),PanelEdge=Color3.fromRGB(131,104,220),Header=Color3.fromRGB(116,70,208),Card=Color3.fromRGB(255,244,222),CardEdge=Color3.fromRGB(226,200,154)}
-- The kit's two colours for a colour this game's code names: `surface` - for something that holds things (a card:
-- the cream of the old look is the kit's dark card), otherwise for something pressed or pointed at (a button, a
-- chip: the old neutral cream is the kit's steel).
function U.Pair(color,surface)
 local M=U.ModalColors
 if type(color)=='table' or type(color)=='string' then return K.Pair(color) end
 if color==nil then return surface and K.P.card or K.P.green end
 if color==M.Blue or color==M.Card or color==M.Cream or color==Pal.Panel or color==Pal.PanelDark then return surface and K.P.card or K.P.steel end
 if color==M.Green or color==Pal.Mint or color==Pal.Uncommon then return K.P.green end
 if color==M.Red or color==Pal.Red then return K.P.red end
 if color==M.Gold or color==Pal.Accent or color==Pal.Legendary then return K.P.gold end
 if color==Pal.Orange then return K.P.orange end
 if color==M.Purple or color==Pal.Violet or color==Pal.Epic or color==M.Header then return K.P.purple end
 if color==Pal.Pink or color==Pal.Mythic then return K.P.pink end
 if color==Pal.Sky2 or color==Pal.Rare then return K.P.blue end
 if color==Pal.Common then return K.P.grey end
 if color==Pal.Stroke or color==M.Ink or color==M.Panel then return K.P.navy end
 return K.Pair(color)
end
K.Map=function(color,surface) return U.Pair(color,surface) end
local function pressable(f) return f:IsA('TextButton') or f:IsA('ImageButton') end
function U.Panel(f,color,radius)
 if pressable(f) then K.Button(f,U.Pair(color,false),{radius=radius and radius>=40 or nil})
 else K.Panel(f,U.Pair(color,true),{radius=radius and radius>=40 or nil}) end
 return f
end
function U.Shadow(f) end -- (a button's depth is its own dark lip now: UIKit.Button)
function U.Text(parent,value,size,pos)
 local t=Instance.new('TextLabel');t.BackgroundTransparency=1;t.Size=size or UDim2.fromScale(1,1);t.Position=pos or UDim2.new();t.Text=value or '';t.Font=U.Font();t.TextScaled=true;t.TextWrapped=true;t.AutoLocalize=false;t.Parent=parent
 local limit=Instance.new('UITextSizeConstraint',t);limit.MinTextSize=10;limit.MaxTextSize=28;K.Text(t);return t
end
function U.Pop(scale,base) scale.Scale=base*.9;game.TweenService:Create(scale,TweenInfo.new(.15,Enum.EasingStyle.Back),{Scale=base}):Play() end
function U.Button(parent,name,size,pos,callback,color)
 local b=Instance.new('TextButton');b.Name=name;b.Text='';b.Size=size;b.Position=pos or UDim2.new();b.Parent=parent
 K.Button(b,U.Pair(color,false))
 local scale=Instance.new('UIScale',b);b.Activated:Connect(function() U.Pop(scale,1);require(script.Parent.Sfx).play('Click');callback() end);return b
end
-- Letters on the kit's faces are white in a black outline wherever they stand (`light` chose between cream and
-- ink while there were cream cards).
function U.ModalText(text,light)
 local old=text:FindFirstChild('ModalTextOutline');if old then old:Destroy() end
 return K.Text(text)
end
function U.OnDark(parent) return true end
-- (code written for the painted look still asks for these children by name: they are there, and show nothing)
local function skin(f)
 local image=f:FindFirstChild('MarketSkin') or Instance.new('ImageLabel');image.Name='MarketSkin';image.BackgroundTransparency=1;image.ImageTransparency=1;image.Active=false;image.Visible=false;image.Size=UDim2.fromScale(1,1);image.ZIndex=1;image.Image='';image.Parent=f;return image
end
-- A card (pattern ~= false: the kit's dark card, whatever cream the caller names) or a coloured piece - a chip, a
-- banner, a button (pattern == false: its own colour).
function U.ModalSurface(f,color,radius,pattern)
 f:SetAttribute('ModalSurface',true)
 if pressable(f) then K.Button(f,U.Pair(color,false))
 elseif pattern~=false then f:SetAttribute('KitSurface',true);K.Panel(f,U.Pair(color,true));skin(f)
 else K.Panel(f,U.Pair(color,false),{stroke=2.5}) end
 return f
end
function U.ModalWindow(f)
 f:SetAttribute('ModalSurface',true);f:SetAttribute('MarketWindow',true)
 if not f:FindFirstChildOfClass('UIGradient') then Instance.new('UIGradient',f) end
 return K.Window(f)
end
-- The title bar: the kit's stud bar, in the window's colour (U.HeaderColor paints it anew).
function U.ModalHeader(f,compact)
 f.BorderSizePixel=0;f:SetAttribute('ModalSurface',true);f:SetAttribute('MarketHeader',true)
 K.Header(f,K.P.purple)
 local art=f:FindFirstChild('MarketCanopy') or Instance.new('ImageLabel');art.Name='MarketCanopy';art.BackgroundTransparency=1;art.ImageTransparency=1;art.Active=false;art.Visible=false;art.Parent=f
 return f
end
function U.HeaderColor(f,colors) return K.Header(f,U.Pair(colors,false)) end
function U.ModalButton(b,color)
 K.Button(b,U.Pair(color or U.ModalColors.Green,false))
 local limit=b:FindFirstChildOfClass('UITextSizeConstraint');if limit then limit.MaxTextSize=math.max(limit.MaxTextSize,40) end
 return b
end
-- A see-through row: it lays buttons out on the window's own dark.
function U.ModalRow(f)
 f:SetAttribute('KitFace',nil);f.BackgroundTransparency=1;f:SetAttribute('ModalClear',true)
 local stroke=f:FindFirstChildOfClass('UIStroke');if stroke then stroke.Transparency=1 end
 for _,name in {'KitStuds','KitRing'} do local o=f:FindFirstChild(name);if o then o:Destroy() end end
 return f
end
-- The red X.
function U.ModalClose(button)
 for _,c in button:GetChildren() do if c.Name=='Cross' then c:Destroy() end end
 K.Button(button,K.P.close)
 button.Text='X'
 local limit=button:FindFirstChildOfClass('UITextSizeConstraint');if limit then limit.MaxTextSize=30 end
 return button
end
function U.ModalSelected(f)
 local st=f:FindFirstChildOfClass('UIStroke');if st then st.Transparency=0;st.Color=Color3.fromRGB(255,214,60);st.Thickness=4 end
end
-- A native arrow stays visible in every locale/font, including Cyrillic.
function U.ModalArrow(parent,size,pos)
 local arrow=Instance.new('Frame');arrow.Name='MergeArrow';arrow.BackgroundTransparency=1;arrow.Size=size;arrow.Position=pos;arrow.Parent=parent
 for layer=1,2 do
  local color=layer==1 and Color3.new(0,0,0) or Color3.fromRGB(255,214,60)
  for _,piece in ipairs({{.43,.5,.64,.18,0},{.65,.37,.48,.18,45},{.65,.63,.48,.18,-45}}) do
   local line=Instance.new('Frame');line.BackgroundColor3=color;line.BorderSizePixel=0;line.AnchorPoint=Vector2.new(.5,.5);line.Position=UDim2.fromScale(piece[1],piece[2]);line.Size=UDim2.new(piece[3],layer==1 and 5 or 0,piece[4],layer==1 and 5 or 0);line.Rotation=piece[5];line.ZIndex=layer+1;line.Parent=arrow
   Instance.new('UICorner',line).CornerRadius=UDim.new(0,2)
  end
 end
 return arrow
end
-- What a shop's goods stand in front of: the kit's soft rays (it was a painted shelf, then a shadow).
function U.ModalShelf(parent)
 local rays=K.Rays(parent);rays.Name='Shelf';return rays
end
-- The kit's picture for one of this game's icon names (the head-up display, the menus): where the kit has none the
-- game's own picture stays (Icons). Monsters, graves, guns, pets and skins are the game's own things and keep
-- their own pictures.
-- The owner asked seven of the game's own pictures back (2026-11-28): zombucks, mutagen, the plot, quests, pets, the
-- crypt and the heart are not in this list any more.
U.KitIcons={coin='coin',hudSpeed='sneaker',hudDamage='sword',backpack='backpack',inventory='backpack',shop='basket',store='basket',
 lock='lock',top='trophy',dex='book',zombieCard='book',invite='plus',settings='gear',daily='calendar',rewards='calendar',
 star='star',merge='upgrade',house='home',home='home',reload='rebirth',auto_on='target',auto_off='target',info='question',freeGift='gift',
 weapons='target',traps='sword',weaponSkins='star',upgrades='upgrade'}
function U.SetIcon(image,name)
 local kit=U.KitIcons[name] or ((K.Sheet[name] or K.Images[name]) and name)
 if kit and K.SetIcon(image,kit) then return true end
 image.ImageRectOffset=Vector2.zero;image.ImageRectSize=Vector2.zero
 image.Image=require(script.Parent.Icons)[name] or ''
 return image.Image~=''
end
function U.ModalArt(parent,kind,id,size,pos,finish)
 if kind=="monster" and id and not require(script.Parent.MonsterCollection).Icon(id,require(script.Parent.Icons)) then -- the rotation: 3D
  local v=require(script.Parent.MonsterPortrait).Create(parent,{id=id,type=id,tier=1},size or UDim2.fromScale(1,1),pos);v.Name="Art_monster";return v
 end
 -- a gun in a skin: its painted picture when there is one (Icons modal_skin_<Skin>, 2026-11-18), else in 3D
 if kind=="weapon" and finish and finish~="Default" then
  local painted=require(script.Parent.Icons)["modal_skin_"..tostring(finish)]
  if not painted then return U.Icon(parent,kind,id,size,pos,finish) end
  local image=Instance.new('ImageLabel');image.Name='Art_'..kind;image.BackgroundTransparency=1;image.Image=painted;image.ScaleType=Enum.ScaleType.Fit;image.Size=size or UDim2.fromScale(1,1);image.Position=pos or UDim2.new();image.Active=false;image.Parent=parent
  return image
 end
 if kind=="weapon" and not require(script.Parent.Icons)["modal_weapon_"..tostring(id)] then return U.Icon(parent,kind,id,size,pos,finish) end
 local icons=require(script.Parent.Icons)
 local key=kind=='cash' and 'hudZombucks' or kind=='shoe' and 'hudSpeed' or kind=='coffin' and 'hudCoffin' or kind=='crypt' and 'crypt' or kind=='grave' and (id=='Golden' and 'modal_grave_Golden' or 'modal_grave_Stone') or 'modal_'..kind..(id and '_'..id or '')
 if not icons[key] and not U.KitIcons[key] then return U.Icon(parent,kind,id,size,pos) end
 local image=Instance.new('ImageLabel');image.Name='Art_'..kind;image.BackgroundTransparency=1;image.ScaleType=Enum.ScaleType.Fit;image.Size=size or UDim2.fromScale(1,1);image.Position=pos or UDim2.new();image.Active=false;image.Parent=parent
 U.SetIcon(image,key) -- (zombucks, the shoe, mutagen: the kit's pictures)
 -- One stone and one coffin picture serve every grave: the material shows as a tint (the golden grave has its own).
 if (kind=='grave' and id~='Golden' or kind=='coffin') and U.GraveTint[id] then image.ImageColor3=U.GraveTint[id] end
 return image
end
U.GraveTint={Wooden=Color3.fromRGB(226,170,118),Stone=Color3.new(1,1,1),Marble=Color3.fromRGB(255,247,238),Golden=Color3.fromRGB(255,214,92),Emo=Color3.fromRGB(120,90,130),Military=Color3.fromRGB(150,170,100),Ghost=Color3.fromRGB(170,235,255),Lunar=Color3.fromRGB(192,166,255)}

-- Code-native original icons: no imported image IDs or unavailable assets.
function U.Icon(parent,kind,id,size,pos,finish)
 local v=Instance.new('ViewportFrame');v.Name='Icon_'..kind;v.BackgroundTransparency=1;v.Size=size or UDim2.fromScale(1,1);v.Position=pos or UDim2.new();v.Ambient=Color3.new(1,1,1);v.LightColor=Color3.new(1,1,1);v.Parent=parent
 local wm=Instance.new('WorldModel',v);local model
 local function part(name,s,at,color)
  local q=Instance.new('Part');q.Name=name;q.Size=s;q.CFrame=CFrame.new(at);q.Color=Color3.fromHex(color);q.Anchored=true;q.CanCollide=false;q.Parent=model;return q
 end
 if kind=='weapon' then model=require(script.Parent.WeaponModel).Build(id or 'Deagle',wm,CFrame.identity,finish)
 elseif kind=='shovel' then
  -- a melee weapon (they were shovels): its flat to the eye, the working end up and to the right
  model=require(script.Parent.ShovelModel).Build(id,wm);model:PivotTo(CFrame.Angles(0,0,math.rad(140))*CFrame.Angles(0,math.pi/2,0))
  -- (metal and shine come out near black in a viewport, which has nothing to reflect: plain plastic here)
  for _,q in model:GetDescendants() do if q:IsA('BasePart') then q.Reflectance=0;if q.Material==Enum.Material.Metal or q.Material==Enum.Material.Glass then q.Material=Enum.Material.SmoothPlastic end end end
 elseif kind=='trap' then model=require(script.Parent.RoadGearModel).Trap(wm,CFrame.identity)
 else
  model=Instance.new('Model',wm)
  if kind=='cash' then
   for i=0,2 do part('Bill',Vector3.new(3,.15,1.6),Vector3.new(0,i*.17,0),i==2 and '68E887' or '299D57') end
   part('Band',Vector3.new(.7,.58,1.65),Vector3.new(0,.2,0),'FFE58D')
  elseif kind=='shoe' then
   part('Sole',Vector3.new(2.9,.28,1.1),Vector3.new(0,0,0),'FFFFFF');part('Toe',Vector3.new(1.8,.65,1),Vector3.new(-.45,.4,0),'4CC9FF');part('Heel',Vector3.new(1,1.4,1),Vector3.new(.9,.8,0),'1675CF')
   for i=0,2 do part('Lace',Vector3.new(.16,.09,1.03),Vector3.new(-.3+i*.3,.76,0),'FFFFFF') end
  else
   part('Grave',Vector3.new(1.8,2.5,.7),Vector3.new(0,1.3,0),({Wooden='A3754B',Stone='9AA6AC',Marble='F4E8DE',Golden='FFD34D',Emo='3A2E44',Military='6E7D45',Ghost='BFEFFF',Lunar='B08CFF'})[id or ''] or 'AE9FD1');part('Base',Vector3.new(2.4,.4,1.3),Vector3.new(0,0,0),'675785');part('Mark',Vector3.new(.3,1,.1),Vector3.new(0,1.4,-.4),'F5EDD6');part('Mark',Vector3.new(.9,.3,.1),Vector3.new(0,1.6,-.4),'F5EDD6')
  end
 end
 for _,q in model:GetDescendants() do if q:IsA('BasePart') then q.Anchored=true end end
 local cf,bounds=model:GetBoundingBox();local radius=math.max(bounds.X,bounds.Y,bounds.Z)*1.25
 local cam=Instance.new('Camera',v);cam.FieldOfView=36
 cam.CFrame=CFrame.lookAt(cf.Position+Vector3.new(radius*.8,radius*.55,radius),cf.Position)
 if kind=='weapon' then cam.CFrame=CFrame.lookAt(cf.Position+Vector3.new(radius,.35*radius,.25*radius),cf.Position) end
 if kind=='shovel' then cam.CFrame=CFrame.lookAt(cf.Position+Vector3.new(0,0,radius*1.25),cf.Position) end
 v.CurrentCamera=cam;return v
end
-- The screen a window is fitted to, and whether it is a touch screen: the ScreenGui's own size - or, in Studio, the
-- stand-ins set on PlayerGui (attributes FakeScreen, a Vector2, and FakeTouch), to look at a phone's layout
-- without a phone.
function U.Screen(gui)
 local touch=game:GetService('UserInputService').TouchEnabled
 local holder=gui.Parent
 if holder and game:GetService('RunService'):IsStudio() then
  local fake=holder:GetAttribute('FakeScreen')
  if typeof(fake)=='Vector2' then return fake,holder:GetAttribute('FakeTouch')==true end
 end
 local v=gui.AbsoluteSize;if v.X<1 or v.Y<1 then v=workspace.CurrentCamera.ViewportSize end
 return v,touch
end
-- How a window sits on the screen (owner, 2026-11-23: "the windows are not adaptive, they smear; all of them must
-- adapt and look good"). A window is laid out at its design size and scaled as one piece; wantW x wantH is the size
-- it asks for. It is scaled down until it fits, but not below `floor`, where its text stops being readable (it
-- used to go on down to .38 on a phone): from there it keeps that scale and becomes shorter instead - its contents
-- scroll - down to `min` design height, and only then scales further. A window that cannot scroll (opts.fixed)
-- only scales. (Until 2026-11-24 room was kept above and beside a window for its painted canopy; the flat look has
-- nothing that overhangs: a window keeps a margin of the screen instead - a twelfth of its height, a sixteenth of
-- its width - so that a card grown to its largest does not lie edge to edge.) The width is never changed. Returns
-- the scale and the height to give the window.
-- 2026-11-29 (owner, with eight pictures of the game on a phone: "the modals are very large, out of proportion on a
-- mobile device, so what is in them is unreally huge. It is very important to adapt the interface"): on a touch
-- screen a window was never drawn under .74 of its design size - on a phone 394 high that left room for two rows
-- of a dex and four of the seven daily gifts, each tile a quarter of the screen. A touch screen's floor is .55 now,
-- whatever a window asks for, and a touch screen keeps a margin of 12 pixels, not a twelfth of its height: on that
-- phone a window 660 high is drawn whole, as on a monitor, and the tallest (716) nearly so - it scrolls by a
-- finger's width. (.5 drew every window whole and its smallest letters under two millimetres.)
function U.FitModal(gui,wantW,wantH,opts)
 opts=opts or {}
 local screen,touch=U.Screen(gui)
 local floor=opts.floor or .66;if touch then floor=math.min(floor,.55) end;local top=opts.top or 0;local least=math.min(opts.min or 380,wantH)
 local kW=(screen.X-math.max(32,screen.X/16))/wantW;local room=screen.Y-(touch and 12 or math.max(24,screen.Y/12))
 local k=math.min(opts.max or 1.4,kW,room/(wantH+top));local h=wantH
 if not opts.fixed and k<floor then
  k=math.min(floor,kW);h=room/k-top
  if h<least then h=least;k=math.min(k,room/(least+top)) end
  h=math.min(wantH,math.floor(h))
 end
 return math.max(.1,k),h
end
return U
