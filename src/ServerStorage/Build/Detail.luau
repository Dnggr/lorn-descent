-- What the structures are for: lift halls, arcades, window blocks, stairs, pumps, bridges, dead machines.
-- Everything is placed in a Kit's frame, against a wall whose face is at z, with +Z out into the open.
-- Most of it is trim: it never blocks the player, the hook or the route.
local Kit = require(script.Parent.Kit)
local Mover = require(script.Parent.Mover)

local V = Vector3.new
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90)) -- a pipe standing up
local OUTWARD = CFrame.Angles(0, math.rad(90), 0) -- a pipe pointing out of the wall

local Detail = {}

local function round(kit, name: string, surface: string, position: Vector3, length: number, diameter: number, rotation: CFrame): Part
	local part = kit:trim(name, surface, position, V(length, diameter, diameter), rotation)
	part.Shape = Enum.PartType.Cylinder
	return part
end

local function beam(kit, name: string, surface: string, from: Vector3, to: Vector3, width: number, height: number?): Part
	local middle = (from + to) / 2
	return kit:trim(name, surface, middle, V(width, height or width, (to - from).Magnitude), CFrame.lookAt(middle, to).Rotation)
end

-- Text on a plate, facing out of the wall. Without a plate it reads as paint.
function Detail.sign(kit, position: Vector3, size: Vector2, text: string, color: Color3?, painted: boolean?): Part
	local plate = kit:trim("Sign", "Dark", position, V(size.X, size.Y, 0.4))
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = math.clamp(700 / size.X, 5, 50)
	gui.LightInfluence = if painted then 0.5 else 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = if painted then Enum.Font.Michroma else Enum.Font.RobotoMono
	label.TextScaled = true
	label.Text = text
	label.TextColor3 = color or kit.colors.main
	label.TextTransparency = if painted then 0.25 else 0
	label.Parent = gui
	gui.Parent = plate
	if painted then
		plate.Transparency = 1
	end
	return plate
end

-- A row of arched openings with a walkway in front.
function Detail.arcade(kit, x: number, y: number, z: number, w: number, h: number, random: Random)
	local rows = math.max(math.floor(h / 48), 1)
	local rowHeight = h / rows
	for row = 0, rows - 1 do
		local base = y + row * rowHeight + 3
		local count = math.max(math.floor(w / (if row % 2 == 0 then 18 else 13)), 2)
		local step = w / count
		local opening, tall = step * 0.6, rowHeight * 0.62
		for i = 1, count do
			local cx = x - w / 2 + (i - 0.5) * step
			kit:trim("Niche", "Dark", V(cx, base + (tall - opening / 2) / 2, z + 0.2), V(opening, tall - opening / 2, 0.6))
			round(kit, "NicheArch", "Dark", V(cx, base + tall - opening / 2, z + 0.1), 0.6, opening, OUTWARD)
			if random:NextNumber() < 0.16 then
				kit:glow(V(cx, base + 4, z + 0.7), V(1.6, 4.4, 0.3), nil, kit.colors.main)
			end
		end
		for i = 0, count do
			kit:trim("Pilaster", "Panel", V(x - w / 2 + i * step, base + tall / 2, z + 1), V(step * 0.16, tall + 2, 2))
		end
		kit:part("Walkway", "Floor", V(x, base - 1, z + 4), V(w + 3, 1.8, 8))
		kit:trim("Cornice", "Panel", V(x, base + tall + 2, z + 1.4), V(w + 2, 2.4, 2.8))
		kit:trim("Rail", "Rust", V(x, base + 3.2, z + 7.7), V(w + 2, 0.25, 0.25))
		for i = 0, 6 do
			kit:trim("RailPost", "Rust", V(x - w / 2 + i * w / 6, base + 1.5, z + 7.7), V(0.25, 3.2, 0.25))
		end
	end
end

