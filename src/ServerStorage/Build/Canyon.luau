-- Halls like a street stood on its end: a long narrow canyon, its walls full of houses or of works.
-- The route runs down it and back, crossing over at each end. Its two walls are blades standing in the gorge:
-- both ends of the street are open, and there is nothing under it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Chapters = require(ReplicatedStorage.World.Chapters)
local Halls = require(ReplicatedStorage.World.Halls)
local Detail = require(script.Parent.Detail)
local Kit = require(script.Parent.Kit)
local Mover = require(script.Parent.Mover)
local Quest = require(script.Parent.Quest)
local RouteBuilder = require(script.Parent.RouteBuilder)
local Routes = require(script.Parent.Routes)
local Styles = require(script.Parent.Styles)
local Void = require(script.Parent.Void)

local WALL = 60
local LANE = 22
local CROSSING = Routes.Crossing
local PAINTS = Styles.Paints

-- A beam from the nearer wall out to a point.
local function brace(kit, point: Vector3, thickness: number, look: Vector3?)
	local wall = if (if look then look.Z > 0 else point.X < 0) then -WALL else WALL
	-- Wall-run plates can sit past the middle; they still hang from the lane's own wall
	local reach = math.abs(wall - point.X)
	kit:part("Brace", "Rust", Vector3.new((wall + point.X) / 2, point.Y, point.Z), Vector3.new(reach, thickness, thickness))
end

local SHOPS = { "NOODLES", "WIRE & ROPE", "BEDS", "WATER 2c", "REPAIRS", "TEA", "LAMP OIL", "NO CREDIT", "TEETH", "LETTERS WRITTEN", "SOUP", "QUIET PLEASE" }

-- Houses on both walls, left out wherever the route needs the space.
local function buildHouses(layer: Instance, frame: CFrame, colors, halfZ: number, top: number, floor: number, route: { Instance }, seed: number, lit: number)
	local random = Random.new(seed)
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
						if random:NextNumber() < lit then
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
-- Both ends of the street are open now, so each fan sits in a frame from blade to blade, and none is put where
-- the route or the way down passes.
local function buildMachines(kit, halfZ: number, top: number, floor: number, lived: boolean, route: { Instance })
	for _, side in { -1, 1 } do
		kit:trim("CraneRail", "Rust", Vector3.new(side * (WALL - 2), top - 15, 0), Vector3.new(4, 4, halfZ * 2))
	end
	local z = -halfZ + 70
	local crane = Mover.new(kit, "StreetCrane", Vector3.new(0, top, z), { Drift = Vector3.zAxis * (halfZ * 2 - 130), Cycle = 85 }, true)
	for _, side in { -1, 1 } do
		crane:trim("CraneGirder", "Rust", Vector3.new(0, top - 9, z + side * 8), Vector3.new(WALL * 2 - 4, 7, 4))
		crane:trim("CraneTruck", "Panel", Vector3.new(side * (WALL - 5), top - 10, z), Vector3.new(8, 8, 26))
		-- Each lamp hangs from a bar between the two girders
		crane:trim("LampBar", "Rust", Vector3.new(side * 30, top - 12, z), Vector3.new(2, 1.6, 18))
		crane:glow(Vector3.new(side * 30, top - 13, z), Vector3.new(6, 0.6, 3), 60, kit.colors.main)
		for _, along in { -1, 1 } do
			crane:trim("CraneRope", "Rust", Vector3.new(side * 10, top - 20, z + along * 9), Vector3.new(0.5, 20, 0.5))
		end
	end
	crane:trim("CraneTrolley", "Panel", Vector3.new(0, top - 9, z), Vector3.new(22, 9, 11))
	if lived then
		crane:trim("House", "Siding", Vector3.new(0, top - 37, z), Vector3.new(24, 14, 26)).Color = PAINTS[3]
		crane:trim("HouseRoof", "Rust", Vector3.new(0, top - 29.6, z), Vector3.new(28, 1.2, 30))
		for _, side in { -1, 1 } do
			crane:glow(Vector3.new(side * 12.1, top - 36, z - 6), Vector3.new(0.4, 4, 4), if side == 1 then 30 else nil, kit.colors.main)
			crane:trim("Door", "Deck", Vector3.new(side * 12.1, top - 39.6, z + 5), Vector3.new(0.5, 7.6, 4.4))
		end
	else
		crane:trim("Cargo", "Rust", Vector3.new(0, top - 37, z), Vector3.new(22, 14, 30))
		for i = -2, 2 do
			crane:trim("CargoRib", "Panel", Vector3.new(0, top - 37, z + i * 7), Vector3.new(23, 15, 1.2))
		end
		crane:glow(Vector3.new(0, top - 44.2, z), Vector3.new(3, 0.4, 14), 50, kit.colors.accent)
	end
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = route
	for _, side in { -1, 1 } do
		local wall = Kit.new(kit.parent, kit.frame * CFrame.Angles(0, if side == 1 then math.pi else 0, 0), kit.colors)
		for i = 1, 3 do
			local centre = Vector3.new(0, floor + (top - floor) * (i * 0.3 - 0.02), -halfZ)
			if #workspace:GetPartBoundsInBox(wall.frame * CFrame.new(centre + Vector3.zAxis * 9), Vector3.new(124, 112, 26), overlap) > 0 then
				continue
			end
			for _, up in { -1, 1 } do
				wall:part("FanFrame", "Rust", centre + Vector3.new(0, up * 51, 4), Vector3.new(WALL * 2, 6, 8))
			end
			Detail.Round(wall, "FanHousing", "Rust", centre + Vector3.zAxis * 4, 8, 96, Detail.Outward)
			wall:part("FanAxle", "Panel", centre + Vector3.zAxis * 11.5, Vector3.new(4, 4, 8))
			Detail.Round(wall, "FanGlow", "Dark", centre + Vector3.zAxis * 4.6, 8, 86, Detail.Outward)
			local light = wall:glow(centre + Vector3.zAxis * 9, Vector3.new(26, 26, 0.6), 60, if i % 2 == 0 then kit.colors.main else kit.colors.accent)
			light.CFrame *= CFrame.Angles(0, 0, math.pi / 4)
			Mover.fan(wall, centre + Vector3.zAxis * 15, 84, 6, if i % 2 == 0 then 0.7 else -0.9, true)
		end
	end
