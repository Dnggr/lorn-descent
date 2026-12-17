-- Builds the whole descent: twelve halls, each reached through the exit of the one above and a warren of tight spaces.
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
			door = buildWarren(layer, context, door, hall.chapter, i, if i == #Halls then 5 else 4 + hall.chapter % 2)
		end
		local result = BUILDERS[hall.build](folder, context, door, hall)
		if typeof(result) == "Vector3" then
			door = result
		else
			gateDepth = result
		end
		task.wait()
	end
	if math.abs(Chapters.gateDepth - gateDepth) > 1 then
		table.insert(notes, `gateDepth should be {gateDepth}`)
	end
	-- Only what surrounds the player is loaded, so twelve halls cost a frame no more than one.
	-- The skyline is the exception: it has to be there from every part of the roof.
	local roof = layer.Hall1.Roof
	for _, model in layer:GetDescendants() do
		if model:IsA("Model") and model.ModelStreamingMode == Enum.ModelStreamingMode.Persistent and not roof:IsAncestorOf(model) and model ~= roof then
			model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		end
	end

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

	workspace.FallenPartsDestroyHeight = -40000
	StarterPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
	StarterPlayer.EnableMouseLockOption = false

	-- Chapters drive the light while playing; this is the first chapter's look, for Edit mode.
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 0
	Lighting.EnvironmentSpecularScale = 0
	Lighting.GeographicLatitude = 20
	Chapters.apply(0)
	return `layer built: {#layer:GetDescendants()} instances, gate at {gateDepth}. {table.concat(notes, "; ")}`
end
