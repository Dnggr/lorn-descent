-- The twelve halls of the descent, top to bottom, three to a chapter. Between every two runs a warren of tight spaces.
--   build  which builder in ServerStorage.Build makes it: Shaft, Well (around a core), Canyon (back and forth) or Yard
--   route  a hand-made route in Build.Routes; without one, seed makes a route for the chapter's difficulty
--   line   shown with the name when the player steps out into it
--   scope  what the hall's viewing scope says
--   who    the remnant at its entrance (see World.Tasks)
--   hops   how many hops a made well route has (24 if left out)
--   runs, reach   how many times a made canyon route goes down the street and back (odd; 5), and how far (620)
--   tended a column someone looks after: "full" a tender's walkway, hatches and cabin on its blocks, "cabin" one cabin
-- So that two halls of one kind do not look like one hall twice, each can have its own:
--   lamp   the colour of its lamps, in place of the chapter's main colour, on its shell, machines and walls (the
--          route's lit steel keeps the chapter's colour, so what can be hooked reads the same in every hall)
--   piece  the set piece seen from its first pad: "gauge" or "heart" on a column, "lanterns" or "gantry" across a street
--   sign   the name the set piece carries
--   lit    how many of a street's windows are lit (0.7 if left out); the rest are shuttered
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local Halls = {
	{ chapter = 1, name = "FREIGHT LIFT 7", build = "Shaft" },
	{
		chapter = 1, name = "THE ARRIVALS", build = "Canyon", seed = 102, runs = 7, who = "porter", walls = { "liftHall", "arcade", "windows", "liftHall", "stairs", "louvres" },
		line = "Nobody has arrived for a very long time.",
		scope = "Four hundred platforms. The board still lists a train. It has been two minutes away for nine hundred years.",
	},
	{
		chapter = 1, name = "THE STACKS", build = "Well", seed = 103, hops = 32, who = "tenant", core = "tower", coreUses = { "windows", "arcade", "windows" },
		walls = { "windows", "stairs", "arcade", "windows", "pipes" },
		line = "One door for every person who was ever going to live here.",
		scope = "Homes for two million. The beds were made. No one was told the address.",
	},
	{
		chapter = 2, name = "THE COLUMN", build = "Well", seed = 201, route = "Veins", core = "column", pistons = true, mains = true, tended = "cabin",
		lamp = rgb(255, 172, 92), piece = "gauge", sign = "PUMP ONE · PRESSURE",
		walls = { "mouth", "pipes", "louvres", "mouth", "stairs", "liftHall", "pipes" },
		line = "It hangs from nothing, and it is still warm.",
		scope = "Coolant for a thousand levels went through here. The walls drank and the column never ran dry.",
	},
	{
		chapter = 2, name = "THE GALLERY", build = "Canyon", seed = 202, who = "welder", walls = { "pipes", "mouth", "louvres", "pipes", "stairs" },
		line = "The pipes are warm. Nothing has flowed in them since before you were born.",
		scope = "A throat a kilometre long. Put your hand on the wall. It swallows.",
	},
	{
		chapter = 2, name = "THE SECOND HEART", build = "Well", seed = 203, who = "twin", core = "column", pistons = true, mains = true, tended = "full",
		lamp = rgb(255, 64, 50), piece = "heart", sign = "PUMP TWO · STANDBY",
		walls = { "louvres", "mouth", "pipes", "arcade", "mouth" },
		line = "They built a spare. It beats a little out of time.",
		scope = "When the first one stops, this one listens for it.",
	},
	{
		chapter = 3, name = "LANTERN ROWS", build = "Canyon", seed = 301, route = "Lanterns", walls = "houses", piece = "lanterns", sign = "LANTERN ROWS", lit = 0.9,
		line = "Every door has a lamp beside it. Most of them are lit.",
		scope = "Nine thousand people lived on this street. Forty-one still do.",
	},
	{
		chapter = 3, name = "THE TENEMENT", build = "Well", seed = 302, who = "counter", core = "tower", coreUses = { "windows", "stairs", "windows" },
		walls = { "windows", "stairs", "pipes", "windows", "arcade" },
		line = "The lights are on. Nobody answers.",
		scope = "Count the lit windows. Count them again. It is never the same number.",
	},
	{
		chapter = 3, name = "LOW STREET", build = "Canyon", seed = 303, who = "neighbour", walls = "houses",
		lamp = rgb(70, 214, 255), piece = "gantry", sign = "LOW STREET · CURFEW", lit = 0.3,
		line = "They moved everyone here when the upper street got quiet.",
		scope = "The doors are all locked from the inside.",
	},
	{
		chapter = 4, name = "THE NAVE", build = "Canyon", seed = 401, who = "verger", walls = { "arcade", "louvres", "arcade", "liftHall" },
		line = "Keep your voice down. It carries.",
		scope = "It was not built for people to pray in. It was built for the machines.",
	},
	{
		chapter = 4, name = "THE OSSUARY", build = "Well", seed = 402, who = "sorter", core = "tower", coreUses = { "arcade", "arcade", "louvres" }, hanging = true,
		walls = { "arcade", "louvres", "arcade", "mouth" },
		line = "Spare parts for something that is still growing.",
		scope = "Every arm that ever laid a stone of this place. They kept them in order.",
	},
	{ chapter = 4, name = "THE YARD", build = "Yard", line = "No houses. No voices. Still, something is lit." },
}

-- The first pass of the big structure: shapes, routes and warrens only. While this is on, halls 2 to 12 are built
-- without anything to switch on, talk to, look through or press, and every way down is open. See Build.Void.
Halls.standIns = false -- true once the place is published with Team Create: see Build/LayerOne
Halls.grey = false

-- The hall at a height. layer is workspace.LayerOne, where the builder notes the top of each.
function Halls.at(layer: Instance, y: number): number
	local index = 1
	for i = 2, #Halls do
		if y <= (layer:GetAttribute("Top" .. i) or -math.huge) then
			index = i
		end
	end
	return index
end

return Halls
