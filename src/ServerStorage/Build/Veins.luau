-- Chapter II, The Rust Veins: a colossal column of pipes and concrete hanging in red haze.
-- The route circles it on blocks held out by long beams.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Chapters = require(ReplicatedStorage.World.Chapters)
local Kit = require(script.Parent.Kit)
local RouteBuilder = require(script.Parent.RouteBuilder)
local Routes = require(script.Parent.Routes)

local HALF = 320
local RING = 140
local HOLE = 150 -- how far from the column the way down is

local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))

-- A beam from the column out to a point.
local function spoke(kit, point: Vector3, thickness: number)
	local axis = Vector3.new(0, point.Y, 0)
	local middle = axis:Lerp(point, 0.58)
	kit:part("Spoke", "Rust", middle, Vector3.new(thickness, thickness, (point - axis).Magnitude * 0.84),
		CFrame.lookAt(middle, point).Rotation)
end

local style = {}

function style.deck(kit, frame: CFrame, size: Vector3)
	local block = frame * CFrame.new(0, -6, 0)
	kit:part("Block", "Panel", block.Position, Vector3.new(size.X, 12, size.Z), block.Rotation)
	local foot = frame * CFrame.new(0, -15, 0)
	kit:part("BlockFoot", "Mega", foot.Position, Vector3.new(size.X * 0.6, 8, size.Z * 0.6), foot.Rotation)
	spoke(kit, block.Position, 7)
	local light = frame * CFrame.new(0, -7, -size.Z / 2 - 0.1)
	kit:glow(light.Position, Vector3.new(3, 1, 0.4), 40, kit.colors.main)
end

function style.pad(kit, frame: CFrame, size: Vector3)
	local block = frame * CFrame.new(0, -2, 0)
	kit:part("Pad", "Panel", block.Position, Vector3.new(size.X, 4, size.Z), block.Rotation)
	spoke(kit, block.Position - Vector3.yAxis, 3)
end

function style.plate(kit, frame: CFrame, size: Vector3)
	kit:part("RunPlate", "Rust", frame.Position, size, frame.Rotation)
	spoke(kit, frame * Vector3.new(0, size.Y / 2 - 2, 0), 4)
	local light = frame * Vector3.new(if size.X > 0 then -1.2 else 0, size.Y / 2 - 0.4, 0)
	kit:glow(light, Vector3.new(1.5, 0.4, 1.5), 44, kit.colors.accent)
end

function style.anchor(kit, position: Vector3)
	kit:part("Anchor", "Rust", position, Vector3.new(5, 5, 5))
	kit:glow(position - Vector3.yAxis * 2.7, Vector3.new(3.4, 0.4, 3.4), 46, kit.colors.accent)
	spoke(kit, position, 4)
end

function style.post(kit, position: Vector3)
	spoke(kit, position + Vector3.yAxis, 3)
	kit:glow(position - Vector3.yAxis * 1.2, Vector3.new(1.6, 0.4, 1.6), 24, kit.colors.accent)
end

-- The column: alternating cylinders and strung-on blocks, with elbows of pipe and a cluster of drums.
local function buildColumn(kit, top: number, floor: number)
	local random = Random.new(11)
	local y, index = top, 0
	while y > floor do
		index += 1
		local height = math.min(random:NextNumber(90, 130), y - floor)
		local diameter = if index % 2 == 1 then 58 else 40
		kit:pipe(Vector3.new(0, y - height / 2, 0), height + 4, diameter, UPRIGHT, if index % 2 == 1 then "Panel" else "Rust")
		kit:pipe(Vector3.new(38, y - height / 2, 12), height + 4, 20, UPRIGHT, "Rust")
		y -= height
		if y - 46 > floor then
			local turn = CFrame.Angles(0, random:NextNumber(-0.5, 0.5), 0)
			kit:part("Strung", "Mega", Vector3.new(0, y - 23, 0), Vector3.new(96, 46, 82), turn)
			kit:part("Strung", "Panel", Vector3.new(random:NextNumber(-14, 14), y - 50, 18), Vector3.new(52, 40, 60), turn)
			-- An elbow of pipe bulging out between blocks
			local angle = random:NextNumber(0, math.pi * 2)
			local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
			local last = nil
			for i = 0, 8 do
				local a = i / 8 * math.pi
				local point = out * (44 + math.sin(a) * 40) + Vector3.yAxis * (y + 6 + math.cos(a) * 42)
				if last then
					local middle = (last + point) / 2
					kit:pipe(middle, (point - last).Magnitude + 5, 12, CFrame.lookAt(middle, point).Rotation * CFrame.Angles(0, math.rad(90), 0))
				end
				last = point
			end
			y -= 46
		end
		task.wait()
	end
	for i = 1, 9 do
		local angle = i / 9 * math.pi * 2
		kit:pipe(Vector3.new(math.cos(angle) * 62, floor + 70 + (i * 37) % 60, math.sin(angle) * 62), 34, 36, UPRIGHT, "Panel")
	end
