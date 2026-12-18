-- A fall, seen by the server from where the player's body was: a long fast drop that ends in the body standing far
-- higher a moment later, which is what being put back on the last pad looks like. The client's word is not needed,
-- so it cannot be held back. Pure: Progress samples each body every EVERY seconds.
--
-- Nothing else in the game does both: the gate's way home, a lift and the exit's board move the player up, but not
-- after a drop of this length at this speed; a drop caught by the rope stops, and standing still ends it.
local FallWatch = {}

FallWatch.EVERY = 0.25 -- seconds between samples
local FAST = 16 -- studs a second: slower than this is climbing or a rope let out, not falling
local DROP = 150 -- studs of fast drop before a jump back up counts (the void takes a player after 200)
local RISE = 60 -- studs up in one sample: only being put somewhere does that
local CALM = 1 -- seconds of not falling that end a drop

export type Watch = { last: number?, drop: number, calm: number }

function FallWatch.new(): Watch
	return { last = nil, drop = 0, calm = 0 }
end

-- A sample of the body's height, dt seconds after the last. Returns true when it shows a fall.
function FallWatch.step(watch: Watch, y: number, dt: number): boolean
	local last = watch.last
	watch.last = y
	if not last then
		return false
	end
	local change = y - last
	if change >= RISE then
		local fell = watch.drop >= DROP
		watch.drop, watch.calm = 0, 0
		return fell
	end
	if -change >= FAST * dt then
		watch.drop += -change
		watch.calm = 0
	else
		watch.calm += dt
		if change > 1 or watch.calm >= CALM then
			watch.drop = 0
		end
	end
	return false
end

-- The server moved the player itself: whatever comes next is not a fall.
function FallWatch.moved(watch: Watch)
	watch.last, watch.drop, watch.calm = nil, 0, 0
end

return FallWatch
