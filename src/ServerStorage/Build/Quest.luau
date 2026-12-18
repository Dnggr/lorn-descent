-- The parts of a hall's task (chapter below is the hall's number, 1 to 12): things to switch on, the panel and door at the exit, the lift, and the remnants.
-- World.Tasks says what they mean. TaskClient brings them to life, separately for each player.
local CollectionService = game:GetService("CollectionService")

local Kit = require(script.Parent.Kit)
local Detail = require(script.Parent.Detail)

local V = Vector3.new
local OFF = Color3.fromRGB(255, 70, 50)

local Quest = {}

local function newModel(parent: Instance, name: string, persistent: boolean?): Model
	local model = Instance.new("Model")
	model.Name = name
	model.ModelStreamingMode = if persistent then Enum.ModelStreamingMode.Persistent else Enum.ModelStreamingMode.Atomic
	model.Parent = parent
	return model
end

local function prompt(part: BasePart, name: string, action: string, object: string, hold: number)
	local instance = Instance.new("ProximityPrompt")
	instance.Name = name
	instance.ActionText = action
	instance.ObjectText = object
	instance.HoldDuration = hold
	instance.KeyboardKeyCode = Enum.KeyCode.F
	instance.GamepadKeyCode = Enum.KeyCode.ButtonX
	instance.MaxActivationDistance = 11
	instance.RequiresLineOfSight = false
	instance.Style = Enum.ProximityPromptStyle.Custom -- drawn by PromptClient
	instance.Parent = part
end

-- A lamp that TaskClient turns from red to the chapter's colour.
local function light(kit, position: Vector3, size: Vector3, range: number, on: Color3)
	local part = kit:glow(position, size, range, OFF)
	part.Name = "TaskLight"
	part:SetAttribute("On", on)
	return part
end

local KINDS = {}

function KINDS.fuse(kit, on: Color3)
	local body = kit:part("TaskBody", "Rust", V(0, 2.6, 0), V(3.4, 5.2, 1.8))
	kit:trim("FuseDoor", "Deck", V(-2.6, 2.8, 1.4), V(0.3, 4, 2.6))
	kit:trim("FuseSlot", "Dark", V(0, 3, 0.8), V(2.2, 3, 0.5))
	light(kit, V(0, 3, 1.1), V(0.7, 2.2, 0.5), 26, on)
	Detail.Round(kit, "FuseCable", "Rust", V(0, 9, -0.4), 8, 0.5, Detail.Upright)
	prompt(body, "TaskPrompt", "Set the fuse", "Fuse box", 1.2)
	return body
end

function KINDS.valve(kit, on: Color3)
	local body = kit:part("TaskBody", "Rust", V(0, 2, 0), V(2.4, 4, 2.4))
	Detail.Round(kit, "ValvePipe", "Rust", V(0, 1, 0), 12, 2, CFrame.identity)
	for angle = 0, 2 do
		kit:trim("TaskSpin", "Rust", V(0, 4.3 + angle * 0.16, 0), V(5, 0.4, 0.5), CFrame.Angles(0, angle * math.pi / 3, 0)).Color = OFF
	end
	light(kit, V(0, 5, 0), V(0.9, 0.9, 0.9), 26, on)
	prompt(body, "TaskPrompt", "Turn the valve", "Coolant main", 2.2)
	return body
end

function KINDS.lamp(kit, on: Color3)
	local body = kit:part("TaskBody", "Rust", V(0, 0.6, 0), V(2.4, 1.2, 2.4))
	kit:trim("LampPole", "Rust", V(0, 5, 0), V(0.5, 9, 0.5))
	kit:trim("LampHat", "Rust", V(0, 11.8, 0), V(3.6, 0.5, 3.6))
	for _, x in { -1.2, 1.2 } do
		kit:trim("LampCage", "Rust", V(x, 10.4, 0), V(0.2, 2.6, 2.6))
	end
	light(kit, V(0, 10.4, 0), V(1.8, 2.2, 1.8), 44, on)
	prompt(body, "TaskPrompt", "Light the lamp", "Street lamp", 1.2)
	return body
end

function KINDS.beacon(kit, on: Color3)
	local body = kit:part("TaskBody", "Panel", V(0, 3.5, 0), V(2.2, 7, 2.2))
	kit:part("BeaconFoot", "Panel", V(0, 0.4, 0), V(4, 0.8, 4))
	for angle = 0, 1 do
		kit:trim("TaskSpin", "Rust", V(0, 9.4, 0), V(4.6, 0.3, 0.3), CFrame.Angles(0, angle * math.pi / 2, 0.5))
	end
	light(kit, V(0, 9.4, 0), V(0.9, 3.4, 0.9), 40, on)
	prompt(body, "TaskPrompt", "Wake it", "Beacon", 2.2)
	return body
end

