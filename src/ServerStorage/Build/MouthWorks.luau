-- Builds stage 4 of the Mouth (Build/MouthWays): from the drive floor down to the intake floor, the Works proper, and
-- the pieces stage 3 gained when its long lowerings became moves (the hoist beam's walk, the lift bank's inspection
-- landings, the stock chute off the loading house, the deck chute in the pump hall). Called by Build/Proof in its
-- first pass, after stage 3; its own random stream, so the rest of the Mouth is placed as it was.
--
-- Under the drive floor the well opens out: the turbine hall cut back into the right wall, the settling basins under
-- the near wall, the bus bar cathedral under the switch house and on past the far wall. The Works floor closes the
-- well over most of its width at -1260; past its edge the well goes on down as the throat, to the intake floor and the
-- intake under it, where whatever the building draws from now lights the shaft red from below.
local Works = require(script.Parent.Works)

local V = Vector3.new

return function(works, W, ctx)
	local S, H = W.stands, W.holds
	local deep = Works.FLOOR
	local saved = works.random
	works.random = Random.new(1957)
	local r = works.random
	local pit = W.PIT

	local function root(part: Part): Part
		part:SetAttribute("Root", true)
		return part
	end
	local function glow(name: string, cf: CFrame, size: Vector3): Part
		return works:red(works:part(name, "glass", cf, size, false))
	end
	local function light(part: Part, range: number, brightness: number, red: boolean)
		local l = Instance.new("PointLight")
		l.Range, l.Brightness, l.Shadows = range, brightness, false
		l.Color = if red then Works.RED_LIGHT else Works.LAMP
		l.Parent = part
		return l
	end
	-- a point on a leaning stand's top, t from its first end (0) to its second (1); and its underside there
	local function on(s, t: number): Vector3
		local look, up = s.cf.LookVector, s.cf.UpVector
		return s.cf.Position + look * (s.size.Z * (t - 0.5)) + up * (s.size.Y / 2)
	end
	local function under(s, t: number): Vector3
		return on(s, t) - s.cf.UpVector * s.size.Y
	end
	local function top(s): number
		return s.cf.Y + s.size.Y / 2
	end
	local function corners(s)
		local c, h = s.cf.Position, s.size / 2
		return c.X - h.X, c.X + h.X, c.Z - h.Z, c.Z + h.Z
	end
	-- a chute or a walked pipe: the stand, its side lips, stringers under it
	local function chute(name: string, look: string, s)
		local part = works:stand(name, look, s)
		local cf, size = s.cf, s.size
		for _, side in { -1, 1 } do
			works:part("ChuteLip", "rust", cf * CFrame.new(side * (size.X / 2 + 0.3), 0.6, 0), V(0.6, size.Y + 1.2, size.Z), false)
			works:part("ChuteStringer", "steel", cf * CFrame.new(side * (size.X / 2 - 1), -size.Y / 2 - 1, 0), V(1, 2, size.Z))
		end
		return part
	end
	-- a chute hung at t from what is over it at topY: a yoke under it, a hanger up from each end of the yoke, clear of
	-- its sides (played: one hanger up through a chute's middle stopped whoever ran down it)
	local function hang(s, t: number, topY: number)
		local p = under(s, t)
		local right = Vector3.new(s.cf.RightVector.X, 0, s.cf.RightVector.Z).Unit
		local w = s.size.X / 2 + 1.4
		works:bar("ChuteYoke", "rust", p - right * (w + 0.5) - V(0, 1, 0), p + right * (w + 0.5) - V(0, 1, 0), 2, 1)
		for _, side in { -1, 1 } do
			local q = p + right * (side * w)
			works:block("ChuteHanger", "rust", V(q.X - 0.5, p.Y - 2, q.Z - 0.5), V(q.X + 0.5, topY, q.Z + 0.5))
		end
	end
	-- a flight of stairs: a ramp you walk (hidden), the steps you see, the stringers
	local function flight(name: string, s)
		works:stand(name, "grating", s, true)
		local cf, size = s.cf, s.size
		local look, up = cf.LookVector, cf.UpVector
		local n = math.floor(size.Z / 1.6)
		for i = 0, n - 1 do
			local at = cf.Position + look * (-size.Z / 2 + (i + 0.5) * size.Z / n) + up * (size.Y / 2)
			works:part("Step", "grating", CFrame.lookAlong(V(at.X, at.Y - 0.3, at.Z), V(look.X, 0, look.Z)), V(size.X, 0.5, 1.5), false)
		end
		for _, side in { -1, 1 } do
			local off = cf.RightVector * (side * (size.X / 2 + 0.3))
			works:bar("Stringer", "rust", on(s, 0) + off - up * 0.8, on(s, 1) + off - up * 0.8, 0.4, 1.6)
			works:railing(on(s, 0) + off, on(s, 1) + off)
		end
	end
	-- a leg from a point under something down to a floor
	local function leg(at: Vector3, floor: number, w: number?)
		local h = (w or 1.6) / 2
		works:block("Leg", "steel", V(at.X - h, floor, at.Z - h), V(at.X + h, at.Y, at.Z + h))
	end
	-- an insulator string hanging from at, n discs
	local function insulators(at: Vector3, n: number)
		for i = 0, n - 1 do
			local disc = works:part("InsulatorDisc", "lip", CFrame.new(at - V(0, 0.6 + i * 0.9, 0)) * CFrame.Angles(0, 0, math.rad(90)), V(0.35, 2.2, 2.2), false)
			disc.Shape = Enum.PartType.Cylinder
			disc.CastShadow = false
		end
		works:bar("StringRod", "soot", at, at - V(0, 0.6 + n * 0.9, 0), 0.25, 0.25, false)
	end
	-- a cut face's storey bands and ribs, for scale where it is seen (a, b on the face, normal out of it)
	local function bands(a: Vector3, b: Vector3, normal: Vector3, y0: number, y1: number)
		local along = V(b.X - a.X, 0, b.Z - a.Z)
		local mid = V((a.X + b.X) / 2, 0, (a.Z + b.Z) / 2)
		for y = y0 - 14, y1, -36 do
			works:part("StoreyBand", "concrete", CFrame.lookAlong(mid + V(0, y, 0) + normal * 0.6, -normal), V(along.Magnitude, 2.4, 1.2), false)
		end
		for k = -along.Magnitude / 2 + 20, along.Magnitude / 2 - 10, 60 do
			works:part("Rib", "concrete", CFrame.lookAlong(mid + along.Unit * k + V(0, (y0 + y1) / 2, 0) + normal * 1.4, -normal), V(4, y0 - y1, 2.8), false)
		end
	end

	------------------------------------------------------------------------------------------------------------------
	-- STAGE 3's new pieces
	do
		-- the hoist beam's walk off the feed tower's east face, over the deck: posts down to the deck, beams into the girt
		local s = S.TowerFoot
		works:stand("TowerFoot", "chequer", s)
		local x0, x1, z0, z1 = corners(s)
		local y = top(s) - s.size.Y
		for _, x in { x0 + 0.8, x1 - 0.8 } do
			for _, z in { z0 + 0.8, z1 - 0.8 } do
				works:block("WalkPost", "steel", V(x - 0.8, -770, z - 0.8), V(x + 0.8, y, z + 0.8))
			end
		end
		for _, z in { z0 + 2, z1 - 2 } do
			works:block("WalkBeam", "rust", V(Works.FEED.x1 + 3, y - 2, z - 0.7), V(x1, y, z + 0.7))
		end
		works:railing(V(x0 + 1, top(s), z1 - 0.4), V(x1 - 1, top(s), z1 - 0.4))
	end
	do
		-- a bank of stock lifts out from the loading house: the cars stopped each a little lower than the last, either
		-- row in turn, on their guide posts down into the haze; a crosshead over each row
		for i = 1, 5 do
			local s = S["LiftStep" .. i]
			works:stand("LiftStep" .. i, "steel", s)
			local x0, x1, z0, z1 = corners(s)
			local y = top(s) - s.size.Y
			works:block("CarFloor", "steel", V(x0, y - 10, z0), V(x1, y - 9, z1))
			for _, z in { z0 + 0.3, z1 - 0.3 } do
				works:block("CarSide", "rust", V(x0, y - 9, z - 0.3), V(x1, y - 3, z + 0.3), false)
			end
			local zc = (z0 + z1) / 2
			for _, x in { x0 - 0.6, x1 + 0.6 } do -- (on the car's sides, clear of the gaps it is jumped across)
				for _, z in { zc - 9, zc + 9 } do
					works:block("GuidePost", "steel", V(x - 0.6, deep, z - 0.6), V(x + 0.6, -760, z + 0.6))
				end
			end
			if i % 3 == 1 then -- (a stopped car's lamp, red: the lifts are the Lorn's)
				works:beacon(V(x1 - 1.5, top(s) + 0.7, (z0 + z1) / 2), 1.2 + i * 0.1)
			end
		end
		for _, z in { 291, 309, 260, 278 } do
			works:block("BankCrosshead", "rust", V(109, -760, z - 0.6), V(177, -757, z + 0.6))
		end
	end
	do
		-- the bank's stock chute, off the last car down to the drive floor, on two bents
		-- (hung from the bus bridge's cross girder where it passes under it, strutted to the floor's edge girder)
		local s = S.BankChute
		chute("BankChute", "sheet", s)
		hang(s, (164 - 146) / 74, -775.4)
		local p = under(s, 0.5)
		works:bar("ChuteStrut", "rust", p - V(0, 2, 0), V(103, -936, p.Z), 1.2, 1.2)
		p = under(s, 0.92)
		for _, side in { -1, 1 } do
			leg(p + s.cf.RightVector * (side * 4) - V(0, 2, 0), W.DRIVE, 1.2)
		end
	end
	do
		-- the stock chute off the loading house's roof to the drive floor: on two bents
		local s = S.LoadChute
		chute("LoadChute", "sheet", s)
		for _, t in { 0.45, 0.85 } do
			local p = under(s, t)
			for _, side in { -1, 1 } do
				leg(p + s.cf.RightVector * (side * 4) - V(0, 2, 0), W.DRIVE, 1.2)
			end
			works:block("BentHead", "rust", p + V(-5, -3, -0.6), p + V(5, -2, 0.6))
		end
	end
	do
		-- the deck chute off the pump's top deck, down to the hall's floor
		local s = S.DeckChute
		chute("DeckChute", "sheet", s)
		for _, t in { 0.5, 0.9 } do
			local p = under(s, t)
			for _, side in { -1, 1 } do
				leg(p + s.cf.RightVector * (side * 4) - V(0, 2, 0), -770, 1.2)
			end
			works:block("BentHead", "rust", p + V(-5, -3, -0.6), p + V(5, -2, 0.6))
		end
	end
	task.wait()

	------------------------------------------------------------------------------------------------------------------
	-- THE MASSES: the halls the well opens into, and the throat under the Works floor
	local TH = { x0 = pit.x1, x1 = 380, z0 = -180, z1 = 540, floor = -1126, roof = -900 }
	-- the turbine hall: its floor slab, back wall, roof, far end; the basins' back wall is its near end
	root(works:block("HallSlab", "wall", V(TH.x0, TH.floor - 20, TH.z0 - 20), V(TH.x1 + 20, TH.floor, TH.z1 + 20)))
	root(works:block("HallBack", "wall", V(TH.x1, TH.floor - 20, TH.z0 - 20), V(TH.x1 + 20, TH.roof + 20, TH.z1 + 20)))
	root(works:block("HallRoof", "wall", V(TH.x0, TH.roof, TH.z0 - 20), V(TH.x1 + 20, TH.roof + 20, TH.z1 + 20)))
	root(works:block("HallEnd", "wall", V(260, TH.floor, TH.z1), V(TH.x1, TH.roof, TH.z1 + 20)))
	-- the basins: under the near wall, their roof, back wall and west wall, their floor
	root(works:block("BasinRoof", "wall", V(-260, -1060, -220), V(TH.x0, -1040, -40)))
	root(works:block("BasinBack", "wall", V(-260, -1290, -220), V(TH.x1 + 20, -880, -180)))
	root(works:block("BasinWest", "wall", V(-260, -1290, -220), V(pit.x0, -1040, -100)))
	root(works:block("BasinFloor", "wall", V(pit.x0, -1290, -180), V(pit.x1, -1270, 0)))
	-- the cathedral: under the switch house and on past the far wall; its roof, back wall, west and east walls, its
	-- floor slab, and under the slab the switch house's foundation going on down (the throat's far face)
	local CATH = { floor = -1260, roof = -936, back = 700 }
	root(works:block("CathRoof", "wall", V(pit.x0, CATH.roof, 600), V(260, CATH.roof + 30, CATH.back + 40)))
	root(works:block("CathBack", "wall", V(pit.x0, -1290, CATH.back), V(260, CATH.roof, CATH.back + 40)))
	root(works:block("CathWest", "wall", V(pit.x0, -1290, pit.z1), V(-160, CATH.roof, CATH.back)))
	root(works:block("CathEastWall", "wall", V(pit.x1, -1290, 600), V(260, CATH.roof, CATH.back)))
	-- the rock between the turbine hall's far end and the cathedral (played: a slit of white sky showed past the
	-- hall's end from the hall floor, the HX2 walk and the vault gallery)
	root(works:block("HallEndRock", "wall", V(260, -1290, TH.z1 + 20), V(TH.x1 + 20, -880, 600)))
	root(works:block("CathSlab", "wall", V(-160, -1290, 470), V(pit.x1, CATH.floor - 6, CATH.back)))
	root(works:block("SwitchFoot", "wall", V(-160, deep, 470), V(pit.x1, -1290, 560)))
	-- the Works floor over the well, x up to the throat; the throat's west wall under its edge; the intake pump house
	-- on the floor at the edge (the throat's near landing is bracketed off its face)
	-- (its top is the floor seen from every ramp down the throat: wall-pale, it read as a white sheet)
	root(works:block("WorksFloor", "hallfloor", V(pit.x0, -1290, pit.z0), V(130, CATH.floor, 470)))
	root(works:block("ThroatWest", "wall", V(100, deep, pit.z0), V(130, -1290, 470)))
	root(works:block("PumpHouse", "wall", V(96, CATH.floor, 40), V(130, -1176, 184)))
	task.wait()
	-- the faces seen: the hall's back wall, the cathedral's back wall, the throat's walls
	bands(V(TH.x1, 0, TH.z0), V(TH.x1, 0, TH.z1), -Vector3.xAxis, TH.roof, TH.floor)
	bands(V(-160, 0, CATH.back), V(pit.x1, 0, CATH.back), -Vector3.zAxis, CATH.roof, CATH.floor)
	bands(V(130, 0, 0), V(130, 0, 470), Vector3.xAxis, -1290, -1700)
	for _, z in { 70, 110, 150 } do -- the pump house's windows, dark, one lit red
		local lit = z == 110
		local pane = works:part("PumpWindow", "glass", CFrame.new(130.1, -1200, z) * CFrame.Angles(0, math.rad(90), 0), V(20, 5, 0.2), false)
		if lit then
			works:red(pane)
		end
	end

	------------------------------------------------------------------------------------------------------------------
	-- (m) THE SUPPLY MAIN: the stair off the drive floor (Build/MouthDeep), the main down the vaults' face, the walk
	-- along the basins' front, the penstock into the hall
	do
		-- at the stair's foot the main's header valve, on the landing beside where the main goes over (what stops a
		-- slide down the stair)
		works:block("HeaderValve", "steel", V(-140.6, -1000, 226), V(-134, -995, 230))
		works:cylinder("ValveWheel", "redsteel", V(-137.3, -995, 228), V(-137.3, -994.4, 228), 4, false)
		local s = S.SupplyMain
		works:stand("SupplyMain", "sheet", s)
		local a, b = under(s, 0), under(s, 1)
		local look = s.cf.LookVector
		-- the main itself, the walk on its back, cut and capped where it meets the basins' valve house
		works:cylinder("SupplyPipe", "steel", a - V(0, 4.5, 0) - look * 14, b - V(0, 4.5, 0) + look * 6, 9)
		for t = 0.08, 0.95, 0.17 do
			local p = under(s, t) - V(0, 4.5, 0)
			works:part("PipeCollar", "rust", CFrame.lookAlong(p, look), V(10.4, 10.4, 1.2), false)
			if p.Z < pit.z1 and p.Z > pit.z0 + 6 then
				works:block("PipeClamp", "rust", V(-160, p.Y - 1, p.Z - 1.2), V(p.X - 3, p.Y + 1, p.Z + 1.2))
			end
		end
		for _, side in { -1, 1 } do
			works:railing(on(s, 0.02) + s.cf.RightVector * (side * 5.2), on(s, 0.97) + s.cf.RightVector * (side * 5.2))
		end
	end
	do
		-- the basins: four settling tanks behind a front wall, the walks on its top, their sluice gates
		local walkTop = { { -220, 30, -1094 }, { 30, 46, -1112 }, { 46, pit.x1, -1096 } }
		for _, w in walkTop do
			root(works:block("TankFront", "concrete", V(w[1], -1270, -16), V(w[2], w[3], 0)))
		end
		works:stand("BasinWalk", "cast", S.BasinWalk)
		works:stand("BasinWalk2", "cast", S.BasinWalk2)
		root(works:block("TankBack", "concrete", V(pit.x0, -1270, -170), V(pit.x1, -1104, -160)))
		for _, x in { -110, 0, 110 } do
			works:block("TankWall", "concrete", V(x - 3, -1270, -160), V(x + 3, -1106, -16))
		end
		-- what is in them: three still holding coolant gone to sludge, one drained, its floor cracked
		for k, span in { { -220, -113 }, { -107, -3 }, { 3, 107 }, { 113, 220 } } do
			if k == 3 then
				works:block("TankBottom", "broken", V(span[1], -1270, -160), V(span[2], -1266, -16), false)
				works:stock("plate", V((span[1] + span[2]) / 2, -1266, -90), 0.4)
			else
				local sludge = works:block("Sludge", "dark", V(span[1], -1270, -160), V(span[2], -1124 - k * 3, -16))
				sludge.Reflectance = 0.12
				sludge.Material = Enum.Material.Glass
				sludge.Transparency = 0
			end
		end
		-- the buffer at the main's foot: the valve house the main ran into, the main capped at it
		works:block("ValveHouse", "steel", V(-158, -1094, -30), V(-134, -1078, -14))
		works:cylinder("BlindFlange", "redsteel", V(-146, -1084, -13.4), V(-146, -1084, -14.2), 11, false)
		for k = 0, 5 do -- its bolts
			local a = k * math.pi / 3
			works:cylinder("FlangeBolt", "worn", V(-146 + math.cos(a) * 4.6, -1084 + math.sin(a) * 4.6, -12.8), V(-146 + math.cos(a) * 4.6, -1084 + math.sin(a) * 4.6, -13.6), 0.6, false)
		end
		-- the sluice gates in the front wall, their wheels chained shut
		for _, x in { 38, 175, -80 } do
			works:block("GateFrame", "steel", V(x - 7, -1112, -17), V(x + 7, -1110, 0.4), false)
			for _, s in { -1, 1 } do
				works:block("GateGuide", "steel", V(x + s * 6 - 1, -1140, -1), V(x + s * 6 + 1, -1112, 0.6), false)
			end
			local wheel = V(x + 4, if x == 38 then -1110 else -1092, -10)
			works:cylinder("GateWheel", "redsteel", wheel, wheel + V(0, 0.6, 0), 4, false)
			works:bar("GateChain", "soot", wheel + V(-2, 0.6, 0), wheel + V(2, 0.6, 0.4), 0.35, 0.35, false)
			works:bar("GateChain", "soot", wheel + V(0, 0.6, -2), wheel + V(0.4, 0.6, 2), 0.35, 0.35, false)
			works:block("Padlock", "worn", wheel + V(1.6, 0.2, 1.6), wheel + V(2.4, 1.2, 2.2), false)
		end
		-- the basins' lamps: one white over the walks, one red on the live tank's level gauge
		works:lamp(V(-60, -1066, -6), 44, nil, V(-60, -1060, -6))
		local gauge = glow("LevelGauge", CFrame.new(150, -1100, 0.2), V(1.6, 8, 0.3))
		light(gauge, 40, 2.6, true)
	end
	do
		-- the penstock: the pipe from the basins into the hall, walked on its back, down through the floor
		local s = S.Penstock
		works:stand("Penstock", "sheet", s)
		local look = s.cf.LookVector
		works:cylinder("PenstockPipe", "steel", under(s, 0) - V(0, 4, 0) - look * 10, under(s, 1) - V(0, 4, 0), 8)
		works:cylinder("PenstockDrop", "steel", under(s, 1) - V(0, 4, 0) + V(0, 4, 0), V(on(s, 1).X, TH.floor - 4, on(s, 1).Z), 8)
		for t = 0.2, 0.8, 0.3 do
			local p = under(s, t) - V(0, 4, 0)
			works:part("PipeCollar", "rust", CFrame.lookAlong(p, look), V(9.4, 9.4, 1), false)
			leg(p - V(0, 4, 0), TH.floor, 1.4)
		end
	end
	task.wait()

	------------------------------------------------------------------------------------------------------------------
	-- THE TURBINE HALL: the front columns where the wall was cut, the crane runway on them, the crane over the well end,
	-- the control gallery behind its long dark glass, the generators, the floor
	works:stand("TurbineFloor", "hallfloor", S.TurbineFloor)
	local columns = { -170, -110, -50, 100, 160, 220, 280, 340, 400, 460, 520, 575 }
	for _, z in columns do
		works:block("HallColumn", "concrete", V(232, TH.floor, z - 2), V(236, TH.roof, z + 2))
		works:block("ColumnFoot", "concrete", V(231, TH.floor, z - 3), V(237, TH.floor + 4, z + 3), false)
	end
	do
		local s = S.CraneRunway
		works:stand("CraneRunway", "grating", s)
		local y = top(s) - s.size.Y
		works:block("RunwayGirder", "steel", V(224, y - 6, 24), V(230, y, 580))
		for _, z in columns do
			if z > 24 and z < 580 then
				works:block("RunwayBracket", "rust", V(229, y - 8, z - 1), V(232, y, z + 1))
			end
		end
		works:railing(V(222.4, top(s), 30), V(222.4, top(s), 400))
	end
	do
		-- the well crane, parked across from the drive floor's edge to the hall's runway: its rail under the floor's
		-- edge girder, its girders, the walk on them
		local s = S.CraneWell
		works:stand("CraneWell", "grating", s)
		local y = top(s) - s.size.Y
		works:block("WellRail", "rust", V(104, y - 4, 380), V(108, y, 450))
		for _, z in { 409.4, 416.6 } do
			works:block("CraneGirder", "steel", V(106, y - 7, z - 1.4), V(224, y, z + 1.4))
		end
		works:block("EndCarriage", "steel", V(104, y - 9, 404), V(110, y, 422))
		works:block("Trolley", "steel", V(168, y, 406), V(178, y + 3, 420), false)
		works:beacon(V(173, y + 3.7, 413), 1.3)
	end
	do
		-- the hall's crane: rails hung under the roof, the bridge at the near end with two trolleys, their hooks the
		-- holds (the swing across the hall to the gallery)
		for _, x in { 236, 372 } do
			works:block("HallCraneRail", "rust", V(x - 2, TH.roof - 16, TH.z0), V(x + 2, TH.roof - 13, TH.z1))
			for z = TH.z0 + 20, TH.z1, 60 do
				works:block("RailHanger", "steel", V(x - 0.6, TH.roof - 13, z - 0.6), V(x + 0.6, TH.roof, z + 0.6))
			end
		end
		local drum = works:bridge(60, 236, 372, H.HT1.at.X, TH.roof - 13)
		works:block("Trolley", "steel", V(H.HT2.at.X - 5, TH.roof - 4, 53), V(H.HT2.at.X + 5, TH.roof, 67))
		works:block("TrolleyDrum", "soot", V(H.HT2.at.X - 3, drum, 57), V(H.HT2.at.X + 3, TH.roof - 4, 63))
		works:cables(drum, H.HT1.at + V(0, 3, 0), 1.2)
		works:cables(drum, H.HT2.at + V(0, 3, 0), 1.2)
		works:hold("HT1", H.HT1.at, "hookBlock")
		works:hold("HT2", H.HT2.at, "hookBlock")
		-- a second crane parked over the dismantled set, a rotor still slung from it
		local drum2 = works:bridge(-90, 236, 372, 300, TH.roof - 13)
		works:cables(drum2, V(300, -1040, -90), 1.6)
		works:cylinder("SlungRotor", "rust", V(282, -1046, -90), V(318, -1046, -90), 18)
		works:cylinder("RotorShaft", "worn", V(276, -1046, -90), V(324, -1046, -90), 4, false)
	end
	do
		-- the control gallery: its balcony on beams out of the back wall, the long dark glass behind it, the panels
		-- inside still lit red, a ceiling over the room
		local s = S.ControlBalcony
		works:gallery("ControlBalcony", s, TH.x1)
		local y = top(s)
		works:block("RoomFloor", "slab", V(368, y - 3, 30), V(TH.x1, y, 530))
		do -- (as the table has it, among what flights must miss)
			local c = W.solids[2]
			works:part("RoomCeiling", "slab", c.cf, c.size)
		end
		local glass = works:block("GalleryGlass", "glass", V(368, y, 30), V(368.6, y + 16, 530))
		glass.Transparency = 0.35
		glass.Reflectance = 0.2
		for z = 30, 530, 25 do
			works:block("Mullion", "steel", V(367.8, y, z - 0.4), V(368.8, y + 16, z + 0.4), false)
		end
		for z = 40, 520, 20 do
			works:block("Panel", "steel", V(376, y, z - 7), V(TH.x1, y + 8, z + 7), false)
			for k = 0, 2 do
				if r:NextNumber() < 0.7 then
					glow("PanelLamp", CFrame.new(375.8, y + 5 + (k % 2) * 1.6, z - 4 + k * 4), V(0.2, 0.8, 0.8))
				end
			end
		end
		for _, z in { 120, 380 } do
			light(glow("GalleryGlow", CFrame.new(379.8, y + 12, z), V(0.4, 1, 6)), 46, 1.8, true)
		end
		works:railing(V(342.4, y, 34), V(342.4, y, 40))
		works:lamp(V(367, y + 14, 480), 40, nil, V(367, y + 16, 480))
	end
	do
		-- the generators: vertical sets in a row, their housings up from the floor, the exciter decks on top (where the
		-- hall's way goes), their running lamps red; a fifth set taken down, its rotor out
		for _, name in { "Gen0", "Gen1", "Gen2", "Gen3" } do
			local s = S[name]
			local c = s.cf.Position
			local under_ = top(s) - s.size.Y
			works:cylinder("GenHousing", "sheet", V(c.X, TH.floor, c.Z), V(c.X, under_ - 3, c.Z), 44)
			works:cylinder("GenRing", "rust", V(c.X, under_ - 14, c.Z), V(c.X, under_ - 11, c.Z), 46, false)
			works:block("ExciterDeck", "steel", V(c.X - 20, under_ - 3, c.Z - 18), V(c.X + 20, under_, c.Z + 18))
			works:stand(name, "chequer", s)
			works:cylinder("Exciter", "steel", V(c.X + 16, top(s), c.Z - 14), V(c.X + 16, top(s) + 5, c.Z - 14), 5)
			glow("RunLamp", CFrame.new(c.X - 22.2, under_ - 8, c.Z), V(0.3, 2, 2))
			-- the cooling water's inlet: a stub out of the housing, blanked off where its pipe was cut away; on a
			-- saddle, its blind flange bolted on, the set's plate on its side (played: a plain cut end, rock-grey,
			-- filled a third of the view from the generators' stair foot)
			local y, x0 = top(S.TurbineFloor) + 7.5, c.X - 30
			works:cylinder("Inlet", "pipe", V(x0 + 1, y, c.Z), V(c.X - 21, y, c.Z), 10)
			works:cylinder("InletFlange", "pipe", V(x0 + 1.6, y, c.Z), V(x0 + 0.6, y, c.Z), 12.6)
			works:cylinder("BlindFlange", "soot", V(x0 + 0.6, y, c.Z), V(x0 - 0.4, y, c.Z), 12.6, false)
			works:cylinder("FlangeBoss", "soot", V(x0 - 0.4, y, c.Z), V(x0 - 0.9, y, c.Z), 3.4, false).CastShadow = false
			for k = 0, 7 do
				local a = (k + 0.5) * math.pi / 4
				local at = V(0, math.sin(a) * 5.4, math.cos(a) * 5.4)
				works:cylinder("FlangeBolt", "soot", V(x0 + 2, y, c.Z) + at, V(x0 - 0.8, y, c.Z) + at, 0.7, false).CastShadow = false
			end
			works:block("InletSaddle", "concrete", V(x0 + 2.5, top(S.TurbineFloor), c.Z - 4), V(x0 + 6.5, y - 3.6, c.Z + 4))
			works:block("SaddleStrap", "rust", V(x0 + 4.2, y - 5.2, c.Z - 5.15), V(x0 + 4.8, y + 1.5, c.Z + 5.15), false)
			works:block("SetPlate", "paint", V(x0 + 4.5, y + 0.5, c.Z - 5.2), V(x0 + 8.5, y + 2.5, c.Z - 5), false).Color = Works.LOOKS.deeppale[3]
		end
		light(glow("GenGlow", CFrame.new(297.85, -1014, 361), V(0.3, 1, 4)), 60, 2.2, true)
		-- the dismantled set: its housing open, the cover on the floor, the breaker for it pulled and hung on its cable
		works:cylinder("GenHousing", "sheet", V(320, TH.floor, 40), V(320, -1040, 40), 44)
		works:cylinder("GenPit", "dark", V(320, -1040.2, 40), V(320, -1039.8, 40), 36, false)
		works:block("CoverPlate", "steel", V(256, TH.floor, -150), V(296, TH.floor + 2, -114))
		works:block("PulledBreaker", "steel", V(262, TH.floor + 2, -140), V(266, TH.floor + 8, -136), false)
		works:bar("BreakerCable", "soot", V(264, TH.floor + 8, -138), V(300, TH.floor + 2, -100), 0.4, 0.4, false)
		-- the stair down from the last deck to the floor, on legs
		local g = S.GenStair
		flight("GenStair", g)
		for _, t in { 0.35, 0.7 } do
			local p = under(g, t)
			for _, side in { -1, 1 } do
				leg(p + g.cf.RightVector * (side * 4.6) - V(0, 1.5, 0), TH.floor, 1)
			end
		end
	end
	do
		-- the hall's floor, as a machine hall's is: the slab's joints, the rails the crane's loads were trolleyed in on,
		-- a plinth under each set with its holding-down bolts, a bare plinth where a set was taken out, the drain by the
		-- columns, the cable trenches to the control room under chequer covers (one lifted), the rotor pulled from the
		-- dismantled set laid on timbers in its bay, oil where the sets stood, the bays painted in a red worn to the
		-- concrete, and the sets' local panels still lit. The ways cross it west of the sets (from the penstocks and
		-- the sets' stair to the throat's ramp): what stands up stays east of x 290 or by the walls.
		local s = S.TurbineFloor
		local y = top(s)
		local x0, x1, z0, z1 = corners(s)
		local function flat(name: string, look: string, a: Vector3, b: Vector3, h: number?): Part
			local part = works:block(name, look, V(a.X, y, a.Z), V(b.X, y + (h or 0.04), b.Z), false)
			part.CastShadow = false
			return part
		end
		local function disc(name: string, look: string, at: Vector3, d: number, h: number): Part
			local part = works:cylinder(name, look, V(at.X, y, at.Z), V(at.X, y + h, at.Z), d, false)
			part.CastShadow = false
			return part
		end
		-- the slab's joints, every 48
		for x = x0 + 48, x1 - 10, 48 do
			flat("SlabJoint", "dark", V(x - 0.2, 0, z0), V(x + 0.2, 0, z1))
		end
		for z = z0 + 48, z1 - 10, 48 do
			flat("SlabJoint", "dark", V(x0, 0, z - 0.2), V(x1, 0, z + 0.2))
		end
		-- the load rails, let into the floor the hall's length
		for _, x in { 262, 271 } do
			flat("LoadRail", "edge", V(x - 0.35, 0, z0 + 4), V(x + 0.35, 0, z1 - 4), 0.1) -- (slate or paler: a white line)
		end
		-- the drain along the columns' feet, and across the hall's end, under grating
		flat("Drain", "dark", V(238.5, 0, z0 + 6), V(241.5, 0, z1 - 6), 0.03)
		flat("DrainGrate", "grating", V(238.8, 0, z0 + 6), V(241.2, 0, z1 - 6), 0.08)
		flat("Drain", "dark", V(241.5, 0, 505), V(292, 0, 508), 0.03)
		flat("DrainGrate", "grating", V(241.5, 0, 505.3), V(292, 0, 507.7), 0.08)
		-- the sets' plinths and their holding-down bolts (the running four, and the dismantled one at 40)
		local sets = { 40 }
		for _, name in { "Gen0", "Gen1", "Gen2", "Gen3" } do
			table.insert(sets, S[name].cf.Z)
		end
		for _, z in sets do
			flat("Plinth", "edge", V(296, 0, z - 25), V(344, 0, z + 25), 0.3)
			for _, dx in { -21, 21 } do
				for _, dz in { -21, 21 } do
					disc("HoldingBolt", "rust", V(320 + dx, 0, z + dz), 1.2, 1.1)
				end
			end
		end
		-- the bare plinth where a sixth set stood, its studs standing, its bay painted round it with its number
		local bare = V(322, 0, -54)
		flat("Plinth", "edge", bare - V(22, 0, 22), bare + V(22, 0, 22), 0.3)
		for k = 0, 7 do
			local a = k * math.pi / 4
			disc("Stud", "rust", bare + V(math.cos(a) * 15, 0, math.sin(a) * 15), 0.9, 2.2)
		end
		disc("BorePit", "dark", bare, 14, 0.32)
		for _, b in { { V(296, 0, -82), V(348, 0, -81) }, { V(296, 0, -27), V(348, 0, -26) }, { V(296, 0, -82), V(297, 0, -26) }, { V(347, 0, -82), V(348, 0, -26) } } do
			flat("BayLine", "red", b[1], b[2], 0.05)
		end
		if ctx.number then
			ctx.number("6", V(352, y, -70), 7)
		end
		-- the cable trenches from the running sets to the control room's wall, chequer plate over them; one cover lifted
		for i, name in { "Gen0", "Gen1", "Gen2", "Gen3" } do
			local z = S[name].cf.Z
			if i == 3 then
				flat("TrenchCover", "chequer", V(344, 0, z - 2.5), V(360, 0, z + 2.5), 0.12)
				flat("Trench", "dark", V(360, 0, z - 2.5), V(366, 0, z + 2.5), 0.03)
				flat("TrenchCover", "chequer", V(366, 0, z - 2.5), V(x1 - 1, 0, z + 2.5), 0.12)
				works:part("LiftedCover", "chequer", CFrame.new(363, y + 2.6, z + 4.4) * CFrame.Angles(math.rad(-62), 0, 0), V(6, 0.3, 5.6), false)
			else
				flat("TrenchCover", "chequer", V(344, 0, z - 2.5), V(x1 - 1, 0, z + 2.5), 0.12)
			end
			flat("TrenchKerb", "edge", V(344, 0, z - 2.9), V(x1 - 1, 0, z - 2.5), 0.14)
			flat("TrenchKerb", "edge", V(344, 0, z + 2.5), V(x1 - 1, 0, z + 2.9), 0.14)
			-- its local panel on the walk side, its lamp still lit
			works:block("LocalPanel", "steel", V(291, y, z + 10), V(295, y + 7, z + 13))
			glow("PanelLamp", CFrame.new(290.85, y + 5.6, z + 11.5), V(0.3, 0.8, 0.8))
			works:block("PanelDial", "dark", V(290.8, y + 3.2, z + 11), V(291, y + 4.4, z + 12.2), false)
			disc("OilStain", "dark", V(294 - i * 1.5, 0, z - 9 + i * 3), 5 + i, 0.02).Transparency = 0.45
		end
		-- the rotor pulled from the dismantled set, on timber cribs in its laydown bay, the bearing shells beside it
		for _, z in { 82, 100, 118 } do
			works:block("Crib", "wood", V(354, y, z - 0.8), V(370, y + 1.6, z + 0.8))
			works:block("Crib", "wood", V(355, y + 1.6, z - 4), V(356.6, y + 3.2, z + 4))
			works:block("Crib", "wood", V(367.4, y + 1.6, z - 4), V(369, y + 3.2, z + 4))
		end
		works:cylinder("PulledRotor", "rust", V(362, y + 9.2, 74), V(362, y + 9.2, 126), 12)
		works:cylinder("RotorShaft", "worn", V(362, y + 9.2, 64), V(362, y + 9.2, 136), 3.4, false)
		for _, z in { 74, 126 } do
			works:cylinder("RotorEnd", "soot", V(362, y + 9.2, z - 0.4), V(362, y + 9.2, z + 0.4), 12.6, false)
		end
		works:block("Crib", "wood", V(346, y, 146), V(352, y + 1.2, 160))
		works:part("BearingShell", "steel", CFrame.new(349, y + 2.2, 150), V(5, 2, 4.4), false)
		works:part("BearingShell", "steel", CFrame.new(349, y + 2.2, 156), V(5, 2, 4.4), false)
		for _, b in { { V(343, 0, 64), V(378, 0, 65) }, { V(343, 0, 163), V(378, 0, 164) }, { V(343, 0, 64), V(344, 0, 164) } } do
			flat("BayLine", "red", b[1], b[2], 0.05)
		end
		disc("OilStain", "dark", V(358, 0, 104), 9, 0.02).Transparency = 0.5
		disc("OilStain", "dark", V(318, 0, 30), 11, 0.02).Transparency = 0.5
		disc("OilStain", "dark", V(270, 0, -120), 7, 0.02).Transparency = 0.55
	end
	do
		-- the exchanger deck in the hall's near end, on legs; the second penstock off it
		local s = S.HX2c
		works:stand("HX2c", "grating", s)
		local x0, x1, z0, z1 = corners(s)
		for x = x0 + 4, x1 - 2, 24 do
			for _, z in { z0 + 2, z1 - 2 } do
				-- (a leg stood up through the second penstock, which goes on down off this edge, in the way of a body run
				-- down it (MouthCheck); that one stands clear of it, beside)
				local lx = if z > 0 and math.abs(x - S.Penstock2.cf.X) < S.Penstock2.size.X / 2 + 2 then S.Penstock2.cf.X - S.Penstock2.size.X / 2 - 3 else x
				leg(V(lx, top(s) - s.size.Y, z), TH.floor, 1.6)
			end
		end
		works:cylinder("ExchangerShell", "steel", V(x0 + 30, top(s) + 5.9, z0 + 4), V(x1 - 8, top(s) + 5.9, z0 + 4), 12)
		local p = S.Penstock2
		chute("Penstock2", "sheet", p)
		works:cylinder("ReturnPipe", "steel", under(p, 0) - V(0, 4, 0), under(p, 1) - V(0, 4, 0), 7)
		for _, t in { 0.4, 0.8 } do
			leg(under(p, t) - V(0, 7.5, 0), TH.floor, 1.4)
		end
		works:block("LampPost", "rust", V(259.6, top(s), 35.6), V(260.4, top(s) + 10, 36.4))
		works:lamp(V(260, top(s) + 10.9, 36), 40)
	end
	-- the eye under the runway's near end, on a hanger from the roof (where one way can be left for another)
	works:hanger(TH.roof, H.RW1.at + V(0, 1.7, 0))
	works:hold("RW1", H.RW1.at, "eye")
	works:lamp(V(300, TH.roof - 18, 200), 52, nil, V(300, TH.roof, 200))
	works:lamp(V(300, TH.roof - 18, 460), 52, nil, V(300, TH.roof, 460))
	task.wait()

	------------------------------------------------------------------------------------------------------------------
	-- (p) THE EXCHANGERS: the cable chute off the drive floor, the bank on the caissons, the bank on the near wall
	do
		local s = S.CableChute
		chute("CableChute", "sheet", s)
		for _, t in { 0.3, 0.75 } do
			hang(s, t, W.DRIVE - 12)
		end
		for k = 1, 4 do -- the cables it carried, still in it
			works:bar("Cable", "soot", on(s, 0.02) + s.cf.RightVector * (k * 1.4 - 3.5) + V(0, 0.3, 0), on(s, 0.98) + s.cf.RightVector * (k * 1.4 - 3.5) + V(0, 0.3, 0), 0.6, 0.6, false)
		end
	end
	do
		-- HX1: a long shell along the well on saddles off the caissons and the piers, the walk on its back
		local s = S.HX1
		works:stand("HX1", "grating", s)
		local y = top(s) - s.size.Y
		works:cylinder("ExchangerShell", "steel", V(-37, y - 7, 26), V(-37, y - 7, 254), 14)
		for _, z in { 30, 250 } do
			works:cylinder("ShellHead", "redsteel", V(-37, y - 7, z + (if z < 100 then -5 else 5)), V(-37, y - 7, z), 15, false)
		end
		for _, z in { 72, 216 } do
			works:block("Saddle", "rust", V(-48, y - 16, z - 3), V(-30, y - 11, z + 3))
		end
		for _, z in { 120, 205 } do
			works:block("Saddle", "rust", V(-42, y - 16, z - 3), V(-27, y - 11, z + 3))
		end
		for z = 50, 230, 60 do
			glow("TempLamp", CFrame.new(-44.2, y - 5, z), V(0.2, 1, 1))
		end
		light(glow("TempGlow", CFrame.new(-44.2, y - 9, 140), V(0.2, 1.4, 1.4)), 44, 2.2, true)
	end
	do
		-- HX2a, HX2b: the banks along the near wall, on brackets out of it
		for _, name in { "HX2a", "HX2b" } do
			local s = S[name]
			works:stand(name, "grating", s)
			local x0, x1, z0, z1 = corners(s)
			local y = top(s) - s.size.Y
			local d = (z1 - z0) - 2
			works:cylinder("ExchangerShell", "steel", V(x0 + 2, y - d / 2, (z0 + z1) / 2), V(x1 - 2, y - d / 2, (z0 + z1) / 2), d)
			for x = x0 + 8, x1 - 4, 30 do
				works:block("WallBracket", "rust", V(x - 1, y - d - 2, 0), V(x + 1, y - d + 1, z1))
			end
		end
		works:lamp(V(-100, -1004, 2), 40, nil, V(-100, -1004, 0))
	end
	task.wait()

	------------------------------------------------------------------------------------------------------------------
	-- (r) THE VAULTS and THE CATHEDRAL
	-- the pipe bridge out of the vaults' face toward the stack, its main cut short and capped (the crews' work), the
	-- eye under it (where the vaults' way can be left for the exchangers)
	do
		local at = H.VX1.at
		works:block("PipeBridge", "steel", V(-160, at.Y + 2, at.Z - 5), V(-82, at.Y + 6, at.Z + 5))
		works:cylinder("CutMain", "rust", V(-160, at.Y + 9, at.Z), V(-86, at.Y + 9, at.Z), 6)
		works:cylinder("CapPlate", "redsteel", V(-86, at.Y + 9, at.Z), V(-85, at.Y + 9, at.Z), 8, false)
		works:hanger(at.Y + 2, at + V(0, 1.7, 0))
		works:hold("VX1", at, "eye")
	end
	works:gallery("VaultGallery", S.VaultGallery, -160)
	works:railing(V(-146.4, top(S.VaultGallery), 262), V(-146.4, top(S.VaultGallery), 540))
	works:gallery("CathFar1", S.CathFar1, nil, CATH.back)
	works:gallery("CathFar2", S.CathFar2, nil, CATH.back)
	do
		local s = S.CathEast
		works:gallery("CathEast", s, pit.x1)
		for _, z in { 566, 620, 666 } do
			works:block("GalleryHanger", "steel", V(190.4, top(s), z - 0.5), V(191.4, CATH.roof, z + 0.5))
		end
	end
	do
		-- the bus chute off the far gallery down to the junction deck; the junction deck on its frame; the second
		-- chute off it down to the floor
		local s = S.BusChute
		chute("BusChute", "sheet", s)
		for _, t in { 0.3, 0.7 } do
			hang(s, t, if under(s, t).Z > 560 then CATH.roof else -946)
		end
		local d = S.BusDeck
		works:stand("BusDeck", "chequer", d)
		local x0, x1, z0, z1 = corners(d)
		for _, x in { x0 + 1, x1 - 1 } do
			for _, z in { z0 + 1, z1 - 1 } do
				leg(V(x, top(d) - d.size.Y, z), CATH.floor, 2)
			end
		end
		-- the switchgear cabinets along its near edge (what stops a slide off the chute)
		works:block("Switchgear", "steel", V(x0, top(d), z0 - 2), V(x1, top(d) + 9, z0 + 1))
		for x = x0 + 3, x1 - 3, 6 do
			glow("BreakerLamp", CFrame.new(x, top(d) + 6, z0 + 1.2), V(0.8, 0.8, 0.2))
		end
		local c = S.BusChute2
		chute("BusChute2", "sheet", c)
		for _, t in { 0.35, 0.7 } do
			leg(under(c, t) - V(0, 2, 0), CATH.floor, 1.4)
		end
	end
	do
		-- the bus island: a junction deck hung on rods from the roof among the insulator strings; the two eyes on the
		-- roof's hangers the way swings by
		local s = S.BusIsland
		works:stand("BusIsland", "chequer", s)
		local x0, x1, z0, z1 = corners(s)
		for _, x in { x0 + 1, x1 - 1 } do
			for _, z in { z0 + 1, z1 - 1 } do
				works:block("IslandRod", "steel", V(x - 0.5, top(s), z - 0.5), V(x + 0.5, CATH.roof, z + 0.5))
				insulators(V(x, top(s) + 24, z), 6)
			end
		end
		for _, name in { "HQ1", "HQ2" } do
			works:hanger(CATH.roof, H[name].at + V(0, 1.7, 0))
			works:hold(name, H[name].at, "eye")
		end
	end
	do
		-- the cathedral floor: the slab, its switchgear rows, the switch room barricaded from inside
		works:stand("CathFloor", "cast", S.CathFloor)
		local y = CATH.floor
		for _, z in { 535, 615 } do
			for x = -150, 170, 16 do
				works:block("Switchgear", "steel", V(x, y, z - 4), V(x + 14, y + 10, z + 4))
				if r:NextNumber() < 0.5 then
					glow("BreakerLamp", CFrame.new(x + 7, y + 7.5, z - 4.2), V(0.8, 0.8, 0.2))
				else
					works:block("EmptySlot", "dark", V(x + 4, y + 3, z - 4.2), V(x + 10, y + 8, z - 4), false) -- (its breaker pulled)
				end
			end
		end
		works:block("RoomWall", "housewall", V(-158, y, 640), V(-100, y + 14, 642))
		works:block("RoomWall", "housewall", V(-102, y, 642), V(-100, y + 14, 698))
		works:block("RoomRoof", "slab", V(-160, y + 14, 640), V(-100, y + 15, 700))
		for k = 0, 4 do -- the barricade in its doorway: desks, cabinets, plate, pushed against it from inside
			local x = -150 + k * 9
			works:part("Barricade", if k % 2 == 0 then "wood" else "steel", CFrame.new(x, y + 2 + (k % 2), 639) * CFrame.Angles(0, r:NextNumber(-0.3, 0.3), r:NextNumber(-0.2, 0.2)), V(7, 4 + k % 3, 3), false)
		end
		works:stock("plate", V(-120, y, 600), 0.3)
		works:stock("coil", V(60, y, 680), 0)
		-- the toolbox and the bar left at the barricade
		works:block("Toolbox", "redsteel", V(-130, y, 630), V(-127, y + 1.4, 632), false)
		works:bar("Crowbar", "worn", V(-125, y + 0.3, 628), V(-120, y + 0.3, 631), 0.3, 0.3, false)
	end
	do
		-- the bus bars: three-phase runs across the cathedral on insulator strings from the roof, at two lines; red
		-- where they are live
		for _, z in { 572, 612 } do
			local y = -1062
			local x0, x1 = -140, 186
			for k = 0, 2 do
				works:bar("BusBar", "worn", V(x0, y - k * 0.2, z + (k - 1) * 3), V(x1, y - k * 0.2, z + (k - 1) * 3), 0.6, 2.2, false).CastShadow = false
			end
			for x = x0 + 4, x1 - 4, 36 do
				works:bar("BusRod", "steel", V(x, y + 1, z), V(x, CATH.roof, z), 0.5, 0.5, false)
				insulators(V(x, y + 12, z), 9)
				works:block("BusClamp", "rust", V(x - 0.6, y - 1, z - 5), V(x + 0.6, y + 1.4, z + 5), false)
			end
			for x = x0 + 22, x1, 72 do
				glow("LiveBar", CFrame.new(x, y + 0.8, z), V(4, 0.3, 7))
			end
		end
		-- more strings hung free over the floor, the cathedral's nave of them
		for x = -130, 170, 30 do
			for _, z in { 520, 660 } do
				if not (x > 30 and x < 110 and z == 660) then
					local y = -1000 - r:NextNumber(0, 40)
					works:bar("StringRod", "steel", V(x, y, z), V(x, CATH.roof, z), 0.3, 0.3, false)
					insulators(V(x, y, z), 7)
				end
			end
		end
		for _, p in { V(-60, -1061, 572), V(120, -1061, 612) } do -- (on the bars)
			light(glow("BusGlow", CFrame.new(p), V(2, 0.6, 2)), 58, 2.4, true)
		end
		works:lamp(V(-150, -985, 600), 40, nil, V(-160, -985, 600))
		works:lamp(V(150, -995, 698), 40, nil, V(150, -995, 700))
	end
	task.wait()

	------------------------------------------------------------------------------------------------------------------
	-- THE THROAT: the ramps, their landings, the sluice, the intake floor, and what goes on down under it
	do
		-- the near landing, bracketed off the pump house's face
		local s = S.LandN
		works:stand("LandN", "grating", s)
		local x0, x1, z0, z1 = corners(s)
		local y = top(s) - s.size.Y
		for z = z0 + 4, z1 - 2, 12 do
			works:block("LandingBeam", "rust", V(130, y - 3, z - 0.6), V(x1, y, z + 0.6))
		end
		works:bar("LandingStrut", "rust", V(130, y - 26, z0 + 10), V(x1 - 2, y - 3, z0 + 10), 1, 1)
		works:bar("LandingStrut", "rust", V(130, y - 26, z1 - 10), V(x1 - 2, y - 3, z1 - 10), 1, 1)
		works:railing(V(x0 + 1, top(s), z0 + 0.4), V(x1 - 1, top(s), z0 + 0.4))
		local f = S.LandF
		works:stand("LandF", "grating", f)
		x0, x1, z0, z1 = corners(f)
		for x = x0 + 2, x1 - 1, 8 do
			works:block("LandingBeam", "rust", V(x - 0.6, top(f) - 4, z0), V(x + 0.6, top(f) - f.size.Y, 472))
		end
	end
	-- the ramps: girders with grating on them, struts back to the throat's walls
	for _, name in { "RampA", "RampB" } do
		local s = S[name]
		chute(name, "grating", s)
		for _, side in { -1, 1 } do
			works:railing(on(s, 0.03) + s.cf.RightVector * (side * 5.4), on(s, 0.97) + s.cf.RightVector * (side * 5.4))
		end
		for _, t in { 0.3, 0.6, 0.85 } do
			local p = under(s, t) - V(0, 2, 0)
			works:bar("RampStrut", "rust", p, V(pit.x1, p.Y - 30, p.Z), 1.2, 1.2)
		end
	end
	do
		local s = S.RampC -- the spill race down the throat's east wall to the intake: a chute, on brackets out of it
		chute("RampC", "sheet", s)
		for t = 0.1, 0.95, 0.12 do
			local p = under(s, t)
			works:block("RaceBracket", "rust", V(p.X - 5, p.Y - 3, p.Z - 0.8), V(pit.x1, p.Y - 1, p.Z + 0.8))
		end
		local u = S.Sluice
		chute("Sluice", "sheet", u)
		works:block("SluiceLip", "rust", V(on(u, 0).X - 6, on(u, 0).Y - 6, -1), V(on(u, 0).X + 6, on(u, 0).Y, 2))
		for _, t in { 0.4, 0.75 } do
			local p = under(u, t) - V(0, 2, 0)
			works:bar("SluiceStrut", "rust", p, V(pit.x1, p.Y - 26, p.Z), 1.2, 1.2)
		end
	end
	do
		-- the intake floor: a deck on girders across the throat, the screen at its near edge (a trash rack, where a
		-- slide off the race stops), the pad, the tally chalked on the screen; the stair on down off its far edge
		local s = S.Intake
		works:stand("Intake", "cast", s)
		local x0, x1, z0, z1 = corners(s)
		local y = top(s) - s.size.Y
		for z = z0 + 4, z1 - 2, 16 do
			works:block("IntakeGirder", "steel", V(130, y - 6, z - 1.2), V(pit.x1, y, z + 1.2))
		end
		works:block("ScreenFrame", "steel", V(x0, top(s), z0 - 6), V(x1, top(s) + 16, z0 - 4))
		for x = x0 + 2, x1 - 2, 2.4 do
			works:block("ScreenBar", "rust", V(x - 0.3, top(s), z0 - 4), V(x + 0.3, top(s) + 15, z0 - 3), false)
		end
		works:block("ScreenFoot", "steel", V(x0, top(s), z0 - 4), V(x1, top(s) + 1.4, z0 + 0.6))
		ctx.log("IntakeLog", CFrame.new(176, top(s) + 6, z0 - 2.9) * CFrame.Angles(0, math.rad(180), 0), V(3, 2.2, 0.06), "Tally", W.LOGS[5])
		ctx.pad("IntakePad", W.INTAKE_PAD)
		works:lamp(V(150, top(s) + 18, 76), 44, nil, V(150, top(s) + 16, z0 - 4))
		-- what an intake's deck has on it (played: a plain plate): the seams of its plates, the headstocks of the gates
		-- behind the screen with their spindles and wheels, the stop logs stacked for the gates, the skip the rakings
		-- went in. All clear of where the race's slide comes in (x 182 to 200) and of the pad and the stair head.
		local T = top(s)
		for z = z0 + 14, z1 - 10, 14 do
			works:block("PlateSeam", "soot", V(x0, T, z - 0.15), V(x1, T + 0.04, z + 0.15), false).CastShadow = false
		end
		for _, x in { 150, 168, 210 } do
			works:block("GateHeadstock", "steel", V(x - 3, T, z0 + 1), V(x + 3, T + 4, z0 + 6))
			works:cylinder("GateSpindle", "steel", V(x, T + 4, z0 + 3.5), V(x, T + 9, z0 + 3.5), 0.9)
			works:cylinder("HandWheel", "rust", V(x, T + 9, z0 + 3.5), V(x, T + 9.4, z0 + 3.5), 5, false)
		end
		for i = 1, 4 do -- (the stop logs, each a little shorter, as stacked by hand)
			works:block("StopLog", "rust", V(x0 + 1, T + 1.2 * (i - 1), z0 + 8 + i), V(x0 + 5, T + 1.2 * i, z0 + 34 - i))
		end
		do
			local a0, a1, b0, b1 = 206, 216, z0 + 12, z0 + 24
			works:block("SkipFloor", "rust", V(a0, T, b0), V(a1, T + 0.5, b1))
			works:block("SkipSide", "rust", V(a0, T + 0.5, b0), V(a0 + 0.5, T + 4, b1))
			works:block("SkipSide", "rust", V(a1 - 0.5, T + 0.5, b0), V(a1, T + 4, b1))
			works:block("SkipSide", "rust", V(a0 + 0.5, T + 0.5, b0), V(a1 - 0.5, T + 4, b0 + 0.5))
			works:block("SkipSide", "rust", V(a0 + 0.5, T + 0.5, b1 - 0.5), V(a1 - 0.5, T + 4, b1))
			works:block("Rakings", "soot", V(a0 + 0.5, T + 0.5, b0 + 0.5), V(a1 - 0.5, T + 2.6, b1 - 0.5), false)
		end
		-- the stair on down, off the far edge, to a gallery on the west wall; it goes on down past the light
		local a = W.ONWARD4
		local b = a + V(0, -70, 96)
		local st = W.lean(a, b, 10)
		works:part("OnwardStair4", "grating", st.cf, st.size).Transparency = 1
		local look, up = st.cf.LookVector, st.cf.UpVector
		local n = math.floor(st.size.Z / 1.6)
		for i = 0, n - 1 do
			local at = st.cf.Position + look * (-st.size.Z / 2 + (i + 0.5) * st.size.Z / n) + up * (st.size.Y / 2)
			works:part("Step", "grating", CFrame.lookAlong(V(at.X, at.Y - 0.3, at.Z), V(look.X, 0, look.Z)), V(10, 0.5, 1.5), false)
		end
		works:block("LowerGallery", "grating", V(130, b.Y - 1, b.Z - 4), V(146, b.Y, 460))
		for z = b.Z, 456, 20 do
			works:block("GalleryBeam", "rust", V(130, b.Y - 3, z - 0.5), V(146, b.Y - 1, z + 0.5))
		end
		works:railing(V(145.6, b.Y, b.Z), V(145.6, b.Y, 456))
		-- the way on, unmistakable from the deck: a frame over the stair head with a beacon still turning on it and a
		-- red lamp under it down the flight, and red at the gallery it comes down to (what the building runs, going on)
		works:block("StairPost", "steel", V(a.X - 6.6, T, a.Z - 1.6), V(a.X - 5.2, T + 12, a.Z))
		works:block("StairPost", "steel", V(a.X + 5.2, T, a.Z - 1.6), V(a.X + 6.6, T + 12, a.Z))
		works:block("StairLintel", "steel", V(a.X - 6.6, T + 12, a.Z - 1.6), V(a.X + 6.6, T + 13.4, a.Z))
		works:beacon(V(a.X, T + 14.1, a.Z - 0.8), 1.6)
		works:lamp(V(a.X, T + 10.6, a.Z - 0.8), 40, Works.RED, V(a.X, T + 12, a.Z - 0.8))
		works:lamp(V(138, b.Y + 9, b.Z + 6), 44, Works.RED, V(130, b.Y + 9, b.Z + 6))
		-- the intake: two great mains down out of the deck's underside into the red, their bellmouths lit from below
		for _, x in { 160, 196 } do
			works:cylinder("IntakeMain", "steel", V(x, y - 2, 110), V(x, -1900, 110), 20)
			works:cylinder("MainBand", "rust", V(x, y - 40, 110), V(x, y - 42, 110), 22, false)
			works:cylinder("MainBand", "rust", V(x, y - 120, 110), V(x, y - 122, 110), 22, false)
		end
		for _, z in { 250, 380 } do -- girders across the throat, storey under storey, on down
			for _, yy in { -1530, -1610, -1690 } do
				works:block("ThroatGirder", "steel", V(130, yy - 4, z - 1.5), V(pit.x1, yy, z + 1.5))
			end
		end
		-- the light under it all: the red the building draws from, coming up the throat
		for _, p in { V(178, -1540, 200), V(178, -1640, 320) } do
			local ember = works:part("DeepRed", "glass", CFrame.new(p), V(0.6, 0.6, 0.6), false)
			ember.Transparency = 1
			ember:SetAttribute("Root", true) -- (held by what is down there, past what the Mouth builds)
			light(ember, 60, 4.5, true)
		end
		for _, z in { 150, 280, 420 } do -- what the light shows of the walls far down: red slits
			works:red(works:part("DeepSlit", "glass", CFrame.new(pit.x1 - 0.1, -1580 - (z % 3) * 40, z) * CFrame.Angles(0, math.rad(90), 0), V(30, 3, 0.2), false))
			works:red(works:part("DeepSlit", "glass", CFrame.new(130.1, -1620 - (z % 2) * 50, z) * CFrame.Angles(0, math.rad(90), 0), V(24, 3, 0.2), false))
		end
		local mouth = works:part("IntakeGlow", "glass", CFrame.new(178, -1760, 250), V(80, 0.4, 380), false)
		works:red(mouth)
		mouth.Transparency = 0.2
		-- the throat's own lamps: red on the walls at the landings
		for _, p in { V(218, -1230, 300), V(132, -1400, 300) } do
			works:lamp(p, 44, Works.RED, V(if p.X > 200 then pit.x1 else 130, p.Y, p.Z))
		end
	end
	task.wait()

	works.random = saved
end
