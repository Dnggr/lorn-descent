-- Halls around a core: the pump columns of chapter II, and the tower blocks of the others.
-- The route circles the core on blocks held out by long beams. The core stands in the open gorge: no walls,
-- no floor, and it goes on above and below until the haze has it.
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

local PIER = 180 -- from the doorway to the circle the route takes

local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))

-- A beam from the column out to a point.
local function spoke(kit, point: Vector3, thickness: number)
	local axis = Vector3.new(0, point.Y, 0)
	local middle = axis:Lerp(point, 0.58)
	kit:part("Spoke", "Rust", middle, Vector3.new(thickness, thickness, (point - axis).Magnitude * 0.84),
		CFrame.lookAt(middle, point).Rotation)
end

-- The column: alternating cylinders and strung-on blocks, with elbows of pipe and a cluster of drums.
-- dress(y, turn), if given, is called for each block: the top of the block and how it is turned.
local function buildColumn(kit, top: number, floor: number, seed: number, dress: ((number, CFrame) -> ())?)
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
			if dress then
				dress(y, turn)
			end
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

-- The pumps themselves: pistons as tall as buildings, three to a corner, still beating. Each stack runs in two rails
-- that stand in the gorge like the core does, from above the haze to below it; yokes between them carry the housings.
local PISTONS = 362
local function buildPistons(kit, far, top: number, floor: number, high: number, low: number)
	local step = (top - floor) / 3
	for corner = 0, 3 do
		local turn = CFrame.Angles(0, corner * math.pi / 2 + math.pi / 4, 0)
		local x, z = turn.ZVector.X * PISTONS, turn.ZVector.Z * PISTONS
		local function upright(to, name: string, surface: string, y: number, length: number, diameter: number)
			Detail.Round(to, name, surface, Vector3.new(x, y, z), length, diameter, UPRIGHT)
		end
		for side = -1, 1, 2 do
			local rail = Vector3.new(x, 0, z) + turn.XVector * side * 47
			-- Square to the gorge, so a rail stays one box however it is cut
			local size = Vector3.new(9, high - low, 9)
			Void.slab(far, "PistonRail", "Rust", Vector3.new(rail.X, (high + low) / 2, rail.Z), size, true)
		end
		for level = 0, 2 do
			local base = floor + level * step
			for _, up in { 20, 97 } do
				kit:part("PistonYoke", "Rust", Vector3.new(x, base + up, z), Vector3.new(96, 6, 10), turn)
			end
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

-- The mains that join the column to its pumps. The pump halls that stood on the walls went with the walls: the
-- hall stands in the open gorge now, and a wall of rooms with nothing behind it would float.
local function buildMains(layer: Instance, frame: CFrame, colors, top: number, floor: number, hall, route: { Instance })
	local random = Random.new(hall.seed + 17)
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
		-- Out to a stack of pistons (see buildPistons), ending in a manifold bolted across its rails
		local turn = CFrame.Angles(0, i * math.pi / 2 - math.pi / 4, 0)
		local length = PISTONS - 36 - 24
		local centre = turn.XVector * (length / 2 + 24) + Vector3.yAxis * y
		if #workspace:GetPartBoundsInBox(frame * CFrame.new(centre) * turn, Vector3.new(length, 74, 66), overlap) == 0 then
			local diameter = random:NextNumber(14, 26)
			kit:pipe(centre, length, diameter, turn, if i % 2 == 0 then "Rust" else "Panel")
			kit:part("MainManifold", "Panel", turn.XVector * (PISTONS - 33) + Vector3.yAxis * y, Vector3.new(6, diameter + 16, 103), turn)
			for j = 1, 4 do
				Detail.Round(kit, "MainFlange", "Rust", turn.XVector * (24 + length * j / 4.4) + Vector3.yAxis * y, 4, diameter + 5, turn)
			end
			Detail.Beam(kit, "MainHanger", "Rust", turn.XVector * length * 0.6 + Vector3.yAxis * y, turn.XVector * 30 + Vector3.yAxis * (y + 60), 1.6)
		end
	end
	model.Parent = layer
