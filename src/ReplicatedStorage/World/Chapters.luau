-- Chapters are places stacked by depth. Each has a title, light colours for the map builder, and a mood
-- that fades into the next one on the slide between them. top is just inside that slide.
local Lighting = game:GetService("Lighting")
local Lamps = require(script.Parent.Lamps)

local rgb = Color3.fromRGB

local Chapters = {
	{
		number = "I", name = "LAST LIGHT", line = "They say there is somewhere green below.",
		top = math.huge,
		colors = { main = rgb(255, 196, 130), accent = rgb(255, 138, 92) },
		mood = {
			ClockTime = 17.4, Brightness = 5, Ambient = rgb(168, 128, 142), OutdoorAmbient = rgb(188, 142, 150), Exposure = 0.3,
			AirColor = rgb(255, 168, 122), AirDecay = rgb(150, 74, 104), Density = 0.3, Haze = 2.2, Glare = 0.6,
			Tint = rgb(255, 240, 228), Saturation = 0.15, Contrast = 0.08,
		},
	},
	{
		number = "II", name = "THE RUST VEINS", line = "Everything that fed the city hangs from here.",
		top = -3119.8,
		colors = { main = rgb(255, 118, 66), accent = rgb(255, 208, 140) },
		mood = {
			ClockTime = 17.95, Brightness = 0.8, Ambient = rgb(226, 172, 154), OutdoorAmbient = rgb(226, 172, 154), Exposure = 0.5,
			AirColor = rgb(206, 124, 100), AirDecay = rgb(140, 66, 56), Density = 0.38, Haze = 2.4, Glare = 0,
			Tint = rgb(255, 234, 224), Saturation = 0.12, Contrast = 0.1,
		},
	},
	{
		number = "III", name = "LANTERN ROWS", line = "Someone still keeps the lamps burning.",
		top = -5858.5,
		colors = { main = rgb(255, 92, 178), accent = rgb(70, 214, 255) },
		mood = {
			ClockTime = 18.05, Brightness = 0.3, Ambient = rgb(164, 130, 204), OutdoorAmbient = rgb(164, 130, 204), Exposure = 0.3,
			AirColor = rgb(132, 88, 170), AirDecay = rgb(70, 50, 120), Density = 0.36, Haze = 2, Glare = 0,
			Tint = rgb(250, 240, 255), Saturation = 0.25, Contrast = 0.1,
		},
	},
	{
		number = "IV", name = "THE STILL", line = "No houses. No voices. Still, something is lit.",
		top = -8756.2,
		colors = { main = rgb(255, 76, 56), accent = rgb(150, 196, 255) },
		mood = {
			ClockTime = 18.05, Brightness = 0.3, Ambient = rgb(156, 170, 204), OutdoorAmbient = rgb(156, 170, 204), Exposure = 0.4,
			AirColor = rgb(124, 142, 186), AirDecay = rgb(72, 86, 134), Density = 0.44, Haze = 2.6, Glare = 0,
			Tint = rgb(240, 244, 255), Saturation = 0, Contrast = 0.08,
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

Chapters.gateDepth = 11598.5 -- studs from the roof to the gate; LayerOne checks these numbers
Chapters.lid = -880 -- under the shaft's floor there is no sun, whatever the chapter
Chapters.shade = 1 -- how bright the air between things is; tight spaces dim it so their lamps matter
Chapters.fog = 1 -- the weather thickens and thins the haze with this
Chapters.lens = false -- far things blurred as through a lens; LightClient turns it on where frames allow
Chapters.clarity = 1 -- how thick the air is, 1 as designed; lookouts thin it so the far side can be seen
local FADE = 120

-- The mood at a height: a chapter's own, fading in over the first part of the slide that leads to it.
function Chapters.moodAt(y: number)
	local index = Chapters.indexAt(y)
	local to = Chapters[index].mood
	local from = if index > 1 then Chapters[index - 1].mood else to
	local alpha = if index > 1 then math.clamp((Chapters[index].top - y) / FADE, 0, 1) else 1
	local mood = {}
	for key, value in from do
		local target = to[key]
		mood[key] = if typeof(value) == "Color3" then value:Lerp(target, alpha) else value + (target - value) * alpha
	end
	return mood
end

-- The Mouth (Build/Proof), a proof of the new descent away from the map, has its own light wherever the player is
-- inside it. deep is what it fades to by the quay. The ambient is high because the works' materials are dark:
-- with less (96 was tried), everything in shade is black.
Chapters.proof = {
	min = Vector3.new(7600, -2300, -200),
	max = Vector3.new(8400, 400, 800),
	mood = {
		-- Black and white, as the owner's reference pictures are: a high sun straight down the pit, hard contrast,
		-- no colour, and pale air, so that what is far goes light and what is near stands dark against it.
		ClockTime = 12.6, Brightness = 4, Ambient = rgb(190, 190, 190), OutdoorAmbient = rgb(200, 200, 200), Exposure = 0.6,
		AirColor = rgb(210, 210, 210), AirDecay = rgb(198, 198, 198), Density = 0.082, Haze = 1, Glare = 0,
		Tint = rgb(255, 255, 255), Saturation = -0.95, Contrast = 0.22,
	},
	deep = {
		Brightness = 4, Ambient = rgb(255, 255, 255), OutdoorAmbient = rgb(255, 255, 255), Exposure = 1.45,
		AirColor = rgb(199, 199, 199), AirDecay = rgb(184, 184, 184), Saturation = -0.6,
	},
	dusk = 14, -- studs under the apron by which the eye has got used to the dark under the pit's roof
	-- Under the pump house (stage 3) the well is deeper than it is wide, and at deep's exposure and air the whole of
	-- it went to milk: what is near is let go dark and crisp again, the air thinned so that walls 300 to 450 off still
	-- read as lined faces, only paler. Faded in over the pump house's last storey (from to to).
	deeper = {
		from = -470, to = -560,
		Exposure = 1.05, Density = 0.058, Haze = 0.7, Contrast = 0.28, Saturation = -0.55,
		Ambient = rgb(225, 225, 225), OutdoorAmbient = rgb(225, 225, 225),
	},
	-- Under the drive floor (stage 4) the halls open out 500 and more across, under roofs that keep the sun off: the
	-- near is let darker still and the air thinner, so the halls' far walls read lined and the red the Works runs on
	-- (its lamps, the glow up the throat) carries. Faded in under the drive floor (from to to).
	deepest = {
		from = -960, to = -1060,
		Exposure = 0.9, Density = 0.046, Haze = 0.5, Contrast = 0.32, Saturation = -0.45,
		Ambient = rgb(200, 200, 200), OutdoorAmbient = rgb(205, 205, 205),
	},
}

function Chapters.inProof(position: Vector3?): boolean
	if not position then
		return false
	end
	local box = Chapters.proof
	return position.X >= box.min.X and position.X <= box.max.X and position.Y >= box.min.Y and position.Y <= box.max.Y
		and position.Z >= box.min.Z and position.Z <= box.max.Z
end

-- The mood for a height, or for a place: inside the Mouth its own.
function Chapters.moodFor(y: number, position: Vector3?)
	if position and Chapters.inProof(position) then
		local mood = table.clone(Chapters.proof.mood)
		local deep = math.clamp((Chapters.proof.max.Y - 400 - position.Y - 2) / Chapters.proof.dusk, 0, 1)
		for key, target in Chapters.proof.deep do
			local value = mood[key]
			mood[key] = if typeof(value) == "Color3" then value:Lerp(target, deep) else value + (target - value) * deep
		end
		for _, stop in { Chapters.proof.deeper, Chapters.proof.deepest } do
			local down = math.clamp((stop.from - position.Y) / (stop.from - stop.to), 0, 1)
			if down > 0 then
				for key, target in stop do
					local value = mood[key]
					if value ~= nil and key ~= "from" and key ~= "to" then
						mood[key] = if typeof(value) == "Color3" then value:Lerp(target, down) else value + (target - value) * down
					end
				end
			end
		end
		return mood
	end
	return Chapters.moodAt(y)
end

-- a plain white texture every client has (8 by 8, white), for the sky over the Mouth's well; and the sky's own faces
local WHITE_SKY = "rbxasset://textures/SurfacesDefault.png"
local skyFaces: { string }? = nil

local function ensure(class: string): Instance
	local found = Lighting:FindFirstChildOfClass(class)
	if not found then
		found = Instance.new(class)
		found.Parent = Lighting
	end
	return found
end

-- Sets the light for a height (and place: see proof). Used every frame by the client and once by the map builder.
function Chapters.apply(y: number, position: Vector3?)
	local proof = Chapters.inProof(position)
	local mood = Chapters.moodFor(y, position)
	-- (inside the Mouth its own light holds at every depth: the lid is the old map's, not the Mouth's)
	local buried = if proof then 0 else math.clamp((Chapters.lid - y) / 100, 0, 1)
	Lighting.ClockTime = mood.ClockTime + (math.max(mood.ClockTime, 18.05) - mood.ClockTime) * buried
	Lighting.Brightness = mood.Brightness + (math.min(mood.Brightness, 0.6) - mood.Brightness) * buried
	Lighting.ExposureCompensation = mood.Exposure
	-- Under the lid the dark is deep, so that lamps make pools of light and throw shadows worth seeing
	local black = Color3.new()
	Lighting.Ambient = black:Lerp(mood.Ambient:Lerp(Lamps.dark(mood.Ambient), buried), Chapters.shade)
	Lighting.OutdoorAmbient = black:Lerp(mood.OutdoorAmbient:Lerp(Lamps.dark(mood.OutdoorAmbient), buried), Chapters.shade)
	-- a sheen on steel; none in the Mouth, where it is the blue of the sky and the grade lets colour through
	Lighting.EnvironmentSpecularScale = if proof then 0 else 0.35
	local air = ensure("Atmosphere") :: Atmosphere
	air.Color = mood.AirColor
	air.Decay = mood.AirDecay
	air.Density = mood.Density * Chapters.clarity * Chapters.fog
	air.Haze = mood.Haze * Chapters.clarity
	air.Glare = mood.Glare
	local grade = ensure("ColorCorrectionEffect") :: ColorCorrectionEffect
	grade.TintColor = mood.Tint
	grade.Saturation = mood.Saturation
	grade.Contrast = mood.Contrast + 0.07 * buried
	-- Under the Mouth's apron the sky is seen only through the roof's slots, far up: there it is plain white, as the
	-- light through them, since a blue sky let through by the grade was the one colour there but red
	local sky = Lighting:FindFirstChildOfClass("Sky")
	if sky then
		local white = proof and position ~= nil and position.Y < Chapters.proof.max.Y - 400 - Chapters.proof.dusk / 2
		if not skyFaces then
			skyFaces = { sky.SkyboxBk, sky.SkyboxDn, sky.SkyboxFt, sky.SkyboxLf, sky.SkyboxRt, sky.SkyboxUp }
		end
		local faces = if white then table.create(6, WHITE_SKY) else skyFaces
		if sky.SkyboxBk ~= faces[1] then
			sky.SkyboxBk, sky.SkyboxDn, sky.SkyboxFt, sky.SkyboxLf, sky.SkyboxRt, sky.SkyboxUp = table.unpack(faces)
		end
	end
	local bloom = ensure("BloomEffect") :: BloomEffect
	bloom.Intensity = if proof then 0.35 else 0.9
	bloom.Size = 30
	bloom.Threshold = if proof then 1.4 else 1
	-- What is far away goes soft, as through a lens; nothing near does
	local lens = ensure("DepthOfFieldEffect") :: DepthOfFieldEffect
	lens.Enabled = Chapters.lens
	lens.NearIntensity = 0
	lens.FarIntensity = 0.28
	lens.FocusDistance = 60
	lens.InFocusRadius = 150
end

return Chapters
