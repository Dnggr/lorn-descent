-- Marks groups of parts as machinery that MoverClient keeps moving. World.Movers explains the specs.
local Kit = require(script.Parent.Kit)

local V = Vector3.new
local Mover = {}

-- Turns a model into a mover resting at home.
function Mover.mark(model: Model, home: CFrame, spec)
	model:SetAttribute("Home", home)
	for key, value in spec do
		model:SetAttribute(key, value)
	end
	model:AddTag("Mover")
end

-- Returns a kit like the given one whose parts all belong to a new mover that turns around pivot.
function Mover.new(kit, name: string, pivot: Vector3, spec, persistent: boolean?)
	local model = Instance.new("Model")
	model.Name = name
	model.ModelStreamingMode = if persistent then Enum.ModelStreamingMode.Persistent else Enum.ModelStreamingMode.Atomic
	Mover.mark(model, kit.frame * CFrame.new(pivot), spec)
	model.Parent = kit.parent
	return Kit.new(model, kit.frame, kit.colors)
end

-- A fan facing +Z. The blades turn; whatever holds it is up to the caller.
function Mover.fan(kit, centre: Vector3, diameter: number, blades: number, speed: number, persistent: boolean?)
	local fan = Mover.new(kit, "Fan", centre, { Spin = V(0, 0, speed) }, persistent)
	for i = 1, blades do
		local turn = CFrame.Angles(0, 0, i / blades * math.pi * 2)
		fan:trim("FanBlade", "Rust", centre + turn * V(0, diameter * 0.24, 0), V(diameter * 0.2, diameter * 0.46, diameter * 0.015 + 0.3),
			turn * CFrame.Angles(0, 0.5, 0))
	end
	local hub = fan:trim("FanHub", "Panel", centre, V(diameter * 0.06 + 1, diameter * 0.16, diameter * 0.16), CFrame.Angles(0, math.pi / 2, 0))
	hub.Shape = Enum.PartType.Cylinder
end

-- A shaft of light in the haze, from a lamp at from towards to.
function Mover.searchlight(kit, from: Vector3, to: Vector3, width: number, color: Color3)
	local lamp = kit:trim("Searchlight", "Dark", from, V(1, 1, 1))
	lamp.Transparency = 1
	local near, far = Instance.new("Attachment"), Instance.new("Attachment")
	near.Parent, far.Parent = lamp, lamp
	far.Position = to - from
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = near, far
	beam.Width0, beam.Width1 = width * 0.08, width
	beam.FaceCamera = true
	beam.LightEmission, beam.LightInfluence = 1, 0
	beam.Color = ColorSequence.new(color)
	beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.5, 0.86), NumberSequenceKeypoint.new(1, 1) })
	beam.Segments = 1
	beam.Texture = "rbxasset://textures/particles/smoke_main.dds" -- soft edges
	beam.TextureMode, beam.TextureLength, beam.TextureSpeed = Enum.TextureMode.Stretch, 1, 0
	beam.Parent = lamp
end

return Mover
