-- Skin cases (owner, 2026-11-17: "skin cases are needed"; only the three Kalash skins; for zombucks, a duplicate
-- pays half back). Bought at the weapon stall's skins page; one skin comes out by Weight, Tier colours the card
-- (PetConfig.Tiers). A skin already owned returns Refund of the price. WeaponService "skinCase", WeaponSkins.
-- 2026-11-18 (owner: "new skins"; names agreed: "Skin Case 2, 3, 4", eleven skins each - six for the guns the game
-- had, five for the new guns): a case per set of the art (weapon-case-0N + weapon-models-01-skins[-0N]).
local function case(price,common,rare,epic)
 local skins={}
 for _,s in common do table.insert(skins,{Skin=s,Weight=16,Tier=3}) end
 for _,s in rare do table.insert(skins,{Skin=s,Weight=7,Tier=4}) end
 for _,s in epic do table.insert(skins,{Skin=s,Weight=2.7,Tier=5}) end
 return {Price=price,Refund=.5,Skins=skins}
end
return {
 -- 2026-11-23 (owner: "remove the Kalash skins Asiimov, Golden Dragon, Cyberpunk"): the first case held only those
 -- three and went with them; the other three moved up a name each, so the list still reads "Skin Case", "Skin
 -- Case 2", "Skin Case 3" (the store's Starter Pack gives the first of them).
 Order={"SkinCase","SkinCase2","SkinCase3"},
 SkinCase=case(150000,{"PolarCode","TwinSuns","Pulse","Foxfire"},{"Perigee","Afterglow","Corvus","Sidewinder"},{"Astrolabe","Mirage","Bathyscaphe"}),
 SkinCase2=case(400000,{"Scarab","Flytrap","DeathMoth","Mixtape"},{"BubbleRex","Amur","WildRose","RoseWindow"},{"PolePosition","Koi","Furnace"}),
 SkinCase3=case(1000000,{"NightRun","Argonaut","PorcelainHeron","CherryTilt"},{"Firecrest","Lanternfish","Joker","Mycelium"},{"MoonRover","Aurora","FossilBed"}),
}
