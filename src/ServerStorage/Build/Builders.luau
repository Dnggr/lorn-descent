-- Builders: spider machines that walk the structure. World.BuilderMotion poses them on each client.
local CollectionService = game:GetService("CollectionService")

local Kit = require(script.Parent.Kit)

local PALE = Color3.fromRGB(255, 244, 214)

local Builders = {}

-- surface: middle of its path; it walks back and forth along the surface's Z axis, feet on -Y.
function Builders.add(parent: Instance, name: string, surface: CFrame, length: number, scale: number, speed: number, eyes: Color3?)
	local model = Instance.new("Model")
	model.Name = name
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	local eyeColor = eyes or PALE
	local kit = Kit.new(model, surface, { main = eyeColor, accent = eyeColor })
	local rest = Vector3.new(0, 40, 0) * scale
	local function piece(pieceName: string, size: Vector3)
		local part = kit:part(pieceName, "Rust", rest, size * scale)
		part.CanCollide = false
		part:SetAttribute("Hook", true)
		part.Color = Color3.fromRGB(200, 192, 180)
	end
	piece("Body", Vector3.new(34, 18, 54))
	piece("Head", Vector3.new(20, 12, 16))
	for i = 1, 3 do
		kit:glow(rest, Vector3.new(3, 3, 1) * scale, if i == 2 then 60 else nil).Name = "Eye" .. i
	end
	kit:glow(rest, Vector3.new(5, 0.8, 34) * scale, 60, eyes or Color3.fromRGB(255, 170, 90)).Name = "Belly"
	for i = 1, 6 do
		piece("Upper" .. i, Vector3.new(5, 5, 44))
		piece("Lower" .. i, Vector3.new(3.4, 3.4, 58))
	end
	model:SetAttribute("Surface", surface)
	model:SetAttribute("Length", length)
	model:SetAttribute("Scale", scale)
	model:SetAttribute("Speed", speed)
	model:SetAttribute("Calm", eyeColor)
	CollectionService:AddTag(model, "Builder")
	model.Parent = parent
end

return Builders
