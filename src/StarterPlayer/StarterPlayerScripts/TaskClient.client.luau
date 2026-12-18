-- Each hall's task (the Chapter attribute on map parts holds the hall's number): things to switch on, the exit they open, the lift, and the remnants who explain it.
-- What is lit is the server's, one set for everyone here (World/Team): this asks, the server checks the player is at
-- the thing and sets "Lit6_2" and "Open6" on the workspace, and every client shows them. Doors move here, from those.
-- The lift is moved here too, for whoever stands on it: each player rides their own copy, opened by the shared state.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local World = ReplicatedStorage:WaitForChild("World")
local Chapters = require(World:WaitForChild("Chapters"))
local Halls = require(World:WaitForChild("Halls"))
local Panel = require(World:WaitForChild("Panel"))
local Tasks = require(World:WaitForChild("Tasks"))
local Timing = require(World:WaitForChild("Timing"))
local Board = require(World:WaitForChild("Board"))
local Story = require(World:WaitForChild("Story"))
local Team = require(World:WaitForChild("Team"))
local remotes = ReplicatedStorage:WaitForChild("ProgressRemotes")
local layer = workspace:WaitForChild("LayerOne")

local LIFT_SPEED = 14
local DOOR_SPEED = 9
local NOTICE = 45 -- how close a player has to be before a remnant looks up

local player = Players.LocalPlayer
local done: { [string]: boolean } = {}
local finished = nil -- the descent's summary from the server once the gate is reached (World/Timing.ending)
local longest = 0 -- the longest chain seen in this descent: the last may end after the gate told the server

