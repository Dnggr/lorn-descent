-- Tests for ServerScriptService.Together: one set of lit things for a server, and going to a friend, with stand-in
-- players (a model with a root part where the body stands) and a folder in place of the workspace.
return function(t)
	local Together = require(game:GetService("ServerScriptService").Together)
	local expect = t.expect

	local function standIn(position: Vector3)
		local character = Instance.new("Model")
		local root = Instance.new("Part")
		root.Name = "HumanoidRootPart"
		root.Position = position
		root.Parent = character
		return { Character = character, root = root }
	end
	local function setUp()
		local states = {}
		local board = Instance.new("Folder")
		local items = { ["2.1"] = Vector3.new(0, 0, 0), ["2.2"] = Vector3.new(100, 0, 0), ["2.3"] = Vector3.new(200, 0, 0) }
		local together = Together.new({ states = states, board = board, items = items, terminals = { Vector3.new(0, -50, 0) } })
		local a, b = standIn(Vector3.new(3, 0, 0)), standIn(Vector3.new(500, 0, 0))
		states[a] = { loaded = true, tasks = {}, checkpoint = 3, menu = true }
		states[b] = { loaded = true, tasks = {}, checkpoint = 9, menu = true }
		together:show()
		return together, states, board, a, b
	end

	t.test("only a player at the thing can switch it on, and then it is on for everyone here", function()
		local together, states, board, a, b = setUp()
		expect.equal(together:light(b, 2, 1, 0), nil) -- 500 studs away
		expect.equal(board:GetAttribute("Lit2_1"), nil)
		expect.equal(together:light(a, 2, 1, 1), 1)
		expect.equal(board:GetAttribute("Lit2_1"), true)
		expect.truthy(table.find(states[a].tasks, "2.1"))
		expect.truthy(table.find(states[b].tasks, "2.1")) -- saved for the one who was not there too
		expect.equal(states[b].dirty, true)
		expect.equal(together:light(a, 2, 1, 2), nil) -- already on
	end)

	t.test("nonsense and haste are refused", function()
		local together, _, _, a = setUp()
		expect.equal(together:light(a, 2, 4, 0), nil)
		expect.equal(together:light(a, "2", 1, 1), nil)
		expect.equal(together:light(a, 99, 1, 2), nil)
		expect.equal(together:light(a, 2, 1.5, 3), nil)
		expect.equal(together:light(a, 2, 1, 4), 1)
		a.root.Position = Vector3.new(100, 0, 3)
		expect.equal(together:light(a, 2, 2, 4.1), nil) -- too soon after the last
		expect.equal(together:light(a, 2, 2, 4.6), 2)
	end)

	t.test("the exit opens for everyone once the three are on", function()
		local together, _, board, a = setUp()
		expect.equal(board:GetAttribute("Open2"), false)
		for index, x in { 0, 100, 200 } do
			a.root.Position = Vector3.new(x, 0, 3)
			expect.equal(together:light(a, 2, index, index), index)
		end
		expect.equal(board:GetAttribute("Open2"), true)
		expect.equal(board:GetAttribute("Open3"), false)
	end)

	t.test("a player who joins brings what their save lit and takes what the server has", function()
		local together, states, board, a = setUp()
		together:light(a, 2, 1, 0)
		local c = standIn(Vector3.zero)
		states[c] = { loaded = true, tasks = { "5.1", "junk", "5.1" }, checkpoint = 0, menu = false }
		together:arrived(states[c])
		expect.equal(board:GetAttribute("Lit5_1"), true)
		expect.truthy(table.find(states[c].tasks, "2.1"))
		expect.truthy(table.find(states[a].tasks, "5.1"))
		expect.equal(table.find(states[c].tasks, "junk"), nil)
		expect.equal(#states[c].tasks, 2)
	end)

	t.test("starting again darkens the halls only when nobody here still has them", function()
		local together, states, board, a, b = setUp()
		together:light(a, 2, 1, 0)
		states[a].tasks = {} -- a went back to the roof
		together:gather()
		expect.equal(board:GetAttribute("Lit2_1"), true) -- b still has it
		states[b].tasks = {}
		together:gather()
		expect.equal(board:GetAttribute("Lit2_1"), nil)
	end)

	t.test("a player can be taken only to someone deeper, from a terminal or the open menu, not too often", function()
		local together, states, _, a, b = setUp()
		expect.equal((together:goTo(b, a, "menu", 0)), "not deeper") -- a is shallower
		expect.equal((together:goTo(a, a, "menu", 0)), "not deeper")
		expect.equal((together:goTo(a, nil, "menu", 0)), "not deeper")
		expect.equal((together:goTo(a, b, "menu", 0)), "not here") -- the menu was closed
		expect.equal((together:goTo(a, b, "terminal", 0)), "not here") -- 50 studs from the terminal
		a.root.Position = Vector3.new(0, -45, 0)
		local answer, pad = together:goTo(a, b, "terminal", 1)
		expect.equal(answer, "going")
		expect.equal(pad, 9)
		expect.equal((together:goTo(a, b, "terminal", 2)), "wait")
		states[a].menu = false
		states[a].menuUntil = 60
		expect.equal((together:goTo(a, b, "menu", 7)), "going")
		expect.equal((together:goTo(a, b, "sideways", 20)), "not here")
	end)

	t.test("the menu's go-to is only for a player who has not yet left it, within a time the server keeps", function()
		local together, states, _, a, b = setUp()
		states[a].menu = false -- the client never said the menu closed
		states[a].menuUntil = 30
		expect.equal((together:goTo(a, b, "menu", 40)), "not here") -- the server's window is over all the same
		states[a].menuUntil = nil -- never opened (a solo server, or a state from before)
		expect.equal((together:goTo(a, b, "menu", 1)), "not here")
	end)
end
