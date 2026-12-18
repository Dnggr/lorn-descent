-- Deaths, seen by the server from where the player's body went. Every death ends the same way, whatever caused it
-- (the void, a landing too hard, a fall that timed out, KillY): the client puts the body back on the last pad it
-- stood on, or the roof's spawn, a moment after it stopped. So a death is the body arriving at such a place further
-- in one sample than its speed could carry it. The client's word ("I died", `report`) is taken too, for the one
-- death no body's path shows: one on the very pad the player comes back to. A word and a put-back within WINDOW
-- seconds are one death. Holding the word back hides nothing, since put-backs are counted without it; the ending,
-- the no-fall badge and the analytics all read this one count. Pure: Progress samples each body every EVERY
-- seconds and passes the places players are put back.
--
-- What is not a death: walking or dropping onto a pad (the body's speed explains it), swinging fast past one, being
-- sent somewhere that is no pad (the exit's board sends players to the thing they missed), and a move the server or
-- the game made itself (going to a friend, a new descent from the gate), which Progress reports with `moved`.
local FallWatch = {}

FallWatch.EVERY = 0.25 -- seconds between samples
local SLACK = 20 -- studs further than the body's last speed explains, before a move is a jump
local MARGIN = 1.5 -- the body's speed may grow this much between two samples (a fling)
local NEAR = 12 -- studs from a place the game puts players back
local GRACE = 1.5 -- seconds after a move made on purpose: the remote and the body's new place arrive in any order
local WINDOW = 4 -- seconds within which the client's word and a put-back are the same death (fade, settle, lag)

-- said / seen: when a death was last reported by the client or seen by its put-back, not yet matched to the other.
export type Watch = { last: Vector3?, speed: number, grace: number, said: number?, seen: number? }

function FallWatch.new(): Watch
	return { last = nil, speed = 0, grace = 0, said = nil, seen = nil }
end

-- The index of the place within `reach` of position, or nil. spots: index -> position (0, the roof's spawn).
function FallWatch.nearest(position: Vector3, spots: { [number]: Vector3 }, reach: number): number?
	local best, bestDistance = nil, reach
	for index, spot in pairs(spots) do
		local distance = (position - spot).Magnitude
		if distance <= bestDistance then
			best, bestDistance = index, distance
		end
	end
	return best
end

-- A sample of the body's position, dt seconds after the last. Returns the index of the place it was put back on
-- when this sample shows a death, or nil.
function FallWatch.step(watch: Watch, position: Vector3, dt: number, spots: { [number]: Vector3 }, now: number): number?
	local last = watch.last
	watch.last = position
	if not last then
		watch.speed = 0
		return nil
	end
	local moved = (position - last).Magnitude
	local explained = watch.speed * dt * MARGIN + SLACK
	watch.speed = moved / math.max(dt, 1e-3)
	if watch.grace > 0 then
		watch.grace -= dt
		return nil
	end
	if moved <= explained then
		return nil
	end
	local index = FallWatch.nearest(position, spots, NEAR)
	if not index then
		return nil
	end
	watch.speed = 0 -- put down and held while the pad streams in
	if watch.said and now - watch.said <= WINDOW then
		watch.said = nil -- the client already told of this death, and it was counted then
		return nil
	end
	watch.seen = now
	return index
end

-- The client says its player died. Returns whether that is a death not yet counted.
function FallWatch.report(watch: Watch, now: number): boolean
	if watch.seen and now - watch.seen <= WINDOW then
		watch.seen = nil -- its put-back was seen first and counted
		return false
	end
	watch.said = now
	return true
end

-- The server or the game moved the player itself: whatever comes next is not a death.
function FallWatch.moved(watch: Watch)
	watch.last, watch.speed, watch.grace = nil, 0, GRACE
end

return FallWatch
