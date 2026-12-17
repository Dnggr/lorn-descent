-- Modular megastructure pieces. Every piece is placed in the local space of a frame:
--   +X along the wall, +Y up, +Z out from the wall into the void.
-- Surface language: MegaSlab is too smooth for hook or picks. Rust and broken concrete hold both.
local CollectionService = game:GetService("CollectionService")
local MaterialService = game:GetService("MaterialService")

local WHITE = Color3.fromRGB(232, 240, 255)
-- Bases are all non-metal: real metal renders black here, because it only shows reflections.
local SURFACES = {
	Mega = { base = Enum.Material.Concrete, variant = "MegaSlab", map = 74863571694744, tile = 96, color = Color3.fromRGB(240, 240, 242), smooth = true },
	-- Plain slab for floors: busy textures shimmer underfoot
	Floor = { base = Enum.Material.Concrete, variant = "FloorSlab", map = 74863571694744, tile = 36, color = Color3.fromRGB(196, 194, 192) },
	Broken = { base = Enum.Material.Concrete, variant = "BrokenConcrete", map = 108910769152348, tile = 16, color = Color3.fromRGB(184, 180, 174) },
	Rust = { base = Enum.Material.Slate, variant = "RustSteel", map = 125270231003705, tile = 12, color = Color3.fromRGB(225, 215, 205) },
	Deck = { base = Enum.Material.Concrete, variant = "DeckPlate", map = 113838764983615, tile = 14, color = Color3.fromRGB(215, 217, 220) },
}

local Kit = {}
Kit.__index = Kit
Kit.WalkZ = 30 -- centre line of the walkable route, measured out from the wall ribs
Kit.WallZ = -30

function Kit.prepareMaterials()
	for _, surface in SURFACES do
		local variant = MaterialService:FindFirstChild(surface.variant) or Instance.new("MaterialVariant")
		variant.Name = surface.variant
		variant.BaseMaterial = surface.base
		variant.ColorMap = "rbxassetid://" .. surface.map
		variant.StudsPerTile = surface.tile
		variant.Parent = MaterialService
	end
end

-- colors: { main = lamps, accent = everything else that glows }
function Kit.new(parent: Instance, frame: CFrame, colors)
	return setmetatable({ parent = parent, frame = frame, colors = colors or { main = WHITE, accent = WHITE } }, Kit)
end

function Kit:part(name: string, surface: string, position: Vector3, size: Vector3, rotation: CFrame?): Part
	local look = SURFACES[surface]
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = self.frame * CFrame.new(position) * (rotation or CFrame.identity)
	part.Color = look.color
	part.Material = look.base
	part.MaterialVariant = look.variant
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if look.smooth then
		part:SetAttribute("NoGrapple", true)
		part:SetAttribute("NoClimb", true)
		part:SetAttribute("NoWallRun", true)
	end
	part.Parent = self.parent
	return part
end

-- Thin dressing that never blocks the player.
function Kit:trim(name: string, surface: string, position: Vector3, size: Vector3, rotation: CFrame?): Part
	local part = self:part(name, surface, position, size, rotation)
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	return part
end

function Kit:glow(position: Vector3, size: Vector3, range: number?, color: Color3?): Part
	local part = self:trim("Glow", "Deck", position, size)
	part.Material = Enum.Material.Neon
	part.MaterialVariant = ""
	part.Color = color or self.colors.accent
	if range then
		local light = Instance.new("PointLight")
		light.Range = range
		light.Brightness = 1.4
		light.Color = part.Color
		light.Parent = part
	end
	return part
end

function Kit:pipe(position: Vector3, length: number, diameter: number, rotation: CFrame?, surface: string?): Part
	local part = self:part("Pipe", surface or "Rust", position, Vector3.new(length, diameter, diameter), rotation)
	part.Shape = Enum.PartType.Cylinder
	return part
end

function Kit:lamp(x: number, y: number)
	self:trim("LampArm", "Rust", Vector3.new(x, y + 13, 23), Vector3.new(0.5, 0.5, 8))
	self:trim("LampPost", "Rust", Vector3.new(x, y + 6.5, 25.5), Vector3.new(0.5, 13, 0.5))
	self:glow(Vector3.new(x, y + 12.6, 27), Vector3.new(0.8, 0.3, 2.4), 52, self.colors.main)
end

function Kit:rail(x: number, y: number, length: number, z: number)
	self:trim("Rail", "Rust", Vector3.new(x + length / 2, y + 3.4, z), Vector3.new(length, 0.25, 0.25))
	self:trim("Rail", "Rust", Vector3.new(x + length / 2, y + 1.8, z), Vector3.new(length, 0.15, 0.15))
	for offset = 0, length, 8 do
		self:trim("RailPost", "Rust", Vector3.new(x + offset, y + 1.7, z), Vector3.new(0.25, 3.4, 0.25))
	end
end

function Kit:bracket(x: number, y: number)
	local depth = Kit.WalkZ - Kit.WallZ
	self:part("Bracket", "Rust", Vector3.new(x, y - 2, Kit.WallZ + depth / 2), Vector3.new(2, 2, depth))
