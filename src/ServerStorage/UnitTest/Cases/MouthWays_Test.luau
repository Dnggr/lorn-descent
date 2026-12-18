-- Tests for ServerStorage.Build.MouthWays: the Mouth's four ways down, proved edge by edge with Movement/Reach.
return function(t)
	local Reach = require(game:GetService("ReplicatedStorage").Movement.Reach)
	local W = require(game:GetService("ServerStorage").Build.MouthWays)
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

	t.test("the ways cross over midway", function()
		local crossings = 0
		for _, edge in W.edges do
			if edge.way == "X" then
				crossings += 1
				local fromWay, toWay
				for _, e in W.edges do
					if e.way ~= "X" and (e.from == edge.from or e.to == edge.from) then
						fromWay = e.way
					end
					if e.way ~= "X" and (e.from == edge.to or e.to == edge.to) then
						toWay = e.way
					end
				end
				expect.truthy(fromWay and toWay and fromWay ~= toWay)
			end
		end
		expect.truthy(crossings >= 1)
	end)

	t.test("a gap too wide is caught", function()
		local edge = { way = "T", from = "R1", to = "R3", kind = "jump", aim = Vector3.new(-213, -23, 220) }
		expect.falsy((W.prove(edge, Reach)))
	end)
end
