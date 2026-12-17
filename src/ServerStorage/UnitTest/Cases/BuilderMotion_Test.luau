-- Tests for ReplicatedStorage.World.BuilderMotion and the story's completeness.
return function(t)
	local World = game:GetService("ReplicatedStorage").World
	local Motion = require(World.BuilderMotion)
	local expect = t.expect

	t.test("knee keeps both leg segments at their length", function()
		local hip, foot = Vector3.new(0, 30, 0), Vector3.new(40, 0, 5)
		local knee = Motion.knee(hip, foot, 44, 58, Vector3.yAxis)
		expect.near((knee - hip).Magnitude, 44, 1e-2)
		expect.near((knee - foot).Magnitude, 58, 1e-2)
		expect.truthy(knee.Y > 30)
	end)

	t.test("a planted foot does not slide", function()
		local a, liftA = Motion.foot(1, 26, 0)
		local b, liftB = Motion.foot(12, 26, 0)
		expect.near(a, b, 1e-6)
		expect.near(liftA, 0, 1e-6)
		expect.near(liftB, 0, 1e-6)
	end)

	t.test("feet move continuously from stride to stride", function()
		local last = Motion.foot(0, 26, 0.3)
		for i = 1, 800 do
			local now = Motion.foot(i * 0.1, 26, 0.3)
			expect.truthy(math.abs(now - last) < 1.2)
			last = now
		end
	end)

	t.test("travel stays on the path", function()
		for time = 0, 300, 0.7 do
			expect.truthy(math.abs(Motion.travel(time, 12, 400)) <= 200)
		end
	end)

	t.test("every terminal has something to say", function()
		expect.equal(#require(World.Story), 12)
	end)
end