end

-- The set piece across the street, ahead of the first pad and above it: strings of lanterns, or a steel gantry with
-- the street's name and its floodlights. Both stay above the doorway's height and below where the crane's load passes.
local function buildPiece(kit, hall, z0: number, doorY: number)
	local V = Vector3.new
	local color = kit.colors.main
	local banner
	if hall.piece == "lanterns" then
		local random = Random.new(hall.seed + 41)
		for k = 1, 4 do
			local z, y = z0 + 70 + k * 64, doorY + 14 + k * 3
			local from, to = V(-WALL, y, z), V(WALL, y + random:NextNumber(-3, 3), z + random:NextNumber(-12, 12))
			kit:sag(from, to, 10, 0.5)
			for j = 1, 9 do
				local a = j / 10
				local at = from:Lerp(to, a) - Vector3.yAxis * (10 * 4 * a * (1 - a) + 3.4)
				kit:trim("LanternString", "Rust", at + V(0, 2.6, 0), V(0.2, 2.6, 0.2))
				kit:trim("LanternCap", "Rust", at + V(0, 1.5, 0), V(2.4, 0.6, 2.4))
				kit:trim("LanternFoot", "Rust", at - V(0, 1.5, 0), V(1.8, 0.4, 1.8))
				kit:glow(at, V(1.5, 2.4, 1.5), if j % 4 == 2 then 26 else nil, if (j + k) % 3 == 0 then kit.colors.accent else color)
			end
			if k == 1 then
				banner = V(0, y - 13, z)
				for _, x in { -14, 14 } do
					kit:trim("BannerRope", "Rust", V(x, y - 6.5, z), V(0.3, 10, 0.3))
				end
			end
		end
	else
		local z = z0 + 150
		kit:trim("Gantry", "Rust", V(0, doorY + 24, z), V(WALL * 2, 6, 6))
		kit:trim("GantryChord", "Rust", V(0, doorY + 30, z), V(WALL * 2, 2, 2))
		for x = -WALL + 8, WALL - 8, 12 do
			kit:trim("GantryStrut", "Rust", V(x, doorY + 28, z), V(1.2, 3, 1.2))
		end
		for _, side in { -1, 1 } do
			kit:trim("GantryLeg", "Rust", V(side * (WALL - 2.5), doorY + 12, z), V(5, 30, 7))
			kit:glow(V(side * 18, doorY + 20.7, z - 1), V(5, 0.6, 2.4), if side == 1 then 60 else nil, color)
		end
		for x = -40, 40, 16 do
			kit:glow(V(x, doorY + 24, z - 3.2), V(4, 1, 0.4), nil, kit.colors.accent)
		end
		banner = V(0, doorY + 15, z)
		for _, x in { -16, 16 } do
			kit:trim("BannerRope", "Rust", V(x, doorY + 19, z), V(0.3, 4, 0.3))
		end
	end
	-- The name faces the way the player comes: -Z, so its kit is turned round
	local face = Kit.new(kit.parent, kit.frame * CFrame.new(banner) * CFrame.Angles(0, math.pi, 0), kit.colors)
	face:trim("BannerBack", "Rust", Vector3.zero, V(40, 7, 1.2))
	Detail.sign(face, V(0, 0, 0.8), Vector2.new(37, 5.6), hall.sign, color)
