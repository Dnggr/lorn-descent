-- Checks the route data against what the player can actually do.
return function(t)
	local Build = game:GetService("ServerStorage").Build
	local C = require(game:GetService("ReplicatedStorage").Movement.Config)
	local Routes = require(Build.Routes)
	local Halls = require(game:GetService("ReplicatedStorage").World.Halls)
	local expect = t.expect

	local function eachStep(visit)
		for i = 2, #Halls do
			for _, steps in Routes.of(Halls[i]) do
				for _, step in steps do
					visit(step)
				end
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

	t.test("a canyon's runs stay inside it", function()
		for seed = 1, 60 do
			local at = 0
			for run, steps in Routes.canyon(seed, seed % 4 + 1) do
				expect.truthy(#steps > 0)
				at += Routes.measure(steps) * (if run % 2 == 1 then 1 else -1)
				expect.truthy(run % 2 == 1 or at > Routes.Crossing)
			end
		end
	end)

	t.test("gaps widen from chapter to chapter", function()
		expect.truthy(hardest(Routes.Veins) < hardest(Routes.Lanterns[1]))
		expect.truthy(hardest(Routes.Lanterns[1]) < hardest(Routes.Still))
	end)
end
