-- Wind, deep hums, music per chapter and one-shot effects, using Roblox's audio objects. Client only.
-- All assets are free Creator Store audio from licensed libraries, or ship with Roblox.
-- Movement's sounds follow Movement/Foley, which decides what plays and how loud.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Foley = require(ReplicatedStorage:WaitForChild("Movement"):WaitForChild("Foley"))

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
	Taut = { asset = "rbxassetid://9116711303", volume = 0.7, speed = 0.5 }, -- the hook's bite, slowed into a thrum
	Slack = { asset = "rbxassetid://9116710986", volume = 0.14, speed = 3.4 }, -- the shot, sped up into a snap
	Grab = { asset = "rbxasset://sounds/action_jump_land.mp3", volume = 0.3, speed = 1.9 }, -- hands on an edge
	Haul = { asset = "rbxasset://sounds/action_get_up.mp3", volume = 0.4, speed = 1.15 }, -- and the body over it
	Link = { asset = "rbxassetid://9113394571", volume = 0.09, speed = 1.3 }, -- the terminal's tone, soft: moves linked (Movement/Flow)
}
-- The loops that follow a move (see Movement/Foley.LOOPS), and the low tone under a long fall.
-- Foley's pitch is multiplied by `speed`.
local LOOPS = {
	Scrape = { asset = "rbxassetid://9119386571", speed = 1.6 }, -- the rumble, sped up into grit
	Skim = { asset = "rbxassetid://9119386571", speed = 2 },
	Whirr = { asset = "rbxasset://sounds/action_footsteps_plastic.mp3", speed = 2.6 }, -- steps sped up into a ratchet
	Zip = { asset = "rbxassetid://9112775375", speed = 3.2 }, -- the walls' hum, sped up into a pulley's whine
	Fall = { asset = "rbxassetid://9112775375", speed = 1 },
}
local OTHERS = 0.7 -- the others are a little quieter than oneself
local PER_SECOND = 12 -- one-shots in any second, all told
local MUSIC = { 140273210853539, 114389801382075, 120398838451788, 131435323953218 }
local MUSIC_VOLUME = 0.35

local Soundscape = {}

local made = nil