-- Cells stacked floor on floor: dark strips cut by mullions, a few still lit.
function Detail.windows(kit, x: number, y: number, z: number, w: number, h: number, random: Random)
	local rows, columns = math.floor(h / 11), math.floor(w / 8)
	for row = 1, rows do
		kit:trim("WindowStrip", "Dark", V(x, y + (row - 0.5) * 11, z + 0.2), V(w - 4, 4.6, 0.6))
		for half = 0, 1 do
			if random:NextNumber() < 0.5 then
				local column = random:NextInteger(1, columns // 2) + half * (columns // 2)
				kit:glow(V(x - w / 2 + (column - 0.5) * 8, y + (row - 0.5) * 11, z + 0.5), V(4.4, 3.2, 0.4), nil,
					if random:NextNumber() < 0.7 then kit.colors.main else kit.colors.accent)
			end
		end
	end
	for column = 0, columns do
		kit:trim("Mullion", "Panel", V(x - w / 2 + column * 8, y + h / 2, z + 0.8), V(1.6, h, 1.6))
	end
	kit:trim("WindowSill", "Panel", V(x, y - 1, z + 1.6), V(w + 3, 2.4, 3.2))
end

-- A freight hall: two leaves of a colossal door, its number, and a person's door beside it for scale.
function Detail.liftHall(kit, x: number, y: number, z: number, w: number, h: number, random: Random, text: string?)
	local width, height = math.min(w * 0.62, 52), math.min(h * 0.62, 72)
	local open = random:NextNumber(0.1, 0.7)
	kit:part("HallFloor", "Floor", V(x, y + 1, z + 6), V(w, 3, 12))
	kit:trim("HallDark", "Dark", V(x, y + 2 + height / 2, z + 0.2), V(width, height, 0.6))
	for _, side in { -1, 1 } do
		kit:trim("HallLeaf", "Rust", V(x + side * width * (0.25 + open * 0.25), y + 2 + height / 2, z + 0.9), V(width * 0.5 * (1 - open * 0.5), height, 0.8))
		kit:trim("HallFrame", "Panel", V(x + side * (width / 2 + 3), y + 2 + height / 2, z + 2), V(6, height + 6, 4))
		kit:glow(V(x + side * (width / 2 + 3), y + 12, z + 4.2), V(1, 14, 0.4), nil, kit.colors.accent)
	end
	kit:trim("HallLintel", "Panel", V(x, y + height + 7, z + 2.6), V(width + 14, 9, 5.2))
	if open > 0.3 then
		kit:glow(V(x, y + 3.4, z + 0.8), V(width * open * 0.5, 0.5, 0.4), nil, kit.colors.main)
	end
	if text then
		Detail.sign(kit, V(x, y + height + 7, z + 5.5), Vector2.new(width * 0.8, 6.5), text)
	end
	kit:door(x + width / 2 + 11, y + 2.5, z + 0.5)
	for i = 0, 5 do
		kit:trim("RailPost", "Rust", V(x - w / 2 + i * w / 5, y + 4.2, z + 11.6), V(0.25, 3.4, 0.25))
	end
	kit:trim("Rail", "Rust", V(x, y + 5.8, z + 11.6), V(w, 0.25, 0.25))
end

-- Flights of stairs zigzagging up the wall, with a door at every landing.
function Detail.stairs(kit, x: number, y: number, z: number, w: number, h: number, _random: Random)
	local rise = 22
	local run = math.min(w * 0.5, 40)
	for flight = 0, math.floor(h / rise) - 1 do
		local side = if flight % 2 == 0 then 1 else -1
		local low = V(x - side * run / 2, y + 2 + flight * rise, z + 4)
		local high = V(x + side * run / 2, y + 2 + (flight + 1) * rise, z + 4)
		beam(kit, "Flight", "Deck", low, high, if side == 1 then 6 else 5.4, 1.4)
		for _, up in { 1.7, 3.6 } do
			beam(kit, "FlightRail", "Rust", low + V(0, up, 2.5 + side * 0.3), high + V(0, up, 2.5 + side * 0.3), 0.25)
		end
		kit:part("Landing", "Floor", high + V(side * 6, -0.2, 0), V(13, 1.2, 8))
		kit:trim("LandingArm", "Rust", high + V(side * 6, -3, -1), V(1.2, 5, 6))
		kit:door(high.X + side * 7, high.Y + 0.4, z + 0.4)
	end
end

-- Pipes that feed something: a bundle up the wall with flanges, clamps and one that breaks away.
function Detail.pipes(kit, x: number, y: number, z: number, w: number, h: number, random: Random)
	local at = x - w / 2 + 4
	while at < x + w / 2 - 4 do
		local diameter = random:NextNumber(2, 8.5)
		local out = z + diameter / 2 + 0.6
		round(kit, "WallPipe", if random:NextNumber() < 0.6 then "Rust" else "Panel", V(at + diameter / 2, y + h / 2, out), h, diameter, UPRIGHT)
		for flange = 1, 3 do
			round(kit, "Flange", "Rust", V(at + diameter / 2, y + h * (flange / 3 - random:NextNumber(0.05, 0.28)), out), 1.4, diameter + 1.6, UPRIGHT)
		end
		if random:NextNumber() < 0.3 then
			local turn = y + h * random:NextNumber(0.2, 0.8)
			round(kit, "Branch", "Rust", V(at + diameter / 2, turn, out + 5), 11, diameter * 0.6, OUTWARD)
			round(kit, "Wheel", "Rust", V(at + diameter / 2, turn, out + 11), 0.5, diameter * 1.1, OUTWARD).Color = Color3.fromRGB(214, 92, 70)
		end
		at += diameter + random:NextNumber(1, 7)
	end
	for clamp = 0, 2 do
		kit:trim("Clamp", "Panel", V(x, y + h * (0.12 + clamp * 0.36), z + 1.2), V(w, 3, 2.4))
	end
end

-- Slatted vents, floor after floor.
function Detail.louvres(kit, x: number, y: number, z: number, w: number, h: number, _random: Random)
	kit:trim("VentDark", "Dark", V(x, y + h / 2, z + 0.2), V(w, h, 0.6))
	for i = 0, math.floor(h / 7) do
		kit:trim("Slat", "Panel", V(x, y + i * 7, z + 2.2), V(w + 2, 3, 4.4))
	end
end

-- The open end of a main: a ring around the dark, with years of stain under it.
function Detail.mouth(kit, x: number, y: number, z: number, w: number, h: number, random: Random)
	local diameter = math.min(w, h) * 0.72
	local centre = V(x, y + h / 2, z)
	round(kit, "MouthRing", "Rust", centre + V(0, 0, 3), 6, diameter, OUTWARD)
	round(kit, "MouthLip", "Panel", centre + V(0, 0, 1.2), 2.4, diameter * 1.16, OUTWARD)
	round(kit, "MouthDark", "Dark", centre + V(0, 0, 3.6), 5.4, diameter * 0.86, OUTWARD)
	Mover.fan(kit, centre + V(0, 0, 11), diameter * 0.84, 5, random:NextNumber(0.5, 1.6))
	kit:trim("MouthAxle", "Panel", centre + V(0, 0, 8), V(2, 2, 8))
	kit:trim("Stain", "Rust", centre + V(0, -diameter * 0.78, 0.2), V(diameter * 0.3, diameter * 0.6, 0.5))
	for i = 1, 8 do
		local angle = i / 8 * math.pi * 2
		round(kit, "Bolt", "Rust", centre + V(math.cos(angle), math.sin(angle), 0) * diameter * 0.54 + V(0, 0, 3), 2, 2.6, OUTWARD)
	end
	if random:NextNumber() < 0.6 then
		kit:glow(centre + V(0, diameter * 0.5 + 4, 4), V(6, 0.8, 1), nil, kit.colors.accent)
	end
end

-- Fills a wall with rooms of one use or another. blocked(x, y, w, h) leaves space for doorways and the like.
function Detail.facade(parent: Instance, frame: CFrame, colors, area, uses: { string }, random: Random, blocked, label)
	local columns, rows = area.columns, area.rows
	local w, h = (area.x1 - area.x0) / columns, (area.y1 - area.y0) / rows
	for row = 1, rows do
		for column = 1, columns do
			local x, y = area.x0 + (column - 0.5) * w, area.y0 + (row - 1) * h
			local use = uses[(column * 2 + row * 3 + area.seed) % #uses + 1]
			if use == "blank" or (blocked and blocked(x, y, w, h)) then
				continue
			end
			local model = Instance.new("Model")
			model.Name = "Facade_" .. use
			local kit = Kit.new(model, frame, colors)
			local inset = area.inset or 10
			-- Joints between the wall's slabs, with the odd box and conduit bolted along them
			kit:trim("Seam", "Dark", V(x - w / 2 + 1, y + h / 2, area.z + 0.1), V(0.9, h, 0.5))
			kit:trim("Seam", "Dark", V(x, y + 0.6, area.z + 0.1), V(w, 0.9, 0.5))
			kit:trim("Conduit", "Rust", V(x - w / 2 + 4, y + h / 2, area.z + 0.7), V(1.1, h, 1.1))
			for _ = 1, 2 do
				-- Its back stands clear of the conduit's and the vents' backs: faces that near flicker
				kit:trim("JunctionBox", if random:NextNumber() < 0.5 then "Panel" else "Rust", V(x - w / 2 + 4.4, y + h * random:NextNumber(0.1, 0.9), area.z + 1.62),
					V(random:NextNumber(3, 6), random:NextNumber(4, 11), 2.6))
			end
			Detail[use](kit, x, y + inset / 2, area.z, w - inset * 2, h - inset, random, if label then label(x, y + h / 2) else nil)
			model.Parent = parent
		end
		task.wait()
	end
end

-- Makes a dressed hall cheaper to draw, measured 2026-12-18 with the graphics card near its budget: the floors of rooms
-- on the walls cast no shadow, nor do house roofs and air units, and only every third stair door lights its landing
-- (its lamp still glows). Hall 1's shaft keeps its own.
local QUIET = { Walkway = true, Landing = true, HallFloor = true, HouseRoof = true, AirUnit = true }
function Detail.lighten(folder: Instance)
	local doors = 0
	for _, part in folder:GetDescendants() do
		if part:IsA("BasePart") and QUIET[part.Name] then
			part.CastShadow = false
		elseif part:IsA("PointLight") and part.Parent.Name == "Glow" and part.Parent.Parent.Name == "Facade_stairs" and part.Range == 26 then
			doors += 1
			if doors % 3 ~= 0 then
				part:Destroy()
			end
		end
	end
end

-- A stone bridge on one arch, with a row of smaller arches through its side.
function Detail.archBridge(kit, from: Vector3, to: Vector3, width: number, rise: number)
	local middle = (from + to) / 2
	local length = (to - from).Magnitude
	local turn = CFrame.lookAt(middle, to)
	local function at(side: number, up: number, along: number): CFrame
		return turn * CFrame.new(side, up, along)
	end
	local deck = at(0, -1.5, 0)
	kit:part("BridgeDeck", "Floor", deck.Position, V(width, 3, length), deck.Rotation)
	for _, side in { -1, 1 } do
		local wall = at(side * (width / 2 - 0.6), 1.6, 0)
		kit:part("Parapet", "Panel", wall.Position, V(1.6, 3.6, length), wall.Rotation)
	end
	local last = nil
	for i = 0, 10 do
		local a = i / 10 * 2 - 1
		local point = at(0, -rise * a * a - 5, a * length / 2).Position
		if last then
			local centre = (last + point) / 2
			kit:part("BridgeArch", "Panel", centre, V(width * 0.86, 5, (point - last).Magnitude + 1.6), CFrame.lookAt(centre, point).Rotation)
			local drop = rise * ((a - 0.1) ^ 2) + 2
			if drop > 8 then
				local pier = at(0, -drop / 2 - 2, (a - 0.1) * length / 2)
				kit:part("BridgePier", "Panel", pier.Position, V(width * 0.8, drop, 4), pier.Rotation)
			end
		end
		last = point
	end
end

-- A tower that grew downwards from the ceiling.
function Detail.hangingTower(kit, top: Vector3, length: number, width: number, random: Random)
	local y, section = top.Y, 0
	while top.Y - y < length do
		section += 1
		local height = math.min(random:NextNumber(26, 70), length - (top.Y - y) + 1)
		local size = width * random:NextNumber(0.6, 1) * (1 - (top.Y - y) / length * 0.45)
		local centre = V(top.X, y - height / 2, top.Z)
		if section % 3 == 0 then
			round(kit, "HangPipe", "Rust", centre, height, size * 0.8, UPRIGHT)
		else
			kit:trim("HangBlock", if section % 2 == 0 then "Panel" else "Mega", centre, V(size, height, size * 0.86))
			for _, side in { -1, 1 } do
				kit:trim("HangStrip", "Dark", centre + V(side * size * 0.22, 0, 0), V(size * 0.12, height * 0.84, size * 0.86 + 0.8))
			end
			if random:NextNumber() < 0.5 then
				kit:glow(centre + V(0, random:NextNumber(-0.3, 0.3) * height, 0), V(size + 0.8, 1.4, 3), nil, kit.colors.accent)
			end
		end
		kit:trim("HangCollar", "Rust", V(top.X, y - height, top.Z), V(size * 1.16, 4, size))
		round(kit, "HangConduit", "Rust", centre + V(size * 0.56, 0, size * 0.2), height + 8, 3, UPRIGHT)
		y -= height
	end
	for i = 1, 3 do
		local drop = random:NextNumber(20, 60)
		kit:trim("HangCable", "Rust", V(top.X + (i - 2) * width * 0.2, y - drop / 2, top.Z), V(0.6, drop, 0.6))
	end
end

-- A dead machine the size of a building, hung up by its own cables. frame looks out from the wall along -Z.
-- hang is how far above it the cables are tied, if they have to reach something.
function Detail.giant(kit, frame: CFrame, s: number, random: Random, hang: number?)
	local function put(name: string, surface: string, offset: CFrame, size: Vector3, shape: Enum.PartType?): Part
		local at = frame * offset
		local part = kit:trim(name, surface, at.Position, size * s, at.Rotation)
		if shape then
			part.Shape = shape
		end
		return part
	end
	local function limb(name: string, from: Vector3, to: Vector3, width: number)
		local middle = (from + to) / 2
		put(name, "Panel", CFrame.lookAt(middle, to), V(width, width * 1.1, (to - from).Magnitude))
		put(name .. "Joint", "Rust", CFrame.new(to), V(width * 1.5, width * 1.5, width * 1.5), Enum.PartType.Ball)
	end
	put("GiantChest", "Panel", CFrame.Angles(0.16, 0, 0.07), V(46, 40, 28))
	put("GiantBack", "Rust", CFrame.new(0, 4, 12), V(34, 52, 16))
	put("GiantCollar", "Panel", CFrame.new(0, 22, -2) * CFrame.Angles(0, 0, math.rad(90)), V(12, 30, 30), Enum.PartType.Cylinder)
	put("GiantWaist", "Rust", CFrame.new(1, -28, 1) * UPRIGHT, V(26, 22, 22), Enum.PartType.Cylinder)
	put("GiantHip", "Panel", CFrame.new(2, -44, 1) * CFrame.Angles(0, 0, -0.1), V(36, 14, 22))
	local head = CFrame.new(-7, 34, -15) * CFrame.Angles(-0.7, 0.3, 0.35)
	put("GiantHead", "Panel", head, V(22, 24, 24))
	put("GiantJaw", "Rust", head * CFrame.new(0, -11, -5), V(15, 7, 16))
	for _, side in { -1, 1 } do
		put("GiantEye", "Dark", head * CFrame.new(side * 5.5, 2, -12) * OUTWARD, V(1.4, 7, 7), Enum.PartType.Cylinder)
		put("GiantShoulder", "Panel", CFrame.new(side * 31, 15, 0) * CFrame.Angles(0, 0, side * 0.3), V(24, 24, 24), Enum.PartType.Ball)
	end
	limb("GiantArm", V(-33, 12, 0), V(-46, -26, -10), 9)
	limb("GiantFore", V(-46, -26, -10), V(-38, -70, -22), 7)
	limb("GiantArm", V(33, 12, 0), V(54, -20, -4), 9)
	limb("GiantFore", V(54, -20, -4), V(60, -66, -6), 7)
	limb("GiantLeg", V(-11, -48, 0), V(-18, -98, -8), 11)
	limb("GiantShin", V(-18, -98, -8), V(-14, -146, 2), 8)
	limb("GiantLeg", V(13, -48, 0), V(20, -90, 4), 11)
	for i = 1, 7 do
		put("GiantRib", "Rust", CFrame.new(0, 14 - i * 4.4, -14.6), V(30 - i * 2, 1.6, 2.4))
	end
	-- One eye never went out
	local eye = put("GiantEyeLit", "Dark", head * CFrame.new(-5.5, 2, -12.8) * OUTWARD, V(0.8, 4, 4), Enum.PartType.Cylinder)
	eye.Material, eye.MaterialVariant, eye.Color = Enum.Material.Neon, "", kit.colors.main
	local light = Instance.new("PointLight")
	light.Range, light.Brightness, light.Color = 60, 2, kit.colors.main
	light.Parent = eye
	-- Everything that used to be inside it
	for _ = 1, 34 do
		local from = V(random:NextNumber(-22, 22), random:NextNumber(-40, 6), random:NextNumber(-14, 8))
		local drop = random:NextNumber(50, 190)
		put("GiantGuts", "Rust", CFrame.new(from - V(0, drop / 2, 0)) * CFrame.Angles(random:NextNumber(-0.08, 0.08), 0, random:NextNumber(-0.08, 0.08)),
			V(0.5 + random:NextNumber() * 1.2, drop, 0.7))
	end
	local high = hang or 120 + 110 * s
	for i = 1, 6 do
		local x = (i - 3.5) * 13
		put("GiantSling", "Rust", CFrame.new(x * 1.2, (10 + high) / 2, 6) * CFrame.Angles(0, 0, -x * 0.003), V(1.8, (high - 10) / s, 1.8))
	end
end

-- Lattice frame between two points: what cranes, gantries and scaffolds are made of.
function Detail.truss(kit, from: Vector3, to: Vector3, width: number)
	local middle = (from + to) / 2
	local length = (to - from).Magnitude
	local turn = CFrame.lookAt(middle, to, if math.abs((to - from).Unit.Y) > 0.9 then Vector3.zAxis else Vector3.yAxis)
	for _, side in { -1, 1 } do
		for _, up in { -1, 1 } do
			local at = turn * CFrame.new(side * width / 2, up * width / 2, 0)
			kit:trim("Chord", "Rust", at.Position, V(1.1, 1.1, length), at.Rotation)
		end
	end
	local bays = math.max(math.floor(length / (width * 1.4)), 1)
	local step = length / bays
	for i = 1, bays do
		local lean = if i % 2 == 0 then 1 else -1
		for _, side in { -1, 1 } do
			local a = turn * V(side * width / 2, -lean * width / 2, -length / 2 + (i - 1) * step)
			local b = turn * V(side * width / 2, lean * width / 2, -length / 2 + i * step)
			beam(kit, "Lattice", "Rust", a, b, 0.7)
		end
	end
end

-- Bands of windows around a free-standing block, so it reads as a building with floors.
function Detail.bands(kit, centre: Vector3, size: Vector3, count: number, random: Random)
	for i = 1, count do
		local y = centre.Y - size.Y / 2 + size.Y * (i - random:NextNumber(0.2, 0.8)) / count
		kit:trim("WindowBand", "Dark", V(centre.X, y, centre.Z), V(size.X + 0.8, random:NextNumber(3, 7), size.Z + 0.8))
	end
end

Detail.Upright, Detail.Outward, Detail.Round, Detail.Beam = UPRIGHT, OUTWARD, round, beam
return Detail
