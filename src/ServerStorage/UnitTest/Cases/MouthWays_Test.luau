-- Tests for ServerStorage.Build.MouthWays: the Mouth's ways down, stage by stage, proved edge by edge with
-- Movement/Reach.
return function(t)
	local Reach = require(game:GetService("ReplicatedStorage").Movement.Reach)
	local Chapters = require(game:GetService("ReplicatedStorage").World.Chapters)
	local W = require(game:GetService("ServerStorage").Build.MouthWays)
	local Works = require(game:GetService("ServerStorage").Build.Works)
	local expect = t.expect

	t.test("every edge of every way is makeable with the game's numbers", function()
		local failed = {}
		for _, edge in W.edges do
			local ok, why = W.prove(edge, Reach)
			if not ok then
				table.insert(failed, `{edge.way} {edge.from}-{edge.to} {edge.kind}: {why}`)
			end
		end
		expect.equal(table.concat(failed, "; "), "")
	end)

	t.test("four ways, each from the apron to the quay, mostly running and the rope", function()
		for _, way in { "A", "B", "C", "D" } do
			expect.truthy(W.connected(way))
			expect.truthy(W.moving(way) >= 0.7)
		end
	end)

	t.test("from the quay four more ways, each down to the pump house, mostly running and the rope", function()
		local stage = W.STAGES[2]
		expect.equal(stage.from, "Quay")
		expect.equal(stage.to, "Pumps")
		for _, way in stage.ways do
			expect.truthy(W.connected(way, "Quay", "Pumps"))
			expect.truthy(W.moving(way) >= 0.7)
			-- a way of stage 2 never goes back up to the apron's ways
			expect.falsy(W.connected(way, "Quay", "Apron"))
		end
	end)

	t.test("the pump house is well below the quay, and the stages follow on", function()
		expect.truthy(W.QUAY - W.PUMPS >= 280)
		expect.equal(W.STAGES[1].to, W.STAGES[2].from)
		expect.equal(W.STAGES[2].to, W.STAGES[3].from)
		-- stage 3 is the longest yet
		expect.truthy(W.PUMPS - W.DRIVE >= 380)
	end)

	t.test("from the pump house four more ways, each down to the drive floor, mostly running and the rope", function()
		local stage = W.STAGES[3]
		expect.equal(stage.from, "Pumps")
		expect.equal(stage.to, "Drive")
		for _, way in stage.ways do
			expect.truthy(W.connected(way, "Pumps", "Drive"))
			expect.truthy(W.moving(way) >= 0.7)
			expect.falsy(W.connected(way, "Pumps", "Quay"))
		end
		-- the ways branch and merge: some edges are shared by two or more ways, and no way is all shared
		local shared = 0
		for _, edge in W.edges do
			if edge.also then
				shared += 1
			end
		end
		expect.truthy(shared >= 2)
		for _, way in stage.ways do
			local own = 0
			for _, edge in W.edges do
				if edge.way == way and W.stands[edge.to].stage == 3 then
					own += 1
				end
			end
			expect.truthy(own >= 4)
		end
	end)

	t.test("stage 3 has a long run, a big swing and a long span", function()
		local longest, deepest, span = 0, 0, 0
		for _, edge in W.edges do
			local to = W.stands[edge.to]
			if to.stage == 3 then
				if edge.kind == "run" and to.lean then
					longest = math.max(longest, to.size.Z)
				end
				if edge.kind == "swing" then
					local from = W.stands[edge.from]
					deepest = math.max(deepest, (from.cf.Y + from.size.Y / 2) - (to.cf.Y + to.size.Y / 2))
				end
			end
		end
		for _, name in { "BusBridgeE", "BusBridgeW1", "BridgeBay", "BusBridgeW2", "FeedEast", "FeedNorth" } do
			span += W.stands[name].size.X
		end
		expect.truthy(longest >= 250)
		expect.truthy(deepest >= 100)
		expect.truthy(span >= 370)
	end)

	t.test("in stage 3 the Works takes over by degrees, and the last of dispatch leads only into it", function()
		local function share(lo: number, hi: number): (number, number)
			local all, works = 0, 0
			for _, stand in W.stands do
				local y = stand.cf.Y
				if stand.stage == 3 and y <= hi and y > lo then
					all += 1
					works += if stand.works then 1 else 0
				end
			end
			return works, all
		end
		local topWorks, top = share(-680, -500)
		local lowWorks, low = share(-1000, -800)
		expect.truthy(top >= 6 and low >= 4)
		expect.truthy(topWorks / top < 3 / 4)
		expect.truthy(topWorks / top >= 1 / 3)
		-- at the bottom all of it is the Works but one place, the last of dispatch, chosen
		expect.equal(low - lowWorks, 1)
		expect.falsy(W.stands.LoadHouse.works)
		for _, edge in W.edges do
			if edge.from == "LoadHouse" then
				expect.truthy(W.stands[edge.to].works)
			end
		end
		expect.truthy(W.stands.Drive.works and W.stands.DriveN.works and W.stands.DriveE.works)
	end)

	t.test("the ways cross over midway, in both stages", function()
		for _, stage in W.STAGES do
			local crossings = 0
			for _, edge in W.edges do
				if edge.way == stage.cross then
					crossings += 1
					local fromWay, toWay
					for _, e in W.edges do
						if e.way ~= stage.cross and (e.from == edge.from or e.to == edge.from) then
							fromWay = e.way
						end
						if e.way ~= stage.cross and (e.from == edge.to or e.to == edge.to) then
							toWay = e.way
						end
					end
					expect.truthy(fromWay and toWay and fromWay ~= toWay)
				end
			end
			expect.truthy(crossings >= 1)
		end
	end)

	t.test("stage 2 has a shortcut, and taking it misses a place the way otherwise goes through", function()
		local short = {}
		for _, edge in W.edges do
			if edge.short then
				short[edge.to] = true
			end
		end
		expect.truthy(next(short) ~= nil)
		-- without the shortcut's edges the way still gets down; with only them it skips a stand of its own
		local skipped = false
		for _, edge in W.edges do
			if edge.short and short[edge.to] and W.stands[edge.to].stage == 2 then
				for _, e in W.edges do
					if e.way == edge.way and not e.short and e.to == edge.to and e.from ~= edge.from then
						skipped = true
					end
				end
			end
		end
		expect.truthy(skipped)
	end)

	t.test("by the pump house a good part of what is touched belongs to the Works, and none of it at the top", function()
		local all, works = 0, 0
		for _, stand in W.stands do
			if stand.stage == 2 then
				all += 1
				works += if stand.works then 1 else 0
			end
		end
		expect.truthy(works / all >= 1 / 3)
		expect.truthy(works / all < 2 / 3)
		-- what the quay's ways land on first is still dispatch, but for one valve gallery on a wall
		local first = 0
		for _, edge in W.edges do
			if edge.from == "Quay" and W.stands[edge.to].works then
				first += 1
			end
		end
		expect.truthy(first <= 1)
		expect.truthy(W.stands.Pumps.works)
	end)

	t.test("the pit's floor is below every stand, and the Mouth's own light reaches past it", function()
		for _, stand in W.stands do
			expect.truthy(stand.cf.Y > Works.FLOOR + 300)
		end
		expect.truthy(Chapters.proof.min.Y < Works.FLOOR)
	end)

	t.test("a gap too wide is caught", function()
		local edge = { way = "T", from = "R1", to = "R3", kind = "jump", aim = Vector3.new(-213, -23, 220) }
		expect.falsy((W.prove(edge, Reach)))
	end)
end