end

-- Pieces below start at (x, y), y being the walking surface, and return where the next one starts.

function Kit:catwalk(x: number, y: number, length: number): (number, number)
	self:part("Catwalk", "Deck", Vector3.new(x + length / 2, y - 0.5, Kit.WalkZ), Vector3.new(length, 1, 8))
	self:rail(x, y, length, Kit.WalkZ - 3.9)
	self:bracket(x + math.min(6, length / 2), y)
	if length > 30 then
		self:bracket(x + length - 6, y)
	end
	return x + length, y
end

-- A catwalk with a missing section to jump.
function Kit:brokenCatwalk(x: number, y: number, length: number): (number, number)
	local gap = 19
	local first = (length - gap) / 2
	self:catwalk(x, y, first)
	self:trim("Torn", "Rust", Vector3.new(x + first + 2, y - 1.4, 31), Vector3.new(6, 0.4, 2), CFrame.Angles(0, 0.2, -0.5))
	return self:catwalk(x + first + gap, y - 2, first)
end

-- Hook the girder and swing across.
function Kit:swing(x: number, y: number, gap: number): (number, number)
	self:part("SwingGirder", "Rust", Vector3.new(x + gap / 2, y + 40, 16), Vector3.new(5, 5, 92))
	self:glow(Vector3.new(x + gap / 2, y + 37.2, 30), Vector3.new(1, 0.4, 14), 50)
	return x + gap, y - 8
end

-- Hook the overhead arm and lower yourself before your grip gives out.
function Kit:abseil(x: number, y: number): (number, number)
	self:catwalk(x, y, 10)
	self:part("AbseilArm", "Rust", Vector3.new(x + 17, y + 11, 8), Vector3.new(3, 3, 76))
	self:glow(Vector3.new(x + 17, y + 9.2, 30), Vector3.new(0.6, 0.3, 6), 40)
	local floor = y - 78
	self:part("AbseilFloor", "Floor", Vector3.new(x + 15, floor - 2, 24), Vector3.new(50, 4, 36))
	self:lamp(x + 34, floor)
	return x + 40, floor
end

function Kit:stairs(x: number, y: number): (number, number)
	for i = 1, 50 do
		if i < 24 or i > 33 then -- a collapsed section
			self:trim("Step", "Deck", Vector3.new(x + i * 1.2 - 0.6, y - i * 0.8 + 0.4 - 0.2, Kit.WalkZ), Vector3.new(1.4, 0.4, 7))
		end
	end
	local angle = -math.atan2(40, 60)
	-- Players walk on hidden ramps, so running down the steps stays smooth.
	for _, span in { { 0, 27.6 }, { 39.6, 60 } } do
		local middle = (span[1] + span[2]) / 2
		local surface = Vector3.new(x + middle, y - middle * 2 / 3, Kit.WalkZ)
		local ramp = self:part("StairRamp", "Deck", surface + Vector3.new(math.sin(angle), -math.cos(angle), 0) * 0.25,
			Vector3.new((span[2] - span[1]) / math.cos(angle), 0.5, 7), CFrame.Angles(0, 0, angle))
		ramp.Transparency = 1
		ramp.CastShadow = false
	end
	for _, z in { 26.2, 33.8 } do
		self:trim("Stringer", "Rust", Vector3.new(x + 30, y - 20.5, z), Vector3.new(72, 1, 0.3), CFrame.Angles(0, 0, angle))
		self:trim("StairRail", "Rust", Vector3.new(x + 30, y - 16.6, z), Vector3.new(72, 0.25, 0.25), CFrame.Angles(0, 0, angle))
	end
	self:bracket(x + 20, y - 15)
	self:bracket(x + 50, y - 35)
	return x + 60, y - 40
end

-- Run along the rusted plate.
function Kit:wallRun(x: number, y: number): (number, number)
	self:part("RunPlate", "Rust", Vector3.new(x + 42, y + 4, 24.4), Vector3.new(64, 30, 2))
	for _, offset in { 16, 66 } do
		self:part("PlateArm", "Rust", Vector3.new(x + offset, y + 12, -3), Vector3.new(3, 3, 54))
	end
	self:glow(Vector3.new(x + 42, y - 6, 25.5), Vector3.new(60, 0.4, 0.3), 44)
	-- Wide enough to catch the sideways push of a wall-jump
	self:part("RunLanding", "Floor", Vector3.new(x + 87.7, y - 14.5, 43.3), Vector3.new(16.4, 4, 38))
	return x + 80, y - 12
end

-- Turn around, drop off the edge and climb down the crumbling face.
function Kit:climbDown(x: number, y: number): (number, number)
	local drop = 70
	self:part("ClimbBlock", "Broken", Vector3.new(x + 6, y - drop / 2 - 1.7, 20), Vector3.new(12, drop + 3.4, 32))
	self:part("ClimbFloor", "Floor", Vector3.new(x + 26, y - drop - 2, 24), Vector3.new(30, 4, 36))
	self:lamp(x + 36, y - drop)
	self:glow(Vector3.new(x + 12.1, y - drop / 2, 5), Vector3.new(0.3, 40, 0.6), 44)
	return x + 41, y - drop
