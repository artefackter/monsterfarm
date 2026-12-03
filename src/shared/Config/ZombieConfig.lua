-- Display rarity follows the archetype; existing income grades stay intact.
-- The rotation (owner, 2026-11-13): six rarities, one look each - Farmer (Common), Miner (Uncommon), Punk (Rare),
-- Knight (Epic), Assassin (Legendary), King (Mythic). Bigger rarities are much bigger (RaritySize).
-- The families of 2026-11-14 (MonsterFamilies) bring one look per rarity each (a Princess instead of a King for some).
local NF=require(script.Parent.MonsterFamilies)
local families={"Deer","Parasite","Stalker","Verity","RingMaw","CaveDweller"}
local function all(look,extra)
 local list={};for _,f in families do table.insert(list,f..look) end
 for _,id in extra or {} do table.insert(list,id) end
 local tier=table.find(NF.Looks,look)
 for _,id in NF.Tier(tier) do table.insert(list,id) end
 return list
end
-- Income, zombucks a second by rarity. 2026-11-29 (owner: "fewer monsters on the farm - there are many now, 28 -
-- and raise the monsters' income rating, let it be bigger, up to millions"): 5, 20, 80, 320, 1,300, 6,500 - it was
-- 1, 4, 15, 60, 250, 1,200 - and a merged monster earns 4 and 25 times its kind (Stars.Income; 3.5 and 12 before).
-- The house lets 5 to 16 monsters out now, not 8 to 28 (HouseConfig), so a farm of the same kinds earns about
-- three times what it did, and the best one there can be - sixteen mythic monsters of three stars, 162,500 each -
-- 2.6 million a second before the prestige, the dex and the pass multiply it. Prices were left as they are.
return {Tiers={"Common","Uncommon","Rare","Epic","Legendary","Mythic"}, Income={5,20,80,320,1300,6500},
 Types={all("Farmer"),all("Miner"),all("Punk"),all("Knight",{"SirenHead"}),all("Assassin",{"BuckshotDealer","SirenHead"}),all("King",{"BuckshotDealer"})},
 -- No mutations since 2026-11-15 (owner: "remove them, labels as agreed: Farmer Common, Miner Uncommon..."): the chances
 -- are 0 and ProfileV3 clears the ones already hatched; the multipliers stay for old code paths.
 Mutations={None=1,Golden=2,Lunar=3,Rainbow=10}, RainbowChance=0,LunarChance=0,GoldenChance=0,SaleSeconds=30,
 -- 2026-11-23 (owner: "monsters must now be able to grow; the higher a monster's rarity, the bigger it can grow in
 -- the end", and "the player must be able to climb onto a monster, moving over it as over any building"):
 --   RaritySize  how big each rarity stands fully grown (it was 1 to 2.05; a monster of size 1 is 12 studs tall).
 --   Grow        a monster put on a bed for the first time starts Height studs tall, whatever it is, and reaches
 --               its full size in Seconds (by rarity), growing in steps of Step of the full size; the clock runs
 --               from that first moment on, in the crypt and offline too. Growth is looks and climbing only: it
 --               earns the same at any size. (Owner, 2026-11-27: "the growing must start from the very smallest":
 --               it started at From = .3 of the full size - 3.6 studs for a common monster and 11 for a mythic
 --               one, taller than the player from its first second.)
 --   Climb       the unseen things a client puts on a monster standing on a farm so that players can walk on it: a
 --               box for each of its Boxes largest parts (none smaller than MinSize studs at full size 1) and a
 --               ladder on each of its four sides, from the ground to its top. ZombieVisuals.
 RaritySize={1,1.2,1.5,1.9,2.4,3},
 Grow={Height=2,Step=.02,Seconds={45,90,180,360,720,1500}},
 Climb={Boxes=14,MinSize=.7,Range=140},
 Stars={Max=3,Income={1,4,25},Power={1,1.5,2},Size={1,1.15,1.3}}} -- merging: income, guard and digger strength, model size per star
