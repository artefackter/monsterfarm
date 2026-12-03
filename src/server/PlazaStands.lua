-- The plaza's stands, built of blocks (owner, 2026-11-28, with a picture of a block-built plaza: "I want to refactor
-- the centre fully, including the models of the stalls, the chest and the rest", and "replace the little zombies
-- behind the counters with stylised R15 avatars"). They were painted models (WorldV3: V3_StallWeapons, V3_QuestBoard,
-- V3_RewardChest ...) with a zombie for a shopkeeper.
--
-- Build(key, model, at) fills `model` with the stand of the zone `key`; `at` stands on the paving at the stand's
-- middle and looks at the plaza's middle, so -Z is the stand's front. InterfaceService still owns everything that
-- matters to play: the zone itself, the name over the stand, what you bump into (the counter, a board's block), the
-- words on the information board. Sizes here agree with those: a stall is 11 x 7 with its counter 3 studs to the
-- front, the quest board 8 x 6 at a height of 5, the information board half as big again.
local Players = game:GetService("Players")
local S = game.ReplicatedStorage.Shared
local P = require(script.Parent.PlotService)

local Stands = {}

local WOOD, WOOD_DARK, CREAM, PURPLE, GOLD = "8A5A36", "6B4428", "F1E3C4", "7B3FB5", "F2B01E"
-- a stall's stripes, its keeper's shirt, and the picture on its sign
local STALL = {
	weapons = { stripe = "2FB7C8", icon = "modal_weapon_AK" },
	traps = { stripe = "4FB04A", icon = "modal_shovel_Chainsaw" },
	pumpkins = { stripe = "F2C230", icon = "pets" },
	weaponSkins = { stripe = "D8409A", icon = "modal_skinCase" },
}

local function builder(m, at)
	return function(name, size, x, y, z, color, rx, ry, rz, material, shape)
		local cf = at * CFrame.new(x, y, z)
		if rx or ry or rz then cf *= CFrame.Angles(math.rad(rx or 0), math.rad(ry or 0), math.rad(rz or 0)) end
		local q = P.Part(m, name, size, cf, Color3.fromHex(color), shape)
		q.Material = material or Enum.Material.SmoothPlastic
		q.CanCollide, q.CanTouch, q.CanQuery = false, false, false
		return q
	end
end
local function lantern(block, x, y, z)
	local glow = block("Lantern", Vector3.new(0.7, 0.9, 0.7), x, y, z, "FFD36B", nil, nil, nil, Enum.Material.Neon)
	glow.CastShadow = false
	require(S.WorldArt).NightGlow(glow)
	block("LanternCap", Vector3.new(0.95, 0.2, 0.95), x, y + 0.55, z, WOOD_DARK)
end

local function stall(m, at, look)
	local block = builder(m, at)
	block("Floor", Vector3.new(11.4, 0.4, 7.4), 0, 0.2, 0, WOOD)
	block("BackWall", Vector3.new(10.4, 7.6, 0.5), 0, 4.2, 3.2, CREAM)
	for _, e in { -1, 1 } do
		block("SideWall", Vector3.new(0.5, 2.8, 6), e * 5.2, 1.8, 0.2, WOOD)
		block("Post", Vector3.new(0.8, 8.4, 0.8), e * 5.1, 4.2, -3.1, WOOD_DARK)
		block("Post", Vector3.new(0.8, 8.4, 0.8), e * 5.1, 4.2, 3.1, WOOD_DARK)
		lantern(block, e * 5.1, 6.4, -3.85)
	end
	block("Counter", Vector3.new(10.2, 3, 1), 0, 1.5, -3, WOOD)
	block("CounterTop", Vector3.new(10.8, 0.35, 1.7), 0, 3.15, -3, CREAM)
	-- the striped roof: a slope to the front and one to the back
	for i = 1, 5 do
		local color = i % 2 == 1 and look.stripe or CREAM
		local x = -4.6 + (i - 1) * 2.3
		block("RoofStripe", Vector3.new(2.3, 0.4, 4.9), x, 9.75, -2.05, color, 26)
		block("RoofStripe", Vector3.new(2.3, 0.4, 4.9), x, 9.75, 2.05, color, -26)
	end
	block("RoofRidge", Vector3.new(11.9, 0.55, 0.7), 0, 10.85, 0, PURPLE)
	-- the sign on the counter's front, its picture on it (over the counter it hid the keeper)
	block("SignFrame", Vector3.new(4.6, 2.5, 0.3), 0, 1.55, -3.62, PURPLE)
	local face = block("Sign", Vector3.new(4, 1.9, 0.32), 0, 1.55, -3.66, CREAM)
	local image = require(S.Icons)[look.icon]
	if image then
		local g = Instance.new("SurfaceGui")
		g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 40, 1
		local picture = Instance.new("ImageLabel")
		picture.BackgroundTransparency, picture.ScaleType, picture.Image = 1, Enum.ScaleType.Fit, image
		picture.Size, picture.Position = UDim2.fromScale(0.9, 0.9), UDim2.fromScale(0.05, 0.05)
		picture.Parent = g
		g.Parent = face
	end
	-- a crate and a box beside it
	block("Crate", Vector3.new(2.2, 2.2, 2.2), 6.9, 1.1, -1.4, WOOD)
	block("CrateLid", Vector3.new(2.4, 0.3, 2.4), 6.9, 2.3, -1.4, WOOD_DARK)
	block("Box", Vector3.new(1.5, 1.5, 1.5), 6.6, 0.75, 0.9, look.stripe, 0, 18, 0)
end

local function board(m, at, factor, panels)
	local block = builder(m, at)
	local w, h, mid = 8 * factor, 6 * factor, 5 * factor
	for _, e in { -1, 1 } do
		block("Post", Vector3.new(0.8, mid + h / 2 + 0.6, 0.8), e * (w / 2 + 0.4), (mid + h / 2 + 0.6) / 2, 0, WOOD_DARK)
		block("PostCap", Vector3.new(1.1, 0.5, 1.1), e * (w / 2 + 0.4), mid + h / 2 + 0.85, 0, PURPLE)
		lantern(block, e * (w / 2 + 0.4), mid - 0.4, -0.8)
	end
	block("Board", Vector3.new(w, h, 0.6), 0, mid, 0, WOOD)
	block("BoardTop", Vector3.new(w + 1.6, 0.6, 1.1), 0, mid + h / 2 + 0.3, 0, PURPLE)
	for i = 1, panels do
		local x = panels == 1 and 0 or -w / 2 + (i - 0.5) * (w / panels)
		block("Panel", Vector3.new(w / panels - 0.6, h - 1.2, 0.12), x, mid, -0.36, CREAM)
	end
end

local function chest(m, at)
	local block = builder(m, at)
	block("Plinth", Vector3.new(6.4, 0.5, 4.8), 0, 0.25, 0, PURPLE)
	block("ChestBase", Vector3.new(5, 2.4, 3.4), 0, 1.7, 0, "2FB7C8")
	block("ChestLid", Vector3.new(5, 1.3, 3.4), 0, 3.75, 0, "259AA8")
	block("ChestRim", Vector3.new(5.3, 0.35, 3.7), 0, 2.98, 0, GOLD)
	for _, e in { -1, 1 } do
		block("ChestBand", Vector3.new(0.5, 3.8, 3.6), e * 1.6, 2.5, 0, GOLD)
	end
	block("ChestLock", Vector3.new(0.9, 1.1, 0.3), 0, 2.7, -1.85, GOLD)
end

local function gift(m, at)
	local block = builder(m, at)
	block("Plinth", Vector3.new(5, 0.5, 5), 0, 0.25, 0, PURPLE)
	block("GiftBox", Vector3.new(3.6, 3.2, 3.6), 0, 2.1, 0, "F06AA8")
	block("Ribbon", Vector3.new(3.72, 3.3, 0.8), 0, 2.1, 0, "F2C230")
	block("Ribbon", Vector3.new(0.8, 3.3, 3.72), 0, 2.1, 0, "F2C230")
	block("Bow", Vector3.new(1.4, 0.8, 0.8), -0.7, 4.1, 0, "F2C230", 0, 0, 25)
	block("Bow", Vector3.new(1.4, 0.8, 0.8), 0.7, 4.1, 0, "F2C230", 0, 0, -25)
end

function Stands.Build(key, m, at)
	if STALL[key] then
		stall(m, at, STALL[key])
	elseif key == "quests" then
		board(m, at, 1, 3)
	elseif key == "info" then
		board(m, at, 1.5, 1)
	elseif key == "rewards" then
		chest(m, at)
	else
		gift(m, at)
	end
end

-- A stall's keeper: a plain block-bodied R15 figure in the stall's colour under a purple cap, standing still behind
-- the counter. Made by the engine from a description with nothing in it but colours - no catalogue items. It
-- arrives a moment after the stall (the call waits on the engine); without it the stall simply has no keeper.
function Stands.Vendor(m, cf, key)
	local look = STALL[key]
	if not look then return end
	task.spawn(function()
		local ok, rig = pcall(function()
			local d = Instance.new("HumanoidDescription")
			local skin, shirt, legs = Color3.fromHex("F2C9A0"), Color3.fromHex(look.stripe), Color3.fromHex("3A2A4A")
			d.HeadColor, d.LeftArmColor, d.RightArmColor = skin, skin, skin
			d.TorsoColor, d.LeftLegColor, d.RightLegColor = shirt, legs, legs
			return Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15)
		end)
		if not ok or not rig or not m.Parent then
			if not ok then warn("PlazaStands: no keeper for " .. key .. ": " .. tostring(rig)) end
			return
		end
		rig.Name = "Vendor"
		local humanoid = rig:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		end
		for _, d in rig:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
			elseif d:IsA("LuaSourceContainer") then
				d:Destroy()
			end
		end
		rig.Parent = m
		local box, size = rig:GetBoundingBox()
		rig:PivotTo(cf * CFrame.new(0, size.Y / 2, 0) * (box:Inverse() * rig:GetPivot()))
		local head = rig:FindFirstChild("Head")
		if head then
			local top = head.CFrame * CFrame.new(0, head.Size.Y / 2, 0)
			local function piece(name, size, cf2)
				local q = P.Part(rig, name, size, cf2, Color3.fromHex(PURPLE))
				q.Material = Enum.Material.SmoothPlastic
				q.CanCollide, q.CanTouch, q.CanQuery = false, false, false
			end
			piece("Cap", Vector3.new(1.35, 0.55, 1.35), top * CFrame.new(0, 0.2, 0))
			piece("CapPeak", Vector3.new(1.35, 0.15, 0.7), top * CFrame.new(0, 0, -0.9))
		end
	end)
end

return Stands
