-- Layer one, "The Drop": a 640-stud-wide shaft descended by a broken route along its walls.
-- Run in Edit mode: require(game.ServerStorage.Build.LayerOne)()
local Lighting = game:GetService("Lighting")
local StarterPlayer = game:GetService("StarterPlayer")

local Kit = require(script.Parent.Kit)

local HALF = 320
local SPAN = HALF * 2
local TOP, BOTTOM = 900, -2600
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
			if side == 0 and low <= 0 and low + CHUNK > 0 then
				-- Leave the mouth of the entrance tunnel open: x 5..65, y 0..120
				kit:part("Wall", "Mega", Vector3.new(-22.5, middle, -40), Vector3.new(55, CHUNK, 20))
				kit:part("Wall", "Mega", Vector3.new(377.5, middle, -40), Vector3.new(625, CHUNK, 20))
				kit:part("Wall", "Mega", Vector3.new(35, low / 2, -40), Vector3.new(60, -low, 20))
				kit:part("Wall", "Mega", Vector3.new(35, (120 + low + CHUNK) / 2, -40), Vector3.new(60, low + CHUNK - 120, 20))
			else
				kit:part("Wall", "Mega", Vector3.new(SPAN / 2, middle, -40), Vector3.new(SPAN + 100, CHUNK, 20))
			end
			for rib = 1, 4 do
				kit:part("Rib", "Mega", Vector3.new(rib * 128, middle, -16), Vector3.new(34, CHUNK, 32))
			end
		end
		-- Bands and rows of tiny lit windows, so distance can be read
		for y = -2400, 800, 400 do
			kit:part("Band", "Mega", Vector3.new(SPAN / 2, y, -22), Vector3.new(SPAN + 60, 46, 20))
			for i = 1, 14 do
				if (i * 7 + y / 100 + side * 3) % 5 < 3 then
					kit:glow(Vector3.new(i * 43, y + (i % 3) * 9 - 9, -11.8), Vector3.new(2.5, 4, 0.4))
				end
			end
		end
	end

	local world = Kit.new(shell, CFrame.identity)
	world:part("Ceiling", "Mega", Vector3.new(0, TOP + 20, 0), Vector3.new(820, 40, 820))
	for low = BOTTOM, TOP - CHUNK, CHUNK do
		local middle = low + CHUNK / 2
		world:part("Core", "Mega", Vector3.new(0, middle, 0), Vector3.new(130, CHUNK, 130))
		for _, corner in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do
			world:pipe(Vector3.new(corner[1] * 82, middle, corner[2] * 82), CHUNK, 30,
				CFrame.Angles(0, 0, math.rad(90)), "Mega")
		end
	end
	for y = -2350, 750, 310 do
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
	for i, y in { 420, 90, -230, -610, -980, -1330, -1720, -2100 } do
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
			world:glow(spot, Vector3.new(2.5, 4, 2.5))
		end
	end
	-- Slack cables across the void
	for i = 1, 14 do
		local y = 500 - i * 190
		local angle = i * 1.9
		local from = Vector3.new(math.cos(angle) * 70, y, math.sin(angle) * 70)
		local to = Vector3.new(math.cos(angle + 0.5) * 330, y + 150, math.sin(angle + 0.5) * 330)
		local cable = world:trim("Cable", "Rust", Vector3.zero, Vector3.new(2, 2, (to - from).Magnitude))
		cable.CFrame = CFrame.lookAt((from + to) / 2, to)
	end
end

local function buildEntrance(parent: Instance)
	local model = newModel("Entrance", false)
	local kit = Kit.new(model, sideFrame(0))
	kit:part("TunnelFloor", "Mega", Vector3.new(35, -5, -130), Vector3.new(60, 10, 200))
	kit:part("TunnelRoof", "Mega", Vector3.new(35, 130, -140), Vector3.new(100, 20, 180))
	kit:part("TunnelWall", "Mega", Vector3.new(-5, 60, -140), Vector3.new(20, 120, 180))
	kit:part("TunnelWall", "Mega", Vector3.new(75, 60, -140), Vector3.new(20, 120, 180))
	kit:part("TunnelEnd", "Mega", Vector3.new(35, 60, -235), Vector3.new(100, 160, 10))
	for z = -210, -60, 50 do
		kit:part("TunnelRib", "Mega", Vector3.new(8, 60, z), Vector3.new(6, 120, 8))
		kit:part("TunnelRib", "Mega", Vector3.new(62, 60, z), Vector3.new(6, 120, 8))
		kit:glow(Vector3.new(11.2, 9, z), Vector3.new(0.4, 14, 1), 40)
	end
	kit:door(35, 0, -229.6)
	model.Parent = parent
	return kit
end

local function buildRoute(parent: Instance): number
	local y = 0
	for side = 0, SIDES - 1 do
		local model = newModel("Stretch" .. side + 1, false)
		local kit = Kit.new(model, sideFrame(side))
		kit:corner(y)
		if side == 0 then
			-- Bridge the tunnel mouth to the first deck, replacing the corner's door block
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
	local kit = Kit.new(model, sideFrame(SIDES))
	kit:corner(y)
	kit:part("GateWalk", "Broken", Vector3.new(195, y - 3, 25), Vector3.new(270, 6, 70))
	kit:part("GateFrame", "Mega", Vector3.new(130, y + 170, 2), Vector3.new(24, 340, 30))
	kit:part("GateFrame", "Mega", Vector3.new(310, y + 170, 2), Vector3.new(24, 340, 30))
	kit:part("GateFrame", "Mega", Vector3.new(220, y + 352, 2), Vector3.new(204, 24, 30))
	kit:part("GateLeaf", "Rust", Vector3.new(181, y + 170, -4), Vector3.new(76, 340, 10))
	kit:part("GateLeaf", "Rust", Vector3.new(259, y + 170, -4), Vector3.new(76, 340, 10))
	kit:glow(Vector3.new(220, y + 170, -3), Vector3.new(0.8, 338, 4), 60)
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
	local entrance = buildEntrance(layer)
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
	spawn.CFrame = entrance.frame * CFrame.new(35, 0.2, -205) * CFrame.Angles(0, math.pi, 0)
	spawn.Parent = workspace

	workspace:SetAttribute("KillY", BOTTOM)
	workspace.FallenPartsDestroyHeight = -5000
	StarterPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
	StarterPlayer.EnableMouseLockOption = false

	-- Pale fog against dark structure: far things become silhouettes instead of vanishing into black.
	local air = Lighting:FindFirstChildOfClass("Atmosphere")
	if air then
		air:Destroy()
	end
	Lighting.ClockTime = 0
	Lighting.Brightness = 0
	Lighting.Ambient = Color3.fromRGB(46, 49, 54)
	Lighting.OutdoorAmbient = Color3.fromRGB(46, 49, 54)
	Lighting.EnvironmentDiffuseScale = 0
	Lighting.EnvironmentSpecularScale = 0
	Lighting.FogColor = Color3.fromRGB(50, 55, 62)
	Lighting.FogStart = 60
	Lighting.FogEnd = 1500
	return `layer built: {#layer:GetDescendants()} instances, route ends at y {endY}`
end
