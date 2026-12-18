-- What one player's game tells the others about its body: enough for Pose to work the body out again.
-- Pure. The server checks every message with this before passing it on.
local Wire = {}

local STATES = { "Ground", "Air", "Slide", "WallRun", "Mantle", "Dead" }
local INDEX = {}
for index, state in STATES do
	INDEX[state] = index
end
local EVENTS = { Jump = true, Land = true, Fire = true, Hook = true, Tear = true, Step = true }

local function number(value: any, most: number): boolean
	return type(value) == "number" and value == value and math.abs(value) <= most
end

-- input is what Pose.of takes; hook is where in the world the hook is, if it is out.
function Wire.pack(input, hook: Vector3?): (number, number, boolean, number, number, Vector3?)
	return INDEX[input.state] or 2, input.speed, input.low == true, input.rise, input.wall, hook
end

function Wire.unpack(state: number, speed: number, low: boolean, rise: number, wall: number, hook: Vector3?)
	return { state = STATES[state], speed = speed, low = low, rise = rise, wall = wall, phase = 0 }, hook
end

function Wire.check(state: any, speed: any, low: any, rise: any, wall: any, hook: any): boolean
	return type(state) == "number" and STATES[state] ~= nil
		and number(speed, 500) and type(low) == "boolean" and number(rise, 1000)
		and (wall == -1 or wall == 0 or wall == 1)
		and (hook == nil or (typeof(hook) == "Vector3" and number(hook.X, 1e6) and number(hook.Y, 1e6) and number(hook.Z, 1e6)))
end

function Wire.checkEvent(name: any, amount: any): boolean
	return type(name) == "string" and EVENTS[name] == true and (amount == nil or number(amount, 1000))
end

return Wire
