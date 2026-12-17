-- Shows a terminal's log, typed out, while the player keeps moving.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Story = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("Story"))
local heard = ReplicatedStorage:WaitForChild("ProgressRemotes"):WaitForChild("Heard")

local gui = Instance.new("ScreenGui")
gui.Name = "TerminalLog"
gui.ResetOnSpawn = false
gui.DisplayOrder = 4
gui.Enabled = false
local panel = Instance.new("TextLabel")
panel.AnchorPoint = Vector2.new(0.5, 1)
panel.Position = UDim2.new(0.5, 0, 1, -110)
panel.Size = UDim2.new(0.9, 0, 0, 0)
panel.AutomaticSize = Enum.AutomaticSize.Y
panel.BackgroundColor3 = Color3.new(0, 0, 0)
panel.BackgroundTransparency = 0.35
panel.BorderSizePixel = 0
panel.Font = Enum.Font.RobotoMono
panel.TextSize = 18
panel.TextColor3 = Color3.fromRGB(255, 232, 196)
panel.TextWrapped = true
panel.TextXAlignment = Enum.TextXAlignment.Left
panel.Parent = gui
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(640, math.huge)
limit.Parent = panel
local padding = Instance.new("UIPadding")
for _, side in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do
	padding[side] = UDim.new(0, 16)
end
padding.Parent = panel
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local showing = 0
ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
	if prompt.Name ~= "TerminalPrompt" then
		return
	end
	local index = prompt.Parent:GetAttribute("Index")
	local text = Story[index]
	if not text then
		return
	end
	showing += 1
	local mine = showing
	heard:FireServer(index)
	workspace:SetAttribute("TerminalPing", os.clock()) -- heard by the soundscape
	panel.Text = text
	panel.MaxVisibleGraphemes = 0
	gui.Enabled = true
	for i = 1, utf8.len(text) do
		if showing ~= mine then
			return
		end
		panel.MaxVisibleGraphemes = i
		task.wait(0.025)
	end
	task.wait(7)
	if showing == mine then
		gui.Enabled = false
	end
end)
