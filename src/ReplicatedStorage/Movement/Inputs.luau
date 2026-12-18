-- Builds the input actions for keyboard/mouse, gamepad and touch. Client only.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local K = Enum.KeyCode
local ACTIONS = {
	{ name = "Jump", keys = { K.Space, K.ButtonA } }, -- touch uses Roblox's own jump button
	{ name = "Sprint", keys = { K.LeftShift, K.ButtonL3 } },
	-- Touch buttons keep clear of the depth line at the top right and of Roblox's jump button (checked for 844x390)
	{ name = "Slide", keys = { K.C, K.LeftControl, K.ButtonB }, touch = "SLIDE", at = UDim2.new(1, -200, 1, -70) },
	{ name = "Grapple", keys = { K.MouseLeftButton, K.ButtonR2 }, touch = "HOOK", at = UDim2.new(1, -90, 1, -190) },
	{ name = "ReelIn", keys = { K.E, K.ButtonR1 }, touch = "IN", at = UDim2.new(1, -90, 1, -270) },
	{ name = "ReelOut", keys = { K.Q, K.ButtonL1 }, touch = "OUT", at = UDim2.new(1, -170, 1, -230) },
	-- Opens the quiet panel of best descents and logs found (BoardClient); Tab is Roblox's own player list. On touch it opens at the first terminal
	{ name = "Board", keys = { K.B, K.ButtonSelect } },
	-- Marks the point looked at for the others (MatesClient)
	{ name = "Ping", keys = { K.G, K.DPadUp }, touch = "PING", at = UDim2.new(1, -260, 1, -250), small = true },
	-- How Shift runs and how the hook is held (Movement/Controls), at any time; also in the main menu. A stick runs
	-- when pushed fully, so the pad has no run key; touch changes both in the menu
	{ name = "RunMode", keys = { K.R } },
	{ name = "HookMode", keys = { K.H, K.DPadDown } },
}

local Inputs = {}

function Inputs.create()
	local context = Instance.new("InputContext")
	context.Name = "PlayContext"
	context.Priority = 1500

	local touchGui = Instance.new("ScreenGui")
	touchGui.Name = "TouchActions"
	touchGui.ResetOnSpawn = false

	local actions = {}
	for _, def in ACTIONS do
		local action = Instance.new("InputAction")
		action.Name = def.name
		action.Type = Enum.InputActionType.Bool
		for _, key in def.keys do
			local binding = Instance.new("InputBinding")
			binding.Name = key.Name
			binding.KeyCode = key
			binding.Parent = action
		end
		if def.touch then
			local button = Instance.new("TextButton")
			button.Name = def.name
			button.Text = def.touch
			button.AnchorPoint = Vector2.new(0.5, 0.5)
			button.Position = def.at
			button.Size = if def.small then UDim2.fromOffset(52, 52) else UDim2.fromOffset(68, 68)
			button.BackgroundColor3 = Color3.new(0, 0, 0)
			button.BackgroundTransparency = 0.55
			button.TextColor3 = Color3.new(1, 1, 1)
			button.Font = Enum.Font.RobotoMono
			button.TextSize = 14
			local stroke = Instance.new("UIStroke")
			stroke.Color = Color3.new(1, 1, 1)
			stroke.Transparency = 0.5
			stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			stroke.Parent = button
			button.Parent = touchGui

			local binding = Instance.new("InputBinding")
			binding.Name = "Touch"
			binding.UIButton = button
			binding.Parent = action
		end
		action.Parent = context
		actions[def.name] = action
	end

	local function refresh()
		touchGui.Enabled = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)
	refresh()

	touchGui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	context.Parent = ReplicatedStorage
	return actions
end

return Inputs
