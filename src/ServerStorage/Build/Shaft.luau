-- Chapter I, Last Light: a freight lift shaft 640 studs wide. A broken route runs down its walls, past the halls
-- it used to serve, to the one platform that can still be made to work.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Builders = require(script.Parent.Builders)
local Chapters = require(ReplicatedStorage.World.Chapters)
local Detail = require(script.Parent.Detail)
local Mover = require(script.Parent.Mover)
local Quest = require(script.Parent.Quest)
local Void = require(script.Parent.Void)

local HALF = 320
local SPAN = HALF * 2
-- The walls stop just below the roof: two surfaces at exactly the same height flicker.
local TOP, BOTTOM = -1, -881
local CHUNK = 440
local ROUTE_END = 580

-- Each side of the shaft is one stretch between checkpoints. Every pattern drops 210 studs.
local PATTERNS = {
	{ "brokenCatwalk", "swing", "abseil", "stairs", "wallRun", "ledges" },
	{ "stairs", "wallRun", "abseil", "brokenCatwalk", "ledges", "swing" },
	{ "swing", "ledges", "brokenCatwalk", "wallRun", "stairs", "abseil" },
	{ "wallRun", "brokenCatwalk", "ledges", "swing", "abseil", "stairs" },
}
local SIDES = 4
local FLOOR = -846
-- The lift waits over this well, and a service tunnel at its foot leads to the next place.
local WELL = Vector3.new(-285, FLOOR, -185)
local WELL_HALF = 15
local TUNNEL_HEIGHT = 44
-- The tunnel comes out beyond the shaft's far wall, so nothing lies under the shaft where its floor used to be
local DOORWAY = Vector3.new(WELL.X, FLOOR - Kit.ChuteDrop, HALF + 60)

local function sideFrame(side: number): CFrame
	return CFrame.Angles(0, -side * math.pi / 2, 0) * CFrame.new(-HALF, 0, -HALF)
end

local function newModel(name: string, persistent: boolean): Model
	local model = Instance.new("Model")
	model.Name = name
	if persistent then
		model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	end
	return model
end

local function buildShell(parent: Instance)
	local shell = newModel("Megastructure", true)
	for side = 0, 3 do
		local kit = Kit.new(shell, sideFrame(side))
		for low = BOTTOM, TOP - CHUNK, CHUNK do
			local middle = low + CHUNK / 2
			kit:part("Wall", "Mega", Vector3.new(SPAN / 2, middle, -40), Vector3.new(SPAN + 100, CHUNK, 20))
			for rib = 1, 4 do
				kit:part("Rib", "Mega", Vector3.new(rib * 128, middle - 0.6, -16), Vector3.new(34, CHUNK, 32))
			end
		end
		-- Bands and rows of tiny lit windows, so distance can be read
		for y = -650, -250, 200 do
			local colors = Chapters.at(y).colors
			kit:part("Band", "Mega", Vector3.new(SPAN / 2, y + side % 2 * 0.7, -22), Vector3.new(SPAN + 60, 46, 20))
			for i = 1, 14 do
				if (i * 7 + y / 100 + side * 3) % 5 < 3 then
					kit:glow(Vector3.new(i * 43, y + (i % 3) * 9 - 9, -11.8), Vector3.new(2.5, 4, 0.4), nil,
						if i % 3 == 0 then colors.accent else colors.main)
				end
			end
		end
	end

	local world = Kit.new(shell, CFrame.identity)
	for low = BOTTOM, TOP - CHUNK, CHUNK do
		local middle = low + CHUNK / 2
		world:part("Core", "Mega", Vector3.new(0, middle, 0), Vector3.new(130, CHUNK, 130))
		for _, corner in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do
			world:pipe(Vector3.new(corner[1] * 82, middle, corner[2] * 82), CHUNK, 30,
				CFrame.Angles(0, 0, math.rad(90)), "Mega")
		end
	end
	-- The collars turn a quarter in every tremor
	for i, y in { -780, -520, -260 } do
		local collar = Mover.new(world, "TurningCollar", Vector3.new(0, y, 0), { Turn = Vector3.new(0, if i == 2 then -math.pi / 2 else math.pi / 2, 0) }, true)
		collar:part("Collar", "Mega", Vector3.new(0, y, 0), Vector3.new(170, 24, 170))
		for side = 0, 3 do
			local turn = CFrame.Angles(0, side * math.pi / 2, 0)
			collar:trim("CollarGroove", "Dark", Vector3.new(0, y, 0) + turn * Vector3.new(0, 0, 84.9), Vector3.new(150, 5, 1), turn)
			collar:glow(Vector3.new(0, y - 7, 0) + turn * Vector3.new(50, 0, 85), Vector3.new(26, 1.4, 0.6), nil, Chapters.at(y).colors.main).CFrame *= turn
		end
	end
	-- There is no floor: walls, ribs, core and pipes go on down until the haze has them. The tunnel to the first
	-- warren goes out through the +Z wall, which is side 2; its x there is HALF - WELL.X.
	local far = Void.far(parent)
	local deep = FLOOR - Void.reach(1)
	local middle, tall = (BOTTOM + deep) / 2, BOTTOM - deep
	local tunnel = FLOOR - Kit.ChuteDrop
	for side = 0, 3 do
		local kit = Kit.new(far, sideFrame(side))
		local centre, size = Vector3.new(SPAN / 2, middle, -40), Vector3.new(SPAN + 100, tall, 20)
		if side == 2 then
			local x = HALF - WELL.X
			Void.holed(kit, "WallFar", "Mega", centre, size, { x - 21, x + 21, tunnel - 9, tunnel + TUNNEL_HEIGHT + 4 })
		else
			Void.slab(kit, "WallFar", "Mega", centre, size, true)
		end
		for rib = 1, 4 do
			Void.slab(kit, "RibFar", "Mega", Vector3.new(rib * 128, middle - 0.6, -16), Vector3.new(34, tall, 32), true)
		end
	end
	local core = Kit.new(far, CFrame.identity)
	Void.slab(core, "CoreFar", "Mega", Vector3.new(0, middle, 0), Vector3.new(130, tall, 130), true)
	local count, piece = Void.chunks(tall, Void.MAX)
	for i = 1, count do
		for _, corner in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do
			core:pipe(Vector3.new(corner[1] * 82, BOTTOM - (i - 0.5) * piece, corner[2] * 82), piece, 30 - i % 2 * 0.2, CFrame.Angles(0, 0, math.rad(90)), "Mega")
		end
	end
	shell.Parent = parent
	return shell
