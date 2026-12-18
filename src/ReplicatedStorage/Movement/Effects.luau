-- What movement throws up: dust under the feet, sparks from a slide or a wall, a flash at the launcher, sparks
-- where the hook bites, and streaks of air at speed. Client only; built for any character, the player's or another's.
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"

local Effects = {}
Effects.__index = Effects

local function emitter(parent: Instance, texture: string, props): ParticleEmitter
	local particles = Instance.new("ParticleEmitter")
	particles.Texture = texture
	particles.Rate = 0
	particles.LightInfluence = 1
	for key, value in props do
		(particles :: any)[key] = value
	end
	particles.Parent = parent
	return particles
end

local function fade(from: number): NumberSequence
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, from), NumberSequenceKeypoint.new(1, 1) })
end

local function dust(parent: Instance): ParticleEmitter
	return emitter(parent, SMOKE, {
		Color = ColorSequence.new(Color3.fromRGB(150, 142, 134)), Transparency = fade(0.72),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 2.6) }),
		Lifetime = NumberRange.new(0.5, 1.1), Speed = NumberRange.new(1.5, 5), SpreadAngle = Vector2.new(70, 70),
		Acceleration = Vector3.new(0, 1.5, 0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40),
		EmissionDirection = Enum.NormalId.Top, Drag = 2,
	})
end

local function sparks(parent: Instance): ParticleEmitter
	return emitter(parent, SPARK, {
		Color = ColorSequence.new(Color3.fromRGB(255, 214, 150), Color3.fromRGB(255, 120, 40)), Transparency = fade(0),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.22), NumberSequenceKeypoint.new(1, 0.02) }),
		Lifetime = NumberRange.new(0.2, 0.55), Speed = NumberRange.new(8, 22), SpreadAngle = Vector2.new(50, 50),
		Acceleration = Vector3.new(0, -40, 0), LightEmission = 1, LightInfluence = 0, Brightness = 3,
		EmissionDirection = Enum.NormalId.Top, Drag = 1,
	})
end

local function flash(parent: Instance, range: number)
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 190, 120)
	light.Range, light.Brightness, light.Shadows = range, 3, false
	light.Parent = parent
	task.delay(0.09, function()
		light:Destroy()
	end)
end

-- muzzle: where the rope leaves the launcher, if the character wears one. own: streaks of air are drawn for this one.
function Effects.new(character: Model, muzzle: Attachment?, own: boolean)
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart
	local self = setmetatable({ character = character, root = root, muzzle = muzzle, own = own }, Effects)
	local foot = character:FindFirstChild("RightFoot") or root
	local feet = Instance.new("Attachment")
	feet.Name = "Feet"
	feet.Position = if foot == root then Vector3.new(0, -3, 0) else Vector3.new(0, -foot.Size.Y / 2, 0)
	feet.Parent = foot
	self.feet = feet
	self.dust = dust(feet)
	self.scrape = sparks(feet)
	local side = Instance.new("Attachment")
	side.Name = "WallSide"
	side.Parent = root
	self.side = side
	self.wallSparks = sparks(side)
	if muzzle then
		self.muzzleSparks = sparks(muzzle)
		self.muzzleSparks.Speed = NumberRange.new(4, 12)
		self.muzzleSmoke = dust(muzzle)
		self.muzzleSmoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 0.9) })
	end
	if own then
		local air = Instance.new("Part")
		air.Name = "SpeedAir"
		air.Size = Vector3.new(26, 16, 1)
		air.Transparency = 1
		air.Anchored = true
		air.CanCollide, air.CanQuery, air.CanTouch, air.CastShadow = false, false, false, false
		self.streaks = emitter(air, SPARK, {
			Color = ColorSequence.new(Color3.fromRGB(214, 222, 232)), Transparency = fade(0.55),
			Size = NumberSequence.new(0.07), Squash = NumberSequence.new(4),
			Lifetime = NumberRange.new(0.18, 0.3), Speed = NumberRange.new(70, 110),
			EmissionDirection = Enum.NormalId.Back, Orientation = Enum.ParticleOrientation.VelocityParallel,
			Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
			LightInfluence = 0, LightEmission = 0.4, LockedToPart = true,
		})
		air.Parent = workspace
		self.air = air
	end
	return self
end

function Effects:destroy()
	if self.air then
		self.air:Destroy()
	end
	for _, name in { "feet", "side" } do
		self[name]:Destroy()
	end
end

-- Every physics step. input is what Pose.of takes; grounded says the feet are on something.
function Effects:step(input)
	local sliding = input.state == "Slide" and input.speed > 6
	self.scrape.Rate = if sliding then math.clamp(input.speed * 1.6, 10, 90) else 0
	self.dust.Rate = if sliding then 14 elseif input.state == "Ground" and input.speed > 20 then 5 else 0
	local onWall = input.state == "WallRun" and input.wall ~= 0
	if onWall then
		self.side.Position = Vector3.new(input.wall * 1.4, -1.6, 0)
	end
	self.wallSparks.Rate = if onWall then 26 else 0
end

-- Things that happen once. amount is how hard, where that means anything.
function Effects:event(name: string, amount: number?, at: Vector3?)
	if name == "Land" then
		self.dust:Emit(math.clamp(math.floor((amount or 20) / 5), 2, 22))
	elseif name == "Jump" then
		self.dust:Emit(4)
	elseif name == "Step" then
		self.dust:Emit(1)
	elseif name == "Fire" and self.muzzle then
		self.muzzleSparks:Emit(8)
		self.muzzleSmoke:Emit(3)
		flash(self.muzzle, 9)
	elseif name == "Tear" and self.muzzle then
		self.muzzleSparks:Emit(20)
	elseif name == "Hook" and at then
		-- Sparks where the hook bit, left behind in the world for the moment they last
		local spot = Instance.new("Attachment")
		spot.WorldPosition = at
		spot.Parent = workspace.Terrain
		local burst = sparks(spot)
		burst.SpreadAngle = Vector2.new(180, 180)
		burst:Emit(18)
		flash(spot, 14)
		task.delay(1, function()
			spot:Destroy()
		end)
	end
end

-- Every frame, for the player's own character: air streaks past the eye at speed.
function Effects:render(camera: CFrame, speed: number)
	if self.air then
		self.air.CFrame = camera * CFrame.new(0, 0, -22)
		self.streaks.Rate = math.clamp((speed - 42) * 2.5, 0, 110)
	end
end

return Effects
