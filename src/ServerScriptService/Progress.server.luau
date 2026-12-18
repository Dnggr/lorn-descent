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
local Saves = require(World:WaitForChild("Saves"))
local Story = require(World:WaitForChild("Story"))
local Halls = require(World:WaitForChild("Halls"))
local Controls = require(ReplicatedStorage:WaitForChild("Movement"):WaitForChild("Controls"))
local MENU_WINDOW = 120 -- seconds after the save is read that the menu's go-to stays open (Together:goTo)
local SAVE_INTERVAL = 90 -- seconds between saves while playing
local LEAVE_TRIES = 5 -- a save on leaving is tried this often, waiting 1, 2, 4, 8 s between
local CLOSE_TRIES = 4 -- on close, within Roblox's 30 s
local TELEPORT_TRIES = 3 -- before a solo teleport: the player waits for it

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
-- How the player runs and holds the hook (Movement/Controls), changed in the menu or with R / H: kept in the save.
local controlsRemote = Instance.new("RemoteEvent")
controlsRemote.Name = "Controls"
controlsRemote.Parent = remotes
-- For the analytics only: the menu closed. It moves no progress. (Deaths are seen here, by World/FallWatch.)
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
local states = {} -- player -> { player, run, checkpoint, heard, tasks, learned, funnel, descent, bests, dirty, loaded, unread, saving, joinedAt, menu, since, watch }

local function key(player: Player): string
	return "User_" .. player.UserId
end

local function spotFor(index: number): Vector3?
	local layer = workspace:FindFirstChild("LayerOne")
	local spots = layer and layer:FindFirstChild("CheckpointSpots")
	local spot = spots and spots:FindFirstChild(tostring(index))
	return spot and spot.Value
end

-- Where the game puts players back after a death: every pad's spot, and 0, the roof's spawn (before the first pad).
-- World/FallWatch counts a death when a body arrives at one of these further than its speed could carry it.
local backSpots = {}
for index = 1, LAST_CHECKPOINT do
	backSpots[index] = spotFor(index)
end
local spawnLocation = workspace:FindFirstChildOfClass("SpawnLocation")
if spawnLocation then
	backSpots[0] = spawnLocation.Position + Vector3.yAxis * (spawnLocation.Size.Y / 2 + 3)
end
local STANDING_REACH = 10 -- studs from a pad's spot that count as standing on it, for the analytics

-- How far apart two pads stand, for World/Timing's check that a pad was travelled to.
local function padDistance(a: number, b: number): number
	local from, to = backSpots[a], backSpots[b]
	return if from and to then (to - from).Magnitude else 0
end

-- One set of lit things for everyone here, and who may be taken to whom (ServerScriptService/Together)
local layer = workspace:WaitForChild("LayerOne")
local items, terminals = Together.survey(layer, CollectionService:GetTagged("TaskItem"))
local together = Together.new({
	states = states, board = workspace, items = items, terminals = terminals, grey = workspace:GetAttribute("Grey") == true,
})
together:show() -- every exit shut (open on a grey map) before anyone has lit anything

-- A save as read (World/Saves.clean), into a state.
local function apply(state, data)
	state.run = data.run or 0
	state.checkpoint = math.clamp(data.checkpoint, 0, LAST_CHECKPOINT)
	state.heard, state.tasks, state.learned, state.funnel = data.heard, data.tasks, data.learned, data.funnel
	state.walked = data.walked
	state.controls = Controls.newer(data.controls, state.controls) -- one changed while the save was read is newer
	-- saves from before times were kept have neither; the seconds are play, not wall time
	state.descent = Timing.cleanDescent(data.descent)
	state.bests = Timing.cleanBests(data.bests)
end

-- What is written: a state as a save. A state whose save could not be read has no run, so it is merged into
-- whatever descent the store holds (World/Saves).
local function toData(state)
	return {
		run = if state.unread then nil else state.run,
		checkpoint = state.checkpoint, heard = state.heard, tasks = state.tasks, learned = state.learned, funnel = state.funnel,
		walked = state.walked, descent = state.descent, bests = state.bests, controls = state.controls,
	}
