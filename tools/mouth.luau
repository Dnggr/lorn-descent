-- Edit mode, after tools/sync.luau (in a separate run: a sync in the same run can build from the old source).
-- Rebuilds only the Mouth (Build/Proof) from fresh copies of the builders, then checks it: every edge still flies
-- clear of what was built (Build/MouthCheck) and every part is held (Survey.mouth). Leaves the Edit light as the
-- map builder does. Returns one report; anything after "CHECK:" or "SURVEY:" other than the summary is a problem.
if game:GetService("RunService"):IsRunning() then
	return "playtest running"
end
local s = game.ServerStorage.Build:Clone()
s.Name = "BuildFresh"
s.Parent = game.ServerStorage
local c = game.ReplicatedStorage.World.Chapters:Clone()
c.Name = "ChaptersFresh"
c.Parent = game.ReplicatedStorage.World
local _, result = xpcall(function()
	local began = os.clock()
	local built = require(s.Proof)()
	local problems, summary = require(s.MouthCheck)()
	local survey = require(s.Survey).mouth(workspace.Proof)
	local lights, names = 0, {}
	for _, d in workspace.Proof:GetDescendants() do
		if d:IsA("PointLight") then
			lights += 1
		elseif d:IsA("BasePart") then
			names[d.Name] = (names[d.Name] or 0) + 1
		end
	end
	local list = {}
	for name, count in names do
		if count >= 60 then
			table.insert(list, name .. " " .. count)
		end
	end
	table.sort(list)
	require(c).apply(0)
	return string.format("%s (%.0f s)\nCHECK: %s\n%s\nSURVEY: parts %d held %d\n%s\nlights %d\nmost: %s", built, os.clock() - began,
		summary, table.concat(problems, "\n"), survey.parts, survey.held, table.concat(survey.problems, "\n"), lights,
		table.concat(list, ", "))
end, function(problem)
	return problem .. "\n" .. debug.traceback()
end)
s:Destroy()
c:Destroy()
return result
