-- Tests for ReplicatedStorage.World.Saves: whichever server writes last, a player's progress never goes backwards.
return function(t)
	local World = game:GetService("ReplicatedStorage").World
	local Saves = require(World.Saves)
	local expect = t.expect

	local function save(fields)
		local data = {
			run = 1, checkpoint = 0, heard = {}, tasks = {}, learned = {}, funnel = {},
			descent = { elapsed = 0, pads = {}, falls = 0, chain = 0 }, bests = { halls = {} },
		}
		for key, value in fields do
			data[key] = value
		end
		return data
	end
	local function has(list, value): boolean
		return table.find(list, value) ~= nil
	end

	t.test("an older save that is deeper keeps its checkpoint", function()
		local merged = Saves.merge(save({ checkpoint = 20 }), save({ checkpoint = 7 }))
		expect.equal(merged.checkpoint, 20)
	end)

	t.test("a newer save that is deeper keeps its checkpoint", function()
		local merged = Saves.merge(save({ checkpoint = 7 }), save({ checkpoint = 20 }))
		expect.equal(merged.checkpoint, 20)
	end)

	t.test("a save from before any field existed merges without losing the other's", function()
		-- a save from before runs were counted is run 0, as is the state loaded from it
		local merged = Saves.merge({ checkpoint = 5 }, save({ run = 0, checkpoint = 3, heard = { 2 }, learned = { "hook" } }))
		expect.equal(merged.checkpoint, 5)
		expect.truthy(has(merged.heard, 2))
		expect.truthy(has(merged.learned, "hook"))
		expect.equal(merged.descent.falls, 0)
		local fromNothing = Saves.merge(nil, save({ checkpoint = 4 }))
		expect.equal(fromNothing.checkpoint, 4)
		local garbage = Saves.merge("junk", { checkpoint = "x", heard = "y" })
		expect.equal(garbage.checkpoint, 0)
		expect.equal(#garbage.heard, 0)
	end)

	t.test("logs heard on two servers are both kept, once each", function()
		local merged = Saves.merge(save({ heard = { 1, 2, 5 } }), save({ heard = { 2, 3 } }))
		expect.equal(#merged.heard, 4)
		for _, index in { 1, 2, 3, 5 } do
			expect.truthy(has(merged.heard, index))
		end
	end)

	t.test("lit things, lessons and funnel steps are unions", function()
		local merged = Saves.merge(
			save({ tasks = { "2.1" }, learned = { "hook" }, funnel = { 1, 2 } }),
			save({ tasks = { "2.2", "2.1" }, learned = { "reel" }, funnel = { 3 } })
		)
		expect.equal(#merged.tasks, 2)
		expect.equal(#merged.learned, 2)
		expect.equal(#merged.funnel, 3)
	end)

	t.test("bests are the lower of the two, per hall and for the descent", function()
		local merged = Saves.merge(
			save({ bests = { halls = { ["2"] = 100, ["3"] = 80 }, descent = 900 } }),
			save({ bests = { halls = { ["2"] = 120, ["4"] = 60 }, descent = 1200 } })
		)
		expect.equal(merged.bests.halls["2"], 100)
		expect.equal(merged.bests.halls["3"], 80)
		expect.equal(merged.bests.halls["4"], 60)
		expect.equal(merged.bests.descent, 900)
		local one = Saves.merge(save({ bests = { halls = {} } }), save({ bests = { halls = {}, descent = 700 } }))
		expect.equal(one.bests.descent, 700)
	end)

	t.test("counts of the same descent are the larger", function()
		local merged = Saves.merge(
			save({ descent = { elapsed = 300, pads = { ["1"] = 5 }, falls = 4, chain = 9 } }),
			save({ descent = { elapsed = 200, pads = { ["1"] = 5, ["2"] = 60 }, falls = 2, chain = 12 } })
		)
		expect.equal(merged.descent.elapsed, 300)
		expect.equal(merged.descent.falls, 4)
		expect.equal(merged.descent.chain, 12)
		expect.equal(merged.descent.pads["2"], 60)
	end)

	t.test("a new descent begun from the gate is not undone by an older save of the last one", function()
		local merged = Saves.merge(
			save({ run = 1, checkpoint = 39, tasks = { "2.1" }, heard = { 39 }, descent = { elapsed = 999, pads = {}, falls = 3, chain = 0 } }),
			save({ run = 2, checkpoint = 2, tasks = {}, heard = { 1 } })
		)
		expect.equal(merged.run, 2)
		expect.equal(merged.checkpoint, 2)
		expect.equal(#merged.tasks, 0)
		expect.equal(merged.descent.falls, 0)
		expect.truthy(has(merged.heard, 39)) -- what was heard is never lost
		local stale = Saves.merge(save({ run = 2, checkpoint = 2 }), save({ run = 1, checkpoint = 39 }))
		expect.equal(stale.run, 2)
		expect.equal(stale.checkpoint, 2)
	end)

	t.test("a session whose save could not be read is merged into the save, not over it", function()
		local stored = save({ run = 3, checkpoint = 25, heard = { 1, 9 }, bests = { halls = { ["2"] = 50 }, descent = 800 } })
		local played = save({ checkpoint = 4, heard = { 3 } })
		played.run = nil -- not known: the read failed
		local merged = Saves.merge(stored, played)
		expect.equal(merged.run, 3)
		expect.equal(merged.checkpoint, 25)
		expect.equal(#merged.heard, 3)
		expect.equal(merged.bests.descent, 800)
	end)

	t.test("chapters reached on foot are a union; a descent broken or carried on either server stays so", function()
		local merged = Saves.merge(
			save({ walked = { 1, 2 }, descent = { elapsed = 10, pads = {}, falls = 0, chain = 0, broken = true } }),
			save({ walked = { 3 }, descent = { elapsed = 20, pads = {}, falls = 0, chain = 0, carriedInto = 3 } })
		)
		expect.equal(#merged.walked, 3)
		expect.truthy(merged.descent.broken)
		expect.equal(merged.descent.carriedInto, 3)
		expect.truthy(merged.descent.carried)
	end)

	t.test("how the player runs and hooks is kept: the one changed last, whichever server, any descent", function()
		local stored = save({ controls = { run = "hold", hook = "click", at = 100 } })
		expect.equal(Saves.merge(stored, save({})).controls.run, "hold") -- a session that never changed it
		expect.equal(Saves.merge(nil, stored).controls.hook, "click")
		local changed = Saves.merge(stored, save({ controls = { run = "toggle", hook = "hold", at = 200 } }))
		expect.equal(changed.controls.run, "toggle")
		expect.equal(changed.controls.hook, "hold")
		local stale = Saves.merge(stored, save({ controls = { run = "always", hook = "hold", at = 50 } }))
		expect.equal(stale.controls.run, "hold")
		-- a new descent does not reset it
		local newer = Saves.merge(stored, save({ run = 2 }))
		expect.equal(newer.controls.run, "hold")
		expect.equal(Saves.merge(save({}), save({})).controls, nil) -- never set: the game's default, not stored
		expect.equal(Saves.clean({ controls = { run = "fly" } }).controls.run, "always")
	end)
end
