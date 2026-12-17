-- Camera shake. Anything can add to it; the movement camera samples it once per frame.
-- It only offsets and rolls the view: turning the camera would pull the player's aim away.
local GuiService = game:GetService("GuiService")

local Shake = {}

local energy, steady = 0, 0

-- A jolt, from 0 to 1, that dies away.
function Shake.add(amount: number)
	energy = math.min(energy + amount, 1)
end

-- A rumble that lasts for as long as it is kept above zero.
function Shake.hold(amount: number)
	steady = amount
end

function Shake.sample(dt: number): CFrame
	energy = math.max(energy - dt * 1.1, 0)
	local amount = math.max(energy, steady) ^ 1.5
	if GuiService.ReducedMotionEnabled then
		amount *= 0.15
	end
	if amount < 0.001 then
		return CFrame.identity
	end
	local t = os.clock() * 13
	return CFrame.new(math.noise(t, 1) * 0.9 * amount, math.noise(t, 7) * 1.1 * amount, 0) * CFrame.Angles(0, 0, math.noise(t, 13) * 0.06 * amount)
end

return Shake
