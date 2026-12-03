-- The players list, our own (owner, 2026-11-29, asked whether to replace Roblox's list so that the bots stand in it
-- beside the players: "yes, make our own"). Roblox's list (People / Speed / Income/s, fed by the leaderstats) shows
-- Player instances only, and a bot is not one: with five of them running about, the list named one person.
-- This one stands where that one stood - under the buttons in the top right corner - and looks as it did: a dark
-- see-through panel, a name and two numbers a row. Everybody is in it: the players (their SpeedPoints and
-- IncomeRate attributes, the same the numbers over their heads read) and the bots (ReplicatedStorage.BotRoster, kept
-- by BotService - a bot far away is not on this screen as a model, but it is in the server all the same), the
-- richest first, this player's own row in yellow. Tab hides and shows it, as it did Roblox's; on a phone it is
-- hidden, as Roblox's is until asked for.
-- No words of its own: the two columns are headed by the HUD's own speed and money pictures.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local UIS = game:GetService("UserInputService")
local Shared = RS:WaitForChild("Shared")
local L = require(Shared:WaitForChild("Locale"))
local U = require(Shared:WaitForChild("UIStyle"))
local Icons = require(Shared:WaitForChild("Icons"))
local p = Players.LocalPlayer

task.spawn(function()
	for _ = 1, 40 do
		if pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
		end) then
			break
		end
		task.wait(0.5)
	end
end)

local NAME, SPEED, INCOME, ROW, HEAD, PAD = 132, 62, 74, 22, 22, 6
local WIDTH = NAME + SPEED + INCOME + PAD * 2
local YELLOW, WHITE = Color3.fromRGB(255, 221, 71), Color3.new(1, 1, 1)

local gui = Instance.new("ScreenGui")
gui.Name = "PeopleList"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 0
gui.Parent = p:WaitForChild("PlayerGui")
local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(1, 0)
panel.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
panel.BackgroundTransparency = 0.45
panel.BorderSizePixel = 0
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 8)
local scale = Instance.new("UIScale", panel)

local function cell(parent, x, width, align)
	local t = U.Text(parent, "", UDim2.fromOffset(width, ROW - 4), UDim2.fromOffset(x, 2))
	t.TextXAlignment = align
	t.TextTruncate = Enum.TextTruncate.AtEnd
	t.UITextSizeConstraint.MaxTextSize = 15
	return t
end
local function picture(image, x, width)
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency = 1
	i.Image = image or ""
	i.ScaleType = Enum.ScaleType.Fit
	i.Size = UDim2.fromOffset(HEAD - 4, HEAD - 4)
	i.AnchorPoint = Vector2.new(1, 0)
	i.Position = UDim2.fromOffset(x + width, 2)
	i.Parent = panel
	return i
end
picture(Icons.hudSpeed, PAD + NAME, SPEED)
picture(Icons.coin, PAD + NAME + SPEED, INCOME)

local rows = {}
local function row(n)
	local r = rows[n]
	if not r then
		local f = Instance.new("Frame")
		f.BackgroundTransparency = 1
		f.Size = UDim2.fromOffset(WIDTH, ROW)
		f.Position = UDim2.fromOffset(0, HEAD + (n - 1) * ROW)
		f.Parent = panel
		r = {
			frame = f,
			name = cell(f, PAD, NAME - 4, Enum.TextXAlignment.Left),
			speed = cell(f, PAD + NAME, SPEED, Enum.TextXAlignment.Right),
			income = cell(f, PAD + NAME + SPEED, INCOME, Enum.TextXAlignment.Right),
		}
		rows[n] = r
	end
	return r
end
local function paint(label, text, color)
	if label.Text ~= text then
		label.Text = text
	end
	if label.TextColor3 ~= color then
		label.TextColor3 = color
	end
end

-- Under whatever the HUD has in the top right corner (its buttons), wherever that ends on this screen.
-- 2026-11-29 (owner: "move the players' top more to the right and up"): it stood a row lower and a hand to the left of
-- where it could - a button counted as soon as it was Visible itself, and the close crosses of shut windows, the
-- admin panel's buttons and the like are that inside frames that are not. Only what is really on the screen counts now
-- (drawn): the list hangs right under the top row, at the screen's edge unless the side tiles reach up beside it.
local function drawn(q)
	while q and q:IsA("GuiObject") do
		if not q.Visible then return false end
		q = q.Parent
	end
	return true
