-- Minimal monochrome HUD: reticle, stamina, health, speed, fade. Client only.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local C = require(script.Parent.Config)

local WHITE = Color3.new(1, 1, 1)
local RED = Color3.fromRGB(255, 70, 50)
local KEY_HINTS = "SHIFT sprint   SPACE jump   C slide   HOLD LMB hook lit steel   E/Q reel"
local PAD_HINTS = "A jump   B slide   HOLD R2 hook lit steel   R1/L1 reel"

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

local function label(parent, props)
	return make("TextLabel", {
		BackgroundTransparency = 1, Font = Enum.Font.RobotoMono, TextColor3 = WHITE, TextSize = 13,
		AnchorPoint = props.AnchorPoint, Position = props.Position, Size = props.Size,
		TextTransparency = props.TextTransparency or 0, Text = "",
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

	-- The corners of the view fall away into dark, as through a lens
	local edges = make("ScreenGui", { Name = "Vignette", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = -1 }, playerGui)
	for _, edge in {
		{ UDim2.fromScale(1, 0.3), UDim2.fromScale(0, 0), 90, false }, { UDim2.fromScale(1, 0.3), UDim2.fromScale(0, 0.7), 90, true },
		{ UDim2.fromScale(0.22, 1), UDim2.fromScale(0, 0), 0, false }, { UDim2.fromScale(0.22, 1), UDim2.fromScale(0.78, 0), 0, true },
	} do
		local frame = make("Frame", { Size = edge[1], Position = edge[2], BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 }, edges)
		make("UIGradient", {
			Rotation = edge[3],
			Transparency = if edge[4] then NumberSequence.new(1, 0.72) else NumberSequence.new(0.72, 1),
		}, frame)
	end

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
	local function refreshHints()
		local preferred = UserInputService.PreferredInput
		hints.Text = if preferred == Enum.PreferredInput.Touch then ""
			elseif preferred == Enum.PreferredInput.Gamepad then PAD_HINTS
			else KEY_HINTS
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refreshHints)
	refreshHints()

	local hud = {}

	function hud.update(controller)
		local attached = controller.rope ~= nil
		local aim = if attached then nil else controller:aim()
		local inRange = attached or aim ~= nil
		-- The ring sits on the hold the hook would take, which need not be dead centre
		local spot = if aim then workspace.CurrentCamera:WorldToViewportPoint(aim.Position) else nil
		ring.Parent.Position = if spot then UDim2.fromOffset(spot.X, spot.Y) else UDim2.fromScale(0.5, 0.5)
		ring.Transparency = if inRange then 0.1 else 1
		ring.Color = if not attached and controller:fallingTooFast() then RED else WHITE -- red: the hook would tear out
		reticle.BackgroundTransparency = if inRange then 0 else 0.6
		stamina.Size = UDim2.fromScale(controller.stamina / C.MaxStamina, 1)
		stamina.Parent.Visible = controller.stamina < C.MaxStamina
		health.Size = UDim2.fromScale(controller.health / 100, 1)
		health.Parent.Visible = controller.health < 100
		speed.Text = string.format("%03d  %s", controller.velocity.Magnitude, string.upper(controller.state))
	end

	function hud.fade(transparency: number, seconds: number)
		local tween = TweenService:Create(fade, TweenInfo.new(seconds), { BackgroundTransparency = transparency })
		tween:Play()
		tween.Completed:Wait()
	end

	return hud
end

return Hud
