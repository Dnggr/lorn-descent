-- The tight spaces between halls: corridors, crawlways, stairs and gaps between pipes, folded back and forth so
-- they are long to walk but small to load. Rooms ("nodes") are joined by tubes, always heading down and away.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Chapters = require(ReplicatedStorage.World.Chapters)
local Detail = require(script.Parent.Detail)
local Kit = require(script.Parent.Kit)
local Mover = require(script.Parent.Mover)
local Quest = require(script.Parent.Quest)

local V = Vector3.new
local THICK = 2
local REACH = 50 -- lanes run from -REACH to REACH
local PITCH = 30 -- from one lane to the next
local LOBBY = V(15, 32, 13) -- half width, height, half depth; fills a hall's doorway
local JOINT = 5 -- half size of the small nodes at the turns

-- width and height of each kind of tube. A standing player needs 5.4 of height and 2.6 of width.
local TUBES = {
	hall = { w = 8, h = 9.5, surface = "Panel" },
	crawl = { w = 5, h = 3.5, surface = "Rust" },
	stairs = { w = 7, h = 10, surface = "Siding" },
	squeeze = { w = 3.2, h = 9, surface = "Rust" },
	drop = { w = 7, h = 8.5, surface = "Panel" },
}
local KINDS = { "hall", "crawl", "stairs", "squeeze", "drop", "crawl", "stairs" }
local DROP = 8
local ROOMS = { "machine", "seats", "facing", "store" }

-- A room with a floor at centre. openings: { dir, w, h, base } cut a hole; w = math.huge leaves the side open.
local function node(kit, centre: Vector3, hx: number, hz: number, height: number, surface: string, openings, floorDepth: number?)
	local deep = floorDepth or THICK
	kit:part("WarrenFloor", "Floor", centre - V(0, deep / 2, 0), V(hx * 2 + THICK * 2, deep, hz * 2))
	kit:part("WarrenRoof", surface, centre + V(0, height + THICK / 2, 0), V(hx * 2 + THICK * 2, THICK, hz * 2))
	for _, dir in { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis } do
		local alongX = dir.X ~= 0
		local span = if alongX then hz * 2 else hx * 2 + THICK * 2
		local plane = centre + dir * ((if alongX then hx else hz) + THICK / 2)
		local across = if alongX then Vector3.zAxis else Vector3.xAxis
		local function panel(from: number, to: number, low: number, high: number)
			if to - from > 0.05 and high - low > 0.05 then
				kit:part("WarrenWall", surface, plane + across * (from + to) / 2 + V(0, (low + high) / 2, 0),
					if alongX then V(THICK, high - low, to - from) else V(to - from, high - low, THICK))
			end
		end
		local hole = nil
		for _, opening in openings do
			if opening.dir == dir then
				hole = opening
			end
		end
		-- The walls at the two z ends also close off the floor and roof edges
		local low, high = if alongX then 0 else -deep, if alongX then height else height + THICK
		if not hole then
			panel(-span / 2, span / 2, low, high)
		elseif hole.w ~= math.huge then
			local base = hole.base or 0
			panel(-span / 2, -hole.w / 2, low, high)
			panel(hole.w / 2, span / 2, low, high)
			panel(-hole.w / 2, hole.w / 2, base + hole.h, high)
			panel(-hole.w / 2, hole.w / 2, low, base - (if base > 0 then THICK else 0))
			if alongX or base > 0 or hole.w < span then -- a sill to step over, level with the tube's floor
				kit:part("WarrenSill", "Floor", plane + V(0, base - THICK / 2, 0), if alongX then V(THICK, THICK, hole.w) else V(hole.w, THICK - 0.1, THICK))
			end
		end
	end
end

-- A tube from one floor point to another, open at both ends.
local function tube(kit, from: Vector3, to: Vector3, kind: string)
	local spec = TUBES[kind]
	local flat = V(to.X - from.X, 0, to.Z - from.Z)
	local length = flat.Magnitude
	local turn = CFrame.lookAlong(Vector3.zero, flat.Unit)
	local middle = (from + to) / 2
	local slope = CFrame.lookAt(middle, to)
	local long = (to - from).Magnitude + (if from.Y ~= to.Y then 1 else 0)
	local floor = slope * CFrame.new(0, -THICK / 2, 0)
	kit:part("TubeFloor", if kind == "crawl" then "Deck" else "Floor", floor.Position, V(spec.w, THICK, long), floor.Rotation)
	local roof = slope * CFrame.new(0, spec.h * slope.UpVector.Y + THICK / 2, 0)
	kit:part("TubeRoof", spec.surface, roof.Position, V(spec.w, THICK, long), roof.Rotation)
	local tall = math.abs(from.Y - to.Y) + spec.h + THICK * 2
	for _, side in { -1, 1 } do
		local wall = CFrame.new(middle + V(0, spec.h / 2, 0)) * turn * CFrame.new(side * (spec.w + THICK) / 2, 0, 0)
		kit:part("TubeWall", spec.surface, wall.Position, V(THICK, tall, length), wall.Rotation)
	end
	return slope, length
