-- Time per hall and per descent. The server keeps it, from the pads it has already checked the player reached, in
-- seconds played in this descent (so a rejoin carries on where it stopped). Pure: Progress does the keeping.
local Halls = require(script.Parent.Halls)
local Story = require(script.Parent.Story)
local Config = require(script.Parent.Parent.Movement.Config)

local GATE = #Story -- the last checkpoint is the gate
local HALLS = #Halls

local Timing = {}

-- Studs a second nothing in the game outruns: the fastest fall, and half again for a swing's whip. A pad reached
-- sooner than this allows from the last one was not travelled to, and the descent is no longer timed.
Timing.TOP_SPEED = Config.TerminalSpeed * 1.5

local starts = {}
for index = 1, GATE - 1 do
	local hall = Story.hallOf[index]
	if not starts[hall] then
		starts[hall] = index
	end
end

-- The pad a hall's time starts at: its first.
function Timing.startOf(hall: number): number
	return starts[hall]
end

-- The pad it stops at: the next hall's first, or the gate for the last hall.
function Timing.endOf(hall: number): number
	return if hall >= HALLS then GATE else starts[hall + 1]
end

-- carried: the player was taken to a friend's pad on the way, so the descent as a whole was not theirs to time;
-- carriedInto, the chapter they were taken into (its badge is not theirs). broken: a pad was reached faster than
-- anyone could travel to it, so nothing more in this descent is timed. last: the deepest pad reached in it.
export type Descent = {
	elapsed: number, pads: { [string]: number }, falls: number, chain: number,
	carried: boolean?, carriedInto: number?, broken: boolean?, last: number?,
}

function Timing.fresh(): Descent
	return { elapsed = 0, pads = {}, falls = 0, chain = 0 }
end

local function count(value: any): number
	return if type(value) == "number" and value >= 0 and value < 1e7 then value else 0
end

-- The descent as saved, made safe: a save from before times were kept has none, and nothing odd is trusted.
function Timing.cleanDescent(saved: any): Descent
	local descent = Timing.fresh()
	if type(saved) ~= "table" then
		return descent
	end
	descent.elapsed, descent.falls, descent.chain = count(saved.elapsed), count(saved.falls), count(saved.chain)
	descent.carried = if saved.carried == true then true else nil
	descent.carriedInto = if type(saved.carriedInto) == "number" then saved.carriedInto else nil
	descent.broken = if saved.broken == true then true else nil
	descent.last = if type(saved.last) == "number" and saved.last >= 1 and saved.last <= GATE then saved.last else nil
	if type(saved.pads) == "table" then
		for key, seconds in saved.pads do
			local index = tonumber(key)
			if index and index % 1 == 0 and index >= 1 and index <= GATE and type(seconds) == "number" and seconds >= 0 then
				descent.pads[tostring(index)] = seconds
			end
		end
	end
	return descent
end

export type Bests = { halls: { [string]: number }, descent: number? }

function Timing.cleanBests(saved: any): Bests
	local bests = { halls = {}, descent = nil }
	if type(saved) ~= "table" then
		return bests
	end
	if type(saved.halls) == "table" then
		for key, seconds in saved.halls do
			local hall = tonumber(key)
			if hall and hall % 1 == 0 and hall >= 1 and hall <= HALLS and type(seconds) == "number" and seconds > 0 then
				bests.halls[tostring(hall)] = seconds
			end
		end
	end
	if type(saved.descent) == "number" and saved.descent > 0 then
		bests.descent = saved.descent
	end
	return bests
end

-- Whether every hall's first pad was reached in this descent, each after the one above it.
local function inOrder(descent: Descent): boolean
	local before = -math.huge
	for hall = 1, HALLS do
		local at = descent.pads[tostring(starts[hall])]
		if not at or at < before then
			return false
		end
		before = at
	end
	return true
end

