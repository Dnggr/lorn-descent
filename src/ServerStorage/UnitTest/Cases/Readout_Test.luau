-- Tests for ReplicatedStorage.World.Readout: what the HUD says about depth, checkpoints and falls.
return function(t)
	local World = game:GetService("ReplicatedStorage").World
	local Readout = require(World.Readout)
	local Chapters = require(World.Chapters)
	local Story = require(World.Story)
	local expect = t.expect

	t.test("depth is metres below the roof, never above it", function()
		expect.equal(Readout.metres(0), 0)
		expect.equal(Readout.metres(250), 0) -- on the skyline above the roof
		expect.equal(Readout.metres(-100), 28) -- Roblox's own rule: a stud is 0.28 m
		expect.equal(Readout.metres(-Chapters.gateDepth), math.floor(Chapters.gateDepth * 0.28))
	end)

	t.test("big numbers are grouped in threes", function()
		expect.equal(Readout.group(0), "0")
		expect.equal(Readout.group(999), "999")
		expect.equal(Readout.group(2140), "2 140")
		expect.equal(Readout.group(1234567), "1 234 567")
	end)

	t.test("the depth line", function()
		expect.equal(Readout.depth(-7643), "2 140 m")
		expect.equal(Readout.depth(30), "0 m")
	end)

	t.test("the checkpoint line counts every pad on the way down", function()
		expect.equal(Readout.total, #Story)
		expect.equal(Readout.checkpoint(7, -7643), `CHECKPOINT 7/{#Story} · 2 140 m`)
	end)

	t.test("how far down the whole descent, from roof to gate", function()
		expect.equal(Readout.progress(100), 0)
		expect.near(Readout.progress(-Chapters.gateDepth / 2), 0.5, 1e-6)
		expect.equal(Readout.progress(-Chapters.gateDepth * 2), 1)
	end)

	t.test("a pad the server has not saved is asked for again, once a second, while standing on it", function()
		-- Just after a warp the server has not seen the player arrive and refuses the pad
		expect.equal(Readout.askAgain(12, 11, 0, 100), true)
		expect.equal(Readout.askAgain(12, 11, 99.5, 100), false) -- asked half a second ago
		expect.equal(Readout.askAgain(12, 11, 98.9, 100), true)
		expect.equal(Readout.askAgain(12, 12, 0, 100), false) -- saved
		expect.equal(Readout.askAgain(12, 30, 0, 100), false) -- an earlier pad, already passed
		expect.equal(Readout.askAgain(12, nil, 0, 100), true) -- nothing heard from the server yet
	end)

	t.test("a fall gets a line, and the next fall a different one", function()
		local first, second = Readout.fallen(1), Readout.fallen(2)
		expect.truthy(type(first) == "string" and #first > 0 and #first < 40)
		expect.truthy(first ~= second)
		expect.equal(Readout.fallen(1 + Readout.fallLines), first) -- they come round again
	end)
end
