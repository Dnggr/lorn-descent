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
	return setmetatable({ parent = parent, origin = origin, random = Random.new(seed), parts = 0, dressing = false, extras = {} }, Works)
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
	if self.dressing then
		-- the second pass: a solid piece that would stand in a flight or over a place stood on is not built
		if solid ~= false and self.keep and self.keep(cf, size, 4) then
			return part
		end
		table.insert(self.extras, part)
	end
	part.Parent = self.parent
	self.parts += 1
	return part
end

-- Whether a box (in the Mouth's space) is in the way of a flight or over a place stood on. Only the second pass
-- asks: Build/Proof gives the works its keep once the ways are placed.
function Works:blocked(cf: CFrame, size: Vector3, margin: number?): boolean
	return self.keep ~= nil and self.keep(cf, size, margin or 4)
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
	local bulb = self:part("LampBulb", "soot", CFrame.new(at - Vector3.new(0, 0.2, 0)), Vector3.new(1, 1.2, 1), false)
	bulb.Material = Enum.Material.Neon
	bulb.Color = (color or Works.LAMP):Lerp(Color3.new(0, 0, 0), 0.12)
	local light = Instance.new("PointLight")
	light.Range = math.max(range or 40, 40) -- 40 and over: the nearest show as cones in the haze (LightClient)
	light.Brightness = 3.2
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
function Works:bridge(z: number, x0: number, x1: number, trolleyX: number, base: number?): number
	local b = base or 0
	local under, top = b + 4, b + 13
	for _, dz in { -4, 4 } do
		self:block("CraneGirder", "steel", Vector3.new(x0, under, z + dz - 1.4), Vector3.new(x1, top, z + dz + 1.4))
	end
	for _, x in { x0, x1 } do
		self:block("EndCarriage", "steel", Vector3.new(x - 4, b + 1.6, z - 9), Vector3.new(x + 4, top + 1, z + 9))
		self:block("CraneWheel", "soot", Vector3.new(x - 1.2, b, z - 7), Vector3.new(x + 1.2, b + 1.6, z + 7))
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

------------------------------------------------------------------------------------------------------------------
-- The second pass (works.dressing on): what the ways hang in. The pit was cut through a building, and it shows:
-- the frame the freight floors were part of, the rooms the cut went through, the services on the walls, and what
-- still hangs lower in the well. Solid pieces in the way of a flight are left out (see part); Build/Proof takes
-- away whatever that leaves held by nothing.

-- The frame of the store: columns on lines along the pit at xs, a bay apart from z0 to z1, beams along and across
-- at every storey from top down, more of it left standing the deeper it is; here and there a piece of floor still
-- on its beams, a brace, a tie back to the wall at wallX, a bulkhead lamp still on. Under the last storey the
-- columns go down into the haze.
function Works:frame(xs: { number }, z0: number, z1: number, bay: number, top: number, storey: number, levels: number, wallX: number)
	local r = self.random
	local V = Vector3.new
	local xa, xb = xs[1], xs[#xs]
	for k = 0, levels do
		local y = top - k * storey
		local left = math.clamp(0.35 + k * 0.09, 0, 0.9)
		for z = z0, z1, bay do
			for _, x in xs do
				if k < levels then
					if k > 0 or r:NextNumber() < 0.6 then
						self:block("FrameColumn", "concrete", V(x - 2.2, y - storey, z - 2.2), V(x + 2.2, y, z + 2.2))
						if k >= 1 and r:NextNumber() < 0.16 then
							local side = if x == xa then -1 else 1
							self:lamp(V(x + side * 2.9, y - 9, z), 30)
						end
					end
				else
					local foot = if z > 478 then -220 else Works.FLOOR
					if y > foot then
						self:block("FrameColumn", "concrete", V(x - 2.2, foot, z - 2.2), V(x + 2.2, y, z + 2.2))
					end
				end
				if z + bay <= z1 and r:NextNumber() < left then
					self:block("FrameBeam", "concrete", V(x - 1.5, y - 4, z + 2.2), V(x + 1.5, y, z + bay - 2.2))
				end
				-- what is left of the wall that closed the bay: a panel up from the beam below or down from this one
				if k < levels and z + bay <= z1 and r:NextNumber() < 0.3 then
					local tall = r:NextNumber(8, storey - 4)
					local wide = bay * r:NextNumber(0.4, 1) - 4.4
					local from = if r:NextNumber() < 0.5 then z + 2.2 else z + bay - 2.2 - wide
					local low = if r:NextNumber() < 0.6 then y - storey else y - 4 - tall
					self:block("FramePanel", "wall", V(x - 0.7, low, from), V(x + 0.7, low + tall, from + wide))
				end
				if k < levels and z + bay <= z1 and r:NextNumber() < 0.14 then
					local up = r:NextNumber() < 0.5
					self:bar("FrameBrace", "rust", V(x, if up then y - storey else y - 4, z + 2), V(x, if up then y - 4 else y - storey, z + bay - 2), 0.7, 0.7, false)
				end
			end
			if r:NextNumber() < left then
				self:block("FrameBeam", "concrete", V(xa + 2.2, y - 4, z - 1.5), V(xb - 2.2, y, z + 1.5))
			end
			if k > 0 and r:NextNumber() < 0.3 then
				self:block("FrameTie", "concrete", V(wallX, y - 4, z - 1.5), V(xa - 2.2, y, z + 1.5))
			end
			-- a piece of the floor that was here, still on its beams
			if k > 0 and z + bay <= z1 and r:NextNumber() < 0.2 then
				local w = r:NextNumber(26, 70)
				local fromLeft = r:NextNumber() < 0.5
				local a = if fromLeft then xa - 2.2 else xb + 2.2 - w
				local zEnd = z + bay * (if r:NextNumber() < 0.5 then 1 else r:NextNumber(0.45, 0.8))
				local cf, size = CFrame.new(a + w / 2, y + 1, (z + zEnd) / 2), V(w, 2, zEnd - z + 2)
				if not self:blocked(cf, size, 5) then
					self:part("FloorRemnant", "slab", cf, size)
					if k <= 8 then
						local edge = if fromLeft then a + w else a
						self:torn(V(edge, y + 2, z - 1), V(edge, y + 2, zEnd + 1), if fromLeft then Vector3.xAxis else -Vector3.xAxis, 2)
					end
				end
			end
		end
	end
end

-- Rooms the cut went through, in a wall: at a storey line a stub of floor out of the wall, the cross walls each
-- side sheared short, a stub of the ceiling, and the dark of the room behind. A few still have a lamp on, and
-- further down a window or two is lit. Arguments as pitWall; lit: down to where lamps still burn.
function Works:cells(face: Vector3, normal: Vector3, width: number, top: number, bottom: number, lit: number)
	local r = self.random
	local across = normal:Cross(Vector3.yAxis).Unit
	local function at(k: number, y: number, out: number): Vector3
		return Vector3.new(face.X, y, face.Z) + across * k + normal * out
	end
	for y = top - 14, bottom, -36 do
		for k = -width / 2 + 60, width / 2 - 60, 60 do
			if r:NextNumber() < 0.34 then
				local w, d = r:NextNumber(20, 50), r:NextNumber(5, 13)
				local c = k + r:NextNumber(-1, 1) * (52 - w) / 2
				if self:blocked(CFrame.lookAlong(at(c, y + 8, d / 2), -normal), Vector3.new(w + 2, 20, d + 2), 5) then
					continue
				end
				self:part("CellFloor", "slab", CFrame.lookAlong(at(c, y + 0.2, d / 2), -normal), Vector3.new(w, 2, d))
				-- the room behind: dark, or its light still on (a lamp near the top of the pit, only the glow lower down)
				local on = y > lit - 200 and r:NextNumber() < 0.24
				local back = self:part(if on then "CellLit" else "CellDark", "dark", CFrame.lookAlong(at(c, y + 7.2, 0.12), -normal), Vector3.new(w - 1, 12, 0.2), false)
				if on then
					back.Material = Enum.Material.Neon
					back.Color = Works.LAMP:Lerp(Color3.new(0, 0, 0), 0.62)
				end
				for _, s in { -1, 1 } do
					local reach = d * r:NextNumber(0.45, 1)
					self:part("CellWall", "concrete", CFrame.lookAlong(at(c + s * (w / 2 - 0.4), y + 7.2, reach / 2), -normal), Vector3.new(0.8, 12, reach))
				end
				if r:NextNumber() < 0.65 then
					local reach = d * r:NextNumber(0.35, 1)
					self:part("CellCeiling", "slab", CFrame.lookAlong(at(c, y + 14, reach / 2), -normal), Vector3.new(w, 1.6, reach))
				end
				if on and y > lit then
					self:lamp(at(c + r:NextNumber(-0.3, 0.3) * w, y + 11, 1.6), 28, nil, at(c, y + 11, 0))
				end
			elseif r:NextNumber() < 0.1 then
				-- a window still lit, deep in the wall: no light to cast, only the pane
				local pane = self:part("LitWindow", "glass", CFrame.lookAlong(at(k + r:NextNumber(-20, 20), y + 6, 0.1), -normal), Vector3.new(r:NextNumber(3, 7), 4, 0.2), false)
				pane.Material = Enum.Material.Neon
				pane.Color = Works.LAMP:Lerp(Color3.new(0, 0, 0), 0.45)
			end
		end
	end
end

-- The services on a wall: risers (pipes and ducts) down from near the top, and mains along it in lengths between
-- the ribs. Arguments as pitWall.
function Works:services(face: Vector3, normal: Vector3, width: number, top: number, bottom: number)
	local r = self.random
	local across = normal:Cross(Vector3.yAxis).Unit
	local function at(k: number, y: number, out: number): Vector3
		return Vector3.new(face.X, y, face.Z) + across * k + normal * out
	end
	for k = -width / 2 + 14, width / 2 - 14, 43 do
		if r:NextNumber() < 0.6 then
			local from = top - r:NextNumber(4, 60)
			local to = math.max(bottom, from - r:NextNumber(260, 900))
			if r:NextNumber() < 0.7 then
				local d = r:NextNumber(2.2, 4.6)
				self:cylinder("Riser", "rust", at(k, from, d / 2), at(k, to, d / 2), d)
			else
				self:part("Duct", "steel", CFrame.lookAlong(at(k, (from + to) / 2, 2), -normal), Vector3.new(6, from - to, 4))
			end
		end
	end
	for _ = 1, 4 do
		local y = top - r:NextNumber(40, 420)
		local d = r:NextNumber(2, 3.4)
		for k = -width / 2 + 30, width / 2 - 90, 60 do
			if r:NextNumber() < 0.75 then
				self:cylinder("Main", "rust", at(k + 2, y, 2.8 + d / 2), at(k + 58, y, 2.8 + d / 2), d)
			end
		end
	end
end

-- A dead crane lower in the well, at base: its rails on a ledge out of the wall at wallX and on a girder along the
-- frame's columns at frameX, its bridge between them, something still on its hook, a lamp on its trolley.
function Works:lowCrane(z: number, base: number, frameX: number, wallX: number, trolleyX: number, drop: number)
	local V = Vector3.new
	self:block("RailGirder", "rust", V(frameX + 2, base - 3, z - 50), V(frameX + 9, base, z + 50))
	self:block("RailLedge", "concrete", V(wallX - 7, base - 4, z - 50), V(wallX, base, z + 50))
	local drum = self:bridge(z, frameX + 6, wallX - 4, trolleyX, base)
	local hook = V(trolleyX, base - drop, z)
	self:cables(drum, hook + V(0, 3, 0), 1.2)
	self:block("HookBlock", "steel", hook - V(2.5, 3, 1.6), hook + V(2.5, 3, 1.6))
	for _, s in { -1, 1 } do
		self:bar("Sling", "soot", hook - V(0, 3, 0), hook + V(0, -12, s * 14), 0.35, 0.35, false)
	end
	self:block("SlungPlate", "steel", hook + V(-5, -14, -16), hook + V(5, -12, 16))
	self:lamp(V(trolleyX + 2, drum - 1.1, z), 34)
end

-- A transfer bridge across the well from the frame to a wall: two trusses, a deck, a pipe along it.
function Works:transfer(z: number, y: number, frameX: number, wallX: number)
	local V = Vector3.new
	self:block("TransferSeat", "concrete", V(frameX + 2.2, y - 9, z - 6), V(frameX + 4, y + 1, z + 6)) -- on a column
	for _, dz in { -4, 4 } do
		self:truss(V(frameX + 4, y, z + dz), V(wallX, y, z + dz), 7, Vector3.zAxis)
	end
	self:block("TransferDeck", "grating", V(frameX + 4, y - 7.6, z - 4), V(wallX, y - 7, z + 4))
	self:cylinder("Main", "rust", V(frameX + 4, y - 5.5, z + 2), V(wallX, y - 5.5, z + 2), 2.4, false)
	self:lamp(V((frameX + wallX) / 2, y - 1.4, z + 4), 30)
end

-- The fine grain of a pit wall: what the storeys behind it show on the cut face, in bands between the storey lines.
-- Louvres over the dark of a plant floor, strip windows behind their mullions, cladding plates and their seams,
-- fins, conduit runs. Long parts rather than many: a slat or a sill is one part across a bay or the whole wall, cut
-- only where it would cover a room, a doorway or a lit window already there, or come near a way. Nothing of it stands
-- more than a stud and a half off the face. Arguments as pitWall, down to bottom; clear as pitWall's (kept bare
-- from the top down to clearTo).
function Works:skin(face: Vector3, normal: Vector3, width: number, top: number, bottom: number, clear: { { number } }, clearTo: number)
	local r = self.random
	local V = Vector3.new
	local across = normal:Cross(Vector3.yAxis).Unit
	local alongX = math.abs(across.X) > 0.5
	local sign = if alongX then across.X else across.Z
	local faceAlong = if alongX then face.X else face.Z
	-- what the wall shows already, in the wall's own terms (k along it, y up): never covered
	local holes = {}
	for _, p in self.parent:GetDescendants() do
		local n = p.Name
		if p:IsA("BasePart") and (n == "Opening" or n == "CellDark" or n == "CellLit" or n == "LitWindow" or n == "BackWindow") then
			local rel = p.Position - self.origin - face
			if math.abs(rel:Dot(normal)) < 2 then
				local k = rel:Dot(across)
				local hw = p.Size.X / 2 + 1.5
				table.insert(holes, { k - hw, k + hw, p.Position.Y - p.Size.Y / 2 - 2.5, p.Position.Y + p.Size.Y / 2 + 3 })
			end
		end
	end
	for _, range in clear do
		local a, b = (range[1] - faceAlong) * sign, (range[2] - faceAlong) * sign
		table.insert(holes, { math.min(a, b) - 8, math.max(a, b) + 8, clearTo, top + 10 })
	end
	local function free(k0: number, k1: number, y0: number, y1: number): boolean
		for _, h in holes do
			if k1 > h[1] and k0 < h[2] and y1 > h[3] and y0 < h[4] then
				return false
			end
		end
		return true
	end
	local function box(k0: number, k1: number, y0: number, y1: number, depth: number): (CFrame, Vector3)
		local c = V(face.X, (y0 + y1) / 2, face.Z) + across * ((k0 + k1) / 2) + normal * (depth / 2)
		return CFrame.lookAlong(c, -normal), V(k1 - k0, y1 - y0, depth)
	end
	local made = 0
	-- One run of relief on the face from (k0, y0) to (k1, y1), depth off it: tested in short lengths along its long
	-- side, and built as one part for each unbroken stretch that is clear.
	local function run(name: string, look: string, k0: number, k1: number, y0: number, y1: number, depth: number, shadow: boolean?)
		local long = (k1 - k0) >= (y1 - y0)
		local a, b = if long then k0 else y0, if long then k1 else y1
		local steps = math.max(1, math.ceil((b - a) / 6))
		local from = nil
		local function flush(to: number)
			if from and to - from >= 2.5 then
				local cf, size
				if long then
					cf, size = box(from, to, y0, y1, depth)
				else
					cf, size = box(k0, k1, from, to, depth)
				end
				local part = self:part(name, look, cf, size, false)
				part.CastShadow = shadow == true
				made += 1
			end
			from = nil
		end
		for i = 0, steps - 1 do
			local s0, s1 = a + (b - a) * i / steps, a + (b - a) * (i + 1) / steps
			local ok
			if long then
				local cf, size = box(s0, s1, y0, y1, depth)
				ok = free(s0, s1, y0, y1) and not self:blocked(cf, size, 2)
			else
				local cf, size = box(k0, k1, s0, s1, depth)
				ok = free(k0, k1, s0, s1) and not self:blocked(cf, size, 2)
			end
			if ok then
				from = from or s0
			else
				flush(s0)
			end
		end
		flush(b)
	end

	-- the kinds of band
	local kinds = {}
	function kinds.louvre(k0, k1, y0, y1)
		run("LouvreBack", "dark", k0, k1, y0, y1, 0.1)
		local pitch = r:NextNumber(3.6, 5.6)
		local thick = r:NextNumber(0.5, 0.9)
		for y = y1 - pitch * 0.6, y0 + 0.5, -pitch do
			run("Louvre", "concrete", k0, k1, y - thick / 2, y + thick / 2, r:NextNumber(1, 1.3), true)
		end
		if k1 - k0 > 90 and r:NextNumber() < 0.6 then -- frames standing up through it, a bay apart
			for k = k0 + 60, k1 - 10, 60 do
				run("LouvreFrame", "concrete", k - 0.8, k + 0.8, y0, y1, 1.4, true)
			end
		end
	end
	function kinds.windows(k0, k1, y0, y1)
		local tall = r:NextNumber(2.6, 5)
		local pitch = tall + r:NextNumber(3, 6.5)
		for y = y1 - pitch, y0 + 0.5, -pitch do
			run("Glazing", "dark", k0, k1, y, y + tall, 0.12)
			run("Sill", "concrete", k0, k1, y - 0.6, y, r:NextNumber(0.7, 1.1), true)
		end
		local gap = r:NextNumber(7, 11) * (if k1 - k0 > 200 then 1.5 else 1)
		for k = k0 + gap / 2, k1 - 1, gap do
			run("Mullion", "concrete", k - 0.35, k + 0.35, y0, y1, 0.5)
		end
	end
	function kinds.panel(k0, k1, y0, y1)
		local pitch = r:NextNumber(9, 16)
		for y = y1 - pitch, y0 + 1, -pitch do
			run("Seam", "soot", k0, k1, y - 0.2, y + 0.2, 0.12)
		end
		local gap = r:NextNumber(20, 40)
		for k = k0 + gap, k1 - 2, gap do
			run("Seam", "soot", k - 0.2, k + 0.2, y0, y1, 0.12)
		end
		for _ = 1, math.floor((k1 - k0) / 40) do -- plates over the cladding, a little proud
			local w, h = r:NextNumber(8, 26), r:NextNumber(5, math.min(16, y1 - y0 - 2))
			local k = r:NextNumber(k0, k1 - w)
			local y = r:NextNumber(y0, y1 - h)
			run("Plate", "concrete", k, k + w, y, y + h, 0.4, true)
		end
	end
	function kinds.fins(k0, k1, y0, y1)
		local span = math.min(k1 - k0, r:NextNumber(36, 80))
		local s = r:NextNumber(k0, k1 - span)
		run("FinBack", "dark", s, s + span, y0, y1, 0.1)
		local gap = r:NextNumber(3.4, 5)
		for k = s + gap / 2, s + span - 0.5, gap do
			run("Fin", "concrete", k - 0.3, k + 0.3, y0, y1, r:NextNumber(1, 1.5), true)
		end
		run("FinHead", "concrete", s, s + span, y1 - 1, y1, 1.6, true)
		run("FinHead", "concrete", s, s + span, y0, y0 + 1, 1.6, true)
	end
	function kinds.conduit(k0, k1, y0, y1)
		local y = y0 + r:NextNumber(2, math.max(2.5, (y1 - y0) * 0.5))
		for _ = 1, r:NextInteger(3, 7) do
			local d = r:NextNumber(0.5, 1.4)
			if y + d > y1 - 1 then
				break
			end
			run("Conduit", if r:NextNumber() < 0.5 then "rust" else "steel", k0, k1, y, y + d, d, true)
			y += d + r:NextNumber(0.3, 1.2)
		end
		local gap = r:NextNumber(22, 34)
		for k = k0 + gap / 2, k1 - 1, gap do -- the saddles it is clipped to the wall by
			run("ConduitClip", "rust", k - 0.25, k + 0.25, y0 + 1, y + 0.5, 1.5)
		end
	end
	local wide = { "louvre", "louvre", "panel", "conduit", "windows" }
	local narrow = { "louvre", "louvre", "windows", "panel", "fins", "conduit", "plain", "plain" }

	-- the joints of the great panels, top to bottom: a few dark lines the whole height
	for k = -width / 2 + r:NextNumber(20, 60), width / 2 - 10, r:NextNumber(90, 160) do
		run("PanelJoint", "soot", k - 0.3, k + 0.3, bottom, top - 2, 0.15)
	end
	-- bands between the storey lines, a storey or two tall, cut at the ribs into stretches of two to five bays
	local i = 0
	local line = top - 14
	while line - 36 >= bottom do
		local storeys = if r:NextNumber() < 0.45 then 2 else 1
		local y1, y0 = line - 1.5, math.max(bottom, line - 36 * storeys) + 1.5
		if r:NextNumber() < 0.3 then
			kinds[wide[r:NextInteger(1, #wide)]](-width / 2 + 2, width / 2 - 2, y0, y1)
		else
			local k = -width / 2 + 2
			while k < width / 2 - 4 do
				local k1 = math.min(width / 2 - 2, -width / 2 + 30 + 60 * math.floor((k + width / 2) / 60 + r:NextInteger(2, 5)) - 2.2)
				if k1 - k < 20 then
					k1 = width / 2 - 2
				end
				local kind = narrow[r:NextInteger(1, #narrow)]
				if kind ~= "plain" then
					-- not every band fills its storeys: some sit low or high in them
					local a, b = y0, y1
					if y1 - y0 > 40 and r:NextNumber() < 0.5 then
						local h = r:NextNumber(24, y1 - y0)
						if r:NextNumber() < 0.5 then b = a + h else a = b - h end
					end
					kinds[kind](k + 2.4, k1 - 2.4, a, b)
				end
				k = k1 + 2.2
			end
		end
		line -= 36 * storeys
		i += 1
		if i % 3 == 0 then
			task.wait()
		end
	end
	return made
end

-- Lines across the void: cables, strung from a wall to whatever they meet across the pit (the far wall, a column
-- of the frame, a crane), each sagging in two or three lengths; and hanging bundles, cable loops slung under
-- cranes, beams and bridges. Rays find what they meet, so the works must be in the workspace. Each length is kept
-- six studs off any way. walls: as Proof's table ({ face, normal, width, top }).
function Works:wires(walls, count: number, bundles: number): (number, number)
	local r = self.random
	local V = Vector3.new
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { self.parent }
	local function strung(points: { Vector3 }, thick: number): boolean
		for j = 1, #points - 1 do
			local a, b = points[j], points[j + 1]
			if self:blocked(CFrame.lookAt((a + b) / 2, b), V(thick, thick, (b - a).Magnitude), 6) then
				return false
			end
		end
		for j = 1, #points - 1 do
			local part = self:bar("Wire", "soot", points[j], points[j + 1], thick, thick, false)
			part.CastShadow = false
		end
		return true
	end
	local function sag(a: Vector3, b: Vector3, drop: number, n: number): { Vector3 }
		local points = {}
		for j = 0, n do
			local t = j / n
			table.insert(points, a:Lerp(b, t) - Vector3.yAxis * (4 * drop * t * (1 - t)))
		end
		return points
	end
	local made, hung = 0, 0
	local tries = 0
	while made < count and tries < count * 30 do
		tries += 1
		local wall = walls[r:NextInteger(1, #walls)]
		local face, normal, width, top = wall[1], wall[2], wall[3], wall[4]
		local across = normal:Cross(Vector3.yAxis).Unit
		local y = if r:NextNumber() < 0.45 then r:NextNumber(-225, top - 8) else r:NextNumber(-720, -225)
		if normal.Z > 0.5 and y > -40 then
			continue -- not right under the apron's edge, across the first look down
		end
		local a = V(face.X, y, face.Z) + across * r:NextNumber(-width / 2 + 6, width / 2 - 6)
		local dir = (CFrame.fromAxisAngle(Vector3.yAxis, r:NextNumber(-1.25, 1.25))
			* CFrame.fromAxisAngle(across, r:NextNumber(-0.5, 0.45))):VectorToWorldSpace(normal)
		local hit = workspace:Raycast(self.origin + a + normal * 0.3, dir * 700, params)
		if hit then
			local b = hit.Position - self.origin
			local length = (b - a).Magnitude
			if length > 50 then
				local thick = r:NextNumber(0.15, 0.4)
				local points = sag(a, b, length * r:NextNumber(0.015, 0.07), if length > 200 then 3 else 2)
				if strung(points, thick) then
					made += 1
				end
			end
		end
		if tries % 40 == 0 then
			task.wait()
		end
	end
	-- the bundles: loops of cable slung from what is overhead, found by looking up from the void
	tries = 0
	while hung < bundles and tries < bundles * 60 do
		tries += 1
		local at = V(r:NextNumber(-200, 200), r:NextNumber(-500, -60), r:NextNumber(40, 520))
		local hit = workspace:Raycast(self.origin + at, Vector3.yAxis * 300, params)
		if hit and hit.Normal.Y < -0.9 then
			local root = hit.Position - self.origin
			local along = if r:NextNumber() < 0.5 then Vector3.xAxis else Vector3.zAxis
			local deep = r:NextNumber(40, 150)
			local made0 = made
			-- both ends of a loop are on the underside of what it hangs from
			local function under(p: Vector3): Vector3?
				local up = workspace:Raycast(self.origin + p - Vector3.yAxis * 1, Vector3.yAxis * 3, params)
				return up and up.Normal.Y < -0.9 and up.Position - self.origin or nil
			end
			local drift = V(r:NextNumber(-1, 1), 0, r:NextNumber(-1, 1)) * r:NextNumber(0, 0.08)
			for _ = 1, r:NextInteger(5, 12) do
				local p = under(root + along * r:NextNumber(-16, 16))
				local q = p and under(p + along * r:NextNumber(3, 16) * (if r:NextNumber() < 0.5 then -1 else 1))
				if not (p and q) then
					continue
				end
				local low = deep * r:NextNumber(0.3, 1)
				local thick = r:NextNumber(0.2, 0.55)
				local lean = drift * low + V(r:NextNumber(-1.5, 1.5), 0, r:NextNumber(-1.5, 1.5))
				local points
				if r:NextNumber() < 0.45 then
					-- a cut strand, hanging straight but for a kink
					local kink = p:Lerp(p + lean - Vector3.yAxis * low, r:NextNumber(0.4, 0.8)) + V(r:NextNumber(-0.8, 0.8), 0, r:NextNumber(-0.8, 0.8))
					points = { p, kink, p + lean - Vector3.yAxis * low }
				else
					-- a loop: down from p, round the bottom, up to q
					local w = q - p
					points = {
						p,
						p + w * 0.08 + lean * 0.85 - Vector3.yAxis * low * 0.85,
						p + w * 0.5 + lean - Vector3.yAxis * low,
						p + w * 0.92 + lean * 0.85 - Vector3.yAxis * low * 0.85,
						q,
					}
				end
				if strung(points, thick) then
					made += 1
				end
			end
			if made > made0 then
				hung += 1
				task.wait()
			end
		end
	end
	return made, hung
end

return Works
