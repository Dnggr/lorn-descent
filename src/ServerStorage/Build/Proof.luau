-- Builds the Mouth (Build/MouthWays): the top of chapter I as a dispatch works cut open, a proof of the new descent,
-- away from the main map at MouthWays.ORIGIN. Every piece is placed here by hand; Build/Works holds the kit.
-- Run in Edit mode: require(game.ServerStorage.Build.Proof)()  (Build/LayerOne runs it too.)
local CollectionService = game:GetService("CollectionService")

local Kit = require(script.Parent.Kit)
local W = require(script.Parent.MouthWays)
local Works = require(script.Parent.Works)

local V = Vector3.new
local S, H = W.stands, W.holds

-- Where the player arrives and where the four ways meet. Index 0: a place to come back to, not a step of the descent.
local START = V(0, 0, -24)
local LANDING = V(0, W.QUAY, 520)

local function pad(works, name: string, at: Vector3)
	local part = works:part(name, "paint", CFrame.new(at + V(0, 0.08, 0)), V(12, 0.16, 12), false)
	part.CanTouch = true
	part.CanQuery = false
	CollectionService:AddTag(part, "Checkpoint")
	part:SetAttribute("Index", 0)
	return part
end

-- A painted bay number on a floor, in strokes of worn paint (a seven-segment hand, the way bay numbers are stencilled).
local SEGMENTS = { -- a top, b top right, c bottom right, d bottom, e bottom left, f top left, g middle
	["0"] = "abcdef", ["1"] = "bc", ["2"] = "abdeg", ["3"] = "abcdg", ["4"] = "bcfg", ["5"] = "acdfg",
	["6"] = "acdefg", ["7"] = "abc", ["8"] = "abcdefg", ["9"] = "abcdfg",
}
local function number(works, text: string, at: Vector3, size: number)
	local w, h, t = size * 0.55, size, size * 0.12
	for i = 1, #text do
		local x = at.X + (i - 1) * (w + size * 0.3)
		local segs = SEGMENTS[text:sub(i, i)] or ""
		local function stroke(cx, cz, sx, sz)
			works:part("BayNumber", "paint", CFrame.new(x + cx, at.Y + 0.06, at.Z + cz), V(sx, 0.12, sz), false)
		end
		for k = 1, #segs do
			local s = segs:sub(k, k)
			if s == "a" then stroke(0, -h / 2, w, t)
			elseif s == "d" then stroke(0, h / 2, w, t)
			elseif s == "g" then stroke(0, 0, w, t)
			elseif s == "b" then stroke(w / 2, -h / 4, t, h / 2)
			elseif s == "c" then stroke(w / 2, h / 4, t, h / 2)
			elseif s == "e" then stroke(-w / 2, h / 4, t, h / 2)
			elseif s == "f" then stroke(-w / 2, -h / 4, t, h / 2) end
		end
	end
end

