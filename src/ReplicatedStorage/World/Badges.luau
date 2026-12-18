-- The badges, and which moment earns which. The owner makes each badge on the Roblox website (see the README) and
-- pastes its id here; while an id is 0 that badge is never sent. Pure: ServerScriptService.Records awards them.
local Halls = require(script.Parent.Halls)
local Story = require(script.Parent.Story)

local Badges = {}

Badges.LIST = {
	{ key = "chapter1", id = 0, name = "Last Light", description = "Stood on the first pad of the descent, on the sunset roof." },
	{ key = "chapter2", id = 0, name = "The Rust Veins", description = "Reached the second chapter, under the lid, where the pipes still breathe." },
	{ key = "chapter3", id = 0, name = "Lantern Rows", description = "Reached the third chapter, where someone still keeps the lamps burning." },
	{ key = "chapter4", id = 0, name = "The Still", description = "Reached the fourth chapter. No houses. No voices." },
	{ key = "gate", id = 0, name = "The Gate", description = "Reached the gate at the bottom of the first layer." },
	{ key = "unbroken", id = 0, name = "Nothing Held, Nothing Lost", description = "Went from the roof to the gate without one fall." },
	{ key = "logs", id = 0, name = "Every Voice", description = "Heard every log on the way down, the gate's included." },
}

local byKey = {}
for _, badge in Badges.LIST do
	byKey[badge.key] = badge
end

-- The id to award, or nil while the badge has not been made (or there is no such badge).
function Badges.id(key: string): number?
	local badge = byKey[key]
	return if badge and badge.id ~= 0 then badge.id else nil
end

-- A pad reached: the chapter it is in.
function Badges.forPad(index: number): { string }
	local hall = Story.hallOf[index]
	return if hall then { "chapter" .. Halls[hall].chapter } else {}
end

-- A pad reached on foot: its chapter's badge, unless the player was taken to a friend inside that chapter in this
-- descent (carriedInto, World/Timing). A chapter walked into later still counts.
function Badges.forWalk(index: number, carriedInto: number?): { string }
	local hall = Story.hallOf[index]
	if not hall or Halls[hall].chapter == carriedInto then
		return {}
	end
	return { "chapter" .. Halls[hall].chapter }
end

-- The gate reached. summary is World/Timing's: a descent with no time was not timed from the first pad, so
-- whether it fell on the way is not known, and it earns nothing for that.
function Badges.forGate(summary): { string }
	local keys = { "gate" }
	if summary.seconds and (summary.falls or 0) == 0 then
		table.insert(keys, "unbroken")
	end
	return keys
end

-- Logs heard, out of every one there is.
function Badges.forHeard(count: number): { string }
	return if count >= #Story then { "logs" } else {}
end

return Badges
