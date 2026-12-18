-- The big structure: one gorge around the whole descent, so far away that its ends are lost in the haze.
-- Halls stand in it without walls or floors of their own.
--
-- Measured 2026-12-18 in Edit mode with each chapter's mood: a MegaSlab wall, and one half as far again behind it.
--   I    still seen at 3000, a ghost at 4500, gone at 6500
--   II   a ghost at 2000, gone at 3000
--   III  a ghost at 2000, gone by 2500
--   IV   the thickest air; gone by 2000
-- A wall 900 away shows in every chapter, faintly in II to IV.
local Chapters = require(game:GetService("ReplicatedStorage").World.Chapters)
local Kit = require(script.Parent.Kit)

local Void = {}

local REACH = { 6500, 3000, 2500, 2000 }
Void.WIDE = 900 -- from the middle of the gorge to either wall
Void.MAX = 2000 -- no part may be longer; the engine's limit is 2048
Void.LID = -60 -- nothing of the gorge comes higher: above this is the roof and its sky
Void.NEAR = 300 -- a hall builds its own structure this far past its route; the rest is a far end

-- How far a thing has to be, in that chapter's air, before it cannot be told from the haze.
function Void.reach(chapter: number): number
	return REACH[math.clamp(chapter, 1, #REACH)]
end

-- How many equal pieces no longer than max a length takes, and how long each is.
function Void.chunks(length: number, max: number): (number, number)
	local count = math.max(math.ceil(length / max), 1)
	return count, length / count
end

-- One box, cut into equal pieces wherever it is too long for a part. Dressing unless solid.
function Void.slab(kit, name: string, surface: string, centre: Vector3, size: Vector3, solid: boolean?): { Part }
	local nx, sx = Void.chunks(size.X, Void.MAX)
	local ny, sy = Void.chunks(size.Y, Void.MAX)
	local nz, sz = Void.chunks(size.Z, Void.MAX)
	local thin = math.min(size.X, size.Y, size.Z)
	local parts = {}
	for i = 1, nx do
		for j = 1, ny do
			for k = 1, nz do
				local at = centre + Vector3.new((i - (nx + 1) / 2) * sx, (j - (ny + 1) / 2) * sy, (k - (nz + 1) / 2) * sz)
				-- equal neighbours would flicker where they meet
				local less = if (i + j + k) % 2 == 0 then 0.2 else 0
				local piece = Vector3.new(if sx == thin then sx - less else sx, if sy == thin then sy - less else sy, if sz == thin then sz - less else sz)
				local part = if solid then kit:part(name, surface, at, piece) else kit:trim(name, surface, at, piece)
				table.insert(parts, part)
			end
		end
	end
	return parts
end

-- A wall thin in the kit's Z, with a rectangular opening hole = { x0, x1, y0, y1 } in the kit's space.
function Void.holed(kit, name: string, surface: string, centre: Vector3, size: Vector3, hole: { number }): { Part }
	local left, right = centre.X - size.X / 2, centre.X + size.X / 2
	local low, high = centre.Y - size.Y / 2, centre.Y + size.Y / 2
	local parts = {}
	local function piece(x0: number, x1: number, y0: number, y1: number)
		if x1 - x0 > 0.1 and y1 - y0 > 0.1 then
			for _, part in Void.slab(kit, name, surface, Vector3.new((x0 + x1) / 2, (y0 + y1) / 2, centre.Z), Vector3.new(x1 - x0, y1 - y0, size.Z), true) do
				table.insert(parts, part)
			end
		end
	end
	piece(left, hole[1], low, high)
	piece(hole[2], right, low, high)
	piece(hole[1], hole[2], hole[4], high)
	piece(hole[1], hole[2], low, hole[3])
	return parts
end

-- The highest a structure may rise above a height in that chapter's air.
function Void.top(y: number, chapter: number): number
	return math.min(y + Void.reach(chapter), Void.LID)
end

-- Loading stops about a thousand studs from the player, well short of the haze. What has to be seen from further
-- goes in models that are always loaded: the gorge, the giants, and this one for the far ends of the halls.
function Void.far(layer: Instance): Model
	local model = layer:FindFirstChild("FarEnds")
	if not model then
		model = Instance.new("Model")
		model.Name = "FarEnds"
		model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		model.Parent = layer
	end
	return model
end

function Void.keeps(model: Instance): boolean
	return model.Name == "FarEnds" or model.Name == "Gorge" or model.Name:match("^Giants") ~= nil
end

local function into(list: { Part }, parts: { Part })
	for _, part in parts do
		table.insert(list, part)
	end
end

-- Clothes a warren as a pier that stands in the gorge: walls round it, a mass above, a stem down into the haze.
-- centre and size are the box Warren.luau notes on the layer; door and out are its two doorways.
function Void.pier(layer: Instance, centre: Vector3, size: Vector3, door: Vector3, out: Vector3, chapter: number)
	local kit = Kit.new(Void.far(layer), CFrame.identity)
	local low, high = centre.Y - size.Y / 2 - 6, centre.Y + size.Y / 2
	local half = size.X / 2 + 10
	local z0, z1 = door.Z + 4, out.Z - 4
	local middle, long = (z0 + z1) / 2, z1 - z0
	for _, side in { -1, 1 } do
		Void.slab(kit, "PierSide", "Mega", Vector3.new(centre.X + side * (half + 10), (low + high + 300) / 2, middle), Vector3.new(20, high + 300 - low, long), true)
	end
	Void.slab(kit, "PierMass", "Mega", Vector3.new(centre.X, high + 150, middle), Vector3.new(half * 2, 300, long - 0.4), true)
	local deep = Void.reach(chapter)
	Void.slab(kit, "PierStem", "Mega", Vector3.new(centre.X, low - deep / 2, middle), Vector3.new(half * 2, deep, long - 0.4), true)
	-- The faces the doorways are in
	for _, face in { { at = door, z = door.Z + 2 }, { at = out, z = out.Z - 2 } } do
		Void.holed(kit, "PierFace", "Mega", Vector3.new(centre.X, (low + high + 300) / 2, face.z), Vector3.new(half * 2 + 40, high + 300 - low, 4),
			{ face.at.X - 17.5, face.at.X + 17.5, face.at.Y - 6.2, face.at.Y + 34 })
	end
	-- The face the hall sees, which a player looking back from the route sees too: a framed and lit doorway, ribs
	-- and cornices, so it reads as the end of a building and not as a flat wall
	local color = Chapters[chapter].colors.accent
	local front = out.Z
	for _, side in { -1, 1 } do
		kit:part("DoorJamb", "Rust", Vector3.new(out.X + side * 19.5, out.Y + 14, front + 1), Vector3.new(3, 40.4, 2))
		for j = 1, 3 do
			local x = out.X + side * (24 + j * 24)
			if math.abs(x - centre.X) < half + 14 then
				kit:trim("Pilaster", "Panel", Vector3.new(x, out.Y + 70, front + 1.5), Vector3.new(6, 280, 3))
				if j == 1 then
					kit:glow(Vector3.new(x, out.Y + 22, front + 3.2), Vector3.new(1.6, 3, 0.5), nil, color)
				end
			end
		end
	end
	kit:part("Lintel", "Rust", Vector3.new(out.X, out.Y + 36, front + 1.5), Vector3.new(46, 4, 3))
	kit:glow(Vector3.new(out.X, out.Y + 33.7, front + 2.4), Vector3.new(30, 0.5, 0.6), 44, color)
	for _, up in { 72, 150 } do
		kit:trim("Cornice", "Rust", Vector3.new(centre.X, out.Y + up, front + 2), Vector3.new(half * 2 + 38, 4, 4))
	end
end

-- The gorge itself: two walls, and caps so far above and below that the haze has them. spans are stretches of it
-- along Z, each { z0, z1, top, bottom, low }; mouth is the doorway the shaft's tunnel comes out of.
function Void.gorge(layer: Instance, spans, x: number, mouth: Vector3)
	local model = Instance.new("Model")
	model.Name = "Gorge"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local kit = Kit.new(model, CFrame.identity)
	local across = Void.WIDE * 2
	local air = {}
	local function haze(parts: { Part }, y: number)
		for _, part in parts do
			part.Material = Enum.Material.SmoothPlastic
			part.MaterialVariant = ""
			part.Color = Chapters.moodAt(y).AirColor
			table.insert(air, part)
		end
	end
	for index, span in spans do
		local middle, long = (span.z0 + span.z1) / 2, span.z1 - span.z0
		local y, tall = (span.top + span.bottom) / 2, span.top - span.bottom
		for _, side in { -1, 1 } do
			Void.slab(kit, "GorgeWall", "Mega", Vector3.new(x + side * (Void.WIDE + 20), y, middle), Vector3.new(40, tall + 80, long - index % 2 * 0.2))
		end
		haze(Void.slab(kit, "GorgeCap", "Mega", Vector3.new(x, span.top + 20, middle), Vector3.new(across, 40, long)), span.low)
		haze(Void.slab(kit, "GorgeCap", "Mega", Vector3.new(x, span.bottom - 20, middle), Vector3.new(across, 40, long)), span.low)
		local following = spans[index + 1]
		if following then
			-- Where the gorge steps down, a riser closes the gap between one stretch's cap and the next
			for _, edge in { { span.top, following.top }, { span.bottom, following.bottom } } do
				local a, b = math.min(edge[1], edge[2]), math.max(edge[1], edge[2])
				if b - a > 1 then
					haze(Void.slab(kit, "GorgeRiser", "Mega", Vector3.new(x, (a + b) / 2, span.z1), Vector3.new(across, b - a + 80, 30)), span.low)
				end
			end
		end
	end
	-- The ends reach into the side walls, so no line of sky shows where they meet
	local first, last = spans[1], spans[#spans]
	across += 40
	Void.holed(kit, "GorgeEnd", "Mega", Vector3.new(x, (first.top + first.bottom) / 2, first.z0 + 4), Vector3.new(across, first.top - first.bottom, 8),
		{ mouth.X - 19, mouth.X + 19, mouth.Y - 9, mouth.Y + 48 })
	Void.slab(kit, "GorgeEnd", "Mega", Vector3.new(x, (last.top + last.bottom) / 2, last.z1 + 20), Vector3.new(across, last.top - last.bottom, 40))
	-- Nothing reaches these, but a look in any direction has to end on one
	for _, part in model:GetChildren() do
		part.CanQuery = true
		part.CanCollide = false
		part.CastShadow = false
	end
	model.Parent = layer
end

-- Shapes in the middle distance, so the size of the place can be read: columns, viaducts, and blocks of windows on
-- the walls. Nothing is placed within 180 studs of anything a hall built, in any direction. spans are that chapter's stretches.
function Void.giants(layer: Instance, chapter: number, spans, x: number, seed: number)
	local model = Instance.new("Model")
	model.Name = "Giants" .. chapter
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local colors = Chapters[chapter].colors
	local kit = Kit.new(model, CFrame.identity, colors)
	local random = Random.new(seed)
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = { layer:FindFirstChild("Gorge") }
	local placed = {} -- { centre, size } of giants so far; they cannot be found by a query
	local function clear(centre: Vector3, size: Vector3): boolean
		if #workspace:GetPartBoundsInBox(CFrame.new(centre), size + Vector3.new(360, 360, 360), overlap) > 0 then
			return false
		end
		for _, other in placed do
			local gap = (centre - other[1]):Abs() - (size + other[2]) / 2
			if gap.X < 30 and gap.Y < 30 and gap.Z < 30 then
				return false
			end
		end
		return true
	end
	local function place(count: number, shape: (any) -> (Vector3, Vector3, string), dress: ((Vector3, Vector3) -> ())?)
		for _ = 1, count do
			for _ = 1, 10 do
				local span = spans[random:NextInteger(1, #spans)]
				local centre, size, name = shape(span)
				if clear(centre, size) then
					table.insert(placed, { centre, size })
					Void.slab(kit, name, if random:NextNumber() < 0.5 then "Mega" else "Panel", centre, size)
					if dress then
						dress(centre, size)
					end
					break
				end
			end
		end
		task.wait()
	end
	local reach = Void.WIDE - 160
	-- Columns the whole height of the gorge
	place(9, function(span)
		local thick = random:NextNumber(80, 180)
		return Vector3.new(x + random:NextNumber(-reach, reach), (span.top + span.bottom) / 2, random:NextNumber(span.z0, span.z1)),
			Vector3.new(thick, span.top - span.bottom - 2, thick * random:NextNumber(0.7, 1.4)), "GiantColumn"
	end)
	-- Viaducts: some from wall to wall where nothing is in the way, most along the gorge
	place(4, function(span)
		local thick = random:NextNumber(40, 70)
		return Vector3.new(x, random:NextNumber(span.low - 500, span.high + 400), random:NextNumber(span.z0, span.z1)),
			Vector3.new(Void.WIDE * 2 - 2, thick, thick * 1.3), "GiantBridge"
	end)
	place(7, function(span)
		local thick = random:NextNumber(40, 70)
		local side = if random:NextNumber() < 0.5 then -1 else 1
		return Vector3.new(x + side * random:NextNumber(420, reach), random:NextNumber(span.low - 500, math.min(span.high + 400, span.top - 100)), (span.z0 + span.z1) / 2),
			Vector3.new(thick * 1.3, thick, random:NextNumber(600, 1500)), "GiantViaduct"
	end)
	-- Blocks standing out of the walls, with rows of windows somebody left lit
	place(8, function(span)
		local side = if random:NextNumber() < 0.5 then -1 else 1
		local tall = random:NextNumber(300, 900)
		return Vector3.new(x + side * (Void.WIDE - 16), random:NextNumber(span.low - 400, math.min(span.high + 400, span.top - tall)), random:NextNumber(span.z0, span.z1)),
			Vector3.new(30, tall, random:NextNumber(200, 500)), "GiantBlock"
	end, function(centre: Vector3, size: Vector3)
		local inward = if centre.X > x then -1 else 1
		for row = 1, 5 do
			if random:NextNumber() < 0.75 then
				local at = centre + Vector3.new(inward * (size.X / 2 + 0.4), (row - 3) * size.Y / 6, random:NextNumber(-0.2, 0.2) * size.Z)
				kit:glow(at, Vector3.new(0.6, 5, size.Z * random:NextNumber(0.2, 0.5)), nil, if row % 2 == 0 then colors.main else colors.accent)
			end
		end
	end)
	model.Parent = layer
end

return Void
