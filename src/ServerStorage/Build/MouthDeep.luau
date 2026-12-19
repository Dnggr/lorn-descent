-- Builds stage 3 of the Mouth (Build/MouthWays): from the pump house down to the drive floor at the feed's foot, where
-- the dispatch works gives way to the Works that powers and cools the building. Called by Build/Proof in its first
-- pass, after stage 2; its own random stream, so the rest of the Mouth is placed as it was.
--
-- What the well becomes on the way down: the cable vaults step in from the left wall (their roof at -640), the switch
-- house from the far wall (its roof at -736), a pump hall opens out of the right wall (-776 to -560), two cooling
-- stacks stand up out of the haze, and the bus bridge spans the well from the hall to the vaults, by way of the feed's
-- tower. The drive floor round the tower's foot is the Works: the feed's drive, the switchboards, the loading house
-- (the last of dispatch). Under it all of it goes on down into the haze.
local Works = require(script.Parent.Works)

local V = Vector3.new

return function(works, W, ctx)
	local S, H = W.stands, W.holds
	local deep = Works.FLOOR
	local saved = works.random
	works.random = Random.new(1931)
	local r = works.random
	local DRIVE = W.DRIVE
	local PUMPS_TOP = W.PUMPS

	local function root(part: Part): Part
		part:SetAttribute("Root", true)
		return part
	end
	local function glow(name: string, cf: CFrame, size: Vector3, dim: number?): Part
		local part = works:part(name, "glass", cf, size, false)
		part.Material = Enum.Material.Neon
		part.Color = Works.LAMP:Lerp(Color3.new(0, 0, 0), dim or 0.5)
		part.CastShadow = false
		return part
	end
	-- the face of a mass: storey bands, ribs, dark openings and a few lit, along a face from a to b (both on the face,
	-- at any height), facing out along normal, from top down to bottom (no finer than the haze shows)
	local function face(a: Vector3, b: Vector3, normal: Vector3, top: number, bottom: number, openings: number)
		local along = V(b.X - a.X, 0, b.Z - a.Z)
		local length = along.Magnitude
		local u = along.Unit
		local mid = V((a.X + b.X) / 2, 0, (a.Z + b.Z) / 2)
		local low = math.max(bottom, -1400)
		for y = top - 18, low, -36 do
			works:part("StoreyBand", "concrete", CFrame.lookAlong(mid + V(0, y, 0) + normal * 0.6, -normal), V(length, 2.4, 1.2), false)
		end
		for k = -length / 2 + 30, length / 2 - 20, 60 do
			works:part("Rib", "concrete", CFrame.lookAlong(mid + u * k + V(0, (top + low) / 2, 0) + normal * 1.4, -normal), V(4, top - low, 2.8), false)
		end
		for _ = 1, openings do
			local k = r:NextNumber(-length / 2 + 20, length / 2 - 20)
			local y = top - 30 - 36 * r:NextInteger(0, math.floor((top - math.max(bottom, -1100)) / 36) - 1)
			local w = r:NextNumber(12, 40)
			local lit = r:NextNumber() < 0.12
			local cf = CFrame.lookAlong(mid + u * k + V(0, y, 0) + normal * 0.1, -normal)
			if lit then
				works:red(works:part("LitWindow", "glass", cf, V(w, 4, 0.2), false)) -- (a room the Lorn still keeps lit)
			else
				works:part("Opening", "dark", cf, V(w, if r:NextNumber() < 0.5 then 5 else 8, 0.2), false)
			end
			works:part("Sill", "concrete", cf * CFrame.new(0, -3, -0.4), V(w + 1.2, 0.7, 0.9), false)
		end
	end
	-- a davit: a post up from a deck's foot point, an arm out to its eye (the hold)
	local function davit(foot: Vector3, at: Vector3)
		works:block("DavitPost", "rust", foot + V(-0.6, 0, -0.6), V(foot.X + 0.6, at.Y + 3, foot.Z + 0.6))
		works:block("DavitFoot", "rust", foot + V(-1.4, 0, -1.4), foot + V(1.4, 0.6, 1.4), false)
		works:bar("DavitArm", "rust", V(foot.X, at.Y + 2, foot.Z), at + V(0, 2, 0), 1, 1.4)
		works:bar("DavitFall", "soot", at + V(0, 2, 0), at + V(0, 1, 0), 0.3, 0.3, false)
	end
	-- bus bars on insulator posts along a line: three bars, the posts every step
	local function busBars(a: Vector3, b: Vector3, out: Vector3, step: number)
		local length = (b - a).Magnitude
		for k = 0, 2 do
			local o = out * (1.6 + k * 2.2)
			works:bar("BusBar", "worn", a + o + V(0, 2.2, 0), b + o + V(0, 2.2, 0), 0.6, 1.6, false).CastShadow = false
		end
		for t = 0, length, step do
			local p = a:Lerp(b, t / math.max(length, 1))
			works:bar("BusArm", "rust", p, p + out * 7.6, 0.6, 0.6, false)
			for k = 0, 2 do
				local q = p + out * (1.6 + k * 2.2)
				local ins = works:part("Insulator", "lip", CFrame.new(q + V(0, 1.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), V(2.2, 0.9, 0.9), false)
				ins.Shape = Enum.PartType.Cylinder
			end
		end
	end
	-- an insulator string hanging from at, n discs
	local function string_(at: Vector3, n: number)
		for i = 0, n - 1 do
			local disc = works:part("InsulatorDisc", "lip", CFrame.new(at - V(0, 0.6 + i * 0.9, 0)) * CFrame.Angles(0, 0, math.rad(90)), V(0.35, 2.2, 2.2), false)
			disc.Shape = Enum.PartType.Cylinder
			disc.CastShadow = false
		end
		works:bar("StringRod", "soot", at, at - V(0, 0.6 + n * 0.9, 0), 0.25, 0.25, false)
	end
	-- a cooling stack: a concrete shell from the pit's floor up to under its fan deck (the stand, wider than the
	-- stack), the deck's brackets, the fan's housing (fanAt), the steam going up the well
	local function stack(name: string, centre: Vector3, d: number, fanAt: Vector3)
		local stand = S[name]
		local top = stand.cf.Y + stand.size.Y / 2
		local under = top - stand.size.Y
		root(works:cylinder("StackShell", "wall", V(centre.X, deep, centre.Z), V(centre.X, under - 2, centre.Z), d))
		works:cylinder("StackRim", "concrete", V(centre.X, under - 4, centre.Z), V(centre.X, under - 2, centre.Z), d + 2)
		for y = under - 46, -1300, -44 do
			works:cylinder("StackBand", "concrete", V(centre.X, y - 1.2, centre.Z), V(centre.X, y + 1.2, centre.Z), d + 1.2, false)
		end
		works:stand(name, "grating", stand)
		local c, half = stand.cf.Position, stand.size / 2
		-- the deck on a grillage: edge beams all round, beams across over the shell, struts down to the shell
		for _, s in { -1, 1 } do
			works:block("DeckEdge", "steel", V(c.X - half.X, under - 3, c.Z + s * half.Z), V(c.X + half.X, under, c.Z + s * (half.Z - 1.4)))
			works:block("DeckEdge", "steel", V(c.X + s * half.X, under - 3, c.Z - half.Z), V(c.X + s * (half.X - 1.4), under, c.Z + half.Z))
		end
		for k = -1, 1 do
			works:block("DeckBeam", "rust", V(c.X - half.X, under - 2.4, centre.Z + k * d * 0.3 - 0.6), V(c.X + half.X, under, centre.Z + k * d * 0.3 + 0.6))
		end
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				local corner = V(c.X + sx * (half.X - 1), under - 2.4, c.Z + sz * (half.Z - 1))
				local shell = V(centre.X + sx * d * 0.3, under - 22, centre.Z + sz * d * 0.3)
				works:bar("DeckStrut", "rust", corner, shell, 1, 1)
			end
		end
		-- the fan: its housing, the motor on it, and what it blows up the well
		works:cylinder("FanHousing", "steel", fanAt, fanAt + V(0, 5, 0), 14)
		works:cylinder("FanMotor", "rust", fanAt + V(0, 5, 0), fanAt + V(0, 8.5, 0), 5)
		works:cylinder("FanGrille", "soot", fanAt + V(0, 5, 0), fanAt + V(0, 5.2, 0), 13, false)
		local vent = works:part("Steam", "dark", CFrame.new(fanAt + V(0, 5.4, 0)), V(10, 0.2, 10), false)
		vent.Transparency = 1
		local steam = Instance.new("ParticleEmitter")
		steam.Texture = "rbxasset://textures/particles/smoke_main.dds"
		steam.Color = ColorSequence.new(Color3.fromRGB(214, 212, 206))
		steam.LightInfluence = 1
		steam.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 4), NumberSequenceKeypoint.new(1, 15) })
		steam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.75), NumberSequenceKeypoint.new(0.6, 0.88), NumberSequenceKeypoint.new(1, 1) })
		steam.Lifetime = NumberRange.new(6, 9)
		steam.Rate = 1.6
		steam.Speed = NumberRange.new(10, 16)
		steam.EmissionDirection = Enum.NormalId.Top
		steam.SpreadAngle = Vector2.new(9, 9)
		steam.Parent = vent
	end
	-- a lift car stopped where its safety gear caught: the roof (the stand), its sides and gates, the gear's arms out to
	-- the guide posts of its shaft (x 74 and 126), the ropes gone
	local function stoppedCar(name: string)
		local stand = S[name]
		local roof = works:stand(name, "chequer", stand)
		local c, half = stand.cf.Position, stand.size / 2
		local top = c.Y + half.Y
		local under = top - stand.size.Y
		local x0, x1, z0, z1 = c.X - half.X, c.X + half.X, c.Z - half.Z, c.Z + half.Z
		works:block("CarFloor", "steel", V(x0, under - 13, z0), V(x1, under - 12, z1))
		for _, x in { x0 + 0.3, x1 - 0.3 } do
			works:block("CarSide", "rust", V(x - 0.3, under - 12, z0), V(x + 0.3, under, z1))
		end
		for _, z in { z0 + 0.3, z1 - 0.3 } do
			works:block("CarSide", "rust", V(x0, under - 12, z - 0.3), V(x1, under - 5, z + 0.3))
			works:block("CarGate", "soot", V(x0 + 1, under - 5, z - 0.2), V(x1 - 1, under - 1, z + 0.2), false)
		end
		-- (the gear's arms at each end of the car that is by a line of posts: they reach back to it)
		for _, post in { 16, 112, 186, 234 } do
			for _, z in { z0, z1 } do
				if math.abs(post - z) < 8 then
					for _, s in { { 75.5, x0 }, { x1, 124.5 } } do
						works:block("SafetyGear", "rust", V(s[1], under - 4, math.min(z, post) - 1), V(s[2], under - 1, math.max(z, post) + 1))
					end
				end
			end
		end
		-- the broken ends of its ropes, on the sling beam
		works:block("SlingBeam", "rust", V(x0, top, c.Z - 0.6), V(x1, top + 1, c.Z + 0.6), false)
		for _, x in { c.X - 3, c.X + 3 } do
			works:bar("RopeEnd", "soot", V(x, top + 1, c.Z), V(x + r:NextNumber(-1, 1), top + 4 + r:NextNumber(0, 3), c.Z + r:NextNumber(-1, 1)), 0.35, 0.35, false)
		end
		return roof
	end

	--------------------------------------------------------------------------------------------------------------
	-- The well changes shape: the vaults, the switch house, the hall
	local pit = W.PIT
	-- the cable vaults, stepping in from the left wall: a mass with its roof at -640, a cornice out over its face where
	-- the roof is walked, the vaults' slots down its face
	root(works:block("VaultMass", "wall", V(pit.x0, deep, pit.z0), V(-160, -644, pit.z1)))
	works:block("VaultRoofSlab", "slab", V(pit.x0, -644, pit.z0), V(-160, -640, 300))
	works:block("VaultRoofSlab", "slab", V(pit.x0, -644, 420), V(-160, -640, pit.z1))
	works:stand("VaultRoof", "slab", S.VaultRoof)
	works:block("Cornice", "concrete", V(-141.4, -647, 300), V(-140, -644, 420), false)
	for z = 304, 418, 19 do
		works:block("CorniceBracket", "concrete", V(-160, -650, z - 1.2), V(-142, -644, z + 1.2))
		works:bar("CorniceStrut", "concrete", V(-160, -662, z), V(-146, -649, z), 1.4, 2)
	end
	for _, span in { { pit.z0, 300 }, { 420, pit.z1 } } do
		works:block("Parapet", "concrete", V(-162.4, -640, span[1]), V(-160, -637.4, span[2]), false)
	end
	-- on the roof: ventilator hoods over the vaults, cable trench covers, a cable drum left on its stand
	for _, z in { 60, 130, 200, 470, 530 } do
		works:block("VentHood", "steel", V(-200, -640, z - 5), V(-186, -633, z + 5))
		works:block("VentLouvre", "dark", V(-186.1, -638, z - 4), V(-186, -634.5, z + 4), false)
	end
	works:block("TrenchCover", "steel", V(-212, -640, 300), V(-206, -639.7, 420), false)
	works:cylinder("CableDrum", "wood", V(-200, -634, 346), V(-200, -634, 354), 12)
	works:block("DrumStand", "rust", V(-204, -640, 345), V(-196, -638, 355))
	face(V(-160, 0, pit.z0), V(-160, 0, pit.z1), Vector3.xAxis, -644, -1300, 22)
	-- the switch house, stepping in from the far wall: its roof the switchyard, its face the switch rooms' windows
	root(works:block("SwitchMass", "wall", V(-160, -946, 470), V(pit.x1, -740, pit.z1))) -- (the cathedral under it: Build/MouthWorks)
	works:stand("SwitchRoof", "slab", S.SwitchRoof)
	works:block("SwitchRoofSlab", "slab", V(100, -740, 470), V(pit.x1, -736, pit.z1))
	for x = -150, 96, 22 do
		works:block("RoofBracket", "concrete", V(x - 1.2, -748, 457), V(x + 1.2, -740, 470))
	end
	works:block("RoofFascia", "concrete", V(-158, -742, 455.6), V(100, -740, 457), false)
	face(V(-160, 0, 470), V(pit.x1, 0, 470), -Vector3.zAxis, -740, -946, 24) -- (the cathedral under it)
	-- the switch room windows, lit: a strip under the roof and one over the drive floor
	for _, y in { -770, -870 } do
		for x = -120, 190, 34 do
			if not (y == -870 and x > -20 and x < 60) then
				if y == -870 and (x + 120) % 68 ~= 0 then -- (over the drive floor, every other one dark)
					works:part("Opening", "dark", CFrame.new(x, y, 469.9), V(20, 5, 0.2), false)
				else
					glow("SwitchWindow", CFrame.new(x, y, 469.9), V(20, 5, 0.2), if r:NextNumber() < 0.6 then 0.55 else 0.8)
				end
				works:block("Mullion", "concrete", V(x - 0.5, y - 3, 469.3), V(x + 0.5, y + 3, 470), false)
			end
		end
	end
	-- the switchyard on the roof: portals of steel, the bus bars strung between on insulator strings, transformers
	for _, x in { 20, 80, 140, 200 } do
		for _, z in { 484, 546 } do
			works:block("PortalLeg", "steel", V(x - 1, -736, z - 1), V(x + 1, -708, z + 1))
		end
		works:block("PortalBeam", "steel", V(x - 1.2, -710, 482), V(x + 1.2, -707, 548))
		for k = 0, 2 do
			string_(V(x, -710, 500 + k * 14), 5)
		end
	end
	for k = 0, 2 do
		works:bar("Conductor", "soot", V(20, -715.4, 500 + k * 14), V(200, -715.4, 500 + k * 14), 0.5, 0.5, false)
	end
	for _, x in { 50, 110, 170 } do
		works:block("Transformer", "steel", V(x - 7, -736, 520), V(x + 7, -722, 536))
		for f = -6, 6, 2 do
			works:block("CoolingFin", "rust", V(x + f - 0.2, -735, 536), V(x + f + 0.2, -724, 539), false)
		end
		for k = -1, 1 do
			works:cylinder("Bushing", "lip", V(x + k * 4, -722, 528), V(x + k * 4, -718, 528), 1.2, false)
		end
	end

	-- the pump hall, cut open in the right wall (Proof leaves the wall out from -776 to -560 between z 236 and 540)
	local HALL = { x0 = pit.x1, x1 = 360, z0 = 236, z1 = 540, floor = -776, ceiling = -560 }
	root(works:block("HallSlab", "wall", V(HALL.x0, HALL.floor - 20, HALL.z0 - 20), V(HALL.x1 + 20, HALL.floor, HALL.z1 + 20)))
	root(works:block("HallBack", "wall", V(HALL.x1, HALL.floor, HALL.z0 - 20), V(HALL.x1 + 20, HALL.ceiling, HALL.z1 + 20)))
	root(works:block("HallRoof", "wall", V(260, HALL.ceiling, HALL.z0 - 20), V(HALL.x1 + 20, HALL.ceiling + 30, HALL.z1 + 20)))
	root(works:block("HallEnd", "wall", V(260, HALL.floor, HALL.z0 - 20), V(HALL.x1, HALL.ceiling, HALL.z0)))
	root(works:block("HallEnd", "wall", V(260, HALL.floor, HALL.z1), V(HALL.x1, HALL.ceiling, HALL.z1 + 20)))
	works:stand("HallFloor", "cast", S.HallFloor)
	-- the hall's front: the plate girder the wall above stands on, two columns under it
	works:block("HallLintel", "steel", V(HALL.x0, HALL.ceiling - 14, HALL.z0), V(HALL.x0 + 7, HALL.ceiling, HALL.z1))
	works:block("LintelFlange", "rust", V(HALL.x0 - 1, HALL.ceiling - 15, HALL.z0), V(HALL.x0 + 8, HALL.ceiling - 14, HALL.z1), false)
	for _, z in { 400, 470 } do
		works:block("HallColumn", "concrete", V(HALL.x0 + 1, HALL.floor + 6, z - 3), V(HALL.x0 + 7, HALL.ceiling - 15, z + 3))
		works:block("ColumnFoot", "concrete", V(HALL.x0, HALL.floor, z - 4), V(HALL.x0 + 8, HALL.floor + 6, z + 4))
	end
	-- the back wall: pilasters, the coolant headers the machines are piped to, the crane's back rail on corbels
	for z = HALL.z0 + 20, HALL.z1 - 10, 40 do
		works:block("Pilaster", "concrete", V(HALL.x1 - 2.4, HALL.floor, z - 2), V(HALL.x1, HALL.ceiling, z + 2), false)
	end
	for _, p in { { -742, 12 }, { -758, 9 } } do
		works:cylinder("Header", "steel", V(HALL.x1 - 8, p[1], HALL.z0), V(HALL.x1 - 8, p[1], HALL.z1), p[2])
	end
	for z = HALL.z0 + 20, HALL.z1 - 10, 40 do
		works:block("HeaderSaddle", "rust", V(HALL.x1 - 14, -752, z - 1), V(HALL.x1, -748, z + 1))
	end
	local base = -574
	works:block("CraneRail", "rust", V(HALL.x1 - 6, base - 6, HALL.z0), V(HALL.x1, base, HALL.z1))
	works:block("CraneRail", "rust", V(HALL.x0 + 9, base - 6, HALL.z0), V(HALL.x0 + 14, base, HALL.z1))
	for z = HALL.z0 + 10, HALL.z1, 48 do
		works:block("RailHanger", "steel", V(HALL.x0 + 10.6, base, z - 0.8), V(HALL.x0 + 12.4, HALL.ceiling, z + 0.8))
	end
	local drum = works:bridge(H.HC1.at.Z, HALL.x0 + 12, HALL.x1 - 3, H.HC1.at.X, base)
	works:cables(drum, H.HC1.at + V(0, 3, 0), 1.2)
	works:hold("HC1", H.HC1.at, "hookBlock")
	-- each a circulating pump as a works has them: a plinth, a bedplate, the pump's round casing standing on it with
	-- its flanges and the bolt circle on its cover, the suction branch in on the well's side and the discharge out on
	-- the other, a stool on the cover carrying the motor over a guarded coupling
	local function machine(x0: number, z0: number, top: number, deck: boolean)
		local x1, z1 = x0 + 46, z0 + 36
		local xc, zc = (x0 + x1) / 2, (z0 + z1) / 2
		local base = HALL.floor + 8 -- (the hall's floor slab stands 6 over the machines' footings)
		local cover = top - 12
		works:block("CasingPlinth", "concrete", V(x0 - 2, HALL.floor, z0 - 2), V(x1 + 2, base, z1 + 2))
		works:block("Bedplate", "rust", V(x0 + 1, base, z0 + 1), V(x1 - 1, base + 2, z1 - 1))
		works:cylinder("PumpCasing", "sheet", V(xc, base + 2, zc), V(xc, cover, zc), 34).CastShadow = true
		for _, y in { base + 2, cover - 1.4 } do
			works:cylinder("CasingFlange", "rust", V(xc, y, zc), V(xc, y + 1.4, zc), 37, false)
		end
		works:cylinder("CasingBelly", "steel", V(xc, base + 9, zc), V(xc, base + 15, zc), 36, false)
		for k = 0, 7 do -- the bolt circle on the cover's flange
			local a = k * math.pi / 4
			local at = V(xc + math.cos(a) * 17.6, cover, zc + math.sin(a) * 17.6)
			works:cylinder("Bolt", "soot", at, at + V(0, 1, 0), 1.2, false).CastShadow = false
		end
		-- the suction branch in from the well's side, flanged where it was broken off
		local y = base + 12
		works:cylinder("SuctionBranch", "steel", V(x0 - 3, y, zc), V(xc - 14, y, zc), 9)
		works:cylinder("BranchFlange", "rust", V(x0 - 3.5, y, zc), V(x0 - 1.8, y, zc), 13, false)
		works:block("BranchFoot", "concrete", V(x0 - 2, base, zc - 3), V(x0 + 3, y - 4.5, zc + 3))
		-- the stool on the cover, the coupling guard in it, the motor or the deck over it
		works:block("MotorStool", "steel", V(xc - 11, cover, zc - 11), V(xc + 11, top - 2, zc + 11))
		works:block("CouplingGuard", "rust", V(xc - 4, cover + 1, zc - 11.6), V(xc + 4, cover + 7, zc - 11), false)
		works:block("GuardMesh", "dark", V(xc - 3.2, cover + 1.8, zc - 11.7), V(xc + 3.2, cover + 6.2, zc - 11.6), false).CastShadow = false
		-- its discharge into the header on the back wall, a valve on it, the gauge still lit
		if x0 >= 300 then -- the back row: into the headers on the back wall
			works:cylinder("Discharge", "steel", V(xc + 12, -742, zc), V(HALL.x1 - 8, -742, zc), 7)
			works:cylinder("DischargeValve", "rust", V(x1 + 2, -742, zc), V(x1 + 5, -742, zc), 11)
			works:cylinder("ValveWheel", "redsteel", V(x1 + 3.5, -734, zc), V(x1 + 3.5, -734, zc + 0.6), 5, false)
			works:bar("ValveSpindle", "rust", V(x1 + 3.5, -742, zc), V(x1 + 3.5, -734, zc), 0.5, 0.5, false)
		else -- the front row: down into the culvert under the floor
			works:cylinder("Discharge", "steel", V(xc + 12, -760, zc), V(x1 + 6, -760, zc), 7)
			works:cylinder("DischargeFlange", "rust", V(x1 - 0.5, -760, zc), V(x1 + 1, -760, zc), 10.5, false)
			works:cylinder("Discharge", "steel", V(x1 + 6, -756.5, zc), V(x1 + 6, HALL.floor, zc), 7)
		end
		works:block("GaugePost", "rust", V(x0 - 1, base, zc + 9), V(x0, top - 22, zc + 10), false)
		works:red(glow("Gauge", CFrame.new(x0 - 1.15, top - 23, zc + 9.5), V(0.2, 2.4, 2.4), 0.45))
		if deck then
			works:stand("Casing", "chequer", S.Casing)
			works:block("DeckFrame", "steel", V(x0, top - 4, z0), V(x1, top - 2, z1))
			for x = x0 + 4, x1 - 2, 12 do
				works:block("DeckBracket", "rust", V(x - 0.6, top - 5, z1), V(x + 0.6, top - 2, S.Casing.cf.Z + S.Casing.size.Z / 2))
			end
			for _, cx in { x0 + 1, x1 - 2 } do -- (its corners on posts down to the bedplate)
				for _, cz in { z0 + 1, z1 - 2 } do
					works:block("DeckPost", "steel", V(cx, base + 2, cz), V(cx + 1, top - 4, cz + 1))
				end
			end
		else
			works:cylinder("Motor", "rust", V(xc, top - 2, zc), V(xc, top + 14, zc), 26)
			works:cylinder("MotorBell", "steel", V(xc, top + 14, zc), V(xc, top + 17, zc), 16)
		end
	end
	machine(240, 264, -718, true)
	machine(300, 264, -724, false)
	machine(244, 386, -722, false)
	machine(300, 386, -726, false)
	machine(244, 470, -724, false)
	machine(300, 470, -720, false)
	davit(V(269, -718, 309.2), H.CL1.at)
	works:hold("CL1", H.CL1.at, "davit")
	-- the bus bar gallery on the wall over the hall's mouth, and the stair down the wall to it from the pump house
	works:stair("BusStair", S.BusStair, nil, pit.x1)
	works:gallery("BusGallery", S.BusGallery, pit.x1)
	busBars(V(pit.x1 - 0.5, -578, 66), V(pit.x1 - 0.5, -578, 236), V(-1, 0, 0), 16)
	for _, z in { 120, 200 } do
		string_(V(pit.x1 - 4, -566, z), 4)
		works:block("StringBracket", "rust", V(pit.x1 - 5, -566, z - 0.5), V(pit.x1, -565, z + 0.5))
	end

	--------------------------------------------------------------------------------------------------------------
	-- (i) the mains: the suction mains out from under the pump house floor, down past the caissons on saddles
	do
		local s = S.SuctionMain
		works:stand("SuctionMain", "grating", s)
		local cf, size = s.cf, s.size
		local look, right, up = cf.LookVector, cf.RightVector, cf.UpVector
		local half = size.Z / 2
		local d = 7
		for _, side in { -1, 1 } do
			local off = right * (side * 3.4) - up * (size.Y / 2 + d / 2)
			works:cylinder("SuctionPipe", "steel", cf.Position - look * (half + 4) + off, cf.Position + look * (half - 2) + off, d)
			for k = -half + 8, half - 4, 22 do
				local at = cf.Position + look * k + off
				works:part("Flange", "rust", CFrame.lookAlong(at, look) * CFrame.Angles(0, math.rad(90), 0), V(1.2, d + 1.4, d + 1.4), false).Shape = Enum.PartType.Cylinder
			end
		end
		local rail = cf.Position + right * (size.X / 2 - 0.4) + up * (size.Y / 2)
		works:railing(rail - look * (half - 2), rail + look * (half - 4))
		-- the saddles: where the mains pass a caisson, a bracket out of it carries them
		for _, z in { 72, 216 } do
			local t = (z - 64) / (300 - 64)
			local y = -520 + (-640 + 520) * t - size.Y - d - 1
			works:block("Saddle", "rust", V(-166, y - 3, z - 3), V(-144, y + 1.5, z + 3))
			works:bar("SaddleStrut", "rust", V(-166, y - 16, z), V(-148, y - 3, z), 1.4, 2)
		end
		works:block("MainSeat", "concrete", V(-160, -652, 290), V(-144, -644, 302))
	end
	-- the cable gallery on the vaults' face, the cables racked over it, the hoist beam out of the cornice
	works:gallery("CableGallery", S.CableGallery, -160)
	for k = 1, 5 do
		works:bar("Cable", "soot", V(-159.4 + k * 0.1, -712 + k * 1.3, 350), V(-159.4 + k * 0.1, -712 + k * 1.3, 470), 0.8, 0.8, false)
	end
	for z = 360, 465, 26 do
		works:block("CableBracket", "rust", V(-160, -712.6, z - 0.5), V(-155, -711.8, z + 0.5), false)
	end
	davit(V(-141.2, -640, 406), H.VB1.at)
	works:hold("VB1", H.VB1.at, "eye")
	-- the switch house's gallery and the stair down its face to the drive floor
	works:gallery("SwitchGallery", S.SwitchGallery, nil, 470)
	works:stair("SwitchStair", S.SwitchStair, 470)
	davit(V(-124, -736, 457.2), H.SR1.at)
	works:hold("SR1", H.SR1.at, "eye")

	-- (l) the stacks and the flue between them
	stack("StackA", V(-100, 0, 72), 44, V(-122, -605, 58))
	stack("StackB", V(-100, 0, 262), 44, V(-120, -690, 272))
	davit(V(-94, -520, 63.2), H.PH1.at)
	works:hold("PH1", H.PH1.at, "davit")
	davit(V(-94, -690, 293.2), H.SB2.at)
	works:hold("SB2", H.SB2.at, "davit")
	do
		local s = S.Flue
		works:stand("Flue", "sheet", s)
		local cf, size = s.cf, s.size
		local look, right, up = cf.LookVector, cf.RightVector, cf.UpVector
		local half = size.Z / 2
		works:part("FlueDuct", "steel", cf * CFrame.new(0, -size.Y / 2 - 5, 0), V(size.X - 1, 9, size.Z + 6))
		for k = -half + 6, half - 4, 14 do
			works:part("DuctBand", "rust", cf * CFrame.new(0, -size.Y / 2 - 5, k), V(size.X, 10, 0.8), false)
		end
		for _, side in { -1, 1 } do
			local rail = cf.Position + right * (side * (size.X / 2 - 0.4)) + up * (size.Y / 2)
			works:railing(rail - look * (half - 2), rail + look * (half - 2))
		end
	end

	-- (k) the stock lifts' cars, stopped each a little lower down the bank; the davit on the pump house floor
	stoppedCar("LiftD")
	stoppedCar("LiftE")
	stoppedCar("LiftF")
	davit(V(106, -520, 63.2), H.LF3.at)
	works:hold("LF3", H.LF3.at, "davit")

	-- the feed's foot: its deck on the east face where the bus bridge comes in, the deck on its north face, the hoist
	-- beam over the lifts, the loading house under the deck
	local F = Works.FEED
	works:stand("FeedEast", "chequer", S.FeedEast)
	works:stand("FeedNorth", "chequer", S.FeedNorth)
	for _, z in { 266, 290, 314, 338 } do
		works:block("DeckGirder", "steel", V(F.x1 + 3, -779, z - 1), V(92, -773, z + 1))
	end
	for _, z in { F.z0, F.z1 } do
		works:bar("DeckKnee", "rust", V(F.x1 + 3, -806, z), V(80, -779, z), 1.2, 1.2)
	end
	for _, x in { 0, 24, 48 } do
		works:block("DeckGirder", "steel", V(x - 1, -779, F.z1 + 3), V(x + 1, -773, 342))
		works:bar("DeckKnee", "rust", V(x, -806, F.z1 + 3), V(x, -779, 334), 1.2, 1.2)
	end
	works:hoistBeam(H.FT1.at, F.x1 + 1) -- (into the girt it is bolted to, between two columns)
	works:hold("FT1", H.FT1.at, "eye")
	davit(V(91.2, -770, 300), H.FB1.at)
	works:hold("FB1", H.FB1.at, "eye")
	do -- the loading house: walls back from its roof's edge under a canopy, the door into the tower, a lamp
		local y0, y1 = DRIVE, -858
		-- its walls of dark brick-faced concrete, on a plinth, a band at each floor; the front is mostly door
		works:block("HouseWall", "housewall", V(56, y0, 262), V(66, y1, 264))
		works:block("HouseWall", "housewall", V(94, y0, 262), V(104, y1, 264))
		works:block("HouseWall", "housewall", V(66, y0 + 22, 262), V(94, y1, 264))
		works:block("HouseWall", "housewall", V(102, y0, 264), V(104, y1, 330))
		works:block("HouseWall", "housewall", V(56, y0, 328), V(102, y1, 330))
		works:block("HouseWall", "housewall", V(F.x1 + 3, y0, 264), V(58, y1, 328))
		works:block("HousePlinth", "concrete", V(55.4, y0, 261.4), V(66, y0 + 3, 262), false)
		works:block("HousePlinth", "concrete", V(94, y0, 261.4), V(104.6, y0 + 3, 262), false)
		for _, y in { -906, -884 } do
			works:block("HouseBand", "concrete", V(55.4, y - 0.8, 261.4), V(104.6, y + 0.8, 262), false)
		end
		works:stand("LoadHouse", "slab", S.LoadHouse)
		-- the davit's landing: the roof run on past the east wall on brackets, a fascia on its edge (short of the lift
		-- bank's guide posts at 110.4)
		for _, z in { 268, 292, 316 } do
			works:bar("LandingKnee", "rust", V(104, -874, z), V(109, -858.2, z), 1, 1)
		end
		works:block("LandingFascia", "rust", V(109.4, -861, 250.4), V(109.9, -857, 319.6), false)
		works:stand("HouseRoofN", "slab", S.HouseRoofN) -- (where the stock chute goes off it)
		-- the doorway: dark inside, a steel frame and lintel, the door slid half across on its track
		works:block("Doorway", "dark", V(66, y0, 263.4), V(94, y0 + 22, 263.6), false).CastShadow = false
		for _, x in { 65, 94 } do
			works:block("DoorJamb", "steel", V(x, y0, 261.2), V(x + 1, y0 + 22, 263.4))
		end
		works:block("DoorLintel", "steel", V(64, y0 + 22, 261.2), V(96, y0 + 24, 263.4))
		works:block("SlidingDoor", "rust", V(78, y0 + 0.4, 260.6), V(96, y0 + 20, 261.2), false)
		for y = y0 + 4, y0 + 18, 7 do
			works:block("DoorRail", "steel", V(78, y, 260.4), V(96, y + 0.6, 260.6), false).CastShadow = false
		end
		works:block("DoorTrack", "steel", V(62, y0 + 20, 260.4), V(100, y0 + 21, 261.2), false)
		works:block("Threshold", "worn", V(66, y0, 261.2), V(94, y0 + 0.2, 263.4), false).CastShadow = false
		-- the canopy: a deck on cantilevers out of the wall, a deep fascia, its stays back to the wall
		works:block("Canopy", "steel", V(56, -861, 250), V(104, -858, 262))
		works:block("CanopyFascia", "rust", V(55.6, -866, 249.4), V(104.4, -858.4, 250.2), false)
		for x = 58, 102, 11 do
			works:block("Cantilever", "steel", V(x - 0.6, -865, 250.2), V(x + 0.6, -861, 262), false)
		end
		for _, x in { 60, 100 } do
			works:bar("CanopyStay", "rust", V(x, -856, 250.5), V(x, -876, 262), 0.8, 0.8)
		end
		glow("HouseWindow", CFrame.new(80, -880, 261.9), V(16, 3, 0.2), 0.55)
		davit(V(86, -855, 250.8), H.LH1.at)
		works:hold("LH1", H.LH1.at, "eye")
	end

	-- the bus bridge across the well, from the hall's floor to the vaults' face by way of the feed: a deck on two
	-- lattice trusses, the bus bars carried on its sides, the bay where they branch to the stacks
	local bridge = { "BusBridgeE", "BusBridgeW1", "BridgeBay", "BusBridgeW2" }
	for _, name in bridge do
		works:stand(name, "grating", S[name])
	end
	local deckUnder = -773
	for _, span in { { 92, pit.x1 + 2 }, { -158, -4 } } do
		for _, z in { 323.4, 340.6 } do
			works:truss(V(span[1], deckUnder, z), V(span[2], deckUnder, z), 14, Vector3.zAxis)
		end
		for x = span[1] + 2, span[2], 13 do
			works:block("CrossGirder", "rust", V(x - 0.6, deckUnder - 2.4, 323), V(x + 0.6, deckUnder, 341))
		end
		for _, z in { 323.4, 340.6 } do
			busBars(V(span[1] + 4, deckUnder - 14, z), V(span[2] - 4, deckUnder - 14, z), V(0, 0, if z < 330 then -1 else 1), 24)
		end
	end
	-- the bay: its frame on the truss, and the branch of bus bars up to the stack's fan
	works:block("BayFrame", "steel", V(-122, deckUnder - 4, 284), V(-120, deckUnder, 346))
	works:block("BayFrame", "steel", V(-82, deckUnder - 4, 284), V(-80, deckUnder, 346))
	works:block("BayFrame", "steel", V(-122, deckUnder - 4, 284), V(-80, deckUnder, 286))
	works:block("BayHanger", "rust", V(-102, deckUnder, 284.4), V(-98, -696, 285.6))
	-- the seats: on the hall's floor, on the vaults' face
	works:block("BridgeSeat", "concrete", V(pit.x1 - 4, -792, 318), V(pit.x1 + 8, -776, 346))
	works:block("BridgeSeat", "concrete", V(-162, -792, 318), V(-150, -786, 346))
	works:block("BridgeSeat", "concrete", V(-162, -786, 318), V(-156, -773, 346))

	--------------------------------------------------------------------------------------------------------------
	-- The vaults' stair down to the switch gallery
	works:stair("VaultStair", S.VaultStair, nil, -160)

	-- The drive floor: the feed's foot, where the Works drives it. Floor plates on a grillage borne by the vaults, the
	-- switch house, the tower's columns and a pier; the feed's drive motors on their beds, the switchboards along the
	-- switch house, the tower and the caissons and the stack coming up through it, the way on down off its edge.
	for _, name in { "Drive", "DriveN", "DriveE" } do
		works:stand(name, "cast", S[name])
	end
	local fu = DRIVE - 6
	-- the girders under it
	works:block("FloorCorbel", "concrete", V(-160, fu - 6, 350), V(-152, fu, 470))
	works:block("FloorCorbel", "concrete", V(-160, fu - 6, 462), V(104, fu, 470))
	works:block("EdgeGirder", "steel", V(-160, fu - 12, 350), V(-4, fu, 354))
	works:block("EdgeGirder", "steel", V(100, fu - 12, 200), V(104, fu, 470))
	works:block("EdgeGirder", "steel", V(54, fu - 12, 200), V(104, fu, 204))
	for _, x in { -120, -80, -40, 0, 24, 48, 78 } do
		works:block("FloorGirder", "steel", V(x - 1.5, fu - 10, if x >= 54 then 200 else 350), V(x + 1.5, fu, 470))
	end
	-- a pier of real thickness at the floor's open corner, down into the haze
	root(works:block("DrivePier", "wall", V(88, deep, 204), V(104, fu - 12, 222)))
	for y = fu - 60, -1300, -54 do
		works:block("PierBand", "concrete", V(87.4, y - 1, 203.4), V(104.6, y + 1, 222.6), false)
	end
	-- collars where the caisson, the stack and the lift post come up through
	works:block("Collar", "concrete", V(-66, DRIVE, 398), V(-46, DRIVE + 1, 418), false)
	works:block("Collar", "steel", V(71, DRIVE, 231), V(77, DRIVE + 1, 237), false)
	-- the floor's seams, its painted lanes
	for z = 380, 460, 30 do
		works:block("PlateSeam", "soot", V(-158, DRIVE, z - 0.15), V(-6, DRIVE + 0.04, z + 0.15), false).CastShadow = false
	end
	for x = -130, -10, 30 do
		works:block("PlateSeam", "soot", V(x - 0.15, DRIVE, 352), V(x + 0.15, DRIVE + 0.04, 468), false).CastShadow = false
	end
	works:block("Lane", "lip", V(-150, DRIVE, 372), V(-10, DRIVE + 0.05, 373), false).CastShadow = false
	works:block("Lane", "lip", V(60, DRIVE, 206), V(61, DRIVE + 0.05, 466), false).CastShadow = false
	-- the feed's drive: two motors on their beds north of the tower, shafts into it, a gearcase, the boot wheel in it
	for _, x in { 8, 40 } do
		works:block("MotorBed", "concrete", V(x - 8, DRIVE, 330), V(x + 8, DRIVE + 3, 368))
		works:cylinder("DriveMotor", "steel", V(x, DRIVE + 12, 336), V(x, DRIVE + 12, 362), 18)
		works:cylinder("MotorEnd", "rust", V(x, DRIVE + 12, 362), V(x, DRIVE + 12, 365), 12)
		for k = 0, 3 do
			works:cylinder("MotorRib", "rust", V(x, DRIVE + 12, 339 + k * 6), V(x, DRIVE + 12, 340 + k * 6), 19.4, false)
		end
		works:cylinder("DriveShaft", "worn", V(x, DRIVE + 12, F.z1 - 6), V(x, DRIVE + 12, 336), 3)
		local pilot = works:red(glow("MotorLamp", CFrame.new(x + 9.2, DRIVE + 16, 350), V(0.2, 1.4, 1.4), 0.35))
			-- the motor's running lamp: red on its own casing and the floor round it
			local light = Instance.new("PointLight")
			light.Range, light.Brightness, light.Color, light.Shadows = 30, 2.2, Works.RED_LIGHT, false
			light.Parent = pilot
	end
	works:block("Gearcase", "rust", V(-1, DRIVE + 3, F.z1 - 8), V(49, DRIVE + 21, F.z1 + 3))
	local boot = works:part("BootWheel", "rust", CFrame.new(24, DRIVE + 22, (F.z0 + F.z1) / 2) * CFrame.Angles(0, math.rad(90), 0), V(4, 26, 26), false)
	boot.Shape = Enum.PartType.Cylinder
	works:red(works:block("GearPilot", "glass", V(22.6, DRIVE + 16, F.z1 + 3), V(25.4, DRIVE + 17.4, F.z1 + 3.2), false)) -- (the drive's running lamp)
	works:block("BootAxle", "steel", V(22, DRIVE + 20, F.z0), V(26, DRIVE + 24, F.z1), false)
	-- the switchboards along the switch house, their gauges still lit
	for x = -150, -40, 11 do
		works:block("Switchboard", "steel", V(x, DRIVE, 462), V(x + 10, DRIVE + 9, 470))
		works:block("BoardFace", "soot", V(x + 0.5, DRIVE + 1, 461.8), V(x + 9.5, DRIVE + 8.4, 462), false)
		for k = 0, 1 do
			local dim = r:NextNumber() -- (drawn as before, so what follows is placed as it was)
			if k == 0 or dim < 0.5 then
				works:red(glow("Gauge", CFrame.new(x + 3 + k * 4, DRIVE + 6.6, 461.7), V(1.4, 1.4, 0.2), 0.35))
			else
				glow("Gauge", CFrame.new(x + 3 + k * 4, DRIVE + 6.6, 461.7), V(1.4, 1.4, 0.2), 0.75 + dim * 0.15) -- (dead, its glass grey)
			end
		end
	end
	works:block("BoardHood", "steel", V(-152, DRIVE + 9, 460), V(-28, DRIVE + 10, 470), false)
	-- the drive house's frame over the motors: columns, a runway girder, its crane parked over the gearcase
	for _, x in { -2, 50 } do
		works:block("FrameColumn", "steel", V(x - 1.5, DRIVE, 396), V(x + 1.5, -872, 399))
	end
	for _, x in { -2, 50 } do
		works:block("Runway", "steel", V(x - 1.5, -878, F.z1), V(x + 1.5, -872, 399))
	end
	works:block("RunwayTie", "steel", V(-4, -876, F.z1 - 2), V(52, -872, F.z1 + 3))
	works:block("ParkedCrane", "steel", V(-4, -872, 347), V(52, -868, 353))
	works:block("CraneTrolley", "rust", V(18, -868, 346), V(30, -864, 354))
	-- the control desk, the log on it, the pad
	works:block("ControlDesk", "steel", V(-96, DRIVE, 432), V(-80, DRIVE + 3.4, 438))
	works:block("DeskFace", "soot", V(-96, DRIVE + 3.4, 432), V(-80, DRIVE + 3.6, 435), false)
	glow("DeskLamp", CFrame.new(-92, DRIVE + 3.7, 433.5), V(0.8, 0.2, 0.8), 0.3)
	ctx.log("DriveLog", CFrame.new(-86, DRIVE + 3.7, 436) * CFrame.Angles(0, math.rad(6), 0), V(1.6, 0.06, 2), "Shift book", W.LOGS[4])
	ctx.pad("DrivePad", W.DRIVE_PAD)
	-- the way on down: off the floor's edge a stair, a landing on the vaults' face, the main going on down past it
	do
		local a, b = W.ONWARD, W.ONWARD + V(0, -70, -96)
		local s = W.lean(a, b, 10)
		works:stand("OnwardStair", "grating", S.OnwardStair, true)
		local n = math.floor(s.size.Z / 1.6)
		local look, up = s.cf.LookVector, s.cf.UpVector
		for i = 0, n - 1 do
			local at = s.cf.Position + look * (-s.size.Z / 2 + (i + 0.5) * s.size.Z / n) + up * (s.size.Y / 2)
			works:part("Step", "grating", CFrame.lookAlong(V(at.X, at.Y - 0.3, at.Z), V(look.X, 0, look.Z)), V(10, 0.5, 1.5), false)
		end
		for _, side in { -1, 1 } do
			local off = s.cf.RightVector * (side * 5.3)
			works:bar("Stringer", "rust", a + off - V(0, 0.6, 0), b + off - V(0, 0.6, 0), 0.4, 1.6)
			works:railing(a + off * 0.95, b + off * 0.95)
		end
		local landing = b + V(0, 0, -14)
		works:stand("OnwardLanding", "grating", S.OnwardLanding)
		for z = landing.Z - 12, b.Z, 10 do
			works:block("LandingBeam", "rust", V(-160, b.Y - 3, z - 0.5), V(landing.X + 6, b.Y - 1, z + 0.5))
		end
		works:block("StairHanger", "rust", V(a.X - 0.5, a.Y - 8, a.Z - 2), V(a.X + 0.5, a.Y, a.Z))
		-- (the main the landing serves, on down the vaults' face: Build/MouthWorks, the supply main)
	end

	--------------------------------------------------------------------------------------------------------------
	-- Lamps: the Works' own, few, each where someone would have worked
	for _, p in {
		{ V(213, -582, 208), V(pit.x1, -582, 208) }, -- the bus gallery
		{ V(HALL.x1 - 3, -700, 300), V(HALL.x1, -700, 300) }, -- the hall's back wall
		{ V(HALL.x1 - 3, -700, 430), V(HALL.x1, -700, 430) },
		{ V(H.HC1.at.X + 2, drum - 1.1, H.HC1.at.Z), nil }, -- the hall crane's trolley
		{ V(-158.6, -705, 410), V(-160, -705, 410) }, -- the cable gallery
		{ V(-158.6, -818, 452), V(-160, -818, 452) }, -- the switch gallery
		{ V(58, -764, F.z1), V(F.x1 + 3, -764, F.z1), Works.RED }, -- the feed deck (the tower's: red)
		{ V(66, -862.6, 256), V(66, -861, 256) }, -- under the canopy
		{ V(-60, DRIVE + 14, 460), V(-60, DRIVE + 14, 470) }, -- over the switchboards
		{ V(24, -873.6, 350), V(24, -872, 350) }, -- under the parked crane, over the motors
	} do
		works:lamp(p[1], 40, p[3], p[2])
	end
	-- lamps on posts: on the stacks' decks, the switch house's roof, along the bridge, over the stair down (the last
	-- few only their fittings lit)
	for _, p in { { V(-128, -605, 98), true }, { V(-72, -690, 290), true }, { V(-112, -736, 478), true },
		{ V(150, -772.5, 341.5), true }, { V(-40, -772.5, 341.5), true }, { V(98, DRIVE, 208), true },
		{ V(200, -772.5, 341.5), false }, { V(-110, -772.5, 341.5), false }, { V(-150, DRIVE, 352), false } } do
		local at = p[1]
		works:block("LampPost", "rust", at - V(0.4, 0, 0.4), at + V(0.4, 10, 0.4))
		local bulb = works:lamp(at + V(0, 10.9, 0), 40, nil, nil, p[2])
		if at == V(-128, -605, 98) then -- the fan deck's lamp, the one the pump house's edge looks down on
			local light = bulb:FindFirstChildOfClass("PointLight")
			light.Brightness, light.Range = 3.4, 52
		end
	end

	--------------------------------------------------------------------------------------------------------------
	-- From the pump house's edge, where the four ways go on down: what a works shows of itself there, nothing more.
	-- The paint of a loading edge worn through where men went over it, at each of the four places.
	local edgeZ = S.Pumps.cf.Z + S.Pumps.size.Z / 2
	for _, span in { { -160, -146 }, { -110, -90 }, { 90, 110 }, { 200, 214 } } do
		local x = span[1]
		while x < span[2] do
			local w = math.min(r:NextNumber(2.5, 6), span[2] - x)
			works:block("WornLip", "red", V(x, PUMPS_TOP, edgeZ - 2.2), V(x + w, PUMPS_TOP + 0.05, edgeZ - 0.4), false).CastShadow = false
			x += w + r:NextNumber(0.6, 2.2)
		end
	end
	-- (i) the suction main's gauge board at its head: two posts, the board, its gauges still lit, a lamp over it
	do
		local x0, x1, z = -170, -162, edgeZ - 3
		for _, x in { x0, x1 - 0.6 } do
			works:block("BoardPost", "rust", V(x, PUMPS_TOP, z - 0.3), V(x + 0.6, PUMPS_TOP + 9, z + 0.3), false)
		end
		works:block("GaugeBoard", "steel", V(x0, PUMPS_TOP + 3, z - 0.5), V(x1, PUMPS_TOP + 8.4, z - 0.3), false)
		for k = 0, 2 do
			local gauge = works:cylinder("BoardGauge", "glass", V(x0 + 1.6 + k * 2.4, PUMPS_TOP + 6.6, z - 0.5), V(x0 + 1.6 + k * 2.4, PUMPS_TOP + 6.6, z - 0.7), 1.7, false)
			works:red(gauge)
		end
		works:block("BoardLabel", "lip", V(x0 + 1, PUMPS_TOP + 4, z - 0.55), V(x1 - 1, PUMPS_TOP + 4.8, z - 0.5), false).CastShadow = false
		works:lamp(V((x0 + x1) / 2, PUMPS_TOP + 9.6, z - 1.8), 40, nil, V((x0 + x1) / 2, PUMPS_TOP + 8.2, z - 0.4))
	end
	-- (k) the stopped car's inspection lamp, on its roof's corner post, still burning
	do
		local roof = S.LiftD.cf.Y + S.LiftD.size.Y / 2
		works:block("CarLampPost", "rust", V(117.6, roof, 41.6), V(118.4, roof + 4, 42.4), false)
		works:lamp(V(118, roof + 4.6, 42), 40, Works.RED)
	end

	--------------------------------------------------------------------------------------------------------------
	-- What is under it all: far down in the haze the Lorn's own works still run, and their light comes up the well,
	-- red, on what goes on down past the drive floor: the tower's columns, the pier, a caisson. (Seen from near the
	-- drive floor; further off, the red slits far down the walls carry it: Build/Proof's deepWindows.)
	for _, p in { V(F.x0 - 3.2, -1010, F.z0), V(87.8, -1020, 213), V(-56, -990, 207.8) } do
		local ember = works:block("DeepEmber", "glass", p - V(0.3, 0.3, 0.3), p + V(0.3, 0.3, 0.3), false)
		ember.Transparency = 1
		ember.CastShadow = false
		ember:SetAttribute("Root", true) -- (held by what is down there, past what the Mouth builds)
		local light = Instance.new("PointLight")
		light.Range, light.Brightness, light.Color, light.Shadows = 60, 4, Works.RED_LIGHT, false
		light.Parent = ember
	end

	works.random = saved
end
