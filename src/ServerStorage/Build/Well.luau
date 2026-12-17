-- Halls around a core: the pump columns of chapter II, and the tower blocks of the others.
-- The route circles the core on blocks held out by long beams.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Chapters = require(ReplicatedStorage.World.Chapters)
local Detail = require(script.Parent.Detail)
local Kit = require(script.Parent.Kit)
local Mover = require(script.Parent.Mover)
local Quest = require(script.Parent.Quest)
local RouteBuilder = require(script.Parent.RouteBuilder)
local Routes = require(script.Parent.Routes)
local Styles = require(script.Parent.Styles)

local HALF = 320
local RING = 140
local HOLE = 150 -- how far from the column the way down is

local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))

-- A beam from the column out to a point.
local function spoke(kit, point: Vector3, thickness: number)
	local axis = Vector3.new(0, point.Y, 0)
	local middle = axis:Lerp(point, 0.58)
	kit:part("Spoke", "Rust", middle, Vector3.new(thickness, thickness, (point - axis).Magnitude * 0.84),
		CFrame.lookAt(middle, point).Rotation)
end

-- The column: alternating cylinders and strung-on blocks, with elbows of pipe and a cluster of drums.
local function buildColumn(kit, top: number, floor: number, seed: number)
	local random = Random.new(seed)
	local y, index = top, 0
	while y > floor do
		index += 1
		local height = math.min(random:NextNumber(90, 130), y - floor)
		local diameter = if index % 2 == 1 then 58 else 40
		kit:pipe(Vector3.new(0, y - height / 2, 0), height + 4, diameter, UPRIGHT, if index % 2 == 1 then "Panel" else "Rust")
		kit:pipe(Vector3.new(38, y - height / 2, 12), height + 4, 20, UPRIGHT, "Rust")
		y -= height
		if y - 46 > floor then
			local turn = CFrame.Angles(0, random:NextNumber(-0.5, 0.5), 0)
			kit:part("Strung", "Mega", Vector3.new(0, y - 23, 0), Vector3.new(96, 46, 82), turn)
			kit:part("Strung", "Panel", Vector3.new(random:NextNumber(-14, 14), y - 50, 18), Vector3.new(52, 40, 60), turn)
			-- An elbow of pipe bulging out between blocks
			local angle = random:NextNumber(0, math.pi * 2)
			local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
			local last = nil
			for i = 0, 8 do
				local a = i / 8 * math.pi
				local point = out * (44 + math.sin(a) * 40) + Vector3.yAxis * (y + 6 + math.cos(a) * 42)
				if last then
					local middle = (last + point) / 2
					kit:pipe(middle, (point - last).Magnitude + 5, 12, CFrame.lookAt(middle, point).Rotation * CFrame.Angles(0, math.rad(90), 0))
				end
				last = point
			end
			y -= 46
		end
		task.wait()
	end
	for i = 1, 9 do
		local angle = i / 9 * math.pi * 2
		kit:pipe(Vector3.new(math.cos(angle) * 62, floor + 70 + (i * 37) % 60, math.sin(angle) * 62), 34, 36, UPRIGHT, "Panel")
	end
end

-- Huge slabs leaning against the walls, fading into the haze.
local function buildSlabs(kit, top: number, floor: number, seed: number)
	local random = Random.new(seed + 5)
	for i = 2, 8, 2 do
		local angle = i / 8 * math.pi * 2 + random:NextNumber(-0.1, 0.1)
		local x, z = math.sin(angle) * 286, math.cos(angle) * 286
		if math.abs(x) > 70 then
			local height = random:NextNumber(220, top - floor)
			local position = Vector3.new(x, random:NextNumber(floor + height / 2, top - height / 2 + 1), z)
			local facing = CFrame.lookAt(position, Vector3.new(0, position.Y, 0)).Rotation
			kit:part("LeaningSlab", if i % 3 == 0 then "Panel" else "Mega", position, Vector3.new(random:NextNumber(70, 130), height, 18),
				facing * CFrame.Angles(random:NextNumber(-0.14, 0.06), 0, random:NextNumber(-0.1, 0.1)))
		end
	end
	for i = 1, 8 do
		local angle = i * 0.9
		local y = floor + 60 + i * (top - floor - 120) / 8
		kit:sag(Vector3.new(math.cos(angle) * 40, y, math.sin(angle) * 40), Vector3.new(math.cos(angle + 0.4) * 280, y + 40, math.sin(angle + 0.4) * 280), 34, 1.6)
	end
end

