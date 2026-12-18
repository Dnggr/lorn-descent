-- Blends the world's light with depth and shows a title card the first time each chapter and hall is reached.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local World = ReplicatedStorage:WaitForChild("World")
local Chapters = require(World:WaitForChild("Chapters"))
local Halls = require(World:WaitForChild("Halls"))
local layer = workspace:WaitForChild("LayerOne")

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "ChapterCard"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 5

local function text(y: number, size: number, font: Enum.Font): TextLabel
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, y)
	label.Size = UDim2.new(0.9, 0, 0, size + 10)
	label.BackgroundTransparency = 1
	label.Font = font
	label.TextSize = size
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextTransparency = 1
	label.Parent = gui
	return label
end
local number = text(0.27, 18, Enum.Font.RobotoMono)
local title = text(0.33, 46, Enum.Font.Michroma)
local line = text(0.4, 18, Enum.Font.RobotoMono)
gui.Parent = player:WaitForChild("PlayerGui")

local function fade(transparency: number, seconds: number)
	for _, label in { number, title, line } do
		TweenService:Create(label, TweenInfo.new(seconds), { TextTransparency = transparency }):Play()
	end
end

local card = 0
local function showCard(chapter, hall)
	card += 1
	local mine = card
	number.Text = if hall then "" else "CHAPTER " .. chapter.number
	title.Text = if hall then hall.name else chapter.name
	title.TextSize = if hall then 32 else 46
	line.Text = if hall then hall.line else chapter.line
	title.TextColor3 = chapter.colors.main:Lerp(Color3.new(1, 1, 1), 0.35)
	fade(0, 1.2)
	player:SetAttribute("Card", true) -- lessons keep quiet while it is up
	task.delay(5, function()
		if card == mine then
			fade(1, 1.5)
			task.wait(1.5)
			if card == mine then
				player:SetAttribute("Card", false)
			end
		end
	end)
end

local deepest, deepestHall = 0, 1
local smoothY: number? = nil
RunService.RenderStepped:Connect(function(dt: number)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local y = root.Position.Y
	smoothY = if smoothY then smoothY + (y - smoothY) * (1 - math.exp(-2.5 * dt)) else y
	Chapters.apply(smoothY, root.Position)
	if Chapters.inProof(root.Position) then
		return -- the Mouth is a proof away from the map: no chapter or hall to announce
	end

	-- Only count a chapter once the player is standing in it, not while falling past.
	local state = character:GetAttribute("MoveState")
	local index = Chapters.indexAt(y)
	if state ~= "Ground" and state ~= "Slide" then
		return
	end
	if index > deepest then
		deepest = index
		showCard(Chapters[index])
		return
	end
	-- A hall's name waits until the player steps out of the tight spaces and sees it
	local hall = Halls.at(layer, y)
	if hall > deepestHall and workspace:GetAttribute("Tight") == false then
		deepestHall = hall
		if Halls[hall].line then
			showCard(Chapters[Halls[hall].chapter], Halls[hall])
		end
	end
end)
