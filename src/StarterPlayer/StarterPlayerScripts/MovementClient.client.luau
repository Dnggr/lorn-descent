-- Runs the movement controller for the local character, plus camera feel, sound, checkpoints and respawning.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Movement = ReplicatedStorage:WaitForChild("Movement")
local Body = require(Movement:WaitForChild("Body"))
local C = require(Movement:WaitForChild("Config"))
local Effects = require(Movement:WaitForChild("Effects"))
local Flow = require(Movement:WaitForChild("Flow"))
local Foley = require(Movement:WaitForChild("Foley"))
local Controller = require(Movement:WaitForChild("Controller"))
local Controls = require(Movement:WaitForChild("Controls"))
local Hud = require(Movement:WaitForChild("Hud"))
local Inputs = require(Movement:WaitForChild("Inputs"))
local Motion = require(Movement:WaitForChild("Motion"))
local Tutor = require(Movement:WaitForChild("Tutor"))
local Wire = require(Movement:WaitForChild("Wire"))
local World = ReplicatedStorage:WaitForChild("World")
local BuilderMotion = require(World:WaitForChild("BuilderMotion"))
local Chapters = require(World:WaitForChild("Chapters"))
local Movers = require(World:WaitForChild("Movers"))
local Readout = require(World:WaitForChild("Readout"))
local Shake = require(World:WaitForChild("Shake"))
local Timing = require(World:WaitForChild("Timing"))
local Soundscape = require(World:WaitForChild("Soundscape"))
local remotes = ReplicatedStorage:WaitForChild("ProgressRemotes")
local bodyRemotes = ReplicatedStorage:WaitForChild("BodyRemotes")
local SEND_EVERY = 1 / 12 -- how often the others are told how this body is held

local BASE_FOV = 78
local EYE_AHEAD = 0.85

local player = Players.LocalPlayer
local actions = Inputs.create()
local hud = Hud.create()
local sound = Soundscape.create()
local tutor = Tutor.new(hud, remotes:WaitForChild("Learned"))
-- How this player runs and holds the hook: one table, shared with every controller and the tutor
local controls = Controls.new()
tutor.controls = controls
local controller = nil
local body, effects = nil, nil
local phase = 0 -- of the stride, for the body and the sway of the eye
local sendIn, nextRattle = 0, 0

-- Tells the other players something happened to this body, if there are any.
local function announce(name: string, amount: number?)
	if #Players:GetPlayers() > 1 then
		bodyRemotes.Happened:FireServer(name, amount)
	end
end
local checkpoint: Vector3? = nil
local deepest = 0
local askedAt = 0 -- when the server was last told about a pad; it says what it kept on the player's "Saved"
local progressKnown = false -- until the save is read, a pad may be one this player reached long ago
local deaths = 0 -- this session's; kept on the player's "Deaths" attribute for whatever shows it
local stride = 0
local nextDistantNoise = 12
local trembling = false
local holdY = math.huge -- where a fall is counted from; see Motion.voidFall
local roll, fov, headOffset, dip, bob = 0, BASE_FOV, 0, 0, 0
local pinch, pinchHold = 0, 0 -- degrees the view narrows when the rope catches
local caughtAt = 0 -- a rope reeled out catches again and again: one thrum at a time
local falling = 0 -- how far a long fall has built up, 0 to 1 (Foley.fall)
local chain = Flow.new() -- moves linked; its longest in this descent is kept on the player's "LongestChain"
local lastState = "Air"
local known = "" -- the settings the server already holds ("run hook press hints"): a change back to them is not sent

-- A move that may link a chain (Movement/Flow): a soft tone a little higher each time, and the count from the third.
local function linked(kind: string, amount: number)
	local link = Flow.linkOf(kind, amount)
	local count = if link then Flow.link(chain, link) else nil
	if not count then
		return
	end
	if count >= 2 then
		sound.play("Link", 1, Flow.pitch(count))
	end
	if Flow.shown(count) then
		hud.chain(count)
	end
	if chain.longest ~= player:GetAttribute("LongestChain") then
		player:SetAttribute("LongestChain", chain.longest)
	end
