-- Tests for ReplicatedStorage.World.FallWatch: a fall counted by the server from where the body was, not from the client's word.
return function(t)
	local World = game:GetService("ReplicatedStorage").World
	local FallWatch = require(World.FallWatch)
	local expect = t.expect
	local STEP = FallWatch.EVERY

	-- Feeds heights one sample apart; returns how many falls were seen
	local function run(watch, heights: { number }): number
		local falls = 0
		for _, y in heights do
			if FallWatch.step(watch, y, STEP) then
				falls += 1
			end
		end
		return falls
	end
	local function drop(from: number, to: number, speed: number): { number }
		local list = {}
		local y = from
		while y > to do
			y -= speed * STEP
			table.insert(list, y)
		end
		return list
	end
	local function join(...)
		local all = {}
		for _, list in { ... } do
			table.move(list, 1, #list, #all + 1, all)
		end
		return all
	end

	t.test("a long fast drop and then a jump back up to the pad is a fall", function()
		local watch = FallWatch.new()
		expect.equal(run(watch, join({ 0, 0, 0 }, drop(0, -320, 90), { -2 })), 1)
	end)

	t.test("going back up without having fallen is no fall: the gate's way home, a lift, a board", function()
		local watch = FallWatch.new()
		expect.equal(run(watch, { -5000, -5000, -5000, 200, 200 }), 0)
	end)

	t.test("a slow way down, then sent back up, is no fall", function()
		local watch = FallWatch.new()
		-- climbing down 300 studs at walking pace, then the exit's board sends the player back up
		expect.equal(run(watch, join({ 0 }, drop(0, -300, 10), { 0 })), 0)
	end)

	t.test("a long drop caught by the rope and stood on is no fall", function()
		local watch = FallWatch.new()
		local caught = join({ 0 }, drop(0, -240, 90))
		for _ = 1, 12 do
			table.insert(caught, -240) -- standing where the rope set the player down
		end
		table.insert(caught, 0) -- later, sent up by the board
		expect.equal(run(watch, caught), 0)
	end)

	t.test("a short drop is no fall, however it ends", function()
		local watch = FallWatch.new()
		expect.equal(run(watch, join({ 0 }, drop(0, -60, 90), { 0 })), 0)
	end)

	t.test("two falls are two", function()
		local watch = FallWatch.new()
		local one = join({ 0 }, drop(0, -300, 90), { 0, 0, 0 })
		expect.equal(run(watch, join(one, one)), 2)
	end)

	t.test("a move the server made is not a fall", function()
		local watch = FallWatch.new()
		local heights = join({ 0 }, drop(0, -300, 90))
		run(watch, heights)
		FallWatch.moved(watch) -- the server put the player somewhere itself
		expect.equal(FallWatch.step(watch, 0, STEP), false)
	end)
end