end

-- Colossal bridges from the core to the walls, lowered until they clear the route.
local function buildBridges(shell: Instance, routeParts: { Instance })
	local world = Kit.new(shell, CFrame.identity)
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = routeParts
	for i, y in { -230, -520 } do
		local alongX = i % 2 == 0
		local offset = if i % 4 < 2 then 170 else -170
		local size = if alongX then Vector3.new(SPAN + 60, 70, 56) else Vector3.new(56, 70, SPAN + 60)
		local centre = if alongX then Vector3.new(0, y, offset) else Vector3.new(offset, y, 0)
		for _ = 1, 24 do
			if #workspace:GetPartBoundsInBox(CFrame.new(centre), size + Vector3.new(24, 36, 24), overlap) == 0 then
				break
			end
			centre -= Vector3.yAxis * 12
		end
		y = centre.Y
		world:part("Bridge", "Mega", centre, size)
		for j = -5, 5 do
			local along = j * 55
			local spot = if alongX then Vector3.new(along, y - 12, offset - math.sign(offset) * 28.2)
				else Vector3.new(offset - math.sign(offset) * 28.2, y - 12, along)
			world:glow(spot, Vector3.new(2.5, 4, 2.5), nil, Chapters.at(y).colors.main)
		end
		-- A freight train the size of a street shuttles across, short of the walls where the route runs
		local along = if alongX then Vector3.xAxis else Vector3.zAxis
		local start = Vector3.new(centre.X, y + 35, centre.Z) - along * 170
		local train = Mover.new(Kit.new(world.parent, world.frame, Chapters.at(y).colors), "Freight", start, { Drift = along * 340, Cycle = 46, Phase = i * 0.3 }, true)
		for car = -1, 1 do
			local at = start + along * car * 33
			local function box(name: string, surface: string, up: number, size: Vector3)
				train:trim(name, surface, at + Vector3.yAxis * up, if alongX then size else Vector3.new(size.Z, size.Y, size.X))
			end
			box("FreightBogie", "Dark", 2, Vector3.new(24, 4, 22))
			box("FreightCar", if car == 0 then "Panel" else "Rust", 16, Vector3.new(30, 24, 30))
			box("FreightRib", "Rust", 16.4, Vector3.new(4, 26, 32))
			box("FreightRoof", "Deck", 29, Vector3.new(26, 2, 26))
		end
		for _, side in { -1, 1 } do
			train:glow(start + along * side * 48.4 + Vector3.yAxis * 12, if alongX then Vector3.new(0.6, 3, 14) else Vector3.new(14, 3, 0.6), 60)
		end
	end
	-- Slack cables across the void
	for i = 1, 4 do
		local y = -20 - i * 165
		local angle = i * 1.9
		local from = Vector3.new(math.cos(angle) * 70, y, math.sin(angle) * 70)
		local to = Vector3.new(math.cos(angle + 0.5) * 330, y + 150, math.sin(angle + 0.5) * 330)
		world:wire(from, to).Size = Vector3.new(1.6, 1.6, (to - from).Magnitude)
	end
