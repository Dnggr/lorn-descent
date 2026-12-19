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
-- A dead place: concrete, rust, soot, dust, paint gone grey. No colour at all: the grade lets pure red through
-- (Chapters.proof), so everything dead is a true grey, or a cold one where its texture is brown (the rust steel's),
-- and the only colour is the red of what the Lorn still keeps alive (Works.RED) and its worn red paint.
local LOOKS = {
	concrete = { Enum.Material.Concrete, "PanelConcrete", rgb(110, 112, 115) },
	slab = { Enum.Material.Concrete, "FloorSlab", rgb(105, 107, 110) },
	broken = { Enum.Material.Concrete, "BrokenConcrete", rgb(98, 100, 102) },
	wall = { Enum.Material.Concrete, "MegaSlab", rgb(90, 92, 95) },
	-- (steel is plain slate, dark: the rust steel's texture is orange, and would read as a second colour)
	rust = { Enum.Material.Slate, nil, rgb(40, 40, 41) },
	steel = { Enum.Material.Slate, nil, rgb(52, 52, 53) }, -- painted once; the paint is dust now
	-- Each deck by what it is (see VARIANTS): open grating, bearing bars over the dark under them; chequer plate; a
	-- cast slab with its joints; riveted sheet. (tread: the old deck plate's tread, where a walkway's still has it)
	grating = { Enum.Material.Concrete, "BarGrating", rgb(68, 70, 72) },
	chequer = { Enum.Material.Slate, "ChequerPlate", rgb(100, 103, 108) },
	cast = { Enum.Material.Concrete, "CastSlab", rgb(103, 105, 108) },
	sheet = { Enum.Material.Slate, "RivetSheet", rgb(108, 112, 117) },
	tread = { Enum.Material.Concrete, "DeckFine", rgb(92, 94, 97) },
	housewall = { Enum.Material.Concrete, "PanelConcrete", rgb(78, 80, 83) }, -- dark-faced walls (the loading house)
	-- the turbine hall's floor: oiled, trafficked, darker than a slab out in the well (the hall is dark round it)
	hallfloor = { Enum.Material.Concrete, "CastSlab", rgb(56, 57, 59) },
	-- the pale of the deep stage, where the light is turned up to see by: what is pale paint, porcelain or rubbed steel
	-- up the well (lip, worn) would burn to white down here (Build/Proof tones stage 4's to this)
	deeppale = { Enum.Material.Concrete, nil, rgb(74, 75, 77) },
	-- painted pipe, smooth (slate on a big cylinder reads as a log of rock)
	pipe = { Enum.Material.SmoothPlastic, nil, rgb(46, 46, 48) },
	lip = { Enum.Material.Concrete, nil, rgb(150, 150, 150) }, -- pale floor paint: lanes, a column's guard band
	edge = { Enum.Material.Concrete, nil, rgb(52, 52, 52) }, -- a dark painted band
	soot = { Enum.Material.SmoothPlastic, nil, rgb(34, 34, 35) },
	dark = { Enum.Material.SmoothPlastic, nil, rgb(21, 21, 22) },
	worn = { Enum.Material.Slate, nil, rgb(144, 145, 147) }, -- steel rubbed bright by rope
	paint = { Enum.Material.Concrete, nil, rgb(118, 118, 118) }, -- old floor paint, worn to the concrete
	glass = { Enum.Material.SmoothPlastic, nil, rgb(31, 32, 33) },
	wood = { Enum.Material.Wood, nil, rgb(72, 72, 73) },
	-- the red of the works' warnings, worn: hazard paint on a loading edge or a guard, a bay's number, a valve's wheel
	red = { Enum.Material.Concrete, nil, rgb(74, 9, 7) },
	redsteel = { Enum.Material.Slate, nil, rgb(66, 8, 6) },
}
Works.LOOKS = LOOKS
Works.LAMP = rgb(186, 186, 188) -- work lamps, gone to plain white light (as bright as the sodium was)
-- What the Lorn still keeps alive shows red: the feed's lamps and drives, its gauges, its beacons. RED is the glowing
-- face (dark and saturated, so the exposure does not burn it white), RED_LIGHT the light it throws.
Works.RED = rgb(200, 20, 16)
Works.RED_LIGHT = rgb(255, 24, 16)
Works.FLOOR = -2100 -- the pit's floor, far down in the haze, where the columns stand (under the third stage, still haze)
-- The store the freight floors are storeys of: two lines of piers along the pit (xs), a bay apart from z0 to z1,
-- storeys from top down, on a mass that goes on down into the haze from under the last storey.
Works.STORE = { xs = { -174, -56 }, z0 = 24, bay = 48, z1 = 456, top = 44, storey = 54, levels = 5, pier = 7 }
-- The roof over the pit: plate girders across it on these lines, their underside at y 44, plates on them at 66.
Works.ROOF = { zs = { -76, -20, 36, 92, 148, 204, 260, 316, 372, 428, 484, 540, 596 }, under = 44, top = 66 }
Works.WARN = Works.RED -- a warning light still turning over

-- The surfaces only the works wears, made here if the place does not have them yet (Kit.prepareMaterials makes the
-- map's): name -> base, colour map, studs a tile
local VARIANTS = {
	BarGrating = { Enum.Material.Concrete, 81625210211030, 2.6 }, -- (the corrugated siding's ribs, fine: bars over the dark)
	ChequerPlate = { Enum.Material.Slate, 107041962608631, 7 }, -- (plates in a frame of welded strips)
	CastSlab = { Enum.Material.Concrete, 135382098983169, 22 }, -- (the panel concrete: bays and their joints)
	RivetSheet = { Enum.Material.Slate, 112078231492373, 14 },
}
function Works.prepare()
	local MaterialService = game:GetService("MaterialService")
	for name, v in VARIANTS do
		local variant = MaterialService:FindFirstChild(name) or Instance.new("MaterialVariant")
		variant.Name = name
		variant.BaseMaterial = v[1]
		variant.ColorMap = "rbxassetid://" .. v[2]
		variant.StudsPerTile = v[3]
		variant.Parent = MaterialService
	end
end

function Works.new(parent: Instance, origin: Vector3, seed: number)
	Works.prepare()
	-- grain: a second seeded stream for the fine work (the store's relief and broken ends, the feed), so adding it
	-- does not move what random already placed
	return setmetatable({ parent = parent, origin = origin, random = Random.new(seed), grain = Random.new(seed * 131 + 17), parts = 0,
		dressing = false, extras = {} }, Works)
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
		-- nor anything, solid or not, between a place to take off from and the place it leads to (Proof's sight)
		if self.sight and self.sight(cf, size) then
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
		-- a crane's hook block: the rope-worn block between two cheek plates, the sheaves showing over it, the
		-- crosshead, swivel and hook under it; the block takes the hook
		main = self:part(name, "worn", CFrame.new(at), Vector3.new(3.4, 6, 3.4))
		self:sheaves(at, false)
	elseif kind == "shackle" then
		main = self:part(name, "worn", CFrame.new(at), Vector3.new(2.6, 2.6, 1))
		self:part("ShacklePin", "soot", CFrame.new(at + Vector3.new(0, 1.5, 0)), Vector3.new(3.2, 0.5, 0.5), false)
	elseif kind == "davit" then
		main = self:part(name, "worn", CFrame.new(at), Vector3.new(2.4, 2.4, 2.4))
		self:bar("DavitCable", "soot", at - Vector3.new(0, 1.2, 0), at - Vector3.new(0, 9, 0), 0.25, 0.25, false)
	else -- an eye-bolt: a ring (a worn disc with the dark of its hole through it) on a shank down from a plate
		main = self:part(name, "worn", CFrame.new(at) * CFrame.Angles(0, math.rad(90), 0), Vector3.new(0.8, 2.4, 2.4))
		main.Shape = Enum.PartType.Cylinder
		local hole = self:part("EyeHole", "dark", CFrame.new(at) * CFrame.Angles(0, math.rad(90), 0), Vector3.new(0.86, 1.2, 1.2), false)
		hole.Shape = Enum.PartType.Cylinder
		hole.CastShadow = false
		self:part("EyePlate", "rust", CFrame.new(at + Vector3.new(0, 1.4, 0)), Vector3.new(3, 0.6, 3), false)
	end
	main:SetAttribute("Hook", true)
	main.Name = "Hold" .. name
	return main
end

-- What a hook block is made of round its block (at, the block's middle; the block itself is the caller's): two cheek
-- plates with the sheaves showing over them, the crosshead under, the swivel and the hook. block: build the block too
-- (a hook block that is not a hold).
function Works:sheaves(at: Vector3, block: boolean)
	local V = Vector3.new
	if block then
		self:part("HookBlock", "steel", CFrame.new(at), V(3.4, 6, 3.4))
	end
	for _, s in { -1, 1 } do
		self:part("Cheek", "redsteel", CFrame.new(at + V(s * 1.95, 0.4, 0)), V(0.5, 6.4, 4.2), false) -- its old red
		self:part("CheekBoss", "soot", CFrame.new(at + V(s * 2.3, 0.6, 0)) , V(0.3, 1.4, 1.4), false)
	end
	local sheave = self:part("Sheave", "soot", CFrame.new(at + V(0, 2.9, 0)), V(4.4, 3.6, 3.6), false)
	sheave.Shape = Enum.PartType.Cylinder
	self:part("Crosshead", "rust", CFrame.new(at - V(0, 3.6, 0)), V(4.8, 1.2, 2.6), false)
	local swivel = self:part("Swivel", "steel", CFrame.new(at - V(0, 4.7, 0)) * CFrame.Angles(0, 0, math.rad(90)), V(1, 1.6, 1.6), false)
	swivel.Shape = Enum.PartType.Cylinder
	local bend = at - V(0, 8, 0)
	self:bar("HookShank", "rust", at - V(0, 5.2, 0), bend + V(0, 0.4, 0), 0.9, 0.9, false)
	self:bar("Hook", "rust", bend + V(0, 0.4, -0.2), bend + V(0, -0.5, 1.4), 1, 1, false)
	self:bar("HookTip", "rust", bend + V(0, -0.5, 1.4), bend + V(0, 1.1, 2.2), 0.8, 0.8, false)
end

-- A caged work lamp: a shade over a small bulb, and its light, on an arm back to what it is fixed to (mount). A few
-- working lamps draw the eye down each way. lit = false: the fitting only, its bulb still glowing, no light cast.
function Works:lamp(at: Vector3, range: number?, color: Color3?, mount: Vector3?, lit: boolean?)
	local shade = self:part("LampCage", "soot", CFrame.new(at + Vector3.new(0, 0.35, 0)) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.9, 1.7, 1.7), false)
	shade.Shape = Enum.PartType.Cylinder
	shade.CastShadow = false
	if mount then
		self:bar("LampArm", "rust", at + Vector3.new(0, 0.35, 0), mount, 0.3, 0.3, false).CastShadow = false
	end
	local bulb = self:part("LampBulb", "soot", CFrame.new(at - Vector3.new(0, 0.35, 0)), Vector3.new(0.8, 0.8, 0.8), false)
	bulb.Shape = Enum.PartType.Ball
	bulb.Material = Enum.Material.Neon
	bulb.CastShadow = false
	local red = color == Works.RED
	bulb.Color = if red then Works.RED else (color or Works.LAMP):Lerp(Color3.new(0, 0, 0), 0.3)
	if lit == false then
		return bulb
	end
	local light = Instance.new("PointLight")
	light.Range = math.max(range or 40, 40) -- 40 and over: the nearest show as cones in the haze (LightClient)
	light.Brightness = 2.3
	light.Color = if red then Works.RED_LIGHT else color or Works.LAMP
	light.Shadows = false
	light.Parent = bulb
	return bulb
end

-- A red face of something live (a gauge, a pilot lamp, a lit pane): neon, no light of its own
function Works:red(part: Part?): Part?
	if part then
		part.Material = Enum.Material.Neon
		part.MaterialVariant = ""
		part.Color = Works.RED
		part.CastShadow = false
	end
	return part
end

-- A warning beacon: a small red lens in a dark cage on what carries it, turning over (LightClient blinks a part with
-- the attribute Blink, with or without a light in it). at: 0.7 over what it sits on.
function Works:beacon(at: Vector3, every: number): Part
	local cage = self:part("BeaconCage", "soot", CFrame.new(at - Vector3.new(0, 0.55, 0)), Vector3.new(1.3, 0.3, 1.3), false)
	cage.CastShadow = false
	local lens = self:part("Beacon", "glass", CFrame.new(at), Vector3.new(0.9, 0.9, 0.9), false)
	lens.Shape = Enum.PartType.Ball
	self:red(lens)
	lens:SetAttribute("Blink", every)
	return lens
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
	-- storey bands every 36, a rib every 60: the megastructure in section (none past where the haze has the wall)
	for y = top - 14, math.max(bottom + 60, -1500), -36 do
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
	-- (none under -640: down there the haze has them), each with what a doorway or a window has round it: a door its
	-- head and a stub of the landing it opened onto, a window its sill
	for y = top - 28, -560, -36 do
		for k = -width / 2 + 45, width / 2 - 45, 60 do
			if self.random:NextNumber() < 0.28 then
				local x = Vector3.new(face.X, 0, face.Z) + across * (k + self.random:NextNumber(-10, 10))
				if bare(x, 8) and y > -80 then
					continue
				end
				local tall = if self.random:NextNumber() < 0.5 then 8 else 5
				local w = if tall == 8 then 4.5 else 10
				local at = Vector3.new(x.X, y, x.Z)
				self:part("Opening", "dark", CFrame.lookAlong(at + Vector3.yAxis * (tall / 2) + normal * 0.05, -normal), Vector3.new(w, tall, 0.2), false)
				if y < -420 then
					-- (too deep for the frame to tell)
				elseif tall == 8 then
					self:part("DoorHead", "concrete", CFrame.lookAlong(at + Vector3.yAxis * (tall + 0.6) + normal * 0.4, -normal), Vector3.new(w + 2, 1.2, 0.8), false)
					self:part("DoorStub", "slab", CFrame.lookAlong(at - Vector3.yAxis * 0.5 + normal * 1.6, -normal), Vector3.new(w + 3, 1, 3.2), false)
				else
					self:part("Sill", "concrete", CFrame.lookAlong(at - Vector3.yAxis * 0.35 + normal * 0.45, -normal), Vector3.new(w + 1.2, 0.7, 0.9), false)
				end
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
		-- (out from the wall to the gallery's far edge, whichever wall it is on)
		local far = if math.abs(wallX - (c.X - half.X)) > math.abs(wallX - (c.X + half.X)) then c.X - half.X else c.X + half.X
		for z = c.Z - half.Z + 2, c.Z + half.Z - 1, 10 do
			self:block("GalleryBeam", "rust", Vector3.new(wallX, top - 3, z - 0.5), Vector3.new(far, top - 1, z + 0.5))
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
function Works:stair(name: string, stand, wallZ: number?, wallX: number?)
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
		if wallX then -- (a stair down a side wall: its brackets go into that wall)
			self:block("StairBracket", "rust", Vector3.new(at.X, at.Y - 1, at.Z - 0.5), Vector3.new(wallX, at.Y + 0.5, at.Z + 0.5))
		else
			self:block("StairBracket", "rust", Vector3.new(at.X - 0.5, at.Y - 1, at.Z), Vector3.new(at.X + 0.5, at.Y + 0.5, wallZ :: number))
		end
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
	-- beams under the slab along X, every 18, out to the store's two pier lines (the slab is a storey of it)
	local store = Works.STORE
	local xa, xb = store.xs[1], store.xs[2]
	local bx0, bx1 = math.min(c.X - half.X + 1, xa), math.max(c.X + half.X - 1, xb)
	for z = c.Z - half.Z + 3, c.Z + half.Z - 2, 18 do
		self:block("FloorBeam", "rust", Vector3.new(bx0, top - thick - 3, z - 0.6), Vector3.new(bx1, top - thick, z + 0.6))
	end
	if columns then
		-- the beams bear on two deep girders along the pier lines, pier to pier; past the store's end (over the
		-- quay) a pair of piers stands on the quay and the slab runs out over them
		local z0, z1 = c.Z - half.Z, c.Z + half.Z
		local zl = if z0 < store.z0 then (wallZ or 0) else store.z0 + store.bay * math.floor((z0 - store.z0) / store.bay)
		local zh = store.z0 + store.bay * math.ceil((z1 - store.z0) / store.bay)
		if zh > store.z1 + store.bay then
			zh = z1
		end
		for _, x in store.xs do
			self:block("FloorGirder", "steel", Vector3.new(x - 2, top - thick - 9, zl), Vector3.new(x + 2, top - thick - 3, zh))
			self:block("GirderFlange", "steel", Vector3.new(x - 3, top - thick - 10, zl), Vector3.new(x + 3, top - thick - 9, zh))
			if zl > store.z1 then
				local h = store.pier / 2
				self:block("Pier", "concrete", Vector3.new(x - h, -220, zl - h), Vector3.new(x + h, top - thick - 10, zl + h))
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
	-- its travel beacon, on the far carriage, still turning over
	self:beacon(Vector3.new(x1, top + 1.7, z), 0.9 + (z % 7) * 0.07)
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
	local V = Vector3.new
	local floor = self:stand(name, "rust", stand)
	local c, half = stand.cf.Position, stand.size / 2
	local top = c.Y + half.Y
	local z0, z1 = c.Z - half.Z, c.Z + half.Z
	self:block("LoadWeb", "steel", V(c.X - 0.6, top - 8, z0), V(c.X + 0.6, top - stand.size.Y, z1))
	self:block("LoadFlange", "steel", V(c.X - half.X, top - 9, z0), V(c.X + half.X, top - 8, z1))
	-- what says girder from on top: the flange's rolled edges a shade darker, the web's stiffeners showing past
	-- them, splice plates bolted across it, and its weight stencilled on it at the end you come down on
	for _, s in { -1, 1 } do
		self:block("FlangeEdge", "soot", V(c.X + s * (half.X - 0.33) - 0.35, top - stand.size.Y - 0.02, z0 - 0.02), V(c.X + s * (half.X - 0.33) + 0.35, top + 0.04, z1 + 0.02), false).CastShadow = false
		for z = z0 + 6, z1 - 4, 14 do
			self:block("WebStiffener", "steel", V(c.X + s * 0.6, top - 8, z - 0.3), V(c.X + s * (half.X - 0.6), top - stand.size.Y, z + 0.3), false).CastShadow = false
		end
	end
	for _, t in { 0.36, 0.7 } do
		local z = z0 + (z1 - z0) * t
		self:block("SplicePlate", "steel", V(c.X - half.X + 0.6, top, z - 1.8), V(c.X + half.X - 0.6, top + 0.16, z + 1.8), false).CastShadow = false
	end
	local block = V(c.X, hookY, c.Z)
	self:sheaves(block, true)
	self:cables(drumY, block + V(0, 3, 0), 1.2)
	-- the slings: from a pair of lugs either side of the middle, up to the hook, a shackle at each lug
	for _, s in { -1, 1 } do
		local lug = V(c.X, top, c.Z + s * 8)
		self:block("Lug", "rust", lug - V(0.4, 0, 1.4), lug + V(0.4, 2.4, 1.4), false)
		local eye = self:part("LugHole", "dark", CFrame.new(lug + V(0, 1.4, 0)) * CFrame.Angles(0, 0, 0), V(0.9, 0.9, 0.9), false)
		eye.Shape = Enum.PartType.Ball
		self:part("SlingShackle", "worn", CFrame.new(lug + V(0, 2.6, 0)), V(1.4, 1.2, 0.5), false)
		self:bar("Sling", "soot", lug + V(0, 3, 0), block - V(0, 8.4, 0), 0.4, 0.4, false)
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
	self:stock("plate", Vector3.new(c.X - 1, bottom, c.Z - 3), 0)
	local block = Vector3.new(c.X, hookY, c.Z + 6)
	self:sheaves(block, true)
	self:cables(drumY, block + Vector3.new(0, 3, 0), 1.2)
	for _, s in { -1, 1 } do
		self:bar("Sling", "soot", Vector3.new(c.X + s * (half.X - 1), top, c.Z + 6), block - Vector3.new(0, 8.4, 0), 0.35, 0.35, false)
	end
	return roof
end

-- An office floor in the right wall, its front sheared off: the floor (the stand), cross walls with doorways,
-- dead windows in the back, desks, a ceiling over part of it ({ z0, z1 }), the torn front edge.
function Works:office(name: string, stand, wallX: number, ceiling: { number }?, avoid: { number }?)
	local V = Vector3.new
	local floor = self:stand(name, "slab", stand)
	local c, half = stand.cf.Position, stand.size / 2
	local top = c.Y + half.Y
	local x0, x1 = c.X - half.X, c.X + half.X
	local z0, z1 = c.Z - half.Z, c.Z + half.Z
	self:torn(V(x0, top, z0), V(x0, top, z1), -Vector3.xAxis, stand.size.Y)
	self:block("OfficeCorbel", "concrete", V(x0 + 6, top - stand.size.Y - 4, z0 + 1), V(wallX, top - stand.size.Y, z1 - 1))
	local storey = 12
	-- cross walls every 24 with a framed doorway in the middle, part of each wall gone at the sheared front: a
	-- wall's thickness, a dark dado along its foot both sides. None where the way comes down or goes off (avoid: the
	-- z of those places), and where one stands between a place to go from and the next, it is torn down to its dado.
	for z = z0 + 24, z1 - 6, 24 do
		local near = false
		for _, a in avoid or {} do
			if math.abs(z - a) < 12 then
				near = true
			end
		end
		if near then
			continue
		end
		local door = (x0 + x1) / 2
		local front = x0 + 6 + self.random:NextNumber(0, 5)
		for _, span in { { front, door - 5 }, { door + 5, wallX } } do
			local a, b = V(span[1], top, z - 0.7), V(span[2], top + storey, z + 0.7)
			local cf, size = CFrame.new((a + b) / 2), b - a
			local high = top + storey
			if self.sight and self.sight(cf, size) then
				high = top + 3.2
			end
			self:block("CrossWall", "concrete", a, V(span[2], high, z + 0.7))
			self:block("Dado", "soot", V(span[1], top, z - 0.75), V(span[2], math.min(high, top + 3.2), z + 0.75), false).CastShadow = false
			if high < top + storey then
				-- the broken top of what is left of it
				self:block("BrokenEnd", "broken", V(span[1] + 1, high, z - 0.5), V(span[1] + (span[2] - span[1]) * 0.4, high + 0.8, z + 0.5), false)
			end
		end
		if not (self.sight and self.sight(CFrame.new(door, top + 10, z), V(10, 4, 1.4))) then
			self:block("Lintel", "concrete", V(door - 5, top + 8, z - 0.7), V(door + 5, top + storey, z + 0.7))
			for _, s in { -1, 1 } do -- the door's frame
				self:block("DoorFrame", "steel", V(door + s * 4.75 - 0.25, top, z - 0.8), V(door + s * 4.75 + 0.25, top + 8, z + 0.8), false).CastShadow = false
			end
		end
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

-- The stretches of a box that are clear: make(a, b) gives the box (cf, size) from a to b along one axis; tested in
-- steps, it returns the runs at least min long that stay out of the ways (and, if the works has a sight, out of the
-- first look down from the edge).
function Works:runs(make, a: number, b: number, step: number, min: number, margin: number?): { { number } }
	local function clear(s0: number, s1: number): boolean
		local cf, size = make(s0, s1)
		return not self:blocked(cf, size, margin or 4) and not (self.sight and self.sight(cf, size))
	end
	if clear(a, b) then
		return { { a, b } }
	end
	local out, from = {}, nil
	local n = math.max(1, math.ceil((b - a) / step))
	for i = 0, n - 1 do
		local s0, s1 = a + (b - a) * i / n, a + (b - a) * (i + 1) / n
		if clear(s0, s1) then
			from = from or s0
		else
			if from and s0 - from >= min then
				table.insert(out, { from, s0 })
			end
			from = nil
		end
	end
	if from and b - from >= min then
		table.insert(out, { from, b })
	end
	return out
end

-- The store the freight floors are storeys of (Works.STORE), gutted and cut open by the pit: thick piers, a beam
-- across at every pier line and floor plates on them at every storey, and on its three open faces a storey band at
-- each floor and wall between: whole, torn down to a stub, or gone. Where a way goes through, or the first look
-- down from the edge, it is cut back to what is clear. Under the last storey it is the mass (built by Proof).
function Works:store()
	local S = Works.STORE
	local r = self.random
	local V = Vector3.new
	local xa, xb = S.xs[1], S.xs[2]
	local h = S.pier / 2
	local outW, outE = xa - h, xb + h
	local zs = {}
	for z = S.z0, S.z1, S.bay do
		table.insert(zs, z)
	end
	local zEnd = S.z1 + h
	local function line(k: number): number
		return S.top - k * S.storey
	end
	local lamps = 0
	local g = self.grain
	-- dressing that blocks nothing, if it keeps out of the ways
	local function put(name: string, look: string, cf: CFrame, size: Vector3, shadow: boolean?): Part?
		if self:blocked(cf, size, 2) then
			return nil
		end
		local part = self:part(name, look, cf, size, false)
		part.CastShadow = shadow == true
		return part
	end
	-- Where a way cut a pier or a beam, its end is broken, not sawn: lumps of concrete hanging on, rebar out of it.
	-- at: the end's centre; dir: out of the end (an axis); u, v: across it, wu and wv its width that way.
	local function stump(at: Vector3, dir: Vector3, u: Vector3, v: Vector3, wu: number, wv: number)
		local abs = function(a: Vector3) return V(math.abs(a.X), math.abs(a.Y), math.abs(a.Z)) end
		for _ = 1, g:NextInteger(2, 3) do
			local reach = g:NextNumber(0.8, 2.6)
			local su, sv = wu * g:NextNumber(0.3, 0.6), wv * g:NextNumber(0.3, 0.6)
			local c = at + u * g:NextNumber(-0.5, 0.5) * (wu - su) + v * g:NextNumber(-0.5, 0.5) * (wv - sv) + dir * (reach / 2 - 0.4)
			put("BrokenEnd", "broken", CFrame.new(c) * CFrame.Angles(g:NextNumber(-0.2, 0.2), g:NextNumber(-0.2, 0.2), g:NextNumber(-0.2, 0.2)),
				abs(u) * su + abs(v) * sv + abs(dir) * reach, true)
		end
		for _ = 1, g:NextInteger(2, 4) do
			local root = at + u * g:NextNumber(-0.4, 0.4) * wu + v * g:NextNumber(-0.4, 0.4) * wv - dir * 0.6
			local length = g:NextNumber(2.5, 7)
			local tip = root + dir * length + (u * g:NextNumber(-1, 1) + v * g:NextNumber(-1, 1)) * length * 0.35
			local cf, size = CFrame.lookAt((root + tip) / 2, tip), V(0.24, 0.24, (tip - root).Magnitude)
			put("Rebar", "rust", cf, size)
		end
	end
	-- a ragged edge where a way cut a floor plate: broken lumps along it, rebar out of it
	local function ragged(a: Vector3, b: Vector3, out: Vector3, thick: number)
		local length = (b - a).Magnitude
		local along = (b - a).Unit
		local n = math.max(2, math.floor(length / 8))
		for i = 0, n - 1 do
			local at = a + along * ((i + 0.5) / n * length) - Vector3.yAxis * thick / 2
			stump(at, out, along, Vector3.yAxis, length / n * 0.9, thick)
		end
	end
	-- The grain of a wall of the store's faces, as fine as the pit walls': louvres over a plant floor, seamed
	-- cladding with plates proud of it, or fins. along, at, out as face's; from s0 to s1 and y0 to y1 on it.
	local function relief(along: string, at: number, out: number, s0: number, s1: number, y0: number, y1: number)
		local function box(a: number, b: number, lo: number, hi: number, depth: number): (CFrame, Vector3)
			local off = at + out * (3 + depth / 2)
			if along == "z" then
				return CFrame.new(off, (lo + hi) / 2, (a + b) / 2), V(depth, hi - lo, b - a)
			end
			return CFrame.new((a + b) / 2, (lo + hi) / 2, off), V(b - a, hi - lo, depth)
		end
		local function on(name: string, look: string, a: number, b: number, lo: number, hi: number, depth: number, shadow: boolean?)
			if b - a > 0.2 and hi - lo > 0.2 then
				local cf, size = box(a, b, lo, hi, depth)
				put(name, look, cf, size, shadow)
			end
		end
		local a, b = s0 + 1.5, s1 - 1.5
		local roll = g:NextNumber()
		if roll < 0.38 then
			-- a louvred band over a plant floor, framed
			local hi = y1 - g:NextNumber(1, 5)
			local lo = math.max(y0 + 1, hi - g:NextNumber(9, 22))
			on("LouvreBack", "dark", a, b, lo, hi, 0.1)
			local pitch = g:NextNumber(1.9, 2.8)
			for y = hi - pitch * 0.6, lo + 0.4, -pitch do
				on("Louvre", "concrete", a, b, y - 0.28, y + 0.28, 1.1, true)
			end
			on("LouvreFrame", "concrete", a - 0.6, b + 0.6, hi, hi + 0.9, 1.5, true)
			on("LouvreFrame", "concrete", a - 0.6, b + 0.6, lo - 0.9, lo, 1.5, true)
			if b - a > 26 then
				local m = (a + b) / 2
				on("LouvreFrame", "concrete", m - 0.6, m + 0.6, lo, hi, 1.4, true)
			end
		elseif roll < 0.72 then
			-- cladding in panels: the seams, and a few plates bolted over it
			local pitch = g:NextNumber(7, 12)
			for y = y1 - pitch, y0 + 1, -pitch do
				on("Seam", "soot", a, b, y - 0.2, y + 0.2, 0.12)
			end
			local gap = g:NextNumber(9, 15)
			for s = a + gap, b - 2, gap do
				on("Seam", "soot", s - 0.2, s + 0.2, y0 + 0.5, y1 - 0.5, 0.12)
			end
			for _ = 1, g:NextInteger(1, 3) do
				local w, h = g:NextNumber(5, math.min(16, b - a - 1)), g:NextNumber(4, math.min(12, y1 - y0 - 2))
				local s = g:NextNumber(a, b - w)
				local y = g:NextNumber(y0 + 1, y1 - h)
				on("Plate", "concrete", s, s + w, y, y + h, 0.45, true)
			end
		else
			-- fins standing off a dark recess, with a head and a sill
			local hi = y1 - g:NextNumber(1, 4)
			local lo = math.max(y0 + 1, hi - g:NextNumber(12, 26))
			on("FinBack", "dark", a, b, lo, hi, 0.1)
			local gap = g:NextNumber(2.6, 3.8)
			for s = a + gap / 2, b - 0.3, gap do
				on("Fin", "concrete", s - 0.3, s + 0.3, lo, hi, 1.3, true)
			end
			on("FinHead", "concrete", a - 0.4, b + 0.4, hi, hi + 1, 1.7, true)
			on("FinHead", "concrete", a - 0.4, b + 0.4, lo - 1, lo, 1.7, true)
		end
	end
	-- the bays along the store: between pier lines, the first from the pit wall
	local bays = {}
	for i = 1, #zs do
		table.insert(bays, { if i == 1 then 0 else zs[i - 1] + h, zs[i] - h })
	end
	-- one face's wall in one bay and storey: along is "z" (a long face at x = at, out = side) or "x" (the end face)
	local function face(name: string, along: string, at: number, out: number, a: number, b: number, yb: number, yt: number, full: number, torn: number, fine: boolean?)
		local function box(s0: number, s1: number, y0: number, y1: number): (CFrame, Vector3)
			if along == "z" then
				return CFrame.new(at + out * 1.5, (y0 + y1) / 2, (s0 + s1) / 2), V(3, y1 - y0, s1 - s0)
			end
			return CFrame.new((s0 + s1) / 2, (y0 + y1) / 2, at + out * 1.5), V(s1 - s0, y1 - y0, 3)
		end
		-- dressing on the face's outside, depth off it
		local function skin(s0: number, s1: number, y0: number, y1: number, depth: number): (CFrame, Vector3)
			local off = at + out * (3 + depth / 2)
			if along == "z" then
				return CFrame.new(off, (y0 + y1) / 2, (s0 + s1) / 2), V(depth, y1 - y0, s1 - s0)
			end
			return CFrame.new((s0 + s1) / 2, (y0 + y1) / 2, off), V(s1 - s0, y1 - y0, depth)
		end
		-- the band at the floor line, with a drip ledge over it and a shadow line under it on the faces seen
		for _, run in self:runs(function(s0, s1) return box(s0, s1, yt - 4, yt + 3) end, a, b, 4, 6) do
			self:part("StoreBand", "concrete", box(run[1], run[2], yt - 4, yt + 3))
			if fine then
				put("BandLedge", "concrete", skin(run[1], run[2], yt + 2.1, yt + 3, 1.3))
				put("BandSeam", "soot", skin(run[1], run[2], yt - 1.2, yt - 0.8, 0.12))
			end
		end
		local roll = r:NextNumber()
		local lo, hi = yb + 3, yt - 4
		if roll < full then
			for _, run in self:runs(function(y0, y1) return box(a, b, y0, y1) end, lo, hi, 3, 6) do
				local cf, size = box(a, b, run[1], run[2])
				self:part(name, "wall", cf, size)
				-- on the faces seen, a wall is windowed or has the pit walls' grain
				local windowed = not fine or size.Y <= 14 or g:NextNumber() < 0.4
				if fine and not windowed then
					relief(along, at, out, a, b, run[1], run[2])
				end
				-- strip windows into the dark of the storey, in rows, a sill under each and mullions across them
				if size.Y > 14 then
					for y = run[2] - 8, run[1] + 4, -r:NextNumber(9, 14) do
						if r:NextNumber() < 0.7 then
							local w = (b - a) * r:NextNumber(0.4, 0.85)
							local s = r:NextNumber(a + 2, b - 2 - w)
							local tall = r:NextNumber(2.5, 4.5)
							if windowed then
								local ocf, osize = box(s, s + w, y, y + tall)
								self:part("Opening", "dark", ocf + V(if along == "z" then out * 1.55 else 0, 0, if along == "x" then out * 1.55 else 0), osize * V(if along == "z" then 0.05 else 1, 1, if along == "x" then 0.05 else 1), false)
								if fine then
									local scf, ssize = skin(s - 0.5, s + w + 0.5, y - 0.7, y, 0.9)
									put("Sill", "concrete", scf, ssize, true)
									local gap = g:NextNumber(4.5, 9)
									for m = s + gap * g:NextNumber(0.4, 1), s + w - 1, gap do
										if g:NextNumber() < 0.8 then -- (some gone)
											put("Mullion", "concrete", skin(m - 0.3, m + 0.3, y, y + tall, 0.45))
										end
									end
								end
							end
						end
					end
				end
			end
		elseif roll < full + torn then
			-- torn down: what stands of it in two or three lengths of different heights
			local n = r:NextInteger(2, 3)
			for j = 0, n - 1 do
				local s0, s1 = a + (b - a) * j / n, a + (b - a) * (j + 1) / n
				local top = lo + (hi - lo) * r:NextNumber(0.15, 0.7)
				for _, run in self:runs(function(y0, y1) return box(s0, s1, y0, y1) end, lo, top, 3, 4) do
					self:part(name, "wall", box(s0, s1, run[1], run[2]))
				end
			end
		end
	end
	for k = 0, S.levels - 1 do
		local yt, yb = line(k), line(k + 1)
		-- the piers, cut back where a way goes through; a bulkhead lamp still on, here and there
		for _, z in zs do
			for i, x in S.xs do
				local runs = self:runs(function(y0, y1) return CFrame.new(x, (y0 + y1) / 2, z), V(S.pier, y1 - y0, S.pier) end, yb, yt, 2, 8)
				for _, run in runs do
					self:part("Pier", "concrete", CFrame.new(x, (run[1] + run[2]) / 2, z), V(S.pier, run[2] - run[1], S.pier))
					-- cut by a way: the end broken off
					if run[1] > yb + 1 then
						stump(V(x, run[1], z), -Vector3.yAxis, Vector3.xAxis, Vector3.zAxis, S.pier, S.pier)
					end
					if run[2] < yt - 1 then
						stump(V(x, run[2], z), Vector3.yAxis, Vector3.xAxis, Vector3.zAxis, S.pier, S.pier)
					end
				end
				local run = runs[#runs]
				if run and k >= 1 and lamps < 12 and r:NextNumber() < 0.14 and run[2] - run[1] > 20 then
					local side = if i == 1 then -1 else 1
					local y = run[2] - 10
					local at = V(x + side * (h + 0.75), y, z)
					if not self:blocked(CFrame.new(at), V(2, 2, 2), 3) then
						self:lamp(at, 34, nil, V(x + side * h, y, z))
						lamps += 1
					end
				end
			end
		end
		-- a beam across at every pier line, and the floor plates on them: some bays gutted below the top
		for _, z in zs do
			for _, run in self:runs(function(x0, x1) return CFrame.new((x0 + x1) / 2, yt - 5.5, z), V(x1 - x0, 5, 3) end, xa, xb, 6, 8) do
				self:part("StoreBeam", "concrete", CFrame.new((run[1] + run[2]) / 2, yt - 5.5, z), V(run[2] - run[1], 5, 3))
				if run[1] > xa + 1 then
					stump(V(run[1], yt - 5.5, z), -Vector3.xAxis, Vector3.yAxis, Vector3.zAxis, 5, 3)
				end
				if run[2] < xb - 1 then
					stump(V(run[2], yt - 5.5, z), Vector3.xAxis, Vector3.yAxis, Vector3.zAxis, 5, 3)
				end
			end
		end
		for _, bay in bays do
			local z0, z1 = bay[1] - (if bay[1] == 0 then 0 else h), bay[2] + h
			for half = 0, 1 do
				local a, b = z0 + (z1 - z0) * half / 2, z0 + (z1 - z0) * (half + 1) / 2
				if k > 0 and r:NextNumber() < 0.22 then
					continue
				end
				local function plate(x0, x1)
					return CFrame.new((x0 + x1) / 2, yt - 1.5, (a + b) / 2), V(x1 - x0, 3, b - a)
				end
				for _, run in self:runs(plate, outW, outE, 6, 10) do
					self:part("StorePlate", "slab", plate(run[1], run[2]))
					if run[1] > outW + 1 then
						ragged(V(run[1], yt, a), V(run[1], yt, b), -Vector3.xAxis, 3)
					end
					if run[2] < outE - 1 then
						ragged(V(run[2], yt, a), V(run[2], yt, b), Vector3.xAxis, 3)
					end
				end
			end
		end
		-- shear walls across the store at a few pier lines, floor to beam, a doorway torn through some
		for _, z in { zs[2], zs[5], zs[8] } do
			local function wall(y0, y1)
				return CFrame.new((xa + xb) / 2, (y0 + y1) / 2, z), V(xb - xa - S.pier, y1 - y0, 3)
			end
			for _, run in self:runs(wall, yb, yt - 8, 3, 8) do
				self:part("ShearWall", "wall", wall(run[1], run[2]))
				if run[2] - run[1] > 16 and r:NextNumber() < 0.6 then
					local x = r:NextNumber(xa + 20, xb - 20)
					for _, s in { -1, 1 } do
						self:part("Opening", "dark", CFrame.new(x, run[1] + 6, z + s * 1.55), V(r:NextNumber(6, 12), 12, 0.1), false)
					end
				end
			end
		end
		-- the faces: the pit side mostly open, the side to the racks mostly walled, the end to the quay between
		for _, bay in bays do
			face("StoreWall", "z", outE, 1, bay[1], bay[2], yb, yt, if k >= 2 then 0.45 else 0.3, 0.3, true)
			face("StoreWall", "z", outW, -1, bay[1], bay[2], yb, yt, 0.6, 0.25)
		end
		face("StoreWall", "x", zEnd, 1, outW, outE, yb, yt, 0.5, 0.3, true)
		task.wait()
	end
	-- the mass under it: its faces banded at the storey lines it goes on down through
	for y = line(S.levels) - S.storey, line(S.levels) - S.storey, -S.storey do
		self:block("StoreyBand", "concrete", V(outE + 3, y - 1.2, 0), V(outE + 4.2, y + 1.2, zEnd + 3), false)
		self:block("StoreyBand", "concrete", V(outW - 4.2, y - 1.2, 0), V(outW - 3, y + 1.2, zEnd + 3), false)
		self:block("StoreyBand", "concrete", V(outW - 3, y - 1.2, zEnd + 3), V(outE + 3, y + 1.2, zEnd + 4.2), false)
	end
end

-- The roof over the pit (Works.ROOF): deep plate girders wall to wall on columns that stand on the rims, plates on
-- them with long slots left open down the pit's length for the daylight, purlins under the plates, the walls that
-- close it at both ends and both sides, a clerestory gap under the girders. The girder over the apron is the deepest:
-- the lip the player stands under. slots: x ranges ({ from, to }) left open; holes: { x0, x1, z0, z1 } fallen in.
function Works:roof(slots: { { number } }, holes: { { number } })
	local R = Works.ROOF
	local V = Vector3.new
	local r = self.random
	local x0, x1 = -250, 250
	local under, top = R.under, R.top
	R.bottoms = {}
	for i, z in R.zs do
		-- not an even grid: every other girder is a primary, deeper, carrying the ones between
		local deep = if z == -20 then 40 elseif i % 2 == 0 then top - under + 9 else top - under
		local bottom = top - deep
		R.bottoms[z] = bottom
		self:block("RoofGirder", "steel", V(x0, bottom + 1.6, z - 1.2), V(x1, top - 1.6, z + 1.2))
		self:block("RoofFlange", "steel", V(x0, bottom, z - 3.5), V(x1, bottom + 1.6, z + 3.5))
		self:block("RoofFlange", "steel", V(x0, top - 1.6, z - 3.5), V(x1, top, z + 3.5))
		-- stiffeners down the web, a bay apart
		for x = x0 + 48, x1 - 48, 96 do
			self:block("Stiffener", "steel", V(x - 0.5, bottom + 1.6, z - 3), V(x + 0.5, top - 1.6, z + 3), false)
		end
		for _, s in { -1, 1 } do
			local cx = s * 246
			self:block("RoofColumn", "concrete", V(cx - 4, 0, z - 4), V(cx + 4, bottom, z + 4))
			self:bar("KneeBrace", "steel", V(cx - s * 4, bottom - 16, z), V(cx - s * 22, bottom, z), 1.4, 1.4, false)
		end
		if i < #R.zs then
			local za, zb = z + 1.2, R.zs[i + 1] - 1.2
			-- the plates, in strips between the slots, but where the roof has fallen in
			local edges = { x0 - 8 }
			for _, slot in slots do
				table.insert(edges, slot[1])
				table.insert(edges, slot[2])
			end
			table.insert(edges, x1 + 8)
			for j = 1, #edges, 2 do
				local a, b = edges[j], edges[j + 1]
				local pieces = { { a, b } }
				for _, hole in holes do
					if za < hole[4] and zb > hole[3] then
						local next = {}
						for _, p in pieces do
							if hole[1] > p[1] then table.insert(next, { p[1], math.min(p[2], hole[1]) }) end
							if hole[2] < p[2] then table.insert(next, { math.max(p[1], hole[2]), p[2] }) end
						end
						pieces = next
					end
				end
				for _, p in pieces do
					if p[2] - p[1] > 2 then
						self:block("RoofPlate", "slab", V(p[1], top, z - 1.2), V(p[2], top + 3, R.zs[i + 1] + 1.2))
					end
				end
				-- purlins under the plates
				for x = a + 12, b - 6, 40 do
					local open = false
					for _, hole in holes do
						if x > hole[1] - 2 and x < hole[2] + 2 and za < hole[4] and zb > hole[3] then
							open = true
						end
					end
					if not open then
						local roll = r:NextNumber()
						if roll < 0.06 then
							-- one end let go: hanging from the other, down into the bay
							self:bar("Purlin", "steel", V(x, top - 3, za + 0.5), V(x + r:NextNumber(-3, 3), top - r:NextNumber(14, 24), zb - 6), 1.6, 6)
						elseif roll > 0.12 then -- (and a few runs missing)
							self:block("Purlin", "steel", V(x - 0.8, top - 6, za), V(x + 0.8, top, zb))
						end
					end
				end
			end
		end
	end
	-- the slots' kerbs, standing up the length of the roof
	local z0, z1 = R.zs[1], R.zs[#R.zs]
	for _, slot in slots do
		for _, x in slot do
			self:block("SlotKerb", "concrete", V(x - 1, top + 3, z0), V(x + 1, top + 9, z1))
		end
	end
	-- the monitor over the middle slot: its glazing long gone, the frame standing against the sky, posts and a
	-- head rail each side, ties across it a bay apart
	do
		local slot = slots[2]
		local hy = top + 22
		for _, x in slot do
			for z = z0 + 14, z1 - 4, 28 do
				self:block("MonitorPost", "steel", V(x - 0.5, top + 9, z - 0.5), V(x + 0.5, hy, z + 0.5), false)
			end
			self:block("MonitorHead", "steel", V(x - 0.9, hy, z0), V(x + 0.9, hy + 1.4, z1))
		end
		for z = z0 + 14, z1 - 4, 56 do
			self:block("MonitorTie", "steel", V(slot[1], hy, z - 0.6), V(slot[2], hy + 1.2, z + 0.6), false)
		end
		self:block("MonitorRoof", "steel", V(slot[1] - 3, hy + 1.4, R.zs[3]), V(slot[2] + 3, hy + 2.2, R.zs[5]))
	end
	-- the walls round it: a back wall behind the apron with its loading doors, a far wall, and the sides up to the
	-- clerestory under the girders
	self:block("BackWall", "wall", V(x0 - 8, 0, -100), V(x1 + 8, top + 3, -92))
	for x = -180, 180, 120 do
		self:block("LoadingDoor", "dark", V(x - 16, 0, -91.95), V(x + 16, 26, -91.8), false)
		self:block("DoorHead", "concrete", V(x - 18, 26, -92), V(x + 18, 29, -90.5))
		self:lamp(V(x, 30.6, -89.6), 30, nil, V(x, 30.6, -92))
	end
	for x = x0 + 4, x1 - 4, 56 do
		self:block("Pilaster", "concrete", V(x - 2.5, 0, -92), V(x + 2.5, top, -89))
	end
	self:block("FarWall", "wall", V(x0 - 8, 0, z1), V(x1 + 8, top + 3, z1 + 8))
	for _, s in { -1, 1 } do
		self:block("SideWall", "wall", V(s * 250, 0, -100), V(s * 258, 30, z1))
		self:block("SideWallHead", "concrete", V(s * 249, 28, -100), V(s * 259, 31, z1))
	end
	-- lamps under the lip girder, over the apron
	for _, x in { -150, -50, 50, 150 } do
		self:lamp(V(x, 25.1, -20 + r:NextNumber(-2, 2)), 40)
	end
end

-- A freight floor as the storey of the store it is (second pass, with the works' keep set to the flights alone so
-- that solid things may stand on the floor out of every way): the store's inner column lines standing up through
-- the slab to the storey over it, pallet racks with stock on them along the sides no way crosses, the stock lanes
-- and the transfer rails painted and let into the floor, drains, and the services hung under the storey above.
-- torn: the floor's broken edges (no racks along those). Returns the parts made.
function Works:storey(stand, torn: { string })
	local V = Vector3.new
	local S = Works.STORE
	local g = self.grain
	local c, half = stand.cf.Position, stand.size / 2
	local top = c.Y + half.Y
	local x0, x1, z0, z1 = c.X - half.X, c.X + half.X, c.Z - half.Z, c.Z + half.Z
	local made = self.parts
	local function put(name: string, look: string, cf: CFrame, size: Vector3, shadow: boolean?): Part?
		if self:blocked(cf, size, 2) then
			return nil
		end
		local part = self:part(name, look, cf, size, false)
		part.CastShadow = shadow == true
		return part
	end
	-- the storey over this one: the lowest of the store's floor lines well above it
	local above = S.top
	for k = 0, S.levels do
		local y = S.top - k * S.storey
		if y > top + 20 then
			above = y
		end
	end
	-- the inner column lines, a half bay apart: up to the beam (on a pier line) or the plate (between)
	for _, x in { -143, -87 } do
		if x < x0 + 3 or x > x1 - 3 then
			continue
		end
		for z = 24 * math.ceil((z0 + 4) / 24), z1 - 4, 24 do
			local head = above - (if (z - S.z0) % S.bay == 0 then 8 else 3)
			local function shaft(y0: number, y1: number): (CFrame, Vector3)
				return CFrame.new(x, (y0 + y1) / 2, z), V(3.6, y1 - y0, 3.6)
			end
			local run = self:runs(shaft, top, head, 3, 6, 4)[1]
			if not run or run[1] > top + 0.1 then
				continue
			end
			self:part("StoreColumn", "concrete", shaft(run[1], run[2]))
			put("ColumnFoot", "concrete", CFrame.new(x, top + 0.5, z), V(4.6, 1, 4.6), true)
			put("ColumnBand", "lip", CFrame.new(x, top + 2.6, z), V(3.7, 1.6, 3.7)) -- the painted guard band trucks rubbed
			if run[2] >= head - 0.5 then
				put("ColumnHead", "concrete", CFrame.new(x, head - 1.2, z), V(5.6, 2.4, 5.6), true)
			else
				put("BrokenEnd", "broken", CFrame.new(x + g:NextNumber(-0.6, 0.6), run[2] + 0.6, z) * CFrame.Angles(g:NextNumber(-0.3, 0.3), 0, g:NextNumber(-0.3, 0.3)), V(2.6, 1.4, 2.4), true)
				for _ = 1, 2 do
					local root = V(x + g:NextNumber(-1.2, 1.2), run[2], z + g:NextNumber(-1.2, 1.2))
					local tip = root + V(g:NextNumber(-1, 1), g:NextNumber(2, 5), g:NextNumber(-1, 1))
					put("Rebar", "rust", CFrame.lookAt((root + tip) / 2, tip), V(0.24, 0.24, (tip - root).Magnitude))
				end
			end
		end
	end
	-- pallet racks along the sides no way crosses: uprights, two beam levels, crates on them
	local skip = {}
	for _, side in torn do
		skip[side] = true
	end
	for _, side in { "x0", "x1" } do
		if skip[side] then
			continue
		end
		local xc = if side == "x0" then x0 + 4.5 else x1 - 4.5
		local function rack(s0: number, s1: number): (CFrame, Vector3)
			return CFrame.new(xc, top + 5.5, (s0 + s1) / 2), V(6, 11, s1 - s0)
		end
		for _, run in self:runs(rack, z0 + 3, z1 - 3, 4, 14, 3) do
			local a, b = run[1], run[2]
			local n = math.max(1, math.floor((b - a) / 16))
			for i = 0, n do
				local z = a + (b - a) * i / n
				for _, s in { -1, 1 } do
					self:part("RackUpright", "steel", CFrame.new(xc + s * 2.7, top + 5.5, z), V(0.5, 11, 0.5))
				end
			end
			for _, y in { top + 4, top + 8.2 } do
				for _, s in { -1, 1 } do
					local beam = self:part("RackBeam", "rust", CFrame.new(xc + s * 2.7, y, (a + b) / 2), V(0.4, 0.7, b - a))
					beam.CastShadow = false
				end
				for i = 0, n - 1 do
					local za, zb = a + (b - a) * i / n, a + (b - a) * (i + 1) / n
					local fill = g:NextNumber()
					if fill < 0.62 then
						local w = (zb - za) * g:NextNumber(0.35, 0.85)
						local h = g:NextNumber(1.6, 3.4)
						local zz = g:NextNumber(za + 0.5 + w / 2, zb - 0.5 - w / 2)
						self:part("Crate", if g:NextNumber() < 0.5 then "wood" else "steel", CFrame.new(xc, y + 0.35 + h / 2, zz), V(4.8, h, w))
					end
				end
			end
			-- the lane in front of it, painted on the floor
			local lx = if side == "x0" then x0 + 8.6 else x1 - 8.6
			put("LaneLine", "lip", CFrame.new(lx, top + 0.03, (a + b) / 2), V(0.5, 0.06, b - a - 2))
		end
	end
	-- the transfer rails let into the floor down its middle bay, and the drains by the columns
	for _, x in { -103.5, -96.5 } do
		put("FloorRail", "worn", CFrame.new(x, top + 0.04, (z0 + z1) / 2), V(0.45, 0.08, z1 - z0 - 1))
	end
	for _ = 1, 2 do
		local x = if g:NextNumber() < 0.5 then -139 else -91
		local z = g:NextNumber(z0 + 4, z1 - 4)
		put("Drain", "soot", CFrame.new(x, top + 0.03, z), V(1.6, 0.06, 1.6))
		put("DrainStain", "dark", CFrame.new(x + g:NextNumber(-1, 1), top + 0.02, z + g:NextNumber(-1, 1)), V(g:NextNumber(4, 7), 0.04, g:NextNumber(4, 8)))
	end
	-- the services under the storey above: two mains along it on hangers
	for _, p in { { -150, 2.6 }, { -80, 1.8 } } do
		local y = above - 10
		local function main(s0: number, s1: number): (CFrame, Vector3)
			return CFrame.new(p[1], y, (s0 + s1) / 2), V(p[2], p[2], s1 - s0)
		end
		for _, run in self:runs(main, z0 - 10, z1 + 10, 6, 12, 2) do
			local cf, size = main(run[1], run[2])
			local pipe = self:part("Main", "rust", cf * CFrame.Angles(0, math.rad(90), 0), V(size.Z, size.X, size.X), false)
			pipe.Shape = Enum.PartType.Cylinder
			pipe.CastShadow = false
			for z = run[1] + 4, run[2] - 2, 16 do
				put("Hanger", "rust", CFrame.new(p[1], (y + above - 3) / 2, z), V(0.25, above - 3 - y, 0.25))
			end
		end
	end
	return self.parts - made
end

-- Steel stock left on a floor at at (the floor's top), turned by yaw: "plate" (plate bundled on bearers), "coil"
-- (coils on a cradle), "girders" (a stack of I-sections on bearers). Solid, so placed where nothing goes.
function Works:stock(kind: string, at: Vector3, yaw: number)
	local V = Vector3.new
	local r = self.random
	local base = CFrame.new(at) * CFrame.Angles(0, yaw, 0)
	if kind == "plate" then
		for _, z in { -2.6, 2.6 } do
			self:part("Bearer", "rust", base * CFrame.new(0, 0.4, z), V(9, 0.8, 0.8))
		end
		local y = 0.8
		for _ = 1, r:NextInteger(3, 5) do
			local t = r:NextNumber(0.5, 0.9)
			self:part("StockPlate", "steel", base * CFrame.new(r:NextNumber(-0.3, 0.3), y + t / 2, r:NextNumber(-0.3, 0.3)), V(8, t, 7))
			y += t
		end
		for _, x in { -2.5, 2.5 } do
			self:part("Band", "soot", base * CFrame.new(x, (0.8 + y) / 2, 0), V(0.25, y - 0.7, 7.7), false)
		end
	elseif kind == "coil" then
		self:part("Cradle", "rust", base * CFrame.new(0, 0.6, 0), V(5, 1.2, 16))
		for _, z in { -5.5, 0, 5.5 } do
			local d = r:NextNumber(4.4, 5.4)
			local coil = self:part("Coil", "steel", base * CFrame.new(0, 1.2 + d / 2 - 0.6, z) * CFrame.Angles(0, math.rad(90), 0), V(4.2, d, d))
			coil.Shape = Enum.PartType.Cylinder
			local eye = self:part("CoilEye", "dark", base * CFrame.new(0, 1.2 + d / 2 - 0.6, z) * CFrame.Angles(0, math.rad(90), 0), V(4.3, d * 0.4, d * 0.4), false)
			eye.Shape = Enum.PartType.Cylinder
		end
	else
		for _, z in { -5, 5 } do
			self:part("Bearer", "rust", base * CFrame.new(0, 0.4, z), V(10, 0.8, 0.8))
		end
		for row = 0, 1 do
			for x = -3, 3, 3 do
				if row == 1 and x == 3 then
					continue
				end
				local px = x + (if row == 1 then 1.5 else 0)
				local y = 0.8 + row * 2.6 + 1.3
				self:ibeam(base * V(px, y, -8), base * V(px, y, 8), 2.6, 2.4, "steel")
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
			if r:NextNumber() < (if y < -300 then 0.24 else 0.34) then
				local w, d = r:NextNumber(20, 50), r:NextNumber(5, 13)
				local c = k + r:NextNumber(-1, 1) * (52 - w) / 2
				if self:blocked(CFrame.lookAlong(at(c, y + 8, d / 2), -normal), Vector3.new(w + 2, 20, d + 2), 5) then
					continue
				end
				self:part("CellFloor", "slab", CFrame.lookAlong(at(c, y + 0.2, d / 2), -normal), Vector3.new(w, 2, d))
				-- the room behind: dark, or its light still on (a lamp near the top of the pit, only the glow lower down)
				local on = y > lit - 200 and r:NextNumber() < 0.24
				local back = self:part(if on then "CellLit" else "CellDark", "dark", CFrame.lookAlong(at(c, y + 7.2, 0.12), -normal), Vector3.new(w - 1, 12, 0.2), false)
				-- (lower than the daylight reaches, a room still lit is one the Lorn keeps: red)
				local kept = on and y < -150
				if on then
					back.Material = Enum.Material.Neon
					back.Color = if kept then Works.RED:Lerp(Color3.new(0, 0, 0), 0.3) else Works.LAMP:Lerp(Color3.new(0, 0, 0), 0.62)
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
					-- deep in the well the fitting glows but casts nothing worth a light
					self:lamp(at(c + r:NextNumber(-0.3, 0.3) * w, y + 11, 1.6), 28, if kept then Works.RED else nil, at(c, y + 11, 0), y > -300)
				end
			elseif r:NextNumber() < 0.1 then
				-- a window still lit, deep in the wall: no light to cast, only the pane, red, the Lorn's own (a room
				-- it still keeps) where every other window is dark
				local pane = self:part("LitWindow", "glass", CFrame.lookAlong(at(k + r:NextNumber(-20, 20), y + 6, 0.1), -normal), Vector3.new(r:NextNumber(3, 7), 4, 0.2), false)
				self:red(pane)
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
	self:sheaves(hook, true)
	for _, s in { -1, 1 } do
		self:bar("Sling", "soot", hook - V(0, 8.4, 0), hook + V(0, -12, s * 14), 0.35, 0.35, false)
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

-- The feed (Works.FEED): what the Mouth is for. A guide tower out of the pit's floor, up through the well and the
-- fallen bay of the roof, on into a casing that goes on up to the builders; in it an endless hoist that never stopped:
-- cradles of stock on a chain, rising, and the empty hooks coming back down beside them. The cradles and hooks move on
-- the client (World/Movers, Climb): one mover a line, its things spaced so that each step back lands on the next.
-- Housings of the drives on its faces, a service ladder with landings and lamps up the face to the apron, a riser
-- pair and a cable tray down it, ties to the store, to the right wall and to the transfer bridge, the deck it rises
-- through under the roof and the head house over it. The ties look for what they meet (rays): the works must be
-- in the workspace. Returns the parts that move.
Works.FEED = { x0 = -2, x1 = 50, z0 = 272, z1 = 310, top = 44, up = 12, down = 36, spacing = 48, cycle = 36, low = -890 }
function Works:feed(): number
	local V = Vector3.new
	local F = Works.FEED
	local g = self.grain
	local deep = math.max(Works.FLOOR, F.top - 2040) -- (no part longer than the engine allows; down there it is haze)
	local x0, x1, z0, z1, top = F.x0, F.x1, F.z0, F.z1, F.top
	local xm, zc = (x0 + x1) / 2, (z0 + z1) / 2
	local deck = top - 6
	-- dressing that blocks nothing, kept out of the ways
	local function put(name: string, look: string, cf: CFrame, size: Vector3, shadow: boolean?): Part?
		if self:blocked(cf, size, 3) then
			return nil
		end
		local part = self:part(name, look, cf, size, false)
		part.CastShadow = shadow ~= false and size.Magnitude > 6
		return part
	end
	local function rod(name: string, look: string, a: Vector3, b: Vector3, w: number, d: number?)
		return put(name, look, CFrame.lookAt((a + b) / 2, b), V(w, d or w, (b - a).Magnitude))
	end
	local function tube(name: string, look: string, a: Vector3, b: Vector3, d: number)
		local part = put(name, look, CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0), V((b - a).Magnitude, d, d))
		if part then
			part.Shape = Enum.PartType.Cylinder
		end
		return part
	end

	-- the tower: six columns from the floor of the pit to the deck, girts round it and across its middle, braced
	-- on every face in the light, plainer down in the haze
	-- (the columns are the tower: built whole, whatever stands beside them)
	local dressing = self.dressing
	self.dressing = false
	for _, x in { x0, xm, x1 } do
		for _, z in { z0, z1 } do
			self:block("FeedColumn", "steel", V(x - 3, deep, z - 3), V(x + 3, deck, z + 3)):SetAttribute("Root", true) -- (on the pit's floor)
			self:block("ColumnFlange", "rust", V(x - 3.6, deep, z - 1), V(x + 3.6, deck, z + 1), false)
		end
	end
	self.dressing = dressing
	local levels = {}
	local y = deck - 4
	while y > deep + 30 do
		table.insert(levels, y)
		y -= if y > -700 then 30 elseif y > -1300 then 60 else 180
	end
	for i, ly in levels do
		self:block("FeedGirt", "rust", V(x0, ly - 1.5, z0 - 1.2), V(x1, ly + 1.5, z0 + 1.2))
		self:block("FeedGirt", "rust", V(x0, ly - 1.5, z1 - 1.2), V(x1, ly + 1.5, z1 + 1.2))
		self:block("FeedGirt", "rust", V(x0 - 1.2, ly - 1.5, z0), V(x0 + 1.2, ly + 1.5, z1))
		self:block("FeedGirt", "rust", V(x1 - 1.2, ly - 1.5, z0), V(x1 + 1.2, ly + 1.5, z1))
		self:block("FeedGirt", "rust", V(xm - 1.2, ly - 1.5, z0), V(xm + 1.2, ly + 1.5, z1))
		local below = levels[i + 1]
		if below and ly > -700 then
			local flip = i % 2 == 0
			for _, z in { z0, z1 } do
				for _, span in { { x0, xm }, { xm, x1 } } do
					local a, b = span[1] + 3, span[2] - 3
					rod("FeedBrace", "rust", V(if flip then a else b, ly - 1.5, z), V(if flip then b else a, below + 1.5, z), 1)
				end
			end
			for _, x in { x0, x1 } do
				rod("FeedBrace", "rust", V(x, ly - 1.5, if flip then z0 + 3 else z1 - 3), V(x, below + 1.5, if flip then z1 - 3 else z0 + 3), 1)
			end
			-- plated panels here and there, the machine's mass; the panel the apron looks into the hoist through is
			-- kept open
			local h0, h1 = below + 1.5, ly - 1.5
			for _, p in { { z0 + 0.4, x0 + 3, xm - 3, false, true }, { z0 + 0.4, xm + 3, x1 - 3 }, { z1 - 0.4, x0 + 3, xm - 3 }, { z1 - 0.4, xm + 3, x1 - 3 } } do
				if not p[5] and g:NextNumber() < 0.34 then
					put("FeedCladding", "steel", CFrame.new((p[2] + p[3]) / 2, (h0 + h1) / 2, p[1]), V(p[3] - p[2], h1 - h0, 0.6))
				end
			end
			for _, x in { x0 + 0.4, x1 - 0.4 } do
				if g:NextNumber() < 0.3 then
					put("FeedCladding", "steel", CFrame.new(x, (h0 + h1) / 2, zc), V(0.6, h1 - h0, z1 - z0 - 6))
				end
			end
		end
	end
	-- the guides and the chains the cradles run on, and the deck under the roof they rise through, framed into the
	-- roof girders each side
	for _, z in { zc - 10.75, zc + 10.75 } do
		self:block("GuideRail", "worn", V(F.up - 0.75, deep, z - 0.75), V(F.up + 0.75, deck, z + 0.75), false)
	end
	for _, x in { F.up, F.down } do
		self:block("HoistChain", "soot", V(x - 0.5, deep, zc - 0.5), V(x + 0.5, deck, zc + 0.5), false).CastShadow = false
	end
	self:block("IntakeDeck", "steel", V(x0 - 3, deck, z0 - 3), V(x1 + 3, top, z1 + 3))
	for _, x in { x0, xm, x1 } do
		self:block("DeckHeader", "steel", V(x - 1.2, top - 4, Works.ROOF.zs[7] + 3.5), V(x + 1.2, top, z0 - 3))
	end
	-- the deck's underside: the slot each line goes up through, dark, and grit sifting down out of it
	for _, x in { F.up, F.down } do
		self:block("IntakeSlot", "dark", V(x - 6, deck - 0.1, zc - 11), V(x + 6, deck, zc + 11), false)
	end
	local sift = self:block("Grit", "dark", V(x0 + 2, deck - 0.4, z0 + 2), V(x1 - 2, deck - 0.1, z1 - 2), false)
	sift.Transparency = 1
	sift.CastShadow = false
	local grit = Instance.new("ParticleEmitter")
	grit.Texture = "rbxasset://textures/particles/smoke_main.dds"
	grit.Color = ColorSequence.new(Color3.fromRGB(146, 146, 146))
	grit.LightInfluence = 1
	grit.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 3.5) })
	grit.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.82), NumberSequenceKeypoint.new(1, 1) })
	grit.Lifetime = NumberRange.new(14, 22)
	grit.Rate = 6
	grit.Speed = NumberRange.new(5, 9)
	grit.EmissionDirection = Enum.NormalId.Bottom
	grit.SpreadAngle = Vector2.new(6, 6)
	grit.Parent = sift
	for _, x in { F.up - 8, F.down + 6 } do
		self:lamp(V(x, deck - 1.4, z0 + 3), 44, nil, V(x, deck, z0 + 3))
	end

	-- the head house over the roof, closed, and the casing the lines go on up in, to the builders
	local hx0, hx1, hz0, hz1 = x0 - 3, x1 + 3, z0 - 3, z1 + 3
	self:block("HeadHouse", "wall", V(hx0, top, hz0), V(hx0 + 2, 130, hz1))
	self:block("HeadHouse", "wall", V(hx1 - 2, top, hz0), V(hx1, 130, hz1))
	self:block("HeadHouse", "wall", V(hx0, top, hz0), V(hx1, 130, hz0 + 2))
	self:block("HeadHouse", "wall", V(hx0, top, hz1 - 2), V(hx1, 130, hz1))
	self:block("HeadRoof", "steel", V(hx0 - 1, 130, hz0 - 1), V(hx1 + 1, 134, hz1 + 1))
	for _, hy in { 84, 112 } do
		self:block("HeadLouvre", "dark", V(hx0 + 4, hy - 6, hz0 - 0.1), V(hx1 - 4, hy, hz0), false)
		self:block("HeadLouvre", "dark", V(hx0 - 0.1, hy - 6, hz0 + 4), V(hx0, hy, hz1 - 4), false)
	end
	local casing = self:block("FeedCasing", "steel", V(x0 + 6, 134, zc - 13), V(x1 - 6, 760, zc + 13))
	casing.CastShadow = false
	for cy = 170, 740, 38 do
		self:block("CasingBand", "rust", V(x0 + 5, cy - 1.5, zc - 14), V(x1 - 5, cy + 1.5, zc + 14), false)
	end

	-- the drives on its faces: casings on brackets, the motor on top, louvres, a lit gauge window, a vent
	local function housing(n: Vector3, along: number, at: number, w: number, h: number, d: number, vent: boolean)
		local u = n:Cross(Vector3.yAxis).Unit
		local face = if n.X > 0.5 then x1 + 1.2 elseif n.X < -0.5 then x0 - 1.2 elseif n.Z > 0.5 then z1 + 1.2 else z0 - 1.2
		local base = if math.abs(n.X) > 0.5 then V(face, at, along) else V(along, at, face)
		local frame = CFrame.fromMatrix(base, u, Vector3.yAxis, -n) -- z back into the tower
		local function at3(a: number, b: number, c: number): Vector3
			return base + u * a + Vector3.yAxis * b + n * c
		end
		local function cube(name: string, look: string, c: Vector3, size: Vector3): Part?
			return put(name, look, CFrame.fromMatrix(c, u, Vector3.yAxis, -n), size)
		end
		if self:blocked(frame * CFrame.new(0, 0, -d / 2), V(w + 6, h + 12, d + 6), 4) then
			return
		end
		cube("DriveCasing", "steel", at3(0, 0, d / 2), V(w, h, d))
		cube("DrivePlinth", "rust", at3(0, -h / 2 - 0.6, d / 2 + 0.6), V(w + 2, 1.2, d + 1.2))
		for _, s in { -1, 1 } do
			rod("DriveStrut", "rust", at3(s * (w / 2 - 1), -h / 2 - 1.2, d), at3(s * (w / 2 - 1), -h / 2 - 9, 0), 0.8)
		end
		local motor = put("Motor", "rust", CFrame.fromMatrix(at3(-w * 0.1, h / 2 + 2.4, d * 0.45), u, Vector3.yAxis, -n), V(w * 0.55, 4.8, 4.8))
		if motor then
			motor.Shape = Enum.PartType.Cylinder
		end
		local bell = put("MotorBell", "steel", CFrame.fromMatrix(at3(w * 0.175 + 0.7, h / 2 + 2.4, d * 0.45), u, Vector3.yAxis, -n), V(1.4, 5.6, 5.6))
		if bell then
			bell.Shape = Enum.PartType.Cylinder
		end
		for k = 0, 2 do
			cube("DriveLouvre", "concrete", at3(-w * 0.12, h / 2 - 2.5 - k * 1.6, d + 0.4), V(w * 0.6, 0.5, 0.8))
		end
		cube("DriveSeam", "soot", at3(w * 0.3, 0, d + 0.06), V(0.2, h - 1, 0.12))
		-- the gauge window, and the pilot lamp over it: the drive is live
		self:red(cube("GaugeWindow", "glass", at3(w * 0.36, h * 0.15, d + 0.08), V(2.6, 1.6, 0.16)))
		self:red(cube("PilotLamp", "glass", at3(w * 0.36, h * 0.15 + 1.6, d + 0.12), V(0.7, 0.7, 0.24)))
		tube("DriveConduit", "rust", at3(w / 2 - 1.5, h / 2, d * 0.3), at3(w / 2 - 1.5, h / 2 + 22, 0.6), 1)
		if vent then
			local stack = cube("VentStack", "rust", at3(-w / 2 + 2, h / 2 + 3, d * 0.6), V(2, 6, 2))
			if stack then
				local smoke = Instance.new("ParticleEmitter")
				smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
				smoke.Color = ColorSequence.new(Color3.fromRGB(190, 190, 190))
				smoke.LightInfluence = 1
				smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 9) })
				smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 1) })
				smoke.Lifetime = NumberRange.new(5, 8)
				smoke.Rate = 3
				smoke.Speed = NumberRange.new(2, 4)
				smoke.EmissionDirection = Enum.NormalId.Top
				smoke.SpreadAngle = Vector2.new(12, 12)
				smoke.Parent = stack
			end
		end
	end
	local function level(near: number): number
		local best = levels[1]
		for _, ly in levels do
			if math.abs(ly - near) < math.abs(best - near) then
				best = ly
			end
		end
		return best
	end
	-- (between the columns, clear of the ladder, the risers and the tray)
	housing(-Vector3.zAxis, 11, level(-70), 16, 12, 9, true)
	housing(Vector3.xAxis, zc - 6, level(-150), 18, 14, 10, false)
	housing(-Vector3.xAxis, zc + 8, level(-215), 14, 12, 9, true)
	housing(-Vector3.zAxis, 11, level(-330), 18, 14, 10, false)
	housing(Vector3.zAxis, 37, level(-420), 18, 16, 11, true)
	housing(Vector3.xAxis, zc - 6, level(-560), 16, 12, 9, false)

	-- the service ladder up the face to the apron: stiles, rungs near the top, a cage, a landing and a lamp every 60
	local lx, lz = x1 - 7, z0 - 1.6
	for _, s in { -1, 1 } do
		self:block("LadderStile", "rust", V(lx + s * 1.4 - 0.2, -700, lz - 0.3), V(lx + s * 1.4 + 0.2, deck, lz + 0.3), false)
	end
	for ry = deck - 2, -150, -3 do
		put("Rung", "rust", CFrame.new(lx, ry, lz), V(2.6, 0.2, 0.2))
	end
	for hy = deck - 6, -240, -12 do
		rod("Hoop", "rust", V(lx - 1.5, hy, lz), V(lx - 1.5, hy, lz - 3.4), 0.22)
		rod("Hoop", "rust", V(lx + 1.5, hy, lz), V(lx + 1.5, hy, lz - 3.4), 0.22)
		rod("Hoop", "rust", V(lx - 1.6, hy, lz - 3.4), V(lx + 1.6, hy, lz - 3.4), 0.22)
	end
	for ly = -20, -680, -60 do
		put("Landing", "grating", CFrame.new(lx - 1, ly - 0.2, lz - 2.8), V(7, 0.4, 5))
		rod("LandingRail", "rust", V(lx - 4.4, ly + 3.2, lz - 5.2), V(lx + 2.4, ly + 3.2, lz - 5.2), 0.22)
		rod("LandingRail", "rust", V(lx - 4.4, ly, lz - 5.2), V(lx - 4.4, ly + 3.2, lz - 5.2), 0.22)
		if ly > -400 and (ly // 60) % 2 == 0 then
			-- the tower's landing beacons, red and turning over, all the way down
			-- (in the daylight near the top only the lens: red light on sunlit steel goes pink)
			local beacon = self:lamp(V(lx - 3, ly + 5, lz - 0.6), 40, Works.RED, V(lx - 1.4, ly + 5, lz), ly < -250)
			beacon.Name = "WarningLamp"
			beacon:SetAttribute("Blink", 1.3 + (ly % 120) / 400)
		end
	end

	-- the risers down the store's side, clamped at the girts, and a tray of cables down the crane line's side
	for _, p in { { zc - 7, 4.2 }, { zc - 1.5, 3 } } do
		local x = x0 - 1.2 - p[2] / 2
		tube("FeedRiser", "rust", V(x, deck, p[1]), V(x, -1000, p[1]), p[2])
	end
	for _, ly in levels do
		if ly > -1000 and (ly // 30) % 2 == 0 then
			put("RiserClamp", "steel", CFrame.new(x0 - 3.6, ly + 4, zc - 4.5), V(5, 1.2, 10.5))
		end
	end
	self:block("CableTray", "rust", V(x1 + 1.2, -900, zc + 4), V(x1 + 1.6, deck, zc + 13), false)
	for k = 0, 4 do
		local d = g:NextNumber(0.7, 1.4)
		local x = x1 + 1.6 + d / 2
		put("TrayCable", "soot", CFrame.new(x, (deck - 900) / 2, zc + 5.2 + k * 1.7), V(d, deck + 900, d), false)
	end
	for _, ly in levels do
		if ly > -900 and (ly // 30) % 2 == 1 then
			put("TrayStrap", "rust", CFrame.new(x1 + 2.8, ly + 6, zc + 8.5), V(2.6, 0.8, 9.6))
		end
	end

	-- ties: to the store's face, to the right wall, to the transfer bridge that passes it
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { self.parent }
	for _, ty in { level(-56), level(-146), level(-296), level(-416), level(-566) } do
		for _, z in { z0 + 5, z1 - 5 } do
			local from = V(x0 - 1.3, ty, z)
			local hit = workspace:Raycast(self.origin + from, V(-70, 0, 0), params)
			if hit and hit.Normal.X > 0.7 and hit.Position.X - self.origin.X < x0 - 30 then
				local b = V(hit.Position.X - self.origin.X, ty, z)
				local cf, size = CFrame.lookAt((from + b) / 2, b), V(2.4, 4, (b - from).Magnitude)
				if not self:blocked(cf, size, 4) then
					self:ibeam(from, b, 4, 2.4, "steel")
					put("TieGusset", "rust", CFrame.new(b + V(0.4, 0, 0)), V(0.8, 6, 4))
				end
			end
		end
	end
	for _, ty in { level(-326), level(-506) } do
		local from, to = V(x1 + 1.2, ty, zc), V(220, ty, zc)
		local cf, size = CFrame.new((from + to) / 2), V(to.X - from.X, 6, 4)
		if not self:blocked(cf, size, 4) then
			self:block("TieGirder", "steel", from - V(0, 3, 2), to + V(0, 3, 2))
			self:block("TieFlange", "rust", from - V(0, 3.6, 3), to + V(0, -3, 3))
			for x = from.X + 14, to.X - 4, 16 do
				put("TieStiffener", "rust", CFrame.new(x, ty, zc), V(0.6, 6, 5))
			end
			tube("TieMain", "rust", V(from.X, ty + 4.6, zc + 1), V(to.X, ty + 4.6, zc + 1), 2.6)
			put("TieMainSaddle", "rust", CFrame.new((from.X + to.X) / 2, ty + 3.2, zc + 1), V(2, 0.8, 3))
		end
	end
	-- lamps on the faces, high and low, to find it by
	for _, p in { { V(x0 - 2.4, level(-110) - 2.8, zc + 9), V(x0 - 1, level(-110) - 1, zc + 9) },
		{ V(x1 + 2.4, level(-260) - 2.8, zc - 9), V(x1 + 1, level(-260) - 1, zc - 9) },
		{ V(xm - 8, level(-470) - 2.8, z0 - 2.4), V(xm - 8, level(-470) - 1, z0 - 1) } } do
		self:lamp(p[1], 44, Works.RED, p[2], p[1].Y < -300) -- (red: the tower is the Lorn's, and live; up in the daylight only the lamp)
	end

	-- the lines: cradles of stock going up on one chain, the empty hooks coming down on the other. Each line is
	-- one mover; things a line spaced so that its step back lands each on the next (alternate loads: two apart).
	local parent = self.parent
	local moving = 0
	local function line(name: string, x: number, climb: number)
		local model = Instance.new("Model")
		model.Name = name
		model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		model:SetAttribute("Home", CFrame.new(self.origin + V(x, -300, zc)))
		model:SetAttribute("Climb", V(0, climb, 0))
		model:SetAttribute("Cycle", F.cycle)
		model:AddTag("Mover")
		model.Parent = parent
		self.parent = model
		return model
	end
	line("FeedUp", F.up, F.spacing * 2)
	for k = 0, math.floor((deck - 2 - F.low) / F.spacing) do
		local cy = F.low + k * F.spacing
		local yoke = self:part("CradleYoke", "rust", CFrame.new(F.up, cy, zc), V(3, 2, 20), false)
		local load
		if k % 2 == 0 then -- a bundle of girders
			load = self:part("CradleGirders", "steel", CFrame.new(F.up, cy - 3.5, zc), V(8, 5, 17), false)
		else -- plate on bearers
			load = self:part("CradlePlate", "rust", CFrame.new(F.up, cy - 2.8, zc), V(9.5, 3.6, 14), false)
		end
		yoke.CanQuery, load.CanQuery = false, false
		moving += 2
		if k % 3 == 1 then -- a lamp on every third cradle, going up with it
			local lamp = self:part("CradleLamp", "soot", CFrame.new(F.up - 2, cy + 1.6, zc - 8), V(1, 1.2, 1), false)
			lamp.Material = Enum.Material.Neon
			lamp.Color = Works.RED
			lamp.CanQuery = false
			local light = Instance.new("PointLight")
			light.Range, light.Brightness, light.Color, light.Shadows = 22, 2.4, Works.RED_LIGHT, false
			light.Parent = lamp
			moving += 1
		end
	end
	self.parent = parent
	line("FeedReturn", F.down, -F.spacing * 2)
	for cy = deck + 30, F.low + 60, -F.spacing * 2 do
		self:part("ReturnHook", "rust", CFrame.new(F.down, cy, zc), V(4, 6, 3.4), false)
		moving += 1
	end
	self.parent = parent
	-- the drive wheel on the crane line's face, still turning: rim, spokes, hub on an axle out of the girt
	local wy = level(-56)
	local wx = x1 + 6
	if not self:blocked(CFrame.new(wx, wy, zc), V(6, 30, 30), 4) then
		self:block("WheelAxle", "steel", V(x1 + 1, wy - 1, zc - 1), V(wx + 2.6, wy + 1, zc + 1))
		self:block("WheelBearing", "rust", V(x1 + 1, wy - 2.4, zc - 2.4), V(x1 + 3.4, wy + 2.4, zc + 2.4), false)
		local wheel = Instance.new("Model")
		wheel.Name = "FeedWheel"
		wheel.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		wheel:SetAttribute("Home", CFrame.new(self.origin + V(wx, wy, zc)))
		wheel:SetAttribute("Spin", V(0.35, 0, 0))
		wheel:AddTag("Mover")
		wheel.Parent = parent
		self.parent = wheel
		local rim = self:part("WheelRim", "rust", CFrame.new(wx, wy, zc), V(2.2, 26, 26), false)
		rim.Shape = Enum.PartType.Cylinder
		local hub = self:part("WheelHub", "steel", CFrame.new(wx, wy, zc), V(3.6, 5, 5), false)
		hub.Shape = Enum.PartType.Cylinder
		for _, a in { 0, math.pi / 3, math.pi * 2 / 3 } do
			-- (one painted, to see it turn)
			self:part("WheelSpoke", if a == 0 then "redsteel" else "steel", CFrame.new(wx + 1.3, wy, zc) * CFrame.Angles(a, 0, 0), V(0.8, 1.2, 25), false)
		end
		for _, p in wheel:GetChildren() do
			p.CanQuery = false
		end
		moving += 5
		self.parent = parent
	end
	return moving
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
		local pitch = r:NextNumber(3.6, 5.6) * (if y1 < -300 then 2.1 else 1.3) -- coarser where the haze is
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
		-- not a wallpaper of frames: the band is in a few runs of windows with blank wall between, each run its
		-- own height and frame spacing, and here and there a pane boarded over
		local k = k0
		while k < k1 - 8 do
			local len = math.min(k1 - k, r:NextNumber(18, 70))
			local a, b = k, k + len
			k = b + r:NextNumber(6, 30)
			if r:NextNumber() < 0.35 then
				continue
			end
			local tall = r:NextNumber(2.6, 5)
			local pitch = tall + r:NextNumber(4, 9) * (if y1 < -300 then 1.5 else 1)
			local y = y1 - pitch * r:NextNumber(0.6, 1.3)
			while y > y0 + 0.5 do
				run("Glazing", "dark", a, b, y, y + tall, 0.12)
				run("Sill", "concrete", a - 0.4, b + 0.4, y - 0.6, y, r:NextNumber(0.6, 1.2), true)
				y -= pitch * r:NextNumber(0.9, 1.25)
			end
			local gap = r:NextNumber(6, 14)
			for m = a + gap * r:NextNumber(0.3, 0.8), b - 1, gap do
				if r:NextNumber() < 0.85 then
					run("Mullion", "concrete", m - 0.35, m + 0.35, y0, y1, r:NextNumber(0.4, 0.7))
				end
			end
			if r:NextNumber() < 0.3 then -- boarded over
				local w = math.min(len - 1, r:NextNumber(5, 12))
				local s = r:NextNumber(a, b - w)
				run("Plate", "concrete", s, s + w, y0 + 1, math.min(y1, y0 + r:NextNumber(6, 14)), 0.6, true)
			end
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

-- A cable along points, if every length of it is six studs off any way (the rule wires keeps).
function Works:strand(points: { Vector3 }, thick: number, look: string?): boolean
	for j = 1, #points - 1 do
		local a, b = points[j], points[j + 1]
		if self:blocked(CFrame.lookAt((a + b) / 2, b), Vector3.new(thick, thick, (b - a).Magnitude), 6) then
			return false
		end
	end
	for j = 1, #points - 1 do
		local part = self:bar("Wire", look or "soot", points[j], points[j + 1], thick, thick, false)
		part.CastShadow = false
	end
	return true
end

-- Knots of cable where the lines meet the structure: a junction box on a wall, a pier or the store's face, ten to
-- eighteen cables fanning out of it across the void to whatever they meet, cut ends hanging under it, conduits up
-- the face above it. Rays find the faces, so the works must be in the workspace.
function Works:knots(count: number): number
	local r = self.random
	local V = Vector3.new
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { self.parent }
	local function sag(a: Vector3, b: Vector3, drop: number, n: number): { Vector3 }
		local points = {}
		for j = 0, n do
			local t = j / n
			table.insert(points, a:Lerp(b, t) - Vector3.yAxis * (4 * drop * t * (1 - t)))
		end
		return points
	end
	local made, tries = 0, 0
	while made < count and tries < count * 60 do
		tries += 1
		local p, dir
		if r:NextNumber() < 0.5 then
			-- at the store's face or its piers, from out in the void
			p = V(r:NextNumber(-30, 120), r:NextNumber(-330, -30), r:NextNumber(20, 450))
			dir = V(-1, 0, r:NextNumber(-0.4, 0.4)).Unit
		else
			p = V(r:NextNumber(-150, 200), r:NextNumber(-380, -30), r:NextNumber(30, 530))
			local yaw = r:NextNumber(0, math.pi * 2)
			dir = V(math.cos(yaw), 0, math.sin(yaw))
		end
		local hit = workspace:Raycast(self.origin + p, dir * 420, params)
		if not hit or math.abs(hit.Normal.Y) > 0.3 or not hit.Instance:IsA("Part") or math.min(hit.Instance.Size.X, hit.Instance.Size.Y, hit.Instance.Size.Z) < 1 then
			continue
		end
		local n = V(hit.Normal.X, 0, hit.Normal.Z).Unit
		local at = hit.Position - self.origin
		local side = n:Cross(Vector3.yAxis).Unit
		local size = V(r:NextNumber(3, 5.5), r:NextNumber(4, 7), r:NextNumber(1.4, 2.4))
		local cf = CFrame.fromMatrix(at + n * size.Z / 2, side, Vector3.yAxis, n)
		if self:blocked(cf, size, 6) then
			continue
		end
		self:part("JunctionBox", "steel", cf, size, false)
		self:part("BoxDoor", "soot", cf * CFrame.new(0, 0, size.Z / 2 + 0.05), V(size.X - 0.8, size.Y - 0.8, 0.1), false)
		made += 1
		-- the fan
		local fanned = 0
		local want = r:NextInteger(10, 15)
		for _ = 1, want * 2 do
			if fanned >= want then
				break
			end
			local from = cf * V(r:NextNumber(-0.4, 0.4) * size.X, r:NextNumber(-0.4, 0.4) * size.Y, 0)
			local d = (CFrame.fromAxisAngle(Vector3.yAxis, r:NextNumber(-1.3, 1.3)) * CFrame.fromAxisAngle(side, r:NextNumber(-0.7, 0.45))):VectorToWorldSpace(n)
			local far = workspace:Raycast(self.origin + from + n * (size.Z * 0.6 + 0.2), d * 450, params)
			if far then
				local b = far.Position - self.origin
				local length = (b - from).Magnitude
				if length > 25 and b.Y < -20 then
					local points = sag(from, b, length * r:NextNumber(0.02, 0.09), if length > 160 then 3 else 2)
					if self:strand(points, r:NextNumber(0.12, 0.38)) then
						fanned += 1
					end
				end
			end
		end
		-- cut ends hanging under it
		for _ = 1, r:NextInteger(3, 6) do
			local top = cf * V(r:NextNumber(-0.4, 0.4) * size.X, -size.Y / 2 + 0.2, 0)
			local low = r:NextNumber(5, 26)
			local tip = top + n * r:NextNumber(0.4, 2.5) + side * r:NextNumber(-1.5, 1.5) - Vector3.yAxis * low
			local kink = top:Lerp(tip, r:NextNumber(0.4, 0.8)) + side * r:NextNumber(-0.6, 0.6)
			self:strand({ top, kink, tip }, r:NextNumber(0.15, 0.4))
		end
		-- conduits up the face over it
		local up = r:NextNumber(14, 70)
		for i = 1, r:NextInteger(2, 4) do
			local d = r:NextNumber(0.4, 0.8)
			local off = (i - 2.5) * 1.1
			local a = at + n * (d / 2 + 0.05) + side * off + Vector3.yAxis * (size.Y / 2 - 0.3)
			local b = a + Vector3.yAxis * up
			if not self:blocked(CFrame.lookAt((a + b) / 2, b), V(d, d, up), 4) then
				self:bar("Conduit", "rust", a, b, d, d, false)
			end
		end
		if made % 3 == 0 then
			task.wait()
		end
	end
	return made
end

-- Drapes of cable along the underside of the roof girders: five to eight cables hung from the bottom flange in
-- loops a span or two apart, along a stretch of the girder.
function Works:drapes(count: number): number
	local r = self.random
	local V = Vector3.new
	local R = Works.ROOF
	local made = 0
	for _ = 1, count do
		local z = R.zs[r:NextInteger(2, #R.zs - 1)]
		local x0 = r:NextNumber(-230, 120)
		local x1 = x0 + r:NextNumber(60, 160)
		for _ = 1, r:NextInteger(5, 8) do
			local dz = r:NextNumber(-3, 3)
			local x = x0 + r:NextNumber(0, 10)
			local thick = r:NextNumber(0.15, 0.4)
			while x < x1 do
				local span = r:NextNumber(18, 36)
				local under = (R.bottoms and R.bottoms[z] or R.under) + 0.05
				local a, b = V(x, under, z + dz), V(math.min(x + span, x1 + 10), under, z + dz)
				local drop = r:NextNumber(2, 9)
				local mid = (a + b) / 2 - V(0, drop, r:NextNumber(-0.6, 0.6))
				self:strand({ a, mid, b }, thick)
				x += span
			end
		end
		made += 1
		task.wait()
	end
	return made
end

------------------------------------------------------------------------------------------------------------------
-- Stage 2: under the loading level. What a dispatch works has below its quay, and the first of the Works.

-- The store's raft: under its last storey the store stands not on a mass to the pit's floor but on a raft, carried
-- on caissons that go down into the haze; under it, its basement, open to the pit. Downstand ribs on the pier lines.
-- torn (optional): its front broken back, { z = where the full depth ends, x = the line west of which it is whole,
-- slab = how thick the top slab left over the break is }; the store's wall still stands on that slab.
function Works:raft(x0: number, x1: number, z0: number, z1: number, bottom: number, top: number, caissons: { Vector3 }, side: number, torn)
	local V = Vector3.new
	local zFull = if torn then torn.z else z1
	local zEnd = z1 -- (the whole depth at the west goes on to here, whatever is broken east of it)
	local raft = self:block("StoreRaft", "wall", V(x0, bottom, z0), V(x1, top, zFull))
	raft:SetAttribute("Root", true)
	if torn then
		-- the whole depth on at the west, where the caisson under it still bears; over the rest only the top slab
		self:block("StoreRaft", "wall", V(x0, bottom, zFull), V(torn.x, top, z1)):SetAttribute("Root", true)
		local under = top - torn.slab
		local front = torn.front or z1
		self:block("RaftSlab", "wall", V(torn.x, under, zFull), V(x1, top, front)):SetAttribute("Root", true)
		if front < z1 then
			-- past the slab's broken edge the store's front wall is carried on a plate girder from the whole raft
			self:block("TransferGirder", "steel", V(torn.x, top - 6, z1 - 5), V(x1, top + 3, z1)):SetAttribute("Root", true)
			self:block("GirderFlange", "rust", V(torn.x, top - 7, z1 - 6), V(x1, top - 6, z1 + 1), false)
			for x = torn.x + 8, x1 - 4, 12 do
				self:block("Stiffener", "steel", V(x - 0.4, top - 6, z1 - 6), V(x + 0.4, top + 2, z1 - 5), false).CastShadow = false
			end
		end
		z1 = front
		-- the break: chunks still hanging off the lower edge of the full depth and the slab's underside, rebar out of both
		local r = Random.new(5107)
		local function chunks(y: number, z: number, out: number)
			for x = torn.x + 3, x1 - 3, 7 do
				local w, h, d = r:NextNumber(4, 7.5), r:NextNumber(2, 6), r:NextNumber(1.5, 3.5)
				self:part("TornEdge", "broken", CFrame.new(x + r:NextNumber(-1, 1), y - h / 2 + 1, z + out * d / 2)
					* CFrame.Angles(r:NextNumber(-0.3, 0.3), r:NextNumber(-0.2, 0.2), r:NextNumber(-0.2, 0.2)), V(w, h, d), false)
				if r:NextNumber() < 0.6 then
					local root = V(x + r:NextNumber(-2, 2), y - r:NextNumber(0, 2), z)
					self:bar("Rebar", "rust", root, root + V(r:NextNumber(-1, 1), -r:NextNumber(2, 6), out * r:NextNumber(1.5, 5)), 0.25, 0.25, false)
				end
			end
		end
		chunks(bottom + 2, zFull, 1)
		chunks(under + 1, z1, -1)
		-- the slab's torn underside: the soffit left rough
		self:block("RaftSoffit", "broken", V(torn.x, under - 0.6, zFull), V(x1, under, z1), false)
	end
	local S = Works.STORE
	for z = S.z0, S.z1, S.bay do
		self:block("RaftRib", "concrete", V(x0, bottom - 4, z - 1.6), V(if torn and z > zFull then torn.x else x1, bottom, z + 1.6))
	end
	self:block("RaftEdge", "concrete", V(x0 - 1.2, bottom - 1, z0), V(x0, top - 6, zEnd), false)
	self:block("RaftEdge", "concrete", V(x1, bottom - 1, z0), V(x1 + 1.2, top - 6, zFull), false)
	local h = side / 2
	for _, c in caissons do
		local shaft = self:block("Caisson", "wall", V(c.X - h, Works.FLOOR, c.Z - h), V(c.X + h, bottom - 4, c.Z + h))
		shaft:SetAttribute("Root", true)
		-- the head it bears on, splayed out under the rib
		self:block("CaissonHead", "concrete", V(c.X - h - 2, bottom - 10, c.Z - h - 2), V(c.X + h + 2, bottom - 4, c.Z + h + 2))
		for y = bottom - 40, -700, -54 do
			self:block("CaissonBand", "concrete", V(c.X - h - 0.6, y - 1, c.Z - h - 0.6), V(c.X + h + 0.6, y + 1, c.Z + h + 0.6), false)
		end
	end
end

-- Hanger rods from a soffit at y down to a point (a deck's edge, a chute's side): a rod and its two plates.
function Works:hanger(top: number, at: Vector3)
	local V = Vector3.new
	self:bar("Hanger", "rust", V(at.X, top, at.Z), at, 0.5, 0.5)
	self:block("HangerPlate", "rust", V(at.X - 0.9, top - 0.5, at.Z - 0.9), V(at.X + 0.9, top, at.Z + 0.9), false)
end

-- A pipe bridge hung under the raft (and into the wall at wallX): a grating deck, cross beams, hangers up to the
-- raft's underside, and the pipes it was there for, under the deck along its length.
function Works:pipeBridge(name: string, stand, soffit: number, wallX: number, hangFrom: number)
	local V = Vector3.new
	local floor = self:stand(name, "grating", stand)
	local c, half = stand.cf.Position, stand.size / 2
	local top = c.Y + half.Y
	local under = top - stand.size.Y
	local x0, x1, z0, z1 = c.X - half.X, c.X + half.X, c.Z - half.Z, c.Z + half.Z
	for _, z in { z0 + 1, z1 - 1 } do
		self:block("BridgeStringer", "steel", V(wallX, under - 3, z - 1), V(x1, under, z + 1))
	end
	for x = x0 + 8, x1, 16 do
		self:block("CrossBeam", "rust", V(x - 0.6, under - 2.4, z0), V(x + 0.6, under, z1))
		if x > hangFrom then
			for _, z in { z0 + 1, z1 - 1 } do
				self:hanger(soffit, V(x, under - 3, z))
			end
		end
	end
	-- the pipes, under the deck from the wall into the basement, turned down at the end
	for k, d in { 5, 3.4, 4.2 } do
		local z = z0 + 14 + k * 16
		local y = under - 3 - d / 2 - 0.4
		self:cylinder("Pipe", "rust", V(wallX, y, z), V(x1 + 6, y, z), d)
		self:cylinder("Pipe", "rust", V(x1 + 6 - d / 2, y + d / 2, z), V(x1 + 6 - d / 2, y - 60 - k * 20, z), d)
		for x = x0 + 10, x1, 24 do
			self:block("PipeSaddle", "rust", V(x - 0.4, y + d / 2 - 0.4, z - d / 2 - 0.3), V(x + 0.4, under - 3, z + d / 2 + 0.3), false)
		end
	end
	return floor
end

-- A chute out of the store, leaning down from its head under the raft into a bin: a steel trough (the stand, its
-- floor), low sides, hangers up to the raft along its length.
function Works:chute(name: string, stand, soffit: number)
	local V = Vector3.new
	local floor = self:stand(name, "sheet", stand)
	local cf, size = stand.cf, stand.size
	local look, right, up = cf.LookVector, cf.RightVector, cf.UpVector
	local half = size.Z / 2
	for _, s in { -1, 1 } do
		local off = right * (s * (size.X / 2 + 0.4)) + up * 1.2
		self:part("ChuteSide", "rust", cf * CFrame.new(s * (size.X / 2 + 0.4), 1.2, 0), V(0.8, 4.4, size.Z))
		for k = -half + 6, half - 4, 22 do
			local at = cf.Position + look * k + off + up * 2.2
			self:hanger(soffit, at)
		end
	end
	-- the ribs under the trough
	for k = -half + 4, half - 2, 8 do
		self:part("ChuteRib", "rust", cf * CFrame.new(0, -size.Y / 2 - 0.5, k), V(size.X + 1.6, 1, 0.8), false)
	end
	-- the chute's head: the drop out of the store's floor above, cut open where it is run
	local headAt = cf.Position - look * half
	self:block("ChuteHead", "steel", V(headAt.X - size.X / 2 - 1, headAt.Y + 12, headAt.Z - 6), V(headAt.X + size.X / 2 + 1, soffit, headAt.Z + 2))
	return floor
end

-- A row of bins: their grating deck (the stand) over the hoppers' mouths, the hoppers in stepped courses under it,
-- an outlet under each, the frame on columns down into the haze, and a tie across to a caisson.
function Works:bins(name: string, stand, count: number, tieTo: Vector3?, hung: boolean?)
	local V = Vector3.new
	local floor = self:stand(name, "grating", stand)
	local c, half = stand.cf.Position, stand.size / 2
	local top = c.Y + half.Y
	local under = top - stand.size.Y
	local x0, x1, z0, z1 = c.X - half.X, c.X + half.X, c.Z - half.Z, c.Z + half.Z
	local w = (x1 - x0) / count
	for i = 0, count - 1 do
		local bx = x0 + w * (i + 0.5)
		for k, shrink in { 0.1, 0.3, 0.5 } do
			local hw, hd = w / 2 * (1 - shrink), half.Z * (1 - shrink)
			local y = under - (k - 1) * 7
			self:block("Hopper", "steel", V(bx - hw, y - 7, c.Z - hd), V(bx + hw, y, c.Z + hd))
		end
		self:block("Outlet", "rust", V(bx - 2, under - 27, c.Z - 2), V(bx + 2, under - 21, c.Z + 2))
		self:block("HopperRim", "rust", V(bx - w / 2 + 0.4, under - 1.4, z0), V(bx + w / 2 - 0.4, under, z1), false)
	end
	for _, x in { x0, x1 } do
		if not hung then
			for _, z in { z0, z1 } do
				self:block("BinColumn", "steel", V(x - 1.5, Works.FLOOR, z - 1.5), V(x + 1.5, under, z + 1.5))
			end
		end
		self:block("BinGirder", "steel", V(x - 1.2, under - 4, z0), V(x + 1.2, under, z1))
	end
	if tieTo then
		self:ibeam(V(x0, under - 2, tieTo.Z), V(tieTo.X, under - 2, tieTo.Z), 4, 2.4, "steel")
	end
	return floor
end

-- An inclined belt conveyor: the belt (the stand), its stringers, the troughing idlers under it, the return belt,
-- and bents down from it at the given distances along (each to footY, or into the haze).
function Works:conveyor(name: string, stand, bents: { { number } })
	local V = Vector3.new
	local belt = self:stand(name, "soot", stand)
	local cf, size = stand.cf, stand.size
	local look, right, up = cf.LookVector, cf.RightVector, cf.UpVector
	local half = size.Z / 2
	for _, s in { -1, 1 } do
		self:part("Stringer", "steel", cf * CFrame.new(s * (size.X / 2 + 0.5), -0.6, 0), V(1, 2.6, size.Z))
	end
	self:part("ReturnBelt", "soot", cf * CFrame.new(0, -3.2, 0), V(size.X - 1, 0.3, size.Z - 2), false)
	for k = -half + 3, half - 2, 10 do
		local idler = self:part("Idler", "steel", cf * CFrame.new(0, -size.Y / 2 - 0.5, k) * CFrame.Angles(0, 0, 0), V(size.X + 0.6, 0.9, 0.9), false)
		idler.CastShadow = false
	end
	for i, b in bents do
		local at = cf.Position + look * (b[1] - half) - up * (size.Y / 2 + 1)
		for _, s in { -1, 1 } do
			local leg = at + right * (s * (size.X / 2 + 0.5))
			self:block("BentLeg", "steel", V(leg.X - 0.8, b[2], leg.Z - 0.8), V(leg.X + 0.8, leg.Y + 1, leg.Z + 0.8))
			if i == 1 and s == 1 then -- a lamp on the first bent, lighting the belt
				self:lamp(leg + right * 2.2 - Vector3.yAxis * 8, 32, nil, leg + right * 0.8 - Vector3.yAxis * 8)
			end
		end
		self:block("BentHead", "steel", V(at.X - size.X / 2 - 1.3, at.Y - 1, at.Z - 0.9), V(at.X + size.X / 2 + 1.3, at.Y + 0.6, at.Z + 0.9))
	end
	-- the head and tail drums
	for _, k in { -half, half } do
		local drum = self:part("Drum", "rust", cf * CFrame.new(0, -1.6, k) * CFrame.Angles(0, 0, math.rad(90)), V(size.X + 1, 3.4, 3.4))
		drum.Shape = Enum.PartType.Cylinder
	end
	return belt
end

-- Hopper rims under the quay's front: the grating over the hoppers (the stand), the hoppers under it, and the
-- brackets back to the quay's front face at wallZ and its underside at quayUnder.
function Works:hopperRims(name: string, stand, wallZ: number, quayUnder: number, count: number)
	local V = Vector3.new
	local floor = self:bins(name, stand, count, nil, true) -- (hung from the quay's front, not stood on the pit's floor)
	local c, half = stand.cf.Position, stand.size / 2
	local top = c.Y + half.Y
	local under = top - stand.size.Y
	local x0, x1, z1 = c.X - half.X, c.X + half.X, c.Z + half.Z
	-- the header it hangs from: up to the quay's underside only at its two ends, a beam under the deck's level between,
	-- so from the quay's edge the look down past the hoppers is open
	self:block("QuayHeader", "steel", V(x0 - 2, under - 4, z1), V(x1 + 2, under, wallZ))
	for _, x in { x0 - 2, x1 - 4 } do
		self:block("HeaderHanger", "steel", V(x, under, z1), V(x + 6, quayUnder, wallZ))
	end
	-- knee braces under the deck, back to the header
	for x = x0 + 4, x1 - 2, 18 do
		self:bar("Strut", "rust", V(x, under - 0.5, c.Z - half.Z + 8), V(x, under - 4, z1 + 1), 0.8, 0.8, false)
	end
	return floor
end

-- The stock bridge: a deck bridge from the store's raft to the right wall, its lengths of deck (the stands) on
-- cross girders between two deep plate girders, seats at each end.
function Works:stockBridge(names: { string }, stands, x0: number, x1: number)
	local V = Vector3.new
	local first = stands[names[1]]
	local c, half = first.cf.Position, first.size / 2
	local top = c.Y + half.Y
	local under = top - first.size.Y
	local z0, z1 = c.Z - half.Z, c.Z + half.Z
	for _, name in names do
		self:stand(name, "chequer", stands[name])
	end
	for _, z in { z0 + 2, z1 - 2 } do
		self:block("PlateGirder", "steel", V(x0, under - 14, z - 0.8), V(x1, under, z + 0.8))
		self:block("GirderFlange", "steel", V(x0, under - 15, z - 2), V(x1, under - 14, z + 2))
		self:block("GirderFlange", "rust", V(x0, under - 0.8, z - 2), V(x1, under, z + 2), false)
		for x = x0 + 10, x1 - 4, 12 do
			self:block("Stiffener", "steel", V(x - 0.3, under - 14, z - 1.8), V(x + 0.3, under, z + 1.8), false).CastShadow = false
		end
	end
	for x = x0 + 4, x1 - 2, 20 do
		self:block("CrossGirder", "rust", V(x - 0.7, under - 6, z0 + 2), V(x + 0.7, under, z1 - 2))
	end
	self:block("BridgeSeat", "concrete", V(x1 - 8, under - 19, z0 - 2), V(x1, under - 15, z1 + 2))
	self:block("BridgeSeat", "concrete", V(x0 - 0.2, under - 19, z0 - 2), V(x0 + 6, under - 15, z1 + 2))
end

-- A post on the edge of a deck with an arm out over it, its eye the hold (at: the hold; deckTop and edgeZ where the
-- post stands: dir, the way the arm reaches, -1 or 1 along z).
function Works:edgeDavit(at: Vector3, deckTop: number, edgeZ: number, dir: number, postX: number?)
	local V = Vector3.new
	local z = edgeZ - dir * 0.8
	local x = postX or at.X -- (the post stood aside from where the way goes off, the arm out across to the eye)
	self:block("DavitPost", "rust", V(x - 0.6, deckTop, z - 0.6), V(x + 0.6, at.Y + 3, z + 0.6))
	self:bar("DavitArm", "rust", V(x, at.Y + 2, z), V(at.X, at.Y + 2, at.Z), 1, 1.4)
	self:block("DavitFoot", "rust", V(x - 1.4, deckTop, z - 1.4), V(x + 1.4, deckTop + 0.6, z + 1.4), false)
end

-- A floor between columns that go down into the haze (a platform, a valve floor): the slab (the stand), an edge
-- beam all round, columns every step at its corners and along its long sides.
-- seat: "columns" (the default), or "piers": a few bearing walls of real thickness across the floor, down into the haze
-- (at the distances along given in piers), or "brackets": nothing under it, held by what it is built against.
function Works:platform(name: string, stand, look: string, step: number, seat: string?, piers: { number }?)
	local V = Vector3.new
	local floor = self:stand(name, look, stand)
	local c, half = stand.cf.Position, stand.size / 2
	local top = c.Y + half.Y
	local under = top - stand.size.Y
	local x0, x1, z0, z1 = c.X - half.X, c.X + half.X, c.Z - half.Z, c.Z + half.Z
	self:block("EdgeBeam", "steel", V(x0, under - 3, z0), V(x0 + 1.4, under, z1))
	self:block("EdgeBeam", "steel", V(x1 - 1.4, under - 3, z0), V(x1, under, z1))
	self:block("EdgeBeam", "steel", V(x0, under - 3, z0), V(x1, under, z0 + 1.4))
	self:block("EdgeBeam", "steel", V(x0, under - 3, z1 - 1.4), V(x1, under, z1))
	local along = if half.X > half.Z then "x" else "z"
	local a, b = if along == "x" then x0 else z0, if along == "x" then x1 else z1
	if seat == "piers" then
		-- piers of real thickness under the middle of the floor, as the store's caissons are: a shaft into the haze, a
		-- splayed head under a cross girder the length of the floor's width, banded where each lift of it was poured
		local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
		for _, s in piers or {} do
			local px, pz = if along == "x" then s else cx, if along == "x" then cz else s
			self:block("Pier", "wall", V(px - 6, Works.FLOOR, pz - 6), V(px + 6, under - 11, pz + 6))
			self:block("PierHead", "concrete", V(px - 9, under - 11, pz - 9), V(px + 9, under - 5, pz + 9))
			if along == "x" then
				self:block("CrossGirder", "steel", V(s - 1.5, under - 5, z0), V(s + 1.5, under - 3, z1))
			else
				self:block("CrossGirder", "steel", V(x0, under - 5, s - 1.5), V(x1, under - 3, s + 1.5))
			end
			for y = under - 60, -1300, -54 do
				self:block("PierBand", "concrete", V(px - 6.6, y - 1, pz - 6.6), V(px + 6.6, y + 1, pz + 6.6), false)
			end
		end
		return floor
	elseif seat == "brackets" then
		return floor
	end
	local n = math.max(1, math.floor((b - a) / step + 0.5))
	for i = 0, n do
		local s = a + (b - a) * i / n
		for _, o in (if along == "x" then { z0 + 1, z1 - 1 } else { x0 + 1, x1 - 1 }) do
			local x, z = if along == "x" then s else o, if along == "x" then o else s
			x = math.clamp(x, x0 + 1.4, x1 - 1.4)
			z = math.clamp(z, z0 + 1.4, z1 - 1.4)
			self:block("Column", "steel", V(x - 1.4, Works.FLOOR, z - 1.4), V(x + 1.4, under - 3, z + 1.4))
		end
	end
	return floor
end

-- A bank of stock lifts: corner posts from the haze up to their head, a crosshead across a shaft here and there (the
-- holds hang from them), and in it the cars stopped where they stopped and a landing between the posts.
function Works:liftPosts(xs: { number }, zs: { number }, top: number)
	local V = Vector3.new
	for _, x in xs do
		for _, z in zs do
			self:block("LiftPost", "steel", V(x - 1.5, Works.FLOOR, z - 1.5), V(x + 1.5, top, z + 1.5))
			self:block("GuideShoe", "rust", V(x - 2, Works.FLOOR, z - 0.4), V(x + 2, top - 2, z + 0.4), false)
		end
		self:block("LiftHead", "steel", V(x - 1.5, top, zs[1] - 1.5), V(x + 1.5, top + 3, zs[#zs] + 1.5))
	end
	for _, z in zs do
		self:block("LiftHead", "steel", V(xs[1] - 1.5, top, z - 1.5), V(xs[#xs] + 1.5, top + 2, z + 1.5))
	end
end

function Works:crosshead(y: number, z: number, x0: number, x1: number)
	local V = Vector3.new
	self:block("Crosshead", "steel", V(x0, y - 1, z - 1), V(x1, y + 1.4, z + 1))
end

-- A car stopped in its shaft: the roof (the stand), the car's sides under it, its sling up to the ropes.
function Works:liftCar(name: string, stand, deep: number, head: number)
	local V = Vector3.new
	local roof = self:stand(name, "chequer", stand)
	local c, half = stand.cf.Position, stand.size / 2
	local top = c.Y + half.Y
	local under = top - stand.size.Y
	local x0, x1, z0, z1 = c.X - half.X, c.X + half.X, c.Z - half.Z, c.Z + half.Z
	self:block("CarFloor", "steel", V(x0, under - deep - 1, z0), V(x1, under - deep, z1))
	for _, x in { x0 + 0.3, x1 - 0.3 } do
		self:block("CarSide", "rust", V(x - 0.3, under - deep, z0), V(x + 0.3, under, z1))
	end
	-- the car's indicator on each side, still lit: it is waiting to be called
	for _, s in { -1, 1 } do
		local x = if s < 0 then x0 else x1
		self:red(self:block("CarIndicator", "glass", V(x, under - 3, c.Z - 0.8), V(x + s * 0.2, under - 2.2, c.Z + 0.8), false))
	end
	for _, z in { z0 + 0.3, z1 - 0.3 } do
		self:block("CarSide", "rust", V(x0, under - deep, z - 0.3), V(x1, under - deep * 0.4, z + 0.3))
		self:block("CarGate", "soot", V(x0 + 1, under - deep * 0.4, z - 0.2), V(x1 - 1, under - 1, z + 0.2), false)
	end
	-- the ropes up to the head, from a sling beam over the roof's middle
	self:block("SlingBeam", "rust", V(x0, top, c.Z - 0.6), V(x1, top + 1, c.Z + 0.6), false)
	for _, x in { c.X - 3, c.X + 3 } do
		self:bar("LiftRope", "soot", V(x, top + 1, c.Z), V(x, head, c.Z), 0.35, 0.35, false)
	end
	return roof
end

-- The coolant main down the wall: two great pipes side by side on the slope, a catwalk riding on them (the stand),
-- flanges at every joint, clamps back to the wall, a rail on the open side.
function Works:main(name: string, stand, wallX: number, side: number)
	local V = Vector3.new
	local walk = self:stand(name, "grating", stand)
	local cf, size = stand.cf, stand.size
	local look, right, up = cf.LookVector, cf.RightVector, cf.UpVector
	local half = size.Z / 2
	local d = 6.4
	for _, s in { -1, 1 } do
		local off = right * (s * 3.3) - up * (size.Y / 2 + d / 2)
		local a, b = cf.Position - look * (half + 6) + off, cf.Position + look * (half + 4) + off
		self:cylinder("CoolantMain", "steel", a, b, d)
		for k = -half + 4, half, 24 do
			local at = cf.Position + look * k + off
			self:part("Flange", "rust", CFrame.lookAlong(at, look) * CFrame.Angles(0, math.rad(90), 0) , V(1.2, d + 1.4, d + 1.4), false).Shape = Enum.PartType.Cylinder
		end
	end
	for k = -half + 10, half - 4, 30 do
		local at = cf.Position + look * k - up * (size.Y / 2 + d / 2)
		local edge = at.X + side * 6.6
		self:block("MainClamp", "rust", V(math.min(edge, wallX), at.Y - 1.2, at.Z - 1.2), V(math.max(edge, wallX), at.Y + 1.2, at.Z + 1.2))
		self:part("ClampBand", "rust", CFrame.lookAlong(at, look), V(14, d + 1, 0.8), false)
	end
	local rail = cf.Position + right * (-side * (size.X / 2 - 0.4)) + up * (size.Y / 2)
	self:railing(rail - look * (half - 1), rail + look * (half - 1))
	return walk
end

-- The pump house: built into the near wall at wallZ, its floor (the stand) on corbels into the wall and columns at
-- its open front, the pumps along the back on their plinths, each piped into the wall, the mains along the wall over
-- them, and the lintel of the house's front cut along the wall face.
function Works:pumpHouse(name: string, stand, wallZ: number, pumps: { number }, feet: { [number]: number }?)
	local V = Vector3.new
	local floor = self:stand(name, "cast", stand)
	local c, half = stand.cf.Position, stand.size / 2
	local top = c.Y + half.Y
	local under = top - stand.size.Y
	local x0, x1, z1 = c.X - half.X, c.X + half.X, c.Z + half.Z
	for x = x0 + 12, x1 - 6, 48 do
		self:block("Corbel", "concrete", V(x - 3, under - 10, wallZ), V(x + 3, under, wallZ + 24))
		-- (a column that comes down on something on its way, a stack's deck, stands on it)
		self:block("FrontColumn", "concrete", V(x - 2.5, feet and feet[x] or Works.FLOOR, z1 - 6), V(x + 2.5, under, z1 - 1))
	end
	self:block("FloorEdge", "concrete", V(x0, under - 4, z1 - 3), V(x1, under, z1))
	self:block("Kerb", "concrete", V(x0, top, z1 - 0.8), V(x1, top + 0.4, z1), false)
	for _, x in pumps do
		self:block("PumpPlinth", "concrete", V(x - 6, top, wallZ + 3), V(x + 6, top + 1.4, wallZ + 17))
		local body = self:cylinder("PumpCasing", "steel", V(x, top + 1.4, wallZ + 10), V(x, top + 11, wallZ + 10), 10)
		body.CastShadow = true
		self:cylinder("PumpMotor", "rust", V(x, top + 11, wallZ + 10), V(x, top + 17, wallZ + 10), 6.4)
		self:block("MotorCap", "soot", V(x - 2, top + 17, wallZ + 8), V(x + 2, top + 18, wallZ + 12), false)
		self:cylinder("Discharge", "rust", V(x, top + 6, wallZ + 5), V(x, top + 6, wallZ), 3.6)
		self:cylinder("Suction", "rust", V(x + 5, top + 4, wallZ + 10), V(x + 9, top + 4, wallZ + 10), 3)
		self:cylinder("ValveWheel", "redsteel", V(x - 5.6, top + 8, wallZ + 14), V(x - 5.6, top + 8, wallZ + 14.6), 3.4, false)
	end
	-- the mains along the wall over the pumps, and the lintel
	for _, p in { { top + 26, 5, 3.4 }, { top + 33, 3.6, 2.4 } } do
		self:cylinder("WallMain", "steel", V(x0, p[1], wallZ + p[3]), V(x1, p[1], wallZ + p[3]), p[2] * 2 - 2)
	end
	for x = x0 + 20, x1, 40 do
		self:block("MainBracket", "rust", V(x - 0.6, top + 22, wallZ), V(x + 0.6, top + 24, wallZ + 6))
	end
	self:block("Lintel", "concrete", V(x0, top + 40, wallZ), V(x1, top + 44, wallZ + 4))
	self:block("HouseBack", "dark", V(x0 + 4, top + 1, wallZ), V(x1 - 4, top + 40, wallZ + 0.1), false)
	return floor
end

return Works