end

local function spawnPoint(part: BasePart): Vector3
	return part.Position + Vector3.yAxis * (part.Size.Y / 2 + 4)
end

-- The floor at a distant checkpoint may still be streaming in, so hold the player until it exists.
local function settle(target, position: Vector3)
	target:teleport(position)
	target.root.Anchored = true
	local waited = 0
	while waited < 8 and not workspace:Raycast(position, Vector3.yAxis * -12, target.params) do
		waited += task.wait()
	end
	target.root.Anchored = false
	target:teleport(position)
	holdY = math.huge -- a fall is counted from here, not from wherever the player was before
end

local function respawn(target)
	hud.fade(0, 0.25)
	if target == controller and checkpoint then
		settle(target, checkpoint)
	end
	hud.fade(1, 0.4)
end

local function onCharacter(character: Model)
	if controller then
		controller:destroy()
	end
	if body then
		body:destroy()
		effects:destroy()
	end
	local new = Controller.new(character, actions, controls)
	body = Body.new(character, true)
	effects = Effects.new(character, body.muzzle, true)
	new.muzzle = body.muzzle
	new.onDeath = function()
		-- A far boom and a word, a moment before the dark
		deaths += 1
		player:SetAttribute("Deaths", deaths)
		-- The server counts deaths itself from where the body goes; this word covers a death on the pad it comes
		-- back to, which no path shows (World/FallWatch)
		local diedRemote = remotes:FindFirstChild("Died")
		if diedRemote then
			diedRemote:FireServer()
		end
		sound.play("Fallen")
		hud.fallen(Readout.fallen(deaths))
		if new.velocity.Y < -C.HookTearSpeed then
			tutor:fell() -- a fall the hook could not have caught: the red ring's lesson, back on the pad
		end
		task.wait(0.35)
		respawn(new)
		hud.fallen(nil)
	end
	new.onLand = function(impact: number)
		dip = math.clamp(impact / 60, 0, 1.6)
		sound.muffle(Foley.muffle(impact)) -- a landing that hurts dulls the ears for a moment
		if impact > 40 then
			Shake.add(math.clamp(impact / 160, 0, 0.6))
		end
		if impact > 12 then
			sound.play("Land", math.clamp(impact / 70, 0.25, 1.4))
			effects:event("Land", impact)
			announce("Land", impact)
		end
	end
	new.onEvent = function(name: string, amount: number?)
		-- The rope and the hands: heard and felt here, not told to the others
		if name == "Hook" then
			local rope = new.rope
			linked(if rope and rope.zip then "Wire" else "Hook", 0)
		elseif name == "Slack" then
			linked("Slack", new.velocity.Magnitude)
		elseif name == "Taut" or name == "Mantle" then
			linked(name, amount or 0)
		end
		if name == "Taut" then
			local strength = Foley.catch(amount or 0)
			if strength > 0 and os.clock() - caughtAt > 0.25 then
				caughtAt = os.clock()
				local shake, narrow = Foley.kick(strength)
				sound.play("Taut", 0.4 + strength)
				Shake.add(shake)
				pinchHold = math.max(pinchHold, narrow)
			end
			return
		elseif name == "Slack" then
			sound.play("Slack")
			return
		elseif name == "Mantle" then
			sound.play("Grab")
			sound.play("Haul")
			return
		end
		local rope = new.rope
		effects:event(name, nil, if rope then rope.hook.Position else nil)
		announce(name)
		tutor:event(name, new)
		if name == "Tear" then
			Shake.add(0.45)
			sound.play("Creak", 2)
		else
			sound.play(name)
		end
	end
	controller = new
	if checkpoint then
		task.spawn(settle, new, checkpoint)
	else
		checkpoint = new.root.Position + Vector3.yAxis
		-- Start out looking where the spawn points: down the avenue, towards the drop.
		local spawn = workspace:FindFirstChildOfClass("SpawnLocation")
		if spawn then
			task.delay(0.2, function()
				local camera = workspace.CurrentCamera
				camera.CFrame = CFrame.lookAlong(camera.CFrame.Position, spawn.CFrame.LookVector)
			end)
		end
	end
