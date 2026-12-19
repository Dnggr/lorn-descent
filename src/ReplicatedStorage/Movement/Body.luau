-- A character's body as the game shows it: posed by Pose, wearing the grapple launcher on the right forearm, and
-- for the player's own character visible in first person from the neck down. Client only.
-- Everything here is built on this client, so each client does it for every character it shows.
local Pose = require(script.Parent.Pose)
local Chapters = require(script.Parent.Parent:WaitForChild("World"):WaitForChild("Chapters"))

local LEATHER = Color3.fromRGB(46, 38, 32)
local STEEL = Color3.fromRGB(120, 122, 128)
local BRASS = Color3.fromRGB(168, 138, 84)

-- In the Mouth (Chapters.proof) the light is made for its dark works: a white ambient and a high exposure. Whatever a
-- body is wearing there would burn white in it, so there everyone goes in the works' own dark: a canvas jacket and
-- trousers, gloves, boots, their clothes' prints dulled the same way. Out of it the body is as the avatar made it.
-- All of it plain grey: the Mouth's grade lets red through, and nothing but the Lorn's red may show colour there.
local WORK = {
	UpperTorso = { Color3.fromRGB(48, 48, 48), Enum.Material.Fabric }, LowerTorso = { Color3.fromRGB(42, 42, 42), Enum.Material.Fabric },
	Torso = { Color3.fromRGB(48, 48, 48), Enum.Material.Fabric },
	UpperArm = { Color3.fromRGB(48, 48, 48), Enum.Material.Fabric }, LowerArm = { Color3.fromRGB(44, 44, 44), Enum.Material.Fabric },
	Arm = { Color3.fromRGB(48, 48, 48), Enum.Material.Fabric },
	Hand = { Color3.fromRGB(50, 50, 50), Enum.Material.Leather },
	UpperLeg = { Color3.fromRGB(39, 39, 39), Enum.Material.Fabric }, LowerLeg = { Color3.fromRGB(39, 39, 39), Enum.Material.Fabric },
	Leg = { Color3.fromRGB(39, 39, 39), Enum.Material.Fabric },
	Foot = { Color3.fromRGB(28, 28, 28), Enum.Material.Leather },
	Head = { Color3.fromRGB(84, 84, 84), Enum.Material.SmoothPlastic },
}
local CLOTH = Color3.fromRGB(68, 68, 68)
local function grey(color: Color3): Color3
	local l = color.R * 0.2126 + color.G * 0.7152 + color.B * 0.0722
	return Color3.new(l, l, l)
end -- what a shirt's or trousers' print is multiplied by there
local LAMP_COLOR = Color3.fromRGB(255, 196, 120)
local LAMP_OUT = { range = 18, brightness = 0.45 }
local LAMP_IN = { range = 9, brightness = 0.06 } -- a faint pool on the hands; the exposure there does the rest
local function work(name: string)
	return WORK[name] or WORK[(name:gsub("^Left", ""):gsub("^Right", ""))]
end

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
local function gear(character: Model): (Attachment?, Part?, PointLight?)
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
	local lamp = piece(model, arm, "Lamp", Vector3.new(0.07, 0.07, 0.05), CFrame.new(-0.13, size.Y * 0.05, out - 0.13), LAMP_COLOR, Enum.Material.Neon)
	lamp.CastShadow = false
	-- A small lamp of the player's own: it lights the hands, and the wall being climbed
	local glow = Instance.new("PointLight")
	glow.Color = lamp.Color
	glow.Range, glow.Brightness = LAMP_OUT.range, LAMP_OUT.brightness
	glow.Shadows = false
	glow.Parent = lamp
	local muzzle = Instance.new("Attachment")
	muzzle.Name = "Muzzle"
	muzzle.Position = Vector3.new(0, -size.Y * 0.7, out - 0.02)
	muzzle.Parent = arm
	model.Parent = character
	return muzzle, lamp, glow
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
	self.muzzle, self.lamp, self.glow = gear(character)
	self.inMouth = false
	self.worn = {} -- part or clothing -> what it was before the Mouth's work clothes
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

-- Into the Mouth's work clothes (inside) or back out of them, and the launcher's lamp with them
function Body:dress(inside: boolean)
	self.inMouth = inside
	-- (the Mouth's exposure climbs from its roof to its quay: the clothes are dyed down by as much, so that at every
	-- depth they read as dark cloth, not as a pale figure)
	local exposure = game:GetService("Lighting").ExposureCompensation
	self.dressedAt = exposure
	local dye = math.clamp(2 ^ (0.6 - exposure), 0.4, 1)
	for _, thing in self.character:GetDescendants() do
		if thing:IsA("BasePart") and thing:FindFirstAncestor("Gear") and thing.Name ~= "Lamp" then
			-- the launcher's bright steel and brass go to dull, dirty metal there
			if inside then
				self.worn[thing] = self.worn[thing] or { thing.Color, thing.Material }
				thing.Color = Color3.new():Lerp(grey(self.worn[thing][1]), 0.45 * dye)
			elseif self.worn[thing] then
				thing.Color = self.worn[thing][1]
			end
		elseif thing:IsA("BasePart") and not thing:FindFirstAncestor("Gear") and not thing:FindFirstAncestorOfClass("Accessory") then
			local look = work(thing.Name)
			if look then
				if inside then
					self.worn[thing] = self.worn[thing] or { thing.Color, thing.Material }
					thing.Color, thing.Material = Color3.new():Lerp(look[1], dye), look[2]
				elseif self.worn[thing] then
					thing.Color, thing.Material = self.worn[thing][1], self.worn[thing][2]
				end
			end
		elseif thing:IsA("Shirt") or thing:IsA("Pants") or thing:IsA("ShirtGraphic") then
			if inside then
				self.worn[thing] = self.worn[thing] or { thing.Color3 }
				thing.Color3 = Color3.new():Lerp(CLOTH, dye)
			elseif self.worn[thing] then
				thing.Color3 = self.worn[thing][1]
			end
		end
	end
	if not inside then
		table.clear(self.worn)
	end
	if self.glow then
		local lamp = if inside then LAMP_IN else LAMP_OUT
		self.glow.Range, self.glow.Brightness = lamp.range, lamp.brightness
		self.glow.Color = if inside then Color3.fromRGB(236, 236, 236) else LAMP_COLOR
		self.lamp.Color = if inside then Color3.fromRGB(100, 100, 100) else LAMP_COLOR
	end
end

-- Call before the physics step. input is what Pose.of takes.
function Body:update(dt: number, input)
	self.pose = Pose.blend(self.pose, Pose.of(input), 1 - math.exp(-14 * dt))
	for name, joint in self.joints do
		joint.Transform = self.pose[name]
	end
	local root = self.character.PrimaryPart
	local inside = root ~= nil and Chapters.inProof(root.Position)
	if inside ~= self.inMouth or (inside and math.abs(game:GetService("Lighting").ExposureCompensation - self.dressedAt) > 0.1) then
		self:dress(inside)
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