end

-- Someone looks after the pump: a tender's post on the column's blocks (Detail.tenderPost), on every block in the
-- hall for hall.tended == "full", on the first only for "cabin". No cabin where a spoke of the route runs, and no
-- side of walkway: nothing is added in the route's way.
local HALF = Vector3.new(48, 23, 41) -- the column's blocks, as buildColumn makes them
local function tend(layer: Instance, frame: CFrame, colors, top: number, floor: number, arrive: number, hall, route: Instance)
	local random = Random.new(hall.seed + 29)
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = { route }
	local count = 0
	return function(y: number, turn: CFrame)
		local middle = y - HALF.Y
		if middle > top or middle < floor + HALF.Y or (hall.tended == "cabin" and (count > 0 or y > arrive - 20)) then
			return -- a lone cabin goes on the first block below where the player comes in, so it is seen from above
		end
		local block = frame * CFrame.new(0, middle, 0) * turn
		local function clear(centre: Vector3, size: Vector3): boolean
			return #workspace:GetPartBoundsInBox(block * CFrame.new(centre), size, overlap) == 0
		end
		-- The cabin, with room round it; the walkway is left out side by side where a spoke runs
		if not clear(Vector3.new(HALF.X - 14, HALF.Y + 8, HALF.Z - 12), Vector3.new(28, 18, 22)) then
			return
		end
		count += 1
		local model = Instance.new("Model")
		model.Name = "TenderPost"
		local name = if hall.tended == "cabin" then "PUMP ONE · TENDER" else "PUMP TWO · BLOCK " .. count
		Detail.tenderPost(Kit.new(model, block, colors), HALF, hall.tended == "full", name, count % 2 == 1, random, clear)
		model.Parent = layer:FindFirstChild("WellShell") or layer
	end
end

-- A block of homes instead of a column, with turning collars where the crane tracks were.
local function buildTower(layer: Instance, kit, frame: CFrame, top: number, floor: number, hall)
	if Halls.grey then
		return
	end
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

-- The set piece on the column, seen from the pier: a pressure gauge as wide as a house, or the spare heart's chamber,
-- lit through its bars. face's +Z looks back along the pier; its -Z runs into the column, which the arm reaches.
local function buildPiece(face, hall)
	local V = Vector3.new
	local color = face.colors.main
	local function lit(position: Vector3, size: Vector3, turn: number, range: number?): Part
		local part = face:glow(Vector3.zero, size, range, color)
		part.CFrame = face.frame * CFrame.new(position) * CFrame.Angles(0, 0, turn)
		return part
	end
	local low
	if hall.piece == "gauge" then
		face:trim("GaugeArm", "Rust", V(0, 0, -24), V(8, 8, 44))
		Detail.Round(face, "GaugeRim", "Rust", V(0, 0, -1.5), 5, 60, Detail.Outward)
		Detail.Round(face, "GaugeFace", "Panel", V(0, 0, 0), 2.4, 54, Detail.Outward)
		for i = 0, 10 do
			local turn = math.rad(-135 + i * 27)
			local along = CFrame.Angles(0, 0, turn) * V(0, 22, 0)
			lit(along + V(0, 0, 1.4), V(1.2, if i % 5 == 0 then 6 else 3.5, 0.5), turn)
		end
		local needle = math.rad(-48) -- past the red, where it stopped
		lit(CFrame.Angles(0, 0, needle) * V(0, 9, 0) + V(0, 0, 1.8), V(1.4, 20, 0.5), needle, 70)
		Detail.Round(face, "GaugeHub", "Rust", V(0, 0, 2), 2.4, 7, Detail.Outward)
		low = -30
	else
		face:trim("HeartArm", "Rust", V(0, 0, -30), V(12, 12, 36))
		for _, x in { -14, 14 } do
			face:trim("HeartPipe", "Rust", V(x, 26, -26), V(7, 7, 34))
		end
		face:trim("HeartBody", "Panel", V(0, 0, 0), V(46, 60, 26))
		for _, x in { -10, 10 } do
			lit(V(x, 0, 13.2), V(6, 48, 0.6), 0, if x > 0 then 70 else nil)
		end
		for i = -3, 3 do
			face:trim("HeartRib", "Rust", V(0, i * 8, 13.8), V(50, 2.4, 2))
		end
		for _, y in { -31, 31 } do
			face:trim("HeartCap", "Rust", V(0, y, 0), V(50, 3, 30))
		end
		low = -33
	end
	face:trim("LabelStrut", "Rust", V(0, low - 4, 0), V(3, 8, 2))
	face:trim("LabelBack", "Rust", V(0, low - 10, 0), V(40, 7, 2))
	Detail.sign(face, V(0, low - 10, 1.3), Vector2.new(36, 5), hall.sign, color)
