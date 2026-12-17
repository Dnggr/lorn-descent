-- Only lamps near the camera cast light. Further off the glowing part alone reads as a lamp, and costs nothing.
-- Under the shaft there is no sun either, so nothing there needs its shadows.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Chapters = require(ReplicatedStorage:WaitForChild("World"):WaitForChild("Chapters"))
local layer = workspace:WaitForChild("LayerOne")

local BASE, PER_RANGE = 130, 3.2 -- wide lights are seen from further away
local PER_FRAME = 40

local lights, slots = {}, {}
local function add(light: Instance)
	if light:IsA("PointLight") and not slots[light] then
		table.insert(lights, light)
		slots[light] = #lights
	end
end
local function remove(light: Instance)
	local slot = slots[light]
	if slot then
		local last = lights[#lights]
		lights[slot], slots[last] = last, slot
		lights[#lights], slots[light] = nil, nil
	end
end
layer.DescendantAdded:Connect(add)
layer.DescendantRemoving:Connect(remove)
for _, light in layer:GetDescendants() do
	add(light)
end

local at = 0
RunService.Heartbeat:Connect(function()
	local eye = workspace.CurrentCamera.CFrame.Position
	for _ = 1, math.min(PER_FRAME, #lights) do
		at = at % #lights + 1
		local light = lights[at]
		local near = (light.Parent.Position - eye).Magnitude < BASE + light.Range * PER_RANGE
		if light.Enabled ~= near then
			light.Enabled = near
		end
	end
	local sun = eye.Y > Chapters.lid - 100
	if Lighting.GlobalShadows ~= sun then
		Lighting.GlobalShadows = sun
	end
end)
