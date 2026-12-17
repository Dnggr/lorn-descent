-- Chapters are depth zones. Each has a title, light colours for the map builder, and a mood that
-- blends into the next one as the player descends.
local Lighting = game:GetService("Lighting")

local rgb = Color3.fromRGB

local Chapters = {
	{
		number = "I", name = "LAST LIGHT", line = "They say there is somewhere green below.",
		top = math.huge,
		colors = { main = rgb(255, 196, 130), accent = rgb(255, 138, 92) },
		mood = {
			at = 0, ClockTime = 17.4, Brightness = 5, Ambient = rgb(168, 128, 142), OutdoorAmbient = rgb(188, 142, 150), Exposure = 0.3,
			AirColor = rgb(255, 168, 122), AirDecay = rgb(150, 74, 104), Density = 0.3, Haze = 2.2, Glare = 0.6,
			Tint = rgb(255, 240, 228), Saturation = 0.15, Contrast = 0.08,
		},
	},
	{
		number = "II", name = "THE RUST VEINS", line = "The sun does not follow you here.",
		top = -200,
		colors = { main = rgb(255, 164, 72), accent = rgb(72, 220, 205) },
		mood = {
			at = -420, ClockTime = 17.95, Brightness = 0.8, Ambient = rgb(182, 166, 152), OutdoorAmbient = rgb(182, 166, 152), Exposure = 0.3,
			AirColor = rgb(112, 164, 156), AirDecay = rgb(110, 70, 60), Density = 0.36, Haze = 2, Glare = 0,
			Tint = rgb(255, 246, 236), Saturation = 0.15, Contrast = 0.1,
		},
	},
	{
		number = "III", name = "LANTERN ROWS", line = "Someone still keeps the lamps burning.",
		top = -620,
		colors = { main = rgb(255, 92, 178), accent = rgb(70, 214, 255) },
		mood = {
			at = -900, ClockTime = 18.05, Brightness = 0.3, Ambient = rgb(164, 130, 204), OutdoorAmbient = rgb(164, 130, 204), Exposure = 0.3,
			AirColor = rgb(132, 88, 170), AirDecay = rgb(70, 50, 120), Density = 0.36, Haze = 2, Glare = 0,
			Tint = rgb(250, 240, 255), Saturation = 0.25, Contrast = 0.1,
		},
	},
	{
		number = "IV", name = "THE STILL", line = "No lamps. No voices. Still, something is lit.",
		top = -1250,
		colors = { main = rgb(150, 255, 214), accent = rgb(96, 170, 255) },
		mood = {
			at = -1480, ClockTime = 18.05, Brightness = 0.2, Ambient = rgb(116, 176, 180), OutdoorAmbient = rgb(116, 176, 180), Exposure = 0.3,
			AirColor = rgb(72, 150, 148), AirDecay = rgb(34, 72, 96), Density = 0.4, Haze = 2, Glare = 0,
			Tint = rgb(238, 255, 250), Saturation = 0.1, Contrast = 0.12,
		},
	},
}

function Chapters.indexAt(y: number): number
	local index = 1
	for i, chapter in ipairs(Chapters) do
		if y <= chapter.top then
			index = i
		end
	end
	return index
end

function Chapters.at(y: number)
	return Chapters[Chapters.indexAt(y)]
end
Chapters[3].shanty = true

-- The blended mood at a height.
function Chapters.moodAt(y: number)
	local from, to = Chapters[1].mood, Chapters[1].mood
	for _, chapter in ipairs(Chapters) do
		to = chapter.mood
		if y >= to.at then
			break
		end
		from = to
	end
	local alpha = if from == to then 0 else math.clamp((from.at - y) / (from.at - to.at), 0, 1)
	local mood = {}
	for key, value in from do
		local target = to[key]
		mood[key] = if typeof(value) == "Color3" then value:Lerp(target, alpha) else value + (target - value) * alpha
	end
	return mood
end

local function ensure(class: string): Instance
	local found = Lighting:FindFirstChildOfClass(class)
	if not found then
		found = Instance.new(class)
		found.Parent = Lighting
	end
	return found
end

-- Sets the light for a height. Used every frame by the client and once by the map builder.
function Chapters.apply(y: number)
	local mood = Chapters.moodAt(y)
	Lighting.ClockTime = mood.ClockTime
	Lighting.Brightness = mood.Brightness
	Lighting.ExposureCompensation = mood.Exposure
	Lighting.Ambient = mood.Ambient
	Lighting.OutdoorAmbient = mood.OutdoorAmbient
	local air = ensure("Atmosphere") :: Atmosphere
	air.Color = mood.AirColor
	air.Decay = mood.AirDecay
	air.Density = mood.Density
	air.Haze = mood.Haze
	air.Glare = mood.Glare
	local grade = ensure("ColorCorrectionEffect") :: ColorCorrectionEffect
	grade.TintColor = mood.Tint
	grade.Saturation = mood.Saturation
	grade.Contrast = mood.Contrast
	local bloom = ensure("BloomEffect") :: BloomEffect
	bloom.Intensity = 0.7
	bloom.Size = 28
	bloom.Threshold = 1.1
end

return Chapters
