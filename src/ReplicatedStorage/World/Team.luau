-- Playing together. Pure: Progress keeps one set of lit things for the whole server and moves players to friends;
-- TaskClient, MatesClient and the menu show it.
--
-- The rule for what is saved: everyone in a server shares one set of lit things. Whoever lights one, it is saved
-- for every player in the server; a player who joins brings what their save has lit, and takes what the server has.
-- Starting again from the gate clears a player's own; the halls go dark again only when nobody here still has them.
local Tasks = require(script.Parent.Tasks)

local Team = {}

Team.PING_REACH = 1200 -- studs: further than anyone sees through the haze
Team.PING_SECONDS = 6 -- how long a ping stays up
Team.JOIN_REACH = 16 -- studs from a terminal to ask it to take you to a friend

-- What each kind of thing is called when someone else switches it on
local VERBS = { fuses = "set a fuse", valves = "turned a valve", lamps = "lit a lamp", beacons = "woke a beacon" }

-- "6.2" -> "Lit6_2", the workspace attribute the server sets once it is on (attribute names take no dots).
function Team.attribute(key: string): string
	return "Lit" .. string.gsub(key, "%.", "_")
end

function Team.keyOf(attribute: string): string?
	local hall, index = string.match(attribute, "^Lit(%d+)_(%d+)$")
	return if hall then hall .. "." .. index else nil
end

-- Whether a key names a real thing to switch on.
function Team.valid(key: any): boolean
	if type(key) ~= "string" then
		return false
	end
	local hall, index = string.match(key, "^(%d+)%.(%d+)$")
	hall, index = tonumber(hall), tonumber(index)
	return hall ~= nil and Tasks[hall] ~= nil and index >= 1 and index <= Tasks[hall].need
end

-- Adds to a list of keys the valid ones it lacks; returns those added.
function Team.merge(list: { string }, keys: { any }): { string }
	local added = {}
	for _, key in keys do
		if Team.valid(key) and not table.find(list, key) then
			table.insert(list, key)
			table.insert(added, key)
		end
	end
	return added
end

-- Every key in any of the lists, as a set.
function Team.union(lists: { { string } }): { [string]: boolean }
	local set = {}
	for _, list in lists do
		for _, key in list do
			if Team.valid(key) then
				set[key] = true
			end
		end
	end
	return set
end

-- "Ash set a fuse · 2/3", for the others.
function Team.litLine(name: string, hall: number, count: number): string
	local spec = Tasks[hall]
	return `{name} {VERBS[spec.unit] or "switched one on"} · {count}/{spec.need}`
end

export type Mate = { name: string, userId: number, pad: number }

-- The players at a deeper pad than mine, deepest first.
function Team.deeper(players: { Mate }, mine: number): { Mate }
	local list = {}
	for _, mate in players do
		if Team.canJoin(mine, mate.pad) then
			table.insert(list, mate)
		end
	end
	table.sort(list, function(a, b)
		return if a.pad ~= b.pad then a.pad > b.pad else a.userId < b.userId
	end)
	return list
end

function Team.canJoin(mine: number, theirs: number): boolean
	return theirs >= 1 and theirs > mine
end

local function finite(v: Vector3): boolean
	return v.X == v.X and v.Y == v.Y and v.Z == v.Z and math.abs(v.X) < math.huge and math.abs(v.Y) < math.huge
		and math.abs(v.Z) < math.huge
end

-- A pinged point: a real position, within reach of the player who pinged it.
function Team.pingOk(target: any, from: Vector3): boolean
	return typeof(target) == "Vector3" and finite(target) and (target - from).Magnitude <= Team.PING_REACH
end

return Team
