-- The routes as data: what each hop asks of the player, and the deck it lands on.
-- Difficulty lives here: wider gaps, smaller decks, longer chains and fewer checkpoints further down.
--   task = which of the chapter's three things to switch on stands there, remnant = who lives there.
--   gap = studs from edge to edge, drop = how much lower the next deck is, len/width = the landing deck.
local C = require(game:GetService("ReplicatedStorage").Movement.Config)

local Routes = {}

-- The Column: learn each move on its own, then two in a row.
Routes.Veins = {
	{ kind = "start", len = 36, width = 24, checkpoint = true, remnant = "tender" },
	{ kind = "jump", gap = 16, drop = 6, len = 26, width = 20 },
	{ kind = "swing", gap = 82, drop = 12, len = 30, width = 22 },
	{ kind = "abseil", gap = 2, drop = 58, len = 34, width = 22 },
	{ kind = "jump", gap = 18, drop = 8, len = 22, width = 18 },
	{ kind = "wire", gap = 104, drop = 40, len = 36, width = 24 },
	{ kind = "wallRun", count = 1, drop = 14, len = 34, width = 40, task = 1 },
	{ kind = "ledges", count = 3, gap = 8, pad = 11, drop = 13, len = 30, width = 24, checkpoint = true },
	{ kind = "swing", gap = 86, drop = 12, len = 28, width = 20 },
	{ kind = "abseil", gap = 2, drop = 62, len = 32, width = 20 },
	{ kind = "jump", gap = 19, drop = 8, len = 22, width = 16 },
	{ kind = "wire", gap = 112, drop = 44, len = 34, width = 22 },
	{ kind = "jump", gap = 18, drop = 10, len = 20, width = 16 },
	{ kind = "wallRun", count = 2, drop = 26, len = 30, width = 40, task = 2 },
	{ kind = "swing", gap = 88, drop = 12, len = 26, width = 18 },
	{ kind = "ledges", count = 4, gap = 9, pad = 10, drop = 13, len = 30, width = 24, checkpoint = true },
	{ kind = "wire", gap = 116, drop = 46, len = 28, width = 18 },
	{ kind = "jump", gap = 19, drop = 8, len = 20, width = 16 },
	{ kind = "swing", gap = 90, drop = 14, len = 24, width = 18 },
	{ kind = "abseil", gap = 2, drop = 66, len = 26, width = 18 },
	{ kind = "pillars", count = 3, gap = 18, pad = 10, drop = 4, len = 20, width = 16 },
	{ kind = "wallRun", count = 2, drop = 26, len = 28, width = 40, task = 3 },
	{ kind = "wire", gap = 118, drop = 46, len = 26, width = 18 },
	{ kind = "jump", gap = 19, drop = 8, len = 20, width = 16 },
	{ kind = "abseil", gap = 2, drop = 62, len = 34, width = 24 },
}

-- Lantern Rows: five runs back and forth down a street. Moves start to chain.
-- Odd runs go away from the entrance, even runs come back.
Routes.Lanterns = {
	{
		{ kind = "start", len = 54, width = 22, checkpoint = true, remnant = "keeper" },
		{ kind = "jump", gap = 20, drop = 7, len = 18, width = 14 },
		{ kind = "swing", gap = 90, drop = 14, len = 24, width = 16 },
		{ kind = "jump", gap = 21, drop = 8, len = 16, width = 14 },
		{ kind = "wallRun", count = 2, drop = 26, len = 26, width = 40, task = 1 },
		{ kind = "abseil", gap = 2, drop = 64, len = 26, width = 16 },
		{ kind = "jump", gap = 20, drop = 7, len = 18, width = 14 },
	},
	{
		{ kind = "ledges", count = 4, gap = 10, pad = 9, drop = 13, len = 20, width = 14 },
		{ kind = "wire", gap = 120, drop = 46, len = 24, width = 16 },
		{ kind = "jump", gap = 21, drop = 7, len = 16, width = 14 },
		{ kind = "swing", gap = 92, drop = 14, len = 24, width = 16 },
	},
	{
		{ kind = "jump", gap = 20, drop = 7, len = 28, width = 22, remnant = "child", checkpoint = true },
		{ kind = "wallRun", count = 2, drop = 26, len = 26, width = 40, task = 2 },
		{ kind = "abseil", gap = 2, drop = 70, len = 22, width = 14 },
		{ kind = "jump", gap = 21, drop = 8, len = 18, width = 14 },
		{ kind = "swing", gap = 92, drop = 14, len = 22, width = 16 },
	},
	{
		{ kind = "swings", count = 2, gap = 150, drop = 20, len = 34, width = 18 },
		{ kind = "jump", gap = 21, drop = 8, len = 14, width = 12 },
		{ kind = "wire", gap = 124, drop = 48, len = 20, width = 14 },
	},
	{
		{ kind = "jump", gap = 20, drop = 7, len = 28, width = 22, checkpoint = true },
		{ kind = "pillars", count = 3, gap = 20, pad = 8, drop = 5, len = 16, width = 14 },
		{ kind = "wallRun", count = 3, drop = 38, len = 24, width = 40, task = 3 },
		{ kind = "abseil", gap = 2, drop = 72, len = 22, width = 14 },
	},
}

