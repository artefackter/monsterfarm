-- Approved WorldV3 firearms; separated moving parts remain available for animation.
local Art=require(script.Parent.ArtKit);local World=require(script.Parent.WorldArt)
local C=require(script.Parent.Config.WeaponConfig)
local W={}
local Skins=require(script.Parent.WeaponSkins)
-- which anchor a moving part turns or slides about (WeaponArtAnchors)
local PIVOT={Barrels='Hinge',Foregrip='Hinge',Magazine='MagazinePivot',Bolt='BoltPivot',Pump='PumpPivot',Rotor='RotorPivot',Cylinder='CylinderPivot',Hammer='HammerPivot',FeedDrum='FeedDrumPivot'}
function W.Build(id,parent,cf,skin)
 assert(C[id],'Unknown firearm');cf=cf or CFrame.identity
 local asset=Skins.Asset(id,skin)
 if not Art.Has(asset) then asset=Skins.Base(id) end -- (a skin whose model has not arrived: the plain gun)
 if not Art.Has(asset) then asset=Skins.Base('Deagle') end -- (and a gun whose model has not: the starting one)
 local m=Instance.new('Model');m.Name='WeaponVisual';m:SetAttribute('ArtAsset',asset)
 local parts=Art.Spawn(asset,m,cf);local main=parts.Main;m.PrimaryPart=main
 m:SetAttribute('OriginOffset',cf:ToObjectSpace(main.CFrame))
 local anchors=require(script.Parent.WeaponArtAnchors);anchors=anchors[asset] or anchors[Skins.BaseOf(asset) or '']
 for name,p in parts do
  p.Anchored=false
  if p~=main then
   -- A part of two materials arrives as two meshes, Magazine and Magazine2 (the textured skins of 2026-11-18):
   -- both hang on one joint name, so both move together (WeaponAnimation goes by the joint's name).
   local base=name:gsub('%d+$','')
   local joint=Instance.new('Motor6D');joint.Name=base..'Joint';joint.Part0=main;joint.Part1=p
   local pivotName=PIVOT[base];local point=anchors and pivotName and anchors[pivotName];local pivot=point and cf*CFrame.new(point) or p.CFrame
   joint.C0=main.CFrame:ToObjectSpace(pivot);joint.C1=p.CFrame:ToObjectSpace(pivot);joint.Parent=main
  end
 end
 for _,name in {'Muzzle','Grip','SupportHand'} do
  local a=Instance.new('Attachment');a.Name=name;a.CFrame=main.CFrame:ToObjectSpace(cf*CFrame.new(World.Anchor(asset,name)));if name=='SupportHand' then a.CFrame*=CFrame.new(0,-.3,0)*CFrame.Angles(0,0,math.pi/2) end;a.Parent=main
 end
 m.Parent=parent;return m
end
return W
