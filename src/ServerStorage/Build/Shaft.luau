-- Chapter I, Last Light: from a sunset roof down a 640-stud-wide shaft, by a broken route along its walls.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Builders = require(script.Parent.Builders)
local Chapters = require(ReplicatedStorage.World.Chapters)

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
local CHUTE = Vector3.new(-285, FLOOR, -200)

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
	for y = -780, -260, 260 do
		world:part("Collar", "Mega", Vector3.new(0, y, 0), Vector3.new(170, 24, 170))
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
			kit:part("Tower", "Mega", Vector3.new(x, height / 2, z), Vector3.new(footprint, height, footprint * random:NextNumber(0.5, 1.2)))
			if random:NextNumber() < 0.5 then
				kit:part("TowerTop", "Mega", Vector3.new(x, height + 50, z), Vector3.new(footprint * 0.4, 100, footprint * 0.3))
			end
			for i = 1, 3 do
				kit:glow(Vector3.new(x + i * 9 - 18, random:NextNumber(0.2, 0.9) * height, z),
					Vector3.new(2.5, 4, footprint * 1.21))
			end
		end
	end
	-- Giants beyond the edge of the plain
	for i = 1, 16 do
		local angle = i / 16 * math.pi * 2
		local height = random:NextNumber(900, 1900)
		kit:part("Giant", "Mega", Vector3.new(math.cos(angle) * 2500, height / 2 - 300, math.sin(angle) * 2500),
			Vector3.new(random:NextNumber(160, 420), height, random:NextNumber(160, 420)))
	end
	for _, spot in { Vector3.new(-372, 0, -640), Vector3.new(-198, 0, -480) } do
		kit:part("Shed", "Broken", spot + Vector3.new(0, 7, 0), Vector3.new(26, 14, 18))
		kit:door(spot.X, 0, spot.Z + 9.2)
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
		-- The long way down: a wire that cuts the corner to the next stretch
		local nextProfile = profiles[index + 1]
		if nextProfile then
			local from = Vector3.new(415, heightAt(profile, 415) + 26, 62)
			local nextLocal = Vector3.new(250, heightAt(nextProfile, 250) + 22, 62)
			kit:arm(415, from.Y + 1.6, 64)
			Kit.new(model, sideFrame(side + 1)):arm(250, nextLocal.Y + 1.6, 64)
			kit:wire(from, kit.frame:PointToObjectSpace(sideFrame(side + 1) * nextLocal))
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
	world:holedFloor(FLOOR, 40, Vector2.new(350, 350), { CHUTE.X - 15, CHUTE.X + 15, CHUTE.Z, CHUTE.Z + Kit.HoleLength })
	world:chute(CHUTE)
	last.Parent = layer
	context.addNode(CHUTE + Vector3.new(0, 6, -20))
	context.addNode(CHUTE + Vector3.new(0, -60, 110))

	local routeParts = {}
	for _, model in layer:GetChildren() do
		if model:IsA("Model") and model ~= shell then
			table.insert(routeParts, model)
		end
	end
	buildBridges(shell, routeParts)
	buildRigging(layer, profiles)
	buildBuilders(layer)
	return CHUTE + Vector3.new(0, -Kit.ChuteDrop, Kit.ChuteRun)
end
