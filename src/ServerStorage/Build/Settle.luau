-- Removes flicker from a finished map. Two faces pointing the same way in almost the same plane fight over
-- which is drawn, so the smaller part's face is moved until they are clearly apart.
local CLOSE = 0.12 -- studs; faces nearer than this flicker at a distance
local APART = 0.17
local MIN_AREA = 1
local PASSES = 6

local AXES = { "XVector", "YVector", "ZVector" }

local function faces(part: BasePart)
	local size = { part.Size.X, part.Size.Y, part.Size.Z }
	local cframe: any = part.CFrame
	local shape = if part:IsA("Part") then part.Shape else nil
	local list = {}
	local count = if shape == Enum.PartType.Ball then 0 elseif shape == Enum.PartType.Cylinder then 1 else 3
	for axis = 1, count do
		local second, third = axis % 3 + 1, (axis + 1) % 3 + 1
		local normal = cframe[AXES[axis]]
		for _, sign in { 1, -1 } do
			table.insert(list, {
				axis = axis, normal = normal * sign, centre = part.Position + normal * sign * size[axis] / 2,
				u = cframe[AXES[second]], v = cframe[AXES[third]], hu = size[second] / 2, hv = size[third] / 2,
			})
		end
	end
	return list
end

-- How much two rectangles in one plane overlap. Turned pairs are overestimated, which is the safe way round.
local function shared(a, b): number
	local offset = b.centre - a.centre
	local bu = math.abs(b.u:Dot(a.u)) * b.hu + math.abs(b.v:Dot(a.u)) * b.hv
	local bv = math.abs(b.u:Dot(a.v)) * b.hu + math.abs(b.v:Dot(a.v)) * b.hv
	local w = math.min(a.hu, offset:Dot(a.u) + bu) - math.max(-a.hu, offset:Dot(a.u) - bu)
	local h = math.min(a.hv, offset:Dot(a.v) + bv) - math.max(-a.hv, offset:Dot(a.v) - bv)
	return if w > 0.05 and h > 0.05 then w * h else 0
end

-- Moves one face of a part along its normal, leaving the other five where they are.
local function nudge(part: BasePart, face, distance: number)
	local size = { part.Size.X, part.Size.Y, part.Size.Z }
	if size[face.axis] + distance < 0.1 then
		part.CFrame += face.normal * distance
		return
	end
	size[face.axis] += distance
	part.Size = Vector3.new(size[1], size[2], size[3])
	part.CFrame += face.normal * distance / 2
end

local function volume(part: BasePart): number
	return part.Size.X * part.Size.Y * part.Size.Z
end

-- Returns how many flickering pairs are left, and the first few of them by name.
return function(layer: Instance): (number, string)
	local parts, order, hidden = {}, {}, {}
	for _, part in layer:GetDescendants() do
		local model = part:IsA("BasePart") and part:FindFirstAncestorWhichIsA("Model")
		if model and part.Transparency < 1 and not model:HasTag("Builder") then
			table.insert(parts, part)
			order[part] = #parts
			if not part.CanQuery then -- trim is invisible to the search below
				part.CanQuery = true
				table.insert(hidden, part)
			end
		end
	end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { layer }
	local left, names = 0, {}
	for _ = 1, PASSES do
		left, names = 0, {}
		task.wait()
		for index, part in parts do
			if index % 300 == 0 then
				task.wait()
			end
			for _, other in workspace:GetPartBoundsInBox(part.CFrame, part.Size + Vector3.one * 0.3, params) do
				if not order[other] or order[other] <= index then
					continue
				end
				local small, big = part, other
				if volume(small) > volume(big) then
					small, big = big, small
				end
				for _, a in faces(small) do
					for _, b in faces(big) do
						local gap = (a.centre - b.centre):Dot(b.normal) -- above zero: the small part stands proud
						if a.normal:Dot(b.normal) > 0.9999 and math.abs(gap) < CLOSE and shared(a, b) > MIN_AREA then
							left += 1
							if #names < 6 then
								table.insert(names, `{small.Name}+{big.Name} in {small.Parent.Name}`)
							end
							nudge(small, a, if gap > 0.02 then APART - gap else -APART - gap)
							break
						end
					end
				end
			end
		end
		if left == 0 then
			break
		end
	end
	for _, part in hidden do
		part.CanQuery = false
	end
	return left, table.concat(names, ", ")
end
