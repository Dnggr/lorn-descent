-- The costly part of the light: which lamps throw shadows and show a shaft in the haze, and how dark the dark is.
-- Pure, so the choice can be tested; LightClient does the work.
local Lamps = {}

Lamps.SHADOWS = 5 -- lamps that throw shadows at once: each one is drawn again from the lamp's side
Lamps.SHADOW_REACH = 75
Lamps.SHAFTS = 8 -- lamps whose light is seen as a cone in the haze
Lamps.SHAFT_REACH = 220
Lamps.FRAME = 6 -- milliseconds the graphics card may spend on a frame: 150 frames a second leaves 6.7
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

-- How many lamps may throw shadows, given how many do now and how long the graphics card takes over a frame.
-- Each shadow costs it about a tenth of FRAME; between the two marks nothing changes, so the number settles.
function Lamps.budget(current: number, milliseconds: number): number
	if milliseconds > Lamps.FRAME * 0.95 then
		return math.max(current - 1, 0)
	elseif milliseconds < Lamps.FRAME * 0.7 then
		return math.min(current + 1, Lamps.SHADOWS)
	end
	return current
end

-- Whether far things are blurred as through a lens: it costs a third of FRAME, so only with room to spare.
function Lamps.blur(on: boolean, shadows: number, milliseconds: number): boolean
	if on then
		return milliseconds < Lamps.FRAME * 0.95
	end
	return shadows >= Lamps.SHADOWS and milliseconds < Lamps.FRAME * 0.5
end

function Lamps.dark(color: Color3): Color3
	return Color3.new(color.R * Lamps.DARK, color.G * Lamps.DARK, color.B * Lamps.DARK)
end

return Lamps
