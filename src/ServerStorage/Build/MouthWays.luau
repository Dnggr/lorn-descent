-- The Mouth: the top of chapter I, rebuilt as a proof of the new descent. Chapter I is Dispatch: the works that
-- sent steel and stock UP, out of the Lorn's mouth, to the builders at the city's growing edge. What the player comes
-- down is that works cut open: a loading apron at the roof's edge, a dock jib, travelling cranes over the pit with
-- loads still slung, pipe racks and cable trays on one wall, the freight floors in the middle, dispatch offices on
-- the other wall, and a freight landing (the quay) far below where the four ways meet.
--
-- Pure data, in the Mouth's own space: origin at the middle of the apron's edge, +X across the pit, +Y up, +Z out
-- over the pit. Build/Proof places it at ORIGIN in the world. Every place a player stands is a box here, built as
-- exactly that by Build/Proof; every hold is a point, built as a ring, eye or hook block there. The ways are edges
-- between them, each proved by Movement/Reach (MouthWays_Test) and against the built parts (Build/MouthCheck).
local MouthWays = {}

MouthWays.ORIGIN = Vector3.new(8000, 0, 0)
MouthWays.PIT = { x0 = -220, x1 = 220, z0 = 0, z1 = 560 } -- the hole's walls, inside faces
MouthWays.QUAY = -220 -- the landing's floor

local V = Vector3.new

-- A floor: x0..x1 by z0..z1, its top at top.
local function box(x0: number, x1: number, z0: number, z1: number, top: number, thick: number?)
	local t = thick or 2
	return { cf = CFrame.new((x0 + x1) / 2, top - t / 2, (z0 + z1) / 2), size = V(x1 - x0, t, z1 - z0) }
end

-- A leaning slab or flight, from one point on its top to another (the middle of its two ends), width across.
local function lean(from: Vector3, to: Vector3, width: number, thick: number?)
	local t = thick or 2
	local middle = (from + to) / 2
	local look = CFrame.lookAt(middle, to)
	return { cf = look * CFrame.new(0, -t / 2, 0), size = V(width, t, (to - from).Magnitude), lean = true }
end
MouthWays.box, MouthWays.lean = box, lean

-- Where the player stands. piece says what it is a part of (Build/Proof builds it as that).
local S = {}
MouthWays.stands = S
S.Apron = box(-220, 220, -100, 0, 0, 6)
S.Apron.piece = "apron"
S.Quay = box(-215, 215, 480, 560, MouthWays.QUAY, 6)
S.Quay.piece = "quay"

-- (b) The racks: pipe racks and cable trays on the left wall, a run of bare wall between two of them, the
-- downcomer's catwalk, and the gantry stair to the quay.
S.R1 = box(-219, -207, 2, 92, -12)
S.R2 = box(-219, -207, 108, 170, -18)
S.R3 = box(-219, -207, 206, 270, -23)
S.D1 = lean(V(-213, -25, 272), V(-213, -142, 432), 12)
S.V1 = box(-219, -195, 432, 460, -143)
S.T1 = box(-219, -209, 476, 504, -149)
S.G1 = box(-219, -195, 508, 556, -156)
S.S1 = lean(V(-195, -156, 551), V(-162, -179, 551), 10)
S.ML = box(-162, -150, 546, 556, -179) -- the stair's half landing; the flight below it fell
S.ML2 = box(-138, -112, 546, 556, -182)
S.S2 = lean(V(-112, -182, 551), V(-62, -220, 551), 10)
for _, name in { "R1", "R2", "R3", "T1" } do
	S[name].piece = if name == "T1" then "tray" else "rack"
end
S.D1.piece, S.V1.piece, S.G1.piece, S.S1.piece, S.S2.piece, S.ML.piece, S.ML2.piece = "downcomer", "gallery", "gantry", "stair", "stair", "landing", "landing"

-- (c) The freight floors: storage floors on a column grid, broken; slabs that fell lean from one to the next.
S.F1 = box(-170, -60, 0, 72, -14, 3)
S.F1b = box(-190, -60, 88, 150, -20, 3) -- a torn piece reaches toward the racks: the crossover
S.L1 = lean(V(-130, -21, 150), V(-130, -66, 215), 40, 3)
S.F2 = box(-170, -60, 215, 300, -66, 3)
S.F2b = box(-170, -60, 316, 352, -72, 3)
S.F3 = box(-170, -60, 400, 440, -76, 3)
S.L2 = lean(V(-120, -77, 440), V(-120, -126, 505), 40, 3)
S.F4 = box(-170, -60, 505, 525, -127, 3)
for _, name in { "F1", "F1b", "F2", "F2b", "F3", "F4" } do
	S[name].piece = "floor"
end
S.L1.piece, S.L2.piece = "fallen", "fallen"

-- (a) The crane line: the dock jib, then loads still slung from the travelling cranes, swung between on the cranes'
-- hook blocks, and the last load lowered from on its own rope.
S.J1 = box(84, 96, 0, 130, -14)
S.G2 = box(86, 94, 200, 305, -26)
S.G4 = box(86, 94, 385, 470, -46)
S.K5 = box(80, 100, 448, 508, -140)
S.J1.piece, S.G2.piece, S.G4.piece, S.K5.piece = "jib", "load", "load", "cage"

-- (d) The offices: dispatch offices in the right wall, their fronts sheared off, floors open to the pit.
S.O1 = box(178, 219, 2, 110, -14, 3)
S.O2 = box(178, 219, 150, 230, -26, 3)
S.L3 = lean(V(199, -27, 230), V(199, -56, 270), 30, 3)
S.O3 = box(178, 219, 270, 350, -56, 3)
S.O4 = box(178, 219, 392, 440, -68, 3)
S.O5 = box(178, 219, 430, 470, -160, 3)
S.L4 = lean(V(199, -161, 470), V(199, -219, 545), 30, 3)
for _, name in { "O1", "O2", "O3", "O4", "O5" } do
	S[name].piece = "office"
end
S.L3.piece, S.L4.piece = "fallen", "fallen"

