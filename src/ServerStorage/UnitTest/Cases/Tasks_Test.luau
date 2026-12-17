-- Every chapter's task can be finished, and everyone in it has something to say.
return function(t)
	local Tasks = require(game:GetService("ReplicatedStorage").World.Tasks)
	local Routes = require(game:GetService("ServerStorage").Build.Routes)
	local expect = t.expect

	local function placed(list): ({ number }, { string })
		local tasks, people = {}, {}
		for _, steps in list do
			for _, step in steps do
				if step.task then
					table.insert(tasks, step.task)
				end
				if step.remnant then
					table.insert(people, step.remnant)
				end
			end
		end
		return tasks, people
	end

	t.test("chapters II to IV place every thing to switch on, once, in order", function()
		for chapter, list in { [2] = { Routes.Veins }, [3] = Routes.Lanterns, [4] = { Routes.Still } } do
			local tasks, people = placed(list)
			expect.equal(#tasks, Tasks[chapter].need)
			for i, index in tasks do
				expect.equal(index, i)
			end
			for _, who in people do
				expect.equal(Tasks.Remnants[who].chapter, chapter)
			end
		end
	end)

	t.test("counting finds the first missing thing and knows when a chapter is done", function()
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
			expect.truthy(#remnant.before > 0 and #remnant.after > 0)
		end
	end)
end
