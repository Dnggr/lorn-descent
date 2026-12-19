-- Only lamps near the camera cast light. Further off the glowing part alone reads as a lamp, and costs nothing.
-- The nearest few also throw shadows, and the nearer ones show as a cone of light in the haze: see World/Lamps.
-- Under the shaft there is no sun either, so nothing there needs the sun's shadows.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")

local World = ReplicatedStorage:WaitForChild("World")
local Chapters = require(World:WaitForChild("Chapters"))
local Lamps = require(World:WaitForChild("Lamps"))
local layer = workspace:WaitForChild("LayerOne")

local BASE, PER_RANGE = 130, 3.2 -- wide lights are seen from further away
local PER_FRAME = 40
local CHOOSE_EVERY = 0.25
local STUDIO = RunService:IsStudio()
local JUDGE_EVERY = 0.5 -- often, so that turning to a slow view gives up a shadow before it is felt
local WINDOW = 45 -- frames judged each time: the last third of a second at 150 a second, more at 60

-- How many lamps throw shadows is settled by how long the graphics card takes: see Lamps.budget
local allowed = 1
local frames: { number } = {}
local calm = 0 -- seconds since the number of shadows or the lens last changed
local holdOff, added, heldAt = Lamps.ADD_AFTER, false, Vector3.zero -- see Lamps.patience; somewhere new starts afresh
local AFRESH = 200
local sunShadows = true -- whether the sun throws shadows where there is sun (Lamps.sun)
workspace:SetAttribute("ShadowLamps", allowed)

local lights, slots = {}, {}
local close = {} -- lamps near enough to be worth choosing between
local shadowed = {} -- light -> true
local function add(light: Instance)
	if light:IsA("PointLight") and not slots[light] then
		table.insert(lights, light)
		slots[light] = #lights
	end
end
local function remove(light: Instance)
	local slot = slots[light]
	if slot then
		local last = lights[#lights]
		lights[slot], slots[last] = last, slot
		lights[#lights], slots[light] = nil, nil
		close[light], shadowed[light] = nil, nil
	end
end
-- The map's lamps, and the Mouth's (Build/Proof). A lamp whose bulb has the attribute Blink (seconds) is a warning
-- light still turning over: on and off, the bulb with it.
local blinkers = {}
local function watch(model: Instance)
	model.DescendantAdded:Connect(add)
	model.DescendantRemoving:Connect(remove)
	for _, light in model:GetDescendants() do
		add(light)
		if light:IsA("PointLight") and light.Parent and light.Parent:GetAttribute("Blink") then
			table.insert(blinkers, { light = light, bulb = light.Parent, every = light.Parent:GetAttribute("Blink"), color = light.Parent.Color })
		elseif light:IsA("BasePart") and light:GetAttribute("Blink") and not light:FindFirstChildOfClass("PointLight") then
			-- a beacon with no light of its own: only its lens turns over
			table.insert(blinkers, { bulb = light, every = light:GetAttribute("Blink"), color = light.Color })
		end
	end
end
watch(layer)
task.spawn(function()
	local proof = workspace:WaitForChild("Proof", 30)
	if proof then
		watch(proof)
	end
end)

-- A cone of lit haze under a lamp: two points and a beam that widens and fades
local shafts = {}
for index = 1, Lamps.SHAFTS do
	local part = Instance.new("Part")
	part.Name = "LampShaft"
	part.Size = Vector3.one
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	local top, bottom = Instance.new("Attachment"), Instance.new("Attachment")
	bottom.Position = Vector3.new(0, -34, 0)
	top.Parent, bottom.Parent = part, part
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = top, bottom
	beam.Width0, beam.Width1 = 2.2, 20
	beam.FaceCamera = true
	beam.LightEmission, beam.LightInfluence = 1, 0
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.86), NumberSequenceKeypoint.new(0.5, 0.94), NumberSequenceKeypoint.new(1, 1),
	})
	-- A soft texture across it, as the searchlights have: a plain beam is a flat quad whose sides show as hard edges
	beam.Texture = "rbxasset://textures/particles/smoke_main.dds"
	beam.TextureMode, beam.TextureLength, beam.TextureSpeed = Enum.TextureMode.Stretch, 1, 0
	beam.Enabled = false
	beam.Parent = part
	part.Parent = workspace
	shafts[index] = { part = part, beam = beam, light = nil }
end

