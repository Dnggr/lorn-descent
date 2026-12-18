-- Tests for ReplicatedStorage.World.Badges: which badge a moment earns, and that none is sent before it exists.
return function(t)
	local World = game:GetService("ReplicatedStorage").World
	local Badges = require(World.Badges)
	local Story = require(World.Story)
	local Timing = require(World.Timing)
	local Halls = require(World.Halls)
	local expect = t.expect
	local GATE = #Story

	t.test("seven badges, each with a name and a line to describe it", function()
		expect.equal(#Badges.LIST, 7)
		local keys = {}
		for _, badge in Badges.LIST do
			expect.truthy(type(badge.name) == "string" and #badge.name > 0)
			expect.truthy(type(badge.description) == "string" and #badge.description > 0)
			expect.truthy(type(badge.id) == "number")
			expect.falsy(keys[badge.key])
			keys[badge.key] = true
		end
		for _, key in { "chapter1", "chapter2", "chapter3", "chapter4", "gate", "unbroken", "logs" } do
			expect.truthy(keys[key])
		end
	end)

	t.test("a badge whose id is still 0 is never sent", function()
		for _, badge in Badges.LIST do
			expect.equal(Badges.id(badge.key), if badge.id ~= 0 then badge.id else nil)
		end
		expect.equal(Badges.id("no such badge"), nil)
	end)

	t.test("a pad earns its chapter: the first at the first pad, the second at the Column's", function()
		expect.equal(Badges.forPad(1)[1], "chapter1")
		expect.equal(Badges.forPad(Timing.startOf(4))[1], "chapter2")
		expect.equal(Badges.forPad(Timing.startOf(7))[1], "chapter3")
		expect.equal(Badges.forPad(Timing.startOf(10))[1], "chapter4")
		expect.equal(Badges.forPad(Timing.startOf(4) - 1)[1], "chapter1")
		expect.equal(#Badges.forPad(0), 0)
		expect.equal(Halls[4].chapter, 2)
	end)

	t.test("the gate earns the gate; without a fall, only for a whole descent timed from the first pad", function()
		local keys = Badges.forGate({ seconds = 2000, falls = 0 })
		expect.truthy(table.find(keys, "gate") and table.find(keys, "unbroken"))
		expect.falsy(table.find(Badges.forGate({ seconds = 2000, falls = 1 }), "unbroken"))
		-- begun partway down (a save from before, or a skip): no telling whether it fell, so no badge
		expect.falsy(table.find(Badges.forGate({ seconds = nil, falls = 0 }), "unbroken"))
		expect.truthy(table.find(Badges.forGate({ falls = 3 }), "gate"))
		expect.equal(GATE, Timing.endOf(#Halls))
	end)

	t.test("every log heard, the gate's included, earns the last", function()
		expect.equal(#Badges.forHeard(GATE - 1), 0)
		expect.equal(Badges.forHeard(GATE)[1], "logs")
	end)

	t.test("a chapter's badge is for reaching it on foot, not for being taken to a friend in it", function()
		local chapterThree = Timing.startOf(7) -- Lantern Rows, the first hall of chapter III
		expect.equal(Badges.forWalk(chapterThree, nil)[1], "chapter3")
		expect.equal(Badges.forWalk(chapterThree + 2, 3)[1], nil) -- carried into chapter III, walking on inside it
		expect.equal(Badges.forWalk(Timing.startOf(10), 3)[1], "chapter4") -- carried into III, then walked down to IV
		expect.equal(#Badges.forWalk(0, nil), 0)
	end)
end
