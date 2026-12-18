-- The last hall, The Yard: the place where dead machines are hung, in blue fog with nothing below.
-- The route spirals in on the tower that holds the gate.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Builders = require(script.Parent.Builders)
local Chapters = require(ReplicatedStorage.World.Chapters)
local Detail = require(script.Parent.Detail)
local Kit = require(script.Parent.Kit)
local Mover = require(script.Parent.Mover)
local Quest = require(script.Parent.Quest)
local RouteBuilder = require(script.Parent.RouteBuilder)
local Routes = require(script.Parent.Routes)

local HALF = 430
local OUTER, INNER = 250, 138
local PLAZA = 104
local DEPTH = 600 -- how far the fog goes down past the plaza
local RED = Color3.fromRGB(255, 60, 44)
local GREEN = Color3.fromRGB(110, 255, 150)
local GOLD = Color3.fromRGB(255, 206, 128)

local style = {}

-- A pillar with a flared cap, its foot lost in the fog.
local function pillar(kit, frame: CFrame, size: Vector3, stem: number)
	local function piece(name: string, down: number, width: number, height: number, length: number)
		local at = frame * CFrame.new(0, -down - height / 2, 0)
		kit:part(name, "Panel", at.Position, Vector3.new(width, height, length), at.Rotation)
	end
	piece("PillarCap", 0, size.X, 3, size.Z)
	piece("PillarNeck", 3, size.X * 0.7, 3, size.Z * 0.7)
	piece("PillarStem", 6, stem, 260, stem)
end

-- A lit rim round the cap's top edge: in the blue fog it is what shows from above where the next landing is. Gold,
-- the one warm colour down here, since the chapter's pale blue is lost in the fog and red is the Builders'.
local function rim(kit, frame: CFrame, size: Vector3)
	for _, edge in {
		{ Vector3.new(0, -0.6, -size.Z / 2 - 0.12), Vector3.new(size.X, 0.6, 0.3) },
		{ Vector3.new(0, -0.6, size.Z / 2 + 0.16), Vector3.new(size.X, 0.6, 0.3) },
		{ Vector3.new(-size.X / 2 - 0.12, -0.6, 0), Vector3.new(0.3, 0.6, size.Z) },
		{ Vector3.new(size.X / 2 + 0.16, -0.6, 0), Vector3.new(0.3, 0.6, size.Z) },
	} do
		kit:glow(Vector3.zero, edge[2], nil, GOLD).CFrame = kit.frame * frame * CFrame.new(edge[1])
	end
end

function style.deck(kit, frame: CFrame, size: Vector3)
	pillar(kit, frame, size, math.min(size.X, size.Z) * 0.4)
	kit:glow(frame * Vector3.new(0, -1.5, -size.Z / 2 - 0.1), Vector3.new(1.6, 0.8, 0.4), 34, kit.colors.accent)
	rim(kit, frame, size)
end

function style.pad(kit, frame: CFrame, size: Vector3)
	pillar(kit, frame, size, 2.6)
	kit:glow(frame * Vector3.new(0, -1.5, -size.Z / 2 - 0.1), Vector3.new(1, 0.6, 0.4), 20, kit.colors.accent)
	rim(kit, frame, size)
end

-- Walls to run on are the upper ends of slabs that go all the way down.
function style.plate(kit, frame: CFrame, size: Vector3)
	local side = if size.X > 0 then frame * CFrame.new(0, -110, 0) else frame
	kit:part("RunSlab", "Panel", side.Position, Vector3.new(size.X, size.Y + 220, size.Z), side.Rotation)
	kit:glow(frame * Vector3.new(0, size.Y / 2 + 0.3, 0), Vector3.new(1.4, 0.4, 5), 44, kit.colors.accent)
end

function style.anchor(kit, position: Vector3)
	kit:part("Anchor", "Rust", position, Vector3.new(5, 5, 5))
	kit:glow(position - Vector3.yAxis * 2.7, Vector3.new(3.4, 0.4, 3.4), 50, kit.colors.main)
	kit:trim("Chain", "Rust", position + Vector3.yAxis * 80, Vector3.new(0.7, 156, 0.7))
end

