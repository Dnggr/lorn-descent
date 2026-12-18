-- Gathers what is happening for World.Lessons, marks a lesson learned when the player does the move, and shows
-- the lesson the teacher picks. Client only; the choosing is in World.Lessons.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local C = require(script.Parent.Config)
local Lessons = require(script.Parent.Parent:WaitForChild("World"):WaitForChild("Lessons"))

local LOOK_EVERY = 0.15 -- seconds between looks at the world; doing a move is noticed every frame
local CRAWL_NEAR = 16
local INPUT = {
	[Enum.PreferredInput.Touch] = "Touch",
	[Enum.PreferredInput.Gamepad] = "Gamepad",
}

local Tutor = {}
Tutor.__index = Tutor

-- hud: has lesson(text?). remote: tells the server a lesson is learned.
function Tutor.new(hud, remote: RemoteEvent)
	return setmetatable({
		hud = hud, remote = remote, teacher = Lessons.teacher(), learned = {}, ready = false,
		clock = 0, lookIn = 0, facts = {}, hookedFor = 0, idleFor = 0, wasHooked = false, gripSeen = false, shown = nil,
		fellUntil = 0, -- after a death by falling, the red ring's lesson is shown back on the pad until then
		controls = nil, -- how the hook is held and slide and let-out pressed (Movement/Controls), so lessons name the right way; set by the client
		shownHook = nil,
	}, Tutor)
end

-- Lessons learned on earlier visits. Until then (or until the save is given up on) nothing is taught.
function Tutor:load(list: { string }?)
	for _, id in list or {} do
		if Lessons.valid(id) then
			self.learned[id] = true
		end
	end
	self.ready = true
end

function Tutor:learn(id: string)
	if not self.learned[id] then
		self.learned[id] = true
		self.remote:FireServer(id)
	end
end

-- The controller's one-off events: "Hook" is a hold taken.
function Tutor:event(name: string, controller)
	if name ~= "Hook" then
		return
	end
	self:learn("hook")
	local rope = controller.rope
	if rope and rope.zip then
		self:learn("wire")
	end
	if controller.state == "Air" and controller.velocity.Y < -25 then
		self:learn("tear") -- hooked while falling, in time
	end
end

-- The player died in a fall: once back on a pad, tell them why the hook could not save it.
function Tutor:fell()
	self.fellUntil = self.clock + 10
end

local function menuOrVoice(): boolean
	local player = Players.LocalPlayer
	local gui = player:FindFirstChild("PlayerGui")
	local panel = gui and gui:FindFirstChild("Panel")
	return player:GetAttribute("Card") == true or (gui ~= nil and gui:FindFirstChild("MainMenu") ~= nil)
		or (panel ~= nil and (panel :: ScreenGui).Enabled)
end

function Tutor:look(controller)
	local state, speed = controller.state, controller.velocity.Magnitude
	local hooked = controller.rope ~= nil and controller.rope.length ~= nil
	local aim = if controller.rope then nil else controller:aim()
	-- Red: the ring has just turned red with a hold in reach (time left to learn), or the player is back on a pad
	-- after a fall
	local red = (aim ~= nil and controller:fallingTooFast()) or (self.clock < self.fellUntil and state == "Ground")
	local facts = {
		card = state == "Dead" or menuOrVoice(),
		red = red,
		aimHold = aim ~= nil and not red,
		aimWire = aim ~= nil and not red and aim.Instance:GetAttribute("ZipWire") == true,
		hanging = self.idleFor > 2,
		swinging = hooked and state == "Air" and speed > 35 and self.hookedFor > 1,
		running = state == "Ground" and speed > 24,
		gripLow = hooked and controller.stamina < 35,
	}
	local flat = controller.velocity * Vector3.new(1, 0, 1)
	if state == "Air" and not controller.rope and flat.Magnitude > C.WallRunMinSpeed then
		local side = flat.Unit:Cross(Vector3.yAxis)
		facts.wallNear = controller:wallAt(side, C.WallReach + 2) ~= nil or controller:wallAt(-side, C.WallReach + 2) ~= nil
	end
	if workspace:GetAttribute("Tight") == true then
		for _, spot in CollectionService:GetTagged("CrawlMouth") do
			if (spot.Position - controller.root.Position).Magnitude < CRAWL_NEAR then
				facts.crawl = true
				break
			end
		end
	end
	return facts
end

-- Every physics step, after the controller's.
function Tutor:step(dt: number, controller)
	self.clock += dt
	local state = controller.state
	local hooked = controller.rope ~= nil and controller.rope.length ~= nil
	local reeling = hooked and (controller.rope.reel or 0) ~= 0 -- held or tapped (Movement/Controls)
	self.hookedFor = if hooked then self.hookedFor + dt else 0
	self.idleFor = if hooked and not reeling then self.idleFor + dt else 0

	-- Doing the move is what learns it
	if reeling then
		self:learn("reel")
	end
	if self.wasHooked and not controller.rope and state == "Air" and Lessons.flung(controller.velocity) then
		self:learn("fling")
	end
	self.wasHooked = hooked
	if state == "WallRun" then
		self:learn("wallrun")
	elseif state == "Slide" then
		-- Low on the ground is always "Slide" to the controller: with the speed for it a slide, under a roof a crawl
		if controller.sliding then
			self:learn("slide")
		elseif not self.learned.crawl and not controller:canStand() then
			self:learn("crawl")
		end
	end
	if hooked and controller.stamina < 35 then
		self.gripSeen = true
	elseif self.gripSeen and state == "Ground" and controller.stamina >= C.MaxStamina then
		self:learn("grip") -- rested it once, so knows how
	end

	if not self.ready then
		return
	end
	self.lookIn -= dt
	if self.lookIn <= 0 then
		self.lookIn = LOOK_EVERY
		self.facts = self:look(controller)
	end
	local id = self.teacher:step(self.clock, self.facts, self.learned)
	local hook = if self.controls then self.controls.hook else nil
	local press = if self.controls then self.controls.press else nil
	local way = (hook or "") .. (press or "")
	if id ~= self.shown or (id and way ~= self.shownHook) then
		self.shown, self.shownHook = id, way
		self.hud.lesson(if id then Lessons.text(id, INPUT[UserInputService.PreferredInput] or "Keyboard", hook, press) else nil)
	end
end

return Tutor
