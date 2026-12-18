-- Tests for ReplicatedStorage.World.Team: one set of lit things for a server, going to a friend, and pings.
return function(t)
	local World = game:GetService("ReplicatedStorage").World
	local Team = require(World.Team)
	local Tasks = require(World.Tasks)
	local expect = t.expect

	t.test("a lit thing has an attribute name and back", function()
		expect.equal(Team.attribute("6.2"), "Lit6_2")
		expect.equal(Team.keyOf("Lit6_2"), "6.2")
		expect.equal(Team.keyOf("Lit12_3"), "12.3")
		expect.equal(Team.keyOf("Open6"), nil)
	end)

	t.test("only real things to switch on are kept", function()
		expect.equal(Team.valid("6.2"), true)
		expect.equal(Team.valid("12.3"), true)
		expect.equal(Team.valid("6.4"), false)
		expect.equal(Team.valid("13.1"), false)
		expect.equal(Team.valid("6.1.1"), false)
		expect.equal(Team.valid(6), false)
	end)

	t.test("merging adds only what is missing and says what it added", function()
		local mine = { "2.1" }
		local added = Team.merge(mine, { "2.1", "2.2", "junk", "3.1" })
		expect.equal(#mine, 3)
		expect.equal(#added, 2)
		expect.equal(added[1], "2.2")
		expect.equal(added[2], "3.1")
	end)

	t.test("the server's set is everything any player here has", function()
		local set = Team.union({ { "2.1", "2.2" }, { "2.2", "5.3" }, {} })
		expect.equal(set["2.1"], true)
		expect.equal(set["5.3"], true)
		expect.equal(set["9.1"], nil)
		expect.equal(Tasks.complete(set, 2), false)
	end)

	t.test("the others are told who lit what, and how many are on", function()
		expect.equal(Team.litLine("Ash", 2, 2), "Ash set a fuse · 2/3")
		expect.equal(Team.litLine("Ash", 5, 1), "Ash turned a valve · 1/3")
		expect.equal(Team.litLine("Ash", 8, 3), "Ash lit a lamp · 3/3")
		expect.equal(Team.litLine("Ash", 11, 3), "Ash woke a beacon · 3/3")
	end)

	t.test("only players at a deeper pad can be gone to, deepest first", function()
		local list = Team.deeper({
			{ name = "A", userId = 1, pad = 4 },
			{ name = "B", userId = 2, pad = 20 },
			{ name = "C", userId = 3, pad = 9 },
			{ name = "D", userId = 4, pad = 9 },
		}, 9)
		expect.equal(#list, 1)
		expect.equal(list[1].name, "B")
		local all = Team.deeper({ { name = "A", userId = 1, pad = 4 }, { name = "B", userId = 2, pad = 20 } }, 0)
		expect.equal(all[1].name, "B")
		expect.equal(all[2].name, "A")
		expect.equal(Team.canJoin(9, 10), true)
		expect.equal(Team.canJoin(10, 10), false)
		expect.equal(Team.canJoin(0, 0), false)
	end)

	t.test("a ping is a real point within reach of the player", function()
		local from = Vector3.new(0, -500, 0)
		expect.equal(Team.pingOk(Vector3.new(100, -520, 40), from), true)
		expect.equal(Team.pingOk(Vector3.new(5000, -500, 0), from), false) -- further than anyone sees
		expect.equal(Team.pingOk("here", from), false)
		expect.equal(Team.pingOk(Vector3.new(0 / 0, 0, 0), from), false)
		expect.equal(Team.pingOk(Vector3.new(math.huge, 0, 0), from), false)
	end)
end
