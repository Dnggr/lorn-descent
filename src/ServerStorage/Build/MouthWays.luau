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

-- What stands in the way that is not a floor (the simulated flights must not pass through it).
MouthWays.solids = {
	{ name = "fallen beam", cf = CFrame.new(-115, -66 + 3.8 + 2.5, 258), size = V(120, 5, 2.5) },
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

MouthWays.WAYS = {
	A = "the crane line", B = "the racks", C = "the freight floors", D = "the offices",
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
	if kind == "drop" or kind == "jump" then
		return Reach.jump(from, to, kind == "jump", solids, edge.aim, edge.start)
	elseif kind == "wallrun" then
		return Reach.wallRun(edge.start, to, edge.wall, edge.normal, solids)
	elseif kind == "swing" then
		return Reach.swing(from, to, hold.at, edge.jumped == true, solids, edge.aim)
	elseif kind == "lower" then
		return Reach.lower(from, to, hold.at, solids)
	elseif kind == "run" then
		local ok, why = Reach.touching(from, to)
		if ok and to.lean then
			local steep, angleWhy = Reach.slope(to)
			return steep, angleWhy, {}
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

-- The ways that reach the quay from the apron by their own edges alone.
function MouthWays.connected(way: string): boolean
	local seen, list = { Apron = true }, { "Apron" }
	while #list > 0 do
		local at = table.remove(list)
		for _, e in E do
			if e.way == way and e.from == at and not seen[e.to] then
				seen[e.to] = true
				table.insert(list, e.to)
			end
		end
	end
	return seen.Quay == true
end

-- How much of a way is running or on the rope (everything but a step off), by edges.
local MOVING = { jump = true, wallrun = true, swing = true, lower = true, run = true, slide = true }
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
