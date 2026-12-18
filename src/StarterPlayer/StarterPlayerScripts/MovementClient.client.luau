-- Runs the movement controller for the local character, plus camera feel, sound, checkpoints and respawning.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Movement = ReplicatedStorage:WaitForChild("Movement")
local C = require(Movement:WaitForChild("Config"))
local Controller = require(Movement:WaitForChild("Controller"))
local Hud = require(Movement:WaitForChild("Hud"))
local Inputs = require(Movement:WaitForChild("Inputs"))
local Motion = require(Movement:WaitForChild("Motion"))
local World = ReplicatedStorage:WaitForChild("World")
local BuilderMotion = require(World:WaitForChild("BuilderMotion"))
local Chapters = require(World:WaitForChild("Chapters"))
local Movers = require(World:WaitForChild("Movers"))
local Shake = require(World:WaitForChild("Shake"))
local Soundscape = require(World:WaitForChild("Soundscape"))
local remotes = ReplicatedStorage:WaitForChild("ProgressRemotes")

local BASE_FOV = 78

local player = Players.LocalPlayer
local actions = Inputs.create()
local hud = Hud.create()
local sound = Soundscape.create()
local controller = nil
local checkpoint: Vector3? = nil
local deepest = 0
local stride = 0
local nextDistantNoise = 12
local trembling = false
local holdY = math.huge -- where a fall is counted from; see Motion.voidFall
local roll, fov, headOffset, dip = 0, BASE_FOV, 0, 0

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
	local new = Controller.new(character, actions)
	new.onDeath = function()
		respawn(new)
	end
	new.onLand = function(impact: number)
		dip = math.clamp(impact / 60, 0, 1.6)
		if impact > 40 then
			Shake.add(math.clamp(impact / 160, 0, 0.6))
		end
		if impact > 12 then
			sound.play("Land", math.clamp(impact / 70, 0.25, 1.4))
		end
	end
	new.onEvent = function(name: string)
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
		return
	end
	controller:step(dt)

	local moving = controller.velocity.Magnitude
	if (controller.state == "Ground" or controller.state == "WallRun") and moving > 4 then
		stride += moving * dt
		if stride > 7 then
			stride = 0
			sound.play("Step", math.clamp(moving / 24, 0.5, 1.3))
		end
	end
	local height = controller.root.Position.Y
	local depth = math.clamp(-height / Chapters.gateDepth, 0, 1)
	local _, _, tremor = Movers.tremor(workspace:GetServerTimeNow())
	if (tremor > 0) ~= trembling then
		trembling = tremor > 0
		sound.play("Clank", if trembling then 4 else 2.5)
		sound.play(if trembling then "Creak" else "Land", if trembling then 3 else 1)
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
	fov += (BASE_FOV + math.clamp((speed - 25) / 75, 0, 1) * 20 - fov) * blend * 0.5
	headOffset += ((if controller.low then -0.9 else 0) - headOffset) * blend
	dip += (0 - dip) * blend * 0.7

	camera.FieldOfView = fov
	camera.CFrame = camera.CFrame * CFrame.new(0, headOffset - dip, 0) * CFrame.Angles(0, 0, roll) * Shake.sample(dt)
	hud.update(controller)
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

-- Returning players pick up at the deepest terminal they reached.
task.spawn(function()
	local ok, progress = pcall(function()
		return remotes:WaitForChild("GetProgress"):InvokeServer()
	end)
	if not ok or not progress or progress.checkpoint == 0 or not progress.spot then
		return
	end
	deepest = math.max(deepest, progress.checkpoint)
	checkpoint = progress.spot
	while not controller do
		task.wait()
	end
	respawn(controller)
end)

-- In Studio, setting the player's DevWarp attribute (a Vector3) puts them there, as a checkpoint would:
-- for looking at the map, and for checking falls.
if RunService:IsStudio() then
	player:GetAttributeChangedSignal("DevWarp"):Connect(function()
		local to = player:GetAttribute("DevWarp")
		if controller and typeof(to) == "Vector3" then
			checkpoint = to
			task.spawn(settle, controller, to)
		end
	end)
end
