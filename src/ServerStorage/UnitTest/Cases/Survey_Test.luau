-- The dressed halls, read from the built map by Build.Survey: everything a hall needs is there, and nothing floats,
-- hovers off its floor, stands through a deck or hangs in a hop's way.
return function(t)
	local Halls = require(game:GetService("ReplicatedStorage").World.Halls)
	local Survey = require(game:GetService("ServerStorage").Build.Survey)
	local expect = t.expect

	local result, report
	local function survey()
		if not result then
			result, report = Survey(workspace.LayerOne)
		end
		return result
	end

	t.test("every hall below the shaft has its three things, a board, a scope and someone to talk to", function()
		if Halls.grey then
			return
		end
		local halls = survey().halls
		for i = 2, #Halls do
			local hall = halls[i]
			expect.truthy(hall ~= nil)
			expect.equal(hall.items, 3)
			expect.equal(hall.panels, 1)
			expect.truthy(hall.scopes >= 1 and hall.remnants >= 1 and hall.terminals >= 3)
			if Halls[i].build ~= "Yard" then
				expect.equal(hall.hatches, 1)
			end
		end
	end)

	t.test("nothing in a dressed hall floats, hovers or stands in the way", function()
		if Halls.grey then
			return
		end
		local problems = survey().problems
		if #problems > 0 then
			error(`{#problems} problems:\n{table.concat(problems, "\n")}`)
		end
	end)

	t.test("in the Mouth every piece is held, through what it touches, by the walls or the roof", function()
		local proof = workspace:FindFirstChild("Proof")
		if not proof then
			return
		end
		local mouth = Survey.mouth(proof)
		expect.truthy(mouth.parts > 500)
		expect.equal(table.concat(mouth.problems, "\n"), "")
	end)
end
