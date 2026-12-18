-- Tests for ReplicatedStorage.Movement.Controls: nothing has to be held to run, and the old ways stay a choice.
return function(t)
	local Movement = game:GetService("ReplicatedStorage").Movement
	local Controls = require(Movement.Controls)
	local C = require(Movement.Config)
	local expect = t.expect

	local FULL, HALF = 1, 0.5

	t.test("by default the keyboard runs with nothing held, and Shift held walks", function()
		local controls = Controls.new()
		expect.equal(controls.run, "always")
		expect.equal(Controls.top(controls, "Keyboard", false, FULL), C.SprintSpeed)
		expect.equal(Controls.top(controls, "Keyboard", true, FULL), C.WalkSpeed)
	end)

	t.test("hold to run is the old way: Shift held runs, nothing held walks", function()
		local controls = Controls.new({ run = "hold" })
		expect.equal(Controls.top(controls, "Keyboard", false, FULL), C.WalkSpeed)
		expect.equal(Controls.top(controls, "Keyboard", true, FULL), C.SprintSpeed)
	end)

	t.test("tap to switch starts running, a tap walks, the next tap runs again", function()
		local controls = Controls.new({ run = "toggle" })
		expect.equal(Controls.top(controls, "Keyboard", false, FULL), C.SprintSpeed)
		Controls.sprintPressed(controls)
		expect.equal(Controls.top(controls, "Keyboard", false, FULL), C.WalkSpeed)
		-- holding the key after the tap changes nothing: only taps switch
		expect.equal(Controls.top(controls, "Keyboard", true, FULL), C.WalkSpeed)
		Controls.sprintPressed(controls)
		expect.equal(Controls.top(controls, "Keyboard", false, FULL), C.SprintSpeed)
	end)

	t.test("a tap only switches in tap mode", function()
		local controls = Controls.new()
		Controls.sprintPressed(controls)
		expect.equal(Controls.top(controls, "Keyboard", false, FULL), C.SprintSpeed)
	end)

	t.test("a walk tapped in one mode does not carry into another", function()
		local controls = Controls.new({ run = "toggle" })
		Controls.sprintPressed(controls)
		Controls.set(controls, "always", nil)
		Controls.set(controls, "toggle", nil)
		expect.equal(Controls.top(controls, "Keyboard", false, FULL), C.SprintSpeed)
	end)

	t.test("a stick runs when pushed fully and walks when pushed gently, whatever the setting", function()
		for _, mode in Controls.RUN do
			local controls = Controls.new({ run = mode })
			for _, input in { "Gamepad", "Touch" } do
				expect.equal(Controls.top(controls, input, false, FULL), C.SprintSpeed)
				expect.equal(Controls.top(controls, input, false, HALF), C.WalkSpeed)
				expect.equal(Controls.top(controls, input, true, HALF), C.SprintSpeed) -- L3 still runs
			end
		end
	end)

	t.test("holding the hook: press fires, release lets go", function()
		local controls = Controls.new()
		expect.equal(controls.hook, "hold")
		expect.equal(Controls.hookAction(controls, "Pressed", false), "fire")
		expect.equal(Controls.hookAction(controls, "Released", true), "release")
	end)

	t.test("clicking the hook: a click fires, the next click lets go, releasing the button does nothing", function()
		local controls = Controls.new({ hook = "click" })
		expect.equal(Controls.hookAction(controls, "Pressed", false), "fire")
		expect.equal(Controls.hookAction(controls, "Released", true), nil)
		expect.equal(Controls.hookAction(controls, "Pressed", true), "release")
		expect.equal(Controls.hookAction(controls, "Released", false), nil)
	end)

	t.test("the next of each setting goes round", function()
		expect.equal(Controls.nextRun("always"), "toggle")
		expect.equal(Controls.nextRun("toggle"), "hold")
		expect.equal(Controls.nextRun("hold"), "always")
		expect.equal(Controls.nextHook("hold"), "click")
		expect.equal(Controls.nextHook("click"), "hold")
	end)

	t.test("a stored setting is checked: odd values are the default, a missing one is nil", function()
		expect.equal(Controls.clean(nil), nil)
		expect.equal(Controls.clean("junk"), nil)
		local odd = Controls.clean({ run = "sprint", hook = 4, at = "x" })
		expect.equal(odd.run, "always")
		expect.equal(odd.hook, "hold")
		expect.equal(odd.at, 0)
		local good = Controls.clean({ run = "hold", hook = "click", at = 50 })
		expect.equal(good.run, "hold")
		expect.equal(good.hook, "click")
		expect.equal(good.at, 50)
	end)

	t.test("of two settings the one changed last is kept", function()
		local old, new = { run = "hold", hook = "hold", at = 10 }, { run = "toggle", hook = "click", at = 20 }
		expect.equal(Controls.newer(old, new).run, "toggle")
		expect.equal(Controls.newer(new, old).run, "toggle")
		expect.equal(Controls.newer(nil, old).run, "hold")
		expect.equal(Controls.newer(old, nil).run, "hold")
		expect.equal(Controls.newer(nil, nil), nil)
	end)

	-- Nothing held: a slide is a tap that runs its course, lowering on the rope is a tap that pays out a length
	t.test("by default a tap of C starts a slide that holds by itself until the speed runs out", function()
		local controls = Controls.new()
		expect.equal(controls.press, "tap")
		Controls.slidePressed(controls)
		expect.truthy(Controls.low(controls, false, 30, false, true)) -- key already up, still sliding
		expect.truthy(Controls.low(controls, false, C.SlideEndSpeed + 1, false, true))
		expect.falsy(Controls.low(controls, false, C.SlideEndSpeed - 1, false, true)) -- slowed: up again
		expect.falsy(Controls.low(controls, false, 30, false, true)) -- and it stays up
	end)

	t.test("a second tap ends the slide early, and a jump ends it", function()
		local controls = Controls.new()
		Controls.slidePressed(controls)
		Controls.slidePressed(controls)
		expect.falsy(Controls.low(controls, false, 30, false, true))
		Controls.slidePressed(controls)
		Controls.jumped(controls)
		expect.falsy(Controls.low(controls, false, 30, false, true))
	end)

	t.test("a tap in the air lands in a slide; a steep floor keeps it even when slow", function()
		local controls = Controls.new()
		Controls.slidePressed(controls)
		expect.truthy(Controls.low(controls, false, 2, false, false)) -- in the air the speed is not judged
		expect.truthy(Controls.low(controls, false, 2, true, true)) -- a steep slab pulls the slide on
		expect.falsy(Controls.low(controls, false, 2, false, true))
	end)

	t.test("holding C still works in tap mode, and hold mode is the old way", function()
		local controls = Controls.new()
		expect.truthy(Controls.low(controls, true, 0, false, true))
		local old = Controls.new({ press = "hold" })
		Controls.slidePressed(old)
		expect.falsy(Controls.low(old, false, 30, false, true)) -- a tap does nothing held-mode
		expect.truthy(Controls.low(old, true, 30, false, true))
	end)

	t.test("a tap of Q pays out a set length of rope, then stops by itself", function()
		local controls = Controls.new()
		Controls.reelOutPressed(controls, true)
		local paid, steps = 0, 0
		while steps < 1000 do
			local rate = Controls.reel(controls, false, false, 0.1)
			if rate == 0 then
				break
			end
			expect.equal(rate, -C.ReelOutSpeed)
			paid += C.ReelOutSpeed * 0.1
			steps += 1
		end
		expect.truthy(math.abs(paid - Controls.PAY_OUT) <= C.ReelOutSpeed * 0.1 + 1e-6)
		expect.equal(Controls.reel(controls, false, false, 0.1), 0)
	end)

	t.test("a second tap of Q stops the rope, E takes over, letting go forgets it", function()
		local controls = Controls.new()
		Controls.reelOutPressed(controls, true)
		Controls.reel(controls, false, false, 0.1)
		Controls.reelOutPressed(controls, true)
		expect.equal(Controls.reel(controls, false, false, 0.1), 0)
		Controls.reelOutPressed(controls, true)
		expect.equal(Controls.reel(controls, true, false, 0.1), C.ReelInSpeed)
		expect.equal(Controls.reel(controls, false, false, 0.1), 0)
		Controls.reelOutPressed(controls, true)
		Controls.released(controls)
		expect.equal(Controls.reel(controls, false, false, 0.1), 0)
		Controls.reelOutPressed(controls, false) -- no rope out: nothing to pay out
		expect.equal(Controls.reel(controls, false, false, 0.1), 0)
	end)

	t.test("holding Q lowers in either mode; a tap pays out nothing in hold mode", function()
		expect.equal(Controls.reel(Controls.new(), false, true, 0.1), -C.ReelOutSpeed)
		local old = Controls.new({ press = "hold" })
		Controls.reelOutPressed(old, true)
		expect.equal(Controls.reel(old, false, false, 0.1), 0)
		expect.equal(Controls.reel(old, false, true, 0.1), -C.ReelOutSpeed)
	end)

	t.test("the hold hints: dots by default, then dots and ring, then none; kept with the rest", function()
		expect.equal(Controls.new().hints, "dots")
		expect.equal(Controls.nextHints("dots"), "both")
		expect.equal(Controls.nextHints("both"), "off")
		expect.equal(Controls.nextHints("off"), "dots")
		expect.equal(Controls.nextPress("tap"), "hold")
		local stored = Controls.clean({ run = "hold", hook = "click", press = "hold", hints = "off", at = 3 })
		expect.equal(stored.press, "hold")
		expect.equal(stored.hints, "off")
		local odd = Controls.clean({ press = 1, hints = "neon" })
		expect.equal(odd.press, "tap")
		expect.equal(odd.hints, "dots")
		local controls = Controls.new()
		Controls.set(controls, nil, nil, "hold", "both")
		expect.equal(controls.press, "hold")
		expect.equal(controls.hints, "both")
		expect.truthy(Controls.showDots(controls) and Controls.showRing(controls))
		Controls.set(controls, nil, nil, nil, "dots")
		expect.truthy(Controls.showDots(controls) and not Controls.showRing(controls))
		Controls.set(controls, nil, nil, nil, "off")
		expect.falsy(Controls.showDots(controls) or Controls.showRing(controls))
	end)

	t.test("the key hints say C and Q are taps, or held in hold mode", function()
		local line = Controls.hints("Keyboard", Controls.new())
		expect.truthy(string.find(line, "C slide (tap)", 1, true))
		expect.truthy(string.find(line, "Q let out (tap)", 1, true))
		local old = Controls.hints("Keyboard", Controls.new({ press = "hold" }))
		expect.truthy(string.find(old, "HOLD C slide", 1, true))
		expect.falsy(string.find(old, "(tap)", 1, true))
	end)

	t.test("the key hints say what Shift and the hook do now, and how to change them", function()
		local line = Controls.hints("Keyboard", Controls.new())
		expect.truthy(string.find(line, "SHIFT walk", 1, true))
		expect.truthy(string.find(line, "HOLD LMB hook", 1, true))
		expect.truthy(string.find(line, "R run: always", 1, true))
		expect.truthy(string.find(line, "H hook: hold", 1, true))
		local other = Controls.hints("Keyboard", Controls.new({ run = "toggle", hook = "click" }))
		expect.truthy(string.find(other, "SHIFT run/walk", 1, true))
		expect.truthy(string.find(other, "CLICK LMB hook, again to let go", 1, true))
		expect.truthy(string.find(other, "R run: tap", 1, true))
		expect.truthy(string.find(Controls.hints("Keyboard", Controls.new({ run = "hold" })), "SHIFT run", 1, true))
		local pad = Controls.hints("Gamepad", Controls.new({ hook = "click" }))
		expect.truthy(string.find(pad, "CLICK R2 hook", 1, true))
		expect.truthy(string.find(pad, "DOWN hook: click", 1, true))
		expect.falsy(string.find(pad, "SHIFT", 1, true))
		expect.equal(Controls.hints("Touch", Controls.new()), "")
	end)
end
