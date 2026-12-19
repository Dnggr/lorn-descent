-- Builds the Mouth (Build/MouthWays): the top of chapter I as a dispatch works cut open, a proof of the new descent,
-- away from the main map at MouthWays.ORIGIN. Every piece is placed here by hand; Build/Works holds the kit.
-- Run in Edit mode: require(game.ServerStorage.Build.Proof)()  (Build/LayerOne runs it too.)
local CollectionService = game:GetService("CollectionService")

local Reach = require(game:GetService("ReplicatedStorage").Movement.Reach)
local Kit = require(script.Parent.Kit)
local W = require(script.Parent.MouthWays)
local Works = require(script.Parent.Works)
local MouthDeep = require(script.Parent.MouthDeep)
local MouthGrain = require(script.Parent.MouthGrain)
local MouthWorks = require(script.Parent.MouthWorks)

local V = Vector3.new
local S, H = W.stands, W.holds

-- Where the player arrives and where the four ways meet. Index 0: a place to come back to, not a step of the descent.
local START = V(0, 0, -24)
local LANDING = V(0, W.QUAY, 520)
local PUMPS = V(-90, W.PUMPS, 34) -- stage 2's meeting place, on the pump house floor
local RUN_RIGHT = { 296, 410 } -- the right wall, kept bare where the valve gallery's wall run goes

local function pad(works, name: string, at: Vector3)
	local part = works:part(name, "paint", CFrame.new(at + V(0, 0.08, 0)), V(12, 0.16, 12), false)
	part.Color = Color3.fromRGB(60, 60, 60) -- worn floor paint: in the Mouth's high exposure the kit's paint glared white
	part.CanTouch = true
	part.CanQuery = false
	CollectionService:AddTag(part, "Checkpoint")
	part:SetAttribute("Index", 0)
	return part
end

-- A painted bay number on a floor, in strokes of worn paint (a seven-segment hand, the way bay numbers are stencilled).
local SEGMENTS = { -- a top, b top right, c bottom right, d bottom, e bottom left, f top left, g middle
	["0"] = "abcdef", ["1"] = "bc", ["2"] = "abdeg", ["3"] = "abcdg", ["4"] = "bcfg", ["5"] = "acdfg",
	["6"] = "acdefg", ["7"] = "abc", ["8"] = "abcdefg", ["9"] = "abcdfg",
}
local function number(works, text: string, at: Vector3, size: number)
	local w, h, t = size * 0.55, size, size * 0.12
	for i = 1, #text do
		local x = at.X + (i - 1) * (w + size * 0.3)
		local segs = SEGMENTS[text:sub(i, i)] or ""
		local function stroke(cx, cz, sx, sz)
			works:part("BayNumber", "red", CFrame.new(x + cx, at.Y + 0.06, at.Z + cz), V(sx, 0.12, sz), false)
		end
		for k = 1, #segs do
			local s = segs:sub(k, k)
			if s == "a" then stroke(0, -h / 2, w, t)
			elseif s == "d" then stroke(0, h / 2, w, t)
			elseif s == "g" then stroke(0, 0, w, t)
			elseif s == "b" then stroke(w / 2, -h / 4, t, h / 2)
			elseif s == "c" then stroke(w / 2, h / 4, t, h / 2)
			elseif s == "e" then stroke(-w / 2, h / 4, t, h / 2)
			elseif s == "f" then stroke(-w / 2, -h / 4, t, h / 2) end
		end
	end
end

-- What the second pass must stay out of: the air over every place stood on, every flight of every edge, every hold.
-- Returns a function (cf, size, margin) that says whether a box, in the Mouth's space, comes within margin of it.
local CELL = 24
local function grid()
	local cells = {}
	local function add(p: Vector3)
		local key = V(p.X // CELL, p.Y // CELL, p.Z // CELL)
		local list = cells[key]
		if not list then
			list = {}
			cells[key] = list
		end
		table.insert(list, p)
	end
	local function test(cf: CFrame, size: Vector3, margin: number): boolean
		local half = size / 2 + Vector3.one * margin
		local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
		local reach = V(
			math.abs(r.X) * half.X + math.abs(u.X) * half.Y + math.abs(l.X) * half.Z,
			math.abs(r.Y) * half.X + math.abs(u.Y) * half.Y + math.abs(l.Y) * half.Z,
			math.abs(r.Z) * half.X + math.abs(u.Z) * half.Y + math.abs(l.Z) * half.Z)
		local lo, hi = (cf.Position - reach) // CELL, (cf.Position + reach) // CELL
		for x = lo.X, hi.X do
			for y = lo.Y, hi.Y do
				for z = lo.Z, hi.Z do
					local list = cells[V(x, y, z)]
					if list then
						for _, p in list do
							local at = cf:PointToObjectSpace(p)
							if math.abs(at.X) <= half.X and math.abs(at.Y) <= half.Y and math.abs(at.Z) <= half.Z then
								return true
							end
						end
					end
				end
			end
		end
		return false
	end
	return add, test
end

-- Returns keep (the air over places stood on, the flights, the holds) and paths (the flights and holds alone: what
-- a railing or a pile of stock on a floor must stay out of).
local function keeper()
	local add, keep = grid()
	local addPath, paths = grid()
	for name, stand in S do
		if name ~= "Apron" then
			local size = stand.size
			local nx, nz = math.ceil(size.X / 5), math.ceil(size.Z / 5)
			for i = 0, nx do
				for k = 0, nz do
					for _, h in { 2, 6, 10 } do
						add(stand.cf * V(size.X * (i / nx - 0.5), size.Y / 2 + h, size.Z * (k / nz - 0.5)))
					end
				end
			end
		end
	end
	for _, edge in W.edges do
		local _, _, facts = W.prove(edge, Reach)
		for _, p in (facts and facts.path) or {} do
			add(p)
			addPath(p)
		end
	end
	for _, hold in H do
		add(hold.at)
		addPath(hold.at)
	end
	return keep, paths
end

-- Where an edge comes down on its place (the aim, the point under its hold, or the nearest of it), and where it goes
-- off from (the nearest point of the place it leaves to that), both on the tops.
local function onTop(stand, p: Vector3, inset: number): Vector3
	local half = stand.size / 2
	local l = stand.cf:PointToObjectSpace(p)
	return stand.cf * V(math.clamp(l.X, -half.X + inset, half.X - inset), half.Y, math.clamp(l.Z, -half.Z + inset, half.Z - inset))
end
local function landing(edge): Vector3
	local to = S[edge.to]
	local toward = edge.aim or (edge.hold and H[edge.hold].at) or S[edge.from].cf.Position
	return onTop(to, toward, 1)
end
local function takeoff(edge): Vector3
	if edge.start and (S[edge.to].stage or 0) >= 3 then
		return edge.start -- (from a big floor, a rope in stage 3 or 4 is taken from a chosen place on its edge)
	end
	return onTop(S[edge.from], landing(edge), 1)
end

-- What must be seen: the first look down from the apron's edge (MouthCheck's) to the four first pieces, and from
-- the eye of someone at every place a way goes off from to the place it comes down on (a patch round where it comes
-- down, on a big place). A function (cf, size) that says whether a box would stand between an eye and its points.
local function sightLines()
	local looks = {}
	local function look(eye: Vector3, stand, around: Vector3?, margin: number, lift: number)
		local half = stand.size / 2
		local centre = if around then stand.cf:PointToObjectSpace(around) else Vector3.zero
		local reach = if around then V(math.min(half.X, 26), 0, math.min(half.Z, 20)) else half
		local points = {}
		local lo, hi = eye, eye
		for _, fx in { -0.8, -0.4, 0, 0.4, 0.8 } do
			for _, fz in { -0.8, -0.4, 0, 0.4, 0.8 } do
				local x = math.clamp(centre.X + fx * reach.X, -half.X * 0.9, half.X * 0.9)
				local z = math.clamp(centre.Z + fz * reach.Z, -half.Z * 0.9, half.Z * 0.9)
				local p = stand.cf * V(x, half.Y, z) + V(0, lift, 0) -- (over the top: a body there, not the paint on it)
				table.insert(points, p)
				lo, hi = lo:Min(p), hi:Max(p)
			end
		end
		table.insert(looks, { eye = eye, points = points, lo = lo, hi = hi, margin = margin })
	end
	for _, name in W.FIRST do
		look(W.EDGE_EYE, S[name], nil, 1, 0)
	end
	for _, edge in W.edges do
		if edge.from ~= "Apron" and edge.from ~= edge.to then
			local to = S[edge.to]
			local big = to.size.X > 40 or to.size.Z > 40
			look(takeoff(edge) + V(0, 5.5, 0), to, if big then landing(edge) else nil, 0.3, 1)
			-- walked off onto a fallen slab or a flight: what it leads down to must be seen from the top of it too
			if edge.kind == "run" and to.lean then
				for _, next in W.edges do
					if next.from == edge.to and next.to ~= edge.from then
						local beyond = S[next.to]
						local far = beyond.size.X > 40 or beyond.size.Z > 40
						look(takeoff(edge) + V(0, 5.5, 0), beyond, if far then landing(next) else nil, 0.3, 1)
					end
				end
			end
		end
	end
	return function(cf: CFrame, size: Vector3): boolean
		local half = size / 2 + Vector3.one
		local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
		local reach = V(
			math.abs(r.X) * half.X + math.abs(u.X) * half.Y + math.abs(l.X) * half.Z,
			math.abs(r.Y) * half.X + math.abs(u.Y) * half.Y + math.abs(l.Y) * half.Z,
			math.abs(r.Z) * half.X + math.abs(u.Z) * half.Y + math.abs(l.Z) * half.Z)
		local blo, bhi = cf.Position - reach, cf.Position + reach
		for _, view in looks do
			if bhi.X < view.lo.X or blo.X > view.hi.X or bhi.Y < view.lo.Y or blo.Y > view.hi.Y or bhi.Z < view.lo.Z or blo.Z > view.hi.Z then
				continue
			end
			local a = cf:PointToObjectSpace(view.eye)
			local half = size / 2 + Vector3.one * view.margin
			for _, p in view.points do
				local d = cf:PointToObjectSpace(p) - a
				local t0, t1 = 0, 1
				local through = true
				for _, axis in { "X", "Y", "Z" } do
					local o, dd, h = a[axis], d[axis], half[axis]
					if math.abs(dd) < 1e-6 then
						if math.abs(o) > h then
							through = false
							break
						end
					else
						local u0, u1 = (-h - o) / dd, (h - o) / dd
						if u0 > u1 then
							u0, u1 = u1, u0
						end
						t0, t1 = math.max(t0, u0), math.min(t1, u1)
						if t0 > t1 then
							through = false
							break
						end
					end
				end
				if through then
					return true
				end
			end
		end
		return false
	end
