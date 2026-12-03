-- The families added on 2026-11-14 (owner: "new monsters - Granny, Grandpa, Slendrina, Slenderman, Slendrina's Mom,
-- new parasites, Longmaw, the Stranger, the Mimic - with their icons and all their looks"). Unlike the first six
-- families (whose Miner, Knight and King are outfits over another look), each of these has a model of its own for every
-- rarity: art/*-optimized-v1, made rigid by art/roblox-import-v1 (ReplicatedStorage.ArtModels, named like the id).
-- The new parasites are the SRP four (art/srp-optimized-v1). Pure data: MonsterCollection, ZombieConfig and Locale
-- read it.
local F = {}

-- dex order
F.Order = {
	"Granny", "Grandfather", "Slenderman", "Slendrina", "SpiderMom", "Longmaw", "HoodedStranger", "Mimic",
	"AdaptedViscera", "AssimilatedAdventurer", "Dredge", "PrimitiveSummoner",
	-- 2026-11-18 (owner: "new enemies"; the five families of the six new locations - art/blind-crawler-, longfinger-,
	-- pale-watcher-, pale-grinner- and floating-grin-optimized-v1, made rigid into art/roblox-import-v1/monsters-v2)
	"PaleWatcher", "PaleGrinner", "Longfinger", "BlindCrawler", "FloatingGrin",
	-- 2026-11-23 (owner: "there are not enough monsters on the locations, some repeat - add some to your taste";
	-- then "yes, do it" to new families with art of their own): seven original families, one or two for each of the
	-- locations 7-12, so that no family is met in two of them. Built by art/roblox-import-v1/tools/
	-- build_monsters_v3.py (monsters-v3): a road form and six looks each. Their names: the owner, the same day -
	-- "the names you propose - I will agree".
	"Shackler", "Mannequin", "Doughboy", "Twinfang", "Riftling", "Hollownaut", "Starmite",
}
-- named family first, as the owner agreed them ("Longfinger Farmer" / "Длиннопалый Фермер")
F.FamilyFirst = { PaleWatcher = true, PaleGrinner = true, Longfinger = true, BlindCrawler = true, FloatingGrin = true,
	Shackler = true, Mannequin = true, Doughboy = true, Twinfang = true, Riftling = true, Hollownaut = true, Starmite = true }

-- one look per rarity, Common .. Mythic; the Mythic look is a Princess for the women
F.Looks = { "Farmer", "Miner", "Punk", "Knight", "Assassin", "King" }
F.Princess = { Granny = true, Slendrina = true, SpiderMom = true, Longmaw = true, Mimic = true }

-- names, English and Russian (the owner's names where given)
F.Names = {
	Granny = { "Granny", "Гренни" },
	Grandfather = { "Grandpa", "Дед" },
	Slenderman = { "Slenderman", "Слендермен" },
	Slendrina = { "Slendrina", "Слендерина" },
	SpiderMom = { "Slendrina's Mom", "Мама Слендерины" },
	Longmaw = { "Longmaw", "Длиннорот" },
	HoodedStranger = { "Stranger", "Незнакомец" },
	Mimic = { "Mimic", "Мимик" },
	AdaptedViscera = { "Viscera", "Висцера" },
	AssimilatedAdventurer = { "Assimilant", "Ассимилянт" },
	Dredge = { "Dredge", "Дредж" },
	PrimitiveSummoner = { "Summoner", "Призыватель" },
	PaleWatcher = { "Pale Watcher", "Бледный наблюдатель" },
	PaleGrinner = { "Pale Grinner", "Бледный оскал" },
	Longfinger = { "Longfinger", "Длиннопалый" },
	BlindCrawler = { "Blind Crawler", "Слепой ползун" },
	FloatingGrin = { "Floating Grin", "Парящий оскал" },
	-- (2026-11-23, agreed beforehand: "the names you propose - I will agree")
	Shackler = { "Shackler", "Кандальник" },
	Mannequin = { "Mannequin", "Манекен" },
	Doughboy = { "Doughboy", "Тестяк" },
	Twinfang = { "Twinfang", "Двуглав" },
	Riftling = { "Riftling", "Разломник" },
	Hollownaut = { "Hollownaut", "Пустонавт" },
	Starmite = { "Starmite", "Звёздный клещ" },
}
F.LookNames = {
	Farmer = { "Farmer", "Фермер" },
	Miner = { "Miner", "Шахтёр" },
	Punk = { "Punk", "Нефор" },
	Knight = { "Knight", "Рыцарь" },
	Assassin = { "Assassin", "Убийца" },
	King = { "King", "Король" },
	Princess = { "Princess", "Принцесса" },
}

function F.Look(family, tier)
	local look = F.Looks[tier]
	if look == "King" and F.Princess[family] then
		return "Princess"
	end
	return look
end

function F.Id(family, tier)
	return family .. F.Look(family, tier)
end

-- every new id of a rarity, in dex order
function F.Tier(tier)
	local list = {}
	for _, family in F.Order do
		table.insert(list, F.Id(family, tier))
	end
	return list
end

return F
