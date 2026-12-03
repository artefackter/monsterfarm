-- The admin panel (owner, 2026-11-28: "let us make an Admin Panel - I have put an admin kit into the project's folder -
-- so that one can test in the game"). The interface is the UIverse Admin kit's own panel: the server keeps it in
-- ServerStorage.AdminPanelKit and puts a copy into the PlayerGui of those who may use the admin commands only
-- (PetDebug.server). The kit's scripts and its command engine (HD Admin) are not in the game: this script brings the
-- panel to life and sends what is typed into its command bar to the game's own admin commands - the same line as
-- "/a ..." in the chat, checked by the server the same way.
--   the crown button or F2 opens it; a card puts its command into the bar; RUN (or Enter) sends it;
--   the Players page picks whom the command is for (a card then starts with "@nick").
-- The captions are the kit's own English ones; the cards carry the commands' own words.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local Tween = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")
local me = Players.LocalPlayer

local YELLOW, WHITE = Color3.fromRGB(255, 210, 60), Color3.new(1, 1, 1)
-- the kit's own pictures (its AdminCommands list)
local ICON = {
	run = "rbxassetid://87672752659319", guard = "rbxassetid://113382075625158", sword = "rbxassetid://90918398192880",
	blast = "rbxassetid://97200229516673", skull = "rbxassetid://73993101092286", paint = "rbxassetid://93304164759240",
	music = "rbxassetid://121579414075141", disco = "rbxassetid://121611490946414", server = "rbxassetid://133270677027094",
	bring = "rbxassetid://92557082405951", jump = "rbxassetid://120097338544730", jail = "rbxassetid://109813855335265",
	again = "rbxassetid://112638250227177", fly = "rbxassetid://91122938584674",
}
local CATEGORIES = {
	{ "All" }, { "Resources", Color3.fromRGB(20, 120, 30) }, { "Farm", Color3.fromRGB(170, 95, 0) },
	{ "Weapons", Color3.fromRGB(150, 10, 40) }, { "World", Color3.fromRGB(0, 110, 160) }, { "Road", Color3.fromRGB(90, 20, 150) },
	{ "Store", Color3.fromRGB(15, 55, 160) }, { "Tutorial", Color3.fromRGB(59, 130, 246) },
}
-- { the card's words, category, what goes into the command bar (PetDebug.server knows every one), picture }
local COMMANDS = {
	{ "coins", "Resources", "coins 1000000", ICON.server }, { "mutagen", "Resources", "mutagen 1000", ICON.paint },
	{ "speed", "Resources", "speed 100000", ICON.run }, { "health", "Resources", "health 100000", ICON.guard },
	{ "revives", "Resources", "revives 5", ICON.again }, { "bank", "Resources", "bank 500000", ICON.server },
	{ "traps", "Resources", "traps 10", ICON.jail }, { "hearts", "Resources", "hearts 10", ICON.guard },
	{ "farm", "Farm", "farm 8", ICON.bring }, { "house", "Farm", "house 7", ICON.jump }, { "fence", "Farm", "fence 3", ICON.jail },
	{ "treadmill", "Farm", "treadmill 7", ICON.run }, { "graves", "Farm", "graves Wooden,Stone,Marble,Golden,Lunar", ICON.skull },
	{ "bag", "Farm", "bag Stone,Marble", ICON.skull }, { "ripe", "Farm", "ripe", ICON.again },
	{ "give", "Farm", "give DeerMiner,RingMawKing", ICON.bring }, { "pet", "Farm", "pet DragonHead 5", ICON.fly },
	{ "dex", "Farm", "dex DeerFarmer,DeerPunk", ICON.server },
	{ "gun", "Weapons", "gun AK", ICON.sword }, { "gun pair", "Weapons", "gun AK pair", ICON.sword },
	{ "guns", "Weapons", "guns", ICON.sword }, { "guns all", "Weapons", "guns all", ICON.sword },
	{ "skins", "Weapons", "skins", ICON.paint }, { "melee", "Weapons", "melee Katana", ICON.sword },
	{ "kills", "Weapons", "kills 1 100", ICON.skull },
	{ "phase day", "World", "phase day", ICON.disco }, { "phase night", "World", "phase night", ICON.music },
	{ "bloodmoon", "World", "bloodmoon", ICON.blast }, { "raid", "World", "raid 3", ICON.blast },
	{ "giant", "World", "giant 100000", ICON.skull },
	-- giving the commands to another player (owner, 2026-11-29: "yes, add" a card for it): with a player picked on the
	-- Players page the bar reads "@nick admin"; with nobody picked, the nick or a user id is typed after the word.
	-- Only an owner's panel does anything with these (PetDebug.server); "admins" lists who has them.
	{ "admin", "World", "admin ", ICON.guard }, { "unadmin", "World", "unadmin ", ICON.jail }, { "admins", "World", "admins", ICON.server },
	-- (a test profile aged past the newcomer's hour: melee between people cannot be tried in a fresh one)
	{ "played", "World", "played 7200", ICON.again },
	-- a full reset of a player's progress (owner, 2026-11-29): with a player picked the bar reads "@nick reset"; the
	-- server answers with the line to send - the same with "yes" - and only that one resets
	{ "reset", "World", "reset", ICON.blast },
	-- hiding the panel and its answers (owner, 2026-11-29): "hide" - no button, no answers; "show" brings them back
	{ "hide", "World", "hide", ICON.guard }, { "show", "World", "show", ICON.guard },
	-- would my melee blow land on the player picked, and if not, why (2026-12-02)
	{ "pvp", "World", "pvp", ICON.guard },
	{ "boss", "Road", "boss 1", ICON.skull }, { "poke", "Road", "poke 1 0.31", ICON.blast }, { "hitboss", "Road", "hitboss 1", ICON.blast },
	{ "steal", "Road", "steal 1", ICON.bring }, { "carry", "Road", "carry Stone", ICON.bring }, { "grab", "Road", "grab", ICON.bring },
	{ "faint", "Road", "faint", ICON.again }, { "finish", "Road", "finish", ICON.sword }, { "hold", "Road", "hold 1 60", ICON.jail },
	{ "trapself", "Road", "trapself on", ICON.jail },
	{ "pass", "Store", "pass DoubleCoins", ICON.server }, { "pass off", "Store", "pass DoubleCoins off", ICON.server },
	{ "buy", "Store", "buy CoinsS", ICON.server }, { "buy pack", "Store", "buy StarterPack", ICON.server },
	{ "storetime", "Store", "storetime 48", ICON.again }, { "firstjoin", "Store", "firstjoin 0", ICON.again },
	{ "firstjoin reset", "Store", "firstjoin reset", ICON.again },
	{ "tutorial 0", "Tutorial", "tutorial 0", ICON.again }, { "tutorial 9", "Tutorial", "tutorial 9", ICON.again },
	{ "help", "Tutorial", "help", ICON.server },
}

local started = false
local function start(gui)
	if started then return end
	local button, panel, toasts = gui:FindFirstChild("AdminButton"), gui:FindFirstChild("Panel"), gui:FindFirstChild("Toasts")
	local main = panel and panel:FindFirstChild("Main")
	local page = main and main:FindFirstChild("CommandsPage")
	local people = main and main:FindFirstChild("PlayersPage")
	local bar = panel and panel:FindFirstChild("CommandBar")
	local input = bar and bar:FindFirstChild("Input")
	if not (button and page and people and input and toasts) then
		warn("[AdminPanel] the kit's interface is not as expected; the chat's /a commands still work")
		return
	end
	started = true
	local run = RS:WaitForChild("Remotes"):WaitForChild("AdminRun", 30)
	local reply = RS.Remotes:WaitForChild("AdminReply", 30)

	-- every kit button: a TextButton "HitTarget" over it and a UIScale "ButtonScale" to press it with
	local function press(frame, action)
		local hit, scale = frame:FindFirstChild("HitTarget"), frame:FindFirstChild("ButtonScale")
		if not hit then return end
		hit.MouseButton1Down:Connect(function() if scale then scale.Scale = 0.94 end end)
		local function up() if scale then scale.Scale = 1 end end
		hit.MouseButton1Up:Connect(up)
		hit.MouseLeave:Connect(up)
		hit.Activated:Connect(action)
	end
	local function caption(frame) return frame:FindFirstChild("Label") or frame:FindFirstChild("Text") end

	-- the panel fits the screen (it is drawn 1120 x 740)
	local fit = panel:FindFirstChild("FitScale")
	local function refit()
		local v = workspace.CurrentCamera.ViewportSize
		local k = math.min(1, v.X / 1180, v.Y / 800)
		if fit then fit.Scale = k end
		local t = toasts:FindFirstChild("FitScale")
		if t then t.Scale = math.clamp(k, 0.6, 1) end
	end
	refit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(refit)
	local studs = panel:FindFirstChild("BodyStuds")
	if studs then studs.Visible = false end -- (owner, 2026-11-28: no studs on the windows' backgrounds)

	gui.Enabled = true
	panel.Visible = false
	-- (2026-11-29, owner: "the admin button covers everything; put it at the top, after the daily reward": the kit's
	-- own crown tile is not shown any more - the game's top row has the button, UIController, and tells this panel
	-- to open or shut through the attribute Toggle. Ready says the panel is alive and the button may show.
	-- Hiding - "/a hide", the player's attribute AdminHidden: no button, the panel shut, no answers shown; F2 still
	-- opens the panel, and "/a show" in the chat brings everything back.)
	button.Visible = false
	local function toggle(open)
		if open == nil then open = not panel.Visible end
		panel.Visible = open
		if not open then input:ReleaseFocus() end
	end
	gui:GetAttributeChangedSignal("Toggle"):Connect(function() toggle() end)
	me:GetAttributeChangedSignal("AdminHidden"):Connect(function() if me:GetAttribute("AdminHidden") == true then toggle(false) end end)
	gui:SetAttribute("Ready", true)
	UIS.InputBegan:Connect(function(key, typing)
		if key.KeyCode == Enum.KeyCode.F2 and not typing then toggle() end
	end)
	local header = panel:FindFirstChild("Header")
	if header then
		local close = header:FindFirstChild("CloseButton")
		if close then press(close, function() toggle(false) end) end
		local badge = header:FindFirstChild("RoleBadge")
		local role = badge and badge:FindFirstChild("Role")
		if role then role.Text = gui:GetAttribute("Role") or "ADMIN" end
	end

	-- two pages: the commands and the players
	local tabs = {}
	local sidebar = panel:FindFirstChild("Sidebar")
	local function show(name)
		page.Visible = name == "Commands"
		people.Visible = name == "Players"
		for key, frame in tabs do
			local label = caption(frame)
			if label then label.TextColor3 = key == name and YELLOW or WHITE end
		end
	end
	for i, name in { "Commands", "Players" } do
		local frame = sidebar and sidebar:FindFirstChild(name)
		if frame then
			frame.Position = UDim2.new(0, 116, 0, 31 + (i - 1) * 68)
			tabs[name] = frame
			press(frame, function() show(name) end)
		end
	end
	for _, other in main:GetChildren() do
		if other:IsA("GuiObject") and other ~= page and other ~= people then other.Visible = false end
	end

	-- whom a command is for: yourself, or the player picked on the Players page
	local target = me
	local function line(usage)
		return (target ~= me and ("@" .. target.Name .. " ") or "") .. usage
	end

	-- the cards
	local grid, template = page:FindFirstChild("Grid"), page:FindFirstChild("CardTemplate")
	local search = page:FindFirstChild("SearchBox") and page.SearchBox:FindFirstChild("Input")
	local chips = page:FindFirstChild("Chips")
	local cards, category = {}, "All"
	local colour = {}
	for _, c in CATEGORIES do colour[c[1]] = c[2] end
	if grid and template then
		grid.AutomaticCanvasSize = Enum.AutomaticSize.Y
		grid.CanvasSize = UDim2.new()
		for order, c in COMMANDS do
			local holder = template:Clone()
			holder.Name = "Card_" .. c[1]
			holder.LayoutOrder = order
			holder.Visible = true
			local card = holder:FindFirstChild("Card")
			if card then
				local name, icon, tag, locked = card:FindFirstChild("CmdName"), card:FindFirstChild("Icon"), card:FindFirstChild("Tag"), card:FindFirstChild("Locked")
				if name then
					name.Text = c[1]
					name.Position = UDim2.new(0.5, 0, 0, 79) -- (the game's font stands lower than the kit's: clear of the tag)
				end
				if icon then icon.Image = c[4] end
				if locked then locked.Visible = false end
				if tag then
					tag.BackgroundColor3 = colour[c[2]] or tag.BackgroundColor3
					local text = caption(tag)
					if text then text.Text = c[2] end
				end
				press(card, function()
					input.Text = line(c[3])
					input:CaptureFocus()
					input.CursorPosition = #input.Text + 1
				end)
			end
			holder.Parent = grid
			table.insert(cards, { holder = holder, name = c[1]:lower(), usage = c[3]:lower(), category = c[2] })
		end
	end
	local function filter()
		local words = search and search.Text:lower() or ""
		for _, card in cards do
			card.holder.Visible = (category == "All" or card.category == category) and (words == "" or card.name:find(words, 1, true) ~= nil or card.usage:find(words, 1, true) ~= nil)
		end
	end
	if search then search:GetPropertyChangedSignal("Text"):Connect(filter) end
	if chips then
		local frames = {}
		for _, f in chips:GetChildren() do
			if f:IsA("Frame") then table.insert(frames, f) end
		end
		table.sort(frames, function(a, b) return a.Position.X.Offset < b.Position.X.Offset end)
		local labels = {}
		for i, f in frames do
			local c = CATEGORIES[i]
			f.Visible = c ~= nil
			if c then
				f.Name = c[1]
				local label = caption(f)
				if label then label.Text = c[1] labels[c[1]] = label end
				press(f, function()
					category = c[1]
					for key, l in labels do l.TextColor3 = key == category and YELLOW or WHITE end
					filter()
				end)
			end
		end
		if labels.All then labels.All.TextColor3 = YELLOW end
	end

	-- the command bar
	local busyUntil = 0
	local function send()
		local text = (input.Text:gsub("^%s+", ""):gsub("%s+$", ""))
		if text == "" or os.clock() < busyUntil or not run then return end
		busyUntil = os.clock() + 0.25
		run:FireServer(text)
	end
	input.ClearTextOnFocus = false
	input.PlaceholderText = "coins 1000000" -- (the kit's hint named its own engine's command)
	input.FocusLost:Connect(function(enter) if enter then send() end end)
	local runButton = panel:FindFirstChild("RunButton")
	if runButton then press(runButton, send) end

	-- the players
	local list, rowTemplate = people:FindFirstChild("List"), people:FindFirstChild("RowTemplate")
	local find = people:FindFirstChild("SearchBox") and people.SearchBox:FindFirstChild("Input")
	local rows = {}
	local function mark()
		for who, row in rows do
			local name = row:FindFirstChild("Row") and row.Row:FindFirstChild("PName")
			if name then name.TextColor3 = who == target and YELLOW or WHITE end
		end
	end
	local function listed()
		local words = find and find.Text:lower() or ""
		for who, row in rows do
			row.Visible = words == "" or who.Name:lower():find(words, 1, true) ~= nil or who.DisplayName:lower():find(words, 1, true) ~= nil
		end
	end
	local function addRow(who)
		if not (list and rowTemplate) or rows[who] then return end
		local holder = rowTemplate:Clone()
		holder.Name = "Row_" .. who.UserId
		holder.LayoutOrder = who == me and 0 or 1
		holder.Visible = true
		local row = holder:FindFirstChild("Row")
		if row then
			for _, c in row:GetChildren() do -- (the kit's own row buttons belong to its command engine)
				if c:IsA("Frame") and c:FindFirstChild("HitTarget") then c.Visible = false end
			end
			local avatar, name, user = row:FindFirstChild("Avatar"), row:FindFirstChild("PName"), row:FindFirstChild("PUser")
			if avatar then avatar.Image = "rbxthumb://type=AvatarHeadShot&id=" .. who.UserId .. "&w=150&h=150" end
			if name then name.Text = who.DisplayName end
			if user then user.Text = "@" .. who.Name end
			local pick = Instance.new("TextButton")
			pick.Name = "Pick"
			pick.Size = UDim2.fromScale(1, 1)
			pick.BackgroundTransparency = 1
			pick.Text = ""
			pick.ZIndex = 5
			pick.Parent = row
			pick.Activated:Connect(function()
				target = who
				mark()
				show("Commands")
			end)
		end
		holder.Parent = list
		rows[who] = holder
		mark()
		listed()
	end
	if list then
		list.AutomaticCanvasSize = Enum.AutomaticSize.Y
		list.CanvasSize = UDim2.new()
	end
	if find then find:GetPropertyChangedSignal("Text"):Connect(listed) end
	for _, who in Players:GetPlayers() do addRow(who) end
	Players.PlayerAdded:Connect(addRow)
	Players.PlayerRemoving:Connect(function(who)
		local row = rows[who]
		if row then row:Destroy() rows[who] = nil end
		if target == who then target = me mark() end
	end)

	-- the answer: a toast of the kit's (the chat shows the same line, as before)
	local toastTemplate = toasts:FindFirstChild("ToastTemplate")
	local function toast(text)
		if not toastTemplate then return end
		local ok = text:sub(1, #"✔") == "✔"
		local failed = text:sub(1, #"✖") == "✖"
		local body = text
		if ok then body = text:sub(#"✔" + 1) elseif failed then body = text:sub(#"✖" + 1) end
		body = body:gsub("^%s+", ""):gsub("→", "->") -- (the game's font has no arrow or tick glyphs)
		local holder = toastTemplate:Clone()
		holder.Name = "Toast"
		holder.Visible = true
		local card = holder:FindFirstChild("Toast")
		if card then
			local title, message, fill = card:FindFirstChild("Title"), card:FindFirstChild("Body"), card:FindFirstChild("TimerBar") and card.TimerBar:FindFirstChild("Fill")
			if title then title.Text = failed and "ERROR" or ok and "SUCCESS" or "INFO" end
			if message then message.Text = body end
			if failed then card.BackgroundColor3 = Color3.fromRGB(150, 10, 40) end
			local gone = false
			local function close()
				if gone then return end
				gone = true
				holder:Destroy()
			end
			local x = card:FindFirstChild("Close")
			if x then x.Activated:Connect(close) end
			local seconds = failed and 7 or 4.5
			if fill then Tween:Create(fill, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(0, 1) }):Play() end
			task.delay(seconds, close)
		end
		holder.Parent = toasts
	end
	if reply then reply.OnClientEvent:Connect(function(text) if type(text) == "string" and me:GetAttribute("AdminHidden") ~= true then toast(text) end end) end

	show("Commands")
	filter()
end

local playerGui = me:WaitForChild("PlayerGui")
local function seen(child)
	if child.Name == "AdminPanel" and child:IsA("ScreenGui") then task.defer(start, child) end
end
playerGui.ChildAdded:Connect(seen)
for _, child in playerGui:GetChildren() do seen(child) end
