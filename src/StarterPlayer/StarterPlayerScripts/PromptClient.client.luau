-- Shows what can be used here, in the HUD's own style: the key, what it does, and a bar that fills while held.
-- One line for each prompt in reach (a terminal may offer to take the player to a friend as well as its log).
-- On touch screens each line is its own button.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")

local gui = Instance.new("ScreenGui")
gui.Name = "PromptHint"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 4

local list = Instance.new("Frame")
list.AnchorPoint = Vector2.new(0.5, 0)
list.Position = UDim2.new(0.5, 0, 0.5, 30) -- under the chain count, above the notice line, also on a phone
list.Size = UDim2.fromOffset(0, 0)
list.BackgroundTransparency = 1
list.Parent = gui
local layout = Instance.new("UIListLayout")
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 6)
layout.Parent = list
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local shown: { [ProximityPrompt]: { button: TextButton, bar: Frame, filling: Tween? } } = {}

local function keyName(prompt: ProximityPrompt, input: Enum.ProximityPromptInputType): string
	if input == Enum.ProximityPromptInputType.Touch then
		return "TAP"
	end
	return if input == Enum.ProximityPromptInputType.Gamepad then (prompt.GamepadKeyCode.Name:gsub("Button", "")) else prompt.KeyboardKeyCode.Name
end

local function empty(line)
	if line.filling then
		line.filling:Cancel()
		line.filling = nil
	end
	line.bar.Size = UDim2.fromOffset(0, 3)
end

local function hide(prompt: ProximityPrompt)
	local line = shown[prompt]
	if line then
		empty(line)
		line.button:Destroy()
		shown[prompt] = nil
	end
end

local function show(prompt: ProximityPrompt, input: Enum.ProximityPromptInputType)
	hide(prompt)
	local button = Instance.new("TextButton")
	button.AutomaticSize = Enum.AutomaticSize.X
	button.Size = UDim2.fromOffset(0, 38)
	button.BackgroundColor3 = Color3.new(0, 0, 0)
	button.BackgroundTransparency = 0.45
	button.BorderSizePixel = 0
	button.AutoButtonColor = false
	button.Font = Enum.Font.RobotoMono
	button.TextSize = 18
	button.TextColor3 = Color3.fromRGB(255, 236, 206)
	-- The thing's own use first, then what else it offers
	button.LayoutOrder = if prompt.Name == "JoinPrompt" then 2 else 1
	local verb = if prompt.HoldDuration > 0 then "HOLD " else ""
	button.Text = `[{verb}{keyName(prompt, input)}]  {prompt.ActionText}  -  {prompt.ObjectText}`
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
	button.InputBegan:Connect(function(touch: InputObject)
		if touch.UserInputType == Enum.UserInputType.Touch then
			prompt:InputHoldBegin()
		end
	end)
	button.InputEnded:Connect(function(touch: InputObject)
		if touch.UserInputType == Enum.UserInputType.Touch then
			prompt:InputHoldEnd()
		end
	end)
	button.Parent = list
	shown[prompt] = { button = button, bar = bar, filling = nil }
end

local watching: { [ProximityPrompt]: RBXScriptConnection } = {}
ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt, input: Enum.ProximityPromptInputType)
	if prompt.Style == Enum.ProximityPromptStyle.Custom then
		show(prompt, input)
		-- A prompt's words may change while shown (who a terminal would take the player to)
		if watching[prompt] then
			watching[prompt]:Disconnect()
		end
		watching[prompt] = prompt:GetPropertyChangedSignal("ActionText"):Connect(function()
			show(prompt, input)
		end)
	end
end)
ProximityPromptService.PromptHidden:Connect(function(prompt: ProximityPrompt)
	hide(prompt)
	if watching[prompt] then
		watching[prompt]:Disconnect()
		watching[prompt] = nil
	end
end)
ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt: ProximityPrompt)
	local line = shown[prompt]
	if line then
		empty(line)
		local tween = TweenService:Create(line.bar, TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear), { Size = UDim2.new(1, 32, 0, 3) })
		line.filling = tween
		tween:Play()
	end
end)
ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt: ProximityPrompt)
	local line = shown[prompt]
	if line then
		empty(line)
	end
end)
