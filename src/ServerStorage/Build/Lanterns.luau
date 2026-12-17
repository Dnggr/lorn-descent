-- Chapter III, Lantern Rows: a street stood on its end. Houses climb both sides of a narrow canyon.
-- The route runs along the roofs, crossing over at each end.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Chapters = require(ReplicatedStorage.World.Chapters)
local Detail = require(script.Parent.Detail)
local Kit = require(script.Parent.Kit)
local Mover = require(script.Parent.Mover)
local Quest = require(script.Parent.Quest)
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

local SHOPS = { "NOODLES", "WIRE & ROPE", "BEDS", "WATER 2c", "REPAIRS", "TEA", "LAMP OIL", "NO CREDIT", "TEETH", "LETTERS WRITTEN", "SOUP", "QUIET PLEASE" }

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
	for y = floor, top - 56, 30 do -- the crane runs above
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
					kit:trim("HouseTrim", "Rust", Vector3.new(face, base + 0.35, centre.Z), Vector3.new(0.6, 1.2, width + 0.4))
					for i = 1, math.floor(width / 9) do
						local at = Vector3.new(face - side * 0.1, base + height * 0.55, z + i * 9 - 4)
						if random:NextNumber() < 0.7 then
							kit:glow(at, Vector3.new(0.4, 3, 3.4), if i == 1 and random:NextNumber() < 0.45 then 34 else nil,
								if random:NextNumber() < 0.5 then colors.main else colors.accent)
						else
							kit:trim("Shutter", "Deck", at - Vector3.yAxis * height * 0.2, Vector3.new(0.5, height * 0.6, 5))
						end
					end
					-- Doors, shop signs and steps: somebody lives here. +Z of this kit looks into the street.
					local front = Kit.new(model, frame * CFrame.new(face, 0, centre.Z) * CFrame.Angles(0, -side * math.pi / 2, 0), colors)
					if random:NextNumber() < 0.55 then
						front:door(width * 0.22 * side, base + 0.8, 0.3)
						front:trim("Doorstep", "Rust", Vector3.new(width * 0.22 * side, base + 0.75, 2), Vector3.new(7, 0.6, 4))
					end
					if random:NextNumber() < 0.3 then
						Detail.sign(front, Vector3.new(-width * 0.16 * side, base + height + 2.6, 1.4), Vector2.new(13, 3.2), SHOPS[random:NextInteger(1, #SHOPS)],
							if random:NextNumber() < 0.5 then colors.main else colors.accent)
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

-- A crane as wide as the street, forever carrying somebody's house to somewhere else; and the fans that feed the air.
local function buildMachines(kit, halfZ: number, top: number, floor: number)
	for _, side in { -1, 1 } do
		kit:trim("CraneRail", "Rust", Vector3.new(side * (WALL - 2), top - 15, 0), Vector3.new(4, 4, halfZ * 2))
	end
	local z = -halfZ + 70
	local crane = Mover.new(kit, "StreetCrane", Vector3.new(0, top, z), { Drift = Vector3.zAxis * (halfZ * 2 - 130), Cycle = 85 }, true)
	for _, side in { -1, 1 } do
		crane:trim("CraneGirder", "Rust", Vector3.new(0, top - 9, z + side * 8), Vector3.new(WALL * 2 - 4, 7, 4))
		crane:trim("CraneTruck", "Panel", Vector3.new(side * (WALL - 5), top - 10, z), Vector3.new(8, 8, 26))
		crane:glow(Vector3.new(side * 30, top - 13, z), Vector3.new(6, 0.6, 3), 60, kit.colors.main)
		for _, along in { -1, 1 } do
			crane:trim("CraneRope", "Rust", Vector3.new(side * 10, top - 20, z + along * 9), Vector3.new(0.5, 20, 0.5))
		end
	end
	crane:trim("CraneTrolley", "Panel", Vector3.new(0, top - 9, z), Vector3.new(22, 9, 11))
	crane:trim("House", "Siding", Vector3.new(0, top - 37, z), Vector3.new(24, 14, 26)).Color = PAINTS[3]
	crane:trim("HouseRoof", "Rust", Vector3.new(0, top - 29.6, z), Vector3.new(28, 1.2, 30))
	for _, side in { -1, 1 } do
		crane:glow(Vector3.new(side * 12.1, top - 36, z - 6), Vector3.new(0.4, 4, 4), if side == 1 then 30 else nil, kit.colors.main)
		crane:trim("Door", "Deck", Vector3.new(side * 12.1, top - 39.6, z + 5), Vector3.new(0.5, 7.6, 4.4))
	end
	for _, side in { -1, 1 } do
		local wall = Kit.new(kit.parent, kit.frame * CFrame.Angles(0, if side == 1 then math.pi else 0, 0), kit.colors)
		for i = 1, 3 do
			local centre = Vector3.new(0, floor + (top - floor) * (i * 0.3 - 0.02), -halfZ)
			Detail.Round(wall, "FanHousing", "Rust", centre + Vector3.zAxis * 4, 8, 96, Detail.Outward)
			Detail.Round(wall, "FanGlow", "Dark", centre + Vector3.zAxis * 4.6, 8, 86, Detail.Outward)
			local light = wall:glow(centre + Vector3.zAxis * 9, Vector3.new(26, 26, 0.6), 60, if i % 2 == 0 then kit.colors.main else kit.colors.accent)
			light.CFrame *= CFrame.Angles(0, 0, math.pi / 4)
			Mover.fan(wall, centre + Vector3.zAxis * 15, 84, 6, if i % 2 == 0 then 0.7 else -0.9, true)
		end
	end
end

-- door is where the chute from the place above arrives. Returns the same for the place below.
return function(layer: Instance, context, door: Vector3): Vector3
	local chapter = Chapters[3]
	local runs = Routes.Lanterns
	-- Each run starts where the last one ended, on the other side of a crossing
	local starts, farthest = { 0 }, 0
	for i, steps in runs do
		local length = Routes.measure(steps)
		local stop = starts[i] + (if i % 2 == 1 then length else -length)
		assert(i % 2 == 1 or stop > CROSSING, `run {i} would leave the canyon`)
		farthest = math.max(farthest, stop + CROSSING)
		starts[i + 1] = stop
	end
	local holeAt = starts[#starts] + 12
	local halfZ = (math.max(farthest, holeAt + Kit.HoleLength) + 12) / 2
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
		-- People on the crossings, who do not want anything
		for i, x in { -6, 3, 8 } do
			Quest.remnant(folder, frame * CFrame.new(x, y, z + (i % 2 * 2 - 1) * 8) * CFrame.Angles(0, i * 1.9 + y, 0), "",
				if i % 2 == 0 then chapter.colors.main else chapter.colors.accent, if i == 2 then 0.66 else 0.95)
		end
		context.addNode(frame * Vector3.new(0, y + 6, z))
	end
	local z0 = -halfZ
	context.chapter, context.kind = 3, "lamp"
	local y = door.Y
	for i, steps in runs do
		local away = i % 2 == 1
		local direction = if away then Vector3.zAxis else -Vector3.zAxis
		local edge = Vector3.new(if away then -LANE else LANE, 0, z0 + starts[i])
		local letter = string.char(64 + i)
		y = RouteBuilder.build(folder, "Lanterns" .. letter, frame, chapter.colors, style, RouteBuilder.line(edge, direction),
			steps, y, context, if i > 1 then CFrame.lookAlong(edge + Vector3.yAxis * y, direction) else nil).Y
		if i < #runs then
			crossing("Crossing" .. letter, y, z0 + starts[i + 1] + direction.Z * CROSSING / 2)
		end
	end
	local floor = y - 0.4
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
		local from, to = Vector3.new(-WALL, y, z), Vector3.new(WALL, y + random:NextNumber(-10, 10), z + random:NextNumber(-40, 40))
		kit:sag(from, to, 16, if i % 3 == 0 then 2.4 else 1)
		if i % 3 ~= 0 then -- washing
			for j = 1, 6 do
				local a = 0.2 + j * 0.085
				local at = from:Lerp(to, a) - Vector3.yAxis * (16 * 4 * a * (1 - a) + 3)
				kit:trim("Washing", "Cloth", at, Vector3.new(random:NextNumber(2.5, 5), random:NextNumber(3, 6), 0.15),
					CFrame.Angles(0, random:NextNumber(-0.2, 0.2), 0)).Color = PAINTS[random:NextInteger(1, #PAINTS)]
			end
		end
	end
	buildMachines(kit, halfZ, top, floor)
	shell.Parent = layer
	table.insert(route, shell:FindFirstChild("ChuteWall"))
	buildHouses(layer, frame, chapter.colors, halfZ, top, floor, route)
	local function at(x: number, up: number, z: number): Vector3
		return frame * Vector3.new(x, door.Y + up, z)
	end
	Quest.lookout(layer, frame * CFrame.new(-LANE - 8, door.Y, z0 + 26) * CFrame.Angles(0, math.pi, 0), "LANTERN ROWS",
		"Nine thousand people lived on this street. Forty-one still do.", chapter.colors.accent, {
			{ at(0, 34, z0 + 20), at(0, 10, z0 + 200) },
			{ at(4, 24, z0 + 130), at(-10, -40, z0 + 320) },
			{ at(0, -70, z0 + 250), at(6, -150, z0 + 440) },
			{ at(0, -170, z0 + 330), at(0, -120, z0 + 60) },
		})
	Quest.hatch(layer, frame, mouth, 3, chapter.colors.accent)
	Quest.panel(layer, frame * CFrame.new(mouth + Vector3.new(21, 0, -2)) * CFrame.Angles(0, math.pi, 0), 3, 3, chapter.colors.accent)
	Quest.remnant(layer, frame * CFrame.new(mouth + Vector3.new(27, 0, -6)) * CFrame.Angles(0, 0.4, 0), "vane", chapter.colors.main)
	context.addNode(frame * (mouth + Vector3.new(0, 6, -6)))
	context.addNode(frame * (mouth + Vector3.new(0, -60, 110)))
	return frame * (mouth + Vector3.new(0, -Kit.ChuteDrop, Kit.ChuteRun))
end