end

-- door is where the way from the hall above arrives. Returns where the slide to the next one ends.
return function(layer: Instance, context, door: Vector3, hall): Vector3
	local chapter = Chapters[hall.chapter]
	local steps = Routes.of(hall)[1]
	local length = Routes.measure(steps)
	local ring = Routes.ringFor(steps) -- brings the last deck round to +Z, where the way down leaves
	local frame = CFrame.new(door.X, 0, door.Z + ring + PIER)
	local route = Instance.new("Folder")
	route.Name = "Route"
	route.Parent = layer
	local style = Styles.new(hall.chapter, spoke)
	local last = RouteBuilder.build(route, hall.name .. " ", frame, chapter.colors, style, RouteBuilder.spiral(ring, ring, length), steps, door.Y, context)
	local floor = last.Position.Y - 0.4
	local top = door.Y + 95

	local shell = Instance.new("Model")
	shell.Name = "WellShell"
	shell.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local below = Chapters[math.min(hall.chapter + 1, 4)].colors.main
	local kit = Kit.new(shell, frame, { main = hall.lamp or chapter.colors.main, accent = below })
	-- The pier that meets the first block, at its height
	local start = -ring - PIER
	kit:part("Pier", "Floor", Vector3.new(0, door.Y - 2.1, start + 84), Vector3.new(16, 4, 168))
	for i = 0, 3 do
		for _, side in { -1, 1 } do
			kit:glow(Vector3.new(side * 7.6, door.Y, start + 20 + i * 44), Vector3.new(0.4, 0.4, 20), if side == 1 then 34 else nil, chapter.colors.main)
		end
	end
	-- The way down leaves from the outer side of the last deck
	local width = steps[#steps].width
	local edge = Vector3.new(last.Position.X, floor, last.Position.Z + width / 2 + 14)
	kit:part("MouthDeck", "Floor", edge + Vector3.new(0, -2, -7.5), Vector3.new(30, 4, 15))
	local slope = CFrame.new(edge) * CFrame.Angles(math.atan2(Kit.ChuteDrop, Kit.ChuteRun), 0, 0) * CFrame.new(0, 12, 150)
	local inside = OverlapParams.new()
	inside.FilterType = Enum.RaycastFilterType.Include
	inside.FilterDescendantsInstances = { route }
	if #workspace:GetPartBoundsInBox(frame * slope, Vector3.new(38, 32, 270), inside) > 0 then
		table.insert(context.notes, `{hall.name}: the route crosses its own way down`)
	end
	kit:chute(edge)
	-- The core as far as anyone can make out its detail, and plain beyond that until the haze has it
	-- Even the near part has to be there from the hall above, a thousand studs before the rest of this one loads:
	-- so the tower's own block, or a spine inside the column, is always loaded with the far ends.
	local near = Void.NEAR
	local far = Kit.new(Void.far(layer), frame, kit.colors)
	local thick = if hall.core == "column" then 56 else 96
	local spine = if hall.core == "column" then 28 else 96
	Void.slab(far, "CoreNear", "Mega", Vector3.new(0, (top + floor) / 2, 0), Vector3.new(spine, top - floor + near * 2, spine), true)
	if hall.core == "column" then
		buildColumn(kit, top + near, floor - near, hall.seed, if hall.tended and not Halls.grey then tend(layer, frame, kit.colors, top, floor, door.Y, hall, route) else nil)
	else
		buildTower(layer, kit, frame, top + near, floor - near, hall)
	end
	local high, low = Void.top(door.Y, hall.chapter), floor - Void.reach(hall.chapter)
	if high > top + near then
		Void.slab(far, "CoreFar", "Mega", Vector3.new(0, (high + top + near) / 2, 0), Vector3.new(thick, high - top - near, thick), true)
	end
	Void.slab(far, "CoreFar", "Mega", Vector3.new(0, (floor - near + low) / 2, 0), Vector3.new(thick, floor - near - low, thick), true)
	if hall.pistons and not Halls.grey then
		buildPistons(kit, far, top, floor, high, low)
	end
	if hall.hanging and not Halls.grey then
		local random = Random.new(hall.seed)
		for i = 1, 12 do
			local angle = i / 12 * math.pi * 2 + 0.26
			-- There is no ceiling: each hangs from a jib out of the tower, held by a stay from higher up
			local out = Vector3.new(math.sin(angle), 0, math.cos(angle))
			local from, to = out * (spine / 2 - 2), out * 245
			local middle = (from + to) / 2 + Vector3.yAxis * (top + 5)
			kit:part("HangJib", "Rust", middle, Vector3.new(9, 10, (to - from).Magnitude), CFrame.lookAt(middle, to + Vector3.yAxis * (top + 5)).Rotation)
			Detail.Beam(kit, "HangStay", "Rust", from + Vector3.yAxis * (top + 150), out * 236 + Vector3.yAxis * (top + 10), 2.4)
			local model = Instance.new("Model")
			model.Name = "HangingTower" .. i
			Detail.hangingTower(Kit.new(model, frame, chapter.colors), Vector3.new(math.sin(angle) * 235, top, math.cos(angle) * 235),
				random:NextNumber(200, 620), random:NextNumber(24, 44), random)
			Mover.mark(model, frame * CFrame.new(math.sin(angle) * 235, top, math.cos(angle) * 235), { Sway = Vector3.new(0.012, 0, 0.012), Cycle = 9 + i, Phase = i * 0.3 })
			model.Parent = layer
		end
	end
	shell.Parent = layer
	if not Halls.grey then -- dressing for the second pass; the walls it stands on are the gorge's now
		buildMains(layer, frame, kit.colors, top, floor, hall, { route })
		if hall.piece then
			local spine = if hall.core == "column" then 40 else 70
			local model = Instance.new("Model")
			model.Name = "SetPiece"
			buildPiece(Kit.new(model, frame * CFrame.new(0, door.Y + 48, -spine) * CFrame.Angles(0, math.pi, 0), kit.colors), hall)
			model.Parent = layer
		end
		local function at(x: number, y: number, z: number): Vector3
			return frame * Vector3.new(x, door.Y + y, z)
		end
		Quest.lookout(layer, frame * CFrame.new(-5.5, door.Y - 0.1, start + 70) * CFrame.Angles(0, math.pi, 0), hall.name, hall.scope, chapter.colors.main, {
			{ at(-30, 30, -270), at(0, -10, 0) },
			{ at(-215, 10, -190), at(0, -110, 0) },
			{ at(-225, -210, 60), at(0, -260, 0) },
			{ at(-120, -430, 215), at(10, -230, 0) },
		})
		Quest.hatch(layer, frame, edge, hall.index, chapter.colors.accent)
		Detail.lighten(layer)
		-- On the deck before the hatch, where the player stands
		Quest.panel(layer, frame * CFrame.new(edge + Vector3.new(10.5, 0, -11)) * CFrame.Angles(0, math.pi, 0), hall.index, 3, chapter.colors.accent)
	end
	context.addNode(frame * (edge + Vector3.new(0, 6, -7)))
	context.addNode(frame * (edge + Vector3.new(0, -60, 110)))
	return frame * (edge + Vector3.new(0, -Kit.ChuteDrop, Kit.ChuteRun))
end
