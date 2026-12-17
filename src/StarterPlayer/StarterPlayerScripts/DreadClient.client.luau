-- What makes the tight spaces uneasy: tired lamps, dimmer air, knocking in the walls, and people who are gone
-- when the player gets close.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local World = ReplicatedStorage:WaitForChild("World")
local Chapters = require(World:WaitForChild("Chapters"))
local Halls = require(World:WaitForChild("Halls"))
local Panel = require(World:WaitForChild("Panel"))
local layer = workspace:WaitForChild("LayerOne")

local LAMP_REACH = 140
local VANISH = 24 -- a watcher never lets anyone closer than this
local STARE = 1.6 -- or be looked at for longer than this from nearby
local DIM = 0.5

local player = Players.LocalPlayer
local random = Random.new()
local blackout = 0 -- lamps stay dark until this time
local watched = {} -- watcher -> seconds looked at
local gone = {} -- places whose watcher has left; they stay gone when the place streams back in
local taught = false

-- Is the player between halls? LayerOne carries the box around every warren.
local function insideWarren(position: Vector3): boolean
	for i = 2, #Halls do
		local centre, size = layer:GetAttribute("Warren" .. i), layer:GetAttribute("WarrenSize" .. i)
		if centre and size then
			local offset = position - centre
			if math.abs(offset.X) < size.X / 2 and math.abs(offset.Y) < size.Y / 2 and math.abs(offset.Z) < size.Z / 2 then
				return true
			end
		end
	end
	return false
end

local function teach()
	taught = true
	local how = if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then "Hold B"
		elseif UserInputService.PreferredInput == Enum.PreferredInput.Touch then "Hold SLIDE"
		else "Hold C"
	Panel.say(`The way on is low. {how} to crawl.`)
end

local function leave(watcher: Model)
	gone[watcher:GetAttribute("At")] = true
	watched[watcher] = nil
	blackout = os.clock() + 0.45
	workspace:SetAttribute("Dread", os.clock()) -- heard by the soundscape
	task.delay(0.15, function()
		watcher:Destroy()
	end)
end

local function updateWatchers(dt: number, eye: CFrame)
	for _, watcher in CollectionService:GetTagged("Watcher") do
		local at = watcher:GetAttribute("At")
		if gone[at] then
			if not watched[watcher] then
				watcher:Destroy()
			end
			continue
		end
		local toward = at + Vector3.yAxis * 4 - eye.Position
		local distance = toward.Magnitude
		if distance > 70 then
			continue
		end
		if distance > 0.1 and toward.Unit:Dot(eye.LookVector) > 0.93 then
			watched[watcher] = (watched[watcher] or 0) + dt
		end
		if distance < VANISH or (distance < 45 and (watched[watcher] or 0) > STARE) then
			leave(watcher)
		end
	end
end

local lampsAt = 0
local function updateLamps(eye: Vector3)
	local now = os.clock()
	if now < lampsAt then
		return
	end
	lampsAt = now + 0.05
	for _, lamp in CollectionService:GetTagged("Flicker") do
		if (lamp.Position - eye).Magnitude > LAMP_REACH then
			continue
		end
		-- Mostly lit, with short fits of stuttering that differ from lamp to lamp
		local fit = math.noise(now * 0.6, lamp.Position.X * 0.37, lamp.Position.Z * 0.37) > 0.12
		local lit = now > blackout and not (fit and random:NextNumber() < 0.45)
		lamp.Transparency = if lit then 0 else 0.75
		local light = lamp:FindFirstChildOfClass("PointLight")
		if light then
			light.Brightness = if lit then 0.9 else 0.08
		end
	end
end

local tight, checkAt = false, 0
local lastPosition: Vector3? = nil
RunService.Heartbeat:Connect(function(dt: number)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local now = os.clock()
	if now > checkAt then
		checkAt = now + 0.2
		lastPosition = root.Position
		local inside = insideWarren(root.Position)
		if inside ~= tight then
			tight = inside
			workspace:SetAttribute("Tight", tight)
		end
	end
	Chapters.shade += ((if tight then DIM else 1) - Chapters.shade) * (1 - math.exp(-1.2 * dt))
	if not tight then
		return
	end
	local eye = workspace.CurrentCamera.CFrame
	updateLamps(eye.Position)
	updateWatchers(dt, eye)
	if not taught then
		for _, spot in CollectionService:GetTagged("CrawlMouth") do
			if (spot.Position - (lastPosition or root.Position)).Magnitude < 16 then
				teach()
				break
			end
		end
	end
end)