end

player.CharacterAdded:Connect(onCharacter)
if player.Character then
	onCharacter(player.Character)
end

RunService.PreSimulation:Connect(function(dt: number)
	if not controller then
		return
	end
	local rope = controller.rope
	local hooked = if rope and rope.length then rope.part else nil
	if BuilderMotion.update(dt, workspace.CurrentCamera.CFrame.Position, hooked) then
		controller:releaseGrapple()
		controller.velocity += Vector3.yAxis * 45 - workspace.CurrentCamera.CFrame.LookVector * 30
		sound.play("Creak", 2)
	end
	if controller.root.Anchored then
		-- Held while a checkpoint loads: the screen is dark, so the moves and the fall go quiet
		falling = 0
		hud.edges(0)
		sound.moves(dt, { state = "Dead", speed = 0 }, 0)
		return
	end
	controller:step(dt)
	tutor:step(dt, controller)
	-- A wall-run or a fast slide just begun links a chain; standing, walking or a fall ends one
	local state = controller.state
	if state ~= lastState then
		lastState = state
		if state == "WallRun" or (state == "Slide" and controller.velocity.Magnitude >= C.SlideMinSpeed) then
			linked(state, controller.velocity.Magnitude)
		end
	end
	local ended = Flow.step(chain, dt, state, controller.velocity.Magnitude)
	if ended then
		hud.chain(nil)
		if ended >= 2 then
			remotes.Chain:FireServer(ended) -- kept with the descent, for the ending
		end
	end

	local moving = controller.velocity.Magnitude
	if (controller.state == "Ground" or controller.state == "WallRun") and moving > 4 then
		stride += moving * dt
		phase += moving * dt / 7 * math.pi
		if stride > 7 then
			stride = 0
			sound.play("Step", math.clamp(moving / 24, 0.5, 1.3))
			effects:event("Step")
			announce("Step")
		end
	end
	-- The body, and what it throws up
	local root = controller.root
	local hookOut = controller.rope
	local shoulder = controller.character:FindFirstChild("RightUpperArm")
	local wall = 0
	if controller.state == "WallRun" then
		wall = if controller.wallNormal:Dot(root.CFrame.RightVector) < 0 then 1 else -1
	end
	local pose = {
		state = controller.state, speed = moving, phase = phase, low = controller.low, rise = controller.velocity.Y, wall = wall,
		aim = if hookOut and shoulder then root.CFrame:VectorToObjectSpace((hookOut.hook.Position - shoulder.Position).Unit) else nil,
	}
	body:update(dt, pose)
	effects:step(pose)
	sendIn -= dt
	if sendIn <= 0 and #Players:GetPlayers() > 1 then
		sendIn = SEND_EVERY
		bodyRemotes.Pose:FireServer(Wire.pack(pose, if hookOut then hookOut.hook.Position else nil))
	end
	local height = controller.root.Position.Y
	local depth = math.clamp(-height / Chapters.gateDepth, 0, 1)
	local _, _, tremor = Movers.tremor(workspace:GetServerTimeNow())
	if (tremor > 0) ~= trembling then
		trembling = tremor > 0
		sound.play("Clank", if trembling then 4 else 2.5)
		sound.play(if trembling then "Creak" else "Land", if trembling then 3 else 1)
	end
	-- While the city moves, things rattle and groan at no set beat
	nextRattle -= dt
	if tremor > 0 and nextRattle <= 0 then
		nextRattle = 0.35 + math.random() * 1.3
		sound.play(if math.random() < 0.6 then "Clank" else "Creak", tremor * (0.5 + math.random() * 1.5))
	end
	local tight = workspace:GetAttribute("Tight") == true
	sound.update(dt, Chapters.indexAt(height), depth, moving, tremor, tight)
	nextDistantNoise -= dt
	if nextDistantNoise <= 0 then
		nextDistantNoise = if tight then 5 + math.random() * 9 else 14 + math.random() * 22
		if depth > 0.03 then
			sound.play(if math.random() < 0.5 then "Clank" else "Creak", 0.5 + math.random() * 0.5)
		end
	end
	local character = controller.character
	character:SetAttribute("MoveState", controller.state)
	character:SetAttribute("Speed", controller.velocity.Magnitude)

	local position = controller.root.Position
	-- Held: standing, sliding, on a wall or a rope. (Nothing here runs while a checkpoint loads; settle resets holdY.)
	local rope = controller.rope
	local held = controller.state ~= "Air" or (rope ~= nil and rope.length ~= nil) -- a hook still in flight holds nothing
	local lost
	holdY, lost = Motion.voidFall(if holdY == math.huge then position.Y else holdY, position.Y, held, C.VoidFall)
	if lost or position.Y < (workspace:GetAttribute("KillY") or -math.huge) then
		holdY = math.huge
		controller:hurt(100)
	end
	-- The moves' loops, and a long fall closing in; a fall that has ended stays dark until the screen is
	if controller.state ~= "Dead" then
		falling = Foley.fall(if holdY == math.huge then 0 else holdY - position.Y, C.VoidFall)
	end
	hud.edges(falling)
	sound.moves(dt, {
		state = controller.state, speed = moving, hooked = rope ~= nil and rope.length ~= nil,
		reel = if rope then rope.reel or 0 else 0, zip = rope ~= nil and rope.zip, zipSpeed = if rope then rope.zipSpeed else 0,
	}, falling)
end)

