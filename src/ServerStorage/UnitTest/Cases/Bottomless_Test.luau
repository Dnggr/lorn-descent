-- The built map: nothing below the roof may read as the bottom, or the lid, of a space.
return function(t)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Chapters = require(ReplicatedStorage.World.Chapters)
	local Void = require(game:GetService("ServerStorage").Build.Void)
	local expect = t.expect
	local layer = workspace:FindFirstChild("LayerOne")

	-- A wide slab lying flat. The gate's plaza is a ledge, and the gorge's caps are checked for distance instead.
	local function flat(part: BasePart): boolean
		return math.abs(part.CFrame.UpVector.Y) > 0.9 and part.Size.X >= 200 and part.Size.Z >= 200 and part.Size.Y < 60
	end

	t.test("nothing below the roof is a floor or a ceiling", function()
		local roof, gorge, yard = layer.Hall1.Roof, layer:FindFirstChild("Gorge"), layer.Hall12
		for _, part in layer:GetDescendants() do
			if part:IsA("BasePart") and not roof:IsAncestorOf(part) and not yard:IsAncestorOf(part) and not (gorge and gorge:IsAncestorOf(part)) then
				if part.Name == "PlaceFloor" or part.Name == "PlaceCeiling" or part.Name == "PlaceWall" or flat(part) then
					error(`{part:GetFullName()} is {part.Size}`)
				end
			end
		end
	end)

	t.test("the gorge closes every sight line, and its bottom is out of sight", function()
		local gorge = layer:FindFirstChild("Gorge")
		expect.truthy(gorge and gorge.ModelStreamingMode == Enum.ModelStreamingMode.Persistent)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { gorge }
		local checked = 0
		for _, node in layer.RouteNodes:GetChildren() do
			local at = node.Value
			if at.Y < -1100 then
				checked += 1
				for _, way in { Vector3.xAxis, -Vector3.xAxis, Vector3.yAxis, -Vector3.yAxis } do
					local hit = workspace:Raycast(at, way * 20000, params)
					if not hit then
						error(`nothing {way} of node {node.Name} at {at}`)
					end
					if way.Y < 0 and hit.Distance < Void.reach(Chapters.indexAt(at.Y)) then
						error(`the bottom is {hit.Distance} below node {node.Name}`)
					end
				end
			end
		end
		expect.truthy(checked > 200)
	end)

	t.test("far shapes cannot be hooked or stood on", function()
		local seen = 0
		for _, model in layer:GetChildren() do
			if model.Name:match("^Giants") then
				for _, part in model:GetDescendants() do
					if part:IsA("BasePart") then
						seen += 1
						expect.truthy(not part.CanCollide and not part.CanQuery and part:GetAttribute("Hook") == nil)
					end
				end
			end
		end
		expect.truthy(seen > 40)
	end)
end