end

-- The top of the world: an endless concrete plain of towers at sunset, with the shaft cut into it.
local function buildRoof(parent: Instance)
	local roof = newModel("Roof", true)
	local kit = Kit.new(roof, CFrame.identity, Chapters[1].colors)
	local inner, outer = HALF + 32, 1500
	local width, middle = outer - inner, (outer + inner) / 2
	for _, sign in { -1, 1 } do
		kit:part("Plain", "Mega", Vector3.new(0, -20, sign * middle), Vector3.new(outer * 2, 40, width))
		kit:part("Plain", "Mega", Vector3.new(sign * middle, -20, 0), Vector3.new(width, 40, inner * 2))
	end
	-- The core rises through the opening as the tallest thing in sight
	kit:part("Spire", "Mega", Vector3.new(0, 350, 0), Vector3.new(130, 700, 130))
	kit:part("Spire", "Mega", Vector3.new(0, 860, 0), Vector3.new(70, 320, 70))
	for y = 120, 680, 140 do
		kit:part("Collar", "Mega", Vector3.new(0, y, 0), Vector3.new(170, 16, 170))
	end
	-- An avenue of ribs leads from the spawn to the edge
	for z = -720, -400, 80 do
		for _, x in { -335, -235 } do
			kit:part("AvenueRib", "Broken", Vector3.new(x, 34, z), Vector3.new(10, 68, 16))
			kit:glow(Vector3.new(x + (if x < -285 then 5.2 else -5.2), 7, z), Vector3.new(0.4, 10, 1), 34)
		end
	end
	-- Towers, kept clear of the avenue and of the shaft
	local random = Random.new(7)
	local placed = 0
	while placed < 46 do
		local x, z = random:NextNumber(-1400, 1400), random:NextNumber(-1400, 1400)
		local footprint = random:NextNumber(50, 190)
		local clearShaft = math.max(math.abs(x), math.abs(z)) > inner + footprint / 2 + 40
		local clearAvenue = math.abs(x + 285) > footprint / 2 + 90 or z > 0
		if clearShaft and clearAvenue then
			placed += 1
			local height = random:NextNumber(60, 620)
			kit:part("Tower", "Mega", Vector3.new(x, height / 2, z), Vector3.new(footprint, height, footprint))
			Detail.bands(kit, Vector3.new(x, height / 2, z), Vector3.new(footprint, height, footprint), math.clamp(math.floor(height / 90), 1, 5), random)
			if random:NextNumber() < 0.5 then
				kit:part("TowerTop", "Mega", Vector3.new(x, height + 50, z), Vector3.new(footprint * 0.4, 100, footprint * 0.3))
			end
			for i = 1, 3 do
				kit:glow(Vector3.new(x + i * 9 - 18, random:NextNumber(0.2, 0.9) * height, z),
					Vector3.new(2.5, 4, footprint + 1.6))
			end
		end
	end
	-- Giants beyond the edge of the plain
	for i = 1, 16 do
		local angle = i / 16 * math.pi * 2
		local height = random:NextNumber(900, 1900)
		-- Every third one is still being built: it rises in one tremor and sinks in the next
		local x, z = math.cos(angle) * 2500, math.sin(angle) * 2500
		-- The gorge lies under some of them: those stand on its lid and keep still, or they would hang down into it
		local over = z > 0 and math.abs(x - WELL.X) < Void.WIDE + 260
		local horizon = if i % 3 == 0 and not over then Mover.new(kit, "RisingTower", Vector3.zero, { Shift = Vector3.yAxis * 170 }, true) else kit
		local foot = if over then Void.LID + 30 else -300
		horizon:part("Giant", "Mega", Vector3.new(x, height / 2 + foot, z),
			Vector3.new(random:NextNumber(160, 420), height, random:NextNumber(160, 420)))
	end
	-- The first hook, in view and in reach from the spawn and over nothing that can kill: a lit girder on two posts
	-- across a ditch six studs deep between two plinths. Swing over it, or drop in and climb out. Before this the
	-- nearest hold was a builder 480 studs on, and the first steel by the first pad hangs over the void.
	local practice = -698 -- z of the girder; the spawn is at z -760, facing +z down the avenue
	for _, z in { practice - 24, practice + 24 } do
		kit:part("Plinth", "Deck", Vector3.new(-285, 3, z), Vector3.new(36, 6, 24))
	end
	for _, z in { practice - 39, practice + 39 } do
		kit:part("PlinthStep", "Deck", Vector3.new(-285, 1.5, z), Vector3.new(36, 3, 6))
	end
	kit:part("DitchStep", "Deck", Vector3.new(-285, 1.5, practice + 10), Vector3.new(10, 3, 4)) -- the way out of the ditch
	for _, x in { -309, -261 } do
		kit:part("GirderPost", "Rust", Vector3.new(x, 17, practice), Vector3.new(2.4, 34, 2.4))
	end
	kit:part("SwingGirder", "Rust", Vector3.new(-285, 34, practice), Vector3.new(50, 2.4, 2.4))
	kit:glow(Vector3.new(-285, 32.6, practice), Vector3.new(44, 0.4, 1.2), 40)
	for _, spot in { Vector3.new(-372, 0, -640), Vector3.new(-198, 0, -480) } do
		kit:part("Shed", "Broken", spot + Vector3.new(0, 7, 0), Vector3.new(26, 14, 18))
		kit:door(spot.X, 0, spot.Z + 9.2)
	end
	-- A gantry over the avenue says what the hole is
	local gantry = Kit.new(roof, CFrame.new(-285, 0, -408) * CFrame.Angles(0, math.pi, 0), Chapters[1].colors)
	Detail.truss(gantry, Vector3.new(-52, 60, 0), Vector3.new(52, 60, 0), 7)
	Detail.sign(gantry, Vector3.new(0, 60, 4.5), Vector2.new(84, 9), "FREIGHT LIFT 7  -  OUT OF SERVICE")
	for i = 1, 2 do
		local lamp = Mover.new(kit, "SkyLight", Vector3.new(0, 900, 0), { Sway = Vector3.new(0.1, 0.9, 0.1), Cycle = 34 + i * 9, Phase = i * 0.4 }, true)
		local out = if i == 1 then -1 else 1
		Mover.searchlight(lamp, Vector3.new(out * 36, 900, -36), Vector3.new(out * 420, 760, -900), 210, Chapters[1].colors.main)
	end
	roof.Parent = parent
