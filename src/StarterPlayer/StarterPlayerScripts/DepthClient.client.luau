-- The Mouth (Build/Proof) is 1500 studs deep and every part of it is in the place. What is far above or below the
-- player cannot be seen through the floors and the haze between, but it is still drawn: so each client takes the
-- fine work of the Mouth (the dressing: small parts, nothing stood on, held, hooked or moving, no lamp, no prompt) out
-- of the world by bands of height, and puts a band back when the player comes within reach of it. The masses (walls,
-- slabs, everything 40 and over) always stay, so the well's shape is the same from anywhere. Per client: what one
-- player sees is no one else's.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local BAND = 250 -- studs of height a band covers
local HIDE = 450 -- a band whose nearest edge is further than this above or below the player goes
local SHOW = 400 -- and comes back within this (the gap so a band at the edge does not flicker)
local FINE = 40 -- parts this big and over are masses, and stay

local model = workspace:WaitForChild("Proof", 120)
if not model then
	return
end

local function keep(part: BasePart): boolean
	if part.Size.X >= FINE or part.Size.Y >= FINE or part.Size.Z >= FINE then
		return true
	end
	if part:GetAttribute("Stand") or part:GetAttribute("Hook") or part:GetAttribute("Root") or part:GetAttribute("Blink") then
		return true
	end
	if CollectionService:HasTag(part, "Checkpoint") or part:FindFirstChildWhichIsA("Light") or part:FindFirstChildWhichIsA("ProximityPrompt")
		or part:FindFirstChildWhichIsA("ParticleEmitter") then
		return true
	end
	local ancestor = part.Parent
	while ancestor and ancestor ~= model do
		if CollectionService:HasTag(ancestor, "Mover") then
			return true
		end
		ancestor = ancestor.Parent
	end
	return false
end

-- sort the fine work into bands (folders under the model, so it stays the Mouth's)
local bands: { [number]: Folder } = {}
local shown: { [number]: boolean } = {}
local function sort()
	local n = 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Parent == model and not keep(d) then
			local k = math.floor(d.Position.Y / BAND)
			local folder = bands[k]
			if not folder then
				folder = Instance.new("Folder")
				folder.Name = "Band" .. k
				folder.Parent = model
				bands[k] = folder
				shown[k] = true
			end
			d.Parent = folder
			n += 1
			if n % 2000 == 0 then
				task.wait()
			end
		end
	end
end
sort()

local function eyeY(): number?
	local camera = workspace.CurrentCamera
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root then
		return (root :: BasePart).Position.Y
	end
	return camera and camera.CFrame.Position.Y
end

while true do
	local y = eyeY()
	if y then
		for k, folder in bands do
			local lo, hi = k * BAND, (k + 1) * BAND
			local away = if y < lo then lo - y elseif y > hi then y - hi else 0
			if shown[k] and away > HIDE then
				folder.Parent = nil
				shown[k] = false
			elseif not shown[k] and away < SHOW then
				folder.Parent = model
				shown[k] = true
			end
		end
	end
	task.wait(0.5)
end