end

-- The building's own marks on a place a way goes off from: the worn steel nosing along the edge it is left by, and
-- the pale paint of a loading edge inside it, round where it is left. No arrows: an edge you would load from.
-- A band of red hazard paint from a to b (a box, long along axis), worn through in places: a few lengths of it with
-- the concrete showing between. Its own random stream, so nothing else moves for it.
local chips = Random.new(4471)
local function chipped(works, a: Vector3, b: Vector3, axis: string)
	local lo, hi = a:Min(b), a:Max(b)
	local from, to = lo[axis], hi[axis]
	local t = from
	while t < to - 0.5 do
		local len = math.min(chips:NextNumber(2.5, 7), to - t)
		local p0 = if axis == "X" then V(t, lo.Y, lo.Z) else V(lo.X, lo.Y, t)
		local p1 = if axis == "X" then V(t + len, hi.Y, hi.Z) else V(hi.X, hi.Y, t + len)
		works:block("LipPaint", "red", p0, p1, false).CastShadow = false
		t += len + chips:NextNumber(0.8, 3)
	end
end

local function lips(works)
	local done = {}
	for _, edge in W.edges do
		local from = S[edge.from]
		local ontoSlope = edge.kind == "run" and S[edge.to].lean
		if edge.from == "Apron" or from.lean or (edge.kind == "run" and not ontoSlope) or edge.kind == "slide" then
			continue
		end
		local p = takeoff(edge)
		local half = from.size / 2
		local l = from.cf:PointToObjectSpace(p)
		-- the side it is left by: the one the take-off point is nearest
		local dx, dz = half.X - math.abs(l.X), half.Z - math.abs(l.Z)
		local key = edge.from .. (if dx < dz then "x" .. math.sign(l.X) else "z" .. math.sign(l.Z))
		if done[key] then
			continue
		end
		done[key] = true
		local top = from.cf.Y + half.Y
		local c = from.cf.Position
		if dx < dz then
			local s = math.sign(l.X)
			local x = c.X + s * (half.X - 0.3)
			works:block("LipNosing", "worn", V(x - 0.32, top - 0.5, c.Z - half.Z), V(x + 0.32, top + 0.05, c.Z + half.Z), false).CastShadow = false
			local zc = if half.Z > 9 then math.clamp(p.Z, c.Z - half.Z + 9, c.Z + half.Z - 9) else c.Z
			local len = math.min(from.size.Z - 2, 24)
			chipped(works, V(x - s * 1.9, top, zc - len / 2), V(x - s * 0.9, top + 0.04, zc + len / 2), "Z")
		else
			local s = math.sign(l.Z)
			local z = c.Z + s * (half.Z - 0.3)
			works:block("LipNosing", "worn", V(c.X - half.X, top - 0.5, z - 0.32), V(c.X + half.X, top + 0.05, z + 0.32), false).CastShadow = false
			local xc = if half.X > 9 then math.clamp(p.X, c.X - half.X + 9, c.X + half.X - 9) else c.X
			local len = math.min(from.size.X - 2, 24)
			chipped(works, V(xc - len / 2, top, z - s * 1.9), V(xc + len / 2, top + 0.04, z - s * 0.9), "X")
		end
	end
end

