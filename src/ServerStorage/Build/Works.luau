-- The structural kit for the new descent: pieces of a works that once ran, each built from parts and each held by
-- something (a wall, a column, a cable up to a crane), never a plate put there to be stood on. Every piece is placed
-- by hand from Build/Proof's table. Coordinates are in the Mouth's space (Build/MouthWays): +X across the pit, +Y
-- up, +Z out over it; the works adds its origin.
--
-- What is stood on gets the attribute "Stand" (its name in MouthWays), so Build/MouthCheck can find it. What takes
-- the hook gets "Hook" (Movement/Controller.aim reads it) and is shaped as a thing that would take one: a ring, a
-- hook block, a shackle, a davit's eye. It is a little paler, worn by rope, never lit. Walls run along are plain
-- walls; nothing marks them.
local CollectionService = game:GetService("CollectionService")

local Works = {}
Works.__index = Works

local rgb = Color3.fromRGB
-- A dead place: concrete, rust, soot, dust, paint gone grey. Low in colour; the lamps are the only warmth.
local LOOKS = {
	concrete = { Enum.Material.Concrete, "PanelConcrete", rgb(118, 112, 104) },
	slab = { Enum.Material.Concrete, "FloorSlab", rgb(112, 108, 102) },
	broken = { Enum.Material.Concrete, "BrokenConcrete", rgb(104, 100, 94) },
	wall = { Enum.Material.Concrete, "MegaSlab", rgb(96, 92, 88) },
	rust = { Enum.Material.Slate, "RustSteel", rgb(112, 86, 70) },
	steel = { Enum.Material.Slate, "RustSteel", rgb(124, 118, 110) }, -- painted once; the paint is dust now
	grating = { Enum.Material.Concrete, "DeckPlate", rgb(98, 94, 90) },
	soot = { Enum.Material.SmoothPlastic, nil, rgb(36, 34, 33) },
	dark = { Enum.Material.SmoothPlastic, nil, rgb(22, 21, 21) },
	worn = { Enum.Material.Slate, nil, rgb(150, 146, 140) }, -- steel rubbed bright by rope
	paint = { Enum.Material.Concrete, nil, rgb(132, 120, 92) }, -- old floor paint, worn to the concrete
	glass = { Enum.Material.SmoothPlastic, nil, rgb(30, 32, 34) },
	wood = { Enum.Material.Wood, nil, rgb(84, 72, 60) },
}
Works.LOOKS = LOOKS
Works.LAMP = rgb(255, 176, 96) -- sodium work lamps
Works.FLOOR = -1400 -- the pit's floor, far down in the haze, where the columns stand
Works.WARN = rgb(255, 150, 70) -- the one warning light

function Works.new(parent: Instance, origin: Vector3, seed: number)
	return setmetatable({ parent = parent, origin = origin, random = Random.new(seed), parts = 0 }, Works)
end

-- A part. solid = false makes it dressing that blocks nothing.
function Works:part(name: string, look: string, cf: CFrame, size: Vector3, solid: boolean?): Part
	local spec = LOOKS[look]
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = CFrame.new(self.origin) * cf
	part.Material = spec[1]
	part.MaterialVariant = spec[2] or ""
	part.Color = spec[3]
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if solid == false then
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = size.Magnitude > 6
	end
	part.Parent = self.parent
	self.parts += 1
	return part
end

function Works:at(position: Vector3): CFrame
	return CFrame.new(position)
end

-- A box from one corner to the other (axis-aligned).
function Works:block(name: string, look: string, a: Vector3, b: Vector3, solid: boolean?): Part
	local lo, hi = a:Min(b), a:Max(b)
	return self:part(name, look, CFrame.new((lo + hi) / 2), hi - lo, solid)
end

-- A bar between two points.
function Works:bar(name: string, look: string, a: Vector3, b: Vector3, width: number, depth: number?, solid: boolean?): Part
	local length = (b - a).Magnitude
	return self:part(name, look, CFrame.lookAt((a + b) / 2, b), Vector3.new(width, depth or width, length), solid)
end

function Works:cylinder(name: string, look: string, a: Vector3, b: Vector3, diameter: number, solid: boolean?): Part
	local length = (b - a).Magnitude
	local part = self:part(name, look, CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0),
		Vector3.new(length, diameter, diameter), solid)
	part.Shape = Enum.PartType.Cylinder
	return part
end

