-- Shows the other players' bodies, and plays what they do where they are: see Movement/Others.
-- This player's own body is MovementClient's.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Movement = ReplicatedStorage:WaitForChild("Movement")
local Others = require(Movement:WaitForChild("Others"))
local Wire = require(Movement:WaitForChild("Wire"))
local Soundscape = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("Soundscape"))
local sound = Soundscape.create()

-- What another player's event sounds like: a sound of World/Soundscape and how loud.
local function heard(name: string, amount: number?): (string, number)
	if name == "Land" then
		return "Land", math.clamp((amount or 20) / 70, 0.25, 1.4)
	elseif name == "Tear" then
		return "Creak", 2
	end
	return name, 1
end
local remotes = ReplicatedStorage:WaitForChild("BodyRemotes")

local function watch(player: Player)
	if player == Players.LocalPlayer then
		return
	end
	local function onCharacter(character: Model)
		Others.add(player.UserId, character)
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		onCharacter(player.Character)
	end
end
Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do
	watch(player)
end
Players.PlayerRemoving:Connect(function(player: Player)
	Others.remove(player.UserId)
end)

remotes:WaitForChild("Pose").OnClientEvent:Connect(function(who: number, ...)
	if Wire.check(...) then
		Others.pose(who, Wire.unpack(...))
	end
end)
remotes:WaitForChild("Happened").OnClientEvent:Connect(function(who: number, name: string, amount: number?)
	if Wire.checkEvent(name, amount) then
		Others.event(who, name, amount)
		local position = Others.where(who)
		if position then
			sound.at(position, heard(name, amount))
		end
	end
end)

RunService.PreSimulation:Connect(function(dt: number)
	Others.step(dt)
	sound.others(dt, Others.heard())
end)
