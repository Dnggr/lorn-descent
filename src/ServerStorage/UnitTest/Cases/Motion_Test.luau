-- Tests for ReplicatedStorage.Movement.Motion.
return function(t)
	local Movement = game:GetService("ReplicatedStorage").Movement
	local Motion = require(Movement.Motion)
	local C = require(Movement.Config)
	local expect = t.expect
	local DT = 1 / 60
	local FWD = Vector3.new(0, 0, -1)

	t.test("ground: reaches but does not exceed the wished speed", function()
		local v = Vector3.zero
		for _ = 1, 60 do
			v = Motion.ground(v, FWD, 18, DT)
		end
		expect.near(v.Magnitude, 18, 1e-3)
	end)

	t.test("ground: stops completely with no input", function()
		local v = FWD * 18
		for _ = 1, 60 do
			v = Motion.ground(v, Vector3.zero, 18, DT)
		end
		expect.near(v.Magnitude, 0, 1e-3)
	end)

	t.test("ground: extra momentum bleeds off slowly", function()
		local v = Motion.ground(FWD * 60, FWD, 32, DT)
		expect.near(v.Magnitude, 60 - C.OverspeedDecel * DT, 1e-3)
	end)

	t.test("air: steering never adds speed above current momentum", function()
		local v = Vector3.new(60, -5, 0)
		for _ = 1, 30 do
			v = Motion.air(v, FWD, DT)
		end
		expect.truthy(Vector3.new(v.X, 0, v.Z).Magnitude <= 60 + 1e-3)
		expect.truthy(v.Z < -5)
	end)

	t.test("air: gravity pulls down and stops at terminal speed", function()
		local v = Vector3.zero
		v = Motion.air(v, Vector3.zero, DT)
		expect.near(v.Y, -C.Gravity * DT, 1e-3)
		for _ = 1, 600 do
			v = Motion.air(v, Vector3.zero, DT)
		end
		expect.near(v.Y, -C.TerminalSpeed, 1e-3)
	end)

	t.test("slide: slows on flat ground and speeds up downhill", function()
		local flat = Motion.slide(FWD * 30, Vector3.yAxis, DT)
		expect.truthy(flat.Magnitude < 30)
		local downhill = Vector3.new(0, 1, -0.6).Unit
		local fast = Motion.slide(FWD * 30, downhill, DT)
		expect.truthy(fast.Magnitude > 30)
	end)

	t.test("rope: slack rope changes nothing", function()
		local v, length, correction, taut = Motion.rope(Vector3.new(0, -10, 0), FWD * 20, Vector3.zero, 30, 0, DT)
		expect.falsy(taut)
		expect.equal(v, FWD * 20)
		expect.equal(length, 30)
		expect.equal(correction, Vector3.zero)
	end)

	t.test("rope: taut rope removes only outward speed", function()
		local v, _, _, taut = Motion.rope(Vector3.new(0, -30, 0), Vector3.new(20, -50, 0), Vector3.zero, 30, 0, DT)
		expect.truthy(taut)
		expect.near(v.X, 20, 1e-3)
		expect.near(v.Y, 0, 1e-3)
	end)

	t.test("rope: reeling in pulls toward the anchor and shortens", function()
		local v, length = Motion.rope(Vector3.new(0, -30, 0), Vector3.zero, Vector3.zero, 30, C.ReelInSpeed, DT)
		expect.near(v.Y, C.ReelInSpeed, 1e-3)
		expect.near(length, 30 - C.ReelInSpeed * DT, 1e-3)
	end)

	t.test("rope: length stays inside its limits", function()
		local _, short = Motion.rope(Vector3.new(0, -5, 0), Vector3.zero, Vector3.zero, C.MinRope, 1000, DT)
		expect.equal(short, C.MinRope)
		local _, long = Motion.rope(Vector3.new(0, -5, 0), Vector3.zero, Vector3.zero, C.MaxRope, -1000, DT)
		expect.equal(long, C.MaxRope)
	end)

	t.test("rope: a player exactly at the anchor is safe", function()
		local v = Motion.rope(Vector3.zero, FWD, Vector3.zero, 5, 0, DT)
		expect.equal(v, FWD)
	end)

	t.test("rope: a free swing never leaves its radius or gains energy", function()
		local pos, v, length = Vector3.new(40, 0, 0), Vector3.zero, 40
		local correction
		for _ = 1, 600 do
			v = Motion.air(v, Vector3.zero, DT)
			v, length, correction = Motion.rope(pos, v, Vector3.zero, length, 0, DT)
			pos += (v + correction) * DT
			expect.truthy(pos.Magnitude < 42)
			expect.truthy(v.Magnitude ^ 2 / 2 + C.Gravity * pos.Y < C.Gravity * 2)
		end
	end)

	t.test("zip: rolls downhill, caps its speed and stops at the end", function()
		local offset, speed = Motion.zip(0, 0, 0.5, 40, 1 / 60)
		expect.truthy(offset > 0 and speed > 0)
		local fastest = 0
		for _ = 1, 600 do
			offset, speed = Motion.zip(offset, speed, 0.5, 400, 1 / 60)
			fastest = math.max(fastest, speed)
		end
		expect.truthy(fastest <= 52)
		expect.near(offset, 399, 1e-3)
		expect.equal(speed, 0)
	end)

	t.test("zip: a wire sloping the other way rolls the other way", function()
		local offset = Motion.zip(0, 0, -0.5, 40, 1 / 60)
		expect.truthy(offset < 0)
	end)

	t.test("wallRun: moves along the wall, never into it", function()
		local v = Motion.wallRun(Vector3.new(10, 5, -20), Vector3.new(-1, 0, 0), DT)
		expect.near(v.X, 0, 1e-3)
		expect.truthy(v.Z < 0)
		expect.near(math.abs(v.Z), C.WallRunSpeed, 1e-3)
	end)

	t.test("wallRun: keeps momentum faster than the base speed", function()
		local v = Motion.wallRun(Vector3.new(0, 0, -55), Vector3.new(-1, 0, 0), DT)
		expect.near(v.Z, -55, 1e-3)
	end)

	t.test("wallJump: pushes away and up, keeping forward speed", function()
		local v = Motion.wallJump(FWD * 30, Vector3.new(-1, 0, 0))
		expect.near(v.X, -C.WallJumpOut, 1e-3)
		expect.near(v.Y, C.WallJumpUp, 1e-3)
		expect.near(v.Z, -30, 1e-3)
	end)

	t.test("fallDamage: safe, hurt and fatal falls", function()
		expect.equal(Motion.fallDamage(C.SafeImpact), 0)
		expect.equal(Motion.fallDamage(C.FatalImpact), 100)
		expect.equal(Motion.fallDamage(C.FatalImpact + 50), 100)
		expect.near(Motion.fallDamage((C.SafeImpact + C.FatalImpact) / 2), 50, 1e-3)
	end)

	t.test("stamina: drains, regenerates and stays in range", function()
		expect.near(Motion.stamina(50, "Reel", 1), 50 - C.StaminaReel, 1e-3)
		expect.near(Motion.stamina(50, "Rope", 1), 50 - C.StaminaRope, 1e-3)
		expect.equal(Motion.stamina(1, "Reel", 10), 0)
		expect.equal(Motion.stamina(99, "Rest", 10), C.MaxStamina)
		expect.equal(Motion.stamina(50, "Air", 1), 50)
	end)

	t.test("a long free fall is lost to the void", function()
		local hold, lost = Motion.voidFall(100, -99, false, 200)
		expect.equal(hold, 100)
		expect.falsy(lost)
		hold, lost = Motion.voidFall(100, -101, false, 200)
		expect.truthy(lost)
	end)

	t.test("anything held on to is not a fall, however far it goes down", function()
		local hold, lost = 100, false
		for y = 100, -900, -50 do -- a chute, a lift, a rope
			hold, lost = Motion.voidFall(hold, y, true, 200)
			expect.equal(hold, y)
			expect.falsy(lost)
		end
	end)

	t.test("a fall starts counting from where the player was put", function()
		-- after a teleport the hold is the new height, so the old one cannot kill
		local hold, lost = Motion.voidFall(-5000, -5010, false, C.VoidFall)
		expect.falsy(lost)
		expect.equal(C.VoidFall, 200)
	end)

	local CONE = math.cos(math.rad(C.SnapAngle))

	t.test("snap: of the points near the line of sight, the nearest to it is taken", function()
		local points = { Vector3.new(3, 0, -40), Vector3.new(1, 0, -40), Vector3.new(-2, 1, -40) }
		expect.equal(Motion.snap(Vector3.zero, FWD, points, C.GrappleRange, CONE), 2)
	end)

	t.test("snap: nothing out of reach, too far to the side, or behind", function()
		expect.equal(Motion.snap(Vector3.zero, FWD, { Vector3.new(0, 0, -(C.GrappleRange + 1)) }, C.GrappleRange, CONE), nil)
		expect.equal(Motion.snap(Vector3.zero, FWD, { Vector3.new(20, 0, -40) }, C.GrappleRange, CONE), nil)
		expect.equal(Motion.snap(Vector3.zero, FWD, { Vector3.new(0, 0, 40) }, C.GrappleRange, CONE), nil)
		expect.equal(Motion.snap(Vector3.zero, FWD, {}, C.GrappleRange, CONE), nil)
	end)

	t.test("snap: a point just inside the cone is taken, at any distance in reach", function()
		local side = math.tan(math.rad(C.SnapAngle - 0.5))
		expect.equal(Motion.snap(Vector3.zero, FWD, { Vector3.new(side * 10, 0, -10) }, C.GrappleRange, CONE), 1)
		expect.equal(Motion.snap(Vector3.zero, FWD, { Vector3.new(side * 80, 0, -80) }, C.GrappleRange, CONE), 1)
	end)

	t.test("snap: the place on a long beam that the eye passes closest to", function()
		-- a beam lying along X, thirty studs ahead, its near end five studs to the right of the line of sight
		local point = Motion.nearestOnBox(CFrame.new(20, 0, -30), Vector3.new(30, 1, 1), Vector3.zero, FWD)
		expect.near(point.X, 5, 1e-3)
		expect.near(point.Y, 0, 1e-3)
		expect.near(point.Z, -30, 0.51)
	end)

	t.test("dots: holds in reach and in front, the nearest the line of sight first, at most a few", function()
		local points = {
			Vector3.new(0, 0, -40), -- dead ahead
			Vector3.new(20, 0, -40), -- off to the side, still in front
			Vector3.new(0, 0, 40), -- behind
			Vector3.new(0, 0, -200), -- out of reach
			Vector3.new(5, 0, -40),
		}
		local picked = Motion.dots(Vector3.zero, FWD, points, C.GrappleRange, 0.5, 2)
		expect.equal(#picked, 2)
		expect.equal(picked[1], 1)
		expect.equal(picked[2], 5)
		local all = Motion.dots(Vector3.zero, FWD, points, C.GrappleRange, 0.5, 6)
		expect.equal(#all, 3)
		expect.equal(all[3], 2)
	end)

	t.test("snap: looked straight at, a beam is hooked where it is looked at", function()
		local point = Motion.nearestOnBox(CFrame.new(0, 0, -30), Vector3.new(30, 1, 1), Vector3.new(4, 0, 0), FWD)
		expect.near(point.X, 4, 1e-3)
	end)
end
