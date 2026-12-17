-- Runs every case module in UnitTest.Cases on the server during Play.
-- Usage: return require(game.ServerStorage.UnitTest.RunUnitTest)(filter)
local expect = {}
function expect.equal(a, b)
	if a ~= b then error(`expected {b}, got {a}`, 2) end
end
function expect.near(a, b, tolerance)
	if type(a) ~= "number" or not (math.abs(a - b) <= (tolerance or 1e-6)) then
		error(`expected about {b}, got {a}`, 2)
	end
end
function expect.truthy(v)
	if not v then error(`expected truthy, got {v}`, 2) end
end
function expect.falsy(v)
	if v then error(`expected falsy, got {v}`, 2) end
end

return function(filter: string?)
	local passed, failures = 0, {}
	for _, module in script.Parent.Cases:GetChildren() do
		if filter and not string.find(module.Name, filter, 1, true) then continue end
		local t = { expect = expect }
		function t.test(name, fn)
			local ok, err = pcall(fn)
			if ok then
				passed += 1
			else
				table.insert(failures, `{module.Name} > {name}: {err}`)
			end
		end
		local ok, err = pcall(function() require(module)(t) end)
		if not ok then table.insert(failures, `{module.Name}: {err}`) end
	end
	local summary = `[SUMMARY] {passed} passed, {#failures} failed`
	print(summary)
	return summary .. "\n" .. table.concat(failures, "\n")
end
