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

	t.test("shadows are given up when frames run slow, and taken back when there is room", function()
		expect.equal(Lamps.budget(3, Lamps.FRAME * 1.1), 2)
		expect.equal(Lamps.budget(3, Lamps.FRAME * 0.5), 4)
		expect.equal(Lamps.budget(3, Lamps.FRAME * 0.85), 3) -- close to the limit: leave well alone
		expect.equal(Lamps.budget(0, Lamps.FRAME * 3), 0)
		expect.equal(Lamps.budget(Lamps.SHADOWS, Lamps.FRAME * 0.1), Lamps.SHADOWS)
		expect.truthy(Lamps.FRAME <= 1000 / 150) -- the user asked for 150 frames a second
	end)

	t.test("the lens blur is the last thing on and the first thing off", function()
		expect.falsy(Lamps.blur(false, Lamps.SHADOWS - 1, Lamps.FRAME * 0.2))
		expect.falsy(Lamps.blur(false, Lamps.SHADOWS, Lamps.FRAME * 0.7))
		expect.truthy(Lamps.blur(false, Lamps.SHADOWS, Lamps.FRAME * 0.4))
		expect.truthy(Lamps.blur(true, Lamps.SHADOWS, Lamps.FRAME * 0.8)) -- once on it stays, while there is room
		expect.falsy(Lamps.blur(true, Lamps.SHADOWS, Lamps.FRAME * 1.05))
	end)

	t.test("the dark of a chapter keeps its colour and loses its strength", function()
		local dim = Lamps.dark(Color3.fromRGB(200, 100, 50))
		expect.truthy(dim.R < 200 / 255 * 0.7 and dim.R > 0.1)
		expect.near(dim.G / dim.R, 0.5, 0.02)
		expect.near(dim.B / dim.R, 0.25, 0.02)
	end)
end