-- Far down the well, from the pump hall's depth on down, the Lorn's own rooms are still lit: red slits in the faces of the walls
-- and the masses, found by rays (the works must be placed). Neon, which the haze does not take: from the apron they
-- are specks, from the pump house a scatter in the fog, from the drive floor plainly below. Its own random stream.
local function deepWindows(works): number
	local r = Random.new(9187)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { works.parent }
	local rays = {}
	for _, z in { 100, 200, 420, 520 } do
		table.insert(rays, { V(150, 0, z), -Vector3.xAxis })
		table.insert(rays, { V(-100, 0, z), Vector3.xAxis })
	end
	for _, x in { -120, 100, 180 } do
		table.insert(rays, { V(x, 0, 150), Vector3.zAxis })
		table.insert(rays, { V(x, 0, 400), -Vector3.zAxis })
	end
	local made = 0
	for y = -700, -1500, -50 do -- (from under the pump house's storey down)
		for _, ray in rays do
			if r:NextNumber() >= 0.35 then
				continue
			end
			local o = ray[1] + V(0, y + r:NextNumber(-12, 12), 0)
			local w, h = r:NextNumber(10, 52), r:NextNumber(7, 15) -- (large: at that distance a room is a slit)
			local hit = workspace:Raycast(W.ORIGIN + o, ray[2] * 320, params)
			local face = hit and hit.Instance:IsA("Part") and hit.Instance.Shape == Enum.PartType.Block and hit.Instance
			if face and math.abs(hit.Normal.Y) < 0.1 and face.Size.Y > 20 then
				local wide = if math.abs(hit.Normal.X) > 0.5 then face.Size.Z else face.Size.X
				w = math.min(w, wide - 4)
				if w >= 4 then
					local at = hit.Position - W.ORIGIN + hit.Normal * 0.06
					works:red(works:part("DeepWindow", "glass", CFrame.lookAlong(at, -hit.Normal), V(w, h, 0.12), false))
					made += 1
				end
			end
		end
	end
	return made
end

-- Railings on the open edges of the floors and landings: wherever no flight leaves or lands, no other place to stand
-- runs on, and no wall closes it. torn: the floors' broken edges (no rail on those).
local EDGES = { "x0", "x1", "z0", "z1" }
local function railings(works, paths, torn: { [string]: { string } })
	local made = 0
	-- (the quay and the pump house: only their open fronts; in stage 3, the sides not against a wall or a mass)
	local only = { Quay = { z0 = true }, Pumps = { z1 = true }, BusGallery = { x0 = true }, CableGallery = { x1 = true, z0 = true, z1 = true },
		SwitchGallery = { z0 = true, x1 = true }, VaultRoof = { x1 = true }, SwitchRoof = { z0 = true }, FeedEast = { x1 = true, z0 = true, z1 = true },
		FeedNorth = { z1 = true, x0 = true }, HallFloor = { x0 = true }, Drive = { z0 = true }, DriveE = { x1 = true, z0 = true }, DriveN = { z0 = true } }
	for _, name in { "F1", "F1b", "F2", "F2b", "F3", "F4", "V1", "G1", "ML", "ML2", "Quay",
		"Cable", "PipeBridge", "Bins", "Hopper", "StockBridge", "BridgeMid", "BridgeEnd", "LoadPlatform", "ValveFloor", "LiftB",
		"Valves", "Header", "Pumps", "BusGallery", "CableGallery", "SwitchGallery", "VaultRoof", "SwitchRoof", "StackA", "StackB",
		"BridgeBay", "BusBridgeE", "BusBridgeW1", "BusBridgeW2", "FeedEast", "FeedNorth", "HallFloor", "Drive", "DriveE", "DriveN" } do
		local stand = S[name]
		local c, half = stand.cf.Position, stand.size / 2
		local top = c.Y + half.Y
		local skip = {}
		for _, side in torn[name] or {} do
			skip[side] = true
		end
		for _, side in EDGES do
			if skip[side] or (only[name] and not only[name][side]) then
				continue
			end
			local a, b, out
			if side == "x0" or side == "x1" then
				local x = if side == "x0" then c.X - half.X + 0.4 else c.X + half.X - 0.4
				a, b, out = V(x, top, c.Z - half.Z + 0.4), V(x, top, c.Z + half.Z - 0.4), V(if side == "x0" then -1 else 1, 0, 0)
			else
				local z = if side == "z0" then c.Z - half.Z + 0.4 else c.Z + half.Z - 0.4
				a, b, out = V(c.X - half.X + 0.4, top, z), V(c.X + half.X - 0.4, top, z), V(0, 0, if side == "z0" then -1 else 1)
			end
			-- against a pit wall: nothing to fall from
			local edgeAt = a + out * 0.4
			if edgeAt.X <= W.PIT.x0 + 2 or edgeAt.X >= W.PIT.x1 - 2 or edgeAt.Z <= W.PIT.z0 + 2 or edgeAt.Z >= W.PIT.z1 - 2 then
				continue
			end
			local length = (b - a).Magnitude
			local n = math.max(1, math.floor(length / 4))
			local function clear(t0: number, t1: number): boolean
				local p, q = a:Lerp(b, t0), a:Lerp(b, t1)
				if ((p + q) / 2 - W.ONWARD).Magnitude < 9 then
					return false -- (the head of the stair on down)
				end
				local cf = CFrame.lookAt((p + q) / 2 + V(0, 1.8, 0), q + V(0, 1.8, 0))
				if paths(cf, V(0.6, 3.6, (q - p).Magnitude), 2.5) then
					return false
				end
				for other, box in S do
					if other ~= name then
						for _, at in { p, q, (p + q) / 2 } do
							local o = box.cf:PointToObjectSpace(at + V(0, 1, 0))
							local h = box.size / 2 + Vector3.one * 2
							if math.abs(o.X) <= h.X and math.abs(o.Y) <= h.Y + 2 and math.abs(o.Z) <= h.Z then
								return false
							end
						end
					end
				end
				return true
			end
			local from = nil
			for i = 0, n do
				local ok = i < n and clear(i / n, (i + 1) / n)
				if ok then
					from = from or i / n
				elseif from then
					if (i / n - from) * length >= 5 then
						local p, q = a:Lerp(b, from), a:Lerp(b, i / n)
						works:railing(p, q)
						if name:sub(1, 1) == "F" then
							-- a floor's edge has its upstand, the railing set on it
							local up = works:block("Upstand", "concrete", p:Min(q) - V(0.45, 0, 0.45), p:Max(q) + V(0.45, 1.1, 0.45), false)
							up.CastShadow = false
						end
						made += 1
					end
					from = nil
				end
			end
		end
	end
	return made
end

-- Takes away what the second pass left held by nothing (a lamp on a column that was not built, a beam whose
-- columns were in a flight's way): held is touching, within 0.3, something held, back to the walls and the roof.
local function prune(model: Instance, extras: { BasePart }): number
	local list = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			table.insert(list, part)
		end
	end
	local was = {}
	for _, part in list do
		was[part] = part.CanQuery
		part.CanQuery = true
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { model }
	local held, queue = {}, {}
	for _, part in list do
		if part:GetAttribute("Root") then
			held[part] = true
			table.insert(queue, part)
		end
	end
	local n = 0
	while #queue > 0 do
		local part = table.remove(queue)
		for _, other in workspace:GetPartBoundsInBox(part.CFrame, part.Size + Vector3.one * 0.6, params) do
			if not held[other] then
				held[other] = true
				table.insert(queue, other)
			end
		end
		n += 1
		if n % 300 == 0 then
			task.wait()
		end
	end
	for part, query in was do
		part.CanQuery = query
	end
	local gone = 0
	for _, part in extras do
		if not held[part] then
			part:Destroy()
			gone += 1
		end
	end
	return gone
end

return function()
	local old = workspace:FindFirstChild("Proof")
	if old then
		old:Destroy()
	end
	Kit.prepareMaterials()
	local model = Instance.new("Model")
	model.Name = "Proof"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local works = Works.new(model, W.ORIGIN, 7)
	local sight = sightLines()
	local pit = W.PIT
	local deep = Works.FLOOR

	-- The hole and its rim: the roof round it, the walls down into the haze
	works:apron("Apron", S.Apron)
	works:rim(V(-330, -6, -100), V(pit.x0, 0, 680))
	works:rim(V(pit.x1, -6, -100), V(330, 0, 680))
	works:rim(V(pit.x0, -6, pit.z1), V(pit.x1, 0, 680))
	works:pitWall(V(pit.x0, 0, 280), Vector3.xAxis, 760, 0, deep, { { 150, 230 } })
	-- (the right wall stands open from -776 to -560 between z 236 and 540, where the pump hall is cut into it: Build/
	-- MouthDeep builds the hall; the wall is built over it, under it, and either side of it)
	works:pitWall(V(pit.x1, 0, 280), -Vector3.xAxis, 760, 0, -560, { RUN_RIGHT })
	-- (and from -900 to -1146 it stands open again, where the turbine hall is cut back into it: Build/MouthWorks)
	works:pitWall(V(pit.x1, 0, 280), -Vector3.xAxis, 760, -776, -900, {})
	works:pitWall(V(pit.x1, 0, 280), -Vector3.xAxis, 760, -1146, deep, {})
	works:rim(V(pit.x1, -776, -100), V(pit.x1 + 40, -560, 236))
	works:rim(V(pit.x1, -776, 540), V(pit.x1 + 40, -560, 660))
	-- (the far wall stands open from -936 to -1290, the bus bar cathedral; the near wall from -1060 to -1290, the
	-- settling basins: Build/MouthWorks)
	works:pitWall(V(0, 0, pit.z1), -Vector3.zAxis, 440, 0, -936, {})
	works:pitWall(V(0, -1290, pit.z1), -Vector3.zAxis, 440, -1290, deep, {})
	works:pitWall(V(0, -6, pit.z0), Vector3.zAxis, 440, -6, -1060, {})
	works:pitWall(V(0, -1290, pit.z0), Vector3.zAxis, 440, -1290, deep, {})
	works:rim(V(pit.x0, deep - 20, pit.z0), V(pit.x1, deep, pit.z1)) -- the floor of the pit, never seen
	task.wait()

	-- The crane rails along both rims, and the five travelling cranes, trolleys over the crane line
	for _, x in { pit.x0 - 4, pit.x1 + 4 } do
		works:block("CraneRail", "rust", V(x - 1, 0, -100), V(x + 1, 1.2, 680))
	end
	local drums = {}
	for k, z in { 170, 252, 350, 427, 484 } do
		drums[k] = works:bridge(z, pit.x0 - 4, pit.x1 + 4, 90)
	end
	-- crane 1 and crane 3: only their hook blocks, hoisted short
	works:cables(drums[1], H.HB1.at + V(0, 3, 0), 1.2)
	works:cables(drums[3], H.HB3.at + V(0, 3, 0), 1.2)
	works:hold("HB1", H.HB1.at, "hookBlock")
	works:hold("HB3", H.HB3.at, "hookBlock")
	-- crane 2 and crane 4: girders still slung; crane 5: a freight cage of stock, lowered far down
	-- (hoisted high enough that the slings stand steep off the lugs; a lamp clamped to each block, down on its load)
	works:load("G2", S.G2, -4, drums[2])
	works:load("G4", S.G4, -24, drums[4])
	for _, at in { V(90, -4, 252.5), V(90, -24, 427.5) } do
		works:lamp(at + V(3.3, -1.6, 0), 34, nil, at + V(2.45, -1.6, 0))
	end
	works:cage("K5", S.K5, -30, drums[5]) -- on long slings, clear of the rope from the girder above
	works:block("Lug", "rust", V(89.6, -47, 469), V(90.4, -45.6, 471.8), false)
	works:hold("SH4", H.SH4.at, "shackle")
	works:block("Lug", "rust", V(89.6, -141, 507), V(90.4, -139.6, 509.8), false)
	works:hold("SH5", H.SH5.at, "shackle")
	-- the cab of crane 1, its window still lit: the crane line's lamp
	works:block("CraneCab", "steel", V(76, -4, 164), V(84, 4, 176))
	works:lamp(V(80, -4.5, 170), 30)
	task.wait()

	-- (a) The dock jib out of the near wall
	works:jib("J1", S.J1, 30)
	works:lamp(V(96, -10, 128), 28, nil, V(96, -13, 129))

	-- (b) The racks on the left wall
	works:rack("R1", S.R1, pit.x0, 1)
	works:rack("R2", S.R2, pit.x0, 1)
	works:rack("R3", S.R3, pit.x0, 1)
	works:downcomer("D1", S.D1, pit.x0, 1)
	works:gallery("V1", S.V1, pit.x0)
	for z = 438, 456, 9 do -- the valves the gallery is there for
		works:cylinder("ValveWheel", "redsteel", V(-220, -139, z), V(-218.4, -139, z), 4, false)
	end
	works:tray("T1", S.T1, pit.x0, 1)
	works:gallery("G1", S.G1, pit.x0, pit.z1)
	works:stair("S1", S.S1, pit.z1)
	works:gallery("ML", S.ML, nil, pit.z1)
	works:gallery("ML2", S.ML2, nil, pit.z1)
	works:stair("S2", S.S2, pit.z1)
	works:lamp(V(-218, -8, 96), 30, nil, V(-220, -8, 96))
	works:lamp(V(-218, -136, 446), 30, nil, V(-220, -136, 446))
	-- the warning beacon at the gantry stair, still turning over
	local beacon = works:lamp(V(-190, -147, 558.6), 40, Works.WARN, V(-190, -147, 560))
	beacon.Name = "WarningLamp"
	beacon:SetAttribute("Blink", 1.1)
	task.wait()

	-- (c) The freight floors
	works:floor("F1", S.F1, { "z1", "x0" }, true, pit.z0)
	works:floor("F1b", S.F1b, { "z0", "z1" }, true)
	works:fallen("L1", S.L1)
	works:floor("F2", S.F2, { "z1", "x1" }, true)
	works:fallenBeam(W.solids[1])
	works:floor("F2b", S.F2b, { "z1" }, true)
	works:floor("F3", S.F3, { "z0" }, true)
	works:fallen("L2", S.L2)
	works:floor("F4", S.F4, { "z1" }, true)
	-- the runway beam over the gap, from the left wall to a column, and the eye under it
	works:ibeam(V(pit.x0, -41.6, 378), V(-56, -41.6, 378), 3, 2)
	works:block("RunwayGirder", "steel", V(-58.5, -45, 356.5), V(-53.5, -40.1, 411.5))
	works:hold("EC1", H.EC1.at, "eye")
	-- the eye hangs from a beam trolley, run out along the beam and left there: its side plates and wheels
	for _, s in { -1, 1 } do
		works:block("TrolleyPlate", "rust", V(-118, -44.2, 378 + s * 1.3 - 0.2), V(-112, -39.6, 378 + s * 1.3 + 0.2), false)
		for _, x in { -116.4, -113.6 } do
			works:cylinder("TrolleyWheel", "soot", V(x, -42, 378 + s * 0.3), V(x, -42, 378 + s * 1.05), 1.4, false)
		end
	end
	works:bar("EyeBracket", "rust", V(-92, -127.5, 524), V(-92, -127.5, 528), 1, 1, false)
	works:hold("EC2", H.EC2.at, "eye")
	-- what was left on the floors: cages of stock on the floor rails, girders and coils waiting to go up
	works:block("FloorRail", "rust", V(-150, -14, 4), V(-149, -13.6, 70), false)
	works:block("FloorRail", "rust", V(-140, -14, 4), V(-139, -13.6, 70), false)
	works:block("StockCage", "rust", V(-152, -14, 40), V(-137, -6, 56))
	works:stock("girders", V(-91, -66, 232), 0)
	works:stock("coil", V(-146, -72, 334), 0)
	works:lamp(V(-64, -60, 296), 30, nil, V(-64, -66, 296))
	task.wait()

	-- the raft the store stands on, under its last storey, on caissons down into the haze: under it the basement
	do
		local store = Works.STORE
		local h = store.pier / 2
		local bottom = store.top - store.levels * store.storey
		works:raft(store.xs[1] - h - 3, store.xs[2] + h + 3, 0, store.z1 + h + 3, bottom - 54, bottom, {
			V(-174, 0, 72), V(-174, 0, 216), V(-174, 0, 456), V(-56, 0, 72), V(-56, 0, 216), V(-56, 0, 408),
		}, 16, { z = 426, x = -164, slab = 12, front = 440 }) -- (its front broken back, so that from the quay the basement shows)
	end

	-- (d) The offices in the right wall
	-- (no cross wall where a way comes down or goes off, none standing between a place and the next)
	local function avoid(name: string): { number }
		local list = {}
		for _, edge in W.edges do
			if edge.to == name and edge.from ~= edge.to then
				table.insert(list, landing(edge).Z)
			end
			if edge.from == name and edge.from ~= edge.to then
				table.insert(list, takeoff(edge).Z)
			end
		end
		return list
	end
	works.sight = sight
	works:office("O1", S.O1, pit.x1, nil, avoid("O1"))
	works:office("O2", S.O2, pit.x1, { 188, 230 }, avoid("O2"))
	works:fallen("L3", S.L3)
	works:office("O3", S.O3, pit.x1, { 270, 320 }, avoid("O3"))
	works:office("O4", S.O4, pit.x1, nil, avoid("O4"))
	works:office("O5", S.O5, pit.x1, nil, avoid("O5"))
	works.sight = nil
	works:fallen("L4", S.L4)
	works:davit(H.DV1.at, pit.x1)
	works:hold("DV1", H.DV1.at, "davit")
	works:hoistBeam(H.DV2.at, pit.x1)
	works:hold("DV2", H.DV2.at, "eye")
	works:hoistBeam(H.DV3.at, pit.x1)
	works:hold("DV3", H.DV3.at, "eye")
	works:lamp(V(218, -4, 60), 30, nil, V(220, -4, 60))
	works:lamp(V(218, -46, 330), 30, nil, V(220, -46, 330))
	task.wait()

	-- The lift guide rails in the far right corner, running down into the haze
	for _, x in { 196, 206 } do
		works:block("GuideRail", "steel", V(x - 0.6, -936, 553), V(x + 0.6, 0, 556)) -- (down to the cathedral's roof)
	end
	for y = -20, -920, -36 do
		works:block("RailBracket", "rust", V(194, y - 1, 555), V(208, y + 1, pit.z1), false)
	end

	-- The quay: freight landing where the ways meet. Bollards, the watchman's lamp, bay 4 painted on the floor.
	works:block("Quay", "slab", S.Quay.cf.Position - S.Quay.size / 2, S.Quay.cf.Position + S.Quay.size / 2):SetAttribute("Stand", "Quay")
	for x = -190, 190, 38 do
		works:cylinder("Bollard", "redsteel", V(x, W.QUAY, 484), V(x, W.QUAY + 2.6, 484), 2.2)
	end
	works:block("QuayEdge", "paint", V(-215, W.QUAY, 480.5), V(215, W.QUAY + 0.05, 481.5), false)
	number(works, "04", V(-6, W.QUAY, 536), 10)
	works:block("LampPost", "rust", V(17.6, W.QUAY, 523.6), V(18.4, W.QUAY + 11, 524.4))
	works:bar("LampArm", "rust", V(18, W.QUAY + 10.6, 524), V(14, W.QUAY + 10.6, 524), 0.4, 0.4, false)
	works:lamp(V(13.6, W.QUAY + 9.4, 524), 36)
	-- The two logs: a dispatcher's ledger on the lectern at the bay, and a note left on the watchman's desk below
	local function log(name: string, look: string, cf: CFrame, size: Vector3, object: string, text: string)
		local part = works:part(name, look, cf, size, false)
		part.CanQuery = true
		part:SetAttribute("Text", text)
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "LogPrompt"
		prompt.ActionText = "Read"
		prompt.ObjectText = object
		prompt.KeyboardKeyCode = Enum.KeyCode.F
		prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.Style = Enum.ProximityPromptStyle.Custom -- drawn by PromptClient
		prompt.Parent = part
	end
	works:block("Lectern", "steel", V(-23, 0, -15.6), V(-20, 3.6, -14.4))
	log("Ledger", "paint", CFrame.new(-21.5, 3.75, -15) * CFrame.Angles(math.rad(-12), 0, 0), V(2.6, 0.3, 1.8), "Dispatch ledger",
		W.LOGS[1])
	works:block("WatchDesk", "wood", V(20, W.QUAY, 527), V(25, W.QUAY + 2.8, 530))
	log("Note", "paint", CFrame.new(22.5, W.QUAY + 2.9, 528.5) * CFrame.Angles(0, math.rad(14), 0), V(1.4, 0.06, 1.9), "Note",
		W.LOGS[2])
	pad(works, "LandingPad", LANDING)
	pad(works, "StartPad", START)
	task.wait()

	-- STAGE 2: under the loading level, from the quay back along the pit to the pump house at the near wall
	local raftUnder = Works.STORE.top - Works.STORE.levels * Works.STORE.storey - 54
	-- the low cranes: two on rails just under the quay's level (rails on posts off the raft, and on a ledge in the
	-- right wall), the empty hook of one and a load still slung from the other's second trolley; a third lower down
	local function rails(z0: number, z1: number, base: number, posts: boolean)
		works:block("RailGirder", "rust", V(-50, base - 3, z0), V(-46, base, z1))
		works:block("RailLedge", "concrete", V(pit.x1 - 7, base - 4, z0), V(pit.x1, base, z1))
		if posts then
			for z = z0 + 6, z1 - 4, 20 do
				works:block("RailPost", "steel", V(-51, raftUnder + 54, z - 1), V(-49.6, base - 3, z + 1))
			end
		end
	end
	rails(326, 440, -206, true)
	rails(205, 305, -232, false)
	local cranes = {}
	cranes.A = works:bridge(425, -48, pit.x1 - 4, H.HB7.at.X, -206)
	cranes.B = works:bridge(380, -48, pit.x1 - 4, H.HB6.at.X, -206)
	cranes.C = works:bridge(H.HB8.at.Z, -48, pit.x1 - 4, H.HB8.at.X, -232)
	works:cables(cranes.A, H.HB7.at + V(0, 3, 0), 1.2)
	works:hold("HB7", H.HB7.at, "hookBlock")
	works:cables(cranes.B, H.HB6.at + V(0, 3, 0), 1.2)
	works:hold("HB6", H.HB6.at, "hookBlock")
	works:cables(cranes.C, H.HB8.at + V(0, 3, 0), 1.2)
	works:hold("HB8", H.HB8.at, "hookBlock")
	do -- crane B's second trolley, over the load
		local c = S.Slung.cf.Position
		works:block("Trolley", "steel", V(c.X - 5, -193, 373), V(c.X + 5, -188, 387))
		works:block("TrolleyDrum", "soot", V(c.X - 3, -204, 376), V(c.X + 3, -193, c.Z + 3))
		works:load("Slung", S.Slung, -219, -204)
		works:lamp(V(c.X + 3.3, -220.6, c.Z), 34, nil, V(c.X + 2.45, -220.6, c.Z))
	end
	for _, at in { V(H.HB7.at.X + 2, cranes.A - 1.1, 425), V(H.HB8.at.X + 2, cranes.C - 1.1, H.HB8.at.Z) } do
		works:lamp(at, 34)
	end
	-- the quay's dock plate, let down over the edge for the crane: a steel plate on its hinge
	works:stand("Bay", "chequer", S.Bay)
	for x = 90, 110, 5 do
		works:cylinder("Hinge", "rust", V(x - 1.2, -222.4, 479.6), V(x + 1.2, -222.4, 479.6), 1.2, false)
	end
	works:block("PlateLip", "worn", V(88, -222.6, 466), V(112, -221.5, 466.6), false)
	task.wait()

	-- (e) the basement: the cable gallery on the left wall, the hoist beam at its end, the pipe bridge under the raft,
	-- the chute out of the store into the bins, the conveyor down to the pump house
	works:gallery("Cable", S.Cable, pit.x0)
	for k = 1, 4 do
		works:bar("Cable", "soot", V(pit.x0 + 0.5 + k * 0.9, -226 - k * 1.1, 404), V(pit.x0 + 0.5 + k * 0.9, -226 - k * 1.1, 470), 0.7, 0.7, false)
	end
	works:block("CableBracket", "rust", V(pit.x0, -231, 420), V(pit.x0 + 4.6, -230, 421), false)
	works:block("CableBracket", "rust", V(pit.x0, -231, 452), V(pit.x0 + 4.6, -230, 453), false)
	works:hoistBeam(H.EB1.at, pit.x0)
	works:hold("EB1", H.EB1.at, "eye")
	works:lamp(V(-218, -228, 444), 34, nil, V(pit.x0, -228, 444))
	works:pipeBridge("PipeBridge", S.PipeBridge, raftUnder, pit.x0, -180)
	works:lamp(V(-150, -292, 410), 36, nil, V(-150, raftUnder, 410))
	works:chute("Chute", S.Chute, raftUnder)
	works:bins("Bins", S.Bins, 2, V(-166, 0, 216), true)
	-- the bins hang from the raft (paired hangers off its rib at each corner and between), tied to the caisson
	for _, x in { -160, -112 } do
		for _, z in { 177, 203.5, 230 } do
			for _, dx in { -1.2, 1.2 } do
				works:block("BinHanger", "rust", V(x + dx - 0.5, -402, z - 0.5), V(x + dx + 0.5, raftUnder, z + 0.5))
			end
			works:block("HangerShoe", "rust", V(x - 2.2, -403, z - 1.2), V(x + 2.2, -401.6, z + 1.2), false)
		end
	end
	works:lamp(V(-112, -390, 233), 34, nil, V(-112, -398, 231.8))
	works:conveyor("Conveyor", S.Conveyor, { { 192, W.PUMPS } })
	do -- the conveyor's middle carried on a bracket out of the caisson it passes, its top end by the bins' frame
		local cf, size = S.Conveyor.cf, S.Conveyor.size
		local at = cf.Position + cf.LookVector * (128 - size.Z / 2) - cf.UpVector * (size.Y / 2 + 1)
		works:block("ConveyorBracket", "rust", V(-166, at.Y - 3, at.Z - 1.2), V(at.X + 6.5, at.Y, at.Z + 1.2))
		works:bar("BracketStrut", "rust", V(-166, at.Y - 18, at.Z), V(at.X + 4, at.Y - 3, at.Z), 1.4, 2)
	end
	task.wait()

	-- (f) the feed: the hopper rims under the quay's front, the stock bridge, its davit over the loading platform,
	-- the loading platform against the feed, the valve floor, the stair down the near wall
	works:hopperRims("Hopper", S.Hopper, S.Quay.cf.Z - S.Quay.size.Z / 2, W.QUAY - 6, 3)
	works:lamp(V(29, -229, 472.6), 34, nil, V(29, -229, 474)) -- (on the header's hanger)
	works:stockBridge({ "StockBridge", "BridgeMid", "BridgeEnd" }, S, Works.STORE.xs[2] + Works.STORE.pier / 2 + 3, pit.x1)
	for _, x in { -30, 90, 190 } do
		works:lamp(V(x, -268, 312.4), 36, nil, V(x, -268, 315.2))
	end
	works:edgeDavit(H.SB1.at, -255, 314, -1)
	works:hold("SB1", H.SB1.at, "eye")
	works:platform("LoadPlatform", S.LoadPlatform, "cast", 40, "brackets")
	for _, z in { 272, 310 } do
		works:block("PlatformTie", "steel", V(-10.4, -356, z - 1), V(-5, -353, z + 1))
		-- (built out from the feed's tower: knee braces down to its columns carry it)
		works:bar("PlatformKnee", "steel", V(-5, -386, z), V(-36, -354, z), 1.6, 1.6)
	end
	for z = 244, 320, 38 do
		works:block("PlatformCantilever", "steel", V(-46, -356, z - 1), V(-5, -353, z + 1))
	end
	works:edgeDavit(H.LP1.at, -350, 236, -1, -36)
	works:hold("LP1", H.LP1.at, "eye")
	works:lamp(V(-8.6, -340, 274), 34, nil, V(-5, -340, 274))
	works:platform("ValveFloor", S.ValveFloor, "cast", 48, "piers", { 120, 205 })
	works:block("FloorSeat", "concrete", V(-46, -455, pit.z0), V(4, -449, 9.4))
	for z = 40, 200, 32 do -- the valves on the coolant mains under the floor, their spindles up through it
		works:cylinder("ValveStem", "rust", V(-40, -446, z), V(-40, -441, z), 0.5, false)
		works:cylinder("ValveWheel", "redsteel", V(-40, -441.2, z), V(-40, -440.8, z), 3.6, false)
	end
	for _, x in { -40.5, -31 } do
		works:cylinder("CoolantMain", "steel", V(x, -455, pit.z0), V(x, -455, 236), 6)
	end
	for _, z in { 120, 30 } do
		works:block("LampPost", "rust", V(-44.4, -446, z - 0.4), V(-43.6, -436, z + 0.4))
		works:lamp(V(-44, -435.1, z), 32)
	end
	works:stair("PumpStair", S.PumpStair, pit.z0)
	task.wait()

	-- (g) the lifts: a bank of stock-lift shafts, a car stopped high, a landing, a car stopped low, and the ramp let
	-- down from it to the pump house; the bus duct down past them (the shortcut)
	local liftTop = -236
	works:liftPosts({ 74, 126 }, { 16, 112, 186, 234 }, liftTop)
	works:crosshead(liftTop - 1.4, 210, 75.5, 124.5)
	works:crosshead(liftTop - 1.4, 65, 75.5, 124.5)
	works:liftCar("LiftA", S.LiftA, 12, liftTop - 2.4)
	works:crosshead(H.LF1.at.Y + 2.7, H.LF1.at.Z, 75.5, 124.5)
	works:hold("LF1", H.LF1.at, "eye")
	works:stand("LiftB", "grating", S.LiftB)
	for _, z in { 112, 186 } do
		works:block("LandingBeam", "steel", V(75.5, -383, z - 1), V(124.5, -380, z + 1))
	end
	for _, z in { 101, 199 } do
		works:block("LandingEdge", "steel", V(82, -383, z - 1), V(120, -380, z + 1))
	end
	for _, x in { 83, 119 } do
		works:block("LandingStringer", "steel", V(x - 1, -383, 100), V(x + 1, -380, 200))
	end
	works:crosshead(H.LF2.at.Y + 2.7, H.LF2.at.Z, 73, 127)
	for _, x in { 74, 126 } do -- (braced back to the posts of the landing's shaft)
		works:block("CrossheadArm", "steel", V(x - 1, H.LF2.at.Y + 1.7, H.LF2.at.Z - 1), V(x + 1, H.LF2.at.Y + 4.1, 110.6))
	end
	works:hold("LF2", H.LF2.at, "eye")
	works:liftCar("LiftC", S.LiftC, 12, liftTop - 2.4)
	for _, p in { V(77, -280, 234), V(77, -372, 186), V(77, -462, 112) } do
		works:lamp(p, 34, nil, V(75.5, p.Y, p.Z))
	end
	do -- the ramp let down from the low car: grating on stringers, a bent on the pump house floor, bus bars under it
		local s = S.Ramp
		works:stand("Ramp", "grating", s)
		local cf, size = s.cf, s.size
		for _, side in { -1, 1 } do
			works:part("RampStringer", "steel", cf * CFrame.new(side * (size.X / 2 + 0.4), -0.8, 0), V(0.8, 2.4, size.Z))
		end
		local mid = cf.Position + cf.LookVector * (size.Z * 0.25)
		for _, side in { -1, 1 } do
			local leg = mid + cf.RightVector * (side * (size.X / 2 + 0.4))
			works:block("RampLeg", "steel", V(leg.X - 0.7, W.PUMPS, leg.Z - 0.7), V(leg.X + 0.7, leg.Y - 1.8, leg.Z + 0.7))
		end
		for k = 1, 3 do
			works:part("BusBar", "worn", cf * CFrame.new((k - 2) * 2.4, -2.6, 0), V(0.5, 1.4, size.Z - 4), false)
		end
	end
	do -- the bus duct: a long casing of bus bars, four wide, down from under the bridge to the lift landing
		local s = S.BusDuct
		works:stand("BusDuct", "sheet", s)
		local cf, size = s.cf, s.size
		works:part("DuctBody", "steel", cf * CFrame.new(0, -2.4, 0), V(size.X, 2.8, size.Z), true)
		for k = -size.Z / 2 + 8, size.Z / 2 - 4, 16 do
			works:part("DuctJoint", "rust", cf * CFrame.new(0, -1.6, k), V(size.X + 0.6, 4.4, 0.8), false)
		end
	end
	task.wait()

	-- (h) the right wall: the valve gallery, the coolant main down the wall from the bridge to its header, the hoist
	-- beam over the pump house
	works:gallery("Valves", S.Valves, pit.x1)
	for z = 412, 466, 9 do
		works:cylinder("ValveWheel", "redsteel", V(pit.x1, -229, z), V(pit.x1 - 1.6, -229, z), 4, false)
	end
	works:cylinder("CoolantMain", "steel", V(pit.x1 - 4, -243, 400), V(pit.x1 - 4, -243, 474), 6.4)
	works:lamp(V(218, -228, 440), 34, nil, V(pit.x1, -228, 440))
	works:main("Main", S.Main, pit.x1, 1)
	for _, z in { 250, 150 } do
		local y = -255 - (314 - z) * (169 / 232)
		works:lamp(V(218, y + 8, z), 34, nil, V(pit.x1, y + 8, z))
	end
	works:gallery("Header", S.Header, pit.x1)
	works:cylinder("HeaderPipe", "steel", V(pit.x1 - 5, -430, 36), V(pit.x1 - 5, -430, 92), 8)
	for _, z in { 44, 56 } do
		works:cylinder("Branch", "rust", V(pit.x1 - 5, -430, z), V(pit.x1 - 5, W.PUMPS, z), 3.2)
	end
	works:hoistBeam(H.HD1.at, pit.x1)
	works:hold("HD1", H.HD1.at, "eye")
	works:lamp(V(218, -418, 64), 34, nil, V(pit.x1, -418, 64))
	-- the raft's eye over the basement, for the way across to the feed
	works:hanger(raftUnder, H.RF1.at + V(0, 1.7, 0))
	works:hold("RF1", H.RF1.at, "eye")
	task.wait()

	-- the pump house, where the four ways meet: its pumps, the pad, the log sheet on the pump desk
	works:pumpHouse("Pumps", S.Pumps, pit.z0, { -190, -116, -30, 50, 150 }, { [-107] = -607 }) -- (one front column on the stack's deck)
	works:block("PumpDesk", "steel", V(-94, W.PUMPS, 6), V(-86, W.PUMPS + 3, 10))
	log("PumpLog", "paint", CFrame.new(-90, W.PUMPS + 3.1, 8) * CFrame.Angles(0, math.rad(-8), 0), V(1.6, 0.06, 2), "Log sheet", W.LOGS[3])
	pad(works, "PumpPad", PUMPS)
	for _, x in { -170, -20, 100, 190 } do
		works:lamp(V(x, W.PUMPS + 30, 6.6), 40, nil, V(x, W.PUMPS + 30, 0))
	end
	task.wait()

	-- STAGE 3: from the pump house down to the drive floor at the feed's foot (Build/MouthDeep)
	MouthDeep(works, W, {
		pad = function(name: string, at: Vector3)
			return pad(works, name, at)
		end,
		log = function(name: string, cf: CFrame, size: Vector3, object: string, text: string)
			log(name, "paint", cf, size, object, text)
		end,
	})
	task.wait()

	-- STAGE 4: from the drive floor down to the intake floor, the Works proper (Build/MouthWorks)
	MouthWorks(works, W, {
		pad = function(name: string, at: Vector3)
			return pad(works, name, at)
		end,
		number = function(text: string, at: Vector3, size: number)
			return number(works, text, at, size)
		end,
		log = function(name: string, cf: CFrame, size: Vector3, object: string, text: string)
			log(name, "paint", cf, size, object, text)
		end,
	})
	task.wait()

	-- More lamps still on along the ways: on the wall by the racks, on posts at the floors' edges, under the crane
	-- trolleys, in the cage, in the offices, over the quay
	for _, at in { V(-218, -11, 140), V(-218, -16, 238), V(-218, -139, 498), V(-218, -148, 532) } do
		works:lamp(at, 30, nil, V(-220, at.Y, at.Z))
	end
	for _, foot in { V(-63, -14, 40), V(-63, -20, 120), V(-167, -66, 290), V(-63, -72, 346), V(-167, -76, 420), V(-66, -127, 519) } do
		works:block("LampPost", "rust", foot - V(0.4, 0, 0.4), foot + V(0.4, 10, 0.4))
		works:lamp(foot + V(0, 10.9, 0), 32)
	end
	works:lamp(V(87.6, drums[5] - 1.1, 484), 34)
	works:lamp(V(90, -143, 470), 26)
	for _, at in { V(218, -16, 200), V(218, -58, 420), V(218, -150, 450) } do
		works:lamp(at, 30, nil, V(220, at.Y, at.Z))
	end
	for _, x in { -150, 120 } do
		works:lamp(V(x, -204, 558.6), 36, nil, V(x, -204, 560))
	end
	works:lamp(V(-125, -172, 558.6), 30, nil, V(-125, -172, 560))
	-- the edges the ways go off from, marked as a works marks its loading edges
	lips(works)
	-- K5's roof, edged in the pale paint a cage's lifting frame is picked out in, to be found from the girder above
	do
		local c, half = S.K5.cf.Position, S.K5.size / 2
		local top = c.Y + half.Y
		for _, s in { -1, 1 } do
			works:block("LipPaint", "red", V(c.X + s * (half.X - 0.9) - 0.6, top, c.Z - half.Z + 0.6), V(c.X + s * (half.X - 0.9) + 0.6, top + 0.04, c.Z + half.Z - 0.6), false).CastShadow = false
		end
	end
	task.wait()

	-- The second pass: what the ways hang in. Nothing solid of it is built in a flight or over a place stood on.
	local keep, paths = keeper()
	works.keep = keep
	works.dressing = true
	-- the store round the freight floors, the building the pit was cut through, seen into from the edge
	-- (and from here on nothing, solid or not, between a place a way goes off from and the place it comes down on)
	works.sight = sight
	works:store()
	task.wait()
	-- the roof over the pit: slots down its length over the racks, the middle, the crane line and the offices, and
	-- a bay fallen in over the middle
	works:roof({ { -204, -188 }, { -34, -16 }, { 104, 118 }, { 156, 170 } }, { { -8, 66, 262, 368 } })
	task.wait()
	-- railings on the open edges, and more stock on the floors and the quay, out of every flight
	local torn = { F1 = { "z1", "x0" }, F1b = { "z0", "z1" }, F2 = { "z1", "x1" }, F2b = { "z1" }, F3 = { "z0" }, F4 = { "z1" } }
	local railed = railings(works, paths, torn)
	works.keep = paths
	-- the freight floors furnished as the storeys they are, each with its storey and bay painted on it
	local furnished = 0
	for name, mark in { F1 = { "21", -160, 60 }, F1b = { "22", -84, 100 }, F2 = { "31", -158, 228 }, F2b = { "32", -84, 320 },
		F3 = { "33", -84, 404 }, F4 = { "41", -158, 509 } } do
		furnished += works:storey(S[name], torn[name])
		number(works, mark[1], V(mark[2], S[name].cf.Y + S[name].size.Y / 2, mark[3]), 7)
		task.wait()
	end
	for _, pile in {
		{ "girders", V(-68, -14, 30), 0 }, { "plate", V(-70, -20, 136), 0.2 }, { "coil", V(-158, -66, 276), 0 },
		{ "plate", V(-66, -66, 226), -0.3 }, { "girders", V(-150, -76, 428), 0 }, { "plate", V(-30, W.QUAY, 500), 0.3 },
		{ "girders", V(40, W.QUAY, 548), math.rad(90) }, { "coil", V(140, W.QUAY, 502), math.rad(90) },
		{ "plate", V(-150, W.QUAY, 505), -0.2 }, { "girders", V(-40, W.QUAY, 522), 0 },
	} do
		if not paths(CFrame.new(pile[2] + V(0, 3, 0)) * CFrame.Angles(0, pile[3], 0), V(11, 6, 18), 3) then
			works:stock(pile[1], pile[2], pile[3])
		end
	end
	works.keep = keep
	-- the mass's faces: rooms cut into them, the light still on in a few
	works:cells(V(Works.STORE.xs[2] + 6.5, 0, 230), Vector3.xAxis, 460, -226, -262, -420) -- (in the raft's face only)
	task.wait()
	-- the rooms the cut went through, and the services, on all four walls
	local walls = {
		{ V(pit.x0, 0, 280), Vector3.xAxis, 760, 0 },
		{ V(pit.x1, 0, 280), -Vector3.xAxis, 760, 0 },
		{ V(0, 0, pit.z1), -Vector3.zAxis, 440, 0 },
		{ V(0, -6, pit.z0), Vector3.zAxis, 440, -6 },
	}
	for i, wall in walls do
		works:cells(wall[1], wall[2], wall[3], wall[4], -620, -420)
		-- (down to the hall's top on the right, the vaults' roof on the left, the switch house's on the far wall)
		works:services(wall[1], wall[2], wall[3], wall[4], ({ -644, -560, -740, -900 })[i])
		task.wait()
	end
	-- the fine grain of the cut faces, each wall its own: the walls run along are kept bare
	for i, wall in walls do
		if i == 2 then
			works:skin(wall[1], wall[2], wall[3], wall[4], -570, { RUN_RIGHT }, -280)
		else
			works:skin(wall[1], wall[2], wall[3], wall[4], -570, if i == 1 then { { 150, 230 } } else {}, -80)
		end
		task.wait()
	end
	-- lines across the void, and cable loops slung under what spans it (found by rays: the works must be placed)
	model:SetAttribute("Origin", W.ORIGIN)
	model:SetAttribute("Start", W.ORIGIN + START + V(0, 3, 0))
	model:SetAttribute("Landing", W.ORIGIN + LANDING + V(0, 3, 0))
	model.Parent = workspace
	-- the feed: what the Mouth is for, stock still going up out of the haze to the builders (ties found by rays)
	works.sight = nil -- (the feed's tower stands between the ways, in none of their looks)
	local moving = works:feed()
	works.sight = sight
	task.wait()
	-- no cable strung or hung through the hoist's lines, where the cradles go by
	local ways = works.keep
	works.keep = function(cf: CFrame, size: Vector3, margin: number): boolean
		local F = Works.FEED
		local half = size / 2
		local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
		local reach = V(
			math.abs(r.X) * half.X + math.abs(u.X) * half.Y + math.abs(l.X) * half.Z,
			math.abs(r.Y) * half.X + math.abs(u.Y) * half.Y + math.abs(l.Y) * half.Z,
			math.abs(r.Z) * half.X + math.abs(u.Z) * half.Y + math.abs(l.Z) * half.Z)
		local p = cf.Position
		if p.X + reach.X > F.x0 + 3 and p.X - reach.X < F.x1 - 3 and p.Z + reach.Z > F.z0 + 3 and p.Z - reach.Z < F.z1 - 3 then
			return true
		end
		return ways(cf, size, margin)
	end
	local strung, hung = works:wires(walls, 50, 6)
	local knots = works:knots(5)
	local draped = works:drapes(7)
	-- the fine grain of stages 2 and 3 (Build/MouthGrain): last, so nothing above moves for it
	MouthGrain(works, W, paths)
	-- and last of all the red far down the well, found by rays
	local windows = deepWindows(works)
	works.dressing = false
	works.sight = nil
	-- stage 4's pale things toned down: under the drive floor the light is turned up to see by, and pale paint,
	-- porcelain and rubbed steel (lip, worn) burned to white there (played: insulator strings and bus bars glared
	-- across the dark hall). The holds keep their worn pale, to be found.
	local lipColour, wornColour, deepPale = Works.LOOKS.lip[3], Works.LOOKS.worn[3], Works.LOOKS.deeppale[3]
	local function near(a: Color3, b: Color3): boolean
		return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.01
	end
	-- (and the riveted sheet of its chutes and penstocks, which faces the white sky over the well: a shade darker)
	local sheetColour, sheetDeep = Works.LOOKS.sheet[3], Color3.fromRGB(84, 87, 91)
	local gratingDeep = Color3.fromRGB(48, 49, 51)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Position.Y < W.DRIVE - 5 and part.Material ~= Enum.Material.Neon then
			if (near(part.Color, lipColour) or near(part.Color, wornColour)) and string.sub(part.Name, 1, 4) ~= "Hold" then
				part.Color = deepPale
			elseif part:GetAttribute("Stand") and near(part.Color, sheetColour) then
				part.Color = sheetDeep
			elseif part.MaterialVariant == "BarGrating" then -- (its bars caught the light as white stripes)
				part.Color = gratingDeep
			end
		end
	end
	local gone = prune(model, works.extras)
	return `proof built: {works.parts - gone} parts ({#works.extras - gone} of them the second pass; {gone} held by nothing, taken away; {strung} cables strung, {hung} bundles hung, {knots} knots, {draped} drapes, {railed} railings, {furnished} parts furnishing the floors; the feed: {moving} parts moving; {windows} lit far down)`
end
