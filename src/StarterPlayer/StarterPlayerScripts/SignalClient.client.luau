-- The signal: a green flicker that waits a little further down.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local GREEN = Color3.fromRGB(110, 255, 130)
local ARRIVE = 34 -- it moves on when the player gets this close
local SHARDS = 7

local nodesFolder = workspace:WaitForChild("LayerOne"):WaitForChild("RouteNodes")
local model = Instance.new("Model")
model.Name = "Signal"
local shards = {}
for i = 1, SHARDS do
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = GREEN
	part.Size = Vector3.new(0.3, 1.5, 0.3)
	part.Parent = model
	shards[i] = part
end
local light = Instance.new("PointLight")
light.Color = GREEN
light.Range = 30
light.Brightness = 2
light.Parent = shards[1]
model.Parent = workspace

local path = {}
local function readPath()
	path = nodesFolder:GetChildren()
	table.sort(path, function(a, b)
		return a.Name < b.Name
	end)
end
readPath()
nodesFolder.ChildAdded:Connect(readPath)

local target = 1
local position: Vector3? = nil
local lastPlayer: Vector3? = nil
local nextJitter = 0

local function resync(at: Vector3)
	local best, bestDistance = 1, math.huge
	for i, node in path do
		local distance = (node.Value - at).Magnitude
		if distance < bestDistance then
			best, bestDistance = i, distance
		end
	end
	target = math.min(best + 1, #path)
end

RunService.Heartbeat:Connect(function(dt: number)
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or #path == 0 then
		return
	end
	local at = root.Position
	-- Respawns, shortcuts and long wires can put the player anywhere on the route.
	if not lastPlayer or (at - lastPlayer).Magnitude > 60 or (path[target].Value - at).Magnitude > 260 then
		resync(at)
	end
	lastPlayer = at
	for i = math.min(target + 8, #path), target, -1 do
		if (path[i].Value - at).Magnitude < (path[i]:GetAttribute("Arrive") or ARRIVE) then
			if i < #path then
				target = i + 1
				workspace:SetAttribute("SignalMoved", os.clock())
			end
			break
		end
	end

	local goal = path[target].Value
	position = if position and (position - goal).Magnitude < 400 then position:Lerp(goal, 1 - math.exp(-3 * dt)) else goal
	local now = os.clock()
	if now < nextJitter then
		return
	end
	nextJitter = now + 0.04 + math.random() * 0.06
	local visible = math.random() > 0.16
	local scale = math.clamp((position - at).Magnitude / 55, 1, 4)
	light.Enabled = visible
	for _, part in shards do
		part.Transparency = if visible and math.random() > 0.2 then 0 else 1
		part.Size = Vector3.new(0.25, 0.6 + math.random() * 2.6, 0.25) * scale
		part.Position = position + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 3 * scale
	end
end)
