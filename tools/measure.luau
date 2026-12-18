-- What each hall costs, so that a change to the map can be checked against what was there before.
-- 1. In Edit mode, copy this file into a ModuleScript called ReplicatedStorage.DevMeasure (serve.py offers it at
--    /measure), as with tools/bot.luau.
-- 2. Parts, in Edit mode:  return require(game.ReplicatedStorage.DevMeasure).count()
--    Per hall: instances, and parts by what they are: route (what is walked and hooked), dressing, neon, transparent,
--    and lights; then the always-loaded models (gorge, giants, far ends) by part name.
-- 3. GPU, on the client during Play:  require(game.ReplicatedStorage.DevMeasure).sweep()  (or sweep({ 3, 4 }) for
--    chosen halls). It runs by itself; shared.measure.done turns true and shared.measure.report holds the table.
--    At each hall's first pad it looks 24 ways round, first with one shadow lamp and the lens off (PinShadows,
--    read by LightClient in Studio only), so a cost shows in the frame time; then as the game would play it, and
--    notes how many shadow lamps the frame budget let the hall keep. If shared.bot.seconds is there (tools/bot.luau)
--    it is added in. Studio is capped at 60 fps, so only the graphics card's time (Stats.PerformanceStats.GPU,
--    which a snippet may read and a game script may not) means anything.
-- Delete DevMeasure afterwards.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")

local Measure = {}

local function hallOf(layer: Instance, y: number): number
	return require(ReplicatedStorage.World.Halls).at(layer, y)
end

-- Parts of one hall, by what they are
function Measure.tally(root: Instance)
	local counts = { instances = 0, route = 0, dressing = 0, neon = 0, transparent = 0, lights = 0, effects = 0 }
	for _, thing in root:GetDescendants() do
		counts.instances += 1
		if thing:IsA("Light") then
			counts.lights += 1
		elseif thing:IsA("ParticleEmitter") or thing:IsA("Beam") then
			counts.effects += 1
		elseif thing:IsA("BasePart") then
			if thing:FindFirstAncestor("Route") then
				counts.route += 1
			elseif thing.Material == Enum.Material.Neon then
				counts.neon += 1
			elseif thing.Transparency > 0 and thing.Transparency < 1 then
				counts.transparent += 1
			else
				counts.dressing += 1
			end
		end
	end
	return counts
end

