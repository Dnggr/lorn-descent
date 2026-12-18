-- Looks over a built map, in Edit mode, for what a dressed hall gets wrong:
--   a set piece with nothing it could stand on, hang from or be bolted to (it floats);
--   a thing to switch on, a terminal, a remnant, a scope or a board with no floor under it;
--   dressing standing up through a deck the route walks on, or in the air a hop flies through.
-- Run after a rebuild: require(game.ServerStorage.Build.Survey)(workspace.LayerOne)
-- Returns { halls = { [i] = counts }, problems = { string } } and a printable report.
-- Survey.mouth(workspace.Proof) looks over the Mouth (Build/Proof) the same way, piece by piece: see there.
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local ServerStorage = game:GetService("ServerStorage")

local TOUCH = 4 -- studs: anything this near holds a piece up
local FLOOR = 1.5 -- studs: the most a standing thing may hover over its floor

-- What a hall builds that is not a set piece.
local NOT_SET = { Route = true, CanyonShell = true, WellShell = true, StillShell = true, Gate = true, Lookout = true, Lift = true, FarEnds = true }
local function isDressing(name: string): boolean
	return NOT_SET[name] or name:match("^Task") ~= nil or name:match("^Remnant") ~= nil or name:match("^Hatch") ~= nil
		or name:match("^Still%d+$") ~= nil -- the Yard's route steps
end
-- Loose parts in a shell that are set pieces in their own right
local LOOSE = { FanHousing = true, PistonHousing = true, PistonCollar = true, PistonRail = true }
-- Route surfaces a player walks on
local WALKED = {
	Platform = true, Block = true, RoofDeck = true, Capital = true, Plinth = true, Pad = true, FanBox = true, CapitalPad = true,
	PillarCap = true, Crossing = true, MouthDeck = true, Pier = true, Checkpoint = true,
}
-- Things on a deck that are meant to be there
local WELCOME = { Checkpoint = true, Terminal = true, Glow = true }

local function inHall(layer: Instance, i: number): Instance?
	return layer:FindFirstChild("Hall" .. i)
end

local function setPieces(hall: Instance): { Instance }
	local list = {}
	for _, child in hall:GetChildren() do
		-- Builders are posed on their walls by each client while playing; built, they rest in a heap
		if child:IsA("Model") and not isDressing(child.Name) and not child:HasTag("Builder") then
			table.insert(list, child)
		end
	end
	for _, shell in hall:GetChildren() do
		if shell:IsA("Model") and shell.Name:match("Shell$") then
			for _, child in shell:GetChildren() do
				if child:IsA("Model") or (child:IsA("BasePart") and LOOSE[child.Name]) then
					table.insert(list, child)
				end
			end
		end
	end
	return list
end

local function parts(instance: Instance): { BasePart }
	if instance:IsA("BasePart") then
		return { instance }
	end
	local list = {}
	for _, part in instance:GetDescendants() do
		if part:IsA("BasePart") then
			table.insert(list, part)
		end
	end
	return list
end

-- Something to stand on, hang from or be bolted to: queryable structure that is not itself dressing.
local function supportParams(layer: Instance, exclude: { Instance }): OverlapParams
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = exclude
	return params
end

local function touches(part: BasePart, params: OverlapParams): boolean
	return #workspace:GetPartBoundsInBox(part.CFrame, part.Size + Vector3.one * TOUCH * 2, params) > 0
end

-- The floor under a standing thing: hit going down from just above its base.
local function floorUnder(model: Instance, base: Vector3, params: RaycastParams): number?
	for _, offset in { Vector3.zero, Vector3.new(1.2, 0, 0), Vector3.new(-1.2, 0, 0), Vector3.new(0, 0, 1.2), Vector3.new(0, 0, -1.2) } do
		local hit = workspace:Raycast(base + offset + Vector3.yAxis * 1, Vector3.yAxis * -12, params)
		if hit and not hit.Instance:IsDescendantOf(model) then
			return base.Y - hit.Position.Y
		end
	end
	return nil
end

local function baseOf(model: Instance): Vector3
	local cframe, size = (model :: Model):GetBoundingBox()
	return cframe.Position - Vector3.yAxis * size.Y / 2
end

local Survey = {}