-- Checkpoints are remembered when walked on; return pads send the player to their "ReturnTo" point.
task.spawn(function()
	while task.wait(0.15) do
		if not controller or controller.state == "Dead" then
			continue
		end
		local position = controller.root.Position
		for _, part in CollectionService:GetTagged("Checkpoint") do
			local offset = part.CFrame:PointToObjectSpace(position)
			if math.abs(offset.X) < part.Size.X / 2 + 1 and math.abs(offset.Z) < part.Size.Z / 2 + 1
				and offset.Y > 0 and offset.Y < 8 then
				checkpoint = spawnPoint(part)
				local index = part:GetAttribute("Index") or 0
				if index > deepest then
					deepest = index
					askedAt = os.clock()
					remotes.Reached:FireServer(index)
					if progressKnown then -- a new pad answers; one reached before, or the one respawned on, does not
						sound.play("Checkpoint")
						hud.notice(Readout.checkpoint(index, position.Y)) -- the same depth as the readout's
					end
				elseif index == deepest and Readout.askAgain(index, player:GetAttribute("Saved"), askedAt, os.clock()) then
					-- Refused, most likely because the server had not yet seen the player arrive: ask again
					askedAt = os.clock()
					remotes.Reached:FireServer(index)
				end
			end
		end
		for _, part in CollectionService:GetTagged("ReturnPad") do
			local destination, needs = part:GetAttribute("ReturnTo"), part:GetAttribute("Needs")
			if destination and (not needs or workspace:GetAttribute("Open" .. needs)) and (position - part.Position).Magnitude < part.Size.X / 2 + 3 then
				hud.fade(0, 0.2)
				checkpoint = destination
				deepest = 0
				remotes.Reached:FireServer(0)
				Flow.reset(chain)
				player:SetAttribute("LongestChain", 0)
				workspace:SetAttribute("NewDescent", os.clock())
				settle(controller, destination)
				hud.fade(1, 0.3)
			end
		end
	end
end)

