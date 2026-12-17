-- Run in Studio (Edit mode) while tools/serve.py is running. Copies src/ into the place.
local HttpService = game:GetService("HttpService")
local items = HttpService:JSONDecode(HttpService:GetAsync("http://localhost/", true))
local names = {}
for _, item in items do
	local parent: Instance = game:GetService(item.path[1])
	for i = 2, #item.path - 1 do
		local name = item.path[i]
		local nextParent = parent:FindFirstChild(name)
		if not nextParent then
			nextParent = Instance.new("Folder")
			nextParent.Name = name
			nextParent.Parent = parent
		end
		parent = nextParent
	end
	local name = item.path[#item.path]
	local target = parent:FindFirstChild(name)
	if target and target.ClassName ~= item.class then
		target:Destroy()
		target = nil
	end
	if not target then
		target = Instance.new(item.class)
		target.Name = name
	end
	if target.Source ~= item.source then
		target.Source = item.source
		table.insert(names, name)
	end
	target.Parent = parent
end
return "updated: " .. table.concat(names, ", ")

-- To rebuild the map after a sync, run this separately. The clone avoids Studio's cached modules:
--   local s = game.ServerStorage.Build:Clone(); s.Parent = game.ServerStorage
--   print(require(s.LayerOne)()); s:Destroy()