end

-- door is where the chute from the place above arrives. Returns the same for the place below.
return function(layer: Instance, context, door: Vector3, hall): Vector3
	local chapter = Chapters[hall.chapter]
	local lived = hall.walls == "houses"
	local runs = Routes.of(hall)
	local style = Styles.new(hall.chapter, brace)
	assert(#runs % 2 == 1, `{hall.name}: the last run has to head away from the entrance, to the way down`)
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
	folder.Name = "Route"
	folder.Parent = layer
	table.insert(route, folder)
	local crossings = {}
	local function crossing(name: string, y: number, z: number)
		local model = Instance.new("Model")
		table.insert(crossings, model)
		model.Name = name
		local kit = Kit.new(model, frame, chapter.colors)
		kit:part("Crossing", "Floor", Vector3.new(0, y - 1.5, z), Vector3.new(WALL * 2, 3, CROSSING))
		kit:glow(Vector3.new(0, y - 3.2, z), Vector3.new(60, 0.4, 1), 50)
		model.Parent = folder
		-- People on the crossings, who do not want anything
		for i, x in if lived and not Halls.grey then { -6, 3, 8 } else {} do
			Quest.remnant(folder, frame * CFrame.new(x, y, z + (i % 2 * 2 - 1) * 8) * CFrame.Angles(0, i * 1.9 + y, 0), "",
				if i % 2 == 0 then chapter.colors.main else chapter.colors.accent, if i == 2 then 0.66 else 0.95)
		end
		context.addNode(frame * Vector3.new(0, y + 6, z))
	end
	local z0 = -halfZ
	local y = door.Y
	for i, steps in runs do
		local away = i % 2 == 1
		local direction = if away then Vector3.zAxis else -Vector3.zAxis
		local edge = Vector3.new(if away then -LANE else LANE, 0, z0 + starts[i])
		local letter = string.char(64 + i)
		y = RouteBuilder.build(folder, hall.name .. " " .. letter, frame, chapter.colors, style, RouteBuilder.line(edge, direction),
			steps, y, context, if i > 1 then CFrame.lookAlong(edge + Vector3.yAxis * y, direction) else nil).Y
		if i < #runs then
			crossing("Crossing" .. letter, y, z0 + starts[i + 1] + direction.Z * CROSSING / 2)
		end
	end
	local floor = y - 0.4
	local top = door.Y + 80

	local shell = Instance.new("Model")
	shell.Name = "CanyonShell"
	shell.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local kit = Kit.new(shell, frame, { main = hall.lamp or chapter.colors.main, accent = Chapters[math.min(hall.chapter + 1, 4)].colors.accent })
	-- The hall's own lamps on its walls: its lamp colour first, the chapter's in second place
	local walls = if hall.lamp then { main = hall.lamp, accent = chapter.colors.main } else chapter.colors
	-- The blades, plain until the haze has them. All of it is always loaded, to be seen from the hall above.
	local near = Void.NEAR
	local far = Kit.new(Void.far(layer), frame, kit.colors)
	local high, low = Void.top(door.Y, hall.chapter), floor - Void.reach(hall.chapter)
	for _, side in { -1, 1 } do
		local x, long = side * (WALL + 10), halfZ * 2 + 40
		Void.slab(far, "Blade", "Mega", Vector3.new(x, (top + floor) / 2, 0), Vector3.new(20, top - floor + near * 2, long), true)
		-- Past the near range only bands and a lit row: always loaded, so few parts
		if high > top + near then
			local centre, size = Vector3.new(x, (high + top + near) / 2, 0), Vector3.new(20, high - top - near, long)
			Void.slab(far, "BladeFar", "Mega", centre, size, true)
			Void.dress(far, centre, size, top + near, 1, "x", { bands = 3, rows = 1 })
		end
		local centre, size = Vector3.new(x, (floor - near + low) / 2, 0), Vector3.new(20, floor - near - low, long)
		Void.slab(far, "BladeFar", "Mega", centre, size, true)
		Void.dress(far, centre, size, floor - near, -1, "x", { bands = 4, rows = 2 })
	end
	local holeZ = z0 + holeAt
	local mouth = Vector3.new(-LANE, floor, holeZ)
	kit:part("MouthDeck", "Floor", mouth + Vector3.new(0, -2, -6.5), Vector3.new(30, 4, 13))
	kit:chute(mouth)
	for y = floor + 70, top, 90 do
		for _, side in { -1, 1 } do
			kit:part("WallBand", "Panel", Vector3.new(side * (WALL - 1), y, 0), Vector3.new(4, 10, halfZ * 2))
		end
	end
	local random = Random.new(hall.seed)
	for i = 1, 16 do
		local z = random:NextNumber(-halfZ + 30, halfZ - 30)
		local y = floor + 50 + i * (top - floor - 90) / 16
		local from, to = Vector3.new(-WALL, y, z), Vector3.new(WALL, y + random:NextNumber(-10, 10), z + random:NextNumber(-40, 40))
		kit:sag(from, to, 16, if i % 3 == 0 then 2.4 else 1)
		if lived and i % 3 ~= 0 and not Halls.grey then -- washing
			for j = 1, 6 do
				local a = 0.2 + j * 0.085
				local at = from:Lerp(to, a) - Vector3.yAxis * (16 * 4 * a * (1 - a) + 3)
				kit:trim("Washing", "Cloth", at, Vector3.new(random:NextNumber(2.5, 5), random:NextNumber(3, 6), 0.15),
					CFrame.Angles(0, random:NextNumber(-0.2, 0.2), 0)).Color = PAINTS[random:NextInteger(1, #PAINTS)]
			end
		end
	end
	shell.Parent = layer
	table.insert(route, shell:FindFirstChild("ChuteWall"))
	if not Halls.grey then
		local around = { folder }
		for _, part in shell:GetChildren() do
			if part.Name:match("^Chute") then
				table.insert(around, part)
			end
		end
		buildMachines(kit, halfZ, top, floor, lived, around)
	end
	if Halls.grey then
		context.addNode(frame * (mouth + Vector3.new(0, 6, -6)))
		context.addNode(frame * (mouth + Vector3.new(0, -60, 110)))
		return frame * (mouth + Vector3.new(0, -Kit.ChuteDrop, Kit.ChuteRun))
	end
	if lived then
		buildHouses(layer, frame, walls, halfZ, top, floor, route, hall.seed, hall.lit or 0.7)
	else
		-- No room is put where a crossing meets the wall: it would stand through the deck
		local overlap = OverlapParams.new()
		overlap.FilterType = Enum.RaycastFilterType.Include
		overlap.FilterDescendantsInstances = crossings
		for _, side in { -1, 1 } do
			local wall = frame * CFrame.new(side * WALL, 0, 0) * CFrame.Angles(0, -side * math.pi / 2, 0)
			Detail.facade(layer, wall, walls,
				{ x0 = -halfZ + 6, x1 = halfZ - 6, y0 = floor + 4, y1 = top - 24, columns = math.floor(halfZ / 60), rows = math.floor((top - floor) / 130),
					inset = 10, z = 0, seed = hall.seed % 7 + side }, hall.walls, random, function(x: number, y: number, w: number, h: number): boolean
					return #workspace:GetPartBoundsInBox(wall * CFrame.new(x, y + h / 2, 7), Vector3.new(w, h + 8, 14), overlap) > 0
				end, function(x: number, y: number): string
					return `{string.char(math.clamp(65 + (x + halfZ) // 100, 65, 90))}{math.floor(-y / 10)}`
				end)
		end
	end
	if hall.piece then
		buildPiece(kit, hall, z0, door.Y)
	end
	local function at(x: number, up: number, z: number): Vector3
		return frame * Vector3.new(x, door.Y + up, z)
	end
	Quest.lookout(layer, frame * CFrame.new(-LANE - 8, door.Y, z0 + 26) * CFrame.Angles(0, math.pi, 0), hall.name, hall.scope, chapter.colors.accent, {
			{ at(0, 34, z0 + 20), at(0, 10, z0 + 200) },
			{ at(4, 24, z0 + 130), at(-10, -40, z0 + 320) },
			{ at(0, -70, z0 + 250), at(6, -150, z0 + 440) },
			{ at(0, -170, z0 + 330), at(0, -120, z0 + 60) },
		})
	Quest.hatch(layer, frame, mouth, hall.index, chapter.colors.accent)
	-- On the deck before the hatch, where the player stands
	Quest.panel(layer, frame * CFrame.new(mouth + Vector3.new(10.5, 0, -9)) * CFrame.Angles(0, math.pi, 0), hall.index, 3, chapter.colors.accent)
	if hall.route == "Lanterns" then
		Quest.remnant(layer, frame * CFrame.new(mouth + Vector3.new(-11, 0, -9)) * CFrame.Angles(0, 0.4, 0), "vane", chapter.colors.main)
	end
	Detail.lighten(layer)
	context.addNode(frame * (mouth + Vector3.new(0, 6, -6)))
	context.addNode(frame * (mouth + Vector3.new(0, -60, 110)))
	return frame * (mouth + Vector3.new(0, -Kit.ChuteDrop, Kit.ChuteRun))
end
