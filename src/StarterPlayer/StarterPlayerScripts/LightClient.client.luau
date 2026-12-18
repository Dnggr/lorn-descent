-- Only lamps near the camera cast light. Further off the glowing part alone reads as a lamp, and costs nothing.
-- The nearest few also throw shadows, and the nearer ones show as a cone of light in the haze: see World/Lamps.
-- Under the shaft there is no sun either, so nothing there needs the sun's shadows.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")

local World = ReplicatedStorage:WaitForChild("World")
local Chapters = require(World:WaitForChild("Chapters"))
local Lamps = require(World:WaitForChild("Lamps"))
local layer = workspace:WaitForChild("LayerOne")

local BASE, PER_RANGE = 130, 3.2 -- wide lights are seen from further away
local PER_FRAME = 40
local CHOOSE_EVERY = 0.25
local JUDGE_EVERY = 2

-- How many lamps throw shadows is settled by how long the graphics card takes: see Lamps.budget
local allowed = 2
local cost: number? = nil
local function graphicsTime(): number?
	local ok, value = pcall(function()
		return Stats.PerformanceStats.GPU:GetValue()
	end)
	return if ok and type(value) == "number" and value > 0 then value else nil
end
workspace:SetAttribute("ShadowLamps", allowed)

local lights, slots = {}, {}
local close = {} -- lamps near enough to be worth choosing between
local shadowed = {} -- light -> true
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
		close[light], shadowed[light] = nil, nil
	end
end
layer.DescendantAdded:Connect(add)
layer.DescendantRemoving:Connect(remove)
for _, light in layer:GetDescendants() do
	add(light)
end

-- A cone of lit haze under a lamp: two points and a beam that widens and fades
local shafts = {}
for index = 1, Lamps.SHAFTS do
	local part = Instance.new("Part")
	part.Name = "LampShaft"
	part.Size = Vector3.one
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	local top, bottom = Instance.new("Attachment"), Instance.new("Attachment")
	bottom.Position = Vector3.new(0, -34, 0)
	top.Parent, bottom.Parent = part, part
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = top, bottom
	beam.Width0, beam.Width1 = 2.2, 20
	beam.FaceCamera = true
	beam.LightEmission, beam.LightInfluence = 1, 0
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.86), NumberSequenceKeypoint.new(0.5, 0.94), NumberSequenceKeypoint.new(1, 1),
	})
	beam.Enabled = false
	beam.Parent = part
	part.Parent = workspace
	shafts[index] = { part = part, beam = beam, light = nil }
end

local function choose(eye: Vector3)
	local list, distances, was = {}, {}, {}
	for light in close do
		local holder = light.Parent
		if holder and light.Enabled then
			table.insert(list, light)
			table.insert(distances, (holder.Position - eye).Magnitude)
			was[#list] = shadowed[light] == true
		end
	end
	local now = Lamps.nearest(distances, allowed, Lamps.SHADOW_REACH, was)
	for index, light in list do
		local on = now[index] == true
		if light.Shadows ~= on then
			light.Shadows = on
		end
		shadowed[light] = if on then true else nil
	end
	-- Shafts: only real lamps, not the small glows on machinery
	local lamps, far, had = {}, {}, {}
	local showing = {}
	for _, shaft in shafts do
		if shaft.light then
			showing[shaft.light] = true
		end
	end
	for index, light in list do
		if light.Range >= 40 and light.Parent.Size.Magnitude < 12 then
			table.insert(lamps, light)
			table.insert(far, distances[index])
			had[#lamps] = showing[light] == true
		end
	end
	local lit = Lamps.nearest(far, Lamps.SHAFTS, Lamps.SHAFT_REACH, had)
	local wanted = {}
	for index, light in lamps do
		if lit[index] then
			wanted[light] = true
		end
	end
	local free = {}
	for _, shaft in shafts do
		if shaft.light and wanted[shaft.light] then
			wanted[shaft.light] = nil -- already has one
		else
			shaft.light = nil
			table.insert(free, shaft)
		end
	end
	for light in wanted do
		local shaft = table.remove(free)
		shaft.light = light
		shaft.part.Position = light.Parent.Position
		shaft.beam.Color = ColorSequence.new(light.Color)
	end
	for _, shaft in shafts do
		shaft.beam.Enabled = shaft.light ~= nil
	end
end

local at, sinceChoice, sinceJudged = 0, 0, 0
RunService.Heartbeat:Connect(function(dt: number)
	local eye = workspace.CurrentCamera.CFrame.Position
	for _ = 1, math.min(PER_FRAME, #lights) do
		at = at % #lights + 1
		local light = lights[at]
		local distance = (light.Parent.Position - eye).Magnitude
		local near = distance < BASE + light.Range * PER_RANGE
		if light.Enabled ~= near then
			light.Enabled = near
		end
		if distance < Lamps.SHAFT_REACH + 30 then
			close[light] = true
		elseif close[light] then
			close[light] = nil
			if shadowed[light] then
				light.Shadows = false
				shadowed[light] = nil
			end
		end
	end
	local took = graphicsTime()
	if took then
		cost = if cost then cost + (took - cost) * math.min(dt * 2, 1) else took
	end
	sinceJudged += dt
	if sinceJudged >= JUDGE_EVERY and cost then
		sinceJudged = 0
		allowed = Lamps.budget(allowed, cost)
		Chapters.lens = Lamps.blur(Chapters.lens, allowed, cost)
		workspace:SetAttribute("ShadowLamps", allowed)
	end
	sinceChoice += dt
	if sinceChoice >= CHOOSE_EVERY then
		sinceChoice = 0
		choose(eye)
	end
	local sun = eye.Y > Chapters.lid - 100
	if Lighting.GlobalShadows ~= sun then
		Lighting.GlobalShadows = sun
	end
end)