function style.post(kit, position: Vector3)
	kit:trim("Chain", "Rust", position + Vector3.yAxis * 80, Vector3.new(0.5, 160, 0.5))
	kit:glow(position - Vector3.yAxis * 1.2, Vector3.new(1.6, 0.4, 1.6), 26, kit.colors.main)
end

-- The tower that holds the gate, facing the causeway. frame's -Z looks out through the door.
local function buildGate(layer: Instance, frame: CFrame, context, index: number)
	local model = Instance.new("Model")
	model.Name = "Gate"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local kit = Kit.new(model, frame, { main = GOLD, accent = GOLD })
	kit:part("Plaza", "Floor", Vector3.new(0, -3.6, 0), Vector3.new(PLAZA * 2, 6, PLAZA * 2))
	kit:part("PlazaRoot", "Panel", Vector3.new(0, -156, 0), Vector3.new(PLAZA * 1.3, 300, PLAZA * 1.3))
	-- Two side masses and a lintel leave a doorway fifty studs high
	for _, side in { -1, 1 } do
		kit:part("TowerSide", "Panel", Vector3.new(side * 31, 170, 8), Vector3.new(26, 340, 76))
		kit:part("TowerButtress", "Panel", Vector3.new(side * 48, 60, 4), Vector3.new(14, 150, 60), CFrame.Angles(0, 0, side * 0.14))
	end
	kit:part("TowerBack", "Panel", Vector3.new(0, 170, 30), Vector3.new(36, 340, 32))
	kit:part("TowerFace", "Panel", Vector3.new(0, 196, -4), Vector3.new(36, 288, 40))
	for i = 1, 4 do
		kit:part("TowerLintel", "Panel", Vector3.new(0, 50 + i * 58, -30), Vector3.new(76, 7, 14))
	end
	for _, side in { -1, 1 } do
		local offset = frame:VectorToWorldSpace(Vector3.new(side * 15, 0, 0))
		Quest.door(kit:part("GateLeaf", "Rust", Vector3.new(side * 8.9, 25.5, 11), Vector3.new(17.6, 52, 4)), index, offset)
		kit:glow(Vector3.new(side * 17.6, 26, -10), Vector3.new(0.4, 46, 1.4), 50)
	end
	kit:glow(Vector3.new(0, 26, 8.6), Vector3.new(0.9, 50, 0.6), 60).Name = "GateSeam"
	-- What is behind it
	kit:glow(Vector3.new(0, 25.5, 13.8), Vector3.new(35, 51, 0.3), 60, GREEN)
	local arcades = Kit.new(model, frame * CFrame.Angles(0, math.pi, 0), { main = GOLD, accent = GOLD })
	local random = Random.new(4)
	for _, side in { -1, 1 } do
		Detail.arcade(arcades, side * 31, 66, 30, 22, 250, random)
	end
	local number = context.checkpoint(frame * Vector3.new(0, 4, -66))
	kit:checkpoint(Vector3.new(0, -0.6, -66), number)
	kit:terminal(12, -0.6, -30, number)
	-- The Listener sleeps out here, to be near it when it answers
	Detail.camp(kit, -46, -0.6, -50)
	Quest.panel(layer, frame * CFrame.new(-13, -0.6, -32) * CFrame.Angles(0, math.pi, 0), index, 3, GREEN)
	-- Through the open gate, and back to the roof for another descent
	local pad = kit:trim("ReturnPad", "Dark", Vector3.new(0, 2, 9), Vector3.new(16, 1, 4))
	pad.Transparency = 1
	pad:SetAttribute("Needs", index)
	pad:SetAttribute("ReturnTo", Vector3.new(-285, 4, -760))
	CollectionService:AddTag(pad, "ReturnPad")
	model.Parent = layer
end

