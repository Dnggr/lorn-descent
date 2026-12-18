-- Builds the whole descent: twelve halls, each reached through the exit of the one above and a warren of tight spaces,
-- all inside one gorge whose ends are out of sight (see Void).
-- Run in Edit mode: require(game.ServerStorage.Build.LayerOne)()
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Chapters = require(ReplicatedStorage.World.Chapters)
local Halls = require(ReplicatedStorage.World.Halls)
local Kit = require(script.Parent.Kit)
local settle = require(script.Parent.Settle)
local buildWarren = require(script.Parent.Warren)
local Void = require(script.Parent.Void)
local BUILDERS = {
	Shaft = require(script.Parent.Shaft), Well = require(script.Parent.Well),
	Canyon = require(script.Parent.Canyon), Yard = require(script.Parent.Yard),
}
local KINDS = { "fuse", "valve", "lamp", "beacon" } -- what there is to switch on in each chapter

-- The signal follows the nodes; saving uses the spots; hops describe the route for tools/bot.luau.
local function newContext(layer: Instance)
	local function folder(name: string): Folder
		local instance = Instance.new("Folder")
		instance.Name = name
		instance.Parent = layer
		return instance
	end
	local nodes, spots = folder("RouteNodes"), folder("CheckpointSpots")
	local function value(name: string, position: Vector3, parent: Instance): Vector3Value
		local instance = Instance.new("Vector3Value")
		instance.Name = name
		instance.Value = position
		instance.Parent = parent
		return instance
	end
	local context = { hops = {} }
	-- arrive: how close the player gets before the signal moves on, where the usual distance is too far
	function context.addNode(position: Vector3, arrive: number?)
		local node = value(string.format("%04d", #nodes:GetChildren() + 1), position, nodes)
		node:SetAttribute("Arrive", arrive)
	end
	function context.addSpot(index: number, position: Vector3)
		value(tostring(index), position, spots)
	end
	function context.checkpoint(position: Vector3): number
		local index = #spots:GetChildren() + 1
		context.addSpot(index, position)
		return index
	end
	function context.list(v: Vector3): { number }
		return { v.X, v.Y, v.Z }
	end
	return context
end

return function()
	for _, name in { "TestArea", "LayerOne" } do
		local old = workspace:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	Kit.prepareMaterials()
	local layer = Instance.new("Folder")
	layer.Name = "LayerOne"
	layer.Parent = workspace

	local context = newContext(layer)
	local notes = {}
	context.notes = notes
	local stretches = {} -- what the gorge has to go round: { z0, z1, high, low, chapter }
	local mouth: Vector3 = Vector3.zero
	local gateDepth = 0
	local door: Vector3 = Vector3.zero
	for i, data in ipairs(Halls) do
		local hall = table.clone(data)
		hall.index = i
		context.chapter, context.kind = i, KINDS[hall.chapter]
		local folder = Instance.new("Folder")
		folder.Name = "Hall" .. i
		folder.Parent = layer
		if i > 1 then
			-- Light and task change on the slide above, so each hall starts just inside one
			local top = door.Y + Kit.ChuteDrop - 10
			layer:SetAttribute("Top" .. i, top)
			if Halls[i - 1].chapter ~= hall.chapter and math.abs(Chapters[hall.chapter].top - top) > 1 then
				table.insert(notes, `chapter {hall.chapter} top should be {top}`)
			end
			local from = door
			door = buildWarren(layer, context, door, hall.chapter, i, if i == #Halls then 5 else 4 + hall.chapter % 2)
			Void.pier(layer, layer:GetAttribute("Warren" .. i), layer:GetAttribute("WarrenSize" .. i), from, door, hall.chapter)
			table.insert(stretches, { z0 = from.Z - 240, z1 = door.Z, high = from.Y + 150, low = door.Y, chapter = hall.chapter })
		end
		local entry = door
		local hopsBefore = #context.hops
		local result = BUILDERS[hall.build](folder, context, door, hall)
		if typeof(result) == "Vector3" then
			door = result
			if i == 1 then
				mouth = door
			else
				table.insert(stretches, { z0 = entry.Z, z1 = door.Z, high = entry.Y, low = door.Y, chapter = hall.chapter })
			end
		else
			gateDepth = result
			table.insert(stretches, { z0 = entry.Z, z1 = entry.Z + 900, high = entry.Y + 420, low = -gateDepth - 600, chapter = hall.chapter })
		end
		for index = hopsBefore + 1, #context.hops do
			context.hops[index].hall = i
		end
		task.wait()
	end
	if math.abs(Chapters.gateDepth - gateDepth) > 1 then
		table.insert(notes, `gateDepth should be {gateDepth}`)
	end
	-- The warrens that came before a hall's hops belong to that hall too
	for _, hop in context.hops do
		hop.hall = hop.hall or tonumber(string.match(hop.place, "^WARREN (%d+)"))
	end

	-- The gorge, in stretches a thousand studs long from just outside the shaft. Each is as high and as deep as
	-- whatever is in it or beside it needs, plus as far again as that chapter's air can be seen through.
	local spans = {}
	local finish = stretches[#stretches].z1 + 400
	local z = mouth.Z - 8
	while z < finish do
		local span = { z0 = z, z1 = math.min(z + 1000, finish), high = -math.huge, low = math.huge, top = -math.huge, bottom = math.huge }
		for _, stretch in stretches do
			if stretch.z1 > span.z0 - 1000 and stretch.z0 < span.z1 + 1000 then
				span.top = math.max(span.top, Void.top(stretch.high, stretch.chapter))
				span.bottom = math.min(span.bottom, stretch.low - Void.reach(stretch.chapter))
				if stretch.z1 > span.z0 and stretch.z0 < span.z1 then
					span.high, span.low = math.max(span.high, stretch.high), math.min(span.low, stretch.low)
					span.chapter = span.chapter or stretch.chapter
				end
			end
		end
		local before = spans[#spans]
		if span.low == math.huge and before then -- past the last hall: the air is that of the stretch before
			span.high, span.low = before.high, before.low
		end
		table.insert(spans, span)
		z = span.z1
	end
	Void.gorge(layer, spans, mouth.X, mouth)
	task.wait()
	for chapter = 1, #Chapters do
		local own = {}
		for _, span in spans do
			if span.chapter == chapter then
				table.insert(own, span)
			end
		end
		Void.giants(layer, chapter, own, mouth.X, 40 + chapter)
	end

	-- Only what surrounds the player is loaded, so twelve halls cost a frame no more than one.
	-- The exceptions have to be seen from far off: the skyline from the roof, and the gorge with its far shapes.
	local roof = layer.Hall1.Roof
	for _, model in layer:GetDescendants() do
		if model:IsA("Model") and model.ModelStreamingMode == Enum.ModelStreamingMode.Persistent and not roof:IsAncestorOf(model) and model ~= roof
			and not Void.keeps(model) then
			model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		end
	end
	-- What is unloaded in the distance can be drawn as a cheap stand-in made by Roblox (SLIM). Roblox makes the
	-- stand-ins when the place is published with Team Create on; until then asking for them only fills the log
	-- with failed downloads, so it waits for Halls.standIns. Only what never changes: not machinery, not anything
	-- a task touches, and not the warrens, which are shut inside their piers.
	local slim = 0
	pcall(function()
		if not Halls.standIns then
			return
		end
		for _, model in layer:GetDescendants() do
			if model:IsA("Model") and model.ModelStreamingMode == Enum.ModelStreamingMode.Atomic and #model:GetTags() == 0
				and not model.Name:match("^Warren") and not model:FindFirstChildWhichIsA("Humanoid", true) then
				model.LevelOfDetail = Enum.ModelLevelOfDetail.SLIM
				slim += 1
			end
		end
	end)
	workspace:SetAttribute("StandIns", slim)

	local flicker, where = settle(layer)
	if flicker > 0 then
		table.insert(notes, `{flicker} surfaces still flicker: {where}`)
	end

	local hops = ServerStorage:FindFirstChild("RouteHops") or Instance.new("StringValue")
	hops.Name = "RouteHops"
	hops.Value = HttpService:JSONEncode(context.hops)
	hops.Parent = ServerStorage

	local spawn = workspace:FindFirstChildOfClass("SpawnLocation") or Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.CanQuery = false
	spawn.Transparency = 1
	spawn.Size = Vector3.new(8, 0.4, 8)
	spawn.CFrame = CFrame.new(-285, 0.2, -760) * CFrame.Angles(0, math.pi, 0)
	spawn.Parent = workspace

	workspace:SetAttribute("Grey", Halls.grey == true)
	workspace.FallenPartsDestroyHeight = -40000
	StarterPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
	StarterPlayer.EnableMouseLockOption = false

	-- Chapters drive the light while playing; this is the first chapter's look, for Edit mode.
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 0
	Lighting.EnvironmentSpecularScale = 0
	Lighting.GeographicLatitude = 20
	Chapters.apply(0)
	-- The Mouth: the new descent's proof, away from the map (Build/Proof); its own checks are Build/MouthCheck
	require(script.Parent.Proof)()
	return `layer built: {#layer:GetDescendants()} instances, gate at {gateDepth}. {table.concat(notes, "; ")}`
end
