-- Tests for ReplicatedStorage.World.Chapters.
return function(t)
	local Chapters = require(game:GetService("ReplicatedStorage").World.Chapters)
	local expect = t.expect

	t.test("the roof is chapter one and each threshold starts the next chapter", function()
		expect.equal(Chapters.indexAt(500), 1)
		expect.equal(Chapters.indexAt(0), 1)
		for i = 2, 4 do
			expect.equal(Chapters.indexAt(Chapters[i].top), i)
			expect.equal(Chapters.indexAt(Chapters[i].top + 1), i - 1)
		end
		expect.equal(Chapters.indexAt(-99999), 4)
	end)

	t.test("a place keeps its own mood all the way down", function()
		for i = 2, 4 do
			local top = Chapters[i].top
			expect.near(Chapters.moodAt(top - 120).Brightness, Chapters[i].mood.Brightness, 1e-6)
			expect.near(Chapters.moodAt(top + 1).Brightness, Chapters[i - 1].mood.Brightness, 1e-6)
		end
		expect.near(Chapters.moodAt(900).Brightness, Chapters[1].mood.Brightness, 1e-6)
	end)

	t.test("moods fade on the slide, without a jump at its top", function()
		local a, b = Chapters[1].mood, Chapters[2].mood
		expect.near(Chapters.moodAt(Chapters[2].top).Brightness, a.Brightness, 1e-6)
		expect.near(Chapters.moodAt(Chapters[2].top - 60).Brightness, (a.Brightness + b.Brightness) / 2, 1e-6)
	end)

	t.test("the Mouth has its own dead light, only inside it", function()
		local inside = Vector3.new(8000, -100, 300)
		expect.truthy(Chapters.inProof(inside))
		expect.falsy(Chapters.inProof(Vector3.new(0, -100, 300)))
		expect.falsy(Chapters.inProof(Vector3.new(8000, -3000, 300)))
		-- on the roof the full grey; under it the grey lets go a little so that the Lorn's red reads, never to colour
		local roof = Vector3.new(8000, 10, 300)
		expect.near(Chapters.moodFor(roof.Y, roof).Saturation, Chapters.proof.mood.Saturation, 1e-6)
		local mood = Chapters.moodFor(inside.Y, inside)
		expect.near(mood.Saturation, Chapters.proof.deep.Saturation, 1e-6)
		expect.truthy(mood.Saturation <= -0.2) -- greyer than any chapter
		expect.near(Chapters.moodFor(0, Vector3.new(0, 0, 0)).Brightness, Chapters[1].mood.Brightness, 1e-6)
		expect.near(Chapters.moodFor(0).Brightness, Chapters[1].mood.Brightness, 1e-6)
	end)
end