end

-- A person-sized door: the main cue for how large everything else is.
function Kit:door(x: number, y: number, z: number)
	self:trim("DoorFrame", "Rust", Vector3.new(x, y + 4.2, z), Vector3.new(6, 8.4, 0.6))
	self:trim("Door", "Deck", Vector3.new(x, y + 3.8, z + 0.2), Vector3.new(4.4, 7.6, 0.6))
	self:glow(Vector3.new(x, y + 9.2, z + 0.6), Vector3.new(2.4, 0.4, 0.6), 26, self.colors.main)
end

-- Shacks welded to the wall beside a catwalk, with lit windows and strings of bulbs.
function Kit:shanty(x: number, y: number, length: number, seed: number)
	local random = Random.new(seed)
	self:part("ShantyDeck", "Deck", Vector3.new(x + length / 2, y - 0.5, 4), Vector3.new(length, 1, 44))
	local at = x + 2
	while at < x + length - 9 do
		local width = random:NextNumber(8, 13)
		local base = y
		for level = 1, random:NextInteger(1, 3) do
			local height = random:NextNumber(8, 10)
			local depth = random:NextNumber(12, 18)
			local lean = random:NextNumber(-1.5, 1.5)
			local middle = Vector3.new(at + width / 2 + lean, base + height / 2, -6 + lean)
			self:part("Shack", if random:NextNumber() < 0.6 then "Rust" else "Deck", middle, Vector3.new(width, height, depth))
			self:trim("ShackRoof", "Rust", middle + Vector3.new(0, height / 2 + 0.2, 1), Vector3.new(width + 2, 0.3, depth + 3),
				CFrame.Angles(0.06, 0, 0))
			local color = if random:NextNumber() < 0.5 then self.colors.main else self.colors.accent
			self:glow(middle + Vector3.new(random:NextNumber(-2, 2), 0.5, depth / 2 + 0.1), Vector3.new(2.6, 2.2, 0.3),
				if level == 1 then 30 else nil, color)
			base += height
		end
		at += width + random:NextNumber(1, 3)
	end
	for i = 0, math.floor(length / 5) do
		local sag = math.sin(i * 0.9) * 0.8
		self:glow(Vector3.new(x + i * 5, y + 11 + sag, 18), Vector3.new(0.5, 0.5, 0.5), nil,
			if i % 2 == 0 then self.colors.main else self.colors.accent)
	end
end

-- A hookable cable. Hook it and you roll downhill along it.
function Kit:wire(from: Vector3, to: Vector3): Part
	local a, b = self.frame * from, self.frame * to
	local part = self:part("Wire", "Rust", Vector3.zero, Vector3.new(0.7, 0.7, (b - a).Magnitude))
	part.CFrame = CFrame.lookAt((a + b) / 2, b)
	part.CanCollide = false
	part.CastShadow = false
	part:SetAttribute("ZipWire", true)
	return part
end

-- A long arm out of the wall for hanging things from.
function Kit:arm(x: number, y: number, reach: number)
	self:part("Arm", "Rust", Vector3.new(x, y, (Kit.WallZ + reach) / 2), Vector3.new(2.5, 2.5, reach - Kit.WallZ))
end

-- A lit weight hanging over the void: something to swing from away from the walls.
function Kit:hangingHook(x: number, y: number, z: number, chain: number)
	self:arm(x, y + chain, z + 2)
	self:trim("Chain", "Rust", Vector3.new(x, y + chain / 2, z), Vector3.new(0.5, chain, 0.5))
	self:part("HookWeight", "Rust", Vector3.new(x, y, z), Vector3.new(5, 5, 5))
	self:glow(Vector3.new(x, y - 2.7, z), Vector3.new(3, 0.4, 3), 36)
end

function Kit:terminal(x: number, y: number, z: number, index: number)
	local body = self:part("Terminal", "Rust", Vector3.new(x, y + 2, z), Vector3.new(3, 4, 2))
	body:SetAttribute("Index", index)
	self:glow(Vector3.new(x, y + 4.5, z + 0.3), Vector3.new(2.6, 1.6, 0.3), 22)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "TerminalPrompt"
	prompt.ActionText = "Listen"
	prompt.ObjectText = "Terminal"
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = body
end

function Kit:corner(y: number, index: number)
	self:part("CornerDeck", "Floor", Vector3.new(35, y - 3, 25), Vector3.new(50, 6, 70))
	self:part("DoorBlock", "Broken", Vector3.new(35, y + 8, -18), Vector3.new(40, 16, 16))
	self:door(35, y, -9.8)
	local pad = self:part("Checkpoint", "Deck", Vector3.new(35, y + 0.15, 28), Vector3.new(12, 0.3, 12))
	CollectionService:AddTag(pad, "Checkpoint")
	pad:SetAttribute("Index", index)
	self:glow(Vector3.new(35, y + 0.35, 21.8), Vector3.new(12, 0.2, 0.3), 30)
	self:lamp(54, y)
end

return Kit
