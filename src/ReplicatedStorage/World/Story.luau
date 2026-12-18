-- What the terminals say, hall by hall (see World.Halls), one for every checkpoint on the way down.
-- The result is a flat list whose index is the checkpoint's number; the last is the gate.
local LOGS = {
	{ -- Freight Lift 7
		"If you can hear this, you climbed up. Everyone does, first. We thought the way out was the sky. There is nothing up here but more of it.",
		"My grandmother had a word for the green place. I only remember the sound of it. It sounded like water.",
		"The big machines are not angry. They were told to build, and nobody told them to stop. Keep your hook off them and they will not notice you.",
		"The floor of the world is a lid. My brother found the way under it. He shouted all the way down. He sounded happy.",
		"Last of the sunlight. I stood in it until it moved. From here on it is lamps.",
	},
	{ -- The Arrivals
		"The benches are worn in the middle. Someone sat here. A lot of someones. But the gates have never been opened. I checked the seals.",
		"An announcement played while I slept. It used my name. I have not told anyone down here my name.",
		"If you pass people standing in the corridors, do not wait for them to turn around.",
	},
	{ -- The Stacks
		"I tried forty doors. Forty rooms, forty beds, one cup on each table. All the cups were warm.",
		"The numbers on the doors go up as I go down. They passed the number of people who ever lived some time ago.",
		"I found a room with my things in it. I did not go in. I am writing this so that I remember I did not go in.",
	},
	{ -- The Column
		"It hangs from nothing. Pipes thick as houses, and still warm. Something used to flow here. I put my ear to it and heard a long breath out.",
		"The hook only bites lit steel. And throw it early. Once you are really falling, it tears straight out.",
		"The cables hold if you trust them quickly.",
	},
	{ -- The Gallery
		"In the crawlways the walls are smooth at shoulder height. Worn. Something my size goes through here every day.",
		"I knocked on a pipe to hear how long it was. After a while something knocked back. The same knock. Then one more.",
		"Do not stop in the narrow parts. I do not have a reason. Just do not stop in them.",
	},
	{ -- The Second Heart
		"The first pump was for the city. I asked Sable what the second one was for. She asked me to lower my voice.",
		"My own heart has started keeping time with it. I tried holding my breath. It waited.",
		"Below here it goes quiet, and then there are voices. They are only people. I think they are only people.",
	},
	{ -- Lantern Rows
		"We hung the lamps so the children would know which way was home. Then we kept hanging them, so we would.",
		"A woman came through today, going down. Her eyes followed something I could not see. She said it was green. We gave her rope.",
		"Last house on the street. The stove is still hot. I knocked. Whoever it was had already gone down.",
	},
	{ -- The Tenement
		"Four people live in this block. I have met all four. Last night I counted two hundred lit windows.",
		"Someone above me walks from one wall to the other, all night. There is no floor above me. I looked.",
		"They leave food on the sill for whoever is in the walls. In the morning the plate is clean, and washed.",
	},
	{ -- Low Street
		"This street is the same as the one above. The same houses. The same washing on the line. Our washing.",
		"I found my own door. I had locked it from the inside. I could hear myself moving about in there.",
		"If the lamps go out, stand still and count. They always come back on before thirty. I have never got past twenty-nine.",
	},
	{ -- The Nave
		"The machines come here to be switched off. They line up. No one makes them.",
		"I sang, to hear how big it was. It was still singing when I left.",
		"There are footprints in the dust. One set, going down. They are exactly as far apart as mine.",
	},
	{ -- The Ossuary
		"Arms, all along the walls. Sorted by length. The last shelf is empty, and I am not sure it is for machines.",
		"I do not get hungry any more. I thought I should write that down.",
		"Somebody has written the next log already. It is in my hand. I am not going to read it.",
	},
	{ -- The Yard
		"Blue, all of it. The lamps end here. I dropped a bolt and counted. I do not think it landed. No one lives this deep. But the floor is swept.",
		"The pillars were not built to hold anything up. I measured. They were built to be stood on.",
		"I see it now too. It flickers when I doubt it. It waits when I rest. I do not think it is a light. I think it is an invitation.",
	},
}

local Story = {}
-- Which hall each checkpoint is in, by its number (the gate is in the last). Not part of the list itself.
local hallOf = {}
for hall, logs in LOGS do
	for _, text in logs do
		table.insert(Story, `LOG {#Story + 1}. {text}`)
		hallOf[#Story] = hall
	end
end
hallOf[#Story + 1] = #LOGS
Story.hallOf = hallOf
table.insert(Story, "THE GATE. It is warm. Something on the other side is breathing, slowly, like leaves. It does not open for a hand. It is asking what you will leave behind.")
return Story
