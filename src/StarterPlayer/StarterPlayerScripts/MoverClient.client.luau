-- Keeps the city's machinery moving: lifts, pistons, fans, hanging giants, and whatever shifts in a tremor.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Movers = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("Movers"))

local REACH = 750 -- studs above and below the camera; other places cannot be seen anyway
local NEAR = 350 -- beyond this, every other frame is enough
local KEYS = { "Drift", "Cycle", "Phase", "Spin", "Sway", "Shift", "Turn", "Climb" }

local movers = {}

local function add(model: Instance)
	local home = model:GetAttribute("Home")
	local mover = { home = home, spec = {}, parts = {}, offsets = {}, turn = #model.Name % 2 }
	for _, key in KEYS do
		mover.spec[key] = model:GetAttribute(key)
	end
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			table.insert(mover.parts, part)
			table.insert(mover.offsets, home:ToObjectSpace(part.CFrame))
		end
	end
	movers[model] = mover
end

CollectionService:GetInstanceAddedSignal("Mover"):Connect(add)
CollectionService:GetInstanceRemovedSignal("Mover"):Connect(function(model: Instance)
	movers[model] = nil
end)
for _, model in CollectionService:GetTagged("Mover") do
	add(model)
end

local frame = 0
RunService.PreRender:Connect(function()
	frame += 1
	local now = workspace:GetServerTimeNow()
	local eye = workspace.CurrentCamera.CFrame.Position
	local parts, places = {}, {}
	for _, mover in movers do
		local away = mover.home.Position - eye
		if math.abs(away.Y) > REACH or (away.Magnitude > NEAR and (frame + mover.turn) % 2 == 0) then
			continue
		end
		local at = Movers.at(mover.home, mover.spec, now)
		for i, part in mover.parts do
			table.insert(parts, part)
			table.insert(places, at * mover.offsets[i])
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)
