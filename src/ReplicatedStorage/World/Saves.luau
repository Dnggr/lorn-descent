-- How two copies of one player's save become one, so progress never goes backwards whichever server writes last:
-- a stale read on a new server (a solo teleport), a session that could not read its save, a server that closed late.
-- Pure: Progress calls it inside UpdateAsync with what is stored and what this server holds.
--
-- What is earned for ever is joined: logs heard, lessons learned, funnel steps and chapters reached on foot are
-- unions, bests the lower.
-- What belongs to one descent (checkpoint, what is lit, the descent's clock and counts) follows `run`, the number
-- of the descent: a new descent begun from the gate wins over an older save of the last one, however deep that was;
-- within one descent the checkpoint is the deeper and the counts the larger. A save whose run is nil is a session
-- that could not read the stored save, so its descent is taken as the stored one's.
-- How the player runs and holds the hook (`controls`, Movement/Controls) belongs to no descent: the one changed
-- last is kept; a save without it is the game's default and stores nothing.
local Controls = require(script.Parent.Parent:WaitForChild("Movement"):WaitForChild("Controls"))

local Saves = {}

local function list(value: any, kind: string): { any }
	local out = {}
	if type(value) ~= "table" then
		return out
	end
	for _, item in value do
		if type(item) == kind and not table.find(out, item) then
			table.insert(out, item)
		end
	end
	return out
end

local function union(a: { any }, b: { any }): { any }
	local out = table.clone(a)
	for _, item in b do
		if not table.find(out, item) then
			table.insert(out, item)
		end
	end
	return out
end

local function count(value: any): number
	return if type(value) == "number" and value == value and value >= 0 and value < 1e7 then value else 0
end

local function positive(value: any): number?
	return if type(value) == "number" and value == value and value > 0 and value < 1e7 then value else nil
end

local function lower(a: number?, b: number?): number?
	if a and b then
		return math.min(a, b)
	end
	return a or b
end

local function descentOf(value: any)
	local d = if type(value) == "table" then value else {}
	local pads = {}
	if type(d.pads) == "table" then
		for key, seconds in d.pads do
			if type(key) == "string" and type(seconds) == "number" and seconds >= 0 then
				pads[key] = seconds
			end
		end
	end
	local carriedInto = if type(d.carriedInto) == "number" then d.carriedInto else nil
	return {
		elapsed = count(d.elapsed), pads = pads, falls = count(d.falls), chain = count(d.chain),
		carried = if d.carried == true or carriedInto then true else nil, carriedInto = carriedInto,
		broken = if d.broken == true then true else nil, last = if type(d.last) == "number" then d.last else nil,
	}
end

local function bestsOf(value: any)
	local b = if type(value) == "table" then value else {}
	local halls = {}
	if type(b.halls) == "table" then
		for key, seconds in b.halls do
			if type(key) == "string" and positive(seconds) then
				halls[key] = seconds
			end
		end
	end
	return { halls = halls, descent = positive(b.descent) }
end

-- Any value as a save: what is missing or odd is empty, never an error.
function Saves.clean(value: any)
	local v = if type(value) == "table" then value else {}
	local checkpoint = tonumber(v.checkpoint)
	return {
		run = if type(v.run) == "number" and v.run >= 0 and v.run % 1 == 0 then v.run else nil,
		checkpoint = if checkpoint and checkpoint >= 0 and checkpoint % 1 == 0 then checkpoint else 0,
		heard = list(v.heard, "number"), tasks = list(v.tasks, "string"), learned = list(v.learned, "string"),
		funnel = list(v.funnel, "number"), walked = list(v.walked, "number"),
		descent = descentOf(v.descent), bests = bestsOf(v.bests), controls = Controls.clean(v.controls),
	}
end

-- stored: what the data store holds (may be nil); mine: what this server holds. Returns the save to write.
function Saves.merge(stored: any, mine: any)
	local a, b = Saves.clean(stored), Saves.clean(mine)
	local runA = a.run or 0
	local runB = b.run or runA -- not read: the same descent as the stored one
	local merged = {
		run = math.max(runA, runB),
		heard = union(a.heard, b.heard), learned = union(a.learned, b.learned), funnel = union(a.funnel, b.funnel),
		walked = union(a.walked, b.walked), -- chapters reached on foot, for their badges
		bests = { halls = table.clone(a.bests.halls), descent = lower(a.bests.descent, b.bests.descent) },
		controls = Controls.newer(a.controls, b.controls),
	}
	for key, seconds in b.bests.halls do
		merged.bests.halls[key] = lower(merged.bests.halls[key], seconds)
	end
	if runA ~= runB then
		local newer = if runA > runB then a else b
		merged.checkpoint, merged.tasks, merged.descent = newer.checkpoint, newer.tasks, newer.descent
		return merged
	end
	merged.checkpoint = math.max(a.checkpoint, b.checkpoint)
	merged.tasks = union(a.tasks, b.tasks)
	local da, db = a.descent, b.descent
	local pads = table.clone(da.pads)
	for key, seconds in db.pads do
		pads[key] = if pads[key] then math.min(pads[key], seconds) else seconds
	end
	merged.descent = {
		elapsed = math.max(da.elapsed, db.elapsed), pads = pads, falls = math.max(da.falls, db.falls),
		chain = math.max(da.chain, db.chain), carried = if da.carried or db.carried then true else nil,
		carriedInto = da.carriedInto or db.carriedInto, broken = if da.broken or db.broken then true else nil,
		last = if da.last or db.last then math.max(da.last or 0, db.last or 0) else nil,
	}
	return merged
end

return Saves