function Measure.count(): string
	local layer = workspace.LayerOne
	local lines = { "| Hall | instances | route | dressing | neon | transparent | lights | emitters+beams |", "|---|---|---|---|---|---|---|---|" }
	for i = 1, 12 do
		local hall = layer:FindFirstChild("Hall" .. i)
		if hall then
			local c = Measure.tally(hall)
			table.insert(lines, `| {i} | {c.instances} | {c.route} | {c.dressing} | {c.neon} | {c.transparent} | {c.lights} | {c.effects} |`)
		end
	end
	-- Always loaded: whatever the player is near, these are drawn (or culled) every frame
	local always, names = 0, {}
	-- the gorge and giants on the layer, and the far ends each hall keeps in its own folder (Build/Void)
	for _, model in layer:GetDescendants() do
		if model:IsA("Model") and model.ModelStreamingMode == Enum.ModelStreamingMode.Persistent and model.Name ~= "Roof" and not model:FindFirstAncestor("Roof") then
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") then
					always += 1
					local name = model.Name:gsub("%d+$", "") .. "/" .. part.Name
					names[name] = (names[name] or 0) + 1
				end
			end
		end
	end
	local list = {}
	for name, n in names do
		table.insert(list, { name, n })
	end
	table.sort(list, function(a, b)
		return a[2] > b[2]
	end)
	local top = {}
	for k = 1, math.min(18, #list) do
		table.insert(top, `{list[k][1]} {list[k][2]}`)
	end
	table.insert(lines, `\nAlways loaded (outside the roof): {always} parts. Most: {table.concat(top, ", ")}`)
	return table.concat(lines, "\n")
end

-- Mean and worst of 24 views' mean GPU time from where the camera is, looking a little down
local function sweep(eye: Vector3, onView: (() -> ())?): (number, number)
	local camera = workspace.CurrentCamera
	local means = {}
	for i = 1, 24 do
		local yaw = i / 24 * math.pi * 2
		local look = Vector3.new(math.sin(yaw), -0.12, math.cos(yaw))
		RunService:BindToRenderStep("MeasureCamera", Enum.RenderPriority.Last.Value + 10, function()
			camera.CFrame = CFrame.lookAlong(eye, look)
		end)
		local sum, n, began = 0, 0, os.clock()
		while os.clock() - began < 0.6 do
			RunService.RenderStepped:Wait()
			if os.clock() - began > 0.25 then
				sum += Stats.PerformanceStats.GPU:GetValue()
				n += 1
			end
		end
		table.insert(means, sum / math.max(n, 1))
		if onView then
			onView()
		end
	end
	RunService:UnbindFromRenderStep("MeasureCamera")
	local total, worst = 0, 0
	for _, m in means do
		total += m
		worst = math.max(worst, m)
	end
	return total / #means, worst
end

-- The first pad of each hall, from where the checkpoints are and which hall each height belongs to
function Measure.pads(): { [number]: Vector3 }
	local layer = workspace.LayerOne
	local first, index = {}, {}
	for _, spot in layer.CheckpointSpots:GetChildren() do
		local n = tonumber(spot.Name)
		local hall = hallOf(layer, spot.Value.Y)
		if n and (not index[hall] or n < index[hall]) then
			first[hall], index[hall] = spot.Value, n
		end
	end
	return first, index
end

function Measure.sweep(only: { number }?)
	local player = Players.LocalPlayer
	player:SetAttribute("Menu", false)
	local state = { done = false, rows = {}, report = "" }
	shared.measure = state
	task.spawn(function()
		local pads, index = Measure.pads()
		local halls = only or { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12 }
		local seconds = shared.bot and shared.bot.seconds or {}
		local lines = { "| Hall | pad | GPU pinned mean / worst | GPU unpinned mean / worst | shadow lamps unpinned | bot s |", "|---|---|---|---|---|---|" }
		for _, i in halls do
			local pad = pads[i]
			if not pad then
				continue
			end
			player:SetAttribute("DevWarp", pad)
			task.wait(7)
			local eye = pad + Vector3.yAxis * 1.5
			workspace:SetAttribute("PinShadows", 1)
			task.wait(3)
			local pinnedMean, pinnedWorst = sweep(eye)
			workspace:SetAttribute("PinShadows", nil)
			local most = 0
			local mean, worst = sweep(eye, function()
				most = math.max(most, workspace:GetAttribute("ShadowLamps") or 0)
			end)
			local now = workspace:GetAttribute("ShadowLamps") or 0
			local row = string.format("| %d | %d | %.2f / %.2f | %.2f / %.2f | %d (most %d) | %s |", i, index[i], pinnedMean, pinnedWorst, mean, worst, now, most,
				if seconds[i] then string.format("%.0f", seconds[i]) else "-")
			table.insert(lines, row)
			state.rows[i] = { pinned = pinnedMean, pinnedWorst = pinnedWorst, mean = mean, worst = worst, shadows = now }
			state.report = table.concat(lines, "\n")
		end
		workspace:SetAttribute("PinShadows", nil)
		state.done = true
	end)
	return "measuring"
end

-- GPU pinned and unpinned looking round from any point (a pad, or somewhere along a route)
function Measure.at(eye: Vector3): string
	workspace:SetAttribute("PinShadows", 1)
	task.wait(3)
	local pm, pw = sweep(eye)
	workspace:SetAttribute("PinShadows", nil)
	local m, w = sweep(eye)
	return string.format("pinned %.2f / %.2f, unpinned %.2f / %.2f with %d shadow lamps", pm, pw, m, w, workspace:GetAttribute("ShadowLamps") or 0)
end

return Measure
