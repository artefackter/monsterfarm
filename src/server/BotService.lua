-- Bots: the farms nobody has taken are lived in (BotConfig has the owner's words and the numbers).
--
-- A bot is a plain table used as a farm's owner wherever the game takes a player ("key": UserId below zero,
-- DisplayName, Character, Get/SetAttribute that write to its character model - so every client reads a bot's state
-- off its model the way it reads a player's off the Player), a profile table of its own that is never saved and is
-- not in DataService.Profiles (PlotService.Guests instead), and an ordinary R15 avatar with a Humanoid that the
-- server walks about. Its farm is built by the game's own services from that profile - the house, the treadmill, the
-- fence, graves in the cemetery, monsters on the beds - and lives by the game's own rules: income every second,
-- graves grow and are opened, the best monsters go out on the beds, the house and the treadmill are upgraded when
-- the money is there, training on the treadmill adds speed. In the ruins it is a runner like any other: the
-- monsters chase and bite it (RoadService.Guests), it shoots them, digs a grave by the road and carries it home.
-- Not yet: boss fights and the bosses' hoards (a bot keeps out of the arenas), night raids on a bot's farm, pets.
--
-- There are (farms) - (players) of them. A player who comes in takes a bot's place: the bot, its avatar and its
-- farm are gone before the player's farm is laid out (Main calls MakeRoom); a farm a player left is taken again
-- after BotConfig.Arrive seconds.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Pathfinding = game:GetService("PathfindingService")
local Collection = game:GetService("CollectionService")
local S = RS.Shared
local C = require(S.Config.BotConfig)
local AC = require(S.Config.AnimationConfig)
local GC = require(S.Config.GraveConfig)
local PC = require(S.Config.PlacementConfig)
local RC = require(S.Config.RoadConfig)
local WC = require(S.Config.WeaponConfig)
local SC = require(S.Config.ShopConfig)
local IC = require(S.Config.InterfaceConfig)
local ZC = require(S.Config.ZombieConfig)
local Progression = require(S.Config.RoadProgression)
local HouseRules = require(S.HouseRules)
local RoadRules = require(S.RoadRules)
local Place = require(S.PlacementRules)
local P = require(script.Parent.PlotService)
local Z = require(script.Parent.ZombieService)
local G = require(script.Parent.GraveService)
local House = require(script.Parent.HouseService)
local Bank = require(script.Parent.BankService)
local Fence = require(script.Parent.FenceService)
local Income = require(script.Parent.IncomeService)
local Day = require(script.Parent.DayNightService)
local Road = require(script.Parent.RoadService)
local M = require(script.Parent.MutantService)
local Navigation = require(script.Parent.MutantNavigation)
local Actions = require(script.Parent.ActionService)

local Bots = { List = {} }
local rng = Random.new()
local folder, roster
local serial = 0

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end
local function pick(list)
	return list[rng:NextInteger(1, #list)]
end

-- The owner key ------------------------------------------------------------------------------------------------
local function newKey(name)
	serial += 1
	local attr = {}
	local key = { UserId = -(1000 + serial), Name = name, DisplayName = name, Bot = true, Parent = workspace, LocaleId = "en-us" }
	function key:GetAttribute(k)
		return attr[k]
	end
	function key:SetAttribute(k, v)
		if attr[k] == v then
			return
		end
		attr[k] = v
		local m = self.Character
		if m and m.Parent then
			m:SetAttribute(k, v)
		end
	end
	function key:FindFirstChild()
		return nil
	end
	function key:IsA()
		return false
	end
	function key:Kick() end
	function key:GetNetworkPing()
		return 0
	end
	key.Attributes = attr
	return key
end

-- The profile ----------------------------------------------------------------------------------------------------
local function reach()
	local total = 0
	for _, w in C.Reach do
		total += w
	end
	local roll = rng:NextNumber() * total
	for i, w in C.Reach do
		roll -= w
		if roll <= 0 then
			return i
		end
	end
	return 1
end
local function migrate(d)
	require(S.ProfileV3).Migrate(d)
	require(S.InterfaceRules).Migrate(d)
	require(S.PetRules).Migrate(d)
	require(S.WeaponRules).Migrate(d)
	require(S.WeaponUpgrades).Migrate(d)
	require(S.QuestRules).Migrate(d)
	d.upgrades = d.upgrades or {}
	HouseRules.Migrate(d)
	RoadRules.Migrate(d)
	for _, z in d.zombies do
		require(S.MonsterCollection).Promote(z, d.zombiedex)
	end
	Place.Migrate(d)
end
local function graveKind(L)
	return pick(C.Graves[math.min(L, #C.Graves)])
end
local function newGrave(kind, location, grown)
	local g = G.New(kind)
	g.location = location
	g.fromRoad = true
	g.plantedAt = os.time() - math.floor(GC[kind].Seconds * grown)
	return g
end
local function newProfile(L)
	local now = os.time()
	local d = {
		coins = 0, speedPoints = 0, zombies = {}, graves = {}, upgrades = {}, zombiedex = {}, dailyStreak = 0, lastDailyAt = 0,
		lastSeenAt = now, playTime = 3600 * L, tutorialDone = true, tutorialStep = 9, version = SC.Version, vouchers = {}, shopUsed = {},
	}
	d.speedPoints = math.floor(Progression.Districts[L].RecommendedSpeed * rng:NextNumber(C.Speed[1], C.Speed[2]))
	d.healthPoints = d.speedPoints
	d.houseLevel = math.max(1, C.House[L] - (rng:NextNumber() < 0.3 and 1 or 0))
	d.treadmill = C.Treadmill[L]
	migrate(d) -- (the house level is known from here on: the beds' room depends on it)
	local room = HouseRules.FieldCap(d)
	local count = math.max(2, math.floor(room * rng:NextNumber(C.Monsters[1], C.Monsters[2]) + 0.5)) + rng:NextInteger(0, 3)
	for n = 1, count do
		local kind = graveKind(L)
		local z = Z.Roll(GC[kind].Weights, false, false, 1, GC[kind].MinTier, rng:NextInteger(1, L), nil)
		z.slot = n
		-- most are grown; one or two are still growing, as on a farm somebody plays on
		z.born = n <= count - 2 and 0 or now - rng:NextInteger(5, 60)
		d.zombiedex[z.type .. ":" .. z.mutation] = true
		table.insert(d.zombies, z)
	end
	for n = 1, rng:NextInteger(1, 3) do
		local g = newGrave(graveKind(L), rng:NextInteger(1, L), rng:NextNumber(0.1, 1.1))
		g.slot = n
		table.insert(d.graves, g)
	end
	local nextHouse = HouseRules.Next(d)
	d.coins = math.floor((nextHouse and nextHouse.Price or 100000000) * rng:NextNumber(0.1, 0.8))
	-- spots for the graves: the layout is laid anew (the first migrate marked it done, with no graves yet - and a
	-- grave without a spot is drawn in an old default place but cannot be walked to). The monsters are still in the
	-- crypt: Z.PlaceBest puts them out.
	d.farmLayoutVersion = nil
	Place.Migrate(d)
	for _, g in d.graves do
		g.pos = g.pos or Place.FindFree(d, "Grave", g)
	end
	return d
end

-- The avatar -------------------------------------------------------------------------------------------------------
local function describe()
	local L = C.Look
	local d = Instance.new("HumanoidDescription")
	local skin = Color3.fromHex(pick(L.Skin))
	d.HeadColor, d.TorsoColor, d.LeftArmColor, d.RightArmColor, d.LeftLegColor, d.RightLegColor = skin, skin, skin, skin, skin, skin
	d.HairAccessory = tostring(pick(L.Hair))
	d.Shirt = pick(L.Shirt)
	d.Pants = pick(L.Pants)
	if rng:NextNumber() < L.HatChance then
		d.HatAccessory = tostring(pick(L.Hat))
	end
	return d
end
local function load(animator, id, looped)
	local a = Instance.new("Animation")
	a.AnimationId = "rbxassetid://" .. id
	local track = animator:LoadAnimation(a)
	track.Looped = looped
	track.Priority = Enum.AnimationPriority.Core
	return track
end
local function dress(bot)
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(bot.look, Enum.HumanoidRigType.R15)
	end)
	if not ok or not model then
		ok, model = pcall(function()
			return Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
		end)
	end
	if not ok or not model or not bot.alive then
		if ok and model then
			model:Destroy()
		end
		return false
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not hum or not root then
		model:Destroy()
		return false
	end
	for _, q in model:GetDescendants() do
		if q:IsA("LuaSourceContainer") then
			q:Destroy()
		end
	end
	model.Name = bot.name
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	hum.DisplayName = bot.name
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	hum.BreakJointsOnDeath = false
	hum.RequiresNeck = false
	hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
	bot.model, bot.hum, bot.root = model, hum, root
	bot.key.Character = model
	model:SetAttribute("BotId", bot.key.UserId)
	for k, v in bot.key.Attributes do
		model:SetAttribute(k, v)
	end
	model:PivotTo(bot.plot.Base * CFrame.new(rng:NextNumber(-12, -4), 4, rng:NextNumber(-30, -12)))
	model.Parent = folder
	Collection:AddTag(model, "BotPlayer")
	pcall(function()
		root:SetNetworkOwner(nil)
	end)
	bot.tracks = {
		idle = load(animator, AC.Idle[1].Id, true), walk = load(animator, AC.Walk.Id, true), run = load(animator, AC.Run.Id, true),
		fall = load(animator, AC.Fall, true),
	}
	bot.anim = nil
	return true
end
-- The legs: the same clips a player's Animate plays, chosen ten times a second by how it moves.
local function animate(bot)
	local hum, root, tracks = bot.hum, bot.root, bot.tracks
	if not tracks or not root.Parent then
		return
	end
	local v = root.AssemblyLinearVelocity
	local speed = flat(v).Magnitude
	local state = hum:GetState()
	local name, rate = "idle", 1
	if bot.key:GetAttribute("Training") then
		name, rate = "run", AC.TreadmillWarp.Base + AC.TreadmillWarp.PerLevel * (RoadRules.Level(bot.d) - 1)
	elseif state == Enum.HumanoidStateType.Freefall or state == Enum.HumanoidStateType.Jumping then
		name = "fall"
	elseif speed >= AC.RunFrom then
		name, rate = "run", math.clamp(speed / AC.Run.Natural, AC.RunWarp[1], AC.RunWarp[2])
	elseif speed > 0.8 then
		name, rate = "walk", math.clamp(speed / AC.Walk.Natural, AC.WalkWarp[1], AC.WalkWarp[2])
	end
	if bot.anim ~= name then
		if bot.anim then
			tracks[bot.anim]:Stop(0.15)
		end
		tracks[name]:Play(0.15)
		bot.anim = name
	end
	tracks[name]:AdjustSpeed(rate)
end

-- Getting about ------------------------------------------------------------------------------------------------------
local function pause(bot, a, b)
	local untilAt = os.clock() + (b and rng:NextNumber(a, b) or a)
	while bot.alive and os.clock() < untilAt do
		task.wait(0.2)
	end
	return bot.alive
end
local function here(bot)
	return bot.alive and bot.root ~= nil and bot.root.Parent ~= nil
end
local function local_(bot, x, z, y)
	return (bot.plot.Base * CFrame.new(x, y or 3, z)).Position
end
local function face(bot, point)
	local at = bot.root.Position
	local to = Vector3.new(point.X, at.Y, point.Z)
	if (to - at).Magnitude > 0.5 then
		bot.root.CFrame = CFrame.lookAt(at, to)
	end
end
local function put(bot, cf)
	bot.root.AssemblyLinearVelocity = Vector3.zero
	bot.model:PivotTo(cf)
end
-- A point of the farm's cemetery, in the yard's own frame: its opening is at (0, -Half), looking along -Z.
local function yardXZ(lx, lz)
	local c = PC.Cemetery
	local a = math.rad(c.Yaw)
	return c.X + lx * math.cos(a) + lz * math.sin(a), c.Z - lx * math.sin(a) + lz * math.cos(a)
end
local function yard(bot, lx, lz)
	local x, z = yardXZ(lx, lz)
	return local_(bot, x, z)
end
-- Where to stand by a grave: 4 studs off it, inside the yard, clear of the crypt, on the side nearest the opening.
local function besideGrave(g)
	local c = PC.Cemetery
	local room = c.Half - 3.5
	local doorX, doorZ = yardXZ(0, -(c.Half - 4))
	local bestX, bestZ, bestScore
	for i = 0, 7 do
		local a = i * math.pi / 4
		local x, z = g.pos.x + math.cos(a) * 4, g.pos.z + math.sin(a) * 4
		if math.abs(x - c.X) <= room and math.abs(z - c.Z) <= room and not Place.InTurned(PC.Crypt.Keep, { x = x, z = z }, 2.5) then
			local score = (x - doorX) ^ 2 + (z - doorZ) ^ 2
			if not bestScore or score < bestScore then
				bestX, bestZ, bestScore = x, z, score
			end
		end
	end
	return bestX or g.pos.x, bestZ or g.pos.z
end
-- Walk to a point: by a found path when there is one, straight otherwise; `speed` may be a function (the road: a
-- bite slows, a grave weighs). Returns true when it got within `near` studs. `watch` (optional) is asked on the way
-- and stops the walk when it returns true. `straight`: no path is looked for unless it gets stuck (the road is open,
-- and a search at every stretch would halt a fast runner again and again). `flow`: a point on the way - reached
-- from a stride off, and it does not stop there.
local function walk(bot, goal, speed, near, watch, straight, flow)
	near = near or 3
	local hum, root = bot.hum, bot.root
	local function pace()
		local s = type(speed) == "function" and speed() or speed
		if math.abs(hum.WalkSpeed - s) > 0.05 then
			hum.WalkSpeed = s
		end
		return s
	end
	-- returns true (there), false (gave up) or "stuck" (not moving: something is in the way)
	local function leg(point, last)
		local s = pace()
		local budget = os.clock() + flat(point - root.Position).Magnitude / math.max(s, 6) * 1.6 + 3
		local stuckAt, stuckFrom, stuck = os.clock(), root.Position, 0
		while here(bot) do
			-- knocked down (a player's blow), or busy with a blow of its own: the walk waits
			while here(bot) and (Actions.Blocked(bot.key) or bot.melee) do
				task.wait(0.1)
				budget += 0.1
				stuckAt, stuckFrom, stuck = os.clock(), root.Position, 0
			end
			s = pace()
			hum:MoveTo(point)
			task.wait(0.12)
			if not here(bot) or (watch and watch()) then
				return false
			end
			local left = flat(point - root.Position).Magnitude
			if left <= (last and near or math.max(3, s * 0.22)) then
				return true
			end
			if os.clock() > budget then
				return false
			end
			if os.clock() - stuckAt > 0.8 then
				if flat(root.Position - stuckFrom).Magnitude < math.max(1, s * 0.08) then
					stuck += 1
					hum.Jump = true
					if stuck >= 2 then
						return "stuck"
					end
				else
					stuck = 0
				end
				stuckAt, stuckFrom = os.clock(), root.Position
			end
		end
		return false
	end
	local function byPath(to, last)
		local path = Pathfinding:CreatePath({ AgentRadius = 2, AgentHeight = 5.5, AgentCanJump = true, WaypointSpacing = 10 })
		local ok = pcall(function()
			path:ComputeAsync(root.Position, to)
		end)
		if not here(bot) or not ok or path.Status ~= Enum.PathStatus.Success then
			return false
		end
		local points = path:GetWaypoints()
		for i = 2, #points do
			if points[i].Action == Enum.PathWaypointAction.Jump then
				hum.Jump = true
			end
			if leg(points[i].Position, last and i == #points) ~= true then
				return false
			end
		end
		return true
	end
	if rng:NextNumber() < C.JumpChance then
		hum.Jump = true
	end
	local done = false
	if not straight and flat(goal - root.Position).Magnitude > 12 then
		done = byPath(goal, not flow)
	end
	local tries = 0
	while not done and here(bot) and not (watch and watch()) and tries < 6 do
		tries += 1
		local result = leg(goal, not flow)
		if result == true then
			done = true
		elseif result == "stuck" then
			-- round whatever it is: a path for the next stretch, then straight on again
			local ahead = flat(goal - root.Position)
			local to = ahead.Magnitude > 70 and root.Position + ahead.Unit * 70 or goal
			if not byPath(to, false) and here(bot) then
				-- no way found: a step aside
				hum:MoveTo(root.Position + Vector3.new(rng:NextNumber(-10, 10), 0, rng:NextNumber(-10, 10)))
				task.wait(0.6)
			end
		else
			break
		end
	end
	if here(bot) and not flow then
		hum:MoveTo(root.Position)
	end
	return done and here(bot)
end
local function farmSpeed(bot)
	return math.clamp(RoadRules.Speed(bot.d), 16, C.FarmSpeed)
end
-- Home: inside the gate. (From anywhere on the island it walks; if the way is lost it is simply put there, as a
-- player who presses "home" is.)
local function goHome(bot)
	local inside = local_(bot, rng:NextNumber(-8, -2), -44)
	if not walk(bot, inside, farmSpeed(bot), 6) and here(bot) then
		put(bot, CFrame.new(inside + Vector3.new(0, 2, 0)))
	end
	return here(bot)
end
local function onFarm(bot)
	local v = bot.plot.Base:PointToObjectSpace(bot.root.Position)
	return math.abs(v.X) < 62 and math.abs(v.Z) < 62
end

-- The farm's own life (once a second, whatever the avatar is doing) --------------------------------------------------
local function openGrave(bot, g)
	local d, key = bot.d, bot.key
	local at = table.find(d.graves, g)
	local free = Z.Slot(d, "Crypt")
	if not at or not free or G.Remaining(d, g) > 0 then
		return nil
	end
	local z = Z.Roll(GC[g.type].Weights, Day.State(), g.starter, 1, GC[g.type].MinTier, g.location, G.Family(g))
	z.slot = free
	table.remove(d.graves, at)
	table.insert(d.zombies, z)
	d.zombiedex[z.type .. ":" .. z.mutation] = true
	G.Render(key, d)
	-- (the game tells everybody of a rare monster out of a grave - a bot's too)
	if z.tier >= 3 then
		RS.Remotes.Notice:FireAllClients("rare", { name = key.DisplayName, rarity = ZC.Tiers[z.tier], type = z.type })
	end
	return z
end
local function plant(bot, item)
	local d = bot.d
	local slot = G.Slot(d)
	if not slot then
		return false
	end
	item.slot = slot
	item.plantedAt = os.time()
	item.pos = Place.FindFree(d, "Grave", item)
	if not item.pos then
		item.slot = nil
		return false
	end
	table.insert(d.graves, item)
	G.Render(bot.key, d)
	return true
end
local function second(bot)
	local d, key = bot.d, bot.key
	local n = Income.Tick(d)
	key:SetAttribute("IncomeRate", n)
	key:SetAttribute("SpeedPoints", d.speedPoints)
	-- (the players list reads the bots from here: a bot far from a player is not on that player's screen)
	if bot.card then
		bot.card:SetAttribute("IncomeRate", n)
		bot.card:SetAttribute("SpeedPoints", d.speedPoints)
	end
	House.Tick(key, d)
	G.Render(key, d)
	-- the money: the treadmill first, then the house
	local better = RoadRules.Next(d)
	if better and d.coins >= better.Price * 1.5 then
		RoadRules.Upgrade(d)
	end
	local house = HouseRules.Next(d)
	if house and not d.houseEnds and d.coins >= house.Price then
		bot.wantsHouse = true
	end
	bot.ticks = (bot.ticks or 0) + 1
	if bot.ticks % 6 == 0 then
		Z.Render(key, d)
	end
end

-- What it does -------------------------------------------------------------------------------------------------------
local Do = {}
function Do.Train(bot)
	local d, key = bot.d, bot.key
	local t = RC.TreadmillSpot
	local frame = bot.plot.Base * CFrame.new(t.X, t.Y, t.Z) * CFrame.Angles(0, math.rad(t.Yaw or 0), 0)
	if not walk(bot, (frame * CFrame.new(0, 3.5, t.D / 2 + 3)).Position, farmSpeed(bot), 4) then
		return
	end
	put(bot, frame * CFrame.new(0, 4.6, 1.5)) -- on the belt, facing its console
	task.wait(0.4)
	key:SetAttribute("TreadmillLevel", RoadRules.Level(d))
	key:SetAttribute("TreadmillRate", RoadRules.Rate(d))
	key:SetAttribute("Training", true)
	local untilAt = os.clock() + rng:NextNumber(C.Train[1], C.Train[2])
	local last = os.clock()
	while here(bot) and os.clock() < untilAt do
		task.wait(0.25)
		local now = os.clock()
		local gain = RoadRules.Train(d, now - last)
		last = now
		if gain > 0 then
			key:SetAttribute("TrainingStepGain", gain)
			key:SetAttribute("TrainingStepAt", workspace:GetServerTimeNow())
			key:SetAttribute("SpeedPoints", d.speedPoints)
		end
		-- held on the belt (nothing else moves it, but a shove would)
		local v = frame:PointToObjectSpace(bot.root.Position)
		if math.abs(v.X) > t.W / 2 or math.abs(v.Z) > t.D / 2 then
			put(bot, frame * CFrame.new(0, 4.6, 1.5))
		end
	end
	key:SetAttribute("Training", false)
	if here(bot) then
		put(bot, frame * CFrame.new(0, 4.5, t.D / 2 + 3) * CFrame.Angles(0, math.pi, 0))
	end
end
function Do.Beds(bot)
	local d = bot.d
	local out = {}
	for _, z in d.zombies do
		if z.zone == "Field" and z.pos then
			table.insert(out, z)
		end
	end
	for n = 1, math.min(#out, rng:NextInteger(1, 3)) do
		local z = pick(out)
		local spot = local_(bot, z.pos.x - 4, z.pos.z + rng:NextNumber(-2, 2))
		if not walk(bot, spot, farmSpeed(bot), 3) then
			return
		end
		face(bot, local_(bot, z.pos.x, z.pos.z))
		if not pause(bot, C.Look_[1], C.Look_[2]) then
			return
		end
	end
	if Z.PlaceBest(bot.key, d) then
		pause(bot, 1, 2)
	end
end
-- The cemetery: open what has grown, put the monsters out.
function Do.Graves(bot)
	local d = bot.d
	local opened = false
	for _, g in table.clone(d.graves) do
		if not here(bot) then
			return
		end
		if G.Remaining(d, g) == 0 and g.pos and Z.Slot(d, "Crypt") then
			-- In by the yard's opening, then to a spot beside the grave that is clear of the crypt in the middle
			-- (besideGrave). A player digs from SC.DigDistance away; so does it -
			-- and if the way round is not found at all, it is put by the grave rather than left treading at the steps
			-- (the first version stood there for good, its grown graves behind the crypt).
			local c = PC.Cemetery
			walk(bot, yard(bot, 0, -(c.Half + 3)), farmSpeed(bot), 4)
			local grave = local_(bot, g.pos.x, g.pos.z)
			local sx, sz = besideGrave(g)
			local stand = local_(bot, sx, sz)
			walk(bot, stand, farmSpeed(bot), 3)
			if here(bot) and flat(bot.root.Position - grave).Magnitude > SC.DigDistance - 3 then
				put(bot, CFrame.new(stand + Vector3.new(0, 2, 0)))
				task.wait(0.3)
			end
			if here(bot) then
				face(bot, local_(bot, g.pos.x, g.pos.z))
				bot.key:SetAttribute("DigDuration", SC.DigHold)
				bot.key:SetAttribute("DigStartedAt", workspace:GetServerTimeNow())
				bot.key:SetAttribute("DiggingGrave", true)
				pause(bot, SC.DigHold + 0.2)
				bot.key:SetAttribute("DiggingGrave", false)
				if here(bot) and openGrave(bot, g) then
					opened = true
					pause(bot, 1, 2.5)
				end
			end
		end
	end
	if not opened then
		bot.gravesAt = os.clock() + 30 -- (nothing came of it: something else first, not the same walk again)
	end
	if opened and here(bot) then
		local first = PC.Soil[1]
		walk(bot, local_(bot, first.X - first.W / 2 - 3, first.Z + rng:NextNumber(-6, 6)), farmSpeed(bot), 4)
		Z.PlaceBest(bot.key, d)
		Z.Render(bot.key, d)
		pause(bot, 1, 3)
	end
end
function Do.House(bot)
	local d = bot.d
	-- by its door (the house stands across the back corner, its door to the farm's middle)
	local box = PC.Rotated[1]
	local toMiddle = Vector3.new(-box.X, 0, -box.Z).Unit
	local door = local_(bot, box.X + toMiddle.X * (box.HalfZ + 5), box.Z + toMiddle.Z * (box.HalfZ + 5))
	if not walk(bot, door, farmSpeed(bot), 4) then
		return
	end
	face(bot, local_(bot, box.X, box.Z))
	if bot.wantsHouse then
		bot.wantsHouse = false
		HouseRules.Start(d)
	end
	pause(bot, C.Look_[1], C.Look_[2] + 3)
end
function Do.Bench(bot)
	local w = PC.Workbench
	-- (before its front, whichever way it is turned: it moved from the side fence to the house on 2026-11-29)
	local turn = math.rad(w.Yaw or 0)
	if not walk(bot, local_(bot, w.X - math.sin(turn) * 5, w.Z - math.cos(turn) * 5), farmSpeed(bot), 3) then
		return
	end
	face(bot, local_(bot, w.X, w.Z))
	pause(bot, C.Look_[1] + 2, C.Look_[2] + 6)
end
function Do.Idle(bot)
	if rng:NextNumber() < 0.5 and onFarm(bot) then
		walk(bot, local_(bot, rng:NextNumber(-16, 0), rng:NextNumber(-30, 20)), farmSpeed(bot), 3)
	end
	local untilAt = os.clock() + rng:NextNumber(C.Idle[1], C.Idle[2])
	while here(bot) and os.clock() < untilAt do
		task.wait(rng:NextNumber(0.6, 2.2))
		if here(bot) and rng:NextNumber() < 0.2 then
			bot.hum.Jump = true
		end
	end
end
-- The plaza: to a stall or a board and back. At the weapons stall the next gun is bought when the money is there
-- (for the game's own money; the stall sells nothing for Robux).
function Do.Plaza(bot)
	local d, key = bot.d, bot.key
	local names = {}
	for name in IC.Zones do
		table.insert(names, name)
	end
	table.sort(names)
	local name = pick(names)
	local zone = IC.Zones[name]
	local stand = Vector3.new(zone.Position.X, bot.root.Position.Y, zone.Position.Z)
	stand += Vector3.new(rng:NextNumber(-3, 3), 0, rng:NextNumber(-3, 3))
	if not walk(bot, stand, farmSpeed(bot), 5) then
		return goHome(bot)
	end
	face(bot, stand + flat(stand).Unit * 10) -- (a stand is behind its circle, away from the middle)
	if not pause(bot, C.Look_[1] + 2, C.Look_[2] + 6) then
		return
	end
	if name == "weapons" then
		local at = table.find(WC.Order, bot.gun) or 1
		local nextGun = WC.Order[at + 1]
		local price = nextGun and WC[nextGun] and WC[nextGun].Price or 0
		if nextGun and at + 1 <= 8 and price > 0 and d.coins >= price * 2 then
			d.coins -= price
			bot.gun = nextGun
			key:SetAttribute("EquippedWeapon", nextGun)
		end
	end
	goHome(bot)
end

-- The ruins ------------------------------------------------------------------------------------------------------------
local onRoad = 0
local function roadSpeed(bot)
	local d, key = bot.d, bot.key
	local speed = RoadRules.Speed(d)
	local c = Road.Carriers[key]
	if c then
		speed = RoadRules.CarrySpeed(speed, c.grave)
	end
	if workspace:GetServerTimeNow() < (key:GetAttribute("MutantSlowUntil") or 0) then
		local s = Road.ToRoad(bot.root.Position)
		speed *= RoadRules.HitSlow(d, Progression.Districts[Progression.Index(math.max(s, 1))].RecommendedSpeed)
	end
	return speed
end
-- The road monsters within `range` of it (bosses and giants aside).
local function threats(bot, range)
	local n = 0
	local at = bot.root.Position
	for _, a in M.Live do
		local part = a.road and not a.boss and not a.giant and a.model and a.model.PrimaryPart
		if part and (a.hp or 0) > 0 and (part.Position - at).Magnitude <= range then
			n += 1
		end
	end
	return n
end
-- What it shoots at: the nearest road monster in range it can see. A boss only in its own fight (bot.arena) -
-- and there what the boss has called in comes first while it is close. No faster than its gun fires: every call
-- earns the shots the gun makes in that time, and whole ones are fired.
local function shoot(bot)
	local gun = WC[bot.gun]
	local head = bot.model:FindFirstChild("Head")
	if not gun or not head then
		return
	end
	bot.shots = math.min((bot.shots or 0) + gun.FireRate * C.Road.Shoot.Every, 2)
	if bot.shots < 1 then
		return
	end
	local range = gun.Range * C.Road.Shoot.Range
	local mine = bot.arena and Road.BossCfg[bot.arena] and Road.BossCfg[bot.arena].Live
	local best, bestDist, boss, bossDist
	for _, a in M.Live do
		local part = a.road and not a.giant and a.model and a.model.PrimaryPart
		if part and (a.hp or 0) > 0 then
			local dist = (part.Position - head.Position).Magnitude
			if a.boss then
				if a == mine and a.mode == "fight" and dist <= range then
					boss, bossDist = a, dist
				end
			elseif dist <= range and (not bestDist or dist < bestDist) then
				best, bestDist = a, dist
			end
		end
	end
	if boss and not (best and bestDist <= C.Boss.Near) then
		best, bestDist = boss, bossDist
	end
	if not best then
		return
	end
	local target = best.model.PrimaryPart.Position
	if not Navigation.Visible(head.Position, target) then
		return
	end
	local key = bot.key
	key:SetAttribute("CombatAim", target)
	key:SetAttribute("CombatAimUntil", workspace:GetServerTimeNow() + (WC.PoseHold or 1))
	local shots = math.floor(bot.shots)
	bot.shots -= shots
	local ends, hits = {}, 0
	for n = 1, shots do
		if rng:NextNumber() < C.Road.Shoot.Hit then
			hits += 1
			table.insert(ends, target)
		else
			table.insert(ends, target + Vector3.new(rng:NextNumber(-4, 4), rng:NextNumber(0, 3), rng:NextNumber(-4, 4)))
		end
	end
	RS.Remotes.WeaponFX:FireAllClients(key.UserId, bot.gun, head.Position, ends, target, hits > 0, false)
	if hits > 0 then
		local each = gun.Damage * (gun.Pellets or 1)
		local full = best.maxHp or best.model:GetAttribute("MaxHealth") or best.hp
		if not best.boss then
			each = math.max(each, full / (C.Road.Shoot.Kill * gun.FireRate * C.Road.Shoot.Hit))
		end
		if best.boss then
			-- (BotConfig.Boss.Seconds of shooting takes a boss down, whatever the gun)
			each = math.max(each, (best.maxHp or best.hp) / ((bot.bossSeconds or 60) * gun.FireRate * C.Road.Shoot.Hit))
		end
		M.Damage(best, each * hits, key)
	end
end
local function spotFor(bot, tried)
	local list = {}
	for _, q in Road.Spots do
		if q.Model and q.Model.Parent and q.S and not q.Guard and not q.Main and not q.Arena and not q.Farm and not q.WorldPosition and not tried[q] then
			local L = Progression.Index(q.S)
			if L <= bot.reach and L >= math.max(1, bot.reach - 1) and math.abs(q.X) < RC.Width / 2 - 8 then
				table.insert(list, q)
			end
		end
	end
	if #list == 0 then
		return nil
	end
	local s = Road.ToRoad(bot.root.Position)
	table.sort(list, function(a, b)
		return math.abs(a.S - s) < math.abs(b.S - s)
	end)
	return list[rng:NextInteger(1, math.min(3, #list))]
end
-- Over a grave: the dig a player holds the prompt for. Returns true when it was not cut short.
local function dig(bot, seconds, over)
	local key = bot.key
	key:SetAttribute("DigDuration", seconds)
	key:SetAttribute("DigStartedAt", workspace:GetServerTimeNow())
	key:SetAttribute("DiggingGrave", true)
	local untilAt = os.clock() + seconds
	while here(bot) and not over() and not Actions.Blocked(key) and os.clock() < untilAt do
		task.wait(0.1)
	end
	key:SetAttribute("DiggingGrave", false)
	return here(bot) and not over() and not Actions.Blocked(key)
end
-- Melee (BotConfig.Melee). Whom it would hit just now: whoever hit it, if they are still near; or a player who comes
-- past it, by chance - one carrying a grave likelier than one with empty hands (2026-12-02; only carriers before). The game's own rule decides whether a blow may land at all (RoadGearService.CanHitPlayer:
-- both on the road, no newcomer under protection).
local function meleeTarget(bot)
	local key = bot.key
	local Gear = require(script.Parent.RoadGearService)
	local at = bot.root.Position
	local grudge = bot.grudge
	if grudge then
		local root = grudge.p.Parent and grudge.p.Character and grudge.p.Character:FindFirstChild("HumanoidRootPart")
		if os.clock() > grudge.untilAt or not root then
			bot.grudge = nil
		elseif (root.Position - at).Magnitude <= C.Melee.Chase and Gear.CanHitPlayer(key, grudge.p) then
			bot.grudge = nil
			return grudge.p
		end
	end
	if Road.Carriers[key] or os.clock() < (bot.meleeAt or 0) then
		return nil
	end
	for _, p in Players:GetPlayers() do
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - at).Magnitude <= C.Melee.Notice and Gear.CanHitPlayer(key, p) then
			bot.meleeAt = os.clock() + C.Melee.Again
			if rng:NextNumber() < (Road.Carriers[p] and C.Melee.Chance or C.Melee.Empty or 0) then
				return p
			end
		end
	end
	return nil
end
local function meleeAt(bot, target, over)
	local key, d = bot.key, bot.d
	local Gear = require(script.Parent.RoadGearService)
	local Shovels = require(S.Config.ShovelConfig)
	local cfg = Shovels[d.equippedShovel or ""] or Shovels[Shovels.Order[1]]
	bot.melee = true
	d.activeSlot = 1
	key:SetAttribute("ActiveSlot", 1)
	local swung = false
	local untilAt = os.clock() + C.Melee.Seconds
	while here(bot) and not over() and os.clock() < untilAt and not Actions.Blocked(key) do
		local root = target.Parent and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
		if not root or not Gear.CanHitPlayer(key, target) then
			break
		end
		if (root.Position - bot.root.Position).Magnitude <= cfg.Range - 1.5 then
			face(bot, root.Position)
			swung = Gear.Bat(key) ~= false
			task.wait(Shovels.Swing + 0.3)
			break
		end
		bot.hum.WalkSpeed = RoadRules.Speed(d)
		bot.hum:MoveTo(root.Position)
		task.wait(0.1)
	end
	-- the grave they dropped is whoever's gets to it first
	if swung and here(bot) and not over() and not Road.Carriers[key] and not Actions.Blocked(key) then
		for spot in pairs(Road.Drops) do
			local model = spot.Model
			if model and model.Parent and not spot.Farm and not spot.WorldPosition and (Road.SpotPosition(spot, 2) - bot.root.Position).Magnitude < 34 then
				local to = Road.SpotPosition(spot, 2)
				local by = os.clock() + 3
				while here(bot) and os.clock() < by and flat(to - bot.root.Position).Magnitude > 5 and not Actions.Blocked(key) do
					bot.hum.WalkSpeed = RoadRules.Speed(d)
					bot.hum:MoveTo(to)
					task.wait(0.1)
				end
				if here(bot) and flat(to - bot.root.Position).Magnitude <= 7 then
					bot.hum:MoveTo(bot.root.Position)
					face(bot, to)
					if dig(bot, C.Road.Dig, over) and spot.Model and spot.Model.Parent then
						Road.GuestTake(key, spot)
					end
				end
				break
			end
		end
	end
	d.activeSlot = 2
	if Road.Guests[key] then
		key:SetAttribute("ActiveSlot", 2)
	end
	bot.melee = nil
end
-- Round and round: it keeps moving in a ring `radius` studs out from `middle()` (a point that may move) while
-- `go()` says so - a stride along the ring every beat, so that what chases it stays behind it while it shoots (a
-- bot that stood by a grave or an arena's way in to fight was bitten down in seconds). `keep(to)` may pull a stride
-- back inside some bounds: it returns the point to go to and whether the ring was cut there (then it turns round).
local function circle(bot, middle, radius, go, keep)
	local turn = rng:NextNumber() < 0.5 and 1 or -1
	while here(bot) and go() do
		if not bot.melee and not Actions.Blocked(bot.key) then
			local m = middle()
			local off = flat(bot.root.Position - m)
			local angle = math.atan2(off.Z, off.X)
			local speed = roadSpeed(bot)
			angle += turn * math.clamp(speed * 0.4 / radius, 0.25, 1.1)
			local to = Vector3.new(m.X + math.cos(angle) * radius, bot.root.Position.Y, m.Z + math.sin(angle) * radius)
			if keep then
				local kept, cut = keep(to)
				to = kept
				if cut then
					turn = -turn
				end
			end
			bot.hum.WalkSpeed = speed
			bot.hum:MoveTo(to)
		end
		task.wait(0.3)
		if rng:NextNumber() < 0.04 then
			turn = -turn
		end
	end
end
-- (a stride kept on the road's floor)
local function onRoadFloor(to)
	local s, x = Road.ToRoad(to)
	local edge = RC.Width / 2 - 6
	if math.abs(x) > edge or s < 12 then
		return Road.At(math.max(s, 12), math.clamp(x, -edge, edge), 3).Position, true
	end
	return to, false
end
-- A trip to the ruins: to the gate, out on the road as a guest (it fights as it goes), `errand` there, home with
-- whatever it carries, and what it brought goes into the ground. `errand(trip)`: trip.run(s, x, near) runs along the
-- road, trip.over() says the trip is over (out of hearts, or the road was shut), trip.lane is its side of the road.
local function roadTrip(bot, errand)
	local d, key = bot.d, bot.key
	if Road.Closed or onRoad >= (C.Road.Max or 2) then
		return Do.Idle(bot)
	end
	onRoad += 1
	local trip = { lane = rng:NextNumber(-C.Road.Lane, C.Road.Lane) }
	local function over()
		return bot.fainted or Road.Closed
	end
	local function pace()
		return roadSpeed(bot)
	end
	trip.over, trip.pace = over, pace
	-- Along the road to (s, x): straight, going round the walls that lie across the way (RoadConfig.Walls).
	function trip.run(s, x, near)
		local s0, x0 = Road.ToRoad(bot.root.Position)
		local dir = s >= s0 and 1 or -1
		local walls = {}
		for _, w in RC.Walls do
			if w.S and (w.S - s0) * dir > 0 and (s - w.S) * dir > 0 then
				table.insert(walls, w)
			end
		end
		table.sort(walls, function(a, b)
			return (a.S - b.S) * dir < 0
		end)
		local points = {}
		for _, w in walls do
			local cross = x0 + (x - x0) * (w.S - s0) / (s - s0)
			if math.abs(cross - w.X) < w.W / 2 + 6 then
				local left, right = w.X - w.W / 2 - 8, w.X + w.W / 2 + 8
				local side = math.abs(cross - left) < math.abs(cross - right) and left or right
				if math.abs(side) > RC.Width / 2 - 6 then
					side = side == left and right or left
				end
				table.insert(points, { s = w.S - dir * (w.D / 2 + 10), x = side })
				table.insert(points, { s = w.S + dir * (w.D / 2 + 10), x = side })
			end
		end
		table.insert(points, { s = s, x = x })
		for i, q in points do
			local last = i == #points
			if not walk(bot, Road.At(q.s, q.x, 3).Position, pace, last and (near or 5) or nil, over, true, not last) then
				return false
			end
		end
		return true
	end
	local ok, err = pcall(function()
		-- to the gate in the island's wall
		if not walk(bot, Road.At(-14, rng:NextNumber(-8, 8), 3).Position, farmSpeed(bot), 8) then
			put(bot, Road.At(-14, 0, 5))
		end
		if not here(bot) or Road.Closed then
			return
		end
		bot.fainted = false
		Road.Hearts[key] = RoadRules.Hearts(d)
		key:SetAttribute("MaxHearts", Road.Hearts[key])
		key:SetAttribute("RoadHearts", Road.Hearts[key])
		key:SetAttribute("ActiveSlot", 2)
		Road.Guests[key] = true
		task.spawn(function()
			while here(bot) and Road.Guests[key] do
				task.wait(C.Road.Shoot.Every)
				if here(bot) and Road.Guests[key] and not key:GetAttribute("DiggingGrave") and not Actions.Blocked(key) and not bot.melee then
					pcall(shoot, bot)
					local ok, target = pcall(meleeTarget, bot)
					if ok and target and not bot.arena then
						task.spawn(function()
							local fine, err = pcall(meleeAt, bot, target, over)
							if not fine then
								bot.melee = nil
								warn("[Bots] melee:", bot.name, err)
							end
						end)
					end
				end
				if (Road.Hearts[key] or 99) <= math.max(1, RoadRules.Hearts(d) * C.Road.Hearts) and not Road.Carriers[key] then
					bot.scared = true
				end
			end
		end)
		errand(trip)
		-- home
		if here(bot) and not over() then
			trip.run(1, math.clamp(trip.lane, -20, 20), 6)
		end
		if here(bot) and not over() then
			local c = Road.Carriers[key] and Road.Release(key)
			if c and c.grave then
				local item = G.New(c.grave)
				item.monsterType, item.location, item.family, item.fromRoad = c.monsterType, c.location, c.family, true
				bot.bag = bot.bag or {}
				table.insert(bot.bag, item)
			end
		end
	end)
	onRoad -= 1
	Road.Guests[key] = nil
	bot.scared, bot.arena = nil, nil
	if Road.Carriers[key] then
		Road.Release(key)
	end
	Road.Hearts[key] = nil
	key:SetAttribute("ActiveSlot", 1)
	key:SetAttribute("DiggingGrave", false)
	if not ok then
		warn("[Bots] road:", bot.name, err)
	end
	if not here(bot) then
		return
	end
	if bot.fainted or Road.Closed then
		-- out of hearts (or the Blood Moon shut the road): at the gate, as a player is
		bot.fainted = false
		put(bot, Road.At(-10, rng:NextNumber(-6, 6), 5) * CFrame.Angles(0, math.pi, 0))
		pause(bot, 2, 4)
	end
	goHome(bot)
	-- what it brought goes into the ground
	while here(bot) and bot.bag and #bot.bag > 0 do
		local item = table.remove(bot.bag)
		local c = PC.Cemetery
		walk(bot, yard(bot, 0, -(c.Half + 3)), farmSpeed(bot), 4)
		walk(bot, yard(bot, rng:NextNumber(-6, 6), -(c.Half - 5)), farmSpeed(bot), 4)
		if not plant(bot, item) then
			break
		end
		pause(bot, 1, 2)
	end
end
-- For a grave by the road.
function Do.Road(bot)
	local key = bot.key
	return roadTrip(bot, function(trip)
		local tried = {}
		for attempt = 1, C.Road.Search do
			if not here(bot) or trip.over() or bot.scared or Road.Carriers[key] then
				break -- (carrying already: a grave it took off a player)
			end
			local spot = spotFor(bot, tried)
			if not spot then
				-- nothing lies there just now: a run down its location and back
				local district = Progression.Districts[bot.reach]
				trip.run(district.From + (district.To - district.From) * rng:NextNumber(0.2, 0.7), trip.lane)
				break
			end
			tried[spot] = true
			if trip.run(spot.S - 3, spot.X, 5) and spot.Model and spot.Model.Parent then
				-- whatever is on it first: it does not dig with monsters at its back (it shoots by itself as it
				-- moves; here it only keeps moving about the grave until they are dealt with, or C.Road.Clear is up)
				local clearBy = os.clock() + C.Road.Clear
				local grave = Road.At(spot.S, spot.X, 3).Position
				circle(bot, function()
					return grave
				end, 20, function()
					return not trip.over() and os.clock() < clearBy and threats(bot, 36) > 0
				end, onRoadFloor)
				if not here(bot) or trip.over() or Road.Carriers[key] then
					break
				end
				walk(bot, Road.At(spot.S - 3, spot.X, 3).Position, trip.pace, 4, trip.over, true)
				face(bot, Road.SpotPosition(spot, 2))
				if dig(bot, C.Road.Dig, trip.over) and Road.GuestTake(key, spot) then
					break
				end
			end
		end
	end)
end
-- For a boss (BotConfig.Boss).
local function bossFight(bot, trip, i)
	local key = bot.key
	local arena = Progression.Arenas[i]
	local cfg = Road.BossCfg[i]
	local function asleep()
		local a = cfg.Live
		return a ~= nil and M.Live[a.id] ~= nil and a.mode == "sleep" and not Road.Fights[i]
	end
	local os_, ox = Progression.OutsidePoint(i, 0, 14)
	if not trip.run(os_, ox, 8) then
		return
	end
	-- what has followed it down the road first (it shoots by itself; here it keeps moving by the way in)
	local clearBy = os.clock() + C.Boss.Clear
	local door = Road.At(os_, ox * 0.5, 3).Position
	circle(bot, function()
		return door
	end, 24, function()
		return not trip.over() and os.clock() < clearBy and threats(bot, 45) > 0
	end, onRoadFloor)
	if not here(bot) or trip.over() then
		return
	end
	if not walk(bot, Road.At(os_, ox, 3).Position, trip.pace, 8, trip.over, true) then
		return
	end
	-- (a boss is in its bed only while somebody is near: it appears as the bot comes up)
	local by = os.clock() + 5
	while here(bot) and not trip.over() and not asleep() and os.clock() < by do
		task.wait(0.3)
	end
	if not asleep() then
		return
	end
	-- in, to the edge of the round
	local centre = Road.At(arena.PocketS, arena.PocketX, 3).Position
	local from = flat(bot.root.Position - centre)
	local inside = centre + (from.Magnitude > 1 and from.Unit or Vector3.xAxis) * (Progression.PocketRadius - 28)
	walk(bot, inside, trip.pace, 8, trip.over)
	if not here(bot) or trip.over() or not asleep() or not Road.InsideArena(i, bot.root.Position) then
		return
	end
	for _, p in Players:GetPlayers() do
		local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if root and Road.InsideArena(i, root.Position) then
			return -- a player is in it: the boss is theirs
		end
	end
	-- the fight (what the target button over a sleeping boss does for a player)
	Road.StartFight(i, key)
	local fight = Road.Fights[i]
	if not fight or not fight.fighters[key] then
		return
	end
	local a = cfg.Live
	bot.arena = i
	bot.risings = C.Boss.Risings
	bot.bossSeconds = rng:NextNumber(C.Boss.Seconds[1], C.Boss.Seconds[2])
	local gun = WC[bot.gun]
	local orbit = math.clamp((gun and gun.Range or 30) * C.Road.Shoot.Range * C.Boss.Orbit, 13, 40)
	local untilAt = os.clock() + C.Boss.Limit
	-- round the boss, never out of the round
	circle(bot, function()
		local part = a.model and a.model.PrimaryPart
		return part and part.Position or centre
	end, orbit, function()
		return not trip.over() and Road.Fights[i] == fight and M.Live[a.id] ~= nil and os.clock() < untilAt
	end, function(to)
		local out = flat(to - centre)
		if out.Magnitude > Progression.PocketRadius - 14 then
			return Vector3.new(centre.X, to.Y, centre.Z) + out.Unit * (Progression.PocketRadius - 14), true
		end
		return to, false
	end)
	bot.arena = nil
	if not here(bot) or trip.over() then
		return
	end
	if M.Live[a.id] then
		-- it did not manage in time: the arena is shut, there is no walking out - it is back at the gate
		bot.fainted = true
		return
	end
	-- it won: the boss's own grave is its winners'
	pause(bot, 1, 2.5)
	for _, q in Road.Spots do
		if q.Main and q.Arena == i and q.Model and q.Model.Parent and here(bot) and not trip.over() then
			if walk(bot, Road.SpotPosition(q, 2) + Vector3.new(rng:NextNumber(-2, 2), 0, rng:NextNumber(-2, 2)), trip.pace, 7, trip.over) then
				face(bot, Road.SpotPosition(q, 2))
				if dig(bot, C.Road.Dig, trip.over) then
					Road.GuestTake(key, q, true)
				end
			end
			break
		end
	end
	if here(bot) and not trip.over() then
		walk(bot, Road.At(os_, ox, 3).Position, trip.pace, 8, trip.over)
	end
end
function Do.Boss(bot)
	local list = {}
	for i, cfg in Road.BossCfg do
		local a = cfg.Live
		local L = Progression.Location(i)
		-- (no boss stands there while nobody is near - cfg.Live is nil then: the arena is chosen by its place, and
		-- one whose boss is up and not asleep, or was beaten a moment ago, is left alone)
		local free = (a == nil or (M.Live[a.id] ~= nil and a.mode == "sleep")) and not Road.Fights[i] and not (cfg.DefeatedAt and os.clock() - cfg.DefeatedAt < RC.Boss.Respawn + 5)
		-- (a boss of the location before its own, or the one before that: where it is well over the asked speed)
		local top = math.max(1, bot.reach - 1)
		if free and L and L <= top and L >= math.max(1, top - 1) then
			local taken = false
			for _, p in Players:GetPlayers() do
				local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				if root and Road.InsideArena(i, root.Position) then
					taken = true
				end
			end
			if not taken then
				table.insert(list, i)
			end
		end
	end
	if #list == 0 then
		return Do.Road(bot)
	end
	local i = pick(list)
	bot.key:SetAttribute("BotBoss", i)
	roadTrip(bot, function(trip)
		bossFight(bot, trip, i)
	end)
	bot.key:SetAttribute("BotBoss", nil)
end

-- The loop of one bot ------------------------------------------------------------------------------------------------
local function choose(bot)
	local d = bot.d
	if bot.forced and Do[bot.forced] then
		local name = bot.forced
		bot.forced = nil
		return name
	end
	for _, g in d.graves do
		if G.Remaining(d, g) == 0 and g.pos and Z.Slot(d, "Crypt") and os.clock() >= (bot.gravesAt or 0) then
			return "Graves"
		end
	end
	if bot.wantsHouse then
		return "House"
	end
	local total = 0
	for _, w in C.Weights do
		total += w
	end
	local roll = rng:NextNumber() * total
	local names = {}
	for name in C.Weights do
		table.insert(names, name)
	end
	table.sort(names)
	for _, name in names do
		roll -= C.Weights[name]
		if roll <= 0 then
			return name
		end
	end
	return "Idle"
end
local function live(bot)
	local tries = 0
	while bot.alive and not dress(bot) do
		tries += 1
		task.wait(math.min(30, 2 * tries))
	end
	if not bot.alive then
		return
	end
	bot.key:SetAttribute("EquippedWeapon", bot.gun)
	bot.key:SetAttribute("EquippedShovel", bot.d.equippedShovel)
	bot.key:SetAttribute("ActiveSlot", 1)
	bot.key:SetAttribute("SpeedPoints", bot.d.speedPoints)
	task.spawn(function()
		while bot.alive do
			task.wait(0.1)
			if bot.alive and bot.root and bot.root.Parent then
				animate(bot)
			end
		end
	end)
	pause(bot, 1, 4)
	while bot.alive do
		if not bot.root.Parent or bot.root.Position.Y < -40 then
			-- fell off the world: back home, as a player is
			if bot.model then
				bot.model:Destroy()
			end
			if not dress(bot) then
				task.wait(5)
				continue
			end
		end
		local name = choose(bot)
		bot.doing = name
		bot.key:SetAttribute("BotDoing", name)
		local ok, err = pcall(Do[name], bot)
		if not ok then
			warn("[Bots]", bot.name, name, err)
			task.wait(2)
		end
		pause(bot, 0.5, 3)
	end
end

-- Coming and going -----------------------------------------------------------------------------------------------------
local function freePlot()
	for _, plot in P.Plots do
		if not plot.Owner then
			return plot
		end
	end
	return nil
end
function Bots.Add()
	local used = {}
	for _, b in Bots.List do
		used[b.name] = true
	end
	local names = {}
	for _, n in C.Names do
		if not used[n] then
			table.insert(names, n)
		end
	end
	local name = pick(names)
	local L = reach()
	local bot = { name = name, key = newKey(name), reach = L, alive = true, look = describe(), gun = C.Gun[L] or "Deagle" }
	bot.d = newProfile(L)
	local key, d = bot.key, bot.d
	local plot = P.Assign(key)
	if not plot then
		return nil
	end
	bot.plot = plot
	P.Guests[key] = d
	table.insert(Bots.List, bot)
	local card = Instance.new("Configuration")
	card.Name = tostring(key.UserId)
	card:SetAttribute("Id", key.UserId)
	card:SetAttribute("Name", name)
	card:SetAttribute("SpeedPoints", d.speedPoints)
	card:SetAttribute("IncomeRate", 0)
	card.Parent = roster
	bot.card = card
	House.Refresh(key, d)
	Fence.Join(key, d)
	Bank.Join(key, d)
	Z.PlaceBest(key, d)
	G.Render(key, d)
	Z.Render(key, d)
	task.spawn(live, bot)
	return bot
end
function Bots.Remove(bot)
	if not bot.alive then
		return
	end
	bot.alive = false
	local key, d = bot.key, bot.d
	local at = table.find(Bots.List, bot)
	if at then
		table.remove(Bots.List, at)
	end
	Road.Guests[key] = nil
	if Road.Carriers[key] then
		Road.Release(key)
	end
	Road.Hearts[key] = nil
	require(script.Parent.RoadGearService).NextBat[key] = nil
	Actions.States[key] = nil
	for _, z in d.zombies do
		Z.Remove(z.id)
	end
	House.Forget(key)
	Bank.Forget(key)
	if House.Timers[key] then
		local spot = House.Timers[key].Parent
		if spot then
			spot:Destroy()
		end
		House.Timers[key] = nil
	end
	Fence.Reset(bot.plot)
	P.Release(key)
	G.Models[key] = nil
	P.Guests[key] = nil
	if bot.model then
		bot.model:Destroy()
	end
	if bot.card then
		bot.card:Destroy()
	end
	key.Character = nil
	key.Parent = nil
end
-- The one nobody is looking at goes: the bot furthest from every player.
local function leaving()
	local best, bestDist
	for _, bot in Bots.List do
		local at = bot.root and bot.root.Parent and bot.root.Position or bot.plot.Base.Position
		local near = math.huge
		for _, p in Players:GetPlayers() do
			local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if root then
				near = math.min(near, (root.Position - at).Magnitude)
			end
		end
		if not best or near > bestDist then
			best, bestDist = bot, near
		end
	end
	return best
end
-- A player is about to be given a farm: there must be a free one.
function Bots.MakeRoom()
	if freePlot() then
		return
	end
	local bot = leaving()
	if bot then
		Bots.Remove(bot)
	end
end
function Bots.Init()
	folder = Instance.new("Folder")
	folder.Name = "Bots"
	folder.Parent = workspace
	-- who the bots are, for the players list (client PeopleList): a card a bot, with its name and its two numbers
	roster = Instance.new("Folder")
	roster.Name = "BotRoster"
	roster.Parent = RS
	-- For tests (the server's own storage, nothing a player can reach): Fire("room") - a bot leaves as if a player
	-- had come in; Fire("hold", n) - no more than n bots; Fire("do", name, what) - that bot does that next.
	local debug = Instance.new("BindableEvent")
	debug.Name = "BotDebug"
	debug.Parent = game:GetService("ServerStorage")
	debug.Event:Connect(function(what, a, b)
		if what == "room" then
			local bot = leaving()
			if bot then
				Bots.Remove(bot)
			end
		elseif what == "hold" then
			Bots.Hold = tonumber(a)
		elseif what == "meet" then
			-- a bot that is out on the road (one carrying a grave, with a == "carrying"; one with empty hands, with "empty") is put
			-- beside the first player
			local player = Players:GetPlayers()[1]
			local root = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			for _, bot in Bots.List do
				if root and here(bot) and Road.Guests[bot.key] and (a ~= "carrying" or Road.Carriers[bot.key]) and (a ~= "empty" or not Road.Carriers[bot.key]) then
					put(bot, root.CFrame * CFrame.new(5, 0, 0))
					-- (its grave's trip is counted from here: a jump down the road is no honest trip, and a grave
					-- knocked off a dishonest carrier is not dropped but taken away - RoadService.Drop)
					local c = Road.Carriers[bot.key]
					if c then
						c.from = Road.ToRoad(root.Position)
						c.taken = os.clock() - 30
					end
					-- (and stands there three seconds - its walk waits - so that a test can hit it)
					bot.melee = true
					task.delay(3, function()
						bot.melee = nil
					end)
					break
				end
			end
		elseif what == "melee" then
			-- the chance a bot goes for a passer-by with empty hands, and how soon it thinks of it again (for a test)
			C.Melee.Empty = tonumber(a) or C.Melee.Empty
			C.Melee.Again = tonumber(b) or C.Melee.Again
		elseif what == "do" then
			for _, bot in Bots.List do
				if a == "*" or bot.name == a then
					bot.forced = b
				end
			end
		end
	end)
	-- whoever hits a bot is remembered for a while: once up, it hits back (BotConfig.Melee)
	require(script.Parent.RoadGearService).OnGuestHit = function(key, attacker)
		for _, bot in Bots.List do
			if bot.key == key and typeof(attacker) == "Instance" then
				bot.grudge = { p = attacker, untilAt = os.clock() + 15 }
			end
		end
	end
	-- out of hearts in its boss fight: it gets up once (BotConfig.Boss.Risings), as a player with a rising does
	Road.OnGuestDown = function(key)
		for _, bot in Bots.List do
			if bot.key == key and bot.arena and (bot.risings or 0) > 0 and Road.Fights[bot.arena] then
				bot.risings -= 1
				return true
			end
		end
		return false
	end
	Road.OnGuestFaint = function(key)
		for _, bot in Bots.List do
			if bot.key == key then
				bot.fainted = true
			end
		end
	end
	Players.PlayerAdded:Connect(function()
		while #Bots.List > 0 and #Bots.List > #P.Plots - #Players:GetPlayers() do
			Bots.Remove(leaving())
		end
	end)
	task.spawn(function()
		local nextAt, waiting = 0, false
		while true do
			local want = math.min(#P.Plots - #Players:GetPlayers(), Bots.Hold or math.huge)
			while #Bots.List > math.max(0, want) do
				Bots.Remove(leaving())
			end
			if #Bots.List < want and freePlot() then
				-- the first ones are there when the server starts; a farm that falls free later (its player left)
				-- is taken after a while, as by somebody who has just come in
				if not waiting then
					waiting = true
					nextAt = os.clock() + (Bots.Started and rng:NextNumber(C.Arrive[1], C.Arrive[2]) or 0)
				end
				if os.clock() >= nextAt then
					waiting = false
					local ok, err = pcall(Bots.Add)
					if not ok then
						warn("[Bots] add:", err)
					end
				end
			else
				waiting = false
				if #Bots.List >= want then
					Bots.Started = true
				end
			end
			task.wait(Bots.Started and 2 or 0.3)
		end
	end)
	task.spawn(function()
		while task.wait(1) do
			for _, bot in table.clone(Bots.List) do
				if bot.alive then
					local ok, err = pcall(second, bot)
					if not ok then
						warn("[Bots] tick:", bot.name, err)
					end
				end
			end
		end
	end)
end
return Bots
