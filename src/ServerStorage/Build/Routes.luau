-- The route through chapters II to IV as data: what each hop asks of the player, and the deck it lands on.
-- Difficulty lives here: wider gaps, smaller decks, longer chains and fewer checkpoints further down.
--   gap = studs from edge to edge, drop = how much lower the next deck is, len/width = the landing deck.
local C = require(game:GetService("ReplicatedStorage").Movement.Config)

local Routes = {}

-- Chapter II: learn each move on its own, with roomy landings.
Routes.Veins = {
	{ kind = "start", len = 36, width = 24, checkpoint = true },
	{ kind = "jump", gap = 16, drop = 6, len = 26, width = 20 },
	{ kind = "swing", gap = 82, drop = 12, len = 30, width = 22 },
	{ kind = "abseil", gap = 2, drop = 58, len = 34, width = 22 },
	{ kind = "jump", gap = 18, drop = 8, len = 22, width = 18 },
	{ kind = "wire", gap = 104, drop = 40, len = 36, width = 24 },
	{ kind = "wallRun", count = 1, drop = 14, len = 34, width = 40 },
	{ kind = "ledges", count = 3, gap = 8, pad = 11, drop = 13, len = 30, width = 24, checkpoint = true },
	{ kind = "swing", gap = 86, drop = 12, len = 28, width = 20 },
	{ kind = "abseil", gap = 2, drop = 62, len = 32, width = 20 },
	{ kind = "jump", gap = 19, drop = 8, len = 22, width = 16 },
	{ kind = "wire", gap = 112, drop = 44, len = 34, width = 22 },
	{ kind = "jump", gap = 18, drop = 10, len = 20, width = 16 },
	{ kind = "abseil", gap = 2, drop = 58, len = 34, width = 24 },
}

-- Chapter III: three runs down a street, crossing at each end. Moves start to chain.
Routes.Lanterns = {
	{
		{ kind = "start", len = 54, width = 22, checkpoint = true },
		{ kind = "jump", gap = 20, drop = 7, len = 18, width = 14 },
		{ kind = "swing", gap = 90, drop = 14, len = 24, width = 16 },
		{ kind = "jump", gap = 21, drop = 8, len = 16, width = 14 },
		{ kind = "wallRun", count = 2, drop = 26, len = 26, width = 40 },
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
		{ kind = "jump", gap = 20, drop = 7, len = 28, width = 22, checkpoint = true },
		{ kind = "wallRun", count = 2, drop = 26, len = 26, width = 40 },
		{ kind = "abseil", gap = 2, drop = 70, len = 22, width = 14 },
		{ kind = "jump", gap = 21, drop = 8, len = 20, width = 14 },
	},
}

-- Chapter IV: pillar tops, double swings and three-wall chains.
Routes.Still = {
	{ kind = "start", len = 34, width = 24, checkpoint = true },
	{ kind = "pillars", count = 5, gap = 20, pad = 8, drop = 4, len = 16, width = 14 },
	{ kind = "doubleSwing", gap = 150, drop = 20, len = 34, width = 18 },
	{ kind = "jump", gap = 22, drop = 8, len = 14, width = 12 },
	{ kind = "wallRun", count = 3, drop = 38, len = 24, width = 40 },
	{ kind = "wire", gap = 136, drop = 52, len = 20, width = 14 },
	{ kind = "pillars", count = 6, gap = 21, pad = 8, drop = 4, len = 30, width = 24, checkpoint = true },
	{ kind = "abseil", gap = 2, drop = 74, len = 18, width = 12 },
	{ kind = "doubleSwing", gap = 154, drop = 20, len = 30, width = 16 },
	{ kind = "pillars", count = 4, gap = 21, pad = 7, drop = 5, len = 14, width = 12 },
	{ kind = "wallRun", count = 3, drop = 38, len = 22, width = 40 },
	{ kind = "swing", gap = 94, drop = 14, len = 30, width = 18 },
}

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

-- The widest gap a full-speed jump clears when landing this much lower.
function Routes.jumpRange(drop: number): number
	local airTime = (C.JumpSpeed + math.sqrt(C.JumpSpeed ^ 2 + 2 * C.Gravity * drop)) / C.Gravity
	return airTime * C.SprintSpeed
end

return Routes
