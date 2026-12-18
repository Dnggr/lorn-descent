-- Tests for ReplicatedStorage.World.Board: the board of best descents, read from an OrderedDataStore.
return function(t)
	local Board = require(game:GetService("ReplicatedStorage").World.Board)
	local expect = t.expect

	t.test("keys carry the user id in a fixed pattern, so a request to be forgotten can find them", function()
		expect.equal(Board.key(12345), "User_12345")
		expect.equal(Board.userOf("User_12345"), 12345)
		expect.equal(Board.userOf("Somebody"), nil)
		expect.equal(Board.userOf("User_x"), nil)
	end)

	t.test("a time is kept in whole seconds, and only a better one replaces it", function()
		expect.equal(Board.score(2467.8), 2468) -- never shown faster than it was
		expect.equal(Board.keep(nil, 2468), 2468)
		expect.equal(Board.keep(2400, 2468), 2400)
		expect.equal(Board.keep(2500, 2468), 2468)
		expect.equal(Board.keep("odd", 2468), 2468)
		expect.equal(Board.score(-5), nil)
		expect.equal(Board.score(0), nil)
	end)

	t.test("the top ten from a sorted page, and the player's own place in it", function()
		local page = {}
		for i = 1, 14 do
			table.insert(page, { key = Board.key(100 + i), value = 1000 + i * 10 })
		end
		table.insert(page, 3, { key = "Junk", value = 5 }) -- not a player's: skipped
		local top = Board.top(page, 10)
		expect.equal(#top, 10)
		expect.equal(top[1].userId, 101)
		expect.equal(top[1].seconds, 1010)
		expect.equal(top[10].userId, 110)
		expect.equal(Board.place(page, 113), 13)
		expect.equal(Board.place(page, 999), nil)
	end)

	t.test("the lines the board shows", function()
		expect.equal(Board.line(1, "Somebody", 2467), " 1  Somebody  41:07")
		expect.equal(Board.line(10, "Ann", 59), "10  Ann  0:59")
		expect.equal(Board.mine(14, 2467), "you  14th  41:07")
		expect.equal(Board.mine(nil, 2467), "you  41:07")
		expect.equal(Board.mine(nil, nil), "you have not reached the gate")
		expect.equal(Board.ordinal(1), "1st")
		expect.equal(Board.ordinal(2), "2nd")
		expect.equal(Board.ordinal(3), "3rd")
		expect.equal(Board.ordinal(11), "11th")
		expect.equal(Board.ordinal(12), "12th")
		expect.equal(Board.ordinal(13), "13th")
		expect.equal(Board.ordinal(22), "22nd")
		expect.equal(Board.ordinal(101), "101st")
	end)

	t.test("the logs found", function()
		expect.equal(Board.logs(12, 39), "logs 12/39")
	end)

	t.test("with no time on the board, the panel says what there is to earn, not only that nothing is done", function()
		local lines = Board.offer(5, 39)
		expect.truthy(#lines >= 3)
		local all = table.concat(lines, "\n")
		expect.truthy(string.find(all, "gate", 1, true) ~= nil)
		expect.truthy(string.find(all, "5/39", 1, true) ~= nil)
		expect.falsy(string.find(all, "you have not reached the gate", 1, true))
	end)
end
