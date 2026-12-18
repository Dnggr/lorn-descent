-- Saves how far each player has descended, which terminals they have heard and what they have put right.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local World = ReplicatedStorage:WaitForChild("World")
local LAST_CHECKPOINT = #require(World:WaitForChild("Story"))
local Tasks = require(World:WaitForChild("Tasks"))
local Lessons = require(World:WaitForChild("Lessons"))
local SAVE_INTERVAL = 90

local remotes = Instance.new("Folder")
remotes.Name = "ProgressRemotes"
local getProgress = Instance.new("RemoteFunction")
getProgress.Name = "GetProgress"
getProgress.Parent = remotes
local reached = Instance.new("RemoteEvent")
reached.Name = "Reached"
reached.Parent = remotes
local heard = Instance.new("RemoteEvent")
heard.Name = "Heard"
heard.Parent = remotes
local taskDone = Instance.new("RemoteEvent")
taskDone.Name = "Task"
taskDone.Parent = remotes
local learnedRemote = Instance.new("RemoteEvent")
learnedRemote.Name = "Learned"
learnedRemote.Parent = remotes
remotes.Parent = ReplicatedStorage

local okStore, store = pcall(function()
	return DataStoreService:GetDataStore("Progress_v5")
end)
if not okStore then
	warn("Progress will not be saved: " .. tostring(store))
end
local states = {} -- player -> { checkpoint, heard, tasks, learned, dirty, loaded, canSave }

local function key(player: Player): string
	return "User_" .. player.UserId
end

local function spotFor(index: number): Vector3?
	local layer = workspace:FindFirstChild("LayerOne")
	local spots = layer and layer:FindFirstChild("CheckpointSpots")
	local spot = spots and spots:FindFirstChild(tostring(index))
	return spot and spot.Value
end

local function load(player: Player)
	local state = { checkpoint = 0, heard = {}, tasks = {}, learned = {}, dirty = false, loaded = false, canSave = false }
	states[player] = state
	for attempt = 1, if okStore then 3 else 0 do
		local ok, data = pcall(function()
			return store:GetAsync(key(player))
		end)
		if ok then
			if type(data) == "table" then
				state.checkpoint = math.clamp(tonumber(data.checkpoint) or 0, 0, LAST_CHECKPOINT)
				state.heard = if type(data.heard) == "table" then data.heard else {}
				state.tasks = if type(data.tasks) == "table" then data.tasks else {}
				state.learned = if type(data.learned) == "table" then data.learned else {} -- saves from before lessons lack it
			end
			state.canSave = true -- never overwrite a save that could not be read
			break
		end
		if attempt == 3 then
			warn("Progress will not be saved this session: " .. tostring(data))
		else
			task.wait(attempt)
		end
	end
	state.loaded = true
end

local function save(player: Player)
	local state = states[player]
	if not state or not state.canSave or not state.dirty then
		return
	end
	state.dirty = false
	local ok, err = pcall(function()
		store:UpdateAsync(key(player), function()
			return { checkpoint = state.checkpoint, heard = state.heard, tasks = state.tasks, learned = state.learned }, { player.UserId }
		end)
	end)
	if not ok then
		state.dirty = true
		warn("Progress save failed: " .. tostring(err))
	end
end

getProgress.OnServerInvoke = function(player: Player)
	local waited = 0
	while not (states[player] and states[player].loaded) and waited < 15 do
		waited += task.wait()
	end
	local state = states[player]
	if not state then
		return { checkpoint = 0, heard = {}, tasks = {}, learned = {} }
	end
	local spot = spotFor(state.checkpoint)
	if spot then
		pcall(function()
			player:RequestStreamAroundAsync(spot, 5)
		end)
	end
	return { checkpoint = state.checkpoint, spot = spot, heard = state.heard, tasks = state.tasks, learned = state.learned }
end

-- A move the player has done, so its lesson never shows again
learnedRemote.OnServerEvent:Connect(function(player: Player, id: any)
	local state = states[player]
	if state and state.loaded and Lessons.valid(id) and not table.find(state.learned, id) then
		table.insert(state.learned, id)
		state.dirty = true
	end
end)

local function nearSpot(player: Player, index: number, distance: number): boolean
	local spot = spotFor(index)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return spot ~= nil and root ~= nil and (root.Position - spot).Magnitude < distance
end

local function validIndex(index: any): boolean
	return type(index) == "number" and index % 1 == 0 and index >= 1 and index <= LAST_CHECKPOINT
end

reached.OnServerEvent:Connect(function(player: Player, index: any)
	local state = states[player]
	if not state or not state.loaded then
		return
	end
	if index == 0 then -- took the gate's way back to the roof: a new descent
		state.checkpoint = 0
		state.tasks = {}
		state.dirty = true
	elseif validIndex(index) and index > state.checkpoint and nearSpot(player, index, 60) then
		state.checkpoint = index
		state.dirty = true
	end
end)

heard.OnServerEvent:Connect(function(player: Player, index: any)
	local state = states[player]
	if state and state.loaded and validIndex(index) and nearSpot(player, index, 260)
		and not table.find(state.heard, index) then
		table.insert(state.heard, index)
		state.dirty = true
	end
end)

taskDone.OnServerEvent:Connect(function(player: Player, chapter: any, index: any)
	local state = states[player]
	local spec = type(chapter) == "number" and Tasks[chapter]
	if not state or not state.loaded or not spec or type(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > spec.need then
		return
	end
	local name = Tasks.key(chapter, index)
	local spots = workspace.LayerOne:FindFirstChild("TaskSpots")
	local spot = spots and spots:FindFirstChild(name)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if spot and root and (root.Position - spot.Value).Magnitude < 60 and not table.find(state.tasks, name) then
		table.insert(state.tasks, name)
		state.dirty = true
	end
end)

Players.PlayerAdded:Connect(load)
for _, player in Players:GetPlayers() do
	if not states[player] then
		task.spawn(load, player)
	end
end
Players.PlayerRemoving:Connect(function(player: Player)
	save(player)
	states[player] = nil
end)
game:BindToClose(function()
	local waiting = 0
	for _, player in Players:GetPlayers() do
		waiting += 1
		task.spawn(function()
			save(player)
			waiting -= 1
		end)
	end
	while waiting > 0 do
		task.wait()
	end
end)
while task.wait(SAVE_INTERVAL) do
	for player in states do
		task.spawn(save, player)
	end
end
