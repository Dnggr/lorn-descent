-- Limbs never collide: the client's BodyCollider is the only solid part of a player.
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")

PhysicsService:RegisterCollisionGroup("PlayerLimbs")
for _, group in PhysicsService:GetRegisteredCollisionGroups() do
	PhysicsService:CollisionGroupSetCollidable("PlayerLimbs", group.name, false)
end

local function setup(character: Model)
	local function apply(instance: Instance)
		if instance:IsA("BasePart") then
			instance.CollisionGroup = "PlayerLimbs"
		end
	end
	character.DescendantAdded:Connect(apply)
	for _, instance in character:GetDescendants() do
		apply(instance)
	end
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(setup)
	if player.Character then
		setup(player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	onPlayer(player)
end
