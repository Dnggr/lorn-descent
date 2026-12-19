-- Whether a move between two places can be made, worked out from the movement numbers alone (Config, Motion), with
-- no player and no bot. Pure: tested by ServerStorage.UnitTest.Cases.Reach_Test, and used on the Mouth's table of
-- edges (Build/MouthWays) by MouthWays_Test and, against the built parts, by Build/MouthCheck.
--
-- A place to stand is a box: { cf = CFrame of its middle, size = Vector3 }; its top face is walked on. A move is
-- flown with the game's own air and rope maths, a sixtieth of a second at a time, from a run-up at full speed.
-- "Fair" means it is made with room to spare: a jump from well short of the edge, a wall-run that starts late, a
-- swing let go of over a window of time and not one frame.
local C = require(script.Parent.Config)
local Motion = require(script.Parent.Motion)
local PAY_OUT = require(script.Parent.Controls).PAY_OUT -- rope let out by one tap

local Reach = {}

local DT = 1 / 60
local HOVER = C.HoverHeight
local BODY = 1.2 -- radius of the body, as far as hitting things goes
Reach.MARGIN = 1.25 -- reach must be this much more than asked
Reach.SAFE_DROP = (C.SafeImpact * C.SafeImpact) / (2 * C.Gravity) -- a step off this high lands unhurt
Reach.MAX_SLOPE = 38 -- degrees a slab may lean and still be run down with room (MaxSlopeY is 45.6)
-- seconds a swing's let-go must be good for (played: a let-go is timed to within about a third of a second, and a
-- window shorter than that was missed as often as made)
Reach.WINDOW = 0.3
Reach.HOOK = C.GrappleRange * 0.9 -- a hold this far is hooked without needing the snap's edge
-- A landing from the air must leave room on the place (played: a swing that came down at the near edge met its face
-- and was saved only by the mantle, or not; one that came down near the far end ran off it before the key was let go)
Reach.BACK = 2 -- studs past the near edge, going the way the body goes (the body's breadth and a little)
Reach.CARRY = 0.25 -- seconds the body runs on after landing before the forward key is let go
-- the moments after the take-off a hook is fired at in a jump (played: at once, or a moment later; never late)
Reach.EARLY = { 0.05, 0.2, 0.35 }
-- the moments between one tapped length of rope and the next tap, as played (a tap pays out for 1.36 s; taps came
-- 1.6 s apart)
Reach.TAP_GAPS = { 0, 0.15, 0.3 }

-- How far a running jump carries before it has dropped drop studs (drop may be negative: landing higher).
function Reach.jumpRange(drop: number, speed: number?): number
	local s = speed or C.SprintSpeed
	local v = C.JumpSpeed
	local root = v * v + 2 * C.Gravity * drop
	if root < 0 then
		return 0
	end
	return s * (v + math.sqrt(root)) / C.Gravity
end

-- The speed a body lands at, falling from rest through drop studs (or from a jump's top, if jumped).
function Reach.impact(drop: number, jumped: boolean?): number
	local up = if jumped then C.JumpSpeed * C.JumpSpeed else 0
	return math.sqrt(math.max(up + 2 * C.Gravity * drop, 0))
end

-- The top face of a box: centre, and the box's frame.
local function top(box): (Vector3, CFrame)
	return box.cf * Vector3.new(0, box.size.Y / 2, 0), box.cf
end

-- Whether a point is over the top face of a box (within its outline, ignoring height), shrunk by inset.
local function over(box, point: Vector3, inset: number?): boolean
	local at = box.cf:PointToObjectSpace(point)
	local half = box.size / 2 - Vector3.new(1, 0, 1) * (inset or 0)
	return math.abs(at.X) <= half.X and math.abs(at.Z) <= half.Z
end

-- The height of a box's top face under a point (boxes may lean, as a slab that fell).
local function surfaceY(box, point: Vector3): number
	local cf = box.cf
	local up = cf.UpVector
	local centre = cf * Vector3.new(0, box.size.Y / 2, 0)
	-- the plane through centre with normal up: up . (p - centre) = 0
	return centre.Y - (up.X * (point.X - centre.X) + up.Z * (point.Z - centre.Z)) / up.Y
end
Reach.surfaceY = surfaceY

-- Whether a sphere of radius r at p cuts into a box.
local function hits(box, p: Vector3, r: number): boolean
	local at = box.cf:PointToObjectSpace(p)
	local half = box.size / 2
	local d = Vector3.new(math.max(math.abs(at.X) - half.X, 0), math.max(math.abs(at.Y) - half.Y, 0), math.max(math.abs(at.Z) - half.Z, 0))
	return d.Magnitude < r
end
Reach.hits = hits

-- Flies a body (its root) from start with velocity v. opts:
--   target    the box to land on                     solids    boxes it must not hit (the target's own sides count)
--   anchor    a hold: hooked once in range           hookAt    seconds after the start the hook is fired (0)
--   release   seconds after the start the rope is let go (nil: never)
--   payOut    studs of rope let out after the hook   wall      { normal, box } a wall run along from the start
--   wallAt    seconds after the start the wall-run begins
--   wish      the direction held (default: the way v points)
--   wishUntil seconds after the start the direction is let go of (nil: held throughout)
--   tapGap    seconds between one tapped length of rope paid out and the next tap (nil: paid out in one run)
-- Returns { landed, impact, time, path, why }.
function Reach.fly(start: Vector3, v: Vector3, opts)
	local p = start
	local path = { p }
	local wish = opts.wish or (if Vector3.new(v.X, 0, v.Z).Magnitude > 0.01 then Vector3.new(v.X, 0, v.Z).Unit else Vector3.zero)
	local rope = nil
	local fired = false
	local wallUntil = nil
	local t = 0
	while t < (opts.limit or 6) do
		t += DT
		-- the hook: fired, flies at HookSpeed, takes hold at the length it finds
		if opts.anchor and not fired and t >= (opts.hookAt or 0) then
			fired = true
			local distance = (opts.anchor - p).Magnitude
			if distance > C.GrappleRange then
				return { landed = false, why = "hold out of reach", path = path, time = t }
			end
			rope = { at = t + distance / C.HookSpeed, length = nil, paid = 0 }
		end
		if rope and not rope.length and t >= rope.at then
			if v.Y < -C.HookTearSpeed then
				return { landed = false, why = "hook tears", path = path, time = t }
			end
			rope.length = math.clamp((p - opts.anchor).Magnitude, C.MinRope, C.MaxRope)
		end
		if rope and opts.release and t >= opts.release then
			rope = nil
		end
		-- a wall-run, along the wall at its own speed
		if opts.wall and t >= (opts.wallAt or 0) and wallUntil == nil then
			wallUntil = t + C.WallRunTime
			v = Vector3.new(v.X, math.max(v.Y * 0.3, -8), v.Z)
		end
		-- (a body a hair inside WallReach of the wall did not catch it when played; this asks for 0.4 to spare)
		if wallUntil and t < wallUntil and opts.wall and over(opts.wall.box, p - opts.wall.normal * (C.WallReach - 0.4)) then
			v = Motion.wallRun(v, opts.wall.normal, DT)
		else
			if wallUntil and t < wallUntil then
				wallUntil = -1 -- off the end of the wall
			end
			v = Motion.air(v, if opts.wishUntil and t > opts.wishUntil then Vector3.zero else wish, DT)
		end
		local correction = Vector3.zero
		if rope and rope.length then
			local reel = 0
			if opts.payOut and rope.paid < opts.payOut and t >= (rope.pausedUntil or 0) then
				reel = -C.ReelOutSpeed
				local before = rope.paid
				rope.paid += C.ReelOutSpeed * DT
				-- taps: a length paid out, then a moment before the next tap
				if opts.tapGap and math.floor(rope.paid / PAY_OUT) > math.floor(before / PAY_OUT) then
					rope.pausedUntil = t + opts.tapGap
				end
			end
			local length
			v, length, correction = Motion.rope(p, v, opts.anchor, rope.length, reel, DT)
			rope.length = length
		end
		local before = p
		p += (v + correction) * DT
		table.insert(path, p)
		-- landing: the feet come down through the target's top, over it
		local target = opts.target
		if target and v.Y <= 0 and over(target, p, 0.5) then
			local floor = surfaceY(target, p)
			-- the controller feels for the floor a frame's fall ahead (Controller:senseGround): a body caught by its rope
			-- just over a floor has already landed on it at the speed it fell (played: a catch 2 over a deck killed)
			local ahead = math.max(0, -v.Y) * DT + 0.1
			if before.Y - HOVER >= floor - 0.5 and p.Y - HOVER - ahead <= floor then
				return { landed = true, impact = -v.Y, time = t, path = path }
			end
		end
		for _, solid in opts.solids or {} do
			if hits(solid, p, BODY) then
				return { landed = false, why = "hits " .. (solid.name or "something"), path = path, time = t }
			end
		end
		if p.Y < start.Y - 400 then
			break
		end
	end
	return { landed = false, why = "falls short", path = path, time = t }
end

-- The edge of the from-box in the direction of to, at the from-box's top: where the run-up ends.
local function lip(from, to: Vector3): Vector3
	local centre = top(from)
	local dir = Vector3.new(to.X - centre.X, 0, to.Z - centre.Z).Unit
	-- walk out from the middle until off the box
	local step, at = 0.25, centre
	for _ = 1, 4000 do
		local nextAt = at + dir * step
		if not over(from, nextAt) then
			break
		end
		at = nextAt
	end
	return Vector3.new(at.X, surfaceY(from, at), at.Z)
end
Reach.lip = lip

local function judge(result, what: string)
	if not result.landed then
		return false, what .. ": " .. (result.why or "misses")
	end
	if result.impact > C.SafeImpact then
		return false, string.format("%s: lands at %.0f, hurts (over %d)", what, result.impact, C.SafeImpact)
	end
	return true, nil
end

-- The room on a box's top round a point p, going d (flat): back to its outline, ahead of it, and the less to a side.
function Reach.room(box, p: Vector3, d: Vector3): (number, number, number)
	local function walk(dir: Vector3): number
		local s = 0
		while s < 400 and over(box, p + dir * (s + 0.25)) do
			s += 0.25
		end
		return s
	end
	local side = d:Cross(Vector3.yAxis)
	return walk(-d), walk(d), math.min(walk(side), walk(-side))
end

-- Whether a flight that landed (path) leaves room on the place: past its near edge by BACK, and short of its far edge
-- by what the body runs on in CARRY.
local function settles(box, path, what: string): (boolean, string?)
	local p, q = path[#path], path[math.max(#path - 1, 1)]
	local v = (p - q) / DT
	local flat = Vector3.new(v.X, 0, v.Z)
	if flat.Magnitude < 1 then
		return true, nil
	end
	local back, ahead, across = Reach.room(box, p, flat.Unit)
	if back < Reach.BACK then
		return false, string.format("%s: comes down %.1f past the near edge", what, back)
	elseif ahead < flat.Magnitude * Reach.CARRY then
		return false, string.format("%s: comes down %.1f short of the far edge, running on %.0f", what, ahead, flat.Magnitude * Reach.CARRY)
	elseif across < 0.5 then
		return false, string.format("%s: comes down on the side edge", what)
	end
	return true, nil
end

-- A running jump (or, jumped = false, a step off) from the box from to the box to, taking off toward aim (a point
-- on the target; its middle if not given), from start (a point at the lip; found if not given). Made fairly: also from MARGIN-short of the lip, and at walking pace for
-- a step off. solids: what must not be hit. Returns ok, why, the run's facts.
function Reach.jump(from, to, jumped: boolean, solids, aim: Vector3?, start: Vector3?)
	local goal = aim or top(to)
	local edge = start or lip(from, goal)
	local dir = Vector3.new(goal.X - edge.X, 0, goal.Z - edge.Z).Unit
	local gap = Vector3.new(goal.X - edge.X, 0, goal.Z - edge.Z).Magnitude
	local facts = { edge = edge, dir = dir, drop = edge.Y - surfaceY(to, goal), gap = gap }
	local up = if jumped then C.JumpSpeed else 0
	-- off the low end of a leaning slab the body goes on at the slab's own fall, not level (as a step off the
	-- sluice's end onto the ramp below: read as a level step off, it came down softer than the body lands)
	local run = dir * C.SprintSpeed
	if from.lean then
		local down = if from.cf.LookVector.Y < 0 then from.cf.LookVector else -from.cf.LookVector
		if Vector3.new(down.X, 0, down.Z).Unit:Dot(dir) > 0.5 then
			run = down * C.SprintSpeed
		end
	end
	-- full speed from the lip, and from short of it by the margin a player needs
	local short = if jumped then math.min(4, gap * (1 - 1 / Reach.MARGIN)) else 0
	for _, back in { 0, short } do
		local start = edge - dir * back + Vector3.yAxis * HOVER
		local r = Reach.fly(start, run + Vector3.yAxis * up, { target = to, solids = solids, limit = 4 })
		local ok, why = judge(r, if back > 0 then "from " .. math.floor(back) .. " short" else "at full speed")
		if not ok then
			return false, why, facts
		end
		facts.impact = math.max(facts.impact or 0, r.impact)
		facts.path = facts.path or r.path
	end
	return true, nil, facts
end

-- A swing: run off the lip of from toward aim (or the anchor), jumped or not, hook the anchor at once, and let go
-- at some moment to land on to. Fair when the good moments to let go last WINDOW seconds or more.
function Reach.swing(from, to, anchor: Vector3, jumped: boolean, solids, aim: Vector3?)
	local goal = aim or anchor
	local edge = lip(from, goal)
	local dir = Vector3.new(goal.X - edge.X, 0, goal.Z - edge.Z).Unit
	local start = edge + Vector3.yAxis * HOVER
	local facts = { edge = edge, reach = (anchor - start).Magnitude }
	if facts.reach > Reach.HOOK then
		return false, string.format("the hold is %.0f away, more than %.0f", facts.reach, Reach.HOOK), facts
	end
	local v = dir * C.SprintSpeed + Vector3.yAxis * (if jumped then C.JumpSpeed else 0)
	-- The player may fire at once or a moment later (at the top of the jump, say): the best moment is taken, and
	-- for it the let-go must have a window
	local lastWhy = "never lands"
	facts.window = 0
	-- the hook is fired early in the jump, as players do (played: a hook fired late, right under its hold, was lost)
	for _, hookAt in { 0.05, 0.2, 0.35, 0.5 } do
		local best, run = 0, 0
		local bestFacts = nil
		for release = hookAt + 0.2, hookAt + 5, DT * 2 do
			local r = Reach.fly(start, v, { target = to, solids = solids, anchor = anchor, hookAt = hookAt, release = release, limit = release + 3 })
			local what = "let go at " .. string.format("%.1f", release)
			local ok, why = judge(r, what)
			if ok then
				ok, why = settles(to, r.path, what)
			end
			if ok then
				run += DT * 2
				if run > best then
					best = run
					bestFacts = { path = r.path, release = release, impact = r.impact }
				end
			else
				run = 0
				lastWhy = why
				if r.why == "hold out of reach" or r.why == "hook tears" then
					break
				end
			end
		end
		if best > facts.window then
			facts.window, facts.hookAt = best, hookAt
			facts.path, facts.release, facts.impact = bestFacts.path, bestFacts.release, bestFacts.impact
		end
	end
	if facts.window < Reach.WINDOW then
		return false, string.format("let-go window %.2f s (%s)", facts.window, lastWhy), facts
	end
	-- A hook fired early and held must catch the body before what is below does (played: with a hold far below the
	-- take-off, a hook fired at once took so much rope the body met the deck at full fall, and only a hook fired at one
	-- moment caught it)
	for _, hookAt in Reach.EARLY do
		local r = Reach.fly(start, v, { target = to, solids = solids, anchor = anchor, hookAt = hookAt, limit = 6 })
		local last, before = r.path[#r.path], r.path[math.max(#r.path - 1, 1)]
		local fall = if r.landed then r.impact else -(last.Y - before.Y) / DT
		if (r.landed or string.sub(r.why or "", 1, 4) == "hits") and fall > C.SafeImpact then
			return false, string.format("fired at %.2f and held, the rope is too long: the body comes down at %.0f", hookAt, fall), facts
		end
	end
	return true, nil, facts
end

-- Swings in sequence, hook to hook without landing: run off the lip of from toward aim (or the first hold), hook
-- the first hold, let go, hook the second a moment after (FIRE_NEXT), let go of it onto to. Fair when the let-go
-- of the first has a window of WINDOW within which the second still has a window of WINDOW (played the same way as
-- a single swing). solids are cut down to those near the flight first: this flies many times.
Reach.FIRE_NEXT = 0.12 -- seconds after letting go of one hold the next is fired at (a key pressed again at once)
local function near(solids, points: { Vector3 }, pad: number)
	local lo, hi = points[1], points[1]
	for _, p in points do
		lo, hi = lo:Min(p), hi:Max(p)
	end
	lo -= Vector3.one * pad
	hi += Vector3.one * pad
	local list = {}
	for _, solid in solids do
		local r = solid.size.Magnitude / 2
		local c = solid.cf.Position
		if c.X + r >= lo.X and c.X - r <= hi.X and c.Y + r >= lo.Y and c.Y - r <= hi.Y and c.Z + r >= lo.Z and c.Z - r <= hi.Z then
			table.insert(list, solid)
		end
	end
	return list
end
function Reach.chain(from, to, anchors: { Vector3 }, jumped: boolean, solids, aim: Vector3?)
	local first, second = anchors[1], anchors[2]
	local goal = aim or first
	local edge = lip(from, goal)
	local dir = Vector3.new(goal.X - edge.X, 0, goal.Z - edge.Z).Unit
	local start = edge + Vector3.yAxis * HOVER
	local facts = { edge = edge, reach = (first - start).Magnitude, window = 0 }
	if facts.reach > Reach.HOOK then
		return false, string.format("the first hold is %.0f away, more than %.0f", facts.reach, Reach.HOOK), facts
	end
	local _, toTop = top(to)
	solids = near(solids, { start, first, second, toTop.Position }, 60)
	local v = dir * C.SprintSpeed + Vector3.yAxis * (if jumped then C.JumpSpeed else 0)
	local lastWhy = "never lands"
	local STEP = DT * 3
	for _, hookAt in { 0.05, 0.2, 0.35 } do
		local best, run, bestFacts = 0, 0, nil
		for release = hookAt + 0.2, hookAt + 2.6, STEP do
			local r1 = Reach.fly(start, v, { solids = solids, anchor = first, hookAt = hookAt, release = release, limit = release + DT })
			local good = false
			if r1.why == "falls short" and #r1.path >= 2 then
				local p = r1.path[#r1.path]
				local vel = (p - r1.path[#r1.path - 1]) / DT
				if (second - p).Magnitude <= Reach.HOOK then
					-- the second swing: its let-go must have a window of its own
					local best2, run2, facts2 = 0, 0, nil
					for release2 = Reach.FIRE_NEXT + 0.2, Reach.FIRE_NEXT + 2.6, STEP do
						local r2 = Reach.fly(p, vel, { target = to, solids = solids, anchor = second, hookAt = Reach.FIRE_NEXT, release = release2, limit = release2 + 3 })
						local what = string.format("let go of the first at %.2f, the second at %.2f", release, release2)
						local ok, why = judge(r2, what)
						if ok then
							ok, why = settles(to, r2.path, what)
						end
						if ok then
							run2 += STEP
							if run2 > best2 then
								best2 = run2
								facts2 = r2
							end
						else
							run2 = 0
							lastWhy = why
							if r2.why == "hold out of reach" or r2.why == "hook tears" then
								break
							end
						end
					end
					if best2 >= Reach.WINDOW then
						good = true
						if not bestFacts or best2 > (bestFacts.window2 or 0) then
							local path = table.clone(r1.path)
							for _, q in facts2.path do
								table.insert(path, q)
							end
							bestFacts = { path = path, impact = facts2.impact, release = release, window2 = best2 }
						end
					end
				else
					lastWhy = string.format("let go of the first at %.2f: the second hold is out of reach", release)
				end
			elseif r1.why then
				lastWhy = "the first swing: " .. r1.why
				if r1.why == "hold out of reach" or r1.why == "hook tears" then
					break
				end
			end
			if good then
				run += STEP
				best = math.max(best, run)
			else
				run = 0
			end
		end
		if best > facts.window and bestFacts then
			facts.window, facts.hookAt = best, hookAt
			facts.path, facts.release, facts.impact, facts.window2 = bestFacts.path, bestFacts.release, bestFacts.impact, bestFacts.window2
		end
	end
	if facts.window < Reach.WINDOW then
		return false, string.format("let-go window of the first hold %.2f s (%s)", facts.window, lastWhy), facts
	end
	-- the first hook fired early and held must not swing the body into what is below
	for _, hookAt in Reach.EARLY do
		local r = Reach.fly(start, v, { target = to, solids = solids, anchor = first, hookAt = hookAt, limit = 6 })
		local last, before = r.path[#r.path], r.path[math.max(#r.path - 1, 1)]
		local fall = if r.landed then r.impact else -(last.Y - before.Y) / DT
		if (r.landed or string.sub(r.why or "", 1, 4) == "hits") and fall > C.SafeImpact then
			return false, string.format("fired at %.2f and held, the rope is too long: the body comes down at %.0f", hookAt, fall), facts
		end
	end
	return true, nil, facts
end

-- A wall-run: jump at start (a point on the floor at the lip, hard by the wall) along the wall (normal points out
-- of it), run it, and land on to. Fair when it is made whether the run catches at once or a quarter second late.
function Reach.wallRun(start: Vector3, to, wall, normal: Vector3, solids)
	local goal = top(to)
	local along = Vector3.new(goal.X - start.X, 0, goal.Z - start.Z)
	along = (along - normal * along:Dot(normal)).Unit
	local facts = { edge = start, length = Vector3.new(goal.X - start.X, 0, goal.Z - start.Z).Magnitude }
	-- and jumped a stride before the end of the floor, as a player does (played: a jump 8 early came down on the edge)
	for _, try in { { late = 0.02, back = 0 }, { late = 0.25, back = 0 }, { late = 0.02, back = 4 } } do
		local late = try.late
		local r = Reach.fly(start - along * try.back + Vector3.yAxis * HOVER, along * C.SprintSpeed + Vector3.yAxis * C.JumpSpeed,
			{ target = to, solids = solids, wall = { normal = normal, box = wall }, wallAt = late, limit = 4, wish = along })
		local what = if try.back > 0 then "jumped 4 early" elseif late > 0.1 then "caught late" else "caught at once"
		local ok, why = judge(r, what)
		if ok then
			ok, why = settles(to, r.path, what)
		end
		if not ok then
			return false, why, facts
		end
		facts.path = facts.path or r.path
		facts.impact = math.max(facts.impact or 0, r.impact)
	end
	return true, nil, facts
end

-- Whether one floor runs into the next: some point on the outline of a's top lies over b's top (or within a
-- stride of it) at nearly the same height, going down by no more than a step. Either way round.
function Reach.touching(a, b): (boolean, string?)
	local function samples(box)
		local list = {}
		local half = box.size / 2
		for _, fx in { -1, -0.5, 0, 0.5, 1 } do
			for _, fz in { -1, -0.5, 0, 0.5, 1 } do
				if math.abs(fx) == 1 or math.abs(fz) == 1 then
					table.insert(list, box.cf * Vector3.new(fx * half.X, half.Y, fz * half.Z))
				end
			end
		end
		return list
	end
	for _, pair in { { a, b }, { b, a } } do
		for _, p in samples(pair[1]) do
			local at = pair[2].cf:PointToObjectSpace(p)
			local half = pair[2].size / 2
			if math.abs(at.X) <= half.X + 1.5 and math.abs(at.Z) <= half.Z + 1.5 then
				local step = p.Y - surfaceY(pair[2], p)
				if math.abs(step) <= 2.2 then
					return true, nil
				end
			end
		end
	end
	return false, "the two do not meet"
end

-- A run from a floor onto a leaning slab (lean) steps onto its head and does not fall onto it: the slab must not
-- begin under the floor, inside its outline, more than half a safe drop down. Played: a penstock began under the
-- deck it was run onto from, so its head met the deck's top and Reach.touching passed, but a body running off the
-- deck's edge fell 20 onto the pipe and was hurt. (A slab running on under a chute's foot is how chutes end: only
-- a lean run onto is asked.)
Reach.TUCK = Reach.SAFE_DROP / 2
function Reach.tucked(from, lean): (boolean, string?)
	local half = lean.size / 2
	for fz = -1, 1, 0.05 do
		for _, fx in { -1, 0, 1 } do
			local p = lean.cf * Vector3.new(fx * half.X, half.Y, fz * half.Z)
			if over(from, p, 1) then
				local below = surfaceY(from, p) - p.Y
				if below > Reach.TUCK and below < HOVER + 4 + 20 then
					return false, string.format("it begins %.0f under the floor it is run onto from, at %.0f, %.0f, %.0f: a body runs off the edge and falls onto it", below, p.X, p.Y, p.Z)
				end
			end
		end
	end
	return true, nil
end

-- A slab leaning from one level to the next, run or slid down: not steeper than MAX_SLOPE.
function Reach.slope(box): (boolean, string?, number)
	local angle = math.deg(math.acos(math.clamp(box.cf.UpVector.Y, -1, 1)))
	if angle > Reach.MAX_SLOPE then
		return false, string.format("leans %.0f degrees, more than %d", angle, Reach.MAX_SLOPE), angle
	end
	return true, nil, angle
end

-- Room over a leaning slab run down its length (its middle, and a body's breadth either side of it): nothing of
-- others comes within a standing body over it. Played: a chute that came down onto a ramp in line with it made a
-- wedge under its end that a player running down the ramp stuck in, though every edge proved.
function Reach.headroom(box, others): (boolean, string?)
	local half = box.size / 2
	local stand = HOVER + 2.3 + 0.2
	for fz = -0.95, 0.95, 0.05 do
		for _, x in { 0, -(half.X - 2), half.X - 2 } do
			local p = box.cf * Vector3.new(x, half.Y, fz * half.Z)
			for _, other in others do
				for _, h in { HOVER, stand - BODY } do
					if hits(other, p + Vector3.yAxis * h, BODY) then
						return false, string.format("no room to run under %s at %.0f, %.0f, %.0f", other.name or "something", p.X, p.Y, p.Z)
					end
				end
			end
		end
	end
	return true, nil
end

-- A low way under something across a floor: room to slide under, not to stand.
function Reach.under(floor: number, ceiling: number): (boolean, string?)
	local room = ceiling - floor
	local low = C.SlideHoverHeight + 0.9 + 0.3 -- the body down, and a little air
	local stand = HOVER + 2.3 + 0.2 -- the top of a standing body, and a little air
	if room < low then
		return false, string.format("%.1f under it: no room even sliding", room)
	elseif room >= stand then
		return false, string.format("%.1f under it: walked under, not slid", room)
	end
	return true, nil
end

-- Lowering on the rope: step off the lip of from, hook the anchor beside it, let out (tapped) rope to come down
-- onto to. The rope needed must be within MaxRope with room, and the hang over the target.
function Reach.lower(from, to, anchor: Vector3, solids)
	local edge = lip(from, anchor)
	local hang = Vector3.new(anchor.X, surfaceY(to, anchor), anchor.Z)
	local need = anchor.Y - (hang.Y + HOVER)
	local facts = { need = need, taps = 0 }
	if not over(to, hang, 1) then
		return false, "the rope does not hang over the place below", facts
	end
	if need > C.MaxRope * 0.92 then
		return false, string.format("needs %.0f of rope, more than %.0f", need, C.MaxRope * 0.92), facts
	end
	if (anchor - (edge + Vector3.yAxis * HOVER)).Magnitude > 14 then
		return false, "the hold is not by the edge", facts
	end
	-- fly it: run off at full speed, hook, tap out whole lengths (Controls.PAY_OUT each), and hold on until the feet are
	-- down. Stepping off swings the body; the place below must be under the swing, not only under the hold.
	local dir = Vector3.new(anchor.X - edge.X, 0, anchor.Z - edge.Z)
	dir = if dir.Magnitude > 0.01 then dir.Unit else Vector3.zAxis
	local start = edge + Vector3.yAxis * HOVER
	local first = (anchor - start).Magnitude
	local payOut = math.max(need - first, 0)
	facts.taps = math.ceil(payOut / PAY_OUT)
	local r = Reach.fly(start, dir * C.SprintSpeed, { target = to, solids = solids, anchor = anchor, hookAt = 0.05,
		payOut = facts.taps * PAY_OUT, limit = 14, wish = Vector3.zero })
	local ok, why = judge(r, "lowered")
	facts.path = r.path
	-- a body swung that far could as well have swung past: it must come down well inside the place below
	if ok then
		local at = to.cf:PointToObjectSpace(r.path[#r.path])
		local half = to.size / 2
		local inside = math.min(half.X - math.abs(at.X), half.Z - math.abs(at.Z))
		if inside < 8 then -- played, a run-off swung 6 further than this flight: the forward key is held a moment
			return false, string.format("the swing comes down %.1f from the edge of the place below", inside), facts
		end
		-- and flown as played: the forward key let go CARRY after the hook, not at once, and the rope let out tap by
		-- tap with a moment between taps (played: a lowering onto a house roof 4 inside its eaves swung out past them
		-- as often as not, and the body hung against the wall under the eaves; this flight had come down 12 inside)
		for _, gap in Reach.TAP_GAPS do
			local held = Reach.fly(start, dir * C.SprintSpeed, { target = to, solids = solids, anchor = anchor, hookAt = 0.05,
				payOut = facts.taps * PAY_OUT, limit = 16, wish = dir, wishUntil = 0.05 + Reach.CARRY, tapGap = gap })
			local what = string.format("lowered with the forward key held a moment, %.2f s between taps", gap)
			local heldOk, heldWhy = judge(held, what)
			if heldOk then
				local landed = to.cf:PointToObjectSpace(held.path[#held.path])
				if math.min(half.X - math.abs(landed.X), half.Z - math.abs(landed.Z)) < Reach.BACK then
					heldOk, heldWhy = false, what .. ": comes down on the very edge"
				end
			end
			if not heldOk then
				return false, heldWhy, facts
			end
		end
	end
	return ok, why, facts
end

return Reach
