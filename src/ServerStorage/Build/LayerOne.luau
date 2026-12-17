-- Builds the whole descent: four places, each reached through the exit at the bottom of the one above.
-- Run in Edit mode: require(game.ServerStorage.Build.LayerOne)()
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Chapters = require(ReplicatedStorage.World.Chapters)
local Kit = require(script.Parent.Kit)
local settle = require(script.Parent.Settle)
local buildShaft = require(script.Parent.Shaft)
local PLACES = { require(script.Parent.Veins), require(script.Parent.Lanterns), require(script.Parent.Still) }

-- The signal follows the nodes; saving uses the spots; hops describe the route for tools/bot.luau.
local function newContext(layer: Instance)
	local function folder(name: string): Folder
		local instance = Instance.new("Folder")
		instance.Name = name
		instance.Parent = layer
		return instance
	end
	local nodes, spots = folder("RouteNodes"), folder("CheckpointSpots")
	local function value(name: string, position: Vector3, parent: Instance)
		local instance = Instance.new("Vector3Value")
		instance.Name = name
		instance.Value = position
		instance.Parent = parent
	end
	local context = { hops = {} }
	function context.addNode(position: Vector3)
		value(string.format("%03d", #nodes:GetChildren() + 1), position, nodes)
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
	local door: Vector3 = buildShaft(layer, context)
	local notes = {}
	local gateDepth = 0
	for i, buildPlace in PLACES do
		-- The light changes on the slide, so each chapter has to start just inside one
		local top = door.Y + Kit.ChuteDrop - 10
		if math.abs(Chapters[i + 1].top - top) > 1 then
			table.insert(notes, `chapter {i + 1} top should be {top}`)
		end
		local result = buildPlace(layer, context, door)
		if typeof(result) == "Vector3" then
			door = result
		else
			gateDepth = result
		end
	end
	if math.abs(Chapters.gateDepth - gateDepth) > 1 then
		table.insert(notes, `gateDepth should be {gateDepth}`)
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

	workspace.FallenPartsDestroyHeight = -8000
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
