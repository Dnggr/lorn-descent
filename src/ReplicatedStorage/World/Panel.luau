-- The one text box of the game: terminals, remnants and task messages all speak through it. Client only.
local Players = game:GetService("Players")

local gui = Instance.new("ScreenGui")
gui.Name = "Panel"
gui.ResetOnSpawn = false
gui.DisplayOrder = 4
gui.Enabled = false
local frame = Instance.new("Frame")
frame.AnchorPoint = Vector2.new(0.5, 1)
frame.Position = UDim2.new(0.5, 0, 1, -110)
frame.Size = UDim2.new(0.9, 0, 0, 0)
frame.AutomaticSize = Enum.AutomaticSize.Y
frame.BackgroundColor3 = Color3.new(0, 0, 0)
frame.BackgroundTransparency = 0.35
frame.BorderSizePixel = 0
frame.Parent = gui
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(640, math.huge)
limit.Parent = frame
local padding = Instance.new("UIPadding")
for _, side in { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" } do
	(padding :: any)[side] = UDim.new(0, 16)
end
padding.Parent = frame
local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, 8)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = frame

local function label(order: number, size: number): TextLabel
	local text = Instance.new("TextLabel")
	text.LayoutOrder = order
	text.Size = UDim2.fromScale(1, 0)
	text.AutomaticSize = Enum.AutomaticSize.Y
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.RobotoMono
	text.TextSize = size
	text.TextColor3 = Color3.fromRGB(255, 232, 196)
	text.TextWrapped = true
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.Parent = frame
	return text
end
local speaker, body = label(1, 14), label(2, 18)
speaker.TextTransparency = 0.35
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local showing = 0
local Panel = {}

-- Types the text out and leaves it up for a while. A newer message replaces it. Does not wait.
function Panel.say(text: string, name: string?)
	showing += 1
	local mine = showing
	speaker.Visible = name ~= nil
	speaker.Text = name or ""
	body.Text = text
	body.MaxVisibleGraphemes = 0
	gui.Enabled = true
	task.spawn(function()
		for i = 1, utf8.len(text) or #text do
			if showing ~= mine then
				return
			end
			body.MaxVisibleGraphemes = i
			task.wait(0.025)
		end
		task.wait(7)
		if showing == mine then
			gui.Enabled = false
		end
	end)
end

return Panel