RunService:BindToRenderStep("MovementCamera", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
	if not controller then
		return
	end
	local camera = workspace.CurrentCamera
	local blend = 1 - math.exp(-10 * dt)

	local targetRoll = 0
	if controller.state == "WallRun" then
		targetRoll = -controller.wallNormal:Dot(camera.CFrame.RightVector) * math.rad(10)
	end
	roll += (targetRoll - roll) * blend
	local speed = controller.velocity.Magnitude
	-- The eye rides the stride a little
	local stepping = if controller.state == "Ground" and not controller.low then math.clamp(speed / 30, 0, 1) else 0
	bob += (stepping - bob) * blend
	fov += (BASE_FOV + math.clamp((speed - 25) / 75, 0, 1) * 20 - fov) * blend * 0.5
	headOffset += ((if controller.low then -0.9 else 0) - headOffset) * blend
	dip += (0 - dip) * blend * 0.7
	-- A rope's catch narrows the view quickly and lets it go a little slower
	pinchHold *= math.exp(-6 * dt)
	pinch += (pinchHold - pinch) * (1 - math.exp(-30 * dt))

	camera.FieldOfView = fov - pinch
	-- The eye sits in front of the face, not inside the neck, or looking down shows only the collar
	local ahead = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
	if ahead.Magnitude > 0.05 then
		camera.CFrame += ahead.Unit * EYE_AHEAD
	end
	camera.CFrame = camera.CFrame * CFrame.new(math.sin(phase) * 0.05 * bob, headOffset - dip + math.abs(math.sin(phase)) * 0.09 * bob, 0)
		* CFrame.Angles(0, 0, roll + math.sin(phase) * math.rad(0.5) * bob) * Shake.sample(dt)
	body:show()
	effects:render(camera.CFrame, speed)
	hud.update(controller)
end)

-- A hall's time, from the server's clock, once the next hall's first pad is reached: after the pad's own line.
remotes:WaitForChild("Timed").OnClientEvent:Connect(function(result)
	if type(result) == "table" and result.hall and result.seconds then
		task.delay(3.4, function()
			hud.notice(Timing.hallLine(result.hall, result.seconds, result.before))
		end)
	end
end)

workspace:GetAttributeChangedSignal("TerminalPing"):Connect(function()
	sound.play("Terminal")
end)
workspace:GetAttributeChangedSignal("Dread"):Connect(function()
	sound.play("Creak", 2.2)
	sound.play("Land", 0.8)
end)
workspace:GetAttributeChangedSignal("SignalMoved"):Connect(function()
	sound.play("Signal")
end)

workspace:GetAttributeChangedSignal("TaskPing"):Connect(function()
	sound.play("Clank", 4)
	sound.play("Creak", 1.5)
	Shake.add(0.35)
end)
workspace:GetAttributeChangedSignal("LiftMoved"):Connect(function()
	sound.play("Creak", 2.5)
	Shake.add(0.5)
end)

-- The board at an exit sends the player back to something they missed.
workspace:GetAttributeChangedSignal("GoTo"):Connect(function()
	local destination = workspace:GetAttribute("GoTo")
	if destination and controller and controller.state ~= "Dead" then
		hud.fade(0, 0.25)
		checkpoint = destination
		settle(controller, destination)
		hud.fade(1, 0.4)
	end
end)

-- Taken to a friend (World/Team): the server has given this player the friend's pad; go there, and fall back to it.
remotes:WaitForChild("Carried").OnClientEvent:Connect(function(spot: Vector3, index: number, name: string)
	if typeof(spot) ~= "Vector3" or type(index) ~= "number" or not controller then
		return
	end
	deepest = math.max(deepest, index)
	hud.fade(0, 0.35)
	checkpoint = spot
	settle(controller, spot)
	hud.fade(1, 0.5)
	hud.notice(`with {name} · {Readout.checkpoint(index, spot.Y)}`)
end)

