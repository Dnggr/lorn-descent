-- What the analytics are told: the steps of a first session (Roblox's onboarding funnel), their names, which step a
-- checkpoint completes, and the fields of the custom events. Pure; ServerScriptService.Analytics sends them.
-- Step numbers are kept by the dashboard for ever: add steps at the end, never renumber.
local Chapters = require(script.Parent.Chapters)
local Halls = require(script.Parent.Halls)
local Story = require(script.Parent.Story)

local Funnel = {}

local GATE = #Story -- the last checkpoint is the gate

local function title(name: string): string
	return (string.gsub(string.lower(name), "(%a)([%w']*)", function(first, rest)
		return string.upper(first) .. rest
	end))
end

local function hallName(hall: number): string
	return title(Halls[hall].name)
end

-- 1 joined, 2 the menu closed, 3 the first pad (in hall 1, on the roof), then each hall from the second on (a chapter
-- starts at halls 4, 7 and 10), then the gate. Only what must come in this order is a step: the first hold taken is
-- the custom event "First Hook", because a player taken to a friend can reach deep halls before ever hooking.
-- (Renumbered once, on 2026-12-18, before the place was published; from publishing on, never again.)
Funnel.STEPS = { "Joined", "Menu Closed", "First Checkpoint" }
for hall = 2, #Halls do
	local chapter = Chapters[Halls[hall].chapter]
	table.insert(Funnel.STEPS, string.format("Hall %02d · %s %s", hall, chapter.number, hallName(hall)))
end
table.insert(Funnel.STEPS, "The Gate")

local NUMBER = {}
for step, name in Funnel.STEPS do
	NUMBER[name] = step
end

function Funnel.step(name: string): number
	return NUMBER[name]
end

-- The step for reaching a hall. Hall 1 is reached at the first checkpoint.
function Funnel.hallStep(hall: number): number
	return if hall == 1 then NUMBER["First Checkpoint"] else 2 + hall
end

-- Which hall a checkpoint is in, or nil for a number that is no checkpoint.
function Funnel.hallOf(index: number): number?
	return Story.hallOf[index]
end

-- The steps a checkpoint completes the first time it is reached: the first in a hall opens that hall.
function Funnel.forCheckpoint(index: number): { number }
	local hall = Funnel.hallOf(index)
	if not hall then
		return {}
	end
	local steps = {}
	if index == 1 or Funnel.hallOf(index - 1) ~= hall then
		table.insert(steps, Funnel.hallStep(hall))
	end
	if index == GATE then
		table.insert(steps, NUMBER["The Gate"])
	end
	return steps
end

-- Custom fields: where the player is (the hall of their checkpoint, and the checkpoint), and one more thing.
function Funnel.fields(checkpoint: number, extra: string?): { [string]: string }
	local hall = Funnel.hallOf(checkpoint)
	return {
		CustomField01 = if hall then string.format("Hall - %02d %s", hall, hallName(hall)) else "Hall - 00 Roof",
		CustomField02 = "Checkpoint - " .. checkpoint,
		CustomField03 = extra,
	}
end

local BUCKETS = { 2, 5, 10, 20, 40, 60, 120 }

-- How long a session was, as one of a few buckets.
function Funnel.minutes(seconds: number): string
	local minutes = seconds / 60
	local low = 0
	for _, high in BUCKETS do
		if minutes < high then
			return string.format("Minutes - %d-%d", low, high)
		end
		low = high
	end
	return string.format("Minutes - %d+", low)
end

-- Lets each player's reports through no more often than once every `gap` seconds.
function Funnel.pace(gap: number)
	local last = {}
	local pace = {}
	function pace:allow(who: any, now: number): boolean
		if last[who] and now - last[who] < gap then
			return false
		end
		last[who] = now
		return true
	end
	function pace:forget(who: any)
		last[who] = nil
	end
	return pace
end

return Funnel
