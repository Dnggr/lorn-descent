-- Edit mode: pulls src/ from tools/serve.py, rebuilds the map and reports. Keep it runnable as one paste.
if game:GetService("RunService"):IsRunning() then
	return "playtest running"
end
local HttpService = game:GetService("HttpService")
local known = {}
for _, item in HttpService:JSONDecode(HttpService:GetAsync("http://localhost/", true)) do
	known[table.concat(item.path, "/")] = true
	local parent = game:GetService(item.path[1])
	for i = 2, #item.path - 1 do
		parent = parent:FindFirstChild(item.path[i])
	end
	local name = item.path[#item.path]
	local target = parent:FindFirstChild(name)
	if target and target.Source == item.source then
		continue
	end
	if target then
		target:Destroy()
	end
	target = Instance.new(item.class)
	target.Name = name
	target.Source = item.source
	target.Parent = parent
end
-- Builders that were renamed or removed in src/
for _, module in game.ServerStorage.Build:GetChildren() do
	if module:IsA("ModuleScript") and not known["ServerStorage/Build/" .. module.Name] then
		module:Destroy()
	end
end
-- Edit mode remembers modules it has required, so build from fresh copies
for _, name in { "World", "Movement" } do
	for _, module in game.ReplicatedStorage[name]:GetChildren() do
		local fresh = module:Clone()
		module:Destroy()
		fresh.Parent = game.ReplicatedStorage[name]
	end
end
local folder = game.ServerStorage.Build:Clone()
folder.Parent = game.ServerStorage
local _, result = xpcall(function()
	return require(folder.LayerOne)()
end, function(problem)
	return problem .. "\n" .. debug.traceback()
end)
folder:Destroy()
return result
