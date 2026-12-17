-- Plays a terminal's log while the player keeps moving.
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local World = ReplicatedStorage:WaitForChild("World")
local Panel = require(World:WaitForChild("Panel"))
local Story = require(World:WaitForChild("Story"))
local heard = ReplicatedStorage:WaitForChild("ProgressRemotes"):WaitForChild("Heard")

ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
	if prompt.Name ~= "TerminalPrompt" then
		return
	end
	local index = prompt.Parent:GetAttribute("Index")
	if not Story[index] then
		return
	end
	heard:FireServer(index)
	workspace:SetAttribute("TerminalPing", os.clock()) -- heard by the soundscape
	Panel.say(Story[index])
end)
