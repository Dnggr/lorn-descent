-- Wind, deep hums, music per chapter and one-shot effects, using Roblox's audio objects. Client only.
-- All assets are free Creator Store audio from licensed libraries, or ship with Roblox.
local SoundService = game:GetService("SoundService")

local SFX = {
	Hook = { asset = "rbxassetid://9116711303", volume = 0.5, speed = 1.3 },
	Fire = { asset = "rbxassetid://9116710986", volume = 0.18, speed = 2.4 },
	Terminal = { asset = "rbxassetid://9113394571", volume = 0.25, speed = 0.8 },
	Signal = { asset = "rbxassetid://9114237487", volume = 0.12, speed = 1.2 },
	Creak = { asset = "rbxassetid://9116769557", volume = 0.35, speed = 0.6 },
	Clank = { asset = "rbxassetid://9116710994", volume = 0.22, speed = 0.45 },
	Step = { asset = "rbxasset://sounds/action_jump_land.mp3", volume = 0.14, speed = 1.5 },
	Land = { asset = "rbxasset://sounds/action_jump_land.mp3", volume = 0.6, speed = 0.8 },
	Jump = { asset = "rbxasset://sounds/action_jump.mp3", volume = 0.2, speed = 1 },
	Checkpoint = { asset = "rbxassetid://9113394571", volume = 0.3, speed = 1.15 }, -- the terminal's tone, a little brighter
	Fallen = { asset = "rbxassetid://9116710994", volume = 0.55, speed = 0.22 }, -- the clank, slowed into a far boom
}
local MUSIC = { 140273210853539, 114389801382075, 120398838451788, 131435323953218 }
local MUSIC_VOLUME = 0.35

local Soundscape = {}

function Soundscape.create()
	local folder = Instance.new("Folder")
	folder.Name = "Soundscape"
	folder.Parent = SoundService

	local function link(from: Instance, to: Instance)
		local wire = Instance.new("Wire")
		wire.SourceInstance = from
		wire.TargetInstance = to
		wire.Parent = to
	end
	local output = Instance.new("AudioDeviceOutput")
	output.Parent = folder
	-- Effects echo; music and wind do not.
	local reverb = Instance.new("AudioReverb")
	reverb.DecayTime = 4.5
	reverb.WetLevel = -8
	reverb.Parent = folder
	link(reverb, output)

	local function player(name: string, asset: string, target: Instance, looping: boolean): AudioPlayer
		local audio = Instance.new("AudioPlayer")
		audio.Name = name
		audio.Asset = asset
		audio.Looping = looping
		audio.Volume = 0
		audio.Parent = folder
		link(audio, target)
		return audio
	end
	local function loop(name: string, id: number): AudioPlayer
		local audio = player(name, "rbxassetid://" .. id, output, true)
		audio:Play()
		return audio
	end

	local wind, rumble, hum = loop("Wind", 9125742262), loop("Rumble", 9119386571), loop("Hum", 9112775375)
	local music = {}
	for i, id in MUSIC do
		music[i] = loop("Music" .. i, id)
	end
	local effects = {}
	for name, def in SFX do
		effects[name] = player(name, def.asset, reverb, false)
	end

	local sound = {}

	function sound.play(name: string, loudness: number?)
		local def, audio = SFX[name], effects[name]
		audio.Volume = def.volume * (loudness or 1)
		audio.PlaybackSpeed = def.speed * (0.92 + math.random() * 0.16)
		audio.TimePosition = 0
		audio:Play()
	end

	-- depth: 0 on the roof to 1 at the gate. speed: how fast the player is moving. tremor: how hard the city shakes.
	-- tight: between halls the music and the wind give way to the hum of the walls.
	function sound.update(dt: number, chapter: number, depth: number, speed: number, tremor: number, tight: boolean)
		local blend = 1 - math.exp(-0.8 * dt)
		local quick = 1 - math.exp(-6 * dt)
		local rush = math.clamp((speed - 30) / 120, 0, 1)
		wind.Volume += ((if tight then 0.02 else 0.4 * (1 - depth) ^ 2 + 0.06 + rush * 0.9) - wind.Volume) * quick
		wind.PlaybackSpeed = 0.8 + rush * 0.5
		rumble.Volume += (0.05 + depth * 0.3 + tremor * 1.4 - rumble.Volume) * (if tremor > 0 then quick else blend)
		hum.Volume += ((if tight then 0.4 else math.max(depth - 0.1, 0) * 0.35) - hum.Volume) * blend
		for i, track in music do
			track.Volume += ((if i ~= chapter then 0 elseif tight then MUSIC_VOLUME * 0.2 else MUSIC_VOLUME) - track.Volume) * blend
		end
	end

	return sound
end

return Soundscape