-- A place to stand: exactly the box MouthWays names, so the check finds it where the table says.
function Works:stand(name: string, look: string, stand, transparent: boolean?): Part
	local part = self:part(name, look, stand.cf, stand.size)
	part:SetAttribute("Stand", name)
	if transparent then
		part.Transparency = 1
		part.CastShadow = false
	end
	return part
end

-- A hold. kind: "eye" (a ring on a plate), "hookBlock", "shackle", "davit" (the eye at a davit's end).
function Works:hold(name: string, at: Vector3, kind: string): Part
	local main
	if kind == "hookBlock" then
		-- a crane's hook block: two sheave cheeks, the pin, and the hook under it; the cheeks take the hook
		main = self:part(name, "worn", CFrame.new(at), Vector3.new(5, 6, 3.4))
		self:part("Sheave", "soot", CFrame.new(at + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.6, 4.6, 4.6), false).Shape = Enum.PartType.Cylinder
		self:bar("HookShank", "rust", at - Vector3.new(0, 3, 0), at - Vector3.new(0, 5.5, 0), 1, 1, false)
		self:part("Hook", "rust", CFrame.new(at - Vector3.new(0, 6.6, -0.7)) * CFrame.Angles(math.rad(90), 0, 0), Vector3.new(1, 1.6, 2.6), false)
	elseif kind == "shackle" then
		main = self:part(name, "worn", CFrame.new(at), Vector3.new(2.6, 2.6, 1))
		self:part("ShacklePin", "soot", CFrame.new(at + Vector3.new(0, 1.5, 0)), Vector3.new(3.2, 0.5, 0.5), false)
	elseif kind == "davit" then
		main = self:part(name, "worn", CFrame.new(at), Vector3.new(2.4, 2.4, 2.4))
		self:bar("DavitCable", "soot", at - Vector3.new(0, 1.2, 0), at - Vector3.new(0, 9, 0), 0.25, 0.25, false)
	else -- an eye-bolt: a plate and a ring
		main = self:part(name, "worn", CFrame.new(at), Vector3.new(2.2, 2.2, 0.8))
		self:part("EyePlate", "rust", CFrame.new(at + Vector3.new(0, 1.4, 0)), Vector3.new(3, 0.6, 3), false)
	end
	main:SetAttribute("Hook", true)
	main.Name = "Hold" .. name
	return main
end

-- A caged work lamp: a guard, a dim bulb, and its light, on an arm back to what it is fixed to (mount). A few
-- working lamps draw the eye down each way.
function Works:lamp(at: Vector3, range: number?, color: Color3?, mount: Vector3?)
	self:part("LampCage", "soot", CFrame.new(at), Vector3.new(1.4, 1.8, 1.4), false)
	if mount then
		self:bar("LampArm", "rust", at, mount, 0.3, 0.3, false)
	end
	local bulb = self:part("LampBulb", "soot", CFrame.new(at - Vector3.new(0, 0.2, 0)), Vector3.new(0.8, 1, 0.8), false)
	bulb.Material = Enum.Material.Neon
	bulb.Color = (color or Works.LAMP):Lerp(Color3.new(0, 0, 0), 0.35)
	local light = Instance.new("PointLight")
	light.Range = range or 34
	light.Brightness = 1.6
	light.Color = color or Works.LAMP
	light.Shadows = false
	light.Parent = bulb
	return bulb
end

-- Torn concrete: a ragged lip of broken pieces and rebar ends along one edge of a slab. a and b are the two ends
-- of the edge at the slab's top; out points away from the slab.
function Works:torn(a: Vector3, b: Vector3, out: Vector3, thick: number)
	local length = (b - a).Magnitude
	local along = (b - a).Unit
	local n = math.max(2, math.floor(length / 9))
	for i = 0, n - 1 do
		local t = (i + 0.5) / n
		local at = a + along * (t * length) - Vector3.yAxis * thick / 2
		local w = length / n * (0.6 + self.random:NextNumber() * 0.5)
		local reach = 1 + self.random:NextNumber() * 2.5
		self:part("TornEdge", "broken", CFrame.lookAt(at + out * (reach / 2 - 0.4), at + out * 5) * CFrame.Angles(
			self.random:NextNumber(-0.25, 0.25), 0, self.random:NextNumber(-0.15, 0.15)), Vector3.new(w, thick * 0.8, reach), false)
		if self.random:NextNumber() < 0.7 then
			local root = at + out * reach
			local tip = root + out * (2 + self.random:NextNumber() * 4) + Vector3.new(0, self.random:NextNumber(-2.5, 1), 0)
			self:bar("Rebar", "rust", root - out * 0.5, tip, 0.22, 0.22, false)
		end
	end
end

-- Handrail along a line at a floor: posts and two rails. Dressing.
function Works:railing(a: Vector3, b: Vector3)
	local length = (b - a).Magnitude
	self:bar("Rail", "rust", a + Vector3.yAxis * 3.4, b + Vector3.yAxis * 3.4, 0.25, 0.25, false)
	self:bar("Rail", "rust", a + Vector3.yAxis * 1.8, b + Vector3.yAxis * 1.8, 0.18, 0.18, false)
	local posts = math.max(1, math.floor(length / 8))
	for i = 0, posts do
		local p = a:Lerp(b, i / posts)
		self:bar("RailPost", "rust", p, p + Vector3.yAxis * 3.4, 0.25, 0.25, false)
	end
end

-- An I-beam between two points: web and two flanges. depth is the beam's height, width its flanges.
function Works:ibeam(a: Vector3, b: Vector3, depth: number, width: number, look: string?)
	local cf = CFrame.lookAt((a + b) / 2, b)
	local length = (b - a).Magnitude
	local up = cf.UpVector
	local s = look or "rust"
	self:part("BeamWeb", s, cf, Vector3.new(width * 0.18, depth, length))
	self:part("BeamFlange", s, cf + up * (depth / 2 - 0.2), Vector3.new(width, 0.4, length))
	self:part("BeamFlange", s, cf - up * (depth / 2 - 0.2), Vector3.new(width, 0.4, length))
end

-- A lattice between two points (the side of a jib or a bridge): two chords and diagonals. Dressing but the chords.
function Works:truss(a: Vector3, b: Vector3, height: number, side: Vector3)
	local length = (b - a).Magnitude
	local down = -Vector3.yAxis * height
	self:bar("Chord", "rust", a, b, 0.9, 0.9)
	self:bar("Chord", "rust", a + down, b + down, 0.9, 0.9)
	local n = math.max(2, math.floor(length / height))
	for i = 0, n - 1 do
		local p, q = a:Lerp(b, i / n), a:Lerp(b, (i + 1) / n)
		self:bar("Diagonal", "rust", if i % 2 == 0 then p else p + down, if i % 2 == 0 then q + down else q, 0.45, 0.45, false)
		self:bar("Strut", "rust", p, p + down, 0.45, 0.45, false)
	end
	self:bar("Strut", "rust", b, b + down, 0.45, 0.45, false)
end

------------------------------------------------------------------------------------------------------------------
-- The pieces. Each takes the stand box from MouthWays (where one is walked on) and builds what holds it.

-- The pit wall: a mass with the storeys it cut through showing as bands, ribs between bays, and dark openings.
-- face: the inside face's centre; normal: into the pit; width along the face; from top to bottom.
-- clear: ranges along the face ({ from, to }, in the world axis it runs along) kept bare, for a wall run along.
function Works:pitWall(face: Vector3, normal: Vector3, width: number, top: number, bottom: number, clear: { { number } })
	local across = normal:Cross(Vector3.yAxis).Unit
	local height = top - bottom
	local thick = 40
	local centre = Vector3.new(face.X, (top + bottom) / 2, face.Z) - normal * thick / 2
	-- the mass, in pieces no longer than the engine allows
	local pieces = math.ceil(height / 1800)
	for i = 0, pieces - 1 do
		local y0 = top - height * i / pieces
		local y1 = top - height * (i + 1) / pieces
		local part = self:part("PitWall", "wall", CFrame.lookAlong(Vector3.new(centre.X, (y0 + y1) / 2, centre.Z), -normal),
			Vector3.new(width, y0 - y1, thick))
		part:SetAttribute("Root", true)
	end
	-- storey bands every 36, a rib every 60: the megastructure in section
	for y = top - 14, bottom + 60, -36 do
		self:part("StoreyBand", "concrete", CFrame.lookAlong(Vector3.new(face.X, y, face.Z) + normal * 0.6, -normal), Vector3.new(width, 2.4, 1.2), false)
	end
	local function bare(at: Vector3, margin: number): boolean
		local along = if math.abs(across.X) > 0.5 then at.X else at.Z
		for _, range in clear do
			if along > range[1] - margin and along < range[2] + margin then
				return true
			end
		end
		return false
	end
	for k = -width / 2 + 30, width / 2 - 30, 60 do
		local x = Vector3.new(face.X, 0, face.Z) + across * k
		if bare(x, 4) then
			continue
		end
		self:part("Rib", "concrete", CFrame.lookAlong(Vector3.new(x.X, (top - 20 + bottom) / 2, x.Z) + normal * 1.4, -normal),
			Vector3.new(4, top - 20 - bottom, 2.8), false)
	end
	-- dark doorways and windows into the floors behind, here and there, for scale
	for y = top - 28, bottom + 200, -36 do
		for k = -width / 2 + 45, width / 2 - 45, 60 do
			if self.random:NextNumber() < 0.28 then
				local x = Vector3.new(face.X, 0, face.Z) + across * (k + self.random:NextNumber(-10, 10))
				if bare(x, 8) and y > -80 then
					continue
				end
				local tall = if self.random:NextNumber() < 0.5 then 8 else 5
				self:part("Opening", "dark", CFrame.lookAlong(Vector3.new(x.X, y + tall / 2, x.Z) + normal * 0.05, -normal),
					Vector3.new(if tall == 8 then 4.5 else 10, tall, 0.2), false)
			end
		end
	end
end

-- Ground at the rim: a slab of roof round the pit, thick, that the pit walls hold.
function Works:rim(a: Vector3, b: Vector3)
	local part = self:block("Rim", "slab", a, b)
	part:SetAttribute("Root", true)
	return part
end

-- The loading apron: its floor is a stand; a kerb at the edge, bay lines in old paint.
function Works:apron(name: string, stand)
	local floor = self:stand(name, "slab", stand)
	floor:SetAttribute("Root", true)
	local top = stand.cf.Y + stand.size.Y / 2
	local x0, x1 = stand.cf.X - stand.size.X / 2, stand.cf.X + stand.size.X / 2
	self:block("Kerb", "concrete", Vector3.new(x0, top, -1.2), Vector3.new(x1, top + 0.5, 0), false)
	for x = x0 + 30, x1 - 30, 44 do
		self:block("BayLine", "paint", Vector3.new(x - 0.4, top, -60), Vector3.new(x + 0.4, top + 0.05, -2), false)
	end
	self:block("BayLine", "paint", Vector3.new(x0 + 10, top, -6.4), Vector3.new(x1 - 10, top + 0.05, -5.6), false)
	return floor
end

-- A pipe rack on the wall at x = wall: its grating walkway is the stand; brackets out of the wall every 16; a bed
-- of pipes under the walkway; a handrail on the open side, broken where the rack is torn.
function Works:rack(name: string, stand, wallX: number, side: number)
	local floor = self:stand(name, "grating", stand)
	local top = stand.cf.Y + stand.size.Y / 2
	local z0, z1 = stand.cf.Z - stand.size.Z / 2, stand.cf.Z + stand.size.Z / 2
	local inner = wallX + side * stand.size.X + side * 1
	for z = z0 + 4, z1 - 2, 16 do
		self:block("RackBracket", "rust", Vector3.new(wallX, top - 5, z - 0.7), Vector3.new(inner, top - 1, z + 0.7))
		self:bar("RackStrut", "rust", Vector3.new(wallX, top - 14, z), Vector3.new(inner - side * 1, top - 4.5, z), 0.6, 0.6, false)
	end
	for k, d in { 2.6, 1.8, 2.2 } do
		local x = wallX + side * (2 + k * 3.2)
		self:cylinder("Pipe", "rust", Vector3.new(x, top - 3, z0), Vector3.new(x, top - 3, z1), d, false)
	end
	self:railing(Vector3.new(inner - side * 0.5, top, z0 + 1), Vector3.new(inner - side * 0.5, top, z1 - 1))
	return floor
end

-- A cable tray hung from the wall: a shallow tray (the stand), cables in it, rods up to brackets.
function Works:tray(name: string, stand, wallX: number, side: number)
	local floor = self:stand(name, "grating", stand)
	local top = stand.cf.Y + stand.size.Y / 2
	local z0, z1 = stand.cf.Z - stand.size.Z / 2, stand.cf.Z + stand.size.Z / 2
	local inner = wallX + side * stand.size.X
	self:block("TrayLip", "rust", Vector3.new(inner, top, z0), Vector3.new(inner + side * 0.4, top + 0.8, z1), false)
	for z = z0 + 3, z1, 12 do
		self:block("TrayBracket", "rust", Vector3.new(wallX, top + 9, z - 0.5), Vector3.new(inner + side * 0.6, top + 10, z + 0.5))
		self:bar("TrayRod", "rust", Vector3.new(inner + side * 0.3, top + 9, z), Vector3.new(inner + side * 0.3, top - 0.5, z), 0.3, 0.3, false)
	end
	for k = 1, 5 do
		self:bar("Cable", "soot", Vector3.new(wallX + side * (k * 1.6), top + 0.35, z0), Vector3.new(wallX + side * (k * 1.6), top + 0.35, z1), 0.6, 0.6, false)
	end
	return floor
end

-- The downcomer: a great pipe down the wall at a slant, with a service catwalk on it (the stand), clamps to the wall.
function Works:downcomer(name: string, stand, wallX: number, side: number)
	local floor = self:stand(name, "grating", stand)
	local cf, size = stand.cf, stand.size
	local up, look = cf.UpVector, cf.LookVector
	local half = size.Z / 2
	local a, b = cf.Position - look * half - up * 5.5, cf.Position + look * half - up * 5.5
	self:cylinder("Downcomer", "rust", a - look * 10, b + look * 6, 9)
	for k = -half + 8, half, 24 do
		local at = cf.Position + look * k - up * 5.5
		self:block("Clamp", "rust", Vector3.new(wallX, at.Y - 1, at.Z - 1), Vector3.new(at.X, at.Y + 1, at.Z + 1))
		self:part("ClampBand", "rust", CFrame.lookAlong(at, look), Vector3.new(10, 10, 0.8), false)
	end
	local edge = cf.Position + cf.RightVector * (-side * (size.X / 2 - 0.5))
	self:railing(edge - look * (half - 1) + up * 0.1, edge + look * (half - 1) + up * 0.1)
	return floor
end

-- A gallery, gantry or landing on the wall: grating on beams that go into the wall, posts down to a corbel.
function Works:gallery(name: string, stand, wallX: number?, wallZ: number?)
	local floor = self:stand(name, "grating", stand)
	local top = stand.cf.Y + stand.size.Y / 2
	local half = stand.size / 2
	local c = stand.cf.Position
	if wallX then
		for z = c.Z - half.Z + 2, c.Z + half.Z - 1, 10 do
			self:block("GalleryBeam", "rust", Vector3.new(wallX, top - 3, z - 0.5), Vector3.new(c.X + half.X, top - 1, z + 0.5))
		end
	end
	if wallZ then
		for x = c.X - half.X + 2, c.X + half.X - 1, 10 do
			self:block("GalleryBeam", "rust", Vector3.new(x - 0.5, top - 3, wallZ), Vector3.new(x + 0.5, top - 1, c.Z - half.Z))
		end
	end
	return floor
end

-- A flight of stairs: steps you see, a ramp you walk (hidden, so running down is smooth), stringers to the wall.
function Works:stair(name: string, stand, wallZ: number)
	local ramp = self:stand(name, "grating", stand, true)
	local cf, size = stand.cf, stand.size
	local look, up = cf.LookVector, cf.UpVector
	local half = size.Z / 2
	local n = math.floor(size.Z / 1.6)
	for i = 0, n - 1 do
		local at = cf.Position + look * (-half + (i + 0.5) * size.Z / n) + up * (size.Y / 2)
		self:part("Step", "grating", CFrame.lookAlong(Vector3.new(at.X, at.Y - 0.3, at.Z), Vector3.new(look.X, 0, look.Z)), Vector3.new(size.X, 0.5, 1.5), false)
	end
	for _, s in { -1, 1 } do
		local off = cf.RightVector * (s * (size.X / 2 + 0.3))
		self:bar("Stringer", "rust", cf.Position - look * half + off - up * 0.6, cf.Position + look * half + off - up * 0.6, 0.4, 1.6)
	end
	-- the side away from the wall has a rail; under each end a bracket back to the wall
	for _, k in { -half + 2, half - 2 } do
		local at = cf.Position + look * k - up * 1.5
		self:block("StairBracket", "rust", Vector3.new(at.X - 0.5, at.Y - 1, at.Z), Vector3.new(at.X + 0.5, at.Y + 0.5, wallZ))
	end
	return ramp
end

-- A freight floor: the slab (the stand), its torn edges with rebar, an edge beam, and columns under it down into the
-- haze. torn: which edges are broken, of "x0", "x1", "z0", "z1". wallZ: the back wall, if it is built into it.
function Works:floor(name: string, stand, torn: { string }, columns: boolean, wallZ: number?)
	local floor = self:stand(name, "slab", stand)
	local c, half = stand.cf.Position, stand.size / 2
	local top = c.Y + half.Y
	local thick = stand.size.Y
	local corners = {
		x0 = { Vector3.new(c.X - half.X, top, c.Z - half.Z), Vector3.new(c.X - half.X, top, c.Z + half.Z), -Vector3.xAxis },
		x1 = { Vector3.new(c.X + half.X, top, c.Z - half.Z), Vector3.new(c.X + half.X, top, c.Z + half.Z), Vector3.xAxis },
		z0 = { Vector3.new(c.X - half.X, top, c.Z - half.Z), Vector3.new(c.X + half.X, top, c.Z - half.Z), -Vector3.zAxis },
		z1 = { Vector3.new(c.X - half.X, top, c.Z + half.Z), Vector3.new(c.X + half.X, top, c.Z + half.Z), Vector3.zAxis },
	}
	for _, side in torn do
		local e = corners[side]
		self:torn(e[1], e[2], e[3], thick)
	end
	-- beams under the slab along X, every 18
	for z = c.Z - half.Z + 3, c.Z + half.Z - 2, 18 do
		self:block("FloorBeam", "rust", Vector3.new(c.X - half.X + 1, top - thick - 3, z - 0.6), Vector3.new(c.X + half.X - 1, top - thick, z + 0.6))
	end
	if columns then
		for _, x in { c.X - half.X + 4, c.X, c.X + half.X - 4 } do
			for _, z in { c.Z - half.Z + 4, c.Z + half.Z - 4 } do
				if half.Z > 6 or z == c.Z - half.Z + 4 then
					local foot = if z > 478 then -220 else Works.FLOOR -- over the quay, it stands on it
					self:block("Column", "concrete", Vector3.new(x - 1.6, top - thick - 3, z - 1.6), Vector3.new(x + 1.6, foot, z + 1.6))
				end
			end
		end
	end
	if wallZ then
		self:block("FloorCorbel", "concrete", Vector3.new(c.X - half.X, top - thick - 4, wallZ), Vector3.new(c.X + half.X, top - thick, c.Z - half.Z + 3))
	end
	return floor
end

-- A slab fallen from one floor to the next, leaning, still bonded at its broken ends: rebar out of both ends.
function Works:fallen(name: string, stand)
	local slab = self:stand(name, "broken", stand)
	local cf, size = stand.cf, stand.size
	local look, right = cf.LookVector, cf.RightVector
	for _, s in { -1, 1 } do
		local edgeA = cf.Position + look * (s * size.Z / 2) - right * size.X / 2
		local edgeB = cf.Position + look * (s * size.Z / 2) + right * size.X / 2
		for k = 0, 4 do
			local p = edgeA:Lerp(edgeB, (k + 0.5) / 5)
			self:bar("Rebar", "rust", p, p + look * (s * 4) + Vector3.new(0, self.random:NextNumber(-1.5, 1), 0), 0.22, 0.22, false)
		end
	end
	return slab
end

-- A girder that fell and lies across a floor, propped up on rubble at both ends: slid under.
function Works:fallenBeam(solid)
	local cf, size = solid.cf, solid.size
	self:part("FallenBeam", "rust", cf, size)
	for _, s in { -1, 1 } do
		local at = cf * Vector3.new(s * (size.X / 2 - 10), -size.Y / 2, 0)
		self:block("Rubble", "broken", at - Vector3.new(3, 4.2, 3), at + Vector3.new(3, 0, 3))
	end
end

-- The dock jib: an arm out of the back wall over the pit, its top the walkway, a truss under it, tie bars from
-- its tip back to a post on the apron.
function Works:jib(name: string, stand, postY: number)
	local floor = self:stand(name, "grating", stand)
	local c, half = stand.cf.Position, stand.size / 2
	local top = c.Y + half.Y
	for _, s in { -1, 1 } do
		local x = c.X + s * (half.X - 0.5)
		self:truss(Vector3.new(x, top - 1.5, c.Z - half.Z), Vector3.new(x, top - 1.5, c.Z + half.Z), 8, Vector3.xAxis)
		self:railing(Vector3.new(x, top, c.Z - half.Z + 2), Vector3.new(x, top, c.Z + half.Z - 1))
	end
	-- the slewing post in the wall under the apron, and the mast it hangs from
	self:block("JibPost", "rust", Vector3.new(c.X - 5, top - 26, -8), Vector3.new(c.X + 5, top + 0, 1))
	self:block("JibMast", "rust", Vector3.new(c.X - 2, 0, -6), Vector3.new(c.X + 2, postY, -2))
	for _, s in { -1, 1 } do
		self:bar("TieBar", "rust", Vector3.new(c.X + s * 1.5, postY - 1, -4), Vector3.new(c.X + s * (half.X - 0.5), top + 0.5, c.Z + half.Z - 2), 0.5, 0.5, false)
	end
	self:block("JibTip", "rust", Vector3.new(c.X - half.X, top - 10, c.Z + half.Z - 2), Vector3.new(c.X + half.X, top - 0.1, c.Z + half.Z))
	return floor
end

-- A travelling crane: two box girders across the pit on end carriages that sit on the rails along the rims, and a
-- trolley at trolleyX. Returns the height of the girders' underside, from which its cables hang.
function Works:bridge(z: number, x0: number, x1: number, trolleyX: number): number
	local under, top = 4, 13
	for _, dz in { -4, 4 } do
		self:block("CraneGirder", "steel", Vector3.new(x0, under, z + dz - 1.4), Vector3.new(x1, top, z + dz + 1.4))
	end
	for _, x in { x0, x1 } do
		self:block("EndCarriage", "steel", Vector3.new(x - 4, 1.6, z - 9), Vector3.new(x + 4, top + 1, z + 9))
		self:block("CraneWheel", "soot", Vector3.new(x - 1.2, 0, z - 7), Vector3.new(x + 1.2, 1.6, z + 7))
	end
	self:block("Trolley", "steel", Vector3.new(trolleyX - 5, top, z - 7), Vector3.new(trolleyX + 5, top + 5, z + 7))
	self:block("TrolleyDrum", "soot", Vector3.new(trolleyX - 3, under - 2, z - 3), Vector3.new(trolleyX + 3, under, z + 3))
	return under - 2
end

-- Cables from a trolley's drum down to something hung from it.
function Works:cables(fromY: number, to: Vector3, spread: number)
	for _, d in { -spread, spread } do
		self:bar("HoistCable", "soot", Vector3.new(to.X + d, fromY, to.Z), Vector3.new(to.X + d, to.Y, to.Z), 0.3, 0.3, false)
	end
end

-- A girder load still slung under a crane: an I-section (its top is the stand), two lugs, slings up to a hook
-- block, the hook block on cables up to the trolley.
function Works:load(name: string, stand, hookY: number, drumY: number)
	local floor = self:stand(name, "steel", stand)
	local c, half = stand.cf.Position, stand.size / 2
	local top = c.Y + half.Y
	self:block("LoadWeb", "steel", Vector3.new(c.X - 0.6, top - 8, c.Z - half.Z), Vector3.new(c.X + 0.6, top - stand.size.Y, c.Z + half.Z))
	self:block("LoadFlange", "steel", Vector3.new(c.X - half.X, top - 9, c.Z - half.Z), Vector3.new(c.X + half.X, top - 8, c.Z + half.Z))
	local block = Vector3.new(c.X, hookY, c.Z)
	self:block("HookBlock", "steel", block - Vector3.new(2.5, 3, 1.6), block + Vector3.new(2.5, 3, 1.6))
	self:cables(drumY, block + Vector3.new(0, 3, 0), 1.2)
	for _, s in { -1, 1 } do
		local lug = Vector3.new(c.X, top, c.Z + s * (half.Z - 10))
		self:block("Lug", "rust", lug - Vector3.new(0.4, 0, 1), lug + Vector3.new(0.4, 2, 1), false)
		self:bar("Sling", "soot", lug + Vector3.new(0, 1.6, 0), block - Vector3.new(0, 3, 0), 0.35, 0.35, false)
	end
	return floor
end

-- A freight cage hung on a crane's hook: a mesh box with a roof (the stand), its hook block and cables.
function Works:cage(name: string, stand, hookY: number, drumY: number)
	local roof = self:stand(name, "steel", stand)
	local c, half = stand.cf.Position, stand.size / 2
	local top = c.Y + half.Y
	local bottom = top - 12
	self:block("CageFloor", "steel", Vector3.new(c.X - half.X, bottom - 1, c.Z - half.Z), Vector3.new(c.X + half.X, bottom, c.Z + half.Z))
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			local x, z = c.X + sx * (half.X - 0.4), c.Z + sz * (half.Z - 0.4)
			self:block("CagePost", "rust", Vector3.new(x - 0.4, bottom, z - 0.4), Vector3.new(x + 0.4, top - stand.size.Y, z + 0.4))
		end
	end
	for k = -half.Z + 2, half.Z - 2, 2.5 do
		for _, sx in { -1, 1 } do
			self:bar("CageBar", "rust", Vector3.new(c.X + sx * (half.X - 0.4), bottom, c.Z + k), Vector3.new(c.X + sx * (half.X - 0.4), top - 2, c.Z + k), 0.2, 0.2, false)
		end
	end
	-- stock still in it: crated steel
	self:block("Crate", "wood", Vector3.new(c.X - 5, bottom, c.Z - 8), Vector3.new(c.X + 3, bottom + 6, c.Z + 2), false)
	local block = Vector3.new(c.X, hookY, c.Z + 6)
	self:block("HookBlock", "steel", block - Vector3.new(2.5, 3, 1.6), block + Vector3.new(2.5, 3, 1.6))
	self:cables(drumY, block + Vector3.new(0, 3, 0), 1.2)
	for _, s in { -1, 1 } do
		self:bar("Sling", "soot", Vector3.new(c.X + s * (half.X - 1), top, c.Z + 6), block - Vector3.new(0, 3, 0), 0.35, 0.35, false)
	end
	return roof
end

-- An office floor in the right wall, its front sheared off: the floor (the stand), cross walls with doorways,
-- dead windows in the back, desks, a ceiling over part of it ({ z0, z1 }), the torn front edge.
function Works:office(name: string, stand, wallX: number, ceiling: { number }?)
	local floor = self:stand(name, "slab", stand)
	local c, half = stand.cf.Position, stand.size / 2
	local top = c.Y + half.Y
	local x0, x1 = c.X - half.X, c.X + half.X
	local z0, z1 = c.Z - half.Z, c.Z + half.Z
	self:torn(Vector3.new(x0, top, z0), Vector3.new(x0, top, z1), -Vector3.xAxis, stand.size.Y)
	self:block("OfficeCorbel", "concrete", Vector3.new(x0 + 6, top - stand.size.Y - 4, z0 + 1), Vector3.new(wallX, top - stand.size.Y, z1 - 1))
	local storey = 12
	-- cross walls every 24 with a doorway in the middle, part of each wall gone at the sheared front
	for z = z0 + 24, z1 - 6, 24 do
		local door = (x0 + x1) / 2
		self:block("CrossWall", "concrete", Vector3.new(x0 + 6 + self.random:NextNumber(0, 5), top, z - 0.4), Vector3.new(door - 5, top + storey, z + 0.4))
		self:block("CrossWall", "concrete", Vector3.new(door + 5, top, z - 0.4), Vector3.new(wallX, top + storey, z + 0.4))
		self:block("Lintel", "concrete", Vector3.new(door - 5, top + 8, z - 0.4), Vector3.new(door + 5, top + storey, z + 0.4))
	end
	for z = z0 + 6, z1 - 6, 12 do
		self:block("BackWindow", "glass", Vector3.new(wallX - 0.2, top + 4, z - 3), Vector3.new(wallX, top + 9, z + 3), false)
		if self.random:NextNumber() < 0.6 then
			local x = wallX - 6
			self:block("Desk", "wood", Vector3.new(x - 2, top, z - 3), Vector3.new(x + 2, top + 2.6, z + 3), false)
		end
	end
	if ceiling then
		self:block("Ceiling", "slab", Vector3.new(x0 + 4, top + storey, ceiling[1]), Vector3.new(wallX, top + storey + 2, ceiling[2]))
	end
	return floor
end

-- A roof davit: a post on the rim and an arm out over the pit; its end eye is the hold.
function Works:davit(at: Vector3, wallX: number)
	self:block("DavitPost", "rust", Vector3.new(wallX + 2, 0, at.Z - 1), Vector3.new(wallX + 5, at.Y + 6, at.Z + 1))
	self:bar("DavitArm", "rust", Vector3.new(wallX + 3.5, at.Y + 5, at.Z), at + Vector3.new(1.2, 1, 0), 1.2, 1.4)
end

-- A hoist beam out of a wall at a height, its end eye the hold.
function Works:hoistBeam(at: Vector3, wallX: number)
	self:ibeam(Vector3.new(wallX, at.Y + 2.2, at.Z), Vector3.new(at.X - 1, at.Y + 2.2, at.Z), 2.6, 1.6)
end

return Works
