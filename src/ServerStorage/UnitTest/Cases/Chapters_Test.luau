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

	t.test("moods match their chapter at its own height and hold at both ends", function()
		for i = 1, 4 do
			local mood = Chapters[i].mood
			expect.near(Chapters.moodAt(mood.at).Brightness, mood.Brightness, 1e-6)
		end
		expect.near(Chapters.moodAt(900).Brightness, Chapters[1].mood.Brightness, 1e-6)
		expect.near(Chapters.moodAt(-9000).Brightness, Chapters[4].mood.Brightness, 1e-6)
	end)

	t.test("moods blend halfway between chapters", function()
		local a, b = Chapters[1].mood, Chapters[2].mood
		expect.near(Chapters.moodAt((a.at + b.at) / 2).Brightness, (a.Brightness + b.Brightness) / 2, 1e-6)
	end)
end
