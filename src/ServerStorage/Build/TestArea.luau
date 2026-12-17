-- Builds the grey movement test area. Run in Edit mode:
--   require(game.ServerStorage.Build.TestArea)()
-- North (-Z) slide, east (+X) wall-run, west (-X) climb, south (+Z) grapple shaft.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local StarterPlayer = game:GetService("StarterPlayer")

local FLOOR = Color3.fromRGB(105, 107, 110)
local WALL = Color3.fromRGB(78, 80, 84)
local PROP = Color3.fromRGB(140, 142, 145)
local LIGHT = Color3.fromRGB(235, 242, 255)

return function()
	local old = workspace:FindFirstChild("TestArea")
	if old then
		old:Destroy()
	end
	local area = Instance.new("Model")
	area.Name = "TestArea"

	local function box(name: string, position: Vector3, size: Vector3, color: Color3?, rotation: CFrame?)
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.Size = size
		part.CFrame = CFrame.new(position) * (rotation or CFrame.identity)
		part.Color = color or WALL
		part.Material = Enum.Material.Concrete
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Parent = area
		return part
	end
	local function strip(position: Vector3, size: Vector3, range: number?)
		local part = box("Strip", position, size, LIGHT)
		part.Material = Enum.Material.Neon
		part.CanCollide = false
		local light = Instance.new("PointLight")
		light.Range = range or 60
		light.Brightness = 1.6
		light.Color = LIGHT
		light.Parent = part
		return part
	end
	local function checkpoint(position: Vector3)
		local part = box("Checkpoint", position, Vector3.new(10, 0.4, 10), LIGHT)
		CollectionService:AddTag(part, "Checkpoint")
	end

	-- Hub
	box("HubFloor", Vector3.new(0, -2, 0), Vector3.new(120, 4, 120), FLOOR)
	checkpoint(Vector3.new(0, 0.2, 0))
	for _, x in { -50, 50 } do
		for _, z in { -50, 50 } do
			box("Pillar", Vector3.new(x, 50, z), Vector3.new(10, 100, 10))
			strip(Vector3.new(x - math.sign(x) * 5.2, 14, z), Vector3.new(0.4, 20, 1.5))
		end
	end

	-- North: slide lane. Duck under the slab, then ride the ramp.
	box("LaneFloor", Vector3.new(0, -2, -105), Vector3.new(40, 4, 90), FLOOR)
	box("LaneWallL", Vector3.new(-22, 15, -165), Vector3.new(4, 100, 210))
	box("LaneWallR", Vector3.new(22, 15, -165), Vector3.new(4, 100, 210))
	box("SlideSlab", Vector3.new(0, 11.2, -110), Vector3.new(40, 16, 8), PROP)
	local rampAngle = math.atan2(30, 60)
	box("SlideRamp", Vector3.new(0, -15, -180) - Vector3.new(0, math.cos(rampAngle), -math.sin(rampAngle)) * 2,
		Vector3.new(40, 4, math.sqrt(30 ^ 2 + 60 ^ 2)), PROP, CFrame.Angles(-rampAngle, 0, 0))
	box("LaneEnd", Vector3.new(0, -32, -240), Vector3.new(40, 4, 60), FLOOR)
	checkpoint(Vector3.new(0, -29.8, -255))
	strip(Vector3.new(-19.8, 12, -90), Vector3.new(0.4, 1.5, 40))
	strip(Vector3.new(19.8, -8, -200), Vector3.new(0.4, 1.5, 60))
	-- Staggered ledges lead back up to the hub's height
	for i = 1, 3 do
		box("ReturnStep", Vector3.new(0, -32 + i * 7, -262 - i * 8), Vector3.new(40, 4, 8), PROP)
	end

	-- East: wall-run gap
	box("RunWallA", Vector3.new(98, 12, 8), Vector3.new(58, 44, 2), PROP)
	box("RunWallB", Vector3.new(145, 12, -8), Vector3.new(52, 44, 2), PROP)
	box("RunEnd", Vector3.new(195, -2, 0), Vector3.new(50, 4, 50), FLOOR)
	checkpoint(Vector3.new(200, 0.2, 0))
	box("RunPit", Vector3.new(115, -42, 0), Vector3.new(110, 4, 50), FLOOR)
	box("RunPitNear", Vector3.new(58, -24, 0), Vector3.new(4, 40, 50))
	box("RunPitFar", Vector3.new(172, -24, 0), Vector3.new(4, 40, 50))
	strip(Vector3.new(98, 2, 6.8), Vector3.new(50, 0.6, 0.4))
	strip(Vector3.new(145, 2, -6.8), Vector3.new(46, 0.6, 0.4))
	strip(Vector3.new(115, -39, 24), Vector3.new(90, 0.6, 0.4))

	-- West: climb tower with three ledges; the dark band cannot be climbed
	box("ClimbFloor", Vector3.new(-85, -2, 0), Vector3.new(50, 4, 60), FLOOR)
	box("ClimbA", Vector3.new(-115, 9, 0), Vector3.new(20, 22, 60), PROP)
	box("ClimbB", Vector3.new(-133, 35, 0), Vector3.new(20, 74, 60), PROP)
	box("ClimbC", Vector3.new(-153, 70, 0), Vector3.new(24, 144, 60), PROP)
	local band = box("NoClimbBand", Vector3.new(-140.9, 100, -16), Vector3.new(0.6, 10, 28), Color3.fromRGB(25, 26, 28))
	band.Material = Enum.Material.Metal
	band:SetAttribute("NoClimb", true)
	checkpoint(Vector3.new(-133, 72.2, 0))
	checkpoint(Vector3.new(-153, 142.2, 0))
	strip(Vector3.new(-104.8, 10, 28), Vector3.new(0.4, 18, 1))
	strip(Vector3.new(-122.8, 45, 28), Vector3.new(0.4, 44, 1))
	strip(Vector3.new(-140.8, 105, 28), Vector3.new(0.4, 60, 1))

	-- South: grapple shaft, 320 deep
	local top, bottom = 60, -322
	local height, middle = top - bottom, (top + bottom) / 2
	box("ShaftW", Vector3.new(-75, middle, 130), Vector3.new(10, height, 140))
	box("ShaftE", Vector3.new(75, middle, 130), Vector3.new(10, height, 140))
	box("ShaftN", Vector3.new(0, (bottom - 4) / 2, 57), Vector3.new(140, -bottom - 4, 6))
	box("ShaftS", Vector3.new(0, (bottom - 4) / 2, 203), Vector3.new(140, -bottom - 4, 6))
	box("ShaftFloor", Vector3.new(0, bottom, 130), Vector3.new(160, 4, 152), FLOOR)
	box("FarSide", Vector3.new(0, -2, 225), Vector3.new(140, 4, 50), FLOOR)
	checkpoint(Vector3.new(0, 0.2, 225))
	for _, z in { 95, 130, 165 } do
		box("SwingBeam", Vector3.new(0, 44, z), Vector3.new(140, 4, 4), PROP)
		strip(Vector3.new(0, 41.8, z), Vector3.new(60, 0.4, 1))
	end
	for i, y in { -70, -150, -230 } do
		local side = if i % 2 == 1 then 1 else -1
		box("Ledge", Vector3.new(side * 50, y, 130), Vector3.new(40, 4, 60), PROP)
		checkpoint(Vector3.new(side * 55, y + 2.2, 130))
		strip(Vector3.new(side * 69.8, y + 16, 130), Vector3.new(0.4, 1.5, 50), 60)
		box("DescentBeam", Vector3.new(0, y + 25, 130), Vector3.new(140, 4, 4), PROP)
	end
	checkpoint(Vector3.new(0, bottom + 2.2, 110))
	strip(Vector3.new(0, bottom + 14, 199.8), Vector3.new(90, 1.5, 0.4), 60)
	local pad = box("ReturnPad", Vector3.new(0, bottom + 2.3, 170), Vector3.new(12, 0.6, 12), LIGHT)
	pad.Material = Enum.Material.Neon
	pad:SetAttribute("ReturnTo", Vector3.new(0, 5, 10))
	CollectionService:AddTag(pad, "ReturnPad")

	area.Parent = workspace

	-- Place settings
	workspace:SetAttribute("KillY", -420)
	StarterPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
	StarterPlayer.EnableMouseLockOption = false
	Lighting.ClockTime = 0
	Lighting.Brightness = 0
	Lighting.Ambient = Color3.fromRGB(58, 61, 66)
	Lighting.OutdoorAmbient = Color3.fromRGB(58, 61, 66)
	Lighting.EnvironmentDiffuseScale = 0
	Lighting.EnvironmentSpecularScale = 0
	local air = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	air.Density = 0.42
	air.Offset = 0
	air.Color = Color3.fromRGB(42, 45, 50)
	air.Decay = Color3.fromRGB(12, 13, 15)
	air.Glare = 0
	air.Haze = 2
	air.Parent = Lighting
	local sky = Lighting:FindFirstChildOfClass("Sky") or Instance.new("Sky")
	sky.StarCount = 0
	sky.CelestialBodiesShown = false
	sky.Parent = Lighting
	return #area:GetChildren()
end