-- Returning players pick up at the deepest terminal they reached. A save that is slow (or never comes: Studio, an
-- outage) is waited for 5 s at most; after that pads answer and lessons teach with what is known.
task.delay(5, function()
	progressKnown = true
	tutor.ready = true
end)
task.spawn(function()
	local ok, progress = pcall(function()
		return remotes:WaitForChild("GetProgress"):InvokeServer()
	end)
	if ok and progress and progress.checkpoint then
		deepest = math.max(deepest, progress.checkpoint)
	end
	-- The saved way of running and hooking, unless it was changed in this session while the save was read
	if ok and progress and type(progress.controls) == "table" and not player:GetAttribute("RunMode") then
		local saved = Controls.new(progress.controls)
		known = table.concat({ saved.run, saved.hook, saved.press, saved.hints }, " ")
		Controls.set(controls, saved.run, saved.hook, saved.press, saved.hints) -- first, so the attributes below change nothing new
		hud.controls(controls)
		player:SetAttribute("RunMode", saved.run)
		player:SetAttribute("HookMode", saved.hook)
		player:SetAttribute("PressMode", saved.press)
		player:SetAttribute("HintMode", saved.hints)
	end
	progressKnown = true
	tutor:load(if ok and progress then progress.learned else nil)
	if not ok or not progress or progress.checkpoint == 0 or not progress.spot or player:GetAttribute("Mouth") then
		return
	end
	checkpoint = progress.spot
	while not controller do
		task.wait()
	end
	respawn(controller)
end)

-- The settings live on the player's attributes "RunMode", "HookMode", "PressMode" (slide and let-out tapped or
-- held) and "HintMode" (the dots on holds), so the main menu can change them too (MenuClient). A change is applied
-- at once, shown, and kept in the save; one read from the save is only applied.
local controlsRemote = remotes:WaitForChild("Controls")
local function settingsOf(c): string
	return table.concat({ c.run, c.hook, c.press, c.hints }, " ")
end
local function applyControls()
	local before = settingsOf(controls)
	Controls.set(controls, player:GetAttribute("RunMode"), player:GetAttribute("HookMode"),
		player:GetAttribute("PressMode"), player:GetAttribute("HintMode"))
	hud.controls(controls)
	local now = settingsOf(controls)
	if now == before or now == known then
		return -- nothing new, or what the save already holds (read from it just now)
	end
	known = now
	hud.notice(Controls.describe(controls))
	controlsRemote:FireServer(controls.run, controls.hook, controls.press, controls.hints)
end
for _, name in { "RunMode", "HookMode", "PressMode", "HintMode" } do
	player:GetAttributeChangedSignal(name):Connect(applyControls)
end
applyControls()
actions.RunMode.Pressed:Connect(function()
	player:SetAttribute("RunMode", Controls.nextRun(controls.run))
end)
actions.HookMode.Pressed:Connect(function()
	player:SetAttribute("HookMode", Controls.nextHook(controls.hook))
end)

-- The Mouth (Build/Proof), a proof of the new descent away from the map: the menu sets the player's attribute
-- Mouth, and in Studio the place's attribute StartInMouth does it on arriving. The player goes to the apron and
-- falls back there; the server is told, so the move is no death.
local function goToMouth()
	local proof = workspace:WaitForChild("Proof", 20)
	local start = proof and proof:GetAttribute("Start")
	while not controller do
		task.wait()
	end
	if typeof(start) ~= "Vector3" then
		return
	end
	local mouthRemote = remotes:FindFirstChild("GoToMouth")
	if mouthRemote then
		mouthRemote:FireServer()
	end
	hud.fade(0, 0.3)
	checkpoint = start
	settle(controller, start)
	hud.fade(1, 0.6)
end
player:GetAttributeChangedSignal("Mouth"):Connect(function()
	if player:GetAttribute("Mouth") then
		task.spawn(goToMouth)
	end
end)
if RunService:IsStudio() and workspace:GetAttribute("StartInMouth") then
	player:SetAttribute("Menu", false)
	player:SetAttribute("Mouth", true)
end

-- In Studio, setting the player's DevWarp attribute (a Vector3) puts them there, as a checkpoint would:
-- for looking at the map, and for checking falls.
if RunService:IsStudio() then
	player:GetAttributeChangedSignal("DevWarp"):Connect(function()
		local to = player:GetAttribute("DevWarp")
		if controller and typeof(to) == "Vector3" then
			local devMoved = remotes:FindFirstChild("DevMoved")
			if devMoved then
				devMoved:FireServer() -- so the server does not count it as a death (World/FallWatch)
			end
			checkpoint = to
			task.spawn(settle, controller, to)
		end
	end)
end
