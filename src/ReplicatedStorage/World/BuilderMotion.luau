-- Walks the Builders. Everything is worked out from shared server time, so every player sees the
-- same pose without any network traffic. Hooking one annoys it; hold on too long and it shakes you off.
local CollectionService = game:GetService("CollectionService")

local CALM = Color3.fromRGB(255, 244, 214)
local ANGRY = Color3.fromRGB(255, 40, 30)
local PATIENCE = 6 -- seconds a Builder tolerates a hook
local VIEW_DISTANCE = 1100

local BuilderMotion = {}
local anger = {} -- model -> seconds hooked

-- Where a leg's knee goes, bending toward bendDir.
function BuilderMotion.knee(hip: Vector3, foot: Vector3, upper: number, lower: number, bendDir: Vector3): Vector3
	local span = foot - hip
	local distance = math.clamp(span.Magnitude, math.abs(upper - lower) + 0.01, upper + lower - 0.01)
	local along = (upper * upper - lower * lower + distance * distance) / (2 * distance)
	local height = math.sqrt(math.max(upper * upper - along * along, 0))
	local dir = span.Unit
	local side = bendDir - dir * bendDir:Dot(dir)
	side = if side.Magnitude > 1e-3 then side.Unit else Vector3.yAxis
	return hip + dir * along + side * height
end

-- A foot stays planted for most of each stride, then swings forward. Returns its place and lift (0-1).
function BuilderMotion.foot(travel: number, stride: number, phase: number): (number, number)
	local p = travel / stride + phase
	local whole, part = math.floor(p), p % 1
	local swing = math.clamp((part - 0.7) / 0.3, 0, 1)
	local eased = swing * swing * (3 - 2 * swing)
	return (whole + eased - phase + 0.5) * stride, math.sin(swing * math.pi)
end

-- Back-and-forth position on a path of this length, centred on zero.
function BuilderMotion.travel(time: number, speed: number, length: number): number
	local at = (time * speed) % (length * 2)
	return (if at > length then length * 2 - at else at) - length / 2
end

local function segment(from: Vector3, to: Vector3): CFrame
	return CFrame.lookAt((from + to) / 2, to)
end

local function pose(model: Model, time: number, shaking: number)
	local surface = model:GetAttribute("Surface")
	local scale, length, speed = model:GetAttribute("Scale"), model:GetAttribute("Length"), model:GetAttribute("Speed")
	local travel = BuilderMotion.travel(time, speed, length)
	local heading = if BuilderMotion.travel(time + 0.05, speed, length) >= travel then 1 else -1
	local sway = math.sin(time * 1.7) * 1.2 * scale
	local rattle = math.sin(time * 47) * shaking * 2.5 * scale
	local body = surface * CFrame.new(rattle, 40 * scale + sway, -travel) * CFrame.Angles(0, 0, math.sin(time * 0.9) * 0.04)

	local parts, frames = {}, {}
	local function put(name: string, frame: CFrame)
		local part = model:FindFirstChild(name)
		if part then
			table.insert(parts, part)
			table.insert(frames, frame)
		end
	end
	put("Body", body)
	put("Belly", body * CFrame.new(0, -9.2 * scale, 0))
	local head = body * CFrame.new(0, -3 * scale, -heading * 33 * scale) * CFrame.Angles(0, math.sin(time * 0.4) * 0.35, 0)
	put("Head", head)
	for i = 1, 3 do
		put("Eye" .. i, head * CFrame.new((i - 2) * 6 * scale, scale, -heading * 8.4 * scale))
	end
	for i = 1, 6 do
		local side = if i % 2 == 0 then 1 else -1
		local row = math.ceil(i / 2) - 2 -- -1, 0, 1 along the body
		local footAt, lift = BuilderMotion.foot(travel, 26 * scale, (i * 0.5 + row * 0.17) % 1)
		local hip = body * Vector3.new(side * 16 * scale, -2 * scale, row * 20 * scale)
		local foot = surface * Vector3.new(side * (46 - math.abs(row) * 6) * scale, lift * 14 * scale, -footAt + row * 34 * scale)
		local knee = BuilderMotion.knee(hip, foot, 44 * scale, 58 * scale, surface.YVector)
		put("Upper" .. i, segment(hip, knee))
		put("Lower" .. i, segment(knee, foot))
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Poses every Builder in view. hookedPart is what the player's hook is holding, if anything.
-- Returns true on the frame a Builder throws the player off.
function BuilderMotion.update(dt: number, viewer: Vector3, hookedPart: BasePart?): boolean
	local time = workspace:GetServerTimeNow() % 100000
	local thrown = false
	for _, model in CollectionService:GetTagged("Builder") do
		local surface = model:GetAttribute("Surface")
		if not surface or not model:IsDescendantOf(workspace) then
			continue
		end
		local held = hookedPart ~= nil and hookedPart:IsDescendantOf(model)
		local before = anger[model] or 0
		local now = if held then before + dt else math.max(before - dt * 2, 0)
		if now >= PATIENCE then
			thrown = true
			now = PATIENCE * 0.6
		end
		anger[model] = now
		local mood = math.clamp(now / PATIENCE, 0, 1)
		if now ~= before then
			for i = 1, 3 do
				local eye = model:FindFirstChild("Eye" .. i)
				if eye then
					eye.Color = CALM:Lerp(ANGRY, math.min(mood * 2, 1))
				end
			end
		end
		if (surface.Position - viewer).Magnitude < VIEW_DISTANCE then
			pose(model, time, mood)
		end
	end
	return thrown
end

return BuilderMotion
