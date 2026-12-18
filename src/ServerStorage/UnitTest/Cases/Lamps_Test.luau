-- Tests for ReplicatedStorage.World.Lamps: which lamps get the costly treatment.
return function(t)
	local Lamps = require(game:GetService("ReplicatedStorage").World.Lamps)
	local expect = t.expect

	local function count(set): number
		local n = 0
		for _ in set do
			n += 1
		end
		return n
	end

	t.test("the nearest few are taken, and no more than asked", function()
		local picked = Lamps.nearest({ 50, 10, 30, 20, 40 }, 2, 100)
		expect.equal(count(picked), 2)
		expect.truthy(picked[2] and picked[4])
	end)

	t.test("none beyond reach, however few there are", function()
		local picked = Lamps.nearest({ 150, 10, 101 }, 3, 100)
		expect.equal(count(picked), 1)
		expect.truthy(picked[2])
		expect.equal(count(Lamps.nearest({}, 3, 100)), 0)
		expect.equal(count(Lamps.nearest({ 5, 6 }, 0, 100)), 0)
	end)

	t.test("a lamp already chosen is kept unless another is clearly nearer", function()
		-- or two lamps at about the same distance would swap every moment, and their shadows would blink
		local kept = Lamps.nearest({ 30, 29 }, 1, 100, { [1] = true })
		expect.truthy(kept[1])
		local swapped = Lamps.nearest({ 30, 12 }, 1, 100, { [1] = true })
		expect.truthy(swapped[2])
	end)

	t.test("the budget asks for 150 frames a second, and no single view much slower", function()
		expect.truthy(Lamps.MEAN <= 1000 / 150 and Lamps.MEAN < Lamps.WORST)
		expect.truthy(Lamps.WORST <= 7)
		expect.truthy(Lamps.COST > 0 and Lamps.LENS_COST > Lamps.COST)
	end)

	t.test("the graphics time is read from what a LocalScript may read", function()
		-- Stats.PerformanceStats needs a plugin's rights: LightClient read nothing there, and never judged at all
		local stats = setmetatable({ RenderGPUFrameTime = 0.0062 }, {
			__index = function(_, key)
				error(`The current thread cannot read '{key}' (lacking capability Plugin)`)
			end,
		})
		expect.near(Lamps.graphicsTime(stats), 6.2, 1e-6)
		expect.equal(Lamps.graphicsTime({ RenderGPUFrameTime = 0 }), nil) -- nothing drawn yet
	end)

	t.test("the spread of recent frames: their mean, and how slow the slow ones are", function()
		local frames = {}
		for i = 1, 20 do
			frames[i] = 5
		end
		frames[7] = 15 -- one frame in which Studio draws its own things does not make the view slow
		local mean, high = Lamps.spread(frames)
		expect.near(mean, 5.5, 0.01)
		expect.equal(high, 5)
		for i = 1, 6 do
			frames[i] = 8 -- but a view that is slow for a while does
		end
		local _, slow = Lamps.spread(frames)
		expect.equal(slow, 8)
		local none, nothing = Lamps.spread({})
		expect.equal(none, 0)
		expect.equal(nothing, 0)
	end)

	t.test("a shadow is given up at once when the mean or the slow frames pass their marks", function()
		local calm = Lamps.ADD_AFTER + 1
		expect.equal(Lamps.budget(2, Lamps.MEAN + 0.3, Lamps.MEAN + 1, calm), 1)
		-- a smoothed mean can look fine while some views are far too slow: those count too
		expect.equal(Lamps.budget(2, Lamps.MEAN - 0.8, Lamps.WORST + 0.2, calm), 1)
		expect.equal(Lamps.budget(2, Lamps.MEAN + 0.3, Lamps.MEAN + 1, 0.6), 1) -- no waiting to give one up
		expect.equal(Lamps.budget(0, Lamps.MEAN * 3, Lamps.WORST * 3, calm), 0)
	end)

	t.test("a shadow is taken back only when one more would still fit, and the frames have been calm", function()
		local calm = Lamps.ADD_AFTER + 1
		local room = Lamps.MEAN - Lamps.COST - 0.4
		expect.equal(Lamps.budget(0, room, room + 0.5, calm), 1)
		expect.equal(Lamps.budget(0, room, room + 0.5, Lamps.ADD_AFTER * 0.5), 0) -- just changed: wait
		-- under the marks, but one more lamp would push it over: leave well alone
		local close = Lamps.MEAN - Lamps.COST * 0.5
		expect.equal(Lamps.budget(1, close, close + 0.5, calm), 1)
		expect.equal(Lamps.budget(1, room, Lamps.WORST - Lamps.COST - 0.1, calm), 1)
		expect.equal(Lamps.budget(Lamps.SHADOWS, 0.5, 1, calm), Lamps.SHADOWS)
	end)

	t.test("a lamp that had to be given up soon is tried again later each time, not every few seconds", function()
		-- or a shadow would come and go every five seconds where one more only just fits
		expect.equal(Lamps.patience(Lamps.ADD_AFTER, 2), Lamps.ADD_AFTER * 2)
		expect.equal(Lamps.patience(Lamps.ADD_AFTER * 2, 2), Lamps.ADD_AFTER * 4)
		expect.equal(Lamps.patience(Lamps.MOST_WAIT, 2), Lamps.MOST_WAIT)
		expect.equal(Lamps.patience(Lamps.ADD_AFTER * 8, Lamps.KEPT + 1), Lamps.ADD_AFTER) -- it held: start afresh
		local room = Lamps.MEAN - Lamps.COST - 0.4
		local wait = Lamps.ADD_AFTER * 4
		expect.equal(Lamps.budget(0, room, room + 0.5, wait - 1, wait), 0)
		expect.equal(Lamps.budget(0, room, room + 0.5, wait + 1, wait), 1)
		expect.equal(Lamps.budget(1, Lamps.MEAN, Lamps.WORST, 0, wait), 0) -- giving up never waits
	end)

	t.test("the lens blur is the last thing on and the first thing off", function()
		local calm = Lamps.ADD_AFTER + 1
		expect.falsy(Lamps.blur(false, Lamps.SHADOWS - 1, 1, 1.5, calm))
		expect.falsy(Lamps.blur(false, Lamps.SHADOWS, Lamps.MEAN - Lamps.LENS_COST * 0.5, Lamps.MEAN, calm))
		expect.truthy(Lamps.blur(false, Lamps.SHADOWS, 1, 1.5, calm))
		expect.falsy(Lamps.blur(false, Lamps.SHADOWS, 1, 1.5, 0.5)) -- not straight after a change
		expect.truthy(Lamps.blur(true, Lamps.SHADOWS, Lamps.MEAN - 0.5, Lamps.MEAN, calm)) -- once on it stays, while there is room
		expect.falsy(Lamps.blur(true, Lamps.SHADOWS, Lamps.MEAN + 0.1, Lamps.MEAN + 1, calm))
		expect.falsy(Lamps.blur(true, Lamps.SHADOWS, 3, Lamps.WORST + 0.1, calm))
	end)

	t.test("the dark of a chapter keeps its colour and loses its strength", function()
		local dim = Lamps.dark(Color3.fromRGB(200, 100, 50))
		expect.truthy(dim.R < 200 / 255 * 0.7 and dim.R > 0.1)
		expect.near(dim.G / dim.R, 0.5, 0.02)
		expect.near(dim.B / dim.R, 0.25, 0.02)
	end)

	t.test("the sun's shadows are the last thing given up, and taken back only with room for them", function()
		-- over the mark with lamp shadows still on: those go first, the sun's stay
		expect.truthy(Lamps.sun(true, 1, 6.2, 6.8, 10))
		-- over with no lamp shadow left: the sun's go
		expect.falsy(Lamps.sun(true, 0, 6.2, 6.8, 10))
		-- under the mark: kept
		expect.truthy(Lamps.sun(true, 0, 5.1, 6.0, 10))
		-- off: back only after calm, and only where they fit
		expect.falsy(Lamps.sun(false, 0, 5.2, 6.0, 10)) -- 5.2 + their cost is over
		expect.falsy(Lamps.sun(false, 0, 4.0, 5.0, 1)) -- not calm yet
		expect.truthy(Lamps.sun(false, 0, 4.0, 5.0, 10))
	end)
end