-- Stage 2: under the loading level. From the quay the four ways go back along the pit and down, through what a
-- dispatch works has below its quay (the store's basement with its chutes and bins, the stock bridge to the feed,
-- the low cranes, a bank of stock lifts), and the Works begins to show among it (a valve gallery, the coolant main
-- down the right wall, valve floors, bus bars), until they meet on the floor of the pump house at the near wall.
MouthWays.PUMPS = -520 -- the pump house floor, where the four ways of stage 2 meet
S.Pumps = box(-215, 215, 0, 64, MouthWays.PUMPS, 6)
S.Pumps.piece = "pumps"
-- (e) the basement: a cable gallery on the left wall, a pipe bridge hung under the store's raft, the chute out of
-- the store into a bin, the conveyor out of the bin down to the pump house
S.Cable = box(-219, -199, 404, 470, -236)
S.PipeBridge = box(-218, -120, 330, 424, -328, 3)
S.Chute = lean(V(-140, -328, 330), V(-140, -398, 230), 14)
S.Bins = box(-162, -110, 175, 232, -398)
S.Conveyor = lean(V(-150, -398, 175), V(-150, -520, 10), 10)
-- (f) the feed: hopper rims under the quay's front, the stock bridge across the pit to the feed, the feed's loading
-- platform, a valve floor, the stair down the near wall
S.Hopper = box(-40, 30, 436, 474, -236)
S.StockBridge = box(-46, 40, 314, 350, -255, 3) -- the stock bridge, in three lengths between its hangers
S.BridgeMid = box(40, 160, 314, 350, -255, 3)
S.BridgeEnd = box(160, 219.5, 314, 350, -255, 3)
S.LoadPlatform = box(-46, -9, 236, 322, -350, 3)
S.ValveFloor = box(-46, 4, 8, 236, -446, 3)
S.PumpStair = lean(V(4, -446, 18), V(104, -520, 18), 12)
-- (g) the cranes and the lifts: a load slung from the second crane, then the roofs of a bank of stock lifts stopped
-- at different heights, and the bus bar ramp
S.Bay = box(88, 112, 466, 480, -221.5) -- the quay's dock plate, let down over its edge for the crane
S.Slung = box(92, 108, 360, 410, -240)
S.LiftA = box(85, 115, 190, 230, -285)
S.LiftB = box(82, 120, 100, 200, -378)
S.LiftC = box(82, 120, 20, 110, -470)
S.Ramp = lean(V(82, -470, 46), V(12, -520, 46), 12)
S.BusDuct = lean(V(52, -255, 314), V(88, -378, 150), 4) -- the shortcut: down the bus duct's casing to the lift landing
-- (h) the right wall: a valve gallery, the coolant main down the wall from the stock bridge, its header
S.Valves = box(196, 219, 396, 470, -236) -- (runs on 8 past the cable gallery: a wall-run jumped a stride early still makes the bridge)
S.Main = lean(V(207, -255, 314), V(207, -424, 82), 12)
S.Header = box(186, 219, 40, 90, -424)
for name, piece in { Cable = "gallery", PipeBridge = "pipebridge", Chute = "chute", Bins = "bins", Conveyor = "conveyor",
	Hopper = "hopper", StockBridge = "stockbridge", BridgeMid = "stockbridge", BridgeEnd = "stockbridge", Bay = "dockplate", LoadPlatform = "platform", ValveFloor = "valvefloor", PumpStair = "stair",
	Slung = "load", LiftA = "lift", LiftB = "lift", LiftC = "lift", Ramp = "ramp", Valves = "gallery", Main = "main",
	Header = "header", BusDuct = "busduct" } do
	S[name].piece = piece
	S[name].stage = 2
end
S.Pumps.stage = 2
-- What of stage 2 already belongs to the Works (power and coolant), not to dispatch: it comes in by degrees, mostly
-- low down, and nothing marks it.
for _, name in { "PipeBridge", "Valves", "Main", "Header", "ValveFloor", "PumpStair", "Ramp", "BusDuct", "Pumps" } do
	S[name].works = true
end

