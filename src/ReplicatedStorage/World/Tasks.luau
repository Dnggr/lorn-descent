-- What has to be put right in each hall before its exit opens, and what the remnants say about it.
-- Remnants speak their "before" lines in turn, then "after" once their hall's task is done.
local Halls = require(script.Parent.Halls)

-- Every hall of a chapter asks for the same kind of thing; its own words go in OWN.
local KINDS = {
	{
		title = "POWER THE DOORS", unit = "fuses",
		progress = "The fuse seats. Far below, something turns over and stalls.",
		done = "Power. The hatch in the floor slides back.",
		missing = "The hatch has no power. A fuse box is still dark.",
	},
	{
		title = "DRAIN THE COOLANT MAINS", unit = "valves",
		progress = "The wheel gives. The walls shudder and let out a long breath.",
		done = "The mains are empty. The hatch at the bottom is open.",
		missing = "The hatch is held shut by pressure. A valve is still closed.",
	},
	{
		title = "LIGHT THE STREET", unit = "lamps",
		progress = "The lamp catches. Somewhere a shutter opens, just a little.",
		done = "Lit, from end to end. The way down is open.",
		missing = "The way down stays shut while it is dark. A lamp is still out.",
	},
	{
		title = "WAKE THE BEACONS", unit = "beacons",
		progress = "The beacon turns green. Every dead machine in the dark creaks at once.",
		done = "Three lights, one voice. The way down is open.",
		missing = "The door is waiting for a voice it knows. A beacon still sleeps.",
	},
}
local OWN = {
	[1] = {
		title = "RESTART THE FREIGHT LIFT",
		done = "Power. The freight lift is live. Stand on the platform and it will take you down.",
		missing = "The lift has no power. A fuse box is still dark.",
	},
	[6] = { title = "STILL THE SECOND HEART", done = "The second heart misses a beat, and then there is only your own. The hatch is open." },
	[7] = { title = "LIGHT THE STREET FOR THE REMNANTS", done = "The street is lit from end to end. They have opened the way down for you." },
	[9] = { title = "LEAVE A LIGHT ON" },
	[12] = { title = "OPEN THE GATE", done = "Three lights, one voice. The gate is opening.", missing = "The gate is waiting for a voice it knows. A beacon still sleeps." },
}

-- Tasks[hall], numbered like World.Halls
local Tasks = {}
for i, hall in ipairs(Halls) do
	local spec = table.clone(KINDS[hall.chapter])
	for key, value in OWN[i] or {} do
		spec[key] = value
	end
	spec.need = 3
	Tasks[i] = spec
end