-- A pad reached for the first time in this descent, at this many seconds into it. distance(a, b), if given, is how
-- far apart two pads stand: a pad reached sooner after the last than Timing.TOP_SPEED allows breaks the descent.
-- Returns the hall it finishes ({ hall, seconds }) if that hall's first pad was reached in this descent too, and at
-- the gate the whole descent's seconds from the first pad, if every hall's first pad was reached in order on the way.
function Timing.reach(descent: Descent, index: number, elapsed: number, distance: ((number, number) -> number)?): ({ hall: number, seconds: number }?, number?)
	local key = tostring(index)
	if descent.pads[key] then
		return nil, nil
	end
	local last = descent.last
	if distance and last and descent.pads[tostring(last)] then
		local least = distance(last, index) / Timing.TOP_SPEED
		if elapsed - descent.pads[tostring(last)] < least then
			descent.broken = true
		end
	end
	descent.pads[key] = elapsed
	if not last or index > last then
		descent.last = index
	end
	if descent.broken then
		return nil, nil
	end
	local finished = nil
	for hall = 1, HALLS do
		if Timing.endOf(hall) == index then
			local began = descent.pads[tostring(starts[hall])]
			if began then
				finished = { hall = hall, seconds = elapsed - began }
			end
		end
	end
	local whole = nil
	if index == GATE and descent.pads["1"] and not descent.carried and inOrder(descent) then
		whole = elapsed - descent.pads["1"]
	end
	return finished, whole
end

-- The whole descent's seconds as kept, for a summary told again after a rejoin at the gate; nil if it is not timed.
function Timing.wholeOf(descent: Descent): number?
	local first, last = descent.pads["1"], descent.pads[tostring(GATE)]
	if not first or not last or descent.carried or descent.broken or not inOrder(descent) then
		return nil
	end
	return last - first
end

-- Taken to a friend's pad: from there on is played (a hall begun at its first pad is timed), but the hall it lands
-- in midway has no start, the hall it may end is not finished by it, and the descent gets no whole time.
function Timing.carry(descent: Descent, index: number, elapsed: number)
	descent.carried = true
	descent.carriedInto = if Story.hallOf[index] then Halls[Story.hallOf[index]].chapter else nil
	if not descent.last or index > descent.last then
		descent.last = index -- the next pad's pace is judged from here
	end
	local key = tostring(index)
	if not descent.pads[key] then
		descent.pads[key] = elapsed
	end
	local hall = Story.hallOf[index]
	if hall and starts[hall] and starts[hall] ~= index then
		descent.pads[tostring(starts[hall])] = nil -- that hall was not played whole
	end
end

-- Keeps a time if it is the best. which: a hall's number, or "descent". Returns the best before it, and whether
-- this one is new (the first time through always is).
function Timing.best(bests: Bests, which: number | string, seconds: number): (number?, boolean)
	local before = if which == "descent" then bests.descent else bests.halls[tostring(which)]
	local new = before == nil or seconds < before
	if new then
		if which == "descent" then
			bests.descent = seconds
		else
			bests.halls[tostring(which)] = seconds
		end
	end
	return before, new
end

-- 222 -> "3:42"; an hour or more -> "1:02:05"
function Timing.clock(seconds: number): string
	local whole = math.floor(seconds)
	if whole >= 3600 then
		return string.format("%d:%02d:%02d", whole // 3600, whole % 3600 // 60, whole % 60)
	end
	return string.format("%d:%02d", whole // 60, whole % 60)
end

-- One line at a hall's end. before: the best before this time, or nil the first time through.
function Timing.hallLine(hall: number, seconds: number, before: number?): string
	local line = `{Halls[hall].name} · {Timing.clock(seconds)}`
	if before == nil then
		return line
	elseif seconds < before then
		return line .. " · new best"
	end
	return line .. ` · best {Timing.clock(before)}`
end

-- The whole descent, for the ending: { seconds?, best? (before this one), falls, chain }.
function Timing.ending(summary): string
	local parts = {}
	if summary.seconds then
		table.insert(parts, `Descent {Timing.clock(summary.seconds)}`)
		if summary.best and summary.seconds < summary.best then
			table.insert(parts, "new best")
		elseif summary.best then
			table.insert(parts, `best {Timing.clock(summary.best)}`)
		end
	end
	local falls = summary.falls or 0
	table.insert(parts, if falls == 0 then "no falls" elseif falls == 1 then "1 fall" else `{falls} falls`)
	if (summary.chain or 0) > 0 then
		table.insert(parts, `longest chain {summary.chain}`)
	end
	return table.concat(parts, " · ")
end

return Timing
