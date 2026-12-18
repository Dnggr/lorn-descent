-- The big structure: one gorge around the whole descent, so far away that its ends are lost in the haze.
-- Halls stand in it without walls or floors of their own.
--
-- Measured 2026-12-18 in Edit mode with each chapter's mood: a MegaSlab wall, and one half as far again behind it.
--   I    still seen at 3000, a ghost at 4500, gone at 6500
--   II   a ghost at 2000, gone at 3000
--   III  a ghost at 2000, gone by 2500
--   IV   the thickest air; gone by 2000
-- A wall 900 away shows in every chapter, faintly in II to IV.
local Void = {}

local REACH = { 6500, 3000, 2500, 2000 }
Void.WIDE = 900 -- from the middle of the gorge to either wall
Void.MAX = 2000 -- no part may be longer; the engine's limit is 2048

-- How far a thing has to be, in that chapter's air, before it cannot be told from the haze.
function Void.reach(chapter: number): number
	return REACH[math.clamp(chapter, 1, #REACH)]
end

-- How many equal pieces no longer than max a length takes, and how long each is.
function Void.chunks(length: number, max: number): (number, number)
	local count = math.max(math.ceil(length / max), 1)
	return count, length / count
end

-- One box, cut into equal pieces wherever it is too long for a part. Dressing unless solid.
function Void.slab(kit, name: string, surface: string, centre: Vector3, size: Vector3, solid: boolean?): { Part }
	local nx, sx = Void.chunks(size.X, Void.MAX)
	local ny, sy = Void.chunks(size.Y, Void.MAX)
	local nz, sz = Void.chunks(size.Z, Void.MAX)
	local thin = math.min(size.X, size.Y, size.Z)
	local parts = {}
	for i = 1, nx do
		for j = 1, ny do
			for k = 1, nz do
				local at = centre + Vector3.new((i - (nx + 1) / 2) * sx, (j - (ny + 1) / 2) * sy, (k - (nz + 1) / 2) * sz)
				-- equal neighbours would flicker where they meet
				local less = if (i + j + k) % 2 == 0 then 0.2 else 0
				local piece = Vector3.new(if sx == thin then sx - less else sx, if sy == thin then sy - less else sy, if sz == thin then sz - less else sz)
				local part = if solid then kit:part(name, surface, at, piece) else kit:trim(name, surface, at, piece)
				table.insert(parts, part)
			end
		end
	end
	return parts
end

-- A wall thin in the kit's Z, with a rectangular opening hole = { x0, x1, y0, y1 } in the kit's space.
function Void.holed(kit, name: string, surface: string, centre: Vector3, size: Vector3, hole: { number }): { Part }
	local left, right = centre.X - size.X / 2, centre.X + size.X / 2
	local low, high = centre.Y - size.Y / 2, centre.Y + size.Y / 2
	local parts = {}
	local function piece(x0: number, x1: number, y0: number, y1: number)
		if x1 - x0 > 0.1 and y1 - y0 > 0.1 then
			for _, part in Void.slab(kit, name, surface, Vector3.new((x0 + x1) / 2, (y0 + y1) / 2, centre.Z), Vector3.new(x1 - x0, y1 - y0, size.Z), true) do
				table.insert(parts, part)
			end
		end
	end
	piece(left, hole[1], low, high)
	piece(hole[2], right, low, high)
	piece(hole[1], hole[2], hole[4], high)
	piece(hole[1], hole[2], low, hole[3])
	return parts
end

return Void
