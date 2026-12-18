-- Tests for ServerStorage.Build.Void: the pieces of the gorge that are too big for one part.
return function(t)
	local Build = game:GetService("ServerStorage").Build
	local Void = require(Build.Void)
	local Kit = require(Build.Kit)
	local expect = t.expect

	t.test("chunks are equal, no longer than max, and add up", function()
		for _, length in { 10, 2000, 2001, 4350, 12000 } do
			local count, piece = Void.chunks(length, 2000)
			expect.truthy(piece <= 2000)
			expect.near(count * piece, length, 0.001)
			expect.equal(count, math.ceil(length / 2000))
		end
	end)

	t.test("a slab is cut on every axis that is too long", function()
		local model = Instance.new("Model")
		local parts = Void.slab(Kit.new(model, CFrame.identity), "Test", "Mega", Vector3.zero, Vector3.new(20, 4350, 3500))
		expect.equal(#parts, 6)
		for _, part in parts do
			expect.truthy(part.Size.Y <= 2000 and part.Size.Z <= 2000 and not part.CanCollide)
		end
		model:Destroy()
	end)

	t.test("a holed wall leaves its opening empty", function()
		local model = Instance.new("Model")
		local parts = Void.holed(Kit.new(model, CFrame.identity), "Test", "Mega", Vector3.zero, Vector3.new(700, 900, 20), { -19, 19, -100, -44 })
		expect.truthy(#parts >= 4)
		for _, part in parts do
			local low, high = part.Position - part.Size / 2, part.Position + part.Size / 2
			expect.truthy(high.X <= -19 or low.X >= 19 or high.Y <= -100 or low.Y >= -44)
		end
		model:Destroy()
	end)

	t.test("the gorge is wider than any hall was, and nearer than the haze's reach", function()
		for chapter = 1, 4 do
			expect.truthy(Void.WIDE >= 480 and Void.WIDE < Void.reach(chapter))
			expect.truthy(Void.reach(chapter) >= 2000)
		end
		expect.truthy(Void.reach(1) >= Void.reach(4)) -- the air thickens on the way down
	end)
end