end

-- Returns the final height and, per stretch, the walking height at points along it.
local function buildRoute(parent: Instance, context): (number, { any })
	local y = 0
	local profiles = {}
	for side = 0, SIDES - 1 do
		local model = newModel("Stretch" .. side + 1, false)
		local chapter = Chapters.at(y - 20)
		local kit = Kit.new(model, sideFrame(side), chapter.colors)
		kit:corner(y, side + 1)
		context.addSpot(side + 1, kit.frame * Vector3.new(35, y + 4, 28))
		local profile = { { x = 0, y = y } }
		table.insert(profiles, profile)
		if side == 0 then
			-- Join the roof to the first deck, replacing the corner's door block
			for _, part in model:GetChildren() do
				if part.Name == "DoorBlock" or part.Name == "Door" or part.Name == "DoorFrame" then
					part:Destroy()
				end
			end
			kit:part("Threshold", "Floor", Vector3.new(35, -3, -21), Vector3.new(50, 6, 22))
		end
		local x = 60
		for index, piece in PATTERNS[side % #PATTERNS + 1] do
			if piece == "brokenCatwalk" then
				x, y = kit:brokenCatwalk(x, y, 70)
			elseif piece == "swing" then
				x, y = kit:catwalk(x, y, 14)
				x, y = kit:swing(x, y, 90)
				x, y = kit:catwalk(x, y, 18)
			elseif piece == "wallRun" then
				x, y = kit:catwalk(x, y, 22)
				x, y = kit:wallRun(x, y)
				x, y = kit:catwalk(x, y, 16)
			else
				x, y = kit[piece](kit, x, y)
			end
			if piece == "abseil" and side < 3 then
				local spot = Vector3.new(x - 4, y, 12)
				Quest.item(parent, kit.frame * CFrame.new(spot), "fuse", 1, side + 1, Chapters[1].colors.main, kit.frame * (spot + Vector3.new(0, 4, 7)))
			end
			table.insert(profile, { x = x, y = y })
			context.addNode(kit.frame * Vector3.new(x, y + 6, 33))
			-- These two pieces bring their own light
			if index % 2 == 0 and piece ~= "abseil" and piece ~= "ledges" then
				kit:lamp(x - 6, y)
			end
		end
		if x < ROUTE_END then
			x, y = kit:catwalk(x, y, ROUTE_END - x)
		end
		context.addNode(sideFrame(side + 1) * Vector3.new(35, y + 6, 34))
		model.Parent = parent
		task.wait()
	end
	return y, profiles
end

local function heightAt(profile, x: number): number
	local y = profile[1].y
	for _, sample in profile do
		if sample.x <= x then
			y = sample.y
		end
	end
	return y
end

-- Wires, hanging weights and pipes: more to hook, and lines that reward leaving the path.
local function buildRigging(parent: Instance, profiles: { any })
	for index, profile in profiles do
		local side = index - 1
		local model = newModel("Rigging" .. index, false)
		local kit = Kit.new(model, sideFrame(side), Chapters.at(profile[1].y - 20).colors)
		for i, x in { 105, 265, 425 } do
			local from = heightAt(profile, x) + 36
			local to = math.min(heightAt(profile, x + 85) + 32, from - 20)
			if not (index == 2 and i == 3) then -- the second stretch ends in a swing, whose beam is in the way
				kit:arm(x, from, 54)
				kit:arm(x + 85, to, 54)
				kit:wire(Vector3.new(x, from - 1.4, 52), Vector3.new(x + 85, to - 1.4, 52))
			end
			kit:hangingHook(x + 50, heightAt(profile, x + 50) + 14 + i * 5, 72 + i * 9, 46)
		end
		for _, x in { 90, 335 } do
			kit:pipe(Vector3.new(x, heightAt(profile, x) - 10, 12), 130, 6, CFrame.Angles(0, 0, math.rad(90)))
		end
		if index == 1 then
			-- Something lit to hook within a few steps of the first pad, where the hook lesson first speaks
			kit:hangingHook(76, heightAt(profile, 76) + 16, 44, 30)
		end
		model.Parent = parent
		task.wait()
	end
end

local function buildBuilders(parent: Instance)
	local up = Vector3.yAxis
	local function onCore(normal: Vector3, low: number, high: number): CFrame
		return CFrame.fromMatrix(normal * 65 + up * (low + high) / 2, up:Cross(normal), normal, -up)
	end
	Builders.add(parent, "Builder1", onCore(Vector3.zAxis, -520, -90), 430, 0.8, 11)
	Builders.add(parent, "Builder2", onCore(Vector3.xAxis, -800, -380), 420, 0.8, 13)
	-- A small one crosses the end of the avenue, right where the player reaches the edge
	Builders.add(parent, "BuilderRoof", CFrame.new(0, 0, -372) * CFrame.Angles(0, math.rad(90), 0), 660, 0.4, 14)
end

-- The well the lift runs in, and the tunnel to the pumps: machinery both sides, light through diamond windows.
local function buildWell(world)
	local x, top, bottom = WELL.X, FLOOR - 40, FLOOR - Kit.ChuteDrop
	local north, south = WELL.Z - WELL_HALF, WELL.Z + WELL_HALF
	local function wall(position: Vector3, size: Vector3)
		world:part("WellWall", "Panel", position, size)
	end
	for _, side in { -1, 1 } do
		wall(Vector3.new(x + side * 17, (top + bottom) / 2, WELL.Z), Vector3.new(4, top - bottom, 38))
		world:trim("WellRail", "Rust", Vector3.new(x + side * 14.7, (FLOOR + bottom) / 2, WELL.Z), Vector3.new(0.6, FLOOR - bottom, 2))
		wall(Vector3.new(x + side * 17, bottom + TUNNEL_HEIGHT / 2, (south + DOORWAY.Z + 4) / 2), Vector3.new(4, TUNNEL_HEIGHT, DOORWAY.Z - 4 - south))
	end
	wall(Vector3.new(x, (top + bottom) / 2, north - 2), Vector3.new(30, top - bottom, 4))
	wall(Vector3.new(x, (top + bottom + TUNNEL_HEIGHT) / 2, south + 2), Vector3.new(30, top - bottom - TUNNEL_HEIGHT, 4))
	for i = 1, 6 do
		world:glow(Vector3.new(x, bottom + TUNNEL_HEIGHT + i * 14, south - 0.2), Vector3.new(18, 0.8, 0.4), if i % 2 == 0 then 30 else nil,
			world.colors.main)
	end
	-- The floor runs on under the next place's doorway
	world:part("TunnelFloor", "Floor", Vector3.new(x, bottom - 4.4, (north + DOORWAY.Z) / 2), Vector3.new(38, 8, DOORWAY.Z - north))
	world:part("TunnelRoof", "Panel", Vector3.new(x, bottom + TUNNEL_HEIGHT + 2, (south + DOORWAY.Z + 4) / 2), Vector3.new(38, 4, DOORWAY.Z - 4 - south))
	local random = Random.new(12)
	local bays = math.floor((DOORWAY.Z - 4 - south - 14) / 30)
	for i = 0, bays do
		local z = south + 14 + i * 30
		for _, side in { -1, 1 } do
			world:part("TunnelColumn", "Rust", Vector3.new(x + side * 13, bottom + TUNNEL_HEIGHT / 2, z), Vector3.new(4, TUNNEL_HEIGHT, 6))
			Detail.Round(world, "ColumnDrum", "Panel", Vector3.new(x + side * 12.4, bottom + 12 + i % 3 * 8, z), 9, 7, Detail.Upright)
			Detail.Round(world, "ColumnPipe", "Rust", Vector3.new(x + side * 12, bottom + TUNNEL_HEIGHT / 2, z + 5), TUNNEL_HEIGHT, 2.2, Detail.Upright)
		end
		-- Diamond windows throw light across the floor
		if i < bays then
			local side = if i % 2 == 0 then -1 else 1
			local window = world:glow(Vector3.new(x + side * 14.8, bottom + 22, z + 15), Vector3.new(0.4, 11, 11), nil, world.colors.main)
			window.CFrame *= CFrame.Angles(math.rad(45), 0, 0)
			local beam = Instance.new("SpotLight")
			beam.Face = if side < 0 then Enum.NormalId.Right else Enum.NormalId.Left
			beam.Angle, beam.Range, beam.Brightness, beam.Color = 80, 50, 3, window.Color
			beam.Parent = window
			world:sag(Vector3.new(x - 14, bottom + 41, z), Vector3.new(x + 14, bottom + 39, z + 24), random:NextNumber(5, 11), 1.8)
			world:sag(Vector3.new(x + 13, bottom + 42, z + 4), Vector3.new(x - 12, bottom + 40, z + 27), random:NextNumber(4, 9), 1.1)
		end
	end
	Detail.sign(Kit.new(world.parent, CFrame.new(x, 0, south) * CFrame.Angles(0, math.pi, 0), world.colors), Vector3.new(0, bottom + TUNNEL_HEIGHT - 5, -158),
		Vector2.new(22, 4), "COOLANT PUMPS >")
end

-- What the shaft was for: a hall at every level, lift cars stuck on the core, and the gear that moved them.
local function buildHalls(parent: Instance, routeParts: { Instance })
	local random = Random.new(31)
	local uses = { "liftHall", "arcade", "windows", "stairs", "pipes", "arcade", "louvres" }
	for side = 0, 3 do
		local cornerY = -210 * side
		local function blocked(x: number, y: number, _w: number, h: number): boolean
			return x < 128 and cornerY + 40 > y and cornerY - 20 < y + h
		end
		for row, span in { { -222, -22 }, { -422, -278 }, { -622, -478 }, { -838, -678 } } do
			local colors = Chapters.at(span[2]).colors
			Detail.facade(parent, sideFrame(side), colors, { x0 = 0, x1 = SPAN, y0 = span[1], y1 = span[2], columns = 5, rows = 1, inset = 18.5, z = Kit.WallZ, seed = side * 3 + row },
				uses, random, blocked, function(x: number, y: number): string
					return `LIFT {side + 4}  LEVEL {4000 - math.floor(-y / 12) * 10 - x // 128}`
				end)
		end
	end

	local gear = newModel("LiftGear", true)
	local colors = Chapters[1].colors
	for side = 0, 3 do
		-- +Z looks out from this face of the core
		local kit = Kit.new(gear, CFrame.Angles(0, side * math.pi / 2, 0), colors)
		for _, x in { -44, 44 } do
			kit:trim("GuideRail", "Rust", Vector3.new(x, (TOP + BOTTOM) / 2, 67), Vector3.new(5, TOP - BOTTOM, 5))
		end
		if side >= 2 then -- the Builders walk the other two faces
			local y = if side == 2 then -190 else -455
			-- Lift 7's twin still runs, empty. The other hangs jammed, and drops a little whenever the city moves.
			local runs = side == 2
			local car = Mover.new(kit, "LiftCar" .. side, Vector3.new(0, y, 82), if runs then { Drift = Vector3.yAxis * 130, Cycle = 38 } else { Shift = Vector3.yAxis * -17 })
			local weight = Mover.new(kit, "Counterweight" .. side, Vector3.new(0, y - 216, 76), if runs then { Drift = Vector3.yAxis * -62, Cycle = 38 } else { Shift = Vector3.yAxis * 8 })
			car:trim("LiftCarDark", "Dark", Vector3.new(0, y, 82), Vector3.new(76, 46, 22))
			for _, up in { -1, 0, 1 } do
				car:trim("LiftCar", "Rust", Vector3.new(0, y + up * 21, 82), Vector3.new(80, if up == 0 then 3 else 9, 27))
			end
			for _, x in { -36, -12, 12, 36 } do
				car:trim("LiftCarRib", "Rust", Vector3.new(x, y, 82), Vector3.new(4, 48, 28))
			end
			car:glow(Vector3.new(24, y - 10, 93.4), Vector3.new(16, 12, 0.6), 60, colors.main)
			Detail.sign(car, Vector3.new(0, y + 21, 96), Vector2.new(60, 7), if side == 2 then "7   FREIGHT   90 000 T" else "7   OUT OF SERVICE")
			for _, x in { -30, -10, 10, 30 } do
				kit:trim("HoistCable", "Rust", Vector3.new(x, (y + 24 + 70) / 2, 82), Vector3.new(1.4, 46 - y, 1.4))
			end
			-- The counterweight hangs lower down the same face
			for i = 0, 4 do
				weight:trim("Counterweight", if i % 2 == 0 then "Panel" else "Rust", Vector3.new(0, y - 190 - i * 13, 76), Vector3.new(34, 12, 16))
			end
			for _, x in { -12, 12 } do
				kit:trim("HoistCable", "Rust", Vector3.new(x, y - 103, 70), Vector3.new(1.2, 160, 1.2))
			end
			-- Winding wheels above the roof
			local wheels = Mover.new(kit, "Sheaves", Vector3.new(0, 84, 110), if runs then { Spin = Vector3.new(0.35, 0, 0) } else { Turn = Vector3.new(0.5, 0, 0) }, true)
			for _, x in { -20, 20 } do
				local centre = Vector3.new(x, 84, 110)
				Detail.Round(wheels, "Sheave", "Rust", centre, 7, 84, CFrame.identity)
				Detail.Round(wheels, "SheaveRim", "Panel", centre, 4, 92, CFrame.identity)
				Detail.Round(wheels, "SheaveHub", "Panel", centre, 12, 20, CFrame.identity)
				for spoke = 1, 4 do
					wheels:trim("SheaveSpoke", "Panel", centre, Vector3.new(8 + spoke * 0.4, 80, 7), CFrame.Angles(spoke * math.pi / 4, 0, 0))
				end
			end
			for _, x in { -32, 0, 32 } do
				Detail.truss(kit, Vector3.new(x, 100, 64), Vector3.new(x, 84, 122), 8)
			end
		end
	end
	gear.Parent = parent

	-- Stone bridges from the core to the halls, where the route leaves room
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = routeParts
	for i, y in { -150, -330, -420, -600, -700 } do
		local direction = CFrame.Angles(0, i * math.pi / 2, 0) * Vector3.zAxis
		local across = CFrame.Angles(0, i * math.pi / 2, 0) * Vector3.xAxis * (if i % 2 == 0 then 96 else -96)
		for _ = 1, 10 do
			local from, to = direction * 60 + across + Vector3.yAxis * y, direction * 326 + across + Vector3.yAxis * y
			local middle = CFrame.lookAt((from + to) / 2 - Vector3.yAxis * 16, to - Vector3.yAxis * 16)
			if #workspace:GetPartBoundsInBox(middle, Vector3.new(60, 90, 266), overlap) == 0 then
				local model = newModel("ArchBridge" .. i, true)
				Detail.archBridge(Kit.new(model, CFrame.identity, colors), from, to, 20, 44)
				model.Parent = parent
				break
			end
			y -= 14
		end
	end
end

-- context: { nodes, spots, addNode, addSpot }. Returns where the next place's doorway is.
return function(layer: Instance, context): Vector3
	local shell = buildShell(layer)
	task.wait()
	buildRoof(layer)
	for _, z in { -640, -520, -400, -300 } do
		context.addNode(Vector3.new(-285, 7, z))
	end
	local endY, profiles = buildRoute(layer, context)

	local last = newModel("ShaftBottom", true)
	local kit = Kit.new(last, sideFrame(SIDES), Chapters[1].colors)
	kit:corner(endY, SIDES + 1)
	context.addSpot(SIDES + 1, kit.frame * Vector3.new(35, endY + 4, 28))
	local world = Kit.new(last, CFrame.identity, { main = Chapters[1].colors.main, accent = Chapters[2].colors.main })
	-- No floor: a collar round the head of the lift's well, and a gangway to it from the last corner
	for _, side in { -1, 1 } do
		world:part("WellHead", "Floor", WELL + Vector3.new(side * 25, -20, 0), Vector3.new(20, 40, 70))
		world:part("WellHead", "Floor", WELL + Vector3.new(0, -20, side * 25), Vector3.new(30, 40, 20))
	end
	world:part("Gangway", "Floor", WELL + Vector3.new(0, -3, -55), Vector3.new(38, 6, 40))
	buildWell(world)
	last.Parent = layer
	Quest.lift(layer, WELL, Kit.ChuteDrop, 1, Chapters[1].colors.main)
	Quest.panel(layer, CFrame.new(WELL + Vector3.new(22, 0, -20)) * CFrame.Angles(0, math.pi, 0), 1, 3, Chapters[1].colors.main)
	Quest.remnant(layer, CFrame.new(WELL + Vector3.new(-21, 0, -22)), "liftman", Chapters[1].colors.accent)
	Quest.remnant(layer, CFrame.new(-258, 0, -455) * CFrame.Angles(0, 0.5, 0), "edge", Chapters[1].colors.accent)
	Quest.lookout(layer, CFrame.new(-322, 0, -358) * CFrame.Angles(0, math.pi, 0), "FREIGHT LIFT 7",
		"It carried ninety thousand tonnes a day, for a city that forgot what it was building.", Chapters[1].colors.main, {
			{ Vector3.new(-300, 24, -400), Vector3.new(0, 90, 0) },
			{ Vector3.new(-215, 150, -330), Vector3.new(0, 70, 0) },
			{ Vector3.new(-215, 40, -215), Vector3.new(0, -160, 20) },
			{ Vector3.new(-225, -90, -190), Vector3.new(60, -430, 60) },
		})
	Quest.lookout(layer, sideFrame(2) * CFrame.new(54, -420, 50) * CFrame.Angles(0, math.pi, 0), "THE ARRIVAL HALLS",
		"Every door was a street once. People were born on level 3900 and never saw 3890.", Chapters[1].colors.main, {
			{ Vector3.new(215, -395, 205), Vector3.new(0, -440, 0) },
			{ Vector3.new(60, -370, 240), Vector3.new(-160, -400, -60) },
			{ Vector3.new(-170, -420, 215), Vector3.new(-60, -470, -300) },
			{ Vector3.new(-240, -520, 60), Vector3.new(40, -380, -120) },
		})
	context.addNode(WELL + Vector3.new(0, 6, 0))
	context.addNode(WELL + Vector3.new(0, 6 - Kit.ChuteDrop, 70))
	context.addNode(WELL + Vector3.new(0, 6 - Kit.ChuteDrop, 150))

	local routeParts = {}
	for _, model in layer:GetChildren() do
		if model:IsA("Model") and model ~= shell then
			table.insert(routeParts, model)
		end
	end
	buildBridges(shell, routeParts)
	buildRigging(layer, profiles)
	buildBuilders(layer)
	buildHalls(layer, routeParts)
	return DOORWAY
end