-- One soundscape per client: MovementClient and OthersClient share it.
function Soundscape.create()
	if made then
		return made
	end
	local folder = Instance.new("Folder")
	folder.Name = "Soundscape"
	folder.Parent = SoundService

	local function link(from: Instance, to: Instance)
		local wire = Instance.new("Wire")
		wire.SourceInstance = from
		wire.TargetInstance = to
		wire.Parent = to
	end
	local device = Instance.new("AudioDeviceOutput")
	device.Parent = folder
	-- Everything passes one low-pass on the way out, open until a hard landing muffles the ears.
	local output = Instance.new("AudioFilter")
	output.Name = "Muffle"
	output.FilterType = Enum.AudioFilterType.Lowpass12dB
	output.Frequency = Foley.cutoff(0)
	output.Parent = folder
	link(output, device)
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

	local moves = {}
	for name, def in LOOPS do
		local audio = player(name, def.asset, output, true)
		audio:Play()
		moves[name] = audio
	end
	local muffle = 0
	local limit = Foley.limiter(PER_SECOND, 1)

	-- The others' voices: a few players, each on an emitter that is moved to whoever it speaks for. The emitter
	-- only places the sound; how loud it is with distance is Foley.hear's, so the emitter's own falloff is flat.
	local function voice(name: string, asset: string, looping: boolean)
		local spot = Instance.new("Attachment")
		spot.Name = "OtherVoice"
		spot.Parent = workspace.Terrain
		local emitter = Instance.new("AudioEmitter")
		emitter:SetDistanceAttenuation({ [0] = 1, [Foley.HEAR_RANGE * 4] = 1 })
		emitter.Parent = spot
		local audio = player(name, asset, emitter, looping)
		return { spot = spot, audio = audio, key = nil, started = 0 }
	end
	local shots, otherLoops = {}, {}
	for i = 1, Foley.OTHER_SHOTS do
		shots[i] = voice("OtherShot" .. i, SFX.Step.asset, false)
	end
	for i = 1, Foley.OTHER_LOOPS do
		otherLoops[i] = voice("OtherLoop" .. i, LOOPS.Scrape.asset, true)
		otherLoops[i].audio:Play()
	end

	local sound = {}

	-- pitch: a set multiple of the sound's speed, for tones that must rise in step; otherwise it wavers a little.
	function sound.play(name: string, loudness: number?, pitch: number?)
		if not limit:allow(os.clock()) then
			return
		end
		local def, audio = SFX[name], effects[name]
		audio.Volume = def.volume * (loudness or 1)
		audio.PlaybackSpeed = def.speed * (pitch or (0.92 + math.random() * 0.16))
		audio.TimePosition = 0
		audio:Play()
	end

	-- A one-shot from another player, where they are: quieter, and nothing beyond earshot.
	function sound.at(position: Vector3, name: string, loudness: number?)
		local def = SFX[name]
		local heard = Foley.hear((position - workspace.CurrentCamera.CFrame.Position).Magnitude)
		if not def or heard <= 0 or not limit:allow(os.clock()) then
			return
		end
		local free = shots[1]
		for _, shot in shots do -- an idle voice, else the one that has spoken longest
			if not shot.audio.IsPlaying then
				free = shot
				break
			elseif shot.started < free.started then
				free = shot
			end
		end
		free.started = os.clock()
		free.spot.WorldPosition = position
		local audio = free.audio
		audio:Stop()
		audio.Asset = def.asset
		audio.Volume = def.volume * (loudness or 1) * heard * OTHERS
		audio.PlaybackSpeed = def.speed * (0.92 + math.random() * 0.16)
		audio.TimePosition = 0
		audio:Play()
	end

	-- This player's moves. facts are Foley.loops'; fall is Foley.fall's 0 to 1.
	function sound.moves(dt: number, facts, fall: number)
		for name, target in Foley.loops(facts) do
			local audio = moves[name]
			audio.Volume = Foley.fade(audio.Volume, target.volume, dt)
			if target.volume > 0 then -- a loop fading out keeps its pitch
				audio.PlaybackSpeed = LOOPS[name].speed * target.pitch
			end
		end
		local volume, pitch = Foley.fallTone(fall)
		moves.Fall.Volume = Foley.fade(moves.Fall.Volume, volume, dt)
		moves.Fall.PlaybackSpeed = LOOPS.Fall.speed * pitch
		muffle = math.max(muffle - dt, 0)
		output.Frequency = Foley.cutoff(muffle)
	end

	-- A hard landing muffles everything for a moment (0 to 1, from Foley.muffle).
	function sound.muffle(amount: number)
		muffle = math.max(muffle, amount)
	end

	-- The others' slides and wall-runs. list: { key, position, state, speed } for each body near enough to draw.
	function sound.others(dt: number, list)
		local from = workspace.CurrentCamera.CFrame.Position
		local wanted = {}
		for _, other in list do
			local loops = Foley.loops({ state = other.state, speed = other.speed })
			local loop = if loops.Scrape.volume > 0 then loops.Scrape else loops.Skim
			local base = if loops.Scrape.volume > 0 then LOOPS.Scrape.speed else LOOPS.Skim.speed
			local heard = Foley.hear((other.position - from).Magnitude)
			wanted[other.key] = { loudness = loop.volume * heard * OTHERS, pitch = loop.pitch * base, position = other.position }
		end
		local candidates = {}
		for key, want in wanted do
			table.insert(candidates, { key = key, loudness = want.loudness })
		end
		local picked = {}
		for _, key in Foley.pick(candidates, Foley.OTHER_LOOPS) do
			picked[key] = true
		end
		-- A voice keeps whoever it speaks for while they are still picked; a freed voice fades out before it moves
		for _, loop in otherLoops do
			if loop.key ~= nil and not picked[loop.key] then
				loop.key = nil
			elseif loop.key ~= nil then
				picked[loop.key] = nil
			end
		end
		for key in picked do
			for _, loop in otherLoops do
				if loop.key == nil and loop.audio.Volume == 0 then
					loop.key = key
					break
				end
			end
		end
		for _, loop in otherLoops do
			local want = if loop.key ~= nil then wanted[loop.key] else nil
			loop.audio.Volume = Foley.fade(loop.audio.Volume, if want then want.loudness else 0, dt)
			if want then
				loop.spot.WorldPosition = want.position
				loop.audio.PlaybackSpeed = want.pitch
			end
		end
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

	made = sound
	return sound
end

return Soundscape
