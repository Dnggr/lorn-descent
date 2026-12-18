-- Minimal monochrome HUD: reticle, stamina, health, speed, depth, passing lines, fade. Client only.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local C = require(script.Parent.Config)
local Controls = require(script.Parent.Controls)
local Motion = require(script.Parent.Motion)
local Readout = require(script.Parent.Parent:WaitForChild("World"):WaitForChild("Readout"))

local WHITE = Color3.new(1, 1, 1)
local RED = Color3.fromRGB(255, 70, 50)
local TRACK = 140 -- pixels from roof to gate on the descent mark
-- Holds in reach are marked with small white dots (Controls.hints): found by the HUD, not by colour in the world
local DOTS = 6
local DOT_CONE = 0.5 -- cosine: within 60 degrees of the line of sight
local DOTS_EVERY = 0.12

local function make(class: string, props, parent: Instance?)
	local instance = Instance.new(class)
	for key, value in props do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

local function bar(parent, y: number, width: number)
	local back = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, y), Size = UDim2.fromOffset(width, 3),
		BackgroundColor3 = WHITE, BackgroundTransparency = 0.85, BorderSizePixel = 0,
	}, parent)
	return make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = WHITE, BorderSizePixel = 0,
	}, back)
end

local READABLE = 0.35 -- the dark edge's transparency on lines that must be read

