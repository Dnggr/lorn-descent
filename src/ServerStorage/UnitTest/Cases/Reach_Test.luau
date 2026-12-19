-- Tests for ReplicatedStorage.Movement.Reach: moves judged from the movement numbers alone.
return function(t)
	local Movement = game:GetService("ReplicatedStorage").Movement
	local Reach = require(Movement.Reach)
	local C = require(Movement.Config)
	local expect = t.expect

	local function box(x0, x1, z0, z1, topY, thick)
		thick = thick or 2
		return { cf = CFrame.new((x0 + x1) / 2, topY - thick / 2, (z0 + z1) / 2), size = Vector3.new(x1 - x0, thick, z1 - z0) }
	end

	t.test("a running jump carries 26.6 studs before it has dropped 6, as the routes were measured", function()
		expect.near(Reach.jumpRange(6), 26.6, 0.1)
		expect.near(Reach.jumpRange(0), 2 * C.JumpSpeed / C.Gravity * C.SprintSpeed, 1e-6)
		expect.near(Reach.SAFE_DROP, 17.47, 0.01)
	end)

	t.test("a gap of 16 with a drop of 6 is jumped fairly; a gap of 26 is not", function()
		local from = box(-6, 6, -40, 0, 0)
		expect.truthy((Reach.jump(from, box(-6, 6, 16, 50, -6), true, {})))
		local ok, why = Reach.jump(from, box(-6, 6, 26, 60, -6), true, {})
		expect.falsy(ok)
		expect.truthy(why ~= nil)
	end)

	t.test("a step off 14 lands unhurt; one of 30 hurts", function()
		local from = box(-6, 6, -40, 0, 0)
		expect.truthy((Reach.jump(from, box(-6, 6, 0, 40, -14), false, {})))
		expect.falsy((Reach.jump(from, box(-6, 6, 0, 40, -30), false, {})))
	end)

	t.test("a step off a steep slab's low end lands harder than a level step off of the same height", function()
		local level = box(-6, 6, -40, 0, 0)
		-- a slab from 22 up, 40 back, down to the lip at 0
		local slab = { cf = CFrame.lookAt(Vector3.new(0, 11, -20), Vector3.new(0, 0, 0)) * CFrame.new(0, -1, 0), size = Vector3.new(12, 2, (Vector3.new(0, 22, 40)).Magnitude), lean = true }
		local to = box(-8, 8, 0, 40, -16)
		local _, _, flat = Reach.jump(level, to, false, {}, Vector3.new(0, -16, 12), Vector3.new(0, 0, 0))
		local _, _, steep = Reach.jump(slab, to, false, {}, Vector3.new(0, -16, 12), Vector3.new(0, 0, 0))
		expect.truthy(flat.impact ~= nil and steep.impact ~= nil)
		expect.truthy(steep.impact > flat.impact + 1)
	end)

	t.test("a slab run down with something low over it has no room; with it high, it has", function()
		local ramp = { cf = CFrame.lookAt(Vector3.new(0, 0, 0), Vector3.new(0, -20, 100)) * CFrame.new(0, -1, 0), size = Vector3.new(10, 2, (Vector3.new(0, 20, 100)).Magnitude), lean = true }
		local low = { name = "chute", cf = CFrame.new(0, -6, 30), size = Vector3.new(10, 2, 20) }
		local ok, why = Reach.headroom(ramp, { low })
		expect.falsy(ok)
		expect.truthy(string.find(why, "chute", 1, true))
		local high = { name = "chute", cf = CFrame.new(0, 6, 30), size = Vector3.new(10, 2, 20) }
		expect.truthy((Reach.headroom(ramp, { high })))
	end)

	t.test("a jump that would hit a beam on the way is not made", function()
		local from = box(-6, 6, -40, 0, 0)
		local beam = { name = "beam", cf = CFrame.new(0, 7.5, 4.5), size = Vector3.new(20, 2, 2) }
		local ok, why = Reach.jump(from, box(-6, 6, 16, 50, -6), true, { beam })
		expect.falsy(ok)
		expect.truthy(string.find(why, "beam", 1, true))
	end)

	t.test("a swing from a hold above carries across a gap no jump could, with time to let go", function()
		local from = box(-6, 6, -40, 0, 0)
		local to = box(-8, 8, 55, 90, -4)
		expect.falsy((Reach.jump(from, to, true, {})))
		local ok, why, facts = Reach.swing(from, to, Vector3.new(0, 20, 35), true, { to })
		expect.truthy(ok)
		expect.truthy(facts.window >= Reach.WINDOW)
		expect.equal(why, nil)
	end)

	t.test("a swing onto a place it can only reach the near edge of is no swing (played: met its face)", function()
		local from = box(-6, 6, -40, 0, 0)
		-- the same swing, the place below cut back so every landing is within BACK of its near edge or runs off it
		local ok = Reach.swing(from, box(-8, 8, 82, 86, -4), Vector3.new(0, 20, 35), true, {})
		expect.falsy(ok)
		local back, ahead, across = Reach.room(box(-8, 8, 55, 90, -4), Vector3.new(0, -1, 60), Vector3.zAxis)
		expect.near(back, 5, 0.3)
		expect.near(ahead, 30, 0.3)
		expect.near(across, 8, 0.3)
	end)

	t.test("a hold far below the take-off, hooked at once, lets the body hit the deck: no swing", function()
		-- the rope a hook fired at once takes is longer than the hold is high over the deck
		local from = box(-6, 6, -40, 0, 0)
		local deck = box(-20, 20, 30, 100, -125)
		local ok, why = Reach.swing(from, deck, Vector3.new(0, -55, 35), true, {})
		expect.falsy(ok)
		expect.truthy(string.find(why, "too long", 1, true))
	end)

	t.test("a hold out of reach is no swing", function()
		local from = box(-6, 6, -40, 0, 0)
		local ok, why = Reach.swing(from, box(-8, 8, 55, 90, -4), Vector3.new(0, 30, 90), true, {})
		expect.falsy(ok)
		expect.truthy(string.find(why, "away", 1, true))
	end)

	t.test("a wall-run carries 36 along a wall to a ledge 5 lower; without the wall it falls short", function()
		local from = box(-12, 0, -40, 0, 0)
		local to = box(-12, 0, 36, 80, -5)
		local wall = { cf = CFrame.new(-13, -10, 18), size = Vector3.new(2, 40, 44) }
		local ok = Reach.wallRun(Vector3.new(-10.6, 0, 0), to, wall, Vector3.xAxis, {})
		expect.truthy(ok)
		expect.falsy((Reach.jump(from, to, true, {})))
	end)

	t.test("slabs: 35 degrees is run down, 45 is not; a beam 4 up is slid under, 6 up walked under", function()
		local lean = function(deg)
			return { cf = CFrame.Angles(math.rad(deg), 0, 0), size = Vector3.new(10, 1, 40) }
		end
		expect.truthy((Reach.slope(lean(35))))
		expect.falsy((Reach.slope(lean(45))))
		expect.truthy((Reach.under(0, 4)))
		expect.falsy((Reach.under(0, 6)))
		expect.falsy((Reach.under(0, 2)))
	end)

	t.test("a slab run onto from a deck begins at the deck's edge, not under it", function()
		local deck = box(-10, 10, -30, 0, 0)
		local slab = function(z0)
			local from, to = Vector3.new(0, 0, z0), Vector3.new(0, -50, z0 + 80)
			local middle = (from + to) / 2
			return { cf = CFrame.lookAt(middle, to) * CFrame.new(0, -1, 0), size = Vector3.new(10, 2, (to - from).Magnitude), lean = true }
		end
		expect.truthy((Reach.tucked(deck, slab(0))))
		expect.falsy((Reach.tucked(deck, slab(-30))))
	end)

	t.test("lowering: a hold at an edge, rope let out by taps onto a floor 90 below", function()
		local from = box(-10, 10, -30, 0, 0)
		local to = box(-20, 20, -10, 40, -90)
		local ok, why, facts = Reach.lower(from, to, Vector3.new(0, -2, 1.5), {})
		expect.truthy(ok)
		expect.equal(why, nil)
		expect.truthy(facts.taps >= 2 and facts.taps <= 4)
		local deep = box(-20, 20, -10, 40, -130)
		expect.falsy((Reach.lower(from, deep, Vector3.new(0, -2, 1.5), {})))
	end)

	t.test("lowering as played: the key let go a moment late and taps with gaps swing the body past a near edge", function()
		local from = box(-10, 10, -30, 0, 0)
		local hold = Vector3.new(0, -2, 8)
		expect.falsy((Reach.lower(from, box(-20, 20, -40, 16, -90), hold, {})))
		expect.truthy((Reach.lower(from, box(-20, 20, -40, 30, -90), hold, {})))
	end)

	t.test("lowering: running off swings the body, so a narrow roof just under the hold is missed", function()
		local from = box(-10, 10, -30, 0, 0)
		local narrow = box(-8, 8, -2, 12, -90)
		expect.falsy((Reach.lower(from, narrow, Vector3.new(0, -2, 1.5), {})))
	end)
end