-- A crane with one red eye, half lost in the fog, still looking for something to lift.
local function crane(kit, base: Vector3, reach: number, turn: number)
	local yaw = CFrame.Angles(0, turn, 0)
	local top = base + Vector3.yAxis * 150
	kit:part("CraneMast", "Rust", base + Vector3.yAxis * 40, Vector3.new(16, 230, 16), yaw)
	kit = Mover.new(kit, "CraneHead", top, { Sway = Vector3.new(0, 0.3, 0), Cycle = 26 + reach * 0.1 + turn * 2, Phase = turn % 1 }, true)
	kit:trim("CraneHead", "Rust", top, Vector3.new(34, 40, 30), yaw)
	Mover.searchlight(kit, top + yaw * Vector3.new(0, 4, -16), top + yaw * Vector3.new(0, -110, -330), 90, RED)
	kit:glow(top + yaw * Vector3.new(0, 4, -15.2), Vector3.new(6, 6, 0.6), 60, RED)
	for i, pitch in { 0.5, -0.35 } do
		local arm = CFrame.new(top) * yaw * CFrame.Angles(0, (i - 1.5) * 1.2, 0) * CFrame.Angles(pitch, 0, 0) * CFrame.new(0, 0, -reach / 2)
		kit:trim("CraneArm", "Rust", arm.Position, Vector3.new(9, 9, reach), arm.Rotation)
		kit:trim("CraneCable", "Rust", (arm * CFrame.new(0, 70, -reach / 2 + 4)).Position, Vector3.new(0.7, 160, 0.7))
	end
end

