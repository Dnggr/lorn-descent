-- Tests for ReplicatedStorage.World.Lessons: which lesson shows, when, and for how long.
return function(t)
	local Lessons = require(game:GetService("ReplicatedStorage").World.Lessons)
	local expect = t.expect

	t.test("nothing happening, nothing to say", function()
		local teacher = Lessons.teacher()
		expect.equal(teacher:step(10, {}, {}), nil)
	end)

	t.test("lit steel in reach teaches the hook", function()
		local teacher = Lessons.teacher()
		expect.equal(teacher:step(10, { aimHold = true }, {}), "hook")
	end)

	t.test("one lesson at a time, the most urgent first", function()
		local teacher = Lessons.teacher()
		-- falling too fast matters more than steel in reach
		expect.equal(teacher:step(10, { aimHold = true, red = true }, {}), "tear")
		-- and the shown lesson stays while it is still true, even if another becomes true
		expect.equal(teacher:step(11, { aimHold = true, red = true, running = true }, {}), "tear")
	end)

	t.test("never while a title card or a voice is up", function()
		local teacher = Lessons.teacher()
		expect.equal(teacher:step(10, { aimHold = true, card = true }, {}), nil)
		expect.equal(teacher:step(11, { aimHold = true }, {}), "hook")
		expect.equal(teacher:step(12, { aimHold = true, card = true }, {}), nil) -- a card hides it
	end)

	t.test("a learned lesson never shows, and doing the move ends the one on screen", function()
		local teacher = Lessons.teacher()
		expect.equal(teacher:step(10, { aimHold = true }, { hook = true }), nil)
		expect.equal(teacher:step(11, { running = true }, { hook = true }), "slide")
		expect.equal(teacher:step(12, { running = true }, { hook = true, slide = true }), nil)
	end)

	t.test("a few seconds of quiet between lessons", function()
		local teacher = Lessons.teacher()
		expect.equal(teacher:step(10, { aimHold = true }, {}), "hook")
		local learned = { hook = true }
		expect.equal(teacher:step(11, { running = true }, learned), nil)
		expect.equal(teacher:step(11 + Lessons.QUIET - 0.1, { running = true }, learned), nil)
		expect.equal(teacher:step(11 + Lessons.QUIET + 0.1, { running = true }, learned), "slide")
	end)

	t.test("a lesson not taken goes away, and waits a long while before it comes back", function()
		local teacher = Lessons.teacher()
		local facts = { aimHold = true }
		expect.equal(teacher:step(10, facts, {}), "hook")
		expect.equal(teacher:step(10 + Lessons.LONGEST + 0.1, facts, {}), nil)
		expect.equal(teacher:step(10 + Lessons.LONGEST + Lessons.QUIET + 1, facts, {}), nil)
		expect.equal(teacher:step(10 + Lessons.LONGEST + Lessons.AGAIN + 1, facts, {}), "hook")
	end)

	t.test("a lesson stays up long enough to read once its moment passes", function()
		local teacher = Lessons.teacher()
		expect.equal(teacher:step(10, { aimHold = true }, {}), "hook")
		expect.equal(teacher:step(10.5, {}, {}), "hook")
		expect.equal(teacher:step(10 + Lessons.SHORTEST + 0.1, {}, {}), nil)
	end)

	t.test("every lesson names the right control for each way of playing", function()
		for _, id in Lessons.IDS do
			for _, input in { "Keyboard", "Touch", "Gamepad" } do
				local text = Lessons.text(id, input)
				expect.truthy(type(text) == "string" and #text > 8 and #text < 90)
			end
		end
		expect.truthy(Lessons.text("hook", "Keyboard"):find("MOUSE") ~= nil)
		expect.truthy(Lessons.text("hook", "Touch"):find("HOOK") ~= nil)
		expect.truthy(Lessons.text("hook", "Gamepad"):find("R2") ~= nil)
		expect.truthy(Lessons.text("reel", "Touch"):find("IN") ~= nil)
		expect.equal(Lessons.text("slide", "Something new"), Lessons.text("slide", "Keyboard"))
	end)

	t.test("only known lessons can be saved", function()
		expect.truthy(Lessons.valid("hook"))
		expect.falsy(Lessons.valid("fly"))
		expect.falsy(Lessons.valid(7))
	end)
end
