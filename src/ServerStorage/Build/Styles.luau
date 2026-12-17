-- What the route's decks, stepping stones, walls and hooks look like in each chapter.
-- hold(kit, point, thickness, look) ties a piece to whatever the hall has to hang it from.
local V = Vector3.new

local PAINTS = {
	Color3.fromRGB(226, 222, 214), Color3.fromRGB(150, 196, 190), Color3.fromRGB(222, 168, 140), Color3.fromRGB(196, 190, 214),
}

local Styles = { Paints = PAINTS }

local function box(kit, name: string, surface: string, frame: CFrame, offset: Vector3, size: Vector3): Part
	local at = frame * CFrame.new(offset)
	return kit:part(name, surface, at.Position, size, at.Rotation)
end

local DECKS, PADS = {}, {}

-- I: platforms of the old freight works
DECKS[1] = function(kit, frame: CFrame, size: Vector3, hold)
	box(kit, "Platform", "Floor", frame, V(0, -2, 0), V(size.X, 4, size.Z))
	for _, side in { -1, 1 } do
		local edge = frame * CFrame.new(side * (size.X / 2 - 1.2), -5, 0)
		kit:trim("PlatformBeam", "Rust", edge.Position, V(1.6, 2.4, size.Z - 1), edge.Rotation)
	end
	hold(kit, frame * V(0, -6.4, 0), 4)
	kit:glow(frame * V(0, -2.6, -size.Z / 2 - 0.1), V(3, 1, 0.4), 40, kit.colors.main)
end
PADS[1] = function(kit, frame: CFrame, size: Vector3, hold)
	box(kit, "Plinth", "Floor", frame, V(0, -1.5, 0), V(size.X, 3, size.Z))
	hold(kit, frame * V(0, -3.6, 0), 2)
end

-- II: blocks strung on the pumps
DECKS[2] = function(kit, frame: CFrame, size: Vector3, hold)
	box(kit, "Block", "Panel", frame, V(0, -6, 0), V(size.X, 12, size.Z))
	box(kit, "BlockFoot", "Mega", frame, V(0, -15, 0), V(size.X * 0.6, 8, size.Z * 0.6))
	hold(kit, frame * V(0, -6, 0), 7)
	kit:glow(frame * V(0, -7, -size.Z / 2 - 0.1), V(3, 1, 0.4), 40, kit.colors.main)
end
PADS[2] = function(kit, frame: CFrame, size: Vector3, hold)
	box(kit, "Pad", "Panel", frame, V(0, -2, 0), V(size.X, 4, size.Z))
	hold(kit, frame * V(0, -3, 0), 3)
end

-- III: somebody's roof
DECKS[3] = function(kit, frame: CFrame, size: Vector3, hold)
	box(kit, "RoofHouse", "Siding", frame, V(0, -7.5, 0), V(size.X - 1.5, 13, size.Z - 1.5)).Color = PAINTS[math.floor(math.abs(frame.Y)) % #PAINTS + 1]
	box(kit, "RoofDeck", "Deck", frame, V(0, -0.5, 0), V(size.X, 1, size.Z))
	for _, side in { -1, 1 } do
		local trim = frame * CFrame.new(side * (size.X / 2), -0.9, 0)
		kit:trim("RoofTrim", "Rust", trim.Position, V(0.5, 1.6, size.Z + 0.6), trim.Rotation)
		for i = -1, 1 do
			local window = frame * V(side * (size.X / 2 - 0.7), -6, i * size.Z * 0.28)
			kit:glow(window, V(0.3, 2.6, 2.6), nil, if i == 0 then kit.colors.accent else kit.colors.main)
		end
	end
	kit:glow(frame * V(0, -5, -size.Z / 2 - 0.4), V(3, 3, 0.4), 42, kit.colors.main)
	hold(kit, frame * V(0, -12, 0), 4)
end
PADS[3] = function(kit, frame: CFrame, size: Vector3, hold)
	box(kit, "FanBox", "Siding", frame, V(0, -3, 0), V(size.X, 6, size.Z))
	kit:glow(frame * V(0, -3, -size.Z / 2 - 0.1), V(2.4, 2.4, 0.3), 24, kit.colors.accent)
	hold(kit, frame * V(0, -5, 0), 1.6)
end

-- IV: capitals without their columns
DECKS[4] = function(kit, frame: CFrame, size: Vector3, hold)
	box(kit, "Capital", "Panel", frame, V(0, -1.5, 0), V(size.X, 3, size.Z))
	box(kit, "CapitalNeck", "Panel", frame, V(0, -4.5, 0), V(size.X * 0.7, 3, size.Z * 0.7))
	box(kit, "CapitalStem", "Panel", frame, V(0, -22, 0), V(size.X * 0.4, 32, size.X * 0.4))
	hold(kit, frame * V(0, -30, 0), 3)
	kit:glow(frame * V(0, -1.5, -size.Z / 2 - 0.1), V(1.6, 0.8, 0.4), 34, kit.colors.accent)
end
PADS[4] = function(kit, frame: CFrame, size: Vector3, hold)
	box(kit, "CapitalPad", "Panel", frame, V(0, -1.5, 0), V(size.X, 3, size.Z))
	box(kit, "CapitalStem", "Panel", frame, V(0, -13, 0), V(2.4, 20, 2.4))
	hold(kit, frame * V(0, -20, 0), 1.6)
	kit:glow(frame * V(0, -1.5, -size.Z / 2 - 0.1), V(1, 0.6, 0.4), 20, kit.colors.accent)
end

local PLATES = { "Panel", "Rust", "Siding", "Panel" }

function Styles.new(chapter: number, hold)
	local style = {}
	function style.deck(kit, frame: CFrame, size: Vector3)
		DECKS[chapter](kit, frame, size, hold)
	end
	function style.pad(kit, frame: CFrame, size: Vector3)
		PADS[chapter](kit, frame, size, hold)
	end
	function style.plate(kit, frame: CFrame, size: Vector3)
		local plate = kit:part("RunPlate", PLATES[chapter], frame.Position, size, frame.Rotation)
		if chapter == 3 then
			plate.Color = PAINTS[2]
		end
		kit:glow(frame * V(0, size.Y / 2 + 0.3, 0), V(1.5, 0.5, 1.5), 44, kit.colors.accent)
		local line = frame * CFrame.new(0, size.Y / 2 + 0.2, 0)
		kit:glow(line.Position, V(0.5, 0.4, 0.5), nil, kit.colors.accent).Size = V(0.8, 0.4, size.Z - 2)
		hold(kit, frame * V(0, size.Y / 2 - 2, 0), 3, frame.LookVector)
	end
	function style.anchor(kit, position: Vector3)
		kit:part("Anchor", "Rust", position, V(5, 5, 5))
		kit:glow(position - Vector3.yAxis * 2.7, V(3.4, 0.4, 3.4), 46, kit.colors.accent)
		hold(kit, position, 3.4)
	end
	function style.post(kit, position: Vector3)
		hold(kit, position + Vector3.yAxis, 2.4)
		kit:glow(position - Vector3.yAxis * 1.2, V(1.6, 0.4, 1.6), 24, kit.colors.accent)
	end
	return style
end

return Styles
