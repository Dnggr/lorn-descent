-- Saves how far each player has descended, which terminals they have heard and what they have put right,
-- and tells the analytics (see World/Funnel) what it can vouch for: steps are taken from what this script checks.
local CollectionService = game:GetService("CollectionService")
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local World = ReplicatedStorage:WaitForChild("World")
local LAST_CHECKPOINT = #require(World:WaitForChild("Story"))
local Tasks = require(World:WaitForChild("Tasks"))
local Lessons = require(World:WaitForChild("Lessons"))
local Funnel = require(World:WaitForChild("Funnel"))
local Timing = require(World:WaitForChild("Timing"))
local Badges = require(World:WaitForChild("Badges"))
local FallWatch = require(World:WaitForChild("FallWatch"))
local Analytics = require(script.Parent:WaitForChild("Analytics"))
local Records = require(script.Parent:WaitForChild("Records"))
local Together = require(script.Parent:WaitForChild("Together"))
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
-- For the analytics only: the menu closed. It moves no progress. (Falls are seen here, by World/FallWatch.)
local menuClosed = Instance.new("RemoteEvent")
menuClosed.Name = "MenuClosed"
menuClosed.Parent = remotes
-- Playing together (World/Team): to every client, a thing someone switched on; from a client, "take me to that
-- player"; to that client, where it has been taken.
local litRemote = Instance.new("RemoteEvent")
litRemote.Name = "Lit"
litRemote.Parent = remotes
local goTo = Instance.new("RemoteFunction")
goTo.Name = "GoToMate"
goTo.Parent = remotes
local carriedRemote = Instance.new("RemoteEvent")
carriedRemote.Name = "Carried"
carriedRemote.Parent = remotes
-- A chain of moves that has just ended, how long it was: shown at the gate, nothing more is trusted to it.
local chainEnded = Instance.new("RemoteEvent")
chainEnded.Name = "Chain"
chainEnded.Parent = remotes
-- To the client: a hall's time when its end is reached, and the whole descent's at the gate (see World/Timing).
local timed = Instance.new("RemoteEvent")
timed.Name = "Timed"
timed.Parent = remotes
remotes.Parent = ReplicatedStorage

local okStore, store = pcall(function()
	return DataStoreService:GetDataStore("Progress_v5")
end)
if not okStore then
	warn("Progress will not be saved: " .. tostring(store))
end
local states = {} -- player -> { checkpoint, heard, tasks, learned, funnel, descent, bests, dirty, loaded, canSave, joinedAt, menu, since, watch }

local function key(player: Player): string
	return "User_" .. player.UserId
end

local function spotFor(index: number): Vector3?
	local layer = workspace:FindFirstChild("LayerOne")
	local spots = layer and layer:FindFirstChild("CheckpointSpots")
	local spot = spots and spots:FindFirstChild(tostring(index))
	return spot and spot.Value
end

-- One set of lit things for everyone here, and who may be taken to whom (ServerScriptService/Together)
local layer = workspace:WaitForChild("LayerOne")
local items, terminals = Together.survey(layer, CollectionService:GetTagged("TaskItem"))
local together = Together.new({
	states = states, board = workspace, items = items, terminals = terminals, grey = workspace:GetAttribute("Grey") == true,
})
together:show() -- every exit shut (open on a grey map) before anyone has lit anything

