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
