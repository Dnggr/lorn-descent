-- The main menu: solo play, or multiplayer with whoever is here. Shown once, on arriving in a public server.
-- The player is held still behind it. Setting the player's attribute "Menu" to false closes it (tests do).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("MenuRemotes") -- the server has said what it is by now
if workspace:GetAttribute("Solo") then
	return -- arrived for solo play: straight in
end

local WHITE = Color3.new(1, 1, 1)
local function make(class: string, props, parent: Instance?)
	local instance = Instance.new(class)
	for key, value in props do
		(instance :: any)[key] = value
	end
	instance.Parent = parent
	return instance
end

local gui = make("ScreenGui", { Name = "MainMenu", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 20 })
local shade = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35 }, gui)
make("UIGradient", {
	Rotation = 90,
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 0.2) }),
}, shade)
make("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.42, 0), Size = UDim2.fromOffset(700, 60),
	BackgroundTransparency = 1, Text = "L O R N   D E S C E N T", TextColor3 = WHITE, Font = Enum.Font.RobotoMono, TextSize = 44,
}, gui)
local note = make("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.42, 8), Size = UDim2.fromOffset(700, 20),
	BackgroundTransparency = 1, Text = "there is no bottom", TextColor3 = WHITE, TextTransparency = 0.45,
	Font = Enum.Font.RobotoMono, TextSize = 14,
}, gui)

local function button(text: string, detail: string, order: number): (TextButton, TextLabel)
	local item = make("TextButton", {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.55, order * 62), Size = UDim2.fromOffset(320, 50),
		BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.4, Text = text, TextColor3 = WHITE,
		Font = Enum.Font.RobotoMono, TextSize = 18, AutoButtonColor = true, Modal = order == 0, -- frees the mouse
	}, gui)
	make("UIStroke", { Color = WHITE, Transparency = 0.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, item)
	local small = make("TextLabel", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, 14, 0.5, 0), Size = UDim2.fromOffset(260, 20),
		BackgroundTransparency = 1, Text = detail, TextColor3 = WHITE, TextTransparency = 0.5,
		Font = Enum.Font.RobotoMono, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
	}, item)
	return item, small
end
local soloButton = button("SOLO", "a descent of your own", 0)
local multiButton, here = button("MULTIPLAYER", "", 1)
-- A quiet third way in: the Mouth, the top of chapter I built the new way, for the owner to play and judge
local mouthButton = button("THE MOUTH", "new descent, a proof", 2)
mouthButton.TextSize = 14
mouthButton.BackgroundTransparency = 0.65

local function count()
	local others = #Players:GetPlayers() - 1
	here.Text = if others == 0 then "nobody else here yet" elseif others == 1 then "1 other here" else others .. " others here"
end
Players.PlayerAdded:Connect(count)
Players.PlayerRemoving:Connect(function()
	task.defer(count)
end)
count()

-- A third, quiet panel: the best descents, the player's own, and the logs they have found
local World = ReplicatedStorage:WaitForChild("World")
local Board = require(World:WaitForChild("Board"))
local Story = require(World:WaitForChild("Story"))
local board = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.55, 196), Size = UDim2.fromOffset(320, 0),
	AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
}, gui)
make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, board)
local function row(text: string, order: number, faint: number)
	return make("TextLabel", {
		Size = UDim2.new(1, 0, 0, 16), BackgroundTransparency = 1, Text = text, TextColor3 = WHITE, TextTransparency = faint,
		Font = Enum.Font.RobotoMono, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = order,
	}, board)
