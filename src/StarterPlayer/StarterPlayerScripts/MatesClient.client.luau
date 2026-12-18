-- Finding each other (World/Markers, World/Team): a quiet marker over every other player who is far, hidden or off
-- the screen, their depth as a tick on the HUD's roof-to-gate line, a point marked for everyone (G, D-pad up or the
-- PING button), and at a terminal, an offer to go to whoever is deepest.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local World = ReplicatedStorage:WaitForChild("World")
local Markers = require(World:WaitForChild("Markers"))
local Readout = require(World:WaitForChild("Readout"))
local Team = require(World:WaitForChild("Team"))
local Panel = require(World:WaitForChild("Panel"))
local Soundscape = require(World:WaitForChild("Soundscape"))
local progressRemotes = ReplicatedStorage:WaitForChild("ProgressRemotes")
local pingRemote = ReplicatedStorage:WaitForChild("BodyRemotes"):WaitForChild("Ping")

local player = Players.LocalPlayer
local WHITE = Color3.new(1, 1, 1)
local WARM = Color3.fromRGB(255, 206, 128) -- the prompts' bar: something to look at
-- Pixels from each edge for a marker held there: room for its name at the sides, over the speed, bars and key
-- hints at the bottom, and on a touch screen clear of the buttons on the right (see the phone check in the README)
local INSET = { left = 92, right = 92, top = 36, bottom = 112 }
local TOUCH_INSET = { left = 92, right = 300, top = 36, bottom = 130 }
local UserInputService = game:GetService("UserInputService")
local LOOK_EVERY = 0.3 -- seconds between checks of whether something stands between

local sound = Soundscape.create()
local gui = Instance.new("ScreenGui")
gui.Name = "Mates"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 2
gui.Parent = player:WaitForChild("PlayerGui")

local function marker(color: Color3): (Frame, TextLabel, Frame)
	local frame = Instance.new("Frame")
	frame.AnchorPoint = Vector2.new(0.5, 1)
	frame.Size = UDim2.fromOffset(180, 22)
	frame.BackgroundTransparency = 1
	local dot = Instance.new("Frame")
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.new(0.5, 0, 1, 0)
	dot.Size = UDim2.fromOffset(5, 5)
	dot.Rotation = 45
	dot.BackgroundColor3 = color
	dot.BorderSizePixel = 0
	dot.Parent = frame
	local text = Instance.new("TextLabel")
	text.AnchorPoint = Vector2.new(0.5, 1)
	text.Position = UDim2.new(0.5, 0, 1, -6)
	text.Size = UDim2.new(1, 0, 0, 14)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.RobotoMono
	text.TextSize = 12
	text.TextColor3 = color
	-- A soft dark edge, so a name reads on the sunlit roof as well as in the dark
	text.TextStrokeColor3 = Color3.new(0, 0, 0)
	text.TextStrokeTransparency = 0.55
	text.Parent = frame
	frame.Parent = gui
	return frame, text, dot
end

-- Where a point sits on the screen now: the spot, whether held at the edge
local function onScreen(position: Vector3): (Vector2, boolean)
	local camera = workspace.CurrentCamera
	return Markers.place(camera.CFrame:PointToObjectSpace(position), camera.FieldOfView, camera.ViewportSize,
		if UserInputService.PreferredInput == Enum.PreferredInput.Touch then TOUCH_INSET else INSET)
end

-- The others --------------------------------------------------------------------------------------

local mates = {} -- player -> { frame, text, dot, tick, shown, blocked, lookIn, metres }

local function track(): Frame?
	local hud = player.PlayerGui:FindFirstChild("MovementHud")
	return hud and hud:FindFirstChild("DepthTrack") :: Frame?
end

local function add(other: Player)
	if other == player or mates[other] then
		return
	end
	local frame, text, dot = marker(WHITE)
	local tick = Instance.new("Frame")
	tick.AnchorPoint = Vector2.new(1, 0.5)
	tick.Size = UDim2.fromOffset(4, 1)
	tick.BackgroundColor3 = WHITE
	tick.BackgroundTransparency = 0.45
	tick.BorderSizePixel = 0
	mates[other] = {
		frame = frame, text = text, dot = dot, tick = tick, shown = 0, blocked = false, lookIn = 0, metres = -1,
		spot = { at = Vector2.zero, edge = false }, -- reused every frame
		filter = {}, -- what the look past ignores: this body and theirs, refilled in place
	}
