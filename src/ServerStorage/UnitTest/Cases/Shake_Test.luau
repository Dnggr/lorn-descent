-- Tests for ReplicatedStorage.World.Shake: the shape of the camera's shake.
return function(t)
	local Shake = require(game:GetService("ReplicatedStorage").World.Shake)
	local expect = t.expect

	t.test("no shake, no movement", function()
		expect.equal(Shake.offset(3.7, 0, 1), CFrame.identity)
	end)

	t.test("the shake stays inside its size", function()
		for step = 0, 600 do
			local offset = Shake.offset(step / 60, 1, 5)
			expect.truthy(math.abs(offset.X) <= Shake.REACH and math.abs(offset.Y) <= Shake.REACH)
		end
		expect.truthy(Shake.REACH <= 0.6)
	end)

	t.test("from one frame to the next the view moves a little, never a jump", function()
		-- a jump between frames is what reads as the game stuttering
		local most = 0
		for step = 0, 1200 do
			local a, b = Shake.offset(step / 60, 1, 9), Shake.offset((step + 1) / 60, 1, 9)
			most = math.max(most, (a.Position - b.Position).Magnitude)
		end
		expect.truthy(most < 0.07)
		expect.truthy(most > 0.005)
	end)

	t.test("no two jolts shake the same way", function()
		local same = 0
		for step = 1, 40 do
			local a, b = Shake.offset(step / 10, 1, 2), Shake.offset(step / 10, 1, 77)
			if (a.Position - b.Position).Magnitude < 0.01 then
				same += 1
			end
		end
		expect.truthy(same < 6)
	end)

	t.test("a harder jolt moves the view further", function()
		local soft, hard = 0, 0
		for step = 0, 300 do
			soft = math.max(soft, Shake.offset(step / 60, 0.3, 4).Position.Magnitude)
			hard = math.max(hard, Shake.offset(step / 60, 1, 4).Position.Magnitude)
		end
		expect.truthy(hard > soft * 2)
	end)
end
