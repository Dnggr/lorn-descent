-- The air of each place: banks of fog below the player, things drifting in it, and dust when the city trembles.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local World = ReplicatedStorage:WaitForChild("World")
local Chapters = require(World:WaitForChild("Chapters"))
local Movers = require(World:WaitForChild("Movers"))
local Shake = require(World:WaitForChild("Shake"))

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local FOG_BELOW = 75
local TREMOR_SHAKE = 0.6

-- What floats in the air of each chapter: sunlit dust, embers going up, lamp motes, ash coming down
local DRIFTING = {
	{ color = Color3.fromRGB(255, 214, 160), rate = 14, size = 0.22, rise = 0.3, wind = Vector3.new(5, 0, 2) },
	{ color = Color3.fromRGB(255, 128, 60), rate = 26, size = 0.3, rise = 5, wind = Vector3.new(1, 0, 1) },
	{ color = Color3.fromRGB(255, 150, 220), rate = 18, size = 0.34, rise = 0.8, wind = Vector3.new(0, 0, 1.5) },
	{ color = Color3.fromRGB(206, 222, 255), rate = 40, size = 0.28, rise = -4, wind = Vector3.new(2, 0, 0) },
}

local function emitter(name: string, size: Vector3, texture: string): (Part, ParticleEmitter)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	local particles = Instance.new("ParticleEmitter")
	particles.Texture = texture
	particles.Shape = Enum.ParticleEmitterShape.Box
	particles.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	particles.Speed = NumberRange.new(0)
	particles.LightInfluence = 0
	particles.Parent = part
	part.Parent = workspace
	return part, particles
end

local function fadeTo(transparency: number): NumberSequence
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, transparency),
		NumberSequenceKeypoint.new(0.7, transparency), NumberSequenceKeypoint.new(1, 1) })
end

local bank, fog = emitter("FogBank", Vector3.new(380, 30, 380), SMOKE)
fog.Size = NumberSequence.new(60, 95)
fog.Transparency = fadeTo(0.72)
fog.Lifetime = NumberRange.new(13, 20)
fog.Rate = 7
fog.Rotation = NumberRange.new(0, 360)
fog.RotSpeed = NumberRange.new(-3, 3)
fog.Acceleration = Vector3.new(0.5, 0.06, 0.3)

local cloud, motes = emitter("Motes", Vector3.new(90, 50, 90), SPARK)
motes.Transparency = fadeTo(0.25)
motes.Lifetime = NumberRange.new(5, 8)
motes.LightEmission = 1

local ceiling, dust = emitter("TremorDust", Vector3.new(130, 2, 130), SMOKE)
dust.Size = NumberSequence.new(2, 9)
dust.Transparency = fadeTo(0.72)
dust.Lifetime = NumberRange.new(2.5, 4)
dust.Acceleration = Vector3.new(0, -14, 0)
dust.Rate = 0

local showing = -1 -- the chapter whose air is showing (0: the Mouth's)
RunService.PreRender:Connect(function()
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local eye = workspace.CurrentCamera.CFrame.Position
	local onRoof = root.Position.Y > -5
	local chapter = Chapters.indexAt(root.Position.Y)
	local now = workspace:GetServerTimeNow()
	local _, _, strength = Movers.tremor(now)

	bank.Position = if onRoof then Vector3.new(eye.X, 10, eye.Z) else eye - Vector3.yAxis * FOG_BELOW
	cloud.Position = eye
	ceiling.Position = eye + Vector3.yAxis * 38
	-- (the Mouth is the first chapter's, but its air has no colour: its dust is grey, so its red is the only colour)
	local mouth = Chapters.inProof(root.Position)
	local which = if mouth then 0 else chapter
	if which ~= showing then
		showing = which
		local air = DRIFTING[chapter]
		local color = if mouth then Chapters.proof.mood.AirColor else Chapters[chapter].mood.AirColor
		motes.Color = ColorSequence.new(if mouth then Color3.fromRGB(214, 214, 214) else air.color)
		motes.Size = NumberSequence.new(air.size)
		motes.Rate = air.rate
		motes.Acceleration = air.wind * 0.3 + Vector3.yAxis * air.rise * 0.4
		fog.Color = ColorSequence.new(color)
		dust.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.25))
	end
	local tight = workspace:GetAttribute("Tight") == true
	-- it would fill a corridor; and in the Mouth (Chapters.proof) the well's own air is the haze: a bank of sprites
	-- under the player there only filled the drop below with milk, and its overdraw cost a fifth of a millisecond
	fog.Enabled = not tight and not Chapters.inProof(root.Position)
	dust.Rate = if onRoof or tight then 0 else strength * 30
	-- The haze breathes slowly, and thickens while the city moves
	Chapters.fog = 1 + 0.1 * math.sin(now * 0.17 % (math.pi * 2)) + 0.22 * strength
	Shake.hold(strength * TREMOR_SHAKE)
end)
