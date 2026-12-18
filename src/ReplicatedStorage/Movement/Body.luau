-- A character's body as the game shows it: posed by Pose, wearing the grapple launcher on the right forearm, and
-- for the player's own character visible in first person from the neck down. Client only.
-- Everything here is built on this client, so each client does it for every character it shows.
local Pose = require(script.Parent.Pose)

local LEATHER = Color3.fromRGB(46, 38, 32)
local STEEL = Color3.fromRGB(120, 122, 128)
local BRASS = Color3.fromRGB(168, 138, 84)

local Body = {}
Body.__index = Body

local function piece(model: Model, onto: BasePart, name: string, size: Vector3, at: CFrame, color: Color3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = material
	part.Massless = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1, weld.C0 = onto, part, at
	weld.Parent = part
	part.Parent = model
	return part
end

-- The launcher: a body and a barrel along the top of the forearm, two straps round it, and one across the hand.
-- Returns the place the rope leaves from.
local function gear(character: Model): Attachment?
	local arm = character:FindFirstChild("RightLowerArm") :: BasePart?
	local hand = character:FindFirstChild("RightHand") :: BasePart?
	if not arm or not hand then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = "Gear"
	local size = arm.Size
	local out = -(size.Z / 2 + 0.13) -- the face of the forearm that is on top when the arm is held out
	piece(model, arm, "Launcher", Vector3.new(0.46, size.Y * 0.62, 0.24), CFrame.new(0, 0.04, out), STEEL, Enum.Material.Metal)
	piece(model, arm, "Spool", Vector3.new(0.3, 0.34, 0.34), CFrame.new(0, size.Y * 0.2, out - 0.12) * CFrame.Angles(0, 0, math.pi / 2), BRASS, Enum.Material.Metal).Shape = Enum.PartType.Cylinder
	piece(model, arm, "Barrel", Vector3.new(size.Y * 0.5, 0.17, 0.17), CFrame.new(0, -size.Y * 0.42, out - 0.02) * CFrame.Angles(0, 0, math.pi / 2), STEEL, Enum.Material.Metal).Shape = Enum.PartType.Cylinder
	piece(model, arm, "Sight", Vector3.new(0.06, 0.12, 0.1), CFrame.new(0, -size.Y * 0.2, out - 0.15), BRASS, Enum.Material.Metal)
	for _, y in { size.Y * 0.28, -size.Y * 0.22 } do
		piece(model, arm, "Strap", Vector3.new(size.X + 0.07, 0.15, size.Z + 0.07), CFrame.new(0, y, 0), LEATHER, Enum.Material.Leather)
		piece(model, arm, "Buckle", Vector3.new(0.14, 0.11, 0.05), CFrame.new(size.X * 0.3, y, out + 0.08), BRASS, Enum.Material.Metal)
	end
	piece(model, hand, "HandStrap", Vector3.new(hand.Size.X + 0.06, 0.13, hand.Size.Z + 0.06), CFrame.new(0, hand.Size.Y * 0.12, 0), LEATHER, Enum.Material.Leather)
	local lamp = piece(model, arm, "Lamp", Vector3.new(0.07, 0.07, 0.05), CFrame.new(-0.13, size.Y * 0.05, out - 0.13), Color3.fromRGB(255, 196, 120), Enum.Material.Neon)
	lamp.CastShadow = false
	-- A small lamp of the player's own: it lights the hands, and the wall being climbed
	local glow = Instance.new("PointLight")
	glow.Color = lamp.Color
	glow.Range, glow.Brightness = 18, 0.45
	glow.Parent = lamp
	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	muzzle.Position = Vector3.new(0, -size.Y * 0.7, out - 0.02)
	muzzle.Parent = arm
	model.Parent = character
	return muzzle
end

-- own: this is the local player's character, to be seen from inside its head.
function Body.new(character: Model, own: boolean)
	local self = setmetatable({ character = character, own = own, joints = {}, pose = {}, parts = {}, hidden = {} }, Body)
	local wanted = {}
	for _, name in Pose.JOINTS do
		wanted[name] = true
	end
	-- Joints are found by what they are, not where: newer avatars have AnimationConstraints, older ones Motor6Ds
	for _, joint in character:GetDescendants() do
		if (joint:IsA("AnimationConstraint") or joint:IsA("Motor6D")) and wanted[joint.Name] then
			self.joints[joint.Name] = joint
		end
	end
	if own then
		-- The stock animations would fight the poses
		local animate = character:FindFirstChild("Animate")
		if animate and animate:IsA("LocalScript") then
			animate.Enabled = false
		end
		local animator = character:FindFirstChildWhichIsA("Animator", true)
		if animator then
			for _, track in animator:GetPlayingAnimationTracks() do
				track:Stop(0)
			end
		end
	end
	self.muzzle = gear(character)
	local head = character:FindFirstChild("Head")
	local function hide(instance: Instance)
		for _, part in instance:GetDescendants() do
			if part:IsA("BasePart") then
				self.hidden[part] = true
			end
		end
		if instance:IsA("BasePart") then
			self.hidden[instance] = true
		end
	end
	local function add(instance: Instance)
		if instance:IsA("BasePart") then
			table.insert(self.parts, instance)
		elseif instance:IsA("Accessory") then
			-- Whatever is worn on the head would hang in front of the eyes
			task.defer(function()
				local handle = instance:FindFirstChild("Handle")
				local on = nil
				if handle then
					local weld = handle:FindFirstChildWhichIsA("JointInstance")
					local rigid = handle:FindFirstChildWhichIsA("RigidConstraint")
					on = (weld and weld.Part1) or (rigid and rigid.Attachment1 and rigid.Attachment1.Parent)
				end
				if on == head or on == nil then
					hide(instance)
				end
			end)
		end
	end
	for _, instance in character:GetDescendants() do
		add(instance)
	end
	self.added = character.DescendantAdded:Connect(add)
	if head then
		hide(head)
	end
	return self
end

function Body:destroy()
	self.added:Disconnect()
end

-- Call before the physics step. input is what Pose.of takes.
function Body:update(dt: number, input)
	self.pose = Pose.blend(self.pose, Pose.of(input), 1 - math.exp(-14 * dt))
	for name, joint in self.joints do
		joint.Transform = self.pose[name]
	end
end

-- Call every frame after the camera has been placed: the stock camera hides the whole character in first person.
function Body:show()
	if not self.own then
		return
	end
	for _, part in self.parts do
		part.LocalTransparencyModifier = if self.hidden[part] then 1 else 0
	end
end

return Body