end
local function place()
	local view = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	scale.Scale = math.clamp(view.Y / 900, 0.75, 1.2)
	local bottom = 58
	local inset = game:GetService("GuiService"):GetGuiInset().Y
	for _, screen in p.PlayerGui:GetChildren() do
		if screen:IsA("ScreenGui") and screen ~= gui and screen.Enabled then
			local shift = screen.IgnoreGuiInset and 0 or inset
			for _, q in screen:GetDescendants() do
				if q:IsA("GuiButton") and q.AbsoluteSize.X >= 28 and q.AbsoluteSize.X <= 130 and q.AbsoluteSize.Y <= 130 and drawn(q) then
					local at, size = q.AbsolutePosition, q.AbsoluteSize
					if at.X > view.X * 0.7 and at.Y + shift < view.Y * 0.16 and at.Y + shift + size.Y > 0 then
						bottom = math.max(bottom, at.Y + shift + size.Y)
					end
				end
			end
		end
	end
	-- (and under the newcomer's boost banner while it is up: it hangs in the same corner - HelpController)
	local banner = p.PlayerGui:FindFirstChild("NewbieBoost", true)
	if banner and banner:IsA("GuiObject") and drawn(banner) then
		local screen = banner:FindFirstAncestorWhichIsA("ScreenGui")
		local shift = screen and not screen.IgnoreGuiInset and inset or 0
		local top = banner.AbsolutePosition.Y + shift
		if screen and screen.Enabled and top < view.Y * 0.4 and banner.AbsolutePosition.X + banner.AbsoluteSize.X > view.X - WIDTH * scale.Scale - 12 then
			bottom = math.max(bottom, top + banner.AbsoluteSize.Y)
		end
	end
	-- and to the left of whatever buttons hang down that edge beside it (on a small screen the HUD's side tiles
	-- begin right under the corner: the numbers lay under them)
	local top = bottom + 6
	local tall = panel.AbsoluteSize.Y
	local right = view.X - 6
	for _, screen in p.PlayerGui:GetChildren() do
		if screen:IsA("ScreenGui") and screen ~= gui and screen.Enabled then
			local shift = screen.IgnoreGuiInset and 0 or inset
			for _, q in screen:GetDescendants() do
				if q:IsA("GuiButton") and q.AbsoluteSize.X >= 28 and q.AbsoluteSize.X <= 130 and drawn(q) then
					local at, size = q.AbsolutePosition, q.AbsoluteSize
					-- (only what hangs down the edge itself: the right fifth of the screen)
					if at.X > view.X * 0.8 and at.Y + shift < top + tall and at.Y + shift + size.Y > top then
						right = math.min(right, at.X - 6)
					end
				end
			end
		end
	end
	panel.Position = UDim2.fromOffset(right, top)
end

local shown = not (UIS.TouchEnabled and not UIS.KeyboardEnabled)
panel.Visible = shown
UIS.InputBegan:Connect(function(input, processed)
	if processed or UIS:GetFocusedTextBox() then
		return
	end
	if input.KeyCode == Enum.KeyCode.Tab then
		shown = not shown
		panel.Visible = shown
	end
end)

local function refresh()
	local lang = L.lang()
	local list = {}
	for _, who in Players:GetPlayers() do
		table.insert(list, { name = who.DisplayName, speed = who:GetAttribute("SpeedPoints") or 0, income = who:GetAttribute("IncomeRate") or 0, me = who == p, id = who.UserId })
	end
	local roster = RS:FindFirstChild("BotRoster")
	for _, q in roster and roster:GetChildren() or {} do
		table.insert(list, { name = q:GetAttribute("Name") or q.Name, speed = q:GetAttribute("SpeedPoints") or 0, income = q:GetAttribute("IncomeRate") or 0, id = q:GetAttribute("Id") or 0 })
	end
	table.sort(list, function(a, b)
		if a.income ~= b.income then
			return a.income > b.income
		end
		return a.id < b.id
	end)
	for n, e in list do
		local r = row(n)
		local color = e.me and YELLOW or WHITE
		paint(r.name, e.name, color)
		paint(r.speed, L.compact(e.speed, lang), color)
		paint(r.income, L.compact(e.income, lang), color)
		r.frame.Visible = true
	end
	for n = #list + 1, #rows do
		rows[n].frame.Visible = false
	end
	panel.Size = UDim2.fromOffset(WIDTH, HEAD + #list * ROW + 4)
end

task.spawn(function()
	local tick = 0
	while true do
		if shown then
			local ok, err = pcall(refresh)
			if not ok then
				warn("[PeopleList]", err)
			end
			if tick % 3 == 0 then
				pcall(place)
			end
		end
		tick += 1
		task.wait(1)
	end
end)
