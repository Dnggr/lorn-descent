-- Lookouts: use a viewing scope and the camera drifts through the place while the player rests.
-- The map builder stores the flight on the scope as P1, P2... (where) and T1, T2... (looking at).
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local World = ReplicatedStorage:WaitForChild("World")
local Chapters = require(World:WaitForChild("Chapters"))
local Flight = require(World:WaitForChild("Flight"))

local SECONDS_PER_LEG = 6.5
-- Share of the chapter's haze left during a flight. Only in the open air above the lid: in the gorge the haze is
-- what hides its caps, and they sit just where the haze has them (Build/Void), so there it is left as it is.
local THIN_AIR = 0.6
local HIDDEN = { "MovementHud", "Objective", "ChapterCard", "Panel", "PromptHint" }

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "Lookout"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 8
gui.Enabled = false
local bars = {}
for i = 0, 1 do
	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0, i)
	bar.Position = UDim2.fromScale(0, i)
	bar.BackgroundColor3 = Color3.new(0, 0, 0)
	bar.BorderSizePixel = 0
	bar.Parent = gui
	bars[i + 1] = bar
end
local function text(y: number, size: number, font: Enum.Font): TextLabel
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0, 1)
	label.Position = UDim2.new(0, 40, 1, y)
	label.Size = UDim2.new(0.8, 0, 0, size + 8)
	label.BackgroundTransparency = 1
	label.Font = font
	label.TextSize = size
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.ZIndex = 2
	label.Parent = gui
	return label
end
local title, line = text(-38, 26, Enum.Font.Michroma), text(-14, 15, Enum.Font.RobotoMono)
gui.Parent = playerGui

local flying = false
local function fly(scope: Instance)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if flying or not root or root.Anchored then
		return
	end
	flying = true
	local camera = workspace.CurrentCamera
	local back, backType = camera.CFrame, camera.CameraType
	local points, targets = {}, {}
	while scope:GetAttribute("P" .. #points + 1) do
		table.insert(targets, scope:GetAttribute("T" .. #points + 1))
		table.insert(points, scope:GetAttribute("P" .. #points + 1))
	end
	root.Anchored = true -- the movement controller rests while the body is held
	camera.CameraType = Enum.CameraType.Scriptable
	local shown = {}
	for _, name in HIDDEN do
		local other = playerGui:FindFirstChild(name)
		if other and other.Enabled then
			other.Enabled = false
			table.insert(shown, other)
		end
	end
	title.Text, line.Text = scope:GetAttribute("Title"), scope:GetAttribute("Line")
	for _, bar in bars do
		bar.Size = UDim2.fromScale(1, 0)
		TweenService:Create(bar, TweenInfo.new(1.2), { Size = UDim2.fromScale(1, 0.12) }):Play()
	end
	gui.Enabled = true
	-- The flight leaves the area that is loaded around the player
	for _, point in points do
		task.spawn(pcall, player.RequestStreamAroundAsync, player, point, 5)
	end

	local skipped = false
	local began = os.clock()
	local skip = UserInputService.InputBegan:Connect(function(input: InputObject)
		local kind = input.UserInputType
		if os.clock() - began > 0.8 and (kind == Enum.UserInputType.Keyboard or kind == Enum.UserInputType.MouseButton1
			or kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.Gamepad1) then
			skipped = true
		end
	end)
	local duration = (#points - 1) * SECONDS_PER_LEG
	local thin = if (scope :: BasePart).Position.Y > Chapters.lid then THIN_AIR else 1
	-- After the movement camera, which would otherwise add its own sway
	RunService:BindToRenderStep("Lookout", Enum.RenderPriority.Camera.Value + 5, function()
		local alpha = math.clamp((os.clock() - began) / duration, 0, 1)
		camera.CFrame = Flight.at(points, targets, alpha)
		camera.FieldOfView = 72
		Chapters.clarity = 1 + (thin - 1) * math.min((os.clock() - began) / 2, 1)
	end)
	while not skipped and os.clock() - began < duration + 1 and root.Parent do
		task.wait()
	end
	skip:Disconnect()
	RunService:UnbindFromRenderStep("Lookout")
	Chapters.clarity = 1
	gui.Enabled = false
	for _, other in shown do
		other.Enabled = true
	end
	camera.CameraType = backType
	camera.CFrame = back
	root.Anchored = false
	flying = false
end

ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
	if prompt.Name == "LookPrompt" then
		fly(prompt.Parent :: Instance)
	end
end)
