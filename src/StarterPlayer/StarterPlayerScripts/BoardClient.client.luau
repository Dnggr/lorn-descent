-- The quiet panel of the best descents, this player's own and the logs found (World/Board), for every server: the
-- main menu shows it too, but a solo server skips the menu. B (or Select) opens and closes it; in a solo server
-- the first terminal heard each session opens it for a while, which is how a touch player sees it.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local World = ReplicatedStorage:WaitForChild("World")
local Board = require(World:WaitForChild("Board"))
local Story = require(World:WaitForChild("Story"))

local player = Players.LocalPlayer
local WHITE = Color3.new(1, 1, 1)
local SHOWN_FOR = 10 -- seconds it stays when opened by a terminal or a key

local gui = Instance.new("ScreenGui")
gui.Name = "BoardPanel"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false -- the same ground as the objective lines (TaskClient), so it can sit under them
gui.DisplayOrder = 5
gui.Enabled = false
local frame = Instance.new("Frame")
frame.Name = "Panel"
frame.Position = UDim2.fromOffset(24, 86) -- under the objective lines (title, count, what the others did: to y 79)
frame.Size = UDim2.fromOffset(350, 0) -- wide enough for the longest line of what there is to earn
frame.AutomaticSize = Enum.AutomaticSize.Y
frame.BackgroundColor3 = Color3.new(0, 0, 0)
frame.BackgroundTransparency = 0.45
frame.BorderSizePixel = 0
frame.Parent = gui
local padding = Instance.new("UIPadding")
for _, side in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do
	(padding :: any)[side] = UDim.new(0, 10)
end
padding.Parent = frame
local layout = Instance.new("UIListLayout")
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 2)
layout.Parent = frame
gui.Parent = player:WaitForChild("PlayerGui")

local function row(text: string, order: number, faint: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 0, 16)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = WHITE
	label.TextTransparency = faint
	label.Font = Enum.Font.RobotoMono
	label.TextSize = 12
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.LayoutOrder = order
	label.Parent = frame
	return label
end

-- Read from the server each time it opens: the board is read every minute there
local function fill()
	for _, child in frame:GetChildren() do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	local heard = player:GetAttribute("Logs")
	if type(heard) == "number" then
		row(Board.logs(heard, #Story), 100, 0.35)
	end
	local ok, answer = pcall(function()
		return ReplicatedStorage:WaitForChild("RecordRemotes", 5):WaitForChild("GetBoard", 5):InvokeServer()
	end)
	if not ok or type(answer) ~= "table" then
		return
	end
	if #answer.lines > 0 then
		row("BEST DESCENTS", 1, 0.45)
		for at, line in answer.lines do
			row(line, 1 + at, 0.35)
		end
	end
	if answer.has then
		row(answer.mine, 50, 0.25)
	else
		-- No time yet (or no board to read, as in Studio): what there is to earn, the logs among it
		for _, child in frame:GetChildren() do
			if child:IsA("TextLabel") and child.LayoutOrder == 100 then
				child:Destroy()
			end
		end
		for at, line in Board.offer(if type(heard) == "number" then heard else 0, #Story) do
			row(line, 50 + at, if at == 1 then 0.25 else 0.4)
		end
	end
end

local opened = 0
local function show(on: boolean)
	opened += 1
	local mine = opened
	if not on then
		gui.Enabled = false
		return
	end
	gui.Enabled = true
	frame.BackgroundTransparency = 0.45
	task.spawn(fill)
	task.delay(SHOWN_FOR, function()
		if opened == mine then
			gui.Enabled = false
		end
	end)
end

task.spawn(function()
	local action = ReplicatedStorage:WaitForChild("PlayContext"):WaitForChild("Board") :: InputAction
	action.Pressed:Connect(function()
		show(not gui.Enabled)
	end)
end)

-- Solo players never see the menu's panel: the first terminal of the session shows it
local shownAtTerminal = false
ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
	if prompt.Name == "TerminalPrompt" and workspace:GetAttribute("Solo") and not shownAtTerminal then
		shownAtTerminal = true
		task.delay(8, show, true) -- after the log has had its say
	end
end)
