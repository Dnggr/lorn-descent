-- Everyone else's body: posed, wearing the launcher, with rope and sparks, from what their games send. Client only.
-- A character can be loaded, unloaded and loaded again as it comes and goes in the distance.
local Body = require(script.Parent.Body)
local Effects = require(script.Parent.Effects)

local Others = {}

local list = {} -- key -> entry

local function build(entry)
	local character = entry.character
	if not (character:FindFirstChild("HumanoidRootPart") and character:FindFirstChild("RightLowerArm") and character:FindFirstChild("UpperTorso")) then
		return
	end
	entry.root = character.HumanoidRootPart
	entry.body = Body.new(character, false)
	entry.effects = Effects.new(character, entry.body.muzzle, false)
end

local function unbuild(entry)
	if entry.body then
		entry.body:destroy()
		pcall(entry.effects.destroy, entry.effects)
		entry.body, entry.effects, entry.root = nil, nil, nil
	end
	if entry.rope then
		entry.rope:Destroy()
		entry.rope = nil
	end
end

function Others.add(key: any, character: Model)
	Others.remove(key)
	list[key] = {
		character = character, phase = 0, hook = nil,
		input = { state = "Ground", speed = 0, low = false, rise = 0, wall = 0, phase = 0 },
	}
end

function Others.remove(key: any)
	local entry = list[key]
	if entry then
		unbuild(entry)
		list[key] = nil
	end
end

function Others.pose(key: any, input, hook: Vector3?)
	local entry = list[key]
	if entry then
		entry.input, entry.hook = input, hook
	end
end

function Others.event(key: any, name: string, amount: number?)
	local entry = list[key]
	if entry and entry.effects then
		entry.effects:event(name, amount, entry.hook)
	end
end

-- Where another player's body is, if it is loaded and drawn.
function Others.where(key: any): Vector3?
	local entry = list[key]
	return if entry and entry.body and entry.root then entry.root.Position else nil
end

-- Every drawn body, for the sounds they make: { key, position, state, speed }.
function Others.heard(): { { key: any, position: Vector3, state: string, speed: number } }
	local out = {}
	for key, entry in list do
		if entry.body and entry.root then
			table.insert(out, { key = key, position = entry.root.Position, state = entry.input.state, speed = entry.input.speed })
		end
	end
	return out
end

local function rope(entry)
	local hook, muzzle = entry.hook, entry.body.muzzle
	if not hook or not muzzle then
		if entry.rope then
			entry.rope:Destroy()
			entry.rope = nil
		end
		return
	end
	local part = entry.rope
	if not part then
		part = Instance.new("Part")
		part.Name = "OtherHook"
		part.Size = Vector3.new(0.5, 0.5, 0.5)
		part.Color = Color3.new(0.9, 0.9, 0.9)
		part.Material = Enum.Material.Metal
		part.Anchored = true
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		local to = Instance.new("Attachment")
		to.Parent = part
		local line = Instance.new("Beam")
		line.Attachment0, line.Attachment1 = muzzle, to
		line.Width0, line.Width1 = 0.05, 0.09
		line.FaceCamera = true
		line.LightInfluence = 0
		line.Color = ColorSequence.new(Color3.new(0.85, 0.88, 0.9))
		line.Parent = part
		part.Parent = workspace
		entry.rope = part
	end
	part.Position = hook
end

-- Call before the physics step.
function Others.step(dt: number)
	for _, entry in list do
		local loaded = entry.character.Parent ~= nil and entry.character:FindFirstChild("HumanoidRootPart") ~= nil
		if entry.body and (not loaded or entry.root.Parent == nil) then
			unbuild(entry)
		end
		if not loaded then
			continue
		end
		if not entry.body then
			build(entry)
			if not entry.body then
				continue
			end
		end
		local input = entry.input
		if input.state == "Ground" or input.state == "WallRun" then
			entry.phase += input.speed * dt / 7 * math.pi
		end
		input.phase = entry.phase
		local shoulder = entry.character:FindFirstChild("RightUpperArm")
		input.aim = if entry.hook and shoulder
			then entry.root.CFrame:VectorToObjectSpace((entry.hook - shoulder.Position).Unit)
			else nil
		entry.body:update(dt, input)
		entry.effects:step(input)
		rope(entry)
	end
end

return Others
