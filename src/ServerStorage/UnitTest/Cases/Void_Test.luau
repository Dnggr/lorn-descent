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

	t.test("a far mass is dressed in a few parts, bands widening away from its near end", function()
		local model = Instance.new("Model")
		local kit = Kit.new(model, CFrame.identity)
		local centre, size = Vector3.new(0, -3250, 0), Vector3.new(120, 6500, 300)
		Void.dress(kit, centre, size, 0, -1, "z", { rows = 2, ribs = 1500, ember = true })
		local bands, glows, dead, ribs = {}, 0, 0, 0
		for _, part in model:GetChildren() do
			expect.truthy(not part.CanCollide and not part.CastShadow)
			if part.Name == "FarBand" then
				table.insert(bands, -part.Position.Y)
				-- round the whole mass
				expect.truthy(part.Size.X > size.X and part.Size.Z > size.Z)
			elseif part.Name == "Glow" then
				glows += 1
				expect.truthy(part.Position.Y < 0 and part.Position.Y > -1300)
				-- muted: an old bulb, dim and near grey, never a machine colour
				local c = part.Color
				expect.truthy(math.max(c.R, c.G, c.B) <= 0.55 and math.max(c.R, c.G, c.B) - math.min(c.R, c.G, c.B) <= 0.3)
			elseif part.Name == "FarWindows" then
				dead += 1
			elseif part.Name == "FarRib" then
				ribs += 1
			end
		end
		table.sort(bands)
		expect.equal(#bands, #Void.BANDS)
		for k = 3, #bands do
			expect.truthy(bands[k] - bands[k - 1] > bands[k - 1] - bands[k - 2]) -- storeys, not stripes
		end
		expect.equal(dead, 4)
		expect.equal(glows, 1)
		expect.equal(ribs, 4)
		expect.truthy(#model:GetChildren() <= 17)
		model:Destroy()
	end)

	t.test("a built layer has no giant columns, and every pier stem is dressed", function()
		local layer = workspace:FindFirstChild("LayerOne")
		if not layer then
			return
		end
		local stems, bands = 0, 0
		for _, part in layer:GetDescendants() do
			expect.truthy(part.Name ~= "GiantColumn")
			if part.Name == "PierMass" then -- one to a pier; a stem is cut in several
				stems += 1
			elseif part.Name == "FarBand" then
				bands += 1
			end
		end
		expect.truthy(stems > 0 and bands >= stems * 4)
	end)

	t.test("the gorge is wider than any hall was, and nearer than the haze's reach", function()
		for chapter = 1, 4 do
			expect.truthy(Void.WIDE >= 480 and Void.WIDE < Void.reach(chapter))
			expect.truthy(Void.reach(chapter) >= 2000)
		end
		expect.truthy(Void.reach(1) >= Void.reach(4)) -- the air thickens on the way down
	end)
end
