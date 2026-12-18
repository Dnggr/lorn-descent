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
