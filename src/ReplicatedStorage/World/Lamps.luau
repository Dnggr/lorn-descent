-- The costly part of the light: which lamps throw shadows and show a shaft in the haze, and how dark the dark is.
-- Pure, so the choice can be tested; LightClient does the work.
local Lamps = {}

Lamps.SHADOWS = 5 -- lamps that throw shadows at once: each one is drawn again from the lamp's side
Lamps.SHADOW_REACH = 75
Lamps.SHAFTS = 8 -- lamps whose light is seen as a cone in the haze
Lamps.SHAFT_REACH = 220
-- Milliseconds the graphics card may spend on a frame. 150 frames a second leaves 6.7; the mean is held under MEAN
-- and the slow frames of the moment under WORST, so that turning to the busiest view does not drop below 150.
Lamps.MEAN = 5.5
Lamps.WORST = 7
-- What one shadow-throwing lamp costs, measured in the MicroProfiler at a pad in the Column: its shadow map is
-- drawn and then filtered (EVSM), about 0.7 ms a lamp whatever is near it. The lens blur costs about 2.3.
Lamps.COST = 0.7
Lamps.LENS_COST = 2.3
Lamps.ADD_AFTER = 4 -- seconds of calm after any change before a lamp more is tried; one less never waits
Lamps.DARK = 0.6 -- under the lid, the light between lamps is this much of what the chapter's mood asks for

-- Of lamps at these distances, the nearest few within reach, as a set of their places in the list.
-- kept is the set chosen last time: those count as a fifth nearer, so that two lamps about as far away as each
-- other do not swap back and forth.
function Lamps.nearest(distances: { number }, most: number, reach: number, kept: { [number]: boolean }?): { [number]: boolean }
	local order = {}
	for index, distance in distances do
		if distance <= reach then
			table.insert(order, { index, if kept and kept[index] then distance * 0.8 else distance })
		end
	end
	table.sort(order, function(a, b)
		return a[2] < b[2]
	end)
	local picked = {}
	for place = 1, math.min(most, #order) do
		picked[order[place][1]] = true
	end
	return picked
end

-- Milliseconds the graphics card took over the last frame, or nil before anything is drawn. Stats.PerformanceStats
-- would say the same but only to plugins: read from a LocalScript it fails, and the budget never moved.
function Lamps.graphicsTime(stats: any): number?
	local seconds = stats.RenderGPUFrameTime
	return if type(seconds) == "number" and seconds > 0 then seconds * 1000 else nil
end

-- The mean of recent frame times, and the slow ones: the time that one frame in ten is slower than. A lone slow
-- frame (Studio draws its own things now and then) does not count; a view that is slow for a while does.
function Lamps.spread(frames: { number }): (number, number)
	if #frames == 0 then
		return 0, 0
	end
	local sorted, total = table.clone(frames), 0
	for _, ms in frames do
		total += ms
	end
	table.sort(sorted)
	return total / #frames, sorted[math.ceil(#sorted * 0.9)]
end

-- Whether the frames are over the marks, a little before them so that the next slower view still fits.
local function over(mean: number, high: number): boolean
	return mean > Lamps.MEAN - 0.05 or high > Lamps.WORST - 0.4
end
-- Whether something costing this much more would still leave the frames under the marks.
local function room(mean: number, high: number, cost: number): boolean
	return mean + cost < Lamps.MEAN - 0.25 and high + cost < Lamps.WORST - 0.7
end

-- How many lamps may throw shadows, given how many do now, the spread of recent frames, and the seconds since the
-- number last changed. One less as soon as the frames are over; one more only when it would fit and things have
-- been calm for wait seconds (see patience).
function Lamps.budget(current: number, mean: number, high: number, calm: number, wait: number?): number
	if over(mean, high) then
		return math.max(current - 1, 0)
	elseif calm >= (wait or Lamps.ADD_AFTER) and room(mean, high, Lamps.COST) then
		return math.min(current + 1, Lamps.SHADOWS)
	end
	return current
end

-- How long to wait before trying one more lamp, after one is given up that lasted this many seconds. Given up soon,
-- one more does not fit here, so each try waits twice as long as the last; one that held for a while starts afresh.
Lamps.KEPT = 20
Lamps.MOST_WAIT = 64
function Lamps.patience(wait: number, lasted: number): number
	if lasted > Lamps.KEPT then
		return Lamps.ADD_AFTER
	end
	return math.min(wait * 2, Lamps.MOST_WAIT)
end

-- Whether far things are blurred as through a lens: it costs more than three shadows, so only with every shadow
-- on and room to spare, and it is the first thing given up.
function Lamps.blur(on: boolean, shadows: number, mean: number, high: number, calm: number): boolean
	if on then
		return not over(mean, high)
	end
	return shadows >= Lamps.SHADOWS and calm >= Lamps.ADD_AFTER and room(mean, high, Lamps.LENS_COST)
end

-- Whether the sun throws shadows, on the roof. Measured on the roof's first pad: about 0.9 ms, a fixed cost of its
-- cascades however few things cast (switching off every caster below the lid, or the skyline's, changed nothing).
-- It is the last thing given up, only once no lamp throws one, and taken back only when it fits; the sun's light,
-- its colour, the haze and its rays stay either way.
Lamps.SUN_COST = 0.9
function Lamps.sun(on: boolean, shadows: number, mean: number, high: number, calm: number): boolean
	if on then
		return shadows > 0 or not over(mean, high)
	end
	return calm >= Lamps.ADD_AFTER and room(mean, high, Lamps.SUN_COST)
end

function Lamps.dark(color: Color3): Color3
	return Color3.new(color.R * Lamps.DARK, color.G * Lamps.DARK, color.B * Lamps.DARK)
end

return Lamps
