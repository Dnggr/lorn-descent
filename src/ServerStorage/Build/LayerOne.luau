-- Layer one, "The Drop": from a sunset roof down a 640-stud-wide shaft, by a broken route along its walls.
-- Run in Edit mode: require(game.ServerStorage.Build.LayerOne)()
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Kit = require(script.Parent.Kit)
local Chapters = require(ReplicatedStorage.World.Chapters)

local HALF = 320
local SPAN = HALF * 2
local TOP, BOTTOM = 0, -2800
local CHUNK = 700
local ROUTE_END = 580

-- Each side of the shaft is one stretch between checkpoints. Every pattern drops 208 studs.
local PATTERNS = {
	{ "brokenCatwalk", "swing", "abseil", "stairs", "wallRun", "climbDown" },
	{ "stairs", "wallRun", "abseil", "brokenCatwalk", "climbDown", "swing" },
	{ "swing", "climbDown", "brokenCatwalk", "wallRun", "stairs", "abseil" },
	{ "wallRun", "brokenCatwalk", "climbDown", "swing", "abseil", "stairs" },
}
local SIDES = 8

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
				kit:part("Rib", "Mega", Vector3.new(rib * 128, middle, -16), Vector3.new(34, CHUNK, 32))
			end
		end
		-- Bands and rows of tiny lit windows, so distance can be read
		for y = -2600, -200, 400 do
			local colors = Chapters.at(y).colors
			kit:part("Band", "Mega", Vector3.new(SPAN / 2, y, -22), Vector3.new(SPAN + 60, 46, 20))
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
	for y = -2350, TOP, 310 do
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
	for i, y in { -230, -610, -980, -1330, -1720, -2100 } do
		local alongX = i % 2 == 0
		local offset = if i % 4 < 2 then 170 else -170
		local size = if alongX then Vector3.new(SPAN + 60, 70, 56) else Vector3.new(56, 70, SPAN + 60)
		local centre = if alongX then Vector3.new(0, y, offset) else Vector3.new(offset, y, 0)
		for _ = 1, 40 do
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
	for i = 1, 14 do
		local y = -20 - i * 165
		local angle = i * 1.9
		local from = Vector3.new(math.cos(angle) * 70, y, math.sin(angle) * 70)
		local to = Vector3.new(math.cos(angle + 0.5) * 330, y + 150, math.sin(angle + 0.5) * 330)
		local cable = world:trim("Cable", "Rust", Vector3.zero, Vector3.new(2, 2, (to - from).Magnitude))
		cable.CFrame = CFrame.lookAt((from + to) / 2, to)
	end
end

-- The top of the world: an endless concrete plain of towers at sunset, with the shaft cut into it.
local function buildRoof(parent: Instance)
	local roof = newModel("Roof", true)
	local kit = Kit.new(roof, CFrame.identity, Chapters[1].colors)
	local inner, outer = HALF + 30, 1500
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

local function buildRoute(parent: Instance): number
	local y = 0
	for side = 0, SIDES - 1 do
		local model = newModel("Stretch" .. side + 1, false)
		local chapter = Chapters.at(y - 20)
		local kit = Kit.new(model, sideFrame(side), chapter.colors)
		kit:corner(y)
		if side == 0 then
			-- Join the roof to the first deck, replacing the corner's door block
			for _, part in model:GetChildren() do
				if part.Name == "DoorBlock" or part.Name == "Door" or part.Name == "DoorFrame" then
					part:Destroy()
				end
			end
			kit:part("Threshold", "Broken", Vector3.new(35, -3, -20), Vector3.new(50, 6, 20))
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
			if index % 2 == 0 then
				kit:lamp(x - 6, y)
			end
		end
		if x < ROUTE_END then
			if chapter.shanty then
				kit:shanty(x + 4, y, ROUTE_END - x - 8, side)
			end
			x, y = kit:catwalk(x, y, ROUTE_END - x)
		end
		model.Parent = parent
		task.wait()
	end
	return y
end

-- The sealed way onward: a gate hundreds of studs tall with a person-sized terminal at its foot.
local function buildGate(parent: Instance, y: number)
	local model = newModel("Gate", true)
	local kit = Kit.new(model, sideFrame(SIDES), {
		main = Color3.fromRGB(255, 214, 140), accent = Color3.fromRGB(255, 186, 90),
	})
	kit:corner(y)
	kit:part("GateWalk", "Broken", Vector3.new(195, y - 3, 25), Vector3.new(270, 6, 70))
	kit:part("GateFrame", "Mega", Vector3.new(130, y + 170, 2), Vector3.new(24, 340, 30))
	kit:part("GateFrame", "Mega", Vector3.new(310, y + 170, 2), Vector3.new(24, 340, 30))
	kit:part("GateFrame", "Mega", Vector3.new(220, y + 352, 2), Vector3.new(204, 24, 30))
	kit:part("GateLeaf", "Rust", Vector3.new(181, y + 170, -4), Vector3.new(76, 340, 10))
	kit:part("GateLeaf", "Rust", Vector3.new(259, y + 170, -4), Vector3.new(76, 340, 10))
	for i = 0, 5 do
		kit:glow(Vector3.new(220, y + 28 + i * 56, 0), Vector3.new(1.2, 56, 4), 60)
	end
	kit:part("Terminal", "Rust", Vector3.new(220, y + 2, 12), Vector3.new(3, 4, 2))
	kit:glow(Vector3.new(220, y + 4.3, 12.6), Vector3.new(2.4, 0.2, 1.2), 24)
	model.Parent = parent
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
	local shell = buildShell(layer)
	task.wait()
	buildRoof(layer)
	local endY = buildRoute(layer)
	buildGate(layer, endY)
	local routeParts = {}
	for _, model in layer:GetChildren() do
		if model ~= shell then
			table.insert(routeParts, model)
		end
	end
	buildBridges(shell, routeParts)

	local spawn = workspace:FindFirstChildOfClass("SpawnLocation") or Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.Transparency = 1
	spawn.Size = Vector3.new(8, 0.4, 8)
	spawn.CFrame = CFrame.new(-285, 0.2, -760) * CFrame.Angles(0, math.pi, 0)
	spawn.Parent = workspace

	workspace:SetAttribute("KillY", BOTTOM)
	workspace.FallenPartsDestroyHeight = -5000
	StarterPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
	StarterPlayer.EnableMouseLockOption = false

	-- Chapters drive the light while playing; this is the first chapter's look, for Edit mode.
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 0
	Lighting.EnvironmentSpecularScale = 0
	Lighting.GeographicLatitude = 20
	Chapters.apply(0)
	return `layer built: {#layer:GetDescendants()} instances, route ends at y {endY}`
end