end

-- A lamp; a tired one is tagged so DreadClient can make it stutter.
local function lamp(kit, position: Vector3, size: Vector3, range: number?, tired: boolean)
	local part = kit:glow(position, size, range, kit.colors.main)
	if tired then
		CollectionService:AddTag(part, "Flicker")
	end
	return part
end

local function dressTube(kit, from: Vector3, to: Vector3, kind: string, random: Random)
	local spec = TUBES[kind]
	local along = CFrame.lookAt((from + to) / 2, to)
	local length = (to - from).Magnitude
	local function put(name: string, surface: string, offset: Vector3, size: Vector3)
		local at = along * CFrame.new(offset)
		return kit:trim(name, surface, at.Position, size, at.Rotation)
	end
	local side = if random:NextNumber() < 0.5 then -1 else 1
	if kind == "crawl" then
		for i = 0, math.floor(length / 6) do
			put("CrawlRib", "Dark", V(0, spec.h - 0.15, -length / 2 + i * 6), V(spec.w, 0.5, 0.8))
		end
		put("CrawlPipe", "Rust", V(side * (spec.w / 2 - 0.3), 0.5, 0), V(0.6, 0.6, length))
		local glow = along * V(0, spec.h - 0.3, 0)
		lamp(kit, glow, V(0.8, 0.2, 0.8), 16, true)
		return
	elseif kind == "squeeze" then
		for i = 0, math.floor(length / 4) do
			for _, s in { -1, 1 } do
				local at = along * V(s * (spec.w / 2), spec.h / 2, -length / 2 + i * 4 + (s + 1) * 0.7)
				Detail.Round(kit, "SqueezePipe", if i % 3 == 0 then "Panel" else "Rust", at, spec.h, 0.7 + i % 3 * 0.25, Detail.Upright)
			end
		end
		lamp(kit, along * V(0, spec.h - 0.4, 0), V(0.5, 0.3, 3), 22, true)
		return
	elseif kind == "stairs" then
		local drop = math.abs(from.Y - to.Y)
		local steps = math.max(math.floor(drop / 0.9), 1)
		for i = 1, steps do
			local at = from:Lerp(to, (i - 0.5) / steps)
			local turn = CFrame.lookAlong(Vector3.zero, V(to.X - from.X, 0, to.Z - from.Z).Unit)
			kit:trim("WarrenStep", "Deck", at + V(0, 0.1, 0), V(spec.w, 0.4, length / steps * 0.82), turn)
		end
	else
		for i, up in { 1.6, 2.9, 7.9 } do
			put("WarrenPipe", if i == 2 then "Panel" else "Rust", V(side * (spec.w / 2 - 0.5), up, 0), V(0.5 + i * 0.22, 0.5 + i * 0.22, length))
		end
		for i = 1, 2 do
			local z = random:NextNumber(-0.4, 0.4) * length
			put("WarrenBox", "Rust", V(-side * (spec.w / 2 - 0.35), random:NextNumber(3, 6), z), V(0.7, 2.4, 1.8 + i * 0.4))
		end
	end
	local count = math.max(math.floor(length / 17), 1)
	for i = 1, count do
		local at = along * V(0, spec.h * along.UpVector.Y - 0.25, (i - 0.5) / count * length - length / 2)
		lamp(kit, at, V(0.7, 0.3, 0.7) + V(along.LookVector.X, 0, along.LookVector.Z):Abs() * 2.6, 24, random:NextNumber() < 0.45)
	end
end

