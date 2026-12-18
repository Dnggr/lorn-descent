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

	t.test("with the hook set to click, its lessons say click and click again, not hold", function()
		for _, input in { "Keyboard", "Touch", "Gamepad" } do
			for _, id in { "hook", "fling" } do
				local text = Lessons.text(id, input, "click")
				expect.truthy(#text > 8 and #text < 90)
				expect.falsy(string.find(text, "HOLD", 1, true))
				expect.falsy(string.find(text, "Let go of", 1, true))
			end
		end
		expect.truthy(Lessons.text("hook", "Keyboard", "click"):find("CLICK") ~= nil)
		expect.truthy(Lessons.text("fling", "Gamepad", "click"):find("R2") ~= nil)
		expect.equal(Lessons.text("hook", "Keyboard", "hold"), Lessons.text("hook", "Keyboard"))
		expect.equal(Lessons.text("slide", "Keyboard", "click"), Lessons.text("slide", "Keyboard"))
	end)

	t.test("slide and rope lessons say tap by default, and hold only in hold mode", function()
		for _, input in { "Keyboard", "Touch", "Gamepad" } do
			for _, id in { "slide", "reel" } do
				local tap = Lessons.text(id, input, "hold", "tap")
				expect.truthy(string.find(string.lower(tap), "tap", 1, true))
				expect.equal(Lessons.text(id, input), tap) -- tap is the default
				local held = Lessons.text(id, input, "hold", "hold")
				expect.truthy(#held > 8 and #held < 90)
				expect.falsy(string.find(string.lower(held), "tap", 1, true))
			end
		end
	end)

	t.test("the hook lesson names hooks and rings, not lit steel", function()
		for _, input in { "Keyboard", "Touch", "Gamepad" } do
			expect.falsy(string.find(Lessons.text("hook", input), "Lit steel", 1, true))
			expect.falsy(string.find(Lessons.text("hook", input, "click"), "Lit steel", 1, true))
		end
	end)

	t.test("the crawl lesson does not ask for C to be held through a low way: it holds by itself", function()
		for _, input in { "Keyboard", "Touch", "Gamepad" } do
			expect.falsy(string.find(Lessons.text("crawl", input), "Hold", 1, true))
		end
	end)

	t.test("only known lessons can be saved", function()
		expect.truthy(Lessons.valid("hook"))
		expect.falsy(Lessons.valid("fly"))
		expect.falsy(Lessons.valid(7))
	end)

	t.test("the red ring's lesson does not wait for the quiet between lessons: a fall is short", function()
		local teacher = Lessons.teacher()
		expect.equal(teacher:step(10, { aimHold = true }, {}), "hook")
		local learned = { hook = true }
		expect.equal(teacher:step(11, {}, learned), nil) -- the hook was taken: quiet now
		expect.equal(teacher:step(11.2, { red = true }, learned), "tear") -- but not for the red ring
	end)

	t.test("the red ring's lesson takes over from one that is less urgent", function()
		local teacher = Lessons.teacher()
		expect.equal(teacher:step(10, { running = true }, {}), "slide")
		expect.equal(teacher:step(10.5, { running = true, red = true }, {}), "tear")
	end)

	t.test("the red ring's words fit someone falling and someone just back on a pad", function()
		local text = Lessons.text("tear", "Keyboard")
		expect.truthy(string.find(text, "red", 1, true) or string.find(text, "Red", 1, true))
		expect.falsy(string.find(text, "Throw it before you fall", 1, true)) -- the old line, said to someone already falling
	end)

	t.test("a fling is a release while carried fast, not a drop after reeling in", function()
		expect.truthy(Lessons.flung(Vector3.new(50, 10, 0))) -- swung and let go: carried on across
		expect.truthy(Lessons.flung(Vector3.new(30, 25, 30)))
		expect.falsy(Lessons.flung(Vector3.new(4, 38, 2))) -- reeled straight up and let go
		expect.falsy(Lessons.flung(Vector3.new(10, -60, 0))) -- dropping
	end)
end