local function label(parent, props)
	return make("TextLabel", {
		BackgroundTransparency = 1, Font = Enum.Font.RobotoMono, TextColor3 = WHITE, TextSize = 13,
		AnchorPoint = props.AnchorPoint, Position = props.Position, Size = props.Size,
		TextTransparency = props.TextTransparency or 0, Text = "",
		-- Lines that must be read anywhere (a lesson, a pad, a hall's time) get a soft dark edge: thin white alone
		-- is lost on the sunlit roof. The edge fades with the text.
		TextStrokeColor3 = Color3.new(0, 0, 0), TextStrokeTransparency = props.stroke or 1,
	}, parent)
end

local Hud = {}

function Hud.create()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local gui = make("ScreenGui", { Name = "MovementHud", ResetOnSpawn = false, IgnoreGuiInset = true }, playerGui)
	local fadeGui = make("ScreenGui", {
		Name = "Fade", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 10,
	}, playerGui)
	local fade = make("Frame", {
		Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1,
	}, fadeGui)

	local reticle = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(4, 4),
		BackgroundColor3 = WHITE, BorderSizePixel = 0, Rotation = 45,
	}, gui)
	local ring = make("UIStroke", { Color = WHITE, Thickness = 1, Transparency = 1 }, make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(18, 18),
		BackgroundTransparency = 1, Rotation = 45,
	}, gui))

	local dots = {}
	for index = 1, DOTS do
		dots[index] = make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(4, 4), Rotation = 45, Visible = false,
			BackgroundColor3 = WHITE, BackgroundTransparency = 0.35, BorderSizePixel = 0,
		}, gui)
	end
	local marked: { { part: BasePart, point: Vector3 } } = {}
	local dotsAt = 0
	local sight = RaycastParams.new()
	sight.FilterType = Enum.RaycastFilterType.Exclude

	-- The corners of the view fall away into dark, as through a lens
	-- On a long fall they close in and deepen (hud.edges), so the void is felt coming.
	local edges = make("ScreenGui", { Name = "Vignette", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = -1 }, playerGui)
	local sides = {}
	for _, edge in { { 90, false, false }, { 90, true, false }, { 0, false, true }, { 0, true, true } } do
		local frame = make("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 }, edges)
		local gradient = make("UIGradient", { Rotation = edge[1] }, frame)
		table.insert(sides, { frame = frame, gradient = gradient, far = edge[2], across = edge[3] })
	end
	local closing = -1
	local function close(amount: number)
		closing = amount
		local dark = 0.72 - 0.6 * amount
		for _, side in sides do
			local depth = if side.across then 0.22 + 0.16 * amount else 0.3 + 0.18 * amount
			side.frame.Size = if side.across then UDim2.fromScale(depth, 1) else UDim2.fromScale(1, depth)
			side.frame.Position = if not side.far then UDim2.fromScale(0, 0)
				elseif side.across then UDim2.fromScale(1 - depth, 0)
				else UDim2.fromScale(0, 1 - depth)
			side.gradient.Transparency = if side.far then NumberSequence.new(1, dark) else NumberSequence.new(dark, 1)
		end
	end
	close(0)

	local stamina = bar(gui, -46, 220)
	local health = bar(gui, -38, 220)
	local speed = label(gui, {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -54), Size = UDim2.fromOffset(240, 16),
		TextTransparency = 0.3,
	})
	local hints = label(gui, {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14), Size = UDim2.new(1, -40, 0, 16),
		TextTransparency = 0.45,
	})
	-- What the keys do follows how the player runs and holds the hook (Movement/Controls; hud.controls)
	local shownControls = Controls.new()
	local function refreshHints()
		local preferred = UserInputService.PreferredInput
		hints.Text = Controls.hints(if preferred == Enum.PreferredInput.Touch then "Touch"
			elseif preferred == Enum.PreferredInput.Gamepad then "Gamepad"
			else "Keyboard", shownControls)
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refreshHints)
	refreshHints()

	-- How far down, top right: metres, and a thin line from the roof to the gate that fills as the player descends
	local depth = label(gui, {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 0, 60), Size = UDim2.fromOffset(160, 16),
		TextTransparency = 0.5,
	})
	depth.TextXAlignment = Enum.TextXAlignment.Right
	local track = make("Frame", {
		Name = "DepthTrack", -- MatesClient adds the others' ticks to it
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -25, 0, 82), Size = UDim2.fromOffset(1, TRACK),
		BackgroundColor3 = WHITE, BackgroundTransparency = 0.88, BorderSizePixel = 0,
	}, gui)
	local filled = make("Frame", {
		Size = UDim2.fromScale(1, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.5, BorderSizePixel = 0,
	}, track)
	local here = make("Frame", { -- a short tick where the player is
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(5, 1),
		BackgroundColor3 = WHITE, BackgroundTransparency = 0.35, BorderSizePixel = 0,
	}, track)
	local shownMetres = -1

	-- Moves linked (Movement/Flow): a small number under the reticle, from the third link, gone when the chain ends
	local chain = label(gui, {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 16), Size = UDim2.fromOffset(60, 14),
		TextTransparency = 1,
	})
	chain.TextSize = 12

	-- A line that comes and goes below the middle of the view: a checkpoint reached
	local notice = label(gui, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.7), Size = UDim2.fromOffset(420, 20),
		TextTransparency = 1, stroke = READABLE,
	})
	notice.TextSize = 15
	local noticeCount = 0
	-- Just under it, the lesson of the moment (see Movement/Tutor)
	local lesson = label(gui, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.75), Size = UDim2.new(1, -40, 0, 20),
		TextTransparency = 1, stroke = READABLE,
	})
	lesson.TextSize = 15
	lesson.TextColor3 = Color3.fromRGB(255, 236, 206) -- the warm white of the prompts: something to do
	-- On touch the key hints are empty and the buttons take the lower right: the lesson goes to the bottom, in two
	-- lines left of the SLIDE button (checked for a phone at 844x390)
	local function placeLesson()
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		lesson.AnchorPoint = if touch then Vector2.new(0.5, 1) else Vector2.new(0.5, 0.5)
		lesson.Position = if touch then UDim2.new(0.5, 0, 1, -6) else UDim2.fromScale(0.5, 0.75)
		lesson.Size = if touch then UDim2.new(1, -480, 0, 34) else UDim2.new(1, -40, 0, 20)
		lesson.TextWrapped = touch
		lesson.TextSize = if touch then 13 else 15
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(placeLesson)
	placeLesson()

	-- The word after a fall sits above the black of the fade
	local fallGui = make("ScreenGui", { Name = "Fallen", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 11 }, playerGui)
	local fallen = label(fallGui, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -40, 0, 24),
		TextTransparency = 1, stroke = READABLE,
	})
	fallen.TextSize = 18

	local hud = {}

	-- The settings changed (or were read from the save): the hint line says what the keys do now.
	function hud.controls(controls)
		shownControls = controls
		refreshHints()
	end

	function hud.update(controller)
		local attached = controller.rope ~= nil
		local aim = if attached then nil else controller:aim()
		local inRange = attached or aim ~= nil
		-- The ring sits on the hold the hook would take, which need not be dead centre
		local spot = if aim then workspace.CurrentCamera:WorldToViewportPoint(aim.Position) else nil
		ring.Parent.Position = if spot then UDim2.fromOffset(spot.X, spot.Y) else UDim2.fromScale(0.5, 0.5)
		local red = not attached and controller:fallingTooFast()
		-- The ring is a setting; red (the hook would tear out) is always shown while a hold is in reach
		ring.Transparency = if inRange and (Controls.showRing(shownControls) or red) then 0.1 else 1
		ring.Color = if red then RED else WHITE
		-- The dots: which holds, a few times a second (the controller already keeps the holds in reach); where, every frame
		local camera = workspace.CurrentCamera
		if os.clock() >= dotsAt then
			dotsAt = os.clock() + DOTS_EVERY
			table.clear(marked)
			if Controls.showDots(shownControls) and not attached and controller.holds then
				local origin, look = camera.CFrame.Position, camera.CFrame.LookVector
				local parts, points = {}, {}
				for _, part in controller.holds do
					if part.Parent then
						table.insert(parts, part)
						table.insert(points, Motion.nearestOnBox(part.CFrame, part.Size, origin, look))
					end
				end
				sight.FilterDescendantsInstances = { controller.character }
				for _, index in Motion.dots(origin, look, points, C.GrappleRange, DOT_CONE, DOTS) do
					local point = points[index]
					local blocked = workspace:Raycast(origin, point - origin, sight)
					if not blocked or blocked.Instance == parts[index] or (blocked.Position - point).Magnitude < 1.5 then
						table.insert(marked, { part = parts[index], point = point })
					end
				end
			end
		end
		for index, dot in dots do
			local mark = marked[index]
			local spot, visible = nil, false
			if mark and mark.part.Parent then
				local at, onScreen = camera:WorldToViewportPoint(mark.point)
				spot, visible = at, onScreen
			end
			dot.Visible = visible
			if visible then
				local target = aim ~= nil and aim.Instance == mark.part -- the one the hook would take is larger
				dot.Position = UDim2.fromOffset(spot.X, spot.Y)
				dot.Size = if target then UDim2.fromOffset(7, 7) else UDim2.fromOffset(4, 4)
				dot.BackgroundTransparency = if target then 0.1 else 0.45
			end
		end
		reticle.BackgroundTransparency = if inRange then 0 else 0.6
		stamina.Size = UDim2.fromScale(controller.stamina / C.MaxStamina, 1)
		stamina.Parent.Visible = controller.stamina < C.MaxStamina
		health.Size = UDim2.fromScale(controller.health / 100, 1)
		health.Parent.Visible = controller.health < 100
		speed.Text = string.format("%03d  %s", controller.velocity.Magnitude, string.upper(controller.state))
		local y = controller.root.Position.Y
		local metres = Readout.metres(y)
		if metres ~= shownMetres then
			shownMetres = metres
			depth.Text = Readout.depth(y)
			local progress = Readout.progress(y)
			filled.Size = UDim2.fromScale(1, progress)
			here.Position = UDim2.fromScale(1, progress)
		end
	end

	-- Fades a line in, holds it, fades it out. A newer line takes over.
	function hud.notice(text: string)
		noticeCount += 1
		local mine = noticeCount
		notice.Text = text
		TweenService:Create(notice, TweenInfo.new(0.4), { TextTransparency = 0.15 }):Play()
		task.delay(2.6, function()
			if noticeCount == mine then
				TweenService:Create(notice, TweenInfo.new(1.2), { TextTransparency = 1 }):Play()
			end
		end)
	end

	-- The count of a chain of moves, or nil when it has ended: it fades rather than vanishes.
	function hud.chain(count: number?)
		if count then
			chain.Text = tostring(count)
			TweenService:Create(chain, TweenInfo.new(0.25), { TextTransparency = 0.45 }):Play()
		else
			TweenService:Create(chain, TweenInfo.new(1.4), { TextTransparency = 1 }):Play()
		end
	end

	-- A lesson in, or (nil) out.
	function hud.lesson(text: string?)
		if text then
			lesson.Text = text
			TweenService:Create(lesson, TweenInfo.new(0.4), { TextTransparency = 0.1 }):Play()
		else
			TweenService:Create(lesson, TweenInfo.new(0.6), { TextTransparency = 1 }):Play()
		end
	end

	-- The word after a fall: shown while the view goes black, gone soon after it comes back.
	function hud.fallen(text: string?)
		if text then
			fallen.Text = text
			TweenService:Create(fallen, TweenInfo.new(0.2), { TextTransparency = 0.1 }):Play()
		else
			TweenService:Create(fallen, TweenInfo.new(0.8), { TextTransparency = 1 }):Play()
		end
	end

	-- How far the edges of the view have closed in, 0 to 1 (Movement/Foley.fall).
	function hud.edges(amount: number)
		if math.abs(amount - closing) > 0.005 or (amount == 0 and closing ~= 0) then
			close(amount)
		end
	end

	function hud.fade(transparency: number, seconds: number)
		local tween = TweenService:Create(fade, TweenInfo.new(seconds), { BackgroundTransparency = transparency })
		tween:Play()
		tween.Completed:Wait()
	end

	return hud
end

return Hud
