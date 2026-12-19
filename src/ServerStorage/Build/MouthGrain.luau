-- The fine grain of stages 2 and 3 of the Mouth, after a first look as a player: the faces and floors that read as
-- blank masses or as plain plates. Called by Build/Proof at the end of its second pass (works.dressing is on, so the
-- keep and the sight still take out anything in a flight or a look), on its own random stream, after the wires and
-- the drapes have found what they hang from, so nothing already placed moves.
--
-- What it adds, each piece on what holds it:
--   the raft's face over the cable gallery: the store's basement, pilasters at its bays, a string course, its windows;
--   the caissons where the third stage passes them: their bands on down into the haze, arrises, and on the one that
--   comes up through the drive floor the conduits clamped to it, a junction box, a guard band and a lamp;
--   the drive floor: switch cubicles against the vaults, a bed where a machine was taken out, cable trenches, drums,
--   the last stock from dispatch by the loading house;
--   the loading house's pilasters; the pump hall's machines' bands, doors and motors' flanges and fins;
--   seams and lanes on the wide decks (the pipe bridge, the bins, the cable gallery), the bins' hatches.
local Works = require(script.Parent.Works)

local V = Vector3.new

return function(works, W, floorKeep)
	local saved = works.random
	works.random = Random.new(2412)
	local r = works.random
	local DRIVE = W.DRIVE

	-- dressing that blocks nothing and casts no shadow
	local function put(name: string, look: string, a: Vector3, b: Vector3): Part
		local part = works:block(name, look, a, b, false)
		part.CastShadow = false
		return part
	end
	local function glow(name: string, a: Vector3, b: Vector3, dim: number)
		local part = put(name, "glass", a, b)
		part.Material = Enum.Material.Neon
		part.Color = Works.LAMP:Lerp(Color3.new(0, 0, 0), dim)
		return part
	end

	--------------------------------------------------------------------------------------------------------------
	-- The raft's face over the cable gallery (x -181.7 is the face of its edge plate): the store's basement
	do
		local x = -181.7
		for z = 24, 456, 48 do
			put("RaftPilaster", "concrete", V(x - 1.6, -281, z - 1.3), V(x, -226, z + 1.3))
		end
		put("RaftCourse", "concrete", V(x - 1.2, -241.4, 0), V(x, -239.6, 462.5))
		put("RaftCourse", "concrete", V(x - 1.2, -274, 0), V(x, -272.6, 462.5))
		for z = 24, 408, 48 do
			local mid = z + 24
			local w = r:NextNumber(18, 30)
			if r:NextNumber() < 0.25 then
				glow("BasementWindow", V(x - 0.2, -262, mid - w / 2), V(x, -256, mid + w / 2), 0.55)
			else
				put("BasementOpening", "dark", V(x - 0.2, -264, mid - w / 2), V(x, -254, mid + w / 2))
			end
			put("Sill", "concrete", V(x - 0.9, -265, mid - w / 2 - 0.6), V(x, -264, mid + w / 2 + 0.6))
		end
	end

	--------------------------------------------------------------------------------------------------------------
	-- The caissons the third stage goes down past (the line at x -56): bands on down, arrises
	for _, z in { 72, 216, 408 } do
		local x0, x1, z0, z1 = -64, -48, z - 8, z + 8
		for y = -752, -1292, -54 do
			if not (z == 408 and y < DRIVE - 6 and y > DRIVE - 70) then
				put("CaissonBand", "concrete", V(x0 - 0.6, y - 1, z0 - 0.6), V(x1 + 0.6, y + 1, z1 + 0.6))
			end
		end
		for _, cx in { x0, x1 } do
			for _, cz in { z0, z1 } do
				put("Arris", "concrete", V(cx - 0.5, -1300, cz - 0.5), V(cx + 0.5, -300, cz + 0.5))
			end
		end
	end
	-- the one that comes up through the drive floor, by the desk: the conduits up its face, clamped at its bands,
	-- the junction box they come out of, the guard band painted round its foot, a lamp on a bracket
	do
		local face = 416
		for _, x in { -60, -52 } do
			local pipe = works:cylinder("Conduit", "steel", V(x, DRIVE, face + 1.3), V(x, -300, face + 1.3), 2.4, false)
			pipe.CastShadow = false
		end
		for y = -914, -320, 54 do
			put("ConduitClamp", "rust", V(-62.4, y - 0.7, face), V(-49.6, y + 0.7, face + 2.9))
		end
		put("JunctionBox", "steel", V(-63, DRIVE + 4, face), V(-49, DRIVE + 13, face + 3.2))
		put("BoxLid", "soot", V(-62.4, DRIVE + 4.6, face + 3.2), V(-49.6, DRIVE + 12.4, face + 3.4))
		put("GuardBand", "red", V(-64.3, DRIVE, 399.7), V(-47.7, DRIVE + 4, 416.3))
		works:lamp(V(-56, -898, 423), 40, nil, V(-56, -898, 416))
	end

	--------------------------------------------------------------------------------------------------------------
	-- The drive floor, furnished as the Works' floor it is
	local keep = works.keep
	works.keep = floorKeep
	-- switch cubicles against the vaults' face, their louvres and their lamps
	for z = 376, 424, 12 do
		if not works:blocked(CFrame.new(-156, DRIVE + 5, z + 5), V(7, 10, 10), 2) then
			works:block("Cubicle", "steel", V(-159.6, DRIVE, z), V(-153, DRIVE + 10, z + 10.6))
			put("CubicleFace", "soot", V(-153, DRIVE + 1, z + 0.8), V(-152.8, DRIVE + 9, z + 9.8))
			put("Louvre", "dark", V(-152.8, DRIVE + 6.5, z + 2), V(-152.6, DRIVE + 8.4, z + 8.6))
			works:red(glow("CubicleLamp", V(-152.8, DRIVE + 4.4, z + 3), V(-152.6, DRIVE + 5.2, z + 3.8), 0.4 + r:NextNumber() * 0.3)) -- (live)
		end
	end
	-- the bed a machine was taken out of: its plinth, the holding-down bolts, the oil where it stood
	if not works:blocked(CFrame.new(-124, DRIVE + 0.5, 405), V(24, 1, 26), 2) then
		works:block("EmptyBed", "concrete", V(-136, DRIVE, 392), V(-112, DRIVE + 1, 418))
		put("OilStain", "soot", V(-132, DRIVE + 1, 397), V(-117, DRIVE + 1.04, 412))
		for _, x in { -132, -124, -116 } do
			for _, z in { 396, 414 } do
				put("HoldingBolt", "rust", V(x - 0.4, DRIVE + 1, z - 0.4), V(x + 0.4, DRIVE + 2.4, z + 0.4))
			end
		end
	end
	-- the cable trenches: from the switchboards along the house, and up to the motors; covers on a dark trench
	local function trench(a: Vector3, b: Vector3)
		local along = (b - a)
		local n = math.floor(along.Magnitude / 8)
		local u = along.Unit
		local side = V(-u.Z, 0, u.X) * 2.6
		put("Trench", "dark", (a - side):Min(b + side) + V(0, 0, 0), (a + side):Max(b - side) + V(0, 0.02, 0))
		for i = 0, n - 1 do
			local p0, p1 = a + u * (i * 8 + 0.3), a + u * (i * 8 + 7.7)
			put("TrenchCover", "steel", (p0 - side * 0.95):Min(p1 + side * 0.95), (p0 + side * 0.95):Max(p1 - side * 0.95) + V(0, 0.18, 0))
		end
	end
	trench(V(-150, DRIVE, 452), V(-14, DRIVE, 452))
	trench(V(-14, DRIVE, 444), V(-14, DRIVE, 372))
	-- drums by the switchboards' west end
	for _, p in { { -150, 448 }, { -146.6, 449.2 }, { -149, 444.6 }, { -144.6, 445.4 } } do
		local at = V(p[1], DRIVE, p[2])
		if not works:blocked(CFrame.new(at + V(0, 2, 0)), V(3, 4, 3), 1) then
			local drum = works:cylinder("Drum", if r:NextNumber() < 0.5 then "rust" else "steel", at, at + V(0, 3.8, 0), 2.8)
			drum.CastShadow = false
		end
	end
	-- the last stock from dispatch, set down by the loading house and never sent up
	for _, pile in { { "girders", V(86, DRIVE, 438), 0 }, { "plate", V(84, DRIVE, 404), 0.15 }, { "coil", V(90, DRIVE, 372), 0 } } do
		if not works:blocked(CFrame.new(pile[2] + V(0, 3, 0)) * CFrame.Angles(0, pile[3], 0), V(11, 6, 18), 3) then
			works:stock(pile[1], pile[2], pile[3])
		end
	end
	works.keep = keep

	-- The loading house's east face (toward the bus bridge): pilasters and a string course, a shuttered hatch
	for _, z in { 276, 297, 318 } do
		put("HousePilaster", "concrete", V(104, DRIVE, z - 1.2), V(105.2, -858, z + 1.2))
	end
	put("HouseCourse", "concrete", V(104, -884, 264), V(105, -882.6, 330))
	put("HouseHatch", "rust", V(104, -906, 282), V(104.3, -894, 292))
	put("HouseVent", "dark", V(104, -870, 302), V(104.2, -866, 314))

	--------------------------------------------------------------------------------------------------------------
	-- The pump hall's machines (as MouthDeep places them): a band round the casing, an inspection hatch on its side
	-- to the well, a nameplate; on the motors a flange ring, cooling fins and a terminal box
	for _, m in { { 240, 264, -718, true }, { 300, 264, -724 }, { 244, 386, -722 }, { 300, 386, -726 }, { 244, 470, -724 }, { 300, 470, -720 } } do
		local x0, z0, top = m[1], m[2], m[3]
		local x1, z1 = x0 + 46, z0 + 36
		local xc, zc = (x0 + x1) / 2, (z0 + z1) / 2
		local band = works:cylinder("CasingBand", "rust", V(xc, top - 30, zc), V(xc, top - 28.8, zc), 35, false)
		band.CastShadow = false
		put("HatchFrame", "rust", V(xc - 17.6, top - 27, zc - 4.2), V(xc - 16.4, top - 17, zc + 4.2))
		put("Hatch", "soot", V(xc - 17.8, top - 26, zc - 3.4), V(xc - 17.6, top - 18, zc + 3.4))
		put("Nameplate", "lip", V(xc - 17.4, top - 16, zc - 2), V(xc - 17.1, top - 14, zc + 2))
		if not m[4] then
			local cx = (x0 + x1) / 2
			local ring = works:cylinder("MotorFlange", "steel", V(cx, top, zc), V(cx, top + 1.6, zc), 30, false)
			ring.CastShadow = false
			for k = 1, 3 do
				local fin = works:cylinder("MotorFin", "rust", V(cx, top + 2 + k * 3, zc), V(cx, top + 2.8 + k * 3, zc), 27.4, false)
				fin.CastShadow = false
			end
			put("TerminalBox", "steel", V(cx - 15.5, top + 4, zc - 3), V(cx - 12, top + 10, zc + 3))
		end
	end

	--------------------------------------------------------------------------------------------------------------
	-- The wide decks: plate seams and a painted walkway, so they read as plates laid on beams, not one cast face
	local S = W.stands
	local function seams(stand, step: number, laneAt: number?)
		local c, half = stand.cf.Position, stand.size / 2
		local top = c.Y + half.Y
		local x0, x1, z0, z1 = c.X - half.X, c.X + half.X, c.Z - half.Z, c.Z + half.Z
		for x = x0 + step, x1 - 2, step do
			put("PlateSeam", "soot", V(x - 0.15, top, z0 + 0.6), V(x + 0.15, top + 0.04, z1 - 0.6))
		end
		if laneAt then
			put("Lane", "lip", V(x0 + 1, top, laneAt - 0.5), V(x1 - 1, top + 0.05, laneAt + 0.5))
		end
	end
	seams(S.PipeBridge, 14, 377)
	seams(S.Bins, 13, nil)
	seams(S.CableGallery, 12.5, 452)
	-- the bins' hatches, where the stock was dropped in
	for _, x in { -150, -124 } do
		local top = -398
		put("HatchRim", "rust", V(x - 5, top, 190), V(x + 5, top + 0.4, 200))
		put("Hatch", "dark", V(x - 4, top + 0.4, 191), V(x + 4, top + 0.44, 199))
	end

	--------------------------------------------------------------------------------------------------------------
	-- The store's basement over the pipe bridge (way E): bays, not a plaza. A pipe trench across, two sumps, stock set
	-- down and left, a low ceiling of beams hung from the raft with the services run on them, pipes on the pit's wall
	do
		local b = S.PipeBridge
		local top = b.cf.Y + b.size.Y / 2
		local raftUnder = Works.STORE.top - Works.STORE.levels * Works.STORE.storey - 54
		trench(V(-214, top, 352), V(-126, top, 352))
		for _, p in { V(-196, top, 404), V(-140, top, 404) } do
			put("SumpCurb", "concrete", p - V(3.6, 0, 3.6), p + V(3.6, 0.7, 3.6))
			put("SumpGrate", "dark", p - V(2.8, -0.7, 2.8), p + V(2.8, 0.74, 2.8))
		end
		works.keep = floorKeep
		for _, pile in { { "coil", V(-202, top, 372), 0 }, { "plate", V(-150, top, 418), 0.1 } } do
			if not works:blocked(CFrame.new(pile[2] + V(0, 3, 0)) * CFrame.Angles(0, pile[3], 0), V(11, 6, 18), 3) then
				works:stock(pile[1], pile[2], pile[3])
			end
		end
		works.keep = keep
		-- the ceiling: beams across on rods from the raft, the services along them
		local low = top + 26
		for _, z in { 346, 378, 410 } do
			put("CeilingBeam", "rust", V(-178, low, z - 0.8), V(-122, low + 2.4, z + 0.8))
			for _, x in { -176, -124 } do
				put("CeilingRod", "rust", V(x - 0.3, low + 2.4, z - 0.3), V(x + 0.3, raftUnder, z + 0.3))
			end
		end
		for k, x in { -170, -164, -158 } do
			local pipe = works:cylinder("ServicePipe", if k == 2 then "steel" else "rust", V(x, low - 1.6, 340), V(x, low - 1.6, 416), 2.8 + k * 0.3, false)
			pipe.CastShadow = false
		end
		put("CableTray", "steel", V(-140, low - 0.8, 340), V(-132, low, 416))
		-- the pit's wall: three pipes along it on brackets, a valve on one
		for k, y in { top + 22, top + 17, top + 12 } do
			local pipe = works:cylinder("WallPipe", "rust", V(-217.6, y, 332), V(-217.6, y, 424), 2.6 + k * 0.4, false)
			pipe.CastShadow = false
		end
		for z = 340, 420, 26 do
			put("PipeBracket", "steel", V(-220, top + 10, z - 0.5), V(-215.8, top + 24, z + 0.5))
		end
		works:cylinder("WallValve", "rust", V(-215.4, top + 17, 384), V(-214.6, top + 17, 384), 4, false)
	end

	works.random = saved
end