return function(layer: Instance, context, door: Vector3, hall)
	local chapter = Chapters[4]
	local frame = CFrame.new(door.X, 0, door.Z + HALF)
	local length, drop = Routes.measure(Routes.Still)
	local plazaY = door.Y - drop
	local last = RouteBuilder.build(layer, "Still", frame, chapter.colors, style, RouteBuilder.spiral(OUTER, INNER, length),
		Routes.Still, door.Y, context)
	local top = door.Y + 420

	local shell = Instance.new("Model")
	shell.Name = "StillShell"
	shell.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local kit = Kit.new(shell, frame, chapter.colors)
	kit:room(Vector2.new(HALF, HALF), top, plazaY - DEPTH, 0, door.Y, "Mega")
	kit:part("Pier", "Floor", Vector3.new(0, door.Y - 2.1, (-HALF - OUTER - 12) / 2), Vector3.new(14, 4, HALF - OUTER - 12))
	kit:part("PierStem", "Panel", Vector3.new(0, door.Y - 134, -330), Vector3.new(8, 260, 8))

	-- From the last pillar a causeway turns inward to the tower
	local out = Vector3.new(last.X, 0, last.Z).Unit
	local middle = out * (INNER + PLAZA - 18) / 2
	kit:part("Causeway", "Floor", Vector3.new(middle.X, plazaY - 2.2, middle.Z), Vector3.new(14, 4, INNER - PLAZA + 18),
		CFrame.lookAlong(Vector3.zero, out).Rotation)
	buildGate(layer, frame * CFrame.lookAlong(Vector3.yAxis * plazaY, out), context, hall.index)
	context.addNode(frame * (out * 40 + Vector3.yAxis * (plazaY + 10)))

	-- Dead machines, hung where they stopped
	local giants = {}
	for i, spot in { Vector3.new(350, door.Y - 40, -130), Vector3.new(-345, plazaY + 330, 150), Vector3.new(90, plazaY + 190, 355) } do
		giants[i] = spot
		local model = Instance.new("Model")
		model.Name = "Giant" .. i
		model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		-- Its cables go all the way up to the ceiling, and it swings on them, barely
		local hang = top - spot.Y
		Detail.giant(Kit.new(model, frame, chapter.colors), CFrame.lookAt(spot, Vector3.new(0, spot.Y, 0)), if i == 1 then 1.5 else 1.25, Random.new(i), hang)
		Mover.mark(model, frame * CFrame.new(spot + Vector3.yAxis * hang), { Sway = Vector3.new(0.03, 0.05, 0.035) * math.min(300 / hang, 1), Cycle = 12 + i * 2, Phase = i * 0.3 })
		model.Parent = layer
	end
	local function at(x: number, y: number, z: number): Vector3
		return frame * Vector3.new(x, door.Y + y, z)
	end
	Quest.lookout(layer, frame * CFrame.new(-5, door.Y - 0.1, -300) * CFrame.Angles(0, math.pi, 0), "THE YARD",
		"The Builders bring their dead here. Nobody ever taught them why.", chapter.colors.accent, {
			{ at(40, 30, -300), at(350, 0, -130) },
			{ at(190, 15, -225), at(350, 0, -130) },
			{ at(262, 60, -60), at(0, -60, 40) },
		})
	-- Towers that grew down from the ceiling
	local hanging = Random.new(14)
	for i = 1, 24 do
		local angle = i * 2.4
		local radius = 60 + 320 * math.sqrt(i / 24)
		local model = Instance.new("Model")
		model.Name = "HangingTower" .. i
		model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		Detail.hangingTower(Kit.new(model, frame, chapter.colors), Vector3.new(math.sin(angle) * radius, top, math.cos(angle) * radius),
			hanging:NextNumber(130, 300), hanging:NextNumber(26, 50), hanging)
		if i % 3 == 0 then -- drawn up into the ceiling by one tremor, let down again by the next
			Mover.mark(model, frame, { Shift = Vector3.yAxis * 55 })
		end
		model.Parent = layer
	end

	-- Slanted monoliths around the edge, taller than the fog
	local random = Random.new(9)
	for i = 1, 24 do
		local angle = i / 24 * math.pi * 2 + random:NextNumber(-0.08, 0.08)
		local radius = random:NextNumber(322, 385)
		local x, z = math.sin(angle) * radius, math.cos(angle) * radius
		local clear = z > 0 or math.abs(x) > 80
		for _, spot in giants do
			clear = clear and Vector3.new(x - spot.X, 0, z - spot.Z).Magnitude > 125
		end
		if clear then
			local kit = if i % 4 == 0 then Mover.new(kit, "SinkingMonolith", Vector3.zero, { Shift = Vector3.yAxis * -80 }, true) else kit
			local height = random:NextNumber(420, 760)
			local position = Vector3.new(x, plazaY - 60 + random:NextNumber(0, 160), z)
			local lean = CFrame.lookAt(position, Vector3.new(0, position.Y, 0)).Rotation * CFrame.Angles(random:NextNumber(0.02, 0.14), 0, random:NextNumber(-0.16, 0.16))
			local width = random:NextNumber(50, 110)
			kit:part("Monolith", if i % 2 == 0 then "Panel" else "Mega", position, Vector3.new(width, height, 24), lean)
			for w = 1, 7 do
				local at = CFrame.new(position) * lean * CFrame.new(0, (w - 3) * height / 9, -11.8)
				kit:trim("MonolithStrip", "Dark", at.Position, Vector3.new(width * 0.8, 5, 1), at.Rotation)
			end
			for w = 1, 5 do
				local at = CFrame.new(position) * lean * CFrame.new((w % 2 - 0.5) * width * 0.4, w * 26, -12.2)
				kit:glow(at.Position, Vector3.new(2, 5, 0.5), nil, chapter.colors.accent).CFrame = frame * at
			end
		end
	end
	for i = 1, 5 do
		local angle = i / 5 * math.pi * 2 + 0.5
		crane(kit, Vector3.new(math.sin(angle) * 352, plazaY + 60 + i * 24, math.cos(angle) * 352), 90, angle)
	end
	-- Arches lean in on the tower from high on the walls
	for i = 0, 3 do
		local angle = i * math.pi / 2 + math.pi / 4
		local direction = Vector3.new(math.sin(angle), 0, math.cos(angle))
		local from, to = direction * 34 + Vector3.yAxis * (plazaY + 325), direction * 410 + Vector3.yAxis * (top - 40)
		local centre = (from + to) / 2
		kit:part("Arch", "Panel", centre, Vector3.new(22, 26, (to - from).Magnitude), CFrame.lookAt(centre, to).Rotation)
	end
	shell.Parent = layer

	-- Red-eyed Builders: one circles up and down the tower, two pace the walls
	local up = Vector3.yAxis
	local function onWall(normal: Vector3, offset: number, height: number): CFrame
		return frame * CFrame.fromMatrix(normal * offset + up * height, up:Cross(normal), normal, -up)
	end
	Builders.add(layer, "StillBuilder1", onWall(Vector3.xAxis, -HALF, plazaY + 150), 500, 1.2, 9, RED)
	Builders.add(layer, "StillBuilder2", onWall(-Vector3.xAxis, -HALF, plazaY + 200), 460, 1.2, 11, RED)
	workspace:SetAttribute("KillY", plazaY - DEPTH + 60)
	return -plazaY
end
