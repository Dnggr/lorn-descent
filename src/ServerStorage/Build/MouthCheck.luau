-- Checks the built Mouth (workspace.Proof) against its table (Build/MouthWays), in Edit:
--   every place to stand is built where the table says, and every hold, with the Hook attribute;
--   every edge proves with Movement/Reach, and the body's flight along it passes through nothing that was built
--     (the table's own boxes are checked by Reach; this finds the rest: brackets, cables' blocks, columns, walls);
--   the wall run along is a wall the run takes (collides, not marked NoWallRun);
--   from the apron's edge, each way's first piece can be seen.
-- Returns a list of problems (empty when all is well) and a summary.
-- Run: require(game.ServerStorage.Build.MouthCheck)()
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Reach = require(ReplicatedStorage.Movement.Reach)
local W = require(script.Parent.MouthWays)

local BODY = 1.2

return function()
	local proof = workspace:FindFirstChild("Proof")
	if not proof then
		return { "the Mouth is not built" }, ""
	end
	local problems = {}
	local origin = W.ORIGIN
	local stands, holds = {}, {}
	for _, part in proof:GetDescendants() do
		if part:IsA("BasePart") then
			local name = part:GetAttribute("Stand")
			if name then
				stands[name] = part
			end
			if part:GetAttribute("Hook") then
				holds[string.gsub(part.Name, "^Hold", "")] = part
			end
		end
	end
	for name, stand in W.stands do
		local part = stands[name]
		if not part then
			table.insert(problems, `{name}: not built`)
		elseif (part.Position - (origin + stand.cf.Position)).Magnitude > 0.05 or (part.Size - stand.size).Magnitude > 0.05 then
			table.insert(problems, `{name}: built away from where the table puts it`)
		end
	end
	for name, hold in W.holds do
		local part = holds[name]
		if not part then
			table.insert(problems, `hold {name}: not built`)
		elseif (part.Position - (origin + hold.at)).Magnitude > 0.05 then
			table.insert(problems, `hold {name}: built away from where the table puts it`)
		end
	end

	-- Flights through what was built
	local flights, points = 0, 0
	for _, edge in W.edges do
		local ok, why, facts = W.prove(edge, Reach)
		local label = `{edge.way} {edge.from} to {edge.to} ({edge.kind})`
		if not ok then
			table.insert(problems, `{label}: {why}`)
			continue
		end
		if not facts or not facts.path then
			continue
		end
		flights += 1
		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local skip = { stands[edge.from], stands[edge.to] }
		if edge.hold and holds[edge.hold] then
			table.insert(skip, holds[edge.hold])
		end
		params.FilterDescendantsInstances = skip
		params.RespectCanCollide = true
		for i = 1, #facts.path, 2 do
			local p = origin + facts.path[i]
			points += 1
			local hit = workspace:GetPartBoundsInRadius(p, BODY, params)
			if #hit > 0 then
				table.insert(problems, `{label}: the flight passes through {hit[1].Name} at {math.floor(facts.path[i].Y)}`)
				break
			end
		end
	end

	-- The walls run along
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	for _, edge in W.edges do
		if edge.kind == "wallrun" then
			local from = origin + edge.start
			local hit = workspace:Raycast(from, -edge.normal * 4, params)
			if not hit then
				table.insert(problems, `{edge.from} to {edge.to}: no wall beside the run`)
			elseif hit.Instance:GetAttribute("NoWallRun") then
				table.insert(problems, `{edge.from} to {edge.to}: the wall is too smooth to run`)
			end
		end
	end

	-- Stages 2 and 3: from the eye of someone at each take-off, the place the way comes down on can be seen (rays to points
	-- round where it comes down; the stand itself, or the hold it is reached by, must be hit by some of them)
	local looked, blind = 0, 0
	for _, edge in W.edges do
		local from, to = W.stands[edge.from], W.stands[edge.to]
		if not ((to.stage or 1) >= 2 and edge.kind ~= "run" and edge.kind ~= "slide") then
			continue
		end
		local goal = edge.aim or (edge.hold and W.holds[edge.hold].at) or to.cf.Position
		local lip = if edge.start then edge.start else Reach.lip(from, goal)
		local eye = origin + lip + Vector3.new(0, 5.5, 0)
		local half = to.size / 2
		local centre = to.cf:PointToObjectSpace(goal)
		local count = 0
		for _, fx in { -0.6, 0, 0.6 } do
			for _, fz in { -0.6, 0, 0.6 } do
				local x = math.clamp(centre.X + fx * math.min(half.X, 20), -half.X * 0.9, half.X * 0.9)
				local z = math.clamp(centre.Z + fz * math.min(half.Z, 20), -half.Z * 0.9, half.Z * 0.9)
				local point = origin + (to.cf * Vector3.new(x, half.Y, z)) + Vector3.new(0, 1, 0)
				local hit = workspace:Raycast(eye, point - eye, params)
				if not hit or hit.Instance == stands[edge.to] then
					count += 1
				end
			end
		end
		looked += 1
		if count == 0 then
			blind += 1
			table.insert(problems, `{edge.way} {edge.from} to {edge.to}: cannot be seen from where it is left`)
		end
	end

	-- Stage 4's slides: a chute steep enough to slide on ends at a speed no run-out of a few studs takes off. Where one
	-- is run off onto the next place, either there is 30 of that place ahead of the chute's foot, or something solid
	-- across it before its edge (a cabinet, a screen, a valve house) that stops the slide.
	local slides, stopped = 0, 0
	for _, edge in W.edges do
		local from, to = W.stands[edge.from], W.stands[edge.to]
		if edge.kind ~= "run" or not from.lean or (from.stage or 1) < 4 or from.cf.LookVector.Y > -0.34 then
			continue
		end
		slides += 1
		local look = from.cf.LookVector
		local ahead = Vector3.new(look.X, 0, look.Z).Unit
		local foot = from.cf.Position + look * (from.size.Z / 2) + from.cf.UpVector * (from.size.Y / 2)
		local run = 0
		local half = to.size / 2
		while run < 30 do
			local l = to.cf:PointToObjectSpace(foot + ahead * (run + 1))
			if math.abs(l.X) > half.X or math.abs(l.Z) > half.Z then
				break
			end
			run += 1
		end
		if run >= 30 then
			stopped += 1
			continue
		end
		-- (or the place goes on into another that carries the slide on: the next chute or flight down)
		local beyond = foot + ahead * (run + 2)
		local carried = false
		for name, other in W.stands do
			local l = other.cf:PointToObjectSpace(beyond)
			if name ~= edge.from and name ~= edge.to and math.abs(l.X) <= other.size.X / 2 and math.abs(l.Z) <= other.size.Z / 2
				and l.Y <= other.size.Y / 2 + 1 and l.Y >= other.size.Y / 2 - 4 then
				carried = true
			end
		end
		local hit = workspace:Raycast(origin + foot + Vector3.new(0, 3, 0), ahead * (run + 3), params)
		if carried or (hit and hit.Instance ~= stands[edge.to]) then
			stopped += 1
		else
			table.insert(problems, `{edge.way} {edge.from} to {edge.to}: a slide off it runs {run} and off the edge, nothing to stop it`)
		end
	end

	-- Stage 4's places: room to stand on them (rays up from points on each top; a few may meet a post or a machine)
	local roomy, cramped = 0, 0
	for name, stand in W.stands do
		if (stand.stage or 1) < 4 then
			continue
		end
		local half = stand.size / 2
		local total, blocked = 0, 0
		for _, fx in { -0.8, -0.4, 0, 0.4, 0.8 } do
			for _, fz in { -0.8, -0.4, 0, 0.4, 0.8 } do
				local p = origin + (stand.cf * Vector3.new(fx * half.X, half.Y + 0.5, fz * half.Z))
				total += 1
				if workspace:Raycast(p, Vector3.new(0, 6.5, 0), params) then
					blocked += 1
				end
			end
		end
		if blocked > total * 0.25 then
			cramped += 1
			table.insert(problems, `{name}: no room to stand over {blocked} of {total} points`)
		else
			roomy += 1
		end
	end

	-- Every chute, stair and ramp run down its length: a body run down its middle meets nothing that was built (played:
	-- a hanger stood up through the cable chute's middle and stopped a body run down it; this found two more hangers and
	-- a leg through the second penstock). A thin ball the body's height down the middle, against the parts' own shapes:
	-- what is more than half a stud off the middle is brushed past (played: the pump stair's lift post, that far off it,
	-- nudged a body a stud aside and no more).
	local leans, clearLeans = 0, 0
	local ball = Instance.new("Part")
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.one * 1
	ball.Anchored, ball.CanCollide, ball.CanTouch, ball.CanQuery = true, false, false, false
	ball.Parent = workspace
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Include
	overlap.FilterDescendantsInstances = { proof }
	overlap.RespectCanCollide = true
	for name, stand in W.stands do
		if not stand.lean then
			continue
		end
		leans += 1
		local half = stand.size / 2
		local found = nil
		for fz = -0.9, 0.91, 0.05 do
			for _, x in { 0 } do
				local p = origin + stand.cf * Vector3.new(x, half.Y, fz * half.Z)
				for _, h in { 2, 3, 4.5 } do
					ball.Position = p + Vector3.new(0, h, 0)
					for _, part in workspace:GetPartsInPart(ball, overlap) do
						-- (the table's own places are Reach's to judge, by Reach.headroom: where a lean starts on or
						-- under the floor it is run onto from, the body is on that floor)
						if part ~= stands[name] and not part:GetAttribute("Stand") then
							found = string.format("%s at %.0f, %.0f, %.0f", part.Name, p.X - origin.X, p.Y, p.Z)
							break
						end
					end
					if found then break end
				end
				if found then break end
			end
			if found then break end
		end
		if found then
			table.insert(problems, `{name}: run down it, a body meets {found}`)
		else
			clearLeans += 1
		end
	end
	ball:Destroy()

	-- What can be seen from the edge: rays to points on each first piece's top
	local eye = origin + W.EDGE_EYE
	local seen = {}
	for way, name in W.FIRST do
		local stand = W.stands[name]
		local half = stand.size / 2
		local count = 0
		for _, fx in { -0.8, -0.4, 0, 0.4, 0.8 } do
			for _, fz in { -0.8, -0.4, 0, 0.4, 0.8 } do
				local point = origin + (stand.cf * Vector3.new(fx * half.X, half.Y, fz * half.Z))
				local hit = workspace:Raycast(eye, (point - eye) * 1.01, params)
				if hit and hit.Instance == stands[name] then
					count += 1
				end
			end
		end
		seen[way] = count
		if count == 0 then
			table.insert(problems, `way {way}: its first piece ({name}) cannot be seen from the edge`)
		end
	end
	local summary = string.format("%d edges, %d flights (%d points) clear of what was built; seen from the edge (of 25 points): A %d, B %d, C %d, D %d; later landings seen from their take-offs: %d of %d; stage 4 slides stopped: %d of %d; stage 4 places with room: %d of %d; leans run down clear: %d of %d",
		#W.edges, flights, points, seen.A or 0, seen.B or 0, seen.C or 0, seen.D or 0, looked - blind, looked, stopped, slides,
		roomy, roomy + cramped, clearLeans, leans)
	return problems, summary
end
