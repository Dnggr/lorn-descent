-- Pure movement maths: no instances, no state. Tested by ServerStorage.UnitTest.Cases.Motion_Test.
local C = require(script.Parent.Config)

local Motion = {}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function moveToward(from: Vector3, to: Vector3, maxDelta: number): Vector3
	local delta = to - from
	if delta.Magnitude <= maxDelta then
		return to
	end
	return from + delta.Unit * maxDelta
end

-- Horizontal velocity while running. Speed above wishSpeed bleeds off slowly.
function Motion.ground(v: Vector3, wishDir: Vector3, wishSpeed: number, dt: number): Vector3
	local h = flat(v)
	if wishDir.Magnitude < 0.01 then
		return moveToward(h, Vector3.zero, C.StopDecel * dt)
	end
	local speed = math.max(wishSpeed, h.Magnitude - C.OverspeedDecel * dt)
	return moveToward(h, wishDir.Unit * speed, C.GroundAccel * dt)
end

-- Airborne velocity: steering changes direction but never adds speed beyond current momentum.
function Motion.air(v: Vector3, wishDir: Vector3, dt: number): Vector3
	local h = flat(v)
	local limit = math.max(h.Magnitude, C.AirControlSpeed)
	h += wishDir * C.AirAccel * dt
	if h.Magnitude > limit then
		h = h.Unit * limit
	end
	return Vector3.new(h.X, math.max(v.Y - C.Gravity * dt, -C.TerminalSpeed), h.Z)
end

-- Horizontal velocity while sliding: friction slows it, slopes feed it.
function Motion.slide(v: Vector3, groundNormal: Vector3, dt: number): Vector3
	local h = moveToward(flat(v), Vector3.zero, C.SlideFriction * dt)
	h += flat(groundNormal) * groundNormal.Y * C.Gravity * dt
	if h.Magnitude > C.SlideMaxSpeed then
		h = h.Unit * math.max(C.SlideMaxSpeed, flat(v).Magnitude - C.SlideFriction * dt)
	end
	return h
end

-- Rope as a one-way distance limit. reelRate > 0 shortens it, < 0 lengthens it.
-- Returns velocity, new length, a position correction that is not momentum, and whether it is taut.
function Motion.rope(pos: Vector3, v: Vector3, anchor: Vector3, length: number, reelRate: number, dt: number)
	local offset = pos - anchor
	local dist = offset.Magnitude
	if reelRate > 0 then
		length = math.max(math.min(length, dist), C.MinRope) -- take up slack at once
	end
	local newLength = math.clamp(length - reelRate * dt, C.MinRope, C.MaxRope)
	if dist < length or dist < 1e-3 then
		return v, newLength, Vector3.zero, false
	end
	local dir = offset / dist
	local radial = v:Dot(dir)
	local allowed = math.min(radial, (newLength - length) / dt)
	local correction = math.min((dist - length) * C.RopeStiffness, C.RopeMaxCorrection)
	return v + dir * (allowed - radial), newLength, dir * -correction, true
end

-- A hook rolling along a wire. offset is measured from the wire's middle; slope is how steeply the
-- wire drops in the +offset direction (-1 to 1). Returns the new offset and speed.
function Motion.zip(offset: number, speed: number, slope: number, halfLength: number, dt: number): (number, number)
	speed = math.clamp(speed + slope * C.ZipAccel * dt, -C.ZipMaxSpeed, C.ZipMaxSpeed)
	offset += speed * dt
	local limit = halfLength - 1
	if math.abs(offset) >= limit then
		return math.sign(offset) * limit, 0
	end
	return offset, speed
end

-- Velocity along a wall, keeping momentum, with weakened gravity.
function Motion.wallRun(v: Vector3, normal: Vector3, dt: number): Vector3
	local along = flat(v - normal * v:Dot(normal))
	if along.Magnitude > 1e-3 then
		along = along.Unit * math.max(along.Magnitude, C.WallRunSpeed)
	end
	local y = math.min(v.Y, C.WallRunMaxRise) - C.Gravity * C.WallRunGravityScale * dt
	return Vector3.new(along.X, y, along.Z)
end

function Motion.wallJump(v: Vector3, normal: Vector3): Vector3
	local along = flat(v - normal * v:Dot(normal))
	return along + flat(normal).Unit * C.WallJumpOut + Vector3.yAxis * C.WallJumpUp
end

-- 0 to 100, from the downward speed at landing.
function Motion.fallDamage(impactSpeed: number): number
	return math.clamp((impactSpeed - C.SafeImpact) / (C.FatalImpact - C.SafeImpact), 0, 1) * 100
end

local STAMINA_RATE = { Rope = -C.StaminaRope, Reel = -C.StaminaReel, Rest = C.StaminaRegen, Air = 0 }

function Motion.stamina(value: number, mode: string, dt: number): number
	return math.clamp(value + STAMINA_RATE[mode] * dt, 0, C.MaxStamina)
end

-- Where there is no floor, a long fall with nothing held has to end somewhere. holdY is the height the fall is
-- counted from: it follows the player while they hold on to anything, and the top of a jump.
-- Returns the new holdY, and whether the player is lost.
-- The hook's snap. Of the points within reach and within the cone, the one nearest the line of sight.
-- cosine is the cosine of the cone's half angle.
function Motion.snap(origin: Vector3, look: Vector3, points: { Vector3 }, range: number, cosine: number): number?
	local best, bestDot = nil, cosine
	for index, point in points do
		local to = point - origin
		local distance = to.Magnitude
		if distance > 0.01 and distance <= range then
			local dot = to:Dot(look) / distance
			if dot >= bestDot then
				best, bestDot = index, dot
			end
		end
	end
	return best
end

-- The holds to mark with a dot on the screen: within range and within the cone in front (cosine of its half
-- angle), nearest the line of sight first, at most most of them. Returns their places in the list.
function Motion.dots(origin: Vector3, look: Vector3, points: { Vector3 }, range: number, cosine: number, most: number): { number }
	local found = {}
	for index, point in points do
		local to = point - origin
		local distance = to.Magnitude
		if distance > 0.01 and distance <= range then
			local dot = to:Dot(look) / distance
			if dot >= cosine then
				table.insert(found, { index, dot })
			end
		end
	end
	table.sort(found, function(a, b)
		return a[2] > b[2]
	end)
	local picked = {}
	for k = 1, math.min(most, #found) do
		picked[k] = found[k][1]
	end
	return picked
end

-- The place on a box that a line of sight passes closest to.
function Motion.nearestOnBox(frame: CFrame, size: Vector3, origin: Vector3, look: Vector3): Vector3
	local half = size / 2
	local point = frame.Position
	for _ = 1, 3 do
		local along = math.max((point - origin):Dot(look), 0)
		local at = frame:PointToObjectSpace(origin + look * along)
		point = frame:PointToWorldSpace(Vector3.new(
			math.clamp(at.X, -half.X, half.X), math.clamp(at.Y, -half.Y, half.Y), math.clamp(at.Z, -half.Z, half.Z)))
	end
	return point
end

function Motion.voidFall(holdY: number, y: number, held: boolean, limit: number): (number, boolean)
	if held or y > holdY then
		return y, false
	end
	return holdY, holdY - y > limit
end

return Motion
