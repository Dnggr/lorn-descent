-- The board of best descents: an OrderedDataStore of whole seconds, lowest first, one key per player with the user
-- id in a fixed pattern. Pure: ServerScriptService.Records reads and writes it, MenuClient shows it.
local Timing = require(script.Parent.Timing)
local Chapters = require(script.Parent.Chapters)

local Board = {}

Board.STORE = "BestDescent_v1"
Board.SHOWN = 10 -- places shown
Board.READ = 100 -- places read: a player further down sees their own time without a place

function Board.key(userId: number): string
	return "User_" .. userId
end

function Board.userOf(key: string): number?
	local id = string.match(key, "^User_(%d+)$")
	return if id then tonumber(id) else nil
end

-- Whole seconds, rounded up so a time is never shown faster than it was; nil for no time at all.
function Board.score(seconds: number): number?
	return if seconds > 0 then math.ceil(seconds) else nil
end

-- What the store keeps for a player who had old and has now finished in new: the better.
function Board.keep(old: any, new: number): number
	return if type(old) == "number" and old > 0 and old < new then old else new
end

-- The first few players' entries from a page of GetSortedAsync ({ key, value }), skipping anything not a player's.
function Board.top(page, most: number): { { userId: number, seconds: number } }
	local top = {}
	for _, entry in page do
		local userId = Board.userOf(entry.key)
		if userId and type(entry.value) == "number" then
			table.insert(top, { userId = userId, seconds = entry.value })
			if #top >= most then
				break
			end
		end
	end
	return top
end

-- A player's place on the page, or nil if they are not on it.
function Board.place(page, userId: number): number?
	local place = 0
	for _, entry in page do
		if Board.userOf(entry.key) then
			place += 1
			if Board.userOf(entry.key) == userId then
				return place
			end
		end
	end
	return nil
end

function Board.ordinal(n: number): string
	local last, tens = n % 10, n % 100
	local suffix = if tens >= 11 and tens <= 13 then "th"
		elseif last == 1 then "st"
		elseif last == 2 then "nd"
		elseif last == 3 then "rd"
		else "th"
	return n .. suffix
end

function Board.line(place: number, name: string, seconds: number): string
	return string.format("%2d  %s  %s", place, name, Timing.clock(seconds))
end

function Board.mine(place: number?, seconds: number?): string
	if not seconds then
		return "you have not reached the gate"
	end
	return if place then `you  {Board.ordinal(place)}  {Timing.clock(seconds)}` else `you  {Timing.clock(seconds)}`
end

function Board.logs(heard: number, total: number): string
	return `logs {heard}/{total}`
end

-- For a player with no time yet (and in Studio, or a server that cannot read the board): what there is to earn.
function Board.offer(heard: number, total: number): { string }
	return {
		`THE GATE IS {math.floor(Chapters.gateDepth * 0.28 / 100) * 100} M DOWN`,
		"reach the gate and your time goes on this board",
		"reach it without a fall: Nothing Held, Nothing Lost",
		"a badge for each chapter reached on foot",
		`{Board.logs(heard, total)} · hear every one: Every Voice`,
	}
end

return Board
