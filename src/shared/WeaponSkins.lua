-- Cosmetic finishes; selection is validated against the owned weapon on the server.
-- Since 2026-11-17 a skin has to be owned as well: it comes out of a skin case (Config.SkinCaseConfig,
-- WeaponService "skinCase"). d.skinsOwned = {Skin=true}; a skin a player wore before that day is theirs (S.Init).
-- 2026-11-18 (owner: "new skins" - art/weapon-case-01..03 for the guns the game had, art/weapon-models-01-skins* for
-- the five new guns): 33 more, three a gun. Their models are ArtModels Skin_<Weapon>_<Skin>
-- (art/roblox-import-v1/guns), their painted pictures Icons modal_skin_<Skin>. A skin's id is unique among all guns.
local C=require(script.Parent.Config.WeaponConfig)
-- 2026-11-23 (owner: "remove the Kalash skins Asiimov, Golden Dragon, Cyberpunk"): the first three skins are gone,
-- with their models and their case; a profile that owned or wore one loses it (S.Init, S.Migrate).
local S={Order={"Default"},Styles={}}
-- (in the order of the three sets they came in)
S.Sets={
 Deagle={"PolarCode","Scarab","NightRun"},Double={"TwinSuns","Flytrap","Argonaut"},AK={"Pulse","DeathMoth","PorcelainHeron"},
 M4={"Perigee","BubbleRex","Firecrest"},Pump={"Afterglow","Amur","Lanternfish"},M249={"Astrolabe","PolePosition","MoonRover"},
 Uzi={"Foxfire","Mixtape","CherryTilt"},Magnum={"Corvus","WildRose","Joker"},Groza={"Sidewinder","RoseWindow","Mycelium"},
 SCAR={"Mirage","Koi","Aurora"},Minigun={"Bathyscaphe","Furnace","FossilBed"},
}
for weapon,list in S.Sets do for _,skin in list do S.Styles[skin]={Weapon=weapon,Asset="Skin_"..weapon.."_"..skin} end end
-- A gun's skins in menu order (without "Default").
function S.For(weapon)
 local out={}
 if weapon=="AK" then for i=2,#S.Order do table.insert(out,S.Order[i]) end end
 for _,skin in S.Sets[weapon] or {} do table.insert(out,skin) end
 return out
end
function S.Valid(weapon,skin)
 if not table.find(C.Order,weapon) then return false end
 return skin=="Default" or (S.Styles[skin]~=nil and S.Styles[skin].Weapon==weapon)
end
function S.Migrate(d)
 local old=type(d.weaponSkins)=="table" and d.weaponSkins or {};local clean={}
 for _,id in C.Order do local value=old[id];clean[id]=type(value)=="string" and S.Valid(id,value) and value or "Default" end
 d.weaponSkins=clean;return d
end
function S.Init(d)
 if type(d.weaponSkins)~="table" then S.Migrate(d) end
 if type(d.skinsOwned)~="table" then
  d.skinsOwned={}
  for _,skin in d.weaponSkins do if S.Styles[skin] then d.skinsOwned[skin]=true end end
 else for skin in d.skinsOwned do if not S.Styles[skin] then d.skinsOwned[skin]=nil end end end
 return d.skinsOwned
end
function S.Owned(d,skin) return skin=="Default" or S.Init(d)[skin]==true end
function S.Select(d,weapon,skin)
 if type(d.weapons)~="table" or d.weapons[weapon]~=true or not S.Valid(weapon,skin) or not S.Owned(d,skin) then return false end
 if type(d.weaponSkins)~="table" then S.Migrate(d) end
 d.weaponSkins[weapon]=skin;return true
end
-- The gun's own model, without a skin.
function S.Base(weapon)
 return C[weapon] and (C[weapon].ArtAsset or "V3_Gun"..weapon)
end
function S.Asset(weapon,skin)
 local finish=S.Styles[skin];if finish and finish.Weapon==weapon then return finish.Asset end
 return S.Base(weapon)
end
-- The gun a skin's model stands in for (its anchors are that gun's): "Skin_AK_Pulse" -> "V3_GunAK".
function S.BaseOf(asset)
 local weapon=type(asset)=="string" and asset:match("^Skin_(%w+)_")
 return weapon and S.Base(weapon) or nil
end
return S
