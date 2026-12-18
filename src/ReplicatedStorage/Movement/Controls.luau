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
--
-- Nothing else is held either. By default ("tap") a tap of C starts a slide that runs its course: it ends when the
-- speed runs out, on a second tap, or on a jump; a tap in the air lands in one. A tap of Q, with the rope out, pays
-- out PAY_OUT studs and stops by itself; a second tap stops it sooner, E takes over. Holding either key still works
-- as it always did, and "hold" is the old way, where a tap does nothing.
-- The hold hints say how holds in reach are shown on the screen: small dots ("dots"), the dots and the ring on the
-- hold the hook would take ("both"), or neither ("off").
local C = require(script.Parent.Config)

local Controls = {}

Controls.RUN = { "always", "toggle", "hold" }
Controls.HOOK = { "hold", "click" }
Controls.DEFAULT_RUN = "always"
Controls.DEFAULT_HOOK = "hold"
Controls.PRESS = { "tap", "hold" }
Controls.HINTS = { "dots", "both", "off" }
Controls.DEFAULT_PRESS = "tap"
Controls.DEFAULT_HINTS = "dots"
Controls.PAY_OUT = 30 -- studs of rope one tap of Q lets out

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

function Controls.nextPress(mode: string): string
	return nextOf(Controls.PRESS, mode)
end

function Controls.nextHints(mode: string): string
	return nextOf(Controls.HINTS, mode)
end

-- settings: { run, hook, press, hints } or nil. walking: tapped to walk, in toggle mode. sliding: a tapped slide
-- is under way. paying: studs of rope a tapped Q has still to let out.
function Controls.new(settings: any?)
	local s = if type(settings) == "table" then settings else {}
	return {
		run = if table.find(Controls.RUN, s.run) then s.run else Controls.DEFAULT_RUN,
		hook = if table.find(Controls.HOOK, s.hook) then s.hook else Controls.DEFAULT_HOOK,
		press = if table.find(Controls.PRESS, s.press) then s.press else Controls.DEFAULT_PRESS,
		hints = if table.find(Controls.HINTS, s.hints) then s.hints else Controls.DEFAULT_HINTS,
		walking = false,
		sliding = false,
		paying = nil,
	}
end

-- Changes any setting (nil leaves it). A walk tapped in toggle mode does not outlive the mode, nor a tapped slide
-- or pay-out the tap mode.
function Controls.set(controls, run: string?, hook: string?, press: string?, hints: string?)
	if run and table.find(Controls.RUN, run) and run ~= controls.run then
		controls.run = run
		controls.walking = false
	end
	if hook and table.find(Controls.HOOK, hook) then
		controls.hook = hook
	end
	if press and table.find(Controls.PRESS, press) and press ~= controls.press then
		controls.press = press
		controls.sliding, controls.paying = false, nil
	end
	if hints and table.find(Controls.HINTS, hints) then
		controls.hints = hints
	end
end

function Controls.showDots(controls): boolean
	return controls.hints ~= "off"
end

function Controls.showRing(controls): boolean
	return controls.hints == "both"
end

-- The slide key went down: in tap mode a slide starts, or a second tap ends it.
function Controls.slidePressed(controls)
	if controls.press == "tap" then
		controls.sliding = not controls.sliding
	end
end

-- A jump ends a tapped slide.
function Controls.jumped(controls)
	controls.sliding = false
end

-- Whether the body is down. held: the key is down. speed: across the ground. steep: on a floor that pulls a slide
-- along. grounded: on a floor (in the air a tapped slide waits for the landing).
function Controls.low(controls, held: boolean, speed: number, steep: boolean, grounded: boolean): boolean
	if controls.press ~= "tap" then
		return held
	end
	if controls.sliding and grounded and not steep and speed < C.SlideEndSpeed then
		controls.sliding = false -- it has run its course
	end
	return held or controls.sliding
end

-- The let-out key went down. attached: a rope is out.
function Controls.reelOutPressed(controls, attached: boolean)
	if controls.press ~= "tap" then
		return
	end
	controls.paying = if controls.paying or not attached then nil else Controls.PAY_OUT
end

-- The rope let go: nothing left to pay out.
function Controls.released(controls)
	controls.paying = nil
end

-- How fast the rope changes this step: more than 0 reels in, less lets out. inHeld, outHeld: E and Q are down.
function Controls.reel(controls, inHeld: boolean, outHeld: boolean, dt: number): number
	if inHeld then
		controls.paying = nil
		return C.ReelInSpeed
	end
	if controls.paying then
		controls.paying -= C.ReelOutSpeed * dt
		if controls.paying <= 1e-6 then
			controls.paying = nil
		end
		return -C.ReelOutSpeed
	end
	return if outHeld then -C.ReelOutSpeed else 0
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
	return { run = c.run, hook = c.hook, press = c.press, hints = c.hints, at = if type(value.at) == "number" and value.at == value.at then value.at else 0 }
end

-- Of two stored settings (either may be nil), the one changed last.
function Controls.newer(a: any?, b: any?)
	a, b = Controls.clean(a), Controls.clean(b)
	if a and b then
		return if b.at >= a.at then b else a
	end
	return b or a
end

local KEY_REST = "SPACE jump   %s   %s   %s   F use   G mark   B board   R run: %s   H hook: %s"
local PAD_REST = "A jump   %s   %s   %s   X use   UP mark   SELECT board   DOWN hook: %s"

-- The key hint line for a way of playing. Touch shows none: its buttons say what they do.
function Controls.hints(input: string, controls): string
	local click = controls.hook == "click"
	if input == "Touch" then
		return ""
	end
	local tap = controls.press == "tap"
	if input == "Gamepad" then
		return string.format(PAD_REST, if tap then "B slide (tap)" else "HOLD B slide",
			if click then "CLICK R2 hook, again to let go" else "HOLD R2 hook",
			if tap then "R1 reel in  L1 let out (tap)" else "R1/L1 reel", controls.hook)
	end
	return SHIFT_WORD[controls.run] .. "   " .. string.format(KEY_REST, if tap then "C slide (tap)" else "HOLD C slide",
		if click then "CLICK LMB hook, again to let go" else "HOLD LMB hook",
		if tap then "E reel in  Q let out (tap)" else "E/Q reel", RUN_WORD[controls.run], controls.hook)
end

-- What a change is called when it is made, for the line that confirms it.
function Controls.describe(controls): string
	local run = if controls.run == "always" then "running: always (hold SHIFT to walk)"
		elseif controls.run == "toggle" then "running: tap SHIFT to run or walk"
		else "running: hold SHIFT to run"
	local hook = if controls.hook == "click" then "hook: click, click again to let go" else "hook: hold"
	local press = if controls.press == "tap" then "slide and let out: tap" else "slide and let out: hold"
	return run .. " · " .. hook .. " · " .. press
end

return Controls
