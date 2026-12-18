-- What a move sounds like, and how weight is felt: which loop plays at what loudness and pitch, how hard a rope
-- kicks when it catches, how a long fall builds up, how a hard landing muffles the ears, and the limits that keep
-- sounds from piling up. Pure: World/Soundscape and the clients play what this decides. Tested by Foley_Test.
local C = require(script.Parent.Config)

local Foley = {}

-- The loops that follow a move. Pitch is relative: Soundscape multiplies it by the sound's own.
Foley.LOOPS = { "Scrape", "Skim", "Whirr", "Zip" }
Foley.HEAR_RANGE = 140 -- studs beyond which another player is not heard
Foley.OTHER_LOOPS = 2 -- the others' slides and wall-runs heard at once
Foley.OTHER_SHOTS = 4 -- the others' steps, landings and hooks heard at once

local FADE = 0.035 -- seconds: loops settle within about 0.1 s and never jump in one frame, so they never click
local NEAR = 12 -- within this, another player is heard at full loudness

local function clamp01(x: number): number
	return math.clamp(x, 0, 1)
end

local function quiet(): { volume: number, pitch: number }
	return { volume = 0, pitch = 1 }
end

-- facts: state, speed, hooked (the hook has bitten), reel (studs a second: + in, - out), zip, zipSpeed.
function Foley.loops(facts): { [string]: { volume: number, pitch: number } }
	local loops = {}
	for _, name in Foley.LOOPS do
		loops[name] = quiet()
	end
	if facts.state == "Dead" then
		return loops
	end
	local speed = facts.speed
	local grind = clamp01((speed - 4) / 56)
	if facts.state == "Slide" and grind > 0 then
		loops.Scrape = { volume = 0.55 * grind, pitch = 0.9 + 0.9 * clamp01(speed / C.SlideMaxSpeed) }
	elseif facts.state == "WallRun" and grind > 0 then
		-- the same grit, lighter: feet skimming a wall, not a body on the floor
		loops.Skim = { volume = 0.3 * grind, pitch = 1.1 + 0.6 * clamp01(speed / 60) }
	end
	if facts.hooked then
		local reel = facts.reel or 0
		if reel ~= 0 then
			local rate = math.abs(reel) / C.ReelInSpeed
			loops.Whirr = { volume = if reel > 0 then 0.3 else 0.22, pitch = 0.6 + 0.8 * rate }
		end
		local zip = math.abs(facts.zipSpeed or 0)
		if facts.zip and zip > 1 then
			local x = clamp01(zip / C.ZipMaxSpeed)
			loops.Zip = { volume = 0.1 + 0.4 * x, pitch = 0.7 + 0.8 * x }
		end
	end
	return loops
end

-- Moves a loudness toward its target without a step a speaker would click on.
function Foley.fade(current: number, target: number, dt: number): number
	local value = current + (target - current) * (1 - math.exp(-dt / FADE))
	if target == 0 and value < 1e-3 then
		return 0
	end
	return value
end

-- How hard a rope catches, 0 to 1, from the speed it takes away when it goes taut after slack.
function Foley.catch(removed: number): number
	return clamp01((removed - 10) / 70)
end

-- The kick of a catch: a shake for World/Shake, and degrees the field of view pinches in.
function Foley.kick(strength: number): (number, number)
	return 0.4 * strength, 5 * strength
end

-- A fall with nothing held builds from 0 to 1 over the last part of the drop before the void takes the player
-- (Motion.voidFall), so the end is felt coming. An ordinary drop between ledges stays at 0.
function Foley.fall(drop: number, limit: number): number
	local x = clamp01((drop / limit - 0.3) / 0.7)
	return x * x * (3 - 2 * x)
end

-- The low tone under a long fall: loudness and relative pitch, rising together.
function Foley.fallTone(amount: number): (number, number)
	return 0.5 * amount, 0.45 + 0.35 * amount
end

-- How muffled the ears go after a landing, 0 to 1: only a landing that hurts.
function Foley.muffle(impact: number): number
	return clamp01((impact - C.SafeImpact) / (C.FatalImpact - C.SafeImpact))
end

-- The low-pass cutoff in hertz for a muffle: open at 0, as through a wall at 1.
function Foley.cutoff(muffle: number): number
	return 20000 * (500 / 20000) ^ clamp01(muffle)
end

-- How loud another player is at a distance, 0 to 1.
function Foley.hear(distance: number): number
	local x = clamp01((distance - NEAR) / (Foley.HEAR_RANGE - NEAR))
	return (1 - x) ^ 2
end

-- The keys of the n loudest candidates ({ key, loudness }); the silent get no voice.
function Foley.pick(candidates: { { key: any, loudness: number } }, n: number): { any }
	local heard = {}
	for _, candidate in candidates do
		if candidate.loudness > 0.01 then
			table.insert(heard, candidate)
		end
	end
	table.sort(heard, function(a, b)
		return a.loudness > b.loudness
	end)
	local keys = {}
	for i = 1, math.min(n, #heard) do
		keys[i] = heard[i].key
	end
	return keys
end

-- At most `most` one-shots in any `window` seconds: a pile of sounds at once is noise, and costs.
function Foley.limiter(most: number, window: number)
	local times = {}
	local limiter = {}
	function limiter:allow(now: number): boolean
		while times[1] and times[1] <= now - window do
			table.remove(times, 1)
		end
		if #times >= most then
			return false
		end
		table.insert(times, now)
		return true
	end
	return limiter
end

return Foley
