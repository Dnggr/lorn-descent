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
		for _, shape in { { 5, 620 }, { 7, 620 }, { 5, 900 }, { 7, 900 } } do
			for seed = 1, 60 do
				local at = 0
				for run, steps in Routes.canyon(seed, seed % 4 + 1, shape[1], shape[2]) do
					expect.truthy(#steps > 0)
					at += Routes.measure(steps) * (if run % 2 == 1 then 1 else -1)
					expect.truthy(run % 2 == 1 or at > Routes.Crossing)
				end
			end
		end
	end)

	t.test("gaps widen from chapter to chapter", function()
		expect.truthy(hardest(Routes.Veins) < hardest(Routes.Lanterns[1]))
		expect.truthy(hardest(Routes.Lanterns[1]) < hardest(Routes.Still))
	end)

	t.test("a well's route ends straight ahead of the core", function()
		for i = 2, #Halls do
			local hall = Halls[i]
			if hall.build == "Well" then
				local steps = Routes.of(hall)[1]
				local r = Routes.ringFor(steps)
				local angle = (Routes.measure(steps) - steps[#steps].len / 2) / r
				expect.truthy(r >= 130 and r <= 260)
				expect.truthy(math.abs(math.sin(angle)) < 0.001 and math.cos(angle) < 0)
			end
		end
	end)

	t.test("a hall can ask for a longer route", function()
		expect.equal(#Routes.well(7, 2, 40), 41)
		local short, long = Routes.canyon(7, 2), Routes.canyon(7, 2, 7, 900)
		expect.equal(#short, 5)
		expect.equal(#long, 7)
		expect.truthy(Routes.measure(long[1]) > Routes.measure(short[1]))
		expect.equal(#Routes.of({ build = "Well", seed = 7, chapter = 2, hops = 30 })[1], 31)
	end)

	t.test("a canyon cannot be given an even number of runs", function()
		expect.falsy(pcall(Routes.canyon, 7, 2, 4))
	end)
end