-- A spot the player can be sent back to when they missed something.
local function spot(key: string, position: Vector3)
	local layer = workspace.LayerOne
	local folder = layer:FindFirstChild("TaskSpots") or Instance.new("Folder")
	folder.Name = "TaskSpots"
	folder.Parent = layer
	local value = Instance.new("Vector3Value")
	value.Name = key
	value.Value = position
	value.Parent = folder
end

-- One of a chapter's things to switch on. frame stands on the floor; stand is where a player can stand beside it.
function Quest.item(parent: Instance, frame: CFrame, kind: string, chapter: number, index: number, on: Color3, stand: Vector3)
	local model = newModel(parent, `Task_{chapter}_{index}`)
	local body = KINDS[kind](Kit.new(model, frame, { main = on, accent = on }), on)
	model.PrimaryPart = body
	model:SetAttribute("Chapter", chapter)
	model:SetAttribute("Index", index)
	CollectionService:AddTag(model, "TaskItem")
	spot(`{chapter}.{index}`, stand)
end

-- The board by the exit: shows what is missing and takes the player back to it.
function Quest.panel(parent: Instance, frame: CFrame, chapter: number, need: number, on: Color3)
	local model = newModel(parent, "TaskPanel" .. chapter, true)
	local kit = Kit.new(model, frame, { main = on, accent = on })
	local body = kit:part("TaskBody", "Rust", V(0, 2.8, 0), V(5, 5.6, 1.4))
	kit:trim("PanelFace", "Dark", V(0, 3.6, 0.7), V(4.2, 2.6, 0.5))
	for i = 1, need do
		local lamp = light(kit, V((i - (need + 1) / 2) * 1.3, 3.6, 1), V(0.8, 1.6, 0.5), 18, on)
		lamp:SetAttribute("Index", i)
	end
	prompt(body, "TaskPanelPrompt", "Check", "Exit control", 0.4)
	model:SetAttribute("Chapter", chapter)
	CollectionService:AddTag(model, "TaskPanel")
end

-- Marks a part as one that slides away when the chapter's task is done.
function Quest.door(part: BasePart, chapter: number, offset: Vector3)
	part:SetAttribute("Chapter", chapter)
	part:SetAttribute("Offset", offset)
	CollectionService:AddTag(part, "TaskDoor")
end

-- Two striped leaves over the mouth of a slide. edge is the middle of the hole's near side, at floor height.
-- The slide drops away under them, so they rest on a frame: a sill down each side for the leaves to slide over,
-- and a lintel across the far end that comes down to meet the slide's roof.
function Quest.hatch(parent: Instance, frame: CFrame, edge: Vector3, chapter: number, color: Color3)
	local model = newModel(parent, "Hatch" .. chapter, true)
	local kit = Kit.new(model, frame, { main = color, accent = color })
	local length = Kit.HoleLength
	for _, side in { -1, 1 } do
		kit:part("HatchSill", "Panel", edge + V(side * 19, -4.9, length / 2 + 4), V(8, 4, length + 8))
	end
	kit:part("HatchLintel", "Panel", edge + V(0, -13, length + 4), V(46, 26, 8))
	for _, side in { -1, 1 } do
		local centre = edge + V(side * 7.5, -1.8, Kit.HoleLength / 2)
		local offset = frame:VectorToWorldSpace(V(side * 15.5, 0, 0))
		Quest.door(kit:part("HatchLeaf", "Rust", centre, V(14.9, 2, Kit.HoleLength)), chapter, offset)
		for i = 0, 4 do
			Quest.door(kit:glow(centre + V(side * -6.6, 1.05, (i - 2) * 18), V(0.5, 0.3, 9)), chapter, offset)
		end
	end
end

-- The freight platform of chapter I. top is the middle of its floor when it waits at the top.
function Quest.lift(parent: Instance, top: Vector3, drop: number, chapter: number, color: Color3)
	local model = newModel(parent, "Lift", true)
	local kit = Kit.new(model, CFrame.new(top), { main = color, accent = color })
	local floor = kit:part("LiftFloor", "Deck", V(0, -1, 0), V(29, 2, 29))
	kit:part("LiftFrame", "Rust", V(0, -3.4, 0), V(25, 2.8, 25))
	for _, x in { -13.6, 13.6 } do
		for _, z in { -13.6, 13.6 } do
			kit:part("LiftPost", "Rust", V(x, 8, z), V(1.4, 16, 1.4))
		end
		kit:trim("LiftRail", "Rust", V(x, 3.4, 0), V(0.4, 0.4, 26))
		kit:trim("LiftBeam", "Rust", V(x, 16.4, 0), V(1.8, 1.8, 29))
		kit:glow(V(x, 15, 0), V(0.6, 0.6, 16), 34)
		kit:trim("LiftCable", "Rust", V(x, 70, 0), V(0.7, 106, 0.7))
	end
	kit:trim("LiftBeam", "Rust", V(0, 17.6, 0), V(28, 1.6, 2.4))
	model.PrimaryPart = floor
	model:SetAttribute("Chapter", chapter)
	model:SetAttribute("Drop", drop)
	CollectionService:AddTag(model, "TaskLift")
