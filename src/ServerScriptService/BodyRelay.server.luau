-- Passes each player's body on to the others: how it is held, where its hook is, and what just happened to it.
-- Nothing here is trusted for anything but looks.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Wire = require(ReplicatedStorage:WaitForChild("Movement"):WaitForChild("Wire"))
local World = ReplicatedStorage:WaitForChild("World")
local Funnel = require(World:WaitForChild("Funnel"))
local Team = require(World:WaitForChild("Team"))

local folder = Instance.new("Folder")
folder.Name = "BodyRemotes"
local pose = Instance.new("UnreliableRemoteEvent")
pose.Name = "Pose"
pose.Parent = folder
local happened = Instance.new("RemoteEvent")
happened.Name = "Happened"
happened.Parent = folder
folder.Parent = ReplicatedStorage

-- No more than this many messages a second from one player
local LIMIT = { pose = 30, happened = 25 }
local counts = {}
local function allowed(player: Player, kind: string): boolean
	local now = os.clock()
	local count = counts[player]
	if not count or now - count.since >= 1 then
		count = { since = now, pose = 0, happened = 0 }
		counts[player] = count
	end
	count[kind] += 1
	return count[kind] <= LIMIT[kind]
end
Players.PlayerRemoving:Connect(function(player: Player)
	counts[player] = nil
end)

local function toOthers(remote, from: Player, ...)
	for _, player in Players:GetPlayers() do
		if player ~= from then
			remote:FireClient(player, from.UserId, ...)
		end
	end
end

pose.OnServerEvent:Connect(function(player: Player, ...)
	if allowed(player, "pose") and Wire.check(...) then
		toOthers(pose, player, ...)
	end
end)
happened.OnServerEvent:Connect(function(player: Player, name: any, amount: any)
	if allowed(player, "happened") and Wire.checkEvent(name, amount) then
		toOthers(happened, player, name, amount)
	end
end)

-- A point marked for everyone (World/Team): a real point near the player, one every two seconds at most.
local ping = Instance.new("RemoteEvent")
ping.Name = "Ping"
ping.Parent = folder
local pingPace = Funnel.pace(2)
ping.OnServerEvent:Connect(function(player: Player, target: any)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root and Team.pingOk(target, root.Position) and pingPace:allow(player, os.clock()) then
		ping:FireAllClients(player.UserId, target)
	end
end)
Players.PlayerRemoving:Connect(function(player: Player)
	pingPace:forget(player)
end)
