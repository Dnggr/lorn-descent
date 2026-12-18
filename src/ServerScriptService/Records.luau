-- Badges and the board of best descents, for Progress to call. Everything here fails quietly: in Studio data stores
-- are closed and badges cannot be given, and a game that cannot reach either must still play.
local BadgeService = game:GetService("BadgeService")
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local World = ReplicatedStorage:WaitForChild("World")
local Badges = require(World:WaitForChild("Badges"))
local Board = require(World:WaitForChild("Board"))

local READ_EVERY = 60 -- seconds the board read from the store is kept before it is read again

local Records = {}

local okStore, store = pcall(function()
	return DataStoreService:GetOrderedDataStore(Board.STORE)
end)

-- Badges -------------------------------------------------------------------------------------------

local given = {} -- player -> { key -> true }, so nothing is asked of BadgeService twice in a session

function Records.award(player: Player, keys: { string })
	for _, key in keys do
		local id = Badges.id(key)
		local mine = given[player]
		if not id or not mine or mine[key] then
			continue
		end
		mine[key] = true
		task.spawn(function()
			local ok, err = pcall(function()
				BadgeService:AwardBadge(player.UserId, id)
			end)
			if not ok then
				warn(`Badge {key} not given: {err}`)
			end
		end)
	end
end

-- The board ------------------------------------------------------------------------------------------

local page = nil -- the last page read: { key, value }
local readAt = -math.huge
local names = {} -- userId -> name, from Roblox, never from a client
local bests = {} -- player -> their best descent in whole seconds, from their save

local function nameOf(userId: number): string
	if names[userId] then
		return names[userId]
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	if ok and type(name) == "string" then
		names[userId] = name
		return name
	end
	return "someone"
end

local function read()
	if not okStore or os.clock() - readAt < READ_EVERY then
		return
	end
	readAt = os.clock()
	local ok, result = pcall(function()
		return store:GetSortedAsync(true, Board.READ):GetCurrentPage()
	end)
	if ok then
		page = result
	end
end

-- A time to the board, from the server's own record of a whole descent.
function Records.post(player: Player, seconds: number)
	local score = Board.score(seconds)
	if not score then
		return
	end
	if player.Parent then -- not for one who has gone: nothing would clear it
		bests[player] = Board.keep(bests[player], score)
	end
	if not okStore then
		return
	end
	task.spawn(function()
		local ok, err = pcall(function()
			store:UpdateAsync(Board.key(player.UserId), function(old)
				return Board.keep(old, score)
			end)
		end)
		if ok then
			readAt = -math.huge -- read again, so the new time shows
		else
			warn("Board not written: " .. tostring(err))
		end
	end)
end

-- The player's best from their save, for their own line when they are not in the places read.
function Records.known(player: Player, seconds: number?)
	if not player.Parent then
		return -- left while their save was read: PlayerRemoving has already cleared them, nothing is kept
	end
	given[player] = given[player] or {}
	if seconds then
		bests[player] = Board.keep(bests[player], Board.score(seconds) or seconds)
	end
end

local remotes = Instance.new("Folder")
remotes.Name = "RecordRemotes"
local getBoard = Instance.new("RemoteFunction")
getBoard.Name = "GetBoard"
getBoard.Parent = remotes
remotes.Parent = ReplicatedStorage

-- { lines = { "1  name  41:07", ... }, mine = "you  14th  41:07" }; with no store, no lines.
getBoard.OnServerInvoke = function(player: Player)
	read()
	local lines = {}
	local place = nil
	if page then
		for at, entry in Board.top(page, Board.SHOWN) do
			table.insert(lines, Board.line(at, nameOf(entry.userId), entry.seconds))
		end
		place = Board.place(page, player.UserId)
	end
	return { lines = lines, mine = Board.mine(place, bests[player]), has = bests[player] ~= nil }
end

Players.PlayerRemoving:Connect(function(player: Player)
	given[player], bests[player] = nil, nil
end)

return Records