-- The pumps themselves: pistons as tall as buildings, three to a corner, still beating.
local function buildPistons(kit, top: number, floor: number)
	local step = (top - floor) / 3
	for corner = 0, 3 do
		local turn = CFrame.Angles(0, corner * math.pi / 2 + math.pi / 4, 0)
		local x, z = turn.ZVector.X * 362, turn.ZVector.Z * 362
		local function upright(to, name: string, surface: string, y: number, length: number, diameter: number)
			Detail.Round(to, name, surface, Vector3.new(x, y, z), length, diameter, UPRIGHT)
		end
		for side = -1, 1, 2 do
			local rail = Vector3.new(x, (top + floor) / 2, z) + turn.XVector * side * 47
			kit:trim("PistonRail", "Rust", rail, Vector3.new(7, top - floor, 9), turn)
		end
		for level = 0, 2 do
			local base = floor + level * step
			upright(kit, "PistonHousing", "Panel", base + 50, 100, 62)
			upright(kit, "PistonCollar", "Rust", base + 97, 10, 72)
			upright(kit, "PistonCollar", "Rust", base + 20, 12, 70)
			local rod = Mover.new(kit, "Piston", Vector3.new(x, base + 100, z), { Drift = Vector3.yAxis * 74, Cycle = 8 + corner, Phase = level / 3 + corner * 0.2 }, true)
			upright(rod, "PistonRod", "Rust", base + 85, 130, 34)
			upright(rod, "PistonRing", "Dark", base + 130, 3, 36)
			rod:trim("PistonHead", "Panel", Vector3.new(x, base + 158, z), Vector3.new(100, 18, 44), turn)
			rod:trim("PistonCap", "Rust", Vector3.new(x, base + 170, z), Vector3.new(60, 8, 34), turn)
			rod:glow(Vector3.new(x, base + 158, z) - turn.ZVector * 22.3, Vector3.new(0.6, 0.6, 0.6), 60, kit.colors.main)
			local slit = rod:glow(Vector3.new(x, base + 158, z) - turn.ZVector * 22.2, Vector3.new(60, 3, 0.8), nil, kit.colors.main)
			slit.CFrame *= turn
		end
	end
end

-- Pump halls on the walls, and the mains that join them to the column.
local function buildWalls(layer: Instance, frame: CFrame, colors, top: number, floor: number, doorY: number, hall, route: { Instance })
	local random = Random.new(hall.seed + 17)
	local rows = math.floor((top - floor) / 165)
	for side = 0, 3 do
		local wall = frame * CFrame.Angles(0, -side * math.pi / 2, 0) * CFrame.new(-HALF, 0, -HALF)
		Detail.facade(layer, wall, colors, { x0 = 20, x1 = HALF * 2 - 20, y0 = floor + 4, y1 = top - 6, columns = 5, rows = rows, inset = 9, z = 0, seed = side * 2 },
			hall.walls, random,
			function(x: number, y: number, _w: number, h: number): boolean
				return side == 0 and math.abs(x - HALF) < 160 and y < doorY + 50 and y + h > doorY - 10
			end,
			function(x: number, y: number): string
				return `{if hall.mains then "PUMP" else "BLOCK"} {side + 1}-{math.floor((top - y) / 165) + 1}{string.char(65 + x // 160)}`
			end)
	end
	if not hall.mains then
		return
	end
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = route
	local model = Instance.new("Model")
	model.Name = "Mains"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local kit = Kit.new(model, frame, colors)
	for i = 1, 26 do
		local y = floor + 50 + (top - floor - 110) * i / 26
		local turn = CFrame.Angles(0, i * math.pi / 2 + (i % 3 - 1) * 0.35, 0)
		local length = HALF / math.max(math.abs(turn.XVector.X), math.abs(turn.XVector.Z)) - 24
		local centre = turn.XVector * (length / 2 + 24) + Vector3.yAxis * y
		if #workspace:GetPartBoundsInBox(frame * CFrame.new(centre) * turn, Vector3.new(length, 74, 66), overlap) == 0 then
			local diameter = random:NextNumber(14, 26)
			kit:pipe(centre, length, diameter, turn, if i % 2 == 0 then "Rust" else "Panel")
			for j = 1, 4 do
				Detail.Round(kit, "MainFlange", "Rust", turn.XVector * (24 + length * j / 4.4) + Vector3.yAxis * y, 4, diameter + 5, turn)
			end
			Detail.Beam(kit, "MainHanger", "Rust", turn.XVector * length * 0.6 + Vector3.yAxis * y, turn.XVector * 30 + Vector3.yAxis * (y + 60), 1.6)
		end
	end
	model.Parent = layer
end

