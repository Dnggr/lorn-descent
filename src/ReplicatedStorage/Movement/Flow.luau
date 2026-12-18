-- Moves linked without standing still or walking: a hook, a fling off the rope, a wall-run, a slide, a mantle, a
-- wire, a long drop caught by the rope. Pure: MovementClient tells it what happened and shows the count quietly.
local C = require(script.Parent.Config)

local Flow = {}

Flow.SHOW_AT = 3 -- the count near the reticle appears at this many links
Flow.STILL = 0.8 -- seconds standing or walking that end a chain
Flow.SLOW = C.WalkSpeed + 3 -- on the ground at this speed or under is walking; sprinting on keeps the chain
Flow.GAP = 8 -- seconds with no new link that end a chain however fast the player goes
Flow.APART = 0.6 -- the same move again sooner than this is the same link
Flow.FLING = 38 -- letting go of the rope faster than this flings the player on
Flow.CATCH = 45 -- a catch that takes this much speed away was a long drop caught by the rope
Flow.HIGHEST = 12 -- the tone rises with each link up to this one

-- What the controller's event (or a state it has just entered) is as a link, or nil.
-- amount: for Slack, the player's speed; for Taut, the speed the catch took away.
function Flow.linkOf(kind: string, amount: number): string?
	if kind == "Hook" then
		return "hook"
	elseif kind == "Wire" then
		return "wire"
	elseif kind == "WallRun" then
		return "wall-run"
	elseif kind == "Slide" then
		return "slide"
	elseif kind == "Mantle" then
		return "mantle"
	elseif kind == "Slack" then
		return if amount >= Flow.FLING then "fling" else nil
	elseif kind == "Taut" then
		return if amount >= Flow.CATCH then "catch" else nil
	end
	return nil
end

export type Chain = { count: number, longest: number, still: number, since: number, last: string?, lastAt: number }

function Flow.new(): Chain
	return { count = 0, longest = 0, still = 0, since = 0, last = nil, lastAt = math.huge }
end

-- A new descent: the longest so far is forgotten too.
function Flow.reset(chain: Chain)
	chain.count, chain.longest, chain.still, chain.since, chain.last, chain.lastAt = 0, 0, 0, 0, nil, math.huge
end

-- Adds a link. Returns the count it makes, or nil when it was the same move as the last a moment ago.
function Flow.link(chain: Chain, link: string): number?
	if link == chain.last and chain.lastAt < Flow.APART then
		return nil
	end
	chain.count += 1
	chain.longest = math.max(chain.longest, chain.count)
	chain.since, chain.still, chain.last, chain.lastAt = 0, 0, link, 0
	return chain.count
end

-- Time passes in a state at a speed. Returns the length of a chain that has just ended, or nil.
function Flow.step(chain: Chain, dt: number, state: string, speed: number): number?
	chain.lastAt += dt
	if chain.count == 0 then
		return nil
	end
	chain.since += dt
	local walking = (state == "Ground" or state == "Slide") and speed <= Flow.SLOW -- a crawl is a walk
	chain.still = if walking then chain.still + dt else 0
	if state == "Dead" or chain.still >= Flow.STILL or chain.since >= Flow.GAP then
		local ended = chain.count
		chain.count, chain.still, chain.since, chain.last = 0, 0, 0, nil
		return ended
	end
	return nil
end

function Flow.shown(count: number): boolean
	return count >= Flow.SHOW_AT
end

-- How much faster than usual the tone for this link plays: a semitone higher each link, up to HIGHEST.
function Flow.pitch(count: number): number
	return 2 ^ ((math.clamp(count, 1, Flow.HIGHEST) - 1) / 12)
end

return Flow
