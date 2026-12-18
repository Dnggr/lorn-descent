-- Camera shake. Anything can add to it; the movement camera samples it once per frame.
-- It only offsets and rolls the view: turning the camera would pull the player's aim away.
-- The view drifts in slow swells with a finer tremble on top, and never jumps from one frame to the next:
-- a fast, even wobble reads as the game stuttering.
local GuiService = game:GetService("GuiService")

local Shake = {}

Shake.REACH = 0.42 -- the furthest the view is ever moved, in studs

local energy, steady = 0, 0
local clock, seed, lean = 0, 1, 0

-- Three waves of different pace, between -1 and 1.
local function wave(t: number, at: number): number
	return math.clamp(math.noise(t * 1.9, at) * 1.3 + math.noise(t * 4.7, at + 11.3) * 0.5 + math.noise(t * 8.3, at + 23.9) * 0.13, -1, 1)
end

-- The shake itself at a time, for an amount from 0 to 1. seed picks which shake: no two need be alike.
function Shake.offset(t: number, amount: number, which: number): CFrame
	if amount <= 0 then
		return CFrame.identity
	end
	local size = amount ^ 1.5
	local at = which * 1.37 + 0.5
	local reach = Shake.REACH * size
	return CFrame.new(wave(t, at) * reach, wave(t, at + 41.7) * reach, 0) * CFrame.Angles(0, 0, wave(t, at + 83.1) * 0.05 * size)
end

local function fresh()
	seed = math.random() * 500
	lean = (math.random() - 0.5) * 0.9 -- each one leans its own way
end

-- A jolt, from 0 to 1, that dies away. No two are the same size.
function Shake.add(amount: number)
	if math.max(energy, steady) < 0.02 then
		fresh()
	end
	energy = math.min(energy + amount * (0.8 + math.random() * 0.4), 1)
end

-- A rumble that lasts for as long as it is kept above zero.
function Shake.hold(amount: number)
	if amount > 0 and steady <= 0 and energy < 0.02 then
		fresh()
	end
	steady = amount
end

function Shake.sample(dt: number): CFrame
	clock += dt
	energy = math.max(energy - dt * 1.1, 0)
	local amount = math.max(energy, steady)
	if GuiService.ReducedMotionEnabled then
		amount *= 0.25
	end
	if amount < 0.01 then
		return CFrame.identity
	end
	local offset = Shake.offset(clock, amount, seed)
	return CFrame.Angles(0, 0, lean) * offset * CFrame.Angles(0, 0, -lean)
end

return Shake