Tasks.Remnants = {
	edge = {
		hall = 1, name = "ODA, AT THE EDGE",
		before = {
			"Going down? Then look properly first. That hole is not a pit. It is a lift shaft. It carried freight for a city that never stopped being built.",
			"The car is still at the bottom. No power. Three fuse boxes on the walls, one on each side you pass. Set them and it will run.",
			"Hook only what is lit. The rest of this place will not hold you.",
		},
		after = { "I felt it in my feet. You got it running. I had forgotten it made a sound." },
	},
	liftman = {
		hall = 1, name = "THE LIFTMAN",
		before = {
			"Platform seven. Forty years I have kept it clean. Nobody has ridden it.",
			"It needs all three fuses. If you walked past one, use the board. I can send you back up to it.",
		},
		after = { "Listen to that. Step on, step on. Hands inside. Next stop, the pumps." },
	},
	tender = {
		hall = 4, name = "SABLE, PUMP TENDER",
		before = {
			"Everything above us drank from this column. Coolant, mostly. The city ran hot when it was growing.",
			"The hatch at the bottom will not open under pressure. Three valves, on the blocks hung around the column. Turn them and it drains.",
			"You will hear it breathe out. Do not be frightened. I was, the first time.",
		},
		after = { "It is quiet. I have never heard it quiet. I think I will sit here a while." },
	},
	keeper = {
		hall = 7, name = "IRO, LAMP KEEPER",
		before = {
			"A visitor. From above! Mind the roofs, people are asleep under some of them.",
			"I am too old for the far lamps now. Three have gone out, and nobody opens a door onto a dark street.",
			"Light them, and I will ask Grandfather Vane to open the way down. He says no to me. He will not say no to a lit street.",
		},
		after = { "Look at it. Look at it! I could read by that." },
	},
	child = {
		hall = 7, name = "PIM",
		before = {
			"Are you a Builder? You do not have enough legs.",
			"I can see green sometimes. Down past the blue part. Mother says it is my eyes.",
		},
		after = { "You did the lamps! Take me with you. No? Then tell me what it was, after." },
	},
	vane = {
		hall = 7, name = "GRANDFATHER VANE",
		before = {
			"The way down stays shut while the street is dark. That is the rule. I made the rule.",
			"My son went down there. He said he would leave a light on. I keep looking.",
		},
		after = { "Lit, end to end. Well. A rule is a rule. Go on. If you see a light down there, do not put it out." },
	},
	porter = {
		hall = 2, name = "THE PORTER",
		before = {
			"Welcome. Welcome. You are the first. I have the whole speech ready, but the lights are out.",
			"Three fuses run the departure doors. Set them and you may depart. No one has ever departed. I would like to see it.",
			"The ones standing in the corridors are not with me.",
		},
		after = { "There it goes! Mind the step. Please do not tell the others which way you went." },
	},
	tenant = {
		hall = 3, name = "MARROW, ROOM 1",
		before = {
			"They gave me the first room. I said I would wait for neighbours.",
			"The hatch needs three fuses. I took one out myself, once, to stop the footsteps. It did not stop the footsteps.",
		},
		after = { "You hear that? All the doors, unlocking. All of them. You should go now." },
	},
	welder = {
		hall = 5, name = "HASK, PIPE WELDER",
		before = {
			"I weld from this side. Someone else welds from the inside. We have never met. Good work, though. Neat.",
			"Three valves. Turn them slowly, and if one turns back, let it.",
		},
		after = { "Dry as a bone. He has stopped welding. I hope he is all right in there." },
	},
	twin = {
		hall = 6, name = "SABLE, PUMP TENDER",
		before = {
			"You have met my sister, upstairs. No? She says she has no sister? She always says that.",
			"Drain this one gently. It is not a machine in the way the other one is a machine.",
		},
		after = { "Shh. It thinks it is asleep." },
	},
	counter = {
		hall = 8, name = "OREN, WHO COUNTS",
		before = {
			"One hundred and ninety-one tonight. Windows. It was one hundred and ninety before you came.",
			"Light the three lamps on the landings. They do not come out where there is light.",
		},
		after = { "Four. Only four lit. Oh, that is better. That is the right number." },
	},
	neighbour = {
		hall = 9, name = "A NEIGHBOUR",
		before = {
			"You are back early. Did you forget something? You went past not an hour ago, going down.",
			"The lamps again. Yes, you said you would see to the lamps. You say it every time.",
		},
		after = { "You always do remember, in the end. See you tomorrow." },
	},
	verger = {
		hall = 10, name = "THE VERGER",
		before = {
			"I sweep. They tread dust in, the big ones. They come in, they kneel, they stop.",
			"There are three beacons, up where the choir would be. Wake them and the floor will open. It opened for the others.",
		},
		after = { "Now they are all looking at you. Do not run. Walk, and do not run." },
	},
	sorter = {
		hall = 11, name = "THE SORTER",
		before = {
			"Left arms. Right arms. Arms that are neither. Hold yours up? No. Not yet, then.",
			"Three beacons, and you can pass below. There is only the yard, below. And then the thing you came for.",
		},
		after = { "It knows you are here. It has been so patient with us." },
	},
	listener = {
		hall = 12, name = "THE LISTENER",
		before = {
			"They hang them here when they stop. The Builders. No one told them how to bury anything.",
			"The gate does not open to hands. It opens to a signal. Three beacons once carried it. They are asleep on the pillars.",
			"I woke one, long ago. It asked me what I wanted. I could not think of anything. It went dark again.",
		},
		after = { "It is answering. Go. I want to stay and hear it." },
	},
}

Tasks.ENDING = "The gate closes behind you. It was green. It was real, and it was only a door. Under it, something larger is breathing. LAYER ONE COMPLETE."

-- "hall.index", the name of one thing to switch on.
function Tasks.key(hall: number, index: number): string
	return hall .. "." .. index
end

-- How many of a hall's things are done, and the first that is not.
function Tasks.count(done: { [string]: boolean }, hall: number): (number, number?)
	local count, missing = 0, nil
	for i = 1, Tasks[hall].need do
		if done[Tasks.key(hall, i)] then
			count += 1
		else
			missing = missing or i
		end
	end
	return count, missing
end

function Tasks.complete(done: { [string]: boolean }, hall: number): boolean
	return (Tasks.count(done, hall)) == Tasks[hall].need
end

return Tasks