end
local logs = row("", 100, 0.5)
local function showLogs()
	local heard = player:GetAttribute("Logs")
	logs.Text = if type(heard) == "number" then Board.logs(heard, #Story) else ""
end
player:GetAttributeChangedSignal("Logs"):Connect(showLogs)
showLogs()
task.spawn(function()
	local ok, answer = pcall(function()
		return ReplicatedStorage:WaitForChild("RecordRemotes", 10):WaitForChild("GetBoard", 10):InvokeServer()
	end)
	if not ok or type(answer) ~= "table" or not board.Parent then
		return -- no board to be had: the menu does without
	end
	if #answer.lines > 0 then
		row("BEST DESCENTS", 1, 0.55)
		for at, line in answer.lines do
			row(line, 1 + at, 0.5)
		end
	end
	row(answer.mine, 50, 0.4)
end)

-- How the player runs and holds the hook (Movement/Controls): each click takes the next choice. MovementClient
-- applies it from the player's attributes, shows it in the key hints and keeps it in the save; R and H do the same.
local Controls = require(ReplicatedStorage:WaitForChild("Movement"):WaitForChild("Controls"))
local SAYS = {
	run = { always = "running: always · hold SHIFT to walk", toggle = "running: tap SHIFT to run or walk", hold = "running: hold SHIFT to run" },
	hook = { hold = "hook: hold to hang on", click = "hook: click, click again to let go" },
	press = { tap = "slide, let out rope: tap", hold = "slide, let out rope: hold" },
	hints = { dots = "holds in reach: dots", both = "holds in reach: dots and ring", off = "holds in reach: not shown" },
}
local function setting(attribute: string, kind: string, default: string, nextOf, order: number)
	local item = make("TextButton", {
		Name = attribute, Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5,
		TextColor3 = WHITE, Font = Enum.Font.RobotoMono, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = order, AutoButtonColor = true,
	}, board)
	make("UIPadding", { PaddingLeft = UDim.new(0, 8) }, item)
	local function show()
		item.Text = SAYS[kind][player:GetAttribute(attribute) or default] or ""
	end
	player:GetAttributeChangedSignal(attribute):Connect(show)
	show()
	item.Activated:Connect(function()
		player:SetAttribute(attribute, nextOf(player:GetAttribute(attribute) or default))
	end)
end
setting("RunMode", "run", Controls.DEFAULT_RUN, Controls.nextRun, -30)
setting("HookMode", "hook", Controls.DEFAULT_HOOK, Controls.nextHook, -29)
setting("PressMode", "press", Controls.DEFAULT_PRESS, Controls.nextPress, -28)
setting("HintMode", "hints", Controls.DEFAULT_HINTS, Controls.nextHints, -27)

-- Going straight to a friend who is deeper (World/Team): the server gives this player that friend's pad
local Team = require(World:WaitForChild("Team"))
local joinButtons = {}
local close
local closed = false
local function showFriends()
	if closed then
		return
	end
	for _, item in joinButtons do
		item:Destroy()
	end
	table.clear(joinButtons)
	local list = {}
	for _, other in Players:GetPlayers() do
		local pad = other:GetAttribute("Saved")
		if other ~= player and type(pad) == "number" then
			table.insert(list, { name = other.DisplayName, userId = other.UserId, pad = pad })
		end
	end
	for at, mate in Team.deeper(list, player:GetAttribute("Saved") or 0) do
		if at > 3 then
			break
		end
		local item = make("TextButton", {
			Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5,
			Text = `go to {mate.name} · pad {mate.pad}`, TextColor3 = WHITE, Font = Enum.Font.RobotoMono, TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = -10 + at, AutoButtonColor = true,
		}, board)
		make("UIPadding", { PaddingLeft = UDim.new(0, 8) }, item)
		item.Activated:Connect(function()
			item.Text = "going..."
			local ok, answer = pcall(function()
				return ReplicatedStorage:WaitForChild("ProgressRemotes"):WaitForChild("GoToMate"):InvokeServer(mate.userId, "menu")
			end)
			if ok and answer == "going" then
				close()
			else
				item.Text = "they cannot be reached just now"
			end
		end)
		table.insert(joinButtons, item)
	end
end
local function watchSaved(other: Player)
	other:GetAttributeChangedSignal("Saved"):Connect(showFriends)
end
Players.PlayerAdded:Connect(function(other)
	watchSaved(other)
	showFriends()
end)
Players.PlayerRemoving:Connect(function()
	task.defer(showFriends)
end)
for _, other in Players:GetPlayers() do
	watchSaved(other)
end
showFriends()

-- Held still while the menu is up
local open = true
local function hold(character: Model?)
	local root = character and character:WaitForChild("HumanoidRootPart", 10)
	if root and open then
		(root :: BasePart).Anchored = true
	end
end
player.CharacterAdded:Connect(hold)
task.spawn(hold, player.Character)

function close()
	if not open then
		return
	end
	open = false
	closed = true
	task.spawn(function() -- for the analytics: the server says whether this was solo
		ReplicatedStorage:WaitForChild("ProgressRemotes"):WaitForChild("MenuClosed"):FireServer()
	end)
	RunService:UnbindFromRenderStep("MenuMouse")
	gui:Destroy()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		(root :: BasePart).Anchored = false
	end
end

multiButton.Activated:Connect(close)
mouthButton.Activated:Connect(function()
	player:SetAttribute("Mouth", true) -- MovementClient takes the player there
	close()
end)
soloButton.Activated:Connect(function()
	note.Text = "finding a place of your own..."
	local ok, answer = pcall(remotes.Solo.InvokeServer, remotes.Solo)
	if not ok or answer == "failed" then
		note.Text = "no private descent could be had: try again, or play here"
	elseif answer == "here" then
		close()
	end -- "going": the menu stays until the player is moved
end)
player:GetAttributeChangedSignal("Menu"):Connect(function()
	if player:GetAttribute("Menu") == false then
		close()
	end
end)
-- First person locks the mouse to the middle of the screen every frame: hand it back while the menu is up
RunService:BindToRenderStep("MenuMouse", Enum.RenderPriority.Last.Value, function()
	UserInputService.MouseBehavior = Enum.MouseBehavior.Default
	UserInputService.MouseIconEnabled = true
end)
gui.Parent = player:WaitForChild("PlayerGui")
if player:GetAttribute("Menu") == false then
	close()
end
