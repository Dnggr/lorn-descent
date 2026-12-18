-- Every hall's task can be finished, and everyone in it has something to say.
return function(t)
	local World = game:GetService("ReplicatedStorage").World
	local Halls = require(World.Halls)
	local Story = require(World.Story)
	local Tasks = require(World.Tasks)
	local Routes = require(game:GetService("ServerStorage").Build.Routes)
	local expect = t.expect

	t.test("every hall places every thing to switch on, once, in order", function()
		for i = 2, #Halls do
			local placed = 0
			for _, steps in Routes.of(Halls[i]) do
				for _, step in steps do
					if step.task then
						placed += 1
						expect.equal(step.task, placed)
					end
					if step.remnant then
						expect.equal(Tasks.Remnants[step.remnant].hall, i)
					end
				end
			end
			expect.equal(placed, Tasks[i].need)
		end
	end)

	t.test("there is a log for every checkpoint", function()
		local count = 5 + 1 -- the shaft's corners, and the gate
		for i = 2, #Halls do
			for _, steps in Routes.of(Halls[i]) do
				for _, step in steps do
					count += if step.checkpoint then 1 else 0
				end
			end
		end
		expect.equal(#Story, count)
	end)

	t.test("counting finds the first missing thing and knows when a hall is done", function()
		local done = { ["2.1"] = true, ["2.3"] = true }
		local count, missing = Tasks.count(done, 2)
		expect.equal(count, 2)
		expect.equal(missing, 2)
		expect.equal(Tasks.complete(done, 2), false)
		done["2.2"] = true
		expect.equal(Tasks.complete(done, 2), true)
		expect.equal(Tasks.complete(done, 3), false)
	end)

	t.test("every remnant speaks before and after", function()
		for _, remnant in Tasks.Remnants do
			expect.truthy(Halls[remnant.hall] ~= nil)
			expect.truthy(#remnant.before > 0 and #remnant.after > 0)
		end
	end)

	-- The first pass of the big structure is grey: shapes and route only. Turn Halls.grey off and this has to change.
	t.test("a grey map has nothing to switch on, nobody to talk to and nothing to press", function()
		if not Halls.grey then
			return
		end
		local CollectionService = game:GetService("CollectionService")
		local layer = workspace.LayerOne
		for _, item in CollectionService:GetTagged("TaskItem") do
			expect.truthy(item:GetPivot().Position.Y > -900) -- the shaft keeps its fuses; it was not rebuilt
		end
		for _, part in layer:GetDescendants() do
			if part.Name == "Terminal" and not layer.Hall1:IsAncestorOf(part) and part.Parent.Name ~= "Gate" then
				error(part:GetFullName())
			end
		end
		expect.equal(workspace:GetAttribute("Grey"), true)
	end)

	t.test("every hop knows which hall it is in", function()
		local hops = game:GetService("HttpService"):JSONDecode(game:GetService("ServerStorage").RouteHops.Value)
		expect.truthy(#hops > 200)
		for _, hop in hops do
			expect.truthy(hop.hall and hop.hall >= 2 and hop.hall <= #Halls)
		end
	end)
end
