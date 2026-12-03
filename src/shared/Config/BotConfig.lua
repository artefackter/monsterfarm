-- Bots: farms nobody has taken are lived in by server-run "players" (BotService).
-- Owner, 2026-11-29: "I want the illusion of a populated obby. At first there will be no players, and though players
-- hardly interact, real ones will not want to play in an empty one. So the free farms should be settled by bots that
-- behave like an ordinary player: they level up, buy weapons, place monsters, grow graves, run on the treadmill,
-- upgrade the house, run to the ruins, fight bosses - so that the world seems alive. Their model must be a real one.
-- By default the obby is settled by (number of farms) - (number of players); when a new player comes in, a bot and
-- its activity disappear." And, the same day: no behaviour around purchases (VIP and the like), ever.
--
-- What a bot is NOT: it is not in the profiles (nothing of it is saved, it is on no saved leaderboard), it buys
-- nothing for Robux and says nothing in the chat.
return {
	-- Names (owner, 2026-11-29, asked which of two lists: "mix both"): nicknames as players have them and plain first
	-- names as display names are. A name is not used twice at a time.
	Names = {
		"kotik_mur", "Dimon4ik", "LeraPlay", "MaxPro777", "xX_Shadow_Xx", "noob_master09", "SonyaCute", "ArtemGamer",
		"PandaLove12", "KiraNeko", "TimaTop1", "bacon_king", "PolinaStar", "IvanGrom", "MilkaWay", "EgorKrut",
		"Lisa4ka", "DarkWolf_11", "StepaRun", "NastyaFox", "GoldenCat5", "MishaBro", "zombi_farmer", "Yarik_05",
		"Дима", "Лера", "Макс", "Соня", "Артём", "Кира", "Тима", "Полина", "Ваня", "Егор", "Лиза", "Стёпа",
		"Настя", "Миша", "Ярик", "Алиса", "Даня", "Вика", "Саша", "Катя", "Никита", "Маша", "Рома", "Ульяна",
	},
	-- The look (owner, the same day: an ordinary Roblox avatar put together from the catalogue's free things): the
	-- standard body, and hair, a shirt, trousers and sometimes a hat out of the free items Roblox itself made (found
	-- with AvatarEditorService:SearchCatalog, creator "Roblox", price 0, on 2026-11-29). Nobody's own avatar is copied.
	Look = {
		Hair = { 63690008, 2956239660, 451221329, 1103003368, 376526888, 376524487, 376548738, 376527350, 451220849,
			3814474927, 3814476174, 62234425, 7193442167, 6993754725, 7193448258, 9244111257, 9174355709, 9243987340,
			9244095135, 7193444640, 9243992729, 9244097555, 7193448988, 9244089488, 9244021842, 9174354743, 7193386173,
			7193449810, 7193445686, 9244122897 },
		Shirt = { 144076358, 607785314, 398633584, 144076436, 398634295, 3670737444, 382538059, 398635081, 382537702,
			382537085, 382538295, 4047884939, 4047884046, 4047886060 },
		Pants = { 144076760, 398634487, 398633812, 398635338, 382537806, 382538503, 382537569, 382537950 },
		Hat = { 607702162, 4819740796, 417457461, 617605556, 1772336109, 2646473721, 607700713, 48474313, 3403874988 },
		HatChance = 0.3,
		Skin = { "F5D7BC", "EAC39F", "D9A77E", "C68E6B", "A9714F", "8A5A3C", "6B4630", "FFD3A8", "F5CD30" },
	},
	-- How far along a new bot is: the location it has got to, by these chances (most are beginners - the game is new),
	-- and by that location everything else: speed about its recommended one, the house, the treadmill, the gun.
	Reach = { 26, 24, 18, 12, 8, 6, 3, 2, 1 },
	House = { 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7 },
	Treadmill = { 1, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7 },
	Gun = { "Deagle", "Uzi", "AK", "MP5", "M4", "Pump", "M249", "M249", "AWP", "AWP", "AWP", "AWP" },
	-- which graves its monsters came out of, by the location it has got to
	Graves = {
		{ "Wooden", "Wooden", "Stone" }, { "Wooden", "Stone", "Stone" }, { "Stone", "Stone", "Marble" },
		{ "Stone", "Marble", "Marble" }, { "Marble", "Marble", "Golden" }, { "Marble", "Golden", "Emo" },
		{ "Golden", "Emo", "Military" }, { "Golden", "Military", "Ghost" }, { "Emo", "Military", "Ghost" },
	},
	-- of the location's recommended points. (0.5 to 1.5 at first: a bot at 0.8 of it ran no faster than that
	-- location's monsters at night, gathered a pack of twelve and was down before it got anywhere. Players are well
	-- over the recommended speed of where they farm - the owner's friend had 20M in a location that asks 2.5M.)
	Speed = { 1.2, 4 },
	Monsters = { 0.5, 1 }, -- of what the house lets out on the beds
	-- Coming and going. A farm left free is taken by a new bot after Arrive seconds (a real one does not come the
	-- same second either); the first ones, as the server starts, come at once.
	Arrive = { 20, 70 },
	-- On the farm and the plaza a bot walks no faster than this, however trained: at 100 studs a second nobody steers
	-- between the beds (a player uses the slow mode there).
	FarmSpeed = 30,
	-- What it does, by weight; and for how long (seconds).
	Weights = { Train = 30, Beds = 14, House = 6, Bench = 6, Plaza = 12, Idle = 10, Road = 24, Boss = 10 },
	Train = { 20, 70 },
	Idle = { 4, 16 },
	Look_ = { 2, 6 }, -- standing by a monster, a board, a stall
	JumpChance = 0.08, -- per walk leg: a hop on the way, as players do
	-- The ruins. A bot goes no further than the location it has got to, takes a grave lying by the road (never a
	-- boss's hoard), and comes back - or it goes for a boss (Boss, below). It shoots what comes within its gun's
	-- range; out of hearts it is back at the gate, as a player is.
	Road = {
		Lane = 45, -- how far off the middle of the road it runs, at most
		Leg = 160, -- studs per stretch of the way (a path is found for each)
		Search = 3, -- grave spots it will try before it turns back
		Dig = 1.6, -- seconds over a grave (RoadConfig.Hold is 1.5)
		Shoot = { Range = 0.85, Every = 0.2, Hit = 0.55 }, -- of the gun's range; seconds between looks; share of its shots that hit
		-- an ordinary monster falls to about Kill seconds of its fire, whatever the gun and the location (a player's gun
		-- is upgraded at the workbench as they go further; a bot's is not)
		Kill = 1,
		Clear = 6, -- seconds at most it fights by a grave before it digs anyway
		Max = 2, -- bots in the ruins at a time (each wakes the monsters round it)
		Hearts = 0.35, -- with this share of its hearts left it gives up and runs home
	},
	-- Bosses (owner, 2026-11-29: "and let the bots attack the bosses"). A bot goes for a boss of its own location or
	-- the one before, asleep, in an arena no player is in; it starts the fight from inside, as a player does with the
	-- target button, and from then on the arena is shut on it. It keeps moving round the boss at Orbit of its gun's
	-- range and shoots - what the boss calls in first when it is close (Near studs), then the boss. Its shots take
	-- the boss down in about Seconds of shooting, whatever its gun (a player's gun is upgraded at the workbench; a
	-- bot's is not): so a fight is a fight of hearts - it wins if it lives that long. Out of hearts, or after Limit
	-- seconds, it is back at the gate and the boss goes to bed. A boss it beats is back in RoadConfig.Boss.Respawn
	-- seconds like any other; the boss's own grave is the bot's prize and goes home with it.
	-- Clear: before it goes in it deals with what has followed it down the road (seconds at most) - the first bot
	-- sent for a boss brought ten monsters into the arena with it and was down in six seconds. Risings: how many
	-- times it gets up in the fight when its hearts run out, as a player does with a rising from stock.
	Boss = { Seconds = { 40, 85 }, Limit = 160, Orbit = 0.7, Near = 20, Clear = 10, Risings = 1 },
	-- Melee (owner, 2026-11-29: "the bots cannot be hit and do not attack the player... a blow of a melee weapon on a
	-- bot must have the reaction it has on a player, one can take the grave and so on"). By the game's own rule a
	-- blow lands on people only on the road, and never on or from a newcomer under protection. A bot that is hit is
	-- knocked down and its grave lies on the ground for whoever picks it up; once up, it hits back if whoever hit it
	-- is still within Chase studs. And a bot that carries nothing goes for a player who carries a grave past it
	-- (within Notice studs) with Chance, no more often than every Again seconds: Seconds to reach them, one blow,
	-- and the grave they drop is its own if it gets to it first.
	-- 2026-12-02 (owner: "players must be able to hit one another even with no grave in their hands. And the bots too"):
	-- a bot with empty hands goes for a player with empty hands as well - Empty, the chance of it, lower than for one
	-- who carries a grave past it (Chance): a bot that jumped every passer-by would be all a road run is about.
	Melee = { Chance = 0.35, Empty = 0.2, Notice = 28, Chase = 40, Seconds = 4, Again = 25 },
}
