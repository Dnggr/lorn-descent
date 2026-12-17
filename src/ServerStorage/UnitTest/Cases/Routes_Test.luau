-- Checks the route data against what the player can actually do.
return function(t)
	local Build = game:GetService("ServerStorage").Build
	local C = require(game:GetService("ReplicatedStorage").Movement.Config)
	local Routes = require(Build.Routes)
	local expect = t.expect

	local function eachStep(visit)
		for _, steps in { Routes.Veins, Routes.Lanterns[1], Routes.Lanterns[2], Routes.Lanterns[3], Routes.Still } do
			for _, step in steps do
				visit(step)
			end
		end
	end
	local function hardest(steps): number
		local widest = 0
		for _, step in steps do
			if step.kind == "jump" or step.kind == "pillars" then
				widest = math.max(widest, step.gap)
			end
		end
		return widest
	end

	t.test("every jump is inside a sprinting jump's reach", function()
		eachStep(function(step)
			if step.kind == "jump" or step.kind == "pillars" or step.kind == "ledges" then
				expect.truthy(step.gap <= Routes.jumpRange(step.drop) * 0.96)
			end
		end)
	end)

	t.test("no jump between decks can kill", function()
		eachStep(function(step)
			if step.kind == "jump" or step.kind == "pillars" or step.kind == "ledges" then
				local impact = math.sqrt(C.JumpSpeed ^ 2 + 2 * C.Gravity * step.drop)
				expect.truthy(impact < C.SafeImpact + 15)
			end
		end)
	end)

	t.test("ropes are long enough for every descent", function()
		eachStep(function(step)
			if step.kind == "abseil" then
				expect.truthy(step.drop + 13 < C.MaxRope)
			end
		end)
	end)

	t.test("gaps widen from chapter to chapter", function()
		expect.truthy(hardest(Routes.Veins) < hardest(Routes.Lanterns[1]))
		expect.truthy(hardest(Routes.Lanterns[1]) < hardest(Routes.Still))
	end)
end
