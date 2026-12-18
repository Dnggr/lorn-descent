-- Tests for ReplicatedStorage.World.FallWatch: every death counted by the server from where the body went, not from
-- the client's word. A death of any kind (the void, a landing too hard, a fall timed out) ends the same way: the
-- body is put back on a pad (or the roof's spawn), further in one moment than its speed could carry it.
return function(t)
	local World = game:GetService("ReplicatedStorage").World
	local FallWatch = require(World.FallWatch)
	local expect = t.expect
	local STEP = FallWatch.EVERY

	-- Pads the game puts players back on: index -> where the body stands on it. 0 is the roof's spawn.
	local SPOTS = { [0] = Vector3.new(0, 100, 0), [1] = Vector3.new(0, 0, 0), [2] = Vector3.new(60, -80, 0), [3] = Vector3.new(300, -400, 0) }

	-- Feeds positions one sample apart; returns the pads put back on, in order
	local function run(watch, positions: { Vector3 }): { number }
		local backs = {}
		for _, position in positions do
			watch.clock = (watch.clock or 0) + STEP
			local index = FallWatch.step(watch, position, STEP, SPOTS, watch.clock)
			if index then
				table.insert(backs, index)
			end
		end
		return backs
	end
	local function line(from: Vector3, to: Vector3, speed: number): { Vector3 }
		local list = {}
		local steps = math.max(1, math.ceil((to - from).Magnitude / (speed * STEP)))
		for i = 1, steps do
			table.insert(list, from:Lerp(to, i / steps))
		end
		return list
	end
	local function hold(at: Vector3, samples: number): { Vector3 }
		local list = {}
		for _ = 1, samples do
			table.insert(list, at)
		end
		return list
	end
	local function join(...): { Vector3 }
		local out = {}
		for _, list in { ... } do
			table.move(list, 1, #list, #out + 1, out)
		end
		return out
	end

	t.test("a fall into the void, put back on the pad, is one death on that pad", function()
		local watch = FallWatch.new()
		local backs = run(watch, join(hold(SPOTS[1], 2), line(SPOTS[1], Vector3.new(20, -260, 0), 150), hold(Vector3.new(20, -262, 0), 2), { SPOTS[1] }))
		expect.equal(#backs, 1)
		expect.equal(backs[1], 1)
	end)

	t.test("a landing too hard, 80 studs down onto steel, put back up, is a death", function()
		local watch = FallWatch.new()
		local floor = Vector3.new(30, -82, 10)
		local backs = run(watch, join(hold(SPOTS[1], 2), line(SPOTS[1], floor, 70), hold(floor, 3), { SPOTS[1] }))
		expect.equal(#backs, 1)
	end)

	t.test("dying before the first pad puts the player back at the roof's spawn: a death too", function()
		local watch = FallWatch.new()
		local backs = run(watch, join(hold(SPOTS[0], 2), line(SPOTS[0], Vector3.new(0, -150, 40), 120), hold(Vector3.new(0, -150, 40), 2), { SPOTS[0] }))
		expect.equal(backs[1], 0)
	end)

	t.test("walking or dropping onto a pad is no death", function()
		local watch = FallWatch.new()
		expect.equal(#run(watch, join(line(Vector3.new(-80, 0, 0), SPOTS[1], 30), hold(SPOTS[1], 4))), 0)
		expect.equal(#run(watch, join(line(SPOTS[1], SPOTS[2], 60), hold(SPOTS[2], 4))), 0)
	end)

	t.test("swinging fast past a pad is no death", function()
		local watch = FallWatch.new()
		expect.equal(#run(watch, line(Vector3.new(-600, -60, 0), Vector3.new(600, -100, 0), 200)), 0)
	end)

	t.test("being sent somewhere that is no pad (the exit's board) is no death", function()
		local watch = FallWatch.new()
		expect.equal(#run(watch, join(hold(SPOTS[3], 3), { Vector3.new(900, 500, 900) }, hold(Vector3.new(900, 500, 900), 3))), 0)
	end)

	t.test("two deaths are two", function()
		local watch = FallWatch.new()
		local one = join(hold(SPOTS[2], 2), line(SPOTS[2], Vector3.new(60, -400, 0), 150), hold(Vector3.new(60, -400, 0), 2), { SPOTS[2] })
		expect.equal(#run(watch, join(one, one)), 2)
	end)

	t.test("a move the server or the game made itself is not a death, even if it lands on a pad", function()
		local watch = FallWatch.new()
		run(watch, join(hold(SPOTS[1], 2), line(SPOTS[1], Vector3.new(0, -300, 0), 150)))
		FallWatch.moved(watch) -- taken to a friend, or a new descent from the gate
		expect.equal(#run(watch, join(hold(Vector3.new(0, -302, 0), 1), { SPOTS[3] }, hold(SPOTS[3], 2))), 0)
	end)

	t.test("the pad a player stands on, for the analytics", function()
		expect.equal(FallWatch.nearest(Vector3.new(61, -79, 2), SPOTS, 8), 2)
		expect.equal(FallWatch.nearest(Vector3.new(500, 0, 0), SPOTS, 8), nil)
	end)

	t.test("the client's word of a death and the put-back that follows are one death, not two", function()
		local watch = FallWatch.new()
		run(watch, join(hold(SPOTS[1], 2), line(SPOTS[1], Vector3.new(20, -260, 0), 150), hold(Vector3.new(20, -262, 0), 1)))
		expect.truthy(FallWatch.report(watch, watch.clock)) -- the client says it died: counted now
		expect.equal(#run(watch, join(hold(Vector3.new(20, -262, 0), 2), { SPOTS[1] }, hold(SPOTS[1], 3))), 0) -- the same death
	end)

	t.test("a death on the very pad the player comes back to is seen only by the client's word, and counts", function()
		local watch = FallWatch.new()
		run(watch, join(hold(SPOTS[1], 2), line(SPOTS[1] + Vector3.yAxis * 160, SPOTS[1], 120), hold(SPOTS[1], 4)))
		expect.truthy(FallWatch.report(watch, watch.clock))
	end)

	t.test("a client that never reports still has its put-backs counted, and a late word is not a second death", function()
		local watch = FallWatch.new()
		local backs = run(watch, join(hold(SPOTS[2], 2), line(SPOTS[2], Vector3.new(60, -400, 0), 150), hold(Vector3.new(60, -400, 0), 2), { SPOTS[2] }))
		expect.equal(#backs, 1)
		expect.falsy(FallWatch.report(watch, watch.clock + 0.5)) -- arrived after the put-back: the same death
		expect.truthy(FallWatch.report(watch, watch.clock + 30)) -- much later: another
	end)
end
