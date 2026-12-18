-- Playing together, on the server: the one set of lit things for everyone here, and who may be taken to whom.
-- Progress owns the players' saves and calls this; a test makes its own with stand-in players (World/Team has the rule).
--
-- What is lit shows to every client as workspace attributes "Lit6_2", and each hall's exit as "Open6", so a player
-- who joins later sees the state as it is.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local World = ReplicatedStorage:WaitForChild("World")
local Tasks = require(World:WaitForChild("Tasks"))
local Team = require(World:WaitForChild("Team"))
local Funnel = require(World:WaitForChild("Funnel"))

local ITEM_REACH = 16 -- studs: the prompt is used from 11; a little more for the body's lag on the server

local Together = {}
Together.__index = Together

export type Options = {
	states: { [any]: any }, -- player -> Progress's state: { loaded, tasks, checkpoint, menu, menuUntil, dirty }
	board: Instance, -- where the attributes go: the workspace
	items: { [string]: Vector3 }, -- "6.2" -> where it stands
	terminals: { Vector3 },
	grey: boolean?,
}

function Together.new(options: Options)
	local self = setmetatable({}, Together)
	self.states, self.board, self.items, self.terminals, self.grey = options.states, options.board, options.items, options.terminals, options.grey
	self.lit = {} :: { [string]: boolean }
	self.taskPace = Funnel.pace(0.4) -- a thing to switch on takes a held second to use
	self.joinPace = Funnel.pace(5)
	return self
end

-- Where each thing to switch on stands, and each terminal, from the map the server holds whole.
function Together.survey(layer: Instance, tagged: { Instance }): ({ [string]: Vector3 }, { Vector3 })
	local items = {}
	for _, model in tagged do
		local hall, index = model:GetAttribute("Chapter"), model:GetAttribute("Index")
		local body = model:IsA("Model") and model.PrimaryPart
		if type(hall) == "number" and type(index) == "number" and body then
			items[Tasks.key(hall, index)] = body.Position
		end
	end
	local terminals = {}
	for _, part in layer:GetDescendants() do
		if part.Name == "Terminal" and part:IsA("BasePart") and part:GetAttribute("Index") then
			table.insert(terminals, part.Position)
		end
	end
	return items, terminals
end

function Together:show()
	for hall in ipairs(Tasks) do
		for index = 1, Tasks[hall].need do
			local name = Tasks.key(hall, index)
			local attribute = Team.attribute(name)
			if (self.board:GetAttribute(attribute) == true) ~= (self.lit[name] == true) then
				self.board:SetAttribute(attribute, if self.lit[name] then true else nil)
			end
		end
		local open = Tasks.complete(self.lit, hall) or self.grey == true -- a grey map opens every way down
		if self.board:GetAttribute("Open" .. hall) ~= open then
			self.board:SetAttribute("Open" .. hall, open)
		end
	end
end

-- Keys lit: into the server's set and into the save of everyone here.
function Together:share(keys: { string })
	for _, name in keys do
		if Team.valid(name) then
			self.lit[name] = true
		end
	end
	for _, state in self.states do
		if state.loaded and #Team.merge(state.tasks, keys) > 0 then
			state.dirty = true
		end
	end
	self:show()
end

-- A save just read: what it has lit joins the server's set, and what the server has lit joins it.
function Together:arrived(state)
	local mine = {}
	for _, name in state.tasks do
		if Team.valid(name) and not table.find(mine, name) then
			table.insert(mine, name)
		end
	end
	state.tasks = mine
	local here = {}
	for name in self.lit do
		table.insert(here, name)
	end
	if #Team.merge(state.tasks, here) > 0 then
		state.dirty = true
	end
	self:share(mine)
end

-- Everything any player here has lit, as the server's set again (after one of them starts a new descent).
function Together:gather()
	local lists = {}
	for _, state in self.states do
		if state.loaded then
			table.insert(lists, state.tasks)
		end
	end
	self.lit = Team.union(lists)
	self:show()
end

local function rootOf(player): BasePart?
	return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
end

-- A player asks to switch a thing on. They must be at it, and it must be off. Returns how many of that hall's are
-- now on, or nil if refused.
function Together:light(player, hall: any, index: any, now: number): number?
	local state = self.states[player]
	local spec = type(hall) == "number" and Tasks[hall]
	if not state or not state.loaded or not spec or type(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > spec.need then
		return nil
	end
	if not self.taskPace:allow(player, now) then
		return nil
	end
	local name = Tasks.key(hall, index)
	local at = self.items[name]
	local root = rootOf(player)
	if not at or not root or (root.Position - at).Magnitude > ITEM_REACH or self.lit[name] then
		return nil
	end
	self:share({ name })
	return (Tasks.count(self.lit, hall))
end

function Together:atTerminal(player): boolean
	local root = rootOf(player)
	if not root then
		return false
	end
	for _, at in self.terminals do
		if (root.Position - at).Magnitude <= Team.JOIN_REACH then
			return true
		end
	end
	return false
end

-- "Take me to that player", from a terminal or from the menu before it is closed. Returns "going" and the pad that
-- player last saved, or why not.
function Together:goTo(player, mate, from: any, now: number): (string, number?)
	local state = self.states[player]
	if not state or not state.loaded then
		return "not now", nil
	end
	local theirs = mate and mate ~= player and self.states[mate]
	if not theirs or not theirs.loaded or not Team.canJoin(state.checkpoint, theirs.checkpoint) then
		return "not deeper", nil
	end
	-- The menu's way is only before the player first leaves it, and only within the window the server opened when
	-- the save was read (menuUntil): a client that never says the menu closed does not keep it open.
	local fromMenu = from == "menu" and not state.menu and state.menuUntil ~= nil and now <= state.menuUntil
	if not (fromMenu or (from == "terminal" and self:atTerminal(player))) then
		return "not here", nil
	end
	if not self.joinPace:allow(player, now) then
		return "wait", nil
	end
	return "going", theirs.checkpoint
end

function Together:forget(player)
	self.taskPace:forget(player)
	self.joinPace:forget(player)
end

return Together