-- Rooms somebody used, once.
local function dressRoom(kit, centre: Vector3, hx: number, hz: number, height: number, kind: string, random: Random)
	local colors = kit.colors
	lamp(kit, centre + V(0, height - 3, 0), V(2.2, 0.5, 2.2), 34, random:NextNumber() < 0.4)
	kit:trim("RoomCord", "Dark", centre + V(0, height - 1.4, 0), V(0.2, 2.8, 0.2))
	if kind == "machine" then -- a fan turning in front of a light, sweeping shadows over the floor
		local wall = Kit.new(kit.parent, CFrame.new(centre + V(0, 0, hz)) * CFrame.Angles(0, math.pi, 0), colors)
		Detail.Round(wall, "RoomFanRing", "Rust", V(0, height * 0.52, 0.5), 1, height * 0.86, Detail.Outward)
		Detail.Round(wall, "RoomFanDark", "Dark", V(0, height * 0.52, 0.8), 0.8, height * 0.76, Detail.Outward)
		wall:glow(V(0, height * 0.52, 1.5), V(height * 0.3, height * 0.3, 0.2), 30, colors.accent)
		Mover.fan(wall, V(0, height * 0.52, 2.6), height * 0.74, 4, 0.8)
	elseif kind == "seats" then -- rows of chairs, all turned to the same blank wall
		for row = 0, 1 do
			for seat = -2, 2 do
				if random:NextNumber() < 0.86 then
					local at = centre + V(seat * 3.4, 0, -hz + 3.6 + row * 3.4)
					kit:trim("Seat", "Rust", at + V(0, 1.5, 0), V(1.8, 0.3, 1.8))
					kit:trim("SeatBack", "Rust", at + V(0, 2.7, 0.8), V(1.8, 2.2, 0.25))
					kit:trim("SeatLeg", "Dark", at + V(0, 0.7, 0), V(1.3, 1.4, 1.3))
				end
			end
		end
		kit:glow(centre + V(0, height * 0.5, -hz + 0.2), V(7, 4.5, 0.2), 18, colors.accent)
	elseif kind == "facing" then -- people who stand with their faces to the wall
		for i = -1, 1 do
			Quest.remnant(kit.parent, CFrame.new(centre + V(i * 5, 0, hz - 2.4)) * CFrame.Angles(0, math.pi + i * 0.1, 0), "", colors.accent, 0.95)
		end
	else
		for _ = 1, 7 do
			local size = random:NextNumber(1.6, 4)
			local edge = if random:NextNumber() < 0.5 then -1 else 1
			kit:trim("Crate", if random:NextNumber() < 0.5 then "Siding" else "Rust",
				centre + V(random:NextNumber(-hx + 3, hx - 3), size / 2, edge * (hz - size / 2 - 0.4)), V(size, size, size), CFrame.Angles(0, random:NextNumber(-0.3, 0.3), 0))
		end
		kit:door(centre.X, centre.Y, centre.Z - hz + 0.3)
	end
	for _ = 1, 2 do
		local x = random:NextNumber(-hx + 2, hx - 2)
		kit:sag(centre + V(x, height - 0.4, -hz + 0.5), centre + V(x + random:NextNumber(-5, 5), height - 0.4, hz - 0.5), random:NextNumber(1.5, 4), 0.4)
	end
end

