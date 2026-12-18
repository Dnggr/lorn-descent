-- Lessons at the moment they are needed. Pure: the client says what is happening (facts), and which lessons the
-- player has learned by doing the move; the teacher says which one lesson to show now, if any.
--
-- Facts (all optional booleans):
--   aimHold   a hold is in reach and the ring is on it      red       the ring is red: falling too fast to hook
--   aimWire   the hold in reach is a wire                       hanging   hooked and not reeling for 2 s
--   swinging  hooked, in the air and moving fast               wallNear  in the air at speed with a wall beside
--   running   sprinting on the ground                          crawl     at the mouth of a low way through
--   gripLow   hooked and stamina running out                   card      a title card or a voice is on screen
local Lessons = {}

Lessons.QUIET = 4 -- seconds of nothing between two lessons
Lessons.SHORTEST = 4 -- a lesson stays this long even when its moment passes, to be read
Lessons.LONGEST = 9 -- and goes away after this long if the player does not take it up
Lessons.AGAIN = 40 -- before a lesson not taken up can come back

-- Most urgent first. Each is learned by doing it (see the client's Tutor), never by reading it.
local LIST = {
	{
		-- Urgent: shown at once, quiet or not, over any other. Its words fit both moments it comes at: the ring just
		-- gone red in a fall, and back on a pad after a fall the hook could not catch.
		id = "tear", when = "red", urgent = true,
		Keyboard = "Red ring: falling too fast for the hook to hold. Hook before the drop, not in it.",
		Touch = "Red ring: falling too fast for the hook to hold. Hook before the drop, not in it.",
		Gamepad = "Red ring: falling too fast for the hook to hold. Hook before the drop, not in it.",
	},
	{
		id = "grip", when = "gripLow",
		Keyboard = "Your grip is going. Find a floor and it comes back.",
		Touch = "Your grip is going. Find a floor and it comes back.",
		Gamepad = "Your grip is going. Find a floor and it comes back.",
	},
	{
		id = "crawl", when = "crawl",
		-- Down is kept while the roof is low (Controller.stepGround), so the key is only held to get in
		Keyboard = "The way on is low. C to get down; you stay down while the roof is low.",
		Touch = "The way on is low. SLIDE to get down; you stay down while the roof is low.",
		Gamepad = "The way on is low. B to get down; you stay down while the roof is low.",
	},
	{
		id = "wire", when = "aimWire",
		Keyboard = "A wire. Hook it and you roll down along it.",
		Touch = "A wire. Hook it and you roll down along it.",
		Gamepad = "A wire. Hook it and you roll down along it.",
	},
	{
		id = "hook", when = "aimHold",
		Keyboard = "Hooks, rings and lit steel hold. HOLD LEFT MOUSE on one to hook.",
		Touch = "Hooks, rings and lit steel hold. HOLD the HOOK button on one.",
		Gamepad = "Hooks, rings and lit steel hold. HOLD R2 on one to hook.",
		-- With the hook set to click (Movement/Controls)
		click = {
			Keyboard = "Hooks and rings hold. CLICK on one to hook, again to let go.",
			Touch = "Hooks and rings hold. TAP HOOK on one, tap again to let go.",
			Gamepad = "Hooks and rings hold. PRESS R2 on one to hook, again to let go.",
		},
	},
	{
		id = "reel", when = "hanging",
		Keyboard = "E pulls you up the rope. Tap Q: it lets out a length, tap to stop.",
		Touch = "IN pulls you up the rope. Tap OUT: it lets out a length.",
		Gamepad = "R1 pulls you up the rope. Tap L1: it lets out a length.",
		-- With slide and let-out held (Movement/Controls)
		held = {
			Keyboard = "E pulls you up the rope. Q lets it out.",
			Touch = "IN pulls you up the rope. OUT lets it out.",
			Gamepad = "R1 pulls you up the rope. L1 lets it out.",
		},
	},
	{
		id = "fling", when = "swinging",
		Keyboard = "Let go of the mouse at speed and you fly on.",
		Touch = "Let go of HOOK at speed and you fly on.",
		Gamepad = "Let go of R2 at speed and you fly on.",
		click = {
			Keyboard = "Click again at speed and you fly on.",
			Touch = "Tap HOOK again at speed and you fly on.",
			Gamepad = "Press R2 again at speed and you fly on.",
		},
	},
	{
		id = "wallrun", when = "wallNear",
		Keyboard = "Keep running at a wall beside you and you run along it. SPACE leaps off.",
		Touch = "Keep running at a wall beside you and you run along it. JUMP leaps off.",
		Gamepad = "Keep running at a wall beside you and you run along it. A leaps off.",
	},
	{
		id = "slide", when = "running",
		Keyboard = "Tap C while running: you slide until you slow. Tap again to stand.",
		Touch = "Tap SLIDE while running: you slide until you slow.",
		Gamepad = "Tap B while running: you slide until you slow.",
		held = {
			Keyboard = "C while running: slide, and keep your speed.",
			Touch = "SLIDE while running: slide, and keep your speed.",
			Gamepad = "B while running: slide, and keep your speed.",
		},
	},
}
local BY_ID = {}
Lessons.IDS = {}
for _, lesson in LIST do
	BY_ID[lesson.id] = lesson
	table.insert(Lessons.IDS, lesson.id)
end

-- input: "Keyboard", "Touch" or "Gamepad"; anything else reads as keyboard. hook: how the hook is held, press:
-- whether slide and let-out are tapped or held (Movement/Controls); "hold" and "tap" when not given.
function Lessons.text(id: string, input: string, hook: string?, press: string?): string
	local lesson = BY_ID[id]
	if hook == "click" and lesson.click then
		lesson = lesson.click
	elseif press == "hold" and lesson.held then
		lesson = lesson.held
	end
	return lesson[input] or lesson.Keyboard
end

-- Whether letting go of the rope at this velocity is a fling: carried on across at speed, not dropped after
-- reeling straight up, nor falling.
local FLING_SPEED = 30 -- studs a second across the ground
function Lessons.flung(velocity: Vector3): boolean
	local across = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	return across >= FLING_SPEED and velocity.Y > -25
end

function Lessons.valid(id: any): boolean
	return type(id) == "string" and BY_ID[id] ~= nil
end

local Teacher = {}
Teacher.__index = Teacher

function Lessons.teacher()
	return setmetatable({ current = nil, shownAt = 0, quietUntil = -math.huge, again = {} }, Teacher)
end

function Teacher:hide(now: number, taken: boolean)
	if not taken then
		self.again[self.current] = now + Lessons.AGAIN
	end
	self.current = nil
	self.quietUntil = now + Lessons.QUIET
end

-- now: seconds. learned: { [id] = true }. Returns the id of the lesson to show, or nil.
function Teacher:step(now: number, facts, learned): string?
	-- An urgent lesson whose moment has come takes over at once, quiet or not
	if not facts.card then
		for _, lesson in LIST do
			if lesson.urgent and lesson.id ~= self.current and not learned[lesson.id] and facts[lesson.when]
				and now >= (self.again[lesson.id] or -math.huge) then
				self.current, self.shownAt = lesson.id, now
				return lesson.id
			end
		end
	end
	local current = self.current
	if current then
		if learned[current] then
			self:hide(now, true)
		elseif facts.card then
			self.current = nil -- put away, not given up on
		else
			local shown = now - self.shownAt
			if shown > Lessons.LONGEST or (shown > Lessons.SHORTEST and not facts[BY_ID[current].when]) then
				self:hide(now, false)
			end
		end
		if self.current then
			return self.current
		end
	end
	if facts.card or now < self.quietUntil then
		return nil
	end
	for _, lesson in LIST do
		if not learned[lesson.id] and facts[lesson.when] and now >= (self.again[lesson.id] or -math.huge) then
			self.current, self.shownAt = lesson.id, now
			return lesson.id
		end
	end
	return nil
end

return Lessons
