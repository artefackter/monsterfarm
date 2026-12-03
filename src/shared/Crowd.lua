-- Crowd: everybody who looks like a player - the players, and the bots that live on the farms nobody has taken
-- (BotService, 2026-11-29). A bot is not a Player: it is a character model in workspace.Bots, tagged "BotPlayer",
-- that carries on itself the attributes a Player carries (EquippedWeapon, Training, SpeedPoints, DiggingGrave ...).
-- The scripts that draw what other players are doing - the gun in the hands, the treadmill, the shovel, the numbers
-- over the head - go through the players by `:GetAttribute` and `.Character` only, so here a bot is wrapped in a
-- small table that answers those two the same way, and those scripts walk Crowd.All() instead of the players.
local Players = game:GetService("Players")
local Collection = game:GetService("CollectionService")
local TAG = "BotPlayer"
local Crowd = {}
local proxies, listeners = {}, {}

local function proxy(model)
	local q = proxies[model]
	if q then
		return q
	end
	q = setmetatable({ Bot = true, Character = model, Name = model.Name, DisplayName = model.Name, UserId = model:GetAttribute("BotId") or 0 }, {
		__index = function(_, key)
			if key == "Parent" then
				return model.Parent
			end
			return nil
		end,
	})
	function q:GetAttribute(key)
		return model:GetAttribute(key)
	end
	function q:GetAttributeChangedSignal(key)
		return model:GetAttributeChangedSignal(key)
	end
	function q:FindFirstChild()
		return nil
	end
	function q:IsA()
		return false
	end
	proxies[model] = q
	return q
end
-- A bot has gone (it left, or it is too far to be on this screen any more): what was kept for it is dropped, as
-- for a player who leaves.
Collection:GetInstanceRemovedSignal(TAG):Connect(function(model)
	local q = proxies[model]
	if not q then
		return
	end
	proxies[model] = nil
	for _, fn in listeners do
		task.spawn(fn, q)
	end
end)
function Crowd.OnRemoving(fn)
	table.insert(listeners, fn)
end
function Crowd.Bots()
	local list = {}
	for _, model in Collection:GetTagged(TAG) do
		if model.Parent then
			table.insert(list, proxy(model))
		end
	end
	return list
end
function Crowd.All()
	local list = Players:GetPlayers()
	for _, model in Collection:GetTagged(TAG) do
		if model.Parent then
			table.insert(list, proxy(model))
		end
	end
	return list
end
function Crowd.ByUserId(id)
	local player = Players:GetPlayerByUserId(id)
	if player or type(id) ~= "number" or id >= 0 then
		return player
	end
	for _, model in Collection:GetTagged(TAG) do
		if model.Parent and model:GetAttribute("BotId") == id then
			return proxy(model)
		end
	end
	return nil
end
function Crowd.FromCharacter(character)
	local player = Players:GetPlayerFromCharacter(character)
	if player or not character then
		return player
	end
	if proxies[character] then
		return proxies[character]
	end
	return Collection:HasTag(character, TAG) and proxy(character) or nil
end
return Crowd