end

local function load(player: Player)
	local state = {
		player = player, run = 0,
		checkpoint = 0, heard = {}, tasks = {}, learned = {}, funnel = {}, dirty = false, loaded = false,
		unread = okStore, -- until the stored save is read: what is earned meanwhile is merged into it, never over it
		saving = false,
		joinedAt = os.time(), menu = false, -- wall time: a session is minutes long
		descent = Timing.fresh(), bests = Timing.cleanBests(nil),
		since = nil, -- os.clock() from when this session's play is counted into descent.elapsed; nil before play starts
		finished = nil, -- the last descent's summary, from the gate until the next descent begins
		watch = FallWatch.new(), -- deaths, from where the body went
		root = nil, -- the body being watched; a new one starts the watch again
		standing = 0, -- the pad this player last stood on in this session (0: not yet), for the analytics
		walked = {}, -- chapters reached on foot, for their badges (World/Badges.forWalk)
		menuUntil = os.clock() + MENU_WINDOW, -- the menu's go-to is open until then, or until the player leaves it
	}
	states[player] = state
	for attempt = 1, if okStore then 3 else 0 do
		local ok, data = pcall(function()
			return store:GetAsync(key(player))
		end)
		if states[player] ~= state then
			return -- left while the save was read: nothing more is kept for them
		end
		if ok then
			apply(state, Saves.clean(data))
			state.unread = false
			break
		end
		if attempt == 3 then
			warn("Progress could not be read; this session is kept and merged into the save when it can be: " .. tostring(data))
		else
			task.wait(attempt)
		end
	end
	if states[player] ~= state then
		return
	end
	state.loaded = true
	together:arrived(state) -- what this save has lit joins the server's set, and what the server has lit joins this save
	player:SetAttribute("Saved", state.checkpoint) -- the client asks again for a pad until this reaches it
	player:SetAttribute("Logs", #state.heard) -- shown in the menu and the ending: something to complete
	-- Badges for what was done before they existed, or while they could not be given
	Records.known(player, state.bests.descent)
	for _, chapter in state.walked do
		Records.award(player, { "chapter" .. chapter })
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

-- Studio refuses data stores for good; nothing is gained by trying again there.
local storeClosed = false
local function permanent(err: any): boolean
	local text = tostring(err)
	return string.find(text, "StudioAccessToApisNotAllowed", 1, true) ~= nil or string.find(text, "Studio access to APIs", 1, true) ~= nil
		or string.find(text, "from studio if API access is not enabled", 1, true) ~= nil
end

-- One write, merged with what is stored (World/Saves), so whichever server writes last nothing goes backwards.
local function writeOnce(state): (boolean, any)
	foldClock(state)
	local data = toData(state)
	local merged = nil
	local ok, err = pcall(function()
		store:UpdateAsync(key(state.player), function(old)
			merged = Saves.merge(old, data)
			return merged, { state.player.UserId }
		end)
	end)
	if ok and state.unread and merged then
		-- The save could be read at last: what it held joins this session, and this session's what it earned
		apply(state, Saves.merge(merged, toData(state)))
		state.unread = false
		local player = state.player
		if player.Parent then
			together:arrived(state)
			player:SetAttribute("Saved", state.checkpoint)
			player:SetAttribute("Logs", #state.heard)
			Records.known(player, state.bests.descent)
		end
	end
	return ok, err
end

-- Saves a state, trying up to `tries` times with a wait that doubles. Returns whether it is saved (or had nothing
-- to save). The state is held by the caller until this returns, so a player who has left is not forgotten unsaved.
local function save(state, tries: number): boolean
	if not okStore or storeClosed then
		return false
	end
	while state.saving do
		task.wait()
	end
	if state.since then
		state.dirty = true -- the descent's clock has run since the last save
	end
	if not state.loaded or not state.dirty then
		return true
	end
	state.saving = true
	local saved = false
	for attempt = 1, tries do
		state.dirty = false
		local ok, err = writeOnce(state)
		if ok then
			saved = true
			break
		end
		state.dirty = true
		if permanent(err) then
			storeClosed = true
			warn("Progress will not be saved: " .. tostring(err))
			break
		end
		warn(`Progress save failed (try {attempt} of {tries}): {err}`)
		if attempt < tries then
			task.wait(2 ^ (attempt - 1))
		end
	end
	state.saving = false
	return saved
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
		state.finished = { seconds = Timing.wholeOf(state.descent), falls = state.descent.falls, chain = state.descent.chain }
	end
	return {
		checkpoint = state.checkpoint, spot = spot, heard = state.heard, tasks = state.tasks, learned = state.learned,
		bests = state.bests, finished = state.finished, controls = state.controls,
	}
end

-- A move the player has done, so its lesson never shows again
learnedRemote.OnServerEvent:Connect(function(player: Player, id: any)
	local state = states[player]
	if state and state.loaded and Lessons.valid(id) and not table.find(state.learned, id) then
		table.insert(state.learned, id)
		state.dirty = true
		-- Where the player is now, not the deepest pad they have saved
		Analytics.event(player, "Lesson", 1, Funnel.fields(state.standing, "Lesson - " .. id))
		if id == "hook" then -- learned by taking a hold: once ever, with the seconds since this session began
			Analytics.event(player, "First Hook", os.time() - state.joinedAt, Funnel.fields(state.standing))
		end
	end
end)

controlsRemote.OnServerEvent:Connect(function(player: Player, run: any, hook: any, press: any, hints: any)
	local state = states[player]
	if not state or type(run) ~= "string" or type(hook) ~= "string" then
		return
	end
	local controls = Controls.clean({ run = run, hook = hook, press = press, hints = hints, at = os.time() })
	local now = state.controls
	if controls and (not now or now.run ~= controls.run or now.hook ~= controls.hook or now.press ~= controls.press
		or now.hints ~= controls.hints) then
		state.controls = controls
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
		FallWatch.moved(state.watch) -- sent back to the roof by the gate: not a death
		state.run += 1 -- so this descent wins over an older save of the last, whichever server writes last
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
		state.menuUntil = nil -- on a pad: the menu has been left, whatever the client says
		player:SetAttribute("Saved", index)
		startClock(state)
		-- A chapter's badge is for reaching it on foot
		local walk = Badges.forWalk(index, state.descent.carriedInto)
		local chapter = Story.hallOf[index] and Halls[Story.hallOf[index]].chapter
		if #walk > 0 and chapter and not table.find(state.walked, chapter) then
			table.insert(state.walked, chapter)
		end
		Records.award(player, walk)
		-- Timed only if each pad was travelled to, every hall's first in order (World/Timing)
		local finished, whole = Timing.reach(state.descent, index, elapsed(state), padDistance)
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

-- The menu's buttons are on the client; whether this is a solo server is the server's to say: a reserved server is
-- one (Menu.server teleports solo players to one), and in Studio, where nobody can be moved, the Solo button's
-- answer marks the player (ChoseSolo, set by Menu.server).
local function solo(player: Player): boolean
	return game.PrivateServerId ~= "" or player:GetAttribute("ChoseSolo") == true
end

-- The menu's buttons are on the client.
menuClosed.OnServerEvent:Connect(function(player: Player)
	local state = states[player]
	if state and state.loaded and not state.menu then
		state.menu = true
		startClock(state)
		mark(player, Funnel.step("Menu Closed"), { CustomField01 = if solo(player) then "Mode - Solo" else "Mode - Multiplayer" })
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
	state.menuUntil = nil
	player:SetAttribute("Saved", index)
	-- No chapter badge: those are for chapters reached on foot. Taken to the gate itself: the descent ends here, so
	-- the ending is told, without a time (a carried descent has none) and without the gate's badges.
	if index == LAST_CHECKPOINT then
		state.finished = { falls = state.descent.falls, chain = state.descent.chain }
		timed:FireClient(player, { descent = state.finished })
	end
	task.spawn(pcall, player.RequestStreamAroundAsync, player, spot, 5)
	carriedRemote:FireClient(player, spot, index, mate.DisplayName)
	return "going"
end

-- A death: one count, for the ending, the no-fall badge and the analytics alike. pad: where the player is put
-- back, or the pad they last stood on.
local function died(player: Player, state, pad: number)
	state.descent.falls += 1
	state.dirty = true
	player:SetAttribute("Falls", state.descent.falls)
	Analytics.event(player, "Fall", 1, Funnel.fields(pad))
end

-- The client's word of a death: counted unless its put-back was already seen (World/FallWatch.report).
local diedRemote = Instance.new("RemoteEvent")
diedRemote.Name = "Died"
diedRemote.Parent = remotes
local diedPace = Funnel.pace(0.5)
diedRemote.OnServerEvent:Connect(function(player: Player)
	local state = states[player]
	if state and state.loaded and diedPace:allow(player, os.clock()) and FallWatch.report(state.watch, os.clock()) then
		died(player, state, state.standing)
	end
end)
Players.PlayerRemoving:Connect(function(player: Player)
	diedPace:forget(player)
end)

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
			if root ~= state.root then
				state.root = root -- a new body: it is put where the player belongs, which is no death
				FallWatch.moved(state.watch)
			end
			local on = FallWatch.nearest(root.Position, backSpots, STANDING_REACH)
			if on then
				state.standing = on
			end
			local back = FallWatch.step(state.watch, root.Position, dt, backSpots, os.clock())
			if back then
				died(player, state, back)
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
	local state = states[player]
	if state and state.loaded and game.PrivateServerId ~= "" then
		-- A solo server skips the menu, so its step is taken here, as solo
		state.menu = true
		mark(player, Funnel.step("Menu Closed"), { CustomField01 = "Mode - Solo" })
	end
end

-- The Mouth (Build/Proof), from the menu: the client moves itself there; it is no death, and no progress.
local goToMouth = Instance.new("RemoteEvent")
goToMouth.Name = "GoToMouth"
goToMouth.Parent = remotes
goToMouth.OnServerEvent:Connect(function(player: Player)
	local state = states[player]
	if state then
		FallWatch.moved(state.watch)
	end
end)

-- In Studio, DevWarp moves the player as a checkpoint would; the client says so, and it is no death.
if game:GetService("RunService"):IsStudio() then
	local devMoved = Instance.new("RemoteEvent")
	devMoved.Name = "DevMoved"
	devMoved.Parent = remotes
	devMoved.OnServerEvent:Connect(function(player: Player)
		local state = states[player]
		if state then
			FallWatch.moved(state.watch)
		end
	end)
end
Players.PlayerAdded:Connect(joined)
for _, player in Players:GetPlayers() do
	if not states[player] then
		task.spawn(joined, player)
	end
end

-- States still being saved after their player has gone: kept until saved or out of tries, and waited for on close.
local leaving = {}
local function saveAndLet(state, tries: number)
	leaving[state] = true
	save(state, tries)
	leaving[state] = nil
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
	states[player] = nil
	if state then
		task.spawn(saveAndLet, state, LEAVE_TRIES)
	end
end)
game:BindToClose(function()
	for _, state in states do
		task.spawn(saveAndLet, state, CLOSE_TRIES)
	end
	-- Every pending save, including players who left a moment ago; Roblox gives a closing server 30 s
	local deadline = os.clock() + 27
	while next(leaving) and os.clock() < deadline do
		task.wait()
	end
end)

-- Saved now, before a solo teleport (Menu.server): the new server must read this, not an older save.
local saveNow = Instance.new("BindableFunction")
saveNow.Name = "SaveNow"
saveNow.OnInvoke = function(player: Player): boolean
	local state = states[player]
	return if state then save(state, TELEPORT_TRIES) else true
end
saveNow.Parent = script

while task.wait(SAVE_INTERVAL) do
	for _, state in states do
		task.spawn(save, state, 1)
	end
end