-- Stage 3: under the pump house the well changes. The cable vaults step in from the left wall, the switch house from
-- the far wall, a pump hall opens out of the right wall, and the feed's tower comes up out of a floor of the Works at
-- the bottom. The four ways go back out along the pit and down through what keeps the building powered and cooled,
-- the stock lifts and the feed's own landings the last of dispatch, to the drive floor round the feed's foot.
MouthWays.DRIVE = -930 -- the drive floor, where the four ways of stage 3 meet
MouthWays.DRIVE_PAD = V(-70, MouthWays.DRIVE, 420) -- its checkpoint, by the control desk
MouthWays.ONWARD = V(-140, MouthWays.DRIVE, 350) -- the head of the stair off its edge, on down (not a way yet)
S.Drive = box(-160, -4, 350, 470, MouthWays.DRIVE, 6)
S.DriveN = box(-4, 54, 316, 470, MouthWays.DRIVE, 6)
S.DriveE = box(54, 104, 200, 470, MouthWays.DRIVE, 6)
-- (i) the mains: the pumps' suction mains out from under the pump house floor and down along the caissons, the roof
-- of the cable vaults, a cable gallery on the vaults' face, the switch house's roof
S.SuctionMain = lean(V(-153, -520, 64), V(-153, -640, 300), 12)
S.VaultRoof = box(-219, -140, 300, 420, -640, 4) -- (its edge a cornice out over the vaults' face)
S.CableGallery = box(-160, -110, 350, 470, -720)
S.SwitchRoof = box(-158, 100, 456, 558, -736, 4) -- (its edge out over the switch house's face)
S.SwitchGallery = box(-160, -100, 420, 470, -826)
S.SwitchStair = lean(V(-100, -826, 453), V(40, -930, 453), 12)
-- (l) the stacks: two cooling stacks up out of the haze, their fan decks wider than the stacks, the flue between them,
-- and the bus bridge's bay under the second
S.StackA = box(-132, -68, 40, 104, -605)
S.Flue = lean(V(-100, -605, 104), V(-100, -690, 230), 10)
S.StackB = box(-132, -68, 230, 294, -690)
S.BridgeBay = box(-122, -80, 284, 346, -770, 3)
S.BusBridgeW2 = box(-158, -122, 324, 340, -770, 3)
S.BusBridgeW1 = box(-80, -4, 324, 340, -770, 3)
S.VaultStair = lean(V(-150, -770, 340), V(-150, -826, 436), 12)
-- (j) the pump hall: a stair down the right wall, the bus bar gallery over the hall's mouth, the machines in the hall,
-- the hall's floor, and the bus bridge across the well to the feed
S.BusStair = lean(V(207, -520, 64), V(207, -590, 180), 12)
S.BusGallery = box(196, 219, 180, 236, -590)
S.Casing = box(240, 286, 264, 310, -718)
S.HallFloor = box(222, 358, 238, 538, -770, 6)
S.BusBridgeE = box(92, 222, 324, 340, -770, 3)
-- (k) the lifts and the feed: the lifts' landing at the pump house, two cars stopped lower in the bank, the feed's
-- deck where the bus bridge meets it, the loading house at the feed's foot
S.LiftD = box(82, 120, 40, 108, -610)
S.LiftE = box(82, 120, 114, 184, -626)
S.LiftF = box(82, 120, 190, 230, -642)
S.FeedEast = box(54, 92, 262, 342, -770, 3)
S.FeedNorth = box(-4, 54, 316, 342, -770, 3)
-- (played: lowered off the deck on the davit, the body swung out past the roof's east edge at 104 as often as not and
-- hung against the wall; the roof now runs on 5.5 past the wall as the davit's landing, on brackets)
S.LoadHouse = box(56, 109.5, 250, 320, -855, 3)
for name, piece in { Drive = "drive", DriveN = "drive", DriveE = "drive", SuctionMain = "main", VaultRoof = "vaultroof",
	CableGallery = "gallery", SwitchRoof = "switchroof", SwitchGallery = "gallery", SwitchStair = "stair", StackA = "stack",
	Flue = "flue", StackB = "stack", BridgeBay = "busbridge", BusBridgeW2 = "busbridge",
	BusBridgeW1 = "busbridge", VaultStair = "stair", BusStair = "stair", BusGallery = "gallery", Casing = "casing",
	HallFloor = "hall", BusBridgeE = "busbridge", LiftD = "lift", LiftE = "lift", LiftF = "lift", FeedEast = "feeddeck",
	FeedNorth = "feeddeck", LoadHouse = "loadhouse" } do
	S[name].piece = piece
	S[name].stage = 3
	-- dispatch, by degrees fewer: the stock lifts, the feed's deck and its loading house (the last of it touched)
	S[name].works = not (name == "LiftD" or name == "LiftE" or name == "LiftF" or name == "FeedEast" or name == "FeedNorth" or name == "LoadHouse")
end

-- Stage 3's lowerings after a play, made into moves: off the lift car on the feed's hoist beam and let go onto
-- the beam's walkway, down off it to the feed's deck; off the deck across the roofs of a bank of stopped lift cars
-- to the loading house's roof; down the stock chute off its roof to the drive floor; down the deck chute
-- off the pump's top deck to the hall's floor.
S.TowerFoot = box(58, 84, 312, 336, -756, 2)
-- (the cars of a bank of stock lifts stopped each 8 lower than the last, out from the loading house, either row in
-- turn; from the last the stock chute that fed the bank goes down to the drive floor)
local function car(i: number): (number, number, boolean)
	local x0 = 111 + 11 * (i - 1)
	return x0, x0 + 19, i % 2 == 1
end
MouthWays.liftCar = car
for i = 1, 5 do
	local x0, x1, far = car(i)
	S["LiftStep" .. i] = box(x0, x1, if far then 288 else 258, if far then 312 else 280, -770 - 8 * i, 2)
end
S.BankChute = lean(V(164, -810, 312), V(90, -930, 465), 10)
S.HouseRoofN = box(56, 104, 320, 330, -855, 3)
S.LoadChute = lean(V(80, -855, 330), V(80, -930, 446), 10)
S.DeckChute = lean(V(263, -718, 310), V(263, -770, 380), 10)
local jobB = { TowerFoot = "towerwalk", HouseRoofN = "houseroof", LoadChute = "chute", DeckChute = "chute" }
for i = 1, 5 do
	jobB["LiftStep" .. i] = "liftstep"
end
jobB.BankChute = "chute"
for name, piece in jobB do
	S[name].piece = piece
	S[name].stage = 3
	S[name].works = not (name == "HouseRoofN" or name == "LoadChute" or name:sub(1, 5) == "Tower") -- (dispatch's: the feed's and the house's)
end

-- Stage 4: the Works proper. Under the drive floor the well opens out: the turbine hall cut back into the right wall,
-- the settling basins into the near wall, the bus bar cathedral under the switch house and on past the far wall. The
-- five ways go along and across it, by the mains, the cranes and galleries, the generators' tops, the exchanger banks
-- and the bus galleries, and meet in the throat where the well narrows, at the intake floor.
MouthWays.INTAKE = -1450 -- the intake floor at the bottom of the throat, where the five ways of stage 4 meet
MouthWays.INTAKE_PAD = V(150, MouthWays.INTAKE, 100) -- its checkpoint
MouthWays.ONWARD4 = V(140, MouthWays.INTAKE, 136) -- the head of the stair on down off its far edge (not a way yet)
MouthWays.THROAT = { x0 = 130, x1 = 220, z0 = 64, z1 = 470, top = -1260 } -- where the well narrows
-- (m) the main: down the stair seen from the drive floor, the supply main down the vaults' face to the basins, along
-- the basins' front, the penstock into the turbine hall, its floor, the throat's ramps
S.OnwardStair = lean(V(-140, -930, 350), V(-140, -1000, 254), 10)
S.OnwardLanding = box(-160, -134, 226, 255, -1000, 1)
S.SupplyMain = lean(V(-146, -1000, 226), V(-146, -1090, 0), 10)
S.BasinWalk = box(-160, 30, -14, 0, -1090, 4)
S.BasinWalk2 = box(46, 214, -14, 0, -1092, 4)
S.Penstock = lean(V(207, -1092, -7), V(300, -1120, -7), 8)
S.TurbineFloor = box(222, 378, -178, 538, -1120, 6)
S.RampA = lean(V(223, -1120, 440), V(140, -1190, 125), 10)
S.LandN = box(132, 168, 66, 140, -1190, 3)
S.RampB = lean(V(160, -1190, 100), V(206, -1260, 450), 10)
S.LandF = box(194, 218, 444, 470, -1260, 3)
S.RampC = lean(V(212, -1260, 446), V(190, -1450, 100), 10)
S.Intake = box(132, 218, 66, 136, MouthWays.INTAKE, 6)
-- (n) the hall: off the drive floor onto the well crane, along the turbine hall's crane runway, swung across the hall
-- on the crane's hooks to the control gallery's balcony, over the generators' tops, down their stair to the floor
S.CraneWell = box(106, 221, 410, 416, -945)
S.CraneRunway = box(222, 230, 24, 580, -946)
S.ControlBalcony = box(342, 368, 30, 530, -972)
S.Gen3 = box(300, 340, 447, 483, -988)
S.Gen2 = box(300, 340, 395, 431, -992)
S.Gen1 = box(300, 340, 343, 379, -996)
S.Gen0 = box(300, 340, 291, 327, -1000)
S.GenStair = lean(V(320, -1000, 291), V(320, -1120, 120), 10)
-- (p) the exchangers: down the cable chute off the drive floor onto the exchanger bank, along it, down onto the bank
-- on the near wall, along the wall past the lift shaft, into the hall's near end, down the second penstock
S.CableChute = lean(V(-37, -930, 350), V(-37, -1014, 240), 8)
S.HX1 = box(-46, -28, 30, 250, -1014)
S.HX2a = box(-150, 71.5, 1, 22, -1024)
S.HX2b = box(104, 221, 1, 14, -1030)
S.HX2c = box(221, 300, -20, 40, -1030) -- (where the bank goes on into the hall's near end, wider: past the lift posts)
-- (played: it began at 8, under the deck, so a body run off the deck's edge fell 20 onto it; now its head is the edge)
S.Penstock2 = lean(V(250, -1030, 40), V(250, -1120, 186), 10)
-- (r) the vaults: from the stair's landing along the vaults' face into the cathedral, along its far wall, down its
-- bus chutes to its floor, onto the throat's far landing
S.VaultGallery = box(-160, -146, 255, 690, -1000)
S.CathFar1 = box(-146, 24, 684, 700, -1000)
S.CathFar2 = box(58, 214, 684, 700, -1006)
S.BusChute = lean(V(206, -1006, 690), V(206, -1130, 512), 10)
S.BusDeck = box(186, 218, 474, 514, -1130)
S.BusChute2 = lean(V(188, -1130, 490), V(0, -1260, 490), 10)
S.CathFloor = box(-158, 218, 470, 698, -1260, 6)
-- (q) the bus bars: off the crane runway's far end into the cathedral, across it hook to hook among the insulator
-- strings to the bus bars' junction deck, over onto the far wall's gallery (on with the vaults' way)
S.CathEast = box(190, 218, 562, 670, -962)
S.BusIsland = box(42, 90, 624, 670, -990)
-- (u) the sluice, the harder line: off the basins' front onto the sluice and down it into the throat
-- (played: run to the ramp's foot, the sluice came down onto the ramp in line with it, so the ramp ran into a wedge
-- under the sluice's end and a player on ways M, N and P stuck there. Now it ends 13 over the ramp and spills onto it,
-- with 9 of room under its stringers for whoever runs down the ramp)
S.Sluice = lean(V(176, -1098, 2), V(169, -1190, 165), 10)
for name, piece in { OnwardStair = "stair", OnwardLanding = "landing", SupplyMain = "main", BasinWalk = "basinwalk", BasinWalk2 = "basinwalk",
	Penstock = "penstock", TurbineFloor = "turbinefloor", RampA = "ramp", LandN = "landing", RampB = "ramp", LandF = "landing", RampC = "ramp",
	Intake = "intake", CraneWell = "wellcrane", CraneRunway = "runway", ControlBalcony = "balcony", Gen3 = "generator", Gen2 = "generator",
	Gen1 = "generator", Gen0 = "generator", GenStair = "stair", CableChute = "chute", HX1 = "exchanger", HX2a = "exchanger", HX2b = "exchanger", HX2c = "exchanger",
	Penstock2 = "penstock", VaultGallery = "gallery", CathFar1 = "gallery", CathFar2 = "gallery", BusChute = "chute", BusDeck = "busdeck",
	BusChute2 = "chute", CathFloor = "cathfloor", CathEast = "gallery", BusIsland = "busdeck", Sluice = "sluice" } do
	S[name].piece = piece
	S[name].stage = 4
	S[name].works = true
end

-- Holds: what would take a hook. kind is what Build/Proof makes there.
local H = {}
MouthWays.holds = H
H.HB1 = { at = V(90, -2, 170), kind = "hookBlock" } -- crane 1's hook, hoisted near the top
H.HB3 = { at = V(90, -14, 350), kind = "hookBlock" } -- crane 3's hook
H.SH4 = { at = V(90, -48, 472), kind = "shackle" } -- the end of the load slung from crane 4
H.SH5 = { at = V(90, -142, 510), kind = "shackle" } -- on the skip slung from crane 5
H.EC1 = { at = V(-115, -44, 378), kind = "eye" } -- under the runway beam over the freight floors' gap
H.EC2 = { at = V(-92, -129, 527), kind = "eye" } -- on the edge beam of the last floor
H.DV1 = { at = V(198, 6, 144), kind = "davit" } -- a roof davit's arm, out over the offices' sheared front
H.DV2 = { at = V(198, -36, 376), kind = "davit" }
H.DV3 = { at = V(198, -60, 443), kind = "davit" }
-- stage 2
H.EB1 = { at = V(-209, -230, 398), kind = "eye" } -- a hoist beam out of the left wall over the pipe bridge
H.HB6 = { at = V(-5, -216, 380), kind = "hookBlock" } -- the second low crane's empty hook
H.HB7 = { at = V(100, -214, 425), kind = "hookBlock" } -- the first low crane's hook
H.HB8 = { at = V(100, -240, 262), kind = "hookBlock" } -- the third low crane's hook
H.SB1 = { at = V(-24, -247, 308), kind = "eye" } -- under the stock bridge's edge, over the loading platform
H.LP1 = { at = V(-28, -342, 230), kind = "eye" } -- the loading platform's hoist beam
H.LF1 = { at = V(100, -277, 184), kind = "eye" } -- the crosshead of the first lift's frame
H.LF2 = { at = V(100, -370, 96), kind = "eye" }
H.HD1 = { at = V(200, -416, 34), kind = "eye" } -- a hoist beam over the header, for the pumps' gear
H.RF1 = { at = V(-74, -300, 318), kind = "eye" } -- a lifting eye cast into the underside of the store's raft
-- stage 3
H.PH1 = { at = V(-100, -512, 72), kind = "davit" } -- a davit on the pump house floor's edge, over the first stack
H.SB2 = { at = V(-100, -682, 302), kind = "davit" } -- the second stack's fan deck davit, over the bus bridge's bay
H.VB1 = { at = V(-132, -632, 400), kind = "eye" } -- a hoist beam out of the vaults' cornice, over the cable gallery
H.SR1 = { at = V(-130, -728, 448), kind = "eye" } -- a hoist beam out of the switch house's roof, over its gallery
H.HC1 = { at = V(244, -644, 256), kind = "hookBlock" } -- the pump hall crane's hook
H.CL1 = { at = V(263, -711, 316), kind = "davit" } -- the davit on the machine's top deck
H.LF3 = { at = V(100, -512, 72), kind = "davit" } -- a davit on the pump house floor's edge, over the lifts' first shaft
H.FT1 = { at = V(80, -686, 284), kind = "eye" } -- a hoist beam out of the feed tower's east face, over its deck
H.FB1 = { at = V(100, -762, 290), kind = "eye" } -- a davit on the feed deck's edge, over the loading house
H.LH1 = { at = V(80, -847, 244), kind = "eye" } -- the loading house's hoist beam, over the drive floor
-- stage 4
H.HT1 = { at = V(280, -930, 60), kind = "hookBlock" } -- the turbine hall crane's first hook
H.HT2 = { at = V(336, -936, 60), kind = "hookBlock" } -- its second trolley's hook, let down further
H.HQ1 = { at = V(140, -946, 643), kind = "eye" } -- the yoke of an insulator string in the cathedral
H.HQ2 = { at = V(86, -950, 643), kind = "eye" }
H.RW1 = { at = V(240, -944, 20), kind = "eye" } -- a lifting eye under the end of the crane runway
H.VX1 = { at = V(-88, -946, 232), kind = "eye" } -- under the pipe bridge between the second stack and the caisson

-- What stands in the way that is not a floor (the simulated flights must not pass through it).
MouthWays.solids = {
	{ name = "fallen beam", cf = CFrame.new(-115, -66 + 3.8 + 2.5, 258), size = V(120, 5, 2.5) },
	-- the control room's ceiling over the turbine hall's balcony, a short eave past the glass (played: it reached 10
	-- out over the balcony, and a let-go at the top of the second swing came down on its roof)
	{ name = "control room ceiling", cf = CFrame.new(373, -955, 280), size = V(14, 2, 508) },
}

-- The ways down. kind: drop (step off), jump, wallrun, swing, lower, run (one floor runs into the next), slide (a
-- low way under something on a floor). aim: a point on the place landed on, where the run-up points.
local E = {}
MouthWays.edges = E
local function edge(way: string, from: string, to: string, kind: string, extra)
	local e = extra or {}
	e.way, e.from, e.to, e.kind = way, from, to, kind
	table.insert(E, e)
end

-- (b) the racks
edge("B", "Apron", "R1", "drop", { start = V(-213, 0, 0), aim = V(-213, -12, 12) })
edge("B", "R1", "R2", "jump", { aim = V(-213, -18, 124) })
edge("B", "R2", "R3", "wallrun", { start = V(-218.2, -18, 169.5), wall = box(-222, -220, 150, 230, 0, 60), normal = V(1, 0, 0) })
edge("B", "R3", "D1", "drop", { aim = V(-213, -30, 280) })
edge("B", "D1", "V1", "run")
edge("B", "V1", "T1", "jump", { aim = V(-214, -149, 486) })
edge("B", "T1", "G1", "drop", { aim = V(-212, -156, 516) })
edge("B", "G1", "S1", "run")
edge("B", "S1", "ML", "run")
edge("B", "ML", "ML2", "jump", { aim = V(-128, -182, 551) })
edge("B", "ML2", "S2", "run")
edge("B", "S2", "Quay", "run")

-- (c) the freight floors
edge("C", "Apron", "F1", "drop", { start = V(-115, 0, 0), aim = V(-115, -14, 12) })
edge("C", "F1", "F1b", "jump", { aim = V(-115, -20, 104) })
edge("C", "F1b", "L1", "run")
edge("C", "L1", "F2", "run")
edge("C", "F2", "F2", "slide", { under = "fallen beam" })
edge("C", "F2", "F2b", "jump", { aim = V(-115, -72, 334) })
edge("C", "F2b", "F3", "swing", { hold = "EC1", jumped = true })
edge("C", "F3", "L2", "run")
edge("C", "L2", "F4", "run")
edge("C", "F4", "Quay", "lower", { hold = "EC2" })

-- (a) the crane line
edge("A", "Apron", "J1", "drop", { start = V(90, 0, 0), aim = V(90, -14, 12) })
edge("A", "J1", "G2", "swing", { hold = "HB1", jumped = true })
edge("A", "G2", "G4", "swing", { hold = "HB3", jumped = true })
edge("A", "G4", "K5", "lower", { hold = "SH4" })
edge("A", "K5", "Quay", "lower", { hold = "SH5" })

-- (d) the offices
edge("D", "Apron", "O1", "drop", { start = V(199, 0, 0), aim = V(199, -14, 12) })
edge("D", "O1", "O2", "swing", { hold = "DV1", jumped = true })
edge("D", "O2", "L3", "run")
edge("D", "L3", "O3", "run")
edge("D", "O3", "O4", "swing", { hold = "DV2", jumped = true })
edge("D", "O4", "O5", "lower", { hold = "DV3" })
edge("D", "O5", "L4", "run")
edge("D", "L4", "Quay", "run")

-- Crossover: from the racks a torn freight floor reaches near enough to leap to
edge("X", "R2", "F1b", "jump", { aim = V(-180, -20, 120) })

-- Stage 2, from the quay to the pump house
-- (e) the basement
edge("E", "Quay", "Cable", "drop", { start = V(-209, -220, 480), aim = V(-209, -236, 460) })
edge("E", "Cable", "PipeBridge", "lower", { hold = "EB1" })
edge("E", "PipeBridge", "Chute", "run")
edge("E", "Chute", "Bins", "run")
edge("E", "Bins", "Conveyor", "run")
edge("E", "Conveyor", "Pumps", "run")
-- (f) the feed
edge("F", "Quay", "Hopper", "drop", { start = V(-5, -220, 480), aim = V(-5, -236, 460) })
edge("F", "Hopper", "StockBridge", "swing", { hold = "HB6", jumped = true })
edge("F", "StockBridge", "LoadPlatform", "lower", { hold = "SB1" })
edge("F", "LoadPlatform", "ValveFloor", "lower", { hold = "LP1" })
edge("F", "ValveFloor", "PumpStair", "run")
edge("F", "PumpStair", "Pumps", "run")
-- (g) the cranes and the lifts
edge("G", "Quay", "Bay", "run")
edge("G", "Bay", "Slung", "swing", { hold = "HB7", jumped = true })
edge("G", "Slung", "BridgeMid", "drop", { aim = V(100, -255, 330) })
edge("G", "BridgeMid", "LiftA", "swing", { hold = "HB8", jumped = true })
edge("G", "LiftA", "LiftB", "lower", { hold = "LF1" })
edge("G", "LiftB", "LiftC", "lower", { hold = "LF2" })
edge("G", "LiftC", "Ramp", "run")
edge("G", "Ramp", "Pumps", "run")
-- (h) the right wall
edge("H", "Quay", "Valves", "drop", { start = V(207, -220, 480), aim = V(207, -236, 460) })
edge("H", "Valves", "BridgeEnd", "wallrun", { start = V(218.2, -236, 396.5), wall = box(220, 222, 296, 410, -196, 90), normal = V(-1, 0, 0) })
edge("H", "BridgeEnd", "Main", "run")
-- the shortcut: off the bridge and down the bus duct's casing, four wide, past the first lift to the landing
edge("G", "BridgeMid", "BusDuct", "run", { short = true })
edge("G", "BusDuct", "LiftB", "run", { short = true })
-- from the basement across to the feed, under the store's raft
edge("Y", "PipeBridge", "LoadPlatform", "swing", { hold = "RF1", jumped = true, aim = V(-28, -350, 300) })
-- the stock bridge joins the feed, the lifts and the main: along it from one to the next
edge("Y", "StockBridge", "BridgeMid", "run")
edge("Y", "BridgeMid", "StockBridge", "run")
edge("Y", "BridgeMid", "BridgeEnd", "run")
edge("Y", "BridgeEnd", "BridgeMid", "run")
edge("H", "Main", "Header", "run")
edge("H", "Header", "Pumps", "lower", { hold = "HD1" })

-- Stage 3, from the pump house to the drive floor. also: the other ways that share an edge where two ways have met.
-- (i) the mains: the longest run, down the suction mains; the vaults; the switch house
edge("I", "Pumps", "SuctionMain", "run")
edge("I", "SuctionMain", "VaultRoof", "run")
edge("I", "VaultRoof", "CableGallery", "lower", { hold = "VB1", start = V(-140, -640, 400) })
edge("I", "CableGallery", "SwitchRoof", "drop", { start = V(-145, -720, 470), aim = V(-145, -736, 488) })
edge("I", "SwitchRoof", "SwitchGallery", "lower", { hold = "SR1", start = V(-130, -736, 456) })
edge("I", "SwitchGallery", "SwitchStair", "run", { also = { "L" } })
edge("I", "SwitchStair", "DriveN", "run", { also = { "L" } })
edge("I", "DriveN", "Drive", "run", { also = { "J", "K", "L" } })
-- (l) the stacks: down onto the first stack's fan deck, down the flue to the second, onto the bus bridge, down the
-- vaults' stair
edge("L", "Pumps", "StackA", "lower", { hold = "PH1", start = V(-100, -520, 64) })
edge("L", "StackA", "Flue", "run")
edge("L", "Flue", "StackB", "run")
edge("L", "StackB", "BridgeBay", "lower", { hold = "SB2" })
edge("L", "BridgeBay", "BusBridgeW2", "run")
edge("L", "BusBridgeW2", "VaultStair", "run")
edge("L", "VaultStair", "SwitchGallery", "run")
-- (j) the pump hall: the bus stair, the swing on the hall crane, down off a machine, across the great span
edge("J", "Pumps", "BusStair", "run")
edge("J", "BusStair", "BusGallery", "run")
edge("J", "BusGallery", "Casing", "swing", { hold = "HC1", jumped = true, start = V(207, -590, 236) })
edge("J", "Casing", "DeckChute", "run") -- (was a lowering on CL1: down the deck's chute instead)
edge("J", "DeckChute", "HallFloor", "run")
edge("J", "HallFloor", "BusBridgeE", "run")
edge("J", "BusBridgeE", "FeedEast", "run")
-- (k) the lifts and the feed: down onto a car stopped in the bank, down the cars stopped each a little lower, across to
-- the feed, down its loading house
edge("K", "Pumps", "LiftD", "lower", { hold = "LF3", start = V(100, -520, 64) })
edge("K", "LiftD", "LiftE", "drop", { start = V(100, -610, 108), aim = V(100, -626, 124) })
edge("K", "LiftE", "LiftF", "drop", { start = V(100, -626, 184), aim = V(100, -642, 200) })
-- (played: the long free fall from the car to the deck, and the two lowerings after it, were waits. Now: let go of
-- the swing onto the hoist beam's walkway, down off it to the deck, down the lift bank's landings to the house's
-- roof, down its stock chute)
edge("K", "LiftF", "TowerFoot", "swing", { hold = "FT1", jumped = true })
edge("K", "TowerFoot", "FeedEast", "drop", { start = V(70, -756, 312), aim = V(70, -770, 296) })
edge("K", "FeedEast", "LiftStep1", "jump", { start = V(92, -770, 304), aim = V(120, -778, 304), also = { "J" } })
for i = 1, 4 do
	local x0, _, far = car(i)
	local nx0 = car(i + 1)
	local y = -770 - 8 * i
	edge("K", "LiftStep" .. i, "LiftStep" .. (i + 1), "jump", { start = V(x0 + 15, y, if far then 288 else 280),
		aim = V(nx0 + 9.5, y - 8, if far then 268 else 300), also = { "J" } })
end
edge("K", "LiftStep5", "BankChute", "run", { also = { "J" } })
edge("K", "BankChute", "DriveE", "run", { also = { "J" } })
-- (the loading house, the last of dispatch, by its davit off the feed's deck: a line of the pump hall's way)
edge("J", "FeedEast", "LoadHouse", "lower", { hold = "FB1" })
edge("J", "LoadHouse", "HouseRoofN", "run")
edge("J", "HouseRoofN", "LoadChute", "run")
edge("J", "LoadChute", "DriveE", "run")
edge("K", "DriveE", "DriveN", "run", { also = { "J" } })
-- the crossing: from the feed's deck round onto its north face, where the bus bridge goes on west to the stacks' way
edge("Z", "FeedEast", "FeedNorth", "run")
edge("L", "FeedNorth", "BusBridgeW1", "run")
edge("L", "BusBridgeW1", "BridgeBay", "run")

-- Stage 4, from the drive floor to the intake floor. The ways branch and merge: the main and the exchangers meet the
-- hall's way on the turbine hall's floor and go on by the throat's ramps; the sluice leaves the main at the basins
-- and rejoins it in the throat; the bus bars leave the hall's way at the crane runway and join the vaults' way on the
-- cathedral's far wall; those two meet the rest at the throat's far landing. W: where one way can be left for another.
-- (m) the main
edge("M", "Drive", "OnwardStair", "run", { also = { "R" } })
edge("M", "OnwardStair", "OnwardLanding", "run", { also = { "R" } })
edge("M", "OnwardLanding", "SupplyMain", "run")
edge("M", "SupplyMain", "BasinWalk", "run")
edge("M", "BasinWalk", "BasinWalk2", "jump", { aim = V(62, -1092, -7) })
edge("M", "BasinWalk2", "Penstock", "run")
edge("M", "Penstock", "TurbineFloor", "run")
edge("M", "TurbineFloor", "RampA", "run", { also = { "N", "P" } })
edge("M", "RampA", "LandN", "run", { also = { "N", "P" } })
edge("M", "LandN", "RampB", "run", { also = { "N", "P" } })
edge("M", "RampB", "LandF", "run", { also = { "N", "P", "U" } })
edge("M", "LandF", "RampC", "run", { also = { "N", "P", "Q", "R", "U" } })
edge("M", "RampC", "Intake", "run", { also = { "N", "P", "Q", "R", "U" } })
-- (n) the hall: from the drive floor's pad across the floor to its east side
edge("N", "Drive", "DriveN", "run", { also = { "Q" } })
edge("N", "DriveN", "DriveE", "run", { also = { "Q" } })
edge("N", "DriveE", "CraneWell", "drop", { start = V(104, -930, 413), aim = V(130, -945, 413), also = { "Q" } })
edge("N", "CraneWell", "CraneRunway", "run", { also = { "Q" } })
edge("N", "CraneRunway", "ControlBalcony", "chain", { holds = { "HT1", "HT2" }, jumped = true, start = V(230, -946, 60), aim = V(360, -972, 60) })
edge("N", "ControlBalcony", "Gen3", "drop", { start = V(342, -972, 465), aim = V(326, -988, 465) })
edge("N", "Gen3", "Gen2", "jump", { aim = V(320, -992, 413) })
edge("N", "Gen2", "Gen1", "jump", { aim = V(320, -996, 361) })
edge("N", "Gen1", "Gen0", "jump", { aim = V(320, -1000, 309) })
edge("N", "Gen0", "GenStair", "run")
edge("N", "GenStair", "TurbineFloor", "run")
-- (p) the exchangers
edge("P", "Drive", "CableChute", "run")
edge("P", "CableChute", "HX1", "run")
edge("P", "HX1", "HX2a", "drop", { start = V(-37, -1014, 30), aim = V(-37, -1024, 12) })
edge("P", "HX2a", "HX2b", "wallrun", { start = V(71, -1024, 1.8), wall = box(30, 150, -4, 0, -990, 60), normal = V(0, 0, 1) })
edge("P", "HX2b", "HX2c", "run")
edge("P", "HX2c", "Penstock2", "run")
edge("P", "Penstock2", "TurbineFloor", "run")
-- (r) the vaults
edge("R", "OnwardLanding", "VaultGallery", "run")
edge("R", "VaultGallery", "CathFar1", "run")
edge("R", "CathFar1", "CathFar2", "wallrun", { start = V(23.5, -1000, 698.2), wall = box(-20, 100, 700, 704, -970, 60), normal = V(0, 0, -1) })
edge("R", "CathFar2", "BusChute", "run", { also = { "Q" } })
edge("R", "BusChute", "BusDeck", "run", { also = { "Q" } })
edge("R", "BusDeck", "BusChute2", "run", { also = { "Q" } })
edge("R", "BusChute2", "CathFloor", "run", { also = { "Q" } })
edge("R", "CathFloor", "LandF", "run", { also = { "Q" } })
-- (q) the bus bars
edge("Q", "CraneRunway", "CathEast", "drop", { start = V(222, -946, 572), aim = V(200, -962, 572) })
edge("Q", "CathEast", "BusIsland", "chain", { holds = { "HQ1", "HQ2" }, jumped = true, start = V(190, -962, 643), aim = V(70, -990, 643) })
edge("Q", "BusIsland", "CathFar2", "drop", { start = V(70, -990, 670), aim = V(70, -1006, 690) })
-- (u) the sluice
edge("U", "BasinWalk2", "Sluice", "drop", { start = V(175, -1092, 0), aim = V(175, -1106, 14) })
edge("U", "Sluice", "RampB", "drop", { start = V(169, -1190, 165), aim = V(169.5, -1206, 182) }) -- (off its end onto the ramp, going on down it)
-- where the ways cross: off the crane runway's near end down onto the near wall's bank; from the stair's landing
-- across to the exchanger bank
edge("W", "CraneRunway", "HX2c", "lower", { hold = "RW1", start = V(230, -946, 26) })
edge("W", "OnwardLanding", "HX1", "swing", { hold = "VX1", jumped = true, start = V(-135, -1000, 232), aim = V(-37, -1014, 232) })

MouthWays.WAYS = {
	A = "the crane line", B = "the racks", C = "the freight floors", D = "the offices",
	E = "the basement", F = "the feed", G = "the lifts", H = "the main",
	I = "the mains", J = "the pump hall", K = "the feed's foot", L = "the stacks",
	M = "the supply main", N = "the turbine hall", P = "the exchangers", Q = "the bus bars", R = "the vaults", U = "the sluice",
}
-- Each stage's ways: where they start, where they meet
MouthWays.STAGES = {
	{ from = "Apron", to = "Quay", ways = { "A", "B", "C", "D" }, cross = "X" },
	{ from = "Quay", to = "Pumps", ways = { "E", "F", "G", "H" }, cross = "Y" },
	{ from = "Pumps", to = "Drive", ways = { "I", "J", "K", "L" }, cross = "Z" },
	{ from = "Drive", to = "Intake", ways = { "M", "N", "P", "Q", "R" }, cross = "W", harder = "U" },
}
-- The eye of someone standing at the apron's edge, and each way's first piece (seen from there)
MouthWays.EDGE_EYE = V(0, 5.5, -1.5)
MouthWays.FIRST = { A = "J1", B = "R1", C = "F1", D = "O1" }

-- What is found written down: the dispatcher's ledger at the bay, and a note on the watchman's desk at the quay.
MouthWays.LOGS = {
	"BAY 4 · OUT\n"
		.. "girder, 40 t · girder, 40 t · mesh, 12 t · bolts, 9 crates\n"
		.. "girder, 40 t · plate, 30 t · girder, 40 t\n"
		.. "All of it up to the front, to the builders.\n"
		.. "It asked for more steel every day, and nobody asked it to. We loaded it anyway.",
	"The doors down here still open for one of us. Only one. For the rest they stay shut, whatever we do.\n"
		.. "She went down to find out why.\n"
		.. "The lamp still works. I am going after her.",
	"PUMP HOUSE · NIGHTS\n"
		.. "Two and five running. Three seized again; freed it with the bar.\n"
		.. "The water comes back up warmer every shift.\n"
		.. "Whatever it cools down there, nobody asked us either. We keep them turning.",
	"DRIVE FLOOR · SHIFT BOOK\n"
		.. "Both motors on the feed. Boot wheel greased, chain tension good.\n"
		.. "Mara's crew pulled the feed's breakers at the switch house again. It kept turning.\n"
		.. "Breakers back in before day shift. Don't write that down.\n"
		.. "They say it goes on down a long way under us. Nobody on this floor has seen the bottom.",
	"INTAKE · TALLY CHALKED ON THE SCREEN\n"
		.. "Sluices shut. Valves chained. The supply main cut and capped.\n"
		.. "Turbines run down to nothing by the third day. The lamps stayed on.\n"
		.. "It draws from under the intake now, from below anything on our drawings.\n"
		.. "We are taking the stair down to find where.",
}

-- Every place to stand and every solid, as boxes the flights must not pass through (the two ends of an edge are
-- left out of their own edge's list where the move starts or ends on them).
local function solidsFor(edge)
	local list = {}
	for name, stand in S do
		if name ~= edge.from then
			table.insert(list, { name = name, cf = stand.cf, size = stand.size })
		end
	end
	for _, solid in MouthWays.solids do
		table.insert(list, solid)
	end
	return list
end

-- Proves one edge with Movement/Reach. Returns ok, why, facts (facts.path: where the body went, if it flew).
function MouthWays.prove(edge, Reach)
	local from, to = S[edge.from], S[edge.to]
	if not from or not to then
		return false, "no such place", {}
	end
	local hold = edge.hold and H[edge.hold]
	local solids = solidsFor(edge)
	local kind = edge.kind
	-- a rope taken from a chosen place on a big floor (start): the step off is made there, not from the floor's middle
	if edge.start and (kind == "lower" or kind == "swing" or kind == "chain") then
		local p = edge.start
		from = box(p.X - 0.5, p.X + 0.5, p.Z - 0.5, p.Z + 0.5, p.Y)
	end
	if kind == "drop" or kind == "jump" then
		return Reach.jump(from, to, kind == "jump", solids, edge.aim, edge.start)
	elseif kind == "wallrun" then
		return Reach.wallRun(edge.start, to, edge.wall, edge.normal, solids)
	elseif kind == "swing" then
		return Reach.swing(from, to, hold.at, edge.jumped == true, solids, edge.aim)
	elseif kind == "chain" then
		local list = {}
		for _, name in edge.holds do
			table.insert(list, H[name].at)
		end
		return Reach.chain(from, to, list, edge.jumped == true, solids, edge.aim)
	elseif kind == "lower" then
		return Reach.lower(from, to, hold.at, solids)
	elseif kind == "run" then
		local ok, why = Reach.touching(from, to)
		if ok and to.lean then
			local steep, angleWhy = Reach.slope(to)
			if not steep then
				return steep, angleWhy, {}
			end
			local on, tuckWhy = Reach.tucked(from, to)
			if not on then
				return on, tuckWhy, {}
			end
			local others = {}
			for _, solid in solids do
				if solid.name ~= edge.to then
					table.insert(others, solid)
				end
			end
			local room, roomWhy = Reach.headroom(to, others)
			return room, roomWhy, {}
		end
		return ok, why, {}
	elseif kind == "slide" then
		for _, solid in MouthWays.solids do
			if solid.name == edge.under then
				local ceiling = solid.cf.Y - solid.size.Y / 2
				return Reach.under(Reach.surfaceY(from, solid.cf.Position), ceiling)
			end
		end
		return false, "nothing to slide under", {}
	end
	return false, "unknown kind " .. kind, {}
end

-- Whether an edge is one of a way's: its own, or shared with it where two ways have met (also).
function MouthWays.on(e, way: string): boolean
	return e.way == way or (e.also ~= nil and table.find(e.also, way) ~= nil)
end

-- The ways that reach the quay from the apron (or to from from) by their own edges alone (and those shared with them).
function MouthWays.connected(way: string, from: string?, to: string?): boolean
	local start = from or "Apron"
	local seen, list = { [start] = true }, { start }
	while #list > 0 do
		local at = table.remove(list)
		for _, e in E do
			if MouthWays.on(e, way) and e.from == at and not seen[e.to] then
				seen[e.to] = true
				table.insert(list, e.to)
			end
		end
	end
	return seen[to or "Quay"] == true
end

-- How much of a way is running or on the rope (everything but a step off), by edges.
local MOVING = { jump = true, wallrun = true, swing = true, chain = true, lower = true, run = true, slide = true }
function MouthWays.moving(way: string): number
	local all, moving = 0, 0
	for _, e in E do
		if e.way == way then
			all += 1
			moving += if MOVING[e.kind] then 1 else 0
		end
	end
	return moving / math.max(all, 1)
end

return MouthWays