-- door is where the slide from the hall above arrives. Returns the doorway of the hall below.
return function(layer: Instance, context, door: Vector3, chapterIndex: number, seed: number, lanes: number): Vector3
	local chapter = Chapters[chapterIndex]
	local random = Random.new(seed)
	local folder = Instance.new("Folder")
	folder.Name = "Warren" .. seed
	folder.Parent = layer

	local kit
	local section = 0
	local function newSection()
		section += 1
		local model = Instance.new("Model")
		model.Name = "WarrenSection" .. section
		model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		model.Parent = folder
		kit = Kit.new(model, CFrame.identity, chapter.colors)
	end
	newSection()

	-- The way through, as nodes: where, how big, and what kind of tube leads on from each
	local origin = V(door.X, door.Y - 0.1, door.Z)
	local stops = { { x = 0, z = LOBBY.Z, lobby = true } }
	local z = LOBBY.Z * 2 + THICK + 20
	table.insert(stops, { x = 0, z = z })
	local side = if random:NextNumber() < 0.5 then -1 else 1
	for lane = 1, lanes do
		if lane > 1 then
			table.insert(stops, { x = 0, z = z, room = ROOMS[(seed + lane) % #ROOMS + 1] })
		end
		if lane < lanes then
			table.insert(stops, { x = side * REACH, z = z })
			z += PITCH
			table.insert(stops, { x = side * REACH, z = z })
			side = -side
		end
	end
	local last = stops[#stops]
	last.room = nil
	table.insert(stops, { x = 0, z = last.z + JOINT + THICK * 2 + 20 + LOBBY.Z, lobby = true })

	-- For tools/bot.luau
	local record = { place = "WARREN " .. seed, kind = "warren", anchors = {}, len = LOBBY.Z * 2, points = {}, crawls = {} }
	local y, previous = 0, nil
	local entry = nil -- how the last tube arrives at this stop
	for index, stop in stops do
		local following = stops[index + 1]
		local hx = if stop.lobby then LOBBY.X elseif stop.room then 12 else JOINT
		local hz = if stop.lobby then LOBBY.Z elseif stop.room then 11 else JOINT
		local height = if stop.lobby then LOBBY.Y elseif stop.room then 15 else 11
		local openings = {}
		if entry then
			if entry.kind == "drop" and not stop.lobby then
				y -= DROP
				height += DROP
				entry.opening.base = DROP
			end
			table.insert(openings, entry.opening)
		end
		local centre = origin + V(stop.x, y, stop.z)
		context.addNode(centre + V(0, 4, 0), 13)
		table.insert(record.points, context.list(centre))
		if stop.lobby then
			table.insert(openings, { dir = if index == 1 then -Vector3.zAxis else Vector3.zAxis, w = math.huge })
		end
		local kind, dir
		if following then
			dir = V(following.x - stop.x, 0, following.z - stop.z).Unit
			repeat
				kind = KINDS[random:NextInteger(1, #KINDS)]
			until kind ~= previous and not (stop.lobby and kind ~= "hall") and not (following.lobby and kind ~= "hall" and previous ~= "hall")
				or stop.lobby and kind == "hall"
			previous = kind
			table.insert(record.crawls, kind == "crawl")
			table.insert(openings, { dir = dir, w = TUBES[kind].w, h = TUBES[kind].h })
		end
		node(kit, centre, hx, hz, height, "Panel", openings, if stop.lobby then 5.8 else nil)
		if stop.room then
			dressRoom(kit, centre, hx, hz, height, stop.room, random)
		elseif stop.lobby then
			for _, s in { -1, 1 } do
				kit:trim("LobbyRib", "Rust", centre + V(s * (hx - 0.6), height / 2, 0), V(1.2, height, 3))
				lamp(kit, centre + V(s * (hx - 1.3), 7, 4), V(0.3, 9, 0.6), if s == 1 then 34 else nil, false)
			end
			-- The light at the far side is the next thing to walk to
			lamp(kit, centre + V(0, 11.4, (if index == 1 then 1 else -1) * (hz - 0.2)), V(9, 0.4, 0.3), 26, index == 1)
		else
			lamp(kit, centre + V(0, height - 0.3, 0), V(1.6, 0.3, 1.6), 24, random:NextNumber() < 0.5)
		end

		if following then
			local fhx = if following.lobby then LOBBY.X elseif following.room then 12 else JOINT
			local fhz = if following.lobby then LOBBY.Z elseif following.room then 11 else JOINT
			local from = centre + dir * ((if dir.X ~= 0 then hx else hz) + THICK)
			local nextAt = origin + V(following.x, y, following.z)
			local to = nextAt - dir * ((if dir.X ~= 0 then fhx else fhz) + THICK)
			if kind == "stairs" then
				local fall = (to - from).Magnitude * 0.5
				to -= V(0, fall, 0)
				y -= fall
			end
			tube(kit, from, to, kind)
			dressTube(kit, from, to, kind, random)
			if kind == "crawl" then -- DreadClient explains crawling at the first one
				local mouth = kit:glow(from + V(0, TUBES.crawl.h + 0.7, 0) - dir * (THICK + 0.1), if dir.X ~= 0 then V(0.2, 0.4, 4) else V(4, 0.4, 0.2), nil, chapter.colors.accent)
				CollectionService:AddTag(mouth, "CrawlMouth")
			end
			entry = { kind = kind, opening = { dir = -dir, w = TUBES[kind].w, h = TUBES[kind].h } }
			-- Somebody at the far end of a long corridor, until the player gets close
			if kind == "hall" and not following.lobby and not following.room and random:NextNumber() < 0.75 then
				local watcher = Instance.new("Model")
				watcher.Name = "Watcher"
				watcher.Parent = kit.parent
				Quest.remnant(watcher, CFrame.lookAlong(nextAt, -dir), "", chapter.colors.accent, 1.05)
				watcher:SetAttribute("At", nextAt)
				CollectionService:AddTag(watcher, "Watcher")
			end
			if index % 4 == 0 then
				newSection()
			end
		end
	end

	-- Being inside one changes the light and the sound: DreadClient reads these boxes
	local out = origin + V(0, y + 0.1, stops[#stops].z + LOBBY.Z)
	layer:SetAttribute("Warren" .. seed, V(door.X, (door.Y + out.Y) / 2 + 12, (door.Z + out.Z) / 2))
	layer:SetAttribute("WarrenSize" .. seed, V(REACH * 2 + 40, door.Y - out.Y + 70, out.Z - door.Z - 8))
	record.start, record.from = context.list(door + V(0, 0, 6)), context.list(door)
	record.to, record.deck = context.list(out), context.list(out + V(0, 0, 10))
	table.insert(context.hops, record)
	return out
end
