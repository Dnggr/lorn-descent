-- What has to be put right in each chapter before its exit opens, and what the remnants say about it.
-- Remnants speak their "before" lines in turn, then "after" once the chapter's task is done.
local Tasks = {
	{
		title = "RESTART THE FREIGHT LIFT", unit = "fuses", need = 3,
		progress = "The fuse seats. Far below, something turns over and stalls.",
		done = "Power. The freight lift is live. Stand on the platform and it will take you down.",
		missing = "The lift has no power. A fuse box is still dark.",
	},
	{
		title = "DRAIN THE COOLANT MAINS", unit = "valves", need = 3,
		progress = "The wheel gives. The column shudders and lets out a long breath.",
		done = "The mains are empty. The hatch at the bottom is open.",
		missing = "The hatch is held shut by pressure. A valve is still closed.",
	},
	{
		title = "LIGHT THE STREET FOR THE REMNANTS", unit = "lamps", need = 3,
		progress = "The lamp catches. Somewhere a shutter opens, just a little.",
		done = "The street is lit from end to end. They have opened the way down for you.",
		missing = "They keep the way down shut while the street is dark. A lamp is still out.",
	},
	{
		title = "WAKE THE BEACONS", unit = "beacons", need = 3,
		progress = "The beacon turns green. Every dead machine in the dark creaks at once.",
		done = "Three lights, one voice. The gate is opening.",
		missing = "The gate is waiting for a voice it knows. A beacon still sleeps.",
	},
}

Tasks.Remnants = {
	edge = {
		chapter = 1, name = "ODA, AT THE EDGE",
		before = {
			"Going down? Then look properly first. That hole is not a pit. It is a lift shaft. It carried freight for a city that never stopped being built.",
			"The car is still at the bottom. No power. Three fuse boxes on the walls, one on each side you pass. Set them and it will run.",
			"Hook only what is lit. The rest of this place will not hold you.",
		},
		after = { "I felt it in my feet. You got it running. I had forgotten it made a sound." },
	},
	liftman = {
		chapter = 1, name = "THE LIFTMAN",
		before = {
			"Platform seven. Forty years I have kept it clean. Nobody has ridden it.",
			"It needs all three fuses. If you walked past one, use the board. I can send you back up to it.",
		},
		after = { "Listen to that. Step on, step on. Hands inside. Next stop, the pumps." },
	},
	tender = {
		chapter = 2, name = "SABLE, PUMP TENDER",
		before = {
			"Everything above us drank from this column. Coolant, mostly. The city ran hot when it was growing.",
			"The hatch at the bottom will not open under pressure. Three valves, on the blocks hung around the column. Turn them and it drains.",
			"You will hear it breathe out. Do not be frightened. I was, the first time.",
		},
		after = { "It is quiet. I have never heard it quiet. I think I will sit here a while." },
	},
	keeper = {
		chapter = 3, name = "IRO, LAMP KEEPER",
		before = {
			"A visitor. From above! Mind the roofs, people are asleep under some of them.",
			"I am too old for the far lamps now. Three have gone out, and nobody opens a door onto a dark street.",
			"Light them, and I will ask Grandfather Vane to open the way down. He says no to me. He will not say no to a lit street.",
		},
		after = { "Look at it. Look at it! I could read by that." },
	},
	child = {
		chapter = 3, name = "PIM",
		before = {
			"Are you a Builder? You do not have enough legs.",
			"I can see green sometimes. Down past the blue part. Mother says it is my eyes.",
		},
		after = { "You did the lamps! Take me with you. No? Then tell me what it was, after." },
	},
	vane = {
		chapter = 3, name = "GRANDFATHER VANE",
		before = {
			"The way down stays shut while the street is dark. That is the rule. I made the rule.",
			"My son went down there. He said he would leave a light on. I keep looking.",
		},
		after = { "Lit, end to end. Well. A rule is a rule. Go on. If you see a light down there, do not put it out." },
	},
	listener = {
		chapter = 4, name = "THE LISTENER",
		before = {
			"They hang them here when they stop. The Builders. No one told them how to bury anything.",
			"The gate does not open to hands. It opens to a signal. Three beacons once carried it. They are asleep on the pillars.",
			"I woke one, long ago. It asked me what I wanted. I could not think of anything. It went dark again.",
		},
		after = { "It is answering. Go. I want to stay and hear it." },
	},
}

Tasks.ENDING = "The gate closes behind you. It was green. It was real, and it was only a door. Under it, something larger is breathing. LAYER ONE COMPLETE."

-- "chapter.index", the name of one thing to switch on.
function Tasks.key(chapter: number, index: number): string
	return chapter .. "." .. index
end

-- How many of a chapter's things are done, and the first that is not.
function Tasks.count(done: { [string]: boolean }, chapter: number): (number, number?)
	local count, missing = 0, nil
	for i = 1, Tasks[chapter].need do
		if done[Tasks.key(chapter, i)] then
			count += 1
		else
			missing = missing or i
		end
	end
	return count, missing
end

function Tasks.complete(done: { [string]: boolean }, chapter: number): boolean
	return (Tasks.count(done, chapter)) == Tasks[chapter].need
end

return Tasks
