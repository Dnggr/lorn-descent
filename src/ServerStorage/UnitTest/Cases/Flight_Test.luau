-- Tests for ReplicatedStorage.World.Flight.
return function(t)
	local Flight = require(game:GetService("ReplicatedStorage").World.Flight)
	local expect = t.expect
	local points = { Vector3.new(0, 0, 0), Vector3.new(10, 5, 0), Vector3.new(20, 0, 30) }

	t.test("a flight passes through every point", function()
		for i, point in points do
			expect.near((Flight.curve(points, (i - 1) / 2) - point).Magnitude, 0, 1e-3)
		end
	end)

	t.test("a flight never jumps", function()
		local last = Flight.curve(points, 0)
		for i = 1, 200 do
			local now = Flight.curve(points, i / 200)
			expect.truthy((now - last).Magnitude < 1)
			last = now
		end
	end)
end
