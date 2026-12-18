-- How the player likes to run and to hold the hook, and what that makes of the keys. Pure: tested by
-- ServerStorage.UnitTest.Cases.Controls_Test. The Controller asks it for a speed and what a hook press means;
-- the save keeps it (World/Saves), the menu and the R / H keys change it (MovementClient).
--
-- Running is the normal way to move here, so by default nothing is held to run: Shift held walks, for edges.
-- "toggle" switches between run and walk on each tap of Shift and stays until the next tap. It does not drop back
-- to running when the player stops: someone who tapped to walk is at an edge, and stopping at an edge must not
-- make the next step a sprint. "hold" is the old way. A stick runs when pushed fully, whatever the setting.
-- The hook is held by default, since letting go at the right moment is the skill; "click" fires on one click and
-- lets go on the next, for hands that tire.
local C = require(script.Parent.Config)

local Controls = {}

Controls.RUN = { "always", "toggle", "hold" }
Controls.HOOK = { "hold", "click" }
Controls.DEFAULT_RUN = "always"
Controls.DEFAULT_HOOK = "hold"

local RUN_WORD = { always = "always", toggle = "tap", hold = "hold" } -- as the hint line says it
local SHIFT_WORD = { always = "SHIFT walk", toggle = "SHIFT run/walk", hold = "SHIFT run" }

local function nextOf(list, value)
	local at = table.find(list, value) or 0
	return list[at % #list + 1]
end

function Controls.nextRun(mode: string): string
	return nextOf(Controls.RUN, mode)
end

function Controls.nextHook(mode: string): string
	return nextOf(Controls.HOOK, mode)
end

-- settings: { run, hook } or nil. walking: tapped to walk, in toggle mode.
function Controls.new(settings: any?)
	local s = if type(settings) == "table" then settings else {}
	return {
		run = if table.find(Controls.RUN, s.run) then s.run else Controls.DEFAULT_RUN,
		hook = if table.find(Controls.HOOK, s.hook) then s.hook else Controls.DEFAULT_HOOK,
		walking = false,
	}
end

-- Changes either setting (nil leaves it). A walk tapped in toggle mode does not outlive the mode.
function Controls.set(controls, run: string?, hook: string?)
	if run and table.find(Controls.RUN, run) and run ~= controls.run then
		controls.run = run
		controls.walking = false
	end
	if hook and table.find(Controls.HOOK, hook) then
		controls.hook = hook
	end
end

-- The sprint key went down.
function Controls.sprintPressed(controls)
	if controls.run == "toggle" then
		controls.walking = not controls.walking
	end
end

-- input: "Keyboard", "Gamepad" or "Touch". sprintHeld: the sprint key or L3 is down. stick: how far the move
-- input is pushed, 0 to 1. Returns the top speed on the ground, standing up.
function Controls.top(controls, input: string, sprintHeld: boolean, stick: number): number
	local running
	if input == "Keyboard" then
		if controls.run == "always" then
			running = not sprintHeld
		elseif controls.run == "toggle" then
			running = not controls.walking
		else
			running = sprintHeld
		end
	else
		running = sprintHeld or stick > 0.9
	end
	return if running then C.SprintSpeed else C.WalkSpeed
end

-- event: "Pressed" or "Released". attached: a rope is out. Returns "fire", "release" or nil.
function Controls.hookAction(controls, event: string, attached: boolean): string?
	if controls.hook == "click" then
		if event ~= "Pressed" then
			return nil
		end
		return if attached then "release" else "fire"
	end
	return if event == "Pressed" then "fire" else "release"
end

-- A stored setting: nil if there is none, otherwise always whole. at: os.time() it was changed.
function Controls.clean(value: any)
	if type(value) ~= "table" then
		return nil
	end
	local c = Controls.new(value)
	return { run = c.run, hook = c.hook, at = if type(value.at) == "number" and value.at == value.at then value.at else 0 }
end

-- Of two stored settings (either may be nil), the one changed last.
function Controls.newer(a: any?, b: any?)
	a, b = Controls.clean(a), Controls.clean(b)
	if a and b then
		return if b.at >= a.at then b else a
	end
	return b or a
end

local KEY_REST = "SPACE jump   C slide   %s   E/Q reel   F use   G mark   B board   R run: %s   H hook: %s"
local PAD_REST = "A jump   B slide   %s   R1/L1 reel   X use   UP mark   SELECT board   DOWN hook: %s"

-- The key hint line for a way of playing. Touch shows none: its buttons say what they do.
function Controls.hints(input: string, controls): string
	local click = controls.hook == "click"
	if input == "Touch" then
		return ""
	elseif input == "Gamepad" then
		return string.format(PAD_REST, if click then "CLICK R2 hook, again to let go" else "HOLD R2 hook lit steel", controls.hook)
	end
	return SHIFT_WORD[controls.run] .. "   " .. string.format(KEY_REST,
		if click then "CLICK LMB hook, again to let go" else "HOLD LMB hook lit steel", RUN_WORD[controls.run], controls.hook)
end

-- What a change is called when it is made, for the line that confirms it.
function Controls.describe(controls): string
	local run = if controls.run == "always" then "running: always (hold SHIFT to walk)"
		elseif controls.run == "toggle" then "running: tap SHIFT to run or walk"
		else "running: hold SHIFT to run"
	local hook = if controls.hook == "click" then "hook: click, click again to let go" else "hook: hold"
	return run .. " · " .. hook
end

return Controls
