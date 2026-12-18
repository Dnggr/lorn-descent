-- How the city's big machinery moves. Everything follows the shared server clock, so all players see the same.
-- A mover's attributes:
--   Drift (Vector3, world): back and forth once per Cycle seconds, starting at Phase (0 to 1)
--   Spin  (Vector3, own axes): radians per second; Sway: swings this many radians each way per Cycle
--   Shift (Vector3, world): slides there in one tremor and back in the next; Turn: turns this much in every tremor
--   Climb (Vector3, world): goes there steadily once per Cycle seconds (from Phase), then starts again from home. An
--     endless line: things spaced along it so that the step back lands each on where the next one was.
local Movers = {}

Movers.Period = 42 -- seconds from one tremor to the next
Movers.Length = 9

local function ease(x: number): number
	return x * x * (3 - 2 * x)
end

-- The tremor at a time: its number, how far it has got (0 to 1, then 1 until the next), and how hard it shakes.
function Movers.tremor(t: number): (number, number, number)
	local progress = math.min(t % Movers.Period / Movers.Length, 1)
	return t // Movers.Period, progress, if progress < 1 then math.sin(progress * math.pi) ^ 0.6 else 0
end

-- Where a mover that rests at home is at a time.
function Movers.at(home: CFrame, spec, t: number): CFrame
	local move, turn = Vector3.zero, CFrame.identity
	if spec.Drift or spec.Sway then
		local wave = math.cos((t / (spec.Cycle or 20) + (spec.Phase or 0)) % 1 * math.pi * 2)
		if spec.Drift then
			move += spec.Drift * (0.5 - wave / 2)
		end
		if spec.Sway then
			local swing = spec.Sway * wave
			turn *= CFrame.Angles(swing.X, swing.Y, swing.Z)
		end
	end
	if spec.Climb then
		move += spec.Climb * ((t / (spec.Cycle or 20) + (spec.Phase or 0)) % 1)
	end
	if spec.Spin then
		turn *= CFrame.fromAxisAngle(spec.Spin.Unit, t * spec.Spin.Magnitude % (math.pi * 2))
	end
	if spec.Shift or spec.Turn then
		local index, progress = Movers.tremor(t)
		local done = ease(progress)
		if spec.Shift then
			move += spec.Shift * (if index % 2 == 0 then done else 1 - done)
		end
		if spec.Turn then
			turn *= CFrame.fromAxisAngle(spec.Turn.Unit, spec.Turn.Magnitude * (index % 1000 + done))
		end
	end
	return CFrame.new(move) * home * turn
end

return Movers