return function()
	local old = workspace:FindFirstChild("Proof")
	if old then
		old:Destroy()
	end
	Kit.prepareMaterials()
	local model = Instance.new("Model")
	model.Name = "Proof"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local works = Works.new(model, W.ORIGIN, 7)
	local pit = W.PIT
	local deep = Works.FLOOR

	-- The hole and its rim: the roof round it, the walls down into the haze
	works:apron("Apron", S.Apron)
	works:rim(V(-330, -6, -100), V(pit.x0, 0, 680))
	works:rim(V(pit.x1, -6, -100), V(330, 0, 680))
	works:rim(V(pit.x0, -6, pit.z1), V(pit.x1, 0, 680))
	works:pitWall(V(pit.x0, 0, 280), Vector3.xAxis, 760, 0, deep, { { 150, 230 } })
	works:pitWall(V(pit.x1, 0, 280), -Vector3.xAxis, 760, 0, deep, {})
	works:pitWall(V(0, 0, pit.z1), -Vector3.zAxis, 440, 0, deep, {})
	works:pitWall(V(0, -6, pit.z0), Vector3.zAxis, 440, -6, deep, {})
	works:rim(V(pit.x0, deep - 20, pit.z0), V(pit.x1, deep, pit.z1)) -- the floor of the pit, never seen
	task.wait()

	-- The crane rails along both rims, and the five travelling cranes, trolleys over the crane line
	for _, x in { pit.x0 - 4, pit.x1 + 4 } do
		works:block("CraneRail", "rust", V(x - 1, 0, -100), V(x + 1, 1.2, 680))
	end
	local drums = {}
	for k, z in { 170, 252, 350, 427, 484 } do
		drums[k] = works:bridge(z, pit.x0 - 4, pit.x1 + 4, 90)
	end
	-- crane 1 and crane 3: only their hook blocks, hoisted short
	works:cables(drums[1], H.HB1.at + V(0, 3, 0), 1.2)
	works:cables(drums[3], H.HB3.at + V(0, 3, 0), 1.2)
	works:hold("HB1", H.HB1.at, "hookBlock")
	works:hold("HB3", H.HB3.at, "hookBlock")
	-- crane 2 and crane 4: girders still slung; crane 5: a freight cage of stock, lowered far down
	works:load("G2", S.G2, -14, drums[2])
	works:load("G4", S.G4, -34, drums[4])
	works:cage("K5", S.K5, -30, drums[5]) -- on long slings, clear of the rope from the girder above
	works:block("Lug", "rust", V(89.6, -47, 469), V(90.4, -45.6, 471.8), false)
	works:hold("SH4", H.SH4.at, "shackle")
	works:block("Lug", "rust", V(89.6, -141, 507), V(90.4, -139.6, 509.8), false)
	works:hold("SH5", H.SH5.at, "shackle")
	-- the cab of crane 1, its window still lit: the crane line's lamp
	works:block("CraneCab", "steel", V(76, -4, 164), V(84, 4, 176))
	works:lamp(V(80, -4.5, 170), 30)
	task.wait()

	-- (a) The dock jib out of the near wall
	works:jib("J1", S.J1, 30)
	works:lamp(V(96, -10, 128), 28, nil, V(96, -13, 129))

	-- (b) The racks on the left wall
	works:rack("R1", S.R1, pit.x0, 1)
	works:rack("R2", S.R2, pit.x0, 1)
	works:rack("R3", S.R3, pit.x0, 1)
	works:downcomer("D1", S.D1, pit.x0, 1)
	works:gallery("V1", S.V1, pit.x0)
	for z = 438, 456, 9 do -- the valves the gallery is there for
		works:cylinder("ValveWheel", "rust", V(-220, -139, z), V(-218.4, -139, z), 4, false)
	end
	works:tray("T1", S.T1, pit.x0, 1)
	works:gallery("G1", S.G1, pit.x0, pit.z1)
	works:stair("S1", S.S1, pit.z1)
	works:gallery("ML", S.ML, nil, pit.z1)
	works:gallery("ML2", S.ML2, nil, pit.z1)
	works:stair("S2", S.S2, pit.z1)
	works:lamp(V(-218, -8, 96), 30, nil, V(-220, -8, 96))
	works:lamp(V(-218, -136, 446), 30, nil, V(-220, -136, 446))
	-- the warning beacon at the gantry stair, still turning over
	local beacon = works:lamp(V(-190, -147, 558.6), 40, Works.WARN, V(-190, -147, 560))
	beacon.Name = "WarningLamp"
	beacon:SetAttribute("Blink", 1.1)
	task.wait()

	-- (c) The freight floors
	works:floor("F1", S.F1, { "z1", "x0" }, true, pit.z0)
	works:floor("F1b", S.F1b, { "z0", "z1" }, true)
	works:fallen("L1", S.L1)
	works:floor("F2", S.F2, { "z1", "x1" }, true)
	works:fallenBeam(W.solids[1])
	works:floor("F2b", S.F2b, { "z1" }, true)
	works:floor("F3", S.F3, { "z0" }, true)
	works:fallen("L2", S.L2)
	works:floor("F4", S.F4, { "z1" }, true)
	-- the runway beam over the gap, from the left wall to a column, and the eye under it
	works:ibeam(V(pit.x0, -41.6, 378), V(-36, -41.6, 378), 3, 2)
	works:block("Column", "concrete", V(-38, -700, 376), V(-34, -40, 380))
	works:hold("EC1", H.EC1.at, "eye")
	works:bar("EyeBracket", "rust", V(-92, -127.5, 524), V(-92, -127.5, 528), 1, 1, false)
	works:hold("EC2", H.EC2.at, "eye")
	-- what was left on the floors: cages of stock on the floor rails, crates
	works:block("FloorRail", "rust", V(-150, -14, 4), V(-149, -13.6, 70), false)
	works:block("FloorRail", "rust", V(-140, -14, 4), V(-139, -13.6, 70), false)
	works:block("StockCage", "rust", V(-152, -14, 40), V(-137, -6, 56))
	works:block("Crate", "wood", V(-95, -66, 228), V(-87, -60, 236))
	works:block("Crate", "wood", V(-150, -72, 330), V(-142, -67, 338))
	works:lamp(V(-64, -60, 296), 30, nil, V(-64, -66, 296))
	works:lamp(V(-64, -122, 520), 30, nil, V(-64, -127, 520))
	task.wait()

	-- (d) The offices in the right wall
	works:office("O1", S.O1, pit.x1)
	works:office("O2", S.O2, pit.x1, { 188, 230 })
	works:fallen("L3", S.L3)
	works:office("O3", S.O3, pit.x1, { 270, 320 })
	works:office("O4", S.O4, pit.x1)
	works:office("O5", S.O5, pit.x1)
	works:fallen("L4", S.L4)
	works:davit(H.DV1.at, pit.x1)
	works:hold("DV1", H.DV1.at, "davit")
	works:hoistBeam(H.DV2.at, pit.x1)
	works:hold("DV2", H.DV2.at, "eye")
	works:hoistBeam(H.DV3.at, pit.x1)
	works:hold("DV3", H.DV3.at, "eye")
	works:lamp(V(218, -4, 60), 30, nil, V(220, -4, 60))
	works:lamp(V(218, -46, 330), 30, nil, V(220, -46, 330))
	task.wait()

	-- The lift guide rails in the far right corner, running down into the haze
	for _, x in { 196, 206 } do
		works:block("GuideRail", "steel", V(x - 0.6, deep, 553), V(x + 0.6, 0, 556))
	end
	for y = -20, deep + 40, -36 do
		works:block("RailBracket", "rust", V(194, y - 1, 555), V(208, y + 1, pit.z1), false)
	end

	-- The quay: freight landing where the ways meet. Bollards, the watchman's lamp, bay 4 painted on the floor.
	works:block("Quay", "slab", S.Quay.cf.Position - S.Quay.size / 2, S.Quay.cf.Position + S.Quay.size / 2):SetAttribute("Stand", "Quay")
	for x = -190, 190, 38 do
		works:cylinder("Bollard", "rust", V(x, W.QUAY, 484), V(x, W.QUAY + 2.6, 484), 2.2)
	end
	works:block("QuayEdge", "paint", V(-215, W.QUAY, 480.5), V(215, W.QUAY + 0.05, 481.5), false)
	number(works, "04", V(-6, W.QUAY, 536), 10)
	works:block("LampPost", "rust", V(17.6, W.QUAY, 523.6), V(18.4, W.QUAY + 11, 524.4))
	works:bar("LampArm", "rust", V(18, W.QUAY + 10.6, 524), V(14, W.QUAY + 10.6, 524), 0.4, 0.4, false)
	works:lamp(V(13.6, W.QUAY + 9.4, 524), 36)
	-- The two logs: a dispatcher's ledger on the lectern at the bay, and a note left on the watchman's desk below
	local function log(name: string, look: string, cf: CFrame, size: Vector3, object: string, text: string)
		local part = works:part(name, look, cf, size, false)
		part.CanQuery = true
		part:SetAttribute("Text", text)
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "LogPrompt"
		prompt.ActionText = "Read"
		prompt.ObjectText = object
		prompt.KeyboardKeyCode = Enum.KeyCode.F
		prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.Style = Enum.ProximityPromptStyle.Custom -- drawn by PromptClient
		prompt.Parent = part
	end
	works:block("Lectern", "steel", V(-23, 0, -15.6), V(-20, 3.6, -14.4))
	log("Ledger", "paint", CFrame.new(-21.5, 3.75, -15) * CFrame.Angles(math.rad(-12), 0, 0), V(2.6, 0.3, 1.8), "Dispatch ledger",
		W.LOGS[1])
	works:block("WatchDesk", "wood", V(20, W.QUAY, 527), V(25, W.QUAY + 2.8, 530))
	log("Note", "paint", CFrame.new(22.5, W.QUAY + 2.9, 528.5) * CFrame.Angles(0, math.rad(14), 0), V(1.4, 0.06, 1.9), "Note",
		W.LOGS[2])
	pad(works, "LandingPad", LANDING)
	pad(works, "StartPad", START)

	model:SetAttribute("Origin", W.ORIGIN)
	model:SetAttribute("Start", W.ORIGIN + START + V(0, 3, 0))
	model:SetAttribute("Landing", W.ORIGIN + LANDING + V(0, 3, 0))
	model.Parent = workspace
	return `proof built: {works.parts} parts`
end