-- The Yard: pillar tops, chained swings and walls, with little floor anywhere.
Routes.Still = {
	{ kind = "start", len = 34, width = 24, checkpoint = true, remnant = "listener" },
	{ kind = "pillars", count = 5, gap = 20, pad = 8, drop = 4, len = 16, width = 14 },
	{ kind = "swings", count = 2, gap = 150, drop = 20, len = 34, width = 18 },
	{ kind = "jump", gap = 22, drop = 8, len = 14, width = 12 },
	{ kind = "wallRun", count = 3, drop = 38, len = 24, width = 40, task = 1 },
	{ kind = "wire", gap = 136, drop = 52, len = 20, width = 14 },
	{ kind = "pillars", count = 6, gap = 21, pad = 8, drop = 4, len = 30, width = 24, checkpoint = true },
	{ kind = "abseil", gap = 2, drop = 74, len = 18, width = 12 },
	{ kind = "swings", count = 2, gap = 154, drop = 20, len = 30, width = 16 },
	{ kind = "pillars", count = 4, gap = 21, pad = 7, drop = 5, len = 14, width = 12 },
	{ kind = "wallRun", count = 3, drop = 38, len = 22, width = 40, task = 2 },
	{ kind = "swing", gap = 94, drop = 14, len = 24, width = 16 },
	{ kind = "jump", gap = 22, drop = 8, len = 28, width = 22, checkpoint = true },
	{ kind = "wire", gap = 136, drop = 52, len = 18, width = 12 },
	{ kind = "pillars", count = 5, gap = 21, pad = 7, drop = 5, len = 14, width = 12 },
	{ kind = "swings", count = 3, gap = 222, drop = 28, len = 32, width = 26 },
	{ kind = "abseil", gap = 2, drop = 78, len = 16, width = 12 },
	{ kind = "pillars", count = 6, gap = 22, pad = 7, drop = 5, len = 16, width = 16 },
	{ kind = "wallRun", count = 3, drop = 38, len = 22, width = 40, task = 3 },
	{ kind = "jump", gap = 22, drop = 8, len = 14, width = 12 },
	{ kind = "swings", count = 2, gap = 154, drop = 20, len = 30, width = 18 },
}

-- Made routes --------------------------------------------------------------------------------------
-- The other halls draw their hops from these ranges, which the hand-made routes and the bot have proved.
local LEVELS = {
	{ jump = { 14, 16 }, fall = { 6, 8 }, swing = { 76, 82 }, wire = { 94, 104 }, abseil = { 48, 58 }, walls = 1, ledges = { 3, 8, 11 }, pillars = { 2, 16, 11 }, len = { 26, 32 }, width = { 20, 24 } },
	{ jump = { 17, 19 }, fall = { 7, 9 }, swing = { 82, 88 }, wire = { 104, 116 }, abseil = { 56, 66 }, walls = 2, ledges = { 4, 9, 10 }, pillars = { 3, 18, 10 }, len = { 22, 28 }, width = { 17, 22 } },
	{ jump = { 19, 21 }, fall = { 7, 8 }, swing = { 88, 92 }, wire = { 116, 124 }, abseil = { 62, 70 }, walls = 2, ledges = { 4, 10, 9 }, pillars = { 3, 20, 8 }, len = { 20, 24 }, width = { 15, 18 } },
	{ jump = { 21, 22 }, fall = { 7, 8 }, swing = { 90, 94 }, wire = { 122, 130 }, abseil = { 66, 74 }, walls = 2, ledges = { 4, 10, 9 }, pillars = { 3, 21, 8 }, len = { 19, 23 }, width = { 14, 17 } },
}
local BAG = { "jump", "swing", "abseil", "wallRun", "jump", "wire", "ledges", "pillars" }
Routes.Crossing = 24 -- depth of the decks where a canyon's route changes sides

