-- The main menu's server side. Multiplayer is this server; solo play is a private server of the player's own.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local TeleportService = game:GetService("TeleportService")

local folder = Instance.new("Folder")
folder.Name = "MenuRemotes"
local solo = Instance.new("RemoteFunction")
solo.Name = "Solo"
solo.Parent = folder
folder.Parent = ReplicatedStorage

-- The client cannot tell what kind of server it is in
workspace:SetAttribute("Solo", game.PrivateServerId ~= "")

local asked = {}

-- Returns "here" when the player should simply play where they are, "going" when they are being moved, or
-- "failed" when a private server could not be had.
solo.OnServerInvoke = function(player: Player): string
	if RunService:IsStudio() or game.PrivateServerId ~= "" then
		player:SetAttribute("ChoseSolo", true) -- for the analytics: in Studio solo is "here", and still solo
		return "here" -- Studio cannot move players; a private server is already solo
	end
	if asked[player] and os.clock() - asked[player] < 10 then
		return "going"
	end
	asked[player] = os.clock()
	-- Saved first, and only then moved: the private server reads the save as it is now, not an older one. The
	-- save merges either way (World/Saves), so a save that fails its tries still loses nothing already stored.
	local saveNow = ServerScriptService:FindFirstChild("Progress") and ServerScriptService.Progress:FindFirstChild("SaveNow")
	if saveNow then
		pcall(saveNow.Invoke, saveNow, player)
	end
	if not player.Parent then
		asked[player] = nil -- left while it saved
		return "failed"
	end
	local ok, problem = pcall(function()
		local options = Instance.new("TeleportOptions")
		options.ReservedServerAccessCode = TeleportService:ReserveServer(game.PlaceId)
		TeleportService:TeleportAsync(game.PlaceId, { player }, options)
	end)
	if not ok then
		warn("Solo play could not start: " .. tostring(problem))
		asked[player] = nil
		return "failed"
	end
	if not player.Parent then
		asked[player] = nil
	end
	return "going"
end

game:GetService("Players").PlayerRemoving:Connect(function(player: Player)
	asked[player] = nil
end)