-- Objective, top left
local gui = Instance.new("ScreenGui")
gui.Name = "Objective"
gui.ResetOnSpawn = false
gui.DisplayOrder = 3
local function line(y: number, size: number, transparency: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Position = UDim2.fromOffset(24, y)
	label.Size = UDim2.new(0.7, 0, 0, size + 4)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.RobotoMono
	label.TextSize = size
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextTransparency = transparency
	label.TextStrokeTransparency = 0.8
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = gui
	return label
end
local title, counter = line(20, 16, 0.1), line(42, 14, 0.35)
local mates = line(62, 13, 1) -- "Ash set a fuse · 2/3": what the others have done, for a while
gui.Parent = player:WaitForChild("PlayerGui")

local function rootPart(): BasePart?
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local shownHall = 0
local function showObjective(hall: number)
	shownHall = hall
	if Halls.grey and hall > 1 then -- nothing to switch on yet: only the name of the place
		title.Text = Halls[hall].name
		counter.Text = ""
		return
	end
	local spec = Tasks[hall]
	local count = Tasks.count(done, hall)
	title.Text = spec.title
	title.TextColor3 = Chapters[Halls[hall].chapter].colors.main:Lerp(Color3.new(1, 1, 1), 0.5)
	counter.Text = if count == spec.need then "done. go down." else `{spec.unit} {count} / {spec.need}`
end

-- Lights, wheels and prompts show whether a thing is on.
local function paint(model: Instance, on: boolean, index: number?)
	for _, part in model:GetDescendants() do
		if part.Name == "TaskLight" and (index == nil or part:GetAttribute("Index") == index) then
			part.Color = if on then part:GetAttribute("On") else Color3.fromRGB(255, 70, 50)
			local light = part:FindFirstChildOfClass("PointLight")
			if light then
				light.Color = part.Color
			end
		elseif part.Name == "TaskPrompt" then
			part.Enabled = not on
		end
	end
end

local function refreshItem(model: Instance)
	paint(model, done[Tasks.key(model:GetAttribute("Chapter"), model:GetAttribute("Index"))] == true)
end

local function refreshPanel(model: Instance)
	local chapter = model:GetAttribute("Chapter")
	for i = 1, Tasks[chapter].need do
		paint(model, done[Tasks.key(chapter, i)] == true, i)
	end
end

local function refreshAll()
	for _, model in CollectionService:GetTagged("TaskItem") do
		refreshItem(model)
	end
	for _, model in CollectionService:GetTagged("TaskPanel") do
		refreshPanel(model)
	end
	showObjective(math.max(shownHall, 1))
end

-- The server's set, as it stands: read whole once, then one attribute at a time
local function readLit()
	done = {}
	for name, value in workspace:GetAttributes() do
		local key = Team.keyOf(name)
		if key and value == true then
			done[key] = true
		end
	end
end
readLit()
workspace.AttributeChanged:Connect(function(name: string)
	local key = Team.keyOf(name)
	if key then
		done[key] = workspace:GetAttribute(name) == true or nil
		refreshAll()
	end
end)

CollectionService:GetInstanceAddedSignal("TaskItem"):Connect(refreshItem)
CollectionService:GetInstanceAddedSignal("TaskPanel"):Connect(refreshPanel)

-- Doors and the lift -----------------------------------------------------------------------------

local doors = {} -- part -> { home, open }
local function addDoor(part: BasePart)
	doors[part] = doors[part] or { home = part.CFrame, open = 0 }
end
for _, part in CollectionService:GetTagged("TaskDoor") do
	addDoor(part)
end
CollectionService:GetInstanceAddedSignal("TaskDoor"):Connect(addDoor)
CollectionService:GetInstanceRemovedSignal("TaskDoor"):Connect(function(part)
	doors[part] = nil
end)

local function moveDoors(dt: number)
	for part, door in doors do
		local goal = if workspace:GetAttribute("Open" .. part:GetAttribute("Chapter")) then 1 else 0
		if door.open ~= goal then
			local offset = part:GetAttribute("Offset")
			local step = DOOR_SPEED * dt / offset.Magnitude
			door.open = if goal == 1 then math.min(door.open + step, 1) else 0
			part.CFrame = door.home + offset * door.open
		end
	end
end

local lift = { model = nil :: Model?, home = CFrame.identity, down = 0, direction = 0, waiting = 0 }
local function moveLift(dt: number)
	local model = CollectionService:GetTagged("TaskLift")[1]
	if not model or not model.PrimaryPart then
		return
	end
	if lift.model ~= model then
		lift.model, lift.home, lift.down, lift.direction = model, model:GetPivot(), 0, 0
	end
	local drop = model:GetAttribute("Drop")
	local root = rootPart()
	if not root or not workspace:GetAttribute("Open" .. model:GetAttribute("Chapter")) then
		if lift.down > 0 then
			lift.down, lift.direction = 0, 0
			model:PivotTo(lift.home)
		end
		return
	end
	local floor = model.PrimaryPart
	local offset = floor.CFrame:PointToObjectSpace(root.Position)
	local aboard = math.abs(offset.X) < floor.Size.X / 2 and math.abs(offset.Z) < floor.Size.Z / 2 and offset.Y > 0 and offset.Y < 9
	if lift.direction == 0 then
		local atTop = lift.down == 0
		lift.waiting = if atTop and aboard then lift.waiting + dt else 0
		if lift.waiting > 1 then
			lift.direction, lift.waiting = 1, 0
			workspace:SetAttribute("LiftMoved", os.clock())
		elseif not atTop and not aboard and root.Position.Y > lift.home.Position.Y - 20 then
			lift.direction = -1 -- someone is waiting at the top
		end
	end
	if lift.direction ~= 0 then
		lift.down = math.clamp(lift.down + lift.direction * LIFT_SPEED * dt, 0, drop)
		model:PivotTo(lift.home - Vector3.yAxis * lift.down)
		if lift.down == 0 or lift.down == drop then
			lift.direction = 0
			workspace:SetAttribute("LiftMoved", os.clock())
		end
	end
end
RunService.PreSimulation:Connect(function(dt: number)
	moveDoors(dt)
	moveLift(dt)
end)

-- Prompts ----------------------------------------------------------------------------------------

-- Asks the server; what it answers (remotes.Lit, below) is what shows.
local function switchOn(model: Instance)
	local chapter, index = model:GetAttribute("Chapter"), model:GetAttribute("Index")
	if not done[Tasks.key(chapter, index)] then
		remotes.Task:FireServer(chapter, index)
	end
end

local function spin(chapter: number, index: number)
	for _, model in CollectionService:GetTagged("TaskItem") do
		if model:GetAttribute("Chapter") == chapter and model:GetAttribute("Index") == index then
			for _, part in model:GetDescendants() do
				if part.Name == "TaskSpin" then
					TweenService:Create(part, TweenInfo.new(2.4, Enum.EasingStyle.Quad), {
						CFrame = part.CFrame * CFrame.Angles(0, math.rad(170), 0),
					}):Play()
				end
			end
		end
	end
end

-- Someone switched a thing on: the one who did hears it in full, the others get a line and a softer sound.
local matesShown = 0
remotes:WaitForChild("Lit").OnClientEvent:Connect(function(who: number, name: string, chapter: number, index: number, count: number)
	if type(chapter) ~= "number" or not Tasks[chapter] or type(index) ~= "number" then
		return
	end
	done[Tasks.key(chapter, index)] = true -- the attribute may come a moment after
	refreshAll()
	spin(chapter, index)
	local finished = Tasks.complete(done, chapter)
	if who == player.UserId then
		workspace:SetAttribute("TaskPing", os.clock())
		showObjective(chapter)
		Panel.say(if finished then Tasks[chapter].done else Tasks[chapter].progress)
		return
	end
	workspace:SetAttribute("TerminalPing", os.clock())
	mates.Text = Team.litLine(tostring(name), chapter, count) .. (if finished then " · the way down is open" else "")
	mates.TextTransparency = 0.3
	matesShown += 1
	local mine = matesShown
	task.delay(7, function()
		if matesShown == mine then
			TweenService:Create(mates, TweenInfo.new(1.5), { TextTransparency = 1 }):Play()
		end
	end)
end)

local spoken = {} -- who -> lines heard
local function talk(who: string)
	local remnant = Tasks.Remnants[who]
	local lines = if Tasks.complete(done, remnant.hall) then remnant.after else remnant.before
	local key = who .. #lines .. tostring(lines == remnant.after)
	spoken[key] = (spoken[key] or 0) % #lines + 1
	workspace:SetAttribute("TerminalPing", os.clock())
	Panel.say(lines[spoken[key]], remnant.name)
end

ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
	local part = prompt.Parent :: BasePart
	local model = part.Parent :: Instance
	if prompt.Name == "TaskPrompt" then
		switchOn(model)
	elseif prompt.Name == "TalkPrompt" then
		talk(part:GetAttribute("Who"))
	elseif prompt.Name == "TaskPanelPrompt" then
		local chapter = model:GetAttribute("Chapter")
		local _, missing = Tasks.count(done, chapter)
		if not missing then
			Panel.say(Tasks[chapter].done)
			return
		end
		-- The route only goes down, so the board takes the player back up to what they missed
		Panel.say(Tasks[chapter].missing .. " Taking you back to it.")
		local spot = layer:WaitForChild("TaskSpots"):FindFirstChild(Tasks.key(chapter, missing))
		if spot then
			task.wait(1.6)
			workspace:SetAttribute("GoTo", nil)
			workspace:SetAttribute("GoTo", spot.Value)
		end
	end
end)

