-- The built map: nothing below the roof may read as the bottom, or the lid, of a space.
return function(t)
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Chapters = require(ReplicatedStorage.World.Chapters)
	local Void = require(game:GetService("ServerStorage").Build.Void)
	local expect = t.expect
	local layer = workspace:FindFirstChild("LayerOne")

	-- A wide slab lying flat. The gate's plaza is a ledge, and the gorge's caps are checked for distance instead.
	-- A band round a far mass is as wide as the mass but stands out of it 1.5 studs a side (Void.dress): a storey
	-- line, not a floor.
	local function flat(part: BasePart): boolean
		return part.Name ~= "FarBand" and math.abs(part.CFrame.UpVector.Y) > 0.9 and part.Size.X >= 200 and part.Size.Z >= 200 and part.Size.Y < 60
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
		-- The shaft counts too: the gorge's first wall has the mouth of the shaft's tunnel in it
		params.FilterDescendantsInstances = { gorge, layer.Hall1 }
		local checked = 0
		for _, node in layer.RouteNodes:GetChildren() do
			local at = node.Value
			if at.Y < -1100 then
				checked += 1
				-- every tenth node also looks along the gorge and into its corners
				local ways = { Vector3.xAxis, -Vector3.xAxis, Vector3.yAxis, -Vector3.yAxis }
				if checked % 10 == 0 then
					for _, x in { -1, 0, 1 } do
						for _, y in { -1, 0, 1 } do
							for _, z in { -1, 1 } do
								table.insert(ways, Vector3.new(x, y, z).Unit)
							end
						end
					end
				end
				for _, way in ways do
					-- A ray finds nothing past 15 000 studs, and the gorge is longer than that: look in stretches
					local distance = nil
					for stretch = 0, 3 do
						local hit = workspace:Raycast(at + way * stretch * 10000, way * 10001, params)
						if hit then
							distance = stretch * 10000 + hit.Distance
							break
						end
					end
					if not distance then
						error(`nothing {way} of node {node.Name} at {at}`)
					end
					if way == -Vector3.yAxis and distance < Void.reach(Chapters.indexAt(at.Y)) then
						error(`the bottom is {distance} below node {node.Name}`)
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

	t.test("no tower of the roof hangs down into the gorge", function()
		local gorge = layer.Gorge
		local centre, size = gorge:GetBoundingBox()
		local seen = 0
		for _, part in layer.Hall1.Roof:GetDescendants() do
			if part:IsA("BasePart") and part.Name == "Giant" then
				seen += 1
				local offset = centre:PointToObjectSpace(part.Position)
				if math.abs(offset.X) < (size.X + part.Size.X) / 2 and math.abs(offset.Z) < (size.Z + part.Size.Z) / 2 then
					if part.Position.Y - part.Size.Y / 2 < Void.LID then
						error(`{part:GetFullName()} at {part.Position} reaches down to {part.Position.Y - part.Size.Y / 2}`)
					end
				end
			end
		end
		expect.equal(seen, 16)
	end)

	-- A giant that looks reachable and is not would be a trap: nothing holds a player up out there.
	t.test("no giant is within 150 studs of the route", function()
		local boxes = {}
		for _, model in layer:GetChildren() do
			if model.Name:match("^Giants") then
				for _, part in model:GetChildren() do
					if part.Name:match("^Giant") then
						table.insert(boxes, part)
					end
				end
			end
		end
		for _, node in layer.RouteNodes:GetChildren() do
			for _, part in boxes do
				local away = (part.CFrame:PointToObjectSpace(node.Value):Abs() - part.Size / 2):Max(Vector3.zero)
				if away.Magnitude < 150 then
					error(`{part:GetFullName()} is {math.floor(away.Magnitude)} from node {node.Name} at {node.Value}`)
				end
			end
		end
	end)
end
