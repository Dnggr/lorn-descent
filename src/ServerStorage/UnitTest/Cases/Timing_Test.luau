-- Tests for ReplicatedStorage.World.Timing: time per hall and per descent, kept by the server from the pads it checks.
return function(t)
	local World = game:GetService("ReplicatedStorage").World
	local Timing = require(World.Timing)
	local Story = require(World.Story)
	local Halls = require(World.Halls)
	local expect = t.expect
	local GATE = #Story

	t.test("a hall is timed from its first pad to the next hall's first pad; the last to the gate", function()
		expect.equal(Timing.startOf(1), 1)
		expect.equal(Timing.startOf(2), 6)
		expect.equal(Timing.endOf(1), 6)
		expect.equal(Timing.startOf(4), 12)
		expect.equal(Timing.endOf(4), 15)
		expect.equal(Timing.endOf(#Halls), GATE)
		for hall = 1, #Halls - 1 do
			expect.equal(Timing.endOf(hall), Timing.startOf(hall + 1))
			expect.equal(Story.hallOf[Timing.startOf(hall)], hall)
		end
	end)

	t.test("reaching the next hall's first pad finishes a hall, with the seconds between", function()
		local descent = Timing.fresh()
		expect.equal(Timing.reach(descent, 12, 100), nil) -- the Column begins
		expect.equal(Timing.reach(descent, 13, 150), nil)
		local done = Timing.reach(descent, 15, 322)
		expect.equal(done.hall, 4)
		expect.equal(done.seconds, 222)
		-- a pad is timed the first time only: walking back to it changes nothing
		expect.equal(Timing.reach(descent, 12, 400), nil)
		expect.equal(descent.pads["12"], 100)
	end)

	t.test("a hall whose first pad was never reached in this descent has no time", function()
		local descent = Timing.fresh()
		Timing.reach(descent, 13, 50) -- resumed mid-hall from a save without times
		expect.equal(Timing.reach(descent, 15, 90), nil)
	end)

	t.test("the gate finishes the last hall and the whole descent", function()
		local descent = Timing.fresh()
		Timing.reach(descent, 1, 3)
		for hall = 2, #Halls - 1 do
			Timing.reach(descent, Timing.startOf(hall), 100 * hall)
		end
		Timing.reach(descent, Timing.startOf(#Halls), 2000)
		local done, whole = Timing.reach(descent, GATE, 2222)
		expect.equal(done.hall, #Halls)
		expect.equal(done.seconds, 222)
		expect.equal(whole, 2219)
	end)

	t.test("bests: the first time is the best, a slower one is not, a faster one is new", function()
		local bests = Timing.cleanBests(nil)
		local before, new = Timing.best(bests, 4, 300)
		expect.equal(before, nil)
		expect.truthy(new)
		before, new = Timing.best(bests, 4, 320)
		expect.equal(before, 300)
		expect.falsy(new)
		before, new = Timing.best(bests, 4, 250)
		expect.equal(before, 300)
		expect.truthy(new)
		expect.equal(bests.halls["4"], 250)
		Timing.best(bests, "descent", 2400)
		expect.equal(bests.descent, 2400)
	end)

	t.test("saves from before times were kept, or broken ones, read as empty", function()
		local descent = Timing.cleanDescent(nil)
		expect.equal(descent.elapsed, 0)
		expect.equal(descent.falls, 0)
		expect.equal(descent.chain, 0)
		expect.equal(next(descent.pads), nil)
		local odd = Timing.cleanDescent({ elapsed = "x", pads = { ["4"] = 10, ["x"] = 3, ["5"] = "y", ["99"] = 1 }, falls = -2 })
		expect.equal(odd.elapsed, 0)
		expect.equal(odd.pads["4"], 10)
		expect.equal(odd.pads["x"], nil)
		expect.equal(odd.pads["5"], nil)
		expect.equal(odd.pads["99"], nil)
		expect.equal(odd.falls, 0)
		local bests = Timing.cleanBests({ halls = { ["4"] = 200, ["13"] = 5, ["2"] = -1 }, descent = "fast" })
		expect.equal(bests.halls["4"], 200)
		expect.equal(bests.halls["13"], nil)
		expect.equal(bests.halls["2"], nil)
		expect.equal(bests.descent, nil)
	end)

	t.test("times read as minutes and seconds", function()
		expect.equal(Timing.clock(222), "3:42")
		expect.equal(Timing.clock(59.9), "0:59")
		expect.equal(Timing.clock(3725), "1:02:05")
	end)

	t.test("the line at a hall's end", function()
		expect.equal(Timing.hallLine(4, 222, 190), "THE COLUMN · 3:42 · best 3:10")
		expect.equal(Timing.hallLine(4, 180, 190), "THE COLUMN · 3:00 · new best")
		expect.equal(Timing.hallLine(4, 222, nil), "THE COLUMN · 3:42") -- the first time through
	end)

	t.test("the ending tells the whole descent", function()
		local text = Timing.ending({ seconds = 2467, best = 2395, falls = 3, chain = 9 })
		expect.equal(text, "Descent 41:07 · best 39:55 · 3 falls · longest chain 9")
		expect.equal(Timing.ending({ seconds = 2300, best = 2395, falls = 0, chain = 12 }),
			"Descent 38:20 · new best · no falls · longest chain 12")
		expect.equal(Timing.ending({ seconds = 2300, best = nil, falls = 1, chain = 2 }), "Descent 38:20 · 1 fall · longest chain 2")
		-- begun before times were kept: what is known
		expect.equal(Timing.ending({ falls = 2, chain = 0 }), "2 falls")
	end)

	-- Pads a straight line apart, 300 studs between each: the least time between two is distance over top speed
	local function apart(a: number, b: number): number
		return math.abs(b - a) * 300
	end
	local function played(upTo: number, gap: number)
		local descent = Timing.fresh()
		local results = {}
		for index = 1, upTo do
			local hall, whole = Timing.reach(descent, index, index * gap, apart)
			results[index] = { hall = hall, whole = whole }
		end
		return descent, results
	end

	t.test("a descent played pad by pad at a believable pace has a whole time", function()
		local descent, results = played(GATE, 20)
		expect.equal(results[GATE].whole, (GATE - 1) * 20)
		expect.falsy(descent.broken)
	end)

	t.test("the first pad and the gate alone are no descent: every hall's first pad must be reached, in order", function()
		local descent = Timing.fresh()
		Timing.reach(descent, 1, 0, apart)
		local _, whole = Timing.reach(descent, GATE, 5000, apart)
		expect.equal(whole, nil)
		-- every pad but one hall's first
		local skipped = Timing.fresh()
		local skip = Timing.startOf(7)
		local last = nil
		for index = 1, GATE do
			if index ~= skip then
				local _, w = Timing.reach(skipped, index, index * 30, apart)
				last = w
			end
		end
		expect.equal(last, nil)
	end)

	t.test("a pad reached sooner than the player could travel to it breaks the descent's time", function()
		local descent = Timing.fresh()
		Timing.reach(descent, 1, 0, apart)
		Timing.reach(descent, 2, 0.4, apart) -- 300 studs in 0.4 s: faster than anything in the game moves
		expect.truthy(descent.broken)
		for index = 3, GATE do
			local hall, whole = Timing.reach(descent, index, index * 20, apart)
			expect.equal(hall, nil) -- no hall time either, in a broken descent
			expect.equal(whole, nil)
		end
		expect.truthy(Timing.cleanDescent({ elapsed = 1, pads = {}, broken = true }).broken)
	end)

	t.test("a descent carried to a friend's pad has no whole time, and no time for the hall it was carried into", function()
		local descent = Timing.fresh()
		Timing.reach(descent, 1, 0)
		Timing.carry(descent, Timing.startOf(6) + 1, 100) -- went to a friend in the middle of hall 6
		expect.equal(descent.carried, true)
		local hall = Timing.reach(descent, Timing.endOf(6), 300)
		expect.equal(hall, nil) -- hall 6 was not played from its start
		Timing.reach(descent, Timing.startOf(8), 400)
		local eight = Timing.reach(descent, Timing.endOf(8), 520)
		expect.equal(eight.seconds, 120) -- a hall played whole after the carry still counts
		local _, whole = Timing.reach(descent, #Story, 900)
		expect.equal(whole, nil)
		-- kept through a save
		expect.equal(Timing.cleanDescent({ elapsed = 5, pads = {}, carried = true }).carried, true)
		expect.equal(Timing.cleanDescent({ elapsed = 5, pads = {} }).carried, nil)
	end)
end