local function load(player: Player)
	local state = {
		checkpoint = 0, heard = {}, tasks = {}, learned = {}, funnel = {}, dirty = false, loaded = false, canSave = false,
		joinedAt = os.time(), menu = false, -- wall time: a session is minutes long
		descent = Timing.fresh(), bests = Timing.cleanBests(nil),
		since = nil, -- os.clock() from when this session's play is counted into descent.elapsed; nil before play starts
		finished = nil, -- the last descent's summary, from the gate until the next descent begins
		watch = FallWatch.new(), -- falls, from where the body was
	}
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
				state.funnel = if type(data.funnel) == "table" then data.funnel else {} -- funnel steps already sent, ever
				-- saves from before times were kept have neither; the seconds are play, not wall time
				state.descent = Timing.cleanDescent(data.descent)
				state.bests = Timing.cleanBests(data.bests)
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
	together:arrived(state) -- what this save has lit joins the server's set, and what the server has lit joins this save
	player:SetAttribute("Saved", state.checkpoint) -- the client asks again for a pad until this reaches it
	player:SetAttribute("Logs", #state.heard) -- shown in the menu and the ending: something to complete
	-- Badges for what was done before they existed, or while they could not be given
	Records.known(player, state.bests.descent)
	for index = 1, state.checkpoint do
		Records.award(player, Badges.forPad(index))
	end
	Records.award(player, Badges.forHeard(#state.heard))
end

-- Seconds played in this descent: what was saved, and this session's since play began. Only the server's clock.
local function elapsed(state): number
	return state.descent.elapsed + (if state.since then os.clock() - state.since else 0)
end
local function startClock(state)
	if not state.since then
		state.since = os.clock()
	end
end
local function foldClock(state)
	if state.since then
		state.descent.elapsed = elapsed(state)
		state.since = os.clock()
	end
end

local function save(player: Player)
	local state = states[player]
	if state and state.since then
		state.dirty = true -- the descent's clock has run since the last save
	end
	if not state or not state.canSave or not state.dirty then
		return
	end
	state.dirty = false
	foldClock(state)
	local ok, err = pcall(function()
		store:UpdateAsync(key(player), function()
			return {
				checkpoint = state.checkpoint, heard = state.heard, tasks = state.tasks, learned = state.learned, funnel = state.funnel,
				descent = state.descent, bests = state.bests,
			}, { player.UserId }
		end)
	end)
	if not ok then
		state.dirty = true
		warn("Progress save failed: " .. tostring(err))
	end
end

-- A step of the first-session funnel, sent once per player ever: the save remembers it.
local function mark(player: Player, step: number, fields: { [string]: string }?)
	local state = states[player]
	if not state or not state.loaded or table.find(state.funnel, step) then
		return
	end
	table.insert(state.funnel, step)
	state.dirty = true
	Analytics.step(player, step, fields)
end

getProgress.OnServerInvoke = function(player: Player)
	local waited = 0
	while not (states[player] and states[player].loaded) and waited < 15 do
		waited += task.wait()
	end
	local state = states[player]
	if not state then
		return { checkpoint = 0, heard = {}, tasks = {}, learned = {}, bests = Timing.cleanBests(nil) }
	end
	local spot = spotFor(state.checkpoint)
	if spot then
		pcall(function()
			player:RequestStreamAroundAsync(spot, 5)
		end)
	end
	-- Rejoined at the gate: the descent's summary again, from what was saved (the best before it is not kept)
	if not state.finished and state.checkpoint == LAST_CHECKPOINT then
		local pads = state.descent.pads
		local first, last = pads["1"], pads[tostring(LAST_CHECKPOINT)]
		state.finished = { seconds = if first and last then last - first else nil, falls = state.descent.falls, chain = state.descent.chain }
	end
	return {
		checkpoint = state.checkpoint, spot = spot, heard = state.heard, tasks = state.tasks, learned = state.learned,
		bests = state.bests, finished = state.finished,
	}
end

-- A move the player has done, so its lesson never shows again
learnedRemote.OnServerEvent:Connect(function(player: Player, id: any)
	local state = states[player]
	if state and state.loaded and Lessons.valid(id) and not table.find(state.learned, id) then
		table.insert(state.learned, id)
		state.dirty = true
		Analytics.event(player, "Lesson", 1, Funnel.fields(state.checkpoint, "Lesson - " .. id))
		if id == "hook" then -- learned by taking a hold
			mark(player, Funnel.step("First Hook"))
		end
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
		state.descent, state.finished = Timing.fresh(), nil
		if state.since then
			state.since = os.clock()
		end
		state.dirty = true
		player:SetAttribute("Saved", 0)
		together:gather() -- the halls stay lit while anyone else here has them
	elseif validIndex(index) and index > state.checkpoint and nearSpot(player, index, 60) then
		-- Every hall opened on the way here counts, pads skipped or not
		for passed = state.checkpoint + 1, index do
			for _, step in Funnel.forCheckpoint(passed) do
				mark(player, step)
			end
		end
		state.checkpoint = index
		state.dirty = true
		player:SetAttribute("Saved", index)
		startClock(state)
		Records.award(player, Badges.forPad(index))
		local finished, whole = Timing.reach(state.descent, index, elapsed(state))
		if finished then
			local before = Timing.best(state.bests, finished.hall, finished.seconds)
			timed:FireClient(player, { hall = finished.hall, seconds = finished.seconds, before = before })
		end
		if index == LAST_CHECKPOINT then
			local before = if whole then Timing.best(state.bests, "descent", whole) else nil
			state.finished = { seconds = whole, best = before, falls = state.descent.falls, chain = state.descent.chain }
			timed:FireClient(player, { descent = state.finished })
			Records.award(player, Badges.forGate(state.finished))
			if whole then
				Records.post(player, whole)
			end
		end
	end
end)

heard.OnServerEvent:Connect(function(player: Player, index: any)
	local state = states[player]
	if state and state.loaded and validIndex(index) and nearSpot(player, index, 260)
		and not table.find(state.heard, index) then
		table.insert(state.heard, index)
		state.dirty = true
		player:SetAttribute("Logs", #state.heard)
		Records.award(player, Badges.forHeard(#state.heard))
	end
end)

-- A player asks to switch a thing on: they must be at it. Then it is on for everyone here, and everyone is told.
taskDone.OnServerEvent:Connect(function(player: Player, chapter: any, index: any)
	local count = together:light(player, chapter, index, os.clock())
	if count then
		litRemote:FireAllClients(player.UserId, player.DisplayName, chapter, index, count)
	end
end)

-- The menu's buttons are on the client; whether this is a solo server is the server's to say.
menuClosed.OnServerEvent:Connect(function(player: Player)
	local state = states[player]
	if state and state.loaded and not state.menu then
		state.menu = true
		startClock(state)
		mark(player, Funnel.step("Menu Closed"), { CustomField01 = if game.PrivateServerId ~= "" then "Mode - Solo" else "Mode - Multiplayer" })
	end
end)

-- "Take me to that player": from a terminal, or from the menu before it is closed (Together:goTo checks). The
-- player is given the pad that player last saved, the deepest the team has, and put on it.
goTo.OnServerInvoke = function(player: Player, userId: any, from: any): string
	local mate = if type(userId) == "number" then Players:GetPlayerByUserId(userId) else nil
	local answer, index = together:goTo(player, mate, from, os.clock())
	local state = states[player]
	if answer ~= "going" or not index or not mate then
		return answer
	end
	local spot = spotFor(index)
	if not spot then
		return "not deeper"
	end
	for passed = state.checkpoint + 1, index do
		for _, step in Funnel.forCheckpoint(passed) do
			mark(player, step)
		end
	end
	state.checkpoint = index
	state.dirty = true
	startClock(state)
	Timing.carry(state.descent, index, elapsed(state)) -- a descent with a lift in it is not timed whole
	FallWatch.moved(state.watch)
	player:SetAttribute("Saved", index)
	Records.award(player, Badges.forPad(index))
	task.spawn(pcall, player.RequestStreamAroundAsync, player, spot, 5)
	carriedRemote:FireClient(player, spot, index, mate.DisplayName)
	return "going"
end

-- Falls, from where each body was (World/FallWatch); and where everyone is, for the others' markers and depth line
-- (a far body may not be streamed to a client, an attribute on its player always is).
local function watchBodies()
	local shareEvery = 0
	while true do
		local dt = task.wait(FallWatch.EVERY)
		shareEvery -= dt
		local tell = shareEvery <= 0
		if tell then
			shareEvery = 0.5
		end
		for player, state in states do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not root or not state.loaded then
				continue
			end
			if tell and player.Parent then
				player:SetAttribute("At", root.Position)
			end
			if FallWatch.step(state.watch, root.Position.Y, dt) then
				Analytics.event(player, "Fall", 1, Funnel.fields(state.checkpoint))
				state.descent.falls += 1
				state.dirty = true
				player:SetAttribute("Falls", state.descent.falls)
			end
		end
	end
end
task.spawn(watchBodies)

chainEnded.OnServerEvent:Connect(function(player: Player, length: any)
	local state = states[player]
	if state and state.loaded and type(length) == "number" and length % 1 == 0 and length >= 1 and length <= 500 then
		if length > state.descent.chain then
			state.descent.chain = length
			state.dirty = true
		end
	end
end)

local function joined(player: Player)
	load(player)
	mark(player, Funnel.step("Joined"))
end
Players.PlayerAdded:Connect(joined)
for _, player in Players:GetPlayers() do
	if not states[player] then
		task.spawn(joined, player)
	end
end
Players.PlayerRemoving:Connect(function(player: Player)
	local state = states[player]
	if state and state.loaded then
		-- Where players stop: the deepest pad as the value, so its spread shows; the session's length in buckets
		local fields = Funnel.fields(state.checkpoint)
		fields.CustomField02 = Funnel.minutes(os.time() - state.joinedAt)
		Analytics.event(player, "Left", state.checkpoint, fields)
	end
	together:forget(player)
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