end

-- A viewing scope. frame stands on the floor, looking along -Z. path is a list of { where, looking at } in the
-- world: the flight the camera takes when someone uses it.
function Quest.lookout(parent: Instance, frame: CFrame, title: string, line: string, color: Color3, path: { { Vector3 } })
	local model = newModel(parent, "Lookout")
	local kit = Kit.new(model, frame, { main = color, accent = color })
	local body = kit:part("ScopePost", "Rust", V(0, 2, 0), V(0.8, 4, 0.8))
	kit:trim("ScopeFoot", "Panel", V(0, 0.3, 0), V(3.4, 0.6, 3.4))
	Detail.Round(kit, "Scope", "Rust", V(0, 4.8, -0.3), 4.2, 1.5, CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(0, 0, 0.08))
	Detail.Round(kit, "ScopeGlass", "Dark", V(0, 4.96, -2.4), 0.3, 1.2, CFrame.Angles(0, math.rad(90), 0))
	kit:glow(V(0, 5.8, 0.2), V(0.4, 0.3, 2.2), 14)
	prompt(body, "LookPrompt", "Look", title, 0)
	body:SetAttribute("Title", title)
	body:SetAttribute("Line", line)
	for i, stop in path do
		body:SetAttribute("P" .. i, stop[1])
		body:SetAttribute("T" .. i, stop[2])
	end
end

-- Someone who is still here. frame stands on the floor and looks where they look.
function Quest.remnant(parent: Instance, frame: CFrame, who: string, color: Color3, scale: number?)
	local model = newModel(parent, "Remnant_" .. who)
	local s = scale or 1
	local kit = Kit.new(model, frame, { main = color, accent = color })
	local function piece(name: string, surface: string, at: Vector3, size: Vector3, rotation: CFrame?): Part
		return kit:trim(name, surface, at * s, size * s, rotation)
	end
	local body = piece("Robe", "Cloth", V(0, 1.5, 0), V(2.5, 3, 1.9))
	piece("RobeFold", "Cloth", V(0.1, 1.2, 0.5), V(2, 2.4, 1.7), CFrame.Angles(0.14, 0, 0)).Color = Color3.fromRGB(70, 64, 66)
	piece("Coat", "Cloth", V(0, 3.7, 0), V(2.1, 1.9, 1.5))
	piece("Shoulders", "Cloth", V(0, 4.5, 0.05), V(2.8, 0.7, 1.5))
	piece("Scarf", "Cloth", V(0, 4.9, -0.05), V(1.5, 0.5, 1.4)).Color = color
	piece("ScarfTail", "Cloth", V(0.7, 3.9, -0.85), V(0.5, 2, 0.15), CFrame.Angles(0, 0, 0.1)).Color = color
	piece("Pack", "Siding", V(0, 3.6, 1.3), V(1.7, 2.1, 1.1))
	for _, side in { -1, 1 } do
		piece("Sleeve", "Cloth", V(side * 1.35, 3.4, -0.35), V(0.7, 2.2, 0.8), CFrame.Angles(0.35, 0, side * 0.12))
	end
	piece("Staff", "Rust", V(1.75, 3.6, -0.9), V(0.18, 7.2, 0.18))
	kit:glow(V(1.75, 7, -0.9) * s, V(0.6, 0.9, 0.6) * s, if who ~= "" then 16 else nil, color)
	-- The head turns to whoever is close
	local head = Instance.new("Model")
	head.Name = "Head"
	local headKit = Kit.new(head, frame, { main = color, accent = color })
	local hood = headKit:trim("Hood", "Cloth", V(0, 5.8, 0) * s, V(1.5, 1.5, 1.5) * s)
	headKit:trim("HoodPeak", "Cloth", V(0, 6.45, 0.35) * s, V(1.2, 0.5, 1.3) * s, CFrame.Angles(0.3, 0, 0))
	headKit:trim("Face", "Dark", V(0, 5.7, -0.72) * s, V(1, 1, 0.2) * s)
	for _, side in { -1, 1 } do
		headKit:glow(V(side * 0.24, 5.8, -0.86) * s, V(0.16, 0.16, 0.1) * s)
	end
	head.PrimaryPart = hood
	head.Parent = model
	model.PrimaryPart = body
	if who ~= "" then
		prompt(body, "TalkPrompt", "Talk", "Remnant", 0)
		body:SetAttribute("Who", who)
	end
	CollectionService:AddTag(model, "Remnant")
end

return Quest