-- Every frame: the objective follows the chapter, and remnants look at the player ------------------

RunService.Heartbeat:Connect(function(dt: number)
	local root = rootPart()
	if not root then
		return
	end
	-- In the Mouth (Build/Proof) there is no task: the objective stands aside until the player is back on the map
	local away = Chapters.inProof(root.Position)
	gui.Enabled = not away
	local hall = Halls.at(layer, root.Position.Y)
	if hall ~= shownHall and not away then
		showObjective(hall)
	end
	for _, model in CollectionService:GetTagged("Remnant") do
		local head = model:FindFirstChild("Head") :: Model?
		if not head or not head.PrimaryPart or not model.PrimaryPart then
			continue
		end
		local at = head.PrimaryPart.Position
		local toPlayer = root.Position + Vector3.yAxis * 2 - at
		if toPlayer.Magnitude > NOTICE or toPlayer.Magnitude < 1 then
			continue
		end
		-- Turn as far as a neck goes
		local facing = model.PrimaryPart.CFrame
		local aim = facing:VectorToObjectSpace(toPlayer.Unit)
		local yaw = math.clamp(math.atan2(-aim.X, -aim.Z), -1.2, 1.2)
		local pitch = math.clamp(math.asin(aim.Y), -0.4, 0.4)
		local goal = CFrame.new(at) * facing.Rotation * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
		head:PivotTo(head:GetPivot():Lerp(goal, 1 - math.exp(-4 * dt)))
	end
end)

-- Walking through the gate ends the descent and starts a new one.
workspace:GetAttributeChangedSignal("NewDescent"):Connect(function()
	-- The whole descent as the server kept it; the longest chain may have ended after the gate told the server
	local ending = Tasks.ENDING
	if finished then
		local summary = table.clone(finished)
		summary.chain = math.max(summary.chain or 0, longest)
		ending ..= "\n" .. Timing.ending(summary)
	end
	local heard = player:GetAttribute("Logs")
	if type(heard) == "number" then
		ending ..= (if finished then " · " else "\n") .. Board.logs(heard, #Story)
	end
	spoken, finished, longest = {}, nil, 0
	task.delay(1, function() -- the server clears this player's lit things, and the halls go dark if nobody else has them
		readLit()
		refreshAll()
	end)
	Panel.say(ending)
end)

player:GetAttributeChangedSignal("LongestChain"):Connect(function()
	longest = math.max(longest, player:GetAttribute("LongestChain") or 0)
end)
remotes:WaitForChild("Timed").OnClientEvent:Connect(function(result)
	if type(result) == "table" and type(result.descent) == "table" then
		finished = result.descent
	end
end)

task.spawn(function()
	local ok, progress = pcall(function()
		return remotes:WaitForChild("GetProgress"):InvokeServer()
	end)
	if ok and progress and type(progress.finished) == "table" then
		finished = progress.finished -- rejoined at the gate
	end
	refreshAll()
end)
refreshAll()