end
local function remove(other: Player)
	local mate = mates[other]
	if mate then
		mate.frame:Destroy()
		mate.tick:Destroy()
		mates[other] = nil
	end
end
Players.PlayerAdded:Connect(add)
Players.PlayerRemoving:Connect(remove)
for _, other in Players:GetPlayers() do
	add(other)
end

-- In Studio there is one player: a model tagged "StandInMate" stands in for another, to look at the markers
if RunService:IsStudio() then
	local CollectionService = game:GetService("CollectionService")
	CollectionService:GetInstanceAddedSignal("StandInMate"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("StandInMate"):Connect(remove)
end

-- Where another player is: their body if it is here, else where the server last said
local function whereIs(other: any): Vector3?
	if other:IsA("Model") then -- a stand-in
		return other:GetPivot().Position
	end
	local root = other.Character and other.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		return root.Position
	end
	local at = other:GetAttribute("At")
	return if typeof(at) == "Vector3" then at else nil
end

local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Exclude
-- Lists the markers' frame reuses, so nothing is made per frame
local drawn, spots, placed = {}, {}, {}

RunService:BindToRenderStep("MatesMarkers", Enum.RenderPriority.Camera.Value + 2, function(dt: number)
	local camera = workspace.CurrentCamera
	local mine = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not mine then
		return
	end
	local line = track()
	table.clear(drawn)
	table.clear(spots)
	for other, mate in mates do
		local position = whereIs(other)
		if not position then
			mate.frame.Visible = false
			mate.tick.Parent = nil
			continue
		end
		local head = position + Vector3.yAxis * 2.5
		local studs = (head - mine.Position).Magnitude
		local spot, edge = onScreen(head)
		mate.lookIn -= dt
		if mate.lookIn <= 0 then
			mate.lookIn = LOOK_EVERY
			local from = camera.CFrame.Position
			local filter = mate.filter
			filter[1], filter[2] = player.Character, if other:IsA("Model") then other else other.Character
			rays.FilterDescendantsInstances = filter
			local hit = workspace:Raycast(from, head - from, rays)
			mate.blocked = hit ~= nil and (hit.Position - head).Magnitude > 3
		end
		mate.shown += (Markers.shown(studs, mate.blocked, edge) - mate.shown) * (1 - math.exp(-6 * dt))
		mate.frame.Visible = mate.shown > 0.02
		if mate.frame.Visible then
			table.insert(drawn, mate)
			mate.spot.at, mate.spot.edge = spot, edge
			table.insert(spots, mate.spot)
		end
		mate.text.TextTransparency = 1 - 0.65 * mate.shown
		mate.dot.BackgroundTransparency = 1 - 0.75 * mate.shown
		local metres = math.floor(studs * 0.28)
		if metres ~= mate.metres then
			mate.metres = metres
			mate.text.Text = Markers.label(if other:IsA("Model") then other.Name else other.DisplayName, studs)
		end
		-- Their depth, a short tick on the left of the roof-to-gate line
		if line then
			mate.tick.Parent = line
			mate.tick.Position = UDim2.new(0, -2, Readout.progress(position.Y), 0)
		end
	end
	-- Two held at the same edge would sit on one another
	for i, at in Markers.spread(spots, 18, 170, camera.ViewportSize.Y, placed) do
		drawn[i].frame.Position = UDim2.fromOffset(at.X, at.Y)
	end
end)

-- Pings --------------------------------------------------------------------------------------------

local pings = {}
local function showPing(who: number, target: Vector3)
	local from = Players:GetPlayerByUserId(who)
	local frame, text, dot = marker(WARM)
	dot.Size = UDim2.fromOffset(9, 9)
	local stroke = Instance.new("UIStroke")
	stroke.Color = WARM
	stroke.Parent = dot
	dot.BackgroundTransparency = 1
	text.Text = if from == player then "marked" else (if from then from.DisplayName else "someone")
	text.TextTransparency = 0.2
	local ping = { frame = frame, text = text, stroke = stroke, target = target, born = os.clock() }
	table.insert(pings, ping)
	sound.play("Link", 3, if from == player then 1.6 else 1.2) -- a soft tone, a little higher for one's own
end
pingRemote.OnClientEvent:Connect(function(who: number, target: Vector3)
	if type(who) == "number" and typeof(target) == "Vector3" then
		showPing(who, target)
	end
end)

RunService.RenderStepped:Connect(function()
	for i = #pings, 1, -1 do
		local ping = pings[i]
		local age = os.clock() - ping.born
		if age > Team.PING_SECONDS then
			ping.frame:Destroy()
			table.remove(pings, i)
			continue
		end
		local spot = onScreen(ping.target)
		ping.frame.Position = UDim2.fromOffset(spot.X, spot.Y)
		-- the last second, it fades
		local fade = math.clamp(age - (Team.PING_SECONDS - 1), 0, 1)
		ping.text.TextTransparency = 0.2 + 0.8 * fade
		ping.stroke.Transparency = fade
	end
end)

-- Mark the point looked at: what the view's middle rests on, within reach
local lastPing = 0
local function ping()
	local character = player.Character
	if not character or os.clock() - lastPing < 2 then
		return
	end
	local camera = workspace.CurrentCamera
	rays.FilterDescendantsInstances = { character }
	local hit = workspace:Raycast(camera.CFrame.Position, camera.CFrame.LookVector * (Team.PING_REACH - 50), rays)
	if hit then
		lastPing = os.clock()
		pingRemote:FireServer(hit.Position)
	end
end
task.spawn(function()
	local action = ReplicatedStorage:WaitForChild("PlayContext"):WaitForChild("Ping") :: InputAction
	action.Pressed:Connect(ping)
end)

-- Going to a friend from a terminal --------------------------------------------------------------

local joinPrompt = Instance.new("ProximityPrompt")
joinPrompt.Name = "JoinPrompt"
joinPrompt.KeyboardKeyCode = Enum.KeyCode.T
joinPrompt.GamepadKeyCode = Enum.KeyCode.ButtonY
joinPrompt.HoldDuration = 0.6
joinPrompt.MaxActivationDistance = 10
joinPrompt.RequiresLineOfSight = false
joinPrompt.Style = Enum.ProximityPromptStyle.Custom -- drawn by PromptClient
local joinTo: Player? = nil

-- Who a terminal would take this player to: the deepest player at a deeper pad
local function deepest(): Player?
	local list = {}
	for _, other in Players:GetPlayers() do
		local pad = other:GetAttribute("Saved")
		if other ~= player and type(pad) == "number" then
			table.insert(list, { name = other.DisplayName, userId = other.UserId, pad = pad })
		end
	end
	local first = Team.deeper(list, player:GetAttribute("Saved") or 0)[1]
	return if first then Players:GetPlayerByUserId(first.userId) else nil
end

local function offer(terminal: Instance?)
	joinTo = if terminal then deepest() else nil
	if not joinTo then
		joinPrompt.Parent = nil
		return
	end
	joinPrompt.ActionText = "go to " .. joinTo.DisplayName
	joinPrompt.ObjectText = "pad " .. tostring(joinTo:GetAttribute("Saved"))
	joinPrompt.Parent = terminal
end

ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt)
	if prompt.Name == "TerminalPrompt" then
		offer(prompt.Parent)
	end
end)
ProximityPromptService.PromptHidden:Connect(function(prompt: ProximityPrompt)
	if prompt.Name == "TerminalPrompt" and joinPrompt.Parent == prompt.Parent then
		joinPrompt.Parent = nil
	end
end)
joinPrompt.Triggered:Connect(function()
	local mate = joinTo
	if not mate then
		return
	end
	local ok, answer = pcall(function()
		return progressRemotes:WaitForChild("GoToMate"):InvokeServer(mate.UserId, "terminal")
	end)
	if not ok or answer ~= "going" then
		Panel.say(if answer == "wait" then "The line is busy. Try again in a moment." else "No answer from below.")
	end
end)
