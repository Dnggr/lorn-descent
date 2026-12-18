-- Tests for ReplicatedStorage.World.Funnel: which step of the first-session funnel a piece of progress is, the
-- names the dashboards show, and the fields of the custom events.
return function(t)
	local World = game:GetService("ReplicatedStorage").World
	local Funnel = require(World.Funnel)
	local Halls = require(World.Halls)
	local Story = require(World.Story)
	local expect = t.expect

	t.test("the steps are numbered once, in the order a first session goes", function()
		expect.equal(Funnel.STEPS[1], "Joined")
		expect.equal(Funnel.STEPS[2], "Menu Closed")
		expect.equal(Funnel.STEPS[3], "First Checkpoint")
		-- the first hook is a custom event: a player taken to a friend reaches halls before ever hooking
		expect.equal(Funnel.step("First Hook"), nil)
		expect.equal(#Funnel.STEPS, 3 + (#Halls - 1) + 1) -- then halls 2 to 12, then the gate
		expect.equal(Funnel.STEPS[#Funnel.STEPS], "The Gate")
		for step, name in Funnel.STEPS do
			expect.truthy(type(name) == "string" and #name > 0 and #name <= 50)
			expect.equal(Funnel.step(name), step)
		end
	end)

	t.test("a hall's step names its chapter, so chapters can be read off the funnel", function()
		expect.equal(Funnel.STEPS[Funnel.hallStep(4)], "Hall 04 · II The Column")
		expect.equal(Funnel.STEPS[Funnel.hallStep(12)], "Hall 12 · IV The Yard")
		expect.equal(Funnel.hallStep(1), Funnel.step("First Checkpoint")) -- the first pad is in hall 1
		expect.equal(Funnel.hallStep(2), Funnel.step("First Checkpoint") + 1) -- no gap: every step can come in order
	end)

	t.test("every checkpoint belongs to a hall, top to bottom", function()
		expect.equal(Funnel.hallOf(1), 1)
		expect.equal(Funnel.hallOf(5), 1) -- hall 1 has five pads
		expect.equal(Funnel.hallOf(6), 2)
		expect.equal(Funnel.hallOf(#Story - 1), #Halls)
		expect.equal(Funnel.hallOf(#Story), #Halls) -- the gate stands in the last hall
		local last = 1
		for index = 1, #Story do
			local hall = Funnel.hallOf(index)
			expect.truthy(hall == last or hall == last + 1)
			last = hall
		end
		expect.equal(Funnel.hallOf(0), nil)
		expect.equal(Funnel.hallOf(#Story + 1), nil)
	end)

	t.test("a checkpoint reached is the steps it completes", function()
		local first = Funnel.forCheckpoint(1)
		expect.equal(#first, 1)
		expect.equal(first[1], Funnel.step("First Checkpoint"))
		expect.equal(#Funnel.forCheckpoint(3), 0) -- inside hall 1, nothing new
		local hall2 = Funnel.forCheckpoint(6)
		expect.equal(#hall2, 1)
		expect.equal(hall2[1], Funnel.hallStep(2))
		local gate = Funnel.forCheckpoint(#Story)
		expect.equal(gate[#gate], Funnel.step("The Gate"))
		expect.equal(#Funnel.forCheckpoint(0), 0)
		expect.equal(#Funnel.forCheckpoint(999), 0)
	end)

	t.test("the custom events carry where, in at most three string fields", function()
		local fields = Funnel.fields(12, "hook")
		local count = 0
		for key, value in fields do
			count += 1
			expect.truthy(key == "CustomField01" or key == "CustomField02" or key == "CustomField03")
			expect.equal(type(value), "string")
		end
		expect.truthy(count <= 3)
		expect.equal(fields.CustomField01, "Hall - 04 The Column")
		expect.equal(fields.CustomField02, "Checkpoint - 12")
		expect.equal(fields.CustomField03, "hook")
		expect.equal(Funnel.fields(0).CustomField01, "Hall - 00 Roof") -- before the first pad
	end)

	t.test("session length is told in a few buckets, not a number per second", function()
		expect.equal(Funnel.minutes(30), "Minutes - 0-2")
		expect.equal(Funnel.minutes(200), "Minutes - 2-5")
		expect.equal(Funnel.minutes(9 * 60), "Minutes - 5-10")
		expect.equal(Funnel.minutes(25 * 60), "Minutes - 20-40")
		expect.equal(Funnel.minutes(5 * 3600), "Minutes - 120+")
	end)

	t.test("a client's reports are let through at a set pace", function()
		local gate = Funnel.pace(2)
		expect.truthy(gate:allow("a", 10))
		expect.falsy(gate:allow("a", 11))
		expect.truthy(gate:allow("b", 11)) -- each player has their own
		expect.truthy(gate:allow("a", 12.1))
		gate:forget("a")
		expect.truthy(gate:allow("a", 12.2))
	end)
end
