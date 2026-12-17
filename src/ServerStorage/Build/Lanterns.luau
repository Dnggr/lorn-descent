-- Chapter III, Lantern Rows: a street stood on its end. Houses climb both sides of a narrow canyon.
-- The route runs along the roofs, crossing over at each end.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Chapters = require(ReplicatedStorage.World.Chapters)
local Kit = require(script.Parent.Kit)
local RouteBuilder = require(script.Parent.RouteBuilder)
local Routes = require(script.Parent.Routes)

local WALL = 60
local LANE = 22
local CROSSING = 24

local PAINTS = {
	Color3.fromRGB(226, 222, 214), Color3.fromRGB(150, 196, 190), Color3.fromRGB(222, 168, 140), Color3.fromRGB(196, 190, 214),
}

-- A beam from the nearer wall out to a point.
local function brace(kit, point: Vector3, thickness: number)
	local wall = if point.X < 0 then -WALL else WALL
	-- Wall-run plates can sit past the middle; they still hang from the lane's own wall
	local reach = math.abs(wall - point.X)
	kit:part("Brace", "Rust", Vector3.new((wall + point.X) / 2, point.Y, point.Z), Vector3.new(reach, thickness, thickness))
end

local style = {}

function style.deck(kit, frame: CFrame, size: Vector3)
	local body = frame * CFrame.new(0, -7.5, 0)
	local house = kit:part("RoofHouse", "Siding", body.Position, Vector3.new(size.X - 1.5, 13, size.Z - 1.5), body.Rotation)
	house.Color = PAINTS[math.floor(math.abs(frame.Y)) % #PAINTS + 1]
	local roof = frame * CFrame.new(0, -0.5, 0)
	kit:part("RoofDeck", "Deck", roof.Position, Vector3.new(size.X, 1, size.Z), roof.Rotation)
	for _, side in { -1, 1 } do
		local trim = frame * CFrame.new(side * (size.X / 2), -0.9, 0)
		kit:trim("RoofTrim", "Rust", trim.Position, Vector3.new(0.5, 1.6, size.Z + 0.6), trim.Rotation)
		for i = -1, 1 do
			local window = frame * Vector3.new(side * (size.X / 2 - 0.7), -6, i * size.Z * 0.28)
			kit:glow(window, Vector3.new(0.3, 2.6, 2.6), nil, if i == 0 then kit.colors.accent else kit.colors.main)
		end
	end
	kit:glow(frame * Vector3.new(0, -5, -size.Z / 2 - 0.4), Vector3.new(3, 3, 0.4), 42, kit.colors.main)
	brace(kit, frame * Vector3.new(0, -12, 0), 4)
end

function style.pad(kit, frame: CFrame, size: Vector3)
	local box = frame * CFrame.new(0, -3, 0)
	kit:part("FanBox", "Siding", box.Position, Vector3.new(size.X, 6, size.Z), box.Rotation)
	kit:glow(frame * Vector3.new(0, -3, -size.Z / 2 - 0.1), Vector3.new(2.4, 2.4, 0.3), 24, kit.colors.accent)
	brace(kit, frame * Vector3.new(0, -5, 0), 1.6)
end

function style.plate(kit, frame: CFrame, size: Vector3)
	kit:part("RunPlate", "Siding", frame.Position, size, frame.Rotation).Color = PAINTS[2]
	kit:glow(frame * Vector3.new(0, size.Y / 2 + 0.3, 0), Vector3.new(1.6, 0.5, size.Z), 44, kit.colors.accent)
	local top = frame * Vector3.new(0, size.Y / 2 - 1, 0)
	local lane = if frame.LookVector.Z > 0 then -WALL else WALL
	kit:part("Brace", "Rust", Vector3.new((lane + top.X) / 2, top.Y, top.Z), Vector3.new(math.abs(lane - top.X), 2, 2))
end

function style.anchor(kit, position: Vector3)
	kit:part("Anchor", "Rust", position, Vector3.new(5, 5, 5))
	kit:glow(position - Vector3.yAxis * 2.7, Vector3.new(3.4, 0.4, 3.4), 46, kit.colors.accent)
	brace(kit, position, 3)
end

function style.post(kit, position: Vector3)
	brace(kit, position + Vector3.yAxis, 2)
	kit:glow(position - Vector3.yAxis * 1.2, Vector3.new(1.6, 0.4, 1.6), 24, kit.colors.accent)
end

-- Houses on both walls, left out wherever the route needs the space.
local function buildHouses(layer: Instance, frame: CFrame, colors, halfZ: number, top: number, floor: number, route: { Instance })
	local random = Random.new(21)
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = route
	local row = 0
	for y = floor, top - 24, 30 do
		row += 1
		local model = Instance.new("Model")
		model.Name = "HouseRow" .. row
		local kit = Kit.new(model, frame, colors)
		for _, side in { -1, 1 } do
			local z = -halfZ + random:NextNumber(6, 30)
			while z < halfZ - 34 do
				local width, height, depth = random:NextNumber(18, 34), random:NextNumber(12, 19), random:NextNumber(12, 25)
				local base = y + random:NextNumber(0, 8)
				local centre = Vector3.new(side * (WALL - depth / 2 + 0.5), base + height / 2, z + width / 2)
				local clear = #workspace:GetPartBoundsInBox(frame * CFrame.new(centre), Vector3.new(depth + 8, height + 20, width + 10), overlap) == 0
				if clear and random:NextNumber() < 0.82 then
					local face = centre.X - side * depth / 2
					kit:part("House", "Siding", centre, Vector3.new(depth, height, width)).Color = PAINTS[random:NextInteger(1, #PAINTS)]
					kit:part("HouseRoof", "Rust", centre + Vector3.new(-side * 1.2, height / 2 + 1, 0), Vector3.new(depth + 4, 1.2, width + 3),
						CFrame.Angles(0, 0, side * 0.14))
					kit:trim("HouseTrim", "Rust", Vector3.new(face, base + 0.6, centre.Z), Vector3.new(0.6, 1.2, width + 0.4))
					for i = 1, math.floor(width / 9) do
						local at = Vector3.new(face - side * 0.1, base + height * 0.55, z + i * 9 - 4)
						if random:NextNumber() < 0.7 then
							kit:glow(at, Vector3.new(0.4, 3, 3.4), if i == 1 and random:NextNumber() < 0.45 then 34 else nil,
								if random:NextNumber() < 0.5 then colors.main else colors.accent)
						else
							kit:trim("Shutter", "Deck", at - Vector3.yAxis * height * 0.2, Vector3.new(0.5, height * 0.6, 5))
						end
					end
					if random:NextNumber() < 0.35 then
						kit:part("AirUnit", "Deck", Vector3.new(face - side * 2, base + height * 0.75, z + width - 4), Vector3.new(4, 4, 5))
					end
				end
				z += width + random:NextNumber(3, 16)
			end
		end
		model.Parent = layer
		task.wait()
	end
end

-- door is where the chute from the place above arrives. Returns the same for the place below.
return function(layer: Instance, context, door: Vector3): Vector3
	local chapter = Chapters[3]
	local runs = Routes.Lanterns
	local lengths = {}
	for i, steps in runs do
		lengths[i] = Routes.measure(steps)
	end
	-- Each run starts where the crossing at the end of the last one is
	local secondEnd = lengths[1] - lengths[2]
	assert(secondEnd > CROSSING, "the second run would leave the canyon")
	local lastEnd = secondEnd + lengths[3]
	local holeAt = lastEnd + 12
	local halfZ = (math.max(lengths[1] + CROSSING, holeAt + Kit.HoleLength) + 12) / 2
	local frame = CFrame.new(door.X + LANE, 0, door.Z + halfZ)

	local route = {}
	local folder = Instance.new("Folder")
	folder.Name = "LanternsRoute"
	folder.Parent = layer
	table.insert(route, folder)
	local function crossing(name: string, y: number, z: number)
		local model = Instance.new("Model")
		model.Name = name
		local kit = Kit.new(model, frame, chapter.colors)
		kit:part("Crossing", "Floor", Vector3.new(0, y - 1.5, z), Vector3.new(WALL * 2, 3, CROSSING))
		kit:glow(Vector3.new(0, y - 3.2, z), Vector3.new(60, 0.4, 1), 50)
		model.Parent = folder
		context.addNode(frame * Vector3.new(0, y + 6, z))
	end
	local forward, back = Vector3.zAxis, -Vector3.zAxis
	local z0 = -halfZ
	local deck = RouteBuilder.build(folder, "LanternsA", frame, chapter.colors, style,
		RouteBuilder.line(Vector3.new(-LANE, 0, z0), forward), runs[1], door.Y, context)
	crossing("CrossingA", deck.Y, z0 + lengths[1] + CROSSING / 2)
	local edge = Vector3.new(LANE, 0, z0 + lengths[1])
	deck = RouteBuilder.build(folder, "LanternsB", frame, chapter.colors, style,
		RouteBuilder.line(edge, back), runs[2], deck.Y, context, CFrame.lookAlong(edge + Vector3.yAxis * deck.Y, back))
	crossing("CrossingB", deck.Y, z0 + secondEnd - CROSSING / 2)
	edge = Vector3.new(-LANE, 0, z0 + secondEnd)
	deck = RouteBuilder.build(folder, "LanternsC", frame, chapter.colors, style,
		RouteBuilder.line(edge, forward), runs[3], deck.Y, context, CFrame.lookAlong(edge + Vector3.yAxis * deck.Y, forward))
	local floor = deck.Y - 0.4
	local top = door.Y + 80

	local shell = Instance.new("Model")
	shell.Name = "LanternsShell"
	shell.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local kit = Kit.new(shell, frame, { main = chapter.colors.main, accent = Chapters[4].colors.accent })
	kit:room(Vector2.new(WALL, halfZ), top, floor - 40, -LANE, door.Y, "Mega")
	local holeZ = z0 + holeAt
	kit:holedFloor(floor, 40, Vector2.new(WALL, halfZ), { -LANE - 15, -LANE + 15, holeZ, holeZ + Kit.HoleLength })
	local mouth = Vector3.new(-LANE, floor, holeZ)
	kit:chute(mouth)
	for y = floor + 70, top, 90 do
		for _, side in { -1, 1 } do
			kit:part("WallBand", "Panel", Vector3.new(side * (WALL - 1), y, 0), Vector3.new(4, 10, halfZ * 2))
		end
	end
	local random = Random.new(3)
	for i = 1, 16 do
		local z = random:NextNumber(-halfZ + 30, halfZ - 30)
		local y = floor + 50 + i * (top - floor - 90) / 16
		kit:sag(Vector3.new(-WALL, y, z), Vector3.new(WALL, y + random:NextNumber(-10, 10), z + random:NextNumber(-40, 40)), 16,
			if i % 3 == 0 then 2.4 else 1)
	end
	shell.Parent = layer
	table.insert(route, shell:FindFirstChild("ChuteWall"))
	buildHouses(layer, frame, chapter.colors, halfZ, top, floor, route)
	context.addNode(frame * (mouth + Vector3.new(0, -60, 110)))
	return frame * (mouth + Vector3.new(0, -Kit.ChuteDrop, Kit.ChuteRun))
end
