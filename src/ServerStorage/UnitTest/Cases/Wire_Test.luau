-- Tests for ReplicatedStorage.Movement.Wire: what one player's game tells the others about its body.
return function(t)
	local Wire = require(game:GetService("ReplicatedStorage").Movement.Wire)
	local expect = t.expect

	t.test("a pose goes out and comes back the same", function()
		local input = { state = "WallRun", speed = 31.5, low = false, rise = -12, wall = -1 }
		local hook = Vector3.new(10, -200, 35)
		local back, hookBack = Wire.unpack(Wire.pack(input, hook))
		expect.equal(back.state, "WallRun")
		expect.near(back.speed, 31.5, 1e-3)
		expect.equal(back.low, false)
		expect.near(back.rise, -12, 1e-3)
		expect.equal(back.wall, -1)
		expect.equal(hookBack, hook)
		local none, noHook = Wire.unpack(Wire.pack({ state = "Slide", speed = 0, low = true, rise = 0, wall = 0 }, nil))
		expect.equal(none.state, "Slide")
		expect.equal(none.low, true)
		expect.equal(noHook, nil)
	end)

	t.test("what a cheat or a bug might send is turned away", function()
		expect.truthy(Wire.check(Wire.pack({ state = "Ground", speed = 20, low = false, rise = 0, wall = 0 }, nil)))
		expect.falsy(Wire.check(99, 20, false, 0, 0, nil))
		expect.falsy(Wire.check("Ground", 20, false, 0, 0, nil))
		expect.falsy(Wire.check(1, 0 / 0, false, 0, 0, nil))
		expect.falsy(Wire.check(1, math.huge, false, 0, 0, nil))
		expect.falsy(Wire.check(1, 20, "yes", 0, 0, nil))
		expect.falsy(Wire.check(1, 20, false, 0, 5, nil))
		expect.falsy(Wire.check(1, 20, false, 0, 0, "there"))
		expect.falsy(Wire.check(1, 20, false, 0, 0, Vector3.new(0 / 0, 0, 0)))
		expect.falsy(Wire.check())
	end)

	t.test("only the things that happen to a body can be announced", function()
		for _, name in { "Jump", "Land", "Fire", "Hook", "Tear", "Step" } do
			expect.truthy(Wire.checkEvent(name, 10))
		end
		expect.truthy(Wire.checkEvent("Jump", nil))
		expect.falsy(Wire.checkEvent("Explode", 1))
		expect.falsy(Wire.checkEvent("Land", "hard"))
		expect.falsy(Wire.checkEvent("Land", 0 / 0))
	end)
end
