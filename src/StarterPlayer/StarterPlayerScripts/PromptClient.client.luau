-- Shows what can be used here, in the HUD's own style: the key, what it does, and a bar that fills while held.
-- On touch screens the line itself is the button.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")

local gui = Instance.new("ScreenGui")
gui.Name = "PromptHint"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 4
gui.Enabled = false

local button = Instance.new("TextButton")
button.AnchorPoint = Vector2.new(0.5, 0.5)
button.Position = UDim2.fromScale(0.5, 0.6)
button.AutomaticSize = Enum.AutomaticSize.X
button.Size = UDim2.fromOffset(0, 38)
button.BackgroundColor3 = Color3.new(0, 0, 0)
button.BackgroundTransparency = 0.45
button.BorderSizePixel = 0
button.AutoButtonColor = false
button.Font = Enum.Font.RobotoMono
button.TextSize = 18
button.TextColor3 = Color3.fromRGB(255, 236, 206)
button.Parent = gui
local padding = Instance.new("UIPadding")
padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 16), UDim.new(0, 16)
padding.Parent = button

local bar = Instance.new("Frame")
bar.AnchorPoint = Vector2.new(0, 1)
bar.Position = UDim2.new(0, -16, 1, 0)
bar.Size = UDim2.fromOffset(0, 3)
bar.BackgroundColor3 = Color3.fromRGB(255, 206, 128)
bar.BorderSizePixel = 0
bar.Parent = button
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local current: ProximityPrompt? = nil
local filling: Tween? = nil

local function empty()
	if filling then
		filling:Cancel()
		filling = nil
	end
	bar.Size = UDim2.fromOffset(0, 3)
end

local function keyName(prompt: ProximityPrompt, input: Enum.ProximityPromptInputType): string
	if input == Enum.ProximityPromptInputType.Touch then
		return "TAP"
	end
	return if input == Enum.ProximityPromptInputType.Gamepad then (prompt.GamepadKeyCode.Name:gsub("Button", "")) else prompt.KeyboardKeyCode.Name
end

ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt, input: Enum.ProximityPromptInputType)
	if prompt.Style ~= Enum.ProximityPromptStyle.Custom then
		return
	end
	current = prompt
	local verb = if prompt.HoldDuration > 0 then "HOLD " else ""
	button.Text = `[{verb}{keyName(prompt, input)}]  {prompt.ActionText}  -  {prompt.ObjectText}`
	empty()
	gui.Enabled = true
end)
ProximityPromptService.PromptHidden:Connect(function(prompt: ProximityPrompt)
	if prompt == current then
		current = nil
		empty()
		gui.Enabled = false
	end
end)
ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt: ProximityPrompt)
	if prompt == current then
		empty()
		local tween = TweenService:Create(bar, TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear), { Size = UDim2.new(1, 32, 0, 3) })
		filling = tween
		tween:Play()
	end
end)
ProximityPromptService.PromptButtonHoldEnded:Connect(empty)

button.InputBegan:Connect(function(input: InputObject)
	if input.UserInputType == Enum.UserInputType.Touch and current then
		current:InputHoldBegin()
	end
end)
button.InputEnded:Connect(function(input: InputObject)
	if input.UserInputType == Enum.UserInputType.Touch and current then
		current:InputHoldEnd()
	end
end)