-- A block of homes instead of a column, with turning collars where the crane tracks were.
local function buildTower(layer: Instance, kit, frame: CFrame, top: number, floor: number, hall)
	kit:part("TowerCore", "Mega", Vector3.new(0, (top + floor) / 2, 0), Vector3.new(96, top - floor, 96))
	local random = Random.new(hall.seed)
	for side = 0, 3 do
		Detail.facade(layer, frame * CFrame.Angles(0, side * math.pi / 2, 0) * CFrame.new(0, 0, 48), kit.colors,
			{ x0 = -48, x1 = 48, y0 = floor + 6, y1 = top - 6, columns = 1, rows = math.floor((top - floor) / 120), inset = 6, z = 0, seed = side + hall.seed % 5 },
			hall.coreUses, random)
	end
	for i = 1, 3 do
		local y = floor + (top - floor) * i / 4
		local collar = Mover.new(kit, "TurningCollar", Vector3.new(0, y, 0), { Turn = Vector3.new(0, if i == 2 then -math.pi / 2 else math.pi / 2, 0) }, true)
		collar:trim("Collar", "Panel", Vector3.new(0, y, 0), Vector3.new(124, 10, 124))
		for face = 0, 3 do
			local turn = CFrame.Angles(0, face * math.pi / 2, 0)
			collar:glow(Vector3.new(0, y, 0) + turn * Vector3.new(34, 0, 62.1), Vector3.new(30, 1.2, 0.5), nil, kit.colors.main).CFrame *= turn
		end
	end
end

-- door is where the way from the hall above arrives. Returns where the slide to the next one ends.
return function(layer: Instance, context, door: Vector3, hall): Vector3
	local chapter = Chapters[hall.chapter]
	local frame = CFrame.new(door.X, 0, door.Z + HALF)
	local steps = Routes.of(hall)[1]
	local length = Routes.measure(steps)
	local route = Instance.new("Folder")
	route.Name = "Route"
	route.Parent = layer
	local style = Styles.new(hall.chapter, spoke)
	local last = RouteBuilder.build(route, hall.name .. " ", frame, chapter.colors, style, RouteBuilder.spiral(RING, RING, length), steps, door.Y, context)
	local floor = last.Position.Y - 0.4
	local top = door.Y + 95

	local shell = Instance.new("Model")
	shell.Name = "WellShell"
	shell.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local below = Chapters[math.min(hall.chapter + 1, 4)].colors.main
	local kit = Kit.new(shell, frame, { main = chapter.colors.main, accent = below })
	kit:room(Vector2.new(HALF, HALF), top, floor - 40, 0, door.Y, "Mega")
	kit:holedFloor(floor, 40, Vector2.new(HALF, HALF), { -15, 15, HOLE, HOLE + Kit.HoleLength })
	-- The pier that meets the first block, at its height
	kit:part("Pier", "Floor", Vector3.new(0, door.Y - 2.1, -HALF + 84), Vector3.new(16, 4, 168))
	for i = 0, 3 do
		for _, side in { -1, 1 } do
			kit:glow(Vector3.new(side * 7.6, door.Y, -HALF + 20 + i * 44), Vector3.new(0.4, 0.4, 20), if side == 1 then 34 else nil, chapter.colors.main)
		end
	end
	local edge = Vector3.new(0, floor, HOLE)
	kit:chute(edge)
	if hall.core == "column" then
		buildColumn(kit, top, floor, hall.seed)
	else
		buildTower(layer, kit, frame, top, floor, hall)
	end
	buildSlabs(kit, top, floor, hall.seed)
	if hall.pistons then
		buildPistons(kit, top, floor)
	end
	if hall.hanging then
		local random = Random.new(hall.seed)
		for i = 1, 12 do
			local angle = i / 12 * math.pi * 2 + 0.26
			local model = Instance.new("Model")
			model.Name = "HangingTower" .. i
			Detail.hangingTower(Kit.new(model, frame, chapter.colors), Vector3.new(math.sin(angle) * 235, top, math.cos(angle) * 235),
				random:NextNumber(200, 620), random:NextNumber(24, 44), random)
			Mover.mark(model, frame * CFrame.new(math.sin(angle) * 235, top, math.cos(angle) * 235), { Sway = Vector3.new(0.012, 0, 0.012), Cycle = 9 + i, Phase = i * 0.3 })
			model.Parent = layer
		end
	end
	shell.Parent = layer
	buildWalls(layer, frame, kit.colors, top, floor, door.Y, hall, { route })
	local function at(x: number, y: number, z: number): Vector3
		return frame * Vector3.new(x, door.Y + y, z)
	end
	Quest.lookout(layer, frame * CFrame.new(-5.5, door.Y - 0.1, -HALF + 70) * CFrame.Angles(0, math.pi, 0), hall.name, hall.scope, chapter.colors.main, {
		{ at(-30, 30, -270), at(0, -10, 0) },
		{ at(-215, 10, -190), at(0, -110, 0) },
		{ at(-225, -210, 60), at(0, -260, 0) },
		{ at(-120, -430, 215), at(10, -230, 0) },
	})
	Quest.hatch(layer, frame, edge, hall.index, chapter.colors.accent)
	Quest.panel(layer, frame * CFrame.new(edge + Vector3.new(21, 0, -4)) * CFrame.Angles(0, math.pi, 0), hall.index, 3, chapter.colors.accent)
	context.addNode(frame * (edge + Vector3.new(0, 6, -16)))
	context.addNode(frame * (edge + Vector3.new(0, -60, 110)))
	return frame * (edge + Vector3.new(0, -Kit.ChuteDrop, Kit.ChuteRun))
end
