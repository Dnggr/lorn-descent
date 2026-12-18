-- Tests for ReplicatedStorage.World.Movers.
return function(t)
	local Movers = require(game:GetService("ReplicatedStorage").World.Movers)
	local expect = t.expect
	local home = CFrame.new(10, 20, 30)
	local period = Movers.Period

	t.test("a drifting mover goes out and comes back", function()
		local spec = { Drift = Vector3.new(0, 100, 0), Cycle = 10 }
		expect.near((Movers.at(home, spec, 0).Position - home.Position).Magnitude, 0, 1e-3)
		expect.near(Movers.at(home, spec, 5).Position.Y, 120, 1e-3)
		expect.near(Movers.at(home, spec, 10).Position.Y, 20, 1e-3)
	end)

	t.test("a climbing mover rises steadily and starts again from home", function()
		local spec = { Climb = Vector3.new(0, 60, 0), Cycle = 30 }
		expect.near(Movers.at(home, spec, 0).Y, 20, 1e-3)
		expect.near(Movers.at(home, spec, 15).Y, 50, 1e-3)
		expect.near(Movers.at(home, spec, 29.9).Y, 79.8, 1e-3)
		expect.near(Movers.at(home, spec, 30).Y, 20, 1e-3)
	end)

	t.test("a shift happens in one tremor and is undone in the next", function()
		local spec = { Shift = Vector3.new(50, 0, 0) }
		expect.near(Movers.at(home, spec, 0).X, 10, 1e-3)
		expect.near(Movers.at(home, spec, period - 1).X, 60, 1e-3)
		expect.near(Movers.at(home, spec, period * 2 - 1).X, 10, 1e-3)
	end)

	t.test("the ground only shakes during a tremor", function()
		local _, _, during = Movers.tremor(Movers.Length / 2)
		local _, done, after = Movers.tremor(Movers.Length + 1)
		expect.truthy(during > 0.9)
		expect.equal(done, 1)
		expect.equal(after, 0)
	end)

	t.test("nothing jumps, even where one tremor period meets the next", function()
		local spec = { Shift = Vector3.new(90, 0, 0), Turn = Vector3.new(0, math.pi / 2, 0), Drift = Vector3.new(0, 80, 0), Cycle = 13, Spin = Vector3.new(0, 0, 1) }
		local last = Movers.at(home, spec, 1000)
		for i = 1, 60 * 90 do
			local now = Movers.at(home, spec, 1000 + i / 60)
			expect.truthy((now.Position - last.Position).Magnitude < 1.5)
			expect.truthy(now.XVector:Dot(last.XVector) > 0.99)
			last = now
		end
	end)
end