end

-- Huge slabs leaning against the walls, fading into the haze.
local function buildSlabs(kit, top: number, floor: number)
	local random = Random.new(5)
	for i = 1, 22 do
		local angle = i / 22 * math.pi * 2 + random:NextNumber(-0.1, 0.1)
		local x, z = math.sin(angle) * 286, math.cos(angle) * 286
		if math.abs(x) > 70 then
			local height = random:NextNumber(220, top - floor)
			local position = Vector3.new(x, random:NextNumber(floor + height / 2, top - height / 2 + 1), z)
			local facing = CFrame.lookAt(position, Vector3.new(0, position.Y, 0)).Rotation
			kit:part("LeaningSlab", if i % 3 == 0 then "Panel" else "Mega", position, Vector3.new(random:NextNumber(70, 130), height, 18),
				facing * CFrame.Angles(random:NextNumber(-0.14, 0.06), 0, random:NextNumber(-0.1, 0.1)))
		end
	end
	for i = 1, 8 do
		local angle = i * 0.9
		local y = floor + 60 + i * (top - floor - 120) / 8
		kit:sag(Vector3.new(math.cos(angle) * 40, y, math.sin(angle) * 40), Vector3.new(math.cos(angle + 0.4) * 280, y + 40, math.sin(angle + 0.4) * 280), 34, 1.6)
	end
end

-- door is where the chute from the place above arrives. Returns the same for the place below.
return function(layer: Instance, context, door: Vector3): Vector3
	local chapter = Chapters[2]
	local frame = CFrame.new(door.X, 0, door.Z + HALF)
	local length = Routes.measure(Routes.Veins)
	local last = RouteBuilder.build(layer, "Veins", frame, chapter.colors, style, RouteBuilder.spiral(RING, RING, length),
		Routes.Veins, door.Y, context)
	local floor = last.Position.Y - 0.4

	local shell = Instance.new("Model")
	shell.Name = "VeinsShell"
	shell.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local kit = Kit.new(shell, frame, { main = chapter.colors.main, accent = Chapters[3].colors.main })
	kit:room(Vector2.new(HALF, HALF), door.Y + 95, floor - 40, 0, door.Y, "Mega")
	kit:holedFloor(floor, 40, Vector2.new(HALF, HALF), { -15, 15, HOLE, HOLE + Kit.HoleLength })
	-- The pier that meets the first block, at its height
	kit:part("Pier", "Floor", Vector3.new(0, door.Y - 2.1, -HALF + 84), Vector3.new(16, 4, 168))
	for i = 0, 3 do
		for _, side in { -1, 1 } do
			kit:glow(Vector3.new(side * 7.6, door.Y, -HALF + 20 + i * 44), Vector3.new(0.4, 0.4, 20), if side == 1 then 34 else nil, chapter.colors.main)
		end
	end
	local edge = Vector3.new(0, floor, HOLE)
	kit:chute(edge)
	buildColumn(kit, door.Y + 95, floor)
	buildSlabs(kit, door.Y + 95, floor)
	shell.Parent = layer
	context.addNode(frame * (edge + Vector3.new(0, 6, -16)))
	context.addNode(frame * (edge + Vector3.new(0, -60, 110)))
	return frame * (edge + Vector3.new(0, -Kit.ChuteDrop, Kit.ChuteRun))
end