local function choose(eye: Vector3, sunlit: boolean)
	local list, distances, was = {}, {}, {}
	for light in close do
		local holder = light.Parent
		if holder and light.Enabled then
			table.insert(list, light)
			table.insert(distances, (holder.Position - eye).Magnitude)
			was[#list] = shadowed[light] == true
		end
	end
	local now = Lamps.nearest(distances, allowed, Lamps.SHADOW_REACH, was)
	for index, light in list do
		local on = now[index] == true
		if light.Shadows ~= on then
			light.Shadows = on
		end
		shadowed[light] = if on then true else nil
	end
	-- Shafts: only real lamps, not the small glows on machinery
	local lamps, far, had = {}, {}, {}
	local showing = {}
	for _, shaft in shafts do
		if shaft.light then
			showing[shaft.light] = true
		end
	end
	for index, light in list do
		if light.Range >= 40 and light.Parent.Size.Magnitude < 12 then
			table.insert(lamps, light)
			table.insert(far, distances[index])
			had[#lamps] = showing[light] == true
		end
	end
	local lit = Lamps.nearest(far, Lamps.SHAFTS, Lamps.SHAFT_REACH, had)
	local wanted = {}
	for index, light in lamps do
		if lit[index] then
			wanted[light] = true
		end
	end
	local free = {}
	for _, shaft in shafts do
		if shaft.light and wanted[shaft.light] then
			wanted[shaft.light] = nil -- already has one
		else
			shaft.light = nil
			table.insert(free, shaft)
		end
	end
	for light in wanted do
		local shaft = table.remove(free)
		shaft.light = light
		shaft.part.Position = light.Parent.Position
		shaft.beam.Color = ColorSequence.new(light.Color)
	end
	for _, shaft in shafts do
		-- In sunlight a cone of lit haze is lost against the sky, and its edges show: none above the lid
		shaft.beam.Enabled = shaft.light ~= nil and not sunlit
	end
end

-- In the Mouth (Chapters.proof) the air is thick enough that a lamp's pool further off than this is lost in it while
-- it still costs the frame; its bulb goes on glowing
local MOUTH_BASE, MOUTH_PER_RANGE = 60, 2.2

local at, sinceChoice, sinceJudged = 0, 0, 0
RunService.Heartbeat:Connect(function(dt: number)
	local eye = workspace.CurrentCamera.CFrame.Position
	local mouth = Chapters.inProof(eye)
	for _ = 1, math.min(PER_FRAME, #lights) do
		at = at % #lights + 1
		local light = lights[at]
		local distance = (light.Parent.Position - eye).Magnitude
		local near = if mouth then distance < MOUTH_BASE + light.Range * MOUTH_PER_RANGE else distance < BASE + light.Range * PER_RANGE
		if light.Enabled ~= near then
			light.Enabled = near
		end
		if distance < Lamps.SHAFT_REACH + 30 then
			close[light] = true
		elseif close[light] then
			close[light] = nil
			if shadowed[light] then
				light.Shadows = false
				shadowed[light] = nil
			end
		end
	end
	local took = Lamps.graphicsTime(Stats)
	if took then
		table.insert(frames, took)
		if #frames > WINDOW then
			table.remove(frames, 1)
		end
	end
	sinceJudged += dt
	calm += dt
	-- For measuring only (tools/measure.luau): in Studio, workspace's PinShadows holds that many shadow lamps, the
	-- sun's shadows and the lens off, so a cost added to a hall shows in the frame time instead of in shadows given up
	local pin = STUDIO and workspace:GetAttribute("PinShadows")
	if type(pin) == "number" then
		sunShadows = false -- on the roof the sun's shadows would come and go with the budget, so they are held off too
		if allowed ~= pin or Chapters.lens then
			allowed, Chapters.lens, calm = pin, false, 0
			workspace:SetAttribute("ShadowLamps", allowed)
		end
		sinceJudged = 0
	end
	if sinceJudged >= JUDGE_EVERY and #frames >= 10 then
		sinceJudged = 0
		local mean, high = Lamps.spread(frames)
		local lens = Lamps.blur(Chapters.lens, allowed, mean, high, calm)
		-- the lens goes first: only with it off is a shadow given up
		if (eye - heldAt).Magnitude > AFRESH then
			holdOff = Lamps.ADD_AFTER
		end
		local now = if Chapters.lens and not lens then allowed else Lamps.budget(allowed, mean, high, calm, holdOff)
		-- Where there is sun, its shadows are the last thing given up (Lamps.sun)
		if eye.Y > Chapters.lid - 100 then
			local keep = Lamps.sun(sunShadows, now, mean, high, calm)
			if keep ~= sunShadows then
				sunShadows, calm = keep, 0
				table.clear(frames)
			end
			if not sunShadows then
				now = math.min(now, allowed) -- the sun's come back before any lamp's
			end
		end
		if now < allowed and added then
			holdOff, heldAt = Lamps.patience(holdOff, calm), eye
		end
		if now ~= allowed or lens ~= Chapters.lens then
			added = now > allowed
			allowed, Chapters.lens, calm = now, lens, 0
			table.clear(frames) -- judge the new number on frames drawn with it
			workspace:SetAttribute("ShadowLamps", allowed)
		end
	end
	for _, blinker in blinkers do
		local on = (os.clock() % (blinker.every * 2)) < blinker.every
		if blinker.light then
			blinker.light.Brightness = if on then 3.2 else 0
		end
		blinker.bulb.Color = if on then blinker.color else blinker.color:Lerp(Color3.new(), 0.85)
	end
	sinceChoice += dt
	if sinceChoice >= CHOOSE_EVERY then
		sinceChoice = 0
		choose(eye, eye.Y > Chapters.lid - 100)
	end
	local sun = eye.Y > Chapters.lid - 100 and sunShadows
	if Lighting.GlobalShadows ~= sun then
		Lighting.GlobalShadows = sun
	end
end)