-- The Mouth is built of plain parts, each a piece of a works (Build/Works). Every part must be held: touching, within
-- HOLD studs, another part that is held, back to the walls and the roof (parts with the attribute Root). Lamps,
-- rails, rebar and cables count like anything else: a bulb with nothing round it, a cable ending in the air, is
-- found the same way. Returns { parts, held, problems }.
local HOLD = 0.3
function Survey.mouth(proof: Instance)
	local list = {}
	for _, part in proof:GetDescendants() do
		if part:IsA("BasePart") then
			table.insert(list, part)
		end
	end
	local wasQuery = {}
	for _, part in list do
		wasQuery[part] = part.CanQuery
		part.CanQuery = true
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { proof }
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
		for _, other in workspace:GetPartBoundsInBox(part.CFrame, part.Size + Vector3.one * HOLD * 2, params) do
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
	for part, was in wasQuery do
		part.CanQuery = was
	end
	local problems, loose = {}, {}
	local count = 0
	for _, part in list do
		if held[part] then
			count += 1
		else
			loose[part.Name] = (loose[part.Name] or 0) + 1
		end
	end
	for name, k in loose do
		local where = ""
		for _, part in list do
			if part.Name == name and not held[part] then
				local at = part.Position - proof:GetAttribute("Origin")
				where = string.format(" (one at %d, %d, %d)", at.X, at.Y, at.Z)
				break
			end
		end
		table.insert(problems, `the Mouth: {k} {name} held by nothing{where}`)
	end
	table.sort(problems)
	return { parts = #list, held = count, problems = problems }
end

local function survey(layer: Instance)
	local problems = {}
	local function note(text: string)
		table.insert(problems, text)
	end
	local halls = {}

	-- Every set piece and every bit of dressing in the map, kept out of the search for support
	local pieces, dressing = {}, {}
	for i = 2, 12 do
		local hall = inHall(layer, i)
		if hall then
			for _, piece in setPieces(hall) do
				table.insert(pieces, { hall = i, piece = piece })
				table.insert(dressing, piece)
			end
			for _, child in hall:GetChildren() do
				if child:IsA("Model") and (child.Name == "Lookout" or child.Name:match("^Task") or child.Name:match("^Remnant") or child.Name:match("^Hatch")) then
					table.insert(dressing, child)
				end
			end
		end
	end
	for _, tag in { "TaskItem", "Remnant" } do
		for _, model in CollectionService:GetTagged(tag) do
			table.insert(dressing, model)
		end
	end
	local params = supportParams(layer, dressing)

	-- Trim cannot be found by a query, so for the length of the survey everything can
	local hidden = {}
	local function reveal(on: boolean)
		if on then
			for _, part in layer:GetDescendants() do
				if part:IsA("BasePart") and not part.CanQuery then
					part.CanQuery = true
					table.insert(hidden, part)
				end
			end
		else
			for _, part in hidden do
				part.CanQuery = false
			end
			table.clear(hidden)
		end
	end

	-- 1. Set pieces that float. Only solid, queryable structure counts as support, so trim is still hidden here.
	for n, entry in pieces do
		local i, piece = entry.hall, entry.piece
		halls[i] = halls[i] or { pieces = {}, floating = {}, terminals = 0, items = 0, remnants = 0, scopes = 0, panels = 0, hatches = 0 }
		local counts = halls[i]
		local name = piece.Name:gsub("%d+$", "")
		counts.pieces[name] = (counts.pieces[name] or 0) + 1
		local list = parts(piece)
		local held = #list == 0 -- nothing was put in it: nothing to float
		for _, part in list do
			if touches(part, params) then
				held = true
				break
			end
		end
		if not held then
			counts.floating[name] = (counts.floating[name] or 0) + 1
		end
		if n % 40 == 0 then
			task.wait()
		end
	end
	for i, counts in halls do
		for name, count in counts.floating do
			note(`hall {i}: {count} of {counts.pieces[name]} {name} float`)
		end
	end

	-- 2. Things that stand: on a floor, and that floor on the route.
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	ray.FilterDescendantsInstances = {}
	ray.RespectCanCollide = true
	local function standing(model: Instance, what: string, i: number)
		local base = baseOf(model)
		ray.FilterDescendantsInstances = { model }
		local gap = floorUnder(model, base, ray)
		if not gap or math.abs(gap) > FLOOR then
			note(`hall {i}: {what} {model.Name} at {math.round(base.X)}, {math.round(base.Y)}, {math.round(base.Z)} has no floor ({if gap then string.format("%.1f", gap) else "nothing"} below)`)
		end
	end
	local Halls = require(game:GetService("ReplicatedStorage").World.Halls)
	local function hallOf(instance: Instance): number?
		for i = 1, 12 do
			local hall = inHall(layer, i)
			if hall and instance:IsDescendantOf(hall) then
				return i
			end
		end
		local y = (if instance:IsA("Model") then instance:GetPivot().Position.Y else (instance :: BasePart).Position.Y)
		return Halls.at(layer, y)
	end
	for _, model in CollectionService:GetTagged("TaskItem") do
		local i = hallOf(model)
		if i and i > 1 then
			halls[i] = halls[i] or { pieces = {}, floating = {}, terminals = 0, items = 0, remnants = 0, scopes = 0, panels = 0, hatches = 0 }
			halls[i].items += 1
			standing(model, "task item", i)
		end
	end
	for _, model in CollectionService:GetTagged("Remnant") do
		local i = hallOf(model)
		if i and i > 1 then
			halls[i].remnants += 1
			standing(model, "remnant", i)
		end
	end
	for _, model in CollectionService:GetTagged("TaskPanel") do
		local i = model:GetAttribute("Chapter")
		if i and i > 1 and halls[i] then
			halls[i].panels += 1
			standing(model, "board", i)
		end
	end
	for i = 2, 12 do
		local hall = inHall(layer, i)
		if not hall then
			continue
		end
		halls[i] = halls[i] or { pieces = {}, floating = {}, terminals = 0, items = 0, remnants = 0, scopes = 0, panels = 0, hatches = 0 }
		for _, child in hall:GetDescendants() do
			if child.Name == "Terminal" and child:IsA("BasePart") then
				halls[i].terminals += 1
				ray.FilterDescendantsInstances = { child }
				local hit = workspace:Raycast(child.Position, Vector3.yAxis * -6, ray)
				if not hit or child.Position.Y - child.Size.Y / 2 - hit.Position.Y > FLOOR then
					note(`hall {i}: terminal at {math.round(child.Position.Y)} has no floor`)
				end
			elseif child.Name == "Lookout" then
				halls[i].scopes += 1
				standing(child, "scope", i)
			elseif child.Name:match("^Hatch") and child:IsA("Model") then
				halls[i].hatches += 1
				-- A hatch needs floor round it: look just outside each side of each leaf
				-- Measured round the leaves; the frame they rest on is what should be found
				local leaves = {}
				for _, part in child:GetChildren() do
					if part.Name == "HatchLeaf" or part.Name == "Glow" then
						table.insert(leaves, part)
					end
				end
				local holder = Instance.new("Model")
				for _, part in leaves do
					part:Clone().Parent = holder
				end
				local cframe, size = holder:GetBoundingBox()
				holder:Destroy()
				ray.FilterDescendantsInstances = leaves
				local missing = {}
				for _, side in { { 1, 0, "right" }, { -1, 0, "left" }, { 0, 1, "far" } } do
					local at = cframe * Vector3.new(side[1] * (size.X / 2 + 2), 3, side[2] * (size.Z / 2 + 2))
					local hit = workspace:Raycast(at, Vector3.yAxis * -10, ray)
					if not hit then
						table.insert(missing, side[3])
					end
				end
				if #missing > 0 then
					note(`hall {i}: hatch has no floor on its {table.concat(missing, ", ")} side`)
				end
			end
		end
	end

	-- 3 and 4 look for trim as well
	reveal(true)
	local onlySet = {}
	for _, entry in pieces do
		table.insert(onlySet, entry.piece)
	end
	local blocking = OverlapParams.new()
	blocking.FilterType = Enum.RaycastFilterType.Include
	blocking.FilterDescendantsInstances = onlySet

	-- 3. Set pieces standing up through a deck the route walks on, or in the way just over it
	for i = 2, 12 do
		local hall = inHall(layer, i)
		local count = 0
		local seen = {}
		for _, part in hall and hall:GetDescendants() or {} do
			if part:IsA("BasePart") and WALKED[part.Name] and part.Size.X > 4 and not part:FindFirstAncestor("Gate") then
				local top = part.Position.Y + part.Size.Y / 2
				local above = part.CFrame * CFrame.new(0, 3, 0)
				for _, other in workspace:GetPartBoundsInBox(above, Vector3.new(part.Size.X - 0.6, part.Size.Y + 6, part.Size.Z - 0.6), blocking) do
					if WELCOME[other.Name] or other.Transparency >= 1 or seen[other] then
						continue
					end
					local size = other.Size
					local extent = math.abs(other.CFrame.RightVector.Y) * size.X / 2 + math.abs(other.CFrame.UpVector.Y) * size.Y / 2
						+ math.abs(other.CFrame.LookVector.Y) * size.Z / 2
					local low, high = other.Position.Y - extent, other.Position.Y + extent
					local through = low < top - 0.2 and high > top + 0.5
					local over = low >= top - 0.2 and low < top + 6
					if through or over then
						seen[other] = true
						count += 1
						if count <= 4 then
							note(`hall {i}: {other.Name} in {other.Parent.Name} {if through then "stands through" else "hangs low over"} {part.Name} in {part.Parent.Name}`)
						end
					end
				end
			end
		end
		if count > 4 then
			note(`hall {i}: {count - 4} more pieces through or low over decks`)
		end
		task.wait()
	end

	-- 4. Dressing in the air a hop flies through: boxes along the line from take-off to landing, at body height
	local value = ServerStorage:FindFirstChild("RouteHops")
	local hops = if value then HttpService:JSONDecode(value.Value) else {}
	local function v(list): Vector3
		return Vector3.new(list[1], list[2], list[3])
	end
	for _, hop in hops do
		if hop.kind == "warren" or not hop.hall or hop.hall < 2 then
			continue
		end
		local points = { v(hop.from) }
		for _, list in { hop.pads or {}, hop.plates or {} } do
			for _, p in list do
				table.insert(points, v(p))
			end
		end
		table.insert(points, v(hop.to))
		local hits = {}
		for k = 1, #points - 1 do
			local a, b = points[k] + Vector3.yAxis * 4, points[k + 1] + Vector3.yAxis * 4
			local length = (b - a).Magnitude
			if length > 1 then
				for _, other in workspace:GetPartBoundsInBox(CFrame.lookAt((a + b) / 2, b), Vector3.new(4, 6, length), blocking) do
					if other.Transparency < 1 then
						hits[other.Name] = true
					end
				end
			end
		end
		local names = {}
		for name in hits do
			table.insert(names, name)
		end
		if #names > 0 then
			note(`hall {hop.hall}: {hop.kind} in {hop.place} flies through {table.concat(names, ", ")}`)
		end
	end
	-- 5. Lamps hanging in the fog: a glow (neon) with nothing solid within GLOW_NEAR of it. Builders are left out:
	-- built, they rest in a heap, and each client poses them on their walls while playing.
	local GLOW_NEAR = 1.5
	local solidNear = OverlapParams.new()
	solidNear.FilterType = Enum.RaycastFilterType.Exclude
	solidNear.FilterDescendantsInstances = CollectionService:GetTagged("Builder")
	for i = 2, 12 do
		local hall = inHall(layer, i)
		local loose = {}
		local count = 0
		for n, part in hall and hall:GetDescendants() or {} do
			local model = part:FindFirstAncestorWhichIsA("Model")
			if part:IsA("BasePart") and part.Material == Enum.Material.Neon and part.Transparency < 1
				and not (model and model:HasTag("Builder")) then
				local held = false
				for _, other in workspace:GetPartBoundsInBox(part.CFrame, part.Size + Vector3.one * GLOW_NEAR * 2, solidNear) do
					if other ~= part and other.Material ~= Enum.Material.Neon and other.Transparency < 0.5 then
						held = true
						break
					end
				end
				if not held then
					count += 1
					local owner = part.Parent and part.Parent.Name:gsub("%d+$", "") or "?"
					loose[owner] = (loose[owner] or 0) + 1
				end
			end
			if n % 2000 == 0 then
				task.wait()
			end
		end
		if count > 0 then
			local names = {}
			for owner, k in loose do
				table.insert(names, `{owner} {k}`)
			end
			table.sort(names)
			note(`hall {i}: {count} glows hang with nothing solid near ({table.concat(names, ", ")})`)
		end
	end
	reveal(false)

	-- The report
	local lines = {}
	for i = 2, 12 do
		local counts = halls[i]
		if counts then
			local names = {}
			for name, count in counts.pieces do
				table.insert(names, `{name} {count}`)
			end
			table.sort(names)
			table.insert(lines, `hall {i}: terminals {counts.terminals}, items {counts.items}, remnants {counts.remnants}, scopes {counts.scopes}, boards {counts.panels}, hatches {counts.hatches}; {table.concat(names, ", ")}`)
		end
	end
	table.insert(lines, `{#problems} problems`)
	for _, problem in problems do
		table.insert(lines, problem)
	end
	return { halls = halls, problems = problems }, table.concat(lines, "\n")
end

return setmetatable(Survey, {
	__call = function(_, layer: Instance)
		return survey(layer)
	end,
})
