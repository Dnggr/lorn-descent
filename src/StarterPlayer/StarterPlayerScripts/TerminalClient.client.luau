-- Plays a terminal's log, or a log found lying about, while the player keeps moving.
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local World = ReplicatedStorage:WaitForChild("World")
local Panel = require(World:WaitForChild("Panel"))
local Story = require(World:WaitForChild("Story"))
local heard = ReplicatedStorage:WaitForChild("ProgressRemotes"):WaitForChild("Heard")

ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
	-- A log found lying in the Mouth (Build/Proof): its words are on it, and it is not one of the Story's
	if prompt.Name == "LogPrompt" then
		local text = prompt.Parent and prompt.Parent:GetAttribute("Text")
		if type(text) == "string" then
			workspace:SetAttribute("TerminalPing", os.clock())
			Panel.say(text)
		end
		return
	end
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
