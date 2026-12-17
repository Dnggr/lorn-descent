-- Runs the movement controller for the local character, plus camera feel, checkpoints and respawning.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Movement = ReplicatedStorage:WaitForChild("Movement")
local Controller = require(Movement:WaitForChild("Controller"))
local Hud = require(Movement:WaitForChild("Hud"))
local Inputs = require(Movement:WaitForChild("Inputs"))

local BASE_FOV = 78

local player = Players.LocalPlayer
local actions = Inputs.create()
local hud = Hud.create()
local controller = nil
local checkpoint: Vector3? = nil
local roll, fov, headOffset, dip = 0, BASE_FOV, 0, 0

local function spawnPoint(part: BasePart): Vector3
	return part.Position + Vector3.yAxis * (part.Size.Y / 2 + 4)
end

local function respawn(target)
	hud.fade(0, 0.25)
	if target == controller and checkpoint then
		target:teleport(checkpoint)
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
	end
	controller = new
	if checkpoint then
		new:teleport(checkpoint)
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
	controller:step(dt)
	local character = controller.character
	character:SetAttribute("MoveState", controller.state)
	character:SetAttribute("Speed", controller.velocity.Magnitude)

	local position = controller.root.Position
	if position.Y < (workspace:GetAttribute("KillY") or -1000) then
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
			end
		end
		for _, part in CollectionService:GetTagged("ReturnPad") do
			local destination = part:GetAttribute("ReturnTo")
			if destination and (position - part.Position).Magnitude < part.Size.X / 2 + 3 then
				hud.fade(0, 0.2)
				controller:teleport(destination)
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
	camera.CFrame = camera.CFrame * CFrame.new(0, headOffset - dip, 0) * CFrame.Angles(0, 0, roll)
	hud.update(controller)
end)