-- Hands out hops in random order, every kind once before any comes round again.
local function dealer(seed: number, chapter: number)
	local random, level = Random.new(seed), LEVELS[chapter]
	local bag, last = {}, nil
	local function from(range: { number }): number
		return math.round(random:NextNumber(range[1], range[2]))
	end
	return function()
		if #bag == 0 then
			bag = table.clone(BAG)
			random:Shuffle(bag)
			if bag[#bag] == last then
				bag[1], bag[#bag] = bag[#bag], bag[1]
			end
		end
		local kind = table.remove(bag)
		last = kind
		local step = { kind = kind, len = from(level.len), width = from(level.width) }
		if kind == "jump" then
			step.gap, step.drop = from(level.jump), from(level.fall)
		elseif kind == "swing" then
			step.gap, step.drop, step.len = from(level.swing), 13, step.len + 4
		elseif kind == "wire" then
			step.gap = from(level.wire)
			step.drop = math.round(step.gap * 0.39)
		elseif kind == "abseil" then
			step.gap, step.drop = 2, from(level.abseil)
		elseif kind == "wallRun" then
			step.count, step.len, step.width = level.walls, step.len + 4, 40
			step.drop = 2 + level.walls * 12
		else
			local shape = level[kind]
			step.count, step.gap, step.pad, step.drop = shape[1], shape[2], shape[3], if kind == "ledges" then 13 else 4
		end
		return step
	end
end

-- Spreads three things to switch on and two more checkpoints over a list of hops.
local function furnish(steps)
	local count = #steps
	for i = 1, 3 do
		local step = steps[math.round(count * (i * 0.3 - 0.04))]
		step.task, step.width, step.len = i, math.max(step.width, 24), math.max(step.len, 26)
	end
	for i = 1, 2 do
		local index = math.round(count * (i * 0.3 + 0.09))
		while steps[index].task or steps[index].checkpoint do
			index += 1
		end
		local step = steps[index]
		step.checkpoint, step.width, step.len = true, math.max(step.width, 22), math.max(step.len, 26)
	end
end

local WELL_HOPS = 24
function Routes.well(seed: number, chapter: number, hops: number?)
	local deal = dealer(seed, chapter)
	local steps = { { kind = "start", len = 36, width = 24, checkpoint = true } }
	for _ = 1, hops or WELL_HOPS do
		table.insert(steps, deal())
	end
	furnish(steps)
	return steps
end

-- Runs down a canyon and back, odd ones away from the entrance. Even ones stop short of where they began,
-- with room to spare because furnishing makes some decks longer. The last run has to head away, to the way down.
local CANYON_RUNS, CANYON_REACH = 5, 620
function Routes.canyon(seed: number, chapter: number, runs: number?, reach: number?)
	local count, far = runs or CANYON_RUNS, reach or CANYON_REACH
	assert(count % 2 == 1, "a canyon needs an odd number of runs")
	local deal = dealer(seed, chapter)
	local runs, all = {}, {}
	local at = 0
	for run = 1, count do
		local steps = {}
		if run == 1 then
			table.insert(steps, { kind = "start", len = 54, width = 22, checkpoint = true })
			at = 54
		end
		local away = run % 2 == 1
		while true do
			local step = deal()
			local length = Routes.span(step) + step.len
			local stop = at + (if away then length else -length)
			if (if away then stop > far else stop < Routes.Crossing + 44) then
				break
			end
			at = stop
			table.insert(steps, step)
			table.insert(all, step)
		end
		runs[run] = steps
	end
	furnish(all)
	return runs
end

-- A hall's route as a list of runs (see World.Halls). Only the shaft's is built elsewhere.
function Routes.of(hall): { any }
	local runs
	if hall.build == "Yard" then
		return { Routes.Still }
	elseif hall.build == "Canyon" then
		runs = if hall.route then Routes[hall.route] else Routes.canyon(hall.seed, hall.chapter, hall.runs, hall.reach)
	else
		runs = { if hall.route then Routes[hall.route] else Routes.well(hall.seed, hall.chapter, hall.hops) }
	end
	if hall.who then
		runs[1][1].remnant = hall.who
	end
	return runs
end

-- Wall-run chains: plates alternate sides, with a short flight between them.
Routes.Plate = { lead = 8, length = 44, between = 6, out = 12, step = 14 }

-- Edge-to-edge distance of a hop, including any pads or plates inside it.
function Routes.span(step): number
	if step.kind == "start" then
		return 0
	elseif step.kind == "wallRun" then
		local p = Routes.Plate
		return p.lead + step.count * p.length + (step.count - 1) * p.between + p.out
	elseif step.kind == "pillars" or step.kind == "ledges" then
		return step.gap + step.count * (step.pad + step.gap)
	end
	return step.gap
end

-- How far down a hop goes. Pads each take one drop, and so does the landing.
function Routes.fall(step): number
	if step.kind == "pillars" or step.kind == "ledges" then
		return (step.count + 1) * step.drop
	end
	return step.drop or 0
end

-- Total length and drop of a list of steps.
function Routes.measure(steps): (number, number)
	local length, drop = 0, 0
	for _, step in steps do
		length += Routes.span(step) + step.len
		drop += Routes.fall(step)
	end
	return length, drop
end

-- The radius of the circle a well's route takes round its core, so that the middle of the last deck comes out
-- straight ahead of the core (+Z), where the way down leaves: half a turn, plus whole turns.
local RING_MIN = 130
function Routes.ringFor(steps): number
	local along = Routes.measure(steps) - steps[#steps].len / 2
	local halves = math.max(math.floor(along / (math.pi * RING_MIN)), 1)
	if halves % 2 == 0 then
		halves -= 1
	end
	return along / (math.pi * halves)
end

-- The widest gap a full-speed jump clears when landing this much lower.
function Routes.jumpRange(drop: number): number
	local airTime = (C.JumpSpeed + math.sqrt(C.JumpSpeed ^ 2 + 2 * C.Gravity * drop)) / C.Gravity
	return airTime * C.SprintSpeed
end

return Routes
